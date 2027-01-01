-- COLOSSEUM+ KYOGRE round 10 room "plus:tidewrack_atoll": TIDEWRACK ATOLL (COLOSSEUM_PLUS.md 9 #31; the dex plan's `tidewrack`,
-- E5 (after), Lv 60-66). Beyond the Whirl Shoals: an IRREGULAR RING of reef and sand round a green lagoon (never a circle),
-- the open sea to the horizon all round (openEdge + rim-cap sea). On it:
--   * THE WRECK-STREWN BEACH (south): NELL the beachcomber, PIP, salvage, a BEACHED HULK listing on the sand (drawn - ocean/
--     OceanHull - its deck walked up from the low side; SALVAGER MARLO aboard);
--   * THE OLD LIGHT's stump (north-east) and OLD OSWIN;
--   * THE SLUICES (PUZZLE, quests/tw): the REEF GATE on the west channel and the OUTLET on the south-east reef (valve wheels);
--     with the sea shut out and the outlet open, the lagoon DRAINS (the tide worked by hand: ocean.tide.low) - the CAUSEWAY
--     north rises out of the water to the DROWNED CAVE's mouth (plus:tidewrack_cave; its door opens only at low water);
--   * THREE TIDE POOLS on the reef flats - dry at low water ("Tide Pool Treasures", quests/tw_shells).
-- Wild: the beach's day / night tables (zones; WILDMON's field POKeMON come from them), the sea's surf table.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local GRASS = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local SEA = { { -800, -800 }, { 800, -800 }, { 800, 800 }, { -800, 800 } }
-- the ring: an irregular outer reef and an off-centre lagoon (the ring 140-260 u wide)
local OUT = { { -120, -640 }, { 140, -612 }, { 360, -520 }, { 516, -360 }, { 596, -120 }, { 586, 120 }, { 520, 330 }, { 380, 500 },
  { 180, 604 }, { -60, 632 }, { -290, 560 }, { -470, 420 }, { -580, 220 }, { -612, -20 }, { -560, -262 }, { -430, -452 }, { -280, -580 } }
local LAGOON = { { -80, -420 }, { 120, -402 }, { 300, -318 }, { 388, -150 }, { 400, 60 }, { 330, 252 }, { 170, 372 }, { -30, 402 },
  { -220, 340 }, { -350, 200 }, { -400, 20 }, { -362, -180 }, { -240, -340 } }
