-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 1): WHAT A MODEL'S BODY IS MADE OF, read from the model at run time.
--
-- The disc's POKeMON models are BATTLE models: an idle, attacks, a hit, a faint - no walk (COLOSSEUM_PLUS.md 32).
-- The walk is generated (follow/FollowGait) from the model's own skeleton, so every species needs to know where
-- its feet, legs, spine and tail are. Nothing here is stored: the model in the user's cache is posed in its idle
-- at frame 0, a sample of its vertices is skinned on the CPU (the game's formula, Skeleton's palette), and:
--   * the GROUND is the lowest skinned point, the body's box gives height / length / width;
--   * the vertices within a band over the ground vote for their dominant joint: the LOW joints;
--   * a low joint's leg climbs its parents while every other low joint under the next parent stays near it; the
--     joint it stops at is the HIP (a leg swings from there); hips under hips merge (the toes of one foot);
--   * a leg hangs DOWN from its hip (a tail or a belly lying on the ground is not one);
--   * the SPINE is the parent path from the root to the rearmost joint (the tail end), the HEAD the frontmost
--     upper joint.
-- The model looks along +z (BattleApp: facing 0 = +z) and stands on y = 0 in its battle (the census: ground ~0 for
-- every grounded species, well over 0 for the floaters). Pure: no love.* (the census probe and the tests run it).

local R = {}
R.SAMPLES = 1500        -- skinned vertices sampled at most
R.BAND = 0.10           -- foot band: this share of the height over the ground
R.MIN_CLUSTER = 3       -- samples a contact needs
R.CLEAR = 0.08          -- a branch whose root stands this share of the height over the ground is a limb (lower: toes)
R.ALT_BAND, R.ALT_CLEAR = 0.3, 0.03 -- FOLLOW r3: the skeleton search's low band / limb clearance (x height)
R.MIRROR_TOP = 0.6 -- FOLLOW r3: mirrored leg chains branch below this share of the height
R.SIT_SHARE = 0.3 -- FOLLOW r3: this share of the ground band on the body's own skin = a sitting idle
R.LEG_MIN = 0.12        -- a leg's hip stands at least this share of the height over the ground

local floor, max, min, abs, sqrt = math.floor, math.max, math.min, math.abs, math.sqrt

-- the last joint index of each joint's subtree (joints come parents first, depth first)
function R.subtreeEnds(joints)
  local n = #joints
  local e = {}
  for i = n, 1, -1 do
    e[i] = max(e[i] or i, i)
    local p = joints[i].parent
    if p and p > 0 and p < i then e[p] = max(e[p] or p, e[i]) end
  end
  return e
end

-- getV(v) -> x, y, z, p1, p2, p3, p4, w1, w2, w3, w4 (bind position, palette entries 0-based, weights 0..255)
-- pal: the posed palette (12 floats per entry, 1-based flat). Returns xs, ys, zs, the dominant joint per sample, n.
function R.skinSample(sk, pal, nv, getV, maxN)
  local step = max(1, floor(nv / (maxN or R.SAMPLES)))
  local xs, ys, zs, dj = {}, {}, {}, {}
  local n = 0
  local ps, ws = {}, {}
  for v = 0, nv - 1, step do
    local x, y, z
    x, y, z, ps[1], ps[2], ps[3], ps[4], ws[1], ws[2], ws[3], ws[4] = getV(v)
    local px, py, pz, bw, bj = 0, 0, 0, -1, nil
    local tw = 0
    for k = 1, 4 do
      local w = ws[k] or 0
      if w > 0 and ps[k] and ps[k] < sk.np then
        tw = tw + w
        local b = ps[k] * 12 + 1
        px = px + w * (pal[b] * x + pal[b + 1] * y + pal[b + 2] * z + pal[b + 3])
        py = py + w * (pal[b + 4] * x + pal[b + 5] * y + pal[b + 6] * z + pal[b + 7])
        pz = pz + w * (pal[b + 8] * x + pal[b + 9] * y + pal[b + 10] * z + pal[b + 11])
        if w > bw then bw, bj = w, sk.palette[ps[k] + 1] end
      end
    end
    if tw > 0 and bj then
      n = n + 1
      xs[n], ys[n], zs[n], dj[n] = px / tw, py / tw, pz / tw, bj
    end
  end
  return xs, ys, zs, dj, n
