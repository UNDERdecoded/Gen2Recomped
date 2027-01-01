-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE POST-PROCESSING CHAIN of the Colosseum graphics settings (graphics
-- round 1): run on the scene canvas at the 3D resolution, written back into
-- it, so the screen's own blit (Field / BattleApp draw3d) shows the result.
--
--   next-gen only (needs the depth texture + the normal target):
--     SSAO (half res, 8 / 16 samples, two depth-aware blur passes)
--     SSR  (half res, 24 / 40 ray-march steps + 4 refinement steps)
--     composite (scene x AO, reflections mixed by reflectivity x Fresnel),
--     depth of field in script scenes (half-res blur mixed by depth)
--   any preset:
--     bloom (bright pass + dual-filter pyramid, 4 levels), tone map + grade
--     (with the bloom), FXAA, sharpen / copy back.
--
-- Times per pass go to M.times (CPU submit time; with Gfx.profile the GPU is
-- waited on after each pass, so they are real GPU+CPU milliseconds).

local Sh = require("src.colosseum.render.gfx.GfxShaders")
local GM = require("src.colosseum.render.gfx.GfxMath")

local M = {}
M.times = {}
M.errors = {}

local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local src = Sh[name]
    -- the round-2 passes that loop over arrays / index levels read best as GLSL 3
    if (name == "SSR2" or name == "EASU") and love.graphics.getSupported and love.graphics.getSupported().glsl3 then
      src = "#pragma language glsl3\n" .. src
    end
    local ok, made = pcall(love.graphics.newShader, src)
    if not ok then M.errors[name] = tostring(made); print("colosseum gfx shader " .. name .. ": " .. tostring(made)) end
    s = ok and made or false
    shaders[name] = s
  end
  return s or nil
end
M.shader = shader

-- canvases keyed by name; remade when the size / format changes
local pool = {}
local function canvas(name, w, h, fmt)
  local c = pool[name]
  if c and c.w == w and c.h == h and c.fmt == fmt then return c.c end
  if c then c.c:release() end
  local ok, made = pcall(love.graphics.newCanvas, w, h, { format = fmt, dpiscale = 1 })
  if not ok then
    ok, made = pcall(love.graphics.newCanvas, w, h, { dpiscale = 1 })
    fmt = "normal"
  end
  made:setFilter("linear", "linear")
  made:setWrap("clamp", "clamp")
  pool[name] = { c = made, w = w, h = h, fmt = fmt }
  return made
end

function M.release()
  for _, c in pairs(pool) do pcall(c.c.release, c.c) end
  pool = {}
end

function M.memory()
  local b = 0
  for _, c in pairs(pool) do
    local per = (c.fmt == "rgba16f") and 8 or 4
    b = b + c.w * c.h * per
  end
  return b
end

local profileSync
local function sync(on)
  if not on then return end
  if profileSync == nil then
    profileSync = false
    pcall(function()
      local ffi = require("ffi")
      pcall(ffi.cdef, "void *SDL_GL_GetProcAddress(const char *proc);")
      local sdl = ffi.load("SDL2")
      local p = sdl.SDL_GL_GetProcAddress("glFinish")
      if p ~= nil then profileSync = ffi.cast("void (*)(void)", p) end
    end)
  end
  if love.graphics.flushBatch then love.graphics.flushBatch() end
  if profileSync then profileSync() end
end
M.sync = sync

