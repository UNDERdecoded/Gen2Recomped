-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ POST-CREDITS: THE LIVE-ACTION-ANIME LAYER over the capture beats (cpwreck5; user 2026-12-26: "Add custom
-- animations to make the cutscenes more detailed and actiony like a live action anime"). Original motion data in code, applied
-- to the disc models at run time on top of CpcBeat's three stages (fight -> faint -> capture):
--  * BODY: wind-ups before the legendary's attacks, lunges into them, a dodge off the first volley, recoil + stagger on every
--    hit, a last defiant roar before the faint, a struggle against the net / tethers / lattice (model-level lean / sway /
--    travel - the same on every skeleton - plus a bone tremor through Skeleton.chanHook); the disc clips CROSS-FADE (0.14 s)
--    instead of snapping. The hunter agents (no clips of their own) run in, duck the legendary's blasts, brace and aim, wave
--    the winch in - keyed by hand on the whole body.
--  * DIRECTION: hit-stop on impacts, slow motion into the decisive hit then a speed ramp out (the player's S.timeScale),
--    crash zooms, handheld shake, low hero angles and hard quick cuts during the fight, a whip pan.
--  * ACCENTS (2D, CpCredits draws S.anime): speed lines (radial on impacts / horizontal on the whip), an impact flash, a
--    brief inverted impact frame on the decisive hit, smear trails (ribbons on the body), dust kick-ups, glints.
-- Every beat has its own STYLE (M.STYLE) so no two read the same. Only the montage's sixteen beats (the opening's beasts,
-- built by the same CpcBeat, have no style here and are untouched). The framing guard (CpcBeat.frame) runs after the camera
-- changes; faint phases / caps and cards are not touched. Original code. -- cpwreck5

local M = {}
M.OFF = false
M.stats = { stops = 0, inverts = 0, cuts = 0 }

local sin, cos, abs, max, min, pi, exp, sqrt = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.exp, math.sqrt
local function ramp(t, a, b) if t <= a then return 0 end if t >= b then return 1 end return (t - a) / (b - a) end
local function sm(t) return t * t * (3 - 2 * t) end
local function bell(t, a, b) if t <= a or t >= b then return 0 end return sin((t - a) / (b - a) * pi) end

-- per beat: cut = the quick-cut angle (deg) during the legendary's attack windows, hero = low-angle amount, whip = u of the
-- whip pan (nil none), zoom = crash zoom strength, slow = time scale into the decisive hit, invert = the inverted impact frame,
-- line = speed-line colour, smear = smear colour, dodge = sidestep (+/- side, 0 none), roar = the defiant roar's lean,
-- lunge = lunge travel (x height), stop = hit-stop seconds (decisive = x2)
M.STYLE = {
  groudon = { cut = 38, hero = 1.0, whip = nil, zoom = 0.22, slow = 0.32, invert = true, line = { 1, 0.6, 0.3 }, smear = { 1, 0.45, 0.2 }, dodge = 0, roar = 0.32, lunge = 0.16, stop = 0.08 },
  kyogre = { cut = -30, hero = 0.6, whip = 0.24, zoom = 0.16, slow = 0.4, invert = false, line = { 0.6, 0.85, 1 }, smear = { 0.4, 0.7, 1 }, dodge = 0, roar = 0.22, lunge = 0.1, stop = 0.06 },
  latias = { cut = 55, hero = 0.3, whip = 0.33, zoom = 0.26, slow = 0.35, invert = true, line = { 1, 0.7, 0.8 }, smear = { 1, 0.5, 0.7 }, dodge = 1, roar = 0.18, lunge = 0.22, stop = 0.06 },
  latios = { cut = -55, hero = 0.3, whip = 0.12, zoom = 0.26, slow = 0.35, invert = false, line = { 0.7, 0.8, 1 }, smear = { 0.5, 0.6, 1 }, dodge = -1, roar = 0.18, lunge = 0.22, stop = 0.06 },
  lugia = { cut = 25, hero = 0.8, whip = nil, zoom = 0.18, slow = 0.28, invert = true, line = { 0.85, 0.9, 1 }, smear = { 0.7, 0.8, 1 }, dodge = 1, roar = 0.3, lunge = 0.12, stop = 0.1 },
  articuno = { cut = -42, hero = 0.5, whip = 0.3, zoom = 0.2, slow = 0.38, invert = false, line = { 0.75, 0.95, 1 }, smear = { 0.6, 0.9, 1 }, dodge = -1, roar = 0.24, lunge = 0.18, stop = 0.06 },
  zapdos = { cut = 48, hero = 0.7, whip = 0.15, zoom = 0.3, slow = 0.3, invert = true, line = { 1, 0.95, 0.4 }, smear = { 1, 0.9, 0.3 }, dodge = 1, roar = 0.26, lunge = 0.2, stop = 0.07 },
  moltres = { cut = -36, hero = 0.9, whip = nil, zoom = 0.24, slow = 0.34, invert = false, line = { 1, 0.55, 0.25 }, smear = { 1, 0.5, 0.15 }, dodge = -1, roar = 0.3, lunge = 0.2, stop = 0.08 },
  regirock = { cut = 30, hero = 1.0, whip = 0.28, zoom = 0.2, slow = 0.4, invert = true, line = { 1, 0.8, 0.5 }, smear = { 0.9, 0.6, 0.35 }, dodge = 0, roar = 0.2, lunge = 0.1, stop = 0.1 },
  regice = { cut = -28, hero = 0.8, whip = nil, zoom = 0.18, slow = 0.36, invert = false, line = { 0.7, 0.9, 1 }, smear = { 0.6, 0.85, 1 }, dodge = 0, roar = 0.18, lunge = 0.1, stop = 0.09 },
  registeel = { cut = 44, hero = 0.9, whip = 0.2, zoom = 0.28, slow = 0.3, invert = true, line = { 0.85, 0.85, 0.9 }, smear = { 0.8, 0.8, 0.9 }, dodge = 0, roar = 0.16, lunge = 0.12, stop = 0.1 },
  rayquaza = { cut = -60, hero = 0.6, whip = 0.36, zoom = 0.3, slow = 0.28, invert = true, line = { 0.6, 1, 0.6 }, smear = { 0.4, 1, 0.5 }, dodge = 1, roar = 0.34, lunge = 0.2, stop = 0.08 },
  jirachi = { cut = 34, hero = 0.4, whip = 0.22, zoom = 0.2, slow = 0.42, invert = false, line = { 1, 0.95, 0.6 }, smear = { 1, 0.9, 0.5 }, dodge = -1, roar = 0.14, lunge = 0.16, stop = 0.06 },
  deoxys = { cut = -48, hero = 0.7, whip = 0.14, zoom = 0.32, slow = 0.3, invert = true, line = { 1, 0.5, 0.4 }, smear = { 1, 0.4, 0.35 }, dodge = 1, roar = 0.22, lunge = 0.24, stop = 0.07 },
  celebi = { cut = 40, hero = 0.3, whip = 0.3, zoom = 0.18, slow = 0.42, invert = false, line = { 0.7, 1, 0.6 }, smear = { 0.6, 1, 0.5 }, dodge = -1, roar = 0.12, lunge = 0.16, stop = 0.05 },
  hooh = { cut = -34, hero = 0.8, whip = nil, zoom = 0.24, slow = 0.3, invert = true, line = { 1, 0.75, 0.35 }, smear = { 1, 0.6, 0.25 }, dodge = 1, roar = 0.3, lunge = 0.18, stop = 0.09 },
}
function M.style(id) return (not M.OFF) and M.STYLE[id] or nil end

-- the hit moments of a beat: the hunters' hits (the HURT window starts) and the legendary's landings; the decisive = last hunter hit
function M.hits(ctx)
  local hs = {}
  for _, w in ipairs(ctx.CA or {}) do hs[#hs + 1] = { u = w[1] + (w[2] - w[1]) * 0.74, hunter = true } end
  for _, w in ipairs(ctx.LA or {}) do hs[#hs + 1] = { u = w[1] + (w[2] - w[1]) * 0.62 } end
  table.sort(hs, function(a, b) return a.u < b.u end)
  local dec
  for _, h in ipairs(hs) do if h.hunter then dec = h end end
  if dec then dec.decisive = true end
  return hs, dec
end

-- 1. TIME (before the actors: hit detection, hit-stop, slow motion, the speed ramp). Sets S.timeScale for the next update.
function M.time(S, ctx, st)
  local mem, u = S.mem, ctx.u
  local ts0 = mem.anTs or 1
  local real = (ctx.dt or 0) / max(ts0, 0.02)
  local hs, dec = M.hits(ctx)
  local pu = mem.anU or 0
  for _, h in ipairs(hs) do
    if u < ctx.tF and pu < h.u and u >= h.u then
      mem.anStop = (st.stop or 0.07) * (h.decisive and 2 or 1)
      mem.anFlash, mem.anShake = h.decisive and 1 or 0.6, h.decisive and 1.6 or 1
      mem.anZoom = (st.zoom or 0.2) * (h.decisive and 1.3 or 1)
      mem.anLines = 1
      if h.decisive and st.invert then mem.anInv = 0.07; M.stats.inverts = M.stats.inverts + 1 end
      mem.anHit = { u = h.u, hunter = h.hunter }
      M.stats.stops = M.stats.stops + 1
    end
  end
  mem.anU = u
  local ts = 1
  if (mem.anStop or 0) > 0 then ts = 0.035; mem.anStop = mem.anStop - real
  elseif dec and u >= dec.u - 0.055 and u < dec.u then ts = st.slow or 0.35
  elseif dec and u >= dec.u and u < dec.u + 0.04 then ts = 1.35 end
  for _, k in ipairs({ "anFlash", "anLines" }) do if mem[k] then mem[k] = mem[k] - real * 7; if mem[k] <= 0 then mem[k] = nil end end end
  for _, k in ipairs({ "anZoom", "anShake" }) do if mem[k] then mem[k] = mem[k] * exp(-real * 5); if mem[k] < 0.01 then mem[k] = nil end end end
  if mem.anInv then mem.anInv = mem.anInv - real; if mem.anInv <= 0 then mem.anInv = nil end end
  mem.anTs = ts
  S.timeScale = ts
  return ts, real
end

local function norm(v) local l = sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); if l < 1e-6 then return { 0, 0, 1 } end return { v[1] / l, v[2] / l, v[3] / l } end
-- lean (+ = nose down / lunge, - = rear back), roll (+ = to its right), on a spec (fwd stays primary in CpiCam.model)
local function tilt(spec, lean, roll)
  local f = norm(spec.fwd or { 0, 0, 1 })
  local fx, fz = f[1], f[3]
  local nf = norm({ fx, f[2] - lean, fz })
  local side = { fz, 0, -fx }
  local up = spec.up or { 0, 1, 0 }
  spec.fwd = nf
  spec.up = norm({ up[1] + side[1] * roll, up[2], up[3] + side[3] * roll })
end

-- 2. BODY (after CpcBeat built S.actors): the subjects and the agents
function M.actors(S, ctx, st)
  local u, mem, d, H = ctx.u, S.mem, ctx.d, ctx.H
  local tF, tK, tFl = ctx.tF, ctx.tK, ctx.tFl
  local Gfx = ctx.Gfx
  for _, spec in ipairs(S.actors or {}) do
    local mirror = spec.up and spec.up[2] < 0
    local isSubj = spec.measure or mirror
    if isSubj and spec.fwd then
      local f = norm({ spec.fwd[1], 0, spec.fwd[3] })
      local side = { f[3], 0, -f[1] }
      local off, lean, roll = { 0, 0, 0 }, 0, 0
      if u < tF then
        for _, w in ipairs(ctx.LA or {}) do -- wind-up, then the lunge into the attack
          local wu = sm(ramp(u, w[1] - 0.04, w[1]))
          local lg = bell(u, w[1], w[1] + (w[2] - w[1]) * 0.55)
          local back = wu * (1 - ramp(u, w[1], w[1] + 0.02))
          lean = lean - 0.2 * back + 0.24 * lg
          for k = 1, 3 do off[k] = off[k] + f[k] * H * (st.lunge or 0.15) * (lg - 0.35 * back) end
        end
        local c1 = ctx.CA and ctx.CA[1]
        if c1 and (st.dodge or 0) ~= 0 then -- the sidestep off the first volley
          local q = bell(u, c1[1] + (c1[2] - c1[1]) * 0.15, c1[1] + (c1[2] - c1[1]) * 0.62)
          for k = 1, 3 do off[k] = off[k] + side[k] * H * 0.38 * st.dodge * q end
          roll = roll + 0.16 * st.dodge * q
          if q > 0.2 and q < 0.5 and Gfx and love.math.random() < ctx.dt * 40 then Gfx.emit(S.pool, { pos = { spec.pos[1] + off[1], ctx.ground + 1, spec.pos[3] + off[3] }, vel = { (love.math.random() - 0.5) * 16, love.math.random() * 8 + 3, (love.math.random() - 0.5) * 16 }, life = 0.9, size = H * 0.05 + 1, grow = 3, col = { 0.7, 0.65, 0.55, 0.35 } }) end
        end
        local hh = mem.anHit -- recoil + stagger after the last hit
        if hh and hh.hunter then
          local t = (u - hh.u) * d
          if t >= 0 and t < 1.2 then
            local r = exp(-t * 6)
            for k = 1, 3 do off[k] = off[k] - f[k] * H * 0.16 * r end
            lean = lean - 0.3 * r
            roll = roll + sin(t * 18) * 0.12 * exp(-t * 4)
          end
        end
        local roar = bell(u, tF - 0.045, tF + 0.01) -- the last defiant roar
        lean = lean - (st.roar or 0.22) * roar
        if roar > 0.3 and not mem.anRoar and Gfx then
          mem.anRoar = true; mem.anLines = 0.8; mem.anShake = max(mem.anShake or 0, 1.2)
          for _ = 1, 3 do Gfx.emit(S.pool, { pos = { spec.pos[1], spec.pos[2] + H * 0.85, spec.pos[3] }, vel = { 0, 0, 0 }, life = 0.35, size = H * 0.12, col = { 1, 1, 1, 1 }, add = true }) end -- the glint
        end
        spec.anim = { tremor = 0.035 * roar }
      elseif u >= tK and u < tFl then -- the struggle against the device
        local p = ramp(u, tK, tFl)
        local a = (1 - p * 0.6) * 0.05
        roll = roll + sin(ctx.lt * 23) * a * 1.5
        for k = 1, 3 do off[k] = off[k] + side[k] * sin(ctx.lt * 17) * H * a * 0.6 end
        spec.anim = { tremor = a }
      end
      if spec.anim == nil then spec.anim = { tremor = 0 } end
      spec.anim.blend = true
      if mirror then spec.pos = { spec.pos[1] + off[1], spec.pos[2] - off[2], spec.pos[3] + off[3] }
      else spec.pos = { spec.pos[1] + off[1], spec.pos[2] + off[2], spec.pos[3] + off[3] } end
      if not mirror then tilt(spec, lean, roll) else local f2 = norm({ spec.fwd[1], -(spec.fwd[2]) , spec.fwd[3] }); spec.fwd = f2 end
      if (lean > 0.1 or abs(roll) > 0.1) and not mirror and u < tF then -- the smear on the body
        ctx.ribbons[#ctx.ribbons + 1] = { actor = spec.who, len = 9, w = H * 0.16, col = st.smear or { 1, 1, 1 }, a = 0.28 }
      end
    end
  end
end

-- the hunter agents (CpcBeat.extras places them after the subjects: called from M.accents), keyed by hand on the whole body
function M.agent(spec, ctx)
  local u, tK, tFl = ctx.u, ctx.tK, ctx.tFl
  do
    do
      local run = 1 - sm(ramp(u, 0.02, 0.14))
      local away = norm({ spec.pos[1] - ctx.c[1], 0, spec.pos[3] - ctx.c[3] })
      local lean, roll, dy = 0, 0, 0
      if run > 0 then
        spec.pos = { spec.pos[1] + away[1] * 70 * run, spec.pos[2], spec.pos[3] + away[3] * 70 * run }
        dy = abs(sin(ctx.lt * 14)) * 1.6 * run; lean = 0.28 * run; roll = sin(ctx.lt * 14) * 0.06 * run
      end
      for _, w in ipairs(ctx.LA or {}) do local q = bell(u, w[1] + (w[2] - w[1]) * 0.4, w[2] + 0.03); dy = dy - 2.6 * q; lean = lean + 0.45 * q end -- duck the blast
      for _, w in ipairs(ctx.CA or {}) do local q = bell(u, w[1], w[2]); lean = lean - 0.08 * q; roll = roll + sin(ctx.lt * 40) * 0.015 * q end -- brace, aim, recoil
      if u >= tK and u < tFl then roll = roll + sin(ctx.lt * 6) * 0.12 end -- wave the winch in
      spec.pos = { spec.pos[1], spec.pos[2] + dy, spec.pos[3] }
      tilt(spec, lean, roll)
    end
  end
end

-- 3. CAMERA (before CpcBeat.frame - the framing guard keeps the legendary whole after this)
function M.camera(S, ctx, st)
  local u, mem, c, H = ctx.u, S.mem, ctx.c, ctx.H
  local cam = S.cam
  if not cam then return end
  local eye, at = cam.eye, cam.at
  if u < ctx.tF then
    -- quick cuts: the legendary's attack windows from a low hero angle on the other side (hard cuts, no blend)
    for wi, w in ipairs(ctx.LA or {}) do
      if u >= w[1] and u < w[2] then
        local a = math.rad((st.cut or 35) * (wi == 2 and -1 or 1))
        local dx, dz = eye[1] - c[1], eye[3] - c[3]
        local nx, nz = dx * cos(a) - dz * sin(a), dx * sin(a) + dz * cos(a)
        local hero = st.hero or 0.5
        local low = ctx.ground + H * (0.25 + 0.4 * (1 - hero))
        eye = { c[1] + nx * 0.85, eye[2] + (low - eye[2]) * hero, c[3] + nz * 0.85 }
        at = { at[1], at[2] + H * 0.12 * hero, at[3] }
        cam.fov = (cam.fov or 40) + 6 * hero
        if mem.anCut ~= wi then mem.anCut = wi; M.stats.cuts = M.stats.cuts + 1 end
      end
    end
    -- the whip pan
    if st.whip then
      local q = ramp(u, st.whip, st.whip + 0.03)
      if q > 0 and q < 1 then
        local f = norm({ at[1] - eye[1], 0, at[3] - eye[3] })
        local sd = { f[3], 0, -f[1] }
        local s = sin(q * pi) * (1 - q * 0.3)
        at = { at[1] + sd[1] * H * 4 * s, at[2], at[3] + sd[3] * H * 4 * s }
        mem.anWhip = s
      else mem.anWhip = nil end
    end
  end
  if mem.anZoom then cam.fov = (cam.fov or 40) * (1 - mem.anZoom) end -- the crash zoom
  cam.eye, cam.at = eye, at
end

-- 4. ACCENTS: what CpCredits draws over the picture (speed lines, flash, the inverted frame)
function M.accents(S, ctx, st)
  local mem = S.mem
  local lines = mem.anLines or 0
  local kind = "radial"
  if mem.anWhip and mem.anWhip > 0.2 then lines, kind = max(lines, mem.anWhip), "h" end
  for _, spec in ipairs(S.actors or {}) do if spec.who and tostring(spec.who):match("^npc%d+$") then pcall(M.agent, spec, ctx) end end
  S.shake = max(S.shake or 0, (ctx.u < ctx.tF and 0.25 or 0) + (mem.anShake or 0)) -- handheld through the fight, kicks on hits
  S.anime = { lines = lines, kind = kind, col = st.line, center = { ctx.c[1], ctx.c[2], ctx.c[3] }, flash = mem.anFlash or 0, invert = mem.anInv ~= nil }
end

-- the bone layer (installed per draw by CpCredits: Skeleton.chanHook): the clip cross-fade + the tremor
M.BLEND = 0.14
local function wrapA(x) while x > pi do x = x - 2 * pi end while x < -pi do x = x + 2 * pi end return x end
function M.chanHook(a, spec)
  return function(sk, chan, clip)
    local now = love.timer.getTime()
    local an = spec and spec.anim or {}
    if an.blend ~= false then
      if a.anClip ~= clip then
        if a.anLast and a.anClip ~= nil then a.anFrom, a.anT0 = a.anLast, now end
        a.anClip = clip
      end
      local k = a.anFrom and sm(min(1, (now - a.anT0) / M.BLEND)) or 1
      if k < 1 then
        for i = 1, sk.n do
          local c, f = chan[i], a.anFrom[i]
          if c and f then
            for ch = 1, 3 do c[ch] = f[ch] + wrapA(c[ch] - f[ch]) * k end
            for ch = 4, 9 do c[ch] = f[ch] + (c[ch] - f[ch]) * k end
          end
        end
      else a.anFrom = nil end
    end
    local tr = an.tremor or 0
    if tr > 0 then for i = 2, sk.n do local c = chan[i]; if c then c[1] = c[1] + sin(now * 37 + i * 1.7) * tr; c[3] = c[3] + sin(now * 29 + i * 2.3) * tr end end end
    local last = a.anLast or {}
    for i = 1, sk.n do local c = chan[i]; local l = last[i] or {}; for ch = 1, 9 do l[ch] = c[ch] end; last[i] = l end
    a.anLast = last
  end
end

return M
