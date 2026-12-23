-- COLOSSEUM+ KYOGRE round 2 room "plus:lq05_cage": THE PRESSURE DOME - THE CAGE HALL (LQ05; COLOSSEUM_PLUS.md 27.9). The
-- dome's heart: a RING GALLERY (24) round a sunken PIT (0) where KYOGRE lies in the PRESSURE CAGE - violet feed lines
-- squeezing its heart into Shadow conversion (plus/ocean/OceanField captives: the disc's battle model by reference, its
-- breath pressed in beats while the cage runs). The third PRESSURE LENS is the cage's CROWN: only a RADIANT POKeMON standing
-- re-tunes it (the takeover's last step: every line in the dome turns gold, the squeeze stops). CAPTAIN ONDRA waits on the
-- gallery's north end; after her, the CROWN is where a knocked-out KYOGRE is clamped back (3.7) or its SEALED HEART is
-- opened (3 RADIANT). The east service lock leads back up to the trench once LQ05 is done.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local PANEL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local CAPTIVE = { any = { { flag = "lq05.beat_ondra", is = false }, { all = { { flag = "lq05.kyogre_ko" }, { flag = "lq05.resnag_done", is = false } } } } }
local SQUEEZE = { flag = "lq05.takeover", is = false }
local GOLD = { flag = "lq05.takeover" }
return {
  kind = "room",
  id = "plus:lq05_cage",
  base = "M1_houseA_1F",
  title = "CAGE HALL",
  -- 1 = in from the pump spine (the gallery's south end); 2 = (LQ05 done) the service lock back from the trench
  entries = { { 0, 24, 236, 180 }, { 206, 24, -20, 270 } },
  ground = { portalsE = { { x = 250, z = -20, y = 24, w = 18, h = 25, face = 270, kind = "steel", depth = 12 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -250, z0 = -260, x1 = 250, z1 = 260,
    wallH = -2,
    dress = { floor = FLOOR, wall = PANEL, trim = PANEL, plate = LPLATE },
    clear = { 0.03, 0.03, 0.06 },
    light = { amb = { 0.3, 0.3, 0.4 }, inf = { { 0.2, 0.9, 0.3, 0.4, 0.38, 0.52 } },
      pts = { { 0, 90, -40, 0.7, 0.35, 1.0, k = { 1, 0.003, 0.00005 } }, { -150, 60, -40, 0.5, 0.5, 0.7, k = { 1, 0.004, 0.0001 } },
        { 150, 60, -40, 0.5, 0.5, 0.7, k = { 1, 0.004, 0.0001 } }, { 0, 60, 180, 0.5, 0.6, 0.7, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        { "disc", 0, -40, 214, h = 24 },                                    -- THE RING GALLERY
        { "disc", 0, -40, 118, h = 0 },                                     -- THE PIT (the cage stands in it)
        { "path", h = 24, w = 40, pts = { { 0, 170 }, { 0, 256 } } },       -- the way in from the spine
        { "path", h = 24, w = 34, pts = { { 200, -20 }, { 246, -20 } } },  -- the service lock (east)
        { "cut", -150, -190, 22 }, { "cut", 150, -190, 22 }, { "cut", -196, 60, 18 }, { "cut", 196, 60, 18 },  -- the dome's ribs
        { "cut", -196, -140, 16 }, { "cut", 196, -140, 16 }, { "cut", 0, -246, 16 }, -- polishE3 (shape standard 23): more ribs - the ring no longer reads as one round box
      },
      ramps = { { -22, 64, 22, 104, 0, 24, axis = "z" } },                  -- the stair down into the pit (south)
      face = { h = 180, noLip = true, over = 30, open = false, back = 30, amp = 6, scale = 34, low = 26, lowCrown = 60, tile = 34, tex = PANEL, crownTex = LPLATE,
        tint = { 186, 190, 206 }, topDark = 0.6, seed = 53 },
      ledge = { amp = 1.5, tex = LPLATE, tint = { 196, 200, 214 } },
    },
    captives = { { id = "kyogre", species = 404, x = 0, y = -24, z = -46, f = 0, mh = 52, when = CAPTIVE, squeeze = SQUEEZE } },
    -- the service lock stays shut until LQ05 is done (the way in is the spine)
    locks = { { id = "service", x0 = 214, z0 = -40, x1 = 248, z1 = 0, open = { flag = "lq05.done" }, line = "service_shut" } },
    glows = {
      -- the cage's feed lines: violet while it squeezes, gold after the takeover
      { -60, 70, -46, 12, c = { 0.75, 0.3, 1.0 }, pulse = 3, when = SQUEEZE }, { 60, 70, -46, 12, c = { 0.75, 0.3, 1.0 }, pulse = 3, when = SQUEEZE },
      { 0, 70, -106, 12, c = { 0.75, 0.3, 1.0 }, pulse = 3, when = SQUEEZE }, { 0, 70, 14, 12, c = { 0.75, 0.3, 1.0 }, pulse = 3, when = SQUEEZE },
      { -60, 70, -46, 12, c = { 1.0, 0.85, 0.35 }, when = GOLD }, { 60, 70, -46, 12, c = { 1.0, 0.85, 0.35 }, when = GOLD },
      { 0, 70, -106, 12, c = { 1.0, 0.85, 0.35 }, when = GOLD }, { 0, 70, 14, 12, c = { 1.0, 0.85, 0.35 }, when = GOLD },
      -- THE CROWN (the third lens) over the cage
      { 0, 110, -46, 20, c = { 0.7, 0.3, 1.0 }, pulse = 2, when = { flag = "lq05.lens3", is = false } }, { 0, 110, -46, 22, c = { 1.0, 0.9, 0.45 }, when = { flag = "lq05.lens3" } },
    },
  },
  look = { cam = { dist = 280, pitch = 0.84 } },
  obstacles = {},
  npcs = {
    { id = "lq05_ondra", char = 24, x = 0, y = 24, z = -210, f = 0, talk = "lq05.talk_ondra", name = "lq05.ondra_name", when = { flag = "lq05.ondra_gone", is = false } },
  },
  triggers = {
    { id = "lq05_cage_in", x = 0, y = 24, z = 230, w = 50, d = 14, h = 30, script = "lq05.arrive_cage", when = { flag = "lq05.seen_cage", is = false } },
    { id = "lq05_aid5", x = 40, y = 24, z = 150, w = 18, d = 12, h = 30, script = "lq05.first_aid" },  -- the guards' locker by the door (a rest before ONDRA)
    { id = "lq05_lens3", x = 0, y = 0, z = 30, w = 30, d = 14, h = 30, script = "lq05.lens3" },
    { id = "lq05_crown", x = 0, y = 0, z = 14, w = 70, d = 14, h = 30, script = "lq05.crown", when = { flag = "lq05.beat_ondra" } },
    { id = "lq05_end", x = 0, y = 24, z = 150, w = 70, d = 14, h = 30, script = "lq05.end_beat", when = { all = { { flag = "lq05.beat_ondra" }, { flag = "lq05.done", is = false } } } },
  },
  props = {
    { id = "pe2_d1_1", piece = "cipher_lab.generator", x = -51, y = 24, z = 99, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "cipher_lab.steel_cylinders", x = -35, y = 24, z = 105, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "signage.screen_green", x = -65, y = 24, z = 103, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "cipher_lab.generator", x = 98, y = 24, z = 72, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "cipher_lab.steel_cylinders", x = 114, y = 24, z = 78, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "signage.screen_green", x = 84, y = 24, z = 76, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    -- THE PRESSURE CAGE: posts and clamps round the pit's middle, the crown's frame overhead
    { id = "c_post1", piece = "cipher_lab.pipe_post_a", x = -60, y = 0, z = -46, f = 0, scale = 1.6 },
    { id = "c_post2", piece = "cipher_lab.pipe_post_a", x = 60, y = 0, z = -46, f = 0, scale = 1.6 },
    { id = "c_post3", piece = "cipher_lab.pipe_post_b", x = 0, y = 0, z = -106, f = 0, scale = 1.6 },
    { id = "c_post4", piece = "cipher_lab.pipe_post_b", x = -42, y = 0, z = 0, f = 0, scale = 1.4 },
    { id = "c_post5", piece = "cipher_lab.pipe_post_b", x = 42, y = 0, z = 0, f = 0, scale = 1.4 },
    { id = "c_clamp1", piece = "cipher_lab.floor_clamp", x = -58, y = 0, z = -94, f = 0, solid = false },
    { id = "c_clamp2", piece = "cipher_lab.floor_clamp", x = 58, y = 0, z = -94, f = 0, solid = false },
    { id = "c_fan", piece = "cipher_lab.fan_frame", x = 0, y = 92, z = -46, f = 0, solid = false, scale = 1.5 },
    { id = "g_gen1", piece = "cipher_lab.generator", x = -170, y = 24, z = -100, f = 90 },
    { id = "g_gen2", piece = "cipher_lab.generator", x = 170, y = 24, z = -100, f = 270 },
    { id = "g_cyl1", piece = "cipher_lab.steel_cylinders", x = -150, y = 24, z = 120, f = 45 },
    { id = "g_cyl2", piece = "cipher_lab.steel_cylinders", x = 150, y = 24, z = 120, f = 315 },
    { id = "g_term1", piece = "signage.screen_green", x = -60, y = 24, z = -236, f = 0 },
    { id = "g_term2", piece = "signage.screen_green", x = 60, y = 24, z = -236, f = 0 },
    { id = "g_locker", piece = "interiors.locker", x = 58, y = 24, z = 150, f = 270 },
    { id = "g_tube1", piece = "lights.tube_light_b", x = -100, y = 24, z = 150, f = 0, solid = false },
    { id = "g_tube2", piece = "lights.tube_light_b", x = 100, y = 24, z = 150, f = 0, solid = false },
    { id = "g_vent1", piece = "cipher_lab.floor_vent", x = -190, y = 24, z = -10, f = 0, solid = false },
    { id = "g_vent2", piece = "cipher_lab.floor_vent", x = 190, y = 24, z = -60, f = 0, solid = false },
    -- polishwrap1: the RING GALLERY's outer wall dressed (POLISH E's leftover "sparse outside the puzzle space"): the dome's
    -- pressure plant in clusters against the wall - a PRESSURE TANK with its valve and duct (west), pipe manifolds (south-west /
    -- south-east), the crew's crate stacks (north-west), a relay rack with its terminal (north-east); the ring stays a 55 u walk
    { id = "pw1_tank_w", piece = "realgam.sphere_tank", x = -192, y = 24, z = -40, f = 90, scale = 0.16 },
    { id = "pw1_valve_w", piece = "legends2.vent_valve", x = -182, y = 24, z = -12, f = 90 },
    { id = "pw1_duct_w", piece = "cipher_lab.duct_block", x = -186, y = 24, z = -68, f = 90 },
    { id = "pw1_pipes_sw", piece = "cipher_lab.machine_pipes", x = -168, y = 24, z = 42, f = 60 },
    { id = "pw1_post_sw", piece = "cipher_lab.pipe_post_a", x = -146, y = 24, z = 72, f = 0 },
    { id = "pw1_crates_nw", piece = "cipher_lab.metal_crates", x = -112, y = 24, z = -196, f = 20 },
    { id = "pw1_tower_nw", piece = "interiors.crate_tower", x = -88, y = 24, z = -212, f = 0, scale = 0.8 },
    { id = "pw1_rack_ne", piece = "legends.relay_rack", x = 110, y = 24, z = -200, f = 340 },
    { id = "pw1_term_ne", piece = "signage.wall_terminal", x = 90, y = 24, z = -216, f = 0 },
    { id = "pw1_pipes_se", piece = "cipher_lab.machine_pipes", x = 168, y = 24, z = 42, f = 300 },
    { id = "pw1_post_se", piece = "cipher_lab.pipe_post_b", x = 146, y = 24, z = 72, f = 0 },
  },
  doors = {
    { id = "to_spine", x = 0, y = 24, z = 256, r = 12, to = { room = "plus:lq05_spine", entry = 2 } },
    { id = "to_trench", x = 244, y = 24, z = -20, r = 12, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 240, y = 24, z = -20, f = 270 }, to = { room = "plus:lq05_trench", entry = 3 } }, -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
