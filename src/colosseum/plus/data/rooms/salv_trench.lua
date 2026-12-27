-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2) room "plus:salv_trench": THE LONG FURROW - THE TRENCH (chapter SV "SKYFALL", quests/salv.lua;
-- docs/colosseum/COLOSSEUM_PLUS.md "SV Skyfall"). The gouge the AERIE cut when it fell: slumped sand-rock walls, fused glass,
-- plating strewn along it. The shaped plan is salv/SalvShapes (THE FORK; EAST the WINCH BAY; MIDDLE the STORM CHANNEL; WEST the
-- looter's cut with its loop; north THE CLINKER SQUEEZE). Disc textures and library pieces BY REFERENCE; the layout, the
-- puzzles and the salvage models (catalog salvage.*) are original.
--   T1 THE WINCH: the PLATING STACK lies pinned under a fallen hull rib. Two STRENGTH boulders go into the two counterweight
--      cages (switch plates; + flags salv.cw_w / salv.cw_e), then the winch lifts the rib. One cage = the rib rocks back (no
--      harm). The rigger's RESET LEVER reloads the bay (boulders home; a filled cage stays filled) - nothing can strand.
--   T2 THE STORM CHANNEL: gusts roar down the channel on a cycle (hm/HmGym11 `fan` with period / burst, a sand-coloured wind,
--      the housing hidden); the half-buried hull plates' lee is calm. Caught in the open = blown back down toward the fork.
--   ROCK SMASH: the clinker squeeze north (required), the west cut's glass plug (optional find). STRENGTH: T1 (required).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 50 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local function gp(x, z, r) return { x = x, z = z, r = r, s = "glass", tint = { 196, 212, 220 } } end
-- the gust shelters down the channel (each one's lee - the calm strip south of it - is in the fan's `lee` list)
local SHELTERS = { { -22, 52 }, { 24, -8 }, { -20, -68 }, { 22, -128 } }
local props, lee = {}, {}
for i, s in ipairs(SHELTERS) do
  props[#props + 1] = { id = "tr_shelter" .. i, piece = "salvage.shelter", x = s[1], y = 0, z = s[2], f = 0, scale = 0.72, solid = true }
  lee[#lee + 1] = { s[1], s[2] + 16, 26, 22 }   -- (x, z, w, d: the calm box just downwind of the plate)
end
local P = {
  -- the WINCH BAY: the rib over the stack, the winch, the two cages, the reset lever, the crew's sled line
  { "tr_rib", "salvage.rib", 210, -138, 0, 1.0, false }, { "tr_plating", "salvage.stack", 232, -150, 10, 0.9, true },
  { "tr_winch", "salvage.winch", 168, -156, 90, 1.0, true }, { "tr_cage_w", "salvage.cage", 148, -100, 0, 1.0, false },
  { "tr_cage_e", "salvage.cage", 272, -100, 0, 1.0, false }, { "tr_lever", "lights.lamp_stand", 196, -6, 0, 0.6, false },
  { "tr_bay_lamp", "original3.lantern_post", 120, -60, 90, 1.0, false }, { "tr_bay_crates", "glasslab.crates", 286, -20, 250, 0.8, true },
  -- the storm channel's mouth / the gust source (an anchor for the camera) and the clinker squeeze
  { "tr_gust_mouth", "aerie.debris_det", 0, -216, 20, 0.45, false }, { "tr_clinker_glass", "glasslab.fulgurite", -26, -270, 40, 0.8, false },
  -- landmarks / litter along the gouge (purposeful: a plate stack at the fork, a torn rib section, glass, a lantern per branch)
  { "tr_fork_plates", "aerie.debris", 70, 170, 200, 0.7, true }, { "tr_fork_lamp", "original3.lantern_post", -60, 150, 90, 1.0, false },
  { "tr_west_lamp", "original3.lantern_post", -150, 128, 90, 1.0, false }, { "tr_west_det", "aerie.debris_det", -250, 40, 60, 0.6, false },
  { "tr_glass1", "glasslab.shards", -40, 60, 30, 0.8, false }, { "tr_glass2", "glasslab.fulgurite", 50, -60, 120, 0.7, false },
  { "tr_glass3", "glasslab.shards", 40, 230, 300, 0.9, false }, { "tr_scatter1", "aerie.scatter", -30, 250, 80, 1.0, false },
  { "tr_scatter2", "aerie.scatter", 150, 70, 200, 0.9, false }, { "tr_rock1", "desert.rock_cluster", 100, 220, 40, 1.0, true },
  { "tr_rock2", "desert.boulder_e", -110, 30, 70, 0.9, true }, { "tr_rock3", "desert.rock_pair_low", 260, 20, 10, 0.9, true },
  { "tr_rib2", "salvage.rib", -60, 280, 160, 0.7, false }, { "tr_north_lamp", "original3.lantern_post", 40, -235, 270, 1.0, false },
  -- cpsalv3 (USER: "Skyfall needs a lot more polish"): strata ledges at the walls, fulgurite glass clusters by the glass scars, wind
  -- drifts down the channel and the cuts (all at the edges / walkable - nothing in a lane)
  { "tr_strata1", "salvage.strata", 134, -172, 40, 0.9, false }, { "tr_strata2", "salvage.strata", -96, 214, 330, 0.8, false },
  { "tr_strata3", "salvage.strata", -66, -256, 200, 0.7, false }, { "tr_xtal1", "salvage.crystal", 44, 244, 20, 0.8, false },
  { "tr_xtal2", "salvage.crystal", -244, -24, 300, 0.7, false }, { "tr_drift1", "salvage.drift", 2, 6, 90, 0.6, false },
  { "tr_drift2", "salvage.drift", -176, 92, 30, 0.5, false }, { "tr_drift3", "salvage.drift", 164, 60, 140, 0.5, false },
  { "tr_scrap1", "salvage.scrap", 250, -116, 20, 0.7, false },
}
for _, p in ipairs(P) do props[#props + 1] = { id = p[1], piece = p[2], x = p[3], y = 0, z = p[4], f = p[5], scale = p[6], solid = p[7] } end
-- the winch's result shows (cpsalv2 r2): the rib hangs lifted on its chains and the plating stack is gone once Wes has it
do
  local HAS = { any = { { flag = "salv.p_plating" }, { flag = "salv.fit_plating" } } }
  for _, pr in ipairs(props) do
    if pr.id == "tr_rib" or pr.id == "tr_plating" then pr.when = { all = { { flag = "salv.p_plating", is = false }, { flag = "salv.fit_plating", is = false } } } end
  end
  props[#props + 1] = { id = "tr_rib_up", piece = "salvage.rib", x = 210, y = 26, z = -146, f = 8, scale = 1.0, solid = false, noSeat = true, when = HAS }
end
local GUST_DONE = { flag = "salv.p_fins" } -- (once the fins are down the crew's windbreak fence calms the channel for good)
return {
  kind = "room",
  outdoors = true,
  id = "plus:salv_trench",
  base = "S1_out",
  title = "THE LONG FURROW - THE TRENCH",
  densityClass = "cave",
  -- 1 = in from SKYFALL CAMP (south), 2 = back down from the Narrows (north), 3 = the winch bay (the reset lever's reload)
  entries = { { 0, 0, 300, 180 }, { 0, 0, -332, 0 }, { 210, 0, -30, 180 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -300, z0 = -360, x1 = 300, z1 = 330,
    wallH = 96,
    south = { h = 9, gaps = { { -24, 24 } }, porch = 28 },
    exitMark = true,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    clear = { 0.82, 0.66, 0.5 },                                    -- a hot, hazy sky over the gouge
    light = { amb = { 0.7, 0.6, 0.52 }, inf = { { 0.45, 0.8, 0.4, 1.0, 0.86, 0.68 } },
      pts = { { 210, 40, -90, 1.0, 0.82, 0.55 }, { 0, 30, -220, 1.0, 0.76, 0.5 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, glass = GLASS }, cliffs = { surface = "rock" } },
    polish = {
      doorways = { { x = 0, z = -360, f = 0, kind = "rock", w = 40, h = 44, depth = 10 } },
      rock = ROCK,
      faces = { inset = 5, peaks = 22, tint = { 214, 178, 140 } },
      scree = { n = 1.8, r = 7, h = 5 },
      surfaces = { glass = GLASS, dirt = DIRT },
      patches = { gp(-40, 60, 34), gp(40, -60, 30), gp(-220, -60, 30), gp(-20, -270, 30), gp(30, 230, 26),
        { x = 210, z = -80, r = 70, s = "dirt", tint = { 170, 140, 110 } },          -- the crew's trodden bay
        { x = 0, z = -60, r = 40, s = "dirt", tint = { 190, 160, 124 } } },          -- the channel's scoured floor
    },
  },
  fx = { haze = { 0.9, 0.76, 0.6, 0.1 } },
  look = {
    cam = { dist = 320, pitch = 0.8 },
    pools = { { 210, -90, 60, c = { 1.0, 0.86, 0.6 }, a = 0.18 }, { 0, -220, 40, c = { 1.0, 0.8, 0.55 }, a = 0.18 }, { -150, 128, 26, c = { 1.0, 0.8, 0.5 }, a = 0.2 } },
    dust = { rate = 16, x0 = -300, z0 = -360, x1 = 300, z1 = 330, h = 70, c = { 0.96, 0.82, 0.62 }, a = 0.36, wind = 5 },
    mist = { { 0, 0, -60, y = 2, c = { 0.92, 0.78, 0.6 }, a = 0.18 }, { 0, 0, 40, y = 2, c = { 0.92, 0.78, 0.6 }, a = 0.14 } },   -- blown sand along the channel
    glows = { { -26, 12, -270, 14, c = { 0.7, 0.9, 1.0 }, a = 0.22, pulse = 3 } },   -- the clinker glass catching the light
    grade = { 1.04, 0.95, 0.84, 0.05, vignette = 0.42 },
  },
  zones = { { id = "salv_tr_wild", x = -170, y = 0, z = 80, w = 80, d = 70, h = 40, table = "dex_salv.trench_sand", rate = 0.06 },
    { id = "salv_tr_wild2", x = 60, y = 0, z = 210, w = 70, d = 60, h = 40, table = "dex_salv.trench_sand", rate = 0.05 } },
  obstacles = {
    -- T1: the two counterweight boulders and their cage plates (the switches write the + flags the winch reads)
    { id = "tr_boulder_w", kind = "boulder", x = 172, y = 0, z = -52, piece = "desert.boulder_b", scale = 0.55, look = "salv.cw_plate" },
    { id = "tr_boulder_e", kind = "boulder", x = 248, y = 0, z = -28, piece = "desert.boulder_b", scale = 0.55, look = "salv.cw_plate" },
    { id = "tr_plate_w", kind = "switch", x = 148, y = 0, z = -100, flag = "salv.cw_w", toast = "The west cage takes the weight. Its chain draws tight." },
    { id = "tr_plate_e", kind = "switch", x = 272, y = 0, z = -100, flag = "salv.cw_e", toast = "The east cage takes the weight. Its chain draws tight." },
    -- T2: the gust (a timed wind strip down the channel; calm in each shelter's lee; off once the fins are home)
    { id = "tr_gust", kind = "fan", x = 0, y = 0, z = -212, f = 0, len = 300, w = 84, speed = 150, period = 5.2, burst = 2.0, phase = 0,
      housing = false, tint = "sand", lee = lee, off = GUST_DONE, look = "salv.gust_look" },
    -- ROCK SMASH: the clinker squeeze (required) and the west cut's glass plug (optional)
    { id = "tr_clinker", kind = "crack", x = 0, y = 0, z = -286, f = 0 },
    { id = "tr_plug", kind = "crack", x = -220, y = 0, z = -46, f = 30 },
    { id = "tr_sign", kind = "sign", x = 40, y = 0, z = 272, f = 0, look = "salv.sign_trench", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "tr_nib_moss", char = 43, x = 34, y = 0, z = 150, f = 180, trainer = "salv.nib_moss", sight = 70, name = "salv.nib_moss_name" },
    { id = "tr_skiv", char = 20, x = -196, y = 0, z = 18, f = 30, trainer = "salv.skiv", sight = 60, name = "salv.skiv_name" },
    { id = "tr_tempe", char = 108, x = 215, y = 0, z = -50, f = 0, trainer = "salv.tempe", sight = 60, name = "salv.tempe_name" }, -- cpsalv3: was 250,-60 f 270 - in the east boulder's push lane (248,-28 -> south) and A beside her pushed the boulder; now at the bay's mouth facing the way in

    { id = "tr_rane", char = 43, x = 26, y = 0, z = -236, f = 180, trainer = "salv.rane", sight = 50, name = "salv.rane_name" },
  },
  triggers = {
    { id = "salv_trench_in", x = 0, y = 0, z = 286, w = 60, d = 16, script = "salv.trench_in", walkIn = true },
    { id = "salv_gust_in", x = 0, y = 0, z = 96, w = 70, d = 12, script = "salv.gust_in", walkIn = true, when = { flag = "salv.gust_scene", is = false } },
    { id = "salv_winch", x = 168, y = 0, z = -140, w = 18, d = 12, script = "salv.winch", walkIn = false },
    { id = "salv_winch_reset", x = 196, y = 0, z = -16, w = 12, d = 12, script = "salv.winch_reset", walkIn = false },
  },
  props = props,
  finds = {
    { id = "tr_f1", x = 92, z = 172, item = 21, n = 2 },                          -- HYPER POTION x2 (the fork's east nook)
    { id = "tr_f2", x = -212, z = -84, item = 68, n = 1 },                        -- RARE CANDY (behind the west cut's glass plug)
    { id = "tr_f3", x = 290, z = -62, item = 35, n = 1 },                         -- MAX ETHER (the winch bay's east nook)
    { id = "tr_f4", x = 64, z = -240, item = 203, n = 1, hidden = true },         -- SOFT SAND (the rejoin bowl's nook)
  },
  doors = {
    { id = "to_salv_camp", x = 0, y = 0, z = 322, r = 14, to = { room = "plus:salv_camp", entry = 2 } },
    { id = "to_salv_narrows", x = 0, y = 0, z = -352, r = 12, to = { room = "plus:salv_narrows", entry = 1 } },
  },
}
