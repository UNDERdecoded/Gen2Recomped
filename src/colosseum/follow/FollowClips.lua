-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 5, user 2026-12-22: "for the animations check their battle animations to see if there are
-- good walking poses that could be used from there instead"): THE BATTLE CLIPS SURVEYED FOR A WALK.  -- follow5
--
-- Every species' battle model carries its own clips (the .pkx motion rows: idle, the entry pose, attacks, hit, faint ...).
-- This module scores each clip - and every CUT of a clip (a window [f0, f1) that loops) - as a walk, at run time, on the
-- model's own skeleton (nothing from the disc is stored: the choice is made from the user's cache when the model loads):
--   * the FEET (FollowRig's legs, posed by the clip) relative to the hips: each sweeps back and forth once (or twice) in
--     the window - a stroke, not a stamp on the spot (the planted foot travels BACK while down, the swing foot forward
--     and lifted);
--   * left / right out of phase (each mirrored pair: correlation of the strokes <= ALT_MAX);
--   * GROUND contact all the way (a foot always within CONTACT x leg of its idle height), no foot through the floor;
--   * no big BODY move: the body axis (hips -> head) within FLIP_MAX deg of the idle's, the hips no lower than POSTURE x
--     the idle's height (no crouch / sit / lunge), the hips' own travel small (no dash across the stage);
--   * the window LOOPS: its first and last poses match (feet within CLOSE x leg, the axis within 15 deg).
-- The best passing window is the WALK, a quicker / longer-striding one the RUN (else the walk played faster), the idle row
-- the IDLE (a clip with no tracks - the bind pose - is never used). Its STRIDE (what a planted foot pushes back in one
-- loop) sets the playback: one loop per stride walked, so the feet do not skate. Species with no passing window walk with
-- the generated gait (follow/FollowGait) as before: flyers hover / flap, serpents slither, floaters bob, the rest the
-- generated legs - with FollowGait's sitting rules (REAR_SIT, STUB_SIT ...).
-- Pure: no love.* (the kit's survey and the tests run it windowless).

local C = {}
C.ENABLED = true
C.STEP = 2               -- frames between samples
C.MIN_LEN, C.MAX_LEN = 14, 96 -- window length (frames)
C.CLOSE = 0.22           -- loop closure: feet (rel. hips) within this x leg, first vs last pose
C.SWEEP_MIN = 0.22       -- each foot's stroke >= this x leg
C.LIFT_MIN = 0.06        -- each foot lifts >= this x leg in its swing
C.ALT_MAX = -0.35        -- mirrored feet: stroke correlation <= this
C.CONTACT = 0.12         -- some foot within this x leg of its idle height every sample
C.PEN = 0.15             -- no foot lower than this x leg under its idle height
C.FLIP_MAX = 32          -- body axis within this many deg of the idle's
C.POSTURE = 0.72         -- the hips' height >= this x the idle's
C.TRAVEL = 0.7           -- the hips' horizontal range <= this x leg
C.BACK_MIN = 0.62        -- share of a foot's stance samples moving back (a stroke, not a stamp)
C.PASS = 0.8             -- score for a walk (follow5: the four 0.6-0.73 cuts the survey found were hit flinches - TROPIUS / REGIROCK on film)
C.BUDGET = 0.004         -- s of survey work a step (the runtime spreads it over frames)
C.MAX_CLIPS = 24
C.cache = {}             -- model file -> result (the session)
C.stats = { surveys = 0, walks = 0, fallbacks = 0, ms = 0 }

local sqrt, abs, max, min, acos, deg, huge = math.sqrt, math.abs, math.max, math.min, math.acos, math.deg, math.huge

-- the rig's reference: each leg's idle foot height / hip centroid / body axis (pose the IDLE frame 0 first)
local function reference(sk, rig)
  local W = sk.world
  local ref = { foot = {}, hip = { 0, 0, 0 } }
  local n = #rig.legs
  for i, l in ipairs(rig.legs) do
    local f, h = W[l.foot], W[l.hip]
    ref.foot[i] = f and f[8] or 0
    ref.hip[1], ref.hip[2], ref.hip[3] = ref.hip[1] + h[4] / n, ref.hip[2] + h[8] / n, ref.hip[3] + h[12] / n
  end
  local hd = rig.head and W[rig.head]
  if hd then
    local ax, ay, az = hd[4] - ref.hip[1], hd[8] - ref.hip[2], hd[12] - ref.hip[3]
    local L = sqrt(ax * ax + ay * ay + az * az)
    if L > 1e-4 then ref.axis = { ax / L, ay / L, az / L } end
  end
  return ref
end
C.reference = reference

-- sample a clip: per sample k the feet (x, y, z rel. the hip centroid; y absolute), the hip centroid, the axis angle
function C.track(sk, clip, rig, ref, step)
  step = step or C.STEP
  local frames = max(1, clip.frames or 1)
  local n = #rig.legs
  local T = { frames = frames, step = step, feet = {}, hips = {}, ang = {}, N = 0 }
  for i = 1, n do T.feet[i] = {} end
  local W = sk.world
  local k = 0
  local f = 0
  while f <= frames - 1 + 1e-6 do
    sk:pose(clip, f)
    local hx, hy, hz = 0, 0, 0
    for _, l in ipairs(rig.legs) do local h = W[l.hip]; hx, hy, hz = hx + h[4] / n, hy + h[8] / n, hz + h[12] / n end
    k = k + 1
    T.hips[k] = { hx, hy, hz }
    for i, l in ipairs(rig.legs) do local w = W[l.foot]; T.feet[i][k] = { w[4] - hx, w[8], w[12] - hz } end
    local a = 0
    local hd = rig.head and W[rig.head]
    if hd and ref.axis then
      local ax, ay, az = hd[4] - hx, hd[8] - hy, hd[12] - hz
      local L = sqrt(ax * ax + ay * ay + az * az)
      if L > 1e-4 then a = deg(acos(max(-1, min(1, (ax * ref.axis[1] + ay * ref.axis[2] + az * ref.axis[3]) / L)))) end
    end
    T.ang[k] = a
    f = f + step
  end
  T.N = k
  return T
end

local function corr(a, b, i0, i1)
  local ma, mb, n = 0, 0, i1 - i0 + 1
  for k = i0, i1 do ma, mb = ma + a[k][3], mb + b[k][3] end
  ma, mb = ma / n, mb / n
  local sab, saa, sbb = 0, 0, 0
  for k = i0, i1 do local da, db = a[k][3] - ma, b[k][3] - mb; sab, saa, sbb = sab + da * db, saa + da * da, sbb + db * db end
  if saa < 1e-8 or sbb < 1e-8 then return 0 end
  return sab / sqrt(saa * sbb)
end

-- the mirrored pairs (a leg and its partner on the other side, nearest front / back)
function C.pairs(rig)
  local out, used = {}, {}
  for i, l in ipairs(rig.legs) do
    if not used[i] then
      local best, bd = nil, huge
      for j, o in ipairs(rig.legs) do
        if j ~= i and not used[j] and o.side ~= l.side then
          local d = abs((o.z or 0) - (l.z or 0))
          if d < bd then best, bd = j, d end
        end
      end
      if best then used[i], used[best] = true, true; out[#out + 1] = { i, best } end
    end
  end
  return out
end

-- score one window [a, b] (sample indices) -> score, info | nil, why
function C.window(T, rig, ref, a, b, prs)
  local legs = rig.legs
  local n = #legs
  -- loop closure
  local close = 0
  for i = 1, n do
    local p, q = T.feet[i][a], T.feet[i][b]
    local L = max(0.5, legs[i].len or 1)
    local d = sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2) / L
    if d > close then close = d end
  end
  if close > C.CLOSE then return nil, "loop" end
  if abs(T.ang[a] - T.ang[b]) > 15 then return nil, "loop" end
  -- body: axis, posture, travel
  local hx0, hx1, hz0, hz1 = huge, -huge, huge, -huge
  local legLen = 0
  for i = 1, n do legLen = legLen + max(0.5, legs[i].len or 1) / n end
  local hipMinY = huge
  for k = a, b do
    if T.ang[k] > C.FLIP_MAX then return nil, "flip" end
    local h = T.hips[k]
    hx0, hx1, hz0, hz1 = min(hx0, h[1]), max(hx1, h[1]), min(hz0, h[3]), max(hz1, h[3])
    hipMinY = min(hipMinY, h[2])
  end
  local refHipH = ref.hip[2] - (rig.ground or 0)
  if refHipH > 0.5 and (hipMinY - (rig.ground or 0)) < C.POSTURE * refHipH then return nil, "posture" end
  if max(hx1 - hx0, hz1 - hz0) > C.TRAVEL * legLen then return nil, "travel" end
  -- contact every sample, no foot through the floor
  for k = a, b do
    local touch = huge
    for i = 1, n do
      local L = max(0.5, legs[i].len or 1)
      local dy = (T.feet[i][k][2] - ref.foot[i]) / L
      if dy < -C.PEN then return nil, "pen" end
      if dy < touch then touch = dy end
    end
    if touch > C.CONTACT then return nil, "air" end
  end
  -- each foot: a stroke (sweep, lift, reversals, moving back while down)
  local sweepS, liftS, backS, stroke, cycles = 0, 0, 0, 0, 0
  for i = 1, n do
    local L = max(0.5, legs[i].len or 1)
    local F = T.feet[i]
    local z0, z1, y0, y1 = huge, -huge, huge, -huge
    for k = a, b do local p = F[k]; z0, z1, y0, y1 = min(z0, p[3]), max(z1, p[3]), min(y0, p[2]), max(y1, p[2]) end
    local sweep, lift = (z1 - z0) / L, (y1 - y0) / L
    if sweep < C.SWEEP_MIN then return nil, "sweep" end
    if lift < C.LIFT_MIN then return nil, "lift" end
    -- reversals (hysteresis 8 % of the sweep)
    local hy = 0.08 * (z1 - z0)
    local dir, ext, rev = 0, F[a][3], 0
    for k = a + 1, b do
      local z = F[k][3]
      if dir >= 0 and z < ext - hy then if dir > 0 then rev = rev + 1 end; dir, ext = -1, z
      elseif dir <= 0 and z > ext + hy then if dir < 0 then rev = rev + 1 end; dir, ext = 1, z
      elseif (dir > 0 and z > ext) or (dir < 0 and z < ext) then ext = z end
    end
    if rev < 1 or rev > 4 then return nil, "cycle" end
    -- stance (low samples): moving back; the swing (high) moving forward
    local band = y0 + 0.35 * (y1 - y0)
    local sb, sn, back = 0, 0, 0
    for k = a, b - 1 do
      if F[k][2] <= band and F[k + 1][2] <= band then
        sn = sn + 1
        local dz = F[k + 1][3] - F[k][3]
        if dz <= 0.004 * L then sb = sb + 1; back = back + max(0, -dz) end
      end
    end
    local share = sn > 0 and sb / sn or 0
    if sn < 2 or share < C.BACK_MIN then return nil, "stamp" end
    sweepS, liftS, backS = sweepS + min(1, sweep / 0.6) / n, liftS + min(1, lift / 0.2) / n, backS + share / n
    stroke = stroke + back / n
    cycles = max(cycles, math.floor((rev + 1) / 2))
  end
  -- mirrored pairs out of phase
  local altS, np = 0, 0
  for _, pr in ipairs(prs) do
    local c = corr(T.feet[pr[1]], T.feet[pr[2]], a, b)
    if c > C.ALT_MAX then return nil, "alt" end
    altS, np = altS + min(1, -c), np + 1
  end
  if np == 0 then return nil, "pairs" end
  altS = altS / np
  if stroke < 0.3 * legLen then return nil, "stamp" end -- follow5: a loop that hardly pushes back is a shuffle on the spot
  local score = 0.3 * altS + 0.25 * sweepS + 0.15 * liftS + 0.15 * (1 - close / C.CLOSE) + 0.15 * backS
  local frames = (b - a) * T.step
  return score, { f0 = (a - 1) * T.step, f1 = (b - 1) * T.step, frames = frames, stride = stroke, cycles = max(1, cycles),
    close = close, alt = altS, sweep = sweepS, lift = liftS, back = backS }
end

-- the best window of a sampled clip -> score, info | nil, why (the most common rejection)
function C.bestWindow(T, rig, ref, prs)
  local best, bi
  local whyN, why = {}, nil
  local minS, maxS = math.ceil(C.MIN_LEN / T.step), math.floor(C.MAX_LEN / T.step)
  for a = 1, T.N - minS do
    for len = minS, min(maxS, T.N - a) do
      local s, info = C.window(T, rig, ref, a, a + len, prs)
      if s then
        if not best or s > best then best, bi = s, info end
      else whyN[info] = (whyN[info] or 0) + 1 end
    end
  end
  if best then return best, bi end
  -- the deepest rejection a window reached (loop < flip/posture/travel < pen/air < sweep/lift/cycle/stamp < alt)
  local order = { "alt", "pairs", "stamp", "cycle", "lift", "sweep", "air", "pen", "travel", "posture", "flip", "loop" }
  for _, k in ipairs(order) do if whyN[k] then why = k; break end end
  return nil, why or "short"
end

-- is a clip the bind / T pose (no tracks, or nothing moves)?
function C.isBind(clip)
  if not clip or not clip.tracks then return true end
  for _, tr in pairs(clip.tracks) do for _ in pairs(tr) do return false end end
  return true
end

-- survey a model: clips = { { ix = clip number, clip = decoded, role = "idle" / "entry" / ... } }; idleClip poses the rig's
-- reference. A coroutine-friendly worker: yields between clips when `yield` is given. -> result
--   result = { walk = { ix, f0, f1, stride, score, role } | nil, run = ... | nil, idle = ix, rows = { per clip }, why = ... }
function C.survey(sk, rig, clips, idleIx, idleClip, code, yield, opts)
  opts = opts or {}
  local res = { rows = {}, idle = idleIx }
  local legged = rig and rig.legs and #rig.legs >= 2 and (code == "b" or code == "q" or code == "m")
  -- the IDLE: never the bind pose; else the first clip that moves and loops (the entry pose last)
  if C.isBind(idleClip) then
    res.idle = nil
    for _, c in ipairs(clips) do if not C.isBind(c.clip) and c.role ~= "faint" and c.role ~= "hit+faint" then res.idle = c.ix; break end end
    res.idleBind = true
  end
  if not legged then
    res.why = (code == "w" and "flyer: hover / flap") or (code == "h" and "floater: bob") or (code == "s" and "serpent: slither")
      or (code == "f" and "fish: swim") or (code == "l" and "blob: slide") or (code == "j" and "hopper: hop") or "no legs found"
    for _, c in ipairs(clips) do res.rows[#res.rows + 1] = { ix = c.ix, role = c.role, frames = c.clip and c.clip.frames or 0, why = "not legged" } end
    return res
  end
  sk:pose(idleClip, 0)
  local ref = reference(sk, rig)
  local prs = C.pairs(rig)
  local cands = {}
  local tracks = { idle = idleClip }
  for ci, c in ipairs(clips) do
    if ci > C.MAX_CLIPS then break end
    local row = { ix = c.ix, role = c.role, frames = c.clip and c.clip.frames or 0 }
    res.rows[#res.rows + 1] = row
    if c.clip and not C.isBind(c.clip) and (c.clip.frames or 0) >= C.MIN_LEN then
      local T = C.track(sk, c.clip, rig, ref)
      tracks[#tracks + 1] = { c = c, T = T }
      -- the root's travel over the whole clip and the largest body turn (the report's columns)
      local hx0, hx1, hz0, hz1, amax = huge, -huge, huge, -huge, 0
      for k = 1, T.N do local h = T.hips[k]; hx0, hx1, hz0, hz1 = min(hx0, h[1]), max(hx1, h[1]), min(hz0, h[3]), max(hz1, h[3]); amax = max(amax, T.ang[k]) end
      row.travel, row.turn = max(hx1 - hx0, hz1 - hz0), amax
      local s, info = C.bestWindow(T, rig, ref, prs)
      if s then
        row.score, row.win = s, info
        info.ix, info.role, info.score = c.ix, c.role, s
        if s >= C.PASS then cands[#cands + 1] = info end
      else row.why = info end
    else row.why = (c.clip and C.isBind(c.clip)) and "bind" or "short" end
    if yield then yield() end
  end
  sk:pose(nil, 0)
  table.sort(cands, function(x, y) return x.score > y.score end)
  if not opts.noWindows then res.walk = cands[1] end
  -- the second tier: the battle clips' own leg poses (when no clip loops as a walk)
  if not res.walk and not opts.noKeys then
    local hipH = opts.hipH or (ref.hip[2] - (rig.ground or 0) + (opts.sitLift or 0)) -- (a sitter / croucher: its standing height)
    local okK, keys, kwhy = pcall(C.keys, sk, rig, tracks, ref, hipH, "walk")
    if okK and keys then
      res.keys = keys
      local okR, rk = pcall(C.keys, sk, rig, tracks, ref, hipH, "run")
      if okR and rk and rk.sweep > keys.sweep * 1.15 then res.keysRun = rk end
    else res.keysWhy = okK and kwhy or ("error " .. tostring(keys)) end
    sk:pose(nil, 0)
  end
  if res.walk then
    -- the RUN: a passing window covering more ground a second (stride / frames), else the walk played faster
    local wv = res.walk.stride / max(1, res.walk.frames)
    for _, c in ipairs(cands) do
      if c ~= res.walk and c.stride / max(1, c.frames) > wv * 1.25 and c.score >= C.PASS then res.run = c; break end
    end
  elseif not res.keys then
    local why = {}
    for _, r in ipairs(res.rows) do if r.why then why[r.why] = (why[r.why] or 0) + 1 end end
    local best, bn = nil, 0
    for k, v in pairs(why) do if v > bn then best, bn = k, v end end
    res.why = "no walk in the clips (" .. tostring(best) .. "; poses: " .. tostring(res.keysWhy) .. ")"
  end
  return res
end

-- ---- BATTLE KEY POSES (the second tier): no clip loops as a walk, but the battle clips hold the model's own leg POSES -
-- a foot planted forward, planted back, lifted - in frames where the body stands upright. Per leg the best three are
-- taken (each may come from a different clip / frame) and the walk runs through them: stance FORWARD -> BACK (the
-- planted foot pushes back), swing BACK -> LIFTED -> FORWARD. The leg's joints are posed relative to the joint it hangs
-- from (the pelvis), so the body above keeps the idle and FollowGait's own counter-motion.
C.KEY_UPRIGHT = 22        -- deg: the body axis in a key frame
C.KEY_HIP = { 0.88, 1.2 } -- the key frame's hip height x the wanted standing height
C.KEY_PLANT = 0.08        -- x leg: a planted foot
C.KEY_OTHERS = 0.12       -- x leg: the other feet down in a key frame
C.KEY_REACH = { walk = 0.75, run = 1.05 } -- x leg: the furthest a planted key foot may sit from the idle foot (fore / aft)
C.KEY_SPLAY = 0.45        -- x leg: sideways from the idle foot at most
C.KEY_SWEEP = 0.3         -- x leg: forward key - back key at least
C.KEY_LIFT = { 0.12, 0.65 } -- x leg: the lifted key's foot height
C.KEY_MIN_LEGS = 2
-- the poses pass FollowGait.verifyKeys (joints) but the kit's skinned audit (follow5 lua/audit.lua KEYS=1) found their
-- skin sliding / dipping on the move: these keep the generated walk (national dex)
C.AUDIT_OUT = { [123] = true, [135] = true, [181] = true, [248] = true } -- SCYTHER, JOLTEON, AMPHAROS, TYRANITAR

-- rotation part (column scales out) -> quaternion; a 3x4 -> { qx, qy, qz, qw, sx, sy, sz, tx, ty, tz }
local function decomp(m)
  local sx = sqrt(m[1] * m[1] + m[5] * m[5] + m[9] * m[9])
  local sy = sqrt(m[2] * m[2] + m[6] * m[6] + m[10] * m[10])
  local sz = sqrt(m[3] * m[3] + m[7] * m[7] + m[11] * m[11])
  sx, sy, sz = max(1e-6, sx), max(1e-6, sy), max(1e-6, sz)
  local r11, r12, r13 = m[1] / sx, m[2] / sy, m[3] / sz
  local r21, r22, r23 = m[5] / sx, m[6] / sy, m[7] / sz
  local r31, r32, r33 = m[9] / sx, m[10] / sy, m[11] / sz
  local tr = r11 + r22 + r33
  local qx, qy, qz, qw
  if tr > 0 then
    local s = sqrt(tr + 1) * 2
    qw, qx, qy, qz = 0.25 * s, (r32 - r23) / s, (r13 - r31) / s, (r21 - r12) / s
  elseif r11 > r22 and r11 > r33 then
    local s = sqrt(1 + r11 - r22 - r33) * 2
    qw, qx, qy, qz = (r32 - r23) / s, 0.25 * s, (r12 + r21) / s, (r13 + r31) / s
  elseif r22 > r33 then
    local s = sqrt(1 + r22 - r11 - r33) * 2
    qw, qx, qy, qz = (r13 - r31) / s, (r12 + r21) / s, 0.25 * s, (r23 + r32) / s
  else
    local s = sqrt(1 + r33 - r11 - r22) * 2
    qw, qx, qy, qz = (r21 - r12) / s, (r13 + r31) / s, (r23 + r32) / s, 0.25 * s
  end
  return { qx, qy, qz, qw, sx, sy, sz, m[4], m[8], m[12] }
end
C.decomp = decomp

-- o = the 3x4 of a blend of two decomposed keys (nlerp, the shorter way)
function C.blendKey(o, a, b, t)
  local ax, ay, az, aw = a[1], a[2], a[3], a[4]
  local bx, by, bz, bw = b[1], b[2], b[3], b[4]
  if ax * bx + ay * by + az * bz + aw * bw < 0 then bx, by, bz, bw = -bx, -by, -bz, -bw end
  local u = 1 - t
  local x, y, z, w = ax * u + bx * t, ay * u + by * t, az * u + bz * t, aw * u + bw * t
  local L = sqrt(x * x + y * y + z * z + w * w)
  if L < 1e-9 then x, y, z, w, L = 0, 0, 0, 1, 1 end
  x, y, z, w = x / L, y / L, z / L, w / L
  local sx, sy, sz = a[5] * u + b[5] * t, a[6] * u + b[6] * t, a[7] * u + b[7] * t
  o[1], o[2], o[3] = (1 - 2 * (y * y + z * z)) * sx, (2 * (x * y - z * w)) * sy, (2 * (x * z + y * w)) * sz
  o[5], o[6], o[7] = (2 * (x * y + z * w)) * sx, (1 - 2 * (x * x + z * z)) * sy, (2 * (y * z - x * w)) * sz
  o[9], o[10], o[11] = (2 * (x * z - y * w)) * sx, (2 * (y * z + x * w)) * sy, (1 - 2 * (x * x + y * y)) * sz
  o[4], o[8], o[12] = a[8] * u + b[8] * t, a[9] * u + b[9] * t, a[10] * u + b[10] * t
  return o
end

-- the leg's joints relative to the joint it hangs from, posed now -> { [k] = decomposed }
local function capture(sk, l)
  local S = sk.mul34 and sk or require("src.colosseum.Skeleton")
  local par = sk.joints[l.hip] and sk.joints[l.hip].parent
  local pw = par and par > 0 and sk.world[par]
  local inv = pw and S.inverse34(pw) or { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
  local out, tmp = {}, {}
  for k = l.hip, l.hipEnd do
    local w = sk.world[k]
    if w then S.mul34(tmp, inv, w); out[k] = decomp(tmp) end
  end
  return out, par
end
C.capture = capture

-- the key poses for a rig from sampled clips (tracks = { { c = clip entry, T = C.track(...) } }); hipH = the hip height
-- (over the ground) the walk stands at (the idle's, or a sitter's standing height) -> keys | nil, why
function C.keys(sk, rig, tracks, ref, hipH, kind)
  kind = kind or "walk"
  local reach = C.KEY_REACH[kind] or 0.75
  local n = #rig.legs
  if n < C.KEY_MIN_LEGS then return nil, "legs" end
  local g = rig.ground or 0
  -- the idle's own feet (rel. hips)
  sk:pose(tracks.idle, 0)
  local idleZ, idleX = {}, {}
  do
    local hx, hz = 0, 0
    for _, l in ipairs(rig.legs) do local h = sk.world[l.hip]; hx, hz = hx + h[4] / n, hz + h[12] / n end
    for i, l in ipairs(rig.legs) do local f = sk.world[l.foot]; idleZ[i], idleX[i] = f[12] - hz, f[4] - hx end
  end
  local best = {}
  for i = 1, n do best[i] = { F = { s = -huge }, B = { s = -huge }, U = { s = -huge } } end
  local why = "upright"
  for _, tk in ipairs(tracks) do
    local T = tk.T
    for k = 1, T.N do
      local hy = T.hips[k][2] - g
      if T.ang[k] <= C.KEY_UPRIGHT and hy >= C.KEY_HIP[1] * hipH and hy <= C.KEY_HIP[2] * hipH then
        why = "plant"
        -- the feet's heights (x leg over the idle's)
        local dys, down = {}, 0
        for i, l in ipairs(rig.legs) do
          local L = max(0.5, l.len or 1)
          dys[i] = (T.feet[i][k][2] - ref.foot[i]) / L
          if dys[i] < C.KEY_OTHERS then down = down + 1 end
        end
        for i, l in ipairs(rig.legs) do
          local L = max(0.5, l.len or 1)
          local p = T.feet[i][k]
          local dz, dx = (p[3] - idleZ[i]) / L, abs(p[1] - idleX[i]) / L
          local othersDown = down - ((dys[i] < C.KEY_OTHERS) and 1 or 0) >= n - 1 - (n >= 4 and 1 or 0) -- (a quadruped: one other foot may be up)
          if othersDown and dx <= C.KEY_SPLAY and dys[i] > -C.PEN then
            local b = best[i]
            local upright = 1 - T.ang[k] / C.KEY_UPRIGHT
            if dys[i] <= C.KEY_PLANT and abs(dz) <= reach then
              -- forward / back: the furthest, the more upright the better
              local sF, sB = dz + 0.1 * upright, -dz + 0.1 * upright
              if sF > b.F.s then b.F = { s = sF, tk = tk, k = k, dz = dz } end
              if sB > b.B.s then b.B = { s = sB, tk = tk, k = k, dz = dz } end
            elseif dys[i] >= C.KEY_LIFT[1] and dys[i] <= C.KEY_LIFT[2] and abs(dz) <= 0.5 * reach then
              local sU = min(dys[i], 0.35) - 0.3 * abs(dz) + 0.1 * upright
              if sU > b.U.s then b.U = { s = sU, tk = tk, k = k, dz = dz, dy = dys[i] } end
            end
          end
        end
      end
    end
  end
  local keys = { legs = {}, kind = kind }
  local sweeps = {}
  for i, l in ipairs(rig.legs) do
    local b = best[i]
    if not (b.F.tk and b.B.tk) then return nil, why end
    if b.F.dz - b.B.dz < C.KEY_SWEEP then return nil, "sweep" end
    sweeps[#sweeps + 1] = (b.F.dz - b.B.dz) * max(0.5, l.len or 1)
  end
  -- capture each key's leg pose (the clip posed at that frame)
  for i, l in ipairs(rig.legs) do
    local b = best[i]
    local leg = { src = {} }
    for _, key in ipairs({ "F", "B", "U" }) do
      local e = b[key]
      if e.tk then
      local frame = (e.k - 1) * e.tk.T.step
      sk:pose(e.tk.c.clip, frame)
      leg[key], leg.parent = capture(sk, l)
      leg.src[key] = { ix = e.tk.c.ix, role = e.tk.c.role, frame = frame }
      end
    end
    if not leg.U then keys.genLift = (keys.genLift or 0) + 1 end -- no lifted pose in the clips: the swing lifts the leg (FollowGait's lift)
    leg.sweep = (b.F.dz - b.B.dz) * max(0.5, l.len or 1)
    leg.lift = b.U.dy or 0
    keys.legs[i] = leg
  end
  sk:pose(nil, 0)
  table.sort(sweeps)
  keys.sweep = sweeps[math.floor((#sweeps + 1) / 2)]
  keys.stride = 2 * keys.sweep -- (a duty of one half: the body passes over a planted foot while the other swings)
  return keys
end

-- the runtime's survey of a field model (FieldActor.model) -> a coroutine-friendly job: job() steps until it returns
-- the result (cached per model file for the session). info = the .pkx model row (its motion rows name the roles).
local MOT = { [0] = "idle", [1] = "entry", [2] = "phys", [3] = "phys2", [4] = "spec", [5] = "spec2", [6] = "status", [7] = "atk7",
  [8] = "hit", [9] = "hit+faint", [10] = "faint" }
C.MOT = MOT
function C.clipList(m, info)
  local FA = require("src.colosseum.field.FieldActor")
  local rec = m.rec or {}
  local eyes = {}
  for _, v in pairs(rec.eyes or {}) do eyes[v] = true end
  local roles = {}
  for mi = 0, 16 do
    local row = info and info.mot and info.mot[mi]
    if row and row.a then for _, ai in ipairs(row.a) do roles[ai + 1] = roles[ai + 1] or (MOT[mi] or ("m" .. mi)) end end
  end
  local list = {}
  for ci = 1, m.anims and #m.anims.clips or 0 do
    if not eyes[ci] then list[#list + 1] = { ix = ci, clip = FA.clip(m, ci), role = roles[ci] or "unused" } end
  end
  return list
end
function C.standOf(m, sk, rig, list, idleIx, idleClip, dex) -- fgait2: FollowStand's search with the model's skin reader
  local skin = m.mesh.skin
  if not (skin.basePtr and skin.skinPtr and skin.n) then return nil, "no skin" end
  local ffi = require("ffi")
  local vf, sp = ffi.cast("const float*", skin.basePtr), skin.skinPtr
  local function getV(v)
    local o, s = v * 7, v * 8
    return vf[o], vf[o + 1], vf[o + 2], sp[s], sp[s + 1], sp[s + 2], sp[s + 3], sp[s + 4], sp[s + 5], sp[s + 6], sp[s + 7]
  end
  return require("src.colosseum.follow.FollowStand").find(sk, rig, list, idleIx, idleClip, dex, getV, skin.n, coroutine.running() and coroutine.yield or nil)
end
function C.job(m, info, rig, code, idleIx, idleClip, opts)
  local key = (m.rec and m.rec.file or tostring(m)) .. "|" .. tostring(idleIx)
  if C.cache[key] ~= nil then local r = C.cache[key]; return function() return r end end
  local sk = m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  if not (C.ENABLED and sk and rig) then return function() return { why = "no skeleton" } end end
  local co = coroutine.create(function()
    local list = C.clipList(m, info)
    local res = C.survey(sk, rig, list, idleIx, idleClip, code, coroutine.yield, opts)
    if opts and opts.stand and not res.walk then -- fgait2: a sitter's standing frame (follow/FollowStand)
      local okS, s, why = pcall(C.standOf, m, sk, rig, list, idleIx, idleClip, opts.dex)
      if okS then res.stand, res.standWhy = s, why else res.standWhy = tostring(s) end
    end
    sk:pose(nil, 0)
    return res
  end)
  local done
  return function(budget)
    if done then return done end
    local t0 = os.clock()
    repeat
      local ok, r = coroutine.resume(co)
      if not ok then done = { why = "error " .. tostring(r) }; C.lastError = tostring(r)
      elseif coroutine.status(co) == "dead" then done = r or { why = "none" } end
    until done or (budget and os.clock() - t0 >= budget)
    if done then
      C.cache[key] = done
      C.stats.surveys = C.stats.surveys + 1
      if done.walk or done.keys then C.stats.walks = C.stats.walks + 1 else C.stats.fallbacks = C.stats.fallbacks + 1 end
    end
    C.stats.ms = C.stats.ms + (os.clock() - t0) * 1000
    return done
  end
end

-- pure: the clip frame for a window and a phase 0..1
function C.frameAt(win, phase)
  return win.f0 + (phase % 1) * max(1, win.f1 - win.f0)
end

return C
