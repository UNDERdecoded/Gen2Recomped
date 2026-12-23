-- COLOSSEUM+ RAYQUAZA round 3 room "plus:lq11_floor": THE RIME FLOOR (LQ11 "The Ice Vault", chapter E7; COLOSSEUM_PLUS.md 31.10).
-- An ice-slide floor of black ice laid on a 24 u grid (plus/spire/VaultRules.FLOOR) - NOT a rectangle: the cells outside the ice
-- are the cave's sculpted rock (plus/lava/LavaShape -> polish/PolishShape -> LavaRock), the ice one hm/HmGym11 `ice` sheet per
-- row run (a slide crosses from sheet to sheet), its outline drawn by legends/LegendLook's `ice` (rounded, soft). Nine
-- BOULDERS (blocked cells; the desert kit's boulders by reference) stop a slide; the REST STONE (F) in the middle and the
-- south ledge (S) / north landing (G) are floor. The best way is 7 slides (N E N W N E N); every reachable stop can still reach
-- the landing (VaultRules.noDeadEnd - the tests run it). Generated from VaultRules.layout (kit rayquaza3 lua2/floorgen.lua).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
return {
  kind = "room",
  id = "plus:lq11_floor",
  base = "M2_houseA_1F",
  title = "HIGHMESA - THE RIME FLOOR",
  -- 1 = in from the GLYPH SEAL (south); 2 = back down from the ICE VAULT (the north landing)
  entries = { { -36, 0, 232, 180 }, { 12, 0, -226, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -232, z0 = -280, x1 = 232, z1 = 280,
    wallH = -2,
    south = { h = -2, gaps = { { -54, -18 } }, porch = 28 },
    exitMark = true, -- polishD: the south doorway marked (posts, mat, daylight - polish/PolishExit)
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    plates = { { -48, 64, -24, 88, 0.4 }, { 0, -56, 24, -32, 0.4 }, { 0, -176, 24, -152, 0.4 } },
    blocks = { { 24, -128, 48, -104 }, { -72, -104, -48, -80 }, { 96, -104, 120, -80 }, { 48, -80, 72, -56 }, { -144, -56, -120, -32 }, { -96, -32, -72, -8 }, { 24, -8, 48, 16 }, { -48, 16, -24, 40 }, { 48, 40, 72, 64 } },   -- the BOULDERS (VaultRules.FLOOR '#')
    clear = { 0.02, 0.04, 0.07 },
    light = { amb = { 0.42, 0.52, 0.7 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.55, 0.78 } },
      pts = { { 0, 50, 0, 0.55, 0.75, 1.0, k = { 1, 0.003, 0.00006 } }, { -36, 30, 140, 0.7, 0.8, 1.0, k = { 1, 0.005, 0.00015 } },
        { 12, 30, -190, 0.7, 0.8, 1.0, k = { 1, 0.005, 0.00015 } } },
      fog = { 300, 1000, 0.04, 0.06, 0.09 } },
    terrain = { surfaces = { rock = ROCK, frost = ROCK }, sink = 6 },
    polish = { doorways = { { x = 12, z = -286, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 18, tint = { 196, 212, 236 } } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       faces = { inset = 5, peaks = 18, tint = { 170, 186, 214 } }, scree = { n = 2, r = 6, h = 5 } },
  },
  shape = {
    cell = 8, fill = "rock", tall = 60, low = 10, seed = 721, run = 30,
    open = { { 0, -152, 24, -128 }, { -96, -128, 96, -104 }, { -120, -104, 120, -80 }, { -120, -80, 120, -56 }, { -144, -56, 144, -32 }, { -120, -32, 120, -8 }, { -120, -8, 120, 16 }, { -96, 16, 96, 40 }, { -72, 40, 96, 64 }, { -48, 64, -24, 88 } },   -- every non-rock cell of the grid (exact)
    paths = {
      { pts = { { -36, 102 }, { -36, 180 }, { -30, 240 }, { -36, 280 } }, w = { 24, 44, 70, 60 } },   -- the south ledge's tunnel up from the seal
      { pts = { { 12, -162 }, { 12, -200 }, { 8, -250 }, { 12, -280 } }, w = { 24, 50, 80, 60 } },    -- the north landing
    },
    discs = { { -30, 240, 46 }, { 10, -232, 50 } },
  },
  obstacles = {
    { id = "lq11_ice1", kind = "ice", x = -36, y = 0, z = -116, w = 120, d = 24 },
    { id = "lq11_ice2", kind = "ice", x = 72, y = 0, z = -116, w = 48, d = 24 },
    { id = "lq11_ice3", kind = "ice", x = -96, y = 0, z = -92, w = 48, d = 24 },
    { id = "lq11_ice4", kind = "ice", x = 24, y = 0, z = -92, w = 144, d = 24 },
    { id = "lq11_ice5", kind = "ice", x = -36, y = 0, z = -68, w = 168, d = 24 },
    { id = "lq11_ice6", kind = "ice", x = 96, y = 0, z = -68, w = 48, d = 24 },
    { id = "lq11_ice7", kind = "ice", x = -60, y = 0, z = -44, w = 120, d = 24 },
    { id = "lq11_ice8", kind = "ice", x = 84, y = 0, z = -44, w = 120, d = 24 },
    { id = "lq11_ice9", kind = "ice", x = -108, y = 0, z = -20, w = 24, d = 24 },
    { id = "lq11_ice10", kind = "ice", x = 24, y = 0, z = -20, w = 192, d = 24 },
    { id = "lq11_ice11", kind = "ice", x = -48, y = 0, z = 4, w = 144, d = 24 },
    { id = "lq11_ice12", kind = "ice", x = 84, y = 0, z = 4, w = 72, d = 24 },
    { id = "lq11_ice13", kind = "ice", x = -72, y = 0, z = 28, w = 48, d = 24 },
    { id = "lq11_ice14", kind = "ice", x = 36, y = 0, z = 28, w = 120, d = 24 },
    { id = "lq11_ice15", kind = "ice", x = -12, y = 0, z = 52, w = 120, d = 24 },
    { id = "lq11_ice16", kind = "ice", x = 84, y = 0, z = 52, w = 24, d = 24 },
    { id = "lq11_floor_board", kind = "sign", x = -62, y = 0, z = 210, f = 0, look = "lq11.floor_sign", piece = "original3.signpost_old", color = { 190, 220, 245 } },
  },
  look = {
    cam = { dist = 320, pitch = 1.0 },   -- steeper: the whole field reads from the default camera
    cave = {
      pts = { { -230, 276 }, { -230, 60 }, { -230, -120 }, { -220, -250 }, { -160, -280 }, { -50, -280 }, { 50, -280 }, { 160, -280 },
        { 220, -250 }, { 230, -120 }, { 230, 60 }, { 230, 276 } },
      h = 200, over = 12, amp = 18, scale = 30, foot = 4, tile = 48, seed = 723, drips = 8,
      tex = ROCKWALL, crownTex = ROCKWALL, crown = 210, tint = { 150, 172, 210 }, topDark = 0.85,
      lip = { pts = { { -230, -26 }, { 26, 230 } }, z = 270, h = 6, r = 8 },
      apron = { z = 268, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    hideIce = true,
    ice = { { -98, -130, 26, -102, r = 1, soft = 0 }, { 46, -130, 98, -102, r = 1, soft = 0 }, { -122, -106, -70, -78, r = 1, soft = 0 }, { -50, -106, 98, -78, r = 1, soft = 0 }, { -122, -82, 50, -54, r = 1, soft = 0 }, { 70, -82, 122, -54, r = 1, soft = 0 }, { -122, -58, 2, -30, r = 1, soft = 0 }, { 22, -58, 146, -30, r = 1, soft = 0 }, { -122, -34, -94, -6, r = 1, soft = 0 }, { -74, -34, 122, -6, r = 1, soft = 0 }, { -122, -10, 26, 18, r = 1, soft = 0 }, { 46, -10, 122, 18, r = 1, soft = 0 }, { -98, 14, -46, 42, r = 1, soft = 0 }, { -26, 14, 98, 42, r = 1, soft = 0 }, { -74, 38, 50, 66, r = 1, soft = 0 }, { 70, 38, 98, 66, r = 1, soft = 0 } },   -- rayquaza3: the row sheets drawn as ONE field (each 2 u over its neighbours, square-cornered)
    frost = { { -36, 200, 40, 0.5 }, { 12, -210, 44, 0.55 }, { 12, -44, 20, 0.4 } },
    drifts = { { -80, 230, 16, 12, 7 }, { 60, -240, 18, 12, 8 }, { 150, 0, 16, 12, 6 }, { -160, -60, 16, 12, 6 } },
    crystals = { { -140, -110, 12 }, { 150, -110, 12 }, { -160, 40, 11 }, { 160, 60, 11, n = 4 }, { 40, -230, 14 } },
    sparkle = 12,
    pools = { { -36, 200, 40, c = { 0.7, 0.85, 1.0 }, a = 0.2 }, { 12, -44, 24, c = { 1.0, 0.85, 0.55 }, a = 0.22 }, { 12, -210, 50, c = { 0.7, 0.85, 1.0 }, a = 0.2 } },
    mist = { { 0, -40, 160, y = 2, c = { 0.8, 0.88, 1.0 }, a = 0.08, rise = 4, top = 40 } },
    grade = { 0.5, 0.68, 0.96, 0.07, vignette = 0.6 },
  },
  spire = { vault = true },
  npcs = {
    { id = "lq11_shale", char = 108, x = 12, y = 0, z = -214, f = 180, trainer = "lq11.shale", sight = 60, name = "lq11.shale_name" },
  },
  triggers = {
    { id = "lq11_floor_in", x = -36, y = 0, z = 200, w = 60, d = 12, script = "lq11.floor_in", when = { flag = "lq11.floor_scene", is = false } },
    { id = "lq11_floor_done_at", x = 12, y = 0, z = -170, w = 24, d = 12, script = "lq11.floor_done" },
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = 4, y = 0, z = 227, f = 225, scale = 0.74, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = -94, y = 0, z = 196, f = 165, scale = 0.59, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = -38, y = 0, z = 150, f = 270, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = 20, y = 0, z = 172, f = 255, scale = 0.62, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = -92, y = 0, z = 172, f = 345, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = -116, y = 0, z = 213, f = 210, scale = 0.71, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "lq11_boulder1", piece = "legends.standing_stone", x = 36, y = 0, z = -116, f = 67, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder2", piece = "legends.standing_stone", x = -60, y = 0, z = -92, f = 134, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder3", piece = "legends.standing_stone", x = 108, y = 0, z = -92, f = 201, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder4", piece = "legends.standing_stone", x = 60, y = 0, z = -68, f = 268, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder5", piece = "legends.standing_stone", x = -132, y = 0, z = -44, f = 335, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder6", piece = "legends.standing_stone", x = -84, y = 0, z = -20, f = 42, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder7", piece = "legends.standing_stone", x = 36, y = 0, z = 4, f = 109, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder8", piece = "legends.standing_stone", x = -36, y = 0, z = 28, f = 176, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_boulder9", piece = "legends.standing_stone", x = 60, y = 0, z = 52, f = 243, scale = 0.45, solid = false }, -- polishD
    { id = "lq11_floor_rest", piece = "desert.rock_flat_b", x = 12, y = 0, z = -44, f = 0, scale = 0.35, solid = false },
    { id = "lq11_floor_lamp1", piece = "lights.barrel_lantern", x = -60, y = 0, z = 180, f = 0, solid = false },
    { id = "lq11_floor_lamp2", piece = "lights.barrel_lantern", x = 40, y = 0, z = -246, f = 0, solid = false },
    { id = "lq11_floor_rope", piece = "original2.rope_coil", x = -14, y = 0, z = 220, f = 0, solid = false },
  },
  finds = {
    { id = "lq11_floor_f1", x = 36, z = -246, item = 21, n = 2 },   -- HYPER POTION x2 on the north landing
  },
  doors = {
    { id = "to_caves", x = -36, y = 0, z = 268, r = 10, to = { room = "plus:lq11_caves", entry = 2 } },
    { id = "to_vault", x = 12, y = 0, z = -268, r = 10, to = { room = "plus:lq11_vault", entry = 1 } },
  },
}
