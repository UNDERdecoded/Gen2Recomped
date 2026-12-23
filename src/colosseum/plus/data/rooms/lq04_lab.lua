-- COLOSSEUM+ GROUDON round 1 room "plus:lq04_lab": THE MAGMA LAB, room 1 - THE HEAT INTAKE (LQ04 "The Dry Season",
-- COLOSSEUM_PLUS.md 22). Dr. KESSIT's lab is BUILT INTO THE CAVERN: steel decks bolted over the rock (the Cipher lab's own
-- floor and panels, D1_labo_B1, by reference), the cavern's rock all round (Mt. Battle's magma-cavern sheet, plus/light/
-- LightCave), the lab's machinery from the disc (generator, machine with pipes, steel cylinders, terminals with live
-- screens - DiscSets D1_garage_1F set 3), and ORIGINAL (plus/lava/LavaLook): the HEAT CONDUITS - violet with the Shadow
-- energy the rig makes of GROUDON's heat, gold once the relay is re-tuned - the three VALVES with their gauges, the
-- BULKHEAD. Entered from the obsidian hall by the south porch (the classic way: the lab's front faces the camera).
--   * the INTAKE FLOOR (south): HEAT TECH SOLL (sight), the MANIFOLD with the three VALVES (PUZZLE 4: vent the fullest line
--     first; a vent spills into the next shut line A -> B -> C -> A; a lower one BLOWS BACK: every valve shut again,
--     scalded, pushed back - never a soft-lock), the crew's notice;
--   * the MOAT across the room: the drain's magma, until the third line is vented: then it sinks and crusts (lava.channels
--     `hot` = not lq04.vented) - the way onto the north deck;
--   * the NORTH DECK: the HEAT RELAY (the TAKEOVER's first step: a LIGHT POKeMON standing - LightRules.tier >= 1 - turns the
--     coil and every conduit gold), LIEUTENANT BRISK (+ Shadow TORKOAL), the BULKHEAD to KESSIT's containment hall (barred
--     from the far side: round 2).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local PANEL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local LIT = { flag = "lq04.relay" }
return {
  kind = "room",
  id = "plus:lq04_lab",
  base = "M1_houseA_1F",
  title = "MAGMA LAB",
  -- 1 = in from the obsidian hall (the south porch); 2 = (round 2) back from the containment hall (the bulkhead)
  entries = { { 0, 0, 196, 180 }, { 0, 0, -220, 0 } },
  ground = {
    kind = "cave", x0 = -180, z0 = -260, x1 = 180, z1 = 220,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 26 }, wall = WALL, trim = WALL, plate = LPLATE }, -- the magma cavern's own steel decking
    plates = { { -168, -250, 168, -114, 0.6 }, { -150, -50, 80, -2, 0.6 } },
    blocks = {
      { -40, -262, -16, -248 }, { 16, -262, 40, -248 },  -- the bulkhead's frame (groudon2: its door, open once the end beat has played)
      { -180, -50, -150, -2 },        -- the manifold's west end
    },
    clear = { 0.08, 0.03, 0.04 },
    light = { amb = { 0.36, 0.28, 0.3 }, inf = { { 0.25, 0.85, 0.4, 0.4, 0.34, 0.38 } },
      pts = { { 0, 14, -86, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } }, { -120, 14, -86, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } },
        { 120, 14, -86, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } }, { -60, 50, -40, 0.7, 0.3, 0.95, k = { 1, 0.004, 0.0001 } },
        { 110, 40, -176, 0.7, 0.3, 0.95, k = { 1, 0.004, 0.0001 } }, { 0, 60, -230, 0.6, 0.5, 0.5, k = { 1, 0.004, 0.0001 } },
        { -100, 50, 120, 0.6, 0.5, 0.45, k = { 1, 0.004, 0.0001 } }, { 100, 50, 120, 0.6, 0.5, 0.45, k = { 1, 0.004, 0.0001 } } },
      fog = { 260, 1000, 0.14, 0.05, 0.04 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ROCK },
      sink = 8,
      lumps = {
        { x = -166, z = 200, r = 14, h = 12 }, { x = 166, z = 196, r = 14, h = 12 }, { x = -166, z = 60, r = 10, h = 9 }, { x = 166, z = 80, r = 10, h = 9 },
        { x = 170, y = -8, z = -90, r = 10, h = 22 }, { x = -170, y = -8, z = -80, r = 10, h = 20 },
      },
    },
    polish = {
      faces = { inset = 5, peaks = 22, tint = { 150, 120, 116 } }, scree = { n = 2, r = 6, h = 5 }, -- groudon1: the shape's rock walls skinned (polish/PolishTerrain)
      },
  },
  -- the user's rule (2026-12-18, "not square boxes"; built structures in L / U / T plans): the lab is carved into the
  -- rock (plus/lava/LavaShape, rock fill) - an entry passage from the south, the INTAKE as an L (the manifold wing west,
  -- SOLL's wing east), the moat right across, and a T on the far side: the stem up from the moat, the RELAY wing east,
  -- the bulkhead deck along the north wall
  shape = {
    cell = 8, fill = "rock", every = 3, tall = 34, low = 14,
    open = {
      { -150, -58, 40, 100 }, { 40, 20, 160, 112 },                 -- the intake L: the manifold wing, SOLL's wing
      { -180, -112, 180, -58 },                                     -- the moat (its own moving block)
      { -60, -180, 60, -112 }, { 70, -206, 160, -112 }, { -150, -250, 150, -180 },  -- the T: stem, relay wing, bulkhead deck
    },
    paths = { { pts = { { 0, 236 }, { 0, 160 }, { 20, 110 } }, w = { 56, 64, 80 } } },
  },
  look = {
    cam = { dist = 240, pitch = 0.78 },
    cave = {
      pts = { { -180, 230 }, { -180, 60 }, { -180, -120 }, { -176, -230 }, { -150, -262 }, { -50, -264 }, { 50, -264 }, { 150, -262 },
        { 176, -230 }, { 180, -120 }, { 180, 60 }, { 180, 230 } },
      h = 190, over = 12, amp = 14, scale = 30, foot = 4, tile = 60, seed = 53, drips = 18,
      tex = WALL, crownTex = WALL, crown = 210, tint = { 180, 140, 130 }, topDark = 0.9,
      lip = { pts = { { -190, -26 }, { 26, 190 } }, z = 224, h = 6, r = 8 },
      apron = { z = 222, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -166, 180, 12, 8, s = 3.4 }, { 166, 170, 12, 8, s = 3.4 }, { -168, -150, 10, 7, s = 3 }, { 168, -140, 10, 7, s = 3 } },
    mist = { { -60, -86, 120, y = 2, c = { 0.55, 0.3, 0.2 }, a = 0.14, rise = 5, top = 60, when = { flag = "lq04.vented", is = false } },
      { 60, -86, 120, y = 2, c = { 0.55, 0.3, 0.2 }, a = 0.14, rise = 5, top = 60, when = { flag = "lq04.vented", is = false } },
      { 0, -86, 140, y = 2, c = { 0.6, 0.6, 0.65 }, a = 0.12, rise = 4, top = 50, when = { flag = "lq04.vented" } } },
    grade = { 0.26, 0.1, 0.12, 0.06, vignette = 0.5, vr = 0.04, vg = 0.01, vb = 0.03 },
  },
  lava = {
    channels = { { id = "moat", x0 = -180, z0 = -110, x1 = 180, z1 = -60, hot = { flag = "lq04.vented", is = false }, cool = 3.5 } },
    valves = { { id = "va", x = -110, z = -30, line = "A" }, { id = "vb", x = -50, z = -30, line = "B" }, { id = "vc", x = 10, z = -30, line = "C" } },
    conduits = {
      { pts = { { -172, 70, -250 }, { -172, 70, -40 }, { -140, 44, -40 }, { 30, 44, -40 } }, r = 4, lit = LIT },          -- the west riser into the manifold
      { pts = { { 30, 44, -40 }, { 30, 44, -64 }, { 30, 8, -84 } }, r = 4.5, lit = LIT },                                 -- the drain intake into the moat
      { pts = { { 172, 70, -250 }, { 172, 70, -176 }, { 128, 36, -176 } }, r = 4, lit = LIT },                          -- the east riser into the relay
      { pts = { { 96, 36, -180 }, { 70, 70, -220 }, { 40, 84, -254 } }, r = 3.5, lit = LIT },                             -- the relay to the bulkhead
      { pts = { { -110, 44, -40 }, { -110, 30, -32 } }, r = 2.2, lit = LIT }, { pts = { { -50, 44, -40 }, { -50, 30, -32 } }, r = 2.2, lit = LIT },
      { pts = { { 10, 44, -40 }, { 10, 30, -32 } }, r = 2.2, lit = LIT },                                                -- the valves' drops
    },
    bulkheads = { { x = 0, z = -254, r = 30, open = { flag = "lq04.bulkhead_seen" } } },
    glows = {
      { 110, 26, -176, 22, c = { 0.62, 0.22, 0.95 }, a = 0.5, pulse = 2.4, when = { flag = "lq04.relay", is = false } },
      { 110, 26, -176, 26, c = { 1.0, 0.78, 0.35 }, a = 0.55, pulse = 1.6, when = LIT },
      { 0, 40, -240, 34, c = { 1.0, 0.3, 0.12 }, a = 0.22, pulse = 1.2 },
    },
    cracks = { { pts = { { -150, 120 }, { -100, 100 }, { -60, 116 } }, w = 2.0 }, { pts = { { 60, 150 }, { 110, 136 }, { 150, 150 } }, w = 2.0, ph = 1.4 } },
  },
  fx = {
    lava = { { -180, -110, 180, -60, 0, flow = { 0, -1, 0.3 } } },
    vents = { { -150, 0, 160 }, { 150, 0, 150, dark = true }, { -150, 0, -180 }, { 150, 0, -200, dark = true } },
    embers = 26,
    haze = { 1, 0.34, 0.16, 0.06 },
  },
  discSets = {
    { id = "lq04_term_w", room = "D1_garage_1F", set = 3, x = -120, y = 0, z = -244, f = 0, mode = "loop", clip = 1 },
    { id = "lq04_term_e", room = "D1_garage_1F", set = 3, x = 150, y = 0, z = -40, f = 270, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lq04_valve_board", kind = "sign", x = 32, y = 0, z = -30, f = 0, look = "lq04.valve_board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq04_soll", char = 29, x = 110, y = 0, z = 50, f = 270, trainer = "lq04.soll", sight = 56, name = "lq04.soll_name" },
    { id = "lq04_brisk", char = 108, x = -20, y = 0, z = -172, f = 0, trainer = "lq04.brisk", sight = 70, name = "lq04.brisk_name" },
  },
  triggers = {
    { id = "sq52_note_lab", x = -80, y = 0, z = -214, w = 14, d = 10, script = "sq52.note_lab" }, -- groudon2: SQ52
    { id = "lq04_lab_in", x = 0, y = 0, z = 176, w = 60, d = 14, script = "lq04.lab", when = { flag = "lq04.seen_lab", is = false } },
    { id = "lq04_valve_a", x = -110, y = 0, z = -6, w = 14, d = 10, script = "lq04.valve_a" },
    { id = "lq04_valve_b", x = -50, y = 0, z = -6, w = 14, d = 10, script = "lq04.valve_b" },
    { id = "lq04_valve_c", x = 10, y = 0, z = -6, w = 14, d = 10, script = "lq04.valve_c" },
    { id = "lq04_relay", x = 110, y = 0, z = -150, w = 20, d = 10, script = "lq04.relay" },
    { id = "lq04_bulkhead", x = 0, y = 0, z = -228, w = 40, d = 10, script = "lq04.bulkhead", when = { flag = "lq04.bulkhead_seen", is = false } },
  },
  props = {
    { id = "pe2_d1_1", piece = "mt_battle.magma_rock", x = -12, y = 0, z = 58, f = 0, scale = 0.55 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original3.basalt_rock", x = 6, y = 0, z = 62, f = 40, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "cipher_lab.metal_crates", x = -30, y = 0, z = 64, f = 0, scale = 0.6 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "mt_battle.magma_rock", x = 48, y = 0, z = 58, f = 0, scale = 0.55 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "original3.basalt_rock", x = 66, y = 0, z = 62, f = 40, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "cipher_lab.metal_crates", x = 30, y = 0, z = 64, f = 0, scale = 0.6 }, -- polishE2: density (REF11 near / walk)
    -- the north deck: the lab's machinery against the rock
    { id = "n_machine", piece = "cipher_lab.machine_pipes", x = -110, y = 0, z = -236, f = 0 },
    { id = "n_gen", piece = "cipher_lab.generator", x = 80, y = 0, z = -238, f = 0, scale = 0.9 },
    { id = "n_cyls", piece = "cipher_lab.steel_cylinders", x = -160, y = 0, z = -200, f = 90, scale = 0.8 },
    { id = "relay_cage", piece = "cipher_lab.pipe_post_b", x = 110, y = 0, z = -180, f = 0 },
    { id = "relay_crates", piece = "cipher_lab.metal_crates", x = 150, y = 0, z = -150, f = 270, scale = 0.6 },
    { id = "n_tube_w", piece = "lights.tube_light", x = -80, y = 64, z = -250, f = 0, solid = false },
    { id = "n_tube_e", piece = "lights.tube_light", x = 70, y = 64, z = -250, f = 0, solid = false },
    { id = "n_bar", piece = "lights.red_light_bar", x = 0, y = 78, z = -252, f = 0, solid = false },
    -- the intake floor: the manifold's stands, the crew's crates, lamps
    { id = "s_crates", piece = "under.crate_stack", x = -160, y = 0, z = 120, f = 90 },
    { id = "s_drums", piece = "under.barrels_pair", x = 160, y = 0, z = 110, f = 270 },
    { id = "s_vent_a", piece = "cipher_lab.floor_vent", x = -60, y = 0, z = 80, f = 0, solid = false },
    { id = "s_vent_b", piece = "cipher_lab.floor_vent", x = 60, y = 0, z = 80, f = 0, solid = false },
    { id = "s_lamp_w", piece = "lights.barrel_lantern", x = -40, y = 0, z = 196, f = 0, solid = false },
    { id = "s_lamp_e", piece = "lights.barrel_lantern", x = 40, y = 0, z = 196, f = 0, solid = false },
    { id = "s_spire", piece = "mt_battle.magma_spire", x = -166, y = 0, z = 30, f = 90, scale = 0.4, solid = false },
    { id = "s_rock", piece = "mt_battle.magma_rock", x = 166, y = 0, z = 10, f = 200, scale = 0.36, solid = false },
    { id = "lab_box1", model = "t_box_00", x = 130, y = 0, z = -236, f = 270, solid = true },
  },
  finds = {
    { id = "lab_f1", x = 130, z = -236, item = 24, n = 2 },                 -- REVIVE x2 (the north deck)
    { id = "lab_f2", x = 140, z = 96, item = 21, n = 1, hidden = true },  -- HYPER POTION
  },
  doors = {
    { id = "to_glass", x = 0, y = 0, z = 244, r = 10, to = { room = "plus:lq04_glass", entry = 2 } },
    { id = "to_rig", x = 0, y = 0, z = -254, r = 8, to = { room = "plus:lq04_rig", entry = 1 }, when = { flag = "lq04.bulkhead_seen" } }, -- groudon2
  },
}
