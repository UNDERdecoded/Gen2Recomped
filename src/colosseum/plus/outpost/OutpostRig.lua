-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS round 2 (BUILD r2, COLOSSEUM_PLUS.md 43.17): PROCEDURAL ACTIONS ON ANY PLAYER LOOK - the tool SWING, the
-- ball THROW and the bench CRAFT, played on Wes or on whatever disc person the player wears (online/ColoSelfLook: COLOSSEUM
-- OPTIONS > WES WEARS = any row of the field character table), with the tool held in the right hand.
--
-- THE BONE MAP (M.map, from the skeleton's REST pose; cached per skeleton): the disc's people carry no joint names, so the
-- map is found from the shape - model space is Y up, the body faces +Z, the character's RIGHT is -X:
--   * height H = the highest joint; the HAND = the joint farthest out to the side (|x|) between 0.25 H and 0.8 H on the
--     right (-X) side (the left if the right has nothing), past any finger tips (the last joint of that chain that is
--     not more than 0.06 H further out);
--   * walking up its parents: the CHEST = the first joint within 0.12 H of the centre line; the SHOULDER = the chain joint
--     just below the chest that is out past 0.08 H; the ELBOW = the chain joint halfway between shoulder and hand;
--   * a per-look OVERRIDE (M.OVERRIDE[model name] = { hand, elbow, shoulder, chest } joint numbers) where a look's shape
--     fools the search (none needed for the looks filmed in round 2 - see the doc's table).
-- THE POSE (Skeleton._palette wrapped once, like follow/FollowGait): a skeleton carrying `outpost2` = { act, t } gets, after
-- its clip's pose, its ARM SUBTREE turned about the shoulder (pitch about X: raise / strike), the FOREARM about the elbow,
-- and the CHEST subtree a little (twist about Y, lean about X) - the subtrees are contiguous in the depth-first joint order.
-- THE TOOL (M.toolMatrix): at the hand, its handle across the forearm (the grip), scaled to field units whatever the look's
-- own model scale. Pure helpers are tested (M.find on a synthetic skeleton, M.curve).

local M = {}
M.stats = { maps = 0, applied = 0, failed = 0 }
M.OVERRIDE = {
  -- build3 (r2 review c): the three looks the search could not map, by hand from their rest joints (logged in play, kit
  -- build1 app_a1.log "b3 joints"): the trainer and the rider stand in a T-pose (the right arm runs out along -X); the truck
  -- has no arms - its loader arm (the chain out of its cab) holds the tool
  traner_f_b1 = { hand = 16, elbow = 15, shoulder = 14, chest = 9 },
  rider_m_b1 = { hand = 13, elbow = 12, shoulder = 11, chest = 6 },
  truck_b1 = { hand = 20, elbow = 19, shoulder = 17, chest = 16 },
}
M.cache = setmetatable({}, { __mode = "k" })
local sin, cos, pi, abs, max, min, sqrt = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.sqrt

-- ---- the map (pure on joint positions + parents) ------------------------------------------------------------------------
-- pos[i] = { x, y, z } (rest, model space), parent[i] = index | 0 -> map | nil, why
function M.find(pos, parent)
  local n = #pos
  if n < 6 then return nil, "few joints" end
  local H, y0 = -1e9, 1e9
  for i = 1, n do H = max(H, pos[i][2]); y0 = min(y0, pos[i][2]) end
  local h = H - y0
  if h <= 1e-3 then return nil, "flat" end
  -- the candidate hands of a side: joints between 0.2 h and 0.92 h, out past 0.07 h, farthest first
  local function candidates(sgn)
    local list = {}
    for i = 1, n do
      local p = pos[i]
      local ry = (p[2] - y0) / h
      if ry >= 0.2 and ry <= 0.92 and p[1] * sgn > 0.07 * h then list[#list + 1] = i end
    end
    table.sort(list, function(a, b) return abs(pos[a][1]) > abs(pos[b][1]) end)
    return list
  end
  -- a map from one hand candidate, or nil, why
  local function fromHand(hand, sideSgn)
    local chain = {}
    local k = hand
    local guard = 0
    while k and k > 0 and guard < 40 do chain[#chain + 1] = k; k = parent[k]; guard = guard + 1 end
    -- past finger tips: up the chain while a joint lies within 0.06 h (3D) of the extreme one
    local ex = pos[hand]
    for i = 2, #chain do
      local p = pos[chain[i]]
      if sqrt((p[1] - ex[1]) ^ 2 + (p[2] - ex[2]) ^ 2 + (p[3] - ex[3]) ^ 2) <= 0.06 * h then hand = chain[i] else break end
    end
    local hi = 1
    for i = 1, #chain do if chain[i] == hand then hi = i end end
    local chest, ci
    for i = hi + 1, #chain do if abs(pos[chain[i]][1]) <= 0.05 * h then chest, ci = chain[i], i; break end end
    if not chest then
      -- (a look whose spine sits off the centre line: the chain joint nearest the centre is its chest)
      local bx
      for i = hi + 1, #chain do local x = abs(pos[chain[i]][1]); if not bx or x < bx then ci, bx = i, x end end
      chest = ci and chain[ci]
    end
    if not chest then return nil, "no chest" end
    -- an arm needs a joint between the hand and the chest (shoulder / upper arm)
    if ci - hi < 2 then return nil, "no arm chain" end
    local shoulder = chain[ci - 1]
    local hp, sp = pos[hand], pos[shoulder]
    local mx, my, mz = (hp[1] + sp[1]) / 2, (hp[2] + sp[2]) / 2, (hp[3] + sp[3]) / 2
    local elbow, ed
    for i = hi + 1, ci - 2 do
      local p = pos[chain[i]]
      local d = (p[1] - mx) ^ 2 + (p[2] - my) ^ 2 + (p[3] - mz) ^ 2
      if not ed or d < ed then elbow, ed = chain[i], d end
    end
    return { hand = hand, elbow = elbow or hand, shoulder = shoulder, chest = chest, side = sideSgn, height = h, armLen = sqrt((hp[1] - sp[1]) ^ 2 + (hp[2] - sp[2]) ^ 2 + (hp[3] - sp[3]) ^ 2) }
  end
  local why = "no arm"
  for _, sgn in ipairs({ -1, 1 }) do
    for _, c in ipairs(candidates(sgn)) do
      local mp, w = fromHand(c, sgn)
      if mp then return mp end
      why = w
    end
  end
  return nil, why
end
-- the last joint of j's subtree (depth-first order: a joint's subtree follows it)
function M.subEnd(parent, j)
  local n = #parent
  local e = j
  for k = j + 1, n do
    local p = parent[k]
    local inside = false
    local g = 0
    while p and p > 0 and g < 64 do if p == j then inside = true; break end; p = parent[p]; g = g + 1 end
    if inside then e = k else break end
  end
  return e
end

function M.mapOf(sk, name)
  local c = M.cache[sk]
  if c ~= nil then return c or nil end
  local pos, parent = {}, {}
  local W = sk.restWorld or sk.world
  for i = 1, sk.n do
    local w = W[i]
    if not w then M.cache[sk] = false; return nil end
    pos[i] = { w[4], w[8], w[12] }
    local jt = sk.joints and sk.joints[i]
    parent[i] = jt and jt.parent or 0
  end
  local mp = M.OVERRIDE[name or ""] or M.find(pos, parent)
  if mp and M.OVERRIDE[name or ""] and pos[mp.hand] and pos[mp.shoulder] then
    -- build3: a hand-made map gets its height / arm length / side from the rest pose (a copy: the table is shared)
    local o = mp
    mp = { hand = o.hand, elbow = o.elbow or o.hand, shoulder = o.shoulder, chest = o.chest }
    local H, y0 = -1e9, 1e9
    for i = 1, #pos do H = max(H, pos[i][2]); y0 = min(y0, pos[i][2]) end
    local hp, sp = pos[mp.hand], pos[mp.shoulder]
    mp.height, mp.side = H - y0, (hp[1] < 0) and -1 or 1
    mp.armLen = sqrt((hp[1] - sp[1]) ^ 2 + (hp[2] - sp[2]) ^ 2 + (hp[3] - sp[3]) ^ 2)
  end
  if mp then
    mp.ends = { arm = M.subEnd(parent, mp.shoulder), fore = M.subEnd(parent, mp.elbow), chest = M.subEnd(parent, mp.chest) }
    M.stats.maps = M.stats.maps + 1
  end
  M.cache[sk] = mp or false
  return mp
end

-- ---- the actions' curves (pure): t 0..1 -> arm pitch (rad, about X; negative = forward / up), forearm bend, chest twist, lean
-- SWING: wind up overhead (0 -> 0.45), strike forward-down (0.45 -> 0.62, the HIT at 0.6), follow through, back to rest
-- THROW: draw back (0 -> 0.4), whip forward and up (0.4 -> 0.6, the RELEASE at 0.55), settle
-- CRAFT: a hammering loop (four small strokes a cycle)
local function ease(a, b, u) u = max(0, min(1, u)); u = u * u * (3 - 2 * u); return a + (b - a) * u end
function M.curve(act, t)
  t = max(0, min(1, t))
  if act == "swing" then
    if t < 0.45 then local u = t / 0.45; return ease(0, -2.6, u), ease(0, -0.9, u), ease(0, 0.35, u), ease(0, -0.12, u) end
    if t < 0.62 then local u = (t - 0.45) / 0.17; return ease(-2.6, -0.55, u), ease(-0.9, -0.15, u), ease(0.35, -0.25, u), ease(-0.12, 0.3, u) end
    local u = (t - 0.62) / 0.38; return ease(-0.55, 0, u), ease(-0.15, 0, u), ease(-0.25, 0, u), ease(0.3, 0, u)
  elseif act == "throw" then
    if t < 0.4 then local u = t / 0.4; return ease(0, 0.9, u), ease(0, -1.2, u), ease(0, -0.5, u), ease(0, -0.15, u) end
    if t < 0.6 then local u = (t - 0.4) / 0.2; return ease(0.9, -2.2, u), ease(-1.2, -0.2, u), ease(-0.5, 0.45, u), ease(-0.15, 0.2, u) end
    local u = (t - 0.6) / 0.4; return ease(-2.2, 0, u), ease(-0.2, 0, u), ease(0.45, 0, u), ease(0.2, 0, u)
  elseif act == "craft" then
    local s = sin(t * pi * 8)
    return -0.9 - 0.45 * s, -1.1 + 0.2 * s, 0.1, 0.18
  end
  return 0, 0, 0, 0
end

-- ---- run time: the palette wrap ----------------------------------------------------------------------------------------------
local function rot(axis, a, px, py, pz)
  local c, s = cos(a), sin(a)
  local r
  if axis == 1 then r = { 1, 0, 0, 0, c, -s, 0, s, c } else r = { c, 0, s, 0, 1, 0, -s, 0, c } end
  return { r[1], r[2], r[3], px - (r[1] * px + r[2] * py + r[3] * pz),
           r[4], r[5], r[6], py - (r[4] * px + r[5] * py + r[6] * pz),
           r[7], r[8], r[9], pz - (r[7] * px + r[8] * py + r[9] * pz) }
end
local tmp = {}
local function applySub(sk, j, e, T)
  local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
  for k = j, min(e, sk.n) do local w = sk.world[k]; if w then mul(tmp, T, w); for q = 1, 12 do w[q] = tmp[q] end end end
end

function M.apply(sk, st)
  local mp = M.mapOf(sk, st.name)
  if not mp then M.stats.failed = M.stats.failed + 1; return end
  local pitch, bend, twist, lean = M.curve(st.act, st.t or 0)
  local W = sk.world
  local c = W[mp.chest]
  if c and (abs(twist) > 1e-4 or abs(lean) > 1e-4) then
    applySub(sk, mp.chest, mp.ends.chest, rot(2, twist * -mp.side, c[4], c[8], c[12]))
    applySub(sk, mp.chest, mp.ends.chest, rot(1, lean, c[4], c[8], c[12]))
  end
  local s = W[mp.shoulder]
  if s and abs(pitch) > 1e-4 then applySub(sk, mp.shoulder, mp.ends.arm, rot(1, pitch, s[4], s[8], s[12])) end
  local e = W[mp.elbow]
  if e and mp.elbow ~= mp.hand and abs(bend) > 1e-4 then applySub(sk, mp.elbow, mp.ends.fore, rot(1, bend, e[4], e[8], e[12])) end
  M.stats.applied = M.stats.applied + 1
end

function M.install()
  local S = require("src.colosseum.Skeleton")
  if S._outpost2 then return end
  S._outpost2 = true
  local oPal = S._palette
  S._palette = function(self, ...)
    local st = self.outpost2
    if st and st.act then local ok, err = pcall(M.apply, self, st); if not ok then M.lastError = tostring(err) end end
    return oPal(self, ...)
  end
end

-- the actor whose body is drawn for the player now (the WES WEARS look, else Wes)
function M.bodyOf(f)
  local st = f and f._selfLook7
  if st and st.active and st.actor then return st.actor, true end
  return f and f.player, false
end
function M.skeletonOf(a) local m = a and a.m; local mesh = m and m.mesh; return mesh and mesh.skin and mesh.skin.skeleton end

-- the tool's world matrix (row-major 4x4) at the body's hand this frame, or nil; tool models: grip at the origin, handle +Y
function M.toolMatrix(a, sk, mp)
  if not (a and sk and mp) then return nil end
  local hw, ew = sk.world[mp.hand], sk.world[mp.elbow ~= mp.hand and mp.elbow or mp.shoulder]
  if not (hw and ew) then return nil end
  local okW, A = pcall(a.world, a)
  if not okW or type(A) ~= "table" then
    local r = math.rad(a.facing or 0)
    A = { cos(r), 0, sin(r), a.x, 0, 1, 0, a.y, -sin(r), 0, cos(r), a.z, 0, 0, 0, 1 }
  end
  -- model-space frame: forearm d, side X, handle = d x X (forward when the arm hangs)
  local dx, dy, dz = hw[4] - ew[4], hw[8] - ew[8], hw[12] - ew[12]
  local dl = sqrt(dx * dx + dy * dy + dz * dz)
  if dl < 1e-5 then dx, dy, dz, dl = 0, -1, 0, 1 end
  dx, dy, dz = dx / dl, dy / dl, dz / dl
  local hx, hy, hz = 0 * dz - dz * 0, dz * 1 - dx * 0, dx * 0 - dy * 1 -- d x (1, 0, 0)
  hx, hy, hz = 0, dz, -dy
  local hl = sqrt(hx * hx + hy * hy + hz * hz)
  if hl < 1e-4 then hx, hy, hz, hl = 0, 0, 1, 1 end
  hx, hy, hz = hx / hl, hy / hl, hz / hl
  -- X = side, orthonormal: X' = Y x Z with Z = X x Y
  local xx, xy, xz = 1, 0, 0
  local zx, zy, zz = xy * hz - xz * hy, xz * hx - xx * hz, xx * hy - xy * hx
  local zl = sqrt(zx * zx + zy * zy + zz * zz); zx, zy, zz = zx / zl, zy / zl, zz / zl
  xx, xy, xz = hy * zz - hz * zy, hz * zx - hx * zz, hx * zy - hy * zx
  -- the body's model scale (undone: the tool keeps its field size)
  local sc = sqrt(A[1] * A[1] + A[5] * A[5] + A[9] * A[9])
  local inv = sc > 1e-5 and 1 / sc or 1
  local L = { xx * inv, hx * inv, zx * inv, hw[4], xy * inv, hy * inv, zy * inv, hw[8], xz * inv, hz * inv, zz * inv, hw[12] }
  local out = {}
  for r = 0, 2 do
    for cc = 1, 4 do
      local v = A[r * 4 + 1] * L[cc] + A[r * 4 + 2] * L[4 + cc] + A[r * 4 + 3] * L[8 + cc]
      if cc == 4 then v = v + A[r * 4 + 4] end
      out[r * 4 + cc] = v
    end
  end
  out[13], out[14], out[15], out[16] = 0, 0, 0, 1
  return out
end

return M
