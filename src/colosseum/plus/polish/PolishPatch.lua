-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 10: LOOK PATCHES applied to a room record at content load (from PolishEdge.apply, which
-- PlusContent already calls for every + room).
--
-- Some rooms the polish pass works on are written by another agent's generator (LEGENDS' l11gen rewrites the lq* room
-- files whole: an edit inside them is lost on its next run). Their polish changes live here instead, keyed by room id:
--   M.ROOMS["plus:<id>"] = {
--     props = { ["<prop id>"] = { x = u?, z = u?, y = u?, f = deg?, scale = s? } },  -- set fields of an existing prop
--     add = { { id = "p10_...", piece = "<theme>.<id>", x, y, z, f, scale?, solid? }, ... },  -- extra dressing
--   }
-- LOOK ONLY: positions / scales of set pieces and extra dressing props. Never doors, triggers, obstacles, people, zones
-- or ground.walls (the quests' logic and the puzzles' collision stay the room's own). An added prop whose id is already
-- in the room is skipped (a later regeneration that adopts it wins). Pure Lua (no love.*): the content tests run it.

local M = {}
M.stats = { rooms = 0, set = 0, added = 0, missing = 0 }

M.ROOMS = {}

-- IRONHOLLOW RAIL DEPOT (LQ03): the polish9 audit's five MED props hiding Wes (the default camera, pitch 0.85: a piece
-- h u tall hides Wes's head up to (h - 13) / 1.14 u north of it). Each tall piece now has either a lower height or no
-- open walk in the strip north of it (the yard's spares piled there: low enough to see Wes over, dense at the walls).
M.ROOMS["plus:lq03_depot"] = {
  props = {
    -- the rake on road 1 at 0.85 (28 u: a 13 u strip)
    car_1a = { scale = 0.85 }, car_1b = { x = 146, scale = 0.85 }, car_1c = { x = 182, scale = 0.85 }, car_1d = { scale = 0.85 },
    -- the laid-up subway train at 0.7 (39 u tall it hid the road north of it)
    -- (polish11: at 0.6 - at 0.7 the audit still had it hiding Wes on 1.2% of the walk, the strip north of its east end)
    train_2 = { x = -132, scale = 0.6 },
    -- the old locomotive at 0.5, west (92 u tall it hid Wes at the kiln fence, where the car trigger stands, and in the
    -- kiln yard behind the curb)
    loco_3 = { x = -165, scale = 0.5 },
    -- the switch tower at 0.62 (it hid the kiln yard north of the curb)
    tower = { scale = 0.62 },
    -- the water tower into the kiln yard's NE corner (Wes walked behind it unseen); the valve lever stays where it is
    water_tower = { x = 186, z = -254, scale = 0.85 },
  },
  add = {
    -- by the loco, between road 3 and the kiln fence (west of the car trigger's span, x -118..118)
    { id = "p10_lo1", piece = "pyrite.crates_low", x = -226, y = 0, z = -72, f = 0 },
    { id = "p10_lo2", piece = "pyrite.barrel_lying_box", x = -204, y = 0, z = -70, f = 0 },
    { id = "p10_lo3", piece = "outskirt.drums_green_pair", x = -184, y = 0, z = -72, f = 0 },
    { id = "p10_lo4", piece = "pyrite.crate_pair", x = -164, y = 0, z = -70, f = 90 },
    { id = "p10_lo5", piece = "pyrite.barrel_lying", x = -142, y = 0, z = -72, f = 0 },
    { id = "p10_lo6", piece = "pyrite.barrel_lying_box", x = -124, y = 0, z = -70, f = 0 },
    -- north of the train's west half (the dead end by the west wall)
    { id = "p10_tr1", piece = "pyrite.crates_low", x = -228, y = 0, z = 2, f = 0 },
    { id = "p10_tr2", piece = "pyrite.barrel_group", x = -206, y = 0, z = 0, f = 0 },
    { id = "p10_tr3", piece = "pyrite.crate_pair", x = -184, y = 0, z = 2, f = 0 },
    { id = "p10_tr4", piece = "outskirt.drums_green_pair", x = -164, y = 0, z = 0, f = 0 },
    { id = "p10_tr5", piece = "pyrite.crates_low", x = -136, y = 0, z = 4, f = 0 },
    { id = "p10_tr6", piece = "pyrite.barrel_group", x = -112, y = 0, z = 2, f = 0 },
    { id = "p11_tr7", piece = "pyrite.crates_low", x = -90, y = 0, z = 4, f = 0 }, -- polish11: the strip's east end (the audit's spot -92,4)
    -- under the tower's north side
    { id = "p10_tw1", piece = "pyrite.crates_low", x = 166, y = 0, z = -72, f = 0 },
    { id = "p10_tw2", piece = "pyrite.barrel_group", x = 190, y = 0, z = -70, f = 0 },
    { id = "p10_tw3", piece = "pyrite.crate_pair", x = 214, y = 0, z = -72, f = 90 },
    -- the scrap the kiln crew dumped behind the car (the strip to the north wall)
    { id = "p10_kc1", piece = "pyrite.crate_stack_b", x = -20, y = 0, z = -270, f = 0 },
    { id = "p10_kc2", piece = "pyrite.barrel_lying_box", x = 6, y = 0, z = -276, f = 0 },
    { id = "p10_kc3", piece = "pyrite.crates_low", x = 32, y = 0, z = -272, f = 0 },
    { id = "p10_kc4", piece = "pyrite.street_clutter", x = 62, y = 0, z = -274, f = 0 },
    { id = "p10_kc5", piece = "pyrite.crate_pair", x = 92, y = 0, z = -272, f = 0 },
    { id = "p10_kc6", piece = "outskirt.drums_green_trio", x = 118, y = 0, z = -280, f = 0 },
  },
}

-- ---- ROOM FULLNESS (polish10 goal 3): the ten sparsest rooms of the round (ranked by the share of flat, detail-free
-- screen in their zoomed-out shots, kit polish10 lua10/sparse.py) get dressing clustered at their walls (props), lamp
-- light pooled on the floor, ground wear and drifting motes (legends/LegendLife via the room's `look`: arrays are
-- APPENDED to the room's own look, so its glows / frost / crystals stay). Walk lanes, doors, triggers and puzzles clear.
local function P(id, piece, x, z, f, extra) local e = { id = id, piece = piece, x = x, y = 0, z = z, f = f or 0 }; for k, v in pairs(extra or {}) do e[k] = v end; return e end
local SAND, SOOT, SCUFF = { 150, 120, 84 }, { 40, 32, 26 }, { 70, 74, 82 }

-- ROSKA'S DUGOUT: a surveyor's home - stores and tools along the dug walls, her lamps' light on the sand
M.ROOMS["plus:desert_dugout"] = {
  add = {
    P("p10_dg1", "pyrite.crates_low", -116, -60, 90), P("p10_dg2", "outskirt.drum_green", -118, -36),
    P("p10_dg3", "original3.laundry_line", -20, -104, 0, { solid = false }), P("p10_dg4", "pyrite.barrel_lying", 108, -26, 90),
    P("p10_dg5", "desert.stone_b", 116, 0, 30, { scale = 0.8 }), P("p10_dg6", "original3.cactus_barrel", -108, 28, 0, { scale = 0.8 }),
    P("p10_dg7", "desert.rock_flat_b", 46, -102, 0, { scale = 0.7, solid = false }), P("p10_dg8", "lights.lamp_stand", -64, -98),
    P("p10_dg9", "original3.dry_grass", 110, 40, 0, { solid = false }), P("p10_dg10", "original3.dry_grass", -96, 100, 60, { solid = false }),
    -- (in the camera's band: her low table on a rug, stores and the kiln's scrap either side of the walk)
    P("p10_dg11", "interiors.low_table_rug", -84, -8, 0), P("p10_dg12", "interiors.crate_stack_small", 72, 28), P("p10_dg13", "pyrite.barrel", 92, 50),
    P("p10_dg14", "desert.stone_c", -72, 58, 40, { scale = 0.6 }), P("p10_dg15", "furnish.junk_heap", 100, -14, 270),
  },
  look = {
    pools = { { -20, -90, 34, c = { 1.0, 0.7, 0.35 }, a = 0.28 }, { 30, 70, 30, c = { 1.0, 0.7, 0.35 }, a = 0.24 }, { -64, -92, 26, c = { 1.0, 0.72, 0.4 }, a = 0.24 }, { 70, -70, 30, c = { 1.0, 0.45, 0.2 }, a = 0.22 } },
    decals = { { -80, -70, 22, 16, 30, kind = "pebbles", c = SAND, a = 0.5 }, { 90, -60, 20, 14, 100, kind = "cracks", c = SOOT, a = 0.25 },
      { 0, 40, 26, 18, 10, kind = "ruts", c = SAND, a = 0.3 }, { -40, 70, 16, 12, 200, kind = "pebbles", c = SAND, a = 0.45 }, { 60, 20, 18, 14, 300, kind = "blot", c = SOOT, a = 0.3 } },
    dust = { rate = 6, x0 = -130, z0 = -110, x1 = 130, z1 = 120, h = 24, c = { 1.0, 0.86, 0.6 }, a = 0.3, wind = 1 },
  },
}

-- THE SUNKEN SHRINE: fallen drums of columns and drifted sand along the colonnade walls, torchlight on the flagstones
M.ROOMS["plus:desert_ruin"] = {
  add = {
    P("p10_sr1", "desert.stone_a", -136, 100, 20, { scale = 0.9 }), P("p10_sr2", "desert.rock_shards", -134, 10, 0, { scale = 0.9 }),
    P("p10_sr3", "desert.stone_c", 136, 92, 200, { scale = 0.9 }), P("p10_sr4", "desert.stone_b", 138, 70, 0, { scale = 0.5 }),
    P("p10_sr5", "original3.dry_grass", -100, 140, 0, { solid = false }), P("p10_sr6", "original3.dry_grass", 104, 130, 90, { solid = false }),
    P("p10_sr7", "desert.rock_shards", -180, -110, 90, { scale = 0.8 }), P("p10_sr8", "desert.stone_b", 182, -130, 0, { scale = 0.9 }),
    P("p10_sr9", "original3.bones", -176, -250, 40, { scale = 0.7 }), P("p10_sr10", "desert.stone_a", 176, -276, 0, { scale = 0.8 }),
    P("p10_sr11", "desert.rock_flat_c", -170, 40, 0, { scale = 0.6, solid = false }), P("p10_sr12", "desert.rock_flat_a", 170, -20, 0, { scale = 0.6, solid = false }),
    -- (in the camera's band: drums of fallen columns and drifted tufts between the processional way and the colonnade)
    P("p10_sr13", "desert.stone_a", -72, 92, 60, { scale = 0.7 }), P("p10_sr14", "desert.rock_shards", 70, 60, 0, { scale = 0.7 }),
    P("p10_sr15", "original3.dry_grass", -66, -30, 0, { solid = false }), P("p10_sr16", "original3.dry_grass", 62, 110, 120, { solid = false }),
    P("p10_sr17", "desert.stone_c", -64, -200, 0, { scale = 0.6 }),
  },
  look = {
    pools = { { -186, -210, 30, c = { 1.0, 0.6, 0.25 }, a = 0.3 }, { -186, -130, 30, c = { 1.0, 0.6, 0.25 }, a = 0.3 }, { 186, -210, 30, c = { 1.0, 0.6, 0.25 }, a = 0.3 },
      { 186, -130, 30, c = { 1.0, 0.6, 0.25 }, a = 0.3 }, { -138, 60, 26, c = { 1.0, 0.6, 0.25 }, a = 0.28 }, { 138, 60, 26, c = { 1.0, 0.6, 0.25 }, a = 0.28 },
      { 0, -232, 40, c = { 1.0, 0.62, 0.3 }, a = 0.26 } },
    decals = { { -90, 80, 30, 20, 0, kind = "blot", c = SAND, a = 0.45 }, { 90, 40, 26, 18, 70, kind = "blot", c = SAND, a = 0.4 }, { -60, -40, 20, 16, 30, kind = "cracks", c = SOOT, a = 0.25 },
      { 70, -160, 24, 16, 120, kind = "cracks", c = SOOT, a = 0.25 }, { -110, -200, 26, 18, 200, kind = "pebbles", c = SAND, a = 0.5 }, { 110, -60, 22, 16, 10, kind = "pebbles", c = SAND, a = 0.5 } },
    dust = { rate = 7, x0 = -200, z0 = -300, x1 = 200, z1 = 280, h = 40, c = { 1.0, 0.82, 0.55 }, a = 0.3, wind = 1 },
  },
}

-- THE RIMEGLASS CAVERN / THE DEEP RIME: frozen gear and crystal clusters at the walls (never on the ice), cold light
-- pooled under the lamps, snow motes; the sliding ice and its rocks untouched
local SNOW = { 220, 232, 246 }
M.ROOMS["plus:ice_cave1"] = {
  add = { P("p10_ic1", "outskirt.crate_weathered_b", -116, 112, 20, { scale = 0.5 }), P("p10_ic2", "lights.barrel_lantern", 112, 110), P("p10_ic3", "pyrite.barrel_lying", -112, 150, 90, { scale = 0.8 }) }, -- polishC: the 60 u weathered crate at half size
  look = {
    crystals = { { -130, 150, 10 }, { 130, 130, 9, n = 3 }, { -70, 182, 8 }, { 72, 178, 8, n = 3 }, { -128, -190, 9 }, { 128, -228, 10, n = 3 } },
    rocks = { { -100, 182, 8, 14, snow = true }, { 110, -170, 9, 16, snow = true }, { -84, 124, 7, 12, snow = true }, { 86, 128, 6, 10, snow = true } },
    pools = { { 112, 110, 30, c = { 1.0, 0.72, 0.4 }, a = 0.24 }, { 40, -150, 30, c = { 1.0, 0.72, 0.4 }, a = 0.24 }, { 90, -214, 34, c = { 0.5, 0.75, 1.0 }, a = 0.24 } },
    decals = { { -60, 150, 26, 18, 20, kind = "cracks", c = SNOW, a = 0.3 }, { 60, 130, 22, 16, 80, kind = "pebbles", c = SNOW, a = 0.4 }, { 0, -200, 26, 16, 0, kind = "cracks", c = SNOW, a = 0.3 } },
    dust = { rate = 8, x0 = -140, z0 = -250, x1 = 140, z1 = 190, h = 40, c = { 0.9, 0.95, 1.0 }, a = 0.4, wind = 1 },
  },
}
M.ROOMS["plus:ice_cave2"] = {
  add = { P("p10_id1", "outskirt.drums_green_pair", 140, -96), P("p10_id2", "pyrite.crate_pair", 140, -176, 90), P("p10_id3", "outskirt.crate_weathered_b", -136, 120, 0, { scale = 0.5 }) }, -- polishC: the 60 u weathered crate at half size
  look = {
    crystals = { { -146, 150, 11, n = 4 }, { 146, 120, 10 }, { -100, -110, 9, n = 3 }, { 96, 100, 8 }, { -140, -60, 9 }, { 146, -20, 9, n = 3 }, { -120, -226, 10 }, { 140, -226, 9 } },
    rocks = { { -120, 176, 9, 16, snow = true }, { 124, 176, 8, 14, snow = true }, { -104, 100, 7, 12, snow = true }, { 104, -60, 7, 12, snow = true } },
    pools = { { 80, -110, 32, c = { 1.0, 0.72, 0.4 }, a = 0.26 }, { 0, -214, 46, c = { 0.55, 0.8, 1.0 }, a = 0.2 } },
    decals = { { -80, 130, 26, 18, 40, kind = "cracks", c = SNOW, a = 0.3 }, { 90, 140, 22, 16, 100, kind = "pebbles", c = SNOW, a = 0.4 }, { -100, -150, 24, 16, 0, kind = "cracks", c = SNOW, a = 0.3 } },
    dust = { rate = 8, x0 = -160, z0 = -240, x1 = 160, z1 = 190, h = 40, c = { 0.9, 0.95, 1.0 }, a = 0.4, wind = 1 },
  },
}

-- RIMEHOLD's three interiors (2-3 pieces each in a 140 x 100 room): furnished along the walls, a warm hearth light
local WARM = { 1.0, 0.78, 0.5 }
M.ROOMS["plus:rimehold_rest"] = {
  add = { P("p10_rr1", "furnish.potted_plant", -62, -42), P("p10_rr2", "furnish.bonsai", 62, -42), P("p10_rr3", "interiors.armchair", 58, 2, 270),
    P("p10_rr4", "interiors.side_table", 60, 20, 270), P("p10_rr5", "furnish.trash_bin", -62, 36) },
  look = { pools = { { 0, -20, 40, c = WARM, a = 0.2 }, { 56, 10, 24, c = WARM, a = 0.18 } } },
}
M.ROOMS["plus:rimehold_mart"] = {
  add = { P("p10_rm1", "furnish.mart_shelf_wood", 60, -6, 270), P("p10_rm2", "furnish.mart_stand_wood", -60, 12, 90), P("p10_rm3", "interiors.crate_stack_small", 62, 32),
    P("p10_rm4", "interiors.barrels_crate", -62, 36), P("p10_rm5", "furnish.potted_plant", 20, -44) },
  look = { pools = { { 0, -20, 40, c = WARM, a = 0.2 }, { -50, 20, 26, c = WARM, a = 0.16 } } },
}
M.ROOMS["plus:rimehold_lodge"] = {
  add = { P("p10_rl1", "furnish.wardrobe", 60, -42, 0), P("p10_rl2", "interiors.armchair", -58, 20, 90), P("p10_rl3", "interiors.dresser", 60, 12, 270),
    P("p10_rl4", "interiors.vase_red", -16, -44), P("p10_rl5", "interiors.crate_pair_dark", 62, 36) },
  look = { pools = { { 0, -10, 42, c = WARM, a = 0.22 }, { -46, -30, 26, c = WARM, a = 0.16 } } },
}

-- THE GLASS ANNEX: service clutter at the walls, the lamps' cold light pooled, scuffed floors; birds over the dock
local COOL = { 0.6, 0.85, 1.0 }
M.ROOMS["plus:annex_slides"] = {
  add = { P("p10_as1", "cipher_lab.steel_cylinder", 146, 200), P("p10_as2", "cipher_lab.metal_crates", 140, 120, 90), P("p10_as3", "cipher_lab.duct_block", -146, -140, 90),
    P("p10_as4", "cipher_lab.machine_pipes", 146, -206, 270), P("p10_as5", "cipher_lab.metal_crate", -146, 120) },
  look = {
    pools = { { -30, -120, 26, c = COOL, a = 0.22 }, { 30, -120, 26, c = COOL, a = 0.22 }, { -30, 210, 26, c = COOL, a = 0.22 }, { 30, 210, 26, c = COOL, a = 0.22 } },
    decals = { { -100, 160, 24, 16, 0, kind = "blot", c = SCUFF, a = 0.25 }, { 90, -170, 22, 16, 60, kind = "oil", c = { 30, 30, 34 }, a = 0.3 }, { 120, 180, 18, 12, 30, kind = "cracks", c = SCUFF, a = 0.2 } },
  },
}
M.ROOMS["plus:annex_lab"] = {
  add = { P("p10_al1", "cipher_lab.metal_crate", -134, -60), P("p10_al2", "cipher_lab.duct_block", -136, 60, 90), P("p10_al3", "cipher_lab.steel_cylinder", 134, 150),
    P("p10_al4", "cipher_lab.floor_clamp", 0, 60, 0, { solid = false }) },
  look = {
    pools = { { -60, -160, 30, c = COOL, a = 0.22 }, { 60, -160, 30, c = COOL, a = 0.22 }, { 0, -150, 40, c = { 0.5, 0.9, 1.0 }, a = 0.18 } },
    decals = { { -40, 40, 22, 16, 0, kind = "blot", c = SCUFF, a = 0.22 }, { 80, -60, 20, 14, 60, kind = "oil", c = { 30, 30, 34 }, a = 0.28 } },
  },
}
M.ROOMS["plus:annex_dock"] = {
  add = { P("p10_ad1", "cipher_lab.metal_crate", -206, 120), P("p10_ad2", "realgam2.urn_lamp", -200, -40), P("p10_ad3", "realgam2.urn_lamp", 200, -40),
    P("p10_ad4", "cipher_lab.metal_crates", 214, 170, 90), P("p10_ad5", "cipher_lab.steel_cylinders", -220, 60) },
  look = {
    pools = { { -50, 112, 26, c = COOL, a = 0.2 }, { 50, 112, 26, c = COOL, a = 0.2 }, { -50, 196, 26, c = COOL, a = 0.2 }, { 50, 196, 26, c = COOL, a = 0.2 },
      { -200, -40, 26, c = COOL, a = 0.2 }, { 200, -40, 26, c = COOL, a = 0.2 } },
    decals = { { -120, 60, 30, 20, 0, kind = "pebbles", c = SAND, a = 0.4 }, { 130, 80, 26, 18, 50, kind = "pebbles", c = SAND, a = 0.4 }, { 0, -30, 30, 14, 90, kind = "ruts", c = SAND, a = 0.25 } },
    birds = { { 0, -60, 150, 110, n = 5, speed = 0.4 } },
    dust = { rate = 5, x0 = -260, z0 = -300, x1 = 260, z1 = 240, h = 30, c = { 1.0, 0.9, 0.7 }, a = 0.25, wind = 2 },
  },
}

-- ---- polish12: THE UMBRAL WORKS (E17; UMBRAL's rooms - its owner idle this round; props / look only, logged) --------
-- The round's measure (kit polish12 PART REF11 vs COLOSSEUM_PLUS.md 22, interior pass lines: near <= 10, zoom walk <=
-- 0.51, >= 2 landmarks): the four worst halls (chamber / control / core / intake) read as 340 x 470 u empty purple floors,
-- Wes 56-132 u from anything at the reach's middle. Each gets a MACHINE AISLE on the walk from its door to its north
-- works: paired machines 22 u either side of the axis (pumps, generators, cylinder racks, crate stacks, a glass pillar at
-- each end), lab pods framing the way in, a generator on the flanks, cold light pooled on the aisle. Clear of every
-- door, entry, trigger, person and sign (tests/colosseum_polish12_test.lua checks the distances).
local UMB, UMBC = { 0.62, 0.42, 1.0 }, { 0.5, 0.85, 1.0 }
local function aisle(pre, rows, extra)
  local out = {}
  for i, r in ipairs(rows) do -- { piece, |x|, z, f (east one; the west one mirrored) , scale? }
    local x, z, f = r[2], r[3], r[4] or 0
    local ex = r[5] and { scale = r[5] } or nil
    if r[1] == "realgam2.glass_pillar" then ex = { scale = 1.3, y = -36 } end -- cpmap1 (user: "the pillars darker parts are supposed to be under the floor"): sunk 27.5 x scale, 36 u stand
    out[#out + 1] = P(pre .. i .. "w", r[1], -x, z, (360 - f) % 360, ex)
    out[#out + 1] = P(pre .. i .. "e", r[1], x, z, f, ex)
  end
  for _, e in ipairs(extra or {}) do out[#out + 1] = e end
  return out
end
M.aisle12 = aisle
M.ROOMS["plus:e17_chamber"] = {
  add = aisle("p12_ch", { { "realgam2.lab_pod", 28, 172 }, { "realgam2.glass_pillar", 22, 110 }, { "cipher_lab.machine_pipes", 22, 60, 270 }, { "cipher_lab.generator", 26, 20 },
      { "cipher_lab.steel_cylinders", 22, -24 }, { "cipher_lab.metal_crates", 32, -64 }, { "realgam2.glass_pillar", 22, -104 }, { "cipher_lab.generator", 116, 0 },
      { "realgam2.lab_pod", 100, 110 } }),
  look = { pools = { { 0, 20, 44, c = UMB, a = 0.2 }, { 0, -60, 40, c = UMBC, a = 0.16 }, { -116, 0, 34, c = UMB, a = 0.16 }, { 116, 0, 34, c = UMB, a = 0.16 } } },
}
M.ROOMS["plus:e17_control"] = {
  add = aisle("p12_co", { { "realgam2.lab_pod", 28, 176 }, { "realgam2.glass_pillar", 22, 126 }, { "cipher_lab.machine_pipes", 22, 50, 270 }, { "cipher_lab.generator", 26, 10 },
      { "cipher_lab.steel_cylinders", 22, -30 }, { "cipher_lab.metal_crates", 32, -70 } },
    { P("p12_co_en", "cipher_lab.generator", 96, -96, 0), P("p12_co_pd", "realgam2.lab_pod", -90, 150) }),
  look = { pools = { { 0, 10, 44, c = UMB, a = 0.2 }, { 0, -70, 36, c = UMBC, a = 0.16 }, { 96, -96, 34, c = UMB, a = 0.16 } } },
}
M.ROOMS["plus:e17_core"] = {
  add = aisle("p12_cr", { { "realgam2.glass_pillar", 26, 150 }, { "realgam2.lab_pod", 22, 100 }, { "cipher_lab.generator", 26, 40 }, { "cipher_lab.steel_cylinders", 22, 0 },
      { "cipher_lab.machine_pipes", 22, -40, 270 }, { "cipher_lab.metal_crates", 32, -90 } },
    { P("p12_cr_enw", "cipher_lab.generator", -150, -40, 0), P("p12_cr_ene", "cipher_lab.generator", 150, 10, 0) }),
  look = { pools = { { 0, 40, 46, c = UMB, a = 0.2 }, { 0, -60, 40, c = UMBC, a = 0.16 }, { -150, -40, 34, c = UMB, a = 0.16 }, { 150, 10, 34, c = UMB, a = 0.16 } } },
}
M.ROOMS["plus:e17_intake"] = {
  add = aisle("p12_in", { { "realgam2.lab_pod", 30, 176 }, { "realgam2.glass_pillar", 22, 120 }, { "cipher_lab.machine_pipes", 22, 70, 270 }, { "cipher_lab.generator", 26, 20 },
      { "cipher_lab.steel_cylinders", 22, -30 }, { "cipher_lab.metal_crates", 32, -80 } }),
  look = { pools = { { 0, 20, 44, c = UMB, a = 0.2 }, { 0, -80, 36, c = UMBC, a = 0.16 } } },
}

local SET = { x = true, y = true, z = true, f = true, scale = true }

-- polish14: the POSTGAME dig (POSTGAME idle; the polish13 audit's c SOUTH HIGH x3: the sculpted wall south of the
-- dig's west walk, -102,8, rose into the default frame's foot - 31 % of the screen): the sculpt's frame rule `over`
-- 10 -> -4 for this room (a look knob: the collision boxes are unchanged)
M.ROOMS["plus:e3_dig"] = { tweak = function(rec)
  local g = rec.ground
  if type(g) ~= "table" then return end
  local s = {}
  if type(g.sculpt) == "table" then for k, v in pairs(g.sculpt) do s[k] = v end end
  s.over = -4
  g.sculpt = s
end }

-- polish15: ECHO RIDGE (LEGENDS' room; the coordinator's ask): the polish14 audit's camera-side shelf (c SOUTH MED x20,
-- 18-21 % of the default frame at -44,192, 12 u over Wes - just over the 18 % line): the sculpt's cut floor there 12 -> 10 u
-- (ground.sculpt.camH, a look knob: the collision boxes and camCut itself are unchanged)
M.ROOMS["plus:i5_ridge"] = { tweak = function(rec)
  local g = rec.ground
  if type(g) ~= "table" then return end
  local s = {}
  if type(g.sculpt) == "table" then for k, v in pairs(g.sculpt) do s[k] = v end end
  s.camH = 10
  g.sculpt = s
end }

-- cpfloor1: a floor whose picture was a WALL (the lab's upright girders with black gaps): laid flat and repeated it read as
-- rows of squares. The lab stands on deck plates (a look knob: the record's floor picture only). gym2_yard's floor has the
-- same fault but must come from Outskirt Stand's own rooms (tests/colosseum_plus9_test.lua): open
local function floorOf(s)
  return function(rec)
    local g = rec.ground
    if type(g) ~= "table" or type(g.dress) ~= "table" then return end
    local d = {}
    for k, v in pairs(g.dress) do d[k] = v end
    d.floor = s
    g.dress = d
  end
end
M.ROOMS["plus:lq04_lab"] = M.ROOMS["plus:lq04_lab"] or { tweak = floorOf({ room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }) }

function M.apply(rec)
  pcall(function() require("src.colosseum.plus.polish.PolishSculpt").tag(rec) end) -- polish14: the room id on its ground (the sculpted rock's cover by room)
  local p = rec and rec.id and M.ROOMS[rec.id]
  if not p or rec._patch10 then return false end
  rec._patch10 = true
  rec.props = rec.props or {}
  local byId = {}
  for _, pr in ipairs(rec.props) do if pr.id then byId[pr.id] = pr end end
  for id, set in pairs(p.props or {}) do
    local pr = byId[id]
    if pr then
      for k, v in pairs(set) do if SET[k] then pr[k] = v end end
      M.stats.set = M.stats.set + 1
    else
      M.stats.missing = M.stats.missing + 1
    end
  end
  for _, a in ipairs(p.add or {}) do
    if not byId[a.id] then
      local c = {}; for k, v in pairs(a) do c[k] = v end
      rec.props[#rec.props + 1] = c; byId[a.id] = c
      M.stats.added = M.stats.added + 1
    end
  end
  if p.look then -- polish10: arrays appended to the room's own look, other keys only where the room has none
    rec.look = rec.look or {}
    for k, v in pairs(p.look) do
      local cur = rec.look[k]
      if type(v) == "table" and v[1] ~= nil and type(v[1]) == "table" then
        if type(cur) ~= "table" then cur = {}; rec.look[k] = cur end
        for _, e in ipairs(v) do cur[#cur + 1] = e end
      elseif cur == nil then rec.look[k] = v end
    end
  end
  -- polish13: a room's LOOK tweak (a function over the record: surface tints, edge / apron, the moon's sky and terrain
  -- dressing - never doors, triggers, obstacles, people, zones or the walls' collision)
  if type(p.tweak) == "function" then
    local ok = pcall(p.tweak, rec)
    M.stats.tweaks = (M.stats.tweaks or 0) + (ok and 1 or 0)
  end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

pcall(function() require("src.colosseum.plus.polish.PolishDeoxys13").install(M) end) -- polish13: the Deoxys pass (lq14 rooms)

return M
