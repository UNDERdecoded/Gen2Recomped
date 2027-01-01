-- COLOSSEUM+ KYOGRE round 9 room "plus:whirl_grotto": THE GROTTO UNDER THE SHIP (LQ08 "Silver in the Storm"). Under the storm
-- the sea is still: DIVEd down from the dark water by MORROW's stern, Wes comes into a reef cave whose roof is the ship's own
-- hull hanging in the water (drawn - ocean/OceanHull, its underside). A winding gully north-west, kelp and coral, up a shelf
-- to a LIGHT SHAFT: the AIR CAVE above (plus:whirl_cave), where the crew come and go without passing the whirlpools.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:whirl_grotto",
  base = "M1_houseA_1F",
  title = "THE GROTTO UNDER THE SHIP",
  underwater = true,
  underLook = { "cave", caus = 0.3, beams = 0.24 }, -- under1: the look below the water (plus/under/UnderLook1)
  -- 1 = DIVEd down from the shoals (under the stern); 2 = back down from the air cave (by its shaft)
  entries = { { 46, 0, 188, 180 }, { -150, 30, -196, 0 } }, -- kyogre11 (POLISH-WRAP: the spawn's camera saw only rock / hull): in from the mouth into the gully
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -280, z0 = -300, x1 = 240, z1 = 300,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.01, 0.04, 0.07 },
  },
  ocean = {
    amb = { 0.3, 0.42, 0.52 },
    fog = { 220, 1000, 0.02, 0.08, 0.14 },
    shape = {
      cell = 8, simplify = 5,
      areas = {
        -- THE MOUTH (under the stern)
        { "poly", h = 0, pts = { { -10, 210 }, { 40, 196 }, { 84, 214 }, { 90, 258 }, { 56, 284 }, { 6, 280 }, { -22, 250 } } },
        -- THE GULLY: winding north-west
        { "path", h = 0, w = 54, pts = { { 30, 220 }, { 70, 140 }, { 40, 60 }, { -40, 20 }, { -90, -40 }, { -110, -100 } } },
        { "poly", h = 0, pts = { { -150, -70 }, { -70, -80 }, { -40, -130 }, { -90, -160 }, { -170, -140 } } },   -- the kelp hollow
        { "disc", 100, 100, 30, h = 0 }, { "disc", -60, 70, 26, h = 0 },                                            -- side pockets
        -- THE SHELF (30) and the shaft's pool
        { "poly", h = 30, pts = { { -230, -170 }, { -170, -186 }, { -96, -176 }, { -76, -220 }, { -110, -262 }, { -190, -266 }, { -240, -226 } } },
        { "cut", 20, 120, 14 }, { "cut", -10, 40, 12 },
      },
      ramps = {
        { -140, -192, -92, -138, 30, 0, axis = "z" },   -- the hollow up onto the shelf
      },
      face = { h = 64, over = 0, amp = 15, scale = 26, low = 14, lowCrown = 18, --[[ kyogre11 (POLISH-WRAP: the 120 u faces with a 24 u overhang roofed the narrow gully - from above only their dark crowns showed) ]] tile = 56, tex = ROCK, crownTex = ROCK, tint = { 150, 190, 204 }, drips = 20, topDark = 0.7, seed = 97 },
      ledge = { amp = 6, tex = ROCK, tint = { 176, 210, 220 } },
    },
    -- the ship's hull overhead (its underside), its keel along the gully
    -- kyogre11 (POLISH-WRAP / build-right audit: the spawn camera saw only a dark plane): the hull's underside drawn here filled
    -- the underwater camera's view whatever its height (`at`); taken out - the ship overhead is left to the line and the shoals.
    boulders = { { 110, 230, 12, 8 }, { -20, 150, 10, 7 }, { 60, 20, 14, 9 }, { -150, -110, 10, 7 }, { -210, -240, 12, 8, y = 30 } },
    glows = {
      { 60, 6, 250, 8, c = { 0.35, 1.0, 0.9 } }, { 100, 6, 100, 7, c = { 0.5, 0.85, 1.0 } }, { -60, 6, 70, 7, c = { 0.95, 0.5, 0.9 } },
      { -110, 6, -110, 8, c = { 0.3, 0.95, 1.0 } }, { -170, 36, -240, 9, c = { 0.9, 0.9, 0.7 }, pulse = 0.6 },
    },
    jellies = { { 40, 120, 70, 6 }, { -100, -60, 80, 7, c = { 0.5, 0.85, 1.0 } } },
    shafts = { { -170, -226, 26, y0 = 30, y1 = 260 } },
  },
  look = { cam = { dist = 160, pitch = 0.95 } }, -- kyogre11 (POLISH-WRAP): a closer, steeper frame - the 250 / 0.78 eye sat at the south rock's crown (only rock showed)
  obstacles = {
    { id = "grotto_up_shoals", kind = "shaft", x = 30, y = 0, z = 256, r = 16, to = { room = "plus:whirl_shoals", entry = 2 } },
    { id = "grotto_up_cave", kind = "shaft", x = -170, y = 30, z = -226, r = 18, to = { room = "plus:whirl_cave", entry = 1 } },
  },
  triggers = {
    { id = "lq08_grotto_in", x = 46, y = 0, z = 168, w = 80, d = 20, h = 30, script = "lq08.grotto", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { flag = "lq08.seen_grotto", is = false } },
  },
  zones = { { id = "whirl_grotto_wild", x = -40, y = 0, z = 60, w = 120, d = 120, h = 30, table = "whirl.whirl_dive", rate = 0.03 } },
  props = {
    -- under1: dressed along the walls, off every way, item and wheel (nothing here blocks)
    { id = "un_1", piece = "reef1.sea_chest", x = -84, y = 0, z = -64, f = -20, scale = 0.70, solid = false }, { id = "un_2", piece = "reef1.column_sunk", x = -44, y = 0, z = 76, f = 347, scale = 0.90, solid = false },
    { id = "un_3", piece = "reef1.planks_sunk", x = 76, y = 0, z = 96, f = 125, scale = 0.80, solid = false }, { id = "un_4", piece = "reef1.sea_fan", x = -44, y = 0, z = 6, f = -51, scale = 1.48, solid = false },
    { id = "un_5", piece = "reef1.sea_fan", x = 6, y = 0, z = 56, f = 72, scale = 1.44, solid = false }, { id = "un_6", piece = "reef1.sea_fan", x = -104, y = 0, z = -104, f = -102, scale = 1.18, solid = false },
    { id = "un_7", piece = "reef1.sea_fan", x = -134, y = 0, z = -134, f = 8, scale = 1.50, solid = false }, { id = "un_8", piece = "reef1.coral_table", x = -34, y = 0, z = 36, f = 135, scale = 1.17, solid = false },
    { id = "un_9", piece = "reef1.coral_table", x = 36, y = 0, z = 96, f = 87, scale = 1.02, solid = false }, { id = "un_10", piece = "reef1.coral_stag", x = -74, y = 0, z = -4, f = 114, scale = 0.98, solid = false },
    { id = "un_11", piece = "reef1.coral_stag", x = -74, y = 0, z = 76, f = 128, scale = 0.91, solid = false }, { id = "un_12", piece = "reef1.coral_stag", x = 56, y = 0, z = 76, f = 60, scale = 1.02, solid = false },
    { id = "un_13", piece = "reef1.kelp_short", x = -74, y = 0, z = -34, f = 101, scale = 0.95, solid = false }, { id = "un_14", piece = "reef1.kelp_short", x = -94, y = 0, z = -84, f = 307, scale = 0.98, solid = false },
    { id = "un_15", piece = "reef1.kelp_short", x = -104, y = 0, z = -44, f = 329, scale = 1.09, solid = false }, { id = "un_16", piece = "reef1.kelp_short", x = -114, y = 0, z = -84, f = 43, scale = 0.96, solid = false },
    { id = "un_17", piece = "reef1.shell_bed", x = -124, y = 30, z = -234, f = 82, scale = 0.87, solid = false }, { id = "un_18", piece = "reef1.shell_bed", x = 36, y = 0, z = 56, f = 256, scale = 0.92, solid = false },
    -- /under1
    { id = "pe3_reef1", piece = "original3.basalt_rock", x = -72, y = 0, z = -114, --[[ kyogre11: the outcrop moved to the hollow's east side (it stood across the way to the shelf's ramp) ]] f = 40, scale = 1.6 }, -- polishE3: a reef outcrop joined to the coral head (one landmark, 900+ u2)
    { id = "pe3_reef2", piece = "original.coral_rock", x = -84, y = 0, z = -100, --[[ kyogre11 ]] f = 200, scale = 1.3 }, -- polishE3
    { id = "pe2_d1_1", piece = "original.coral_rock", x = -64, y = 0, z = -96, --[[ kyogre11 ]] f = 0, scale = 1.9 }, -- polishE3: a coral head big enough to read as a landmark -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original3.kelp_tall", x = -76, y = 0, z = -86, --[[ kyogre11 ]] f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "original3.barnacle_rock", x = -150, y = 0, z = -96, --[[ kyogre11 ]] f = 0, scale = 1.4 }, -- polishE3 -- polishE2: density (REF11 near / walk)
    { id = "g_kelp1", piece = "original3.kelp_tall", x = 80, y = 0, z = 250, f = 0, solid = false, scale = 1.2 },
    { id = "g_kelp2", piece = "original3.kelp_tall", x = -10, y = 0, z = 230, f = 90, solid = false },
    { id = "g_weed1", piece = "original.seaweed", x = 70, y = 0, z = 160, f = 40, solid = false },
    { id = "g_barn", piece = "original3.barnacle_rock", x = 76, y = 0, z = 74, --[[ kyogre11: out of the gully's wall ]] f = 0, scale = 0.8 },
    { id = "g_coral1", piece = "original.coral_rock", x = -58, y = 0, z = 70, --[[ kyogre11: into the side pocket (was in the wall) ]] f = 60, scale = 0.8 },
    { id = "g_kelp3", piece = "original3.kelp_tall", x = -130, y = 0, z = -90, f = 30, solid = false, scale = 1.1 },
    { id = "g_coral2", piece = "original.coral_rock", x = -56, y = 0, z = -122, --[[ kyogre11 ]] f = 120 },
    { id = "g_anchor", piece = "original2.rope_coil", x = 4, y = 0, z = 40, --[[ kyogre11: on the gully floor (was in the wall) ]] f = 0, solid = false },
    { id = "g_kelp4", piece = "original3.kelp_tall", x = -220, y = 30, z = -190, f = 0, solid = false },
    { id = "g_crate", piece = "reef1.crate_sunk", x = -120, y = 30, z = -250, f = 20, scale = 0.84 },
  },
  finds = {
    { id = "whirl_f1", x = 100, z = 100, item = 109, n = 1, hidden = true },   -- STAR PIECE (the east pocket)
  },
  doors = {},
}
