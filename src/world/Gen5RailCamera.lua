-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE CAMERA OF BLACK / WHITE'S RAIL MAPS.  -- bwsf1
--
-- Asked for from play, after Celestial Tower's stairs: "check other areas
-- that also need the game's camera as well". Skyarrow Bridge, Castelia's
-- round plaza and its streets, Gear Station, Dragonspiral's two spiral
-- floors, Victory Road, the Abyssal Ruins, Icirrus Gym, the League's ramps
-- and Village Bridge were all drawn with the zone's one fixed view.
--
-- READ FROM THE ROM (ov21, Black; the cache has it all as gen5_rails[file]
-- .shapes): every point and line of a rail names a camera record. A line's
-- is `shapes[raw[5]]`, point i's is `shapes[i]`. Its first word picks a
-- routine from the table at 0x021DDDB8:
--   1 15    pitch, yaw, distance
--   2 14 16 the two end points' pitch, yaw, distance, blended along the line
--   3       a fixed eye and what it looks at;  4 the end points', blended
--   5 6 7   round a centre: the eye stands beyond the player on the line
--           from the centre, at a pitch and distance, looking at the centre
--   8       the yaw is the bearing from a centre;  9 11 the line's direction
--           plus an angle
--   12 13   held on the line's first / second point, as that point has it
--   17 19   as 1, and what is looked at is moved by an offset;  18 blended
-- 11 15 16 follow the rail's middle, not the player's lane. Angles are
-- 65,536 to a turn, lengths fx32; the eye is at +(sin yaw, cos yaw).
-- Kind 10 is on no line of the game and is not read.
--
-- Celestial Tower's flights are Gen5TowerStairs' own (they lie over a grid).

local TS = require("src.world.Gen5TowerStairs")

local M = {}

M.ENABLED = true
M.EASE = 0.18
M.SAMPLE = 8            -- units between a line's sampled places
M.STICK = 6             -- how much nearer another line must be to be taken for the player's
M.LANE = 28             -- on a map with a grid: how far off a rail's middle is still on it
M.LEVEL = 14            -- ...and how far off its height
-- WALLS SEEN FROM ONE SIDE. The materials of these maps' chunks show their
-- front face only (polygon attribute bits 6-7, READ for every rail map), and
-- the turning eye stands behind some of them: Castelia's outer walls,
-- Dragonspiral's round ones. The port draws both sides, so here it is told
-- not to -- but for the materials that do show both, the fences and trees.
M.CULL = { [28] = true, [209] = true, [211] = true }
function M.bothSides(material)
  local n = tostring(material or "")
  return n:find("saku", 1, true) ~= nil or n:find("tree", 1, true) ~= nil
end
local TURN = 65536
local FX = 4096
local KEYS = { "up", "right", "down", "left" }
local AGAINST = { up = "down", down = "up", left = "right", right = "left" }
local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

local function short(d) return (d + TURN / 2) % TURN - TURN / 2 end
local function bearing(x, z) return math.atan2(x, z) / (2 * math.pi) * TURN end
local function mix(a, b, t) return a + (b - a) * t end
local function mixTurn(a, b, t) return a + short(b - a) * t end

local function generated(name)
  local G = package.loaded["src.core.Game"]
  local held = G and G.data and rawget(G.data, name)
  if type(held) == "table" then return held end
  local ok, t = pcall(require, "data.generated." .. name)
  return ok and t or nil
end

-- ---- the rail, sampled --------------------------------------------------

