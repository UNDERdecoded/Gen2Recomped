-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 2: THE LAVA LIGHTS THE CAVERN (coordinator's critique of round 1: "the rooms read DARK and
-- MURKY - lava should LIGHT the cavern: strong warm light pools from every lava surface / fall, glowing cracks, bright
-- rims, heat shimmer, embers; rock lit warm on lava-facing sides, cool shadows away - while staying moody").
-- The room's own light set has a handful of point lights (GfxLights picks the 8 nearest the camera's focus and the
-- room's surfaces see only the ambient + infinite lights), so the lava's light is a SECOND, ADDITIVE PASS:
--   * HEAT SOURCES from the room: every lava surface (fx.lava rects, sampled), every magma fall (fx.falls, up its
--     height), the glowing cracks, the warm glows (lava.glows), the hot sluice channels;
--   * each vertex of the room's rock (plus/lava/LavaRock's heightfield, LightCave's sculpted shell, the disc rocks)
--     and of a FLOOR GRID over the walk gets the sources' light: wrap-lambert on its normal (the side facing the lava
--     takes it, the far side stays in the cool ambient), a soft fall-off, capped;
--   * the pass draws those triangles again with their own picture (so the light shows the rock's grain, not a fog) in
--     additive blend, the light flickering with the lava (a slow wave + a fast shiver in the shader);
--   * HEAT SHIMMER: soft warm puffs rising off the lava and the falls, swaying and fading.
-- Built once per room object (the meshes are static); drawn from LavaLook.draw3d. Pure helpers (sources / lightAt)
-- are tested. Original code and shaders, no disc data (the pictures are the room's own, by reference).

local M = {}
M.stats = { builds = 0, sources = 0, tris = 0, floorTris = 0, ms = 0, draws = 0 }
M.GAIN = 0.9
M.COLOUR = { 1.0, 0.48, 0.17 }
M.R = 60          -- the fall-off radius (u)
M.CAP = 1.25
local sqrt, floor, min, max, abs, sin, cos = math.sqrt, math.floor, math.min, math.max, math.abs, math.sin, math.cos

-- ---- the sources (pure) -------------------------------------------------------------------------------------------
function M.sources(room)
  local out = {}
  if type(room) ~= "table" then return out end
  local g = room.ground or {}
  local sink = g.terrain and g.terrain.sink or 9
  local fx = room.fx or {}
  for _, r in ipairs(fx.lava or {}) do
    local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
    local y = (r[5] or 0) - sink + 8
    local nx, nz = max(1, math.ceil((x1 - x0) / 36)), max(1, math.ceil((z1 - z0) / 36))
    local I = r.glow or 0.32
    for i = 0, nx - 1 do
      for j = 0, nz - 1 do
        out[#out + 1] = { x0 + (i + 0.5) * (x1 - x0) / nx, y, z0 + (j + 0.5) * (z1 - z0) / nz, I }
      end
    end
  end
  -- falls: { x0, x1, z, top, foot, face = +-1 }
  for _, fl in ipairs(fx.falls or {}) do
    local x0, x1, z, top, foot = fl[1], fl[2], fl[3], fl[4] or 60, fl[5] or 0
    local face = fl.face or 1
    local n = max(1, math.ceil(abs(x1 - x0) / 22))
    local m = max(1, math.ceil(abs(top - foot) / 28))
    for i = 0, n - 1 do
      for k = 0, m do
        out[#out + 1] = { x0 + (i + 0.5) * (x1 - x0) / n, foot + (top - foot) * k / m, z + face * 6, 0.55 }
      end
    end
  end
  local lv = room.lava or {}
  for _, ck in ipairs(lv.cracks or {}) do
    local pts = ck.pts or {}
    for i = 1, #pts - 1 do
      out[#out + 1] = { (pts[i][1] + pts[i + 1][1]) / 2, (ck.y or 0) + 3, (pts[i][2] + pts[i + 1][2]) / 2, 0.22 }
    end
  end
  for _, gl in ipairs(lv.glows or {}) do
    local c = gl.c or { 1, 0.5, 0.15 }
    if (c[1] or 0) > 0.8 and (c[3] or 0) < 0.4 and gl.when == nil then out[#out + 1] = { gl[1], gl[2], gl[3], (gl.a or 0.4) * 0.8 } end
  end
  for _, ch in ipairs(lv.channels or {}) do
    if not ch.solid and not (fx.lava and #fx.lava > 0) then
      out[#out + 1] = { (ch.x0 + ch.x1) / 2, -2, (ch.z0 + ch.z1) / 2, 0.6 }
    end
  end
  return out
end

-- a spatial bucket of the sources (100 u cells) for the light sums
function M.bucket(src, size)
  size = size or 100
  local B = { size = size }
  for _, s in ipairs(src) do
    local i, j = floor(s[1] / size), floor(s[3] / size)
    local k = i .. ":" .. j
    B[k] = B[k] or {}
    B[k][#B[k] + 1] = s
  end
  return B
end
-- the lava's light on a point with normal n (wrap-lambert, soft fall-off, capped)
function M.lightAt(B, x, y, z, nx, ny, nz)
  local size = B.size
  local ci, cj = floor(x / size), floor(z / size)
  local W = 0
  local R2 = M.R * M.R
  for di = -2, 2 do
    for dj = -2, 2 do
      local list = B[(ci + di) .. ":" .. (cj + dj)]
      if list then
        for _, s in ipairs(list) do
          local dx, dy, dz = s[1] - x, s[2] - y, s[3] - z
          local d2 = dx * dx + dy * dy + dz * dz
          if d2 < 62500 then
            local d = sqrt(d2) + 1e-6
            local lam = (dx * nx + dy * ny + dz * nz) / d
            lam = max(0, lam * 0.75 + 0.25)
            W = W + s[4] * lam / (1 + d2 / R2)
          end
        end
      end
    end
  end
  return min(M.CAP, W)
end

-- ---- the meshes ----------------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local SH = [[
varying vec3 vWorld;
#ifdef PIXEL
uniform float t; // and2: each uniform only in its stage (both-stage = highp vs mediump: GLES refuses to link)
uniform float gain;
#endif
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    p.z -= 5.4e-5 * p.w; // cpzf2: the rock's own triangles once more: over the highest depth rank a layer can have (ZBias), else the light came and went in patches
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 alb = Texel(tex, uv).rgb;
    float wave = 0.86 + 0.14 * sin(t * 1.7 + vWorld.x * 0.031 + vWorld.z * 0.027);
    float shiver = 0.94 + 0.06 * sin(t * 9.0 + vWorld.x * 0.13 - vWorld.z * 0.11);
    vec3 c = (alb * 1.25 + vec3(0.06, 0.02, 0.0)) * color.rgb * wave * shiver * gain;
    return vec4(c, 1.0);
}
#endif
]]
local shader
local function sh()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, SH)
    shader = ok and s or false
    if not ok then M.lastShaderError = tostring(s) end
  end
  return shader or nil
end

M.SKIP = { floor = true, plate = true, decal = true }
local function wantPart(p)
  local s = tostring(p.surface or "")
  if s:find("floor") or s:find("plate") or s:find("decal") or s:find("water") or s:find("lava") and s ~= "lava_rock" then return false end
  return true
end
M.wantPart = wantPart

-- the light pass for one room object: { byTex = { [tex] = mesh }, tris } (built from the dressed parts + a floor grid)
function M.build(f, room, parts)
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local src = M.sources(room)
  local out = { meshes = {}, tris = 0, floorTris = 0, sources = #src }
  if #src == 0 then return out end
  local B = M.bucket(src)
  local C = M.COLOUR
  local byTex = {}
  local function emit(tex, list) byTex[tex] = byTex[tex] or {}; local L = byTex[tex]; for _, q in ipairs(list) do L[#L + 1] = q end end
  -- the dressed parts' triangles (12 numbers per vertex)
  for _, p in ipairs(parts or {}) do
    if p.tex and type(p.verts) == "table" and wantPart(p) then
      local v = p.verts
      local n = floor(#v / 12)
      local tri = {}
      -- the perimeter shell is tall and far from most lava: a softer share, so the cavern stays moody (the lit rock is the
      -- sculpted rock round the walk)
      local share = (p.surface == "light_cave" or p.surface == "light_cave_top") and 0.5 or ((p.surface == "lava_rock") and 1.0 or 0.8)
      for i = 0, n - 3, 3 do
        local ok = false
        local q = {}
        local long = false
        for k = 0, 2 do
          local b = (i + k) * 12
          local x, y, z = v[b + 1], v[b + 2], v[b + 3]
          local W = M.lightAt(B, x, y, z, v[b + 10] or 0, v[b + 11] or 1, v[b + 12] or 0) * share
          if W > 0.02 then ok = true end
          q[k + 1] = { x, y, z, v[b + 4], v[b + 5], C[1] * W, C[2] * W, C[3] * W, 1 }
        end
        local a, b2, c = q[1], q[2], q[3]
        if (a[1] - b2[1]) ^ 2 + (a[3] - b2[3]) ^ 2 + (a[2] - b2[2]) ^ 2 > 90 * 90 or (a[1] - c[1]) ^ 2 + (a[3] - c[3]) ^ 2 + (a[2] - c[2]) ^ 2 > 90 * 90 then long = true end
        if ok and not long then tri[#tri + 1] = a; tri[#tri + 1] = b2; tri[#tri + 1] = c; out.tris = out.tris + 1 end
      end
      if #tri > 0 then emit(p.tex, tri) end
    end
  end
  -- the floor grid over the walk (the walk cells of the sculpted rock's grid, or every cell clear of the blocks)
  local g = room.ground or {}
  local D = require("src.colosseum.plus.hm.HmDress")
  local S = g.dress and g.dress.floor and D.resolve(f, g.dress.floor)
  local R = room._lavaRock
  if S and g.x0 then
    local cell = 8
    local tile = (g.dress.floor.tile or 40) * 1.4
    local rect = S.rect
    local coll = f and f.coll
    local function uv(x, z)
      local U, V = x / tile, z / tile
      local a, b = U % 2, V % 2
      if a > 1 then a = 2 - a end
      if b > 1 then b = 2 - b end
      return rect[1] + (rect[2] - rect[1]) * a, rect[4] - (rect[4] - rect[3]) * b
    end
    local function walk(x, z)
      if R then
        local i, j = floor((x - R.x0) / R.C), floor((z - R.z0) / R.C)
        if i >= 0 and j >= 0 and i < R.ni and j < R.nj then return R.kind[j][i] == 0 end
      end
      for _, b in ipairs(g.blocks or {}) do if x > b[1] and x < b[3] and z > b[2] and z < b[4] then return false end end
      return true
    end
    local function fy(x, z)
      local h = 0
      if coll and coll.floorAt then local ok, y = pcall(coll.floorAt, coll, x, z, 1e4, 0); if ok and y then h = y end end
      return h + 0.35
    end
    local tri = {}
    for z = g.z0, g.z1 - cell, cell do
      for x = g.x0, g.x1 - cell, cell do
        local cx, cz = x + cell / 2, z + cell / 2
        if walk(cx, cz) then
          local Wc = M.lightAt(B, cx, fy(cx, cz), cz, 0, 1, 0)
          if Wc > 0.02 then
            local corners = { { x, z }, { x + cell, z }, { x + cell, z + cell }, { x, z + cell } }
            local q = {}
            for k, c in ipairs(corners) do
              local y = fy(c[1], c[2])
              local W = M.lightAt(B, c[1], y, c[2], 0, 1, 0)
              local u, vv = uv(c[1], c[2])
              q[k] = { c[1], y, c[2], u, vv, C[1] * W, C[2] * W, C[3] * W, 1 }
            end
            for _, k in ipairs({ 1, 2, 3, 1, 3, 4 }) do tri[#tri + 1] = q[k] end
            out.floorTris = out.floorTris + 2
          end
        end
      end
    end
    if #tri > 0 then emit(S.tex, tri) end
  end
  if love and love.graphics then
    for tex, list in pairs(byTex) do
      -- (a dressed part names its picture; the field's texture cache holds the image)
      local img = tex
      if type(tex) == "string" then local okI, im = pcall(function() return f.texCache and f.texCache:get(tex) end); img = okI and im or nil end
      if img and type(img) ~= "string" then
        local ok, mesh = pcall(love.graphics.newMesh, FMT, list, "triangles", "static")
        if ok and mesh then mesh:setTexture(img); out.meshes[#out.meshes + 1] = mesh end
      else M.stats.noTex = (M.stats.noTex or 0) + 1 end
    end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.sources, M.stats.tris, M.stats.floorTris = #src, out.tris, out.floorTris
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return out
end

-- ---- the state: the parts of the last room built (from the LegendLook.extend wrapper), the pass per room object -------
M.pending = nil
function M.capture(f, parts)
  local pr = f and f.rec and f.rec.plusRoom
  if not (pr and pr.lava) then return end
  M.pending = { f = f, rec = f.rec, parts = parts }
end

local cache = setmetatable({}, { __mode = "k" })
function M.draw3d(st, f, vp, t)
  if M.OFF then return end
  local pr = f and f.rec and f.rec.plusRoom
  if not (pr and pr.lava) then return end
  local c = cache[f]
  if not c or c.rec ~= f.rec then
    local parts = (M.pending and M.pending.rec == f.rec) and M.pending.parts or {}
    local ok, built = pcall(M.build, f, pr, parts)
    if not ok then M.lastError = tostring(built); built = { meshes = {} } end
    c = { rec = f.rec, pass = built }
    cache[f] = c
    M.pending = nil
  end
  local s = sh()
  if not s or #c.pass.meshes == 0 then return end
  local g = love.graphics
  g.push("all")
  g.setShader(s)
  s:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  s:send("flipY", -1)
  s:send("t", t or 0)
  s:send("gain", (pr.lava.glowGain or M.GAIN))
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", false)
  g.setBlendMode("add")
  g.setColor(1, 1, 1, 1)
  for _, m in ipairs(c.pass.meshes) do g.draw(m) end
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

-- heat shimmer: soft warm puffs rising off the lava (billboards; fills the additive list of LavaLook's pass)
function M.shimmer(room, t, bill)
  local src = room._glowSrc
  if not src then src = M.sources(room); room._glowSrc = src end
  local n = 0
  for i, s in ipairs(src) do
    if s[4] >= 0.6 and i % 2 == 0 then
      local ph = (t * 0.33 + i * 0.137) % 1
      local rise = ph * 46
      local sway = sin(t * 0.9 + i) * 5
      local a = 0.11 * sin(ph * math.pi)
      bill(s[1] + sway, s[2] + 6 + rise, s[3], 14 + ph * 16, 1.0, 0.45, 0.16, a)
      n = n + 1
    end
  end
  return n
end

return M
