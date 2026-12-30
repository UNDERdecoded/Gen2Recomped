-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 1: the RECOVERY CELLS' dressing (chapter E2, COLOSSEUM_PLUS.md 3.5 / 9 #11).
--
-- Eight compact rooms that must read DENSE to the disc's standard - props clustered at the walls, light pools, wear on
-- the floor, dust in the air - without eight hand-placed lists of fifty crates. A cell room's file places what MATTERS
-- (walls, the cage block, the puzzle, the people, the lamps that light them, the key props) and adds
--
--   cellKit = { theme = "under" | "pyrite" | "cipher" | "agate" | "quarry" | "scrap" | "realgam", seed = n,
--               keep = { { x0, z0, x1, z1 }, ... }?,   -- lanes / spots kept clear (beside the automatic ones)
--               every = 34?, depth = 16?, lamps = 90? }
--
-- CellKit.apply(c) (PlusContent.load, one "-- postgame1" line) then, once per room, deterministically (seeded):
--   * CLUSTERS of the theme's disc pieces BY REFERENCE (2-3 pieces jittered, varied scale / facing) along the hall's
--     WEST, EAST and NORTH walls and the inner wall masses' faces - never along the SOUTH wall (the camera's side: the
--     south-open rule), never within reach of a door, an NPC, a trigger, an obstacle, a legendShow or a `keep` box;
--   * WALL LAMPS (tube lights / sconces on the side walls, lanterns on the floor) every `lamps` u with a LIGHT POOL each
--     (legends/LegendLife `look.pools`) and a warm point light added to the room's light list (at most 10 in all);
--   * GROUND WEAR (`look.decals`: blots / pebbles / oil / cracks) and DUST motes (`look.dust`) if the room has none.
-- Everything it writes is a reference to the player's own cache (catalog piece ids) or original numbers; nothing of the
-- disc is copied. Pure on the content tables (tests: colosseum_postgame1_test).

local M = {}
M.stats = { rooms = 0, props = 0, lamps = 0 }

M.THEMES = {
  under = { { "under.crate_stack", 0.8 }, { "under.barrels_pair", 1.0 }, { "under.barrel", 1.0 }, { "under.metal_box", 1.0 },
    { "under.crate_pair", 1.0 }, { "furnish.under_drums", 1.0 }, { "interiors.locker", 0.9 }, { "under.crates_barrels", 0.7 } },
  pyrite = { { "pyrite.crate_stack_a", 0.8 }, { "pyrite.barrel_group", 0.9 }, { "pyrite.crates_low", 1.0 }, { "pyrite.barrel_lying", 1.0 },
    { "pyrite.crate_pair", 0.8 }, { "pyrite.barrel", 1.0 }, { "pyrite.crates_red_teal", 0.8 }, { "interiors.crate_stack_small", 0.9 } },
  cipher = { { "cipher_lab.metal_crates", 0.8 }, { "cipher_lab.steel_cylinders", 0.8 }, { "cipher_lab.metal_crate", 0.9 },
    { "cipher_lab.duct_block", 0.6 }, { "interiors.locker", 0.9 }, { "cipher_lab.steel_cylinder", 1.0 }, { "under.metal_box", 1.0 } },
  agate = { { "interiors.barrel_crate", 1.0 }, { "interiors.crate_stack_small", 0.9 }, { "pyrite.barrel", 1.0 }, { "furnish.agate_wall_shelf", 1.0 },
    { "interiors.barrels_crate", 1.0 }, { "relic_forest.root_curl", 0.6 }, { "pyrite.barrel_lying", 0.9 }, { "interiors.crate_pair_dark", 1.0 } },
  quarry = { { "pyrite.crates_low", 1.0 }, { "pyrite.barrel_group", 0.9 }, { "desert.rock_pair_low", 0.6 }, { "desert.stone_a", 1.0 },
    { "outskirt.crate_weathered_a", 1.0 }, { "outskirt.drums_green_pair", 1.0 }, { "pyrite.barrel_lying_box", 0.9 }, { "desert.rock_shards", 0.7 } },
  scrap = { { "snagem.scrap_block", 0.7 }, { "snagem.scrap_plate", 0.9 }, { "original2.scrap_pile", 0.6 }, { "outskirt.drums_green_pair", 1.0 },
    { "outskirt.crate_weathered_b", 1.0 }, { "outskirt.wagon_wheel", 0.9 }, { "outskirt.rust_block", 0.8 }, { "furnish.junk_heap", 0.8 } },
  realgam = { { "cipher_lab.metal_crates", 0.8 }, { "realgam.planter_box", 0.8 }, { "cipher_lab.steel_cylinders", 0.8 }, { "interiors.locker", 0.9 },
    { "realgam2.urn_lamp", 0.8 }, { "cipher_lab.metal_crate", 0.9 }, { "under.metal_box", 1.0 } },
}
M.LAMP = { wall = "lights.tube_light_b", floor = "lights.barrel_lantern" }
M.WARM = { 0.85, 0.66, 0.42 }

