-- COLOSSEUM+ room "plus:da_wind1" (DA1, user 2026-12-30: "add some more special areas in the deserts storm area, buildings, ruins, quests
-- that need to be done, etc special caves and rare pokemon in there"): THE HOWLING TEMPLE in the SABLE DEEP - wake the four winds, then let them carry you across.
-- Original layout; surfaces by reference, the great pieces from the original theme desert2.
local M1 = function(px, tile, h) return { room = "M1_out", mat = 1, px = px, tile = tile, h = h } end
local TRIM = M1({ 192, 404, 256, 150 }, 44)
local WIND = { flag = "da1.winds" }
return {
  kind = "room",
  id = "plus:da_wind1",
  base = "M1_houseA_1F",
  title = "THE HOWLING TEMPLE",
  entries = { { 0, 0, 152, 180 }, { 112, 40, -44, 0 } },
  ground = {
    seatProps = false,
    drawn = "own", -- the hall model below is the floor and the walls; the blocks keep Wes inside its curve
    kind = "hall", x0 = -190, z0 = -190, x1 = 190, z1 = 190,
    wallH = 14,
    south = { h = 9, gaps = { { -17, 17 } }, porch = 30 },
    exitMark = true,
    blocks = { { -192, -192, 192, -168 }, { -192, -168, -16, -160 }, { 16, -168, 192, -160 }, { -192, -160, -52, -152 }, { 52, -160, 192, -152 }, { -192, -152, -72, -144 }, { 72, -152, 192, -144 }, { -192, -144, -88, -136 }, { 88, -144, 192, -136 }, { -192, -136, -100, -128 }, { 100, -136, 192, -128 }, { -192, -128, -108, -120 }, { 108, -128, 192, -120 }, { -192, -120, -116, -112 }, { 116, -120, 192, -112 }, { -192, -112, -124, -104 }, { 124, -112, 192, -104 }, { -192, -104, -132, -96 }, { 132, -104, 192, -96 }, { -192, -96, -136, -88 }, { 136, -96, 192, -88 }, { -192, -88, -144, -80 }, { 144, -88, 192, -80 }, { -192, -80, -148, -72 }, { 148, -80, 192, -72 }, { -192, -72, -152, -64 }, { 152, -72, 192, -64 }, { -192, -64, -156, -48 }, { 156, -64, 192, -48 }, { -192, -48, -160, -40 }, { 160, -48, 192, -40 }, { -192, -40, -164, -16 }, { 164, -40, 192, -16 }, { -192, -16, -168, 16 }, { 168, -16, 192, 16 }, { -192, 16, -164, 40 }, { 164, 16, 192, 40 }, { -192, 40, -160, 48 }, { 160, 40, 192, 48 }, { -192, 48, -156, 64 }, { 156, 48, 192, 64 }, { -192, 64, -152, 72 }, { 152, 64, 192, 72 }, { -192, 72, -148, 80 }, { 148, 72, 192, 80 }, { -192, 80, -144, 88 }, { 144, 80, 192, 88 }, { -192, 88, -136, 96 }, { 136, 88, 192, 96 }, { -192, 96, -132, 104 }, { 132, 96, 192, 104 }, { -192, 104, -124, 112 }, { 124, 104, 192, 112 }, { -192, 112, -116, 120 }, { 116, 112, 192, 120 }, { -192, 120, -108, 128 }, { 108, 120, 192, 128 }, { -192, 128, -100, 136 }, { 100, 128, 192, 136 }, { -192, 136, -88, 144 }, { 88, 136, 192, 144 }, { -192, 144, -72, 152 }, { 72, 144, 192, 152 }, { -192, 152, -52, 160 }, { 52, 152, 192, 160 }, { -192, 160, -16, 192 }, { 20, 160, 192, 192 } },
    walls = { { -58, -41, 58, -29, 22 } }, -- the balustrade
    levels = { { -184, -184, -58, -30, 40 }, { 58, -184, 184, -30, 40 } },   -- the WEST and EAST galleries
    clear = { 0.05, 0.045, 0.04 },
    light = { amb = { 0.60, 0.56, 0.50 }, inf = { { 0.3, 0.9, 0.4, 0.62, 0.54, 0.42 } }, pts = { { 0, 70, -120, 0.6, 0.84, 1.0 }, { 0, 60, 60, 1.0, 0.86, 0.62 }, { -110, 80, -90, 1.0, 0.80, 0.5 }, { 110, 80, -90, 1.0, 0.80, 0.5 } } },
  },
  look = {
    cam = { dist = 235, pitch = 0.84 },
    dust = { rate = 16, x0 = -150, z0 = -180, x1 = 150, z1 = 160, h = 80, c = { 0.95, 0.9, 0.78 }, a = 0.34, wind = 14 },
    pools = { { 0, 50, 50, c = { 0.8, 0.9, 1.0 }, a = 0.22 }, { -110, -90, 40, c = { 1.0, 0.76, 0.46 }, a = 0.24 }, { 110, -90, 40, c = { 1.0, 0.76, 0.46 }, a = 0.24 } },
  },
  doors = {
    { id = "win_out", x = 0, y = 0, z = 206, r = 12, to = { room = "plus:road_r1", entry = 1 } },
    { id = "win_up", x = 112, y = 40, z = -62, r = 8, to = { room = "plus:da_wind2", entry = 1 } },
  },
  npcs = {
    { id = "da_raider4", char = 41, x = -50, y = 0, z = 88, f = 90, trainer = "da1.raider4", sight = 56, name = "da1.raider4_name" },
    { id = "da_ivy", char = 20, x = -138, y = 40, z = -62, f = 90, talk = "da1.talk_ivy", name = "da1.ivy_name", when = { flag = "da1.ivy", is = false } },
  },
  zones = { { id = "da_win_wild", x = 0, y = 0, z = 70, w = 300, d = 190, h = 40, table = "da1.temple", rate = 0.03 }, { id = "da_win_wild2", x = 0, y = 40, z = -100, w = 330, d = 130, h = 40, table = "da1.temple", rate = 0.03 } },
  obstacles = {
    { id = "win_s1", kind = "statue", trial = "win", order = 3, of = 4, x = -148, y = 0, z = 0, f = 90, flag = "da1.winds", look = "da1.vane1", doneLine = "da1.winds_done" },
    { id = "win_s2", kind = "statue", trial = "win", order = 1, of = 4, x = -112, y = 0, z = 106, f = 90, flag = "da1.winds", look = "da1.vane2", doneLine = "da1.winds_done" },
    { id = "win_s3", kind = "statue", trial = "win", order = 4, of = 4, x = 112, y = 0, z = 106, f = 270, flag = "da1.winds", look = "da1.vane3", doneLine = "da1.winds_done" },
    { id = "win_s4", kind = "statue", trial = "win", order = 2, of = 4, x = 148, y = 0, z = 0, f = 270, flag = "da1.winds", look = "da1.vane4", doneLine = "da1.winds_done" },
    -- the winds awake: an updraft to the west gallery, a gust across to the east one, a soft wind back down
    { id = "win_up1", kind = "rider", ride = "updraft", auto = true, r = 13, x = -88, y = 0, z = -4, power = WIND,
      path = { { -88, 0, -4 }, { -88, 62, -30 }, { -100, 40, -60 } }, exits = { { -88, 24, 0 }, { -100, -64, 40 } }, speed = 70, back = false, look = "da1.updraft_look", dead = "da1.updraft_dead" },
    { id = "win_drift", kind = "type", thing = "sand_drift", x = -106, y = 40, z = -108, f = 0, w = 96, d = 18, h = 20, flag = "da1.drift", look = "da1.drift_look" },
    { id = "win_gust", kind = "rider", ride = "gust", auto = true, r = 11, x = -74, y = 40, z = -144, power = WIND,
      path = { { -74, 40, -144 }, { 0, 56, -146 }, { 72, 40, -144 } }, exits = { { -86, -140, 40 }, { 70, -138, 40 } }, speed = 80, back = false, look = "da1.gust_look" },
    { id = "win_down", kind = "rider", ride = "gust", auto = true, r = 10, x = 72, y = 40, z = -42, power = WIND,
      path = { { 72, 40, -42 }, { 72, 46, -22 }, { 72, 0, 2 } }, exits = { { 72, -56, 40 }, { 72, 12, 0 } }, speed = 70, back = false, look = "da1.down_look" },
  },
  triggers = {
    { id = "win_tablet", x = 0, y = 0, z = -14, w = 46, d = 20, h = 30, script = "da1.wind_tablet", uxHint = "clue" },
  },
  props = {
    { id = "win_hall", piece = "desert2.wind_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "win_stair", piece = "fossil1.stone_stair", x = 112, y = 40, z = -100, f = 0, scale = 0.92 },
    { id = "win_tab", piece = "original2.stone_bench", x = 0, y = 0, z = -26, f = 0, scale = 1 },
    { id = "win_c1", piece = "original3.ruin_column", x = -46, y = 0, z = -90, f = 0, scale = 1.8 },
    { id = "win_c2", piece = "original3.ruin_column", x = 46, y = 0, z = -90, f = 0, scale = 1.5 },
    { id = "win_c3", piece = "original3.ruin_column", x = 0, y = 0, z = -160, f = 0, scale = 1.7 },
    { id = "win_bones", piece = "original3.bones", x = 0, y = 0, z = -110, f = 20, scale = 1.2 },
    { id = "win_r1", piece = "desert.rock_shards", x = -24, y = 0, z = -130, f = 0, scale = 1, solid = false },
    { id = "win_p0", piece = "original3.ruin_column", x = -84, y = 0, z = 64, f = 0, scale = 1.8 },
    { id = "win_p1", piece = "original3.ruin_column", x = 84, y = 0, z = 64, f = 0, scale = 1.8 },
    { id = "win_p2", piece = "original3.ruin_column", x = -70, y = 0, z = 128, f = 0, scale = 1.5 },
    { id = "win_p3", piece = "original3.ruin_column", x = 70, y = 0, z = 128, f = 0, scale = 1.8 },
    { id = "win_ban1", piece = "original3.lantern_post", x = -34, y = 0, z = 154, f = 0, scale = 1 },
    { id = "win_ban2", piece = "original3.lantern_post", x = 34, y = 0, z = 154, f = 0, scale = 1 },
    { id = "win_v1", piece = "interiors.vase_green", x = -46, y = 0, z = -22, f = 0, scale = 1 },
    { id = "win_v2", piece = "interiors.vase_red", x = 46, y = 0, z = -22, f = 0, scale = 1 },
    { id = "win_cr", piece = "interiors.crate_pair_dark", x = 96, y = 0, z = 132, f = 0, scale = 1 },
    { id = "win_cr2", piece = "original2.produce_crates", x = -152, y = 0, z = 44, f = 90, scale = 1 },
    { id = "win_g1", piece = "original3.dry_grass", x = 40, y = 0, z = 90, f = 0, scale = 0.8, solid = false },
    { id = "win_g2", piece = "original3.dry_grass", x = -60, y = 0, z = 20, f = 0, scale = 0.8, solid = false },
    { id = "win_l1", piece = "lights.barrel_lantern", x = -30, y = 0, z = -20, f = 0, scale = 1 },
    { id = "win_l2", piece = "lights.barrel_lantern", x = 30, y = 0, z = -20, f = 0, scale = 1 },
    { id = "win_l3", piece = "lights.barrel_lantern", x = -152, y = 40, z = -46, f = 0, scale = 1 },
    { id = "win_l4", piece = "lights.barrel_lantern", x = 152, y = 40, z = -46, f = 0, scale = 1 },
    { id = "win_pack", piece = "camp1.cargo", x = -140, y = 40, z = -84, f = 90, scale = 0.5 },
  },
  finds = {
    { id = "da_win_a", x = 150, z = 50, item = 21, n = 2 },
    { id = "da_win_b", y = 40, x = -104, z = -136, item = 109, n = 1 },
  },
}
