-- COLOSSEUM+ CPLUS-PLACES-2 room "plus:rl_mirrorlake": THE MIRRORLAKE (-- cpplaces2; USER 2026-12-26: "make sure the places in the
-- cutscenes we made are accessible"). The opening cinematic's SUICUNE land (intro/CpiShots4 LAND.lake + CpiBeastLand: a still
-- lake in a basin of pines, reeds at the shore, snow peaks beyond, mist on the water) and the montage card THE MIRRORLAKE
-- (CpcShots / CpcWorld D.mirrorlake: the stone in the spring, reeds, ring stones, the far pines) as a REAL WALKABLE PLACE:
--   SOUTH  the drop skiff's landing and its pilot (the way back to the AERIE II - always here);
--   MID    THE MIRRORLAKE (animated water, ocean/OceanLook's lake; SURF crosses it) with THE STONE IN THE SPRING standing in
--          it; the shore paths round it west and east (reeds, ferns, mossy ring stones, pines);
--   NORTH  the north shore: the hunters' CAPTURE SITE - where they froze SUICUNE on the water's edge: the ice they left
--          (glossy sheet, crystal clusters, frost), the cargo sled, a floodlight, crates; the RECORD (A: the log + what
--          SUICUNE left behind).
-- Mist on the water, a cool clear grade. WAY IN: post-credits, the AERIE II's drop skiff (quest "roamlands", NAVIGATOR KIT);
-- once visited, FLY lands here too (townMap, FLY only).
-- 1 = off the skiff (south, facing north)
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local GRASS = { room = "M3_out", mat = 1, px = { 0, 64, 256, 64 }, tile = 36 }
local MEADOW = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
-- THE LAKE: an ellipse round (0, -135), 150 x 95, lobed a little (the shore paths go round it on both sides)
local LAKE = {}
for i = 0, 17 do
  local a = i / 18 * math.pi * 2
  local k = 1 + 0.06 * math.sin(a * 3 + 0.9)
  LAKE[#LAKE + 1] = { math.floor(math.cos(a) * 150 * k + 0.5), math.floor(-135 + math.sin(a) * 95 * k + 0.5) }
end
local props = {
  -- the drop skiff on the landing
  { id = "rm_skiff", piece = "crowns.skiff", x = 120, y = 8, z = 168, f = 300 },
  { id = "rm_skiff_b", piece = "crowns.skiff_b", x = 120, y = 8, z = 168, f = 300 },
  { id = "rm_skiff_c", piece = "crowns.skiff_c", x = 120, y = 8, z = 168, f = 300 },
  { id = "rm_skiff_d", piece = "crowns.skiff_d", x = 120, y = 8, z = 168, f = 300 },
  { id = "rm_skiff_e", piece = "crowns.skiff_e", x = 120, y = 8, z = 168, f = 300 },
  { id = "rm_skiff_f", piece = "crowns.skiff_f", x = 120, y = 8, z = 168, f = 300 },
  { id = "rm_pad_crate", piece = "crowns.crate", x = 70, y = 0, z = 232, f = 20 },
  -- THE STONE IN THE SPRING (in the water; the montage's centre stone)
  { id = "rm_stone", piece = "beastlands.springstone", x = 0, y = -4, z = -140, f = 30 },
  -- the far shore's pines (north and the sides) - the intro's lake pines
  { id = "rm_p1", piece = "beastlands.pine_a", x = -262, y = 0, z = -282, f = 10 },
  { id = "rm_p2", piece = "beastlands.pine_b", x = -196, y = 0, z = -300, f = 80 },
  { id = "rm_p3", piece = "beastlands.pine_a", x = 228, y = 0, z = -292, f = 140 },
  { id = "rm_p4", piece = "beastlands.pine_b", x = 284, y = 0, z = -238, f = 200 },
  { id = "rm_p5", piece = "beastlands.pine_a", x = -292, y = 0, z = -160, f = 260 },
  { id = "rm_p6", piece = "beastlands.pine_b", x = 292, y = 0, z = -118, f = 320 },
  { id = "rm_p7", piece = "beastlands.pine_a", x = -276, y = 0, z = 44, f = 40 },
  { id = "rm_p8", piece = "beastlands.pine_b", x = 266, y = 0, z = 64, f = 100 },
  { id = "rm_p9", piece = "beastlands.pine_b", x = -122, y = 0, z = -302, f = 170 },
  { id = "rm_p10", piece = "beastlands.pine_a", x = 132, y = 0, z = -306, f = 230 },
  -- mossy ring stones along the shore, reeds and ferns
  { id = "rm_rk1", piece = "beastlands.rock_moss", x = -168, y = 0, z = -60, f = 30 },
  { id = "rm_rk2", piece = "beastlands.rock_moss", x = 166, y = 0, z = -72, f = 200 },
  { id = "rm_rk3", piece = "beastlands.rock_a", x = -108, y = 0, z = -244, f = 90 },
  { id = "rm_rk4", piece = "beastlands.rock_hero", x = 190, y = 0, z = -200, f = 140 },
  { id = "rm_rk5", piece = "beastlands.rock_a", x = -200, y = 0, z = -190, f = 300 },
  { id = "rm_rk6", piece = "beastlands.rock_moss", x = -70, y = 0, z = 118, f = 250 },
  { id = "rm_reed1", piece = "original.reeds", x = -120, y = 0, z = -52, f = 0, solid = false },
  { id = "rm_reed2", piece = "original.reeds", x = 112, y = 0, z = -48, f = 0, solid = false },
  { id = "rm_reed3", piece = "original.reeds", x = -152, y = 0, z = -150, f = 0, solid = false },
  { id = "rm_reed4", piece = "original.reeds", x = 150, y = 0, z = -170, f = 0, solid = false },
  { id = "rm_reed5", piece = "original.reeds", x = 40, y = 0, z = -40, f = 0, solid = false },
  { id = "rm_fern1", piece = "beastlands.fern", x = -230, y = 0, z = -100, f = 0 },
  { id = "rm_fern2", piece = "beastlands.fern", x = 230, y = 0, z = -40, f = 90 },
  { id = "rm_fern3", piece = "beastlands.fern", x = -190, y = 0, z = 130, f = 200 },
  { id = "rm_fern4", piece = "beastlands.fern", x = 200, y = 0, z = 140, f = 300 },
  { id = "rm_fern5", piece = "beastlands.fern", x = -40, y = 0, z = -280, f = 60 },
  -- THE CAPTURE SITE on the north shore: the ice they froze it in, the cargo sled, a floodlight, crates
  { id = "rm_ice1", piece = "crowns.icespire_a", x = -58, y = 0, z = -262, f = 30 },
  { id = "rm_ice2", piece = "crowns.icespire_b", x = 52, y = 0, z = -276, f = 200, scale = 0.8 },
  { id = "rm_sled", piece = "crowns.sled", x = 92, y = 0, z = -250, f = 70 },
  { id = "rm_flood", piece = "crowns.floodrig", x = -102, y = 0, z = -280, f = 40 },
  { id = "rm_crate1", piece = "crowns.crate", x = 70, y = 0, z = -300, f = 10 },
  { id = "rm_crate2", piece = "crowns.field_case", x = -140, y = 0, z = -270, f = 60 },
}
return {
  kind = "room",
  outdoors = true,
  id = "plus:rl_mirrorlake",
  base = "M1_houseA_1F",
  title = "THE MIRRORLAKE",
  entries = { { 0, 0, 220, 180 } },
  townMap = { near = "plus:ice_road", at = { 150, 18 }, entry = 1, fly = true, blurb = "mapmarks.rl_mirrorlake", visitedIf = { flag = "roamlands.mirror_arrived" } }, -- cpplaces2: FLY only (across the sea)
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -320, z0 = -320, x1 = 320, z1 = 300, wallH = 0.6,
    dress = { floor = GRASS, wall = ROCK, trim = ROCK, plate = MEADOW },
    blocks = { { -320, 262, 320, 300 } },   -- (behind the camera, not walked)
    clear = { 0.5, 0.6, 0.7 },
    light = { amb = { 0.56, 0.62, 0.7 }, inf = { { 0.3, 0.85, 0.42, 0.78, 0.82, 0.9 } }, fog = { 560, 2200, 0.56, 0.64, 0.74 } },
    terrain = {
      surfaces = { rock = ROCK, grass = GRASS, meadow = MEADOW },
      cliffs = { surface = "rock" },
      lumps = { { x = -160, z = 200, r = 22, h = 8 }, { x = 180, z = 190, r = 20, h = 7 }, { x = -290, z = -40, r = 24, h = 10 }, { x = 292, z = -10, r = 22, h = 9 } },
    },
    landEdge = { h = { 48, 70 }, tint = { 206, 214, 226 }, coverTint = { 150, 172, 140 }, seed = 45 }, -- cpmap2: cold mountain cliffs round the lake (polish/LandEdge2)
    polish = { faces = false, -- cpmap2: no box lip along the camera's side: the shore runs on
      patches = {
        { x = 0, z = -268, r = 70, s = "meadow", tint = { 210, 222, 236 } },       -- frost where they froze SUICUNE (north shore)
        { x = 0, z = -30, r = 150, s = "meadow", tint = { 126, 150, 110 } },       -- the wet south shore
        { x = -230, z = -150, r = 80, s = "meadow", tint = { 110, 136, 100 } },
        { x = 230, z = -150, r = 80, s = "meadow", tint = { 110, 136, 100 } },
      } },
  },
  backdrop = { land = true, kind = "mesas", --[[ cpmap2 ]] x0 = -320, z0 = -320, x1 = 320, z1 = 300, rim = 60, southTop = -2 }, -- run b: the summit backdrop showed a flat plane past the east edge
  ocean = {
    lake = { water = { "rm_lake" }, y = 1.0, minY = 0.4 },
  },
  look = {
    cam = { dist = 330, pitch = 0.62 },
    mist = { { -60, -120, 70, y = 2, c = { 0.8, 0.88, 0.96 }, a = 0.14 }, { 80, -160, 70, y = 2, c = { 0.8, 0.88, 0.96 }, a = 0.14 },
             { 0, -60, 60, y = 2, c = { 0.8, 0.88, 0.96 }, a = 0.12 } },
    ice = { { -40, -262, 40, -236, y = 0.3, r = 14 } },
    frost = { { 0, -262, 50, 0.8 }, { -60, -280, 34, 0.7 }, { 60, -284, 34, 0.7 }, { -30, -300, 30, 0.6 }, { 40, -248, 30, 0.6 } },
    sparkle = 3,
    glows = {
      { 0, 30, -140, 40, c = { 0.5, 0.85, 1.0 }, a = 0.16, pulse = 1.2 },        -- the stone in the spring's cold light
      { 0, 4, -256, 30, c = { 0.6, 0.9, 1.0 }, a = 0.2, pulse = 2.0 },           -- SUICUNE's frost mark
      { -102, 30, -280, 16, c = { 1.0, 0.95, 0.8 }, a = 0.3 },                   -- the floodlight
    },
    grade = { 0.94, 0.98, 1.06, 0.06, vignette = 0.35 },
  },
  obstacles = {
    { id = "rm_lake", kind = "water", x = 0, y = 0, z = -135, r = 160, poly = LAKE },
    { id = "rm_sign", kind = "sign", x = -44, y = 0, z = 170, f = 160, look = "roamlands.mirror_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "rm_pilot", char = 19, x = 64, y = 0, z = 196, f = 270, talk = "roamlands.talk_pilot", name = "roamlands.pilot_name" },
  },
  triggers = {
    { id = "rm_arrive", x = 0, y = 0, z = 196, w = 90, d = 30, h = 40, walkIn = true, script = "roamlands.arrive_mirror", uxHint = false,
      when = { flag = "roamlands.mirror_scene", is = false } },
    { id = "rm_site", x = 0, y = 0, z = -256, w = 34, d = 14, h = 40, walkIn = false, script = "roamlands.site_mirror",
      uxHint = { icon = "look", spent = { flag = "roamlands.mirror" } } },
  },
  props = props,
  finds = {
    { id = "rm_f1", x = -200, z = -214, item = 66, n = 1, hidden = true },   -- CARBOS behind the west shore's boulder
    { id = "rm_f2", x = 210, z = -60, item = 107, n = 1, hidden = true },    -- BIG PEARL in the east shore's reeds
  },
  doors = {},
}
