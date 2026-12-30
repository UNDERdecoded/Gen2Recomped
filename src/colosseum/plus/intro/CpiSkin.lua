-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro2): THE SHADOW SKIN. The user (2026-12-26): "Make sure the mew and mewtwo have red
-- eyes as well and their actual skin textures change when shadow similar to shadow lugia does".
-- XD gives Shadow Lugia a separately painted model (pkx_darklugia, src/xd/Xd28Dark.lua). Comparing its textures with
-- pkx_lugia's texel by texel (kit cplus/intro2, the player's own XD import; nothing of it is stored here) gives the rule
-- we apply to MEWTWO's and MEW's own textures at run time (M.XD below):
--   * colour parts: hue pulled toward violet / wine, saturation x ~0.45, value x ~0.55 (the blue back plates
--     (100,96,205) -> a grey-violet slate; the orange mouth (204,80,55) -> wine (137,107,124));
--   * the eyes are repainted: blue irises -> RED irises with a dark red ring, the white turns a dusty pink-grey.
-- Each texture of the model is read back once (tiny: 4x4 .. 96x160), mapped per texel on the CPU and kept as a new
-- in-memory Image (never written anywhere). The eye textures are found by their content (a white sclera with dark
-- outlines and a saturated iris). The species look (CpiShadow.LOOKS: Mewtwo cold violet / indigo, Mew warm wine / rose /
-- teal) supplies the ramps; the XD rule supplies how far they go. The model then draws with these textures, so its own
-- lighting acts on the Shadow skin. Original code. -- cpintro2

