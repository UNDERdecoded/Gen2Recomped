-- COLOSSEUM+ POSTGAME round 7 room "plus:sq56_wash": THE SCORCH WASH (E14's side quests SQ56 HUNTER'S BOUNTY + SQ55 GLASS
-- SHARDS, COLOSSEUM_PLUS.md 4; 10.5 `r14`). East of the GLASS FLATS' camp (the way in: quests/sq56 roomAdds on plus:e14_flats,
-- open after E14): a dry wash the glass storm's run-off cut into the red desert, climbing north in three tiers. When CAPTAIN
-- VANE walked into the mirror, the last of the Collector's RETRIEVAL TEAM fled here with the team's half-track, its capture
-- crate and two Shadow POKeMON; the ORRE RANGERS posted a bounty (RANGER IDRIS at the flats' camp).
--   T0 (y 0)  the wash floor: the rangers' first-aid crates by the mouth, HUNTER LORNE's camp in the west bay, the FULGURITE
--             GROVE in the east bay (lightning glass standing in the sand - a SINGING SHARD, SQ55), the wild POKeMON's sand;
--             P1 THE DRIFT (FLYING `sand_drift`): the hunters dug the neck's bank down over the way up;
--   T1 (y 20) the snare terrace: HUNTER KAYA (+ Shadow TAUROS); P2 THE SNARE LINE - three snare stakes hold the SNARE NET
--             across the west stair to T2: pull all three (A at each; any order) and the net drops;
--   T2 (y 40) the chief's camp under the north cliff: TRAPPER CHIEF ODRIC (+ Shadow SNORLAX) by the team's HALF-TRACK; beaten,
--             he runs north up the gully; the half-track's DISPATCH CONSOLE holds VANE's last orders (the intel); the east
--             overlook (the fourth SINGING SHARD).
-- ASSEMBLED BY REFERENCE: Pyrite's red rock and dirt, Phenac's sand, the desert kit's hoodoos / boulders / shards, the glass
-- kit's fulgurites / shards / tents / crates / console (library_r7), the library's dry grass / shrubs / bones / campfire /
-- lantern posts; ORIGINALS (library_pg7): the half-track, the snare stakes, the snare net. The organic shape (section 23):
-- plus/lava/LavaShape fill = "rock" through polish/PolishShape (umbral/E14Side applies it at content load), the land past the
-- edges prologue/P1Backdrop's "canyon".
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 64 } -- cpmap2: smooth weathered stone (Mt. Battle's valley walls, tinted sandstone below): the old dark red rubble picture read like the ground and hid the lanes
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 52 }        -- postgame8: Mt. Battle's dust (grain, pebbles, tone) as the base
local CRUST = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 44 }   -- postgame8: the valley floor as a sun-baked HARDPAN crust
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local NETDOWN = { flag = "sq56.net_down" }
local ODRIC_HERE = { flag = "sq56.odric_gone", is = false }
local SHARDS = { flag = "e14.done" } -- (read on entry: the script answers "plain glass" before TEO asks / after SQ55)
return {
  kind = "room",
  outdoors = true,
  id = "plus:sq56_wash",
  base = "M1_houseA_1F",
  title = "THE SCORCH WASH",
  -- 1 = in from the GLASS FLATS (the wash mouth, south, facing north)
  entries = { { 0, 0, 296, 180 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -260, z0 = -450, x1 = 260, z1 = 350, wallH = 0.6,   -- postgame7: z0 -450 (was -370): an 80 u band of north cliff behind the camp
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DIRT },   -- postgame8: DUST (was the flat beige SAND)
    landEdge = { h = { 60, 70 }, tint = { 255, 208, 164 }, cover = "dust", coverTint = { 214, 172, 132 }, seed = 56 }, -- cpmap2: sandstone cliffs (polish/LandEdge2)
    levels = {
      { -260, -208, 260, -100, 20 },  -- T1: the snare terrace
      { -260, -450, 260, -250, 40 },   -- T2: the chief's camp (the band to T1 is the west stair and rock)
    },
    ramps = {
      { 6, -100, 44, -50, 20, 0 },        -- T0 -> T1 up the neck (postgame9: 38 u wide) (20 at T1's edge -> 0 on the wash floor)
      { -190, -250, -140, -208, 40, 20 }, -- T1 -> T2: the west stair (the SNARE NET across its foot)
    },
    clear = { 0.72, 0.76, 0.84 },   -- postgame8: the desert sky (was a flat orange)
    light = { amb = { 0.64, 0.56, 0.52 }, inf = { { 0.35, 0.84, 0.42, 1.0, 0.86, 0.7 } },
      pts = { { -150, 20, 140, 1.0, 0.62, 0.3, k = { 1, 0.006, 0.0002 } }, { 20, 60, -290, 1.0, 0.7, 0.4, k = { 1, 0.005, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, sand = SAND, dirt = DIRT, glass = GLASS, crust = CRUST },
      sink = 4,
      cliffs = { surface = "rock" },
      lumps = {
        { x = -210, z = 250, r = 16, h = 10 }, { x = 210, z = 240, r = 18, h = 12 }, { x = -220, y = 20, z = -150, r = 12, h = 8 },
        { x = 220, y = 40, z = -340, r = 14, h = 10 }, { x = 120, z = 30, r = 10, h = 6 }, { x = -80, z = 230, r = 12, h = 7 },
      },
    },
    polish = {
      faces = false,
      patches = {
        { x = 0, z = 200, r = 260, s = "dust", tint = { 226, 186, 146 } }, -- postgame8: the dust warmed to the desert's red sand (tiers below)
        { x = 0, y = 20, z = -150, r = 280, s = "dust", tint = { 222, 180, 140 } },
        { x = 0, y = 40, z = -330, r = 280, s = "dust", tint = { 218, 176, 136 } },
        { x = -150, z = 125, r = 60, s = "dirt", tint = { 170, 140, 110 } },                    -- LORNE's trodden camp
        { x = 165, z = 110, r = 52, s = "glass", tint = { 214, 232, 236 } },                    -- the grove's fused sand
        { x = 0, y = 40, z = -305, r = 80, s = "dirt", tint = { 160, 130, 104 } },              -- the chief's camp
        { x = 60, y = 20, z = -150, r = 60, s = "dirt", tint = { 176, 146, 112 } },             -- the snare terrace
        { x = -30, z = 200, r = 46, s = "glass", tint = { 222, 236, 236 } },                    -- a run-off scar
        { x = -40, z = 250, r = 60, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = 60, z = 190, r = 44, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = -90, z = 60, r = 46, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
        { x = 80, z = 20, r = 40, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = 0, z = 120, r = 54, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
        { x = -130, z = 200, r = 40, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = 140, z = 60, r = 36, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
        { x = -20, z = -20, r = 30, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = -60, y = 20, z = -150, r = 44, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
        { x = 120, y = 20, z = -160, r = 40, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = -160, y = 20, z = -180, r = 30, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = -140, y = 40, z = -300, r = 50, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
        { x = 100, y = 40, z = -280, r = 46, s = "sand", tint = { 222, 190, 146 } }, -- postgame8 drifted sand
        { x = 180, y = 40, z = -300, r = 30, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
        { x = 60, z = 300, r = 40, s = "crust", tint = { 176, 150, 124 } }, -- postgame8 hardpan crust
      },
      trails = {
        { pts = { { 0, 340 }, { 10, 270 }, { -20, 200 }, { -30, 140 }, { 0, 80 }, { 25, 20 }, { 25, -45 } }, w = 18, lift = 1.0, tint = { 168, 140, 110 } },
      },
    },
  },
  -- the land round the wash (prologue/P1Backdrop): the desert's red ground and a low ring of rock - no void past the edges
  backdrop = { land = true, --[[ cpmap2 ]] kind = "mesas", x0 = -260, z0 = -450, x1 = 260, z1 = 350, rim = 120, southTop = -2,   -- postgame8: umbral/WashBackdrop (banks in strata, the plain, mesas on the horizon)
    levels = { { -260, -208, 260, -100, 20 }, { -260, -450, 260, -250, 40 } } },
  shape = {
    cell = 6, fill = "rock", every = 3, tall = 84, low = 12,   -- (postgame9: crags 0 - a crag spire on the camera side boxed the zoomed camera in on a played save) (84: the north cliff stands over the camp, the land past it hidden from the scene cameras)
    crags = 0, seed = 563, run = 150,   -- (postgame9: `run` - LavaRock's face rises over 150 u, so a THIN rock tongue between two lanes stays low (it drew 77 u tall and walled the camera off a lane north of it); the deep north cliff still climbs)
    rockTint = { 255, 206, 160 }, -- cpmap2 (was 236, 200, 176)
    rockY = { { -260, -250, 260, -100, 20 }, { -260, -450, 260, -250, 40 } },
    open = { { 6, -100, 44, -50 }, { -190, -250, -140, -208 } },   -- the two stairs
    paths = {
      -- T0: the mouth up the wash to the neck; the west bay (LORNE's camp); the east bay (the fulgurite grove)
      { pts = { { 0, 344 }, { 10, 270 }, { -20, 200 }, { -30, 140 }, { 0, 80 }, { 25, 20 }, { 25, -30 }, { 25, -52 } }, w = { 64, 56, 54, 52, 48, 46, 44, 42 } },   -- postgame8: narrower again (the zoomed walk share)   -- postgame7: narrowed (zoomed density)
      { pts = { { -30, 150 }, { -100, 140 }, { -160, 122 }, { -200, 110 } }, w = { 48, 52, 64, 56 } },
      { pts = { { 0, 90 }, { 90, 96 }, { 160, 112 }, { 196, 130 } }, w = { 48, 52, 64, 56 } },
      { pts = { { 10, 260 }, { 80, 250 }, { 120, 230 } }, w = { 60, 60, 54 } },             -- the rangers' crates nook
      -- T1: from the neck's stair west along the terrace to the net; east to the far stakes
      { pts = { { 25, -104 }, { -30, -140 }, { -100, -158 }, { -165, -178 }, { -165, -198 } }, w = { 40, 44, 46, 46, 50 } },   -- postgame9: narrower (the zoomed density on a played save) -- postgame10: narrower again (T1 / T2 count as walk once the drift is cleared)
      { pts = { { 25, -104 }, { 90, -140 }, { 150, -150 }, { 186, -134 } }, w = { 40, 42, 44, 42 } },
      -- T2: from the stair's head east across the camp to the overlook; the gully north-east (ODRIC's way out)
      { pts = { { -165, -254 }, { -110, -290 }, { -20, -310 }, { 70, -306 }, { 150, -296 }, { 190, -292 } }, w = { 56, 74, 90, 86, 70, 56 } },
      { pts = { { 150, -300 }, { 196, -330 }, { 226, -356 } }, w = { 50, 44, 40 } },
    },
    discs = { { -160, 122, 44 }, { 165, 112, 40 },  { 0, -312, 58 }, { 186, -292, 34 }, { 176, -140, 30 }, { -60, -160, 28 }, { 96, 250, 36 } },
    -- (postgame9: no pillars - LavaRock drew each as an 84 u spike; a spike south of a played save's audit spot boxed the camera in)
  },
  look = {
    cam = { dist = 300, pitch = 0.8 },
    decals = {
      { 53, -99, 24, 21, 121, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -40, 239, 27, 27, 273, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -114, 74, 28, 15, 358, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -165, 163, 23, 23, 107, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 154, 3, 40, 15, 347, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 168, 49, 21, 22, 84, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 76, 208, 38, 28, 259, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 136, -248, 38, 26, 248, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 107, 204, 24, 26, 198, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 147, 68, 36, 28, 339, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 4, -269, 33, 15, 302, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 8, 224, 37, 20, 261, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 3, -211, 40, 19, 290, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 119, 246, 33, 28, 293, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -12, -22, 27, 15, 106, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 105, -135, 38, 23, 171, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 173, 213, 39, 20, 188, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 89, 89, 30, 21, 250, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -7, -136, 20, 26, 289, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -31, -104, 25, 28, 105, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -159, 141, 29, 25, 51, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -154, -219, 28, 23, 177, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { -132, 122, 27, 22, 173, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 27, -337, 20, 23, 48, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 159, 85, 40, 23, 231, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 44, -221, 32, 24, 76, kind = "pebbles", c = { 110, 88, 66 }, a = 0.45 }, -- postgame8 stones
      { 0, 120, 56, 45, 334, kind = "cracks", c = { 92, 72, 56 }, a = 0.4 }, -- postgame8 hardpan
      { -90, 60, 51, 32, 311, kind = "cracks", c = { 92, 72, 56 }, a = 0.4 }, -- postgame8 hardpan
      { 140, 60, 55, 40, 8, kind = "cracks", c = { 92, 72, 56 }, a = 0.4 }, -- postgame8 hardpan
      { -60, -150, 47, 46, 262, kind = "cracks", c = { 92, 72, 56 }, a = 0.4 }, -- postgame8 hardpan
      { -140, -300, 46, 37, 242, kind = "cracks", c = { 92, 72, 56 }, a = 0.4 }, -- postgame8 hardpan
      { 60, 300, 45, 45, 182, kind = "cracks", c = { 92, 72, 56 }, a = 0.4 }, -- postgame8 hardpan
      { -80, -300, 90, 26, 20, kind = "ruts", c = { 96, 74, 54 }, a = 0.35 }, -- postgame8 tracks
      { 80, -300, 110, 26, 350, kind = "ruts", c = { 96, 74, 54 }, a = 0.35 }, -- postgame8 tracks
      { -150, -230, 60, 22, 60, kind = "ruts", c = { 96, 74, 54 }, a = 0.35 }, -- postgame8 tracks
      { 10, 250, 26, 90, 0, kind = "ruts", c = { 96, 74, 54 }, a = 0.35 }, -- postgame8 tracks
      { -25, 160, 24, 80, 10, kind = "ruts", c = { 96, 74, 54 }, a = 0.35 }, -- postgame8 tracks
      { 15, 40, 24, 80, 345, kind = "ruts", c = { 96, 74, 54 }, a = 0.35 }, -- postgame8 tracks
      { 86, 247, 59, 21, 296, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { 94, -276, 48, 26, 207, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { 94, 26, 66, 20, 130, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { 37, 74, 42, 23, 245, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { -75, -224, 55, 20, 348, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { 100, 13, 45, 32, 202, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { -8, 234, 55, 24, 14, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { -146, -141, 42, 24, 303, kind = "blot", c = { 196, 160, 116 }, a = 0.25 }, -- postgame8 wind-laid sand
      { -150, 125, 46, 34, 20, kind = "blot", c = { 60, 40, 30 }, a = 0.35 },                   -- LORNE's fire scorch
      { 0, -305, 70, 50, 0, kind = "ruts", c = { 70, 52, 40 }, a = 0.4 },                       -- the half-track's ruts
      { 165, 110, 50, 40, 0, kind = "cracks", c = { 90, 110, 120 }, a = 0.4 },                  -- the grove's glass crust
      { -30, 200, 40, 30, 0, kind = "cracks", c = { 100, 120, 130 }, a = 0.35 },
      { 25, -40, 40, 24, 0, kind = "blot", c = { 120, 96, 70 }, a = 0.3 },                       -- the dug bank
      { 90, -150, 60, 40, 10, kind = "blot", c = { 90, 70, 54 }, a = 0.25 },
    },
    pools = {
      { -150, 140, 40, c = { 1.0, 0.62, 0.3 }, a = 0.22 },                -- LORNE's fire
      { 20, -282, 44, c = { 1.0, 0.72, 0.42 }, a = 0.2, y = 40 },         -- the chief's lamp
      { 165, 112, 50, c = { 0.75, 0.85, 1.0 }, a = 0.12 },                -- the grove's glass
    },
    dust = { rate = 14, x0 = -250, z0 = -360, x1 = 250, z1 = 340, h = 60, c = { 0.9, 0.82, 0.72 }, a = 0.35, wind = 4 },
    flags = { { -10, -340, 40, w = 12, h = 6, f = 0, c = { 90, 52, 130 }, c2 = { 216, 168, 64 }, wind = 2.2, y = 40, when = ODRIC_HERE } },
    birds = { { 0, -40, 220, 240, n = 3, speed = 0.3, c = { 60, 44, 36 } } },
    grade = { 1.0, 0.95, 0.92, 0.06, vignette = 0.36 },
  },
  -- the glass in the grove catches the light (plus/spire/GlassLook glints)
  spire = { glass = { glints = { { 130, 80, 200, 140, n = 24 }, { -60, 180, 0, 220, n = 8 } } } },
  fx = { haze = { 0.86, 0.72, 0.6, 0.06 } },
  obstacles = {
    { id = "sq56_sign", kind = "sign", x = -14, y = 0, z = 282, f = 0, look = "sq56.wash_sign", piece = "original3.signpost_old" },
    -- P1 THE DRIFT (FLYING): the dug bank over the neck's stair
    { id = "sq56_drift", kind = "type", thing = "sand_drift", x = 25, y = 0, z = -40, f = 0, w = 60, d = 20, flag = "sq56.drift", look = "sq56.drift_look", doneLook = "sq56.drift_done" },
    -- P2 THE SNARE NET across the west stair (open once the three stakes are pulled)
    { id = "sq56_net", kind = "gate", x = -165, y = 20, z = -200, w = 60, d = 6, look = "sq56.net_look", when = NETDOWN, piece = "pg7.snare_net", scale = 1.0 },
  },
  npcs = {
    { id = "sq56_lorne", char = 29, x = -128, y = 0, z = 118, f = 90, trainer = "sq56.lorne", sight = 60, name = "sq56.lorne_name" },
    { id = "sq56_kaya", char = 42, x = 70, y = 20, z = -136, f = 270, trainer = "sq56.kaya", sight = 60, name = "sq56.kaya_name" },
    { id = "sq56_odric", char = 43, x = 0, y = 40, z = -300, f = 0, talk = "sq56.odric", name = "sq56.odric_name", when = ODRIC_HERE },
  },
  triggers = {
    { id = "sq56_arrive", x = 0, y = 0, z = 270, w = 60, d = 12, script = "sq56.arrive", when = { flag = "sq56.seen", is = false } },
    { id = "sq56_aid", x = 96, y = 0, z = 244, w = 14, d = 12, script = "sq56.aid", uxHint = "heal" },
    { id = "sq56_stake_a_at", x = -60, y = 20, z = -158, w = 12, d = 10, script = "sq56.stake_a", uxHint = { icon = "hand", spent = { flag = "sq56.stake_a" } } },
    { id = "sq56_stake_b_at", x = 110, y = 20, z = -152, w = 12, d = 10, script = "sq56.stake_b", uxHint = { icon = "hand", spent = { flag = "sq56.stake_b" } } },
    { id = "sq56_stake_c_at", x = 176, y = 20, z = -130, w = 12, d = 10, script = "sq56.stake_c", uxHint = { icon = "hand", spent = { flag = "sq56.stake_c" } } },
    { id = "sq56_console_at", x = 130, y = 40, z = -306, w = 14, d = 10, script = "sq56.console", uxHint = { icon = "item", spent = { flag = "sq56.intel" } } },
    -- SQ55's SINGING SHARDS here (the grove, the overlook): walk-up glints while the quest runs
    { id = "sq55_shard3_at", x = 176, y = 0, z = 112, w = 12, d = 10, script = "sq55.shard3", when = SHARDS, uxHint = { icon = "clue", spent = { flag = "sq55.s3" } } },
    { id = "sq55_shard4_at", x = 186, y = 40, z = -290, w = 12, d = 10, script = "sq55.shard4", when = SHARDS, uxHint = { icon = "clue", spent = { flag = "sq55.s4" } } },
  },
  zones = {
    { id = "sq56_floor", x = 0, y = 0, z = 150, w = 110, d = 110, h = 30, table = "dex_roads.r14_sand", night = "dex_roads.r14_night", rate = 0.035 },
    { id = "sq56_grove", x = 150, y = 0, z = 96, w = 70, d = 50, h = 30, table = "dex_roads.r14_sand", night = "dex_roads.r14_night", rate = 0.03 },
  },
  props = {
    -- the wash mouth (south): lantern posts and rocks either side of the way in from the flats, the rangers' first-aid crates
    { id = "sq56_post_w", piece = "original3.lantern_post", x = -34, y = 0, z = 322, f = 0 },
    { id = "sq56_post_e", piece = "original3.lantern_post", x = 34, y = 0, z = 322, f = 0 },
    { id = "sq56_mouth_rk_w", piece = "desert.rock_pair_low", x = -62, y = 0, z = 330, f = 20, scale = 0.6 },
    { id = "sq56_mouth_rk_e", piece = "desert.boulder_c", x = 66, y = 0, z = 326, f = 200, scale = 0.6 },
    -- the south lip behind the camera: broken rock along the edge so the wash ends in rubble, not a straight wall
    { id = "sq56_lip1", piece = "desert.rock_pair_low", x = -120, y = 0, z = 346, f = 0, scale = 1.1 },
    { id = "sq56_lip2", piece = "desert.boulder_e", x = -200, y = 0, z = 340, f = 60, scale = 1.0 },
    { id = "sq56_lip3", piece = "desert.rock_cluster", x = 120, y = 0, z = 344, f = 200, scale = 1.0 },
    { id = "sq56_lip4", piece = "desert.boulder_f", x = 210, y = 0, z = 340, f = 300, scale = 1.0 },
    { id = "sq56_lip5", piece = "desert.rock_pair_low", x = -60, y = 0, z = 350, f = 180, scale = 0.8 },
    { id = "sq56_lip6", piece = "desert.boulder_d", x = 70, y = 0, z = 350, f = 90, scale = 0.8 },
    { id = "sq56_aid_crates", piece = "glasslab.crates", x = 100, y = 0, z = 228, f = 0, scale = 0.8 },
    { id = "sq56_aid_lamp", piece = "lights.barrel_lantern", x = 76, y = 0, z = 232, f = 0, solid = false },
    -- HUNTER LORNE's camp (west bay): a tent, the fire, his crates and a snare drying on a rack
    { id = "sq56_lorne_tent", piece = "glasslab.tent", x = -196, y = 0, z = 104, f = 90, scale = 0.9 },
    { id = "sq56_lorne_fire", piece = "original.campfire", x = -152, y = 0, z = 142, f = 0, solid = false },
    { id = "sq56_lorne_crates", piece = "glasslab.crates", x = -186, y = 0, z = 150, f = 30, scale = 0.7 },
    { id = "sq56_lorne_rack", piece = "original2.net_rack", x = -170, y = 0, z = 80, f = 10, scale = 0.6 },
    { id = "sq56_lorne_stake", piece = "pg7.snare_stake", x = -110, y = 0, z = 156, f = 40 },
    -- THE FULGURITE GROVE (east bay): lightning glass standing out of the fused sand
    { id = "sq56_fu1", piece = "glasslab.fulgurite", x = 150, y = 0, z = 90, f = 0, scale = 1.3 },
    { id = "sq56_fu2", piece = "glasslab.fulgurite", x = 196, y = 0, z = 100, f = 120, scale = 1.1 },
    { id = "sq56_fu3", piece = "glasslab.fulgurite", x = 160, y = 0, z = 140, f = 240, scale = 1.0 },
    { id = "sq56_fu4", piece = "glasslab.fulgurite", x = 120, y = 0, z = 122, f = 60, scale = 0.9 },
    { id = "sq56_fu5", piece = "glasslab.spire", x = 206, y = 0, z = 140, f = 300, scale = 0.6 },
    { id = "sq56_gsh1", piece = "glasslab.shards", x = 176, y = 0, z = 98, f = 30, scale = 1.0, solid = false },
    { id = "sq56_gsh2", piece = "glasslab.shards", x = 136, y = 0, z = 100, f = 160, scale = 0.8, solid = false },
    { id = "sq56_gsh3", piece = "glasslab.shards", x = -30, y = 0, z = 196, f = 80, scale = 0.8, solid = false },
    -- the wash's desert (by reference): hoodoos and boulders on the banks, scrub, bones
    { id = "sq56_rk1", piece = "desert.hoodoo_a", x = -96, y = 0, z = 260, f = 40, scale = 0.8 },
    { id = "sq56_rk2", piece = "desert.boulder_c", x = 60, y = 0, z = 190, f = 70, scale = 0.7 },
    { id = "sq56_rk3", piece = "desert.rock_cluster", x = -70, y = 0, z = 60, f = 300, scale = 0.7 },
    { id = "sq56_rk4", piece = "desert.hoodoo_b", x = 90, y = 0, z = 40, f = 200, scale = 0.7 },
    { id = "sq56_rk5", piece = "desert.rock_flat_a", x = -40, y = 0, z = 100, f = 20, scale = 0.9, solid = false },
    { id = "sq56_rk6", piece = "desert.boulder_a", x = -16, y = 0, z = -6, f = 90, scale = 0.5 },
    { id = "sq56_rk7", piece = "desert.rock_pair_low", x = 70, y = 20, z = -172, f = 10, scale = 0.6 },
    { id = "sq56_rk8", piece = "desert.boulder_c", x = -120, y = 20, z = -136, f = 150, scale = 0.6 },
    { id = "sq56_rk9", piece = "desert.hoodoo_pair", x = -120, y = 40, z = -330, f = 0, scale = 0.7 },
    { id = "sq56_rk10", piece = "desert.rock_cluster", x = 120, y = 40, z = -330, f = 90, scale = 0.7 },
    { id = "sq56_sc1", piece = "original.desert_shrub", x = -60, y = 0, z = 170, f = 0, scale = 0.9, solid = false },
    { id = "sq56_sc2", piece = "original3.dry_grass", x = 40, y = 0, z = 130, f = 60, scale = 1.0, solid = false },
    { id = "sq56_sc3", piece = "original3.dry_grass", x = -110, y = 0, z = 200, f = 120, scale = 0.9, solid = false },
    { id = "sq56_sc4", piece = "original.desert_shrub", x = 110, y = 0, z = 170, f = 200, scale = 0.8, solid = false },
    { id = "sq56_sc5", piece = "original3.dry_grass", x = 50, y = 0, z = 60, f = 30, scale = 1.1, solid = false },
    { id = "sq56_sc6", piece = "original3.cactus_barrel", x = -84, y = 0, z = 120, f = 0, scale = 0.8 },
    { id = "sq56_sc7", piece = "original3.dry_grass", x = -10, y = 20, z = -150, f = 0, scale = 1.0, solid = false },
    { id = "sq56_sc8", piece = "original.desert_shrub", x = 140, y = 20, z = -166, f = 90, scale = 0.8, solid = false },
    { id = "sq56_sc9", piece = "original3.dry_grass", x = 100, y = 40, z = -284, f = 220, scale = 1.0, solid = false },
    { id = "sq56_sc10", piece = "original3.prickly_pear", x = -70, y = 40, z = -280, f = 0, scale = 0.8 },
    { id = "sq56_bones", piece = "original3.bones", x = 120, y = 0, z = 200, f = 60, scale = 0.7, solid = false },
    { id = "sq56_d1", piece = "desert.rock_shards", x = -24, y = 0, z = 0, f = 153, scale = 1.14, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d2", piece = "original3.dry_grass", x = 65, y = 0, z = -5, f = 210, scale = 1.13, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d3", piece = "original3.dry_grass", x = -30, y = 0, z = 20, f = 134, scale = 1.15, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d4", piece = "offroad1.rock_scatter", x = 72, y = 0, z = 21, f = 265, scale = 0.64, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d5", piece = "desert.stone_b", x = -41, y = 0, z = 47, f = 92, scale = 0.56 }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d6", piece = "offroad1.rock_scatter", x = 70, y = 0, z = 41, f = 210, scale = 0.72, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d7", piece = "desert.stone_b", x = -37, y = 0, z = 72, f = 70, scale = 0.60 }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d8", piece = "offroad1.rock_scatter", x = 56, y = 0, z = 69, f = 31, scale = 0.77, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d9", piece = "original.desert_shrub", x = -57, y = 0, z = 88, f = 191, scale = 0.74, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d10", piece = "original3.dry_grass", x = 42, y = 0, z = 89, f = 279, scale = 0.82, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d11", piece = "desert.stone_b", x = -61, y = 0, z = 108, f = 17, scale = 0.58 }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d12", piece = "desert.stone_a", x = 21, y = 0, z = 116, f = 333, scale = 0.55 }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d13", piece = "offroad1.rock_scatter", x = -71, y = 0, z = 126, f = 341, scale = 0.75, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d14", piece = "original.desert_shrub", x = 20, y = 0, z = 135, f = 285, scale = 0.98, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d15", piece = "offroad1.scrub_patch", x = -72, y = 0, z = 150, f = 319, scale = 0.76, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d16", piece = "original.desert_shrub", x = 19, y = 0, z = 151, f = 36, scale = 0.90, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d17", piece = "original.desert_shrub", x = -67, y = 0, z = 173, f = 345, scale = 0.83, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d18", piece = "desert.rock_shards", x = 19, y = 0, z = 179, f = 57, scale = 1.02, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d19", piece = "desert.rock_shards", x = -64, y = 0, z = 195, f = 286, scale = 0.98, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d20", piece = "original.desert_shrub", x = 16, y = 0, z = 201, f = 243, scale = 0.75, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d21", piece = "original.desert_shrub", x = -48, y = 0, z = 225, f = 141, scale = 0.78, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d22", piece = "desert.stone_b", x = 26, y = 0, z = 214, f = 141, scale = 0.59 }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d23", piece = "desert.rock_shards", x = -55, y = 0, z = 246, f = 333, scale = 0.99, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d24", piece = "desert.stone_b", x = 35, y = 0, z = 246, f = 321, scale = 0.65 }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d25", piece = "offroad1.scrub_patch", x = -120, y = 20, z = -150, f = 46, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d26", piece = "original3.dry_grass", x = 140, y = 20, z = -140, f = 296, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d27", piece = "desert.rock_shards", x = -20, y = 20, z = -170, f = 277, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d28", piece = "offroad1.scrub_patch", x = -100, y = 40, z = -300, f = 129, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d29", piece = "offroad1.rock_scatter", x = 40, y = 40, z = -280, f = 333, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d30", piece = "original3.dry_grass", x = -20, y = 40, z = -330, f = 82, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_d31", piece = "desert.rock_shards", x = 160, y = 40, z = -310, f = 51, scale = 0.8, solid = false }, -- postgame7 density pass (zoomed camera)
    { id = "sq56_nk1", piece = "desert.boulder_g", x = -12, y = 0, z = 14, f = 30, scale = 0.72 }, -- postgame7: the neck's apron broken up
    { id = "sq56_nk2", piece = "desert.rock_split", x = 62, y = 0, z = 24, f = 200, scale = 0.72 },
    { id = "sq56_nk3", piece = "desert.boulder_a", x = 6, y = 0, z = 60, f = 90, scale = 0.60 },   -- postgame9: solid (was a flat scatter)
    { id = "sq56_nk4", piece = "desert.boulder_h", x = 52, y = 0, z = 120, f = 120, scale = 0.72 },
    { id = "sq56_nk5", piece = "desert.boulder_c", x = -36, y = 0, z = 34, f = 60, scale = 0.84 }, -- postgame7: zoomed density (solid rock round the neck)
    { id = "sq56_nk6", piece = "desert.rock_pair_low", x = 84, y = 0, z = 70, f = 300, scale = 0.84 },
    { id = "sq56_nk7", piece = "desert.boulder_e", x = -22, y = 0, z = 92, f = 10, scale = 0.72 },
    { id = "sq56_t1r1", piece = "desert.boulder_d", x = -92, y = 20, z = -118, f = 40, scale = 0.6 },
    { id = "sq56_t1r2", piece = "desert.rock_cluster", x = 150, y = 20, z = -178, f = 120, scale = 0.6 },
    { id = "sq56_t1r3", piece = "desert.boulder_f", x = -20, y = 20, z = -186, f = 200, scale = 0.6 },
    { id = "sq56_t1r4", piece = "desert.rock_split", x = 120, y = 20, z = -118, f = 80, scale = 0.6 },
    -- (the wind-built DUNES are sculpted sand mounds - desert/SandDrift1 props - added by umbral/E14Side at content load)
    { id = "sq56_lane1", piece = "desert.boulder_a", x = 51, y = 0, z = 30, f = 0, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane2", piece = "desert.rock_pair_low", x = -22, y = 0, z = 62, f = 47, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane3", piece = "desert.boulder_c", x = 15, y = 0, z = 110, f = 94, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane4", piece = "desert.rock_split", x = -57, y = 0, z = 160, f = 141, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane5", piece = "desert.boulder_g", x = 9, y = 0, z = 196, f = 188, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane6", piece = "desert.boulder_e", x = -36, y = 0, z = 232, f = 235, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane7", piece = "desert.rock_cluster", x = 37, y = 0, z = 262, f = 282, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane8", piece = "desert.boulder_h", x = -24, y = 0, z = 300, f = 329, scale = 0.66 }, -- postgame8: boulders crowding the wash floor (zoomed density)
    { id = "sq56_lane9", piece = "desert.boulder_f", x = -58, y = 0, z = 150, f = 30, scale = 0.72 }, -- postgame8 b
    { id = "sq56_lane10", piece = "desert.rock_pair_low", x = 30, y = 0, z = 140, f = 300, scale = 0.72 },
    { id = "sq56_lane11", piece = "desert.boulder_d", x = -40, y = 0, z = 112, f = 120, scale = 0.72 },
    { id = "sq56_lane12", piece = "desert.boulder_g", x = 44, y = 0, z = 92, f = 60, scale = 0.72 },
    { id = "sq56_bay1", piece = "desert.boulder_e", x = -84, y = 0, z = 112, f = 10, scale = 0.60 }, -- postgame8 c: boulders in the bays (zoomed density; the wash floor's lane stays clear)
    { id = "sq56_bay2", piece = "desert.boulder_a", x = 82, y = 0, z = 84, f = 90, scale = 0.60 },
    { id = "sq56_bay3", piece = "desert.rock_pair_low", x = 122, y = 0, z = 80, f = 200, scale = 0.60 },
    { id = "sq56_lane16", piece = "desert.boulder_d", x = -44, y = 0, z = 172, f = 40, scale = 0.54 }, -- postgame9: the dunes' share of the density back as rock at the lane's edge
    { id = "sq56_lane17", piece = "desert.rock_pair_low", x = -2, y = 0, z = 116, f = 300, scale = 0.49 },
    { id = "sq56_pil1", piece = "desert.boulder_a", x = -60, y = 0, z = 40, f = 0, scale = 0.95 }, -- postgame9: was a rock pillar (r 10)
    { id = "sq56_pil2", piece = "desert.boulder_c", x = 80, y = 0, z = 170, f = 67, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil4", piece = "desert.rock_cluster", x = 70, y = 0, z = 40, f = 201, scale = 0.95 }, -- postgame9: was a rock pillar (r 11)
    { id = "sq56_pil5", piece = "desert.boulder_g", x = -64, y = 0, z = 200, f = 268, scale = 0.95 }, -- postgame9: was a rock pillar (r 10)
    { id = "sq56_pil6", piece = "desert.boulder_d", x = 52, y = 0, z = 250, f = 335, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil7", piece = "desert.rock_split", x = -70, y = 0, z = 100, f = 42, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil10", piece = "desert.boulder_c", x = -14, y = 0, z = 50, f = 243, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil11", piece = "desert.boulder_e", x = 64, y = 0, z = 90, f = 310, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil13", piece = "desert.boulder_g", x = 30, y = 0, z = 300, f = 84, scale = 0.95 }, -- postgame9: was a rock pillar (r 8)
    { id = "sq56_pil14", piece = "desert.boulder_d", x = -110, y = 0, z = 172, f = 151, scale = 0.95 }, -- postgame9: was a rock pillar (r 10)
    { id = "sq56_pil15", piece = "desert.rock_split", x = 128, y = 0, z = 150, f = 218, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil16", piece = "desert.boulder_h", x = -116, y = 0, z = 88, f = 285, scale = 0.95 }, -- postgame9: was a rock pillar (r 8)
    { id = "sq56_pil17", piece = "desert.boulder_a", x = 112, y = 0, z = 62, f = 352, scale = 0.95 }, -- postgame9: was a rock pillar (r 8)
    { id = "sq56_pil18", piece = "desert.boulder_c", x = 60, y = 0, z = 210, f = 59, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_pil19", piece = "desert.boulder_e", x = -70, y = 0, z = 250, f = 126, scale = 0.95 }, -- postgame9: was a rock pillar (r 9)
    { id = "sq56_ap3", piece = "desert.boulder_c", x = 46, y = 0, z = 48, f = 160, scale = 0.60 },
    { id = "sq56_lane18", piece = "desert.boulder_h", x = -36, y = 0, z = 230, f = 20, scale = 0.54 }, -- postgame9: the pillars' share as rock at the lane's edges
    { id = "sq56_lane21", piece = "desert.boulder_c", x = -64, y = 0, z = 186, f = 100, scale = 0.54 }, -- postgame9: the run-off scar's floor broken up
    { id = "sq56_lane22", piece = "desert.rock_cluster", x = -22, y = 0, z = 258, f = 330, scale = 0.49 },
    { id = "sq56_lane23", piece = "desert.boulder_a", x = 10, y = 0, z = 228, f = 15, scale = 0.43 },
    { id = "sq56_t1b1", piece = "desert.boulder_d", x = -8, y = 20, z = -152, f = 30, scale = 0.72 }, -- postgame9: rock on the snare terrace's edges (the zoomed density once the drift is cleared)
    { id = "sq56_t1b2", piece = "desert.rock_pair_low", x = -42, y = 20, z = -124, f = 120, scale = 0.72 },
    { id = "sq56_t1b3", piece = "desert.boulder_a", x = 46, y = 20, z = -112, f = 240, scale = 0.66 },
    { id = "sq56_t1b4", piece = "desert.boulder_c", x = 132, y = 20, z = -128, f = 300, scale = 0.72 },
    { id = "sq56_pg10_t2a", piece = "desert.boulder_e", x = -150, y = 40, z = -330, f = 20, scale = 0.8 }, -- postgame10: the camp tier's edges (the played save's zoomed walk share)
    { id = "sq56_pg10_t2b", piece = "desert.rock_pair_low", x = 60, y = 40, z = -350, f = 200, scale = 0.8 },
    { id = "sq56_pg10_t2c", piece = "glasslab.crates", x = 70, y = 40, z = -270, f = 40, scale = 0.7 },
    { id = "sq56_pg10_t2d", piece = "outskirt.drums_green_pair", x = -120, y = 40, z = -268, f = 0, scale = 0.8 },
    { id = "sq56_pg10_t2e", piece = "desert.boulder_d", x = 200, y = 40, z = -268, f = 90, scale = 0.7 },
    { id = "sq56_pg10_t1a", piece = "desert.boulder_g", x = -130, y = 20, z = -140, f = 60, scale = 0.6 },
    { id = "sq56_pg10_t1b", piece = "desert.rock_split", x = 70, y = 20, z = -180, f = 10, scale = 0.55 },
    -- T1: THE SNARE LINE - three stakes (their cords run to the net) and the hunters' gear
    { id = "sq56_stake_a", piece = "pg7.snare_stake", x = -60, y = 20, z = -170, f = 200 },
    { id = "sq56_stake_b", piece = "pg7.snare_stake", x = 110, y = 20, z = -164, f = 160 },
    { id = "sq56_stake_c", piece = "pg7.snare_stake", x = 176, y = 20, z = -142, f = 140 },
    { id = "sq56_kaya_crates", piece = "cipher_lab.metal_crates", x = 30, y = 20, z = -176, f = 0, scale = 0.45 },
    { id = "sq56_kaya_rope", piece = "original2.rope_coil", x = 130, y = 20, z = -176, f = 0, scale = 0.6, solid = false },
    -- T2: the chief's camp - the HALF-TRACK (its dispatch console in the cab), a tent, crates, the camp lamp, a fire
    { id = "sq56_halftrack", piece = "pg7.halftrack", x = 120, y = 40, z = -326, f = 0, scale = 1.0 },   -- (its dispatch console in the cab: sq56_console_at)
    { id = "sq56_odric_tent", piece = "glasslab.tent", x = -76, y = 40, z = -334, f = 0, scale = 1.0 },
    { id = "sq56_odric_crates", piece = "glasslab.crates", x = -30, y = 40, z = -346, f = 10, scale = 0.8 },
    { id = "sq56_odric_lamp", piece = "lights.barrel_lantern", x = 20, y = 40, z = -282, f = 0, solid = false },
    { id = "sq56_odric_fire", piece = "original.campfire", x = -40, y = 40, z = -296, f = 0, solid = false },
    -- the overlook (east): a cairn the rangers keep, the shard on the ledge
    { id = "sq56_cairn", piece = "desert.rock_stack", x = 206, y = 40, z = -306, f = 0, scale = 0.5 },
    { id = "sq56_gsh4", piece = "glasslab.shards", x = 186, y = 40, z = -304, f = 300, scale = 0.7, solid = false },
  },
  doors = {
    { id = "to_flats", x = 0, y = 0, z = 336, r = 14, to = { room = "plus:e14_flats", entry = 3 } },
  },
  finds = {
    { id = "sq56_find_grove", x = 200, y = 0, z = 120, item = 19, n = 1, hidden = true },   -- FULL RESTORE in the grove (hidden)
    { id = "sq56_find_ledge", x = -110, y = 40, z = -300, item = 68, n = 1 },                -- RARE CANDY by the chief's tent
  },
}
