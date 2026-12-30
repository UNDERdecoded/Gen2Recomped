-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WES ON A POKeMON'S BACK (tag "-- ride2"; user 2026-12-30: "make a new climb animation for rock climb where your holding onto the
-- pokemons back / Surf should also have animations for wes on the backs of the pokemon, and the pokemon should sit in the water
-- properly currently they hover above it or look like theyre walking on it").
--
--   MEASURE  the model as it stands (its idle's first frame, every skinned point): its height, length, and its SADDLE - on a
--            long body the dip of the back between neck and rump, on an upright one the back below the shoulders
--   SURF     the body lies IN the water up to WATERLINE of its saddle, an upright POKeMON tipped forward like a swimmer; a slow
--            bob, the nose lifting with speed, a lean into the turn. Wes sits astride (jump/JumpPose "sit"), hips on the saddle,
--            and hops on from the bank / off to it
--   CLIMB    the POKeMON goes up the face itself - a long one with its belly to the rock, an upright one hugging it - and Wes
--            holds on to its back ("cling": arms round the neck, knees in)
-- Drawing only: where Wes stands, the shore, the encounters and a climb's way and time are HmSurf's and HmObstacles' as before.
-- M.ON = false: as it was.

local M = { ON = true }
M.WATERLINE = 0.55      -- of the saddle's height
M.MIN_L, M.MAX_H = 15, 30 -- u: a mount shorter is drawn bigger (to 1.8 x), one taller smaller
M.HOP_T, M.HOP_H = 0.42, 9
M.stats = { mounts = 0, climbs = 0, noModel = 0, err = nil }
M.byFile = {}
M.MID = { [72] = true, [73] = true } -- round-topped: he sits on the crown (TENTACOOL, TENTACRUEL)
M.LONG = { [108] = true, [143] = true } -- two-legged, but it lies / leans in its idle: carried as it is (LICKITUNG, SNORLAX)
M.UP = { [134] = true } -- it sits up in its idle: it swims lying forward, as a two-legged one does (VAPOREON)
M.AT = { [130] = -5.5 } -- where along it he sits, by hand: behind the raised neck (GYARADOS)
M.LOW = { [226] = 0.98, [458] = 0.98 } -- its waterline where a tail or a hover hangs it too high (MANTINE)
M.TURN = { [143] = 180 } -- species whose idle looks over its own tail: turned to swim head first (SNORLAX on his back)

local sin, cos, rad, min, max, abs, pi, exp = math.sin, math.cos, math.rad, math.min, math.max, math.abs, math.pi, math.exp
local function ease(u) u = max(0, min(1, u)); return u * u * (3 - 2 * u) end
local function Pose() return require("src.colosseum.plus.jump.JumpPose") end
local function matrix(...) return require("src.colosseum.follow.Follow").matrix(...) end

-- a model point through a world matrix
local function point(W, x, y, z)
  return W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
end
M.point = point

-- pure: the points of a standing model -> { h, len, wid, ground, upright, sx, sy, sz } (model units; the saddle over its ground)
function M.saddle(xs, ys, zs, n, code, dex)
  local g, t, x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9, 1e9, -1e9
  for i = 1, n do
    g, t = min(g, ys[i]), max(t, ys[i])
    x0, x1, z0, z1 = min(x0, xs[i]), max(x1, xs[i]), min(z0, zs[i]), max(z1, zs[i])
  end
  local h, len, wid = max(0.5, t - g), max(0.5, z1 - z0), max(0.5, x1 - x0)
  local cx = (x0 + x1) / 2
  local o = { h = h, len = len, wid = wid, ground = g, cx = cx, cz = (z0 + z1) / 2, upright = (h > 1.15 * len or code == "b" or M.UP[dex or 0]) and not M.LONG[dex or 0] } -- (code: its body plan, follow/FollowPlans: two legs = it stands)
  if o.upright then
    -- the back: the rearmost middle points between hip and shoulder (a tail hangs lower, a head is higher)
    local bz, by, k = 0, 0, 0
    local list = {}
    for i = 1, n do
      local u = (ys[i] - g) / h
      if u > 0.42 and u < 0.72 and abs(xs[i] - cx) < wid * 0.16 then list[#list + 1] = { zs[i], ys[i] - g } end
    end
    table.sort(list, function(a, b) return a[1] < b[1] end)
    for i = 1, min(#list, max(3, math.floor(#list * 0.15))) do bz, by, k = bz + list[i][1], by + list[i][2], k + 1 end
    o.sx, o.sy, o.sz = cx, k > 0 and by / k or h * 0.58, k > 0 and bz / k or z0 * 0.4
  else
    -- the top of the back in slices along the body: the lowest slice of the middle part
    local N, top, all = 14, {}, {}
    for i = 1, n do
      if abs(xs[i] - cx) < wid * 0.14 then
        local s = min(N, math.floor((zs[i] - z0) / len * N) + 1)
        all[s] = all[s] or {}
        table.insert(all[s], ys[i])
      end
    end
    -- (the back, not a fin or a horn over it: a fifth of the slice's points lie higher)
    for s, l in pairs(all) do table.sort(l); top[s] = l[max(1, math.ceil(#l * 0.8))] end
    local best, at, score
    for s = M.MID[dex or 0] and 7 or 4, M.MID[dex or 0] and 8 or 10 do
      if top[s] and (top[s] - g) > h * 0.25 then
        local y = max(top[s], ((top[s - 1] or top[s]) + (top[s + 1] or top[s])) / 2) -- (never in a notch)
        local sc = y + abs(s - 7) / N * len * 0.55 -- (over the body's middle unless the dip is a deep one: never out on the tail)
        if not score or sc < score then score, best, at = sc, y, s end
      end
    end
    o.sx, o.sy, o.sz = cx, (best or (g + h * 0.7)) - g, at and z0 + (at - 0.5) / N * len or o.cz
  end
  -- drawn size: long enough to sit on, small enough to steer
  local s = 1
  local L = o.upright and h or len
  if L < M.MIN_L then s = min(1.8, M.MIN_L / L) end
  if h * s > M.MAX_H then s = M.MAX_H / h end
  o.scale = s
  return o
end

-- ---- THE SEAT IN THE WATER (user 2026-12-30: "When surfing some pokemon he sits inside of them others he doesnt sit right on") -----
-- The body as it lies in the water (an upright one tipped forward) seen from above: the highest surface over every cell. The seat
-- is the smoothest spot along its middle with room for him over it (no neck, horn or fin); the few triangles under it are kept, each
-- corner on its bone, and read again every frame: he sits ON what is drawn there now.
M.PRONE = 0.98
local function tip(o) return o.upright and M.PRONE or 0 end
-- pure: V = { { x, y, z, joint }, ... } the posed model, T = { a, b, c, ... } (1-based), o = M.saddle's answer -> seat table
function M.findSeat(V, T, o)
  local p = tip(o)
  local cp, sp = cos(p), sin(p)
  local X, Y, Z = {}, {}, {}
  local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
  local ys = {}
  for i, v in ipairs(V) do -- (matrix(): Rx)
    X[i], Y[i], Z[i] = v[1], v[2] * cp - v[3] * sp, v[2] * sp + v[3] * cp
    x0, x1, z0, z1 = min(x0, X[i]), max(x1, X[i]), min(z0, Z[i]), max(z1, Z[i])
    ys[i] = Y[i]
  end
  table.sort(ys)
  local low = ys[max(1, math.floor(#ys * 0.06))]
  local len, wid = max(0.5, z1 - z0), max(0.5, x1 - x0)
  local C = max(0.12, max(len, wid) / 90)
  local nx = math.ceil(wid / C) + 2
  local top, who = {}, {}
  for t = 1, #T - 2, 3 do
    local a, b, c = T[t], T[t + 1], T[t + 2]
    local ax, ay, az, bx, by, bz, cx, cy, cz = X[a], Y[a], Z[a], X[b], Y[b], Z[b], X[c], Y[c], Z[c]
    if ax and bx and cx then
      local far = max(abs(ax - bx), abs(ax - cx), abs(bx - cx), abs(az - bz), abs(az - cz), abs(bz - cz))
      local n = min(120, math.ceil(far / (C * 0.75)) + 1)
      for i = 0, n do for j = 0, n - i do
        local u, w = i / n, j / n
        local k = math.floor((az + u * (bz - az) + w * (cz - az) - z0) / C) * nx + math.floor((ax + u * (bx - ax) + w * (cx - ax) - x0) / C)
        local y = ay + u * (by - ay) + w * (cy - ay)
        if not top[k] or y > top[k] then top[k], who[k] = y, t end
      end end
    end
  end
  local s = o.scale
  local mx = o.cx
  local function at(x, z) return math.floor((z - z0) / C) * nx + math.floor((x - x0) / C) end
  local function patch(z, rx, rz, cx_)
    local l = {}
    cx_ = cx_ or mx
    for x = cx_ - rx, cx_ + rx + 1e-6, C do for q = z - rz, z + rz + 1e-6, C do local y = top[at(x, q)]; if y then l[#l + 1] = y end end end
    table.sort(l)
    return l
  end
  local hipR = min(1.5 / s, wid * 0.22)
  local mid = (z0 + z1) / 2
  -- how broad the surface is at (x, z): out to each side until it falls 2.6 u away
  local function half(x_, z, y)
    local hw = 0
    for _, side in ipairs({ -1, 1 }) do
      local x = 0
      while x < wid do
        local q = top[at(x_ + side * x, z)]
        if not q or (y - q) * s > 2.6 then break end
        x = x + C
      end
      hw = hw + x * 0.5
    end
    return hw
  end
  -- (the middle of the BODY by the ground it covers, not halfway to a tail's tip; a head on a neck covers little)
  do
    local sum, wgt = 0, 0
    for k, y in pairs(top) do if (y - low) > 0.2 * o.h then sum, wgt = sum + math.floor(k / nx) * C + z0, wgt + 1 end end
    if wgt > 0 then mid = sum / wgt end
  end
  local best
  for i = 6, 34 do
    local z = z0 + len * i / 40
    for kx = -5, 5 do -- (a serpent lies in bends: the seat may be off the middle line)
      local x = mx + kx * wid * 0.07
      local l = patch(z, hipR, hipR, x)
      if #l >= 4 then
        local y = l[math.ceil(#l * 0.6)]
        local rough = l[math.ceil(#l * 0.9)] - l[math.ceil(#l * 0.15)]
        -- what stands up just before and behind him (his body needs 9 u of air)
        local block = 0
        for _, side in ipairs({ -1, 1 }) do
          local b = patch(z + side * 2.6 / s, hipR * 0.7, 0.9 / s, x)
          if #b > 0 then block = block + max(0, (b[math.ceil(#b * 0.85)] - y) * s - 1.6) end
        end
        local hw = half(x, z, y) * s
        local score = rough * s * 0.9 + block * 0.8 + abs(z - mid) / len * 26 + abs(x - mx) * s * 0.35 - min(hw, 3.5) * 1.5
          + max(0, 0.25 - (y - low) / max(0.5, o.h)) * 20 -- (not under the water)
        local by = M.AT[o.dex or 0]
        if by then score = score + max(0, abs(z - by) - 1.5) * 8 end
        if not best or score < best.score then best = { score = score, x = x, z = z, y = y, rough = rough * s, block = block } end
      end
    end
  end
  if not best then return nil end
  local function make(z0_, y0_, mx)
    -- the triangles under him
    local S = { x = mx, y = y0_, z = z0_, low = low, len = len, half = half(mx, z0_, y0_), tris = {} }
    local seen = {}
    local R0 = max(hipR, 1.2 / s)
    for x = mx - R0, mx + R0 + 1e-6, C do for z = z0_ - R0, z0_ + R0 + 1e-6, C do
      local t = who[at(x, z)]
      if t and not seen[t] and #S.tris < 40 then
        seen[t] = true
        S.tris[#S.tris + 1] = { T[t], T[t + 1], T[t + 2] }
      end
    end end
    -- (back into the model's own axes)
    S.mx, S.my, S.mz = S.x, S.y * cp + S.z * sp, -S.y * sp + S.z * cp
    return S
  end
  local S = make(best.z, best.y, best.x)
  S.score, S.rough, S.block = best.score, best.rough, best.block
  -- a second place behind him (Rui): 5.8 u back, as high within 4 u, and wide enough
  local zb = best.z - 5.8 / s
  local l = patch(zb, hipR, hipR, best.x)
  if #l >= 4 then
    local y = l[math.ceil(#l * 0.6)]
    local B = make(zb, y, best.x)
    if abs(y - best.y) * s < 4 and B.half * s > 1.1 then S.behind = B end
  end
  return S
end

-- how he holds on, by the size of what is under him (drawn units)
function M.poseFor(o)
  local S = o.S
  if not S then return "sit" end
  local L, hw = S.len * o.scale, S.half * o.scale
  if M.POSE[o.dex or 0] then return M.POSE[o.dex or 0] end
  if L < 13.5 then return "hold" end
  if hw > 4.4 then return "perch" end
  if hw > 2.5 then return "sitw" end
  return "sit"
end
M.POSE = {}
-- his hips over the surface, and his body's tip forward, per pose
M.GAP = { sit = 0.9, sitw = 0.8, perch = 0.9, hold = 1.5 }
M.TIP = { hold = 1.40, perch = -0.10 }
-- the point of his body that lies on the seat (of his height): the hips, or the belly when he lies along it
M.ANCHOR = { hold = 0.60 }

-- the surface under him in the world NOW -> x, y, z
function M.seatWorld(o, actor, W, S)
  S = S or o.S
  local px, py, pz = point(W, S.mx, S.my, S.mz)
  local sk = actor and actor.m and actor.m.mesh and actor.m.mesh.skin and actor.m.mesh.skin.skeleton
  local w = sk and sk.world
  if not (w and S.verts) then return px, py, pz end
  local P, dx, dz, dy, n = {}, 0, 0, 0, 0
  for id, v in pairs(S.verts) do
    local m = w[v.j]
    if m and m[12] then
      local a, b, c = point(m, v[1], v[2], v[3])
      if a ~= a then return px, py, pz end
      local q = { point(W, a, b, c) }
      local h = { point(W, v.x, v.y, v.z) }
      P[id] = q
      dx, dy, dz, n = dx + q[1] - h[1], dy + q[2] - h[2], dz + q[3] - h[3], n + 1
    end
  end
  if n == 0 then return px, py, pz end
  -- (a body that leaps about in its idle - AZURILL on its tail - does not throw him: a third of its size at most)
  local dl, lim = math.sqrt(dx * dx + dy * dy + dz * dz) / n, max(o.h, o.len) * o.scale * 0.3
  if dl > lim then return px + dx / n * lim / dl, py + dy / n * lim / dl, pz + dz / n * lim / dl end
  local cx, cz = px + dx / n, pz + dz / n
  -- the top of those triangles under the middle and four points round it
  local sum, k = 0, 0
  for _, d in ipairs({ { 0, 0 }, { 0.8, 0 }, { -0.8, 0 }, { 0, 0.8 }, { 0, -0.8 } }) do
    local x, z, hi = cx + d[1], cz + d[2], nil
    for _, t in ipairs(S.tris) do
      local A, B, C = P[t[1]], P[t[2]], P[t[3]]
      if A and B and C then
        local det = (B[1] - A[1]) * (C[3] - A[3]) - (C[1] - A[1]) * (B[3] - A[3])
        if abs(det) > 1e-7 then
          local u = ((x - A[1]) * (C[3] - A[3]) - (C[1] - A[1]) * (z - A[3])) / det
          local v = ((B[1] - A[1]) * (z - A[3]) - (x - A[1]) * (B[3] - A[3])) / det
          if u >= -0.02 and v >= -0.02 and u + v <= 1.02 then
            local y = A[2] + u * (B[2] - A[2]) + v * (C[2] - A[2])
            if not hi or y > hi then hi = y end
          end
        end
      end
    end
    if hi then sum, k = sum + hi, k + 1 end
  end
  return cx, k > 0 and sum / k or py + dy / n, cz
end

-- the inverse of a 3 x 4 matrix (row major, 12+ numbers) | nil
function M.inverse(m)
  local a, b, c, d, e, f, g, h, i = m[1], m[2], m[3], m[5], m[6], m[7], m[9], m[10], m[11]
  local A, B, C = e * i - f * h, f * g - d * i, d * h - e * g
  local det = a * A + b * B + c * C
  if abs(det) < 1e-9 then return nil end
  local k = 1 / det
  local o = { A * k, (c * h - b * i) * k, (b * f - c * e) * k, 0, B * k, (a * i - c * g) * k, (c * d - a * f) * k, 0, C * k, (b * g - a * h) * k, (a * e - b * d) * k, 0 }
  for r = 0, 2 do o[r * 4 + 4] = -(o[r * 4 + 1] * m[4] + o[r * 4 + 2] * m[8] + o[r * 4 + 3] * m[12]) end
  return o
end

-- the saddle in the model NOW: its bone's pose of this frame (the mount is posed / drawn before Wes); at most a third of the
-- body away from where it was measured
function M.seat(o, actor)
  local x, y, z = o.sx, o.sy + o.ground, o.sz
  local sk = actor and actor.m and actor.m.mesh and actor.m.mesh.skin and actor.m.mesh.skin.skeleton
  local w = o.joint and sk and sk.world and sk.world[o.joint]
  if w and w[12] then
    local a, b, c = M.point(w, o.jx, o.jy, o.jz)
    local d = math.sqrt((a - x) ^ 2 + (b - y) ^ 2 + (c - z) ^ 2)
    local lim = max(o.h, o.len) * 0.34
    if d == d then local k = d > lim and lim / d or 1; x, y, z = x + (a - x) * k, y + (b - y) * k, z + (c - z) * k end
  end
  return x, y, z
end

-- the measure of an actor's model (once per file) | nil
function M.measure(actor, species, f)
  local m = actor and actor.m
  local file = m and m.rec and m.rec.file or m
  if not file then return nil end
  if M.byFile[file] ~= nil then return M.byFile[file] or nil end
  local ok, o = pcall(function()
    local skin = m.mesh.skin
    local sk = skin.skeleton
    local ffi = require("ffi")
    local vf, sp = ffi.cast("const float*", skin.basePtr), skin.skinPtr
    local pal = sk:pose(actor.clip or nil, 0)
    local copy = {}
    for i = 1, #pal do copy[i] = pal[i] end
    local function getV(v)
      local a, b = v * 7, v * 8
      return vf[a], vf[a + 1], vf[a + 2], sp[b], sp[b + 1], sp[b + 2], sp[b + 3], sp[b + 4], sp[b + 5], sp[b + 6], sp[b + 7]
    end
    local code, _, dex
    if species then code, _, dex = require("src.colosseum.follow.FollowPlans").of(species) end
    local xs, ys, zs, _, n = require("src.colosseum.follow.FollowRig").skinSample(sk, copy, skin.n, getV)
    if n < 8 then return nil end
    local r = M.saddle(xs, ys, zs, n, code, dex)
    r.low = M.LOW[dex or 0]
    -- the bone under the saddle: it carries the seat when the body moves (a serpent's coils, a swimmer's stroke)
    local bx, by, bz, bd, bj = r.sx, r.sy + r.ground, r.sz, nil, nil
    for j = 2, #sk.joints do
      local w = sk.world[j]
      local d = (w[4] - bx) ^ 2 + (w[8] - by) ^ 2 * 0.5 + (w[12] - bz) ^ 2
      if not bd or d < bd then bd, bj = d, j end
    end
    if bj then local inv = M.inverse(sk.world[bj]); if inv then r.joint, r.jx, r.jy, r.jz = bj, M.point(inv, bx, by, bz) end end
    r.dex, r.code = dex, code
    -- the seat in the water: every vertex as posed, every triangle
    pcall(function()
      local Cmdl = require("src.colosseum.CmdlFormat")
      local bytes = f and f.cache and Cmdl.decompress(f.cache:read(m.rec.file) or "")
      local cm = bytes and Cmdl.parse(bytes)
      if not cm or cm.vertexCount ~= skin.n then M.stats.noTris = (M.stats.noTris or 0) + 1; return end
      local ip = ffi.cast(cm.indexSize == 2 and "const uint16_t*" or "const uint32_t*", ffi.cast("const uint8_t*", bytes) + cm.indexOffset)
      local V, T = {}, {}
      for v = 0, skin.n - 1 do
        local X, Y, Z, J, k = require("src.colosseum.follow.FollowRig").skinSample(sk, copy, 1, function() return getV(v) end)
        V[v + 1] = k == 1 and { X[1], Y[1], Z[1], J[1] } or { 0, 0, 0, 1 }
      end
      for i = 0, cm.indexCount - 1 do T[i + 1] = ip[i] + 1 end
      local S = M.findSeat(V, T, r)
      if not S then return end
      do
        local l = {}
        for _, v in ipairs(V) do if abs(v[2] - S.my) < r.h * 0.14 and abs(v[1] - S.mx) < r.wid * 0.22 then l[#l + 1] = v[3] end end
        table.sort(l)
        S.front = l[max(1, math.ceil(#l * 0.92))]
      end
      for _, Q in ipairs({ S, S.behind }) do
        Q.verts = {}
        for _, t in ipairs(Q.tris) do for _, id in ipairs(t) do
          if not Q.verts[id] then
            local v = V[id]
            local inv = M.inverse(sk.world[v[4]])
            if inv then local a, b, c = point(inv, v[1], v[2], v[3]); Q.verts[id] = { a, b, c, j = v[4], x = v[1], y = v[2], z = v[3] } end
          end
        end end
      end
      r.S = S
    end)
    return r
  end)
  M.byFile[file] = ok and o or false
  if not ok then M.stats.err = tostring(o) end
  return ok and o or nil
end

-- pure: the mount in the water: r = { o, x, y (the water), z, facing, t, speed 0..1, roll } -> world matrix
function M.swimWorld(r)
  local o = r.o
  local s = o.scale
  local bob = 0.35 * sin(r.t * 1.9) + 0.15 * sin(r.t * 3.1)
  if o.S then
    local S = o.S
    local pitch = tip(o) + 0.035 * sin(r.t * 1.9 + 0.8) - 0.08 * (r.speed or 0)
    local back = (r.turn or 0) ~= 0
    local W = matrix(0, 0, 0, r.facing + (r.turn or 0), 0, back and -pitch or pitch, r.roll or 0, s, 1, 1, 0)
    local px, py, pz = point(W, S.mx, S.my, S.mz)
    W[4], W[12] = r.x - px, r.z - pz
    -- in the water to a little over half of the body under him; his seat stays dry
    local depth = max(0, (S.y - S.low) * s)
    W[8] = r.y + max(2.0, depth * (1 - (o.low or M.WATERLINE))) + bob - py
    return W
  end
  if o.upright then
    -- prone, like a swimmer: turned about the saddle, the back just over the water
    local pitch = 0.98 + 0.05 * sin(r.t * 1.9) - 0.10 * (r.speed or 0)
    local W = matrix(0, 0, 0, r.facing + (r.turn or 0), 0, (r.turn or 0) ~= 0 and -pitch or pitch, r.roll or 0, s, 1, 1, 0)
    local px, py, pz = point(W, o.sx, o.sy + o.ground, o.sz)
    -- (the back 2.2 u over the water; Wes's spot is over the saddle)
    W[4], W[8], W[12] = r.x - px, r.y + 2.2 + bob - py, r.z - pz
    return W
  end
  local pitch = 0.035 * sin(r.t * 1.9 + 0.8) - 0.09 * (r.speed or 0)
  local W = matrix(0, 0, 0, r.facing + (r.turn or 0), 0, (r.turn or 0) ~= 0 and -pitch or pitch, r.roll or 0, s, 1, 1, 0)
  local px, _, pz = point(W, o.sx, o.sy + o.ground, o.sz)
  W[4], W[12] = r.x - px, r.z - pz
  W[8] = r.y - (o.ground + o.sy * (o.low or M.WATERLINE)) * s + bob
  return W
end

-- pure: the mount on a rock face: on = { x, y, z } the point of the face behind Wes, wall = deg facing INTO it, sway -1..1
function M.climbWorld(o, on, wall, t, sway)
  local s = o.scale
  local r = rad(wall)
  local nx, nz = -sin(r), -cos(r) -- out of the rock
  local S = o.S
  local mx, my, mz = S and S.mx or o.sx, S and S.my or o.sy + o.ground, S and S.mz or o.sz
  local W, d
  if o.upright then
    -- upright: hugging the face, its back out from the rock by as much as its body is thick
    W = matrix(0, 0, 0, wall, 0, -0.10, (sway or 0) * 0.10, s, 1, 1, 0)
    d = 1.0 + max(3, S and S.front and (S.front - mz) * s or abs(o.sz - o.cz) * 2 * s)
  else
    -- belly to the rock, the nose up
    W = matrix(0, 0, 0, wall, 0, -pi / 2 + 0.12, 0, s, 1, 1, 0)
    d = 1.0 + (my - o.ground) * s
  end
  local px, py, pz = point(W, mx, my, mz)
  W[4], W[8], W[12] = on[1] + nx * d - px, on[2] - py, on[3] + nz * d - pz
  return W
end
-- the seat's place on the body now (its bones), without looking for the surface: the climb's side of seatWorld
function M.trackWorld(o, actor, W)
  local S = o.S
  if not S then return point(W, o.sx, o.sy + o.ground, o.sz) end
  local px, py, pz = point(W, S.mx, S.my, S.mz)
  local sk = actor and actor.m and actor.m.mesh and actor.m.mesh.skin and actor.m.mesh.skin.skeleton
  local w = sk and sk.world
  if not (w and S.verts) then return px, py, pz end
  local dx, dy, dz, n = 0, 0, 0, 0
  for _, v in pairs(S.verts) do
    local m = w[v.j]
    if m and m[12] then
      local a, b, c = point(W, point(m, v[1], v[2], v[3]))
      local e, f, g = point(W, v.x, v.y, v.z)
      if a == a then dx, dy, dz, n = dx + a - e, dy + b - f, dz + c - g, n + 1 end
    end
  end
  if n == 0 then return px, py, pz end
  dx, dy, dz = dx / n, dy / n, dz / n
  local dl, lim = math.sqrt(dx * dx + dy * dy + dz * dz), max(o.h, o.len) * o.scale * 0.3
  local k = dl > lim and lim / dl or 1
  return px + dx * k, py + dy * k, pz + dz * k
end

-- Wes's own matrix: his hips at (x, y, z). hip = their height in his model
function M.wesWorld(x, y, z, facing, pitch, roll, hip) return matrix(x, y, z, facing, 0, pitch or 0, roll or 0, 1, 1, 1, -hip) end
function M.hip(p, pose)
  local H = Pose().heightOf(p)
  return (H or 17) * (M.ANCHOR[pose or ""] or 0.47)
end

-- draw an actor with a matrix of ours for this one draw
local function drawAt(self, W, draw, ...)
  local own = rawget(self, "world")
  self.world = function() return W end
  local ok, r = pcall(draw, self, ...)
  self.world = own
  if not ok then error(r, 0) end
  return r
end
local function drawOf(p) local own = rawget(p, "draw"); return own, own or getmetatable(p).__index.draw end

-- the pose set is solved a key a frame (JumpPose caches it per model): true once it can be shown
local function ready(p)
  local ok, r = pcall(Pose().prepare, p, p.clip or nil)
  if ok and r == true then pcall(Pose().smooth, p, true); return true end -- (every change of pose flows)
  return false
end

function M.partner(f)
  local pa = f and f.partner
  return type(pa) == "table" and pa ~= f.player and pa.m and pa or nil
end

function M.poseOff(p) Pose().smooth(p, false); return Pose().clear(p) end

-- ---- SURF ------------------------------------------------------------------------------------------------------
function M.waterY(f, o, y)
  local ok, w = pcall(function() return require("src.colosseum.plus.ocean.DiveMarks").surfaceY(f, o) end)
  if ok and type(w) == "number" and abs(w - y) < 12 then y = w end
  return y + 0.4 -- (the pool's own disc: HmModels)
end

-- HmSurf.start / back from a DIVE: s = its state. from = { x, y, z } where he stood on the bank (nil: no hop). true = ours
function M.surfOn(s, from)
  if not M.ON or not (s and s.actor and s.f and s.f.player) then return false end
  local o = M.measure(s.actor, s.member and s.member.species, s.f)
  if not o then M.stats.noModel = M.stats.noModel + 1; return false end
  local p = s.f.player
  local r = { o = o, turn = M.TURN[s.member and s.member.species or 0] or 0, t = 0, roll = 0, speed = 0, facing = p.facing or 0, from = from, hop = from and 0 or 1, x = p.x, z = p.z, y = M.waterY(s.f, s.pool, p.y) }
  s.ride2 = r
  M.stats.mounts = M.stats.mounts + 1
  s.actor.world = function() return M.swimWorld(r) end
  local own, draw = drawOf(p)
  s.drawOrig = own
  r.pose = M.poseFor(o)
  if not o.S then M.stats.oldSeat = (M.stats.oldSeat or 0) + 1 end
  -- the seat: the surface under him now, followed softly up and down (a stroke's twitch does not shake him; he never sinks in)
  local function seatNow(self, W, S, slot)
    local x, y, z
    if S then x, y, z = M.seatWorld(o, s.actor, W, S) else x, y, z = point(W, o.sx, o.sy + o.ground, o.sz) end
    local q = r[slot]
    if not q or r.t - q[4] > 0.5 then q = { x - r.x, y, z - r.z, r.t }; r[slot] = q end
    local k = 1 - exp(-(r.t - q[4]) * 14)
    q[1], q[2], q[3], q[4] = q[1] + (x - r.x - q[1]) * k, max(q[2] + (y - q[2]) * k, y - 0.35), q[3] + (z - r.z - q[3]) * k, r.t
    return r.x + q[1], q[2], r.z + q[3]
  end
  -- Rui behind him where the back has a second seat, else she waits out of sight
  local pa = M.partner(s.f)
  if pa then
    r.pa, r.paDraw = pa, rawget(pa, "draw")
    local _, pd = drawOf(pa)
    r.paPose = r.pose == "perch" and "perch" or r.pose == "sitw" and "sitw" or "sit"
    local room = o.S and o.S.behind and r.pose ~= "hold" and (r.turn or 0) == 0
    pa.draw = function(self, ...)
      if r.hop < 1 then return pd(self, ...) end
      if not room then return 0 end
      local x, y, z = seatNow(self, M.swimWorld(r), o.S.behind, "seat2")
      return drawAt(self, M.wesWorld(x, y + M.GAP[r.paPose], z, r.facing, M.TIP[r.paPose] or 0, r.roll * 0.8, M.hip(self)), pd, ...)
    end
  end
  p.draw = function(self, ...)
    local x, y, z = seatNow(self, M.swimWorld(r), o.S, "seat1")
    y = y + (M.GAP[r.pose] or 0.9)
    local hip = M.hip(self, r.pose)
    local k = 1
    if r.hop < 1 and r.from then
      k = ease(r.hop)
      x, y, z = r.from[1] + (x - r.from[1]) * k, (r.from[2] + hip) + (y - r.from[2] - hip) * k + sin(pi * r.hop) * M.HOP_H, r.from[3] + (z - r.from[3]) * k
    end
    return drawAt(self, M.wesWorld(x, y, z, r.facing, (M.TIP[r.pose] or 0) * k + 0.02 * sin(r.t * 1.9), r.roll * 0.8 * k, hip), draw, ...)
  end
  return true
end

function M.surfStep(s, dt, moving)
  local r = s and s.ride2
  if not r then return false end
  local p = s.f.player
  dt = min(dt or 0, 0.1)
  r.t = r.t + dt
  r.x, r.z = p.x, p.z
  r.y = r.y + (M.waterY(s.f, s.pool, p.y) - r.y) * (1 - exp(-dt * 6))
  local d = ((p.facing or r.facing) - r.facing + 540) % 360 - 180
  local step = d * (1 - exp(-dt * 11))
  r.facing = r.facing + step
  local want = moving and max(-0.24, min(0.24, -(dt > 0 and step / dt or 0) * 0.0014)) or 0
  r.roll = r.roll + (want - r.roll) * (1 - exp(-dt * 5))
  r.speed = r.speed + ((moving and 1 or 0) - r.speed) * (1 - exp(-dt * 3))
  s.actor.x, s.actor.y, s.actor.z, s.actor.facing = p.x, r.y, p.z, r.facing
  pcall(s.actor.setRole, s.actor, "idle") -- (it swims: never its walk)
  if r.hop < 1 then r.hop = min(1, r.hop + dt / M.HOP_T) end
  if ready(p) then
    if r.hop < 1 then
      local u = r.hop
      if u < 0.5 then pcall(Pose().set, p, "launch", "tuck", ease(u / 0.5), min(1, u * 6))
      else pcall(Pose().set, p, "tuck", r.pose or "sit", ease((u - 0.5) / 0.5), 1) end
    else pcall(Pose().set, p, r.pose or "sit", r.pose or "sit", 0, 1, nil, 0, (r.pose == "hold" and 0 or 0.07 * r.speed) + 0.015 * sin(r.t * 1.9)) end
  end
  if r.pa and r.hop >= 1 and ready(r.pa) then pcall(Pose().set, r.pa, r.paPose, r.paPose, 0, 1, nil, 0, 0.05 * r.speed) end
  return true
end

-- HmSurf.stop: he hops from the saddle to where he stands now
function M.surfOff(s)
  local r = s and s.ride2
  if not r then return false end
  local f = s.f
  local p = f and f.player
  s.ride2 = nil
  M.freePartner(r)
  if not p then return true end
  p.draw = s.drawOrig
  local W = M.swimWorld(r)
  local x, y, z
  if r.o.S then x, y, z = point(W, r.o.S.mx, r.o.S.my, r.o.S.mz) else x, y, z = point(W, r.o.sx, r.o.sy + r.o.ground, r.o.sz) end
  local own, draw = drawOf(p)
  local off = { pose = r.pose or "sit", f = f, p = p, own = own, u = 0, facing = p.facing or 0 }
  p.draw = function(self, ...)
    local hip = M.hip(self)
    local k = ease(off.u)
    local a, b, c = x + (self.x - x) * k, y + (self.y + hip - y) * k + sin(pi * off.u) * M.HOP_H * 0.7, z + (self.z - z) * k
    return drawAt(self, M.wesWorld(a, b, c, self.facing or off.facing, 0, 0, hip), draw, ...)
  end
  M.off = off
  return true
end

function M.freePartner(r)
  if r and r.pa then r.pa.draw = r.paDraw; pcall(M.poseOff, r.pa); r.pa = nil end
end

-- every frame (HmSurf.update): the hop off runs out
function M.tick(f, dt)
  local o = M.off
  if not o then return end
  o.u = o.u + min(dt or 0, 0.1) / M.HOP_T
  if o.f ~= f or not f or f.player ~= o.p or o.u >= 1 then
    o.p.draw = o.own
    pcall(M.poseOff, o.p)
    M.off = nil
    return
  end
  if ready(o.p) then
    if o.u < 0.6 then pcall(Pose().set, o.p, o.pose, "fall", ease(o.u / 0.6), 1)
    else pcall(Pose().set, o.p, "fall", "land", ease((o.u - 0.6) / 0.4) * 0.6, 1 - ease((o.u - 0.8) / 0.2)) end
  end
end

-- ---- ROCK CLIMB ------------------------------------------------------------------------------------------------
-- c = HmObstacles' climb state; member = the POKeMON that knows it. true = he rides
function M.climbOn(c, f, member)
  if not M.ON or not (c and c.foot and member and member.species) then return false end
  local a = require("src.colosseum.plus.hm.HmSurf").riderActor(f, member)
  local o = a and M.measure(a, member.species, f)
  if not o then M.stats.noModel = M.stats.noModel + 1; return false end
  a.hmSurf, a.hmClimb = nil, true
  local p = f.player
  local h = require("src.colosseum.follow.FollowWild").attach(a, member.species, "land")
  local r = { o = o, a = a, h = h, f = f, dist = 0, W = nil }
  a.world = function(self) return r.W or matrix(self.x, self.y, self.z, self.facing or 0, 0, 0, 0, o.scale, 1, 1, -o.ground) end
  f.npcs[#f.npcs + 1] = a
  local own, draw = drawOf(p)
  r.own = own
  p.draw = function(self, ...)
    if not r.wes then return draw(self, ...) end
    return drawAt(self, r.wes, draw, ...)
  end
  c.ride2 = r
  M.stats.climbs = M.stats.climbs + 1
  return true
end

local function mix(A, B, k) local o = {}; for i = 1, 16 do o[i] = A[i] + (B[i] - A[i]) * k end; return o end

-- one frame of it; leg "in" (to the face), "wall", "over" (onto the ledge / off the foot), k = 0..1 of the leg, q = the point
-- HmObstacles moves him to, wall = deg into the rock
function M.climbStep(c, leg, k, q, dt, pulls)
  local r = c.ride2
  if not r then return false end
  local o, a, f = r.o, r.a, r.f
  local p = f.player
  r.t = (r.t or 0) + (dt or 0)
  local rw = rad(c.wall)
  local fx, fz = sin(rw), cos(rw)
  local sway = sin((k or 0) * (pulls or 4) * pi)
  local hip = M.hip(p)
  -- standing on the ground at a point (ahead of Wes), facing `deg`
  local function ground(x, y, z, deg_) local W = matrix(x, y, z, deg_, 0, 0, 0, o.scale, 1, 1, -o.ground); return W end
  local function onWall(y, sw) return M.climbWorld(o, { c.face[1], y, c.face[2] }, c.wall, r.t, sw) end
  local S = o.S
  local below = o.upright and (S and S.my - o.ground or o.sy) or max(4, (S and S.mz or o.sz) - o.cz + o.len / 2) -- (what hangs below the seat)
  local lowY, highY = c.foot[2] + max(6, below * o.scale), c.lip[2] + 2
  local start, stop = c.up and lowY or highY, c.up and highY or lowY
  local stand
  if leg == "in" then
    local g = c.up and c.foot or c.lip
    stand = ground(g[1] - fx * 3, g[2], g[3] - fz * 3, c.up and c.wall or c.wall)
    r.W = mix(stand, onWall(start, 0), ease((k - 0.55) / 0.45))
  elseif leg == "wall" then r.W = onWall(start + (stop - start) * k, sway)
  else
    local g = c.to
    stand = ground(g[1], g[2], g[3], c.wall)
    r.W = mix(onWall(stop, 0), stand, ease(k / 0.7))
  end
  -- its legs work the rock: the walk by the way climbed
  if r.h then
    local v = leg == "wall" and abs(stop - start) / 2.2 or 8
    a.x, a.y, a.z, a.facing = 0, 0, r.dist, 0
    pcall(require("src.colosseum.follow.FollowWild").step, a, r.h, "walk", v, dt)
    r.dist = r.dist + v * (dt or 0)
  end
  a.x, a.y, a.z, a.facing = q[1], q[2], q[3], c.wall
  -- Wes on its back: from the ground up to it, off it at the end
  local x, y, z = M.trackWorld(o, a, r.W)
  local out = leg == "wall" and 1 or leg == "in" and ease((k - 0.55) / 0.45) or 1 - ease(k / 0.7)
  local d = 1.6 * out
  x, z = x - fx * d, z - fz * d
  local on, ws = 1, 0
  if leg == "in" then on = ease((k - 0.15) / 0.4)
  elseif leg == "over" then on = 1 - ease((k - 0.6) / 0.4) end
  local gx, gy, gz = q[1], q[2] + hip, q[3]
  if on < 1 then
    local arc = sin(pi * on) * 5
    x, y, z = gx + (x - gx) * on, gy + (y - gy) * on + arc, gz + (z - gz) * on
  end
  r.wes = M.wesWorld(x, y, z, c.wall, 0.10 * out * on, (o.upright and sway * 0.08 or sway * 0.04) * out, hip)
  p.facing = c.wall
  if ready(p) then
    local key = out > 0.5 and "cling" or "sit"
    if on < 1 then pcall(Pose().set, p, "tuck", key, on, min(1, on * 3))
    else pcall(Pose().set, p, "sit", "cling", out, 1, nil, 0, 0.03 * sway) end
  end
  return true
end

function M.climbOff(c)
  local r = c and c.ride2
  if not r then return false end
  local f = r.f
  for i = #(f.npcs or {}), 1, -1 do if f.npcs[i] == r.a then table.remove(f.npcs, i) end end
  if f.player then f.player.draw = r.own; pcall(M.poseOff, f.player) end
  c.ride2 = nil
  return true
end

return M
