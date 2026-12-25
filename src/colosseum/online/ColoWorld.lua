-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE WORLDS FOR COLOSSEUM (online round 1): the session.
--
-- The same worlds every other game in the launcher plays in (WS8:
-- src/online/world/WorldHost + WorldClient, the same codes, the same hub
-- worlds), driven from the Colosseum runtime instead of the 2D Game stack
-- that src/online/world/OnlineWorld is built around. What differs:
--   * the hello is ColoCompat's (family "colosseum", mapSet "orre")
--   * the position is ColoPos's (room name + floor x / z + facing)
--   * the look is ColoLook's (a character-table row + a tint)
--   * there is no stack: invites, notices and chat go to ColoOnline's
--     overlay through CW.notices / the client's chat log
--
--   CW.hostWorld(ctx, spec)  -> session | nil, why  (this game hosts)
--   CW.joinWorld(ctx, code)  -> session | nil, why
--   CW.tick(ctx)             every frame (idempotent)
--   CW.leave()               (a host closes its world)
--   CW.client(), CW.isIn(), CW.inviteCode()
-- ctx = { name = string, look = table, pos = function() -> w_pos fields }

local P = require("src.online.world.WorldProtocol")
local Logger = require("src.core.Logger")

local CW = {}

CW.session = nil
CW.notices = {}
CW.connectorDefaults = { port = 7777, portMap = true, lanBeacon = true }

function CW.current() return CW.session end
function CW.client() return CW.session and CW.session.client end
function CW.isIn()
  local c = CW.client()
  return c ~= nil and c.state == "in"
end
function CW.isHost() return CW.session ~= nil and CW.session.host ~= nil end

function CW.say(text)
  if text then CW.notices[#CW.notices + 1] = tostring(text) end
end

function CW.popNotice() return table.remove(CW.notices, 1) end

local function newClient(ctx, opts)
  local Compat = require("src.colosseum.online.ColoCompat")
  local name = P.cleanName(ctx.name) or "WES"
  local look = ctx.look or {}
  local hello = Compat.hello(name, look, Compat.worldGame()) -- hubw1: XD worlds are XD's own
  local WorldClient = require("src.online.world.WorldClient")
  local c = WorldClient.new({
    net = opts.net, job = opts.job, name = name, tid = tonumber(ctx.tid) or 0, look = look,
    pos = ctx.pos and ctx.pos() or nil,
    hello = function() return hello end,
    -- round 9: a COLOSSEUM+ run is its own player (ColoPlus9.identity: vanilla = Identity.forWorld)
    identity = function(worldId) return require("src.colosseum.online.ColoPlus9").identity(worldId) end,
    pass = opts.pass, -- priv3: w_hello.pass (WorldGate guest code)
  })
  c.pump = function() CW.tick() end
  return c, hello
end

-- Connector.host options: the player's online settings (LinkState reads
-- them, as for every game) over the defaults; never the relay
function CW.hostOptions(ctx)
  local out = {}
  for k, v in pairs(CW.connectorDefaults) do out[k] = v end
  local ok, opts = pcall(function()
    -- the launcher's hub (when it runs or a friend's is saved) stands in for
    -- the settings' hub, as LauncherHub.installGame arranges for every game
    pcall(function() require("src.online.LauncherHub").patchLinkState() end)
    local LinkState = require("src.link.LinkState")
    local game = require("src.colosseum.online.ColoOptions").fakeGame(ctx and ctx.name)
    return LinkState.hostOptions(LinkState.settings(game))
  end)
  if ok and type(opts) == "table" then for k, v in pairs(opts) do out[k] = v end end
  out.allowRelay, out.relayHost = false, false
  return out
end

-- upd6: the Link Hub relay this player uses (settings RELAY on: the hub in
-- their online settings, else the default one) -- nil with RELAY off.
-- A world host listens there (friends outside its network join through it
-- when the router never opened the port); a joiner falls back to it.
function CW.relayAddress(ctx)
  local ok, s = pcall(function()
    pcall(function() require("src.online.LauncherHub").patchLinkState() end)
    local LinkState = require("src.link.LinkState")
    local game = require("src.colosseum.online.ColoOptions").fakeGame(ctx and ctx.name)
    return LinkState.settings(game)
  end)
  if ok and type(s) == "table" and s.allowRelay == false then return nil end
  local addr = ok and type(s) == "table" and type(s.hubAddress) == "string" and s.hubAddress ~= "" and s.hubAddress or nil
  return addr or require("src.link.Net").defaultRelayAddress()
end

-- a relay room code for the NEXT join (Discord invites carry it: InviteLink "~ROOM")
CW.nextJoinRelay = nil

