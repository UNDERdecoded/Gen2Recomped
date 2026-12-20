-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 1: ORGANIC ROOM SHAPES for the deep lava cavern (user request 2026-12-18: "we need more rooms
-- like the pyrite caves - a lot of the new rooms are just square boxes"). A room's `shape` record describes where Wes CAN
-- walk - winding passages (polylines with a width that may change along them), round chambers / nooks (discs), open
-- rects - and this module turns everything else inside the room's ground into:
--   * fill = "lava": MAGMA LAKES (fx.lava rects, blocked; TownTerrain's sink / banks / cliffs make them read as lava
--     sunk below rock banks), with rock crags standing out of them along the banks;
--   * fill = "rock": ROCK MASSES (LegendLook rocks in the room's own disc rock, blocked): TALL on the far (north) side of a
--     passage, LOW on the camera side (south) so nothing tall stands between the north camera and Wes (south-open rule).
-- Each passage may carry its own fill (a passage between rock walls that opens onto a lava lake). The collision follows
-- the shape: the blocked cells are merged into rects (ground.blocks). Doors and entries always keep a clear disc.
-- Applied at content load (plus/lava/LavaLink, before any other pass reads the room). Pure (the tests run it).
--   shape = { cell = 10, fill = "lava" | "rock", paths = { { pts = { { x, z }, ... }, w = u | { w1, w2, ... } } },
--             discs = { { x, z, r } }, open = { { x0, z0, x1, z1 } }, region = { x0, z0, x1, z1 }?,
--             rockY = { { x0, z0, x1, z1, y } }?  -- where rock stands on a raised level
--             tall = u?, low = u?, every = n? }
-- Original code, no disc data.

local M = {}
M.stats = { applied = 0, cells = 0, blocked = 0, rects = 0, rocks = 0, lava = 0 }
local sqrt, floor, min, max, abs = math.sqrt, math.floor, math.min, math.max, math.abs

local function hash(i, j, s) local n = math.sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end

-- distance from (x, z) to a segment and the segment parameter
local function segDist(x, z, ax, az, bx, bz)
  local dx, dz = bx - ax, bz - az
  local L2 = dx * dx + dz * dz
  local t = L2 > 0 and max(0, min(1, ((x - ax) * dx + (z - az) * dz) / L2)) or 0
  local px, pz = ax + dx * t, az + dz * t
  return sqrt((x - px) ^ 2 + (z - pz) ^ 2), t
end
M.segDist = segDist
-- is (x, z) inside a passage? (half the width at that point of the polyline; w may be a list per point)
function M.inPath(p, x, z)
  local pts = p.pts or {}
  for i = 1, #pts - 1 do
    local d, t = segDist(x, z, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2])
    local w = p.w
    if type(w) == "table" then w = (w[i] or w[#w]) + ((w[i + 1] or w[#w]) - (w[i] or w[#w])) * t end
    -- a gentle wobble on the edge so no wall runs straight
    local wob = 1 + 0.12 * math.sin((x + z) * 0.045 + i) + 0.06 * math.sin(x * 0.11 - z * 0.07)
    if d <= (w or 40) * 0.5 * wob then return true end
  end
  return false
end
function M.free(shape, x, z)
  for _, d in ipairs(shape.discs or {}) do
    local wob = 1 + 0.1 * math.sin(math.atan2(z - d[2], x - d[1]) * 5 + d[1])
    if (x - d[1]) ^ 2 + (z - d[2]) ^ 2 <= (d[3] * wob) ^ 2 then return true end
  end
  for _, r in ipairs(shape.open or {}) do if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then return true end end
  for _, p in ipairs(shape.paths or {}) do if M.inPath(p, x, z) then return true end end
  return false
end
-- the fill at a blocked cell: the nearest passage's own fill (or the shape's)
function M.fillAt(shape, x, z)
  local best, bf = math.huge, nil
  for _, p in ipairs(shape.paths or {}) do
    if p.fill then
      local pts = p.pts
      for i = 1, #pts - 1 do local d = segDist(x, z, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]); if d < best then best, bf = d, p.fill end end
    end
  end
  for _, r in ipairs(shape.fillRects or {}) do if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then return r.fill end end
  if bf and best < (shape.fillReach or 90) then return bf end
  return shape.fill or "lava"
end

-- the grid: blocked[j][i] = "lava" | "rock" | nil (free)
function M.grid(shape, g)
  local C = shape.cell or 10
  local R = shape.region or { g.x0, g.z0, g.x1, g.z1 }
  local nx, nz = math.ceil((R[3] - R[1]) / C), math.ceil((R[4] - R[2]) / C)
  local G = { x0 = R[1], z0 = R[2], C = C, nx = nx, nz = nz, cells = {} }
  for j = 0, nz - 1 do
    local row = {}
    for i = 0, nx - 1 do
      local x, z = R[1] + (i + 0.5) * C, R[2] + (j + 0.5) * C
      if not M.free(shape, x, z) then row[i] = M.fillAt(shape, x, z) end
    end
    G.cells[j] = row
  end
  -- rock cells: "rockT" (free ground to the SOUTH within reach: a cliff behind the path) or "rockL" (the camera side)
  local reach = math.ceil((shape.reach or 60) / C)
  for j = 0, nz - 1 do
    for i = 0, nx - 1 do
      if G.cells[j][i] == "rock" then
        local s, n = false, false
        for k = 1, reach do
          if j + k < nz and G.cells[j + k][i] == nil then s = true end
          if j - k >= 0 and G.cells[j - k][i] == nil then n = true end
        end
        G.cells[j][i] = (s and not n) and "rockT" or "rockL"
      end
    end
  end
  return G
end
-- merge the blocked cells of one fill into rects: row runs, then equal runs stacked
function M.rects(G, fill)
  local out, open = {}, {}
  for j = 0, G.nz - 1 do
    local runs, i = {}, 0
    while i < G.nx do
      if G.cells[j][i] == fill then
        local a = i
        while i < G.nx and G.cells[j][i] == fill do i = i + 1 end
        runs[#runs + 1] = { a, i - 1 }
      else i = i + 1 end
    end
    local nextOpen = {}
    for _, r in ipairs(runs) do
      local key = r[1] .. ":" .. r[2]
      local o = open[key]
      if o then o[4] = j; nextOpen[key] = o else local n = { r[1], j, r[2], j }; out[#out + 1] = n; nextOpen[key] = n end
    end
    open = nextOpen
  end
  local rects = {}
  for _, o in ipairs(out) do
    rects[#rects + 1] = { G.x0 + o[1] * G.C, G.z0 + o[2] * G.C, G.x0 + (o[3] + 1) * G.C, G.z0 + (o[4] + 1) * G.C }
  end
  return rects
end
-- the rock dressing: on "rock" cells (every n-th, jittered); tall where free ground lies to the SOUTH of the cell (a
-- wall seen from the camera behind Wes), low where it lies to the north (the camera side); interior cells mid-high
local function freeAt(G, i, j) return j >= 0 and j < G.nz and i >= 0 and i < G.nx and G.cells[j][i] == nil end
function M.rocks(G, shape)
  local out = {}
  local every = shape.every or 2
  local tall, low = shape.tall or 70, shape.low or 18
  for j = 0, G.nz - 1 do
    for i = 0, G.nx - 1 do
      local cl = G.cells[j][i]
      local edge0 = freeAt(G, i + 1, j) or freeAt(G, i - 1, j) or freeAt(G, i, j + 1) or freeAt(G, i, j - 1) or freeAt(G, i + 1, j + 1) or freeAt(G, i - 1, j - 1)
      if (cl == "rockT" or cl == "rockL") and edge0 and hash(i, j, 21) < 1 / every then
        local x, z = G.x0 + (i + 0.5) * G.C, G.z0 + (j + 0.5) * G.C
        -- broken rock along the shelf's edge: boulders leaning on the cliff (tall side) / a low rubble lip (camera side)
        local base = M.levelH(shape, cl, x, z)
        local h = (cl == "rockT") and (14 + hash(i, j, 5) * 26) or (6 + hash(i, j, 3) * 8)
        local r = G.C * (0.7 + hash(i, j, 9) * 0.7)
        local y = (cl == "rockT") and (base - h * 0.55) or (base - 2)
        out[#out + 1] = { x + (hash(i, j, 1) - 0.5) * G.C, z + (hash(i, j, 2) - 0.5) * G.C, r, h, lean = (hash(i, j, 4) - 0.5) * 0.3, y = y }
      end
    end
  end
  return out
end
-- the height of a rock shelf: its floor (rockY: a raised level under it) + tall / low
function M.levelH(shape, cl, x, z)
  local y = 0
  for _, ry in ipairs(shape.rockY or {}) do if x >= ry[1] and x <= ry[3] and z >= ry[2] and z <= ry[4] then y = ry[5] end end
  return y + ((cl == "rockT") and (shape.tall or 70) or (shape.low or 16))
end
-- crags out of the lava along its banks (drawn only)
function M.crags(G, shape)
  local out = {}
  for j = 0, G.nz - 1 do
    for i = 0, G.nx - 1 do
      if G.cells[j][i] == "lava" and hash(i, j, 11) < (shape.crags or 0.05) then
        local near = false
        for k = -2, 2 do if freeAt(G, i + k, j) or freeAt(G, i, j + k) then near = true end end
        if near then
          local x, z = G.x0 + (i + 0.5) * G.C, G.z0 + (j + 0.5) * G.C
          out[#out + 1] = { x = x, y = -9, z = z, r = 5 + hash(i, j, 12) * 7, h = 10 + hash(i, j, 13) * 22 }
        end
      end
    end
  end
  return out
end

-- apply to a loaded room record (idempotent)
function M.apply(room)
  local sh = room and room.shape
  local g = room and room.ground
  if type(sh) ~= "table" or type(g) ~= "table" or room._lavaShape then return false end
  room._lavaShape = true
  -- doors and entries keep a clear disc
  sh.discs = sh.discs or {}
  for _, d in ipairs(room.doors or {}) do sh.discs[#sh.discs + 1] = { d.x, d.z, (d.r or 10) + 16 } end
  for _, e in ipairs(room.entries or {}) do sh.discs[#sh.discs + 1] = { e[1], e[3], 22 } end
  -- ROCK rooms go through POLISH r11's shared builder (polish/PolishShape: the room shape standard, COLOSSEUM_PLUS.md 23):
  -- the rock outside the floor as stepped walls in depth rings (a ledge, a shoulder, the full rock) - the camera cut,
  -- the rock faces and the audit all read them
  if sh.fill == "rock" and sh.builder ~= "lava" then
    local okP, PS = pcall(require, "src.colosseum.plus.polish.PolishShape")
    if okP then
      local chambers = {}
      for _, d in ipairs(sh.discs or {}) do chambers[#chambers + 1] = { d[1], d[2], d[3] } end
      local spec = { x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1, paths = sh.paths, chambers = chambers, keep = sh.open,
        cell = sh.cell or 8, wallH = sh.tall or 70, seed = sh.seed or 5, rough = sh.rough or 0.3, jag = sh.jag or { amp = 8, scale = 34 },
        lip = sh.lip or { 0.22, 0.55 }, levels = sh.levels, ramps = sh.ramps, pillars = sh.pillars } -- (groudon2: rock pillars left standing)
      local out = PS.cave(spec)
      -- the SOUTH-OPEN rule for the fixed north camera: rock standing SOUTH of walkable floor (between the camera and Wes)
      -- is kept low - its height grows with its distance from the floor north of it (0.9 u per u, at least 6)
      for _, w in ipairs(out.walls or {}) do
        local near
        for k = 0, 90, 4 do
          for x = w[1] + 2, w[3] - 2, 6 do if PS.inside(spec, x, w[2] - k) then near = k; break end end
          if near then break end
        end
        if near then
          local hmax = math.max(6, math.floor(0.9 * near - 6))
          if (w[5] or 0) > hmax then w[5] = hmax; M.stats.lowered = (M.stats.lowered or 0) + 1 end
        end
      end
      -- groudon2: SCULPTED rock (plus/lava/LavaRock): the walls stay the collision (ground.blocks) but are not drawn as
      -- boxes; the heightfield over the rock cells is the picture
      if sh.sculpt ~= false then
        g.blocks = g.blocks or {}
        for _, w in ipairs(out.walls or {}) do g.blocks[#g.blocks + 1] = { w[1], w[2], w[3], w[4], lavaRock = true } end
        M.stats.sculptWalls = (M.stats.sculptWalls or 0) + #(out.walls or {})
        out.walls = {}
      end
      PS.apply(g, out)
      -- broken rock along the walls' feet (LegendLook rocks in the room's disc rock): the builder's box walls read as
      -- carved rock, not steps - a boulder on about a third of the floor's edge cells, bigger and taller behind the path
      room.look = room.look or {}
      room.look.rocks = room.look.rocks or {}
      local C = spec.cell
      local function fl(x, z) return PS.inside(spec, x, z) end
      for z = g.z0 + C / 2, g.z1 - C / 2, C do
        for x = g.x0 + C / 2, g.x1 - C / 2, C do
          if not fl(x, z) and (fl(x + C, z) or fl(x - C, z) or fl(x, z + C) or fl(x, z - C)) then
            local i, j = math.floor(x / C), math.floor(z / C)
            if hash(i, j, 31) < (sh.edgeRocks or (sh.sculpt ~= false and 0.12 or 0.34)) then
              local behind = fl(x, z + C) -- floor to the south: the cliff behind the path (seen face-on)
              local h = behind and (14 + hash(i, j, 32) * 22) or (5 + hash(i, j, 33) * 7)
              room.look.rocks[#room.look.rocks + 1] = { x + (hash(i, j, 34) - 0.5) * C * 0.6, z + (hash(i, j, 35) - 0.5) * C * 0.6, C * (0.7 + hash(i, j, 36) * 0.6), h, lean = (hash(i, j, 37) - 0.5) * 0.3, y = -1 }
            end
          end
        end
      end
      M.stats.applied = M.stats.applied + 1
      M.stats.polish = (M.stats.polish or 0) + 1
      M.stats.rects = #(out.walls or {})
      room._lavaShapeSpec = spec
      pcall(function() require("src.colosseum.plus.lava.LavaRock").attach(room) end) -- groudon2
      return true, out
    end
  end
  local G = M.grid(sh, g)
  local lava = M.rects(G, "lava")
  local rock = {}
  g.blocks = g.blocks or {}
  g.levels = g.levels or {}
  for _, r in ipairs(lava) do g.blocks[#g.blocks + 1] = r end
  -- the rock masses are RAISED SHELVES (levels: their sides get TownTerrain's rock faces) - high behind the paths, low on
  -- the camera side - and blocks (nobody climbs them)
  -- groudon2: a SCULPTED room (the default) keeps the rock masses as collision only - plus/lava/LavaRock draws them
  local sculpt = sh.sculpt ~= false
  for _, cl in ipairs({ "rockT", "rockL" }) do
    for _, r in ipairs(M.rects(G, cl)) do
      rock[#rock + 1] = r
      g.blocks[#g.blocks + 1] = r
      if not sculpt then g.levels[#g.levels + 1] = { r[1], r[2], r[3], r[4], M.levelH(sh, cl, (r[1] + r[3]) / 2, (r[2] + r[4]) / 2) } end
    end
  end
  room._lavaGrid = G
  room.fx = room.fx or {}
  room.fx.lava = room.fx.lava or {}
  for _, r in ipairs(lava) do room.fx.lava[#room.fx.lava + 1] = { r[1], r[2], r[3], r[4], 0, flow = sh.flow or { 0.3, 1, 0.25 } } end
  room.look = room.look or {}
  room.look.rocks = room.look.rocks or {}
  if not sculpt then for _, k in ipairs(M.rocks(G, sh)) do room.look.rocks[#room.look.rocks + 1] = k end end
  if g.terrain then
    g.terrain.lumps = g.terrain.lumps or {}
    for _, k in ipairs(M.crags(G, sh)) do g.terrain.lumps[#g.terrain.lumps + 1] = k end
  end
  local blocked = 0
  for j = 0, G.nz - 1 do for i = 0, G.nx - 1 do if G.cells[j][i] then blocked = blocked + 1 end end end
  M.stats.applied = M.stats.applied + 1
  M.stats.cells, M.stats.blocked, M.stats.rects, M.stats.rocks, M.stats.lava = G.nx * G.nz, blocked, #lava + #rock, #room.look.rocks, #lava
  if sculpt then pcall(function() require("src.colosseum.plus.lava.LavaRock").attach(room) end) end -- groudon2
  return true, G
end

return M
