-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A LINK HUB WORLD FOR A ZELDA GAME (hubw1): A Link to the Past, The Minish
-- Cap. The Zelda games do not speak the Pokemon worlds' protocol (WorldHost);
-- their online play is a ROOM (src/online/zelda/ZeldaSession: a star, the
-- host relays snapshots and events). The hub's world for them is that room,
-- always on, hosted by the hub with no player of its own (ZeldaSession
-- `server = true`: up to 64 players, a relay thinned by where each player
-- stands, broadcast events limited to hi / emote / chat, chat filtered).
--
-- What a player gets is the game's own presence layer, unchanged: friends
-- as coloured Links walking their own Hyrule (alttp/Online, tmc/Net), emotes,
-- Minish Cap Kinstone fusion with whoever stands in front of you, and a chat
-- line (ZeldaLinkMenu SAY, shown by ZeldaRuntime). Joining: the launcher's
-- JOIN FRIEND > a hub > JOIN A WORLD > the game (LauncherHub pending "world"
-- -> ZeldaRuntime -> ZeldaLinkMenu), or the game's LINK PLAY > HUB WORLD.
--
-- The same face as WorldEmbed, so Hub.lua / HubThread / the Discord bot treat
-- it as any world: .game .code .world{name,cap} .transport .host{count,
-- roster, kick, members} :update() :snapshot() :inviteCode() :close().
-- The code is a WS2 world code (InviteCode kind "world": the hub's address,
-- the world's UDP port and its nonce), which ZeldaNet.joinRoom dials directly.
--
-- `data` (the game's imported data/generated, or "") is only checked for its
-- shape: a path that is not that game's cache skips THIS world (Hub.start
-- logs it, the other worlds run); "" is fine -- the room carries positions,
-- not game data. No game data here.

local Transport = require("src.online.net.Transport")
local Util = require("src.online.net.Util")
local InviteCode = require("src.online.InviteCode")
local Files = require("src.online.hub.Files")
local Session = require("src.online.zelda.ZeldaSession")

local ZeldaEmbed = {}
ZeldaEmbed.__index = ZeldaEmbed

-- the games and the file their imported data/generated always has
ZeldaEmbed.GAMES = {
  alttp = { marker = { "alttp_rooms.lua", "alttp_stage_rooms.done" }, label = "A Link to the Past" },
  minishcap = { marker = { "manifest.lua", "complete.txt" }, label = "The Minish Cap" },
}
ZeldaEmbed.DEFAULT_CAP = 32

function ZeldaEmbed.handles(game)
  if ZeldaEmbed.GAMES[game] then return true end
  local ok, GV = pcall(require, "src.core.GameVersion")
  local info = ok and GV.info and GV.info(game) or nil
  return type(info) == "table" and info.series == "zelda"
end

-- does `dir` look like that game's data/generated? ok, why
function ZeldaEmbed.checkData(dir, game)
  if type(dir) ~= "string" or dir == "" then return true end
  dir = Files.clean(dir)
  local g = ZeldaEmbed.GAMES[game]
  if not g then return true end
  for _, f in ipairs(g.marker) do
    if Files.exists(dir .. "/" .. f) then return true end
  end
  return false, ("%s has no %s (point it at that game's imported data/generated)"):format(dir, g.marker[1])
end

-- LauncherHub.installedGames: the imported Zelda games, so the launcher's own
-- hub can give them a world too
function ZeldaEmbed.addInstalled(out, root)
  if type(out) ~= "table" or type(root) ~= "string" or root == "" then return end
  local ok, GV = pcall(require, "src.core.GameVersion")
  for id, g in pairs(ZeldaEmbed.GAMES) do
    local have = false
    for _, e in ipairs(out) do if e.id == id then have = true end end
    local prefix = ok and GV.cachePrefix and GV.cachePrefix(id) or (id .. "/")
    local dir = root .. "/" .. (prefix or (id .. "/")) .. "data/generated"
    if not have and ZeldaEmbed.checkData(dir, id) and Files.exists(dir .. "/" .. g.marker[1]) then
      local info = ok and GV.VERSIONS and GV.VERSIONS[id] or {}
      out[#out + 1] = { id = id, name = info.launcherName or g.label, dir = dir }
    end
  end
end

-- a take() source: every newly promoted inbound peer of the world's transport
local function source(t)
  local src = { seen = {} }
  function src:take()
    local out = {}
    for _, rec in ipairs(t:peerList()) do
      if not rec.outgoing and rec.promoted and rec.state == "connected" and not self.seen[rec.id] then
        self.seen[rec.id] = true
        local ch = t:channelFor(rec.id)
        if ch then out[#out + 1] = ch end
      end
    end
    -- forget peers that are gone, so the table does not grow forever
    for id in pairs(self.seen) do
      local rec = t:peer(id)
      if not rec or rec.state == "closed" then self.seen[id] = nil end
    end
    return out
  end
  function src:close() end
  return src
end

-- the `host` face Hub.lua / HubThread read
local function hostFace(self)
  local s = self.session
  return {
    members = s.peers,
    count = function() return s:count() end,
    roster = function()
      local out = {}
      for _, r in ipairs(s:rosterList()) do out[#out + 1] = { pid = r.id, name = r.name } end
      return out
    end,
    kick = function(_, pid, reason) s:_dropPeer(tonumber(pid), reason or "removed by the hub") end,
    close = function(_, reason) s:close(reason) end,
  }
end

function ZeldaEmbed.new(opts)
  local cfg, log = opts.cfg, opts.log
  local game = cfg.game
  local okD, why = ZeldaEmbed.checkData(cfg.data, game)
  -- a path that is not this game's cache is a config mistake: the world is skipped (Hub.start logs it)
  if not okD then return nil, ("world: %s -- fix the path, or set data = \"\" (the room needs no game data)"):format(why) end
  local dir = opts.dataDir .. "/world"
  Files.mkdirs(dir)
  local idPath = dir .. "/identity.json"
  local ident = Files.readJson(idPath)
  if not (ident and type(ident.id) == "string" and tonumber(ident.nonce)) then
    ident = { id = ("hub%08x"):format(Util.rand32() % 4294967296), nonce = Util.newNonce(), created = os.time(),
              game = game }
    local ok, err = Files.writeJson(idPath, ident)
    if not ok then return nil, "world: can't write " .. idPath .. ": " .. tostring(err) end
  end
  local cap = math.max(2, math.min(Session.SERVER_MAX, math.floor(tonumber(cfg.cap) or ZeldaEmbed.DEFAULT_CAP)))
  local t = opts.transport
  if not t then
    t = Transport.new({ port = cfg.port, bind = opts.bind, maxPeers = cap, nonce = tonumber(ident.nonce) })
    local ok, err = t:listen()
    if not ok then return nil, ("world: can't open UDP %d: %s"):format(cfg.port, tostring(err)) end
  end
  local name = cfg.name or ((ZeldaEmbed.GAMES[game] and ZeldaEmbed.GAMES[game].label or tostring(game)):upper() .. " WORLD")
  local session = Session.host({ game = game, name = name, maxPlayers = cap, server = true, source = source(t),
                                 clock = opts.clock })
  local self = setmetatable({ session = session, transport = t, game = game, log = log, cfg = cfg,
                              nonce = tonumber(ident.nonce), dataDir = opts.dataDir, zelda = true,
                              world = { id = ident.id, name = name, cap = cap, public = cfg.public ~= false } }, ZeldaEmbed)
  self.host = hostFace(self)
  self.code = self:inviteCode(opts.publicAddress, opts.lanAddress)
  if self.code then Files.writeAtomic(opts.dataDir .. "/world_code.txt", self.code .. "\n") end
  log:info("world: %q (%s, Zelda room, cap %d) on UDP %d, code %s", name, game, cap,
           t.boundPort or cfg.port, tostring(self.code))
  return self
end

ZeldaEmbed.inviteCode = function(self, public, lan)
  local spec = { kind = "world", port = self.transport.boundPort or self.cfg.port, nonce = self.nonce }
  if Util.isIPv4(public) then spec.public = public end
  lan = lan or Util.lanIP()
  if Util.isIPv4(lan) then spec.lan = lan end
  if not spec.public and not spec.lan then return nil end
  local ok, display = pcall(InviteCode.encode, spec)
  if ok then return display end
  return nil
end

function ZeldaEmbed:update()
  pcall(self.transport.update, self.transport)
  self.session:update()
  -- a peer that dropped without a word: its channel closes, the session sees
  -- it; the transport's event queue is drained here (the world's transport
  -- has no "receive" events: every peer has its channel)
  for _, ev in ipairs(self.transport:events() or {}) do
    if ev.type == "disconnect" then
      for id, p in pairs(self.session.peers) do
        if p.ch and p.ch.peerId == ev.peer then self.session:_dropPeer(id, "connection lost") end
      end
    end
  end
  for msg in self.session:messages() do
    if msg.kind == "join" then
      self.log:info("world %s: %s joined (%d/%d)", self.game, tostring(msg.data and msg.data.name), self.session:count(), self.world.cap)
    elseif msg.kind == "leave" then
      self.log:info("world %s: %s left (%s)", self.game, tostring(msg.data and msg.data.name), tostring(msg.data and msg.data.reason))
    elseif msg.kind == "event" and type(msg.data) == "table" and msg.data.t == "chat" then
      local r = self.session.roster[msg.peer]
      self.log:debug("world %s chat %s: %s", self.game, tostring(r and r.name), tostring(msg.data.text))
    end
  end
end

function ZeldaEmbed:snapshot()
  return { name = self.world.name, game = self.game, members = self.session:count(),
           cap = self.world.cap, code = self.code, roster = self.host.roster() }
end

function ZeldaEmbed:close()
  pcall(self.session.close, self.session, "The hub is shutting down.")
  pcall(self.transport.close, self.transport, 0.2)
end

return ZeldaEmbed