-- upd6: what the host should know about reaching its world, once the
-- router has answered (nil while it is still asking): plain words, no address
function CW.reachNote(host)
  return host.reachNote and host:reachNote() or nil -- src/online/world/WorldHost.lua
end

function CW.defaultCap()
  local o = require("src.colosseum.online.ColoOptions").online()
  return P.clampCap(tonumber(o.worldCap) or P.DEFAULT_CAP)
end

function CW.hostWorld(ctx, spec)
  spec = spec or {}
  if CW.session then CW.leave() end
  local WorldHost = require("src.online.world.WorldHost")
  local WorldStore = require("src.online.world.WorldStore")
  local store = spec.store or WorldStore.new()
  local world = spec.worldId and store:open(spec.worldId)
  if not world then
    world = store:create({ name = spec.name or ((P.cleanName(ctx.name) or "WES") .. "'S ORRE"),
                           cap = spec.cap or CW.defaultCap(), public = spec.public, filter = spec.filter })
  end
  -- round 8: Gen 3 players may join while this host has GEN 3 LINKS on (ColoCross8.worldAllows)
  world.crossPlay = require("src.colosseum.online.ColoGen3").enabled() or nil
  local client, hello = newClient(ctx, {})
  local copts = CW.hostOptions(ctx)
  for k, v in pairs(spec.connector or {}) do copts[k] = v end
  -- round 2: this host checks Colosseum trade / battle messages (ColoLink)
  pcall(function() require("src.colosseum.online.ColoLink").installHostCheck() end)
  local okH, host = pcall(WorldHost.new, { world = world, store = store, hello = hello, data = nil,
                                           connector = copts, relayListen = CW.relayAddress(ctx) }) -- upd6
  if not okH then return nil, tostring(host) end
  if spec.gate ~= false then pcall(function() require("src.online.world.WorldGate").attach(host, spec.gate) end) end -- priv3: MY GAME private / friends / public at admission (as OnlineWorld.hostWorld)
  client.net = host:localClientNet()
  client.state = "greeting"
  pcall(function() require("src.colosseum.online.ObaseService").register(host) end) -- obase1: players in this world see each other's Colosseum+ outposts
  -- the 4-player multi relay and the like stay off (Colosseum's trades and
  -- battles are two-player sessions: ColoLink)
  CW.session = { host = host, client = client, store = store, world = world, ctx = ctx, startedAt = os.time() }
  Logger.info("colosseum world: hosting %q (cap %d)", tostring(world.name), world.cap)
  return CW.session
end

