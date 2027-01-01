-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- RIDEPOSE1: A WALKING PERSON'S SKELETON ON THE BIKE (user 2026-12-30: "on the bike when using my look the player disappears
-- from the bike and his back looks messed up"). ColoRide1 gave each look joint the matrix of the bike rider's NEAREST rest
-- joint. The bike rider's rest pose is the riding pose, a field person's rest pose stands with the arms out: a hand took
-- a shoulder's matrix, the coat the spine's. Here both skeletons are read by their parts (hips / knees / ankles by HSD's IK
-- flags 0x200000 / 0x400000 / 0x600000, the arms by the longest reach to each side), and each look joint gets a rigid move of
-- its own rest place: the body takes the rider's lean at the rider's hips, arms and legs are bent (two bones, the look's own
-- lengths) to the rider's wrists and ankles, knees and elbows to the rider's side, coat fronts go with the thighs, coat backs
-- lie behind on the seat. A skeleton without those parts: nil (the caller keeps the bike's own rider).
-- Pure (no love, no game data here). Matrices: row-major 3 x 4 { r r r t, ... }.

local M = {}
local sqrt, abs, max, min = math.sqrt, math.abs, math.max, math.min

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function add(a, b, k) k = k or 1; return { a[1] + b[1] * k, a[2] + b[2] * k, a[3] + b[3] * k } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function len(a) return sqrt(dot(a, a)) end
local function unit(a) local l = len(a); if l < 1e-9 then return { 0, 1, 0 } end return { a[1] / l, a[2] / l, a[3] / l } end
local function mid(a, b) return { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 } end
local function pos(m) return { m[4], m[8], m[12] } end
-- 3 x 3 rotations as 9 numbers, row-major
local function mv(r, v) return { r[1] * v[1] + r[2] * v[2] + r[3] * v[3], r[4] * v[1] + r[5] * v[2] + r[6] * v[3], r[7] * v[1] + r[8] * v[2] + r[9] * v[3] } end
local function mm(a, b)
  local o = {}
  for i = 0, 2 do for j = 1, 3 do o[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j] end end
  return o
end
-- the turn taking the frame (side, up) to (side2, up2)
local function basis(side, up)
  local u = unit(up)
  local s = unit(add(side, u, -dot(side, u)))
  local f = cross(s, u)
  return { s[1], u[1], f[1], s[2], u[2], f[2], s[3], u[3], f[3] }
end
local function transpose(r) return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] } end
local function turn(s1, u1, s2, u2) return mm(basis(s2, u2), transpose(basis(s1, u1))) end
-- the shortest turn from direction a to b
local function arc(a, b)
  a, b = unit(a), unit(b)
  local c, v = dot(a, b), cross(a, b)
  if c < -0.9999 then
    local p = unit(abs(a[1]) < 0.9 and cross(a, { 1, 0, 0 }) or cross(a, { 0, 1, 0 }))
    return { 2 * p[1] * p[1] - 1, 2 * p[1] * p[2], 2 * p[1] * p[3], 2 * p[2] * p[1], 2 * p[2] * p[2] - 1, 2 * p[2] * p[3], 2 * p[3] * p[1], 2 * p[3] * p[2], 2 * p[3] * p[3] - 1 }
  end
  local k = 1 / (1 + c)
  return { 1 - k * (v[2] ^ 2 + v[3] ^ 2), k * v[1] * v[2] - v[3], k * v[1] * v[3] + v[2],
    k * v[1] * v[2] + v[3], 1 - k * (v[1] ^ 2 + v[3] ^ 2), k * v[2] * v[3] - v[1],
    k * v[1] * v[3] - v[2], k * v[2] * v[3] + v[1], 1 - k * (v[1] ^ 2 + v[2] ^ 2) }
end
M.arc, M.turn, M.mv = arc, turn, mv

