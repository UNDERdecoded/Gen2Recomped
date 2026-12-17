-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PBR MAP BAKE, ROUND 2 (texture round 2). Shader code, constants and
-- the per-texture decisions only: no game data. Everything is computed on the
-- player's machine from the upscaled albedo of their own disc's textures.
--
-- Round 1 turned brightness into height. The graphics agent (graphics round
-- 5, docs/colosseum/GRAPHICS.md) showed why that fails: on the disc's brick,
-- tile and paving textures the mortar is LIGHTER than the bricks, so the
-- mortar came out raised. Its run-time GfxHeight measures grooves instead.
-- This bake adopts those proposals and keeps the result on disk:
--
--   1. luminance (+ saturation, the alpha mask) at the map size;
--   2. grey-scale morphology at 1.5 and 3 ORIGINAL texels (separable
--      dilate / erode, then closing / opening), in rgba16f;
--   3. the WHITE top-hat (thin light lines: light mortar) and the BLACK
--      top-hat (thin dark lines: dark mortar, panel seams, cracks), each
--      divided by the local range and gated by an absolute contrast - kept
--      as two separate measures;
--   4. line support for each (a groove texel stays a groove only where the
--      groove goes on at both sides along one of four directions);
--   5. statistics (a mip reduction read back once): how much white-line and
--      black-line support the texture has, its saturation, local contrast,
--      blueness and greyness. The texture votes for its groove POLARITY
--      (white only / black only / both) and gets a MATERIAL CLASS;
--   6. the height (16-bit float): 1 - depth x the voted groove measure, plus
--      10 % of the luminance's own fine detail, a half-texel bevel blur;
--   7. the normal map: central differences of the float height, encoded so
--      that the graphics agent's ENHANCED STORE decode (slope = -n.xy / n.z
--      / depth-in-map-texels) gives back the exact slope: n = normalize(
--      -slope x DT, 1) with DT = 2 original texels in map texels (their
--      SURFACE DEPTH 100 %). The alpha keeps the height (8 bit, for parallax);
--   8. ORM: AO = CAVITY ONLY (the height under its own 1.5-texel blur - the
--      coarse levels duplicate SSAO), roughness and metal per material class
--      refined per texel (paint on metal is not metal, fine detail is
--      rougher, dark crevices rougher).
--
-- APPROXIMATE: there is still no geometry behind it. A thin-line classifier
-- with a per-texture vote, not a measurement; the material classes are
-- heuristics from the game's own material flags (environment / sphere maps,
-- blending, skinning, room use) and simple texture statistics.

local B = {}

B.VERSION = 3 -- texture round 3: short mortar segments kept (LINE3), per-texel material ids (TexMatId)
B.LINE_MODE = "r3"           -- "r2" = round 2's line support (comparison harness only)
B.RADII = { 1.5, 3.0 }       -- morphology radii, ORIGINAL texels
B.REACH = 2.5                -- line support reach, ORIGINAL texels
B.GATE = { 0.02, 0.07 }      -- top-hat contrast that counts as a groove (the upscaled albedo is clean)
B.DETAIL = 0.1               -- share of the luminance's own fine detail in the height
B.DEPTH_TEXELS = 2.0         -- full height = this many original texels (= GfxSurface.DEPTH_TEXELS)
B.POL_RATIO = 1.6            -- one polarity wins when its support is this many times the other's
B.POL_MIN = 0.0025
B.BIG_PX = 512 * 512          -- maps above this many texels yield after every pass under a light budget
B.LOCAL_TEXELS = 16          -- the local vote's reach (original texels) where the texture as a whole is undecided           -- below this much line support in total: no vote (both)

-- ---- shaders ------------------------------------------------------------------------------------
B.SRC = {}

-- r = L, g = L (the morphology pair), b = the alpha mask, a = saturation
B.SRC.BLUM = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 t = Texel(tex, uv);
    float L = dot(t.rgb, vec3(0.299, 0.587, 0.114));
    float mx = max(t.r, max(t.g, t.b));
    float mn = min(t.r, min(t.g, t.b));
    return vec4(L, L, step(0.5, t.a), mx > 0.001 ? (mx - mn) / mx : 0.0);
}
]]

