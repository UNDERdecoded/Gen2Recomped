-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE ROUND 4: TEXTURE-TYPE-AWARE UPSCALING + THE SAFETY CHECK.
--
-- Round 3 sent every texel through the network (or the external tool). On
-- flat-shaded, crisp-edged, mechanical / UI-like texels (panels, machines,
-- signs, labels, icons, palette textures) the network smears, wobbles,
-- recolours or invents strokes. Here, per texture (TexEdge.refine, called from
-- TexEnhance.finish on the upscaled RGB, with the pre-processed source):
--
--  1. the material ids at the ORIGINAL size (TexEnhanceBake idsOnly, the
--     round-3 TexMatId rules) and the texture class;
--  2. REGION: per source texel, how well its 4x4 neighbourhood is two colours
--     (the inner 2x2's farthest pair; bimodal along that axis, small residual,
--     contrast) and how flat it is;
--  3. PRIOR: per source texel, how mechanical it is (metal / paint ids 1.0,
--     panels' unclassified texels 0.8, sand 0, stone 0.2, skin 0.25, ...;
--     palette formats C4 / C8 / I4 / IA4 at least 0.9);
--  4. EDGE_UP: the two-colour edge scaler at the target scale (TexEdgeShaders:
--     cluster colours switched on a half Catmull-Rom / half Gaussian membership
--     contour, anti-aliased over one output pixel; flat or mottled windows
--     smoothed by a bilateral filter (range sigma 0.06);
--     elsewhere Catmull-Rom clamped to the inner 2x2);
--  5. BACKPROJ: the network output back-projected twice (its box-downscale made
--     to equal the source) and clamped to the local source colours +- 0.04;
--  6. BLEND: per output pixel network <-> edge scaler,
--     w = prior * (0.6 + 0.4 * max(hard, flat)) + (1 - prior) * hard * 0.5 (MECH_BASE 0.6);
--  7. SAFETY CHECK: the result, the network (raw), the edge scaler and plain
--     Catmull-Rom (the neutral reference) are each box-downscaled back to the
--     original size and compared with the pre-processed source per texel (3x3
--     SSIM of the luminance, colour MSE, edge displacement: a source edge found
--     at the texel 0, one texel away 1, missing 2; an edge the source does not
--     have 2) plus INVENTED STRUCTURE (the luminance variance inside each
--     source texel's block over 3 x that of Catmull-Rom / the edge scaler +
--     0.003). Where the result is worse than the reference by a margin or
--     invents structure (3x3 dilated), the edge scaler's pixels replace it (per
--     region). If the whole texture still falls short of the reference (PSNR
--     -2.5 dB, SSIM -0.04 or edge displacement +0.25), the edge scaler is used
--     for the whole texture.
--
-- The edge scaler only ever outputs mixes of colours present in each 4x4
-- window, so the safe path invents nothing. Written here from first
-- principles (no xBRZ / ScaleFX / MMPX code or rule tables). APPROXIMATE: the
-- region and prior rules are heuristics; the SSIM is a 3x3 luminance SSIM at
-- the source size, not a perceptual model; the invented-structure test only
-- sees structure finer than one source texel.

local E = {}

E.VERSION = 4
E.SHARP = 1.0        -- the two-colour model's weight in EDGE_UP
E.SMOOTH_SIGMA = 0.9 -- the Gaussian half of the membership (texels)
E.SMOOTH_MIX = 0.7   -- Catmull-Rom / Gaussian share of the membership
E.FLAT = { 0.04, 0.16 } -- a 4x4 window whose range is under these is smoothed (flat panels stay flat)
E.FLAT_SIG = 0.06    -- the bilateral range sigma of that smoothing (steps above it keep their edge)
E.MECH_BASE = 0.6    -- mechanical texels: the edge scaler's share where the region is neither hard nor flat
E.LOCAL_K = 0.5      -- organic texels: how much a hard two-colour spot still takes the edge scaler
E.BP_ITERS = 2       -- back-projection steps on the network output
E.BP_MARGIN = 0.04   -- how far past the inner 2x2 source range the network may go
E.EDGE_T = 0.06      -- Sobel (normalised: a full step = 0.5) above which a texel is an edge
-- per-region fallback margins (candidate worse than the edge scaler)
-- (candidate worse than the Catmull-Rom reference; or invented structure inside a texel:
-- in-block luminance variance > kVar x max(reference's, edge scaler's) + aVar)
E.MASK = { dSsim = 0.10, kMse = 2.0, aMse = 0.0025, dDisp = 0.9, kVar = 3.0, aVar = 0.003 }
-- whole-texture fallback (final against the Catmull-Rom reference)
E.GLOBAL = { dPsnr = 2.5, dSsim = 0.04, dDisp = 0.25 }

