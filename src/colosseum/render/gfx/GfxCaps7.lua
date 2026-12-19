-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHAT THIS GPU / DRIVER CAN DRAW (texture + platform round 7: "make Colosseum's
-- renderer and texture options work within the Switch's GPU / driver limits").
--
-- The renderer already falls back where a canvas or a shader fails (pcall around
-- every newCanvas / newShader, Gfx.err logs it), but a failure FOUND that way
-- costs the feature silently, every frame it is retried, and for the next-gen
-- variants it cost the whole look: on OpenGL ES (Android, iOS, and the Switch if
-- love-nx gives it an ES context) the parallax depth write (`gl_FragDepth`, the
-- "|z" variants of PARALLAX DEPTH, on by default with NEXT-GEN) does not exist in
-- GLSL ES 1.00 - the variants are GLSL 1 sources - so every next-gen variant
-- failed to compile ("'gl_FragDepth' : undeclared identifier", texture round 6's
-- finding) and the models fell back to the classic shader.
--
-- This module asks the device ONCE, by compiling / creating the smallest thing
-- that needs each feature, and the renderer reads the answers:
--   * fragDepth: a pixel shader in the variants' language writing gl_FragDepth
--     (Gfx.variantOpts: no "|z" variant without it; parallax still draws, its
--     depth is the polygon's);
--   * glsl3, es, texturesize, multicanvas, msaa, rgba16f / depth canvases
--     (readable), cube canvases, highp in pixel shaders;
--   * C.clampSettings(eff): the settings the renderer reads, limited to what the
--     device has (shadow map size, MSAA, render size under the texture limit,
--     NEXT-GEN only with float targets + depth textures + 2 draw buffers) -
--     never more than the device can make, so no option is a black screen;
--   * C.platform(): "desktop" | "phone" | "nx" (love-nx: love.system.getOS() =
--     "NX") | "ps5" | "uwp" - and C.DEFAULTS the presets a fresh settings file
--     starts on per platform (the Switch: LOW, as a phone).
--
-- Pure helpers (fromCaps, clamp, platformOf, verdictNextgen) work without LOVE,
-- for the tests.

local C = {}

C.VERSION = 7

-- ---- platform --------------------------------------------------------------------------------
function C.platformOf(os_)
  if os_ == "Android" or os_ == "iOS" then return "phone" end
  if os_ == "NX" then return "nx" end
  if os_ == "PS5" then return "ps5" end
  if os_ == "UWP" then return "uwp" end
  return "desktop"
end

function C.platform()
  local ok, os_ = pcall(function() return love.system.getOS() end)
  return C.platformOf(ok and os_ or "")
end

-- the preset a player without a saved graphics file starts on
C.DEFAULTS = { desktop = "medium", phone = "low", nx = "low", ps5 = "medium", uwp = "medium" }
function C.defaultPreset(os_) return C.DEFAULTS[C.platformOf(os_)] or "medium" end

-- ---- probes (LOVE) ---------------------------------------------------------------------------
local probed = nil

-- the variants' language: GLSL 1 sources with LOVE's header (no #pragma language)
C.FRAGDEPTH_SRC = [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    gl_FragDepth = clamp(gl_FragCoord.z + 0.001, 0.0, 1.0);
    return colour;
}
]]

local function try(fn)
  local ok, v = pcall(fn)
  return ok and v or false
end

local function compiles(src)
  local ok, sh = pcall(love.graphics.newShader, src)
  if ok and sh then pcall(sh.release, sh); return true end
  return false, tostring(sh)
end

function C.probe(force)
  if probed and not force then return probed end
  local g = love and love.graphics
  local p = { platform = C.platform(), probed = true }
  if not g then probed = p; return p end
  -- no window yet (nothing can be compiled): answer without caching, ask again later
  if g.isCreated and not try(g.isCreated) then return p end
  local function get(f, ...) local ok, v = pcall(f, ...); return ok and type(v) == "table" and v or {} end
  local sup, lim = get(g.getSupported), get(g.getSystemLimits)
  local cfR, tt = get(g.getCanvasFormats, true), get(g.getTextureTypes)
  local name = try(function() return (g.getRendererInfo()) end)
  p.renderer = try(function() return table.concat({ g.getRendererInfo() }, " ") end) or "?"
  p.es = name == "OpenGL ES"
  p.glsl3 = sup.glsl3 == true
  p.highp = sup.pixelshaderhighp ~= false -- desktop GL: always
  p.texturesize = lim.texturesize or 2048
  p.multicanvas = lim.multicanvas or 1
  p.msaa = lim.canvasmsaa or 0
  p.aniso = lim.anisotropy or 1
  p.rgba16f = cfR.rgba16f == true
  p.depth24 = cfR.depth24 == true
  p.depth32f = cfR.depth32f == true
  p.cube = tt.cube == true
  p.array = tt.array == true
  local okFD, why = compiles(C.FRAGDEPTH_SRC)
  p.fragDepth = okFD and true or false
  if not okFD then p.fragDepthWhy = (why or ""):match("ERROR:[^\n]*") or (why or ""):sub(1, 120) end
  probed = p
  return p
end

function C._set(p) probed = p end -- tests
function C.reset() probed = nil end

-- ---- verdicts (pure) -------------------------------------------------------------------------
-- NEXT-GEN needs: a float (16-bit) colour target, a readable depth texture, 2+ draw buffers
function C.verdictNextgen(p)
  p = p or {}
  if not (p.depth24 or p.depth32f) then return false, "NO READABLE DEPTH TEXTURES" end
  if (p.multicanvas or 1) < 2 then return false, "ONE DRAW BUFFER ONLY" end
  if not p.rgba16f then return true, "NO 16-BIT FLOAT TARGETS: 8-BIT COLOUR" end -- runs, without HDR
  return true
end

-- the settings the renderer reads, limited to the device (pure; returns a new table + the list of changes)
C.SHADOW_SIZES = { 4096, 2048, 1024, 512 }
function C.clamp(eff, p, winW, winH)
  local out, changed = {}, {}
  for k, v in pairs(eff or {}) do out[k] = v end
  p = p or {}
  if not p.texturesize then return out, changed end -- no graphics asked (plain Lua): as set
  local maxTex = p.texturesize
  if type(out.shadowRes) == "number" and out.shadowRes > maxTex then
    for _, s in ipairs(C.SHADOW_SIZES) do if s <= maxTex then out.shadowRes = s; break end end
    changed[#changed + 1] = "shadowRes"
  end
  if type(out.msaa) == "number" and out.msaa > (p.msaa or 0) then
    local m = 0
    for _, s in ipairs({ 8, 4, 2 }) do if s <= (p.msaa or 0) then m = s; break end end
    out.msaa = m
    changed[#changed + 1] = "msaa"
  end
  if type(out.anisotropy) == "number" and out.anisotropy > (p.aniso or 1) then out.anisotropy = math.max(1, p.aniso or 1); changed[#changed + 1] = "anisotropy" end
  -- a render target never bigger than the texture limit (a 4K window x RENDER SCALE on a 4096 GPU)
  if type(out.renderScale) == "number" and winW and winH and math.max(winW, winH) * out.renderScale > maxTex then
    out.renderScale = maxTex / math.max(winW, winH)
    changed[#changed + 1] = "renderScale"
  end
  if out.nextgen then
    local ok = C.verdictNextgen(p)
    if not ok then out.nextgen = false; changed[#changed + 1] = "nextgen" end
  end
  -- the parallax depth write needs gl_FragDepth in the variants' language
  if out.ngPomDepth ~= false and p.fragDepth == false then out.ngPomDepth = false; changed[#changed + 1] = "ngPomDepth" end
  if out.ngProbe and out.ngProbe ~= "off" and p.cube == false then out.ngProbe = "off"; changed[#changed + 1] = "ngProbe" end
  return out, changed
end

-- the device's limits as one line (OPTIONS note / logs)
function C.describe(p)
  p = p or C.probe()
  local t = {}
  t[#t + 1] = (p.platform or "?"):upper()
  t[#t + 1] = p.es and "OPENGL ES" or "OPENGL"
  t[#t + 1] = p.glsl3 and "GLSL 3" or "GLSL 1"
  t[#t + 1] = ("%d PX"):format(p.texturesize or 0)
  t[#t + 1] = ("%d TARGETS"):format(p.multicanvas or 1)
  t[#t + 1] = p.rgba16f and "FLOAT16" or "NO FLOAT16"
  if p.fragDepth == false then t[#t + 1] = "NO DEPTH WRITE" end
  return table.concat(t, ", ")
end

return C
