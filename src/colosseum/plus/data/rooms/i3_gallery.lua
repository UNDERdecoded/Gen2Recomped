-- COLOSSEUM+ LEGENDS round 7 room "plus:i3_gallery": THE RUSTGATE MINE, room 3 of 7 (5 built) - No. 3 ORE GALLERY
-- (chapter I3 "Rustgate", COLOSSEUM_PLUS.md 9 #5). A long working gallery off the haulage shaft's bottom station,
-- ASSEMBLED BY REFERENCE as the adit (Pyrite's rock / dirt / iron, the Under's timber; the Under subway's concrete on the
-- old gallery floor). Three things stand between the shaft and the old ore store - one TYPE PUZZLE each side of a
-- COLLAPSING FLOOR (puzzle/GymMech14 `crumble`):
--   1. the TAILINGS SLIDE across the south passage (TYPE PUZZLE: GROUND - the loan SANDSHREW otherwise);
--   2. the gallery's rotten FLOOR (8 x 5 slabs): each slab cracks under Wes and gives way when he steps off it, some are
--      already gone - one way across without stepping back (a hole drops him to the south strip, the slabs settle);
--   3. the toppled ORE CRATES in the north passage (TYPE PUZZLE: FIGHTING - the loan MACHOP otherwise);
--   then the gallery's head: a CIPHER DIGGER, a bright seam (SQ19), the way north to the HOLDING CELLS.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local CONC = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
return {
  kind = "room",
  id = "plus:i3_gallery",
  base = "M2_houseA_1F",
  title = "No. 3 ORE GALLERY",
  -- 1 = in from the haulage shaft's bottom station (south doorway); 2 = back from the holding cells (the head, north)
  entries = { { 0, 0, 200, 180 }, { 0, 0, -206, 0 }, { -126, 0, -184, 90 }, { 126, 0, -172, 270 } }, -- legends22: 3 = back from the old No. 1 drift (SQ17); legends25: 4 = back from the OLD ORE LINE (SQ18)
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -160, z0 = -240, x1 = 160, z1 = 230,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    walls = {
      -- the south passage (the tailings slide fills it)
      { -160, 80, -58, 140, 28 }, { 58, 80, 160, 140, 28 },
      -- the rotten floor's side ribs
      { -160, -80, -96, 80, 28 }, { 96, -80, 160, 80, 28 },
      -- the north passage (the ore crates block it)
      -- legends23 (build-right c SOUTH MED x2): west of the rotten floor the rib is the camera side of the head's SW corner (the
      -- spoil bench, the old drift's alcove) - a low rock step there; the rest of the rib keeps its 28 u
      { -160, -140, -96, -80, 10 }, { -96, -140, -32, -80, 28 }, { 96, -140, 160, -80, 10 }, { 32, -140, 96, -80, 28 }, -- (the low east step listed first: tests/colosseum_legends7 reads the passage's east edge from the last east piece) -- legends25: the east side mirrors it (the OLD ORE LINE's drift door, SQ18: c SOUTH MED from its alcove)
      -- the gallery head's rock corners
      { -160, -240, -136, -210, 40 }, { 136, -240, 160, -210, 40 },
    },
    plates = { { -60, 150, 60, 210, 0.6 } },           -- the old gallery floor's concrete at the station end
    clear = { 0.045, 0.034, 0.026 },
    light = { amb = { 0.36, 0.31, 0.28 }, inf = { { 0.25, 0.85, 0.45, 0.7, 0.58, 0.44 } },
      pts = { { 0, 40, 180, 0.95, 0.62, 0.3 }, { 0, 30, 110, 0.8, 0.52, 0.26 }, { 0, 34, 0, 0.75, 0.5, 0.26 }, { 0, 30, -110, 0.8, 0.52, 0.26 },
        { 0, 40, -190, 0.9, 0.6, 0.3 }, { -126, 20, -190, 0.7, 0.55, 0.32 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock" },
      lumps = {
        { x = -150, z = 190, r = 12, h = 26, n = 7 }, { x = 150, z = 170, r = 12, h = 24, n = 7 },
        { x = -110, y = 28, z = 110, r = 14, h = 20, n = 7 }, { x = 110, y = 28, z = 110, r = 14, h = 20, n = 7 },
        { x = -128, y = 28, z = 0, r = 14, h = 22, n = 7 }, { x = 128, y = 28, z = -10, r = 14, h = 22, n = 7 },
        { x = -100, y = 28, z = -110, r = 14, h = 20, n = 7 }, { x = 100, y = 28, z = -110, r = 14, h = 20, n = 7 },
      },
    },
    polish = {
      doorways = { { x = 0, z = -240, f = 0, kind = "door", w = 15, h = 22, depth = 10, s = "iron", s2 = "conc" }, -- cpdoor1: depth 10 (was 3: the rock wall's bulge stood across half the doorway)
        { x = -146, z = -184, f = 90, kind = "mine", w = 15, h = 22, depth = 3, s = "wood", s2 = "wood" },
        { x = 148, z = -172, f = 270, kind = "mine", w = 15, h = 22, depth = 3, s = "wood", s2 = "wood" } }, -- legends25: the OLD ORE LINE's timber set in the head's east wall (SQ18; f 270 = facing west, into the head) -- legends22: the old No. 1 drift's timber set (SQ17) -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = { inset = 5, peaks = 22, tint = { 206, 182, 162 } },
      scree = { n = 1.3, r = 6, h = 4 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = {
        { x = -40, z = 190, r = 26, s = "conc", tint = { 180, 176, 170 } }, { x = 0, z = -180, r = 30, s = "gravel", tint = { 150, 128, 108 } },
        { x = 70, z = 180, r = 22, s = "gravel", tint = { 160, 138, 116 } },
      },
      hall = {
        surfaces = { wood = TIMBER, iron = IRON, rail = RAIL },
        pilasters = { every = 56, w = 7, d = 10, s = "wood", to = 76, cap = { h = 5, d = 3, s = "wood" }, skip = { { -18, -240, 18, -226 } } }, -- polishB: pilasters skip the doorway
        ledges = { { y = 76, h = 5, d = 12, s = "wood" } },
        -- timber sets over the passages and the rotten floor's props
        posts = {
          { x = -54, z = 136, w = 6, h = 44, s = "wood" }, { x = 54, z = 136, w = 6, h = 44, s = "wood" },
          { x = -92, z = 76, w = 6, h = 44, s = "wood" }, { x = 92, z = 76, w = 6, h = 44, s = "wood" },
          { x = -92, z = -76, w = 6, h = 44, s = "wood" }, { x = 92, z = -76, w = 6, h = 44, s = "wood" },
          { x = -28, z = -136, w = 6, h = 44, s = "wood" }, { x = 28, z = -136, w = 6, h = 44, s = "wood" },
        },
        beams = {
          { -58, 136, 58, 136, 44, 6, 5, s = "wood" }, { -96, 76, 96, 76, 44, 6, 5, s = "wood" },
          { -96, -76, 96, -76, 44, 6, 5, s = "wood" }, { -32, -136, 32, -136, 44, 6, 5, s = "wood" },
        },
        floor = {
          grates = { { -8, 150, -6, 228, s = "rail", tint = { 170, 150, 140 } }, { 6, 150, 8, 228, s = "rail", tint = { 170, 150, 140 } } },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 120, s = "rock", face = "rock", tint = { 180, 150, 130 } },
        apron = { depth = 160, s = "floor", tint = { 170, 150, 130 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 136, 165, 15, 12, 258, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { 122, -77, 16, 14, 116, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { 7, 162, 15, 12, 92, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 95, -198, 16, 13, 109, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { -132, 188, 14, 11, 174, kind = "pebbles", c = { 60, 40, 26 }, a = 0.32 },
      { 98, 149, 13, 11, 339, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { -25, 119, 9, 8, 360, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -56, 102, 8, 5, 238, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { -31, -57, 18, 13, 122, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { -31, -198, 10, 9, 315, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -130, 146, 16, 10, 241, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 39, -52, 9, 9, 31, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 115, 42, 15, 10, 309, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { -98, 59, 12, 11, 132, kind = "pebbles", c = { 60, 40, 26 }, a = 0.36 },
      { 137, -191, 9, 9, 18, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 15, -13, 10, 7, 211, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { 88, -154, 12, 9, 167, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { 19, -58, 12, 9, 202, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { 62, 135, 15, 9, 45, kind = "pebbles", c = { 60, 40, 26 }, a = 0.30 },
      { -34, -130, 11, 9, 259, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { 67, 47, 10, 7, 65, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { 125, -159, 11, 8, 188, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { -101, -38, 10, 7, 268, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { 18, 64, 17, 11, 275, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -22, -127, 7, 6, 249, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { 89, -124, 18, 17, 251, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { 74, -140, 12, 8, 237, kind = "pebbles", c = { 60, 40, 26 }, a = 0.36 },
      { -36, -2, 11, 9, 330, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { -66, -27, 16, 15, 225, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -36, -27, 9, 8, 191, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { -92, -19, 15, 13, 217, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -118, -93, 10, 6, 7, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 42, -12, 13, 10, 51, kind = "pebbles", c = { 60, 40, 26 }, a = 0.42 },
      { 120, 142, 10, 7, 77, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 90, -168, 14, 13, 192, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 75, 96, 13, 8, 331, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { 121, 146, 10, 8, 357, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -100, -33, 11, 11, 321, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 128, 118, 16, 13, 274, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -49, 105, 9, 8, 256, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { 120, -33, 15, 13, 80, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 } },
    pools = { { -40, 164, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 40, 164, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -84, 74, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 84, -66, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -40, -222, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 180, 34, c = { 0.95, 0.62, 0.30 }, a = 0.22 }, { 0, 110, 34, c = { 0.80, 0.52, 0.26 }, a = 0.22 }, { 0, 0, 34, c = { 0.75, 0.50, 0.26 }, a = 0.22 }, { 0, -110, 34, c = { 0.80, 0.52, 0.26 }, a = 0.22 }, { 0, -190, 34, c = { 0.90, 0.60, 0.30 }, a = 0.22 }, { -126, -190, 34, c = { 0.70, 0.55, 0.32 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -160, z0 = -240, x1 = 160, z1 = 230, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 30, 110, 10, c = { 1.0, 0.68, 0.32 }, a = 0.4, pulse = 7 }, { 0, 30, -110, 10, c = { 1.0, 0.68, 0.32 }, a = 0.4, pulse = 8 },
      { -126, 18, -196, 7, c = { 1.0, 0.9, 0.55 }, a = 0.45, pulse = 3 }, -- the bright seam
    },
    mist = { { 0, 0, 0, y = 2, c = { 0.5, 0.42, 0.36 }, a = 0.16 } },
  },
  obstacles = {
    -- 1) the TAILINGS SLIDE (TYPE PUZZLE: GROUND; the loan SANDSHREW otherwise)
    { id = "tailings", kind = "type", thing = "sand_mound", x = 0, y = 0, z = 110, f = 0, w = 116, d = 26, h = 16, flag = "i3.tailings",
      look = "i3.tailings_look", hint = "i3.tailings_hint", solvedLine = "i3.tailings_solved", doneLook = "i3.tailings_done" },
    -- 2) the ROTTEN FLOOR (collapsing slabs; the column x 24..48 is whole)
    { id = "floor", kind = "crumble", tile = "rock", x = 0, y = 0, z = 0, x0 = -96, z0 = -60, x1 = 96, z1 = 60, cell = 24,
      broken = { { 1, 2 }, { 2, 4 }, { 3, 1 }, { 3, 3 }, { 4, 5 }, { 4, 2 }, { 5, 4 }, { 5, 1 }, { 7, 1 }, { 7, 3 }, { 8, 5 }, { 2, 1 } },
      fallTo = { 36, 0, 72, 180 }, fallLine = "CRACK! The floor gave way - Wes drops back to the gallery's south end!" },
    -- 3) the toppled ORE CRATES (TYPE PUZZLE: FIGHTING; the loan MACHOP otherwise)
    { id = "crates", kind = "type", thing = "heavy_crate", x = 0, y = 0, z = -110, f = 0, w = 64, d = 24, h = 26, flag = "i3.crates",
      look = "i3.crates_look", hint = "i3.crates_hint", solvedLine = "i3.crates_solved", doneLook = "i3.crates_done" },
    { id = "gallery_sign", kind = "sign", x = 60, y = 0, z = 196, f = 0, look = "i3.gallery_sign", piece = "original3.village_sign" },
    { id = "sq18_line_sign", kind = "sign", x = 132, y = 0, z = -194, f = 270, look = "sq18.board_look", piece = "original3.village_sign", when = { flag = "i3.done" } }, -- legends25
  },
  legendSkins = { { id = "crates", piece = "outskirt.crate_weathered_b", scale = 0.5, unsolved = true } },
  npcs = {
    { id = "i3_digger", char = 80, x = 100, y = 0, z = -190, f = 270, trainer = "i3.digger", sight = 60, name = "i3.digger_name" },
  },
  triggers = {
    { id = "i3_gallery_head", x = 0, y = 0, z = -176, w = 30, d = 12, script = "i3.gallery" },
    { id = "sq19_s3", x = -126, y = 0, z = -190, w = 16, d = 16, script = "sq19.s3", when = { flag = "sq19.asked" } },
  },
  zones = { { id = "i3_gallery_wild", x = 0, y = 0, z = -190, w = 120, d = 40, h = 30, table = "dex_areas.rustgate_deep", rate = 0.03 } },
  props = {
    { id = "sq17_station_cart", piece = "pol_b.handcar", x = 0, y = 0, z = 170, f = 0, scale = 0.8 }, -- legends22: an ore car at the station end (build-right density: near 51)
    -- legends22: the old No. 1 drift's timber set in the gallery head's west wall (SQ17), boards across it until OLD JEB asks
    { id = "sq17_drift_post_n", piece = "cipher_lab.pipe_post_a", x = -144, y = 0, z = -170, f = 0, solid = false },
    { id = "sq17_drift_post_s", piece = "cipher_lab.pipe_post_a", x = -144, y = 0, z = -198, f = 0, solid = false },
    { id = "sq17_drift_boards", piece = "relic_forest.plank_mossy", x = -150, y = 8, z = -184, f = 90, solid = false, when = { flag = "sq17.asked", is = false } },
    { id = "l11_1", piece = "outskirt.crate_wheel", x = 88, y = 0, z = -152, f = 350, scale = 0.60 }, -- l11gen (legends25: was 140, -163 - in front of the OLD ORE LINE's drift door)
    { id = "l11_2", piece = "pyrite.barrel_lying", x = 113, y = 0, z = -153, f = 98, scale = 0.98 }, -- l11gen
    { id = "l11_3", piece = "pyrite.crates_barrel", x = 44, y = 0, z = -212, f = 27, scale = 0.60 }, -- l11gen
    { id = "l11_4", piece = "pyrite.barrel_lying", x = 43, y = 0, z = -226, f = 47, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_5", piece = "pyrite.barrel_lying", x = 57, y = 0, z = -220, f = 113, scale = 0.95 }, -- l11gen
    { id = "l11_6", piece = "desert.stone_c", x = -49, y = 0, z = 206, f = 84, scale = 1.05, solid = false }, -- l11gen
    -- the station end: the old track's end stop, crates, lanterns
    { id = "stop", piece = "outskirt.rust_block", x = 0, y = 0, z = 150, f = 0, solid = false, scale = 4 },
    { id = "crates_s", piece = "pyrite.crates_low", x = -120, y = 0, z = 200, f = 90 },
    { id = "barrels_s", piece = "pyrite.barrel_sheet", x = 120, y = 0, z = 196, f = 270, solid = false },
    { id = "lamp_s1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 160, f = 0, solid = false },
    { id = "lamp_s2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 160, f = 0, solid = false },
    -- the rotten floor's edges: spoil, a fallen prop, the old washery pipe
    { id = "spoil_w", piece = "desert.rock_shards", x = -96, y = 0, z = 70, f = 0, solid = false, scale = 0.4 },
    { id = "pipe_e", piece = "pyrite.pipe_l", x = 100, y = 30, z = 0, f = 270, solid = false, scale = 2 },
    { id = "lamp_m", piece = "original3.lantern_post", x = -84, y = 0, z = 70, f = 90, solid = false },
    { id = "lamp_m2", piece = "original3.lantern_post", x = 84, y = 0, z = -70, f = 270, solid = false },
    -- the head: Cipher's survey kit, crates, a cart wheel, the seam
    { id = "survey", piece = "cipher_lab.metal_crates", x = 120, y = 0, z = -222, f = 0 },
    { id = "drums", piece = "outskirt.drums_green_pair", x = -60, y = 0, z = -226, f = 0, solid = false },
    { id = "wheel", piece = "outskirt.crate_wheel", x = 70, y = 0, z = -150, f = 0, scale = 0.5 },
    { id = "seam3", piece = "desert.boulder_b", x = -134, y = 0, z = -200, f = 0, scale = 0.5 },
    { id = "lamp_h", piece = "lights.barrel_lantern", x = -40, y = 0, z = -226, f = 0, solid = false },
  },
  doors = {
    { id = "to_haulage", x = 0, y = 0, z = 252, r = 10, to = { room = "plus:i3_haulage", entry = 2 } },
    { id = "to_sump", x = -140, y = 0, z = -184, r = 10, to = { room = "plus:i3_sump", entry = 1 }, when = { flag = "sq17.asked" } }, -- legends22: the old No. 1 drift (SQ17; boarded until OLD JEB asks)
    { id = "to_line", x = 142, y = 0, z = -172, r = 8, to = { room = "plus:sq18_line", entry = 1 }, when = { flag = "i3.done" } }, -- legends25: the OLD ORE LINE (SQ18)
    { id = "to_cells", x = 0, y = 0, z = -232, r = 10, to = { room = "plus:i3_cells", entry = 1 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -238.8, f = 0 }, stepIn = true }, -- polishB: the cells' steel door panel opens, Wes walks in (polish/DoorStepB)
  },
}
