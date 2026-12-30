-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: THE POKeMON'S ACTING (cpcanim2). The user (2026-12-29): "implement better walking animations for
-- every follower pokemon as well as the cutscene pokemon animations". One layer for every POKeMON the cinematics' player
-- draws (CpIntro P:drawActor: the opening, the chases, the capture beats, the manifest, the mine's scenes), laid over the
-- disc's battle clip and the shot's own CpiRig ops:
--   * PLACED FEET: the followers' second walk (follow/FollowStride: every standing foot stays on its spot of the ground, hip
--     and knee reach for it, the sole flat, the heel peeling) carries the chases' runners and the hunters' walk-ins; the
--     authored trunk / arm / head / tail clips (CpcClips) go on above the hips on the same phase;
--   * STANDING: in its idle a legged one stands on planted feet while its weight goes from leg to leg, it breathes, leans
--     into a lunge and rocks back from a hit; pushed off its spot it takes real steps to catch itself;
--   * EYES: it watches what hunts it (the shot's S.foes), one after another; a runner glances back;
--   * FOLLOW-THROUGH: head and tail on springs (they lag a start, whip on a hit, swing out of a turn);
--   * BREATH: deeper and faster after a blow or an attack; a fallen one still breathes.
-- Story, timing, camera, cues: untouched. M.ON = false (env CPCANIM2=0) = the picture as it was before.
-- Numbers only, ours; the rigs are found on the player's own models at run time (follow/FollowRig). Original code.

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM2") == "0")
M.stats = { rigs = 0, steps = 0, plants = 0, err = nil }
local sin, cos, abs, max, min, pi, sqrt, exp = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.sqrt, math.exp
local atan2 = math.atan2 or math.atan
local asin, floor = math.asin, math.floor
local TAU = 2 * pi
local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end

-- per species: walk = false (keeps the old legs in a run), plant = false (no planted feet while it stands), sway / breath /
-- look / tail = x the shared amount. By eye, from the kit's film.
-- run = the placed walk's own numbers here (FollowStride: cad, swing, lift x the shared ones, gal = gallops from a lower pace)
local BEAST = { gal = 4, swing = 1.2, cad = 0.85, lift = 1.2 }
M.SPECIES = {
  [243] = { run = BEAST, home = 0.62, flat = 0.85 }, [244] = { run = BEAST }, [245] = { run = BEAST }, -- RAIKOU, ENTEI, SUICUNE -- cpcanim5: home, flat = CpcGrip's (paws near their own places, soles down)
  [229] = { run = { gal = 4, swing = 1.2, cad = 0.9, lift = 1.15 } }, -- HOUNDOOM
  -- head: the joint the head hangs on, where the followers' rig names none (a flyer's, a floater's)
  [145] = { head = 7 }, [380] = { head = 36 }, [384] = { head = 4, look = 0.6 }, [382] = { head = 56, look = 0.4 }, [251] = { head = 53 }, [385] = { head = 60, look = 0.8 },
  [95] = { head = 12, look = 0.8 }, -- cpcanim5: ONIX (it only swayed)
  [358] = { hang = { 18, 20, 21, 22, 23, 24 } }, -- cpcanim5: CHIMECHO's tail hangs straight down: it swings (M.apply), a turn about the vertical showed nothing
  [377] = { run = { swing = 1.25 } }, [378] = { run = { swing = 1.25 }, feet = { { 9, 12 }, { 20, 23 } }, far = 0.55, lift = 0.36 }, -- REGIROCK, REGICE: short legs, long strides rather than a patter -- cpcanim5: feet = REGICE's two spikes, hip and point (the followers' rig finds only stubs), far = CpcGrip's
  [379] = { run = { swing = 1.35 }, arm = 0.45 }, -- REGISTEEL: + its long arms, held out ahead, swing less
}
M.BREATH = { hz = 0.42, amp = 0.022 }
M.IDLE_RATE = 0.3 -- the idle clip's pace under a run
M.LOOK = { yaw = 0.8, pitch = 0.4, hold = 1.7 } -- rad, rad, s on one target
M.SPRING = { w = 9.5, z = 0.32 } -- the head's and the tail's springs: rad / s, damping share

local Gait, Stride, Plans, Follow
local function mods()
  if Gait == nil then
    local ok = pcall(function()
      Gait = require("src.colosseum.follow.FollowGait")
      Stride = require("src.colosseum.follow.FollowStride")
      Plans = require("src.colosseum.follow.FollowPlans")
      Follow = require("src.colosseum.follow.Follow")
    end)
    if not ok then Gait = false end
  end
  return Gait
