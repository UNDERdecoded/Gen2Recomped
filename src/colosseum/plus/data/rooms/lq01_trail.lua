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
    kind = "canyon", x0 = -150, z0 = -300, x1 = 150, z1 = 330,   -- (z 244..330: the trail behind the camera, not walked)
    dress = { floor = GRASS, wall = ROCK, trim = ROCK, plate = ROCK },
    polish = { faces = { inset = 5, peaks = 20, tint = { 176, 182, 196 } }, scree = { n = 4, r = 7, h = 6 }, -- legends r2: cliff faces with height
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
    rocks = { { -136, 100, 16, 40, lean = 0.25 }, { 138, -60, 18, 46, lean = -0.2 }, { -138, -232, 20, 52 }, { 136, -222, 18, 48 },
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
    { id = "trail_out", x = 0, y = 0, z = 228, r = 12, to = { room = "D2_out", entry = 1, at = { -70, 80, 90 } } },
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
    { id = "tr_shrub1", piece = "mt_battle.bush_a", x = 110, y = 0, z = 66, f = 0, solid = false }, -- legends r2: snow-capped shrubs (the cap is a LegendLook drift)
    { id = "tr_shrub2", piece = "mt_battle.bush_c", x = 128, y = 0, z = 14, f = 60, solid = false }, -- legends r2
    { id = "tr_shrub3", piece = "mt_battle.bush_b", x = -112, y = 0, z = 190, f = 30, solid = false }, -- legends r2
    { id = "tr_pine1", piece = "original3.orre_pine", x = 110, y = 0, z = 60, f = 0 },
    { id = "tr_pine2", piece = "original3.orre_pine", x = 128, y = 0, z = 10, f = 40 },
    { id = "tr_pine3", piece = "original3.orre_pine", x = 76, y = 0, z = 70, f = 80 },
    { id = "tr_pine4", piece = "original3.orre_pine", x = -128, y = 0, z = 220, f = 20 },
    { id = "tr_pine5", piece = "original3.orre_pine", x = 130, y = 0, z = 150, f = 70 },
    { id = "tr_shards", piece = "desert.rock_shards", x = -40, y = 0, z = -230, f = 0 },
    { id = "tr_pipe1", piece = "cipher_lab.pipe_post_a", x = -142, y = 0, z = -112, f = 90 },
    { id = "tr_pipe2", piece = "cipher_lab.pipe_post_b", x = -60, y = 0, z = -240, f = 0 },
    { id = "tr_pipe3", piece = "cipher_lab.pipe_post_a", x = 60, y = 0, z = -268, f = 0 },
    { id = "tr_lamp", piece = "lights.barrel_lantern", x = 40, y = 0, z = -200, f = 0 },
    { id = "tr_crates", piece = "cipher_lab.metal_crates", x = -100, y = 0, z = -240, f = 10 },
  },
  finds = {
    { id = "trail_f1", x = -140, z = 196, item = 24, n = 1, hidden = true },   -- REVIVE (the disc item row 24), hidden by the pines
  },
}
