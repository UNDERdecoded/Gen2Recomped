-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TEXTURE ROUND 5: CRISP MECHANICAL EDGES, ORGANIC GRAIN, ONE READBACK.
--
-- Round 4 (TexEdge) was faithful but SOFT on panels, keys, screen text and
-- signs, drew the network's worms into noisy textures (damped, not removed),
-- and took ~12 GPU readbacks per texture. Round 5 keeps round 4's structure
-- and its safety check and changes, per texture (E5.refine, called from
-- TexEdge.refine when the plan has `crisp`):
--
--  A. ANALYSE (E5.analyze, before the network, at the original size): the ids
--     and class (reused from TexEnhance.prepAware: one bake run instead of
--     two), REGION5 (hard with the cleanliness-relative contrast gate, flat),
--     PRIOR (round 4's shader). Kept on the plan for the steps below.
--  B. DENOISE (organic, `grain`): where the source is noisy (the 3x3 residual
--     RMS over 0.035 - 0.09), not a clean edge and not mechanical, the network
--     sees an edge-preserving 5x5 bilateral (range sigma 0.2) instead of the
--     noise: it has nothing to turn into worms. (TexEnhance.enhanceOne.)
--  C. EDGE_UP5: round 4's two-colour edge scaler with the AXIS TEST (right
--     angles, straight runs, 1-texel lines and dots keep the Catmull-Rom
--     membership: crisp and in place; only staircases get the Gaussian) and the
--     lower contrast gate on very clean two-colour windows; 0.75-pixel AA.
--  D. BACKPROJ (round 4) toward the real source: the network's box-down is made
--     to agree with the source (the noise it did not see comes back as a smooth
--     Catmull-Rom residual, not as worms).
--  E. BLEND5 (round 4's rule, mechanical base 0.75) and SHARPEN: an unsharp
--     mask CLAMPED to the per-channel range of the 2x2 source texels around each
--     pixel - it can only push a soft step toward the source's own colours.
--  F. SAFETY CHECK (round 4's: DOWN / CMP / MASK / SAFEMIX against plain
--     Catmull-Rom, the whole-texture decision) with every mean written into one
--     statistics canvas and read back ONCE.
--  G. GRAIN (organic): the residual the denoise removed is put back at the output
--     resolution - cells copying the residual of source texels picked by a hash
--     within 6 texels (the source's own grain values and colours), minus the
--     mean of the cells of the same source texel (the box-downscale is unchanged:
--     the safety check's numbers stay valid), x the grain weight, clamped to the
--     3x3 source range +- 0.03. After the check (it adds no structure at the
--     source's resolution).
--
-- APPROXIMATE: all thresholds are heuristics tuned on the round-4 real set
-- (23 textures) plus organic samples; the axis test sees a 4x4 window only; the
-- grain is a statistical copy (value distribution and colour of nearby source
-- grain), not a reconstruction of detail the disc does not have.

local E5 = {}

E5.VERSION = 5
E5.CLEAN = { 0.03, 0.06 }  -- contrast gate on very clean two-colour windows (round 4: 0.05 - 0.12)
-- characters keep round 4's gate (0.05 - 0.12): the lower one moved faces' soft skin shading toward
-- the two-colour model (shrunk-back PSNR 42.3 -> 40.6 dB on the real set's faces)
function E5.cleanOf(p) return (p and p.kind == "char") and { 0.05, 0.12 } or E5.CLEAN end
E5.AA = 0.75               -- anti-aliasing ramp width in output pixels (characters keep round 4's 1.0)
E5.MECH_BASE = 0.75        -- BLEND: the edge scaler's share on mechanical texels that are neither hard nor flat
E5.SHARPEN = 1.4           -- SHARPEN amount on mechanical texels
E5.SHARPEN_ORGANIC = 0     -- ... on organic texels (and every texel of a character), times their region hardness
                           -- (0: clamped to the 2x2 source texels, sharpening a drawn curve re-draws the texel staircase)
E5.DENOISE = { sigR = 0.2, lo = 0.02, hi = 0.05, k = 0.9 }
E5.GRAIN = { reach = 6, gain = 0.85, margin = 0.03, crShare = 0.75 }

local function E4() return require("src.colosseum.tex.TexEdge") end

-- ---- pure mirrors (tests) --------------------------------------------------------------------------
-- u: 16 memberships (row-major 4x4); 1 when every row's / column's transitions sit at the same place
function E5.axisAligned(u)
  local function rowsOk(get)
    local ref
    for a = 0, 3 do
      local m = 0
      for b = 1, 3 do if (get(a, b) > 0.5) ~= (get(a, b - 1) > 0.5) then m = m + 2 ^ (b - 1) end end
      if m > 0 then
        if not ref then ref = m elseif m ~= ref then return false end
      end
    end
    return true
  end
  local okR = rowsOk(function(j, i) return u[j * 4 + i + 1] end)
  local okC = rowsOk(function(i, j) return u[j * 4 + i + 1] end)
  return (okR and okC) and 1 or 0
end

local function smooth(e0, e1, x) local t = math.max(0, math.min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) end
function E5.hard5(F, clean)
  clean = clean or E5.CLEAN
  local c = smooth(0.85, 0.97, F.bimodal)
  local lo, hi = 0.05 + (clean[1] - 0.05) * c, 0.12 + (clean[2] - 0.12) * c
  return smooth(0.5, 0.8, F.bimodal) * smooth(lo, hi, F.range) * (1 - smooth(0.05, 0.14, F.resid))
end

local function crW(t)
  local t2, t3 = t * t, t * t * t
  return { -0.5 * t3 + t2 - 0.5 * t, 1.5 * t3 - 2.5 * t2 + 1, -1.5 * t3 + 2 * t2 + 0.5 * t, 0.5 * t3 - 0.5 * t2 },
    { -1.5 * t2 + 2 * t - 0.5, 4.5 * t2 - 5 * t, -4.5 * t2 + 4 * t + 0.5, 1.5 * t2 - t }
end

-- the round-5 edge scaler on the CPU (tests, small images; mirrors EDGE_UP5)
function E5.edgeUpCpu(img, scale, wrap, opts)
  opts = opts or {}
  local E = E4()
  local axisOn = opts.axis == false and 0 or 1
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
      local F = E.fit16(c)
      local hard = E5.hard5(F)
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
      local flatK = (1 - smooth(E.FLAT[1], E.FLAT[2], rg)) * (1 - hard)
      for k = 1, 3 do sm[k] = sm[k] + (gs[k] / gw - sm[k]) * flatK end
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
        local axis = E5.axisAligned(F.u) * axisOn * smooth(0.5, 0.8, opts.prior or 1)
        local k2 = E.SMOOTH_MIX * smooth(1.5, 5.5, F.nmin) * (1 - axis)
        m = m + (gmean - m) * k2; gx = gx + (ngx - gx) * k2; gy = gy + (ngy - gy) * k2
        local g = math.sqrt(gx * gx + gy * gy) / scale
        local cov = math.max(0, math.min(1, 0.5 + (m - 0.5) / math.max(g * E5.AA, 1e-4)))
        local un = F.u[(1 + (ty >= 0.5 and 1 or 0)) * 4 + 1 + (tx >= 0.5 and 1 or 0) + 1]
        cov = cov + (un - cov) * axis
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

-- the sharpen's clamp (pure): value v after the unsharp step, the 2x2 source colours a (list of 4 numbers), the unsharpened o
function E5.sharpClamp(v, a, o)
  local mn, mx = math.min(a[1], a[2], a[3], a[4], o), math.max(a[1], a[2], a[3], a[4], o)
  return math.max(mn, math.min(mx, v))
end

-- the grain's zero-mean rule (pure): cell values of one source texel's block -> the values added
function E5.zeroMean(cells, gain)
  local s = 0
  for _, v in ipairs(cells) do s = s + v end
  local m = s / math.max(#cells, 1)
  local out = {}
  for i, v in ipairs(cells) do out[i] = (v - m) * (gain or 1) end
  return out
end

-- the whole-texture fallback (pure): metrics of the result, the edge scaler and the Catmull-Rom reference
-- -> "edge" | "bic" | "keep", the chosen metrics. The better (PSNR) of edge / reference, if it beats the result.
function E5.fallbackPick(final, edge, bic)
  local best, bm = "edge", edge
  if bic and (not edge or bic.psnr > edge.psnr) then best, bm = "bic", bic end
  if not bm or (final and final.psnr >= bm.psnr) then return "keep", final end
  return best, bm
end

-- the grain cell size in output pixels: 1 at 2x, 2 at 4x (cells of one output pixel at 4x read as fizz)
function E5.cellOf(scale) return scale >= 4 and 2 or 1 end

-- the statistics canvas's columns (one readback): name -> column
E5.STATS = { bic = 0, edge = 1, cand = 2, final = 3, mask = 4, share = 5, prior = 6, grain = 7, grainW = 8 }

-- ---- GPU ------------------------------------------------------------------------------------------
local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local src = require("src.colosseum.tex.TexEdge5Shaders")[name]
    src = require("src.colosseum.tex.TexCaps").glsl3(src) -- texture round 6: GLES = highp
    local ok, made = pcall(love.graphics.newShader, src)
    if not ok then E5.lastError = name .. ": " .. tostring(made); print("TexEdge5 shader " .. E5.lastError) end
    s = ok and made or false
    shaders[name] = s
  end
  return s or nil
end
E5.shader = shader
E5.SHADERS = { "EDGE_UP5", "REGION5", "BLEND5", "SHARPEN", "DENOISE", "GRAIN", "RESID5", "STAT", "UI_UP", "UNPREMUL" }

local function canvas(w, h, p, mips, fmt)
  local c = love.graphics.newCanvas(w, h, { format = fmt or "rgba16f", mipmaps = mips and "manual" or "none", dpiscale = 1 })
  c:setFilter("nearest", "nearest")
  c:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
  return c
end
E5.canvas = canvas

local function run(dst, sh, src, sends)
  local g = love.graphics
  if not sh then error("TexEdge5 shader failed: " .. tostring(E5.lastError or E4().lastError)) end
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
local function run5(dst, name, src, sends) return run(dst, shader(name), src, sends) end
local function run4(dst, name, src, sends) return run(dst, E4().shader(name), src, sends) end
E5.run5, E5.run4 = run5, run4

-- write the mean of `c` (mipmaps generated here) into column `col` of the statistics canvas
local function stat(stats, col, c)
  c:setFilter("linear", "linear")
  c:setMipmapFilter("nearest")
  c:generateMipmaps()
  local sh = shader("STAT")
  if not sh then error("TexEdge5 STAT shader: " .. tostring(E5.lastError)) end
  local g = love.graphics
  g.push("all")
  g.reset()
  g.setCanvas(stats)
  g.setBlendMode("replace", "premultiplied")
  sh:send("lod", c:getMipmapCount() - 1)
  g.setShader(sh)
  local w, h = c:getDimensions()
  g.draw(c, col, 0, 0, 1 / w, 1 / h)
  g.pop()
  c:setFilter("nearest", "nearest")
end
E5.stat = stat

-- A. the analysis at the original size (kept on the plan as p._e5; E5.release frees it)
function E5.analyze(pre, p)
  if p._e5 and p._e5.pre == pre then return p._e5 end
  E5.release(p)
  local E = E4()
  local w, h = pre:getDimensions()
  pre:setFilter("nearest", "nearest")
  pre:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
  local a = { pre = pre, made = {} }
  local function C(mips) local c = canvas(w, h, p, mips); a.made[#a.made + 1] = c; return c end
  -- ids + class: the ones TexEnhance.prepAware made for this very `pre` when it can
  local matid, cls
  if p._ids and p._ids.pre == pre then matid, cls = p._ids.matid, p._ids.class; p._ids.matid = nil
  else local why; matid, cls, why = E.ids(pre, p); if why then a.idError = why end end
  a.class = cls
  local idImg
  if matid then
    idImg = love.graphics.newImage(matid)
    idImg:setFilter("nearest", "nearest")
    idImg:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
    matid:release()
  end
  local region = C()
  run5(region, "REGION5", pre, { srcSize = { w, h }, flatLo = E.FLAT[1], flatHi = E.FLAT[2], cleanLo = E5.cleanOf(p)[1], cleanHi = E5.cleanOf(p)[2] })
  local hs, fs
  if p._shares and p._shares.pre == pre then hs, fs = p._shares.hard, p._shares.flat
  else hs, fs = E.regionShares(pre, p) end
  a.hardShare, a.flatShare = hs, fs
  local floorP = E.floorPrior(p.fmt)
  if E.mechanicalByShares(p, hs, fs) then floorP = math.max(floorP, 0.8); a.mech = true end
  local prior = C(true)
  run4(prior, "PRIOR", region, { idTex = idImg or region, hasIds = idImg and 1 or 0, classPrior = E.classPrior(cls),
    nonePrior = E.nonePrior(cls), floorPrior = floorP })
  if idImg then idImg:release() end
  a.region, a.prior = region, prior
  p._e5 = a
  return a
end

function E5.release(p)
  local a = p and p._e5
  if a then for _, c in ipairs(a.made) do pcall(c.release, c) end end
  if p then p._e5 = nil end
  if p and p._ids and p._ids.matid then pcall(p._ids.matid.release, p._ids.matid); p._ids.matid = nil end
end

-- B. the network's input on noisy organic texels (nil when there is nothing to denoise or the
-- grain path is off); the canvas is the caller's (TexEnhance.enhanceOne releases it)
function E5.denoise(pre, p)
  if not p.grain then return nil end
  local a = E5.analyze(pre, p)
  local w, h = pre:getDimensions()
  if w < 8 or h < 8 then return nil end
  local out = canvas(w, h, p)
  a.region:setFilter("nearest", "nearest"); a.prior:setFilter("nearest", "nearest")
  local D = E5.DENOISE
  run5(out, "DENOISE", pre, { srcSize = { w, h }, sigR = D.sigR, priorTex = a.prior,
    noiseLo = D.lo, noiseHi = D.hi, k = D.k })
  a.netIn = out
  a.made[#a.made + 1] = out -- freed with the analysis (E5.release, after TexEnhance.finish)
  return out
end

-- the metrics canvases of `big` against `ref` (DOWN + CMP, kept for MASK); no readback
local function cmpOf(big, ref, p, made)
  local E = E4()
  local w, h = ref:getDimensions()
  local down = canvas(w, h, p)
  made[#made + 1] = down
  run4(down, "DOWN", big, { bigSize = { big:getDimensions() }, scale = big:getWidth() / w })
  local cmp = canvas(w, h, p, true)
  made[#made + 1] = cmp
  run4(cmp, "CMP", down, { refTex = ref, srcSize = { w, h }, edgeT = E.EDGE_T })
  return { cmp = cmp, down = down }
end
local function metricsOf(r, g, b, a)
  local E = E4()
  return { ssim = 1 - r, mse = g, psnr = E.psnr(g), disp = a > 1e-6 and b / a or 0, edges = a }
end

-- the refine (round 5). up: the network output (W x H); pre: the pre-processed source. Returns final, report.
function E5.refine(up, pre, p)
  local E = E4()
  local t0 = love.timer.getTime()
  local W, H = up:getDimensions()
  local w, h = pre:getDimensions()
  local scale = W / w
  local rep = { scale = scale, v = 5 }
  local made = {}
  local function C(cw, ch, mips) local c = canvas(cw, ch, p, mips); made[#made + 1] = c; return c end
  local Y = p.onPass or function() end
  local ok, res = pcall(function()
    pre:setFilter("nearest", "nearest")
    pre:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
    local a = E5.analyze(pre, p)
    rep.class, rep.mech, rep.hardShare, rep.flatShare = a.class, a.mech, a.hardShare, a.flatShare
    if a.idError then rep.idError = a.idError end
    local region, prior = a.region, a.prior
    -- with the grain path the whole refine (edge scaler, back-projection, sharpen, safety check)
    -- works on the DENOISED source; step G puts the removed residual back exactly (per texel)
    local src = (p.grain and a.netIn) or pre
    src:setFilter("nearest", "nearest"); src:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
    -- texture round 6: GLES has no rgba32f render targets: rgba16f there (TexCaps.statsFormat)
    local stats = canvas(10, 1, p, false, require("src.colosseum.tex.TexCaps").statsFormat())
    made[#made + 1] = stats
    love.graphics.push("all"); love.graphics.setCanvas(stats); love.graphics.clear(0, 0, 0, 0); love.graphics.pop()
    stat(stats, E5.STATS.prior, prior)
    region:setFilter("linear", "linear"); prior:setFilter("linear", "linear")
    Y()
    -- C. the crisp edge scaler
    local edge = C(W, H)
    run5(edge, "EDGE_UP5", src, { srcSize = { w, h }, scale = scale, sharpK = 1, smoothSigma = E.SMOOTH_SIGMA, smoothMix = E.SMOOTH_MIX,
      flatLo = E.FLAT[1], flatHi = E.FLAT[2], flatSig = E.FLAT_SIG, cleanLo = E5.cleanOf(p)[1], cleanHi = E5.cleanOf(p)[2], aa = (p.kind == "char") and 1 or E5.AA, axisOn = (p.kind == "char") and 0 or 1, priorTex = prior })
    Y()
    -- D. the network back-projected toward the source (round 4)
    up:setFilter("nearest", "nearest")
    local netBp = up
    if E.BP_ITERS > 0 then
      local ca, cb = C(W, H), C(W, H)
      local dn, rs = C(w, h), C(w, h)
      local cur = up
      for it = 1, E.BP_ITERS do
        run4(dn, "DOWN", cur, { bigSize = { W, H }, scale = scale })
        run4(rs, "RESID", dn, { refTex = src })
        local dst = (it % 2 == 1) and ca or cb
        run4(dst, "BACKPROJ", cur, { residTex = rs, srcTex = src, srcSize = { w, h }, scale = scale, margin = E.BP_MARGIN })
        cur = dst
      end
      netBp = cur
    end
    Y()
    -- E. blend + the source-limited sharpen
    local blend = C(W, H, true)
    run5(blend, "BLEND5", netBp, { edgeTex = edge, regionTex = region, priorTex = prior, localK = E.LOCAL_K, mechBase = E5.MECH_BASE })
    stat(stats, E5.STATS.share, blend)
    blend:setFilter("nearest", "nearest")
    local cand = C(W, H)
    run5(cand, "SHARPEN", blend, { srcTex = src, priorTex = prior, regionTex = region, srcSize = { w, h }, outSize = { W, H },
      scale = scale, amount = E5.SHARPEN, organicK = E5.SHARPEN_ORGANIC, mechOn = (p.kind == "char") and 0 or 1 })
    Y()
    -- F. the safety check (Catmull-Rom = the neutral reference), every mean into `stats`
    local bic = C(W, H)
    -- (every uniform sent: a shader keeps the last values it was given - round 4's reference
    -- inherited the edge scaler's flat filter that way; this one is plain clamped Catmull-Rom)
    run4(bic, "EDGE_UP", src, { srcSize = { w, h }, scale = scale, sharpK = 0, smoothSigma = E.SMOOTH_SIGMA, smoothMix = 0,
      flatOn = 0, flatLo = E.FLAT[1], flatHi = E.FLAT[2], flatSig = E.FLAT_SIG })
    local mB = cmpOf(bic, src, p, made)
    local mE = cmpOf(edge, src, p, made)
    local mC = cmpOf(cand, src, p, made)
    local mask = C(w, h, true)
    run4(mask, "MASK", mC.cmp, { refCmp = mB.cmp, refDown = mB.down, edgeDown = mE.down, candDown = mC.down, srcSize = { w, h },
      dSsim = E.MASK.dSsim, kMse = E.MASK.kMse, aMse = E.MASK.aMse, dDisp = E.MASK.dDisp, kVar = E.MASK.kVar, aVar = E.MASK.aVar })
    mask:setFilter("linear", "linear")
    local final = canvas(W, H, p)
    run4(final, "SAFEMIX", cand, { safeTex = edge, maskTex = mask })
    local mF = cmpOf(final, src, p, made)
    stat(stats, E5.STATS.bic, mB.cmp); stat(stats, E5.STATS.edge, mE.cmp); stat(stats, E5.STATS.cand, mC.cmp)
    stat(stats, E5.STATS.final, mF.cmp); stat(stats, E5.STATS.mask, mask)
    -- G. the grain (organic; zero mean per source texel)
    local grained = false
    if p.grain and a.netIn then
      local resid = C(w, h, true)
      run5(resid, "RESID5", pre, { netInTex = a.netIn })
      stat(stats, E5.STATS.grainW, resid)
      resid:setFilter("nearest", "nearest"); resid:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
      local g2 = canvas(W, H, p)
      local G = E5.GRAIN
      run5(g2, "GRAIN", final, { resTex = resid, srcTex = pre, srcSize = { w, h }, scale = scale, cell = E5.cellOf(scale),
        reach = G.reach, gain = G.gain, margin = G.margin, crShare = G.crShare, seed = ((tonumber((p.hash or "0"):sub(1, 6), 16) or 0) % 997) / 997 })
      final:release()
      final = g2
      grained = true
      -- the grained result against the REAL source (the report's honest final number)
      stat(stats, E5.STATS.grain, cmpOf(final, pre, p, made).cmp)
    end
    -- the one readback
    local sd = stats:newImageData()
    local function px(col) return sd:getPixel(col, 0) end
    rep.bicubic = metricsOf(px(E5.STATS.bic))
    rep.edge = metricsOf(px(E5.STATS.edge))
    rep.blend = metricsOf(px(E5.STATS.cand))
    rep.final = metricsOf(px(E5.STATS.final))
    local mm, mi, mw = px(E5.STATS.mask)
    rep.masked, rep.invented, rep.worse = mm, mi, mw
    local _, _, _, share = px(E5.STATS.share)
    rep.edgeShare = share
    rep.prior = (px(E5.STATS.prior))
    local _, _, _, gw = px(E5.STATS.grainW)
    rep.grain = grained and gw or 0
    if grained then rep.denoised = rep.final; rep.final = metricsOf(px(E5.STATS.grain)) end
    sd:release()
    if E.debugDir and p.hash then -- harness only: every intermediate as PNG (never set by the game)
      local Net = require("src.colosseum.tex.TexEnhanceNet")
      for nm, cv in pairs({ edge = edge, nbp = netBp, net = up, blend = cand, final = final, netin = a.netIn }) do
        local okD, d = pcall(Net.toImageData8, cv)
        if okD then
          local f = io.open(E.debugDir .. "/" .. p.hash .. "." .. nm .. ".png", "wb")
          if f then f:write(d:encode("png"):getString()); f:close() end
          d:release()
        end
      end
    end
    if E5.fullReport then -- harness only: the raw network through the same check (extra passes + readbacks)
      local mN = E.metrics(up, pre, p, false)
      rep.net = mN
      rep.netbp = E.metrics(netBp, pre, p, false)
    end
    local d, reason = E.decide(rep.denoised or rep.final, rep.bicubic)
    rep.fallback = (d == "edge") and ("edge:" .. reason) or (rep.masked > 0.0005 and "region" or "none")
    if d == "edge" then
      -- round 5: the whole-texture fallback takes the better of the edge scaler and the reference
      -- itself (round 4 always took the edge scaler: on very smooth textures - Catmull-Rom 60 dB -
      -- the edge scaler was worse still; 435 such fallbacks on the whole disc with the plain reference)
      local pick, m = E5.fallbackPick(rep.final, rep.edge, rep.bicubic)
      if pick == "bic" then
        run4(final, "SAFEMIX", bic, { safeTex = bic, maskTex = mask })
        rep.final, rep.grain, rep.fallback = m, 0, "bic:" .. reason
      elseif pick == "edge" then
        run4(final, "SAFEMIX", edge, { safeTex = edge, maskTex = mask })
        rep.final, rep.grain = m, 0
      else
        rep.fallback = "kept:" .. reason
      end
    end
    return final
  end)
  for _, c in ipairs(made) do pcall(c.release, c) end
  rep.ms = (love.timer.getTime() - t0) * 1000
  if not ok then E5.lastError = tostring(res); return nil, { error = tostring(res) } end
  return res, rep
end

return E5
