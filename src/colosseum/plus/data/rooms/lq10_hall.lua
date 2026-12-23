-- COLOSSEUM+ RAYQUAZA round 4 room "plus:lq10_hall": THE STONE STAIR under the Sable Deep's SUNKEN SHRINE (LQ10 "The Rock
-- Vault", chapter E7; COLOSSEUM_PLUS.md 9 #17, 31.12). Past the shrine's ROCK VAULT SEAL (DEEP DESERT r1's gate; plus/spire/SpireLink
-- adds its door at content load): red sandstone and rock by reference (Pyrite's rock, Phenac's flagstones), sculpted (LavaShape ->
-- PolishShape cave -> LavaRock, the triplanar picture). The plan is no box: the stair's tunnel down from the shrine (south), a
-- winding passage north with three side ALCOVES for the vault-script TABLETS, CRAG's diggers' camp on the east shelf (tents, a
-- generator, their chalk crib, DIGGER TALUS), a blind east alcove, and at the north end the ROCK VAULT's GLYPH SEAL - three rings.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 }
local ROCKWALL = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local PLATE = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local OPEN = { flag = "lq10.seal_open" }
local SHUT = { flag = "lq10.seal_open", is = false }
return {
  kind = "room",
  id = "plus:lq10_hall",
  base = "M2_houseA_1F",
  title = "THE ROCK VAULT - THE STONE STAIR",
  -- 1 = down the stair from the SUNKEN SHRINE (south); 2 = back through the GALLERY's door (north, behind the seal);
  entries = { { 0, 0, 300, 180 }, { 0, 0, -196, 180 } },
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
    clear = { 0.05, 0.03, 0.02 },
    light = { amb = { 0.56, 0.46, 0.4 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.55, 0.78 } },
      pts = { { 0, 40, 280, 0.6, 0.75, 1.0, k = { 1, 0.004, 0.0001 } }, { 140, 30, 110, 1.0, 0.7, 0.4, k = { 1, 0.005, 0.00015 } },
        { 0, 40, -200, 0.55, 0.8, 1.0, k = { 1, 0.004, 0.0001 } }, { -150, 30, 140, 0.6, 0.8, 1.0, k = { 1, 0.006, 0.0002 } },
        { -150, 30, -90, 0.6, 0.8, 1.0, k = { 1, 0.006, 0.0002 } }, { 150, 30, -30, 0.6, 0.8, 1.0, k = { 1, 0.006, 0.0002 } } },
      fog = { 300, 1000, 0.08, 0.06, 0.04 } },
    terrain = {
      surfaces = { rock = ROCK, dust = ROCK },
      sink = 6,
      lumps = { { x = -190, z = 230, r = 12, h = 12 }, { x = 190, z = 220, r = 12, h = 12 }, { x = -60, z = 60, r = 9, h = 10 } },
    },
    polish = { doorways = { { x = 0, z = -274, y = 0, f = 0, kind = "rock", w = 28, h = 32, depth = 12 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = { inset = 5, peaks = 18, tint = { 206, 156, 124 } }, scree = { n = 2, r = 6, h = 5 },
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
      { pts = { { 10, -90 }, { 90, -70 }, { 160, -60 }, { 200, -60 } }, w = { 56, 60, 64, 60 } },                   -- the blind east alcove (tablet 3 on the way)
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
      tex = ROCKWALL, crownTex = ROCKWALL, crown = 210, tint = { 206, 160, 128 }, topDark = 0.85,
      lip = { pts = { { -220, -26 }, { 26, 220 } }, z = 330, h = 6, r = 8 },
      apron = { z = 328, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCKWALL,
    rubble = { { -196, 240, 12, 8, s = 3.2 }, { 196, 230, 12, 8, s = 3.2 }, { -120, -230, 10, 7, s = 3 }, { 130, -230, 10, 7, s = 3 } },
    dust = { rate = 8, x0 = -200, z0 = -260, x1 = 200, z1 = 260, h = 40, c = { 0.95, 0.85, 0.7 }, a = 0.3, wind = 2 },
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
    grade = { 1.0, 0.82, 0.62, 0.06, vignette = 0.6 },
  },
  -- the round stone door (plus/deeplab shutter: it rolls into the rock when the seal opens)
  deep = { shutters = { { id = "lq10_door", x0 = -30, z0 = -258, x1 = 30, z1 = -244, open = OPEN, h = 50 } } },
  spire = { vault = true },
  obstacles = {
    { id = "lq10_hall_board", kind = "sign", x = -26, y = 0, z = 250, f = 0, look = "lq10.hall_sign", piece = "original3.signpost_old", color = { 230, 200, 160 } },
  },
  npcs = {
    { id = "lq10_talus", char = 108, x = 120, y = 8, z = 96, f = 270, trainer = "lq10.talus", sight = 60, name = "lq10.talus_name" },
  },
  triggers = {
    { id = "lq10_hall_in", x = 0, y = 0, z = 250, w = 80, d = 12, script = "lq10.hall_in", when = { flag = "lq10.hall_scene", is = false } },
    { id = "lq10_tablet1_at", x = -150, y = 0, z = 140, w = 16, d = 16, script = "lq10.tablet1" },
    { id = "lq10_tablet2_at", x = -152, y = 0, z = -60, w = 16, d = 16, script = "lq10.tablet2" },
    { id = "lq10_tablet3_at", x = 130, y = 0, z = -72, w = 16, d = 16, script = "lq10.tablet3" },
    { id = "lq10_crib_at", x = 156, y = 8, z = 134, w = 14, d = 10, script = "lq10.crib", uxHint = "clue" },
    { id = "lq10_aid_at", x = 170, y = 8, z = 84, w = 10, d = 10, script = "lq10.first_aid", uxHint = "heal" },
    { id = "lq10_ring1_at", x = -36, y = 0, z = -212, w = 12, d = 10, script = "lq10.ring1", uxHint = "hand" },
    { id = "lq10_ring2_at", x = 0, y = 0, z = -218, w = 12, d = 10, script = "lq10.ring2", uxHint = "hand" },
    { id = "lq10_ring3_at", x = 36, y = 0, z = -212, w = 12, d = 10, script = "lq10.ring3", uxHint = "hand" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_stack", x = 40, y = 0, z = 295, f = 0, scale = 0.52, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -55, y = 0, z = 221, f = 120, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_h", x = -69, y = 0, z = 197, f = 150, scale = 0.94, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.rock_shards", x = 40, y = 0, z = 183, f = 45, scale = 0.84, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_pair_low", x = 119, y = 0, z = 230, f = 300, scale = 1.16, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_stack", x = -119, y = 0, z = 230, f = 240, scale = 0.63, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- the GLYPH SEAL: the round door's jambs, the three ring stones, the diggers' broken tools
    { id = "lq10_seal", piece = "desert.rock_flat_b", x = 0, y = 0, z = -250, f = 0, scale = 1.3, solid = false },
    { id = "lq10_seal_w", piece = "desert.stone_peak_c", x = -60, y = 0, z = -252, f = 20, scale = 1.2 },
    { id = "lq10_seal_e", piece = "desert.stone_peak_a", x = 60, y = 0, z = -252, f = 340, scale = 1.2 },
    { id = "lq10_ring1", piece = "desert.rock_stack", x = -36, y = 0, z = -228, f = 0, scale = 0.45, solid = false },
    { id = "lq10_ring2", piece = "desert.rock_stack", x = 0, y = 0, z = -234, f = 60, scale = 0.5, solid = false },
    { id = "lq10_ring3", piece = "desert.rock_stack", x = 36, y = 0, z = -228, f = 120, scale = 0.45, solid = false },
    { id = "lq10_tools", piece = "original2.rope_coil", x = -50, y = 0, z = -212, f = 30, solid = false },
    { id = "lq10_drill", piece = "cipher_lab.steel_cylinder", x = 52, y = 0, z = -214, f = 0, scale = 0.6, solid = false },
    -- the CARVED TABLETS in their alcoves
    { id = "lq10_tablet1", piece = "desert.rock_flat_b", x = -172, y = 0, z = 144, f = 90, scale = 0.6, solid = false },
    { id = "lq10_tablet2", piece = "desert.rock_flat_b", x = -176, y = 0, z = -60, f = 90, scale = 0.6, solid = false },
    { id = "lq10_tablet3", piece = "desert.rock_flat_b", x = 140, y = 0, z = -90, f = 0, scale = 0.6, solid = false },
    { id = "lq10_alc_lamp1", piece = "lights.barrel_lantern", x = -144, y = 0, z = 164, f = 0, solid = false },
    { id = "lq10_alc_lamp2", piece = "lights.barrel_lantern", x = -148, y = 0, z = -40, f = 0, solid = false },
    { id = "lq10_alc_lamp3", piece = "lights.barrel_lantern", x = 110, y = 0, z = -86, f = 0, solid = false },
    -- CRAG's diggers' camp on the east shelf
    { id = "lq10_tent1", piece = "original.camp_tent", x = 170, y = 8, z = 110, f = 270, scale = 0.9 },
    { id = "lq10_tent2", piece = "original.camp_tent", x = 120, y = 8, z = 140, f = 200, scale = 0.8 },
    { id = "lq10_gen", piece = "cipher_lab.generator", x = 176, y = 8, z = 76, f = 270, scale = 0.55 },
    { id = "lq10_crib", piece = "original3.signpost_old", x = 156, y = 8, z = 142, f = 0, scale = 0.9 },
    { id = "lq10_crates", piece = "under.crate_stack", x = 100, y = 8, z = 76, f = 0, scale = 0.5 },
    { id = "lq10_aid", piece = "interiors.crate_stack_small", x = 180, y = 8, z = 90, f = 0, scale = 0.6, solid = false },
    { id = "lq10_camp_lamp", noSeat = true, piece = "lights.red_light_bar", x = 186, y = 36, z = 110, f = 270, solid = false },
    { id = "lq10_brazier", piece = "original.campfire", x = 140, y = 8, z = 110, f = 0, solid = false },
    -- the cleft's tunnel and the passage
    { id = "lq10_hall_lamp", piece = "lights.barrel_lantern", x = -34, y = 0, z = 270, f = 0, solid = false },
    { id = "lq10_hall_lamp2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 262, f = 0, solid = false },
    { id = "lq10_rope", piece = "original2.rope_coil", x = 30, y = 0, z = 200, f = 0, solid = false },
  },
  finds = {
    { id = "lq10_hall_f1", x = -176, z = 160, item = 213, n = 1 },                  -- HARD STONE in tablet 1's alcove
    { id = "lq10_hall_f2", x = -178, z = -76, item = 25, n = 1, hidden = true },    -- MAX REVIVE in tablet 2's alcove (hidden)
  },
  doors = {
    { id = "to_shrine", x = 0, y = 0, z = 332, r = 10, to = { room = "plus:desert_ruin", entry = 1, at = { 0, -200, 180 } } },
    { id = "to_floor", x = 0, y = 0, z = -262, r = 10, to = { room = "plus:lq10_quarry", entry = 1 }, when = OPEN },
  },
}
