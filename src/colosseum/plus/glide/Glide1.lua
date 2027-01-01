-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- GLIDER-1 (tag "-- glide1"; the request and the numbers: plus/glide/GlideData1): WES GLIDES.
--
-- CONTROLS: the jump button again in the air (J, A and its keys, the touch A / GLIDE button) opens the glider of GlideData1.current;
--   again = it closes and he drops; again = it opens, while there is stamina. The stick steers (the way it points, by the camera).
-- STATE: the glide lives in WesJump's own jump record (WesJump.st.glide), so all that asks "is he in a jump?" keeps its answer:
--   open (0.35 s, the wings swing out) > air > fold (stamina out, a wall, closed) > drop > land; from the air > flare > run (steps).
--   A drop ends in WesJump's own landing. Each step moves him from where he IS (the storm's push counts).
-- HE NEVER CLIMBS: only what is left of the jump's own rise; then vy <= 0 always.
-- WHERE (M.place): the roads, and rooms open to the sky where he can jump. Never on the sea / its bed, under a bore's roof, in a scene
--   or battle (canJump's own rules hold the take-off; M.busy brings him down).
-- WALLS (M.free): the road's own push-outs at his height (circles have no top: gates, blocks and rocks stop him at any height; water,
--   lava, the land's edge too), people, shut HM obstacles, the road's end gates, land higher than his feet. Off the roads the ground
--   under him must be ground he could walk (a pit or a gap a puzzle guards stays shut).
-- NO TRAP: a landing on a slope too steep to stand on slides down; one in a hole with no way out puts him back at the take-off.

local D = require("src.colosseum.plus.glide.GlideData1")
local M = { OFF = false }
M.D = D
M.OPEN_T, M.FOLD_T, M.RUN_T, M.FLARE_T = 0.35, 0.30, 0.42, 0.45
M.REFILL = 1.6       -- s on the ground from empty to full
M.MIN_FRAC = 0.06    -- no opening under this much stamina
M.MIN_H = 5          -- u over the ground to open it
M.CAM_BACK = 0.38    -- the camera's pull-back
M.G = 420            -- u/s2 while it is shut
M.PIT = 36           -- off the roads: ground deeper than this under the take-off is not flown over
M.TRAP_CELLS, M.TRAP_STEP = 110, 16
M.frac = 1
M.stats = { opens = 0, closes = 0, stamina = 0, walls = 0, lands = 0, drops = 0, refused = 0, rescues = 0, slides = 0, busy = 0 }
local sin, cos, rad, deg, sqrt, abs, max, min, exp, pi = math.sin, math.cos, math.rad, math.deg, math.sqrt, math.abs, math.max, math.min, math.exp, math.pi
local function WJ() return require("src.colosseum.plus.jump.WesJump") end
local function Phys() return require("src.colosseum.plus.jump.JumpPhys") end
local function Pose() return require("src.colosseum.plus.jump.JumpPose") end
local function Look() return require("src.colosseum.plus.glide.GlideLook1") end
local function ease(u) u = max(0, min(1, u)); return u * u * (3 - 2 * u) end
local function diff(a, b) local d = (b - a) % 360; if d > 180 then d = d - 360 end; return d end
M.ease = ease
local function note(s) M.last = s; pcall(function() require("src.core.Logger").info("colosseum+ glide %s", s) end) end
local function pack(name) local m = package.loaded[name]; return type(m) == "table" and m or nil end
function M.gliding() local w = pack("src.colosseum.plus.jump.WesJump"); return w and w.st and w.st.glide or nil end
-- high over the ground (nothing on it meets him): the wild POKeMON and the roads' wild rolls ask
function M.high(f) local g = M.gliding(); return g ~= nil and g.f == f and (g.above or 0) > 12 end

-- ---- where ---------------------------------------------------------------------------------------------------------------------
local function road(f) local R = pack("src.colosseum.plus.road.RoadPatch"); local st = R and R.state; return st and st.f == f and st.isSegment and st or nil, R end
function M.roofed(st, x, z, y, fy) -- under a bore's roof (or level with it: the hill over it is only drawn)
  local list = st and st.seg and st.seg.bores11
  local B = list and pack("src.colosseum.plus.road.RoadBore11")
  if not (B and st.frame) then return false end
  local lx, lz = st.frame:toLocal(x, z)
  for _, b in ipairs(list) do
    if b.r0 and abs(lz - b.z) < 700 then
      local s = B.under(b, b.rx0 or st.seg.roadX(b.z), lx, lz, 6)
      if s and (not fy or y - fy > B.ceil(b, s) - 34) then return true end
    end
  end
  return false
end
function M.place(f) -- -> "road" | "walk" | nil, why
  local st = road(f)
  if st then
    if st.seg and (st.seg.sea or st.seg.seabed) then return nil, "sea" end
    return "road"
  end
  local def = f and f.rec and f.rec.plusRoom
  if def and def.openAir and not def.underwater then return "walk" end
  local ok, out = pcall(function() return require("src.colosseum.plus.hm.HmFly").outdoors(f.rec) end)
  if ok and out then return "walk" end
  return nil, "roof"
end
function M.busy(session, f)
  if f.battle then return "battle" end
  if f.events and f.events.phase then return "fade" end
  local SC = pack("src.colosseum.plus.scene.SceneCam"); if SC and SC.holds and SC.holds(f) then return "scene" end
  local ev = f.events
  if (ev and (ev.box or ev.choiceBox)) or (session and session.runner and session.runner.busy and session.runner:busy()) then return "talk" end -- (before the next: a message holds him like a scene does)
  local cut = f.scripts and f.scripts.cut; if cut and cut.drivesPlayer and cut:drivesPlayer(true) then return "scene" end
  return nil
end

-- the floor at / under his feet -> y, record
local function floorAt(g, x, z, y, up)
  local ok, fy, ft = pcall(g.coll.floorAt, g.coll, x, z, y, up or 0)
  if ok and fy then return fy, ft end
  return nil
end
local function wet(g, ft) return g.mode == "road" and ft and (ft.kind == 5 or ft.kind == 6 or ft.kind == 11) end
-- may the body (feet at y) be at (x, z)? -> true | false, why
function M.free(g, x, z, y)
  local c = g.coll
  local okP, px, pz = pcall(c.pushWalls, c, x, y, z, g.r, g.h)
  if not okP or abs(px - x) > 0.05 or abs(pz - z) > 0.05 then return false, "wall" end
  for _, n in ipairs(g.cyls or {}) do if (x - n[1]) ^ 2 + (z - n[2]) ^ 2 < (n[3] + g.r) ^ 2 then return false, "person" end end
  local fy, ft = floorAt(g, x, z, y + 0.5, 2)
  if not fy then return false, "no ground" end
  if fy > y + 2.5 then return false, "land" end
  if wet(g, ft) then return false, "water" end
  if g.mode == "road" then
    local st, R = road(g.f)
    if st then
      if R.gateAt(st, x, z) then return false, "gate" end
      if M.roofed(st, x, z, y, fy) then return false, "roof" end
    end
  else -- the walking rules under him (JumpPhys' walk mode), and no pit
    if fy < g.y0 - M.PIT then return false, "pit" end
    if ft and ft.ny and ft.ny < 0.5 then return false, "steep" end
    local gy = floorAt(g, x, z, g.gy, 5)
    if not gy or abs(gy - g.gy) > 5.5 then return false, "gap" end
    local ok2, qx, qz = pcall(c.pushWalls, c, x, gy, z, g.r, g.h)
    if not ok2 or abs(qx - x) > 0.3 or abs(qz - z) > 0.3 then return false, "wall" end
  end
  return true, nil, fy
end

-- ---- open / close -----------------------------------------------------------------------------------------------------------------
local function store(s) return s and s.store end
local function say(s, text) M.msg = { text = text, t = 2.2 } end
function M.wants(session) -- would the jump button do something for the glider now?
  if M.OFF then return false end
  local w = WJ()
  if w.st and w.st.glide then return w.st.glide.phase ~= "run" and w.st.glide.phase ~= "slide" end
  if not ((w.st and w.st.phase == "air") or w.fall) then return false end
  return D.current(store(session)) ~= nil
end
function M.press(session, how)
  if not M.wants(session) then return false end
  local w = WJ()
  local f = session.field and session.field:field()
  if not (f and f.player) then return false end
  local g = w.st and w.st.glide
  if g then
    if g.t < 0.18 and g.phase == "open" then return true end -- (a double press)
    if g.phase == "open" or g.phase == "air" then M.fold(g, "closed"); M.stats.closes = M.stats.closes + 1
    elseif (g.phase == "fold" or g.phase == "drop") and M.frac > M.MIN_FRAC and (g.above or 0) > M.MIN_H and not g.down then g.phase, g.t = "open", 0; M.sound("open"); M.stats.opens = M.stats.opens + 1 end
    return true
  end
  return M.open(session, f, how)
end
function M.open(session, f, how)
  local w, p, v = WJ(), f.player, D.current(store(session))
  local mode, why = M.place(f)
  if not mode then M.stats.refused = M.stats.refused + 1; M.refusal = why; say(session, "NO ROOM FOR THE GLIDER HERE"); return true end
  if M.frac <= M.MIN_FRAC then M.stats.refused = M.stats.refused + 1; M.refusal = "tired"; say(session, "CATCH YOUR BREATH ON THE GROUND FIRST"); return true end
  local st, vx, vz, vy = w.st, 0, 0, 0
  local had = st ~= nil
  if st then vx, vz, vy = Phys().velAt(st.fly or st.plan, st.t) else vy = w.fall.vy or 0 end
  local x0, y0, z0 = p.x, p.y, p.z
  if st then x0, y0, z0 = st.x0, st.y0, st.z0 elseif w.fall then y0 = w.fall.from end
  local g = { f = f, session = session, rec = f.rec, v = v, coll = f.coll, r = p.radius or 4, h = p.height or 17, mode = mode, phase = "open", t = 0, spread = 0,
    yaw = p.facing or 0, bank = 0, vy = vy, speed = sqrt(vx * vx + vz * vz), y0 = y0, cyls = w.cylinders(f), cylT = 0, cam = 1, back = 0, air = 0,
    from = { p.x, p.y, p.z }, top = p.y, dist = 0, sway = 0, still = 0 }
  if g.speed > 20 then g.yaw = deg(math.atan2(vx, vz)) end
  g.gy = floorAt(g, p.x, p.z, st and mode == "walk" and p.y or p.y + 0.5, 2) or y0
  local ok, blocked = M.free(g, p.x, p.z, p.y)
  if not ok then M.stats.refused = M.stats.refused + 1; M.refusal = blocked; say(session, "NO ROOM FOR THE GLIDER HERE"); return true end
  if p.y - g.gy < M.MIN_H then return true end
  g.safe = { x0, y0, z0 }
  if not st then -- from a fall off an edge: a jump record of its own
    st = { f = f, session = session, phase = "air", t = 0, x0 = x0, y0 = y0, z0 = z0, facing = g.yaw, H = Pose().heightOf(p) or g.h, how = how, auto = w.fall.auto or { 0, 0, 0, false },
      camY = (f.camTarget and f.camTarget[2]) or p.y + 9, comp = w.freezeCompanions(f), area = true }
    st.plan = Phys().hopPlan({ x = x0, y = y0, z = z0 }, "glide")
    w.fall, w.st = nil, st
  end
  if not had then -- (they stand on the ground, not at his height)
    for _, k in ipairs({ "fo", "pa" }) do local q = st.comp and st.comp[k]; local cy = q and floorAt(g, q.x, q.z, y0 + 0.5, 0); if cy then q.y = cy end end
  end
  st.phase, st.glide = "glide", g
  f.autoMove = st.auto
  M.stats.opens = M.stats.opens + 1
  M.sound("open")
  Look().begin(g)
  note(("opened %s at %.0f,%.0f,%.0f (%.0f over the ground, %s) [%s]"):format(v.name, p.x, p.y, p.z, p.y - g.gy, mode, tostring(how)))
  return true
end
function M.fold(g, why)
  if g.phase == "fold" or g.phase == "drop" then return end
  g.phase, g.t, g.why = "fold", 0, why
  note(("folded (%s) after %.2f s, %.0f u, %.0f down"):format(why, g.air, g.dist, g.top - g.f.player.y))
  M.sound("fold")
end

-- ---- one frame -----------------------------------------------------------------------------------------------------------------------
-- pure: the vertical speed's next value (never up once the jump's own rise is spent)
function M.nextVy(vy, sink, dt, open)
  if vy > -sink then vy = max(open and -sink or -1e9, vy - (vy > 0 and Phys().G or 200) * dt)
  elseif open then vy = vy + (-sink - vy) * (1 - exp(-dt * 7)) end
  return vy
end
-- move him along g.yaw; slides round what stops him -> moved (u)
local TRY = { 0, 18, -18, 36, -36, 58, -58, 82, -82 }
function M.move(g, p, d)
  local n, went = max(1, math.ceil(d / (g.r * 0.5))), 0
  g.hit, g.scrape = nil, false
  for _ = 1, n do
    local s, ok = d / n, false
    for i, a in ipairs(TRY) do
      local h = rad(g.yaw + a * (g.side or 1))
      local k = i == 1 and s or s * max(0.45, cos(rad(a)))
      local x, z = p.x + sin(h) * k, p.z + cos(h) * k
      local fr, why = M.free(g, x, z, p.y)
      if i == 1 and not fr then g.hit = why end
      if fr then
        p.x, p.z, went, ok = x, z, went + k, true
        if i > 1 and i <= 5 then g.yaw = g.yaw + a * (g.side or 1) * 0.08 end -- (a glancing touch turns him along it; head on he stops, and the wing folds)
        if i > 5 then g.scrape = true end
        if i > 1 and a < 0 then g.side = -(g.side or 1) end
        if g.mode == "walk" then g.gy = floorAt(g, x, z, g.gy, 5) or g.gy end
        break
      end
    end
    if not ok then break end
  end
  if g.hit then M.stats.walls = M.stats.walls + 1; M.hitWhy = g.hit end
  return went
end

function M.step(w, st, dt)
  local g, f, p = st.glide, st.f, st.f.player
  local v = g.v
  g.t, g.air = g.t + dt, g.air + dt
  M.stepAt = w.now()
  if f.autoMove ~= st.auto then f.autoMove = st.auto end
  if st.session and st.session.field then st.session.field.armedDoors = false end
  w.holdCompanions(st.comp)
  if p.setRole then p:setRole("idle") end
  local b = M.busy(g.session, f)
  if b and g.phase ~= "run" then
    M.stats.busy = M.stats.busy + 1
    if b ~= "talk" then return M.putDown(w, st) end -- (a scene / a battle: he stands on the ground at once)
    g.down = true; M.fold(g, b); g.vy = min(g.vy, -260)
  end
  if g.phase == "slide" then return M.slide(w, st, dt) end
  if g.phase == "run" then return M.run(w, st, dt) end
  g.cylT = g.cylT + dt; if g.cylT > 0.3 then g.cylT = 0; g.cyls = w.cylinders(f) end
  local open = g.phase == "open" or g.phase == "air"
  -- the wing
  if g.phase == "open" then g.spread = min(1, g.spread + dt / M.OPEN_T); if g.spread >= 1 then g.phase, g.t = "air", 0 end
  elseif not open then g.spread = max(0, g.spread - dt / M.FOLD_T); if g.phase == "fold" and g.spread <= 0 then g.phase = "drop" end end
  -- stamina
  if open then
    M.frac = max(0, M.frac - dt / v.secs)
    if M.frac <= 0 then M.stats.stamina = M.stats.stamina + 1; M.fold(g, "stamina"); open = false end
  end
  -- steer
  local hx, hz = w.stickVec(f)
  local want = 0
  if hx then
    local d = diff(g.yaw, deg(math.atan2(hx, hz)))
    want = max(-1, min(1, d / 35))
    local turn = v.turn * (open and 1 or 0.45) * dt
    g.yaw = g.yaw + max(-turn, min(turn, d))
  end
  g.bank = g.bank + ((open and want or 0) - g.bank) * (1 - exp(-dt * 6))
  g.turning = want
  -- speed, height
  g.speed = g.speed + ((open and v.speed or min(g.speed, 60)) - g.speed) * (1 - exp(-dt * (open and 2.6 or 1.4)))
  local sink = v.sink * (1 + 0.22 * abs(g.bank))
  g.vy = open and M.nextVy(g.vy, sink, dt, true) or max(-420, g.vy - M.G * dt)
  local yPrev = p.y
  local went = M.move(g, p, g.speed * dt * (g.flare and 0.8 or 1))
  g.dist = g.dist + went
  g.still = (open and went < g.speed * dt * 0.25) and g.still + dt or 0
  g.scraped = (open and g.scrape) and (g.scraped or 0) + dt or max(0, (g.scraped or 0) - dt) -- (round a post: a moment; along a wall he flies at: too long)
  if g.still > 0.22 or g.scraped > 0.8 then g.speed = 0; M.fold(g, "wall"); open = false end
  p.y = p.y + g.vy * dt
  if p.y > g.top then g.top = p.y end
  local fy, ft = floorAt(g, p.x, p.z, max(yPrev, p.y) + 0.01, 2)
  if not fy then -- (no ground under him: never let him fall out of the world)
    note("no ground under him"); return M.rescue(w, st, "lost")
  end
  g.above, g.floor = p.y - fy, fy
  -- the flare: the nose up, the feet forward, in the last of the way down
  g.flare = open and g.vy <= 0 and g.above < sink * M.FLARE_T + 1 or nil
  g.flareK = (g.flareK or 0) + ((g.flare and 1 or 0) - (g.flareK or 0)) * (1 - exp(-dt * 9))
  p.facing, st.facing = g.yaw, g.yaw
  if p.y <= fy then p.y = fy; return M.touch(w, st, fy, ft) end
  Look().pose(g, p, dt)
  M.camera(g, st, dt, p.y)
end

function M.camera(g, st, dt, y)
  local f = g.f
  local k = (g.phase == "open" or g.phase == "air") and 1 or 0
  g.back = g.back + (k - g.back) * (1 - exp(-dt * 1.8))
  local c = 1 + M.CAM_BACK * ease(g.back)
  c = g.cam + (c - g.cam) * (1 - exp(-dt * 7))
  if f.camDist then f.camDist = f.camDist * c / g.cam; g.cam = c end
  if f.camTarget then st.camY = st.camY + ((y + 9) - st.camY) * (1 - exp(-dt * 6)); f.camTarget[2] = st.camY end
end

-- ---- down ---------------------------------------------------------------------------------------------------------------------------
function M.touch(w, st, fy, ft)
  local g, p = st.glide, st.f.player
  g.land, g.floor = { p.x, fy, p.z }, nil
  note(("down at %.0f,%.0f,%.0f: %.0f u in %.2f s, %.0f lower, stamina %.2f (%s)"):format(p.x, fy, p.z, g.dist, g.air, g.top - fy, M.frac, g.phase))
  M.result = { v = g.v.v, dist = g.dist, t = g.air, down = g.top - fy, frac = M.frac, phase = g.phase, why = g.why, hit = M.hitWhy }
  if ft and ft.ny and ft.ny < 0.5 then g.phase, g.t = "slide", 0; M.stats.slides = M.stats.slides + 1; return end
  if M.trapped(g, p.x, fy, p.z) then return M.rescue(w, st, "trapped") end
  M.stats.lands = M.stats.lands + 1
  M.companions(w, st, g.land)
  if g.phase == "fold" or g.phase == "drop" then -- a drop: the jump's own landing
    M.stats.drops = M.stats.drops + 1
    local fall = max(0, g.from[2] - fy)
    M.cleanup(g)
    st.glide = nil
    st.phase, st.t, st.landAt, st.landT, st.pose, st.lean = "land", 0, g.land, w.LAND_T * (fall > 40 and 1.5 or 1), { "fall", "fall", 0, "land", 0.4 }, 0
    w.puff(p.x, fy, p.z, min(1.4, 0.6 + fall / 60)); w.thump(min(1, 0.6 + fall / 80))
    w.stats.landed = w.stats.landed + 1
    return
  end
  w.puff(p.x, fy, p.z, 0.5); w.thump(0.35)
  g.phase, g.t, g.v0 = "run", 0, min(g.speed, 95)
end
-- the running steps out of a landing (the field's own walking rules)
function M.run(w, st, dt)
  local g, f, p = st.glide, st.f, st.f.player
  local u = min(1, g.t / M.RUN_T)
  local s = g.v0 * (1 - 0.75 * u) * dt
  local h = rad(g.yaw)
  local mx, mz = sin(h) * s / 2, cos(h) * s / 2
  for _ = 1, 2 do local ok, r = pcall(f.tryMove, f, mx, mz); if not (ok and r) then g.v0 = g.v0 * 0.5 end end
  if p.setRole then p:setRole("run") end
  g.spread = max(0, 1 - g.t / M.FOLD_T)
  g.flareK = (g.flareK or 0) * exp(-dt * 12); g.bank = g.bank * exp(-dt * 10)
  Look().pose(g, p, dt, 1 - ease(u / 0.6))
  M.camera(g, st, dt, p.y)
  if u >= 1 then M.finish(w, st) end
end
function M.finish(w, st)
  local g, f, p = st.glide, st.f, st.f.player
  M.cleanup(g)
  if f.autoMove == st.auto then f.autoMove = nil end
  w.st = nil
  w.tail = nil
  pcall(Pose().smooth, p, false); pcall(Pose().clear, p)
  w.after = { t = 0.35, camY = st.camY }
end
-- too steep to stand on: down the slope until it is not
function M.slide(w, st, dt)
  local g, p = st.glide, st.f.player
  g.spread = max(0, g.spread - dt / M.FOLD_T)
  local fy, ft = floorAt(g, p.x, p.z, p.y + 0.5, 6)
  if not fy then return M.rescue(w, st, "lost") end
  p.y = fy
  if not (ft and ft.ny and ft.ny < 0.55) then g.phase = "drop"; return M.touch(w, st, fy, ft) end
  if g.t > 5 then return M.rescue(w, st, "slope") end
  local l = sqrt(ft.nx * ft.nx + ft.nz * ft.nz)
  local x, z = p.x + ft.nx / l * 75 * dt, p.z + ft.nz / l * 75 * dt
  local okP, px, pz = pcall(g.coll.pushWalls, g.coll, x, fy, z, g.r, g.h)
  local ny = okP and floorAt(g, px, pz, fy + 0.5, 2)
  if not ny or ny > fy + 0.5 or (abs(px - p.x) + abs(pz - p.z)) < 0.05 then return M.rescue(w, st, "slope") end
  p.x, p.z, p.y = px, pz, ny
  p.facing = deg(math.atan2(ft.nx, ft.nz)); g.yaw = p.facing
  Look().pose(g, p, dt)
  M.camera(g, st, dt, p.y)
end
-- a small patch of ground closed in on every side, with nothing lower beside it (he could glide or step down there)?
function M.trapped(g, x, y, z)
  if g.mode ~= "road" then return false end
  local OW = pack("src.colosseum.plus.outpost.OutpostWalk") -- (inside his own outpost: he can take down his own walls)
  if OW and OW.cur and OW.cur.base and OW.cur.st and OW.cur.st.coll == g.coll then
    local ok, inn = pcall(function() local lx, lz = OW.cur.st.frame:toLocal(x, z); return OW.inPlot(OW.cur.base, lx, lz, 20) end)
    if ok and inn then return false end
  end
  local S, seen, q, qi, c = M.TRAP_STEP, { ["0,0"] = true }, { { 0, 0, y } }, 1, g.coll
  while q[qi] do
    if qi > M.TRAP_CELLS then return false end
    local n = q[qi]; qi = qi + 1
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local i, j = n[1] + d[1], n[2] + d[2]
      local key = i .. "," .. j
      if not seen[key] then
        local ok = true
        for k = 1, 3 do -- (his own steps: a third of a cell at a time)
          local a, b = x + (n[1] + d[1] * k / 3) * S, z + (n[2] + d[2] * k / 3) * S
          local okP, px, pz = pcall(c.pushWalls, c, a, n[3], b, g.r, g.h)
          local fy, ft = floorAt(g, a, b, n[3], 5)
          if not okP or abs(px - a) > g.r * 0.6 or abs(pz - b) > g.r * 0.6 or not fy then ok = false; break end
          if fy < n[3] - 14 then return false end -- (an edge: down is always open)
          if ft and ft.ny and ft.ny < 0.5 then ok = false; break end
          if k == 3 then n.y = fy end
        end
        if ok then seen[key] = true; q[#q + 1] = { i, j, n.y } end
      end
    end
  end
  return true
end
function M.rescue(w, st, why)
  local g, p = st.glide, st.f.player
  M.stats.rescues = M.stats.rescues + 1
  note(("no way out (%s) at %.0f,%.0f,%.0f: back to the take-off"):format(why, p.x, p.y, p.z))
  p.x, p.y, p.z = g.safe[1], g.safe[2], g.safe[3]
  w.puff(p.x, p.y, p.z, 0.8)
  say(g.session, "NO WAY OUT DOWN THERE. WES CLIMBS BACK UP.")
  st.comp = nil
  M.finish(w, st)
end
function M.putDown(w, st)
  local g, p = st.glide, st.f.player
  local fy = floorAt(g, p.x, p.z, p.y + 0.5, 2)
  if fy then p.y = fy end
  if g.mode == "road" and fy and M.trapped(g, p.x, fy, p.z) then return M.rescue(w, st, "scene") end
  M.companions(w, st, { p.x, p.y, p.z })
  M.finish(w, st)
end
-- they catch up: from far off they come in from just behind him
M.FAR = 90
function M.companions(w, st, land)
  local c, g, f = st.comp, st.glide, st.f
  st.comp = nil
  if not c then return end
  for _, k in ipairs({ "fo", "pa" }) do
    local q = c[k]
    if q and (q.x - land[1]) ^ 2 + (q.z - land[3]) ^ 2 > M.FAR ^ 2 then q.x, q.y, q.z = w.spotNear(f, land[1], land[2], land[3], g.yaw + (k == "fo" and 0 or 25), k == "fo" and 60 or 78, 4) end
  end
  w.launchCompanions(f, c, land, g.yaw)
end
-- everything a glide put on: the camera, the sound, his matrix
function M.cleanup(g)
  if not g or g.clean then return end
  g.clean = true
  if g.f.camDist and g.cam ~= 1 then M.easeCam = { f = g.f, k = g.cam } end
  Look().finish(g)
  M.sound("stop")
  M.live = nil
end

-- every frame (WesJump.tick): the stamina, the models made ready, what is left after a room change
function M.tick(session, f, dt)
  if M.OFF then return end
  local w = WJ()
  local g = w.st and w.st.glide
  if M.live and M.live ~= g then M.cleanup(M.live) end
  M.live = g
  if g and g.rec ~= f.rec and g.f == f then -- (another room under him: that room's own place for him stands)
    M.cleanup(g); if f.autoMove == w.st.auto then f.autoMove = nil end; pcall(Pose().clear, f.player); w.st = nil; g = nil
  end
  local e = M.easeCam
  if e and e.f == f and f.camDist and not g then local k = 1 + (e.k - 1) * exp(-dt * 3); if k < 1.004 then k = 1; M.easeCam = nil end; f.camDist = f.camDist * k / e.k; e.k = k elseif e and (e.f ~= f or g) then if g and e.f == f then g.cam = g.cam * e.k end; M.easeCam = nil end
  if M.msg then M.msg.t = M.msg.t - dt; if M.msg.t <= 0 then M.msg = nil end end
  if not w.st and not w.fall then M.frac = min(1, M.frac + dt / M.REFILL) end
  local v = w.owned(session.store) and D.current(session.store)
  M.cur = v or nil
  if v then Look().ready(session, f, v) end
end
function M.sound(what) return Look().sound(what) end

-- ---- buttons (WesJump's keypressed / gamepadpressed / touchpressed lines) ------------------------------------------------------------
M.A_KEYS = { ["return"] = true, space = true, z = true, kpenter = true }
function M.key(session, key) if (key == "j" or M.A_KEYS[key]) and M.wants(session) then return M.press(session, "key") end; return false end
function M.pad(session, b) if b == "a" and M.wants(session) then return M.press(session, "pad") end; return false end
function M.touch1(session, x, y)
  if not M.wants(session) then return false end
  local f = session.field and session.field:field()
  local L = f and f.layout and f:layout()
  if not L then return false end
  local ok, a = pcall(f.events.aButton, f.events, L)
  if ok and a and x >= a.x and y >= a.y and x < a.x + a.w and y < a.y + a.h then return M.press(session, "touch") end
  local b = Look().button(session, f, L)
  if b and (x - b.x - b.r) ^ 2 + (y - b.y - b.r) ^ 2 <= (b.r * 1.2) ^ 2 then return M.press(session, "touch") end
  return false
end
return M
