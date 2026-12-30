-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- RUN-TIME SURFACE MAPS FOR THE COLOSSEUM NEXT-GEN MODE (graphics round 5).
--
-- The texture agent's bake (src/colosseum/tex) turns brightness into height:
-- on the disc's brick and tile textures the mortar is usually LIGHTER than
-- the bricks, so the mortar came out raised and the bricks sunk (and the
-- slope is weak). This module derives a height map on the GPU from the
-- texture that is actually bound (the enhanced albedo, or the original),
-- without depending on which way the mortar is painted:
--
--   1. luminance;
--   2. grey-scale morphology at two radii (about 1.5 and 3 texels of the
--      ORIGINAL texture): opening and closing by separable min / max passes;
--   3. a GROOVE measure: the white top-hat (thin bright lines: light mortar)
--      and the black top-hat (thin dark lines: dark mortar, outlines, cracks),
--      whichever is larger, divided by the local range (dilate - erode at the
--      wide radius) and gated by an absolute contrast - thin lines of either
--      polarity become grooves, wide areas (bricks, tiles, stones) stay up;
--   4. LINE SUPPORT: a groove texel stays a groove only if the groove goes on
--      on both sides along one of four directions (2.5 original texels away):
--      mortar lines, junctions and cracks stay, isolated specks and stains go;
--      then a little of the luminance's own fine detail on top (10 %);
--   5. a small blur (the bevel of the edges), then the slope by central
--      differences.
--
-- Output: one rgba8 canvas with mipmaps: rg = the slope (height per texel,
-- x 4, 0.5 = flat), a = the height (1 = the top surface). Built at the start
-- of a frame (Gfx.bind) within a time budget, kept per image in a weak table,
-- released with its texture cache. Everything is computed from the texture
-- the player's disc gave; nothing is stored on disk.
--
-- APPROXIMATE: there is no real geometry behind it. It is a classifier of
-- thin lines, so painted thin lines (stains, signs) also become grooves.
--
-- Graphics round 6 adds:
--   * DENOISE (MAP DENOISE): original textures (CMPR / paletted, worked on at
--     2x) get an edge-aware 5 x 5 bilateral pass on the luminance first, so
--     block noise does not turn into bumps;
--   * the VOTE (MAP POLARITY VOTE): the white and black top-hats are summed
--     over the whole texture (a GPU reduction read back once): when one
--     polarity clearly wins (light mortar or dark mortar) the other is damped
--     to 35 %, so painted lines of the other polarity stay flat; a texture
--     whose grooves cover too little or too much of it is "not a tiled
--     surface" (rec.vote.tiled = false: GfxSurface gives it a flatter face and
--     no parallax, GfxMatClass may call it ground);
--   * a DETAIL kind for people and POKeMON: no grooves at all, only the
--     luminance's own fine detail (normal detail, no parallax);
--   * the disk cache (GfxMapCache): a map is loaded from the cache folder
--     instead of rebuilt when one with the same key is there.

local H = {}

