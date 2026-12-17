-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- PER-TEXEL MATERIAL IDS (texture round 3). Shader code, constants and pure
-- decisions only: no game data. The bake (TexEnhanceBake.maps) runs this on
-- the player's machine, from the upscaled albedo of their own disc's
-- textures, and the store keeps the result next to the other maps
-- (enhanced/t/<hash>.k.png). The graphics code reads it through the small
-- accessor src/colosseum/tex/TexMaterial.lua (guarded; documented in
-- docs/colosseum/GRAPHICS.md "Texture round 3").
--
-- The map (rgba8, the maps' size: 2x the original texture):
--   r = material id (0..11, below) as a byte: id = floor(r * 255 + 0.5)
--   g = confidence 0..1 (how clearly the per-texel rule chose it)
--   b = the TEXTURE's class id (the whole-texture vote, same table)
--   a = 1
--
-- Atlases mix materials (the Phenac plaza atlas holds bricks, their mortar,
-- cobbles and sand), so the id is decided per texel from:
--   * the voted groove measure the height uses (mortar = a supported groove
--     on a masonry surface),
--   * the local colour (hue, saturation, luminance over about one original
--     texel), the local contrast (range) and the local groove density
--     (the line support's mip over ~6 original texels: bricks sit between
--     grooves, sand has none),
--   * the texture's own family from the game's material flags and use
--     (people / Pokemon / metal / water / glass / surfaces).
--
-- APPROXIMATE: colour rules, not measured materials. Painted shading or a
-- texture that uses an unusual palette can land on the wrong id; the
-- confidence channel says how close the call was.

local M = {}

M.VERSION = 1

-- ids (stable: the graphics code and the store depend on them)
M.IDS = { none = 0, brick = 1, mortar = 2, sand = 3, stone = 4, metal = 5, paint = 6, wood = 7,
  fabric = 8, skin = 9, water = 10, glass = 11 }
M.NAMES = {}
for k, v in pairs(M.IDS) do M.NAMES[v] = k end
M.COUNT = 12
M.DENS_TEXELS = 6  -- the reach of the local groove density (original texels)
M.BRICK_ENCLOSED = 0.04 -- groove share on both opposite sides (~4 original texels away)
M.ENC_TEXELS = 4
M.BRICK_WIDE = 0.08 -- a brick / cobble: groove share over ~16 original texels above this (one lone seam in a flat wall stays below it) and some groove within ~6

-- debug colours per id (for sheets / a debug view; linear rgb)
M.COLOURS = {
  [0] = { 0, 0, 0 }, { 0.75, 0.25, 0.15 }, { 0.95, 0.95, 0.85 }, { 0.95, 0.8, 0.45 }, { 0.5, 0.5, 0.5 },
  { 0.55, 0.75, 0.95 }, { 0.95, 0.2, 0.8 }, { 0.5, 0.3, 0.1 }, { 0.3, 0.6, 0.3 }, { 1.0, 0.7, 0.6 },
  { 0.1, 0.3, 0.9 }, { 0.7, 1.0, 1.0 },
}

-- families (how a texture is read; from TexEnhanceBake.classify's class + the plan)
M.FAMILY = { surface = 0, person = 1, mon = 2, metal = 3, water = 4, glass = 5, cutout = 6 }

-- the family of a texture (pure): plan p (kind, use, alpha), bake class cls, stats st
function M.family(p, cls, st)
  p = p or {}
  st = st or {}
  if cls == "water" then return "water" end
  if cls == "none" then
    -- see-through room parts the bake gives no maps: a light, unsaturated pane is glass
    if (p.kind == "fx" or p.waterCandidate) and (p.use == "room" or p.use == "prop")
        and (st.sat or 1) < 0.2 and (st.lum or 0) > 0.35 and p.alpha ~= "cutout" then
      return "glass"
    end
    return nil
  end
  if cls == "metal" or cls == "panel" then return "metal" end
  if cls == "cutout" then return "cutout" end -- fronds, fences, grates: no mortar / brick / sand
  if cls == "fabric" or cls == "skin" then
    if p.use == "mon" then return "mon" end
    return "person"
  end
  return "surface"
end

-- the id a texture-level class falls back to (pure)
M.PRIOR = { stone = "stone", matte = "stone", paint = "paint", wood = "wood", metal = "metal", panel = "metal",
  fabric = "fabric", skin = "skin", water = "water" }

-- per-texel rule on plain numbers (pure; mirrors the shader, used by tests and the harness):
-- t = { fam, groove, hue (deg), sat, lum, range, density, prior (id) }; returns id, confidence
function M.texel(t)
  local I = M.IDS
  local fam = t.fam or "surface"
  if fam == "water" then return I.water, 1 end
  if fam == "glass" then return I.glass, 1 end
  local hue, sat, lum, range = t.hue or 0, t.sat or 0, t.lum or 0, t.range or 0
  if fam == "metal" then
    if sat > 0.35 then return I.paint, math.min(1, (sat - 0.35) * 4 + 0.5) end
    return I.metal, 1
  end
  local skinHue = (hue < 45 or hue > 345) and sat > 0.12 and sat < 0.65 and lum > 0.3
  if fam == "mon" then return I.skin, 1 end
  if fam == "person" then
    if skinHue and range < 0.18 then return I.skin, 0.7 end
    return I.fabric, 0.7
  end
  -- surfaces (rooms, props); cut-outs skip the masonry rules
  local g, dens = t.groove or 0, t.density or 0
  if fam == "cutout" then g, dens = 0, 0; t = setmetatable({ wideDensity = 0 }, { __index = t }) end
  if g > 0.35 then return I.mortar, math.min(1, g) end
  -- a block between supported grooves (bricks, cobbles, tiles): whatever its colour
  local wide = t.wideDensity or 0
  local enc = t.enclosed or wide
  if wide > M.BRICK_WIDE and dens > 0.02 and enc > M.BRICK_ENCLOSED then return I.brick, math.min(1, 0.5 + math.max(dens, wide) * 3) end
  local beige = hue >= 20 and hue <= 70 and sat >= 0.06 and sat <= 0.5 and lum > 0.4
  if fam ~= "cutout" and beige and range < 0.2 and dens < 0.03 then return I.sand, 0.6 end
  local brown = hue >= 15 and hue <= 50 and sat >= 0.25 and sat <= 0.8 and lum < 0.55
  if brown and dens < 0.03 then return I.wood, 0.5 end
  if sat > 0.45 and range < 0.2 then return I.paint, 0.6 end
  if sat < 0.18 then return I.stone, 0.6 end
  return t.prior or I.stone, 0.3
end

-- ---- shader ---------------------------------------------------------------------------------------
-- tex = the line support canvas (r white groove, g black groove, b mask; mipmapped)
M.SRC = [[
uniform Image albTex;
uniform Image s1Tex;
uniform vec2 px;
uniform float k;
uniform vec2 pol;
uniform float useLocal;
uniform float localLod;
uniform float polRatio;
uniform float fam;      // 0 surface, 1 person, 2 mon, 3 metal, 4 water, 5 glass, 6 cut-out
uniform float prior;    // the texture's class id
uniform float dens0;    // the line mip that gives the local groove density
uniform float brickWide;
uniform float brickEnc;
uniform float encReach;
vec3 rgbToHsv(vec3 c) {
    float mx = max(c.r, max(c.g, c.b));
    float mn = min(c.r, min(c.g, c.b));
    float d = mx - mn;
    float h = 0.0;
    if (d > 1e-4) {
        if (mx == c.r) h = mod((c.g - c.b) / d, 6.0);
        else if (mx == c.g) h = (c.b - c.r) / d + 2.0;
        else h = (c.r - c.g) / d + 4.0;
    }
    return vec3(h * 60.0, mx > 1e-4 ? d / mx : 0.0, mx);
}
vec4 outId(float id, float conf) { return vec4(id / 255.0, clamp(conf, 0.0, 1.0), prior / 255.0, 1.0); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 ln = textureLod(tex, uv, 0.0);
    bool cut = fam > 5.5;
    if (ln.b < 0.5 && (fam < 3.5 || cut)) return vec4(0.0, 0.0, prior / 255.0, 1.0);
    if (fam > 4.5 && !cut) return outId(11.0, 1.0);
    if (fam > 3.5 && !cut) return outId(10.0, 1.0);
    // the local colour: the albedo over about one original texel
    vec2 o = px * max(k, 1.0) * 0.5;
    vec3 c = (texture(albTex, uv).rgb * 2.0 + texture(albTex, uv + vec2(o.x, o.y)).rgb + texture(albTex, uv - vec2(o.x, o.y)).rgb
            + texture(albTex, uv + vec2(o.x, -o.y)).rgb + texture(albTex, uv + vec2(-o.x, o.y)).rgb) / 6.0;
    vec3 hsv = rgbToHsv(c);
    float hue = hsv.x;
    float sat = hsv.y;
    float lum = dot(c, vec3(0.299, 0.587, 0.114));
    float range = Texel(s1Tex, uv).g;
    if (fam > 2.5 && !cut) {
        if (sat > 0.35) return outId(6.0, (sat - 0.35) * 4.0 + 0.5);
        return outId(5.0, 1.0);
    }
    bool skinHue = (hue < 45.0 || hue > 345.0) && sat > 0.12 && sat < 0.65 && lum > 0.3;
    if (fam > 1.5 && !cut) return outId(9.0, 1.0);
    if (fam > 0.5 && !cut) {
        if (skinHue && range < 0.18) return outId(9.0, 0.7);
        return outId(8.0, 0.7);
    }
    // surfaces: the voted groove (as the height) -> mortar
    vec2 pw = pol;
    if (useLocal > 0.5) {
        vec2 m = textureLod(tex, uv, localLod).rg;
        float t = clamp(log2((m.r + 1e-3) / (m.g + 1e-3)) / log2(polRatio), -1.0, 1.0);
        pw = vec2(1.0 - smoothstep(0.3, 1.0, -t), 1.0 - smoothstep(0.3, 1.0, t));
    }
    float g = cut ? 0.0 : max(pw.x * ln.r, pw.y * ln.g);
    if (g > 0.35) return outId(2.0, g);
    vec2 dm = textureLod(tex, uv, dens0).rg;
    float dens = cut ? 0.0 : max(pw.x * dm.r, pw.y * dm.g);
    vec2 wm = textureLod(tex, uv, localLod).rg;
    float wide = cut ? 0.0 : max(pw.x * wm.r, pw.y * wm.g);
    // enclosed: grooves on BOTH sides (left + right, or above + below, ~4 original texels away);
    // a texel beside one lone seam has them on one side only
    vec2 eo = px * max(k, 1.0) * encReach;
    vec2 a1 = textureLod(tex, uv + vec2(eo.x, 0.0), dens0).rg;
    vec2 a2 = textureLod(tex, uv - vec2(eo.x, 0.0), dens0).rg;
    vec2 a3 = textureLod(tex, uv + vec2(0.0, eo.y), dens0).rg;
    vec2 a4 = textureLod(tex, uv - vec2(0.0, eo.y), dens0).rg;
    float enc = max(min(max(pw.x * a1.r, pw.y * a1.g), max(pw.x * a2.r, pw.y * a2.g)),
                    min(max(pw.x * a3.r, pw.y * a3.g), max(pw.x * a4.r, pw.y * a4.g)));
    if (cut) enc = 0.0;
    if (wide > brickWide && dens > 0.02 && enc > brickEnc) return outId(1.0, 0.5 + max(dens, wide) * 3.0);
    bool beige = hue >= 20.0 && hue <= 70.0 && sat >= 0.06 && sat <= 0.5 && lum > 0.4;
    if (!cut && beige && range < 0.2 && dens < 0.03) return outId(3.0, 0.6);
    bool brown = hue >= 15.0 && hue <= 50.0 && sat >= 0.25 && sat <= 0.8 && lum < 0.55;
    if (brown && dens < 0.03) return outId(7.0, 0.5);
    if (sat > 0.45 && range < 0.2) return outId(6.0, 0.6);
    if (sat < 0.18) return outId(4.0, 0.6);
    return outId(prior, 0.3);
}
]]

local shader
local function getShader()
  if shader == nil then
    local src = M.SRC
    if not src:find("#pragma language", 1, true) then src = "#pragma language glsl3\n" .. src end
    local ok, made = pcall(love.graphics.newShader, src)
    if not ok then M.lastError = tostring(made); print("TexMatId shader " .. M.lastError) end
    shader = ok and made or false
  end
  return shader or nil
end
M.shader = getShader

-- dst: an rgba8 canvas at the map size; line: the line support canvas (mipmapped);
-- a: { alb, s1, px, k, pol, useLocal, localLod, polRatio, fam (name), prior (class name) }
function M.run(dst, line, a)
  local g = love.graphics
  local sh = getShader()
  if not sh then error("material id shader failed: " .. tostring(M.lastError)) end
  local famId = M.FAMILY[a.fam or "surface"] or 0
  local priorId = M.IDS[M.PRIOR[a.prior or ""] or "none"] or 0
  local sends = { albTex = a.alb, s1Tex = a.s1, px = a.px, k = a.k, pol = a.pol, useLocal = a.useLocal or 0,
    localLod = a.localLod or 0, polRatio = a.polRatio or 1.6, fam = famId, prior = priorId,
    brickWide = M.BRICK_WIDE, brickEnc = M.BRICK_ENCLOSED, encReach = M.ENC_TEXELS, dens0 = math.min(line:getMipmapCount() - 1, math.max(0, math.log(M.DENS_TEXELS * math.max(a.k or 1, 1)) / math.log(2))) }
  g.push("all")
  g.reset()
  g.setCanvas(dst)
  g.setBlendMode("replace", "premultiplied")
  for k2, v in pairs(sends) do if sh:hasUniform(k2) then sh:send(k2, v) end end
  g.setShader(sh)
  local sw, shh = line:getDimensions()
  local dw, dh = dst:getDimensions()
  g.draw(line, 0, 0, 0, dw / sw, dh / shh)
  g.pop()
end

-- a flat map (one id everywhere) as ImageData: textures the bake gives no other maps (glass)
function M.flat(w, h, id, prior)
  local d = love.image.newImageData(math.max(1, w), math.max(1, h), "rgba8")
  local r, b = id / 255, (prior or id) / 255
  d:mapPixel(function() return r, 1, b, 1 end)
  return d
end

-- the share of each id in an ImageData map (pure given getPixel): { [id] = fraction }
function M.histogram(id)
  local w, h = id:getDimensions()
  local n, out = 0, {}
  local step = math.max(1, math.floor(math.sqrt(w * h / 65536)))
  for y = 0, h - 1, step do
    for x = 0, w - 1, step do
      local r = id:getPixel(x, y)
      local v = math.floor(r * 255 + 0.5)
      out[v] = (out[v] or 0) + 1
      n = n + 1
    end
  end
  for k2, v in pairs(out) do out[k2] = v / math.max(n, 1) end
  return out
end

return M
