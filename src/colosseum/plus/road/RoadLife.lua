-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 6: OUTPOST LIFE - daily ROUTINES for the + people of a road room
-- (COLOSSEUM_PLUS.md 15.20). A road npc record may carry `routine`:
--
--   routine = { kind = "walk", pts = { { x, z }, ... }, pause = s | { s0, s1 }?, pingpong = true?, speed = u/s? }
--       -- walks the points (road units, like the npc's own x / z) in a loop (or back and forth), standing a while
--       -- at each one (facing `face` there when given: pts[i][3])
--   routine = { kind = "work", clips = { { clip, s }, ... } }   -- at its spot: the disc character's own clips
--       -- (1-based clip numbers of its model: the work / gesture clips past idle / walk / run), each for s seconds
--   routine = { kind = "sit", clip = n, dy = u? }               -- sits (a seated clip held looping), dy = the seat
--   routine = { kind = "look", faces = { f, ... }, every = s }  -- stands, turning between facings now and then
--
-- Everyone stops while Wes stands close (so he can talk to them: the talk turns them to face him, PlusField.pressA),
-- while a line / battle / script runs, and goes on afterwards from where they stood. People past REACH from the
-- camera's target are not stepped (they cannot be seen; the road draws people to 3,400 u at most). The character's
-- clips are the player's disc data BY REFERENCE (field/FieldActor); everything here is original arithmetic.

local M = {}
M.OFF = false
M.SPEED = 24          -- u/s: a stroll (FieldActor's default walk is 30)
M.NEAR = 34           -- Wes this close: the routine waits (face-to-face talk)
M.REACH = 2600        -- people further than this from the camera's target are not stepped
M.stats = { people = 0, walking = 0, working = 0, sitting = 0, waiting = 0, steps = 0, legs = 0 }

local sqrt, atan2, deg, floor = math.sqrt, math.atan2, math.deg, math.floor

local state = setmetatable({}, { __mode = "k" }) -- actor -> its routine state

local function rnd(seed)
  -- a small deterministic generator per actor (pauses vary, but a run repeats)
  local s = seed
  return function(a, b)
    s = (s * 1103515245 + 12345) % 2147483648
    local u = s / 2147483648
    return a + (b - a) * u
  end
end

local function pauseOf(r, R)
  local p = r.pause
  if type(p) == "table" then return R(p[1] or 1, p[2] or p[1] or 1) end
  return tonumber(p) or R(1.5, 3.5)
end

local function clipOf(a, n)
  if not (a.m and n) then return nil end
  local Actor = require("src.colosseum.field.FieldActor")
  return Actor.clip(a.m, n)
end

-- play clip n (1-based) on the actor (a role FieldActor does not know: setRole("idle") later leaves it again)
local function play(a, n, tag)
  local role = tag .. ":" .. tostring(n)
  if a.role == role then return true end
  local c = clipOf(a, n)
  if not c then a:setRole("idle"); return false end
  a.role, a.clipIx, a.clip, a.frame = role, n, c, 0
  return true
end

-- the routine's world points (cached per actor and frame)
local function worldPts(st, s, r)
  if s.frame == st.frame and s.pts then return s.pts end
  local out = {}
  for i, p in ipairs(r.pts or {}) do
    local x, z = st.frame:toWorld(p[1], p[2])
    out[i] = { x, z, p[3] and st.frame:facingToWorld(p[3]) or nil }
  end
  s.frame, s.pts = st.frame, out
  return out
end

local function busy(f, session)
  if f.battle then return true end
  local ev = f.events
  if ev and (ev.phase or ev.box or ev.choiceBox or (ev.busy and ev:busy())) then return true end
  local runner = session and session.runner
  if runner and runner.busy and runner:busy() then return true end
  return false
end

function M.update(st, dt)
  if M.OFF or not (st and st.isSegment) then return end
  local f = st.f
  if not (f and f.npcs and f.player) then return end
  local Net = package.loaded["src.colosseum.plus.road.RoadNet"]
  local session = Net and Net.session and Net.session()
  local hold = busy(f, session)
  local p = f.player
  local c = f.camTarget
  local cx, cz = c and c[1] or p.x, c and c[3] or p.z
  local reach2 = M.REACH * M.REACH
  local S = M.stats
  S.people, S.walking, S.working, S.sitting, S.waiting = 0, 0, 0, 0, 0
  for _, a in ipairs(f.npcs) do
    local e = a.plus
    local r = e and a.plusKind == "npcs" and (e.routine or (e._local and e._local.routine))
    if type(r) == "table" and a.x then
      S.people = S.people + 1
      local s = state[a]
      if not s then
        local seed = 7
        for ch in tostring(e.id):gmatch(".") do seed = (seed * 31 + ch:byte()) % 2147483647 end
        s = { i = 1, t = 0, dir = 1, R = rnd(seed), home = { a.x, a.z, a.facing } }
        s.t = s.R(0, 1.5)
        state[a] = s
      end
      local dx, dz = a.x - cx, a.z - cz
      if dx * dx + dz * dz <= reach2 then
        local wx, wz = p.x - a.x, p.z - a.z
        local near = wx * wx + wz * wz < M.NEAR * M.NEAR
        if hold or near then
          -- wait where they are (a talk turned them to Wes; a walker stops mid-stride)
          if a.role == "walk" then a:setRole("idle") end
          s.waiting = true
          S.waiting = S.waiting + 1
        else
          s.waiting = false
          M.step(st, f, a, r, s, dt)
        end
      end
    end
  end
end

function M.step(st, f, a, r, s, dt)
  local S = M.stats
  S.steps = S.steps + 1
  local kind = r.kind or "walk"
  if kind == "walk" then
    local pts = worldPts(st, s, r)
    local n = #pts
    if n == 0 then return end
    if s.t > 0 then
      -- standing at a point
      s.t = s.t - dt
      if a.role ~= "idle" then a:setRole("idle") end
      local q = pts[s.i]
      if q and q[3] then a.facing = q[3] end
      return
    end
    local q = pts[s.i]
    local dx, dz = q[1] - a.x, q[2] - a.z
    local d = sqrt(dx * dx + dz * dz)
    local step = (r.speed or M.SPEED) * dt
    if d <= step then
      a.x, a.z = q[1], q[2]
      S.legs = S.legs + 1
      -- next point
      if r.pingpong and n > 1 then
        if s.i + s.dir > n or s.i + s.dir < 1 then s.dir = -s.dir end
        s.i = s.i + s.dir
      else
        s.i = s.i % n + 1
      end
      s.t = pauseOf(r, s.R)
      a:setRole("idle")
    else
      a.x, a.z = a.x + dx / d * step, a.z + dz / d * step
      -- turn toward the way smoothly (the disc's walkers swing round, they do not snap)
      local want = deg(atan2(dx, dz))
      local diff = (want - (a.facing or 0) + 540) % 360 - 180
      local turn = math.min(math.abs(diff), 360 * dt)
      a.facing = (a.facing or 0) + (diff >= 0 and turn or -turn)
      if a.role ~= "walk" then a:setRole("walk") end
      S.walking = S.walking + 1
      local y = st.coll and st.coll.sample and st.coll:sample(a.x, a.z)
      if y then a.y = y end
    end
  elseif kind == "work" then
    S.working = S.working + 1
    local clips = r.clips or {}
    if #clips == 0 then return end
    s.t = s.t - dt
    local cur = clips[s.i] or clips[1]
    if s.t <= 0 then
      s.i = s.i % #clips + 1
      cur = clips[s.i]
      s.t = (cur[2] or 3) * s.R(0.85, 1.2)
    end
    if cur[1] == 0 then if a.role ~= "idle" then a:setRole("idle") end else play(a, cur[1], "work") end
  elseif kind == "sit" then
    S.sitting = S.sitting + 1
    play(a, r.clip, "sit")
    if r.dy then
      -- the seat's height over the ground (RoadPatch's people snap leaves a seated actor alone)
      local gy = st.coll and st.coll.sample and st.coll:sample(a.x, a.z)
      if gy then a.y = gy + r.dy end
      a.lifeSeat = true
    end
  elseif kind == "look" then
    local faces = r.faces or {}
    if #faces == 0 then return end
    s.t = s.t - dt
    if s.t <= 0 then
      s.i = s.i % #faces + 1
      s.t = (r.every or 4) * s.R(0.7, 1.4)
      s.want = st.frame:facingToWorld(faces[s.i])
    end
    if s.want then
      local diff = (s.want - (a.facing or 0) + 540) % 360 - 180
      local turn = math.min(math.abs(diff), 180 * dt)
      a.facing = (a.facing or 0) + (diff >= 0 and turn or -turn)
    end
  end
end

-- tests / editor: a routine record is well formed (returns nil or the reason)
function M.check(r)
  if type(r) ~= "table" then return "not a table" end
  local k = r.kind or "walk"
  if k == "walk" then
    if type(r.pts) ~= "table" or #r.pts < 2 then return "walk needs 2+ points" end
    for i, q in ipairs(r.pts) do if type(q[1]) ~= "number" or type(q[2]) ~= "number" then return "point " .. i .. " not { x, z }" end end
  elseif k == "work" then
    if type(r.clips) ~= "table" or #r.clips == 0 then return "work needs clips" end
    for i, c in ipairs(r.clips) do if type(c[1]) ~= "number" or floor(c[1]) ~= c[1] or c[1] < 0 then return "clip " .. i .. " not a clip number" end end
  elseif k == "sit" then
    if type(r.clip) ~= "number" then return "sit needs a clip" end
  elseif k == "look" then
    if type(r.faces) ~= "table" or #r.faces == 0 then return "look needs faces" end
  else
    return "unknown kind " .. tostring(k)
  end
  return nil
end

M._state = state
return M
