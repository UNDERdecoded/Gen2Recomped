-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-MINE-7 (cpmine7): THE ESCAPE - the short playable cart ride out of the collapsing Heartvein (USER
-- 2026-12-26 choice: "Short playable cart ride" that can't be failed, inside the collapse cutscene; quests/i9.lua relight).
-- p.mineCart() (script api): warp to plus:i9_escape, Wes + Rui in the empty cart (es_cart), CAIRN in his laden cart ahead
-- (es_cart_c + es_cairn), the cart runs the drift's centre line (mine/MineShapes paths[1], smoothed) with a chase camera;
-- the player LEANS left / right (the field's own readMove: keys, pad, the touch stick) between the twin tracks; falling rock
-- (es_rock*) drops onto one track ahead - a hit only shakes the cart and slows it for a moment. UNFAILABLE: there is no fail
-- state, the speed never drops below MIN_SPEED and the ride always ends at the portal (a hard time cap backs that up).
-- Pure where it can be (M.build / M.sample / M.simulate take plain numbers; tests/colosseum_cpmine7_test drives them).
local M = {}
M.ROOM = "plus:i9_escape"
M.SPEED, M.MIN_SPEED, M.ACCEL = 135, 70, 60   -- u/s; a hit cuts the speed to HIT_SLOW x, it climbs back at ACCEL u/s^2
M.HIT_SLOW = 0.55
M.LANE = 11                                     -- the twin tracks' offset from the centre line (u)
M.LEAN_RATE = 4.0                               -- lanes per second the cart can shift
M.ROCKS = 7                                     -- es_rock1..7
M.ROCK_AT = { 0.14, 0.25, 0.37, 0.49, 0.6, 0.72, 0.83 } -- each rock's place on the line (fraction of its length)
M.ROCK_LANE = { 1, -1, 1, 1, -1, -1, 1 }        -- the track it lands on (+1 = the right-hand track)
M.ROCK_SEEN, M.ROCK_LAND = 260, 70              -- it starts falling this far ahead, lands this far ahead
M.HIT_R = 9                                     -- |cart offset - rock offset| under this = a hit
M.CAIRN_GAP = 80                                -- his cart's lead; he pulls away over the last stretch
M.CAP_SECS = 45                                 -- hard cap: the ride ends here whatever happened
M.RIGHT = 1                                     -- the sign that makes the right key lean to the screen's right
M.stats = { rides = 0, frames = 0, hits = 0, dodged = 0, err = nil, lastSecs = 0, capped = 0 }

local sqrt, max, min, atan2, deg = math.sqrt, math.max, math.min, math.atan2 or math.atan, math.deg

-- the polyline (Catmull-Rom smoothed, `sub` points per span) with cumulative lengths
function M.build(pts, sub)
  sub = sub or 6
  local out = {}
  local n = #pts
  local function P(i) return pts[max(1, min(n, i))] end
  for i = 1, n - 1 do
    local p0, p1, p2, p3 = P(i - 1), P(i), P(i + 1), P(i + 2)
    for k = 0, sub - 1 do
      local t = k / sub
      local t2, t3 = t * t, t * t * t
      local function cr(a, b, c, d) return 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3) end
      out[#out + 1] = { cr(p0[1], p1[1], p2[1], p3[1]), cr(p0[2], p1[2], p2[2], p3[2]) }
    end
  end
  out[#out + 1] = { pts[n][1], pts[n][2] }
  local L = 0
  out[1].s = 0
  for i = 2, #out do
    local dx, dz = out[i][1] - out[i - 1][1], out[i][2] - out[i - 1][2]
    L = L + sqrt(dx * dx + dz * dz)
    out[i].s = L
  end
  return { pts = out, len = L }
end

-- a point at distance s: x, z, unit direction dx, dz
function M.sample(path, s)
  local P = path.pts
  s = max(0, min(path.len, s))
  local lo, hi = 1, #P
  while hi - lo > 1 do local mid = math.floor((lo + hi) / 2); if P[mid].s <= s then lo = mid else hi = mid end end
  local a, b = P[lo], P[hi]
  local seg = b.s - a.s
  local t = seg > 0 and (s - a.s) / seg or 0
  local dx, dz = b[1] - a[1], b[2] - a[2]
  local d = sqrt(dx * dx + dz * dz)
  if d < 1e-6 then dx, dz, d = 0, 1, 1 end
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, dx / d, dz / d
end

-- the right-hand side of a direction (x, z ground plane)
function M.right(dx, dz) return -dz * M.RIGHT, dx * M.RIGHT end

-- one ride's state machine (pure): st = M.newRide(path); M.step(st, dt, lean) until st.done
function M.newRide(path)
  local rocks = {}
  for i = 1, M.ROCKS do rocks[i] = { s = path.len * M.ROCK_AT[i], lane = M.ROCK_LANE[i], passed = false, hit = false } end
  return { path = path, s = 0, speed = M.SPEED * 0.6, lane = 0, t = 0, hits = 0, dodged = 0, rocks = rocks, done = false, events = {} }
end

function M.step(st, dt, lean)
  if st.done then return st end
  dt = min(dt or 0, 0.1)
  st.t = st.t + dt
  lean = max(-1, min(1, tonumber(lean) or 0))
  local want = lean > 0.3 and 1 or (lean < -0.3 and -1 or st.lane)
  if want > st.lane then st.lane = min(want, st.lane + M.LEAN_RATE * dt) elseif want < st.lane then st.lane = max(want, st.lane - M.LEAN_RATE * dt) end
  st.speed = min(M.SPEED, st.speed + M.ACCEL * dt)
  local s0 = st.s
  st.s = min(st.path.len, st.s + max(M.MIN_SPEED, st.speed) * dt)
  for i, r in ipairs(st.rocks) do
    if not r.passed and s0 < r.s and st.s >= r.s then
      r.passed = true
      if math.abs(st.lane * M.LANE - r.lane * M.LANE) < M.HIT_R then
        r.hit = true; st.hits = st.hits + 1; st.speed = max(M.MIN_SPEED, st.speed * M.HIT_SLOW); st.events[#st.events + 1] = { "hit", i }
      else
        st.dodged = st.dodged + 1; st.events[#st.events + 1] = { "dodge", i }
      end
    end
  end
  if st.s >= st.path.len or st.t >= M.CAP_SECS then st.done = true; st.capped = st.s < st.path.len end
  return st
end

-- a whole ride with a lean function (tests): returns the final state; never more than CAP_SECS / dt steps
function M.simulate(path, leanFn, dt)
  dt = dt or (1 / 60)
  local st = M.newRide(path)
  local guard = math.ceil(M.CAP_SECS / dt) + 10
  for i = 1, guard do
    M.step(st, dt, leanFn and leanFn(st, i) or 0)
    if st.done then break end
  end
  return st
end

-- the line of the escape room (MineShapes paths[1])
function M.roomPath()
  local ok, MS = pcall(require, "src.colosseum.plus.mine.MineShapes")
  local sp = ok and MS and MS[M.ROOM]
  local pts = sp and sp.cave and sp.cave.paths and sp.cave.paths[1] and sp.cave.paths[1].pts
  if not pts then return nil end
  return M.build(pts, 6)
end

-- ---- the field side ---------------------------------------------------------------------------------------------------
local function sess() local ok, B = pcall(require, "src.colosseum.plus.PlusBoot"); return ok and B.active or nil end
local function field() local s = sess(); local ok, f = pcall(function() return s.field:field() end); return ok and f or nil end
local function actor(f, id)
  for _, a in ipairs(f and f.npcs or {}) do
    local pid = (a.plus and a.plus.id) or a.plusId
    if pid == id then return a end
  end
end
local function floorY(f, x, z)
  local c = f and f.coll
  if c and c.floorAt then local ok, y = pcall(c.floorAt, c, x, z, 120, 400); if ok and y then return y end end
  return 0
end
local function place(a, x, y, z, face)
  if not a then return end
  a.x, a.y, a.z = x, y, z
  if face then a.facing = face; a.f = face end
  a.merged = nil
end

-- the ride itself (p = a script api, inside a locked script thread); returns hits, dodged
function M.ride(p)
  M.stats.rides = M.stats.rides + 1
  local path = M.roomPath()
  if not path then M.stats.err = "no path"; return nil end
  local f = field()
  if not (f and f.rec and f.rec.name == M.ROOM) then M.stats.err = "not in " .. M.ROOM; return nil end
  local cut = f.scripts and f.scripts.cut
  local follow0 = cut and cut.follow
  if cut then cut.follow = false end
  -- cpmine8: RUI rides too - her field model is made if the room has none yet and shown for the ride (the + rooms show her
  -- by the story flag like the disc rooms do: FieldCutscene.partnerShown; the escape room is entered by warp mid-scene)
  local partnerOn0 = f.partnerOn -- cpmine8
  if cut and cut.partner then pcall(cut.partner, cut, true); f.partnerOn = true end -- cpmine8
  if f.partner then f.partner.hidden = nil; pcall(f.partner.setRole, f.partner, "idle") end -- cpmine8
  M.stats.rui = f.partner ~= nil -- cpmine8
  local cart, cartC, cairn = actor(f, "es_cart"), actor(f, "es_cart_c"), actor(f, "es_cairn")
  local rockA = {}
  for i = 1, M.ROCKS do rockA[i] = actor(f, "es_rock" .. i) end
  local st = M.newRide(path)
  if p.sceneBars then p.sceneBars(true) end
  if p.sceneTitle then pcall(p.sceneTitle, "i9.ride_hint", 3.0) end
  local camE, camA
  local hint = 0
  for frame = 1, math.ceil(M.CAP_SECS * 240) do
    f = field()
    if not (f and f.rec and f.rec.name == M.ROOM) then break end
    local dt = (love and love.timer and love.timer.getDelta and love.timer.getDelta()) or (1 / 60)
    local lean = 0
    if f.readMove then local ok, ix = pcall(f.readMove, f); if ok and tonumber(ix) then lean = ix end end
    local nev = #st.events
    M.step(st, dt, lean)
    M.stats.frames = M.stats.frames + 1
    for e = nev + 1, #st.events do
      local ev = st.events[e]
      if ev[1] == "hit" then
        M.stats.hits = M.stats.hits + 1
        if p.sceneShake then p.sceneShake(1.4, 0.5) end
        if p.sound then pcall(p.sound, 0x3F) end
      else
        M.stats.dodged = M.stats.dodged + 1
        if p.sound then pcall(p.sound, 0x41) end
      end
    end
    -- the cart, Wes and Rui in it
    local x, z, dx, dz = M.sample(path, st.s)
    local rx, rz = M.right(dx, dz)
    local off = st.lane * M.LANE
    local cx, cz = x + rx * off, z + rz * off
    local y = floorY(f, cx, cz)
    local face = deg(atan2(dx, dz))
    local bob = math.sin(st.t * 17) * 0.5
    place(cart, cx, y + bob * 0.4, cz, face)
    local pl = f.player
    -- side by side in the cart (m7c: Rui 5 u straight behind Wes was hidden by him from the chase camera)
    if pl then pl.x, pl.z, pl.y, pl.facing = cx + dx * 2 - rx * 3.5, cz + dz * 2 - rz * 3.5, y + 6 + bob, face end
    if f.partner then place(f.partner, cx - dx * 2 + rx * 3.5, y + 6 + bob, cz - dz * 2 + rz * 3.5, face) end
    -- CAIRN ahead (pulling away over the last stretch)
    local sc = st.s + M.CAIRN_GAP + max(0, st.s - path.len * 0.8) * 1.6
    local qx, qz, qdx, qdz = M.sample(path, sc)
    local qy = floorY(f, qx, qz)
    local qf = deg(atan2(qdx, qdz))
    if sc >= path.len then qy = qy - 400 end -- (m7d: out through the portal - gone, not parked where Wes's cart runs into it)
    place(cartC, qx, qy, qz, qf)
    place(cairn, qx, qy + 6, qz, qf)
    -- the rock: falls across its track as the cart comes up, then lies where it fell
    for i, r in ipairs(st.rocks) do
      local a = rockA[i]
      if a then
        local ahead = r.s - st.s
        if ahead < M.ROCK_SEEN and ahead > -200 then
          local bx, bz, bdx, bdz = M.sample(path, r.s)
          local brx, brz = M.right(bdx, bdz)
          local ox, oz = bx + brx * r.lane * M.LANE, bz + brz * r.lane * M.LANE
          local gy = floorY(f, ox, oz)
          local k = max(0, min(1, (M.ROCK_SEEN - ahead) / (M.ROCK_SEEN - M.ROCK_LAND)))
          place(a, ox, gy + (1 - k * k) * 90, oz, nil)
        end
      end
    end
    -- the chase camera: behind and above, looking down the line (smoothed through the bends)
    local ax, az = M.sample(path, st.s + 70)
    local ex, ez = x - dx * 62, z - dz * 62
    local tE = { ex, y + 34, ez }
    local tA = { ax, y + 10, az }
    if not camE then camE, camA = tE, tA else
      local k = min(1, dt * 6)
      for j = 1, 3 do camE[j] = camE[j] + (tE[j] - camE[j]) * k; camA[j] = camA[j] + (tA[j] - camA[j]) * k end
    end
    if p.sceneCam then p.sceneCam({ eye = { camE[1], camE[2], camE[3] }, at = { camA[1], camA[2], camA[3] }, secs = 0, raw = true }) end
    if st.done then break end
    hint = hint + dt
    p.wait(0)
  end
  M.stats.lastSecs = st.t
  if st.capped then M.stats.capped = M.stats.capped + 1 end
  if cut then cut.follow = follow0 end
  if f then f.partnerOn = partnerOn0 end -- cpmine8
  return st.hits, st.dodged
end

-- p.mineCart(): the warp in, the ride, the fade out (the caller warps on); false when the ride could not run (the caller
-- falls back to its text beat)
function M.script(p, runner, th)
  function p.mineCart()
    if not (p.warp and p.sceneCam) then return false end
    p.warp(M.ROOM, 1)
    if p.fade then p.fade("in", 0.5) end
    local ok, hits, dodged = pcall(M.ride, p)
    if not ok then M.stats.err = tostring(hits); hits = nil end
    if p.fade then p.fade("out", 0.6) end
    if p.sceneEnd then p.sceneEnd(0) end
    if p.sceneBars then p.sceneBars(false) end
    if hits == nil then return false end
    return true, hits, dodged
  end
end

return M
