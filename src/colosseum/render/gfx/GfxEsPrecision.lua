-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- OPENGL ES: THE POST PASSES IN HIGHP, HASH NOISE THAT CANNOT OVERFLOW (xbox round 5).
--
-- Report (XD-MENUS, and the same in Colosseum, kit xbox1 bis1-bis8): under OpenGL ES (LOVE_GRAPHICS_USE_OPENGLES=1,
-- desktop ES 3.2; Android) every NEXT-GEN frame has a BLACK WEDGE at the lower right, and SSAO draws bands.
-- MEASURED: the scene canvas is whole before GfxPost.run and has the wedge after it (dumps x1_dump_before/after_post),
-- with SSAO / SSR / TAA / shadows all off - left: the TONEMAP pass (NEXT-GEN forces tone mapping on).
-- CAUSE: LOVE compiles pixel shaders in MEDIUMP on GLES (fp16: max 65504). TONEMAP's anti-banding noise is
--   fract(sin(dot(uv * fullSize, vec2(12.9898, 78.233))) * 43758.5453)
-- and dot(pixel, (12.99, 78.23)) passes 65504 on the line 12.99 x + 78.23 y = 65504 - at 1024 x 768 that is
-- x = 417 on the bottom row and y = 667 on the right edge: exactly the wedge's edge. Beyond it the sum is Inf,
-- sin(Inf) is NaN and the clamp writes black. SSAO's bands are the same precision: the view position rebuilt from
-- the depth texture in fp16 comes out in steps.
-- FIX (OpenGL ES only; desktop GL sources are not touched):
--   * every post pass (GfxShaders' SSAO, blurs, SSR, composite, TAA, guard, bloom, tone map, FXAA, sharpen, the
--     upscalers) starts with `precision highp float;` where the GPU has highp in pixel shaders
--     (GL_FRAGMENT_PRECISION_HIGH) - the depth / position maths these passes do needs fp32;
--   * the two screen-position hashes (TONEMAP's noise, the variant's PCSS rotation) use the pixel position modulo 64
--     under GL_ES, so the sum stays far below the fp16 limit even on a mediump-only GPU (GfxGuardFc1 turns SSAO /
--     SSR off there already).
--   (LOVE puts pixel shaders in mediump on GLES and declares effect()'s prototype first: the prefixed passes'
--   effect() signatures are rewritten with explicit mediump parameters to keep matching it.)
-- Installed by GfxLiteEs.install (the runtime's xbox1 line), before any post shader or variant is compiled.

local M = {}
M.ON = true
M.PREFIX = "#ifdef GL_ES\n#ifdef GL_FRAGMENT_PRECISION_HIGH\nprecision highp float;\n#endif\n#endif\n"
M.POST = { "SSAO", "AO_BLUR", "SSR", "SSR2", "COMPOSITE", "COMPOSITE2", "TAA", "TONEMAP", "DOWN", "ADAPT", "UP",
  "BRIGHT", "BLUR9", "FXAA", "SHARPEN", "HIZ0", "HIZ_DOWN", "EASU", "RCAS" }
M.stats = { prefixed = 0, hashes = 0 }

M.TONE_NOISE = "float n = fract(sin(dot(uv * fullSize, vec2(12.9898, 78.233))) * 43758.5453);"
M.TONE_NOISE_ES = "#ifdef GL_ES\n    float n = fract(sin(dot(mod(floor(uv * fullSize), 64.0), vec2(12.9898, 78.233))) * 437.585453);\n#else\n    "
  .. M.TONE_NOISE .. "\n#endif"
M.PCSS_ROT = "float rot = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) * 6.2832;"
M.PCSS_ROT_ES = "#ifdef GL_ES\n    float rot = fract(sin(dot(mod(floor(gl_FragCoord.xy), 64.0), vec2(12.9898, 78.233))) * 437.585453) * 6.2832;\n#else\n    "
  .. M.PCSS_ROT .. "\n#endif"

-- pure: a source with an exact statement replaced (plain text) -> src, count
local function replacePlain(src, old, new)
  local i = src:find(old, 1, true)
  if not i then return src, 0 end
  local n = 0
  local out = {}
  local pos = 1
  while i do
    out[#out + 1] = src:sub(pos, i - 1)
    out[#out + 1] = new
    n = n + 1
    pos = i + #old
    i = src:find(old, pos, true)
  end
  out[#out + 1] = src:sub(pos)
  return table.concat(out), n
end
M.replacePlain = replacePlain

-- pure: patch a shader table (GfxShaders' module) in place -> prefixed, hashes
function M.patch(Sh)
  local pre, hashes = 0, 0
  for _, name in ipairs(M.POST) do
    local s = Sh[name]
    if type(s) == "string" and s:sub(1, #M.PREFIX) ~= M.PREFIX then
      local n
      s, n = replacePlain(s, M.TONE_NOISE, M.TONE_NOISE_ES)
      hashes = hashes + n
      -- LOVE declares effect()'s prototype before this code under its own default (mediump): with highp the default
      -- here, the definition must still say mediump for those parameters (else "overloaded functions must have the
      -- same parameter precision qualifiers"); `mediump` is defined empty on desktop GL by LOVE's header
      s = s:gsub("vec4 effect%(%s*vec4 (%w+),%s*Image (%w+),%s*vec2 (%w+),%s*vec2 (%w+)%s*%)",
        "mediump vec4 effect(mediump vec4 %1, Image %2, mediump vec2 %3, mediump vec2 %4)")
      Sh[name] = M.PREFIX .. s
      pre = pre + 1
    end
  end
  if type(Sh.NG_UNIFORMS) == "string" and not Sh.NG_UNIFORMS:find(M.PCSS_ROT_ES, 1, true) then
    local s, n = replacePlain(Sh.NG_UNIFORMS, M.PCSS_ROT, M.PCSS_ROT_ES)
    Sh.NG_UNIFORMS = s
    hashes = hashes + n
  end
  return pre, hashes
end

-- the NEXT-GEN scene variants (multi-target: they write love_Canvases) in highp too: their normal output striped in
-- fp16 (kit xbox1 x1_dump_normal.png) and SSAO / SSR read it. The single-target (NEXT-GEN off) variants stay in
-- mediump - the cheap path phones draw with.
M.VARIANT_MARK = "uniform float ngOn;"
function M.wantsHighp(src)
  return type(src) == "string" and src:find(M.VARIANT_MARK, 1, true) ~= nil and src:find("love_Canvases[1] = ngG;", 1, true) ~= nil
    and src:sub(1, #M.PREFIX) ~= M.PREFIX
end
function M.variantSource(src)
  src = src:gsub("vec4 effect%(%s*vec4 (%w+),%s*Image (%w+),%s*vec2 (%w+),%s*vec2 (%w+)%s*%)",
    "mediump vec4 effect(mediump vec4 %1, Image %2, mediump vec2 %3, mediump vec2 %4)")
  return M.PREFIX .. src
end

function M.install()
  if not M.ON or M.installed then return M.installed or false end
  local okR, name = pcall(function() return (love.graphics.getRendererInfo()) end)
  if not (okR and name == "OpenGL ES") then return false end
  local okS, Sh = pcall(require, "src.colosseum.render.gfx.GfxShaders")
  if not okS or type(Sh) ~= "table" then return false end
  M.installed = true
  M.stats.prefixed, M.stats.hashes = M.patch(Sh)
  M.stats.variants = 0
  local G = love.graphics
  local oNew = G.newShader
  G.newShader = function(a, ...)
    if M.ON and M.wantsHighp(a) then
      local ok, sh = pcall(oNew, M.variantSource(a), ...)
      if ok and sh then M.stats.variants = M.stats.variants + 1; return sh end
      M.lastVariantError = tostring(sh) -- (a driver that refuses: the source as it was)
    end
    return oNew(a, ...)
  end
  pcall(function() require("src.colosseum.LoadLog").step(("GLES precision: %d post shaders in highp, %d hashes bounded"):format(M.stats.prefixed, M.stats.hashes)) end)
  return true
end

return M
