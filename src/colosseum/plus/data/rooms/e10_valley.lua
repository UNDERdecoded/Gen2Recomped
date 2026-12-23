-- COLOSSEUM+ LEGENDS round 16 room "plus:e10_valley": THE GREEN AGE - Orre before the desert, a river valley where Agate will
-- one day stand (COLOSSEUM_PLUS.md 3.6 Era 1, 9 #20; chapter E10 "Echoes of Orre"). Reached only with CELEBI from the TIME
-- GROVE's heart (quests/e10.lua); CELEBI's glade takes Wes home. A NEW outdoor layout (hm/HmGround `canyon`, shaped by
-- legends/LegendShape: a wide valley floor between forested slopes, the river along the west bank, three raised RISES with
-- their steps, the caretakers' terrace) ASSEMBLED BY REFERENCE: Agate's meadow grass and the sanctuary's mossy cliff, the
-- Agate cave's earth; the sanctuary's leafy pines / canopies (their leaf sprays, 23.3), the Relic Forest's trunks / roots /
-- mossy rocks / logs, Agate's root houses / moss house / decks / planks / spire trees, Mt. Battle's ferns / bushes / flowers,
-- the disc's VENUSAUR (its battle model by reference, plus/lava/LavaField's captive - here simply lying in its grief) and
-- CELEBI (legends/LegendField's show). No disc geometry is copied. Dense by construction: trees in the walk off the trail
-- (lua16/forest16.lua), canopy shade, dappled light, motes.
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
local CLIFF = { room = "M3_shrine_1F", mat = 1, px = { 770, 770, 252, 252 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local GRIEF = { flag = "e10.purified", is = false }   -- (legends17: the grief lifts at the first purification)
local LITTLE = { all = { { flag = "e10.stone" }, { flag = "sq58.found", is = false } } }
local SEEDS = { all = { { flag = "sq60.asked" }, { flag = "sq60.done", is = false } } }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e10_valley",
  base = "M1_houseA_1F",
  title = "THE GREEN AGE",
  -- 1 = CELEBI's glade (south)
  entries = { { 0, 0, 236, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    canopyFade = true, -- legends17: canopies / trees between the camera and Wes fade (legends/CanopyFade)
    kind = "canyon", x0 = -260, z0 = -340, x1 = 260, z1 = 300,
    camCut = { h = 12 },
    blocks = { { -260, 282, 260, 300 } },
    dress = { floor = GRASS, wall = CLIFF, trim = CLIFF, plate = EARTH },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 120, 160, 100 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 140, 170, 130 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { trail = EARTH },
      trails = {
        { pts = { { 0, 280 }, { 10, 200 }, { 30, 120 }, { 60, 50 }, { 100, -10 }, { 60, -110 }, { 30, -180 }, { -40, -210 }, { -90, -220 } }, w = 18, lift = 1.0, tint = { 150, 128, 96 } },
        { pts = { { 60, 50 }, { 140, 60 }, { 170, -40 }, { 140, -140 } }, w = 14, lift = 1.0, tint = { 156, 134, 100 } },
        { pts = { { 30, 120 }, { -60, 90 }, { -110, 70 } }, w = 12, lift = 1.0, tint = { 156, 134, 100 } },
      },
      relief = { seed = 161, noise = { amp = 2.6, scale = 44 }, trails = 1.0,
        mounds = { { -60, 200, 40, 30, 8, 0 }, { 200, 220, 40, 34, 9, 0 }, { 210, -240, 36, 40, 9, 0 }, { -10, -60, 36, 26, 6, 20 } },
        flat = { { 0, 236, 30 }, { 110, -10, 40 }, { -100, -250, 50 } },
        shore = {
          { water = "river_1", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 }, { water = "river_2", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 },
          { water = "river_3", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 }, { water = "river_4", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 },
          { water = "river_5", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 }, { water = "river_6", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 },
          { water = "river_7", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 }, { water = "river_8", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 },
        },
        shade = { k = 0.4 } } },
    clear = { 0.62, 0.8, 0.92 },
    light = { amb = { 0.6, 0.68, 0.58 }, inf = { { 0.3, 0.9, 0.35, 1.0, 0.98, 0.86 } } },
    terrain = { surfaces = { rock = CLIFF, grass = GRASS, earth = EARTH }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.78, 0.9, 0.84, 0.06 } },
  legendShow = { species = 251, x = 44, y = 16, z = 206, f = 0, h = 8, bob = 3 },   -- CELEBI waits in its glade
  look = {
    decals = {
      -- the trees' shade on the floor
      { -235, 5, 50, 44, 201, kind = "blot", c = { 22, 40, 20 }, a = 0.40 },
      { -185, -317, 57, 43, 156, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -198, -278, 55, 50, 22, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { -151, -321, 56, 49, 273, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { -149, -227, 55, 38, 55, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { -150, -181, 48, 36, 322, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { -142, -134, 50, 44, 39, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { -144, -82, 44, 37, 87, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { -155, -45, 54, 47, 43, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -154, 54, 56, 43, 179, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { -138, 195, 45, 47, 135, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { -150, 232, 45, 42, 27, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { -99, -326, 58, 34, 16, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { -92, -173, 52, 34, 258, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      { -95, -129, 55, 36, 121, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { -104, -93, 59, 46, 201, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { -109, 11, 47, 47, 317, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { -112, 131, 55, 45, 118, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { -103, 179, 59, 37, 52, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { -94, 228, 60, 35, 329, kind = "blot", c = { 22, 40, 20 }, a = 0.55 },
      { -48, -319, 44, 36, 127, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { -55, -279, 55, 39, 116, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { -56, -140, 59, 42, 346, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { -49, 39, 40, 47, 248, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { -62, 139, 45, 38, 274, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -53, 186, 50, 46, 0, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { -14, -310, 56, 50, 194, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { -3, -264, 51, 36, 183, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { -13, -232, 48, 48, 133, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { -10, -83, 47, 46, 78, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { -19, -37, 52, 42, 49, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { -16, 2, 47, 39, 52, kind = "blot", c = { 22, 40, 20 }, a = 0.55 },
      { -14, 42, 60, 42, 105, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { -12, 145, 45, 42, 220, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { 35, -312, 52, 40, 177, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { 30, -280, 48, 42, 243, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { 41, -93, 42, 44, 174, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { 27, -37, 54, 39, 28, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 39, 4, 48, 35, 159, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { 44, 43, 55, 35, 221, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { 80, -271, 42, 46, 192, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { 73, -238, 58, 50, 156, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { 82, -191, 50, 47, 270, kind = "blot", c = { 22, 40, 20 }, a = 0.43 },
      { 80, -142, 55, 48, 32, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { 75, 97, 54, 50, 165, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { 89, 223, 43, 44, 246, kind = "blot", c = { 22, 40, 20 }, a = 0.42 },
      { 135, -232, 59, 39, 182, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { 130, -177, 51, 50, 311, kind = "blot", c = { 22, 40, 20 }, a = 0.46 },
      { 120, -129, 51, 39, 239, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { 129, 99, 55, 38, 204, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { 120, 137, 59, 50, 81, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 121, 181, 57, 41, 347, kind = "blot", c = { 22, 40, 20 }, a = 0.41 },
      { 171, -228, 50, 48, 88, kind = "blot", c = { 22, 40, 20 }, a = 0.48 },
      { 167, -188, 55, 43, 314, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { 171, -134, 58, 40, 82, kind = "blot", c = { 22, 40, 20 }, a = 0.50 },
      { 179, 58, 60, 45, 149, kind = "blot", c = { 22, 40, 20 }, a = 0.47 },
      { 170, 93, 52, 40, 290, kind = "blot", c = { 22, 40, 20 }, a = 0.54 },
      { 179, 179, 55, 46, 209, kind = "blot", c = { 22, 40, 20 }, a = 0.45 },
      { 181, 223, 54, 41, 232, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { 227, -138, 49, 34, 315, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { 222, -97, 40, 35, 122, kind = "blot", c = { 22, 40, 20 }, a = 0.49 },
      { 214, -37, 44, 39, 340, kind = "blot", c = { 22, 40, 20 }, a = 0.53 },
      { 230, -1, 42, 47, 261, kind = "blot", c = { 22, 40, 20 }, a = 0.43 },
      { 221, 90, 49, 46, 161, kind = "blot", c = { 22, 40, 20 }, a = 0.44 },
      { 215, 188, 43, 35, 326, kind = "blot", c = { 22, 40, 20 }, a = 0.51 },
      { 223, 238, 48, 39, 337, kind = "blot", c = { 22, 40, 20 }, a = 0.52 },
      -- the drowned grove's mud and the flood line along the river
      { -100, -250, 140, 100, 0, kind = "blot", c = { 70, 56, 40 }, a = 0.6 }, { -100, -250, 180, 130, 40, kind = "cracks", c = { 60, 48, 34 }, a = 0.45 },
      { -170, 120, 40, 120, 0, kind = "blot", c = { 80, 64, 44 }, a = 0.45 }, { -170, -100, 40, 120, 0, kind = "blot", c = { 80, 64, 44 }, a = 0.45 },
      -- the village's trodden yard
      { 130, -30, 90, 70, 0, kind = "blot", c = { 96, 76, 52 }, a = 0.45 }, { 110, -60, 30, 24, 0, kind = "blot", c = { 40, 34, 30 }, a = 0.5 },
    },
    pools = { { -210, -145, 18, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { -237, -108, 13, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -220, -59, 21, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { -226, 126, 20, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { -174, -291, 22, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { -169, -274, 17, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { -191, -196, 15, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { -185, -95, 12, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -167, 146, 20, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -158, 279, 22, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { -109, -311, 12, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { -126, -277, 21, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { -138, -150, 18, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { -126, -105, 12, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { -114, 10, 18, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { -128, 126, 12, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -130, 146, 13, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -90, -299, 17, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { -83, -190, 17, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { -60, -166, 14, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -88, 162, 13, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { -56, 245, 18, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { -40, -137, 17, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { -17, 70, 19, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { -42, 195, 14, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { 22, -267, 16, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 27, -189, 12, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 12, -92, 13, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { 45, 5, 22, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { 49, 39, 19, c = { 1.0, 0.95, 0.65 }, a = 0.15 }, { 45, 213, 15, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 20, 273, 15, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 86, -262, 16, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { 94, -167, 13, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 102, -83, 14, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { 80, -3, 18, c = { 1.0, 0.95, 0.65 }, a = 0.13 }, { 72, 64, 19, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 86, 86, 14, c = { 1.0, 0.95, 0.65 }, a = 0.18 }, { 87, 176, 12, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 68, 212, 22, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 123, -244, 20, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { 121, -225, 19, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { 142, -147, 21, c = { 1.0, 0.95, 0.65 }, a = 0.12 }, { 124, -112, 16, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 121, -1, 19, c = { 1.0, 0.95, 0.65 }, a = 0.10 }, { 125, 60, 12, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 146, 97, 19, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, { 169, -86, 17, c = { 1.0, 0.95, 0.65 }, a = 0.11 }, { 193, -37, 19, c = { 1.0, 0.95, 0.65 }, a = 0.16 }, { 166, 13, 12, c = { 1.0, 0.95, 0.65 }, a = 0.17 }, -- dappled light
      { 110, -60, 30, c = { 1.0, 0.7, 0.4 }, a = 0.22 } },
    mist = { { -110, -260, 70, y = 0, c = { 0.35, 0.32, 0.4 }, a = 0.28, rise = 4, top = 50, when = GRIEF },   -- the grief round the VENUSAUR
      { -190, 0, 160, y = -2, c = { 0.85, 0.95, 0.95 }, a = 0.14, rise = 3, top = 30 } },                       -- the river's breath
    dust = { rate = 20, x0 = -260, z0 = -340, x1 = 260, z1 = 300, h = 60, c = { 0.95, 1.0, 0.8 }, a = 0.5, wind = 1.2 },
    birds = { { 0, 0, 260, 300, n = 5, speed = 0.22, c = { 60, 80, 60 } } },
    flags = { { 150, 30, 70, w = 14, h = 6, f = 90, c = { 200, 160, 90 }, c2 = { 120, 160, 90 }, wind = 1.1 } },
    grade = { 0.9, 1.0, 0.9, 0.05, vignette = 0.26 },
  },
  lava = {
    ns = "e10",
    -- the great VENUSAUR lying in the drowned grove (the disc's battle model by reference; no rig - nobody holds it)
    captives = { { id = "venusaur", species = 3, x = -124, z = -276, y = 0, f = 30, mh = 34 },
      -- legends17: the VENUSAUR's lost little one, hiding in the reeds once the stone stands (SQ58), and beside its parent after
      { id = "bulbasaur", species = 1, x = -150, z = -52, y = 0, f = 90, mh = 9, when = LITTLE },
      { id = "bulbasaur2", species = 1, x = -98, z = -262, y = 0, f = 250, mh = 9, when = { all = { { flag = "e10.purified" }, { flag = "sq58.done", is = false } } } } },
  },
  obstacles = {
    -- THE RIVER (real water, SURF patches; the walk follows its east bank)
    { id = "river_1", kind = "water", x = -210, y = 0, z = 250, r = 49, shape = { outline = { { -12.5, 46.0 }, { -20.2, 35.2 }, { -20.9, 24.5 }, { -20.0, 13.8 }, { -15.8, 3.0 }, { -18.7, -7.8 }, { -22.7, -18.5 }, { -22.2, -29.2 }, { -25.6, -40.0 }, { 14.5, -40.0 }, { 16.5, -29.2 }, { 17.5, -18.5 }, { 19.0, -7.8 }, { 25.8, 3.0 }, { 24.0, 13.8 }, { 25.9, 24.5 }, { 23.8, 35.2 }, { 10.9, 46.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_2", kind = "water", x = -200, y = 0, z = 180, r = 47, shape = { outline = { { -22.2, 40.0 }, { -25.6, 30.0 }, { -27.5, 20.0 }, { -22.4, 10.0 }, { -19.1, 0.0 }, { -19.1, -10.0 }, { -15.6, -20.0 }, { -14.2, -30.0 }, { -19.7, -40.0 }, { 21.3, -40.0 }, { 22.8, -30.0 }, { 23.5, -20.0 }, { 28.0, -10.0 }, { 23.9, 0.0 }, { 21.7, 10.0 }, { 20.7, 20.0 }, { 14.5, 30.0 }, { 16.2, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_3", kind = "water", x = -210, y = 0, z = 110, r = 48, shape = { outline = { { -14.2, 40.0 }, { -19.7, 30.0 }, { -22.8, 20.0 }, { -22.6, 10.0 }, { -26.1, 0.0 }, { -27.0, -10.0 }, { -21.7, -20.0 }, { -19.4, -30.0 }, { -20.2, -40.0 }, { 21.6, -40.0 }, { 22.0, -30.0 }, { 24.1, -20.0 }, { 18.8, -10.0 }, { 19.0, 0.0 }, { 18.8, 10.0 }, { 16.0, 20.0 }, { 21.3, 30.0 }, { 22.8, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_4", kind = "water", x = -205, y = 0, z = 40, r = 48, shape = { outline = { { -19.4, 40.0 }, { -20.2, 30.0 }, { -17.3, 20.0 }, { -16.8, 10.0 }, { -21.8, 0.0 }, { -22.8, -10.0 }, { -20.8, -20.0 }, { -22.8, -30.0 }, { -22.7, -40.0 }, { 24.2, -40.0 }, { 24.9, -30.0 }, { 19.8, -20.0 }, { 21.3, -10.0 }, { 19.8, 0.0 }, { 18.0, 10.0 }, { 22.9, 20.0 }, { 21.6, 30.0 }, { 22.0, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_5", kind = "water", x = -214, y = 0, z = -30, r = 49, shape = { outline = { { -22.8, 40.0 }, { -22.7, 30.0 }, { -18.1, 20.0 }, { -18.6, 10.0 }, { -22.0, 0.0 }, { -21.0, -10.0 }, { -21.8, -20.0 }, { -26.0, -30.0 }, { -24.3, -40.0 }, { 21.6, -40.0 }, { 16.0, -30.0 }, { 18.1, -20.0 }, { 16.2, -10.0 }, { 17.5, 0.0 }, { 23.3, 10.0 }, { 21.9, 20.0 }, { 24.2, 30.0 }, { 24.9, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_6", kind = "water", x = -206, y = 0, z = -100, r = 49, shape = { outline = { { -26.0, 40.0 }, { -24.3, 30.0 }, { -19.7, 20.0 }, { -19.8, 10.0 }, { -18.3, 0.0 }, { -14.4, -10.0 }, { -17.1, -20.0 }, { -22.3, -30.0 }, { -22.7, -40.0 }, { 14.8, -40.0 }, { 20.0, -30.0 }, { 19.9, -20.0 }, { 24.0, -10.0 }, { 28.0, 0.0 }, { 24.2, 10.0 }, { 24.9, 20.0 }, { 21.6, 30.0 }, { 16.0, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_7", kind = "water", x = -212, y = 0, z = -170, r = 48, shape = { outline = { { -22.3, 40.0 }, { -22.7, 30.0 }, { -24.6, 20.0 }, { -28.2, 10.0 }, { -25.0, 0.0 }, { -19.8, -10.0 }, { -19.5, -20.0 }, { -17.7, -30.0 }, { -14.4, -40.0 }, { 24.1, -40.0 }, { 22.2, -30.0 }, { 25.0, -20.0 }, { 24.5, -10.0 }, { 19.0, 0.0 }, { 19.8, 10.0 }, { 16.2, 20.0 }, { 14.8, 30.0 }, { 20.0, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "river_8", kind = "water", x = -214, y = 0, z = -240, r = 49, shape = { outline = { { -17.7, 40.0 }, { -14.4, 29.2 }, { -18.8, 18.5 }, { -22.7, 7.8 }, { -21.7, -3.0 }, { -24.5, -13.8 }, { -25.1, -24.5 }, { -19.7, -35.2 }, { -11.7, -46.0 }, { 10.8, -46.0 }, { 21.7, -35.2 }, { 24.1, -24.5 }, { 19.0, -13.8 }, { 20.8, -3.0 }, { 19.2, 7.8 }, { 18.9, 18.5 }, { 24.1, 29.2 }, { 22.2, 40.0 } } } }, -- polishD: one continuous river (segments overlap 10 u; was 8 round pools)
    { id = "glade_post", kind = "sign", x = -30, y = 0, z = 230, f = 0, look = "e10.sign_glade", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e10_anwe", char = 14, x = 110, y = 3.6, z = -10, f = 0, talk = "e10.talk_anwe", name = "e10.anwe_name" }, -- polishD
    { id = "e10_kio", char = 48, x = 152, y = 4.2, z = -26, f = 270, talk = "sq58.talk_kio", name = "e10.kio_name" }, -- polishD
    { id = "e10_tolan", char = 12, x = 64, y = 5.5, z = 132, f = 0, trainer = "e10.tolan", sight = 40, name = "e10.tolan_name" }, -- polishD
    { id = "e10_miri", char = 49, x = 6, y = 4.5, z = -150, f = 0, trainer = "e10.miri", sight = 40, name = "e10.miri_name" }, -- polishD
  },
  triggers = {
    { id = "e10_arrive", x = 0, y = 0, z = 220, w = 40, d = 12, script = "e10.arrive" },
    { id = "e10_home", x = 44, y = 0, z = 194, w = 14, d = 10, script = "e10.go_home", uxHint = "light" },
    { id = "e10_aid", x = 80, y = 0, z = 50, w = 12, d = 10, script = "e10.first_aid" },
    { id = "e10_grove", x = -70, y = 0, z = -210, w = 40, d = 12, script = "e10.grove" },
    { id = "e10_venusaur", x = -110, y = 0, z = -248, w = 16, d = 10, script = "e10.venusaur", uxHint = "clue" },
    { id = "e10_rise_w", x = -130, y = 10, z = 90, w = 12, d = 12, script = "e10.rise_w", uxHint = { icon = "light", spent = { flag = "e10.spot" } } },
    { id = "e10_rise_h", x = 176, y = 10, z = 130, w = 12, d = 12, script = "e10.rise_h", uxHint = { icon = "light", spent = { flag = "e10.spot" } } },
    { id = "e10_rise_n", x = 40, y = 12, z = -236, w = 12, d = 12, script = "e10.rise_n", when = { flag = "e10.stone", is = false }, uxHint = { icon = "light", spent = { flag = "e10.spot" } } },
    -- legends17: THE QUARRY under the east cliff, THE STONE on the north rise (the first purification), SQ58's reeds,
    -- SQ60's three seeds and the planting ring by CELEBI's glade
    { id = "e10_quarry", x = 222, y = 0, z = -148, w = 14, d = 10, script = "e10.quarry", when = { flag = "e10.told" }, uxHint = { icon = "hand", spent = { flag = "e10.cut" } } },
    { id = "e10_ritual", x = 40, y = 12, z = -226, w = 14, d = 12, script = "e10.ritual", when = { flag = "e10.stone" }, uxHint = { icon = "light", spent = { flag = "e10.purified" } } },
    { id = "sq58_reeds", x = -146, y = 0, z = -44, w = 14, d = 12, script = "sq58.reeds", when = { flag = "sq58.asked" }, uxHint = { icon = "clue", spent = { flag = "sq58.found" } } },
    { id = "sq60_ask", x = 24, y = 0, z = 206, w = 14, d = 10, script = "sq60.ask", when = { all = { { flag = "e10.purified" }, { flag = "sq60.asked", is = false } } }, uxHint = "clue" },
    { id = "sq60_seed1", x = -96, y = 0, z = -240, w = 12, d = 10, script = "sq60.seed1", when = SEEDS, uxHint = { icon = "item", spent = { flag = "sq60.s1" } } },
    { id = "sq60_seed2", x = 196, y = 0, z = 210, w = 12, d = 10, script = "sq60.seed2", when = SEEDS, uxHint = { icon = "item", spent = { flag = "sq60.s2" } } },
    { id = "sq60_seed3", x = -150, y = 0, z = 140, w = 12, d = 10, script = "sq60.seed3", when = SEEDS, uxHint = { icon = "item", spent = { flag = "sq60.s3" } } },
    { id = "sq60_ring", x = -14, y = 0, z = 186, w = 14, d = 10, script = "sq60.plant", when = SEEDS, uxHint = { icon = "hand", spent = { flag = "sq60.done" } } },
  },
  props = {
    -- the three RISES' stone rings (mossy rocks by reference) and their cairns
    { id = "rise_w", piece = "relic_forest.rock_moss_a", x = -144, y = 10, z = 76, f = 0, scale = 0.7, solid = false },
    { id = "rise_h", piece = "relic_forest.rock_moss_b", x = 188, y = 10, z = 116, f = 0, scale = 0.8, solid = false },
    { id = "rise_n", piece = "original3.ruin_column", x = 40, y = 12, z = -254, f = 0, scale = 0.8, solid = false },
    { id = "rise_n2", piece = "relic_forest.rock_moss_a", x = 22, y = 12, z = -244, f = 90, scale = 0.6, solid = false },
    -- the CARETAKERS' village: root-houses, the moss house, decks, the cookfire, crates, a washing line
    { id = "hut_1", piece = "agate.root_house", x = 160, y = 0, z = 40, f = 270, scale = 0.7 },
    { id = "hut_2", piece = "agate.moss_house", x = 200, y = 0, z = -70, f = 270, scale = 0.7 },
    { id = "hut_3", piece = "agate.root_house", x = 150, y = 0, z = -170, f = 300, scale = 0.6 },
    { id = "v_deck1", piece = "agate.deck_a", x = 120, y = 0, z = 60, f = 0, scale = 0.8, solid = false },
    { id = "v_deck2", piece = "agate.deck_b", x = 160, y = 0, z = -110, f = 0, scale = 0.8, solid = false },
    { id = "v_plank", piece = "agate.plank_strip", x = 90, y = 0, z = 20, f = 30, scale = 0.8, solid = false },
    { id = "v_fire", piece = "original.campfire", x = 110, y = 0, z = -60, f = 0, solid = false },
    { id = "v_crates", piece = "original2.produce_crates", x = 140, y = 0, z = -90, f = 20, scale = 0.6 },
    { id = "v_aid", piece = "original2.produce_crates", x = 92, y = 0, z = 62, f = 0, scale = 0.45 },
    { id = "v_line", piece = "original3.laundry_line", x = 180, y = 0, z = 0, f = 90, scale = 0.8, solid = false },
    { id = "v_bench", piece = "original2.stone_bench", x = 90, y = 0, z = -40, f = 90, scale = 0.7 },
    { id = "v_net", piece = "original2.net_rack", x = -157, y = 0, z = 196, f = 90, scale = 0.7 }, -- polishD
    { id = "v_boat", piece = "original2.rowboat", x = -160, y = 0, z = 60, f = 10, scale = 0.6, solid = false },
    { id = "v_spire1", piece = "agate.spire_tree_a", x = 220, y = 0, z = 60, f = 0, scale = 1.2 },
    { id = "v_spire2", piece = "agate.spire_tree_c", x = 210, y = 0, z = -170, f = 0, scale = 1.2 },
    -- legends17: THE QUARRY (the pale-seamed face under the east cliff, the cut block on its sledge until it is hauled, tools),
    -- THE STONE raised on the north rise, SQ58's reeds, SQ60's planting ring of stones by the glade
    { id = "q_face", piece = "legends.crag_spur", x = 250, y = 0, z = -172, f = 250, scale = 0.6 },
    { id = "q_sledge", piece = "legends.stone_sledge", x = 196, y = 0, z = -170, f = 70, scale = 0.8, when = { all = { { flag = "e10.cut" }, { flag = "e10.stone", is = false } } } },
    { id = "q_rubble", piece = "desert.rock_shards", x = 238, y = 0, z = -160, f = 0, scale = 0.6, solid = false },
    { id = "q_bench", piece = "original3.workbench", x = 240, y = 0, z = -118, f = 90, scale = 0.6 },
    { id = "q_rope", piece = "original2.rope_coil", x = 214, y = 0, z = -176, f = 0, scale = 0.7, solid = false },
    { id = "stone_n", piece = "legends.standing_stone", x = 40, y = 12, z = -250, f = 0, scale = 1.0, when = { flag = "e10.stone" } },
    { id = "sq58_reed1", piece = "original.reeds", x = -160, y = 0, z = -60, f = 0, scale = 1.0, solid = false },
    { id = "sq58_reed2", piece = "original.reeds", x = -140, y = 0, z = -34, f = 120, scale = 0.9, solid = false },
    { id = "sq58_reed3", piece = "original.reeds", x = -164, y = 0, z = -30, f = 240, scale = 0.8, solid = false },
    { id = "sq60_stones", piece = "desert.stone_c", x = -14, y = 0, z = 200, f = 0, scale = 0.5, solid = false },
    { id = "sq60_sprouts", piece = "mt_battle.sprout", x = -14, y = 0, z = 196, f = 0, scale = 1.2, solid = false, when = { flag = "sq60.done" } },
    -- THE DROWNED GROVE: snapped trunks, a fallen log, roots, mud
    { id = "dg_trunk1", piece = "relic_forest.trunk_tall", x = -60, y = 0, z = -300, f = 0, scale = 0.6 },
    { id = "dg_trunk2", piece = "relic_forest.trunk_thick", x = -170, y = 0, z = -300, f = 0, scale = 0.7 },
    { id = "dg_log", piece = "original3.fallen_log", x = -80, y = 0, z = -270, f = 70, scale = 1.2, solid = false },
    { id = "dg_root1", piece = "relic_forest.root_snake", x = -150, y = 0, z = -240, f = 20, scale = 0.8, solid = false },
    { id = "dg_root2", piece = "agate.root_knot", x = -40, y = 0, z = -250, f = 0, scale = 0.8, solid = false },
    { id = "dg_stump", piece = "agate.stump", x = -180, y = 0, z = -200, f = 0, scale = 0.9 },
    -- the FOREST: leafy pines in the walk off the trail, undergrowth, logs / roots / mossy rocks (lua16/forest16.lua)
    { id = "m16_1", piece = "relic_forest.tree_tall_c", x = -252, y = 0, z = 5, f = 114, scale = 0.79 }, -- legends16 forest (walk) -- polishD
    { id = "m16_3", piece = "mt_battle.fern_cluster_b", x = -250, y = 0, z = -5, f = 318, scale = 1.17, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_4", piece = "relic_forest.tree_pine_d", x = -185, y = 0, z = -317, f = 322, scale = 0.82 }, -- legends16 forest (walk)
    { id = "m16_6", piece = "mt_battle.leaf_plant", x = -174, y = 0, z = -324, f = 114, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_7", piece = "relic_forest.tree_tall_c", x = -172, y = 0, z = -278, f = 227, scale = 1.09 }, -- legends16 forest (walk) -- polishD
    { id = "m16_9", piece = "mt_battle.bush_c", x = -178, y = 0, z = -281, f = 211, scale = 0.91, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_10", piece = "relic_forest.tall_plants", x = -190, y = 0, z = -264, f = 97, scale = 0.89, solid = false }, -- legends16 forest (walk)
    { id = "m16_11", piece = "relic_forest.tall_plants", x = -186, y = 0, z = -271, f = 110, scale = 0.76, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_12", piece = "relic_forest.tree_pine_d", x = -151, y = 0, z = -321, f = 158, scale = 1.19 }, -- legends16 forest (walk)
    { id = "m16_15", piece = "mt_battle.bush_a", x = -160, y = 0, z = -328, f = 153, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_16", piece = "mt_battle.bush_e", x = -157, y = 0, z = -333, f = 108, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_17", piece = "relic_forest.tree_tall_a", x = -149, y = 0, z = -227, f = 148, scale = 0.96 }, -- legends16 forest (walk)
    { id = "m16_18", piece = "mt_battle.fern_cluster_b", x = -135, y = 0, z = -215, f = 232, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_19", piece = "mt_battle.bush_e", x = -149, y = 0, z = -209, f = 215, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_20", piece = "mt_battle.fern_cluster_a", x = -140, y = 0, z = -239, f = 74, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_21", piece = "relic_forest.tree_tall_d", x = -150, y = 0, z = -181, f = 181, scale = 1.09 }, -- legends16 forest (walk)
    { id = "m16_23", piece = "mt_battle.bush_a", x = -138, y = 0, z = -192, f = 310, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_24", piece = "mt_battle.fern_cluster_a", x = -157, y = 0, z = -164, f = 335, scale = 1.17, solid = false }, -- legends16 forest (walk)
    { id = "m16_25", piece = "relic_forest.tree_tall_b", x = -142, y = 0, z = -134, f = 162, scale = 0.80 }, -- legends16 forest (walk)
    { id = "m16_27", piece = "mt_battle.bush_e", x = -152, y = 0, z = -135, f = 339, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_28", piece = "relic_forest.tree_tall_a", x = -144, y = 0, z = -82, f = 122, scale = 1.13 }, -- legends16 forest (walk)
    { id = "m16_30", piece = "mt_battle.fern_cluster_a", x = -148, y = 0, z = -68, f = 216, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_31", piece = "mt_battle.leaf_plant", x = -137, y = 0, z = -71, f = 145, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_32", piece = "mt_battle.fern_a", x = -136, y = 0, z = -96, f = 290, scale = 0.85, solid = false }, -- legends16 forest (walk)
    { id = "m16_33", piece = "relic_forest.tree_pine_b", x = -155, y = 0, z = -45, f = 22, scale = 0.78 }, -- legends16 forest (walk)
    { id = "m16_35", piece = "relic_forest.tall_plants", x = -142, y = 0, z = -36, f = 31, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_36", piece = "mt_battle.bush_c", x = -159, y = 0, z = -27, f = 272, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_37", piece = "relic_forest.tree_tall_a", x = -154, y = 0, z = 54, f = 315, scale = 0.81 }, -- legends16 forest (walk)
    { id = "m16_39", piece = "mt_battle.fern_cluster_a", x = -142, y = 0, z = 41, f = 190, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_40", piece = "mt_battle.leaf_plant", x = -153, y = 0, z = 70, f = 129, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_41", piece = "mt_battle.bush_e", x = -154, y = 0, z = 38, f = 171, scale = 0.75, solid = false }, -- legends16 forest (walk)
    { id = "m16_44", piece = "mt_battle.bush_a", x = -126, y = 0, z = 182, f = 54, scale = 0.74, solid = false }, -- legends16 forest (walk)
    { id = "m16_46", piece = "mt_battle.bush_c", x = -138, y = 0, z = 228, f = 258, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_47", piece = "relic_forest.tree_tall_d", x = -99, y = 0, z = -326, f = 2, scale = 1.03 }, -- legends16 forest (walk)
    { id = "m16_49", piece = "mt_battle.leaf_plant", x = -98, y = 0, z = -340, f = 61, scale = 1.14, solid = false }, -- legends16 forest (walk)
    { id = "m16_50", piece = "relic_forest.tall_plants", x = -87, y = 0, z = -339, f = 174, scale = 1.18, solid = false }, -- legends16 forest (walk)
    { id = "m16_54", piece = "mt_battle.fern_a", x = -94, y = 0, z = -158, f = 236, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_55", piece = "mt_battle.fern_cluster_b", x = -84, y = 0, z = -158, f = 177, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_57", piece = "mt_battle.bush_e", x = -98, y = 0, z = -117, f = 282, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_58", piece = "relic_forest.tall_plants", x = -85, y = 0, z = -134, f = 29, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_61", piece = "mt_battle.fern_a", x = -105, y = 0, z = -107, f = 278, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_62", piece = "mt_battle.fern_a", x = -115, y = 0, z = -81, f = 12, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_63", piece = "relic_forest.tree_pine_d", x = -109, y = 0, z = 11, f = 49, scale = 1.19 }, -- legends16 forest (walk)
    { id = "m16_66", piece = "mt_battle.fern_a", x = -105, y = 0, z = 25, f = 204, scale = 0.91, solid = false }, -- legends16 forest (walk)
    { id = "m16_69", piece = "mt_battle.fern_cluster_b", x = -117, y = 0, z = 145, f = 83, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_70", piece = "mt_battle.fern_a", x = -104, y = 0, z = 143, f = 152, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_71", piece = "mt_battle.bush_c", x = -117, y = 0, z = 119, f = 185, scale = 0.85, solid = false }, -- legends16 forest (walk)
    { id = "m16_73", piece = "mt_battle.bush_a", x = -90, y = 0, z = 176, f = 260, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_74", piece = "mt_battle.fern_cluster_b", x = -95, y = 0, z = 168, f = 206, scale = 0.91, solid = false }, -- legends16 forest (walk)
    { id = "m16_75", piece = "mt_battle.fern_cluster_a", x = -97, y = 0, z = 169, f = 358, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_78", piece = "mt_battle.leaf_plant", x = -84, y = 0, z = 216, f = 51, scale = 1.19, solid = false }, -- legends16 forest (walk)
    { id = "m16_79", piece = "mt_battle.fern_a", x = -82, y = 0, z = 216, f = 214, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_80", piece = "mt_battle.bush_e", x = -85, y = 0, z = 238, f = 2, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_81", piece = "relic_forest.tree_pine_a", x = -48, y = 0, z = -319, f = 190, scale = 0.81 }, -- legends16 forest (walk)
    { id = "m16_83", piece = "mt_battle.fern_a", x = -34, y = 0, z = -327, f = 36, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_84", piece = "mt_battle.fern_a", x = -34, y = 0, z = -323, f = 281, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_85", piece = "relic_forest.tree_pine_d", x = -55, y = 0, z = -279, f = 43, scale = 1.06 }, -- legends16 forest (walk)
    { id = "m16_87", piece = "mt_battle.bush_c", x = -66, y = 0, z = -291, f = 124, scale = 1.13, solid = false }, -- legends16 forest (walk)
    { id = "m16_88", piece = "mt_battle.fern_cluster_b", x = -68, y = 0, z = -282, f = 268, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_89", piece = "mt_battle.fern_cluster_a", x = -49, y = 0, z = -289, f = 357, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_93", piece = "mt_battle.fern_a", x = -64, y = 0, z = -131, f = 296, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_94", piece = "relic_forest.tree_tall_d", x = -49, y = 0, z = 39, f = 206, scale = 0.96 }, -- legends16 forest (walk)
    { id = "m16_96", piece = "mt_battle.fern_cluster_b", x = -44, y = 0, z = 29, f = 44, scale = 1.03, solid = false }, -- legends16 forest (walk)
    { id = "m16_100", piece = "mt_battle.fern_cluster_a", x = -61, y = 0, z = 153, f = 127, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_103", piece = "mt_battle.fern_cluster_b", x = -42, y = 0, z = 200, f = 56, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_104", piece = "relic_forest.tree_tall_b", x = -14, y = 0, z = -310, f = 171, scale = 1.08 }, -- legends16 forest (walk)
    { id = "m16_106", piece = "relic_forest.tall_plants", x = -13, y = 0, z = -322, f = 153, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_107", piece = "relic_forest.tree_pine_c", x = -3, y = 0, z = -264, f = 44, scale = 0.93 }, -- legends16 forest (walk)
    { id = "m16_109", piece = "mt_battle.bush_c", x = -6, y = 0, z = -273, f = 322, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_110", piece = "relic_forest.tree_pine_d", x = -13, y = 0, z = -232, f = 346, scale = 1.18 }, -- legends16 forest (walk)
    { id = "m16_112", piece = "mt_battle.bush_a", x = -20, y = 0, z = -221, f = 5, scale = 0.98, solid = false }, -- legends16 forest (walk)
    { id = "m16_113", piece = "mt_battle.fern_cluster_a", x = -9, y = 0, z = -216, f = 98, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_114", piece = "mt_battle.bush_a", x = -14, y = 0, z = -216, f = 351, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_118", piece = "mt_battle.fern_cluster_b", x = -6, y = 0, z = -70, f = 197, scale = 0.71, solid = false }, -- legends16 forest (walk)
    { id = "m16_122", piece = "relic_forest.tall_plants", x = -7, y = 0, z = -29, f = 45, scale = 0.98, solid = false }, -- legends16 forest (walk)
    { id = "m16_125", piece = "relic_forest.tall_plants", x = -15, y = 0, z = -12, f = 153, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_126", piece = "relic_forest.tree_pine_b", x = -14, y = 0, z = 42, f = 221, scale = 1.04 }, -- legends16 forest (walk)
    { id = "m16_128", piece = "mt_battle.bush_e", x = 2, y = 0, z = 47, f = 200, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_129", piece = "mt_battle.bush_c", x = -3, y = 0, z = 49, f = 188, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_131", piece = "mt_battle.fern_cluster_a", x = -5, y = 0, z = 152, f = 244, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_132", piece = "mt_battle.fern_cluster_b", x = -20, y = 0, z = 137, f = 217, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_133", piece = "relic_forest.tree_tall_c", x = 35, y = 0, z = -312, f = 2, scale = 0.89 }, -- legends16 forest (walk)
    { id = "m16_135", piece = "relic_forest.tree_tall_b", x = 30, y = 0, z = -280, f = 71, scale = 0.77 }, -- legends16 forest (walk)
    { id = "m16_138", piece = "mt_battle.fern_a", x = 30, y = 0, z = -268, f = 137, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_139", piece = "mt_battle.fern_a", x = 47, y = 0, z = -276, f = 81, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_140", piece = "relic_forest.tall_plants", x = 42, y = 0, z = -273, f = 92, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_142", piece = "mt_battle.bush_e", x = 33, y = 0, z = -105, f = 129, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_144", piece = "mt_battle.fern_a", x = 29, y = 0, z = -52, f = 111, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_145", piece = "mt_battle.fern_cluster_b", x = 40, y = 0, z = -42, f = 111, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_146", piece = "mt_battle.fern_cluster_a", x = 17, y = 0, z = -22, f = 104, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_148", piece = "mt_battle.bush_e", x = 37, y = 0, z = 20, f = 161, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_149", piece = "relic_forest.tall_plants", x = 37, y = 0, z = 16, f = 54, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_152", piece = "mt_battle.bush_a", x = 31, y = 0, z = 36, f = 108, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_153", piece = "mt_battle.fern_cluster_b", x = 48, y = 0, z = 31, f = 157, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_154", piece = "relic_forest.tree_tall_d", x = 80, y = 0, z = -271, f = 28, scale = 0.87 }, -- legends16 forest (walk)
    { id = "m16_157", piece = "mt_battle.bush_e", x = 84, y = 0, z = -258, f = 168, scale = 1.12, solid = false }, -- legends16 forest (walk)
    { id = "m16_161", piece = "mt_battle.fern_cluster_a", x = 86, y = 0, z = -235, f = 76, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_162", piece = "mt_battle.fern_a", x = 59, y = 0, z = -231, f = 277, scale = 0.75, solid = false }, -- legends16 forest (walk)
    { id = "m16_163", piece = "mt_battle.bush_c", x = 76, y = 0, z = -220, f = 88, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_167", piece = "mt_battle.bush_a", x = 86, y = 0, z = -207, f = 291, scale = 0.81, solid = false }, -- legends16 forest (walk)
    { id = "m16_168", piece = "relic_forest.tree_pine_b", x = 80, y = 0, z = -142, f = 4, scale = 1.06 }, -- legends16 forest (walk)
    { id = "m16_170", piece = "mt_battle.bush_e", x = 84, y = 0, z = -157, f = 61, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_171", piece = "mt_battle.fern_cluster_b", x = 67, y = 0, z = -132, f = 107, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_174", piece = "mt_battle.bush_e", x = 60, y = 0, z = 89, f = 256, scale = 0.82, solid = false }, -- legends16 forest (walk)
    { id = "m16_175", piece = "mt_battle.leaf_plant", x = 74, y = 0, z = 86, f = 297, scale = 0.98, solid = false }, -- legends16 forest (walk)
    { id = "m16_178", piece = "relic_forest.tall_plants", x = 85, y = 0, z = 234, f = 241, scale = 1.15, solid = false }, -- legends16 forest (walk)
    { id = "m16_179", piece = "mt_battle.fern_a", x = 100, y = 0, z = 235, f = 29, scale = 0.72, solid = false }, -- legends16 forest (walk)
    { id = "m16_180", piece = "relic_forest.tree_tall_a", x = 135, y = 0, z = -232, f = 330, scale = 0.87 }, -- legends16 forest (walk)
    { id = "m16_182", piece = "mt_battle.bush_a", x = 150, y = 0, z = -231, f = 38, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_183", piece = "mt_battle.bush_e", x = 148, y = 0, z = -231, f = 21, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_184", piece = "relic_forest.tree_pine_a", x = 130, y = 0, z = -177, f = 326, scale = 1.19 }, -- legends16 forest (walk)
    { id = "m16_187", piece = "mt_battle.bush_e", x = 136, y = 0, z = -166, f = 79, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_189", piece = "relic_forest.tall_plants", x = 108, y = 0, z = -125, f = 52, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_193", piece = "relic_forest.tall_plants", x = 136, y = 0, z = 83, f = 240, scale = 0.78, solid = false }, -- legends16 forest (walk)
    { id = "m16_197", piece = "mt_battle.bush_a", x = 104, y = 0, z = 143, f = 168, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_201", piece = "relic_forest.tall_plants", x = 131, y = 0, z = 172, f = 226, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_202", piece = "relic_forest.tree_pine_d", x = 171, y = 0, z = -228, f = 62, scale = 0.89 }, -- legends16 forest (walk)
    { id = "m16_205", piece = "mt_battle.bush_a", x = 158, y = 0, z = -218, f = 344, scale = 0.73, solid = false }, -- legends16 forest (walk)
    { id = "m16_206", piece = "relic_forest.tree_pine_a", x = 167, y = 0, z = -188, f = 145, scale = 0.79 }, -- legends16 forest (walk)
    { id = "m16_209", piece = "mt_battle.fern_a", x = 179, y = 0, z = -177, f = 211, scale = 1.17, solid = false }, -- legends16 forest (walk)
    { id = "m16_210", piece = "mt_battle.fern_a", x = 169, y = 0, z = -176, f = 87, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_211", piece = "relic_forest.tall_plants", x = 175, y = 0, z = -177, f = 282, scale = 1.02, solid = false }, -- legends16 forest (walk)
    { id = "m16_214", piece = "relic_forest.tall_plants", x = 165, y = 0, z = -145, f = 280, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_217", piece = "mt_battle.leaf_plant", x = 164, y = 0, z = 48, f = 38, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_218", piece = "relic_forest.tall_plants", x = 185, y = 0, z = 48, f = 181, scale = 0.91, solid = false }, -- legends16 forest (walk)
    { id = "m16_222", piece = "mt_battle.bush_c", x = 155, y = 0, z = 84, f = 327, scale = 0.82, solid = false }, -- legends16 forest (walk)
    { id = "m16_223", piece = "mt_battle.bush_e", x = 181, y = 0, z = 88, f = 233, scale = 0.75, solid = false }, -- legends16 forest (walk)
    { id = "m16_224", piece = "mt_battle.fern_a", x = 187, y = 0, z = 92, f = 277, scale = 1.14, solid = false }, -- legends16 forest (walk)
    { id = "m16_227", piece = "relic_forest.tall_plants", x = 189, y = 0, z = 182, f = 153, scale = 1.15, solid = false }, -- legends16 forest (walk)
    { id = "m16_228", piece = "mt_battle.bush_e", x = 190, y = 0, z = 180, f = 177, scale = 0.74, solid = false }, -- legends16 forest (walk)
    { id = "m16_229", piece = "relic_forest.tall_plants", x = 191, y = 0, z = 168, f = 48, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_233", piece = "mt_battle.fern_a", x = 170, y = 0, z = 234, f = 189, scale = 1.19, solid = false }, -- legends16 forest (walk)
    { id = "m16_234", piece = "mt_battle.bush_c", x = 190, y = 0, z = 237, f = 340, scale = 1.06, solid = false }, -- legends16 forest (walk)
    { id = "m16_235", piece = "relic_forest.tree_pine_a", x = 227, y = 0, z = -138, f = 121, scale = 0.83 }, -- legends16 forest (walk)
    { id = "m16_237", piece = "mt_battle.bush_e", x = 215, y = 0, z = -131, f = 89, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_238", piece = "mt_battle.leaf_plant", x = 215, y = 0, z = -129, f = 241, scale = 0.90, solid = false }, -- legends16 forest (walk)
    { id = "m16_239", piece = "relic_forest.tall_plants", x = 235, y = 0, z = -130, f = 115, scale = 1.14, solid = false }, -- legends16 forest (walk)
    { id = "m16_240", piece = "relic_forest.tree_tall_c", x = 222, y = 0, z = -97, f = 34, scale = 1.03 }, -- legends16 forest (walk)
    { id = "m16_241", piece = "mt_battle.bush_e", x = 204, y = 0, z = -95, f = 74, scale = 0.92, solid = false }, -- legends16 forest (walk)
    { id = "m16_242", piece = "relic_forest.tree_pine_d", x = 214, y = 0, z = -37, f = 74, scale = 0.80 }, -- legends16 forest (walk)
    { id = "m16_244", piece = "mt_battle.fern_cluster_b", x = 204, y = 0, z = -47, f = 93, scale = 1.11, solid = false }, -- legends16 forest (walk)
    { id = "m16_245", piece = "mt_battle.bush_e", x = 209, y = 0, z = -52, f = 189, scale = 1.14, solid = false }, -- legends16 forest (walk)
    { id = "m16_246", piece = "relic_forest.tree_tall_b", x = 230, y = 0, z = -1, f = 0, scale = 0.87 }, -- legends16 forest (walk)
    { id = "m16_249", piece = "mt_battle.bush_e", x = 219, y = 0, z = 0, f = 199, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_250", piece = "mt_battle.fern_cluster_b", x = 247, y = 0, z = 2, f = 71, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_251", piece = "relic_forest.tree_tall_c", x = 221, y = 0, z = 90, f = 245, scale = 0.80 }, -- legends16 forest (walk)
    { id = "m16_253", piece = "mt_battle.fern_a", x = 205, y = 0, z = 96, f = 35, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_254", piece = "relic_forest.tree_pine_d", x = 215, y = 0, z = 188, f = 200, scale = 0.75 }, -- legends16 forest (walk)
    { id = "m16_257", piece = "relic_forest.tall_plants", x = 230, y = 0, z = 190, f = 112, scale = 1.03, solid = false }, -- legends16 forest (walk)
    { id = "m16_258", piece = "mt_battle.fern_a", x = 225, y = 0, z = 189, f = 48, scale = 1.16, solid = false }, -- legends16 forest (walk)
    { id = "m16_259", piece = "relic_forest.tree_pine_a", x = 223, y = 0, z = 238, f = 102, scale = 1.05 }, -- legends16 forest (walk)
    { id = "m16_261", piece = "mt_battle.bush_c", x = 223, y = 0, z = 225, f = 169, scale = 1.04, solid = false }, -- legends16 forest (walk)
    { id = "m16_262", piece = "mt_battle.bush_c", x = 222, y = 0, z = 253, f = 173, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_263", piece = "mt_battle.bush_a", x = 223, y = 0, z = 251, f = 334, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_264", piece = "original3.fallen_log", x = -160, y = 0, z = 160, f = 222, scale = 0.91 }, -- legends16 forest (walk)
    { id = "m16_265", piece = "relic_forest.rock_moss_a", x = -25, y = 0, z = -164, f = 276, scale = 0.66 }, -- legends16 forest (walk)
    { id = "m16_266", piece = "agate.root_knot", x = 166, y = 0, z = 20, f = 162, scale = 1.00, solid = false }, -- legends16 forest (walk)
    { id = "m16_267", piece = "mt_battle.bush_e", x = -251, y = 0, z = 44, f = 246, scale = 1.08, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_268", piece = "mt_battle.fern_cluster_a", x = -251, y = 0, z = 266, f = 122, scale = 0.95, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_269", piece = "mt_battle.bush_c", x = -175, y = 0, z = -282, f = 42, scale = 0.96, solid = false }, -- legends16 forest (walk)
    { id = "m16_270", piece = "mt_battle.fern_cluster_a", x = -173, y = 0, z = -232, f = 139, scale = 0.69, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_271", piece = "mt_battle.fern_cluster_b", x = -169, y = 0, z = -177, f = 195, scale = 0.60, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_272", piece = "mt_battle.fern_cluster_b", x = -164, y = 0, z = -81, f = 298, scale = 0.78, solid = false }, -- legends16 forest (walk) -- polishD
    { id = "m16_273", piece = "mt_battle.fern_a", x = -172, y = 0, z = 72, f = 56, scale = 0.74, solid = false }, -- legends16 forest (walk)
    { id = "m16_274", piece = "mt_battle.leaf_plant", x = -177, y = 0, z = 91, f = 110, scale = 0.99, solid = false }, -- legends16 forest (walk)
    { id = "m16_275", piece = "relic_forest.tall_plants", x = -155, y = 0, z = -64, f = 58, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_276", piece = "mt_battle.bush_a", x = -154, y = 0, z = 210, f = 10, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_277", piece = "relic_forest.tall_plants", x = -128, y = 0, z = -209, f = 169, scale = 1.10, solid = false }, -- legends16 forest (walk)
    { id = "m16_278", piece = "relic_forest.tall_plants", x = -130, y = 0, z = -200, f = 236, scale = 0.95, solid = false }, -- legends16 forest (walk)
    { id = "m16_279", piece = "mt_battle.leaf_plant", x = -141, y = 0, z = -32, f = 255, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_280", piece = "mt_battle.fern_cluster_a", x = -140, y = 0, z = 67, f = 322, scale = 0.64, solid = false }, -- legends16 forest (walk)
    { id = "m16_281", piece = "mt_battle.leaf_plant", x = -130, y = 0, z = 221, f = 67, scale = 0.94, solid = false }, -- legends16 forest (walk)
    { id = "m16_282", piece = "mt_battle.bush_c", x = -120, y = 0, z = -178, f = 242, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_283", piece = "mt_battle.bush_c", x = -112, y = 0, z = -68, f = 208, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_284", piece = "mt_battle.fern_cluster_a", x = -112, y = 0, z = 108, f = 104, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_285", piece = "mt_battle.bush_c", x = -107, y = 0, z = 161, f = 233, scale = 1.05, solid = false }, -- legends16 forest (walk)
    { id = "m16_286", piece = "mt_battle.bush_c", x = -82, y = 0, z = -328, f = 268, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_287", piece = "relic_forest.tall_plants", x = -92, y = 0, z = -257, f = 268, scale = 0.80, solid = false }, -- legends16 forest (walk)
    { id = "m16_288", piece = "mt_battle.bush_c", x = -82, y = 0, z = -122, f = 104, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_289", piece = "mt_battle.leaf_plant", x = -63, y = 0, z = 48, f = 10, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_290", piece = "mt_battle.bush_e", x = -75, y = 0, z = 200, f = 325, scale = 0.97, solid = false }, -- legends16 forest (walk)
    { id = "m16_291", piece = "mt_battle.bush_e", x = -50, y = 0, z = 54, f = 224, scale = 1.07, solid = false }, -- legends16 forest (walk)
    { id = "m16_292", piece = "mt_battle.bush_e", x = -24, y = 0, z = 183, f = 171, scale = 0.60, solid = false }, -- legends16 forest (walk)
    { id = "m16_293", piece = "mt_battle.leaf_plant", x = -9, y = 0, z = -173, f = 94, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_294", piece = "mt_battle.fern_a", x = -4, y = 0, z = -67, f = 46, scale = 0.86, solid = false }, -- legends16 forest (walk)
    { id = "m16_295", piece = "mt_battle.fern_a", x = 2, y = 0, z = 177, f = 210, scale = 1.02, solid = false }, -- legends16 forest (walk)
    { id = "m16_296", piece = "mt_battle.leaf_plant", x = 16, y = 0, z = -242, f = 296, scale = 1.01, solid = false }, -- legends16 forest (walk)
    { id = "m16_297", piece = "mt_battle.leaf_plant", x = 15, y = 0, z = -200, f = 2, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_298", piece = "mt_battle.bush_c", x = 22, y = 0, z = -143, f = 130, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_299", piece = "mt_battle.fern_cluster_a", x = 28, y = 0, z = 54, f = 74, scale = 0.65, solid = false }, -- legends16 forest (walk)
    { id = "m16_300", piece = "relic_forest.tall_plants", x = 14, y = 0, z = 77, f = 54, scale = 0.63, solid = false }, -- legends16 forest (walk)
    { id = "m16_301", piece = "mt_battle.bush_a", x = 34, y = 0, z = -11, f = 53, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_302", piece = "mt_battle.fern_cluster_a", x = 68, y = 0, z = -19, f = 9, scale = 0.63, solid = false }, -- legends16 forest (walk)
    { id = "m16_303", piece = "mt_battle.leaf_plant", x = 69, y = 0, z = 226, f = 204, scale = 1.08, solid = false }, -- legends16 forest (walk)
    { id = "m16_304", piece = "mt_battle.fern_cluster_b", x = 86, y = 0, z = -207, f = 33, scale = 0.71, solid = false }, -- legends16 forest (walk)
    { id = "m16_305", piece = "mt_battle.fern_cluster_b", x = 87, y = 0, z = 121, f = 54, scale = 0.65, solid = false }, -- legends16 forest (walk)
    { id = "m16_306", piece = "mt_battle.fern_a", x = 84, y = 0, z = 241, f = 197, scale = 0.77, solid = false }, -- legends16 forest (walk)
    { id = "m16_307", piece = "mt_battle.fern_cluster_b", x = 106, y = 0, z = 87, f = 253, scale = 0.82, solid = false }, -- legends16 forest (walk)
    { id = "m16_308", piece = "mt_battle.bush_c", x = 122, y = 0, z = -10, f = 23, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_309", piece = "mt_battle.fern_cluster_b", x = 148, y = 0, z = -146, f = 209, scale = 0.88, solid = false }, -- legends16 forest (walk)
    { id = "m16_310", piece = "mt_battle.fern_cluster_b", x = 144, y = 0, z = -10, f = 186, scale = 0.93, solid = false }, -- legends16 forest (walk)
    { id = "m16_311", piece = "mt_battle.leaf_plant", x = 181, y = 0, z = 32, f = 336, scale = 0.79, solid = false }, -- legends16 forest (walk)
    { id = "m16_312", piece = "mt_battle.fern_cluster_b", x = 166, y = 0, z = 166, f = 303, scale = 1.09, solid = false }, -- legends16 forest (walk)
    { id = "m16_313", piece = "relic_forest.tall_plants", x = 200, y = 0, z = 46, f = 274, scale = 0.70, solid = false }, -- legends16 forest (walk)
    { id = "m16_314", piece = "mt_battle.bush_c", x = 189, y = 0, z = 100, f = 47, scale = 0.84, solid = false }, -- legends16 forest (walk)
    { id = "m16_315", piece = "mt_battle.bush_a", x = 202, y = 0, z = 157, f = 65, scale = 0.98, solid = false }, -- legends16 forest (walk)
    { id = "m16_316", piece = "mt_battle.bush_e", x = 197, y = 0, z = 270, f = 307, scale = 0.71, solid = false }, -- legends16 forest (walk)
    { id = "m16_317", piece = "mt_battle.leaf_plant", x = 225, y = 0, z = -192, f = 220, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_318", piece = "mt_battle.bush_c", x = 226, y = 0, z = -60, f = 357, scale = 0.77, solid = false }, -- legends16 forest (walk)
    { id = "m16_319", piece = "mt_battle.fern_cluster_a", x = 213, y = 0, z = 0, f = 159, scale = 0.68, solid = false }, -- legends16 forest (walk)
    { id = "m16_320", piece = "mt_battle.bush_c", x = 212, y = 0, z = 77, f = 301, scale = 0.86, solid = false }, -- legends16 forest (walk)
    { id = "m16_321", piece = "mt_battle.fern_cluster_a", x = 240, y = 0, z = -82, f = 356, scale = 0.83, solid = false }, -- legends16 forest (walk)
    { id = "m16_322", piece = "mt_battle.fern_cluster_b", x = 240, y = 0, z = -33, f = 55, scale = 0.67, solid = false }, -- legends16 forest (walk)
    { id = "m16_323", piece = "relic_forest.tall_plants", x = 240, y = 0, z = 13, f = 155, scale = 0.87, solid = false }, -- legends16 forest (walk)
    { id = "m16_324", piece = "relic_forest.tall_plants", x = 235, y = 0, z = 27, f = 154, scale = 0.76, solid = false }, -- legends16 forest (walk)
    { id = "m16_325", piece = "mt_battle.fern_cluster_a", x = 233, y = 0, z = 44, f = 186, scale = 0.86, solid = false }, -- legends16 forest (walk)
    { id = "m16_326", piece = "mt_battle.fern_a", x = 245, y = 0, z = 197, f = 24, scale = 0.60, solid = false }, -- legends16 forest (walk)
    -- legends16: more pines where they cannot stand between the play camera (south of Wes) and the walk (lua16/addtrees.lua)
    { id = "t16_1", piece = "relic_forest.tree_tall_d", x = -254, y = 0, z = -247, f = 195, scale = 0.84 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_2", piece = "relic_forest.tree_tall_c", x = -245, y = 0, z = -124, f = 162, scale = 0.92 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_3", piece = "relic_forest.tree_pine_b", x = -242, y = 0, z = -89, f = 194, scale = 0.82 }, -- legends16 forest (camera-clear)
    { id = "t16_4", piece = "relic_forest.tree_tall_b", x = -251, y = 0, z = 127, f = 84, scale = 0.82 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_5", piece = "relic_forest.tree_tall_c", x = -172, y = 0, z = -241, f = 95, scale = 1.06 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_6", piece = "relic_forest.tree_tall_d", x = -169, y = 0, z = -177, f = 125, scale = 1.08 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_7", piece = "relic_forest.tree_tall_d", x = -173, y = 0, z = -132, f = 344, scale = 0.86 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_8", piece = "relic_forest.tree_tall_b", x = -161, y = 0, z = -90, f = 97, scale = 1.16 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_9", piece = "relic_forest.tree_pine_a", x = -179, y = 0, z = -57, f = 135, scale = 1.02 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_10", piece = "relic_forest.tree_pine_d", x = -171, y = 0, z = -19, f = 46, scale = 1.09 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_11", piece = "relic_forest.tree_tall_c", x = -164, y = 0, z = 19, f = 356, scale = 0.92 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_12", piece = "relic_forest.tree_pine_b", x = -162, y = 0, z = 56, f = 121, scale = 0.99 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_13", piece = "relic_forest.tree_tall_a", x = -166, y = 0, z = 107, f = 192, scale = 0.76 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_14", piece = "relic_forest.tree_pine_b", x = -242, y = 0, z = 140, f = 156, scale = 1.01 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_15", piece = "relic_forest.tree_tall_a", x = -245, y = 0, z = 169, f = 222, scale = 0.98 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_16", piece = "relic_forest.tree_tall_d", x = -241, y = 0, z = 219, f = 3, scale = 0.83 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_17", piece = "relic_forest.tree_pine_b", x = -166, y = 0, z = 250, f = 192, scale = 1.11 }, -- legends16 forest (camera-clear) -- polishD
    { id = "t16_18", piece = "relic_forest.tree_tall_b", x = -166, y = 0, z = -252, f = 133, scale = 1.00 }, -- legends16 forest (camera-clear)
    { id = "t16_19", piece = "relic_forest.tree_tall_b", x = -164, y = 0, z = -16, f = 282, scale = 0.98 }, -- legends16 forest (camera-clear)
    { id = "t16_20", piece = "relic_forest.tree_tall_d", x = -173, y = 0, z = 13, f = 153, scale = 0.88 }, -- legends16 forest (camera-clear)
    { id = "t16_21", piece = "relic_forest.tree_pine_b", x = -164, y = 0, z = 129, f = 73, scale = 1.03 }, -- legends16 forest (camera-clear)
    { id = "t16_22", piece = "relic_forest.tree_tall_c", x = -155, y = 0, z = 248, f = 256, scale = 0.86 }, -- legends16 forest (camera-clear)
    { id = "t16_23", piece = "relic_forest.tree_tall_d", x = -124, y = 0, z = -327, f = 21, scale = 1.15 }, -- legends16 forest (camera-clear)
    { id = "t16_24", piece = "relic_forest.tree_pine_d", x = -126, y = 0, z = -277, f = 97, scale = 0.90 }, -- legends16 forest (camera-clear)
    { id = "t16_25", piece = "relic_forest.tree_tall_c", x = -118, y = 0, z = -49, f = 41, scale = 0.86 }, -- legends16 forest (camera-clear)
    { id = "t16_26", piece = "relic_forest.tree_pine_d", x = -118, y = 0, z = -18, f = 146, scale = 0.83 }, -- legends16 forest (camera-clear)
    { id = "t16_27", piece = "relic_forest.tree_pine_b", x = -127, y = 0, z = 29, f = 290, scale = 1.20 }, -- legends16 forest (camera-clear)
    { id = "t16_28", piece = "relic_forest.tree_tall_a", x = -92, y = 0, z = -290, f = 0, scale = 1.15 }, -- legends16 forest (camera-clear)
    { id = "t16_29", piece = "relic_forest.tree_tall_b", x = -47, y = 0, z = -246, f = 288, scale = 1.02 }, -- legends16 forest (camera-clear)
    { id = "t16_30", piece = "relic_forest.tree_tall_b", x = -42, y = 0, z = 15, f = 332, scale = 1.02 }, -- legends16 forest (camera-clear)
    { id = "t16_31", piece = "relic_forest.tree_pine_a", x = -3, y = 0, z = 19, f = 303, scale = 1.09 }, -- legends16 forest (camera-clear)
    { id = "t16_32", piece = "relic_forest.tree_pine_a", x = 23, y = 0, z = 20, f = 237, scale = 1.02 }, -- legends16 forest (camera-clear)
    { id = "t16_33", piece = "relic_forest.tree_pine_a", x = 96, y = 0, z = -240, f = 179, scale = 1.18 }, -- legends16 forest (camera-clear)
    { id = "t16_34", piece = "relic_forest.tree_pine_b", x = 104, y = 0, z = -201, f = 83, scale = 0.86 }, -- legends16 forest (camera-clear)
    { id = "t16_35", piece = "relic_forest.tree_tall_c", x = 100, y = 0, z = -162, f = 175, scale = 0.85 }, -- legends16 forest (camera-clear)
    { id = "t16_36", piece = "relic_forest.tree_pine_d", x = 105, y = 0, z = -134, f = 108, scale = 1.06 }, -- legends16 forest (camera-clear)
    { id = "t16_37", piece = "relic_forest.tree_tall_d", x = 110, y = 0, z = -99, f = 152, scale = 1.14 }, -- legends16 forest (camera-clear)
    { id = "t16_38", piece = "relic_forest.tree_pine_c", x = 105, y = 0, z = 245, f = 304, scale = 1.09 }, -- legends16 forest (camera-clear)
    { id = "t16_39", piece = "relic_forest.tree_pine_c", x = 143, y = 0, z = -202, f = 169, scale = 1.16 }, -- legends16 forest (camera-clear)
    { id = "t16_40", piece = "relic_forest.tree_tall_a", x = 187, y = 0, z = -208, f = 165, scale = 1.10 }, -- legends16 forest (camera-clear)
    { id = "t16_41", piece = "relic_forest.tree_tall_a", x = 186, y = 0, z = -139, f = 272, scale = 0.90 }, -- legends16 forest (camera-clear)
    { id = "t16_42", piece = "relic_forest.tree_pine_b", x = 218, y = 0, z = 28, f = 31, scale = 1.02 }, -- legends16 forest (camera-clear)
    { id = "t16_43", piece = "relic_forest.tree_tall_c", x = 223, y = 0, z = 138, f = 298, scale = 1.00 }, -- legends16 forest (camera-clear)
    -- legends17: the leaf cover back - canopies, boughs, the dropped pines, an edge ring (legends/CanopyFade thins any in the camera's way)
    { id = "m16_2", piece = "relic_forest.canopy_b", x = -231, y = 75, z = 12, f = 177, scale = 1.08, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_5", piece = "relic_forest.bough_a", x = -189, y = 41, z = -315, f = 141, scale = 1.09, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_8", piece = "relic_forest.bough_a", x = -192, y = 41, z = -271, f = 267, scale = 0.81, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_13", piece = "relic_forest.canopy_b", x = -149, y = 98, z = -316, f = 323, scale = 1.01, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_14", piece = "relic_forest.bough_a", x = -145, y = 39, z = -320, f = 178, scale = 0.87, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_22", piece = "relic_forest.canopy_b", x = -140, y = 108, z = -184, f = 314, scale = 1.40, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_26", piece = "relic_forest.canopy_b", x = -143, y = 88, z = -126, f = 55, scale = 1.05, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_29", piece = "relic_forest.canopy_b", x = -134, y = 73, z = -75, f = 296, scale = 1.20, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_34", piece = "relic_forest.canopy_b", x = -151, y = 90, z = -53, f = 187, scale = 1.40, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_38", piece = "relic_forest.canopy_b", x = -144, y = 95, z = 52, f = 148, scale = 1.37, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_42", piece = "relic_forest.tree_pine_d", x = -138, y = 0, z = 195, f = 237, scale = 1.13 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_43", piece = "relic_forest.bough_a", x = -138, y = 44, z = 194, f = 138, scale = 1.04, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_45", piece = "relic_forest.tree_tall_d", x = -150, y = 0, z = 232, f = 198, scale = 0.95 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_48", piece = "relic_forest.bough_a", x = -103, y = 45, z = -332, f = 71, scale = 1.05, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_51", piece = "relic_forest.tree_tall_b", x = -92, y = 0, z = -173, f = 64, scale = 1.11 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_52", piece = "relic_forest.canopy_b", x = -98, y = 107, z = -175, f = 52, scale = 1.43, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_53", piece = "relic_forest.bough_a", x = -90, y = 46, z = -168, f = 180, scale = 0.91, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_56", piece = "relic_forest.tree_pine_a", x = -95, y = 0, z = -129, f = 168, scale = 0.82 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_59", piece = "relic_forest.tree_tall_d", x = -104, y = 0, z = -93, f = 76, scale = 0.76 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_60", piece = "relic_forest.canopy_b", x = -102, y = 105, z = -93, f = 130, scale = 1.37, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_64", piece = "relic_forest.canopy_a", x = -109, y = 87, z = 19, f = 188, scale = 1.20, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_65", piece = "relic_forest.bough_a", x = -116, y = 40, z = 6, f = 119, scale = 0.82, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_68", piece = "relic_forest.canopy_b", x = -119, y = 92, z = 126, f = 8, scale = 1.38, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_72", piece = "relic_forest.tree_pine_c", x = -103, y = 0, z = 179, f = 61, scale = 0.90 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_76", piece = "relic_forest.tree_pine_a", x = -94, y = 0, z = 228, f = 206, scale = 1.04 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_77", piece = "relic_forest.canopy_a", x = -99, y = 85, z = 222, f = 166, scale = 1.44, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_82", piece = "relic_forest.canopy_a", x = -56, y = 85, z = -328, f = 226, scale = 1.24, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_86", piece = "relic_forest.canopy_a", x = -47, y = 103, z = -283, f = 344, scale = 1.03, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_90", piece = "relic_forest.tree_tall_d", x = -56, y = 0, z = -140, f = 267, scale = 1.03 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_91", piece = "relic_forest.canopy_a", x = -53, y = 72, z = -144, f = 181, scale = 1.35, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_92", piece = "relic_forest.bough_a", x = -60, y = 35, z = -138, f = 0, scale = 0.85, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_95", piece = "relic_forest.bough_a", x = -55, y = 42, z = 41, f = 7, scale = 1.03, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_97", piece = "relic_forest.tree_tall_b", x = -62, y = 0, z = 139, f = 35, scale = 1.11 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_98", piece = "relic_forest.canopy_a", x = -69, y = 94, z = 140, f = 243, scale = 1.42, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_99", piece = "relic_forest.bough_a", x = -56, y = 45, z = 139, f = 289, scale = 0.81, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_101", piece = "relic_forest.tree_pine_b", x = -53, y = 0, z = 186, f = 257, scale = 1.11 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_102", piece = "relic_forest.canopy_a", x = -62, y = 89, z = 182, f = 283, scale = 1.18, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_105", piece = "relic_forest.canopy_a", x = -16, y = 83, z = -309, f = 135, scale = 1.25, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_108", piece = "relic_forest.canopy_b", x = -4, y = 99, z = -270, f = 41, scale = 1.09, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_111", piece = "relic_forest.canopy_b", x = -9, y = 107, z = -226, f = 1, scale = 1.31, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_115", piece = "relic_forest.tree_pine_b", x = -10, y = 0, z = -83, f = 293, scale = 0.89 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_116", piece = "relic_forest.canopy_b", x = -13, y = 87, z = -86, f = 345, scale = 1.20, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_117", piece = "relic_forest.bough_a", x = -10, y = 34, z = -90, f = 86, scale = 0.98, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_119", piece = "relic_forest.tree_tall_b", x = -19, y = 0, z = -37, f = 347, scale = 0.80 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_120", piece = "relic_forest.canopy_a", x = -20, y = 99, z = -28, f = 22, scale = 1.31, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_121", piece = "relic_forest.bough_a", x = -12, y = 42, z = -30, f = 271, scale = 0.80, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_123", piece = "relic_forest.tree_pine_c", x = -16, y = 0, z = 2, f = 25, scale = 1.10 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_124", piece = "relic_forest.canopy_a", x = -22, y = 88, z = 10, f = 273, scale = 1.49, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_127", piece = "relic_forest.canopy_b", x = -8, y = 76, z = 37, f = 88, scale = 1.31, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_130", piece = "relic_forest.tree_tall_c", x = -12, y = 0, z = 145, f = 240, scale = 0.85 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_134", piece = "relic_forest.bough_a", x = 40, y = 45, z = -308, f = 99, scale = 1.07, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_136", piece = "relic_forest.canopy_b", x = 36, y = 74, z = -282, f = 122, scale = 1.01, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_137", piece = "relic_forest.bough_a", x = 22, y = 38, z = -282, f = 124, scale = 1.10, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_141", piece = "relic_forest.tree_pine_c", x = 41, y = 0, z = -93, f = 307, scale = 0.79 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_143", piece = "relic_forest.tree_tall_b", x = 27, y = 0, z = -37, f = 181, scale = 0.96 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_147", piece = "relic_forest.tree_tall_a", x = 39, y = 0, z = 4, f = 203, scale = 1.14 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_150", piece = "relic_forest.tree_tall_d", x = 44, y = 0, z = 43, f = 79, scale = 1.05 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_151", piece = "relic_forest.canopy_a", x = 53, y = 83, z = 39, f = 113, scale = 1.42, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_155", piece = "relic_forest.canopy_b", x = 88, y = 91, z = -261, f = 112, scale = 1.24, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_156", piece = "relic_forest.bough_a", x = 78, y = 47, z = -275, f = 265, scale = 0.92, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_159", piece = "relic_forest.canopy_b", x = 73, y = 94, z = -235, f = 20, scale = 1.44, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_160", piece = "relic_forest.bough_a", x = 78, y = 43, z = -241, f = 98, scale = 0.81, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_165", piece = "relic_forest.canopy_a", x = 78, y = 94, z = -189, f = 243, scale = 1.23, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_166", piece = "relic_forest.bough_a", x = 84, y = 39, z = -183, f = 205, scale = 1.05, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_169", piece = "relic_forest.canopy_a", x = 71, y = 95, z = -135, f = 252, scale = 1.09, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_172", piece = "relic_forest.tree_pine_a", x = 75, y = 0, z = 97, f = 319, scale = 0.92 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_173", piece = "relic_forest.canopy_a", x = 82, y = 81, z = 98, f = 68, scale = 1.23, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_176", piece = "relic_forest.tree_tall_c", x = 89, y = 0, z = 223, f = 44, scale = 0.79 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_177", piece = "relic_forest.bough_a", x = 85, y = 36, z = 222, f = 214, scale = 1.06, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_181", piece = "relic_forest.bough_a", x = 143, y = 34, z = -232, f = 188, scale = 1.03, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_185", piece = "relic_forest.canopy_a", x = 123, y = 103, z = -183, f = 13, scale = 1.50, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_186", piece = "relic_forest.bough_a", x = 134, y = 46, z = -169, f = 294, scale = 1.00, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_191", piece = "relic_forest.canopy_a", x = 135, y = 83, z = 104, f = 193, scale = 1.42, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_192", piece = "relic_forest.bough_a", x = 129, y = 43, z = 103, f = 202, scale = 0.96, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_195", piece = "relic_forest.canopy_a", x = 125, y = 102, z = 134, f = 335, scale = 1.12, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_196", piece = "relic_forest.bough_a", x = 113, y = 37, z = 141, f = 141, scale = 0.90, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_198", piece = "relic_forest.tree_pine_b", x = 121, y = 0, z = 181, f = 300, scale = 0.96 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_199", piece = "relic_forest.canopy_a", x = 120, y = 84, z = 189, f = 128, scale = 1.01, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_200", piece = "relic_forest.bough_a", x = 117, y = 34, z = 176, f = 86, scale = 0.82, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_203", piece = "relic_forest.canopy_a", x = 174, y = 90, z = -233, f = 69, scale = 1.41, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_204", piece = "relic_forest.bough_a", x = 172, y = 42, z = -232, f = 22, scale = 0.89, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_207", piece = "relic_forest.canopy_b", x = 170, y = 106, z = -184, f = 335, scale = 1.00, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_208", piece = "relic_forest.bough_a", x = 172, y = 34, z = -193, f = 178, scale = 1.00, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_213", piece = "relic_forest.canopy_b", x = 181, y = 94, z = -129, f = 56, scale = 1.26, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_215", piece = "relic_forest.tree_pine_d", x = 179, y = 0, z = 58, f = 231, scale = 1.09 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_216", piece = "relic_forest.canopy_a", x = 179, y = 100, z = 56, f = 104, scale = 1.11, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_220", piece = "relic_forest.canopy_b", x = 180, y = 92, z = 84, f = 17, scale = 1.38, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_221", piece = "relic_forest.bough_a", x = 175, y = 34, z = 88, f = 92, scale = 0.82, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_225", piece = "relic_forest.tree_pine_c", x = 179, y = 0, z = 179, f = 187, scale = 1.14 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_226", piece = "relic_forest.canopy_a", x = 187, y = 79, z = 172, f = 323, scale = 1.23, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_230", piece = "relic_forest.tree_tall_a", x = 181, y = 0, z = 223, f = 209, scale = 1.09 }, -- legends17 tree back (fades in the camera's way)
    { id = "m16_231", piece = "relic_forest.canopy_b", x = 177, y = 84, z = 233, f = 224, scale = 1.14, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_232", piece = "relic_forest.bough_a", x = 185, y = 44, z = 223, f = 257, scale = 1.03, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_236", piece = "relic_forest.canopy_a", x = 226, y = 70, z = -146, f = 341, scale = 1.48, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_243", piece = "relic_forest.bough_a", x = 222, y = 43, z = -29, f = 13, scale = 0.81, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_247", piece = "relic_forest.canopy_b", x = 221, y = 100, z = -7, f = 158, scale = 1.11, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_248", piece = "relic_forest.bough_a", x = 226, y = 48, z = 3, f = 350, scale = 0.96, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_252", piece = "relic_forest.bough_a", x = 221, y = 43, z = 93, f = 72, scale = 0.95, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_255", piece = "relic_forest.canopy_a", x = 222, y = 85, z = 182, f = 204, scale = 1.32, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_256", piece = "relic_forest.bough_a", x = 218, y = 35, z = 191, f = 132, scale = 0.96, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "m16_260", piece = "relic_forest.canopy_a", x = 213, y = 108, z = 228, f = 146, scale = 1.15, solid = false }, -- legends17 canopy back (fades in the camera's way)
    { id = "c17_1", piece = "relic_forest.canopy_a", x = -256, y = 73, z = 29, f = 61, scale = 1.60, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_2", piece = "relic_forest.canopy_b", x = -210, y = 87, z = -333, f = 257, scale = 1.37, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_3", piece = "relic_forest.canopy_b", x = -223, y = 73, z = -291, f = 57, scale = 1.68, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_4", piece = "relic_forest.bough_a", x = -215, y = 39, z = -287, f = 237, scale = 0.93, solid = false }, -- legends17 edge bough
    { id = "c17_5", piece = "relic_forest.canopy_a", x = -253, y = 78, z = -255, f = 299, scale = 1.41, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_6", piece = "relic_forest.canopy_a", x = -252, y = 86, z = -222, f = 198, scale = 1.66, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_7", piece = "relic_forest.bough_a", x = -178, y = 37, z = -218, f = 127, scale = 1.10, solid = false }, -- legends17 edge bough -- polishD
    { id = "c17_8", piece = "relic_forest.canopy_b", x = -254, y = 83, z = -161, f = 249, scale = 1.69, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_9", piece = "relic_forest.bough_a", x = -254, y = 43, z = -161, f = 284, scale = 1.12, solid = false }, -- legends17 edge bough -- polishD
    { id = "c17_10", piece = "relic_forest.canopy_a", x = -243, y = 75, z = -139, f = 18, scale = 1.36, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_11", piece = "relic_forest.canopy_b", x = -250, y = 69, z = -87, f = 277, scale = 1.73, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_12", piece = "relic_forest.bough_a", x = -250, y = 43, z = -87, f = 136, scale = 0.97, solid = false }, -- legends17 edge bough -- polishD
    { id = "c17_13", piece = "relic_forest.canopy_b", x = -247, y = 74, z = -59, f = 81, scale = 1.39, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_14", piece = "relic_forest.canopy_b", x = -249, y = 71, z = -3, f = 42, scale = 1.32, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_15", piece = "relic_forest.canopy_a", x = -251, y = 73, z = 37, f = 117, scale = 1.67, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_16", piece = "relic_forest.bough_a", x = -251, y = 40, z = 34, f = 206, scale = 1.10, solid = false }, -- legends17 edge bough -- polishD
    { id = "c17_17", piece = "relic_forest.canopy_b", x = -237, y = 88, z = 73, f = 353, scale = 1.40, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_18", piece = "relic_forest.canopy_a", x = -251, y = 64, z = 95, f = 310, scale = 1.32, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_19", piece = "relic_forest.canopy_b", x = -241, y = 70, z = 159, f = 188, scale = 1.64, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_20", piece = "relic_forest.canopy_a", x = -245, y = 86, z = 190, f = 95, scale = 1.76, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_21", piece = "relic_forest.canopy_a", x = -251, y = 82, z = 233, f = 42, scale = 1.43, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_22", piece = "relic_forest.bough_a", x = -251, y = 44, z = 233, f = 72, scale = 0.93, solid = false }, -- legends17 edge bough -- polishD
    { id = "c17_23", piece = "relic_forest.canopy_b", x = -247, y = 69, z = 274, f = 348, scale = 1.52, solid = false }, -- legends17 edge canopy (leaf cover round the frame) -- polishD
    { id = "c17_24", piece = "relic_forest.canopy_a", x = -176, y = 78, z = -352, f = 258, scale = 1.36, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_25", piece = "relic_forest.canopy_a", x = -186, y = 74, z = -305, f = 79, scale = 1.77, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_26", piece = "relic_forest.canopy_b", x = -141, y = 64, z = -335, f = 320, scale = 1.60, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_27", piece = "relic_forest.bough_a", x = -137, y = 37, z = -327, f = 72, scale = 0.99, solid = false }, -- legends17 edge bough
    { id = "c17_28", piece = "relic_forest.canopy_b", x = -115, y = 72, z = -80, f = 165, scale = 1.57, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_29", piece = "relic_forest.canopy_a", x = -118, y = 79, z = -40, f = 266, scale = 1.74, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_30", piece = "relic_forest.canopy_a", x = -122, y = 66, z = -14, f = 25, scale = 1.59, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_31", piece = "relic_forest.canopy_b", x = -110, y = 65, z = 23, f = 108, scale = 1.78, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_32", piece = "relic_forest.canopy_b", x = -123, y = 58, z = 67, f = 39, scale = 1.50, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_33", piece = "relic_forest.canopy_a", x = -112, y = 69, z = 106, f = 133, scale = 1.54, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_34", piece = "relic_forest.canopy_b", x = -112, y = 65, z = 131, f = 359, scale = 1.37, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_35", piece = "relic_forest.canopy_b", x = -89, y = 65, z = -333, f = 130, scale = 1.39, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_36", piece = "relic_forest.bough_a", x = -92, y = 47, z = -325, f = 358, scale = 1.19, solid = false }, -- legends17 edge bough
    { id = "c17_37", piece = "relic_forest.canopy_a", x = -89, y = 78, z = -119, f = 187, scale = 1.60, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_38", piece = "relic_forest.bough_a", x = -94, y = 48, z = -124, f = 169, scale = 1.02, solid = false }, -- legends17 edge bough
    { id = "c17_39", piece = "relic_forest.canopy_a", x = -52, y = 80, z = -343, f = 6, scale = 1.61, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_40", piece = "relic_forest.canopy_b", x = -52, y = 84, z = -112, f = 181, scale = 1.35, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_41", piece = "relic_forest.bough_a", x = -46, y = 42, z = -117, f = 260, scale = 1.20, solid = false }, -- legends17 edge bough
    { id = "c17_42", piece = "relic_forest.canopy_b", x = -61, y = 62, z = -83, f = 243, scale = 1.47, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_43", piece = "relic_forest.bough_a", x = -55, y = 48, z = -88, f = 81, scale = 1.15, solid = false }, -- legends17 edge bough
    { id = "c17_44", piece = "relic_forest.canopy_a", x = -69, y = 67, z = 75, f = 306, scale = 1.53, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_45", piece = "relic_forest.bough_a", x = -61, y = 37, z = 75, f = 122, scale = 1.11, solid = false }, -- legends17 edge bough
    { id = "c17_46", piece = "relic_forest.canopy_b", x = -55, y = 70, z = 106, f = 293, scale = 1.42, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_47", piece = "relic_forest.canopy_a", x = -9, y = 76, z = -297, f = 318, scale = 1.78, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_48", piece = "relic_forest.canopy_a", x = -32, y = 78, z = -54, f = 78, scale = 1.62, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_49", piece = "relic_forest.canopy_a", x = -25, y = 80, z = -14, f = 348, scale = 1.76, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_50", piece = "relic_forest.canopy_b", x = -31, y = 86, z = 19, f = 190, scale = 1.49, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_51", piece = "relic_forest.bough_a", x = -23, y = 39, z = 23, f = 242, scale = 0.90, solid = false }, -- legends17 edge bough
    { id = "c17_52", piece = "relic_forest.canopy_a", x = 45, y = 61, z = -299, f = 41, scale = 1.50, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_53", piece = "relic_forest.bough_a", x = 40, y = 47, z = -293, f = 340, scale = 1.12, solid = false }, -- legends17 edge bough
    { id = "c17_54", piece = "relic_forest.canopy_b", x = 67, y = 75, z = -259, f = 211, scale = 1.75, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_55", piece = "relic_forest.bough_a", x = 64, y = 41, z = -251, f = 48, scale = 1.00, solid = false }, -- legends17 edge bough
    { id = "c17_56", piece = "relic_forest.canopy_b", x = 84, y = 75, z = 229, f = 102, scale = 1.62, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_57", piece = "relic_forest.bough_a", x = 76, y = 43, z = 229, f = 265, scale = 1.19, solid = false }, -- legends17 edge bough
    { id = "c17_58", piece = "relic_forest.canopy_b", x = 79, y = 72, z = 277, f = 56, scale = 1.49, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_59", piece = "relic_forest.canopy_b", x = 116, y = 74, z = -261, f = 129, scale = 1.54, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_60", piece = "relic_forest.canopy_a", x = 115, y = 77, z = 198, f = 183, scale = 1.34, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_61", piece = "relic_forest.canopy_a", x = 118, y = 80, z = 238, f = 65, scale = 1.47, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_62", piece = "relic_forest.canopy_a", x = 118, y = 62, z = 269, f = 223, scale = 1.51, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_63", piece = "relic_forest.bough_a", x = 111, y = 39, z = 266, f = 74, scale = 1.15, solid = false }, -- legends17 edge bough
    { id = "c17_64", piece = "relic_forest.canopy_b", x = 156, y = 59, z = -229, f = 180, scale = 1.55, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_65", piece = "relic_forest.canopy_b", x = 141, y = 87, z = 208, f = 150, scale = 1.63, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_66", piece = "relic_forest.canopy_a", x = 138, y = 65, z = 235, f = 189, scale = 1.68, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_67", piece = "relic_forest.canopy_a", x = 195, y = 76, z = -229, f = 128, scale = 1.39, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_68", piece = "relic_forest.bough_a", x = 192, y = 41, z = -221, f = 181, scale = 0.90, solid = false }, -- legends17 edge bough
    { id = "c17_69", piece = "relic_forest.canopy_b", x = 206, y = 74, z = -185, f = 254, scale = 1.46, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_70", piece = "relic_forest.canopy_a", x = 212, y = 62, z = 105, f = 295, scale = 1.62, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_71", piece = "relic_forest.canopy_a", x = 189, y = 76, z = 250, f = 265, scale = 1.78, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_72", piece = "relic_forest.canopy_a", x = 200, y = 61, z = 287, f = 141, scale = 1.31, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_73", piece = "relic_forest.canopy_a", x = 238, y = 72, z = -186, f = 229, scale = 1.42, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_74", piece = "relic_forest.canopy_b", x = 252, y = 63, z = -123, f = 77, scale = 1.45, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_75", piece = "relic_forest.canopy_a", x = 242, y = 58, z = -96, f = 32, scale = 1.76, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_76", piece = "relic_forest.canopy_a", x = 249, y = 71, z = -44, f = 71, scale = 1.44, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_77", piece = "relic_forest.canopy_b", x = 239, y = 74, z = -14, f = 317, scale = 1.67, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_78", piece = "relic_forest.bough_a", x = 231, y = 46, z = -14, f = 268, scale = 1.18, solid = false }, -- legends17 edge bough
    { id = "c17_79", piece = "relic_forest.canopy_b", x = 244, y = 65, z = 26, f = 248, scale = 1.44, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_80", piece = "relic_forest.canopy_b", x = 243, y = 81, z = 75, f = 73, scale = 1.69, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_81", piece = "relic_forest.bough_a", x = 238, y = 38, z = 70, f = 222, scale = 0.96, solid = false }, -- legends17 edge bough
    { id = "c17_82", piece = "relic_forest.canopy_b", x = 234, y = 59, z = 153, f = 95, scale = 1.78, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_83", piece = "relic_forest.bough_a", x = 227, y = 40, z = 157, f = 206, scale = 0.95, solid = false }, -- legends17 edge bough
    { id = "c17_84", piece = "relic_forest.canopy_b", x = 243, y = 87, z = 196, f = 271, scale = 1.73, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
    { id = "c17_85", piece = "relic_forest.canopy_a", x = 235, y = 79, z = 229, f = 329, scale = 1.31, solid = false }, -- legends17 edge canopy (leaf cover round the frame)
  },
  doors = {},
  zones = {
    { id = "e10_meadow", x = -40, y = 0, z = 150, w = 80, d = 80, h = 30, table = "dex_post.greenage_meadow", night = "dex_post.greenage_night", rate = 0.04 },
    { id = "e10_forest", x = 190, y = 0, z = 200, w = 60, d = 80, h = 30, table = "dex_post.greenage_forest", night = "dex_post.greenage_night", rate = 0.04 },
  },
  finds = {
    { id = "e10_find_bank", x = -150, y = 0, z = 10, item = 109, n = 1 },                  -- STAR PIECE on the river bank (a stone from the hills)
    { id = "e10_find_hut", x = 200, y = 0, z = -120, item = 33, n = 2, hidden = true },     -- REVIVAL HERB x2 behind the moss house (hidden)
  },
}
