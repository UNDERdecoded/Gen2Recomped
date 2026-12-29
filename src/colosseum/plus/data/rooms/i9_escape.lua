-- COLOSSEUM+ CPLUS-MINE-7 (cpmine7, user 2026-12-26: "a short playable cart ride" in the collapse, can't be failed) room
-- "plus:i9_escape": THE ESCAPE - the haulage line out of the collapsing Heartvein (chapter I9, quests/i9.lua relight). One
-- long serpentine rail drift (mine/MineShapes paths[1]), four switchback passes up to the portal and the sunset. Ride-only:
-- mine/MineCart7 puts Wes + Rui in the empty cart (es_cart), CAIRN in his laden cart ahead (es_cart_c / es_cairn), drops the
-- falling rock (es_rock*) across one of the twin tracks ahead and lets the player LEAN left / right; a hit only shakes the cart
-- and slows it - every ride reaches the portal. No door: the script warps on to the claim yard (the sunset arrest).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local G = { 1.0, 0.8, 0.36 }
local SUN = { 1.0, 0.62, 0.3 }
local props = {
  { id = "es_cart", piece = "brightvein.ore_cart_empty", x = 250, y = 0, z = -292, f = 270, scale = 0.9, solid = false },
  { id = "es_cart_c", piece = "brightvein.ore_cart", x = 190, y = 0, z = -246, f = 270, scale = 0.9, solid = false },
  -- shoring + lanterns at the bends (the readable beats of the ride), crystals breaking out of the walls lower down
  { id = "es_shore1", piece = "brightvein.timber_set", x = 100, y = 0, z = -244, f = 90, scale = 1.0, solid = false },
  { id = "es_shore2", piece = "brightvein.timber_set", x = -100, y = 0, z = -246, f = 90, scale = 1.0, solid = false },
  { id = "es_shore3", piece = "brightvein.timber_set", x = 90, y = 0, z = -86, f = 90, scale = 1.0, solid = false },
  { id = "es_shore4", piece = "brightvein.timber_set", x = -90, y = 0, z = 74, f = 90, scale = 1.0, solid = false },
  { id = "es_shore5", piece = "brightvein.timber_set", x = 60, y = 0, z = 242, f = 90, scale = 1.0, solid = false },
  { id = "es_lan1", piece = "brightvein.lantern", x = -236, y = 0, z = -236, f = 0 },
  { id = "es_lan2", piece = "brightvein.lantern", x = 238, y = 0, z = -60, f = 0 },
  { id = "es_lan3", piece = "brightvein.lantern", x = -236, y = 0, z = 100, f = 0 },
  { id = "es_lan4", piece = "brightvein.lantern", x = 150, y = 0, z = 262, f = 0 },
  { id = "es_crys1", piece = "brightvein.crystal_m", x = -30, y = 0, z = -268, f = 200, scale = 0.7, solid = false },
  { id = "es_crys2", piece = "brightvein.crystal_s", x = 40, y = 0, z = -116, f = 30, scale = 0.8, solid = false },
  { id = "es_crys3", piece = "brightvein.crystal_m", x = -40, y = 0, z = 98, f = 120, scale = 0.7, solid = false },
  { id = "es_scar1", piece = "brightvein.scar", x = -150, y = 0, z = -66, f = 10, scale = 0.7, solid = false },
}
-- the falling rock: parked inside the rock between the first two passes until MineCart7 drops each one ahead of the cart
for i = 1, 7 do
  props[#props + 1] = { id = "es_rock" .. i, piece = "desert.rock_shards", x = -60 + i * 16, y = -400, z = -168, f = i * 47, scale = 1.0, solid = false } -- (m7c: 0.55 read too small at ride speed) -- cpmine8 (phone P95): parked under the floor (out of the frame, not drawn) until MineCart7 places each one as it falls (was y 0 inside the rock: 7 draws a frame)
end
local glows = {
  { -236, 20, -236, 14, c = G, a = 0.4, pulse = 2.4 }, { 238, 20, -60, 14, c = G, a = 0.4, pulse = 2.6 },
  { -236, 20, 100, 14, c = G, a = 0.4, pulse = 2.2 }, { 150, 20, 262, 14, c = G, a = 0.4, pulse = 2.8 },
  { 180, 30, 318, 40, c = SUN, a = 0.55, pulse = 3.0 }, -- the portal: sunset light pouring in
}
return {
  kind = "room",
  id = "plus:i9_escape",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - THE ESCAPE",
  densityClass = "cave",
  entries = { { 250, 0, -292, 270 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 120,
    south = { h = 9, gaps = { { 150, 210 } }, porch = 20 },
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.05, 0.03, 0.03 },
    light = { amb = { 0.34, 0.28, 0.3 }, inf = { { 0.2, 0.9, 0.4, 0.6, 0.46, 0.4 } },
      pts = { { -236, 40, -236, 1.0, 0.72, 0.4 }, { 238, 40, -60, 1.0, 0.72, 0.4 }, { -236, 40, 100, 1.0, 0.72, 0.4 },
        { 150, 40, 262, 1.0, 0.72, 0.4 }, { 180, 60, 320, 1.0, 0.6, 0.32 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 6, peaks = 24, tint = { 150, 128, 120 } },
      scree = { n = 1.0, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.09, 0.06, 0.05, 0.14 } },
  look = {
    dust = { rate = 26, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 90, c = { 0.85, 0.72, 0.6 }, a = 0.4, wind = 1.2 }, -- (the collapse's dust)
    glows = glows,
    grade = { 1.04, 0.96, 0.92, 0.06, vignette = 0.55 },
  },
  obstacles = {},
  npcs = {
    { id = "es_cairn", char = 23, x = 190, y = 0, z = -246, f = 270, name = "i9.cairn_name" }, -- (rides his cart: MineCart7 carries him)
  },
  triggers = {},
  props = props,
  finds = {},
  doors = {},
}