-- the parts of joints first..last of a skeleton (rest worlds rw): nil when they aren't a person's
function M.parts(joints, rw, first, last)
  local P = { leg = {}, arm = {} }
  local isLeg = {}
  for k = first, last do
    local g = math.floor((joints[k].flags or 0) / 0x200000) % 4
    if g == 1 then
      local side = rw[k][4] >= 0 and 1 or -1
      local knee, ankle
      for q = k + 1, last do
        local gq = math.floor((joints[q].flags or 0) / 0x200000) % 4
        if joints[q].parent == k and gq == 2 then knee = q elseif knee and joints[q].parent == knee and gq == 3 then ankle = q end
      end
      if knee and ankle and not P.leg[side] then P.leg[side] = { k, knee, ankle } end
    end
  end
  if not (P.leg[1] and P.leg[-1]) then return nil end
  for k = first, last do
    local p = joints[k].parent or 0
    if k == P.leg[1][1] or k == P.leg[-1][1] or isLeg[p] then isLeg[k] = true end
  end
  P.isLeg = isLeg
  -- the body: the nearest joint above both hips
  local up = {}
  local k = joints[P.leg[1][1]].parent or 0
  while k >= first do up[k] = true; k = joints[k].parent or 0 end
  k = joints[P.leg[-1][1]].parent or 0
  while k >= first and not up[k] do k = joints[k].parent or 0 end
  if k < first then return nil end
  P.body = k
  local hipY = (rw[P.leg[1][1]][8] + rw[P.leg[-1][1]][8]) / 2
  local under = { [P.body] = true }
  for q = P.body + 1, last do if under[joints[q].parent or 0] and not isLeg[q] then under[q] = true end end
  -- the arms: the furthest reach (up from the hips, off the middle), then its chain up while it keeps to that side
  for _, side in ipairs({ 1, -1 }) do
    local best, bs = nil, 0
    for q = P.body + 1, last do
      if under[q] and rw[q][8] > hipY + 0.5 then
        local n, d, a = 0, 0, q
        while a > P.body and rw[a][4] * side > 0.15 do local b = joints[a].parent; d = d + len(sub(pos(rw[a]), pos(rw[b]))); n, a = n + 1, b end
        if n >= 3 and d > bs + 1e-6 then best, bs = q, d end
      end
    end
    if not best then return nil end
    local chain, a = {}, best
    while a > P.body and rw[a][4] * side > 0.15 do table.insert(chain, 1, a); a = joints[a].parent end
    P.arm[side] = { chain = chain, chest = a }
  end
  P.chest = P.arm[1].chest
  if P.chest <= P.body then return nil end
  P.under, P.hipY = under, hipY
  -- the head: the highest joint of the chest's that is in the middle
  local hy = rw[P.chest][8]
  for q = P.chest + 1, last do
    if under[q] and joints[q].parent == P.chest and abs(rw[q][4]) < 0.3 and rw[q][8] >= hy then P.head, hy = q, rw[q][8] end
  end
  return P
end

-- shoulder, elbow, wrist of an arm: the two longest bones in a row (the field people have 3 joints, the journey riders
-- 5 and finger tips)
local function armJoints(rw, chain)
  if #chain == 3 then return chain[1], chain[2], chain[3] end
  local bi, bl = 1, -1
  for i = 1, #chain - 2 do
    local l = min(len(sub(pos(rw[chain[i + 1]]), pos(rw[chain[i]]))), len(sub(pos(rw[chain[i + 2]]), pos(rw[chain[i + 1]]))))
    if l > bl then bi, bl = i, l end
  end
  return chain[bi], chain[bi + 1], chain[bi + 2]
end
M.armJoints = armJoints

-- two bones l1, l2 from s to t, the joint between them toward `hint`: its place, the end's
function M.bend(s, t, l1, l2, hint)
  local d = sub(t, s)
  local L = max(1e-4, min(len(d), (l1 + l2) * 0.999))
  L = max(L, abs(l1 - l2) * 1.001)
  local u = unit(d)
  local e = add(s, u, L)
  local a = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
  local h = sqrt(max(0, l1 * l1 - a * a))
  local side = sub(hint, s)
  side = add(side, u, -dot(side, u))
  if len(side) < 1e-4 then side = { 0, 1, 0 }; side = add(side, u, -dot(side, u)) end
  return add(add(s, u, a), unit(side), h), e
end