-- dilate (r = max of .r) and erode (g = min of .g) along dir, radius in texels; b, a carried
B.SRC.DE = [[
uniform vec2 dir;
uniform float radius;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float mx = c.r;
    float mn = c.g;
    for (int i = -8; i <= 8; i++) {
        float fi = float(i);
        if (abs(fi) <= radius && i != 0) {
            vec4 s = Texel(tex, uv + dir * fi);
            mx = max(mx, s.r);
            mn = min(mn, s.g);
        }
    }
    return vec4(mx, mn, c.b, c.a);
}
]]

-- closing (r = min of the dilation) and opening (g = max of the erosion)
B.SRC.CO = [[
uniform vec2 dir;
uniform float radius;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float mn = c.r;
    float mx = c.g;
    for (int i = -8; i <= 8; i++) {
        float fi = float(i);
        if (abs(fi) <= radius && i != 0) {
            vec4 s = Texel(tex, uv + dir * fi);
            mn = min(mn, s.r);
            mx = max(mx, s.g);
        }
    }
    return vec4(mn, mx, c.b, c.a);
}
]]

-- the two groove measures, kept apart: r = white (thin light lines), g = black
-- (thin dark lines), b = mask, a = the fine-detail height (0.5 = mid)
B.SRC.GROOVE = [[
uniform Image co1;
uniform Image co2;
uniform Image de2;
uniform vec2 gate;
float meas(float th, float rng) { return smoothstep(0.12, 0.5, (th / rng) * smoothstep(gate.x, gate.y, th)); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 l4 = Texel(tex, uv);
    float L = l4.r;
    vec2 a = Texel(co1, uv).rg;   // closing, opening (narrow)
    vec2 b = Texel(co2, uv).rg;   // closing, opening (wide)
    vec2 de = Texel(de2, uv).rg;  // dilate, erode (wide)
    float rng = max(de.r - de.g, 0.06);
    float wth = max(L - a.g, 0.85 * (L - b.g));   // white top-hat
    float bth = max(a.r - L, 0.85 * (b.r - L));   // black top-hat
    float w = meas(max(wth, 0.0), rng) * l4.b;
    float k = meas(max(bth, 0.0), rng) * l4.b;
    float mid = 0.5 * (a.r + a.g);
    float hd = clamp(0.5 + (L - mid) * 1.5, 0.0, 1.0);
    return vec4(w, k, l4.b, hd);
}
]]

-- line support, both measures: kept only as far as the line goes on at both
-- sides along one of four directions
B.SRC.LINE = [[
uniform vec2 px;
uniform float reach;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    vec2 d0 = vec2(px.x, 0.0) * reach;
    vec2 d1 = vec2(0.0, px.y) * reach;
    vec2 d2 = vec2(px.x, px.y) * reach * 0.7071;
    vec2 d3 = vec2(px.x, -px.y) * reach * 0.7071;
    vec2 s = min(Texel(tex, uv + d0).rg, Texel(tex, uv - d0).rg);
    s = max(s, min(Texel(tex, uv + d1).rg, Texel(tex, uv - d1).rg));
    s = max(s, min(Texel(tex, uv + d2).rg, Texel(tex, uv - d2).rg));
    s = max(s, min(Texel(tex, uv + d3).rg, Texel(tex, uv - d3).rg));
    return vec4(min(c.rg, s * 1.25), c.b, c.a);
}
]]

