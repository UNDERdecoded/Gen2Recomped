-- COLOSSEUM+ round 17 room "plus:p1_canyon": THE CANYON ROAD below the Snagem hideout and OSKER's HOMESTEAD at its end
-- (COLOSSEUM_PLUS.md 9 #1 "+ 1 new road", chapter P1 "Last Job"). A NEW outdoor canyon (hm/HmGround `canyon`) ASSEMBLED
-- IN THE ORRE LOOK BY REFERENCE: Pyrite's red cliff rock for the walls, packed dirt for the road, Phenac's sand on the
-- flats; the disc's desert rock / Stand fences / drums / crates / water tank, Mt. Battle's bushes and Agate's stumps for
-- the one green corner, the library's shrubs and oaks. Original: the layout.
--   * the road comes in from the hideout at the south (entry 1, facing north - the camera behind, the canyon ahead), winds
--     between two rock spurs and opens onto the HOMESTEAD's flat at the north end: OSKER's hut (its door to the camera),
--     a fenced pen, the water tank on its legs, a dry garden coming back to green round the OLD WELL;
--   * MIRA, OSKER and the ZIGZAGOON stand in the yard; the scene starts when Wes walks up (the trigger across the road).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local HOME = { flag = "p1.homestead" }
local NOT_HOME = { flag = "p1.homestead", is = false }
local NOT_HID = { flag = "p1.hid", is = false }
return {
  kind = "room",
  id = "plus:p1_canyon",
  base = "M1_houseA_1F",
  title = "THE CANYON ROAD",
  music = "road", -- cpprofix1: the + roads' song (the world map's, worldmap/WorldMap.MUSIC; prologue/Prologue.roomMusic)
  entries = { { 0, 10, 236, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -380, x1 = 200, z1 = 300,
    camCut = { h = 12 },
    blocks = { { -200, 272, 200, 300 } },                 -- (behind the camera: the road back up to the hideout)
    -- plus17 (user request 2026-12-18, "no square boxes"; the Pyrite caves as the reference): the canyon WINDS between
    -- staggered rock walls of different heights - the road comes down off a raised ENTRY SHELF, bends east past a side
    -- ALCOVE, through the NARROWS, swings west under a ROCK SHELF (a ramp up to it), and opens into the homestead's basin,
    -- whose yard stands on a raised TERRACE (steps up from the road). Every wall / level is drawn as layered strata.
    walls = {
      { -200, -380, 200, -352, 60 },                       -- the basin's back wall
      -- the entry shelf's flanks
      { -200, 170, -70, 272, 62 }, { 80, 170, 200, 272, 8 },   -- (east: a low lip - the bend's camera side)
      -- the bend: the west side broken by an ALCOVE (x -80..-40, z 110..140), the east a straight scarp
      { -200, 90, -80, 170, 56 }, { -80, 140, -40, 170, 48 }, { -80, 90, -40, 110, 8 }, { 90, 90, 200, 170, 60 },
      -- the NARROWS (a boulder spur leans in from the east)
      { -200, 20, -60, 90, 8 },   -- (low: the swing's camera side)
      { 50, 20, 200, 90, 54 }, { 30, 44, 50, 70, 28 },
      -- the swing west: the road under the west shelf, the east wall standing forward
      { -200, -60, -130, 20, 60 }, { 10, -60, 200, 20, 58 }, { 10, -60, 40, -30, 30 },
      -- the approach (plus18: the east nook filled - POLISH r11 audit, its low wall hid Wes from the zoom camera)
      { -200, -150, -110, -60, 8 }, { 90, -150, 200, -60, 8 },
      -- the basin's flanks (plus18: the east one stepped down to a low shoulder by the approach - POLISH r11 audit HIGH)
      { -200, -352, -170, -150, 50 }, { 170, -352, 200, -210, 50 }, { 140, -210, 200, -150, 8 },
    },
    levels = {
      { -70, 170, 80, 272, 10 },                           -- the ENTRY SHELF (the road from the hideout)
      { -130, -50, -96, 10, 14 },                          -- the WEST ROCK SHELF over the swing
      { -150, -352, 150, -236, 8 },                        -- the homestead's TERRACE
      { 112, -352, 170, -310, 18 },                        -- a high ledge against the basin's back wall (rock, no way up)
      { -80, 110, -60, 140, 6 },                           -- the alcove's step
    },
    ramps = {
      { -40, 140, 40, 170, 0, 10, axis = "z" },            -- down off the entry shelf
      { -96, -30, -76, -10, 14, 0, axis = "x" },           -- up onto the west shelf
      { -30, -236, 30, -206, 8, 0, axis = "z" },           -- the terrace steps
    },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 206, 170, 136 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 4, tint = { 200, 150, 120 } },
      surfaces = { trail = DIRT },
      trails = {
        -- the canyon road: up from the hideout, round the west spur, round the east spur, into the homestead
        { pts = { { 0, 280 }, { 0, 200 }, { 0, 150 }, { 20, 120 }, { -5, 60 }, { -50, 0 }, { -60, -40 }, { -10, -110 }, { 0, -200 } }, w = 26, lift = 1.0, tint = { 190, 150, 116 } },
        -- the homestead's trodden yard
        { pts = { { -70, -230 }, { 0, -214 }, { 70, -230 }, { 60, -290 }, { -60, -290 }, { -70, -230 } }, w = 30, lift = 1.0, tint = { 200, 168, 132 } },
      },
      relief = { seed = 71, noise = { amp = 1.8, scale = 44 }, trails = 1.2,
        mounds = { { -150, 220, 34, 26, 14, 10 }, { 150, 200, 40, 30, 16, -10 }, { 150, 90, 30, 30, 12, 0 }, { -160, -60, 40, 34, 14, 0 },
          { 160, -140, 30, 24, 10, 20 }, { -150, -200, 26, 20, 8, 0 } },
        ridges = { { pts = { { 186, 260 }, { 176, 120 }, { 186, 40 } }, w = 20, h = 10 } },
        flat = { { 0, 236, 24 }, { 0, -250, 90 }, { 60, -250, 30 }, { -70, -310, 40 }, { 30, 160, 16 }, { -30, 30, 16 } },
        shade = { k = 0.3 } } },
    clear = { 0.82, 0.62, 0.46 },
    light = { amb = { 0.62, 0.54, 0.46 }, inf = { { 0.35, 0.85, 0.35, 0.98, 0.86, 0.7 } } },
    terrain = {
      surfaces = { rock = ROCK, sand = SAND, dirt = DIRT },
      cliffs = { surface = "rock" },
      lumps = { { x = -190, z = 30, r = 16, h = 10 }, { x = 190, z = -60, r = 16, h = 10 } },
    },
  },
  fx = { haze = { 0.94, 0.78, 0.62, 0.05 } },
  look = {
    birds = { { 0, -100, 140, 120, n = 3, speed = 0.25, c = { 52, 40, 36 } } },
    dust = { rate = 10, x0 = -200, z0 = -380, x1 = 200, z1 = 300, h = 30, c = { 1.0, 0.88, 0.7 }, a = 0.45, wind = 6 },
    mist = { { 0, 200, 60, c = { 0.92, 0.78, 0.62 }, a = 0.08 } },
    grade = { 1.0, 0.86, 0.68, 0.05, vignette = 0.22 },
  },
  buildings = {
    -- OSKER's hut: the Stand's building kit, its door to the camera (not a way in: the family stands outside)
    { id = "p1_hut", style = "outskirt", kit = "shell_hut", x = -70, y = 8, z = -318, f = 0, door = false },
  },
  obstacles = {
    { id = "p1_home_sign", kind = "sign", x = 40, y = 0, z = -160, f = 0, look = "p1.home_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    -- fix-plus 1 (user: "people standing inside the cliffs"): BRISK on the ENTRY SHELF (level 10) and the homestead's people on
    -- its TERRACE (level 8) - plus17's shape pass raised those floors and left them at y 0, inside the rock
    { id = "p1_brisk", char = 108, x = 22, y = 10, z = 196, f = 180, talk = "p1.talk_brisk_canyon", name = "p1.brisk_name", when = NOT_HOME },
    { id = "p1_brisk_after", char = 108, x = 30, y = 0, z = -160, f = 180, talk = "p1.talk_brisk_canyon", name = "p1.brisk_name", when = HOME },
    { id = "p1_mira", char = 49, x = -10, y = 8, z = -262, f = 0, talk = "p1.talk_mira", name = "p1.mira_name" },
    { id = "p1_osker", char = 14, x = -46, y = 8, z = -270, f = 20, talk = "p1.talk_osker", name = "p1.osker_name" },
    { id = "p1_zig", char = 85, x = 6, y = 8, z = -258, f = 0, name = "p1.zig_name", talk = "p1.zig", when = NOT_HID },
  },
  props = {
    -- the homestead: pen fence, water tank, well, drums, the dry garden turning green round the well
    { id = "p1_tank", piece = "pyrite.water_tank", x = 96, y = 0, z = -330, f = 0, scale = 0.4 },
    { id = "p1_well", piece = "phenac.planter_round", x = 70, y = 0, z = -250, f = 0, scale = 0.55 },
    { id = "p1_rope", piece = "original2.rope_coil", x = 84, y = 0, z = -238, f = 0, scale = 0.8, solid = false },
    { id = "p1_pen_a", piece = "outskirt.fence_run_b", x = -140, y = 0, z = -250, f = 90, scale = 0.6 },
    { id = "p1_pen_b", piece = "outskirt.fence_run_b", x = -110, y = 0, z = -200, f = 0, scale = 0.6 },
    { id = "p1_drums_h", piece = "outskirt.drums_green_pair", x = 140, y = 0, z = -260, f = 0, scale = 0.9 },
    { id = "p1_crate_h", piece = "outskirt.crate_wheel", x = -130, y = 0, z = -300, f = 30, scale = 0.7 },
    { id = "p1_wheel", piece = "outskirt.wagon_wheel", x = -20, y = 0, z = -320, f = 0, scale = 0.9, solid = false },
    { id = "p1_bush1", piece = "mt_battle.bush_a", x = 94, y = 0, z = -270, f = 0, scale = 0.8 },
    { id = "p1_bush2", piece = "mt_battle.bush_c", x = 46, y = 0, z = -276, f = 0, scale = 0.7 },
    { id = "p1_stump", piece = "agate.stump", x = 120, y = 0, z = -210, f = 0, scale = 0.5 },
    { id = "p1_oak", piece = "original3.orre_oak", x = 150, y = 0, z = -290, f = 0, scale = 0.7 },
    -- the road: desert rock along the spurs, a bike track's drums, bones, shrubs
    { id = "p1_r1", piece = "desert.rock_cluster", x = -50, y = 0, z = 30, f = 20, scale = 0.9 },
    { id = "p1_r2", piece = "desert.boulder_j", x = 70, y = 0, z = -100, f = 300, scale = 1.0 },
    { id = "p1_r3", piece = "desert.rock_flat_a", x = -100, y = 0, z = -100, f = 0, scale = 1.0, solid = false }, -- (low: a tall hoodoo hid Wes from the camera, POLISH r10 audit)
    { id = "p1_r4", piece = "desert.rock_flat_b", x = 82, y = 0, z = 130, f = 180, scale = 1.0, solid = false }, -- (low: the ledge hid Wes)
    { id = "p1_r5", piece = "desert.stone_a", x = 60, y = 0, z = 110, f = 0, scale = 1.0, solid = false },
    { id = "p1_r6", piece = "desert.stone_b", x = -70, y = 0, z = -40, f = 40, scale = 1.0, solid = false },
    { id = "p1_r7", piece = "desert.rock_pair_low", x = 70, y = 0, z = -130, f = 0, scale = 0.9 },
    { id = "p1_r8", piece = "desert.boulder_g", x = -58, y = 0, z = 190, f = 0, scale = 1.0 },
    { id = "p1_bones", piece = "original3.bones", x = -45, y = 0, z = 60, f = 40, scale = 0.8, solid = false },
    { id = "p1_shrub1", piece = "original.desert_shrub", x = 66, y = 0, z = 200, f = 0, scale = 1.0, solid = false },
    { id = "p1_shrub2", piece = "original.desert_shrub", x = -100, y = 0, z = -150, f = 90, scale = 1.0, solid = false },
    { id = "p1_cactus", piece = "original3.cactus_barrel", x = 70, y = 0, z = 250, f = 0, scale = 1.0 },
    { id = "p1_grass1", piece = "original3.dry_grass", x = -60, y = 0, z = 170, f = 0, scale = 1.0, solid = false },
    -- (density: the road's verges)
    { id = "p1_v1", piece = "desert.rock_pair_low", x = -60, y = 0, z = 200, f = 30, scale = 0.8 },
    { id = "p1_v2", piece = "original3.dry_grass", x = 60, y = 0, z = 150, f = 0, solid = false },
    { id = "p1_v3", piece = "desert.stone_c", x = -20, y = 0, z = 120, f = 0, solid = false },
    { id = "p1_v4", piece = "original.desert_shrub", x = 35, y = 0, z = 75, f = 0, solid = false },
    { id = "p1_v5", piece = "desert.boulder_b", x = 0, y = 0, z = -30, f = 60, scale = 0.7 },
    { id = "p1_v6", piece = "original3.prickly_pear", x = -90, y = 0, z = -70, f = 0 },
    { id = "p1_v7", piece = "original3.dry_grass", x = 40, y = 0, z = -100, f = 0, solid = false },
    { id = "p1_v8", piece = "desert.rock_shards", x = -40, y = 0, z = -130, f = 0, solid = false },
    { id = "p1_v9", piece = "original3.bones", x = 70, y = 0, z = 100, f = 120, scale = 0.6, solid = false },
    { id = "p1_v10", piece = "desert.stone_peak_a", x = -62, y = 0, z = 125, f = 0, scale = 0.8 },
    { id = "p1_v11", piece = "original.desert_shrub", x = -140, y = 0, z = -240, f = 0, solid = false },
    { id = "p1_v12", piece = "mt_battle.bush_b", x = -30, y = 0, z = -300, f = 0, scale = 0.7 },
    -- plus17 (the shape rework): rock masses seated on the walls' feet and corners, so no wall edge reads as a straight box line
    { id = "p1_w1", piece = "desert.rock_cluster", x = -72, y = 0, z = 182, f = 30, scale = 0.9 },
    { id = "p1_w2", piece = "desert.boulder_g", x = 84, y = 0, z = 176, f = 200, scale = 0.9 },
    { id = "p1_w3", piece = "desert.rock_ledge", x = -40, y = 0, z = 96, f = 90, scale = 0.7, solid = false },
    { id = "p1_w4", piece = "desert.boulder_j", x = 52, y = 0, z = 26, f = 40, scale = 0.8 },
    { id = "p1_w5", piece = "desert.rock_pair_tall", x = -62, y = 0, z = 86, f = 0, scale = 0.6 },
    { id = "p1_w6", piece = "desert.rock_cluster", x = 14, y = 0, z = -56, f = 120, scale = 0.8 },
    { id = "p1_w7", piece = "desert.boulder_b", x = -128, y = 0, z = -56, f = 0, scale = 0.8 },
    { id = "p1_w8", piece = "desert.rock_stack", x = 92, y = 0, z = -150, f = 60, scale = 0.7 },
    { id = "p1_w9", piece = "desert.rock_cluster", x = -112, y = 0, z = -150, f = 300, scale = 0.9 },
    { id = "p1_w10", piece = "desert.rock_flat_c", x = -168, y = 0, z = -200, f = 0, scale = 1.0, solid = false },
    { id = "p1_w11", piece = "desert.rock_flat_a", x = 166, y = 0, z = -220, f = 90, scale = 1.0, solid = false },
    { id = "p1_grass2", piece = "original3.dry_grass", x = -112, y = 14, z = -20, f = 0, scale = 1.0, solid = false },
  },
  triggers = {
    { id = "p1_canyon_in", x = 0, y = 0, z = 220, w = 40, d = 10, script = "p1.canyon" },
    -- the homestead scene: across the road where it opens onto the flat
    { id = "p1_home_t", x = 0, y = 0, z = -196, w = 80, d = 10, script = "p1.homestead", when = NOT_HOME },
    { id = "p1_well_t", x = 70, y = 0, z = -236, w = 12, d = 8, script = "p1.well" },
  },
  doors = {
    { id = "back_up", x = 0, y = 0, z = 262, r = 16, to = { room = "plus:p1_yard", entry = 2 } }, -- plus18: (the yard's south road)
  },
}