-- the cave's rock (north, rising out of the lagoon against the ring) and the ledge at its mouth
local KNOLL = { { -10, -400 }, { 92, -418 }, { 164, -356 }, { 152, -262 }, { 92, -236 }, { 28, -250 }, { -6, -318 } }
local LEDGE = { { 46, -244 }, { 120, -246 }, { 128, -216 }, { 90, -200 }, { 40, -212 } }
local CAUSEWAY = { { 300, -300 }, { 236, -268 }, { 168, -236 }, { 120, -224 } }
local CAUSE_POLY = { { 304, -318 }, { 236, -284 }, { 168, -252 }, { 120, -240 }, { 120, -208 }, { 170, -220 }, { 238, -252 }, { 296, -284 } }
-- the tide pools: basins on the reef flats
local TP1 = { { 210, 430 }, { 244, 424 }, { 256, 448 }, { 236, 468 }, { 206, 460 } }
local TP2 = { { 404, 286 }, { 438, 276 }, { 454, 304 }, { 430, 326 }, { 402, 314 } }
local TP3 = { { -300, 470 }, { -264, 462 }, { -252, 488 }, { -276, 508 }, { -306, 496 } }
local LOW = { flag = "tw.low" }
-- islesground: THE GROUND, painted (ground/ShorePaint): a wild beach. No ways laid - only where the beachcombers' feet go, from the landing to the
-- hulk and the sluices -, two weed lines all round (the sea's and the lagoon's), low grass on the ring's back, the reef coming through. Drawing only.
local PAINT = {
  kind = "shore", seed = 23, plainOver = 20, deckOver = 30, px = 3.6,
  look = { sand = { 0.92, 0.82, 0.63 }, sand2 = { 0.81, 0.69, 0.50 }, worn = { 0.72, 0.60, 0.43 }, grass = { 0.46, 0.49, 0.24 }, grass2 = { 0.71, 0.66, 0.37 }, rock = { 0.66, 0.60, 0.52 }, wood = { 0.58, 0.54, 0.49 }, weed = { 0.38, 0.30, 0.14 }, damp = { 0.91, 0.82, 0.66 } },
  mood = { 1.25, 1.25, 1.35 },
  ways = {
    { w = 13, pts = { { 4, 616 }, { 10, 580 }, { 30, 536 }, { 20, 506 }, { -30, 490 }, { -90, 486 }, { -132, 476 } } },
    { w = 11, pts = { { 34, 530 }, { 92, 540 }, { 150, 534 }, { 220, 490 }, { 290, 444 }, { 350, 412 }, { 372, 400 } } },
    { w = 10, pts = { { 380, 392 }, { 440, 320 }, { 484, 220 }, { 498, 100 }, { 496, -40 }, { 486, -160 }, { 466, -262 } } },
    { w = 11, pts = { { 460, -270 }, { 430, -290 }, { 418, -340 } } }, { w = 10, pts = { { 420, -330 }, { 360, -330 }, { 316, -308 } } },
    { w = 10, pts = { { -150, 500 }, { -262, 462 }, { -360, 390 }, { -432, 290 }, { -468, 180 }, { -470, 100 } } },
  },
  rock = {}, finds = {}, grass = {}, tufts = {}, stones = {}, sticks = {}, wrack = {}, soft = {},
  steps = { { { 60, 560 }, { 100, 580 }, { 160, 570 }, { 210, 548 } }, { { -60, 520 }, { -40, 560 }, { 0, 590 } }, { { 420, 250 }, { 450, 180 }, { 440, 110 } }, { { -420, 220 }, { -440, 150 }, { -500, 110 } }, { { 380, -390 }, { 320, -440 }, { 240, -470 } } },
  nets = { { -22, 548, 16, 18, 10 }, { 116, 508, -22, 17, 10 }, { -330, 372, 40, 15, 9 } },
  keels = { { 88, 500, 70, 60 }, { -424, 356, 110, 50 } },
  damp = { { 230, 446, 30 }, { 428, 302, 30 }, { -280, 486, 32 }, { 300, -300, 16 } },
}
do -- all round the ring, by one die: no two places alike, the same on every machine
  local s = 41
  local function r(a, b) s = s * 16807 % 2147483647; return a + (b - a) * s / 2147483647 end
  local function round(P, k0, fn) -- fn(x, z, nx, nz) about every 20 u along the outline (n = away from the ring's middle)
    for i = 1, #P do
      local a, b = P[i], P[i % #P + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]; local l = math.sqrt(dx * dx + dz * dz)
      for k = 0, math.floor(l / k0) - 1 do local t = (k + 0.5) * k0 / l; local x, z = a[1] + dx * t, a[2] + dz * t; local m = math.sqrt(x * x + z * z); fn(x, z, x / m, z / m) end
    end
  end
  local function clear(x, z) return not (x < -340 and z > -60 and z < 120) and not (x > 180 and x < 330 and z < -210 and z > -330) end -- (the channel, the causeway)
  local function put(t, q) if clear(q[1], q[2]) then t[#t + 1] = q end end
  for _, e in ipairs({ { OUT, -1, 20 }, { LAGOON, 1, 15 } }) do
    local cur
    round(e[1], 22, function(x, z, nx, nz)
      local d = e[3] + r(-5, 6)
      local px, pz = x + nx * e[2] * d, z + nz * e[2] * d
      if clear(px, pz) and r(0, 1) > 0.10 then
        if not cur then cur = { w = r(3.2, 5), pts = {} } end
        cur.pts[#cur.pts + 1] = { px, pz }
      else
        if cur and #cur.pts > 1 then PAINT.wrack[#PAINT.wrack + 1] = cur end
        cur = nil
      end
      if r(0, 1) < 0.30 then local q = r(2, 11); put(PAINT.rock, { x + nx * e[2] * q, z + nz * e[2] * q, r(7, 15) }); put(PAINT.stones, { x + nx * e[2] * (q + 5), z + nz * e[2] * (q + 5), r(6, 11), math.floor(r(3, 7)), r(1.8, 3.4) }) end
      if r(0, 1) < 0.24 then local q = r(26, 50); put(PAINT.finds, { x + nx * e[2] * q, z + nz * e[2] * q, r(9, 14), math.floor(r(6, 10)) }) end
      if r(0, 1) < 0.20 then local q = r(12, 40); put(PAINT.sticks, { x + nx * e[2] * q, z + nz * e[2] * q, r(0, 180), r(12, 30), r(0.9, 1.8) }) end
    end)
    if cur and #cur.pts > 1 then PAINT.wrack[#PAINT.wrack + 1] = cur end
  end
  for i = 1, #OUT do -- the back of the ring: low dunes with grass, a step off the feet's way
    local a, b = OUT[i], OUT[i % #OUT + 1]
    for k = 0, 2 do
      local x, z = a[1] + (b[1] - a[1]) * k / 3, a[2] + (b[2] - a[2]) * k / 3
      local q = r(0.80, 0.90)
      local g = r(12, 26)
      put(PAINT.grass, { x * q, z * q, g, math.floor(g * 0.45) }); put(PAINT.soft, { x * q + 8, z * q + 16, r(24, 40), r(10, 16), r(-20, 20), true })
      if r(0, 1) < 0.6 then local q2 = r(0.74, 0.84); put(PAINT.tufts, { x * q2 + r(-20, 20), z * q2 + r(-20, 20), r(6, 12), math.floor(r(3, 7)) }) end
    end
  end
end
return {
  kind = "room",
  id = "plus:tidewrack_atoll",
  base = "M1_houseA_1F",
  title = "TIDEWRACK ATOLL",
  outdoors = true,
  -- 1 = SURFed in from the Whirl Shoals (the open sea, south); 2 = out of the drowned cave (its ledge)
  entries = { { 0, 0, 740, 180 }, { 84, 3, -222, 180 } },
  ground = { portalsE = { { x = 84, z = -252, y = 3, w = 26, h = 19, face = 0, depth = 12 } }, -- polishE: visible doorways (polish/PolishPortalE)
    paint = PAINT,
    kind = "canyon", seatProps = true, x0 = -800, z0 = -800, x1 = 800, z1 = 800,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, openEdge = true, simplify = 6, smoothTops = true,
      areas = {
        { "poly", h = 0, pts = SEA },
        { "poly", h = 5, pts = OUT },
        { "poly", h = 0, pts = LAGOON },
        { "path", h = 0, w = 70, pts = { { -660, 40 }, { -520, 30 }, { -380, 20 } } },   -- the west channel (the REEF GATE)
        { "poly", h = 24, pts = KNOLL },
        { "poly", h = 3, pts = LEDGE },
        { "path", h = 3, w = 30, pts = CAUSEWAY },                                         -- the causeway (under water at high tide)
        { "poly", h = 2, pts = TP1 }, { "poly", h = 2, pts = TP2 }, { "poly", h = 2, pts = TP3 },
        { "disc", 440, -330, 46, h = 9 },                                                  -- the old light's footing
      },
      ramps = {
        { 410, -354, 470, -334, 5, 9, axis = "x" },
      },
      face = { h = 40, over = 0, open = true, back = 20, amp = 8, scale = 36, low = 6, lowCrown = 10, tile = 50, tex = ROCK, crownTex = ROCK,
        tint = { 210, 196, 176 }, topDark = 0.1, seed = 131 },
      ledge = { amp = 4, tex = ROCK, tint = { 214, 204, 190 } },
    },
    -- the lagoon and the sea: one water; the tide worked by the sluices (high 4.8 over the causeway and the pools, low 0.4)
    lake = { water = { "atoll_sea" }, sheets = { CAUSE_POLY, LEDGE, TP1, TP2, TP3 }, y = 2.6, minY = 0.4 },
    tide = { low = LOW, amp = 2.2, secs = 7 },
    locks = {
      { id = "causeway", x0 = 262, z0 = -320, x1 = 312, z1 = -278, open = LOW, tideBelow = -0.3, line = "tw.sign_gauge" },
      { id = "ledge", x0 = 40, z0 = -250, x1 = 130, z1 = -238, open = LOW, tideBelow = -0.3 },
      -- the REEF GATE shut across the west channel (no SURFing through while it is closed)
      { id = "reef_gate", x0 = -540, z0 = -8, x1 = -512, z1 = 70, open = { flag = "tw.gate_a_shut", is = false }, line = "tw.channel_shut" },
    },
    rimCap = { h = 0.6, rise = 0, crest = 10, top = 0.6, hold = 0, out = 10, foot = 0.6, ellipse = 1.0, step = 32, smooth = 0, sea = { y = 0.2, r = 7000, c = { 0.09, 0.25, 0.38 } }, tint = { 0.1, 0.27, 0.4 } },
    -- the sluice wheels (the stands and lamps: OceanLook wheels; turned by their var)
    wheels = { { id = "gate_a", x = -470, z = 70, f = 90, var = "tw.gate_a", y = 5 }, { id = "gate_b", x = 380, z = 420, f = 220, var = "tw.gate_b", y = 5 } },
    -- THE BEACHED HULK on the south beach (drawn; listing to starboard, its low side on the sand)
    hull = {
      at = { -200, 500 },
      ship = { 0, -110, 110, 46, { n = 16, bow = 0.42, teeth = 5, bite = 16 } },
      list = { -46, 20, 46, 6 }, off = 1.6, keel = -6, plank = 8, seam = 44,
      walk = { inset = 6, rise = 2 },
      rails = { gaps = { { -40, 30, side = 1 } } },
      mast = { 0, -10, 34, fall = { 80, 6, 30 } },
      crates = { { -20, 40, 12, 12, 10, 20 }, { 10, -50, 12, 12, 10, -15 } },
      hatches = { { 0, 0, 18, 14, lid = true } },
      stern = { z = 110, teeth = 9 },
    },
    glows = { { 440, 60, -330, 10, c = { 1.0, 0.85, 0.5 }, pulse = 0.5 }, { 84, 6, -222, 12, c = { 0.3, 0.6, 0.9 }, pulse = 0.7, when = LOW } },
  },
  look = { cam = { dist = 300, pitch = 0.7 } },
  obstacles = {
    { id = "atoll_sea", kind = "water", x = 0, y = 0, z = 0, r = 1130, poly = SEA, holes = { OUT, KNOLL, LEDGE }, wild = "dex_evo.tidewrack_surf", rate = 0.03 },
    { id = "tw_light", kind = "sign", x = 440, y = 9, z = -300, f = 0, look = "tw.sign_light", piece = "signage.chalkboard" },
    { id = "tw_gauge", kind = "sign", x = 316, y = 5, z = -330, f = 300, look = "tw.sign_gauge", piece = "desert.stone_a" },
  },
  npcs = {
    { id = "tw_nell", char = 49, x = 40, y = 5, z = 520, f = 180, talk = "tw.talk_nell", name = "tw.nell_name" },
    { id = "tw_pip", char = 43, x = 120, y = 5, z = 560, f = 220, talk = "tw_shells.talk_pip", name = "tw.pip_name" },
    { id = "tw_oswin", char = 29, x = 470, y = 5, z = -270, f = 200, talk = "tw.talk_oswin", name = "tw.oswin_name" },
    { id = "tw_rook", char = 27, x = -10, y = 5, z = 490, f = 30, trainer = "tw.rook", sight = 90, name = "tw.rook_name" },
    { id = "tw_marlo", char = 92, x = -128, y = 5, z = 468, f = 250, --[[ polishE2: was inside the beached hulk (-170, 9, 500): stood at y 0 under its deck ]] trainer = "tw.marlo", sight = 100, name = "tw.marlo_name" },
  },
  triggers = {
    { id = "tw_arrive", x = 0, y = 0, z = 700, w = 200, d = 50, h = 30, script = "tw.arrive", when = { flag = "tw.arrived", is = false } },
    -- the sluices: stand on the wheel's platform (or A facing it)
    { id = "tw_gate_a", x = -470, y = 5, z = 96, w = 20, d = 14, h = 30, script = "tw.gate_a", uxHint = "hand" },
    { id = "tw_gate_b", x = 360, y = 5, z = 400, w = 20, d = 14, h = 30, script = "tw.gate_b", uxHint = "hand" },
    -- the tide pools (searched at low water)
    { id = "tw_pool1", x = 232, y = 2, z = 446, w = 26, d = 26, h = 30, script = "tw_shells.pool1", when = { flag = "tw_shells.pool1", is = false }, uxHint = "clue" },
    { id = "tw_pool2", x = 428, y = 2, z = 302, w = 26, d = 26, h = 30, script = "tw_shells.pool2", when = { flag = "tw_shells.pool2", is = false }, uxHint = "clue" },
    { id = "tw_pool3", x = -280, y = 2, z = 486, w = 26, d = 26, h = 30, script = "tw_shells.pool3", when = { flag = "tw_shells.pool3", is = false }, uxHint = "clue" },
  },
  zones = {
    { id = "tw_beach", x = 60, y = 5, z = 520, w = 220, d = 80, h = 30, table = "dex_evo.tidewrack_beach", night = "dex_evo.tidewrack_night", rate = 0.02 },
    { id = "tw_east", x = 480, y = 5, z = 60, w = 80, d = 220, h = 30, table = "dex_evo.tidewrack_beach", night = "dex_evo.tidewrack_night", rate = 0.02 },
  },
  props = {
    { id = "pe2_d1_1", piece = "station_pole.shore_life", x = 2, y = 0, z = 436, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original3.barnacle_rock", x = 20, y = 0, z = 430, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "original.coral_rock", x = -14, y = 0, z = 446, f = 0, scale = 0.7 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "station_pole.shore_life", x = 60, y = 0, z = 440, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "original3.barnacle_rock", x = 78, y = 0, z = 434, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "original.coral_rock", x = 44, y = 0, z = 450, f = 0, scale = 0.7 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d3_1", piece = "station_pole.shore_life", x = -46, y = 0, z = 470, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d3_2", piece = "original3.barnacle_rock", x = -28, y = 0, z = 464, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d3_3", piece = "original.coral_rock", x = -62, y = 0, z = 480, f = 0, scale = 0.7 }, -- polishE2: density (REF11 near / walk)
    -- the wreck-strewn beach
    { id = "b_wreck1", piece = "snagem.wreck_hull", x = 260, y = 5, z = 540, f = 40, scale = 0.5, solid = false },
    { id = "b_boat1", piece = "original2.rowboat", x = 80, y = 5, z = 470, f = 110, solid = false },
    { id = "b_boat2", seat = false, piece = "original2.rowboat", x = -420, y = 1, z = 330, f = 20, solid = false },
    { id = "b_crates1", piece = "pyrite.crate_pair", x = 20, y = 5, z = 580, f = 20 },
    { id = "b_crates2", piece = "pyrite.crate_pair", x = 160, y = 5, z = 500, f = 70, scale = 0.9 },
    { id = "b_barrel", piece = "pyrite.barrel_lying", x = -90, y = 5, z = 560, f = 30, solid = false },
    { id = "b_nets", piece = "original2.net_rack", x = 0, y = 5, z = 470, f = 0 },
    { id = "b_rope", piece = "original2.rope_coil", x = 60, y = 5, z = 540, f = 0, solid = false },
    { id = "b_palm1", piece = "phenac.palm", x = 300, y = 5, z = 470, f = 20 },
    { id = "b_palm2", piece = "phenac.palm", x = -360, y = 5, z = 400, f = 70 },
    { id = "b_palm3", piece = "phenac.palm", x = 520, y = 5, z = 150, f = 10 },
    { id = "b_lamp", piece = "lights.barrel_lantern", x = 60, y = 5, z = 500, f = 0, solid = false },
    -- the old light and the reef
    { id = "l_stump", piece = "original3.ruin_column", x = 440, y = 9, z = -330, f = 0, scale = 2.2 },
    { id = "l_rock1", piece = "desert.rock_trio", x = 480, y = 5, z = -200, f = 30 },
    { id = "r_rock1", piece = "desert.rock_pair_tall", x = -500, y = 5, z = -300, f = 0 },
    { id = "r_rock2", piece = "desert.rock_trio", x = -200, y = 5, z = -540, f = 80 },
    { id = "r_wreck2", piece = "snagem.wreck_hull", x = -540, y = 5, z = 120, f = 300, scale = 0.45, solid = false },
    { id = "r_buoy", seat = false, piece = "original2.buoy", x = -600, y = 0, z = 40, f = 0, solid = false },
    -- the sluices' houses
    { id = "s_house_a", piece = "outskirt.wagon_wheel", x = -486, y = 5, z = 60, f = 90, scale = 0.8 },
    { id = "s_house_b", piece = "outskirt.wagon_wheel", x = 396, y = 5, z = 432, f = 40, scale = 0.8 },
    -- the cave's mouth
    { id = "c_lamp", piece = "lights.barrel_lantern", x = 50, y = 3, z = -226, f = 0, solid = false },
  },
  finds = {
    { id = "tw_f1", x = -560, z = -60, item = 109, n = 1, hidden = true },   -- STAR PIECE (the west reef)
    { id = "tw_f2", x = 540, z = 240, item = 19, n = 1 },                     -- FULL RESTORE (the east beach)
  },
  doors = {
    { id = "to_cave", x = 84, y = 3, z = -244, r = 14, to = { room = "plus:tidewrack_cave", entry = 1 }, when = LOW },
    { id = "to_shoals", x = 0, y = 0, z = 790, r = 30, to = { room = "plus:whirl_shoals", entry = 3 }, surface = true },
  },
}