-- texture round 3: line support that keeps SHORT segments. Round 2 kept a
-- groove texel only where the groove went on 2.5 original texels to BOTH
-- sides, so a head joint between two bricks (about 3-4 texels long) dropped.
-- Now also:
--   * a half-reach test that must be ELONGATED: the support along the best
--     direction minus the support along the worst (a speck or blob has
--     support in every direction, a short line only along itself), the
--     line reaching the full distance on at least one side;
--   * a directional CLOSING: a texel between two groove texels about one
--     original texel away on opposite sides (a one-texel break in a joint)
--     counts as groove.
B.SRC.LINE3 = [[
uniform vec2 px;
uniform float reach;
uniform float gap;
vec2 sup(Image t, vec2 uv, vec2 d) { return min(Texel(t, uv + d).rg, Texel(t, uv - d).rg); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    vec2 e0 = vec2(px.x, 0.0);
    vec2 e1 = vec2(0.0, px.y);
    vec2 e2 = vec2(px.x, px.y) * 0.7071;
    vec2 e3 = vec2(px.x, -px.y) * 0.7071;
    // round 2's full-reach support
    vec2 s = max(max(sup(tex, uv, e0 * reach), sup(tex, uv, e1 * reach)), max(sup(tex, uv, e2 * reach), sup(tex, uv, e3 * reach)));
    // half reach, elongated only
    vec2 h0 = sup(tex, uv, e0 * reach * 0.5);
    vec2 h1 = sup(tex, uv, e1 * reach * 0.5);
    vec2 h2 = sup(tex, uv, e2 * reach * 0.5);
    vec2 h3 = sup(tex, uv, e3 * reach * 0.5);
    vec2 hmin = min(min(h0, h1), min(h2, h3));
    // the line must also reach the full distance on at least one side
    // (a segment of 3.75+ texels): elongated specks of sand / noise stay flat
    vec2 o0 = max(Texel(tex, uv + e0 * reach).rg, Texel(tex, uv - e0 * reach).rg);
    vec2 o1 = max(Texel(tex, uv + e1 * reach).rg, Texel(tex, uv - e1 * reach).rg);
    vec2 o2 = max(Texel(tex, uv + e2 * reach).rg, Texel(tex, uv - e2 * reach).rg);
    vec2 o3 = max(Texel(tex, uv + e3 * reach).rg, Texel(tex, uv - e3 * reach).rg);
    vec2 hmax = max(max(min(h0, o0), min(h1, o1)), max(min(h2, o2), min(h3, o3)));
    vec2 el = max(hmax - hmin, 0.0);
    // the directional closing across a short break
    vec2 cl = max(max(sup(tex, uv, e0 * gap), sup(tex, uv, e1 * gap)), max(sup(tex, uv, e2 * gap), sup(tex, uv, e3 * gap)));
    vec2 g = max(c.rg, cl * 0.9);
    vec2 support = max(s, el);
    return vec4(min(g, support * 1.25), c.b, c.a);
}
]]

-- statistics 1: r = saturation, g = local range (contrast), b = white line support, a = black line support
B.SRC.STATS1 = [[
uniform Image lineTex;
uniform Image deTex;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 l = Texel(tex, uv);
    vec2 de = Texel(deTex, uv).rg;
    vec4 ln = Texel(lineTex, uv);
    return vec4(l.a * l.b, (de.r - de.g) * l.b, ln.r, ln.g);
}
]]

-- statistics 2: r = luminance, g = blueness, b = greyness (unsaturated, not dark), a = mask
B.SRC.STATS2 = [[
uniform Image albTex;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 l = Texel(tex, uv);
    vec3 c = Texel(albTex, uv).rgb;
    float blue = clamp(c.b - max(c.r, c.g * 0.85), 0.0, 1.0);
    float grey = (1.0 - smoothstep(0.08, 0.25, l.a)) * smoothstep(0.15, 0.45, l.r);
    return vec4(l.r * l.b, blue * l.b, grey * l.b, l.b);
}
]]

-- the height: 1 - depth x the voted groove measure, the fine detail on top, mask = flat
B.SRC.HEIGHT = [[
uniform vec2 pol;
uniform float amp;
uniform float detail;
uniform float useLocal;
uniform float localLod;
uniform float polRatio;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = textureLod(tex, uv, 0.0);
    vec2 pw = pol;
    if (useLocal > 0.5) {
        // an atlas / a mixed texture: the polarity voted over about 16
        // original texels around (the line support's own mip)
        vec2 m = textureLod(tex, uv, localLod).rg;
        float t = clamp(log2((m.r + 1e-3) / (m.g + 1e-3)) / log2(polRatio), -1.0, 1.0);
        pw = vec2(1.0 - smoothstep(0.3, 1.0, -t), 1.0 - smoothstep(0.3, 1.0, t));
    }
    float g = max(pw.x * c.r, pw.y * c.g);
    float h = 1.0 - amp * g;
    h = mix(h, 1.0 - amp + amp * c.a, detail);
    h = mix(1.0, h, c.b);
    return vec4(h, h, h, 1.0);
}
]]