function CW.joinWorld(ctx, invite, opts)
  opts = opts or {}
  if CW.session then CW.leave() end
  local InviteCode = require("src.online.InviteCode")
  local Util = require("src.online.net.Util")
  local pass = type(opts.pass) == "string" and opts.pass or nil -- priv3: a PRIVATE / FRIENDS world's guest code
  if type(invite) == "string" then
    local code, p = require("src.online.world.WorldGate").splitCode(invite) -- priv3: "<world code>+<guest code>"
    if p then invite, pass = code, p end
    local decoded, why = InviteCode.findInText and InviteCode.findInText(invite, Util.lanIP())
    if not decoded then decoded, why = InviteCode.decode(invite, Util.lanIP()) end
    if not decoded then return nil, why or "That code doesn't read." end
    invite = decoded
  end
  if type(invite) ~= "table" then return nil, "no code" end
  if invite.kind ~= "world" and invite.kindId ~= 1 then return nil, "That is not a world code." end
  local Connector = require("src.online.net.Connector")
  -- upd6: a relay room from the invite (Discord's join secret "~ROOM"): when
  -- the host's address can't be reached, the ladder's last rung joins the
  -- host through the relay instead of failing
  local room = opts.relayRoom or CW.nextJoinRelay
  CW.nextJoinRelay = nil
  -- a typed code has no room: the hub finds the host's listener by the code's session number
  local relayAddr = CW.relayAddress(ctx)
  if room and relayAddr then invite.room = room end
  local okJ, job = pcall(Connector.join, invite, { maxPeers = 1, port = opts.port, driver = opts.driver,
                                                  timeouts = opts.timeouts,
                                                  allowRelay = relayAddr and (room or invite.nonce) and true or false,
                                       relayNonce = (not room) and invite.nonce or nil,
                                                  relayAddress = relayAddr })
  if not okJ then return nil, tostring(job) end
  local client = newClient(ctx, { job = job, pass = pass }) -- priv3: + guest code
  CW.session = { client = client, invite = invite, ctx = ctx, startedAt = os.time() }
  return CW.session
end

-- priv3: the hosted world's GUEST CODE row (ColoScreens): value + NEW CODE
function CW.guestLabel()
  local s = CW.session
  return require("src.online.world.WorldGate").label(s and s.host and s.host.gate)
end
function CW.newGuestCode()
  local s = CW.session
  local g = s and s.host and s.host.gate
  local _, live = CW.guestLabel()
  return live and g:newGuestCode() or nil
end

function CW.inviteCode()
  local s = CW.session
  if not (s and s.host) then return nil end
  local c = s.host.connector
  if not c or c.state == "starting" or c.pending then return nil, "starting" end
  if c.state == "failed" then return nil, c.reason end
  local fields = s.host:inviteFields()
  if not fields then return nil, "no address" end
  if s.codeFor ~= c then
    local InviteCode = require("src.online.InviteCode")
    local display, _, warning = InviteCode.encode(fields)
    s.code, s.codeWarning, s.codeFor = display, warning, c
  end
  return s.code, s.codeWarning
end

function CW.finish(text)
  local s = CW.session
  if not s then return end
  CW.session = nil
  if s.host then pcall(s.host.close, s.host) end
  if s.client and s.client.state ~= "closed" then pcall(s.client.close, s.client, "left") end
  if text and not s.quiet then CW.say(text) end
  CW.lastEnded = { text = text, at = os.time() }
end

function CW.leave()
  local s = CW.session
  if not s then return end
  s.quiet = true
  if s.client then pcall(s.client.leave, s.client) end
  CW.tick()
  CW.finish(nil)
end

-- round 2: invites, answers and link sessions go to the overlay
-- (ColoOnline sets CW.linkHandler: trades and battles, ColoLink); without
-- one an invite is turned down and a session closed
CW.linkHandler = nil

-- events the overlay wants (chat lines are in client.log already)
local function dispatch(s, ev)
  local k = ev.kind
  if (k == "invite" or k == "answer" or k == "session" or k == "withdrawn") and CW.linkHandler then
    local ok, err = pcall(CW.linkHandler, ev, s)
    if ok then return end
    Logger.warn("colosseum world: link event %s failed: %s", tostring(k), tostring(err))
  end
  if k == "invite" then
    pcall(s.client.answer, s.client, ev.iid, false)
    CW.say(("%s asked to %s.\nColosseum can't link for that here."):format(tostring(ev.name), tostring(ev.mode)))
  elseif k == "session" then
    if ev.channel then pcall(ev.channel.close, ev.channel) end
  elseif ev.kind == "notice" then
    CW.say(ev.text)
  elseif ev.kind == "closed" then
    s.closedText = ev.text
  elseif ev.kind == "welcome" then
    s.welcomed = true
  end
end

local ticking = false
function CW.tick()
  local s = CW.session
  if not s or ticking then return end
  ticking = true
  local ok, err = pcall(function()
    if s.host then s.host:update() end
    s.client:update()
    if s.host then s.host:update() end
    -- where this player stands (WorldClient rate-limits and heartbeats)
    if s.client.state == "in" and s.ctx and s.ctx.pos then
      local pos = s.ctx.pos()
      if pos then s.client:setPosition(pos) end
    end
    for _, ev in ipairs(s.client:events()) do dispatch(s, ev) end
    if s.host and s.host.state == "failed" then
      s.client:close("failed", "Couldn't open the world:\n" .. tostring(s.host.reason))
    end
    -- upd6: the host is told, once, how friends outside its network get in
    if s.host and not s.relayNoted then
      local note = CW.reachNote(s.host)
      if note then s.relayNoted = true CW.say(note) Logger.info("colosseum world: %s", note) end
    end
    if s.client.state == "closed" then CW.finish(s.closedText or s.client.reason) end
  end)
  ticking = false
  if not ok then
    Logger.warn("colosseum world: tick failed: %s", tostring(err))
    CW.tickErrors = (CW.tickErrors or 0) + 1
    if CW.tickErrors > 30 then CW.finish("The world stopped:\n" .. tostring(err)) end
  end
end

-- this player's look changed (MY LOOK)
function CW.setLook(look)
  local s = CW.session
  if s and s.ctx then s.ctx.look = look end
  local c = CW.client()
  if c and c.state == "in" then c:setLook(look) end
end

-- the other members standing in `room` (pid -> member)
function CW.membersIn(room)
  local c = CW.client()
  local out = {}
  if not (c and c.state == "in") then return out end
  for pid, m in pairs(c.members) do
    if pid ~= c.you and m.pos and m.pos.m == room then out[pid] = m end
  end
  return out
end

return CW
