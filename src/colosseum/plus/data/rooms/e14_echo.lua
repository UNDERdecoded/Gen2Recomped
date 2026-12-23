-- COLOSSEUM+ RAYQUAZA round 7 room "plus:e14_echo": THE GLASS LABYRINTH, room 3 of 5 - THE FOLDING ROOM (chapter E14,
-- COLOSSEUM_PLUS.md 3.5 E14 "its rooms bend and repeat", 31.18). PSYCHIC CELA folds this room on itself: three glass doors
-- (WEST, NORTH, EAST) all lead back to its own south end - the room REPEATS - unless Wes walks them in the order the mind
-- behind the labyrinth walks them. The PSI COMPASS shows it: its needle (read at the south end) and the PSI TRAIL - violet
-- motes drifting to the right door (plus/spire/GlassLook trails, shown only with the compass).
--   THE ORDER (quests/e14 FOLD): EAST, NORTH, WEST. A right door: the room is "the same", but changed (the fold's stage:
--   flags e14.echo_s1 / _s2 - more glass grows each time); a wrong one folds it back to the start (stages cleared). The
--   third right door UNFOLDS it (e14.echo_done): the doors stop shimmering, CELA steps out (Shadow ESPEON sh153), and once
--   she is beaten the NORTH door opens onto the PRISM COURT. Never a soft-lock: every door always leads somewhere.
-- The east wall is a MIRROR (the room goes on and on in it - plus/spire/GlassLook).
local FLOOR = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }  -- Realgam's pale marble (reads as fused glass under the cold light)
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 40 }
local DONE, NOTDONE = { flag = "e14.echo_done" }, { flag = "e14.echo_done", is = false }
local S1, S2 = { flag = "e14.echo_s1" }, { flag = "e14.echo_s2" }
local NS1, NS2 = { flag = "e14.echo_s1", is = false }, { flag = "e14.echo_s2", is = false }
local KEY = { flag = "e14.key" }
local OPEN = { all = { DONE, { flag = "e14.beat_cela" } } }
local MX = 182
local DOORS = { w = -110, n = 0, e = 110 }
local P = {}
for k, z in ipairs((function() local t = {}; for v = -260, 180, 40 do t[#t + 1] = v end; return t end)()) do P[#P + 1] = { id = "e14_e_mirror" .. k, piece = "glasslab.mirror", x = MX, y = 0, z = z, f = 90, scale = 1.0, noReflect = true } end
local more = {
  { id = "e14_e_arch_w", piece = "glasslab.arch", x = DOORS.w, y = 0, z = -272, f = 0, scale = 0.9, solid = false, noSeat = true },
  { id = "e14_e_arch_n", piece = "glasslab.arch", x = DOORS.n, y = 0, z = -272, f = 0, scale = 0.9, solid = false, noSeat = true },
  { id = "e14_e_arch_e", piece = "glasslab.arch", x = DOORS.e, y = 0, z = -272, f = 0, scale = 0.9, solid = false, noSeat = true },
  { id = "e14_e_arch_s", piece = "glasslab.arch", x = 0, y = 0, z = 196, f = 180, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_e_spire1", piece = "glasslab.spire", x = -160, y = 0, z = 170, f = 40, scale = 0.6 },
  { id = "e14_e_spire2", piece = "glasslab.spire", x = -160, y = 0, z = -250, f = 160, scale = 0.7 },
  { id = "e14_e_skin1", piece = "glasslab.wall", x = -176, y = 0, z = 60, f = 90, scale = 1.0, noReflect = true },
  { id = "e14_e_skin2", piece = "glasslab.wall", x = -176, y = 0, z = -100, f = 90, scale = 1.0, noReflect = true },
  -- the fold's stages: the glass grows each time the room "repeats" (a right door)
  { id = "e14_e_grow1", piece = "glasslab.shards", x = -60, y = 0, z = 40, f = 30, scale = 1.0, solid = false, when = S1 },
  { id = "e14_e_grow2", piece = "glasslab.spire", x = 80, y = 0, z = 80, f = 200, scale = 0.5, when = S1 },
  { id = "e14_e_grow3", piece = "glasslab.spire", x = -100, y = 0, z = -60, f = 120, scale = 0.55, when = S2 },
  { id = "e14_e_grow4", piece = "glasslab.shards", x = 110, y = 0, z = -40, f = 250, scale = 1.1, solid = false, when = S2 },
  { id = "e14_e_grow5", piece = "glasslab.spire", x = 120, y = 0, z = 120, f = 300, scale = 0.5, when = S2 },
  { id = "e14_e_sh1", piece = "glasslab.shards", x = 0, y = 0, z = -180, f = 80, scale = 0.7, solid = false },
}
for _, p in ipairs(more) do P[#P + 1] = p end
local function trail(dx) return { { 0, 150 }, { dx * 0.3, 40 }, { dx * 0.8, -120 }, { dx, -250 } } end
return {
  kind = "room",
  id = "plus:e14_echo",
  base = "M1_houseA_1F",
  title = "THE GLASS LABYRINTH - THE FOLDING ROOM",
  -- 1 = the south end (in from the hall of mirrors, and where every fold sets Wes down); 2 = back from the prism court
  entries = { { 0, 0, 170, 180 }, { 0, 0, -232, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -180, z0 = -280, x1 = 330, z1 = 200,
    wallH = 120,
    camCut = { h = 12 },
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    blocks = { { MX + 2, -280, 330, 200 } },   -- the mirror's annex
    clear = { 0.05, 0.04, 0.09 },
    light = { amb = { 0.52, 0.5, 0.66 }, inf = { { 0.3, 0.85, 0.4, 0.66, 0.62, 0.86 } },
      pts = { { 0, 60, 120, 0.8, 0.75, 1.0 }, { -110, 60, -230, 0.7, 0.55, 1.0 }, { 110, 60, -230, 0.7, 0.55, 1.0 }, { 0, 60, -230, 0.7, 0.55, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 10, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 } },
        apron = { depth = 140, s = "floor", tint = { 150, 150, 190 } },
      },
    },
  },
  look = {
    cam = { dist = 300, pitch = 0.86 },
    pools = {
      { DOORS.w, -250, 30, c = { 0.75, 0.55, 1.0 }, a = 0.2, when = NOTDONE }, { DOORS.n, -250, 30, c = { 0.75, 0.55, 1.0 }, a = 0.2, when = NOTDONE },
      { DOORS.e, -250, 30, c = { 0.75, 0.55, 1.0 }, a = 0.2, when = NOTDONE }, { 0, -250, 40, c = { 0.9, 0.95, 1.0 }, a = 0.22, when = OPEN },
    },
    glows = {
      { DOORS.w, 30, -276, 18, c = { 0.8, 0.5, 1.0 }, a = 0.35, pulse = 2.6, when = NOTDONE }, { DOORS.n, 30, -276, 18, c = { 0.8, 0.5, 1.0 }, a = 0.35, pulse = 2.2, when = NOTDONE },
      { DOORS.e, 30, -276, 18, c = { 0.8, 0.5, 1.0 }, a = 0.35, pulse = 2.4, when = NOTDONE },
    },
    grade = { 0.92, 0.9, 1.08, 0.07, vignette = 0.6 },
  },
  spire = { glass = {
    mirrors = { { axis = "x", at = MX, a0 = -260, a1 = 190, side = -1, reach = 145, h = 46 } },
    glints = { { -170, -270, 170, 190, n = 26, y = 0.8 } },
    -- the PSI TRAIL to the fold's right door (EAST, NORTH, WEST), only with the compass
    trails = {
      { pts = trail(DOORS.e), when = { all = { KEY, NOTDONE, NS1 } } },
      { pts = trail(DOORS.n), when = { all = { KEY, NOTDONE, S1, NS2 } } },
      { pts = trail(DOORS.w), when = { all = { KEY, NOTDONE, S2 } } },
    },
  } },
  npcs = {
    { id = "e14_cela", char = 75, x = 0, y = 0, z = -214, f = 0, talk = "e14.talk_cela", name = "e14.cela_name", when = { all = { DONE, { flag = "e14.cela_gone", is = false } } } },
  },
  triggers = {
    { id = "e14_echo_in", x = 0, y = 0, z = 150, w = 60, d = 12, script = "e14.echo_in", when = { flag = "e14.echo_scene", is = false } },
    { id = "e14_echo_read", x = 0, y = 0, z = 120, w = 40, d = 10, script = "e14.echo_read", uxHint = { icon = "clue", spent = DONE } },
    -- the doors' thresholds (the fold is decided as Wes steps in; the door beyond is the room change)
    { id = "e14_fold_w", x = DOORS.w, y = 0, z = -256, w = 28, d = 8, script = "e14.fold_w", when = NOTDONE },
    { id = "e14_fold_n", x = DOORS.n, y = 0, z = -256, w = 28, d = 8, script = "e14.fold_n", when = NOTDONE },
    { id = "e14_fold_e", x = DOORS.e, y = 0, z = -256, w = 28, d = 8, script = "e14.fold_e", when = NOTDONE },
  },
  props = P,
  doors = {
    { id = "to_mirrors", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e14_mirrors", entry = 2 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 202, f = 0 } },
    { id = "fold_w", x = DOORS.w, y = 0, z = -272, r = 10, to = { room = "plus:e14_echo", entry = 1 },
      look = { room = "M4_out", set = 2, x = DOORS.w, y = 0, z = -280, f = 0 } },
    { id = "fold_e", x = DOORS.e, y = 0, z = -272, r = 10, to = { room = "plus:e14_echo", entry = 1 },
      look = { room = "M4_out", set = 2, x = DOORS.e, y = 0, z = -280, f = 0 } },
    { id = "fold_n", x = DOORS.n, y = 0, z = -272, r = 10, to = { room = "plus:e14_echo", entry = 1 }, when = { any = { NOTDONE, { flag = "e14.beat_cela", is = false } } },
      look = { room = "M4_out", set = 2, x = DOORS.n, y = 0, z = -280, f = 0 } },
    { id = "to_prism", x = DOORS.n, y = 0, z = -272, r = 10, to = { room = "plus:e14_prism", entry = 1 }, when = OPEN,
      look = { room = "M4_out", set = 2, x = DOORS.n, y = 0, z = -280, f = 0 } },
  },
}
