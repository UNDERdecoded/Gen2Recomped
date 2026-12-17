-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MULTI-TEXTURE TOBJ CHAIN AT IMPORT (graphics round 11). No love.* here.
--
-- An MObj's TObjs form a chain (MObjDesc +0x08, TObjDesc +0x04 next). HsdScene draws two of them:
-- the base map (first UV TObj) and the environment map (first REFLECTION / HIGHLIGHT TObj). On the
-- disc 488 MObjs (108 DATs: 44 POKeMON incl. Spinda, Groudon, Rayquaza, Magcargo; rooms such as
-- the Realgam domes, the magma / cloud stages) carry more: up to five further TObjs, each with its
-- own texture, its own UV set (TObjDesc +0x0C: GX_TG_TEX0 + n -> the vertex's TEXn attribute),
-- texture matrix, colour / alpha map op (flags >> 16 / >> 20), blending (+0x44) and TEV desc
-- (+0x58). Spinda's head: base REPLACE (TEX0), ALPHA_MASK (TEX1, an I8 mask whose colour is the
-- TEV's KONST), MODULATE (TEX2), MODULATE (TEX3), ALPHA_MASK (TEX4: the 64x320 eye strip, scale 1,5).
-- The port drew only the base map: Spinda had no eyes.
--
-- What this records (scratch census gfx11/lua/census11.lua over all 1,805 model DATs: extra TObjs
-- are UV-coord DIFFUSE-lightmap layers with colour ops ALPHA_MASK / BLEND / MODULATE / ADD and
-- alpha ops NONE / MODULATE, 28 SPECULAR-lightmap BLEND layers, 17 EXT-lightmap REFLECTION ADD
-- layers; none comes before the base map in the chain; sets TEX1 - TEX5 used):
--   * per material: the extra layers in chain order (at most M.MAX; bump TObjs, the base and the
--     environment map excluded), each { texture, flags, src, texmap id, blending, matrix, wrap,
--     TEV desc bytes when its colour stage is active }
--   * per vertex: the UV pair each layer reads, in layer order (slot k = layer k's set), so the
--     renderer needs two vec4 attributes whatever sets a material uses
-- The material key gets the layers' textures + flags + matrices + sets, so MObjs that differ only
-- in a third TObj never share a material.
--
-- .cmdl TRAILER (appended after the last section; Cmdl.parse ignores trailing bytes, and a model
-- without layers is byte-identical to before):
--   "GXL2", u32 version 2, u32 vertex count, u32 entry count,
--   vertex count x 8 f32 (slot 1..4 u, v),
--   entries: u32 material (1-based, Cmdl.build's order), u32 layer count, u8 x4 the material's
--   specular colour, f32 its shininess, u32 the MObj render mode, per layer 80 bytes:
--     i32 texture slot (-1 none), u32 TObj flags, u32 src (GX_TG_TEX0 = 4), u32 texmap id,
--     f32 blending, f32 uv scale s, t, f32 translate s, t, u32 wrap s, t, u32 TEV present,
--     32 bytes TEV desc (as on the disc; zeros when absent)
--   then u32 offset of "GXL2", "GXLT".
-- Hooks ("-- gfx"): HsdScene (meshFor + decodePObj), CmdlFormat.build. Run time: render/gfx/GfxLayers.

local M = {}
M.MAX = 4
M.VERSION = 2
M.LAYER = 80
M.stats = { mobjs = 0, layers = 0, dropped = 0, specular = 0, models = 0 }

local floor = math.floor
local char, byte = string.char, string.byte

local function bit(v, b) return floor(v / b) % 2 == 1 end

-- HSD TObj flag fields
function M.coord(f) return f % 16 end
function M.lightmap(f) return floor(f / 16) % 32 end
function M.colorOp(f) return floor(f / 65536) % 16 end
function M.alphaOp(f) return floor(f / 0x100000) % 16 end
function M.isBump(f) return bit(f, 0x1000000) end

-- the extra layers of an MObj: nil, or { key = "...", list = { layer... } }.
-- baseT / envT: the TObjs HsdScene's meshFor picked; readTex(tobj) -> its texture record (or nil)
function M.layers(dat, mobj, baseT, envT, readTex)
  local t, g = dat:ptr(mobj + 8), 0
  local list, keys = nil, nil
  while t and g < 8 do
    g = g + 1
    local f = dat:u32(t + 0x40) or 0
    if t ~= baseT and t ~= envT and not M.isBump(f) then
      local lm = M.lightmap(f)
      local co = M.coord(f)
      -- the DIFFUSE, SPECULAR and EXT chains are drawn; an AMBIENT-only layer is not (none on the disc)
      local drawn = (bit(lm, 1) or bit(lm, 2) or bit(lm, 8) or lm == 0) and (co == 0 or co == 1 or co == 2)
      if bit(lm, 2) and not bit(lm, 1) then M.stats.specular = M.stats.specular + 1 end
      if not drawn then
        M.stats.dropped = M.stats.dropped + 1
      elseif list and #list >= M.MAX then
        M.stats.dropped = M.stats.dropped + 1
      else
        local tex = readTex(t)
        if tex then
          local tevBytes
          local tev = dat:ptr(t + 0x58)
          if tev and floor((dat:u32(tev + 0x1C) or 0) / 0x40000000) > 0 then tevBytes = dat:bytes(tev, 0x20) end
          local L = {
            tex = tex, flags = f, src = dat:u32(t + 0x0C) or 4, id = dat:u32(t + 8) or 0,
            blend = dat:f32(t + 0x44) or 0, tev = tevBytes,
          }
          list = list or {}
          keys = keys or {}
          list[#list + 1] = L
          keys[#keys + 1] = table.concat({ tex.image and tex.image.key or "?", f, L.src, ("%.4f"):format(L.blend),
            tex.wrapS or 0, tex.wrapT or 0, tex.repeatS or 1, tex.repeatT or 1, tostring(tex.scaleS), tostring(tex.scaleT),
            tostring(tex.transS), tostring(tex.transT), tevBytes and (tevBytes:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) or "-" }, ",")
        end
      end
    end
    t = dat:ptr(t + 4)
  end
  if not list then return nil end
  M.stats.mobjs = M.stats.mobjs + 1
  M.stats.layers = M.stats.layers + #list
  -- the material's specular colour (+0x08) and shininess (+0x10): the SPECULAR chain starts there
  local matp = dat:ptr(mobj + 0x0C)
  if matp then
    list.spec = { dat:u8(matp + 8), dat:u8(matp + 9), dat:u8(matp + 10), dat:u8(matp + 11) }
    list.shininess = dat:f32(matp + 0x10) or 0
    if list.shininess ~= list.shininess then list.shininess = 0 end
    keys[#keys + 1] = table.concat(list.spec, ",") .. "," .. ("%.4f"):format(list.shininess)
  end
  list.renderMode = dat:u32(mobj + 4) or 0
  return { key = "|L" .. table.concat(keys, ";"), list = list }
end

-- models/MatAnimImport: which extra layer (1..MAX) a TObj is, by M.layers' rule; nil = not one
function M.layerIndex(dat, mobj, tobj, baseT, envT)
  local t, g, k = dat:ptr(mobj + 8), 0, 0
  while t and g < 8 do
    g = g + 1
    local f = dat:u32(t + 0x40) or 0
    if t ~= baseT and t ~= envT and not M.isBump(f) then
      local lm, co = M.lightmap(f), M.coord(f)
      if (bit(lm, 1) or bit(lm, 2) or bit(lm, 8) or lm == 0) and (co == 0 or co == 1 or co == 2) and dat:ptr(t + 0x4C) then
        k = k + 1
        if k > M.MAX then return nil end
        if t == tobj then return k end
      end
    end
    t = dat:ptr(t + 4)
  end
  return nil
end

-- decodePObj: the UV pairs one vertex gives its material's layers, slot k = layer k's set.
-- xuv: [2n-1], [2n] = TEXn (n 1..7) as read, or false; u0, t0 = TEX0
function M.slots(layers, xuv, u0, t0)
  local out = { 0, 0, 0, 0, 0, 0, 0, 0 }
  for k = 1, math.min(#layers, M.MAX) do
    local n = (layers[k].src or 4) - 4
    local u, v = 0, 0
    if n == 0 then u, v = u0 or 0, t0 or 0
    elseif xuv and n >= 1 and n <= 7 then u, v = xuv[n * 2 - 1] or 0, xuv[n * 2] or 0 end
    if u ~= u then u = 0 end
    if v ~= v then v = 0 end
    out[k * 2 - 1], out[k * 2] = u, v
  end
  return out
end

-- ---- CmdlFormat.build side -----------------------------------------------------------------------
local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end

local function u32le(v) v = v % 4294967296; return char(v % 256, floor(v / 256) % 256, floor(v / 65536) % 256, floor(v / 16777216) % 256) end
local function u32at(s, o) local a, b, c, d = byte(s, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216 end

-- res: HsdScene result -> a build state, or nil when no mesh has layers (the build is unchanged)
function M.begin(res)
  local any = false
  for _, m in ipairs(res.meshes or {}) do if m.layers and m.uvx then any = true; break end end
  if not any then return nil end
  local F = require("src.colosseum.CmdlFormat")
  local st = { uv = {}, mats = {} }
  local f32le = F.f32le
  local cacheKey = setmetatable({}, { __mode = "k" })
  -- the dedupe key part: the 8 floats packed
  function st.key(ux)
    local s = cacheKey[ux]
    if s then return s end
    s = f32le(ux[1]) .. f32le(ux[2]) .. f32le(ux[3]) .. f32le(ux[4]) .. f32le(ux[5]) .. f32le(ux[6]) .. f32le(ux[7]) .. f32le(ux[8])
    cacheKey[ux] = s
    return s
  end
  -- a new output vertex (1-based count after the add)
  function st.put(n, ux)
    if ux then st.uv[n] = st.key(ux) end
  end
  -- a material with layers: texture slots registered now (before the names table is written)
  function st.mat(index, layers, slotFor)
    local rows = {}
    for k = 1, math.min(#layers, M.MAX) do
      local L = layers[k]
      local tex = L.tex
      local slot = slotFor(tex)
      local us, ut = 1, 1
      if tex.repeatS and tex.scaleS and math.abs(tex.scaleS) > 1e-6 then us = tex.repeatS / tex.scaleS end
      if tex.repeatT and tex.scaleT and math.abs(tex.scaleT) > 1e-6 then ut = tex.repeatT / tex.scaleT end
      local ts, tt = tex.transS or 0, tex.transT or 0
      if ts ~= ts then ts = 0 end
      if tt ~= tt then tt = 0 end
      rows[#rows + 1] = u32le(slot < 0 and 0xFFFFFFFF or slot) .. u32le(L.flags or 0) .. u32le(L.src or 4) .. u32le(L.id or 0)
        .. f32le(L.blend == L.blend and L.blend or 0) .. f32le(us) .. f32le(ut) .. f32le(ts) .. f32le(tt)
        .. u32le(tex.wrapS or 1) .. u32le(tex.wrapT or 1) .. u32le(L.tev and 1 or 0)
        .. ((L.tev and #L.tev == 32) and L.tev or string.rep("\0", 32))
    end
    local sp = layers.spec or { 0, 0, 0, 0 }
    st.mats[#st.mats + 1] = u32le(index) .. u32le(#rows) .. char(sp[1] % 256, sp[2] % 256, sp[3] % 256, sp[4] % 256)
      .. f32le(layers.shininess or 0) .. u32le(layers.renderMode or 0) .. table.concat(rows)
  end
  local ZERO = string.rep("\0", 32)
  function st.trailer(bytes, vcount)
    if #st.mats == 0 then return bytes end
    local parts = {}
    for i = 1, vcount do parts[i] = st.uv[i] or ZERO end
    local start = #bytes
    M.stats.models = M.stats.models + 1
    return bytes .. "GXL" .. M.VERSION .. u32le(M.VERSION) .. u32le(vcount) .. u32le(#st.mats) .. table.concat(parts) .. table.concat(st.mats)
      .. u32le(start) .. "GXLT"
  end
  return st
end

-- ---- run time: the trailer ------------------------------------------------------------------------
-- bytes: an uncompressed .cmdl -> nil, or { vcount, uvOffset (0-based), entries = { [material] = { layer... } } }
function M.parse(bytes)
  if type(bytes) ~= "string" or #bytes < 24 or bytes:sub(-4) ~= "GXLT" then return nil end
  local F = require("src.colosseum.CmdlFormat")
  local f32at = F.f32at
  local start = u32at(bytes, #bytes - 8)
  if start + 16 > #bytes or bytes:sub(start + 1, start + 4) ~= "GXL" .. M.VERSION then return nil end
  local vcount, ne = u32at(bytes, start + 8), u32at(bytes, start + 12)
  local uvOff = start + 16
  local o = uvOff + vcount * 32
  if o > #bytes - 8 then return nil end
  local out = { vcount = vcount, uvOffset = uvOff, entries = {} }
  for _ = 1, math.min(ne, 65535) do
    if o + 20 > #bytes - 8 then break end
    local mat, n = u32at(bytes, o), u32at(bytes, o + 4)
    local list = { spec = { byte(bytes, o + 9, o + 12) }, shininess = f32at(bytes, o + 12), renderMode = u32at(bytes, o + 16) }
    o = o + 20
    for k = 1, math.min(n, M.MAX) do
      if o + M.LAYER > #bytes - 8 then return out end
      local slot = u32at(bytes, o)
      local L = {
        slot = slot ~= 0xFFFFFFFF and slot or nil, flags = u32at(bytes, o + 4), src = u32at(bytes, o + 8), id = u32at(bytes, o + 12),
        blend = f32at(bytes, o + 16), uvScale = { f32at(bytes, o + 20), f32at(bytes, o + 24) },
        trans = { f32at(bytes, o + 28), f32at(bytes, o + 32) }, wrapS = u32at(bytes, o + 36), wrapT = u32at(bytes, o + 40),
        k = k,
      }
      if u32at(bytes, o + 44) == 1 then L.tev = bytes:sub(o + 49, o + 80) end
      L.colorOp, L.alphaOp, L.coord, L.lightmap = M.colorOp(L.flags), M.alphaOp(L.flags), M.coord(L.flags), M.lightmap(L.flags)
      list[k] = L
      o = o + M.LAYER
    end
    out.entries[mat] = list
  end
  return out
end

return M
