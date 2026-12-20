-- COLOSSEUM+ LEGENDS round 9 room "plus:i5_vista": the HIGHMESA OVERLOOK - the old valley trail's end, a high shelf of
-- grass above Mt. Battle (COLOSSEUM_PLUS.md 9 #8, chapter I5 "Valley Echoes"). In from ECHO RIDGE's saddle (plus:i5_ridge).
-- A NEW outdoor layout (hm/HmGround `canyon`, its rim kept LOW - `wallH` 24 - so the shelf reads as a mountain top with
-- the sky and the far country beyond it, not a pit) ASSEMBLED IN THE ORRE LOOK BY REFERENCE: the plaza's turf, Mt. Battle's
-- dust for the trail, the valley rock for the lip; the disc's Mt. Battle bushes / ferns, the Relic Forest's pines and moss
-- rocks; beyond the low lip, open sky and haze (the HIGHMESA is named at the cairn).
-- The way: up onto the shelf -> CIPHER SURVEYOR KETT across the path (the third trail battle; a 3.7 RE-ISSUE holder) ->
-- CAIRN 3 at the shelf's north edge (the third echo, the view) -> east, the old SPRING (real water with banks) where the
-- shining PHANPY drinks: the BOND encounter (plus/light/LightBond); Tobin's last logbook page (SQ30) by the west pines.
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }  -- the valley meadow grass (Agate's, as the Day-Care hillside: it tiles without the plaza turf's seams)
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local VALLEY = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 64 }
local ASKED = { flag = "i5.asked" }
local PHANPY_HERE = { all = { { flag = "i5.phanpy", is = false }, { flag = "i5.phanpy_rest", is = false } } }
return {
  kind = "room",
  id = "plus:i5_vista",
  base = "M1_houseA_1F",
  title = "HIGHMESA OVERLOOK",
  entries = { { 0, 0, 200, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -260, x1 = 200, z1 = 300,
    wallH = 8,                                            -- a low rocky lip all round (collision stays): the sky and the far country show
                                                          -- (round 9 play: 24 u read as a wall across the view north)
    blocks = { { -200, 244, 200, 300 }, { -200, -260, 200, -252 }, { -200, -260, -192, 244 }, { 192, -260, 200, 244 } }, -- (+ the edge strips: the low lip never lets Wes over)
    dress = { floor = GRASS, wall = ROCK, trim = ROCK, plate = VALLEY },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 150, 172, 128 }, hold = 0.5 } }, -- legends r10 (the 70 u south wall filled the zoomed-out frame): a low lip, the land falls away (polish/PolishEdge)
      faces = { inset = 4, peaks = 3, tint = { 190, 186, 178 } }, scree = { n = 3, r = 7, h = 5 }, -- (low peaks: a lip, not a wall)
      surfaces = { trail = DUST },
      trails = {
        { pts = { { 0, 236 }, { 10, 160 }, { -10, 80 }, { 0, -20 }, { -6, -120 }, { 0, -214 } }, w = 20, lift = 1.0, tint = { 196, 190, 176 } },
        { pts = { { -4, -100 }, { 60, -96 }, { 120, -90 } }, w = 12, lift = 1.0, tint = { 190, 184, 170 } },    -- to the spring
      },
      -- legends r10: the FAR COUNTRY's floor - a valley plain 200 u below the shelf (the far peaks stand on it; round 9's floated)
      hall = { boxes = { { -1800, -206, -1700, 1800, -200, 900, "floor", tint = { 150, 168, 132 } } } },
      relief = { seed = 61, noise = { amp = 1.6, scale = 44 }, trails = 1.4,
        mounds = { --[[l11]]{ -168, -30, 28, 45, 8, -14 }, { 172, -200, 31, 33, 7, 1 }, { 166, 24, 27, 36, 7, 2 }, { 170, 182, 28, 39, 10, -7 }, --[[/l11]]{ -150, 180, 44, 26, 10, 20 }, { 150, 190, 40, 24, 9, -15 }, { -150, 30, 40, 34, 12, 10 }, { 160, 20, 36, 30, 10, 0 },
          { -150, -150, 40, 30, 10, -20 }, { 80, 120, 30, 18, 6, 30 }, { -80, -200, 26, 16, 5, 0 } },
        flat = { { 0, 200, 26 }, { -40, -60, 22 }, { 0, -40, 26 }, { 0, -214, 24 }, { 130, -100, 24 }, { -170, -180, 14 }, { 30, 196, 14 }, { 44, 186, 12 } },
        shore = { { water = "i5_spring", band = 14, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 } },
        shade = { k = 0.3 } } },
    clear = { 0.6, 0.72, 0.88 },
    light = { amb = { 0.62, 0.64, 0.64 }, inf = { { 0.35, 0.85, 0.4, 1.0, 0.96, 0.86 } } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, grass = GRASS },
      cliffs = { surface = "rock" },
      lumps = { { x = -196, z = 210, r = 14, h = 6 }, { x = 196, z = 200, r = 14, h = 6 }, { x = -196, z = -120, r = 14, h = 6 }, { x = 196, z = -110, r = 14, h = 6 } },
    },
  },
  fx = { haze = { 0.84, 0.9, 1.0, 0.05 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -5, 129, 9, 8, 18, kind = "pebbles", c = { 58, 66, 40 }, a = 0.50 },
      { -82, -14, 24, 19, 283, kind = "blot", c = { 58, 66, 40 }, a = 0.65 },
      { 179, 84, 20, 16, 148, kind = "blot", c = { 58, 66, 40 }, a = 0.52 },
      { -173, 99, 27, 21, 232, kind = "blot", c = { 58, 66, 40 }, a = 0.46 },
      { 174, -194, 18, 15, 108, kind = "blot", c = { 58, 66, 40 }, a = 0.61 },
      { -167, -170, 28, 20, 279, kind = "blot", c = { 58, 66, 40 }, a = 0.52 },
      { 79, 270, 10, 10, 292, kind = "blot", c = { 58, 66, 40 }, a = 0.59 },
      { -145, -159, 25, 22, 294, kind = "blot", c = { 58, 66, 40 }, a = 0.60 },
      { -67, 104, 30, 18, 126, kind = "blot", c = { 58, 66, 40 }, a = 0.65 },
      { 111, 279, 19, 19, 341, kind = "blot", c = { 58, 66, 40 }, a = 0.54 },
      { 54, -150, 21, 16, 243, kind = "blot", c = { 58, 66, 40 }, a = 0.68 },
      { 55, 192, 22, 20, 69, kind = "blot", c = { 58, 66, 40 }, a = 0.67 },
      { -39, -206, 23, 15, 130, kind = "blot", c = { 58, 66, 40 }, a = 0.55 },
      { -92, -95, 10, 7, 95, kind = "blot", c = { 58, 66, 40 }, a = 0.48 },
      { 110, -18, 16, 10, 105, kind = "pebbles", c = { 58, 66, 40 }, a = 0.62 },
      { 67, -176, 22, 17, 176, kind = "blot", c = { 58, 66, 40 }, a = 0.69 },
      { -164, -54, 21, 17, 49, kind = "blot", c = { 58, 66, 40 }, a = 0.48 },
      { -177, -218, 26, 26, 58, kind = "blot", c = { 58, 66, 40 }, a = 0.50 },
      { -102, 55, 10, 8, 269, kind = "blot", c = { 58, 66, 40 }, a = 0.58 },
      { 88, -191, 29, 21, 320, kind = "blot", c = { 58, 66, 40 }, a = 0.68 },
      { -114, 266, 9, 8, 130, kind = "pebbles", c = { 58, 66, 40 }, a = 0.63 },
      { -20, -184, 26, 18, 165, kind = "blot", c = { 58, 66, 40 }, a = 0.68 },
      { 25, -26, 9, 7, 185, kind = "pebbles", c = { 58, 66, 40 }, a = 0.50 },
      { -50, 275, 21, 14, 304, kind = "blot", c = { 58, 66, 40 }, a = 0.51 },
      { 113, -205, 14, 13, 11, kind = "pebbles", c = { 58, 66, 40 }, a = 0.63 },
      { 94, 173, 11, 10, 148, kind = "pebbles", c = { 58, 66, 40 }, a = 0.60 },
      { -23, 73, 15, 10, 72, kind = "blot", c = { 58, 66, 40 }, a = 0.49 },
      { 20, -173, 28, 26, 325, kind = "blot", c = { 58, 66, 40 }, a = 0.57 },
      { -79, 13, 13, 11, 158, kind = "blot", c = { 58, 66, 40 }, a = 0.68 },
      { 32, 158, 12, 11, 14, kind = "blot", c = { 58, 66, 40 }, a = 0.49 },
      { 168, -148, 23, 20, 124, kind = "blot", c = { 58, 66, 40 }, a = 0.59 },
      { 122, -218, 16, 15, 218, kind = "pebbles", c = { 58, 66, 40 }, a = 0.66 },
      { -164, 87, 10, 7, 335, kind = "pebbles", c = { 58, 66, 40 }, a = 0.45 },
      { -30, 98, 12, 10, 133, kind = "blot", c = { 58, 66, 40 }, a = 0.63 },
      { -145, -99, 12, 11, 8, kind = "pebbles", c = { 58, 66, 40 }, a = 0.60 },
      { -165, -80, 12, 10, 255, kind = "blot", c = { 58, 66, 40 }, a = 0.58 },
      { 68, 142, 16, 14, 283, kind = "blot", c = { 58, 66, 40 }, a = 0.67 },
      { 74, -218, 12, 12, 31, kind = "blot", c = { 58, 66, 40 }, a = 0.46 },
      { 46, 271, 16, 14, 96, kind = "pebbles", c = { 58, 66, 40 }, a = 0.57 },
      { 116, -207, 12, 10, 155, kind = "blot", c = { 58, 66, 40 }, a = 0.68 },
      { -54, -231, 29, 20, 359, kind = "blot", c = { 58, 66, 40 }, a = 0.62 },
      { 48, 111, 20, 16, 164, kind = "blot", c = { 58, 66, 40 }, a = 0.48 },
      { 149, 258, 11, 7, 274, kind = "blot", c = { 58, 66, 40 }, a = 0.55 },
      { -131, -76, 16, 15, 25, kind = "pebbles", c = { 58, 66, 40 }, a = 0.66 },
      { 151, -172, 23, 22, 75, kind = "blot", c = { 58, 66, 40 }, a = 0.61 },
      { 105, 84, 13, 10, 301, kind = "blot", c = { 58, 66, 40 }, a = 0.65 },
      { -24, 14, 19, 19, 161, kind = "blot", c = { 58, 66, 40 }, a = 0.53 },
      { 171, 147, 18, 17, 11, kind = "blot", c = { 58, 66, 40 }, a = 0.52 },
      { -9, 238, 24, 22, 127, kind = "blot", c = { 58, 66, 40 }, a = 0.60 },
      { -176, -234, 18, 14, 101, kind = "blot", c = { 58, 66, 40 }, a = 0.65 },
      { -102, -98, 19, 14, 173, kind = "blot", c = { 58, 66, 40 }, a = 0.58 },
      { -12, -156, 27, 20, 34, kind = "blot", c = { 58, 66, 40 }, a = 0.69 },
      { -83, -67, 18, 16, 9, kind = "blot", c = { 58, 66, 40 }, a = 0.50 },
      { 5, 198, 9, 38, -173, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, 120, 9, 41, 166, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -5, 30, 9, 50, -174, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -3, -70, 9, 50, 177, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -3, -167, 9, 47, -176, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { 30, -222, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 } }, -- l11gen: lamp light on the ground
    birds = { { -81, -104, 130, 110, n = 4, speed = 0.3, c = { 40, 36, 40 } }, { 67, 60, 160, 150, n = 2, speed = -0.22, c = { 40, 36, 40 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -200, z0 = -260, x1 = 200, z1 = 300, h = 34, c = { 1.0, 1.0, 0.9 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    flags = { { 30, 30, -226, w = 14, h = 6, f = 80, c = { 60, 110, 170 }, c2 = { 230, 220, 190 }, wind = 1.3 } }, -- l11gen: cloth in the wind
    -- the far country in the haze, a gold glow at the spring while the PHANPY is there
    mist = { { 0, -300, 200, c = { 0.86, 0.9, 0.98 }, a = 0.12 }, { -200, -260, 120, c = { 0.86, 0.9, 0.98 }, a = 0.1 }, { 200, -260, 120, c = { 0.86, 0.9, 0.98 }, a = 0.1 } },
    glows = {
      { 130, 8, -112, 14, c = { 1.0, 0.86, 0.5 }, a = 0.3, pulse = 1.0, when = PHANPY_HERE },
    },
    grade = { 0.96, 0.98, 1.02, 0.04, vignette = 0.2 },
    cam = { dist = 250, pitch = 0.5 }, -- the framing camera (legends/LegendLook): the shelf, its people and the far country beyond the lip
  },
  -- the shining PHANPY at the spring (its battle model by reference, plus/legends/LegendField) until it chooses Wes
  legendShow = { species = 231, x = 130, y = 0, z = -112, f = 0, h = 9, bob = 0, when = PHANPY_HERE },
  obstacles = {
    { id = "i5_spring", kind = "water", x = 130, y = 0, z = -146, r = 24 },
    { id = "vista_sign", kind = "sign", x = -30, y = 0, z = 196, f = 0, look = "i5.vista_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i5_kett", char = 30, x = -40, y = 0, z = -60, f = 0, talk = "i5.talk_kett", name = "i5.kett_name", when = { flag = "i5.beat_kett", is = false } },
  },
  triggers = {
    { id = "i5_vista_in", x = 0, y = 0, z = 186, w = 40, d = 14, script = "i5.vista" },
    { id = "i5_vista_leave", x = 0, y = 0, z = 216, w = 40, d = 8, script = "i5.vista_leave" },
    { id = "i5_aid_vista", x = 44, y = 0, z = 186, w = 10, d = 8, script = "i5.first_aid" },
    { id = "i5_kett_stop", x = 0, y = 0, z = -30, w = 200, d = 14, script = "i5.talk_kett", when = { all = { ASKED, { flag = "i5.beat_kett", is = false } } } },
    { id = "i5_cairn3", x = 0, y = 0, z = -200, w = 22, d = 12, script = "i5.cairn3", when = ASKED },
    { id = "i5_phanpy", x = 130, y = 0, z = -98, w = 22, d = 10, script = "i5.phanpy", when = { all = { ASKED, { flag = "i5.phanpy", is = false } } } },
    { id = "sq30_p3", x = -170, y = 0, z = -180, w = 12, d = 12, script = "sq30.p3", when = { flag = "i5.asked" } },
  },
  zones = {
    { id = "i5_vista_wild", x = -140, y = 0, z = 60, w = 50, d = 70, h = 30, table = "dex_areas.mtb_trails_day", rate = 0.03 },
  },
  props = {
    { id = "l11_1", piece = "desert.stone_b", x = 23, y = 0, z = 199, f = 101, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_2", piece = "mt_battle.flower_pink", x = 24, y = 0, z = 143, f = 49, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_3", piece = "mt_battle.sprout", x = -19, y = 0, z = 123, f = 184, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_4", piece = "mt_battle.sprout", x = 8, y = 0, z = 96, f = 153, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_5", piece = "mt_battle.flower_pink", x = -22, y = 0, z = 103, f = 140, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_6", piece = "mt_battle.flower_orange", x = 7, y = 0, z = 76, f = 203, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_7", piece = "mt_battle.fern_b", x = 8, y = 0, z = 47, f = 83, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_8", piece = "mt_battle.fern_a", x = 14, y = 0, z = 27, f = 101, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_9", piece = "desert.stone_b", x = -17, y = 0, z = -1, f = 178, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_10", piece = "mt_battle.flower_orange", x = -18, y = 0, z = -53, f = 150, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_11", piece = "mt_battle.sprout", x = 15, y = 0, z = -80, f = 123, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_12", piece = "mt_battle.fern_a", x = -24, y = 0, z = -77, f = 235, scale = 0.98, solid = false }, -- l11gen
    { id = "l11_13", piece = "mt_battle.flower_orange", x = 14, y = 0, z = -129, f = 128, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_14", piece = "mt_battle.fern_b", x = 16, y = 0, z = -148, f = 32, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_15", piece = "mt_battle.sprout", x = -25, y = 0, z = -151, f = 34, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_16", piece = "desert.stone_b", x = 13, y = 0, z = -168, f = 147, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_17", piece = "mt_battle.sprout", x = -17, y = 0, z = -170, f = 314, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_18", piece = "mt_battle.sprout", x = 19, y = 0, z = -192, f = 110, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_19", piece = "mt_battle.flower_orange", x = -15, y = 0, z = -195, f = 147, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_20", piece = "desert.stone_b", x = 42, y = 0, z = -110, f = 87, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_21", piece = "desert.stone_b", x = 112, y = 0, z = -74, f = 142, scale = 0.94, solid = false }, -- l11gen
    { id = "l11_22", piece = "mt_battle.flower_orange", x = 115, y = 0, z = -106, f = 213, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_23", piece = "mt_battle.bush_e", x = 139, y = 0, z = -201, f = 96, scale = 0.61 }, -- l11gen
    { id = "l11_24", piece = "mt_battle.flower_orange", x = 148, y = 0, z = -197, f = 81, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_25", piece = "mt_battle.fern_cluster_b", x = -140, y = 0, z = -146, f = 300, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_26", piece = "mt_battle.bush_e", x = -127, y = 0, z = -150, f = 99, scale = 0.80 }, -- l11gen
    { id = "l11_27", piece = "mt_battle.fern_cluster_a", x = -160, y = 0, z = -103, f = 183, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_28", piece = "mt_battle.fern_cluster_b", x = -171, y = 0, z = -107, f = 310, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_29", piece = "mt_battle.flower_pink", x = -109, y = 0, z = -99, f = 109, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_30", piece = "desert.stone_b", x = -113, y = 0, z = -93, f = 167, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_31", piece = "desert.stone_b", x = -51, y = 0, z = -109, f = 313, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_32", piece = "mt_battle.fern_cluster_b", x = -48, y = 0, z = -119, f = 155, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_33", piece = "mt_battle.flower_pink", x = -151, y = 0, z = 7, f = 92, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_34", piece = "mt_battle.fern_cluster_a", x = -153, y = 0, z = -1, f = 349, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_35", piece = "mt_battle.sprout", x = -101, y = 0, z = 25, f = 71, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_36", piece = "desert.stone_b", x = -99, y = 0, z = 18, f = 210, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_37", piece = "original3.fallen_log", x = 60, y = 0, z = 24, f = 154, scale = 0.84 }, -- l11gen
    { id = "l11_38", piece = "mt_battle.fern_a", x = 50, y = 0, z = 28, f = 149, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_39", piece = "desert.boulder_b", x = 124, y = 0, z = 20, f = 51, scale = 0.83 }, -- l11gen
    { id = "l11_40", piece = "mt_battle.fern_cluster_b", x = 110, y = 0, z = 15, f = 238, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_41", piece = "desert.stone_b", x = -157, y = 0, z = 71, f = 121, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_42", piece = "mt_battle.flower_pink", x = -164, y = 0, z = 68, f = 141, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_43", piece = "mt_battle.fern_cluster_a", x = -101, y = 0, z = 87, f = 224, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_44", piece = "mt_battle.fern_cluster_b", x = -112, y = 0, z = 90, f = 254, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_45", piece = "desert.rock_stack", x = 49, y = 0, z = 79, f = 319, scale = 0.60 }, -- l11gen
    { id = "l11_46", piece = "mt_battle.sprout", x = 62, y = 0, z = 65, f = 26, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_47", piece = "mt_battle.bush_c", x = 131, y = 0, z = 74, f = 32, scale = 0.78 }, -- l11gen
    { id = "l11_48", piece = "mt_battle.flower_pink", x = 123, y = 0, z = 84, f = 265, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_49", piece = "desert.boulder_b", x = 47, y = 0, z = 134, f = 18, scale = 0.82 }, -- l11gen
    { id = "l11_50", piece = "mt_battle.flower_pink", x = 46, y = 0, z = 123, f = 20, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_51", piece = "mt_battle.fern_cluster_a", x = 103, y = 0, z = 116, f = 155, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_52", piece = "mt_battle.fern_cluster_b", x = 97, y = 0, z = 106, f = 54, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_53", piece = "mt_battle.bush_d", x = 109, y = 0, z = 182, f = 36, scale = 0.73 }, -- l11gen
    { id = "l11_54", piece = "mt_battle.flower_orange", x = 105, y = 0, z = 193, f = 182, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_55", piece = "mt_battle.bush_d", x = -77, y = 0, z = 222, f = 56, scale = 0.73 }, -- l11gen
    { id = "l11_56", piece = "original3.fallen_log", x = 120, y = 0, z = 229, f = 287, scale = 0.88 }, -- l11gen
    { id = "l11_57", piece = "mt_battle.bush_c", x = -181, y = 0, z = -213, f = 3, scale = 0.60 }, -- l11gen
    { id = "l11_58", piece = "original3.fallen_log", x = -165, y = 0, z = -139, f = 318, scale = 0.85 }, -- l11gen
    { id = "l11_59", piece = "mt_battle.fern_a", x = -169, y = 0, z = -146, f = 346, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_60", piece = "original3.fallen_log", x = -168, y = 0, z = 47, f = 286, scale = 0.84 }, -- l11gen
    { id = "l11_61", piece = "desert.stone_b", x = -174, y = 0, z = 50, f = 139, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_62", piece = "mt_battle.bush_c", x = -163, y = 0, z = 86, f = 352, scale = 0.82 }, -- l11gen
    { id = "l11_63", piece = "mt_battle.flower_pink", x = -170, y = 0, z = 79, f = 213, scale = 0.90, solid = false }, -- l11gen
    { id = "l11_64", piece = "mt_battle.bush_d", x = -177, y = 0, z = 132, f = 246, scale = 0.78 }, -- l11gen
    { id = "l11_65", piece = "desert.stone_b", x = -175, y = 0, z = 118, f = 22, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_66", piece = "mt_battle.bush_a", x = 169, y = 0, z = -89, f = 94, scale = 1.08 }, -- l11gen
    { id = "l11_67", piece = "mt_battle.fern_cluster_a", x = 162, y = 0, z = -109, f = 240, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_68", piece = "original3.fallen_log", x = 181, y = 0, z = -2, f = 344, scale = 0.95 }, -- l11gen
    { id = "l11_69", piece = "desert.boulder_b", x = -22, y = 0, z = -241, f = 258, scale = 0.60 }, -- l11gen
    { id = "l11_70", piece = "mt_battle.sprout", x = -34, y = 0, z = -232, f = 102, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_71", piece = "mt_battle.bush_e", x = -39, y = 0, z = -231, f = 233, scale = 1.02 }, -- l11gen
    { id = "l11_72", piece = "mt_battle.bush_d", x = 51, y = 0, z = -233, f = 4, scale = 1.00 }, -- l11gen
    { id = "l11_73", piece = "mt_battle.flower_pink", x = 50, y = 0, z = -212, f = 111, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_74", piece = "desert.stone_b", x = 35, y = 0, z = -216, f = 320, scale = 1.10 }, -- l11gen
    { id = "l11_75", piece = "mt_battle.bush_c", x = 133, y = 0, z = -225, f = 337, scale = 1.04 }, -- l11gen
    { id = "l11_76", piece = "mt_battle.fern_a", x = 117, y = 0, z = -213, f = 102, scale = 1.09, solid = false }, -- l11gen
    { id = "l11_77", piece = "mt_battle.fern_a", x = 126, y = 0, z = -238, f = 331, scale = 1.05, solid = false }, -- l11gen
    -- legends r10 (coordinator: straight box cliff walls): CLIFF SEGMENTS + BUTTRESSES (original models, data/models/library_l10.lua)
    -- stand along every wall face the camera sees: the walls read as cliffs with depth, ribs and ledges - here only the FAR COUNTRY's valley floor 200 u below the lip
    -- (ground.polish.hall.boxes): the overlook ends in a drop to the land, not the clear colour (far peaks as props were lifted
    -- to the floor level by the buried-prop settle and floated again - dropped)
    { id = "v_aid", piece = "legends.trail_box", x = 58, y = 0, z = 186, f = 0, scale = 0.8 },
    { id = "v_cairn3", piece = "desert.rock_stack", x = 0, y = 0, z = -228, f = 0, scale = 0.42 },
    -- the shelf's edge: an old rope rail along the drop, a lantern post by the cairn
    { id = "v_rail1", piece = "outskirt.fence_run_b", x = -90, y = 0, z = -244, f = 0, scale = 0.5 },
    { id = "v_rail2", piece = "outskirt.fence_run_b", x = 90, y = 0, z = -244, f = 0, scale = 0.5 },
    { id = "v_lamp", piece = "original3.lantern_post", x = 30, y = 0, z = -226, f = 0 },
    -- pines, moss rocks, bushes on the shelf
    { id = "v_pine3", piece = "original3.orre_pine", x = 176, y = 0, z = 120, f = 70 },
    { id = "v_moss2", piece = "desert.rock_cluster", x = 96, y = 0, z = -168, f = 120 },
    -- legends r10: low growth where round 9's pines stood (they read as mossy pillars from the field camera)
    { id = "v_bush3", piece = "mt_battle.bush_a", x = -170, y = 0, z = -60, f = 0, solid = false },
    { id = "v_bush4", piece = "mt_battle.bush_c", x = 166, y = 0, z = -30, f = 40, solid = false },
    { id = "v_fern3", piece = "mt_battle.fern_b", x = -150, y = 0, z = -200, f = 0, solid = false },
    { id = "v_flow3", piece = "mt_battle.flower_orange", x = -120, y = 0, z = 140, f = 0, solid = false },
    { id = "v_rock4", piece = "desert.rock_cluster", x = -176, y = 0, z = 190, f = 30 },
    { id = "v_rock5", piece = "desert.stone_b", x = 150, y = 0, z = 150, f = 0, solid = false },
    { id = "v_bush1", piece = "mt_battle.bush_b", x = -60, y = 0, z = 150, f = 0, solid = false },
    { id = "v_bush2", piece = "mt_battle.bush_d", x = 90, y = 0, z = 60, f = 0, solid = false },
    { id = "v_fern1", piece = "mt_battle.fern_cluster_a", x = 150, y = 0, z = -120, f = 0, solid = false },
    { id = "v_fern2", piece = "mt_battle.fern_a", x = 110, y = 0, z = -124, f = 0, solid = false },
    { id = "v_flow1", piece = "mt_battle.flower_pink", x = -30, y = 0, z = 40, f = 0, solid = false },
    { id = "v_flow2", piece = "mt_battle.flower_orange", x = 40, y = 0, z = -150, f = 0, solid = false },
    { id = "v_log", piece = "original3.fallen_log", x = -90, y = 0, z = -150, f = 70, solid = false },
    -- KETT's survey kit: a tripod case, a crate
    { id = "v_kit1", piece = "cipher_lab.metal_crates", x = -80, y = 0, z = -76, f = 10, scale = 0.6 },
    -- (round 9 play: far mesas placed beyond the lip stood on the room's own floor level and read as rocks floating in the
    -- sky - the shelf now ends in open sky and haze; the HIGHMESA is named in the lines at the cairn, not drawn)
  },
  doors = {
    { id = "vista_out", x = 0, y = 0, z = 232, r = 12, to = { room = "plus:i5_ridge", entry = 2 } },
  },
  finds = {
    { id = "i5_find_edge", x = -150, z = -232, item = 94, n = 1, hidden = true },   -- MOON STONE in the grass by the drop (hidden)
  },
}
