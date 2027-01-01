-- COLOSSEUM+ NORTHERN ICE REGION, round 1 room "plus:ice_cave1": the RIMEGLASS CAVERN, the glacier's mouth hall (COLOSSEUM_PLUS.md
-- 15.23). A NEW layout (hm/HmGround `cave`) ASSEMBLED in the ORRE LOOK BY REFERENCE, the way LEGENDS built Frostvein Hollow:
-- Mt. Battle's cavern rock (D2_magma_1's grey rock sheet) for floor, walls and cliff faces, its steel plate under the old
-- heat-spring works; a cold blue light; the round-11 ICE SHEET (hm/HmGym11 `ice`) drawn by legends/LegendLook's COLD LOOK
-- (glossy ice, frost, drifts, icicles, crystals, mist, glints). The game's interior rule (16.4a): the south side is the low cut
-- wall with the doorway (the way back out to the glacier) and the dark porch.
-- THE PUZZLES: (1) the SLIDE - Wes slides the way he sets off until a rock or the wall stops him; the only way off the north
-- side is the gap in the ice wall (x 60..84) (tests/colosseum_ice1_test solves it on the room's own walls); (2) FIRE melts the
-- ICE WALL sealing the HEAT SPRING's valve alcove (TypePuzzle `ice_wall`); (3) ICE freezes the meltwater channel into a
-- walkway to the way down (TypePuzzle `ice_walk`). Nothing soft-locks: the ORRE RANGERS' loan POKeMON help (TypePuzzle.LOAN).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
return {
  kind = "room",
  id = "plus:ice_cave1",
  base = "M1_houseA_1F",
  title = "RIMEGLASS CAVERN",
  -- 1 = from the glacier (the porch); 2 = back up from THE DEEP RIME (north of the channel)
  entries = { { 0, 0, 176, 180 }, { 90, 0, -176, 0 } },
  ground = {
    camCut = { h = 12, pitch = 0.62 }, -- polish11: cut as deep as a 0.62 camera would need (the audit saw the ice's 50 u side walls over Wes on the landing north of the ice wall from the zoomed-out camera); polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -140, z0 = -250, x1 = 140, z1 = 190,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    polish = { faces = { inset = 4, peaks = 12, minH = 20, tint = { 176, 190, 214 } }, scree = { n = 3, r = 6, h = 5 },
      -- polish5: no black void past the cut south wall and the wall tops: the cave floor runs on into the dark, the rock tops carried out
      hall = { apron = { depth = 140, s = "floor", tint = { 120, 134, 156 } }, rim = { w = 110, s = "trim", tint = { 96, 108, 128 } } } },
    walls = {
      { -140, -100, -100, 100, 50 }, { 100, -100, 140, 100, 50 },          -- the ice's sides
      { -140, -110, 60, -100, 50 }, { 84, -110, 140, -100, 50 },           -- the ice wall north, one gap (x 60..84)
      -- (polish12: rock12 = the slide rocks drawn as sculpted rock by polish/PolishSculpt; the boxes stay the collision)
      { -10, -40, 10, -20, 14, rock12 = true },                                           -- rock 1 (centre)
      { 54, -100, 64, -86, 14, rock12 = true },                                           -- rock 2 (by the gap)
      { -74, 30, -54, 50, 14, rock12 = true },                                            -- rock 3 (west)
      { 30, 60, 46, 76, 14, rock12 = true },                                              -- rock 4 (east)
      { 58, -8, 80, 8, 14, rock12 = true },                                               -- rock 5 (below the gap)
      { -40, -80, -12, -64, 14, rock12 = true },                                          -- rock 6 (the hall's pillar)
      -- the landing: the valve alcove (west) and the channel corridor (east) down to THE DEEP RIME
      { -140, -250, -104, -160, 50 }, { -56, -250, 30, -160, 50 },
      { 30, -250, 74, -190, 50 }, { 106, -250, 140, -190, 50 },
    },
    plates = { { -104, -250, -56, -200, 0.6 } },
    clear = { 0.03, 0.05, 0.08 },
    light = { amb = { 0.46, 0.54, 0.68 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.6, 0.78 } },
      pts = { { 0, 30, 0, 0.5, 0.7, 1.0, k = { 1, 0.004, 0.00012 } }, { -80, 24, -210, 0.9, 0.7, 0.5, k = { 1, 0.006, 0.0002 } },
        { 90, 24, -210, 0.5, 0.75, 1.0, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK },
      cliffs = { surface = "rock" },
      mouths = { { x0 = 76, x1 = 104, y = 0, h = 28, z = -250, depth = 22 } },
      lumps = { { x = -128, z = 170, r = 12, h = 8 }, { x = 128, z = 160, r = 12, h = 9 }, { x = 126, z = -140, r = 10, h = 8 } },
    },
  },
  fx = {
    vents = { { -120, 0, -140, dark = true }, { 120, 0, 140, dark = true } },
    haze = { 0.7, 0.82, 1.0, 0.06 },
  },
  look = {
    -- polish12: the slide rocks fitted to their collision boxes (a lump reaches 1.27 r: at 16-18 r Wes, stopped against
    -- a box, stood INSIDE the drawn rock - pairs11f row 3); the two wide boxes as two lumps each
    rocks = { { 0, -30, 9, 19, snow = true }, { 59, -93, 6.5, 17, snow = true }, { -64, 40, 10, 19, snow = true }, { 38, 68, 8.5, 18, snow = true },
      { 64, 0, 7, 19, snow = true }, { 74, -1, 7, 16, snow = true }, { -33, -72, 8, 19, snow = true }, { -19, -71, 8, 17, snow = true }, { -126, 128, 16, 34, lean = 0.2 }, { 128, 118, 14, 30, lean = -0.2 },
      { -128, -230, 14, 30 }, { 130, -150, 12, 24 }, { -132, 40, 9, 16, snow = true }, { 132, 10, 8, 14, snow = true } },
    hideIce = true,
    ice = { { -100, -100, 100, 100, r = 26, soft = 7 } },
    frost = { { 0, 150, 46, 0.55 }, { 40, 120, 30, 0.4 }, { 72, -140, 40, 0.5 }, { -80, -140, 30, 0.45 }, { 0, -130, 34, 0.4 },
              { -118, 120, 26, 0.5 }, { 118, 100, 24, 0.45 }, { -120, 0, 22, 0.35 }, { 120, -40, 22, 0.35 } },
    drifts = { { -124, 172, 16, 12, 7 }, { 126, 166, 15, 12, 8 }, { 124, -140, 15, 12, 7 }, { 0, -150, 14, 9, 5 } },
    icicles = { { -140, -100.5, 60, -100.5, 50, 16, 9 }, { 84, -100.5, 140, -100.5, 50, 9, 9 },
                { -99.5, -96, -99.5, 96, 50, 14, 8 }, { 99.5, -96, 99.5, 96, 50, 14, 8 }, { -140, -251, 140, -251, 70, 28, 14 } },
    crystals = { { -122, -120, 14 }, { 124, -128, 12 }, { -126, 66, 11, n = 4 }, { 126, 40, 13 }, { 40, -150, 9, n = 4 }, { -24, -170, 12 } },
    roof = { -140, -250, 140, 190, 90, 40, droop = 18, openSouth = 60 },
    mist = { { 90, -215, 50 }, { -100, 150, 40 }, { 100, 150, 40 } },
    sparkle = 8,
    glows = { { -80, 18, -215, 20, c = { 1.0, 0.6, 0.3 }, a = 0.22, pulse = 1.4, when = { flag = "ice.spring_on" } },
      { 90, 16, -214, 22, c = { 0.45, 0.72, 1.0 }, a = 0.24, pulse = 1.1 } },
    grade = { 0.5, 0.72, 1.0, 0.07, vignette = 0.7 },
  },
  -- polishC: the MELTWATER CHANNEL runs (an animated sheet over the puzzle's still gap water) until ICE freezes it
  ocean = { lake = { water = {}, y = 0.6, minY = 0.4, dim = 0.85,
    sheets = { { { 75, -236 }, { 90, -239 }, { 105, -235 }, { 106, -192 }, { 90, -189 }, { 74, -193 }, when = { flag = "ice.channel_frozen", is = false } },
      -- polishC2: the VALVE's ice wall, melted by FIRE, leaves moving meltwater in the alcove's mouth (each sheet its own `when`)
      { { -106, -176 }, { -80, -179 }, { -54, -175 }, { -52, -157 }, { -80, -153 }, { -107, -158 }, when = { flag = "ice.valve_thawed" } } } } },
  doors = {
    { id = "cave1_out", x = 0, y = 0, z = 212, r = 10, to = { room = "plus:ice_road", entry = 4 } },
    { id = "to_cave2", x = 90, y = 0, z = -246, r = 10, to = { room = "plus:ice_cave2", entry = 1 } },
  },
  zones = { { id = "cave1_wild", x = 0, y = 0, z = 140, w = 240, d = 60, h = 40, table = "ice.cave", rate = 0.05 } },
  triggers = {
    -- the HEAT SPRING's valve (main quest): open it once the ice wall is gone
    { id = "valve", x = -80, y = 0, z = -222, w = 44, d = 34, script = "ice.valve" },
  },
  obstacles = {
    { id = "ice1", kind = "ice", x = 0, y = 0, z = 0, w = 200, d = 200 },
    { id = "valve_ice", kind = "type", thing = "ice_wall", x = -80, y = 0, z = -166, f = 0, w = 48, d = 12, h = 30, flag = "ice.valve_thawed", look = "ice.tp_valve_ice" },
    { id = "channel", kind = "type", thing = "ice_walk", x = 90, y = 0, z = -214, f = 0, w = 32, d = 48, gap = "water", flag = "ice.channel_frozen", look = "ice.tp_channel" },
    { id = "ice1_sign", kind = "sign", x = 40, y = 0, z = 140, f = 0, look = "ice.cave_sign", color = { 190, 220, 245 }, piece = "original3.signpost_old" },
  },
  npcs = {
    -- the saboteur (main quest): a Cipher remnant peon who froze the outpost's heat spring
    { id = "ice_peon", char = 30, x = 0, y = 0, z = -150, f = 90, talk = "ice.talk_peon", name = "ice.peon_name", when = { flag = "ice.asked" } },
  },
  props = {
    { id = "c1_pipes", piece = "cipher_lab.machine_pipes", x = -120, y = 0, z = -230, f = 90 },
    { id = "c1_post", piece = "cipher_lab.pipe_post_b", x = -80, y = 0, z = -244, f = 0 },
    { id = "c1_cyl", piece = "cipher_lab.steel_cylinders", x = -40, y = 0, z = -150, f = 0 },
    { id = "c1_lamp", piece = "lights.barrel_lantern", x = 40, y = 0, z = -150, f = 0 },
  },
  finds = {
    { id = "ice_cave1_f1", x = 126, z = -130, item = 2, n = 3 },                    -- ULTRA BALL x3 on the landing
    { id = "cave1_f2", x = -96, z = 176, item = 212, n = 1, hidden = true },  -- NEVERMELTICE at the foot of the porch's drift (polishC: was inside the drift's rock, -126,176 - unreachable)
  },
}
