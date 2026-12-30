-- COLOSSEUM+ CPLUS-AERIE2-2 (cpaerie2b): RIMEWATCH STATION - THE CONTAINMENT WING. Two rows of lit test tanks (the procedure's
-- trial cells, frost on the glass), the server stacks mid-wipe along the north wall, the specimen dais, and DIRECTOR KAEL at
-- the wipe console - the station's boss (quests/cpaerie2l.lua talk_kael: a MASTER BALL; the quest's end). Original layout;
-- library pieces BY REFERENCE; aerie2b.* = original models.
-- 1 = in from the tracking lab (south).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local P, T = {}, {}
-- the tank rows (west / east of the centre aisle)
-- (br1: zoom walk 0.63 / near 24 at the aisle - the rows at x +-130 stood out of the zoom camera's frame; now +-84)
local TK = { { -84, -120 }, { -84, -40 }, { -84, 40 }, { 84, -120 }, { 84, -40 }, { 84, 40 } }
for k, t in ipairs(TK) do
  P[#P + 1] = { id = "l2_tank" .. k, piece = "aerie2b.tank", x = t[1], y = 0, z = t[2], f = 0, scale = 1.0 }
end
local more = {
  -- the north wall's server stacks and the wipe console where KAEL stands
  { id = "l2_srv1", piece = "aerie2b.server", x = -130, y = 0, z = -206, f = 0 },
  { id = "l2_srv2", piece = "aerie2b.server", x = -80, y = 0, z = -206, f = 0 },
  { id = "l2_srv3", piece = "aerie2b.server", x = 80, y = 0, z = -206, f = 0 },
  { id = "l2_srv4", piece = "aerie2b.server", x = 130, y = 0, z = -206, f = 0 },
  { id = "l2_wipe", piece = "aerie2.terminal", x = 30, y = 0, z = -190, f = 0, scale = 1.2 },
  { id = "l2_board", piece = "aerie2b.board", x = 0, y = 0, z = -224, f = 0, scale = 0.9 },
  -- the specimen dais (an empty cradle the trackers' last catch came out of) and the cooling plant
  { id = "l2_cradle", piece = "aerie2.cradle", x = 0, y = 0, z = -60, f = 0, scale = 1.1 },
  { id = "l2_pipes1", piece = "cipher_lab.machine_pipes", x = -186, y = 0, z = 100, f = 90 },
  { id = "l2_pipes2", piece = "cipher_lab.machine_pipes", x = 186, y = 0, z = 100, f = 270 },
  { id = "l2_gen", piece = "cipher_lab.generator", x = -186, y = 0, z = -160, f = 90 },
  { id = "l2_pp1", piece = "cipher_lab.pipe_post_a", x = -40, y = 0, z = -130, f = 0 },
  { id = "l2_pp2", piece = "cipher_lab.pipe_post_b", x = 40, y = 0, z = -130, f = 0 },
  -- cpaerie2c (USER 2026-12-26 "looks too cluttered"): br1-br3's crate / barrel / cylinder / case fill down the aisle and in
  -- the bays is gone; the bays keep their lit tanks (densityClass "scifi")
  { id = "l2_bay1", piece = "aerie2b.tank", x = -150, y = 0, z = -40, f = 0, scale = 0.85 },
  { id = "l2_bay2", piece = "aerie2b.tank", x = 150, y = 0, z = -40, f = 0, scale = 0.85 },
  { id = "l2_gauge", piece = "crawler.gauge_panel", x = -186, y = 0, z = -40, f = 90 },
  { id = "l2_gauge2", piece = "crawler.gauge_panel", x = 186, y = 0, z = -40, f = 270 },
  { id = "l2_lamp1", piece = "original3.lantern_post", x = -40, y = 0, z = 130, f = 0 },
  { id = "l2_lamp2", piece = "original3.lantern_post", x = 40, y = 0, z = 130, f = 0 },
}
for _, p in ipairs(more) do P[#P + 1] = p end
T[#T + 1] = { id = "l2_wing_in", x = 0, y = 0, z = 130, w = 60, d = 30, h = 200, script = "cpaerie2l.wing_in", when = { flag = "cpaerie2l.wing_scene", is = false } }
T[#T + 1] = { id = "l2_tank_at", x = -64, y = 0, z = -40, w = 8, d = 16, h = 200, script = "cpaerie2l.tank_look", uxHint = { icon = "look" } }
T[#T + 1] = { id = "l2_srv_at", x = 105, y = 0, z = -190, w = 30, d = 8, h = 200, script = "cpaerie2l.server_look", uxHint = { icon = "look" } }
return {
  kind = "room",
  id = "plus:aerie2_lab_wing",
  densityClass = "scifi",   -- cpaerie2c: a clean lab (USER: "looks too cluttered"); buildright/rules.lua scifi
  base = "M3_out",
  title = "RIMEWATCH STATION - CONTAINMENT WING",
  entries = { { 0, 0, 145, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -210, z0 = -240, x1 = 210, z1 = 170,
    wallH = 92,
    south = { h = 9, gaps = { { -22, 22 } }, porch = 26 },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      { -210, -240, -160, -190, 50 }, { 160, -240, 210, -190, 50 },   -- the north corners step in round the server bay
    },
    plates = { { -160, -240, 160, -180, 0.5 }, { -40, -100, 40, -20, 0.4 }, { -106, -150, -62, 70, 0.3 }, { 62, -150, 106, 70, 0.3 } },
    clear = { 0.02, 0.02, 0.04 },
    light = { amb = { 0.4, 0.44, 0.56 }, inf = { { 0.3, 0.9, 0.3, 0.5, 0.56, 0.72 } },
      pts = { { -84, 40, -40, 0.4, 0.95, 1.1 }, { 84, 40, -40, 0.4, 0.95, 1.1 }, { 30, 50, -190, 1.0, 0.5, 0.4 }, { 0, 50, 100, 0.6, 0.7, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 52, w = 10, d = 6, s = "trim", base = { h = 6, d = 2, s = "band" }, cap = { h = 6, d = 3, s = "plate" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 } },
        apron = { depth = 110, s = "floor", tint = { 132, 134, 150 } },
        rim = { w = 110, s = "band", face = "wall", tint = { 108, 110, 130 } },
      },
    },
  },
  look = {
    cam = { dist = 310, pitch = 0.86 },
    pools = { { -84, -40, 110, c = { 0.45, 0.95, 1.0 }, a = 0.2 }, { 84, -40, 110, c = { 0.45, 0.95, 1.0 }, a = 0.2 }, { 30, -190, 50, c = { 1.0, 0.45, 0.35 }, a = 0.18 } },
    glows = { { -84, 28, -120, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.0 }, { -84, 28, -40, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.3 },
      { -84, 28, 40, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.6 }, { 84, 28, -120, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.1 },
      { 84, 28, -40, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.4 }, { 84, 28, 40, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.7 },
      { 30, 26, -196, 8, c = { 1.0, 0.4, 0.3 }, a = 0.35, pulse = 2.4, when = { flag = "cpaerie2l.beat_kael", is = false } },
      { 30, 26, -196, 8, c = { 0.4, 1.0, 0.6 }, a = 0.3, pulse = 0.8, when = { flag = "cpaerie2l.beat_kael" } } },
    frost = { { -84, -40, 60, 0.35 }, { 84, -40, 60, 0.35 }, { 0, -60, 30, 0.3 } },   -- the tanks' cold on the floor
    mist = { { -84, -40, 50 }, { 84, -40, 50 } },
    decals = { { 0, -60, 70, 18, 0, kind = "blot", c = { 66, 72, 90 }, a = 0.3 } },
    grade = { 0.9, 0.95, 1.08, 0.06, vignette = 0.58 },
  },
  props = P,
  npcs = {
    { id = "l2_kael", char = 20, x = 0, y = 0, z = -176, f = 0, talk = "cpaerie2l.talk_kael", name = "cpaerie2l.kael_name" },
  },
  triggers = T,
  finds = {
    { id = "l2_wing_box1", x = -170, z = 150, item = 25, n = 1, f = 90 },        -- MAX REVIVE
    { id = "l2_wing_hid1", x = 180, z = -100, item = 69, n = 1, hidden = true }, -- behind the cooling plant: a PP UP
  },
  doors = {
    { id = "to_aerie2_lab_main", x = 0, y = 0, z = 194, r = 10, to = { room = "plus:aerie2_lab_main", entry = 2 } },
  },
}
