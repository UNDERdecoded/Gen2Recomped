-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_crown": HIGHMESA SPIRE, floor 6 - THE CROWN (LQ09 "Tethered Sky",
-- COLOSSEUM_PLUS.md 31). The top of the world: a ring of broken red stone teeth round the elders' old carved floor, an empty
-- sky. SKELL's AIRSHIP rides at anchor off the east lip; its ANCHOR (the library's anchor, by reference, scaled) is hooked
-- into the crown's north lip; the SKY RIG - four TETHER POSTS and their chains (ORIGINAL - plus/spire/SpireLook: violet with
-- the drain, gold once taken, slack once RAYQUAZA is down) - holds RAYQUAZA in the air over the crown (the disc's battle model
-- by reference - plus/lava/LavaField captives). A NEW outdoor layout (hm/HmGround `canyon`, a LOW lip all round: the sky and
-- the cloud sea show on every side).
--   * the captive reveal (SceneCam: RAYQUAZA in the rig, the anchor, SKELL), SKELL (Shadow RAYQUAZA Lv 72; the rig's GALE at
--     half HP), his escape over the lip onto the airship (it casts off into the cloud);
--   * THE FULL TAKEOVER: the rig's console (a LIGHT POKeMON) - every tether gold; THE RIG's foot: a knocked-out RAYQUAZA
--     re-tethered (3.7) or THE SEALED HEART (7.7 / R6: 3 RADIANT) -> light.sealed_rayquaza; ELDER ORWIN comes up the elders'
--     WIND STAIR once the rig is down (LQ09 DONE) - and the stair is the way home to the plateau.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local CAPTIVE = { any = { { flag = "lq09.beat_skell", is = false }, { all = { { flag = "lq09.rayquaza_ko" }, { flag = "lq09.resnag_done", is = false } } } } }
local TAKEN = { flag = "lq09.takeover" }
local DOWN = { flag = "lq09.beat_skell" }
local RY = { 0, 64, -70 }
return {
  kind = "room",
  id = "plus:lq09_crown",
  base = "M1_houseA_1F",
  title = "HIGHMESA SPIRE - THE CROWN",
  -- 1 = up the wind lock's stair from the SKY DOCK (south); 2 = up the elders' WIND STAIR from the plateau (south-west)
  entries = { { 0, 0, 180, 180 }, { -190, 0, 140, 90 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "canyon", x0 = -420, z0 = -540, x1 = 420, z1 = 400,   -- rayquaza3: bounds past the camera's frame
    wallH = 6,
    blocks = {},   -- rayquaza3: the old straight lip blocks went (the shape's rock is the rim)
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SLAB },
    plates = { { -120, -150, 120, 40, 0.55 } },     -- the elders' carved ring under the rig
    levels = { { -120, -150, 120, 40, 6 } },        -- the carved ring is a raised dais (density 22: a structure mid-walk)
    ramps = { { -40, 40, 40, 66, 6, 0, axis = "z" }, { -40, -174, 40, -150, 0, 6, axis = "z" } },
    polish = {
      faces = { inset = 4, peaks = 8, tint = { 204, 150, 120 } }, scree = { n = 2.4, r = 7, h = 5 },
      relief = { seed = 141, noise = { amp = 1.4, scale = 40 }, trails = 1.0,
        mounds = { { -190, 160, 30, 24, 8, 20 }, { 190, 150, 30, 22, 7, -15 }, { -200, -200, 34, 26, 8, 10 }, { 200, -210, 34, 26, 8, 0 } },
        flat = { { 0, 180, 30 }, { 0, -40, 130 }, { -190, 140, 22 }, { 0, -200, 40 } },
        shade = { k = 0.3 } } },
    clear = { 0.5, 0.66, 0.92 },
    light = { amb = { 0.66, 0.64, 0.68 }, inf = { { 0.3, 0.88, 0.36, 1.0, 0.96, 0.88 } },
      pts = { { 0, 80, -70, 0.7, 0.3, 1.0, k = { 1, 0.004, 0.00008 } } } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, bank = DIRT },
      cliffs = { surface = "rock" },
    },
  },
  -- rayquaza3 (doc 23, the no-box rule): the summit's walk round the carved dais; the rest is the crown's broken teeth
  -- (LavaShape -> LavaRock), lower than the plateau's so the open sky reads over them
  shape = {
    cell = 8, fill = "rock", tall = 46, low = 12, seed = 617, run = 30, edgeRocks = 0.2,
    open = { { -120, -150, 120, 40 }, { -40, 40, 40, 66 }, { -40, -174, 40, -150 }, { -160, -250, 160, -150 } },
    discs = { { 0, 120, 110 }, { -120, 110, 70 }, { 120, 110, 70 }, { -180, 140, 52 }, { -150, 0, 60 }, { 150, 0, 60 }, { 0, -220, 80 } },
    paths = {
      { pts = { { 0, 214 }, { 0, 160 }, { 0, 60 } }, w = { 70, 110, 110 } },
    },
    pillars = { { -96, 160, 10 }, { 110, 180, 10 } },
  },
  fx = { haze = { 0.86, 0.9, 1.0, 0.05 } },
  look = {
    cam = { dist = 320, pitch = 0.78 },
    birds = { { 0, 60, 260, 220, n = 3, speed = 0.22, c = { 60, 50, 46 }, when = TAKEN } },
    dust = { rate = 18, x0 = -220, z0 = -260, x1 = 220, z1 = 200, h = 50, c = { 1, 1, 1 }, a = 0.4, wind = 16 },
    pools = { { 0, -70, 110, c = { 0.65, 0.3, 1.0 }, a = 0.2, when = { flag = "lq09.takeover", is = false } }, { 0, -70, 110, c = { 1.0, 0.85, 0.5 }, a = 0.2, when = TAKEN },
      { -70, -210, 34, c = { 1.0, 0.8, 0.5 }, a = 0.2 } },
    mist = { { 0, -70, 130, y = 2, c = { 0.5, 0.36, 0.7 }, a = 0.12, rise = 6, top = 120, when = { flag = "lq09.takeover", is = false } } },
    glows = {
      { 0, 64, -70, 80, c = { 0.6, 0.25, 1.0 }, a = 0.28, pulse = 1.2, when = CAPTIVE },
      { 0, 30, -70, 40, c = { 0.6, 0.95, 0.7 }, a = 0.3, pulse = 2.0, when = { flag = "lq09.snagged" } },
      { -70, 24, -222, 18, c = { 1.0, 0.3, 0.2 }, a = 0.35, pulse = 1.6, when = { flag = "lq09.takeover", is = false } },
      { -70, 24, -222, 20, c = { 0.4, 1.0, 0.5 }, a = 0.35, pulse = 1.0, when = TAKEN },
    },
    grade = { 1.0, 0.97, 0.98, 0.04, vignette = 0.22 },
  },
  lava = {
    ns = "lq09",
    -- THE CAPTIVE: RAYQUAZA in the rig over the crown
    captives = { { id = "rayquaza", species = 406, x = RY[1], z = RY[3], y = 26, f = 0, mh = 110, when = CAPTIVE } },
  },
  spire = {
    posts = { { x = -130, z = -170, h = 70, lit = TAKEN }, { x = 130, z = -170, h = 70, lit = TAKEN }, { x = -140, z = 40, h = 64, lit = TAKEN }, { x = 140, z = 40, h = 64, lit = TAKEN } },
    tethers = {
      { from = { -130, 72, -170 }, to = RY, lit = TAKEN, fall = DOWN, sag = 8 },
      { from = { 130, 72, -170 }, to = RY, lit = TAKEN, fall = DOWN, sag = 8 },
      { from = { -140, 66, 40 }, to = RY, lit = TAKEN, fall = DOWN, sag = 8 },
      { from = { 140, 66, 40 }, to = RY, lit = TAKEN, fall = DOWN, sag = 8 },
      { from = { 0, 40, -244 }, to = RY, lit = TAKEN, fall = DOWN, sag = 14, r = 2.2 },   -- the anchor's chain
    },
    airship = { x = 340, y = 150, z = -180, f = 60, s = 1.6, leave = { flag = "lq09.skell_gone" }, moor = { 0, 40, -244 } },
    clouds = {
      { y = -40, x0 = -2200, z0 = -1800, x1 = 2200, z1 = 1400, n = 140, r = 180, dy = 10, seed = 41, a = 0.9, drift = 0.003,
        sheet = { y = -42, tint = { 0.72, 0.76, 0.86 }, x0 = -3200, z0 = -3200, x1 = 3200, z1 = 3200, sky = { 0.55, 0.68, 0.92 } } },
      { y = 260, x0 = -1600, z0 = -1600, x1 = 1600, z1 = -500, n = 24, r = 160, seed = 43, a = 0.4, drift = 0.002 },
    },
  },
  obstacles = {
    { id = "lq09_crown_sign", kind = "sign", x = -170, y = 0, z = 176, f = 0, look = "lq09.crown_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq09_skell", char = 30, x = 0, y = 0, z = -176, f = 0, talk = "lq09.talk_skell", name = "lq09.skell_name", when = { flag = "lq09.skell_gone", is = false } },
    { id = "lq09_orwin2", char = 14, x = 70, y = 0, z = -172, f = 0, talk = "lq09.talk_orwin", name = "lq09.orwin_name", when = TAKEN },
  },
  triggers = {
    { id = "lq09_crown_in", x = 0, y = 0, z = 164, w = 80, d = 12, script = "lq09.crown_in", when = { flag = "lq09.seen_crown", is = false } },
    { id = "lq09_console_at", x = -70, y = 0, z = -200, w = 14, d = 10, script = "lq09.console" },
    { id = "lq09_rig_at", x = -44, y = 0, z = -10, w = 16, d = 10, script = "lq09.rig" },
    { id = "lq09_stair_shut", x = -196, y = 0, z = 150, w = 12, d = 12, script = "lq09.stair_shut", when = { flag = "lq09.takeover", is = false } },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = 82, y = -0.7, z = 178, f = 60, scale = 0.93, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -79, y = 0.8, z = 157, f = 150, scale = 0.97, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = 79, y = -0.6, z = 125, f = 120, scale = 1.01, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = -101, y = 0, z = 137, f = 195, scale = 0.97, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = 101, y = 0, z = 137, f = 255, scale = 0.84, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = -124, y = 0, z = 172, f = 225, scale = 0.98, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 198, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 198, f = 0, solid = false }, -- polishD way-out marker
    -- the ANCHOR hooked into the north lip, the rig's console beside it
    { id = "lq09_anchor", piece = "original2.anchor", x = 0, y = 0, z = -244, f = 0, scale = 3.2, solid = false },
    { id = "console", piece = "cipher_lab.machine_pipes", x = -76, y = 0, z = -224, f = 0, scale = 0.8 },
    { id = "console_gen", piece = "cipher_lab.generator", x = -120, y = 0, z = -230, f = 0, scale = 0.6 },
    -- the crown's ring of broken stone teeth (clustered on the rim, never between the camera and Wes)
    { id = "tooth_nw", piece = "desert.stone_peak_a", x = -210, y = 0, z = -240, f = 20, scale = 1.6 },
    { id = "tooth_ne", piece = "desert.stone_peak_b", x = 210, y = 0, z = -246, f = 200, scale = 1.7 },
    { id = "tooth_w", piece = "desert.stone_peak_c", x = -224, y = 0, z = -80, f = 90, scale = 1.4 },
    { id = "tooth_e", piece = "desert.stone_peak_a", x = 224, y = 0, z = -60, f = 270, scale = 1.3 },
    { id = "tooth_n1", piece = "desert.rock_pair_tall", x = -120, y = 0, z = -258, f = 0, scale = 1.0 },
    { id = "tooth_n2", piece = "desert.rock_pair_tall", x = 120, y = 0, z = -258, f = 0, scale = 1.0 },
    { id = "tooth_sw", piece = "desert.boulder_d", x = -214, y = 0, z = 90, f = 0, scale = 1.1 },
    { id = "tooth_se", piece = "desert.boulder_g", x = 214, y = 0, z = 100, f = 0, scale = 1.1 },
    { id = "ring_col1", piece = "original3.ruin_column", x = -170, y = 0, z = -120, f = 0, scale = 0.9 },
    { id = "ring_col2", piece = "original3.ruin_column", x = 170, y = 0, z = -110, f = 0, scale = 0.8 },
    { id = "ring_col3", piece = "original3.ruin_column", x = -180, y = 0, z = 20, f = 0, scale = 0.7 },
    { id = "ring_col4", piece = "original3.ruin_column", x = 180, y = 0, z = 30, f = 0, scale = 1.0 },
    -- the crew's gear on the crown
    { id = "crew_crates", piece = "under.crate_stack", x = 190, y = 0, z = -200, f = 270, scale = 0.6 },
    { id = "crew_drums", piece = "under.barrels_pair", x = 150, y = 0, z = -230, f = 0, scale = 0.6, solid = false },
    { id = "crew_rope", piece = "original2.rope_coil", x = 100, y = 0, z = -224, f = 0, solid = false },
    { id = "crew_lamp", piece = "lights.barrel_lantern", x = -40, y = 0, z = -232, f = 0, solid = false },
    { id = "stair_col", piece = "original3.ruin_column", x = -214, y = 0, z = 150, f = 0, scale = 1.1 },
    -- the south half: wind-cut rock clusters, rubble, dry grass on the rim (clustered at the edges and the dais)
    { id = "cr_rock1", piece = "desert.rock_cluster", x = -160, y = 0, z = 110, f = 30, scale = 1.2 },
    { id = "cr_rock2", piece = "desert.rock_pair_tall", x = 168, y = 0, z = 128, f = 200, scale = 1.0 },
    { id = "cr_rock3", piece = "desert.boulder_c", x = -96, y = 0, z = 176, f = 0, scale = 0.9 },
    { id = "cr_rock4", piece = "desert.boulder_f", x = 104, y = 0, z = 178, f = 120, scale = 0.9 },
    { id = "cr_rock5", piece = "desert.rock_stack", x = -150, y = 0, z = -40, f = 0, scale = 0.8 },
    { id = "cr_rock6", piece = "desert.rock_split", x = 156, y = 0, z = -40, f = 90, scale = 0.9 },
    { id = "cr_rock7", piece = "desert.hoodoo_b", x = -196, y = 0, z = -150, f = 0, scale = 1.0 },
    { id = "cr_rock8", piece = "desert.mushroom_rock", x = 196, y = 0, z = -130, f = 0, scale = 0.9 },
    { id = "cr_col5", piece = "original3.ruin_column", x = -60, y = 6, z = 30, f = 0, scale = 0.6 },
    { id = "cr_col6", piece = "original3.ruin_column", x = 60, y = 6, z = 30, f = 0, scale = 0.6 },
    { id = "cr_col7", piece = "original3.ruin_column", x = -110, y = 6, z = -140, f = 0, scale = 0.7 },
    { id = "cr_col8", piece = "original3.ruin_column", x = 110, y = 6, z = -140, f = 0, scale = 0.7 },
    { id = "cr_grass1", piece = "original3.dry_grass", x = -130, y = 0, z = 150, f = 0, solid = false },
    { id = "cr_grass2", piece = "original3.dry_grass", x = 130, y = 0, z = 90, f = 60, solid = false },
    { id = "cr_grass3", piece = "original3.dry_grass", x = -40, y = 0, z = 120, f = 120, solid = false },
    { id = "cr_grass4", piece = "original3.dry_grass", x = 50, y = 0, z = 140, f = 200, solid = false },
    { id = "cr_bones", piece = "original3.bones", x = 140, y = 0, z = 60, f = 30, solid = false },
    { id = "cr_lamp1", piece = "lights.barrel_lantern", x = -50, y = 0, z = 70, f = 0, solid = false },
    { id = "cr_lamp2", piece = "lights.barrel_lantern", x = 50, y = 0, z = 70, f = 0, solid = false },
    -- rayquaza2 (31.7, room fill for what the chapter needs): the elders' carved dais - wind-rose stones, carved slabs, offering
    -- lamps (the centre lane x -50..50 and the rig's foot stay clear); the crew's rig gear at the posts; a crew lean-to and fire
    -- on the south strip; wind-worn rock at the lip
    { id = "q2_rose_w", piece = "desert.rock_stack", x = -96, y = 6, z = -60, f = 30, scale = 0.42, solid = false },
    { id = "q2_rose_e", piece = "desert.rock_stack", x = 96, y = 6, z = -64, f = 200, scale = 0.42, solid = false },
    { id = "q2_slab_1", piece = "desert.rock_flat_b", x = -84, y = 6, z = 4, f = 10, scale = 0.5, solid = false },
    { id = "q2_slab_2", piece = "desert.rock_flat_b", x = 84, y = 6, z = 0, f = 80, scale = 0.5, solid = false },
    { id = "q2_slab_3", piece = "desert.rock_flat_b", x = -84, y = 6, z = -116, f = 40, scale = 0.5, solid = false },
    { id = "q2_slab_4", piece = "desert.rock_flat_b", x = 84, y = 6, z = -112, f = 120, scale = 0.5, solid = false },
    { id = "q2_offer_w", piece = "lights.barrel_lantern", x = -104, y = 6, z = -30, f = 0, scale = 0.8, solid = false },
    { id = "q2_offer_e", piece = "lights.barrel_lantern", x = 104, y = 6, z = -30, f = 0, scale = 0.8, solid = false },
    { id = "q2_rig_crates_w", piece = "under.crate_stack", x = -164, y = 0, z = -196, f = 30, scale = 0.5 },
    { id = "q2_rig_rope_w", piece = "original2.rope_coil", x = -100, y = 0, z = -190, f = 0, scale = 1.2, solid = false },
    { id = "q2_rig_gen_sw", piece = "cipher_lab.generator", x = -170, y = 0, z = 60, f = 90, scale = 0.45 },
    { id = "q2_rig_drums_se", piece = "under.barrels_pair", x = 170, y = 0, z = 64, f = 0, scale = 0.55, solid = false },
    { id = "q2_rig_box_e", piece = "cipher_lab.metal_crate", x = 166, y = 0, z = -150, f = 20, scale = 0.55 },
    { id = "q2_leanto", piece = "original.camp_tent", x = 152, y = 0, z = 172, f = 200, scale = 0.8 },
    { id = "q2_fire", piece = "original.campfire", x = 120, y = 0, z = 132, f = 0, solid = false },
    { id = "q2_bench", piece = "original2.stone_bench", x = 96, y = 0, z = 120, f = 90, scale = 0.7 },
    { id = "q2_hoodoo_w", piece = "desert.hoodoo_pair", x = -204, y = 0, z = 40, f = 30, scale = 1.0 },
    { id = "q2_rocks_s", piece = "desert.rock_trio", x = -150, y = 0, z = 186, f = 0, scale = 0.8 },
    { id = "q2_cairn_s", piece = "desert.rock_stack", x = 60, y = 0, z = 110, f = 70, scale = 0.5, solid = false },
  },
  doors = {
    { id = "to_dock", x = 0, y = 0, z = 204, r = 10, to = { room = "plus:lq09_dock", entry = 2 } },
    -- the ELDERS' WIND STAIR: straight down to the plateau once the rig is down (the way home)
    { id = "to_mesa", x = -212, y = 0, z = 150, r = 9, to = { room = "plus:lq09_mesa", entry = 3 }, when = TAKEN },
  },
}
