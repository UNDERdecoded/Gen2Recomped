-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro4): ORIGINAL library models (.glb, made in Blender by
-- tools/colosseum_plus/assets/make_library_models_*.py; vertex-coloured, no disc data) drawn by the cinematic's own lit
-- renderer (CpiGfx geometry). The .glb is read with PlusModelImport's glTF reader (parseGlb / accessor); COLOR_0 (the
-- baked light, linear) goes to sRGB like PlusModelImport does for the field. Each file is parsed once per play.
--   CpiGlb.load(id)                       -> { tris, min, max } or nil, err   (src/colosseum/plus/data/models/<id>.glb)
--   CpiGlb.add(geo, id, x, y, z, rotDeg, scale, opts)   bake one placed copy into a CpiGfx geo (opts.tint, opts.emit,
--                                          opts.sink = drop by this many model units); returns true when drawn
-- Model axes: glTF Y up; the Blender front (-Y) is glTF +Z. rotDeg turns about Y (0 = the front faces +Z).

local M = {}
M.DIR = "src/colosseum/plus/data/models/"
M.stats = { loaded = 0, fails = 0, err = nil }
local cache = {}

local function toSrgb(c)
  c = math.max(0, math.min(1, c or 0))
  if c <= 0.0031308 then return c * 12.92 end
  return 1.055 * c ^ (1 / 2.4) - 0.055
end

-- quaternion (x, y, z, w) rotate
local function qrot(q, x, y, z)
  local qx, qy, qz, qw = q[1], q[2], q[3], q[4]
  local tx = 2 * (qy * z - qz * y); local ty = 2 * (qz * x - qx * z); local tz = 2 * (qx * y - qy * x)
  return x + qw * tx + (qy * tz - qz * ty), y + qw * ty + (qz * tx - qx * tz), z + qw * tz + (qx * ty - qy * tx)
end

function M.load(id)
  if cache[id] ~= nil then return cache[id] or nil, M.stats.err end
  local ok, res = pcall(function()
    local Imp = require("src.colosseum.plus.PlusModelImport")
    local bytes = love.filesystem.read(M.DIR .. id .. ".glb")
    if not bytes then error("no file " .. id) end
    local g, err = Imp.parseGlb(bytes)
    if not g then error(tostring(err)) end
    local j = g.json
    local tris = {}
    local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
    for _, node in ipairs(j.nodes or {}) do
      local mesh = node.mesh and j.meshes[node.mesh + 1]
      if mesh then
        local T, R, S = node.translation or { 0, 0, 0 }, node.rotation or { 0, 0, 0, 1 }, node.scale or { 1, 1, 1 }
        for _, prim in ipairs(mesh.primitives or {}) do
          local A = prim.attributes or {}
          local pos = Imp.accessor(g, A.POSITION)
          local nrm = A.NORMAL and Imp.accessor(g, A.NORMAL)
          local col, cc
          if A.COLOR_0 then col, cc = Imp.accessor(g, A.COLOR_0) end
          local idx = prim.indices ~= nil and Imp.accessor(g, prim.indices) or nil
          local nv = #pos / 3
          if not idx then idx = {}; for k = 1, nv do idx[k] = k - 1 end end
          local vs = {}
          for k = 0, nv - 1 do
            if k % 96 == 0 and M.onStep then M.onStep() end -- cpcmod1: a spread build (CpcWorld.tick) may pause here
            local x, y, z = pos[k * 3 + 1] * S[1], pos[k * 3 + 2] * S[2], pos[k * 3 + 3] * S[3]
            x, y, z = qrot(R, x, y, z)
            x, y, z = x + T[1], y + T[2], z + T[3]
            local nx, ny, nz = 0, 1, 0
            if nrm then nx, ny, nz = qrot(R, nrm[k * 3 + 1], nrm[k * 3 + 2], nrm[k * 3 + 3]) end
            local r, gg, b = 1, 1, 1
            if col then r, gg, b = toSrgb(col[k * cc + 1]), toSrgb(col[k * cc + 2]), toSrgb(col[k * cc + 3]) end
            vs[k] = { x, y, z, nx, ny, nz, r, gg, b }
            mn[1], mn[2], mn[3] = math.min(mn[1], x), math.min(mn[2], y), math.min(mn[3], z)
            mx[1], mx[2], mx[3] = math.max(mx[1], x), math.max(mx[2], y), math.max(mx[3], z)
          end
          for k = 1, #idx - 2, 3 do tris[#tris + 1] = { vs[idx[k]], vs[idx[k + 1]], vs[idx[k + 2]] } end
        end
      end
    end
    return { tris = tris, min = mn, max = mx }
  end)
  if ok then cache[id] = res; M.stats.loaded = M.stats.loaded + 1; return res end
  cache[id] = false
  M.stats.fails = M.stats.fails + 1; M.stats.err = tostring(res)
  return nil, M.stats.err
end

function M.add(geo, id, x, y, z, rotDeg, scale, opts)
  local m = M.load(id)
  if not (m and geo) then return false end
  opts = opts or {}
  local a = math.rad(rotDeg or 0)
  local c, s = math.cos(a), math.sin(a)
  local k = scale or 1
  local tint, emit, sink = opts.tint, opts.emit or 0, (opts.sink or 0)
  local v = geo.v
  for n, t in ipairs(m.tris) do
    if n % 128 == 0 and M.onStep then M.onStep() end -- cpcmod1
    for i = 1, 3 do
      local p = t[i]
      local px, py, pz = p[1] * k, (p[2] - sink) * k, p[3] * k
      -- turn about Y: the model's +Z front to (sin a, 0, cos a)
      local wx, wz = px * c + pz * s, -px * s + pz * c
      local nx, nz = p[4] * c + p[6] * s, -p[4] * s + p[6] * c
      local r, g, b = p[7], p[8], p[9]
      if tint then r, g, b = r * tint[1], g * tint[2], b * tint[3] end
      v[#v + 1] = { x + wx, y + py, z + wz, nx, p[5], nz, r, g, b, emit }
    end
  end
  return true
end

function M.clear() cache = {} end

return M