-- out[k] = the look joint k's world on the bike. lj / lr: the look's joints and rest worlds, L its parts; bw: the bike's posed
-- worlds, B its rider's parts
function M.pose(lj, lr, n, L, bw, br, B, out)
  local function lp(k) return pos(lr[k]) end
  local function bp(k) return pos(bw[k]) end
  local lh, bh = mid(lp(L.leg[1][1]), lp(L.leg[-1][1])), mid(bp(B.leg[1][1]), bp(B.leg[-1][1]))
  local lside, bside = sub(lp(L.leg[1][1]), lp(L.leg[-1][1])), sub(bp(B.leg[1][1]), bp(B.leg[-1][1]))
  local RT = turn(lside, sub(lp(L.chest), lh), bside, sub(bp(B.chest), bh))
  -- the straight-up body (head, feet): the rider's side, the bike's up
  local bup = { bw[B.body][2], bw[B.body][6], bw[B.body][10] }
  if bup[2] < 0.3 then bup = { 0, 1, 0 } end
  local RU = turn(lside, { 0, 1, 0 }, bside, bup)
  local D = {} -- joint -> { rotation, rest pivot, place }
  local body = { RT, lh, bh }
  local function at(d, p) return add(mv(d[1], sub(p, d[2])), d[3]) end
  for _, side in ipairs({ 1, -1 }) do
    -- the leg
    local h, k, a = L.leg[side][1], L.leg[side][2], L.leg[side][3]
    local H = at(body, lp(h))
    local K, A = M.bend(H, bp(B.leg[side][3]), len(sub(lp(k), lp(h))), len(sub(lp(a), lp(k))), bp(B.leg[side][2]))
    local R1 = mm(arc(mv(RU, sub(lp(k), lp(h))), sub(K, H)), RU)
    local R2 = mm(arc(mv(RU, sub(lp(a), lp(k))), sub(A, K)), RU)
    D[h], D[k], D[a] = { R1, lp(h), H }, { R2, lp(k), K }, { RU, lp(a), A }
    local fk = lj[h].parent
    if fk ~= L.body and not D[fk] and L.isLeg[fk] then D[fk] = D[h] end
    -- the arm
    local s, e, w = armJoints(lr, L.arm[side].chain)
    local bs, be, bwr = armJoints(br, B.arm[side].chain)
    local S = at(body, lp(s))
    local E, Wp = M.bend(S, bp(bwr), len(sub(lp(e), lp(s))), len(sub(lp(w), lp(e))), add(bp(be), { 0, -0.6, 0 }))
    D[s] = { mm(arc(mv(RT, sub(lp(e), lp(s))), sub(E, S)), RT), lp(s), S }
    D[e] = { mm(arc(mv(RT, sub(lp(w), lp(e))), sub(Wp, E)), RT), lp(e), E }
    D[w] = { D[e][1], lp(w), Wp }
  end
  if L.head then D[L.head] = { RU, lp(L.head), at(body, lp(L.head)) } end
  -- the coat / skirt (joints of the body below the hips): the front with its thigh, the back out over the seat
  local hz = (lr[L.leg[1][1]][12] + lr[L.leg[-1][1]][12]) / 2
  for k = 1, n do
    local p = lj[k].parent or 0
    if not D[k] then
      if D[p] and p ~= L.body then D[k] = D[p]
      elseif L.under[k] and k ~= L.body and lr[k][8] < L.hipY - 0.4 then
        local side = lr[k][4] >= 0 and 1 or -1
        local root = (L.under[p] and p ~= L.body) and lp(p) or lp(k)
        if lr[k][12] >= hz then local d = D[L.leg[side][1]]; D[k] = { d[1], root, at(body, root) }
        else D[k] = { mm(RU, { 1, 0, 0, 0, 0.5, 0.866, 0, -0.866, 0.5 }), root, at(body, root) } end -- 60 degrees back
      elseif L.under[k] then D[k] = false -- the body itself: its children are looked at on their own
      end
    end
  end
  for k = 1, n do
    local d = D[k]
    if not d then -- the root, IK targets beside the feet: the nearest foot; else the body
      d = body
      if not L.under[k] then
        for _, side in ipairs({ 1, -1 }) do if len(sub(lp(k), lp(L.leg[side][3]))) < 0.2 then d = D[L.leg[side][3]] end end
      end
    end
    local r, q = d[1], lr[k]
    local o = out[k]
    local t = add(mv(r, sub(pos(q), d[2])), d[3])
    for i = 0, 2 do for j = 1, 3 do o[i * 4 + j] = r[i * 3 + 1] * q[j] + r[i * 3 + 2] * q[4 + j] + r[i * 3 + 3] * q[8 + j] end end
    o[4], o[8], o[12] = t[1], t[2], t[3]
  end
  return true
end

return M
