-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 1): THE GENERATED WALK. The model plays its own idle (the disc's clip, by reference);
-- on top of that pose the gait moves the skeleton's joints in WORLD space, after the forward pass and before the
-- skinning palette (Skeleton._palette is wrapped once: a skeleton carrying `follow1` gets the gait first):
--   * a LEG (FollowRig: hip joint + its subtree) swings about the hip's sideways axis, A sin(w) (forward = +z), and
--     lifts while it swings forward (L max(0, cos w)): planted feet push back, the swing foot clears the ground;
--   * the SPINE / TAIL chain (serpents, fish) turns about the vertical, joint after joint with a lag: a travelling wave;
--   * the BODY (bob, waddle roll, pitch lean, hop, squash) goes into the actor's model matrix (FollowGait.body).
-- The phase runs with the distance walked (one cycle per stride), so feet do not skate; floaters and fish also run on
-- the clock. walk -> run blends amplitude / frequency by the speed; idle fades the gait out (0.25 s).
-- SWIM (mode "surf" / "dive"): legs paddle (small, quick), the body sits low in the water (surf) or pitches into the
-- stroke (dive); fish and serpents undulate harder. Pure: no love.* (the tests pose synthetic skeletons).

local G = {}
G.ARM_SWING, G.HEAD_NOD, G.TAIL_SWAY = 22, 7, 12 -- FOLLOW r3: deg
G.PLANT_MAX = 0.25 -- FOLLOW r3: how far a planted leg may be set down to keep its sole on the ground (x leg)
G.MAX_CADENCE, G.MAX_SIN = 5, 0.72 -- FOLLOW r3: stride cycles a second at most; the widest swing (sin: 46 deg)
G.MAX_CADENCE_STUB = 9 -- FOLLOW r4: stub legs patter (quick short steps) rather than slide
G.STUB_STEP = true -- FOLLOW r4: stub feet step by moving (the kit's "before" sheets turn it off)
G.SIT_REACH, G.SIT_MAXLIFT, G.SIT_BLEND, G.SIT_TAIL = 0.85, 0.45, 0.3, 40 -- FOLLOW r3: a sitter's legs unfold to this share of their bones, the body rises at most this x height, stands / sits in ~0.3 s, the tail lifts (deg)
G.SIT_CLEAR = 0.07 -- FOLLOW r3: a sitter walking lifts its rump at least this x height
G.SIT_TAIL_CLEAR, G.SIT_LEG_MAXJ = 0.06, 16 -- FOLLOW r3: a sitter's tail joints kept this x height off the floor; legs with more joints than this are not unfolded
G.CROUCH, G.STAND_TO, G.STUB_LEG = 0.8, 0.88, 0.15 -- FOLLOW r4: hips below this x leg length = crouched; a croucher walks with its hips at this x; legs shorter than this x height are stubs (a waddle)
G._chainJ = {}
G.WADDLE_ROLL, G.WADDLE_SHIFT, G.WADDLE_YAW, G.WADDLE_HOP = 8, 0.04, 0, 0.035 -- FOLLOW r4: the stub waddle (deg, x width, deg, x height)
G.HOLD_LEGS = 1.5      -- FOLLOW r3: how fast the walk takes the legs over from the idle (x the walk blend)
G.SMALL_H = 7          -- FOLLOW r2: walkers shorter than this bounce on every step
G.SMALL_BOUNCE = 0.10  -- x height
G.SLITHER = 0.2       -- serpents: the side swing, x the body's width (or a quarter of its length)
G.SLITHER_YAW = 14     -- deg
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local rad = math.rad

-- per plan: leg swing (deg, walk / run), lift (x leg length), bob (x height), roll / pitch (deg), stride (x size),
-- wave (deg per joint), lag (rad per joint), hop (x height), squash
G.PLAN = {
  b = { swing = { 24, 36 }, lift = 0.32, bob = 0.04, roll = 3, pitch = 2, stride = 1.6, noLegs = { roll = 9, bob = 0.05, yaw = 6 } },
  q = { swing = { 22, 32 }, lift = 0.3, bob = 0.045, roll = 1.5, pitch = 2, stride = 1.25, trot = true, noLegs = { pitch = 6, bob = 0.05 } },
  m = { swing = { 18, 26 }, lift = 0.24, bob = 0.012, roll = 1, pitch = 1, stride = 0.9, alt = true, noLegs = { bob = 0.03, roll = 3, fast = 2 } },
  s = { wave = 13, lag = 0.85, bob = 0.0, stride = 1.2, yawBody = 4 },
  f = { wave = 11, lag = 0.7, bob = 0.04, stride = 1.4, hover = 0.35, clock = 0.6, pitch = 4, yawBody = 5 },
  h = { bob = 0.06, pitch = 8, roll = 3, stride = 2.0, hover = 0.25, clock = 0.45 },
  w = { bob = 0.05, pitch = 8, roll = 3, stride = 2.2, hover = 0.55, clock = 0.5, flap = 1.15 },
  l = { squash = 0.15, pitch = 5, stride = 0.8 },
  j = { hop = 0.2, squash = 0.12, stride = 1.3 },
}

-- 3x4 helpers (row-major, Skeleton's layout)
local function rotAbout(o, axis, a, px, py, pz, tx, ty, tz)
  local c, s = cos(a), sin(a)
  local r1, r2, r3, r4, r5, r6, r7, r8, r9
  if axis == 1 then r1, r2, r3, r4, r5, r6, r7, r8, r9 = 1, 0, 0, 0, c, -s, 0, s, c
  elseif axis == 2 then r1, r2, r3, r4, r5, r6, r7, r8, r9 = c, 0, s, 0, 1, 0, -s, 0, c
  else r1, r2, r3, r4, r5, r6, r7, r8, r9 = c, -s, 0, s, c, 0, 0, 0, 1 end
  o[1], o[2], o[3] = r1, r2, r3
  o[5], o[6], o[7] = r4, r5, r6
  o[9], o[10], o[11] = r7, r8, r9
  o[4] = px + (tx or 0) - (r1 * px + r2 * py + r3 * pz)
  o[8] = py + (ty or 0) - (r4 * px + r5 * py + r6 * pz)
  o[12] = pz + (tz or 0) - (r7 * px + r8 * py + r9 * pz)
  return o
end
G.rotAbout = rotAbout

local tmpT, tmpW = {}, {}
G._T2, G._T3, G._pys = {}, {}, {}
G.SWING_ANKLE = 0.6 -- FOLLOW r3: share of the hip's turn the ankle gives back in the swing
-- world[k] = T * world[k] for the subtree j..e
local function applySub(sk, j, e, T)
  local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
  local W = sk.world
  for k = j, min(e, sk.n) do
    local w = W[k]
    mul(tmpW, T, w)
    for q = 1, 12 do w[q] = tmpW[q] end
  end
end
G.applySub = applySub

-- a new gait state for a rig (FollowRig.analyze) and a plan letter
function G.new(rig, code, opts)
  local st = { rig = rig, code = G.PLAN[code] and code or "b", phase = 0, clock = 0, walk = 0, run = 0, mode = "land", scale = 1 }
  st.P = G.PLAN[st.code]
  st.legged = rig and rig.legs and #rig.legs >= 2 or false
  -- leg phases: biped 0 / 0.5 by side; quadruped trot (front-left with back-right); multi alternate by order
  if rig and rig.legs then
    for i, l in ipairs(rig.legs) do
      if st.code == "q" or (st.code ~= "b" and #rig.legs == 4) then
        l.phase = ((l.side < 0) == (l.front > 0)) and 0 or 0.5
      elseif st.code == "m" or #rig.legs > 4 then
        l.phase = (i % 2 == 0) and 0.5 or 0
      else
        l.phase = l.side < 0 and 0 or 0.5
      end
    end
  end
  -- FOLLOW r3: the HEAD's root (the head nods against the bob) and the TAIL's first joint behind the hips (it sways
  -- against the stride) - each only when its subtree holds no leg
  if rig and rig.legs and #rig.legs > 0 and rig.ends then
    local joints = rig.jointList
    local function holdsLeg(j) for _, l in ipairs(rig.legs) do if l.hip >= j and l.hip <= rig.ends[j] then return true end end; for _, a in ipairs(rig.arms or {}) do if a.joint >= j and a.joint <= rig.ends[j] then return true end end; return false end
    if rig.head and rig.parents then
      local hr = rig.head
      while true do
        local p = rig.parents[hr]
        if not p or p <= 1 or holdsLeg(p) then break end
        hr = p
      end
      if not holdsLeg(hr) and hr > 1 then st.headRoot = hr end
    end
    for _, j in ipairs(rig.tail or {}) do
      if not holdsLeg(j) then st.tailRoot = j; break end
    end
  end
  -- FOLLOW r3 / r4 (the user: sitters "dragging their butts"; r4: hunched idles - PIKACHU - still crouched walking): a
  -- SITTING idle (FollowRig: the rump on the floor) or a CROUCHED one (the hips below G.CROUCH of the leg's length) STANDS
  -- UP to walk - the body raised, each leg unfolded at its joints (G.apply) to reach the floor under it, the tail lifted
  -- clear; it settles back when it stops. STUB legs (hip = foot, or bones under G.STUB_LEG x height) cannot carry a lift
  -- that way: those bodies WADDLE (G.body) and their feet step by translation (G.apply)
  if rig and st.legged and (st.code == "b" or st.code == "q" or st.code == "m") then
    local g, h = rig.ground or 0, rig.height
    local stubs, lifts, crouched = 0, {}, false
    -- a leg the stand-up may bend / set down: its subtree holds no other leg, arm, head or tail
    local function legFree(l)
      for _, o in ipairs(rig.legs) do if o ~= l and o.hip > l.hip and o.hip <= l.hipEnd then return false end end
      for _, a in ipairs(rig.arms or {}) do if a.joint > l.hip and a.joint <= l.hipEnd then return false end end
      for _, j in ipairs({ st.headRoot or 0, st.tailRoot or 0 }) do if j > l.hip and j <= l.hipEnd then return false end end
      return true
    end
    local blocked = false
    for _, l in ipairs(rig.legs) do
      local chain = l.chain or 0
      l.sitOK = legFree(l)
      l.stubStep = l.foot == l.hip or chain < G.STUB_LEG * h
      if l.stubStep then stubs = stubs + 1
      elseif not l.sitOK then blocked = true
      else
        local footH = max(0, (l.fy or g) - g)
        local hipH = (l.hy or g) - g
        local legLen = chain + footH
        if hipH < G.CROUCH * legLen then crouched = true end
        local reach = rig.sitting and G.SIT_REACH or G.STAND_TO
        lifts[#lifts + 1] = reach * legLen - hipH
      end
    end
    st.stub = stubs == #rig.legs
    if not G.SIT_OFF and not st.stub and not blocked and (rig.sitting or crouched) then
      table.sort(lifts)
      local lift = lifts[1] or 0 -- the shortest reach: no leg stretched past its bones
      if rig.sitting then lift = max(lift, G.SIT_CLEAR * h) end
      lift = min(max(0, lift), G.SIT_MAXLIFT * h)
      if lift > 0.02 * h then st.sit = { lift = lift, crouch = not rig.sitting } end
    end -- (a stub sitter is not lifted: its "feet" are not what it stands on - it waddles, hopping off the floor each step)
  end
  st.stand = 0
  -- stride: distance per cycle, from the body (scaled later by st.scale)
  local size = rig and max(rig.height, rig.length * 0.6) or 6
  local legLen = 0
  for _, l in ipairs(rig and rig.legs or {}) do legLen = max(legLen, l.len or 0) end
  -- FOLLOW r2 (the audit's SLIDE): a legged gait's stride is what its planted feet push back - 4 x leg x sin(swing):
  -- the feet stay put while the body passes over them (the small ones step quickly, as they should)
  if st.legged and st.P.swing then
    -- one stride for every leg (the median leg's), each leg's swing scaled so its foot pushes back the same distance
    local lens = {}
    -- (FOLLOW r4: a leg unfolded by the stand-up reaches further by the lift - its stride with it, or its foot slides)
    for _, l in ipairs(rig.legs) do
      local up = (st.sit and l.foot ~= l.hip and l.sitOK ~= false) and st.sit.lift or 0
      l.alenW = (l.alen or l.len or 1) + up
      lens[#lens + 1] = l.alenW
    end
    table.sort(lens)
    local mid = lens[math.floor((#lens + 1) / 2)]
    local sA = sin(rad(st.P.swing[1]))
    st.legLen = mid
    st.stride = max(0.6, 4 * mid * sA)
    for _, l in ipairs(rig.legs) do
      local want = st.stride / (4 * max(0.2, l.alenW or l.alen or l.len or mid))
      l.amp = math.asin(min(0.85, want)) / rad(st.P.swing[1])
    end
  else
    st.stride = max(2.5, size * 0.7 * (st.P.stride or 1))
  end
  st.small = rig and rig.height < G.SMALL_H and st.P.swing ~= nil and st.legged -- (leg-less: their own waddle bob)
  return st
end

-- speed (u/s, the follower's ground speed), dist (u moved this frame), dt; walkSpeed / runSpeed of the follower
function G.step(st, dt, dist, speed, walkSpeed, runSpeed)
  local P = st.P
  local moving = speed > 0.6
  local tw = moving and 1 or 0
  local tr = (moving and runSpeed and walkSpeed and runSpeed > walkSpeed) and max(0, min(1, (speed - walkSpeed) / (runSpeed - walkSpeed))) or 0
  local k = 1 - math.exp(-dt / 0.12)
  st.walk = st.walk + (tw - st.walk) * k
  st.run = st.run + (tr - st.run) * k
  if st.sit then st.stand = (st.stand or 0) + (tw - (st.stand or 0)) * (1 - math.exp(-dt / G.SIT_BLEND)) end
  local runK = (st.legged and P.swing) and (sin(rad(P.swing[2])) / sin(rad(P.swing[1]))) or 1.35
  local stride = st.stride * (st.scale or 1) * (1 + (runK - 1) * st.run)
  if st.mode ~= "land" then stride = stride * 0.7 end
  -- FOLLOW r3: a READABLE cadence - short legs at Wes's pace stepped 10+ times a second (a blur): at most MAX_CADENCE
  -- steps cycles a second, the legs swinging wider to cover it (a small one's stride is longer than its legs: it
  -- bounds along)
  if st.legged and P.swing and st.mode == "land" then stride = max(stride, speed / (st.stub and G.MAX_CADENCE_STUB or G.MAX_CADENCE)) end
  st.strideNow = stride / (st.scale or 1)
  st.phase = (st.phase + dist / max(0.5, stride)) % 1
  st.clock = (st.clock + dt * (P.clock or 0.5) * (1 + st.walk * 0.8)) % 1
  st.speed = speed
end

-- the joints (inside Skeleton._palette's wrap, after the forward pass)
function G.apply(sk, st)
  local P, rig = st.P, st.rig
  if not (rig and sk and sk.world) then return end
  local w, r = st.walk, st.run
  local swim = st.mode ~= "land"
  if w < 0.01 and not swim and not P.wave then return end
  local T = tmpT
  -- legs
  if P.swing and st.legged then
    -- FOLLOW r3: on the move each leg keeps its first-frame shape under its hip (the idle's own leg motion fades out)
    local hold = swim and 0 or min(1, w * G.HOLD_LEGS)
    if hold > 0.01 then
      local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
      for _, l in ipairs(rig.legs) do
        local hw = sk.world[l.hip]
        if hw and l.rel then
          for k = l.hip + 1, l.hipEnd do
            local rel, wk = l.rel[k], sk.world[k]
            if rel and wk then
              mul(tmpW, hw, rel)
              for q = 1, 12 do wk[q] = wk[q] + (tmpW[q] - wk[q]) * hold end
            end
          end
        end
      end
    end
    -- FOLLOW r3 / r4: stand up - each leg unfolds JOINT BY JOINT (CCD in the side plane: hip, knee, ankle turn so the
    -- foot reaches the floor below; the sole keeps its idle angle); what the bones cannot reach it is set down for
    local sit, sv = st.sit, (st.stand or 0)
    if sit and sv > 0.01 and not swim then
      for _, l in ipairs(rig.legs) do
        if l.sitOK == false then -- a "leg" carrying half the body: the lift alone
        elseif l.foot == l.hip then
          local T3 = G._T3
          T3[1], T3[2], T3[3], T3[4], T3[5], T3[6], T3[7], T3[8], T3[9], T3[10], T3[11], T3[12] = 1, 0, 0, 0, 0, 1, 0, -sit.lift * sv, 0, 0, 1, 0
          applySub(sk, l.hip, l.hipEnd, T3)
        else
          local hw, fw = sk.world[l.hip], sk.world[l.foot]
          local want = (hw[8] - fw[8]) + sit.lift * sv -- the drop hip -> foot it needs now
          local dz0 = fw[12] - hw[12]
          local keep = sit.crouch and 1 or 0.25 -- a sitter's feet come in under it; a croucher keeps its stance
          local ty, tz = hw[8] - want, hw[12] + max(-0.4 * want, min(0.4 * want, dz0 * keep))
          local turned = 0
          local chainJ = G._chainJ
          local n = 0
          local k = rig.parents and rig.parents[l.foot]
          while k and k >= l.hip and n < 8 do n = n + 1; chainJ[n] = k; if k == l.hip then break end; k = rig.parents[k] end
          for _ = 1, 3 do
            for q = 1, n do
              local j = chainJ[q]
              local jw, fj = sk.world[j], sk.world[l.foot]
              local a1 = math.atan2(fj[8] - jw[8], fj[12] - jw[12])
              local a2 = math.atan2(ty - jw[8], tz - jw[12])
              local d = a2 - a1
              if d > pi then d = d - 2 * pi elseif d < -pi then d = d + 2 * pi end
              d = max(-rad(50), min(rad(50), d)) * sv
              if abs(d) > 1e-4 then
                -- (about x: +a turns +z toward -y, so atan2(y, z) grows with -a)
                rotAbout(T, 1, -d, jw[4], jw[8], jw[12])
                applySub(sk, j, rig.ends[j], T)
                turned = turned + d
              end
            end
          end
          local fw2 = sk.world[l.foot]
          if abs(turned) > 1e-4 and rig.ends[l.foot] then
            rotAbout(T, 1, turned, fw2[4], fw2[8], fw2[12])
            applySub(sk, l.foot, rig.ends[l.foot], T)
          end
          local short = (fw2[8] - ty)
          if short > 1e-3 then
            local T3 = G._T3
            T3[1], T3[2], T3[3], T3[4], T3[5], T3[6], T3[7], T3[8], T3[9], T3[10], T3[11], T3[12] = 1, 0, 0, 0, 0, 1, 0, -short, 0, 0, 1, 0
            applySub(sk, l.hip, l.hipEnd, T3)
          end
        end
      end
      local tr = (not sit.crouch) and st.tailRoot and (rig.ends[st.tailRoot] - st.tailRoot) <= G.SIT_LEG_MAXJ and sk.world[st.tailRoot] -- (not half the body)
      if tr then
        -- up = back over the root for a tail behind it, the other way for one ahead (a skirt / a leaf in front)
        local zs, nz = 0, 0
        for j = st.tailRoot + 1, rig.ends[st.tailRoot] do local wj = sk.world[j]; if wj then zs, nz = zs + wj[12] - tr[12], nz + 1 end end
        local dir = (nz > 0 and zs > 0) and -1 or 1
        rotAbout(T, 1, dir * rad(G.SIT_TAIL) * sv, tr[4], tr[8], tr[12])
        applySub(sk, st.tailRoot, rig.ends[st.tailRoot], T)
        -- still on the floor (a long / heavy tail): up a little more, a few steps at most
        local wantT = (rig.ground or 0) + G.SIT_TAIL_CLEAR * rig.height - sit.lift * sv
        for _ = 1, 3 do
          local low = math.huge
          for j = st.tailRoot, rig.ends[st.tailRoot] do local wj = sk.world[j]; if wj and wj[8] < low then low = wj[8] end end
          if low >= wantT then break end
          tr = sk.world[st.tailRoot]
          rotAbout(T, 1, dir * rad(15) * sv, tr[4], tr[8], tr[12])
          applySub(sk, st.tailRoot, rig.ends[st.tailRoot], T)
        end
      end
    end
    local A = rad(P.swing[1] + (P.swing[2] - P.swing[1]) * r) * max(w, swim and 1 or 0)
    if swim then A = A * 0.55 end
    for _, l in ipairs(rig.legs) do
      local hw = sk.world[l.hip]
      if hw then
        local th, lift, Ai
        local stance = false
        if swim then
          local om = 2 * pi * (st.clock * 3 + (l.phase or 0))
          th, lift = A * sin(om), 0
        else
          -- FOLLOW r2 (the audit's SLIDE): STANCE half - the foot sweeps back at an even pace (+A -> -A, the body passes
          -- over a planted foot); SWING half - it eases forward (-A -> +A) lifted
          local u = (st.phase + (l.phase or 0)) % 1
          Ai = A * (l.amp or 1)
          if st.strideNow then
            -- the swing that covers the stride now (round 2's for a normal pace; wider when the cadence is capped)
            local al = (l.alen or l.len or 1) + ((l.alenW or l.alen or 0) - (l.alen or 0)) * (st.stand or 0)
            local need = math.asin(min(G.MAX_SIN, st.strideNow / (4 * max(0.2, al)))) * max(w, 0)
            if need > Ai then Ai = need end
          end
          if u < 0.5 then
            local sw = u / 0.5
            th = -Ai * cos(pi * sw)
            lift = (l.len or 1) * P.lift * w * sin(pi * sw) * (1 + 0.4 * r)
          else
            th = Ai * (1 - 2 * (u - 0.5) / 0.5)
            lift = 0
            stance = w > 0.5
          end
        end
        -- the contact / toe / heel heights before the step (the idle's)
        local fw0 = l.cx and sk.world[l.foot]
        local pys = G._pys
        local cpts = l.cpts or (l.cx and { { l.cx, l.cy, l.cz } }) or {}
        if fw0 then
          for k, c in ipairs(cpts) do pys[k] = fw0[5] * c[1] + fw0[6] * c[2] + fw0[7] * c[3] + fw0[8] end
        end
        -- FOLLOW r4: a foot that IS its hip (a stub) turns in place - it steps by moving instead: back along the ground in
        -- the stance (planted while the body passes), forward lifted in the swing
        local tz, thR = 0, th
        if l.stubStep and G.STUB_STEP and not swim and Ai and Ai > 1e-4 then tz = ((st.strideNow or st.stride or 0) / 4) * w * (th / Ai); thR = 0 end
        rotAbout(T, 1, -thR, hw[4], hw[8], hw[12], 0, lift, tz)
        applySub(sk, l.hip, l.hipEnd, T)
        -- FOLLOW r3: the ANKLE turns back what the hip turned, so the sole stays level (a toe or heel no longer digs in
        -- and props the leg up at the ends of the stride); in the swing it lets the toe hang a little
        local fw = sk.world[l.foot]
        if fw and l.foot ~= l.hip then
          local back = thR * (stance and 1 or G.SWING_ANKLE)
          rotAbout(G._T2, 1, back, fw[4], fw[8], fw[12])
          applySub(sk, l.foot, rig.ends and rig.ends[l.foot] or l.foot, G._T2)
        end
        -- FOLLOW r2 / r3 (the audit's PEN): no contact point below its idle height; in the stance the lowest one on it
        if fw0 and fw then
          local need, down = 0, math.huge
          for k, c in ipairs(cpts) do
            local ny = fw[5] * c[1] + fw[6] * c[2] + fw[7] * c[3] + fw[8]
            if pys[k] - ny > need then need = pys[k] - ny end
            if ny - pys[k] < down then down = ny - pys[k] end
          end
          local dy = 0
          if need > 0 then dy = need
          elseif stance and down > 0 and down < math.huge then dy = -min(down, G.PLANT_MAX * (l.len or 1)) end
          if dy ~= 0 then
            local T3 = G._T3
            T3[1], T3[2], T3[3], T3[4], T3[5], T3[6], T3[7], T3[8], T3[9], T3[10], T3[11], T3[12] = 1, 0, 0, 0, 0, 1, 0, dy, 0, 0, 1, 0
            applySub(sk, l.hip, l.hipEnd, T3)
          end
        end
      end
    end
  end
  -- FOLLOW r3: the ARMS swing against the legs on their side; the HEAD nods against the bob; the TAIL sways
  if not swim and w > 0.01 and P.swing then
    local om = 2 * pi * st.phase
    for _, a in ipairs((st.code == "b" and st.legged) and rig.arms or {}) do -- (bipeds' free arms only)
      local aw = sk.world[a.joint]
      if aw then
        local legPhase = a.side < 0 and 0 or 0.5
        local th = rad(G.ARM_SWING) * w * (1 + 0.4 * r) * cos(2 * pi * (st.phase + legPhase))
        rotAbout(T, 1, -th, aw[4], aw[8], aw[12])
        applySub(sk, a.joint, a.last, T)
      end
    end
    local hr = st.headRoot and sk.world[st.headRoot]
    if hr then
      rotAbout(T, 1, rad(G.HEAD_NOD) * w * (0.5 + 0.5 * cos(2 * om)), hr[4], hr[8], hr[12])
      applySub(sk, st.headRoot, rig.ends[st.headRoot], T)
    end
    local tr = st.tailRoot and sk.world[st.tailRoot]
    if tr then
      rotAbout(T, 2, rad(G.TAIL_SWAY) * w * sin(om), tr[4], tr[8], tr[12])
      applySub(sk, st.tailRoot, rig.ends[st.tailRoot], T)
    end
  end
  -- the spine / tail wave
  if P.wave and rig.tail and #rig.tail >= 2 then
    local n = #rig.tail
    local A = rad(P.wave) * max(w, swim and 1 or 0.35) * (swim and 1.4 or 1) * min(1, 8 / n) -- long chains: the same overall bend
    local base = 2 * pi * ((P.clock and st.clock * 2 or 0) + st.phase)
    for i = 1, n do
      local j = rig.tail[i]
      local jw = sk.world[j]
      if jw then
        local a = A * sin(base - i * (P.lag or 0.8)) * (0.4 + 0.6 * i / n)
        rotAbout(T, 2, a, jw[4], jw[8], jw[12])
        applySub(sk, j, rig.ends and rig.ends[j] or j, T)
      end
    end
  end
end

-- the body's motion for the model matrix: dy (u, model space before scale), pitch, roll, yaw (rad), sy, sxz (scale)
function G.body(st)
  local P, rig = st.P, st.rig
  local h = rig and rig.height or 6
  local w, r = st.walk, st.run
  local om = 2 * pi * st.phase
  local dy, pitch, roll, yaw, sy, sxz = 0, 0, 0, 0, 1, 1
  local swim = st.mode ~= "land"
  local legless = P.swing and not st.legged
  local nl = legless and P.noLegs or {}
  local bob = nl.bob or P.bob or 0
  if P.clock then
    -- floaters: the clock bob always, a lean into the move
    local oc = 2 * pi * st.clock
    dy = h * bob * sin(oc)
    pitch = rad(P.pitch or 0) * w * (1 + 0.5 * r)
    roll = rad(P.roll or 0) * sin(oc * 0.5)
    yaw = rad(P.yawBody or 0) * w * sin(om)
  elseif P.hop then
    -- one hop per stride; squash at the landing
    local s = abs(sin(pi * st.phase)) -- 0..1..0 over the cycle
    dy = h * P.hop * s * w
    local land = max(0, 1 - s * 4) * w
    sy = 1 - P.squash * land
    sxz = 1 + P.squash * 0.5 * land
    pitch = rad(6) * w * cos(pi * st.phase)
  elseif P.squash then
    local s = sin(2 * om)
    sy = 1 - P.squash * w * (0.5 + 0.5 * s)
    sxz = 1 + P.squash * 0.5 * w * (0.5 + 0.5 * s)
    pitch = rad(P.pitch or 0) * w
  else
    local f = nl.fast or 1
    if legless then
      dy = h * bob * w * (0.5 - 0.5 * cos(2 * om * f)) * (1 + 0.6 * r)
      roll = rad(nl.roll or P.roll or 0) * w * sin(om * f)
      pitch = rad(nl.pitch or P.pitch or 0) * w * sin(2 * om)
      yaw = rad(nl.yaw or P.yawBody or 0) * w * sin(om)
    else
      -- FOLLOW r2 (the audit): legged - the body rides on its planted feet: a small rise as the feet change over, no
      -- tilt about the ground (a roll / pitch there lifts the planted foot or sinks the far one)
      dy = h * bob * w * (0.5 + 0.5 * cos(2 * om)) * (1 + 0.6 * r)
    end
  end
  local side = 0
  -- FOLLOW r4: STUB legs (SNORLAX, SEEDOT ...) - a WADDLE: the weight rocks onto the planted side (roll + a shift over
  -- it), the body turns a little with each step and hops off the ground once a step; nothing glides
  if st.stub and not swim and w > 0 then
    local wd = rig and max(rig.width or 0, 0.3 * h) or h
    roll = roll - rad(G.WADDLE_ROLL) * w * sin(om) -- (roll > 0 lifts +x; the -x foot swings first: it comes up)
    side = side + G.WADDLE_SHIFT * wd * w * sin(om)
    yaw = yaw + rad(G.WADDLE_YAW) * w * cos(om)
    dy = dy + h * G.WADDLE_HOP * w * abs(sin(om)) + 0.5 * wd * abs(sin(roll))
  end
  if st.small and not st.stub and not swim then
    -- FOLLOW r2: a small walker reads as sliding with stubby legs - a bounce every step (two a cycle)
    -- up as the feet change over (u = 0 / 0.5), down at mid stance (the planted foot stays planted): a skip
    dy = dy + h * G.SMALL_BOUNCE * w * (0.5 + 0.5 * cos(2 * om)) * (1 + 0.5 * r)
  end
  if P.wave and not P.clock and not swim then
    -- FOLLOW r2: a serpent slithers - the body swings side to side as it goes (a coiled one too), the head leads
    side = (rig and max(rig.width, rig.length * 0.25) or h) * G.SLITHER * w * sin(om)
    yaw = yaw + rad(G.SLITHER_YAW) * w * cos(om)
  end
  if swim then
    -- in water: a gentle roll and the stroke's pitch; the bob is the swell
    dy = h * 0.03 * sin(2 * pi * st.clock)
    roll = rad(3) * sin(2 * pi * st.clock * 0.5)
    pitch = st.mode == "dive" and rad(12) * max(0.3, w) or rad(4) * w
  end
  -- FOLLOW r3: a sitter stands up to walk (the whole body rises by the lift)
  local sit = st.sit
  if sit and not swim and (st.stand or 0) > 0 then
    local sv = st.stand
    if sit.pitch then
      local p = sit.pitch * sv
      pitch = pitch + p
      dy = dy + sit.zf * sin(p)
    else dy = dy + sit.lift * sv end
  end
  -- FOLLOW r2 (the audit's PEN): a pitch / roll about the feet dips the body's far ends: lift them clear
  if not swim and rig and not (P.swing and st.legged) then
    dy = dy + 0.5 * (rig.length or 0) * abs(sin(pitch)) + 0.5 * (rig.width or 0) * abs(sin(roll))
  end
  return dy, pitch, roll, yaw, sy, sxz, side
end

-- the idle clip's pace while the gait runs: flyers beat faster; FOLLOW r2: a legged walker's idle slows on the move
-- (a dancing / shuffling idle - LUDICOLO, KECLEON - would drag its planted feet)
G.LEGGED_IDLE = 0.0
function G.clipRate(st)
  local P = st.P
  if P.flap then return 1 + (P.flap - 1) * st.walk end
  if P.swing and st.legged then return 1 - (1 - G.LEGGED_IDLE) * st.walk end
  return 1
end

-- ---- install: the palette wrap (once) -----------------------------------------------------------
function G.install()
  local S = require("src.colosseum.Skeleton")
  if S._follow1 then return end
  S._follow1 = true
  local oPal = S._palette
  S._palette = function(self, ...)
    local st = self.follow1
    if st then
      local ok, err = pcall(G.apply, self, st)
      if not ok then G.lastError = tostring(err) end
    end
    return oPal(self, ...)
  end
end

return G
