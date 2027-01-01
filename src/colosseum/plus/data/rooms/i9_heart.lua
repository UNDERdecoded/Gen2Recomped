-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26) room "plus:i9_heart": B5 THE HEARTVEIN (chapter I9, quests/i9.lua). A
-- cathedral geode round the HEARTSTONE, the mother crystal of the mountain - gold at the root, two-thirds violet above from the
-- ring of six INVERSION EMITTERS. mine/MineShapes: the winding way in (south) past two crystal side chambers, the HEART
-- chamber, CAIRN's catwalk north, the ore-cart siding north-east where the escape starts.
-- The beats (quests/i9.lua): C4 CAIRN on arrival (heart_in) -> WARDEN SKARN on the way in -> REFINER-ADMIN CAIRN, a double (Shadow
-- SALAMENCE + Shadow SLOWKING) -> THE RELIGHT (A at the Heartstone with Rui: any lead works, a LIGHT / RADIANT one gets its own
-- line) -> C5 the collapse, Cairn's cart, the chase out -> the sunset arrest by DEPUTY RHEA at the claim yard -> C6 the dawn.
-- After the relight the stone shows gold (heartstone_gold, i9.relit). Original models: brightvein.heartstone / _gold / emitter.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local DARK = { flag = "i9.relit", is = false }
local LIT = { flag = "i9.relit" }
local VIO = { 0.62, 0.32, 0.95 }
local G = { 1.0, 0.8, 0.36 }
local props = {
  { id = "ht_stone", piece = "brightvein.heartstone", x = 0, y = 0, z = -40, f = 0, scale = 1.25, when = DARK },
  { id = "ht_stone_gold", piece = "brightvein.heartstone_gold", x = 0, y = 0, z = -40, f = 0, scale = 1.25, when = LIT },
  { id = "ht_catwalk", piece = "crawler.catwalk", x = 0, y = 0, z = -190, f = 0, scale = 1.0 },
  { id = "ht_cart", piece = "brightvein.ore_cart", x = 236, y = 0, z = -250, f = 40, scale = 0.9 },
  { id = "ht_cart2", piece = "brightvein.ore_cart_empty", x = 206, y = 0, z = -222, f = 40, scale = 0.9 },
  { id = "ht_shore1", piece = "brightvein.timber_set", x = 180, y = 0, z = -186, f = 50, scale = 1.0, solid = false },
  -- the side chambers: untouched gold (west), harvested scars (east)
  { id = "ht_crys_w1", piece = "brightvein.crystal_l", x = -196, y = 0, z = 186, f = 120, scale = 0.9 },
  { id = "ht_crys_w2", piece = "brightvein.spire", x = -170, y = 0, z = 160, f = 40, scale = 0.9 },
  { id = "ht_scar_e1", piece = "brightvein.scar", x = 196, y = 0, z = 150, f = 260, solid = false },
  { id = "ht_shadow_e1", piece = "brightvein.shadow_m", x = 170, y = 0, z = 130, f = 20, scale = 0.8, solid = false },
  { id = "ht_lan1", piece = "brightvein.lantern", x = 40, y = 0, z = 240, f = 0 },
  { id = "ht_crys_s1", piece = "brightvein.crystal_m", x = -40, y = 0, z = 150, f = 300, scale = 0.8, solid = false },
}
-- the ring of six emitters round the stone (radius 100), each aimed at it
local glows = {
  { 0, 30, -40, 46, c = VIO, a = 0.36, pulse = 1.4, when = DARK }, { 0, 12, -40, 40, c = G, a = 0.3, pulse = 2.2 },
  { 0, 50, -40, 50, c = G, a = 0.4, pulse = 1.6, when = LIT },
  { -196, 16, 186, 18, c = G, a = 0.4, pulse = 2.6 }, { -170, 22, 160, 16, c = G, a = 0.36, pulse = 3 },
}
local RING = { { 50, 47 }, { 100, -40 }, { 50, -127 }, { -50, -127 }, { -100, -40 }, { -50, 47 } } -- (30 + 60k degrees, r 100)
for k = 0, 5 do
  local x, z = RING[k + 1][1], RING[k + 1][2]
  props[#props + 1] = { id = "ht_emit" .. k, piece = "brightvein.emitter", x = x, y = 0, z = z, f = (k * 60 + 210) % 360, scale = 0.9 }
  glows[#glows + 1] = { x, 30, z, 10, c = VIO, a = 0.5, pulse = 1 + k * 0.15, when = DARK }
end
return {
  kind = "room",
  id = "plus:i9_heart",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B5 THE HEARTVEIN",
  densityClass = "cave",
  entries = { { 0, 0, 262, 180 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 150,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.012, 0.008, 0.02 },
    light = { amb = { 0.3, 0.26, 0.34 }, inf = { { 0.2, 0.9, 0.4, 0.56, 0.44, 0.6 } },
      pts = { { 0, 60, -40, 0.9, 0.6, 1.0 }, { -186, 40, 176, 1.0, 0.82, 0.42 }, { 240, 40, -250, 1.0, 0.7, 0.4 }, { 0, 40, 250, 1.0, 0.7, 0.4 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 6, peaks = 28, tint = { 150, 130, 160 } },
      scree = { n = 1.0, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.06, 0.04, 0.09, 0.12 } },
  look = {
    dust = { rate = 10, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 90, c = { 0.9, 0.75, 1.0 }, a = 0.32, wind = 0.5 },
    mist = { { 0, 0, -40, y = 3, c = { 0.34, 0.24, 0.42 }, a = 0.18 } },
    glows = glows,
    grade = { 1.0, 0.94, 1.04, 0.06, vignette = 0.5 },
  },
  obstacles = {
    { id = "ht_sign", kind = "sign", x = 36, y = 0, z = 214, f = 0, look = "i9.sign_heart", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "ht_skarn", char = 43, x = 20, y = 0, z = 140, f = 180, trainer = "i9.skarn", sight = 60, name = "i9.skarn_name" },
    { id = "ht_cairn", char = 23, x = 0, y = 0, z = -170, f = 0, trainer = "i9.cairn", sight = 90, name = "i9.cairn_name", when = { flag = "i9.relit", is = false } },
    -- cpmine7: B5's other trainers (5 on this level now): the two crystal side chambers + the cart siding (a double)
    -- (br7: ILSE at -176,188 stood inside crystal_l's collider -> -132,220)
    { id = "ht_ilse", char = 23, x = -132, y = 0, z = 220, f = 270, trainer = "i9.ilse", sight = 50, name = "i9.ilse_name" },
    { id = "ht_voss", char = 43, x = 168, y = 0, z = 160, f = 270, trainer = "i9.voss", sight = 50, name = "i9.voss_name" },
    { id = "ht_siding", char = 43, x = 240, y = 0, z = -284, f = 200, trainer = "i9.siding", sight = 50, name = "i9.siding_name" },
  },
  triggers = {
    { id = "i9_heart_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.heart_in", walkIn = true },
    { id = "i9_relight", x = 0, y = 0, z = 0, w = 40, d = 14, script = "i9.relight", walkIn = false },
  },
  props = props,
  finds = {
    { id = "ht_f1", x = -158, z = 206, item = 109, n = 2 },                    -- STAR PIECE x2 (the untouched west chamber) -- cpmine7: was -206,196 inside the crystal / wall (br7: unreachable)
  },
  doors = {
    { id = "to_cradles", x = 0, y = 0, z = 300, r = 12, to = { room = "plus:i9_cradles", entry = 2 } },
  },
}
