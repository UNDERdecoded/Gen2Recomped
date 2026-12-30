-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE MULTI-TEXTURE TOBJ CHAIN AT RUN TIME (graphics round 11).
--
-- The import (render/gfx/GfxLayersImport, a .cmdl trailer) keeps every further TObj of an MObj
-- after the base and environment maps: texture, UV set (per-vertex, slot k = layer k), matrix,
-- colour / alpha map op, blending, TEV desc. This module draws them in every path the scene
-- shaders are built from (classic, GAME RULES, next-gen variants, skinned, previews, probes),
-- the same way the TEV stage does (render/gfx/GfxTev):
--   * CM.VERTEX and CmdlSkin's vertex stage get two vec4 attributes (GxUvA = slots 1-2,
--     GxUvB = slots 3-4) passed on as varyings; CmdlSkin's classic shader builder is replaced by
--     the same code on the patched source.
--   * CM.PIXEL gets the layers after the base colour (and its TEV stage): DIFFUSE-lightmap layers
--     before the environment map + lighting, EXT-lightmap layers after the environment map, and
--     the SPECULAR chain after the lighting (the material's specular colour through its SPECULAR
--     maps' ops, times the GX specular light of the infinite lights; render mode bit 3 only, not in
--     next-gen variants).
--   * the base map's ALPHAMAP NONE (models/TexAlpha's p.noTexAlpha): texel alpha forced to 1, so the
--     fragment alpha is the material's (Loudred's snout was written see-through into the battle canvas).
--   * per part: CM.partHook (chained after GfxTev's) sends the layer uniforms only for parts with
--     layers (and switches them off on the next part without).
--
-- THE OPS (HSD TObj colour map / alpha map, the TEV the game sets up per TObj: sysdolphin tobj.c
-- MakeColorGenTExp; as Dolphin shows them). prev = the colour so far, t = the layer's texel after
-- its own TEV stage, b = the TObj's blending (+0x44):
--   colour  1 ALPHA_MASK lerp(prev, t.rgb, t.a)   2 RGB_MASK lerp(prev, t.rgb, t.rgb)
--           3 BLEND lerp(prev, t.rgb, b)          4 MODULATE prev * t.rgb   5 REPLACE t.rgb
--           6 PASS prev   7 ADD prev + t.rgb * t.a   8 SUB prev - t.rgb * t.a
--   alpha   1 ALPHA_MASK lerp(prev, t.a, t.a)     2 BLEND lerp(prev, t.a, b)  3 MODULATE prev * t.a
--           4 REPLACE t.a   5 PASS   6 ADD prev + t.a   7 SUB prev - t.a
-- A layer's TEV colour stage (active desc, models/TevColor's reduction) turns its texel colour into
-- D + lerp(A, B, C) first - Spinda's cream mask layer is KONST (C = ONE).
-- Not drawn: AMBIENT-only lightmap layers (none on the disc), a 5th+ extra layer (5 MObjs), bump
-- TObjs (GX indirect stages), TObj rotation (as for the base map).
-- RECONSTRUCTED (not traced in start.dol): ADD / SUB weight the texel by its alpha (texa); the
-- specular light (GXInitLightShininess's attenuation with the battle's infinite lights - which
-- lights the game marks specular is not read). The other ops are the standard HSD set.
--
-- Everything here is shader code and constants; textures / values come from the user's disc.

local GLI = require("src.colosseum.render.gfx.GfxLayersImport")

