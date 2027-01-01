-- COLOSSEUM+ room "plus:da_wind2" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): THE EYE OF THE WIND, the open crown of the HOWLING TEMPLE - the raiders' chief, and the POKeMON that sings the storm.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local M1 = function(px, tile, h) return { room = "M1_out", mat = 1, px = px, tile = tile, h = h } end
local TRIM = M1({ 192, 404, 256, 150 }, 44)
return {
  kind = "room",
  id = "plus:da_wind2",
  base = "M1_houseA_1F",
  title = "THE EYE OF THE WIND",
  entries = { { -96, 0, 40, 0 } },
  legendShow = { species = 334, x = 0, y = 4, z = -96, f = 0, h = 40, bob = 3, when = { all = { { flag = "da1.flygon", is = false }, { flag = "da1.fly_rest", is = false } } } }, -- the singer of the storm (disc model by reference)
  ground = {
    seatProps = false,
    drawn = "own", -- the hall model below is the floor and the walls; the blocks keep Wes inside its curve
    kind = "hall", x0 = -160, z0 = -160, x1 = 160, z1 = 160,
    wallH = 14,
    south = { h = 9, gaps = {  }, porch = 0 },
    
    blocks = { { -160, -160, 160, -136 }, { -160, -136, -32, -128 }, { 32, -136, 160, -128 }, { -160, -128, -56, -120 }, { 56, -128, 160, -120 }, { -160, -120, -72, -112 }, { 72, -120, 160, -112 }, { -160, -112, -84, -104 }, { 84, -112, 160, -104 }, { -160, -104, -92, -96 }, { 92, -104, 160, -96 }, { -160, -96, -100, -88 }, { 100, -96, 160, -88 }, { -160, -88, -108, -80 }, { 108, -88, 160, -80 }, { -160, -80, -112, -72 }, { 112, -80, 160, -72 }, { -160, -72, -120, -64 }, { 120, -72, 160, -64 }, { -160, -64, -124, -56 }, { 124, -64, 160, -56 }, { -160, -56, -128, -40 }, { 128, -56, 160, -40 }, { -160, -40, -132, -32 }, { 132, -40, 160, -32 }, { -160, -32, -136, 32 }, { 136, -32, 160, 32 }, { -160, 32, -132, 40 }, { 132, 32, 160, 40 }, { -160, 40, -128, 56 }, { 128, 40, 160, 56 }, { -160, 56, -124, 64 }, { 124, 56, 160, 64 }, { -160, 64, -120, 72 }, { 120, 64, 160, 72 }, { -160, 72, -112, 80 }, { 112, 72, 160, 80 }, { -160, 80, -108, 88 }, { 108, 80, 160, 88 }, { -160, 88, -100, 96 }, { 100, 88, 160, 96 }, { -160, 96, -92, 104 }, { 92, 96, 160, 104 }, { -160, 104, -84, 112 }, { 84, 104, 160, 112 }, { -160, 112, -72, 120 }, { 72, 112, 160, 120 }, { -160, 120, -56, 128 }, { 56, 120, 160, 128 }, { -160, 128, -32, 136 }, { 32, 128, 160, 136 }, { -160, 136, 160, 160 } },
    clear = { 0.70, 0.55, 0.38 },
    light = { amb = { 0.68, 0.61, 0.52 }, inf = { { 0.3, 0.9, 0.4, 0.62, 0.54, 0.42 } }, pts = { { 0, 60, -90, 0.7, 1.0, 0.75 } } },
  },
  look = {
    cam = { dist = 230, pitch = 0.80 },
    dust = { rate = 40, x0 = -160, z0 = -160, x1 = 160, z1 = 140, h = 90, c = { 1.0, 0.88, 0.66 }, a = 0.4, wind = 40 },
    pools = { { 0, -90, 60, c = { 0.7, 1.0, 0.75 }, a = 0.18 } },
  },
  doors = {
    { id = "eye_down", x = -98, y = 0, z = 6, r = 10, to = { room = "plus:da_wind1", entry = 2 } },
  },
  npcs = {
    { id = "da_varga", char = 19, x = 0, y = 0, z = -6, f = 0, talk = "da1.talk_varga", name = "da1.varga_name", when = { flag = "da1.beat_varga", is = false } },
  },
  triggers = {
    { id = "eye_song", x = 0, y = 0, z = -62, w = 74, d = 26, h = 40, script = "da1.flygon", when = { all = { { flag = "da1.beat_varga" }, { flag = "da1.flygon", is = false } } }, uxHint = "clue" },
    { id = "eye_leave", x = -96, y = 0, z = 24, w = 40, d = 12, h = 40, script = "da1.eye_leave", walkIn = true, when = { flag = "da1.fly_rest" } },
  },
  props = {
    { id = "eye_crown", piece = "desert2.wind_crown", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "eye_well", piece = "fossil1.stone_well", x = -98, y = 0, z = -32, f = 0, scale = 1 },
    { id = "eye_nest", piece = "salvage.nest", x = 0, y = 0, z = -112, f = 0, scale = 1.2 },
    { id = "eye_c1", piece = "original3.ruin_column", x = -56, y = 0, z = -118, f = 0, scale = 1.8 },
    { id = "eye_c2", piece = "original3.ruin_column", x = 58, y = 0, z = -118, f = 0, scale = 1.6 },
    { id = "eye_c3", piece = "original3.ruin_column", x = -92, y = 0, z = 80, f = 0, scale = 1.0 },
    { id = "eye_c4", piece = "original3.ruin_column", x = 92, y = 0, z = 92, f = 0, scale = 1.4 },
    { id = "eye_ban", piece = "original3.lantern_post", x = 52, y = 0, z = 14, f = 0, scale = 1 },
    { id = "eye_cage", piece = "camp1.cage_iron", x = 110, y = 0, z = -24, f = 270, scale = 0.7 },
    { id = "eye_rope", piece = "original2.rope_coil", x = 70, y = 0, z = 40, f = 0, scale = 1, solid = false },
    { id = "eye_p0", piece = "original3.ruin_column", x = -46, y = 0, z = 104, f = 0, scale = 1.3 },
    { id = "eye_p1", piece = "original3.ruin_column", x = 34, y = 0, z = 116, f = 0, scale = 1.6 },
    { id = "eye_p2", piece = "original3.ruin_column", x = 126, y = 0, z = 16, f = 0, scale = 1.7 },
    { id = "eye_p3", piece = "original3.ruin_column", x = -90, y = 0, z = -84, f = 0, scale = 1.4 },
    { id = "eye_loot", piece = "camp1.cargo", x = 112, y = 0, z = 50, f = 270, scale = 0.7 },
    { id = "eye_tent", piece = "original.camp_tent", x = 72, y = 0, z = 96, f = 200, scale = 0.8 },
    { id = "eye_fire", piece = "original.campfire", x = 46, y = 0, z = 66, f = 0, scale = 1 },
    { id = "eye_b", piece = "desert.rock_cluster", x = 100, y = 0, z = -78, f = 0, scale = 0.8 },
    { id = "eye_g", piece = "original3.dry_grass", x = -60, y = 0, z = -70, f = 0, scale = 1, solid = false },
    { id = "eye_g2", piece = "original3.dry_grass", x = 56, y = 0, z = -76, f = 0, scale = 1, solid = false },
  },
  finds = {
    { id = "da_eye_a", x = 120, z = 30, item = 25, n = 1 },
    { id = "da_eye_b", x = -70, z = -96, item = 203, n = 1, hidden = true },
  },
}
