-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B (2026-12-21; user: "the doorways are proper doorways with animated doors"): THE WALK-IN SEQUENCE on a +
-- door that wears the game's own door panel (`look`, hm/HmDoor) and opts in with `stepIn = true`:
--   Wes walks up to the door -> STOPS in front of it (input held, facing the door) -> the panel plays its OPEN clip
--   with the door sound (0x44, as hm/HmDoor) -> once the clip has ended Wes WALKS IN on his own (a walking step
--   toward the door's warp circle) -> the + door's own warp (PlusField) takes him to the next room.
-- Pad, keyboard and touch all reach it the same way (walking up to the door); nothing to press. A door whose `when`
-- does not hold (a locked gym) is left to PlusField's locked lines. Every wait has a cap; the held input is released on
-- any room change, on a cap, or when the panel is gone.
-- Data only from the room record; the panel is HmDoor's actor (BY REFERENCE, the player's cache).

local M = {}
M.STOP_R = 31          -- u from the door's PANEL where Wes stops (r2: the panel, not the trigger - HmDoor shuts a panel
                       -- farther than 34 u, and opens one nearer than 26 by itself: we come first, inside its keep-open range)
M.FACE_DEG = 75        -- he must be heading at the door within this (walking past does not stop him)
M.OPEN_CAP = 1.2       -- s at most for the open clip (then he walks in while it finishes)
M.WALK_CAP = 3.5       -- s at most for the walk in
M.HARD_CAP = 8         -- r2: s at most for the whole sequence, a busy field included
M.stats = { started = 0, opened = 0, walked = 0, capped = 0 }
M.state = nil          -- { rec, door, phase = "open" | "walk", t, auto }

local function angDiff(a, b) local d = (b - a) % 360; if d > 180 then d = d - 360 end; return d end
M.angDiff = angDiff

