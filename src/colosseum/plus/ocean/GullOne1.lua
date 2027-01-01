-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- waterspeed (2026-12-31): A MODEL OF MANY MATERIALS AS ONE. The WINGULL over the sea are the player's own disc model: 7 materials, so 7
-- draws a bird. Here its pictures are laid side by side into one (at run time, on the GPU, from what the game has loaded), its points told where
-- theirs went, its triangles put in one row: the same bird, the same bones, one draw. Nothing of it is kept or written.
--   M.make(f, m, loose) -> a CmdlMesh-like object that shares m.mesh's bones (pose m.mesh, draw this) | nil, why
-- Only plain solid materials go in; a model with anything else (see-through, mirrored, added light) is left as it is (nil).
local M = {}
M.OFF = false
M.PAD, M.MAX = 4, 1024
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

-- pure: may this part be laid together with others?
function M.plain(p)
  return not (p.translucent or p.blend or p.mask or p.noZUpdate or p.sphere == 1 or p.env or (p.envOp or 0) ~= 0)
end
-- pure: cells { w, h } -> places { x, y } in rows, and the whole's size (powers of two)
function M.pack(cells, W)
  local ix = {}; for i = 1, #cells do ix[i] = i end
  table.sort(ix, function(a, b) if cells[a].h ~= cells[b].h then return cells[a].h > cells[b].h end return a < b end)
  local x, y, row, out = 0, 0, 0, {}
  for _, i in ipairs(ix) do local c = cells[i]
    if c.w > W then return nil end
    if x + c.w > W then x, y, row = 0, y + row, 0 end
    out[i] = { x, y }; x = x + c.w; row = max(row, c.h)
  end
  local H = 1; while H < y + row do H = H * 2 end
  return out, W, H
end