B.SRC.BLUR = [[
uniform vec2 dir;
uniform float radius;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float s = 0.0;
    float w = 0.0;
    for (int i = -6; i <= 6; i++) {
        float fi = float(i);
        if (abs(fi) <= radius + 0.5) {
            float k = exp(-fi * fi / max(2.0 * radius * radius, 0.5));
            s += Texel(tex, uv + dir * fi).r * k;
            w += k;
        }
    }
    s /= w;
    return vec4(s, s, s, 1.0);
}
]]

-- the normal: the slope of the float height by central differences (+x right,
-- +y = +v = down the image), n = normalize(-slope x dt, 1); a = the height
B.SRC.NORMAL = [[
uniform vec2 px;
uniform float dt;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float h = Texel(tex, uv).r;
    float gx = 0.5 * (Texel(tex, uv + vec2(px.x, 0.0)).r - Texel(tex, uv - vec2(px.x, 0.0)).r);
    float gy = 0.5 * (Texel(tex, uv + vec2(0.0, px.y)).r - Texel(tex, uv - vec2(0.0, px.y)).r);
    vec3 n = normalize(vec3(-gx * dt, -gy * dt, 1.0));
    return vec4(n * 0.5 + 0.5, h);
}
]]

-- AO (cavity only) / roughness / metal. tex = the height, hbTex = its blur,
-- s1Tex / s2Tex = the per-texel statistics, gTex = the groove measures
B.SRC.ORM = [[
uniform Image hbTex;
uniform Image s1Tex;
uniform Image s2Tex;
uniform float aoK;
uniform float baseRough;
uniform float roughDetail;
uniform float metalK;
uniform float metalGrey;
uniform float paintK;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float h = Texel(tex, uv).r;
    float hb = Texel(hbTex, uv).r;
    float ao = clamp(1.0 - aoK * max(hb - h, 0.0), 0.5, 1.0);
    vec4 s1 = Texel(s1Tex, uv);
    vec4 s2 = Texel(s2Tex, uv);
    float sat = s1.r;
    float lum = s2.r;
    float rough = baseRough + roughDetail * smoothstep(0.03, 0.3, s1.g)
                + 0.12 * (1.0 - smoothstep(0.06, 0.25, lum))
                + 0.25 * max(hb - h, 0.0);
    float metal = metalK * mix(1.0, s2.b, metalGrey) * (1.0 - paintK * smoothstep(0.2, 0.5, sat));
    // paint on metal: a dielectric's roughness
    rough = mix(rough, max(rough, 0.45), paintK * smoothstep(0.2, 0.5, sat) * step(0.01, metalK));
    return vec4(ao, clamp(rough, 0.04, 1.0), clamp(metal, 0.0, 1.0), 1.0);
}
]]

-- ---- the decisions (pure: tests) -----------------------------------------------------------------
-- support: { w = mean white-line support, b = mean black-line support }
-- returns { w, b } weights and the name
function B.polarity(support)
  local w, b = support.w or 0, support.b or 0
  if w + b < B.POL_MIN then return { 1, 1 }, "none" end
  if w > b * B.POL_RATIO then return { 1, 0 }, "white" end
  if b > w * B.POL_RATIO then return { 0, 1 }, "black" end
  return { 1, 1 }, "both"
end

