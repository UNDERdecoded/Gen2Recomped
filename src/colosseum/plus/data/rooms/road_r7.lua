-- COLOSSEUM+ POSTGAME round 13: road segment R7 "THE RAIL LINE", PYRITE TOWN -> IRONHOLLOW RAIL DEPOT (COLOSSEUM_PLUS.md 15.3:
-- "rail embankment, trestle, tunnel - a signal box, the depot yard"; chapter I7, Lv 36-42). ORIGINAL data only (the terrain is
-- generated from these numbers; the bike, music, battle stage, people and library / disc pieces by reference; the line's
-- embankment, trestle, tunnel portals and the signal box are original models, library_pg13). ROAD units: z along the road from
-- Pyrite, x across (+ = the rider's left).
-- The way: out of Pyrite's rail-line gate (a turn-off on R4 just past the town - quests/r7.lua; it opens with the Under's lab
-- chain, I7's gate) along the FREIGHT LINE on its embankment (the rider's right) through red mesa country, over THE DRY GULCH
-- on a timber TRESTLE, past the SIGNAL BOX (rest + save, FLY), the line into THE IRONHOLLOW TUNNEL through the cut's wall
-- while the road climbs the cut, and down to the DEPOT YARD's west gate (the b end: IRONHOLLOW RAIL DEPOT, plus:lq03_depot).
-- The a end is Pyrite itself (RoadPatch's own hand-off); the b end is joined by umbral/R13Road (M.JOINS), RoadNet.between
-- never picks this road (both ends name Pyrite for RoadNet.validate). Wild: DEX's own R7 tables (dex_roads.r7_*).
local LEN = 12288
local CURVE = { { 0, 0 }, { 1500, 0 }, { 3200, 260 }, { 5000, -220 }, { 7000, 180 }, { 8600, -120 }, { 10600, 60 }, { 11138, 0 }, { LEN, 0 } }
local function roadX(z)
  for i = 1, #CURVE - 1 do
    local a, b = CURVE[i], CURVE[i + 1]
    if z <= b[1] then local t = (z - a[1]) / (b[1] - a[1]); t = t * t * (3 - 2 * t); return a[2] + (b[2] - a[2]) * t end
  end
  return CURVE[#CURVE][2]
end
-- the line's offset from the road: on the rider's right; it swings into the cut's west wall for the tunnel
local TUN0, TUN1 = 7300, 8400            -- the portals
local function lineX(z)
  local o = -170
  if z > 6600 and z < 9350 then
    local t = math.min(1, (z - 6600) / 600, (9350 - z) / 850) -- cprail1: (was 9100, 600: a tighter bend out of the tunnel)
    t = math.max(0, t); t = t * t * (3 - 2 * t) -- cprail1: eased (the line turned by 7-10 degrees on the spot where the swing began and ended)
    o = -170 + (-100) * math.max(0, t)  -- (postgame14: to the wall's foot, -270: the portals at the track's own level; postgame16: the RIDGE over the tunnel rises from there)
  end
  return roadX(z) + o
end
local GULCH = { z = 4200, r = 110, ramp = 170, y = -34 }   -- the dry gulch the trestle crosses (postgame16: a carved DRY WASH, below)
-- postgame16: the wash's course - square to the line under the trestle (the line heads ~(-0.36, 0.93) there), out across the road
local WASH_C, WASH_D = { -195, 4200 }, { 0.93, 0.36 }
local function W(t, o) return { math.floor(WASH_C[1] + WASH_D[1] * t - WASH_D[2] * (o or 0) + 0.5), math.floor(WASH_C[2] + WASH_D[2] * t + WASH_D[1] * (o or 0) + 0.5) } end
local room = {
  kind = "room",
  id = "plus:road_r7",
  base = "M2_out",
  title = "R7 The Rail Line",
  road = "R7",
  entries = {
    { 0, 0, 1150, 0 },            -- 1 the a end (riding out of Pyrite)
    { 0, 0, 11138, 180 },         -- 2 the b end (riding out of the depot's approach)
    { -190, 0, 5600, 270 },       -- 3 FLY: THE SIGNAL BOX (on the road's near edge, looking at it; postgame15: the camp moved off the road)
    { 60, 0, 1750, 0 },           -- 4 on foot in from R4's RAIL LINE gate (the bike waits beside)
    { 20, 0, 10500, 180 },        -- 5 on foot in from the depot's west gate
  },
  segment = {
    id = "R7",
    title = "R7 THE RAIL LINE",
    seed = 77,
    grade = 0,   -- (a level line: the camp / gulch flats sit at the road's height)
    dir = 20,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 5 },  -- 8,192 x 12,288 u, 24 chunks
    curve = CURVE,
    a = { place = "M2_out", entry = 1, title = "PYRITE TOWN", impostor = { style = "mine" } },
    b = { place = "M2_out", entry = 1, title = "IRONHOLLOW RAIL DEPOT", impostor = { pieces = false } },
    stage = "M2_out_bf",
    terrain = { outcrop = 0.55, outcropH = 170, relief = 1.1, dunes = 0.35, tint = { [4] = { 168, 98, 72 }, [7] = { 226, 212, 182 } } },   -- (postgame16: the gulch's dry bed a pebbly grey-brown, apart from the sand)
    canyons = { { 7000, 8700, wall = 210, half = 250 } },   -- THE CUT: the road climbs through it, the line goes into its west wall
    decor = { style = "canyon", every = 500, flavour = "mesa", place = {},
      -- rpol1 (ROAD-POLISH r1): the canyon scatter without desert.rock_blocks (at the scatter's 1.0-1.9 a block field 70-130 u across
      -- crowding the camera - the "barrels" spot); the line's lost freight is placed below at its own scale
      scatter = { "desert.rock_ledge", "desert.rock_split", "desert.boulder_c", "desert.boulder_d", "desert.hoodoo_pair", "desert.rock_shards" } },
    biomes = {
      sand = { table = "dex_roads.r7_hardpan", night = "dex_roads.r7_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r7_hardpan", night = "dex_roads.r7_night", rate = 0.05 },
      rock = { table = "dex_roads.r7_rock", night = "dex_roads.r7_night", rate = 0.06 },
    },
    regions = { { id = "r7_mesa", kind = "mesa", z0 = 0, z1 = LEN, blend = 1200 } },
    stops = {
      -- postgame15: the camp moved OFF the road onto the strip between the road and the line (it stood on the road's far half:
      -- the signalman, a lamp and crates walled the way south - Wes could not walk out of it in one run); the way south past
      -- the signalman's spot is open ground
      { id = "signal_box", title = "THE SIGNAL BOX", kind = "camp", x = -255, z = 5600, r = 260, fly = 3,
        decor = { { "pg13.signal_box", -7, 0, 90, 1.0 }, { "lights.street_lamp", 23, 40, 90, 1.0 }, { "outskirt.drums_green_pair", -22, 62, 20, 0.9 },
          { "original3.workbench", 12, 82, 90, 0.8 }, { "pyrite.crates_low", -18, -66, 90, 0.8 }, { "original.campfire", 32, 104, 0, 1.0 } } },
      { id = "dry_gulch", title = "THE DRY GULCH TRESTLE", kind = "overlook", x = -170, z = GULCH.z, r = 260 },
      { id = "the_cut", title = "THE IRONHOLLOW CUT", kind = "overlook", x = 0, z = 7800, r = 280 },
    },
    -- postgame16: THE DRY GULCH, a carved dry wash (road/RoadRiver): a sandy bed ~30 u under the line between eroded banks, square
    -- to the line under the trestle's length and out across the road (the road dips through it: a ford in the dry bed)
    rivers = {
      { id = "r7_gulch", dry = true, width = 240, bank = 30, valley = 24, depth = 14, level = { -52, -56 },   -- (steep eroded banks: the ground reads ROCK there)
        pts = { W(-1400), W(-700), W(0), W(700), W(1400) } },
    },
    flats = {
      { id = "signal_box", x = -255, z = 5600, r = 120, ramp = 200, y = -5, road = false },   -- (postgame15: at the road's own height there, so the line stays level past the camp)
      -- (postgame16: the round flat hollow "dry_gulch" is gone: the gulch is the carved wash below)
      { id = "r7_gulch_land", x = -195, z = 4200, r = 900, ramp = 300, y = 2, road = false },   -- postgame17: level land at the line's height the gulch's whole length (its banks stand ~70 u over the bed everywhere; the bed under it reads as cracked crust)
      { id = "r7_ridge_a", x = 0, z = 7472, r = 140, ramp = 24, y = 104, road = false, line = true },   -- postgame16: THE RIDGE the line tunnels through (x set from the line below): steep-fronted, the portals' cliffs at its two ends
      { id = "r7_ridge_b", x = 0, z = 7660, r = 140, ramp = 24, y = 116, road = false, line = true },
      { id = "r7_ridge_d", x = 0, z = 7850, r = 140, ramp = 24, y = 124, road = false, line = true },
      { id = "r7_ridge_e", x = 0, z = 8040, r = 140, ramp = 24, y = 116, road = false, line = true },
      { id = "r7_portal_n_apron", x = 0, z = 8470, r = 70, ramp = 140, y = -6, road = false, line = true },   -- postgame16: the north portal's apron at the line's level (the land dips to -40 north of the ridge)
      { id = "r7_ridge_c", x = 0, z = 8228, r = 140, ramp = 24, y = 104, road = false, line = true },
    },
  },
  npcs = {
    { id = "r7_signalman", char = 18, x = -232, y = 18, z = 5572, f = 90, talk = "r7.talk_signalman", name = "r7.signalman_name" },
    { id = "r7_worker", char = 43, x = -90, y = 18, z = 2600, f = 90, trainer = "r7.worker", sight = 70, name = "r7.worker_name" },
    { id = "r7_hiker", char = 23, x = 150, y = 18, z = 6400, f = 270, trainer = "r7.hiker", sight = 70, name = "r7.hiker_name" },
    { id = "r7_lookout", char = 41, x = -80, y = 18, z = 9800, f = 90, trainer = "r7.lookout", sight = 70, name = "r7.lookout_name" },
  },
  obstacles = {
    { id = "r7_gulch_sign", kind = "sign", x = -90, y = 0, z = 4060, f = 270, look = "r7.gulch_sign", piece = "original3.signpost_old", _legendSign = "r7" },
    { id = "r7_tunnel_sign", kind = "sign", x = -110, y = 0, z = 7080, f = 270, look = "r7.tunnel_sign", piece = "original3.signpost_old", _legendSign = "r7" },
  },
  finds = {
    { id = "r7_box1", x = -100, z = 3000, item = 22, n = 2, f = 90 },              -- by the line: SUPER POTION x2
    { id = "r7_box2", x = -250, z = 5505, item = 2, n = 1, f = 90 },               -- at the signal box: an ULTRA BALL (postgame15: with the camp)
    { id = "r7_hid1", x = -222, z = 4200, item = 25, n = 1, hidden = true },       -- in the gulch under the trestle: a MAX REVIVE
    { id = "r7_box3", x = 110, z = 7900, item = 23, n = 2, f = 270 },              -- in the cut: FULL HEAL x2
    { id = "r7_hid2", x = -60, z = 10200, item = 68, n = 1, hidden = true },       -- by the depot approach: a RARE CANDY
  },
}

-- THE FREIGHT LINE: ONE CONTINUOUS TRACK along the road (postgame14, road/RoadTrack: ballast bed, sleepers, rails as a single
-- mesh, level with the road - an embankment over the dips, a cutting through the rises; user: "the rail sections don't seem to
-- be attached"), the TRESTLE's three spans over the gulch (the track eased down to their deck and left out over them), the two
-- TUNNEL PORTALS at the cut's west wall (no track between them: it is inside the rock)
do
  local place = room.segment.decor.place
  local DIR = -38 -- (pieces' facing: the frame's heading folded in - found by eye from top-down frames, postgame13)
  local function slope(z) local d = 24; return math.deg(math.atan2(lineX(z + d) - lineX(z - d), 2 * d)) end
  local pts = {}
  -- cprail1: from end to end (was 300 .. LEN - 900: the rails stopped in the open sand in sight of both gates)
  for z = 12, LEN - 24, 48 do pts[#pts + 1] = { math.floor(lineX(z) * 100 + 0.5) / 100, z } end -- cprail1: not rounded to whole units (a wiggle of a degree at every point)
  -- postgame15: THE DRY GULCH TRESTLE is part of the track's own mesh (road/RoadTrack `bridges`): one unbroken deck at the line's
  -- level over the gulch, timber bents every 24 u down to its floor, a stone abutment flush at each end (the five pg13.rail_trestle
  -- spans read as separate short bridges with gaps from the wide camera)
  room.segment.track = { pts = pts, level = 0,
    gaps = { { TUN0 - 10, TUN1 + 10 } },
    bridges = { { GULCH.z - 245, GULCH.z + 245, bent = 24 } },   -- (postgame16: bank to bank over the carved gulch)
    profile = { { 3450, 4950, 7, -1 } },   -- postgame16: the line holds its grade over the gulch while the road fords the wash
    cuts = {} }
  room.props = room.props or {}
  -- postgame16: the PORTALS are cliff faces of the RIDGE (pg16.tunnel_cliff: cut-stone arch, wing walls, a deep dark bore, the track running in)
  for _, fl in ipairs(room.segment.flats) do if fl.line then fl.x = math.floor(lineX(fl.z) + 0.5) end end
  room.props[#room.props + 1] = { id = "r7_portal_s", piece = "pg16.tunnel_cliff", x = math.floor(lineX(TUN0)), y = 0, z = TUN0, f = math.floor(180 - (slope(TUN0) + DIR)), scale = 1.0 }        -- the south portal (the line runs in northward)
  room.props[#room.props + 1] = { id = "r7_portal_n", piece = "pg16.tunnel_cliff", x = math.floor(lineX(TUN1)), y = 0, z = TUN1, f = math.floor(0 - (slope(TUN1) + DIR)), scale = 1.0 }   -- the north portal  -- the line's furniture: a water column, crates and a wagon by the signal box, mile posts, the depot's buffer stops near the end
  local more = {
    { "pyrite.crates_low", -282, 5470, 30, 0.8 }, { "desert.boulder_e", -300, 2200, 20, 1.2 },   -- (postgame15: the crates off the road, by the camp)
    { "original.road_gate_post", -240, 10900, 90, 1.0 }, { "original.road_gate_post", -240, 10980, 90, 1.0 }, { "lights.street_lamp", -200, 10940, 90, 1.0 },
    { "desert.hoodoo_pair", 420, 3400, 0, 1.8 }, { "desert.stone_peak_a", 2200, 6000, 0, 18 }, { "desert.stone_peak_b", -2600, 9400, 0, 16 },
    -- postgame16: THE DRY GULCH dressed - boulders and slabs fallen off the eroded banks, dead brush, drift stones on the bed
  }
  for _, m in ipairs(more) do place[#place + 1] = m end
  -- rpol1: LOST FREIGHT beside the line (off the track, the far side from the road): barrels and crates fallen from the wagons at
  -- their own scale, a few small rocks
  for _, at in ipairs({ { 3200, -70 }, { 9400, -75 } }) do
    local cx, cz = math.floor(lineX(at[1]) + at[2]), at[1]
    for _, p in ipairs({ { "pyrite.barrel_group", 0, 0, 0, 1.0 }, { "pyrite.crates_low", 26, 12, 20, 0.9 }, { "pyrite.barrel_lying", -18, -16, 70, 1.0 },
      { "pyrite.crate_pair", 8, -36, 15, 0.45 }, { "desert.boulder_e", -40, 26, 0, 0.9 }, { "desert.stone_b", 36, -30, 0, 0.8 } }) do
      place[#place + 1] = { p[1], cx + p[2], cz + p[3], p[4], p[5] }
    end
  end
  local gulch = { -- { along t, across o (+ = the line's north side), piece, scale } (the bed is |o| < 85, the banks 85..145)
    { -1100, 100, "desert.boulder_e", 1.3 }, { -900, -110, "desert.rock_flat_b", 1.2 }, { -760, 95, "original.desert_shrub", 1.1 }, { -620, -40, "desert.stone_a", 1.0 },
    { -520, 120, "desert.rock_shards", 1.2 }, { -430, -100, "original3.dry_grass", 1.1 }, { -330, 30, "desert.boulder_f", 1.0 }, { -280, -125, "desert.boulder_e", 1.4 },
    { -150, 110, "original.desert_shrub", 1.0 }, { -90, -60, "desert.stone_b", 0.9 }, { 70, 105, "desert.rock_flat_b", 1.1 }, { 60, -115, "original3.dry_grass", 1.0 },
    { 520, 110, "desert.boulder_e", 1.2 }, { 600, -100, "original.desert_shrub", 1.1 }, { 760, 40, "desert.stone_a", 1.0 }, { 900, -120, "desert.rock_shards", 1.1 },
    { 1100, 95, "original3.dry_grass", 1.0 }, { 1250, -90, "desert.boulder_f", 1.2 },
  }
  for i, g in ipairs(gulch) do local q = W(g[1], g[2]); place[#place + 1] = { g[3], q[1], q[2], (i * 47) % 360, g[4] } end
  -- postgame17: THE GULCH's WALLS - eroded red-rock banks (pg17.gulch_bank: strata ledges, an overhanging cap, talus, the bank's
  -- shadow on the bed) along both banks, ~70 u over the bed, and the road's CUT down into the ford (the same rock either side of the
  -- road where it runs below the land); scaled to the drop at each (generated from the terrain by the kit's lua15/gen17.lua)
  local walls = {
    { "pg17.gulch_bank", -1446, 3840, 159, 0.76, solid = false },
    { "pg17.gulch_bank", -1362, 3624, -21, 1.15, solid = false },
    { "pg17.gulch_bank", -1343, 3879, 159, 0.63, solid = false },
    { "pg17.gulch_bank", -1260, 3664, -21, 1.15, solid = false },
    { "pg17.gulch_bank", -1241, 3919, 159, 0.61, solid = false },
    { "pg17.gulch_bank", -1158, 3703, -21, 1.15, solid = false },
    { "pg17.gulch_bank", -1139, 3959, 159, 0.75, solid = false },
    { "pg17.gulch_bank", -1055, 3743, -21, 1.15, solid = false },
    { "pg17.gulch_bank", -1037, 3998, 159, 0.84, solid = false },
    { "pg17.gulch_bank", -953, 3783, -21, 0.84, solid = false },
    { "pg17.gulch_bank", -934, 4038, 159, 0.85, solid = false },
    { "pg17.gulch_bank", -851, 3822, -21, 0.85, solid = false },
    { "pg17.gulch_bank", -832, 4077, 159, 0.85, solid = false },
    { "pg17.gulch_bank", -748, 3862, -21, 0.85, solid = false },
    { "pg17.gulch_bank", -730, 4117, 159, 0.85, solid = false },
    { "pg17.gulch_bank", -646, 3901, -21, 0.85, solid = false },
    { "pg17.gulch_bank", -627, 4157, 159, 0.85, solid = false },
    { "pg17.gulch_bank", -544, 3941, -21, 0.85, solid = false },
    { "pg17.gulch_bank", -525, 4196, 159, 0.86, solid = false },
    { "pg17.gulch_bank", -442, 3981, -21, 0.86, solid = false },
    { "pg17.gulch_bank", -423, 4236, 159, 0.86, solid = false },
    { "pg17.gulch_bank", -339, 4020, -21, 0.86, solid = false },
    { "pg17.gulch_bank", -320, 4275, 159, 0.86, solid = false },
    { "pg17.gulch_bank", -237, 4060, -21, 0.86, solid = false },
    { "pg17.gulch_bank", 89, 4434, 159, 0.87, solid = false },
    { "pg17.gulch_bank", 172, 4218, -21, 0.87, solid = false },
    { "pg17.gulch_bank", 191, 4473, 159, 0.87, solid = false },
    { "pg17.gulch_bank", 275, 4258, -21, 0.87, solid = false },
    { "pg17.gulch_bank", 293, 4513, 159, 0.88, solid = false },
    { "pg17.gulch_bank", 377, 4297, -21, 0.88, solid = false },
    { "pg17.gulch_bank", 396, 4553, 159, 0.88, solid = false },
    { "pg17.gulch_bank", 479, 4337, -21, 0.88, solid = false },
    { "pg17.gulch_bank", 498, 4592, 159, 0.88, solid = false },
    { "pg17.gulch_bank", 581, 4377, -21, 0.88, solid = false },
    { "pg17.gulch_bank", 600, 4632, 159, 0.90, solid = false },
    { "pg17.gulch_bank", 684, 4416, -21, 0.90, solid = false },
    { "pg17.gulch_bank", 703, 4671, 159, 1.15, solid = false },
    { "pg17.gulch_bank", 786, 4456, -21, 1.15, solid = false },
    { "pg17.gulch_bank", 805, 4711, 159, 1.15, solid = false },
    { "pg17.gulch_bank", 888, 4495, -21, 1.15, solid = false },
    { "pg17.gulch_bank", 907, 4751, 159, 1.15, solid = false },
    { "pg17.gulch_bank", 991, 4535, -21, 1.15, solid = false },
    { "pg17.gulch_bank", 31, 3871, 69, 0.43, solid = false }, -- (cut wall: road -26, land 2)
    { "pg17.gulch_bank", 163, 3871, 249, 0.43, solid = false }, -- (cut wall: road -26, land 2)
    { "pg17.gulch_bank", -5, 3967, 69, 0.70, solid = false }, -- (cut wall: road -44, land 2)
    { "pg17.gulch_bank", 127, 3967, 249, 0.70, solid = false }, -- (cut wall: road -44, land 2)
    { "pg17.gulch_bank", 91, 4064, 249, 0.82, solid = false }, -- (cut wall: road -52, land 2)
    { "pg17.gulch_bank", -181, 4451, 69, 0.82, solid = false }, -- (cut wall: road -52, land 2)
    { "pg17.gulch_bank", -210, 4548, 69, 0.71, solid = false }, -- (cut wall: road -45, land 2)
    { "pg17.gulch_bank", -78, 4548, 249, 0.71, solid = false }, -- (cut wall: road -45, land 2)
    { "pg17.gulch_bank", -236, 4644, 69, 0.46, solid = false }, -- (cut wall: road -28, land 2)
    { "pg17.gulch_bank", -104, 4644, 249, 0.46, solid = false }, -- (cut wall: road -28, land 2)
    { "pg17.gulch_bank", -257, 4741, 69, 0.25, solid = false }, -- (cut wall: road -12, land 2)
    { "pg17.gulch_bank", -125, 4741, 249, 0.25, solid = false }, -- (cut wall: road -12, land 2)
  }
  for _, w in ipairs(walls) do place[#place + 1] = w end
  -- the bed: cracked-mud patches and the dry channel's scoured line down its middle
  for i, m in ipairs({ { -1150, 40 }, { -900, -60 }, { -640, 70 }, { -420, -40 }, { -230, 60 }, { 40, -70 }, { 330, 50 }, { 560, -60 }, { 820, 30 }, { 1080, -50 } }) do
    local q = W(m[1], m[2]); place[#place + 1] = { "pg17.mud_cracks", q[1], q[2], (i * 61) % 360, 0.9 + (i % 3) * 0.15, solid = false }
  end
  for t = -1240, 1240, 136 do
    if math.abs(t - 160) > 90 then local q = W(t, 8 * math.sin(t / 300)); place[#place + 1] = { "pg17.dry_channel", q[1], q[2], 339, 1.0, solid = false } end
  end
end

return room
