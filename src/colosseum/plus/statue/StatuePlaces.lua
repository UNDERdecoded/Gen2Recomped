-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-STATUES-1 ("-- cpstat1"): WHERE the POKeMON statues stand. Pure data (tests read it directly).
--   room  = the + room id; each statue: id (also its plaque text key cpstat1.<id>), fam / shape (catalog statues.<fam>_<shape>),
--           species (national dex no. - the player's own disc model is drawn on top at run time), x, y (the floor / dais
--           height the pedestal stands on), z, f (the statue's facing; the pedestal's plaque faces the camera unless pf),
--           scale (pedestal scale, default 1), h (statue height in u, default 24), replace = { piece, x, z } (a disc / library
--           statue prop the pedestal takes the place of - the league's plain glass statues).
-- Species: the area's theme, region-appropriate, never a Shadow before its reveal, no legendaries (their gems / quests show them).
-- Rooms left for a later pass (owners running on 2026-12-26): i9_* mine rooms + road_r16 (CPLUS-MINE-4), salv_* (CPLUS-SALVAGE-3),
-- montage places (CPLUS-WORLD-5); disc rooms (Realgam, Ein's lab, Pokemon Centers, the mayor's house, Colosseums) need overlays.
local M = {}

M.ROOMS = {
  -- ---- the ORRE GYM CIRCUIT: a pair flanking each leader's dais (or the lobby), the gym's type ----------------------------
  ["plus:gym1_hall"] = { -- ROCK: carved granite on BRANT's dais
    { id = "g1_golem", fam = "stone", shape = "round", species = 76, x = -40, y = 64, z = -250, f = 15 },
    { id = "g1_rhydon", fam = "stone", shape = "round", species = 112, x = 40, y = 64, z = -250, f = -15 },
  },
  ["plus:gym2_yard"] = { -- STEEL: brushed steel at the yard gate
    { id = "g2_scizor", fam = "steel", shape = "square", species = 212, x = -88, y = 0, z = 205, f = 20 },
    { id = "g2_skarmory", fam = "steel", shape = "square", species = 227, x = 88, y = 0, z = 205, f = -20 },
  },
  ["plus:gym3_hall"] = { -- GHOST: broken stone on ODILE's lamp dais
    { id = "g3_gengar", fam = "stone", shape = "ruin", species = 94, x = -90, y = 20, z = -200, f = 20 },
    { id = "g3_dusclops", fam = "stone", shape = "ruin", species = 356, x = 90, y = 20, z = -200, f = -20 },
  },
  ["plus:gym4_pumps"] = { -- ELECTRIC: steel plinths by ILKA's stair
    { id = "g4_ampharos", fam = "steel", shape = "tiered", species = 181, x = -80, y = 24, z = -215, f = 15 },
    { id = "g4_electabuzz", fam = "steel", shape = "tiered", species = 125, x = 80, y = 24, z = -215, f = -15 },
  },
  ["plus:gym5_ember"] = { -- FIRE: volcanic glass beside TAMAR
    { id = "g5_arcanine", fam = "obsidian", shape = "tiered", species = 59, x = -55, y = 16, z = -205, f = 20 },
    { id = "g5_houndoom", fam = "obsidian", shape = "tiered", species = 229, x = 55, y = 16, z = -205, f = -20 },
  },
  ["plus:gym6_wind"] = { -- FLYING: marble on the summit dais
    { id = "g6_pidgeot", fam = "marble", shape = "tiered", species = 18, x = -56, y = 120, z = -218, f = 20 },
    { id = "g6_altaria", fam = "marble", shape = "tiered", species = 334, x = 56, y = 120, z = -218, f = -20 },
  },
  ["plus:gym7_ice"] = { -- ICE: frosted ice in the lobby
    { id = "g7_lapras", fam = "ice", shape = "round", species = 131, x = -96, y = 0, z = 222, f = 25 }, -- cphover1: z 232 -> 222 (the sweep: a 12 u lane against the south wall)
    { id = "g7_glalie", fam = "ice", shape = "round", species = 362, x = 96, y = 0, z = 222, f = -25 }, -- cphover1: z 236 -> 222 (symmetric)
  },
  ["plus:gym8_arena"] = { -- DRAGON: gilded on SAYRE's dais
    { id = "g8_dragonite", fam = "gold", shape = "tiered", species = 149, x = -44, y = 72, z = -238, f = 15 },
    { id = "g8_flygon", fam = "gold", shape = "tiered", species = 330, x = 44, y = 72, z = -238, f = -15 },
  },
  -- ---- the ORRE LEAGUE: the plain glass statues become POKeMON statues; a pair at each Elite Four member ------------------
  ["plus:league_lobby"] = {
    { id = "lg_espeon", fam = "marble", shape = "round", species = 196, x = -100, y = 0, z = -80, f = 20, scale = 0.95, replace = { piece = "glasslab.statue", x = -100, z = -80 } },
    { id = "lg_umbreon", fam = "marble", shape = "round", species = 197, x = 100, y = 0, z = -80, f = -20, scale = 0.95, replace = { piece = "glasslab.statue", x = 100, z = -80 } },
  },
  ["plus:league_hall1"] = {
    { id = "lh_heracross", fam = "bronze", shape = "round", species = 214, x = -33, y = 0, z = 27, f = 60, scale = 0.75, replace = { piece = "glasslab.statue", x = -36, z = 30 } },
    { id = "lh_scizor", fam = "bronze", shape = "round", species = 212, x = 33, y = 0, z = -27, f = -60, scale = 0.75, replace = { piece = "glasslab.statue", x = 36, z = -30 } },
  },
  ["plus:league_m1"] = { -- THE TIDE HALL
    { id = "m1_kingdra", fam = "marble", shape = "round", species = 230, x = -44, y = 0, z = -124, f = 20, scale = 0.9 },
    { id = "m1_gyarados", fam = "marble", shape = "round", species = 130, x = 44, y = 0, z = -124, f = -20, scale = 0.9 },
  },
  ["plus:league_m2"] = { -- THE DUST CHAMBER
    { id = "m2_donphan", fam = "sand", shape = "ruin", species = 232, x = -40, y = 0, z = -124, f = 20, scale = 0.9 },
    { id = "m2_claydol", fam = "sand", shape = "ruin", species = 344, x = 40, y = 0, z = -124, f = -20, scale = 0.9 },
  },
  ["plus:league_m3"] = { -- THE STAR ROOM
    { id = "m3_lunatone", fam = "crystal", shape = "tiered", species = 337, x = -42, y = 0, z = -126, f = 20, scale = 0.9 },
    { id = "m3_solrock", fam = "crystal", shape = "tiered", species = 338, x = 42, y = 0, z = -126, f = -20, scale = 0.9 },
  },
  ["plus:league_m4"] = { -- THE RINGS
    { id = "m4_machamp", fam = "bronze", shape = "square", species = 68, x = -42, y = 0, z = -126, f = 20, scale = 0.9 },
    { id = "m4_hariyama", fam = "bronze", shape = "square", species = 297, x = 42, y = 0, z = -126, f = -20, scale = 0.9 },
  },
  ["plus:league_champ"] = {
    { id = "ch_tyranitar", fam = "gold", shape = "round", species = 248, x = -26, y = 0, z = -94, f = 20, scale = 0.85, replace = { piece = "glasslab.statue", x = -26, z = -94 } },
    { id = "ch_metagross", fam = "gold", shape = "round", species = 376, x = 26, y = 0, z = -94, f = -20, scale = 0.85, replace = { piece = "glasslab.statue", x = 26, z = -94 } },
  },
  -- ---- enemy labs: cold sci-fi alloy (Cipher's specimens - nothing spoiled) -------------------------------------------------
  ["plus:annex_lab"] = {
    { id = "an_porygon2", fam = "alloy", shape = "round", species = 233, x = -60, y = 0, z = -150, f = 15 },
    { id = "an_porygon", fam = "alloy", shape = "round", species = 137, x = 60, y = 0, z = -150, f = -15 },
  },
  ["plus:i3_lab"] = {
    { id = "i3_muk", fam = "alloy", shape = "tiered", species = 89, x = -80, y = 0, z = -150, f = 20 },
    { id = "i3_weezing", fam = "alloy", shape = "tiered", species = 110, x = 80, y = 0, z = -150, f = -20 },
  },
  ["plus:lq04_lab"] = { -- the MAGMA LAB
    { id = "lq4_camerupt", fam = "obsidian", shape = "square", species = 323, x = -45, y = 0, z = -208, f = 15 }, -- cphover1: z -222 -> -208 (the sweep: a 12 u lane behind it by the tubes)
    { id = "lq4_magcargo", fam = "obsidian", shape = "square", species = 219, x = 45, y = 0, z = -208, f = -15 }, -- cphover1: (symmetric)
  },
  ["plus:e17_control"] = {
    { id = "e17_magneton", fam = "alloy", shape = "square", species = 82, x = -85, y = 0, z = -235, f = 20 },
    { id = "e17_electrode", fam = "alloy", shape = "square", species = 101, x = 85, y = 0, z = -235, f = -20 },
  },
  ["plus:aerie2_lab_main"] = { -- RIMEWATCH STATION's tracking lab
    { id = "rw_sneasel", fam = "ice", shape = "square", species = 215, x = -60, y = 0, z = -212, f = 15 }, -- cphover1: z -232 -> -212 (the sweep: it sealed a pocket by the gauge / duct)
    { id = "rw_piloswine", fam = "ice", shape = "square", species = 221, x = 62, y = 0, z = -212, f = -15 }, -- cphover1: (symmetric)
  },
}

-- the species' plaque names (the A text: cpstat1.<id>, written in data/text/en/cpstat1.lua)
M.FAM_TITLE = { stone = "carved granite", marble = "polished marble", bronze = "bronze", steel = "brushed steel", gold = "gilded gold",
  sand = "Orre sandstone", ice = "frosted ice", crystal = "violet crystal", obsidian = "volcanic glass", wood = "carved wood", alloy = "Cipher alloy" }

function M.piece(s) return "statues." .. s.fam .. "_" .. s.shape end
function M.top(s) return ((s.shape == "tiered") and 20 or 18) * (s.scale or 1) end -- = catalog statues.lua `top`
function M.half(s) return ((s.shape == "tiered") and 11 or 10.5) * (s.scale or 1) end -- the footprint's half width

return M
