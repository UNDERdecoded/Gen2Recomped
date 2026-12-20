-- COLOSSEUM+ LEGENDS round 9 room "plus:i5_ridge": ECHO RIDGE - the first of MT. BATTLE's old SIDE TRAILS (COLOSSEUM_PLUS.md
-- 9 #8, chapter I5 "Valley Echoes"; LQ01's Frostline Trail is the other), out of the plaza's north-east corner (D2_out).
-- A NEW outdoor layout (hm/HmGround `canyon`) ASSEMBLED IN THE ORRE LOOK BY REFERENCE: the plaza lawns' own turf (D2_out)
-- for the meadows, Mt. Battle's grey dust for the worn trail, the valley sheet's rock (D2_valley_1 / D2_magma_1) for the
-- canyon faces with height (polish/PolishTerrain faces + scree), walked RELIEF (grass knolls, the ridge's shoulders); the
-- disc's Mt. Battle bushes / ferns / flowers, the Relic Forest's pines and moss rocks, desert rock stacks as the CAIRNS.
-- The way (south -> north): the trail's foot (the rangers' trail box; CAIRN 1 west; HIKER WALT on the knoll; Tobin's first
-- LOGBOOK page, SQ30) -> the meadow; east, behind a GULLY, the climber's shelf (SQ32: a rope flown across - TYPE PUZZLE
-- FLYING) -> ECHO RIDGE across the trail, its one cleft choked by a fallen slab (TYPE PUZZLE ROCK: propped on a pillar) ->
-- the high meadow (CLIMBER ODA; CASS the zone breaker, SQ31; CAIRN 2) -> the saddle north to the overlook (plus:i5_vista).
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }  -- the valley meadow grass (Agate's, as the Day-Care hillside: it tiles without the plaza turf's seams)
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }              -- Mt. Battle's grey dust
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }          -- the valley's grey rock
local VALLEY = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 64 }       -- the valley sheet
local ASKED = { flag = "i5.asked" }
return {
  kind = "room",
  id = "plus:i5_ridge",
  base = "M1_houseA_1F",
  title = "ECHO RIDGE",
  -- 1 = in from Mt. Battle's plaza (south); 2 = back from the overlook (the saddle, north)
  entries = { { 0, 0, 200, 180 }, { 0, 0, -262, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -320, x1 = 200, z1 = 330,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: the ridge / shelf walls hid Wes): drawn as low rock shelves (polish/PolishEdge; collision unchanged)
    blocks = { { -200, 244, 200, 330 } },                 -- (behind the camera, not walked)
    walls = {
      -- ECHO RIDGE across the trail at z -40: one cleft (x -18..18), the fallen slab in it
      { -200, -52, -18, -28, 44 }, { 18, -52, 200, -28, 44 },
      -- the CLIMBER'S SHELF (east, SQ32): walled off from the meadow, its one way in the gully at z 66..94 (the rope)
      { 110, 20, 200, 30, 40 }, { 110, 130, 200, 140, 40 }, { 110, 30, 122, 66, 40 }, { 110, 94, 122, 130, 40 },
      -- the saddle north to the overlook: shoulders either side
      { -200, -320, -30, -290, 54 }, { 30, -320, 200, -290, 54 },
    },
    dress = { floor = GRASS, wall = ROCK, trim = ROCK, plate = VALLEY },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 150, 172, 128 }, hold = 0.5 } }, -- legends r10 (the 70 u south wall filled the zoomed-out frame): a low lip, the land falls away (polish/PolishEdge)
      faces = { inset = 1, peaks = 4, tint = { 180, 170, 160 } }, -- legends r10: a thin skin behind the cliff models (the old 5 u skin stood in front of their tops); the low shelves keep it scree = { n = 5, r = 8, h = 6 },
      -- the TRAIL as soft-edged worn dust over the turf (no hard strip), sunk a little
      surfaces = { trail = DUST },
      trails = {
        { pts = { { 0, 236 }, { -14, 170 }, { -24, 110 }, { 6, 50 }, { 0, -40 }, { -20, -120 }, { 10, -200 }, { 0, -292 } }, w = 20, lift = 1.0, tint = { 196, 190, 176 } },
        { pts = { { -14, 150 }, { -60, 128 } }, w = 12, lift = 1.0, tint = { 190, 184, 170 } },                -- to cairn 1
        { pts = { { 4, -170 }, { 60, -164 } }, w = 12, lift = 1.0, tint = { 190, 184, 170 } },                 -- to cairn 2
      },
      -- grass KNOLLS and the ridge's shoulders, walked; flat pads where people, puzzles, cairns, doors and signs stand
      relief = { seed = 59, noise = { amp = 1.8, scale = 42 }, trails = 1.4,
        mounds = { --[[l11]]{ -161, 9, 26, 38, 8, -16 }, { -174, 96, 26, 44, 8, 19 }, { 170, -260, 27, 32, 10, -13 }, { 164, -162, 26, 44, 11, 2 }, { 173, -90, 28, 40, 7, -5 }, --[[/l11]]{ -150, 190, 44, 26, 12, 20 }, { 150, 200, 40, 24, 10, -15 }, { 60, 110, 36, 26, 9, 30 }, { -150, 40, 40, 34, 14, 10 },
          { -140, -170, 44, 30, 16, -20 }, { 140, -190, 46, 28, 16, 15 }, { 100, -100, 32, 20, 8, -30 }, { -110, -100, 28, 22, 9, 0 },
          { 160, 70, 24, 30, 6, 0 }, { -60, 40, 22, 14, 5, -20 }, { 140, -250, 40, 20, 14, 0 }, { -140, -250, 40, 20, 14, 0 } },
        ridges = { { pts = { { -200, -16 }, { -120, -14 }, { -40, -18 } }, w = 18, h = 8 }, { pts = { { 40, -18 }, { 120, -14 }, { 200, -16 } }, w = 18, h = 8 },
                   { pts = { { -200, -64 }, { -110, -66 }, { -40, -62 } }, w = 16, h = 6 }, { pts = { { 40, -62 }, { 110, -66 }, { 200, -64 } }, w = 16, h = 6 } },
        flat = { { 0, 200, 26 }, { 44, 186, 14 }, { -70, 120, 20 }, { 40, 120, 18 }, { 0, -40, 26 }, { -60, -120, 18 }, { 70, -170, 20 },
          { -120, -200, 18 }, { 0, -262, 24 }, { 48, -86, 14 }, { 116, 80, 18 }, { 160, 80, 22 }, { 30, 196, 14 }, { -150, 60, 12 }, { 170, 60, 12 }, { 40, 200, 12 } },
        shade = { k = 0.3 } } },
    clear = { 0.62, 0.72, 0.84 },
    light = { amb = { 0.6, 0.62, 0.62 }, inf = { { 0.35, 0.85, 0.4, 0.98, 0.95, 0.86 } } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, grass = GRASS },
      cliffs = { surface = "rock" },
      lumps = { { x = -196, z = 210, r = 18, h = 12 }, { x = 196, z = 200, r = 16, h = 10 }, { x = -196, z = -130, r = 16, h = 11 },
                { x = 196, z = -110, r = 18, h = 12 }, { x = -60, z = -280, r = 14, h = 9 }, { x = 60, z = -280, r = 14, h = 9 } },
    },
  },
  fx = { haze = { 0.82, 0.88, 0.96, 0.04 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 164, -6, 18, 15, 196, kind = "blot", c = { 58, 66, 40 }, a = 0.61 },
      { -62, -297, 9, 8, 89, kind = "pebbles", c = { 58, 66, 40 }, a = 0.54 },
      { -176, 99, 25, 19, 149, kind = "blot", c = { 58, 66, 40 }, a = 0.69 },
      { -68, -196, 13, 8, 65, kind = "blot", c = { 58, 66, 40 }, a = 0.64 },
      { -79, -279, 27, 26, 108, kind = "blot", c = { 58, 66, 40 }, a = 0.51 },
      { -102, -27, 10, 8, 27, kind = "pebbles", c = { 58, 66, 40 }, a = 0.69 },
      { -123, 199, 28, 24, 222, kind = "blot", c = { 58, 66, 40 }, a = 0.64 },
      { 54, 221, 10, 7, 137, kind = "blot", c = { 58, 66, 40 }, a = 0.63 },
      { 55, -292, 21, 18, 318, kind = "blot", c = { 58, 66, 40 }, a = 0.49 },
      { 151, 259, 26, 24, 80, kind = "blot", c = { 58, 66, 40 }, a = 0.68 },
      { -171, -194, 21, 20, 86, kind = "blot", c = { 58, 66, 40 }, a = 0.57 },
      { -29, 184, 16, 11, 73, kind = "blot", c = { 58, 66, 40 }, a = 0.69 },
      { 2, 5, 16, 11, 15, kind = "blot", c = { 58, 66, 40 }, a = 0.51 },
      { -168, 242, 18, 12, 326, kind = "blot", c = { 58, 66, 40 }, a = 0.46 },
      { -62, 123, 19, 17, 201, kind = "blot", c = { 58, 66, 40 }, a = 0.69 },
      { -48, 147, 11, 8, 37, kind = "blot", c = { 58, 66, 40 }, a = 0.49 },
      { -77, 29, 23, 20, 121, kind = "blot", c = { 58, 66, 40 }, a = 0.52 },
      { -32, 224, 15, 12, 28, kind = "blot", c = { 58, 66, 40 }, a = 0.48 },
      { -96, -180, 12, 10, 71, kind = "blot", c = { 58, 66, 40 }, a = 0.65 },
      { -4, 8, 17, 17, 303, kind = "blot", c = { 58, 66, 40 }, a = 0.63 },
      { -136, -227, 14, 11, 70, kind = "pebbles", c = { 58, 66, 40 }, a = 0.62 },
      { -50, 243, 10, 7, 85, kind = "blot", c = { 58, 66, 40 }, a = 0.63 },
      { -156, -25, 18, 18, 168, kind = "blot", c = { 58, 66, 40 }, a = 0.64 },
      { -128, 152, 14, 10, 211, kind = "pebbles", c = { 58, 66, 40 }, a = 0.54 },
      { -99, -223, 21, 19, 318, kind = "blot", c = { 58, 66, 40 }, a = 0.70 },
      { 157, 192, 23, 17, 63, kind = "blot", c = { 58, 66, 40 }, a = 0.55 },
      { -86, 79, 28, 17, 238, kind = "blot", c = { 58, 66, 40 }, a = 0.54 },
      { 88, 237, 27, 24, 283, kind = "blot", c = { 58, 66, 40 }, a = 0.48 },
      { 118, -194, 22, 15, 49, kind = "blot", c = { 58, 66, 40 }, a = 0.67 },
      { 7, -151, 16, 10, 308, kind = "pebbles", c = { 58, 66, 40 }, a = 0.47 },
      { 151, 142, 24, 18, 166, kind = "blot", c = { 58, 66, 40 }, a = 0.45 },
      { -5, 126, 27, 23, 310, kind = "blot", c = { 58, 66, 40 }, a = 0.47 },
      { -24, -273, 13, 12, 231, kind = "blot", c = { 58, 66, 40 }, a = 0.56 },
      { -153, -160, 13, 12, 145, kind = "pebbles", c = { 58, 66, 40 }, a = 0.69 },
      { 84, 29, 12, 9, 191, kind = "blot", c = { 58, 66, 40 }, a = 0.46 },
      { 147, 281, 16, 12, 339, kind = "blot", c = { 58, 66, 40 }, a = 0.59 },
      { 71, -147, 18, 13, 16, kind = "blot", c = { 58, 66, 40 }, a = 0.55 },
      { -45, -213, 23, 14, 257, kind = "blot", c = { 58, 66, 40 }, a = 0.66 },
      { 179, 19, 14, 9, 227, kind = "blot", c = { 58, 66, 40 }, a = 0.65 },
      { -165, -289, 10, 8, 182, kind = "pebbles", c = { 58, 66, 40 }, a = 0.52 },
      { 1, -90, 12, 9, 233, kind = "pebbles", c = { 58, 66, 40 }, a = 0.69 },
      { -70, -61, 14, 12, 314, kind = "blot", c = { 58, 66, 40 }, a = 0.48 },
      { 13, 66, 9, 6, 82, kind = "pebbles", c = { 58, 66, 40 }, a = 0.59 },
      { -66, -181, 16, 12, 0, kind = "blot", c = { 58, 66, 40 }, a = 0.57 },
      { 120, 183, 18, 13, 10, kind = "blot", c = { 58, 66, 40 }, a = 0.49 },
      { 76, -2, 19, 17, 45, kind = "blot", c = { 58, 66, 40 }, a = 0.58 },
      { -148, 46, 16, 14, 88, kind = "pebbles", c = { 58, 66, 40 }, a = 0.55 },
      { 113, 59, 15, 14, 254, kind = "blot", c = { 58, 66, 40 }, a = 0.57 },
      { 77, -44, 27, 25, 77, kind = "blot", c = { 58, 66, 40 }, a = 0.46 },
      { -179, -15, 9, 9, 98, kind = "pebbles", c = { 58, 66, 40 }, a = 0.53 },
      { 163, -191, 15, 15, 278, kind = "blot", c = { 58, 66, 40 }, a = 0.60 },
      { -167, 154, 25, 17, 93, kind = "blot", c = { 58, 66, 40 }, a = 0.67 },
      { -112, 230, 19, 16, 7, kind = "blot", c = { 58, 66, 40 }, a = 0.49 },
      { -156, 68, 17, 11, 293, kind = "blot", c = { 58, 66, 40 }, a = 0.60 },
      { 168, 42, 20, 12, 214, kind = "blot", c = { 58, 66, 40 }, a = 0.51 },
      { -5, -32, 9, 7, 72, kind = "pebbles", c = { 58, 66, 40 }, a = 0.66 },
      { -11, 232, 10, 7, 104, kind = "pebbles", c = { 58, 66, 40 }, a = 0.61 },
      { -19, -247, 14, 10, 196, kind = "pebbles", c = { 58, 66, 40 }, a = 0.65 },
      { 19, -149, 15, 11, 101, kind = "pebbles", c = { 58, 66, 40 }, a = 0.54 },
      { -29, 209, 8, 8, 267, kind = "pebbles", c = { 58, 66, 40 }, a = 0.62 },
      { -143, 166, 15, 12, 200, kind = "blot", c = { 58, 66, 40 }, a = 0.51 },
      { -7, 203, 9, 34, 168, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -19, 140, 9, 30, 171, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -9, 80, 9, 34, -153, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 3, 5, 9, 45, 176, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -10, -80, 9, 41, 166, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -5, -160, 9, 43, -159, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 5, -246, 9, 46, 174, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { 30, -256, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 } }, -- l11gen: lamp light on the ground
    birds = { { 97, -128, 130, 110, n = 4, speed = 0.3, c = { 40, 36, 40 } }, { 75, 66, 160, 150, n = 2, speed = -0.22, c = { 40, 36, 40 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -200, z0 = -320, x1 = 200, z1 = 330, h = 34, c = { 1.0, 1.0, 0.9 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    -- mountain air: a thin haze in the low ground, a cool clear grade
    mist = { { -120, 160, 60, c = { 0.9, 0.94, 1.0 }, a = 0.08 }, { 140, -200, 60, c = { 0.9, 0.94, 1.0 }, a = 0.08 } },
    grade = { 0.94, 0.98, 1.02, 0.04, vignette = 0.22 },
    cam = { dist = 220, pitch = 0.6 }, -- the framing camera (legends/LegendLook): the trail ahead, the ridge and its people in view
  },
  obstacles = {
    -- the fallen SLAB in the ridge's cleft (TYPE PUZZLE: ROCK - propped on a stone pillar; the loan POKeMON otherwise)
    { id = "i5_rubble", kind = "type", thing = "rubble", x = 0, y = 0, z = -40, f = 0, w = 36, d = 24, h = 22, flag = "i5.rubble",
      look = "i5.rubble_look", hint = "i5.rubble_hint", solvedLine = "i5.rubble_solved", doneLook = "i5.rubble_done", when = ASKED },
    -- the GULLY before the climber's shelf (SQ32; TYPE PUZZLE: FLYING - a rope flown across: a rope bridge)
    { id = "sq32_rope", kind = "type", thing = "rope_line", x = 116, y = 0, z = 80, f = 90, w = 28, d = 14, flag = "sq32.rope",
      look = "sq32.rope_look", hint = "sq32.rope_hint", solvedLine = "sq32.rope_solved", doneLook = "sq32.rope_done" },
    { id = "ridge_sign", kind = "sign", x = 30, y = 0, z = 196, f = 0, look = "i5.ridge_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "i5_hiker", char = 12, x = 40, y = 0, z = 116, f = 270, trainer = "i5.hiker", sight = 60, name = "i5.hiker_name" },
    { id = "i5_climber", char = 13, x = -60, y = 0, z = -116, f = 90, trainer = "i5.climber", sight = 60, name = "i5.climber_name" },
    -- SQ31 "Zone Breaker": CASS on the high meadow
    { id = "sq31_cass", char = 11, x = -120, y = 0, z = -196, f = 90, talk = "sq31.talk_cass", name = "sq31.cass_name",
      when = { all = { ASKED, { flag = "sq31.done", is = false } } } },
    -- SQ32 "Lost Climber": LARK on her shelf (gone once rescued)
    { id = "sq32_lark", char = 18, x = 166, y = 0, z = 92, f = 270, talk = "sq32.talk_lark", name = "sq32.lark_name",
      when = { flag = "sq32.rescued", is = false } },
  },
  triggers = {
    { id = "i5_aid_ridge", x = 44, y = 0, z = 186, w = 10, d = 8, script = "i5.first_aid" },        -- the rangers' trail box at the foot
    { id = "i5_aid_ridge2", x = 44, y = 0, z = -86, w = 10, d = 8, script = "i5.first_aid" },       -- and one past the cleft (round 9 play: a whiteout at CASS after the hiker / the climber, no PC up here)
    { id = "i5_ridge_in", x = 0, y = 0, z = 186, w = 40, d = 14, script = "i5.trail" },
    { id = "i5_cairn1", x = -70, y = 0, z = 132, w = 20, d = 12, script = "i5.cairn1", when = ASKED },
    { id = "i5_cairn2", x = 70, y = 0, z = -158, w = 20, d = 12, script = "i5.cairn2", when = ASKED },
    -- SQ32: LARK's call across the gully (the meadow side)
    { id = "sq32_call", x = 92, y = 0, z = 80, w = 14, d = 40, script = "sq32.call", when = { all = { { flag = "i5.asked" }, { flag = "sq32.asked", is = false } } } },
    -- SQ30: Tobin's logbook pages
    { id = "sq30_p1", x = -150, y = 0, z = 60, w = 12, d = 12, script = "sq30.p1", when = { flag = "i5.asked" } },
    { id = "sq30_p2", x = 170, y = 0, z = 60, w = 12, d = 12, script = "sq30.p2", when = { flag = "i5.asked" } },
  },
  zones = {
    { id = "i5_ridge_wild_s", x = -150, y = 0, z = 190, w = 40, d = 40, h = 30, table = "dex_areas.mtb_trails_day", rate = 0.03 },
    { id = "i5_ridge_wild_n", x = 140, y = 0, z = -180, w = 50, d = 60, h = 30, table = "dex_areas.mtb_trails_day", rate = 0.03 },
  },
  props = {
    { id = "l11_1", piece = "mt_battle.fern_a", x = -35, y = 0, z = 160, f = 228, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_2", piece = "mt_battle.fern_a", x = -8, y = 0, z = 127, f = 293, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_3", piece = "mt_battle.sprout", x = -1, y = 0, z = 108, f = 308, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_4", piece = "mt_battle.fern_b", x = 23, y = 0, z = 39, f = 173, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_5", piece = "mt_battle.sprout", x = 23, y = 0, z = 15, f = 161, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_6", piece = "mt_battle.flower_pink", x = -10, y = 0, z = 17, f = 330, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_7", piece = "mt_battle.fern_b", x = 17, y = 0, z = -11, f = 91, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_8", piece = "mt_battle.sprout", x = 4, y = 0, z = -108, f = 128, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_9", piece = "mt_battle.sprout", x = -34, y = 0, z = -99, f = 51, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_10", piece = "mt_battle.sprout", x = -25, y = 0, z = -157, f = 268, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_11", piece = "mt_battle.flower_orange", x = 26, y = 0, z = -208, f = 273, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_12", piece = "mt_battle.fern_a", x = -8, y = 0, z = -204, f = 237, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_13", piece = "mt_battle.fern_b", x = 21, y = 0, z = -231, f = 208, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_14", piece = "mt_battle.flower_pink", x = -27, y = 0, z = 156, f = 102, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_15", piece = "desert.stone_b", x = 10, y = 0, z = -154, f = 188, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_16", piece = "mt_battle.fern_a", x = 33, y = 0, z = -152, f = 126, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_17", piece = "mt_battle.flower_pink", x = 36, y = 0, z = -177, f = 343, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_18", piece = "mt_battle.bush_a", x = -94, y = 0, z = -259, f = 287, scale = 0.72 }, -- l11gen
    { id = "l11_19", piece = "mt_battle.sprout", x = -83, y = 0, z = -256, f = 92, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_20", piece = "desert.rock_cluster", x = 140, y = 0, z = -265, f = 190, scale = 0.74 }, -- l11gen
    { id = "l11_21", piece = "mt_battle.bush_e", x = -67, y = 0, z = -198, f = 157, scale = 0.81 }, -- l11gen
    { id = "l11_22", piece = "mt_battle.fern_a", x = -59, y = 0, z = -209, f = 139, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_23", piece = "mt_battle.bush_a", x = -158, y = 0, z = -156, f = 215, scale = 0.75 }, -- l11gen
    { id = "l11_24", piece = "mt_battle.bush_e", x = -168, y = 0, z = -143, f = 175, scale = 0.80 }, -- l11gen
    { id = "l11_25", piece = "mt_battle.flower_pink", x = -102, y = 0, z = -153, f = 249, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_26", piece = "mt_battle.bush_e", x = -111, y = 0, z = -147, f = 95, scale = 0.80 }, -- l11gen
    { id = "l11_27", piece = "mt_battle.flower_orange", x = -155, y = 0, z = -93, f = 221, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_28", piece = "mt_battle.flower_orange", x = -155, y = 0, z = -88, f = 267, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_29", piece = "mt_battle.fern_cluster_a", x = -91, y = 0, z = 29, f = 190, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_30", piece = "desert.stone_b", x = -89, y = 0, z = 20, f = 170, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_31", piece = "mt_battle.flower_orange", x = 74, y = 0, z = 20, f = 265, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_32", piece = "mt_battle.sprout", x = 81, y = 0, z = 18, f = 111, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_33", piece = "mt_battle.flower_orange", x = -83, y = 0, z = 77, f = 11, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_34", piece = "mt_battle.fern_a", x = -86, y = 0, z = 70, f = 98, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_35", piece = "mt_battle.bush_a", x = -147, y = 0, z = 124, f = 205, scale = 0.66 }, -- l11gen
    { id = "l11_36", piece = "mt_battle.bush_e", x = -132, y = 0, z = 119, f = 234, scale = 0.80 }, -- l11gen
    { id = "l11_37", piece = "mt_battle.bush_e", x = -139, y = 0, z = 182, f = 351, scale = 0.63 }, -- l11gen
    { id = "l11_38", piece = "mt_battle.sprout", x = -148, y = 0, z = 177, f = 198, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_39", piece = "desert.rock_cluster", x = 142, y = 0, z = 179, f = 74, scale = 0.67 }, -- l11gen
    { id = "l11_40", piece = "desert.stone_b", x = 161, y = 0, z = 182, f = 107, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_41", piece = "mt_battle.fern_cluster_a", x = -191, y = 0, z = -56, f = 182, scale = 0.47, solid = false }, -- l11gen
    { id = "l11_42", piece = "mt_battle.fern_cluster_a", x = -169, y = 0, z = -57, f = 337, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_43", piece = "desert.rock_pair_low", x = -144, y = 0, z = -22, f = 80, scale = 0.55 }, -- l11gen
    { id = "l11_44", piece = "desert.rock_cluster", x = -144, y = 0, z = -62, f = 88, scale = 0.60 }, -- l11gen
    { id = "l11_45", piece = "desert.rock_pair_low", x = -115, y = 0, z = -21, f = 319, scale = 0.70 }, -- l11gen
    { id = "l11_46", piece = "desert.rock_shards", x = -115, y = 0, z = -58, f = 225, scale = 0.62 }, -- l11gen
    { id = "l11_47", piece = "desert.rock_pair_low", x = -96, y = 0, z = -23, f = 253, scale = 0.46 }, -- l11gen
    { id = "l11_48", piece = "desert.rock_cluster", x = -96, y = 0, z = -60, f = 237, scale = 0.46 }, -- l11gen
    { id = "l11_49", piece = "desert.rock_shards", x = -75, y = 0, z = -23, f = 87, scale = 0.54 }, -- l11gen
    { id = "l11_50", piece = "desert.rock_pair_low", x = -75, y = 0, z = -59, f = 214, scale = 0.68 }, -- l11gen
    { id = "l11_51", piece = "mt_battle.bush_b", x = -45, y = 0, z = -22, f = 345, scale = 0.58 }, -- l11gen
    { id = "l11_52", piece = "desert.rock_shards", x = -45, y = 0, z = -57, f = 185, scale = 0.53 }, -- l11gen
    { id = "l11_53", piece = "desert.rock_trio", x = 52, y = 0, z = -15, f = 145, scale = 0.48 }, -- l11gen
    { id = "l11_54", piece = "mt_battle.bush_b", x = 52, y = 0, z = -58, f = 59, scale = 0.69 }, -- l11gen
    { id = "l11_55", piece = "desert.rock_cluster", x = 81, y = 0, z = -19, f = 314, scale = 0.51 }, -- l11gen
    { id = "l11_56", piece = "mt_battle.fern_cluster_a", x = 81, y = 0, z = -56, f = 249, scale = 0.56, solid = false }, -- l11gen
    { id = "l11_58", piece = "desert.rock_shards", x = 104, y = 0, z = -57, f = 114, scale = 0.52 }, -- l11gen
    { id = "l11_59", piece = "desert.rock_cluster", x = 131, y = 0, z = -20, f = 17, scale = 0.46 }, -- l11gen
    { id = "l11_60", piece = "mt_battle.bush_b", x = 131, y = 0, z = -58, f = 286, scale = 0.55 }, -- l11gen
    { id = "l11_61", piece = "mt_battle.fern_cluster_a", x = 156, y = 0, z = -24, f = 42, scale = 0.53, solid = false }, -- l11gen
    { id = "l11_62", piece = "desert.rock_shards", x = 156, y = 0, z = -57, f = 324, scale = 0.48, solid = false }, -- l11gen
    { id = "l11_63", piece = "desert.rock_shards", x = 179, y = 0, z = -58, f = 10, scale = 0.61 }, -- l11gen
    { id = "l11_64", piece = "mt_battle.bush_b", x = 146, y = 0, z = 36, f = 73, scale = 0.55 }, -- l11gen
    { id = "l11_65", piece = "desert.rock_shards", x = 146, y = 0, z = 14, f = 90, scale = 0.58 }, -- l11gen
    { id = "l11_66", piece = "desert.rock_shards", x = 175, y = 0, z = 35, f = 275, scale = 0.47, solid = false }, -- l11gen
    { id = "l11_67", piece = "desert.rock_pair_low", x = 175, y = 0, z = 15, f = 113, scale = 0.47 }, -- l11gen
    { id = "l11_68", piece = "desert.rock_cluster", x = 122, y = 0, z = 149, f = 335, scale = 0.53 }, -- l11gen
    { id = "l11_69", piece = "desert.rock_pair_low", x = 143, y = 0, z = 146, f = 188, scale = 0.58 }, -- l11gen
    { id = "l11_70", piece = "desert.rock_cluster", x = 143, y = 0, z = 121, f = 171, scale = 0.58 }, -- l11gen
    { id = "l11_71", piece = "mt_battle.bush_b", x = 173, y = 0, z = 146, f = 72, scale = 0.56 }, -- l11gen
    { id = "l11_72", piece = "mt_battle.fern_cluster_a", x = 173, y = 0, z = 126, f = 202, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_73", piece = "desert.rock_pair_low", x = 191, y = 0, z = 146, f = 351, scale = 0.52 }, -- l11gen
    { id = "l11_74", piece = "desert.rock_pair_low", x = 191, y = 0, z = 123, f = 134, scale = 0.62 }, -- l11gen
    { id = "l11_75", piece = "mt_battle.bush_b", x = -187, y = 0, z = -285, f = 133, scale = 0.52 }, -- l11gen
    { id = "l11_76", piece = "mt_battle.bush_b", x = -135, y = 0, z = -284, f = 236, scale = 0.67 }, -- l11gen
    { id = "l11_77", piece = "desert.rock_pair_low", x = -115, y = 0, z = -284, f = 236, scale = 0.50 }, -- l11gen
    { id = "l11_78", piece = "desert.rock_cluster", x = -62, y = 0, z = -279, f = 144, scale = 0.67 }, -- l11gen
    { id = "l11_79", piece = "mt_battle.bush_b", x = 57, y = 0, z = -284, f = 300, scale = 0.69 }, -- l11gen
    { id = "l11_80", piece = "mt_battle.fern_cluster_a", x = 77, y = 0, z = -285, f = 59, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_81", piece = "desert.rock_shards", x = 103, y = 0, z = -285, f = 295, scale = 0.57 }, -- l11gen
    { id = "l11_82", piece = "desert.rock_shards", x = 125, y = 0, z = -284, f = 22, scale = 0.69 }, -- l11gen
    { id = "l11_83", piece = "desert.rock_pair_low", x = 177, y = 0, z = -283, f = 154, scale = 0.69 }, -- l11gen
    { id = "l11_84", piece = "desert.rock_cluster", x = -179, y = 0, z = -244, f = 163, scale = 0.89 }, -- l11gen
    { id = "l11_85", piece = "mt_battle.fern_cluster_a", x = -166, y = 0, z = -219, f = 332, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_86", piece = "mt_battle.flower_orange", x = -168, y = 0, z = -221, f = 76, scale = 1.08, solid = false }, -- l11gen
    { id = "l11_87", piece = "mt_battle.fern_a", x = -151, y = 0, z = -248, f = 130, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_88", piece = "original3.fallen_log", x = -166, y = 0, z = -199, f = 110, scale = 0.83 }, -- l11gen
    { id = "l11_89", piece = "mt_battle.fern_cluster_a", x = -175, y = 0, z = -200, f = 302, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_90", piece = "mt_battle.fern_a", x = -175, y = 0, z = -202, f = 275, scale = 0.78, solid = false }, -- l11gen
    -- legends r10 (coordinator: straight box cliff walls): CLIFF SEGMENTS + BUTTRESSES (original models, data/models/library_l10.lua)
    -- stand along every wall face the camera sees: the walls read as cliffs with depth, ribs and ledges
    { id = "rw_w0", piece = "legends.crag_wall", x = -194, y = 0, z = -236, f = 90, scale = 1.08, solid = false },
    { id = "rw_w1", piece = "legends.crag_wall", x = -194, y = 0, z = -128, f = 90, scale = 1.08, solid = false },
    { id = "rw_w2", piece = "legends.crag_wall", x = -194, y = 0, z = -20, f = 90, scale = 1.08, solid = false },
    { id = "rw_w3", piece = "legends.crag_wall", x = -194, y = 0, z = 88, f = 88, scale = 1.08, solid = false },
    { id = "rw_w4", piece = "legends.crag_wall", x = -194, y = 0, z = 196, f = 92, scale = 1.08, solid = false },
    { id = "rw_s5", piece = "legends.crag_spur", x = -192, y = 0, z = -178, f = 96, scale = 0.84, solid = false },
    { id = "rw_s6", piece = "legends.crag_spur", x = -192, y = 0, z = 34, f = 83, scale = 0.86, solid = false },
    { id = "re_w0", piece = "legends.crag_wall", x = 194, y = 0, z = -236, f = 273, scale = 1.08, solid = false },
    { id = "re_w1", piece = "legends.crag_wall", x = 194, y = 0, z = -128, f = 273, scale = 1.08, solid = false },
    { id = "re_w2", piece = "legends.crag_wall", x = 194, y = 0, z = -20, f = 267, scale = 1.08, solid = false },
    { id = "re_w3", piece = "legends.crag_wall", x = 194, y = 0, z = 88, f = 272, scale = 1.08, solid = false },
    { id = "re_w4", piece = "legends.crag_wall", x = 194, y = 0, z = 196, f = 271, scale = 1.08, solid = false },
    { id = "re_s5", piece = "legends.crag_spur", x = 192, y = 0, z = -183, f = 261, scale = 0.96, solid = false },
    { id = "re_s6", piece = "legends.crag_spur", x = 192, y = 0, z = 33, f = 277, scale = 0.95, solid = false },
    { id = "rn_w0", piece = "legends.crag_wall", x = -158, y = 0, z = -284, f = -2, scale = 0.85, solid = false },
    { id = "rn_w1", piece = "legends.crag_wall", x = -72, y = 0, z = -284, f = 2, scale = 0.85, solid = false },
    { id = "rn2_w0", piece = "legends.crag_wall", x = 72, y = 0, z = -284, f = 3, scale = 0.85, solid = false },
    { id = "rn2_w1", piece = "legends.crag_wall", x = 158, y = 0, z = -284, f = 3, scale = 0.85, solid = false },
    { id = "r_bush3", piece = "mt_battle.bush_a", x = -150, y = 0, z = 230, f = 0, solid = false },
    { id = "r_bush4", piece = "mt_battle.bush_b", x = 150, y = 0, z = 228, f = 40, solid = false },
    { id = "r_fern2", piece = "mt_battle.fern_cluster_b", x = -176, y = 0, z = -12, f = 0, solid = false },
    { id = "r_fern3", piece = "mt_battle.fern_cluster_a", x = 176, y = 0, z = -14, f = 0, solid = false },
    { id = "r_aid", piece = "legends.trail_box", x = 58, y = 0, z = 186, f = 0, scale = 0.8 },
    { id = "r_aid2", piece = "legends.trail_box", x = 58, y = 0, z = -86, f = 0, scale = 0.8 },
    -- the CAIRNS: stacked stones on the trail's turns
    { id = "r_cairn1", piece = "desert.rock_stack", x = -70, y = 0, z = 120, f = 0, scale = 0.38 },
    { id = "r_cairn2", piece = "desert.rock_stack", x = 70, y = 0, z = -170, f = 30, scale = 0.38 },
    -- the trail's foot: pines, moss rocks, the plaza's bushes running out onto the slope
    { id = "r_bush1", piece = "mt_battle.bush_a", x = -40, y = 0, z = 220, f = 0, solid = false },
    { id = "r_bush2", piece = "mt_battle.bush_c", x = 80, y = 0, z = 214, f = 30, solid = false },
    { id = "r_fern1", piece = "mt_battle.fern_cluster_a", x = -90, y = 0, z = 150, f = 0, solid = false },
    { id = "r_flow1", piece = "mt_battle.flower_orange", x = -40, y = 0, z = 140, f = 0, solid = false },
    { id = "r_flow2", piece = "mt_battle.flower_pink", x = 20, y = 0, z = 80, f = 0, solid = false },
    { id = "r_moss2", piece = "desert.rock_cluster", x = 90, y = 0, z = 150, f = 300 },
    { id = "r_log1", piece = "original3.fallen_log", x = -120, y = 0, z = 80, f = 20, solid = false },
    -- the gully and the climber's shelf: a broken rope post, a pack, rocks
    -- the ridge's faces dressed with the valley's rock (ledges / clusters at their feet, pines on the shoulders)
    -- the high meadow and the saddle
    { id = "r_high1", piece = "mt_battle.bush_d", x = -40, y = 0, z = -150, f = 0, solid = false },
    { id = "r_high2", piece = "mt_battle.bush_e", x = 120, y = 0, z = -120, f = 0, solid = false },
    { id = "r_high7", piece = "mt_battle.fern_cluster_b", x = 100, y = 0, z = -220, f = 0, solid = false },
    { id = "r_high8", piece = "original3.lantern_post", x = 30, y = 0, z = -260, f = 0 },
  },
  doors = {
    { id = "trail_out", x = 0, y = 0, z = 230, r = 12, to = { room = "D2_out", entry = 1, at = { 86, -97, 270 } } }, -- back out under the arch
    { id = "to_vista", x = 0, y = 0, z = -300, r = 12, to = { room = "plus:i5_vista", entry = 1 } },
  },
  finds = {
    { id = "i5_find_shelf", x = 186, z = 100, item = 19, n = 1 },               -- FULL RESTORE on the climber's shelf
    { id = "i5_find_log", x = -120, z = 92, item = 22, n = 2, hidden = true },  -- SUPER POTION x2 under the fallen log (hidden)
  },
}
