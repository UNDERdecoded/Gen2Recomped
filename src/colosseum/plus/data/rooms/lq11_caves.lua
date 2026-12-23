-- COLOSSEUM+ RAYQUAZA round 3 room "plus:lq11_caves": THE COLD CAVES under HIGHMESA's north face (LQ11 "The Ice Vault",
-- chapter E7; COLOSSEUM_PLUS.md 9 #17, 31.10). Blue ice over black rock: the NORTHREACH's cavern rock by reference (the Deep
-- Rime's D2_magma_1 rock, legends/LegendLook's cold look: frost, drifts, icicles, crystals, a low roof), sculpted
-- (plus/lava/LavaShape -> polish/PolishShape cave -> LavaRock). The plan is no box: the cleft's tunnel down from the camp
-- (south), a winding passage north with three side ALCOVES for the CARVED TABLETS, RIME's diggers' camp in the east bay (tents,
-- a generator, their chalk crib, DIGGER DRIFT), the passage east to the DEEP RIME's seal (the NORTHREACH's door), and at the
-- north end THE GLYPH SEAL - a round stone door with three carved rings.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
local OPEN = { flag = "lq11.seal_open" }
local SHUT = { flag = "lq11.seal_open", is = false }
return {
  kind = "room",
  id = "plus:lq11_caves",
  base = "M2_houseA_1F",
  title = "HIGHMESA - THE COLD CAVES",
  -- 1 = down the cleft from the WINDWARD CAMP (south); 2 = back through the RIME floor's door (north, behind the seal);
  -- 3 = in from the DEEP RIME's seal (the NORTHREACH, east)
  entries = { { 0, 0, 300, 180 }, { 0, 0, -196, 180 }, { 186, 0, -60, 270 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -220, z0 = -270, x1 = 220, z1 = 340,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    plates = { { -60, -250, 60, -200, 0.5 } },                       -- the seal's threshold
    levels = { { 90, 70, 190, 150, 8 } },                             -- the diggers' camp on a shelf
    ramps = { { 66, 90, 90, 130, 0, 8, axis = "x" } },
    clear = { 0.02, 0.04, 0.07 },
    light = { amb = { 0.42, 0.5, 0.66 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.55, 0.78 } },
      pts = { { 0, 40, 280, 0.6, 0.75, 1.0, k = { 1, 0.004, 0.0001 } }, { 140, 30, 110, 1.0, 0.7, 0.4, k = { 1, 0.005, 0.00015 } },
        { 0, 40, -200, 0.55, 0.8, 1.0, k = { 1, 0.004, 0.0001 } }, { -150, 30, 140, 0.6, 0.8, 1.0, k = { 1, 0.006, 0.0002 } },
        { -150, 30, -90, 0.6, 0.8, 1.0, k = { 1, 0.006, 0.0002 } }, { 150, 30, -30, 0.6, 0.8, 1.0, k = { 1, 0.006, 0.0002 } } },
      fog = { 300, 1000, 0.04, 0.06, 0.09 } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK },
      sink = 6,
      lumps = { { x = -190, z = 230, r = 12, h = 12 }, { x = 190, z = 220, r = 12, h = 12 }, { x = -60, z = 60, r = 9, h = 10 } },
    },
    polish = { doorways = { { x = 0, z = -274, y = 0, f = 0, kind = "rock", w = 28, h = 32, depth = 12, tint = { 196, 212, 236 } }, { x = 224, z = -60, y = 0, f = 270, kind = "rock", w = 26, h = 30, depth = 18, tint = { 196, 212, 236 } } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = { inset = 5, peaks = 18, tint = { 170, 186, 214 } }, scree = { n = 2, r = 6, h = 5 },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 84, low = 14, seed = 711, run = 30,
    open = { { 90, 70, 190, 150 }, { 66, 90, 90, 130 }, { -60, -250, 60, -200 } },
    paths = {
      { pts = { { 0, 340 }, { 10, 290 }, { -12, 240 }, { 6, 190 } }, w = { 56, 62, 80, 100 } },                     -- the cleft's tunnel
      { pts = { { 6, 190 }, { -30, 130 }, { 10, 60 }, { -20, -10 }, { 10, -90 }, { 0, -160 }, { 0, -210 } }, w = { 90, 70, 80, 64, 70, 80, 110 } }, -- the passage north
      { pts = { { -30, 140 }, { -100, 150 }, { -156, 140 } }, w = { 52, 56, 70 } },                                 -- tablet 1's alcove (west)
      { pts = { { 10, 70 }, { 60, 100 }, { 100, 110 } }, w = { 60, 70, 80 } },                                       -- up to the diggers' camp (east bay)
      { pts = { { -10, -10 }, { -90, -40 }, { -160, -60 } }, w = { 50, 56, 66 } },                                  -- tablet 2's alcove (west)
      { pts = { { 10, -90 }, { 90, -70 }, { 160, -60 }, { 200, -60 } }, w = { 56, 60, 64, 60 } },                   -- east to the DEEP RIME (tablet 3 on the way)
    },
    discs = { { -156, 140, 38 }, { 140, 110, 56 }, { -160, -60, 38 }, { 130, -66, 36 }, { 0, -205, 70 }, { -50, 200, 30 } },
    pillars = { { -40, 60, 10 }, { 50, -150, 9 } },
  },
  look = {
    cam = { dist = 260, pitch = 0.8 },
    cave = {
      pts = { { -220, 336 }, { -220, 60 }, { -220, -120 }, { -210, -240 }, { -160, -270 }, { -50, -270 }, { 50, -270 }, { 160, -270 },
        { 210, -240 }, { 220, -120 }, { 220, 60 }, { 220, 336 } },
      h = 200, over = 12, amp = 18, scale = 30, foot = 4, tile = 48, seed = 713, drips = 10,
      tex = ROCKWALL, crownTex = ROCKWALL, crown = 210, tint = { 150, 172, 210 }, topDark = 0.85,
      lip = { pts = { { -220, -26 }, { 26, 220 } }, z = 330, h = 6, r = 8 },
      apron = { z = 328, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCKWALL,
    rubble = { { -196, 240, 12, 8, s = 3.2 }, { 196, 230, 12, 8, s = 3.2 }, { -120, -230, 10, 7, s = 3 }, { 130, -230, 10, 7, s = 3 } },
    frost = { { 0, 280, 46, 0.5 }, { -156, 140, 30, 0.5 }, { -160, -60, 30, 0.5 }, { 130, -66, 28, 0.45 }, { 0, -205, 60, 0.6 }, { 0, 60, 40, 0.4 } },
    drifts = { { -60, 230, 16, 12, 7 }, { 60, 220, 15, 12, 8 }, { -100, -200, 22, 14, 9 }, { 100, -210, 22, 14, 9 }, { 170, 90, 14, 10, 6 } },
    -- rayquaza4: icicles in short irregular CLUSTERS hanging from the roof line along the walls (round 3 had one straight row in mid-air)
    icicles = { { -137, -262, -122, -261, 193, 4, 26 }, { -72, -265, -47, -270, 192, 3, 32 }, { 0, -268, 19, -267, 200, 6, 30 }, { 56, -260, 83, -263, 185, 5, 25 }, { 136, -253, 163, -246, 183, 5, 26 }, { -212, -129, -211, -110, 182, 4, 23 }, { 214, -121, 213, -98, 184, 5, 23 }, { -200, 32, -200, 47, 169, 3, 37 }, { 205, 20, 206, 39, 169, 5, 24 } },
    crystals = { { -40, -240, 20, n = 5 }, { 40, -240, 20, n = 5 }, { -170, 160, 12 }, { -176, -80, 12 }, { 150, -90, 11 }, { -60, 0, 10, n = 4 } },
    sparkle = 8,
    pools = { { 0, 280, 50, c = { 0.7, 0.85, 1.0 }, a = 0.2 }, { 140, 110, 50, c = { 1.0, 0.75, 0.45 }, a = 0.24 }, { -156, 140, 30, c = { 0.8, 0.9, 1.0 }, a = 0.2 },
      { -160, -60, 30, c = { 0.8, 0.9, 1.0 }, a = 0.2 }, { 130, -66, 30, c = { 0.8, 0.9, 1.0 }, a = 0.2 }, { 0, -210, 70, c = { 0.55, 0.8, 1.0 }, a = 0.22, when = SHUT },
      { 0, -210, 70, c = { 1.0, 0.9, 0.6 }, a = 0.24, when = OPEN } },
    mist = { { 0, -200, 70, y = 2, c = { 0.8, 0.88, 1.0 }, a = 0.1, rise = 6, top = 80 } },
    glows = {
      { -36, 22, -224, 10, c = { 0.6, 0.85, 1.0 }, a = 0.5, pulse = 2 }, { 0, 26, -230, 10, c = { 0.6, 0.85, 1.0 }, a = 0.5, pulse = 2.4 },
      { 36, 22, -224, 10, c = { 0.6, 0.85, 1.0 }, a = 0.5, pulse = 2.8 },
      { 0, 40, -236, 40, c = { 1.0, 0.85, 0.45 }, a = 0.4, pulse = 1, when = OPEN },
      { 150, 20, 110, 14, c = { 1.0, 0.6, 0.25 }, a = 0.55, pulse = 3 },
    },
    grade = { 0.5, 0.68, 0.96, 0.07, vignette = 0.6 },
  },
  -- the round stone door (plus/deeplab shutter: it rolls into the rock when the seal opens)
  deep = { shutters = { { id = "lq11_door", x0 = -30, z0 = -258, x1 = 30, z1 = -244, open = OPEN, h = 50 } } },
  spire = { vault = true },
  obstacles = {
    { id = "lq11_caves_board", kind = "sign", x = -50, y = 0, z = 250, f = 0, look = "lq11.floor_sign", piece = "original3.signpost_old", color = { 190, 220, 245 } },
  },
  npcs = {
    { id = "lq11_drift", char = 108, x = 120, y = 8, z = 96, f = 270, trainer = "lq11.drift", sight = 60, name = "lq11.drift_name" },
  },
  triggers = {
    { id = "lq11_caves_in", x = 0, y = 0, z = 250, w = 80, d = 12, script = "lq11.caves_in", when = { flag = "lq11.caves_scene", is = false } },
    { id = "lq11_tablet1_at", x = -150, y = 0, z = 140, w = 16, d = 16, script = "lq11.tablet1" },
    { id = "lq11_tablet2_at", x = -152, y = 0, z = -60, w = 16, d = 16, script = "lq11.tablet2" },
    { id = "lq11_tablet3_at", x = 130, y = 0, z = -72, w = 16, d = 16, script = "lq11.tablet3" },
    { id = "lq11_crib_at", x = 156, y = 8, z = 134, w = 14, d = 10, script = "lq11.crib", uxHint = "clue" },
    { id = "lq11_aid_at", x = 170, y = 8, z = 84, w = 10, d = 10, script = "lq11.first_aid", uxHint = "heal" },
    { id = "lq11_ring1_at", x = -36, y = 0, z = -212, w = 12, d = 10, script = "lq11.ring1", uxHint = "hand" },
    { id = "lq11_ring2_at", x = 0, y = 0, z = -218, w = 12, d = 10, script = "lq11.ring2", uxHint = "hand" },
    { id = "lq11_ring3_at", x = 36, y = 0, z = -212, w = 12, d = 10, script = "lq11.ring3", uxHint = "hand" },
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = 40, y = 0, z = 295, f = 270, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = -55, y = 0, z = 221, f = 195, scale = 0.59, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = -69, y = 0, z = 197, f = 60, scale = 0.68, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = 40, y = 0, z = 183, f = 30, scale = 0.61, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = 119, y = 0, z = 230, f = 45, scale = 0.96, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = -119, y = 0, z = 230, f = 120, scale = 0.50, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- the GLYPH SEAL: the round door's jambs, the three ring stones, the diggers' broken tools
    { id = "lq11_seal", piece = "desert.rock_flat_b", x = 0, y = 0, z = -250, f = 0, scale = 1.3, solid = false },
    { id = "lq11_seal_w", piece = "desert.stone_peak_c", x = -60, y = 0, z = -252, f = 20, scale = 1.2 },
    { id = "lq11_seal_e", piece = "desert.stone_peak_a", x = 60, y = 0, z = -252, f = 340, scale = 1.2 },
    { id = "lq11_ring1", piece = "desert.rock_stack", x = -36, y = 0, z = -228, f = 0, scale = 0.45, solid = false },
    { id = "lq11_ring2", piece = "desert.rock_stack", x = 0, y = 0, z = -234, f = 60, scale = 0.5, solid = false },
    { id = "lq11_ring3", piece = "desert.rock_stack", x = 36, y = 0, z = -228, f = 120, scale = 0.45, solid = false },
    { id = "lq11_tools", piece = "original2.rope_coil", x = -50, y = 0, z = -212, f = 30, solid = false },
    { id = "lq11_drill", piece = "cipher_lab.steel_cylinder", x = 52, y = 0, z = -214, f = 0, scale = 0.6, solid = false },
    -- the CARVED TABLETS in their alcoves
    { id = "lq11_tablet1", piece = "desert.rock_flat_b", x = -172, y = 0, z = 144, f = 90, scale = 0.6, solid = false },
    { id = "lq11_tablet2", piece = "desert.rock_flat_b", x = -176, y = 0, z = -60, f = 90, scale = 0.6, solid = false },
    { id = "lq11_tablet3", piece = "desert.rock_flat_b", x = 140, y = 0, z = -90, f = 0, scale = 0.6, solid = false },
    { id = "lq11_alc_lamp1", piece = "lights.barrel_lantern", x = -144, y = 0, z = 164, f = 0, solid = false },
    { id = "lq11_alc_lamp2", piece = "lights.barrel_lantern", x = -148, y = 0, z = -40, f = 0, solid = false },
    { id = "lq11_alc_lamp3", piece = "lights.barrel_lantern", x = 110, y = 0, z = -86, f = 0, solid = false },
    -- RIME's diggers' camp on the east shelf
    { id = "lq11_tent1", piece = "original.camp_tent", x = 170, y = 8, z = 110, f = 270, scale = 0.9 },
    { id = "lq11_tent2", piece = "original.camp_tent", x = 120, y = 8, z = 140, f = 200, scale = 0.8 },
    { id = "lq11_gen", piece = "cipher_lab.generator", x = 176, y = 8, z = 76, f = 270, scale = 0.55 },
    { id = "lq11_crib", piece = "original3.signpost_old", x = 156, y = 8, z = 142, f = 0, scale = 0.9 },
    { id = "lq11_crates", piece = "under.crate_stack", x = 100, y = 8, z = 76, f = 0, scale = 0.5 },
    { id = "lq11_aid", piece = "interiors.crate_stack_small", x = 180, y = 8, z = 90, f = 0, scale = 0.6, solid = false },
    { id = "lq11_camp_lamp", noSeat = true, piece = "lights.red_light_bar", x = 186, y = 36, z = 110, f = 270, solid = false },
    { id = "lq11_brazier", piece = "original.campfire", x = 140, y = 8, z = 110, f = 0, solid = false },
    -- the cleft's tunnel and the passage
    { id = "lq11_caves_lamp", piece = "lights.barrel_lantern", x = -34, y = 0, z = 270, f = 0, solid = false },
    { id = "lq11_caves_lamp2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 262, f = 0, solid = false },
    { id = "lq11_rope", piece = "original2.rope_coil", x = 30, y = 0, z = 200, f = 0, solid = false },
    { id = "lq11_east_lamp", piece = "lights.barrel_lantern", x = 186, y = 0, z = -40, f = 0, solid = false },
  },
  finds = {
    { id = "lq11_caves_f1", x = -176, z = 160, item = 212, n = 1 },                  -- NEVERMELTICE in tablet 1's alcove
    { id = "lq11_caves_f2", x = -178, z = -76, item = 25, n = 1, hidden = true },    -- MAX REVIVE in tablet 2's alcove (hidden)
  },
  doors = {
    { id = "to_camp", x = 0, y = 0, z = 332, r = 10, to = { room = "plus:e6_camp", entry = 3 } },
    { id = "to_floor", x = 0, y = 0, z = -262, r = 10, to = { room = "plus:lq11_floor", entry = 1 }, when = OPEN },
    { id = "to_rime", x = 206, y = 0, z = -60, r = 10, to = { room = "plus:ice_cave2", entry = 1, at = { 0, -186, 180 } } },
  },
}