local D60 = require("src.colosseum.render.gfx.GfxDroid60") -- droid60
local keepOld = false -- droid60: this pass blends onto the target (the bloom's way up)
local tileGpu -- droid60: phones only
local function pass(target, sh, src, sends)
  local g = love.graphics
  g.setCanvas(target)
  if D60.DISCARD and not keepOld then -- droid60: every pixel is written below: a tile GPU need not load the old ones
    if tileGpu == nil then tileGpu = require("src.colosseum.render.gfx.Gfx").caps().phone == true end
    -- tilegarbage1 (user's screenshot, Android, Adventure Red with Colosseum's battle UI: blocks of black / green noise in
    -- the 3D picture): this was g.discard, which leaves the target UNDEFINED; some phone drivers then show leftover tile
    -- memory although every pixel is drawn. A clear spares the tile reload just the same and leaves nothing undefined.
    if tileGpu then g.clear(0, 0, 0, 1, false, false) end
  end
  g.setShader(sh)
  if sends then for k, v in pairs(sends) do if not sh:hasUniform(k) then -- optimised out: skip
    elseif type(v) == "table" and v.rows then sh:send(k, "row", v.rows) elseif type(v) == "table" and v.array then sh:send(k, unpack(v)) else sh:send(k, v) end end end
  local tw, th = target:getDimensions()
  local sw, shh = src:getDimensions()
  g.draw(src, 0, 0, 0, tw / sw, th / shh)
end

local KERNEL
local function kernel() if not KERNEL then KERNEL = Sh.kernel(16); KERNEL.array = true end return KERNEL end

-- st: the frame (Gfx): scene, depth, normal, proj, invProj, eff, owner, dofFocus
-- returns true when the scene canvas was rewritten
function M.run(st)
  keepOld = false -- droid60 (an error inside the bloom's way up must not leave it on)
  local g = love.graphics
  g.push("all")
  local ok, r = pcall(M._run, st)
  g.pop()
  if not ok then error(r, 0) end
  return r
end

function M._run(st)
  local g = love.graphics
  local eff = st.eff
  local scene = st.scene
  local W, H = scene:getDimensions()
  local hw, hh = math.max(8, math.floor(W / 2)), math.max(8, math.floor(H / 2))
  local hdrFmt = st.hdr and "rgba16f" or "normal"
  local ng = st.ng
  local ao = ng and eff.ngSsao ~= "off" and st.depth and st.normal
  local ssr = ng and eff.ngSsr ~= "off" and st.depth and st.normal
  local dof = ng and eff.ngDof and st.depth and st.dofFocus
  local bloom = eff.bloom
  local tone = eff.tonemap ~= "off" or eff.grade or bloom or st.hdr
  local fxaa = eff.fxaa
  local sharp = (eff.sharpen or 0) > 0 or (eff.upscale == "sharpen" and st.scale < 0.999)
  local taa = ng and eff.ngAa == "taa" and st.depth and st.jitter
  if not (ao or ssr or dof or tone or fxaa or sharp or taa) then return false end
  local prof = st.profile
  local t = love.timer.getTime
  local times = M.times
  for k in pairs(times) do times[k] = nil end
  local mark = t()
  local function done(name)
    sync(prof)
    local now = t()
    times[name] = (times[name] or 0) + (now - mark) * 1000
    mark = now
  end
  g.setBlendMode("replace", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.setDepthMode()
  g.origin()
  sync(prof)
  mark = t()
  local cur = scene
  local proj = st.proj and { rows = GM.rows(st.proj) }
  local invProj = st.invProj and { rows = GM.rows(st.invProj) }
  -- 1. SSAO
  local aoTex
  if ao and proj then
    local sh, bl = shader("SSAO"), shader("AO_BLUR")
    if sh and bl then
      local a1 = canvas("ao1", hw, hh, "normal")
      local a2 = canvas("ao2", hw, hh, "normal")
      local high = eff.ngSsao == "high"
      pass(a1, sh, st.normal, { depthTex = st.depth, normalTex = st.normal, kernel = kernel(), count = high and 16 or 8,
        radius = st.aoRadius or 6, intensity = high and 1.15 or 1.0, fullSize = { hw, hh }, proj = proj, invProj = invProj })
      pass(a2, bl, a1, { depthTex = st.depth, dir = { 1 / hw, 0 }, invProj = invProj })
      pass(a1, bl, a2, { depthTex = st.depth, dir = { 0, 1 / hh }, invProj = invProj })
      aoTex = a1
    end
    done("ssao")
  end
  -- the environment probe (graphics round 2): the scene blurred down to
  -- 40 x 23 (SSR's fallback) and on to one texel (its average: SCENE AMBIENT)
  local envTex, avgTex
  if (ssr or (ao and eff.ngAmbient)) and ng then
    local dn, b9 = shader("DOWN"), shader("BLUR9")
    if dn and b9 then
      local src = scene
      local sizes = { { 160, 90 }, { 40, 23 } }
      for i, sz in ipairs(sizes) do
        local c = canvas("env" .. i, sz[1], sz[2], hdrFmt)
        pass(c, dn, src, { hp = { 0.5 / sz[1], 0.5 / sz[2] } })
        src = c
      end
      local e3 = canvas("env3", 40, 23, hdrFmt)
      pass(e3, b9, src, { dir = { 1 / 40, 0 } })
      pass(src, b9, e3, { dir = { 0, 1 / 23 } })
      envTex = src
      local a1 = canvas("avg1", 6, 4, hdrFmt)
      pass(a1, dn, envTex, { hp = { 2 / 40, 2 / 23 } })
      local a2 = canvas("avg2", 1, 1, hdrFmt)
      pass(a2, dn, a1, { hp = { 1.5 / 6, 1 / 4 } })
      avgTex = a2
    end
    done("env")
  end
  -- 2. SSR (Hi-Z pyramid at HIGH)
  local ssrTex
  if ssr and proj then
    local sh = shader("SSR2") or shader("SSR")
    if sh then
      local high = eff.ngSsr == "high"
      local hiz = {}
      if high then
        local h0, hd = shader("HIZ0"), shader("HIZ_DOWN")
        local fmt = M.floatFmt()
        if h0 and hd and fmt then
          local w0, h0h = hw, hh
          hiz[1] = canvas("hiz0", w0, h0h, fmt)
          pass(hiz[1], h0, st.normal, { depthTex = st.depth, srcPx = { 1 / W, 1 / H }, invProj = invProj })
          for i = 2, 5 do
            w0, h0h = math.max(1, math.floor(w0 / 2)), math.max(1, math.floor(h0h / 2))
            hiz[i] = canvas("hiz" .. (i - 1), w0, h0h, fmt)
            local sw, shh = hiz[i - 1]:getDimensions()
            pass(hiz[i], hd, hiz[i - 1], { srcPx = { 1 / sw, 1 / shh } })
          end
          for i = 1, 5 do pcall(hiz[i].setFilter, hiz[i], "nearest", "nearest") end
        end
      end
      local r1 = canvas("ssr", hw, hh, hdrFmt)
      local dummy = envTex or st.normal
      pass(r1, sh, st.normal, { depthTex = st.depth, normalTex = st.normal, sceneTex = scene, steps = high and 48 or 24,
        maxDist = st.ssrDist or (high and 420 or 260), thickness = st.ssrThick or 6, fullSize = { hw, hh }, proj = proj,
        invProj = invProj, envTex = dummy, envAmount = envTex and 0.55 or 0, useHiz = hiz[5] and 1 or 0,
        hiz0 = hiz[1] or dummy, hiz1 = hiz[2] or dummy, hiz2 = hiz[3] or dummy, hiz3 = hiz[4] or dummy, hiz4 = hiz[5] or dummy })
      ssrTex = r1
      st.hizTex = hiz[1]
    end
    done("ssr")
  end
  -- 3. depth of field blur (half res)
  local blurTex
  if dof then
    local b9 = shader("BLUR9")
    if b9 then
      local d1 = canvas("dof1", hw, hh, hdrFmt)
      local d2 = canvas("dof2", hw, hh, hdrFmt)
      pass(d1, b9, scene, { dir = { 1 / hw, 0 } })
      pass(d2, b9, d1, { dir = { 0, 1 / hh } })
      blurTex = d2
    end
    done("dof")
  end
  -- debugging views (Gfx.debugView): a buffer straight into the scene
  local dv = st.debugView
  if dv then
    local src = (dv == "ao" and aoTex) or (dv == "ssr" and ssrTex) or (dv == "normal" and st.normal) or (dv == "shadow" and st.shadowTex)
      or (dv == "env" and envTex) or (dv == "vel" and st.vel) or (dv == "spot" and st.spot and st.spot.tex)
      or (dv == "aux" and st.aux) or nil
    if src then
      g.setShader()
      g.setCanvas(scene)
      g.clear(0, 0, 0, 1)
      local sw, shh = src:getDimensions()
      g.draw(src, 0, 0, 0, W / sw, H / shh)
      return true
    end
  end
  -- 4. composite
  if aoTex or ssrTex or blurTex or st.aux then
    local sh = shader("COMPOSITE2") or shader("COMPOSITE")
    if sh then
      local c1 = canvas("comp", W, H, hdrFmt)
      local dummy = aoTex or ssrTex or blurTex or st.aux
      pass(c1, sh, scene, { aoTex = aoTex or dummy, ssrTex = ssrTex or dummy, blurTex = blurTex or dummy,
        depthTex = st.depth or dummy, aoOn = aoTex and 1 or 0, ssrOn = ssrTex and 1 or 0, dofOn = blurTex and 1 or 0,
        envTex = avgTex or dummy, ambOn = (avgTex and eff.ngAmbient) and 1 or 0,
        auxTex = st.aux or dummy, auxOn = st.aux and 1 or 0, -- round 5: material AO (min with SSAO)
        focusZ = -1, focusRange = 1.2, invProj = invProj or { rows = GM.rows(GM.inverse(GM.perspective(1, 1, 2, 4000))) } })
      cur = c1
    end
    done("composite")
  end
  -- 4b. TAA (next-gen, ANTI-ALIASING = TAA): before the bloom, in HDR
  if ng and eff.ngAa == "taa" and st.depth and st.jitter then
    local sh = shader("TAA")
    if sh then
      M.taaFlip = not M.taaFlip
      local outC = canvas(M.taaFlip and "taaA" or "taaB", W, H, hdrFmt)
      local hist = pool[M.taaFlip and "taaB" or "taaA"]
      local okH = hist and hist.w == W and hist.h == H and M.taaPrev and st.vp and st.invVp
      local reproj = okH and GM.mul4(M.taaPrev, st.invVp) or GM.ortho(-1, 1, -1, 1, -1, 1)
      if okH and M.cut(M.taaPrev, st.vp) then okH = false end
      pass(outC, sh, cur, { histTex = okH and hist.c or cur, depthTex = st.depth, reproj = { rows = GM.rows(reproj) },
        px = { 1 / W, 1 / H }, blend = 0.88, valid = okH and 1 or 0,
        velTex = st.vel or cur, useVel = st.vel and 1 or 0 }) -- round 3: the characters' motion vectors
      cur = outC
      M.taaPrev = st.vp
    end
    done("taa")
  else
    M.taaPrev = nil
  end
  -- 4c. HIGHLIGHT GUARD (graphics round 4, next-gen): the share of the
  -- picture past white, measured on a 32 x 18 copy, lowers the exposure a
  -- little (down to 0.7) over about a second - never raises it
  local guardTex
  local expo = ng and (eff.ngExposure or 1) or 1
  if ng and tone and eff.ngClipGuard then
    local dn, ad = shader("DOWN"), shader("ADAPT")
    if dn and ad then
      local s1 = canvas("guard0", 32, 18, hdrFmt)
      pass(s1, dn, cur, { hp = { 0.25 / 32, 0.25 / 18 } })
      M.guardFlip = not M.guardFlip
      local outC = canvas(M.guardFlip and "guardA" or "guardB", 1, 1, hdrFmt)
      local prev = pool[M.guardFlip and "guardB" or "guardA"]
      local dt = math.max(0, math.min(0.25, st.dt or (1 / 60)))
      pass(outC, ad, s1, { prevTex = (prev and M.guardValid) and prev.c or s1, valid = (prev and M.guardValid) and 1 or 0,
        exposure = expo, rate = 1 - math.exp(-dt / require("src.colosseum.render.gfx.GfxTone").GUARD.TAU), grid = { 32, 18 } })
      M.guardValid = true
      guardTex = outC
      M.guardTex = outC -- (harnesses read the factor back)
    end
    done("guard")
  else
    M.guardValid = false
  end
  -- 5. bloom pyramid
  local bloomTex
  if bloom then
    local br, dn, up = shader("BRIGHT"), shader("DOWN"), shader("UP")
    if br and dn and up then
      local levels = {}
      local lw, lh = hw, hh
      local l0 = canvas("bl0", lw, lh, hdrFmt)
      -- round 9: BLOOM = HIGHLIGHTS: only what is brighter than the game's white
      -- blooms (a white stadium floor no longer lifts the whole picture)
      local hl = eff.bloomMode ~= "r1"
      pass(l0, br, cur, { threshold = hl and (st.hdr and 1.05 or 0.96) or (st.hdr and 0.9 or 0.78), knee = hl and 0.08 or 0.25 })
      levels[1] = l0
      for i = 2, 5 do
        lw, lh = math.max(4, math.floor(lw / 2)), math.max(4, math.floor(lh / 2))
        local c = canvas("bl" .. (i - 1), lw, lh, hdrFmt)
        local src = levels[i - 1]
        local sw, shh = src:getDimensions()
        pass(c, dn, src, { hp = { 0.5 / sw, 0.5 / shh } })
        levels[i] = c
      end
      g.setBlendMode("add", "premultiplied")
      keepOld = true -- droid60
      for i = #levels, 2, -1 do
        local src = levels[i]
        local sw, shh = src:getDimensions()
        pass(levels[i - 1], up, src, { hp = { 0.5 / sw, 0.5 / shh }, gain = 1.0 })
      end
      keepOld = false -- droid60
      g.setBlendMode("replace", "premultiplied")
      bloomTex = levels[1]
    end
    done("bloom")
  end
  -- droid60: nothing to sharpen and the picture is not in the scene canvas already: the last pass writes the scene
  -- canvas itself (was: into a picture of its own, then a full-screen copy)
  local direct = D60.POST and (fxaa or tone) and not sharp
  -- 6. tone map + grade (+ bloom) -> LDR
  if tone then
    local sh = shader("TONEMAP")
    if sh then
      local mode = eff.tonemap == "aces" and 2 or (eff.tonemap == "neutral" and 1 or 0)
      local mg, ms = require("src.colosseum.render.gfx.GfxMood10").uniforms(eff, st.roomName) -- round 10: AREA MOOD
      local l1 = (direct and not fxaa and cur ~= scene) and scene or canvas("ldr1", W, H, "normal") -- droid60: direct
      pass(l1, sh, cur, { bloomTex = bloomTex or cur, bloomOn = bloomTex and 1 or 0, bloomGain = st.hdr and 0.32 or 0.22,
        exposure = expo, mode = mode, grade = eff.grade and 1 or 0, fullSize = { W, H },
        guardTex = guardTex or cur, guardOn = guardTex and 1 or 0,
        moodGain = mg, moodSat = ms })
      cur = l1
    end
    done("tonemap")
  end
  -- 7. FXAA
  if fxaa then
    local sh = shader("FXAA")
    if sh then
      local l2 = (direct and cur ~= scene) and scene or canvas((pool.ldr1 and cur == pool.ldr1.c) and "ldr2" or "ldr1", W, H, "normal")
      pass(l2, sh, cur, { px = { 1 / W, 1 / H } })
      cur = l2
    end
    done("fxaa")
  end
  -- 8. back into the scene canvas (sharpened or copied)
  if cur ~= scene then
    local sh = shader("SHARPEN")
    local amount = math.max(eff.sharpen or 0, (eff.upscale == "sharpen" and st.scale < 0.999) and 0.5 or 0)
    if sh then
      pass(scene, sh, cur, { px = { 1 / W, 1 / H }, amount = amount })
    else
      g.setShader()
      g.setCanvas(scene)
      g.draw(cur)
    end
  elseif sharp then
    local sh = shader("SHARPEN")
    if sh then
      local l2 = canvas("ldr2", W, H, "normal")
      g.setShader()
      g.setCanvas(l2)
      g.draw(scene)
      pass(scene, sh, l2, { px = { 1 / W, 1 / H }, amount = math.max(eff.sharpen or 0, 0.5) })
    end
  end
  done("output")
  return true
end

-- a float format for the depth pyramid (r32f / r16f / rg16f), or nil
function M.floatFmt()
  if M._ff == nil then
    M._ff = false
    local ok, f = pcall(love.graphics.getCanvasFormats, true)
    if ok and f then
      for _, k in ipairs({ "r32f", "r16f", "rg16f", "rgba16f" }) do if f[k] then M._ff = k; break end end
    end
  end
  return M._ff or nil
end

-- a camera cut between two view-projections (TAA history thrown away)
function M.cut(a, b)
  local d = 0
  for i = 1, 16 do d = math.max(d, math.abs((a[i] or 0) - (b[i] or 0)) / (math.abs(b[i] or 0) + 1)) end
  return d > 0.25
end

-- EDGE-ADAPTIVE upscale of the scene canvas at its blit (Gfx.armUpscale):
-- realDraw(obj, x, y, r, sx, sy, ...) is love.graphics.draw. True when drawn.
function M.upscale(src, realDraw, x, y, r, sx, sy, ...)
  sx = sx or 1
  sy = sy or sx
  local sw, shh = src:getDimensions()
  local tw, th = math.floor(sw * sx + 0.5), math.floor(shh * sy + 0.5)
  if tw <= sw or th <= shh or tw > 8192 or th > 8192 then return false end
  local easu, rcas = shader("EASU"), shader("RCAS")
  if not (easu and rcas) then return false end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local u1 = canvas("up1", tw, th, "normal")
  local u2 = canvas("up2", tw, th, "normal")
  g.push("all")
  g.origin()
  g.setBlendMode("replace", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.setDepthMode()
  pcall(src.setFilter, src, "nearest", "nearest")
  pass(u1, easu, src, { srcSize = { sw, shh } })
  pcall(src.setFilter, src, "linear", "linear")
  pass(u2, rcas, u1, { px = { 1 / tw, 1 / th }, sharp = 0.5 })
  g.pop()
  realDraw(u2, x or 0, y or 0, r or 0, (sw * sx) / tw, (shh * sy) / th)
  M.times.upscale = (love.timer.getTime() - t0) * 1000
  return true
end

return M
