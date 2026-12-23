-- COLOSSEUM+ LIGHT round 4 room "plus:e9_beams": THE RELIC DEPTHS, upper room 2 - THE BEAM HALL (chapter E9, COLOSSEUM_PLUS.md
-- 3.5 "light-beam puzzles carried by Light POKeMON", 7.12). A tall hall: one shaft of daylight falls through a crack onto
-- the carved SUN STONE, which throws a beam north along the floor (plus/light/LightDepths.BEAM: the grid below is the
-- same table - keep them together):
--   * five MIRROR STONES (a b c d e) send the beam on the way each one faces; they turn only for a LIGHT lead (tier >= 1);
--   * the DARK STONE (k) drinks the beam that runs straight on; the CRYSTAL (x) takes it only on its cut sides (E / W);
--   * the crystal lit (+ flag e9.beam): the north slab sinks - the way to the SHIFTING HALL;
--   * the PRISM ALCOVE (east wall) answers only an IRIDESCENT lead (tier >= 3): TM29 PSYCHIC + Glow;
--   * REMNANT DELVER BRENN (sh73 Shadow WOBBUFFET), a week of pushing stones that would not move.
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local MOSSWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 322, 256, 316 }, tile = 70 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local BEAM = { flag = "e9.beam" }
local function mirror(x, z) return { x = x, z = z, w = 6, d = 5, h = 30, f = 0, g = "eye", gy = 17, gs = 4, lit = BEAM, moss = { 170, 184, 150 } } end
return {
  kind = "room",
  id = "plus:e9_beams",
  base = "M1_houseA_1F",
  title = "BEAM HALL",
  -- 1 = in from the sealed stair (south); 2 = back from the shifting hall (north)
  entries = { { 0, 0, 176, 180 }, { 0, 0, -200, 0 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "cave", x0 = -150, z0 = -258, x1 = 150, z1 = 200,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = PAVE },
    blocks = {
      { -150, -258, -20, -224 }, { 20, -258, 150, -224 },
      { -150, 170, -120, 200 }, { 120, 170, 150, 200 },
      -- the SUN STONE, the five MIRROR STONES, the DARK STONE, the CRYSTAL (solid)
      { -8, 134, 8, 146 },
      { -7, 35, 7, 45 }, { -107, 35, -93, 45 }, { 93, 35, 107, 45 }, { -107, -115, -93, -105 }, { 93, -115, 107, -105 },
      { -9, -46, 9, -34 }, { -8, -116, 8, -104 },
    },
    clear = { 0.015, 0.018, 0.02 },
    light = { amb = { 0.24, 0.25, 0.28 }, inf = { { 0.2, 0.95, 0.3, 0.55, 0.52, 0.5 } },
      pts = { { 0, 90, 140, 1.0, 0.88, 0.6 }, { 0, 40, -110, 0.7, 0.85, 1.0 }, { -120, 24, 0, 0.75, 0.56, 0.32 }, { 120, 24, 0, 0.75, 0.56, 0.32 },
        { 140, 20, 150, 0.8, 0.7, 0.9 }, { 0, 30, -200, 0.8, 0.7, 0.5 } } },
    polish = {
      faces = false,
      surfaces = { moss = MOSS, pave = PAVE },
      patches = { { x = -120, z = 150, r = 24, s = "moss", tint = { 160, 176, 140 } }, { x = 124, z = -170, r = 22, s = "moss", tint = { 160, 176, 140 } } },
      relief = { seed = 83, noise = { amp = 1.2, scale = 36 },
        mounds = { { -136, 180, 16, 14, 3 }, { 136, 180, 16, 14, 3 }, { -136, -216, 18, 16, 3.5 }, { 136, -216, 18, 16, 3.5 }, { -140, -40, 12, 50, 3 }, { 140, -40, 12, 50, 3 } },
        flat = { { 0, -216, 26 }, { 0, 176, 26 }, { 0, 140, 16 }, { 0, 40, 14 }, { -100, 40, 14 }, { 100, 40, 14 }, { -100, -110, 14 }, { 100, -110, 14 }, { 0, -40, 14 }, { 0, -110, 14 } },
        shade = { k = 0.35 } },
    },
  },
  look = {
    cam = { dist = 220, pitch = 0.66 }, -- (higher than the Hollow's: the beam's whole path on screen)
    cave = {
      pts = { { -150, 220 }, { -150, 120 }, { -150, 0 }, { -148, -150 }, { -138, -206 }, { -110, -228 }, { -24, -230 }, { -22, -254 },
        { 22, -254 }, { 24, -230 }, { 110, -228 }, { 138, -206 }, { 148, -150 }, { 150, 0 }, { 150, 120 }, { 150, 220 } },
      h = 130, over = 44, amp = 12, scale = 28, foot = 3, tile = 60, seed = 29, drips = 30,
      tex = ROCK, crownTex = ROCK, crown = 140, tint = { 210, 212, 218 }, topDark = 0.86,
      lip = { pts = { { -160, -26 }, { 26, 160 } }, z = 204, h = 6, r = 8 },
      apron = { z = 202, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = SLAB },
    },
    -- the beam (plus/light/LightHollow draws it from LightDepths.trace): its height, the crystal's place
    beam = { y = 14, crystal = { 0, -110 } },
    stoneTex = PALE,
    stones = {
      { x = 0, z = 140, w = 7, d = 6, h = 34, f = 0, g = "sun", gy = 20, gs = 5, lit = { any = { { flag = "e9.seen_beam" }, BEAM } }, moss = { 170, 184, 150 } },
      mirror(0, 40), mirror(-100, 40), mirror(100, 40), mirror(-100, -110), mirror(100, -110),
      { x = 0, z = -40, w = 8, d = 6, h = 26, f = 0, g = "stone", gy = 14, gs = 4, col = { 90, 80, 120 } },
      { x = 0, z = -110, w = 7, d = 6, h = 32, f = 0, g = "star", gy = 18, gs = 5, lit = BEAM, col = { 190, 230, 255 } },
    },
    plinthTex = PALE,
    plinths = { { x = 0, z = 140, r = 11 }, { x = 0, z = 40, r = 10 }, { x = -100, z = 40, r = 10 }, { x = 100, z = 40, r = 10 }, { x = -100, z = -110, r = 10 },
      { x = 100, z = -110, r = 10 }, { x = 0, z = -40, r = 11 }, { x = 0, z = -110, r = 11 } },
    -- the floor: worn flags; the beam's old channels (a carved ring round the crystal)
    flags = { x0 = -146, z0 = -226, x1 = 146, z1 = 196, size = 18, gap = 0.9, h = 0.55, tilt = 0.04, crack = 0.3, missing = 0.08,
      tex = SLAB, cell = 0.34, tint = { 210, 210, 204 }, seed = 33, moss = 0.08, mossTint = { 190, 206, 176 },
      keep = { { 0, 140, 12 }, { 0, 40, 11 }, { -100, 40, 11 }, { 100, 40, 11 }, { -100, -110, 11 }, { 100, -110, 11 }, { 0, -40, 12 }, { 0, -110, 26 } } },
    ring = { x = 0, z = -110, r = 20, w = 6, h = 0.7, tex = CARVED, kerb = STONEWALL, tint = { 220, 228, 240 } },
    alcoveTex = CARVED,
    alcoves = { { x = 149.2, z = 150, f = 270, w = 16, h = 22, sill = 8 }, { x = -149.2, z = 150, f = 90, w = 14, h = 20, sill = 8 },
      { x = -148.6, z = -120, f = 90, w = 14, h = 20, sill = 8 }, { x = 148.6, z = -60, f = 270, w = 14, h = 20, sill = 8 } },
    rubbleTex = ROCK,
    rubble = { { -134, 186, 12, 8, s = 4 }, { 134, 186, 12, 8, s = 4 }, { -132, -214, 12, 8, s = 4 }, { 132, -214, 12, 8, s = 4 },
      { -140, 60, 8, 6, s = 3 }, { 140, 100, 8, 6, s = 3 }, { -140, -180, 8, 5, s = 3 }, { 140, -140, 8, 5, s = 3 }, { 46, -218, 6, 4, s = 2.4 }, { -46, -218, 6, 4, s = 2.4 } },
    rootTex = MOSSWALL,
    roots = { { pts = { { -150, 20 }, { -132, 12 }, { -122, 20 } }, r0 = 4.5, r1 = 1.1, sink = 0.5, tint = { 170, 160, 140 } },
      { pts = { { 150, 60 }, { 134, 70 }, { 124, 64 } }, r0 = 4.5, r1 = 1.1, sink = 0.5, seed = 4, tint = { 170, 160, 140 } } },
    carvings = {
      { x = 0, y = 34, z = -227.6, f = 0, s = 14, g = "sun", lit = BEAM, frame = true },
      { x = -149.4, y = 60, z = 40, f = 90, s = 20, g = "eye", glow = 0.4, frame = true },
      { x = 149.4, y = 60, z = 40, f = 270, s = 20, g = "rings", glow = 0.4, frame = true },
      { x = 148.8, y = 26, z = 150, f = 270, s = 5, g = "star", lit = { flag = "e9.prism" }, col = { 255, 180, 240 } },
    },
    glows = {
      { 0, 30, 140, 18, c = { 1.0, 0.92, 0.65 }, a = 0.35, pulse = 0.8 },
      { 0, 18, -110, 22, c = { 0.75, 0.92, 1.0 }, a = 0.4, pulse = 1.5, when = BEAM },
      { 142, 18, 150, 7, c = { 1.0, 0.6, 0.95 }, a = 0.45, pulse = 2.2 }, { -143, 16, 150, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.6 },
      { -142, 16, -120, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.3 }, { 142, 16, -60, 6, c = { 1.0, 0.75, 0.4 }, a = 0.5, pulse = 2.9 },
    },
    shafts = { { 0, 140, 12, 150, a = 0.16, c = { 255, 240, 200 } } },
    flies = { { -130, -210, 130, 180, 14, 6, 30, c = { 230, 230, 255 } } },
    motes = { -40, 100, 40, 180, 16, 120, c = { 255, 236, 180 } },
    mist = { { 0, -110, 40, y = 2, c = { 0.6, 0.7, 0.85 }, a = 0.1 }, { -100, 100, 50, y = 2, c = { 0.5, 0.5, 0.55 }, a = 0.08 } },
  },
  obstacles = {
    { id = "e9_beam_gate", kind = "gate", x = 0, y = 0, z = -232, w = 40, d = 6, look = "e9.beam_gate", when = BEAM },
  },
  npcs = {
    { id = "e9_brenn", char = 31, x = -60, y = 0, z = 100, f = 90, trainer = "e9.brenn", sight = 70, name = "e9.brenn_name" },
  },
  triggers = {
    { id = "e9_beam_in", x = 0, y = 0, z = 166, w = 40, d = 10, script = "e9.beam" },
    { id = "e9_m_a", x = 0, y = 0, z = 56, w = 8, d = 6, script = "e9.mirror_a" },
    { id = "e9_m_b", x = -100, y = 0, z = 56, w = 8, d = 6, script = "e9.mirror_b" },
    { id = "e9_m_c", x = 100, y = 0, z = 56, w = 8, d = 6, script = "e9.mirror_c" },
    { id = "e9_m_d", x = -100, y = 0, z = -94, w = 8, d = 6, script = "e9.mirror_d" },
    { id = "e9_m_e", x = 100, y = 0, z = -94, w = 8, d = 6, script = "e9.mirror_e" },
    { id = "e9_dark", x = 0, y = 0, z = -24, w = 8, d = 5, script = "e9.dark" },
    { id = "e9_crystal", x = 0, y = 0, z = -86, w = 8, d = 5, script = "e9.crystal" },
    { id = "e9_prism", x = 136, y = 0, z = 150, w = 7, d = 10, script = "e9.prism" },
    { id = "e9_gate_look", x = 0, y = 0, z = -214, w = 16, d = 6, script = "e9.gate", when = { flag = "e9.beam", is = false } },
  },
  zones = { { id = "e9_beams_wild", x = 0, y = 0, z = 100, w = 120, d = 60, h = 30, table = "dex_post.depths_up_floor", rate = 0.02 } },
  props = {
    { id = "pD2_d1", piece = "relic_forest.rock_moss_a", x = 10, y = 0, z = 123, f = 345, scale = 0.75, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "relic_forest.rock_moss_b", x = -18, y = 0, z = 125, f = 180, scale = 0.86, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "mt_battle.fern_a", x = -72, y = 0.9, z = 137, f = 285, scale = 0.94, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "mt_battle.fern_b", x = -101, y = 0, z = 133, f = 345, scale = 0.87, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "relic_forest.root_snake", x = -109, y = 0, z = 161, f = 165, scale = 0.63, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "mt_battle.sprout", x = 109, y = -0.8, z = 161, f = 300, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "lamp_1", piece = "lights.barrel_lantern", x = -36, y = 0, z = 186, f = 0, solid = false },
    { id = "lamp_2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 186, f = 0, solid = false },
    { id = "lamp_3", piece = "lights.barrel_lantern", x = -30, y = 0, z = -214, f = 0, solid = false },
    { id = "lamp_4", piece = "lights.barrel_lantern", x = 30, y = 0, z = -214, f = 0, solid = false },
    { id = "brenn_crate", piece = "interiors.crate_stack_small", x = -80, y = 0, z = 120, f = 20, scale = 0.59 }, -- polishD
    { id = "brenn_tools", piece = "original3.workbench", x = -120, y = 0, z = 110, f = 90, scale = 0.6 },
    { id = "col_1", piece = "original3.ruin_column", x = -136, y = 0, z = -40, f = 0, scale = 1.2 },
    { id = "col_2", piece = "original3.ruin_column", x = 136, y = 0, z = 0, f = 0, scale = 1.2 },
    { id = "root_h1", piece = "agate.root_hanging", x = -60, y = 84, z = -60, f = 0, solid = false },
    { id = "root_h2", piece = "agate.root_hanging", x = 60, y = 84, z = 120, f = 0, solid = false },
    { id = "fern_1", piece = "mt_battle.fern_cluster_a", x = -134, y = 0, z = 140, f = 0, solid = false },
    { id = "fern_2", piece = "mt_battle.fern_cluster_b", x = 134, y = 0, z = -100, f = 0, solid = false },
    { id = "fern_3", piece = "mt_battle.fern_cluster_a", x = -130, y = 0, z = -150, f = 0, solid = false },
    { id = "moss_1", piece = "relic_forest.rock_moss_b", x = 134, y = 0, z = 120, f = 0, scale = 0.6 },
    { id = "moss_2", piece = "relic_forest.rock_moss_a", x = -136, y = 0, z = 0, f = 0, scale = 0.55 },
  },
  doors = {
    { id = "to_well", x = 0, y = 0, z = 216, r = 10, to = { room = "plus:e9_well", entry = 2 } },
    { id = "to_shift", x = 0, y = 0, z = -246, r = 10, to = { room = "plus:e9_shift", entry = 1 }, when = BEAM },
  },
}
