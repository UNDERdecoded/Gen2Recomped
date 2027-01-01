-- COLOSSEUM+ CPLUS-PLACES-2 room "plus:rl_stormplain": THE STORMPLAIN (-- cpplaces2; USER 2026-12-26: "make sure the places in the
-- cutscenes we made are accessible"). The opening cinematic's RAIKOU land (intro/CpiShots4 LAND.storm + CpiBeastLand: a rolling
-- grass plain under a storm, wind-bent broadleaves, boulders, a far ring of hills and mesas) and the montage card THE STORMPLAIN
-- (CpcShots / CpcWorld D.steppe: rolling grass, a ring of standing stones, a lone wind-bent tree) as a REAL WALKABLE PLACE:
--   SOUTH  the drop skiff's landing, its pilot (the way back to the AERIE II - always here, so Wes can't be stranded);
--   MID    the plain inside the ring of standing stones, the lone broadleaf, boulders and bushes;
--   NORTH  RAIKOU'S KNOLL (y 24, a ramp up): the hunters' CAPTURE SITE - the lattice mast they caged the storm in, a
--          floodlight, a generator, crates; the RECORD (A: the log + what RAIKOU left behind).
-- Rain and the plain's standing lightning (LegendLook rain / storm), a dark storm grade. WAY IN: post-credits, the AERIE II's
-- drop skiff (quest "roamlands": NAVIGATOR KIT on the research deck; quests/crowns.lua talk_kit's destination menu); once
-- visited, FLY lands here too (townMap, FLY only - no road crosses the sea). Lore: where the AERIE's hunters took RAIKOU on
-- their way to Orre (the intro's beasts act), before Cipher made it a Shadow.
-- 1 = off the skiff (south, facing north)
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local Y = 24 -- RAIKOU'S KNOLL
local function tree(id, kind, x, z, f) -- a broadleaf = three parts at one origin
  return { id = id, piece = "beastlands." .. kind, x = x, y = 0, z = z, f = f },
    { id = id .. "_b", piece = "beastlands." .. kind .. "_b", x = x, y = 0, z = z, f = f },
    { id = id .. "_c", piece = "beastlands." .. kind .. "_c", x = x, y = 0, z = z, f = f }
end
local props = {
  -- the drop skiff on the landing (east of the way in)
  { id = "rs_skiff", piece = "crowns.skiff", x = 120, y = 8, z = 168, f = 300 },
  { id = "rs_skiff_b", piece = "crowns.skiff_b", x = 120, y = 8, z = 168, f = 300 },
  { id = "rs_skiff_c", piece = "crowns.skiff_c", x = 120, y = 8, z = 168, f = 300 },
  { id = "rs_skiff_d", piece = "crowns.skiff_d", x = 120, y = 8, z = 168, f = 300 },
  { id = "rs_skiff_e", piece = "crowns.skiff_e", x = 120, y = 8, z = 168, f = 300 },
  { id = "rs_skiff_f", piece = "crowns.skiff_f", x = 120, y = 8, z = 168, f = 300 },
  { id = "rs_pad_crate", piece = "crowns.crate", x = 70, y = 0, z = 232, f = 20 },
  -- THE RING OF STANDING STONES round the plain (the montage's D.steppe ring; the south left open for the way in)
  { id = "rs_st1", piece = "beastlands.standing_a", x = -205, y = 0, z = -60, f = 80 },
  { id = "rs_st2", piece = "beastlands.standing_b", x = -158, y = 0, z = -172, f = 40 },
  { id = "rs_st3", piece = "beastlands.standing_a", x = 158, y = 0, z = -172, f = 320 },
  { id = "rs_st4", piece = "beastlands.standing_b", x = 205, y = 0, z = -60, f = 280 },
  { id = "rs_st5", piece = "beastlands.standing_a", x = 182, y = 0, z = 58, f = 240 },
  { id = "rs_st6", piece = "beastlands.standing_b", x = -182, y = 0, z = 58, f = 120 },
  -- the knoll's two stones flanking the capture site
  { id = "rs_st7", piece = "beastlands.standing_a", x = -72, y = Y, z = -262, f = 20 },
  { id = "rs_st8", piece = "beastlands.standing_b", x = 76, y = Y, z = -258, f = 340 },
  -- boulders and bushes (low: the camera sees over them)
  { id = "rs_rk1", piece = "beastlands.rock_hero", x = -236, y = 0, z = 34, f = 30 },
  { id = "rs_rk2", piece = "beastlands.rock_moss", x = 118, y = 0, z = 44, f = 200 },
  { id = "rs_rk3", piece = "beastlands.rock_a", x = -62, y = 0, z = 118, f = 90 },
  { id = "rs_rk4", piece = "beastlands.rock_hero", x = 282, y = 0, z = -40, f = 140 },
  { id = "rs_rk5", piece = "beastlands.rock_moss", x = -284, y = 0, z = -122, f = 300 },
  { id = "rs_rk6", piece = "beastlands.rock_a", x = 186, y = 0, z = -262, f = 10 },
  { id = "rs_rk7", piece = "beastlands.rock_moss", x = -186, y = 0, z = -280, f = 60 },
  { id = "rs_rk8", piece = "beastlands.rock_a", x = 74, y = Y, z = -172, f = 250 },
  { id = "rs_bu1", piece = "beastlands.bush", x = -150, y = 0, z = 150, f = 0 },
  { id = "rs_bu2", piece = "beastlands.bush", x = 150, y = 0, z = 118, f = 100 },
  { id = "rs_bu3", piece = "beastlands.bush", x = -64, y = 0, z = -92, f = 200 },
  { id = "rs_bu4", piece = "beastlands.bush", x = 250, y = 0, z = 230, f = 40 },
  { id = "rs_bu5", piece = "beastlands.bush", x = -262, y = 0, z = 236, f = 300 },
  -- THE CAPTURE SITE on the knoll: the lattice mast they caged the storm in, a floodlight, the generator, crates
  { id = "rs_mast", piece = "crowns.mast", x = -60, y = Y, z = -292, f = 20 },
  { id = "rs_mast_b", piece = "crowns.mast_b", x = -60, y = Y, z = -292, f = 20 },
  { id = "rs_mast_c", piece = "crowns.mast_c", x = -60, y = Y, z = -292, f = 20 },
  { id = "rs_flood", piece = "crowns.floodrig", x = 64, y = Y, z = -204, f = 300 },
  { id = "rs_gen", piece = "crowns.generator", x = 52, y = Y, z = -296, f = 300 },
  { id = "rs_crate1", piece = "crowns.crate", x = 90, y = Y, z = -290, f = 40 },
  { id = "rs_crate2", piece = "crowns.field_case", x = -96, y = Y, z = -214, f = 70 },
}
-- the broadleaves: the montage's lone tree west of the plain, more along the edges (the intro's wind-bent trees)
for _, t in ipairs({ { "rs_tr1", "oak_a", -120, -24, 60 }, { "rs_tr2", "oak_b", 238, -206, 200 }, { "rs_tr3", "oak_a", -252, -232, 300 },
  { "rs_tr4", "oak_b", 270, 148, 120 }, { "rs_tr5", "oak_a", -276, 150, 20 } }) do
  local a, b, c = tree(t[1], t[2], t[3], t[4], t[5])
  props[#props + 1] = a; props[#props + 1] = b; props[#props + 1] = c
end
return {
  kind = "room",
  outdoors = true,
  id = "plus:rl_stormplain",
  base = "M1_houseA_1F",
  title = "THE STORMPLAIN",
  entries = { { 0, 0, 220, 180 } },
  townMap = { near = "plus:ice_road", at = { 44, 150 }, entry = 1, fly = true, blurb = "mapmarks.rl_stormplain", visitedIf = { flag = "roamlands.storm_arrived" } }, -- cpplaces2: FLY only (across the sea; the skiff's pilot is the other way out)
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -320, z0 = -320, x1 = 320, z1 = 300, wallH = 0.6,
    dress = { floor = GRASS, wall = ROCK, trim = ROCK, plate = GRASS },
    levels = { { -120, -320, 120, -150, Y } },
    ramps = { { -24, -150, 24, -76, Y, 0 } },
    blocks = { { -320, 262, 320, 300 } },   -- (behind the camera, not walked)
    clear = { 0.22, 0.25, 0.31 },
    light = { amb = { 0.4, 0.43, 0.5 }, inf = { { 0.2, 0.85, 0.45, 0.62, 0.64, 0.72 } }, fog = { 520, 2000, 0.26, 0.29, 0.36 } },
    terrain = {
      surfaces = { rock = ROCK, grass = GRASS, dust = DUST },
      cliffs = { surface = "rock" },
      lumps = { { x = -150, z = 200, r = 22, h = 8 }, { x = 170, z = 10, r = 26, h = 7 }, { x = -260, z = -10, r = 24, h = 9 }, { x = 260, z = -120, r = 22, h = 8 },
        { x = -40, z = 40, r = 30, h = 4 }, { x = 220, z = 220, r = 20, h = 6 } },
    },
    landEdge = { h = { 40, 58 }, tint = { 196, 204, 204 }, coverTint = { 118, 142, 96 }, seed = 33 }, -- cpmap2: grey storm cliffs, grass on their ledges (polish/LandEdge2)
    polish = { faces = false, -- cpmap2: no box lip along the camera's side: the grass runs on
      trails = { { pts = { { 0, 290 }, { 8, 200 }, { -16, 120 }, { 10, 40 }, { 0, -72 } }, w = 30, s = "dust", lift = 0.6, tint = { 150, 146, 138 } } }, -- cpmap2: the trodden way to the knoll
      patches = {
        { x = 6, z = 212, r = 62, s = "dust", tint = { 140, 138, 130 } },          -- cpmap2: the landing, scoured by the skiff
        { x = -60, y = Y, z = -288, r = 30, s = "dust", tint = { 96, 96, 104 } },  -- cpmap2: burnt round the mast
        { x = 0, y = Y, z = -236, r = 70, s = "dust", tint = { 70, 72, 80 } },     -- RAIKOU's scorched mark on the knoll
        { x = -40, z = 20, r = 120, s = "grass", tint = { 132, 150, 92 } },        -- wind-flattened grass (lighter streak)
        { x = 200, z = -150, r = 90, s = "grass", tint = { 96, 116, 70 } },        -- wet hollows (darker)
        { x = -220, z = 120, r = 90, s = "grass", tint = { 100, 120, 72 } },
      } },
  },
  backdrop = { land = true, kind = "mesas", --[[ cpmap2 ]] x0 = -320, z0 = -320, x1 = 320, z1 = 300, rim = 60, southTop = -2, levels = { { -120, -320, 120, -150, Y } } },
  look = {
    cam = { dist = 330, pitch = 0.62 },
    rain = { rate = 110, x0 = -320, z0 = -320, x1 = 320, z1 = 240, top = 170, slant = 26 },
    storm = { every = 8, at = { -60, Y + 66, -292 }, r = 56 },
    mist = { { -200, -100, 70, y = 2, c = { 0.55, 0.6, 0.66 }, a = 0.12 }, { 180, 60, 70, y = 2, c = { 0.55, 0.6, 0.66 }, a = 0.12 } },
    glows = {
      { -60, Y + 64, -292, 14, c = { 1.0, 0.95, 0.55 }, a = 0.45, pulse = 6 },   -- the mast's rod (the storm keeps striking it)
      { 0, Y + 4, -236, 34, c = { 0.95, 0.9, 0.45 }, a = 0.14, pulse = 2.2 },    -- RAIKOU's mark, still charged
      { 64, Y + 30, -204, 16, c = { 1.0, 0.95, 0.8 }, a = 0.3 },                 -- the floodlight
    },
    grade = { 0.86, 0.9, 1.0, 0.12, vignette = 0.45 },
  },
  obstacles = {
    { id = "rs_sign", kind = "sign", x = -44, y = 0, z = 170, f = 160, look = "roamlands.storm_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "rs_pilot", char = 19, x = 64, y = 0, z = 196, f = 270, talk = "roamlands.talk_pilot", name = "roamlands.pilot_name" },
  },
  triggers = {
    { id = "rs_arrive", x = 0, y = 0, z = 196, w = 90, d = 30, h = 40, walkIn = true, script = "roamlands.arrive_storm", uxHint = false,
      when = { flag = "roamlands.storm_scene", is = false } },
    { id = "rs_site", x = 0, y = Y, z = -214, w = 34, d = 14, h = 40, walkIn = false, script = "roamlands.site_storm",
      uxHint = { icon = "look", spent = { flag = "roamlands.storm" } } },
  },
  props = props,
  finds = {
    { id = "rs_f1", x = 205, z = -82, item = 69, n = 1, hidden = true },     -- PP UP at the foot of a standing stone
    { id = "rs_f2", x = -120, z = 4, item = 26, n = 2 },                     -- FRESH WATER x2 under the lone tree (the hunters' cache)
  },
  doors = {},
}
