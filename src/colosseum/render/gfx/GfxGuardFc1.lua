-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- NEXT-GEN ON OPENGL ES: NO PASS MAY GREY THE SCREEN (fix-core 1, user report: Android, NEXT GEN on -> a grey layer
-- over the whole screen).
--
-- What the chain does (GfxPost): SSAO and SSR read the scene's NORMAL target (cleared to (0.5, 0.5, 0, 1) at the
-- frame start, written by the next-gen MODEL variants through love_Canvases[1]) and the readable depth; SSR mixes
-- the scene's average colour (the environment fallback, envAmount 0.55) wherever the normal target says
-- "reflective", and the composite writes the result over the whole scene. When the model variants do not compile
-- on the device (GfxCaps7: GLSL ES rejected a variant - gl_FragDepth was one such case; any other GLES compile
-- error falls back to the classic shader the same silent way), nothing writes the normal target: every pixel keeps
-- the clear value, SSAO / SSR see one flat "surface" over the whole frame and the composite lays the average colour
-- over everything - a grey veil, exactly the report. Mediump-only pixel shaders (no highp in fragment shaders,
-- getSupported().pixelshaderhighp = false) break the depth reconstruction the same way.
-- PLAYED here under OpenGL ES (LOVE_GRAPHICS_USE_OPENGLES=1: an ES 3.2 context, NVIDIA; fixcore1 runs gcfg1-15, fh
-- harness, Phenac): NEXT-GEN drew a black wedge over the lower right of the picture and black speckles (SSR) - not on
-- desktop GL with the same settings. Bisected pass by pass: SSR off took the speckles, every effect off kept the
-- wedge; the 16-bit float scene target (rgba16f + the readable depth texture as its depth attachment) is what draws
-- it: the same frame with an 8-bit scene target has no wedge and no speckles (SSR, SSAO, TAA, bloom all on). A
-- device whose ES driver cannot draw that pairing at all shows only the clear colour behind the composite: the grey
-- layer of the Android report.
--   * a frame whose model draws asked for the MRT variant and never got one (all failed to compile) runs no
--     normal-based pass (SSAO, SSR, their composite) - st.normal is dropped before GfxPost.run;
--   * on OpenGL ES without highp in pixel shaders, SSAO / SSR are off (they reconstruct positions from depth);
--   * once per session on OpenGL ES, the first next-gen frame's normal target is read back on a 4 x 4 grid: if no
--     sample left the clear value, nothing writes normals on this GPU -> the normal passes stay off for the session;
--   * on OpenGL ES the scene target is 8-bit (Gfx.caps().hdr = false: no rgba16f scene, no rgba16f motion target);
--     the look stays next-gen (lighting, maps, SSAO, SSR, TAA, bloom), only the HDR range above white is clipped;
--   * each switch-off is logged once (colosseum gfx guard: ...) and kept in M.off / Gfx.stats.errors.
-- Desktop GL with working variants is untouched.

local M = {}
M.ON = true
M.off = {}       -- reason -> true (the session's switch-offs)
M.stats = { framesNoMrt = 0, dropped = 0, checks = 0 }
M.CLEAR = { 0.5, 0.5, 0.0 }

local function note(why)
  if M.off[why] then return end
  M.off[why] = true
  print("colosseum gfx guard: " .. why)
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if okG and Gfx.stats and Gfx.stats.errors then Gfx.stats.errors["guard " .. why] = why end
end
M.note = note

local function caps7()
  local ok, C = pcall(require, "src.colosseum.render.gfx.GfxCaps7")
  return ok and C.probe and C.probe() or {}
end

-- pure: would this frame's normal-based passes be meaningful? (st fields set by the wrappers below)
function M.normalUsable(st, p)
  if not st then return false end
  if M.off.noNormals then return false end
  if (st.fc1MrtAsked or 0) > 0 and (st.fc1MrtGot or 0) == 0 then return false end
  p = p or {}
  if p.es and p.highp == false then return false end
  return true
end

-- pure: did any sample leave the clear value? samples = { {r, g, b}, ... }
function M.written(samples, eps)
  eps = eps or 0.02
  for _, c in ipairs(samples or {}) do
    if math.abs(c[1] - M.CLEAR[1]) > eps or math.abs(c[2] - M.CLEAR[2]) > eps or math.abs(c[3] - M.CLEAR[3]) > eps then return true end
  end
  return false
end

local function readBack(canvas)
  local ok, data = pcall(canvas.newImageData, canvas)
  if not (ok and data) then return nil end
  local w, h = data:getDimensions()
  local out = {}
  for j = 1, 4 do for i = 1, 4 do
    local x, y = math.floor((i - 0.5) * w / 4), math.floor((j - 0.5) * h / 4)
    local r, g, b = data:getPixel(math.min(w - 1, x), math.min(h - 1, y))
    out[#out + 1] = { r, g, b }
  end end
  pcall(data.release, data)
  return out
end

function M.install()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or type(Gfx) ~= "table" or Gfx._fc1Guard then return end
  Gfx._fc1Guard = true
  local oVariant = Gfx.variant
  Gfx.variant = function(bucket, mrt, st, ...)
    local v = oVariant(bucket, mrt, st, ...)
    local fr = Gfx.frame
    if M.ON and mrt and fr then
      fr.fc1MrtAsked = (fr.fc1MrtAsked or 0) + 1
      if v then fr.fc1MrtGot = (fr.fc1MrtGot or 0) + 1 end
    end
    return v
  end
  local oCaps = Gfx.caps
  Gfx.caps = function(...)
    local c = oCaps(...)
    if M.ON and type(c) == "table" and c.hdr and not c.fc1Es then
      local p = caps7()
      if p.es or (type(c.renderer) == "string" and c.renderer:find("OpenGL ES", 1, true)) then
        c.fc1Es, c.hdr = true, false
        note("OpenGL ES: the next-gen scene target stays 8-bit (rgba16f + the depth texture drew a black wedge / grey)")
      end
    end
    return c
  end
  local P = require("src.colosseum.render.gfx.GfxPost")
  local oRun = P.run
  P.run = function(st, ...)
    if M.ON and st and st.ng and st.normal then
      local p = caps7()
      if (st.fc1MrtAsked or 0) > 0 and (st.fc1MrtGot or 0) == 0 then
        M.stats.framesNoMrt = M.stats.framesNoMrt + 1
        note("the next-gen model shaders did not compile here: SSAO / SSR off (the normal target is never written)")
      end
      if p.es and p.highp == false then note("OpenGL ES without highp in pixel shaders: SSAO / SSR off") end
      if p.es and not M.checked and (st.fc1MrtGot or 0) > 0 then
        M.checked = true
        M.stats.checks = M.stats.checks + 1
        local s = readBack(st.normal)
        if s and not M.written(s) then note("nothing wrote the normal target on this GPU: SSAO / SSR off for the session"); M.off.noNormals = true end
      end
      if not M.normalUsable(st, p) then
        st.normal = nil
        M.stats.dropped = M.stats.dropped + 1
      end
    end
    return oRun(st, ...)
  end
end

return M
