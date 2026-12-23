-- COLOSSEUM+ RAYQUAZA round 7 room "plus:e14_mirrors": THE GLASS LABYRINTH, room 2 of 5 - THE HALL OF MIRRORS (chapter E14,
-- COLOSSEUM_PLUS.md 3.5 E14, 31.18). A long glass hall cut in two by a wall of fused glass; its west side a MIRROR (the hall
-- goes on in it - plus/spire/GlassLook). THE LIGHT PUZZLE (puzzle/GymMech14's beam / mirror / receiver rules, the pieces the
-- glass kit's Blender models via plus/spire/GlassPieces):
--   * the STORM LENS (south-west) wakes when Wes holds the PSI COMPASS to it (e14.lens) and throws its light NORTH;
--   * three pivot MIRRORS turn it (A: turn); two CRYSTAL NODES drink it: node A lit (e14.nodeA) sinks the glass gate in the
--     dividing wall (east end); the light runs on through the wall's slit to the north half; node B lit (e14.nodeB)
--     unseals the north door (to the FOLDING ROOM).
-- Beam geometry (GymMech14: f = 180 runs north; mirror state 0 turns north->east / east->north / west->south, state 1
-- north->west / west->north / east->south): LENS (-140, 160) north -> M1 (-140, 40): 0 = east -> M2 (60, 40): 0 = north ->
-- NODE A (60, -60) -> the slit (x 58..62, z -110) -> M3 (60, -180): 1 = west -> NODE B (-120, -180). Each mirror starts
-- wrong (M1 1, M2 1, M3 0); a mirror turns back and forth - never a soft-lock; the lit nodes latch.
local FLOOR = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }  -- Realgam's pale marble (reads as fused glass under the cold light)
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 40 }
local NA, NB = { flag = "e14.nodeA" }, { flag = "e14.nodeB" }
local MX = -172
local NODE = { "glasslab.node", "glasslab.node_lit" }
local P = {}
for k, z in ipairs((function() local t = {}; for v = -300, 200, 40 do t[#t + 1] = v end; return t end)()) do P[#P + 1] = { id = "e14_m_mirror" .. k, piece = "glasslab.mirror", x = MX, y = 0, z = z, f = 90, scale = 1.0, noReflect = true } end
-- the dividing wall of fused glass (the slit at x 58..62 left open for the light)
for k, x in ipairs({ -146, -98, -50, -2, 34, 86, 110 }) do P[#P + 1] = { id = "e14_m_div" .. k, piece = "glasslab.wall", x = x, y = 0, z = -110, f = 0, scale = 1.0 } end
local more = {
  { id = "e14_m_arch_n", piece = "glasslab.arch", x = 20, y = 0, z = -312, f = 0, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_m_arch_s", piece = "glasslab.arch", x = 20, y = 0, z = 216, f = 180, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_m_spire1", piece = "glasslab.spire", x = 180, y = 0, z = 190, f = 0, scale = 0.7 },
  { id = "e14_m_spire2", piece = "glasslab.spire", x = 180, y = 0, z = -300, f = 140, scale = 0.8 },
  { id = "e14_m_spire3", piece = "glasslab.spire", x = -150, y = 0, z = -300, f = 260, scale = 0.6 },
  { id = "e14_m_sh1", piece = "glasslab.shards", x = 150, y = 0, z = 100, f = 20, scale = 0.9, solid = false },
  { id = "e14_m_sh2", piece = "glasslab.shards", x = -60, y = 0, z = -240, f = 200, scale = 0.8, solid = false },
  { id = "e14_m_skin1", piece = "glasslab.wall", x = 196, y = 0, z = 120, f = 90, scale = 1.0, noReflect = true },
  { id = "e14_m_skin2", piece = "glasslab.wall", x = 196, y = 0, z = -200, f = 90, scale = 1.0, noReflect = true },
}
for _, p in ipairs(more) do P[#P + 1] = p end
return {
  kind = "room",
  id = "plus:e14_mirrors",
  base = "M1_houseA_1F",
  title = "THE GLASS LABYRINTH - HALL OF MIRRORS",
  -- 1 = in from the gate (south); 2 = back from the folding room (north)
  entries = { { 20, 0, 192, 180 }, { 20, 0, -282, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -330, z0 = -320, x1 = 200, z1 = 220,
    wallH = 120,
    camCut = { h = 12 },
    south = { h = 9, gaps = { { 0, 40 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    blocks = {
      { -330, -320, MX - 2, 220 },                     -- the mirror's annex
      { -170, -114, 58, -106 }, { 62, -114, 130, -106 }, -- the dividing wall (the slit between: 4 u - the light passes, Wes does not)
    },
    clear = { 0.05, 0.05, 0.09 },
    light = { amb = { 0.5, 0.52, 0.64 }, inf = { { 0.3, 0.85, 0.4, 0.66, 0.7, 0.86 } },
      pts = { { -140, 60, 160, 0.9, 0.85, 1.0 }, { 60, 60, -60, 0.7, 0.8, 1.0 }, { -60, 60, -220, 0.7, 0.6, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 10, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 } },
        apron = { depth = 140, s = "floor", tint = { 150, 160, 190 } },
      },
    },
  },
  look = {
    cam = { dist = 310, pitch = 0.86 },
    pools = { { -140, 160, 40, c = { 0.95, 0.9, 1.0 }, a = 0.18 }, { 20, -300, 50, c = { 0.75, 0.6, 1.0 }, a = 0.2, when = NB } },
    glows = { { -140, 24, 160, 26, c = { 0.9, 0.85, 1.0 }, a = 0.3, pulse = 1.8, when = { flag = "e14.lens" } } },
    grade = { 0.9, 0.94, 1.08, 0.07, vignette = 0.6 },
  },
  spire = { glass = {
    mirrors = { { axis = "x", at = MX, a0 = -300, a1 = 210, side = 1, reach = 150, h = 46 } },
    glints = { { -160, -300, 190, 210, n = 30, y = 0.8 } },
  } },
  obstacles = {
    { id = "e14_lens", kind = "beam", x = -140, y = 0, z = 160, f = 180, power = { flag = "e14.lens" }, look = "e14.lens_look", piece = "glasslab.lens", scale = 0.9 },
    { id = "e14_m1", kind = "mirror", x = -140, y = 0, z = 40, state = 1, look = "e14.mirror_look", piece = "glasslab.mirror", scale = 0.5 },
    { id = "e14_m2", kind = "mirror", x = 60, y = 0, z = 40, state = 1, look = "e14.mirror_look", piece = "glasslab.mirror", scale = 0.5 },
    { id = "e14_m3", kind = "mirror", x = 60, y = 0, z = -180, state = 0, look = "e14.mirror_look", piece = "glasslab.mirror", scale = 0.5 },
    { id = "e14_nodeA", kind = "receiver", x = 60, y = 0, z = -60, flag = "e14.nodeA", look = "e14.node_look", litLook = "e14.node_lit", piece = NODE, toast = "The first node blazes - a glass wall sinks!" },
    { id = "e14_nodeB", kind = "receiver", x = -120, y = 0, z = -180, flag = "e14.nodeB", look = "e14.node_look", litLook = "e14.node_lit", piece = NODE, toast = "The second node blazes - the north door unseals!" },
    { id = "e14_gateA", kind = "gate", x = 165, y = 0, z = -110, w = 70, d = 8, when = NA, look = "e14.gate_a_look", piece = "glasslab.wall", scale = 1.45 },
  },
  triggers = {
    { id = "e14_mirrors_in", x = 20, y = 0, z = 170, w = 60, d = 12, script = "e14.mirrors_in", when = { flag = "e14.mirrors_scene", is = false } },
    { id = "e14_lens_at", x = -140, y = 0, z = 182, w = 22, d = 10, script = "e14.lens", uxHint = { icon = "light", spent = { flag = "e14.lens" } } },
    { id = "e14_m_shut", x = 20, y = 0, z = -300, w = 30, d = 8, script = "e14.door_shut", when = { flag = "e14.nodeB", is = false } },
  },
  props = P,
  discSets = {
    { id = "e14_m_door_shut", room = "M4_out", set = 2, x = 20, y = 0, z = -320, f = 0, mode = "still", clip = 1, frame = 0, when = { flag = "e14.nodeB", is = false } },
  },
  doors = {
    { id = "to_gate", x = 20, y = 0, z = 244, r = 10, to = { room = "plus:e14_gate", entry = 2 },
      look = { room = "M4_out", set = 2, x = 20, y = 0, z = 222, f = 0 } },
    { id = "to_echo", x = 20, y = 0, z = -312, r = 10, to = { room = "plus:e14_echo", entry = 1 }, when = NB,
      look = { room = "M4_out", set = 2, x = 20, y = 0, z = -320, f = 0 } },
  },
}
