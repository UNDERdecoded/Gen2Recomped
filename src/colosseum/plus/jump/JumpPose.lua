-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46.2): the JUMP ANIMATION - an ORIGINAL procedural pose set solved on the
-- character's OWN skeleton at run time (WES's field model has no crouch / hop / landing clip: only idle / walk / run and
-- the talk / snag clips - logged by the kit's J1CLIPS probe; no clip from anywhere is used).
--
-- Like hm/WesPush34 (the STRENGTH push pose), the body parts are found from the joints themselves: the HEAD = the highest
-- joint, the HANDS = the leaf joints farthest out to each side between knee and head height (each ARM = the chain up to
-- the shoulder), the FEET = the lowest leaf joint each side (each LEG = the chain up to the hip), the SPINE = the joint on
-- the head's chain near waist height. Five KEY POSES are solved once per model file (cached by the file name: the field
-- rebuilds its models every room) by a small coordinate-descent IK over the arms' / legs' rotation channels:
--   CROUCH  knees bent (the feet drawn up 0.16 H under a lowered body), arms swung back, the body leaning in
--   LAUNCH  legs straight, arms flung up and forward
--   TUCK    knees drawn up at the top of the arc, arms forward
--   FALL    legs reaching down, arms out to the sides for balance
--   LAND    a deeper squash, arms forward and down
-- Skeleton.pose calls `chanHook` after the clip's channels (the anchored line STRENGTH r2 added); our hook chains to any
-- hook already there (WesPush34's) and blends the pose of the moment (M.set: two key poses and a mix) over the clip by a
-- weight. The leg IK (SkeletonIK) is held off while a jump pose shows (it would plant the feet back on the floor).

local M = {}
M.stats = { solved = 0, failed = 0, hooks = 0, why = nil, cached = 0 }
M.byFile = {}                                   -- model file -> solved poses (or false)
M.live = setmetatable({}, { __mode = "k" })     -- skeleton -> { P = poses, a, b, k, w }
M.ORDER = { "crouch", "launch", "tuck", "fall", "land", "stride", "sit", "cling", "sitw", "perch", "hold", "glide", "glideflare" } -- jump2: + stride; ride2: + sit, cling

local abs, sqrt, max, min = math.abs, math.sqrt, math.max, math.min

local function pos(w) return w[4], w[8], w[12] end
local function snap(chan) local o = {}; for i, c in ipairs(chan) do o[i] = { c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9] } end; return o end
local function load(chan, s) for i, c in ipairs(s) do local d = chan[i]; for k = 1, 9 do d[k] = c[k] end end end
local function evalWith(skel, base, off)
  load(skel.chan, base)
  for j, d in pairs(off) do
    local c = skel.chan[j]
    c[1], c[2], c[3] = c[1] + d[1], c[2] + d[2], c[3] + d[3]
    if d[4] then c[4], c[5], c[6] = c[4] + d[4], c[5] + d[5], c[6] + d[6] end
  end
  skel:_compute()
end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function merged(a, b)
  local o = {}
  for k, v in pairs(a) do o[k] = v end
  for k, v in pairs(b) do o[k] = v end
  return o
end

