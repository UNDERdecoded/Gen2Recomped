-- COLOSSEUM+ LEGENDS round 14 room "plus:lq13_dome": THE GREAT DOME of the MESA OBSERVATORY on the WISHING NIGHT (COLOSSEUM_PLUS.md
-- 8 LQ13 "The Wishing Night", 9 #9; chapter E8). In from the grounds' door (plus:e8_grounds, open once the night watch began
-- and Wes holds the STAR CHART). A built interior under the dome (hm/HmGround `hall`, legends/LegendShape plan: the round
-- floor's corners taken in, the CATWALK RING round the wall on three sides - west, north, east - up a stair in the south-west;
-- the north catwalk widens into the EYEPIECE PLATFORM under the slit). ASSEMBLED BY REFERENCE: the Under subway's deck plates,
-- the Cipher lab's wall panels and bands, lamps, machines; ORIGINAL: the GREAT TELESCOPE on its pier (library_l14), the
-- starfield through the slit (plus/space SpaceLook sky), VESK's STAR NET round JIRACHI (plus/lava LavaField: the captive
-- by the disc's own model + a rig of field lines - violet while it holds, gold once broken).
-- The way (the dome's puzzle - the catwalk's two SWING BRIDGES are fixed to the turning dome: each meets the ring only when
-- the SLIT faces its constellation):
--   the floor: SIGNALS TECH NOLL (Shadow PORYGON2, sh37) -> the DOME MOTOR VESK's men cut (TYPE PUZZLE ELECTRIC `generator`:
--   an ELECTRIC type starts it; the loan otherwise) -> up the stair: CRANK 1 (turns the dome a quarter: KILN north, LANTERN
--   east, the HUNTER south, the CROWN west) -> BRIDGE A (meets the ring under the HUNTER - the slit SOUTH) -> SIGNALS HAND
--   LORN (Shadow HOOTHOOT) -> CRANK 2 -> BRIDGE B (under the KILN - the slit NORTH, where the star fell) -> the EYEPIECE
--   PLATFORM: VESK with Shadow JIRACHI (LQ13's boss) -> the snag; IDA comes up.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 48 }
local BEATEN = { flag = "lq13.beat_vesk" }
local CAPTIVE = { all = { { flag = "lq13.snagged", is = false }, { flag = "lq13.beat_vesk", is = false } } }
local BROKEN = { any = { { flag = "lq13.beat_vesk" }, { flag = "lq13.snagged" } } }
local POWER = { flag = "lq13.power" }
return {
  kind = "room",
  id = "plus:lq13_dome",
  base = "M1_houseA_1F",
  title = "THE GREAT DOME",
  -- 1 = in at the door (south)
  entries = { { 0, 0, 118, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -190, x1 = 150, z1 = 150,
    camCut = { h = 12 },
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    -- THE CATWALK RING (26 u up): west, north (the eyepiece platform), east; the stair up in the south-west
    levels = {
      { -150, -150, -112, 96, 26 },      -- west catwalk
      { -112, -150, -96, -122, 26 }, { -96, -150, -80, -136, 26 }, { 96, -150, 112, -122, 26 }, { 80, -150, 96, -136, 26 }, -- polishD2: the catwalk ring's north corners chamfered (doc 23: the dome reads round, not a box)
      { -112, 24, -96, 58, 26 },         -- the west catwalk's instrument bay (LORN stands in it, clear of the walk)
      { -46, -58, 46, 32, 6 },           -- legends15 (density): the OBSERVING DAIS round the telescope's pier
      { -150, -190, 150, -150, 26 },     -- north catwalk + the eyepiece platform
      { 112, -150, 150, 96, 26 },        -- east catwalk
    },
    ramps = {
      { -150, 96, -112, 140, 26, 0, axis = "z" },   -- the stair (26 at its north end, the floor at its south end)
      { -18, 32, 18, 48, 6, 0, axis = "z" },        -- legends15: the dais's steps (south)
    },
    walls = {
      { 112, 100, 150, 150, 30 },        -- the south-east corner (the motor housing's bay)
      { -104, -24, -60, -6, 14 }, { 60, -24, 104, -6, 14 },   -- legends15: the two STAR-MAP CONSOLE rows (SpaceLook consoles)
      { -104, 100, -84, 120, 18 }, { 64, 118, 84, 134, 14 },  -- legends15: the vestibule's lockers and the chart chest
    },
    clear = { 0.02, 0.03, 0.07 },
    light = { amb = { 0.34, 0.36, 0.5 }, inf = { { 0.2, 0.9, -0.3, 0.5, 0.56, 0.8 } },
      pts = { { 0, 70, -110, 0.6, 0.55, 1.0 }, { -110, 40, 80, 1.0, 0.8, 0.55 }, { 90, 40, 60, 1.0, 0.8, 0.55 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 50, w = 8, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 26, h = 3, d = 5, s = "band" }, { y = 70, h = 3, d = 5, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { nosing = { s = "band", h = 2.4, d = 2.5 }, ao = { w = 16, a = 0.5 } },
        rim = { w = 100, s = "band", face = "wall", tint = { 150, 154, 170 } },
        apron = { depth = 140, s = "floor", tint = { 120, 124, 140 } },
      },
    },
  },
  space = { sky = { stars = 1400, seed = 13 },
    -- legends15 (density): STAR-MAP consoles on the floor and the TRACKING SCREENS on the north wall (violet with VESK's
    -- glitch while the net holds, green once it breaks)
    consoles = { { -104, -24, -60, -6, h = 14, screens = 2 }, { 60, -24, 104, -6, h = 14, screens = 2 } },
    screens = { { x0 = -96, x1 = -24, z = -188, y0 = 34, y1 = 74 }, { x0 = 24, x1 = 96, z = -188, y0 = 34, y1 = 74 } },
    screenLit = BROKEN },
  look = {
    decals = { -- legends15 (density): CABLE RUNS from the consoles and the motor to the pier, oil, scuffs on the plates
      { -60, 30, 10, 70, 60, kind = "ruts", c = { 20, 22, 28 }, a = 0.6 }, { 60, 30, 10, 70, -60, kind = "ruts", c = { 20, 22, 28 }, a = 0.6 },
      { -70, 90, 8, 60, 90, kind = "ruts", c = { 20, 22, 28 }, a = 0.55 }, { 0, 70, 8, 40, 0, kind = "ruts", c = { 20, 22, 28 }, a = 0.5 },
      { -90, 60, 18, 14, 30, kind = "oil", c = { 18, 16, 16 }, a = 0.35 }, { 96, 40, 16, 12, 120, kind = "oil", c = { 18, 16, 16 }, a = 0.3 },
      { 30, 100, 20, 14, 10, kind = "blot", c = { 30, 32, 40 }, a = 0.35 }, { -30, 80, 16, 12, 200, kind = "blot", c = { 30, 32, 40 }, a = 0.3 },
      { 90, -60, 18, 14, 70, kind = "blot", c = { 30, 32, 40 }, a = 0.3 }, { -90, -70, 18, 14, 160, kind = "pebbles", c = { 60, 62, 70 }, a = 0.4 },
    },
    pools = { { 0, -110, 50, c = { 0.6, 0.5, 1.0 }, a = 0.22, when = CAPTIVE }, { 0, -110, 50, c = { 1.0, 0.85, 0.45 }, a = 0.22, when = BROKEN },
      { -110, 80, 30, c = { 1.0, 0.8, 0.5 }, a = 0.2 }, { 90, 60, 30, c = { 1.0, 0.8, 0.5 }, a = 0.2 }, { 0, -10, 40, c = { 0.7, 0.75, 1.0 }, a = 0.16 } },
    dust = { rate = 8, x0 = -150, z0 = -190, x1 = 150, z1 = 150, h = 60, c = { 0.8, 0.85, 1.0 }, a = 0.3, wind = 1 },
    mist = { { 0, -110, 60, y = 0, c = { 0.5, 0.45, 0.9 }, a = 0.14, rise = 5, top = 80, when = CAPTIVE } },
    glows = { { 0, 90, -170, 26, c = { 0.75, 0.85, 1.0 }, a = 0.4, pulse = 3 } },   -- the slit's starlight
    grade = { 0.8, 0.82, 1.0, 0.06, vignette = 0.36 },
  },
  lava = {
    ns = "lq13",
    -- THE CAPTIVE: JIRACHI in VESK's STAR NET under the slit (plus/lava/LavaField: the disc's battle model by reference)
    captives = { { id = "jirachi", species = 409, x = 0, z = -110, y = 30, f = 0, mh = 26, when = CAPTIVE } },
    rigs = { { x = 0, z = -110, r = 26, h = 60, when = CAPTIVE, lit = BROKEN } },
  },
  obstacles = {
    -- the DOME MOTOR VESK's men cut (TYPE PUZZLE ELECTRIC; the loan otherwise)
    { id = "lq13_motor", kind = "type", thing = "generator", x = -60, y = 0, z = 70, f = 0, flag = "lq13.power",
      look = "lq13.motor_look", hint = "lq13.motor_hint", solvedLine = "lq13.motor_solved", doneLook = "lq13.motor_done" },
    -- the catwalk's SWING BRIDGES (they turn with the dome): A on the west catwalk, B on the north catwalk
    { id = "lq13_bridge_a", kind = "gate", x = -131, y = 26, z = -10, f = 0, w = 38, d = 8, look = "lq13.bridge_a_look",
      when = { any = { { flag = "lq13.az_s" }, BEATEN } } },
    { id = "lq13_bridge_b", kind = "gate", x = -84, y = 26, z = -170, f = 90, w = 40, d = 8, look = "lq13.bridge_b_look",
      when = { any = { { flag = "lq13.az_n" }, BEATEN } } },
    { id = "dome_plaque", kind = "sign", x = 50, y = 0, z = 110, f = 0, look = "lq13.plaque", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "lq13_noll", char = 29, x = 70, y = 0, z = 20, f = 0, trainer = "lq13.noll", sight = 60, name = "lq13.noll_name" },
    { id = "lq13_lorn", char = 41, x = -102, y = 26, z = 41, f = 270, trainer = "lq13.lorn", sight = 30, name = "lq13.lorn_name" },   -- (in the bay, looking across the catwalk: play r14 - on the catwalk itself he stood in the way after his battle)
    { id = "lq13_vesk", char = 113, x = 0, y = 26, z = -166, f = 0, talk = "lq13.talk_vesk", name = "lq13.vesk_name", when = { flag = "lq13.vesk_gone", is = false } },
    { id = "lq13_ida2", char = 31, x = 30, y = 0, z = 90, f = 180, talk = "lq13.talk_ida2", name = "e8.ida_name", when = BEATEN },
  },
  triggers = {
    { id = "lq13_dome_in", x = 0, y = 0, z = 104, w = 40, d = 14, script = "lq13.dome_in" },
    { id = "lq13_crank1", x = -145, y = 26, z = 76, w = 8, d = 12, script = "lq13.crank" },   -- (at the wall, off the walk: play r14 - in the lane a walk past turned the dome)
    { id = "lq13_crank2", x = -145, y = 26, z = -60, w = 8, d = 12, script = "lq13.crank" },
    { id = "lq13_bridge_a_at", x = -131, y = 26, z = -32, w = 30, d = 8, script = "lq13.bridge_a", uxHint = false },
    { id = "lq13_vesk_stop", x = -40, y = 26, z = -170, w = 10, d = 34, script = "lq13.talk_vesk", when = { flag = "lq13.beat_vesk", is = false } },
    { id = "lq13_net", x = 0, y = 0, z = -78, w = 40, d = 10, script = "lq13.net" },
    { id = "lq13_aid", x = 90, y = 0, z = 100, w = 12, d = 10, script = "lq13.first_aid" },
  },
  props = {
    -- THE GREAT TELESCOPE on its pier (original), the console desk, the chart table
    { id = "scope", piece = "legends.telescope", x = 0, y = 0, z = -10, f = 0, scale = 1.25 },
    { id = "console1", piece = "legends.relay_rack", x = 60, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "console2", piece = "legends.relay_rack", x = -60, y = 0, z = -100, f = 0, scale = 0.9 },
    { id = "chart_table", piece = "original3.workbench", x = 70, y = 0, z = 70, f = 0, scale = 0.9 },
    { id = "motor_frame", piece = "cipher_lab.generator", x = -86, y = 0, z = 70, f = 90, scale = 0.7 },
    { id = "motor_pipes", piece = "cipher_lab.machine_pipes", x = 130, y = 30, z = 120, f = 270, scale = 0.7, solid = false },
    -- the cranks' wheels on the catwalk (the Stand's wagon wheels by reference)
    { id = "crank1_wheel", piece = "outskirt.wagon_wheel", x = -146, y = 26, z = 76, f = 90, scale = 0.45, solid = false },
    { id = "crank2_wheel", piece = "outskirt.wagon_wheel", x = -146, y = 26, z = -60, f = 90, scale = 0.45, solid = false },
    -- VESK's signals gear on the platform, crates and drums on the floor
    { id = "v_rack", piece = "legends.relay_rack", x = 60, y = 26, z = -176, f = 0, scale = 0.8 },
    { id = "v_cyl", piece = "cipher_lab.steel_cylinders", x = -40, y = 26, z = -180, f = 0, scale = 0.6, solid = false },
    { id = "f_crates", piece = "cipher_lab.metal_crates", x = 90, y = 0, z = -100, f = 0, scale = 0.7 },
    { id = "f_crate", piece = "cipher_lab.metal_crate", x = -90, y = 0, z = -100, f = 20, scale = 0.7 },
    { id = "f_drums", piece = "outskirt.drums_green_pair", x = 96, y = 0, z = -20, f = 0, scale = 0.7 },
    { id = "f_locker", piece = "interiors.bookshelf_desk", x = -90, y = 0, z = -40, f = 90, scale = 0.8 },
    { id = "f_lamp1", piece = "lights.lamp_stand", x = -70, y = 0, z = 110, f = 0 },
    { id = "f_lamp2", piece = "lights.lamp_stand", x = 110, y = 0, z = 70, f = 0 },
    { id = "f_aid", piece = "legends.trail_box", x = 104, y = 0, z = 110, f = 0, scale = 0.9 },
    { id = "w_lamp1", piece = "lights.wall_lamp_round", x = -148, y = 60, z = 0, f = 90, solid = false },
    { id = "w_lamp2", piece = "lights.wall_lamp_round", x = 148, y = 60, z = 0, f = 270, solid = false },
    { id = "w_bar", piece = "lights.red_light_bar", x = 0, y = 96, z = -188, f = 0, solid = false },
    -- legends15 (density): the telescope's base (clamps, cylinders, a lamp stand on the dais), the consoles' chairs and
    -- panels, cable drums and pipe runs along the walls, the vestibule's lockers and crates, the catwalks' railings
    { id = "d_clamp1", piece = "cipher_lab.floor_clamp", x = -26, y = 6, z = -10, f = 90, scale = 0.9, solid = false },
    { id = "d_clamp2", piece = "cipher_lab.floor_clamp", x = 26, y = 6, z = -10, f = 270, scale = 0.9, solid = false },
    { id = "d_clamp3", piece = "cipher_lab.floor_clamp", x = 0, y = 6, z = -38, f = 0, scale = 0.9, solid = false },
    { id = "d_cyl", piece = "cipher_lab.steel_cylinder", x = -36, y = 6, z = 20, f = 0, scale = 0.8, solid = false },
    { id = "d_lamp", piece = "lights.lamp_stand", x = 36, y = 6, z = 22, f = 0, solid = false },
    { id = "d_panel1", piece = "signage.lit_panel", x = -82, y = 0, z = -26, f = 0, solid = false },
    { id = "d_panel2", piece = "signage.lit_panel", x = 82, y = 0, z = -26, f = 0, solid = false },
    { id = "d_chair1", piece = "interiors.office_chair", x = -92, y = 0, z = 2, f = 180, scale = 0.9, solid = false },
    { id = "d_chair2", piece = "interiors.office_chair", x = -70, y = 0, z = 2, f = 180, scale = 0.9, solid = false },
    { id = "d_chair3", piece = "interiors.office_chair", x = 70, y = 0, z = 2, f = 180, scale = 0.9, solid = false },
    { id = "d_chair4", piece = "interiors.office_chair", x = 92, y = 0, z = 2, f = 180, scale = 0.9, solid = false },
    { id = "d_term1", piece = "signage.wall_terminal", x = -148, y = 6, z = -90, f = 90, solid = false },
    { id = "d_term2", piece = "signage.wall_terminal", x = 148, y = 6, z = -90, f = 270, solid = false },
    { id = "d_screen", piece = "signage.screen_green", x = 0, y = 40, z = 148, f = 180, solid = false },
    { id = "d_pipe1", piece = "under.pipe_straight", x = -140, y = 0, z = 40, f = 0, scale = 0.8, solid = false },
    { id = "d_pipe2", piece = "under.pipe_straight", x = 140, y = 0, z = 40, f = 0, scale = 0.8, solid = false },
    { id = "d_duct", piece = "under.duct_corrugated", x = 140, y = 0, z = -110, f = 0, scale = 0.7, solid = false },
    { id = "d_spool1", piece = "outskirt.wagon_wheel", x = 120, y = 0, z = 60, f = 30, scale = 0.6, solid = false },
    { id = "d_spool2", piece = "outskirt.wagon_wheel", x = -120, y = 0, z = -40, f = 70, scale = 0.6, solid = false },
    { id = "d_lock1", piece = "interiors.locker", x = -100, y = 0, z = 110, f = 180 },
    { id = "d_lock2", piece = "interiors.locker", x = -88, y = 0, z = 110, f = 180 },
    { id = "d_chest", piece = "interiors.crate_pair_dark", x = 74, y = 0, z = 126, f = 0, scale = 0.8 },
    { id = "d_crates", piece = "cipher_lab.metal_crates", x = 120, y = 0, z = -60, f = 0, scale = 0.6 },
    { id = "d_barrels", piece = "under.barrels_pair", x = -126, y = 0, z = 0, f = 0, scale = 0.7, solid = false },
    { id = "d_shelf", piece = "interiors.bookshelf_desk", x = 30, y = 0, z = 70, f = 180, scale = 0.7, solid = false },
    { id = "rail_w1", piece = "mp_town2.railing", x = -111, y = 26, z = 80, f = 90, scale = 1.0, solid = false },
    { id = "rail_w2", piece = "mp_town2.railing", x = -111, y = 26, z = 52, f = 90, scale = 1.0, solid = false },
    { id = "rail_w3", piece = "mp_town2.railing", x = -111, y = 26, z = 24, f = 90, scale = 1.0, solid = false },
    { id = "rail_w4", piece = "mp_town2.railing", x = -111, y = 26, z = -4, f = 90, scale = 1.0, solid = false },
    { id = "rail_w5", piece = "mp_town2.railing", x = -111, y = 26, z = -32, f = 90, scale = 1.0, solid = false },
    { id = "rail_w6", piece = "mp_town2.railing", x = -111, y = 26, z = -60, f = 90, scale = 1.0, solid = false },
    { id = "rail_w7", piece = "mp_town2.railing", x = -111, y = 26, z = -88, f = 90, scale = 1.0, solid = false },
    { id = "rail_w8", piece = "mp_town2.railing", x = -111, y = 26, z = -116, f = 90, scale = 1.0, solid = false },
    -- polishD (removed) { id = "rail_w9", piece = "mp_town2.railing", x = -111, y = 26, z = -144, f = 90, scale = 1.0, solid = false },
    { id = "rail_e1", piece = "mp_town2.railing", x = 111, y = 26, z = 80, f = 270, scale = 1.0, solid = false },
    { id = "rail_e2", piece = "mp_town2.railing", x = 111, y = 26, z = 52, f = 270, scale = 1.0, solid = false },
    { id = "rail_e3", piece = "mp_town2.railing", x = 111, y = 26, z = 24, f = 270, scale = 1.0, solid = false },
    { id = "rail_e4", piece = "mp_town2.railing", x = 111, y = 26, z = -4, f = 270, scale = 1.0, solid = false },
    { id = "rail_e5", piece = "mp_town2.railing", x = 111, y = 26, z = -32, f = 270, scale = 1.0, solid = false },
    { id = "rail_e6", piece = "mp_town2.railing", x = 111, y = 26, z = -60, f = 270, scale = 1.0, solid = false },
    { id = "rail_e7", piece = "mp_town2.railing", x = 111, y = 26, z = -88, f = 270, scale = 1.0, solid = false },
    { id = "rail_e8", piece = "mp_town2.railing", x = 111, y = 26, z = -116, f = 270, scale = 1.0, solid = false },
    -- polishD (removed) { id = "rail_e9", piece = "mp_town2.railing", x = 111, y = 26, z = -144, f = 270, scale = 1.0, solid = false },
    -- polishD (removed) { id = "rail_n1", piece = "mp_town2.railing", x = -98, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    { id = "pD2_rail_nw", piece = "mp_town2.railing", x = -95, y = 26, z = -129, f = 45, solid = false }, -- polishD2: the chamfer's railings
    { id = "pD2_rail_ne", piece = "mp_town2.railing", x = 95, y = 26, z = -129, f = 315, solid = false }, -- polishD2
    { id = "rail_n2", piece = "mp_town2.railing", x = -70, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    { id = "rail_n3", piece = "mp_town2.railing", x = -42, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    { id = "rail_n4", piece = "mp_town2.railing", x = -14, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    { id = "rail_n5", piece = "mp_town2.railing", x = 14, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    { id = "rail_n6", piece = "mp_town2.railing", x = 42, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    { id = "rail_n7", piece = "mp_town2.railing", x = 70, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
    -- polishD (removed) { id = "rail_n8", piece = "mp_town2.railing", x = 98, y = 26, z = -149, f = 0, scale = 1.0, solid = false },
  },
  doors = {
    { id = "dome_out", x = 0, y = 0, z = 142, r = 10, to = { room = "plus:e8_grounds", entry = 3 } },
  },
  finds = {
    { id = "lq13_find_east", x = 131, y = 26, z = -40, item = 19, n = 1 },                 -- FULL RESTORE on the east catwalk
    { id = "lq13_find_floor", x = -70, y = 0, z = -122, item = 25, n = 1, hidden = true }, -- MAX REVIVE behind the crates (hidden) -- polishD
  },
}