-- a small deterministic generator (an LCG, so tests and every run see the same room)
local function rng(seed)
  local s = (math.floor(tonumber(seed) or 1) % 2147483646) + 1
  return function()
    s = (s * 16807) % 2147483647
    return s / 2147483647
  end
end

-- the spots nothing may be put near: doors, NPCs, triggers, obstacles, the captive, keep boxes, the entries
function M.blocked(room)
  local out = {}
  local function pt(x, z, r) if type(x) == "number" and type(z) == "number" then out[#out + 1] = { x - r, z - r, x + r, z + r } end end
  for _, d in ipairs(room.doors or {}) do pt(d.x, d.z, 40) end
  for _, n in ipairs(room.npcs or {}) do pt(n.x, n.z, 30) end
  for _, t in ipairs(room.triggers or {}) do
    local w, d = (t.w or 10) / 2 + 20, (t.d or 10) / 2 + 20
    out[#out + 1] = { t.x - w, t.z - d, t.x + w, t.z + d }
  end
  for _, o in ipairs(room.obstacles or {}) do
    local w, d = (o.w or 20) / 2 + 22, (o.d or 20) / 2 + 22
    out[#out + 1] = { o.x - w, o.z - d, o.x + w, o.z + d }
  end
  for _, p in ipairs(room.props or {}) do if not p._cellKit then pt(p.x, p.z, 14) end end
  if room.legendShow then pt(room.legendShow.x, room.legendShow.z, 26) end
  for _, e in ipairs(room.entries or {}) do pt(e[1], e[3], 36) end
  for _, k in ipairs(room.cellKit and room.cellKit.keep or {}) do out[#out + 1] = { k[1], k[2], k[3], k[4] } end
  return out
end
local function free(x, z, boxes, r)
  for _, b in ipairs(boxes) do
    if x + r > b[1] and x - r < b[3] and z + r > b[2] and z - r < b[4] then return false end
  end
  return true
end

-- the wall runs to dress: { ax, az, bx, bz, nx, nz } (a segment and the inward normal)
function M.runs(g)
  local runs = {
    { g.x0, g.z0, g.x1, g.z0, 0, 1 },   -- north wall (inward = +z)
    { g.x0, g.z0, g.x0, g.z1, 1, 0 },   -- west wall
    { g.x1, g.z0, g.x1, g.z1, -1, 0 },  -- east wall
  }
  for _, w in ipairs(g.walls or {}) do
    local x0, z0, x1, z1, h = w[1], w[2], w[3], w[4], w[5] or 0
    if h >= 30 and (x1 - x0) >= 30 then
      runs[#runs + 1] = { x0, z1, x1, z1, 0, 1 } -- a tall mass's south face (inside the room)
    end
  end
  return runs
end

function M.dress(room)
  local ck = room.cellKit
  local g = room.ground
  if type(ck) ~= "table" or type(g) ~= "table" or room._cellKitDone then return 0 end
  room._cellKitDone = true
  local theme = M.THEMES[ck.theme or "under"] or M.THEMES.under
  if type(ck.pieces) == "table" and #ck.pieces > 0 then theme = ck.pieces end -- polishC: a cell's own clusters (the quarry / shack themes' 60 u crates read as blank boxes)
  local R = rng(ck.seed or 7)
  room.props = room.props or {}
  local boxes = M.blocked(room)
  local every, depth = ck.every or 34, ck.depth or 15
  local southLimit = g.z1 - (ck.southClear or 70) -- the camera's side stays clear
  local n, lamps = 0, 0
  local placed = {}
  local runs = type(ck.runs) == "table" and ck.runs or M.runs(g) -- an irregular room hands its own rock foot line (axis runs, inward normals)
  for ri, run in ipairs(runs) do
    local ax, az, bx, bz, nx, nz = run[1], run[2], run[3], run[4], run[5], run[6]
    local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local steps = math.floor(len / every)
    local short = steps < 2 -- a short run of an irregular foot line: one cluster at its middle
    for s = 1, short and 1 or (steps - 1) do
      local t = short and (0.5 + (R() - 0.5) * 0.2) or ((s + (R() - 0.5) * 0.4) / steps)
      local wx, wz = ax + (bx - ax) * t, az + (bz - az) * t
      local x, z = wx + nx * depth, wz + nz * depth
      if z < southLimit and free(x, z, boxes, 16) and free(x, z, placed, 10) then
        local k = 2 + math.floor(R() * 2)
        for j = 1, k do
          local pc = theme[1 + math.floor(R() * #theme)]
          local jx = x + (R() - 0.5) * 14 * math.abs(nz) + nx * (R() - 0.5) * 6
          local jz = z + (R() - 0.5) * 14 * math.abs(nx) + nz * (R() - 0.5) * 6
          n = n + 1
          room.props[#room.props + 1] = { id = ("ck_%d_%d_%d"):format(ri, s, j), piece = pc[1], x = math.floor(jx * 10 + 0.5) / 10, y = 0,
            z = math.floor(jz * 10 + 0.5) / 10, f = math.floor(R() * 360), scale = math.floor(pc[2] * (0.8 + R() * 0.35) * 100 + 0.5) / 100,
            solid = j == 1, _cellKit = true }
        end
        placed[#placed + 1] = { x - 16, z - 16, x + 16, z + 16 }
      end
    end
  end
  -- ISLANDS: stacked clusters out on the floor (pallets / crate stacks / drums), so the middle of the room is not a flat
  -- empty expanse - only where nothing above forbids it, never on the camera's side
  local cx, cw = (g.x0 + g.x1) / 2, (g.x1 - g.x0) / 2
  for ii, sp in ipairs(ck.islands or { { -0.6, 0.62 }, { 0.6, 0.55 }, { -0.62, -0.38 }, { 0.62, -0.32 } }) do
    local x = cx + sp[1] * cw
    local z = g.z0 + (g.z1 - g.z0) * (0.5 + sp[2] * 0.5) - 10
    if z < southLimit and free(x, z, boxes, 22) and free(x, z, placed, 18) then
      for j = 1, 3 + math.floor(R() * 2) do
        local pc = theme[1 + math.floor(R() * #theme)]
        n = n + 1
        room.props[#room.props + 1] = { id = ("ck_isle_%d_%d"):format(ii, j), piece = pc[1], x = math.floor((x + (R() - 0.5) * 22) * 10 + 0.5) / 10, y = 0,
          z = math.floor((z + (R() - 0.5) * 18) * 10 + 0.5) / 10, f = math.floor(R() * 360), scale = math.floor(pc[2] * (0.85 + R() * 0.3) * 100 + 0.5) / 100,
          solid = j == 1, _cellKit = true }
      end
      placed[#placed + 1] = { x - 24, z - 24, x + 24, z + 24 }
    end
  end
  -- wall lamps on the side walls + their light pools
  room.look = room.look or {}
  room.look.pools = room.look.pools or {}
  local lights = g.light and g.light.pts
  local lampEvery = ck.lamps or 90
  local lampAt = {}
  if type(ck.runs) == "table" then
    -- an irregular room: lamps on its side runs (x = the rock foot), every `lamps` u along z
    for ri2, r in ipairs(ck.runs) do
      if r[5] ~= 0 and r[1] == r[3] and ri2 % 4 < 2 then -- every other strip on each side
        local za, zb = math.min(r[2], r[4]), math.max(r[2], r[4])
        local z = za + 20
        while z < zb - 10 do lampAt[#lampAt + 1] = { r[1] - r[5] * 2, z, r[5] > 0 and 90 or 270 }; z = z + lampEvery end
      end
    end
  else
    for _, side in ipairs({ { g.x0 + 2, 90 }, { g.x1 - 2, 270 } }) do
      local z = g.z0 + 50
      while z < g.z1 - 60 do lampAt[#lampAt + 1] = { side[1], z, side[2] }; z = z + lampEvery end
    end
  end
  for _, side0 in ipairs(lampAt) do
    local side, z = { side0[1], side0[3] }, side0[2]
    do
      if z < g.z1 - 60 and free(side[1], z, boxes, 6) then
        lamps = lamps + 1
        room.props[#room.props + 1] = { id = ("ck_lamp_%d"):format(lamps), piece = M.LAMP.wall, x = side[1], y = 48, z = z, f = side[2], solid = false, _cellKit = true }
        local px = side[1] + (side[2] == 90 and 22 or -22)
        room.look.pools[#room.look.pools + 1] = { px, z, 30, c = { 1.0, 0.82, 0.55 }, a = 0.26 }
        if lights and #lights < 10 then lights[#lights + 1] = { px, 40, z, M.WARM[1], M.WARM[2], M.WARM[3] } end
      end
    end
  end
  if type(ck.swap) == "table" then -- cpmap5 (polish/RoomLook5): a strewn piece of several disc draws -> one of ours of the same use (same spot, same id)
    for _, p in ipairs(room.props) do local s = p._cellKit and ck.swap[p.piece]; if s then p.piece, p.scale = s[1], s[2] end end
  end
  -- ground wear + dust (only if the room brought none)
  if not room.look.decals then
    local d = {}
    local kinds = { "blot", "pebbles", "oil", "cracks" }
    for i = 1, 16 do
      local x = g.x0 + 20 + R() * (g.x1 - g.x0 - 40)
      local z = g.z0 + 20 + R() * (g.z1 - g.z0 - 40)
      local kind = kinds[1 + math.floor(R() * #kinds)]
      d[#d + 1] = { math.floor(x), math.floor(z), 8 + math.floor(R() * 20), 7 + math.floor(R() * 16), math.floor(R() * 360), kind = kind,
        c = kind == "oil" and { 24, 22, 22 } or { 60, 46, 34 }, a = 0.22 + math.floor(R() * 20) / 100 }
    end
    room.look.decals = d
  end
  if not room.look.dust then
    room.look.dust = { rate = 8, x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1, h = 26, c = { 1.0, 0.86, 0.62 }, a = 0.34, wind = 2 }
  end
  M.stats.rooms = M.stats.rooms + 1
  M.stats.props = M.stats.props + n
  M.stats.lamps = M.stats.lamps + lamps
  return n
end

-- the cells reached from a ROAD: a quest's `cellMarks` list, each a legends/LegendRoad roadMark of its own (that module
-- takes one mark per quest; a stand-in quest per cell, id "<quest>c<n>", carries it - and keys its way-back entry)
M.MARK_KEYS = { ["plus:road_r5"] = { "e2c3:to_e2_rootcellar", "e2c4:to_e2_quarry" }, ["plus:road_r1"] = { "e2c7:to_e2_shack" }, ["plus:road_r2"] = { "e2c6:to_e2_depot" } }
-- legends/LegendEntries' reserved order (one "-- postgame1" line there): the cells' keys AT THE END of each road's list
function M.reserve(R)
  if type(R) ~= "table" then return end
  for road, keys in pairs(M.MARK_KEYS) do
    R[road] = R[road] or {}
    for _, k in ipairs(keys) do
      local have = false
      for _, x in ipairs(R[road]) do if x == k then have = true end end
      if not have then R[road][#R[road] + 1] = k end
    end
  end
end
M.statsMarks = { applied = 0, why = {} }
function M.applyMarks(c)
  local okL, LR = pcall(require, "src.colosseum.plus.legends.LegendRoad")
  if not okL then return 0 end
  local n = 0
  for id, q in pairs(c and c.quests or {}) do
    for _, mk in ipairs(type(q.cellMarks) == "table" and q.cellMarks or {}) do
      local ok, why = LR.applyOne(c, { id = id .. "c" .. tostring(mk.cell), roadMark = mk })
      if ok then n = n + 1 else M.statsMarks.why[id .. "c" .. tostring(mk.cell)] = why end
    end
  end
  M.statsMarks.applied = M.statsMarks.applied + n
  return n
end

function M.apply(c)
  local n = 0
  pcall(function() require("src.colosseum.plus.postgame.E3Shape").apply(c) end) -- postgame2: E3's organic wings first (pgShape)
  for _, r in pairs(c and c.rooms or {}) do if type(r) == "table" and r.cellKit then n = n + M.dress(r) end end
  pcall(M.applyMarks, c)
  for _, m in ipairs({ "PgEdge3", "E4Link", "E12Link", "E15Link", "E16Link", "E14Side", "R13Road" }) do local ok, e = pcall(function() return require("src.colosseum.plus.umbral." .. m).apply(c) end); if not ok and c and c.errors then c.errors[#c.errors + 1] = "postgame3 " .. m .. ": " .. tostring(e) end end -- postgame3: the dug rooms' ground (umbral/PgEdge3), E4's caldera joined (umbral/E4Link) -- postgame7: E14's side quests' SCORCH WASH shaped (umbral/E14Side)
  return n
end

return M