-- the key poses' targets (H units; arms: from the shoulder, x outward; legs: from the stance foot)
-- `dip`: the share of the model's own deep crouch (M.findDip) its lower body takes in this key (the disc clip's knees, hips
-- and back; the arms stay ours) - used when the model has one; otherwise the lean + the legs' IK make the crouch
M.KEYS = {
  crouch = { lean = 0.34, hand = { 0.08, -0.36, -0.14 }, foot = { 0, 0.15, 0.03 }, dip = 0.42 },
  launch = { lean = -0.06, hand = { 0.07, 0.31, 0.13 }, hand_l = { 0.09, 0.26, 0.17 }, hand_r = { 0.06, 0.33, 0.10 }, foot = { 0, -0.01, -0.06 }, foot_l = { 0, 0.03, -0.02 }, foot_r = { 0, -0.01, -0.09 } }, -- ride2: one arm and one leg ahead, not a mirror image
  tuck = { lean = 0.16, hand = { 0.13, -0.04, 0.24 }, hand_l = { 0.16, 0.00, 0.20 }, hand_r = { 0.11, -0.07, 0.25 }, foot = { 0, 0.25, 0.10 }, foot_l = { 0, 0.26, 0.12 }, foot_r = { 0, 0.21, 0.05 } }, -- ride2
  fall = { lean = 0.05, hand = { 0.30, 0.08, 0.05 }, hand_l = { 0.29, 0.13, 0.03 }, hand_r = { 0.29, 0.06, 0.08 }, foot = { 0, 0.07, 0.07 }, foot_l = { 0, 0.05, 0.09 }, foot_r = { 0, 0.10, 0.03 } }, -- ride2
  land = { lean = 0.40, hand = { 0.13, -0.22, 0.19 }, foot = { 0, 0.19, 0.04 }, dip = 0.58 },
  -- jump2: the STRIDE of a running leap (layered over launch / tuck on a forward jump): the lead knee up and forward, the
  -- trailing leg back, the arms opposite (the far arm forward)
  stride = { lean = 0.14, hand = { 0.08, 0.04, 0.05 }, hand_l = { 0.07, -0.06, -0.20 }, hand_r = { 0.07, 0.14, 0.24 },
    foot = { 0, 0.12, 0 }, foot_l = { 0, 0.24, 0.18 }, foot_r = { 0, 0.08, -0.17 } },
  -- ride2: astride a POKeMON's back (hm/Ride2): SIT = the knees out and forward, the hands on its neck; CLING = held close, the
  -- arms up round its neck, the knees in
  sit = { lean = 0.12, hand = { -0.03, -0.20, 0.23 }, foot = { 0.17, 0.21, 0.08 } },
  --   SITW = on a broad back, the legs out to the sides; PERCH = on a back too wide to straddle: sat on it, the knees up before
  --   him, leaning on his hands; HOLD = on a small one: he lies along it, arms round its neck, the legs trailing (hm/Ride2 tips the body)
  sitw = { lean = 0.14, hand = { 0.00, -0.23, 0.21 }, foot = { 0.29, 0.29, 0.08 } },
  perch = { lean = 0.04, hand = { 0.13, -0.31, -0.07 }, foot = { 0.09, 0.40, 0.25 }, foot_l = { 0.10, 0.42, 0.20 }, foot_r = { 0.08, 0.38, 0.29 } },
  hold = { lean = -0.12, hand = { 0.03, 0.12, 0.23 }, foot = { 0.05, 0.00, -0.02 }, foot_l = { 0.05, 0.02, -0.06 } },
  -- glide1: under the glider - both hands on the bar before his face, the legs trailing; FLARE = the feet swung forward to land
  glide = { lean = -0.04, hand = { 0.06, 0.17, 0.23 }, bar = { 0.25, 1.00, 0.24 }, foot = { -0.01, 0.05, -0.17 }, foot_l = { -0.01, 0.03, -0.20 }, foot_r = { -0.01, 0.09, -0.13 } },
  glideflare = { lean = 0.02, hand = { 0.06, 0.24, 0.19 }, bar = { 0.25, 1.09, 0.20 }, foot = { 0.01, 0.09, 0.17 }, foot_l = { 0.01, 0.06, 0.12 }, foot_r = { 0.01, 0.12, 0.21 } },
  cling = { lean = 0.22, hand = { -0.05, 0.10, 0.26 }, foot = { 0.13, 0.20, 0.15 } },
}
M.ITER = 60
M.SHOULDER = 0.78 -- glide1: H units

-- coordinate descent over the rotation channels of `js` so the world position of joint `e` reaches (tx, ty, tz)
local function ik(skel, base, fixed, js, e, tx, ty, tz, lim, wy)
  local off = {}
  for _, j in ipairs(js) do off[j] = { 0, 0, 0 } end
  local function err()
    evalWith(skel, base, merged(fixed, off))
    local x, y, z = pos(skel.world[e])
    return (x - tx) ^ 2 + (y - ty) ^ 2 * (wy or 1) + (z - tz) ^ 2
  end
  local ev, step = err(), 0.45
  for _ = 1, M.ITER do
    local improved = false
    for _, j in ipairs(js) do
      for ch = 1, 3 do
        for _, sgn in ipairs({ 1, -1 }) do
          local o = off[j][ch]
          off[j][ch] = o + step * sgn
          if abs(off[j][ch]) > lim then off[j][ch] = o else
            local e2 = err()
            if e2 < ev then ev, improved = e2, true else off[j][ch] = o end
          end
        end
      end
    end
    if not improved then step = step * 0.5; if step < 0.012 then break end end
  end
  return off, sqrt(ev)
