-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): R8's roadside cave: the storm culvert under the Tower Road (items, a trainer).
-- A NEW layout assembled from the asset library / disc textures BY REFERENCE (ORRE LOOK); original data only.
local room = { -- (ROAD round 6: named so the round-6 block below can add to it)
  kind = "room",
  id = "plus:r8_culvert",
  base = "M1_houseA_1F",
  title = "HIGHWAY CULVERT",
  entries = { { 0, 0, 205, 180 } },
  ground = {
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
    walls = { { -180, 60, -40, 74 }, { 40, 60, 180, 74 }, { -180, -110, -60, -96 }, { 60, -110, 180, -96 }, { 110, 150, 180, 240 }, { -180, 150, -110, 240 } },
  },
  doors = { { id = "cave_out", x = 0, y = 0, z = 262, r = 10, to = { room = "plus:road_r8", entry = 8 } } },
  zones = { { id = "r8_culvert_wild", x = 0, y = 0, z = 0, w = 170, d = 230, h = 40, table = "roads2.r8_culvert", rate = 0.1 } },
  obstacles = {  },
  props = {
    { id = "r8_culvert_box1", piece = "outskirt.crate_weathered_b", x = -140, y = 0, z = -200, f = 0 },
    { id = "r8_culvert_box2", piece = "outskirt.crate_weathered_b", x = 90, y = 0, z = 214, f = 20 }, -- cpmap5: was 140,200, inside the partition
  },
  finds = {
    { id = "r8_culvert_f1", x = -140, z = -180, item = 24, n = 1 }, -- cpmap5: before its crate (was under it, boxed in by two more)
    { id = "r8_culvert_f2", x = 86, z = 196, item = 3, n = 3 }, -- cpmap5: was in the wall
    { id = "r8_culvert_f3", x = 140, z = -200, item = 26, n = 3, hidden = true },
  },
  npcs = { { id = "culvert_tr", char = 41, x = 0, y = 0, z = -160, f = 180, sight = 60, name = "roads2.culvert_rat_name", trainer = "roads2.culvert_rat" } },
}
-- ROAD round 6 (COLOSSEUM_PLUS.md 15.20): a concrete culvert under the highway (the Under's subway concrete by reference, no rock skins), puddles, pipes, ducts, junk, tube lights.
-- Rock skins / relief / soft patches (polish/PolishTerrain, polish/PolishRelief), the room's light and the colour past
-- the walls (hm/HmGround), library props square to the camera (pieces by reference), the framing camera (road/RoadCave).
-- The cave's HM / type puzzles and finds are unchanged (flat pads under them).
do
  local g = room.ground
  g.wallH = 70
  g.clear = { 0.03, 0.035, 0.04 }
  g.light = { amb = { 0.42, 0.44, 0.46 }, inf = { { 0.2, 0.9, 0.3, 0.3, 0.32, 0.34 } }, pts = { { 0, 40, 140, 0.55, 0.65, 0.7, k = { 1, 0.006, 0.0002 } }, { 0, 40, -140, 0.55, 0.65, 0.7, k = { 1, 0.006, 0.0002 } } } }
  g.dress.floor = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
  g.dress.wall = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
  g.dress.trim = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
  g.terrain = {
    surfaces = { wet = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 30 }, gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 } },
  }
  g.polish = {
    faces = false,
    patches = {
      { x = -100, z = 120, r = 34, s = "wet", tint = { 120, 124, 128 } },
      { x = 110, z = -20, r = 30, s = "wet", tint = { 120, 124, 128 } },
      { x = -20, z = -190, r = 36, s = "wet", tint = { 118, 122, 126 } },
      { x = 60, z = 190, r = 30, s = "wet", tint = { 160, 156, 150 } },
      { x = -130, z = -20, r = 26, s = "wet", tint = { 160, 156, 150 } },
    },
  }
  room.props = room.props or {}
  room.props[#room.props + 1] = { id = "r8c6_pipe_a", piece = "under.pipe_straight", x = -160, y = 0, z = 120, f = 0, coll = "none" }
  room.props[#room.props + 1] = { id = "r8c6_duct", piece = "under.duct_corrugated", x = 160, y = 0, z = 110, f = 0, scale = 0.8 }
  room.props[#room.props + 1] = { id = "r8c6_vent", piece = "under.vent_pipe", x = -160, y = 0, z = -40, f = 0 }
  room.props[#room.props + 1] = { id = "r8c6_barrels", piece = "under.barrels_pair", x = 160, y = 0, z = -40, f = 0 }
  room.props[#room.props + 1] = { id = "r8c6_crates", piece = "under.crate_pair", x = -120, y = 0, z = -214, f = 0 }
  room.props[#room.props + 1] = { id = "r8c6_scrap", piece = "original2.scrap_pile", x = 60, y = 0, z = -214, f = 0 }
  room.props[#room.props + 1] = { id = "r8c6_light_a", piece = "lights.tube_light", x = -170, y = 0, z = 40, f = 0, coll = "none" }
  room.props[#room.props + 1] = { id = "r8c6_light_b", piece = "lights.tube_light", x = 170, y = 0, z = -150, f = 0, coll = "none" }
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
return room
