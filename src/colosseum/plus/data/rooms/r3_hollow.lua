-- COLOSSEUM+ OPEN ROAD, ROAD round 4: R3's roadside cave - THE DUST HOLLOW, a dry cut under the mesa with a fallen-rock
-- choke (ROCK SMASH opens the back chamber) and two finds. A NEW layout assembled from the asset library / disc textures
-- BY REFERENCE (ORRE LOOK: Pyrite's rock walls, Phenac's sand floor); the SOUTH wall is open with the way out there.
-- Original data only.
local room = { -- (ROAD round 6: named so the round-6 block below can add to it)
  kind = "room",
  id = "plus:r3_hollow",
  base = "M1_houseA_1F",
  title = "DUST HOLLOW",
  entries = { { 0, 0, 205, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "cave",
    x0 = -200,
    z0 = -250,
    x1 = 200,
    z1 = 240,
    wallH = 64,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
    },
    -- a dog-leg: the front hall, a rock rib from the east, the choke (cracked rock) into the back chamber
    walls = { { 60, 60, 200, 80 }, { -200, -60, -40, -44 }, { 40, -60, 200, -44 }, { -200, 150, -120, 240 }, { 130, 140, 200, 240 } },
  },
  doors = { { id = "cave_out", x = 0, y = 0, z = 262, r = 10, to = { room = "plus:road_r3", entry = 4 } } },
  zones = { { id = "r3_hollow_wild", x = 0, y = 0, z = 0, w = 190, d = 240, h = 40, table = "dex_roads.r3_rock", rate = 0.03 } },
  obstacles = {
    { id = "r3_hollow_crack", kind = "crack", x = 0, y = 0, z = -52, f = 0 }, -- ROCK SMASH: the choke into the back chamber
  },
  props = {
    { id = "r3_hollow_d1", piece = "desert.rock_trio", x = 150, y = 0, z = 0, f = 0 },
    { id = "r3_hollow_d2", piece = "desert.boulder_d", x = -150, y = 0, z = 90, f = 30 },
    { id = "r3_hollow_d3", piece = "desert.rock_shards", x = -120, y = 0, z = -170, f = 0 },
    { id = "r3_hollow_box1", piece = "outskirt.crate_weathered_b", x = 120, y = 0, z = -200, f = 0 },
  },
  finds = {
    { id = "r3_hollow_f1", x = 120, z = -174, item = 21, n = 1 },              -- behind the choke, at the crate's front: a HYPER POTION
    { id = "r3_hollow_f2", x = -150, z = 150, item = 24, n = 1, hidden = true }, -- in the front hall: a REVIVE
  },
  npcs = {  },
}
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): mesa-red rock skins with a broken top, dust banks, a hoodoo stump, bones, lanterns at the mouth and the back.
-- Rock skins / relief / soft patches (polish/PolishTerrain, polish/PolishRelief), the room's light and the colour past
-- the walls (hm/HmGround), library props square to the camera (pieces by reference), the framing camera (road/RoadCave).
-- The cave's HM / type puzzles and finds are unchanged (flat pads under them).
do
  local g = room.ground
  g.wallH = 80
  g.clear = { 0.07, 0.04, 0.03 }
  g.light = { amb = { 0.47, 0.4, 0.36 }, inf = { { 0.2, 0.9, 0.3, 0.38, 0.3, 0.25 } }, pts = { { 96, 14, 200, 1, 0.6, 0.3, k = { 1, 0.008, 0.0003 } }, { -160, 14, -210, 1, 0.6, 0.3, k = { 1, 0.008, 0.0003 } } } }
  g.dress.floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 56 }
  g.terrain = {
    surfaces = { gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 }, rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 28 }, sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 } },
    lumps = { { x = 170, z = 30, r = 8, h = 5, s = "rock" }, { x = -170, z = 100, r = 9, h = 5, s = "rock" } },
  }
  g.polish = {
    faces = { inset = 5, peaks = 26, tint = { 214, 162, 132 } }, scree = { n = 3.4, r = 8, h = 6 },
    relief = {
      seed = 63,
      noise = { amp = 1.5, scale = 44 },
      mounds = { { -170, 0, 24, 40, 7 }, { 170, 110, 22, 26, 6 }, { -170, -200, 26, 30, 7 }, { 170, -210, 24, 26, 6 }, { 0, 120, 30, 14, 2.5 } },
      flat = { { 0, -52, 26 }, { 120, -190, 20 } },
    },
    patches = {
      { x = -90, z = 120, r = 40, s = "sand", tint = { 214, 180, 150 } },
      { x = 100, z = 20, r = 36, s = "sand", tint = { 214, 180, 150 } },
      { x = -60, z = -150, r = 44, s = "sand", tint = { 190, 150, 126 } },
      { x = 60, z = -210, r = 34, s = "sand", tint = { 214, 180, 150 } },
    },
  }
  room.props = room.props or {}
  room.props[#room.props + 1] = { id = "r3h6_hoodoo", piece = "desert.hoodoo_a", x = -176, y = 0, z = 30, f = 0, scale = 0.35 }
  room.props[#room.props + 1] = { id = "r3h6_bones", piece = "original3.bones", x = -84, y = 0, z = 206, f = 0 }
  room.props[#room.props + 1] = { id = "r3h6_grass", piece = "original3.dry_grass", x = 172, y = 0, z = 112, f = 0, coll = "none" }
  room.props[#room.props + 1] = { id = "r3h6_stones", piece = "desert.stone_b", x = 160, y = 0, z = -150, f = 0 }
  room.props[#room.props + 1] = { id = "r3h6_lamp_a", piece = "lights.barrel_lantern", x = 96, y = 0, z = 200, f = 0 }
  room.props[#room.props + 1] = { id = "r3h6_lamp_b", piece = "lights.barrel_lantern", x = -160, y = 0, z = -210, f = 0 }
  room.roadCam = { pitch = 0.62, dist = 120, yaw = 0 } -- (road/RoadCave: framed from the south looking north, as the disc's caves)
end
-- ROAD round 7 EXITS BEGIN (COLOSSEUM_PLUS.md 15.21): the way out reads as a way out - a lantern post either side of every
-- door of this cave (library original3.lantern_post), a barrel lantern by it; the posts stand clear of the trigger.
do
  room.props = room.props or {}
  for i, d in ipairs(room.doors or {}) do
    local y = d.y or 0
    local south = (d.z or 0) > 0 -- (a door on the camera side: the posts just inside it)
    local dz = south and -16 or 16
    room.props[#room.props + 1] = { id = "r7_exit_lamp_a" .. i, piece = "original3.lantern_post", x = (d.x or 0) - 30, y = y, z = (d.z or 0) + dz, f = south and 180 or 0, solid = false }
    room.props[#room.props + 1] = { id = "r7_exit_lamp_b" .. i, piece = "original3.lantern_post", x = (d.x or 0) + 30, y = y, z = (d.z or 0) + dz, f = south and 180 or 0, solid = false }
    room.props[#room.props + 1] = { id = "r7_exit_barrel" .. i, piece = "lights.barrel_lantern", x = (d.x or 0) + 46, y = y, z = (d.z or 0) + dz * 2, f = 0, solid = false }
  end
end
-- ROAD round 7 EXITS END
-- ROAD round 8 FLOORS BEGIN (COLOSSEUM_PLUS.md 15.23): the floor no longer reads as a board - a stronger rolling relief,
-- rock ribs heaped along the side and back walls, rock-skin / wet patches between them (polish/PolishRelief +
-- PolishTerrain records, plain data); flat pads stay under every door, find, obstacle and puzzle (their ground level).
do
  local g = room.ground
  local P = g and g.polish
  local R = P and P.relief
  if R then
    R.noise = { amp = 3.4, scale = 26 }
    R.mounds = R.mounds or {}
    local x0, x1, z0, z1 = g.x0 or -180, g.x1 or 180, g.z0 or -240, g.z1 or 240
    local k = (R.seed or 1) * 7
    local function rnd() k = (k * 1103515245 + 12345) % 2147483648; return k / 2147483648 end
    for z = z0 + 50, z1 - 90, 64 do
      R.mounds[#R.mounds + 1] = { x0 + 14 + rnd() * 8, z + rnd() * 20, 16 + rnd() * 8, 26 + rnd() * 14, 7 + rnd() * 6, rnd() * 30 - 15 }
      R.mounds[#R.mounds + 1] = { x1 - 14 - rnd() * 8, z + rnd() * 20, 16 + rnd() * 8, 26 + rnd() * 14, 7 + rnd() * 6, rnd() * 30 - 15 }
    end
    for x = x0 + 60, x1 - 60, 70 do
      R.mounds[#R.mounds + 1] = { x + rnd() * 16, z0 + 16 + rnd() * 6, 28 + rnd() * 10, 14 + rnd() * 6, 8 + rnd() * 6, 90 }
    end
    R.flat = R.flat or {}
    for _, f in ipairs(room.finds or {}) do R.flat[#R.flat + 1] = { f.x or 0, f.z or 0, 18 } end
    for _, o in ipairs(room.obstacles or {}) do R.flat[#R.flat + 1] = { o.x or 0, o.z or 0, (o.r or 18) + 14 } end
    for _, d in ipairs(room.doors or {}) do R.flat[#R.flat + 1] = { d.x or 0, (d.z or 0) - 20, 30 } end
    for _, e in ipairs(room.entries or {}) do R.flat[#R.flat + 1] = { e[1] or 0, e[3] or 0, 26 } end
    -- a STRENGTH boulder's path to its switch stays level
    local bould, sw
    for _, o in ipairs(room.obstacles or {}) do if o.kind == "boulder" then bould = o elseif o.kind == "switch" then sw = o end end
    if bould and sw then
      local n = 6
      for i = 0, n do R.flat[#R.flat + 1] = { bould.x + (sw.x - bould.x) * i / n, bould.z + (sw.z - bould.z) * i / n, 30 } end
    end
  end
  if P then
    P.patches = P.patches or {}
    local T = g.terrain and g.terrain.surfaces or {}
    local rockS = T.rock and "rock" or nil
    local wetS = T.wet and "wet" or nil
    local x0, x1, z0, z1 = g.x0 or -180, g.x1 or 180, g.z0 or -240, g.z1 or 240
    if rockS then
      P.patches[#P.patches + 1] = { x = x0 + 40, z = (z0 + z1) * 0.5 - 60, r = 34, s = rockS, tint = { 150, 146, 138 } }
      P.patches[#P.patches + 1] = { x = x1 - 40, z = (z0 + z1) * 0.5 + 50, r = 34, s = rockS, tint = { 150, 146, 138 } }
      P.patches[#P.patches + 1] = { x = (x0 + x1) * 0.5 + 30, z = z0 + 40, r = 40, s = rockS, tint = { 140, 136, 128 } }
    end
    if wetS then P.patches[#P.patches + 1] = { x = (x0 + x1) * 0.5 - 50, z = (z0 + z1) * 0.5 + 20, r = 30, s = wetS, tint = { 128, 130, 122 } } end
  end
end
-- ROAD round 8 FLOORS END
-- polish9 (the road caves' camera-side partitions: the polish8 audit found Wes hidden behind 70-90 u blocks from the cave's own
-- framing camera, roadCam pitch 0.62): each inner block south of a walk is drawn as a low rock shelf with rubble along its
-- north side, deep enough for that camera (polish/PolishEdge.cutWalls; collision and layout unchanged)
room.ground.camCut = { h = 9, south = "split", pitch = 0.62 } -- (h 9 = the porch walls' height)
-- polishA BEGIN (POLISH A, 2026-12-21; the per-actor scan, kit polish_A PART SCANA): the cave's item crates stood in the back
-- corners INSIDE the rock / on the relief mounds, and each crate (outskirt.crate_weathered_b, a 59 x 62 u stack) wore a
-- collider so big that Wes could never stand within the find's reach (road/RoadFinds REACH 16) - the items could not be
-- taken. The finds move out onto the open floor (the scan's nearest free cell of the walk) and their crates go with them,
-- a single crate's size with a crate-sized collider.
do
  local MOVE = {
    ["r3_hollow_f1"] = { 120, -156, "r3_hollow_box1" },
    ["r3_hollow_f2"] = { -146, 136, nil },
  }
  for _, e in ipairs(room.finds or {}) do
    local m = MOVE[e.id]
    if m then
      e.x, e.z = m[1], m[2]
      for _, p in ipairs(room.props or {}) do
        if m[3] and p.id == m[3] then p.x, p.z, p.scale, p.coll = m[1], m[2], 0.42, { "cyl", r = 7 } end
      end
    end
  end
  -- (the relief keeps a flat pad under each find: ROAD round 8 read room.finds above, before this move)
  local R = room.ground and room.ground.polish and room.ground.polish.relief
  if R then R.flat = R.flat or {}; for _, m in pairs(MOVE) do R.flat[#R.flat + 1] = { m[1], m[2], 18 } end end
end
-- polishA END
return room
