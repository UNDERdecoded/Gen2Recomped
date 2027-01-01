-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROAD-HM round 1 (COLOSSEUM_PLUS.md 41; user 2026-12-22: "Add more puzzles, hidden areas, etc, outside in the roads that
-- require HMs to be used as well"). The roads' HM SITES and HIDDEN AREAS, joined to the loaded content at load time
-- (PlusContent.load, one "-- roadhm1" line after hm/StrengthLink34's): the road rooms' own files stay untouched.
--
-- ON THE ROADS (road units; road/RoadHm1Sites.GATES): a hidden cave mouth beside the road - the library mouth model
-- (road_pola.cave_mouth, by reference), rock cheeks (solid), no lantern and no signpost (it is a secret) - whose door works
-- once its gate is open: a CRACKED BOULDER in front of it (ROCK SMASH; `flag` set when it breaks: hm/HmObstacles'
-- "-- roadhm1" line, so it stays broken), a SNOW DRIFT (TypePuzzle snow_pile, FIRE), or nothing (a worn path of stones
-- that ends at the mouth). A GLINT is a split boulder with an item in its seam (ROCK SMASH, kept broken). The hm obstacles
-- are seated on the land and lit by the road clock by legends/LegendField.roadPieces (`_legendSign`); on a road their
-- colliders do not reach the road's own collision (LEGENDS r5's finding), so M.tick keeps Wes - on foot or riding - out
-- of an unbroken one. The way back out of each hidden room is an entry appended to the road (legends/LegendEntries, keys
-- "roadhm1:<gate id>", reserved after every earlier list). OFFROAD r1's terrain shaping keeps every door / obstacle of a
-- road room (RoadOffroad1.keep reads room.doors / room.obstacles at segment build): the mouths' land is never reshaped.
--
-- THE HIDDEN ROOMS (RoadHm1Sites.ROOMS): hm/HmGround caves built here - an organic floor (polish/PolishShape.cave:
-- chambers + winding paths + nooks; `keep` boxes hold every puzzle / find / person / door on open floor), the donor road
-- cave's textures, light and rock skin (by reference), the road caves' framing camera, lantern posts at the way out,
-- dressing clusters from a per-look kit of library pieces round the chambers' rims (never in a path, a keep box or the
-- porch), STRENGTH puzzles in hm/StrengthLink34's templates (pocket / fissure / ledge / chasm / raw: the same code the
-- STRENGTH rounds proved), and the room's own obstacles (SURF pools, a plate + shutter, type puzzles, signs, a climb face).
--
-- THE SURVEY: the journal's LORE tab (PlusJournal's "-- roadhm1" line) lists ROAD SECRETS - sites found per road.
-- Pure at load (no love.*); M.tick / M.drawJournal run in the field.

local Sites = require("src.colosseum.plus.road.RoadHm1Sites")

local M = {}
M.stats = { rooms = 0, gates = 0, errors = 0, pushed = 0, dressed = 0 }
M.FLAG_NS = "roadhm1"

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max

