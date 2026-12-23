-- COLOSSEUM+ LEGENDS round 21 room "plus:bw_records": THE BROOD WORKS, room 3 of 5 - THE RECORDS OFFICE (MQH, chapter I5;
-- COLOSSEUM_PLUS.md 9 #28). An L (legends/LegendShape plan): the clerks' south room in from the hall's west door, the archive
-- arm running north. The Cipher lab's panels BY REFERENCE; office furniture (desks, chairs, lockers, shelves), a live terminal.
--   * the BROOD LEDGER on THESSALY's desk (A); the PC with the HEAT-INTERLOCK log (A: the vent order - north, west, east);
--   * a crew bunk with a first-aid locker (A: rest).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
return {
  kind = "room",
  id = "plus:bw_records",
  base = "M2_houseA_1F",
  title = "RECORDS OFFICE",
  -- 1 = in from the incubator hall (east door)
  entries = { { 92, 0, 72, 270 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -120, z0 = -120, x1 = 120, z1 = 120,
    wallH = 80,
    south = { h = 9 }, -- (build-right sweep: the 80 u south perimeter hid Wes on 45% of the floor)
    exitMark = true,
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } },
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    clear = { 0.04, 0.05, 0.07 },
    light = { amb = { 0.52, 0.54, 0.6 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.64, 0.7 } },
      pts = { { -72, 50, -80, 0.85, 0.9, 1.0 }, { 40, 50, 72, 0.85, 0.9, 1.0 } } },
    polish = {
      doorways = { { x = 120, z = 72, f = 270, kind = "door", w = 21, h = 25, depth = 3, s = "trim", s2 = "plate" } },
      faces = false,
      hall = {
        -- (no pilasters: their caps lay coplanar on the cornice - tests/colosseum_zfight1)
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 }, inlays = { { -100, -110, -44, -80, s = "plate", tint = { 190, 196, 206 }, frame = { w = 2.5, h = 0.8, s = "band" } },
          -- legends22: the clerks' carpets under the desk rows, a conduit strip along the archive arm
          { -74, 28, 66, 64, s = "plate", tint = { 120, 132, 150 }, frame = { w = 2, h = 0.6, s = "band" } }, { -40, 66, 70, 92, s = "plate", tint = { 120, 132, 150 }, frame = { w = 2, h = 0.6, s = "band" } } },
          grates = { { -58, -116, -54, 20, s = "band", tint = { 150, 156, 166 } } } },
        rim = { w = 90, s = "band", face = "wall", tint = { 170, 176, 186 } },
        apron = { depth = 120, s = "floor", tint = { 150, 156, 166 } },
      },
    },
  },
  look = {
    dust = { rate = 5, x0 = -120, z0 = -120, x1 = 120, z1 = 120, h = 26, c = { 0.9, 0.92, 1.0 }, a = 0.3, wind = 1 },
    glows = { { -100, 20, -60, 8, c = { 0.5, 0.9, 1.0 }, a = 0.4, pulse = 4 } },   -- the PC's screen
  },
  discSets = {
    { id = "bw_rec_term", room = "D1_garage_1F", set = 3, x = -108, y = 0, z = -60, f = 90, mode = "loop", clip = 1 },
  },
  obstacles = {
    -- THESSALY's desk with the BROOD LEDGER open on it (A: its lines - an A-object, played: a trigger here never took A)
    { id = "bw_desk", kind = "sign", x = -72, y = 0, z = -100, f = 0, look = "mqh.ledger_look", piece = "interiors.desk_b" },
  },
  triggers = {
    { id = "mqh_pclog", x = -92, y = 0, z = -60, w = 12, d = 14, script = "mqh.pclog", uxHint = { icon = "clue", spent = { flag = "mqh.records" } } },
    { id = "mqh_aid", x = 20, y = 0, z = 96, w = 14, d = 10, script = "mqh.aid", uxHint = "heal", walkIn = true },
  },
  props = {
    -- the archive arm: THESSALY's desk, shelves, lockers
    { id = "bw_chair", piece = "interiors.office_chair", x = -72, y = 0, z = -88, f = 180, solid = false },
    { id = "bw_shelf_1", piece = "interiors.bookshelf_desk", x = -112, y = 0, z = -110, f = 90 },
    { id = "bw_shelf_2", piece = "interiors.bookshelf_desk", x = -112, y = 0, z = 20, f = 90 },
    { id = "bw_shelf_3", piece = "interiors.bookshelf_desk", x = -36, y = 0, z = -20, f = 270 },
    { id = "bw_locker_1", piece = "interiors.locker", x = -112, y = 0, z = -10, f = 90 },
    { id = "bw_locker_2", piece = "interiors.locker", x = -36, y = 0, z = 0, f = 270 },
    { id = "bw_boxes", piece = "interiors.crate_stack_small", x = -40, y = 0, z = -100, f = 20, scale = 0.8 },
    -- the clerks' room: desks, the crew bunk, the water heater
    -- density (22): a filing island down the archive arm, more desks and cabinets in the clerks' room
    { id = "bw_file_1", piece = "interiors.bookshelf_desk", x = -72, y = 0, z = -40, f = 0, scale = 0.9 },
    { id = "bw_file_2", piece = "interiors.locker", x = -72, y = 0, z = 0, f = 0 },
    { id = "bw_file_3", piece = "interiors.crate_stack_small", x = -72, y = 0, z = 30, f = 30, scale = 0.7 },
    { id = "bw_desk_4", piece = "interiors.desk", x = -60, y = 0, z = 80, f = 0 },
    { id = "bw_chair_4", piece = "interiors.office_chair", x = -60, y = 0, z = 94, f = 180, solid = false },
    { id = "bw_desk_5", piece = "interiors.desk", x = 100, y = 0, z = 40, f = 270 },
    { id = "bw_cab_1", piece = "interiors.dresser", x = 60, y = 0, z = 110, f = 180, scale = 0.8 },
    { id = "bw_bin", piece = "furnish.trash_bin", x = 26, y = 0, z = 40, f = 0, solid = false },
    { id = "bw_desk_2", piece = "interiors.desk", x = 0, y = 0, z = 40, f = 0 },
    { id = "bw_chair_2", piece = "interiors.office_chair", x = 0, y = 0, z = 54, f = 180, solid = false },
    { id = "bw_desk_3", piece = "interiors.desk", x = 50, y = 0, z = 40, f = 0 },
    { id = "bw_bunk", piece = "interiors.bed_teal", x = 0, y = 0, z = 108, f = 90 },
    { id = "bw_aid_box", piece = "interiors.side_table", x = 26, y = 0, z = 110, f = 0 },
    { id = "bw_heater", piece = "interiors.water_heater", x = -100, y = 0, z = 106, f = 0 },
    { id = "bw_fan", piece = "interiors.wall_fan", x = 60, y = 50, z = 118, f = 180, solid = false },
    -- legends22 (coordinator: "shelves / file cabinets / desks in rows"): a second desk row in the clerks' room, filing
    -- cabinets down the archive arm's east wall and along the south wall, a records cage of lockers, carpets and a conduit
    { id = "bw_cab_a1", piece = "interiors.dresser", x = -32, y = 0, z = -104, f = 270, scale = 0.8 },
    { id = "bw_cab_a2", piece = "interiors.dresser", x = -32, y = 0, z = -80, f = 270, scale = 0.8 },
    { id = "bw_cab_a3", piece = "interiors.dresser", x = -32, y = 0, z = -56, f = 270, scale = 0.8 },
    { id = "bw_lock_a1", piece = "interiors.locker", x = -112, y = 0, z = -70, f = 90 },
    { id = "bw_lock_a2", piece = "interiors.locker", x = -112, y = 0, z = -48, f = 90 },
    { id = "bw_desk_6", piece = "interiors.desk", x = -50, y = 0, z = 40, f = 0 },
    { id = "bw_chair_6", piece = "interiors.office_chair", x = -50, y = 0, z = 54, f = 180, solid = false },
    { id = "bw_desk_7", piece = "interiors.desk", x = 50, y = 0, z = 76, f = 0 },
    { id = "bw_chair_7", piece = "interiors.office_chair", x = 50, y = 0, z = 90, f = 180, solid = false },
    { id = "bw_cab_s1", piece = "interiors.dresser", x = -96, y = 0, z = 114, f = 180, scale = 0.8 },
    { id = "bw_cab_s2", piece = "interiors.dresser", x = -74, y = 0, z = 114, f = 180, scale = 0.8 },
    { id = "bw_rec_gauge", piece = "crawler.gauge_panel", x = -118, y = 28, z = 60, f = 90, solid = false },
    { id = "bw_rec_poster2", piece = "signage.poster", x = 0, y = 34, z = 119, f = 180, solid = false },
    { id = "bw_rec_tube", piece = "lights.tube_light", x = -72, y = 56, z = -118, f = 0, solid = false },
    { id = "bw_rec_tube2", piece = "lights.tube_light", x = 40, y = 56, z = 118, f = 180, solid = false },
    { id = "bw_rec_poster", piece = "signage.poster", x = -60, y = 34, z = -119, f = 0, solid = false },
  },
  doors = {
    { id = "rec_out", x = 116, y = 0, z = 72, r = 10, to = { room = "plus:bw_hall", entry = 2 },
      look = { room = "M4_out", set = 2, x = 120.8, y = 0, z = 72, f = 270 }, stepIn = true },
  },
}
