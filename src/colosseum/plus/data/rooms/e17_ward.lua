-- COLOSSEUM+ UMBRAL round 2 room "plus:e17_ward": THE UMBRAL WORKS, floor B2, room 4 of 8 - THE TUBE WARD (chapter E17,
-- COLOSSEUM_PLUS.md 21.3 / 21.4 P4). Down the B1 stair from the pump hall (TAMSIN's code lifts its shutter). The Cipher
-- lab's panels by reference (D1_labo_B1), the disc's lab machinery and terminals (DiscSets). ORIGINAL (plus/umbral/
-- UmbralLook): the two WARD TANKS, the three DOSING LINES (WEST along the west wall, MIDDLE along the north wall, EAST along
-- the east wall) and their glass PODS with captive POKeMON. The beam / mirror / crystal kit is GymMech14's (original).
--   * P4 THE LIGHT JUNCTIONS: each line is cut only at its JUNCTION LENS. The ward LAMP's plinth takes a LIGHT POKeMON's
--     glow (a Light check) and throws it north as a BEAM; four MIRRORS (A: turn) carry it. A lit junction latches and
--     lets the light run on, so the lines fall in the order the WARD CHART shows: WEST, MIDDLE, EAST. The east mirror's
--     way runs into the BYPASS lens first - light pushed into the bypass SURGES the east line (its vents puff: a hazard,
--     not a lock). The RESET LEVER turns every mirror back; leaving and coming back does too; the latched lenses stay.
--   * three lines cut -> the NORTH GATE sinks -> the SETTLING GALLERIES.
--   * DOSING TECH MERRIT by the lamp (sight).
-- Beam geometry (GymMech14: f = 180 runs north; mirror state 1 turns north->west / west->north / east->south, state 0
-- north->east / west->south / east->north): LAMP (40, 140) north -> M1 (40, 40): 1 = west -> M2 (-120, 40): 1 = north ->
-- JUNCTION A (-120, -60) -> M4 (-120, -150): 0 = east -> JUNCTION B (0, -150) -> M5 (120, -150): 1 = south -> JUNCTION C
-- (120, -60). M1 = 0 sends it east -> M3 (120, 40): 0 = north -> the BYPASS (120, -10) (the surge).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover2" }
local JA, JB, JC = { flag = "e17.juncA" }, { flag = "e17.juncB" }, { flag = "e17.juncC" }
local ALL = { all = { JA, JB, JC } }
local function cut(j) return { ["not"] = j } end
local SURGE = { lens = "e17_bypass" }
return {
  kind = "room",
  id = "plus:e17_ward",
  base = "M1_houseA_1F",
  title = "TUBE WARD",
  -- 1 = down the stair from B1 (south); 2 = back from the settling galleries (the north doorway)
  entries = { { 0, 0, 186, 180 }, { 0, 0, -262, 0 } },
  ground = {
    kind = "hall", x0 = -180, z0 = -300, x1 = 180, z1 = 210,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the north wall's masses either side of the gallery doorway
      { -180, -300, -32, -288, 64 }, { 32, -300, 180, -288, 64 },
    },
    plates = { { -60, 120, 60, 200, 0.6 } },
    clear = { 0.02, 0.01, 0.03 },
    light = { amb = { 0.19, 0.17, 0.24 }, inf = { { 0.3, 0.85, 0.4, 0.34, 0.32, 0.42 } },
      pts = { { -140, 60, -250, 0.75, 0.3, 1.05 }, { 140, 60, -250, 0.75, 0.3, 1.05 }, { -150, 50, 40, 0.6, 0.24, 0.9 }, { 150, 50, 40, 0.6, 0.24, 0.9 },
        { 0, 56, 150, 0.75, 0.68, 0.6 }, { 0, 50, -240, 0.55, 0.2, 0.2 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          grates = { { -150, -6, 150, 6, s = "band", tint = { 96, 90, 110 } } },
          inlays = { { 20, 124, 60, 156, s = "plate", tint = { 150, 150, 166 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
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
      { id = "ward_w", x = -140, z = -262, r = 16, h = 72, level = 0.9 },
      { id = "ward_e", x = 140, z = -262, r = 16, h = 72, level = 0.75 },
    },
    tubes = {
      -- the WEST line: the west tank along the west wall, down to its pods; its branch through JUNCTION A's housing
      { id = "line_w", pts = { { -140, 88, -262 }, { -140, 100, -262 }, { -168, 100, -262 }, { -168, 100, 110 } }, r = 2.6, flow = cut(JA), lit = JA },
      { id = "junc_w", pts = { { -168, 100, -60 }, { -120, 100, -60 }, { -120, 34, -60 } }, r = 2.2, flow = cut(JA), lit = JA },
      { id = "drop_w1", pts = { { -168, 100, -10 }, { -152, 100, -10 }, { -152, 44, -10 } }, r = 1.8, speed = 26, flow = cut(JA), lit = JA, noBoxes = true },
      { id = "drop_w2", pts = { { -168, 100, 80 }, { -152, 100, 80 }, { -152, 44, 80 } }, r = 1.8, speed = 26, flow = cut(JA), lit = JA, noBoxes = true },
      -- the MIDDLE line: along the north wall from both tanks, its branch south through JUNCTION B
      { id = "line_m", pts = { { -124, 100, -278 }, { 124, 100, -278 } }, r = 2.6, flow = cut(JB), lit = JB },
      { id = "junc_m", pts = { { 0, 100, -278 }, { 0, 100, -150 }, { 0, 34, -150 } }, r = 2.2, flow = cut(JB), lit = JB },
      { id = "drop_m1", pts = { { -70, 100, -278 }, { -70, 44, -264 } }, r = 1.8, speed = 26, flow = cut(JB), lit = JB, noBoxes = true },
      { id = "drop_m2", pts = { { 70, 100, -278 }, { 70, 44, -264 } }, r = 1.8, speed = 26, flow = cut(JB), lit = JB, noBoxes = true },
      -- the EAST line: the east tank along the east wall, its branch through JUNCTION C
      { id = "line_e", pts = { { 140, 88, -262 }, { 140, 100, -262 }, { 168, 100, -262 }, { 168, 100, 110 } }, r = 2.6, flow = cut(JC), lit = JC },
      { id = "junc_e", pts = { { 168, 100, -60 }, { 120, 100, -60 }, { 120, 34, -60 } }, r = 2.2, flow = cut(JC), lit = JC },
      { id = "drop_e1", pts = { { 168, 100, -10 }, { 152, 100, -10 }, { 152, 44, -10 } }, r = 1.8, speed = 26, flow = cut(JC), lit = JC, noBoxes = true },
      { id = "drop_e2", pts = { { 168, 100, 80 }, { 152, 100, 80 }, { 152, 44, 80 } }, r = 1.8, speed = 26, flow = cut(JC), lit = JC, noBoxes = true },
    },
    pods = {
      { id = "pod_w1", x = -152, z = -10, r = 11, h = 28, species = 37, f = 90, lit = JA, free = SECTION },    -- VULPIX
      { id = "pod_w2", x = -152, z = 80, r = 11, h = 28, species = 58, f = 90, lit = JA, free = SECTION },    -- GROWLITHE
      { id = "pod_m1", x = -70, z = -264, r = 11, h = 28, species = 179, f = 0, lit = JB, free = SECTION },   -- MAREEP
      { id = "pod_m2", x = 70, z = -264, r = 11, h = 28, species = 190, f = 0, lit = JB, free = SECTION },    -- AIPOM
      { id = "pod_e1", x = 152, z = -10, r = 11, h = 28, species = 209, f = 270, lit = JC, free = SECTION },  -- SNUBBULL
      { id = "pod_e2", x = 152, z = 80, r = 11, h = 28, species = 175, f = 270, lit = JC, free = SECTION },   -- TOGEPI
    },
    -- the SURGE: while the beam stands in the bypass lens, the east line's pods puff concentrate (a hazard, not a lock)
    vents = {
      { id = "s1", x = 130, z = -10, r = 20, period = 2.2, dur = 1.1, phase = 0.0, hurt = 0.06, on = SURGE, off = JC },
      { id = "s2", x = 130, z = 80, r = 20, period = 2.2, dur = 1.1, phase = 1.1, hurt = 0.06, on = SURGE, off = JC },
    },
    glows = {
      { -120, 20, -56, 16, a = 0.4, lit = JA }, { 0, 20, -146, 16, a = 0.4, lit = JB }, { 120, 20, -56, 16, a = 0.4, lit = JC },
      { 40, 22, 140, 18, a = 0.35, lit = { flag = "e17.lamp" } }, { 0, 30, -60, 60, a = 0.18 },
    },
    stripes = { { -60, 112, 60, 116 }, { -32, -286, 32, -282 }, { 106, -24, 134, -20 }, { 106, 66, 134, 70 } },
    lamps = { { -176, 50, -120 }, { 176, 50, -120 }, { -176, 50, 150 }, { 176, 50, 150 }, { -60, 54, -287 }, { 60, 54, -287 } },
    grade = { a = 0.07, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_ward", room = "D1_garage_1F", set = 3, x = 100, y = 0, z = 186, f = 270, mode = "loop", clip = 1 },
  },
  obstacles = {
    -- P4: the lamp (a GymMech14 beam, powered by the Light check), the mirrors, the three junction lenses and the bypass
    -- (once the EAST line is cut the isolation is done and the lamp dims: played - re-entering with the mirrors home sent
    -- the beam into the bypass again, a surge toast with nothing left to cut)
    { id = "e17_lamp", kind = "beam", x = 40, y = 0, z = 140, f = 180, power = { all = { { flag = "e17.lamp" }, { flag = "e17.juncC", is = false } } }, look = "e17.lamp_look" },
    { id = "e17_m1", kind = "mirror", x = 40, y = 0, z = 40, state = 0, look = "e17.mirror_look" },
    { id = "e17_m2", kind = "mirror", x = -120, y = 0, z = 40, state = 0, look = "e17.mirror_look" },
    { id = "e17_m3", kind = "mirror", x = 120, y = 0, z = 40, state = 0, look = "e17.mirror_look" },
    { id = "e17_m4", kind = "mirror", x = -120, y = 0, z = -150, state = 1, look = "e17.mirror_look" },
    { id = "e17_m5", kind = "mirror", x = 120, y = 0, z = -150, state = 0, look = "e17.mirror_look" },
    { id = "e17_juncA", kind = "receiver", x = -120, y = 0, z = -60, flag = "e17.juncA", look = "e17.junc_look", litLook = "e17.junc_lit", toast = "The WEST line's junction blazes - the line is cut!" },
    { id = "e17_juncB", kind = "receiver", x = 0, y = 0, z = -150, flag = "e17.juncB", look = "e17.junc_look", litLook = "e17.junc_lit", toast = "The MIDDLE line's junction blazes - the line is cut!" },
    { id = "e17_juncC", kind = "receiver", x = 120, y = 0, z = -60, flag = "e17.juncC", look = "e17.junc_look", litLook = "e17.junc_lit", toast = "The EAST line's junction blazes - the line is cut!" },
    { id = "e17_bypass", kind = "receiver", x = 120, y = 0, z = -10, beam = "e17_lamp", look = "e17.bypass_look", toast = "Light floods the BYPASS - the east line SURGES!" },
    { id = "e17_ward_gate", kind = "gate", x = 0, y = 0, z = -288, w = 64, d = 8, when = ALL, look = "e17.ward_gate_look" },
    { id = "e17_chart", kind = "sign", x = 100, y = 0, z = 150, f = 0, look = "e17.ward_chart", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "e17_merrit", char = 29, x = -70, y = 0, z = 96, f = 90, trainer = "e17.merrit", sight = 76, name = "e17.merrit_name" },
  },
  triggers = {
    { id = "e17_ward_in", x = 0, y = 0, z = 168, w = 40, d = 12, script = "e17.ward" },
    -- the lamp's plinth (step up to it from the south)
    { id = "e17_lamp_at", x = 40, y = 0, z = 160, w = 22, d = 10, script = "e17.lamp" },
    -- the reset lever (all mirrors back)
    { id = "e17_reset_at", x = -100, y = 0, z = 176, w = 16, d = 10, script = "e17.ward_reset" },
  },
  props = {
    { id = "reset_lever", piece = "cipher_lab.pipe_post_a", x = -100, y = 0, z = 164, f = 0 },
    { id = "lamp_frame", piece = "under.lamp_platform_small", x = 40, y = 0, z = 132, f = 0, solid = false, scale = 0.55 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = -156, y = 0, z = 176, f = 90 },
    { id = "crates", piece = "cipher_lab.metal_crates", x = 150, y = 0, z = 176, f = 270 },
    { id = "gen", piece = "cipher_lab.generator", x = -40, y = 0, z = -276, f = 0 },
    { id = "vent_a", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = -60, f = 0, solid = false },
    { id = "vent_b", piece = "cipher_lab.floor_vent", x = 60, y = 0, z = -100, f = 0, solid = false },
    { id = "tube_s", piece = "lights.tube_light", x = 0, y = 60, z = 206, f = 180, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 62, z = -289, f = 0, solid = false },
  },
  doors = {
    { id = "to_pumps", x = 0, y = 0, z = 232, r = 10, to = { room = "plus:e17_pumps", entry = 2 } },
    { id = "to_galleries", x = 0, y = 0, z = -296, r = 10, to = { room = "plus:e17_galleries", entry = 1 }, when = ALL },
  },
}