function M.build(def, rails)
  if not (M.ENABLED and def and def.gen5 and def.gen5Rail) or TS.floorOf(def) then return nil end
  rails = rails or generated("gen5_rails")
  local rail = rails and (rails[def.gen5Rail.file] or rails[tostring(def.gen5Rail.file)])
  if not (rail and rail.points and rail.lines and rail.shapes and next(rail.shapes)) then return nil end
  local F = { rail = rail, at = {}, def = def, grid = not def.gen5NoGrid }
  local ox, oz = (def.originX or 0) * 16, (def.originY or 0) * 16
  F.ox, F.oz = ox, oz
  for i, line in pairs(rail.lines) do
    local a, b, c = rail.points[line.a], rail.points[line.b], rail.curves and rail.curves[i]
    if a and b then
      local round = c and c.kind == 1
      local ra, rb, ta, d, len
      if round then
        ra, rb = math.sqrt((a.x - c.cx) ^ 2 + (a.z - c.cz) ^ 2), math.sqrt((b.x - c.cx) ^ 2 + (b.z - c.cz) ^ 2)
        ta = math.atan2(a.z - c.cz, a.x - c.cx)
        d = (math.atan2(b.z - c.cz, b.x - c.cx) - ta + math.pi) % (2 * math.pi) - math.pi
        len = math.abs(d) * (ra + rb) / 2
      else len = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) end
      local n = math.max(1, math.ceil(len / M.SAMPLE))
      for k = 0, n do
        local t = k / n
        local s = { line = i, t = t, y = mix(a.y, b.y, t) }
        if round then
          local th, r = ta + d * t, mix(ra, rb, t)
          s.x, s.z = c.cx + r * math.cos(th) - ox, c.cz + r * math.sin(th) - oz
          local g = d >= 0 and 1 or -1
          s.dx, s.dz = -math.sin(th) * g, math.cos(th) * g
        else
          s.x, s.z = mix(a.x, b.x, t) - ox, mix(a.z, b.z, t) - oz
          s.dx, s.dz = (b.x - a.x) / math.max(len, 1e-6), (b.z - a.z) / math.max(len, 1e-6)
        end
        s.step = M.SAMPLE / math.max(len, 1e-6)
        F.at[#F.at + 1] = s
      end
    end
  end
  return #F.at > 0 and F or nil
end

function M.railOf(def)
  if not (def and def.gen5Rail) then return nil end
  if def.gen5RailCam == nil then def.gen5RailCam = M.build(def) or false end
  return M.ENABLED and def.gen5RailCam or nil
end

-- the place on the rail nearest (x, z) at height y: line, how far along it,
-- the way it runs, how far off its middle. The line in hand is kept while it
-- is about as near as another, so a crossing does not flicker.
function M.place(F, x, z, y, keep)
  local best, score, held, heldScore
  for _, s in ipairs(F.at) do
    local ax, az = x - s.x, z - s.z
    local along = math.max(-M.SAMPLE / 2, math.min(M.SAMPLE / 2, ax * s.dx + az * s.dz))
    ax, az = ax - along * s.dx, az - along * s.dz
    local d = math.sqrt(ax * ax + az * az) + (y and math.abs(y - s.y) or 0)
    if not score or d < score then best, score = s, d end
    if keep and s.line == keep and (not heldScore or d < heldScore) then held, heldScore = s, d end
  end
  if held and heldScore <= score + M.STICK then best, score = held, heldScore end
  if not best then return nil end
  local ax, az = x - best.x, z - best.z
  local along = math.max(-M.SAMPLE / 2, math.min(M.SAMPLE / 2, ax * best.dx + az * best.dz))
  return { line = best.line, t = math.max(0, math.min(1, best.t + along / M.SAMPLE * best.step)), dx = best.dx, dz = best.dz, y = best.y,
    x = best.x + along * best.dx, z = best.z + along * best.dz, off = ax * -best.dz + az * best.dx }
end

-- ---- the records --------------------------------------------------------

-- what the game's camera does for somebody at (x, y, z) at place `at`:
-- pitch and yaw (65536 a turn), distance, and the point looked at; or nil
function M.recordAt(F, at, x, y, z)
  local rail = F.rail
  local line = rail.lines[at.line]
  local cam = line and line.raw and rail.shapes[line.raw[5]]
  if not cam then return nil end
  local A, B, t, kind = rail.shapes[line.a], rail.shapes[line.b], at.t, cam[1]
  local ox, oz = F.ox, F.oz
  if kind == 1 or kind == 15 then
    if kind == 15 then x, z = at.x, at.z end
    return cam[2], cam[3], cam[4] / FX, x, y, z
  elseif kind == 17 or kind == 19 then
    return M.lifted(cam[2], cam[3], cam[4] / FX, x, y, z, cam[5] / FX, cam[6] / FX, cam[7] / FX)
  elseif kind == 2 or kind == 14 or kind == 16 or kind == 18 then
    if not (A and B) then return nil end
    if kind == 16 then x, z = at.x, at.z end
    local pitch, yaw, dist = mixTurn(A[2], B[2], t), mixTurn(A[3], B[3], t), mix(A[4], B[4], t) / FX
    if kind ~= 18 then return pitch, yaw, dist, x, y, z end
    return M.lifted(pitch, yaw, dist, x, y, z, mix(A[5], B[5], t) / FX, mix(A[6], B[6], t) / FX, mix(A[7], B[7], t) / FX)
  elseif kind == 3 or kind == 4 then
    local v = {}
    if kind == 4 and not (A and B) then return nil end
    for k = 2, 7 do v[k] = (kind == 3 and cam[k] or mix(A[k], B[k], t)) / FX end
    return M.between(v[2] - ox, v[3], v[4] - oz, v[5] - ox, v[6], v[7] - oz)
  elseif kind == 5 or kind == 6 or kind == 7 then
    if not (A and B) then return nil end
    if not (A[1] >= 5 and A[1] <= 7) then A = cam end
    if not (B[1] >= 5 and B[1] <= 7) then B = cam end
    local cx, cy, cz = mix(A[4], B[4], t) / FX - ox, mix(A[5], B[5], t) / FX, mix(A[6], B[6], t) / FX - oz
    -- past the end of the line the view stands (Castelia's ring in the west:
    -- the real game's eye stops at (175, 380)); the port's street runs on a few
    -- tiles there, and the eye went with it into a building. -- bwlight3
    if at.off and at.dx then x, z = at.x - at.dz * at.off, at.z + at.dx * at.off end
    return mix(A[2], B[2], t), bearing(x - cx, z - cz), mix(A[3], B[3], t) / FX, cx, cy, cz
  elseif kind == 8 then
    return cam[2], bearing(x - (cam[4] / FX - ox), z - (cam[5] / FX - oz)), cam[3] / FX, x, y, z
  elseif kind == 9 or kind == 11 then
    if kind == 11 then x, z = at.x, at.z end
    -- (the line's direction is to the place one step on, 0x021B8050: on the
    -- tangent the view stood half a step behind the game's, 3 degrees) -- bwsf2
    local RW, s = require("src.world.Gen5RailWalk"), at.t * math.max(line.raw[6] or 1, 1)
    local ax, az = RW.at(F, at.line, s, 0)
    local bx, bz = RW.at(F, at.line, s + 1, 0)
    return cam[3], bearing(ax - bx, az - bz) + cam[2], cam[4] / FX, x, y, z
  elseif kind == 12 or kind == 13 then
    local i = kind == 12 and line.a or line.b
    local P, R = rail.points[i], rail.shapes[i]
    if not (P and R) then return nil end
    return R[2], R[3], R[4] / FX, P.x - ox, P.y, P.z - oz
  end
  return nil
end

-- an eye and a look point as pitch, yaw, distance from the look point
function M.between(ex, ey, ez, lx, ly, lz)
  local dx, dy, dz = ex - lx, ey - ly, ez - lz
  local flat = math.sqrt(dx * dx + dz * dz)
  return math.atan2(dy, flat) / (2 * math.pi) * TURN, bearing(dx, dz), math.sqrt(flat * flat + dy * dy), lx, ly, lz
end

-- the eye set round (x, y, z), then the look point alone moved by (a, b, c)
function M.lifted(pitch, yaw, dist, x, y, z, a, b, c)
  if a == 0 and b == 0 and c == 0 then return pitch, yaw, dist, x, y, z end
  local p, w = pitch / TURN * 2 * math.pi, yaw / TURN * 2 * math.pi
  local flat = math.cos(p) * dist
  return M.between(x + math.sin(w) * flat, y + math.sin(p) * dist, z + math.cos(w) * flat, x + a, y + b, z + c)
end

-- ---- the frame ----------------------------------------------------------

-- whether the player is on the rail here: a rail map is all rail; on a grid
-- with rails in it, near one and at its height
function M.onRail(F, at, y)
  if not at then return false end
  if not F.grid then return true end
  return math.abs(at.off) <= M.LANE and math.abs((y or 0) - at.y) <= M.LEVEL
end

-- THE LENS.  -- bwsf2
-- The view takes its field of view from the zone's own distance, a unit a
-- pixel there. A rail's records bring their own distance, and the zone's says
-- nothing any more: Castelia's ring street has 789 with its eye 290 away, so
-- the player stood three times too big in the picture. The cartridge's lens is
-- the zone's half angle over the DS's 96 rows; given as the distance at which
-- that is a unit a pixel, and only where the zone's own is well off it.
M.LENS_ROWS, M.LENS_NEAR = 96, 0.15
function M.lens(cfg)
  local half, own = cfg and tonumber(cfg.halfFov), cfg and tonumber(cfg.distance)
  if not (half and own and half > 1 and half < 80 and own > 0) then return nil end
  local d = M.LENS_ROWS / math.tan(math.rad(half))
  if math.abs(d - own) <= own * M.LENS_NEAR then return nil end
  return d
end

-- Gen4View.surfaceAngles for the frame, or nil. `y`: the player's height
function M.angles(def, cfg, p, y)
  local F = M.railOf(def)
  if not (F and p and p.px) then return nil end
  local x, z = p.px + (p.shiftPx or 0) + 8, p.py + 8
  local at = M.place(F, x, z, y, F.line)
  local pitch, yaw, dist, lx, ly, lz
  if M.onRail(F, at, y) then pitch, yaw, dist, lx, ly, lz = M.recordAt(F, at, x, y, z) end
  local floorTilt = (cfg and tonumber(cfg.pitch) or 45) / 360 * TURN
  local floorFar = cfg and tonumber(cfg.distance) or 300
  local V = F.view
  local jump = V and (math.abs(x - V.px) > 40 or math.abs(z - V.pz) > 40)
  F.at0, F.line = at, at and at.line
  if not pitch then
    -- off the rail (the plaza's grid): the zone's own view again
    if not V or jump then F.view = nil return nil end
    pitch, yaw, dist, lx, ly, lz = floorTilt, 0, floorFar, x, y, z
    if math.abs(short(V.turn)) < 60 and math.abs(V.far - floorFar) < 1 and math.abs(V.ox) + math.abs(V.oy) + math.abs(V.oz) < 1 then F.view = nil return nil end
  end
  if not V or jump then
    V = { turns = true, turn = yaw, tilt = pitch, far = dist, ox = lx - x, oy = ly - y, oz = lz - z }
    F.view = V
  else
    local e = M.EASE
    V.turn = V.turn + short(yaw - V.turn) * e
    V.tilt = V.tilt + short(pitch - V.tilt) * e
    V.far = mix(V.far, dist, e)
    V.ox, V.oy, V.oz = mix(V.ox, lx - x, e), mix(V.oy, ly - y, e), mix(V.oz, lz - z, e)
  end
  V.lens = not F.grid and M.lens(cfg) or nil -- bwsf2
  V.px, V.pz = x, z
  V.yaw, V.pitch, V.distance = V.turn * 360 / TURN, (floorTilt - V.tilt) * 360 / TURN, V.far
  return V
end

-- a new map, or the same one set up again: the view is where it belongs
function M.reset(def)
  local F = def and def.gen5RailCam
  if F then F.view, F.line, F.at0, F.lane = nil, nil, nil, nil end -- (lane: bwlight3)
end

-- ---- the keys -----------------------------------------------------------

-- the world direction of a press. `open(dir[, x, y])`: whether the player can
-- step that way (from another tile). The view's quarter turn, and on a bend the rail itself: the key
-- the line names walks along it, its opposite back
function M.pressed(def, p, dir, open)
  local F = M.railOf(def)
  local V, at = F and F.view, F and F.at0
  if not (V and at and DIRS[dir]) then return dir end
  p.gen5StairFacing = nil
  local yaw = short(V.turn)
  local quarter = math.floor(yaw / (TURN / 4) + 0.5)
  if math.abs(yaw - quarter * TURN / 4) > TURN / 4 * 0.42 and F.quarter and math.abs(short(yaw - F.quarter * TURN / 4)) < TURN / 4 * 0.62 then
    quarter = F.quarter   -- on the diagonal the keys keep their meaning
  end
  F.quarter = quarter
  local line = F.rail.lines[at.line]
  local curve = F.rail.curves and F.rail.curves[at.line]
  local climb = line and line.raw and KEYS[line.raw[3]]
  local bends = curve and curve.kind == 1 or math.abs(yaw - quarter * TURN / 4) > TURN / 4 * 0.3
  -- a straight line whose key is not the way it looks (Gear Station's escalator
  -- runs away from the eye, its key is LEFT, and in the real game only that one
  -- goes down it): when the press as seen points at a wall, it is the line's -- bwsf2
  local lineKey = false
  if climb and (dir == climb or dir == AGAINST[climb]) then
    local seen = KEYS[(({ up = 1, right = 2, down = 3, left = 4 })[dir] - 1 - quarter) % 4 + 1]
    local on = (DIRS[seen][1] * at.dx + DIRS[seen][2] * at.dz) * (dir == climb and 1 or -1)
    lineKey = math.abs(on) < 0.3 and not open(seen)
  end
  if lineKey or bends and climb and (dir == climb or dir == AGAINST[climb]) and quarter ~= 0 or (bends and climb and curve and curve.kind == 1 and (dir == climb or dir == AGAINST[climb])) then
    local way = dir == climb and 1 or -1
    local best, bestScore
    -- THE LANE IS KEPT, as the cartridge's rail keeps it. Every step used to
    -- lean to the rail's middle: on Castelia's wide ring a held key took the
    -- player from the shop fronts out into the street. Near the middle it
    -- still leans there (a stair's tiles zigzag about it). -- bwlight3
    local held = F.lane
    if not held or held.dir ~= dir or held.line ~= at.line or math.abs(held.off - at.off) > 24 then
      held = { dir = dir, line = at.line, off = at.off }
      F.lane = held
    end
    local lane = math.abs(held.off) > M.LANE and held.off or 0
    for _, d in ipairs(KEYS) do
      local v = DIRS[d]
      local gain = (v[1] * at.dx + v[2] * at.dz) * way
      if gain > 0.2 and open(d) then
        local x, z = p.cellX * 16 + 8 + v[1] * 16, p.cellY * 16 + 8 + v[2] * 16
        local to = M.place(F, x, z, at.y, at.line)
        local score = gain - (math.abs(to.off - lane) - math.abs(at.off - lane)) / 40
        if M.warpAt(def, p.cellX + v[1], p.cellY + v[2]) then score = score - 2 end -- a walk along the shop fronts goes past their doors
        if not bestScore or score > bestScore then best, bestScore = d, score end
      end
    end
    -- the corridor steps in here: over towards the rail's middle
    if not best then
      for _, d in ipairs(KEYS) do
        local v = DIRS[d]
        if (v[1] * at.dx + v[2] * at.dz) * way > -0.45 and open(d) then
          local to = M.place(F, p.cellX * 16 + 8 + v[1] * 16, p.cellY * 16 + 8 + v[2] * 16, at.y, at.line)
          local nearer = math.abs(at.off) - math.abs(to.off)
          -- (or a jog of one tile: from there the way goes on)
          local on = false
          for _, d2 in ipairs(KEYS) do
            local u = DIRS[d2]
            if d2 ~= AGAINST[d] and (u[1] * to.dx + u[2] * to.dz) * way > 0.2 and open(d2, p.cellX + v[1], p.cellY + v[2]) then on = true end
          end
          if on then nearer = nearer + 100 end
          if nearer > 4 and (not bestScore or nearer > bestScore) then best, bestScore = d, nearer end
        end
      end
    end
    if best then p.gen5StairFacing = dir return best end
  end
  local i = ({ up = 1, right = 2, down = 3, left = 4 })[dir]
  local seen = KEYS[(i - 1 - quarter) % 4 + 1]
  -- UNDER A SLANTED VIEW a key points between two of the grid's ways. Where the
  -- first is a wall the other is walked: without it Dragonspiral's (6,8) could
  -- be reached by no key at all, and a held one stuck on every step of a round
  -- wall. Not where that way holds somebody, a door or a sign: a press at those
  -- is meant for them. -- bwlight3
  local lean = yaw - quarter * TURN / 4
  if math.abs(lean) > TURN / 4 * M.SLIDE then
    local free, why = open(seen)
    if not free and why ~= "entity" and not M.atSomething(def, p, seen) then
      local other = KEYS[(i - 1 - quarter - (lean > 0 and 1 or -1)) % 4 + 1]
      if open(other) and not M.warpAt(def, p.cellX + DIRS[other][1], p.cellY + DIRS[other][2]) then p.gen5StairFacing = dir return other end
    end
  end
  return seen
end

-- a door or a sign on the tile a press points at, or a way out underfoot -- bwlight3
M.SLIDE = 0.25
function M.warpAt(def, x, y)
  for _, w in ipairs(def.warps or {}) do
    if w.x == x and w.y == y then return true end
  end
  return false
end
function M.atSomething(def, p, dir)
  local x, y = p.cellX, p.cellY
  local nx, ny = x + DIRS[dir][1], y + DIRS[dir][2]
  if M.warpAt(def, nx, ny) or M.warpAt(def, x, y) then return true end
  for _, s in ipairs(def.signs or {}) do
    if s.x == nx and s.y == ny then return true end
  end
  return false
end

-- the way the player is seen facing after a press along a bend
function M.shownFacing(def, p)
  local F = def and def.gen5RailCam
  return F and F.view and p.gen5StairFacing or nil
end

return M