-- ---- the priors (pure) ---------------------------------------------------------------------------
-- the ids (TexMatId.IDS): 0 none, 1 brick, 2 mortar, 3 sand, 4 stone, 5 metal, 6 paint, 7 wood,
-- 8 fabric, 9 skin, 10 water, 11 glass
E.ID_PRIOR = { [0] = nil, 0.25, 0.35, 0.0, 0.2, 1.0, 1.0, 0.2, 0.3, 0.25, 0.4, 0.5 }
E.CLASS_PRIOR = { panel = 0.9, metal = 0.9, paint = 0.9, matte = 0.6, none = 0.5, cutout = 0.4,
  stone = 0.2, wood = 0.2, fabric = 0.3, skin = 0.25, water = 0.4 }
E.PALETTE = { C4 = true, C8 = true, CI4 = true, CI8 = true, I4 = true, IA4 = true }
E.MECH = { panel = true, metal = true, paint = true, matte = true }

function E.classPrior(cls) return E.CLASS_PRIOR[cls or "none"] or 0.5 end
-- the prior of the unclassified id (0) inside a texture of this class
function E.nonePrior(cls) return E.MECH[cls or ""] and 0.8 or math.min(0.5, E.classPrior(cls)) end
function E.floorPrior(fmt) return E.PALETTE[fmt or ""] and 0.9 or 0 end
function E.idPrior(id, cls)
  if id == 0 or id == nil then return E.nonePrior(cls) end
  return E.ID_PRIOR[id] or 0.5
end

