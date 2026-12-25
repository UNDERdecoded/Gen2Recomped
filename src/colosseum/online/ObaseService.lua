-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE-BASES-1 (COLOSSEUM_PLUS.md 43.47): the world service "obase" - players online together see each other's -- obase1
-- Colosseum+ outposts at their real claim spots, without the Link Hub's outpost service.
--
-- A WorldHost service (registerService, like "coop"): a Colosseum-hosted world registers it (ColoWorld.hostWorld, one line),
-- the launcher's hub world and the Link Hub server register it in src/online/hub/WorldEmbed.lua (one line). A world without
-- it (an older host / hub) is simply never asked (WorldClient:hasService); nothing else in the world protocol changes.
--
-- Wire (inside the service channel; every field checked, unknown types dropped):
--   member -> service   ob_put  { room, s (an OB2 base string, <= MAX_S), plot, sig }   one of the member's own bases
--                       ob_del  { room }                                               that base is gone
--                       ob_want { room }                                               "I am on this road now" (nil = none)
--   service -> member   ob_hi   { v, you }
--                       ob_base { from, id, name, room, s, plot, sig }                 another member's base on your road
--                       ob_gone { from, room }                                         (room nil = all of that member's)
-- The service keeps each member's bases (<= MAX_ROOMS, <= MAX_S characters each, a put per room at most every PUT_GAP s)
-- and sends a member only the bases of the road it is on (its ob_want), at most MAX_SEND a road.

local S = {}
S.NAME = "obase"
S.V = 1
S.MAX_S = 32000        -- OutpostNet.MAX2
S.MAX_I14 = 16000      -- the base's interiors (BUILD-14), optional `i14` beside `s`
S.MAX_ROOMS = 16
S.MAX_SEND = 8
S.PUT_GAP = 2
S.MAX_PER_UPDATE = 24

local function cleanRoom(r)
  if type(r) ~= "string" or #r > 40 or not r:match("^[%w_:]+$") then return nil end
  return r
end
S.cleanRoom = cleanRoom
local function cleanSig(s) return type(s) == "string" and s:sub(1, 48) or tostring(tonumber(s) or 0) end
local function cleanPlot(p) p = tonumber(p); if not p or p ~= p then return nil end; return math.max(16, math.min(320, math.floor(p))) end
S.cleanPlot = cleanPlot

function S.new(opts)
  opts = opts or {}
  local svc = { members = {}, stats = { msgs = 0, puts = 0, sent = 0, refused = 0 },
                clock = opts.clock or function() return os.clock() end }

  local function send(pid, msg)
    local m = svc.members[pid]
    if m and not m.ch.closed then m.ch:send(msg); svc.stats.sent = svc.stats.sent + 1 end
  end
  local function baseMsg(from, room, b)
    local m = svc.members[from]
    return { type = "ob_base", from = from, id = m and m.id, name = m and m.name, room = room, s = b.s, plot = b.plot, sig = b.sig, i14 = b.i14 }
  end
  -- priv1: a hub world's view modes (WorldVis): GROUP ONLY / FRIENDS ONLY limit whose bases you see (and who sees yours)
  local function visible(to, from)
    local v = svc.host and svc.host.vis
    return not v or v:canSeePid(to, from)
  end
  svc.visible = visible
  function svc.onVisibility(viewer, subject, shown) -- priv1: WorldVis.refresh tells every service when a pair changes
    if not shown then return send(viewer, { type = "ob_gone", from = subject }) end
    local o, m = svc.members[viewer], svc.members[subject]
    if o and m and o.want and m.bases[o.want] then send(viewer, baseMsg(subject, o.want, m.bases[o.want])) end
  end
  -- every base on `room` from the others, to `pid`
  local function sendRoad(pid, room)
    local n = 0
    for from, m in pairs(svc.members) do
      if from ~= pid and m.bases[room] and visible(pid, from) then -- priv1
        send(pid, baseMsg(from, room, m.bases[room]))
        n = n + 1
        if n >= S.MAX_SEND then break end
      end
    end
  end

  local H = {}
  function H.ob_put(pid, msg)
    local m = svc.members[pid]
    local room = cleanRoom(msg.room)
    if not (room and type(msg.s) == "string" and #msg.s <= S.MAX_S and msg.s:sub(1, 4) == "OB2|") then svc.stats.refused = svc.stats.refused + 1; return end
    local now = svc.clock()
    local old = m.bases[room]
    if old and now - (old.t or -1e9) < S.PUT_GAP then svc.stats.refused = svc.stats.refused + 1; return end
    if not old then
      local n = 0
      for _ in pairs(m.bases) do n = n + 1 end
      if n >= S.MAX_ROOMS then svc.stats.refused = svc.stats.refused + 1; return end
    end
    local b = { s = msg.s, plot = cleanPlot(msg.plot), sig = cleanSig(msg.sig), t = now }
    if type(msg.i14) == "string" and #msg.i14 <= S.MAX_I14 then b.i14 = msg.i14 end -- (BUILD-14's interiors: an opaque string, checked by the receiver)
    m.bases[room] = b
    svc.stats.puts = svc.stats.puts + 1
    for to, o in pairs(svc.members) do if to ~= pid and o.want == room and visible(to, pid) then send(to, baseMsg(pid, room, b)) end end -- priv1
  end
  function H.ob_del(pid, msg)
    local m = svc.members[pid]
    local room = cleanRoom(msg.room)
    if not (room and m.bases[room]) then return end
    m.bases[room] = nil
    for to, o in pairs(svc.members) do if to ~= pid and o.want == room and visible(to, pid) then send(to, { type = "ob_gone", from = pid, room = room }) end end -- priv1
  end
  function H.ob_want(pid, msg)
    local m = svc.members[pid]
    local room = msg.room ~= nil and cleanRoom(msg.room) or nil
    m.want = room
    if room then sendRoad(pid, room) end
  end

  function svc.open(ch, member)
    local pid = member and member.pid or (#svc.members + 1)
    local old = svc.members[pid]
    if old and old.ch ~= ch then pcall(old.ch.close, old.ch) end
    local id = member and type(member.id) == "string" and member.id:gsub("[^%w]", ""):sub(1, 16) or nil
    svc.members[pid] = { ch = ch, name = tostring(member and member.name or "?"):sub(1, 12), id = id, bases = {}, want = nil }
    ch:send({ type = "ob_hi", v = S.V, you = pid })
  end

  function svc.update()
    for pid, m in pairs(svc.members) do
      local msgs = m.ch:poll() or {}
      for i = 1, math.min(#msgs, S.MAX_PER_UPDATE) do
        local msg = msgs[i]
        local h = type(msg) == "table" and H[msg.type]
        if h then svc.stats.msgs = svc.stats.msgs + 1; pcall(h, pid, msg) end
      end
      if m.ch.closed then
        svc.members[pid] = nil
        for to in pairs(svc.members) do send(to, { type = "ob_gone", from = pid }) end
      end
    end
  end

  function svc.close()
    for _, m in pairs(svc.members) do pcall(m.ch.close, m.ch) end
    svc.members = {}
  end

  return svc
end

-- WorldHost:registerService("obase", ...) - safe to call on any host; once per host
function S.register(host, opts)
  if not (host and host.registerService) then return nil end
  if host.services and host.services[S.NAME] then return host.services[S.NAME] end
  local svc = S.new(opts)
  svc.host = host -- priv1: the host's view modes (host.vis, WorldVis) gate whose bases are sent
  host:registerService(S.NAME, svc)
  return svc
end

return S
