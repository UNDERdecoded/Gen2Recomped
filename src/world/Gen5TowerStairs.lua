-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- CELESTIAL TOWER'S STAIRS (Black / White, zones 338..341, the roof 342).  -- bwcel1
--
-- Reported from play: "you can't actually walk up the stairs, so you have to
-- walk underneath where the top of the stairs would be ... on the way down,
-- you get stuck".
--
-- READ FROM THE ROM (Black and White identical). Each floor's flight up is
-- not on the tile grid at all: it is a RAIL (/a/0/7/9 #13..16, attributes
-- #30..33), three lanes wide, that starts flat on the floor and climbs an arc
-- round the tower's wall. The grid under it is the floor below the flight.
-- The two meet at one cell: the grid's only 0xA3 tile beside the flight's
-- foot (the "enter the rail" behaviour, see Gen5IcirrusGym), where a press
-- into the walled cell ahead steps onto the flight's first row, whose side
-- lanes are blocked. The last steps of the rail are blocked and carry the
-- warp up. The flight's way down is the same warp: the floor above sets the
-- player on the rail, not on the floor.
--
-- The import had none of this: Gen5Field opened the straight chords between
-- the rail's points as flat floor (through the stairwell's walls), and put
-- the rail-placed warps on the floor tiles under the flight's top. So the way
-- up was a hidden path under the stairs, and the way down landed there or in
-- a wall.
--
-- HERE the flight is a second floor laid over the grid, built from the
-- cache's own gen5_rails (no re-import): the player is on the ground or on
-- the flight (`player.gen5Flight`), changes over only at the foot, and
-- collision, height, warps, people and trainers' sight follow which.
-- NOT MODELLED: the rail's free camera and its analogue path -- the arc is
-- walked on the tiles it covers.

local M = {}

M.ENABLED = true

-- zone -> the cell the grid hands over to the rail at (its one 0xA3 tile) and
-- the cells the importer opened that the cartridge walls. The roof has no
-- flight of its own, only the landing.
M.FLOORS = {
  [338] = { foot = { 14, 25 }, walls = "14,12 14,14 14,15 14,17 14,18 14,20 13,21 13,22 13,23 13,24 13,25" },
  [339] = { foot = { 15, 8 }, walls = "16,8 18,10 21,13 21,14 22,14 20,19 21,19 19,20 20,20 18,22 17,23" },
  [340] = { foot = { 16, 22 }, walls = "15,9 14,10 15,10 13,11 14,11 12,12 13,12 10,14 11,14 9,15 10,15 9,16 "
                                    .. "10,17 11,18 12,19 13,20 14,21 15,22" },
  [341] = { foot = { 14, 10 }, walls = "15,10 16,11 17,12 18,13 19,13 19,14 20,14 20,15 21,15 16,20 17,20 16,21" },
  [342] = {},
}

M.LANE = 17          -- how far off the rail's centre a tile's centre may lie (three 16-unit lanes)
M.RUN = 16           -- one rail step
-- THE TOWER'S WALLS ARE ONE-SIDED (their materials' polygon attribute shows
-- the front face only, READ from chunks 387..391): the near wall is not drawn
-- from outside, which is how the camera sees into the round room and onto the
-- stairs. Gen4Model draws both sides of everything, so here it is told not to.
M.CULL = "back"
M.PARK = 0         -- the row the rail warps' records are parked on (void, walled all round)

local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
local OUT = { [1] = "up", [2] = "down", [3] = "left", [4] = "right" }   -- away from a warp's contact side

local function key(x, y) return x .. "," .. y end

local function generated(name)
  local G = package.loaded["src.core.Game"]
  local held = G and G.data and rawget(G.data, name)
  if type(held) == "table" then return held end
  local dir = os.getenv("POKEPORT_DATA_DIR")
  if dir then
    local chunk = loadfile(dir .. "/" .. name .. ".lua")
    if chunk then local ok, t = pcall(chunk) if ok then return t end end
  end
  local ok, t = pcall(require, "data.generated." .. name)
  return ok and t or nil
end

function M.floorOf(def)
  if not (M.ENABLED and def and def.gen5) then return nil end
  return M.FLOORS[tonumber(def.header) or -1]
end

-- ---- the flight's shape -------------------------------------------------