local function deep(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = deep(v) end
  return o
end

function M.gateFlag(g) return g.flag or (M.FLAG_NS .. "." .. g.id) end

-- ---- dressing kits per look (library pieces by reference; { piece, scale, solid? }) --------------------------------
M.KITS = {
  desert = { { "desert.rock_pair_low", 0.8 }, { "desert.rock_shards", 0.8, false }, { "original3.dry_grass", 1, false }, { "original3.bones", 0.8, false },
    { "desert.stone_b", 0.7 }, { "desert.boulder_d", 0.45 }, { "pyrite.crates_low", 0.6 }, { "pyrite.barrel", 1 }, { "desert.rock_trio", 0.6 } }, -- rpol1: the Outskirt crates (pale flat boxes) -> Pyrite's
  wet = { { "desert.rock_pair_low", 0.8 }, { "original.reeds", 1, false }, { "mt_battle.fern_cluster_a", 0.8, false }, { "desert.stone_c", 0.7 },
    { "original3.fallen_log", 0.6 }, { "desert.rock_shards", 0.8, false }, { "desert.boulder_d", 0.45 }, { "original.seaweed", 0.8, false } },
  canyon = { { "desert.rock_split", 0.6 }, { "desert.rock_shards", 0.8, false }, { "desert.stone_c", 0.7 }, { "desert.hoodoo_a", 0.3 },
    { "original3.bones", 0.8, false }, { "desert.rock_pair_low", 0.8 }, { "pyrite.barrel", 1 }, { "original3.dry_grass", 1, false } },
  mine = { { "pyrite.crates_low", 0.9 }, { "pyrite.barrel", 1 }, { "desert.rock_shards", 0.8, false }, { "outskirt.drum_green", 0.9 },
    { "desert.rock_pair_low", 0.8 }, { "legends.trail_box", 0.8 }, { "desert.stone_b", 0.7 }, { "outskirt.wagon_wheel", 0.8, false } },
  green = { { "mt_battle.fern_cluster_a", 0.9, false }, { "relic_forest.rock_moss_a", 0.3 }, { "mt_battle.fern_cluster_b", 0.9, false },
    { "desert.rock_pair_low", 0.7 }, { "original3.fallen_log", 0.6 }, { "relic_forest.rock_moss_b", 0.3 }, { "original.reeds", 1, false } },
  salt = { { "pyrite.crate_stack_a", 0.6 }, { "outskirt.drum_green", 0.9 }, { "under.metal_box", 0.7 }, { "desert.rock_shards", 0.8, false },
    { "pyrite.barrel_group", 0.7 }, { "desert.stone_b", 0.7 }, { "under.pipe_section", 0.6, false } },
  vault = { { "desert.rock_blocks", 0.6 }, { "pyrite.crate_pair", 0.35 }, -- rpol1 { "desert.rock_shards", 0.8, false }, { "pyrite.barrel", 1 },
    { "original3.ruin_column", 0.6 }, { "desert.stone_b", 0.7 }, { "original3.bones", 0.8, false } },
  ice = { { "offroad1.snow_rock", 0.7 }, { "legends.crystal_cluster", 0.4 }, { "desert.rock_shards", 0.8, false }, { "offroad1.snow_rock", 0.5 },
    { "legends.trail_box", 0.8 }, { "desert.stone_c", 0.7 } }, -- rpol1: was outskirt.crate_weathered_a (a pale flat box)
}
-- the rubble rocks a STRENGTH template dresses its blocks with (StrengthLink34's own list is the desert's)
M.RUBBLE = { ice = "offroad1.snow_rock", green = "relic_forest.rock_moss_a" }
-- the cave mouth on the road and its cheeks
M.MOUTH = { ice = "road_rh2.cave_mouth_snow", desert = "road_pola.cave_mouth_sand", wet = "road_pola.cave_mouth_sand", -- roadhm2: R15 snow (was the red rock)
  green = "road_rh2.cave_mouth_moss", salt = "road_rh2.cave_mouth_salt" } -- roadhm2: R5's valley grass and R6's salt flats (the red rock did not fit)
M.CHEEK = { ice = { "offroad1.snow_rock", "offroad1.snow_rock" }, green = { "relic_forest.rock_moss_a", "relic_forest.rock_moss_b" } }

-- ---- geometry helpers (pure) -----------------------------------------------------------------------------------------
local function segDist(px, pz, a, b)
  local vx, vz = b[1] - a[1], b[2] - a[2]
  local l2 = vx * vx + vz * vz
  local t = l2 > 0 and max(0, min(1, ((px - a[1]) * vx + (pz - a[2]) * vz) / l2)) or 0
  local qx, qz = a[1] + vx * t, a[2] + vz * t
  return sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
end
local function inRect(r, x, z, pad) pad = pad or 0; return x >= r[1] - pad and x <= r[3] + pad and z >= r[2] - pad and z <= r[4] + pad end

-- the box a StrengthLink34 template stands in (kept open floor), local units
function M.siteBox(s)
  if s.kind == "raw" then local w = s.keepBox or s.window; return { w[1], w[2], w[3], w[4] } end
  local L = require("src.colosseum.plus.hm.StrengthLink34")
  local f, ox, oz = s.f or 0, s.x, s.z
  local b
  if s.kind == "pocket" then b = { -48, -96, 48, 64 }
  elseif s.kind == "fissure" then b = { -48, -96, 48, 104 }
  elseif s.kind == "ledge" then b = { -40, -60, 40, 104 }
  elseif s.kind == "chasm" then b = { -60, -116, 60, 116 } end
  return b and L.rbox(f, ox, oz, b) or { ox - 60, oz - 60, ox + 60, oz + 60 }
end

-- every box the room's floor must keep open (the porch, templates, finds, obstacles, people, entries, levels, doors)
function M.keeps(spec)
  local B = Sites.BOUNDS
  local K = { { -40, B.z1 - 70, 40, B.z1 + 10 } }
  local function box(x, z, r) if type(x) == "number" and type(z) == "number" then K[#K + 1] = { x - r, z - r, x + r, z + r } end end
  for _, s in ipairs(spec.sites or {}) do if not s.nokeep then K[#K + 1] = M.siteBox(s) end end -- (`nokeep`: a neck of rubble whose window must stay rock round it)
  for _, o in ipairs(spec.obstacles or {}) do
    if o.kind == "water" then -- (no keep box: its corners would open floor round the pool - the channel's own floor holds it)
    elseif o.kind == "gate" then box(o.x, o.z, (o.w or 40) / 2 + 2)
    elseif o.kind == "climb" then box(o.x, o.z + 8, (o.w or 30) / 2 + 10)
    else box(o.x, o.z, 22) end
  end
  for _, e in ipairs(spec.finds or {}) do box(e.x, e.z, 18) end
  for _, n in ipairs(spec.npcs or {}) do box(n.x, n.z, 22) end
  for _, e in ipairs(spec.entries2 or {}) do box(e[1], e[3], 24) end
  for _, d in ipairs(spec.doors2 or {}) do K[#K + 1] = { d.x - 20, d.z - 14, d.x + 20, d.z + 30 } end
  for _, l in ipairs(spec.levels or {}) do K[#K + 1] = { l[1] - 4, l[2] - 4, l[3] + 4, l[4] + 4 } end
  for _, lm in ipairs(spec.landmarks or {}) do box(lm[2], lm[3], 14) end
  return K
end

-- is (x, z) a free spot for a dressing piece: on the floor spec, out of every path's walk lane, every keep box, the porch
function M.freeSpot(spec, keeps, x, z, used)
  local Shape = require("src.colosseum.plus.polish.PolishShape")
  local B = Sites.BOUNDS
  if x < B.x0 + 14 or x > B.x1 - 14 or z < B.z0 + 14 or z > B.z1 - 50 then return false end
  if not Shape.inside(spec, x, z) then return false end
  for _, k in ipairs(keeps) do if inRect(k, x, z, 8) then return false end end
  for _, p in ipairs(spec.paths or {}) do
    local P = p.pts
    for i = 1, #P - 1 do if segDist(x, z, P[i], P[i + 1]) < (p.w or 40) * 0.5 - 10 then return false end end -- (the walk lane; the path's outer band takes dressing)
  end
  -- the walk between chambers: a spot within 0.55 of a chamber's radius from its centre stays open
  for _, c in ipairs(spec.chambers or {}) do if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < (c[3] * 0.45) ^ 2 then return false end end
  for _, u in ipairs(used or {}) do if (x - u[1]) ^ 2 + (z - u[2]) ^ 2 < 22 * 22 then return false end end
  for _, o in ipairs(spec.waters or {}) do if (x - o.x) ^ 2 + (z - o.z) ^ 2 < ((o.r or 24) + 8) ^ 2 then return false end end -- (never in a pool)
  return true
end

-- dressing clusters round the chambers' and nooks' rims (deterministic per room seed)
function M.dress(spec, shapeSpec, keeps)
  local kit = M.KITS[spec.look] or M.KITS.desert
  local out, used = {}, {}
  local k = (spec.seed or 1) * 9973 + 7
  local function rnd() k = (k * 1103515245 + 12345) % 2147483648; return k / 2147483648 end
  local n = 0
  local rings = {}
  for _, c in ipairs(spec.shape.chambers or {}) do rings[#rings + 1] = { c[1], c[2], c[3], 9 } end
  for _, c in ipairs(spec.shape.nooks or {}) do rings[#rings + 1] = { c[1], c[2], c[3], 3 } end
  -- the paths' outer bands: a piece every ~44 u, alternating sides
  for pi, p in ipairs(spec.shape.paths or {}) do
    local P = p.pts
    for i = 1, #P - 1 do
      local a0, b0 = P[i], P[i + 1]
      local dx, dz = b0[1] - a0[1], b0[2] - a0[2]
      local L = sqrt(dx * dx + dz * dz)
      if L > 1 and (p.w or 40) >= 54 then -- (a narrow way keeps its whole width: a piece in it cut a side room off)
        local nx, nz = -dz / L, dx / L
        for t = 22, L - 10, 44 do
          local side = ((floor(t / 44) + pi) % 2 == 0) and 1 or -1
          local off = (p.w or 40) * 0.5 - 6
          rings[#rings + 1] = { a0[1] + dx / L * t + nx * off * side, a0[2] + dz / L * t + nz * off * side, 0, 1, path = true }
        end
      end
    end
  end
  for ci, c in ipairs(rings) do
    local steps = c[4]
    for i = 0, steps - 1 do
      local ang = (i + rnd() * 0.6) / steps * math.pi * 2
      local rr = c[3] - 12 - rnd() * 10
      local x, z = c[1] + math.cos(ang) * rr, c[2] + math.sin(ang) * rr
      if c.path then x, z = c[1], c[2] end
      if M.freeSpot(shapeSpec, keeps, x, z, used) then
        n = n + 1
        local p = kit[(n + ci) % #kit + 1]
        used[#used + 1] = { x, z }
        out[#out + 1] = { id = ("rh1d_%s_%d"):format(spec._short, n), piece = p[1], x = floor(x + 0.5), y = 0, z = floor(z + 0.5),
          f = floor(rnd() * 360), scale = p[2] * (0.9 + rnd() * 0.25) }
        if p[3] == false then out[#out].solid = false; out[#out].coll = "none" end
      end
    end
  end
  M.stats.dressed = M.stats.dressed + #out
  return out
end

-- ---- one hidden room ------------------------------------------------------------------------------------------------
function M.buildRoom(c, id, spec, backEntry)
  local B = Sites.BOUNDS
  local donor = c.rooms[spec.donor]
  local dg = donor and type(donor.ground) == "table" and donor.ground or {}
  spec._short = id:gsub("^plus:", "")
  local g = {
    kind = "cave", x0 = B.x0, z0 = B.z0, x1 = B.x1, z1 = B.z1, wallH = dg.wallH or 80, seatProps = true,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    dress = deep(dg.dress) or { floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }, trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 } },
    clear = deep(dg.clear) or { 0.05, 0.04, 0.03 },
    walls = {}, blocks = {}, levels = deep(spec.levels) or {}, ramps = {},
    camCut = { h = 9, south = "split", pitch = 0.62 },
    -- the sculpted rock's camera rule (polish/PolishSculpt's frame rule) for the road caves' own framing camera (roadCam)
    sculpt = { pitch = 0.62, dist = 120 },
  }
  g.dress.plate = nil
  if spec.damp then g.dress.floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 56 } end -- (roaddress1: dark trodden rock, not dry sand, behind a waterfall)
  -- light: the donor's ambient + fill, our own lamps (the way in, the back chamber)
  local L0 = dg.light or {}
  local back = spec.shape.chambers[#spec.shape.chambers] or { 0, -140, 60 }
  g.light = { amb = deep(L0.amb) or { 0.44, 0.42, 0.4 }, inf = deep(L0.inf) or { { 0.2, 0.9, 0.3, 0.32, 0.3, 0.28 } },
    pts = { { 40, 14, B.z1 - 24, 1, 0.66, 0.34, k = { 1, 0.008, 0.0003 } }, { back[1] + 20, 18, back[2], 0.9, 0.62, 0.36, k = { 1, 0.007, 0.00025 } } } }
  if spec.look == "ice" then g.light.pts[2] = { back[1], 24, back[2], 0.55, 0.7, 0.95, k = { 1, 0.006, 0.0002 } } end
  if spec.damp then g.light.pts[#g.light.pts + 1] = { 0, 34, B.z1 - 6, 0.50, 0.72, 0.86, k = { 1, 0.005, 0.00012 } } end -- (roaddress1: the light that comes through the falling water)
  -- the ground's surfaces / rock skin from the donor (by reference); patches of them between the chambers
  local T = dg.terrain or {}
  g.terrain = { surfaces = deep(T.surfaces) or {}, lumps = {}, mouths = deep(spec.mouths) }
  local P = dg.polish or {}
  local skins = {}
  for name in pairs(g.terrain.surfaces) do skins[#skins + 1] = name end
  table.sort(skins)
  local patches = {}
  for i, ch in ipairs(spec.shape.chambers) do
    local s = skins[(i % max(1, #skins)) + 1]
    if s then patches[#patches + 1] = { x = ch[1] + 10, z = ch[2] - 8, r = floor(ch[3] * (spec.damp and 0.98 or 0.5)), s = s, tint = spec.damp and { 122, 112, 96 } or { 196, 184, 170 } } end -- (roaddress1: `damp` = a wet floor behind a waterfall)
  end
  local keeps = M.keeps(spec)
  local flats = {}
  local pools = {}
  for _, o in ipairs(spec.obstacles or {}) do if o.kind == "water" then pools[#pools + 1] = o end end
  for _, kb in ipairs(keeps) do
    local cx, cz, r = (kb[1] + kb[3]) / 2, (kb[2] + kb[4]) / 2, max(kb[3] - kb[1], kb[4] - kb[2]) / 2 + 6
    -- (a level pad never reaches under a pool: it would lift the floor over the water - its bed is the shore's)
    for _, o in ipairs(pools) do
      local d = sqrt((cx - o.x) ^ 2 + (cz - o.z) ^ 2) - (o.r or 24) - 6
      if d < r then r = d end
    end
    if r >= 10 then flats[#flats + 1] = { cx, cz, r } end
  end
  g.polish = { faces = deep(P.faces) or { inset = 5, peaks = 22, tint = { 200, 180, 160 } }, scree = deep(P.scree) or { n = 3, r = 7, h = 6 },
    relief = { seed = spec.seed or 1, noise = { amp = 2.2, scale = 30 }, mounds = {}, flat = flats }, patches = patches,
    -- no black void past the cut south wall at any zoom: the cave floor runs on into the dark, the rock tops carried out
    -- (polish/PolishHall's apron + rim, as the RIMEGLASS CAVERN)
    hall = { apron = { depth = 160, s = "floor", tint = { 112, 100, 88 } }, rim = { w = 120, s = "trim", tint = { 92, 82, 72 } } } }
  -- the organic floor (polish/PolishShape)
  local Shape = require("src.colosseum.plus.polish.PolishShape")
  local shapeSpec = { x0 = B.x0, z0 = B.z0, x1 = B.x1, z1 = B.z1, chambers = spec.shape.chambers, paths = spec.shape.paths, nooks = spec.shape.nooks,
    pillars = spec.shape.pillars, keep = keeps, waters = pools, jag = { amp = spec.shape.jag or 6, scale = 34 }, cell = 8, wallH = g.wallH, seed = spec.seed or 1, rough = 0.3, lip = { 0.3, 0.62 } }
  local out = Shape.cave(shapeSpec)
  Shape.apply(g, out)
  -- the room record
  local rec = {
    kind = "room", id = id, base = "M1_houseA_1F", title = spec.title, roadhm1 = true,
    entries = { { 0, 0, B.z1 - 35, 180 } },
    ground = g,
    doors = { { id = "rh1_out", x = 0, y = 0, z = B.z1 + 22, r = 10, to = { room = spec.road, entry = backEntry or 1 } } },
    zones = {}, obstacles = {}, props = {}, finds = {}, npcs = {},
    roadCam = { pitch = 0.62, dist = 120, yaw = 0 },
  }
  for _, e in ipairs(spec.entries2 or {}) do rec.entries[#rec.entries + 1] = deep(e) end
  for _, z in ipairs(spec.zones or {}) do local zz = deep(z); zz.y = zz.y or 0; zz.h = zz.h or 40; rec.zones[#rec.zones + 1] = zz end
  for _, o in ipairs(spec.obstacles or {}) do rec.obstacles[#rec.obstacles + 1] = deep(o) end
  for _, e in ipairs(spec.finds or {}) do rec.finds[#rec.finds + 1] = deep(e) end
  for _, n in ipairs(spec.npcs or {}) do rec.npcs[#rec.npcs + 1] = deep(n) end
  if spec.dark then rec.dark = deep(spec.dark) end
  -- a channel pool: its water is the channel's own band (an explicit outline, polish/PolishWater: a rounded box, `chan` =
  -- { half width, half length }), its bed carved under it with a soft shore (polish/PolishRelief `shore`)
  for _, o in ipairs(rec.obstacles) do
    if o.kind == "water" and o.chan then
      local hw, hl, cr = o.chan[1], o.chan[2], 10
      local pts = {}
      for q = 0, 3 do
        local sx, sz = (q == 0 or q == 3) and 1 or -1, (q < 2) and 1 or -1
        local cx, cz = sx * (hw - cr), sz * (hl - cr)
        local a0 = ({ 0, 90, 180, 270 })[q + 1]
        for k = 0, 4 do local a = math.rad(a0 + k * 22.5); pts[#pts + 1] = { cx + math.cos(a) * cr, cz + math.sin(a) * cr } end
      end
      o.r = math.max(o.r or 0, math.ceil(math.sqrt(hw * hw + hl * hl)) + 1)
      o.shape = { outline = pts, seed = spec.seed or 1 }
      local okW, PW = pcall(require, "src.colosseum.plus.polish.PolishWater")
      if okW then o.poly = PW.ring(o, 48, o.x, o.z) end
      local R = g.polish.relief
      R.shore = R.shore or {}
      R.shore[#R.shore + 1] = { water = o.id, band = 12, rise = 1.2, depth = 10, wav = 2, slope = 0.42, foamW = 3 }
    end
  end
  -- STRENGTH sites (hm/StrengthLink34's templates)
  local L = require("src.colosseum.plus.hm.StrengthLink34")
  rec.str34 = {}
  for _, s0 in ipairs(spec.sites or {}) do
    local s = deep(s0)
    s.room = id
    s.rock = s.rock or M.RUBBLE[spec.look]
    local add = L.expand(s)
    for _, b in ipairs(add.blocks) do b.str34 = s.id; g.blocks[#g.blocks + 1] = b end
    for _, l in ipairs(add.levels) do l.str34 = s.id; g.levels[#g.levels + 1] = l end
    for _, k in ipairs({ "obstacles", "finds", "props" }) do for _, e in ipairs(add[k]) do e.str34 = s.id; rec[k][#rec[k] + 1] = e end end
    -- (a boulder's cells stay level: a pad under each boulder, crevice and slot and along a boulder's run to its target)
    local RF = g.polish.relief.flat
    for _, e in ipairs(add.obstacles) do RF[#RF + 1] = { e.x, e.z, 20 } end
    local ax, az = L.approach(s)
    for _, e in ipairs(add.obstacles) do if e.kind == "boulder" then for t = 1, 3 do RF[#RF + 1] = { e.x + (ax - e.x) * t / 4, e.z + (az - e.z) * t / 4, 18 } end end end
    rec.str34[#rec.str34 + 1] = s
  end
  -- landmarks, the dressing, the way-out lanterns
  for i, lm in ipairs(spec.landmarks or {}) do
    rec.props[#rec.props + 1] = { id = ("rh1l_%s_%d"):format(spec._short, i), piece = lm[1], x = lm[2], y = 0, z = lm[3], f = lm[4] or 0, scale = lm[5] or 1, solid = lm.solid }
  end
  for _, p in ipairs(M.dress(spec, shapeSpec, keeps)) do rec.props[#rec.props + 1] = p end
  for i, d in ipairs(rec.doors) do
    rec.props[#rec.props + 1] = { id = "rh1_exit_lamp_a" .. i, piece = "original3.lantern_post", x = d.x - 30, y = 0, z = d.z - 16, f = 180, solid = false }
    rec.props[#rec.props + 1] = { id = "rh1_exit_lamp_b" .. i, piece = "original3.lantern_post", x = d.x + 30, y = 0, z = d.z - 16, f = 180, solid = false }
    rec.props[#rec.props + 1] = { id = "rh1_exit_barrel" .. i, piece = "lights.barrel_lantern", x = d.x + 46, y = 0, z = d.z - 32, f = 0, solid = false }
  end
  do -- a lantern in the back chamber, out of every puzzle's box
    local bx, bz = back[1] + 22, back[2] + floor(back[3] * 0.45)
    local clear = true
    for _, s0 in ipairs(spec.sites or {}) do if inRect(M.siteBox(s0), bx, bz, 6) then clear = false end end
    if clear then rec.props[#rec.props + 1] = { id = "rh1_back_lamp", piece = "lights.barrel_lantern", x = bx, y = 0, z = bz, f = 0, solid = false } end
  end
  M.stats.rooms = M.stats.rooms + 1
  return rec
end

-- ---- the road side ----------------------------------------------------------------------------------------------------
-- a gate's spot on its road -> x, z, s (s = +1: the road lies at +x of the mouth), face (the mouth's facing, toward the road)
function M.spot(road, g)
  local T = require("src.colosseum.plus.road.Terrain")
  local rx = T.curve(road.segment.curve or { { 0, 0 } })
  local x = rx(g.z) + g.off
  local s = (g.off < 0) and 1 or -1
  return floor(x + 0.5), g.z, s, (s > 0) and 90 or 270
end

local function decorOf(road)
  local seg = road.segment
  seg.decor = seg.decor or {}
  seg.decor.place = seg.decor.place or {}
  return seg.decor.place
end

function M.roadSide(c, g, look)
  local road = c.rooms[g.road]
  if not (road and type(road.segment) == "table") then return nil, "road " .. tostring(g.road) .. " not loaded" end
  local x, z, s, face = M.spot(road, g)
  road.obstacles = road.obstacles or {}
  road.doors = road.doors or {}
  local place = decorOf(road)
  local flag = M.gateFlag(g)
  local back
  if g.kind ~= "glint" then
    -- the way back out: an appended road entry in front of the mouth (legends/LegendEntries: a fixed number per key)
    local LE = require("src.colosseum.plus.legends.LegendEntries")
    -- (not reserved: a free number after every reserved slot and every earlier loader's - this link runs last)
    back = LE.add(road, g.road, "roadhm1:" .. g.id, { x + s * 56, 0, z + 12, 0 }) -- (facing along the road: the camera behind Wes stays out of the rock)
    local door = { id = "rh1_to_" .. g.id:gsub("^rh1_", ""), x = x, y = 0, z = z, r = 14, h = 4000, to = { room = g.room, entry = g.entry or 1 }, roadhm1 = g.id,
      noTour = true } -- roadhm2: a secret is never a road-tour highlight (scene/SceneTour; the R3 tunnel's arrival card read SNAGEM STASH)
    if g.kind == "crack" or g.kind == "drift" or g.kind == "tunnel" then door.when = { flag = flag } end
    road.doors[#road.doors + 1] = door
    -- the mouth (library model, by reference) + solid rock cheeks + the outcrop behind it
    local mouth = M.MOUTH[look] or "road_pola.cave_mouth"
    local ch = M.CHEEK[look] or { "desert.boulder_c", "desert.boulder_e" }
    place[#place + 1] = { mouth, x - s * 6, z, face, 1.0, solid = false, roadhm1 = g.id }
    place[#place + 1] = { ch[1], x - s * 30, z - 46, face + 20, 0.55, roadhm1 = g.id }
    place[#place + 1] = { ch[2], x - s * 30, z + 46, face - 30, 0.55, roadhm1 = g.id }
    place[#place + 1] = { look == "ice" and "offroad1.snow_rock" or "desert.rock_stack", x - s * 74, z + 6, face, 1.0, roadhm1 = g.id }
  end
  if g.kind == "crack" or g.kind == "tunnel" or g.kind == "glint" then
    local cx = (g.kind == "glint") and x or (x + s * 24)
    road.obstacles[#road.obstacles + 1] = { id = g.id, kind = "crack", x = cx, y = 0, z = z, f = face, flag = flag, when = { flag = flag, is = false },
      look = g.look, item = g.item, n = g.n, _legendSign = "roadhm1", _rh1 = true }
    -- the hint: chips knocked off the boulder, scuffed into the ground before it
    place[#place + 1] = { "desert.rock_shards", cx + s * 22, z + 16, face, 0.7, solid = false, roadhm1 = g.id }
    if g.kind == "glint" then place[#place + 1] = { "desert.rock_split", cx - s * 26, z - 14, face + 50, 0.55, roadhm1 = g.id } end
  elseif g.kind == "drift" then
    road.obstacles[#road.obstacles + 1] = { id = g.id, kind = "type", thing = "snow_pile", x = x + s * 26, y = 0, z = z, f = face, w = 34, d = 30, h = 20,
      flag = flag, lend = false, look = g.look, _legendSign = "roadhm1", _rh1 = true }
  elseif g.kind == "open" then
    -- a worn path that ends at the mouth: a line of set stones from the road's shoulder
    for i = 0, 3 do
      local px = x + s * (70 + i * 44)
      place[#place + 1] = { (i % 2 == 0) and "desert.stone_a" or "desert.stone_b", px, z + ((i % 2 == 0) and 22 or -22), face + i * 37, 0.45, solid = false, roadhm1 = g.id }
    end
  end
  M.stats.gates = M.stats.gates + 1
  return back, x, z, s
end

-- ---- PlusContent.load ----------------------------------------------------------------------------------------------
function M.apply(c)
  local Content = require("src.colosseum.plus.PlusContent")
  local backs = {}
  local looks = {}
  for id, spec in pairs(Sites.ROOMS) do looks[id] = spec.look end
  for _, g in ipairs(Sites.GATES) do
    local ok, back = pcall(M.roadSide, c, g, looks[g.room] or "desert")
    if not ok then c.errors[#c.errors + 1] = ("roadhm1 gate %s: %s"):format(g.id, tostring(back)); M.stats.errors = M.stats.errors + 1
    elseif back then backs[g.id] = back end
  end
  local ids = {}
  for id in pairs(Sites.ROOMS) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local spec = Sites.ROOMS[id]
    if c.rooms[id] then c.errors[#c.errors + 1] = "roadhm1: room " .. id .. " defined twice"
    elseif not c.rooms[spec.road] or not (c.encounters and c.text and c.text.en and c.text.en.roadhm1) then
      c.warnings[#c.warnings + 1] = "roadhm1: " .. id .. " skipped (its road / the roadhm1 data is not loaded)" -- (a partial content: tests' own manifests)
    else
      local ok, rec = pcall(M.buildRoom, c, id, spec, backs[spec.gate])
      if not ok then c.errors[#c.errors + 1] = ("roadhm1 room %s: %s"):format(id, tostring(rec)); M.stats.errors = M.stats.errors + 1
      else
        -- a second way out (R9's stash: the tunnel to R3)
        for _, d2 in ipairs(spec.doors2 or {}) do
          rec.doors[#rec.doors + 1] = { id = d2.id, x = d2.x, y = d2.y or 0, z = d2.z, r = d2.r or 12, to = { room = nil, entry = backs[d2.gate] or 1 },
            when = d2.when }
          for _, g in ipairs(Sites.GATES) do if g.id == d2.gate then rec.doors[#rec.doors].to.room = g.road end end
        end
        local v = Content.validate(rec, "roadhm1:" .. id)
        for _, e in ipairs(v.errors) do c.errors[#c.errors + 1] = e end
        if #v.errors == 0 then
          rec._file = "road/RoadHm1Sites.lua#" .. id
          c.rooms[id] = rec
          pcall(function() require("src.colosseum.plus.polish.PolishEdge").apply(rec) end)
        end
      end
    end
  end
  return M.stats
end

-- ---- the field (PlusField's "-- roadhm1" line) ----------------------------------------------------------------------
-- an unbroken road crack / an unmelted drift keeps Wes out of its circle (on a road its collider does not reach the road's
-- own collision): pushed back to its rim, on foot or on the bike
M.BLOCK_R = 15
function M.tick(session, f, dt)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if not (rs and rs.f == f and f and f.player) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f) then return end
  local ride = rs.mode == "ride"
  for _, o in ipairs(hs.list or {}) do
    if o.def and o.def._rh1 and o.alive and not o.solved then
      local x, z
      if ride then x, z = rs.x, rs.z else x, z = f.player.x, f.player.z end
      if x and z then
        local dx, dz = x - o.x, z - o.z
        local d2 = dx * dx + dz * dz
        local R = M.BLOCK_R
        if d2 < R * R then
          local d = sqrt(d2)
          if d < 0.01 then dx, dz, d = 1, 0, 1 end
          local nx, nz = o.x + dx / d * R, o.z + dz / d * R
          if ride then rs.x, rs.z = nx, nz; rs.v = 0 else f.player.x, f.player.z = nx, nz end
          M.stats.pushed = M.stats.pushed + 1
        end
      end
    end
  end
end

-- ---- the survey (pure: tests) ----------------------------------------------------------------------------------------
-- store: { flag(k) } -> { total, found, roads = { { road, title, found, total, hms = { names } } } }
function M.survey(store)
  local out = { total = 0, found = 0, roads = {} }
  local by = {}
  for _, r in ipairs(Sites.ROAD_ORDER) do local row = { road = r, title = Sites.ROAD_TITLE[r] or r, found = 0, total = 0, hms = {} }; by[r] = row; out.roads[#out.roads + 1] = row end
  for _, s in ipairs(Sites.SITES) do
    local row = by[s.road]
    if row then
      row.total = row.total + 1; out.total = out.total + 1
      local ok, v = pcall(store.flag, store, s.done)
      if ok and v then row.found = row.found + 1; out.found = out.found + 1; row.hms[#row.hms + 1] = s.hm or s.type or "?" end
    end
  end
  return out
end

M.HM_NAME = { rock_smash = "SMASH", strength = "STRENGTH", flash = "FLASH", surf = "SURF", rock_climb = "CLIMB", FIRE = "FIRE", ELECTRIC = "ELECTRIC" }
function M.lines(store, text)
  local sv = M.survey(store)
  local L = {}
  local tf = text and text("secrets_total") or "Found {n} of {t}"
  L[#L + 1] = { kind = "head", text = (text and text("secrets_title") or "ROAD SECRETS") .. "   " .. tf:gsub("{n}", tostring(sv.found)):gsub("{t}", tostring(sv.total)) }
  if sv.found == 0 then L[#L + 1] = { kind = "note", text = text and text("secrets_none") or "None found yet." } end
  for _, r in ipairs(sv.roads) do
    local names = {}
    local seen = {}
    for _, h in ipairs(r.hms) do local nm = M.HM_NAME[h] or h; if not seen[nm] then seen[nm] = true; names[#names + 1] = nm end end
    L[#L + 1] = { kind = "road", on = r.found > 0, done = r.found == r.total, head = ("%s  %d/%d"):format(Sites.ROAD_SHORT[r.road] or r.title, r.found, r.total), names = names,
      text = ("%s  %d/%d%s"):format(Sites.ROAD_SHORT[r.road] or r.title, r.found, r.total, #names > 0 and ("  " .. table.concat(names, " ")) or "") }
  end
  return L, sv
end

-- the LORE tab (PlusJournal.draw's "-- roadhm1" line) -> true = drawn
function M.drawJournal(session, f, ui, a, th)
  if not (session and ui) then return false end
  local c = session.watcher and session.watcher.content
  local function text(k)
    local ns = c and c.text and c.text.en and c.text.en.roadhm1
    local s = ns and ns[k]
    if type(s) == "table" then s = table.concat(s, " ") end
    return s
  end
  local lines = M.lines(session.store, text)
  local GREEN, DIM, GOLD, WHITE = { 0.12, 0.94, 0, a }, { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }, { 1, 1, 1, a }
  local y = 150
  for _, l in ipairs(lines) do
    if l.kind == "head" then ui:text(1, l.text, 42, y, { color = GREEN }); y = y + th + 8
    elseif l.kind == "note" then
      for _, s in ipairs(ui:wrap(1, l.text, 560) or { l.text }) do ui:text(1, s, 42, y, { color = DIM }); y = y + th + 2 end
      y = y + 6
    else
      -- (the names that fit the panel's 560 px; the rest as "+n")
      local t = (l.on and "* " or "- ") .. l.text
      if l.names and ui.textWidth and ui:textWidth(1, t) > 560 then
        local n = #l.names
        repeat
          n = n - 1
          t = (l.on and "* " or "- ") .. l.head .. "  " .. table.concat(l.names, " ", 1, math.max(1, n)) .. " +" .. (#l.names - math.max(1, n))
        until n <= 1 or ui:textWidth(1, t) <= 560
      end
      ui:text(1, t, 42, y, { color = l.done and GOLD or (l.on and WHITE or DIM) })
      y = y + th + 5
    end
    if y > 424 then break end
  end
  ui:text(1, "Left/Right tab   B back", 42, 440, { color = DIM })
  return true
end

return M
