-- COLOSSEUM+ KYOGRE round 2 room "plus:lq05_ballast": THE PRESSURE DOME - THE BALLAST HALL (LQ05; COLOSSEUM_PLUS.md 27.9).
-- An L plan on three levels: the FLOOR BAY (0, south), the WEST GALLERY (24), the NORTH DECK (48) with the hatch on to the
-- pump spine. PUZZLE 4 - THE BALLAST (plus/ocean/OceanRules.ballast): three tanks, always exactly TWO flooded (the dome's
-- water stays in it); a PUMP STATION between two tanks moves the dry one across. Lift 1 (floor -> gallery) runs while tank
-- A is flooded, lift 2 (gallery -> deck) while tank B is; the deck's hatch only opens with tank C DRY (the spine's pressure
-- let out). Stations: A<->B on the floor, B<->C and C<->A on the gallery - from every state there is a way on and a way
-- back (never a soft-lock; tested). The first PRESSURE LENS stands on the deck (the takeover: a LIGHT lead re-tunes it).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local PANEL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local function tank(t) return { flag = "lq05.tank_" .. t } end
local function dry(t) return { flag = "lq05.tank_" .. t, is = false } end
local LIT = { flag = "lq05.lens1" }
return {
  kind = "room",
  id = "plus:lq05_ballast",
  base = "M1_houseA_1F",
  title = "BALLAST HALL",
  -- 1 = in from the airlock (the floor bay); 2 = back from the pump spine (the deck)
  entries = { { 0, 0, 222, 180 }, { 20, 48, -230, 0 } },
  ground = { portalsE = { { x = 20, z = -270, y = 48, w = 18, h = 25, face = 0, kind = "steel", depth = 12 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -240, z0 = -270, x1 = 240, z1 = 260,
    wallH = -2,
    dress = { floor = FLOOR, wall = PANEL, trim = PANEL, plate = LPLATE },
    clear = { 0.03, 0.05, 0.07 },
    light = { amb = { 0.34, 0.38, 0.42 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.46, 0.5 } },
      pts = { { -150, 40, 190, 0.4, 0.7, 0.95, k = { 1, 0.004, 0.0001 } }, { 0, 40, 210, 0.4, 0.7, 0.95, k = { 1, 0.004, 0.0001 } },
        { 150, 40, 190, 0.4, 0.7, 0.95, k = { 1, 0.004, 0.0001 } }, { -140, 60, -40, 0.8, 0.7, 0.5, k = { 1, 0.004, 0.0001 } },
        { 40, 80, -210, 0.7, 0.4, 0.9, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        -- THE FLOOR BAY (0): the three ballast tanks along its south wall
        -- polishE2 (shape standard 23: the bay read as a rectangle): a bayed outline and two rock ribs standing in it
        { "poly", h = 0, pts = { { -196, 250 }, { -60, 256 }, { 60, 256 }, { 196, 250 }, { 216, 176 }, { 196, 124 }, { 166, 70 }, { 70, 84 }, { -20, 66 }, { -60, 64 }, { -150, 78 }, { -212, 96 }, { -228, 170 } } },
        { "cut", -40, 136, 14 }, { "cut", 206, 214, 10 },
        -- THE WEST GALLERY (24): an L round the bay's west side, up to the deck
        { "poly", h = 24, pts = { { -220, 62 }, { -60, 62 }, { -60, -110 }, { -110, -150 }, { -210, -140 }, { -232, -30 } } },
        -- THE NORTH DECK (48)
        { "poly", h = 48, pts = { { -130, -150 }, { 190, -160 }, { 214, -220 }, { 120, -256 }, { -110, -256 }, { -160, -214 } } },
        -- the lift wells (the platforms' footprints on their lower floor)
        { "poly", h = 0, pts = { { -130, 62 }, { -94, 62 }, { -94, 96 }, { -130, 96 } } },
        { "poly", h = 24, pts = { { -100, -150 }, { -66, -150 }, { -66, -116 }, { -100, -116 } } },
        -- the spine's hatch
        { "path", h = 48, w = 30, pts = { { 20, -240 }, { 20, -266 } } },
        { "path", h = 0, w = 30, pts = { { 0, 240 }, { 0, 262 } } },  -- the airlock's door
      },
      face = { h = 140, noLip = true, over = 16, open = false, back = 26, amp = 5, scale = 30, low = 24, lowCrown = 60, tile = 34, tex = PANEL, crownTex = LPLATE,
        tint = { 196, 204, 210 }, topDark = 0.5, seed = 43 },
      ledge = { amp = 1.5, tex = LPLATE, tint = { 200, 206, 212 } },
    },
    -- the deck's hatch stands sealed until tank C is DRY (the spine's pressure let out)
    locks = { { id = "spine_hatch", x0 = -6, z0 = -262, x1 = 46, z1 = -236, open = dry("c"), line = "hatch_pressure" } },
    glows = {
      -- the tanks' gauges: blue while flooded, red when dry
      { -150, 40, 236, 10, c = { 0.3, 0.75, 1.0 }, when = tank("a") }, { -150, 40, 236, 10, c = { 1.0, 0.3, 0.2 }, pulse = 3, when = dry("a") },
      { 0, 40, 240, 10, c = { 0.3, 0.75, 1.0 }, when = tank("b") }, { 0, 40, 240, 10, c = { 1.0, 0.3, 0.2 }, pulse = 3, when = dry("b") },
      { 150, 40, 236, 10, c = { 0.3, 0.75, 1.0 }, when = tank("c") }, { 150, 40, 236, 10, c = { 1.0, 0.3, 0.2 }, pulse = 3, when = dry("c") },
      -- the lifts' lamps (green while they run)
      { -112, 30, 60, 6, c = { 0.3, 1.0, 0.5 }, when = tank("a") }, { -83, 54, -152, 6, c = { 0.3, 1.0, 0.5 }, when = tank("b") },
      -- THE PRESSURE LENS (violet with the Shadow feed; gold once re-tuned)
      { 120, 62, -220, 14, c = { 0.7, 0.3, 1.0 }, pulse = 2, when = { flag = "lq05.lens1", is = false } }, { 120, 62, -220, 16, c = { 1.0, 0.85, 0.35 }, when = LIT },
    },
    boulders = {},
  },
  look = { cam = { dist = 250, pitch = 0.8 } },
  obstacles = {
    { id = "lift1", kind = "lift", x = -112, y = 0, z = 79, w = 34, d = 32, y0 = 0, y1 = 24, power = tank("a"), dead = "lq05.lift_dead", look = "lq05.lift_look" },
    { id = "lift2", kind = "lift", x = -83, y = 24, z = -133, w = 32, d = 32, y0 = 24, y1 = 48, power = tank("b"), dead = "lq05.lift_dead", look = "lq05.lift_look" },
    { id = "lq05_tankboard", kind = "sign", x = 60, y = 0, z = 230, f = 0, look = "lq05.tank_board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq05_dune", char = 29, x = 60, y = 48, z = -200, f = 180, trainer = "lq05.dune", sight = 70, name = "lq05.dune_name" },
  },
  triggers = {
    { id = "lq05_ballast_in", x = 0, y = 0, z = 222, w = 60, d = 14, h = 30, script = "lq05.arrive_ballast", when = { flag = "lq05.seen_ballast", is = false } },
    { id = "lq05_pump_ab", x = 90, y = 0, z = 200, w = 24, d = 14, h = 30, script = "lq05.pump_ab" },
    { id = "lq05_pump_bc", x = -200, y = 24, z = 10, w = 14, d = 24, h = 30, script = "lq05.pump_bc" },
    { id = "lq05_pump_ca", x = -200, y = 24, z = -90, w = 14, d = 24, h = 30, script = "lq05.pump_ca" },
    { id = "lq05_lens1", x = 120, y = 48, z = -200, w = 24, d = 14, h = 30, script = "lq05.lens1" },
  },
  props = {
    { id = "pe2_d1_1", piece = "cipher_lab.generator", x = -12, y = 0, z = 162, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "cipher_lab.steel_cylinders", x = 4, y = 0, z = 168, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "signage.screen_green", x = -26, y = 0, z = 166, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "cipher_lab.generator", x = 48, y = 0, z = 162, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "cipher_lab.steel_cylinders", x = 64, y = 0, z = 168, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "signage.screen_green", x = 34, y = 0, z = 166, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "t_a", piece = "cipher_lab.steel_cylinders", x = -150, y = 0, z = 236, f = 0, scale = 1.6 },
    { id = "t_b", piece = "cipher_lab.steel_cylinders", x = 0, y = 0, z = 240, f = 0, scale = 1.6 },
    { id = "t_c", piece = "cipher_lab.steel_cylinders", x = 150, y = 0, z = 236, f = 0, scale = 1.6 },
    { id = "p_ab", piece = "cipher_lab.machine_pipes", x = 90, y = 0, z = 222, f = 0 },
    { id = "p_bc", piece = "cipher_lab.pipe_post_a", x = -222, y = 24, z = 10, f = 90 },
    { id = "p_ca", piece = "cipher_lab.pipe_post_b", x = -222, y = 24, z = -90, f = 90 },
    { id = "f_vent1", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = 150, f = 0, solid = false },
    { id = "f_vent2", piece = "cipher_lab.floor_vent", x = 100, y = 0, z = 120, f = 0, solid = false },
    { id = "f_crates", piece = "cipher_lab.metal_crates", x = 180, y = 0, z = 110, f = 270 },
    { id = "f_gen", piece = "cipher_lab.generator", x = 120, y = 0, z = 80, f = 0 },
    { id = "g_tube1", piece = "lights.tube_light_b", x = -150, y = 24, z = 40, f = 0, solid = false },
    { id = "g_tube2", piece = "lights.tube_light_b", x = -150, y = 24, z = -100, f = 0, solid = false },
    { id = "g_crates", piece = "interiors.crate_stack_small", x = -190, y = 24, z = -40, f = 0 },
    { id = "d_machine", piece = "cipher_lab.machine_pipes", x = 170, y = 48, z = -200, f = 270 },
    { id = "d_lens", piece = "cipher_lab.fan_frame", x = 120, y = 48, z = -228, f = 0 },
    { id = "d_red1", piece = "lights.red_light_bar", x = -20, y = 48, z = -246, f = 0, solid = false },
    { id = "d_red2", piece = "lights.red_light_bar", x = 60, y = 48, z = -246, f = 0, solid = false },
    { id = "d_term", piece = "signage.wall_terminal", x = -100, y = 48, z = -230, f = 0 },
  },
  doors = {
    { id = "to_airlock", x = 0, y = 0, z = 254, r = 12, to = { room = "plus:lq05_airlock", entry = 2 } },
    { id = "to_spine", x = 20, y = 48, z = -262, r = 12, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 20, y = 48, z = -260, f = 0 }, to = { room = "plus:lq05_spine", entry = 1 } }, -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
