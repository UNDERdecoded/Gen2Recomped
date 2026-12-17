-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHAT THIS DEVICE CAN RUN (texture round 6: "ENHANCING TEXTURES on ANDROID
-- turns EVERYTHING BLACK").
--
-- The cause: phones run LOVE highdpi (conf.lua: Android always does), and a
-- canvas made without a dpiscale takes the screen's DPI scale (2 - 3.5 on a
-- phone, 1 on this desktop). The enhancer's own canvases (TexEnhance's passes,
-- the network's arrays + output, the 2x halving, the 8-bit readback) named no
-- dpiscale, so on a phone each was DPI times bigger in pixels than in units,
-- while the shaders mix pixel coordinates with sizes in units: the result sat
-- in the top-left 1 / DPI^2 of a DPI-times-too-big image, the rest of it black
-- (0, 0, 0, 1). Every enhanced albedo was ~97 % black and the models showed
-- black. Every canvas now says dpiscale = 1 (as the rest of the port does).
--
-- This module keeps a device from ever showing that again:
--   * C.check(): the static needs (GLSL 3 / GLES 3, array textures, 16-bit
--     float render targets, 32-bit float images, 4 draw buffers, texture size);
--   * C.selfTest(settings): one small invented texture through the very path a
--     run uses (pre-process, network, edge scaler, maps), its result checked
--     (size, mean colour, no black, maps' sizes); run before every job / room
--     preview, cached for the session. A device that fails gets ENHANCED
--     TEXTURES switched off with the reason (C.markUnsupported), the originals
--     stay, and the screens say why;
--   * C.entryOk(e): an index entry whose albedo / maps are not the size the
--     plan says (what the bug above wrote: w x scale x DPI) is never loaded and
--     a run redoes it - so a store made by the old code heals itself;
--   * C.glsl3(src): the shader source for this context. On OpenGL ES the pixel
--     stage defaults to mediump (LOVE's header) - fp16 on Mali / Adreno - and
--     lowp samplers: the enhancer's index maths (texel addresses up to 4096,
--     weight columns of the network, 1e-4 epsilons) runs highp instead
--     (GLES 3 requires highp in fragment shaders). Desktop GL: the source is
--     left exactly as it was;
--   * C.statsFormat(): GLES has no rgba32f render targets (NVIDIA's ES context
--     neither): TexEdge5's statistics canvas falls back to rgba16f.
--
-- Pure helpers (esSource, entryOk, badEntries, verdict, unsupportedNow) work
-- without LOVE, for the tests.

local C = {}

C.VERSION = 6 -- a device marked unsupported by an older version is tested again

-- ---- the shader source ------------------------------------------------------------------------------
C.HIGHP = "precision highp float;\nprecision highp int;\nprecision highp sampler2D;\nprecision highp sampler2DArray;\n"

-- src (a LOVE pixel shader) -> the GLES source: highp defaults after the pragma; the
-- effect() definition keeps the precisions of LOVE's own prototype (mediump colour / uv /
-- screen, lowp Image - declarations must match) and reads uv / screen again in highp from
-- LOVE's highp varying and gl_FragCoord. Returns src, number of effect() rewrites. (pure)
function C.esSource(src)
  if type(src) ~= "string" then return src, 0 end
  if not src:find("^%s*#pragma language") then src = "#pragma language glsl3\n" .. src end
  local first, rest = src:match("^(%s*#pragma language[^\n]*\n)(.*)$")
  if not first then first, rest = src .. "\n", "" end
  rest = "#ifdef GL_ES\n" .. C.HIGHP .. "#endif\n" .. rest
  local n
  rest, n = rest:gsub("vec4%s+effect%s*%(%s*vec4%s+([%w_]+)%s*,%s*Image%s+([%w_]+)%s*,%s*vec2%s+([%w_]+)%s*,%s*vec2%s+([%w_]+)%s*%)%s*{",
    function(c, t, uv, sc)
      return ("mediump vec4 effect(mediump vec4 %s, lowp Image %s, mediump vec2 %s_m, mediump vec2 %s_m)\n{\n"
        .. "    highp vec2 %s = VaryingTexCoord.st;\n    highp vec2 %s = love_PixelCoord;\n"):format(c, t, uv, sc, uv, sc)
    end, 1)
  return first .. rest, n
end

local es = nil
function C.isES()
  if es == nil then
    local ok, name = pcall(function() return (love.graphics.getRendererInfo()) end)
    es = ok and name == "OpenGL ES" or false
  end
  return es
end
function C._setES(v) es = v end -- tests

