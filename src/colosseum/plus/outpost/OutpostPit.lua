-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 4 (COLOSSEUM_PLUS.md 43.32): THE LAND IS CUT FOR BASEMENTS, and the editor's yard.
--   * every DUG cell of a base (OutpostEdit.dig / a basement floor) is a real PIT in the land: its opening is cut out of the
--     depth the land left (drawn right after the road's land, before any piece: the same depth-hole idea as the STRENGTH pits,
--     hm/StrengthLook34 - the opening's triangles written at the far plane, colour off), then the pit's EARTH WALLS (strata,
--     darker toward the bottom) and its packed-earth FLOOR are drawn with the normal depth test, so the basement's pieces,
--     Wes and the people stand in a hole you can see into from above - in play and in the editor (the X-ray is no longer
--     needed while the pit draws). Walls stand only where a dug cell meets land or a shallower cell (a step between two
--     basement depths gets its own face).
--   * the EDITOR's YARD: inside the editor the plot's ground is laid with a worked-earth texture (gravel, tamped earth,
--     faint 32 u cell marks, edges feathered into the road's land) following the land, so the build reads against the ground
--     instead of the flat grey of the road's far terrain.
-- The geometry (M.pitQuads / M.yardGrid) is pure and tested; textures are original (generated here).

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.ON = true
M.stats = { pits = 0, quads = 0, drawn = 0, yard = 0, err = nil, frame = 0 }
local floor, max, min, sqrt, sin, cos = math.floor, math.max, math.min, math.sqrt, math.sin, math.cos
local function E() return require("src.colosseum.plus.outpost.OutpostEdit") end

-- ---- pure geometry --------------------------------------------------------------------------------------------------------
-- the pit of a base: landAt(lx, lz) -> the land's height above the datum; -> { open = { quads }, walls = { quads }, floors =
-- { quads } }, each quad 4 points { x, y, z } (road-local, y above the datum) + its normal { nx, ny, nz }
function M.pitQuads(base, landAt)
  local Ed = E()
  local out = { open = {}, walls = {}, floors = {}, lips = {} } -- build5: + lips
  if not (base and base.dig) then return out end
  local LIP_W, LIP_H = (D.PIT and D.PIT.lipW) or 2.4, (D.PIT and D.PIT.lipH) or 1.1 -- build5
  local P = D.RULES.plot -- (build8: the dug cells keep the round-1 plot as their origin - OutpostEdit.cellOf - so a BIG CLAIM never moves them)
  local C = Ed.CELL
  local under = (D.PIT and D.PIT.under) or 5
  local rim = (D.PIT and D.PIT.rim) or 0.35
  local function floorY(L) return Ed.levelY(base, L) - under end
  local function dug(i, j) return base.dig[i .. ":" .. j] end
  local SEG = 4
  for k, L in pairs(base.dig) do
    local i, j = k:match("^(%-?%d+):(%-?%d+)$")
    i, j = tonumber(i), tonumber(j)
    if i and j then
      local x0, z0 = base.x - P + i * C, base.z - P + j * C
      local x1, z1 = x0 + C, z0 + C
      local fy = floorY(L)
      -- the opening (at the land, a hair up) and the floor
      out.open[#out.open + 1] = { { x0, landAt(x0, z0) + rim, z0 }, { x1, landAt(x1, z0) + rim, z0 }, { x1, landAt(x1, z1) + rim, z1 }, { x0, landAt(x0, z1) + rim, z1 }, n = { 0, 1, 0 } }
      out.floors[#out.floors + 1] = { { x0, fy, z0 }, { x1, fy, z0 }, { x1, fy, z1 }, { x0, fy, z1 }, n = { 0, 1, 0 } }
      -- the four sides: a face where the neighbour is land or shallower (its top = the land or the neighbour's floor)
      local sides = {
        { di = 0, dj = -1, a = { x0, z0 }, b = { x1, z0 }, n = { 0, 0, 1 } },
        { di = 0, dj = 1, a = { x1, z1 }, b = { x0, z1 }, n = { 0, 0, -1 } },
        { di = -1, dj = 0, a = { x0, z1 }, b = { x0, z0 }, n = { 1, 0, 0 } },
        { di = 1, dj = 0, a = { x1, z0 }, b = { x1, z1 }, n = { -1, 0, 0 } },
      }
      for _, s in ipairs(sides) do
        local nL = dug(i + s.di, j + s.dj)
        local nfy = nL and floorY(nL)
        if not nL then -- build5 (build4 leftover "pit rim lip"): a low packed-earth LIP round the opening where it meets the land - its top (outward LIP_W u, LIP_H u above the land) and its face down into the pit
          local ox, oz = -s.n[1] * LIP_W, -s.n[3] * LIP_W
          local ax, az, bx, bz = s.a[1], s.a[2], s.b[1], s.b[2]
          local la, lb = landAt(ax, az) + rim, landAt(bx, bz) + rim
          out.lips[#out.lips + 1] = { { ax, la + LIP_H, az }, { bx, lb + LIP_H, bz }, { bx + ox, lb + LIP_H * 0.35, bz + oz }, { ax + ox, la + LIP_H * 0.35, az + oz }, n = { 0, 1, 0 } }
          out.lips[#out.lips + 1] = { { bx, lb - 1.2, bz }, { ax, la - 1.2, az }, { ax, la + LIP_H, az }, { bx, lb + LIP_H, bz }, n = s.n }
        end
        if not nfy or nfy > fy + 0.01 then
          for q = 0, SEG - 1 do
            local t0, t1 = q / SEG, (q + 1) / SEG
            local ax, az = s.a[1] + (s.b[1] - s.a[1]) * t0, s.a[2] + (s.b[2] - s.a[2]) * t0
            local bx, bz = s.a[1] + (s.b[1] - s.a[1]) * t1, s.a[2] + (s.b[2] - s.a[2]) * t1
            local ta = nfy or landAt(ax, az)
            local tb = nfy or landAt(bx, bz)
            if max(ta, tb) > fy + 0.01 then
              out.walls[#out.walls + 1] = { { ax, fy, az }, { bx, fy, bz }, { bx, tb, bz }, { ax, ta, az }, n = s.n, along0 = t0, along1 = t1, top = max(ta, tb), bottom = fy }
            end
          end
        end
      end
    end
  end
  return out
end

-- the yard grid of a plot (step u): rows of { x, z } road-local points with an edge feather alpha
function M.yardGrid(base, step)
  step = step or 16
  local P = tonumber(base.plot) or D.RULES.plot -- build8: a BIG CLAIM's own plot (base.plot)
  local pad = 18
  local pts = {}
  local n = floor((2 * (P + pad)) / step + 0.5)
  for a = 0, n do
    local row = {}
    for b = 0, n do
      local x, z = base.x - P - pad + a * step, base.z - P - pad + b * step
      local ex = max(math.abs(x - base.x), math.abs(z - base.z)) - P
      local alpha = ex <= 0 and 1 or max(0, 1 - ex / pad)
      row[#row + 1] = { x, z, alpha }
    end
    pts[#pts + 1] = row
  end
  return pts, n
end

-- ---- textures (original, generated once) ---------------------------------------------------------------------------------
local imgs = {}
local function hash(x, y, s) local h = math.sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return h - floor(h) end
local function vnoise(x, y, s)
  local ix, iy = floor(x), floor(y)
  local fx, fy = x - ix, y - iy
  fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
  local a, b, c, d = hash(ix, iy, s), hash(ix + 1, iy, s), hash(ix, iy + 1, s), hash(ix + 1, iy + 1, s)
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy
end
-- the pit wall: earth strata (warm bands of clay, sand and dark loam, pebbles), tiling on u; v = depth
function M.earthData(N)
  N = N or 128
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local u, v = x / N, y / N
    local warp = vnoise(u * 6, v * 2, 3) * 0.08
    local band = (v + warp) * 6
    local k = band - floor(band)
    local tone = floor(band) % 3
    local r, g, b
    if tone == 0 then r, g, b = 0.56, 0.42, 0.29 elseif tone == 1 then r, g, b = 0.66, 0.52, 0.36 else r, g, b = 0.44, 0.33, 0.24 end
    local n = 0.82 + 0.25 * vnoise(u * 24, v * 24, 7) + 0.06 * vnoise(u * 64, v * 64, 9)
    if k < 0.06 then n = n * 0.82 end
    if hash(floor(u * 40), floor(v * 40), 11) > 0.93 then n = n * 1.25 end -- pebbles
    return min(1, r * n), min(1, g * n), min(1, b * n), 1
  end)
  return d
end
-- the yard / the pit floor: tamped earth and gravel, a faint cell mark at the tile's edge (a tile = 32 u)
function M.yardData(N, marks)
  N = N or 128
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local u, v = x / N, y / N
    local n = 0.86 + 0.2 * vnoise(u * 10, v * 10, 21) + 0.08 * vnoise(u * 40, v * 40, 23)
    local r, g, b = 0.62 * n, 0.53 * n, 0.41 * n
    if hash(x, y, 31) > 0.9 then local k = 0.75 + 0.5 * hash(x, y, 33); r, g, b = r * k, g * k, b * k end -- gravel
    if marks and (x < 2 or y < 2) then r, g, b = r * 0.78, g * 0.76, b * 0.72 end
    return r, g, b, 1
  end)
  return d
end
local function image(name, make)
  if imgs[name] == nil then
    local ok, im = pcall(function() local i = love.graphics.newImage(make()); i:setWrap("repeat", "repeat"); i:setFilter("linear", "linear"); return i end)
    imgs[name] = ok and im or false
    if not ok then M.stats.err = tostring(im) end
  end
  return imgs[name] or nil
end

M.SHADER = [[
varying vec3 vN;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
uniform float farZ;
attribute vec3 VertexNormal;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vN = VertexNormal;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    if (farZ > 0.5) p.z = p.w * 0.99995;
    return p;
}
#endif
#ifdef PIXEL
uniform vec3 sunDir;
uniform float amb;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 t = Texel(tex, uv);
    float l = amb + (1.0 - amb) * max(0.0, dot(normalize(vN), sunDir));
    return vec4(t.rgb * color.rgb * l, color.a * t.a);
}
#endif
]]
local shader
local function sh()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and s or false
    if not ok then M.stats.err = "shader: " .. tostring(s) end
  end
  return shader or nil
end
local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexNormal", "float", 3 } }

-- ---- the field side ------------------------------------------------------------------------------------------------------
-- (RoadPatch.draw3d's "-- build4" line: right after the road's land, before every piece / person)
local cache = {}
function M.draw(f, st, vp, view)
  if not M.ON then return end
  local O = package.loaded["src.colosseum.plus.outpost.Outpost"]
  if not (O and O.st and O.st == st) then return end
  do -- obase2: the pits of VISITED bases (their dug land rides with the base: OutpostPeer1.digDecode -> OutpostVisitSolid1.baseOf)
    local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]
    if M.VISITED and VS and VS.st == st then for i, e in ipairs(VS.list or {}) do if e.base.dig and next(e.base.dig) then local okV, eV = pcall(M.drawBase, f, st, vp, e.base, e.datum, false, "v" .. i); if not okV then M.stats.err = tostring(eV) end end end end
  end
  local o = O.state()
  local base = o and require("src.colosseum.plus.outpost.OutpostState").base(o, O.roomName(st))
  if not base then return end
  local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  local editing = Ed3 and Ed3.active()
  if not (base.dig and next(base.dig)) and not editing then return end
  return M.drawBase(f, st, vp, base, O.datum(st, base), editing, st) -- obase2: the body below, one base at a time
end
M.VISITED = true -- obase2
function M.drawBase(f, st, vp, base, datum, editing, slot) -- obase2: (was M.draw's body; slot = the mesh cache's key)
  local O = package.loaded["src.colosseum.plus.outpost.Outpost"]
  local s = sh()
  if not s then return end
  local fr = st.frame
  local function landAt(lx, lz) local wx, wz = fr:toWorld(lx, lz); return (st.coll:sample(wx, wz) or datum) - datum end
  local G = love.graphics
  G.push("all")
  G.setShader(s)
  s:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  s:send("flipY", -1)
  s:send("sunDir", { 0.42, 0.82, 0.38 })
  G.setMeshCullMode("none")
  G.setColor(1, 1, 1, 1)
  local function W(x, y, z) local wx, wz = fr:toWorld(x, z); return wx, datum + y, wz end
  -- the cache: rebuilt when the dug cells / levels / the base change
  local key = tostring(base) .. "|" .. tostring(st) .. "|" .. (function() local t = {}; for k2, v in pairs(base.dig or {}) do t[#t + 1] = k2 .. "=" .. v end; table.sort(t); return table.concat(t, ",") end)() .. "|" .. tostring(base.lv and #base.lv)
  local c = cache[slot or st] -- obase2: slot
  if not c or c.key ~= key then
    c = { key = key }
    cache[slot or st] = c -- obase2
    local q = M.pitQuads(base, landAt)
    M.stats.pits, M.stats.quads = 0, #q.walls + #q.floors
    for _ in pairs(base.dig or {}) do M.stats.pits = M.stats.pits + 1 end
    local function mesh(list, kind)
      if #list == 0 then return nil end
      local v = {}
      for _, qd in ipairs(list) do
        local n = qd.n
        local uv
        if kind == "wall" then
          local len = 32 / 4
          local u0 = (qd.along0 or 0) * 4 * len / 32
          local u1 = (qd.along1 or 1) * 4 * len / 32
          local function vv(y) return (qd.top or 0) - y end
          uv = { { u0, vv(qd[1][2]) / 40 }, { u1, vv(qd[2][2]) / 40 }, { u1, vv(qd[3][2]) / 40 }, { u0, vv(qd[4][2]) / 40 } }
        else
          uv = {}
          for k2 = 1, 4 do uv[k2] = { qd[k2][1] / 32, qd[k2][3] / 32 } end
        end
        local function vert(k2)
          local p = qd[k2]
          local x, y, z = W(p[1], p[2], p[3])
          local shade = 255
          if kind == "wall" then local depth = max(0, (qd.top or 0) - p[2]); shade = floor(255 * max(0.45, 1 - depth / 60)) end
          if kind == "floor" then shade = 150 end
          if kind == "lip" then shade = (n[2] > 0.5) and 215 or 175 end -- build5
          return { x, y, z, uv[k2][1], uv[k2][2], shade / 255, shade / 255, shade / 255, 1, n[1], n[2], n[3] } -- (vertex colours 0..1)
        end
        v[#v + 1] = vert(1); v[#v + 1] = vert(2); v[#v + 1] = vert(3)
        v[#v + 1] = vert(1); v[#v + 1] = vert(3); v[#v + 1] = vert(4)
      end
      local ok, m = pcall(G.newMesh, FORMAT, v, "triangles", "static")
      return ok and m or nil
    end
    c.open = mesh(q.open, "open")
    c.walls = mesh(q.walls, "wall")
    c.floors = mesh(q.floors, "floor")
    c.lips = mesh(q.lips or {}, "lip") -- build5
  end
  -- 1) the opening: the land's depth pushed to the far plane, colour off
  if c.open then
    s:send("farZ", 1); s:send("amb", 1)
    G.setColorMask(false, false, false, false)
    G.setDepthMode("always", true)
    G.draw(c.open)
    G.setColorMask(true, true, true, true)
  end
  -- 2) the pit: earth walls, the floor (normal depth)
  s:send("farZ", 0); s:send("amb", 0.55)
  G.setDepthMode("lequal", true)
  local earth = image("earth", function() return M.earthData(128) end)
  if c.walls and earth then c.walls:setTexture(earth); G.draw(c.walls) end
  if c.lips and earth then c.lips:setTexture(earth); G.draw(c.lips) end -- build5: the rim lip
  local yard = image("yard", function() return M.yardData(128, false) end)
  if c.floors and yard then c.floors:setTexture(yard); G.draw(c.floors) end
  if c.open or c.walls then M.stats.drawn = M.stats.drawn + 1; M.drewFrame = (O.stats and O.stats.draws) or 0 end
  -- 3) the editor's yard over the plot (dug cells left open), feathered into the land
  if editing then pcall(M.drawYard, base, st, landAt, W, s) end
  G.pop()
end

local yardCache = {}
function M.drawYard(base, st, landAt, W, s)
  local G = love.graphics
  local key = tostring(base) .. "|" .. tostring(st) .. "|" .. (function() local t = {}; for k2, v in pairs(base.dig or {}) do t[#t + 1] = k2 .. "=" .. v end; table.sort(t); return table.concat(t, ",") end)()
  local c = yardCache[st]
  if not c or c.key ~= key then
    local Ed = E()
    local pts, n = M.yardGrid(base, 16)
    local v = {}
    local P = tonumber(base.plot) or D.RULES.plot -- build8: a BIG CLAIM's own plot (base.plot)
    local function cellDug(x, z)
      if x < base.x - P or x >= base.x + P or z < base.z - P or z >= base.z + P then return false end
      local i, j = Ed.cellOf(base, x, z)
      return base.dig and base.dig[i .. ":" .. j] ~= nil
    end
    for a = 1, n do
      for b = 1, n do
        local p1, p2, p3, p4 = pts[a][b], pts[a + 1][b], pts[a + 1][b + 1], pts[a][b + 1]
        local mx, mz = (p1[1] + p3[1]) / 2, (p1[2] + p3[2]) / 2
        if not cellDug(mx, mz) then
          local function vert(p)
            local x, y, z = W(p[1], landAt(p[1], p[2]) + 0.45, p[2])
            return { x, y, z, (p[1] - base.x + P) / 32, (p[2] - base.z + P) / 32, 1, 1, 1, p[3] * 0.92, 0, 1, 0 }
          end
          local q1, q2, q3, q4 = vert(p1), vert(p2), vert(p3), vert(p4)
          v[#v + 1] = q1; v[#v + 1] = q2; v[#v + 1] = q3
          v[#v + 1] = q1; v[#v + 1] = q3; v[#v + 1] = q4
        end
      end
    end
    local ok, m = pcall(G.newMesh, FORMAT, v, "triangles", "static")
    c = { key = key, mesh = ok and m or nil }
    yardCache[st] = c
  end
  local tex = image("yardMarks", function() return M.yardData(128, true) end)
  if c.mesh and tex then
    c.mesh:setTexture(tex)
    s:send("farZ", 0); s:send("amb", 0.62)
    G.setDepthMode("lequal", false)
    G.setBlendMode("alpha")
    G.draw(c.mesh)
    M.stats.yard = M.stats.yard + 1
  end
end

-- did the pit draw this frame? (the X-ray steps aside)
function M.drewNow()
  local O = package.loaded["src.colosseum.plus.outpost.Outpost"]
  return M.drewFrame ~= nil and O and O.stats and M.drewFrame == O.stats.draws
end

return M
