-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM AND GEN 3 PLAYERS IN ONE WORLD (online round 8).
--
-- A WS8 world admits members of the host's own family and map set only
-- (WorldHost.admission). Colosseum and the Gen 3 cartridge ports
-- (R/S/E "rse", FR/LG "frlg") already link one to one (ColoGen3Link trades,
-- ColoGen3Battle battles, CompatRules' "family" links: round 5-6); this
-- module lets them MEET in a world:
--
--   * ADMISSION (WorldHost.admission's one "-- online" line calls X.admit):
--     a Colosseum hello in a Gen 3 world, or a Gen 3 hello in a Colosseum
--     world, skips the family / map-set test and gets every other check the
--     host makes (protocol version, the WS3 verdict - "refused" still
--     refuses - modded games in a public world, id, bans, the cap). Any
--     other pair falls through to the host's own rules. A world record with
--     crossPlay = false keeps them out.
--   * THE MEETING ROOM: a world has no common map between the two, so the
--     cartridge ports' own cross-game room is used: the UNION ROOM screen
--     (src/online/LinkRooms.lua) publishes the position "@union" (for every
--     game on it) and lists the members standing there (A = TRADE / BATTLE
--     through GhostInteract). Colosseum's link lobby (Pyrite Colosseum's
--     hall, ColoLobby.ROOM) is that room here: while a non-Colosseum member
--     is in the world, a player in the hall publishes "@union" (x / z kept,
--     so other Colosseum players still see him where he stands), and the
--     hall shows the members in "@union": Colosseum players at their own
--     spots, Gen 3 players as VISITORS in a row before the counter.
--   * TALKING: chat, quick chat and emotes are world-wide already; the
--     visitors' bubbles show over their models. A / click on a visitor (or
--     PLAYERS > a name) opens the usual window: TRADE goes to the cartridge
--     (Colosseum hosts its trades: ColoGen3Link); a cartridge HOSTS its
--     battles (round 6), so BATTLE asks the visitor to invite - their
--     invite is accepted here and ColoGen3Battle joins.
--   * SESSIONS (ColoOnline's "session" event calls X.takeSession): the peer
--     is a Gen 3 member (its look is not Colosseum's) -> the cartridge
--     handshake as ColoDirect does it (guest: our hello at once, then the
--     host's; host: the guest's hello first) -> ColoOnline:startGen3.
--
-- RECONSTRUCTED (no disc / cartridge data): the visitors' spots (a row
-- X.VISITOR_DIST in front of the receptionist, X.VISITOR_GAP apart) and
-- their models (a person from MY LOOK's list, by the visitor's gender and
-- name). GEN 3 LINKS (default OFF) gates joining a Gen 3 world and every
-- link with a visitor, as it gates the direct codes.
-- No game data in this file.

local X = {}

X.UNION = "@union"
X.VISITOR_DIST, X.VISITOR_GAP = 34, 14
X.WAIT_HELLO = 20
X.FAMILIES = { rse = true, frlg = true }
X.stats = { admitted = 0, refused = 0, visitors = 0, sessions = 0, published = 0 }

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function CW() return require("src.colosseum.online.ColoWorld") end
local function G3() return require("src.colosseum.online.ColoGen3") end

-- ------------------------------------------------------------ who is who

-- a member's game is Colosseum when its look says so (the roster carries no family)
function X.isColo(member)
  local lk = type(member) == "table" and member.look or nil
  local av = type(lk) == "table" and lk.av or nil
  -- look2: XD's looks now say "xd" (ColoLook.wire); both are this runtime's players, not Gen 3 visitors
  return type(av) == "table" and (av.g == "colosseum" or av.g == "xd") -- look2 (was: av.g == "colosseum")
end

local function CR()
  local CompatRules = require("src.online.CompatRules")
  pcall(function() require("src.colosseum.online.ColoCompat").register() end)
  pcall(function() G3().registerCompat(CompatRules) end)
  return CompatRules
end

function X.familyOf(hello)
  if type(hello) ~= "table" then return nil end
  return hello.family or CR().familyOf(hello.game)
end

-- the two families make a cross-play pair (Colosseum + a Gen 3 family)
function X.crossPair(a, b)
  return (a == "colosseum" and X.FAMILIES[b or ""] == true) or (b == "colosseum" and X.FAMILIES[a or ""] == true)
end

-- ------------------------------------------------------------ admission (host side)

local function modded(hello)
  -- onlmods1: the same rule as WorldHost's public worlds -- only an "offline-only" mod keeps a game out
  local okW, WH = pcall(require, "src.online.world.WorldHost")
  if okW and type(WH) == "table" and WH.modded then return WH.modded(hello) end -- onlmods1
  for _, mod in ipairs((hello and hello.mods) or {}) do
    if not (type(mod) == "table" and mod.language and not mod.affectsLink) then return true end
  end
  return false
end

-- who opts in: a world record with crossPlay = true (a Colosseum player's
-- own world while its host has GEN 3 LINKS on: ColoWorld.hostWorld), or a
-- Link Hub's world (WorldEmbed: host.opts.serverCap) unless the record says
-- crossPlay = false or the hub runs with POKEPORT_HUB_CROSSPLAY=0. A Gen 3
-- player's own world never admits Colosseum players (its game has no say).
function X.worldAllows(host)
  local world = host.world or {}
  if world.crossPlay == true then return true end
  if world.crossPlay == false then return false end
  if host.opts and host.opts.serverCap then
    local v = os.getenv("POKEPORT_HUB_CROSSPLAY")
    return not (v and v ~= "" and v ~= "1" and v ~= "true")
  end
  return false
end

-- WorldHost.admission's hook: nil = not a cross pair (the host's own rules),
-- false = admitted, a string = the refusal code
function X.admit(host, member, msg)
  if type(host) ~= "table" or type(msg) ~= "table" then return nil end
  local h, mine = msg.hello, host.hello
  if type(h) ~= "table" or type(mine) ~= "table" then return nil end
  if not X.crossPair(X.familyOf(h), X.familyOf(mine)) then return nil end
  local world = host.world or {}
  if not X.worldAllows(host) then return nil end
  local P = require("src.online.world.WorldProtocol")
  local why
  if (tonumber(msg.v) or 0) ~= P.VERSION then why = "version" end
  if not why then
    local WH = require("src.online.world.WorldHost")
    local verdict = WH.verdict and WH.verdict(mine, h) or "family"
    if type(member) == "table" then member.verdict, member.cross = verdict, true end
    if verdict == "refused" then why = "refused" end
  end
  if not why and world.public and modded(h) then why = "modded" end
  if not why and (type(msg.id) ~= "string" or not msg.id:match("^%x+$") or #msg.id > 64) then why = "version" end
  if not why and host.memberBook and host.memberBook.bans and host.memberBook.bans[msg.id] then why = "banned" end
  if not why and host.count and host:count() >= (tonumber(world.cap) or P.DEFAULT_CAP or 16) then why = "full" end
  if why then X.stats.refused = X.stats.refused + 1 return why end
  X.stats.admitted = X.stats.admitted + 1
  return false
end

-- ------------------------------------------------------------ the meeting room (client side)

local function lobbyRoom() return require("src.colosseum.online.ColoLobby").ROOM end

function X.inLobby(f)
  return f ~= nil and f.rec ~= nil and f.rec.archive == lobbyRoom() and not f._ev34
end

-- is anyone in the world not a Colosseum player (or did we join a Gen 3 world)?
function X.crossNow()
  local s = CW().current()
  if s and s.cross then return true end
  local c = s and s.client
  if not (c and c.state == "in") then return false end
  for pid, m in pairs(c.members or {}) do
    if pid ~= c.you and not X.isColo(m) then return true end
  end
  return false
end

-- the position to publish: the hall becomes "@union" while it matters
function X.publish(f, p)
  if p and X.inLobby(f) and X.crossNow() then
    p.m = X.UNION
    X.stats.published = X.stats.published + 1
  end
  return p
end

local function hash(s)
  local h = 5381
  s = tostring(s or "")
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 2147483647 end
  return h
end

-- a person from MY LOOK's list for a visitor (their gender when they say it; never Wes)
function X.visitorRow(f, member)
  local Look = require("src.colosseum.online.ColoLook")
  local ok, list = pcall(Look.choices, f)
  if not ok or type(list) ~= "table" or #list == 0 then return Look.PLAYER_ROW end
  local gender = type(member) == "table" and type(member.look) == "table" and member.look.gender or nil
  local pool = {}
  for _, c in ipairs(list) do
    if c.id ~= Look.PLAYER_ROW and (gender == nil or (gender == "girl") == (c.female == true)) then pool[#pool + 1] = c end
  end
  if #pool == 0 then for _, c in ipairs(list) do if c.id ~= Look.PLAYER_ROW then pool[#pool + 1] = c end end end
  if #pool == 0 then return Look.PLAYER_ROW end
  return pool[hash(member and member.name) % #pool + 1].id
end

function X.visitorLook(f, member)
  local LP = require("src.colosseum.online.ColoLookParts")
  local Look = require("src.colosseum.online.ColoLook") -- look2: the row is the viewer's own game's
  return { av = { v = Look.WIRE_V, g = (Look.slot() == Look.XD) and Look.XD or Look.GAME, r = "npc", s = LP.encodeKey(X.visitorRow(f, member), nil) } } -- look2 (was v = 1, g = "colosseum")
end

-- the k-th visitor's spot (x, z, facing): a row in front of the counter
function X.visitorSpot(f, k)
  local Lobby = require("src.colosseum.online.ColoLobby")
  local npc = Lobby.receptionist(f)
  local ax, az, face
  if npc then ax, az, face = npc.x, npc.z, npc.homeFacing or npc.facing or 0
  else
    local p = f and f.player
    ax, az, face = p and p.x or 0, p and p.z or 0, 180
  end
  local r = math.rad(face or 0)
  local fx, fz = math.sin(r), math.cos(r)          -- the way the counter faces
  local sx, sz = fz, -fx                            -- along the counter
  local side = (k % 2 == 1) and 1 or -1
  local off = side * X.VISITOR_GAP * math.ceil(k / 2)
  local x = ax + fx * X.VISITOR_DIST + sx * off
  local z = az + fz * X.VISITOR_DIST + sz * off
  return x, z, ((face or 0) + 180) % 360
end

-- CW.membersIn's addition for the hall: "@union" members (copies; the roster is untouched)
function X.unionMembers(f, c, room)
  local out = {}
  if not (c and c.members and X.inLobby(f)) then return out end
  local Pos = require("src.colosseum.online.ColoPos")
  local pids = {}
  for pid, m in pairs(c.members) do
    if pid ~= c.you and type(m) == "table" and m.pos and m.pos.m == X.UNION then pids[#pids + 1] = pid end
  end
  table.sort(pids)
  local k = 0
  for _, pid in ipairs(pids) do
    local m = c.members[pid]
    local copy = {}
    for key, v in pairs(m) do copy[key] = v end
    if X.isColo(m) then
      local pos = {}
      for key, v in pairs(m.pos) do pos[key] = v end
      pos.m = room
      copy.pos = pos
    else
      k = k + 1
      local x, z, face = X.visitorSpot(f, k)
      local pos = Pos.encode(room, x, z, face, "walk", false)
      if pos then pos.s = k end
      copy.pos = pos
      copy.look = X.visitorLook(f, m)
      copy.visitor = true
      X.stats.visitors = X.stats.visitors + 1
    end
    if copy.pos then out[pid] = copy end
  end
  return out
end

-- ------------------------------------------------------------ the links

-- the cartridge handshake on a world session with a Gen 3 member (true: taken)
function X.takeSession(co, ev)
  local c = CW().client()
  local m = c and c.members and c.members[ev.peer]
  if not m or X.isColo(m) then return false end
  if not G3().enabled() then
    pcall(ev.channel.close, ev.channel)
    co:say("Turn on GEN 3 LINKS (LINK menu) to link with " .. tostring(m.name) .. ".")
    return true
  end
  local p = { co = co, ev = ev, ch = ev.channel, role = ev.role, mode = ev.mode, t = now(),
              peerName = tostring(m.name or ev.peerName or "?") }
  if ev.role == "guest" then
    -- a cartridge host reads the first message: our hello at once (trade + battle, round 6's)
    local name = co:playerName()
    pcall(ev.channel.send, ev.channel, require("src.colosseum.online.ColoGen3Battle").hello(name))
    p.helloSent = true
  elseif ev.mode == "battle" then
    pcall(ev.channel.send, ev.channel, { type = "bye" })
    pcall(ev.channel.close, ev.channel)
    if co.waiting then co:pop(co.waiting); co.waiting = nil end
    co:say(("A GEN 3 game hosts its own battles: ask %s to invite you to BATTLE."):format(p.peerName))
    return true
  end
  X.pending = p
  X.stats.sessions = X.stats.sessions + 1
  co:note(("Linking with %s..."):format(p.peerName))
  return true
end

function X.fail(p, text)
  X.pending = nil
  pcall(p.ch.close, p.ch)
  if p.co.waiting then p.co:pop(p.co.waiting); p.co.waiting = nil end
  p.co:say(text)
end

-- every frame (ColoOnline's pre-update): the pending handshake
function X.tick(co)
  local p = X.pending
  if not p then return end
  local ch = p.ch
  if ch.update then pcall(ch.update, ch) end
  local ok, msgs = pcall(ch.poll, ch)
  if ok and type(msgs) == "table" and #msgs > 0 then
    for i, m in ipairs(msgs) do
      if type(m) == "table" and m.type == "hello" then
        local fam, why = G3().acceptsHello(m)
        if not fam then return X.fail(p, why) end
        local rest = {}
        for j = i + 1, #msgs do rest[#rest + 1] = msgs[j] end
        local D = require("src.colosseum.online.ColoDirect")
        local mode = p.role == "guest" and m.mode or p.mode
        if mode ~= "trade" and mode ~= "battle" then return X.fail(p, "That game wants a link Colosseum can't do.") end
        X.pending = nil
        co:startGen3({ channel = D.replay(ch, rest), role = p.role, mode = mode, gen3 = true, hello = m,
                       helloSent = p.helloSent, peerName = p.peerName })
        return
      end
      if type(m) == "table" and m.type == "bye" then return X.fail(p, p.peerName .. " left the link.") end
    end
  end
  if ch.closed then return X.fail(p, "The link was closed.") end
  if now() - p.t > X.WAIT_HELLO then return X.fail(p, "The other game didn't answer.") end
end

-- ------------------------------------------------------------ worlds to join

local function knownWorlds()
  local out = {}
  local okL, LH = pcall(require, "src.online.LauncherHub")
  if not okL then return out end
  local okS, st = pcall(LH.status)
  if okS and type(st) == "table" and LH.running() then
    for _, w in ipairs((st.hub and st.hub.worlds) or st.worlds or {}) do out[#out + 1] = w end
    if #out == 0 and st.world then out[1] = st.world end
  end
  local okC, cfg = pcall(LH.config)
  local fr = okC and cfg and cfg.friend
  if fr then for _, w in ipairs(LH.hubWorlds(fr)) do out[#out + 1] = w end end
  return out
end
X.knownWorlds = knownWorlds

-- a Gen 3 game's world on a hub this device knows: code, name, game
function X.gen3World(list)
  for _, w in ipairs(list or knownWorlds()) do
    if w.code and w.game and X.FAMILIES[CR().familyOf(w.game) or ""] then return w.code, w.name or "GEN 3 WORLD", w.game end
  end
  return nil
end

-- LINK > GEN 3 PLAZA: join that world (marked cross: the hall is "@union" at once)
function X.joinGen3(co, code)
  local ok, why = co:joinWorld(code)
  if ok then
    local s = CW().current()
    if s then s.cross = true end
  end
  return ok, why
end

-- ------------------------------------------------------------ the official server's world

-- LINK > OFFICIAL WORLD: ping the official hub (LauncherHub.probe), then join
-- the world it runs for Colosseum (LH.worldFor), else (GEN 3 LINKS on) its
-- Gen 3 world. Its address is never shown (OfficialHub.mask on every text).
function X.officialEnabled()
  local ok, OH = pcall(require, "src.online.OfficialHub")
  return ok and OH.enabled() or false
end

function X.joinOfficial(co)
  local okO, OH = pcall(require, "src.online.OfficialHub")
  local okL, LH = pcall(require, "src.online.LauncherHub")
  if not (okO and okL and OH.enabled()) then co:say("The official server isn't available.") return false end
  local okP, err = pcall(LH.probe, OH.invite())
  if not okP then co:say(OH.mask(tostring(err))) return false end
  X.official = { t = now(), co = co }
  co:note("Calling the official server...")
  return true
end

X.OFFICIAL_WAIT = 15
-- the world an official pong offers Colosseum: code, cross (a Gen 3 world)
function X.officialWorld(pong, gen3On)
  local LH = require("src.online.LauncherHub")
  local myGame = require("src.colosseum.online.ColoCompat").worldGame() -- hubw1: XD asks for the XD world
  local code = LH.worldFor(pong, myGame)
  if code then return code, false end
  if gen3On and myGame ~= "xd" then -- hubw1: XD never visits a Gen 3 world (no XD <-> Gen 3 codec)
    local c2 = X.gen3World(LH.hubWorlds(pong))
    if c2 then return c2, true end
  end
  return nil
end

function X.pollOfficial()
  local o = X.official
  if not o then return end
  local OH = require("src.online.OfficialHub")
  local LH = require("src.online.LauncherHub")
  pcall(LH.pollProbe)
  local p = LH.probeState()
  if p and p.phase == "ok" and p.pong then
    X.official = nil
    local code, cross = X.officialWorld(p.pong, G3().enabled())
    if not code then o.co:say(("The official server has no world for %s yet."):format(require("src.colosseum.online.ColoCompat").worldGame() == "xd" and "XD" or "Colosseum")) return end -- hubw1
    local ok, why
    if cross then ok, why = X.joinGen3(o.co, code) else ok, why = o.co:joinWorld(code) end
    if not ok then o.co:say(OH.mask(tostring(why))) end
    return
  end
  if (p and p.phase == "failed") or now() - o.t > X.OFFICIAL_WAIT then
    X.official = nil
    o.co:say(OH.mask("Couldn't reach the official server" .. (p and p.why and (" (" .. tostring(p.why) .. ")") or "") .. "."))
  end
end

-- ------------------------------------------------------------ the players list

function X.whereLabel(m, co)
  -- onlplaces1: the room's place name from this disc (src/online/PlaceNames.member), never the room id ("M1_out")
  local okP, label = pcall(function()
    local GV = require("src.core.GameVersion")
    return require("src.online.PlaceNames").member(co, m, (GV.isXd and GV.isXd(GV.get())) and "xd" or "colosseum")
  end)
  if okP and type(label) == "string" then return label end
  local where = m and m.pos and m.pos.m or "-"
  if where == X.UNION then where = "UNION ROOM" elseif where ~= "-" then where = "ORRE" end -- onlplaces1: no raw id even on a failure
  return where
end

function X.gameTag(m)
  if X.isColo(m) then return "" end
  return " (GEN 3)"
end

-- ------------------------------------------------------------ install

function X.install(co)
  local Pos = require("src.colosseum.online.ColoPos")
  if not Pos._cross8 then
    local orig = Pos.ofField
    Pos._cross8 = orig
    Pos.ofField = function(f, ...)
      local p = orig(f, ...)
      local ok, q = pcall(X.publish, f, p)
      return ok and q or p
    end
  end
  local W = CW()
  if not W._cross8 then
    local orig = W.membersIn
    W._cross8 = orig
    W.membersIn = function(room, ...)
      local out = orig(room, ...)
      local okF, f = pcall(function() local c = require("src.colosseum.online.ColoOnline").current; return c and c:field() end)
      if okF and f and room == Pos.roomOf(f) then
        local ok, extra = pcall(X.unionMembers, f, W.client(), room)
        if ok then for pid, m in pairs(extra) do out[pid] = m end end
      end
      return out
    end
  end
  local okL, Lobby = pcall(require, "src.colosseum.online.ColoLobby")
  if okL and not Lobby._cross8 then
    local orig = Lobby.partners
    Lobby._cross8 = orig
    -- the counter's partners: Colosseum players in the hall, published as "@union" too
    Lobby.partners = function(members, you, room, ...)
      local out = orig(members, you, room, ...)
      local okF, f = pcall(function() local c = require("src.colosseum.online.ColoOnline").current; return c and c:field() end)
      if okF and f and X.inLobby(f) and room == Pos.roomOf(f) then
        for pid, m in pairs(members or {}) do
          if pid ~= you and type(m) == "table" and m.pos and m.pos.m == X.UNION and X.isColo(m) then
            out[#out + 1] = { pid = pid, name = tostring(m.name or "?") }
          end
        end
        table.sort(out, function(a, b) return tostring(a.name) < tostring(b.name) end)
      end
      return out
    end
  end
  if co and not co._cross8 then
    co._cross8 = true
    local o = co.preUpdate
    co.preUpdate = function(self, dt, ...)
      local r = o(self, dt, ...)
      pcall(X.tick, self)
      pcall(X.pollOfficial)
      return r
    end
  end
end

return X