H.CAP = 2048          -- largest map side
H.BUDGET_MS = 6       -- per frame (at least one map per frame is built)
H.ENC = 4             -- slope encoding gain (decoded with / 4 in the shader)
H.RADII = { 1.5, 3.0 } -- morphology radii in ORIGINAL texels
H.REACH = 2.5         -- line support reach in ORIGINAL texels
H.DETAIL = 0.1        -- share of the luminance's own fine detail in the height
H.UPSAMPLE = 2        -- originals (not enhanced) are worked on at this scale
H.GATE = { 0.02, 0.07 }      -- top-hat contrast that counts as a groove (enhanced textures)
H.GATE_ORIG = { 0.045, 0.13 } -- the same on original textures (block noise)
H.VERSION = 7                -- maps built by this code (the disk cache key; 7 = round 7's local vote)
H.VOTE_WIN = 1.5             -- one polarity's sum this many times the other's wins the vote
H.VOTE_DAMP = 0.35           -- the losing polarity's weight
H.TILED = { 0.012, 0.55 }    -- groove share of a tiled surface (below / above: not tiled)
H.opts = { vote = true, denoise = true, cache = true, localVote = true, paint = true } -- paint: round 8
-- round 7: the LOCAL vote - the polarity decided per area (about LOCAL_AREA original texels)
-- where the area has groove evidence; the texture's own vote only where it has none
H.LOCAL_AREA = 16
-- round 7: battle stage floors (kind "stage"): wider, softer seams and more of the fine detail
H.STAGE = { radiusK = 2.5, gate = { 0.016, 0.06 }, detail = 0.22, v = 2 } -- v: in the disk cache key
H.smaps = setmetatable({}, { __mode = "k" }) -- img -> STAGE map record
H.dmaps = setmetatable({}, { __mode = "k" }) -- img -> DETAIL map record (people, POKeMON)

-- gfxperf2: PHONES (USER: "we want the bump maps and light beams on even on phones" - cheaper, never off): the map side
-- capped at PHONE_CAP (a 2048 map is 22 MB and one build is the whole frame's GPU work on a phone; 1024 = a quarter of
-- both) and a smaller build budget per frame (still at least one map a frame). The disk cache key follows the cap used.
H.PHONE_CAP = 1024
H.PHONE_BUDGET_MS = 3
function H.phoneLimits(phone)
  if phone then return math.min(H.PHONE_CAP, H.CAP), math.min(H.PHONE_BUDGET_MS, H.BUDGET_MS) end
  return H.CAP, H.BUDGET_MS
end
H.curCap = nil -- gfxperf2: the cap of the last H.update (cacheKey's map size)

H.maps = setmetatable({}, { __mode = "k" }) -- img -> map record | "pending" | false
H.queue = {}
H.stats = { built = 0, ms = 0, lastMs = 0, pending = 0, bytes = 0, errors = 0 }
H.lastError = nil

-- ---- shaders (code and constants only) ------------------------------------------------------------
H.SRC = {}

H.SRC.LUM = [[
uniform float paint;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 t = Texel(tex, uv);
    float L = dot(t.rgb, vec3(0.299, 0.587, 0.114));
    float mask = step(0.5, t.a);
    // round 8 PAINT GUARD: saturated paint that is not a sandy / stone hue (the Pokemon Center's
    // red ball logos, painted signs) carries no relief: flat at the top, so parallax does not pull
    // the wall's grey over it and the relief light does not outline it in white
    if (paint > 0.5) {
        float mx = max(t.r, max(t.g, t.b));
        float mn = min(t.r, min(t.g, t.b));
        float d = mx - mn;
        float sat = mx > 0.001 ? d / mx : 0.0;
        float hue = 0.0;
        if (d > 1e-4) {
            if (mx == t.r) { hue = 60.0 * mod((t.g - t.b) / d, 6.0); }
            else if (mx == t.g) { hue = 60.0 * ((t.b - t.r) / d + 2.0); }
            else { hue = 60.0 * ((t.r - t.g) / d + 4.0); }
        }
        float earthy = smoothstep(8.0, 16.0, hue) * (1.0 - smoothstep(70.0, 80.0, hue));
        float pk = smoothstep(0.40, 0.55, sat) * smoothstep(0.12, 0.22, mx) * (1.0 - earthy);
        mask *= 1.0 - pk;
    }
    return vec4(L, L, mask, 1.0);
}
]]

-- dilate (r = max of .r) and erode (g = min of .g) along dir, radius r texels
H.SRC.DE = [[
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
    return vec4(mx, mn, c.b, 1.0);
}
]]

-- the second half: closing (r = min of the dilation) and opening (g = max of the erosion)
H.SRC.CO = [[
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
    return vec4(mn, mx, c.b, 1.0);
}
]]

