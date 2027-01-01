-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A COLOSSEUM PLAYER'S PLACE ON THE WORLD WIRE (online round 1). Pure.
--
-- The world protocol (src/online/world/WorldProtocol.cleanPos) was made for
-- tile maps: `m` map id, integer `x` / `y` within +-4096, `f` one of four
-- facings, `mv` walk|run|bike|surf, `d` an integer 1..64 (step frames). The
-- host and every relay keep exactly those keys and drop any other, and the
-- official hub runs that code too -- so a Colosseum position is packed INTO
-- them instead of adding keys:
--
--   m   the room's name (the cache index's rec.name, e.g. a town plaza):
--       the interest filter (same m = same room) works unchanged
--   x   round(x) in field units (Wes is ~4 units wide: one unit is plenty;
--       the receiver glides between updates)
--   y   round(z) -- the floor plane's second axis
--   f   the nearest of up/down/left/right (what a cartridge viewer would use)
--   mv  "walk" or "run" (the clip the sender plays when moving)
--   d   round 3: 1 + 2 * (the facing in 32 steps of 11.25 degrees) + UPPER,
--       UPPER = 1 when the player stands on a floor that has another floor
--       under it at x, z (a balcony, a bridge, an upper storey). A viewer
--       that reads d as 64 facing steps (round 1-2) is off by <= 5.6 deg.
--
-- The height is not sent: the receiver stands the ghost on its own copy of
-- the room's collision, which every player has from the same disc -- the
-- lowest floor under x, z, or (UPPER) the upper floor nearest the ghost's
-- last height (the topmost on arrival). The interest filter is unchanged
-- (same m = same room, every floor), so no host / hub change is needed.

local Pos = {}

Pos.LIMIT = 4096
Pos.STEPS = 64
Pos.FACINGS = 32     -- round 3: d's facing steps (the other bit is UPPER)
Pos.FLOOR_GAP = 10   -- floors closer than this (a step, a ramp) are one floor
Pos.MAX_FLOORS = 8

local function round(v) return math.floor(v + 0.5) end