end

-- the LOW joints: the dominant joints of the samples in the foot band, with their votes and mean place
function R.lowJoints(xs, ys, zs, dj, n, ground, height)
  local band = ground + max(0.15, height * R.BAND)
  local votes, sx, sz = {}, {}, {}
  for i = 1, n do
    if ys[i] <= band then
      local j = dj[i]
      votes[j] = (votes[j] or 0) + 1
      sx[j], sz[j] = (sx[j] or 0) + xs[i], (sz[j] or 0) + zs[i]
    end
  end
  local low = {}
  for j, v in pairs(votes) do if v >= 2 then low[#low + 1] = { j = j, n = v, x = sx[j] / v, z = sz[j] / v } end end
  table.sort(low, function(a, b) return a.j < b.j end)
  return low
end

-- LEGS from the skeleton's own branches: from the root down, a joint whose low weight runs into ONE child goes on
-- into it; one whose low weight splits into two or more children (each with at least R.SHARE of it) splits there when
-- those children stand clear of the ground (a hip, a shoulder: y >= R.LEG_MIN x the height) - a split among joints on
-- the ground is a foot's toes and ends the leg. Each branch the descent ends in is a LEG: its root joint is the HIP,
-- its most-voted low joint the FOOT. A low joint's own votes (a belly, a pelvis on the ground) only steer.
R.SHARE = 0.06
R.FOOT_SHARE = 0.3 -- FOLLOW r4
function R.legs(sk, low, ground, height)
  local joints = sk.joints
  local nj = #joints
  local ends = R.subtreeEnds(joints)
  local own = {}
  local total = 0
  for _, l in ipairs(low) do own[l.j] = l; total = total + l.n end
  if total == 0 then return {} end
  -- low weight per subtree
  local sub = {}
  for j = nj, 1, -1 do
    sub[j] = (sub[j] or 0) + (own[j] and own[j].n or 0)
    local p = joints[j].parent
    if p and p > 0 and p < j then sub[p] = (sub[p] or 0) + sub[j] end
  end
  local kids = {}
  for j = 2, nj do local p = joints[j].parent; if p and p > 0 and p < j then kids[p] = kids[p] or {}; table.insert(kids[p], j) end end
  local clear = ground + R.CLEAR * height
  local legs = {}
  local function leaf(r)
    local n, x, z, foot, fn = 0, 0, 0, nil, 0
    for j = r, ends[r] do
      local l = own[j]
      if l then
        x, z, n = x + l.x * l.n, z + l.z * l.n, n + l.n
        if l.n > fn then foot, fn = j, l.n end
      end
    end
    -- FOLLOW r4: a knee carrying the most shin skin is not the foot - of the well-voted joints (>= R.FOOT_SHARE of the
    -- best) the one deepest down the chain (a descendant of the others) is (PIKACHU's left leg ended at its knee)
    if foot and R.FOOT_SHARE then
      for j = r, ends[r] do
        local l = own[j]
        if l and j ~= foot and l.n >= R.FOOT_SHARE * fn and j > foot and j <= ends[foot] then foot = j end
      end
    end
    if foot and n >= R.MIN_CLUSTER then legs[#legs + 1] = { hip = r, hipEnd = ends[r], foot = foot, n = n, x = x / n, z = z / n } end
  end
  -- top: the leg this chain belongs to (nil above the first split)
  local function descend(j, top, depth)
    if depth > 96 then return end
    local heavy, up = {}, {}
    for _, c in ipairs(kids[j] or {}) do
      if (sub[c] or 0) >= R.SHARE * total then
        heavy[#heavy + 1] = c
        if sk.world[c][8] >= clear then up[#up + 1] = c end
      end
    end
    if #up >= 2 then
      for _, c in ipairs(up) do descend(c, c, depth + 1) end
    elseif #heavy == 1 then
      descend(heavy[1], top, depth + 1)
    elseif top then
      leaf(top)
    end
  end
  descend(1, nil, 0)
  return legs
end

-- the whole analysis. pal: the palette of sk posed in the idle at frame 0 (sk.world is that pose).
function R.analyze(sk, pal, nv, getV, dex, floorY) -- fgait2: floorY = where the feet stand (a pose off the ground, a tail hanging under it)
  local joints = sk.joints
  local xs, ys, zs, dj, n = R.skinSample(sk, pal, nv, getV)
  if n == 0 then return nil, "no skinned vertices" end
  local g, top = math.huge, -math.huge
  local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
  for i = 1, n do
    g, top = min(g, ys[i]), max(top, ys[i])
    x0, x1, z0, z1 = min(x0, xs[i]), max(x1, xs[i]), min(z0, zs[i]), max(z1, zs[i])
  end
  if floorY and floorY > g and floorY < top then g = floorY end -- fgait2
  local h = max(0.5, top - g)
  local rig = { ground = g, top = top, height = h, x0 = x0, x1 = x1, z0 = z0, z1 = z1,
    width = x1 - x0, length = z1 - z0, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, samples = n, joints = #joints }
    local low = R.lowJoints(xs, ys, zs, dj, n, g, h)
  rig.low = #low
  local legs = {}
  local found = R.legs(sk, low, g, h)
  -- FOLLOW r2: a species' own leg list (FollowPlans.HIPS) when the model is the one it was read from
  do
    local okP, Plans = pcall(require, "src.colosseum.follow.FollowPlans")
    local o = R.FORCE or (okP and dex and Plans.HIPS and Plans.HIPS[dex]) -- fgait2: FORCE = another pose of the same model (FollowStand): its known legs
    if o and o.joints == #joints then
      local ends = R.subtreeEnds(joints)
      found = {}
      for _, hf in ipairs(o.legs) do
        local hip, foot = hf[1], hf[2]
        local fw = sk.world[foot]
        if fw and sk.world[hip] and foot >= hip and foot <= ends[hip] then
          found[#found + 1] = { hip = hip, hipEnd = ends[hip], foot = foot, n = 10, x = fw[4], z = fw[12], override = true }
        end
      end
      rig.override = #found
    end
  end
  for _, l in ipairs(found) do
    local w = sk.world[l.hip]
    l.hx, l.hy, l.hz = w[4], w[8], w[12]
    l.len = l.hy - g
    local horiz = sqrt((l.hx - l.x) ^ 2 + (l.hz - l.z) ^ 2)
    -- FOLLOW r2: a one-joint "leg" high on the body (no chain under the hip, its foot not near the ground) is a fold
    -- of the belly / a fin (SNORLAX), not a leg
    local fw = sk.world[l.foot]
    local stub = l.hipEnd == l.hip and fw and (fw[8] - g) > 0.3 * l.len
    if l.override or (l.len >= R.LEG_MIN * h and horiz <= l.len * 1.25 and not stub) then legs[#legs + 1] = l end
  end
  -- FOLLOW r2 (the audit's PEN): more legs than the plan walks on - a tail on the centre line or an arm on the ground was
  -- taken for a leg and swung through the floor: keep the plan's count (biped 2: the lowest hips off the centre line;
  -- quadruped 4: drop the centre-line ones)
  do
    local okP, Plans = pcall(require, "src.colosseum.follow.FollowPlans")
    local code = okP and dex and Plans.code(dex)
    local want = code == "b" and 2 or (code == "q" and 4 or nil)
    if want and not rig.override and #legs >= 2 then
      -- a leg on the centre line is a tail (biped / quadruped legs come in left-right pairs)
      local mx = 0
      for _, l in ipairs(legs) do mx = mx + l.x end
      mx = mx / #legs
      local keep = {}
      for _, l in ipairs(legs) do if abs(l.x - mx) >= 0.08 * rig.width then keep[#keep + 1] = l end end
      if #keep >= 2 then legs = keep end
    end
    if want and #legs > want and not rig.override then
      local mx = 0
      for _, l in ipairs(legs) do mx = mx + l.x end
      mx = mx / #legs
      table.sort(legs, function(a, b)
        local ca, cb = abs(a.x - mx) < 0.08 * rig.width, abs(b.x - mx) < 0.08 * rig.width
        if ca ~= cb then return cb end -- off-centre first
        if code == "b" then return a.hy < b.hy end
        return a.n > b.n
      end)
      for i = #legs, want + 1, -1 do legs[i] = nil end
      rig.trimmed = true
    end
  end
  -- FOLLOW r3: fewer legs than the plan walks on (BULBASAUR's front pair, the round-bodied bipeds' stubby feet): a second
  -- search by the SKELETON - the low ends of joint chains (positions, not skin) branching off the body - merged in
  do
    local okP, Plans = pcall(require, "src.colosseum.follow.FollowPlans")
    local code = okP and dex and Plans.code(dex)
    local want = code == "b" and 2 or (code == "q" and 4 or nil)
    if want and #legs < want and not rig.override then
      local ends2 = R.subtreeEnds(joints)
      local lowP = {}
      for j = 2, #joints do
        local w = sk.world[j]
        local leafish = ends2[j] - j <= 2
        if w and leafish and w[8] - g < R.ALT_BAND * h then lowP[#lowP + 1] = { j = j, n = 3, x = w[4], z = w[12] } end
      end
      local saved = R.CLEAR
      R.CLEAR = R.ALT_CLEAR
      local ok2, alt = pcall(R.legs, sk, lowP, g, h)
      R.CLEAR = saved
      local function related(a, b) return (b >= a and b <= ends2[a]) or (a >= b and a <= ends2[b]) end
      for _, l in ipairs(ok2 and alt or {}) do
        local w = sk.world[l.hip]
        l.hx, l.hy, l.hz = w[4], w[8], w[12]
        l.len = l.hy - g
        local clash = false
        for _, o in ipairs(legs) do if related(o.hip, l.hip) then clash = true; break end end
        local mx = rig.cx
        if not clash and l.len >= 0.05 * h and l.hip ~= 1 and abs(l.x - mx) >= 0.06 * rig.width then
          l.alt = true
          legs[#legs + 1] = l
          rig.alt = (rig.alt or 0) + 1
        end
      end
      if #legs > want then
        table.sort(legs, function(a, b) if (a.alt and 1 or 0) ~= (b.alt and 1 or 0) then return not a.alt end; return a.n > b.n end)
        for i = #legs, want + 1, -1 do legs[i] = nil end
      end
    end
  end
  -- FOLLOW r3: still short of the plan's legs (a quadruped's front pair held up off the ground, a round biped's stubby
  -- feet): MIRRORED CHAINS - a left / right pair of joint chains branching off the body in the lower part, in the half
  -- (front / back) that has no legs yet; the hip is the branch joint, the foot the lowest joint under it
  do
    local okP, Plans = pcall(require, "src.colosseum.follow.FollowPlans")
    local code = okP and dex and Plans.code(dex)
    local want = code == "b" and 2 or (code == "q" and 4 or nil)
    if want and #legs < want and not rig.override then
      local ends4 = R.subtreeEnds(joints)
      local function inLegs(j) for _, l in ipairs(legs) do if (j >= l.hip and j <= l.hipEnd) or (l.hip >= j and l.hip <= ends4[j]) then return true end end; return false end
      local haveFront, haveBack = false, false
      for _, l in ipairs(legs) do if l.z >= rig.cz then haveFront = true else haveBack = true end end
      local cand = {}
      for j = 2, #joints do
        local w = sk.world[j]
        local pj = joints[j].parent
        local pw = pj and pj > 0 and sk.world[pj]
        if w and pw and ends4[j] - j >= 1 and not inLegs(j) then
          local dx = w[4] - rig.cx
          local yy = w[8] - g
          if abs(dx) > 0.08 * rig.width and yy < R.MIRROR_TOP * h and abs(pw[4] - rig.cx) < abs(dx) * 0.8 then
            -- its lowest joint
            local foot, fy = j, w[8]
            for k = j, ends4[j] do local wk = sk.world[k]; if wk and wk[8] < fy then foot, fy = k, wk[8] end end
            if fy - g < 0.35 * h then cand[#cand + 1] = { j = j, foot = foot, x = w[4], y = w[8], z = w[12], fx = sk.world[foot][4], fz = sk.world[foot][12], size = ends4[j] - j } end
          end
        end
      end
      local function pairOk(a, b)
        return (a.x - rig.cx) * (b.x - rig.cx) < 0 and abs((a.x - rig.cx) + (b.x - rig.cx)) < 0.15 * rig.width
          and abs(a.y - b.y) < 0.12 * h and abs(a.z - b.z) < 0.2 * max(1, rig.length)
          and not (b.j >= a.j and b.j <= ends4[a.j]) and not (a.j >= b.j and a.j <= ends4[b.j])
      end
      local function bestPair(front)
        local best, bs
        for i, a in ipairs(cand) do for k = i + 1, #cand do
          local b = cand[k]
          local f = (a.z + b.z) / 2 >= rig.cz
          if (front == nil or f == front) and pairOk(a, b) then
            local sc = -(a.y + b.y) + 0.01 * (a.size + b.size) -- the lowest pair
            if not bs or sc > bs then best, bs = { a, b }, sc end
          end
        end end
        return best
      end
      local function add(pair)
        for _, c in ipairs(pair or {}) do
          if #legs < want then
            legs[#legs + 1] = { hip = c.j, hipEnd = ends4[c.j], foot = c.foot, n = 3, x = c.fx, z = c.fz, mirror = true,
              hx = c.x, hy = c.y, hz = c.z, len = math.max(0.2, c.y - g) }
          end
        end
        rig.mirror = (rig.mirror or 0) + (pair and 2 or 0)
      end
      -- a found leg without its partner: the mirrored chain across the body at its front / back place
      for _, l in ipairs({ unpack(legs) }) do
        local hasPartner = false
        for _, o in ipairs(legs) do if o ~= l and (o.x - rig.cx) * (l.x - rig.cx) < 0 and abs(o.z - l.z) < 0.25 * max(1, rig.length) then hasPartner = true end end
        if not hasPartner and #legs < want then
          local best, bd
          for _, c in ipairs(cand) do
            if (c.fx - rig.cx) * (l.x - rig.cx) < 0 and not inLegs(c.j) then
              local d = abs((c.fx - rig.cx) + (l.x - rig.cx)) + abs(c.fz - l.z)
              if d < 0.35 * max(rig.width, rig.length) and (not bd or d < bd) then best, bd = c, d end
            end
          end
          if best then add({ best }) end
        end
      end
      haveFront, haveBack = false, false
      for _, l in ipairs(legs) do if l.z >= rig.cz then haveFront = true else haveBack = true end end
      if code == "q" then
        if #legs <= 2 and haveFront ~= haveBack then add(bestPair(not haveFront))
        elseif #legs < 2 then add(bestPair(true)); add(bestPair(false)) end
      elseif code == "b" and #legs < 2 then add(bestPair(nil)) end
    end
  end
  -- FOLLOW r2: each leg's CONTACT point (its low vertices' mean, on the ground) in its foot joint's frame: the gait
  -- keeps that point from sinking under where the idle puts it
  -- (and its toe / heel: the front- and rear-most low points of the leg's own skin, so neither sinks)
  local S = require("src.colosseum.Skeleton")
  local band = g + max(0.15, h * R.BAND)
  for _, l in ipairs(legs) do
    local fw = sk.world[l.foot]
    if fw then
      local inv = S.inverse34(fw)
      local function loc(x, y, z)
        return { inv[1] * x + inv[2] * y + inv[3] * z + inv[4], inv[5] * x + inv[6] * y + inv[7] * z + inv[8],
          inv[9] * x + inv[10] * y + inv[11] * z + inv[12] }
      end
      local c = loc(l.x, g, l.z)
      l.cx, l.cy, l.cz = c[1], c[2], c[3]
      local fi, bi
      for i = 1, n do
        if ys[i] <= band and dj[i] >= l.hip and dj[i] <= l.hipEnd then
          if not fi or zs[i] > zs[fi] then fi = i end
          if not bi or zs[i] < zs[bi] then bi = i end
        end
      end
      l.cpts = { c }
      if fi then l.cpts[#l.cpts + 1] = loc(xs[fi], ys[fi], zs[fi]) end
      if bi and bi ~= fi then l.cpts[#l.cpts + 1] = loc(xs[bi], ys[bi], zs[bi]) end
    end
  end
  -- FOLLOW r3: each leg's own shape in the idle's first frame, relative to its hip (the gait holds the leg to it while
  -- walking: a dancing / bouncing idle no longer moves the feet in step with each other)
  for _, l in ipairs(legs) do
    local hw = sk.world[l.hip]
    local fwj = sk.world[l.foot]
    -- FOLLOW r3: the swing's working length: hip to ankle (the sole stays level, so the ankle carries the stride)
    if hw and fwj then l.alen = (l.foot == l.hip) and (l.len or 1) or max(0.3 * (l.len or 1), hw[8] - fwj[8]) end
    if hw then
      local inv = S.inverse34(hw)
      l.W0 = { unpack(hw) } -- fgait2: the hip itself in that frame (follow/FollowStride's rest leg)
      l.rel = {}
      for k = l.hip + 1, l.hipEnd do
        local w = sk.world[k]
        if w then
          local o = {}
          S.mul34(o, inv, w)
          l.rel[k] = o
        end
      end
    end
  end
  for _, l in ipairs(legs) do
    l.side = (l.x >= rig.cx) and 1 or -1
    l.front = (l.z >= rig.cz) and 1 or -1
  end
  -- front / back and left / right by the legs' own spread
  if #legs >= 3 then
    local mz = 0
    for _, l in ipairs(legs) do mz = mz + l.z end
    mz = mz / #legs
    for _, l in ipairs(legs) do l.front = (l.z >= mz) and 1 or -1 end
  end
  if #legs >= 2 then
    local mx = 0
    for _, l in ipairs(legs) do mx = mx + l.x end
    mx = mx / #legs
    for _, l in ipairs(legs) do l.side = (l.x >= mx) and 1 or -1 end
  end
  table.sort(legs, function(a, b) if a.front ~= b.front then return a.front > b.front end; return a.side < b.side end)
  rig.legs = legs
  -- the spine: root -> the rearmost joint outside the legs; the head: the frontmost upper joint
  local rear, rz, front, fz = nil, math.huge, nil, -math.huge
  for j = 2, #joints do
    local w = sk.world[j]
    if w then
      local inLeg = false
      for _, l in ipairs(legs) do if j >= l.hip and j <= l.hipEnd then inLeg = true; break end end
      if not inLeg then
        if w[12] < rz then rear, rz = j, w[12] end
        if w[8] > g + h * 0.4 and w[12] > fz then front, fz = j, w[12] end
      end
    end
  end
  local tail = {}
  local k = rear
  while k and k > 1 do
    table.insert(tail, 1, k)
    local p = joints[k].parent
    if not p or p <= 0 or p >= k then break end
    k = p
  end
  rig.tail, rig.head = tail, front
  -- FOLLOW r3: ARMS (a biped's free arms swing against its legs): a left / right pair of joints branching off the upper
  -- body (outside the legs), a chain under each, mirrored across the body's middle
  do
    local ends3 = R.subtreeEnds(joints)
    local function inLegs(j) for _, l in ipairs(legs) do if j >= l.hip and j <= l.hipEnd then return true end end; return false end
    local cand = {}
    for j = 2, #joints do
      local w = sk.world[j]
      local p = joints[j].parent
      local pw = p and p > 0 and sk.world[p]
      if w and pw and not inLegs(j) and ends3[j] - j >= 2 then
        local dx = w[4] - rig.cx
        local yy = w[8] - g
        if abs(dx) > 0.15 * rig.width and yy > 0.3 * h and yy < 0.92 * h and abs(pw[4] - rig.cx) < abs(dx) * 0.7 then
          cand[#cand + 1] = { j = j, x = w[4], y = w[8], z = w[12], size = ends3[j] - j }
        end
      end
    end
    local best, bs
    for i, a in ipairs(cand) do for k = i + 1, #cand do
      local b = cand[k]
      if (a.x - rig.cx) * (b.x - rig.cx) < 0 and abs((a.x - rig.cx) + (b.x - rig.cx)) < 0.12 * rig.width
        and abs(a.y - b.y) < 0.1 * h and abs(a.z - b.z) < 0.15 * max(1, rig.length) and a.j ~= b.j
        and not (b.j >= a.j and b.j <= ends3[a.j]) and not (a.j >= b.j and a.j <= ends3[b.j]) then
        local sc = a.size + b.size
        if not bs or sc > bs then best, bs = { a, b }, sc end
      end
    end end
    if best then
      rig.arms = {}
      for _, a in ipairs(best) do rig.arms[#rig.arms + 1] = { joint = a.j, last = ends3[a.j], side = (a.x >= rig.cx) and 1 or -1 } end
    end
  end
  rig.tailLen = (rear and sk.world[rear]) and max(0, rig.cz - sk.world[rear][12]) or 0
  -- FOLLOW r3 (the user's "dragging their butts"): a SITTING idle - the body's own skin (not a leg's, not an arm's)
  -- carries a good share of the ground band: the rump / tail sits on the floor. Each leg's bone length hip -> foot
  -- (its reach when unfolded) goes with it
  do
    local bandS = g + max(0.15, h * R.BAND)
    legs = rig.legs
    local lowN, rumpN, rumpMinZ, rumpMaxZ = 0, 0, math.huge, -math.huge
    local function inLimb(j)
      for _, l in ipairs(legs) do if j >= l.hip and j <= l.hipEnd then return true end end
      for _, a in ipairs(rig.arms or {}) do if j >= a.joint and j <= a.last then return true end end
      return false
    end
    for i = 1, n do
      if ys[i] <= bandS then
        lowN = lowN + 1
        if not inLimb(dj[i]) then rumpN = rumpN + 1; rumpMinZ, rumpMaxZ = min(rumpMinZ, zs[i]), max(rumpMaxZ, zs[i]) end
      end
    end
    rig.lowN, rig.rumpN = lowN, rumpN
    rig.sitShare = lowN > 0 and rumpN / lowN or 0
    rig.sitting = #legs >= 2 and lowN > 0 and rig.sitShare >= R.SIT_SHARE
    if rig.sitting then rig.rumpZ = (rumpMinZ + rumpMaxZ) / 2 end
    -- follow6: the body's low PROFILE (not a limb's skin): the lowest point per slice along z, over the ground - a body
    -- that tips to stand (FollowGait REAR_SIT / STUB_SIT) is raised so its front end does not dip through the floor
    do
      local z0, z1 = math.huge, -math.huge
      for i = 1, n do if ys[i] <= g + 0.45 * h and not inLimb(dj[i]) then z0, z1 = min(z0, zs[i]), max(z1, zs[i]) end end
      if z1 > z0 then
        local NB, bins = 16, {}
        for i = 1, n do
          if ys[i] <= g + 0.45 * h and not inLimb(dj[i]) then
            local b = min(NB, 1 + math.floor((zs[i] - z0) / (z1 - z0) * NB))
            local c = bins[b]
            if not c or ys[i] < c[2] + g then bins[b] = { zs[i], ys[i] - g } end
          end
        end
        rig.lowProfile = {}
        for b = 1, NB do if bins[b] then rig.lowProfile[#rig.lowProfile + 1] = bins[b] end end
      end
    end
    for _, l in ipairs(legs) do
      local chain, k = 0, l.foot
      while k and k > l.hip do
        local p = joints[k].parent
        local a, b = sk.world[k], p and sk.world[p]
        if not b then break end
        chain = chain + sqrt((a[4] - b[4]) ^ 2 + (a[8] - b[8]) ^ 2 + (a[12] - b[12]) ^ 2)
        k = p
      end
      l.chain = chain
      local hw, fw = sk.world[l.hip], sk.world[l.foot]
      if hw and fw then l.fy = fw[8]; l.rr = sqrt((fw[4] - hw[4]) ^ 2 + (fw[8] - hw[8]) ^ 2 + (fw[12] - hw[12]) ^ 2) end -- the foot joint's height, hip -> foot now
    end
  end
  local ends = R.subtreeEnds(joints)
  rig.ends = ends
  rig.dex = dex -- fgait2: FollowStride.SPECIES
  rig.parents = {}
  for j = 1, #joints do rig.parents[j] = joints[j].parent end
  return rig
end

return R
