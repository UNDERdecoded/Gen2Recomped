-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD CAMERA STAYS OVER THE GROUND (tag "-- coordfix camground"). Reported from play: turned up / down with the orbit
-- camera, in Phenac, Pyrite and elsewhere it went under the map. Three causes, all here:
--   1. a disc room's own camera (Cam99, XD: Xd34Cam) changes its pitch from place to place, and the player's turn was
--      added to it AFTER the limits: turned down in one place, the sum was far below the horizon in the next, and stayed.
--      M.offset / M.final: the limits hold for the sum; a turn answers from what is on screen, not from what was clipped.
--   2. ground that rises behind the camera (steps, slopes, a higher terrace). M.guard: when the drawn ground lies between
--      Wes and the eye the camera is raised just enough, eased; never by pulling it in.
--   3. CAMERA SPEED / INVERT also scaled the room's own camera moves (ColoOptionsSettings: now the player's input only).
-- The game's camera cannot be turned at all, so none of this changes a camera nobody touched.
-- Not a love.* module (tests run it under plain Lua).

local M = { ON = true }
M.LOW, M.HIGH = 0.12, 1.35 -- Field.update's own limits
M.CLEAR = 6        -- u the eye keeps over the ground
M.UP = 0.5         -- a triangle this level or more is ground (cos of its slope)
M.STEP = 0.06      -- rad per try
M.TOP = 1.2        -- never raised above this
M.stats = { checks = 0, raised = 0 }

local floor, min, max, sqrt, abs, sin, cos, exp = math.floor, math.min, math.max, math.sqrt, math.abs, math.sin, math.cos, math.exp

function M.clamp(p) return max(M.LOW, min(M.HIGH, p)) end

-- the player's own turn: `now` = the pitch his input left, `set` = what the last frame showed, `base` = the room's own then,
-- `op` = his offset so far -> his offset
function M.offset(op, now, set, base)
  if abs(now - set) < 1e-6 then return op end
  return now - (base or set)
end

-- does the drawn ground lie between (ox, oy, oz) and (ex, ey, ez)? Ground = a level enough triangle, entered from above (a
-- bridge over Wes is entered from below and does not count; walls stay see-through, as in the game)
function M.under(occ, ox, oy, oz, ex, ey, ez)
  local P, cells = occ.P, occ.cells
  if not (P and cells) then return false end
  M.stats.checks = M.stats.checks + 1
  local CELL = 24
  local okC, CO = pcall(require, "src.colosseum.field.CameraOcclusion")
  if okC and type(CO) == "table" and CO.CELL then CELL = CO.CELL end
  local dx, dy, dz = ex - ox, ey - oy, ez - oz
  occ.sn = (occ.sn or 0) + 1
  occ.stamp = occ.stamp or {}
  local sn, stamp = occ.sn, occ.stamp
  local len = sqrt(dx * dx + dz * dz)
  for gz = floor(min(oz, ez) / CELL), floor(max(oz, ez) / CELL) do
    for gx = floor(min(ox, ex) / CELL), floor(max(ox, ex) / CELL) do
      local cx, cz = (gx + 0.5) * CELL - ox, (gz + 0.5) * CELL - oz
      if (len > 1e-6 and abs(cx * dz - cz * dx) / len or 0) <= CELL * 0.75 then
        local list = cells[gz * 65536 + gx]
        for k = 1, list and #list or 0 do
          local ti = list[k]
          if stamp[ti] ~= sn then
            stamp[ti] = sn
            local o = (ti - 1) * 9
            local ax, ay, az = P[o + 1], P[o + 2], P[o + 3]
            local e1x, e1y, e1z = P[o + 4] - ax, P[o + 5] - ay, P[o + 6] - az
            local e2x, e2y, e2z = P[o + 7] - ax, P[o + 8] - ay, P[o + 9] - az
            local nx, ny, nz = e1y * e2z - e1z * e2y, e1z * e2x - e1x * e2z, e1x * e2y - e1y * e2x
            if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
            if ny > M.UP * sqrt(nx * nx + ny * ny + nz * nz) and dx * nx + dy * ny + dz * nz < -1e-9 then
              local px, py, pz = dy * e2z - dz * e2y, dz * e2x - dx * e2z, dx * e2y - dy * e2x
              local det = e1x * px + e1y * py + e1z * pz
              if det < -1e-9 or det > 1e-9 then
                local inv = 1 / det
                local tx, ty, tz = ox - ax, oy - ay, oz - az
                local u = (tx * px + ty * py + tz * pz) * inv
                if u >= 0 and u <= 1 then
                  local qx, qy, qz = ty * e1z - tz * e1y, tz * e1x - tx * e1z, tx * e1y - ty * e1x
                  local v = (dx * qx + dy * qy + dz * qz) * inv
                  local t = (e2x * qx + e2y * qy + e2z * qz) * inv
                  if v >= 0 and u + v <= 1 and t > 0 and t < 1 then return true end
                end
              end
            end
          end
        end
      end
    end
  end
  return false
end

