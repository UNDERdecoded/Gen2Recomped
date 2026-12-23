-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SMOOTH OTHER PLAYERS IN 3D (online-busy round 1, user report "other
-- online players' walking looks choppy"). Pure: no love, no game data.
--
-- Round 1's ghost glided toward the LAST position heard at max(walk speed,
-- distance * 6): every packet changed its speed, so it surged and stalled at
-- the 10 Hz send rate and any arrival jitter. Now each ghost keeps a short
-- buffer of samples stamped with their arrival time and is drawn DELAY behind
-- the newest one:
--   * between two samples: linear interpolation (the path the sender walked);
--   * past the newest (a lost / late packet): extrapolation along the last
--     velocity for at most EXTRAP seconds, then it holds;
--   * a new sample that disagrees with what is shown (a correction after an
--     extrapolation, a bump) is blended in with a short exponential (BLEND),
--     never a jump -- only a move longer than TELEPORT snaps (a warp);
--   * the sender repeats a standing position one send interval after it stops
--     (WorldClient:setPosition's settle), so a stop is two equal samples and
--     the ghost does not run on past it;
--   * the clip comes from the smoothed speed (idle below IDLE_SPEED, else the
--     sender's walk / run), played at the local player's own clip rate
--     (FieldActor.CLIP_RATE, actor.rate untouched), and the body turns toward
--     the travel heading (standing: the sender's facing) at TURN deg / s.
--
--   local m = M.new(x, z, facing, now)
--   M.push(m, now, x, z, facing, mv)       a new position from the wire
--   local x, z, facing, role, speed = M.step(m, now, dt)

local M = {}

M.DELAY = 0.12        -- seconds behind the newest sample (10 Hz sends + jitter)
M.EXTRAP = 0.15       -- seconds of extrapolation past the newest sample
M.BLEND = 0.07        -- seconds: time constant of the shown position's follow
M.TELEPORT = 120      -- units: a longer move snaps
M.KEEP = 12           -- samples kept
M.IDLE_SPEED = 4      -- units / s: slower than this stands
M.RUN_SPEED = 52      -- units / s: faster than this runs even if the wire says walk
M.TURN = 540          -- degrees / s
M.SPEED_TAU = 0.10    -- seconds: smoothing of the measured speed
M.MAX_GAP = 0.25      -- two samples further apart than this say nothing about a velocity
M.MAX_SPEED = 120     -- units / s: an extrapolation never runs faster
M.RETURN = 0.25       -- seconds: an unconfirmed extrapolation eases back to the last sample

local function angDiff(a, b)
  local d = (b - a) % 360
  if d > 180 then d = d - 360 end
  return d
end
M.angDiff = angDiff

function M.new(x, z, facing, now)
  -- (the first sample is where the ghost appeared, not a timed step: `seed`)
  return { buf = { { t = now or 0, x = x, z = z, f = facing or 0, mv = "walk", seed = true } },
           x = x, z = z, facing = facing or 0, speed = 0, role = "idle", lastT = now or 0,
           stats = { pushes = 0, snaps = 0, extrap = 0 } }
end

function M.push(m, now, x, z, facing, mv)
  local buf = m.buf
  local last = buf[#buf]
  m.stats.pushes = m.stats.pushes + 1
  if last then
    local dx, dz = x - last.x, z - last.z
    if dx * dx + dz * dz > M.TELEPORT * M.TELEPORT then
      -- a warp: start over there, shown at once
      m.buf = { { t = now, x = x, z = z, f = facing or last.f, mv = mv } }
      m.x, m.z, m.facing, m.speed = x, z, facing or m.facing, 0
      m.stats.snaps = m.stats.snaps + 1
      return
    end
    -- arrival stamps must rise (two packets in one frame)
    if now <= last.t then now = last.t + 1e-3 end
  end
  buf[#buf + 1] = { t = now, x = x, z = z, f = facing or (last and last.f) or 0, mv = mv }
  while #buf > M.KEEP do table.remove(buf, 1) end
end

-- the sender's path at time rt: x, z, facing, mv, extrapolated?
function M.sample(m, rt)
  local buf = m.buf
  local n = #buf
  local first, last = buf[1], buf[n]
  if rt <= first.t then return first.x, first.z, first.f, first.mv, false end
  if rt >= last.t then
    local prev = buf[n - 1]
    local gap = prev and (last.t - prev.t) or 0
    if not prev or prev.seed or gap <= 0 or gap > M.MAX_GAP then return last.x, last.z, last.f, last.mv, false end
    local vx, vz = (last.x - prev.x) / gap, (last.z - prev.z) / gap
    if vx == 0 and vz == 0 then return last.x, last.z, last.f, last.mv, false end
    local v = math.sqrt(vx * vx + vz * vz)
    if v > M.MAX_SPEED then vx, vz = vx * M.MAX_SPEED / v, vz * M.MAX_SPEED / v end
    local past = rt - last.t
    local e = math.min(past, M.EXTRAP)
    -- nothing confirmed it: ease back onto the last real sample
    if past > M.EXTRAP then e = e * math.max(0, 1 - (past - M.EXTRAP) / M.RETURN) end
    return last.x + vx * e, last.z + vz * e, last.f, last.mv, e > 0
  end
  for i = n - 1, 1, -1 do
    local a = buf[i]
    if a.t <= rt then
      local b = buf[i + 1]
      local u = (rt - a.t) / math.max(1e-6, b.t - a.t)
      return a.x + (b.x - a.x) * u, a.z + (b.z - a.z) * u, b.f, b.mv, false
    end
  end
  return first.x, first.z, first.f, first.mv, false
end

function M.step(m, now, dt)
  dt = math.max(1e-4, dt or (now - (m.lastT or now)))
  m.lastT = now
  local tx, tz, tf, mv, ex = M.sample(m, now - M.DELAY)
  if ex then m.stats.extrap = m.stats.extrap + 1 end
  local ox, oz = m.x, m.z
  local k = 1 - math.exp(-dt / M.BLEND)
  m.x, m.z = m.x + (tx - m.x) * k, m.z + (tz - m.z) * k
  local vx, vz = (m.x - ox) / dt, (m.z - oz) / dt
  local inst = math.sqrt(vx * vx + vz * vz)
  local ks = 1 - math.exp(-dt / M.SPEED_TAU)
  m.speed = m.speed + (inst - m.speed) * ks
  local role = "idle"
  if m.speed > M.IDLE_SPEED then
    role = (mv == "run" or m.speed > M.RUN_SPEED) and "run" or "walk"
  end
  m.role = role
  -- the heading: travel direction while moving, the sender's facing standing
  local want = tf
  if inst > M.IDLE_SPEED then want = math.deg(math.atan2(vx, vz)) end
  local d = angDiff(m.facing, want)
  local turn = M.TURN * dt
  -- ease in over the last few degrees
  if math.abs(d) < 30 then turn = math.max(turn * math.abs(d) / 30, math.min(math.abs(d), 40 * dt)) end
  m.facing = (math.abs(d) <= turn) and want or (m.facing + (d > 0 and turn or -turn))
  return m.x, m.z, m.facing, role, m.speed
end

return M
