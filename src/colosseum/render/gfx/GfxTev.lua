-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE TOBJ TEV COLOUR STAGE (graphics round 10).
--
-- What the game does (models round 3, FORMATS "TObj TEV colours"): a TObjDesc
-- +0x58 TEV desc whose `active` has bit 0x40000000 sets up the texture's colour
-- stage as op ADD, a = TEV0 register, b = KONST, c = TEXC, d = ZERO, so the
-- texel colour becomes
--     texel.rgb = lerp(tev0, konst, texel.rgb)      (per channel)
-- before the TObj's colour map meets the material / vertex colour. 863 of the
-- disc's 1,313 active descs have tev0 black (= konst x texel); MatAnim tracks
-- 12-14 (KONST r g b) and 16-18 (TEV0 r g b) animate them (lab / garage pulses).
--
-- THE INTERFACE (agreed with the MODELS agent, who owns the import side - models/TevColor,
-- FORMATS "The .ctev file"): models/TevColor.attach puts the base map's record on the CmdlMesh
-- part (part.tev, part.tevLayers[0 | 1]); TevColor.term(part) reduces the colour stage to
--     out = D + lerp(A, B, C)    (C = the texel colour, the texel alpha or a constant)
-- with op / bias / scale, cached until MatAnim's KONST / TEV0 / TEV1 tracks change a value
-- (the record's serial). This module sends that term per draw of the part. A part may also carry
-- the short form part.tev = { k = { r, g, b }, t0 = { r, g, b } } (0..1: A = t0, B = k, C = texel,
-- D = 0) - the round-10 scratch kit's stand-in before the import existed. Not drawn: the alpha
-- stage (no active alpha stage on the disc), stages on the environment map (5 descs on the
-- disc) and on third TObjs (not drawn by the port at all).
--
-- How it reaches every path (classic, MEDIUM / HIGH game rules, next-gen variants,
-- skinned, previews, probes) without a per-path patch:
--   * CM.PIXEL (the shared pixel stage every shader is built from) gets four
--     uniforms and one line after the texel fetch, at install, before any shader
--     is built; render/CmdlMesh's own round-2 shader (built at module load) is
--     replaced through the CM.shader wrapper by the same source re-built.
--   * per part, CmdlMesh.draw calls CM.partHook(sh, part) (one "-- gfx" hook
--     line); the uniforms are sent only when a part has a stage or the shader's
--     last part had one (no per-part cost on models without TEV; no tables made
--     per draw, JIT-off phones).
--   * GfxTev.enabled = false (TEV COLOURS = OFF) keeps the round-9 look.
--
-- Everything here is shader code and constants; the colours come from the
-- user's disc through the import.

local T = {}

T.enabled = true
T.provider = nil
T.stats = { patched = false, why = nil, sent = 0, parts = 0, models = 0 }

T.DECL = [[
uniform vec4 tevB; // gfx r10: TObj TEV colour stage: B rgb, w = on
uniform vec3 tevA; // A
uniform vec4 tevC; // C constant rgb, w: 0 constant, 1 texel colour, 2 texel alpha
uniform vec4 tevD; // D rgb, w = op sign (+1 add, -1 subtract)
uniform vec2 tevS; // bias, scale
]]
T.LINE = "    if (tevB.w > 0.5) { vec3 tevCc = tevC.w > 1.5 ? vec3(texel.a) : (tevC.w > 0.5 ? texel.rgb : tevC.rgb); texel.rgb = clamp((tevD.rgb + tevD.w * mix(tevA, tevB.rgb, tevCc) + tevS.x) * tevS.y, 0.0, 1.0); } // gfx r10: TObj TEV colour stage"

local TEXEL_PAT = "(\n[ \t]*vec4 texel = useTexture > 0%.5 %? Texel%(tex, buv%) : vec4%(1%.0%);)"
local EFFECT_PAT = "vec4 effect%(vec4 colour, Image tex, vec2 uv, vec2 screen%)"

-- the pixel source with the stage; nil, why when an anchor is missing
function T.patchPixel(src)
  if type(src) ~= "string" then return nil, "no source" end
  if src:find("uniform vec4 tevB;", 1, true) then return src end
  local p, n1 = src:gsub(TEXEL_PAT, "%1\n" .. T.LINE, 1)
  if n1 ~= 1 then return nil, "pixel: no texel line" end
  local p2, n2 = p:gsub(EFFECT_PAT, T.DECL .. "vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)", 1)
  if n2 ~= 1 then return nil, "pixel: no effect()" end
  return p2
end

-- GX bias / scale codes (TEV_BIAS: 0 zero, 1 +0.5, 2 -0.5; TEV_SCALE: 0 x1, 1 x2, 2 x4, 3 x0.5)
T.BIAS = { [0] = 0, 0.5, -0.5 }
T.SCALE = { [0] = 1, 2, 4, 0.5 }

-- a part's term: { A, B, C (nil = texel), D, cTexel (0 constant, 1 colour, 2 alpha), sub, bias, scale }
-- or nil. Reads models/TevColor's record (base map only) or the short { k, t0 } form.
local TC
function T.termOf(p)
  local t = p and p.tev
  if not t or t.on == false then return nil end
  if t.k then return { A = t.t0 or { 0, 0, 0 }, B = t.k, D = { 0, 0, 0 }, cTexel = 1, bias = 0, scale = 0 } end
  if (t.layer or 0) ~= 0 then return nil end
  if TC == nil then local ok, m = pcall(require, "src.colosseum.models.TevColor"); TC = ok and m or false end
  if not TC then return nil end
  local ok, term = pcall(TC.term, p)
  return ok and term or nil
end

-- the stage as Lua (tests): texel {r,g,b,a}, term -> r, g, b
function T.apply(texel, term)
  if term and term.k then term = { A = term.t0 or { 0, 0, 0 }, B = term.k, D = { 0, 0, 0 }, cTexel = 1, on = term.on } end
  if not term or term.on == false then return texel[1], texel[2], texel[3] end
  local c = term.cTexel == 1 and texel or (term.cTexel == 2 and { texel[4] or 1, texel[4] or 1, texel[4] or 1 }) or term.C or { 0, 0, 0 }
  local sg = term.sub and -1 or 1
  local bias, scale = T.BIAS[term.bias or 0] or 0, T.SCALE[term.scale or 0] or 1
  local out = {}
  for i = 1, 3 do
    local v = (term.D[i] + sg * (term.A[i] + (term.B[i] - term.A[i]) * c[i]) + bias) * scale
    out[i] = math.max(0, math.min(1, v))
  end
  return out[1], out[2], out[3]
end

-- ---- per part ---------------------------------------------------------------------------------
local has = setmetatable({}, { __mode = "k" })  -- shader -> has the uniforms
local lastOn = setmetatable({}, { __mode = "k" }) -- shader -> its last part had a stage
local OFF = { 0, 0, 0, 0 }
local held62 = setmetatable({}, { __mode = "k" }) -- droid602: shader -> the five values last sent
local bv, av, cv, dv, sv = { 0, 0, 0, 1 }, { 0, 0, 0 }, { 0, 0, 0, 1 }, { 0, 0, 0, 1 }, { 0, 1 }

function T.partHook(sh, p)
  local h = has[sh]
  if h == nil then
    h = (sh.hasUniform and sh:hasUniform("tevB")) and true or false
    has[sh] = h
  end
  if not h then return end
  local term = (p.tev and T.enabled) and T.termOf(p) or nil
  if term then
    local A, B, D, C = term.A, term.B, term.D, term.C
    bv[1], bv[2], bv[3] = B[1], B[2], B[3]
    av[1], av[2], av[3] = A[1], A[2], A[3]
    if C then cv[1], cv[2], cv[3] = C[1], C[2], C[3] else cv[1], cv[2], cv[3] = 0, 0, 0 end
    cv[4] = term.cTexel or 1
    dv[1], dv[2], dv[3], dv[4] = D[1], D[2], D[3], term.sub and -1 or 1
    sv[1], sv[2] = T.BIAS[term.bias or 0] or 0, T.SCALE[term.scale or 0] or 1
    local D62 = package.loaded["src.colosseum.render.gfx.GfxDroid60"] -- droid602: only what this shader does not hold (sent from here alone)
    if D62 and D62.UNI2 then
      local u = held62[sh]; if not u then u = {}; held62[sh] = u end
      if not D62.same(u, "b", bv, 4) then sh:send("tevB", bv) end
      if not D62.same(u, "a", av, 3) then sh:send("tevA", av) end
      if not D62.same(u, "c", cv, 4) then sh:send("tevC", cv) end
      if not D62.same(u, "d", dv, 4) then sh:send("tevD", dv) end
      if not D62.same(u, "s", sv, 2) then sh:send("tevS", sv) end
      lastOn[sh] = true
      T.stats.sent = T.stats.sent + 1
      return
    end
    held62[sh] = nil
    sh:send("tevB", bv); sh:send("tevA", av); sh:send("tevC", cv); sh:send("tevD", dv); sh:send("tevS", sv)
    lastOn[sh] = true
    T.stats.sent = T.stats.sent + 1
  elseif lastOn[sh] then
    sh:send("tevB", OFF)
    if held62[sh] then held62[sh].b = nil end -- droid602
    lastOn[sh] = false
  end
end

-- a provider fills part.tev once per model
function T.attach(cm)
  if not (cm and cm.parts) then return end
  T.stats.models = T.stats.models + 1
  local prov = T.provider
  if prov then pcall(prov, cm) end
  for _, p in ipairs(cm.parts) do if p.tev then T.stats.parts = T.stats.parts + 1 end end
end

-- the TEV COLOURS row
function T.apply_settings(eff)
  T.enabled = not eff or eff.tevColours ~= "off"
end

-- ---- install (Gfx.installGlobal, before any scene shader is built) ---------------------------------
local classic
function T.install()
  if T._installed then return T.stats.patched end
  T._installed = true
  local CM = require("src.colosseum.render.CmdlMesh")
  local p, why = T.patchPixel(CM.PIXEL)
  if not p then T.stats.why = why; return false end
  CM.PIXEL = p
  T.stats.patched = true
  CM.partHook = T.partHook
  -- render/CmdlMesh's own round-2 shader was built from the old source at load: the same, re-built
  local oShader = CM.shader
  CM.shader = function(...)
    if classic == nil then
      classic = false
      local src = require("src.render.ClipSpaceCompat").shader(CM.VERTEX .. CM.PIXEL)
      local ok, made = pcall(love.graphics.newShader, src)
      if ok then classic = made else T.stats.why = "classic: " .. tostring(made) end
    end
    return classic or oShader(...)
  end
  local oFrom = CM.fromBytes
  CM.fromBytes = function(...)
    local cm, e = oFrom(...)
    if cm then pcall(T.attach, cm) end
    return cm, e
  end
  return true
end

return T
