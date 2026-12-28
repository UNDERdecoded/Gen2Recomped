-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2) room "plus:salv_narrows": THE LONG FURROW - THE GLASS NARROWS (chapter SV "SKYFALL",
-- quests/salv.lua). Where the falling core's heat glassed the sand: fulgurite veins and shards between sand-rock ridges, four
-- switchback legs north (salv/SalvShapes) - a side cave off leg 2 (a hidden find), a glass-plugged squeeze on leg 3 (ROCK SMASH),
-- SURVEYOR DOYLE on leg 2, SCRAPKING JUDD (Shadow VIGOROTH) at the Roost's foot. Disc textures / library pieces BY REFERENCE.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 50 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 60 }
local function gp(x, z, r) return { x = x, z = z, r = r, s = "glass", tint = { 190, 210, 224 } } end
local props = {}
local P = {
  -- the landmark: a tall fulgurite spire at the switchbacks' heart; glass veins along every leg; a lantern at each turn
  { "na_spire", "glasslab.fulgurite", -10, 30, 0, 1.6, true }, { "na_spire2", "glasslab.fulgurite", 0, 175, 120, 1.2, true },
  { "na_vein1", "glasslab.shards", -120, 214, 20, 0.9, false }, { "na_vein2", "glasslab.shards", 40, 70, 200, 0.9, false },
  { "na_vein3", "glasslab.shards", -120, -50, 300, 1.0, false }, { "na_vein4", "glasslab.shards", -60, -200, 90, 0.9, false },
  { "na_glass1", "glasslab.fulgurite", 150, 70, 60, 0.8, false }, { "na_glass2", "glasslab.fulgurite", -170, -130, 210, 0.9, false },
  { "na_lamp1", "original3.lantern_post", -226, 150, 90, 1.0, false }, { "na_lamp2", "original3.lantern_post", 226, 40, 270, 1.0, false },
  { "na_lamp3", "original3.lantern_post", -226, -100, 90, 1.0, false }, { "na_lamp4", "original3.lantern_post", 40, -276, 270, 1.0, false },
  { "na_plate1", "aerie.scatter", 90, 100, 30, 0.8, false }, { "na_plate2", "aerie.debris_det", -150, -150, 300, 0.5, false },
  { "na_rock1", "desert.boulder_g", 120, 260, 30, 1.0, true }, { "na_rock2", "desert.rock_cluster", -60, 230, 80, 0.9, true },
  -- JUDD's camp at the Roost's foot: a scrap pile, his tarp, a lantern
  { "na_judd_pile", "aerie.crates", 70, -280, 200, 0.8, true }, { "na_judd_tarp", "salvage.tent", -70, -286, 20, 0.8, true },
  { "na_judd_fin", "salvage.fin", 60, -210, 160, 0.8, false },
  -- cpsalv3 (polish): fulgurite crystal clusters at the chambers' rims, strata ledges on the switchback walls, drifts in the legs
  { "na_xtal1", "salvage.crystal", -238, 172, 40, 0.9, false }, { "na_xtal2", "salvage.crystal", 240, 18, 200, 0.9, false },
  { "na_xtal3", "salvage.crystal", -236, -126, 320, 0.8, false }, { "na_xtal4", "salvage.crystal", 44, -300, 100, 0.8, false },
  { "na_xtal5", "salvage.crystal", 262, 118, 10, 0.7, false }, { "na_strata1", "salvage.strata", -150, 196, 340, 0.8, false },
  { "na_strata2", "salvage.strata", 160, 76, 160, 0.7, false }, { "na_drift1", "salvage.drift", -60, 216, 160, 0.5, false },
  { "na_drift2", "salvage.drift", 30, -40, 0, 0.45, false },
}
for _, p in ipairs(P) do props[#props + 1] = { id = p[1], piece = p[2], x = p[3], y = 0, z = p[4], f = p[5], scale = p[6], solid = p[7] } end
return {
  kind = "room",
  outdoors = true,
  id = "plus:salv_narrows",
  base = "S1_out",
  title = "THE LONG FURROW - THE GLASS NARROWS",
  densityClass = "cave",
  -- 1 = in from the Trench (south), 2 = back down from the Roost (north)
  entries = { { 0, 0, 300, 180 }, { 0, 0, -322, 0 }, { 236, 0, 88, 216 } },   -- cpsalv7: 3 = back out of THE HUMMING HOLLOW (the side cave)
  ground = {
    seatProps = true,
    kind = "cave", x0 = -270, z0 = -360, x1 = 280, z1 = 330,
    wallH = 100,
    south = { h = 9, gaps = { { -24, 24 } }, porch = 28 },
    exitMark = true,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    clear = { 0.8, 0.66, 0.52 },
    light = { amb = { 0.68, 0.6, 0.54 }, inf = { { -0.4, 0.8, 0.45, 1.0, 0.86, 0.7 } },
      pts = { { -10, 50, 30, 0.7, 0.88, 1.0 }, { 0, 30, -260, 1.0, 0.76, 0.5 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, glass = GLASS }, cliffs = { surface = "rock" } },
    polish = {
      doorways = { { x = 0, z = -360, f = 0, kind = "rock", w = 40, h = 44, depth = 10 },
        { x = 268, z = 128, f = 220, kind = "rock", w = 30, h = 38, depth = 12 } },   -- cpsalv7: THE HUMMING HOLLOW's mouth in the side cave's nook
      rock = ROCK,
      faces = { inset = 5, peaks = 24, tint = { 206, 176, 148 } },
      scree = { n = 1.6, r = 7, h = 5 },
      surfaces = { glass = GLASS, dirt = DIRT },
      patches = { gp(-120, 200, 40), gp(60, 90, 44), gp(20, -30, 30), gp(-150, -90, 40), gp(-40, -220, 36), gp(240, 90, 26),
        { x = 0, z = -270, r = 60, s = "dirt", tint = { 160, 130, 104 } } },        -- JUDD's trodden camp
    },
  },
  fx = { haze = { 0.88, 0.76, 0.64, 0.08 } },
  look = {
    cam = { dist = 330, pitch = 0.82 },
    pools = { { -226, 150, 26, c = { 1.0, 0.8, 0.5 }, a = 0.2 }, { 226, 40, 26, c = { 1.0, 0.8, 0.5 }, a = 0.2 }, { -226, -100, 26, c = { 1.0, 0.8, 0.5 }, a = 0.2 },
      { -10, 30, 50, c = { 0.7, 0.9, 1.0 }, a = 0.2 } },
    dust = { rate = 10, x0 = -270, z0 = -360, x1 = 280, z1 = 330, h = 60, c = { 0.95, 0.84, 0.68 }, a = 0.3, wind = 3 },
    glows = { { -10, 30, 30, 22, c = { 0.62, 0.86, 1.0 }, a = 0.3, pulse = 2.4 }, { 0, 20, 175, 16, c = { 0.62, 0.86, 1.0 }, a = 0.24, pulse = 3.1 },
      { 254, 10, 110, 10, c = { 0.62, 0.86, 1.0 }, a = 0.26, pulse = 2 } },        -- the fulgurite's cold shimmer
    grade = { 1.02, 0.97, 0.9, 0.05, vignette = 0.42 },
  },
  zones = { { id = "salv_na_wild", x = -20, y = 0, z = 95, w = 160, d = 40, h = 40, table = "dex_salv.narrows_glass", rate = 0.06 },
    { id = "salv_na_wild2", x = -110, y = 0, z = -150, w = 70, d = 50, h = 40, table = "dex_salv.narrows_glass", rate = 0.06 } },
  obstacles = {
    { id = "na_plug", kind = "crack", x = 20, y = 0, z = -30, f = 90 },               -- ROCK SMASH: leg 3's glass plug (required)
    { id = "na_sign", kind = "sign", x = 40, y = 0, z = 280, f = 0, look = "salv.sign_narrows", piece = "original3.signpost_old" },
    { id = "na_hum", kind = "sign", x = 236, y = 0, z = 28, f = 270, look = "salv.sign_hum", piece = "original3.signpost_old" },   -- cpsalv7: the crew's marker at the side cave
  },
  npcs = {
    { id = "na_doyle", char = 108, x = 60, y = 0, z = 84, f = 270, trainer = "salv.doyle", sight = 70, name = "salv.doyle_name" },
    { id = "na_judd", char = 43, x = 0, y = 0, z = -262, f = 180, trainer = "salv.judd", sight = 60, name = "salv.judd_name" },
  },
  triggers = {
    { id = "salv_narrows_in", x = 0, y = 0, z = 286, w = 60, d = 16, script = "salv.narrows_in", walkIn = true },
  },
  props = props,
  finds = {
    { id = "na_f1", x = 232, z = 78, item = 109, n = 1, hidden = true },         -- STAR PIECE (the side cave; cpsalv7: was 254, 112 - the HOLLOW's door is in the nook now)
    { id = "na_f2", x = -110, z = -62, item = 21, n = 1 },                        -- HYPER POTION (leg 3's nook)
    { id = "na_f3", x = 96, z = -222, item = 25, n = 1 },                        -- MAX REVIVE (by JUDD's camp)
  },
  doors = {
    { id = "to_salv_trench", x = 0, y = 0, z = 322, r = 14, to = { room = "plus:salv_trench", entry = 2 } },
    { id = "to_salv_roost", x = 0, y = 0, z = -352, r = 12, to = { room = "plus:salv_roost", entry = 1 } },
    { id = "to_salv_hollow", x = 262, y = 0, z = 120, r = 12, to = { room = "plus:salv_hollow", entry = 1 } },   -- cpsalv7: THE HUMMING HOLLOW (the side cave's nook)
  },
}
