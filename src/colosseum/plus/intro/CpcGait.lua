-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: REALISTIC RUNNING / WALKING FOR THE CHASES AND CAPTURES (cpgait1). The user (2026-12-27): "many of
-- the pokemon in the capture and chase scenes need better walking/running animations should be more relistic".
-- The disc's battle models carry no walk / run rows in their .pkx motion tables (idle, attacks, hit, faint ...: see
-- follow/FollowClips), so every runner moves on a procedural gait laid over its own idle clip (CpiRig ops). This module is
-- the gait maths (pure: no love.*, the tests run it windowless):
--   * the PHASE runs with the DISTANCE covered: one cycle per stride length, the stride from the leg's length (a measured
--     share of the body height, M.SPECIES[who].legF), its swing angle and the gait's duty factor. During stance the foot's
--     offset under the hip moves back LINEARLY at exactly the ground speed (no skating), the swing returns it with an ease
--     and a knee tuck that peaks mid-swing (the foot clears the ground);
--   * WALK <-> RUN by the speed in leg lengths a second (bipeds: duty 0.6 -> 0.38, a longer swing, a flight bump; giants
--     plod: little flight, more waddle), quadrupeds WALK (lateral four-beat) -> TROT (diagonal pairs) -> GALLOP (rotary);
--   * the GAIT WEIGHT and the walk/run share are eased (accel / decel ramps), so a stop or a start does not snap;
--   * the BODY: weight shift over the stance leg (roll + side), counter-swinging arms, shoulder twist against the hips,
--     a forward lean with speed and acceleration (back when braking), a level gaze, the tail lifted and swaying;
--   * BANK into turns (centripetal lean), PITCH with the ground's slope, fliers beat faster on a climb and glide (slow
--     beats) on a descent.
-- Original code. -- cpgait1

local M = {}
M.OFF = false -- true = the old gaits (before sheets)
local sin, cos, pi, min, max, abs, sqrt, atan = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.atan
local TAU = 2 * pi