-- the groove measure -> height (r)
H.SRC.GROOVE = [[
uniform Image co1;
uniform Image co2;
uniform Image de2;
uniform vec2 gate;
uniform vec2 pol;     // round 6: the weights of the white / black top-hat (the vote)
uniform float grooveOn;
uniform Image vmap;   // round 7: the vote measure averaged over an area (r white, g black)
uniform float localVote;
uniform float damp;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 l4 = Texel(tex, uv);
    float L = l4.r;
    vec2 a = Texel(co1, uv).rg;   // closing, opening (narrow)
    vec2 b = Texel(co2, uv).rg;   // closing, opening (wide)
    vec2 de = Texel(de2, uv).rg;  // dilate, erode (wide)
    vec2 pw = pol;
    if (localVote > 0.5) {
        // round 7: this area's own vote where it has evidence (mixed atlases:
        // light mortar on the bricks, dark gaps between the cobbles)
        vec2 lv = Texel(vmap, uv).rg;
        float conf = smoothstep(0.004, 0.025, lv.x + lv.y);
        float r = (lv.x + 1e-4) / (lv.y + 1e-4);
        float lw = smoothstep(1.15, 1.8, r);
        float ld = smoothstep(1.15, 1.8, 1.0 / r);
        vec2 loc = vec2(mix(1.0, damp, ld), mix(1.0, damp, lw));
        pw = mix(pol, loc, conf);
    }
    float th1 = max(pw.x * (L - a.g), pw.y * (a.r - L));
    float th2 = max(pw.x * (L - b.g), pw.y * (b.r - L));
    float th = max(th1, 0.85 * th2);
    float rng = max(de.r - de.g, 0.06);
    float g = (th / rng) * smoothstep(gate.x, gate.y, th);
    g = smoothstep(0.12, 0.5, g) * l4.b * grooveOn;
    float mid = 0.5 * (a.r + a.g);
    float hd = clamp(0.5 + (L - mid) * 1.5, 0.0, 1.0);
    return vec4(g, hd, l4.b, 1.0);
}
]]

-- line support: a groove pixel is kept only as far as the groove continues on
-- both sides along one of four directions (mortar lines, junctions and
-- cracks pass; isolated specks and stains - blobs smaller than 2 x reach - drop)
H.SRC.LINE = [[
uniform vec2 px;
uniform float reach;
uniform float detail;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float g = c.r;
    float sup = 0.0;
    vec2 d0 = vec2(px.x, 0.0) * reach;
    vec2 d1 = vec2(0.0, px.y) * reach;
    vec2 d2 = vec2(px.x, px.y) * reach * 0.7071;
    vec2 d3 = vec2(px.x, -px.y) * reach * 0.7071;
    sup = max(sup, min(Texel(tex, uv + d0).r, Texel(tex, uv - d0).r));
    sup = max(sup, min(Texel(tex, uv + d1).r, Texel(tex, uv - d1).r));
    sup = max(sup, min(Texel(tex, uv + d2).r, Texel(tex, uv - d2).r));
    sup = max(sup, min(Texel(tex, uv + d3).r, Texel(tex, uv - d3).r));
    float gl = min(g, sup * 1.25);
    float h = mix(1.0 - gl, c.g, detail);
    h = mix(1.0, h, c.b);
    return vec4(h, h, h, 1.0);
}
]]

-- round 6: the vote's per-texel measure: r = white groove, g = black groove (gated like GROOVE), a = 1
H.SRC.VOTE = [[
uniform Image co1;
uniform Image co2;
uniform Image de2;
uniform vec2 gate;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 l4 = Texel(tex, uv);
    float L = l4.r;
    vec2 a = Texel(co1, uv).rg;
    vec2 b = Texel(co2, uv).rg;
    vec2 de = Texel(de2, uv).rg;
    float w = max(max(L - a.g, 0.0), 0.85 * max(L - b.g, 0.0));
    float k = max(max(a.r - L, 0.0), 0.85 * max(b.r - L, 0.0));
    float rng = max(de.r - de.g, 0.06);
    float gw = smoothstep(0.12, 0.5, (w / rng) * smoothstep(gate.x, gate.y, w)) * l4.b;
    float gb = smoothstep(0.12, 0.5, (k / rng) * smoothstep(gate.x, gate.y, k)) * l4.b;
    return vec4(gw, gb, 0.0, 1.0);
}
]]

-- round 6: an edge-aware 5 x 5 bilateral on the luminance (original textures' block noise)
H.SRC.DENOISE = [[
uniform vec2 px;
uniform float sigma;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 c = Texel(tex, uv);
    float L = c.r;
    float s = 0.0;
    float w = 0.0;
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            float v = Texel(tex, uv + vec2(float(x), float(y)) * px).r;
            float d = v - L;
            float k = exp(-float(x * x + y * y) / 4.5) * exp(-d * d / (2.0 * sigma * sigma));
            s += v * k;
            w += k;
        }
    }
    s /= max(w, 1e-5);
    return vec4(s, s, c.b, 1.0);
}
]]

