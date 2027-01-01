-- COLOSSEUM+ GROUDON round 2 room "plus:lq04_core": THE CONVERTER CORE (LQ04 "The Dry Season", COLOSSEUM_PLUS.md 26.5 #3).
-- Past the span, in a round shaft cut into the rock: the machine that turns GROUDON's drained heat into Shadow energy - a
-- tall SHADOW COIL standing in a pit of magma, ringed by a steel walkway. Its DISCHARGE GRATES (plus/lava's crust rule,
-- reused as arc floors: lava.crusts) flash in turn on the walkway's two arms - step off a grate before it arcs (a flash
-- under Wes = scorched, set back on the last safe deck; never a soft-lock).
--   * LIEUTENANT ASHE (sight; + Shadow NINETALES sh99) guards the console;
--   * THE TAKEOVER, step 2: at the CORE CONSOLE a RADIANT POKeMON (LightRules.tier >= 2, standing) burns the Shadow coil
--     out - its violet bands break to gold (a scene), the converter stops: in the containment hall the magma spill across
--     the east walk crusts over (lq04.core_done);
--   * the way out (south) back into the containment hall's east walk.
-- A BUILT interior in a U round the pit (rock fill through PolishShape, drawn sculpted by plus/lava/LavaRock).
local FLOOR = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 26 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local BURNT = { flag = "lq04.core_done" }
-- the discharge grates on the walkway's arms (west / east), a 5 s beat, the arms out of phase
local GRATES = {
  { id = "arc_w1", x0 = -152, z0 = -70, x1 = -78, z1 = -40, period = 5, solid = 3.6, warn = 1.0, phase = 0, when = { flag = "lq04.core_done", is = false } },
  { id = "arc_w2", x0 = -152, z0 = 10, x1 = -78, z1 = 40, period = 5, solid = 3.6, warn = 1.0, phase = -2.5, when = { flag = "lq04.core_done", is = false } },
  { id = "arc_e1", x0 = 78, z0 = -70, x1 = 152, z1 = -40, period = 5, solid = 3.6, warn = 1.0, phase = -1.2, when = { flag = "lq04.core_done", is = false } },
  { id = "arc_e2", x0 = 78, z0 = 10, x1 = 152, z1 = 40, period = 5, solid = 3.6, warn = 1.0, phase = -3.7, when = { flag = "lq04.core_done", is = false } },
}
return {
  kind = "room",
  id = "plus:lq04_core",
  base = "M1_houseA_1F",
  title = "CONVERTER CORE",
  -- 1 = in off the span (north); 2 = back from the containment hall (south)
  entries = { { 0, 0, -214, 0 }, { 0, 0, 190, 180 } },
  ground = { portalsE = { { x = 0, z = -250, w = 30, h = 34, face = 0, depth = 16 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "cave", x0 = -190, z0 = -250, x1 = 190, z1 = 220,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = LPLATE, wall = WALL, trim = WALL, plate = LPLATE },
    plates = { { -150, -230, 150, -150, 0.6 } },
    blocks = { { -70, -110, 70, 40 } },  -- THE PIT (the coil stands in it)
    clear = { 0.08, 0.03, 0.05 },
    light = { amb = { 0.46, 0.34, 0.36 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.36, 0.34 } },
      pts = { { 0, 30, -36, 1.0, 0.42, 0.16, k = { 1, 0.002, 0.00004 } }, { 0, 90, -36, 0.7, 0.3, 0.95, k = { 1, 0.003, 0.00006 } },
        { -124, 30, -16, 0.7, 0.32, 0.9, k = { 1, 0.004, 0.0001 } }, { 124, 30, -16, 0.7, 0.32, 0.9, k = { 1, 0.004, 0.0001 } },
        { 0, 50, 150, 0.6, 0.5, 0.45, k = { 1, 0.004, 0.0001 } } },
      fog = { 260, 1000, 0.14, 0.05, 0.06 } },
    terrain = { surfaces = { rock = ROCK, bank = BANK, ash = ROCK }, sink = 9 },
  },
  shape = {
    cell = 8, fill = "rock", tall = 84, low = 14, seed = 83, run = 30,
    open = {
      { -150, -236, 150, -136 },       -- the north landing (in off the span)
      { -80, -136, 80, -110 },         -- the landing's lip over the pit (the coil seen from the way in)
      { -150, -136, -80, 80 },         -- the west arm
      { 80, -136, 150, 80 },           -- the east arm
      { -150, 80, 150, 150 },          -- the console deck (south of the pit)
      { -70, -110, 70, 40 },           -- the pit (its own block)
      { -60, 40, 60, 80 },             -- the console's bay
    },
    paths = { { pts = { { 0, 150 }, { 0, 226 } }, w = 52 }, { pts = { { 0, -236 }, { 0, -250 } }, w = 40 } },
    discs = { { -150, 150, 30 }, { 150, 150, 30 } },
  },
  look = {
    cam = { dist = 250, pitch = 0.8 },
    cave = {
      pts = { { -190, 226 }, { -190, 40 }, { -186, -150 }, { -170, -240 }, { -60, -252 }, { 60, -252 }, { 170, -240 }, { 186, -150 }, { 190, 40 }, { 190, 226 } },
      h = 220, over = 16, amp = 14, scale = 30, foot = 4, tile = 60, seed = 89, drips = 18,
      tex = WALL, crownTex = WALL, crown = 230, tint = { 190, 140, 140 }, topDark = 0.9,
      lip = { pts = { { -200, -26 }, { 26, 200 } }, z = 226, h = 6, r = 8 },
      apron = { z = 224, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    mist = { { 0, -36, 90, y = 2, c = { 0.5, 0.28, 0.6 }, a = 0.14, rise = 8, top = 140, when = { flag = "lq04.core_done", is = false } },
      { 0, -36, 90, y = 2, c = { 0.62, 0.5, 0.3 }, a = 0.12, rise = 8, top = 140, when = BURNT } },
    grade = { 0.22, 0.1, 0.14, 0.06, vignette = 0.5, vr = 0.04, vg = 0.0, vb = 0.04 },
  },
  lava = {
    crusts = GRATES,
    arcs = true,
    -- THE SHADOW COIL: a tall cylinder of violet bands in the pit (gold once burned out) - plus/lava/LavaLook coils
    coils = { { x = 0, z = -36, r = 26, h = 150, lit = BURNT } },
    conduits = {
      { pts = { { -26, 140, -36 }, { -170, 140, -36 }, { -170, 140, -240 } }, r = 4, lit = BURNT },
      { pts = { { 26, 140, -36 }, { 170, 140, -36 }, { 170, 140, -240 } }, r = 4, lit = BURNT },
      { pts = { { 0, 150, -10 }, { 0, 150, 200 } }, r = 4.5, lit = BURNT },
    },
    glows = {
      { 0, 60, -36, 50, c = { 0.62, 0.22, 0.95 }, a = 0.5, pulse = 2.6, when = { flag = "lq04.core_done", is = false } },
      { 0, 60, -36, 54, c = { 1.0, 0.78, 0.35 }, a = 0.5, pulse = 1.4, when = BURNT },
      { 0, 4, -36, 70, c = { 1.0, 0.36, 0.12 }, a = 0.3, pulse = 1.2 },
    },
    cracks = { { pts = { { -140, 170 }, { -100, 180 }, { -60, 170 } }, w = 1.8 }, { pts = { { 60, 176 }, { 100, 170 }, { 140, 180 } }, w = 1.8, ph = 2 } },
  },
  fx = {
    lava = { { -70, -110, 70, 40, 0, flow = { 0.1, 0.2, 0.3 } } },
    vents = { { -170, 0, 120, dark = true }, { 170, 0, 120 }, { -170, 0, -200 } },
    embers = 40,
    haze = { 1, 0.3, 0.2, 0.08 },
  },
  discSets = {
    { id = "core_term", room = "D1_garage_1F", set = 3, x = 70, y = 0, z = 120, f = 180, mode = "loop", clip = 1 },
  },
  npcs = {
    { id = "lq04_ashe", char = 108, x = 30, y = 0, z = 112, f = 270, trainer = "lq04.ashe", sight = 110, name = "lq04.ashe_name" },
  },
  triggers = {
    { id = "lq04_core_in", x = 0, y = 0, z = -206, w = 80, d = 14, script = "lq04.core_in", when = { flag = "lq04.seen_core", is = false } },
    { id = "lq04_core_console", x = 0, y = 0, z = 70, w = 24, d = 10, script = "lq04.core_console" },
    { id = "sq52_note_core", x = -130, y = 0, z = -220, w = 14, d = 10, script = "sq52.note_core" },
  },
  props = {
    { id = "console_post", piece = "cipher_lab.pipe_post_b", x = -20, y = 0, z = 52, f = 0 },
    { id = "n_machine", piece = "cipher_lab.machine_pipes", x = -110, y = 0, z = -230, f = 0 },
    { id = "n_gen", piece = "cipher_lab.generator", x = 110, y = 0, z = -232, f = 0, scale = 0.85 },
    { id = "w_cyls", piece = "cipher_lab.steel_cylinders", x = -170, y = 0, z = -100, f = 90, scale = 0.8 },
    { id = "e_crates", piece = "cipher_lab.metal_crates", x = 170, y = 0, z = 0, f = 270, scale = 0.6 },
    { id = "s_lamp_w", piece = "lights.barrel_lantern", x = -120, y = 0, z = 140, f = 0, solid = false },
    { id = "s_lamp_e", piece = "lights.barrel_lantern", x = 120, y = 0, z = 140, f = 0, solid = false },
    { id = "s_tube", piece = "lights.tube_light", x = 0, y = 60, z = 196, f = 0, solid = false },
    { id = "core_box1", model = "t_box_00", x = -140, y = 0, z = 66, f = 90, solid = true },
  },
  finds = {
    { id = "lq04_core_f1", x = -140, z = 66, item = 24, n = 2 },                -- REVIVE x2
    { id = "lq04_core_f2", x = 140, z = -200, item = 20, n = 1, hidden = true }, -- MAX POTION
  },
  doors = {
    { id = "to_rig", x = 0, y = 0, z = 234, r = 10, to = { room = "plus:lq04_rig", entry = 3 } },
    { id = "to_span", x = 0, y = 0, z = -244, r = 10, to = { room = "plus:lq04_span", entry = 2 } }, -- polishE: the north landing's way (Wes arrives here from the span's far ledge: a doorway with its link)
  },
}
