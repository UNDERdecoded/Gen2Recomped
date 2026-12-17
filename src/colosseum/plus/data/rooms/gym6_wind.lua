-- COLOSSEUM+ round 11 room "plus:gym6_wind": GYM 6 of the ORRE GYM CIRCUIT, the WINDWARD GYM (FLYING; leader WREN
-- ADAIR, Old Tobin's grand-niece; COLOSSEUM_PLUS.md 16.2 / 16.16). A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK
-- from Mt. Battle's valley sheet BY REFERENCE (hm/HmDress); original: the layout.
-- Round 14 (16.19; user: "the same mechanic of a SWITCH ... square rooms"): the fan switches are gone - the gym is now a
-- WIND CANYON of rock pillars standing out of a deep gorge, and its core is UPDRAFTS and WIND TUNNELS (puzzle/GymMech14):
--   1) from the entrance ledge, a ROPE must be carried over the first chasm - a FLYING-type POKeMON flies it across (the
--      TYPE PUZZLE kit, a deck bridge; the ORRE RANGERS lend a PIDGEY otherwise);
--   2) on the first pillar an UPDRAFT (step into its swirl) lifts Wes up to the high west pillar;
--   3) a WIND TUNNEL gusts him east across the gorge to the high east pillar;
--   4) a second updraft carries him onto the leader's summit (its barrier drops when the three sky trainers are beaten);
--   the way back down is by DOWNDRAFT chutes (summit -> east pillar -> entrance ledge). Nothing here is a switch.
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 64 }
local PANEL = { room = "D2_valley_1", mat = 1, px = { 372, 642, 186, 96 }, tile = 40 }
local HAZARD = { room = "D2_valley_1", mat = 1, px = { 240, 962, 300, 58 }, tile = 60 }
local EMBLEM = { room = "D2_valley_1", mat = 1, px = { 705, 955, 175, 65 }, tile = 40 }
local CLIFF = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 50 }
local BEAT3 = { all = { { flag = "gym6.beat_hand1" }, { flag = "gym6.beat_hand2" }, { flag = "gym6.beat_hand3" } } }
return {
  kind = "room",
  id = "plus:gym6_wind",
  base = "M1_houseA_1F",
  title = "WINDWARD GYM",
  entries = { { 0, 0, 236, 180 } },
  ground = {
    kind = "hall", x0 = -150, z0 = -250, x1 = 150, z1 = 250,
    wallH = 170, -- plus14: the gorge's walls rise past anything the camera sees
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = { floor = ROCK, wall = CLIFF, band = { room = "D2_valley_1", mat = 1, px = { 372, 642, 186, 96 }, tile = 40, h = 16 }, trim = ROCK, plate = EMBLEM },
    levels = {
      -- the ENTRANCE LEDGE (40), up a stair from the doorway (the gorge floor below is never reached)
      { -150, 160, -16, 250, 40 }, { 16, 160, 150, 250, 40 }, { -16, 160, 16, 200, 40 },
      { -150, 40, -60, 140, 40 },      -- PILLAR 1 (over the rope chasm)
      { -150, -110, -50, 0, 80 },      -- the HIGH WEST pillar
      { 40, -120, 150, 0, 80 },        -- the HIGH EAST pillar
      { 100, -250, 150, -120, 80 },    -- (its north spur)
      { -70, -250, 70, -170, 120 },    -- the SUMMIT (the leader's)
    },
    ramps = { { -16, 200, 16, 250, 40, 0 } }, -- the doorway's stair up to the ledge (high end north)
    plates = { { -60, -248, 60, -232, 120.6 } },
    clear = { 0.62, 0.74, 0.86 },
    light = { amb = { 0.66, 0.68, 0.72 }, inf = { { 0.35, 0.9, 0.25, 0.85, 0.82, 0.75 } } },
    terrain = {
      surfaces = { rock = CLIFF, rail = HAZARD, steel = PANEL },
      cliffs = { surface = "rock" },
      railings = { { -70, -170, 30, -170, 120 }, { -150, 160, -116, 160, 40 }, { -84, 160, -16, 160, 40 } },
      lumps = {
        { x = -140, y = 40, z = 240, r = 12, h = 24, n = 7 }, { x = 140, y = 40, z = 232, r = 14, h = 30, n = 8 },
        { x = -140, y = 80, z = -100, r = 10, h = 22, n = 7 }, { x = 140, y = 80, z = -10, r = 10, h = 18, n = 7 },
        { x = -62, y = 120, z = -244, r = 12, h = 40, n = 8 }, { x = 62, y = 120, z = -244, r = 12, h = 40, n = 8 },
      },
    },
    -- polish3: the wind gorge to Mt. Battle's look (polish/PolishTerrain + polish/PolishHall; collision unchanged): broken
    -- rock skins with a ragged skyline on the gorge walls, scree, the plateau carried out past the wall tops into the sky,
    -- the summit shrine's framed backdrop, the gorge running on past the doorway
    polish = {
      faces = { inset = 7, peaks = 40, tint = { 214, 208, 200 } },
      scree = { n = 1.2, r = 8, h = 6 },
      hall = {
        backdrop = { x = 0, z = -250, y = 120, w = 90, h = 40, s = "steel", frame = "rock", tint = { 220, 220, 226 } },
        posts = { { x = -62, z = -244, y = 120, w = 8, h = 34, s = "rock" }, { x = 62, z = -244, y = 120, w = 8, h = 34, s = "rock" } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- the summit's GALE emblem inlaid before WREN, steel deck plates at the ledge's head, contact shade at the faces' feet
        floor = {
          inlays = { { -30, -198, 30, -176, y = 120, s = "steel", tint = { 210, 210, 216 }, frame = { w = 2.5, h = 0.8, s = "rail" } }, { -16, 160, 16, 196, y = 40, s = "steel", tint = { 200, 200, 206 }, frame = { w = 2, h = 0.7, s = "rail" } } },
          medallions = { { 0, -212, 9, y = 120, s = "plate", ring = { w = 2.5, h = 0.8, s = "rail" } } },
          ao = { w = 18, a = 0.4, levels = false },
        },
        rim = { w = 170, s = "rock", face = "rock", tint = { 190, 186, 180 } },
        apron = { depth = 200, s = "floor", tint = { 180, 176, 170 } },
      },
    },
  },
  -- polish3: cloud drifting through the gorge below the ledges and round the summit
  look = {
    mist = { { -80, 60, 60, y = 12 }, { 60, -40, 70, y = 10 }, { 0, 150, 50, y = 14 }, { 100, -200, 46, y = 70 }, { -110, -200, 46, y = 70 } },
  },
  obstacles = {
    -- 1) the ROPE over the first chasm (TYPE PUZZLE: FLYING; a deck bridge at the ledges' height)
    { id = "rope", kind = "type", thing = "rope_line", x = -100, y = 40, z = 150, f = 0, w = 26, d = 20, deck = true, flag = "gym6.rope" },
    -- 2) UPDRAFT 1: pillar 1 -> the high west pillar
    { id = "updraft1", kind = "rider", ride = "updraft", auto = true, r = 13, x = -120, y = 40, z = 66,
      path = { { -120, 40, 66 }, { -120, 104, 20 }, { -110, 80, -24 } }, exits = { { -120, 66, 40 }, { -110, -24, 80 } }, speed = 70, back = false, look = "gym6.updraft_look" },
    -- 3) the WIND TUNNEL east across the gorge
    { id = "tunnel", kind = "rider", ride = "gust", auto = true, r = 11, x = -60, y = 80, z = -60,
      path = { { -60, 80, -60 }, { -10, 88, -60 }, { 52, 80, -60 } }, exits = { { -60, -60, 80 }, { 60, -60, 80 } }, speed = 80, back = false, look = "gym6.tunnel_look" },
    -- 4) UPDRAFT 2: the east pillar's spur -> the summit (south of the leader's barrier)
    { id = "updraft2", kind = "rider", ride = "updraft", auto = true, r = 13, x = 124, y = 80, z = -150,
      path = { { 124, 80, -150 }, { 110, 146, -170 }, { 40, 120, -182 } }, exits = { { 124, -150, 80 }, { 36, -180, 120 } }, speed = 70, back = false, look = "gym6.updraft_look" },
    { id = "gate_leader", kind = "gate", x = 0, y = 120, z = -196, w = 140, d = 10, look = "gym6.leader_gate", when = BEAT3 },
    -- the DOWNDRAFT chutes: the summit -> the east pillar; the east pillar -> the entrance ledge
    { id = "chute1", kind = "rider", ride = "gust", auto = true, r = 10, x = -50, y = 120, z = -182,
      path = { { -50, 120, -182 }, { 20, 112, -140 }, { 76, 80, -100 } }, exits = { { -50, -182, 120 }, { 76, -100, 80 } }, speed = 80, back = false, look = "gym6.chute_look" },
    { id = "chute2", kind = "rider", ride = "gust", auto = true, r = 10, x = 130, y = 80, z = -12,
      path = { { 130, 80, -12 }, { 130, 64, 80 }, { 130, 40, 176 } }, exits = { { 130, -12, 80 }, { 120, 184, 40 } }, speed = 80, back = false, look = "gym6.chute_look" },
    { id = "hall_sign", kind = "sign", x = 44, y = 40, z = 222, f = 0, look = "gym6.hall_sign", color = { 120, 180, 230 }, piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "hand1", char = 5, x = -86, y = 40, z = 110, f = 270, trainer = "gym6.hand1", sight = 50, name = "gym6.hand1_name" },
    { id = "hand2", char = 19, x = -140, y = 80, z = -50, f = 90, trainer = "gym6.hand2", sight = 80, name = "gym6.hand2_name" },
    { id = "hand3", char = 7, x = 110, y = 80, z = -60, f = 270, trainer = "gym6.hand3", sight = 50, name = "gym6.hand3_name" },
    { id = "wren", char = 8, x = 0, y = 120, z = -225, f = 0, talk = "gym6.talk_wren", name = "gym6.wren_name" },
  },
  props = {
    { id = "emblem", piece = "original2.gym_emblem", x = 0, y = 120, z = -247, f = 0, solid = false },
    { id = "lamp_sum_w", piece = "lights.lamp_stand", x = -40, y = 120, z = -238, f = 0, solid = false },
    { id = "lamp_sum_e", piece = "lights.lamp_stand", x = 40, y = 120, z = -238, f = 0, solid = false },
    -- Mt. Battle's hardy mountain plants on the pillars (disc pieces by reference) and the round-3 pines
    { id = "bush_l1", piece = "mt_battle.bush_b", x = -136, y = 40, z = 200, f = 0, solid = false },
    { id = "bush_l2", piece = "mt_battle.hedge_row_a", x = 120, y = 40, z = 214, f = 0, solid = false },
    { id = "fern_p1", piece = "mt_battle.fern_cluster_a", x = -140, y = 40, z = 120, f = 0, solid = false },
    { id = "pine_w", piece = "relic_forest.tree_pine_b", x = -140, y = 80, z = -40, f = 0, solid = false , scale = 0.6 }, -- polish3: a sanctuary pine (disc cut; was the original orre_pine)
    { id = "bush_e", piece = "mt_battle.bush_d", x = 144, y = 80, z = -100, f = 0, solid = false },
    { id = "pine_e", piece = "relic_forest.tree_pine_c", x = 140, y = 80, z = -230, f = 30, solid = false , scale = 0.6 }, -- polish3: a sanctuary pine (disc cut; was the original orre_pine)
    { id = "flags_w", piece = "original3.signpost_old", x = -60, y = 40, z = 176, f = 0, solid = false },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 272, r = 10, to = { room = "D2_out", entry = 1, building = "gym6" } },
  },
}
