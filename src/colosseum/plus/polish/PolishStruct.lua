-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 11: STRUCTURE PASSES applied to a room record at content load (from PolishEdge.apply, right
-- after polish/PolishPatch), keyed by room id. Round 10's fullness pass dressed the rooms with small things and they
-- still read empty (big flat floors, Wes alone in the middle); this pass is STRUCTURAL, measured against the disc's own
-- areas (COLOSSEUM_PLUS.md "density standard"): the oversized floors pulled in (banks / galleries / ledges on the room's
-- own edges, with their collision), mid-ground structures (outcrops, terraces with steps, machine plinths, sheds),
-- layered relief (raised levels and ramps), dressing clustered at every structure, a landmark per room.
--   M.ROOMS["plus:<id>"] = {
--     own = true,                    -- POLISH's own room file: ground records may be appended (false = another agent's
--                                    -- generated room: props / look only, PolishPatch's rule)
--     walls = { { x0, z0, x1, z1, h? } }, levels = { { x0, z0, x1, z1, h } }, ramps = { { x0, z0, x1, z1, h0, h1, axis } },
--     move = { ["<prop id>"] = { x?, z?, y?, f?, scale? } }, drop = { "<prop id>", ... },
--     add = { prop records }, look = { arrays appended to the room's look },
--   }
-- Never doors, triggers, obstacles, people or zones; the puzzles' own walls and floors stay (the appended records stand
-- outside every puzzle's area - tests/colosseum_polish11_test checks the reach). Pure Lua (no love.*).

local M = {}
M.stats = { rooms = 0, walls = 0, levels = 0, ramps = 0, moved = 0, dropped = 0, added = 0, missing = 0 }
M.ROOMS = {}

local function P(id, piece, x, z, f, extra) local e = { id = id, piece = piece, x = x, y = 0, z = z, f = f or 0 }; for k, v in pairs(extra or {}) do e[k] = v end; return e end
M.P = P

local WARM, COOL = { 1.0, 0.72, 0.4 }, { 0.6, 0.85, 1.0 }

-- ---- ROSKA'S DUGOUT (cave; before: zoom flat 0.64-0.75, Wes 34-51 u from anything) -----------------------------------
-- the dug banks pulled in either side (26 u of rock each, full height: they stand on the room's own north edge), her
-- stores' LOFT raised on the east (12 u, a ramp up from the floor), the north face framed by a sandstone arch (the
-- landmark over her bench and kiln), the stores clustered at the bank feet and on the loft
M.ROOMS["plus:desert_dugout"] = {
  own = true,
  -- (round 11b, user: "more rooms like the pyrite caves": the dug banks are an ORGANIC outline now - polish/PolishShape)
  cave = { seed = 7, cell = 8, rough = 0.3, jag = { amp = 10, scale = 30 }, pillars = { { -60, 30, 10 }, { -36, 74, 9 } },
    nooks = { { -96, -50, 16 }, { 100, -90, 14 } },
    outline = { { -22, 124 }, { -62, 122 }, { -78, 104 }, { -86, 76 }, { -100, 56 }, { -108, 30 }, { -104, 0 }, { -112, -30 }, { -110, -60 },
      { -114, -96 }, { -100, -112 }, { -60, -112 }, { -30, -104 }, { 0, -112 }, { 36, -106 }, { 70, -112 }, { 98, -104 }, { 112, -80 },
      { 106, -50 }, { 112, -10 }, { 108, 30 }, { 110, 52 }, { 88, 60 }, { 80, 90 }, { 64, 112 }, { 22, 124 } },
    keep = { { -20, 100, 20, 120 } } },
  -- (8 u: at 12 the loft hid Wes in the strip between it and the kiln); her bench on a dug WORK DAIS (8 u) in the NW
  levels = { { 58, -36, 104, 50, 8 }, { -104, -110, -64, -62, 8 } },
  ramps = { { 38, -16, 58, 16, 0, 8, axis = "x" } },
  move = {
    dg_crates = { x = -90, z = 10 }, dg_crates_b = { x = -90, z = -22 }, dg_drum = { x = 92, z = 24 }, dg_rocks = { x = 90, z = -98 },
    p10_dg1 = { x = -92, z = -56 }, p10_dg2 = { x = -94, z = -38 }, p10_dg4 = { x = 94, z = -24 }, p10_dg6 = { x = -92, z = 30 },
    p10_dg9 = { x = 92, z = 42 }, p10_dg13 = { x = 70, z = 40 }, p10_dg15 = { x = 84, z = 4 },
  },
  drop = { "p10_dg5" },
  add = {
    P("s11_dg_arch", "desert.rock_arch", -6, -100, 0, { scale = 0.85, solid = false }),
    P("s11_dg_rk1", "desert.rock_pair_tall", -100, -92, 0, { scale = 0.9 }), P("s11_dg_rk2", "desert.rock_pair_tall", 98, -46, 90, { scale = 0.8 }),
    P("s11_dg_l1", "pyrite.crate_pair", 80, 36, 0), P("s11_dg_l2", "outskirt.drums_green_pair", 96, 8, 90), P("s11_dg_l3", "lights.barrel_lantern", 66, 26),
    P("s11_dg_w1", "desert.stone_b", -98, 52, 20, { scale = 0.7 }), P("s11_dg_w2", "original3.dry_grass", -96, -10, 0, { solid = false }),
    -- the dugout's SHORING: a timbered stone pillar holding the roof up in the middle of the floor, stores at its foot
    -- (the rock pillars the shape leaves standing, drawn as tall rock: the camera cut keeps a thin block low)
    P("s11_dg_pl1", "desert.rock_pair_tall", -60, 30, 20), P("s11_dg_pl2", "desert.rock_pair_tall", -36, 74, 110, { scale = 0.9 }),
    P("s11_dg_col", "original3.ruin_column", -4, -6, 0, { scale = 1.1 }), P("s11_dg_c1", "pyrite.crates_low", 16, -4, 0), P("s11_dg_c2", "pyrite.barrel", -20, 8),
  },
  look = { pools = { { 70, 20, 30, c = WARM, a = 0.26 }, { -6, -96, 36, c = WARM, a = 0.2 } } },
}

-- ---- THE SUNKEN SHRINE (cave; before: zoom flat 0.34-0.60, Wes 35-65 u from anything) --------------------------------
-- the colonnade's columns on STYLOBATES (8 u plinths), broken stylobate walls flanking the court's way in, the vault
-- seal raised on a DAIS (12 u) with a flight of steps up its south face, fitted blocks at the dais corners; the carved
-- shoulders / glyph panels / sconces and the tablet as round 10 left them
M.ROOMS["plus:desert_ruin"] = {
  own = true,
  -- (the broken stylobate walls are 10 u LEVELS - a wall to Wes, too high to step: the shrine's ground.walls stay its four)
  -- + the court's fallen ALTAR (8 u) in its middle, sand drifted into the entrance hall's corners (8 u)
  levels = { { -70, -236, 70, -150, 12 }, { -136, 24, -104, 136, 8 }, { 104, 24, 136, 136, 8 }, { -112, -100, -100, -30, 10 }, { 100, -100, 112, -30, 10 },
    { -36, -80, 36, -30, 8 }, { -52, 170, -30, 266, 8 }, { 30, 170, 52, 266, 8 } },
  ramps = { { -30, -150, 30, -126, 12, 0, axis = "z" } },
  add = {
    P("s11_sr_bl1", "desert.rock_blocks", -86, -216, 0, { scale = 0.9 }), P("s11_sr_bl2", "desert.rock_blocks", 86, -216, 0, { scale = 0.9 }),
    P("s11_sr_d1", "desert.rock_shards", -106, -24, 0, { scale = 0.7 }), P("s11_sr_d2", "desert.stone_c", 106, -110, 40, { scale = 0.6 }),
    P("s11_sr_al1", "desert.rock_blocks", -14, -58, 0, { scale = 0.6 }), P("s11_sr_al2", "desert.rock_shards", 20, -50, 30, { scale = 0.8 }), P("s11_sr_al3", "original3.bones", 0, -40, 0, { scale = 0.7 }),
    P("s11_sr_h1", "desert.stone_a", -48, 230, 0, { scale = 0.7 }), P("s11_sr_h2", "original3.dry_grass", 48, 200, 0, { solid = false }),
    -- drums of fallen columns beside the processional way
    P("s11_sr_fd1", "desert.stone_a", -46, 10, 30, { scale = 0.7 }), P("s11_sr_fd2", "desert.stone_c", 46, 30, 200, { scale = 0.7 }),
    P("s11_sr_fd3", "desert.stone_b", -46, 100, 0, { scale = 0.6 }), P("s11_sr_fd4", "desert.stone_a", 46, 110, 90, { scale = 0.6 }),
    P("s11_sr_d3", "original3.dry_grass", -50, -144, 0, { solid = false }), P("s11_sr_d4", "original3.dry_grass", 48, -142, 70, { solid = false }),
    -- polish12 (near pass line, cave <= 33): fallen drums ON the processional way's middle, the entrance hall's broken plinths
    P("s12_sr_c1", "desert.stone_a", -18, 14, 40, { scale = 0.6 }), P("s12_sr_c2", "desert.stone_c", 20, -2, 120, { scale = 0.6 }),
    P("s12_sr_e1", "desert.boulder_d", -15, 236, 0, { scale = 0.6 }), P("s12_sr_e2", "desert.boulder_d", 15, 240, 140, { scale = 0.55 }), -- (boulders: a flat stone sank into the hall's sand relief)
  },
  look = { pools = { { 0, -190, 50, c = { 1.0, 0.62, 0.3 }, a = 0.2 } } },
}

-- ---- THE RIMEGLASS CAVERN (cave; the slide puzzle's ice and rocks untouched) -----------------------------------------
-- frozen rock LEDGES (16 u) either side of the porch, the old heat-spring works' gear standing on them
M.ROOMS["plus:ice_cave1"] = {
  own = true,
  levels = { { -140, 100, -100, 190, 16 }, { 100, 100, 140, 190, 16 } }, -- (run on from the ice's side walls: no strip north of them)
  -- polish12: two frozen rock OUTCROPS in the porch, inside the phone-portrait frame (round 11's ledges at x +-100..140
  -- stood off-screen zoomed out); drawn as sculpted rock (polish/PolishSculpt: rock12), their north faces low
  walls = { { -100, 118, -62, 148, 24, rock12 = true }, { 62, 126, 100, 156, 22, rock12 = true } },
  move = { p10_ic1 = { x = -116, z = 132 }, p10_ic2 = { x = 114, z = 130 } },
  add = { P("s11_ic_gen", "cipher_lab.generator", 116, 166, 270), P("s11_ic_cr", "outskirt.crate_weathered_a", -114, 166, 10, { scale = 0.5 }), -- polishC: the 60 u weathered crates at half size (they read as blank boxes, half inside the rock)
    P("s12_ic_rk", "desert.rock_pair_low", -56, 152, 20, { scale = 0.6 }), P("s12_ic_rk2", "desert.rock_pair_low", 56, 112, 160, { scale = 0.55 }) },
  look = { crystals = { { -120, 150, 10, y = 16 }, { 124, 140, 9, n = 3, y = 16 } }, pools = { { 112, 140, 26, c = WARM, a = 0.2 } } },
}

-- ---- THE DEEP RIME (cave; the slick floor and its walkways untouched) -------------------------------------------------
-- porch ledges as the cavern's, and two frozen rock OUTCROPS pulling the walkways in at the hall's waist (40 u: their
-- north faces drawn as shelves by the camera cut)
M.ROOMS["plus:ice_cave2"] = {
  own = true,
  -- (round 11b: the long box hall as a WINDING rock hall - polish/PolishShape: the walkways either side of the slick
  -- floor narrow and widen, the camp in an east bay, a low shelf in the west; the ice, the seal and the porch kept open)
  cave = { seed = 11, cell = 8, rough = 0.3, jag = { amp = 22, scale = 36 },
    pillars = { { -96, 150, 12 }, { 96, 140, 12 }, { -100, -120, 13 }, { 90, -60, 10 }, { -96, 20, 10 },
      { -130, -90, 10 }, { 138, 100, 10 }, { 60, 150, 9 }, { -60, 140, 9 } },
    nooks = { { -150, -10, 18 }, { 150, 10, 18 }, { -140, -200, 14 } },
    outline = { { -30, 190 }, { -140, 190 }, { -152, 150 }, { -136, 104 }, { -150, 64 }, { -124, 24 }, { -112, -20 }, { -132, -60 }, { -152, -104 },
      { -150, -150 }, { -120, -172 }, { -120, -240 }, { 120, -240 }, { 120, -172 }, { 152, -160 }, { 156, -104 }, { 150, -60 }, { 130, -30 },
      { 118, 4 }, { 140, 40 }, { 152, 80 }, { 140, 120 }, { 152, 160 }, { 140, 190 } },
    keep = { { -64, -64, 64, 84 }, { -20, 150, 20, 190 }, { -120, -240, 120, -170 } },
    levels = { { rect = { -152, 126, -112, 186 }, h = 8 } } },
  -- polish12: the porch's outcrops pulled into the phone-portrait frame (sculpted rock, joined to the +-60 pillars)
  walls = { { -60, 112, -30, 140, 24, rock12 = true }, { 30, 118, 60, 146, 22, rock12 = true } },
  move = { p10_id3 = { x = -126, z = 112 }, p10_id2 = { x = 110, z = -192 } },
  add = { P("s11_id_pl1", "desert.rock_pair_tall", -96, 150, 0), P("s11_id_pl2", "desert.rock_pair_tall", 96, 140, 90), P("s11_id_pl3", "desert.rock_pair_tall", -100, -120, 30),
    P("s11_id_pl4", "desert.rock_pair_tall", 90, -60, 0, { scale = 0.8 }), P("s11_id_pl5", "desert.rock_pair_tall", -96, 20, 60, { scale = 0.8 }), P("s11_id_pl6", "desert.rock_pair_tall", -130, -90, 0, { scale = 0.8 }),
    P("s11_id_pl7", "desert.rock_pair_tall", 138, 100, 0, { scale = 0.8 }), P("s11_id_pl8", "desert.rock_pair_tall", 60, 150, 0, { scale = 0.7 }), P("s11_id_pl9", "desert.rock_pair_tall", -60, 140, 0, { scale = 0.7 }),
    P("s11_id_cr1", "outskirt.crate_weathered_a", -124, 156, 20, { scale = 0.5 }), P("s11_id_cr2", "lights.barrel_lantern", 128, 150), P("s11_id_dr", "outskirt.drums_green_pair", 132, 172, 90), -- polishC: the 60 u weathered crate at half size
    P("s11_id_rk1", "desert.rock_pair_low", -110, 50, 0, { scale = 0.8 }), P("s11_id_rk2", "desert.rock_pair_low", 112, -70, 180, { scale = 0.8 }) },
  look = { pools = { { 128, 150, 26, c = WARM, a = 0.22 } } },
}

-- ---- THE ANNEX LANDING (outdoor; before: Wes 36-40 u from anything, 0.67-0.99 of the frame open floor) ----------------
-- raised marble TERRACES (12 u) along both sides of the plaza (stairs down to the carpet walk), the statue fountains and
-- the tank / column standing on them, planter walls lining the walk, a service kiosk on each terrace
M.ROOMS["plus:annex_dock"] = {
  own = true,
  -- + raised PLANTER BEDS (10 u) lining the carpet walk between the lamp piers (a crossing gap at z 20..40)
  levels = { { -260, -230, -128, -10, 12 }, { 128, -230, 260, -10, 12 }, { -48, -40, -32, 20, 10 }, { 32, -40, 48, 20, 10 }, { -48, 40, -32, 104, 10 }, { 32, 40, 48, 104, 10 } },
  ramps = { { -128, -200, -108, -160, 12, 0, axis = "x" }, { 108, -200, 128, -160, 0, 12, axis = "x" } }, -- (north of the statue fountains: at z -130..-80 the stairs ran into them)
  add = {
    P("s11_ad_k1", "bk_realgam.shell_hut", -214, -176, 0), P("s11_ad_k2", "bk_realgam.shell_hut", 214, -110, 0),
    P("s11_ad_pw1", "realgam.planter_wall", -84, 20, 90), P("s11_ad_pw2", "realgam.planter_wall", 84, 20, 90),
    P("s11_ad_b1", "mt_battle.hedge_row_a", -40, -10, 0, { scale = 0.35 }), P("s11_ad_b2", "mt_battle.hedge_row_a", 40, -10, 0, { scale = 0.35 }),
    P("s11_ad_b3", "mt_battle.hedge_row_a", -40, 72, 0, { scale = 0.35 }), P("s11_ad_b4", "mt_battle.hedge_row_a", 40, 72, 0, { scale = 0.35 }),
    P("s11_ad_pb1", "realgam2.capsule_pedestal", -110, 96, 0), P("s11_ad_pb2", "realgam2.capsule_pedestal", 110, 96, 0), -- (clear of the dock sign's front)
    -- urn lamps pairing the walk: at the dome's door and between the beds
    P("s11_ad_u1", "realgam2.urn_lamp", -14, -120, 0), P("s11_ad_u2", "realgam2.urn_lamp", 14, -120, 0), -- (polish12: at the dome's door, near <= 18)
    -- polish12: the plaza's landmark in the walk's middle - the Annex's capsule monument on its pedestal
    P("s12_ad_mon", "realgam2.capsule_pedestal", 0, 0, 0, { scale = 1.3 }), P("s12_ad_cap", "realgam2.tower_capsule", 0, 0, 0, { y = 32, solid = false }),
    P("s11_ad_u3", "realgam2.urn_lamp", -18, -60, 0), P("s11_ad_u4", "realgam2.urn_lamp", 18, -60, 0),
    P("s11_ad_u5", "realgam2.urn_lamp", -18, 60, 0), P("s11_ad_u6", "realgam2.urn_lamp", 18, 60, 0),
    P("s11_ad_c1", "cipher_lab.metal_crate", -150, -30, 0), P("s11_ad_c2", "cipher_lab.steel_cylinder", 150, -30, 0),
  },
}

-- ---- THE SLIDER HALL (interior; the sliders and their dividers untouched) --------------------------------------------
-- raised GALLERIES (14 u) in the lobby's and the landing's outer corners, the pods / crates / pipes on them
M.ROOMS["plus:annex_slides"] = {
  own = true,
  levels = { { -160, 100, -124, 220, 14 }, { 116, 100, 160, 220, 14 }, { -160, -220, -100, -160, 14 }, { -160, -160, -124, -100, 14 }, { 100, -220, 160, -100, 14 } }, -- (the landing's run on to the dividers: pod_1 moved onto it no longer seals the strip north of the divider; the lobby's run on from the dividers)
  move = { pod_2 = { x = -134, z = -196 }, pod_1 = { x = 132, z = -186 } },
  add = { P("s11_as_c1", "cipher_lab.metal_crates", -140, 200, 0), P("s11_as_c2", "cipher_lab.machine_pipes", 140, 170, 270),
    P("s11_as_c3", "cipher_lab.steel_cylinders", -116, -176, 0), P("s11_as_c4", "cipher_lab.duct_block", 116, -206, 90),
    P("s11_as_u1", "realgam2.urn_lamp", -14, 196, 0), P("s11_as_u2", "realgam2.urn_lamp", 14, 196, 0), -- (polish12: at the way in, near <= 10)
    P("s11_as_p1", "realgam2.capsule_pedestal", -58, 150, 0), P("s11_as_p2", "realgam2.capsule_pedestal", 58, 150, 0), P("s11_as_p3", "realgam2.capsule_pedestal", -58, -186, 0), P("s11_as_p4", "realgam2.capsule_pedestal", 58, -186, 0) },
}

-- ---- THE ANNEX LAB (interior; the rig, the tube lift and the partitions untouched) ------------------------------------
-- the east wall's pods raised on an instrument GALLERY (14 u), a machine PLINTH (8 u) in the middle of the floor with
-- the lab's capsule on it, a low west service gallery under the cylinders
M.ROOMS["plus:annex_lab"] = {
  own = true,
  levels = { { 96, 0, 150, 180, 8 }, { -26, 28, 26, 72, 8 }, { -150, -54, -128, 50, 14 } },
  -- polish12 (near <= 10 / walk <= 0.51 / 2 landmarks): the tube landing's control bank west of the step-off, two
  -- instrument banks either side of the floor's middle, the lab's GENERATOR CORE in the centre (the reach's middle)
  walls = { { -134, 76, -114, 110, 20 }, { -62, -46, -44, -6, 16 }, { 44, -46, 62, -6, 16 }, { -92, 0, -74, 40, 16 }, { 74, 44, 92, 84, 16 },
    { -30, -72, -10, -58, 12 }, { 10, -72, 30, -58, 12 }, { -150, 120, -136, 162, 20 } }, -- (+ instrument racks either side, two consoles before the rig (Ormand's way between them), a cabinet by the landing: the walk / landmark lines)
  move = { p10_al4 = { z = 100 } }, -- (the floor clamp off the new plinth)
  add = { P("s11_al_core", "realgam2.capsule_pedestal", 0, 50, 0), P("s11_al_cap", "realgam2.tower_capsule", 0, 50, 0, { y = 25, solid = false }),
    P("s11_al_p1", "cipher_lab.pipe_post_a", -20, 32, 0), P("s11_al_p2", "cipher_lab.pipe_post_b", 20, 68, 0),
    P("s11_al_c1", "cipher_lab.metal_crates", 112, 160, 0), P("s11_al_c2", "cipher_lab.duct_block", 120, -20, 90),
    P("s11_al_k4", "cipher_lab.pipe_post_a", -24, -12, 0), P("s11_al_k5", "cipher_lab.pipe_post_b", 24, -12, 0),
    P("s11_al_k6", "cipher_lab.steel_cylinder", -136, 96, 0), P("s11_al_k7", "cipher_lab.metal_crate", -64, 112, 0),
    P("s11_al_k3", "cipher_lab.steel_cylinder", -40, 120),
    P("s12_al_core", "cipher_lab.generator", 0, -10, 0), P("s12_al_b1", "cipher_lab.machine_pipes", -53, -26, 90, { solid = false }), P("s12_al_b2", "cipher_lab.machine_pipes", 53, -26, 270, { solid = false }),
    P("s12_al_t1", "cipher_lab.pipe_post_a", -124, 70, 0), P("s12_al_t2", "cipher_lab.duct_block", -124, 116, 0) },
  look = { pools = { { 0, 50, 30, c = COOL, a = 0.24 } } },
}

-- ---- RIMEHOLD's three interiors (interior; before: Wes 30-36 u from anything at the room's middle) --------------------
-- a furniture group either side of the walk from the door to the counter; round 10's wall pieces pushed to the walls
-- (they left 12 u lanes behind them)
M.ROOMS["plus:rimehold_rest"] = { move = { p10_rr3 = { x = 64 } }, add = { P("s11_rr1", "interiors.low_table_rug", 24, 12, 0), P("s11_rr2", "furnish.potted_plant", 46, 26) } }
-- (polish12: the way in framed by a pair of pieces at the door - near <= 10 at the spawn)
M.ROOMS["plus:rimehold_mart"] = { move = { p10_rm1 = { x = 64 }, p10_rm2 = { x = -64 } }, add = { P("s11_rm1", "furnish.mart_stand_wood", 24, 10, 0), P("s11_rm2", "interiors.crate_stack_small", -22, 14), P("s11_rm3", "furnish.potted_plant", -14, 36),
  P("s12_rm1", "furnish.bonsai", 14, 34) } }
M.ROOMS["plus:rimehold_lodge"] = { add = { P("s11_rl1", "interiors.armchair", 34, 14, 270), P("s11_rl2", "interiors.side_table", 46, 0), P("s11_rl3", "furnish.potted_plant", -12, 38), P("s11_rl4", "interiors.crate_pair_dark", 20, 36),
  P("s12_rl1", "interiors.side_table", -12, 12) } }

-- ---- the IRONHOLLOW RAIL DEPOT and its underworks (LEGENDS' generated rooms: props only) -----------------------------
M.ROOMS["plus:lq03_depot"] = {
  add = { P("s11_dp_hut", "bk_pyrite.shell_hut", 168, 196, 0), P("s11_dp_l1", "pyrite.crates_low", 132, 184, 0), P("s11_dp_l2", "lights.barrel_lantern", 140, 212),
    P("s11_dp_w1", "pyrite.barrel_group", -132, 196, 0), P("s11_dp_w2", "legends.trail_box", -110, 214, 0),
    P("s11_dp_s1", "pyrite.crate_pair", -30, 170, 0), P("s11_dp_s2", "outskirt.drums_green_pair", 62, 226, 0),
    P("s11_dp_m1", "pyrite.crate_pair", -40, 80, 0), P("s11_dp_m2", "pyrite.crates_low", 40, 76, 0) },
}
M.ROOMS["plus:lq03_b4"] = {
  add = { P("s11_b4_car", "legends.boxcar_a", 60, -170, 90), P("s11_b4_tw", "under.girder_tower", -140, 70, 0, { scale = 0.5 }),
    P("s11_b4_c1", "pyrite.crate_pair", 30, -186, 0), P("s11_b4_c2", "pyrite.barrel_group", 92, -186, 0) },
}

local SET = { x = true, y = true, z = true, f = true, scale = true }

function M.apply(rec)
  local p = rec and rec.id and M.ROOMS[rec.id]
  if not p or rec._struct11 then return false end
  rec._struct11 = true
  local g = rec.ground
  if p.own and type(g) == "table" and (p.cave or p.plan) then -- polish11: an organic plan from polish/PolishShape (the room shape standard)
    local S = require("src.colosseum.plus.polish.PolishShape")
    local spec = {}
    for k, v in pairs(p.cave or p.plan) do spec[k] = v end
    spec.x0, spec.z0, spec.x1, spec.z1 = spec.x0 or g.x0, spec.z0 or g.z0, spec.x1 or g.x1, spec.z1 or g.z1
    spec.wallH = spec.wallH or g.wallH
    local out = p.cave and S.cave(spec) or S.plan(spec)
    for _, key in ipairs({ "walls", "levels", "ramps" }) do for _, w in ipairs(out[key] or {}) do w.s11 = true end end
    S.apply(g, out)
    rec._shape11 = out
  end
  if p.own and type(g) == "table" then
    for _, key in ipairs({ "walls", "levels", "ramps" }) do
      if p[key] then
        g[key] = g[key] or {}
        for _, w in ipairs(p[key]) do
          local c = {}; for k, v in pairs(w) do c[k] = v end
          c.s11 = true
          g[key][#g[key] + 1] = c
          M.stats[key] = M.stats[key] + 1
        end
      end
    end
  end
  rec.props = rec.props or {}
  local byId = {}
  for _, pr in ipairs(rec.props) do if pr.id then byId[pr.id] = pr end end
  if p.drop then
    local dropSet = {}
    for _, id in ipairs(p.drop) do dropSet[id] = true end
    local keep = {}
    for _, pr in ipairs(rec.props) do if pr.id and dropSet[pr.id] then M.stats.dropped = M.stats.dropped + 1; byId[pr.id] = nil else keep[#keep + 1] = pr end end
    rec.props = keep
  end
  for id, set in pairs(p.move or {}) do
    local pr = byId[id]
    if pr then for k, v in pairs(set) do if SET[k] then pr[k] = v end end; M.stats.moved = M.stats.moved + 1
    else M.stats.missing = M.stats.missing + 1 end
  end
  for _, a in ipairs(p.add or {}) do
    if not byId[a.id] then
      local c = {}; for k, v in pairs(a) do c[k] = v end
      rec.props[#rec.props + 1] = c; byId[a.id] = c
      M.stats.added = M.stats.added + 1
    end
  end
  if p.look then
    rec.look = rec.look or {}
    for k, v in pairs(p.look) do
      local cur = rec.look[k]
      if type(v) == "table" and v[1] ~= nil and type(v[1]) == "table" then
        if type(cur) ~= "table" then cur = {}; rec.look[k] = cur end
        for _, e in ipairs(v) do cur[#cur + 1] = e end
      elseif cur == nil then rec.look[k] = v end
    end
  end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

pcall(function() require("src.colosseum.plus.polish.StructB").register(M) end) -- polishB: polish B's room shapes (polish/StructB)
pcall(function() require("src.colosseum.plus.polish.StructC").register(M) end) -- polishC: polish C's room shapes (polish/StructC: Ember Cave, the crawler, the Umbral Works)
pcall(function() require("src.colosseum.plus.polish.StructA").register(M) end) -- polishA round 2: the road side caves' organic outlines (polish/StructA)
return M