-- the source a tex module compiles (desktop: just the GLSL 3 pragma, as before)
function C.glsl3(src)
  if not src:find("#pragma language", 1, true) then src = "#pragma language glsl3\n" .. src end
  if C.isES() then src = C.esSource(src) end
  return src
end

-- ---- formats -----------------------------------------------------------------------------------
function C.statsFormat()
  local ok, f = pcall(function() return love.graphics.getCanvasFormats() end)
  if ok and type(f) == "table" and f.rgba32f then return "rgba32f" end
  return "rgba16f"
end

-- ---- the static check --------------------------------------------------------------------------
-- caps: { glsl3, array, rgba16f, rgba32f, multicanvas, texturesize } -> ok, why (pure)
function C.verdict(caps)
  caps = caps or {}
  if not caps.glsl3 then return false, "NEEDS OPENGL ES 3 / GLSL 3" end
  if not caps.array then return false, "NO ARRAY TEXTURES" end
  if not caps.rgba16f then return false, "NO 16-BIT FLOAT RENDER TARGETS" end
  if not caps.rgba32f then return false, "NO 32-BIT FLOAT TEXTURES" end
  if (caps.multicanvas or 0) < 4 then return false, "FEWER THAN 4 DRAW BUFFERS" end
  if (caps.texturesize or 0) < 1024 then return false, "TEXTURE SIZE LIMIT UNDER 1024" end
  return true
end

function C.caps()
  local g = love.graphics
  local function get(f, ...) local ok, v = pcall(f, ...); return ok and type(v) == "table" and v or {} end
  local sup, tt, cf, imf, lim = get(g.getSupported), get(g.getTextureTypes), get(g.getCanvasFormats), get(g.getImageFormats), get(g.getSystemLimits)
  return { glsl3 = sup.glsl3 == true, array = tt.array == true, rgba16f = cf.rgba16f == true, rgba32f = imf.rgba32f == true,
    multicanvas = lim.multicanvas, texturesize = lim.texturesize, es = C.isES() }
end

