-- COLOSSEUM+ LEGENDS round 15 room "plus:lq15_grove": THE TIME GROVE - a forest under the earth beyond the RELIC DEPTHS' great
-- door (COLOSSEUM_PLUS.md 9 #19, LQ15 "The Grove Hunt"). In from the SHIFTING HALL (plus:e9_shift; the door is lq15k's roomAdd),
-- on north to THE GROVE'S HEART (plus:lq15_heart). An ORGANIC forest floor (hm/HmGround `canyon`, shaped by legends/LegendShape:
-- the walk winds between giant trunks and root walls, a raised MOSS BANK with its steps, the brook's cleft, the round HOUR
-- CLEARING) ASSEMBLED BY REFERENCE: the Relic Stone sanctuary's grass and mossy cliff, the Agate cave's moss and earth; the
-- Relic Forest's pines / tall trees / trunks / canopies / roots / mossy rocks, Agate's root arches and spire trees, Mt. Battle's
-- ferns / bushes / flowers, ruin columns for the HOUR STONES. No disc geometry is copied.
-- The way: the door's landing -> TRACKER SAPLA (Shadow VILEPLUME) -> the BROOK (TYPE PUZZLE GRASS `vine_bridge`) -> the HOUR
-- CLEARING (the carving; four HOUR STONES woken in the grove's order) -> the ROOT WALL draws apart -> TRACKER HOLM (Shadow
-- BEEDRILL) -> the heart's archway.
local GRASS = { room = "M3_shrine_1F", mat = 1, px = { 770, 2, 252, 252 }, tile = 48 }
local CLIFF = { room = "M3_shrine_1F", mat = 1, px = { 770, 770, 252, 252 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local ASKED = { flag = "lq15.asked" }
local HOURS = { flag = "lq15.hours" }
local function lit(h) return { any = { { flag = "lq15.h_" .. h }, HOURS } } end
return {
  kind = "room",
  outdoors = true,
  id = "plus:lq15_grove",
  base = "M1_houseA_1F",
  title = "TIME GROVE",
  -- 1 = in at the great door (south); 2 = back out of the heart (north)
  entries = { { 0, 0, 258, 180 }, { 0, 0, -276, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    canopyFade = true, -- legends17: canopies / trees between the camera and Wes fade (legends/CanopyFade)
    kind = "canyon", x0 = -240, z0 = -330, x1 = 240, z1 = 300,
    camCut = { h = 12 },
    blocks = { { -240, 284, 240, 300 } },
    dress = { floor = GRASS, wall = CLIFF, trim = CLIFF, plate = EARTH },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 120, 150, 100 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 150, 170, 140 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { trail = EARTH },
      trails = {
        { pts = { { 0, 280 }, { -50, 200 }, { -60, 110 }, { -40, 40 }, { -30, -40 }, { 0, -120 }, { 0, -200 }, { 0, -300 } }, w = 16, lift = 1.0, tint = { 150, 130, 100 } },
      },
      relief = { seed = 151, noise = { amp = 2.4, scale = 38 }, trails = 1.0,
        mounds = { { 130, 140, 40, 34, 9, 0 }, { -170, 40, 36, 40, 8, 0 }, { 150, -60, 34, 30, 8, 0 }, { -150, -220, 34, 30, 8, 0 } },
        flat = { { 0, 258, 26 }, { 0, -276, 24 }, { 0, -120, 70 }, { -40, 40, 26 } },
        shade = { k = 0.4 } } },
    clear = { 0.62, 0.78, 0.66 },
    light = { amb = { 0.56, 0.66, 0.56 }, inf = { { 0.25, 0.9, 0.35, 0.9, 1.0, 0.82 } },
      pts = { { 0, 60, -120, 0.7, 1.0, 0.6 } } },
    terrain = { surfaces = { rock = CLIFF, grass = GRASS, earth = EARTH }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.7, 0.9, 0.72, 0.07 } },
  look = {
    decals = {
      -- legends16: the trees' shade on the floor
      { -147, 12, 59, 35, 34, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { -138, 85, 59, 44, 269, kind = "blot", c = { 22, 40, 20 }, a = 0.40 },
      { -144, 130, 55, 41, 190, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -138, 200, 60, 40, 288, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { -140, 232, 49, 48, 37, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { -107, 90, 42, 47, 180, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { -111, 121, 48, 42, 314, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { -117, 238, 41, 36, 94, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { -115, 266, 57, 41, 92, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { -86, -27, 52, 47, 127, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { -81, 52, 55, 40, 29, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { -83, 83, 55, 48, 130, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { -74, 201, 60, 36, 236, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { -76, 238, 43, 38, 271, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { -86, 267, 55, 48, 141, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { -42, -308, 58, 48, 234, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { -30, -281, 58, 41, 328, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { -33, -233, 51, 38, 174, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { -48, -202, 60, 46, 109, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { -36, 77, 45, 37, 59, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { -48, 232, 54, 42, 314, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { -50, 271, 56, 47, 22, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { -3, 14, 46, 45, 16, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { -2, 58, 46, 39, 202, kind = "blot", c = { 22, 40, 20 }, a = 0.40 },
      { -10, 92, 60, 34, 175, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { -9, 149, 48, 40, 331, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { -4, 197, 43, 50, 109, kind = "blot", c = { 22, 40, 20 }, a = 0.43 },
      { 34, -304, 50, 38, 321, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 30, -276, 45, 49, 112, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { 31, -230, 50, 49, 84, kind = "blot", c = { 22, 40, 20 }, a = 0.43 },
      { 24, -61, 44, 35, 204, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { 36, -27, 42, 44, 174, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { 38, 130, 58, 43, 291, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { 32, 153, 51, 40, 43, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { 39, 191, 51, 39, 59, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { 27, 228, 53, 35, 263, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { 37, 257, 44, 41, 206, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { 60, -304, 53, 50, 305, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { 75, -166, 60, 36, 143, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { 58, -134, 57, 45, 341, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 70, 191, 52, 45, 38, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { 72, 273, 56, 34, 188, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { 98, 96, 51, 39, 239, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { 110, 124, 53, 43, 67, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { 113, 162, 44, 41, 61, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { 98, 193, 51, 39, 72, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { 134, 114, 57, 47, 335, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -134, 111, 32, 33, 230, kind = "blot", c = { 30, 50, 26 }, a = 0.32 },
      { -114, 152, 26, 30, 323, kind = "blot", c = { 30, 50, 26 }, a = 0.27 },
      { -115, 202, 33, 29, 167, kind = "blot", c = { 30, 50, 26 }, a = 0.31 },
      { -112, 253, 34, 34, 269, kind = "blot", c = { 30, 50, 26 }, a = 0.33 },
      { -66, -21, 28, 30, 46, kind = "blot", c = { 30, 50, 26 }, a = 0.33 },
      { -73, 73, 27, 25, 216, kind = "blot", c = { 30, 50, 26 }, a = 0.27 },
      { -84, 120, 37, 27, 187, kind = "blot", c = { 30, 50, 26 }, a = 0.33 },
      { -73, 205, 33, 22, 315, kind = "blot", c = { 30, 50, 26 }, a = 0.29 },
      { -70, 258, 37, 28, 179, kind = "blot", c = { 30, 50, 26 }, a = 0.36 },
      { -39, -310, 39, 33, 133, kind = "blot", c = { 30, 50, 26 }, a = 0.26 },
      { -41, -266, 29, 27, 27, kind = "blot", c = { 30, 50, 26 }, a = 0.30 },
      { -29, 120, 34, 27, 83, kind = "blot", c = { 30, 50, 26 }, a = 0.31 },
      { 21, -83, 37, 25, 29, kind = "blot", c = { 30, 50, 26 }, a = 0.36 },
      { 23, 13, 37, 32, 245, kind = "blot", c = { 30, 50, 26 }, a = 0.26 },
      { 16, 98, 27, 23, 20, kind = "blot", c = { 30, 50, 26 }, a = 0.32 },
      { 10, 154, 26, 27, 245, kind = "blot", c = { 30, 50, 26 }, a = 0.30 },
      { 19, 193, 32, 22, 118, kind = "blot", c = { 30, 50, 26 }, a = 0.30 },
      { 61, -296, 40, 33, 71, kind = "blot", c = { 30, 50, 26 }, a = 0.27 },
      { 55, -226, 37, 31, 141, kind = "blot", c = { 30, 50, 26 }, a = 0.34 },
      { 51, -170, 28, 27, 250, kind = "blot", c = { 30, 50, 26 }, a = 0.27 },
      { 60, -79, 36, 21, 180, kind = "blot", c = { 30, 50, 26 }, a = 0.26 },
      { 70, -35, 34, 34, 272, kind = "blot", c = { 30, 50, 26 }, a = 0.30 },
      { 72, 203, 28, 32, 336, kind = "blot", c = { 30, 50, 26 }, a = 0.33 },
      { 101, 116, 29, 22, 191, kind = "blot", c = { 30, 50, 26 }, a = 0.37 },
      { 108, 158, 33, 31, 281, kind = "blot", c = { 30, 50, 26 }, a = 0.26 },
      { 149, 113, 30, 30, 16, kind = "blot", c = { 30, 50, 26 }, a = 0.32 },
      -- the BROOK in its cleft (a band of water-dark stone and wet moss across the path)
      { -40, 40, 220, 26, 0, kind = "blot", c = { 40, 70, 80 }, a = 0.55 }, { -40, 40, 260, 40, 0, kind = "blot", c = { 50, 80, 60 }, a = 0.35 },
      { 0, -120, 120, 120, 0, kind = "cracks", c = { 60, 70, 50 }, a = 0.25 },   -- the clearing's old ring of flagstones
      { -100, 200, 30, 22, 30, kind = "blot", c = { 60, 50, 36 }, a = 0.5 }, { 90, 100, 26, 20, 80, kind = "blot", c = { 60, 50, 36 }, a = 0.45 },
      { -120, -60, 28, 20, 140, kind = "pebbles", c = { 70, 80, 60 }, a = 0.5 }, { 110, -180, 24, 18, 20, kind = "pebbles", c = { 70, 80, 60 }, a = 0.5 },
      { 40, 230, 20, 16, 0, kind = "blot", c = { 60, 50, 36 }, a = 0.4 }, { -60, -250, 22, 18, 60, kind = "blot", c = { 60, 50, 36 }, a = 0.45 },
    },
    pools = { { -155, 53, 16, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { -154, 127, 12, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { -86, -89, 15, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { -117, 75, 15, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { -72, -80, 16, c = { 1.0, 0.95, 0.65 }, a = 0.18 }, { -56, -48, 22, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { -67, 1, 22, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -59, 102, 19, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -72, 175, 19, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { -44, 221, 14, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 2, -237, 22, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { -1, -179, 13, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { -21, -52, 13, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { 15, 7, 22, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -16, 81, 13, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 17, 96, 12, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -9, 222, 20, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { 31, -236, 20, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { 58, -176, 20, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { 41, -140, 22, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { 68, -50, 15, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { 53, 165, 14, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { 87, -101, 20, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { 138, 129, 12, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { 150, 149, 14, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, -- legends16: dappled light through the canopy
      { 0, -120, 80, c = { 0.6, 1.0, 0.6 }, a = 0.14 }, { -62, -110, 24, c = { 0.5, 1.0, 0.6 }, a = 0.3, when = lit("night") },
      { -30, -170, 24, c = { 0.5, 1.0, 0.6 }, a = 0.3, when = lit("dusk") }, { 30, -170, 24, c = { 0.5, 1.0, 0.6 }, a = 0.3, when = lit("noon") },
      { 62, -110, 24, c = { 0.5, 1.0, 0.6 }, a = 0.3, when = lit("dawn") } },
    glows = { { -62, 30, -110, 7, c = { 0.5, 1.0, 0.6 }, a = 0.8, pulse = 2.5, when = lit("night") }, { -30, 30, -170, 7, c = { 0.5, 1.0, 0.6 }, a = 0.8, pulse = 2.5, when = lit("dusk") },
      { 30, 30, -170, 7, c = { 0.5, 1.0, 0.6 }, a = 0.8, pulse = 2.5, when = lit("noon") }, { 62, 30, -110, 7, c = { 0.5, 1.0, 0.6 }, a = 0.8, pulse = 2.5, when = lit("dawn") } },
    mist = { { -40, 40, 90, y = -2, c = { 0.8, 0.95, 0.9 }, a = 0.18, rise = 4, top = 40 }, { 0, -120, 120, c = { 0.75, 0.95, 0.75 }, a = 0.1 },
      { 0, -250, 60, y = 0, c = { 0.6, 0.8, 0.6 }, a = 0.3, rise = 5, top = 60, when = { flag = "lq15.hours", is = false } } },
    dust = { rate = 22, x0 = -240, z0 = -330, x1 = 240, z1 = 300, h = 60, c = { 0.95, 1.0, 0.75 }, a = 0.55, wind = 1 },   -- seed fluff and spores in the light
    birds = { { 0, 0, 220, 240, n = 3, speed = 0.18, c = { 60, 80, 50 } } },
    grade = { 0.86, 1.0, 0.86, 0.06, vignette = 0.3 },
  },
  obstacles = {
    -- the BROOK (TYPE PUZZLE GRASS: the old vines grown into a bridge; the loan otherwise)
    { id = "lq15_brook", kind = "type", thing = "vine_bridge", gap = "water", x = -40, y = 0, z = 40, f = 0, w = 62, d = 40, flag = "lq15.brook",
      look = "lq15.brook_look", hint = "lq15.brook_hint", solvedLine = "lq15.brook_solved", doneLook = "lq15.brook_done" },
    -- the ROOT WALL across the way north (opens when the HOUR STONES wake)
    { id = "lq15_roots", kind = "gate", piece = "relic_forest.root_arch_grass", scale = 1.4, x = 0, y = 0, z = -250, f = 0, w = 84, d = 12, when = HOURS, look = "lq15.roots_look" },
    { id = "grove_carving", kind = "sign", x = -24, y = 0, z = -52, f = 0, look = "lq15.carving", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq15_sapla", char = 49, x = -56, y = 0, z = 150, f = 0, trainer = "lq15.sapla", sight = 50, name = "lq15.sapla_name" },
    { id = "lq15_holm", char = 41, x = 0, y = 0, z = -222, f = 0, trainer = "lq15.holm", sight = 30, name = "lq15.holm_name" },
  },
  triggers = {
    { id = "lq15_grove_in", x = 0, y = 0, z = 242, w = 40, d = 14, script = "lq15.grove_in" },
    { id = "lq15_aid", x = 56, y = 0, z = 240, w = 12, d = 10, script = "lq15.first_aid" },
    { id = "lq15_carving_at", x = -24, y = 0, z = -40, w = 14, d = 8, script = "lq15.carving", when = { flag = "lq15.hours", is = false } },
    { id = "lq15_stone_night", x = -44, y = 0, z = -110, w = 10, d = 14, script = "lq15.stone_night", uxHint = { icon = "hand", spent = { any = { { flag = "lq15.hours" }, { flag = "lq15.h_night" } } } } },
    { id = "lq15_stone_dusk", x = -24, y = 0, z = -152, w = 12, d = 10, script = "lq15.stone_dusk", uxHint = { icon = "hand", spent = { any = { { flag = "lq15.hours" }, { flag = "lq15.h_dusk" } } } } },
    { id = "lq15_stone_noon", x = 24, y = 0, z = -152, w = 12, d = 10, script = "lq15.stone_noon", uxHint = { icon = "hand", spent = { any = { { flag = "lq15.hours" }, { flag = "lq15.h_noon" } } } } },
    { id = "lq15_stone_dawn", x = 44, y = 0, z = -110, w = 10, d = 14, script = "lq15.stone_dawn", uxHint = { icon = "hand", spent = { any = { { flag = "lq15.hours" }, { flag = "lq15.h_dawn" } } } } },
    { id = "lq15_roots_at", x = 0, y = 0, z = -234, w = 40, d = 8, script = "lq15.roots", when = { flag = "lq15.hours", is = false } },
  },
  props = {
    { id = "pD_heart_arch", piece = "agate.root_arch", x = 0, y = 0, z = -314, f = 0, scale = 1.1, solid = false }, -- polishD: the root wall's archway over the way into the heart
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 280, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 280, f = 0, solid = false }, -- polishD way-out marker
    -- the HOUR STONES (ruin columns by reference) round the clearing
    { id = "hour_night", piece = "original3.ruin_column", x = -62, y = 0, z = -110, f = 90, scale = 1.1 },
    { id = "hour_dusk", piece = "original3.ruin_column", x = -30, y = 0, z = -170, f = 30, scale = 1.1 },
    { id = "hour_noon", piece = "original3.ruin_column", x = 30, y = 0, z = -170, f = 330, scale = 1.1 },
    { id = "hour_dawn", piece = "original3.ruin_column", x = 62, y = 0, z = -110, f = 270, scale = 1.1 },
    { id = "aid_box", piece = "relic_forest.hollow_log", x = 74, y = 0, z = 246, f = 90, scale = 0.7 },
    -- the giant trees (the walk's landmarks), the root walls and arches
    { id = "gw_t1", piece = "relic_forest.tree_tall_a", x = -200, y = 0, z = 240, f = 0, scale = 1.6 },
    { id = "gw_t2", piece = "relic_forest.tree_pine_b", x = -220, y = 0, z = 100, f = 0, scale = 1.5 },
    { id = "gw_t3", piece = "relic_forest.tree_tall_c", x = -210, y = 0, z = -60, f = 0, scale = 1.6 },
    { id = "gw_t4", piece = "relic_forest.tree_pine_d", x = -200, y = 0, z = -230, f = 0, scale = 1.5 },
    { id = "ge_t1", piece = "relic_forest.tree_tall_b", x = 210, y = 0, z = 230, f = 0, scale = 1.6 },
    { id = "ge_t2", piece = "relic_forest.tree_pine_a", x = 220, y = 0, z = 60, f = 0, scale = 1.5 },
    { id = "ge_t3", piece = "relic_forest.tree_tall_d", x = 200, y = 0, z = -120, f = 0, scale = 1.6 },
    { id = "ge_t4", piece = "relic_forest.tree_pine_c", x = 210, y = 0, z = -270, f = 0, scale = 1.5 },
    { id = "gn_t1", piece = "relic_forest.tree_tall_a", x = -90, y = 0, z = -320, f = 0, scale = 1.7 },
    { id = "gn_t2", piece = "relic_forest.tree_tall_c", x = 90, y = 0, z = -320, f = 0, scale = 1.7 },
    { id = "g_trunk1", piece = "relic_forest.trunk_thick", x = 60, y = 0, z = 150, f = 0, scale = 1.2 },
    { id = "g_trunk2", piece = "relic_forest.trunk_thick", x = -120, y = 0, z = 40, f = 40, scale = 1.1 },
    { id = "g_trunk3", piece = "relic_forest.trunk_tall", x = 100, y = 0, z = -20, f = 0, scale = 1.2 },
    { id = "g_trunk4", piece = "relic_forest.trunk_thick", x = -110, y = 0, z = -180, f = 0, scale = 1.0 },
    { id = "g_arch1", piece = "agate.root_arch", x = -50, y = 0, z = 100, f = 20, scale = 0.8, solid = false },
    { id = "g_spire1", piece = "agate.spire_tree_a", x = 140, y = 0, z = 80, f = 0, scale = 1.1 },
    { id = "g_spire2", piece = "agate.spire_tree_c", x = -150, y = 0, z = -100, f = 0, scale = 1.1 },
    { id = "g_knot", piece = "agate.root_knot", x = 120, y = 0, z = -200, f = 0, scale = 0.9, solid = false },
    { id = "g_rootsnake", piece = "relic_forest.root_snake", x = -90, y = 0, z = 230, f = 0, scale = 0.8, solid = false },
    { id = "g_rootcurl", piece = "relic_forest.root_curl", x = 80, y = 0, z = 40, f = 90, scale = 0.7, solid = false },
    { id = "g_hang1", piece = "agate.root_hanging", x = -30, y = 80, z = -230, f = 0, solid = false },
    { id = "g_hang2", piece = "agate.root_hanging", x = 40, y = 80, z = -240, f = 0, solid = false },
    -- the forest floor: mossy rocks, a fallen log, ferns, bushes, flowers, tall plants
    { id = "g_rock1", piece = "relic_forest.rock_moss_a", x = 120, y = 0, z = 200, f = 0 },
    { id = "g_rock2", piece = "relic_forest.rock_moss_b", x = -150, y = 0, z = 150, f = 0 },
    { id = "g_rock3", piece = "relic_forest.rock_moss_a", x = 130, y = 0, z = -90, f = 0, scale = 0.8 },
    { id = "g_log", piece = "relic_forest.hollow_log", x = -130, y = 0, z = -20, f = 30, scale = 0.9 },
    { id = "g_mound", piece = "relic_forest.mound_moss", x = 150, y = 0, z = 0, f = 0, scale = 0.5, solid = false },
    { id = "g_fern1", piece = "mt_battle.fern_cluster_a", x = -90, y = 0, z = 180, f = 0, solid = false },
    { id = "g_fern2", piece = "mt_battle.fern_cluster_b", x = 30, y = 0, z = 200, f = 0, solid = false },
    { id = "g_fern3", piece = "mt_battle.fern_cluster_a", x = -10, y = 0, z = 70, f = 0, solid = false },
    { id = "g_fern4", piece = "mt_battle.fern_cluster_b", x = 80, y = 0, z = -150, f = 0, solid = false },
    { id = "g_fern5", piece = "mt_battle.fern_cluster_a", x = -80, y = 0, z = -150, f = 0, solid = false },
    { id = "g_fern6", piece = "mt_battle.fern_cluster_b", x = -30, y = 0, z = -280, f = 0, solid = false },
    { id = "g_bush1", piece = "mt_battle.bush_a", x = 100, y = 0, z = 250, f = 0, scale = 0.9, solid = false },
    { id = "g_bush2", piece = "mt_battle.bush_c", x = -110, y = 0, z = 100, f = 0, scale = 0.9, solid = false },
    { id = "g_bush3", piece = "mt_battle.bush_d", x = 90, y = 0, z = -40, f = 0, scale = 0.8, solid = false },
    { id = "g_bush4", piece = "mt_battle.bush_b", x = -90, y = 0, z = -60, f = 0, scale = 0.8, solid = false },
    { id = "g_flow1", piece = "mt_battle.flower_pink", x = -20, y = 0, z = -90, f = 0, solid = false },
    { id = "g_flow2", piece = "mt_battle.flower_orange", x = 20, y = 0, z = -90, f = 0, solid = false },
    { id = "g_flow3", piece = "mt_battle.flower_pink", x = 40, y = 0, z = 170, f = 0, solid = false },
    { id = "g_plants1", piece = "relic_forest.tall_plants", x = -10, y = 0, z = 20, f = 0, solid = false },
    { id = "g_plants2", piece = "relic_forest.tall_plants", x = -70, y = 0, z = 10, f = 0, solid = false },
    { id = "g_plants3", piece = "relic_forest.tall_plants", x = 60, y = 0, z = -220, f = 0, solid = false },
    { id = "g_leaf", piece = "mt_battle.leaf_plant", x = 10, y = 0, z = -200, f = 0, solid = false },
    { id = "g_sprout", piece = "mt_battle.sprout", x = -40, y = 0, z = -200, f = 0, solid = false },
    { id = "g_thorn", piece = "relic_forest.thorn_plant", x = 120, y = 0, z = 110, f = 0, solid = false },
    -- FENN's trackers' snares and kit
    { id = "g_snare1", piece = "cipher_lab.floor_clamp", x = -20, y = 0, z = 130, f = 0, scale = 0.6, solid = false },
    { id = "g_snare2", piece = "cipher_lab.floor_clamp", x = 40, y = 0, z = -40, f = 90, scale = 0.6, solid = false },
    { id = "g_crate", piece = "cipher_lab.metal_crate", x = -90, y = 0, z = 140, f = 20, scale = 0.6 },
    { id = "g_lamp", piece = "lights.barrel_lantern", x = 20, y = 0, z = -210, f = 0, solid = false },
    -- legends15 (density): the forest floor clustered along the root walls (lua15/forest15.lua; soft plants walk-through, rocks / stumps / trunks solid)
    { id = "f15_1", piece = "mt_battle.leaf_plant", x = -144, y = 0, z = 46, f = 255, scale = 1.01, solid = false }, -- legends15 forest
    { id = "f15_2", piece = "relic_forest.tree_pine_a", x = -137, y = 0, z = 56, f = 194, scale = 1.13 }, -- legends15 forest
    { id = "f15_3", piece = "agate.spire_tree_b", x = -106, y = 0, z = -16, f = 97, scale = 1.20 }, -- legends15 forest
    { id = "f15_4", piece = "mt_battle.bush_d", x = -100, y = 0, z = 0, f = 42, scale = 1.17, solid = false }, -- legends15 forest
    { id = "f15_5", piece = "mt_battle.bush_b", x = -90, y = 0, z = -25, f = 161, scale = 0.79, solid = false }, -- legends15 forest
    { id = "f15_6", piece = "mt_battle.fern_cluster_b", x = -85, y = 0, z = 115, f = 199, scale = 0.86, solid = false }, -- legends15 forest
    { id = "f15_7", piece = "relic_forest.tree_pine_a", x = -77, y = 0, z = -169, f = 1, scale = 0.93 }, -- legends15 forest
    { id = "f15_8", piece = "mt_battle.fern_b", x = -76, y = 0, z = -123, f = 28, scale = 0.97, solid = false }, -- legends15 forest
    { id = "f15_9", piece = "mt_battle.sprout", x = -71, y = 0, z = -10, f = 211, scale = 0.97, solid = false }, -- legends15 forest
    { id = "f15_10", piece = "mt_battle.bush_a", x = -80, y = 0, z = 83, f = 213, scale = 1.18, solid = false }, -- legends15 forest
    { id = "f15_11", piece = "mt_battle.fern_cluster_b", x = -79, y = 0, z = 99, f = 295, scale = 0.70, solid = false }, -- legends15 forest
    { id = "f15_12", piece = "mt_battle.flower_pink", x = -76, y = 0, z = 173, f = 93, scale = 1.08, solid = false }, -- legends15 forest
    { id = "f15_13", piece = "relic_forest.rock_moss_a", x = -60, y = 0, z = -181, f = 77, scale = 0.72 }, -- legends15 forest
    { id = "f15_15", piece = "mt_battle.bush_d", x = -57, y = 0, z = -27, f = 24, scale = 1.14, solid = false }, -- legends15 forest
    { id = "f15_17", piece = "mt_battle.leaf_plant", x = -64, y = 0, z = 200, f = 79, scale = 0.72, solid = false }, -- legends15 forest
    { id = "f15_18", piece = "mt_battle.fern_b", x = -57, y = 0, z = 241, f = 4, scale = 1.05, solid = false }, -- legends15 forest
    { id = "f15_19", piece = "mt_battle.bush_a", x = -48, y = 0, z = 221, f = 319, scale = 0.92, solid = false }, -- legends15 forest
    { id = "f15_20", piece = "mt_battle.fern_a", x = -46, y = 0, z = 238, f = 188, scale = 0.88, solid = false }, -- legends15 forest
    { id = "f15_21", piece = "mt_battle.bush_c", x = -51, y = 0, z = 252, f = 304, scale = 0.75, solid = false }, -- legends15 forest
    { id = "f15_22", piece = "mt_battle.bush_c", x = -46, y = 0, z = 272, f = 55, scale = 1.15, solid = false }, -- legends15 forest
    { id = "f15_23", piece = "mt_battle.fern_cluster_a", x = -29, y = 0, z = 90, f = 173, scale = 0.86, solid = false }, -- legends15 forest
    { id = "f15_24", piece = "mt_battle.bush_a", x = -39, y = 0, z = 115, f = 298, scale = 0.72, solid = false }, -- legends15 forest
    { id = "f15_26", piece = "relic_forest.rock_moss_a", x = -25, y = 0, z = -203, f = 37, scale = 0.75 }, -- legends15 forest
    { id = "f15_27", piece = "mt_battle.leaf_plant", x = -19, y = 0, z = 5, f = 286, scale = 1.11, solid = false }, -- legends15 forest
    { id = "f15_28", piece = "mt_battle.sprout", x = -16, y = 0, z = 181, f = 169, scale = 0.95, solid = false }, -- legends15 forest
    { id = "f15_29", piece = "mt_battle.fern_b", x = 10, y = 0, z = -40, f = 163, scale = 1.02, solid = false }, -- legends15 forest
    { id = "f15_30", piece = "mt_battle.leaf_plant", x = 24, y = 0, z = -45, f = 67, scale = 1.04, solid = false }, -- legends15 forest
    { id = "f15_31", piece = "mt_battle.fern_a", x = 41, y = 0, z = -196, f = 357, scale = 1.01, solid = false }, -- legends15 forest
    { id = "f15_32", piece = "mt_battle.bush_b", x = 34, y = 0, z = -63, f = 211, scale = 1.19, solid = false }, -- legends15 forest
    { id = "f15_33", piece = "mt_battle.bush_e", x = 41, y = 0, z = -55, f = 190, scale = 0.79, solid = false }, -- legends15 forest
    { id = "f15_34", piece = "mt_battle.leaf_plant", x = 54, y = 0, z = 171, f = 16, scale = 0.71, solid = false }, -- legends15 forest
    { id = "f15_35", piece = "mt_battle.flower_pink", x = 54, y = 0, z = 181, f = 265, scale = 1.10, solid = false }, -- legends15 forest
    { id = "f15_36", piece = "mt_battle.bush_b", x = 59, y = 0, z = -180, f = 321, scale = 1.12, solid = false }, -- legends15 forest
    { id = "f15_37", piece = "mt_battle.fern_a", x = 62, y = 0, z = -171, f = 105, scale = 1.02, solid = false }, -- legends15 forest
    { id = "f15_38", piece = "mt_battle.sprout", x = 62, y = 0, z = -157, f = 322, scale = 1.16, solid = false }, -- legends15 forest
    { id = "f15_39", piece = "mt_battle.bush_d", x = 68, y = 0, z = -126, f = 339, scale = 1.09, solid = false }, -- legends15 forest
    { id = "f15_40", piece = "agate.spire_tree_b", x = 83, y = 0, z = -58, f = 36, scale = 0.96 }, -- legends15 forest
    { id = "f15_41", piece = "mt_battle.fern_a", x = 78, y = 0, z = -21, f = 306, scale = 0.70, solid = false }, -- legends15 forest
    { id = "f15_42", piece = "mt_battle.fern_b", x = 78, y = 0, z = -1, f = 236, scale = 0.97, solid = false }, -- legends15 forest
    { id = "f15_43", piece = "mt_battle.bush_e", x = 75, y = 0, z = 131, f = 71, scale = 1.08, solid = false }, -- legends15 forest
    { id = "f15_44", piece = "mt_battle.bush_e", x = 97, y = 0, z = 61, f = 290, scale = 0.94, solid = false }, -- legends15 forest
    { id = "f15_45", piece = "mt_battle.leaf_plant", x = 95, y = 0, z = 202, f = 296, scale = 0.92, solid = false }, -- legends15 forest
    { id = "f15_46", piece = "mt_battle.bush_b", x = 102, y = 0, z = 46, f = 294, scale = 1.03, solid = false }, -- legends15 forest
    { id = "f15_47", piece = "mt_battle.fern_b", x = 129, y = 0, z = -10, f = 11, scale = 0.71, solid = false }, -- legends15 forest
    { id = "f15_48", piece = "mt_battle.bush_e", x = 134, y = 0, z = 32, f = 204, scale = 0.97, solid = false }, -- legends15 forest
    { id = "f15_49", piece = "relic_forest.rock_moss_a", x = 130, y = 0, z = 186, f = 74, scale = 0.85 }, -- legends15 forest
    { id = "f15_50", piece = "relic_forest.tall_plants", x = 143, y = 0, z = 18, f = 299, scale = 0.86, solid = false }, -- legends15 forest
    { id = "f15_51", piece = "mt_battle.bush_e", x = 143, y = 0, z = 124, f = 84, scale = 0.91, solid = false }, -- legends15 forest
    { id = "f15_52", piece = "mt_battle.sprout", x = 150, y = 0, z = 187, f = 139, scale = 1.16, solid = false }, -- legends15 forest
    { id = "f15_53", piece = "agate.spire_tree_b", x = 163, y = 0, z = 138, f = 164, scale = 1.17 }, -- legends15 forest
    -- legends16 (density, the coordinator's critique: a lawn, not a forest): LEAFY PINES IN THE WALK on a jittered grid off the trail
    -- (collision gaps between them), undergrowth / ferns over the floor, logs / roots / mossy rocks (lua16/forest16.lua)
    { id = "m16_1", piece = "relic_forest.tree_pine_d", x = -147, y = 0, z = 12, f = 211, scale = 0.94 }, -- legends16 forest (walk)
    { id = "m16_3", piece = "relic_forest.tree_tall_d", x = -138, y = 0, z = 85, f = 172, scale = 1.04 }, -- legends16 forest (walk)
    { id = "m16_5", piece = "relic_forest.tall_plants", x = -124, y = 0, z = 75, f = 138, scale = 0.81, solid = false }, -- legends16 forest (walk)
    { id = "m16_6", piece = "mt_battle.bush_c", x = -129, y = 0, z = 74, f = 349, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_7", piece = "relic_forest.tree_pine_b", x = -144, y = 0, z = 130, f = 211, scale = 1.14 }, -- legends16 forest (walk)
    { id = "m16_9", piece = "mt_battle.bush_e", x = -150, y = 0, z = 117, f = 108, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_10", piece = "mt_battle.fern_a", x = -139, y = 0, z = 113, f = 211, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_11", piece = "relic_forest.tree_tall_d", x = -138, y = 0, z = 200, f = 344, scale = 0.80 }, -- legends16 forest (walk)
    { id = "m16_13", piece = "mt_battle.bush_e", x = -143, y = 0, z = 190, f = 266, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_14", piece = "mt_battle.fern_a", x = -139, y = 0, z = 211, f = 194, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_15", piece = "mt_battle.bush_e", x = -123, y = 0, z = 194, f = 330, scale = 0.82, solid = false }, -- legends16 forest (walk)
    { id = "m16_16", piece = "relic_forest.tree_tall_a", x = -140, y = 0, z = 232, f = 282, scale = 1.14 }, -- legends16 forest (walk)
    { id = "m16_18", piece = "mt_battle.bush_a", x = -129, y = 0, z = 245, f = 207, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_19", piece = "mt_battle.bush_c", x = -140, y = 0, z = 221, f = 303, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_20", piece = "relic_forest.tree_pine_c", x = -107, y = 0, z = 90, f = 39, scale = 1.00 }, -- legends16 forest (walk)
    { id = "m16_22", piece = "mt_battle.fern_a", x = -102, y = 0, z = 78, f = 66, scale = 0.81, solid = false }, -- legends16 forest (walk)
    { id = "m16_23", piece = "mt_battle.fern_cluster_b", x = -106, y = 0, z = 104, f = 46, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_24", piece = "mt_battle.bush_c", x = -97, y = 0, z = 94, f = 243, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_25", piece = "relic_forest.tree_pine_a", x = -111, y = 0, z = 121, f = 248, scale = 1.06 }, -- legends16 forest (walk)
    { id = "m16_27", piece = "mt_battle.fern_a", x = -100, y = 0, z = 131, f = 76, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_28", piece = "mt_battle.fern_cluster_b", x = -108, y = 0, z = 107, f = 100, scale = 1.14, solid = false }, -- legends16 forest (walk)
    { id = "m16_29", piece = "mt_battle.bush_c", x = -101, y = 0, z = 105, f = 222, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_30", piece = "relic_forest.tree_tall_d", x = -117, y = 0, z = 238, f = 129, scale = 0.91 }, -- legends16 forest (walk)
    { id = "m16_33", piece = "mt_battle.fern_a", x = -105, y = 0, z = 231, f = 339, scale = 1.03, solid = false }, -- legends16 forest (walk)
    { id = "m16_34", piece = "mt_battle.bush_c", x = -121, y = 0, z = 251, f = 243, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_35", piece = "mt_battle.fern_a", x = -125, y = 0, z = 245, f = 133, scale = 1.13, solid = false }, -- legends16 forest (walk)
    { id = "m16_36", piece = "relic_forest.tree_pine_d", x = -115, y = 0, z = 266, f = 343, scale = 0.97 }, -- legends16 forest (walk)
    { id = "m16_39", piece = "mt_battle.leaf_plant", x = -121, y = 0, z = 256, f = 2, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_40", piece = "relic_forest.tree_tall_d", x = -86, y = 0, z = -27, f = 74, scale = 1.12 }, -- legends16 forest (walk)
    { id = "m16_42", piece = "mt_battle.leaf_plant", x = -100, y = 0, z = -17, f = 29, scale = 0.77, solid = false }, -- legends16 forest (walk)
    { id = "m16_43", piece = "relic_forest.tree_tall_c", x = -81, y = 0, z = 52, f = 236, scale = 0.83 }, -- legends16 forest (walk)
    { id = "m16_45", piece = "mt_battle.fern_cluster_a", x = -73, y = 0, z = 36, f = 168, scale = 0.77, solid = false }, -- legends16 forest (walk)
    { id = "m16_46", piece = "mt_battle.bush_e", x = -66, y = 0, z = 46, f = 75, scale = 0.85, solid = false }, -- legends16 forest (walk)
    { id = "m16_47", piece = "mt_battle.fern_a", x = -90, y = 0, z = 44, f = 40, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_49", piece = "relic_forest.tall_plants", x = -79, y = 0, z = 98, f = 177, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_52", piece = "mt_battle.fern_cluster_b", x = -63, y = 0, z = 188, f = 175, scale = 1.15, solid = false }, -- legends16 forest (walk)
    { id = "m16_56", piece = "mt_battle.leaf_plant", x = -86, y = 0, z = 250, f = 284, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_57", piece = "mt_battle.fern_a", x = -79, y = 0, z = 250, f = 20, scale = 0.72, solid = false }, -- legends16 forest (walk)
    { id = "m16_58", piece = "mt_battle.fern_cluster_a", x = -90, y = 0, z = 233, f = 331, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_62", piece = "mt_battle.bush_a", x = -90, y = 0, z = 255, f = 55, scale = 0.91, solid = false }, -- legends16 forest (walk)
    { id = "m16_63", piece = "mt_battle.fern_cluster_b", x = -92, y = 0, z = 278, f = 189, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_64", piece = "mt_battle.bush_a", x = -72, y = 0, z = 255, f = 264, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_65", piece = "relic_forest.tree_tall_c", x = -42, y = 0, z = -308, f = 33, scale = 0.81 }, -- legends16 forest (walk)
    { id = "m16_68", piece = "mt_battle.bush_a", x = -36, y = 0, z = -291, f = 320, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_71", piece = "mt_battle.leaf_plant", x = -14, y = 0, z = -272, f = 203, scale = 1.13, solid = false }, -- legends16 forest (walk)
    { id = "m16_72", piece = "mt_battle.bush_e", x = -19, y = 0, z = -279, f = 39, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_73", piece = "mt_battle.bush_c", x = -23, y = 0, z = -272, f = 226, scale = 0.89, solid = false }, -- legends16 forest (walk)
    { id = "m16_74", piece = "relic_forest.tree_pine_a", x = -33, y = 0, z = -233, f = 165, scale = 1.18 }, -- legends16 forest (walk)
    { id = "m16_75", piece = "mt_battle.fern_cluster_b", x = -30, y = 0, z = -244, f = 153, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_76", piece = "relic_forest.tree_pine_a", x = -48, y = 0, z = -202, f = 105, scale = 1.16 }, -- legends16 forest (walk)
    { id = "m16_79", piece = "mt_battle.fern_cluster_b", x = -48, y = 0, z = -218, f = 210, scale = 0.72, solid = false }, -- legends16 forest (walk)
    { id = "m16_82", piece = "mt_battle.leaf_plant", x = -29, y = 0, z = 92, f = 346, scale = 0.96, solid = false }, -- legends16 forest (walk)
    { id = "m16_85", piece = "mt_battle.bush_a", x = -52, y = 0, z = 219, f = 77, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_86", piece = "mt_battle.fern_a", x = -62, y = 0, z = 238, f = 265, scale = 0.75, solid = false }, -- legends16 forest (walk)
    { id = "m16_87", piece = "mt_battle.bush_e", x = -44, y = 0, z = 242, f = 213, scale = 1.12, solid = false }, -- legends16 forest (walk)
    { id = "m16_90", piece = "mt_battle.fern_a", x = -61, y = 0, z = 270, f = 138, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_91", piece = "mt_battle.bush_a", x = -39, y = 0, z = 271, f = 172, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_94", piece = "mt_battle.fern_a", x = -13, y = 0, z = 11, f = 133, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_95", piece = "mt_battle.fern_cluster_a", x = -11, y = 0, z = 20, f = 156, scale = 1.15, solid = false }, -- legends16 forest (walk)
    { id = "m16_96", piece = "relic_forest.tall_plants", x = 0, y = 0, z = 25, f = 353, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_102", piece = "mt_battle.bush_a", x = -4, y = 0, z = 82, f = 13, scale = 1.11, solid = false }, -- legends16 forest (walk)
    { id = "m16_103", piece = "mt_battle.bush_a", x = -21, y = 0, z = 87, f = 151, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_106", piece = "mt_battle.fern_a", x = 4, y = 0, z = 160, f = 155, scale = 0.91, solid = false }, -- legends16 forest (walk)
    { id = "m16_107", piece = "relic_forest.tall_plants", x = 3, y = 0, z = 141, f = 55, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_108", piece = "mt_battle.fern_cluster_a", x = 5, y = 0, z = 139, f = 271, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_109", piece = "relic_forest.tree_tall_a", x = -4, y = 0, z = 197, f = 221, scale = 0.81 }, -- legends16 forest (walk)
    { id = "m16_112", piece = "mt_battle.fern_cluster_b", x = -2, y = 0, z = 179, f = 190, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_113", piece = "mt_battle.bush_c", x = -14, y = 0, z = 186, f = 123, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_114", piece = "relic_forest.tree_pine_c", x = 34, y = 0, z = -304, f = 60, scale = 1.03 }, -- legends16 forest (walk)
    { id = "m16_116", piece = "mt_battle.bush_a", x = 27, y = 0, z = -292, f = 356, scale = 0.96, solid = false }, -- legends16 forest (walk)
    { id = "m16_119", piece = "mt_battle.fern_cluster_b", x = 23, y = 0, z = -289, f = 119, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_120", piece = "mt_battle.bush_c", x = 20, y = 0, z = -283, f = 131, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_122", piece = "mt_battle.leaf_plant", x = 35, y = 0, z = -245, f = 99, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_123", piece = "mt_battle.fern_cluster_b", x = 38, y = 0, z = -222, f = 146, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_126", piece = "mt_battle.leaf_plant", x = 16, y = 0, z = -54, f = 276, scale = 1.13, solid = false }, -- legends16 forest (walk)
    { id = "m16_129", piece = "mt_battle.fern_a", x = 31, y = 0, z = -17, f = 6, scale = 1.12, solid = false }, -- legends16 forest (walk)
    { id = "m16_130", piece = "mt_battle.bush_e", x = 28, y = 0, z = -39, f = 129, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_131", piece = "relic_forest.tree_tall_c", x = 38, y = 0, z = 130, f = 290, scale = 1.05 }, -- legends16 forest (walk)
    { id = "m16_134", piece = "relic_forest.tall_plants", x = 50, y = 0, z = 136, f = 185, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_135", piece = "relic_forest.tree_tall_c", x = 32, y = 0, z = 153, f = 140, scale = 1.02 }, -- legends16 forest (walk)
    { id = "m16_138", piece = "mt_battle.fern_cluster_a", x = 34, y = 0, z = 168, f = 107, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_139", piece = "mt_battle.bush_a", x = 38, y = 0, z = 142, f = 205, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_140", piece = "relic_forest.tree_pine_b", x = 39, y = 0, z = 191, f = 157, scale = 0.93 }, -- legends16 forest (walk)
    { id = "m16_143", piece = "mt_battle.leaf_plant", x = 27, y = 0, z = 200, f = 28, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_144", piece = "mt_battle.fern_a", x = 56, y = 0, z = 192, f = 175, scale = 1.19, solid = false }, -- legends16 forest (walk)
    { id = "m16_146", piece = "mt_battle.fern_a", x = 13, y = 0, z = 232, f = 272, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_150", piece = "mt_battle.bush_c", x = 41, y = 0, z = 248, f = 225, scale = 0.75, solid = false }, -- legends16 forest (walk)
    { id = "m16_151", piece = "relic_forest.tree_pine_b", x = 60, y = 0, z = -304, f = 167, scale = 1.19 }, -- legends16 forest (walk)
    { id = "m16_154", piece = "mt_battle.bush_e", x = 49, y = 0, z = -312, f = 142, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_155", piece = "relic_forest.tree_tall_c", x = 75, y = 0, z = -166, f = 64, scale = 1.09 }, -- legends16 forest (walk)
    { id = "m16_158", piece = "mt_battle.bush_e", x = 79, y = 0, z = -179, f = 143, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_159", piece = "relic_forest.tall_plants", x = 70, y = 0, z = -176, f = 261, scale = 0.85, solid = false }, -- legends16 forest (walk)
    { id = "m16_160", piece = "mt_battle.fern_cluster_b", x = 82, y = 0, z = -173, f = 162, scale = 0.89, solid = false }, -- legends16 forest (walk)
    { id = "m16_164", piece = "mt_battle.fern_cluster_a", x = 54, y = 0, z = -149, f = 200, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_165", piece = "relic_forest.tree_pine_c", x = 70, y = 0, z = 191, f = 233, scale = 0.87 }, -- legends16 forest (walk)
    { id = "m16_166", piece = "mt_battle.fern_cluster_a", x = 79, y = 0, z = 177, f = 55, scale = 0.74, solid = false }, -- legends16 forest (walk)
    { id = "m16_168", piece = "relic_forest.tree_tall_c", x = 98, y = 0, z = 96, f = 8, scale = 0.77 }, -- legends16 forest (walk)
    { id = "m16_171", piece = "mt_battle.fern_a", x = 90, y = 0, z = 103, f = 354, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_172", piece = "mt_battle.bush_e", x = 101, y = 0, z = 113, f = 336, scale = 1.17, solid = false }, -- legends16 forest (walk)
    { id = "m16_173", piece = "relic_forest.tall_plants", x = 86, y = 0, z = 99, f = 52, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_174", piece = "relic_forest.tree_tall_c", x = 110, y = 0, z = 124, f = 149, scale = 0.92 }, -- legends16 forest (walk)
    { id = "m16_176", piece = "mt_battle.fern_a", x = 99, y = 0, z = 136, f = 117, scale = 1.12, solid = false }, -- legends16 forest (walk)
    { id = "m16_177", piece = "mt_battle.bush_c", x = 97, y = 0, z = 121, f = 188, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_178", piece = "relic_forest.tree_pine_b", x = 113, y = 0, z = 162, f = 270, scale = 1.05 }, -- legends16 forest (walk)
    { id = "m16_181", piece = "mt_battle.fern_cluster_a", x = 123, y = 0, z = 156, f = 121, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_182", piece = "mt_battle.bush_a", x = 115, y = 0, z = 174, f = 298, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_183", piece = "mt_battle.bush_c", x = 111, y = 0, z = 177, f = 339, scale = 1.17, solid = false }, -- legends16 forest (walk)
    { id = "m16_184", piece = "relic_forest.tree_tall_c", x = 98, y = 0, z = 193, f = 125, scale = 1.10 }, -- legends16 forest (walk)
    { id = "m16_187", piece = "relic_forest.tall_plants", x = 86, y = 0, z = 181, f = 153, scale = 1.11, solid = false }, -- legends16 forest (walk)
    { id = "m16_188", piece = "mt_battle.leaf_plant", x = 108, y = 0, z = 190, f = 155, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_189", piece = "relic_forest.tree_pine_a", x = 134, y = 0, z = 114, f = 209, scale = 0.93 }, -- legends16 forest (walk)
    { id = "m16_191", piece = "mt_battle.bush_c", x = 129, y = 0, z = 104, f = 39, scale = 1.13, solid = false }, -- legends16 forest (walk)
    { id = "m16_192", piece = "original3.fallen_log", x = -125, y = 0, z = 175, f = 60, scale = 0.90 }, -- legends16 forest (walk)
    { id = "m16_193", piece = "relic_forest.root_snake", x = -82, y = 0, z = -83, f = 48, scale = 0.62, solid = false }, -- legends16 forest (walk)
    { id = "m16_194", piece = "relic_forest.root_snake", x = 55, y = 0, z = -281, f = 257, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_195", piece = "mt_battle.leaf_plant", x = -156, y = 0, z = 187, f = 161, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_196", piece = "mt_battle.bush_a", x = -133, y = 0, z = 110, f = 286, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_197", piece = "mt_battle.bush_a", x = -135, y = 0, z = 250, f = 227, scale = 0.68, solid = false }, -- legends16 forest (walk)
    { id = "m16_198", piece = "relic_forest.tall_plants", x = -121, y = 0, z = 208, f = 136, scale = 0.75, solid = false }, -- legends16 forest (walk)
    { id = "m16_199", piece = "mt_battle.fern_a", x = -106, y = 0, z = 230, f = 300, scale = 0.62, solid = false }, -- legends16 forest (walk)
    { id = "m16_200", piece = "mt_battle.bush_e", x = -93, y = 0, z = -13, f = 57, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_201", piece = "mt_battle.fern_cluster_a", x = -92, y = 0, z = 216, f = 80, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_202", piece = "mt_battle.bush_e", x = -90, y = 0, z = 235, f = 260, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_203", piece = "relic_forest.tall_plants", x = -74, y = 0, z = -137, f = 108, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_204", piece = "mt_battle.bush_c", x = -75, y = 0, z = -97, f = 166, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_205", piece = "mt_battle.fern_cluster_a", x = -71, y = 0, z = -13, f = 271, scale = 0.64, solid = false }, -- legends16 forest (walk)
    { id = "m16_206", piece = "relic_forest.tall_plants", x = -72, y = 0, z = 124, f = 187, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_207", piece = "mt_battle.fern_cluster_a", x = -72, y = 0, z = 177, f = 74, scale = 0.71, solid = false }, -- legends16 forest (walk)
    { id = "m16_208", piece = "mt_battle.fern_a", x = -72, y = 0, z = 256, f = 97, scale = 0.81, solid = false }, -- legends16 forest (walk)
    { id = "m16_209", piece = "mt_battle.fern_cluster_a", x = -54, y = 0, z = -295, f = 358, scale = 0.64, solid = false }, -- legends16 forest (walk)
    { id = "m16_210", piece = "relic_forest.tall_plants", x = -49, y = 0, z = -246, f = 44, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_211", piece = "mt_battle.fern_a", x = -48, y = 0, z = -222, f = 70, scale = 0.60, solid = false }, -- legends16 forest (walk)
    { id = "m16_212", piece = "mt_battle.fern_cluster_b", x = -52, y = 0, z = -123, f = 195, scale = 0.60, solid = false }, -- legends16 forest (walk)
    { id = "m16_213", piece = "mt_battle.fern_cluster_b", x = -45, y = 0, z = -27, f = 298, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_214", piece = "mt_battle.fern_a", x = -43, y = 0, z = 129, f = 178, scale = 1.02, solid = false }, -- legends16 forest (walk)
    { id = "m16_215", piece = "mt_battle.leaf_plant", x = -29, y = 0, z = -310, f = 39, scale = 0.69, solid = false }, -- legends16 forest (walk)
    { id = "m16_216", piece = "mt_battle.bush_e", x = -23, y = 0, z = -296, f = 167, scale = 0.63, solid = false }, -- legends16 forest (walk)
    { id = "m16_217", piece = "mt_battle.fern_cluster_b", x = -18, y = 0, z = 23, f = 59, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_218", piece = "mt_battle.fern_a", x = -25, y = 0, z = 110, f = 323, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_219", piece = "mt_battle.bush_e", x = -28, y = 0, z = 147, f = 252, scale = 0.74, solid = false }, -- legends16 forest (walk)
    { id = "m16_220", piece = "mt_battle.bush_a", x = -30, y = 0, z = 189, f = 168, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_221", piece = "relic_forest.tall_plants", x = -28, y = 0, z = 260, f = 31, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_222", piece = "mt_battle.bush_c", x = -10, y = 0, z = -207, f = 255, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_223", piece = "relic_forest.tall_plants", x = 2, y = 0, z = -67, f = 169, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_224", piece = "relic_forest.tall_plants", x = 0, y = 0, z = -58, f = 236, scale = 0.95, solid = false }, -- legends16 forest (walk)
    { id = "m16_225", piece = "mt_battle.bush_e", x = 2, y = 0, z = -27, f = 310, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_226", piece = "mt_battle.fern_a", x = -4, y = 0, z = -2, f = 219, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_227", piece = "mt_battle.leaf_plant", x = -5, y = 0, z = 167, f = 66, scale = 0.68, solid = false }, -- legends16 forest (walk)
    { id = "m16_228", piece = "mt_battle.leaf_plant", x = -11, y = 0, z = 185, f = 260, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_229", piece = "mt_battle.bush_c", x = 12, y = 0, z = -317, f = 78, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_230", piece = "mt_battle.leaf_plant", x = 13, y = 0, z = -184, f = 104, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_231", piece = "mt_battle.bush_e", x = 11, y = 0, z = -156, f = 288, scale = 0.69, solid = false }, -- legends16 forest (walk)
    { id = "m16_232", piece = "mt_battle.bush_a", x = 10, y = 0, z = -140, f = 241, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_233", piece = "mt_battle.fern_cluster_a", x = 11, y = 0, z = -113, f = 174, scale = 0.63, solid = false }, -- legends16 forest (walk)
    { id = "m16_234", piece = "relic_forest.tall_plants", x = 25, y = 0, z = 124, f = 98, scale = 0.67, solid = false }, -- legends16 forest (walk)
    { id = "m16_235", piece = "mt_battle.fern_cluster_a", x = 18, y = 0, z = 184, f = 104, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_236", piece = "mt_battle.fern_a", x = 13, y = 0, z = 222, f = 21, scale = 0.89, solid = false }, -- legends16 forest (walk)
    { id = "m16_237", piece = "mt_battle.fern_cluster_a", x = 45, y = 0, z = -289, f = 248, scale = 0.96, solid = false }, -- legends16 forest (walk)
    { id = "m16_238", piece = "mt_battle.bush_c", x = 48, y = 0, z = -252, f = 268, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_239", piece = "relic_forest.tall_plants", x = 38, y = 0, z = -181, f = 268, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_240", piece = "mt_battle.bush_e", x = 40, y = 0, z = -95, f = 348, scale = 0.89, solid = false }, -- legends16 forest (walk)
    { id = "m16_241", piece = "mt_battle.leaf_plant", x = 44, y = 0, z = -54, f = 333, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_242", piece = "mt_battle.bush_a", x = 59, y = 0, z = -211, f = 140, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_243", piece = "mt_battle.bush_c", x = 57, y = 0, z = -156, f = 120, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_244", piece = "mt_battle.fern_a", x = 55, y = 0, z = 187, f = 184, scale = 0.68, solid = false }, -- legends16 forest (walk)
    { id = "m16_245", piece = "mt_battle.bush_e", x = 55, y = 0, z = 210, f = 325, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_246", piece = "relic_forest.tall_plants", x = 79, y = 0, z = -184, f = 260, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_247", piece = "mt_battle.fern_cluster_a", x = 87, y = 0, z = -162, f = 8, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_248", piece = "mt_battle.leaf_plant", x = 85, y = 0, z = -131, f = 244, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_249", piece = "mt_battle.fern_a", x = 80, y = 0, z = -122, f = 283, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_250", piece = "mt_battle.leaf_plant", x = 81, y = 0, z = 176, f = 41, scale = 0.81, solid = false }, -- legends16 forest (walk)
    { id = "m16_251", piece = "mt_battle.fern_cluster_a", x = 112, y = 0, z = 101, f = 253, scale = 0.86, solid = false }, -- legends16 forest (walk)
    { id = "m16_252", piece = "mt_battle.bush_e", x = 105, y = 0, z = 172, f = 115, scale = 1.02, solid = false }, -- legends16 forest (walk)
    -- legends16: more pines where they cannot stand between the play camera (south of Wes) and the walk (lua16/addtrees.lua)
    { id = "t16_1", piece = "relic_forest.tree_pine_c", x = -114, y = 0, z = 150, f = 202, scale = 1.14 }, -- legends16 forest (camera-clear)
    { id = "t16_2", piece = "relic_forest.tree_pine_d", x = -38, y = 0, z = -265, f = 272, scale = 0.94 }, -- legends16 forest (camera-clear)
    { id = "t16_3", piece = "relic_forest.tree_pine_a", x = 15, y = 0, z = 104, f = 338, scale = 1.06 }, -- legends16 forest (camera-clear)
    { id = "t16_4", piece = "relic_forest.tree_pine_b", x = 3, y = 0, z = 142, f = 251, scale = 0.90 }, -- legends16 forest (camera-clear)
    { id = "t16_5", piece = "relic_forest.tree_pine_c", x = 39, y = 0, z = -266, f = 167, scale = 1.12 }, -- legends16 forest (camera-clear)
    { id = "t16_6", piece = "relic_forest.tree_pine_a", x = 37, y = 0, z = -238, f = 100, scale = 1.05 }, -- legends16 forest (camera-clear)
    { id = "t16_7", piece = "relic_forest.tree_tall_b", x = 49, y = 0, z = -198, f = 288, scale = 1.02 }, -- legends16 forest (camera-clear)
    { id = "t16_8", piece = "relic_forest.tree_tall_c", x = 81, y = 0, z = 138, f = 275, scale = 0.97 }, -- legends16 forest (camera-clear)
    -- legends17: the leaf cover back - canopies, boughs, the dropped pines, an edge ring (legends/CanopyFade thins any in the camera's way)
    { id = "m16_2", piece = "relic_forest.canopy_b", x = -142, y = 86, z = 9, f = 40, scale = 1.14, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_4", piece = "relic_forest.bough_a", x = -145, y = 43, z = 81, f = 248, scale = 1.04, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_8", piece = "relic_forest.canopy_a", x = -144, y = 82, z = 127, f = 117, scale = 1.30, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_12", piece = "relic_forest.canopy_b", x = -135, y = 94, z = 195, f = 252, scale = 1.45, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_17", piece = "relic_forest.canopy_b", x = -132, y = 70, z = 228, f = 339, scale = 1.49, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_21", piece = "relic_forest.canopy_b", x = -114, y = 94, z = 85, f = 145, scale = 1.49, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_26", piece = "relic_forest.canopy_a", x = -115, y = 93, z = 131, f = 272, scale = 1.20, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_31", piece = "relic_forest.canopy_b", x = -116, y = 102, z = 230, f = 194, scale = 1.24, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_32", piece = "relic_forest.bough_a", x = -113, y = 36, z = 233, f = 141, scale = 0.91, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_37", piece = "relic_forest.canopy_b", x = -107, y = 109, z = 273, f = 77, scale = 1.06, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_38", piece = "relic_forest.bough_a", x = -116, y = 41, z = 270, f = 27, scale = 0.88, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_41", piece = "relic_forest.canopy_b", x = -77, y = 77, z = -24, f = 204, scale = 1.40, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_44", piece = "relic_forest.canopy_b", x = -87, y = 94, z = 47, f = 5, scale = 1.25, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_48", piece = "relic_forest.tree_tall_c", x = -83, y = 0, z = 83, f = 127, scale = 0.93 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_50", piece = "relic_forest.tree_tall_a", x = -74, y = 0, z = 201, f = 133, scale = 1.10 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_51", piece = "relic_forest.canopy_b", x = -70, y = 98, z = 191, f = 201, scale = 1.47, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_53", piece = "relic_forest.tree_pine_d", x = -76, y = 0, z = 238, f = 188, scale = 0.95 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_54", piece = "relic_forest.canopy_a", x = -82, y = 83, z = 229, f = 186, scale = 1.22, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_55", piece = "relic_forest.bough_a", x = -73, y = 42, z = 243, f = 307, scale = 0.92, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_59", piece = "relic_forest.tree_tall_b", x = -86, y = 0, z = 267, f = 248, scale = 0.89 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_60", piece = "relic_forest.canopy_b", x = -92, y = 102, z = 260, f = 278, scale = 1.29, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_61", piece = "relic_forest.bough_a", x = -83, y = 38, z = 264, f = 185, scale = 0.95, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_66", piece = "relic_forest.canopy_b", x = -33, y = 97, z = -314, f = 324, scale = 1.07, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_67", piece = "relic_forest.bough_a", x = -50, y = 35, z = -305, f = 79, scale = 0.97, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_69", piece = "relic_forest.tree_tall_c", x = -30, y = 0, z = -281, f = 280, scale = 1.11 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_70", piece = "relic_forest.canopy_b", x = -37, y = 74, z = -282, f = 2, scale = 1.25, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_77", piece = "relic_forest.canopy_b", x = -38, y = 95, z = -199, f = 303, scale = 1.47, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_78", piece = "relic_forest.bough_a", x = -42, y = 41, z = -205, f = 63, scale = 0.96, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_80", piece = "relic_forest.tree_tall_a", x = -36, y = 0, z = 77, f = 92, scale = 0.82 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_81", piece = "relic_forest.canopy_a", x = -45, y = 85, z = 67, f = 99, scale = 1.09, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_83", piece = "relic_forest.tree_tall_c", x = -48, y = 0, z = 232, f = 7, scale = 1.01 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_84", piece = "relic_forest.canopy_b", x = -56, y = 75, z = 226, f = 4, scale = 1.33, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_88", piece = "relic_forest.tree_tall_c", x = -50, y = 0, z = 271, f = 88, scale = 0.79 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_89", piece = "relic_forest.canopy_a", x = -46, y = 80, z = 268, f = 274, scale = 1.14, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_92", piece = "relic_forest.tree_pine_c", x = -3, y = 0, z = 14, f = 246, scale = 0.92 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_93", piece = "relic_forest.canopy_b", x = -7, y = 87, z = 17, f = 283, scale = 1.35, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_97", piece = "relic_forest.tree_tall_a", x = -2, y = 0, z = 58, f = 183, scale = 0.82 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_98", piece = "relic_forest.canopy_a", x = -6, y = 109, z = 57, f = 265, scale = 1.48, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_99", piece = "relic_forest.tree_pine_a", x = -10, y = 0, z = 92, f = 98, scale = 1.09 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_100", piece = "relic_forest.canopy_b", x = -15, y = 86, z = 94, f = 304, scale = 1.49, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_101", piece = "relic_forest.bough_a", x = -16, y = 40, z = 99, f = 270, scale = 1.02, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_105", piece = "relic_forest.canopy_b", x = -12, y = 73, z = 154, f = 28, scale = 1.11, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_110", piece = "relic_forest.canopy_a", x = -8, y = 85, z = 191, f = 278, scale = 1.26, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_111", piece = "relic_forest.bough_a", x = -3, y = 47, z = 195, f = 354, scale = 0.86, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_115", piece = "relic_forest.canopy_b", x = 32, y = 94, z = -313, f = 330, scale = 1.48, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_118", piece = "relic_forest.canopy_b", x = 37, y = 71, z = -277, f = 25, scale = 1.07, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_124", piece = "relic_forest.tree_pine_b", x = 24, y = 0, z = -61, f = 141, scale = 0.75 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_125", piece = "relic_forest.bough_a", x = 21, y = 37, z = -58, f = 295, scale = 0.87, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_127", piece = "relic_forest.tree_pine_d", x = 36, y = 0, z = -27, f = 243, scale = 0.99 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_128", piece = "relic_forest.canopy_b", x = 34, y = 95, z = -32, f = 234, scale = 1.34, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_132", piece = "relic_forest.canopy_a", x = 47, y = 72, z = 132, f = 111, scale = 1.09, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_133", piece = "relic_forest.bough_a", x = 45, y = 38, z = 124, f = 253, scale = 0.86, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_136", piece = "relic_forest.canopy_a", x = 28, y = 76, z = 158, f = 139, scale = 1.08, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_137", piece = "relic_forest.bough_a", x = 31, y = 37, z = 155, f = 330, scale = 1.06, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_141", piece = "relic_forest.canopy_a", x = 41, y = 89, z = 194, f = 101, scale = 1.30, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_142", piece = "relic_forest.bough_a", x = 40, y = 36, z = 193, f = 243, scale = 0.83, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_145", piece = "relic_forest.tree_tall_d", x = 27, y = 0, z = 228, f = 321, scale = 1.08 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_147", piece = "relic_forest.tree_pine_a", x = 37, y = 0, z = 257, f = 13, scale = 1.03 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_148", piece = "relic_forest.canopy_a", x = 39, y = 105, z = 257, f = 218, scale = 1.32, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_149", piece = "relic_forest.bough_a", x = 36, y = 34, z = 262, f = 217, scale = 0.90, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_152", piece = "relic_forest.canopy_a", x = 68, y = 75, z = -294, f = 183, scale = 1.22, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_153", piece = "relic_forest.bough_a", x = 67, y = 45, z = -304, f = 74, scale = 0.92, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_156", piece = "relic_forest.canopy_a", x = 67, y = 81, z = -162, f = 68, scale = 1.01, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_157", piece = "relic_forest.bough_a", x = 81, y = 44, z = -171, f = 131, scale = 0.98, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_161", piece = "relic_forest.tree_pine_b", x = 58, y = 0, z = -134, f = 21, scale = 1.04 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_162", piece = "relic_forest.canopy_b", x = 57, y = 93, z = -143, f = 163, scale = 1.41, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_163", piece = "relic_forest.bough_a", x = 53, y = 45, z = -133, f = 199, scale = 0.97, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_167", piece = "relic_forest.tree_pine_c", x = 72, y = 0, z = 273, f = 95, scale = 1.01 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_169", piece = "relic_forest.canopy_b", x = 101, y = 75, z = 103, f = 57, scale = 1.41, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_170", piece = "relic_forest.bough_a", x = 99, y = 42, z = 90, f = 341, scale = 0.87, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_175", piece = "relic_forest.canopy_b", x = 106, y = 98, z = 125, f = 84, scale = 1.36, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_179", piece = "relic_forest.canopy_b", x = 119, y = 97, z = 154, f = 12, scale = 1.18, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_180", piece = "relic_forest.bough_a", x = 118, y = 39, z = 159, f = 83, scale = 1.02, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_185", piece = "relic_forest.canopy_b", x = 88, y = 89, z = 190, f = 102, scale = 1.18, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_186", piece = "relic_forest.bough_a", x = 91, y = 36, z = 185, f = 321, scale = 0.87, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_190", piece = "relic_forest.canopy_b", x = 138, y = 108, z = 104, f = 29, scale = 1.45, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "c17_1", piece = "relic_forest.canopy_a", x = -171, y = 77, z = 124, f = 259, scale = 1.49, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_2", piece = "relic_forest.canopy_b", x = -156, y = 69, z = 150, f = 78, scale = 1.36, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_3", piece = "relic_forest.bough_a", x = -148, y = 48, z = 150, f = 195, scale = 0.97, solid = false }, -- legends17 edge bough
    { id = "c17_4", piece = "relic_forest.canopy_a", x = -170, y = 84, z = 205, f = 354, scale = 1.51, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_5", piece = "relic_forest.bough_a", x = -162, y = 36, z = 202, f = 158, scale = 1.05, solid = false }, -- legends17 edge bough
    { id = "c17_6", piece = "relic_forest.canopy_b", x = -161, y = 68, z = 237, f = 268, scale = 1.32, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_7", piece = "relic_forest.bough_a", x = -153, y = 43, z = 234, f = 235, scale = 1.10, solid = false }, -- legends17 edge bough
    { id = "c17_8", piece = "relic_forest.canopy_b", x = -118, y = 65, z = -10, f = 129, scale = 1.76, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_9", piece = "relic_forest.bough_a", x = -111, y = 47, z = -5, f = 244, scale = 1.08, solid = false }, -- legends17 edge bough
    { id = "c17_10", piece = "relic_forest.canopy_a", x = -114, y = 59, z = 62, f = 238, scale = 1.40, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_11", piece = "relic_forest.bough_a", x = -108, y = 36, z = 68, f = 166, scale = 1.18, solid = false }, -- legends17 edge bough
    { id = "c17_12", piece = "relic_forest.canopy_b", x = -125, y = 61, z = 248, f = 280, scale = 1.40, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_13", piece = "relic_forest.bough_a", x = -117, y = 36, z = 245, f = 192, scale = 0.97, solid = false }, -- legends17 edge bough
    { id = "c17_14", piece = "relic_forest.canopy_b", x = -111, y = 69, z = 296, f = 81, scale = 1.35, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_15", piece = "relic_forest.bough_a", x = -105, y = 40, z = 291, f = 71, scale = 1.06, solid = false }, -- legends17 edge bough
    { id = "c17_16", piece = "relic_forest.canopy_a", x = -78, y = 76, z = -313, f = 143, scale = 1.57, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_17", piece = "relic_forest.bough_a", x = -70, y = 37, z = -316, f = 23, scale = 1.14, solid = false }, -- legends17 edge bough
    { id = "c17_18", piece = "relic_forest.canopy_b", x = -82, y = 64, z = -202, f = 159, scale = 1.38, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_19", piece = "relic_forest.bough_a", x = -74, y = 47, z = -198, f = 185, scale = 0.97, solid = false }, -- legends17 edge bough
    { id = "c17_20", piece = "relic_forest.canopy_a", x = -75, y = 61, z = -164, f = 72, scale = 1.45, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_21", piece = "relic_forest.canopy_a", x = -91, y = 81, z = -119, f = 130, scale = 1.68, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_22", piece = "relic_forest.canopy_b", x = -89, y = 81, z = -82, f = 249, scale = 1.54, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_23", piece = "relic_forest.canopy_b", x = -82, y = 81, z = -40, f = 19, scale = 1.64, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_24", piece = "relic_forest.canopy_a", x = -88, y = 66, z = 42, f = 25, scale = 1.59, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_25", piece = "relic_forest.canopy_a", x = -90, y = 82, z = 281, f = 248, scale = 1.45, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_26", piece = "relic_forest.bough_a", x = -84, y = 40, z = 276, f = 133, scale = 1.05, solid = false }, -- legends17 edge bough
    { id = "c17_27", piece = "relic_forest.canopy_a", x = -35, y = 86, z = -302, f = 88, scale = 1.80, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_28", piece = "relic_forest.bough_a", x = -29, y = 43, z = -307, f = 53, scale = 1.12, solid = false }, -- legends17 edge bough
    { id = "c17_29", piece = "relic_forest.canopy_a", x = -41, y = 63, z = -272, f = 106, scale = 1.79, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_30", piece = "relic_forest.canopy_a", x = -49, y = 59, z = -243, f = 316, scale = 1.80, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_31", piece = "relic_forest.canopy_b", x = -43, y = 60, z = -210, f = 227, scale = 1.50, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_32", piece = "relic_forest.bough_a", x = -35, y = 41, z = -206, f = 48, scale = 1.07, solid = false }, -- legends17 edge bough
    { id = "c17_33", piece = "relic_forest.canopy_a", x = -23, y = 75, z = 13, f = 156, scale = 1.36, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_34", piece = "relic_forest.canopy_a", x = -19, y = 83, z = 43, f = 50, scale = 1.31, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_35", piece = "relic_forest.canopy_a", x = -12, y = 81, z = 76, f = 116, scale = 1.71, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_36", piece = "relic_forest.bough_a", x = -17, y = 42, z = 82, f = 57, scale = 1.11, solid = false }, -- legends17 edge bough
    { id = "c17_37", piece = "relic_forest.canopy_b", x = 33, y = 73, z = -277, f = 34, scale = 1.37, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_38", piece = "relic_forest.canopy_a", x = 29, y = 70, z = -230, f = 278, scale = 1.38, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_39", piece = "relic_forest.canopy_b", x = 5, y = 71, z = 7, f = 107, scale = 1.73, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_40", piece = "relic_forest.canopy_b", x = 16, y = 67, z = 75, f = 220, scale = 1.51, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_41", piece = "relic_forest.canopy_b", x = 13, y = 68, z = 118, f = 324, scale = 1.45, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_42", piece = "relic_forest.bough_a", x = 8, y = 39, z = 124, f = 113, scale = 1.01, solid = false }, -- legends17 edge bough
    { id = "c17_43", piece = "relic_forest.canopy_a", x = 65, y = 66, z = -321, f = 329, scale = 1.79, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_44", piece = "relic_forest.bough_a", x = 57, y = 48, z = -320, f = 113, scale = 1.17, solid = false }, -- legends17 edge bough
    { id = "c17_45", piece = "relic_forest.canopy_a", x = 64, y = 73, z = -284, f = 236, scale = 1.41, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_46", piece = "relic_forest.canopy_b", x = 61, y = 88, z = -212, f = 328, scale = 1.68, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_47", piece = "relic_forest.bough_a", x = 56, y = 39, z = -206, f = 238, scale = 1.17, solid = false }, -- legends17 edge bough
    { id = "c17_48", piece = "relic_forest.canopy_a", x = 60, y = 66, z = -172, f = 242, scale = 1.30, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_49", piece = "relic_forest.bough_a", x = 55, y = 36, z = -166, f = 206, scale = 1.02, solid = false }, -- legends17 edge bough
    { id = "c17_50", piece = "relic_forest.canopy_b", x = 65, y = 87, z = -114, f = 352, scale = 1.68, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_51", piece = "relic_forest.canopy_b", x = 54, y = 67, z = -25, f = 39, scale = 1.36, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_52", piece = "relic_forest.canopy_b", x = 64, y = 87, z = 184, f = 34, scale = 1.77, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_53", piece = "relic_forest.canopy_b", x = 62, y = 80, z = 235, f = 61, scale = 1.32, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_54", piece = "relic_forest.bough_a", x = 54, y = 39, z = 235, f = 196, scale = 1.07, solid = false }, -- legends17 edge bough
    { id = "c17_55", piece = "relic_forest.canopy_b", x = 68, y = 77, z = 289, f = 262, scale = 1.40, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_56", piece = "relic_forest.canopy_a", x = 99, y = 68, z = -167, f = 51, scale = 1.37, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_57", piece = "relic_forest.canopy_a", x = 98, y = 78, z = -44, f = 343, scale = 1.56, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_58", piece = "relic_forest.canopy_b", x = 74, y = 72, z = 118, f = 245, scale = 1.58, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_59", piece = "relic_forest.bough_a", x = 81, y = 44, z = 123, f = 84, scale = 1.07, solid = false }, -- legends17 edge bough
    { id = "c17_60", piece = "relic_forest.canopy_a", x = 95, y = 83, z = 184, f = 306, scale = 1.53, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_61", piece = "relic_forest.bough_a", x = 95, y = 40, z = 176, f = 197, scale = 1.06, solid = false }, -- legends17 edge bough
    { id = "c17_62", piece = "relic_forest.canopy_a", x = 105, y = 74, z = 207, f = 206, scale = 1.65, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_63", piece = "relic_forest.canopy_b", x = 124, y = 73, z = 65, f = 29, scale = 1.75, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_64", piece = "relic_forest.bough_a", x = 125, y = 44, z = 73, f = 83, scale = 1.12, solid = false }, -- legends17 edge bough
    { id = "c17_65", piece = "relic_forest.canopy_b", x = 123, y = 68, z = 103, f = 74, scale = 1.39, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_66", piece = "relic_forest.bough_a", x = 124, y = 44, z = 111, f = 151, scale = 0.90, solid = false }, -- legends17 edge bough
    { id = "c17_67", piece = "relic_forest.canopy_b", x = 129, y = 60, z = 166, f = 94, scale = 1.46, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
  },
  doors = {
    { id = "grove_out", x = 0, y = 0, z = 286, r = 12, to = { room = "plus:e9_shift", entry = 2 } },
    { id = "to_heart", x = 0, y = 0, z = -306, r = 12, to = { room = "plus:lq15_heart", entry = 1 }, when = HOURS },
  },
  finds = {
    { id = "lq15_find_bank", x = 150, y = 0, z = 160, item = 205, n = 1 },                 -- MIRACLE SEED on the moss bank
    { id = "lq15_find_log", x = -80, y = 0, z = -4, item = 33, n = 1, hidden = true },      -- REVIVAL HERB by the hollow log (hidden)
  },
  zones = { { id = "lq15_grove_wild", x = 120, y = 0, z = 60, w = 70, d = 120, h = 30, table = "dex_post.timegrove_grove", night = "dex_post.timegrove_night", rate = 0.04 } },
}
