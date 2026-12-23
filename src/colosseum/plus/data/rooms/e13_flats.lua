-- COLOSSEUM+ RAYQUAZA round 5 room "plus:e13_flats": THE SCOURED FLATS (chapter E13 "The Collector", COLOSSEUM_PLUS.md 3.5
-- E13, 9 #23, 31.14). A dry lake bed west of R1's long road, ringed by wind-cut rock: THE COLLECTOR's SAND-CRAWLER drives its
-- loop over it - a moving fortress (ORIGINAL, plus/spire/CrawlerLook; moved by plus/spire/CrawlerField, its hull a moving
-- wall). Assembled BY REFERENCE: Phenac's sand, Pyrite's red rock and dirt, the desert kit's hoodoos / boulders / bones, the
-- Cipher truck as the scouts' skiff, the library's tents. The plan is no box (doc 23): a lake bed of overlapping basins, the
-- crawler's rutted loop round the middle (three rock stacks on the lake inside it), a south strip where the scouts camp, a
-- rock pocket in the south-west, three SIGNAL POSTS out past the loop - WEST, NORTH, EAST.
--   * THE SCOUT CHASE: crawler scout NIX bolts from the camp when Wes comes near - to the west dunes, then into the south-west
--     pocket where he is cornered (a battle; he drops the SIGNAL LAMP - LQ17's key - and his note);
--   * THE SIGNAL POSTS: the lamp lights a post; the driver stops only for a beam that meets him HEAD-ON - turn the post's lens
--     to face the oncoming crawler, then light it. Parked, the crawler lowers its stern ramp: the BOARDING DOOR (SpireLink).
-- Never a soft-lock: a lens turns round and round, a post can be relit any loop, the crawler stays parked once stopped.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local LAMP = { flag = "e13.key" }
local C1, C2, BEAT = { flag = "e13.chase1" }, { flag = "e13.chase2" }, { flag = "e13.beat_nix" }
return {
  kind = "room",
  id = "plus:e13_flats",
  base = "M1_houseA_1F",
  title = "THE SCOURED FLATS",
  -- 1 = in from R1's long road (south); 2 / 3 / 4 = back down the crawler's stern ramp parked at the WEST / NORTH / EAST post
  -- (past the foot of the ramp: CrawlerRules.rampAt + 28 u, facing away from the crawler)
  entries = { { 0, 0, 470, 180 }, { -300, 0, 132, 180 }, { -172, 0, -260, 270 }, { 300, 0, -152, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "canyon", x0 = -540, z0 = -540, x1 = 540, z1 = 540,
    wallH = 8,
    blocks = {},
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    clear = { 0.78, 0.7, 0.58 },
    light = { amb = { 0.7, 0.64, 0.56 }, inf = { { 0.35, 0.82, 0.45, 1.0, 0.9, 0.74 } },
      pts = { { 190, 30, 380, 1.0, 0.7, 0.4, k = { 1, 0.006, 0.0002 } } } },
    polish = {
      faces = { inset = 4, peaks = 6, tint = { 206, 156, 120 } }, scree = { n = 2.0, r = 7, h = 5 },
      surfaces = { rut = DIRT },
      trails = {
        -- the crawler's ruts round the loop (two tracks a hull's width apart)
        { pts = { { -338, 200 }, { -338, -298 }, { 338, -298 }, { 338, 238 }, { -300, 238 } }, w = 26, lift = 0.6, tint = { 150, 118, 88 } },
        { pts = { { -262, 162 }, { -262, -222 }, { 262, -222 }, { 262, 162 }, { -262, 162 } }, w = 26, lift = 0.6, tint = { 150, 118, 88 } },
        { pts = { { 0, 500 }, { 20, 420 }, { 150, 390 } }, w = 22, lift = 0.8, tint = { 196, 172, 140 } },  -- the scouts' path from the road
      },
      relief = { seed = 1301, noise = { amp = 2.2, scale = 60 }, trails = 1.0,
        mounds = { { -440, 300, 60, 40, 12, 20 }, { 430, 320, 60, 44, 12, -10 }, { -460, -300, 60, 40, 14, 10 }, { 450, -320, 64, 40, 14, 0 },
          { 0, -470, 80, 40, 12, 0 }, { -200, 430, 40, 26, 8, 30 } },
        flat = { { 0, 470, 30 }, { -300, 140, 40 }, { 0, -40, 200 } },
        shade = { k = 0.3 } } },
    terrain = {
      surfaces = { rock = ROCK, dust = SAND, bank = DIRT },
      cliffs = { surface = "rock" },
    },
  },
  -- doc 23: the lake bed's basins and the loop's band; everything else the flats' broken rock (LavaShape -> LavaRock)
  shape = {
    cell = 8, fill = "rock", tall = 70, low = 12, seed = 1307, run = 30, edgeRocks = 0.12,
    open = { { -380, -340, 380, 280 } },
    discs = { { 0, -40, 300 }, { -230, -220, 170 }, { 230, -230, 170 }, { -240, 170, 160 }, { 240, 160, 160 }, { 0, 330, 170 }, { 170, 380, 110 },
      { -200, 400, 90 }, { -340, 360, 70 }, { -420, -40, 90 }, { 420, 20, 90 }, { 0, -400, 100 }, { 80, 470, 70 } },
    paths = {
      { pts = { { 0, 540 }, { 10, 460 }, { 40, 380 } }, w = { 70, 110, 140 } },
      { pts = { { 170, 380 }, { 0, 420 }, { -180, 410 }, { -300, 370 }, { -350, 350 } }, w = { 120, 130, 110, 80, 60 } },
    },
    pillars = { { -60, -60, 22 }, { 80, -10, 16 }, { 20, -150, 14 }, { -470, 200, 20 }, { 470, -180, 18 } },
  },
  fx = { haze = { 0.92, 0.84, 0.7, 0.05 } },
  look = {
    cam = { dist = 320, pitch = 0.78 },
    pools = { { 170, 380, 50, c = { 1.0, 0.7, 0.4 }, a = 0.18 } },
    dust = { rate = 12, x0 = -500, z0 = -500, x1 = 500, z1 = 500, h = 30, c = { 0.95, 0.85, 0.7 }, a = 0.26, wind = 8 },
    grade = { 1.0, 0.9, 0.74, 0.04, vignette = 0.4 },
  },
  -- THE SAND-CRAWLER: its loop, its size, the three SIGNAL POSTS (lens0 = how each lens starts: none faces head-on)
  spire = {
    crawler = {
      path = { { -300, 200 }, { -300, -260 }, { 300, -260 }, { 300, 200 } },
      speed = 44, len = 220, wid = 100, start = 1600,
      posts = {
        { id = "w", x = -392, z = -40, lens0 = 1 },
        { id = "n", x = 0, z = -352, lens0 = 0 },
        { id = "e", x = 392, z = 20, lens0 = 3 },
      },
      board = { room = "plus:e13_hold", entry = 1 },
      x = 0, z = -30, r = 300,   -- (a scene subject: the loop as a whole)
    },
  },
  npcs = {
    -- NIX, the crawler's scout: three places for the chase (one shows at a time)
    { id = "e13_nix1", char = 41, x = 170, y = 0, z = 372, f = 200, talk = "e13.talk_nix", name = "e13.nix_name", when = { all = { { flag = "e13.asked" }, { flag = "e13.chase1", is = false } } } },
    { id = "e13_nix2", char = 41, x = -180, y = 0, z = 404, f = 90, talk = "e13.talk_nix", name = "e13.nix_name", when = { all = { C1, { flag = "e13.chase2", is = false } } } },
    { id = "e13_nix3", char = 41, x = -336, y = 0, z = 356, f = 60, talk = "e13.talk_nix", name = "e13.nix_name", when = { all = { C2, { flag = "e13.nix_gone", is = false } } } },
  },
  triggers = {
    { id = "e13_flats_in", x = 0, y = 0, z = 450, w = 90, d = 14, script = "e13.flats_in", when = { flag = "e13.flats_scene", is = false } },
    { id = "e13_chase1_at", x = 150, y = 0, z = 400, w = 120, d = 90, script = "e13.chase1", when = { all = { { flag = "e13.asked" }, { flag = "e13.chase1", is = false } } } },
    { id = "e13_chase2_at", x = -150, y = 0, z = 410, w = 100, d = 90, script = "e13.chase2", when = { all = { C1, { flag = "e13.chase2", is = false } } } },
    -- the SIGNAL POSTS (the lamp's flag e13.key; uxHint: a light to set)
    { id = "e13_post_w_at", x = -378, y = 0, z = -40, w = 16, d = 16, script = "e13.post_w", uxHint = "light", when = { flag = "e13.boarded", is = false } },
    { id = "e13_post_n_at", x = 0, y = 0, z = -338, w = 16, d = 16, script = "e13.post_n", uxHint = "light", when = { flag = "e13.boarded", is = false } },
    { id = "e13_post_e_at", x = 378, y = 0, z = 20, w = 16, d = 16, script = "e13.post_e", uxHint = "light", when = { flag = "e13.boarded", is = false } },
  },
  props = {
    -- rayquaza6: THE SAND-CRAWLER, its ORIGINAL model in pieces (data/models/library_r6.lua) - each in the crawler's own frame,
    -- moved together every frame by plus/spire/CrawlerField (`crawlerPart` = its offset ox / oy / oz from the crawler's centre
    -- in that frame - bow at -oy - and a turn); its collision is the crawler's own moving circles (solid = false here)
    { id = "e13_cr_band_r", piece = "crawler.track_band", x = 38, y = 0, z = -30, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 38, oy = 0, oz = 0, rot = 0 } },
    { id = "e13_cr_wheels_r", piece = "crawler.track_wheels", x = 38, y = 0, z = -30, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 38, oy = 0, oz = 0, rot = 0 } },
    { id = "e13_cr_band_l", piece = "crawler.track_band", x = -38, y = 0, z = -30, f = 180, solid = false, noSeat = true, crawlerPart = { ox = -38, oy = 0, oz = 0, rot = 180 } },
    { id = "e13_cr_wheels_l", piece = "crawler.track_wheels", x = -38, y = 0, z = -30, f = 180, solid = false, noSeat = true, crawlerPart = { ox = -38, oy = 0, oz = 0, rot = 180 } },
    { id = "e13_cr_bow", piece = "crawler.hull_bow", x = 0, y = 0, z = -30, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 0, oz = 0, rot = 0 } },
    { id = "e13_cr_sec1", piece = "crawler.hull_section", x = 0, y = 0, z = -7.5, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = -22.5, oz = 0, rot = 0 } },
    { id = "e13_cr_sec2", piece = "crawler.hull_section", x = 0, y = 0, z = -42.5, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 12.5, oz = 0, rot = 0 } },
    { id = "e13_cr_sec3", piece = "crawler.hull_section", x = 0, y = 0, z = -77.5, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 47.5, oz = 0, rot = 0 } },
    { id = "e13_cr_sec4", piece = "crawler.hull_section", x = 0, y = 0, z = -112.5, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 82.5, oz = 0, rot = 0 } },
    { id = "e13_cr_stern", piece = "crawler.hull_stern", x = 0, y = 0, z = -30, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 0, oz = 0, rot = 0 } },
    { id = "e13_cr_racks_r", piece = "crawler.racks", x = 0, y = 0, z = -30, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 0, oz = 0, rot = 0 } },
    { id = "e13_cr_racks_l", piece = "crawler.racks", x = 0, y = 0, z = -30, f = 180, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 0, oz = 0, rot = 180 } },
    { id = "e13_cr_stack_r", piece = "crawler.stack", x = 22, y = 0, z = -110, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 22, oy = 80, oz = 0, rot = 0 } },
    { id = "e13_cr_stack_l", piece = "crawler.stack", x = -22, y = 0, z = -110, f = 0, solid = false, noSeat = true, crawlerPart = { ox = -22, oy = 80, oz = 0, rot = 0 } },
    { id = "e13_cr_bridge", piece = "crawler.bridge", x = 0, y = 0, z = 25, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = -55, oz = 72, rot = 0 } },
    { id = "e13_cr_crane", piece = "crawler.crane", x = 0, y = 0, z = -60, f = 0, solid = false, noSeat = true, crawlerPart = { ox = 0, oy = 30, oz = 72, rot = 0 } },
    -- rayquaza6 (density standard 22): rock islands inside the crawler's loop and by the camp (the loop band stays open)
    { id = "e13_isle1", piece = "desert.hoodoo_pair", x = -150, y = 0, z = -70, f = 0, scale = 2.0 },
    { id = "e13_isle2", piece = "desert.stone_peak_b", x = 150, y = 0, z = -110, f = 67, scale = 1.8 },
    { id = "e13_isle3", piece = "desert.hoodoo_a", x = -130, y = 0, z = 90, f = 134, scale = 2.0 },
    { id = "e13_isle4", piece = "desert.rock_cluster", x = 110, y = 0, z = 80, f = 201, scale = 2.2 },
    { id = "e13_isle5", piece = "desert.boulder_b", x = -20, y = 0, z = 70, f = 268, scale = 2.0 },
    { id = "e13_isle6", piece = "desert.stone_peak_c", x = -40, y = 0, z = -170, f = 335, scale = 1.8 },
    { id = "e13_isle7", piece = "desert.boulder_e", x = 200, y = 0, z = 10, f = 42, scale = 1.8 },
    { id = "e13_isle8", piece = "desert.rock_cluster", x = -210, y = 0, z = -10, f = 109, scale = 2.0 },
    { id = "e13_isle9", piece = "desert.boulder_h", x = -60, y = 0, z = 300, f = 176, scale = 1.6 },
    { id = "e13_isle10", piece = "desert.rock_cluster", x = 280, y = 0, z = 330, f = 243, scale = 1.8 },
    -- the scouts' camp by their sand-skiff
    { id = "e13_skiff", piece = "cipher_lab.cipher_truck", x = 230, y = 0, z = 420, f = 250, scale = 1.0 },
    { id = "e13_tent", piece = "original.camp_tent", x = 120, y = 0, z = 440, f = 200, scale = 0.9 },
    { id = "e13_campfire", piece = "original.campfire", x = 150, y = 0, z = 420, f = 0, solid = false },
    { id = "e13_crates", piece = "under.crate_stack", x = 260, y = 0, z = 360, f = 10, scale = 0.6 },
    { id = "e13_camp_lamp", piece = "lights.barrel_lantern", x = 100, y = 0, z = 400, f = 0, solid = false },
    { id = "e13_drums", piece = "outskirt.drums_green_pair", x = 210, y = 0, z = 470, f = 40, scale = 1.0 },
    -- the signal posts (a tall lamp standard each; CrawlerLook draws the lens and the beam)
    { id = "e13_post_w", piece = "lights.street_lamp", x = -392, y = 0, z = -40, f = 90, scale = 1.0 },
    { id = "e13_post_n", piece = "lights.street_lamp", x = 0, y = 0, z = -352, f = 0, scale = 1.0 },
    { id = "e13_post_e", piece = "lights.street_lamp", x = 392, y = 0, z = 20, f = 270, scale = 1.0 },
    -- the lake bed: the rock stacks inside the loop, bones, glass-bright salt crust
    { id = "e13_stack1", piece = "desert.hoodoo_a", x = -60, y = 0, z = -60, f = 0, scale = 1.8 },
    { id = "e13_stack2", piece = "desert.hoodoo_pair", x = 80, y = 0, z = -10, f = 60, scale = 1.5 },
    { id = "e13_stack3", piece = "desert.stone_peak_c", x = 20, y = 0, z = -150, f = 20, scale = 1.4 },
    { id = "e13_bones", piece = "original3.bones", x = -150, y = 0, z = 40, f = 120, scale = 1.6, solid = false },
    { id = "e13_bones2", piece = "original3.bones", x = 140, y = 0, z = -120, f = 300, scale = 1.2, solid = false },
    { id = "e13_flat1", piece = "desert.rock_flat_a", x = -120, y = 0, z = -170, f = 0, scale = 1.6, solid = false },
    { id = "e13_flat2", piece = "desert.rock_flat_c", x = 160, y = 0, z = 60, f = 70, scale = 1.4, solid = false },
    { id = "e13_grass1", piece = "original3.dry_grass", x = -260, y = 0, z = 430, f = 0, scale = 1.2, solid = false },
    { id = "e13_grass2", piece = "original3.dry_grass", x = 300, y = 0, z = 470, f = 40, scale = 1.1, solid = false },
    { id = "e13_boulder1", piece = "desert.boulder_b", x = -430, y = 0, z = 120, f = 0, scale = 1.6 },
    { id = "e13_boulder2", piece = "desert.boulder_e", x = 440, y = 0, z = 180, f = 40, scale = 1.5 },
    { id = "e13_boulder3", piece = "desert.boulder_h", x = 260, y = 0, z = -420, f = 80, scale = 1.6 },
    { id = "e13_boulder4", piece = "desert.rock_cluster", x = -270, y = 0, z = -420, f = 10, scale = 1.4 },
    { id = "e13_pocket_rocks", piece = "desert.rock_cluster", x = -390, y = 0, z = 400, f = 50, scale = 1.3 },
  },
  finds = {
    { id = "e13_flats_f1", x = -150, z = 40, item = 25, n = 1, hidden = true },   -- MAX REVIVE in the bones
    { id = "e13_flats_f2", x = 262, z = 446, item = 108, n = 2 }, -- polishC: on the open bed by the drums (was 300,470 - inside the rim rock)                 -- STARDUST x2 by the drums
  },
  doors = {
    { id = "to_road", x = 0, y = 0, z = 508, r = 14, to = { room = "plus:road_r1", entry = 99 } },
  },
}
