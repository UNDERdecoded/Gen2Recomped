-- COLOSSEUM+ RAYQUAZA round 7 room "plus:e14_prism": THE GLASS LABYRINTH, room 4 of 5 - THE PRISM COURT (chapter E14,
-- COLOSSEUM_PLUS.md 3.5 E14 "psychic mirror puzzles", 31.18). A court of glass statues before the labyrinth's heart.
--   THE MIRROR'S ORDER (puzzle/GymMech14's statue trial; the statues the glass kit's Blender models, plus/spire/GlassPieces):
--   four glass statues stand in a column beside the WEST MIRROR. The real statues give nothing away - but in the mirror their
--   REFLECTIONS light one by one, then pause (plus/spire/GlassLook clue): touch the real ones in that order (a wrong one
--   puts them all out). All four lit (e14.trial): the north door unseals - the HEART.
--   Order (north to south the statues are 3, 1, 4, 2): the second from the north, the southmost, the northmost, the third.
--   * RETRIEVAL HAND PELL (sight) by the north door; the team's abandoned supply crates (a rest) in the east bay.
local FLOOR = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }  -- Realgam's pale marble (reads as fused glass under the cold light)
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 40 }
local DONE, NOTDONE = { flag = "e14.trial" }, { flag = "e14.trial", is = false }
local MX = -180
local SX = -120                      -- the statues' column
local ROW = { 80, 0, -80, -160 }     -- north to south ... their trial order:
local ORDER = { 3, 1, 4, 2 }
local STATUE = { "glasslab.statue", "glasslab.statue_lit" }
local function img(z) return { 2 * MX - SX, 0, z } end   -- a statue's reflection
-- the clue: the reflections in trial order
local CLUE = {}
for k = 1, 4 do for i, o in ipairs(ORDER) do if o == k then CLUE[k] = img(ROW[i]) end end end
local P = {}
for k, z in ipairs((function() local t = {}; for v = -280, 180, 40 do t[#t + 1] = v end; return t end)()) do P[#P + 1] = { id = "e14_p_mirror" .. k, piece = "glasslab.mirror", x = MX, y = 0, z = z, f = 90, scale = 1.0, noReflect = true } end
local more = {
  { id = "e14_p_arch_n", piece = "glasslab.arch", x = 0, y = 0, z = -292, f = 0, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_p_arch_s", piece = "glasslab.arch", x = 0, y = 0, z = 196, f = 180, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_p_spire1", piece = "glasslab.spire", x = 160, y = 0, z = -280, f = 60, scale = 0.8 },
  { id = "e14_p_spire2", piece = "glasslab.spire", x = 60, y = 0, z = -40, f = 200, scale = 0.55 },
  { id = "e14_p_spire3", piece = "glasslab.spire", x = 160, y = 0, z = 180, f = 320, scale = 0.6 },
  { id = "e14_p_sh1", piece = "glasslab.shards", x = 40, y = 0, z = 100, f = 20, scale = 0.9, solid = false },
  { id = "e14_p_sh2", piece = "glasslab.shards", x = 90, y = 0, z = -180, f = 150, scale = 0.8, solid = false },
  { id = "e14_p_skin1", piece = "glasslab.wall", x = 176, y = 0, z = -30, f = 90, scale = 1.0, noReflect = true },
  { id = "e14_p_skin2", piece = "glasslab.wall", x = 176, y = 0, z = -150, f = 90, scale = 1.0, noReflect = true },
  -- the retrieval team's abandoned supply crates (east bay)
  { id = "e14_p_crates", piece = "glasslab.crates", x = 150, y = 0, z = 120, f = 270, scale = 0.9 },
  { id = "e14_p_console", piece = "glasslab.console", x = 150, y = 0, z = 60, f = 270, scale = 0.8 },
}
for _, p in ipairs(more) do P[#P + 1] = p end
local obstacles = {}
for i, z in ipairs(ROW) do
  obstacles[#obstacles + 1] = { id = "e14_statue" .. i, kind = "statue", trial = "e14prism", order = ORDER[i], of = 4, x = SX, y = 0, z = z, f = 90,
    flag = "e14.trial", look = "e14.statue_look", doneLine = "e14.trial_done", piece = STATUE }
end
return {
  kind = "room",
  id = "plus:e14_prism",
  base = "M1_houseA_1F",
  title = "THE GLASS LABYRINTH - PRISM COURT",
  -- 1 = in from the folding room (south); 2 = back from the heart (north)
  entries = { { 0, 0, 172, 180 }, { 0, 0, -262, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -330, z0 = -300, x1 = 180, z1 = 200,
    wallH = 120,
    camCut = { h = 12 },
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    blocks = { { -330, -300, MX - 2, 200 } },  -- the mirror's annex
    clear = { 0.05, 0.06, 0.09 },
    light = { amb = { 0.54, 0.56, 0.66 }, inf = { { 0.3, 0.85, 0.4, 0.66, 0.74, 0.86 } },
      pts = { { -120, 60, -40, 0.6, 0.95, 0.95 }, { 120, 50, 100, 1.0, 0.8, 0.55 }, { 0, 60, -250, 0.7, 0.55, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 10, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        cornice = { h = 10, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 } },
        apron = { depth = 140, s = "floor", tint = { 150, 170, 180 } },
      },
    },
  },
  look = {
    cam = { dist = 300, pitch = 0.86 },
    pools = { { SX, -40, 70, c = { 0.5, 1.0, 0.95 }, a = 0.12 }, { 0, -280, 40, c = { 0.9, 0.95, 1.0 }, a = 0.22, when = DONE }, { 150, 120, 36, c = { 1.0, 0.75, 0.45 }, a = 0.2 } },
    grade = { 0.92, 0.96, 1.04, 0.06, vignette = 0.55 },
  },
  spire = { glass = {
    mirrors = { { axis = "x", at = MX, a0 = -280, a1 = 190, side = 1, reach = 150, h = 46 } },
    glints = { { -170, -290, 170, 190, n = 26, y = 0.8 } },
    clue = { pts = CLUE, when = NOTDONE, beat = 1.2 },
  } },
  obstacles = obstacles,
  npcs = {
    { id = "e14_pell", char = 30, x = 70, y = 0, z = -230, f = 90, trainer = "e14.pell", sight = 70, name = "e14.pell_name" },
  },
  triggers = {
    { id = "e14_prism_in", x = 0, y = 0, z = 150, w = 60, d = 12, script = "e14.prism_in", when = { flag = "e14.prism_scene", is = false } },
    { id = "e14_prism_aid", x = 140, y = 0, z = 140, w = 14, d = 12, script = "e14.first_aid", uxHint = "heal" },
    { id = "e14_p_shut", x = 0, y = 0, z = -280, w = 30, d = 8, script = "e14.door_shut", when = NOTDONE },
  },
  props = P,
  discSets = {
    { id = "e14_p_door_shut", room = "M4_out", set = 2, x = 0, y = 0, z = -300, f = 0, mode = "still", clip = 1, frame = 0, when = NOTDONE },
  },
  doors = {
    { id = "to_echo", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e14_echo", entry = 2 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 202, f = 0 } },
    { id = "to_heart", x = 0, y = 0, z = -292, r = 10, to = { room = "plus:e14_heart", entry = 1 }, when = DONE,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -300, f = 0 } },
  },
}
