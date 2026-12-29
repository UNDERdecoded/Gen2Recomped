-- COLOSSEUM+ DISC HUNT round 1 room "plus:annex_lab": THE GLASS ANNEX - the ANNEX LAB (COLOSSEUM_PLUS.md 9 #33,
-- quests/dh1.lua). A NEW interior (hm/HmGround hall, south side low and open), ASSEMBLED in the Cipher lab's own look BY
-- REFERENCE (D1_labo_B1's white panels, as gym 7), with the disc's lab machines: lab pods (catalog realgam2) and, through
-- plus/dischunt/DiscSets, the lab's ANIMATED sets - the glass cylinder doors (D1_labo_B1 set 8) and the dome's pistons
-- (D4_dome_9 set 9) as DIRECTOR ORMAND's calibration RIG, terminals with live screens (D1_garage_1F set 3, D2_pc_1F set
-- 4), a dome door (D4_dome_9 set 8) - and the TUBE LIFT (D4_tower_1F_1 set 3) rising out of the floor with Wes.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local RIG_ON = { flag = "dh1.done", is = false }
local room = {
  kind = "room",
  id = "plus:annex_lab",
  base = "M1_houseA_1F",
  title = "ANNEX LAB",
  -- 1 = out of the tube lift (south-west)
  entries = { { -100, 0, 92, 180 } },
  ground = {
    kind = "hall", x0 = -150, z0 = -180, x1 = 150, z1 = 180,
    wallH = 100,
    south = { h = 9, gaps = {}, porch = 0 },
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -150, -60, -90, -54, 20 }, { 90, -60, 150, -54, 20 },   -- the rig bay's low partitions
    },
    plates = {
      { -50, -170, 50, -90, 0.6 },     -- the rig's floor
      { -124, 70, -76, 140, 0.6 },     -- the tube lift's landing
    },
    clear = { 0.05, 0.06, 0.08 },
    light = { amb = { 0.55, 0.6, 0.66 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.64, 0.7 } },
      pts = { { 0, 50, -130, 0.6, 0.85, 1.0 }, { -100, 50, 100, 0.85, 0.9, 1.0 }, { 100, 50, 60, 0.85, 0.9, 1.0 } } },
  },
  discSets = {
    -- the TUBE LIFT, its tube sunk 40 u: the capsule rises flush with the floor (dh1.tube = 1) or sinks with Wes (= 2)
    { id = "dh1_tube_lab", room = "D4_tower_1F_1", set = 3, x = -100, y = -40, z = 120, f = 0, mode = "ride",
      ride = { var = "dh1.tube", joint = 2, deck = 0, rest = { 3, 68 },
        arrive = { value = 1, clip = 3, from = { 0, -160, 0, 1.4 } },
        depart = { value = 2, clip = 4, fly = { 0, -160, 0, 1.4 } },
        step = { -100, 92 } } },
    -- the calibration RIG: the lab's glass cylinder doors cycling, the dome's pistons pumping (until it is shut down)
    { id = "rig_glass", room = "D1_labo_B1", set = 8, x = 0, y = 0, z = -150, f = 0, mode = "loop", clip = 2, when = RIG_ON },
    { id = "rig_glass_off", room = "D1_labo_B1", set = 8, x = 0, y = 0, z = -150, f = 0, mode = "still", clip = 1, frame = 0, when = { flag = "dh1.done" } },
    { id = "rig_pistons", room = "D4_dome_9", set = 9, x = 0, y = 26, z = -150, f = 0, mode = "loop", clip = 1, when = RIG_ON },
    { id = "term_w", room = "D1_garage_1F", set = 3, x = -60, y = 0, z = -150, f = 0, mode = "loop", clip = 1 },
    { id = "term_e", room = "D2_pc_1F", set = 4, x = 60, y = 0, z = -150, f = 0, mode = "loop", clip = 1 },
    { id = "dome_door", room = "D4_dome_9", set = 8, x = 0, y = 0, z = -176, f = 0, mode = "still", clip = 1, frame = 0 },
  },
  triggers = {
    { id = "tube", x = -100, y = 0, z = 106, w = 10, d = 5, script = "dh1.tube_down" },
  },
  obstacles = {
    { id = "lab_sign", kind = "sign", x = -60, y = 0, z = 70, f = 0, look = "dh1.sign_lab", piece = "labkit.lab_sign" }, -- cpmodel2: the steel lab board (was the wooden village sign), same spot
  },
  npcs = {
    { id = "dh1_analyst", char = 31, x = 60, y = 0, z = 20, f = 270, trainer = "dh1.analyst", sight = 50, name = "dh1.analyst_name" },
    { id = "dh1_ormand", char = 29, x = 0, y = 0, z = -110, f = 0, talk = "dh1.talk_ormand", name = "dh1.ormand_name" },
  },
  props = {
    { id = "pod_1", piece = "realgam2.lab_pod", x = -120, y = 0, z = -120, f = 0 },
    { id = "pod_2", piece = "realgam2.lab_pod", x = 120, y = 0, z = -120, f = 0 },
    { id = "pod_3", piece = "realgam2.lab_pod", x = 120, y = 0, z = 40, f = 0 },
    { id = "pod_4", piece = "realgam2.lab_pod", x = 120, y = 0, z = 100, f = 0 },
    { id = "vent_1", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = 0, f = 0, solid = false },
    { id = "vent_2", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 0, f = 0, solid = false },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = -130, y = 0, z = 0, f = 0 },
    { id = "gen", piece = "cipher_lab.generator", x = 130, y = 0, z = -30, f = 270 },
    { id = "tubes_l", piece = "lights.tube_light", x = -60, y = 40, z = -176, f = 0, solid = false },
    { id = "tubes_r", piece = "lights.tube_light", x = 60, y = 40, z = -176, f = 0, solid = false },
  },
}

