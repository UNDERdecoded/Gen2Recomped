-- COLOSSEUM+ LEGENDS round 17 room "plus:e10_ridge": THE GLIMPSE AHEAD - a few years from now, for one scene (COLOSSEUM_PLUS.md
-- 3.6 Era 3, 9 #22; chapter E10 "Echoes of Orre"). CELEBI's flash slips once: Wes and Rui stand on a dark ridge at night and
-- see new lights on the coast where a research building now stands, and a huge storm turning over the sea. Nobody is met,
-- nothing can be touched, no line names a person or event; CELEBI pulls them back at once (quests/e10.lua ridge). A NEW
-- outdoor layout (hm/HmGround `canyon`, LegendShape: a short ridge top with LOW walls so the land falls away to the north)
-- ASSEMBLED BY REFERENCE: Pyrite's rock and Mt. Battle's dark dust; desert rocks, dry grass; round 17's originals (the far
-- shoreline's lights, the storm cloud) far beyond the ridge; the night sky (plus/space SpaceLook stars). No disc geometry.
-- THE ERA'S LOOK: night - deep blue-black, cold light, wind.
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e10_ridge",
  base = "M1_houseA_1F",
  title = "A RIDGE, SOMEWHEN",
  entries = { { 0, 0, 60, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -140, z0 = -130, x1 = 140, z1 = 110, wallH = 6,
    camCut = { h = 6 },
    blocks = { { -140, 92, 140, 110 } },
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DUST },
    polish = { edge = { h = 4, s = "wall", cap = "trim", face = "wall", drop = 30, clear = { 0 }, apron = { s = "floor", tint = { 70, 76, 96 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 3, tint = { 80, 86, 110 } }, scree = { n = 3, r = 6, h = 4 },
      relief = { seed = 173, noise = { amp = 3.0, scale = 30 }, mounds = { { -80, 40, 40, 30, 7, 0 }, { 90, 20, 40, 30, 8, 0 } }, flat = { { 0, -40, 40 } }, shade = { k = 0.5 } } },
    clear = { 0.03, 0.04, 0.09 },
    light = { amb = { 0.26, 0.3, 0.42 }, inf = { { -0.2, 0.9, -0.3, 0.42, 0.48, 0.7 } } },
    terrain = { surfaces = { rock = ROCK, dust = DUST }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.1, 0.12, 0.2, 0.1 } },
  space = { sky = { stars = 1600, seed = 17 } },
  look = {
    decals = { { 0, -40, 80, 50, 0, kind = "blot", c = { 30, 32, 44 }, a = 0.5 }, { -60, 0, 60, 40, 40, kind = "cracks", c = { 20, 22, 30 }, a = 0.4 } },
    dust = { rate = 30, x0 = -140, z0 = -130, x1 = 140, z1 = 110, h = 40, c = { 0.7, 0.75, 0.9 }, a = 0.4, wind = 2.4 },
    grade = { 0.8, 0.86, 1.08, 0.08, vignette = 0.4 },
  },
  triggers = {
    { id = "e10_ridge_at", x = 0, y = 0, z = 50, w = 60, d = 14, script = "e10.ridge", uxHint = false },
    { id = "e10_ridge_edge", x = 0, y = 0, z = -70, w = 40, d = 10, script = "e10.ridge_look", uxHint = "clue" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_shards", x = 36, y = -0.7, z = 2, f = 120, scale = 0.85, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "original3.dry_grass", x = -49, y = -1.2, z = 13, f = 255, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.rock_pair_low", x = -43, y = -0.7, z = -10, f = 270, scale = 0.91, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.boulder_f", x = 72, y = 4.4, z = 21, f = 255, scale = 0.88, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_shards", x = -96, y = 2.1, z = 52, f = 165, scale = 0.76, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "original3.dry_grass", x = -73, y = 1.2, z = -2, f = 15, scale = 0.84, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- the ridge top: wind-cut rocks, dry grass bent flat
    { id = "rg_rock1", piece = "desert.rock_pair_tall", x = -100, y = 0, z = 20, f = 20, scale = 0.8 },
    { id = "rg_rock2", piece = "desert.hoodoo_a", x = 110, y = 0, z = -10, f = 0, scale = 0.7 },
    { id = "rg_rock3", piece = "desert.rock_ledge", x = -60, y = 0, z = -100, f = 0, scale = 0.8, solid = false },
    { id = "rg_rock4", piece = "desert.rock_flat_b", x = 60, y = 0, z = -96, f = 30, scale = 0.8, solid = false },
    { id = "rg_rock5", piece = "desert.boulder_e", x = 80, y = 0, z = 70, f = 0, scale = 0.6 },
    { id = "rg_rock6", piece = "desert.stone_peak_b", x = -110, y = 0, z = -60, f = 0, scale = 0.7 },
    { id = "rg_grass1", piece = "original3.dry_grass", x = -30, y = 0, z = 10, f = 0, scale = 1.0, solid = false },
    { id = "rg_grass2", piece = "original3.dry_grass", x = 40, y = 0, z = -30, f = 40, scale = 1.1, solid = false },
    { id = "rg_grass3", piece = "original3.dry_grass", x = -60, y = 0, z = -40, f = 80, scale = 0.9, solid = false },
    { id = "rg_grass4", piece = "original3.dry_grass", x = 90, y = 0, z = 40, f = 10, scale = 1.0, solid = false },
    { id = "rg_grass5", piece = "original3.dry_grass", x = -90, y = 0, z = 70, f = 200, scale = 0.9, solid = false },
    { id = "rg_grass6", piece = "original.desert_shrub", x = 20, y = 0, z = 70, f = 0, scale = 0.8, solid = false },
    { id = "rg_grass7", piece = "original.desert_shrub", x = -20, y = 0, z = -80, f = 90, scale = 0.7, solid = false },
    { id = "rg_rock7", piece = "desert.rock_cluster", x = -40, y = 0, z = 80, f = 40, scale = 0.6 },
    { id = "rg_rock8", piece = "desert.rock_pair_low", x = 50, y = 0, z = 30, f = 200, scale = 0.7 },
    { id = "rg_rock9", piece = "desert.stone_b", x = -90, y = 0, z = -20, f = 0, scale = 0.8 },
    { id = "rg_rock10", piece = "desert.boulder_d", x = 120, y = 0, z = 60, f = 90, scale = 0.6 },
    { id = "rg_grass8", piece = "original3.dry_grass", x = 30, y = 0, z = -70, f = 300, scale = 1.0, solid = false },
    { id = "rg_grass9", piece = "original3.dry_grass", x = -40, y = 0, z = 40, f = 160, scale = 0.9, solid = false },
    { id = "rg_grass10", piece = "original.desert_shrub", x = 70, y = 0, z = -20, f = 30, scale = 0.7, solid = false },
    { id = "rg_bones", piece = "original3.bones", x = 100, y = 0, z = -60, f = 0, scale = 0.6, solid = false },
    -- THE VIEW to the north, far below and beyond the ridge: the new lights on the coast, the storm over the sea
    { id = "rg_coast", piece = "legends.coast_lights", x = -100, y = -50, z = -420, f = 0, scale = 3.6, solid = false },
    { id = "rg_coast2", piece = "legends.coast_lights", x = 240, y = -50, z = -470, f = 20, scale = 2.6, solid = false },
    { id = "rg_storm", piece = "legends.storm_cloud", x = 120, y = -60, z = -900, f = 0, scale = 5.0, solid = false },
    { id = "rg_storm2", piece = "legends.storm_cloud", x = -420, y = -80, z = -1050, f = 120, scale = 3.6, solid = false },
  },
  doors = {},
}
