-- COLOSSEUM+ room "plus:st_f7" (FOS1, user 2026-12-30: "a sand tower with fossils in it ... a tall tower with many floors enemies ... made of
-- sandstone ... floors with cracks that if stepped on twice you fall through to the floor below and puzzles for getting to the top"):
-- THE COILSTONE TOWER on R1, floor 7 of 7 - THE OPEN CROWN: MADAM QUARRY and the seven FOSSILS - Wes can carry two, then the tower falls.
-- Original layout; surfaces by reference, stairs and fossils from the original theme fossil1.
local M1 = function(px, tile) return { room = "M1_out", mat = 1, px = px, tile = tile } end
local TRIM = M1({ 192, 404, 256, 150 }, 44)
return {
  kind = "room",
  id = "plus:st_f7",
  base = "M1_houseA_1F",
  title = "COILSTONE TOWER: THE CROWN",
  entries = { { -92, 0, 132, 0 } },
  ground = {
    seatProps = true,
    drawn = "own", -- (one original model is the floor and the wall: fossil1.sand_crown; the blocks keep Wes inside the ring)
    kind = "hall", x0 = -194, z0 = -194, x1 = 194, z1 = 190,
    wallH = 14,
    south = { h = 9, gaps = {  }, porch = 0 },
    dress = { floor = M1({ 192, 404, 256, 150 }, 72), wall = M1({ 0, 596, 176, 220 }, 52), trim = TRIM, band = { room = "M1_out", mat = 1, px = { 0, 448, 192, 52 }, tile = 40, h = 8 }, plate = M1({ 192, 128, 256, 128 }, 44) },
    walls = {  },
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
    { id = "st_down7", x = -92, y = 0, z = 100, r = 10, to = { room = "plus:st_f6", entry = 2 } },
  },
  npcs = {
    { id = "st_quarry", char = 93, x = 20, y = 0, z = -30, f = 0, talk = "fos1.talk_quarry", name = "fos1.quarry_name", when = { flag = "fos1.beat_quarry", is = false } },
  },
  obstacles = {
  },
  triggers = {
    { id = "st_dig_claw", x = -104, y = 0, z = -14, w = 30, d = 26, h = 30, script = "fos1.pick_claw", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_claw", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st_dig_helix", x = -74, y = 0, z = -68, w = 30, d = 26, h = 30, script = "fos1.pick_helix", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_helix", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st_dig_dome", x = -30, y = 0, z = -96, w = 30, d = 26, h = 30, script = "fos1.pick_dome", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_dome", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st_dig_amber", x = 20, y = 0, z = -102, w = 30, d = 26, h = 30, script = "fos1.pick_amber", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_amber", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st_dig_root", x = 66, y = 0, z = -84, w = 30, d = 26, h = 30, script = "fos1.pick_root", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_root", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st_dig_horn", x = 106, y = 0, z = -46, w = 30, d = 26, h = 30, script = "fos1.pick_horn", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_horn", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st_dig_shell", x = 118, y = 0, z = 6, w = 30, d = 26, h = 30, script = "fos1.pick_shell", when = { all = { { flag = "fos1.beat_quarry" }, { flag = "fos1.fos_shell", is = false }, { flag = "fos1.fallen", is = false } } }, uxHint = "clue" },
    { id = "st7_top", x = 0, y = 0, z = 20, w = 260, d = 14, h = 30, script = "fos1.crown", when = { flag = "fos1.beat_quarry", is = false } },
  },
  props = {
    { id = "st_hall", piece = "fossil1.sand_crown", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "st_well", piece = "fossil1.stone_well", x = -92, y = 0, z = 60, f = 0, scale = 1 },
    { id = "st_torch0", piece = "lights.barrel_lantern", x = -34, y = 0, z = -136, f = 0, scale = 1 },
    { id = "st_torch1", piece = "lights.barrel_lantern", x = 34, y = 0, z = -136, f = 0, scale = 1 },
    { id = "st_torch2", piece = "lights.barrel_lantern", x = -140, y = 0, z = -30, f = 0, scale = 1 },
    { id = "st_torch3", piece = "lights.barrel_lantern", x = 140, y = 0, z = -30, f = 0, scale = 1 },
    { id = "st7_c1", piece = "original3.ruin_column", x = -128, y = 0, z = 20, f = 0, scale = 1.5 },
    { id = "st7_c2", piece = "original3.ruin_column", x = 124, y = 0, z = 70, f = 0, scale = 1.2 },
    { id = "st7_cr", piece = "outskirt.crate_weathered_a", x = 104, y = 0, z = 120, f = 20, scale = 1 },
    { id = "st7_cr2", piece = "outskirt.crate_weathered_b", x = 72, y = 0, z = 128, f = 50, scale = 1 },
    { id = "st_fos_claw", piece = "fossil1.fossil_claw", x = -104, y = 0, z = -30, f = 0, scale = 0.95, when = { flag = "fos1.fos_claw", is = false } },
    { id = "st_fos_helix", piece = "fossil1.fossil_helix", x = -74, y = 0, z = -84, f = 0, scale = 0.95, when = { flag = "fos1.fos_helix", is = false } },
    { id = "st_fos_dome", piece = "fossil1.fossil_dome", x = -30, y = 0, z = -112, f = 0, scale = 0.95, when = { flag = "fos1.fos_dome", is = false } },
    { id = "st_fos_amber", piece = "fossil1.fossil_amber", x = 20, y = 0, z = -118, f = 0, scale = 0.95, when = { flag = "fos1.fos_amber", is = false } },
    { id = "st_fos_root", piece = "fossil1.fossil_root", x = 66, y = 0, z = -100, f = 0, scale = 0.95, when = { flag = "fos1.fos_root", is = false } },
    { id = "st_fos_horn", piece = "fossil1.fossil_horn", x = 106, y = 0, z = -62, f = 0, scale = 0.95, when = { flag = "fos1.fos_horn", is = false } },
    { id = "st_fos_shell", piece = "fossil1.fossil_shell2", x = 118, y = 0, z = -10, f = 0, scale = 0.95, when = { flag = "fos1.fos_shell", is = false } },
  },
  finds = {
    { id = "st_7a", x = 124, z = 100, item = 110, n = 2 },
  },
}
