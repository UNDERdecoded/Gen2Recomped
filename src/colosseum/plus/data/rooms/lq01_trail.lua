-- COLOSSEUM+ LEGENDS round 1 room "plus:lq01_trail": the FROSTLINE TRAIL - one of MT. BATTLE's old SIDE TRAILS
-- (COLOSSEUM_PLUS.md 9 #8, chapter I5 Valley Echoes), climbing from the plaza's west lawn (D2_out) to the mouth of
-- FROSTVEIN HOLLOW (9 #25). A NEW outdoor layout (hm/HmGround `canyon`) ASSEMBLED in the ORRE LOOK BY REFERENCE: the
-- floor and the walls from Mt. Battle's valley sheet (D2_valley_1, the turf and the grey rock its valleys are cut from),
-- cliff faces and lumps of the magma cavern's rock (D2_magma_1) and Mt. Battle's grey dust (D2_out) - here tinted to
-- the WHITE of the FROST LINE that creeps down from the cave; disc pines / basalt (round-3 originals), the Cipher lab's
-- pipe posts (D1_out, by reference) where the WEATHER UNIT laid its coolant pipe into the mountain.
-- The way: south (from the plaza) -> the frozen SPRING (clue 1, west) -> the frosted PINES (clue 2, east) -> the PIPE
-- coming out of the rock (clue 3, west) -> the rock wall at z -190 with its one cleft, blocked by a STRENGTH BOULDER
-- that the WEATHER UNIT scout guards -> push it north -> the cave mouth (north-east) -> plus:lq01_ice1.
local VALLEY_FLOOR = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 64 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local GRASS = { room = "D2_out", mat = 3, px = { 600, 540, 300, 160 }, tile = 60 }   -- the plaza lawns' turf
local FROST = { 226, 236, 252 }
local GATE = { all = { { discFlag = 2678 }, { badges = 2 } } }
local NOT_BEATEN = { flag = "lq01.beat_scout", is = false }
return {
  kind = "room",
  id = "plus:lq01_trail",
  base = "M1_houseA_1F",
  title = "FROSTLINE TRAIL",
  -- 1 = from Mt. Battle's west lawn (south end); 2 = back out of the Hollow (before the cave mouth)
  entries = { { 0, 0, 196, 180 }, { 90, 0, -250, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -150, z0 = -300, x1 = 150, z1 = 330,   -- (z 244..330: the trail behind the camera, not walked)
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    dress = { floor = GRASS, wall = ROCK, trim = ROCK, plate = ROCK },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 150, 170, 130 }, hold = 0.5 } }, -- legends r10 (the 70 u south wall filled the zoomed-out frame): a low lip, the land falls away (polish/PolishEdge)
      faces = { inset = 5, peaks = 20, tint = { 176, 182, 196 } }, scree = { n = 4, r = 7, h = 6 }, -- legends r2: cliff faces with height
    },
    walls = {
      { -150, 60, -56, 84, 40 },                          -- a rock spur from the west (the spring's shelter)
      { 56, -60, 150, -36, 40 },                          -- and one from the east (the pines' shoulder)
      { -150, -196, -14, -184, 50 }, { 14, -196, 150, -184, 50 },   -- the ROCK WALL: one cleft (x -14..14), the boulder in it
      { -150, -300, 40, -250, 60 },                       -- the mountain north-west of the mouth
    },
    blocks = { { -132, 118, -76, 166 }, { -150, 244, 150, 330 } },                 -- the frozen spring's pool (solid ice, not a path)
    clear = { 0.62, 0.7, 0.8 },
    light = { amb = { 0.58, 0.62, 0.7 }, inf = { { 0.35, 0.85, 0.4, 0.8, 0.84, 0.92 } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK, dust = DUST, grass = GRASS },
      cliffs = { surface = "rock" },
      mouths = { { x0 = 74, x1 = 106, y = 0, h = 30, z = -300, depth = 22 } },
      paths = { { pts = { { 0, 236 }, { 10, 150 }, { -20, 60 }, { 10, -20 }, { -10, -110 }, { 0, -176 } }, w = 26, s = "frost", tint = { 214, 222, 234 } } },
      lumps = { { x = -140, z = 210, r = 16, h = 10 }, { x = 140, z = 200, r = 18, h = 12 }, { x = 138, z = -130, r = 14, h = 9 },
                { x = -60, z = 10, r = 10, h = 6 }, { x = 40, z = -120, r = 9, h = 5 }, { x = -130, z = -150, r = 14, h = 9 } },
    },
  },
  fx = {
    vents = { { 90, 0, -284 }, { -140, 6, -110, dark = true } },   -- cold vapour from the mouth and the pipe
    haze = { 0.78, 0.86, 1.0, 0.05 },
  },
  -- legends r2: the COLD LOOK (legends/LegendLook): frost creeping down the trail as soft decals (no cell steps), the
  -- frozen spring as a glossy sheet, drifts against the rock, snow-capped shrubs, falling snow, the cave mouth's breath
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -85, -53, 22, 15, 320, kind = "blot", c = { 150, 160, 176 }, a = 0.45 },
      { 42, -76, 15, 14, 313, kind = "pebbles", c = { 150, 160, 176 }, a = 0.63 },
      { 74, -198, 9, 9, 221, kind = "pebbles", c = { 150, 160, 176 }, a = 0.49 },
      { -95, 241, 10, 8, 342, kind = "pebbles", c = { 150, 160, 176 }, a = 0.46 },
      { 93, -237, 14, 8, 249, kind = "pebbles", c = { 150, 160, 176 }, a = 0.54 },
      { -10, -269, 24, 17, 314, kind = "blot", c = { 150, 160, 176 }, a = 0.60 },
      { 94, -238, 11, 11, 58, kind = "blot", c = { 150, 160, 176 }, a = 0.62 },
      { 37, -17, 15, 11, 234, kind = "blot", c = { 150, 160, 176 }, a = 0.63 },
      { -25, 296, 12, 8, 31, kind = "pebbles", c = { 150, 160, 176 }, a = 0.54 },
      { 8, -253, 16, 16, 116, kind = "pebbles", c = { 150, 160, 176 }, a = 0.53 },
      { 115, 49, 10, 7, 139, kind = "pebbles", c = { 150, 160, 176 }, a = 0.54 },
      { -118, -46, 13, 12, 240, kind = "blot", c = { 150, 160, 176 }, a = 0.45 },
      { 56, 205, 12, 9, 71, kind = "pebbles", c = { 150, 160, 176 }, a = 0.47 },
      { 34, 186, 10, 8, 76, kind = "blot", c = { 150, 160, 176 }, a = 0.58 },
      { 2, -109, 11, 8, 161, kind = "pebbles", c = { 150, 160, 176 }, a = 0.57 },
      { 38, 278, 18, 16, 69, kind = "blot", c = { 150, 160, 176 }, a = 0.61 },
      { 97, -210, 13, 10, 43, kind = "pebbles", c = { 150, 160, 176 }, a = 0.50 },
      { -71, 41, 14, 8, 105, kind = "blot", c = { 150, 160, 176 }, a = 0.53 },
      { -130, 12, 14, 13, 151, kind = "pebbles", c = { 150, 160, 176 }, a = 0.53 },
      { -123, -190, 12, 7, 158, kind = "pebbles", c = { 150, 160, 176 }, a = 0.65 },
      { -98, 25, 21, 16, 339, kind = "blot", c = { 150, 160, 176 }, a = 0.64 },
      { -67, -49, 13, 9, 99, kind = "pebbles", c = { 150, 160, 176 }, a = 0.63 },
      { 53, 6, 11, 10, 311, kind = "pebbles", c = { 150, 160, 176 }, a = 0.65 },
      { -75, -260, 19, 15, 46, kind = "blot", c = { 150, 160, 176 }, a = 0.68 },
      { -59, -83, 9, 9, 97, kind = "pebbles", c = { 150, 160, 176 }, a = 0.66 },
      { 71, 80, 25, 23, 273, kind = "blot", c = { 150, 160, 176 }, a = 0.50 },
      { -63, 244, 27, 18, 162, kind = "blot", c = { 150, 160, 176 }, a = 0.60 },
      { -125, -193, 22, 19, 122, kind = "blot", c = { 150, 160, 176 }, a = 0.47 },
      { 82, 83, 12, 8, 173, kind = "pebbles", c = { 150, 160, 176 }, a = 0.46 },
      { 25, -149, 19, 15, 28, kind = "blot", c = { 150, 160, 176 }, a = 0.60 },
      { -78, 204, 27, 21, 82, kind = "blot", c = { 150, 160, 176 }, a = 0.50 },
      { -55, 93, 12, 9, 252, kind = "blot", c = { 150, 160, 176 }, a = 0.54 },
      { 12, 203, 10, 8, 333, kind = "pebbles", c = { 150, 160, 176 }, a = 0.50 },
      { -57, -70, 27, 23, 11, kind = "blot", c = { 150, 160, 176 }, a = 0.68 },
      { 63, 123, 25, 16, 84, kind = "blot", c = { 150, 160, 176 }, a = 0.57 },
      { 14, -135, 15, 10, 116, kind = "pebbles", c = { 150, 160, 176 }, a = 0.48 },
      { 64, 149, 16, 11, 189, kind = "pebbles", c = { 150, 160, 176 }, a = 0.53 },
      { -103, 47, 17, 16, 102, kind = "blot", c = { 150, 160, 176 }, a = 0.69 },
      { -16, 87, 15, 12, 48, kind = "blot", c = { 150, 160, 176 }, a = 0.61 },
      { -82, 275, 11, 10, 293, kind = "pebbles", c = { 150, 160, 176 }, a = 0.59 },
      { -110, -226, 13, 8, 139, kind = "pebbles", c = { 150, 160, 176 }, a = 0.64 },
      { -13, -24, 15, 14, 34, kind = "blot", c = { 150, 160, 176 }, a = 0.53 },
      { 119, 69, 11, 10, 215, kind = "blot", c = { 150, 160, 176 }, a = 0.65 },
      { -109, 153, 17, 13, 158, kind = "blot", c = { 150, 160, 176 }, a = 0.59 },
      { 100, 96, 25, 19, 296, kind = "blot", c = { 150, 160, 176 }, a = 0.61 } },
    pools = { { 40, -196, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 } }, -- l11gen: lamp light on the ground
    rocks = { { 20, -127, 18, 18 }, { 2, -137, 4.5, 5 }, { 76, -142, 9, 6 }, { -29, -85, 4.5, 5 }, { 22, -85, 4.5, 5 }, { -88, -33, 9, 6 }, { -94, -43, 4.5, 5 }, { -20, -26, 4.5, 5 }, { -26, -29, 4.5, 5 }, { -102, 30, 12, 14 }, { -78, 36, 9, 6 }, { 27, 19, 8, 8 }, { 18, 34, 9, 6 }, { -39, 72, 9, 6 }, { 59, 127, 4.5, 5 }, { 78, 188, 9, 6 }, { 71, 197, 4.5, 5 }, { -142, 90, 9, 6 }, { -123, 93, 18, 18 }, { -123, 49, 18, 18 }, { -98, 93, 18, 18 }, { -98, 55, 8, 8 }, { 63, -31, 9, 6 }, { 83, -31, 8, 8 }, { 83, -64, 8, 8 }, { 113, -28, 12, 14 }, { 113, -65, 8, 8 }, { 131, -70, 18, 18 }, { -121, -201, 8, 8 }, { -91, -178, 9, 6 }, { -91, -201, 8, 8 }, { -73, -179, 9, 6 }, { -73, -202, 8, 8 }, { -47, -205, 18, 18 }, { 97, -176, 12, 14 }, { 97, -205, 12, 14 }, { 122, -172, 18, 18 }, { 12, -245, 8, 8 }, { -134, -22, 4.5, 5 }, { -124, -20, 4.5, 5 }, { 121, -140, 9, 6 }, { 133, -137, 4.5, 5 }, { 131, 127, 18, 18 }, { 118, 107, 4.5, 5 }, { 137, 143, 4.5, 5 }, { 117, 197, 9, 6 }, { 120, 192, 4.5, 5 }, { 134, 215, 4.5, 5 }, -- polishD: the stones as the cavern's own rock (were the desert kit's tan pieces)
       { -136, 100, 16, 40, lean = 0.25 }, { 138, -60, 18, 46, lean = -0.2 }, { -138, -232, 20, 52 }, { 136, -222, 18, 48 },
              { -128, 30, 10, 14, snow = true }, { 120, -150, 9, 12, snow = true },
              { -24, 120, 4, 4, snow = true }, { 30, 70, 3.5, 3 }, { -38, 20, 4, 4 }, { 28, -60, 3.5, 3, snow = true }, { -30, -140, 4.5, 5 },
              { 32, 160, 3, 3 }, { -28, 190, 3.5, 3, snow = true }, { 26, -100, 3, 3 } }, -- formations; the path's edging stones
    hideIce = true,
    ice = { { -132, 118, -76, 166, r = 18, soft = 6 },
            -- legends r4: the ICE type puzzle's walkway, frozen: a glossy sheet with soft rims over the kit's flat slab
            { -62, 132, -18, 168, r = 10, soft = 5, when = { flag = "lq01.spring_walk" } } },
    frost = { { -104, 142, 44, 0.55 }, { -70, 110, 26, 0.4 }, { 96, 30, 40, 0.45 }, { 70, 60, 24, 0.35 }, { -96, -112, 36, 0.55 },
              { 0, -150, 46, 0.55 }, { -40, -170, 30, 0.5 }, { 40, -170, 30, 0.5 }, { 60, -240, 60, 0.65 }, { 110, -270, 40, 0.6 },
              { -20, -60, 26, 0.3 }, { 30, -110, 30, 0.4 }, { -120, -40, 26, 0.4 }, { 126, -100, 28, 0.45 },
              -- legends r4 (coordinator's r3 review: the turf tiles showed their seams): rime decals over the seam crossings
              { -120, -120, 34, 0.5 }, { -60, -120, 34, 0.5 }, { 60, -120, 34, 0.5 }, { 120, -120, 34, 0.5 }, { -120, -60, 34, 0.5 }, { -60, -60, 34, 0.5 }, { 60, -60, 34, 0.5 },
              { 120, -60, 34, 0.5 }, { -120, 0, 34, 0.5 }, { -60, 0, 34, 0.5 }, { 60, 0, 34, 0.5 }, { 120, 0, 34, 0.5 }, { -120, 60, 34, 0.5 }, { -60, 60, 34, 0.5 },
              { 60, 60, 34, 0.5 }, { 120, 60, 34, 0.5 }, { -120, 120, 34, 0.5 }, { -60, 120, 34, 0.5 }, { 60, 120, 34, 0.5 }, { 120, 120, 34, 0.5 }, { -120, 180, 34, 0.5 },
              { -60, 180, 34, 0.5 }, { 60, 180, 34, 0.5 }, { 120, 180, 34, 0.5 }, { -120, 240, 34, 0.5 }, { -60, 240, 34, 0.5 }, { 60, 240, 34, 0.5 }, { 120, 240, 34, 0.5 } },
    drifts = { { -140, 196, 16, 22, 7 }, { 140, 186, 16, 26, 8 }, { -142, 40, 12, 26, 6 }, { 142, 100, 12, 22, 6 }, { -140, -120, 14, 30, 9 },
               { 140, -150, 14, 26, 9 }, { -100, -176, 30, 8, 7 }, { 100, -176, 30, 8, 7 }, { 30, -282, 26, 14, 10 }, { 140, -260, 14, 30, 11 },
               { 110, 66, 9, 9, 5, y = 9 }, { 128, 14, 8, 8, 4, y = 9 }, { -112, 190, 9, 8, 4, y = 9 } },
    icicles = { { -150, -184.5, -14, -184.5, 50, 22, 8 }, { 14, -184.5, 150, -184.5, 50, 22, 8 }, { 74, -279, 106, -279, 30, 8, 7 } },
    crystals = { { -128, -170, 10, n = 4 }, { 130, -176, 12 }, { 74, -268, 8, n = 3 } },
    snow = { rate = 70, x0 = -150, z0 = -300, x1 = 150, z1 = 250, top = 120, wind = 6 },
    mist = { { 90, -270, 40 }, { 0, -170, 50 } },
    sparkle = 3,
    grade = { 0.62, 0.78, 1.0, 0.06, vignette = 0.35 },
  },
  legendHide = { { id = "spring_walk", when = { flag = "lq01.spring_walk" } } }, -- legends r4: the slab hidden under the sheet
  doors = {
    { id = "trail_out", x = 0, y = 0, z = 228, r = 12, to = { room = "D2_out", entry = 1, at = { -66, 25, 90 } } },
    { id = "to_hollow", x = 90, y = 0, z = -290, r = 12, to = { room = "plus:lq01_ice1", entry = 1 } },
  },
  zones = { { id = "trail_wild", x = 60, y = 0, z = 120, w = 80, d = 140, h = 40, table = "dex_areas.mtb_trails_day", rate = 0.03 } },
  triggers = {
    { id = "clue1", x = -66, y = 0, z = 142, w = 26, d = 40, script = "lq01.clue1", when = { flag = "lq01.asked" } },
    { id = "clue2", x = 80, y = 0, z = 20, w = 34, d = 40, script = "lq01.clue2", when = { flag = "lq01.asked" } },
    { id = "clue3", x = -100, y = 0, z = -112, w = 40, d = 40, script = "lq01.clue3", when = { flag = "lq01.asked" } },
    { id = "leave", x = 0, y = 0, z = 206, w = 60, d = 14, script = "lq01.leave", when = { flag = "lq01.articuno_ko" } },
  },
  obstacles = {
    { id = "spring_walk", kind = "type", thing = "ice_walk", x = -40, y = 0, z = 150, f = 90, w = 32, d = 40, flag = "lq01.spring_walk", look = "lq01.tp_spring", item = 23, n = 1, lend = false }, -- legends r2: ICE type puzzle (optional find)
    { id = "frozen_spring", kind = "ice", x = -104, y = 0, z = 142, w = 56, d = 48 },   -- the spring frozen solid (blocked: a look, not a slide)
    { id = "frost_boulder", kind = "boulder", x = 0, y = 0, z = -190, look = "lq01.boulder_note", piece = "desert.boulder_c", scale = 1.6 },
    { id = "trail_sign", kind = "sign", x = 30, y = 0, z = 196, f = 0, look = "lq01.trail_title", color = { 200, 220, 240 }, piece = "original3.signpost_old" }, -- legends r2: the disc signpost
  },
  npcs = {
    { id = "lq01_scout", char = 30, x = -40, y = 0, z = -168, f = 90, trainer = "lq01.scout", sight = 60, name = "lq01.scout_name", when = GATE },
  },
  props = {
    { id = "pD2_d1", piece = "mt_battle.bush_b", x = 24, y = 0, z = 164, f = 285, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "mt_battle.fern_cluster_a", x = 19, y = 0, z = 131, f = 15, scale = 0.68, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.rock_shards", x = -23, y = 0, z = 117, f = 150, scale = 0.78, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.bush_c", x = 2, y = 0, z = 114, f = 120, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "mt_battle.bush_b", x = 90, y = 8, z = 163, f = 90, scale = 0.85, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "mt_battle.fern_cluster_a", x = -15, y = 0, z = 87, f = 180, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 222, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 222, f = 0, solid = false }, -- polishD way-out marker
    -- polishD (removed) { id = "l11_1", piece = "original3.basalt_rock", x = 20, y = 0, z = -127, f = 246, scale = 0.54 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_2", piece = "original3.basalt_rock", x = 2, y = 0, z = -137, f = 313, scale = 0.32, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_3", piece = "original3.basalt_rock", x = 76, y = 0, z = -142, f = 180, scale = 0.35 }, -- l11gen -- polishD
    { id = "l11_4", piece = "mt_battle.bush_c", x = 70, y = 0, z = -159, f = 195, scale = 0.80 }, -- l11gen
    { id = "l11_5", piece = "mt_battle.bush_b", x = -32, y = 0, z = -96, f = 192, scale = 0.73 }, -- l11gen
    -- polishD (removed) { id = "l11_6", piece = "original3.basalt_rock", x = -29, y = 0, z = -85, f = 308, scale = 0.32, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_7", piece = "original3.basalt_rock", x = 22, y = 0, z = -85, f = 17, scale = 0.36, solid = false }, -- l11gen -- polishD
    { id = "l11_8", piece = "mt_battle.bush_c", x = 34, y = 0, z = -91, f = 219, scale = 0.80 }, -- l11gen
    -- polishD (removed) { id = "l11_9", piece = "original3.basalt_rock", x = -88, y = 0, z = -33, f = 213, scale = 0.29 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_10", piece = "original3.basalt_rock", x = -94, y = 0, z = -43, f = 268, scale = 0.32, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_11", piece = "original3.basalt_rock", x = -20, y = 0, z = -26, f = 342, scale = 0.33, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_12", piece = "original3.basalt_rock", x = -26, y = 0, z = -29, f = 95, scale = 0.32, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_13", piece = "original3.basalt_rock", x = -102, y = 0, z = 30, f = 163, scale = 0.65 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_14", piece = "original3.basalt_rock", x = -78, y = 0, z = 36, f = 192, scale = 0.36 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_15", piece = "original3.basalt_rock", x = 27, y = 0, z = 19, f = 33, scale = 0.68 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_16", piece = "original3.basalt_rock", x = 18, y = 0, z = 34, f = 130, scale = 0.36 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_17", piece = "original3.basalt_rock", x = -39, y = 0, z = 72, f = 145, scale = 0.37 }, -- l11gen -- polishD
    { id = "l11_18", piece = "mt_battle.bush_b", x = 13, y = 0, z = 93, f = 83, scale = 0.81 }, -- l11gen
    { id = "l11_19", piece = "mt_battle.bush_c", x = 31, y = 0, z = 98, f = 44, scale = 0.80 }, -- l11gen
    -- polishD (removed) { id = "l11_20", piece = "original3.basalt_rock", x = 59, y = 0, z = 127, f = 128, scale = 0.28, solid = false }, -- l11gen -- polishD
    { id = "l11_21", piece = "mt_battle.bush_c", x = 72, y = 0, z = 131, f = 306, scale = 0.80 }, -- l11gen
    -- polishD (removed) { id = "l11_22", piece = "original3.basalt_rock", x = 78, y = 0, z = 188, f = 152, scale = 0.30 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_23", piece = "original3.basalt_rock", x = 71, y = 0, z = 197, f = 86, scale = 0.32, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_24", piece = "original3.basalt_rock", x = -142, y = 0, z = 90, f = 180, scale = 0.27 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_25", piece = "original3.basalt_rock", x = -123, y = 0, z = 93, f = 142, scale = 0.38 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_26", piece = "original3.basalt_rock", x = -123, y = 0, z = 49, f = 239, scale = 0.47 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_27", piece = "original3.basalt_rock", x = -98, y = 0, z = 93, f = 80, scale = 0.39 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_28", piece = "original3.basalt_rock", x = -98, y = 0, z = 55, f = 317, scale = 0.46 }, -- l11gen -- polishD
    { id = "l11_29", piece = "mt_battle.bush_b", x = -69, y = 0, z = 90, f = 230, scale = 0.58 }, -- l11gen
    { id = "l11_30", piece = "mt_battle.bush_b", x = -69, y = 0, z = 55, f = 78, scale = 0.48 }, -- l11gen
    -- polishD (removed) { id = "l11_31", piece = "original3.basalt_rock", x = 63, y = 0, z = -31, f = 25, scale = 0.23 }, -- l11gen -- polishD
    { id = "l11_32", piece = "mt_battle.bush_b", x = 63, y = 0, z = -66, f = 100, scale = 0.62 }, -- l11gen
    -- polishD (removed) { id = "l11_33", piece = "original3.basalt_rock", x = 83, y = 0, z = -31, f = 172, scale = 0.39, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_34", piece = "original3.basalt_rock", x = 83, y = 0, z = -64, f = 95, scale = 0.36, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_35", piece = "original3.basalt_rock", x = 113, y = 0, z = -28, f = 62, scale = 0.41 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_36", piece = "original3.basalt_rock", x = 113, y = 0, z = -65, f = 142, scale = 0.50 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_37", piece = "original3.basalt_rock", x = 131, y = 0, z = -70, f = 250, scale = 0.45 }, -- l11gen -- polishD
    { id = "l11_38", piece = "mt_battle.bush_b", x = -142, y = 0, z = -178, f = 332, scale = 0.70 }, -- l11gen
    { id = "l11_39", piece = "mt_battle.bush_b", x = -121, y = 0, z = -179, f = 52, scale = 0.50 }, -- l11gen
    -- polishD (removed) { id = "l11_40", piece = "original3.basalt_rock", x = -121, y = 0, z = -201, f = 126, scale = 0.48 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_41", piece = "original3.basalt_rock", x = -91, y = 0, z = -178, f = 283, scale = 0.28 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_42", piece = "original3.basalt_rock", x = -91, y = 0, z = -201, f = 9, scale = 0.51 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_43", piece = "original3.basalt_rock", x = -73, y = 0, z = -179, f = 337, scale = 0.21, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_44", piece = "original3.basalt_rock", x = -73, y = 0, z = -202, f = 9, scale = 0.53 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_45", piece = "original3.basalt_rock", x = -47, y = 0, z = -205, f = 171, scale = 0.36 }, -- l11gen -- polishD
    { id = "l11_46", piece = "mt_battle.bush_b", x = 46, y = 0, z = -178, f = 75, scale = 0.55 }, -- l11gen
    { id = "l11_47", piece = "mt_battle.bush_b", x = 76, y = 0, z = -178, f = 304, scale = 0.68 }, -- l11gen
    { id = "l11_48", piece = "mt_battle.bush_b", x = 76, y = 0, z = -201, f = 44, scale = 0.52 }, -- l11gen
    -- polishD (removed) { id = "l11_49", piece = "original3.basalt_rock", x = 97, y = 0, z = -176, f = 209, scale = 0.44 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_50", piece = "original3.basalt_rock", x = 97, y = 0, z = -205, f = 46, scale = 0.49 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_51", piece = "original3.basalt_rock", x = 122, y = 0, z = -172, f = 342, scale = 0.54 }, -- l11gen -- polishD
    { id = "l11_52", piece = "mt_battle.bush_b", x = 122, y = 0, z = -202, f = 8, scale = 0.64 }, -- l11gen
    { id = "l11_53", piece = "mt_battle.bush_b", x = -138, y = 0, z = -244, f = 225, scale = 0.60 }, -- l11gen
    { id = "l11_54", piece = "mt_battle.bush_b", x = -9, y = 0, z = -244, f = 21, scale = 0.68 }, -- l11gen
    -- polishD (removed) { id = "l11_55", piece = "original3.basalt_rock", x = 12, y = 0, z = -245, f = 253, scale = 0.42, solid = false }, -- l11gen -- polishD
    { id = "l11_56", piece = "mt_battle.bush_b", x = -134, y = 0, z = -34, f = 269, scale = 0.78 }, -- l11gen
    -- polishD (removed) { id = "l11_57", piece = "original3.basalt_rock", x = -134, y = 0, z = -22, f = 249, scale = 0.44, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_58", piece = "original3.basalt_rock", x = -124, y = 0, z = -20, f = 101, scale = 0.29, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_59", piece = "original3.basalt_rock", x = 121, y = 0, z = -140, f = 53, scale = 0.48 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_60", piece = "original3.basalt_rock", x = 133, y = 0, z = -137, f = 357, scale = 0.43, solid = false }, -- l11gen -- polishD
    { id = "l11_61", piece = "mt_battle.bush_c", x = 118, y = 0, z = -116, f = 151, scale = 1.03 }, -- l11gen
    -- polishD (removed) { id = "l11_62", piece = "original3.basalt_rock", x = 131, y = 0, z = 127, f = 118, scale = 0.48 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_63", piece = "original3.basalt_rock", x = 118, y = 0, z = 107, f = 346, scale = 0.36, solid = false }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_64", piece = "original3.basalt_rock", x = 137, y = 0, z = 143, f = 194, scale = 0.30, solid = false }, -- l11gen -- polishD
    { id = "l11_65", piece = "mt_battle.bush_b", x = 118, y = 0, z = 176, f = 94, scale = 0.87 }, -- l11gen
    -- polishD (removed) { id = "l11_66", piece = "original3.basalt_rock", x = 117, y = 0, z = 197, f = 28, scale = 0.44 }, -- l11gen -- polishD
    -- polishD (removed) { id = "l11_67", piece = "original3.basalt_rock", x = 120, y = 0, z = 192, f = 38, scale = 0.32, solid = false }, -- l11gen -- polishD
    { id = "l11_68", piece = "mt_battle.bush_b", x = 129, y = 0, z = 228, f = 182, scale = 0.92 }, -- l11gen
    -- polishD (removed) { id = "l11_69", piece = "original3.basalt_rock", x = 134, y = 0, z = 215, f = 44, scale = 0.43, solid = false }, -- l11gen -- polishD
    { id = "tr_shrub1", piece = "mt_battle.bush_a", x = 110, y = 0, z = 66, f = 0, solid = false }, -- legends r2: snow-capped shrubs (the cap is a LegendLook drift)
    { id = "tr_shrub2", piece = "mt_battle.bush_c", x = 128, y = 0, z = 14, f = 60, solid = false }, -- legends r2
    { id = "tr_shrub3", piece = "mt_battle.bush_b", x = -112, y = 0, z = 190, f = 30, solid = false }, -- legends r2
    { id = "tr_pine1", piece = "original3.orre_pine", x = 110, y = 0, z = 60, f = 0 },
    { id = "tr_pine2", piece = "original3.orre_pine", x = 128, y = 0, z = 10, f = 40 },
    { id = "tr_pine3", piece = "original3.orre_pine", x = 76, y = 0, z = 70, f = 80 },
    { id = "tr_pine4", piece = "original3.orre_pine", x = -128, y = 0, z = 220, f = 20 },
    { id = "tr_pine5", piece = "original3.orre_pine", x = 130, y = 0, z = 150, f = 70 },
    { id = "tr_shards", scale = 1, piece = "desert.rock_shards", x = -40, y = 0, z = -230, f = 0 }, -- polishD
    { id = "tr_pipe1", piece = "cipher_lab.pipe_post_a", x = -142, y = 0, z = -112, f = 90 },
    { id = "tr_pipe2", piece = "cipher_lab.pipe_post_b", x = -60, y = 0, z = -240, f = 0 },
    { id = "tr_pipe3", piece = "cipher_lab.pipe_post_a", x = 60, y = 0, z = -268, f = 0 },
    { id = "tr_lamp", piece = "lights.barrel_lantern", x = 40, y = 0, z = -200, f = 0 },
    { id = "tr_crates", piece = "cipher_lab.metal_crates", x = -100, y = 0, z = -240, f = 10 },
  },
  finds = {
    { id = "lq01_trail_f1", x = -132, z = 188, item = 24, n = 1, hidden = true },   -- REVIVE (the disc item row 24), hidden by the pines -- polishD
  },
}