-- degrees (0 = +z, 90 = +x, FieldActor's convention) -> 1..64
function Pos.facingCode(deg)
  local d = (tonumber(deg) or 0) % 360
  return round(d / (360 / Pos.STEPS)) % Pos.STEPS + 1
end

function Pos.facingOf(code)
  code = tonumber(code)
  if not code or code < 1 or code > Pos.STEPS then return 0 end
  return (code - 1) * (360 / Pos.STEPS)
end

-- the four-way facing for viewers that only know those (0 deg looks along
-- +z, which the field's default camera shows as "down" the screen)
function Pos.quadrant(deg)
  local d = (tonumber(deg) or 0) % 360
  if d >= 315 or d < 45 then return "down"
  elseif d < 135 then return "right"
  elseif d < 225 then return "up" end
  return "left"
end

local function clamp(v)
  v = round(v)
  if v < -Pos.LIMIT then return -Pos.LIMIT end
  if v > Pos.LIMIT then return Pos.LIMIT end
  return v
end

-- round 3: d = facing (32 steps) + the UPPER bit
function Pos.dCode(deg, upper)
  local d = (tonumber(deg) or 0) % 360
  local k = round(d / (360 / Pos.FACINGS)) % Pos.FACINGS
  return 1 + 2 * k + (upper and 1 or 0)
end

function Pos.dDecode(code)
  code = tonumber(code)
  if not code or code < 1 or code > Pos.STEPS or code ~= math.floor(code) then return nil end
  local k = math.floor((code - 1) / 2)
  return k * (360 / Pos.FACINGS), (code - 1) % 2 == 1
end

-- the distinct walkable floors under (x, z), lowest first (coll: FieldCollision)
function Pos.floors(coll, x, z)
  local out = {}
  if not (coll and coll.floorAt) then return out end
  local ok, y = pcall(coll.floorAt, coll, x, z, 1e5, 0)
  local guard = 0
  while ok and y and guard < Pos.MAX_FLOORS do
    guard = guard + 1
    table.insert(out, 1, y)
    ok, y = pcall(coll.floorAt, coll, x, z, y - Pos.FLOOR_GAP, 0)
  end
  return out
end

-- is height y on an upper floor of `floors` (not the lowest)?
function Pos.isUpper(floors, y)
  if not floors or #floors < 2 or type(y) ~= "number" then return false end
  local best, bd = 1, math.huge
  for i, fy in ipairs(floors) do
    local d = math.abs(fy - y)
    if d < bd then best, bd = i, d end
  end
  return best > 1
end

-- the height a ghost stands at: the lowest floor, or (upper) the upper floor
-- nearest lastY (the topmost when there is no lastY); nil when no floor
function Pos.pickFloor(floors, upper, lastY)
  if not floors or #floors == 0 then return nil end
  if not upper or #floors == 1 then return floors[1] end
  if type(lastY) ~= "number" then return floors[#floors] end
  local best, bd = floors[2], math.huge
  for i = 2, #floors do
    local d = math.abs(floors[i] - lastY)
    if d < bd then best, bd = floors[i], d end
  end
  return best
end

-- room name, x, z, facing degrees, role ("idle" | "walk" | "run"), upper -> w_pos fields
-- cpride1: role "bike" = riding (mv "bike": the world protocol keeps it; an old
-- Colosseum viewer decodes it as "walk"). big = a C+ road (no floor over a
-- floor, 20,480 u long): a place past +-LIMIT goes at 1/BIG scale with d's
-- UPPER bit as the flag (it clamped at the edge before - the road's tags stopped)
Pos.BIG = 8
Pos.GLIDE_F = { "down", "left", "right", "up" } -- glide1
function Pos.encode(room, x, z, facing, role, upper, big)
  if type(room) ~= "string" or room == "" or #room > 48 then return nil end
  if type(x) ~= "number" or type(z) ~= "number" or x ~= x or z ~= z then return nil end
  if big then -- cpride1
    upper = false
    if math.abs(x) > Pos.LIMIT or math.abs(z) > Pos.LIMIT then x, z, upper = x / Pos.BIG, z / Pos.BIG, true end
  end
  local mv = (role == "run" and "run") or (role == "bike" and "bike") or "walk" -- cpride1
  local gl = type(role) == "string" and tonumber(role:match("^glide(%d)$")) -- glide1: gliding = "surf" (an older viewer reads a walk), f = which glider (a Colosseum viewer turns by d)
  if gl then return { m = room, x = clamp(x), y = clamp(z), f = Pos.GLIDE_F[gl] or "down", mv = "surf", d = Pos.dCode(facing, upper) } end
  return { m = room, x = clamp(x), y = clamp(z), f = Pos.quadrant(facing),
           mv = mv, d = Pos.dCode(facing, upper) }
end

-- a cleaned w_pos -> room, x, z, facing degrees, mv, upper
-- cpride1: big = the viewer's room is a C+ road (Pos.bigField): UPPER = scaled; mv "bike" kept
function Pos.decode(p, big)
  if type(p) ~= "table" or type(p.m) ~= "string" then return nil end
  local x, z = tonumber(p.x), tonumber(p.y)
  if not (x and z) then return nil end
  local facing, upper = Pos.dDecode(p.d)
  if not facing then
    facing, upper = ({ down = 0, right = 90, up = 180, left = 270 })[p.f] or 0, false
  end
  if big then -- cpride1
    if upper then x, z = x * Pos.BIG, z * Pos.BIG end
    upper = nil -- (a road's terrain has one floor: the ghost takes the ground under it)
  end
  local mv = (p.mv == "run" and "run") or (p.mv == "bike" and "bike") or "walk" -- cpride1
  if p.mv == "surf" and Pos.dDecode(p.d) then for i, q in ipairs(Pos.GLIDE_F) do if q == p.f then return p.m, x, z, facing, "glide", upper, i end end end -- glide1
  return p.m, x, z, facing, mv, upper
end

-- cpride1: is this field's room a C+ road (its own terrain, positions past the wire's +-LIMIT)?
function Pos.bigField(f)
  local rec = f and f.rec
  local def = rec and rec.plusRoom
  return type(def) == "table" and def.segment ~= nil and not (f and f._ev34)
end

-- round 3: the room a player is in: an event room (Event34: a train ride
-- played over the walkable room, no collision of its own) is "ev:<archive>"
function Pos.roomOf(f)
  local ev = f and f._ev34
  if ev and type(ev.archive) == "string" then return "ev:" .. ev.archive end
  return f and f.rec and f.rec.name or nil
end

-- where the field's player stands now (nil when there is no player / room)
function Pos.ofField(f)
  local p = f and f.player
  local rec = f and f.rec
  if not (p and rec and rec.name) then return nil end
  if f._ev34 then return Pos.encode(Pos.roomOf(f), p.x, p.z, p.facing, p.role, false) end
  local GL = package.loaded["src.colosseum.plus.glide.Glide1"]; GL = GL and GL.gliding() -- glide1
  if GL and GL.f == f and GL.phase ~= "run" and GL.phase ~= "slide" then return Pos.encode(rec.name, p.x, p.z, p.facing, "glide" .. GL.v.ix, false, Pos.bigField(f)) end -- glide1
  if Pos.bigField(f) then -- cpride1: a road: riding = "bike" (the hidden Wes rides along at the bike's place)
    local R = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local st = R and R.state
    local riding = st and st.f == f and st.mode == "ride"
    return Pos.encode(rec.name, p.x, p.z, p.facing, riding and "bike" or p.role, false, true)
  end
  local upper = Pos.isUpper(Pos.floors(f.coll, p.x, p.z), p.y)
  return Pos.encode(rec.name, p.x, p.z, p.facing, p.role, upper)
end

return Pos