local Shadow = require("src.colosseum.plus.intro.CpiShadow")
local M = {}
M.stats = { built = 0, eyeParts = 0, parts = 0, fails = 0 }
-- measured on pkx_lugia -> pkx_darklugia (texture averages; darklugia's body also carries material diffuse 0.40/0.40/0.50)
M.XD = { valK = 0.55, satK = 0.45, detail = 0.25 } -- cpintro3: detail 0.35 -> 0.25 (the grey XD-rule mix kept Mewtwo too pale)
M.EYE = { dark = { 0.30, 0.0, 0.02 }, mid = { 0.92, 0.10, 0.08 }, hi = { 1.0, 0.36, 0.28 }, sclera = { 0.80, 0.68, 0.72 } } -- cpintro3: hi redder (was 1.0, 0.62, 0.50: Mew's pale iris read pink-white)

local function hsv(r, g, b)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local d = mx - mn
  local h = 0
  if d > 1e-6 then
    if mx == r then h = ((g - b) / d) % 6 elseif mx == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
    h = h / 6
  end
  return h, mx > 0 and d / mx or 0, mx
end
local function rgb(h, s, v)
  local i = math.floor(h * 6) % 6
  local f = h * 6 - math.floor(h * 6)
  local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
  if i == 0 then return v, t, p elseif i == 1 then return q, v, p elseif i == 2 then return p, v, t
  elseif i == 3 then return p, q, v elseif i == 4 then return t, p, v end
  return v, p, q
end
M.hsv, M.rgb = hsv, rgb

-- (pure) one body texel: the look's ramp (lightness kept) with some of the XD-rule recolour of the texel itself mixed in
-- so the painted detail survives
function M.bodyPixel(look, r, g, b)
  local mr, mg, mb = Shadow.mapPixel(look, r, g, b, 1)
  local h, s, v = hsv(r, g, b)
  local th = look.accentHue or 0.77
  local dh = th - h; if dh > 0.5 then dh = dh - 1 elseif dh < -0.5 then dh = dh + 1 end
  local xr, xg, xb = rgb((h + dh * 0.6) % 1, s * M.XD.satK, v * M.XD.valK)
  local k = M.XD.detail
  return mr + (xr - mr) * k, mg + (xg - mg) * k, mb + (xb - mb) * k
end

-- cpintro3: how much of an eye-texture texel is IRIS (0..1): saturated, lit, blue / teal / violet hue (the eye colours of
-- both species; Mew's pink skin and Mewtwo's pale lavender skin stay 0). Soft edges, so no ring at the iris border.
M.IRIS = { h0 = 0.45, h1 = 0.86, s0 = 0.26, s1 = 0.42, v0 = 0.18 }
function M.irisWeight(r, g, b)
  local h, s, v = hsv(r, g, b)
  local I = M.IRIS
  if v < I.v0 or h < I.h0 - 0.04 or h > I.h1 + 0.04 then return 0 end
  local ws = math.max(0, math.min(1, (s - I.s0) / (I.s1 - I.s0)))
  local wh = math.min(1, math.max(0, (h - (I.h0 - 0.04)) / 0.04), math.max(0, ((I.h1 + 0.04) - h) / 0.04))
  return ws * wh
end
-- cpintro3: an eye-texture texel = EXACTLY the body transform (so the skin round the eyes matches the body: no mask / band),
-- with only the iris texels blended to red (the coordinator saw a box-shaped patch round Shadow Mew's eyes: the old
-- eyePixel recoloured every texel of the eye texture its own way)
function M.eyeSkinPixel(look, r, g, b)
  local br, bg, bb = M.bodyPixel(look, r, g, b)
  local w = M.irisWeight(r, g, b)
  if w <= 0 then return br, bg, bb end
  local er, eg, eb = M.eyePixel(r, g, b)
  return br + (er - br) * w, bg + (eg - bg) * w, bb + (eb - bb) * w
end

-- (pure) one eye texel: the iris (saturated, not white, not the dark outline) -> red by lightness; the white -> dusty pink
function M.eyePixel(r, g, b)
  local _, s, v = hsv(r, g, b)
  local l = 0.30 * r + 0.59 * g + 0.11 * b
  if v < 0.22 then return r * 0.8, g * 0.5, b * 0.5 end -- the outline / pupil stays dark
  if s > 0.28 then
    local E = M.EYE
    local a, c, k
    if l < 0.5 then a, c, k = E.dark, E.mid, l * 2 else a, c, k = E.mid, E.hi, (l - 0.5) * 2 end
    return a[1] + (c[1] - a[1]) * k, a[2] + (c[2] - a[2]) * k, a[3] + (c[3] - a[3]) * k
  end
  local S = M.EYE.sclera
  return S[1] * l + 0.05, S[2] * l, S[3] * l
end

-- cpintro4: THE WHOLE EYE TEXTURE AT ONCE (pure). Per texel colours only could not tell Mew's white sclera from its
-- near-white skin (both became skin, so the iris read as a loose red-pink crescent with no eye round it), and the light
-- cyan half of Mew's iris went bright salmon with a teal fringe. Here the texture is read as a picture:
--   * OUTSIDE = pale texels reachable from the texture's border without crossing the outline (the skin) -> body recolour;
--   * inside the outline, light texels are the eyeball: the look's eyeWhite blends them toward a dusty Shadow white
--     (Mewtwo keeps 0 = its approved dark eye; Mew keeps a visible white so the eye's shape reads);
--   * light texels inside the eyeball bounded mostly by iris = the HIGHLIGHT, kept bright;
--   * iris texels -> red by their own lightness, normalised over this texture's iris and capped below salmon, with a
--     darker red RING where the iris meets the outline / white; the dark pupil stays nearly black-red.
-- px = { {r,g,b,a}, ... } row-major (index y * w + x + 1, 0..1); returns a new list of {r,g,b,a}.
M.EYE4 = { passS = 0.12, passV = 0.80, lightS = 0.08, irisS0 = 0.24, irisSW = 0.14, hiK = 0.35, ringK = 0.55, lCap = 0.66, hi = { 1.0, 0.90, 0.92 }, white = { 0.78, 0.64, 0.70 } }
function M.mapEyeGrid(look, w, h, px)
  local E4 = M.EYE4
  local n = w * h
  local H, S, V, L, wI = {}, {}, {}, {}, {}
  for i = 1, n do
    local p = px[i]
    H[i], S[i], V[i] = hsv(p[1], p[2], p[3])
    L[i] = 0.30 * p[1] + 0.59 * p[2] + 0.11 * p[3]
    -- iris: a blue / cyan / violet hue with some saturation (looser than irisWeight: the fringe texels count partly)
    local hh, s, v = H[i], S[i], V[i]
    local wi = 0
    if v > 0.10 and hh > 0.40 and hh < 0.92 then
      wi = math.max(0, math.min(1, (s - E4.irisS0) / E4.irisSW)) -- (Mewtwo's pale cyan / lavender lid frames stay out)
      wi = wi * math.min(1, (hh - 0.40) / 0.04, (0.92 - hh) / 0.04)
    end
    wI[i] = wi
  end
  -- the skin: flood fill through pale texels from the border (4-connected)
  local out, stack = {}, {}
  local function pale(i) return S[i] < E4.passS and V[i] > E4.passV end
  for x = 0, w - 1 do for _, y in ipairs({ 0, h - 1 }) do local i = y * w + x + 1; if pale(i) and not out[i] then out[i] = true; stack[#stack + 1] = i end end end
  for y = 0, h - 1 do for _, x in ipairs({ 0, w - 1 }) do local i = y * w + x + 1; if pale(i) and not out[i] then out[i] = true; stack[#stack + 1] = i end end end
  while #stack > 0 do
    local i = stack[#stack]; stack[#stack] = nil
    local x, y = (i - 1) % w, (i - 1 - (i - 1) % w) / w
    local nb = { x > 0 and i - 1, x < w - 1 and i + 1, y > 0 and i - w, y < h - 1 and i + w }
    for k = 1, 4 do local j = nb[k]; if j and not out[j] and pale(j) then out[j] = true; stack[#stack + 1] = j end end
  end
  -- the iris lightness range of this texture (2nd / 98th percentile of the clear iris texels)
  local ls = {}
  for i = 1, n do if wI[i] > 0.6 and not out[i] then ls[#ls + 1] = L[i] end end
  table.sort(ls)
  local lLo = ls[math.max(1, math.floor(#ls * 0.02))] or 0.1
  local lHi = ls[math.max(1, math.floor(#ls * 0.98))] or 0.6
  if lHi - lLo < 0.08 then lHi = lLo + 0.08 end
  -- highlight components: light texels inside the outline, grouped; bounded mostly by iris -> highlight
  local light = {}
  for i = 1, n do light[i] = (not out[i]) and V[i] > 0.80 and S[i] < E4.lightS end
  local comp, isHi = {}, {}
  local nc = 0
  if M.DEBUG then M.lastInfo = { comps = {}, class = {} } end
  -- a boundary texel counts as iris side when a clear iris texel lies within 2 texels (the grey antialias between a
  -- highlight and its iris is not iris itself)
  local function nearIris(j)
    local x, y = (j - 1) % w, (j - 1 - (j - 1) % w) / w
    for dy = -2, 2 do for dx = -2, 2 do
      local xx, yy = x + dx, y + dy
      if xx >= 0 and xx < w and yy >= 0 and yy < h and wI[yy * w + xx + 1] > 0.6 then return true end
    end end
    return false
  end
  for i0 = 1, n do
    if light[i0] and not comp[i0] then
      nc = nc + 1
      local members, irisB, otherB = {}, 0, 0
      comp[i0] = nc; stack = { i0 }
      while #stack > 0 do
        local i = stack[#stack]; stack[#stack] = nil
        members[#members + 1] = i
        local x, y = (i - 1) % w, (i - 1 - (i - 1) % w) / w
        local nb = { x > 0 and i - 1, x < w - 1 and i + 1, y > 0 and i - w, y < h - 1 and i + w }
        for k = 1, 4 do
          local j = nb[k]
          if j then
            if light[j] then if not comp[j] then comp[j] = nc; stack[#stack + 1] = j end
            elseif nearIris(j) then irisB = irisB + 1 else otherB = otherB + 1 end
          end
        end
      end
      isHi[nc] = #members <= n * 0.008 and irisB > 0 and irisB >= (irisB + otherB) * 0.4
      if M.DEBUG then M.lastInfo.comps[nc] = { n = #members, irisB = irisB, otherB = otherB, hi = isHi[nc] } end
    end
  end
  if M.DEBUG then -- class map for the kit's eyedbg.lua: s skin, l light, H highlight, i iris, . other
    local cl = M.lastInfo.class
    for i = 1, n do cl[i] = out[i] and "s" or (light[i] and (isHi[comp[i]] and "H" or "l")) or (wI[i] > 0.5 and "i") or "." end
  end
  local white = look and look.eyeWhite or 0
  local E = M.EYE
  local res = {}
  for i = 1, n do
    local p = px[i]
    local r, g, b = M.bodyPixel(look, p[1], p[2], p[3])
    if not out[i] then
      if light[i] and isHi[comp[i]] then -- the highlight: kept bright, a touch warm
        local k = math.min(1, L[i] * 1.05)
        r, g, b = E4.hi[1] * k, E4.hi[2] * k, E4.hi[3] * k
      elseif V[i] > 0.62 and white > 0 then -- the eyeball (and the iris fringe's light side)
        local k = math.min(1, L[i])
        r = r + (E4.white[1] * k - r) * white; g = g + (E4.white[2] * k - g) * white; b = b + (E4.white[3] * k - b) * white
      end
      local wi = wI[i]
      if wi > 0 then
        local t = math.max(0, math.min(1, (math.min(L[i], E4.lCap) - lLo) / (lHi - lLo)))
        local er, eg, eb
        if V[i] < 0.30 then er, eg, eb = 0.10, 0.0, 0.015 -- the pupil
        elseif t < 0.5 then local k = t * 2; er, eg, eb = E.dark[1] + (E.mid[1] - E.dark[1]) * k, E.dark[2] + (E.mid[2] - E.dark[2]) * k, E.dark[3] + (E.mid[3] - E.dark[3]) * k
        else local k = (t - 0.5) * 2 * E4.hiK; er, eg, eb = E.mid[1] + (E.hi[1] - E.mid[1]) * k, E.mid[2] + (E.hi[2] - E.mid[2]) * k, E.mid[3] + (E.hi[3] - E.mid[3]) * k end
        -- the ring: iris texels touching something that is not iris (outline, white) go darker
        local x, y = (i - 1) % w, (i - 1 - (i - 1) % w) / w
        local edge = false
        for _, j in ipairs({ x > 0 and i - 1 or false, x < w - 1 and i + 1 or false, y > 0 and i - w or false, y < h - 1 and i + w or false }) do
          if j and wI[j] < 0.3 and not (light[j] and isHi[comp[j]]) then edge = true end
        end
        if edge then er, eg, eb = er * E4.ringK, eg * E4.ringK, eb * E4.ringK end
        r, g, b = r + (er - r) * wi, g + (eg - g) * wi, b + (eb - b) * wi
      end
    end
    res[i] = { r, g, b, p[4] or 1 }
  end
  M.lastGrid = { out = out, wI = wI, light = light, isHi = isHi, comp = comp, L = L, V = V, S = S, lLo = lLo, lHi = lHi } -- cpintro5: mapEyeIris reads the classes
  return res
end

-- cpintro5: A WHOLE RED IRIS, SMOOTH (pure). The coordinator saw (intro4 face_ab4) Shadow Mew's iris as a red crescent on
-- the lower half with a pale inner area and stair-step edges: Mew's disc iris is dark teal on top, light cyan below, with a
-- big white highlight; per-texel rules sent the dark top to "pupil black" and the light bottom to red, at 1 texel steps.
-- Here each iris is treated as one shape: the iris texels (+ their highlight) of one eye are grouped, their convex hull is
-- the iris disc, and the texture is rebuilt at up x resolution: the disc red by the art's own shading (dark red -> red,
-- never black), a darker ring along its edge, a soft dark pupil (between the disc's centre and the art's dark side), the
-- highlight shrunk about its centre (small, white), every edge anti-aliased (sub-texel distance to the hull). Skin, sclera
-- and outline are mapEyeGrid's colours, bilinear-upscaled. Returns res (list of {r,g,b,a}), W, H.
M.IRIS5 = { up = 4, irisMin = 0.25, minN = 6, dark = { 0.30, 0.0, 0.03 }, mid = { 0.82, 0.04, 0.06 }, hi = { 1.0, 0.30, 0.24 }, hiK = 0.55,
  ringK = 0.50, ringW = 1.4, pupil = { 0.07, 0.0, 0.012 }, pupilR = 0.48, pupilK = 0.90, hiScale = 0.74, hiCol = { 1.0, 0.93, 0.94 } }
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function smooth(a, b, x) local t = clamp01((x - a) / (b - a)); return t * t * (3 - 2 * t) end
function M.mapEyeIris(look, w, h, px, up)
  local I5 = M.IRIS5
  up = up or I5.up
  local base = M.mapEyeGrid(look, w, h, px)
  local G = M.lastGrid
  local n = w * h
  local lLo, lHi, cap = G.lLo, G.lHi, M.EYE4.lCap
  local function isHiT(i) return G.light[i] and G.isHi[G.comp[i]] end
  local function irisT(i) return clamp01((math.min(G.L[i], cap) - lLo) / (lHi - lLo)) end
  -- the eyes: 8-connected groups of iris texels + highlight texels inside the outline
  local seed, cid, comps = {}, {}, {}
  for i = 1, n do seed[i] = (not G.out[i]) and (G.wI[i] > I5.irisMin or isHiT(i)) end
  for i0 = 1, n do
    if seed[i0] and not cid[i0] then
      local c = { n = 0, sx = 0, sy = 0, dx = 0, dy = 0, dw = 0, ts = 0, tn = 0, hx = 0, hy = 0, hn = 0, pts = {}, x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9 }
      comps[#comps + 1] = c
      local k = #comps
      cid[i0] = k
      local st = { i0 }
      while #st > 0 do
        local i = st[#st]; st[#st] = nil
        local x, y = (i - 1) % w, math.floor((i - 1) / w)
        c.n = c.n + 1; c.sx = c.sx + x + 0.5; c.sy = c.sy + y + 0.5
        c.x0, c.y0, c.x1, c.y1 = math.min(c.x0, x), math.min(c.y0, y), math.max(c.x1, x + 1), math.max(c.y1, y + 1)
        local pp = c.pts
        pp[#pp + 1] = { x, y }; pp[#pp + 1] = { x + 1, y }; pp[#pp + 1] = { x, y + 1 }; pp[#pp + 1] = { x + 1, y + 1 }
        if isHiT(i) then c.hx, c.hy, c.hn = c.hx + x + 0.5, c.hy + y + 0.5, c.hn + 1
        else local t = irisT(i); local wd = (1 - t) ^ 2; c.dx, c.dy, c.dw = c.dx + (x + 0.5) * wd, c.dy + (y + 0.5) * wd, c.dw + wd; c.ts, c.tn = c.ts + t, c.tn + 1 end
        for dy = -1, 1 do for dx = -1, 1 do
          local xx, yy = x + dx, y + dy
          if xx >= 0 and xx < w and yy >= 0 and yy < h then local j = yy * w + xx + 1; if seed[j] and not cid[j] then cid[j] = k; st[#st + 1] = j end end
        end end
      end
    end
  end
  -- per eye: hull (monotone chain, CCW in y-down texel space), centre, dark centre, highlight centre
  for _, c in ipairs(comps) do
    if c.n >= I5.minN and c.tn > 0 then
      local p = c.pts
      table.sort(p, function(a, b) return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]) end)
      local function cross(o, a, b) return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1]) end
      local lo, hiL = {}, {}
      for _, q in ipairs(p) do while #lo >= 2 and cross(lo[#lo - 1], lo[#lo], q) <= 0 do lo[#lo] = nil end; lo[#lo + 1] = q end
      for k = #p, 1, -1 do local q = p[k]; while #hiL >= 2 and cross(hiL[#hiL - 1], hiL[#hiL], q) <= 0 do hiL[#hiL] = nil end; hiL[#hiL + 1] = q end
      lo[#lo] = nil; hiL[#hiL] = nil
      local hull = lo
      for _, q in ipairs(hiL) do hull[#hull + 1] = q end
      -- edges as (nx, ny, d): signed distance = nx*x + ny*y + d, positive inside
      local E = {}
      local cx, cy = c.sx / c.n, c.sy / c.n
      for k = 1, #hull do
        local a, b = hull[k], hull[k % #hull + 1]
        local ex, ey = b[1] - a[1], b[2] - a[2]
        local len = math.sqrt(ex * ex + ey * ey)
        if len > 0 then
          local nx, ny = -ey / len, ex / len
          if nx * (cx - a[1]) + ny * (cy - a[2]) < 0 then nx, ny = -nx, -ny end
          E[#E + 1] = { nx, ny, -(nx * a[1] + ny * a[2]) }
        end
      end
      c.E, c.ok = E, #E >= 3
      local dcx, dcy = c.dw > 0 and c.dx / c.dw or cx, c.dw > 0 and c.dy / c.dw or cy
      c.pcx, c.pcy = (cx + dcx) / 2, (cy + dcy) / 2
      c.pr = I5.pupilR * math.sqrt(c.n / math.pi)
      c.tm = c.ts / c.tn
      if c.hn > 0 then c.hcx, c.hcy = c.hx / c.hn, c.hy / c.hn end
    end
  end
  -- low-res fields for bilinear sampling: base colour (iris texels -> the ring colour, so no old red / black leaks),
  -- iris shading t, inside-the-eye mask (not skin, not the dark outline), highlight mask
  local R, Gc, B, A, T, OK, HM = {}, {}, {}, {}, {}, {}, {}
  local ringCol = { I5.dark[1] + (I5.mid[1] - I5.dark[1]) * 0.5, I5.dark[2] + (I5.mid[2] - I5.dark[2]) * 0.5, I5.dark[3] + (I5.mid[3] - I5.dark[3]) * 0.5 }
  for i = 1, n do
    local c = cid[i] and comps[cid[i]]
    local bc = base[i]
    if c and c.ok then R[i], Gc[i], B[i] = ringCol[1] * I5.ringK + 0.02, ringCol[2] * I5.ringK, ringCol[3] * I5.ringK
    else R[i], Gc[i], B[i] = bc[1], bc[2], bc[3] end
    A[i] = bc[4]
    T[i] = (c and not isHiT(i) and G.wI[i] > I5.irisMin) and irisT(i) or (c and c.tm or 0.5)
    OK[i] = ((not G.out[i]) and not (G.V[i] < 0.30 and G.S[i] < 0.35)) and 1 or 0
    HM[i] = isHiT(i) and 1 or 0
  end
  local function bil(F, u, v) -- u, v in texel units (centres at k + 0.5)
    local fx, fy = u - 0.5, v - 0.5
    local x0, y0 = math.floor(fx), math.floor(fy)
    local ax, ay = fx - x0, fy - y0
    local function at(x, y) x = x < 0 and 0 or (x > w - 1 and w - 1 or x); y = y < 0 and 0 or (y > h - 1 and h - 1 or y); return F[y * w + x + 1] end
    return (at(x0, y0) * (1 - ax) + at(x0 + 1, y0) * ax) * (1 - ay) + (at(x0, y0 + 1) * (1 - ax) + at(x0 + 1, y0 + 1) * ax) * ay
  end
  local W, H = w * up, h * up
  local res = {}
  for Y = 0, H - 1 do
    local v = (Y + 0.5) / up
    for X = 0, W - 1 do
      local u = (X + 0.5) / up
      res[Y * W + X + 1] = { bil(R, u, v), bil(Gc, u, v), bil(B, u, v), bil(A, u, v) }
    end
  end
  for _, c in ipairs(comps) do
    if c.ok then
      local X0, X1 = math.max(0, (c.x0 - 1) * up), math.min(W - 1, (c.x1 + 1) * up - 1)
      local Y0, Y1 = math.max(0, (c.y0 - 1) * up), math.min(H - 1, (c.y1 + 1) * up - 1)
      for Y = Y0, Y1 do
        local v = (Y + 0.5) / up
        for X = X0, X1 do
          local u = (X + 0.5) / up
          local d = 1e9
          for _, e in ipairs(c.E) do local s = e[1] * u + e[2] * v + e[3]; if s < d then d = s end end
          local cov = clamp01(0.5 + d * up) * smooth(0.25, 0.75, bil(OK, u, v))
          if cov > 0 then
            local t = bil(T, u, v)
            local r, g, b
            if t < 0.5 then local k = t * 2; r, g, b = I5.dark[1] + (I5.mid[1] - I5.dark[1]) * k, I5.dark[2] + (I5.mid[2] - I5.dark[2]) * k, I5.dark[3] + (I5.mid[3] - I5.dark[3]) * k
            else local k = (t - 0.5) * 2 * I5.hiK; r, g, b = I5.mid[1] + (I5.hi[1] - I5.mid[1]) * k, I5.mid[2] + (I5.hi[2] - I5.mid[2]) * k, I5.mid[3] + (I5.hi[3] - I5.mid[3]) * k end
            local rf = 1 - I5.ringK * (1 - smooth(0, I5.ringW, d)) -- the ring
            r, g, b = r * rf, g * rf, b * rf
            local pe = math.sqrt((u - c.pcx) ^ 2 + (v - c.pcy) ^ 2) / math.max(0.5, c.pr) -- the pupil
            local pk = (1 - smooth(0.78, 1.05, pe)) * I5.pupilK
            r, g, b = r + (I5.pupil[1] - r) * pk, g + (I5.pupil[2] - g) * pk, b + (I5.pupil[3] - b) * pk
            if c.hcx then -- the highlight, shrunk about its centre
              local qu, qv = c.hcx + (u - c.hcx) / I5.hiScale, c.hcy + (v - c.hcy) / I5.hiScale
              local hm = smooth(0.35, 0.65, bil(HM, qu, qv))
              r, g, b = r + (I5.hiCol[1] - r) * hm, g + (I5.hiCol[2] - g) * hm, b + (I5.hiCol[3] - b) * hm
            end
            local o = res[Y * W + X + 1]
            o[1], o[2], o[3] = o[1] + (r - o[1]) * cov, o[2] + (g - o[2]) * cov, o[3] + (b - o[3]) * cov
          end
        end
      end
    end
  end
  M.lastIris = { comps = #comps } -- (tests)
  return res, W, H
end

-- (pure) is this texture an eye texture? counts over texels: white sclera, dark outline, saturated iris (blue / teal /
-- purple hues, not the pink body)
function M.isEye(count, white, dark, iris)
  if count < 64 then return false end
  -- (measured: Mewtwo's eye strip white 0.64 / dark 0.016 / iris 0.035, Mew's eye sheet 0.86 / 0.006 / 0.028; their
  -- body textures have no dark outline texels and < 0.002 iris)
  return white / count > 0.25 and dark / count > 0.003 and iris / count > 0.01 and iris / count < 0.35
end

local function readBack(img)
  local w, h = img:getDimensions()
  local c = love.graphics.newCanvas(w, h)
  love.graphics.push("all")
  love.graphics.setCanvas(c); love.graphics.clear(0, 0, 0, 0); love.graphics.setBlendMode("replace"); love.graphics.setShader()
  love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(img)
  love.graphics.pop()
  local d = c:newImageData()
  c:release()
  return d
end

-- one texture -> its Shadow version (eye or body by content); nil on failure
local function shadowOf(img, look)
  local out
  local ok, err = pcall(function()
    local d = readBack(img)
    local w, h = d:getDimensions()
    local white, dark, iris = 0, 0, 0
    for y = 0, h - 1 do for x = 0, w - 1 do
      local r, g, b = d:getPixel(x, y)
      local hh, s, v = hsv(r, g, b)
      if v > 0.85 and s < 0.12 then white = white + 1 end
      if v < 0.25 then dark = dark + 1 end
      if s > 0.35 and v > 0.3 and hh > 0.45 and hh < 0.85 then iris = iris + 1 end
    end end
    local eye = M.isEye(w * h, white, dark, iris)
    if eye and M.EYE_GRID ~= false and look.irisFull and M.IRIS_FULL ~= false then -- cpintro5: a whole red iris at irisFull x
      local px = {}
      for y = 0, h - 1 do for x = 0, w - 1 do local r, g, b, a = d:getPixel(x, y); px[y * w + x + 1] = { r, g, b, a } end end
      local res, W = M.mapEyeIris(look, w, h, px, look.irisFull)
      local H = #res / W
      d = love.image.newImageData(W, H)
      d:mapPixel(function(x, y) local c = res[y * W + x + 1]; return c[1], c[2], c[3], c[4] end)
      local im = love.graphics.newImage(d)
      im:setFilter("linear", "linear") -- (the stair steps were also the nearest filter on a 96 x 160 sheet)
      im:setWrap(img:getWrap())
      out = { img = im, eye = eye, up = look.irisFull }
      return
    elseif eye and M.EYE_GRID ~= false then -- cpintro4: the eye texture as a picture (sclera / highlight / ringed iris)
      local px = {}
      for y = 0, h - 1 do for x = 0, w - 1 do local r, g, b, a = d:getPixel(x, y); px[y * w + x + 1] = { r, g, b, a } end end
      local res = M.mapEyeGrid(look, w, h, px)
      d:mapPixel(function(x, y) local c = res[y * w + x + 1]; return c[1], c[2], c[3], c[4] end)
    else
    d:mapPixel(function(_, _, r, g, b, a)
      local nr, ng, nb
      if eye then nr, ng, nb = M.eyeSkinPixel(look, r, g, b) else nr, ng, nb = M.bodyPixel(look, r, g, b) end -- cpintro3
      return nr, ng, nb, a
    end)
    end -- cpintro4
    local im = love.graphics.newImage(d)
    im:setFilter(img:getFilter())
    im:setWrap(img:getWrap())
    out = { img = im, eye = eye }
  end)
  if not ok then M.stats.fails = M.stats.fails + 1; M.stats.err = tostring(err) end
  return out
end

-- build actor.skinMap = { [disc image] = { img = Shadow image, eye } } from the model's own textures. The mesh's
-- material animation (models/MatAnim: Mew's blinking eyes) sets part images every frame, so the swap is done per part at
-- bind time (CmdlMesh.partHook) by image, and images first seen there (animation frames) are built after that draw.
function M.build(actor, look)
  if not (actor and actor.m and actor.m.mesh and look) or actor.skinMap then return actor and actor.skin end
  actor.skinMap, actor.skinLook, actor.skinPending = {}, look, {}
  for _, p in ipairs(actor.m.mesh.parts or {}) do
    if p.image and p.image.getDimensions and not actor.skinMap[p.image] then
      local s = shadowOf(p.image, look)
      if s then
        actor.skinMap[p.image] = s
        M.stats.parts = M.stats.parts + 1
        if s.eye then M.stats.eyeParts = M.stats.eyeParts + 1 end
      end
    end
  end
  actor.skin = actor.skinMap
  M.stats.built = M.stats.built + 1
  return actor.skin
end

-- draw with the Shadow skin (on = true, before mesh:draw) / put the disc textures back (on = false, after it)
local active, changed = nil, {}
function M.swap(actor, on)
  local map = actor and actor.skinMap
  if not map then return false end
  -- (called after mesh:setPose, which runs the material animation, and right before mesh:draw: a direct swap by image;
  -- a CmdlMesh.partHook chain was tried and looped with the renderer's own lazily installed hook)
  if on then
    if active then M.swap(active, false) end
    active, changed = actor, {}
    local shadowImg = {}
    for _, s in pairs(map) do shadowImg[s.img] = true end
    for _, p in ipairs(actor.m.mesh.parts or {}) do
      local img = p.image
      if img and not shadowImg[img] then
        local s = map[img]
        if s then changed[#changed + 1] = { p, img }; p.image = s.img
        else actor.skinPending[img] = true end
      end
    end
    return true
  end
  if active ~= actor then return false end
  for _, c in ipairs(changed) do c[1].image = c[2] end
  active, changed = nil, {}
  -- images first met in this draw (animation frames): built now, used from the next frame
  for img in pairs(actor.skinPending or {}) do
    actor.skinPending[img] = nil
    if not map[img] then
      local s = shadowOf(img, actor.skinLook)
      if s then map[img] = s; M.stats.parts = M.stats.parts + 1; if s.eye then M.stats.eyeParts = M.stats.eyeParts + 1 end end
    end
  end
  return true
end

function M.release(actor)
  if not (actor and actor.skinMap) then return end
  if active == actor then M.swap(actor, false) end
  for _, s in pairs(actor.skinMap) do pcall(s.img.release, s.img) end
  actor.skinMap, actor.skin = nil, nil
end

return M