end

-- the body parts of a skeleton at its stance (base channels) -> parts | nil, why
function M.parts(skel, base)
  local n = skel.n
  load(skel.chan, base)
  skel:_compute()
  local W = skel.world
  local head, hy, minY = nil, -1e9, 1e9
  for i = 1, n do local _, y = pos(W[i]); if y > hy then head, hy = i, y end; if y < minY then minY = y end end
  local H = hy - minY
  if H <= 0 then return nil, "flat skeleton" end
  local kids = {}
  for i = 1, n do local p = skel.joints[i].parent; if p and p > 0 then kids[p] = (kids[p] or 0) + 1 end end
  local hand, feet = {}, {}
  -- glide1: an arm begins at the SHOULDER. Wes's coat tail hangs farther out than his left hand: it was taken for the hand (the
  -- left arm hung down in every pose, the coat stuck out). A leaf whose chain begins lower is only taken when no arm is found.
  local high = {}
  for i = 1, n do
    if not kids[i] then
      local x = pos(W[i])
      local j, top = skel.joints[i].parent, nil
      while j and j > 0 do local jx, jy = pos(W[j]); if abs(jx) < abs(x) * 0.15 then break end; top = jy; j = skel.joints[j].parent end
      if top and top > minY + H * M.SHOULDER then high[i] = true; high[x > 0 and "l" or "r"] = true end
    end
  end
  local function arm(i, x) return M.OLD_HANDS or high[i] or not high[x > 0 and "l" or "r"] end
  for i = 1, n do
    if not kids[i] then
      local x, y = pos(W[i])
      if arm(i, x) and y > minY + H * 0.3 and y < hy - H * 0.05 then
        if x > 0 and (not hand.l or x > hand.lx) then hand.l, hand.lx = i, x end
        if x < 0 and (not hand.r or x < hand.rx) then hand.r, hand.rx = i, x end
      end
      if y < minY + H * 0.12 then
        if x > 0 and (not feet.l or y < feet.ly) then feet.l, feet.ly = i, y end
        if x < 0 and (not feet.r or y < feet.ry) then feet.r, feet.ry = i, y end
      end
    end
  end
  if not (hand.l and hand.r) then return nil, "no hands" end
  if not (feet.l and feet.r) then return nil, "no feet" end
  local function armChain(h)
    local out, reach = {}, abs((pos(W[h])))
    local j = skel.joints[h].parent
    while j and j > 0 do
      if abs((pos(W[j]))) < reach * 0.15 then break end
      table.insert(out, 1, j)
      j = skel.joints[j].parent
    end
    return out
  end
  local function legChain(fj)
    local js, j = {}, skel.joints[fj].parent
    while j and j > 0 do
      local _, y = pos(W[j])
      table.insert(js, 1, j)
      if y > minY + H * 0.42 then break end
      j = skel.joints[j].parent
    end
    return js
  end
  local arms = { l = armChain(hand.l), r = armChain(hand.r) }
  if #arms.l == 0 or #arms.r == 0 then return nil, "no arm chain" end
  local legs = { l = legChain(feet.l), r = legChain(feet.r) }
  local spine, sd
  do
    local j = skel.joints[head].parent
    while j and j > 0 do
      local _, y = pos(W[j])
      local d = abs(y - (minY + H * 0.55))
      if not sd or d < sd then spine, sd = j, d end
      j = skel.joints[j].parent
    end
  end
  -- the lean channel: the spine channel that moves the head forward (+z) most
  local leanCh, leanSgn
  if spine then
    local hx0, hy0, hz0 = pos(W[head])
    local bz
    for ch = 1, 3 do
      for _, sgn in ipairs({ 1, -1 }) do
        local o2 = { [spine] = { 0, 0, 0 } }
        o2[spine][ch] = 0.3 * sgn
        evalWith(skel, base, o2)
        local _, y, z = pos(skel.world[head])
        local score = (z - hz0) - abs(y - hy0) * 0.3
        if not bz or score > bz then leanCh, leanSgn, bz = ch, sgn, score end
      end
    end
    if not bz or bz < H * 0.02 then leanCh = nil end
  end
  load(skel.chan, base)
  skel:_compute()
  -- every joint of an arm (the chain and what hangs from it: hands, fingers)
  local armSet = {}
  for _, side in ipairs({ "l", "r" }) do for _, j in ipairs(arms[side]) do armSet[j] = true end end
  for i = 1, n do local p = skel.joints[i].parent; if p and p > 0 and armSet[p] then armSet[i] = true end end
  return { H = H, minY = minY, head = head, hand = hand, feet = feet, arms = arms, legs = legs, spine = spine, leanCh = leanCh, leanSgn = leanSgn, armSet = armSet }
