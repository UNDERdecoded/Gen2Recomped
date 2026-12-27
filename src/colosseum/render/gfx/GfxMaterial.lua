-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE GAME'S MATERIAL COLOUR RULES (graphics round 3: MATERIAL COLOURS = GAME RULES).
--
-- Round 2 drew every material as texel x vertex colour x material diffuse.
-- The GameCube's colour channel takes ONE material colour source - the
-- channel's register (the material's diffuse) or the vertex colour - and,
-- when the material is lit, multiplies it by the clamped light sum
-- (GXSetChanCtrl's mat_src; the game's render-state code at 0x800D892C picks
-- GX_SRC_REG or GX_SRC_VTX from one flag and calls GXSetChanCtrl
-- (0x800BA6F4) from its flush 0x800D923C). The MObj render mode says which:
--   bits 0-1  1 = the material colour (CONSTANT), 2 = the vertex colour
--             (VERTEX), 3 = both, 0 = both (kept as round 2)
--   bit 2     lit (DIFFUSE): x the clamped light sum (unchanged here)
--   bits 13-14 alpha: 0 follows the colour's source, 1 the material's, 2 the
--             vertex's, 3 both
-- What the disc shows (the Cipher lab garage B2, scratch survey): lit
-- materials with VERTEX whose diffuse is 128 grey or orange-brown carry the
-- already-darkened colour in their vertex colours (vertex 88,52,0 under a
-- diffuse of 153,76,0); CONSTANT materials whose vertex colours repeat the
-- diffuse darker (196,22,22 under 255,0,0). Multiplying both darkened those
-- surfaces twice. With GAME RULES only the named source is used.
--
-- How it reaches the shader without new per-part uniforms: CmdlMesh.draw
-- sends `diffuse` per part; while a draw runs, each part's diffuse is
-- swapped for an encoded copy (alpha + 2 x (code + 1), code = colour source
-- + 3 x alpha source) and the shader (CM.PIXEL patched by patchPixel) decodes
-- it. The shadow pass and a disabled runtime keep the plain shader and the
-- plain diffuse.

