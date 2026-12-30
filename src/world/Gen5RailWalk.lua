-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- SCRIPTED WALKS ON BLACK / WHITE'S RAIL MAPS.  -- bwsf2
--
-- Found in Gear Station: coming down its escalator the player was walked ten
-- tiles west, through the wall and off the map's edge, at (-2,8). The script
-- does say "left, ten times" -- but a map that is all rail has no west. An
-- action's direction there is a KEY, as it is for the player's own presses:
-- each line of the rail names the one that goes along it (its third word),
-- its opposite goes back, and the other two change lanes. The escalator's is
-- left, so that walk is ten steps down it and onto the hall's floor.
--
-- `route` follows the rail for such a walk, a step at a time (a line's sixth
-- word is its length in steps), and answers the grid moves that stay nearest
-- to it. Maps with a grid of their own keep their directions.

local RC = require("src.world.Gen5RailCamera")

local M = {}

M.ENABLED = true
local KEYS = { "up", "right", "down", "left" }
local NUMBER = { up = 1, right = 2, down = 3, left = 4 }

local function against(k) return (k + 1) % 4 + 1 end

function M.railOf(def)
  if not (M.ENABLED and def and def.gen5 and def.gen5NoGrid and def.gen5Rail) then return nil end
  local F = RC.railOf(def)
  return F and F.rail and F or nil
end

local function steps(line) return math.max(tonumber(line.raw and line.raw[6]) or 1, 1) end

-- a place `s` steps along line `i`, `off` units to the right of its middle
function M.at(F, i, s, off)
  local rail = F.rail
  local line, c = rail.lines[i], rail.curves and rail.curves[i]
  local a, b, t = rail.points[line.a], rail.points[line.b], s / steps(line)
  local x, z, dx, dz
  if c and c.kind == 1 then
    local ra, rb = math.sqrt((a.x - c.cx) ^ 2 + (a.z - c.cz) ^ 2), math.sqrt((b.x - c.cx) ^ 2 + (b.z - c.cz) ^ 2)
    local ta = math.atan2(a.z - c.cz, a.x - c.cx)
    local d = (math.atan2(b.z - c.cz, b.x - c.cx) - ta + math.pi) % (2 * math.pi) - math.pi
    local th, r, g = ta + d * t, ra + (rb - ra) * t, d >= 0 and 1 or -1
    x, z, dx, dz = c.cx + r * math.cos(th), c.cz + r * math.sin(th), -math.sin(th) * g, math.cos(th) * g
  else
    x, z = a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
    local len = math.max(math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2), 1e-6)
    dx, dz = (b.x - a.x) / len, (b.z - a.z) / len
  end
  return x - dz * off - F.ox, z + dx * off - F.oz, dx, dz
end

-- the line that goes on from point `p` under the same key: its number, and
-- whether it is entered at its first point
local function onward(rail, p, key, from)
  local best, forward
  for i, line in pairs(rail.lines) do
    local k = line.raw and line.raw[3]
    if i ~= from then
      if line.a == p and k == key and (not best or i < best) then best, forward = i, true
      elseif line.b == p and k and against(k) == key and (not best or i < best) then best, forward = i, false end
    end
  end
  return best, forward
end

-- the cells a walk of `count` steps by key `dir` passes, one a step, from the
-- tile (cx, cy) at height `y`; nil when it is not on a rail
function M.route(def, cx, cy, dir, count, y)
  local F = M.railOf(def)
  local key = NUMBER[dir]
  if not (F and key and cx and cy) then return nil end
  local at = RC.place(F, cx * 16 + 8, cy * 16 + 8, y)
  local line = at and F.rail.lines[at.line]
  if not (line and line.raw and line.raw[3]) or math.abs(at.off) > 160 then return nil end
  local i, s, off, out = at.line, at.t * steps(line), at.off, {}
  for n = 1, count do
    local k = F.rail.lines[i].raw[3]
    if key == k or key == against(k) then
      local to = s + (key == k and 1 or -1)
      local long = steps(F.rail.lines[i])
      if to > long or to < 0 then
        local rest = to > long and to - long or -to
        local next_, forward = onward(F.rail, to > long and F.rail.lines[i].b or F.rail.lines[i].a, key, i)
        if next_ then
          -- (the lane keeps its side of the walker, which way round the next line lies)
          if forward ~= (key == k) then off = -off end
          i = next_
          to = forward and rest or steps(F.rail.lines[i]) - rest
        else to = math.max(0, math.min(long, to)) end -- the rail ends
      end
      s = to
    else
      off = off + (key == k % 4 + 1 and 16 or -16)
    end
    local x, z = M.at(F, i, s, off)
    out[n] = { math.floor(x / 16), math.floor(z / 16) }
  end
  return out
end

-- the same as grid moves: { dir or nil, parts } a step -- none where a step
-- stays in its tile, two where it goes to the next corner
function M.moves(def, cx, cy, dir, count, y)
  local route = M.route(def, cx, cy, dir, count, y)
  if not route then return nil end
  local out, x, z = {}, cx, cy
  for _, c in ipairs(route) do
    local step = {}
    while (c[1] ~= x or c[2] ~= z) and #step < 8 do
      local dx, dz = c[1] - x, c[2] - z
      if math.abs(dx) >= math.abs(dz) then
        step[#step + 1] = dx > 0 and "right" or "left"
        x = x + (dx > 0 and 1 or -1)
      else
        step[#step + 1] = dz > 0 and "down" or "up"
        z = z + (dz > 0 and 1 or -1)
      end
    end
    out[#out + 1] = step
  end
  return out, x, z
end

-- play such a walk for Gen5MoveExec: `ticks` a step, facing the key's way
-- throughout. False when the map has no say in it.
function M.walk(ow, entity, dir, count, ticks, setPace, done)
  local def = ow and ow.map and ow.map.def
  if not (dir and M.railOf(def)) then return false end
  local ground = ow.map.renderer and ow.map.renderer.gen4Ground
  local y = ground and ground.groundY and entity.px and ground:groundY(entity.px + 8, entity.py + 8) or nil
  local moves = M.moves(def, entity.cellX, entity.cellY, dir, count, y)
  if not moves then return false end
  if entity == ow.player then entity.gen5StairFacing = nil end
  local n, part = 1, 0
  local function on()
    part = part + 1
    local step = moves[n]
    if not step then return done() end
    if #step == 0 then
      n, part = n + 1, 0
      return ow:scriptPause(entity, ticks, on)
    end
    local d = step[part]
    if not d then n, part = n + 1, 0 return on() end
    local pace = math.max(1, math.floor(ticks / #step + 0.5))
    ow:scriptMove(entity, d, 1, on, true, setPace(pace))
  end
  on()
  return true
end

return M