H.SRC.BLUR = [[
uniform vec2 dir;
uniform float radius;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float s = 0.0;
    float w = 0.0;
    for (int i = -4; i <= 4; i++) {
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

-- the slope by central differences (+y = +v = down the image), height in alpha
H.SRC.SLOPE = [[
uniform vec2 px;
uniform float enc;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float h = Texel(tex, uv).r;
    float gx = 0.5 * (Texel(tex, uv + vec2(px.x, 0.0)).r - Texel(tex, uv - vec2(px.x, 0.0)).r);
    float gy = 0.5 * (Texel(tex, uv + vec2(0.0, px.y)).r - Texel(tex, uv - vec2(0.0, px.y)).r);
    return vec4(0.5 + 0.5 * clamp(gx * enc, -1.0, 1.0), 0.5 + 0.5 * clamp(gy * enc, -1.0, 1.0), 1.0, h);
}
]]

local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local ok, made = pcall(love.graphics.newShader, H.SRC[name])
    if not ok then H.lastError = "shader " .. name .. ": " .. tostring(made); made = false end
    shaders[name] = made
    s = made
  end
  return s or nil
end

-- ---- temporary canvases (pooled by size, dropped when the queue has been empty a while) ----------
local pool = {}
local poolMB, poolSize = 0, nil -- droid602: what the pool holds; the map size it was last used for
local idleFrames = 0
local function tmpFormat()
  local ok, f = pcall(love.graphics.getCanvasFormats, true)
  if ok and f and f.rgba16f then return "rgba16f" end
  return "normal"
end
local function tmp(name, w, h, wrapS, wrapT)
  local key = name .. w .. "x" .. h
  local c = pool[key]
  if not c then
    local fmt = tmpFormat()
    local ok, made = pcall(love.graphics.newCanvas, w, h, { format = fmt, dpiscale = 1 })
    if not ok then ok, made = pcall(love.graphics.newCanvas, w, h, { dpiscale = 1 }) end
    if not ok then error(made, 0) end
    c = made
    c:setFilter("nearest", "nearest")
    pool[key] = c
    poolMB = poolMB + w * h * (fmt == "rgba16f" and 8 or 4) / 1048576 -- droid602
  end
  pcall(c.setWrap, c, wrapS, wrapT)
  return c
end
function H.releasePool()
  for k, c in pairs(pool) do pcall(c.release, c); pool[k] = nil end
  poolMB, poolSize = 0, nil -- droid602
end
-- droid602 (CPLUS-MODELS-3's report: ~690 MB more texture memory after some room loads, GLES and desktop alike): one 2048 x
-- 2048 map took nine full-size work canvases of 32 MB and their halving chains, every other map size its own set, and all
-- of it stayed until the queue had been empty for 120 frames. TIGHT: a map takes six (H.build: a canvas is used again once
-- its content was read for the last time - the same passes in the same order, the same map); another size's set is dropped
-- first once more than POOL_MB is held; a set over POOL_MB goes after POOL_IDLE empty frames.
H.TIGHT = true
H.POOL_MB = 48
H.POOL_IDLE = 6
function H.poolMB() return poolMB end
local function poolFor(w, h)
  local size = w .. "x" .. h
  if H.TIGHT and poolSize and poolSize ~= size and poolMB > H.POOL_MB then H.releasePool() end
  poolSize = size
end

-- the map size for an image: its own size, the long side capped; an image at
-- its original size (not enhanced) is worked on at twice its size (bilinear),
-- so the morphology has whole texels to work with on 1-texel mortar
function H.sizeFor(iw, ih, cap, origW)
  cap = cap or H.CAP
  local up = (origW and iw <= origW) and H.UPSAMPLE or 1
  local s = math.min(up, cap / math.max(iw, ih, 1))
  return math.max(4, math.floor(iw * s + 0.5)), math.max(4, math.floor(ih * s + 0.5))
end

-- morphology radii in map texels for a map of mapW made from an original of origW texels
function H.radii(mapW, origW)
  local k = (mapW or 1) / math.max(origW or mapW or 1, 1)
  local out = {}
  for i, r in ipairs(H.RADII) do out[i] = math.max(1, math.min(8, r * k)) end
  return out, k
end

-- the settings a map depends on (kind, vote, denoise)
function H.sig(kind)
  return ((kind == "detail" and "d") or (kind == "stage" and ("s" .. H.STAGE.v)) or "g") .. (H.opts.vote and "v" or "") .. (H.opts.denoise and "n" or "")
    -- (round 7: the local vote is the default from map VERSION 7; maps without it are marked x)
    .. ((not H.opts.localVote and kind ~= "detail") and "x" or "")
    -- (round 8: the PAINT GUARD's maps are marked p; maps without it keep their old keys)
    .. ((H.opts.paint ~= false and kind ~= "detail") and "p" or "")
    .. ((H.opts.pbr and kind ~= "detail") and ("b" .. require("src.colosseum.render.gfx.GfxPbr1").MAPV) or "") -- pbr1: bevelled height (GfxPbr1)
end

-- ---- requests ------------------------------------------------------------------------------------
local function tableFor(kind) return (kind == "detail" and H.dmaps) or (kind == "stage" and H.smaps) or H.maps end

-- the map record of an image, or nil (queued: ready in a later frame);
-- kind = "groove" (rooms, stages, props) or "detail" (people, POKeMON);
-- owner = the screen (its cache: the disk cache)
H.NATIVE = setmetatable({}, { __mode = "k" }) -- cpfloor2: pictures we paint at full sharpness ourselves (polish/FloorTex2): their maps stay their size (else 2 x a side: 22 MB each)
function H.get(img, origW, kind, owner)
  kind = kind or "groove"
  local t = tableFor(kind)
  local m = t[img]
  -- a map built under other MAP VOTE / DENOISE settings is rebuilt
  if type(m) == "table" and m.sig and m.sig ~= H.sig(kind) then
    H.stats.bytes = H.stats.bytes - (m.bytes or 0)
    pcall(m.map.release, m.map)
    t[img] = nil
    m = nil
    H.gen607 = H.gen607 + 1 -- droid607
  end
  if type(m) == "table" then return m end
  if m == false then return nil, true end -- droid607: + true = there will be none
  if m == nil and img then
    t[img] = "pending"
    H.queue[#H.queue + 1] = { img = img, origW = origW, kind = kind, owner = owner }
  end
  return nil
end

H.gen607 = 0 -- droid607 (GfxBind607: a kept answer may name a map that is gone)
function H.release(img)
  H.gen607 = H.gen607 + 1 -- droid607
  for _, t in ipairs({ H.maps, H.dmaps, H.smaps }) do
    local m = t[img]
    if type(m) == "table" and m.map then
      H.stats.bytes = H.stats.bytes - (m.bytes or 0)
      pcall(m.map.release, m.map)
    end
    t[img] = nil
  end
end

function H.releaseAll()
  local imgs = {}
  for img in pairs(H.maps) do imgs[#imgs + 1] = img end
  for img in pairs(H.dmaps) do imgs[#imgs + 1] = img end
  for img in pairs(H.smaps) do imgs[#imgs + 1] = img end
  for _, img in ipairs(imgs) do H.release(img) end
  H.queue = {}
  H.releasePool()
end

-- ---- building ------------------------------------------------------------------------------------
local function run(dst, sh, src, uniforms)
  local G = love.graphics
  G.setCanvas(dst)
  G.setShader(sh)
  if uniforms then for k, v in pairs(uniforms) do if sh:hasUniform(k) then sh:send(k, v) end end end
  local sw, shh = src:getDimensions()
  local dw, dh = dst:getDimensions()
  G.draw(src, 0, 0, 0, dw / sw, dh / shh)
end

-- the vote (pure): sums of the white / black groove measure and the texel
-- count -> { light, dark, tiled, share, ratio }
function H.voteOf(sumW, sumB, n)
  n = math.max(n or 1, 1)
  local share = math.max(sumW, sumB) / n
  local light = sumW > H.VOTE_WIN * sumB and sumW > 0
  local dark = sumB > H.VOTE_WIN * sumW and sumB > 0
  local tiled = share >= H.TILED[1] and share <= H.TILED[2]
  return { light = light, dark = dark, tiled = tiled, share = share, ratio = (sumW + 1e-6) / (sumB + 1e-6) }
end

-- the polarity weights a vote gives (white, black)
function H.polarity(vote)
  if not vote then return { 1, 1 } end
  if vote.light then return { 1, H.VOTE_DAMP } end
  if vote.dark then return { H.VOTE_DAMP, 1 } end
  return { 1, 1 }
end

-- the sums of a canvas's r and g (a linear halving chain to 8 x 8, read back)
local function reduce(src, w, h)
  local G = love.graphics
  local cur, cw, ch = src, w, h
  local fm, fx = src:getFilter()
  while cw > 8 or ch > 8 do
    local nw, nh = math.max(8, math.ceil(cw / 2)), math.max(8, math.ceil(ch / 2))
    local dst = tmp("red" .. nw .. "x" .. nh, nw, nh, "clamp", "clamp")
    pcall(cur.setFilter, cur, "linear", "linear")
    G.setCanvas(dst)
    G.setShader()
    G.draw(cur, 0, 0, 0, nw / cw, nh / ch)
    if cur ~= src then pcall(cur.setFilter, cur, "nearest", "nearest") end
    cur, cw, ch = dst, nw, nh
  end
  pcall(src.setFilter, src, fm, fx)
  G.setCanvas()
  local d = cur:newImageData()
  local sr, sg = 0, 0
  local iw, ih = d:getDimensions()
  for y = 0, ih - 1 do for x = 0, iw - 1 do local r, g = d:getPixel(x, y); sr, sg = sr + r, sg + g end end
  d:release()
  pcall(cur.setFilter, cur, "nearest", "nearest")
  local k = (w * h) / (iw * ih)
  return sr * k, sg * k, w * h
end

-- round 7: a canvas averaged down to about one texel per `area` map texels
-- (linear halvings; sampled bilinear it is a smooth local mean)
function H.areaMap(src, w, h, area)
  local G = love.graphics
  local tw, th = math.max(2, math.floor(w / math.max(area, 1))), math.max(2, math.floor(h / math.max(area, 1)))
  local cur, cw, ch = src, w, h
  local fm, fx = src:getFilter()
  local ws, wt = src:getWrap()
  G.setShader()
  while cw > tw or ch > th do
    local nw, nh = math.max(tw, math.ceil(cw / 2)), math.max(th, math.ceil(ch / 2))
    local dst = tmp("area" .. nw .. "x" .. nh, nw, nh, ws, wt)
    pcall(cur.setFilter, cur, "linear", "linear")
    G.setCanvas(dst)
    G.draw(cur, 0, 0, 0, nw / cw, nh / ch)
    if cur ~= src then pcall(cur.setFilter, cur, "nearest", "nearest") end
    cur, cw, ch = dst, nw, nh
  end
  pcall(src.setFilter, src, fm, fx)
  if cur ~= src then pcall(cur.setFilter, cur, "linear", "linear") end
  return cur
end

-- one map from one image (call between push("all") / pop)
function H.build(img, origW, cap, kind)
  local G = love.graphics
  kind = kind or "groove"
  local iw, ih = img:getDimensions()
  if H.NATIVE[img] then cap = math.min(cap or H.CAP, math.max(iw, ih)) end -- cpfloor2
  local w, h = H.sizeFor(iw, ih, cap, origW)
  local wrapS, wrapT = img:getWrap()
  local radii, k = H.radii(w, origW or iw)
  local stage = kind == "stage"
  if stage then for i, r in ipairs(radii) do radii[i] = math.max(1, math.min(8, r * H.STAGE.radiusK)) end end
  local sh = {}
  for _, n in ipairs({ "LUM", "DE", "CO", "GROOVE", "LINE", "BLUR", "SLOPE", "VOTE", "DENOISE" }) do
    sh[n] = shader(n)
    if not sh[n] then return false end
  end
  G.setBlendMode("replace", "premultiplied")
  G.setColor(1, 1, 1, 1)
  G.origin()
  -- 1. luminance (the image's own filter, linear for the downscale)
  local fMin, fMag = img:getFilter()
  pcall(img.setFilter, img, "linear", "linear")
  poolFor(w, h) -- droid602
  local tight = H.TIGHT -- droid602
  local lum = tmp((tight and (origW or iw) >= iw and H.opts.denoise) and "a" or "lum", w, h, wrapS, wrapT) -- droid602: before the denoise pass the raw one may lie in "a" (written next in step 2)
  run(lum, sh.LUM, img, { paint = (H.opts.paint ~= false and kind ~= "detail") and 1 or 0 })
  pcall(img.setFilter, img, fMin, fMag)
  local px = { 1 / w, 1 / h }
  local orig = (origW or iw) >= iw
  -- 1b. round 6: denoise the originals (edge-aware)
  local denoised = false
  if orig and H.opts.denoise then
    local dn = tmp(tight and "lum" or "dn", w, h, wrapS, wrapT) -- droid602
    run(dn, sh.DENOISE, lum, { px = px, sigma = 0.05 })
    lum = dn
    denoised = true
  end
  -- 2. morphology at both radii
  local a, b = tmp("a", w, h, wrapS, wrapT), tmp("b", w, h, wrapS, wrapT)
  local outs = {}
  for i, r in ipairs(radii) do
    run(a, sh.DE, lum, { dir = { px[1], 0 }, radius = r })
    local de = tmp("de" .. (tight and "" or i), w, h, wrapS, wrapT) -- droid602: only the last radius's is read again
    run(de, sh.DE, a, { dir = { 0, px[2] }, radius = r })
    run(b, sh.CO, de, { dir = { px[1], 0 }, radius = r })
    local co = tmp("co" .. i, w, h, wrapS, wrapT)
    run(co, sh.CO, b, { dir = { 0, px[2] }, radius = r })
    outs[i] = { de = de, co = co }
  end
  -- originals keep their compression noise (the enhanced ones were cleaned): a higher contrast gate
  local gate = orig and H.GATE_ORIG or H.GATE
  if stage then gate = H.STAGE.gate end
  local grooves = { co1 = outs[1].co, co2 = outs[#outs].co, de2 = outs[#outs].de, gate = gate }
  -- 2b. round 6: the vote (polarity, tiled)
  local vote
  local vmap
  if (kind == "groove" or stage) and H.opts.vote then
    run(b, sh.VOTE, lum, grooves)
    -- round 7: the area average of the measure (the local vote) before the reduction
    if H.opts.localVote then vmap = H.areaMap(b, w, h, H.LOCAL_AREA * k) end
    local sw, sb, n = reduce(b, w, h)
    G.setBlendMode("replace", "premultiplied")
    vote = H.voteOf(sw, sb, n)
  end
  grooves.vmap = vmap or lum
  grooves.localVote = vmap and 1 or 0
  grooves.damp = H.VOTE_DAMP
  -- 3. groove -> height
  grooves.pol = H.polarity(vote)
  grooves.grooveOn = kind == "detail" and 0 or 1
  run(b, sh.GROOVE, lum, grooves)
  local pbrDone = H.opts.pbr and kind ~= "detail" and require("src.colosseum.render.gfx.GfxPbr1").height(run, b, a, tmp(tight and "co1" or "pb", w, h, wrapS, wrapT), px, math.max(1.5, H.REACH * k * (stage and 1.5 or 1)), k, kind, lum) -- pbr1: bevelled height + detail
  if not pbrDone then run(a, sh.LINE, b, { px = px, reach = math.max(1.5, H.REACH * k * (stage and 1.5 or 1)),
    detail = (kind == "detail" and 1) or (stage and H.STAGE.detail) or H.DETAIL }) end
  -- 4. bevel blur (about half an original texel)
  local br = math.max(0.5, 0.5 * k)
  run(b, sh.BLUR, a, { dir = { px[1], 0 }, radius = br })
  run(a, sh.BLUR, b, { dir = { 0, px[2] }, radius = br })
  -- 5. slope + height into the kept map
  local okM, map = pcall(G.newCanvas, w, h, { mipmaps = "auto", dpiscale = 1 })
  if not okM then okM, map = pcall(G.newCanvas, w, h, { dpiscale = 1 }) end
  if not okM then H.lastError = tostring(map); return false end
  pcall(map.setWrap, map, wrapS, wrapT)
  run(map, sh.SLOPE, a, { px = px, enc = H.ENC })
  G.setCanvas()
  G.setShader()
  pcall(map.setFilter, map, "linear", "linear", 16)
  pcall(map.setMipmapFilter, map, "linear")
  local bytes = math.floor(w * h * 4 * 4 / 3)
  return { map = map, w = w, h = h, k = k, origW = origW or iw, bytes = bytes, kind = kind, vote = vote, denoised = denoised, sig = H.sig(kind) }
end

-- the disk cache's key of a map (nil: not cacheable)
function H.cacheKey(img, origW, kind)
  local MCache = package.loaded["src.colosseum.render.gfx.GfxMapCache"]
  local hash = MCache and MCache.hashOf[img]
  if not hash then return nil end
  local iw, ih = img:getDimensions()
  local w, h = H.sizeFor(iw, ih, H.curCap or H.CAP, origW) -- gfxperf2: the cap in use (phones: PHONE_CAP)
  local flags = H.sig(kind)
  return ("%s_%dx%d_%s_%d"):format(hash, w, h, flags, H.VERSION)
end

-- build queued maps within the budget (at least one); call at a frame's start
function H.update(budgetMs, cap)
  H.curCap = cap -- gfxperf2
  local MCache = package.loaded["src.colosseum.render.gfx.GfxMapCache"]
  if MCache then MCache.poll() end
  if #H.queue == 0 then
    idleFrames = idleFrames + 1
    if idleFrames == 120 or (H.TIGHT and idleFrames == H.POOL_IDLE and poolMB > H.POOL_MB) then H.releasePool() end -- droid602
    H.stats.pending = 0
    return 0
  end
  idleFrames = 0
  local t0 = love.timer.getTime()
  local n = 0
  love.graphics.push("all")
  local ok, e = pcall(function()
    local i = 1
    while i <= #H.queue do
      local q = H.queue[i]
      local t = tableFor(q.kind)
      local state = t[q.img]
      if state ~= "pending" and state ~= "loading" then
        table.remove(H.queue, i)
      elseif state == "loading" then
        i = i + 1 -- the disk cache is decoding it
      else
        -- round 6: the disk cache first
        local key = H.opts.cache and MCache and H.cacheKey(q.img, q.origW, q.kind)
        if key and not q.noCache and MCache.load(q.owner, key, function(image, meta)
            if t[q.img] ~= "loading" then pcall(image.release, image); return end
            local iw, ih = image:getDimensions()
            pcall(image.setFilter, image, "linear", "linear", 16)
            pcall(image.setMipmapFilter, image, "linear")
            local rec = { map = image, w = iw, h = ih, k = iw / math.max(q.origW or iw, 1), origW = q.origW, bytes = math.floor(iw * ih * 4 * 4 / 3),
              kind = q.kind, vote = meta and meta.vote, fromDisk = true, sig = H.sig(q.kind) }
            t[q.img] = rec
            H.stats.loaded = (H.stats.loaded or 0) + 1
            H.stats.bytes = H.stats.bytes + rec.bytes
          end, function()
            if t[q.img] == "loading" then t[q.img] = "pending" end
            q.noCache = true
          end) then
          t[q.img] = "loading"
          i = i + 1
        else
          table.remove(H.queue, i)
          local okB, rec = pcall(H.build, q.img, q.origW, cap, q.kind)
          if okB and rec then
            t[q.img] = rec
            H.stats.built = H.stats.built + 1
            H.stats.bytes = H.stats.bytes + rec.bytes
            if key then MCache.save(q.owner, key, rec) end
          else
            t[q.img] = false
            H.stats.errors = H.stats.errors + 1
            if not okB then H.lastError = tostring(rec) end
          end
          n = n + 1
        end
      end
      if (love.timer.getTime() - t0) * 1000 >= (budgetMs or H.BUDGET_MS) then break end
    end
  end)
  love.graphics.pop()
  if not ok then H.lastError = tostring(e) end
  local ms = (love.timer.getTime() - t0) * 1000
  H.stats.ms = H.stats.ms + ms
  H.stats.lastMs = ms
  H.stats.pending = #H.queue
  return n
end

return H
