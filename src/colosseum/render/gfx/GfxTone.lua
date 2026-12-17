-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GRAPHICS ROUND 4: the highlight / exposure rules of next-gen, in plain Lua.
--
-- The shaders (GfxShaders: ngLobe / ngFresnel / ngSoftCap in the scene
-- variant, ADAPT + TONEMAP in the post chain) do this work on the GPU; the
-- same formulas are kept here so the numbers are written down once, tests
-- can check them, and tools can reason about a frame without a GPU.
--
--   * PHYSICAL highlights: energy-normalised Blinn-Phong ((n + 8) / 8 pi x
--     cos^n x N.L) x Schlick's Fresnel with F0 = 4 % for non-metals and the
--     surface colour for metals; the summed highlight of a pixel is softly
--     capped (s / (1 + s / cap)). Round 3's guessed strength (0.25 + gloss,
--     no Fresnel) let a large bright wall facing the key light reach ~1.7 x
--     its colour: the lab's right wall clipped to white under bloom.
--   * HIGHLIGHT GUARD: the share of the frame past white (a 32 x 18 copy,
--     the centre weighted double) lowers the exposure, never raises it:
--     factor = clamp(1 - SLOPE x max(share - FREE, 0), FLOOR, 1), followed
--     over ~TAU seconds.
--   * Probes for the GX channel questions (harness overrides only).
--
-- No game data here.

local M = {}

M.F0_DIELECTRIC = 0.04
M.HI_CAP = 1.2
M.GUARD = { FREE = 0.04, SLOPE = 1.1, FLOOR = 0.7, TAU = 0.35, LO = 0.95, HI = 1.25 }

-- the energy-normalised lobe (model 1) or round 3's raw lobe (model 0)
function M.lobe(nh, nl, spow, model)
  if nl <= 0 then return 0 end
  local d = math.max(nh, 0) ^ spow
  if model == 0 then return d end
  return d * (spow + 8) * 0.0397887 * nl -- 1 / (8 pi) = 0.0397887
end

-- Schlick at the half vector; the grazing reflectance is capped by the gloss
function M.fresnel(f0, gloss, vh)
  vh = math.max(0, math.min(1, vh))
  local k = (1 - vh) ^ 5
  return f0 + (math.max(gloss, f0) - f0) * k
end

function M.softCap(s, cap)
  cap = cap or M.HI_CAP
  if not cap or cap <= 0 then return s end
  return s / (1 + s / cap)
end

local function smoothstep(a, b, x)
  local t = math.max(0, math.min(1, (x - a) / (b - a)))
  return t * t * (3 - 2 * t)
end
M.smoothstep = smoothstep

-- HIGHLIGHT GUARD: the target factor for a share of over-white texels
function M.guardTarget(share)
  local G = M.GUARD
  return math.max(G.FLOOR, math.min(1, 1 - G.SLOPE * math.max(share - G.FREE, 0)))
end

-- the share over white of a list of { r, g, b [, weight] } texels at an exposure
function M.overShare(texels, exposure)
  local G = M.GUARD
  local over, n = 0, 0
  for _, t in ipairs(texels) do
    local m = math.max(t[1], t[2], t[3]) * (exposure or 1)
    local w = t[4] or 1
    over = over + smoothstep(G.LO, G.HI, m) * w
    n = n + w
  end
  return n > 0 and over / n or 0
end

-- one frame of the guard: the new factor from the previous one (nil = first frame)
function M.guardStep(prev, share, dt)
  local tgt = M.guardTarget(share)
  if not prev then return tgt end
  local rate = 1 - math.exp(-math.max(0, math.min(0.25, dt or 1 / 60)) / M.GUARD.TAU)
  return prev + (tgt - prev) * rate
end

-- the texture agent's map patch is in a variant source: the variant's own
-- NG_TEXPBR blocks read the maps too (a define in front); else unchanged
function M.texPbrDefine(src)
  if type(src) == "string" and src:find("uniform float texMapOn", 1, true) and not src:find("#define NG_TEXPBR", 1, true) then
    return "#define NG_TEXPBR 1\n" .. src, true
  end
  return src, false
end

-- harness probes for the GX channel questions (Gfx.override only, never a
-- setting): eff.gxAttn = "none" -> every local light unattenuated (the
-- channel's attenuation function 2 = GX_AF_NONE that 0x800D892C passes);
-- eff.gxAmb = a scale on the room ambient (0.5 = HSD's material ambient
-- 0x80 x the ambient light; 0 = the ambient register GXInit leaves black).
-- L: { amb = {r, g, b}, loc = { { k, a, ... } } } - changed in place, returned
function M.probeLights(L, eff)
  if type(L) ~= "table" or type(eff) ~= "table" then return L end
  if eff.gxAttn == "none" then
    for _, l in ipairs(L.loc or {}) do l.k, l.a = { 1, 0, 0 }, { 1, 0, 0 } end
  end
  if type(eff.gxAmb) == "number" and type(L.amb) == "table" then
    local a, s = L.amb, eff.gxAmb
    L.amb = { (a[1] or 0) * s, (a[2] or 0) * s, (a[3] or 0) * s }
  end
  return L
end

return M
