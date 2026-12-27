-- COLOSSEUM+ CPLUS-AERIE2-2 (cpaerie2b): RIMEWATCH STATION - THE TRACKING LAB, the station's heart. THE TRACKING BOARD on the
-- raised north gallery (the region map, sixteen marks), the capture holo table in the middle, SIXTEEN TRACKING CONSOLES down
-- the two side walls (eight a side) - one per legendary the AERIE II carried: the tip (where it is, the key quest), what still
-- stands in the way, the live status from the legendary quest's own flags (quests/cpaerie2l.lua track_1..16; the same order
-- as the ship's record terminals). Researchers ILEANA and BROM (sight trainers) hold the CONTAINMENT WING's codes (its door,
-- north-west, opens once both are beaten). Original layout; library pieces BY REFERENCE; aerie2b.* / aerie2.* = original models.
-- 1 = in from the security hall (south), 2 = back from the containment wing (north-west door).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 44 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local WING = { all = { { flag = "cpaerie2l.beat_ileana" }, { flag = "cpaerie2l.beat_brom" } } }
local P, T = {}, {}
-- the sixteen tracking consoles: west wall (1-8, facing east), east wall (9-16, facing west)
for k = 1, 16 do
  local west = k <= 8
  local j = west and k or k - 8
  local x, z, f = west and -196 or 196, -150 + (j - 1) * 40, west and 90 or 270
  P[#P + 1] = { id = "l2_track" .. k, piece = "aerie2.terminal", x = x, y = 0, z = z, f = f, scale = 1.1 }
  T[#T + 1] = { id = "l2_track_at" .. k, x = x + (west and 16 or -16), y = 0, z = z, w = 12, d = 14, h = 200,
    script = "cpaerie2l.track_" .. k, uxHint = { icon = "look", spent = { flag = "cpaerie2l.track_" .. k } } }
end
local more = {
  -- the north gallery: THE TRACKING BOARD, its server wings
  { id = "l2_board", piece = "aerie2b.board", x = 20, y = 0, z = -232, f = 0, scale = 1.35 },
  { id = "l2_srv1", piece = "aerie2b.server", x = 110, y = 0, z = -236, f = 0 },
  { id = "l2_srv2", piece = "aerie2b.server", x = 160, y = 0, z = -236, f = 0 },
  { id = "l2_duct", piece = "cipher_lab.duct_block", x = -100, y = 0, z = -244, f = 0 },
  -- the capture holo table and the analysts' benches round it
  { id = "l2_holo", piece = "aerie2.holo", x = 0, y = 0, z = -60, f = 0, scale = 1.3 },
  { id = "l2_desk1", piece = "interiors.desk", x = -110, y = 0, z = -110, f = 0 },
  { id = "l2_chair1", piece = "interiors.office_chair", x = -110, y = 0, z = -86, f = 180 },
  { id = "l2_desk2", piece = "interiors.desk_b", x = 110, y = 0, z = -110, f = 0 },
  { id = "l2_desk3", piece = "interiors.desk", x = -100, y = 0, z = 40, f = 0 },
  { id = "l2_desk4", piece = "interiors.desk_b", x = 110, y = 0, z = 30, f = 180 },
  { id = "l2_chair4", piece = "interiors.office_chair", x = 110, y = 0, z = 54, f = 0 },
  -- specimen tanks (south-west), the sample cooler bank (south-east), crates of tracker parts
  { id = "l2_tank1", piece = "aerie2b.tank", x = -140, y = 0, z = 130, f = 0, scale = 0.85 },
  { id = "l2_tank2", piece = "aerie2b.tank", x = -100, y = 0, z = 150, f = 0, scale = 0.85 },
  { id = "l2_cool", piece = "interiors.kitchen_counter", x = 130, y = 0, z = 150, f = 180 },
  { id = "l2_racks", piece = "crawler.racks", x = -50, y = 0, z = 10, f = 0, scale = 0.7 },
  { id = "l2_pp1", piece = "cipher_lab.pipe_post_a", x = -70, y = 0, z = -170, f = 0 },
  { id = "l2_pp2", piece = "cipher_lab.pipe_post_b", x = 70, y = 0, z = -170, f = 0 },
  { id = "l2_node", piece = "glasslab.node_lit", x = 150, y = 0, z = 100, f = 270, scale = 0.7 },
  { id = "l2_lamp1", piece = "original3.lantern_post", x = -60, y = 0, z = 150, f = 0 },
  { id = "l2_lamp2", piece = "original3.lantern_post", x = 60, y = 0, z = 150, f = 0 },
  { id = "l2_gauge", piece = "crawler.gauge_panel", x = -40, y = 0, z = -246, f = 0 },
  -- (br1-br5's tracker parts along the centre aisle: the live machines stay, the crate / barrel / cylinder / case fill is
  -- gone - cpaerie2c, USER 2026-12-26 "looks too cluttered"; densityClass "scifi")
  { id = "l2_aisle6", piece = "aerie2b.server", x = 66, y = 0, z = -110, f = 270, scale = 0.8 },
  { id = "l2_aisle9", piece = "aerie2b.tank", x = 60, y = 0, z = 90, f = 0, scale = 0.8 },
  { id = "l2_aisle10", piece = "aerie2.terminal", x = -36, y = 0, z = 36, f = 90, scale = 0.9 },
  { id = "l2_aisle16", piece = "aerie2b.tank", x = -70, y = 0, z = 54, f = 0, scale = 0.8 },
}
for _, p in ipairs(more) do P[#P + 1] = p end
T[#T + 1] = { id = "l2_main_in", x = 0, y = 0, z = 150, w = 60, d = 30, h = 200, script = "cpaerie2l.main_in", when = { flag = "cpaerie2l.main_scene", is = false } }
T[#T + 1] = { id = "l2_board_at", x = 20, y = 0, z = -210, w = 34, d = 10, h = 200, script = "cpaerie2l.board_look", uxHint = { icon = "look" } }
T[#T + 1] = { id = "l2_holo_at", x = 0, y = 0, z = -16, w = 30, d = 12, h = 200, script = "cpaerie2l.holo_look", uxHint = { icon = "look" } }
T[#T + 1] = { id = "l2_wing_lock", x = -150, y = 0, z = -238, w = 20, d = 12, h = 200, script = "cpaerie2l.wing_locked",
  when = { any = { { flag = "cpaerie2l.beat_ileana", is = false }, { flag = "cpaerie2l.beat_brom", is = false } } } }
return {
  kind = "room",
  id = "plus:aerie2_lab_main",
  densityClass = "scifi",   -- cpaerie2c: a clean lab (USER: "looks too cluttered"); buildright/rules.lua scifi
  base = "M3_out",
  title = "RIMEWATCH STATION - TRACKING LAB",
  entries = { { 0, 0, 165, 180 }, { -150, 0, -214, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -220, z0 = -260, x1 = 220, z1 = 190,
    wallH = 96,
    south = { h = 9, gaps = { { -22, 22 } }, porch = 28 },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      { 185, -260, 220, -205, 60 },   -- the north-east bulkhead (the wing door keeps the north-west corner open)
    },
    plates = { { -185, -260, 185, -200, 0.6 }, { -50, -100, 50, -20, 0.4 } },   -- the raised board gallery, the holo dais
    clear = { 0.02, 0.02, 0.04 },
    light = { amb = { 0.48, 0.5, 0.62 }, inf = { { 0.3, 0.9, 0.3, 0.56, 0.6, 0.74 } },
      pts = { { 20, 60, -220, 0.5, 0.9, 1.1 }, { 0, 60, -60, 0.6, 0.85, 1.1 }, { -150, 40, 130, 0.5, 0.95, 1.0 }, { 150, 40, 120, 1.0, 0.85, 0.6 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 54, w = 10, d = 6, s = "trim", base = { h = 6, d = 2, s = "band" }, cap = { h = 6, d = 3, s = "plate" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.45 } },
        apron = { depth = 120, s = "floor", tint = { 138, 140, 156 } },
        rim = { w = 120, s = "band", face = "wall", tint = { 112, 114, 134 } },
      },
    },
  },
  look = {
    cam = { dist = 330, pitch = 0.86 },
    pools = { { 20, -220, 90, c = { 0.5, 0.9, 1.0 }, a = 0.2 }, { 0, -60, 70, c = { 0.5, 0.9, 1.0 }, a = 0.2 },
      { -196, -10, 160, c = { 0.5, 0.85, 1.0 }, a = 0.1 }, { 196, -10, 160, c = { 0.5, 0.85, 1.0 }, a = 0.1 }, { -120, 140, 50, c = { 0.5, 1.0, 1.0 }, a = 0.18 } },
    glows = { { 20, 40, -232, 26, c = { 0.5, 0.9, 1.0 }, a = 0.3, pulse = 0.6 }, { 0, 36, -60, 18, c = { 0.75, 0.45, 1.0 }, a = 0.3, pulse = 1.3 },
      { -140, 30, 130, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.1 }, { -100, 30, 150, 10, c = { 0.5, 0.95, 1.0 }, a = 0.3, pulse = 1.4 },
      { -150, 34, -254, 10, c = { 1.0, 0.4, 0.3 }, a = 0.3, pulse = 1.8, when = { any = { { flag = "cpaerie2l.beat_ileana", is = false }, { flag = "cpaerie2l.beat_brom", is = false } } } },
      { -150, 34, -254, 10, c = { 0.4, 1.0, 0.6 }, a = 0.3, pulse = 0.8, when = WING } },
    decals = { { 0, -60, 90, 0, 0, kind = "blot", c = { 70, 80, 100 }, a = 0.3 } },
    grade = { 0.95, 0.96, 1.06, 0.05, vignette = 0.5 },
  },
  props = P,
  npcs = {
    -- (each sight line crosses the centre aisle x 0 - ILEANA south of the holo dais, BROM in front of the board gallery)
    { id = "l2_ileana", char = 20, x = -96, y = 0, z = 0, f = 90, trainer = "cpaerie2l.ileana", sight = 115, name = "cpaerie2l.ileana_name" },
    { id = "l2_brom", char = 20, x = 104, y = 0, z = -150, f = 270, trainer = "cpaerie2l.brom", sight = 120, name = "cpaerie2l.brom_name" },
  },
  triggers = T,
  finds = {
    { id = "l2_main_box1", x = 150, z = 170, item = 19, n = 1, f = 270 },        -- FULL RESTORE (the analysts' kit)
    { id = "l2_main_hid1", x = -170, z = 170, item = 68, n = 1, hidden = true }, -- by the specimen tanks: a RARE CANDY
  },
  doors = {
    { id = "to_aerie2_lab_hall", x = 0, y = 0, z = 216, r = 10, to = { room = "plus:aerie2_lab_hall", entry = 2 } },
    { id = "to_aerie2_lab_wing", x = -150, y = 0, z = -254, r = 10, to = { room = "plus:aerie2_lab_wing", entry = 1 }, when = WING,
      look = { room = "M4_out", set = 2, x = -150, y = 0, z = -260.8, f = 0 }, stepIn = true },
  },
}