-- the blend weight (pure; the BLEND shader's rule)
function E.weight(prior, hard, flat, localK)
  localK = localK or E.LOCAL_K
  local w = prior * (E.MECH_BASE + (1 - E.MECH_BASE) * math.max(hard, flat)) + (1 - prior) * hard * localK
  return math.max(0, math.min(1, w))
end

-- ---- the two-colour fit (pure Lua mirror of the GLSL, for the tests) ------------------------------
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function len(a) return math.sqrt(dot(a, a)) end
local function smooth(e0, e1, x) local t = math.max(0, math.min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) end
E.smoothstep = smooth

-- c: 16 colours {r, g, b} (row-major 4x4); returns { c0, c1, range, bimodal, resid, u = {...} }
-- (the inner 2x2's farthest pair, darker first; see TexEdgeShaders.FIT)
local INNER = { 6, 7, 10, 11 }
local function lum(c) return 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3] end
function E.fit16(c)
  local ia, ib, best = 6, 7, -1
  for a = 1, 4 do for b = a + 1, 4 do
    local d = sub(c[INNER[a]], c[INNER[b]])
    local dd = dot(d, d)
    if dd > best then best, ia, ib = dd, INNER[a], INNER[b] end
  end end
  local ca, cb = c[ia], c[ib]
  if lum(ca) > lum(cb) then ca, cb = cb, ca end
  local ax = sub(cb, ca)
  local L = len(ax)
  local n = L > 1e-5 and { ax[1] / L, ax[2] / L, ax[3] / L } or { 0.57735, 0.57735, 0.57735 }
  local F = { range = L, u = {} }
  local s0, s1, n0, n1 = { 0, 0, 0 }, { 0, 0, 0 }, 0, 0
  local bm, bw, res = 0, 0, 0
  for k = 1, 16 do
    local d = sub(c[k], ca)
    local tp = dot(d, n)
    local u = math.max(0, math.min(1, tp / math.max(L, 1e-5)))
    F.u[k] = u
    local tc = math.max(0, math.min(L, tp))
    local off = len({ d[1] - tc * n[1], d[2] - tc * n[2], d[3] - tc * n[3] })
    local isIn = k == 6 or k == 7 or k == 10 or k == 11
    if isIn then res = math.max(res, off) end
    if off < 0.06 + 0.25 * L then
      local om = isIn and 2 or 1
      bm = bm + om * 4 * u * (1 - u); bw = bw + om
      if u < 0.5 then for i = 1, 3 do s0[i] = s0[i] + c[k][i] end; n0 = n0 + 1
      else for i = 1, 3 do s1[i] = s1[i] + c[k][i] end; n1 = n1 + 1 end
    end
  end
  F.nmin = math.min(n0, n1)
  F.c0 = n0 > 0 and { s0[1] / n0, s0[2] / n0, s0[3] / n0 } or ca
  F.c1 = n1 > 0 and { s1[1] / n1, s1[2] / n1, s1[3] / n1 } or cb
  F.bimodal = bw > 0 and 1 - bm / bw or 0
  F.resid = res
  return F
end

function E.hardOf(F)
  return smooth(0.5, 0.8, F.bimodal) * smooth(0.05, 0.12, F.range) * (1 - smooth(0.05, 0.14, F.resid))
end

local function crW(t)
  local t2, t3 = t * t, t * t * t
  return { -0.5 * t3 + t2 - 0.5 * t, 1.5 * t3 - 2.5 * t2 + 1, -1.5 * t3 + 2 * t2 + 0.5 * t, 0.5 * t3 - 0.5 * t2 },
    { -1.5 * t2 + 2 * t - 0.5, 4.5 * t2 - 5 * t, -4.5 * t2 + 4 * t + 0.5, 1.5 * t2 - t }
end

-- the edge scaler on the CPU (tests; small images only; mirrors EDGE_UP). img = { w, h, px = { [y*w+x+1] = {r,g,b} } },
-- wrap "clamp" | "repeat"; returns the same shape at w*scale x h*scale
function E.edgeUpCpu(img, scale, wrap, sharpK, flatOn)
  sharpK = sharpK or E.SHARP
  flatOn = flatOn == nil and 1 or flatOn
  local w, h = img.w, img.h
  local function at(x, y)
    if wrap == "repeat" then x, y = x % w, y % h
    else x, y = math.max(0, math.min(w - 1, x)), math.max(0, math.min(h - 1, y)) end
    return img.px[y * w + x + 1]
  end
  local is2 = 1 / (E.SMOOTH_SIGMA * E.SMOOTH_SIGMA)
  local out = { w = w * scale, h = h * scale, px = {} }
  for oy = 0, h * scale - 1 do
    for ox = 0, w * scale - 1 do
      local bx, by = (ox + 0.5) / scale - 0.5, (oy + 0.5) / scale - 0.5
      local fx, fy = math.floor(bx), math.floor(by)
      local tx, ty = bx - fx, by - fy
      local c = {}
      for j = 0, 3 do for i = 0, 3 do c[j * 4 + i + 1] = at(fx + i - 1, fy + j - 1) end end
      local wx, dx = crW(tx)
      local wy, dy = crW(ty)
      local sm = { 0, 0, 0 }
      for j = 0, 3 do for i = 0, 3 do local q = c[j * 4 + i + 1]; for k = 1, 3 do sm[k] = sm[k] + q[k] * wx[i + 1] * wy[j + 1] end end end
      for k = 1, 3 do
        local mn = math.min(c[6][k], c[7][k], c[10][k], c[11][k])
        local mx = math.max(c[6][k], c[7][k], c[10][k], c[11][k])
        sm[k] = math.max(mn, math.min(mx, sm[k]))
      end
      -- flat windows: Gaussian (sigma 1)
      local lo, hi, gs, gw = { 9, 9, 9 }, { -9, -9, -9 }, { 0, 0, 0 }, 0
      for j = 0, 3 do for i = 0, 3 do
        local q = c[j * 4 + i + 1]
        local ddx, ddy = i - 1 - tx, j - 1 - ty
        local d1, d2, d3 = q[1] - sm[1], q[2] - sm[2], q[3] - sm[3]
        local g = math.exp(-0.5 * (ddx * ddx + ddy * ddy)) * math.exp(-0.5 * (d1 * d1 + d2 * d2 + d3 * d3) / (E.FLAT_SIG * E.FLAT_SIG))
        for k = 1, 3 do lo[k] = math.min(lo[k], q[k]); hi[k] = math.max(hi[k], q[k]); gs[k] = gs[k] + q[k] * g end
        gw = gw + g
      end end
      local rg = math.max(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
      local flatK = (1 - smooth(E.FLAT[1], E.FLAT[2], rg)) * flatOn
      for k = 1, 3 do sm[k] = sm[k] + (gs[k] / gw - sm[k]) * flatK end
      local F = E.fit16(c)
      local hard = E.hardOf(F) * sharpK
      local o = sm
      if hard > 0 then
        local m, gx, gy = 0, 0, 0
        local gm, ggx, ggy, gsum, sgx, sgy = 0, 0, 0, 0, 0, 0
        for j = 0, 3 do for i = 0, 3 do
          local u = F.u[j * 4 + i + 1]
          m = m + u * wx[i + 1] * wy[j + 1]
          gx = gx + u * dx[i + 1] * wy[j + 1]
          gy = gy + u * wx[i + 1] * dy[j + 1]
          local ddx, ddy = i - 1 - tx, j - 1 - ty
          local g = math.exp(-0.5 * (ddx * ddx + ddy * ddy) * is2)
          gm = gm + u * g; gsum = gsum + g
          ggx = ggx + u * g * ddx * is2; ggy = ggy + u * g * ddy * is2
          sgx = sgx + g * ddx * is2; sgy = sgy + g * ddy * is2
        end end
        local gmean = gm / gsum
        local ngx, ngy = (ggx - gmean * sgx) / gsum, (ggy - gmean * sgy) / gsum
        local k2 = E.SMOOTH_MIX * smooth(1.5, 5.5, F.nmin)
        m = m + (gmean - m) * k2; gx = gx + (ngx - gx) * k2; gy = gy + (ngy - gy) * k2
        local g = math.sqrt(gx * gx + gy * gy) / scale
        local cov = math.max(0, math.min(1, 0.5 + (m - 0.5) / math.max(g, 1e-4)))
        o = {}
        for k = 1, 3 do
          local hc = F.c0[k] + (F.c1[k] - F.c0[k]) * cov
          o[k] = sm[k] + (hc - sm[k]) * hard
        end
      end
      out.px[oy * out.w + ox + 1] = o
    end
  end
  return out
end

-- box downscale (CPU, tests)
function E.downCpu(img, scale)
  local w, h = math.floor(img.w / scale), math.floor(img.h / scale)
  local out = { w = w, h = h, px = {} }
  for y = 0, h - 1 do for x = 0, w - 1 do
    local s = { 0, 0, 0 }
    for j = 0, scale - 1 do for i = 0, scale - 1 do
      local q = img.px[(y * scale + j) * img.w + x * scale + i + 1]
      for k = 1, 3 do s[k] = s[k] + q[k] end
    end end
    out.px[y * w + x + 1] = { s[1] / scale ^ 2, s[2] / scale ^ 2, s[3] / scale ^ 2 }
  end end
  return out
end

-- PSNR of two images of the same shape (CPU, tests; 0..1 colours)
function E.psnrCpu(a, b)
  local se, n = 0, 0
  for i = 1, #a.px do for k = 1, 3 do local d = a.px[i][k] - b.px[i][k]; se = se + d * d; n = n + 1 end end
  local mse = se / math.max(n, 1)
  return E.psnr(mse)
end
function E.psnr(mse) if mse <= 1e-10 then return 99 end return 10 * math.log10(1 / mse) end

-- ---- the decision (pure) --------------------------------------------------------------------------
-- m: { psnr, ssim, disp } of the final and of the edge scaler; returns "keep" | "edge"
function E.decide(final, edge, G)
  G = G or E.GLOBAL
  if not final or not edge then return "keep" end
  if final.psnr < edge.psnr - G.dPsnr then return "edge", "psnr" end
  if final.ssim < edge.ssim - G.dSsim then return "edge", "ssim" end
  if final.disp > edge.disp + G.dDisp then return "edge", "edges" end
  return "keep"
end

-- ---- GPU ------------------------------------------------------------------------------------------
local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local src = require("src.colosseum.tex.TexEdgeShaders")[name]
    if not src:find("#pragma language", 1, true) then src = "#pragma language glsl3\n" .. src end
    local ok, made = pcall(love.graphics.newShader, src)
    if not ok then E.lastError = name .. ": " .. tostring(made); print("TexEdge shader " .. E.lastError) end
    s = ok and made or false
    shaders[name] = s
  end
  return s or nil
end
E.shader = shader
E.SHADERS = { "EDGE_UP", "REGION", "PRIOR", "BLEND", "DOWN", "CMP", "MASK", "SAFEMIX", "RESID", "BACKPROJ" }

local function canvas(w, h, p, mips)
  local c = love.graphics.newCanvas(w, h, { format = "rgba16f", mipmaps = mips and "manual" or "none", dpiscale = 1 })
  c:setFilter("nearest", "nearest")
  c:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
  return c
end

local function run(dst, name, src, sends)
  local g = love.graphics
  local sh = shader(name)
  if not sh then error("TexEdge shader " .. name .. " failed: " .. tostring(E.lastError)) end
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

local function mean(c)
  c:setFilter("linear", "linear")
  c:generateMipmaps()
  local n = c:getMipmapCount()
  local id = c:newImageData(1, n, 0, 0, 1, 1)
  local r, g, b, a = id:getPixel(0, 0)
  id:release()
  c:setFilter("nearest", "nearest")
  return r, g, b, a
end

-- the share of the source's texels that are flat / mottled or two-colour hard (REGION, mip mean)
E.MECH_SHARE = 0.6 -- a room / prop texture with more than this is treated as mechanical (panels the
                   -- bake's statistics call stone: the lab's vent panel 91ce708b)
-- (flat here = STRICTLY flat, a 4x4 range under 0.02 - 0.05: sand / stone mottle is not)
E.STRICT_FLAT = { 0.02, 0.05 }
function E.regionShares(pre, p)
  local w, h = pre:getDimensions()
  local c = canvas(w, h, p, true)
  pre:setFilter("nearest", "nearest")
  run(c, "REGION", pre, { srcSize = { w, h }, flatLo = E.STRICT_FLAT[1], flatHi = E.STRICT_FLAT[2] })
  local hard, flat = mean(c)
  c:release()
  return hard, flat
end
function E.mechanicalByShares(p, hard, flat)
  return (p.use == "room" or p.use == "prop") and (hard or 0) + (flat or 0) > E.MECH_SHARE
end

-- the ids at the original size (nil when the texture has no family), and the class
function E.ids(pre, p)
  local Bake = require("src.colosseum.tex.TexEnhanceBake")
  local q = {}
  for k, v in pairs(p) do q[k] = v end
  q.mapScale, q.idsOnly, q.statsOnly, q.onPass = 1, true, nil, nil
  q._pre = nil
  local ok, r = pcall(Bake.maps, pre, q)
  if not ok or type(r) ~= "table" then return nil, nil, tostring(r) end
  return r.matid, r.info and r.info.class
end

-- the metrics of `big` (W x H) against the source `ref` (w x h): { psnr, ssim, disp, cmp = canvas }
local function metrics(big, ref, p, keep)
  local w, h = ref:getDimensions()
  local W = big:getWidth()
  local down = canvas(w, h, p)
  run(down, "DOWN", big, { bigSize = { big:getDimensions() }, scale = W / w })
  local cmp = canvas(w, h, p, true)
  run(cmp, "CMP", down, { refTex = ref, srcSize = { w, h }, edgeT = E.EDGE_T })
  local r, g, b, a = mean(cmp)
  local m = { ssim = 1 - r, mse = g, psnr = E.psnr(g), disp = a > 1e-6 and b / a or 0, edges = a }
  if keep then m.cmp, m.down = cmp, down else cmp:release(); down:release() end
  return m
end
local function drop(m) if m.cmp then m.cmp:release(); m.cmp = nil end; if m.down then m.down:release(); m.down = nil end end
E.metrics = metrics

-- up: the upscaled RGB (rgba16f, W x H = p.w * p.scale); pre: the pre-processed source (rgba16f, p.w x p.h)
-- returns the refined canvas (a new one; `up` is left to the caller) and a report
function E.refine(up, pre, p)
  -- texture round 5: crisp edges + sharpen + organic grain + one readback (TexEdge5)
  if p.crisp then return require("src.colosseum.tex.TexEdge5").refine(up, pre, p) end
  local t0 = love.timer.getTime()
  local W, H = up:getDimensions()
  local w, h = pre:getDimensions()
  local scale = W / w
  local rep = { scale = scale }
  local made = {}
  local function C(cw, ch, mips) local c = canvas(cw, ch, p, mips); made[#made + 1] = c; return c end
  local Y = p.onPass or function() end
  local ok, res = pcall(function()
    pre:setFilter("nearest", "nearest")
    pre:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
    -- 1. ids + class at the original size
    local matid, cls, why = E.ids(pre, p)
    rep.class, rep.ids = cls, matid ~= nil
    if why then rep.idError = why end
    local idImg
    if matid then
      idImg = love.graphics.newImage(matid)
      idImg:setFilter("nearest", "nearest")
      idImg:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
      matid:release()
    end
    -- 2. region, 3. prior (original size; read linear at the output size)
    local region = C(w, h)
    run(region, "REGION", pre, { srcSize = { w, h }, flatLo = E.FLAT[1], flatHi = E.FLAT[2] })
    -- how much of it is flat / two-colour (a panel the bake calls stone is still mechanical)
    local prior = C(w, h, true)
    local hs, fs = E.regionShares(pre, p)
    rep.hardShare, rep.flatShare = hs, fs
    local floorP = E.floorPrior(p.fmt)
    if E.mechanicalByShares(p, hs, fs) then floorP = math.max(floorP, 0.8); rep.mech = true end
    run(prior, "PRIOR", region, { idTex = idImg or region, hasIds = idImg and 1 or 0, classPrior = E.classPrior(cls),
      nonePrior = E.nonePrior(cls), floorPrior = floorP })
    if idImg then idImg:release() end
    rep.prior = (mean(prior))
    region:setFilter("linear", "linear"); prior:setFilter("linear", "linear")
    Y()
    -- 4. the edge scaler
    local edge = C(W, H)
    run(edge, "EDGE_UP", pre, { srcSize = { w, h }, scale = scale, sharpK = E.SHARP, smoothSigma = E.SMOOTH_SIGMA, smoothMix = E.SMOOTH_MIX,
      flatOn = 1, flatLo = E.FLAT[1], flatHi = E.FLAT[2], flatSig = E.FLAT_SIG })
    Y()
    -- 4b. the network, back-projected: its box-downscale made to agree with the source, and
    -- kept inside the local source colours (no colour shifts, no overshoot)
    up:setFilter("nearest", "nearest")
    local netBp = up
    if E.BP_ITERS > 0 then
      local a, b = C(W, H), C(W, H)
      local dn, rs = C(w, h), C(w, h)
      local cur = up
      for it = 1, E.BP_ITERS do
        run(dn, "DOWN", cur, { bigSize = { W, H }, scale = scale })
        run(rs, "RESID", dn, { refTex = pre })
        local dst = (it % 2 == 1) and a or b
        run(dst, "BACKPROJ", cur, { residTex = rs, srcTex = pre, srcSize = { w, h }, scale = scale, margin = E.BP_MARGIN })
        cur = dst
      end
      netBp = cur
    end
    Y()
    -- 5. the blend
    local cand = C(W, H, true)
    run(cand, "BLEND", netBp, { edgeTex = edge, regionTex = region, priorTex = prior, localK = E.LOCAL_K, mechBase = E.MECH_BASE })
    local _, _, _, wMean = mean(cand)
    rep.edgeShare = wMean
    Y()
    -- 6. the safety check: against the source, with Catmull-Rom (the edge scaler with
    -- its two-colour model off) as the neutral reference
    local bic = C(W, H)
    run(bic, "EDGE_UP", pre, { srcSize = { w, h }, scale = scale, sharpK = 0 })
    local mB = metrics(bic, pre, p, true)
    bic:release()
    local mN = metrics(up, pre, p, true)
    rep.netbp = metrics(netBp, pre, p)
    local mE = metrics(edge, pre, p, true)
    local mC = metrics(cand, pre, p, true)
    rep.net, rep.edge, rep.blend, rep.bicubic = mN, mE, mC, mB
    local mask = C(w, h, true)
    local ms = { refCmp = mB.cmp, refDown = mB.down, edgeDown = mE.down, srcSize = { w, h }, dSsim = E.MASK.dSsim,
      kMse = E.MASK.kMse, aMse = E.MASK.aMse, dDisp = E.MASK.dDisp, kVar = E.MASK.kVar, aVar = E.MASK.aVar }
    -- the network alone through the same rule (the report: how much of it the check would refuse)
    ms.candDown = mN.down
    run(mask, "MASK", mN.cmp, ms)
    local nm, ni = mean(mask)
    rep.netMasked, rep.netInvented = nm, ni
    ms.candDown = mC.down
    run(mask, "MASK", mC.cmp, ms)
    local mm, mi, mw = mean(mask)
    rep.masked, rep.invented, rep.worse = mm, mi, mw
    drop(mN); drop(mE); drop(mC); drop(mB)
    mask:setFilter("linear", "linear")
    Y()
    local final = canvas(W, H, p)
    run(final, "SAFEMIX", cand, { safeTex = edge, maskTex = mask })
    if E.debugDir and p.hash then -- harness only: every intermediate as PNG (never set by the game)
      local Net = require("src.colosseum.tex.TexEnhanceNet")
      for nm, cv in pairs({ edge = edge, nbp = netBp, net = up, blend = cand, final = final }) do
        local okD, d = pcall(Net.toImageData8, cv)
        if okD then
          local f = io.open(E.debugDir .. "/" .. p.hash .. "." .. nm .. ".png", "wb")
          if f then f:write(d:encode("png"):getString()); f:close() end
          d:release()
        end
      end
    end
    local mF = metrics(final, pre, p)
    rep.final = mF
    local d, reason = E.decide(mF, mB)
    rep.fallback = (d == "edge") and ("edge:" .. reason) or (rep.masked > 0.0005 and "region" or "none")
    if d == "edge" then
      run(final, "SAFEMIX", edge, { safeTex = edge, maskTex = mask })
      rep.final = mE
    end
    return final
  end)
  for _, c in ipairs(made) do pcall(c.release, c) end
  rep.ms = (love.timer.getTime() - t0) * 1000
  if not ok then E.lastError = tostring(res); return nil, { error = tostring(res) } end
  return res, rep
end

-- a short line for logs
function E.describe(rep)
  if not rep then return "-" end
  if rep.error then return "error " .. rep.error end
  local function m(x) return x and ("%.1fdB/%.3f/%.2f"):format(x.psnr, x.ssim, x.disp) or "-" end
  return ("class %s prior %.2f edge %.2f | bic %s net %s edge %s blend %s final %s | masked %.3f inv %.3f (net %.3f/%.3f) fb %s | %.0f ms"):format(
    tostring(rep.class), rep.prior or 0, rep.edgeShare or 0, m(rep.bicubic), m(rep.net), m(rep.edge), m(rep.blend), m(rep.final),
    rep.masked or 0, rep.invented or 0, rep.netMasked or 0, rep.netInvented or 0, tostring(rep.fallback), rep.ms or 0)
end

return E