-- is the eye inside the ground: a terrace, steps or a slope entered through their upright front (no ground is crossed from above
-- then)? Ground over the eye, not higher than M.OVER over the look point (roofs are), and none below it (below a bridge there is)
M.OVER = 40
function M.inside(occ, ex, ey, ez, cy, coll)
  local P, cells = occ.P, occ.cells
  if not (P and cells) then return false end
  local CELL = 24
  local okC, CO = pcall(require, "src.colosseum.field.CameraOcclusion")
  if okC and type(CO) == "table" and CO.CELL then CELL = CO.CELL end
  local list = cells[floor(ez / CELL) * 65536 + floor(ex / CELL)]
  local over = false
  for k = 1, list and #list or 0 do
    local o = (list[k] - 1) * 9
    local ax, ay, az, bx, by, bz, cx, y3, cz = P[o + 1], P[o + 2], P[o + 3], P[o + 4], P[o + 5], P[o + 6], P[o + 7], P[o + 8], P[o + 9]
    local det = (bx - ax) * (cz - az) - (cx - ax) * (bz - az)
    if abs(det) > 1e-9 then
      local u = ((ex - ax) * (cz - az) - (cx - ax) * (ez - az)) / det
      local v = ((bx - ax) * (ez - az) - (ex - ax) * (bz - az)) / det
      if u >= 0 and v >= 0 and u + v <= 1 then
        local y = ay + u * (by - ay) + v * (y3 - ay)
        local e1y, e2y = by - ay, y3 - ay
        local nx, nz = e1y * (cz - az) - (bz - az) * e2y, (bx - ax) * e2y - e1y * (cx - ax)
        if abs(det) > M.UP * sqrt(nx * nx + nz * nz + det * det) then
          if y <= ey then return false end
          if y <= cy + M.OVER then over = true end
        end
      end
    end
  end
  if over and coll and coll.floorAt then
    local ok, y = pcall(coll.floorAt, coll, ex, ez, ey, 0)
    if ok and y then return false end
  end
  return over
end

-- pure: the pitch from `pitch` upwards at which the eye is over the ground (nil: at none)
function M.clearPitch(occ, c, yaw, pitch, dist, coll)
  local function bad(p)
    local h = cos(p) * dist
    local x, y, z = c[1] + sin(yaw) * h, c[2] + sin(p) * dist, c[3] + cos(yaw) * h
    return M.under(occ, c[1], c[2], c[3], x, y - M.CLEAR, z) or M.under(occ, c[1], c[2], c[3], x, y, z)
      or M.inside(occ, x, y - M.CLEAR, z, c[2], coll) or M.inside(occ, x, y, z, c[2], coll)
  end
  if not bad(pitch) then return pitch end
  local lo, hi = pitch, pitch
  repeat
    if hi >= M.TOP then return nil end
    lo, hi = hi, min(M.TOP, hi + M.STEP)
  until not bad(hi)
  for _ = 1, 4 do -- (finer: no jumps of a whole step while he turns)
    local m = (lo + hi) / 2
    if bad(m) then lo = m else hi = m end
  end
  return hi
end

-- Field.update, once the camera's target stands: raises f.camPitch over the ground (disc rooms of Colosseum and XD; the + rooms
-- and roads have guards of their own)
function M.guard(f, dt)
  local rec = f.rec
  if not M.ON or not f.occ or not rec or rec.plusRoom then f.camLift = nil return end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.cam then return end
  if f._liftRec ~= rec then f._liftRec, f.camLift, f._liftOp, f._liftShown = rec, nil, nil, nil end
  local set = f._camSet and f._camSet.rec == rec and f._camSet.set or nil
  local lift = f.camLift or 0
  -- the room's own camera, untouched: exactly the game's
  local st = set and f._camSet
  if st and st.op == 0 and abs(st.oy or 0) < 1e-6 and abs((st.od or 1) - 1) < 1e-6 then f.camLift, f._liftOp = nil, 0 return end
  -- did he turn it this frame? Then his turn began at what was on screen: the raise is in it already, never added twice
  local turned
  if set then turned = f._liftOp ~= nil and st.op ~= f._liftOp; f._liftOp = st.op
  else turned = f._liftShown ~= nil and abs((f.camPitch or 0.8) - f._liftShown) > 1e-6 end
  local was = lift
  if turned then lift = 0 end
  -- a room without a camera of its own keeps the raised pitch: take last frame's raise off again
  local p = M.clamp((f.camPitch or 0.8) - (set and 0 or lift))
  local want = 0
  local at = M.clearPitch(f.occ, f.camTarget, f.camYaw or 0, p, f.camDistEff or f.camDist or 100, f.coll)
  if at and at > p then want = at - p; M.stats.raised = M.stats.raised + 1 end
  if turned and was > 0 and want < 0.15 then lift = want -- pushed against the ground: it rests there
  else lift = lift + (want - lift) * (1 - exp(-(dt or 0) * (want > lift and 25 or 4))) end
  if lift < 1e-4 then lift = 0 end
  f.camLift = lift
  f.camPitch = min(M.HIGH, p + lift)
  f._liftShown = f.camPitch
  if set then set[2] = f.camPitch end -- (what is on screen: his next turn starts there)
end

return M
