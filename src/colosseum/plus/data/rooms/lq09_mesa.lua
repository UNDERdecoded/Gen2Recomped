-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_mesa": HIGHMESA - THE PLATEAU (LQ09 "Tethered Sky", COLOSSEUM_PLUS.md 9 #16, 31).
-- The top of the HIGHMESA TRAIL: a red tableland over the clouds. A NEW outdoor layout (hm/HmGround `canyon`, its rim LOW so the
-- plateau reads as a mountain top with open sky, the cloud sea and the desert far below - not a pit) ASSEMBLED BY REFERENCE:
-- Pyrite's red rock and dirt, the desert's dust for the trails; the desert kit's hoodoos, arches, peaks and boulders, the
-- library's camp tents / ruin columns / dry grass, the Under's girders and barrels; ORIGINAL (plus/spire/SpireLook): THE SPIRE
-- rising north past the clouds, SKELL's AIRSHIP at its crown, the sea of cloud round the plateau.
-- The plan is no box: the trail tops out on the south lip; a winding worn path climbs north between hoodoos and under a
-- wind-cut arch; west, the ELDERS' OLD WIND SHRINE on a raised dais (ruin columns round an altar; TAMRIN sweeps it); east, the
-- SKY CREW's CAMP on a raised terrace (tents, a fire, crates - the supply crate is a rest); north, the SPIRE's FOOT: a raised
-- apron, the crew's scaffold and their steel hatch in the rock (door -> the ROOT HALL).
--   * CREWMAN DASK at the apron's foot (sight; + Shadow DODRIO);
--   * the arrival scene (SceneCam: the plateau, the Spire, the airship; RUI).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local CAPTIVE = { flag = "lq09.takeover", is = false }
local DONE = { flag = "lq09.takeover" }
return {
  kind = "room",
  id = "plus:lq09_mesa",
  base = "M1_houseA_1F",
  title = "HIGHMESA",
  -- 1 = up the HIGHMESA TRAIL (the south lip); 2 = out of the SPIRE's hatch (the apron); 3 = down the ELDERS' WIND STAIR (home
  -- from the crown, the apron's west end)
  entries = { { 0, 0, 214, 180 }, { 0, 20, -262, 0 }, { -80, 20, -258, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "canyon", x0 = -430, z0 = -600, x1 = 430, z1 = 430,   -- rayquaza3: bounds past the camera's frame
    wallH = 8,                                                     -- a low rocky lip: the sky, the clouds, the desert show
    blocks = {},   -- rayquaza3: the old straight lip blocks went (the shape's rock is the rim)
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SLAB },
    plates = { { -226, -106, -94, 6, 0.55 } },                     -- the shrine's old paving
    levels = {
      { -110, -320, 110, -228, 20 },   -- the SPIRE's FOOT: a raised apron of rock
      { 64, -126, 236, 36, 14 },        -- the CREW's CAMP terrace (east)
      { -230, -110, -92, 8, 10 },       -- the ELDERS' SHRINE dais (west)
    },
    ramps = {
      { -40, -228, 40, -196, 20, 0, axis = "z" },     -- the apron's broad stair (20 north -> 0 south)
      { 84, 36, 150, 64, 14, 0, axis = "z" },         -- down off the camp terrace
      { -92, -76, -62, -20, 10, 0, axis = "x" },      -- the shrine's east steps
    },
    polish = {   -- the lip, then the cliff down into the cloud
      faces = { inset = 4, peaks = 4, tint = { 200, 150, 120 } }, scree = { n = 2.6, r = 7, h = 5 },
      surfaces = { trail = DUST },
      trails = {
        { pts = { { 0, 246 }, { 14, 180 }, { -22, 120 }, { -30, 60 }, { 6, -10 }, { -8, -90 }, { 0, -150 }, { 0, -200 } }, w = 26, lift = 1.0, tint = { 214, 190, 160 } },
        { pts = { { -10, 20 }, { -60, -30 }, { -96, -48 } }, w = 16, lift = 1.0, tint = { 206, 182, 152 } },   -- to the shrine
        { pts = { { 10, 70 }, { 70, 64 }, { 116, 60 } }, w = 16, lift = 1.0, tint = { 206, 182, 152 } },       -- to the camp
      },
      relief = { seed = 91, noise = { amp = 1.8, scale = 46 }, trails = 1.3,
        mounds = { { -200, 180, 40, 26, 10, 20 }, { 200, 190, 40, 24, 9, -15 }, { -190, 90, 34, 30, 8, 10 }, { 210, 110, 30, 26, 8, 0 },
          { -60, 140, 26, 18, 5, 30 }, { 90, -170, 30, 20, 6, -10 }, { -170, -170, 36, 26, 8, 15 }, { 200, -200, 40, 30, 9, 5 } },
        flat = { { 0, 214, 26 }, { 0, -170, 30 }, { 0, -240, 30 }, { -130, 10, 20 }, { 120, 60, 20 }, { -30, 60, 26 } },
        shade = { k = 0.32 } } },
    clear = { 0.56, 0.7, 0.92 },
    light = { amb = { 0.66, 0.64, 0.62 }, inf = { { 0.3, 0.86, 0.42, 1.0, 0.95, 0.84 } },
      pts = { { 150, 30, -40, 1.0, 0.7, 0.4, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, bank = DIRT },
      cliffs = { surface = "rock" },
      lumps = { { x = -246, z = 200, r = 14, h = 6 }, { x = 246, z = 190, r = 14, h = 6 }, { x = -246, z = -60, r = 14, h = 7 }, { x = 246, z = -40, r = 14, h = 7 } },
    },
  },
  -- rayquaza3 (doc 23, the no-box rule): the plateau's walk; the rest is the mesa's broken rock (LavaShape -> LavaRock)
  shape = {
    cell = 8, fill = "rock", tall = 64, low = 14, seed = 613, run = 30, edgeRocks = 0.16,
    open = { { -230, -110, -92, 8 }, { 64, -126, 236, 36 }, { -110, -330, 110, -228 }, { -40, -228, 40, -196 }, { 84, 36, 150, 64 }, { -92, -76, -62, -20 } },
    discs = { { 0, 150, 120 }, { -40, 60, 110 }, { 20, -40, 110 }, { 0, -160, 90 }, { 150, 80, 60 }, { -170, 70, 60 }, { 210, -150, 50 }, { -170, -170, 50 } },
    paths = {
      { pts = { { 0, 244 }, { 14, 180 }, { -22, 120 }, { -30, 60 }, { 6, -10 }, { -8, -90 }, { 0, -150 }, { 0, -200 } }, w = { 64, 120, 110, 110, 120, 110, 100, 90 } },
      { pts = { { -10, 20 }, { -60, -30 }, { -96, -48 } }, w = 70 },
      { pts = { { 10, 70 }, { 70, 64 }, { 116, 60 } }, w = 70 },
    },
    pillars = { { -120, 190, 14 }, { 110, 200, 12 }, { 90, -60, 10 }, { -70, -110, 10 } },
  },
  fx = { haze = { 0.86, 0.9, 1.0, 0.04 } },
  look = {
    cam = { dist = 300, pitch = 0.8 },
    pools = { { 140, -40, 46, c = { 1.0, 0.7, 0.4 }, a = 0.28 }, { -160, -50, 54, c = { 1.0, 0.92, 0.72 }, a = 0.16 }, { 0, -250, 60, c = { 0.75, 0.4, 1.0 }, a = 0.14, when = CAPTIVE } },
    birds = { { 0, -200, 200, 160, n = 5, speed = 0.25, c = { 60, 48, 40 } }, { -140, 40, 150, 120, n = 3, speed = -0.2, c = { 60, 48, 40 } } },
    dust = { rate = 16, x0 = -250, z0 = -310, x1 = 250, z1 = 240, h = 30, c = { 1, 0.92, 0.82 }, a = 0.45, wind = 9 },
    mist = { { 0, 420, 400, y = -40, c = { 0.95, 0.95, 0.98 }, a = 0.16 }, { -420, -100, 300, y = -40, c = { 0.95, 0.95, 0.98 }, a = 0.14 }, { 420, -100, 300, y = -40, c = { 0.95, 0.95, 0.98 }, a = 0.14 } },
    glows = {
      { 140, 22, -40, 14, c = { 1.0, 0.6, 0.25 }, a = 0.6, pulse = 3 },                                   -- the crew's fire
      { 0, 60, -300, 24, c = { 0.65, 0.25, 1.0 }, a = 0.35, pulse = 2, when = CAPTIVE },                  -- the tether lines' glow at the hatch
      { 0, 60, -300, 24, c = { 1.0, 0.8, 0.4 }, a = 0.3, pulse = 1.2, when = DONE },
    },
    grade = { 1.0, 0.96, 0.92, 0.04, vignette = 0.2 },
  },
  -- the far serpent in its chains at the crown (the disc's battle model by reference - plus/lava/LavaField captives)
  lava = {
    ns = "lq09",
    captives = { { id = "rayquaza_far", species = 406, x = 40, y = 560, z = -640, f = 200, mh = 150, when = CAPTIVE } },
    conduits = {
      { pts = { { 0, 4, -300 }, { 0, 200, -330 }, { 20, 560, -620 } }, r = 3, lit = { flag = "lq09.relay" } },  -- the tether line down the Spire's face
    },
  },
  spire = {
    column = { x = 0, z = -640, y0 = -420, h = 1080, r0 = 320, r1 = 96, seed = 9 },
    hatches = { { x = 0, y = 20, z = -314, w = 28, h = 38 } },                         -- the crew's steel hatch in the Spire's foot
    spire = { x = 0, y = 320, z = -560 },                                              -- (a scene subject: the Spire's shoulder)
    airship = { x = 120, y = 640, z = -620, f = 200, s = 1.4, leave = { flag = "lq09.skell_gone" } },
    clouds = {
      { y = -40, x0 = -2000, z0 = -1600, x1 = 2000, z1 = 1100, n = 140, r = 170, dy = 10, seed = 3, a = 0.9, drift = 0.003,
        sheet = { y = -42, tint = { 0.72, 0.76, 0.86 }, x0 = -3200, z0 = -3200, x1 = 3200, z1 = 3200, sky = { 0.6, 0.72, 0.92 } } },
      { y = 420, x0 = -1400, z0 = -1400, x1 = 1400, z1 = -500, n = 30, r = 160, seed = 5, a = 0.55, drift = 0.002 },  -- a high bank round the Spire's shoulders
    },
  },
  obstacles = {
    { id = "lq09_mesa_sign", kind = "sign", x = -56, y = 0, z = 186, f = 0, look = "lq09.mesa_sign", piece = "original3.village_sign" },
    { id = "lq09_hatch_sign", kind = "sign", x = 60, y = 20, z = -276, f = 0, look = "lq09.spire_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq09_dask", char = 27, x = 60, y = 0, z = -170, f = 270, trainer = "lq09.dask", sight = 70, name = "lq09.dask_name" },
    { id = "lq09_tamrin", char = 118, x = -120, y = 10, z = 0, f = 90, talk = "lq09.talk_tamrin", name = "lq09.tamrin_name" },
  },
  triggers = {
    { id = "lq09_mesa_in", x = 0, y = 0, z = 196, w = 90, d = 14, script = "lq09.mesa_in", when = { flag = "lq09.asked", is = false } },
    { id = "lq09_camp_crate", x = 206, y = 14, z = -96, w = 12, d = 10, script = "lq09.camp_crate" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = -82, y = 0.7, z = 212, f = 330, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -90, y = 0.7, z = 181, f = 180, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = 90, y = 1.9, z = 181, f = 0, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = -62, y = 5.6, z = 141, f = 45, scale = 0.68, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = 103, y = 1.4, z = 145, f = 330, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = -111, y = 0, z = 159, f = 345, scale = 0.88, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 234, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 234, f = 0, solid = false }, -- polishD way-out marker
    -- THE SPIRE's FOOT: the rock masses either side of the apron, the crew's scaffold and their steel hatch
    { id = "spire_foot_w", piece = "desert.stone_peak_a", x = -170, y = 0, z = -300, f = 20, scale = 3.2 },
    { id = "spire_foot_e", piece = "desert.stone_peak_c", x = 180, y = 0, z = -296, f = 340, scale = 3.0 },
    { id = "spire_rock_w", piece = "desert.stone_peak_b", x = -90, y = 20, z = -322, f = 10, scale = 2.2, solid = false },
    { id = "spire_rock_e", piece = "desert.stone_peak_a", x = 96, y = 20, z = -324, f = 190, scale = 2.0, solid = false },
    { id = "spire_ledge", piece = "desert.rock_ledge", x = -40, y = 20, z = -318, f = 0, scale = 1.4, solid = false },
    { id = "scaffold", piece = "under.girder_tower", x = 72, y = 20, z = -306, f = 0, scale = 0.8, solid = false },
    { id = "apron_crates", piece = "under.crate_stack", x = -84, y = 20, z = -250, f = 90, scale = 0.7 },
    { id = "apron_drums", piece = "under.barrels_pair", x = 92, y = 20, z = -246, f = 0, scale = 0.7, solid = false },
    { id = "wind_stair", piece = "original3.ruin_column", x = -96, y = 20, z = -290, f = 0, scale = 1.2 },
    -- the worn path north: hoodoos, a wind-cut arch, boulders, dry grass
    { id = "arch", piece = "desert.rock_arch", x = -26, y = 0, z = 60, f = 0, scale = 1.7, solid = false },
    { id = "hoodoo_w", piece = "desert.hoodoo_a", x = -112, y = 0, z = 120, f = 30, scale = 1.5 },
    { id = "hoodoo_pair", piece = "desert.hoodoo_pair", x = 120, y = 0, z = 150, f = 300, scale = 1.4 },
    { id = "mushroom", piece = "desert.mushroom_rock", x = 196, y = 0, z = 110, f = 80, scale = 1.3 },
    { id = "trio_sw", piece = "desert.rock_trio", x = -196, y = 0, z = 180, f = 10, scale = 1.2 },
    { id = "hoodoo_b", piece = "desert.hoodoo_b", x = 70, y = 0, z = -60, f = 120, scale = 1.2 },
    { id = "peak_nw", piece = "desert.stone_peak_b", x = -226, y = 0, z = -206, f = 40, scale = 2.0 },
    { id = "peak_ne", piece = "desert.stone_peak_a", x = 226, y = 0, z = -200, f = 220, scale = 1.8 },
    { id = "split_e", piece = "desert.rock_split", x = 232, y = 0, z = 60, f = 270, scale = 1.3 },
    { id = "stack_w", piece = "desert.rock_stack", x = -60, y = 0, z = -120, f = 0, scale = 0.9 },
    { id = "boulder_1", piece = "desert.boulder_c", x = 44, y = 0, z = 120, f = 0, scale = 0.9 },
    { id = "boulder_2", piece = "desert.boulder_f", x = -70, y = 0, z = -170, f = 60, scale = 0.9 },
    { id = "boulder_3", piece = "desert.boulder_h", x = 40, y = 0, z = 0, f = 100, scale = 0.7 },
    { id = "pair_s", piece = "desert.rock_pair_low", x = 80, y = 0, z = 216, f = 0, scale = 1.0 },
    { id = "pair_s2", piece = "desert.rock_pair_low", x = -96, y = 0, z = 220, f = 180, scale = 1.0 },
    { id = "grass_1", piece = "original3.dry_grass", x = -40, y = 0, z = 170, f = 0, solid = false },
    { id = "grass_2", piece = "original3.dry_grass", x = 60, y = 0, z = 100, f = 40, solid = false },
    { id = "grass_3", piece = "original3.dry_grass", x = -150, y = 0, z = 70, f = 80, solid = false },
    { id = "grass_4", piece = "original3.dry_grass", x = 170, y = 0, z = 200, f = 120, solid = false },
    { id = "grass_5", piece = "original3.dry_grass", x = -30, y = 0, z = -60, f = 200, solid = false },
    { id = "shrub_1", piece = "original.desert_shrub", x = 30, y = 0, z = 170, f = 0, solid = false },
    { id = "shrub_2", piece = "original.desert_shrub", x = -180, y = 0, z = 130, f = 90, solid = false },
    { id = "pear_1", piece = "original3.prickly_pear", x = 210, y = 0, z = 150, f = 0, solid = false },
    { id = "bones", piece = "original3.bones", x = 160, y = 0, z = 90, f = 40, solid = false },
    -- the ELDERS' OLD WIND SHRINE (west dais): ruin columns round an altar stone
    { id = "shrine_col1", piece = "original3.ruin_column", x = -200, y = 10, z = -90, f = 0, scale = 1.1 },
    { id = "shrine_col2", piece = "original3.ruin_column", x = -120, y = 10, z = -96, f = 30, scale = 0.9 },
    { id = "shrine_col3", piece = "original3.ruin_column", x = -214, y = 10, z = -20, f = 60, scale = 1.0 },
    { id = "shrine_col4", piece = "original3.ruin_column", x = -200, y = 10, z = 0, f = 90, scale = 0.7 },
    { id = "shrine_altar", piece = "desert.rock_flat_b", x = -160, y = 10, z = -50, f = 0, scale = 0.9 },
    { id = "shrine_lamp", piece = "lights.barrel_lantern", x = -130, y = 10, z = -80, f = 0, solid = false },
    -- the SKY CREW's CAMP (east terrace)
    { id = "camp_tent1", piece = "original.camp_tent", x = 110, y = 14, z = -96, f = 200, scale = 1.1 },
    { id = "camp_tent2", piece = "original.camp_tent", x = 196, y = 14, z = -40, f = 250, scale = 1.0 },
    { id = "camp_tent3", piece = "original.camp_tent", x = 170, y = 14, z = 14, f = 160, scale = 0.9 },
    { id = "campfire", piece = "original.campfire", x = 140, y = 14, z = -40, f = 0, solid = false },
    { id = "camp_crates", piece = "under.crate_stack", x = 214, y = 14, z = -110, f = 0, scale = 0.6 },
    { id = "camp_drums", piece = "under.barrels_pair", x = 80, y = 14, z = -110, f = 90, scale = 0.6, solid = false },
    { id = "camp_rope", piece = "original2.rope_coil", x = 100, y = 14, z = 10, f = 0, solid = false },
    { id = "camp_lamp1", piece = "lights.barrel_lantern", x = 90, y = 14, z = -50, f = 0, solid = false },
    { id = "camp_lamp2", piece = "lights.barrel_lantern", x = 210, y = 14, z = 20, f = 0, solid = false },
    { id = "camp_bench", piece = "original2.stone_bench", x = 116, y = 14, z = -20, f = 90, scale = 0.9 },
    -- rayquaza2 (31.7, room fill): the ELDERS' SHRINE dais in detail (carved slabs, cairns, offering lamps), the crew camp's
    -- drying rack, crates and a second fire, wind-worn rock formations off the worn path (the path's lane stays clear)
    { id = "q2_shrine_slab1", piece = "desert.rock_flat_b", x = -184, y = 10, z = -30, f = 30, scale = 0.5, solid = false },
    { id = "q2_shrine_slab2", piece = "desert.rock_flat_b", x = -146, y = 10, z = -92, f = 100, scale = 0.45, solid = false },
    { id = "q2_shrine_cairn", piece = "desert.rock_stack", x = -226, y = 10, z = -60, f = 0, scale = 0.5, solid = false },
    { id = "q2_shrine_lamp1", piece = "lights.barrel_lantern", x = -176, y = 10, z = -66, f = 0, scale = 0.8, solid = false },
    { id = "q2_shrine_lamp2", piece = "lights.barrel_lantern", x = -144, y = 10, z = -30, f = 0, scale = 0.8, solid = false },
    { id = "q2_camp_rack", piece = "original2.net_rack", x = 92, y = 14, z = -6, f = 90, scale = 0.7 },
    { id = "q2_camp_crates", piece = "under.crate_stack", x = 228, y = 14, z = -6, f = 0, scale = 0.5 },
    { id = "q2_camp_fire2", piece = "original.campfire", x = 200, y = 14, z = -70, f = 0, solid = false },
    { id = "q2_rock_e", piece = "desert.hoodoo_a", x = 160, y = 0, z = 126, f = 200, scale = 1.1 },
    { id = "q2_rock_sw", piece = "desert.rock_split", x = -184, y = 0, z = -160, f = 30, scale = 1.1 },
    { id = "q2_rock_se", piece = "desert.rock_pair_tall", x = 196, y = 0, z = -170, f = 160, scale = 1.0 },
    { id = "q2_cairn_path", piece = "desert.rock_stack", x = -64, y = 0, z = 100, f = 60, scale = 0.5, solid = false },
    { id = "q2_grass_6", piece = "original3.dry_grass", x = 76, y = 0, z = 196, f = 10, solid = false },
  },
  finds = {
    { id = "mesa_f1", x = -214, z = -60, item = 109, n = 1, hidden = true },   -- STAR PIECE behind the shrine's columns (hidden)
    { id = "mesa_f2", x = 226, z = -80, item = 19, n = 1 },                     -- FULL RESTORE in the camp's corner
  },
  doors = {
    { id = "to_trail", x = 0, y = 0, z = 240, r = 12, to = { room = "D1_out", entry = 1, at = { -150, 118, 90 } } },
    { id = "to_root", x = 0, y = 20, z = -298, r = 10, to = { room = "plus:lq09_root", entry = 1 } },
  },
}