-- small1 (PYRITE-ROOMCLASH-1: GYM 1's door in Pyrite sits by the walk out of the yard; 31 u + any heading within
-- 75 deg pulled Wes in when he only walked past): the pull asks for INTENT - Wes must be
--   * in FRONT of the door (the side away from its panel: the panel stands behind the warp circle, door - panel =
--     the door's outward face; a door with no usable panel offset skips the two face tests),
--   * heading INTO it (within INTO_DEG of straight in through the face), and
--   * AIMED at it (his walking line passes within the warp circle + AIM_PAD of its centre, the door ahead of him),
--   * for DWELL s in a row (one frame of stick wobble or a turn does not count).
-- Walking past along a path in front of a door fails the aim / into tests; walking up to it on purpose passes them
-- from the full STOP_R. M.SMALL1 = false (or CPLUS_SMALL1=0): the old 31 u / 75 deg test.
M.SMALL1 = os.getenv("CPLUS_SMALL1") ~= "0"   -- small1
M.INTO_DEG = 60      -- small1
M.AIM_PAD = 4        -- small1: u past the warp circle's radius
M.DWELL = 0.12       -- small1: s
M.dwell = {}         -- small1: door id -> s the intent has held
-- small1: the door's outward face as a unit vector (x, z), or nil
function M.faceOf(d)
  local lk = d and d.look
  if not (lk and lk.x and lk.z and d.x and d.z) then return nil end
  local nx, nz = d.x - lk.x, d.z - lk.z
  local l = math.sqrt(nx * nx + nz * nz)
  if l < 0.5 then return nil end
  return nx / l, nz / l
end
-- small1: does Wes (p: x, z, facing) mean to walk into door d?  (pure; no clocks)  -> bool, why
function M.intent(p, d)
  local dx, dz = d.x - p.x, d.z - p.z
  local dist = math.sqrt(dx * dx + dz * dz)
  local h = math.rad(p.facing or 0)
  local hx, hz = math.sin(h), math.cos(h)
  local ahead = dx * hx + dz * hz
  if ahead <= 0 then return false, "behind" end
  local miss = math.abs(dx * hz - dz * hx)
  if miss > (d.r or 10) + M.AIM_PAD then return false, "aim" end
  local nx, nz = M.faceOf(d)
  if nx then
    if (p.x - d.x) * nx + (p.z - d.z) * nz <= 0 then return false, "side" end
    -- straight in = against the outward face
    if -(hx * nx + hz * nz) < math.cos(math.rad(M.INTO_DEG)) then return false, "into" end
  end
  return true, "ok", dist
end

local function panelOf(d)
  local HD = package.loaded["src.colosseum.plus.hm.HmDoor"]
  local st = HD and HD.state
  for _, e in ipairs(st and st.list or {}) do if e.def == d or (e.def and e.def.id == d.id) then return e.a, e end end
  return nil
end

-- is the straight walk from Wes to the door's circle free (a shut puzzle gate / a person in the way: no stop, no walk-in)?
function M.pathClear(f, p, d)
  local coll = f.coll
  if not (coll and coll.pushWalls) then return true end
  local dx, dz = d.x - p.x, d.z - p.z
  local dist = math.sqrt(dx * dx + dz * dz)
  local stop = math.max(0, dist - (d.r or 10))
  local n = math.max(1, math.ceil(stop / 4))
  for i = 1, n do
    local t = (i / n) * stop / math.max(dist, 1e-3)
    local x, z = p.x + dx * t, p.z + dz * t
    local ok, ox, oz = pcall(coll.pushWalls, coll, x, p.y or 0, z, 3, 17)
    if ok and ox and ((ox - x) ^ 2 + (oz - z) ^ 2) > 0.5 then return false end
  end
  return true
end

local function release(f)
  local s = M.state
  if s and f and f.autoMove == s.auto then f.autoMove = nil end
  M.state = nil
end
M.release = release

-- camera-relative stick values that walk Wes along world direction (wx, wz) (Field:update's own basis)
function M.stick(yaw, wx, wz)
  local fx, fz = -math.sin(yaw), -math.cos(yaw)
  local rx, rz = math.cos(yaw), -math.sin(yaw)
  return wx * rx + wz * rz, wx * fx + wz * fz
end

-- per frame (PlusField, before the door warp check): pf = the PlusField session object, set = the room's record
function M.update(pf, f, set, dt)
  local s = M.state
  if s and (not f or f.rec ~= s.rec or not f.player) then M.stats.last = "room"; release(f); return end
  if not (f and f.player and set) then return end
  local p = f.player
  if s then
    s.all = (s.all or 0) + (dt or 1 / 60)
    if s.all >= M.HARD_CAP then M.stats.capped = M.stats.capped + 1; M.stats.last = "hard cap"; release(f); return end -- r2: never holds Wes for good (a scene that never ends)
    if f.events and f.events.busy and f.events:busy() then return end -- (a text box / scene holds the field: the clocks wait)
    s.t = s.t + (dt or 1 / 60)
    local a = s.a
    if not a or a.hidden then M.stats.capped = M.stats.capped + 1; M.stats.last = "panel gone"; release(f); return end
    if s.phase == "open" then
      p.facing = s.face
      if a.state == "open" or s.t >= M.OPEN_CAP then
        if s.t >= M.OPEN_CAP and a.state ~= "open" then M.stats.capped = M.stats.capped + 1 end
        M.stats.opened = M.stats.opened + 1
        s.phase, s.t = "walk", 0
        local dx, dz = s.d.x - p.x, s.d.z - p.z
        local l = math.sqrt(dx * dx + dz * dz); if l < 1e-3 then dx, dz, l = 0, -1, 1 end
        local ix, iy = M.stick(f.camYaw or 0, dx / l, dz / l)
        s.auto[1], s.auto[2], s.auto[3], s.auto[4] = ix, iy, 1, false -- r2: at Wes's own run (the walk pace took 2 s+ and could run out its cap)
        s.walkCap = math.max(M.WALK_CAP, l / 12 + 1.5) -- r2: the cap scales with the distance left
        M.stats.walked = M.stats.walked + 1
      end
    elseif s.phase == "walk" then
      -- steer at the door's centre each frame (the camera may turn); the + door's warp ends it (a room change)
      local dx, dz = s.d.x - p.x, s.d.z - p.z
      local l = math.sqrt(dx * dx + dz * dz)
      if l > 1e-3 then local ix, iy = M.stick(f.camYaw or 0, dx / l, dz / l); s.auto[1], s.auto[2] = ix, iy end
      if s.t >= (s.walkCap or M.WALK_CAP) then M.stats.capped = M.stats.capped + 1; M.stats.last = "walk cap"; release(f) end
    end
    return
  end
  -- idle: a moving Wes heading into a stepIn door's front
  M.frame = (M.frame or 0) + 1                                                              -- small1
  if f.autoMove ~= nil then return end
  if f.events and f.events.busy and f.events:busy() then return end
  if (f.speed or 0) <= 0 then return end
  for _, d in ipairs(set.doors or {}) do
    if d.stepIn and d.look and d.x then
      local dx, dz = d.x - p.x, d.z - p.z
      local dist = math.sqrt(dx * dx + dz * dz)
      local lk = d.look
      local pdx, pdz = (lk.x or d.x) - p.x, (lk.z or d.z) - p.z
      local pdist = math.sqrt(pdx * pdx + pdz * pdz)
      if pdist <= M.STOP_R and dist > (d.r or 10) + 2 and math.abs((p.y or 0) - (d.y or 0)) < 20 then
        local want = math.deg(math.atan2(dx, dz))
        local okC = true
        if pf and pf.cond then local okc, v = pcall(pf.cond, pf, d.when, f); okC = (not okc) or v ~= false end
        local meant = true                                                                  -- small1
        if M.SMALL1 and okC and math.abs(angDiff(p.facing or 0, want)) <= M.FACE_DEG then
          local key = tostring(d.id or d)
          local e = M.dwell[key]
          if M.intent(p, d) then
            -- (a run of frames in a row: a gap - out of range, a text box - starts it again)
            if e and e.f == M.frame - 1 then e.t, e.f = e.t + (dt or 1 / 60), M.frame else e = { t = dt or 1 / 60, f = M.frame } end
            M.dwell[key] = e
          else e = nil; M.dwell[key] = nil end
          meant = e ~= nil and e.t >= M.DWELL
          if not meant then M.stats.waits = (M.stats.waits or 0) + 1 end
        end
        if okC and meant and math.abs(angDiff(p.facing or 0, want)) <= M.FACE_DEG and M.pathClear(f, p, d) then
          M.dwell[tostring(d.id or d)] = nil                                                -- small1
          local a = panelOf(d)
          if a and not a.hidden then
            local auto = { 0, 0, 0, false }
            f.autoMove = auto
            M.state = { rec = f.rec, d = d, a = a, phase = "open", t = 0, face = want, auto = auto }
            p.facing = want
            M.stats.started = M.stats.started + 1
            if a.state ~= "open" and a.state ~= "opening" then
              local ci = 1
              if a.doorRow then pcall(function() ci = require("src.colosseum.models.DoorPose15").clipIx(a.doorRow, "open") end) end
              a.state = "opening"
              if f.props and f.props.play then f.props:play(a, ci, "open") end
              pcall(function() require("src.colosseum.ColosseumAudio").play(0x44, f.cache) end)
              local HD = package.loaded["src.colosseum.plus.hm.HmDoor"]
              if HD and HD.stats then HD.stats.opened = HD.stats.opened + 1; HD.stats.sounds = HD.stats.sounds + 1 end
            end
            return
          end
        end
      end
    end
  end
end

return M
