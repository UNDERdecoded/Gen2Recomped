-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): R9's roadside cave: a slot canyon cave; cracked rocks (ROCK SMASH) wall off the back (DEX area slot_cave).
-- A NEW layout assembled from the asset library / disc textures BY REFERENCE (ORRE LOOK); original data only.
local room = { -- (ROAD round 6: named so the round-6 block below can add to it)
  kind = "room",
  id = "plus:r9_slot",
  base = "M1_houseA_1F",
  title = "CANYON SLOT CAVE",
  entries = { { 0, 0, 205, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "cave",
    x0 = -180,
    z0 = -240,
    x1 = 180,
    z1 = 240,
    wallH = 60,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
    },
    walls = { { 40, 60, 180, 74 }, { -180, 60, -40, 74 }, { 60, -110, 180, -96 }, { -180, -110, -60, -96 }, { -180, 150, -110, 240 }, { 110, 150, 180, 240 } },
  },
  doors = { { id = "cave_out", x = 0, y = 0, z = 262, r = 10, to = { room = "plus:road_r9", entry = 8 } } },
  zones = { { id = "r9_slot_wild", x = 0, y = 0, z = 0, w = 170, d = 230, h = 40, table = "dex_areas.slot_cave_floor", rate = 0.1 } },
  obstacles = {
    { id = "slot_crack_a", kind = "crack", x = -110, y = 0, z = -103, f = 0 },
    { id = "slot_crack_b", kind = "crack", x = 110, y = 0, z = -103, f = 0 },
  },
  props = {
    { id = "r9_slot_box1", piece = "outskirt.crate_weathered_b", x = -140, y = 0, z = -200, f = 0 },
    { id = "r9_slot_box2", piece = "outskirt.crate_weathered_b", x = 140, y = 0, z = -200, f = 20 },
  },
  finds = {
    { id = "r9_slot_f1", x = -140, z = -200, item = 68, n = 1 },
    { id = "r9_slot_f2", x = 140, z = -200, item = 25, n = 1 },
    { id = "r9_slot_f3", x = 0, z = 120, item = 21, n = 2, hidden = true },
  },
  npcs = {  },
}
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): tall red slot-canyon faces with a broken top, a shaft of daylight in the middle, sand drifts, hoodoo stumps, a tunnel mouth north.
-- Rock skins / relief / soft patches (polish/PolishTerrain, polish/PolishRelief), the room's light and the colour past
-- the walls (hm/HmGround), library props square to the camera (pieces by reference), the framing camera (road/RoadCave).
-- The cave's HM / type puzzles and finds are unchanged (flat pads under them).
do
  local g = room.ground
  g.wallH = 92
  g.clear = { 0.08, 0.05, 0.035 }
  g.light = { amb = { 0.48, 0.42, 0.37 }, inf = { { 0.2, 0.9, 0.3, 0.4, 0.33, 0.27 } }, pts = { { 0, 70, -10, 1, 0.86, 0.66, k = { 1, 0.004, 0.00008 } }, { 150, 14, -210, 1, 0.6, 0.3, k = { 1, 0.008, 0.0003 } } } }
  g.dress.floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 56 }
  g.terrain = {
    surfaces = { sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }, gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 }, rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 28 } },
    lumps = { { x = 165, z = 40, r = 8, h = 5, s = "rock" }, { x = -165, z = 160, r = 9, h = 5, s = "rock" } },
    mouths = { { x0 = -14, x1 = 14, y = 0, h = 26, z = -240, depth = 20 } },
  }
  g.polish = {
    faces = { inset = 6, peaks = 32, tint = { 222, 158, 124 } }, scree = { n = 3.6, r = 8, h = 6 },
    relief = {
      seed = 69,
      noise = { amp = 1.4, scale = 44 },
      mounds = { { -160, 120, 24, 30, 6 }, { 160, 120, 22, 26, 6 }, { -160, -30, 22, 40, 6 }, { 160, -30, 22, 40, 6 }, { -160, -200, 24, 24, 6 } },
      flat = { { -110, -103, 22 }, { 110, -103, 22 }, { 140, -200, 20 } },
    },
    patches = {
      { x = 0, z = -10, r = 46, s = "sand", tint = { 236, 206, 168 } },
      { x = -80, z = 120, r = 36, s = "sand", tint = { 214, 180, 150 } },
      { x = 90, z = 180, r = 30, s = "sand", tint = { 214, 180, 150 } },
      { x = -40, z = -190, r = 40, s = "sand", tint = { 186, 146, 122 } },
    },
  }
  room.props = room.props or {}
  room.props[#room.props + 1] = { id = "r9s6_hoodoo_a", piece = "desert.hoodoo_b", x = -174, y = 0, z = 40, f = 0, scale = 0.35 }
  room.props[#room.props + 1] = { id = "r9s6_hoodoo_b", piece = "desert.hoodoo_a", x = 174, y = 0, z = 130, f = 0, scale = 0.3 }
  room.props[#room.props + 1] = { id = "r9s6_grass", piece = "original3.dry_grass", x = 30, y = 0, z = -10, f = 0, coll = "none" }
  room.props[#room.props + 1] = { id = "r9s6_bones", piece = "original3.bones", x = -90, y = 0, z = 200, f = 0, scale = 0.8 }
  room.props[#room.props + 1] = { id = "r9s6_shards", piece = "desert.rock_shards", x = -160, y = 0, z = -150, f = 0 }
  room.props[#room.props + 1] = { id = "r9s6_lamp", piece = "lights.barrel_lantern", x = 150, y = 0, z = -214, f = 0 }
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
    ["r9_slot_f1"] = { -140, -154, "r9_slot_box1" },
    ["r9_slot_f2"] = { 104, -174, "r9_slot_box2" },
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