function C.check()
  if not (love and love.graphics) then return false, "NO GRAPHICS" end
  local caps = C.caps()
  local ok, why = C.verdict(caps)
  if ok then
    -- the enhanced side limit follows the device (phones: often 4096; the enhancer's own cap is 2048)
    local TE = package.loaded["src.colosseum.tex.TexEnhance"]
    if TE and caps.texturesize and TE.MAX_SIDE > caps.texturesize then TE.MAX_SIDE = caps.texturesize end
  end
  return ok, why, caps
end

-- ---- store entries -----------------------------------------------------------------------------
-- an index entry that may be loaded / kept by a run: its albedo (and maps) are the size the plan
-- says (pure; entries without sizes - older or partial - are kept as they were)
function C.entryOk(e)
  if type(e) ~= "table" then return false end
  local w, h, s = tonumber(e.w), tonumber(e.h), tonumber(e.scale)
  if not (w and h and s) then return true end
  if e.ow and (e.ow ~= w * s or e.oh ~= h * s) then return false end
  local ms = s == 4 and 2 or s
  if e.mw and (e.mw ~= w * ms or e.mh ~= h * ms) then return false end
  return true
end

function C.badEntries(idx)
  local n = 0
  for _, e in pairs(type(idx) == "table" and type(idx.entries) == "table" and idx.entries or {}) do
    if not C.entryOk(e) then n = n + 1 end
  end
  return n
end

-- ---- unsupported devices -------------------------------------------------------------------------
-- the settings' mark ("<version>|why"): the reason, while it was set by this version (pure)
function C.unsupportedNow(mark)
  if type(mark) ~= "string" then return nil end
  local v, why = mark:match("^(%d+)|(.*)$")
  if tonumber(v) ~= C.VERSION then return nil end
  return why ~= "" and why or "UNKNOWN"
end

local function Store() return require("src.colosseum.tex.TexEnhanceStore") end

function C.markUnsupported(why)
  why = tostring(why or "UNKNOWN"):gsub("[\r\n]+", " "):sub(1, 150)
  local S = Store()
  S.set("unsupported", C.VERSION .. "|" .. why)
  S.set("enabled", false)
  local TE = package.loaded["src.colosseum.tex.TexEnhance"]
  if TE and TE.forgetLoaded then pcall(TE.forgetLoaded) end
  return why
end

function C.clearUnsupported()
  local S = Store()
  if S.settings().unsupported ~= nil then S.set("unsupported", nil) end
end

function C.unsupported() return C.unsupportedNow(Store().settings().unsupported) end

-- ---- the self-test -------------------------------------------------------------------------------
C.SELF_W = 32
C.tested = {}

-- the invented source: soft colour ramps, a hard bar and a diagonal edge, nothing near black
function C.selfImage(W)
  W = W or C.SELF_W
  local id = love.image.newImageData(W, W, "rgba8")
  id:mapPixel(function(x, y)
    local r, g, b = 0.35 + 0.4 * x / W, 0.3 + 0.35 * y / W, 0.55
    if x >= W * 0.4 and x < W * 0.55 then r, g, b = 0.85, 0.8, 0.3 end
    if x + y > W * 1.3 then r, g, b = r * 0.7, g * 0.7 + 0.1, 0.75 end
    return r, g, b, 1
  end)
  return id
end

-- mean rgb + share of near-black texels of an ImageData (every `step` texels)
function C.imageStats(id, step)
  step = step or 1
  local w, h = id:getDimensions()
  local s, n, dark = 0, 0, 0
  for y = 0, h - 1, step do
    for x = 0, w - 1, step do
      local r, g, b = id:getPixel(x, y)
      s = s + r + g + b
      n = n + 1
      if r < 0.05 and g < 0.05 and b < 0.05 then dark = dark + 1 end
    end
  end
  return s / math.max(1, 3 * n), dark / math.max(1, n)
end

-- the measurements of a self-test run -> ok, why (pure; the numbers come from selfTest)
-- m: { W, scale, mapScale, ow, oh, mean, srcMean, dark, mw, mh, nz }
C.MEAN_TOL = 0.08
C.DARK_MAX = 0.02
function C.judge(m)
  if m.ow ~= m.W * m.scale or m.oh ~= m.W * m.scale then
    return false, ("WRONG RESULT SIZE %dx%d (WANTED %d)"):format(m.ow or 0, m.oh or 0, m.W * m.scale)
  end
  if (m.dark or 1) > C.DARK_MAX then return false, ("RESULT %d%% BLACK"):format(math.floor((m.dark or 1) * 100 + 0.5)) end
  if math.abs((m.mean or 0) - (m.srcMean or 0)) > C.MEAN_TOL then
    return false, ("RESULT COLOUR OFF (MEAN %.2f, SOURCE %.2f)"):format(m.mean or 0, m.srcMean or 0)
  end
  if m.mw then
    if m.mw ~= m.W * m.mapScale or m.mh ~= m.W * m.mapScale then return false, "WRONG MAP SIZE" end
    if (m.nz or 0) < 0.55 then return false, "NORMAL MAP BROKEN" end
  end
  return true
end

-- settings: the run's (effective) settings; returns ok, why, measurements (cached per settings)
function C.selfTest(settings, netOpts)
  local TE = require("src.colosseum.tex.TexEnhance")
  settings = settings or Store().settings()
  local key = table.concat({ tostring(settings.scale), tostring(settings.edge), tostring(settings.crisp), tostring(settings.grain),
    tostring(settings.pbr), tostring(settings.delight), tostring(netOpts and netOpts.tile) }, "|")
  local hit = C.tested[key]
  if hit then return hit.ok, hit.why, hit.m end
  local t0 = love.timer.getTime()
  local ok, why, caps = C.check()
  local m = { caps = caps }
  if ok then
    local src = C.selfImage(C.SELF_W)
    local W = C.SELF_W
    local p = TE.plan({ w = W, h = W, f = "CMPR" }, nil, "opaque", settings)
    p.hash = "selftest"
    local okE, out = pcall(TE.enhanceOne, src, p, { tile = netOpts and netOpts.tile })
    if not okE or type(out) ~= "table" or not out.albedo then
      ok, why = false, "THE ENHANCER FAILED: " .. tostring(okE and "no result" or out):gsub("^.-:%d+: ", ""):sub(1, 100)
    else
      m.W, m.scale, m.mapScale = W, p.scale, p.mapScale
      m.ow, m.oh = out.albedo:getDimensions()
      m.srcMean = C.imageStats(src)
      m.mean, m.dark = C.imageStats(out.albedo, 2)
      if out.normal then
        m.mw, m.mh = out.normal:getDimensions()
        local s, n = 0, 0
        for y = 0, m.mh - 1, 4 do for x = 0, m.mw - 1, 4 do local _, _, b = out.normal:getPixel(x, y); s = s + b; n = n + 1 end end
        m.nz = s / math.max(1, n)
      end
      for _, k in ipairs({ "albedo", "normal", "orm", "matid" }) do if out[k] then pcall(out[k].release, out[k]) end end
      ok, why = C.judge(m)
    end
    src:release()
  end
  m.seconds = love.timer.getTime() - t0
  C.tested[key] = { ok = ok, why = why, m = m }
  C.last = C.tested[key]
  return ok, why, m
end

return C
