-- COLOSSEUM+ room "plus:da_inn2" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): THE OLD CISTERN under THE LANTERN REST - raise the water and cross on the floating crates.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local M1 = function(px, tile, h) return { room = "M1_out", mat = 1, px = px, tile = tile, h = h } end
local TRIM = M1({ 192, 404, 256, 150 }, 44)
local WHEEL = { flag = "da1.sluice" }
return {
  kind = "room",
  id = "plus:da_inn2",
  base = "M1_houseA_1F",
  title = "THE OLD CISTERN",
  entries = { { -110, 24, -64, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -160, z0 = -180, x1 = 160, z1 = 160,
    camCut = { h = 12, cope = "capb", capTex = TRIM, capTint = { 130, 122, 104 } },
    wallH = 104,
    south = { h = 9, gaps = {  }, porch = 0 },
    dress = { floor = M1({ 193, 256, 253, 160 }, 54), wall = M1({ 0, 596, 176, 220 }, 52), trim = TRIM, band = M1({ 0, 448, 192, 52 }, 40, 8), plate = M1({ 192, 128, 256, 128 }, 44) },
    walls = { { -160, 128, -120, 160, 40 }, { 120, 128, 160, 160, 40 } },
    levels = {
      { -160, -180, -56, -30, 24 },   -- the landing under the stair
      { 56, -180, 160, -30, 24 },     -- the store ledge, where BRAM is shut in
    },
    ramps = { { -160, -30, -116, 34, 24, 0 } },   -- the landing down to the dry floor (high end north)
    clear = { 0.02, 0.035, 0.04 },
    light = { amb = { 0.40, 0.44, 0.44 }, inf = { { 0.3, 0.9, 0.4, 0.46, 0.48, 0.44 } },
      pts = { { -110, 60, -90, 1.0, 0.72, 0.42 }, { 110, 60, -90, 1.0, 0.72, 0.42 }, { 0, 50, 70, 0.5, 0.78, 0.86 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 56, w = 11, d = 6, s = "trim", base = { h = 9, d = 2, s = "plate" }, cap = { h = 7, d = 3, s = "band" } },
        ledges = { { y = 56, h = 5, d = 3, s = "band" } },
        cornice = { h = 8, d = 6, s = "trim" },
        skirting = { h = 7, d = 2, s = "trim" },
        floor = { ao = { w = 18, a = 0.5 } },
        rim = { w = 100, s = "trim", face = "wall", tint = { 150, 140, 120 } },
        apron = { depth = 140, s = "floor", tint = { 130, 106, 78 } },
      },
    },
  },
  look = {
    cam = { dist = 220, pitch = 0.88 },
    mist = { { x = 0, z = 60, r = 90, y = 3, c = { 0.6, 0.75, 0.78 }, a = 0.14 }, { x = 0, z = -100, r = 60, y = 3, c = { 0.6, 0.75, 0.78 }, a = 0.14 } },
    pools = { { -110, -60, 40, c = { 1.0, 0.72, 0.4 }, a = 0.28 }, { 110, -60, 40, c = { 1.0, 0.72, 0.4 }, a = 0.28 } },
  },
  doors = {
    { id = "cis_up", x = -110, y = 24, z = -98, r = 10, to = { room = "plus:da_inn1", entry = 2 } },
  },
  npcs = {
    { id = "da_raider1", char = 41, x = -40, y = 0, z = 60, f = 270, trainer = "da1.raider1", sight = 56, name = "da1.raider1_name" },
    { id = "da_raider2", char = 42, x = 84, y = 0, z = 88, f = 270, trainer = "da1.raider2", sight = 56, name = "da1.raider2_name" },
    { id = "da_raider3", char = 41, x = 84, y = 24, z = -84, f = 270, trainer = "da1.raider3", sight = 40, name = "da1.raider3_name" },
    { id = "da_bram", char = 11, x = 126, y = 24, z = -130, f = 0, talk = "da1.talk_bram", name = "da1.bram_name", when = { flag = "da1.bram", is = false } },
  },
  zones = { { id = "da_cis_wild", x = 0, y = 0, z = 60, w = 300, d = 190, h = 40, table = "da1.cistern", rate = 0.03 } },
  obstacles = {
    { id = "cis_water", kind = "tide", x = 0, y = 0, z = -10, x0 = -160, z0 = -180, x1 = 160, z1 = 160, levels = { 0, 11, 22 }, level = 1,
      wade = { { -160, -24, -110, -14 } } },
    -- the inflow is choked with fallen stone: clear it, and the pumps have water to work with
    { id = "cis_rubble", kind = "type", thing = "rubble", x = 0, y = 0, z = 134, f = 0, w = 60, d = 18, h = 34, flag = "da1.sluice", look = "da1.rubble_look" },
    { id = "cis_pump_w", kind = "pump", tide = "cis_water", x = -68, y = 24, z = -56, f = 90, power = WHEEL, look = "da1.pump_look", dead = "da1.pump_dead" },
    { id = "cis_pump_e", kind = "pump", tide = "cis_water", x = 68, y = 24, z = -140, f = 270, power = WHEEL, look = "da1.pump_look", dead = "da1.pump_dead" },
    { id = "cis_f1", kind = "float", tide = "cis_water", x = -42, y = 0, z = -100, w = 28, d = 28 },
    { id = "cis_f2", kind = "float", tide = "cis_water", x = -14, y = 0, z = -100, w = 28, d = 28 },
    { id = "cis_f3", kind = "float", tide = "cis_water", x = 14, y = 0, z = -100, w = 28, d = 28 },
    { id = "cis_f4", kind = "float", tide = "cis_water", x = 42, y = 0, z = -100, w = 28, d = 28 },
  },
  triggers = {
    { id = "cis_mark", x = 0, y = 0, z = -150, w = 34, d = 18, h = 30, script = "da1.cistern_mark", uxHint = "clue" },
  },
  props = {
    { id = "cis_stair", piece = "fossil1.stone_stair", x = -110, y = 24, z = -140, f = 0, scale = 1 },
    { id = "cis_c1", piece = "original3.ruin_column", x = -60, y = 0, z = 0, f = 0, scale = 1.5 },
    { id = "cis_c2", piece = "original3.ruin_column", x = 60, y = 0, z = 0, f = 0, scale = 1.5 },
    { id = "cis_c3", piece = "original3.ruin_column", x = -60, y = 0, z = 110, f = 0, scale = 1.5 },
    { id = "cis_c4", piece = "original3.ruin_column", x = 60, y = 0, z = 110, f = 0, scale = 1.2 },
    { id = "cis_loot1", piece = "camp1.cargo", x = 134, y = 24, z = -54, f = 270, scale = 0.8 },
    { id = "cis_loot2", piece = "interiors.barrels_crate", x = 84, y = 24, z = -164, f = 0, scale = 1 },
    { id = "cis_loot3", piece = "interiors.crate_pair_dark", x = 150, y = 24, z = -164, f = 0, scale = 1 },
    { id = "cis_l1", piece = "lights.barrel_lantern", x = -150, y = 24, z = -44, f = 0, scale = 1 },
    { id = "cis_l2", piece = "lights.barrel_lantern", x = -70, y = 24, z = -168, f = 0, scale = 1 },
    { id = "cis_l3", piece = "lights.barrel_lantern", x = 148, y = 24, z = -96, f = 0, scale = 1 },
    { id = "cis_r1", piece = "desert.rock_shards", x = -30, y = 0, z = 148, f = 0, scale = 1, solid = false },
    { id = "cis_r2", piece = "desert.rock_trio", x = 110, y = 0, z = 40, f = 0, scale = 1 },
    { id = "cis_b", piece = "original3.bones", x = -104, y = 0, z = 100, f = 40, scale = 1 },
  },
  finds = {
    { id = "da_cis_a", x = -136, z = 116, item = 204, n = 1 },
    { id = "da_cis_b", y = 24, x = 112, z = -150, item = 24, n = 2 },
  },
}
