-- e3ds26: a cut tile cut along its straight diagonals (Emerald 3DS 3410f93:
-- voxel_relief.c VoxelRelief_CutDiagonals / _CutClear / _CutFringe,
-- voxel_mesh_builder.c EmitCutTri / EmitCutQuad, voxel_atlas.c CutPlanOf).
--
-- A cut tile whose rock is a polygon of straight sides is cut along its
-- 45-degree sides rather than by its texels, which leave a staircase where
-- the drawing has a straight diagonal.  The relief's quads are clipped by
-- those sides (a*X + b*Y <= c over the tile's pixels, X, Y from 0 to 16),
-- and the atlas leaves clear only the background those sides do not take in;
-- the background pixels they take in are drawn with the colour of the rock
-- pixel beside them (the fringe).
--
-- `rows` are a cut variant's 16 background rows (Data.relief.cutVariants[k]
-- .rows, rows[0..15], bit x set = background, clear = rock).
-- E3DS_CUTDIAG26=0 turns it off (the texel cut, as before).

local CutDiag = { clipped = 0 }

local floor = math.floor

local DIR = { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 },
              { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local AROUND = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 },
                 { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }

local enabled = os.getenv("E3DS_CUTDIAG26") ~= "0"
function CutDiag.on() return enabled end
function CutDiag.set(v) enabled = v and true or false end          -- tests

local function bitsOf(r)
  local t = {}
  for i = 0, 15 do t[i] = floor(r / 2 ^ i) % 2 == 1 end
  return t
end

local function keyOf(rows)
  local k = {}
  for j = 0, 15 do k[j + 1] = rows[j] or 0 end
  return table.concat(k, ",")
end

-- CutHullOf: the rock's eight sides (c[k]: the max of a*i + b*j over its
-- pixels) and whether the rock is that hull exactly (a polygon)
local hullMemo = {}
local function hull(rows)
  local key = keyOf(rows)
  local hit = hullMemo[key]
  if hit then return hit.c, hit.polygon end
  local c, rock, bits = {}, 0, {}
  for k = 1, 8 do c[k] = -32768 end
  for j = 0, 15 do
    bits[j] = bitsOf(rows[j] or 0)
    for i = 0, 15 do
      if not bits[j][i] then
        rock = rock + 1
        for k = 1, 8 do
          local v = DIR[k][1] * i + DIR[k][2] * j
          if v > c[k] then c[k] = v end
        end
      end
    end
  end
  local polygon = rock ~= 0 and rock ~= 256
  if polygon then
    for j = 0, 15 do
      for i = 0, 15 do
        local inside = true
        for k = 1, 8 do
          if DIR[k][1] * i + DIR[k][2] * j > c[k] then inside = false break end
        end
        if inside == bits[j][i] then polygon = false break end
      end
      if not polygon then break end
    end
  end
  hullMemo[key] = { c = c, polygon = polygon }
  return c, polygon
end

local function copy(c) local t = {} for k = 1, 8 do t[k] = c[k] end return t end

-- VoxelRelief_CutDiagonals: { count, a = {}, b = {}, c = {} } (1-based)
local diagMemo = {}
function CutDiag.diagonals(rows)
  if not rows then return nil end
  local key = keyOf(rows)
  local hit = diagMemo[key]
  if hit then return hit end
  local out = { count = 0, a = {}, b = {}, c = {} }
  local c, polygon = hull(rows)
  if polygon then
    for k = 5, 8 do
      local a, b = DIR[k][1], DIR[k][2]
      -- its value at the corner of the rock's rectangle: a side that clips
      -- nothing more is none
      local corner = a * (a > 0 and c[4] or -c[3]) + b * (b > 0 and c[2] or -c[1])
      if c[k] < corner then
        out.count = out.count + 1
        out.a[out.count], out.b[out.count] = a, b
        -- through the outer corners of the rock's pixels along it
        out.c[out.count] = c[k] + (a > 0 and 1 or 0) + (b > 0 and 1 or 0)
      end
    end
  end
  diagMemo[key] = out
  return out
end

-- CutTakes: does the polygon of sides c take in part of pixel (i, j)?
local function takes(c, i, j)
  for k = 1, 8 do
    local a, b = DIR[k][1], DIR[k][2]
    local least = a * (a > 0 and i or i + 1) + b * (b > 0 and j or j + 1)
    if least >= c[k] + (a > 0 and 1 or 0) + (b > 0 and 1 or 0) then return false end
  end
  return true
end

