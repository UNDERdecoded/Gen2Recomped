-- COLOSSEUM+ round 8 room "plus:oasis_r2_deep": UNDER THE OASIS - the underwater world below the wash-bend
-- pool's DIVE spots (COLOSSEUM_PLUS.md 16.3; user feedback 2026-12-16). A NEW layout (hm/HmGround), ASSEMBLED in
-- the ORRE LOOK from the game's own textures BY REFERENCE: a sandy floor (Phenac's sand), the basin's rock walls
-- (Pyrite's canyon rock), sunken RUINS (Phenac's old paving and wall stone on the low plates and the broken wall
-- stubs). `underwater = true` (hm/HmUnderwater): the blue hue, caustics, ripple, fog and bubbles; Wes swims.
-- LIGHT SHAFTS (`shaft`) stand under the pool's two dark-water spots: the field-move button in one surfaces
-- Wes at the matching spot above, riding again. Original: the layout only.
return {
  kind = "room",
  id = "plus:oasis_r2_deep",
  base = "M1_houseA_1F",
  title = "OASIS SPRING (UNDERWATER)",
  underwater = true,
  entries = { { -30, 0, 0, 180 }, { 50, 0, 60, 180 } }, -- under the two DIVE spots
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -220, z0 = -220, x1 = 220, z1 = 220,
    wallH = 70,
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      plate = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 },
    },
    -- the sunken ruins: broken wall stubs and outcrops
    walls = {
      { -150, -120, -110, -108, 26 }, { -150, -108, -138, -60, 18 },
      { 110, 100, 170, 112, 22 }, { 158, 112, 170, 150, 30 },
      { -60, 140, -20, 180, 40 }, { 120, -180, 200, -150, 48 },
    },
    -- polish1: the basin's flat walls -> rock skins with a broken top line, scree, gravel and silt drifts
    polish = {
      edge = { h = 4, s = "wall", cap = false, face = "wall", drop = 30, apron = { s = "floor", tint = { 160, 166, 160 }, hold = 0.35 } }, -- polish8 (sweep: the 70 u south cliff filled the frame): the spring's floor ends at a rock lip over the deeper bed (polish/PolishEdge)
      faces = { inset = 5, peaks = 16, tint = { 190, 196, 200 } }, scree = { n = 3, r = 8, h = 6 },
      patches = {
        { x = -160, z = 60, r = 36, s = "gravel", tint = { 200, 184, 166 } }, { x = 150, z = -60, r = 40, s = "gravel", tint = { 200, 184, 166 } }, { x = 40, z = 170, r = 32, s = "gravel", tint = { 200, 184, 166 } },
        { x = -80, z = -170, r = 30, s = "gravel", tint = { 200, 184, 166 } }, { x = 100, z = 40, r = 22, s = "gravel", tint = { 180, 186, 190 } },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
    },
    terrain = {
      surfaces = {
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 28 },
      },
      lumps = {
        { x = -120, z = 120, r = 12, h = 8, s = "rock" }, { x = 180, z = 60, r = 14, h = 9, s = "rock" }, { x = -30, z = -190, r = 10, h = 6, s = "rock" },
        { x = 60, z = -120, r = 9, h = 5, s = "rock" }, { x = -190, z = -170, r = 14, h = 9, s = "rock" },
      },
    },
    -- the ruin floors (Phenac's old paving)
    plates = { { -170, -140, -90, -60, 1.0 }, { 100, 90, 180, 160, 1.0 }, { -20, -200, 40, -150, 0.8 } },
  },
  -- assets1: DRESSED from the asset library: original seaweed and coral-like rocks (the disc has no
  -- underwater plants), Snagem's desert boulders and Phenac's sandstone pieces as sunken ruins (by reference)
  props = {
    { id = "weed_a", piece = "original.seaweed", x = -84, y = 0, z = 40, f = 0 },
    { id = "weed_b", piece = "original.seaweed", x = -96, y = 0, z = 64, f = 120, scale = 1.25 },
    { id = "weed_c", piece = "original.seaweed", x = 100, y = 0, z = -40, f = 60 },
    { id = "weed_d", piece = "original.seaweed", x = 124, y = 0, z = -16, f = 200, scale = 0.8 },
    { id = "weed_e", piece = "original.seaweed", x = -160, y = 0, z = 116, f = 30, scale = 1.4 },
    { id = "weed_f", piece = "original.seaweed", x = 28, y = 0, z = 150, f = 300 },
    { id = "weed_g", piece = "original.seaweed", x = 164, y = 0, z = 44, f = 90, scale = 1.1 },
    { id = "weed_h", piece = "original.seaweed", x = -20, y = 0, z = -96, f = 10, scale = 0.9 },
    { id = "coral_a", piece = "original.coral_rock", x = -60, y = 0, z = -56, f = 0 },
    { id = "coral_b", piece = "original.coral_rock", x = 140, y = 0, z = 4, f = 140, scale = 1.3 },
    { id = "coral_c", piece = "original.coral_rock", x = -140, y = 0, z = 164, f = 250, scale = 0.9 },
    { id = "rock_a", piece = "desert.boulder_d", x = -184, y = 0, z = -20, f = 0, scale = 1.4 },
    { id = "rock_b", piece = "desert.rock_pair_low", x = 80, y = 0, z = -172, f = 60 },
    { id = "rock_c", piece = "desert.boulder_g", x = 92, y = 0, z = 104, f = 200 },
    { id = "ruin_block", piece = "phenac.wall_block", x = -40, y = 0, z = -128, f = 30 },
    { id = "ruin_stairs", piece = "phenac.stairs", x = 150, y = 0, z = 150, f = 90, scale = 0.7 },
    { id = "ruin_planter", piece = "phenac.planter_round", x = -104, y = 0, z = -40, f = 0 },
    { id = "sunk_plank", piece = "relic_forest.plank_mossy", x = 8, y = 0, z = -60, f = 25, scale = 2 },
  },
  obstacles = {
    { id = "shaft_west", kind = "shaft", x = -30, y = 0, z = 0, r = 16, to = { room = "plus:oasis_r2", entry = 2 } },
    { id = "shaft_east", kind = "shaft", x = 50, y = 0, z = 60, r = 14, to = { room = "plus:oasis_r2", entry = 3 } },
    { id = "spring_rock", kind = "crack", x = -120, y = 0, z = -90, f = 10, item = 13, n = 1 },
  },
}
