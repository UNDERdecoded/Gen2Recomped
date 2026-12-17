-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE IN COLOSSEUM+ MODE (online round 9).
--
-- COLOSSEUM+ (src/colosseum/plus, another workstream) is a separate run in
-- its own slot: PlusSave maps the port's root save files into
-- colosseum_plus/slot<N>/ while a + run is active. The online layer keeps a
-- few files of its own that PlusSave does not map (they live in "online/"),
-- so here, while a + run is active:
--
--   * OPTIONS / MY LOOK / name: online/colosseum_plus.json instead of
--     online/colosseum.json (ColoOptions.PATH). The first time, the vanilla
--     file is copied over (the player's name and look carry on; changing them
--     in + leaves vanilla alone).
--   * THE TRADE JOURNAL (ColoEscrow): per slot,
--     colosseum_plus/slot<N>/online_trades.json - an escrow belongs to the
--     party of the run that started it, never to the other run.
--   * IDENTITY: the world id is the install's own id salted with "plus"
--     (ColoWorld's identity callback): a + run and a vanilla run are two
--     players (a world that sees both does not take one for the other's
--     dropped connection, WorldHost:onHello's "replaced" rule).
--   * THE LOOK carries ":plus" after the MY LOOK key (av.s). Every build's
--     ColoLookParts.decodeKey skips it (its segments need "_"), so vanilla
--     players see the same person; this build tags the player "(+)" in the
--     PLAYERS list and the name tag.
--   * THE LINK HELLO carries plus = { v = 1, light = bool } (ColoLink's
--     c_hello; older builds ignore unknown keys). ColoLight9 decides the
--     Light layer from both hellos; its wire field is off (no Light gameplay).
--
-- + players and vanilla players share every world (same family, same map
-- set): nothing here changes admission. With no + run active every function
-- is a no-op and vanilla is exactly round 8's.

local P = {}

P.OPTIONS_PATH = "online/colosseum_plus.json"
P.VANILLA_OPTIONS = "online/colosseum.json"
P.TRADES_FILE = "online_trades.json"
P.VANILLA_TRADES = "online/colosseum_trades.json"
P.LOOK_TAG = ":plus"
P.SALT = "plus"
P.stats = { syncs = 0, seeded = 0 }

local function save() local ok, S = pcall(require, "src.colosseum.plus.PlusSave"); return ok and S or nil end

-- the active + slot folder (colosseum_plus/slot<N>) or nil
function P.activeDir()
  if P._forceDir ~= nil then return P._forceDir or nil end -- tests
  local S = save()
  local ok, d = pcall(function() return S and S.activeDir() end)
  return ok and d or nil
end

function P.active() return P.activeDir() ~= nil end

-- ------------------------------------------------------------ files

local function fs() return love and love.filesystem end

-- the + options file starts as a copy of the vanilla one (name, look, settings)
function P.seedOptions()
  local f = fs()
  if not (f and f.getInfo and f.read and f.write) then return false end
  if f.getInfo(P.OPTIONS_PATH) or not f.getInfo(P.VANILLA_OPTIONS) then return false end
  local ok, text = pcall(f.read, P.VANILLA_OPTIONS)
  if not (ok and type(text) == "string") then return false end
  pcall(f.createDirectory, "online")
  if pcall(f.write, P.OPTIONS_PATH, text) then P.stats.seeded = P.stats.seeded + 1 return true end
  return false
end

-- the paths for now; switches (and forgets the cached docs) when a + run starts / ends
function P.sync()
  local dir = P.activeDir()
  local O = package.loaded["src.colosseum.online.ColoOptions"]
  local E = package.loaded["src.colosseum.online.ColoEscrow"]
  local wantO = dir and P.OPTIONS_PATH or P.VANILLA_OPTIONS
  local wantE = dir and (dir .. "/" .. P.TRADES_FILE) or P.VANILLA_TRADES
  if O and O.PATH ~= wantO then
    if dir then pcall(P.seedOptions) end
    O.PATH = wantO
    pcall(O._reset, nil)
    P.stats.syncs = P.stats.syncs + 1
  end
  if E and E.PATH ~= wantE then
    E.PATH = wantE
    pcall(E._reset, nil)
    P.stats.syncs = P.stats.syncs + 1
  end
  return dir
end

-- ------------------------------------------------------------ identity, look, hello

function P.identity(worldId)
  local I = require("src.online.world.Identity")
  if not P.active() then return I.forWorld(worldId) end
  return I.forWorld(tostring(worldId or "") .. ":" .. P.SALT)
end

function P.tagLook(look)
  if not (P.active() and type(look) == "table" and type(look.av) == "table") then return look end
  local s = look.av.s
  if type(s) == "string" and s:sub(-#P.LOOK_TAG) ~= P.LOOK_TAG and #s + #P.LOOK_TAG <= 64 then
    look.av.s = s .. P.LOOK_TAG
  end
  return look
end

-- a world member playing COLOSSEUM+ (their look says so)
function P.isPlusMember(m)
  local s = type(m) == "table" and type(m.look) == "table" and type(m.look.av) == "table" and m.look.av.s
  return type(s) == "string" and s:sub(-#P.LOOK_TAG) == P.LOOK_TAG
end

function P.tag(m) return P.isPlusMember(m) and " (+)" or "" end

function P.hello()
  if not P.active() then return nil end
  local Light = require("src.colosseum.online.ColoLight9")
  return { v = 1, light = Light.ENABLED or nil }
end

function P.cleanHello(h)
  if type(h) ~= "table" or type(h.v) ~= "number" or h.v < 1 or h.v > 999 then return nil end
  return { v = math.floor(h.v), light = h.light == true or nil }
end

-- ------------------------------------------------------------ the Light ledger (no gameplay yet)

-- the + run's ledger table (PlusBoot's session state when it has one; else this process's)
P._ledger = nil
function P.ledger()
  local okB, B = pcall(require, "src.colosseum.plus.PlusBoot")
  local s = okB and B.active
  -- PlusSave's store keeps plus_state.lua's table in .doc (saved with the + state)
  local st = type(s) == "table" and type(s.store) == "table" and type(s.store.doc) == "table" and s.store.doc or nil
  if type(st) == "table" then
    st.lightLedger = type(st.lightLedger) == "table" and st.lightLedger or {}
    return st.lightLedger
  end
  P._ledger = P._ledger or {}
  return P._ledger
end

-- an arriving member: restore Light data into a + save only (flag on)
function P.restoreLight(m, lx)
  local Light = require("src.colosseum.online.ColoLight9")
  if not (Light.ENABLED and P.active()) then return nil end
  return Light.restore(P.ledger(), m, lx)
end

-- ------------------------------------------------------------ install

function P.install()
  local O = require("src.colosseum.online.ColoOptions")
  if not O._plus9 then
    local orig = O.load
    O._plus9 = orig
    O.load = function(...) pcall(P.sync) return orig(...) end
  end
  local E = require("src.colosseum.online.ColoEscrow")
  if E.default and not E._plus9 then
    local st = E.default
    local orig = st.doc
    E._plus9 = orig
    st.doc = function(self, ...) pcall(P.sync) return orig(self, ...) end
  end
  pcall(P.sync)
end

return P
