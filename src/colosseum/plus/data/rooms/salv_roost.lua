-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2) room "plus:salv_roost": THE LONG FURROW - THE IRON ROOST (chapter SV "SKYFALL",
-- quests/salv.lua). The mesa top over the Narrows, open sky and a broken rim; switchback ledges round two outcrops (a dead-end
-- lookout east) up to a SKARMORY nest built of torn plates and the AERIE's three STABILIZER FINS (salv/SalvShapes).
--   R1 THE THREE FINS: work a fin loose (A) -> the flock dives (a wild battle, quests/salv.lua p.wild dex_salv.roost_flock); the
--      last fin brings the FLOCK LEADER (Lv 48, catchable). A fled / lost battle leaves the fin wedged - try again. RUI: leave the
--      flock its roost; only the fins go down ANSO's line.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 50 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local FIN = function(i) return { flag = "salv.fin_" .. i, is = false } end
local props = {}
local P = {
  { "ro_nest", "salvage.nest", 0, -214, 0, 1.25, false, nil },
  { "ro_fin1", "salvage.fin", -48, -232, 60, 0.9, false, FIN(1) }, { "ro_fin2", "salvage.fin", 52, -236, 300, 0.9, false, FIN(2) },
  { "ro_fin3", "salvage.fin", 2, -176, 180, 0.9, false, FIN(3) },
  -- the climb: wind-cut rock, a few of the flock's dropped plates, ANSO's line anchor at the top, lanterns the crew left
  { "ro_anchor", "salvage.winch", 90, -150, 210, 0.8, true, nil }, { "ro_plate1", "aerie.scatter", -150, 120, 40, 0.8, false, nil },
  { "ro_plate2", "aerie.scatter", 140, -60, 120, 0.7, false, nil }, { "ro_plate3", "aerie.debris_det", -210, 30, 200, 0.5, false, nil },
  { "ro_rock1", "desert.boulder_g", -100, 40, 20, 1.1, true, nil }, { "ro_rock2", "desert.rock_cluster", 130, 120, 70, 1.0, true, nil },
  { "ro_rock3", "desert.rock_pair_low", -40, 250, 10, 1.0, true, nil }, { "ro_rock4", "desert.boulder_e", 210, -150, 200, 0.9, true, nil },
  { "ro_lamp1", "original3.lantern_post", 30, 200, 270, 1.0, false, nil }, { "ro_lamp2", "original3.lantern_post", -226, 70, 90, 1.0, false, nil },
  { "ro_lamp3", "original3.lantern_post", 180, -50, 270, 1.0, false, nil }, { "ro_view", "original3.signpost_old", 232, 120, 200, 1.0, false, nil },
  -- cpsalv3 (polish; USER: "The Iron Roost with Skarmory nests and metal debris"): two more nests of torn Aerie plates on the rim
  -- ledges, scrap piles along the climb, a strata shelf at the outcrop
  { "ro_nest2", "salvage.nest_b", -84, -262, 30, 0.7, false, nil }, { "ro_nest3", "salvage.nest_b", 96, -258, 200, 0.6, false, nil },
  { "ro_nest4", "salvage.nest_b", 236, 140, 120, 0.55, false, nil }, { "ro_scrap1", "salvage.scrap", -196, 96, 60, 0.8, false, nil },
  { "ro_scrap2", "salvage.scrap", 150, -96, 300, 0.7, false, nil }, { "ro_scrap3", "salvage.scrap", -30, 190, 140, 0.7, false, nil },
  { "ro_strata1", "salvage.strata", -60, 128, 20, 0.6, false, nil },
}
for _, p in ipairs(P) do props[#props + 1] = { id = p[1], piece = p[2], x = p[3], y = 0, z = p[4], f = p[5], scale = p[6], solid = p[7], when = p[8] } end
return {
  kind = "room",
  outdoors = true,
  id = "plus:salv_roost",
  base = "S1_out",
  title = "THE LONG FURROW - THE IRON ROOST",
  densityClass = "cave",
  -- 1 = up from the Narrows (south)
  entries = { { 0, 0, 280, 180 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -280, z0 = -320, x1 = 280, z1 = 310,
    wallH = 34,
    south = { h = 9, gaps = { { -24, 24 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SAND },
    clear = { 0.62, 0.72, 0.86 },                                    -- high, clear sky over the mesa
    light = { amb = { 0.72, 0.66, 0.6 }, inf = { { 0.5, 0.85, 0.3, 1.0, 0.9, 0.76 } }, pts = { { 0, 40, -214, 1.0, 0.86, 0.62 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, dirt = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 4, peaks = 12, tint = { 200, 166, 136 } },
      scree = { n = 2.0, r = 7, h = 5 },
      surfaces = { sand = SAND },
      patches = { { x = 0, z = -214, r = 90, s = "sand", tint = { 200, 184, 160 } }, { x = -150, z = 140, r = 50, s = "sand", tint = { 210, 186, 150 } } },
    },
  },
  fx = { haze = { 0.8, 0.82, 0.88, 0.06 } },
  look = {
    cam = { dist = 330, pitch = 0.78 },
    dust = { rate = 6, x0 = -280, z0 = -320, x1 = 280, z1 = 310, h = 80, c = { 0.95, 0.9, 0.82 }, a = 0.22, wind = 6 },
    glows = { { 52, 16, -236, 8, c = { 0.5, 0.9, 1.0 }, a = 0.22, pulse = 1.6 } },   -- a fin's running light, still flickering
    grade = { 1.0, 0.98, 0.96, 0.04, vignette = 0.36 },
  },
  obstacles = {
    { id = "ro_sign", kind = "sign", x = 40, y = 0, z = 258, f = 0, look = "salv.sign_roost", piece = "original3.signpost_old" },
  },
  triggers = {
    { id = "salv_roost_in", x = 0, y = 0, z = 262, w = 60, d = 16, script = "salv.roost_in", walkIn = true },
    { id = "salv_fin_1", x = -42, y = 0, z = -214, w = 18, d = 14, script = "salv.fin_1", walkIn = false },
    { id = "salv_fin_2", x = 46, y = 0, z = -218, w = 18, d = 14, script = "salv.fin_2", walkIn = false },
    { id = "salv_fin_3", x = 2, y = 0, z = -160, w = 18, d = 14, script = "salv.fin_3", walkIn = false },
  },
  props = props,
  finds = {
    { id = "ro_f1", x = 236, z = 134, item = 3, n = 3 },                          -- GREAT BALL x3 (the lookout)
    { id = "ro_f2", x = -230, z = 110, item = 69, n = 1, hidden = true },         -- PP UP (a nook on the climb)
  },
  doors = {
    { id = "to_salv_narrows", x = 0, y = 0, z = 302, r = 14, to = { room = "plus:salv_narrows", entry = 2 } },
  },
}
