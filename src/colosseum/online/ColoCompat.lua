-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHO A COLOSSEUM PLAYER IS ON THE LINK (online round 1).
--
-- The online layer (src/online, src/link/Handshake) knows the cartridge
-- games by their link family (CompatRules.FAMILY / LINKS / GEN). Pokemon
-- Colosseum is not a cartridge: it gets its own family, "colosseum", that
-- pairs with itself only (cross-play with Gen 3 is a later round: it needs a
-- MonCodec for Colosseum mons, docs/colosseum/ONLINE.md). The family is
-- REGISTERED AT RUN TIME (register), so CompatRules itself is untouched; the
-- game process and the hub thread (a separate Lua state) both call it.
--
-- A world's hello carries a `mapSet` (MapSet.digest of the game's map ids):
-- the Colosseum one is the digest of a fixed one-entry set ("orre"), the same
-- on every Colosseum copy and on a hub that hosts a Colosseum world, so a
-- Colosseum player is never let into a cartridge world (or the other way).
--
-- No game data here: no disc bytes, no text.

local C = {}

C.FAMILY = "colosseum"
C.GAME = "colosseum"
C.GEN = 3

-- the stand-in for a cartridge's `data` table: enough for MapSet.of and the
-- link fingerprints (both sides build the same one, so they agree)
local stub
function C.stubData(game)
  if game == C.XD then return C.xdStubData() end -- hubw1
  if not stub then
    stub = { maps = { orre = { id = "orre" } }, colosseum = true }
  end
  return stub
end

-- hubw1: POKEMON XD runs on this runtime (ColoOnline installs in XD too) but
-- is its OWN link family, as on the real discs (XD and Colosseum never link
-- each other): family "xd", its own one-entry map set ("orre_xd"), so XD
-- players meet XD players only -- their own worlds and the hub's XD world.
-- Only the WORLD hello uses it (ColoWorld via C.worldGame()); the cartridge-
-- style hellos (ColoGen3Link / ColoGen3Battle) stay Colosseum's.
C.XD = "xd" -- hubw1
local xdStub -- hubw1
function C.xdStubData() -- hubw1
  if not xdStub then xdStub = { maps = { orre_xd = { id = "orre_xd" } }, xd = true } end
  return xdStub
end
-- hubw1: the game this runtime is for its worlds: "xd" while XD runs, else "colosseum"
function C.worldGame()
  local ok, GV = pcall(require, "src.core.GameVersion")
  if ok and GV.isXd and GV.get then
    local okX, isXd = pcall(function() return GV.isXd(GV.get()) end)
    if okX and isXd then return C.XD end
  end
  return C.GAME
end

-- CompatRules learns the family (idempotent)
function C.register()
  local ok, CR = pcall(require, "src.online.CompatRules")
  if not ok or type(CR) ~= "table" then return false end
  CR.FAMILY[C.GAME] = C.FAMILY
  CR.GEN[C.FAMILY] = C.GEN
  if type(CR.LINKS) == "table" then
    CR.LINKS[C.FAMILY] = CR.LINKS[C.FAMILY] or { [C.FAMILY] = "same" }
  end
  -- hubw1: XD's family pairs with itself only
  CR.FAMILY[C.XD] = C.XD
  CR.GEN[C.XD] = C.GEN
  if type(CR.LINKS) == "table" then CR.LINKS[C.XD] = CR.LINKS[C.XD] or { [C.XD] = "same" } end
  return true
end

function C.mapSet(game)
  local ok, MapSet = pcall(require, "src.online.world.MapSet")
  if game == C.XD then return ok and MapSet.of(C.xdStubData()) or "xd:orre_xd" end -- hubw1
  return ok and MapSet.of(C.stubData()) or "colosseum:orre"
end

-- onlmods4: the running save's COLOSSEUM / XD run record (ColoRun / XdRun, only if this process loaded them:
-- the hub thread never does) -> SeedCode.orreLinkSig. Seeing each other is never gated by it; trades /
-- battles need it equal (WorldHost onInvite "seed differs", the same rule as the cartridge games).
function C.runRecord(game)
  local rm
  pcall(function()
    if game == C.XD and package.loaded["src.xd.XdRun"] then rm = package.loaded["src.xd.XdRun"].rm() end
    if rm == nil and package.loaded["src.colosseum.runmodes.ColoRun"] then rm = package.loaded["src.colosseum.runmodes.ColoRun"].rm() end
  end)
  return type(rm) == "table" and rm or nil
end

function C.runSig(game)
  local rm = C.runRecord(game)
  if not rm then return nil end
  local ok, sig = pcall(function() return require("src.runmodes.SeedCode").orreLinkSig(rm) end)
  return ok and sig or nil
end

-- the world hello (Handshake v3 + the "world" feature), name = what the
-- other players see. Built through Handshake.hello so the engine version,
-- protocol and fingerprints are the ones every other game sends.
function C.hello(name, look, game)
  C.register()
  pcall(function() require("src.online.ModSets").addProvider("colosseum_plus", function() return require("src.colosseum.online.ColoPlus9").modsetEntry() end) end) -- onlmods1: a + run's content rides hello.modset
  game = (game == C.XD) and C.XD or nil -- hubw1: nil = Colosseum (every caller before hubw1)
  local fake = { data = C.stubData(game), save = { player = { name = name }, party = {}, options = {} } }
  local ok, h = pcall(function()
    local Handshake = require("src.link.Handshake")
    return Handshake.hello(fake, nil, { mapSet = C.mapSet(game) })
  end)
  if not ok or type(h) ~= "table" then
    local Version = require("src.core.Version")
    h = { type = "hello", protocol = 3, engineVersion = Version.engine, apiVersion = Version.modApi,
          mods = {}, wire = { mon = 3 }, features = {}, mapSet = C.mapSet(game) }
  end
  -- whatever GameVersion says in this process, this hello is Colosseum's
  h.game, h.family, h.gen = C.GAME, C.FAMILY, C.GEN
  if game == C.XD then h.game, h.family = C.XD, C.XD end -- hubw1: ...or XD's
  h.name = name
  h.look = look
  h.runSig = C.runSig(game) -- onlmods4: the run's randomizer DATA signature (nil = vanilla data; SeedCode.linkOk)
  h.features = h.features or {}
  local has = false
  for _, f in ipairs(h.features) do if f == "world" then has = true end end
  if not has then h.features[#h.features + 1] = "world" end
  return h
end

return C