-- the material class from the plan (kind, use) + the texture statistics
-- st: { sat, range, w, b, lum, blue, grey, mask } (means over the opaque texels)
-- returns the class and its parameters
B.CLASSES = {
  metal  = { rough = 0.28, roughDetail = 0.25, metal = 0.85, metalGrey = 0.6, paint = 1.0, amp = 0.8, ao = 2.5 },
  panel  = { rough = 0.42, roughDetail = 0.3, metal = 0.35, metalGrey = 0.8, paint = 1.0, amp = 0.9, ao = 2.5 },
  paint  = { rough = 0.5, roughDetail = 0.3, metal = 0, metalGrey = 0, paint = 0, amp = 0.7, ao = 2.0 },
  stone  = { rough = 0.82, roughDetail = 0.15, metal = 0, metalGrey = 0, paint = 0, amp = 1.0, ao = 3.0 },
  wood   = { rough = 0.68, roughDetail = 0.2, metal = 0, metalGrey = 0, paint = 0, amp = 0.6, ao = 2.0 },
  fabric = { rough = 0.86, roughDetail = 0.1, metal = 0, metalGrey = 0, paint = 0, amp = 0.5, ao = 2.0 },
  skin   = { rough = 0.55, roughDetail = 0.15, metal = 0, metalGrey = 0, paint = 0, amp = 0.3, ao = 1.5 },
  water  = { rough = 0.06, roughDetail = 0.05, metal = 0, metalGrey = 0, paint = 0, amp = 0.15, ao = 0.5 },
  matte  = { rough = 0.75, roughDetail = 0.15, metal = 0, metalGrey = 0, paint = 0, amp = 0.8, ao = 2.5 },
  -- texture round 3: a cut-out room / prop texture (palm fronds, fences, grates, plants) is never
  -- stone: round 2 called 8 of them stone (deep grooves along the leaf edges, parallax on a cut-out)
  cutout = { rough = 0.7, roughDetail = 0.1, metal = 0, metalGrey = 0, paint = 0, amp = 0.3, ao = 1.5 },
}

