-- COLOSSEUM+ UMBRAL round 3 room "plus:e17_chamber": THE UMBRAL WORKS, floor B3, room 8 of 8 - THE DIRECTOR'S CHAMBER
-- (chapter E17, COLOSSEUM_PLUS.md 21.3 / 21.5). Through the containment core's blast door once the override holds. The
-- Cipher lab's panels by reference (D1_labo_B1), the disc's lab machinery and terminals (DiscSets). ORIGINAL
-- (plus/umbral/UmbralLook): the two RESERVE TANKS (the director's own stock), the EMPTY CRADLE where the Works' prototype
-- master tank stood (shipped to the Collector - E13's vault holds it), the MASTER SWITCH's lines, the chamber's VENTS.
--   * DIRECTOR MORIKO THANE before his desk: a double with a phase rule (plus/umbral/UmbralPhase: once two of his POKeMON
--     are down THE VENTS OPEN - every POKeMON of Wes's without light loses HP each turn, his own are spurred on) and a
--     SECOND PHASE (the TEAM SWAP: his reserve out of the racks, straight after, no heal between);
--   * THE MASTER SWITCH behind the desk: THE FINAL TAKEOVER (the override + a LIGHT POKeMON's glow down the master line):
--     every floor of the Works turns gold, the last captives go free;
--   * the SHIPPING CHUTE (east wall): THANE's way out with the SHIPPING LEDGER (the lead into E13);
--   * SQ61's third torn page on the desk.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover3" }
-- the chamber's vents: THANE opened them in his battle; they hiss on from his defeat until the takeover (played: keyed on
-- the phase-1 flag they stayed on after a whiteout cut his script short)
local VENTS = { all = { { flag = "e17.thane_won" }, { flag = "e17.takeover3", is = false } } }
return {
  kind = "room",
  id = "plus:e17_chamber",
  base = "M1_houseA_1F",
  title = "DIRECTOR'S CHAMBER",
  -- 1 = in through the blast door from the core (south)
  entries = { { 0, 0, 170, 180 } },
  ground = {
    kind = "hall", x0 = -170, z0 = -270, x1 = 170, z1 = 200,
    wallH = 120,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the director's dais (north, against the wall: the MASTER SWITCH on it) and the shipping chute's housing (east wall)
      { -60, -270, 60, -244, 16 },
      { 156, -150, 170, -70, 60 },
    },
    plates = { { -60, 120, 60, 192, 0.6 }, { -90, -244, 90, -196, 0.9 } },
    clear = { 0.02, 0.01, 0.03 },
    light = { amb = { 0.18, 0.16, 0.23 }, inf = { { 0.3, 0.85, 0.4, 0.34, 0.32, 0.42 } },
      pts = { { -110, 60, -232, 0.75, 0.3, 1.05 }, { 110, 60, -232, 0.75, 0.3, 1.05 }, { 0, 60, -150, 0.6, 0.6, 0.66 }, { 0, 56, 150, 0.75, 0.68, 0.6 },
        { 150, 50, -110, 0.7, 0.22, 0.22 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 12, d = 6, s = "band", base = { h = 7, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 64, h = 4, d = 5, s = "band" } },
        cornice = { h = 9, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -70, -194, 70, -120, s = "plate", tint = { 150, 150, 166 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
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
      -- the director's RESERVE TANKS (his second-phase stock) and the EMPTY CRADLE (the prototype's: shipped)
      { id = "res_w", x = -116, z = -236, r = 16, h = 70, level = 0.9 },
      { id = "res_e", x = 116, z = -236, r = 16, h = 70, level = 0.9 },
      { id = "cradle", x = -40, y = 16, z = -258, r = 10, h = 40, level = 0.0 },
    },
    tubes = {
      { id = "switch_up", pts = { { 20, 30, -258 }, { 20, 112, -262 }, { 160, 112, -262 }, { 160, 112, -150 } }, r = 3.2 },
      { id = "res_w_up", pts = { { -116, 76, -236 }, { -116, 100, -236 }, { -116, 100, -262 }, { -20, 100, -262 } }, r = 2.6 },
      { id = "res_e_up", pts = { { 116, 76, -236 }, { 116, 100, -236 }, { 116, 100, -262 }, { 40, 100, -262 } }, r = 2.6 },
      { id = "chute", pts = { { 160, 112, -150 }, { 160, 40, -150 }, { 158, 40, -110 } }, r = 3.0 },
    },
    vents = {
      -- the director's VENTS: from his second phase until the takeover, a ring round the floor's middle (a hazard)
      { id = "c1", x = -100, z = -40, r = 22, period = 3.4, dur = 1.4, phase = 0.0, hurt = 0.06, on = VENTS },
      { id = "c2", x = 100, z = -40, r = 22, period = 3.4, dur = 1.4, phase = 1.7, hurt = 0.06, on = VENTS },
      { id = "c3", x = -100, z = 60, r = 22, period = 3.4, dur = 1.4, phase = 0.9, hurt = 0.06, on = VENTS },
      { id = "c4", x = 100, z = 60, r = 22, period = 3.4, dur = 1.4, phase = 2.6, hurt = 0.06, on = VENTS },
    },
    glows = {
      { -116, 20, -222, 22, a = 0.35 }, { 116, 20, -222, 22, a = 0.35 }, { 0, 30, -214, 30, a = 0.35 }, { 150, 20, -110, 18, a = 0.3 },
      { 0, 30, 0, 70, a = 0.18 },
    },
    stripes = { { -90, -196, 90, -192 }, { 140, -154, 156, -66 }, { -60, 116, 60, 120 } },
    lamps = { { -166, 50, -120 }, { 166, 50, 40 }, { -166, 50, 100 }, { -30, 50, -268 }, { 30, 50, -268 }, { 152, 64, -110 } },
    grade = { a = 0.07, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_dir_w", room = "D1_garage_1F", set = 3, x = -70, y = 0, z = -210, f = 0, mode = "loop", clip = 1 },
    { id = "e17_term_dir_e", room = "D1_garage_1F", set = 3, x = 70, y = 0, z = -210, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "e17_chute_hatch", kind = "sign", x = 150, y = 0, z = -110, f = 270, look = "e17.chute_look", piece = "cipher_lab.fan_frame" },
    { id = "e17_cradle_plate", kind = "sign", x = -40, y = 0, z = -238, f = 0, look = "e17.cradle_look", piece = "original3.signpost_old" },
  },
  npcs = {
    -- DIRECTOR THANE before the desk (gone once he escapes down the chute)
    { id = "e17_thane", char = 57, x = 0, y = 0, z = -150, f = 0, talk = "e17.talk_thane", name = "e17.thane_name", when = { flag = "e17.thane_gone", is = false } },
  },
  triggers = {
    { id = "e17_chamber_in", x = 0, y = 0, z = 150, w = 40, d = 12, script = "e17.chamber" },
    -- THE MASTER SWITCH (the dais's south step)
    { id = "e17_switch_at", x = 0, y = 0, z = -184, w = 36, d = 10, script = "e17.takeover3" },
    -- SQ61's third page (the desk's west end)
    { id = "e17_page3_at", x = -90, y = 0, z = -186, w = 16, d = 10, script = "sq61.page3", when = { flag = "sq61.page3", is = false } },
  },
  props = {
    { id = "desk", piece = "original3.workbench", x = 0, y = 0, z = -206, f = 0 },
    { id = "switch", piece = "cipher_lab.machine_pipes", x = 30, y = 16, z = -256, f = 0 },
    { id = "cradle_ring", piece = "under.lamp_platform_small", x = -40, y = 16, z = -258, f = 0, solid = false, scale = 0.45 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = -156, y = 0, z = 160, f = 90 },
    { id = "crates", piece = "cipher_lab.metal_crates", x = 150, y = 0, z = 170, f = 270 },
    { id = "gen", piece = "cipher_lab.generator", x = -150, y = 0, z = -60, f = 90 },
    { id = "grille_1", piece = "cipher_lab.floor_vent", x = -100, y = 0, z = -40, f = 0, solid = false, scale = 0.7 },
    { id = "grille_2", piece = "cipher_lab.floor_vent", x = 100, y = 0, z = -40, f = 0, solid = false, scale = 0.7 },
    { id = "grille_3", piece = "cipher_lab.floor_vent", x = -100, y = 0, z = 60, f = 0, solid = false, scale = 0.7 },
    { id = "grille_4", piece = "cipher_lab.floor_vent", x = 100, y = 0, z = 60, f = 0, solid = false, scale = 0.7 },
    { id = "tube_s", piece = "lights.tube_light", x = 0, y = 60, z = 196, f = 180, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 76, z = -268, f = 0, solid = false },
  },
  doors = {
    { id = "to_core", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e17_core", entry = 2 } },
  },
}
