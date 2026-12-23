-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 28 XD-STORY (-- xd28s): SHADOW LUGIA'S OWN MODEL (USER: "lugia in the final battle didn't have his
-- purple shadow lugia look"). Installed by Xd24Story.
-- FROM CODE (start.dol): the POKeMON model pickers - the battle's 0x80205744, the field / menus' 0x80140004 and the
-- party's 0x80112294 - all do the same: species 0xF9 (LUGIA) and 0x8013EFEC (-> 0x80149014 -> 0x8014AEB8: the
-- POKeMON's Shadow id, u16 +0xBA, is set AND its Shadow record is not "purified", 0x8014C358: state 4) -> the
-- model row 0x1A1 of the species -> model table (start.dol 0x8040D0A8, 8-byte rows; rows 0x19D .. 0x1A0 are the
-- other forms' rows past the 415 species): that row names the archive pkx_darklugia (the dark purple XD001),
-- not LUGIA's own row 0xF9 (pkx_lugia). A purified LUGIA is drawn with its own model again.
-- The port: XdBattleImport kept 415 rows (row 0x1A1 is not in caches up to 27); until a re-import keeps it
-- (-- xd28s line in XdBattleImport: 0x1A2 rows), the row's archive is found by its name among the cache's .pkx
-- models (RECONSTRUCTED lookup; the rule itself is the code's).
-- Used by the battle (BattleApp.monActor for XD data) and the summary (Xd11Summary). No game data here.

local M = { ON = true }
M.LUGIA, M.DARK_ROW = 0xF9, 0x1A1
M.DARK_NAME = "pkx_darklugia" -- the row's archive when the cache lacks row 0x1A1
M.stats = { dark = 0 }

-- (pure) the member / battle POKeMON is an unpurified Shadow POKeMON (0x8014AEB8)
function M.isShadow(m)
  if not m then return false end
  if m.purified then return false end
  return (m.shadowId and m.shadowId ~= 0) or (m.shadow and m.shadow ~= 0 and m.shadow ~= false) or false
end

-- (pure) the dark row's archive in a pkx doc ({ species, models })
function M.darkArchive(pk)
  if not pk then return nil end
  local a = pk.species and pk.species[M.DARK_ROW]
  if a then return a end
  if pk.models and pk.models[M.DARK_NAME] then return M.DARK_NAME end
  return nil
end

-- (pure) the archive the game's picker gives this POKeMON, or nil = the species' own row
function M.archive(pk, m)
  if not (M.ON and m and m.species == M.LUGIA and M.isShadow(m)) then return nil end
  return M.darkArchive(pk)
end

-- xd38m (USER: "make the shadow lugia face icon use the dark one too"): the face icon follows the model's rule -
-- poke_face's face249dark (Xd8Import.facesDark, cache 28+) for LUGIA with an unpurified Shadow id; purified = its own face
function M.darkFace(m) return (M.ON and m and m.species == M.LUGIA and M.isShadow(m)) and true or false end

function M.install()
  if M._done then return end
  M._done = true
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okB and BA and BA.monActor) then return end
  local oMon = BA.monActor
  BA.monActor = function(self, m, k, i)
    local dark = self.d and self.d.xd and M.archive(self.d.pkx, m)
    if not dark then return oMon(self, m, k, i) end
    M.stats.dark = M.stats.dark + 1
    local S17 = require("src.colosseum.field.FieldSummary17")
    local oa = S17.archiveFor
    S17.archiveFor = function() return dark end
    local ok, r = pcall(oMon, self, m, k, i)
    S17.archiveFor = oa
    if not ok then error(r) end
    return r
  end
end

return M
