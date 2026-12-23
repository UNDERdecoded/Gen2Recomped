-- COLOSSEUM+ RAYQUAZA round 7 room "plus:e14_gate": THE GLASS LABYRINTH, room 1 of 5 - THE GATE (chapter E14 "The Glass
-- Labyrinth" / LQ18 MEWTWO, COLOSSEUM_PLUS.md 3.5 E14, 8 LQ18, 9 #24, 31.18). Through the glass door in the labyrinth's face:
-- a long hall whose west wall is a MIRROR - the hall goes on in it, and Wes and RUI walk in it a step behind themselves
-- (plus/spire/GlassLook: true mirror images drawn through the mirror line; the room's floor runs on behind the glass, a
-- blocked annex the images stand on). Realgam's dome sheet BY REFERENCE for floor / walls (hm/HmDress); the glass walls,
-- mirror panes, arches, spires and shards are the glass kit (library_r7, Blender originals).
--   * TRACKER RHET (the retrieval team's tracker: Shadow NIDOKING sh152) reads his PSI COMPASS by the north door; beaten, he
--     gives it up - LQ18's KEY (+ row 0x7E42): the north door (to the HALL OF MIRRORS) opens only for its holder.
local FLOOR = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }  -- Realgam's pale marble (reads as fused glass under the cold light)
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 40 }
local MX = -110  -- the mirror line (x); the annex west of it is blocked
local P = {}
-- the mirror panes along the line (pane width 40 along z: f = 90)
for k, z in ipairs((function() local t = {}; for v = -240, 160, 40 do t[#t + 1] = v end; return t end)()) do P[#P + 1] = { id = "e14_g_mirror" .. k, piece = "glasslab.mirror", x = MX, y = 0, z = z, f = 90, scale = 1.0, noReflect = true } end
-- the east wall's glass skin
for k, z in ipairs((function() local t = {}; for v = -232, 152, 48 do t[#t + 1] = v end; return t end)()) do P[#P + 1] = { id = "e14_g_skin" .. k, piece = "glasslab.wall", x = 174, y = 0, z = z, f = 90, scale = 1.05, noReflect = true } end
local more = {
  { id = "e14_g_arch", piece = "glasslab.arch", x = 40, y = 0, z = -270, f = 0, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_g_arch_s", piece = "glasslab.arch", x = 40, y = 0, z = 196, f = 180, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_g_spire1", piece = "glasslab.spire", x = 150, y = 0, z = -250, f = 30, scale = 0.8 },
  { id = "e14_g_spire2", piece = "glasslab.spire", x = 150, y = 0, z = 170, f = 200, scale = 0.7 },
  { id = "e14_g_spire3", piece = "glasslab.spire", x = -84, y = 0, z = -250, f = 100, scale = 0.6 },
  -- the short glass baffles that make the hall a maze's first bend
  { id = "e14_g_baffle1", piece = "glasslab.wall", x = 130, y = 0, z = -40, f = 0, scale = 1.0 },
  { id = "e14_g_baffle2", piece = "glasslab.wall", x = -60, y = 0, z = 60, f = 0, scale = 1.0 },
  { id = "e14_g_sh1", piece = "glasslab.shards", x = 120, y = 0, z = 90, f = 40, scale = 0.9, solid = false },
  { id = "e14_g_sh2", piece = "glasslab.shards", x = -70, y = 0, z = -140, f = 160, scale = 0.8, solid = false },
  -- RHET's field console by the door
  { id = "e14_g_console", piece = "glasslab.console", x = 110, y = 0, z = -226, f = 330, scale = 0.9 },
}
for _, p in ipairs(more) do P[#P + 1] = p end
return {
  kind = "room",
  id = "plus:e14_gate",
  base = "M1_houseA_1F",
  title = "THE GLASS LABYRINTH - THE GATE",
  -- 1 = in from the flats (south); 2 = back from the hall of mirrors (north)
  entries = { { 40, 0, 172, 180 }, { 40, 0, -236, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -330, z0 = -280, x1 = 180, z1 = 200,
    wallH = 120,
    camCut = { h = 12 },
    south = { h = 9, gaps = { { 20, 60 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    blocks = {
      { -330, -280, MX - 2, 200 },                 -- the mirror's annex (the images stand there; Wes cannot)
      { 106, -42, 154, -38 }, { -84, 58, -36, 62 }, -- the baffles
    },
    clear = { 0.06, 0.06, 0.1 },
    light = { amb = { 0.58, 0.6, 0.7 }, inf = { { 0.3, 0.85, 0.4, 0.7, 0.72, 0.85 } },
      pts = { { 40, 70, -220, 0.7, 0.6, 1.0 }, { 40, 60, 60, 0.75, 0.85, 1.0 }, { -60, 60, -60, 0.6, 0.7, 1.0 } } },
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
    cam = { dist = 300, pitch = 0.86 },
    pools = { { 40, -230, 60, c = { 0.75, 0.6, 1.0 }, a = 0.22 }, { 40, 40, 80, c = { 0.7, 0.85, 1.0 }, a = 0.12 } },
    glows = { { 40, 40, -276, 30, c = { 0.75, 0.55, 1.0 }, a = 0.35, pulse = 1.4 } },
    grade = { 0.92, 0.95, 1.06, 0.06, vignette = 0.55 },
  },
  spire = { glass = {
    mirrors = { { axis = "x", at = MX, a0 = -260, a1 = 180, side = 1, reach = 210, h = 46 } },
    glints = { { -100, -260, 170, 190, n = 30, y = 0.8 } },
  } },
  npcs = {
    -- (e14fin: he stays once beaten - by his console, out of the door's way - and talks of the compass: rhet_after)
    { id = "e14_rhet", char = 41, x = 84, y = 0, z = -200, f = 0, talk = "e14.talk_rhet", name = "e14.rhet_name" },
  },
  triggers = {
    { id = "e14_gate_in", x = 40, y = 0, z = 150, w = 60, d = 12, script = "e14.gate_in", when = { flag = "e14.gate_scene", is = false } },
    { id = "e14_gate_shut", x = 40, y = 0, z = -258, w = 30, d = 8, script = "e14.door_shut", when = { flag = "e14.key", is = false } },
  },
  props = P,
  -- the north door shut (the disc's glass door standing still) until the compass is held; then the real door (HmDoor) opens
  discSets = {
    { id = "e14_g_door_shut", room = "M4_out", set = 2, x = 40, y = 0, z = -280, f = 0, mode = "still", clip = 1, frame = 0, when = { flag = "e14.key", is = false } },
  },
  doors = {
    { id = "to_flats", x = 40, y = 0, z = 224, r = 10, to = { room = "plus:e14_flats", entry = 2 },
      look = { room = "M4_out", set = 2, x = 40, y = 0, z = 202, f = 0 } },
    { id = "to_mirrors", x = 40, y = 0, z = -272, r = 10, to = { room = "plus:e14_mirrors", entry = 1 },
      look = { room = "M4_out", set = 2, x = 40, y = 0, z = -280, f = 0 } },
  },
}