-- the climbing lines in order, from the foot: { a, b, steps, curve, from }.
-- The flat pad before them (a straight line) is the grid's own floor.
function M.track(rail)
  local byStart, pad = {}, nil
  for i, line in pairs(rail.lines or {}) do
    local c = rail.curves and rail.curves[i]
    if c and c.kind == 1 then byStart[line.a] = i else pad = line end
  end
  if not pad then return nil end
  local out, at, from = {}, pad.b, 0
  while byStart[at] and #out < 8 do
    local i = byStart[at]
    byStart[at] = nil
    local line, c = rail.lines[i], rail.curves[i]
    local a, b = rail.points[line.a], rail.points[line.b]
    local ta, tb = math.atan2(a.z - c.cz, a.x - c.cx), math.atan2(b.z - c.cz, b.x - c.cx)
    local d = tb - ta
    if d > math.pi then d = d - 2 * math.pi elseif d < -math.pi then d = d + 2 * math.pi end
    local steps = math.max(tonumber(line.raw and line.raw[6]) or 1, 1)
    out[#out + 1] = { line = i, from = from, steps = steps, cx = c.cx, cz = c.cz, ta = ta, turn = d,
      ra = math.sqrt((a.x - c.cx) ^ 2 + (a.z - c.cz) ^ 2), rb = math.sqrt((b.x - c.cx) ^ 2 + (b.z - c.cz) ^ 2),
      ya = a.y, yb = b.y }
    from = from + steps
    at = line.b
  end
  if #out == 0 then return nil end
  out.length = from
  return out
end

