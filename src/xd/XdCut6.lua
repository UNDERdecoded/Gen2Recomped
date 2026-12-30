-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-6 (-- xdcut6): THE CAMERA NATIVES 33.18 / 33.52 / 33.53 / 33.55 / 33.59 (+ 33.54 / 33.56's ease).
-- Installed from XdCut1.install after XdCut5. Env XDCUT6=0 = all off (as before: 33.18/52/53/55/59 unmodelled, 33.54 /
-- 33.56 = 33.36 / 33.38 without their ease); per part XDCUT6RAMP / XDCUT6FOV / XDCUT6GET / XDCUT6FOLLOW = 0.
-- FROM CODE (start.dol USA; the camera record C = [r13 - 0x7970], updated by 0x80198100 once a frame):
--   * C +0x04 the EYE (33.23 / 33.36 / 33.51), +0x10 the ROTATION (33.25 / 33.38; rx pitch, ry yaw), +0x48 the FOVY in degrees
--     (fed to 0x800EC7F4 at 0x801988AC), +0x34 / +0x38 a followed object's handle pair, +0x3C its joint (-1 = none).
--     Tweens: +0x104 drives +0x04, +0x148 drives +0x10 (vector tweens, 0x8019A7AC start / 0x8019A838 step), +0x50 drives
--     +0x48 (scalar, 0x8019ABB0 start / 0x8019AC1C step). A start with |t| < 1e-7 (r2 -0x5C68 / -0x5C64) sets the value now.
--   * the tween step: no ease -> v = from + (to - from) * e / t with e += dt, done (v = to) once e >= t (linear, no smoothing).
--     The EASE (0x8019AB90 (tween, k): +0x10 = k, flags +6 / +7 / +8 = 1) -> 0x8019ACC8, a speed ramp: rate r (+0x0C) starts at
--     0, each step e += dt * r, then state 0: r += k, and once r >= 1 -> state 1 with the brake time b = t - e (+0x14);
--     state 1: e >= b -> state 2; state 2: r -= k, never below k. (The tween's "0" start state and r = 0 come from its start.)
--   * 33.53 (k, vec eye, t, ease) = case 0x801BFE84: 0x80197BC4 (eye tween, t) then 0x801979DC (ease) - 33.54's vector form.
--   * 33.55 (k, vec rot, t, ease) = case 0x801C0178: 0x80197A54 (rotation tween; the immediate set also turns the CObj,
--     0x800EC76C) then 0x801979B4 (ease) - 33.56's vector form. k is not read by either tween start.
--   * 33.52 () = case 0x801BF990: 0x80197EC4 copies C +0x10 (the ROTATION) into the thread's vector -> returned (type 4).
--   * 33.59 (k, fovy, t) = case 0x801C0284: 0x80197B80: the FOVY tween (+0x50 -> +0x48), dirty flag C +1.
--   * 33.18 (character) = case 0x801BE5A8: 0x8019804C (its handle pair): C +0x34 / +0x38 = the pair, +0x3C = -1. Camera modes
--     0 / 1 / 5 / 7 (C +0, table 0x8040B2CC, case 0x801985F0) then read that character's position into C +0x1C each frame.
-- PORT: the eye / rotation / FOV tweens live in s.cut.cam.tp6 / tr6 / tf6 (FieldCutscene's own tp / tr are smoothstep and
--   shared with Colosseum: not touched), stepped from XS.cameraStep; 33.40 (wait for the camera) also waits for them; 33.23 /
--   33.36 / 33.25 / 33.38 cancel the matching one (the game's start replaces the same tween record).
-- RECONSTRUCTED: the ramp runs in 30 Hz steps of dt = 1/30 (0x8019ACC8's own frame-time read doubles 1/60 when the game runs
--   at 30); the rotation's rz is dropped like 33.38's port; 33.18 is RECORDED (s.cut.cam.follow18 + stats): the camera modes
--   that use C +0x1C are not modelled. No game data here.

local M = { ON = os.getenv("XDCUT6") ~= "0" }
M.RAMP = M.ON and os.getenv("XDCUT6RAMP") ~= "0"
M.FOV = M.ON and os.getenv("XDCUT6FOV") ~= "0"
M.GET = M.ON and os.getenv("XDCUT6GET") ~= "0"
M.FOLLOW = M.ON and os.getenv("XDCUT6FOLLOW") ~= "0"
M.DEFER = M.ON and os.getenv("XDCUT6DEFER") ~= "0"
M.LIN7 = M.ON and os.getenv("XDCUT7LIN") ~= "0" -- xdcut7: 33.36 / 33.38 linear like the game (0 = FieldCutscene's smoothstep, before)
M.DEFER_IDS = { 62, 66 } -- 35.62 collision entry, 35.66 route pause (XdCut5)
M.HZ = 30
M.EPS = 1e-7
M.stats = { eye = 0, rot = 0, fov = 0, get = 0, follow = 0, eased = 0, now = 0, done = 0 }

local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function argVec(n, k)
  local v = n and n.top and n.top(k)
  if v and type(v.v) == "table" then return { v.v[1] or 0, v.v[2] or 0, v.v[3] or 0 } end
  return nil
end

-- ---- the tween (pure) --------------------------------------------------------------------------------
-- from / to: numbers or 3-vectors; t seconds; k = the ease (nil / 0 = none)
function M.newTween(from, to, t, k)
  local tw = { from = from, to = to, d = t, e = 0, k = (k and k > 0) and k or nil, r = 0, st = 0, acc = 0 }
  return tw
end

local function lerp(a, b, u)
  if type(a) == "table" then return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u } end
  return a + (b - a) * u
end

-- one game step of an eased tween (0x8019ACC8 from 0x8019ADB4)
function M.rampStep(tw, dt)
  tw.e = tw.e + dt * tw.r
  if tw.e >= tw.d then tw.done = true; return end
  if tw.st == 0 then
    tw.r = tw.r + tw.k
    if tw.r >= 1 then tw.st = 1; tw.b = tw.d - tw.e end
  elseif tw.st == 1 then
    if tw.e >= tw.b then tw.st = 2 end
  else
    tw.r = tw.r - tw.k
    if tw.r < tw.k then tw.r = tw.k end
  end
end

-- advance by dt seconds; returns the value and whether it finished
function M.step(tw, dt)
  if tw.done then return tw.to, true end
  if tw.k then
    tw.acc = tw.acc + dt
    local h = 1 / M.HZ
    while tw.acc >= h - 1e-9 and not tw.done do
      tw.acc = tw.acc - h
      M.rampStep(tw, h)
    end
  else
    tw.e = tw.e + dt
    if tw.e >= tw.d then tw.done = true end
  end
  if tw.done then return tw.to, true end
  return lerp(tw.from, tw.to, tw.e / tw.d), false
end

-- ---- the camera ----------------------------------------------------------------------------------------
local function camOf(s)
  local c = s.cut and s.cut.cam
  if c then return c end
  local f = s.f or {}
  local tgt = f.camTarget or { 0, 0, 0 }
  local cp = math.cos(f.camPitch or 0.8)
  local d = f.camDistEff or f.camDist or 100
  c = { pos = { tgt[1] + math.sin(f.camYaw or 0) * cp * d, tgt[2] + math.sin(f.camPitch or 0.8) * d,
    tgt[3] + math.cos(f.camYaw or 0) * cp * d }, rot = { -(f.camPitch or 0.8), f.camYaw or 0, 0 } }
  if s.cut then s.cut.cam = c end
  return c
end
M.camOf = camOf

-- (pure-ish) start the eye move (33.53 / 33.54)
function M.eyeMove(c, to, t, k)
  c.tp = nil
  M.stats.eye = M.stats.eye + 1
  if math.abs(t) < M.EPS then c.pos, c.tp6 = { to[1], to[2], to[3] }, nil; M.stats.now = M.stats.now + 1; return end
  local p = c.pos or { 0, 0, 0 }
  c.tp6 = M.newTween({ p[1], p[2], p[3] }, { to[1], to[2], to[3] }, t, k)
  if c.tp6.k then M.stats.eased = M.stats.eased + 1 end
end

-- (pure-ish) start the turn (33.55 / 33.56); rz dropped like 33.38's port
function M.rotMove(c, to, t, k)
  c.tr, c.at, c.ta = nil, nil, nil
  M.stats.rot = M.stats.rot + 1
  local goal = { to[1], to[2], 0 }
  if math.abs(t) < M.EPS then c.rot, c.tr6 = goal, nil; M.stats.now = M.stats.now + 1; return end
  local r = c.rot or { 0, 0, 0 }
  c.tr6 = M.newTween({ r[1], r[2], 0 }, goal, t, k)
  if c.tr6.k then M.stats.eased = M.stats.eased + 1 end
end

-- (pure-ish) the FOVY tween (33.59): degrees; c.fov is radians (Xd6Field's 33.44)
function M.fovMove(c, deg, t, curDeg)
  M.stats.fov = M.stats.fov + 1
  M.log59 = M.log59 or {}
  if #M.log59 < 12 then M.log59[#M.log59 + 1] = ("%.1f/%.2f"):format(deg, t) end
  if not (deg > 1 and deg < 170) then return end
  if math.abs(t) < M.EPS then c.fov, c.tf6 = math.rad(deg), nil; M.stats.now = M.stats.now + 1; return end
  local from = (c.fov and math.deg(c.fov)) or curDeg or 45
  c.tf6 = M.newTween(from, deg, t, nil)
end

function M.stepCam(c, dt)
  if not c then return end
  if c.tp6 then local v, d = M.step(c.tp6, dt); c.pos = v; if d then c.tp6 = nil; M.stats.done = M.stats.done + 1 end end
  if c.tr6 then local v, d = M.step(c.tr6, dt); c.rot = v; if d then c.tr6 = nil; M.stats.done = M.stats.done + 1 end end
  if c.tf6 then local v, d = M.step(c.tf6, dt); c.fov = math.rad(v); if d then c.tf6 = nil; M.stats.done = M.stats.done + 1 end end
end

function M.busy(c) return c and (c.tp6 or c.tr6 or c.tf6) and true or false end

-- xdcut7 (pure-ish): a FieldCutscene smoothstep move c[key] = { from, to, t, d } -> our linear tween c[key6]
function M.toLinear(c, key, key6)
  local tw = c and c[key]
  if not (tw and tw.from and tw.to and (tw.d or 0) > 0) then return false end
  c[key6] = M.newTween({ tw.from[1], tw.from[2], tw.from[3] }, { tw.to[1], tw.to[2], tw.to[3] }, tw.d, nil)
  c[key6].e = math.min(tw.t or 0, tw.d)
  c[key] = nil
  M.stats.lin7 = (M.stats.lin7 or 0) + 1
  return true
end

-- ---- natives -------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  nat[33] = nat[33] or {}
  local cam = nat[33]
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  if M.RAMP then
    cam[53] = function(_, _, n)
      local v = argVec(n, 2)
      if v then M.eyeMove(camOf(s), v, argN(n, 3), argN(n, 4)) end
      return 0
    end
    cam[54] = function(_, _, n) M.eyeMove(camOf(s), { argN(n, 2), argN(n, 3), argN(n, 4) }, argN(n, 5), argN(n, 6)); return 0 end
    cam[55] = function(_, _, n)
      local v = argVec(n, 2)
      if v then M.rotMove(camOf(s), v, argN(n, 3), argN(n, 4)) end
      return 0
    end
    cam[56] = function(_, _, n) M.rotMove(camOf(s), { argN(n, 2), argN(n, 3), argN(n, 4) }, argN(n, 5), argN(n, 6)); return 0 end
    -- the game's starts replace the same tween record: the plain moves / sets cancel ours
    for _, id in ipairs({ 23, 36 }) do
      local o = cam[id]
      if o then cam[id] = function(a, b, n) local c = s.cut and s.cut.cam; if c then c.tp6 = nil end; return o(a, b, n) end end
    end
    for _, id in ipairs({ 25, 38 }) do
      local o = cam[id]
      if o then cam[id] = function(a, b, n) local c = s.cut and s.cut.cam; if c then c.tr6 = nil end; return o(a, b, n) end end
    end
  end
  if M.LIN7 then -- xdcut7: the plain moves 33.36 / 33.38 start the game's LINEAR tween (0x8019AC1C, no ease), not
    -- FieldCutscene's smoothstep tp / tr (shared with Colosseum, untouched): the move it starts is handed to tp6 / tr6
    for _, p in ipairs({ { 36, "tp", "tp6" }, { 38, "tr", "tr6" } }) do -- xdcut7
      local o = cam[p[1]]
      if o then cam[p[1]] = function(a, b, n) -- xdcut7
        local r = o(a, b, n)
        local c = s.cut and s.cut.cam
        if c then M.toLinear(c, p[2], p[3]) end
        return r
      end end
    end
  end
  if M.FOV then
    cam[59] = function(_, _, n)
      M.fovMove(camOf(s), argN(n, 2), argN(n, 3), s.lens6 or (s.f and s.f.camFov))
      return 0
    end
    local o44 = cam[44]
    if o44 then cam[44] = function(a, b, n)
      local c = s.cut and s.cut.cam; if c then c.tf6 = nil end
      M.log44 = M.log44 or {}; if #M.log44 < 12 then M.log44[#M.log44 + 1] = ("%.1f"):format(argN(n, 1)) end
      return o44(a, b, n)
    end end
  end
  if M.GET then
    cam[52] = function()
      M.stats.get = M.stats.get + 1
      local r = camOf(s).rot or { 0, 0, 0 }
      return VM.V(T.VECTOR, { r[1] or 0, r[2] or 0, r[3] or 0 })
    end
  end
  if M.FOLLOW then
    cam[18] = function(_, _, n)
      local v = n and n.top and n.top(1)
      local a = v and s.actorOf and s:actorOf(v.v)
      local c = camOf(s)
      c.follow18 = a or (v and v.v) or nil
      M.stats.follow = M.stats.follow + 1
      return 0
    end
  end
  -- item 3: a character native in the PREPROCESS (Field:loadRoom runs it before placeNpcs, so f.npcs is still the last
  -- room's list: rows resolve to nothing or to a stale actor) is queued with its arguments and run once the rows are placed
  if M.DEFER then
    nat[35] = nat[35] or {}
    for _, id in ipairs(M.DEFER_IDS) do
      local o = nat[35][id]
      if o then
        nat[35][id] = function(vm, th, n)
          if s._setup6 and n and s.actorOf then
            local _, kind = s:actorOf(n.recv)
            if kind == "row" then
              local vals = {}
              for k = 1, 4 do vals[k] = n.top and n.top(k) end
              s._defer6 = s._defer6 or {}
              s._defer6[#s._defer6 + 1] = { o = o, vm = vm, th = th, n = { recv = n.recv, top = function(k) return vals[k] end }, id = id }
              M.stats.deferred = (M.stats.deferred or 0) + 1
              return 0
            end
          end
          return o(vm, th, n)
        end
      end
    end
  end
  -- 33.40 waits for the camera: ours too
  local o40 = cam[40]
  if o40 then
    cam[40] = function(vm, th, n)
      local c = s.cut and s.cut.cam
      if c and M.busy(c) then return s:wait(th, "camera", nil, function() return not (M.busy(c) or c.tp or c.tr or c.ta) end) end
      return o40(vm, th, n)
    end
  end
end

function M.install(XS)
  if XS._xdcut6 then return end
  XS._xdcut6 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oC = XS.cameraStep
  XS.cameraStep = function(s, dt)
    if M.ON then pcall(M.stepCam, s.cut and s.cut.cam, dt or 0) end
    if oC then return oC(s, dt) end
  end
  -- item 3: mark the preprocess; replay its queued character natives after the rows are placed (afterLoad)
  local oL = XS.loadRoom
  if oL then
    XS.loadRoom = function(s, rec)
      s._defer6 = nil
      s._setup6 = M.DEFER or nil
      local ok, r = pcall(oL, s, rec)
      s._setup6 = nil
      if not ok then error(r, 0) end
      return r
    end
  end
  local oA = XS.afterLoad
  XS.afterLoad = function(s, ...)
    M.flush(s)
    if oA then return oA(s, ...) end
  end
end

-- run the preprocess's queued character natives now that the rows exist
function M.flush(s)
  local q = s._defer6
  s._defer6 = nil
  for _, e in ipairs(q or {}) do
    local ok = pcall(e.o, e.vm, e.th, e.n)
    if ok then M.stats.replayed = (M.stats.replayed or 0) + 1 end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut6: eye %d rot %d (eased %d, now %d) fov %d get52 %d follow18 %d done %d | preprocess deferred %d replayed %d | lin7 %d"):format(t.eye, t.rot, t.eased, t.now, t.fov, t.get, t.follow, t.done, t.deferred or 0, t.replayed or 0, t.lin7 or 0) -- xdcut7: lin7
    .. " | 33.59 " .. table.concat(M.log59 or {}, " ") .. " | 33.44 " .. table.concat(M.log44 or {}, " ")
end

return M
