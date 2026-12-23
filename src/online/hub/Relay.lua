-- The pokeserver relay protocol (short codes), served by the hub.
--
-- Matches what src/link/Net.lua's TCP backend and src/online/net/Relay.lua
-- speak, newline-delimited JSON:
--
--   -> {type="host"}                    <- {type="hosted", code="ABC234"}
--   -> {type="join", code="ABC234"}     <- {type="paired"} (both ends)
--                                       |  {type="join_error", reason=
--                                            "not_found"|"full"|"expired"}
--   after "paired", every message one end sends reaches the other verbatim;
--   when one end leaves the other gets {type="peer_gone"} and is closed.
--
-- The same rooms also take ENet connections (the hub's UDP port), so a
-- future client can relay without TCP; a TCP host and an ENet guest pair.
--
-- Each pair has a byte budget (token bucket: bytesPerSecond, burstBytes).
-- Traffic over it waits in the pair's queue; a TCP sender is simply not read
-- while its queue is long (backpressure), and a pair whose queue passes
-- queueBytes is cut, because a link session that far behind is dead anyway.

local Relay = {}
Relay.__index = Relay

function Relay.new(opts)
  return setmetatable({
    codes = opts.codes, log = opts.log, cfg = opts.cfg, now = opts.now,
    rooms = {},          -- code -> room
    count = 0, paired = 0,
    stats = { hosted = 0, pairedTotal = 0, bytes = 0, cut = 0 },
  }, Relay)
end

Relay.TYPES = { host = true, join = true, listen = true, accept = true }

-- upd6: LISTENING ROOMS -- a world host behind a router that would not open
-- its port. A world takes many guests, a plain room pairs one, so the host
-- keeps ONE control connection open and the hub calls it back per guest:
--
--   host   -> {type="listen"}                 <- {type="listening", code, key}
--   guest  -> {type="join", code}             (waits, as for any room)
--   host   <- {type="incoming", id}           (on the control connection)
--   host   -> {type="accept", code, key, id}  (on a NEW connection)
--                                             <- {type="paired"} (both ends)
--
-- From "paired" on it is an ordinary room (forwarding, byte budget, cut).
-- The code stays the same for the whole time the host listens, so an invite
-- sent once keeps working for every friend. `key` is a secret only the
-- listening host knows: nobody else can accept its guests.
Relay.ACCEPT_WAIT = 15 -- seconds a guest waits for the host's accept

local function newKey()
  local t = {}
  for i = 1, 16 do t[i] = string.format("%x", math.random(0, 15)) end
  return table.concat(t)
end

function Relay:listen(conn, msg)
  if conn.role then conn:send({ type = "join_error", reason = "busy" }) return end
  if self.count >= self.cfg.maxRooms then
    conn:send({ type = "join_error", reason = "full" })
    conn:close("hub full")
    return
  end
  local L = { conn = conn, key = newKey(), pending = {}, nextId = 1, created = self.now() }
  local code = self.codes:allocate({ kind = "listen", listener = L })
  if not code then conn:send({ type = "join_error", reason = "full" }) conn:close("no codes left") return end
  L.code = code
  self.listeners = self.listeners or {}
  self.listeners[code] = L
  -- a typed world code carries the host's session number (its nonce), not
  -- this code: a guest may ask for the listener by that number instead
  if msg and tonumber(msg.nonce) then
    L.nonce = math.floor(tonumber(msg.nonce))
    self.byNonce = self.byNonce or {}
    self.byNonce[L.nonce] = L
  end
  self.count = self.count + 1
  conn.role, conn.listener = "listener", L
  conn:send({ type = "listening", code = code, key = L.key })
  self.log:info("relay: %s listening as %s (%s)", conn.kind, code, self.log:addr(conn.address))
end

-- a guest joined a listening code: park it, call the host back
function Relay:joinListener(conn, L)
  if L.closed or not L.conn or L.conn.closed then
    conn:send({ type = "join_error", reason = "not_found" })
    return
  end
  local id = L.nextId
  L.nextId = id + 1
  L.pending[id] = { guest = conn, at = self.now() }
  conn.role, conn.waitingFor, conn.waitingId = "waiting", L, id
  L.conn:send({ type = "incoming", id = id })
  self.log:info("relay: guest waiting for %s (#%d)", L.code, id)
end

function Relay:accept(conn, msg)
  if conn.role then conn:send({ type = "join_error", reason = "busy" }) return end
  local owner = self.codes:lookup(msg.code)
  local L = owner and owner.kind == "listen" and owner.listener or nil
  if not L or L.closed or msg.key ~= L.key then
    conn:send({ type = "join_error", reason = "not_found" })
    return
  end
  local p = L.pending[tonumber(msg.id) or -1]
  L.pending[tonumber(msg.id) or -1] = nil
  if not p or p.guest.closed then
    conn:send({ type = "join_error", reason = "expired" })
    return
  end
  local now = self.now()
  local room = { a = conn, b = p.guest, state = "paired", created = now, pairedAt = now, pre = {}, q = {},
                 qBytes = 0, tokens = self.cfg.burstBytes, tokensAt = now, noRelease = true,
                 code = L.code .. "#" .. tostring(msg.id) }
  self.rooms[room.code] = room
  self.count = self.count + 1
  self.paired = self.paired + 1
  self.stats.pairedTotal = self.stats.pairedTotal + 1
  conn.role, conn.room = "room", room
  p.guest.role, p.guest.room, p.guest.waitingFor, p.guest.waitingId = "room", room, nil, nil
  conn:send({ type = "paired" })
  p.guest:send({ type = "paired" })
  self.log:info("relay: %s paired a guest (#%s)", L.code, tostring(msg.id))
end

function Relay:closeListener(L, reason)
  if L.closed then return end
  L.closed = true
  if self.listeners then self.listeners[L.code] = nil end
  if L.nonce and self.byNonce and self.byNonce[L.nonce] == L then self.byNonce[L.nonce] = nil end
  self.count = self.count - 1
  self.codes:release(L.code)
  for id, p in pairs(L.pending) do
    if not p.guest.closed then
      p.guest:send({ type = "join_error", reason = "not_found" })
      p.guest:close(reason)
    end
    L.pending[id] = nil
  end
  self.log:info("relay: %s stopped listening (%s)", L.code, tostring(reason))
end

local function msgBytes(msg, line)
  if line then return #line + 1 end
  local ok, Json = pcall(require, "src.link.Json")
  if ok then
    local okE, s = pcall(Json.encode, msg)
    if okE then return #s + 1 end
  end
  return 64
end

function Relay:host(conn)
  if conn.role then
    conn:send({ type = "join_error", reason = "busy" })
    return
  end
  if self.count >= self.cfg.maxRooms then
    self.log:warn("relay: room limit (%d) reached", self.cfg.maxRooms)
    conn:send({ type = "join_error", reason = "full" })
    conn:close("hub full")
    return
  end
  local room = { a = conn, state = "waiting", created = self.now(), pre = {}, q = {}, qBytes = 0,
                 tokens = self.cfg.burstBytes, tokensAt = self.now() }
  local code = self.codes:allocate({ kind = "room", room = room })
  if not code then
    conn:send({ type = "join_error", reason = "full" })
    conn:close("no codes left")
    return
  end
  room.code = code
  self.rooms[code] = room
  self.count = self.count + 1
  self.stats.hosted = self.stats.hosted + 1
  conn.role, conn.room = "room", room
  conn:send({ type = "hosted", code = code })
  self.log:info("relay: %s hosted room %s (%s)", conn.kind, code, self.log:addr(conn.address))
end

function Relay:join(conn, code)
  if conn.role then
    conn:send({ type = "join_error", reason = "busy" })
    return
  end
  local owner, why = self.codes:lookup(code)
  if owner and owner.kind == "listen" then return self:joinListener(conn, owner.listener) end -- upd6
  local room = owner and owner.kind == "room" and owner.room or nil
  if not room then
    local reason = why == "expired" and "expired" or "not_found"
    conn:send({ type = "join_error", reason = reason })
    self.log:info("relay: join %s refused (%s)", tostring(code), reason)
    return
  end
  if room.b or room.state ~= "waiting" then
    conn:send({ type = "join_error", reason = "full" })
    return
  end
  if room.a == conn then
    conn:send({ type = "join_error", reason = "not_found" })
    return
  end
  room.b = conn
  room.state = "paired"
  room.pairedAt = self.now()
  conn.role, conn.room = "room", room
  self.paired = self.paired + 1
  self.stats.pairedTotal = self.stats.pairedTotal + 1
  room.a:send({ type = "paired" })
  conn:send({ type = "paired" })
  -- what the host sent while it waited (a hello, usually) goes first
  for _, e in ipairs(room.pre) do self:enqueue(room, room.b, e.msg, e.line) end
  room.pre = {}
  self.log:info("relay: room %s paired (%s <-> %s)", room.code, room.a.kind, conn.kind)
end

function Relay:enqueue(room, to, msg, line)
  local n = msgBytes(msg, line)
  room.q[#room.q + 1] = { to = to, msg = msg, line = line, n = n }
  room.qBytes = room.qBytes + n
  if room.qBytes > self.cfg.queueBytes then
    self.stats.cut = self.stats.cut + 1
    self.log:warn("relay: room %s cut (%d bytes behind its budget)", room.code, room.qBytes)
    self:closeRoom(room, "over the bandwidth cap")
  end
end

-- a message from one end of a room
function Relay:forward(conn, msg, line)
  local room = conn.room
  if not room or room.closed then return end
  if room.state ~= "paired" then
    if conn == room.a and #room.pre < self.cfg.preQueue then
      room.pre[#room.pre + 1] = { msg = msg, line = line }
    end
    return
  end
  local to = (conn == room.a) and room.b or room.a
  self:enqueue(room, to, msg, line)
end

-- true for a message this module consumed
function Relay:handle(conn, msg, line)
  local t = msg.type
  if t == "host" and not conn.role then
    self:host(conn)
    return true
  elseif t == "join" and not conn.role and msg.code == nil and tonumber(msg.nonce) then -- upd6
    local L = self.byNonce and self.byNonce[math.floor(tonumber(msg.nonce))]
    if L then self:joinListener(conn, L) else conn:send({ type = "join_error", reason = "not_found" }) end
    return true
  elseif t == "join" and not conn.role then
    self:join(conn, msg.code)
    return true
  elseif t == "listen" and not conn.role then -- upd6
    self:listen(conn, msg)
    return true
  elseif t == "accept" and not conn.role then -- upd6
    self:accept(conn, msg)
    return true
  elseif conn.role == "listener" or conn.role == "waiting" then
    return true -- upd6: nothing to forward yet
  elseif conn.role == "room" then
    self:forward(conn, msg, line)
    return true
  end
  return false
end

-- may this TCP connection be read now? (backpressure)
function Relay:canRead(conn)
  local room = conn.role == "room" and conn.room
  if not room then return true end
  return room.qBytes < self.cfg.burstBytes
end

function Relay:closeRoom(room, reason)
  if room.closed then return end
  room.closed = true
  if room.code and self.rooms[room.code] == room then
    self.rooms[room.code] = nil
    self.count = self.count - 1
    if not room.noRelease then self.codes:release(room.code) end -- upd6: a listener's room has no code of its own
  end
  if room.state == "paired" then self.paired = self.paired - 1 end
  for _, c in ipairs({ room.a, room.b }) do
    if c and not c.closed then
      c:send({ type = "peer_gone" })
      c:close(reason)
    end
    if c then c.room = nil end
  end
end

-- one end went away
function Relay:closed(conn)
  -- upd6: a listening host, or a guest still waiting for its accept
  if conn.role == "listener" and conn.listener then
    self:closeListener(conn.listener, "host gone")
    return
  end
  if conn.role == "waiting" and conn.waitingFor then
    conn.waitingFor.pending[conn.waitingId] = nil
    return
  end
  local room = conn.room
  if not room then return end
  if room.state == "paired" then
    -- deliver what is still queued for the end that stays, then tell it
    local other = (conn == room.a) and room.b or room.a
    for _, e in ipairs(room.q) do
      if e.to == other and not other.closed then other:forward(e.msg, e.line) end
    end
    room.q, room.qBytes = {}, 0
    self.log:info("relay: room %s ended (%s left)", room.code, conn == room.a and "host" or "guest")
  else
    self.log:info("relay: room %s closed before a guest came", room.code)
  end
  self:closeRoom(room, "peer gone")
end

function Relay:update()
  local now = self.now()
  -- upd6: a guest the listening host never accepted
  for _, L in pairs(self.listeners or {}) do
    for id, p in pairs(L.pending) do
      if now - p.at > Relay.ACCEPT_WAIT then
        L.pending[id] = nil
        if not p.guest.closed then
          p.guest:send({ type = "join_error", reason = "expired" })
          p.guest:close("host did not accept")
        end
      end
    end
  end
  local rate, burst = self.cfg.bytesPerSecond, self.cfg.burstBytes
  for code, room in pairs(self.rooms) do
    if room.state == "waiting" then
      if now - room.created > self.cfg.roomTtl then
        self.log:info("relay: room %s expired unjoined", code)
        self:closeRoom(room, "expired")
      end
    elseif #room.q > 0 then
      room.tokens = math.min(burst, room.tokens + (now - room.tokensAt) * rate)
      room.tokensAt = now
      local i = 1
      while i <= #room.q and room.tokens > 0 do
        local e = room.q[i]
        if not e.to.closed then
          e.to:forward(e.msg, e.line)
          self.stats.bytes = self.stats.bytes + e.n
        end
        room.tokens = room.tokens - e.n
        room.qBytes = room.qBytes - e.n
        i = i + 1
      end
      if i > 1 then
        local rest = {}
        for j = i, #room.q do rest[#rest + 1] = room.q[j] end
        room.q = rest
      end
    else
      room.tokens = math.min(burst, room.tokens + (now - room.tokensAt) * rate)
      room.tokensAt = now
    end
  end
end

function Relay:snapshot()
  local list = {}
  for code, room in pairs(self.rooms) do
    list[#list + 1] = { code = code, state = room.state, age = math.floor(self.now() - room.created),
                        queued = room.qBytes }
  end
  table.sort(list, function(a, b) return a.code < b.code end)
  return list
end

return Relay
