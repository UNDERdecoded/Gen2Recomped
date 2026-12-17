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
function C.stubData()
  if not stub then
    stub = { maps = { orre = { id = "orre" } }, colosseum = true }
  end
  return stub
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
  return true
end

function C.mapSet()
  local ok, MapSet = pcall(require, "src.online.world.MapSet")
  return ok and MapSet.of(C.stubData()) or "colosseum:orre"
end

-- the world hello (Handshake v3 + the "world" feature), name = what the
-- other players see. Built through Handshake.hello so the engine version,
-- protocol and fingerprints are the ones every other game sends.
function C.hello(name, look)
  C.register()
  local fake = { data = C.stubData(), save = { player = { name = name }, party = {}, options = {} } }
  local ok, h = pcall(function()
    local Handshake = require("src.link.Handshake")
    return Handshake.hello(fake, nil, { mapSet = C.mapSet() })
  end)
  if not ok or type(h) ~= "table" then
    local Version = require("src.core.Version")
    h = { type = "hello", protocol = 3, engineVersion = Version.engine, apiVersion = Version.modApi,
          mods = {}, wire = { mon = 3 }, features = {}, mapSet = C.mapSet() }
  end
  -- whatever GameVersion says in this process, this hello is Colosseum's
  h.game, h.family, h.gen = C.GAME, C.FAMILY, C.GEN
  h.name = name
  h.look = look
  h.features = h.features or {}
  local has = false
  for _, f in ipairs(h.features) do if f == "world" then has = true end end
  if not has then h.features[#h.features + 1] = "world" end
  return h
end

return C