end

-- the actor's acting state (once per loaded model); false = no use
function M.setup(a)
  if not mods() then return false end
  local mesh = a.m and a.m.mesh
  local sk = mesh and mesh.skin and mesh.skin.skeleton
  if not (sk and a.species) then return false end
  local code, _, dex = Plans.of(a.species)
  local idle = a.idle and require("src.colosseum.field.FieldActor").clip(a.m, a.idle) or nil
  local rig = Follow.rigOf(a.m, idle, dex)
  if not rig then return false end
  local g = Gait.new(rig, code)
  local v = g.v2
  local own0 = v and v.own or {}
  local A = { rig = rig, g = g, code = code, dex = dex, own = M.SPECIES[dex] or {}, head = g.headRoot, H = max(1, rig.height or 10), legged = false,
    hp = 0, hpv = 0, hy = 0, hyv = 0, tp = 0, tpv = 0, ty = 0, tyv = 0, ly = 0, lp = 0, effort = 0, br = (dex % 7) / 7, sw = (dex % 5) / 5, plant = 0, idleW = 1 }
  if v then
    A.tail, A.chest = v.tail or v.spine, v.chest
    A.legged = v.kind == "b" or v.kind == "q"
    if A.own.run then v.own = setmetatable({}, { __index = function(_, k) local x = A.own.run[k]; if x == nil then x = own0[k] end; return x end }) end
    if A.legged then
      -- the legs only: the trunk, arms, head and tail are this module's and the authored clips'
      g.rig = setmetatable({ arms = false }, { __index = rig })
      g.headRoot, v.tail, v.chest = nil, nil, nil
      v.fid = { r = 1, t = 1e9 }
    end
  end
  if not A.head and A.own.head and A.own.head <= sk.n then A.head = A.own.head end
  A.grip = require("src.colosseum.plus.intro.CpcGrip").new(A) -- cpcanim3: feet that hold the ground under the battle clips
  A.wing = require("src.colosseum.plus.intro.CpcWing").new(A, sk) -- cpcanim3: a flyer's own wing beat, a swimmer's stroke
  local Sp = require("src.colosseum.plus.intro.CpcSerpent") -- cpcanim4: RAYQUAZA's body, laid on a curve of its own
  if Sp.ON and idle then A.serp = Sp.new(A, sk, function() mesh:setPose(idle, 0) end) end
  if A.grip and A.grip.flat and idle then -- cpcanim5: how each paw lies while it stands (its idle's first frame), for the flat soles
    mesh:setPose(idle, 0)
    for i = 1, #A.grip do local q = A.grip[i].q; local w = sk.world[q.foot]; A.grip[i].F = { w[1], w[2], w[3], 0, w[5], w[6], w[7], 0, w[9], w[10], w[11], 0 } end
  end
  local Fl = require("src.colosseum.plus.intro.CpcFlight5") -- cpcanim5: MEW, MEWTWO, LATIAS, LATIOS lie into their flight
  if Fl.ON then A.fly5 = Fl.new(A, sk) end -- cpcanim5
  M.stats.rigs = M.stats.rigs + 1
  return A
end
function M.warm(a) -- (the player's load queue: the rig is found there, not in a shot's first frame)
  if not M.ON or not a.species or a.act ~= nil then return end
  local ok, r = pcall(M.setup, a)
  if not ok then M.stats.err = tostring(r) end
  a.act = ok and r or false
end

local function spring(x, vx, target, dt, w, z)
  local n = dt > 0.02 and 2 or 1
  local h = dt / n
  for _ = 1, n do
    vx = (vx + h * w * w * (target - x)) / (1 + 2 * z * w * h + h * h * w * w)
    x = x + h * vx
  end
  return x, vx
end

local function reset(A)
  A.x, A.vx, A.vz, A.face, A.om, A.run, A.gz, A.clip = nil, 0, 0, nil, 0, nil, nil, nil
  A.hp, A.hpv, A.hy, A.hyv, A.tp, A.tpv, A.ty, A.tyv, A.effort, A.plant = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
  A.ly, A.lp, A.idleW = 0, 0, 1
  if A.wing then require("src.colosseum.plus.intro.CpcWing").reset(A.wing) end -- cpcanim3
  if A.grip then require("src.colosseum.plus.intro.CpcGrip").reset(A.grip) end -- cpcanim3
  if A.serp then require("src.colosseum.plus.intro.CpcSerpent").reset(A.serp) end -- cpcanim4
  if A.fly5 then require("src.colosseum.plus.intro.CpcFlight5").reset(A.fly5) end -- cpcanim5
  local v = A.g.v2
  if A.legged and v then
    v.tx, v.w, v.amp, v.rest, v.turn, v.acc, v.slope, v.drop, v.mx, v.my = nil, 0, 0, true, 0, 0, 0, 0, nil, nil
    A.g.stand, A.g.stillT = 0, 99
    for _, q in ipairs(v.legs) do q.x, q.z, q.down, q.lift, q.th = q.ix, q.iz, true, 0, 0 end
  end
end

-- the gaze: one of the shot's foes at a time; -> yaw (+ = its left), pitch (+ = up)
local function gaze(A, S, spec, dt, face, p, H, running)
  local foes = spec.foes or S.foes
  if not foes or #foes == 0 then return 0, 0 end
  local z = A.gz
  if not z then z = { i = 1, t = 0.4 }; A.gz = z end
  z.t = z.t - dt
  if z.t <= 0 then
    z.i = z.i + 1
    z.t = M.LOOK.hold * (0.7 + 0.6 * ((z.i * 37) % 10) / 10)
  end
  local n = #foes
  local k = 1
  if running then -- (ahead mostly; every other beat a glance back)
    if z.i % 2 == 1 then return 0, 0 end
    k = 0.75
  end
  local q = foes[(z.i - 1) % n + 1]
  local dx, dy, dz = q[1] - p[1], q[2] - p[2] - 0.7 * H, q[3] - p[3]
  local c, s = cos(face), sin(face)
  local ahead, left = dx * s + dz * c, dx * c - dz * s
  local yaw = atan2(left, ahead)
  if abs(yaw) > 2.5 and not running then k = 0.6 end
  return clamp(yaw, -M.LOOK.yaw, M.LOOK.yaw) * k, clamp(atan2(dy, max(1, sqrt(ahead * ahead + left * left))), -M.LOOK.pitch, M.LOOK.pitch) * k
end

-- the clip's part in the story: idle / damage / faint / act
local function roleOf(a, spec)
  local want = spec.clip or a.idle
  if want == a.idle and not spec.hold then return "idle" end
  local B = package.loaded["src.colosseum.plus.intro.CpcBeat"]
  local c = B and B.CLIPS and B.CLIPS[spec.who]
  if c then if want == c.damage then return "damage" elseif want == c.faint then return "faint" end end
  return "act"
end

local function matrixOf(A, x, y, z, face, k)
  local B = A.g.v2.B
  A.wBuf = A.wBuf or {} -- cpcanim4: one table a POKeMON (was a new one every frame)
  return Follow.matrix(x, y, z, face * 180 / pi, B[4], B[2], B[3], k, B[5], B[6], B[1] - (A.g.ground or A.rig.ground or 0), B[7], B[8], B[9], A.wBuf) -- cpcanim4
end

-- before the pose is drawn: step the state. spec.step (a runner: the shot's track) = { x, y, z, face (rad), v (u/s), jy (leap
-- height), w (0..1 the placed feet's share: less in a leap, a skid, a rear), pitch (+ = nose up), roll (+ = to its left),
-- G (the CpcGait state that shares the phase) }
function M.before(pl, a, spec, k, w0)
  if not M.ON or not a.species or spec.act == false then return nil end -- (people have no species)
  if a.act then a.act.refl = spec.reflection end -- cpcanim3
  if a.act == nil then M.warm(a) end
  local A = a.act
  if not A then return nil end
  local sk = a.m.mesh.skin.skeleton
  sk.cpAct = A
  local S = pl.S or {}
  if A.S ~= S or A.pl ~= pl then A.S, A.pl, A.T = S, pl, nil; reset(A) end
  if spec.reflection and A.T then return A end
  local T = pl.T or 0
  local dt = A.T and T - A.T or 0
  if A.T and dt <= 0 then return A end
  if dt > 0.25 then dt = 0; reset(A) end
  local first = A.x == nil
  A.gdt, A.gm, A.gk, A.gpin = first and 1e-4 or dt, (w0 and spec.ground and not spec.step) and w0 or nil, k, spec.pin and a.fit or nil -- cpcanim3: this frame's matrix for the grip
  if not A.gm and A.gripped then A.gripped, A.pinX = false, nil; require("src.colosseum.plus.intro.CpcGrip").reset(A.grip) end -- cpcanim3: (off to a run: the placed feet have the legs)
  A.T = T
  M.stats.steps = M.stats.steps + 1
  local r = spec.step
  local f, up = spec.fwd or { 0, 0, 1 }, spec.up
  local p = spec.pos
  local x, y, z = r and r.x or p[1], r and r.y or p[2], r and r.z or p[3]
  local face = r and r.face or atan2(f[1], f[3])
  local H = A.H * k
  local own = A.own
  -- how it moves
  local af, om = 0, 0
  if not first and dt > 1e-5 then
    local vx, vz = (x - A.x) / dt, (z - A.z) / dt
    local e = 1 - exp(-14 * dt)
    local nx, nz = A.vx + (vx - A.vx) * e, A.vz + (vz - A.vz) * e
    af = ((nx - A.vx) * sin(face) + (nz - A.vz) * cos(face)) / dt / H
    A.vx, A.vz = nx, nz
    local d = face - A.face
    d = d - TAU * floor(d / TAU + 0.5)
    A.om = A.om + (clamp(d / dt, -5, 5) - A.om) * e
    om = A.om
  end
  local dist = first and 0 or sqrt((x - A.x) ^ 2 + (z - A.z) ^ 2)
  A.x, A.y, A.z, A.face = x, y, z, face
  -- its part, the blow it took, the breath
  local role = roleOf(a, spec)
  local key = tostring(spec.clip or a.idle)
  if A.clip ~= key then
    if A.clip and role ~= "idle" then
      local kI = role == "damage" and 1 or (role == "faint" and 0.6 or 0.3)
      A.effort = min(1, A.effort + (role == "damage" and 0.5 or 0.35))
      A.hpv = A.hpv - 3.2 * kI
      A.hyv = A.hyv + ((floor(T * 7) % 2 == 0) and 1.6 or -1.6) * kI
      A.tpv = A.tpv + 3.0 * kI
    end
    A.clip = key
  end
  A.role = role
  A.low = pl.low
  A.limp = spec.hold ~= nil or (spec.rate or 1) < 0.12
  if r and own.arm and spec.fx then for _, op in ipairs(spec.fx) do if op[2] == "armL" or op[2] == "armR" then op[3] = op[3] * own.arm end end end
  A.effort = A.effort * exp(-dt / 5)
  A.br = (A.br + dt * M.BREATH.hz * (1 + 1.5 * A.effort) * clamp(sqrt(16 / max(4, H)), 0.7, 1.5)) % 1
  A.sw = (A.sw + dt * 0.17 * clamp(sqrt(16 / max(4, H)), 0.7, 1.4)) % 1
  local still = (r and r.v or 0) < 1
  A.idleW = A.idleW + (((role == "idle") and 1 or 0) - A.idleW) * (1 - exp(-10 * dt))
  -- eyes
  local gy, gp = 0, 0
  if role ~= "faint" and not spec.hold then gy, gp = gaze(A, S, spec, dt, face, { x, y, z }, H, not still) end
  local lk = (own.look or 1) * (0.25 + 0.75 * A.idleW)
  local eL = 1 - exp(-6.5 * dt)
  A.ly, A.lp = A.ly + (gy * lk - A.ly) * eL, A.lp + (gp * lk - A.lp) * eL
  -- follow-through
  local w0, z0 = M.SPRING.w * clamp(sqrt(16 / max(4, H)), 0.75, 1.3), M.SPRING.z
  A.hp, A.hpv = spring(A.hp, A.hpv, clamp(-0.03 * af, -0.22, 0.22), dt, w0, z0 + 0.15)
  A.hy, A.hyv = spring(A.hy, A.hyv, 0, dt, w0, z0 + 0.15)
  A.tp, A.tpv = spring(A.tp, A.tpv, clamp(0.03 * af, -0.3, 0.3), dt, w0 * 0.7, z0)
  A.ty, A.tyv = spring(A.ty, A.tyv, clamp(-0.22 * om, -0.6, 0.6), dt, w0 * 0.7, z0)
  -- feet
  A.w, A.rateK = nil, nil
  if A.wing then -- cpcanim3
    local Wg = require("src.colosseum.plus.intro.CpcWing")
    if Wg.ON then
      Wg.step(A.wing, x, y, z, H, dt, role == "idle" and not spec.hold)
      if A.wing.w > 0.02 then A.rateK = 1 - 0.7 * A.wing.w end -- (the hover's own flap rests under it)
    end
  end
  if A.serp then -- cpcanim4 (its pod and the rooms keep the coil)
    local sh = pl.shot and pl:shot()
    require("src.colosseum.plus.intro.CpcSerpent").step(A.serp, x, y, z, dt, om, role, not sh or sh.id == "manifest", spec.hold ~= nil, sh and tostring(sh.id):find("_chase", 1, true) ~= nil)
  end
  if A.fly5 then require("src.colosseum.plus.intro.CpcFlight5").step(A.fly5, x, y, z, H, dt, om, role, spec.hold ~= nil or spec.ground and A.legged and spec.pos[2] < 1) end -- cpcanim5
  if not r and A.stream then A.stream = A.stream * exp(-3 * dt) end
  local v = A.g.v2
  if A.legged and (spec.ground or r) and v then
    local g = A.g
    g.scale = k
    local run = r and own.walk ~= false
    if run and not A.run then -- (a shot that opens at a run: a second of it first, so the feet are in their stride)
      A.run = true
      if r.v > 1 then for _ = 1, 45 do Gait.step(g, 1 / 45, r.v / 45, r.v) end end
      if r.G then r.G.ph = v.ph end
      v.tx = nil
    end
    local want = (r and own.walk ~= false) and 1 or ((not r and role == "idle" and own.plant ~= false and not spec.hold and not (spec.fx and #spec.fx > 0)) and 1 or 0) -- (a shot that poses the legs itself keeps them)
    A.plant = (first and want == 1) and 1 or A.plant + (want - A.plant) * (1 - exp(-(want == 1 and 7 or 16) * dt))
    if run then A.plant = r.w or 1 end -- (the shot's own leap / skid poses take their share)
    if want == 1 and not A.wasPlant and not first then v.tx = nil; for _, q in ipairs(v.legs) do q.x, q.z, q.down, q.lift, q.th = q.ix, q.iz, true, 0, 0 end end
    A.wasPlant = want == 1
    if A.plant > 0.002 or run then
      Gait.track(g, x, z, face * 180 / pi, r and y or nil)
      Gait.step(g, max(dt, 1e-4), run and dist or 0, run and r.v or 0, 30, 70)
      if not run and v.mx == nil then g.stillT = 99 end
      v.w = A.plant
      if r and r.G then r.G.f2, r.G.ph2 = v.f, v.ph end
      local B = v.B
      if run then
        if role == "idle" then A.rateK = 1 - (1 - M.IDLE_RATE) * smooth(0.5, 6, r.v) end -- (the battle idle breathes on under the run, it does not dance)
        A.stream = (A.stream or 0) + (smooth(4, 24, r.v) - (A.stream or 0)) * (1 - exp(-5 * dt))
        A.rb = ((A.rb or 0) + dt * 1.2) % 1
        local q = a.rig and a.rig.quad
        if q and not A.ribL then A.ribL, A.ribR = q.ribbonL and q.ribbonL.path, q.ribbonR and q.ribbonR.path end
        B[2] = B[2] - (r.pitch or 0)
        B[3] = B[3] - (r.roll or 0)
      else
        -- weight from leg to leg, breath, and the shot's own lean (lunge, recoil) over the planted feet
        local s = sin(TAU * A.sw) + 0.35 * sin(TAU * A.sw * 2 + 1.3)
        local sway = (own.sway or 1) * (1 + 0.6 * A.effort)
        local wd = max(v.width or 0, 0.12 * A.H)
        B[7] = B[7] + 0.16 * wd * s * sway
        B[3] = B[3] - 0.014 * s * sway
        B[4] = B[4] + 0.02 * sin(TAU * A.sw + 0.9) * sway
        B[1] = B[1] - (0.006 + 0.010 * A.effort) * A.H * (0.5 + 0.5 * cos(TAU * A.br)) * (own.breath or 1)
        B[2] = B[2] - clamp(asin(clamp(f[2] / max(1e-6, sqrt(f[1] * f[1] + f[2] * f[2] + f[3] * f[3])), -1, 1)), -0.5, 0.5)
        if up then B[3] = B[3] - clamp(asin(clamp((up[1] * cos(face) - up[3] * sin(face)) / max(1e-6, sqrt(up[1] * up[1] + up[2] * up[2] + up[3] * up[3])), -1, 1)), -0.5, 0.5) end
      end
      A.jy = r and r.jy or 0
      A.w = matrixOf(A, x, y + A.jy, z, face, k)
      M.stats.plants = M.stats.plants + 1
    end
  end
  return A
end

function M.none() return nil end
-- (P:drawActor's door: an error never costs the picture)
function M.draw(pl, a, spec, k, w0) -- cpcanim3: + w0, the shot's own matrix
  local ok, r = pcall(M.before, pl, a, spec, k, w0)
  if ok then
    if r and r.rateK then a.rate = (spec.rate or 1) * r.rateK end
    return r
  end
  M.stats.err = tostring(r)
  a.m.mesh.skin.skeleton.cpAct = nil
  return nil
end

-- in the pose (CpiRig's hook), after the clip and the shot's ops, before the palette. Returns true when it turned a joint
local T1 = {}
local function turnAt(sk, rig, j, ax, ang)
  if not j or abs(ang) < 1e-4 then return end
  local w = sk.world[j]
  if not w then return end
  Stride.G.applySub(sk, j, rig.ends[j], Stride.G.rotAbout(T1, ax, ang, w[4], w[8], w[12]))
end
-- a long ribbon at a run (SUICUNE's two): every piece turned toward the wind behind, a slow wave running down it
local function streamer(sk, rig, path, side, k, ph)
  local W = sk.world
  local G = Stride.G
  for i = 1, #path - 1 do
    local a, b = W[path[i]], W[path[i + 1]]
    local x, y, z = b[4] - a[4], b[8] - a[8], b[12] - a[12]
    local l = sqrt(x * x + y * y + z * z)
    if l > 1e-4 then
      x, y, z = x / l, y / l, z / l
      local wv = TAU * ph - 0.5 * i
      local dx, dy, dz = side * (0.22 + 0.10 * cos(wv)), 0.12 + 0.24 * sin(wv), -1
      local dl = sqrt(dx * dx + dy * dy + dz * dz)
      dx, dy, dz = dx / dl, dy / dl, dz / dl
      local ax, ay, az = y * dz - z * dy, z * dx - x * dz, x * dy - y * dx
      local s = sqrt(ax * ax + ay * ay + az * az)
      if s > 1e-4 then
        ax, ay, az = ax / s, ay / s, az / s
        local ang = atan2(s, x * dx + y * dy + z * dz) * k
        local c, sn = cos(ang), sin(ang)
        local t = 1 - c
        local T = T1
        T[1], T[2], T[3] = t * ax * ax + c, t * ax * ay - sn * az, t * ax * az + sn * ay
        T[5], T[6], T[7] = t * ax * ay + sn * az, t * ay * ay + c, t * ay * az - sn * ax
        T[9], T[10], T[11] = t * ax * az - sn * ay, t * ay * az + sn * ax, t * az * az + c
        local px, py, pz = a[4], a[8], a[12]
        T[4], T[8], T[12] = px - T[1] * px - T[2] * py - T[3] * pz, py - T[5] * px - T[6] * py - T[7] * pz, pz - T[9] * px - T[10] * py - T[11] * pz
        G.applySub(sk, path[i], rig.ends[path[i]], T)
      end
    end
  end
end
function M.apply(sk, A)
  local rig, own = A.rig, A.own
  if (A.stream or 0) > 0.02 then
    if A.ribL then streamer(sk, rig, A.ribL, 1, 0.85 * A.stream, A.rb) end
    if A.ribR then streamer(sk, rig, A.ribR, -1, 0.85 * A.stream, A.rb + 0.35) end
  end
  local v = A.g.v2
  if A.w and v and v.w > 0.01 then Stride.apply(sk, A.g) end
  local Gp = A.grip and package.loaded["src.colosseum.plus.intro.CpcGrip"] -- cpcanim3: the feet hold their spots of the ground
  if Gp and Gp.ON then
    if A.gm and not A.refl then -- (once a step; a second draw of the same step and the reflection keep its answer)
      A.pinX, A.pinZ = nil, nil
      if A.gpin then -- (the shot pins the clip's root travel: CpIntro does it after the pose, the grip needs it here)
        local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
        for j = 1, sk.n do local q = sk.world[j]; if q then x0, x1, z0, z1 = min(x0, q[4]), max(x1, q[4]), min(z0, q[12]), max(z1, q[12]) end end
        A.pinX, A.pinZ = (x0 + x1) / 2 - A.gpin.cx, (z0 + z1) / 2 - A.gpin.cz
      end
      Gp.step(sk, A.grip, A.gm, A.w, A.w and A.plant or 0, A.gdt, A.H * A.gk, A.gk, A.role == "faint", A.pinX, A.pinZ)
      A.gm = nil
      A.gripped = true
    end
    if A.gripped then Gp.apply(sk, A.grip) end
  end
  if A.wing and A.wing.w > 0.01 then require("src.colosseum.plus.intro.CpcWing").apply(sk, rig, A.wing, Stride.G, turnAt, A.H) end -- cpcanim3
  if A.serp and A.serp.w > 0.01 then require("src.colosseum.plus.intro.CpcSerpent").apply(sk, rig, A.serp, Stride.G) end -- cpcanim4
  if A.fly5 and A.fly5.w > 0.01 then require("src.colosseum.plus.intro.CpcFlight5").apply(sk, rig, A.fly5, Stride.G, turnAt) end -- cpcanim5
  local br = -cos(TAU * A.br) -- (-1 out .. 1 in)
  local amp = M.BREATH.amp * (1 + 1.6 * A.effort) * (own.breath or 1) * (A.limp and 2.2 or 1) -- (held in a pod, a cage, on the ground: the breath is all that moves)
  if A.limp and A.low then turnAt(sk, rig, A.chest or A.head, 1, -amp * br); return A.gripped or A.chest ~= nil or A.head ~= nil end -- (phones: the sixteen in their pods only breathe)
  if A.chest then
    turnAt(sk, rig, A.chest, 1, -amp * br - 0.25 * A.lp + 0.35 * A.hp)
    turnAt(sk, rig, A.chest, 2, 0.28 * A.ly)
  end
  if A.head then
    local cy = A.chest and 0.72 or 1
    turnAt(sk, rig, A.head, 1, 0.7 * amp * br - (A.chest and 0.75 or 1) * A.lp + A.hp)
    turnAt(sk, rig, A.head, 2, cy * A.ly + A.hy)
  end
  local hg = own.hang -- cpcanim5: a tail that hangs down swings from its root, each piece a little later
  if hg and require("src.colosseum.plus.intro.CpcFlight5").ON then
    for i = 1, #hg do
      local p = TAU * A.sw * 2 - 0.5 * i
      turnAt(sk, rig, hg[i], 3, 0.045 * (1 + 0.35 * i) * sin(p) * (own.tail or 1))
      turnAt(sk, rig, hg[i], 1, 0.030 * (1 + 0.35 * i) * sin(p * 0.7 + 1.1) * (own.tail or 1) + 0.12 * A.tp)
    end
  end
  local tl = not hg and A.tail -- cpcanim5
  if tl and tl[1] and A.code ~= "s" and A.code ~= "f" then
    local n = #tl
    local an = Stride._angs
    local kT = (own.tail or 1) / sqrt(n)
    local s = 0.10 * (0.4 + 0.6 * A.idleW)
    for i = 1, n do an[i] = kT * (A.ty / sqrt(n) * 1.4 + s * sin(TAU * A.sw * 2 - 0.55 * i)) end
    Stride.bendChain(sk, rig, tl, n)
    turnAt(sk, rig, tl[1], 1, 0.6 * (own.tail or 1) * A.tp)
  end
  return true
end

-- the actor's matrix: w0 = the shot's own (spec.pos / fwd / up, on its lowest point). Blends to the placed feet's one
function M.matrix(A, spec, w0)
  local m = A.w
  local s = m and A.plant or 0
  if s < 0.002 then return w0 end
  if spec.reflection then m = { -m[1], m[2], m[3], m[4], m[5], -m[6], -m[7], -m[8], -m[9], m[10], m[11], m[12], 0, 0, 0, 1 } end -- (upside down under y = 0, turned as the shot's own reflection)
  if s > 0.998 then return m end
  A.oBuf = A.oBuf or {} -- cpcanim4
  local o = spec.reflection and {} or A.oBuf -- cpcanim4 (was: {})
  for i = 1, 12 do o[i] = w0[i] + (m[i] - w0[i]) * s end
  o[13], o[14], o[15], o[16] = 0, 0, 0, 1
  return o
end

return M
