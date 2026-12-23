-- COLOSSEUM+ LEGENDS round 18 room "plus:e11_archive": THE RELIC DEPTHS, lower room 2 - THE LIGHT ARCHIVE (chapter E11, 3.5 /
-- 7.1: "the elders seal the Light archive in the Relic Depths"). The keepers' vault of RECORD STONES: a long vaulted hall,
-- side aisles of carved alcoves and stone shelves of tablets, a raised reading dais in the middle, the INNER SEAL to the north.
-- THE PUZZLE (3.5 "Wes needs a Radiant POKeMON to carry the light through"): the three RECORD STONES before the seal take light
-- only from a RADIANT lead (tier >= 2; a LIGHT lead makes them flicker and fade) and only in the order the LINTEL's verse gives
-- (the SUN, the LEAF, the STAR); a wrong stone drinks the light of the others back. All three lit: the inner seal opens. The
-- PRISM ALCOVE in the east aisle answers only an IRIDESCENT lead (tier >= 3). BINDER OSK (Shadow GENGAR) guards the aisle.
-- A NEW layout (hm/HmGround `cave`, legends/LegendShape) ASSEMBLED BY REFERENCE: the Agate cave's laid stone, carved block and
-- moss, the sanctuary's paving and slabs; library pieces: standing stones (round 17's original), sighting stones, ruin columns,
-- stone benches, workbenches, the Relic Forest's mossy rocks and roots, lanterns.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local SUN, LEAF, STAR = { flag = "e11.rs_sun" }, { flag = "e11.rs_leaf" }, { flag = "e11.rs_star" }
local OPEN = { flag = "e11.seal" }
return {
  kind = "room",
  id = "plus:e11_archive",
  base = "M1_houseA_1F",
  title = "THE LIGHT ARCHIVE",
  -- 1 = in from the root stair (south); 2 = back from the deepest hall (north)
  entries = { { 0, 0, 228, 180 }, { 0, 0, -250, 0 } },
  ground = {
    seatProps = true, -- (legends/LegendGround)
    kind = "cave", x0 = -220, z0 = -290, x1 = 220, z1 = 260,
    wallH = 100,
    camCut = { h = 12 },
    blocks = { { -220, 250, 220, 260 } },
    dress = { floor = PAVE, wall = STONEWALL, trim = STONEWALL, plate = SLAB },
    clear = { 0.012, 0.012, 0.02 },
    light = { amb = { 0.26, 0.25, 0.3 }, inf = { { 0.1, 0.95, 0.3, 0.55, 0.52, 0.6 } } },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 24, clear = { 0 } },
      faces = { inset = 1, peaks = 3, tint = { 170, 166, 160 } }, scree = { n = 2, r = 5, h = 3 },
      surfaces = { moss = MOSS, slab = SLAB },
      patches = { { x = -160, z = 0, r = 30, s = "moss", tint = { 150, 170, 140 } }, { x = 160, z = -80, r = 26, s = "moss", tint = { 150, 170, 140 } }, { x = 0, z = -10, r = 36, s = "slab", tint = { 220, 216, 206 } } },
      relief = { seed = 182, noise = { amp = 0.8, scale = 40 }, flat = { { 0, 0, 120 }, { 0, -190, 80 }, { 0, 228, 24 } }, shade = { k = 0.35 } } },
  },
  fx = { haze = { 0.14, 0.13, 0.2, 0.1 } },
  look = {
    decals = {
      { 181, -111, 42, 33, 162, kind = "blot", c = { 40, 46, 40 }, a = 0.38 },
      { 103, 47, 42, 33, 359, kind = "blot", c = { 40, 46, 40 }, a = 0.25 },
      { -107, -197, 41, 38, 117, kind = "blot", c = { 40, 46, 40 }, a = 0.33 },
      { 58, 187, 46, 24, 281, kind = "blot", c = { 40, 46, 40 }, a = 0.35 },
      { -146, 19, 53, 43, 116, kind = "blot", c = { 40, 46, 40 }, a = 0.34 },
      { 59, 136, 57, 26, 196, kind = "blot", c = { 40, 46, 40 }, a = 0.31 },
      { -89, -59, 52, 40, 140, kind = "blot", c = { 40, 46, 40 }, a = 0.31 },
      { 191, 65, 48, 35, 149, kind = "blot", c = { 40, 46, 40 }, a = 0.33 },
      { -80, -77, 35, 31, 106, kind = "blot", c = { 40, 46, 40 }, a = 0.26 },
      { 8, -104, 48, 32, 116, kind = "blot", c = { 40, 46, 40 }, a = 0.26 },
      { -157, 125, 48, 26, 311, kind = "blot", c = { 40, 46, 40 }, a = 0.33 },
      { 41, 144, 43, 41, 217, kind = "blot", c = { 40, 46, 40 }, a = 0.35 },
      { -170, -111, 31, 41, 19, kind = "blot", c = { 40, 46, 40 }, a = 0.36 },
      { 175, -40, 48, 39, 83, kind = "blot", c = { 40, 46, 40 }, a = 0.28 },
      { 0, -150, 70, 30, 0, kind = "cracks", c = { 70, 66, 60 }, a = 0.3 }, { -150, 60, 40, 60, 0, kind = "blot", c = { 40, 46, 36 }, a = 0.4 },
      { 150, -20, 40, 60, 0, kind = "blot", c = { 40, 46, 36 }, a = 0.4 }, { 0, 120, 90, 40, 0, kind = "blot", c = { 60, 56, 52 }, a = 0.3 },
    },
    -- the record stones' light once filled, the seal's glow, the alcoves' lamps
    pools = {
      { -60, -150, 18, c = { 1.0, 0.85, 0.45 }, a = 0.3, when = SUN }, { 0, -160, 18, c = { 0.55, 1.0, 0.6 }, a = 0.3, when = LEAF },
      { 60, -150, 18, c = { 0.7, 0.85, 1.0 }, a = 0.3, when = STAR }, { 0, -230, 40, c = { 1.0, 0.95, 0.8 }, a = 0.22, when = OPEN },
      { -180, 40, 10, c = { 1.0, 0.75, 0.4 }, a = 0.3 }, { 180, -20, 10, c = { 1.0, 0.75, 0.4 }, a = 0.3 }, { 180, -110, 12, c = { 1.0, 0.6, 0.95 }, a = 0.3 },
      { 0, -10, 40, c = { 0.9, 0.9, 1.0 }, a = 0.1 },
    },
    mist = { { 0, -200, 80, y = 0, c = { 0.6, 0.6, 0.75 }, a = 0.12, rise = 3, top = 30 } },
    dust = { rate = 12, x0 = -220, z0 = -290, x1 = 220, z1 = 260, h = 90, c = { 1.0, 0.95, 0.85 }, a = 0.4, wind = 0.2 },
    grade = { 0.94, 0.92, 1.0, 0.06, vignette = 0.38 },
  },
  obstacles = {
    { id = "e11_seal", kind = "gate", x = 0, y = 0, z = -262, w = 60, d = 8, look = "e11.seal_look", when = OPEN, piece = "legends.crag_wall", scale = 0.5 },
    { id = "e11_lintel", kind = "sign", x = 0, y = 0, z = -214, f = 0, look = "e11.lintel", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "e11_osk", char = 31, x = 130, y = 0, z = 40, f = 270, trainer = "e11.osk", sight = 50, name = "e11.osk_name" },
  },
  triggers = {
    { id = "e11_archive_in", x = 0, y = 0, z = 210, w = 50, d = 12, script = "e11.archive_in" },
    { id = "e11_rs_sun", x = -60, y = 0, z = -132, w = 12, d = 10, script = "e11.rs_sun", uxHint = { icon = "light", spent = OPEN } },
    { id = "e11_rs_leaf", x = 0, y = 0, z = -142, w = 12, d = 10, script = "e11.rs_leaf", uxHint = { icon = "light", spent = OPEN } },
    { id = "e11_rs_star", x = 60, y = 0, z = -132, w = 12, d = 10, script = "e11.rs_star", uxHint = { icon = "light", spent = OPEN } },
    { id = "e11_tablets", x = -170, y = 0, z = -40, w = 12, d = 12, script = "e11.tablets", uxHint = "clue" },
    { id = "e11_prism", x = 176, y = 0, z = -110, w = 10, d = 12, script = "e11.prism", uxHint = { icon = "light", spent = { flag = "e11.prism" } } },
    { id = "e11_archive_aid", x = -26, y = 0, z = 214, w = 12, d = 10, script = "e11.aid", uxHint = "heal" },
  },
  zones = { { id = "e11_archive_wild", x = -150, y = 0, z = 40, w = 50, d = 120, h = 30, table = "dex_post.depths_low_floor", rate = 0.02 } },
  props = {
    { id = "pD2_d1", piece = "relic_forest.rock_moss_a", x = 40, y = 0, z = 223, f = 285, scale = 0.99, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "relic_forest.rock_moss_b", x = 44, y = -0.7, z = 197, f = 180, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "mt_battle.fern_a", x = -49, y = 0.6, z = 205, f = 330, scale = 0.88, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.fern_b", x = -60, y = 0, z = 172, f = 90, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "relic_forest.root_snake", x = 56, y = 0.6, z = 168, f = 210, scale = 0.76, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "mt_battle.sprout", x = 90, y = 0, z = 195, f = 0, scale = 0.71, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 244, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 244, f = 0, solid = false }, -- polishD way-out marker
    -- the three RECORD STONES before the seal (round 17's standing stone), their plinth rocks
    { id = "ar_rs_sun", piece = "legends.standing_stone", x = -60, y = 0, z = -150, f = 0, scale = 0.9 },
    { id = "ar_rs_leaf", piece = "legends.standing_stone", x = 0, y = 0, z = -160, f = 0, scale = 1.0 },
    { id = "ar_rs_star", piece = "legends.standing_stone", x = 60, y = 0, z = -150, f = 0, scale = 0.9 },
    { id = "ar_seal_l", piece = "original3.ruin_column", x = -50, y = 0, z = -262, f = 0, scale = 1.4 },
    { id = "ar_seal_r", piece = "original3.ruin_column", x = 50, y = 0, z = -262, f = 0, scale = 1.4 },
    -- the reading dais: benches round it, a sighting stone, lanterns
    { id = "ar_sight", piece = "legends.sighting_stone", x = 0, y = 8, z = -10, f = 0, scale = 0.8 },
    { id = "ar_bench1", piece = "original2.stone_bench", x = -56, y = 0, z = 20, f = 60, scale = 0.7 },
    { id = "ar_bench2", piece = "original2.stone_bench", x = 56, y = 0, z = 20, f = 300, scale = 0.7 },
    { id = "ar_bench3", piece = "original2.stone_bench", x = -56, y = 0, z = -40, f = 120, scale = 0.7 },
    { id = "ar_bench4", piece = "original2.stone_bench", x = 56, y = 0, z = -40, f = 240, scale = 0.7 },
    { id = "ar_lan1", piece = "lights.barrel_lantern", x = -30, y = 0, z = 238, f = 0, solid = false },
    { id = "ar_lan2", piece = "lights.barrel_lantern", x = 30, y = 0, z = 238, f = 0, solid = false },
    { id = "ar_lan3", piece = "lights.barrel_lantern", x = -26, y = 0, z = -238, f = 0, solid = false },
    { id = "ar_lan4", piece = "lights.barrel_lantern", x = 26, y = 0, z = -238, f = 0, solid = false },
    -- the aisles: the keepers' tablet shelves (columns, stone blocks), alcove lamps, desks
    { id = "ar_col1", piece = "original3.ruin_column", x = -120, y = 0, z = 150, f = 0, scale = 1.2 },
    { id = "ar_col2", piece = "original3.ruin_column", x = 120, y = 0, z = 150, f = 0, scale = 1.2 },
    { id = "ar_col3", piece = "original3.ruin_column", x = -190, y = 0, z = -100, f = 0, scale = 1.1 },
    { id = "ar_col4", piece = "original3.ruin_column", x = 190, y = 0, z = 60, f = 0, scale = 1.1 },
    { id = "ar_shelf1", piece = "desert.rock_blocks", x = -196, y = 0, z = 20, f = 90, scale = 0.6 },
    { id = "ar_shelf2", piece = "desert.rock_blocks", x = -190, y = 0, z = -60, f = 90, scale = 0.6 },
    { id = "ar_shelf3", piece = "desert.rock_blocks", x = 196, y = 0, z = 0, f = 270, scale = 0.6 },
    { id = "ar_shelf4", piece = "desert.rock_blocks", x = 190, y = 0, z = -60, f = 270, scale = 0.6 },
    { id = "ar_desk1", piece = "original3.workbench", x = -150, y = 0, z = -110, f = 90, scale = 0.6 },
    { id = "ar_desk2", piece = "original3.workbench", x = 140, y = 0, z = 100, f = 270, scale = 0.6 },
    { id = "ar_tab1", piece = "desert.stone_a", x = -170, y = 0, z = -20, f = 30, scale = 0.5 },
    { id = "ar_tab2", piece = "desert.stone_b", x = -176, y = 0, z = -60, f = 120, scale = 0.5 },
    { id = "ar_prism", piece = "legends.meteorite", x = 190, y = 0, z = -120, f = 0, scale = 0.6 },
    -- OSK's delving kit, roots through the vault, moss, ferns, rubble
    { id = "ar_osk_crates", piece = "interiors.crate_stack_small", x = 150, y = 0, z = 70, f = 20, scale = 0.59 }, -- polishD
    { id = "ar_osk_rope", piece = "original2.rope_coil", x = 160, y = 0, z = 30, f = 0, scale = 0.6, solid = false },
    { id = "ar_hang1", piece = "agate.root_hanging", x = -100, y = 100, z = 40, f = 0, scale = 1.5, solid = false },
    { id = "ar_hang2", piece = "agate.root_hanging", x = 100, y = 100, z = -100, f = 90, scale = 1.5, solid = false },
    { id = "ar_hang3", piece = "agate.root_hanging", x = 0, y = 100, z = 120, f = 200, scale = 1.4, solid = false },
    { id = "ar_moss1", piece = "relic_forest.rock_moss_a", x = -180, y = 0, z = 120, f = 0, scale = 0.7 },
    { id = "ar_moss2", piece = "relic_forest.rock_moss_b", x = 180, y = 0, z = -170, f = 0, scale = 0.7 },
    { id = "ar_moss3", piece = "relic_forest.rock_moss_a", x = -140, y = 0, z = -190, f = 90, scale = 0.6 },
    { id = "ar_fern1", piece = "mt_battle.fern_cluster_a", x = -150, y = 0, z = 80, f = 0, solid = false },
    { id = "ar_fern2", piece = "mt_battle.fern_cluster_b", x = 150, y = 0, z = -40, f = 0, solid = false },
    { id = "ar_fern3", piece = "mt_battle.fern_a", x = -110, y = 0, z = -170, f = 0, solid = false },
    { id = "ar_fern4", piece = "mt_battle.fern_b", x = 110, y = 0, z = 190, f = 0, solid = false },
    { id = "ar_rub1", piece = "desert.rock_shards", x = -200, y = 0, z = 150, f = 0, scale = 0.6, solid = false },
    { id = "ar_rub2", piece = "desert.rock_shards", x = 200, y = 0, z = 150, f = 0, scale = 0.6, solid = false },
    { id = "ar_rub3", piece = "desert.rock_shards", x = 120, y = 0, z = -230, f = 0, scale = 0.5, solid = false },
    { id = "ar_aid", piece = "interiors.crate_stack_small", x = -34, y = 0, z = 226, f = 0, scale = 0.59 }, -- polishD
    -- legends18 cave dressing (lua18/dress18.lua): ferns, mossy rocks, shards, roots, logs over the floors and landings
    { id = "d18_2", piece = "mt_battle.fern_a", x = -174, y = 0, z = -112, f = 131, scale = 0.91, solid = false }, -- legends18 cave dressing
    { id = "d18_10", piece = "mt_battle.fern_b", x = -124, y = 0, z = 91, f = 262, scale = 1.03, solid = false }, -- legends18 cave dressing
    { id = "d18_11", piece = "mt_battle.fern_a", x = -134, y = 0, z = 107, f = 198, scale = 0.75, solid = false }, -- legends18 cave dressing
    { id = "d18_13", piece = "mt_battle.fern_b", x = -101, y = 0, z = -69, f = 289, scale = 0.99, solid = false }, -- legends18 cave dressing
    { id = "d18_14", piece = "mt_battle.fern_a", x = -107, y = 0, z = -45, f = 231, scale = 1.14, solid = false }, -- legends18 cave dressing
    { id = "d18_15", piece = "mt_battle.fern_a", x = -102, y = 0, z = 57, f = 9, scale = 0.71, solid = false }, -- legends18 cave dressing
    { id = "d18_17", piece = "mt_battle.fern_a", x = -103, y = 0, z = 200, f = 31, scale = 1.03, solid = false }, -- legends18 cave dressing
    { id = "d18_18", piece = "mt_battle.fern_cluster_a", x = -75, y = 0, z = -223, f = 272, scale = 0.92, solid = false }, -- legends18 cave dressing
    { id = "d18_19", piece = "mt_battle.fern_a", x = -84, y = 0, z = -141, f = 168, scale = 1.05, solid = false }, -- legends18 cave dressing
    { id = "d18_20", piece = "mt_battle.fern_cluster_a", x = -70, y = 0, z = -120, f = 42, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_22", piece = "mt_battle.fern_cluster_a", x = -75, y = 0, z = -43, f = 237, scale = 1.15, solid = false }, -- legends18 cave dressing
    { id = "d18_24", piece = "mt_battle.fern_a", x = -85, y = 0, z = 120, f = 243, scale = 0.75, solid = false }, -- legends18 cave dressing
    { id = "d18_25", piece = "mt_battle.fern_a", x = -68, y = 0, z = 146, f = 65, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_28", piece = "mt_battle.fern_cluster_a", x = -44, y = 0, z = -190, f = 52, scale = 1.17, solid = false }, -- legends18 cave dressing
    { id = "d18_29", piece = "mt_battle.fern_b", x = -54, y = 0, z = -173, f = 282, scale = 1.00, solid = false }, -- legends18 cave dressing
    { id = "d18_31", piece = "mt_battle.fern_cluster_a", x = -51, y = 0, z = 41, f = 207, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_32", piece = "mt_battle.fern_cluster_a", x = -42, y = 0, z = 187, f = 74, scale = 0.90, solid = false }, -- legends18 cave dressing
    { id = "d18_33", piece = "mt_battle.fern_b", x = -30, y = 0, z = -273, f = 349, scale = 1.12, solid = false }, -- legends18 cave dressing
    { id = "d18_34", piece = "mt_battle.fern_b", x = -20, y = 0, z = -164, f = 45, scale = 1.16, solid = false }, -- legends18 cave dressing
    { id = "d18_35", piece = "mt_battle.fern_a", x = -20, y = 0, z = -137, f = 146, scale = 0.95, solid = false }, -- legends18 cave dressing
    { id = "d18_37", piece = "mt_battle.fern_a", x = -32, y = 0, z = -72, f = 241, scale = 1.20, solid = false }, -- legends18 cave dressing
    { id = "d18_40", piece = "mt_battle.fern_b", x = -28, y = 0, z = 108, f = 13, scale = 1.13, solid = false }, -- legends18 cave dressing
    { id = "d18_41", piece = "mt_battle.fern_b", x = -24, y = 0, z = 136, f = 251, scale = 0.74, solid = false }, -- legends18 cave dressing
    { id = "d18_42", piece = "mt_battle.fern_a", x = 10, y = 0, z = -284, f = 64, scale = 1.05, solid = false }, -- legends18 cave dressing
    { id = "d18_43", piece = "mt_battle.fern_b", x = 9, y = 0, z = -171, f = 180, scale = 0.75, solid = false }, -- legends18 cave dressing
    { id = "d18_44", piece = "mt_battle.fern_b", x = 6, y = 0, z = -116, f = 47, scale = 0.83, solid = false }, -- legends18 cave dressing
    { id = "d18_45", piece = "mt_battle.fern_a", x = 5, y = 0, z = -98, f = 251, scale = 1.01, solid = false }, -- legends18 cave dressing
    { id = "d18_46", piece = "mt_battle.fern_b", x = -6, y = 8, z = 7, f = 301, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_47", piece = "mt_battle.fern_b", x = -1, y = 0, z = 69, f = 319, scale = 0.88, solid = false }, -- legends18 cave dressing
    { id = "d18_48", piece = "mt_battle.fern_cluster_a", x = 0, y = 0, z = 91, f = 87, scale = 0.77, solid = false }, -- legends18 cave dressing
    { id = "d18_49", piece = "mt_battle.fern_a", x = -6, y = 0, z = 173, f = 93, scale = 0.80, solid = false }, -- legends18 cave dressing
    { id = "d18_50", piece = "mt_battle.fern_a", x = 34, y = 0, z = -225, f = 137, scale = 0.88, solid = false }, -- legends18 cave dressing
    { id = "d18_58", piece = "mt_battle.fern_b", x = 26, y = 0, z = 81, f = 304, scale = 0.78, solid = false }, -- legends18 cave dressing
    { id = "d18_63", piece = "mt_battle.fern_b", x = 54, y = 0, z = -85, f = 262, scale = 1.10, solid = false }, -- legends18 cave dressing
    { id = "d18_64", piece = "mt_battle.fern_b", x = 48, y = 0, z = -71, f = 310, scale = 1.02, solid = false }, -- legends18 cave dressing
    { id = "d18_65", piece = "mt_battle.fern_cluster_a", x = 61, y = 0, z = 4, f = 189, scale = 1.07, solid = false }, -- legends18 cave dressing
    { id = "d18_70", piece = "mt_battle.fern_a", x = 73, y = 0, z = -49, f = 109, scale = 0.80, solid = false }, -- legends18 cave dressing
    { id = "d18_71", piece = "mt_battle.fern_b", x = 87, y = 0, z = 2, f = 230, scale = 0.81, solid = false }, -- legends18 cave dressing
    { id = "d18_72", piece = "mt_battle.fern_a", x = 83, y = 0, z = 41, f = 266, scale = 0.94, solid = false }, -- legends18 cave dressing
    { id = "d18_73", piece = "mt_battle.fern_a", x = 75, y = 0, z = 56, f = 107, scale = 0.89, solid = false }, -- legends18 cave dressing
    { id = "d18_74", piece = "mt_battle.fern_a", x = 84, y = 0, z = 81, f = 99, scale = 0.92, solid = false }, -- legends18 cave dressing
    { id = "d18_75", piece = "mt_battle.fern_b", x = 112, y = 0, z = -163, f = 183, scale = 1.10, solid = false }, -- legends18 cave dressing
    { id = "d18_76", piece = "mt_battle.fern_cluster_a", x = 114, y = 0, z = 29, f = 85, scale = 0.76, solid = false }, -- legends18 cave dressing
    { id = "d18_81", piece = "mt_battle.fern_b", x = 123, y = 0, z = 136, f = 14, scale = 0.91, solid = false }, -- legends18 cave dressing
    { id = "d18_83", piece = "mt_battle.fern_a", x = 159, y = 0, z = -62, f = 129, scale = 0.99, solid = false }, -- legends18 cave dressing
    { id = "d18_84", piece = "mt_battle.fern_a", x = 154, y = 0, z = 8, f = 263, scale = 0.74, solid = false }, -- legends18 cave dressing
    { id = "d18_85", piece = "mt_battle.fern_b", x = 154, y = 0, z = 55, f = 243, scale = 1.12, solid = false }, -- legends18 cave dressing
    { id = "d18_87", piece = "mt_battle.fern_a", x = 176, y = 0, z = 91, f = 272, scale = 0.79, solid = false }, -- legends18 cave dressing
    { id = "d18_88", piece = "desert.rock_pair_low", x = -184, y = 0, z = -134, f = 259, scale = 0.60 }, -- legends18 cave dressing
    { id = "d18_89", piece = "desert.rock_pair_low", x = -187, y = 0, z = 73, f = 308, scale = 0.90 }, -- legends18 cave dressing
    { id = "d18_90", piece = "desert.rock_pair_low", x = -129, y = 0, z = -74, f = 248, scale = 0.64 }, -- legends18 cave dressing
    { id = "d18_91", piece = "relic_forest.rock_moss_a", x = -138, y = 0, z = 47, f = 44, scale = 0.50 }, -- legends18 cave dressing -- polishD
    { id = "d18_93", piece = "relic_forest.rock_moss_a", x = -89, y = 0, z = -82, f = 190, scale = 0.60 }, -- legends18 cave dressing -- polishD
    { id = "d18_94", piece = "relic_forest.rock_moss_a", x = -94, y = 0, z = 81, f = 153, scale = 0.41 }, -- legends18 cave dressing -- polishD
    { id = "d18_95", piece = "desert.rock_pair_low", x = -58, y = 0, z = 153, f = 343, scale = 0.69 }, -- legends18 cave dressing
    { id = "d18_96", piece = "relic_forest.rock_moss_a", x = -33, y = 0, z = -206, f = 214, scale = 0.39 }, -- legends18 cave dressing -- polishD
    { id = "d18_97", piece = "desert.stone_b", x = -36, y = 0, z = 84, f = 264, scale = 0.75 }, -- legends18 cave dressing
    { id = "d18_99", piece = "relic_forest.rock_moss_a", x = 62, y = 0, z = 46, f = 129, scale = 0.48 }, -- legends18 cave dressing -- polishD
    { id = "d18_101", piece = "relic_forest.rock_moss_a", x = 118, y = 0, z = -136, f = 88, scale = 0.36 }, -- legends18 cave dressing -- polishD
    { id = "d18_102", piece = "desert.stone_c", x = 101, y = 0, z = 15, f = 264, scale = 0.54 }, -- legends18 cave dressing
    { id = "d18_103", piece = "desert.rock_pair_low", x = 110, y = 0, z = 102, f = 146, scale = 0.63 }, -- legends18 cave dressing
    { id = "d18_108", piece = "agate.root_knot", x = 202, y = 0, z = 31, f = 289, scale = 0.50 }, -- legends18 cave dressing
  },
  doors = {
    { id = "to_stair", x = 0, y = 0, z = 250, r = 12, to = { room = "plus:e11_stair", entry = 2 } },
    { id = "to_deep", x = 0, y = 0, z = -280, r = 12, to = { room = "plus:e11_deep", entry = 1 }, when = OPEN },
  },
}