-- a world point against the track: its step along the flight (fractions
-- between), its distance off the centre lane, and the flight's height there
function M.project(track, x, z)
  local best
  for i, l in ipairs(track) do
    local dx, dz = x - l.cx, z - l.cz
    local th = math.atan2(dz, dx) - l.ta
    -- the turn nearest the arc's middle, so a point just before its start
    -- reads as a small negative step and not as a full circle on
    local mid = l.turn / 2
    while th - mid > math.pi do th = th - 2 * math.pi end
    while th - mid < -math.pi do th = th + 2 * math.pi end
    local t = th / l.turn
    local over = (t < 0 and i > 1) and -t or (t > 1 and i < #track) and t - 1 or 0
    local r = l.ra + (l.rb - l.ra) * math.max(0, math.min(1, t))
    local off = math.sqrt(dx * dx + dz * dz) - r
    local score = math.abs(off) + over * l.steps * M.RUN
    if not best or score < best.score then
      local c = math.max(0, math.min(1, t))
      best = { score = score, step = l.from + t * l.steps, off = off, over = over,
        y = l.ya + (l.yb - l.ya) * c, line = l, t = t }
    end
  end
  return best
end

-- the way a climb faces at a step (its larger axis)
local function heading(l, t)
  local th = l.ta + l.turn * math.max(0, math.min(1, t))
  local s = l.turn >= 0 and 1 or -1
  local dx, dz = -math.sin(th) * s, math.cos(th) * s
  if math.abs(dx) >= math.abs(dz) then return dx > 0 and "right" or "left" end
  return dz > 0 and "down" or "up"
end

-- the tiles of a floor's flight: cells[key] = step, top[key] = true where the
-- warp up is, `foot` / `first` the changeover, `landing` the last tile below
-- the warp and the way a descent faces there
function M.build(def, rail)
  local floor = M.floorOf(def)
  local track = floor and floor.foot and rail and M.track(rail)
  if not track then return nil end
  local warp
  for i, w in ipairs(def.warps or {}) do
    if w.rail and not w.extentOf then warp = i break end
  end
  if not warp then return nil end
  local r = def.warps[warp].rail
  local last
  for _, l in ipairs(track) do if l.line == r.line then last = l.from + r.along end end
  if not last then return nil end
  local F = { track = track, rail = rail, last = last, warp = warp, cells = {}, top = {},
    foot = { floor.foot[1], floor.foot[2] } }
  local first = track[1]
  local fx = first.cx + first.ra * math.cos(first.ta)
  local fz = first.cz + first.ra * math.sin(first.ta)
  F.first = { math.floor(fx / 16), math.floor(fz / 16) }
  local bestLanding
  for y = 0, def.height - 1 do
    for x = 0, def.width - 1 do
      local p = M.project(track, x * 16 + 8, y * 16 + 8)
      if math.abs(p.off) <= M.LANE and p.over == 0 then
        if p.step > 0.5 and p.step <= last - 0.5 then
          F.cells[key(x, y)] = p.step
          local score = math.abs(p.step - (last - 1)) * 16 + math.abs(p.off)
          if p.step <= last - 0.6 and (not bestLanding or score < bestLanding) then
            bestLanding = score
            F.landing = { x, y }
            F.landingFacing = ({ up = "down", down = "up", left = "right", right = "left" })[heading(p.line, p.t)]
          end
        elseif p.step > last - 0.5 and p.step <= last + 1 then
          F.top[key(x, y)] = true
        end
      end
    end
  end
  F.cells[key(F.first[1], F.first[2])] = 0
  F.cells[key(F.foot[1], F.foot[2])] = nil
  F.top[key(F.foot[1], F.foot[2])] = nil
  return F.landing and F or nil
end

-- ---- the map def --------------------------------------------------------

local function setCell(s, i, size, bytes) return s:sub(1, i * size) .. bytes .. s:sub((i + 1) * size + 1) end

local function groundOpen(def, x, y)
  if x < 0 or y < 0 or x >= def.width or y >= def.height then return false end
  local i = y * def.width + x
  local a, b = def.blocks:byte(i * 2 + 1, i * 2 + 2)
  return a ~= 255 and not (b and b >= 0x80)
end
M.groundOpen = groundOpen

-- hooked on once, before the map is loaded: the walls put back, the warp up
-- taken off the floor under the flight, the flight's own rules
function M.attach(def, rails)
  local floor = M.floorOf(def)
  if not floor or def.gen5TowerFloor then return def and def.gen5TowerFlight end
  if type(def.blocks) ~= "string" then return nil end
  def.gen5TowerFloor = true
  -- the other floors with it: a way down reads its landing off the floor below
  -- before that floor is loaded, so after a save loaded higher up the first
  -- descent still found the old cell (4F's (17,21), off the stairs)  -- bwvb1
  local G = package.loaded["src.core.Game"]
  local maps = G and G.data and G.data.maps
  for z in pairs(M.FLOORS) do
    local other = maps and maps[("Z%03d"):format(z)]
    if other and other ~= def and not other.gen5TowerFloor then M.attach(other, rails) end
  end
  if not floor.foot then return nil end
  rails = rails or generated("gen5_rails")
  local file = def.gen5Rail and def.gen5Rail.file
  local rail = rails and file and (rails[file] or rails[tostring(file)])
  local F = rail and M.build(def, rail)
  if not F then return nil end
  for x, y in floor.walls:gmatch("(%d+),(%d+)") do
    local i = tonumber(y) * def.width + tonumber(x)
    def.blocks = setCell(def.blocks, i, 2, "\255\0")
    if type(def.behaviorCells) == "string" then def.behaviorCells = setCell(def.behaviorCells, i, 1, "\1") end
  end
  -- the rail's warp cells are not the floor's: parked in the void corner, so
  -- a walk under the flight takes nothing; `arrival` reads them back
  local n = 0
  for i, w in ipairs(def.warps) do
    if w.rail then
      w.gen5RawX, w.gen5RawY = w.x, w.y
      w.x, w.y = n, M.PARK
      n = n + 1
    end
  end
  F.parked = n
  F.def = def
  def.gen5TowerFlight = F
  def.gen4CollisionHook = function(_, x, y, mover) return M.collides(F, x, y, mover) end
  def.gen4StepHook = function(ow, x, y) return M.step(ow, F, x, y) end
  return F
end

-- true = a wall, false = open whatever the tile says, nil = the tile decides
function M.collides(F, x, y, mover)
  local k = key(x, y)
  if mover and mover.gen5Flight then
    if F.cells[k] or F.top[k] then return false end
    -- off again only at the foot, from the first row
    if x == F.foot[1] and y == F.foot[2] and mover.cellX == F.first[1] and mover.cellY == F.first[2] then return false end
    return true
  end
  if mover and mover == M.player and x == F.first[1] and y == F.first[2]
     and mover.cellX == F.foot[1] and mover.cellY == F.foot[2] then
    return false
  end
  return nil
end

local function remember(ow, on)
  local G = package.loaded["src.core.Game"]
  local save = G and G.save
  if not save then return end
  local p = ow.player
  save.gen5TowerFlight = on and p and { map = ow.map and ow.map.id, x = p.cellX, y = p.cellY } or nil
end

function M.step(ow, F, x, y)
  local p = ow.player
  if not p then return false end
  if not p.gen5Flight then
    if x == F.first[1] and y == F.first[2] then
      p.gen5Flight = F
      F.view = type(F.view) == "table" and F.view or "floor" -- bwsf1: the view turns from the floor's
      p.gen5StairFacing = p.facing
      remember(ow, true)
    end
    return false
  end
  if x == F.foot[1] and y == F.foot[2] then p.gen5Flight = nil; remember(ow, false) return false end
  if F.top[key(x, y)] then
    ow:takeWarp(F.def.warps[F.warp])
    return true
  end
  remember(ow, true)
  return false
end

-- ---- arriving -----------------------------------------------------------

-- the ground joined to the flight's foot (or, on the roof, to any landing)
function M.floorCells(def, x, y)
  if not groundOpen(def, x, y) then return {} end
  local seen, queue = { [key(x, y)] = { x, y } }, { { x, y } }
  local i = 1
  while queue[i] do
    local c = queue[i]
    i = i + 1
    for _, d in pairs(DIRS) do
      local nx, ny = c[1] + d[1], c[2] + d[2]
      if not seen[key(nx, ny)] and groundOpen(def, nx, ny) then
        seen[key(nx, ny)] = { nx, ny }
        queue[#queue + 1] = { nx, ny }
      end
    end
  end
  return seen
end

-- where a player set down at (x, y) really stands: x, y, facing, on the
-- flight. `boot` = a saved game loading; `held` = the save's own note of a
-- player standing on a flight.
function M.arrival(def, x, y, facing, boot, held)
  local floor = M.floorOf(def)
  if not (floor and def.gen5TowerFloor and x and y) then return x, y, facing, false end
  local F = def.gen5TowerFlight
  -- down from the floor above: the flight's top, facing down it
  if F and y == M.PARK and x < (F.parked or 0) then
    return F.landing[1], F.landing[2], F.landingFacing, true
  end
  if F and not boot then
    -- the same way down by its raw cell, read before this floor was attached:
    -- 3F's (13,8) is wall behind the stairwell hole, where the player stood
    -- off the stairs with nowhere to go (reported with a picture)  -- bwsf1
    -- (4F's strip runs over the cell the climb from 3F arrives by: that one
    -- is the ordinary warp's)
    local raw, own = false, false
    for _, w in ipairs(def.warps or {}) do
      if w.gen5RawX == x and w.gen5RawY == y then raw = true end
      if not w.rail and w.x == x and w.y == y then own = true end
    end
    if raw and not own then return F.landing[1], F.landing[2], F.landingFacing, true end
    -- the map loaded again under a player on the stairs  -- bwsf1
    if held and held.map == def.id and held.x == x and held.y == y and F.cells[key(x, y)] then return x, y, facing, true end
  end
  if boot then
    if not F then return x, y, facing, false end
    if held and held.map == def.id and held.x == x and held.y == y and F.cells[key(x, y)] then return x, y, facing, true end
    local reach = M.floorCells(def, F.foot[1], F.foot[2])
    if reach[key(x, y)] then return x, y, facing, false end
    -- A SAVE MADE STUCK (in a wall, or on the hidden path that is walled
    -- again now): the nearest floor that joins the stairs and the way out
    local best, gap
    for _, c in pairs(reach) do
      local d = (c[1] - x) ^ 2 + (c[2] - y) ^ 2
      if not gap or d < gap or (d == gap and (c[2] < best[2] or (c[2] == best[2] and c[1] < best[1]))) then best, gap = c, d end
    end
    if best then return best[1], best[2], facing, false end
    return x, y, facing, false
  end
  -- up from the floor below: a stairwell's warp is walled cells, and the
  -- player walks out of it away from its contact side, in the middle lane
  if not groundOpen(def, x, y) then
    for _, w in ipairs(def.warps or {}) do
      if not w.rail and not w.extentOf and (w.kind == 3 or w.kind == 4)
         and x == w.x and y >= w.y and y < w.y + (w.height or 1) then
        local out = OUT[w.kind]
        local ox = x + DIRS[out][1]
        local mid = w.y + math.floor((w.height or 1) / 2)
        for _, oy in ipairs({ mid, mid - 1, mid + 1 }) do
          if groundOpen(def, ox, oy) then return ox, oy, out, false end
        end
      end
    end
  end
  return x, y, facing, false
end

-- the live map and player, once both exist. On the flight the floor's own
-- warps and tiles are not underfoot.
function M.sync(ow, onFlight)
  local p, map = ow.player, ow.map
  local F = map and map.def and M.ENABLED and map.def.gen5TowerFlight or nil
  M.player = p
  if not p then return end
  p.gen5Flight = onFlight and F or nil
  p.gen5StairFacing = nil -- bwsf1: set down on the stairs, the view is where it belongs at once
  if F then F.view = nil end
  if F and map.warpAtCell and not map.gen5TowerWrapped then
    map.gen5TowerWrapped = true
    local warpAt, behaviour = map.warpAtCell, map.cellBehaviour
    map.warpAtCell = function(m, x, y)
      if M.player and M.player.gen5Flight == F then return nil end
      return warpAt(m, x, y)
    end
    if behaviour then
      -- the rail's own attribute: plain on the first floor, the tower's wild
      -- ground (0x16) on the three with graves
      local own = tonumber(map.def.header) == 338 and 0 or 0x16
      map.cellBehaviour = function(m, x, y)
        if M.player and M.player.gen5Flight == F and F.cells[key(x, y)] then return own end
        return behaviour(m, x, y)
      end
    end
  end
  if F or package.loaded["src.core.Game"] then remember(ow, p.gen5Flight ~= nil) end
end

-- ---- height -------------------------------------------------------------

-- the flight's height under (px, py) when that is where the player on it
-- stands; nil for anybody else, who is on the floor beneath
M.NEAR = 3
function M.heightAt(F, px, py)
  local p = M.player
  if not (p and p.gen5Flight == F and p.px) then return nil end
  if math.abs(px - (p.px + (p.shiftPx or 0) + 8)) > M.NEAR or math.abs(py - (p.py + 8)) > M.NEAR then return nil end
  local at = M.project(F.track, px, py)
  return math.max(0, at.y)
end

-- ---- the view that turns with the climb ---------------------------------  -- bwsf1
--
-- READ FROM THE ROM (ov21, Black): a rail's points and lines each name a
-- camera record -- the cache's `shapes`: point i has record i, a line the one
-- in its fifth word -- and a table of routines (0x021DDDB8) by its kind sets
-- the field camera's pitch, yaw and distance as the player goes along:
--   1  pitch, yaw, distance as given
--   2  the line's two points' records, blended by how far along it is, the
--      angles the short way round
--   8  pitch, distance; the yaw is the bearing from a given centre
--   9  the yaw is the line's own direction plus a given angle; pitch, distance
-- The eye stands at +(sin yaw, cos yaw) of what it looks at. On all four
-- flights the yaw at the foot is 0, the floor's own view, so the picture
-- turns from there: from outside the wall on 1F and 3F, from the room's side
-- on 2F and 4F.
-- THE KEYS (the line's third word): one key climbs the whole flight -- left
-- on 1F and 3F, right on 2F and 4F -- its opposite goes down, and the other
-- two change lanes.
M.TURN = true
M.EASE = 0.18          -- the walked tiles zigzag about the rail; the view does not follow each one
local TURN = 65536
local KEYS = { "up", "right", "down", "left" }
local AGAINST = { up = "down", down = "up", left = "right", right = "left" }

local function short(d) return (d + TURN / 2) % TURN - TURN / 2 end
local function bearing(x, z) return math.atan2(x, z) / (2 * math.pi) * TURN end

-- the record's answer at `step` along the flight with the player at (px, py):
-- pitch, yaw (65536 a turn), distance; or nil
function M.cameraAt(F, step, px, py)
  local rail, line = F.rail, nil
  if not (rail and rail.shapes) then return nil end
  for _, l in ipairs(F.track) do line = l if step <= l.from + l.steps then break end end
  local raw = rail.lines[line.line]
  local cam = raw and raw.raw and rail.shapes[raw.raw[5]]
  if not cam then return nil end
  local t = math.max(0, math.min(1, (step - line.from) / line.steps))
  if cam[1] == 1 then return cam[2], cam[3], cam[4] end
  if cam[1] == 2 then
    local a, b = rail.shapes[raw.a], rail.shapes[raw.b]
    if not (a and b) then return nil end
    return a[2] + short(b[2] - a[2]) * t, a[3] + short(b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
  end
  if cam[1] == 8 then return cam[2], bearing(px - cam[4] / 4096, py - cam[5] / 4096), cam[3] end
  if cam[1] == 9 then
    -- the way it runs is to the place ONE STEP ON (0x021B8050), not the arc's
    -- own tangent: compared with the real game over 1F's whole flight, the
    -- tangent stood 3.5 degrees behind  -- bwsf2
    local x, z = M.railAt(F, step)
    local nx, nz = M.railAt(F, step + 1)
    return cam[3], bearing(x - nx, z - nz) + cam[2], cam[4]
  end
  return nil
end

-- the rail's middle at a step; under 0 the flat pad the flight starts from  -- bwsf2
function M.railAt(F, step)
  local l
  for _, k in ipairs(F.track) do l = k if step <= k.from + k.steps then break end end
  if step < 0 and F.foot and F.first then
    local x, z = l.cx + l.ra * math.cos(l.ta), l.cz + l.ra * math.sin(l.ta)
    return x - (F.foot[1] - F.first[1]) * M.RUN * step, z - (F.foot[2] - F.first[2]) * M.RUN * step
  end
  local t = (step - l.from) / l.steps
  local th, r = l.ta + l.turn * t, l.ra + (l.rb - l.ra) * math.max(0, math.min(1, t))
  return l.cx + r * math.cos(th), l.cz + r * math.sin(th)
end

-- how far onto the pad's last step the player is (-1 at the foot's tile, 0 on
-- the flight's first), or nil: the game's view already turns there  -- bwsf2
function M.padStep(F, px, py)
  local dx, dy = F.foot[1] - F.first[1], F.foot[2] - F.first[2]
  local ax, ay = px - (F.first[1] * 16 + 8), py - (F.first[2] * 16 + 8)
  local along = (ax * dx + ay * dy) / 16
  if math.abs(dx) + math.abs(dy) ~= 1 or along <= 0 or along >= 1 or math.abs(ax * dy - ay * dx) > 1 then return nil end
  return -along
end

-- the key that climbs this flight (none on a cache without the records: the
-- view stays fixed there and the keys mean what they did)
local function rail_ok(F) return F.rail.shapes and next(F.rail.shapes) ~= nil end
function M.climbKey(F)
  local raw = F.rail and F.rail.lines[F.track[1].line]
  return raw and raw.raw and rail_ok(F) and KEYS[raw.raw[3]] or nil
end

-- Gen4View.surfaceAngles for the frame, or nil off the stairs. `cfg`: the
-- floor's own camera, whose pitch the angle is given against
function M.angles(F, cfg)
  local p = M.player
  if not (M.ENABLED and M.TURN and F and p and p.px) then return nil end
  local floorTilt = (cfg and tonumber(cfg.pitch) or 38.8) / 360 * TURN
  local floorFar = cfg and tonumber(cfg.distance) or 236
  if p.gen5Flight ~= F then
    -- off at the foot: back to the floor's own view
    local V = F.view
    local px, py = p.px + (p.shiftPx or 0) + 8, p.py + 8
    local pad = M.padStep(F, px, py)   -- bwsf2
    local pitch, yaw, dist
    if pad then pitch, yaw, dist = M.cameraAt(F, pad, px, py) end
    if pitch then
      if type(V) ~= "table" then V = { stairs = true, turn = 0, tilt = floorTilt, far = floorFar } F.view = V end
      V.turn = V.turn + short(yaw - V.turn) * M.EASE
      V.tilt = V.tilt + (pitch - V.tilt) * M.EASE
      V.far = V.far + (dist / 4096 - V.far) * M.EASE
      V.yaw, V.pitch, V.distance = V.turn * 360 / TURN, (floorTilt - V.tilt) * 360 / TURN, V.far
      return V
    end
    if type(V) ~= "table" then return nil end
    V.turn = short(V.turn) * (1 - M.EASE)
    V.tilt = V.tilt + (floorTilt - V.tilt) * M.EASE
    V.far = V.far + (floorFar - V.far) * M.EASE
    if math.abs(V.turn) < 40 then F.view = nil return nil end
    V.yaw, V.pitch, V.distance = V.turn * 360 / TURN, (floorTilt - V.tilt) * 360 / TURN, V.far
    return V
  end
  if F.view == "floor" then F.view = { stairs = true, turn = 0, tilt = floorTilt, far = floorFar } end
  local px, py = p.px + (p.shiftPx or 0) + 8, p.py + 8
  local step = math.max(0, M.project(F.track, px, py).step)
  local pitch, yaw, dist = M.cameraAt(F, step, px, py)
  if not pitch then return nil end
  local V = F.view
  if not V then
    V = { stairs = true, turn = yaw, tilt = pitch, far = dist / 4096 }
    F.view = V
  else
    V.turn = V.turn + short(yaw - V.turn) * M.EASE
    V.tilt = V.tilt + (pitch - V.tilt) * M.EASE
    V.far = V.far + (dist / 4096 - V.far) * M.EASE
  end
  V.yaw = V.turn * 360 / TURN
  V.pitch = (cfg and tonumber(cfg.pitch) or V.tilt * 360 / TURN) - V.tilt * 360 / TURN
  V.distance = V.far
  return V
end

-- the world direction a press means to a player on the flight
function M.pressed(F, p, dir)
  local climb = M.TURN and F and M.climbKey(F)
  if not (climb and p and p.gen5Flight == F and DIRS[dir]) then return dir end
  p.gen5StairFacing = dir
  local here = M.project(F.track, p.cellX * 16 + 8, p.cellY * 16 + 8)
  if p.cellX == F.first[1] and p.cellY == F.first[2] and dir == AGAINST[climb] then
    for d, v in pairs(DIRS) do if p.cellX + v[1] == F.foot[1] and p.cellY + v[2] == F.foot[2] then return d end end
  end
  local along = dir == climb and 1 or dir == AGAINST[climb] and -1 or nil
  local _, exact = M.cameraAt(F, math.max(0, here.step), p.cellX * 16 + 8, p.cellY * 16 + 8)
  local yaw = (type(F.view) == "table" and F.view.turn or exact or 0) / TURN * 2 * math.pi
  -- (away from the eye is up)
  local side = dir == "up" and -1 or 1
  local wx, wz = math.sin(yaw) * side, math.cos(yaw) * side
  local best, bestScore
  for _, d in ipairs(KEYS) do
    local v = DIRS[d]
    local nx, ny = p.cellX + v[1], p.cellY + v[2]
    local k = key(nx, ny)
    if F.cells[k] or F.top[k] then
      local to = M.project(F.track, nx * 16 + 8, ny * 16 + 8)
      local gain = to.step - here.step
      local score
      if along then
        if gain * along > 0.2 then score = gain * along - (math.abs(to.off) - math.abs(here.off)) / 40 end
      else
        local lane = v[1] * wx + v[2] * wz
        if lane > 0.5 then score = lane - math.abs(gain) * 0.4 end
      end
      if score and (not bestScore or score > bestScore) then best, bestScore = d, score end
    end
  end
  -- the lane ends where the turn bulges: over towards the middle one
  if not best and along then
    for _, d in ipairs(KEYS) do
      local nx, ny = p.cellX + DIRS[d][1], p.cellY + DIRS[d][2]
      if F.cells[key(nx, ny)] then
        local to = M.project(F.track, nx * 16 + 8, ny * 16 + 8)
        local nearer = math.abs(here.off) - math.abs(to.off)
        if nearer > 4 and (to.step - here.step) * along > -0.4 and (not bestScore or nearer > bestScore) then best, bestScore = d, nearer end
      end
    end
  end
  -- the bottom step, off the middle lane: over to the row that meets the floor
  if not best and along == -1 and here.step < 2.5 then
    local from = math.abs(p.cellX - F.first[1]) + math.abs(p.cellY - F.first[2])
    for _, d in ipairs(KEYS) do
      local nx, ny = p.cellX + DIRS[d][1], p.cellY + DIRS[d][2]
      if F.cells[key(nx, ny)] and math.abs(nx - F.first[1]) + math.abs(ny - F.first[2]) < from then best = d break end
    end
  end
  if best then return best end
  -- nowhere that way: the wall it points at
  local wall, dot
  if along then
    for _, d in ipairs(KEYS) do
      local v = DIRS[d]
      local to = M.project(F.track, (p.cellX + v[1]) * 16 + 8, (p.cellY + v[2]) * 16 + 8)
      local g = (to.step - here.step) * along
      if not dot or g > dot then wall, dot = d, g end
    end
  else
    for _, d in ipairs(KEYS) do
      local g = DIRS[d][1] * wx + DIRS[d][2] * wz
      if not dot or g > dot then wall, dot = d, g end
    end
  end
  return wall
end

-- which way the player is seen facing on the stairs: the key's
function M.shownFacing(p)
  local F = p and p.gen5Flight
  if not (M.TURN and F and F.track and F.view and M.climbKey(F)) then return nil end
  return p.gen5StairFacing or AGAINST[M.climbKey(F)]
end

return M
