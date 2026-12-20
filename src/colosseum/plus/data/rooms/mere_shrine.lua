-- COLOSSEUM+ KYOGRE round 3 room "plus:mere_shrine": THE TIDE SHRINE, inside (user 2026-12-19: "the middle tall building
-- should be able to be entered"). The tower on HOLLOWMERE's island, entered from its causeway (east) side. A round plan on
-- three levels (not a box - plus/ocean/OceanShape, built stone):
--   * THE GROUND HALL (0): a round hall with four alcoves - the WARDENS' MURALS (the founders coming up the tunnel, the
--     sea's sleeper, the bell and its tongue, the song behind the north falls - the hidden cave's hint), the keeper's desk,
--     the offering basin; KEEPER ODALIA;
--   * THE KEEPERS' GALLERY (36): a crescent round the north wall, up the west stair - the archive shelves, NOVICE PIM;
--   * THE BELL CHAMBER (72): the inner BELL and the TIDE GLASS - it reads the mere's tide now (the TIDE BELL answers at high
--     water: plus/ocean/OceanRules.tide), up the north stair.
-- The stone is a disc atlas rectangle by reference (Phenac's paving); the pieces by reference.
local STONE = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 24 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:mere_shrine",
  base = "M1_houseA_1F",
  title = "THE TIDE SHRINE",
  -- 1 = in from the island (the door, south); 2 = (spare) the bell chamber
  entries = { { 0, 0, 84, 180 }, { 0, 72, -120, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -150, z0 = -170, x1 = 150, z1 = 280, -- (room south for the camera: the eye stands behind the porch)
    wallH = -2,
    dress = { floor = PAVE, wall = STONE, trim = STONE, plate = PAVE },
    clear = { 0.06, 0.07, 0.09 },
    light = { amb = { 0.5, 0.5, 0.52 }, inf = { { 0.2, 0.9, 0.3, 0.6, 0.58, 0.52 } },
      pts = { { 0, 40, 40, 1.0, 0.8, 0.5, k = { 1, 0.004, 0.0001 } }, { -100, 50, 10, 1.0, 0.75, 0.45, k = { 1, 0.004, 0.0001 } },
        { 100, 50, 10, 1.0, 0.75, 0.45, k = { 1, 0.004, 0.0001 } }, { 0, 90, -120, 0.6, 0.8, 1.0, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        -- THE GROUND HALL (0) and its alcoves
        { "disc", 0, 40, 74, h = 0 },
        { "disc", -82, 70, 24, h = 0 }, { "disc", 82, 70, 24, h = 0 }, { "disc", -96, 20, 26, h = 0 }, { "disc", 92, 6, 24, h = 0 },
        { "poly", h = 0, pts = { { -60, 92 }, { 60, 92 }, { 24, 130 }, { -24, 130 } } }, -- the porch (its sides slant: low lips, never a tall wall between the camera and Wes)
        -- THE KEEPERS' GALLERY (36): a crescent round the north wall
        { "poly", h = 36, pts = { { -126, -6 }, { -104, -72 }, { -50, -104 }, { 0, -110 }, { 50, -104 }, { 104, -72 }, { 126, -6 }, { 92, -14 }, { 62, -52 },
          { 0, -70 }, { -62, -52 }, { -92, -14 } } },
        -- THE BELL CHAMBER (72)
        { "disc", 0, -132, 34, h = 72 },
      },
      ramps = {
        { -128, -6, -92, 46, 36, 0, axis = "z" },   -- the west stair: the hall -> the gallery
        { -16, -126, 16, -86, 72, 36, axis = "z" }, -- the north stair: the gallery -> the bell chamber
      },
      face = { h = 140, over = 10, open = false, noLip = true, back = 24, amp = 4, scale = 30, low = 20, lowCrown = 40, tile = 24, tex = STONE, crownTex = STONE,
        tint = { 226, 220, 206 }, topDark = 0.4, seed = 61, strata = { period = 22, amp = 0.5, seam = 0.25, wave = 1 } },
      ledge = { amp = 1, tex = STONE, tint = { 230, 224, 210 } },
    },
    glows = {
      { 0, 92, -140, 14, c = { 0.5, 0.8, 1.0 }, pulse = 1.2 },                         -- the inner bell's sheen
      { 0, 6, 40, 10, c = { 0.4, 0.8, 1.0 }, pulse = 0.8 },                            -- the offering basin
      { -96, 26, 20, 6, c = { 1.0, 0.8, 0.5 } }, { 92, 26, 6, 6, c = { 1.0, 0.8, 0.5 } }, { -82, 26, 70, 6, c = { 1.0, 0.8, 0.5 } }, { 82, 26, 70, 6, c = { 1.0, 0.8, 0.5 } },
    },
  },
  look = { cam = { dist = 220, pitch = 0.84 } },
  obstacles = {
    { id = "mural_founders", kind = "sign", x = -100, y = 0, z = 74, f = 60, look = "mere_shrine.mural_founders", piece = "signage.chalkboard" },
    { id = "mural_sleeper", kind = "sign", x = 100, y = 0, z = 74, f = 300, look = "mere_shrine.mural_sleeper", piece = "signage.chalkboard" },
    { id = "mural_bell", kind = "sign", x = -116, y = 0, z = 20, f = 90, look = "mere_shrine.mural_bell", piece = "signage.chalkboard" },
    { id = "mural_falls", kind = "sign", x = 112, y = 0, z = 6, f = 270, look = "mere_shrine.mural_falls", piece = "signage.chalkboard" },
    { id = "inner_bell", kind = "sign", x = 0, y = 72, z = -150, f = 0, look = "mere_shrine.inner_bell", piece = "desert.stone_b" },
  },
  npcs = {
    { id = "shrine_odalia", char = 39, x = -30, y = 0, z = 10, f = 20, talk = "mere_shrine.talk_odalia", name = "mere_shrine.odalia_name" },
    { id = "shrine_pim", char = 49, x = 60, y = 36, z = -64, f = 220, talk = "mere_shrine.talk_pim", name = "mere_shrine.pim_name" },
  },
  triggers = {
    { id = "shrine_tideglass", x = 24, y = 72, z = -132, w = 16, d = 16, h = 30, script = "mere_shrine.tide_glass" },
    { id = "shrine_basin", x = 0, y = 0, z = 60, w = 24, d = 10, h = 30, script = "mere_shrine.basin" },
  },
  props = {
    { id = "h_col1", piece = "original3.ruin_column", x = -50, y = 0, z = 90, f = 0, scale = 0.9 },
    { id = "h_col2", piece = "original3.ruin_column", x = 50, y = 0, z = 90, f = 0, scale = 0.9 },
    { id = "h_col3", piece = "original3.ruin_column", x = -62, y = 0, z = 4, f = 0, scale = 0.9 },
    { id = "h_col4", piece = "original3.ruin_column", x = 62, y = 0, z = 4, f = 0, scale = 0.9 },
    { id = "h_basin", piece = "phenac.fountain", x = 0, y = 0, z = 40, f = 0, scale = 0.5 },
    { id = "h_desk", piece = "interiors.desk", x = -40, y = 0, z = -6, f = 0 },
    { id = "h_vase1", piece = "interiors.vase_green", x = -84, y = 0, z = 88, f = 0, solid = false },
    { id = "h_vase2", piece = "interiors.vase_green", x = 84, y = 0, z = 88, f = 0, solid = false },
    { id = "h_lamp1", piece = "lights.glass_lamp", x = -34, y = 0, z = 100, f = 0, solid = false },
    { id = "h_lamp2", piece = "lights.glass_lamp", x = 34, y = 0, z = 100, f = 0, solid = false },
    { id = "h_rug", piece = "interiors.low_table_rug", x = 20, y = 0, z = 0, f = 0, solid = false },
    { id = "h_fern2", piece = "mt_battle.fern_cluster_b", x = 100, y = 0, z = 34, f = 0, solid = false },
    { id = "h_bench", piece = "original2.stone_bench", x = 40, y = 0, z = 74, f = 0 },
    { id = "g_shelf1", piece = "interiors.tv_bookcase", x = -70, y = 36, z = -82, f = 30 },
    { id = "g_shelf2", piece = "furnish.agate_wall_shelf", x = 76, y = 36, z = -80, f = 330 },
    { id = "g_desk", piece = "interiors.bookshelf_desk", x = 20, y = 36, z = -92, f = 0 },
    { id = "g_lamp1", piece = "lights.glass_lamp", x = -110, y = 36, z = -30, f = 0, solid = false },
    { id = "g_lamp2", piece = "lights.glass_lamp", x = 110, y = 36, z = -30, f = 0, solid = false },
    { id = "b_lamp1", piece = "lights.glass_lamp", x = -24, y = 72, z = -150, f = 0, solid = false },
    { id = "b_col1", piece = "original3.ruin_column", x = -26, y = 72, z = -116, f = 0, scale = 0.7 },
    { id = "b_col2", piece = "original3.ruin_column", x = 26, y = 72, z = -116, f = 0, scale = 0.7 },
  },
  doors = {
    { id = "to_island", x = 0, y = 0, z = 124, r = 12, to = { room = "plus:hollowmere", entry = 5 } },
  },
}
