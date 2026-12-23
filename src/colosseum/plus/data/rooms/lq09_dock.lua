-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_dock": HIGHMESA SPIRE, floor 5 - THE SKY DOCK (LQ09 "Tethered Sky",
-- COLOSSEUM_PLUS.md 31). The SKY CREW's dock on the Spire's east flank, high over the cloud: a deck of timber and steel
-- plates (the Under's subway timber / plates by reference) on the red rock, the crew's cargo platform, a MOORING MAST (the
-- Under's girder tower) holding the AIRSHIP's bow line, and alongside, close enough to touch, SKELL's AIRSHIP (ORIGINAL -
-- plus/spire/SpireLook: envelope, gondola, fins, turning propellers). Far above on the crown: RAYQUAZA in its chains (the
-- disc's battle model by reference - plus/lava/LavaField captives).
-- The plan is no box: the south landing at the Veil's stair, the main deck wrapping east to the mast, the raised cargo
-- platform on the west under the rock, the WIND LOCK's stair north up to the crown.
--   * FIRST MATE BRANDT at the mast (scripted; + Shadow DRAGONAIR);
--   * the MOORING DRAIN: the TAKEOVER's second step (a RADIANT POKeMON burns it out; the WIND LOCK answers to it - a
--     plus/deeplab shutter);
--   * the captive reveal (SceneCam: the airship, the mast, RAYQUAZA above).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local PLANK = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local CAPTIVE = { flag = "lq09.takeover", is = false }
local DRAIN = { flag = "lq09.drain" }
local HOT = { flag = "lq09.drain", is = false }
return {
  kind = "room",
  id = "plus:lq09_dock",
  base = "M1_houseA_1F",
  title = "HIGHMESA SPIRE - SKY DOCK",
  -- 1 = up from the VEILED STAIR (the south landing); 2 = back down from the CROWN (the wind lock's stair)
  entries = { { 0, 0, 196, 180 }, { 0, 0, -232, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "canyon", x0 = -220, z0 = -290, x1 = 220, z1 = 230,
    wallH = 6,
    blocks = { { -220, 222, -24, 230 }, { 24, 222, 220, 230 }, { -220, -290, -212, 230 }, { 212, -290, 220, 230 },
      { -220, -290, -50, -262 }, { 50, -290, 220, -262 } },
    dress = { floor = PLANK, wall = ROCK, trim = TIMBER, plate = PLATE },
    plates = { { 120, -190, 206, 60, 0.6 }, { -60, -262, 60, -200, 0.6 } },
    levels = {
      { -206, -150, -96, 40, 12 },      -- the crew's CARGO PLATFORM under the rock
    },
    ramps = { { -96, -60, -66, 0, 12, 0, axis = "x" } },
    polish = { doorways = { { x = 0, z = -292, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 12 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       edge = { h = 4, s = "wall", cap = "trim", face = "wall", drop = 40, clear = { 0 } },
      faces = { inset = 4, peaks = 6, tint = { 200, 150, 122 } }, scree = { n = 1.6, r = 6, h = 4 } },
    clear = { 0.58, 0.72, 0.94 },
    light = { amb = { 0.66, 0.65, 0.66 }, inf = { { 0.35, 0.86, 0.38, 1.0, 0.95, 0.86 } },
      pts = { { 160, 40, -140, 0.75, 0.35, 1.0, k = { 1, 0.005, 0.0002 } } } },
  },
  fx = { haze = { 0.88, 0.92, 1.0, 0.05 } },
  look = {
    cam = { dist = 300, pitch = 0.82 },
    birds = { { 0, -200, 220, 180, n = 4, speed = 0.28, c = { 60, 50, 46 } } },
    dust = { rate = 14, x0 = -210, z0 = -280, x1 = 210, z1 = 220, h = 40, c = { 1, 1, 1 }, a = 0.35, wind = 12 },
    pools = { { 160, -140, 40, c = { 0.75, 0.35, 1.0 }, a = 0.25, when = HOT }, { 160, -140, 40, c = { 1.0, 0.82, 0.4 }, a = 0.25, when = DRAIN },
      { -150, -50, 50, c = { 1.0, 0.85, 0.6 }, a = 0.16 }, { 0, -240, 44, c = { 1.0, 0.8, 0.5 }, a = 0.2 } },
    glows = {
      { 160, 20, -140, 22, c = { 0.62, 0.22, 0.95 }, a = 0.5, pulse = 2.4, when = HOT },
      { 160, 20, -140, 24, c = { 1.0, 0.8, 0.38 }, a = 0.5, pulse = 1.4, when = DRAIN },
    },
    grade = { 1.0, 0.97, 0.96, 0.04, vignette = 0.2 },
  },
  lava = {
    ns = "lq09",
    captives = { { id = "rayquaza_crown", species = 406, x = -20, y = 430, z = -470, f = 180, mh = 190, when = CAPTIVE } },
    conduits = {
      { pts = { { 186, 120, -160 }, { 186, 40, -160 }, { 168, 6, -140 } }, r = 3, lit = DRAIN },    -- the bow line's feed down the mast to the drain
      { pts = { { 160, 2, -130 }, { 60, 2, -200 }, { -120, 2, -270 } }, r = 2.6, lit = DRAIN },      -- the drain into the rock
      { pts = { { -10, 460, -470 }, { 100, 300, -360 }, { 186, 120, -160 } }, r = 2.4, lit = DRAIN }, -- up to the crown's chains
    },
  },
  spire = {
    airship = { x = 330, y = 10, z = -60, f = 90, s = 1.3, moor = { 186, 70, -160 } },
    column = { x = -470, z = -260, y0 = -700, h = 1300, r0 = 300, r1 = 140, seed = 31 },
    clouds = {
      { y = -36, x0 = -2000, z0 = -1600, x1 = 2200, z1 = 1200, n = 140, r = 170, dy = 10, seed = 23, a = 0.9, drift = 0.003,
        sheet = { y = -38, tint = { 0.72, 0.76, 0.86 }, x0 = -3200, z0 = -3200, x1 = 3200, z1 = 3200, sky = { 0.6, 0.72, 0.92 } } },
      { y = 360, x0 = -1200, z0 = -1400, x1 = 1400, z1 = -300, n = 26, r = 150, seed = 29, a = 0.5, drift = 0.002 },
    },
  },
  -- the WIND LOCK (plus/deeplab shutter: iron vanes that open when the drain burns out)
  deep = {
    shutters = { { id = "q9_lock", x0 = -50, z0 = -262, x1 = 50, z1 = -248, open = DRAIN, h = 50 } },
  },
  obstacles = {
    { id = "lq09_dock_sign", kind = "sign", x = 60, y = 0, z = 176, f = 0, look = "lq09.dock_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq09_brandt", char = 27, x = 124, y = 0, z = -112, f = 270, talk = "lq09.talk_brandt", name = "lq09.brandt_name" },
  },
  triggers = {
    { id = "lq09_dock_in", x = 0, y = 0, z = 176, w = 80, d = 12, script = "lq09.dock_in", when = { flag = "lq09.seen_dock", is = false } },
    { id = "lq09_drain_at", x = 158, y = 0, z = -136, w = 12, d = 12, script = "lq09.drain" },
    { id = "lq09_lock", x = 0, y = 0, z = -240, w = 44, d = 6, script = "lq09.lock_shut", when = HOT },
    { id = "lq09_dock_aid", x = -170, y = 12, z = -110, w = 10, d = 10, script = "lq09.first_aid" },   -- the crew's medical chest on the cargo platform
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = -43, y = 0, z = 126, f = 165, scale = 1.14, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -79, y = 0, z = 141, f = 195, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = -96, y = 0, z = 188, f = 180, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = 94, y = 0, z = 179, f = 165, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = -41, y = 0, z = 94, f = 210, scale = 0.94, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = -69, y = 0, z = 93, f = 330, scale = 0.71, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 218, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 218, f = 0, solid = false }, -- polishD way-out marker
    -- the MOORING MAST, the drain, the bow line's winch
    { id = "lq09_mast", piece = "under.girder_tower", x = 190, y = 0, z = -168, f = 270, scale = 0.9, solid = false },
    { id = "drain_gen", piece = "cipher_lab.generator", x = 184, y = 0, z = -120, f = 270, scale = 0.7 },
    { id = "drain_lamp", noSeat = true, piece = "lights.red_light_bar", x = 196, y = 50, z = -140, f = 270, solid = false },
    { id = "winch", piece = "cipher_lab.machine_pipes", x = 190, y = 0, z = -60, f = 270, scale = 0.6 },
    { id = "bollard_1", piece = "original2.bollard", x = 204, y = 0, z = 0, f = 0, solid = false },
    { id = "bollard_2", piece = "original2.bollard", x = 204, y = 0, z = 40, f = 0, solid = false },
    { id = "dock_rope", piece = "original2.rope_coil", x = 180, y = 0, z = 20, f = 0, solid = false },
    { id = "dock_net", piece = "original2.net_rack", x = 120, y = 0, z = 100, f = 270, scale = 0.8 },
    -- the cargo platform (west, under the rock)
    { id = "cargo_crates1", piece = "under.crate_stack", x = -190, y = 12, z = -130, f = 90, scale = 0.7 },
    { id = "cargo_crates2", piece = "pyrite.crate_stack_barrel", x = -150, y = 12, z = -136, f = 0, scale = 0.5 },
    { id = "cargo_drums", piece = "under.barrels_pair", x = -196, y = 12, z = 20, f = 0, scale = 0.6, solid = false },
    { id = "cargo_box", piece = "cipher_lab.metal_crate", x = -120, y = 12, z = 30, f = 30, scale = 0.6, solid = false },
    { id = "aid_chest", piece = "interiors.crate_stack_small", x = -184, y = 12, z = -116, f = 0, scale = 0.7, solid = false },
    { id = "cargo_lamp", piece = "lights.barrel_lantern", x = -110, y = 12, z = -140, f = 0, solid = false },
    -- the Spire's rock over the deck (west / north), the wind lock's frame
    { id = "rock_w1", piece = "legends.crag_wall", x = -214, y = 0, z = -60, f = 90, scale = 1.3, solid = false },
    { id = "rock_w2", piece = "desert.stone_peak_c", x = -226, y = 0, z = 150, f = 0, scale = 1.6, solid = false },
    { id = "rock_n1", piece = "legends.crag_wall", x = -130, y = 0, z = -286, f = 0, scale = 1.2, solid = false },
    { id = "rock_n2", piece = "legends.crag_wall", x = 130, y = 0, z = -286, f = 0, scale = 1.2, solid = false },
    { id = "lock_post_w", piece = "cipher_lab.pipe_post_b", x = -56, y = 0, z = -254, f = 0 },
    { id = "lock_post_e", piece = "cipher_lab.pipe_post_b", x = 56, y = 0, z = -254, f = 0 },
    { id = "lock_lamp", noSeat = true, piece = "lights.red_light_bar", x = 0, y = 56, z = -262, f = 0, solid = false },
    -- the south landing
    { id = "sl_lamp_w", piece = "lights.barrel_lantern", x = -50, y = 0, z = 210, f = 0, solid = false },
    { id = "sl_lamp_e", piece = "lights.barrel_lantern", x = 50, y = 0, z = 210, f = 0, solid = false },
    { id = "sl_crates", piece = "under.crate_stack", x = -120, y = 0, z = 190, f = 90, scale = 0.55 },
    -- the deck's working clutter (clustered: cargo by the cargo platform, rope and nets by the bollards, a crew tent)
    { id = "dk_tent", piece = "original.camp_tent", x = -150, y = 0, z = 130, f = 160, scale = 1.0 },
    { id = "dk_crates1", piece = "under.crate_stack", x = -60, y = 0, z = 110, f = 0, scale = 0.7 },
    { id = "dk_crates2", piece = "pyrite.crate_stack_barrel", x = -80, y = 0, z = 60, f = 90, scale = 0.5 },
    { id = "dk_drums", piece = "under.barrels_pair", x = 100, y = 0, z = 150, f = 0, scale = 0.7, solid = false },
    { id = "dk_box1", piece = "cipher_lab.metal_crate", x = 60, y = 0, z = -170, f = 20, scale = 0.7 },
    { id = "dk_box2", piece = "cipher_lab.steel_cylinders", x = -80, y = 0, z = -190, f = 0, scale = 0.7 },
    { id = "dk_rope2", piece = "original2.rope_coil", x = 130, y = 0, z = 60, f = 0, solid = false },
    { id = "dk_net2", piece = "original2.net_rack", x = 170, y = 0, z = 140, f = 270, scale = 0.7 },
    { id = "dk_bollard3", piece = "original2.bollard", x = 204, y = 0, z = 100, f = 0, solid = false },
    { id = "dk_ledge", piece = "desert.rock_ledge", x = -170, y = 0, z = -200, f = 0, scale = 1.3, solid = false },
    { id = "dk_rock", piece = "desert.rock_cluster", x = -190, y = 0, z = 90, f = 0, scale = 1.1 },
    { id = "dk_lamp3", piece = "lights.street_lamp", x = 30, y = 0, z = 40, f = 0 },
    { id = "dk_lamp4", piece = "lights.street_lamp", x = -30, y = 0, z = -120, f = 0 },
    { id = "dk_winch2", piece = "cipher_lab.generator", x = 80, y = 0, z = 190, f = 180, scale = 0.6 },
    -- rayquaza2 (31.7, room fill): the crew's mess by the tent (a fire, a bench), cargo mid-deck east of the walk line, deck
    -- lamps, a rope store, wind-worn rock at the west lip (the walk line x -40..40, BRANDT, the drain and the ramp stay clear)
    { id = "q2_mess_fire", piece = "original.campfire", x = -110, y = 0, z = 160, f = 0, solid = false },
    { id = "q2_mess_bench", piece = "original2.stone_bench", x = -90, y = 0, z = 128, f = 0, scale = 0.7 },
    { id = "q2_cargo_e1", piece = "under.crate_stack", x = 80, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "q2_cargo_e2", piece = "under.barrels_pair", x = 100, y = 0, z = -10, f = 90, scale = 0.6, solid = false },
    { id = "q2_cargo_e3", piece = "cipher_lab.steel_cylinder", x = 60, y = 0, z = -40, f = 0, scale = 0.7, solid = false },
    { id = "q2_cargo_e4", piece = "pyrite.crate_stack_barrel", x = 150, y = 0, z = 190, f = 180, scale = 0.5 },
    { id = "q2_deck_lamp1", piece = "lights.barrel_lantern", x = -60, y = 0, z = -40, f = 0, solid = false },
    { id = "q2_deck_lamp2", piece = "lights.barrel_lantern", x = 110, y = 0, z = -200, f = 0, solid = false },
    { id = "q2_rope_store", piece = "original2.rope_coil", x = -30, y = 0, z = 170, f = 40, scale = 1.2, solid = false },
    { id = "q2_rope_store2", piece = "original2.rope_coil", x = 150, y = 0, z = -40, f = 140, scale = 1.1, solid = false },
    { id = "q2_rock_w", piece = "desert.hoodoo_a", x = -206, y = 0, z = 190, f = 20, scale = 1.0 },
    { id = "q2_rock_nw", piece = "desert.rock_cluster", x = -150, y = 0, z = -236, f = 0, scale = 1.0 },
  },
  finds = {
    { id = "dock_f1", x = -190, z = -60, item = 19, n = 1 },                -- FULL RESTORE on the cargo platform
    { id = "dock_f2", x = 200, z = 100, item = 68, n = 1, hidden = true },  -- RARE CANDY by the bollards (hidden)
  },
  doors = {
    { id = "to_veil", x = 0, y = 0, z = 224, r = 10, to = { room = "plus:lq09_veil", entry = 2 } },
    { id = "to_crown", x = 0, y = 0, z = -280, r = 10, to = { room = "plus:lq09_crown", entry = 1 }, when = DRAIN },
  },
}