end

-- the model's own DEEP CROUCH, if a clip has one (Wes's clip 8, the pick-up kneel: the head drops ~35 % with the feet on
-- the floor): its channels at the lowest frame -> chan snapshot, clip index, frame, drop (H units) | nil
function M.findDip(m, skel, base)
  local FA = require("src.colosseum.field.FieldActor")
  local n = m and m.anims and #m.anims.clips or 0
  if n == 0 then return nil end
  load(skel.chan, base); skel:_compute()
  local hy0, ly0 = -1e9, 1e9
  for j = 1, skel.n do local y = skel.world[j][8]; if y > hy0 then hy0 = y end; if y < ly0 then ly0 = y end end
  local H = hy0 - ly0
  local best
  for ci = 1, n do
    local c = FA.clip(m, ci)
    if c and (c.frames or 0) >= 8 then
      for s = 0, 24 do
        local fr = (c.frames - 1) * s / 24
        skel:pose(c, fr)
        local hy, ly = -1e9, 1e9
        for j = 1, skel.n do local y = skel.world[j][8]; if y > hy then hy = y end; if y < ly then ly = y end end
        local drop = (hy0 - hy) / H
        if drop >= 0.2 and drop <= 0.5 and ly > ly0 - 0.25 * H and (not best or drop > best.drop) then best = { clip = ci, frame = fr, drop = drop } end
      end
    end
  end
  if not best then load(skel.chan, base); skel:_compute(); return nil end
  -- the channels of that frame (no hook: the clip alone)
  local hook0 = skel.chanHook
  skel.chanHook = nil
  skel:pose(FA.clip(m, best.clip), best.frame)
  skel.chanHook = hook0
  best.chan = snap(skel.chan)
  load(skel.chan, base); skel:_compute()
  return best
end

-- one key pose -> off { [joint] = { r1, r2, r3 } }, the worst IK error (H units)
function M.solveKey(skel, base, P, key, dipDelta)
  local K = M.KEYS[key]
  local H = P.H
  local off = {}
  local useDip = dipDelta and K.dip
  if useDip then
    for i, d in pairs(dipDelta) do
      if not P.armSet[i] then off[i] = { d[1] * K.dip, d[2] * K.dip, d[3] * K.dip, d[4] * K.dip, d[5] * K.dip, d[6] * K.dip } end
    end
  elseif P.spine and P.leanCh then
    off[P.spine] = { 0, 0, 0 }
    off[P.spine][P.leanCh] = K.lean * P.leanSgn
  end
  local worst = 0
  for _, side in ipairs({ "l", "r" }) do
    evalWith(skel, base, off)
    local sx, sy, sz = pos(skel.world[P.arms[side][1]])
    local out = (sx >= 0) and 1 or -1
    local kh = K["hand_" .. side] or K.hand -- jump2: a key may pose each side apart (the stride)
    local tx, ty, tz = sx + out * kh[1] * H, sy + kh[2] * H, sz + kh[3] * H
    if K.bar then tx, ty, tz = out * K.bar[1] * H, P.minY + K.bar[2] * H, K.bar[3] * H end -- glide1: both hands on one level bar (H units: half its grip, its height, before him)
    local o, e = ik(skel, base, off, P.arms[side], P.hand[side], tx, ty, tz, 2.6)
    for j, v in pairs(o) do off[j] = v end
    worst = max(worst, e / H)
  end
  for _, side in ipairs({ "l", "r" }) do
    local js = P.legs[side]
    if js and #js > 0 and not useDip then
      evalWith(skel, base, {})
      local fx, fy, fz = pos(skel.world[P.feet[side]])
      local kf = K["foot_" .. side] or K.foot -- jump2
      local o, e = ik(skel, base, off, js, P.feet[side], fx + (fx >= 0 and 1 or -1) * kf[1] * H, fy + kf[2] * H, fz + kf[3] * H, 2.2, 2)
      for j, v in pairs(o) do off[j] = v end
      worst = max(worst, e / H)
    end
  end
  load(skel.chan, base)
  skel:_compute()
  return off, worst
