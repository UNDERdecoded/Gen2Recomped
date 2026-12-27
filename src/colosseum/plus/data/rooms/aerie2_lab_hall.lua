-- COLOSSEUM+ CPLUS-AERIE2-2 (cpaerie2b, user 2026-12-26: "a lab that's next to it ... enterable with polished rooms inside and
-- enemies to fight"): RIMEWATCH STATION - THE SECURITY HALL. In from the station's portal on the Frostline Road (quests/
-- cpaerie2l.lua roadMark, under the moored AERIE II). The checkpoint (desk, monitor wall, scanner arch), the staff lockers, the
-- server cabinets, the decontamination lane with its frost, two lit containment tanks flanking the lab door. The garrison:
-- STATION GUARD TOVE (west lane) and MARL (east), sight trainers (trainers/cpaerie2l.lua). Original layout; disc textures and
-- library pieces BY REFERENCE; aerie2b.* = this round's original Blender models (make_library_models_cpaerie2b.py).
-- 1 = in from the ice road (south), 2 = back from the tracking lab (north door).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local P = {
  -- the checkpoint (centre): the desk, its chair, the scanner arch either side of the lane
  { id = "l2_desk", piece = "interiors.desk_b", x = -30, y = 0, z = 20, f = 90 },
  { id = "l2_chair", piece = "interiors.office_chair", x = -52, y = 0, z = 20, f = 90 },
  { id = "l2_gate1", piece = "cipher_lab.pipe_post_a", x = 18, y = 0, z = 40, f = 0 },
  { id = "l2_gate2", piece = "cipher_lab.pipe_post_b", x = 58, y = 0, z = 40, f = 0 },
  { id = "l2_mon", piece = "aerie2.terminal", x = -30, y = 0, z = -6, f = 0, scale = 1.0 },
  -- the lab door's guard: two lit containment tanks, a board of camera feeds over the north gallery
  { id = "l2_tank1", piece = "aerie2b.tank", x = -54, y = 0, z = -180, f = 0, scale = 0.9 },
  { id = "l2_tank2", piece = "aerie2b.tank", x = 54, y = 0, z = -180, f = 0, scale = 0.9 },
  { id = "l2_feed", piece = "aerie2b.board", x = -120, y = 0, z = -196, f = 0, scale = 0.8 },
  -- the staff lockers (west), the server cabinets (east)
  { id = "l2_lock1", piece = "interiors.locker", x = -182, y = 0, z = -80, f = 90 },
  { id = "l2_lock2", piece = "interiors.locker", x = -182, y = 0, z = -50, f = 90 },
  { id = "l2_lock3", piece = "interiors.locker", x = -182, y = 0, z = -20, f = 90 },
  { id = "l2_bench", piece = "interiors.table_stools", x = -130, y = 0, z = -40, f = 90 },
  { id = "l2_srv1", piece = "aerie2b.server", x = 176, y = 0, z = -120, f = 270 },
  { id = "l2_srv2", piece = "aerie2b.server", x = 176, y = 0, z = -60, f = 270 },
  { id = "l2_srv3", piece = "aerie2b.server", x = 150, y = 0, z = -190, f = 0 },
  -- the decontamination lane (south-west) and the parka racks; the gear the garrison hauled in
  { id = "l2_rack", piece = "crawler.racks", x = -170, y = 0, z = 100, f = 90, scale = 0.8 },
  { id = "l2_gen", piece = "cipher_lab.generator", x = 120, y = 0, z = 10, f = 270 },
  { id = "l2_pipes", piece = "cipher_lab.machine_pipes", x = 60, y = 0, z = -196, f = 0 },
  { id = "l2_gauge", piece = "crawler.gauge_panel", x = -186, y = 0, z = 40, f = 90 },
  { id = "l2_node", piece = "glasslab.node_lit", x = -100, y = 0, z = 80, f = 0, scale = 0.7 },
  { id = "l2_lamp1", piece = "original3.lantern_post", x = -40, y = 0, z = 130, f = 0 },
  { id = "l2_lamp2", piece = "original3.lantern_post", x = 40, y = 0, z = 130, f = 0 },
  { id = "l2_lane3", piece = "aerie2.terminal", x = 30, y = 0, z = 14, f = 270, scale = 0.9 },
  -- (br2: near 18 at the hall's middle) the checkpoint's scanner island mid-hall - the lane splits round it
  { id = "l2_scan", piece = "aerie2b.server", x = 0, y = 0, z = -10, f = 90, scale = 0.7 },
  -- cpaerie2c (USER 2026-12-26: "looks too cluttered"; coordinator: tidy the station too): the crates / barrels / cylinders /
  -- cases br1-br3 strewed down the lane for the density audit are gone - a clean security hall (densityClass "scifi")
}
return {
  kind = "room",
  id = "plus:aerie2_lab_hall",
  densityClass = "scifi",   -- cpaerie2c: a clean lab (USER: "looks too cluttered"); buildright/rules.lua scifi
  base = "M3_out",
  title = "RIMEWATCH STATION - SECURITY HALL",
  entries = { { 0, 0, 140, 180 }, { 0, 0, -184, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -200, z0 = -220, x1 = 200, z1 = 170,
    wallH = 90,
    south = { h = 9, gaps = { { -24, 24 } }, porch = 26 },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      { -200, -220, -150, -170, 54 }, { 150, -220, 200, -170, 54 },   -- the north corners step in (the door bay)
    },
    plates = { { -60, -220, 60, -160, 0.5 }, { -10, -20, 90, 60, 0.4 } },   -- the lab door's bay, the checkpoint lane
    clear = { 0.02, 0.02, 0.04 },
    light = { amb = { 0.46, 0.48, 0.58 }, inf = { { 0.3, 0.9, 0.3, 0.55, 0.6, 0.72 } },
      pts = { { 0, 50, -180, 0.5, 0.9, 1.1 }, { -30, 40, 20, 1.0, 0.85, 0.6 }, { 170, 40, -90, 0.5, 1.0, 0.8 }, { -170, 40, 100, 0.7, 0.8, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 50, w = 10, d = 6, s = "trim", base = { h = 6, d = 2, s = "band" }, cap = { h = 6, d = 3, s = "plate" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.45 } },
        apron = { depth = 110, s = "floor", tint = { 140, 142, 156 } },
        rim = { w = 110, s = "band", face = "wall", tint = { 112, 116, 134 } },
      },
    },
  },
  look = {
    cam = { dist = 300, pitch = 0.86 },
    pools = { { -54, -180, 40, c = { 0.5, 0.95, 1.0 }, a = 0.22 }, { 54, -180, 40, c = { 0.5, 0.95, 1.0 }, a = 0.22 },
      { -30, 10, 60, c = { 1.0, 0.85, 0.55 }, a = 0.16 }, { 176, -90, 60, c = { 0.5, 1.0, 0.7 }, a = 0.14 } },
    glows = { { -54, 30, -180, 12, c = { 0.5, 0.95, 1.0 }, a = 0.35, pulse = 1.2 }, { 54, 30, -180, 12, c = { 0.5, 0.95, 1.0 }, a = 0.35, pulse = 1.5 },
      { -30, 20, -8, 8, c = { 0.5, 0.9, 1.0 }, a = 0.3, pulse = 2.2 }, { 0, 34, -214, 10, c = { 1.0, 0.4, 0.3 }, a = 0.3, pulse = 1.8 } },
    frost = { { 0, 150, 40, 0.45 }, { -120, 140, 30, 0.3 }, { 120, 150, 30, 0.3 } },   -- the cold in from the portal
    mist = { { 0, 160, 40 } },
    decals = { { 30, 20, 60, 14, 0, kind = "blot", c = { 70, 74, 90 }, a = 0.3 } },
    grade = { 0.94, 0.95, 1.06, 0.05, vignette = 0.5 },
  },
  props = P,
  obstacles = {
    { id = "l2_hall_sign", kind = "sign", x = 90, y = 0, z = 150, f = 180, look = "cpaerie2l.sign_station", piece = "original3.signpost_old" },
  },
  npcs = {
    -- (each sight line crosses the centre lane x 0: PlusField's cone is +-22 deg)
    { id = "l2_tove", char = 30, x = -66, y = 0, z = -70, f = 90, trainer = "cpaerie2l.tove", sight = 95, name = "cpaerie2l.tove_name" },
    { id = "l2_marl", char = 29, x = 76, y = 0, z = -140, f = 270, trainer = "cpaerie2l.marl", sight = 100, name = "cpaerie2l.marl_name" },
  },
  triggers = {
    { id = "l2_hall_in", x = 0, y = 0, z = 134, w = 60, d = 30, h = 200, script = "cpaerie2l.hall_in", when = { flag = "cpaerie2l.hall_scene", is = false } },
    { id = "l2_desk_at", x = -30, y = 0, z = -22, w = 12, d = 10, h = 200, script = "cpaerie2l.desk_look", uxHint = { icon = "look" } },
    { id = "l2_lock_at", x = -166, y = 0, z = -50, w = 10, d = 40, h = 200, script = "cpaerie2l.locker_look", uxHint = { icon = "look" } },
  },
  finds = {
    { id = "l2_hall_box1", x = 180, z = 150, item = 37, n = 2, f = 270 },          -- MAX ELIXIR x2 (the garrison's stores)
    { id = "l2_hall_hid1", x = -186, z = -140, item = 69, n = 1, hidden = true },  -- behind the lockers: a PP UP
  },
  doors = {
    { id = "to_ice_road", x = 0, y = 0, z = 194, r = 12, to = { room = "plus:ice_road", entry = 11 } },   -- out the portal (LegendRoad newEntry.backDoor sets the entry)
    { id = "to_aerie2_lab_main", x = 0, y = 0, z = -214, r = 10, to = { room = "plus:aerie2_lab_main", entry = 1 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -220.8, f = 0 }, stepIn = true },
  },
}
