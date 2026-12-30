-- COLOSSEUM+ LEGENDS round 29 room "plus:bt_lobby": THE ORRE BATTLE HALL's LOBBY (quests/bt.lua; COLOSSEUM_PLUS.md 19.42k). In from
-- the Hall's doors on CINDERSTEP's east bank. ASSEMBLED BY REFERENCE in Phenac's sandstone / glyph plaster (M1_out) and Realgam's
-- carpet (D4_tower_2F): a hall with its corners stepped round (legends/LegendShape), the RECEPTION DESK on a raised dais under
-- the Hall's emblem, the BP COUNTER (west alcove), the STREAK BOARD (east wall), the MEDIC, trophy plinths and benches; the
-- ARENA's doors north (the host walks challengers through - a warp; the doors open only during a run).
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local GOLD = { 220, 186, 90 }
local RUN = { flag = "bt.inrun" }
return {
  kind = "room",
  id = "plus:bt_lobby",
  base = "M1_houseA_1F",
  title = "BATTLE HALL",
  -- 1 = in from Cinderstep (south); 2 = back from the arena (by the north doors)
  entries = { { 0, 0, 122, 180 }, { 0, 0, -70, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -140, z0 = -120, x1 = 140, z1 = 140,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 140, 120 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    gloss = { a = 0.6, depth = 72, under = { 40, 34, 30 } }, -- coordfix btgloss (user: "the pillars darker parts are supposed to be under the floor ... reflections similar to how we have them in the e4"): the league halls' REFLECTIVE floor
    levels = { { -60, -120, 60, -86, 8 } },   -- the reception DAIS (the desk on it, the emblem over it)
    ramps = { { -14, -86, 14, -70, 8, 0, axis = "z" } },
    light = { amb = { 0.5, 0.47, 0.44 }, pts = { { 0, 60, -60, 1.0, 0.9, 0.7 }, { -100, 40, 0, 0.7, 0.65, 0.6 }, { 100, 40, 0, 0.7, 0.65, 0.6 } } },
    polish = {
      faces = false,
      doorways = { { x = 0, z = -120, y = 8, f = 0, kind = "door", w = 22, h = 28, depth = 4 } }, -- the ARENA's doors (north wall, facing into the lobby)
      hall = {
        surfaces = { sand = SAND, carpet = CARPET },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        ledges = { { y = 64, h = 4, d = 4, s = "band" } },
        floor = { ao = { w = 16, a = 0.45 },
          inlays = {
            { -12, -70, 12, 136, s = "carpet", tint = { 200, 90, 90 } },                                       -- the runner: doors -> desk
            { -64, -86, 64, -83, s = "plate", tint = GOLD },                                                     -- the dais' gold edge
            { -120, -20, -84, 40, s = "plate", tint = { 206, 196, 168 }, frame = { w = 2.5, h = 0.8, s = "band" } }, -- the counter's mat
            { 84, -20, 120, 40, s = "plate", tint = { 206, 196, 168 }, frame = { w = 2.5, h = 0.8, s = "band" } },   -- the board's mat
          },
          grates = { { -60, 100, -30, 104, s = "band", tint = { 150, 160, 176 } }, { 30, 100, 60, 104, s = "band", tint = { 150, 160, 176 } } } },
        rim = { w = 110, s = "band", face = "wall", tint = { 200, 188, 160 } },
        apron = { depth = 140, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = {
    dust = { rate = 3, x0 = -140, z0 = -120, x1 = 140, z1 = 140, h = 30, c = { 1.0, 0.95, 0.8 }, a = 0.2, wind = 1 },
    glows = { { 0, 50, -116, 16, c = { 1.0, 0.85, 0.5 }, a = 0.4, pulse = 3 }, { 116, 40, 10, 12, c = { 0.45, 1.0, 0.6 }, a = 0.35, pulse = 2 } },
  },
  npcs = {
    { id = "bt_host", char = 9, x = 14, y = 8, z = -102, f = 0, -- cpmap1: x 22 -> 14 (he stood in the desk's east wing)
 -- cpdoor1: beside the arena door (stood in it, x 0 z -106)
 talk = "bt.talk_host", name = "bt.host_name" },
    { id = "bt_clerk", char = 42, x = -112, y = 0, z = -13, f = 180, talk = "bt.talk_clerk", name = "bt.clerk_name" },
    { id = "bt_medic", char = 39, x = 96, y = 0, z = 90, f = 270, talk = "bt.talk_medic", name = "bt.medic_name" },
    { id = "bt_fan_1", char = 13, x = -84, y = 0, z = 40, f = 90, talk = "bt.talk_fan", name = "bt.fan_name" },
  },
  triggers = {
    { id = "bt_lobby_in", x = 0, y = 0, z = 106, w = 60, d = 16, script = "bt.lobby_in", walkIn = true },
    { id = "bt_board_look", x = 106, y = 0, z = 10, w = 14, d = 20, script = "bt.board", uxHint = { icon = "hand" } },
    { id = "bt_door_card", x = 0, y = 8, z = -114, w = 10, d = 6, script = "bt.door_card", when = { flag = "bt.inrun", is = false }, uxHint = { icon = "hand" } },
  },
  props = {
    { id = "bt_desk", piece = "furnish.pc_counter_white", x = -38, y = 8, z = -100, f = 0, scale = 0.9 },   -- cpmap1: +-34 -> +-38 (the host beside the door stood in the east wing) -- the desk in two wings, the HOST between (her front open)
    { id = "bt_desk_e", piece = "furnish.pc_counter_white", x = 38, y = 8, z = -100, f = 0, scale = 0.9 },
    { id = "bt_emblem", piece = "original2.gym_emblem", x = 0, y = 52, z = -118, f = 0, solid = false },
    { id = "bt_banner_w", piece = "signage.lit_panel", x = -40, y = 36, z = -118, f = 0, solid = false },
    { id = "bt_banner_e", piece = "signage.lit_panel", x = 40, y = 36, z = -118, f = 0, solid = false },
    { id = "bt_lamp_w", piece = "lights.lamp_stand", x = -58, y = 8, z = -112, f = 0 },
    { id = "bt_lamp_e", piece = "lights.lamp_stand", x = 58, y = 8, z = -112, f = 0 },
    { id = "bt_counter", piece = "furnish.mart_counter_white", x = -106, y = 0, z = 10, f = 90, scale = 0.8 },
    { id = "bt_counter_goods", piece = "furnish.mart_stand_white_a", x = -126, y = 0, z = -30, f = 90, scale = 0.7 },
    { id = "bt_board", piece = "signage.screen_green", x = 138, y = 30, z = 10, f = 270, solid = false, scale = 1.4 },
    { id = "bt_board_panel", piece = "crawler.gauge_panel", x = 138, y = 14, z = 10, f = 270, solid = false },
    { id = "bt_trophy_w", piece = "original.badge_plinth", x = -60, y = 0, z = -60, f = 0 },
    { id = "bt_trophy_e", piece = "original.badge_plinth", x = 60, y = 0, z = -60, f = 0 },
    -- cpmap1 (the coordinator's film: "the Battle Hall's fountain also stands on its runner: give a clear lane or move it like
    -- the League's"; user: "without being too cluttered"): the runner is open from the doors to the desk. The fountain stands in
    -- the south-west bay; gone: the four display cases, two of the four glass champions, three benches, four of the eight palms
    { id = "bt_bench_2", piece = "original2.stone_bench", x = 78, y = 0, z = 60, f = 0 },
    { id = "bt_palm_w", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -104, y = 0, z = -84, f = 0, scale = 0.8 }, -- cpmap1: a palm in each north bay (from -110,110: the fountain's bay)
    { id = "bt_palm_e", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 124, y = 0, z = 124, f = 0, scale = 0.8 }, -- cpmap1: from 110,110 (its pot stood in the medic's pod)
    { id = "bt_med_bed", piece = "realgam2.lab_pod", x = 124, y = 0, z = 88, f = 270, scale = 0.6 }, -- cpmap1: from 118,100
    { id = "bt_glass_w", piece = "lights.glass_lamp", x = -30, y = 0, z = 120, f = 0 },
    { id = "bt_glass_e", piece = "lights.glass_lamp", x = 30, y = 0, z = 120, f = 0 },
    -- the CHAMPIONS' FOUNTAIN (cpmap1: from 0,22 on the runner, scale 1.9), columns down both sides of the runner
    { id = "bt_fountain", piece = "realgam2.statue_fountain", x = -96, y = 0, z = 88, f = 180, scale = 1.5, coll = { "cyl", r = 18 } }, -- cpmap1
    { id = "bt_col_1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -46, y = -33, z = -44, f = 0 },
    { id = "bt_col_2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 46, y = -33, z = -44, f = 0 },
    { id = "bt_col_3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -46, y = -33, z = 0, f = 0 },
    { id = "bt_col_4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 46, y = -33, z = 0, f = 0 },
    { id = "bt_col_5", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -46, y = -33, z = 44, f = 0 },
    { id = "bt_col_6", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 46, y = -33, z = 44, f = 0 },
    { id = "bt_col_7", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = -46, y = -33, z = 88, f = 0 },
    { id = "bt_col_8", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, scale = 1.2, x = 46, y = -33, z = 88, f = 0 },
    { id = "bt_planter_1", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 68, y = 0, z = 122, f = 0, scale = 0.8 }, -- coordfix btpalm (user: "missing the palm trees from phenac in the planters") -- cpmap1: from -104,72 (the fountain's bay)
    { id = "bt_planter_2", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 104, y = 0, z = -84, f = 0, scale = 0.8 }, -- coordfix btpalm z 40 -> 56: off the board's mat (user: "missing the palm trees from phenac in the planters") -- cpmap1: the north-east bay
    { id = "bt_champ_w", piece = "glasslab.statue", x = -74, y = 0, z = -2, f = 90, scale = 0.8 },   -- past champions in glass
    { id = "bt_champ_e", piece = "glasslab.statue", x = 74, y = 0, z = -2, f = 270, scale = 0.8 },
    -- cpmap1: the four palms on the runner (+-26 at z -60 / 72: fronds over the carpet) are gone
  },
  doors = {
    { id = "to_cinderstep", x = 0, y = 0, z = 162, r = 10, to = { room = "plus:cinderstep", entry = 10 } },
    { id = "to_arena", x = 0, y = 8, z = -116, r = 5, to = { room = "plus:bt_arena", entry = 1 }, when = RUN,
      look = { room = "M4_out", set = 2, x = 0, y = 8, z = -120.8, f = 0 } },
  },
}