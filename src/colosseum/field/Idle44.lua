-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 44: THE CHARACTERS THE GAME MOVES BY ITSELF (no script): a room
-- row's flag byte (the row's +0x00, the high byte of the port's `fl`) holds
-- a MOVEMENT TYPE in its low three bits, read when the room places its
-- characters (start.dol 0x80113248 -> 0x801133C4):
--   * type 2 -> 0x80183B44: the character's mode (+0x54) = 4, radius
--     (+0x80) = 15.0, wait base (+0x88) = 5.0, wait spread (+0x8C) = 3.0,
--     speed (+0x58) = 1.0. Mode 4 (0x80184D80, from the character update's
--     switch at 0x80181938): WANDER - wait out the timer (+0x84, seconds:
--     frames / the frame rate), pick a point at a random bearing (a uniform
--     random x 2 pi) `radius` from home, turn and walk there at the path
--     speed 1.0 (the walk speed, field/Path44), then wait 5 + 3 r seconds
--     (r = rand + rand - 1, 0x800E0BA0) and go again.
--   * type 3 -> 0x801839A0: mode 5, wait base 5.0, spread 3.0. Mode 5 (the
--     switch's case at 0x801819A0): LOOK ROUND - wait out the timer, then
--     turn to facing + pi + (pi / 2) r (0x80181A44..0x80181BC0, mod 2 pi),
--     wait 5 + 3 r seconds again.
--   * the timer starts at 0: the first look / walk is at once.
-- A script that moves the character (natives 61 / 72 / 74) or clears its
-- path (75) puts it out of these modes (the modes are +0x54 of the same
-- character object, 0x80183E28 / 0x80183F9C / 0x801858E8), so does the
-- port: the row's idle movement stops for the rest of the visit.
-- Rows seen with these types: 27 type-2 rows (Phenac, Pyrite, Agate, The
-- Under, the Snagem building) and 2 type-3 rows (Agate's D2_out).
-- RECONSTRUCTED (not read in the code): a wander point the room's walls
-- block on the straight line (or with no floor) is skipped this time (the
-- port's scripted walk would place the character at the target after a
-- stall); the port pauses the idle moves while a talk / scene runs.
--
-- No game data here.

local M = {}
M.stats = { wanders = 0, looks = 0, blocked = 0, stopped = 0, actors = 0 }
M.ENABLED = true
M.WANDER, M.LOOK = 2, 3
M.RADIUS, M.WAIT, M.SPREAD = 15.0, 5.0, 3.0 -- 0x80183B44 / 0x801839A0's constants

local function rand() return (love and love.math and love.math.random or math.random)() end
function M.tri() return rand() + rand() - 1.0 end -- 0x800E0BA0

-- the movement type of a room row (the flag word's high byte, low 3 bits)
function M.kind(fl)
  if type(fl) ~= "number" then return 0 end
  return math.floor(fl / 16777216) % 8
end

-- the next look-round facing (degrees): facing + 180 + 90 r
function M.lookFacing(facing, r) return ((facing + 180 + 90 * r) % 360) end

-- a point `radius` from home at bearing b (radians, from +z like the port's facing)
function M.wanderPoint(hx, hz, b, radius)
  return hx + math.sin(b) * radius, hz + math.cos(b) * radius
end

-- is the straight line from a to (x, z) free of walls (and floored)?
local function clear(f, a, x, z)
  local coll = f.coll
  if not coll then return true end
  local fy = coll:floorAt(x, z, a.y + 20, 40)
  if not fy then return false end
  if not coll.pushWalls then return true end
  local dx, dz = x - a.x, z - a.z
  local d = math.sqrt(dx * dx + dz * dz)
  local n = math.max(1, math.ceil(d / 2))
  for i = 1, n do
    local px, pz = a.x + dx * i / n, a.z + dz * i / n
    local qx, qz = coll:pushWalls(px, a.y, pz, a.radius or 4, a.height or 17)
    if math.abs(qx - px) + math.abs(qz - pz) > 0.5 then return false end
  end
  return true
end

-- one frame for one character
function M.step(cut, a, dt)
  local st = a.idle44
  if st == false then return end
  if st == nil then
    local k = M.kind(a.source and a.source.fl)
    if k ~= M.WANDER and k ~= M.LOOK then a.idle44 = false; return end
    st = { kind = k, t = 0, hx = a.x, hz = a.z, walking = false }
    a.idle44 = st
    M.stats.actors = M.stats.actors + 1
  end
  -- a script / a talk has the character (or a scene runs): the idle move waits
  local f = cut.f
  local sc = f.scripts
  if a.oneShot or a.held or a.role == "script" or cut.locked or (sc and sc.talkNpc == a) or (sc and sc.busy and sc:busy()) then return end
  if st.walking then
    if a.move then return end
    st.walking = false
    st.t = M.WAIT + M.SPREAD * M.tri()
    return
  end
  if a.move or a.path or a.turnTo then return end
  st.t = st.t - dt
  if st.t > 0 then return end
  if st.kind == M.LOOK then
    a.turnTo = M.lookFacing(a.facing or 0, M.tri())
    a.homeFacing = a.turnTo
    st.t = M.WAIT + M.SPREAD * M.tri()
    M.stats.looks = M.stats.looks + 1
  else
    local b = rand() * 2 * math.pi
    local x, z = M.wanderPoint(st.hx, st.hz, b, M.RADIUS)
    if clear(f, a, x, z) then
      a.move = { x = x, y = a.y, z = z }
      st.walking = true
      M.stats.wanders = M.stats.wanders + 1
    else
      M.stats.blocked = M.stats.blocked + 1
      st.t = M.WAIT + M.SPREAD * M.tri()
    end
  end
end

-- a script took the character: its idle movement ends (the game's mode changes)
function M.stop(a)
  if a and a.idle44 ~= false then a.idle44 = false; M.stats.stopped = M.stats.stopped + 1 end
end

M._wrapped = setmetatable({}, { __mode = "k" })
M._tables = setmetatable({}, { __mode = "k" })

function M.install(scripts, t)
  local C = require("src.colosseum.field.FieldCutscene")
  if not C._idle44 then
    C._idle44 = true
    local oUp = C.update
    function C:update(dt, ...)
      local r = oUp(self, dt, ...)
      if M.ENABLED and self.f then
        for _, a in ipairs(self.f.npcs or {}) do
          local ok = pcall(M.step, self, a, dt or 0)
          if not ok then a.idle44 = false end
        end
      end
      return r
    end
  end
  if not t or M._tables[t] then return end
  M._tables[t] = true
  for _, k in ipairs({ 61, 72, 74, 75 }) do
    local o = t and t[k]
    if o and not M._wrapped[o] then
      local f = function(vm, th, a, recv)
        local cut = scripts and scripts.cut
        local who = cut and cut:who(a[2], a[3])
        if who then M.stop(who) end
        return o(vm, th, a, recv)
      end
      M._wrapped[f] = true
      t[k] = f
    end
  end
end

return M