function B.classify(p, st)
  st = st or {}
  local sat, range, lines = st.sat or 0, st.range or 0, (st.w or 0) + (st.b or 0)
  local kind, use = p.kind, p.use or "none"
  local cls
  if kind == "water" or kind == "fx" or p.waterCandidate then
    -- a tiling see-through room surface: water when it is blue, otherwise no maps
    if (st.blue or 0) > 0.04 or kind == "water" then cls = "water" else return "none", nil end
  elseif kind == "metal" then cls = "metal"
  elseif kind == "char" or kind == "mon" then
    -- people's clothes and hair carry fine detail; skin / Pokemon bodies are smooth
    if range > 0.16 and (sat < 0.45 or use == "person") then cls = "fabric" else cls = "skin" end
  elseif p.alpha == "cutout" and (use == "room" or use == "prop" or use == "none") then
    cls = "cutout"
  elseif p.classHint and B.CLASSES[p.classHint] then
    -- texture round 5: the class the SOURCE got (TexEdge5's analysis) when it is mechanical - the
    -- sharpened albedo's statistics moved the lab atlas from panel to stone (relief on a flat panel)
    cls = p.classHint
  else
    -- room / prop surfaces
    local hueWarm = (st.blue or 0) < 0.02
    if sat < 0.12 and (st.grey or 0) > 0.45 and (st.b or 0) > (st.w or 0) and range < 0.22 and lines > 0.006 then cls = "panel"
    elseif lines > 0.01 then cls = "stone"
    elseif sat > 0.35 and range < 0.15 then cls = "paint"
    elseif hueWarm and sat > 0.2 and sat < 0.6 and range > 0.08 and lines < 0.01 then cls = "wood"
    else cls = "matte" end
  end
  local c = B.CLASSES[cls]
  return cls, c
end

-- { [id] = share } -> { name = share } (shares under 0.5 % dropped, 3 decimals; pure)
function B.mixNames(hist)
  local MatId = require("src.colosseum.tex.TexMatId")
  local out = {}
  for id, v in pairs(hist or {}) do
    if v >= 0.005 and MatId.NAMES[id] then out[MatId.NAMES[id]] = math.floor(v * 1000 + 0.5) / 1000 end
  end
  return out
end

-- ---- GPU -----------------------------------------------------------------------------------------
local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local src = B.SRC[name]
    if not src:find("#pragma language", 1, true) then src = "#pragma language glsl3\n" .. src end
    local ok, made = pcall(love.graphics.newShader, src)
    if not ok then B.lastError = name .. ": " .. tostring(made); print("TexEnhanceBake shader " .. B.lastError) end
    s = ok and made or false
    shaders[name] = s
  end
  return s or nil
end
B.shader = shader

local function canvas(w, h, p, fmt, mips)
  local c = love.graphics.newCanvas(w, h, { format = fmt or "rgba16f", mipmaps = mips and "manual" or "none", dpiscale = 1 })
  c:setFilter("nearest", "nearest")
  c:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
  return c
end

local function runPass(dst, name, src, sends)
  local g = love.graphics
  local sh = shader(name)
  if not sh then error("bake shader " .. name .. " failed: " .. tostring(B.lastError)) end
  g.push("all")
  g.reset()
  g.setCanvas(dst)
  g.setBlendMode("replace", "premultiplied")
  for k, v in pairs(sends or {}) do if sh:hasUniform(k) then sh:send(k, v) end end
  g.setShader(sh)
  local sw, shh = src:getDimensions()
  local dw, dh = dst:getDimensions()
  g.draw(src, 0, 0, 0, dw / sw, dh / shh)
  g.pop()
end

-- the mean of a stats canvas (mip reduction, one 1x1 readback)
local function mean(c)
  c:setFilter("linear", "linear")
  c:generateMipmaps()
  local n = c:getMipmapCount()
  local id = c:newImageData(1, n, 0, 0, 1, 1)
  local r, g, b, a = id:getPixel(0, 0)
  id:release()
  return r, g, b, a
end

-- alb: the upscaled albedo canvas (rgba, its alpha = the final alpha);
-- p: the plan (w, h, mapScale, wrapS, wrapT, kind, use)
-- returns { normal = ImageData rgba8, orm = ImageData rgba8, info = {...} }
function B.maps(alb, p)
  local mw, mh = math.max(4, math.floor(p.w * p.mapScale)), math.max(4, math.floor(p.h * p.mapScale))
  local k = mw / math.max(p.w, 1)
  local px = { 1 / mw, 1 / mh }
  local made = {}
  local function C(fmt, mips) local c = canvas(mw, mh, p, fmt, mips); made[#made + 1] = c; return c end
  -- the LIGHT budget yields between steps (every pass pushes / pops its own graphics state)
  local function Y() if p.onPass then p.onPass() end end
  -- texture round 3: a light budget on a large map (an atlas: 2048 x 2048
  -- maps) yields after EVERY pass and before each readback, so one frame never
  -- carries more than one full-size pass (round 2: frames of 0.4 - 0.9 s)
  local big = p.onPass and mw * mh > B.BIG_PX
  local function run(dst, name, src, sends)
    runPass(dst, name, src, sends)
    if big then p.onPass() end
  end
  local ok, res = pcall(function()
    alb:setFilter("linear", "linear")
    alb:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
    local lum = C()
    run(lum, "BLUM", alb)
    -- morphology at both radii
    local a, b = C(), C()
    local outs = {}
    for i, r0 in ipairs(B.RADII) do
      local r = math.max(1, math.min(8, r0 * k))
      run(a, "DE", lum, { dir = { px[1], 0 }, radius = r })
      local de = C()
      run(de, "DE", a, { dir = { 0, px[2] }, radius = r })
      run(b, "CO", de, { dir = { px[1], 0 }, radius = r })
      local co = C()
      run(co, "CO", b, { dir = { 0, px[2] }, radius = r })
      outs[i] = { de = de, co = co }
      Y()
    end
    local groove = C()
    run(groove, "GROOVE", lum, { co1 = outs[1].co, co2 = outs[#outs].co, de2 = outs[#outs].de, gate = B.GATE })
    local line = C("rgba16f", true)
    if B.LINE_MODE == "r2" then
      run(line, "LINE", groove, { px = px, reach = math.max(1.5, B.REACH * k) })
    else
      run(line, "LINE3", groove, { px = px, reach = math.max(1.5, B.REACH * k), gap = math.max(1, k) })
    end
    line:generateMipmaps()
    line:setFilter("linear", "linear")
    line:setMipmapFilter("linear")
    -- the statistics
    local s1, s2 = C("rgba16f", true), C("rgba16f", true)
    run(s1, "STATS1", lum, { lineTex = line, deTex = outs[#outs].de })
    run(s2, "STATS2", lum, { albTex = alb })
    Y()
    local r1, g1, b1, a1 = mean(s1)
    local r2, g2, b2, a2 = mean(s2)
    local m = math.max(a2, 1e-4)
    local st = { sat = r1 / m, range = g1 / m, w = b1 / m, b = a1 / m, lum = r2 / m, blue = g2 / m, grey = b2 / m, mask = a2 }
    s1:setFilter("nearest", "nearest"); s2:setFilter("nearest", "nearest")
    local pol, polName = B.polarity(st)
    local cls, cp = B.classify(p, st)
    if p.statsOnly then return { info = { pol = polName, class = cls, stats = st, mw = mw, mh = mh } } end
    -- texture round 3: the per-texel material ids (TexMatId)
    local MatId = require("src.colosseum.tex.TexMatId")
    local fam = B.matIds ~= false and MatId.family(p, cls, st) or nil
    local function idMap(pw, useLocal, localLod)
      if not fam then return nil end
      if fam == "glass" then return MatId.flat(math.max(1, math.floor(mw / 4)), math.max(1, math.floor(mh / 4)), MatId.IDS.glass) end
      local kc = C("rgba8")
      MatId.run(kc, line, { alb = alb, s1 = s1, px = px, k = k, pol = pw, useLocal = useLocal, localLod = localLod,
        polRatio = B.POL_RATIO, fam = fam, prior = cls })
      if big then p.onPass() end
      return kc:newImageData()
    end
    local localLod = math.min(line:getMipmapCount() - 1, math.log(B.LOCAL_TEXELS * k) / math.log(2))
    -- texture round 4: only the id map (at the original size, to steer TexEdge's per-region upscale)
    if p.idsOnly then return { matid = idMap(pol, (polName == "both") and 1 or 0, localLod), info = { pol = polName, class = cls, stats = st, mw = mw, mh = mh, fam = fam } } end
    if not cp then
      local e1 = love.image.newImageData(1, 1)
      local km = idMap(pol, 0, localLod)
      return { normal = e1, orm = love.image.newImageData(1, 1), matid = km, info = { pol = polName, class = cls, stats = st, mw = mw, mh = mh, fam = fam,
        mix = km and B.mixNames(MatId.histogram(km)) or nil } }
    end
    local amp = cp.amp * (p.ampScale or 1)
    -- the height, bevelled
    local hgt = C()
    run(hgt, "HEIGHT", line, { pol = pol, amp = amp, detail = B.DETAIL, useLocal = (polName == "both") and 1 or 0,
      localLod = localLod, polRatio = B.POL_RATIO })
    local br = math.max(0.5, 0.5 * k)
    run(a, "BLUR", hgt, { dir = { px[1], 0 }, radius = br })
    run(hgt, "BLUR", a, { dir = { 0, px[2] }, radius = br })
    -- the cavity reference: the height blurred over about 1.5 original texels
    local hb = C()
    local cr = math.max(1, 1.5 * k)
    run(a, "BLUR", hgt, { dir = { px[1], 0 }, radius = cr })
    run(hb, "BLUR", a, { dir = { 0, px[2] }, radius = cr })
    Y()
    local nrm = C("rgba8")
    run(nrm, "NORMAL", hgt, { px = px, dt = B.DEPTH_TEXELS * k })
    local orm = C("rgba8")
    run(orm, "ORM", hgt, { hbTex = hb, s1Tex = s1, s2Tex = s2, aoK = cp.ao, baseRough = cp.rough, roughDetail = cp.roughDetail,
      metalK = cp.metal, metalGrey = cp.metalGrey, paintK = cp.paint })
    local km = idMap(pol, (polName == "both") and 1 or 0, localLod)
    if big then p.onPass() end
    local nd = nrm:newImageData()
    if big then p.onPass() end
    return { normal = nd, orm = orm:newImageData(), matid = km,
      info = { pol = polName, class = cls, amp = amp, stats = st, mw = mw, mh = mh, fam = fam, mix = km and B.mixNames(MatId.histogram(km)) or nil } }
  end)
  for _, c in ipairs(made) do pcall(c.release, c) end
  if not ok then error(res, 0) end
  return res
end

return B