local L = {}
L.enabled = true
L.alphaNone = true -- the ALPHAMAP NONE rule in the shader (models/TexAlpha marks the parts)
L.MAX = GLI.MAX
-- xdcatch17: THE DIFFUSE CHAIN BEFORE THE RASTER COLOUR. HSD builds the DIFFUSE-lightmap TObj chain on the texels and
-- multiplies the result by the channel colour (material / vertex colour, lit or not) at the end; the port multiplied
-- the base texel first and ran the layers on that, so an ADD / BLEND / MASK / REPLACE layer reached the screen unscaled
-- by the vertex colour. MEASURED (kit xd/catch1 runs k17s/k17u, XD stage esaba_A_bf: the floor's ADD layer = a 128 x 128
-- warm "light pool" (max 0.34 0.27 0.11, alpha 1) over the arena): port floor 151,133,81 vs Dolphin wc12 400 109,100,67;
-- the layer off: 74,73,57 -> Dolphin's add = 0.40 / 0.39 / 0.36 of the port's per channel = the floor's grey vertex
-- colour (the port's base already carried it). Now those ops' layer colour is scaled by the raster colour (recovered as
-- c / texel after the colour line); MODULATE (order-free) and RGB_MASK (its weight is the texel) are left as they were.
-- XD only for now (uniform gxlRas17 = CmdlMesh.ADD_ONE39, set by src/xd/init.lua): Colosseum keeps the old order until
-- it is compared with Dolphin. XDCATCH17_RAS=0 = before (not even patched in).
L.RAS17 = os.getenv == nil or os.getenv("XDCATCH17_RAS") ~= "0"
-- xdcatch19: COLRAS19=1 also runs Colosseum's DIFFUSE chain before the raster colour (test switch for the Dolphin
-- comparison; OFF by default until Colosseum stages are shown to agree). L.stats.ras19 counts the draws it changes.
L.COLRAS19 = os.getenv ~= nil and os.getenv("COLRAS19") == "1"
L.stats ={ patched = false, why = nil, models = 0, parts = 0, sent = 0, uvMeshes = 0 }

L.VDECL = "varying vec4 gxUvA; // gfx r11: TObj layer UVs (slots 1-2, 3-4)\nvarying vec4 gxUvB;\n#define GXL_UV 1\n"
L.VATTR = "attribute vec4 GxUvA;\nattribute vec4 GxUvB;\n"
L.VLINE = "\n    gxUvA = GxUvA; gxUvB = GxUvB; // gfx r11"

-- the pixel declarations (before effect())
local function pdecl()
  local t = {
    "uniform vec4 gxlOp[4]; // gfx r11: x colour op, y alpha op, z blending, w phase (-1 off, 0 uv, 1 sphere, 2 / 3 EXT, 4 / 5 SPECULAR)",
    "uniform vec4 gxlSpec; // the material's specular colour, w shininess (-1: no specular chain)",
    "uniform float gxlNoTexA; // 1: the base map's ALPHAMAP is NONE (texel alpha unused)",
    "uniform vec4 gxlMat[4]; // uv scale s t, offset s t",
    "uniform vec4 gxlClamp[4]; // and2: x / y 1 = GX CLAMP on S / T emulated in the shader, z / w half texel (0 = off; CmdlMesh uvClampBox per layer)",
    "uniform vec4 gxlTevA[4]; // TEV: A rgb, w on",
    "uniform vec4 gxlTevB[4]; // B rgb, w C source (0 const, 1 texel colour, 2 texel alpha)",
    "uniform vec4 gxlTevC[4]; // C const rgb, w signed scale",
    "uniform vec4 gxlTevD[4]; // D rgb, w bias",
  }
  for k = 0, L.MAX - 1 do t[#t + 1] = ("uniform Image gxlTex%d;"):format(k) end
  t[#t + 1] = [[
vec4 gxlApply(vec4 p, vec4 t, vec4 op)
{
    vec3 r = p.rgb;
    float a = p.a;
    float co = op.x;
    float ao = op.y;
    if (co > 0.5 && co < 1.5) { r = mix(r, t.rgb, t.a); }
    else if (co > 1.5 && co < 2.5) { r = mix(r, t.rgb, t.rgb); }
    else if (co > 2.5 && co < 3.5) { r = mix(r, t.rgb, op.z); }
    else if (co > 3.5 && co < 4.5) { r = r * t.rgb; }
    else if (co > 4.5 && co < 5.5) { r = t.rgb; }
    else if (co > 6.5 && co < 7.5) { r = r + t.rgb * t.a; }
    else if (co > 7.5 && co < 8.5) { r = r - t.rgb * t.a; }
    if (ao > 0.5 && ao < 1.5) { a = mix(a, t.a, t.a); }
    else if (ao > 1.5 && ao < 2.5) { a = mix(a, t.a, op.z); }
    else if (ao > 2.5 && ao < 3.5) { a = a * t.a; }
    else if (ao > 3.5 && ao < 4.5) { a = t.a; }
    else if (ao > 5.5 && ao < 6.5) { a = a + t.a; }
    else if (ao > 6.5 && ao < 7.5) { a = a - t.a; }
    return clamp(vec4(r, a), 0.0, 1.0);
}
// GX specular light (GXInitLightShininess: angle attn x^2, distance attn s/2 + (1 - s/2) x^2, x = N.H
// with the eye at infinity), per infinite light whose N.L > 0
float gxlSpecOne(vec3 n, vec3 vn, vec3 ldir, float s)
{
    if (dot(n, ldir) <= 0.0) { return 0.0; }
    vec3 h = normalize(viewRot * ldir + vec3(0.0, 0.0, 1.0));
    float x = max(dot(vn, h), 0.0);
    float x2 = x * x;
    return x2 / max(s * 0.5 + (1.0 - s * 0.5) * x2, 1e-4);
}
]]
  return table.concat(t, "\n") .. "\n"
