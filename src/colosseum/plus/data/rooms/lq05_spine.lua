-- COLOSSEUM+ KYOGRE round 2 room "plus:lq05_spine": THE PRESSURE DOME - THE PUMP SPINE (LQ05; COLOSSEUM_PLUS.md 27.9). The
-- dome's flooded intake: winding PIPES (OceanShape paths) branch at three junctions, in the dome's own pressure-dark.
-- PUZZLE 5 - SONAR IN THE PIPES: at each junction a SONAR BUOY pings the pipe that runs on (its beacon line); every other
-- branch is an intake that SWEEPS Wes back to the junction's buoy (ocean.maze: the undertows off the safe lane, as the
-- Blackwater Flats). Never a soft-lock: a wrong pipe only puts him back at the last junction. At the end, the PUMP HEART
-- and the second PRESSURE LENS (the takeover: a LIGHT lead re-tunes it); DIVER VARN guards (kyogre3: renamed from SKELL - LQ09's Skell is the sky crew's chief) the middle junction.
local ROCK = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
-- the pipe that runs on (the safe lane through all three junctions)
local LANE = { { 0, 250 }, { 0, 170 }, { 90, 120 }, { 120, 40 }, { 60, -20 }, { -60, -40 }, { -100, -110 }, { -40, -190 }, { 0, -230 } }
local LIT = { flag = "lq05.lens2" }
return {
  kind = "room",
  id = "plus:lq05_spine",
  base = "M1_houseA_1F",
  title = "PUMP SPINE",
  underwater = true,
  underLook = "steel", -- under1: the look below the water (plus/under/UnderLook1)
  -- 1 = in from the ballast hall's deck hatch (south); 2 = back from the cage hall (north)
  entries = { { 0, 0, 250, 180 }, { 0, 0, -240, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -260, z0 = -280, x1 = 260, z1 = 280,
    wallH = -2,
    dress = { floor = FLOOR, wall = ROCK, trim = ROCK, plate = LPLATE },
    clear = { 0.0, 0.02, 0.05 },
  },
  ocean = {
    fog = { 200, 900, 0.01, 0.05, 0.1 },
    shape = {
      cell = 8, fill = 1,
      areas = {
        { "path", h = 0, w = 40, pts = LANE },                                                         -- the pipe that runs on
        { "path", h = 0, w = 36, pts = { { 0, 170 }, { -110, 130 }, { -190, 60 }, { -200, -10 } } },   -- junction 1: the west intake
        { "path", h = 0, w = 36, pts = { { 120, 40 }, { 200, -10 }, { 214, -110 } } },                 -- junction 2: the east intake
        { "path", h = 0, w = 36, pts = { { -60, -40 }, { -170, -60 }, { -214, -150 } } },               -- junction 3: the west sump
        { "disc", 0, 170, 30, h = 0 }, { "disc", 120, 40, 30, h = 0 }, { "disc", -60, -40, 30, h = 0 },  -- the junctions
        { "disc", 0, -226, 46, h = 0 },                                                                -- THE PUMP HEART
        { "path", h = 0, w = 30, pts = { { 0, 250 }, { 0, 280 } } }, { "path", h = 0, w = 30, pts = { { 0, -240 }, { 0, -280 } } },
      },
      face = { h = 90, noLip = true, over = 12, open = false, back = 26, amp = 4, scale = 26, low = 14, lowCrown = 40, tile = 34, tex = ROCK, crownTex = LPLATE,
        tint = { 120, 150, 170 }, topDark = 0.7, seed = 47 },
      ledge = { amp = 1.5, tex = LPLATE, tint = { 150, 170, 186 } },
    },
    -- the intakes: every cell off the pipe that runs on sweeps Wes back to the junction he came through
    maze = {
      { id = "j1", x0 = -260, z0 = 90, x1 = 260, z1 = 210, lane = LANE, w = 40, back = { 0, 196, 180 }, line = "spine_swept" },
      { id = "j1b", x0 = -260, z0 = -40, x1 = 60, z1 = 90, lane = LANE, w = 40, back = { 0, 196, 180 }, line = "spine_swept" },
      { id = "j2", x0 = 60, z0 = -130, x1 = 260, z1 = 90, lane = LANE, w = 40, back = { 110, 70, 200 }, line = "spine_swept" },
      { id = "j3", x0 = -260, z0 = -180, x1 = -40, z1 = -40, lane = LANE, w = 40, back = { -40, -34, 250 }, line = "spine_swept" },
    },
    sonar = {
      buoys = { { id = "sb1", x = 12, y = 0, z = 192, line = "s1" }, { id = "sb2", x = 114, y = 0, z = 64, line = "s2" }, { id = "sb3", x = -64, y = 0, z = -60, line = "s3" } },
      lines = { s1 = { pts = { LANE[2], LANE[3], LANE[4] }, show = 10 }, s2 = { pts = { LANE[4], LANE[5], LANE[6] }, show = 10 },
        s3 = { pts = { LANE[6], LANE[7], LANE[8], LANE[9] }, show = 10 } },
    },
    dark = { radius = { none = 24, water = 50, light = 60, radiant = 84, irid = 100 }, strength = 0.92 },
    glows = {
      { -24, 20, -226, 12, c = { 0.7, 0.3, 1.0 }, pulse = 2, when = { flag = "lq05.lens2", is = false } }, { -24, 20, -226, 14, c = { 1.0, 0.85, 0.35 }, when = LIT },
      { -200, 6, -10, 7, c = { 1.0, 0.3, 0.2 }, pulse = 4 }, { 214, 6, -110, 7, c = { 1.0, 0.3, 0.2 }, pulse = 4 }, { -214, 6, -150, 7, c = { 1.0, 0.3, 0.2 }, pulse = 4 },
    },
  },
  look = { cam = { dist = 240, pitch = 0.82 } },
  obstacles = {
    { id = "lq05_spine_board", kind = "sign", x = 16, y = 0, z = 212, f = 270, -- kyogre5: on the pipe's wall, its front on the walk (was in the rock: no front)
      look = "lq05.spine_board", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "lq05_varn", char = 27, x = 100, y = 0, z = 70, f = 300, trainer = "lq05.varn", sight = 60, name = "lq05.varn_name" },
  },
  triggers = {
    { id = "lq05_spine_in", x = 0, y = 0, z = 250, w = 40, d = 14, h = 30, script = "lq05.arrive_spine", when = { flag = "lq05.seen_spine", is = false } },
    { id = "lq05_sping1", x = 8, y = 0, z = 180, w = 20, d = 12, h = 30, script = "lq05.sping1" },
    { id = "lq05_sping2", x = 108, y = 0, z = 76, w = 20, d = 12, h = 30, script = "lq05.sping2" },
    { id = "lq05_sping3", x = -62, y = 0, z = -46, w = 20, d = 12, h = 30, script = "lq05.sping3" },
    { id = "lq05_aid4", x = 30, y = 0, z = -196, w = 18, d = 12, h = 30, script = "lq05.first_aid" },  -- the pump crew's locker (a rest)
    { id = "lq05_lens2", x = -24, y = 0, z = -214, w = 24, d = 14, h = 30, script = "lq05.lens2" },
  },
  props = {
    -- under1: dressed along the walls, off every way, item and wheel (nothing here blocks)
    { id = "un_1", piece = "reef1.anemone", x = -94, y = 0, z = -84, f = 122, scale = 0.99, solid = false }, { id = "un_2", piece = "reef1.anemone", x = 96, y = 0, z = 6, f = 149, scale = 0.79, solid = false },
    { id = "un_3", piece = "reef1.anemone", x = 36, y = 0, z = -24, f = 95, scale = 0.81, solid = false }, { id = "un_4", piece = "reef1.anemone", x = 16, y = 0, z = 156, f = 277, scale = 0.81, solid = false },
    { id = "un_5", piece = "original.coral_rock", x = 96, y = 0, z = 96, f = 153, scale = 0.90, solid = false }, { id = "un_6", piece = "original.coral_rock", x = 6, y = 0, z = -214, f = 350, scale = 0.99, solid = false },
    { id = "un_7", piece = "original.coral_rock", x = -74, y = 0, z = -154, f = 339, scale = 0.78, solid = false }, { id = "un_8", piece = "original3.barnacle_rock", x = 76, y = 0, z = 136, f = 276, scale = 0.66, solid = false },
    { id = "un_9", piece = "original3.barnacle_rock", x = -14, y = 0, z = 186, f = 21, scale = 0.84, solid = false }, { id = "un_10", piece = "original3.barnacle_rock", x = -34, y = 0, z = -24, f = 11, scale = 0.63, solid = false },
    { id = "un_11", piece = "reef1.tube_sponge", x = -4, y = 0, z = -24, f = 175, scale = 0.78, solid = false }, { id = "un_12", piece = "reef1.tube_sponge", x = 106, y = 0, z = 36, f = 298, scale = 0.86, solid = false },
    { id = "un_13", piece = "reef1.tube_sponge", x = 66, y = 0, z = -4, f = 188, scale = 0.87, solid = false }, { id = "un_14", piece = "original.seaweed", x = -104, y = 0, z = -114, f = 242, scale = 0.62, solid = false },
    { id = "un_15", piece = "original.seaweed", x = -54, y = 0, z = -154, f = 149, scale = 0.63, solid = false }, { id = "un_16", piece = "reef1.shell_bed", x = 126, y = 0, z = 36, f = 237, scale = 0.77, solid = false },
    -- /under1
    { id = "s_pump", piece = "cipher_lab.generator", x = 30, y = 0, z = -248, f = 0, scale = 1.1 },
    { id = "s_fan", piece = "cipher_lab.fan_frame", x = -24, y = 0, z = -240, f = 0, solid = false },
    { id = "s_pipe1", piece = "cipher_lab.pipe_post_a", x = -20, y = 0, z = 120, f = 0 },
    { id = "s_pipe2", piece = "cipher_lab.pipe_post_b", x = 150, y = 0, z = 0, f = 0 },
    { id = "s_pipe3", piece = "cipher_lab.pipe_post_a", x = -120, y = 0, z = -90, f = 0 },
    { id = "s_clamp1", piece = "cipher_lab.floor_clamp", x = -180, y = 0, z = 40, f = 0, solid = false },
    { id = "s_clamp2", piece = "cipher_lab.floor_clamp", x = 200, y = 0, z = -60, f = 0, solid = false },
    { id = "s_duct", piece = "cipher_lab.duct_block", x = -200, y = 0, z = -130, f = 0 },
  },
  doors = {
    { id = "to_ballast", x = 0, y = 0, z = 276, r = 12, to = { room = "plus:lq05_ballast", entry = 2 } },
    { id = "to_cage", x = 0, y = 0, z = -276, r = 12, to = { room = "plus:lq05_cage", entry = 1 } },
  },
}
