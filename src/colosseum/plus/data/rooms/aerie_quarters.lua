-- COLOSSEUM+ CPLUS-WRECK-2 (cpwreck2, user 2026-12-26): THE AERIE WRECK - CREW QUARTERS AND RECORDS, east of THE TORN HALL (its
-- east hatch). Where the AERIE's crew slept and kept the paper side of the procedure: the BUNK ROOM (bunks, lockers, the mess
-- table), the RECORDS SHELVES (drives and binders, most melted), and behind a collapsed bulkhead CAPTAIN VANE's CABIN.
-- THE BLOCKED CORRIDOR (hm/HmObstacles STRENGTH crates): the bulkhead stub's gap (x 40..112) is choked by three cargo crates
-- with a fourth behind the middle one - push a SIDE crate north (the middle one is stopped by the crate behind it) and walk
-- the freed lane into the cabin. A room load puts the crates back (never a soft-lock).
-- The cabin holds VANE's duty log (lore: the retrieval team, the board's SECOND SHIP - the montage's AERIE II) and his
-- strongbox. Two of the salvage crew loot the bunks (trainers/cpwreck.lua: JUNO, TOVE). Optional (the main line runs
-- hall -> lab wing -> terminal -> core). Original layout; disc furniture / library pieces BY REFERENCE.
-- 1 = in from the hall (west hatch).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CRATE = "cipher_lab.metal_crate"
return {
  kind = "room",
  id = "plus:aerie_quarters",
  base = "S1_out",
  title = "THE AERIE WRECK - CREW QUARTERS",
  entries = { { -128, 0, 40, 90 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -160, z0 = -260, x1 = 160, z1 = 170,
    wallH = 90,
    south = { h = 9, gaps = {}, porch = 20 },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      { -160, -128, 40, -120, 30 }, { 112, -128, 160, -120, 30 },  -- the collapsed bulkhead stub between the bunks and the cabin
      { 110, 130, 160, 170, 10 },                                   -- a sand drift in the south-east corner
    },
    plates = { { -60, -250, 60, -150, 0.5 } },
    clear = { 0.02, 0.02, 0.03 },
    light = { amb = { 0.46, 0.43, 0.5 }, inf = { { 0.3, 0.85, 0.4, 0.62, 0.58, 0.64 } },
      pts = { { -60, 50, 40, 1.0, 0.74, 0.48 }, { 120, 50, 40, 0.9, 0.7, 0.5 }, { 0, 50, -200, 1.0, 0.6, 0.35 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 54, w = 10, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 } },
        apron = { depth = 120, s = "floor", tint = { 150, 140, 130 } },
        rim = { w = 120, s = "band", face = "wall", tint = { 120, 114, 128 } },
      },
    },
  },
  look = {
    cam = { dist = 290, pitch = 0.9 },
    dust = { rate = 4, x0 = -150, z0 = -250, x1 = 150, z1 = 160, h = 50, c = { 0.9, 0.8, 0.66 }, a = 0.22, wind = 0.3 },
    pools = { { -60, 40, 40, c = { 1.0, 0.85, 0.6 }, a = 0.2 }, { 0, -200, 36, c = { 1.0, 0.7, 0.4 }, a = 0.22 } },
    decals = { { 130, 150, 40, 20, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.45 }, { 20, -90, 50, 18, 30, kind = "blot", c = { 196, 170, 130 }, a = 0.3 } },
    grade = { 1.0, 0.94, 0.96, 0.05, vignette = 0.55 },
  },
  props = {
    { id = "cpw_q_cargo", piece = "aerie.crates", x = -4, y = 0, z = 22, f = 200, scale = 0.6 },   -- spilled stores (build-right density: bare middle)
    -- the bunk room
    { id = "cpw_q_bunk1", piece = "furnish.bed_purple", x = -136, y = 0, z = -96, f = 0 },
    { id = "cpw_q_bunk2", piece = "furnish.bed_purple", x = -136, y = 0, z = -40, f = 0 },
    { id = "cpw_q_bunk3", piece = "furnish.bed_purple", x = -136, y = 0, z = 110, f = 0 },
    { id = "cpw_q_lock1", piece = "furnish.locker", x = -90, y = 0, z = -108, f = 0 },
    { id = "cpw_q_lock2", piece = "furnish.locker", x = -60, y = 0, z = -108, f = 0 },
    { id = "cpw_q_lock3", piece = "furnish.locker", x = -30, y = 0, z = -108, f = 0 },
    { id = "cpw_q_mess", piece = "interiors.table_stools", x = -20, y = 0, z = 60, f = 0 },
    { id = "cpw_q_lamp1", piece = "original3.lantern_post", x = -60, y = 0, z = 130, f = 0 },
    -- the records shelves (east wall)
    { id = "cpw_q_shelf1", piece = "interiors.bookshelf_desk", x = 146, y = 0, z = 70, f = 270 },
    { id = "cpw_q_shelf2", piece = "interiors.bookshelf_desk", x = 146, y = 0, z = 20, f = 270 },
    { id = "cpw_q_shelf3", piece = "interiors.bookshelf_desk", x = 146, y = 0, z = -30, f = 270 },
    { id = "cpw_q_scatter", piece = "aerie.scatter", x = 80, y = 0, z = 0, f = 40, scale = 0.8, solid = false },
    { id = "cpw_q_shards", piece = "aerie.shards", x = 40, y = 0, z = -96, f = 160, scale = 0.6, solid = false },
    -- CAPTAIN VANE's cabin
    { id = "cpw_q_desk", piece = "interiors.desk_b", x = -40, y = 0, z = -236, f = 0 },
    { id = "cpw_q_vbed", piece = "furnish.bed_purple", x = 130, y = 0, z = -230, f = 0 },
    { id = "cpw_q_vshelf", piece = "interiors.bookshelf_desk", x = -146, y = 0, z = -200, f = 90 },
    { id = "cpw_q_lamp2", piece = "original3.lantern_post", x = 30, y = 0, z = -150, f = 0 },
  },
  obstacles = {
    -- the blocked corridor (24 u cells: a side crate pushed north frees its lane; the middle one meets the crate behind it)
    { id = "cpw_q_crate1", kind = "boulder", x = 52, y = 0, z = -124, piece = CRATE, scale = 0.7 },
    { id = "cpw_q_crate2", kind = "boulder", x = 76, y = 0, z = -124, piece = CRATE, scale = 0.7 },
    { id = "cpw_q_crate3", kind = "boulder", x = 100, y = 0, z = -124, piece = CRATE, scale = 0.7 },
    { id = "cpw_q_crate4", kind = "boulder", x = 76, y = 0, z = -148, piece = CRATE, scale = 0.7 },
    { id = "cpw_q_bunklog", kind = "sign", x = -110, y = 0, z = -68, f = 90, look = "cpwreck.bunk_log", piece = "original3.signpost_old" },
    { id = "cpw_q_archive", kind = "sign", x = 124, y = 0, z = -60, f = 270, look = "cpwreck.archive", piece = "original3.signpost_old" },
    { id = "cpw_q_vanelog", kind = "sign", x = -40, y = 0, z = -214, f = 0, look = "cpwreck.vane_log", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "cpw_juno", char = 23, x = -40, y = 0, z = -30, f = 90, trainer = "cpwreck.juno", sight = 70, name = "cpwreck.juno_name" },
    { id = "cpw_tove", char = 43, x = 100, y = 0, z = 110, f = 270, trainer = "cpwreck.tove", sight = 70, name = "cpwreck.tove_name" },
  },
  triggers = {
    { id = "cpw_q_in", x = -120, y = 0, z = 40, w = 20, d = 50, h = 200, script = "cpwreck.quarters_in", when = { flag = "cpwreck.quarters_scene", is = false } },
  },
  finds = {
    { id = "cpw_q_box1", x = 132, z = 116, item = 21, n = 2, f = 270 },                -- HYPER POTION x2 (the crew's medkit; build-right: z 140 was in the wall)
    { id = "cpw_q_hid1", x = -136, z = -68, item = 26, n = 1, hidden = true },        -- under a bunk: a REVIVE
    { id = "cpw_q_box2", x = 100, z = -236, item = 68, n = 1, f = 0 },                -- VANE's strongbox: a RARE CANDY
  },
  doors = {
    { id = "to_aerie_hall", x = -154, y = 0, z = 40, r = 10, to = { room = "plus:aerie_hall", entry = 4 },
      look = { room = "M4_out", set = 2, x = -160.8, y = 0, z = 40, f = 90 }, stepIn = true },
  },
}