-- per species: legF = hip -> foot length x the body height (the kit's rig probe on the user's cache: gaitprobe lines),
-- heavy 0..1 (a plodding giant: short swing, little flight, a waddle), arm = arm swing (rad), lean = forward lean at a
-- run (rad), tail = tail lift at a run (rad), reach = thigh swing (rad) walk / run, knee = the swing's knee tuck (rad).
-- quad = a quadruped (CpiChase's beasts): reach = the aim tangent at a gallop.
M.SPECIES = {
  groudon = { legF = 0.36, heavy = 1.0, arm = 0.22, lean = 0.14, tail = 0.22, reach = { 0.34, 0.52 }, knee = { 0.55, 1.0 } },
  regirock = { legF = 0.32, heavy = 0.85, arm = 0.38, lean = 0.08, reach = { 0.32, 0.5 }, knee = { 0.5, 0.9 } },
  regice = { legF = 0.33, heavy = 1.0, arm = 0.38, lean = 0.08, reach = { 0.3, 0.46 }, knee = { 0.5, 0.85 } },
  registeel = { legF = 0.33, heavy = 0.8, arm = 0.40, lean = 0.10, reach = { 0.33, 0.52 }, knee = { 0.5, 0.95 } },
  deoxys = { legF = 0.52, heavy = 0.0, arm = 0.55, lean = 0.26, tail = 0, reach = { 0.42, 0.7 }, knee = { 0.7, 1.35 } },
  raikou = { quad = true, legF = 0.42 }, entei = { quad = true, legF = 0.42 }, suicune = { quad = true, legF = 0.44 },
  houndoom = { quad = true, legF = 0.42 }, -- cpgait3: the hunters' Shadow Pokemon walking in (CpcWalkIn)
  tyranitar = { legF = 0.30, heavy = 0.75, arm = 0.18, lean = 0.12, tail = 0.18, reach = { 0.32, 0.5 }, knee = { 0.5, 0.95 } }, -- cpgait3
}
-- the legs CpiRig's guess gets wrong (the kit's idle-posed probe: gaitleaf chains; joint numbers of the user's models,
-- no disc data): { hip, knee, foot } per side (+x = its left), arm roots. GROUDON's guess took two toe stubs under the
-- root, REGISTEEL's took the pelvis as one leg, DEOXYS's found no legs, REGICE's only the shins.
M.RIG = {
  groudon = { legL = { 16, 19, 23 }, legR = { 27, 30, 34 },
    spine = 45, neck = 48, head = 49, tail = { 39, 40, 41, 42 }, armL = 60, armR = 68 }, -- cpgait2: the trunk above the hips, the neck / head, the tail chain, the shoulders (gait2 skeldump)
  registeel = { legL = { 41, 44, 46 }, legR = { 50, 53, 55 }, spine = 6, armL = 12, armR = 26 }, -- cpgait2: the chest above the pelvis
  deoxys = { legL = { 10, 11, 13 }, legR = { 17, 18, 20 }, armL = 37, armR = 51, spine = 24, neck = 28, head = 29 }, -- cpgait2: + waist / neck / head
  regice = { legL = { 9, 11, 12 }, legR = { 20, 22, 23 }, armL = 13, armR = 24, -- cpgait2: + the arms on the legs' joint set
    spine = 3, spineFirst = true, noHead = true }, -- cpgait3: the skin palette (gait3 skin dump) uses ONLY the first joint set (3..30; the 31.. duplicate set - CpiRig's head 34 / spine 31 - is unskinned): the body joint 3 carries the trunk (195 verts) -> the trunk leans / twists on 3 FIRST, then the legs re-aim (they hang off 3), no head ops
  regirock = { spine = 32 }, -- cpgait2: the arm girdle (its legs hang off the pelvis joint CpiRig took for the spine - a bend there tipped them)
}
-- cpgait3: wing roots for the fliers (gait3 skeldump + skin palette: the skinned shoulder joint each side, +x = its left): fold / sweep in dives, spread in glides
M.WING = { -- { root, tip } per side (tip = the wing's far joint: the aim direction)
  lugia = { L = { 6, 13 }, R = { 17, 24 } }, hooh = { L = { 29, 39 }, R = { 47, 57 } }, articuno = { L = { 46, 51 }, R = { 53, 58 } },
  zapdos = { L = { 17, 23 }, R = { 26, 30 } }, moltres = { L = { 95, 99 }, R = { 111, 115 } },
  latias = { L = { 5, 8 }, R = { 12, 15 } }, latios = { L = { 6, 8 }, R = { 12, 14 } },
  skarmory = { L = { 82, 86 }, R = { 104, 108 } }, -- cptrail6: the hunters' flier (gait4 skel dump): each wing = 4 blade chains off the body joint; the aim rides on the 3rd chain
}
-- cptrail6: wings built of separate blade chains (no common wing joint): the other chains' roots per side turn with the aimed one
M.WING_FAN = { skarmory = { L = { 70, 75, 87 }, R = { 92, 97, 109 } } }
M.WING_DIVE = { 0.45, -0.12, -0.9 } -- cpgait3: the folded wing's direction (its left wing; model space, +z forward): swept back along the body, tips low
M.WING_GLIDE = { 1, 0.05, -0.12 } -- cpgait3: the glide's spread (level, a touch of dihedral, slightly swept)
-- cpgait3: the fliers' wing ops from the climb share c = vy / speed: a dive (c < -0.12) folds the wings back (the clip's
-- flap fades under the aim; the beat rate drops with it), a shallow descent holds them spread in a glide, a climb flaps
-- free (CpcGait.flyRate beats faster). Returns fx, the rate factor, the dive weight.
function M.wings(who, vy, sp, k, turn)
  local W = M.WING[who]
  if M.OFF or not W then return nil, 1, 0 end
  local function clamp(x, a, b) return x < a and a or (x > b and b or x) end -- (this sits above the file's helpers)
  local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end
  local c = clamp((vy or 0) / max(sp or 0, 1), -1, 1)
  local kk = clamp(k or 1, 0, 1)
  local dW = smooth(-0.12, -0.45, c) * kk
  local gW = smooth(0.0, -0.15, c) * (1 - dW) * kk
  local fx = {}
  local tw = clamp((turn or 0) / 1.5, -1, 1) * kk -- (+ = turning left: the inner (left) wing dips, the outer lifts)
  for _, s in ipairs({ "L", "R" }) do
    local sg = (s == "L") and 1 or -1
    if dW > 0.02 then fx[#fx + 1] = { "aim", "wing" .. s, { sg * M.WING_DIVE[1], M.WING_DIVE[2], M.WING_DIVE[3] }, 0.75 * dW } end
    if gW > 0.02 then fx[#fx + 1] = { "aim", "wing" .. s, { sg * M.WING_GLIDE[1], M.WING_GLIDE[2] - 0.25 * tw * sg, M.WING_GLIDE[3] }, 0.6 * gW } end
  end
  return fx, 1 - 0.65 * dW - 0.35 * gW, dW
end
M.CLIPS = true -- cpgait2: false = no authored clips (CpcClips), the cpgait1 procedural gait everywhere
-- cpgait4: QUADRUPED rigs CpiRig cannot find (the kit's gaitprobe: HOUNDOOM classifies as four "arms" - no legs, no quad
-- body - so its gallop ops all missed and it slid in stiff-legged). Joint numbers of the user's model (gait3 skel / skin
-- dumps; no disc data): per leg { root (the skinned hip / shoulder), low (the hock / carpus the fold bends at), tip (the
-- toe) }, A = its left (+x); chest = the front body's root (it turns about the hips for the spine flex), hips, neck, snout.
M.QRIG = {
  houndoom = { hindA = { 26, 28, 33 }, hindB = { 35, 37, 42 }, foreA = { 54, 57, 60 }, foreB = { 46, 49, 52 }, chest = 43, hips = { 26, 35 }, neck = 64, snout = 77 },
}
local function quadFix(rig, Q)
  local n, last = rig.n or 0, rig.last or {}
  local function ok(j) return j and j <= n and last[j] end
  local gait = {}
  for _, leg in ipairs({ "hindA", "hindB", "foreA", "foreB" }) do
    local e = Q[leg]
    if not (ok(e[1]) and ok(e[2]) and e[3] <= n) then return false end
    gait[leg] = { root = e[1], tip = e[3], path = { e[1], e[2], e[3] } }
    gait[leg .. "low"] = { root = e[2], tip = e[3], path = { e[2], e[3] } }
  end
  if not ok(Q.chest) then return false end
  rig.quad = { gait = gait, chest = Q.chest, fore = { { Q.chest, last[Q.chest] } }, hipJ = Q.hips, front = { Q.foreA[1], Q.foreB[1] },
    neck = ok(Q.neck) and Q.neck or nil, snout = (Q.snout and Q.snout <= n) and Q.snout or nil, tail = rig.tail, cpgait4 = true }
  rig.repose = nil -- (the rig is fixed: no re-classify from the posed frame)
  return true
end
M.quadFix = quadFix
-- put M.RIG[who]'s legs on a CpiRig rig (once): legL / legR = { root, tip, path = { hip, knee, foot } }
function M.fixRig(rig, who)
  local F = M.RIG[who]
  local WG = M.WING[who] -- cpgait3
  local QF = M.QRIG[who] -- cpgait4
  if not (rig and (F or WG or QF)) or rig.cpgait1 then return rig end
  rig.cpgait1 = true
  if QF and not (rig.quad and not rig.quad.cpgait4 and rig.quad.gait and rig.quad.gait.hindA) then pcall(quadFix, rig, QF) end -- cpgait4
  local n = rig.n or 0
  if WG then for _, s in ipairs({ "L", "R" }) do local e = WG[s] -- cpgait3: the wing as a CpiRig part (root -> tip; its subtree turns)
    if e and e[1] <= n and e[2] <= n then rig["wing" .. s] = { root = e[1], tip = e[2], path = { e[1], e[2] }, kind = "wing", side = s } end
    local fan = M.WING_FAN[who] and M.WING_FAN[who][s] -- cptrail6: the other blade chains turn with it (CpiRig aim: P.roots)
    if fan and rig["wing" .. s] then local rs = {}; for _, j in ipairs(fan) do if j <= n then rs[#rs + 1] = j end end; rig["wing" .. s].roots = rs end
  end end
  F = F or {}
  for _, s in ipairs({ "L", "R" }) do
    local l = F["leg" .. s]
    if l and l[3] <= n then rig["leg" .. s] = { root = l[1], tip = l[3], path = { l[1], l[2], l[3] }, kind = "leg", side = s, front = "B" } end
    local a = F["arm" .. s]
    if a and a <= n and rig.last and rig.last[a] then rig["arm" .. s] = { root = a, tip = rig.last[a], path = { a }, kind = "arm", side = s } end
  end
  -- cpgait2: the trunk / neck / head / tail joints (CpiRig's partOf reads rig.spine / rig.neck / rig.head / rig.tail)
  if F.spine and F.spine <= n then rig.spine = F.spine; rig.head = (F.head and F.head <= n) and F.head or rig.head end
  if F.neck and F.neck <= n then rig.neck = F.neck end
  if F.tail and F.tail[#F.tail] <= n then rig.tail = { root = F.tail[1], tip = F.tail[#F.tail], path = F.tail, kind = "tail" } end
  return rig
end
M.BIPED = { legF = 0.32, heavy = 0.4, arm = 0.35, lean = 0.12, tail = 0.15, reach = { 0.36, 0.58 }, knee = { 0.6, 1.1 } }
M.DUTY = { walk = 0.6, run = 0.38 } -- bipeds: the share of a cycle each foot is down
-- quadrupeds: gait g 0 walk / 1 trot / 2 gallop -> duty, leg phase offsets, reach / fold / spine scale
M.QUAD = {
  [0] = { duty = 0.64, off = { hindA = 0.0, foreA = 0.25, hindB = 0.5, foreB = 0.75 }, reach = 0.55, fold = 0.55, spine = 0.25, bob = 0.0 },
  [1] = { duty = 0.5, off = { hindA = 0.0, foreB = 0.0, hindB = 0.5, foreA = 0.5 }, reach = 0.75, fold = 0.8, spine = 0.45, bob = 0.35 },
  [2] = { duty = 0.36, off = { hindA = 0.0, hindB = 0.07, foreA = 0.5, foreB = 0.43 }, reach = 1.0, fold = 1.0, spine = 1.0, bob = 1.0 },
}
M.LEGS = { "hindA", "hindB", "foreA", "foreB" }
M.EASE = 4.0 -- 1/s: how fast the gait weight and the walk/run share follow the speed (accel / decel ramps)

local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end
M.smooth = smooth

function M.spec(who) return M.SPECIES[who] or M.BIPED end
function M.legLen(who, H) return (M.spec(who).legF or 0.32) * (H or 20) end

-- one leg's phase p (0..1, 0 = foot strike) with duty D -> z (-1 = foot behind the hip .. +1 ahead), lift (0..1 swing
-- tuck), stance (true while down). Stance: z falls LINEARLY 1 -> -1 (the foot moves back at the ground speed); swing:
-- an eased return -1 -> 1, the tuck a sine bump.
function M.leg(p, D)
  p = p % 1
  if p < D then return 1 - 2 * p / D, 0, true end
  local s = (p - D) / (1 - D)
  return -cos(pi * s), sin(pi * s), false
end

-- the walk/run share u (0 walk .. 1 run) of a biped at speed v (u/s), or the quadruped gait g (0 walk .. 2 gallop)
function M.share(who, H, v)
  local r = v / max(1e-3, M.legLen(who, H)) -- leg lengths a second
  local S = M.spec(who)
  if S.quad then return smooth(0.8, 1.3, r) + smooth(1.9, 2.6, r) end
  local h = S.heavy or 0
  return smooth(1.0 + 0.3 * h, 2.0 + 0.4 * h, r)
end

-- the biped's swing (rad) and duty at share u
local function bipedRD(S, u)
  local R = S.reach or M.BIPED.reach
  return lerp(R[1], R[2], u), lerp(M.DUTY.walk, M.DUTY.run, u)
end
-- the quadruped gait row at g (interpolated scalars; offsets from the nearer row)
function M.quadRow(g)
  g = clamp(g or 2, 0, 2)
  local i = math.floor(g)
  if i >= 2 then return M.QUAD[2] end
  local A, B, t = M.QUAD[i], M.QUAD[i + 1], g - i
  local row = { off = (t < 0.5) and A.off or B.off }
  for _, k in ipairs({ "duty", "reach", "fold", "spine", "bob" }) do row[k] = lerp(A[k], B[k], t) end
  return row
end

-- cpgait2: the sprint share (0 run .. 1 sprint) of a biped at speed v (leg lengths a second past the run)
function M.sprint(who, H, v)
  local S = M.spec(who)
  if S.quad then return 0 end
  local h = S.heavy or 0
  return smooth(2.6 + 0.5 * h, 3.6 + 0.7 * h, v / max(1e-3, M.legLen(who, H)))
end
local Clips -- cpgait2 (lazy: CpcClips requires this module)
-- cpgait2: the cycle the PLAYING gait sweeps: the authored clips' blended duty / reach where the species has clips (their
-- linear stance covers exactly this ground), else M.cycle (the procedural gait)
function M.cycleOf(who, H, u, reachQ, s)
  Clips = Clips or require("src.colosseum.plus.intro.CpcClips")
  local cd, cr, ck = Clips.meta(who, u, s)
  if cd then
    local L = M.legLen(who, H)
    if ck == "quad" then local rt = (reachQ or 0.8) * cr; return 2 * L * (rt / sqrt(1 + rt * rt)) / cd end
    return 2 * L * sin(cr) / cd
  end
  return M.cycle(who, H, u, reachQ)
end
-- ground covered in one full cycle (both feet / all four strike once): the stance sweep over the duty share
function M.cycle(who, H, u, reachQ)
  local S, L = M.spec(who), M.legLen(who, H)
  if S.quad then
    local row = M.quadRow(u)
    local rt = (reachQ or 0.8) * row.reach -- the aim tangent
    return 2 * L * (rt / sqrt(1 + rt * rt)) / row.duty
  end
  local r, D = bipedRD(S, u)
  return 2 * L * sin(r) / D
end

-- cpgait4: the TRANSITION clocks the authored START / STOP clips play on (CpcClips). st.go = 0..1 through the start (the
-- gather + push-off after standing still for a moment; nil otherwise), st.halt = 0..1 through the stop: while it
-- decelerates under HALT_V leg lengths a second the plant / absorb runs with the speed falling (0 .. .7 = v from HALT_V to
-- rest), then the settle plays out in time (SETTLE s); moving off again past the band clears it.
M.REST = 0.06 -- leg lengths / s: standing still
M.GO_T = 0.7 -- s: the start clip
M.HALT_V = 1.5 -- leg lengths / s: the stop clip's speed band
M.SETTLE = 0.45 -- s: the stop's settle
M.STOP_T = 0.75 -- s: the whole stop clip in time (its floor; the speed may run it faster)
function M.transit(st, dt, v, L)
  local vr = v / max(1e-3, L)
  local dv = (v - (st.vPrev or v)) / max(dt, 1e-6) / max(1e-3, L) -- (leg lengths / s^2)
  st.vPrev = v
  if vr < M.REST then
    st.restT = (st.restT or 0) + dt
    st.go = nil
  else
    if (st.restT or 0) > 0.12 and not st.halt then st.go = 0 end -- (it leaves a standstill)
    st.restT = 0
  end
  if st.go then st.go = st.go + dt / M.GO_T; if st.go >= 1 then st.go = nil end end
  if vr > M.HALT_V * 1.1 or (st.halt and st.halt >= 1 and vr > M.REST * 2 and dv > 0.2) then st.halt = nil -- (moving off again)
  elseif dv < -0.25 and vr < M.HALT_V then st.halt = min(1, max((st.halt or 0) + dt / M.STOP_T, 0.7 * (1 - vr / M.HALT_V))); st.go = nil -- (braking into the stop: by speed, at least in time - a hard stop still plays its plant / absorb)
  elseif st.halt then st.halt = min(1, st.halt + dt * (st.halt < 0.7 and 1 / M.STOP_T or 0.3 / M.SETTLE)) end -- (the clip plays through: plant / absorb in time, then the settle)
  return st
end

-- advance a gait state st = { ph, w, u } by dt at ground speed v (u/s): the phase by distance, w / u eased toward the
-- speed's targets. Returns st.
function M.advance(st, dt, v, who, H, reachQ)
  st.ph, st.w, st.u = st.ph or 0, st.w or 0, st.u or M.share(who, H, v)
  local L = M.legLen(who, H)
  local tw = smooth(0.04, 0.45, v / max(1e-3, L)) -- standing still -> 0 (the idle shows through)
  local tu = M.share(who, H, v)
  local e = 1 - math.exp(-M.EASE * dt)
  st.w = st.w + (tw - st.w) * e
  st.u = st.u + (tu - st.u) * e
  st.s = (st.s or M.sprint(who, H, v)) + (M.sprint(who, H, v) - (st.s or M.sprint(who, H, v))) * e -- cpgait2: the sprint share, eased
  local ph0 = st.ph -- cptrail4
  if st.f2 then -- cpcanim2: the placed feet (CpcAct) set the pace: the trunk's clips, footfalls and dust follow their phase, never backwards
    local e2 = (st.ph2 - st.ph) % 1
    if e2 > 0.5 then e2 = e2 - 1 end
    st.ph = st.ph + max(0, st.f2 * dt + e2 * min(1, 8 * dt))
  else
  st.ph = st.ph + v * dt / max(1e-3, M.cycleOf(who, H, st.u, reachQ, st.s)) -- cpgait2: cycleOf (the clips' stride where authored)
  end
  st.t4 = (st.t4 or 0) + dt -- cptrail4: time since the state's start (a footfall's moment for M.onStep)
  M.transit(st, dt, v, L) -- cpgait4: the start / stop clip clocks
  if M.onStep and st.w > 0.3 then -- cptrail4: footfall events for a recorder's sound mix (nil in the game: nothing runs)
    local n = (M.SPECIES[who] and M.SPECIES[who].quad) and 4 or 2 -- (strikes per cycle: bipeds 2, quadrupeds 4)
    if math.floor(st.ph * n) > math.floor(ph0 * n) then pcall(M.onStep, who, st.t4, v, st.u, H) end
  end
  return st
end
-- (the start state of a shot that opens mid-run: eased values at their targets)
function M.fresh(who, H, v)
  local L = M.legLen(who, H)
  return { ph = 0, w = smooth(0.04, 0.45, v / max(1e-3, L)), u = M.share(who, H, v), s = M.sprint(who, H, v) } -- cpgait2: + s
end

-- the BIPED's ops (CpiRig) + body offsets. st = { ph, w, u }; o.acc = forward accel (u/s^2), o.jump = 0..1 through a
-- leap (nil outside), o.slope = ground pitch (rad, + uphill), H = body height.
-- Returns fx, body = { dy (u), side (u, + = its left), roll (rad, + = toward its left), pitch (rad, + = nose up) }
function M.biped(who, st, H, o)
  o = o or {}
  local fx, body = {}, { dy = 0, side = 0, roll = 0, pitch = 0 }
  if M.OFF then return fx, body end
  local S = M.spec(who)
  local w, u, ph = st.w or 0, st.u or 0, st.ph or 0
  local hv = S.heavy or 0
  local r, D = bipedRD(S, u)
  local K = S.knee or M.BIPED.knee
  local knee = lerp(K[1], K[2], u)
  local L = M.legLen(who, H)
  local j = o.jump and sin(clamp(o.jump, 0, 1) * pi) or 0
  local z = {}
  for i, side in ipairs({ "L", "R" }) do
    local zz, lift, down = M.leg(ph + (i - 1) * 0.5, D)
    z[side] = zz
    local x = sin(r) * zz -- the foot's offset under the hip (x leg length)
    local fold = knee * lift + (down and (0.06 + 0.1 * hv) * (1 - abs(zz)) or 0) -- (the stance knee gives a little under the load)
    if j > 0 then x, fold = lerp(x, 0.45, j), lerp(fold, 1.1, j) end -- the leap: both thighs forward, the shins tucked
    local ww = max(w, j)
    if ww > 0.01 then
      fx[#fx + 1] = { "aim", "leg" .. side, { 0, -sqrt(max(0, 1 - x * x)), x }, ww }
      if fold > 0.01 then fx[#fx + 1] = { "bend", "leg" .. side .. "low", fold * ww, { 1, 0, 0 } } end
    end
  end
  if w < 0.01 and j < 0.01 then return fx, body end
  local zL = z.L
  -- arms swing against the legs (a bend > 0 swings a hanging arm back), the shoulders twist against the hips
  local A = (S.arm or 0.35) * (0.6 + 0.4 * u)
  fx[#fx + 1] = { "bend", "armL", A * zL * w, { 1, 0, 0 } }
  fx[#fx + 1] = { "bend", "armR", -A * zL * w, { 1, 0, 0 } }
  -- lean: with speed, into an acceleration, back when braking
  local acc = clamp((o.acc or 0) / max(1, L * 6), -0.18, 0.18)
  local lean = ((S.lean or 0.12) * u + acc) * w - 0.1 * j
  local noSpine = M.RIG[who] ~= nil and M.RIG[who].legL ~= nil -- cpgait2: (legL: regirock's girdle-only entry keeps its spine ops) (the probed species: CpiRig's spine pivot sits at the root - a bend would tip the whole body)
  if noSpine then body.leanP = -0.5 * lean
  else
    fx[#fx + 1] = { "bend", "spine", 0.09 * (1 - 0.5 * hv) * zL * w, { 0, 1, 0 } }
    fx[#fx + 1] = { "bend", "spine", lean, { 1, 0, 0 } }
    fx[#fx + 1] = { "bend", "head", -0.7 * lean - 0.5 * (o.slope or 0) * 0.6, { 1, 0, 0 } } -- (the gaze stays level)
  end
  if (S.tail or 0) > 0 and not noSpine then
    fx[#fx + 1] = { "bend", "tail", S.tail * (0.4 + 0.6 * u) * w, { 1, 0, 0 } }
    fx[#fx + 1] = { "whip", "tail", (0.1 + 0.06 * hv) * w, TAU * ph + pi, { 0, 1, 0 } }
  end
  -- the body: weight over the stance foot (L down centred on ph = D / 2), a run's flight bump, the slope
  local shift = cos(TAU * (ph - D / 2))
  local sway = lerp(0.05, 0.022, u) + 0.05 * hv
  body.roll = sway * shift * w
  body.side = lerp(0.03, 0.012, u) * (1 + hv) * H * shift * w
  local fl = 0
  for _, p0 in ipairs({ D, D + 0.5 }) do -- the flight windows (both feet up) after each toe-off
    local q = ((ph - p0) % 1) / max(1e-3, 0.5 - D)
    if D < 0.5 and q < 1 then fl = max(fl, sin(pi * q)) end
  end
  body.dy = 0.035 * H * u * (1 - 0.75 * hv) * fl * w
  body.pitch = 0.12 * (o.slope or 0) - 0.03 * u * w + 0.6 * (body.leanP or 0) -- (a biped keeps its trunk upright on a slope)
  return fx, body
end

-- the QUADRUPED's per-leg aim / fold for CpiChase.gait: leg part -> z (-1..1), lift (0..1); row = M.quadRow(g)
function M.quadLeg(part, ph, row)
  return M.leg(ph + (row.off[part] or 0), row.duty)
end
-- the aim tangent (dz for a { 0, -1, dz } leg aim) that puts the foot z (-1..1) of the way to its full reach rt (tangent)
-- with the horizontal offset LINEAR in z (so a linear stance z = a constant foot speed: no skating)
function M.quadTan(z, rt)
  local s = rt / sqrt(1 + rt * rt)
  local x = clamp(z, -1, 1) * s
  return x / sqrt(max(1e-6, 1 - x * x))
end

-- centripetal bank (rad, + = toward its left) for speed v (u/s) and turn rate (rad/s, + = turning left); L = leg length
function M.bank(v, turn, L, cap)
  local a = atan(v * turn / max(1, 12 * L))
  return clamp(a, -(cap or 0.35), cap or 0.35)
end
-- ground pitch (rad, + = uphill) along the facing fh at p over +-d, from hAt(x, z)
function M.slope(hAt, p, fh, d)
  if not hAt then return 0 end
  d = d or 6
  local a = hAt(p[1] + fh[1] * d, p[3] + fh[3] * d)
  local b = hAt(p[1] - fh[1] * d, p[3] - fh[3] * d)
  return clamp(atan((a - b) / (2 * d)), -0.45, 0.45)
end
-- fliers: wing-beat / stroke rate from the climb (vy) and speed: faster on a climb, a glide (slow beats) diving
function M.flyRate(vy, sp, k)
  local c = clamp(vy / max(sp, 1), -1, 1)
  local r = 1 + 0.35 * (k or 0)
  if c > 0 then r = r * (1 + 0.9 * c) else r = r * max(0.35, 1 + 1.1 * c) end
  return clamp(r, 0.35, 2.2)
end
-- the body's model up / forward from its facing fh (horizontal unit), roll (+ = its left) and pitch (+ = nose up)
function M.frame(fh, roll, pitch)
  local sd = { fh[3], 0, -fh[1] } -- its left (model +x)
  local cp, sp = cos(pitch), sin(pitch)
  local f = { fh[1] * cp, sp, fh[3] * cp }
  local u0 = { -fh[1] * sp, cp, -fh[3] * sp }
  local cr, sr = cos(roll), sin(roll)
  local up = { u0[1] * cr + sd[1] * sr, u0[2] * cr, u0[3] * cr + sd[3] * sr }
  return f, up
end

return M
