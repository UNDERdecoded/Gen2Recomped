-- COLOSSEUM+ RAYQUAZA round 7 room "plus:e14_heart": THE GLASS LABYRINTH, room 5 of 5 - THE HEART (chapter E14 / LQ18
-- MEWTWO, COLOSSEUM_PLUS.md 3.5 E14, 8 LQ18, 31.18). The labyrinth's centre under a dome of glass the storm shows through:
-- a six-sided glass dais, and on it CAPTAIN VANE's PSI CAGE (the glass kit's Blender model: six emitter posts round a
-- violet field) holding SHADOW MEWTWO (the disc's battle model by reference - plus/lava LavaField captives) in its psychic
-- aura (plus/spire/GlassLook). Behind the dais the north wall is a MIRROR: the cage, MEWTWO and the captain stand in it too.
--   * CAPTAIN VANE (LQ18): Shadow MEWTWO Lv 78 (sh46, sealed heart - three RADIANT POKeMON to purify, 7.6 R6) + ALAKAZAM /
--     GARDEVOIR / HYPNO / MR. MIME; the cage's damper surges at half HP. Snagged -> lq18.snagged; knocked out -> lq18.mewtwo_ko
--     (3.7). Vane walks into the mirror and is gone; E14 ends at the empty cage.
local FLOOR = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }  -- Realgam's pale marble (reads as fused glass under the cold light)
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 40 }
local CAGED = { all = { { flag = "shadow.snag_sh46", is = false }, { flag = "lq18.beat_vane", is = false } } }
local HERE = { flag = "lq18.vane_gone", is = false }
local MZ = -240
local P = {}
for k, x in ipairs((function() local t = {}; for v = -180, 180, 40 do t[#t + 1] = v end; return t end)()) do P[#P + 1] = { id = "e14_h_mirror" .. k, piece = "glasslab.mirror", x = x, y = 0, z = MZ, f = 0, scale = 1.3, noReflect = true } end
local more = {
  { id = "e14_h_dais", piece = "glasslab.dais", x = 0, y = 0, z = -170, f = 0, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_h_cage", piece = "glasslab.cage", x = 0, y = 8, z = -170, f = 0, scale = 1.0, noSeat = true },
  { id = "e14_h_arch_s", piece = "glasslab.arch", x = 0, y = 0, z = 216, f = 180, scale = 1.0, solid = false, noSeat = true },
  { id = "e14_h_spire1", piece = "glasslab.spire", x = -170, y = 0, z = -210, f = 30, scale = 1.1 },
  { id = "e14_h_spire2", piece = "glasslab.spire", x = 170, y = 0, z = -210, f = 210, scale = 1.1 },
  { id = "e14_h_spire3", piece = "glasslab.spire", x = -176, y = 0, z = 120, f = 120, scale = 0.8 },
  { id = "e14_h_spire4", piece = "glasslab.spire", x = 176, y = 0, z = 120, f = 300, scale = 0.8 },
  { id = "e14_h_sh1", piece = "glasslab.shards", x = -80, y = 0, z = -60, f = 70, scale = 0.9, solid = false },
  { id = "e14_h_sh2", piece = "glasslab.shards", x = 90, y = 0, z = 80, f = 250, scale = 0.9, solid = false },
  { id = "e14_h_console", piece = "glasslab.console", x = 70, y = 0, z = -96, f = 330, scale = 0.9 },
  { id = "e14_h_crates", piece = "glasslab.crates", x = -80, y = 0, z = -100, f = 30, scale = 0.8 },
}
for _, p in ipairs(more) do P[#P + 1] = p end
return {
  kind = "room",
  id = "plus:e14_heart",
  base = "M1_houseA_1F",
  title = "THE GLASS LABYRINTH - THE HEART",
  -- 1 = in from the prism court (south)
  entries = { { 0, 0, 192, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -200, z0 = -420, x1 = 200, z1 = 220,
    wallH = 140,
    camCut = { h = 12 },
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    blocks = { { -200, -420, 200, MZ - 2 } },   -- the mirror's annex (north)
    levels = { { -42, -212, 42, -128, 8 } },     -- the dais
    ramps = { { -24, -128, 24, -104, 8, 0, axis = "z" } },
    clear = { 0.04, 0.03, 0.08 },
    light = { amb = { 0.46, 0.42, 0.6 }, inf = { { 0.3, 0.85, 0.4, 0.62, 0.56, 0.86 } },
      pts = { { 0, 70, -170, 0.75, 0.45, 1.0 }, { -120, 60, 60, 0.7, 0.75, 1.0 }, { 120, 60, 60, 0.7, 0.75, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 10, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 90, h = 4, d = 6, s = "band" } },
        cornice = { h = 12, d = 6, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 18, a = 0.55 } },
        apron = { depth = 140, s = "floor", tint = { 140, 130, 180 } },
      },
    },
  },
  look = {
    cam = { dist = 320, pitch = 0.84 },
    pools = { { 0, -170, 80, c = { 0.7, 0.4, 1.0 }, a = 0.26, when = CAGED }, { 0, -170, 70, c = { 0.8, 0.85, 1.0 }, a = 0.16 } },
    glows = { { 0, 40, -170, 40, c = { 0.7, 0.35, 1.0 }, a = 0.4, pulse = 1.3, when = CAGED } },
    grade = { 0.9, 0.88, 1.08, 0.08, vignette = 0.65 },
  },
  -- SHADOW MEWTWO in the cage (the disc's battle model by reference)
  lava = {
    ns = "lq18",
    captives = { { id = "mewtwo", species = 150, x = 0, y = 14, z = -170, f = 0, mh = 70, when = CAGED } },
  },
  spire = { glass = {
    mirrors = { { axis = "z", at = MZ, a0 = -200, a1 = 200, side = 1, reach = 170, h = 60 } },
    glints = { { -190, -230, 190, 210, n = 30, y = 0.8 } },
    aura = { x = 0, y = 10, z = -170, r = 26, h = 60, when = CAGED },
  } },
  npcs = {
    { id = "e14_vane", char = 113, x = 0, y = 0, z = -92, f = 0, talk = "lq18.talk_vane", name = "lq18.vane_name", when = HERE },
  },
  triggers = {
    { id = "e14_heart_in", x = 0, y = 0, z = 170, w = 60, d = 12, script = "e14.heart_in", when = { flag = "e14.heart_scene", is = false } },
    { id = "e14_cage_at", x = 0, y = 0, z = -100, w = 40, d = 10, script = "e14.cage", uxHint = { icon = "clue", spent = { flag = "e14.done" } }, when = { flag = "lq18.vane_gone" } }, -- (e14fin: the marker goes once the rewards are taken)
  },
  props = P,
  doors = {
    { id = "to_prism", x = 0, y = 0, z = 242, r = 10, to = { room = "plus:e14_prism", entry = 2 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = 222, f = 0 } },
  },
}
