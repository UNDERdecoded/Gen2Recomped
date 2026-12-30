-- COLOSSEUM+ DISC HUNT round 1 room "plus:annex_dock": THE GLASS ANNEX - the ANNEX LANDING (COLOSSEUM_PLUS.md 9 #33,
-- side quest "The Annex Line", quests/dh1.lua). A NEW layout (hm/HmGround canyon) on top of a desert mesa east of
-- Realgam, ASSEMBLED in the ORRE LOOK BY REFERENCE: Realgam's sand and marble (D4_out_2 textures), the dome ENTRANCE
-- PLAZA with its statue fountains, urn lamps and posts, the TUBE HUB dome and the GLASS TUBES running off to the horizon
-- (catalog realgam2, cut at run time), Realgam's sphere tank and columns; the UFO is the Under's own saucer (M4_out row 16,
-- polish6; was the M4_out set-8 platform) on its hover clip (plus/dischunt/DiscSets: it lands with Wes aboard, Ride9's rule).
-- Ways: entry 1 = the pad (the UFO's step-off point), entry 2 = out of the dome (from the slider hall).
local SAND = { room = "D4_out_2", mat = 38, px = { 0, 0, 512, 512 }, tile = 90 }
local MARBLE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local CHECK = { room = "D4_out_2", mat = 14, px = { 0, 0, 256, 256 }, tile = 40 }
local TRIM = { room = "D4_out_2", mat = 10, px = { 0, 0, 256, 96 }, tile = 40 }
local room = {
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
  -- the UFO (polish6, user 2026-12-18: the game's own DISC SAUCER, not a freight platform): the Under's saucer (M4_out
  -- character row 16, its model and hover clip by reference; plus/dischunt/DiscSets `row`) lands on the pad with Wes
  -- (var dh1.ufo = 1, the A-DISK's route) and flies him back to its centre station in the Under (= 2); idle it hovers
  -- over the pad, its deck (joint 1, where Wes stands) a step above it
  discSets = {
    { id = "dh1_ufo_dock", room = "M4_out", row = 16, x = 0, y = 6, z = 156, f = 0, mode = "ride",
      ride = { var = "dh1.ufo", joint = 1, rest = { 1, 0 }, idleLoop = true,
        arrive = { value = 1, clip = 1, from = { 0, 260, 320, 3.2 }, sound = 0x49d },
        depart = { value = 2, clip = 1, fly = { 0, 260, 320, 3.0 }, sound = 0x49d },
        step = { 0, 120 } } },
  },
  doors = {
    { id = "to_slides", x = 0, y = 0, z = -152, r = 10, to = { room = "plus:annex_slides", entry = 1 } },
  },
  triggers = {
    { id = "pad", x = 0, y = 0, z = 156, w = 18, d = 12, script = "dh1.board_dock" },
  },
  obstacles = {
    { id = "dock_sign", kind = "sign", x = 76, y = 0, z = 124, f = 0, look = "dh1.sign_dock", piece = "labkit.sign_dock" }, -- cpmodel3: a steel DOCK board (was the wooden village sign), same spot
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

-- polish5 (COLOSSEUM_PLUS.md 17.22; coordinator: "the Annex = open flat floors with few pieces and a flat sand plain at the
-- landing"): the landing as a MESA PAD in Realgam's own look BY REFERENCE (D4_out_2: the plaza's white stone tiles, the
-- checker, the carved marble wall band, the landing target, the canyon panorama) - a low marble parapet with coping and
-- piers round the mesa's edge, the canyon far below and beyond it (panorama panels), a carpeted walk from the pad to the
-- dome between lamp piers, the pad a framed checker deck with the target ring, the UFO's service machinery beside it,
-- sand blown in at the corners, warm lamp light. Collision unchanged (the parapet stands on the room's own perimeter).
do
  local D4 = function(mat, px, tile, extra) local r = { room = "D4_out_2", mat = mat, px = px, tile = tile }; for k, v in pairs(extra or {}) do r[k] = v end; return r end
  local g = room.ground
  g.wallH = 12                                   -- the mesa's parapet (was a 40 u canyon wall hiding the drop)
  g.dress = { floor = D4(17, { 0, 0, 256, 256 }, 64), wall = D4(39, { 0, 0, 512, 256 }, 48), trim = D4(10, { 0, 0, 256, 128 }, 32),
    plate = CHECK, band = D4(10, { 0, 0, 256, 128 }, 32) }
  g.clear = { 0.6, 0.7, 0.84 }
  g.light = { amb = { 0.66, 0.63, 0.58 }, inf = { { 0.35, 0.8, 0.45, 0.86, 0.8, 0.7 } },
    pts = { { -56, 30, -20, 1.0, 0.86, 0.62 }, { 56, 30, -20, 1.0, 0.86, 0.62 }, { -56, 30, 70, 1.0, 0.86, 0.62 }, { 56, 30, 70, 1.0, 0.86, 0.62 },
      { -170, 24, 150, 0.7, 0.85, 1.0 } } }
  g.polish = {
    surfaces = { sand = SAND },
    patches = {
      { x = -228, z = 200, r = 46, s = "sand", tint = { 236, 214, 172 } }, { x = 230, z = 190, r = 40, s = "sand", tint = { 230, 208, 168 } },
      { x = -232, z = -40, r = 34, s = "sand", tint = { 236, 214, 172 } }, { x = 236, z = -90, r = 38, s = "sand", tint = { 230, 208, 168 } },
      { x = -120, z = -226, r = 30, s = "sand", tint = { 236, 214, 172 } }, { x = 140, z = -222, r = 28, s = "sand", tint = { 230, 208, 168 } },
    },
    hall = {
      surfaces = { sand = SAND, check = CHECK, target = D4(44, { 0, 0, 128, 128 }, 60), vista = D4(45, { 0, 0, 256, 128 }, 700), cliff = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 70 }, canyon_floor = { room = "D4_out_2", mat = 38, px = { 0, 0, 512, 512 }, tile = 260 },
        pier = D4(16, { 0, 0, 512, 256 }, 40), carpet = D4(78, { 0, 0, 128, 64 }, 40), panel = D4(62, { 0, 0, 64, 128 }, 18),
        glass = D4(51, { 0, 128, 256, 128 }, 40) },
      skirting = { h = 3, d = 1.5, s = "trim" },
      cornice = { h = 3, d = 3.5, s = "trim" },
      pilasters = { every = 52, w = 7, d = 3, s = "pier", cap = { h = 3, d = 2, s = "trim" } },
      -- lamp piers along the walk, the pad's corner bollards, the tall glass-panelled piers by the dome's steps
      posts = {
        { x = -56, z = -20, w = 7, h = 30, s = "pier", base = "trim", cap = "trim" }, { x = 56, z = -20, w = 7, h = 30, s = "pier", base = "trim", cap = "trim" },
        { x = -56, z = 70, w = 7, h = 30, s = "pier", base = "trim", cap = "trim" }, { x = 56, z = 70, w = 7, h = 30, s = "pier", base = "trim", cap = "trim" },
        { x = -44, z = 108, w = 4, h = 8, s = "trim" }, { x = 44, z = 108, w = 4, h = 8, s = "trim" }, { x = -44, z = 200, w = 4, h = 8, s = "trim" }, { x = 44, z = 200, w = 4, h = 8, s = "trim" },
        { x = -96, z = -150, w = 10, h = 44, s = "glass", base = "trim", cap = "trim" }, { x = 96, z = -150, w = 10, h = 44, s = "glass", base = "trim", cap = "trim" },
      },
      beams = { { -56, -20, 56, -20, 34, 3, 3, s = "trim" }, { -56, 70, 56, 70, 34, 3, 3, s = "trim" } },
      boxes = {
        -- the canyon beyond the mesa (Realgam's own panorama, far off and low: the mesa stands high over it)
        { -1600, -420, -1160, 1600, 160, -1150, "vista" }, { 1150, -420, -1160, 1160, 160, 1000, "vista" }, { -1160, -420, -1160, -1150, 160, 1000, "vista" },
        -- the mesa's own cliff (Pyrite's red canyon rock) under its south and side edges (the default camera looks over the south edge)
        { -420, -380, 240, 420, 0, 266, "cliff" }, { 284, -380, -320, 298, 0, 266, "cliff" }, { -298, -380, -320, -284, 0, 266, "cliff" },
        -- and the canyon floor far below it (hazed by the day's fog)
        { -1600, -392, -1200, 1600, -380, 1500, "canyon_floor" },
      },
      floor = {
        inlays = {
          { -26, -94, 26, 104, s = "carpet", tile = 52, tint = { 236, 226, 226 }, frame = { w = 3, h = 0.8, s = "trim" } },
          { -110, -190, 110, -120, s = "check", tile = 40, frame = { w = 3, h = 0.8, s = "trim" } },
          { -230, 120, -120, 210, s = "check", tile = 40, tint = { 214, 214, 214 }, frame = { w = 2.5, h = 0.8, s = "trim" } },
        },
        grates = { { 104, 172, 144, 206, s = "trim", axis = "x", every = 5 }, { -236, 10, -196, 56, s = "trim", axis = "z", every = 5 } },
        medallions = { { 0, 152, 30, y = 0.6, s = "target", ring = { w = 3, h = 1.2, s = "trim" } } },
        nosing = { s = "trim", h = 1.6, d = 2 },
        ao = { w = 14, a = 0.4 },
      },
      rim = { w = 140, s = "wall", tint = { 214, 206, 196 } },
    },
  }
  local P = room.props
  local function add(id, piece, x, z, f, extra) local e = { id = id, piece = piece, x = x, y = 0, z = z, f = f or 0 }; for k, v in pairs(extra or {}) do e[k] = v end; P[#P + 1] = e end
  -- the UFO's service machinery (west of the pad) and a fuel line, lamps on the walk's piers
  add("p5_gen", "cipher_lab.generator", -186, 150, 90)
  add("p5_pipes", "cipher_lab.machine_pipes", -200, 196, 0)
  add("p5_tank", "original2.roof_tank", -214, 96, 0)
  add("p5_pipe_u", "pyrite.pipe_u", -150, 206, 0, { solid = false })
  add("p5_vent_a", "cipher_lab.floor_vent", 176, 180, 0, { solid = false })
  add("p5_cyl_b", "cipher_lab.steel_cylinders", 210, 140, 0)
  add("p5_crates_b", "cipher_lab.metal_crates", 200, 60, 340)
  add("p5_lamp_a", "lights.glass_lamp", -56, -20, 0, { y = 30, solid = false })
  add("p5_lamp_b", "lights.glass_lamp", 56, -20, 0, { y = 30, solid = false })
  add("p5_lamp_c", "lights.glass_lamp", -56, 70, 0, { y = 30, solid = false })
  add("p5_lamp_d", "lights.glass_lamp", 56, 70, 0, { y = 30, solid = false })
  add("p5_fount_w", "realgam2.statue_fountain", -170, -90, 0)
  add("p5_fount_e", "realgam2.statue_fountain", 170, -90, 0)
  -- warm lamp heads and the target's guide lights (LegendLook glows)
  room.look = { glows = {
    { -56, 34, -20, 9, c = { 1.0, 0.88, 0.6 }, a = 0.45 }, { 56, 34, -20, 9, c = { 1.0, 0.88, 0.6 }, a = 0.45 },
    { -56, 34, 70, 9, c = { 1.0, 0.88, 0.6 }, a = 0.45 }, { 56, 34, 70, 9, c = { 1.0, 0.88, 0.6 }, a = 0.45 },
    { -44, 9, 108, 4, c = { 0.5, 0.85, 1.0 }, a = 0.6, pulse = 5 }, { 44, 9, 108, 4, c = { 0.5, 0.85, 1.0 }, a = 0.6, pulse = 5 },
    { -44, 9, 200, 4, c = { 0.5, 0.85, 1.0 }, a = 0.6, pulse = 5 }, { 44, 9, 200, 4, c = { 0.5, 0.85, 1.0 }, a = 0.6, pulse = 5 },
  } }
end
return room
