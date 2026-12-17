-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 170: AN ACTOR TOUCHES A LINE (round 26). Unhandled until now (it read
-- 0), so Agate's grandparents' house never ran its F9 (1067) once Wes came
-- back: its main loop asks n170(0, 100, -40, 6, -15, 6, 0.5, 0). start.dol
-- 0x80186620, read: args (scope, id, x1, z1, x2, z2, f5, flag). It finds the
-- actor, takes its movement this frame (the previous position -> the current
-- one), builds the segment (x1, z1) - (x2, z2) at the actor's height and steps
-- along the movement in steps of radius / length, testing the actor's circle
-- (its collision radius) against the segment (0x801870E8); a touch returns 1,
-- and with a non-zero flag the actor is put back (0x8018FC74) before it.
-- RECONSTRUCTED: f5's use (not followed) and the exact circle-segment test
-- (a distance <= radius here); the debug lines the code draws are left out.

local M = {}
M.N = 170
M.DEFAULT_RADIUS = 4
M.stats = { calls = 0, hits = 0, blocked = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- squared distance from (px, pz) to the segment (x1, z1) - (x2, z2)
function M.dist2(px, pz, x1, z1, x2, z2)
  local dx, dz = x2 - x1, z2 - z1
  local l2 = dx * dx + dz * dz
  local t = l2 > 0 and ((px - x1) * dx + (pz - z1) * dz) / l2 or 0
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local qx, qz = x1 + dx * t, z1 + dz * t
  return (px - qx) ^ 2 + (pz - qz) ^ 2
end

-- the sweep from (ax, az) to (bx, bz) with radius r: the first touching point or nil
function M.sweep(ax, az, bx, bz, r, x1, z1, x2, z2)
  local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
  local step = len > 0 and math.min(1, r / len) or 1
  local t = 0
  while true do
    local px, pz = ax + (bx - ax) * t, az + (bz - az) * t
    if M.dist2(px, pz, x1, z1, x2, z2) <= r * r then return px, pz, t end
    if t >= 1 then return nil end
    t = math.min(1, t + step)
  end
end

function M.natives(scripts, t)
  local H = require("src.colosseum.ScriptNatives").HANDLED
  H[M.N] = true
  t[M.N] = function(_, _, a)
    M.stats.calls = M.stats.calls + 1
    local cut = scripts and scripts.cut
    local who = cut and cut.who and cut:who(a[2], a[3])
    if not who then return 0 end
    local r = who.radius or M.DEFAULT_RADIUS
    local ax, az = who._l26x or who.x, who._l26z or who.z
    local hit = M.sweep(ax, az, who.x, who.z, r, num(a[4]), num(a[5]), num(a[6]), num(a[7]))
    if hit and num(a[9]) ~= 0 and who._l26x then
      who.x, who.z = who._l26x, who._l26z
      M.stats.blocked = M.stats.blocked + 1
    end
    who._l26x, who._l26z = who.x, who.z
    if hit then M.stats.hits = M.stats.hits + 1; return 1 end
    return 0
  end
end

return M