local M = {}
M.stats = { parts = 0, encoded = 0, patched = 0 }
-- xd40b32 (XD's recall lightning stayed lit ~40 ticks past Dolphin's): M.with re-encoded a part only when its diffuse
-- TABLE changed. models/MatAnim keeps two buffers per part and swaps on every write, but a material animated by two
-- (or more) MObj targets in one clip (wzx_monsterball_in#1's bolt material 13: targets 24 + 26) swaps twice a frame
-- and ends on the same table with new values - the encoded copy stayed at the first alpha (0.62) while MatAnim's said
-- 0 (kit xd/bfx12 run b32f: diffuse 0.00 / encoded 4.62). Now the values are compared too (4 numbers, no table made).
-- XD32GMAT=0: the identity test only (before).
M.VALS32 = not (os.getenv and os.getenv("XD32GMAT") == "0")

-- render mode -> code (0 = both / both: round 2's product, nothing to encode)
function M.code(rm)
  rm = math.floor(tonumber(rm) or 0)
  local low = rm % 4
  local cs = (low == 1) and 1 or ((low == 2) and 2 or 0)
  local am = math.floor(rm / 8192) % 4
  local as
  if am == 0 then as = cs elseif am == 1 then as = 1 elseif am == 2 then as = 2 else as = 0 end
  return cs + 3 * as, cs, as
end

-- the encoded diffuse for a code (a new table; nil when the code is 0)
function M.encode(d, code)
  if not code or code == 0 or type(d) ~= "table" then return nil end
  local a = math.max(0, math.min(1, d[4] or 1))
  return { d[1], d[2], d[3], a + 2 * (code + 1) }
end

-- the decode, as Lua (tests): returns r, g, b, a of the material colour for
-- vertex colour v {r,g,b,a} and the sent diffuse s
function M.decode(v, s)
  local k = 0
  local da = s[4]
  if da > 1.5 then k = math.floor(da * 0.5); da = da - 2 * k; k = k - 1 end
  local cs, as = k % 3, math.floor(k / 3)
  local r, g, b
  if cs == 2 then r, g, b = v[1], v[2], v[3]
  elseif cs == 1 then r, g, b = s[1], s[2], s[3]
  else r, g, b = v[1] * s[1], v[2] * s[2], v[3] * s[3] end
  local a
  if as == 2 then a = v[4] elseif as == 1 then a = da else a = v[4] * da end
  return r, g, b, a
end

M.GLSL = [[
vec4 gxMaterial(vec4 colour, vec4 dif)
{
    float k = 0.0;
    if (dif.a > 1.5) { k = floor(dif.a * 0.5); dif.a -= 2.0 * k; k -= 1.0; }
    float cs = mod(k, 3.0);
    float as = floor(k / 3.0 + 0.001);
    vec3 rgb = cs > 1.5 ? colour.rgb : (cs > 0.5 ? dif.rgb : colour.rgb * dif.rgb);
    float al = as > 1.5 ? colour.a : (as > 0.5 ? dif.a : colour.a * dif.a);
    return vec4(rgb, al);
}
]]

-- CM.PIXEL with the material colour going through gxMaterial; nil, why when
-- the line is not found (the plain shader is used then)
function M.patchPixel(src)
  if type(src) ~= "string" then return nil, "no source" end
  local p, n = src:gsub("vec4 c = texel %* colour %* diffuse;", "vec4 c = texel * gxMaterial(colour, diffuse);", 1)
  if n ~= 1 then return nil, "pixel: no material line" end
  local p2, n2 = p:gsub("vec4 effect%(vec4 colour, Image tex, vec2 uv, vec2 screen%)",
    (M.GLSL:gsub("%%", "%%%%")) .. "vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)", 1)
  if n2 ~= 1 then return nil, "pixel: no effect()" end
  return p2
end

-- ---- the parts' render modes (CmdlMesh.fromBytes wrapped) ------------------------------------
function M.annotate(cm)
  local info = cm and cm.info
  if not (info and info.materials and cm.parts) then return 0 end
  local byFirst = {}
  for _, mat in ipairs(info.materials) do byFirst[(mat.first or 0) + 1] = mat.renderMode or 0 end
  local n = 0
  for _, p in ipairs(cm.parts) do
    local rm = byFirst[p.first]
    if rm then
      p.gxMode = rm
      p.gxCode = M.code(rm)
      p.gxDiffuse = M.encode(p.diffuse, p.gxCode)
      if p.gxDiffuse then n = n + 1 end
    end
  end
  M.stats.parts = M.stats.parts + #cm.parts
  M.stats.encoded = M.stats.encoded + n
  return n
end

-- run fn with each part's encoded diffuse in place (the part's own diffuse
-- table is put back afterwards, even on an error). No table is made per
-- draw (JIT-off phones): the parts to swap are listed once per model.
function M.with(cm, fn, a1, a2, a3)
  local parts = cm and cm.parts
  if not parts then return fn(a1, a2, a3) end
  local list = cm._gxList
  if not list then
    if parts[1] and parts[1].gxCode == nil then pcall(M.annotate, cm) end -- loaded before install
    list = {}
    for _, p in ipairs(parts) do if p.gxDiffuse then list[#list + 1] = p end end
    cm._gxList = list
  end
  local n = #list
  if n == 0 then return fn(a1, a2, a3) end
  for i = 1, n do
    local p = list[i]
    local d = p.diffuse
    if d ~= p.gxDiffuse then
      -- a part whose diffuse was replaced after loading (a story fade): re-encode
      if p._gxPlain ~= d or (M.VALS32 and d and (p._gxA ~= d[4] or p._gxR ~= d[1] or p._gxG ~= d[2] or p._gxB ~= d[3])) then -- xd40b32: also when the SAME table's values changed
        p._gxPlain = d; p.gxDiffuse = M.encode(d, p.gxCode)
        if d then p._gxR, p._gxG, p._gxB, p._gxA = d[1], d[2], d[3], d[4] end -- xd40b32
      end
      p.diffuse = p.gxDiffuse
    end
  end
  local ok, r = pcall(fn, a1, a2, a3)
  for i = 1, n do local p = list[i]; if p._gxPlain then p.diffuse = p._gxPlain end end
  if not ok then error(r, 0) end
  return r
end

-- the plain (non-variant) shaders with the rules: nil bucket = static
local classic = {}
function M.classic(bucket)
  local key = bucket or "static"
  local v = classic[key]
  if v == nil then
    v = false
    local CM = require("src.colosseum.render.CmdlMesh")
    local px = M.patchPixel(CM.PIXEL)
    local vx = CM.VERTEX
    if bucket then
      local CS = require("src.colosseum.render.CmdlSkin")
      vx = CS.VERTEX and CS.VERTEX:gsub("NBONES", tostring(bucket * 3)) or nil
    end
    if px and vx then
      local src = require("src.render.ClipSpaceCompat").shader(vx .. px)
      local ok, made = pcall(love.graphics.newShader, src)
      if ok then v = made; M.stats.patched = M.stats.patched + 1
      else print("colosseum gfx material shader: " .. tostring(made)) end
    end
    classic[key] = v
  end
  return v or nil
end

function M.install()
  if M._installed then return end
  M._installed = true
  local CM = require("src.colosseum.render.CmdlMesh")
  local oFrom = CM.fromBytes
  CM.fromBytes = function(...)
    local cm, e = oFrom(...)
    if cm then pcall(M.annotate, cm) end
    return cm, e
  end
end

return M
