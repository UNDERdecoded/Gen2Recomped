-- COLOSSEUM+ DISC HUNT round 1 room "plus:annex_dock": THE GLASS ANNEX - the ANNEX LANDING (COLOSSEUM_PLUS.md 9 #33,
-- side quest "The Annex Line", quests/dh1.lua). A NEW layout (hm/HmGround canyon) on top of a desert mesa east of
-- Realgam, ASSEMBLED in the ORRE LOOK BY REFERENCE: Realgam's sand and marble (D4_out_2 textures), the dome ENTRANCE
-- PLAZA with its statue fountains, urn lamps and posts, the TUBE HUB dome and the GLASS TUBES running off to the horizon
-- (catalog realgam2, cut at run time), Realgam's sphere tank and columns; the freight UFO is the disc's own UFO platform
-- (M4_out set 8) with its lift-off / landing clips (plus/dischunt/DiscSets: it lands with Wes aboard, Ride9's rider rule).
-- Ways: entry 1 = the pad (the UFO's step-off point), entry 2 = out of the dome (from the slider hall).
local SAND = { room = "D4_out_2", mat = 38, px = { 0, 0, 512, 512 }, tile = 90 }
local MARBLE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local CHECK = { room = "D4_out_2", mat = 14, px = { 0, 0, 256, 256 }, tile = 40 }
local TRIM = { room = "D4_out_2", mat = 10, px = { 0, 0, 256, 96 }, tile = 40 }
return {
  kind = "room",
  id = "plus:annex_dock",
  base = "M1_houseA_1F",
  title = "ANNEX LANDING",
  -- 1 = the pad (south); 2 = in front of the dome's door
  entries = { { 0, 0, 150, 180 }, { 0, 0, -126, 0 } },
  ground = {
    kind = "canyon", x0 = -260, z0 = -300, x1 = 260, z1 = 240, wallH = 40,
    blocks = { { -260, 220, 260, 240 } },
    dress = { floor = SAND, wall = MARBLE, trim = TRIM, plate = CHECK },
    walls = {
      { -260, -300, -40, -230, 30 }, { 40, -300, 260, -230, 30 },   -- the mesa's back rim either side of the dome
    },
    plates = {
      { -36, 116, 36, 188, 0.6 },     -- the landing pad
    },
    clear = { 0.62, 0.7, 0.82 },
    light = { amb = { 0.62, 0.6, 0.56 }, inf = { { 0.35, 0.8, 0.45, 0.78, 0.74, 0.66 } },
      pts = { { -60, 30, -60, 0.9, 0.85, 0.7 }, { 60, 30, -60, 0.9, 0.85, 0.7 } } },
  },
  -- the freight UFO (the disc's own platform and clips): lands here with Wes (var dh1.ufo = 1), flies him back (= 2)
  discSets = {
    { id = "dh1_ufo_dock", room = "M4_out", set = 8, x = 0, y = 0, z = 156, f = 0, mode = "ride",
      ride = { var = "dh1.ufo", joint = 1, deck = 2, rest = { 4, 69 },
        arrive = { value = 1, clip = 4, from = { 0, 240, 320, 3.2 } },
        depart = { value = 2, clip = 3, fly = { 0, 240, 320, 3.0 } },
        step = { 0, 120 } } },
  },
  doors = {
    { id = "to_slides", x = 0, y = 0, z = -152, r = 10, to = { room = "plus:annex_slides", entry = 1 } },
  },
  triggers = {
    { id = "pad", x = 0, y = 0, z = 156, w = 18, d = 12, script = "dh1.board_dock" },
  },
  obstacles = {
    { id = "dock_sign", kind = "sign", x = 76, y = 0, z = 124, f = 0, look = "dh1.sign_dock", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "dh1_guard", char = 30, x = 30, y = 0, z = -60, f = 270, trainer = "dh1.guard", sight = 50, name = "dh1.guard_name" },
  },
  props = {
    -- the dome and its plaza (the plaza's own south steps face the pad)
    { id = "hub", piece = "realgam2.tube_hub", x = 0, y = 0, z = -200, f = 0 },
    { id = "plaza", piece = "realgam2.dome_plaza", x = 0, y = 0, z = -100, f = 0, solid = false },
    -- the glass tubes from the hub to the horizon (east, west, north)
    { id = "tube_e", piece = "realgam2.tube_run", x = 402, y = 0, z = -200, f = 0, solid = false },
    { id = "tube_w", piece = "realgam2.tube_run", x = -402, y = 0, z = -200, f = 180, solid = false },
    { id = "tube_n", piece = "realgam2.tube_run", x = 0, y = 0, z = -602, f = 90, solid = false },
    { id = "hub_far", piece = "realgam.dome_pod", x = 760, y = 0, z = -200, f = 0, solid = false },
    { id = "hub_far_w", piece = "realgam.dome_pod", x = -760, y = 0, z = -200, f = 0, solid = false },
    -- the landing's edge: urn lamps, posts, the sphere tank and a column at the mesa rim
    { id = "urn_1", piece = "realgam2.urn_lamp", x = -50, y = 0, z = 112, f = 0 },
    { id = "urn_2", piece = "realgam2.urn_lamp", x = 50, y = 0, z = 112, f = 0 },
    { id = "urn_3", piece = "realgam2.urn_lamp", x = -50, y = 0, z = 196, f = 0 },
    { id = "urn_4", piece = "realgam2.urn_lamp", x = 50, y = 0, z = 196, f = 0 },
    { id = "post_1", piece = "realgam2.plaza_post", x = -24, y = 0, z = 40, f = 0 },
    { id = "post_2", piece = "realgam2.plaza_post", x = 24, y = 0, z = 40, f = 0 },
    { id = "post_3", piece = "realgam2.plaza_post", x = -24, y = 0, z = 80, f = 0 },
    { id = "post_4", piece = "realgam2.plaza_post", x = 24, y = 0, z = 80, f = 0 },
    { id = "tank", piece = "realgam.sphere_tank", x = 190, y = 0, z = -170, f = 0, scale = 0.5 },
    { id = "col_w", piece = "realgam.tower_column", x = -190, y = 0, z = -180, f = 0, scale = 0.35 },
    { id = "glass_e", piece = "realgam.glass_column", x = 150, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "glass_w", piece = "realgam.glass_column", x = -150, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "pod_e", piece = "realgam.dome_pod", x = 170, y = 0, z = 140, f = 0, scale = 0.7 },
    { id = "crates", piece = "cipher_lab.metal_crates", x = -140, y = 0, z = 150, f = 20 },
    { id = "cyl", piece = "cipher_lab.steel_cylinders", x = -120, y = 0, z = 190, f = 0 },
  },
}
