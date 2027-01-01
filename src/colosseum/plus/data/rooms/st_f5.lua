-- COLOSSEUM+ room "plus:st_f5" (FOS1, user 2026-12-30: "a sand tower with fossils in it ... a tall tower with many floors enemies ... made of
-- sandstone ... floors with cracks that if stepped on twice you fall through to the floor below and puzzles for getting to the top"):
-- THE COILSTONE TOWER on R1, floor 5 of 7 - THE HALL OF TEETH: six statues, the order in a riddle.
-- Original layout; surfaces by reference, stairs and fossils from the original theme fossil1.
local M1 = function(px, tile) return { room = "M1_out", mat = 1, px = px, tile = tile } end
local TRIM = M1({ 192, 404, 256, 150 }, 44)
return {
  kind = "room",
  id = "plus:st_f5",
  base = "M1_houseA_1F",
  title = "COILSTONE TOWER 5F",
  entries = { { -92, 0, -20, 0 }, { 92, 0, -18, 0 } },
  ground = {
    seatProps = true,
    drawn = "own", -- (one original model is the floor and the wall: fossil1.sand_hall; the blocks keep Wes inside the ring)
    kind = "hall", x0 = -194, z0 = -194, x1 = 194, z1 = 190,
    wallH = 14,
    south = { h = 9, gaps = {  }, porch = 0 },
    dress = { floor = M1({ 192, 404, 256, 150 }, 72), wall = M1({ 0, 596, 176, 220 }, 52), trim = TRIM, band = { room = "M1_out", mat = 1, px = { 0, 448, 192, 52 }, tile = 40, h = 8 }, plate = M1({ 192, 128, 256, 128 }, 44) },
    walls = { { 36, -190, 44, -30, 36 }, { 36, -38, 64, -30, 36 }, { 120, -38, 190, -30, 36 } },
    blocks = { { -194, -192, 194, -184 }, { -194, -184, 194, -176 }, { -194, -176, -37, -168 }, { 37, -176, 194, -168 }, { -194, -168, -64, -160 }, { 64, -168, 194, -160 }, { -194, -160, -82, -152 }, { 82, -160, 194, -152 }, { -194, -152, -96, -144 }, { 96, -152, 194, -144 }, { -194, -144, -108, -136 }, { 108, -144, 194, -136 }, { -194, -136, -117, -128 }, { 117, -136, 194, -128 }, { -194, -128, -126, -120 }, { 126, -128, 194, -120 }, { -194, -120, -134, -112 }, { 134, -120, 194, -112 }, { -194, -112, -140, -104 }, { 140, -112, 194, -104 }, { -194, -104, -146, -96 }, { 146, -104, 194, -96 }, { -194, -96, -152, -88 }, { 152, -96, 194, -88 }, { -194, -88, -157, -80 }, { 157, -88, 194, -80 }, { -194, -80, -161, -72 }, { 161, -80, 194, -72 }, { -194, -72, -164, -64 }, { 164, -72, 194, -64 }, { -194, -64, -168, -56 }, { 168, -64, 194, -56 }, { -194, -56, -171, -48 }, { 171, -56, 194, -48 }, { -194, -48, -173, -40 }, { 173, -48, 194, -40 }, { -194, -40, -175, -32 }, { 175, -40, 194, -32 }, { -194, -32, -177, -24 }, { 177, -32, 194, -24 }, { -194, -24, -178, -16 }, { 178, -24, 194, -16 }, { -194, -16, -179, -8 }, { 179, -16, 194, -8 }, { -194, -8, -179, 0 }, { 179, -8, 194, 0 }, { -194, 0, -179, 8 }, { 179, 0, 194, 8 }, { -194, 8, -179, 16 }, { 179, 8, 194, 16 }, { -194, 16, -178, 24 }, { 178, 16, 194, 24 }, { -194, 24, -177, 32 }, { 177, 24, 194, 32 }, { -194, 32, -175, 40 }, { 175, 32, 194, 40 }, { -194, 40, -173, 48 }, { 173, 40, 194, 48 }, { -194, 48, -171, 56 }, { 171, 48, 194, 56 }, { -194, 56, -168, 64 }, { 168, 56, 194, 64 }, { -194, 64, -164, 72 }, { 164, 64, 194, 72 }, { -194, 72, -161, 80 }, { 161, 72, 194, 80 }, { -194, 80, -157, 88 }, { 157, 80, 194, 88 }, { -194, 88, -152, 96 }, { 152, 88, 194, 96 }, { -194, 96, -146, 104 }, { 146, 96, 194, 104 }, { -194, 104, -140, 112 }, { 140, 104, 194, 112 }, { -194, 112, -134, 120 }, { 134, 112, 194, 120 }, { -194, 120, -126, 128 }, { 126, 120, 194, 128 }, { -194, 128, -117, 136 }, { 117, 128, 194, 136 }, { -194, 136, -108, 144 }, { 108, 136, 194, 144 }, { -194, 144, -96, 152 }, { 96, 144, 194, 152 }, { -194, 152, -82, 160 }, { 82, 152, 194, 160 }, { -194, 160, -64, 168 }, { 64, 160, 194, 168 }, { -194, 168, -37, 176 }, { 37, 168, 194, 176 }, { -194, 176, 194, 184 }, { -194, 184, 194, 192 } },
    clear = { 0.05, 0.038, 0.025 },
    light = { amb = { 0.50, 0.43, 0.35 }, inf = { { 0.3, 0.9, 0.4, 0.55, 0.45, 0.32 } },
      pts = { { 0, 50, -110, 1.0, 0.72, 0.42 }, { 0, 60, 70, 1.0, 0.8, 0.55 } } },
  },
  look = {
    cam = { dist = 240, pitch = 0.90 },
    dust = { rate = 9, x0 = -170, z0 = -170, x1 = 170, z1 = 170, h = 44, c = { 1.0, 0.86, 0.62 }, a = 0.34, wind = 3 },
    pools = { { 0, -104, 34, c = { 1.0, 0.72, 0.4 }, a = 0.3 }, { 0, 60, 46, c = { 1.0, 0.84, 0.58 }, a = 0.24 } },
  },
  doors = {
    { id = "st_down5", x = -92, y = 0, z = -52, r = 10, to = { room = "plus:st_f4", entry = 2 } },
    { id = "st_up5", x = 92, y = 0, z = -50, r = 10, to = { room = "plus:st_f6", entry = 1 } },
  },
  npcs = {
    { id = "st_digger7", char = 43, x = -10, y = 0, z = 60, f = 0, trainer = "fos1.digger7", sight = 56, name = "fos1.digger7_name" },
    { id = "st_digger8", char = 29, x = -30, y = 0, z = -40, f = 270, trainer = "fos1.digger8", sight = 50, name = "fos1.digger8_name" },
  },
  zones = { { id = "st_wild5", x = 0, y = 0, z = 0, w = 280, d = 280, h = 40, table = "fos1.high", rate = 0.03 } },
  obstacles = {
    { id = "st5_s1", kind = "statue", trial = "st5", order = 5, of = 6, x = -128, y = 0, z = -10, f = 90, flag = "fos1.trial5", look = "fos1.teeth1", doneLine = "fos1.trial5_done" },
    { id = "st5_s2", kind = "statue", trial = "st5", order = 2, of = 6, x = -128, y = 0, z = 50, f = 90, flag = "fos1.trial5", look = "fos1.teeth2", doneLine = "fos1.trial5_done" },
    { id = "st5_s3", kind = "statue", trial = "st5", order = 6, of = 6, x = -50, y = 0, z = 124, f = 180, flag = "fos1.trial5", look = "fos1.teeth3", doneLine = "fos1.trial5_done" },
    { id = "st5_s4", kind = "statue", trial = "st5", order = 1, of = 6, x = 20, y = 0, z = 124, f = 180, flag = "fos1.trial5", look = "fos1.teeth4", doneLine = "fos1.trial5_done" },
    { id = "st5_s5", kind = "statue", trial = "st5", order = 4, of = 6, x = 128, y = 0, z = 60, f = 270, flag = "fos1.trial5", look = "fos1.teeth5", doneLine = "fos1.trial5_done" },
    { id = "st5_s6", kind = "statue", trial = "st5", order = 3, of = 6, x = 128, y = 0, z = 6, f = 270, flag = "fos1.trial5", look = "fos1.teeth6", doneLine = "fos1.trial5_done" },
    { id = "st5_gate", kind = "gate", x = 92, y = 0, z = -34, w = 56, d = 8, when = { flag = "fos1.trial5" }, look = "fos1.gate_look" },
  },
  triggers = {
    { id = "st5_tablet", x = 0, y = 0, z = -100, w = 40, d = 18, h = 30, script = "fos1.tablet5", uxHint = "clue" },
  },
  props = {
    { id = "st_hall", piece = "fossil1.sand_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "st_well", piece = "fossil1.stone_well", x = -92, y = 0, z = -92, f = 0, scale = 1 },
    { id = "st_stair", piece = "fossil1.stone_stair", x = 92, y = 0, z = -92, f = 0, scale = 1 },
    { id = "st_torch0", piece = "lights.barrel_lantern", x = -34, y = 0, z = -136, f = 0, scale = 1 },
    { id = "st_torch1", piece = "lights.barrel_lantern", x = 34, y = 0, z = -136, f = 0, scale = 1 },
    { id = "st_torch2", piece = "lights.barrel_lantern", x = -140, y = 0, z = -30, f = 0, scale = 1 },
    { id = "st_torch3", piece = "lights.barrel_lantern", x = 140, y = 0, z = -30, f = 0, scale = 1 },
    { id = "st_pen", piece = "fossil1.sand_pen_e", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "st5_sh", piece = "fossil1.fossil_shell", x = 0, y = 0, z = -124, f = 0, scale = 1 },
    { id = "st5_col", piece = "original3.ruin_column", x = 60, y = 0, z = 110, f = 0, scale = 1.2 },
    { id = "st_fos_root", piece = "fossil1.fossil_ribs", x = -112, y = 0, z = 110, f = 0, scale = 1.1 },
  },
  finds = {
    { id = "st_root", x = -78, z = 110, item = 93, n = 1 },
    { id = "st_5a", x = 126, z = 118, item = 68, n = 1, hidden = true },
  },
}