-- polish5 (COLOSSEUM_PLUS.md 17.22): the ANNEX LAB in the Cipher lab's own look BY REFERENCE (D1_labo_B1: its circuit wall
-- panels, red-striped machine columns, vents, the blue port): machine columns round the walls, a circuit-panel bulkhead
-- framing the calibration rig, a pipe ledge and a deep cornice, vent grates and a framed rig floor, cold strip light,
-- the walls' tops carried out (no void). Visual only: the rig, the tube lift and the collision are unchanged.
do
  local LB = function(px, tile) return { room = "D1_labo_B1", mat = 17, px = px, tile = tile } end
  local g = room.ground
  g.polish = {
    hall = {
      surfaces = { column = LB({ 768, 384, 64, 128 }, 22), circuit = LB({ 128, 0, 384, 256 }, 70), vent = LB({ 512, 256, 64, 128 }, 14),
        port = LB({ 128, 512, 128, 128 }, 30), white = LB({ 640, 128, 128, 128 }, 30) },
      pilasters = { every = 60, w = 10, d = 6, s = "column", base = { h = 6, d = 2, s = "trim" }, cap = { h = 6, d = 3, s = "trim" } },
      skirting = { h = 5, d = 2, s = "trim" },
      ledges = { { y = 54, h = 5, d = 5, s = "white" } },
      cornice = { h = 8, d = 8, s = "trim" },
      backdrop = { x = 0, z = -179, y = 0, w = 150, h = 80, s = "circuit", frame = "trim", tint = { 220, 228, 236 } },
      boxes = { { -150, 70, -120, -140, 94, -80, "white" }, { 140, 70, -120, 150, 94, -80, "white" } },
      floor = {
        grates = { { -40, -20, -10, 20, s = "trim", axis = "x", every = 4 }, { 10, -20, 40, 20, s = "trim", axis = "x", every = 4 } },
        medallions = { { -100, 104, 14, y = 0.6, s = "port", ring = { w = 2.5, h = 0.9, s = "trim" } } },
        nosing = { s = "trim", h = 1.6, d = 2 },
        ao = { w = 16, a = 0.5 },
      },
      rim = { w = 110, s = "trim", tint = { 170, 176, 184 } },
      apron = { depth = 120, s = "floor", tint = { 150, 156, 164 } },
    },
  }
  g.light = { amb = { 0.5, 0.56, 0.62 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.66, 0.74 } },
    pts = { { 0, 50, -130, 0.55, 0.85, 1.0 }, { -100, 50, 100, 0.85, 0.92, 1.0 }, { 100, 50, 60, 0.85, 0.92, 1.0 }, { 0, 40, 0, 0.7, 0.8, 0.95 } } }
  room.look = { glows = {
    { 0, 30, -150, 30, c = { 0.45, 0.8, 1.0 }, a = 0.25, pulse = 3, when = { flag = "dh1.done", is = false } },
    { -60, 40, -176, 6, c = { 0.7, 0.9, 1.0 }, a = 0.5 }, { 60, 40, -176, 6, c = { 0.7, 0.9, 1.0 }, a = 0.5 },
  } }
  local P = room.props
  P[#P + 1] = { id = "p5_pipes_e", piece = "cipher_lab.machine_pipes", x = 132, y = 0, z = -160, f = 270 }
  P[#P + 1] = { id = "p5_crates", piece = "cipher_lab.metal_crates", x = -128, y = 0, z = 150, f = 0 }
end
return room