end

-- a coroutine-friendly solve of every key pose of an actor's model (yields between poses when `co` is true)
function M.solveAll(skel, base, co, dip)
  local P, why = M.parts(skel, base)
  if not P then return nil, why end
  local out = { base = base, H = P.H, parts = P, keys = {}, err = {}, dip = dip and { clip = dip.clip, frame = dip.frame, drop = dip.drop } or nil }
  local delta
  if dip and dip.chan then
    delta = {}
    for i, c in ipairs(dip.chan) do
      local b = base[i]
      local d = { wrap(c[1] - b[1]), wrap(c[2] - b[2]), wrap(c[3] - b[3]), c[4] - b[4], c[5] - b[5], c[6] - b[6] }
      if math.abs(d[1]) + math.abs(d[2]) + math.abs(d[3]) + math.abs(d[4]) + math.abs(d[5]) + math.abs(d[6]) > 1e-5 then delta[i] = d end
    end
  end
  for _, k in ipairs(M.ORDER) do
    local off, e = M.solveKey(skel, base, P, k, delta)
    out.keys[k], out.err[k] = off, e
    if co then coroutine.yield() end
  end
  return out
end

-- the skeleton of a field actor
function M.skeletonOf(actor)
  local m = actor and actor.m and actor.m.mesh
  local sk = m and m.skin
  return sk and sk.skeleton or nil
end
local function fileOf(actor) return actor and actor.m and actor.m.rec and actor.m.rec.file or nil end

