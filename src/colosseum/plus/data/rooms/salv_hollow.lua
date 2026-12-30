-- COLOSSEUM+ CPLUS-SALVAGE-7 (cpsalv7) room "plus:salv_hollow": THE HUMMING HOLLOW (chapter SV "SKYFALL", quests/salv.lua) - the
-- POWER CELLS' place (the PARTS BOARD's "somewhere humming"). Behind the GLASS NARROWS' east side cave the falling core's
-- lightning glassed the rock: fulgurite veins sing in the walls. Wild Electric POKeMON carried the AERIE's cells in here.
--   THE SPIRE HALL: three fulgurite spires (tall / middle / short). Struck LOW to HIGH (tall, middle, short - TECH LIRA's hint:
--   "tall glass hums low") they ring as one and the static field round the CELL RACK drops; a wrong spire only discharges and
--   the hall falls quiet again (never a soft-lock). Then the rack's guardian (a wild battle; fled / lost = it waits).
--   salv/SalvShapes: the way in (south), the hall, the rack's niche (north), a west branch to a charged dead end (a find).
-- 1 = in from the Narrows' side cave (south). Disc textures / library pieces BY REFERENCE. Original layout data. -- cpsalv7
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 50 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 60 }
local TUNED = { flag = "salv.cells_tuned" }
local function gp(x, z, r) return { x = x, z = z, r = r, s = "glass", tint = { 180, 204, 226 } } end
local props = {}
local P = {
  -- THE SPIRE HALL: the three spires (the puzzle), glass shards and crystal clusters round the hall's rim
  { "ho_spire1", "glasslab.fulgurite", -56, -10, 20, 1.1, true },    -- the MIDDLE spire
  { "ho_spire2", "glasslab.fulgurite", 56, -24, 200, 0.7, true },    -- the SHORT spire
  { "ho_spire3", "glasslab.fulgurite", 44, 40, 110, 1.5, true },     -- the TALL spire
  { "ho_xtal1", "salvage.crystal", -78, 52, 30, 0.8, false }, { "ho_xtal2", "salvage.crystal", 80, 10, 250, 0.7, false },
  { "ho_xtal3", "salvage.crystal", -30, -74, 140, 0.6, false }, { "ho_xtal4", "salvage.crystal", 34, 150, 60, 0.6, false },
  -- cpsalv8: were glasslab.shards (the desert shard field's flat SAND base = the flat tan floor discs in s7b) -> glass clusters on rock
  -- (ho_shards1 solid, closer in: build-right density def near 47 > 33 at the hall's spot -12, 20)
  { "ho_shards1", "salvage.crystal", -36, 48, 0, 0.6, true }, { "ho_shards2", "salvage.crystal", -112, 2, 80, 0.55, false },
  -- THE CELL RACK (the AERIE's cells in a field generator's frame) + the board's abandoned cable drums
  { "ho_xtal5", "salvage.crystal", 146, 44, 200, 0.55, false },   -- cpsalv8: the east crevice's end
  { "ho_rack", "crowns.generator", 10, -144, 0, 1.0, true },
  { "ho_cable", "salvage.barrels", -26, -150, 30, 0.6, true },
  { "ho_scatter", "aerie.scatter", 30, -100, 300, 0.6, false },
  -- the way in: a lantern the crew left, the side cave's glass
  { "ho_lamp", "original3.lantern_post", 30, 170, 270, 1.0, false },
  -- cpsalv8: salvage.strata's flat sandstone top read as a big tan disc from the hall camera (s7b) -> mine shoring at the way in
  { "ho_strata", "league3.shoring_boards", -52, 132, 70, 0.6, false },
}
for _, p in ipairs(P) do props[#props + 1] = { id = p[1], piece = p[2], x = p[3], y = 0, z = p[4], f = p[5], scale = p[6], solid = p[7] } end
return {
  kind = "room",
  id = "plus:salv_hollow",
  base = "M2_houseA_1F",
  title = "THE HUMMING HOLLOW",
  densityClass = "cave",
  entries = { { 0, 0, 170, 180 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -170, z0 = -180, x1 = 170, z1 = 210,
    wallH = 96,
    south = { h = 9, gaps = { { -24, 24 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = DIRT },
    clear = { 0.02, 0.03, 0.05 },
    light = { amb = { 0.34, 0.4, 0.5 }, inf = { { 0.2, 0.9, 0.4, 0.5, 0.62, 0.8 } },
      pts = { { 0, 50, 0, 0.6, 0.85, 1.0, k = { 1, 0.006, 0.0001 } }, { 10, 40, -130, 0.7, 0.9, 1.0, k = { 1, 0.01, 0.0003 } },
        { 30, 40, 166, 1.0, 0.8, 0.5, k = { 1, 0.01, 0.0004 } } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT, glass = GLASS }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 5, peaks = 22, tint = { 150, 160, 178 } },
      scree = { n = 1.2, r = 6, h = 4 },
      surfaces = { glass = GLASS, gravel = DIRT },
      patches = { gp(0, 0, 60), gp(-118, -30, 28), gp(10, -126, 30), gp(-20, 96, 24) },
    },
  },
  fx = { haze = { 0.5, 0.62, 0.8, 0.06 } },
  look = {
    cam = { dist = 320, pitch = 0.84 },
    pools = { { 0, 0, 70, c = { 0.6, 0.85, 1.0 }, a = 0.16 }, { 30, 170, 26, c = { 1.0, 0.8, 0.5 }, a = 0.2 } },
    glows = {
      { -56, 40, -10, 18, c = { 0.62, 0.86, 1.0 }, a = 0.32, pulse = 2.6 },   -- the middle spire's hum
      { 56, 26, -24, 14, c = { 0.62, 0.86, 1.0 }, a = 0.3, pulse = 4.1 },     -- the short spire (higher, faster)
      { 44, 56, 40, 22, c = { 0.62, 0.86, 1.0 }, a = 0.34, pulse = 1.7 },     -- the tall spire (lower, slower)
      { 10, 20, -136, 26, c = { 0.5, 0.75, 1.0 }, a = 0.3, pulse = 9, when = { flag = "salv.cells_tuned", is = false } },   -- the rack's static field
      { 10, 20, -136, 20, c = { 0.45, 1.0, 0.6 }, a = 0.4, pulse = 1.5, when = TUNED },                                   -- the field down: the cells' green
      { -132, 10, -48, 12, c = { 0.62, 0.86, 1.0 }, a = 0.26, pulse = 3 },
    },
    grade = { 0.94, 0.98, 1.06, 0.05, vignette = 0.46 },
  },
  zones = { { id = "salv_ho_wild", x = -100, y = 0, z = 14, w = 60, d = 40, h = 40, table = "dex_salv.hollow_static", rate = 0.07 } },
  obstacles = {
    { id = "ho_sign", kind = "sign", x = -34, y = 0, z = 176, f = 0, look = "salv.sign_hollow", piece = "original3.signpost_old" },
  },
  triggers = {
    { id = "salv_hollow_in", x = 0, y = 0, z = 150, w = 60, d = 16, script = "salv.hollow_in", walkIn = true },
    { id = "salv_spire1", x = -56, y = 0, z = -10, w = 40, d = 40, script = "salv.spire_1", walkIn = false },
    { id = "salv_spire2", x = 56, y = 0, z = -24, w = 36, d = 36, script = "salv.spire_2", walkIn = false },
    { id = "salv_spire3", x = 44, y = 0, z = 40, w = 44, d = 44, script = "salv.spire_3", walkIn = false },
    { id = "salv_rack", x = 10, y = 0, z = -124, w = 34, d = 14, script = "salv.rack", walkIn = false },
  },
  props = props,
  finds = {
    { id = "ho_f1", x = -132, z = -50, item = 208, n = 1 },                       -- MAGNET (the charged dead end)
    { id = "ho_f2", x = 40, z = -60, item = 21, n = 1, hidden = true },           -- HYPER POTION (behind the short spire)
  },
  doors = {
    { id = "to_salv_narrows", x = 0, y = 0, z = 196, r = 14, to = { room = "plus:salv_narrows", entry = 3 } },
  },
}
