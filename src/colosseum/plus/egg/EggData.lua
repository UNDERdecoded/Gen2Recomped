-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EGGS (tag "-- eg1"): HOW LONG AN EGG TAKES, by how rare the POKeMON is. The player's own import has the game's egg cycles
-- of every species (daycare/EggImport); this table is only for an import made before that, where every egg took 20.
-- One cycle = 256 steps on foot. Keyed by the NATIONAL number of the species that hatches; a species not named here: 20.
local M = {}
M.DEFAULT = 20
M.TIERS = {
  { 5, "MAGIKARP jumps out at once", { 129 } },
  { 10, "the babies", { 172, 173, 174, 175, 298 } },
  { 15, "met on every road", { 10, 13, 16, 19, 21, 29, 32, 41, 48, 50, 52, 56, 60, 69, 74, 161, 163, 165, 167, 187, 261, 263, 265, 270, 273, 276, 278, 283, 287, 290, 293, 300, 309, 316, 339 } },
  { 25, "not often seen", { 83, 95, 108, 114, 115, 122, 123, 124, 125, 126, 127, 128, 198, 200, 207, 214, 225, 227, 236, 238, 239, 240, 241, 302, 303, 324, 337, 338, 351, 352, 353, 355, 357, 359, 361 } },
  { 30, "the starters, the fossils", { 1, 4, 7, 138, 140, 142, 152, 155, 158, 252, 255, 258, 345, 347 } },
  { 35, "rare", { 133, 137, 304, 349, 366 } },
  { 40, "the rarest: they grow into giants", { 113, 131, 143, 147, 246, 369, 371, 374 } },
}
-- never from an egg: the legendary and mythical POKeMON
M.NEVER = {}
for _, r in ipairs({ { 144, 146 }, { 150, 151 }, { 243, 245 }, { 249, 251 }, { 377, 386 } }) do for d = r[1], r[2] do M.NEVER[d] = true end end
M.BY_DEX = {}
for _, t in ipairs(M.TIERS) do for _, d in ipairs(t[3]) do M.BY_DEX[d] = t[1] end end

-- the disc's species number -> the national one
function M.dexOf(sp)
  local ok, d = pcall(function() return require("src.colosseum.plus.statue.StatueDecor").dexOf(sp) end)
  return ok and tonumber(d) or tonumber(sp)
end
function M.cycles(sp) return M.BY_DEX[M.dexOf(sp) or 0] or M.DEFAULT end
function M.never(sp) return M.NEVER[M.dexOf(sp) or 0] == true end

return M
