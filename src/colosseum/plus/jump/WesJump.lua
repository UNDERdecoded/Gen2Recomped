-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46; user 2026-12-22: "Add a jump animation for Wes as well and add in areas
-- that require his jump ability to get to"). WES JUMPS ON FOOT - COLOSSEUM+ runs only (PlusBoot's "-- jump1" lines; a
-- vanilla run never loads this file).
--
-- UNLOCK: the TRAIL BOOTS (KEY ITEMS row 0x7EC1), from RIDGE RUNNER KESTA at the RUNNER'S PILLARS on R1 (quest jump1).
-- CONTROLS: keyboard J, pad LB (the left shoulder: on foot it does nothing else - the dev bar's room skip only while the
-- F3 / SELECT bar is open), touch: a round JUMP button left of the green A, shown where a jump is useful (in or near a
-- JUMP AREA). Stick held = a forward jump along the stick; stick free = a hop on the spot.
-- THE JUMP: plan first (plus/jump/JumpPhys: fixed peak 30 u, 72 u on the flat, up a ledge to 26 u, a drop to 36 u, never
-- into a wall / water / a pit / off the map - an impossible jump becomes a hop), then
--   CROUCH 0.12 s (the body dips, knees bend, arms swing back) -> AIR (the arc; launch / tuck / fall poses, plus/jump/
--   JumpPose) -> LAND 0.20 s (squash, a dust puff, a thump) -> back to the clip.
-- jump2 (user 2026-12-23: "control his position while in the air, currently it's too wonky"): AIR CONTROL - the stick
-- (keys, pad, the phone's stick: Field:readMove read raw under our f.autoMove) pulls the velocity toward it at M.AIR_ACC
-- (momentum kept, no snap), each change re-planned by JumpPhys.fly so a steered flight never ends in water / a pit / a wall;
-- walls are slid along; the facing turns toward the velocity at M.AIR_TURN; the landing ring follows the steered landing.
-- (round 1: Wes could not be steered in the air.) Input is held off while he jumps (f.autoMove), the camera's height
-- follows a smoothed line between take-off and landing (no bob with the arc). RUI and the walking POKeMON: on a jump
-- that changes level or crosses a gap they wait at the take-off, then HOP after him along their own arcs (Rui with the
-- same pose set solved on her skeleton) and pick up the follow from the landing; on flat ground they just walk.
-- A walk off a road JUMP BLOCK (plus/jump/JumpBlocks) is eased into a fall (no snap to the land).

local Phys = require("src.colosseum.plus.jump.JumpPhys")
local Pose = require("src.colosseum.plus.jump.JumpPose")
local Blocks = require("src.colosseum.plus.jump.JumpBlocks")

local M = {}
M.ROW = 0x7EC1
M.KEY = "trail_boots"
M.FLAG = "jump1.boots"
M.KEYS = { j = true }
M.PAD = {} -- jump2: no pad button (LB = BUILD's THROW); the pad jump is a tap of the left trigger (M.ltTick)
M.CROUCH_T = 0.12
M.LAND_T = 0.20
M.RISE_T = 0.10        -- ride2: s the body takes out of the crouch
M.TAIL_T = 0.20        -- ride2: s the landing pose fades on after his feet are free again
M.CROUCH_DROP = 0.13   -- H units: the body's dip at the take-off
M.LAND_DROP = 0.17
M.TAKEOFF_SOUND = 0x3C5  -- the disc's short sound the bike's JUMP plays (by reference)
M.NEAR = 90            -- u: the touch button / the prompt show this close to a jump area
M.COMP_LIFT = 12       -- u: a companion's hop over the higher end
M.CAM_ARC = 0.5        -- the share of the arc the camera's height follows (smoothed; the rest stays on the take-off -> landing line)
M.AIR_STEER = true     -- jump2: air control on
M.AIR_ACC = 330        -- jump2: u/s2 - how fast the stick changes the velocity in the air (0 -> full speed in ~0.33 s)
M.AIR_TURN = 520       -- jump2: deg/s - the facing's turn toward the velocity in the air
M.AIR_TURN_MAX = 115   -- jump2: deg - a velocity further round than this (a braked / reversed jump) leaves the facing alone
M.REPLAN_DT = 1 / 60   -- jump2: the steered re-plan's step (the take-off keeps JumpPhys.DT)
M.LAND_RUN = 0.6       -- jump2: the landing's length share when the stick is held (run on out of it)
M.stats = { jumps = 0, hops = 0, area = 0, walk = 0, landed = 0, falls = 0, compHops = 0, refused = 0, posed = 0, requests = 0, puffs = 0 }
M.st = nil             -- the jump in progress
M.log = {}

local sqrt, max, min, abs, sin, cos, rad = math.sqrt, math.max, math.min, math.abs, math.sin, math.cos, math.rad
local function now() return love and love.timer and love.timer.getTime() or os.clock() end

local function note(s)
  M.log[#M.log + 1] = s
  if #M.log > 40 then table.remove(M.log, 1) end
  pcall(function() require("src.core.Logger").info("colosseum+ jump %s", s) end)
end

-- ---- the item / unlock --------------------------------------------------------------------------------------------
function M.installRow()
  if M._row then return end
  local ok, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  if not ok or type(PI) ~= "table" or not PI.ROWS then return end
  M._row = true
  if PI.ROWS[M.ROW] == nil then
    local r = { key = M.KEY, id = M.ROW }
    PI.ROWS[M.ROW] = r
    PI.BY_KEY[M.KEY] = r
  end
end

function M.owned(store)
  if not store then return false end
  local ok, v = pcall(store.flag, store, M.FLAG)
  return ok and v and true or false
end

-- ---- the room's jump areas -------------------------------------------------------------------------------------------
-- -> inArea(x, z), near(x, z, pad), def (nil when the room has none)
local function areasOf(f)
  local def = f and f.rec and f.rec.plusRoom
  local J = def and def.jump
  if not (J and J.areas and #J.areas > 0) then return nil end
  local toLocal
  if type(def.segment) == "table" then
    local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local fr = RP and RP.state and RP.state.f == f and RP.state.frame
    if not fr then return nil end
    toLocal = function(x, z) return fr:toLocal(x, z) end
  end
  local function test(x, z, pad)
    if toLocal then x, z = toLocal(x, z) end
    for _, a in ipairs(J.areas) do
      if a.r then if (x - a.x) ^ 2 + (z - a.z) ^ 2 <= (a.r + pad) ^ 2 then return true, a end
      elseif x >= a[1] - pad and x <= a[3] + pad and z >= a[2] - pad and z <= a[4] + pad then return true, a end
    end
    return false
  end
  return function(x, z) return (test(x, z, 0)) end, test, def
end
M.areasOf = areasOf

-- ---- can Wes jump now? -----------------------------------------------------------------------------------------------
local function riding(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  return rs and rs.f == f and rs.mode == "ride"
end

function M.canJump(session, f)
  if not (session and f and f.player) then return false, "no field" end
  if not M.owned(session.store) then return false, "no boots" end
  if M.st or M.fall then return false, "busy" end
  if f.battle or f.autoMove then return false, "busy" end
  local pf = session.field
  if pf and pf.idle and not pf:idle(f) then return false, "busy" end
  if session.editor and session.editor.active then return false, "editor" end
  if riding(f) then return false, "riding" end
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]; if HS and HS.state then return false, "surfing" end
  if rawget(f.player, "plusSwimSt") then return false, "swimming" end -- (hm/HmSwim: under water)
  local HA = package.loaded["src.colosseum.plus.hm.HmAnim"]; if HA and HA.busy and HA.busy() then return false, "hm" end
  local WP = package.loaded["src.colosseum.plus.hm.WesPush34"]; if WP and (WP.w or 0) > 0.01 then return false, "pushing" end
  local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; if SC and SC.holds and SC.holds(f) then return false, "scene" end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.drivesPlayer and cut:drivesPlayer(true) then return false, "scene" end
  if f.events and f.events.phase then return false, "fade" end
  return true
end

-- the stick's heading (camera-relative, as Field:update reads it) -> degrees | nil
local function stickHeading(f)
  local ok, ix, iy, mag = pcall(f.readMove, f)
  if not ok or not mag or mag <= 0.15 then return nil end
  local yaw = f.camYaw or 0
  local fx, fz = -sin(yaw), -cos(yaw)
  local rx, rz = cos(yaw), -sin(yaw)
  local dx, dz = fx * iy + rx * ix, fz * iy + rz * ix
  if dx * dx + dz * dz < 1e-6 then return nil end
  return math.deg(math.atan2(dx, dz))
end

-- jump2: the stick as a world direction under our own f.autoMove (BUILD's OutpostPlace reads it the same way)
-- -> hx, hz (unit), mag | nil
local function stickVec(f)
  local am = f.autoMove
  f.autoMove = nil
  local ok, ix, iy, mag = pcall(f.readMove, f)
  f.autoMove = am
  if not ok or not mag or mag <= 0.15 then return nil end
  local yaw = f.camYaw or 0
  local fx, fz = -sin(yaw), -cos(yaw)
  local rx, rz = cos(yaw), -sin(yaw)
  local dx, dz = fx * iy + rx * ix, fz * iy + rz * ix
  local l = sqrt(dx * dx + dz * dz)
  if l < 1e-3 then return nil end
  return dx / l, dz / l, min(1, mag)
end
M.stickVec = stickVec
local function angDiff(a, b) local d = (b - a) % 360; if d > 180 then d = d - 360 end; return d end
local function turnTo(cur, want, maxStep) local d = angDiff(cur or 0, want); if abs(d) <= maxStep then return want end; return (cur or 0) + (d > 0 and maxStep or -maxStep) end

-- people as cylinders for the planner ({ x, z, r, y, h })
local cylinders
function M.cylinders(f) return cylinders(f) end -- glide1
function cylinders(f)
  local out = {}
  for _, n in ipairs(f.npcs or {}) do
    if (n.radius or 0) > 0 and not n.hidden and n.x then -- (a person stops the body at any height; obuild3: unless the feet clear his head - `top`, JumpPhys.OVER3)
      local okH, H = pcall(Pose.heightOf, n)
      H = max((okH and tonumber(H)) or 0, n.height or 17)
      out[#out + 1] = { n.x, n.z, n.radius, -1e6, 2e6, y = n.y, top = n.y and n.y + H or nil }
    end
  end
  -- ROAD-HM's unbroken road cracks / drifts (their colliders do not reach the road's collision: RoadHm1.BLOCK_R)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if hs and hs.f == f then
    for _, o in ipairs(hs.list or {}) do
      if o.def and o.def._rh1 and o.alive and not o.solved and o.x then out[#out + 1] = { o.x, o.z, 15, -1e6, 2e6 } end
    end
  end
  return out
end

-- ---- start a jump ------------------------------------------------------------------------------------------------------
function M.request(session, how)
  do local okG, took = pcall(function() return require("src.colosseum.plus.glide.Glide1").press(session, how) end); if okG and took then return true end end -- glide1: the button again in the air = the glider
  M.stats.requests = M.stats.requests + 1
  local f = session and session.field and session.field:field()
  local ok, why = M.canJump(session, f)
  if not ok then M.stats.refused = M.stats.refused + 1; M.lastRefusal = why; return false end
  return M.start(session, f, how)
end

function M.start(session, f, how, forceHeading)
  local p = f.player
  local heading = forceHeading or stickHeading(f)
  local inArea = areasOf(f)
  local env = { coll = f.coll, x = p.x, y = p.y, z = p.z, facing = heading or p.facing, r = p.radius or 4, h = p.height or 17,
    move = heading ~= nil, inArea = inArea, cyls = cylinders(f) }
  local okP, plan = pcall(Phys.plan, env)
  if not okP or not plan then plan = Phys.hopPlan(env, "plan error: " .. tostring(plan)) end
  local turnFrom = p.facing -- jump2: no snap - the crouch turns Wes to the take-off heading
  if heading and not M.AIR_STEER then p.facing = heading end
  M.stats.jumps = M.stats.jumps + 1
  M.stats[plan.mode] = (M.stats[plan.mode] or 0) + 1
  if plan.mode == "hop" then M.stats.hops = M.stats.hops end
  local H = Pose.heightOf(p) or (p.height or 17)
  -- (a model whose own deep crouch is in the pose set lowers its hips itself: the body is not dropped then)
  local P = Pose.byFile[(p.m and p.m.rec and p.m.rec.file) or ""]
  if P and P.dip then H = H * 0.15 end
  local st = { f = f, session = session, plan = plan, phase = "crouch", t = 0, x0 = p.x, y0 = p.y, z0 = p.z, facing = heading or p.facing,
    H = H, how = how, auto = { 0, 0, 0, false }, camY = (f.camTarget and f.camTarget[2]) or (p.y + 9) }
  -- jump2: the flight mode for steering (area: the plan's own, or a hop taken inside a jump area)
  st.turnFrom = turnFrom
  st.area = plan.mode == "area" or plan.area or (Phys.kind(f.coll) ~= "disc" and inArea ~= nil and inArea(p.x, p.z)) or false
  st.fly = plan
  f.autoMove = st.auto
  M.st = st
  M.last = { mode = plan.mode, why = plan.why, up = plan.up, drop = plan.drop, dist = plan.dist, T = plan.T, apex = Phys.apex(plan), how = how,
    x0 = p.x, y0 = p.y, z0 = p.z, land = plan.land }
  note(("jump %d: %s (%s) up %.1f drop %.1f dist %.1f T %.2f from %.0f,%.0f,%.0f -> %.0f,%.0f,%.0f [%s]"):format(M.stats.jumps, plan.mode, tostring(plan.why),
    plan.up or 0, plan.drop or 0, plan.dist or 0, plan.T, p.x, p.y, p.z, plan.land[1], plan.land[2], plan.land[3], tostring(how)))
  -- the companions wait at the take-off when the jump is not one they could walk
  -- (they are held while Wes is in the air either way: the follower's LIFT rule would carry it up with him)
  local needHop = plan.mode == "area" and ((abs(plan.up or 0) > Phys.STEP) or not Phys.walkable(f.coll, { p.x, p.y, p.z }, plan.land, 4))
  st.comp = M.freezeCompanions(f)
  st.needHop = needHop
  if plan.mode == "hop" and st.comp.fo then st.comp.fo.a.hop = 0.45 end -- (the follower's own little hop, Follow.worldOf)
  return true
end

-- ---- companions ------------------------------------------------------------------------------------------------------
local function partnerOf(f)
  local pa = f.partner
  local cut = f.scripts and f.scripts.cut
  if pa and cut and cut.partnerShown and cut:partnerShown() then return pa end
  return nil
end
local function followerOf(f)
  local FW = package.loaded["src.colosseum.follow.Follow"]
  local st = FW and FW.state
  local fo = st and st.f == f and st.fo
  if fo and fo.visible and fo.x and fo.body then return fo end
  return nil
end

function M.freezeCompanions(f)
  local c = {}
  local pa = partnerOf(f)
  if pa then c.pa = { a = pa, x = pa.x, y = pa.y, z = pa.z } end
  local fo = followerOf(f)
  if fo then c.fo = { a = fo, x = fo.x, y = fo.y, z = fo.z } end
  return c
end

-- a free spot near (x, y, z) on that surface for a body of radius r (behind the heading first)
local function spotNear(f, x, y, z, facing, gap, r)
  local c = f.coll
  local tries = { 180, 150, 210, 120, 240, 90, 270, 0 }
  for _, g in ipairs({ gap, gap * 0.6, gap * 0.35 }) do
    for _, off in ipairs(tries) do
      local a = rad((facing or 0) + off)
      local sx, sz = x + sin(a) * g, z + cos(a) * g
      local okF, fy = pcall(c.floorAt, c, sx, sz, y + 2, 4)
      if okF and fy and abs(fy - y) <= 2.5 and not Phys.wall3D(c, sx, fy + 0.6, sz, r, 12, nil) then return sx, fy, sz end
    end
  end
  return x, y, z
end
M.spotNear = spotNear

function M.holdCompanions(comp)
  if not comp then return end
  if comp.pa and not comp.pa.hop then local a = comp.pa.a; a.x, a.y, a.z = comp.pa.x, comp.pa.y, comp.pa.z; if a.setRole then a:setRole("idle") end end
  if comp.fo and not comp.fo.hop then local a = comp.fo.a; a.x, a.y, a.z = comp.fo.x, comp.fo.y, comp.fo.z; a.speed, a.speedS = 0, 0 end
end

-- Wes has landed: the companions' hops (delays: the POKeMON first, then Rui)
function M.launchCompanions(f, comp, land, facing)
  if not comp then return end
  if comp.fo then
    local fo = comp.fo
    local gap = 16
    local FW = package.loaded["src.colosseum.follow.Follow"]
    if FW and FW.gapFor and fo.a.body then local okG, g = pcall(FW.gapFor, fo.a.body, comp.pa ~= nil); if okG and g then gap = g end end
    local r = (FW and FW.radiusOf and fo.a.body) and FW.radiusOf(fo.a.body) or 4
    local tx, ty, tz = spotNear(f, land[1], land[2], land[3], facing, gap, min(6, r))
    fo.hop = { t = -0.05, T = 0.5, fn = Phys.arc({ fo.x, fo.y, fo.z }, { tx, ty, tz }, M.COMP_LIFT), to = { tx, ty, tz } }
    fo.a.facing = math.deg(math.atan2(tx - fo.x, tz - fo.z))
  end
  if comp.pa then
    local pa = comp.pa
    local tx, ty, tz = spotNear(f, land[1], land[2], land[3], facing, 13, pa.a.radius or 4)
    pa.hop = { t = -0.22, T = 0.62, fn = Phys.arc({ pa.x, pa.y, pa.z }, { tx, ty, tz }, M.COMP_LIFT + 2), to = { tx, ty, tz } }
    pa.a.facing = math.deg(math.atan2(tx - pa.x, tz - pa.z))
    pcall(Pose.prepare, pa.a, pa.a.clip)
  end
  M.comp = comp
end

-- per frame while the companions hop
function M.stepCompanions(f, dt)
  local comp = M.comp
  if not comp then return end
  local live = false
  for _, key in ipairs({ "fo", "pa" }) do
    local c = comp[key]
    if c and c.hop and not c.done then
      local h = c.hop
      h.t = h.t + dt
      local a = c.a
      if h.t < 0 then
        a.x, a.y, a.z = c.x, c.y, c.z
        if key == "pa" then pcall(Pose.set, a, "crouch", "crouch", 0, Pose.ease(1 + h.t / 0.22)) end
        live = true
      elseif h.t < h.T then
        local u = h.t / h.T
        a.x, a.y, a.z = h.fn(u)
        if key == "pa" then
          local A, B, k = Pose.timeline("air", u)
          pcall(Pose.set, a, A, B, k, 1)
          if a.setRole then a:setRole("idle") end
        else a.speed, a.speedS = 0, 0 end
        live = true
      else
        a.x, a.y, a.z = h.to[1], h.to[2], h.to[3]
        local over = h.t - h.T
        if key == "pa" then
          local u = min(1, over / 0.22)
          local A, B, k = Pose.timeline("land", u)
          pcall(Pose.set, a, A, B, k, 1 - Pose.ease((u - 0.35) / 0.65))
          if u >= 1 then
            c.done = true
            pcall(Pose.clear, a)
            local cut = f.scripts and f.scripts.cut
            if cut then cut._p44state = nil end -- Partner44: a fresh trail from here (not the old one across the gap)
          else live = true end
        else
          c.done = true
          a.trail = { { h.to[1], h.to[3], h.to[2] } }
          a.trailY = h.to[2]
          M.puff(h.to[1], h.to[2], h.to[3], 0.45)
        end
        if c.done then M.stats.compHops = M.stats.compHops + 1 end
      end
    end
  end
  if not live then M.comp = nil end
end

-- ---- the dust puff + the landing sound -------------------------------------------------------------------------------
M.parts = {}
function M.puff(x, y, z, scale)
  scale = scale or 1
  M.stats.puffs = M.stats.puffs + 1
  local n = math.floor(12 * scale + 6)
  for i = 1, n do
    local a = (i / n) * math.pi * 2 + math.random() * 0.5
    local sp = (20 + math.random() * 16) * (0.5 + 0.5 * scale)
    M.parts[#M.parts + 1] = { x = x + cos(a) * 2.5, y = y + 0.4, z = z + sin(a) * 2.5, vx = cos(a) * sp, vy = 3 + math.random() * 6 * scale, vz = sin(a) * sp,
      age = 0, life = 0.42 + math.random() * 0.3, size = (1.3 + math.random() * 1.1) * (0.7 + 0.3 * scale) }
  end
  if #M.parts > 160 then for _ = 1, #M.parts - 160 do table.remove(M.parts, 1) end end
end
local function stepParts(dt)
  local keep = {}
  for _, q in ipairs(M.parts) do
    q.age = q.age + dt
    if q.age < q.life then
      local drag = math.exp(-dt * 5)
      q.vx, q.vz, q.vy = q.vx * drag, q.vz * drag, q.vy * drag - 6 * dt
      q.x, q.y, q.z = q.x + q.vx * dt, q.y + q.vy * dt, q.z + q.vz * dt
      keep[#keep + 1] = q
    end
  end
  M.parts = keep
end

-- an ORIGINAL landing thump (made here: a short low sine under a decaying, low-passed noise burst)
function M.thump(vol)
  if not (love and love.sound and love.audio) then return end
  if not M._thump then
    local ok = pcall(function()
      local rate, len = 22050, 0.16
      local n = math.floor(rate * len)
      local sd = love.sound.newSoundData(n, rate, 16, 1)
      local lp, seed = 0, 12345
      for i = 0, n - 1 do
        local t = i / rate
        seed = (seed * 1103515245 + 12345) % 2147483648
        local noise = seed / 2147483648 * 2 - 1
        lp = lp + (noise - lp) * 0.18
        local env = math.exp(-t * 34)
        local body = sin(2 * math.pi * (70 - 120 * t) * t) * math.exp(-t * 22)
        sd:setSample(i, max(-1, min(1, (lp * 0.9 * env + body * 0.75) * 0.8)))
      end
      M._thump = love.audio.newSource(sd, "static")
    end)
    if not ok then M._thump = false end
  end
  if M._thump then pcall(function() M._thump:stop(); M._thump:setVolume(0.55 * (vol or 1)); M._thump:play() end) end
end

local function takeoffSound(f)
  pcall(function() require("src.colosseum.ColosseumAudio").play(M.TAKEOFF_SOUND, f and f.cache) end)
end

-- ---- per frame ---------------------------------------------------------------------------------------------------------
-- the camera's height: a smoothed line from take-off to landing (+ a little of the arc), no bob
local function camFollow(f, st, dt, base)
  local c = f.camTarget
  if not c then return end
  local want = base + 9
  st.camY = st.camY + (want - st.camY) * (1 - math.exp(-dt * 6))
  c[2] = st.camY
end

function M.tick(session, f, dt)
  if not (session and f) then return end
  dt = math.min(dt or 0, 1 / 20) -- (as the field: a long frame does not skip a jump / a fall)
  M.installRow()
  pcall(Blocks.tick, session, f)
  do -- jump2: crumbling slabs (a slab that goes from under Wes: his fall eased down to the land)
    local cur = Blocks.cur
    local p = f.player
    if cur and cur.blocks and p then
      local air = M.st and M.st.phase ~= "crouch" or M.fall ~= nil
      local okC, fell = pcall(Blocks.crumbleTick, cur.blocks, p.x, p.y, p.z, dt, air)
      for _, b in ipairs(okC and fell or {}) do
        if not M.st and not M.fall and Blocks.inside(b, p.x, p.z) then
          local okF, gy = pcall(f.coll.floorAt, f.coll, p.x, p.z, p.y, 5)
          if okF and gy and gy < p.y - 1 then
            M.fall = { from = p.y, to = gy, y = p.y, vy = 0, auto = { 0, 0, 0, false } }
            f.autoMove = M.fall.auto
            M.stats.falls = M.stats.falls + 1
            note(("the slab %s crumbled under Wes: a %.0f u fall"):format(tostring(b.id), p.y - gy))
          end
        end
      end
    end
  end
  pcall(require("src.colosseum.plus.jump.JumpSites").seat, session, f)
  pcall(require("src.colosseum.plus.jump.JumpSites").roomLight, session, f) -- jump2: the open-air rooms' clock light and sky
  if M.LT_ENABLED then local okL, eL = pcall(M.ltTick, session, f, dt); if not okL then M.ltError = tostring(eL) end end -- jump2: the left trigger's tap (off: the user chose A)
  pcall(M.installA) -- jump2: A jumps when nothing takes it
  do -- jump2: the A guard - a text box / menu / scene seen this frame: an A in the next M.A_GUARD s never jumps
    local ev = f.events
    if (ev and (ev.box or ev.choiceBox or ev.phase)) or (f.bag and f.bag.ui) or f.battle or (session.runner and session.runner:busy()) then M.busyT = now() end
  end
  local store = session.store
  -- the KEY ITEMS row follows the quest's flag
  if M.owned(store) then
    local okH, has = pcall(store.flag, store, "items.has_" .. M.KEY)
    if okH and not has then pcall(store.setFlag, store, "items.has_" .. M.KEY, true) end
  end
  stepParts(dt)
  M.stepCompanions(f, dt)
  local p = f.player
  if not p then return end
  -- the pose set, solved in the background once the boots are owned (cached per model file; JumpPose.set attaches it to
  -- the new skeleton the field builds every room)
  if M.owned(store) then
    local file = p.m and p.m.rec and p.m.rec.file
    local P = Pose.byFile[file or ""]
    if P == nil then
      local FA = require("src.colosseum.field.FieldActor")
      local idle = p.m and FA.clip(p.m, FA.roleClip(p.m, type(p.crow) == "table" and p.crow or nil, "idle"))
      local okR, r = pcall(Pose.prepare, p, idle or p.clip)
      if okR and r ~= nil then M.ready = r; note("pose set " .. (r and "solved" or ("failed: " .. tostring(Pose.stats.why)))) end
    else M.ready = P and true or false end
  end
  local st = M.st
  if st and st.f ~= f then
    -- a room load during a jump (a door under the landing): drop it cleanly
    if f.autoMove == st.auto then f.autoMove = nil end
    pcall(Pose.clear, p)
    M.st = nil
    st = nil
  end
  M.tailStep(f, dt) -- ride2
  do local okG, eG = pcall(function() require("src.colosseum.plus.glide.Glide1").tick(session, f, dt) end); if not okG then M.glideError = tostring(eG) end; st = M.st end -- glide1: stamina, what is left after a room change
  if st then
    M.step(st, dt)
    M.preview = nil
    local gl = st.glide; if gl and gl.floor and M.st == st then M.preview = { x = p.x, y = gl.floor, z = p.z, level = false } end -- glide1: the ground under him
    local fl = M.AIR_STEER and st.phase == "air" and st.area and st.fly -- jump2: the ring follows the steered landing
    if fl and fl.land then M.preview = { x = fl.land[1], y = fl.land[2], z = fl.land[3], level = abs(fl.land[2] - st.y0) > Phys.STEP } end
  else
    M.fallTick(session, f, dt)
    M.previewTick(session, f, dt)
  end
  M.lastY, M.lastX, M.lastZ, M.lastRoom = p.y, p.x, p.z, f.rec
end

-- jump2: THE TAKE-OFF - the stick at the end of the crouch sets the flight (a stick moved during the crouch counts);
-- stick free = the plan made at the press (a forward jump keeps its momentum, a hop stays a hop)
function M.takeoff(st)
  local f, p = st.f, st.f.player
  st.env = { coll = f.coll, r = p.radius or 4, h = p.height or 17, cyls = cylinders(f), area = st.area, y0 = st.y0, dt = M.REPLAN_DT }
  st.steered, st.steerRefused = 0, 0
  local hx, hz = stickVec(f)
  if not hx then return end
  local fr = rad(st.facing or 0)
  if st.plan.mode ~= "hop" and hx * sin(fr) + hz * cos(fr) > 0.995 then return end -- (the press's own heading: its plan)
  local area = st.area or (Phys.areaFor({ coll = f.coll, x = st.x0, z = st.z0, inArea = areasOf(f) }, hx, hz))
  local env = { coll = f.coll, r = st.env.r, h = st.env.h, cyls = st.env.cyls, area = area, y0 = st.y0 }
  local okC, okF, fl = pcall(Phys.fly, env, { x = st.x0, y = st.y0, z = st.z0, vx = hx * Phys.VH, vz = hz * Phys.VH, vy = Phys.VY, t = 0, gy = st.y0 })
  if okC and okF then
    st.fly, st.area, st.env.area = fl, area, area
    st.facing = math.deg(math.atan2(hx, hz))
  end
end

-- jump2: AIR CONTROL - one frame: the velocity pulled toward the stick (M.AIR_ACC), the rest of the flight re-planned from
-- here; a re-plan that would land badly is refused (the flight held). -> x, y, z, vx, vz, vy, flight
function M.steer(st, f, dt, x, y, z, vx, vz, vy)
  local fl = st.fly or st.plan
  st.apexY = max(st.apexY or y, y)
  st.pull = 0
  if st.t >= fl.T or not st.env then return x, y, z, vx, vz, vy, fl end
  local hx, hz, mag = stickVec(f)
  if not hx then return x, y, z, vx, vz, vy, fl end
  local wx, wz = hx * Phys.VH * mag, hz * Phys.VH * mag
  local dx, dz = wx - vx, wz - vz
  local d = sqrt(dx * dx + dz * dz)
  local a = M.AIR_ACC * dt
  if d > a then dx, dz = dx / d * a, dz / d * a end
  if d < 0.5 then return x, y, z, vx, vz, vy, fl end
  local fr = rad(st.facing or 0)
  st.pull = max(-1, min(1, (dx * sin(fr) + dz * cos(fr)) / max(1e-6, a)))
  local s = { x = x, y = y, z = z, vx = vx + dx, vz = vz + dz, vy = vy, t = st.t }
  if not st.env.area then s.gy = y - max(0, Phys.arcY(st.t)) end
  local t0 = now()
  local okC, okF, nf = pcall(Phys.fly, st.env, s)
  local ms = (now() - t0) * 1000
  M.stats.steerMsMax = max(M.stats.steerMsMax or 0, math.floor(ms * 100 + 0.5) / 100) -- (the phone budget: a re-plan's cost)
  if okC and okF and nf then
    st.fly = nf
    st.steered = (st.steered or 0) + 1
    M.stats.steered = (M.stats.steered or 0) + 1
    return x, y, z, s.vx, s.vz, vy, nf
  end
  st.steerRefused = (st.steerRefused or 0) + 1
  M.stats.steerRefused = (M.stats.steerRefused or 0) + 1
  if not okC then M.steerError = tostring(okF) else M.steerWhy = tostring(nf) end
  return x, y, z, vx, vz, vy, fl
end

function M.step(st, dt)
  if st.glide then return require("src.colosseum.plus.glide.Glide1").step(M, st, dt) end -- glide1: under the glider (plus/glide)
  local f, p, plan = st.f, st.f.player, st.plan
  st.t = st.t + dt
  if f.autoMove ~= st.auto then f.autoMove = st.auto end
  if st.session and st.session.field then st.session.field.armedDoors = false end -- (no door warps mid-air: re-armed once clear of doors)
  M.holdCompanions(st.comp)
  local H = st.H
  if st.phase == "crouch" then
    local u = min(1, st.t / M.CROUCH_T)
    p.x, p.z = st.x0, st.z0
    p.y = st.y0 - M.CROUCH_DROP * H * Pose.ease(u)
    if M.AIR_STEER then p.facing = st.turnFrom + angDiff(st.turnFrom or 0, st.facing or 0) * Pose.ease(u) end -- jump2: turned, not snapped
    if p.setRole then p:setRole("idle") end
    pcall(Pose.smooth, p, true) -- ride2
    pcall(Pose.set, p, "crouch", "crouch", 0, Pose.ease(u), nil, 0, (M.AIR_STEER and st.plan.mode ~= "hop") and 0.06 * Pose.ease(u) or 0)
    camFollow(f, st, dt, st.y0)
    if u >= 1 then
      st.phase, st.t = "air", 0
      p.y = st.y0
      if M.AIR_STEER then M.takeoff(st) end
      takeoffSound(f)
      if plan.mode ~= "hop" or true then M.puff(st.x0, st.y0, st.z0, 0.35) end
    end
    return
  end
  if st.phase == "air" then
    local fl = st.fly or plan
    local x, y, z, u = Phys.at(fl, st.t)
    local vx, vz, vy = Phys.velAt(fl, st.t)
    if M.AIR_STEER then
      x, y, z, vx, vz, vy, fl = M.steer(st, f, dt, x, y, z, vx, vz, vy)
      u = min(1, st.t / max(1e-3, fl.T))
    end
    -- ride2: up out of the crouch (the dip was gone in one frame: a pop of 2 u); the arc and its height are the plan's
    p.x, p.y, p.z = x, y - M.CROUCH_DROP * H * (1 - Pose.ease(st.t / M.RISE_T)), z
    if M.AIR_STEER then
      local sp = sqrt(vx * vx + vz * vz)
      -- (a drift backward is a back-pedal: no spin round in the air)
      local vh = math.deg(math.atan2(vx, vz))
      if sp > 12 and abs(angDiff(st.facing or 0, vh)) <= M.AIR_TURN_MAX then st.facing = turnTo(st.facing, vh, M.AIR_TURN * dt) end
    end
    p.facing = st.facing
    if p.setRole then p:setRole("idle") end
    if M.AIR_STEER then
      -- the body leans into its speed along the facing, and into the stick's pull (back when braking)
      local fr = rad(st.facing or 0)
      local fwd = (vx * sin(fr) + vz * cos(fr)) / Phys.VH
      local A, B, k, C, kc = Pose.airPose(vy, st.t, fl.T - st.t, fwd) -- (a forward jump strides at the top)
      local want = 0.10 * fwd * (vy > 0 and 1 or 0.5) + 0.16 * (st.pull or 0)
      st.lean = (st.lean or 0) + (want - (st.lean or 0)) * (1 - math.exp(-dt * 10))
      st.pose = { A, B, k, C, kc }
      pcall(Pose.set, p, A, B, k, 1, C, kc, st.lean)
    else
      local A, B, k = Pose.timeline("air", u)
      pcall(Pose.set, p, A, B, k, 1)
    end
    local e = Pose.ease(u)
    local base = st.y0 + (fl.land[2] - st.y0) * e
    camFollow(f, st, dt, base + max(0, y - base) * M.CAM_ARC)
    if st.t >= fl.T then
      st.phase, st.t = "land", 0
      st.landAt = fl.land
      p.x, p.y, p.z = fl.land[1], fl.land[2], fl.land[3]
      local apexY = st.apexY or (st.y0 + Phys.apex(plan))
      local fallH = max(0, apexY - fl.land[2])
      st.landT = M.LAND_T
      if M.AIR_STEER and stickVec(f) then st.landT = M.LAND_T * M.LAND_RUN end -- jump2: run on out of a landing
      M.puff(p.x, p.y, p.z, min(1.4, 0.55 + fallH / 60))
      M.thump(min(1, 0.5 + fallH / 70))
      M.stats.landed = M.stats.landed + 1
      if M.last then M.last.land, M.last.steered = fl.land, st.steered end
      if M.AIR_STEER then
        st.needHop = st.area and ((abs(fl.land[2] - st.y0) > Phys.STEP) or not Phys.walkable(f.coll, { st.x0, st.y0, st.z0 }, fl.land, 4))
        note(("landed at %.0f,%.0f,%.0f (steered %d, refused %d, fall %.0f)"):format(fl.land[1], fl.land[2], fl.land[3], st.steered or 0, st.steerRefused or 0, fallH))
      end
      if st.comp and st.needHop then M.launchCompanions(f, st.comp, fl.land, st.facing) end
      st.comp = nil
    end
    return
  end
  if st.phase == "land" then
    local land = st.landAt or plan.land
    local LT = st.landT or M.LAND_T
    local u = min(1, st.t / LT)
    local squash = sin(math.pi * min(1, u * 1.15)) -- down and back up
    p.x, p.z = land[1], land[3]
    p.y = land[2] - M.LAND_DROP * H * max(0, squash) * (LT < M.LAND_T and 0.7 or 1)
    if M.AIR_STEER and st.pose then
      -- jump2: from the pose the air left off at into the landing squash (no pop), then the clip back
      local q = st.pose
      local kc = Pose.ease(u / 0.3)
      pcall(Pose.set, p, q[1], q[2], q[3], 1 - (1 - M.TAIL_W) * Pose.ease((u - 0.35) / 0.65), "land", max(q[4] == "land" and q[5] or 0, kc), (st.lean or 0) * (1 - u)) -- ride2: (was all gone at u 1)
    else
      local A, B, k = Pose.timeline("land", u)
      pcall(Pose.set, p, A, B, k, 1 - Pose.ease((u - 0.4) / 0.6))
    end
    camFollow(f, st, dt, land[2])
    if u >= 1 then
      p.y = land[2]
      if M.AIR_STEER and st.pose then M.tail = { p = p, f = f, t = 0, q = st.pose } else pcall(Pose.smooth, p, false); pcall(Pose.clear, p) end -- ride2
      if f.autoMove == st.auto then f.autoMove = nil end
      M.st = nil
      M.after = { t = 0.35, camY = st.camY }
    end
  end
end

-- ride2: the last of the landing pose fades into his walk (input is his already)
M.TAIL_W = 0.34
function M.tailStep(f, dt)
  local a = M.tail
  if not a then return end
  a.t = a.t + (dt or 0)
  local gone = a.f ~= f or not f or f.player ~= a.p
  if gone or M.st or a.t >= M.TAIL_T then
    M.tail = nil
    if not M.st then pcall(Pose.smooth, a.p, false); pcall(Pose.clear, a.p) end
    return
  end
  pcall(Pose.set, a.p, a.q[1], a.q[2], a.q[3], M.TAIL_W * (1 - Pose.ease(a.t / M.TAIL_T)), "land", 1, 0)
end

-- a walk off a road jump block / a ledge in a jump room: eased into a fall (the field put Wes on the land below at once)
M.FALL_MIN = 7
function M.fallTick(session, f, dt)
  local p = f.player
  if M.after then -- the camera eases back after a landing
    M.after.t = M.after.t - dt
    if M.after.t <= 0 or not f.camTarget then M.after = nil else
      local c = f.camTarget
      M.after.camY = M.after.camY + ((p.y + 9) - M.after.camY) * (1 - math.exp(-dt * 6))
      c[2] = M.after.camY
    end
  end
  local fl = M.fall
  if fl then
    fl.vy = fl.vy - Phys.G * dt
    fl.y = fl.y + fl.vy * dt
    if f.autoMove ~= fl.auto then f.autoMove = fl.auto end
    if fl.y <= fl.to then
      p.y = fl.to
      if f.autoMove == fl.auto then f.autoMove = nil end
      M.fall = nil
      M.puff(p.x, p.y, p.z, min(1.2, 0.4 + (fl.from - fl.to) / 60))
      M.thump(0.6)
    else
      p.y = fl.y
      if f.camTarget then f.camTarget[2] = f.camTarget[2] + ((fl.y + 9) - f.camTarget[2]) * (1 - math.exp(-dt * 6)) end
    end
    return
  end
  if M.lastRoom ~= f.rec or not M.lastY then return end
  local drop = M.lastY - p.y
  local moved = sqrt((p.x - M.lastX) ^ 2 + (p.z - M.lastZ) ^ 2)
  if drop > M.FALL_MIN and moved < 12 and areasOf(f) and not f.battle and not (f.events and f.events.phase) then
    M.stats.falls = M.stats.falls + 1
    M.fall = { from = M.lastY, to = p.y, y = M.lastY, vy = 0, auto = { 0, 0, 0, false } }
    p.y = M.lastY
    f.autoMove = M.fall.auto
    note(("fall %.1f u at %.0f,%.0f"):format(drop, p.x, p.z))
  end
end

-- THE LANDING MARK: in a jump area, standing ready, the spot a jump would land on now (the stick's way, else Wes's facing)
-- is ringed on the ground - ochre when it reaches another level, pale on the same one, nothing when only a hop is possible.
-- A jump always covers the same ground, so this is how a player picks the take-off spot.
M.PREVIEW_EVERY = 0.12
function M.previewTick(session, f, dt)
  M.previewT = (M.previewT or 0) - dt
  if M.previewT > 0 then return end
  M.previewT = M.PREVIEW_EVERY
  M.preview = nil
  if M.fall or not M.useful(session, f) then return end
  local inArea = areasOf(f)
  if not inArea then return end
  local p = f.player
  local heading = stickHeading(f) or p.facing
  local env = { coll = f.coll, x = p.x, y = p.y, z = p.z, facing = heading, r = p.radius or 4, h = p.height or 17, move = true, inArea = inArea, cyls = cylinders(f) }
  local ok, plan = pcall(Phys.plan, env)
  if ok and plan and plan.mode == "area" and plan.dist > 8 then
    M.preview = { x = plan.land[1], y = plan.land[2], z = plan.land[3], level = math.abs(plan.up or 0) > Phys.STEP }
  end
end

-- ---- input (PlusBoot's "-- jump1" lines) -----------------------------------------------------------------------------
function M.keypressed(session, key)
  do local okG, took = pcall(function() return require("src.colosseum.plus.glide.Glide1").key(session, key) end); if okG and took then return true end end -- glide1
  if not M.KEYS[key] then return false end
  if love and love.keyboard and love.keyboard.isDown("lctrl", "rctrl", "lalt", "ralt") then return false end
  return M.request(session, "key") and true or false
end

-- jump2 (user 2026-12-22: "Make jump the A button when not near anything to talk or interact with"): A JUMPS when nothing
-- takes it. The order, highest first, is the A press's own chain: (a) PlusField:pressA (+ people, finds, HM sites, object
-- triggers, BUILD's pieces / swing - Outpost's "-- build1" line in it), then the field's own FieldEvents:pressA (the disc's
-- people, signs, shelves, the PC, the walking POKeMON); only when that returns nothing does our wrap of FieldEvents.pressA
-- (installed outermost, every frame) jump - and only after the TRAIL BOOTS, on foot, the field free, and with the A
-- prompt's own query (ux/ObjectPrompts.aTarget) and BUILD's (Outpost.wantsA) both answering "nothing here", so the green
-- A bubble and the jump can never disagree. M.A_GUARD s after any text box / menu / scene / battle, A never jumps (the A
-- that closes a box). Keyboard: every A key (Enter / Space / Z); the pad's A; the touch A button / the overlay's A.
M.A_GUARD = 0.35
M.A_ENABLED = true
M.LT_ENABLED = false
M.now = now
function M.aJump(events)
  if not M.A_ENABLED then return false end
  local Boot = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = Boot and Boot.active
  local f = events and events.f
  if not (s and f and s.field and s.field:field() == f) then return false end
  if not M.owned(s.store) then return false end
  if M.busyT and now() - M.busyT < M.A_GUARD then M.stats.aGuarded = (M.stats.aGuarded or 0) + 1; return false end
  local OP = package.loaded["src.colosseum.plus.ux.ObjectPrompts"]
  if OP and OP.aTarget then
    local ok, tg = pcall(OP.aTarget, s, f, OP.state and OP.state.f == f and OP.state.entries or {})
    if ok and tg then M.stats.aTaken = (M.stats.aTaken or 0) + 1; return false end
  end
  local Ou = package.loaded["src.colosseum.plus.outpost.Outpost"]
  if Ou and Ou.wantsA then local ok, w = pcall(Ou.wantsA, f); if ok and w then M.stats.aBuild = (M.stats.aBuild or 0) + 1; return false end end
  if not M.canJump(s, f) then return false end
  M.stats.aJumps = (M.stats.aJumps or 0) + 1
  return M.request(s, "A") and true or false
end
-- jump2: on a road jump block's top (a sea stack, a pier) the water below is not "in front" of Wes: HmObstacles.facing
-- (wrapped once) gives no SURF ask there - A jumps / opens the find instead (played: the lagoon's last stack asked SURF)
function M.onJumpTop(p)
  local cur = Blocks.cur
  if not (p and cur and cur.blocks) then return false end
  for _, b in ipairs(cur.blocks) do if math.abs((p.y or 0) - b.top) <= 1.5 and Blocks.inside(b, p.x, p.z) then return true end end
  return false
end
function M.installFacing()
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  if not (HO and HO.facing) or HO._j2facing then return end
  HO._j2facing = true
  local o = HO.facing
  HO.facing = function(st, p, ...)
    local r = o(st, p, ...)
    if r and (r.kind == "water" or r.kind == "deep") and M.onJumpTop(p) then return nil end
    return r
  end
end
function M.installA()
  pcall(M.installFacing)
  local E = package.loaded["src.colosseum.field.FieldEvents"]
  if not (E and E.pressA) then return end
  if not M._aWrap then
    M._aWrap = function(self, ...)
      local prev = M._aPrev
      local r = prev and prev(self, ...)
      if r then return r end
      local ok, j = pcall(M.aJump, self)
      if ok and j then return true end
      return r
    end
  end
  -- cpwreck6: wrap ONCE per FieldEvents table. (Re-wrapping every tick put _aWrap back on top whenever another module wrapped
  -- pressA after it - follow/Follow installs on the first tick with a player, which in a NEW GAME comes after the opening -
  -- and then _aWrap -> that wrapper -> _aWrap ... : a stack overflow on every A press in the field.)
  if E.pressA ~= M._aWrap and M._aE ~= E then M._aPrev = E.pressA; E.pressA = M._aWrap; M._aE = E end
end

-- jump2: no pad BUTTON jumps (LB is BUILD's THROW, RB its swing, X its menu, Y FLY, L3 / R3 its cycles): kept for the hook
function M.gamepadpressed(session, b)
  do local okG, took = pcall(function() return require("src.colosseum.plus.glide.Glide1").pad(session, b) end); if okG and took then return true end end -- glide1
  if not M.PAD[b] then return false end
  return M.request(session, "pad") and true or false
end

-- jump2: THE PAD JUMP = a quick TAP of the LEFT TRIGGER (GameCube L / Xbox LT; the touch overlay's L the same way). Held
-- longer, LT zooms the camera out as before. While a tap may still become a jump (M.LT_TAP s) the triggers' zoom is held
-- (PadInput41.triggersOwned, wrapped once - RideInput9's own answer kept), so a jump does not nudge the camera.
M.LT_TAP = 0.28
M.LT_ON, M.LT_OFF = 0.55, 0.25
local function ltValue()
  local ok, list = pcall(love.joystick.getJoysticks)
  local v = 0
  for _, j in ipairs(ok and list or {}) do
    local okP, pad = pcall(j.isGamepad, j)
    if okP and pad then local okA, a = pcall(j.getGamepadAxis, j, "triggerleft"); if okA and a and a > v then v = a end end
  end
  if M.injectLT then v = math.max(v, M.injectLT) end
  return v
end
M.ltValue = ltValue
function M.ownTriggers()
  local PI = package.loaded["src.colosseum.PadInput41"]
  if not PI then return end
  if not M._ownWrap then M._ownWrap = function() if M.ltOwn then return true end; local p = M._ownPrev; return p and p() or false end end
  if PI.triggersOwned ~= M._ownWrap then M._ownPrev = PI.triggersOwned; PI.triggersOwned = M._ownWrap end
end
function M.ltTick(session, f, dt)
  M.ownTriggers()
  local v = ltValue()
  local L = M.lt
  if not L then
    if v >= M.LT_ON and M.owned(session.store) and not riding(f) and M.canJump(session, f) then
      M.lt = { t = 0 }
      M.ltOwn = true
    end
    return
  end
  L.t = L.t + dt
  if v <= M.LT_OFF then
    M.lt, M.ltOwn = nil, false
    if L.t <= M.LT_TAP then M.stats.ltTaps = (M.stats.ltTaps or 0) + 1; M.request(session, "trigger") end
  elseif L.t > M.LT_TAP then
    M.ltOwn = false -- a hold: the camera zooms out as before (no jump on release)
    L.hold = true
  end
end

-- the touch JUMP button (nil when not shown; with the GameCube touch overlay on screen its L does the jump instead)
function M.button(session, f)
  if not (f and f.events and f.layout) then return nil end
  local I13 = package.loaded["src.colosseum.front.Input13"]
  if I13 and I13.overlayShown and I13.overlayShown() and not M.SHOW_BUTTON then return nil end
  local okI, CI = pcall(require, "src.colosseum.ColoInput9")
  if not (okI and CI.touchUi and CI.touchUi()) and not M.SHOW_BUTTON then return nil end
  do local okB, HB = pcall(require, "src.colosseum.plus.ux.HudBlock"); if okB and HB.up(f) then return nil end end -- hud2: not over the pause menu / a full-screen menu
  if not M.useful(session, f) then return nil end
  local L = f:layout()
  local okA, a = pcall(f.events.aButton, f.events, L)
  local r = math.floor(40 * L.u)
  local ax, ay = L.view.x + L.view.w - math.floor(46 * L.u) * 2.6, L.view.y + L.view.h - math.floor(46 * L.u) * 2.6
  if okA and a and a.x > -9000 then ax, ay = a.x, a.y end
  return { x = ax - r * 2.6, y = ay + r * 0.1, w = r * 2, h = r * 2, r = r }
end

-- in or near a jump area, on foot, the boots owned, the field free
function M.useful(session, f)
  if not (M.canJump(session, f)) then return false end
  local _, near = areasOf(f)
  if not near then return false end
  return (near(f.player.x, f.player.z, M.NEAR))
end

function M.touchpressed(session, id, x, y)
  do local okG, took = pcall(function() return require("src.colosseum.plus.glide.Glide1").touch1(session, x, y) end); if okG and took then return true end end -- glide1
  local f = session and session.field and session.field:field()
  local b = M.button(session, f)
  if not b then return false end
  local dx, dy = x - (b.x + b.r), y - (b.y + b.r)
  if dx * dx + dy * dy > (b.r * 1.15) ^ 2 then return false end
  return M.request(session, "touch") and true or false
end

-- ---- drawing (PlusBoot.draw's "-- jump1" line): the dust, the touch button, the prompt --------------------------------
local function project(f, L, x, y, z)
  local m = f and f.viewProj
  if not (m and L and L.view) then return nil end
  local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
  local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
  local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
  if cw <= 0.01 then return nil end
  local nx, ny = cx / cw, cy / cw
  if nx < -1.3 or nx > 1.3 or ny < -1.3 or ny > 1.3 then return nil end
  local v = L.view
  return v.x + (nx * 0.5 + 0.5) * v.w, v.y + (0.5 - ny * 0.5) * v.h, cw
end
M.project = project

function M.draw(session)
  local f = session and session.field and session.field:field()
  if not (f and f.layout) then return end
  do local okG, eG = pcall(function() require("src.colosseum.plus.glide.GlideLook1").draw(session) end); if not okG then M.glideDrawError = tostring(eG) end end -- glide1: the stamina ring, the GLIDE button
  local g = love.graphics
  local L = f:layout()
  local FX9 = package.loaded["src.colosseum.plus.fx.FieldFx"] -- cpfxp1: the dust was painted in the 3D pass (behind walls and people too)
  if FX9 and FX9.jumpFrame then FX9.jumpFrame = nil
  elseif #M.parts > 0 and f.viewProj then
    local img
    local FW = package.loaded["src.colosseum.follow.Follow"]
    if FW and FW.smokeImage then local okI, im = pcall(FW.smokeImage); if okI then img = im end end
    g.push("all")
    local dust = M.DUST or { 0.84, 0.76, 0.62 }
    for _, q in ipairs(M.parts) do
      local sx, sy, w = project(f, L, q.x, q.y, q.z)
      if sx then
        local k = q.age / q.life
        local size = q.size * (1 + k * 1.8) * (L.view.h / max(1, w)) * 1.2
        local a = (1 - k) * (1 - k) * 0.5
        g.setColor(dust[1], dust[2], dust[3], a)
        if img then g.draw(img, sx, sy, 0, size / img:getWidth() * 2, size / img:getHeight() * 2, img:getWidth() / 2, img:getHeight() / 2)
        else g.circle("fill", sx, sy, size) end
      end
    end
    g.pop()
  end
  local pv = M.preview
  if pv and f.viewProj then
    -- the landing mark: a ring on the floor (projected), two strokes
    local pts = {}
    for i = 0, 16 do
      local a = i / 16 * math.pi * 2
      local sx, sy = project(f, L, pv.x + cos(a) * 5, pv.y + 0.4, pv.z + sin(a) * 5)
      if not sx then pts = nil; break end
      pts[#pts + 1] = sx; pts[#pts + 1] = sy
    end
    if pts and #pts >= 6 then
      g.push("all")
      local pulse = 0.75 + 0.25 * math.sin((love.timer and love.timer.getTime() or 0) * 6)
      g.setLineWidth(math.max(2, 3 * L.u))
      g.setColor(0.05, 0.04, 0.02, 0.45 * pulse); g.line(pts)
      if pv.level then g.setColor(0.98, 0.7, 0.2, 0.9 * pulse) else g.setColor(1, 0.97, 0.86, 0.6 * pulse) end
      g.setLineWidth(math.max(1.5, 2 * L.u)); g.line(pts)
      g.pop()
      M.previewShown = (M.previewShown or 0) + 1
    end
  end
  local b = M.button(session, f)
  if b then
    g.push("all")
    local cx, cy = b.x + b.r, b.y + b.r
    g.setColor(0.08, 0.08, 0.1, 0.45); g.circle("fill", cx + 2, cy + 3, b.r)
    g.setColor(0.95, 0.72, 0.18, 0.88); g.circle("fill", cx, cy, b.r)
    g.setColor(1, 1, 1, 0.9); g.setLineWidth(max(2, b.r * 0.08)); g.circle("line", cx, cy, b.r)
    -- an up-arrow over the word
    local s = b.r * 0.32
    g.polygon("fill", cx, cy - b.r * 0.62, cx - s, cy - b.r * 0.62 + s, cx + s, cy - b.r * 0.62 + s)
    local fnt = f.font and f:font(math.max(10, math.floor(b.r * 0.42))) or g.getFont()
    g.setFont(fnt)
    g.setColor(0.12, 0.08, 0.02, 1)
    g.printf("JUMP", b.x, cy - fnt:getHeight() * 0.35, b.w, "center")
    g.pop()
    M.buttonShown = (M.buttonShown or 0) + 1
  elseif M.useful(session, f) then
    -- keyboard / pad: a small prompt while Wes is near a jump area
    g.push("all")
    local fnt = f.font and f:font(math.floor(13 * L.u)) or g.getFont()
    g.setFont(fnt)
    local I13 = package.loaded["src.colosseum.front.Input13"]
    local txt = M.PROMPT or ((I13 and I13.overlayShown and I13.overlayShown()) and "L  JUMP" or "J / LT tap  JUMP")
    local tw = fnt:getWidth(txt) + 18 * L.u
    local x, y = L.view.x + 14 * L.u, L.view.y + L.view.h - 40 * L.u
    g.setColor(0.05, 0.05, 0.07, 0.55); g.rectangle("fill", x, y, tw, fnt:getHeight() + 10 * L.u, 6, 6)
    g.setColor(1, 0.85, 0.35, 0.95); g.print(txt, x + 9 * L.u, y + 5 * L.u)
    g.pop()
    M.promptShown = (M.promptShown or 0) + 1
  end
end

return M
