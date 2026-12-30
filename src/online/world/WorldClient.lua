-- A WORLD MEMBER'S SIDE (docs/online-design.md 2.8, workstream WS8).
--
-- One connection to the host (a Connector.join channel, or the host's own
-- in-memory pair) and everything this player knows about the world: the
-- roster with each member's map, cell, facing and avatar; the chat log;
-- invites in and out; and the two-player sessions an accepted invite
-- opens, each one a Net-API channel (SessionChannel) that LinkState drives
-- exactly as it drives a cable.
--
--   local c = WorldClient.new{
--     net = channel,              -- connected Net-like, or
--     job = Connector.join(invite) -- a join in progress
--     hello = function(worldId) return Handshake.hello(...) end,
--     identity = function(worldId) return Identity.forWorld(worldId) end,
--     name = "RED", tid = 12345, look = { walk = "SPRITE_..." },
--   }
--   c:update()             every frame
--   c.state                "connecting" | "greeting" | "in" | "closed"
--   c.reason               why it closed (text)
--   c.you, c.world, c.members[pid] = { pid, name, tid, look, pos, host, busy }
--   c:setPosition{ m, x, y, f, mv, d } (Presence calls it each tick)
--   c:say(text) ; c:emote(e) ; c:invite(pid, mode) ; c:answer(iid, ok)
--   c:cancelInvite() ; c:openService(name[, cb]) -> channel ; c:kick(pid, reason, ban)
--   c:leave()
--   c:events() -> drained list of { kind = "chat"|"notice"|"join"|"left"|
--                 "emote"|"invite"|"answer"|"session"|"closed"|"welcome", ... }
--   c.log      Chat.log of what was said (and notices)

local P = require("src.online.world.WorldProtocol")
local Chat = require("src.online.world.Chat")
local Util = require("src.online.net.Util")
local Logger = require("src.core.Logger")

local WorldClient = {}
WorldClient.__index = WorldClient

-- ------------------------------------------------------------ session channel

-- The Net API (src/link/Net.lua) over the world: every message rides to the
-- host as w_relay{sid}, and the host forwards it to the one partner.  The
-- link code above it (LinkState, TradeSession, LinkBattle, a GTS client)
-- cannot tell it from a cable.
local SessionChannel = {}
SessionChannel.__index = SessionChannel
WorldClient.SessionChannel = SessionChannel

