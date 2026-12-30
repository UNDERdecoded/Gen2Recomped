-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 44: RUI FOLLOWS WES THE GAME'S WAY (user report: she walks through
-- walls). The port's follow (FieldCutscene.followPartner) slid her straight
-- at Wes every frame with no collision at all, and placed her behind Wes on
-- a room entry without asking the room whether that spot was inside a wall.
--
-- Read in start.dol (USA). The player and the partner are two slots of a
-- 0x20-byte table at 0x80426BD0 (native 126 = 0x8012F008 turns the follow
-- on / off for a slot and, on, makes the partner LOOK AT the player:
-- 0x80188F78 -> 0x80188FA0 (0, 100)); the table also holds a TRAIL of the
-- leader's positions: 20 points of 12 bytes at +0x4C, head index +0x44,
-- count +0x48. The per-frame field native 31 (0x8012EBD4) runs the partner
-- slot through 0x8012DE94:
--   * 0x8012D7F0 STEERING, with D = the slot's follow distance (+0x08) and
--     the newest trail point T: when there is no trail point, or Wes is no
--     farther than T, or Wes is within D (+0.01): go straight at Wes, by at
--     most one step, stopping D short of him (and step back when closer than
--     the minimum); otherwise go toward T (at most one step a frame), and if
--     that step would cross the circle of radius D round Wes, only up to it
--     (0x8012D39C intersects the segment with the circle).
--   * 0x8012CA84 turns that vector into a move like the stick's: facing and
--     speed (0x8018805C), then the character mover 0x801887D8 - the same
--     mover as Wes's, so the room's walls hold her as they hold him.
--   * STUCK: when she is 100 units or more from Wes (-0x65F0) a 300-frame
--     timer (slot +0x10 = 0x12C) runs down; at zero, unless she is on view
--     (0x800E3C64), she is put on the newest trail point that passes the
--     check (newest first, 20 at most), and the timer starts again.
-- The port now: Wes's trail (20 points), the same steering, her move through
-- the player's own collision (Field:tryMove's rules: walls, characters, a
-- walkable floor within a step), the 100-unit / 5 s trail warp, a room-entry
-- spot behind Wes only where the room lets her stand (else beside / on Wes).
-- From the code too: the trail's spacing (the player's update 0x8012E7B8
-- adds a point once Wes is 12.0 from the newest, 0x8012EB30..0x8012EBA8)
-- and D = 12.0 (native 126 writes the follower slot's +0x08, 0x8012F1C8).
-- RECONSTRUCTED: her speed (the stick mover's speed from the
-- distance: the walk speed, the run speed past 2.5 D - Path44's speeds from
-- the code), the on-view test (the port warps when she is off the camera's
-- 100-unit reach, i.e. always after the 5 s).
--
-- No game data here.

local M = {}
M.stats = { steps = 0, blocked = 0, trailWarps = 0, entryFixes = 0, direct = 0, viaTrail = 0 }
M.ENABLED = true
M.TRAIL = 20          -- 0x80426BD0 +0x4C: 20 points
M.TRAIL_STEP = 12     -- 0x8012EB30: a new point once Wes is 12.0 (-0x65CC) from the last one
M.GAP = 12            -- 0x8012F1C8: native 126 sets the follower slot's distance (+0x08) to 12.0 (a second follower 24)
M.STUCK_DIST = 100    -- -0x65F0
M.STUCK_TIME = 300 / 60 -- 0x12C frames
M.CLEAR_TRAIL = true  -- r49: newest trail point she can walk to straight (models r9's proposal)
M.WALK_ONLY = true    -- r49: from code (the stick cap 1.0): walk, never run
M.MIN_GAP = 9.0       -- story70 FROM CODE (was 6, RECONSTRUCTED): 0x8012DB94 - closer than sda2 -0x65F4 = 9.0 she steps back by min(9 - d, step) / 9.0 of the vector
M.CODE60 = true       -- story60: 1.0 unit a frame (0x8012D7F0's step), the clip by the distance moved (0x801887D8)
M.STEP60 = 1.0

local function hyp(x, z) return math.sqrt(x * x + z * z) end

-- can a body (r, h) stand at (x, y, z) in the field? returns the floor y or nil
function M.standAt(f, x, y, z, r, h)
  local coll = f.coll
  if not coll then return y end
  local FC = require("src.colosseum.field.FieldCollision")
  local px, pz = coll:pushWalls(x, y, z, r, h)
  if math.abs(px - x) + math.abs(pz - z) > 0.25 then return nil end
  local fy, t = coll:floorAt(x, z, y + (FC.STEP or 6), (FC.STEP or 6) * 2)
  if not fy then return nil end
  if FC.walkable and t and not FC.walkable(t) then return nil end
  return fy
end

-- r49 (models r9's proposal, 0x8012D39C / 0x8012EB30): the game's trail lies on Wes's own path, so Rui steers to
-- the NEWEST trail point she can walk to in a straight line (every few units a body can stand there, no step up or
-- down past the step height); when it is round a balustrade or a ring stair's rail, the next older one.
M.CLEAR_STEP = 3
function M.segmentClear(f, pa, t)
  if not (f and f.coll) then return true end
  local dx, dz = t.x - pa.x, t.z - pa.z
  local d = hyp(dx, dz)
  local n = math.max(1, math.ceil(d / M.CLEAR_STEP))
  local y = pa.y or 0
  local FC = require("src.colosseum.field.FieldCollision")
  local stepH = (FC.STEP or 6)
  for i = 1, n do
    local u = i / n
    local fy = M.standAt(f, pa.x + dx * u, y, pa.z + dz * u, (pa.radius or 4) * 0.75, pa.height or 17)
    if not fy or math.abs(fy - y) > stepH then return false end
    y = fy
  end
  return true
end
M.REACHED65 = 2.0 -- story65: she stands on the picked point -> the next newer one (Wes walked that leg)
-- story66 (REACHED65 still stalled her in the app: t66a D4_tower_2F 14.0,99.0, c66a / c65a M1_stadium_1F 12.9,50.5 -
-- she flipped between the clear point she stood on and the next one, or pushed into the post for good). FROM CODE
-- (0x8012D7F0, 0x8012D8B0..0x8012D8E8): T is the trail's NEWEST point - entry (head +0x44 - 1) mod 20, the head being
-- the next write (0x8012EB60..0x8012EB88) - with no reachability test. M.HYBRID66: steer to T as the game does; only
-- while she is held by a wall (a move that went < 20% of its length, within the last M.BLK66 s) she takes Wes's own
-- path instead: the trail point after the one nearest to her (RECONSTRUCTED: the port's mover slides less than
-- 0x8010EFE4's 10 push-outs, and the game's 100-unit / 300-frame warp only helps far away).
M.HYBRID66 = true
M.BLK66 = 0.5
function M.crumb66(pa, trail)
  local j, bd = #trail, math.huge
  for q, t in ipairs(trail) do
    local d = (t.x - pa.x) ^ 2 + (t.z - pa.z) ^ 2
    if d < bd then j, bd = q, d end
  end
  return trail[math.min(j + 1, #trail)]
end
-- story67 (y67c, Agate M3_out: crumb66 stalled her ~4 s at a corner, -146.8,-14.8, and off-line at -102,32.6 against
-- a slope's wall - the point after the nearest lay round the corner too). RECONSTRUCTED: while a wall holds her, the
-- NEWEST trail point from the nearest one on that she can walk to straight (M.segmentClear); none clear -> crumb66.
M.CRUMB67 = false -- off: y67l (on) stalled the same as y67c; kept for the next round's probe
function M.crumb67(f, pa, trail)
  local j, bd = #trail, math.huge
  for q, t in ipairs(trail) do
    local d = (t.x - pa.x) ^ 2 + (t.z - pa.z) ^ 2
    if d < bd then j, bd = q, d end
  end
  for q = #trail, j + 1, -1 do
    if M.segmentClear(f, pa, trail[q]) then M.stats.crumb67 = (M.stats.crumb67 or 0) + 1; return trail[q] end
  end
  return trail[math.min(j + 1, #trail)]
end
function M.pickTrail(f, pa, trail)
  for i = #trail, 1, -1 do
    if M.segmentClear(f, pa, trail[i]) then
      M.stats.pickAge = #trail - i
      -- story65 (D4_tower_2F: Rui stood at the stair's newel post while Wes went up): the game steers to the newest
      -- point (0x8012D7F0, no clear test; the mover slides her along the walls). RECONSTRUCTED: r49's clear test stopped her for
      -- good on the newest CLEAR point once the newer ones lay round a post; from there she takes Wes's own next leg.
      if M.REACHED65 and i < #trail and hyp(trail[i].x - pa.x, trail[i].z - pa.z) <= M.REACHED65 then
        M.stats.nextLeg65 = (M.stats.nextLeg65 or 0) + 1
        return trail[i + 1]
      end
      return trail[i]
    end
  end
  return trail[#trail]
end

-- the trail: Wes's positions, newest last
function M.record(st, p)
  local tr = st.trail
  local last = tr[#tr]
  if not last or hyp(p.x - last.x, p.z - last.z) >= M.TRAIL_STEP then
    tr[#tr + 1] = { x = p.x, y = p.y, z = p.z }
    if #tr > M.TRAIL then table.remove(tr, 1) end
  end
end

-- 0x8012D7F0: the wanted move (dx, dz) for this frame, `step` = most per frame
function M.steer(pa, p, trailPt, D, step)
  local lx, lz = p.x - pa.x, p.z - pa.z
  local dl = hyp(lx, lz)
  local dt = trailPt and hyp(pa.x - trailPt.x, pa.z - trailPt.z) or 0
  if not trailPt or dl <= dt or dl <= D + 0.01 then
    local k = 0
    if dl > D + 0.01 then k = math.min(dl - D, step) / dl
    elseif dl < M.MIN_GAP and dl > 1e-4 then k = -math.min(M.MIN_GAP - dl, step) / M.MIN_GAP end
    return lx * k, lz * k, "direct"
  end
  local vx, vz = trailPt.x - pa.x, trailPt.z - pa.z
  local dv = hyp(vx, vz)
  if dv > step then vx, vz = vx / dv * step, vz / dv * step end
  -- 0x8012D39C: stop where the step crosses the circle of radius D round Wes
  local ex, ez = pa.x + vx - p.x, pa.z + vz - p.z
  if hyp(ex, ez) < D then
    local a = vx * vx + vz * vz
    local bx, bz = pa.x - p.x, pa.z - p.z
    local b = 2 * (bx * vx + bz * vz)
    local c = bx * bx + bz * bz - D * D
    local disc = b * b - 4 * a * c
    if a > 1e-8 and disc >= 0 then
      local t = (-b - math.sqrt(disc)) / (2 * a)
      if t >= 0 and t <= 1 then vx, vz = vx * t, vz * t end
    end
  end
  return vx, vz, "trail"
end

-- one move of the partner through the player's own collision rules (Field:tryMove)
function M.tryMove(f, pa, mx, mz)
  local coll = f.coll
  local nx, nz = pa.x + mx, pa.z + mz
  local r, h = pa.radius or 4, pa.height or 17
  if coll then nx, nz = coll:pushWalls(nx, pa.y, nz, r, h) end
  local p = f.player
  local others = {}
  for _, n in ipairs(f.npcs or {}) do others[#others + 1] = n end
  if p then others[#others + 1] = p end
  for _, n in ipairs(others) do
    if n ~= pa then
      local dx, dz = nx - n.x, nz - n.z
      local rr = r + (n.radius or 4) - (n == p and 1 or 0)
      local d2 = dx * dx + dz * dz
      if d2 < rr * rr and math.abs((n.y or 0) - pa.y) < h then
        local d = math.sqrt(d2)
        if d < 1e-4 then dx, dz, d = 1, 0, 1 end
        nx, nz = n.x + dx / d * rr, n.z + dz / d * rr
      end
    end
  end
  if coll then
    -- the characters' push may have put her into a wall again: walls win
    nx, nz = coll:pushWalls(nx, pa.y, nz, r, h)
    local FC = require("src.colosseum.field.FieldCollision")
    local y, t = require("src.colosseum.field.Floor72").floor(coll, nx, nz, pa.y) -- story73 (field/Floor72; was FC.STEP or 6)
    if not y or (FC.walkable and t and not require("src.colosseum.field.Floor72").ok(coll, t)) then return false end -- story72 (field/Floor72)
    pa.y = y
  end
  pa.x, pa.z = nx, nz
  return true
end

-- a spot near Wes where she can stand: behind him first, then round him, else his own spot
function M.placeNear(f, pa, p, gap)
  local r = math.rad(p.facing or 0)
  local tries = { 180, 135, 225, 90, 270, 45, 315, 0 }
  for _, g in ipairs({ gap, gap * 0.6 }) do
    for _, off in ipairs(tries) do
      local a = r + math.rad(off)
      local x, z = p.x + math.sin(a) * g, p.z + math.cos(a) * g
      local y = M.standAt(f, x, p.y, z, pa.radius or 4, pa.height or 17)
      if y and math.abs(y - p.y) < 13 then pa.x, pa.y, pa.z = x, y, z; return true end
    end
  end
  pa.x, pa.y, pa.z = p.x, p.y, p.z
  return false
end

function M.state(cut)
  local st = cut._p44state
  if not st or st.room ~= (cut.f.rec and cut.f.rec.archive) then
    st = { trail = {}, stuckT = 0, room = cut.f.rec and cut.f.rec.archive }
    cut._p44state = st
  end
  return st
end

-- the follow, one frame (replaces C.followPartner)
function M.follow(cut, pa, dt)
  local f = cut.f
  local p = f.player
  if not (p and pa) then return end
  local C = require("src.colosseum.field.FieldCutscene")
  local Actor = require("src.colosseum.field.FieldActor")
  local st = M.state(cut)
  M.record(st, p)
  local D = M.GAP
  local dl = hyp(p.x - pa.x, p.z - pa.z)
  -- STUCK (0x8012E0DC..0x8012E368): 100+ units away for 300 frames -> the newest trail point she can stand on
  if dl >= M.STUCK_DIST then
    st.stuckT = st.stuckT + dt
    if st.stuckT >= M.STUCK_TIME then
      st.stuckT = 0
      local placed = false
      for i = #st.trail, 1, -1 do
        local t = st.trail[i]
        local y = M.standAt(f, t.x, t.y, t.z, pa.radius or 4, pa.height or 17)
        if y and hyp(t.x - p.x, t.z - p.z) >= D * 0.5 then pa.x, pa.y, pa.z = t.x, y, t.z; placed = true; break end
      end
      if not placed then M.placeNear(f, pa, p, D) end
      M.stats.trailWarps = M.stats.trailWarps + 1
      return
    end
  else
    st.stuckT = 0
  end
  -- speed: walk, run when far behind (Path44's speeds from the table strides; else the clips')
  local role = dl > D * 2.5 and "run" or "walk"
  if M.WALK_ONLY then role = "walk" end -- r49: 0x8012CA84 caps the partner's stick at 1.0 (0x8012CCB4..CC4): she never runs
  local P44 = require("src.colosseum.field.Path44")
  local w, r = P44.speeds(pa)
  local speed
  if w then speed = (role == "run" and r or w) * 60
  else
    local ci = Actor.roleClip(pa.m, pa.crow, role)
    speed = (ci and Actor.clipSpeed(pa.m, ci)) or Actor.DEFAULT_SPEED[role] or 30
  end
  -- story60 (user bug: she walked and fell far behind): 0x8012D7F0's step is 1.0 unit x the frame count
  -- (-0x5DA0(r13)+0x54) - she moves up to 1.0 unit a frame; 0x8012CA84 hands that distance to the mover
  -- 0x801887D8, whose normalised speed (walk +0x34 / run +0x38 of her object) picks the clip: idle < 0.4, walk
  -- < 1.5, else RUN (Path44's rule). The stick cap of 1.0 is this 1.0 unit, not "walk only" (round 49's reading).
  if M.CODE60 and w and r then speed = M.STEP60 * 60 end
  do local RS = package.loaded["src.colosseum.plus.shoes.RunShoes"]; if RS and RS.active then speed = speed * RS.SPEED end end -- shoes1: Rui keeps up with the RUNNING SHOES
  local tp = st.trail[#st.trail]
  if M.HYBRID66 then -- story66
    if tp and (st.blk66 or 0) > 0 then tp = M.CRUMB67 and M.crumb67(f, pa, st.trail) or M.crumb66(pa, st.trail); M.stats.crumb66 = (M.stats.crumb66 or 0) + 1 end -- story66 (story67: crumb67)
  elseif M.CLEAR_TRAIL and tp then tp = M.pickTrail(f, pa, st.trail) end -- r49
  local mx, mz, how = M.steer(pa, p, tp, D, speed * dt)
  local len = hyp(mx, mz)
  if len < 0.02 then
    if pa.role == "walk" or pa.role == "run" then pa:setRole("idle") end
    return
  end
  if how == "trail" then M.stats.viaTrail = M.stats.viaTrail + 1 else M.stats.direct = M.stats.direct + 1 end
  if (mx * (p.x - pa.x) + mz * (p.z - pa.z)) < 0 and how == "direct" then
    pa.facing = math.deg(math.atan2(p.x - pa.x, p.z - pa.z)) -- stepping back: still facing Wes
  else
    pa.facing = math.deg(math.atan2(mx, mz))
  end
  if M.CODE60 and w and r and dt > 0 then role = P44.role(P44.normalised(len / (dt * 60), w, r)) end -- story60: the clip from the distance moved this frame
  if pa.role ~= role then pa:setRole(role) end
  local x0, z0 = pa.x, pa.z
  if not M.tryMove(f, pa, mx, mz) then M.stats.blocked = M.stats.blocked + 1 end
  if hyp(pa.x - x0, pa.z - z0) < len * 0.2 then M.stats.blocked = M.stats.blocked + 1
    if M.HYBRID66 then st.blk66 = M.BLK66 end -- story66
  elseif M.HYBRID66 and (st.blk66 or 0) > 0 then st.blk66 = math.max(0, st.blk66 - (dt or 0)) end -- story66
  M.stats.steps = M.stats.steps + 1
end

function M.install()
  local C = require("src.colosseum.field.FieldCutscene")
  if C._partner44 then return end
  C._partner44 = true
  local oFollow = C.followPartner
  function C:followPartner(pa, dt)
    if not M.ENABLED then return oFollow(self, pa, dt) end
    return M.follow(self, pa, dt)
  end
  -- the room entry: the spot behind Wes only where the room lets her stand
  local oAfter = C.afterLoad
  function C:afterLoad(...)
    local r = oAfter(self, ...)
    if M.ENABLED then
      local f = self.f
      local pa, p = f and f.partner, f and f.player
      if pa and p and self:partnerShown() then
        local ok = M.standAt(f, pa.x, pa.y, pa.z, pa.radius or 4, pa.height or 17)
        if not ok then M.placeNear(f, pa, p, M.GAP); M.stats.entryFixes = M.stats.entryFixes + 1 end
      end
      self._p44state = nil
    end
    return r
  end
end

return M