end

-- the ops in Lua (tests; the same as gxlApply): prev, t = { r, g, b, a } 0..1; op = { colour, alpha, blending }
function L.applyOp(prev, t, op)
  local co, ao, b = op[1], op[2], op[3] or 0
  local r = { prev[1], prev[2], prev[3] }
  for i = 1, 3 do
    local p, x = r[i], t[i]
    if co == 1 then p = p + (x - p) * t[4]
    elseif co == 2 then p = p + (x - p) * x
    elseif co == 3 then p = p + (x - p) * b
    elseif co == 4 then p = p * x
    elseif co == 5 then p = x
    elseif co == 7 then p = p + x * t[4]
    elseif co == 8 then p = p - x * t[4] end
    r[i] = math.max(0, math.min(1, p))
  end
  local a = prev[4]
  if ao == 1 then a = a + (t[4] - a) * t[4]
  elseif ao == 2 then a = a + (t[4] - a) * b
  elseif ao == 3 then a = a * t[4]
  elseif ao == 4 then a = t[4]
  elseif ao == 6 then a = a + t[4]
  elseif ao == 7 then a = a - t[4] end
  r[4] = math.max(0, math.min(1, a))
  return r
end

local SLOT = { "gxUvA.xy", "gxUvA.zw", "gxUvB.xy", "gxUvB.zw" }

