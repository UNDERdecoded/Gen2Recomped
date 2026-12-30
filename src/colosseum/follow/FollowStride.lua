-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- fgait2 (FOLLOW-GAIT-2, user 2026-12-29: "implement better walking animations for every follower pokemon"): THE SECOND
-- GENERATED WALK. follow/FollowGait stays the door (new / step / apply / body / install) and keeps the old gait
-- (FollowStride.ON = false, or a leg this module cannot use); this file moves the body when it can:
--   * FEET ARE PLACED, NOT SWUNG: every foot has a spot on the ground. While it stands, the spot moves under the body by
--     exactly what the body moved and turned (no sliding at any speed, in turns, speeding up or stopping); then it is
--     picked up and put down ahead, where the next stand will be centred under its hip.
--   * THE LEG REACHES THE SPOT: hip and knee are solved for it (a two-bone reach, the knee's own bend kept), so knees bend
--     by themselves; the sole stays flat on the (sloping) ground, the heel peels off late, the toe leads the landing.
--   * THE PACE FITS THE SIZE: steps a second from the leg's length (a long leg swings slowly), the share of time a foot
--     stands from the speed (walk -> run with a flight -> a small one bounds); footfalls by plan: two legs alternate, four
--     walk -> trot -> gallop (plus/intro/CpcGait.QUAD's own rows), six step in tripods.
--   * THE BODY: weight over the standing foot, hips and shoulders against each other, a lean with speed and into a start,
--     a bank and a look into turns, the head kept level, the tail trailing; all of it is taken out again at the feet.
--   * STARTS AND STOPS: the first step leaves from the idle's own stance; stopping, each foot steps home before the
--     idle has the legs again. Turning on the spot steps round.
-- The legless (serpents, fish, floaters, flyers, crawlers, hoppers) get their body motion here too (S.soft).
-- Numbers only, ours; no disc data. Pure: no love.* (the tests pose synthetic skeletons).

local S = {}
S.ON = not (os and os.getenv and os.getenv("FOLLOWSTRIDE") == "0") -- false = the old gait everywhere
local C = require("src.colosseum.plus.intro.CpcGait")
local sin, cos, abs, max, min, pi, sqrt = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.sqrt
local atan2, asin, acos, exp, floor, huge = math.atan2, math.asin, math.acos, math.exp, math.floor, math.huge
local TAU = 2 * pi
local smooth = C.smooth
local function clamp(x, a, b) return x < a and a or (x > b and b or x) end

S.M_PER_U = 0.1         -- a field unit in metres (WES is ~17 u): the pace of a leg follows its real length
S.CAD = 1.30            -- running steps: cycles a second x sqrt(leg length in m)
S.CAD_MIN, S.CAD_MAX, S.CAD_TOP = 0.55, 4.6, 5.6 -- cycles a second: least, wished at most, never above
S.SWING = { 0.30, 0.56 } -- half the leg's sweep (rad): strolling, running
S.DUTY = { walk = 0.62, m = 0.6, min = 0.24 } -- the share of a cycle a foot stands
S.LIFT = { 0.16, 0.30 } -- x leg: how high the foot is carried, walk / run
S.HEEL = { 0.30, 0.55 } -- rad: the heel's peel at the end of the stand, walk / run
S.DROP = 0.12           -- x leg: the most the hips sink for a long step
S.STRETCH = 0.10       -- x leg: the most a foot may leave its bones to stay on its spot
S.GRAV = 98             -- u/s^2
S.IDLE_RATE = 0.4       -- the idle clip's pace under the walk (breathing, not dancing)
S.SIT_WAIT = 2.5        -- fgait3: s a sitter waits on its feet after a stop before it sits / lies down again (Wes stops and goes all the time)
S.OVER_KEYS = true     -- this gait goes before the battle clips' own leg poses (FollowClips.keys)
S.stats = { v2 = 0, old = 0 }

-- per national dex: numbers by eye (this file's own): cad / swing / lift / bob / roll x the shared value, nz = the stance
-- moved ahead (x leg), old = true keeps the old gait
S.SPECIES = {
  [63] = { old = true },  -- ABRA sits in the air, asleep: its small shuffle suits it
  [307] = { old = true }, -- MEDITITE keeps its crossed legs
  [331] = { old = true }, -- CACNEA: its foot is one spike under the body, no leg to reach with
  -- fgait3: nosit = its battle idle already stands on its feet (a low, wide stance read as a sit): no tipping forward to walk.
  -- BULBASAUR, VENUSAUR, SWINUB, LOTAD, AIPOM, NUMEL, SLAKOTH, SNORUNT ...
  [1] = { nosit = true, raise = 0.20, swing = 0.7 }, [3] = { swing = 0.7 }, --[[ fgait4: VENUSAUR has a standing frame now ]] [190] = { nosit = true }, [220] = { nosit = true }, [270] = { nosit = true },
  [287] = { nosit = true }, [322] = { nosit = true }, [361] = { nosit = true },
  [325] = { bob = 0 }, [174] = { bob = 0.2 }, -- SPOINK's and IGGLYBUFF's idles bounce already
  [289] = { nosit = true, raise = 0.22 }, -- fgait4: SLAKING, sitting up (FollowStand.PICK), rises straight up on its legs
  [237] = { soft = true, spin = 1.6, bob = 0.5 }, -- fgait4: HITMONTOP stands on its horn: it goes about spinning (turns a second)
  [175] = { nosit = true, lift = 0.6, bob = 0.3, tether = 0.13 }, -- fgait4: TOGEPI's loose feet stay under its shell
}

-- fgait4: x height: a legless body carried this much higher on the move, where its idle's own swing (VICTREEBEL's leaf, SHELLDER's
-- shell, a hopper's landing) dipped through the floor (measured on film; ours)
S.UP = { [40] = 0.08, [70] = 0.05, [71] = 0.11, [90] = 0.08, [91] = 0.09, [129] = 0.06, [130] = 0.06, [191] = 0.06, [204] = 0.05 }

-- ---- setting up -----------------------------------------------------------------------------------
local function dist3(a, b) return sqrt((a[4] - b[4]) ^ 2 + (a[8] - b[8]) ^ 2 + (a[12] - b[12]) ^ 2) end

-- one leg of FollowRig as a hip / knee / ankle: rest places, bone lengths, the sole under the ankle. nil = not usable
-- a folded leg opened out joint by joint until its foot hangs `want` under the hip (once, at setup: a sitter without a
-- standing pose of its own); the foot keeps its own turn
local function unfold(rig, l, rest, chain, want)
  local n = #chain
  if n < 3 then return end
  local Hj = rest[chain[1]]
  local bones = 0
  for i = 2, n do bones = bones + dist3(rest[chain[i]], rest[chain[i - 1]]) end
  want = min(want, 0.94 * bones)
  local F = rest[chain[n]]
  if Hj[8] - F[8] >= want then return end
  local tz = Hj[12] + clamp(F[12] - Hj[12], -0.25 * want, 0.25 * want)
  local ty = Hj[8] - want
  local T, o, turned = {}, {}, 0
  local mul = require("src.colosseum.Skeleton").mul34
  local function turn(j, a)
    local w = rest[j]
    S.G.rotAbout(T, 1, a, w[4], w[8], w[12])
    for k = j, rig.ends[j] do local r = rest[k]; if r then mul(o, T, r); for q = 1, 12 do r[q] = o[q] end end end
  end
  for _ = 1, 10 do
    for i = n - 1, 1, -1 do
      local j = chain[i]
      local w, f = rest[j], rest[chain[n]]
      local d = atan2(ty - w[8], tz - w[12]) - atan2(f[8] - w[8], f[12] - w[12])
      if d > pi then d = d - TAU elseif d < -pi then d = d + TAU end
      d = clamp(d, -0.35, 0.35)
      if abs(d) > 1e-3 then turn(j, -d); turned = turned + d end
    end
  end
  turn(chain[n], turned)
end

local function prepLeg(rig, l, g, h, mul, rise)
  local W0 = l.W0
  if not (W0 and l.rel) then return nil end
  local rest = { [l.hip] = W0 }
  for k = l.hip + 1, l.hipEnd do local o = {}; if l.rel[k] then mul(o, W0, l.rel[k]); rest[k] = o end end
  if not rest[l.foot] then return nil end
  local chain, k = {}, l.foot
  while k and k >= l.hip and #chain < 24 do table.insert(chain, 1, k); if k == l.hip then break end; k = rig.parents[k] end
  if chain[1] ~= l.hip then return nil end
  -- a rig whose "foot" is the shin (its skin runs down to the sole, a bare end joint under it): the end is the ankle
  -- (joints on top of each other count once)
  do
    local A, seen = rest[l.foot], 0
    for i = 2, #chain do if dist3(rest[chain[i]], rest[chain[i - 1]]) > 0.04 * h then seen = seen + 1 end end
    if seen <= 1 and A[8] - g > 0.18 * (W0[8] - g) then
      local best, bs
      for j = l.foot + 1, rig.ends[l.foot] do
        local r = rest[j]
        if r and r[8] - g < 0.5 * (A[8] - g) then
          local d = sqrt((r[4] - A[4]) ^ 2 + (r[12] - A[12]) ^ 2)
          if not bs or d < bs then best, bs = j, d end
        end
      end
      if best then
        local add, k = {}, best
        while k and k > l.foot do table.insert(add, 1, k); k = rig.parents[k] end
        for _, j in ipairs(add) do chain[#chain + 1] = j end
      end
    end
  end
  local n = #chain
  local hipY = W0[8] - g
  local at, footY = {}, rest[l.foot][8]
  for _, j in ipairs(chain) do at[j] = { rest[j][4], rest[j][12] } end
  local rel, hy0 = l.rel, hipY
  if rise and rise > 0.02 * h and n >= 3 then
    unfold(rig, l, rest, chain, W0[8] - rest[chain[n]][8] + rise)
    W0 = rest[l.hip]
    hipY = hipY + rise
    rel = {}
    local inv0 = require("src.colosseum.Skeleton").inverse34(W0)
    for j = l.hip + 1, l.hipEnd do if rest[j] then local o = {}; mul(o, inv0, rest[j]); rel[j] = o end end
  end
  local q = { hip = l.hip, last = l.hipEnd, side = l.side, front = l.front, l = l }
  -- the ankle: the highest chain joint low over the ground that still leaves a knee above it
  local foot, knee = n, nil
  if n >= 3 then
    local total = 0
    for i = 2, n do total = total + dist3(rest[chain[i]], rest[chain[i - 1]]) end
    local function kneeFor(f)
      local best, bs
      for i = 2, f - 1 do
        local d = min(dist3(rest[chain[i]], W0), dist3(rest[chain[i]], rest[chain[f]]))
        if not bs or d > bs then best, bs = i, d end
      end
      if bs and bs >= 0.15 * total then return best end
    end
    for f = 3, n do
      if f == n or W0[8] - rest[chain[f]][8] > 0.68 * hipY then
        local kk = kneeFor(f)
        if kk then foot, knee = f, kk; break end
      end
    end
  end
  q.foot = chain[foot]
  q.knee = knee and chain[knee] or nil
  local F = rest[q.foot]
  q.F0 = { unpack(F) }
  if q.knee then q.a, q.b = dist3(W0, rest[q.knee]), dist3(rest[q.knee], F) else q.a, q.b = dist3(W0, F), 0 end
  q.reach = q.a + q.b
  -- the sole: how far the ankle stands over its lowest contact, the toe / heel ahead and behind it
  local fw = rest[l.foot]
  local lo, toe, heel = huge, -huge, huge
  if not (l.mirror or l.alt) then
    for _, c in ipairs(l.cpts or {}) do
      local y = fw[5] * c[1] + fw[6] * c[2] + fw[7] * c[3] + fw[8]
      local z = fw[9] * c[1] + fw[10] * c[2] + fw[11] * c[3] + fw[12]
      lo, toe, heel = min(lo, y), max(toe, z - F[12]), min(heel, z - F[12])
    end
  end
  if lo == huge then lo, toe, heel = F[8] - min(max(0, footY - g), 0.2 * max(hipY, 0.1)), 0, 0 end
  q.sole = clamp(F[8] - lo, 0, 0.6 * max(hipY, 0.1))
  q.toe, q.heel = clamp(toe, 0, 1.5 * max(hipY, 0.1)), clamp(heel, -1.5 * max(hipY, 0.1), 0)
  q.thK = clamp(0.30 * max(q.reach, hipY) / max(1e-3, q.toe, -q.heel), 0.15, 1) -- (a long foot peels less)
  -- the stub: no bones to speak of - the whole leg is carried
  q.stub = q.foot == q.hip or q.reach < 0.12 * h
    or (not q.knee and sqrt((F[4] - W0[4]) ^ 2 + (F[12] - W0[12]) ^ 2) > 1.1 * max(0.1, hy0)) -- (a flipper lying on the ground)
  if q.stub then q.thK = 0; q.foot, q.knee = q.hip, nil; q.F0 = { unpack(W0) }; q.sole = hy0; q.toe, q.heel = 0, 0 end
  q.hx, q.hy, q.hz = W0[4], hy0, W0[12]
  q.ix, q.iz = at[q.foot][1], at[q.foot][2]
  -- which joints turn with what: 1 the thigh, 2 the shin, 3 the foot
  q.part, q.rel, q.relF = {}, rel, {}
  local kEnd = q.knee and rig.ends[q.knee] or 0
  local fEnd = rig.ends[q.foot]
  local inv = require("src.colosseum.Skeleton").inverse34(q.F0)
  for j = q.hip, q.last do
    if j >= q.foot and j <= fEnd then
      q.part[j] = 3
      if j ~= q.foot and rest[j] then local o = {}; mul(o, inv, rest[j]); q.relF[j] = o end
    elseif q.knee and j >= q.knee and j <= kEnd then q.part[j] = 2
    else q.part[j] = 1 end
  end
  if q.stub then for j = q.hip, q.last do q.part[j] = 3 end end
  -- the knee's bend: the axis it folds about (the model's own bend; a straight leg bends its knee ahead, a foreleg back)
  if q.knee then
    local K = rest[q.knee]
    local ux, uy, uz = K[4] - W0[4], K[8] - W0[8], K[12] - W0[12]
    local vx, vy, vz = F[4] - W0[4], F[8] - W0[8], F[12] - W0[12]
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    local nl = sqrt(nx * nx + ny * ny + nz * nz)
    if nl < 0.07 * q.a * max(1e-6, sqrt(vx * vx + vy * vy + vz * vz)) then
      local s = (#rig.legs >= 4 and l.front > 0) and -1 or 1
      nx, ny, nz, nl = s, 0, 0, 1 -- (about +x: thigh ahead of the line to the foot)
    end
    -- in the hip's own frame, so it follows the hip
    nx, ny, nz = nx / nl, ny / nl, nz / nl
    q.nx = W0[1] * nx + W0[5] * ny + W0[9] * nz
    q.ny = W0[2] * nx + W0[6] * ny + W0[10] * nz
    q.nz = W0[3] * nx + W0[7] * ny + W0[11] * nz
    local nn = sqrt(q.nx ^ 2 + q.ny ^ 2 + q.nz ^ 2)
    if nn < 1e-6 then return nil end
    q.nx, q.ny, q.nz = q.nx / nn, q.ny / nn, q.nz / nn
  end
  return q
end

local function holds(rig, j, except)
  local e = rig.ends[j]
  for _, l in ipairs(rig.legs) do if l.hip >= j and l.hip <= e then return true end end
  if except ~= "arms" then for _, a in ipairs(rig.arms or {}) do if a.joint >= j and a.joint <= e then return true end end end
  return false
end

-- v2 for a FollowGait state (nil: the old gait goes on)
function S.new(st, dex)
  local rig = st.rig
  local own = S.SPECIES[dex or rig and rig.dex or 0] or {}
  if not S.ON or own.old or not (rig and rig.ends and rig.parents) then return nil end
  local h = rig.height
  if own.nosit then st.sit = own.raise and { lift = own.raise * h, crouch = true } or nil end -- fgait3 (raise: x height, straight up)
  local v = { own = own, ph = 0, w = 0, amp = 0, turn = 0, slope = 0, acc = 0, vS = 0, f = 1, D = 0.6, g = 0, u = 0, drop = 0,
    look = 0, legs = {}, dyA = 0, clock = 0, rest = true }
  v.B = { 0, 0, 0, 0, 1, 1, 0, 0, 1 } -- dy, pitch, roll, yaw, sy, sxz, side, fwd, sz
  if st.legged and st.P.swing and not own.soft then -- fgait4: + soft
    local mul = require("src.colosseum.Skeleton").mul34
    local use = rig.legs
    if st.code == "b" and #use > 2 then -- (a perched bird read as a flyer: wings among its legs - the two whose feet are lowest)
      use = { unpack(use) }
      table.sort(use, function(a, b) return (a.fy or 0) < (b.fy or 0) end)
      use = { use[1], use[2] }
      if use[1].x < use[2].x then use[1], use[2] = use[2], use[1] end
      if use[1].side == use[2].side then return nil end
    end
    for i, l in ipairs(use) do
      -- a "leg" that carries the head, an arm or another leg is not one to place
      for _, o in ipairs(rig.legs) do if o ~= l and o.hip > l.hip and o.hip <= l.hipEnd then return nil end end
      for _, a in ipairs(rig.arms or {}) do if a.joint > l.hip and a.joint <= l.hipEnd then return nil end end
      if st.headRoot and st.headRoot > l.hip and st.headRoot <= l.hipEnd then return nil end
      local rise = 0
      if st.sit then -- (how far this hip goes up when it stands)
        rise = (st.sit.lift or 0) + (st.sit.extra or 0)
        if st.sit.pitch then rise = rise + max(0, sin(st.sit.pitch) * (st.sit.zf - (l.hz or l.z or 0))) end
      end
      local okL, q = pcall(prepLeg, rig, l, rig.ground or 0, h, mul, rise)
      if not (okL and q) then return nil end
      v.legs[i] = q
    end
    v.skip = {} -- (the joints S.apply writes whole: Skeleton need not pose them)
    for _, q in ipairs(v.legs) do
      for j = q.hip + 1, q.last do if (q.part[j] == 3 and (j == q.foot or q.relF[j])) or (q.part[j] ~= 3 and q.rel[j]) then v.skip[j] = true else v.skip = nil; break end end
      if not v.skip then break end
    end
    local reach = {}
    for i, q in ipairs(v.legs) do reach[i] = q.stub and clamp(0.7 * q.hy, 0.09 * h, 0.20 * h) or (q.reach + 0.5 * q.sole) end
    table.sort(reach)
    v.L = max(0.05 * h, reach[floor((#reach + 1) / 2)])
    v.stub = v.legs[1].stub and v.legs[#v.legs].stub
    -- the hips' mean height and the sit's lift give the standing leg
    -- phases
    local n = #v.legs
    v.kind = (st.code == "b" or n == 2) and "b" or ((n == 4 or n == 3) and "q") or "m"
    local rows = {}
    if v.kind == "q" then -- (left and right within each pair: a turned body has both forefeet on one side of the middle)
      for _, fr in ipairs({ 1, -1 }) do
        local a, b
        for _, q in ipairs(v.legs) do if (q.front > 0) == (fr > 0) then if not a then a = q elseif not b then b = q end end end
        if a and b and a.side == b.side then a.side, b.side = (a.hx + a.ix >= b.hx + b.ix) and 1 or -1, (a.hx + a.ix >= b.hx + b.ix) and -1 or 1 end
      end
    end
    for i, q in ipairs(v.legs) do
      q.off = (q.side > 0) and 0 or 0.5
      if v.kind == "q" then q.name = (q.front > 0 and "fore" or "hind") .. (q.side > 0 and "A" or "B") end
      rows[q.side] = rows[q.side] or {}
      table.insert(rows[q.side], q)
      q.lenK = q.stub and 1 or clamp((q.reach + 0.5 * q.sole) / v.L, 0.5, 1.3)
    end
    if v.kind == "m" then
      for sd, r in pairs(rows) do
        table.sort(r, function(a, b) return a.iz > b.iz end)
        for i, q in ipairs(r) do q.off = ((i % 2 == 0) == (sd > 0)) and 0.5 or 0 end
      end
    end
    -- where the feet walk: under the hips more than the battle stance's spread
    local sitK = (st.sit and not st.sit.crouch) and 0.25 or 1
    for _, q in ipairs(v.legs) do
      local HL = max(0.2, q.hy + (st.sit and st.sit.lift or 0))
      if q.stub then q.nx0, q.nz0 = q.ix, q.iz
      else
        local dx, dz = q.ix - q.hx, (q.iz - q.hz) * sitK
        local lim = (v.kind == "b") and 0.10 or (v.kind == "q" and 0.16 or 9)
        q.nz0 = q.hz + clamp(dz, -lim * HL, lim * HL) + (own.nz or 0) * v.L - 0.35 * (v.kind == "b" and (q.toe + q.heel) * 0.5 or 0)
        local lx = (v.kind == "m") and 9 or 0.30
        q.nx0 = q.hx + clamp(dx, -lx * HL, lx * HL)
      end
      q.x, q.z, q.down, q.lift, q.th = q.ix, q.iz, true, 0, 0
    end
    v.width = 0
    for _, q in ipairs(v.legs) do v.width = max(v.width, abs(q.nx0 - (rig.cx or 0))) end
  else
    v.kind = "soft"
    v.L = max(0.3, 0.35 * h)
  end
  -- the trunk above the legs, if one joint carries it (shoulders turn against the hips)
  if rig.arms and rig.arms[1] and rig.arms[2] and #rig.legs > 0 then
    local j = rig.arms[1].joint
    local best
    while j and j > 1 do
      if holds(rig, j, "arms") then break end
      if rig.arms[2].joint >= j and rig.arms[2].joint <= rig.ends[j] then best = j end
      j = rig.parents[j]
    end
    if best ~= rig.arms[1].joint then v.chest = best end
  end
  -- the tail's own chain behind the hips
  if st.tailRoot and rig.tail then
    v.tail = {}
    for _, j in ipairs(rig.tail) do if j >= st.tailRoot then v.tail[#v.tail + 1] = j end end
    if #v.tail > 8 then local t = {}; for i = 1, 8 do t[i] = v.tail[floor(1 + (i - 1) * (#v.tail - 1) / 7)] end; v.tail = t end
  end
  if v.kind == "soft" and rig.tail then
    v.spine = {}
    for i, j in ipairs(rig.tail) do v.spine[i] = j end
    if #v.spine > 12 then local t = {}; for i = 1, 12 do t[i] = v.spine[floor(1 + (i - 1) * (#v.spine - 1) / 11)] end; v.spine = t end
  end
  S.stats.v2 = S.stats.v2 + 1
  return v
end

-- where the body is (world), before each step: the feet are held to the ground by it. Optional (straight ahead without)
function S.track(st, x, z, facing, y)
  local v = st.v2
  if not (v and x and z) then return end
  local r = (facing or 0) * pi / 180
  if v.tx then
    local dx, dz = x - v.tx, z - v.tz
    local c, s = cos(r), sin(r)
    v.mx, v.mz = c * dx - s * dz, s * dx + c * dz -- (its own left, its own ahead)
    local d = r - v.tr
    d = d - TAU * floor(d / TAU + 0.5)
    v.mt = d
    local hd = sqrt(dx * dx + dz * dz)
    v.my = (y and v.ty and hd > 0.02) and clamp((y - v.ty) / hd, -0.8, 0.8) or nil
  end
  v.tx, v.tz, v.tr, v.ty = x, z, r, y
end

-- ---- a step of time ----------------------------------------------------------------------------------
function S.step(st, dt, dist, speed)
  local v = st.v2
  local own = v.own
  dt = clamp(dt or 0, 0, 0.1)
  if dt <= 0 then return end
  local sc = max(0.05, st.scale or 1)
  local mx, mz, mt = v.mx, v.mz, v.mt or 0
  v.mx, v.mz, v.mt = nil, nil, nil
  if not mx then mx, mz = 0, dist or 0 end
  if mx * mx + mz * mz > (3 * (dist or 0) + 2) ^ 2 then mx, mz, mt = 0, dist or 0, 0 end -- (put somewhere else)
  mx, mz = mx / sc, mz / sc
  local moving = speed > 0.6
  local V = speed / sc                       -- model units a second
  local e8, e4 = 1 - exp(-8 * dt), 1 - exp(-4 * dt)
  local acc = (speed - v.vS) / dt
  v.vS = speed
  v.acc = v.acc + (clamp(acc / 120, -1, 1) - v.acc) * e8
  v.turn = v.turn + (clamp(mt / dt, -6, 6) - v.turn) * e8
  if v.my then v.slope = v.slope + (v.my - v.slope) * e8 elseif not moving then v.slope = v.slope + (0 - v.slope) * e4 * 0.3 end
  v.clock = (v.clock + dt) % 3600
  v.look = v.look + (clamp(v.turn * 0.22, -0.5, 0.5) - v.look) * e8
  S.fidget(st, v, dt, speed) -- fgait3
  local Lw = max(0.3, v.L * sc)              -- the leg in the field
  local Fr = (speed * S.M_PER_U) ^ 2 / (9.8 * Lw * S.M_PER_U)
  local u = smooth(0.5, 1.8, Fr)
  v.u = v.u + (u - v.u) * e4
  if v.kind == "soft" then
    v.w = v.w + ((moving and 1 or 0) - v.w) * (1 - exp(-6 * dt))
    S.softStep(st, v, dt, mx, mz, V, moving)
    S.softBody(st, v)
    return
  end
  -- the pace: the leg's own time, the sweep it can cover; what is left over is flight
  local fr = clamp(S.CAD / sqrt(Lw * S.M_PER_U), S.CAD_MIN, S.CAD_MAX) * (own.cad or 1)
  local sw = (S.SWING[1] + (S.SWING[2] - S.SWING[1]) * smooth(0.05, 1.6, Fr)) * (own.swing or 1)
  if v.stub then sw = min(sw, 0.55) end
  local travel = 2 * v.L * sin(sw)
  local Dw = v.kind == "m" and S.DUTY.m or S.DUTY.walk
  local f = V * Dw / travel
  local D = Dw
  local fmax = fr * (0.8 + 0.2 * v.u)
  if f > fmax then
    f = fmax
    D = travel * f / max(1e-3, V)
    local Dm = v.stub and 0.14 or S.DUTY.min
    if D < Dm then
      D = Dm
      f = V * D / travel
      if f > S.CAD_TOP then f = S.CAD_TOP; travel = V * D / f end -- (longer steps than its legs: a bound)
    end
  end
  -- standing: finish the step, bring the feet home, turn on the spot
  local limW = 0.22 * v.L
  local away = false
  if not moving then
    for _, q in ipairs(v.legs) do if not q.down or (q.x - q.ix) ^ 2 + (q.z - q.iz) ^ 2 > (q.home and 0.03 * v.L or limW) ^ 2 then away = true end end
    if away then f, D = max(1.1, min(fr, 2.6)), 0.55 end
  end
  local go = moving or away
  if go and v.rest then
    -- the first step: the foot that is behind goes first
    v.rest = false
    local best, bz
    for _, q in ipairs(v.legs) do local b = q.z - q.nz0; if not bz or b < bz then best, bz = q, b end end
    v.f, v.D = f, D
    if best then v.ph = (D - (v.kind == "q" and C.QUAD[0].off[best.name] or best.off) + 1e-4) % 1 end
  end
  if not go then v.rest = true end
  local ef = 1 - exp(-7 * dt)
  v.f, v.D = v.f + (f - v.f) * ef, v.D + (D - v.D) * ef
  f, D = v.f, v.D
  local hold = not go and v.w > 0.2 and (st.stand or 0) > 0.12 and (v.st or st).sit ~= nil -- fgait3: a risen body keeps its placed legs until it is down again
  v.w = v.w + (((go or hold) and 1 or 0) - v.w) * (1 - exp(-(go and 14 or 9) * dt))
  v.restT = go and 0 or (v.restT or 99) + dt
  if v.pose then v.pk = clamp(v.pk + (go and dt / 0.22 or (v.restT > S.SIT_WAIT and -dt / 0.70 or 0)), 0, 1) end -- (up in a fifth of a second; fgait3: a short halt is waited out standing, then it settles down slowly)
  v.amp = v.amp + ((moving and smooth(0.02, 0.5, Fr) or 0) - v.amp) * (1 - exp(-6 * dt))
  if v.kind == "q" then
    local g = smooth(0.35, 0.8, Fr) + smooth(4.5, 7.5, Fr * (own.gal or 1)) -- cpcanim2: gal (the cinematics' chases only: a gallop from a lower pace)
    v.g = v.g + (g - v.g) * e4
    local row = C.QUAD[floor(v.g + 0.5)]
    for _, q in ipairs(v.legs) do
      local d = row.off[q.name] - q.off
      d = d - floor(d + 0.5)
      q.off = (q.off + d * (v.rest and 1 or e4)) % 1
    end
  end
  if go then v.ph = (v.ph + f * dt) % 1 end
  local ct, stt = cos(mt), sin(mt)
  local Ts, Tw = D / f, (1 - D) / f
  local wt = v.turn
  local cap = 1.15 * v.L * sin(0.8)
  for _, q in ipairs(v.legs) do
    local s = go and (v.ph + q.off) % 1 or 0
    -- the ground passes under the body: a standing foot goes with it
    if q.down then
      local x, z = q.x - mx, q.z - mz
      q.x, q.z = x * ct - z * stt, x * stt + z * ct
    end
    if go and s >= D then
      if q.down then
        -- (standing still: only a foot that is out of place is picked up)
        if moving or (q.x - q.ix) ^ 2 + (q.z - q.iz) ^ 2 > (0.02 * v.L) ^ 2 then
          q.down, q.x0, q.z0, q.th0 = false, q.x, q.z, q.th
        end
      end
      if not q.down then
        local t = (s - D) / (1 - D)
        -- where it comes down: half a stand's travel ahead of its walking place
        local nx, nz = q.nx0, q.nz0
        local vx, vz = 0, 0
        if moving then
          vx, vz = -wt * nz * 0.8, -V + wt * nx * 0.8
          local px, pz = -vx * Ts * 0.5, -vz * Ts * 0.5
          local pl = sqrt(px * px + pz * pz)
          if pl > cap then px, pz = px * cap / pl, pz * cap / pl end
          nx, nz = nx + px, nz + pz
        else nx, nz = q.ix, q.iz end
        q.home = not moving
        -- an eased way there, meeting the ground at the ground's own speed
        local e = t * t * (3 - 2 * t)
        local hb = t * t * (t - 1) * Tw * 0.45
        local ha = t * (1 - t) * (1 - t) * Tw * 0.35
        q.x = q.x0 + (nx - q.x0) * e + (hb + ha) * vx
        q.z = q.z0 + (nz - q.z0) * e + (hb + ha) * vz
        local far = min(1, sqrt((nx - q.x0) ^ 2 + (nz - q.z0) ^ 2) / (0.35 * v.L))
        local up = (S.LIFT[1] + (S.LIFT[2] - S.LIFT[1]) * v.u) * (own.lift or 1) * v.L * (0.45 + 0.55 * far)
        q.lift = up * sin(pi * t ^ 0.85)
        local th0 = q.th0 or 0 -- (from the peel it left the ground with)
        q.th = (t < 0.45) and th0 * cos(t / 0.45 * pi * 0.5) or -0.18 * far * q.thK * sin((t - 0.45) / 0.55 * pi)
      end
    elseif go then
      if not q.down then -- (it lands: from here on the ground has it)
        local x, z = q.x - mx, q.z - mz
        q.x, q.z = x * ct - z * stt, x * stt + z * ct
      end
      q.down, q.lift = true, 0
      local t = s / D
      q.th = (moving and t > 0.6 and q.z < q.nz0) and (S.HEEL[1] + (S.HEEL[2] - S.HEEL[1]) * v.u) * q.thK * ((t - 0.6) / 0.4) ^ 2 * clamp((q.nz0 - q.z) / (0.3 * v.L), 0, 1) or 0
    else q.down, q.lift, q.th = true, 0, 0 end
    if own.tether then -- fgait4: loose feet never leave the body behind (x height; they skid a little instead)
      local r, dx, dz = own.tether * st.rig.height, q.x - q.nx0, q.z - q.nz0
      local d2 = dx * dx + dz * dz
      if d2 > r * r then local k = r / sqrt(d2); q.x, q.z = q.nx0 + dx * k, q.nz0 + dz * k end
    end
  end
  S.legBody(st, v, D, f, V)
end

-- the body of the legged: into v.B
function S.legBody(st, v, D, f, V)
  local own, base = v.own, st.ground or (st.rig.ground or 0)
  local sv = st.stand or 0
  st = v.st or st -- (a sitter walks as its standing pose's own state: FollowStand)
  local rig = st.rig
  local B, h, L, ph = v.B, rig.height, v.L, v.ph
  local w, a, u = v.w, v.amp, v.u
  local dy, pitch, roll, yaw, side = 0, 0, 0, 0, 0
  local heavy = smooth(6, 22, h * (st.scale or 1))
  local bobK, rollK = own.bob or 1, own.roll or 1
  -- legs' mean spread along the way (for the hips' turn), -1..1
  local zA, zB, nA, nB = 0, 0, 0, 0
  for _, q in ipairs(v.legs) do
    local z = clamp((q.z - q.nz0) / max(0.05, 0.7 * L), -1, 1)
    if q.side > 0 then zA, nA = zA + z, nA + 1 else zB, nB = zB + z, nB + 1 end
  end
  zA, zB = zA / max(1, nA), zB / max(1, nB)
  v.zA, v.zB = zA, zB
  local tf = max(0, 0.5 - D) / f
  local hop = min(0.10 * h, S.GRAV / max(0.05, st.scale or 1) * tf * tf / 8 + 0.25 * L * max(0, 0.5 - D)) -- the flight's rise
  if v.kind == "b" then
    local k = cos(2 * TAU * (ph - (0.5 + D) * 0.5))
    dy = (hop * 0.5 * (1 + k) * u - 0.025 * L * (1 - u) * (1 + k)) * a * bobK
    local shift = cos(TAU * (ph - D * 0.5)) -- +1: over its +x leg
    if v.stub then
      local wd = max(rig.width or 0, 0.3 * h)
      roll = -0.13 * shift * a * rollK * (1 - 0.35 * u)
      side = 0.05 * wd * shift * a
      yaw = -0.10 * (zA - zB) * a
      dy = dy + 0.02 * h * (0.5 + 0.5 * k) * a
    else
      roll = -(0.045 * (1 - u) + 0.02 * u + 0.035 * heavy) * shift * a * rollK
      side = min(0.35 * v.width, 0.10 * L) * (1 - 0.55 * u) * shift * a
      yaw = -0.07 * (zA - zB) * a
    end
    pitch = (0.03 + 0.10 * u * (1 - 0.6 * heavy)) * a + 0.10 * v.acc * w + 0.15 * math.atan(v.slope) * -1 * w
  elseif v.kind == "q" then
    local gal = clamp(v.g - 1, 0, 1)
    local wk = clamp(1 - v.g, 0, 1)
    local row = C.QUAD[2]
    local ps = cos(TAU * (ph - D * 0.5 - 0.035)) -- the hind legs under the body
    local k2 = cos(2 * TAU * (ph - (0.5 + D) * 0.5))
    pitch = -(0.075 * gal) * ps * a * bobK * clamp(1.4 * h / max(1, rig.length), 0.5, 1)
    dy = hop * 0.5 * (1 + k2) * a * bobK * (1 - wk) - 0.012 * L * wk * a
    local shift = cos(TAU * (ph - D * 0.5))
    roll = -(0.035 * wk + (v.stub and 0.07 or 0.012)) * shift * a * rollK
    side = min(0.25 * v.width, 0.05 * L) * wk * shift * a
    yaw = 0.025 * (1 - gal) * sin(TAU * ph) * a
    pitch = pitch + 0.05 * v.acc * w - 0.85 * math.atan(v.slope) * max(w, 0.6)
  else
    local k2 = cos(2 * TAU * ph)
    dy = 0.012 * h * k2 * a * bobK
    roll = 0.015 * sin(TAU * ph) * a * rollK
    yaw = 0.02 * sin(TAU * ph) * a
    pitch = 0.03 * v.acc * w - 0.85 * math.atan(v.slope) * max(w, 0.6)
  end
  -- into the turn
  roll = roll - C.bank(V, v.turn, 1.6 * L, 0.20) * w * (v.kind == "m" and 0.4 or 1)
  -- standing up from a sit / a crouch
  local sit = st.sit
  if v.pose then dy = dy + (base - (rig.ground or 0)) * v.pk * v.pk * (3 - 2 * v.pk) end -- (the standing pose's own floor)
  if sit and sv > 0 then
    if sit.pitch then local p = sit.pitch * sv; pitch = pitch + p; dy = dy + sit.zf * sin(p) + ((sit.lift or 0) + (sit.extra or 0)) * sv
    else dy = dy + sit.lift * sv end
  end
  -- low enough for the standing legs to reach their steps
  local need = 0
  local up0 = (rig.ground or 0) - base
  for _, q in ipairs(v.legs) do
    if q.down and not q.stub then
      local dz, dx = q.z - q.hz, q.x - q.hx
      local R2 = (0.985 * q.reach) ^ 2 - dz * dz - dx * dx
      local can = (R2 > 0 and sqrt(R2) or 0) + q.sole
      local have = q.hy + up0 + dy - sin(pitch) * q.hz - v.slope * q.z
      if have - can > need then need = have - can end
    end
  end
  need = min(need, S.DROP * L)
  v.drop = v.drop + (need * w - v.drop) * 0.35
  dy = dy - v.drop
  B[1], B[2], B[3], B[4], B[5], B[6], B[7], B[8], B[9] = dy, pitch, roll, yaw, 1, 1, side, 0, 1
end

-- ---- the legless ------------------------------------------------------------------------------------
function S.softStep(st, v, dt, mx, mz, V, moving)
  local rig, code = st.rig, st.code
  local h, len = rig.height, max(rig.length or 1, 1)
  local size = max(h, 0.6 * len)
  local stride
  if code == "j" then stride = clamp(1.1 * size + 0.10 * V, 0.8 * size, 2.6 * size)
  elseif code == "l" then stride = clamp(0.55 * size + 0.06 * V, 0.4 * size, 1.4 * size)
  elseif code == "s" then stride = max(0.9 * len, 1.1 * size) + 0.06 * V
  elseif code == "f" then stride = 1.3 * len + 0.10 * V
  else stride = 1.2 * size + 0.10 * V end
  local f = V / max(0.3, stride)
  local top = (code == "j" and 3.4) or (code == "l" and 2.6) or 2.2
  if f > top * (v.own.cad or 1) then f = top * (v.own.cad or 1) end
  v.f = v.f + (f - v.f) * (1 - exp(-6 * dt))
  v.stride = V > 0 and V / max(0.05, v.f) or stride
  if moving then v.ph = (v.ph + v.f * dt) % 1
  elseif v.w > 0.02 then
    -- run the hop / the crawl out to its end, then rest
    if v.ph > 0.03 then v.ph = min(1, v.ph + max(v.f, 1.2) * dt) % 1; if v.ph < 0.03 then v.ph = 0 end end
  end
  st.phase = v.ph
  if v.own.spin then -- fgait4: spinning along; stopping, the turn is finished and it faces ahead again
    local a = v.spin or 0
    if moving or a > 0 then
      a = a + TAU * v.own.spin * (moving and max(0.35, v.w) or 0.8) * dt
      if a >= TAU then a = moving and a - TAU or 0 end
    end
    v.spin = a
  end
end

function S.softBody(st, v)
  local rig, code, own, P = st.rig, st.code, v.own, st.P
  local B, h = v.B, rig.height
  local w, u, ph = v.w, v.u, v.ph
  local len, wid = max(rig.length or 1, 0.5), max(rig.width or 1, 0.5)
  local dy, pitch, roll, yaw, sy, sxz, side, fwd, sz = 0, 0, 0, 0, 1, 1, 0, 0, 1
  local bank = C.bank(v.vS / max(0.05, st.scale or 1), v.turn, 0.6 * h, 0.38) * w
  local bobK, rollK = own.bob or 1, own.roll or 1
  if P.clock then
    -- floaters, flyers, fish: a slow bob on two clocks, a lean with the way and into the start, a bank in turns
    local oc = TAU * st.clock
    local b = (code == "w") and 0.035 or (code == "f" and 0.03 or 0.05)
    dy = h * b * bobK * (sin(oc) + 0.35 * sin(2.3 * oc + 1)) * (1 - 0.25 * w)
    pitch = ((code == "h") and 0.16 or 0.13) * w * (0.55 + 0.45 * u) + 0.16 * v.acc
    pitch = min(pitch, 0.34 * clamp(1.6 * h / len, 0.35, 1))
    roll = ((code == "h") and 0.05 or 0.025) * sin(oc * 0.5 + 0.6) * rollK - bank
    if code == "f" then yaw = 0.07 * w * sin(TAU * ph); side = 0.03 * len * w * sin(TAU * ph - 1) end
    pitch = pitch - 0.6 * math.atan(v.slope) * w
  elseif P.hop then
    -- a hop: crouch and push on the ground (the body stays where it stands), then an arc, then the landing's give
    local c = 0.30
    local str = min(v.stride or h, 3 * max(h, 0.6 * len)) -- (a tiny one does not lag half its own length: it skids a little)
    if ph < c then
      local t = ph / c
      local sq = sin(pi * t)
      sy, sxz = 1 - 0.20 * sq * w, 1 + 0.10 * sq * w
      fwd = -str * (ph - c * 0.5) * w
      pitch = 0.10 * (2 * t - 1) * -1 * w
    else
      local t = (ph - c) / (1 - c)
      dy = min(0.30 * h, (0.14 + 0.06 * u) * h + 0.02 * str) * 4 * t * (1 - t) * w * bobK
      local st2 = sin(pi * t)
      sy, sxz = 1 + 0.08 * st2 * w, 1 - 0.04 * st2 * w
      fwd = -str * c * 0.5 * (1 - 2 * t) * w
      pitch = 0.16 * (2 * t - 1) * w
      -- (from the push's end -c/2 to the landing's start +c/2)
    end
    roll = -bank * 0.5
  elseif P.squash then
    -- a crawl: gather (short and high, the front stands), then reach (long and low): the body moves in pulls
    local s = sin(TAU * ph)
    local k = 0.13 * w * bobK * (0.8 + 0.4 * u)
    sz = 1 + k * s
    sy = 1 - 0.65 * k * s
    sxz = 1 - 0.25 * k * s
    fwd = (v.stride or h) / TAU * 0.75 * -cos(TAU * ph + 0.4) * w
    fwd = clamp(fwd, -0.16 * len, 0.16 * len)
    pitch = 0.03 * cos(TAU * ph) * w - 0.8 * math.atan(v.slope) * w
    roll = 0.035 * sin(pi * 2 * ph + 1) * w * rollK - bank * 0.3
    yaw = 0.05 * sin(TAU * ph + 0.5) * w
  elseif P.wave then
    -- a serpent: the body follows its own bends
    side = min(0.10 * len, 0.35 * wid) * w * sin(TAU * ph)
    yaw = 0.20 * w * cos(TAU * ph)
    roll = 0.03 * sin(TAU * ph + 0.8) * w
    pitch = -0.8 * math.atan(v.slope) * w
  else
    -- two / four legs the model does not show (a robe, a round body): a small rocking walk
    local k = cos(2 * TAU * ph)
    dy = 0.03 * h * (0.5 - 0.5 * k) * w * bobK
    roll = -0.10 * sin(TAU * ph) * w * rollK
    yaw = 0.09 * cos(TAU * ph) * w
    side = 0.04 * wid * sin(TAU * ph) * w
    pitch = 0.05 * w + 0.10 * v.acc
    roll = roll - bank * 0.6
  end
  -- its low ends stay off the floor
  if not P.clock then dy = dy + 0.5 * len * abs(sin(pitch + 0.8 * math.atan(v.slope) * w)) * 0.8 + 0.5 * wid * abs(sin(roll)) * 0.8 end
  if v.spin then yaw = yaw + v.spin end -- fgait4
  if S.UP[rig.dex or 0] then dy = dy + S.UP[rig.dex or 0] * h * w end -- fgait4
  B[1], B[2], B[3], B[4], B[5], B[6], B[7], B[8], B[9] = dy, pitch, roll, yaw, sy, sxz, side, fwd, sz
end

-- ---- the joints --------------------------------------------------------------------------------------
local T1, T2, T3, HW, KW, TMP = {}, {}, {}, {}, {}, {}
-- rotation about the unit axis (x, y, z) by a, through (px, py, pz)
local function rotAxis(o, x, y, z, a, px, py, pz)
  local c, s = cos(a), sin(a)
  local t = 1 - c
  o[1], o[2], o[3] = t * x * x + c, t * x * y - s * z, t * x * z + s * y
  o[5], o[6], o[7] = t * x * y + s * z, t * y * y + c, t * y * z - s * x
  o[9], o[10], o[11] = t * x * z - s * y, t * y * z + s * x, t * z * z + c
  o[4] = px - (o[1] * px + o[2] * py + o[3] * pz)
  o[8] = py - (o[5] * px + o[6] * py + o[7] * pz)
  o[12] = pz - (o[9] * px + o[10] * py + o[11] * pz)
  return o
end
local function put(w, m, k)
  if k >= 0.999 then for q = 1, 12 do w[q] = m[q] end
  else for q = 1, 12 do w[q] = w[q] + (m[q] - w[q]) * k end end
end
-- a chain bent about the vertical, joint after joint (angs[i] at chain[i]), in ONE pass over its joints: each joint takes
-- the turns of all the chain above it at once
local BA, BB, BR, angs = {}, {}, {}, {}
local function bendChain(sk, rig, chain, n)
  local W = sk.world
  local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
  local A, N = BA, BB
  A[1], A[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11], A[12] = 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0
  local first, last = chain[1], rig.ends[chain[1]]
  -- (joints come depth first: what lies past a lower chain joint's subtree goes back to the turn above it)
  local stack = sk._bend2
  if not stack then stack = {}; sk._bend2 = stack end
  local depth, nxt = 0, 1
  for k = first, last do
    while depth > 0 and k > stack[depth].e do depth = depth - 1 end
    if nxt <= n and k == chain[nxt] then
      local up = depth > 0 and stack[depth].m or A
      local w = W[k]
      local px = up[1] * w[4] + up[2] * w[8] + up[3] * w[12] + up[4]
      local py = up[5] * w[4] + up[6] * w[8] + up[7] * w[12] + up[8]
      local pz = up[9] * w[4] + up[10] * w[8] + up[11] * w[12] + up[12]
      depth = depth + 1
      local s = stack[depth]
      if not s then s = { m = {}, e = 0 }; stack[depth] = s end
      mul(N, S.G.rotAbout(BR, 2, angs[nxt], px, py, pz), up)
      local m = s.m
      for q = 1, 12 do m[q] = N[q] end
      s.e = rig.ends[k]
      nxt = nxt + 1
    end
    if depth > 0 then
      local w = W[k]
      mul(TMP, stack[depth].m, w)
      for q = 1, 12 do w[q] = TMP[q] end
    end
  end
end
S.bendChain, S._angs = bendChain, angs
-- the head turned once: pitch, then yaw, then roll about its root
local function turnHead(sk, rig, j, p, y, r, applySub)
  local w = sk.world[j]
  local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
  local rot = S.G.rotAbout
  local x0, y0, z0 = w[4], w[8], w[12]
  rot(BA, 1, p, x0, y0, z0)
  mul(BB, rot(BR, 2, y, x0, y0, z0), BA)
  if abs(r) > 0.01 then mul(BA, rot(BR, 3, r, x0, y0, z0), BB); applySub(sk, j, rig.ends[j], BA)
  else applySub(sk, j, rig.ends[j], BB) end
end

-- fgait3: IDLE FIDGETS over the battle idle while it stands around: it looks left and right, tilts its head, shakes it, sniffs at
-- the ground, swishes its tail; one at a time, seconds apart, slower for the big ones, gone at the first step.
S.FIDGET = not (os and os.getenv and os.getenv("FOLLOWFIDGET") == "0")
S.FIDGETS = { look = 3.2, tilt = 2.2, shake = 0.9, sniff = 1.8, tail = 2.4 } -- s each
local FID = { "look", "tilt", "look", "sniff", "tail", "shake", "tail" }
S.seed = 7
function S.fidget(st, v, dt, speed)
  if not S.FIDGET then return end
  local F = v.fid
  if not F then S.seed = (S.seed * 1103 + 377) % 65521; F = { r = S.seed, t = 2 + S.seed % 30 / 10 }; v.fid = F end
  if speed > 0.6 or v.w > 0.05 then F.k, F.t = nil, 2.5 + F.r % 30 / 10; return end
  if F.k then
    F.e = F.e + dt
    if F.e >= F.d then F.k = nil; F.t = 3 + F.r % 50 / 10 end
  else
    F.t = F.t - dt
    if F.t <= 0 then
      F.r = (F.r * 1103 + 377) % 65521
      F.k = FID[1 + F.r % #FID]
      if F.k == "tail" and not (v.tail and v.tail[1]) then F.k = "look" end
      F.s, F.e = F.r % 2 == 0 and 1 or -1, 0
      F.d = S.FIDGETS[F.k] * clamp(sqrt(st.rig.height * (st.scale or 1) / 8), 0.8, 1.7)
    end
  end
end
function S.fidgetApply(sk, st, v, applySub)
  local F = v.fid
  local rig = st.rig
  local x = F.e / F.d
  local e = smooth(0, 0.22, x) * (1 - smooth(0.78, 1, x))
  if F.k == "tail" then
    local tl = v.tail
    local n = #tl
    for i = 1, n do angs[i] = 0.55 / sqrt(n) * e * sin(TAU * 3 * x - 0.5 * i) end
    if n >= 1 then bendChain(sk, rig, tl, n) end
    return
  end
  local j = st.headRoot
  if not (j and j > 2 and sk.world[j]) then return end
  local p, y, r = 0, 0, 0
  if F.k == "look" then y = 0.50 * F.s * sin(TAU * x) * e; p = -0.05 * e
  elseif F.k == "tilt" then r = 0.26 * F.s * e; y = 0.12 * F.s * e
  elseif F.k == "shake" then y = 0.20 * sin(TAU * 4 * x) * e
  else p = (0.20 + 0.05 * sin(TAU * 4 * x)) * e end
  turnHead(sk, rig, j, p, y, r, applySub)
end

function S.apply(sk, st)
  local v = st.v2
  if v.fid and v.fid.k and v.w < 0.2 then S.fidgetApply(sk, v.st or st, v, S.G.applySub) end -- fgait3
  local w = v.w
  local g0, sv = st.ground or st.rig.ground or 0, st.stand or 0
  st = v.st or st
  local rig = st.rig
  if w < 0.01 and not st.P.wave and v.kind ~= "soft" then return end
  local G = S.G
  local rotAbout, applySub = G.rotAbout, G.applySub
  local W = sk.world
  local B = v.B
  local dy, pitch, roll, yaw, side = B[1], B[2], B[3], B[4], B[7]
  if v.kind == "soft" then return S.softApply(sk, st, v, rotAbout, applySub) end
  local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
  local cy, sy = cos(yaw), sin(yaw)
  local cp, sp = cos(pitch), sin(pitch)
  local cr, sr = cos(roll), sin(roll)
  local a12, a13, a32, a33 = sy * sp, sy * cp, cy * sp, cy * cp
  local r1, r2, r3 = cy * cr + a12 * sr, -cy * sr + a12 * cr, a13
  local r4, r5, r6 = cp * sr, cp * cr, -sp
  local r7, r8, r9 = -sy * cr + a32 * sr, sy * sr + a32 * cr, a33
  local ns = #v.legs
  local slA = math.atan(v.slope)
  for i = 1, ns do
    local q = v.legs[i]
    local hw = W[q.hip]
    -- the ankle's place over the ground: rolled about the toe (heel up) or the heel (toe up)
    local th = q.th
    local pv = th > 0 and q.toe or q.heel
    local a = th - slA
    local c, s = cos(a), sin(a)
    local cS, sS = cos(-slA), sin(-slA)
    -- pivot on the ground: (z + pv), the ankle from it (-pv, sole) turned by a about x
    local gz = q.z + pv * cS
    local gy = v.slope * (q.z + pv * cS) + q.lift
    local tx = q.x
    local ty = gy + c * q.sole - s * -pv
    local tz = gz + s * q.sole + c * -pv
    -- into the model: the body's turn and offset taken out
    local mx = r1 * tx + r4 * ty + r7 * tz - side
    local my = r2 * tx + r5 * ty + r8 * tz - dy + g0
    local mz = r3 * tx + r6 * ty + r9 * tz - B[8]
    -- the foot's own turn: R^-1 Rx(a) F0
    local F0 = q.F0
    local e1, e2, e3 = F0[1], F0[2], F0[3]
    local e5, e6, e7 = c * F0[5] - s * F0[9], c * F0[6] - s * F0[10], c * F0[7] - s * F0[11]
    local e9, e10, e11 = s * F0[5] + c * F0[9], s * F0[6] + c * F0[10], s * F0[7] + c * F0[11]
    local Fm = T3
    Fm[1], Fm[2], Fm[3] = r1 * e1 + r4 * e5 + r7 * e9, r1 * e2 + r4 * e6 + r7 * e10, r1 * e3 + r4 * e7 + r7 * e11
    Fm[5], Fm[6], Fm[7] = r2 * e1 + r5 * e5 + r8 * e9, r2 * e2 + r5 * e6 + r8 * e10, r2 * e3 + r5 * e7 + r8 * e11
    Fm[9], Fm[10], Fm[11] = r3 * e1 + r6 * e5 + r9 * e9, r3 * e2 + r6 * e6 + r9 * e10, r3 * e3 + r6 * e7 + r9 * e11
    if not q.stub then
      -- hip -> knee -> ankle
      local hx, hy, hz = hw[4], hw[8], hw[12]
      local dx, ddy, dz = mx - hx, my - hy, mz - hz
      local d = sqrt(dx * dx + ddy * ddy + dz * dz)
      if d < 1e-4 then d = 1e-4 end
      local rf = q.rel[q.foot]
      local fx, fy, fz = hw[1] * rf[4] + hw[2] * rf[8] + hw[3] * rf[12] + hx, hw[5] * rf[4] + hw[6] * rf[8] + hw[7] * rf[12] + hy, hw[9] * rf[4] + hw[10] * rf[8] + hw[11] * rf[12] + hz
      local Tk
      if q.knee then
        local lo, hi = abs(q.a - q.b) * 1.05 + 1e-3, 0.998 * q.reach
        local dd = clamp(d, lo, hi)
        local rk = q.rel[q.knee]
        local kx, ky, kz = hw[1] * rk[4] + hw[2] * rk[8] + hw[3] * rk[12] + hx, hw[5] * rk[4] + hw[6] * rk[8] + hw[7] * rk[12] + hy, hw[9] * rk[4] + hw[10] * rk[8] + hw[11] * rk[12] + hz
        -- the angle at the knee now and wanted
        local ax, ay, az, bx, by, bz = hx - kx, hy - ky, hz - kz, fx - kx, fy - ky, fz - kz
        local la, lb = q.a, q.b
        local c0 = clamp((ax * bx + ay * by + az * bz) / max(1e-9, la * lb), -1, 1)
        local c1 = clamp((la * la + lb * lb - dd * dd) / (2 * la * lb), -1, 1)
        local nx, ny, nz = hw[1] * q.nx + hw[2] * q.ny + hw[3] * q.nz, hw[5] * q.nx + hw[6] * q.ny + hw[7] * q.nz, hw[9] * q.nx + hw[10] * q.ny + hw[11] * q.nz
        local nl = sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / nl, ny / nl, nz / nl
        -- (n = thigh x (hip -> foot): the shin folds back about +n when the angle closes)
        local delta = acos(c0) - acos(c1)
        Tk = rotAxis(T2, nx, ny, nz, delta, kx, ky, kz)
        fx, fy, fz = Tk[1] * fx + Tk[2] * fy + Tk[3] * fz + Tk[4], Tk[5] * fx + Tk[6] * fy + Tk[7] * fz + Tk[8], Tk[9] * fx + Tk[10] * fy + Tk[11] * fz + Tk[12]
      end
      -- the thigh turns the foot's way to the spot (the least turn)
      local gx, gy2, gz2 = fx - hx, fy - hy, fz - hz
      local gl = max(1e-6, sqrt(gx * gx + gy2 * gy2 + gz2 * gz2))
      local ux, uy, uz = gx / gl, gy2 / gl, gz2 / gl
      local vx, vy, vz = dx / d, ddy / d, dz / d
      local X, Y, Z = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
      local sl = sqrt(X * X + Y * Y + Z * Z)
      local ang = atan2(sl, ux * vx + uy * vy + uz * vz)
      if sl > 1e-6 then rotAxis(T1, X / sl, Y / sl, Z / sl, ang, hx, hy, hz) else rotAxis(T1, 1, 0, 0, 0, hx, hy, hz) end
      -- where the bones end; the foot leaves them by a little at most
      local ex, ey, ez = hx + vx * gl, hy + vy * gl, hz + vz * gl
      local ox, oy, oz = mx - ex, my - ey, mz - ez
      local ol = sqrt(ox * ox + oy * oy + oz * oz)
      local lim = S.STRETCH * v.L * (q.knee and 1 or 3)
      if ol > lim then local k = lim / ol; mx, my, mz = ex + ox * k, ey + oy * k, ez + oz * k end
      mul(HW, T1, hw)
      if Tk then mul(TMP, Tk, hw); mul(KW, T1, TMP) end
    end
    Fm[4], Fm[8], Fm[12] = mx, my, mz
    for j = q.hip, q.last do
      local p, wj = q.part[j], W[j]
      if wj then
        if p == 3 then
          if j == q.foot then put(wj, Fm, w)
          elseif q.relF[j] then mul(TMP, Fm, q.relF[j]); put(wj, TMP, w) end
        elseif j == q.hip then put(wj, HW, w)
        elseif q.rel[j] then mul(TMP, (p == 2) and KW or HW, q.rel[j]); put(wj, TMP, w) end
      end
    end
  end
  -- above the legs
  local a, u, ph = v.amp, v.u, v.ph
  local T = T1
  local sit = st.sit
  local sitP = (sit and sit.pitch or 0) * sv
  if v.chest then
    local cw = W[v.chest]
    local tw = (v.zA - v.zB) * (0.12 + 0.05 * u) * a -- the shoulders turn against the hips
    if abs(tw) > 1e-3 then rotAbout(T, 2, tw, cw[4], cw[8], cw[12]); applySub(sk, v.chest, rig.ends[v.chest], T) end
  end
  if v.kind == "b" and rig.arms and a > 0.01 then
    for _, ar in ipairs(rig.arms) do
      local aw, tw = W[ar.joint], W[ar.last]
      if aw then
        if not ar.hang then
          -- (an arm held out or up swings less: a hanging one is a pendulum)
          local n, my2, ml = 0, 0, 0
          for j = ar.joint + 1, ar.last do n = n + 1; my2 = my2 + aw[8] - W[j][8]; ml = ml + dist3(aw, W[j]) end
          ar.hang = clamp(0.35 + 0.75 * my2 / max(1e-3, ml), 0.25, 1)
        end
        local zn = ar.side > 0 and v.zA or v.zB
        rotAbout(T, 1, (0.42 + 0.22 * u) * ar.hang * zn * a, aw[4], aw[8], aw[12])
        applySub(sk, ar.joint, ar.last, T)
      end
    end
  end
  local hr = st.headRoot and W[st.headRoot]
  if hr then
    -- the head: level against the body's pitch and roll, a small nod with the step, looking into the turn
    local nod = 0.03 * a * cos(2 * TAU * ph)
    turnHead(sk, rig, st.headRoot, -(v.kind == "q" and 0.7 or 0.8) * (pitch - sitP) - (sit and sit.rear and sitP or 0) + nod,
      (v.look - 0.8 * yaw) * w, -0.7 * roll, applySub)
  end
  local tl = v.tail
  if tl and tl[1] then
    -- the tail trails: a sway that runs down it, lagging the hips; it swings out of a turn
    local n = #tl
    local A = (0.20 + 0.05 * u) * a / sqrt(n)
    local out = -clamp(v.turn * 0.10, -0.35, 0.35) * w / n
    if sit and not sit.crouch and sv > 0.01 and (rig.ends[tl[1]] - tl[1]) <= G.SIT_LEG_MAXJ then S.tailUp(sk, rig, sv, tl[1], rotAbout, applySub) end
    for i = 1, n do angs[i] = A * sin(TAU * ph - 0.6 * i) + out end
    bendChain(sk, rig, tl, n)
  end
end

-- a sitter's tail lifted off the floor while it walks (FollowGait's rule)
function S.tailUp(sk, rig, sv, root, rotAbout, applySub)
  local G = S.G
  local tr = sk.world[root]
  if not tr then return end
  local zs, nz, e = 0, 0, rig.ends[root]
  for j = root + 1, e do local wj = sk.world[j]; if wj then zs, nz = zs + wj[12] - tr[12], nz + 1 end end
  local dir = (nz > 0 and zs > 0) and -1 or 1
  rotAbout(T2, 1, dir * G.SIT_TAIL * pi / 180 * sv, tr[4], tr[8], tr[12])
  applySub(sk, root, e, T2)
end

-- the bends of a serpent / a fish / a trailing body
function S.softApply(sk, st, v, rotAbout, applySub)
  local rig, P, W = st.rig, st.P, sk.world
  local sp = v.spine
  local T = T1
  local w = v.w
  local hr = st.headRoot and W[st.headRoot]
  if P.wave and sp and #sp >= 2 then
    if not v.lag then
      -- the bend runs down the body at the ground's pace: the lag of a joint = its way along the body
      v.lag = {}
      local tot = 0
      for i = 2, #sp do tot = tot + dist3(W[sp[i]], W[sp[i - 1]]) end
      local s = 0
      for i = 1, #sp do if i > 1 then s = s + dist3(W[sp[i]], W[sp[i - 1]]) end; v.lag[i] = s / max(1e-3, tot) end
    end
    local n = #sp
    local fish = P.clock ~= nil
    local base = TAU * (v.ph + (fish and st.clock or 0))
    local A = (fish and 0.75 or 0.95) * (max(w, fish and 0.3 or 0.12)) / n * 2.2
    local out = -clamp(v.turn * 0.12, -0.5, 0.5) * w / n
    for i = 1, n do angs[i] = A * sin(base - TAU * 0.9 * v.lag[i]) * (0.35 + 0.65 * v.lag[i]) + out end
    bendChain(sk, rig, sp, n)
    return
  end
  if w < 0.01 then return end
  if hr and st.headRoot > 2 then
    turnHead(sk, rig, st.headRoot, -0.5 * v.B[2], v.look * w, 0, applySub)
  end
end

return S