-- VoxelRelief_CutClear: the texels left clear (rows[0..15] of bits)
function CutDiag.clear(rows)
  local clear = {}
  for j = 0, 15 do clear[j] = bitsOf(rows[j] or 0) end
  local d = CutDiag.diagonals(rows)
  if d.count > 0 then
    local c = copy((hull(rows)))
    -- a horizontal or vertical side a pixel long, where a 45-degree side
    -- ends at the tile's edge, is no side: the staircase's last step
    for k = 1, 4 do
      local a, b = DIR[k][1], DIR[k][2]
      if c[k] < ((a + b > 0) and 15 or 0) then
        c[k] = c[k] + 1
        local gained = 0
        for j = 0, 15 do
          if gained > 1 then break end
          for i = 0, 15 do
            if clear[j][i] and a * i + b * j == c[k] and takes(c, i, j) then gained = gained + 1 end
          end
        end
        if gained ~= 1 then c[k] = c[k] - 1 end
      end
    end
    for j = 0, 15 do
      for i = 0, 15 do
        if clear[j][i] and takes(c, i, j) then clear[j][i] = false end
      end
    end
  end
  local out = {}
  for j = 0, 15 do
    local r = 0
    for i = 0, 15 do if clear[j][i] then r = r + 2 ^ i end end
    out[j] = r
  end
  return out
end

-- VoxelRelief_CutFringe: a background pixel kept (not clear) takes the colour
-- of its first rock neighbour (west, east, north, south, then the corners)
local function fringeFrom(rowBits, clearBits, x, y)
  if not rowBits[y][x] or clearBits[y][x] then return nil end
  for k = 1, 8 do
    local nx, ny = x + AROUND[k][1], y + AROUND[k][2]
    if nx >= 0 and nx <= 15 and ny >= 0 and ny <= 15 and not rowBits[ny][nx] then return nx, ny end
  end
  return nil
end

-- CutPlanOf: { clear = rows, fringe = { {x, y, nx, ny}, ... } }, by the rows
local planMemo = {}
function CutDiag.plan(rows)
  local key = keyOf(rows)
  local hit = planMemo[key]
  if hit then return hit end
  local clear = CutDiag.clear(rows)
  local fringe = {}
  if CutDiag.diagonals(rows).count > 0 then
    local rb, cb = {}, {}
    for j = 0, 15 do rb[j] = bitsOf(rows[j] or 0); cb[j] = bitsOf(clear[j]) end
    for y = 0, 15 do
      for x = 0, 15 do
        local nx, ny = fringeFrom(rb, cb, x, y)
        if nx then fringe[#fringe + 1] = { x, y, nx, ny } end
      end
    end
  end
  hit = { clear = clear, fringe = fringe }
  planMemo[key] = hit
  return hit
end

-- ----------------------------------------------------------- clipping --
local function lerpV(p, q, t)
  local v = {}
  for i = 1, 6 do v[i] = p[i] + (q[i] - p[i]) * t end
  if type(p[7]) == "number" and type(q[7]) == "number" then v[7] = p[7] + (q[7] - p[7]) * t end
  return v
end

-- EmitCutTri: a triangle (vertices at pixels px) cut by the diagonals; what
-- is left drawn as a fan of quads, an odd one left over as a triangle
local function cutTri(quadFn, triFn, buf, v0, v1, v2, px, cut)
  local poly, pp = { v0, v1, v2 }, { px[1], px[2], px[3] }
  local n = 3
  for k = 1, cut.count do
    if n == 0 then break end
    local np, npp, m = {}, {}, 0
    local a, b, c = cut.a[k], cut.b[k], cut.c[k]
    for i = 1, n do
      local j = i % n + 1
      local di = a * pp[i][1] + b * pp[i][2] - c
      local dj = a * pp[j][1] + b * pp[j][2] - c
      if di <= 0 then m = m + 1; np[m], npp[m] = poly[i], pp[i] end
      if (di < 0 and dj > 0) or (di > 0 and dj < 0) then
        local t = di / (di - dj)
        m = m + 1
        np[m] = lerpV(poly[i], poly[j], t)
        npp[m] = { pp[i][1] + (pp[j][1] - pp[i][1]) * t, pp[i][2] + (pp[j][2] - pp[i][2]) * t }
      end
    end
    poly, pp, n = np, npp, m
  end
  local i = 2
  while i + 1 <= n do
    if i + 2 <= n then quadFn(buf, poly[1], poly[i], poly[i + 1], poly[i + 2])
    else triFn(buf, poly[1], poly[i], poly[i + 1]) end
    i = i + 2
  end
end

-- EmitCutQuad: a quad (p0..p3 at pixels px[1..4] = {X, Y}) split as quad()
-- splits it, each triangle cut; whole when no diagonal reaches it
function CutDiag.quad(quadFn, triFn, buf, p0, p1, p2, p3, px, cut)
  local inside, outside = true, false
  for k = 1, cut.count do
    local inn = 0
    for i = 1, 4 do
      if cut.a[k] * px[i][1] + cut.b[k] * px[i][2] <= cut.c[k] then inn = inn + 1 end
    end
    inside = inside and inn == 4
    outside = outside or inn == 0
  end
  if outside then return end
  if inside then quadFn(buf, p0, p1, p2, p3) return end
  CutDiag.clipped = CutDiag.clipped + 1                              -- (a count the harness reads)
  cutTri(quadFn, triFn, buf, p0, p1, p2, { px[1], px[2], px[3] }, cut)
  cutTri(quadFn, triFn, buf, p0, p2, p3, { px[1], px[3], px[4] }, cut)
end

return CutDiag
