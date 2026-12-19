-- COLOSSEUM+ UMBRAL round 2 room "plus:e17_control": THE UMBRAL WORKS, floor B2, room 6 of 8 - THE CONTROL ROOM (chapter
-- E17, COLOSSEUM_PLUS.md 21.3 / 21.5). Out of the settling galleries. The Cipher lab's panels by reference (D1_labo_B1),
-- the disc's terminals with live screens (DiscSets), generator, machines; ORIGINAL (plus/umbral/UmbralLook): the two
-- MONITOR TANKS either side of the CONTROL DESK and the lines into it.
--   * WARDEN OSSIAN at the door (sight): he keeps the STAFF COT in the west alcove - THE ONE GUARDED REST POINT inside the
--     Works (21.5); he also fields up to two Shadows owed from EARLIER chapters (3.7 re-issue);
--   * ADMIN LISETTE GRAYE at the CONTROL DESK (a double: six Shadows) -> her UMBRAL LENS (key item);
--   * THE B2 TAKEOVER at the desk: the UMBRAL LENS + a LIGHT POKeMON standing -> the whole floor turns to light, the
--     galleries' fog drains, the ward's captives go free;
--   * the B3 STAIR (east wall) - sealed from below (a later round).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover2" }
return {
  kind = "room",
  id = "plus:e17_control",
  base = "M1_houseA_1F",
  title = "CONTROL ROOM",
  -- 1 = in from the settling galleries (south); 2 = back up the B3 stair from the containment core (umbral3)
  entries = { { 0, 0, 170, 180 }, { 150, 0, -196, 0 } },
  ground = {
    kind = "hall", x0 = -170, z0 = -260, x1 = 170, z1 = 200,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the staff alcove's partition (west) and the B3 stairwell's casing (east)
      -- umbral2 (POLISH r8 audit, HIGH x3: these hid Wes from the default camera): the partition is a low rail, the stairwell
      -- stands in the north-east corner against the north wall, the desk's plinth reaches the north wall (nothing behind it)
      { -170, 70, -100, 78, 10 },
      { 130, -260, 170, -222, 70 },
      -- the control desk's plinth
      { -50, -260, 50, -222, 22 },
    },
    plates = { { -170, -60, -100, 70, 0.6 }, { -60, -222, 60, -190, 0.6 } },
    clear = { 0.02, 0.01, 0.03 },
    light = { amb = { 0.2, 0.18, 0.25 }, inf = { { 0.3, 0.85, 0.4, 0.36, 0.34, 0.44 } },
      pts = { { -120, 60, -228, 0.75, 0.3, 1.05 }, { 120, 60, -228, 0.75, 0.3, 1.05 }, { -136, 40, 0, 0.9, 0.82, 0.66 }, { 0, 56, 140, 0.7, 0.62, 0.55 },
        { 0, 50, -200, 0.6, 0.2, 0.2 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -48, -186, 48, -150, s = "plate", tint = { 150, 150, 166 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  umbral = {
    section = SECTION,
    tanks = {
      { id = "mon_w", x = -112, z = -236, r = 12, h = 56, level = 0.85 },
      { id = "mon_e", x = 96, z = -236, r = 12, h = 56, level = 0.6 },
    },
    tubes = {
      { id = "desk_w", pts = { { -112, 72, -236 }, { -112, 84, -236 }, { -40, 84, -250 }, { -40, 30, -240 } }, r = 2.4 },
      { id = "desk_e", pts = { { 96, 72, -236 }, { 96, 84, -236 }, { 40, 84, -250 }, { 40, 30, -240 } }, r = 2.4 },
      { id = "out_n", pts = { { 0, 30, -240 }, { 0, 96, -254 }, { -160, 96, -254 }, { -160, 96, 60 } }, r = 2.8 },
    },
    glows = {
      { 0, 34, -230, 30, a = 0.4 }, { -136, 20, 0, 22, a = 0.25 },
    },
    stripes = { { -60, -190, 60, -186 }, { -100, 66, -96, 0 }, { 128, -222, 170, -218 } },
    lamps = { { -166, 50, -100 }, { 166, 50, 40 }, { -40, 40, -224 }, { 40, 40, -224 }, { 150, 60, -221 } },
    grade = { a = 0.07, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_desk_w", room = "D1_garage_1F", set = 3, x = -60, y = 0, z = -232, f = 0, mode = "loop", clip = 1 },
    { id = "e17_term_desk_e", room = "D1_garage_1F", set = 3, x = 60, y = 0, z = -232, f = 0, mode = "loop", clip = 1 },
    { id = "e17_term_alcove", room = "D1_garage_1F", set = 3, x = -160, y = 0, z = -40, f = 90, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "e17_b2_board", kind = "sign", x = 100, y = 0, z = 186, f = 0, look = "e17.b2_board", piece = "signage.chalkboard" },
    -- umbral3: the B3 stair's shutter is a gate now - it rolls up once the UMBRAL LENS has read its darkness seal (e17.b3)
    { id = "e17_b3_shutter", kind = "gate", x = 150, y = 0, z = -216, w = 30, d = 8, when = { flag = "e17.b3" }, look = "e17.b3_shut" },
  },
  npcs = {
    { id = "e17_ossian", char = 30, x = -30, y = 0, z = 96, f = 90, trainer = "e17.ossian", sight = 80, name = "e17.ossian_name" },
    -- umbral3 (critique: she wore HARROW's admin character 113): the disc's tailored-suit woman (char 75, by reference) with
    -- her materials recoloured to the remnant's plum (UmbralLook.tintActor) - her own look, shown at the desk
    { id = "e17_lisette", char = 75, x = 0, y = 0, z = -176, f = 0, talk = "e17.talk_lisette", name = "e17.lisette_name", when = { flag = "e17.beat_lisette", is = false },
      umbralTint = { 0.62, 0.42, 0.86 } },
    { id = "e17_tamsin_b2", char = 31, x = -60, y = 0, z = -120, f = 90, talk = "e17.talk_tamsin_b2", name = "e17.tamsin_name", when = SECTION },
  },
  triggers = {
    { id = "e17_control_in", x = 0, y = 0, z = 156, w = 40, d = 12, script = "e17.control" },
    -- the staff cot (the one guarded rest point)
    { id = "e17_cot_at", x = -136, y = 0, z = 10, w = 18, d = 12, script = "e17.cot" },
    -- the desk (the B2 takeover) and the B3 stair
    { id = "e17_desk_at", x = 0, y = 0, z = -204, w = 40, d = 10, script = "e17.takeover2" },
    { id = "e17_b3_at", x = 126, y = 0, z = -206, w = 24, d = 10, script = "e17.b3" },
    -- umbral3: SQ61's first torn page (the staff lockers in the west alcove)
    { id = "e17_page1_at", x = -128, y = 0, z = -40, w = 14, d = 14, script = "sq61.page1", when = { flag = "sq61.page1", is = false } },
  },
  props = {
    { id = "cot", piece = "original3.workbench", x = -150, y = 0, z = 10, f = 90 },
    { id = "kit", piece = "pyrite.crate_pair", x = -156, y = 0, z = 40, f = 90, scale = 0.45 },
    { id = "lockers", piece = "cipher_lab.metal_crates", x = -150, y = 0, z = -40, f = 90 },
    { id = "gen", piece = "cipher_lab.generator", x = 150, y = 0, z = 120, f = 270 },
    { id = "mach", piece = "cipher_lab.machine_pipes", x = 120, y = 0, z = 20, f = 270 }, -- umbral2 (POLISH r8 audit, MED lane): off the east wall, a full lane behind it
    { id = "vent_a", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 40, f = 0, solid = false },
    { id = "tube_s", piece = "lights.tube_light", x = 0, y = 60, z = 196, f = 180, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -168, y = 56, z = -140, f = 90, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 70, z = -259, f = 0, solid = false },
  },
  doors = {
    { id = "to_galleries", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e17_galleries", entry = 2 } },
    -- umbral3: down to B3 (the CONTAINMENT CORE) once the lens has opened the seal
    { id = "to_core", x = 150, y = 0, z = -222, r = 10, to = { room = "plus:e17_core", entry = 1 }, when = { flag = "e17.b3" } },
  },
}