-- the hook (Skeleton.pose): the previous hook first, then our pose of the moment
local function hook(skel, chan, clip, frame)
  local L = M.live[skel]
  if L and L.prev and L.prev ~= hook then pcall(L.prev, skel, chan, clip, frame) end
  if not (L and L.P and (L.w or 0) > 0.001) then
    if skel._j1ik ~= nil then skel.ik, skel._j1ik = skel._j1ik or nil, nil end
    return
  end
  if skel.ik then skel._j1ik, skel.ik = skel.ik, nil elseif skel._j1ik == nil then skel._j1ik = false end
  M.stats.hooks = M.stats.hooks + 1
  local P, w = L.P, L.w
  local A, B, k = P.keys[L.a or "crouch"], P.keys[L.b or L.a or "crouch"], L.k or 0
  local C, kc = L.c and P.keys[L.c], L.kc or 0 -- jump2: a third key layered over the a/b mix (the reach for the ground)
  if not C or kc <= 0 then C = nil end
  for i, c in ipairs(chan) do
    local b = P.base[i]
    if b then
      local oa, ob, oc = A and A[i], B and B[i], C and C[i]
      for q = 1, ((oa and oa[4]) or (ob and ob[4]) or (oc and oc[4])) and 6 or 3 do
        local va, vb = oa and oa[q] or 0, ob and ob[q] or 0
        local v = va + (vb - va) * k
        if C then v = v + ((oc and oc[q] or 0) - v) * kc end
        local want = b[q] + v
        c[q] = c[q] + (want - c[q]) * w
      end
    end
  end
  -- jump2: the whole-body lean (the spine's forward channel; + = forward), over the pose
  local pp = P.parts
  if (L.lean or 0) ~= 0 and pp and pp.spine and pp.leanCh and chan[pp.spine] then
    local c = chan[pp.spine]
    c[pp.leanCh] = c[pp.leanCh] + L.lean * pp.leanSgn * w
  end
  M.follow(L, chan)
end

-- ride2 (user 2026-12-30: "a better jump animation for wes ... and a smoother jump while keeping the same height"): the joints
-- FOLLOW the pose with a little weight of their own (M.soft: per second; the arms, last in line, a touch slower) instead of
-- standing in it at once: no key is ever snapped to, and the limbs swing through. One step a frame however often it is posed.
M.SOFT, M.SOFT_ARM = 26, 17
function M.follow(L, chan)
  local t = love and love.timer and love.timer.getTime and love.timer.getTime() or nil
  local S = L.soft
  if not (L.smooth and t) then L.soft = nil; return end
  if not S or t - S.t > 0.25 then -- (just begun: from what is on screen)
    S = { t = t }
    for i, c in ipairs(chan) do S[i] = { c[1], c[2], c[3] } end
    L.soft = S
    return
  end
  local dt = t - S.t
  S.t = t
  local kb, ka = 1 - math.exp(-dt * M.SOFT), 1 - math.exp(-dt * M.SOFT_ARM)
  local arm = L.P and L.P.parts and L.P.parts.armSet or {}
  for i, c in ipairs(chan) do
    local s = S[i]
    if s then
      local k = arm[i] and ka or kb
      for q = 1, 3 do
        local d = wrap(c[q] - s[q])
        s[q] = s[q] + d * k
        c[q] = s[q]
      end
    end
  end
end
-- the follow-through on (a jump) or off (every other pose is shown as it is)
function M.smooth(actor, on)
  local skel = M.skeletonOf(actor)
  local L = skel and M.live[skel]
  if L then L.smooth = on or nil; if not on then L.soft = nil end end
end
M.hook = hook

-- is the actor's pose set ready (true), being solved (nil), or impossible (false)?
-- `stanceClip`: the idle clip (its first frame is the stance)
function M.prepare(actor, stanceClip)
  local skel = M.skeletonOf(actor)
  if not skel then M.stats.why = "no skeleton"; return false end
  local file = fileOf(actor) or tostring(skel)
  local P = M.byFile[file]
  if P == false then return false end
  if P and P.n == skel.n then
    M.attach(skel, P)
    return true
  end
  -- solve in a coroutine, one key pose per call (M.prepare is called every frame until ready)
  local job = M.jobs and M.jobs[file]
  M.jobs = M.jobs or {}
  if not job then
    local snapBase, dip
    local ok = pcall(function() skel:pose(stanceClip or nil, 0); snapBase = snap(skel.chan) end)
    if not ok or not snapBase then M.byFile[file] = false; return false end
    if M.USE_DIP ~= false then local okD, d = pcall(M.findDip, actor.m, skel, snapBase); if okD then dip = d end end
    job = { co = coroutine.create(function() return M.solveAll(skel, snapBase, true, dip) end), skel = skel }
    M.jobs[file] = job
  end
  local ok, res, why = coroutine.resume(job.co)
  if not ok then M.byFile[file] = false; M.jobs[file] = nil; M.stats.failed = M.stats.failed + 1; M.stats.why = tostring(res); return false end
  if coroutine.status(job.co) == "dead" then
    M.jobs[file] = nil
    if res then res.n = skel.n; M.byFile[file] = res; M.stats.solved = M.stats.solved + 1; M.attach(skel, res); return true end
    M.byFile[file] = false; M.stats.failed = M.stats.failed + 1; M.stats.why = tostring(why)
    return false
  end
  return nil
end

-- put our hook on a skeleton (chained to the one there)
function M.attach(skel, P)
  local L = M.live[skel]
  if not L then L = { w = 0 }; M.live[skel] = L end
  L.P = P
  if skel.chanHook ~= hook then L.prev = skel.chanHook; skel.chanHook = hook end
end

-- the pose of the moment for an actor: key a -> key b by k (0..1), weight w (0 = the clip alone)
-- jump2: optional c, kc (a third key over the mix) and lean (radians, + = forward)
function M.set(actor, a, b, k, w, c, kc, lean)
  local skel = M.skeletonOf(actor)
  local L = skel and M.live[skel]
  if skel and not L then
    -- a new skeleton of a solved model (the field rebuilds its models every room): attach the cached set
    local P = M.byFile[fileOf(actor) or ""]
    if P and P.n == skel.n then M.attach(skel, P); L = M.live[skel] end
  end
  if not L then return false end
  if skel.chanHook ~= hook then L.prev = skel.chanHook; skel.chanHook = hook end
  L.a, L.b, L.k, L.w = a, b or a, max(0, min(1, k or 0)), max(0, min(1, w or 0))
  L.c, L.kc, L.lean = c, max(0, min(1, kc or 0)), max(-0.5, min(0.5, lean or 0)) -- jump2
  return true
end

-- jump2: the AIR pose from the motion itself (a steered flight has no fixed length): vy (u/s, + = up), tAir (s since the
-- take-off), ttl (s to the landing) -> a, b, k, c, kc. Spring out of the crouch (0.09 s) -> LAUNCH while rising fast ->
-- TUCK at the apex -> FALL as it drops; the last 0.13 s reach for the ground (the LAND key layered in).
M.VY = 4 * 30 / 0.66 -- (JumpPhys.VY: kept here so this file stays free of the planner)
M.SPRING = 0.09
M.REACH = 0.13
function M.airPose(vy, tAir, ttl, fwd)
  local e = M.ease
  local r = vy / M.VY
  local r1 = 1 - M.SPRING * 8 * 30 / (0.66 * 0.66) / M.VY -- the rise share at the spring's end
  local a, b, k
  if tAir < M.SPRING then a, b, k = "crouch", "launch", e(tAir / M.SPRING)
  elseif r > 0 then a, b, k = "launch", "tuck", e((r1 - r) / r1)
  else a, b, k = "tuck", "fall", e(-r / 0.7) end
  local kc = 0
  if ttl and ttl < M.REACH and tAir >= M.SPRING then kc = e(1 - ttl / M.REACH) * 0.45 end
  -- jump2: a forward jump strides through the top of the arc (none at the take-off / the landing: the land reach owns C)
  local rc = r + 0.05 -- (the peak just past the apex; gone by r -0.55, before the reach for the ground)
  local ks = max(0, min(1, fwd or 0)) * M.STRIDE * max(0, 1 - abs(rc) / (rc > 0 and 0.7 or 0.5))
  if kc <= 0 and ks > 0.001 and tAir >= M.SPRING then return a, b, k, "stride", e(ks) end
  return a, b, k, "land", kc
end
M.STRIDE = 0.85
function M.clear(actor) return M.set(actor, "crouch", "crouch", 0, 0) end

-- the body height of an actor's solved model (model units) or nil
function M.heightOf(actor)
  local P = M.byFile[fileOf(actor) or ""]
  return P and P.H or nil
end

-- smooth 0..1
function M.ease(u) u = max(0, min(1, u)); return u * u * (3 - 2 * u) end

-- the pose along a jump: phase "crouch" (u 0..1), "air" (u 0..1 of the flight), "land" (u 0..1) -> a, b, k
function M.timeline(phase, u)
  local e = M.ease
  if phase == "crouch" then return "crouch", "crouch", 0, e(u) end -- (the weight eases in)
  if phase == "air" then
    if u < 0.16 then return "crouch", "launch", e(u / 0.16) end
    if u < 0.5 then return "launch", "tuck", e((u - 0.16) / 0.34) end
    if u < 0.86 then return "tuck", "fall", e((u - 0.5) / 0.36) end
    return "fall", "land", e((u - 0.86) / 0.14) * 0.35
  end
  if phase == "land" then
    if u < 0.35 then return "fall", "land", 0.35 + 0.65 * e(u / 0.35) end
    return "land", "land", 0
  end
  return "crouch", "crouch", 0
end

return M