local function build(f, m, loose)
  local src = m.mesh
  local skin = src.skin
  if not (skin and skin.mode == "gpu") then return nil, "not skinned on the GPU" end
  if #src.parts < 2 then return nil, "one part already" end
  local list, lit, left, all = {}, nil, 0, 0
  for i, p in ipairs(src.parts) do
    all = all + p.count
    if lit == nil and M.plain(p) then lit = p.diffuseLit end
    if M.plain(p) and p.diffuseLit == lit then list[#list + 1] = p
    elseif loose then left = left + p.count
    else return nil, "part " .. i .. " is not plain" end
  end
  if left > 0.12 * all or #list < 2 then return nil, "too much of it is not plain" end
  local Cmdl, CM, CS, ffi = require("src.colosseum.CmdlFormat"), require("src.colosseum.render.CmdlMesh"), require("src.colosseum.render.CmdlSkin"), require("ffi")
  local bytes = Cmdl.decompress(f.cache:read(m.rec.file))
  local I = Cmdl.parse(bytes)
  if not (I and I.skin and I.vertexCount == src.vertices) then return nil, "other bytes" end
  local base = ffi.cast("const uint8_t*", bytes)
  local i16, i32 = ffi.cast("const uint16_t*", base + I.indexOffset), ffi.cast("const uint32_t*", base + I.indexOffset)
  local vf = ffi.cast("const float*", base + I.vertexOffset)
  -- where each part's points lie on its picture, and the cell that takes
  local total, cells = 0, {}
  for k, p in ipairs(list) do
    total = total + p.count
    local c = { u0 = 1e9, u1 = -1e9, v0 = 1e9, v1 = -1e9, w = 8, h = 8, iw = 1, ih = 1 }
    if p.image then
      for q = p.first - 1, p.first + p.count - 2 do
        local v = I.indexSize == 2 and i16[q] or i32[q]
        local u, w = vf[v * 7 + 3] * p.uvScale[1] + p.uvOffset[1], vf[v * 7 + 4] * p.uvScale[2] + p.uvOffset[2]
        c.u0, c.u1, c.v0, c.v1 = min(c.u0, u), max(c.u1, u), min(c.v0, w), max(c.v1, w)
      end
      -- (past a clamped edge there is one colour only: no room for it)
      if p.wrapS == "clamp" then c.u0, c.u1, c.cs = max(0, min(1, c.u0)), max(0, min(1, c.u1)), true end
      if p.wrapT == "clamp" then c.v0, c.v1, c.ct = max(0, min(1, c.v0)), max(0, min(1, c.v1)), true end
      c.iw, c.ih = p.image:getDimensions()
      c.x0, c.y0 = floor(c.u0 * c.iw) - M.PAD, floor(c.v0 * c.ih) - M.PAD -- texels of the picture where the cell starts
      c.w, c.h = ceil(c.u1 * c.iw) + M.PAD - c.x0, ceil(c.v1 * c.ih) + M.PAD - c.y0
    end
    cells[k] = c
  end
  local place, W, H
  for _, w in ipairs({ 128, 256, 512, 1024 }) do place, W, H = M.pack(cells, w); if place and H <= w then break end end
  if not place or H > M.MAX then return nil, "pictures too big" end
  -- the picture
  local g = love.graphics
  local cv = g.newCanvas(W, H, { dpiscale = 1, mipmaps = "manual" })
  local quad = g.newMesh({ { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 } }, 4, "fan", "stream")
  local first
  local d0 = g.getStackDepth()
  g.push("all")
  local ok, e = pcall(function()
    g.reset(); g.setCanvas(cv); g.clear(1, 1, 1, 1); g.setBlendMode("replace", "premultiplied")
    for k, p in ipairs(list) do if p.image then
      first = first or p.image
      local c, q = cells[k], place[k]
      local s, t, s1, t1 = c.x0 / c.iw, c.y0 / c.ih, (c.x0 + c.w) / c.iw, (c.y0 + c.h) / c.ih
      p.image:setWrap(p.wrapS, p.wrapT)
      quad:setVertices({ { q[1], q[2], s, t }, { q[1] + c.w, q[2], s1, t }, { q[1] + c.w, q[2] + c.h, s1, t1 }, { q[1], q[2] + c.h, s, t1 } })
      g.setColorMask(true, true, true, not p.noTexAlpha) -- (models/TexAlpha: a picture whose alpha means nothing)
      quad:setTexture(p.image); g.draw(quad)
    end end
  end)
  while g.getStackDepth() > d0 do g.pop() end
  quad:release()
  if not ok then cv:release(); return nil, tostring(e) end
  cv:generateMipmaps()
  if first then cv:setFilter(first:getFilter()); pcall(cv.setMipmapFilter, cv, (first:getMipmapFilter())) end
  -- the points: one for each (point, part) pair
  local vd, sd, id = love.data.newByteData(total * 28), love.data.newByteData(total * 8), love.data.newByteData(total * 2)
  local dst, sk, ix = ffi.cast("uint8_t*", vd:getFFIPointer()), ffi.cast("uint8_t*", sd:getFFIPointer()), ffi.cast("uint16_t*", id:getFFIPointer())
  local df = ffi.cast("float*", dst)
  local nv, ni = 0, 0
  local okG, Gx = pcall(require, "src.colosseum.render.gfx.Gfx")
  local game = okG and Gx.eff and Gx.eff().matColours == "game" or false
  if game and list[1].gxCode == nil then pcall(require("src.colosseum.render.gfx.GfxMaterial").annotate, src) end
  for k, p in ipairs(list) do
    local seen, c, q, df4 = {}, cells[k], place[k], p.diffuse
    for t = p.first - 1, p.first + p.count - 2 do
      local v = I.indexSize == 2 and i16[t] or i32[t]
      local n = seen[v]
      if not n then
        n = nv; nv = nv + 1; seen[v] = n
        if n > 65535 then return nil, "too many points" end
        ffi.copy(dst + n * 28, base + I.vertexOffset + v * 28, 28)
        ffi.copy(sk + n * 8, base + I.skin.offset + v * 8, 8)
        if p.image then
          local u, w = vf[v * 7 + 3] * p.uvScale[1] + p.uvOffset[1], vf[v * 7 + 4] * p.uvScale[2] + p.uvOffset[2]
          if c.cs then u = max(0, min(1, u)) end
          if c.ct then w = max(0, min(1, w)) end
          df[n * 7 + 3], df[n * 7 + 4] = (q[1] + u * c.iw - c.x0) / W, (q[2] + w * c.ih - c.y0) / H
        else df[n * 7 + 3], df[n * 7 + 4] = (q[1] + 4) / W, (q[2] + 4) / H end
        -- the material's colour as the game mixes it (render/gfx/GfxMaterial): both, its own alone, the point's alone
        local cs = game and (p.gxCode or 0) % 3 or 0
        for j = 0, 2 do local a = n * 28 + 20 + j; dst[a] = cs == 2 and dst[a] or floor((cs == 1 and 255 or dst[a]) * min(1, df4[j + 1]) + 0.5) end
        dst[n * 28 + 23] = 255
      end
      ix[ni] = n; ni = ni + 1
    end
  end
  local mesh, smesh = g.newMesh(CM.FORMAT, nv, "triangles", "static"), g.newMesh(CS.FORMAT, nv, "triangles", "static")
  mesh:setVertices(love.data.newDataView(vd, 0, nv * 28)); smesh:setVertices(love.data.newDataView(sd, 0, nv * 8))
  mesh:setVertexMap(id, "uint16")
  mesh:attachAttribute("VertexJoints", smesh); mesh:attachAttribute("VertexWeights", smesh)
  local part = {}; for a, b in pairs(list[1]) do part[a] = b end
  part.first, part.count, part.image, part.wrapS, part.wrapT, part.diffuse, part.uvScale, part.uvOffset = 1, ni, cv, "clamp", "clamp", { 1, 1, 1, 1 }, { 1, 1 }, { 0, 0 }
  part._and1Box, part.gxCode, part.gxDiffuse, part._gxPlain, part.noTexAlpha = nil, 0, nil, nil, nil
  local cull = list[1].cull
  for _, p in ipairs(list) do if p.cull ~= cull then part.cull = 0 end end -- (some two-sided: all are)
  return setmetatable({ info = src.info, parts = { part }, mesh = mesh, skin = skin, vertices = nv, triangles = ni / 3, _gfxFile = src._gfxFile, _smesh = smesh, _atlas = cv }, CM)
end
-- loose: for a picture that is bent and half as fine (the figures in the water): the little that is not plain is left out
function M.make(f, m, loose)
  if M.OFF then return nil, "off" end
  local ok, o, why = pcall(build, f, m, loose)
  M.err = not ok and tostring(o) or why
  return ok and o or nil, M.err
end
function M.free(o)
  if not o then return end
  for _, k in ipairs({ "mesh", "_smesh", "_atlas" }) do if o[k] then pcall(o[k].release, o[k]); o[k] = nil end end
end
return M