function SessionChannel:send(msg)
  if self.closed then return end
  if not self.sid then
    -- a service channel the host has not opened yet
    self.outbox[#self.outbox + 1] = msg
    return
  end
  self.client:send({ type = "w_relay", sid = self.sid, m = msg })
end

function SessionChannel:poll()
  local msgs = self.inbox
  self.inbox = {}
  return msgs
end

-- the link screen pumps its channel every frame; that pumps the whole
-- world, so presence and chat keep flowing while a trade screen is up
function SessionChannel:update()
  if self.pump then self.pump() else self.client:update() end
end

function SessionChannel:close()
  if self.closedByUs then return end
  self.closedByUs = true
  if not self.closed and self.sid then
    self.client:send({ type = "w_end", sid = self.sid })
  end
  self.closed = true
  if self.sid then self.client.sessions[self.sid] = nil end
  if self.ref then self.client.serviceWaits[self.ref] = nil end
end

function SessionChannel:rtt() return nil end

-- ------------------------------------------------------------ client

-- priv1: the chat channels' tags and colours (Chat.format / the chat windows)
WorldClient.CHANNEL_TAGS = Chat.TAGS
WorldClient.CHANNEL_ORDER = { "world", "team", "group", "friends", "w" }

function WorldClient.new(opts)
  opts = opts or {}
  local self = setmetatable({}, WorldClient)
  self.opts = opts
  self.clock = opts.clock or Util.time
  self.net = opts.net
  self.job = opts.job
  self.state = self.net and "greeting" or "connecting"
  self.members = {}
  self.sessions = {}
  self.queue = {}
  self.log = Chat.log(60)
  self.chatBucket = Chat.bucket()
  self.seq = 0
  self.lastSent = nil
  self.lastSentAt = -math.huge
  self.pendingInvite = nil   -- the invite this player sent and waits on
  self.incoming = {}         -- iid -> { iid, from, name, mode, at }
  self.serviceWaits = {}     -- ref -> callback
  self.nextRef = 1
  return self
end

function WorldClient:now() return self.clock() end

function WorldClient:push(ev)
  ev.t = ev.t or self:now()
  local q = self.queue
  q[#q + 1] = ev
  while #q > 128 do table.remove(q, 1) end
end

function WorldClient:events()
  local q = self.queue
  self.queue = {}
  return q
end

function WorldClient:send(msg, channel)
  if self.net and not self.net.closed then self.net:send(msg, channel) end
end

function WorldClient:close(reason, text)
  if self.state == "closed" then return end
  self.state = "closed"
  self.reason = text or reason
  for _, s in pairs(self.sessions) do
    s.closed = true
    s.error = s.error or "world closed"
  end
  self.sessions = {}
  if self.net and self.net.close then pcall(self.net.close, self.net) end
  if self.job and self.job.cancel then pcall(self.job.cancel, self.job) end
  self:push({ kind = "closed", reason = reason, text = self.reason })
  Logger.info("world client: closed (%s)", tostring(self.reason))
end

function WorldClient:leave()
  if self.state == "in" then self:send({ type = "w_bye" }) end
  -- give the bye a moment on a real socket (Transport:close flushes)
  self:close("left", "You left the world.")
end

-- ------------------------------------------------------------ outgoing

-- priv1: the hub world ticket for w_hello (opts.ticket, else the signed-in
-- Link Hub account's latest one from the friends poll; nil = unverified)
function WorldClient.ticketFor(opts, worldId)
  if opts and opts.ticket then return opts.ticket(worldId) end
  local ok, tk = pcall(function() return require("src.online.accounts.Social").ticket() end)
  return ok and type(tk) == "string" and tk or nil
end

-- only a world that sends a challenge (the Link Hub's) gets anything: the
-- ticket's handle and HMAC(secret, challenge); the secret stays here
function WorldClient.ticketProof(opts, worldId, chal, gate, bind, addr)
  if type(chal) ~= "string" or #chal < 8 or #chal > 64 then return nil end
  if gate ~= nil and (type(gate) ~= "string" or gate == "" or #gate > 32) then return nil end -- priv2
  -- priv3: a hub world (no gate) that asks bind 3 gets a proof bound to the
  -- "ip:port" this game dialled (a direct connection's target); no known
  -- address (relay, a local pipe) = no ticket, join unverified
  if gate == nil and bind == 3 and not (type(addr) == "string" and addr ~= "" and #addr <= 64) then return nil end
  if gate ~= nil or bind ~= 3 then addr = nil end
  local t = WorldClient.ticketFor(opts, worldId)
  if type(t) ~= "string" then return nil end
  local handle, secret = t:match("^([%w%-_]+)%.([%w%-_]+)$")
  if not (handle and secret) then return nil end
  local ok, proof = pcall(function() return require("src.online.hub.AccountSocial").proof(secret, chal, gate, addr) end) -- priv3: + addr -- priv2: bound to the player host when gate
  if not ok then return nil end
  return handle, proof
end

-- priv1: the channels this world's host routes (w_info world.chans; an
-- older host offers only "world")
function WorldClient:channels()
  local c = self.world and self.world.chans
  c = type(c) == "table" and c or { "world" }
  -- priv2: GROUP goes through the Link Hub when this world's host doesn't route it (player-hosted worlds, other games)
  local out = c
  local function addCh(name) -- priv3: copy once, add a channel the host doesn't route
    for _, ch in ipairs(out) do if ch == name then return end end
    if out == c then out = {} for i, ch in ipairs(c) do out[i] = ch end end
    out[#out + 1] = name
  end
  if WorldClient.hubGroup() then addCh("group") end
  if WorldClient.hubFriends() then addCh("friends") end -- priv3: FRIENDS through the Link Hub too
  return out
end

-- priv3: signed in on the Link Hub (a live world ticket from Social's poll)?
function WorldClient.hubFriends()
  local ok, on = pcall(function() return require("src.online.accounts.Social").hubFriends() end)
  return ok and on == true
end

-- priv2: am I in a Link Hub group? (Social's poll)
function WorldClient.hubGroup()
  local ok, st = pcall(function() return require("src.online.accounts.Social").state() end)
  return ok and type(st) == "table" and st.group ~= nil
end

function WorldClient:hostRoutes(ch)
  local c = self.world and self.world.chans
  for _, x in ipairs(type(c) == "table" and c or {}) do if x == ch then return true end end
  return false
end

-- priv2: GROUP lines that came through the hub's poll (said in other worlds /
-- games); Social de-dupes them against lines this world already delivered
function WorldClient:pullGroup()
  for _, src in ipairs({ { "takeGroupLines", "group" }, { "takeFriendLines", "friends" } }) do -- priv3: + FRIENDS lines
    local ok, lines = pcall(function() local So = require("src.online.accounts.Social") return So[src[1]] and So[src[1]]() end)
    for _, l in ipairs(ok and type(lines) == "table" and lines or {}) do
      local text = P.cleanText(l.text, P.CHAT_MAX)
      if text then
        local e = self.log:add({ kind = "chat", pid = 0, name = P.cleanText(l.name, 16) or "?", text = text,
                                 t = self:now(), ch = src[2], v = true })
        self:push({ kind = "chat", pid = 0, name = e.name, text = text, ch = src[2] })
      end
    end
  end
end

function WorldClient:say(text, ch, to) -- priv1: ch = "world" | "team" | "group" | "friends" | "w" (to = pid)
  text = P.cleanText(text, P.CHAT_MAX)
  if not text or self.state ~= "in" then return false, "nothing to say" end
  local ok, wait = self.chatBucket:take(self:now())
  if not ok then
    local line = ("Slow down! (%ds)"):format(math.ceil(wait))
    self.log:add({ kind = "notice", text = line, t = self:now() })
    return false, line
  end
  if ch == "friends" and not self:hostRoutes("friends") then -- priv3: through the Link Hub
    local okS, Social = pcall(require, "src.online.accounts.Social")
    if not okS or not Social.sayFriends(text) then return false, "not signed in" end
    self.log:add({ kind = "chat", pid = self.you, name = P.cleanText(self.opts.name, 16) or "?", text = text, t = self:now(), ch = "friends" })
    return true
  end
  if ch == "group" and not self:hostRoutes("group") then -- priv2: through the Link Hub
    local okS, Social = pcall(require, "src.online.accounts.Social")
    if not okS or not Social.sayGroup(text) then return false, "not in a group" end
    self.log:add({ kind = "chat", pid = self.you, name = P.cleanText(self.opts.name, 16) or "?", text = text, t = self:now(), ch = "group" })
    return true
  end
  if ch and ch ~= "world" then self:send({ type = "w_chat", text = text, ch = ch, to = to }) return true end -- priv1
  self:send({ type = "w_chat", text = text })
  return true
end

function WorldClient:emote(e)
  if not P.EMOTE_SET[e] or self.state ~= "in" then return false end
  self:send({ type = "w_emote", e = e })
  return true
end

function WorldClient:invite(pid, mode)
  if self.state ~= "in" or self.pendingInvite then return false end
  self.pendingInvite = { to = pid, mode = mode, at = self:now() }
  self:send({ type = "w_invite", to = pid, mode = mode })
  return true
end

function WorldClient:cancelInvite()
  local inv = self.pendingInvite
  if not inv then return end
  if inv.iid then self:send({ type = "w_cancel", iid = inv.iid }) end
  self.pendingInvite = nil
end

function WorldClient:answer(iid, ok)
  local inv = self.incoming[iid]
  if not inv then return false end
  self.incoming[iid] = nil
  self:send({ type = "w_answer", iid = iid, ok = ok and true or false })
  return true
end

function WorldClient:kick(pid, reason, ban)
  self:send({ type = "w_kick", pid = pid, reason = reason, ban = ban and true or nil })
end

-- a channel to a host service (the world GTS), returned AT ONCE with
-- paired = false: what is sent before the host has opened it waits in the
-- channel, and it pairs (or closes with .error) when the host answers.
-- That makes it a plain Net-like for GtsClient.setProvider.  cb(channel |
-- nil, why) is optional and fires on the answer.
function WorldClient:openService(name, cb)
  local ref = self.nextRef
  self.nextRef = ref + 1
  local ch = setmetatable({ client = self, sid = nil, inbox = {}, outbox = {}, paired = false,
                            closed = false, mode = "joining", svc = name, ref = ref,
                            pump = self.pump }, SessionChannel)
  self.serviceWaits[ref] = { ch = ch, cb = cb }
  self:send({ type = "w_svc", svc = name, ref = ref })
  return ch
end

function WorldClient:hasService(name)
  for _, s in ipairs((self.world and self.world.services) or {}) do
    if s == name then return true end
  end
  return false
end

-- where this player stands now; sent when it changes (at most POS_RATE a
-- second) and as a heartbeat every POS_HEARTBEAT seconds
-- onlmods5: SHOW MY LOCATION off? (opts.noloc = fn/bool for tests; else PlaceNames.hidden("world"))
function WorldClient:noLoc()
  local o = self.opts and self.opts.noloc
  if type(o) == "function" then local ok, v = pcall(o) return ok and v and true or false end
  if o ~= nil then return o and true or false end
  local ok, v = pcall(function() return require("src.online.PlaceNames").hidden("world") end)
  return ok and v and true or false
end

-- onlmods5: tell the host when the setting changed (rides w_look, like busy)
function WorldClient:syncNoLoc()
  if self.state ~= "in" then return false end
  local want = self:noLoc()
  if (self.nolocSent or false) == want then return false end
  self.nolocSent = want
  self:send({ type = "w_look", look = self.opts.look, busy = self.busySent or nil, noloc = want })
  return true
end

function WorldClient:setPosition(pos)
  if self.state ~= "in" or not pos or not pos.m then return end
  self:syncNoLoc() -- onlmods5
  local now = self:now()
  local last = self.lastSent
  local changed = not last or last.m ~= pos.m or last.x ~= pos.x or last.y ~= pos.y
                  or last.f ~= pos.f or last.mv ~= pos.mv or (pos.d ~= nil and last.d ~= pos.d)
  if changed and now - self.lastSentAt < 1 / P.POS_RATE and last and last.m == pos.m then return end
  -- onlinebusy1 (smooth ghosts): one repeat of a standing position a send
  -- interval after the last move, so a viewer sees two equal samples (= stopped)
  -- at once instead of guessing on until the 2 s heartbeat
  local settle = not changed and self.settleAt and now >= self.settleAt
  if not changed and not settle and now - self.lastSentAt < P.POS_HEARTBEAT then return end
  self.settleAt = changed and (now + 1 / P.POS_RATE) or nil
  self.seq = self.seq + 1
  local msg = { type = "w_pos", m = pos.m, x = pos.x, y = pos.y, f = pos.f, mv = pos.mv,
                d = pos.d, s = self.seq }
  -- a map change goes reliably: the old map's players must drop the ghost
  local channel = (last and last.m == pos.m) and 1 or 0
  self:send(msg, channel)
  self.lastSent = { m = pos.m, x = pos.x, y = pos.y, f = pos.f, mv = pos.mv, d = pos.d }
  self.lastSentAt = now
  local me = self.members[self.you]
  if me then me.pos = { m = pos.m, x = pos.x, y = pos.y, f = pos.f, mv = pos.mv, d = pos.d, s = self.seq } end
end

function WorldClient:setLook(look)
  if self.state ~= "in" then return end
  self.opts.look = look
  self:send({ type = "w_look", look = look, busy = self.busySent or nil, noloc = self.nolocSent or nil }) -- onlmods5: + noloc
end

-- onlinebusy1: this player is BUSY (a talk / text box, a scene, a battle,
-- a menu, a shop / PC, a door) or free. Rides the w_look `busy` field the
-- host already sends for sessions, so an old host just ignores it. Sent
-- on change only (the caller debounces: src/online/world/WorldBusy.lua).
function WorldClient:setBusy(busy)
  busy = busy and true or false
  self.busyWant = busy
  if self.state ~= "in" or (self.busySent or false) == busy then return false end
  self.busySent = busy
  self:send({ type = "w_look", look = self.opts.look, busy = busy })
  return true
end

-- ------------------------------------------------------------ incoming

function WorldClient:member(pid) return self.members[pid] end

function WorldClient:nameOf(pid)
  local m = self.members[pid]
  return m and m.name or "?"
end

function WorldClient:isHost() return self.you == P.HOST_PID end

local function rosterSet(self, list)
  self.members = {}
  for _, m in ipairs(list or {}) do
    if type(m) == "table" and tonumber(m.pid) then
      m.look = P.cleanLook(m.look)
      m.pos = P.cleanPos(m.pos)
      self.members[m.pid] = m
    end
  end
end

function WorldClient:handle(msg)
  local t = msg.type
  if t == "w_info" then
    self.world = msg.world
    if self.state == "greeting" or self.state == "connecting" then
      local worldId = msg.world and msg.world.id
      local hello = self.opts.hello and self.opts.hello(worldId) or {}
      local id = self.opts.identity and self.opts.identity(worldId) or "0"
      local dialled = self.opts.target or (self.net and self.net.target) -- priv3: the address this game dialled
      local tk, tkp = WorldClient.ticketProof(self.opts, worldId, msg.chal, msg.gate, tonumber(msg.bind), type(dialled) == "string" and dialled or nil) -- priv1: a hub world's challenge -> handle + proof (never the secret); priv2: gate = a player host's name (proof bound to it)
      self:send({ type = "w_hello", v = P.VERSION, hello = hello, id = id,
                  name = self.opts.name, tid = self.opts.tid, look = self.opts.look,
                  pos = self.opts.pos, tk = tk, tkp = tkp, noloc = self:noLoc() or nil, -- onlmods5: SHOW MY LOCATION off
                  pass = type(self.opts.pass) == "string" and self.opts.pass:sub(1, 16) or nil }) -- priv2: guest code
      self.nolocSent = self:noLoc() -- onlmods5: what the hello said
      self.state = "greeting"
    end
  elseif t == "w_welcome" then
    self.you = tonumber(msg.you)
    self.world = msg.world or self.world
    rosterSet(self, msg.roster)
    self.state = "in"
    -- a (re)join starts free at the host: say so again if we are not
    self.busySent = nil
    if self.busyWant then self:setBusy(true) end
    self.log:add({ kind = "system", text = ("Joined %s."):format(tostring(self.world and self.world.name)),
                   t = self:now() })
    self:push({ kind = "welcome" })
  elseif t == "w_refuse" then
    self:close(msg.reason, msg.text or P.REFUSALS[msg.reason] or tostring(msg.reason))
  elseif t == "w_kicked" then
    local text = msg.reason == "closed" and P.REFUSALS.closed
      or (msg.ban and "You were banned from the world." or "You were removed from the world.")
    self:close(msg.ban and "banned" or "kicked", text)
  elseif t == "w_join" then
    local m = msg.member
    if type(m) == "table" and tonumber(m.pid) then
      m.look, m.pos = P.cleanLook(m.look), P.cleanPos(m.pos)
      self.members[m.pid] = m
      if not msg.quiet then self.log:add({ kind = "system", text = ("%s joined."):format(tostring(m.name)), t = self:now() }) end -- priv1: quiet = came into view
      self:push({ kind = "join", pid = m.pid, name = m.name })
    end
  elseif t == "w_left" then
    local m = self.members[msg.pid]
    if m then
      self.members[msg.pid] = nil
      if msg.reason ~= "hidden" then self.log:add({ kind = "system", text = ("%s left."):format(tostring(m.name)), t = self:now() }) end -- priv1
      self:push({ kind = "left", pid = msg.pid, name = m.name })
    end
  elseif t == "w_pos" then
    local m = self.members[msg.pid]
    local pos = P.cleanPos(msg)
    if m and pos and msg.pid ~= self.you then
      local flip = m.pos and ((pos.m == P.HIDDEN_MAP) ~= (m.pos.m == P.HIDDEN_MAP)) and pos.s >= (m.pos.s or 0) -- onlmods5: the host's hidden <-> real copy of the same sample (SHOW MY LOCATION) keeps its count
      if flip or not (m.pos and m.pos.s and pos.s <= m.pos.s) then m.pos = pos end -- onlmods5: + flip
    end
  elseif t == "w_look" then
    local m = self.members[msg.pid]
    if m then
      m.look = P.cleanLook(msg.look)
      if msg.busy ~= nil then m.busy = msg.busy or nil end
    end
  elseif t == "w_chat" then
    local text = P.cleanText(msg.text, P.CHAT_MAX)
    if text and tonumber(msg.gn) then -- priv2: a hub GROUP line: once only here, and Social drops the poll's copy
      self.gseen = self.gseen or {}
      if self.gseen[tonumber(msg.gn)] then text = nil
      else
        self.gseen[tonumber(msg.gn)] = true
        pcall(function() require("src.online.accounts.Social").seenGroup(msg.gn) end)
      end
    end
    if text and tonumber(msg.fn) then -- priv3: a hub FRIENDS line: once only (the poll's copy is dropped)
      self.fseen = self.fseen or {}
      local okS, dup = pcall(function() return require("src.online.accounts.Social").seenFriend(msg.fn, true) end) -- true = the poll already showed it -- onpriv2: , true (a world copy; another client's mark doesn't count)
      if self.fseen[tonumber(msg.fn)] or (okS and dup) then text = nil
      else self.fseen[tonumber(msg.fn)] = true end
    end
    if text then
      local ch = WorldClient.CHANNEL_TAGS[msg.ch] and msg.ch or nil -- priv1: channel + verified mark
      local mem = self.members[msg.pid]
      if ch == "w" and tonumber(msg.pid) ~= self.you then self.replyTo = tonumber(msg.pid) end -- priv1: WHISPER replies to the last whisper
      local e = self.log:add({ kind = "chat", pid = msg.pid, name = P.cleanText(msg.name, 16) or "?",
                               text = text, t = self:now(), ch = ch, to = tonumber(msg.to), v = mem and mem.v or nil })
      self:push({ kind = "chat", pid = msg.pid, name = e.name, text = text, ch = ch })
    end
  elseif t == "w_emote" then
    if P.EMOTE_SET[msg.e] then
      local m = self.members[msg.pid]
      if m then m.emote = { e = msg.e, at = self:now() } end
      self:push({ kind = "emote", pid = msg.pid, e = msg.e })
    end
  elseif t == "w_notice" then
    local text = P.cleanText(msg.text, 80)
    if text then
      self.log:add({ kind = "notice", text = text, t = self:now() })
      self:push({ kind = "notice", text = text })
    end
  elseif t == "w_invite" then
    local iid = tonumber(msg.iid)
    if iid and P.MODES[msg.mode] then
      local inv = { iid = iid, from = msg.from, name = P.cleanName(msg.name) or "?",
                    mode = msg.mode, at = self:now() }
      self.incoming[iid] = inv
      self:push({ kind = "invite", iid = iid, from = msg.from, name = inv.name, mode = msg.mode })
    end
  elseif t == "w_invited" then
    if self.pendingInvite then self.pendingInvite.iid = tonumber(msg.iid) end
  elseif t == "w_answer" then
    local iid = tonumber(msg.iid)
    if self.incoming[iid] then
      -- an invite to us that was withdrawn or ran out
      self.incoming[iid] = nil
      self:push({ kind = "withdrawn", iid = iid, reason = msg.reason })
    elseif self.pendingInvite and (self.pendingInvite.iid == iid or iid == 0 or self.pendingInvite.iid == nil) then
      local inv = self.pendingInvite
      if not msg.ok then self.pendingInvite = nil end
      self:push({ kind = "answer", iid = iid, ok = msg.ok and true or false, reason = msg.reason,
                  to = inv.to, mode = inv.mode })
    end
  elseif t == "w_session" then
    local sid = tonumber(msg.sid)
    if sid and msg.mode == "svc" then
      local ref = tonumber(msg.ref) or -1
      local wait = self.serviceWaits[ref]
      self.serviceWaits[ref] = nil
      if wait then
        local ch = wait.ch
        ch.sid, ch.paired = sid, true
        self.sessions[sid] = ch
        local queued = ch.outbox or {}
        ch.outbox = {}
        for _, m in ipairs(queued) do ch:send(m) end
        if wait.cb then pcall(wait.cb, ch) end
      else
        -- nobody asked (or they gave up): close it at the host
        self:send({ type = "w_end", sid = sid })
      end
    elseif sid then
      local ch = setmetatable({ client = self, sid = sid, inbox = {}, paired = true,
                                closed = false, error = nil,
                                mode = msg.role == "host" and "hosting" or "joining",
                                peer = msg.peer, peerName = msg.peerName,
                                linkMode = msg.mode, role = msg.role, pump = self.pump },
                               SessionChannel)
      self.sessions[sid] = ch
      self.pendingInvite = nil
      self:push({ kind = "session", sid = sid, channel = ch, mode = msg.mode,
                  role = msg.role, peer = msg.peer, peerName = ch.peerName })
    end
  elseif t == "w_relay" then
    local s = self.sessions[tonumber(msg.sid) or -1]
    if s and type(msg.m) == "table" then
      local inbox = s.inbox
      if #inbox < 1024 then inbox[#inbox + 1] = msg.m end
    end
  elseif t == "w_end" then
    local sid = tonumber(msg.sid) or -1
    local s = self.sessions[sid]
    if s then
      s.closed = true
      s.error = s.error or nil
      s.endReason = msg.reason
      self.sessions[sid] = nil
      if msg.reason and msg.reason ~= "partner left" and msg.reason ~= "closed" then
        self.log:add({ kind = "notice", text = ("Link stopped: %s"):format(tostring(msg.reason)),
                       t = self:now() })
      end
      self:push({ kind = "ended", sid = sid, reason = msg.reason })
    elseif tonumber(msg.ref) and self.serviceWaits[tonumber(msg.ref)] then
      -- a service that could not open
      local wait = self.serviceWaits[tonumber(msg.ref)]
      self.serviceWaits[tonumber(msg.ref)] = nil
      wait.ch.closed = true
      wait.ch.error = tostring(msg.reason or "closed")
      if wait.cb then pcall(wait.cb, nil, msg.reason) end
    end
  end
end

-- ------------------------------------------------------------ update

function WorldClient:update()
  if self.state == "closed" then return self.state end
  if self.state == "in" then self:pullGroup() end -- priv2: GROUP lines from other worlds (Social's poll)
  if self.job and not self.net then
    local st = self.job:update()
    if st == "connected" then
      self.net = self.job.channel
      self.state = "greeting"
      self.path = self.job.path
    elseif st == "failed" then
      self:close("timeout", self.job.reason and ("Couldn't reach the world.\n" .. self.job.reason)
                            or P.REFUSALS.timeout)
      return self.state
    else
      return self.state
    end
  end
  local net = self.net
  if not net then return self.state end
  net:update()
  for _, msg in ipairs(net:poll()) do
    self:handle(msg)
    if self.state == "closed" then return self.state end
  end
  if net.closed and self.state ~= "closed" then
    self:close("lost", self.state == "in" and "The connection to the world was lost."
                       or ("Couldn't join the world." .. (net.error and ("\n" .. tostring(net.error)) or "")))
  end
  -- an invite the host never answered (the host expires its own copy too)
  local inv = self.pendingInvite
  if inv and self:now() - inv.at > P.INVITE_TTL + 5 then
    self.pendingInvite = nil
    self:push({ kind = "answer", ok = false, reason = "no answer", to = inv.to, mode = inv.mode })
  end
  return self.state
end

return WorldClient
