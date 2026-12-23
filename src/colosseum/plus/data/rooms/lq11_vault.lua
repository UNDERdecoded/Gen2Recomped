-- COLOSSEUM+ RAYQUAZA round 3 room "plus:lq11_vault": THE ICE VAULT (LQ11 "The Ice Vault", chapter E7; COLOSSEUM_PLUS.md
-- 9 #17, 31.10). A domed hall of ice over black rock (the NORTHREACH's cavern rock by reference, sculpted - LavaShape ->
-- PolishShape -> LavaRock; legends/LegendLook's cold look): the way in from the RIME FLOOR (south), RIME's working camp in the
-- west bay (her tent, crates, the diggers' kettle - a rest), the FROST BRAND's engine in the east bay (the Cipher lab's
-- generator / pipes by reference - its core is the TAKEOVER: a LIGHT POKeMON douses it), the barrier of frost-light it feeds
-- across the inner vault (plus/deeplab shutter), and the inner vault on a raised dais: REGICE in a cage of frost-light (the
-- disc's battle model by reference - plus/lava/LavaField captives), RIME before it.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
local BRANDED = { flag = "lq11.done", is = false }
local DARK = { flag = "lq11.brand_out" }
local HOT = { flag = "lq11.brand_out", is = false }
return {
  kind = "room",
  id = "plus:lq11_vault",
  base = "M2_houseA_1F",
  title = "HIGHMESA - THE ICE VAULT",
  -- 1 = up from the RIME FLOOR (south)
  entries = { { 0, 0, 220, 180 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -230, z0 = -280, x1 = 230, z1 = 280,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    plates = { { -90, -230, 90, -110, 0.55 } },
    levels = { { -90, -230, 90, -110, 10 } },                                -- the inner vault's dais
    ramps = { { -40, -110, 40, -84, 10, 0, axis = "z" } },
    clear = { 0.02, 0.04, 0.07 },
    light = { amb = { 0.42, 0.52, 0.7 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.55, 0.78 } },
      pts = { { 0, 60, -170, 0.55, 0.75, 1.0, k = { 1, 0.003, 0.00006 } }, { -140, 30, 40, 1.0, 0.7, 0.4, k = { 1, 0.005, 0.00015 } },
        { 150, 30, 20, 0.7, 0.4, 1.0, k = { 1, 0.005, 0.00015 } }, { 0, 40, 160, 0.7, 0.8, 1.0, k = { 1, 0.005, 0.00015 } } },
      fog = { 300, 1000, 0.04, 0.06, 0.09 } },
    terrain = { surfaces = { rock = ROCK, frost = ROCK }, sink = 6,
      lumps = { { x = -190, z = 220, r = 12, h = 12 }, { x = 190, z = 210, r = 12, h = 12 } } },
    polish = { faces = { inset = 5, peaks = 18, tint = { 170, 186, 214 } }, scree = { n = 2, r = 6, h = 5 } },
  },
  shape = {
    cell = 8, fill = "rock", tall = 90, low = 14, seed = 731, run = 30,
    open = { { -90, -230, 90, -110 }, { -40, -110, 40, -84 } },
    paths = {
      { pts = { { 0, 280 }, { -10, 220 }, { 8, 150 }, { 0, 60 }, { 0, -90 } }, w = { 60, 80, 110, 150, 140 } },
      { pts = { { -20, 60 }, { -100, 40 }, { -160, 50 } }, w = { 80, 90, 80 } },     -- RIME's camp (west bay)
      { pts = { { 20, 40 }, { 100, 20 }, { 160, 24 } }, w = { 80, 90, 80 } },       -- the FROST BRAND (east bay)
    },
    discs = { { 0, -170, 110 }, { -150, 50, 56 }, { 156, 24, 54 }, { 0, 100, 90 } },
    pillars = { { -80, 150, 12 }, { 90, 140, 11 }, { -120, -60, 12 }, { 120, -70, 12 } },
  },
  look = {
    cam = { dist = 280, pitch = 0.82 },
    cave = {
      pts = { { -230, 276 }, { -230, 60 }, { -230, -120 }, { -220, -250 }, { -160, -280 }, { -50, -280 }, { 50, -280 }, { 160, -280 },
        { 220, -250 }, { 230, -120 }, { 230, 60 }, { 230, 276 } },
      h = 230, over = 12, amp = 18, scale = 30, foot = 4, tile = 48, seed = 733, drips = 12,
      tex = ROCKWALL, crownTex = ROCKWALL, crown = 240, tint = { 150, 172, 210 }, topDark = 0.8,
      lip = { pts = { { -230, -26 }, { 26, 230 } }, z = 270, h = 6, r = 8 },
      apron = { z = 268, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    frost = { { 0, -170, 90, 0.6 }, { -150, 50, 40, 0.45 }, { 0, 160, 50, 0.5 } },
    drifts = { { -70, 220, 16, 12, 7 }, { 70, 214, 16, 12, 7 }, { -100, -240, 22, 14, 9 }, { 100, -240, 22, 14, 9 } },
    -- rayquaza4: icicles in short irregular CLUSTERS hanging from the roof line along the walls (round 3 had one straight row in mid-air)
    icicles = { { -157, -268, -142, -267, 217, 4, 26 }, { -108, -270, -83, -273, 218, 3, 32 }, { -49, -276, -30, -275, 228, 6, 30 }, { 6, -278, 33, -273, 217, 5, 25 }, { 64, -270, 91, -273, 217, 5, 26 }, { 130, -268, 149, -263, 214, 4, 23 }, { -211, -191, -208, -168, 208, 5, 23 }, { -213, -87, -214, -72, 193, 3, 37 }, { 210, -160, 213, -179, 199, 5, 24 }, { 218, -73, 213, -46, 196, 6, 36 }, { -201, -245, -178, -226, 209, 3, 38 }, { 178, -223, 197, -240, 203, 5, 23 } },
    crystals = { { -60, -240, 20, n = 6 }, { 60, -240, 20, n = 6 }, { -170, -40, 14 }, { 170, -60, 14 }, { -40, 150, 10, n = 4 }, { 50, 140, 10, n = 4 } },
    sparkle = 14,
    pools = { { 0, -170, 90, c = { 0.6, 0.3, 1.0 }, a = 0.22, when = HOT }, { 0, -170, 90, c = { 0.6, 0.85, 1.0 }, a = 0.22, when = DARK },
      { -150, 50, 44, c = { 1.0, 0.75, 0.45 }, a = 0.24 }, { 156, 24, 44, c = { 0.7, 0.35, 1.0 }, a = 0.26, when = HOT } },
    mist = { { 0, -170, 90, y = 10, c = { 0.75, 0.6, 1.0 }, a = 0.12, rise = 6, top = 90, when = HOT } },
    glows = {
      { 160, 30, 20, 20, c = { 0.7, 0.3, 1.0 }, a = 0.55, pulse = 2.2, when = HOT },            -- the brand's core
      { 0, 50, -170, 60, c = { 0.65, 0.3, 1.0 }, a = 0.3, pulse = 1.4, when = { all = { HOT, BRANDED } } },
      { 0, 50, -170, 60, c = { 0.6, 0.85, 1.0 }, a = 0.26, pulse = 1.0, when = { all = { DARK, BRANDED } } },
      { -150, 18, 50, 14, c = { 1.0, 0.6, 0.25 }, a = 0.5, pulse = 3 },
    },
    grade = { 0.5, 0.66, 0.96, 0.07, vignette = 0.6 },
  },
  -- REGICE in the cage of frost-light over the dais (the disc's battle model by reference)
  lava = {
    ns = "lq11",
    captives = { { id = "regice", species = 402, x = 0, y = 10, z = -180, f = 0, mh = 64, when = BRANDED } },
    conduits = {
      { pts = { { 150, 20, 20 }, { 120, 30, -40 }, { 60, 40, -120 }, { 10, 40, -170 } }, r = 3, lit = DARK },   -- the brand's feed into the cage
    },
  },
  -- the barrier of frost-light across the dais' stair (plus/deeplab shutter): it falls when the brand is dark
  deep = { shutters = { { id = "lq11_barrier", x0 = -60, z0 = -88, x1 = 60, z1 = -74, open = DARK, h = 40 } } },
  spire = { vault = true },
  npcs = {
    { id = "lq11_rime", char = 75, x = 0, y = 10, z = -126, f = 180, talk = "lq11.talk_rime", name = "lq11.rime_name", when = { flag = "lq11.rime_gone", is = false } },
  },
  triggers = {
    { id = "lq11_vault_in", x = 0, y = 0, z = 190, w = 80, d = 12, script = "lq11.vault_in", when = { flag = "lq11.vault_scene", is = false } },
    { id = "lq11_brand_at", x = 140, y = 0, z = 24, w = 14, d = 12, script = "lq11.brand", uxHint = "light" },
    { id = "lq11_barrier_at", x = 0, y = 0, z = -64, w = 60, d = 8, script = "lq11.barrier_shut", when = HOT },
    { id = "lq11_vault_aid", x = -170, y = 0, z = 70, w = 10, d = 10, script = "lq11.first_aid", uxHint = "heal" },
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = -60, y = 0, z = 164, f = 225, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = 56, y = 0, z = 160, f = 60, scale = 0.55, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = -55, y = 0, z = 141, f = 165, scale = 0.59, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = 66, y = 0, z = 132, f = 285, scale = 0.57, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = -122, y = 0, z = 196, f = 195, scale = 1.02, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = -82, y = 0, z = 127, f = 270, scale = 0.64, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- the FROST BRAND's engine (east bay)
    { id = "lq11_brand", piece = "cipher_lab.generator", x = 176, y = 0, z = 20, f = 270, scale = 0.8 },
    { id = "lq11_brand_pipes", piece = "cipher_lab.machine_pipes", x = 170, y = 0, z = 60, f = 270, scale = 0.6 },
    { id = "lq11_brand_cyl", piece = "cipher_lab.steel_cylinder", x = 176, y = 0, z = -16, f = 0, scale = 0.7, solid = false },
    { id = "lq11_brand_lamp", noSeat = true, piece = "lights.red_light_bar", x = 190, y = 40, z = 24, f = 270, solid = false },
    { id = "lq11_barrier", piece = "cipher_lab.pipe_post_b", x = -64, y = 0, z = -80, f = 0, solid = false },
    { id = "lq11_barrier_e", piece = "cipher_lab.pipe_post_b", x = 64, y = 0, z = -80, f = 0, solid = false },
    -- RIME's camp (west bay)
    { id = "lq11_rime_tent", piece = "original.camp_tent", x = -176, y = 0, z = 40, f = 90, scale = 0.9 },
    { id = "lq11_rime_crates", piece = "under.crate_stack", x = -170, y = 0, z = 0, f = 0, scale = 0.55 },
    { id = "lq11_rime_box", piece = "cipher_lab.metal_crate", x = -130, y = 0, z = 80, f = 20, scale = 0.6 },
    { id = "lq11_rime_kettle", piece = "original.campfire", x = -136, y = 0, z = 40, f = 0, solid = false },
    { id = "lq11_rime_aid", piece = "interiors.crate_stack_small", x = -184, y = 0, z = 76, f = 0, scale = 0.6, solid = false },
    -- the inner vault: the cage posts round the dais, the vault's carvings
    { id = "lq11_cage_w", piece = "original3.ruin_column", x = -70, y = 10, z = -200, f = 0, scale = 1.0 },
    { id = "lq11_cage_e", piece = "original3.ruin_column", x = 70, y = 10, z = -200, f = 30, scale = 1.0 },
    { id = "lq11_cage_nw", piece = "original3.ruin_column", x = -40, y = 10, z = -226, f = 60, scale = 0.8 },
    { id = "lq11_cage_ne", piece = "original3.ruin_column", x = 40, y = 10, z = -226, f = 90, scale = 0.8 },
    { id = "lq11_vault_lamp1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 180, f = 0, solid = false },
    { id = "lq11_vault_lamp2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 180, f = 0, solid = false },
  },
  finds = {
    { id = "lq11_vault_f1", x = -186, z = 20, item = 212, n = 1, hidden = true },   -- NEVERMELTICE behind RIME's crates (hidden)
  },
  doors = {
    { id = "to_floor", x = 0, y = 0, z = 268, r = 10, to = { room = "plus:lq11_floor", entry = 2 } },
  },
}