-- one block of the layer loop (unrolled: sampler indices must be constant); ext = the EXT phase
local function block(ext, spec)
  local t = {}
  for k = 0, L.MAX - 1 do
    local uvExpr = "\n#ifdef GXL_UV\n        vec2 gxlUv = " .. SLOT[k + 1] .. ";\n#else\n        vec2 gxlUv = uv;\n#endif\n"
    local cond = spec and ("gxlOp[%d].w > 3.5"):format(k) or (ext and ("gxlOp[%d].w > 1.5 && gxlOp[%d].w < 3.5"):format(k, k) or ("gxlOp[%d].w > -0.5 && gxlOp[%d].w < 1.5"):format(k, k))
    local sph = spec and ("gxlOp[%d].w > 4.5"):format(k) or (ext and ("gxlOp[%d].w > 2.5"):format(k) or ("gxlOp[%d].w > 0.5"):format(k))
    t[#t + 1] = ("    if (%s) { // gfx r11: TObj layer %d%s"):format(cond, k + 1, ext and " (EXT)" or "") .. uvExpr
      .. ("        vec2 gxlTc = %s ? suv : gxlUv * gxlMat[%d].xy + gxlMat[%d].zw;\n"):format(sph, k, k)
      .. ("        gxlTc = mix(gxlTc, clamp(gxlTc, gxlClamp[%d].zw, vec2(1.0) - gxlClamp[%d].zw), gxlClamp[%d].xy); // and2: GX clamp without the sampler (Android)\n"):format(k, k, k)
      .. ("        vec4 gxlT = Texel(gxlTex%d, gxlTc);\n"):format(k)
      .. ("        if (gxlTevA[%d].w > 0.5) { vec3 gxlCc = gxlTevB[%d].w > 1.5 ? vec3(gxlT.a) : (gxlTevB[%d].w > 0.5 ? gxlT.rgb : gxlTevC[%d].rgb); gxlT.rgb = clamp((gxlTevD[%d].rgb + sign(gxlTevC[%d].w) * mix(gxlTevA[%d].rgb, gxlTevB[%d].rgb, gxlCc) + gxlTevD[%d].w) * abs(gxlTevC[%d].w), 0.0, 1.0); }\n"):format(k, k, k, k, k, k, k, k, k, k)
      .. ((L.RAS17 and not ext and not spec) and ("        if (gxlRas17 > 0.5 && (gxlOp[%d].x < 1.5 || gxlOp[%d].x > 4.5 || (gxlOp[%d].x > 2.5 && gxlOp[%d].x < 3.5))) { gxlT.rgb *= gxlRas; } // xdcatch17: the DIFFUSE chain runs before the raster colour (see L.RAS17)\n"):format(k, k, k, k) or "")
      .. ("        %s = gxlApply(%s, gxlT, gxlOp[%d]);\n    }\n"):format(spec and "gxlS" or "c", spec and "gxlS" or "c", k)
  end
  return table.concat(t)
end

local ENV_ANCHOR = "\n    if (envOp > 0.5) {"
local COLOUR_ANCHOR = "\n    vec4 c = texel *"
local CUT_ANCHOR = "\n    if (c.a < alphaCut) { discard; }"
local LAMBERT_ANCHOR = "\n    float l = mix(1.0, 0.45"
local EFFECT_PAT = "vec4 effect%(vec4 colour, Image tex, vec2 uv, vec2 screen%)"

function L.patchPixel(src)
  if type(src) ~= "string" then return nil, "no source" end
  if src:find("gxlApply", 1, true) then return src end
  -- the base map's ALPHAMAP NONE (models/TexAlpha marks the part): its texel alpha never reaches the
  -- TEV output, the fragment's alpha is the material's (the battle canvas is composited by alpha:
  -- Loudred's snout, alpha 0 in the texture, came out see-through = the "dark notch")
  local c0 = src:find(COLOUR_ANCHOR, 1, true)
  if not c0 then return nil, "pixel: no colour anchor" end
  src = src:sub(1, c0) .. "    if (gxlNoTexA > 0.5) { texel.a = 1.0; } // gfx r11: ALPHAMAP NONE\n" .. src:sub(c0 + 1)
  if L.RAS17 then -- xdcatch17: the raster (material / vertex) colour the base map was multiplied by, recovered after the colour line
    local c1 = src:find(COLOUR_ANCHOR, 1, true)
    local e1 = c1 and src:find("\n", c1 + 1, true)
    if not e1 then return nil, "pixel: no colour line end" end
    src = src:sub(1, e1) .. "    vec3 gxlRas = clamp(c.rgb / max(texel.rgb, vec3(0.004)), 0.0, 1.0); // xdcatch17\n" .. src:sub(e1 + 1)
    local ef = src:find(EFFECT_PAT)
    if not ef then return nil, "pixel: no effect() for gxlRas17" end
    src = src:sub(1, ef - 1) .. "uniform float gxlRas17; // xdcatch17: 1 = XD (CmdlMesh.ADD_ONE39 set by src/xd/init.lua), 0 = Colosseum (not compared with Dolphin yet)\n" .. src:sub(ef)
  end
  local a = src:find(ENV_ANCHOR, 1, true)
  if not a then return nil, "pixel: no env anchor" end
  src = src:sub(1, a) .. block(false) .. src:sub(a + 1)
  local b = src:find(CUT_ANCHOR, 1, true)
  if not b then return nil, "pixel: no alpha-cut anchor" end
  src = src:sub(1, b) .. block(true) .. src:sub(b + 1)
  local d = src:find(LAMBERT_ANCHOR, 1, true)
  if not d then return nil, "pixel: no lambert anchor" end
  src = src:sub(1, d) .. "    if (gxlSpec.w > -0.5 && lit > 0.5) { // gfx r11: the SPECULAR chain + the GX specular light\n"
    .. "        vec4 gxlS = vec4(gxlSpec.rgb, 1.0);\n" .. block(false, true)
    .. "        vec3 gxlSl = lightCol0 * gxlSpecOne(n, vn, lightDir0, gxlSpec.w) + lightCol1 * gxlSpecOne(n, vn, lightDir1, gxlSpec.w) + lightCol2 * gxlSpecOne(n, vn, lightDir2, gxlSpec.w);\n"
    .. "        c.rgb = min(c.rgb + gxlS.rgb * gxlSl, vec3(1.0));\n    }\n" .. src:sub(d + 1)
  local p, n = src:gsub(EFFECT_PAT, (pdecl():gsub("%%", "%%%%")) .. "vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)", 1)
  if n ~= 1 then return nil, "pixel: no effect()" end
  return p
end

function L.patchVertex(src)
  if type(src) ~= "string" then return nil, "no source" end
  if src:find("GxUvA", 1, true) then return src end
  local p, n1 = src:gsub("varying vec3 vNormal;", L.VDECL .. "varying vec3 vNormal;", 1)
  if n1 ~= 1 then return nil, "vertex: no vNormal" end
  local n2
  p, n2 = p:gsub("#ifdef VERTEX\n", "#ifdef VERTEX\n" .. L.VATTR, 1)
  if n2 ~= 1 then return nil, "vertex: no #ifdef VERTEX" end
  local n3
  p, n3 = p:gsub("(vec4 position%(mat4 transform_projection, vec4 vertex_position%)%s*{)", "%1" .. L.VLINE, 1)
  if n3 ~= 1 then return nil, "vertex: no position()" end
  return p
end

-- ---- per model: the trailer -> part.layers + the UV attribute mesh ------------------------------
local WRAP = { [0] = "clamp", [1] = "repeat", [2] = "mirroredrepeat" }
L.FORMAT = { { "GxUvA", "float", 4 }, { "GxUvB", "float", 4 } }

function L.attach(cm, bytes, texCache)
  if not (cm and cm.parts and cm.mesh) then return 0 end
  local tr = GLI.parse(bytes)
  if not tr then return 0 end
  local info = cm.info
  if tr.vcount ~= (info and info.vertexCount) then L.stats.why = "trailer vertex count differs"; return 0 end
  local okM, uvMesh = pcall(function()
    local bd = love.data.newByteData(bytes:sub(tr.uvOffset + 1, tr.uvOffset + tr.vcount * 32))
    local m = love.graphics.newMesh(L.FORMAT, tr.vcount, "points", "static")
    m:setVertices(bd)
    bd:release()
    return m
  end)
  if not okM then L.stats.why = "uv mesh: " .. tostring(uvMesh); return 0 end
  cm.mesh:attachAttribute("GxUvA", uvMesh)
  cm.mesh:attachAttribute("GxUvB", uvMesh)
  cm.gxlUvMesh = uvMesh
  L.stats.uvMeshes = L.stats.uvMeshes + 1
  local partOf = {}
  for _, p in ipairs(cm.parts) do partOf[p.first] = p end
  local TC
  local n = 0
  for mat, list in pairs(tr.entries) do
    local md = info.materials[mat]
    local p = md and partOf[(md.first or 0) + 1]
    if p then
      local layers = {}
      for k, Lr in ipairs(list) do
        local img = Lr.slot and texCache and texCache:get(info.textures[Lr.slot + 1]) or nil
        if img then
          local us, ut = Lr.uvScale[1], Lr.uvScale[2]
          local sphere = Lr.coord == 1 or Lr.coord == 2
          local ext = math.floor(Lr.lightmap / 8) % 2 == 1
          local spc = not ext and math.floor(Lr.lightmap / 2) % 2 == 1 and Lr.lightmap % 2 == 0
          local lay = { k = k, image = img, wrapS = WRAP[Lr.wrapS] or "repeat", wrapT = WRAP[Lr.wrapT] or "repeat",
            op = { Lr.colorOp, Lr.alphaOp, Lr.blend == Lr.blend and Lr.blend or 0, (ext and 2 or (spc and 4 or 0)) + (sphere and 1 or 0) },
            mat = { us, ut, -Lr.trans[1] * us, -Lr.trans[2] * ut }, id = Lr.id, src = Lr.src,
            rest = { image = img, mat = { us, ut, -Lr.trans[1] * us, -Lr.trans[2] * ut } } }
          if Lr.tev then
            TC = TC or require("src.colosseum.models.TevColor")
            local okR, rec = pcall(TC.record, Lr.tev, 2 + k)
            if okR and rec and rec.color then lay.tev = rec end
          end
          layers[#layers + 1] = lay
        end
      end
      if #layers > 0 then
        p.layers = layers
        n = n + 1
        -- render mode bit 3 (SPECULAR): the specular chain starts from the material's specular colour
        if math.floor((list.renderMode or 0) / 8) % 2 == 1 then
          local sp = list.spec or { 0, 0, 0 }
          p.gxlSpec = { (sp[1] or 0) / 255, (sp[2] or 0) / 255, (sp[3] or 0) / 255, math.max(0, list.shininess or 0) }
        end
      end
    end
  end
  L.stats.models = L.stats.models + 1
  L.stats.parts = L.stats.parts + n
  return n
end

-- ---- material animation (models/MatAnim: a TObj target whose layer byte is 2 + k) ------------------
-- The same TObj tracks the base map takes (1 image, 2 / 3 translate, 4 / 5 scale, 12-23 TEV
-- registers), applied to extra layer k of each material. sample / imageOf: MatAnim's own helpers.
local function layerK(p, k)
  for _, lay in ipairs(p.layers or {}) do if lay.k == k then return lay end end
  return nil
end

function L.anim(ma, t, f, stamp, sample, imageOf)
  local k = (t.layer or 0) - 2
  local rest = t.rest or { 1, 1, 1, 1, 0, 0 }
  local rS, rT, sS, sT, tS, tT = rest[1], rest[2], rest[3], rest[4], rest[5], rest[6]
  local img, uvTouched, tevV
  for _, tr in ipairs(t.tracks) do
    local ty = tr.type
    if ty == 1 and t.images and #t.images > 0 then
      local v = sample(ma.doc, tr, f)
      if v then
        local ix = t.images[math.floor(v + 1e-4) + 1] or t.images[#t.images]
        img = imageOf(ma, ma.doc.images[ix])
      end
    elseif ty >= 2 and ty <= 5 then
      local v = sample(ma.doc, tr, f)
      if v then
        uvTouched = true
        if ty == 2 then tS = v elseif ty == 3 then tT = v elseif ty == 4 then sS = v else sT = v end
      end
    elseif ty >= 12 and ty <= 23 then
      local v = sample(ma.doc, tr, f)
      if v then tevV = tevV or {}; tevV[#tevV + 1] = ty; tevV[#tevV + 1] = v end
    end
  end
  for _, m in ipairs(t.mats) do
    local p = ma.partOf[m]
    local lay = p and layerK(p, k)
    if lay then
      if img then lay.image = img end
      if uvTouched then
        local us = math.abs(sS or 0) > 1e-6 and rS / sS or 1
        local ut = math.abs(sT or 0) > 1e-6 and rT / sT or 1
        local b = lay._mat or { 1, 1, 0, 0 }
        lay._mat = b
        b[1], b[2], b[3], b[4] = us, ut, -(tS or 0) * us, -(tT or 0) * ut
        lay.mat = b
      end
      if tevV and lay.tev then
        local TC = require("src.colosseum.models.TevColor")
        for i = 1, #tevV, 2 do TC.track(lay.tev, tevV[i], tevV[i + 1]) end
      end
      p._maStamp = stamp
      L.stats.animated = (L.stats.animated or 0) + 1
    end
  end
end

function L.restore(p)
  for _, lay in ipairs(p.layers or {}) do
    local r = lay.rest
    if r then lay.image, lay.mat = r.image, r.mat end
    if lay.tev then pcall(function() require("src.colosseum.models.TevColor").restore(lay.tev) end) end
  end
end

-- ---- per part ---------------------------------------------------------------------------------------
local has = setmetatable({}, { __mode = "k" })
local lastOn = setmetatable({}, { __mode = "k" })
local OPV = { { 0, 0, 0, -1 }, { 0, 0, 0, -1 }, { 0, 0, 0, -1 }, { 0, 0, 0, -1 } }
local MATV = { { 1, 1, 0, 0 }, { 1, 1, 0, 0 }, { 1, 1, 0, 0 }, { 1, 1, 0, 0 } }
local TA, TB, TCv, TD = {}, {}, {}, {}
for k = 1, 4 do TA[k] = { 0, 0, 0, 0 }; TB[k] = { 0, 0, 0, 0 }; TCv[k] = { 0, 0, 0, 1 }; TD[k] = { 0, 0, 0, 0 } end
local OFFS = { { 0, 0, 0, -1 }, { 0, 0, 0, -1 }, { 0, 0, 0, -1 }, { 0, 0, 0, -1 } }
local TCmod
local SPECOFF = { 0, 0, 0, -1 }
local BIAS = { [0] = 0, 0.5, -0.5 }
local SCALE = { [0] = 1, 2, 4, 0.5 }

function L.partHook(sh, p)
  local h = has[sh]
  if h == nil then
    h = (sh.hasUniform and sh:hasUniform("gxlOp")) and true or false
    if h then
      -- next-gen variants (ngShade lights the colour afterwards) keep their own highlights: no GX specular there
      h = { tex = {}, tev = sh:hasUniform("gxlTevA"), spec = sh:hasUniform("gxlSpec"), ng = sh:hasUniform("ngRoomLit"),
        noTexA = sh:hasUniform("gxlNoTexA"), lastNoTexA = 0, clamp = sh:hasUniform("gxlClamp") } -- and2
      for k = 0, L.MAX - 1 do h.tex[k] = sh:hasUniform("gxlTex" .. k) end
      -- GLSL uniforms start at 0 (= phase 0, a layer "on"): switch every slot off once
      sh:send("gxlOp", OFFS[1], OFFS[2], OFFS[3], OFFS[4])
      if h.spec then sh:send("gxlSpec", SPECOFF) end
    end
    has[sh] = h
  end
  if not h then return end
  if h.noTexA then
    local v = ((p.noTexAlpha or p.noTexA27) and L.alphaNone) and 1 or 0 -- xdopen27: + p.noTexA27 (set only by XD's Xd39Lights.texA27 on the opening floor's XLU parts; nil for Colosseum)
    if h.lastNoTexA ~= v then sh:send("gxlNoTexA", v); h.lastNoTexA = v end
  end
  local layers = L.enabled and p.layers or nil
  if layers then
    local anyTev = false
    for k = 1, L.MAX do
      local lay = layers[k]
      local o, m = OPV[k], MATV[k]
      if lay then
        o[1], o[2], o[3], o[4] = lay.op[1], lay.op[2], lay.op[3], lay.op[4]
        m[1], m[2], m[3], m[4] = lay.mat[1], lay.mat[2], lay.mat[3], lay.mat[4]
        if h.tex[k - 1] then
          local tw = require("src.colosseum.render.CmdlMesh").SAMPLER_WRAP_TEST -- and2: (debug only) as CmdlMesh's, to show the shader clamp alone
          pcall(lay.image.setWrap, lay.image, tw or lay.wrapS, tw or lay.wrapT)
          sh:send("gxlTex" .. (k - 1), lay.image)
        end
        local term
        if lay.tev then
          TCmod = TCmod or require("src.colosseum.models.TevColor")
          lay._tp = lay._tp or { tev = lay.tev }; local okT, tt = pcall(TCmod.term, lay._tp)
          term = okT and tt or nil
        end
        if term then
          anyTev = true
          local A, B, C, D = term.A, term.B, term.C, term.D
          TA[k][1], TA[k][2], TA[k][3], TA[k][4] = A[1], A[2], A[3], 1
          TB[k][1], TB[k][2], TB[k][3], TB[k][4] = B[1], B[2], B[3], term.cTexel or 1
          if C then TCv[k][1], TCv[k][2], TCv[k][3] = C[1], C[2], C[3] else TCv[k][1], TCv[k][2], TCv[k][3] = 0, 0, 0 end
          TCv[k][4] = (term.sub and -1 or 1) * (SCALE[term.scale or 0] or 1)
          TD[k][1], TD[k][2], TD[k][3], TD[k][4] = D[1], D[2], D[3], BIAS[term.bias or 0] or 0
        else
          TA[k][4] = 0
        end
      else
        o[1], o[2], o[3], o[4] = 0, 0, 0, -1
        TA[k][4] = 0
      end
    end
    sh:send("gxlOp", OPV[1], OPV[2], OPV[3], OPV[4])
    if h.ras17 == nil then h.ras17 = sh:hasUniform("gxlRas17") end -- xdcatch17: the DIFFUSE chain before the raster colour, XD only (L.RAS17)
    if h.ras17 then local CMx = package.loaded["src.colosseum.render.CmdlMesh"]; local v = ((CMx and CMx.ADD_ONE39) or L.COLRAS19) and 1 or 0; if h.lastRas17 ~= v then sh:send("gxlRas17", v); h.lastRas17 = v end end -- xdcatch19: L.COLRAS19 = the same order in Colosseum (test switch)
    if layers then -- xdcatch19: count draws whose layers the RAS17 order changes (DIFFUSE-phase ops 1/3/5/7/8, not EXT / SPECULAR)
      for k = 1, #layers do local o4 = layers[k].op; if o4 and (o4[1] == 1 or o4[1] == 3 or o4[1] == 5 or o4[1] == 7 or o4[1] == 8) and math.floor((o4[4] or 0) / 2) % 4 == 0 then L.stats.ras19 = (L.stats.ras19 or 0) + 1; L.stats.ras19op = L.stats.ras19op or {}; L.stats.ras19op[o4[1]] = (L.stats.ras19op[o4[1]] or 0) + 1; break end end
    end
    if h.spec then local on = (p.gxlSpec and not h.ng) and true or false; sh:send("gxlSpec", on and p.gxlSpec or SPECOFF); h.specOn = on end
    sh:send("gxlMat", MATV[1], MATV[2], MATV[3], MATV[4])
    if h.clamp then -- and2: each layer's GX CLAMP axes in the shader too (the sampler alone did not hold on Android)
      local CMm = require("src.colosseum.render.CmdlMesh")
      local emu = CMm.CLAMP_EMU ~= false
      local off = CMm.CLAMP_OFF
      sh:send("gxlClamp", emu and layers[1] and CMm.clampBox(layers[1]) or off, emu and layers[2] and CMm.clampBox(layers[2]) or off,
        emu and layers[3] and CMm.clampBox(layers[3]) or off, emu and layers[4] and CMm.clampBox(layers[4]) or off)
    end
    if h.tev then
      sh:send("gxlTevA", TA[1], TA[2], TA[3], TA[4])
      if anyTev then
        sh:send("gxlTevB", TB[1], TB[2], TB[3], TB[4]); sh:send("gxlTevC", TCv[1], TCv[2], TCv[3], TCv[4])
        sh:send("gxlTevD", TD[1], TD[2], TD[3], TD[4])
      end
    end
    lastOn[sh] = true
    L.stats.sent = L.stats.sent + 1
  elseif lastOn[sh] then
    sh:send("gxlOp", OFFS[1], OFFS[2], OFFS[3], OFFS[4])
    if h.spec and h.specOn then sh:send("gxlSpec", SPECOFF); h.specOn = false end
    lastOn[sh] = false
  end
end

-- the TObj LAYERS row (GAME / OFF)
function L.apply_settings(eff)
  L.enabled = not eff or eff.tobjLayers ~= "off"
end

-- ---- install (Gfx.installGlobal, before any scene shader is built; after GfxTev) -------------------
local classic
function L.install()
  if L._installed then return L.stats.patched end
  L._installed = true
  local CM = require("src.colosseum.render.CmdlMesh")
  local CS = require("src.colosseum.render.CmdlSkin")
  local px, why = L.patchPixel(CM.PIXEL)
  if not px then L.stats.why = why; return false end
  local vx, why2 = L.patchVertex(CM.VERTEX)
  if not vx then L.stats.why = why2; return false end
  local sx = CS.VERTEX and L.patchVertex(CS.VERTEX) or nil
  CM.PIXEL, CM.VERTEX = px, vx
  if sx then CS.VERTEX = sx end
  L.stats.patched = true
  -- the part hook after GfxTev's
  local prev = CM.partHook
  CM.partHook = function(sh, p)
    if prev then prev(sh, p) end
    L.partHook(sh, p)
  end
  -- render/CmdlMesh's classic shader: re-built from the patched sources (GfxTev's wrapper builds from
  -- CM.VERTEX .. CM.PIXEL lazily, so it already picks them up; this covers Gfx without GfxTev)
  local oShader = CM.shader
  CM.shader = function(...)
    local s = oShader(...)
    if s and s.hasUniform and s:hasUniform("gxlOp") then return s end
    if classic == nil then
      classic = false
      local okS, made = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(CM.VERTEX .. CM.PIXEL))
      if okS then classic = made else L.stats.why = "classic: " .. tostring(made) end
    end
    return classic or s
  end
  -- CmdlSkin's classic skinned shader is built from its local VERTEX: the same builder on CS.VERTEX
  if sx and CS.shaderFor then
    local built = {}
    local oFor = CS.shaderFor
    CS.shaderFor = function(np)
      local b = CS.bucketFor and CS.bucketFor(np)
      if not b then return oFor(np) end
      local limit = CS.maxVertexUniformVectors and CS.maxVertexUniformVectors()
      if limit and b * 3 + (CS.RESERVED_VECTORS or 0) > limit then return oFor(np) end
      if built[b] == nil then
        local src = require("src.render.ClipSpaceCompat").shader(CS.VERTEX:gsub("NBONES", tostring(b * 3)) .. CM.PIXEL)
        local okS, made = pcall(love.graphics.newShader, src)
        built[b] = okS and made or false
        if not okS then L.stats.why = "skin: " .. tostring(made) end
      end
      if built[b] then return built[b] end
      return oFor(np)
    end
  end
  local oRelease = CM.release
  CM.release = function(self, ...)
    if self.gxlUvMesh then pcall(self.gxlUvMesh.release, self.gxlUvMesh); self.gxlUvMesh = nil end
    return oRelease(self, ...)
  end
  local oFrom = CM.fromBytes
  CM.fromBytes = function(bytes, texCache, ...)
    local cm, e = oFrom(bytes, texCache, ...)
    if cm then
      local okA, err = pcall(L.attach, cm, bytes, texCache)
      if not okA then L.stats.why = "attach: " .. tostring(err) end
    end
    return cm, e
  end
  return true
end

return L
