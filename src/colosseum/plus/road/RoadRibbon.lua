-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, ROAD round 1: the ROAD SURFACE as a RIBBON along the road's own curve.
--
-- Rounds 5-6 drew the road as the terrain grid's "road" triangles: one surface kind per grid triangle
-- (32 u), so the road's edge was a saw-tooth of road and sand triangles (seen from the bike everywhere).
-- Now the grid keeps the road kind for collision / grip / zones only and draws those cells with the
-- shoulder's material; the visible road is this ribbon: two vertices across every RIBBON_STEP u along the
-- curve at exactly +-roadHalf, laid RAISE u over the terrain's own height (so it follows the grade, the
-- dips into fords and washes), wearing the road's detail map (road/TerrainTex: the disc's worn paving by
-- reference) and the segment's road colour. Not drawn over a bridge deck (the deck is the road there).
-- One CmdlMesh per road visit (a 20,000 u segment: ~1,700 triangles).

local M = {}
M.RIBBON_STEP = 24
M.RAISE = 1.1
M.EDGE = 0.86   -- the edge vertices a little darker (a worn verge), ORIGINAL shading
M.stats = { builds = 0, tris = 0 }

-- the ribbon's vertices (12 numbers each; pure: tests) for a Terrain.segment
function M.verts(seg)
  local T = require("src.colosseum.plus.road.Terrain")
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local fr = seg.frame
  local half = seg.roadHalf or T.ROAD_HALF
  local U = (TT.UV_UNITS_K and TT.UV_UNITS_K[T.KIND.road]) or TT.UV_UNITS or 128
  local c = seg.roadColour or T.ROAD_COLOUR
  local inv = 1 / (TT.MEAN or 0.86)
  local col = { math.min(255, c[1] * inv), math.min(255, c[2] * inv), math.min(255, c[3] * inv), 255 }
  local edge = { col[1] * M.EDGE, col[2] * M.EDGE, col[3] * M.EDGE, 255 }
  local decks = {}
  for _, cr in ipairs(seg.water and seg.water.crossings or {}) do if cr.deck then decks[#decks + 1] = cr.deck end end
  local function onDeck(z)
    for _, d in ipairs(decks) do if z > d.z0 + 2 and z < d.z1 - 2 then return true end end
    return false
  end
  local F2 = require("src.colosseum.plus.polish.FloorTex2") -- cpfloor2
  if F2.ON then U = F2.units(TT, T.KIND.road) end
  local rows = F2.ON and {} or nil
  local v = {}
  local function put(x, y, z, u, w, cc)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = u, w
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = cc[1], cc[2], cc[3], 255
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  local prev
  local len = seg.length
  local n = math.ceil(len / M.RIBBON_STEP)
  local land = rows and F2.facets(seg, T.STEP) -- cpfloor2: never under the drawn land (a dry wash's bed showed through as pale patches)
  local zs = rows and F2.refine(seg, F2.rowsAt(len, M.RIBBON_STEP, decks, 2), land, half) -- cpfloor2: + a row at each deck's end (a strip of bare land showed there), closer rows where the road dips
  for i = 0, zs and #zs - 1 or n do
    local z = zs and zs[i + 1] or math.min(len, i * M.RIBBON_STEP)
    local x = seg.roadX(z)
    local dx = seg.roadX(z + 8) - seg.roadX(z - 8)
    local l = math.sqrt(dx * dx + 256)
    local nx, nz = 16 / l, -dx / l -- the across direction (road units)
    local ax, az = fr:toWorld(x + nx * half, z + nz * half)
    local bx, bz = fr:toWorld(x - nx * half, z - nz * half)
    local cx, cz = fr:toWorld(x, z)
    local ya = seg.height(ax, az) + M.RAISE
    local yb = seg.height(bx, bz) + M.RAISE
    local yc = seg.height(cx, cz) + M.RAISE
    local cur = { ax, ya, az, bx, yb, bz, cx, yc, cz, z, onDeck(z) }
    if rows then rows[#rows + 1] = cur -- cpfloor2: laid below in columns (worn lanes, uneven tone)
    elseif prev and not (cur[11] or prev[11]) then
      local v0, v1 = prev[10] / U, z / U
      local uA, uC, uB = half / U, 0, -half / U
      -- two strips: left edge -> centre, centre -> right edge (the centre row keeps the crown on curves)
      put(prev[1], prev[2], prev[3], uA, v0, edge); put(cur[1], cur[2], cur[3], uA, v1, edge); put(prev[7], prev[8], prev[9], uC, v0, col)
      put(prev[7], prev[8], prev[9], uC, v0, col); put(cur[1], cur[2], cur[3], uA, v1, edge); put(cur[7], cur[8], cur[9], uC, v1, col)
      put(prev[7], prev[8], prev[9], uC, v0, col); put(cur[7], cur[8], cur[9], uC, v1, col); put(prev[4], prev[5], prev[6], uB, v0, edge)
      put(prev[4], prev[5], prev[6], uB, v0, edge); put(cur[7], cur[8], cur[9], uC, v1, col); put(cur[4], cur[5], cur[6], uB, v1, edge)
    end
    prev = cur
  end
  if rows then return F2.near(F2.ribbon(rows, col, half, U, seg.seed or 11, land, M.RAISE)) end -- cpfloor2
  return v
end

-- legends r9 (coordinator: "the road / sand ground colour meets in a hard band"): a soft VERGE beyond each edge - a strip
-- from the ribbon's edge outward, the edge's worn colour fading to nothing over VERGE u, laid over the land (translucent:
-- the sand shows through more and more). Same 12-number vertices as M.verts (alpha in the 9th).
M.VERGE = 30
M.VERGE_ALPHA = 235
function M.vergeVerts(seg)
  local T = require("src.colosseum.plus.road.Terrain")
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local fr = seg.frame
  local half = seg.roadHalf or T.ROAD_HALF
  local W = M.VERGE
  local U = (TT.UV_UNITS_K and TT.UV_UNITS_K[T.KIND.road]) or TT.UV_UNITS or 128
  local c = seg.roadColour or T.ROAD_COLOUR
  local inv = 1 / (TT.MEAN or 0.86)
  local e = { math.min(255, c[1] * inv) * M.EDGE, math.min(255, c[2] * inv) * M.EDGE, math.min(255, c[3] * inv) * M.EDGE }
  local decks = {}
  for _, cr in ipairs(seg.water and seg.water.crossings or {}) do if cr.deck then decks[#decks + 1] = cr.deck end end
  local function onDeck(z)
    for _, d in ipairs(decks) do if z > d.z0 - 4 and z < d.z1 + 4 then return true end end
    return false
  end
  local F2 = require("src.colosseum.plus.polish.FloorTex2") -- cpfloor2: a verge that wanders, in the ribbon edge's own tone, faded in two steps
  if F2.ON then
    local rows = {}
    U = F2.units(TT, T.KIND.road)
    local land = F2.facets(seg, T.STEP)
    local e0 = { math.min(255, c[1] * inv), math.min(255, c[2] * inv), math.min(255, c[3] * inv) }
    for _, z in ipairs(F2.refine(seg, F2.rowsAt(seg.length, M.RIBBON_STEP, decks, -4), land, half)) do
      local x = seg.roadX(z)
      local dx = seg.roadX(z + 8) - seg.roadX(z - 8)
      local l = math.sqrt(dx * dx + 256)
      local row = { z = z, deck = onDeck(z) }
      for _, side in ipairs({ 1, -1 }) do
        local ex, ez = fr:toWorld(x + 16 / l * half * side, z - dx / l * half * side)
        local w = F2.vergeWidth(W, ex, ez, side, seg.seed or 11)
        for q, s in ipairs({ { -3, 0.05, M.VERGE_ALPHA }, { w * 0.45, 0.2, 150 }, { w, 0.4, 0 } }) do
          local off = (half + s[1]) * side
          local wx, wz = fr:toWorld(x + 16 / l * off, z - dx / l * off)
          local r, g, b = F2.tone(e0, wx, wz, F2.COLS[1][2], seg.seed or 11)
          local y = seg.height(wx, wz)
          row[#row + 1] = { wx, (q == 1 and y or math.max(y, land(wx, wz))) + M.RAISE + s[2], wz, off / U, z / U, r, g, b, s[3], 0, 1, 0 }
        end
      end
      rows[#rows + 1] = row
    end
    local v, n = {}, 0
    for i = 2, #rows do
      local a, b = rows[i - 1], rows[i]
      if not (a.deck or b.deck) then
        for _, q in ipairs({ 1, 2, 4, 5 }) do
          for _, p in ipairs({ a[q], b[q], a[q + 1], a[q + 1], b[q], b[q + 1] }) do
            for k = 1, 12 do v[n + k] = p[k] end
            n = n + 12
          end
        end
      end
    end
    return F2.near(v)
  end
  local v = {}
  local function put(x, y, z, u, w, a)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = u, w
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = e[1], e[2], e[3], a
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  local prev
  local len = seg.length
  local n = math.ceil(len / M.RIBBON_STEP)
  for i = 0, n do
    local z = math.min(len, i * M.RIBBON_STEP)
    local x = seg.roadX(z)
    local dx = seg.roadX(z + 8) - seg.roadX(z - 8)
    local l = math.sqrt(dx * dx + 256)
    local nx, nz = 16 / l, -dx / l
    local row = {}
    for k, off in ipairs({ half - 3, half + W, -half + 3, -half - W }) do -- (3 u over the ribbon's edge: no crack between the two)
      local wx, wz = fr:toWorld(x + nx * off, z + nz * off)
      row[k] = { wx, seg.height(wx, wz) + M.RAISE + (k % 2 == 1 and 0.05 or 0.4), wz, off / U } -- (a hair over the ribbon's own edge; the outer rim higher: the terrain grid's facets sag between its 32 u points)
    end
    row.z, row.deck = z, onDeck(z)
    if prev and not (row.deck or prev.deck) then
      local v0, v1 = prev.z / U, z / U
      for _, side in ipairs({ { 1, 2 }, { 3, 4 } }) do
        local a0, b0, a1, b1 = prev[side[1]], prev[side[2]], row[side[1]], row[side[2]]
        put(a0[1], a0[2], a0[3], a0[4], v0, M.VERGE_ALPHA); put(a1[1], a1[2], a1[3], a1[4], v1, M.VERGE_ALPHA); put(b0[1], b0[2], b0[3], b0[4], v0, 0)
        put(b0[1], b0[2], b0[3], b0[4], v0, 0); put(a1[1], a1[2], a1[3], a1[4], v1, M.VERGE_ALPHA); put(b1[1], b1[2], b1[3], b1[4], v1, 0)
      end
    end
    prev = row
  end
  return v
end

-- the CmdlMesh (main thread)
function M.build(seg)
  local T = require("src.colosseum.plus.road.Terrain")
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local v = M.verts(seg)
  if #v == 0 then return nil, "no ribbon" end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local meshes = { { verts = v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0,
    texture = { name = TT.NAMES[T.KIND.road], wrapS = 1, wrapT = 1 } } }
  do local okV, vv = pcall(M.vergeVerts, seg); if okV and #vv > 0 and not seg.noVerge then meshes[2] = { verts = vv, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = true, texture = { name = TT.NAMES[T.KIND.road], wrapS = 1, wrapT = 1 } } end end -- legends r9: the soft verge (M.vergeVerts)
  local bytes = Cmdl.build({ meshes = meshes }, function(t) return t and t.name end)
  local cm, err = require("src.colosseum.render.CmdlMesh").fromBytes(bytes, TT.cache())
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = M.stats.tris + #v / 36
  return cm, err
end

return M
