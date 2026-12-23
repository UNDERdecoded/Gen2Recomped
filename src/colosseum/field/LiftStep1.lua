-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIX-PLUS round 1 (user 2026-12-20, played in a COLOSSEUM+ run: "the PRE GYM's opponents show inside the lift's
-- Poke Ball model before coming up, then teleport from inside it to outside and walk to position"): THE LIFT
-- ENTRANCE, over field/Colo45 (native 97's character part).
--
-- What the port did (Phenac's PRE GYM, M1_gym_1F fn 17, the opponent's entrance: native 50 shows the row, a camera
-- and a 2 s wait, then native 97 on the capsule lift (door 136) mode 0xC0 / 0xE4 (the ride) / 0x82 (open, step out)):
--   * the row was SHOWN at its place on the raised arena floor (y 8) while the capsule was still down - its head and
--     shoulders stuck out of the lowered capsule's dome for ~1.5 s before the ride took it down to the lift's joint;
--   * after the open clip, mode 2 put it 25 u further along z in one frame (Colo45's placement) - a jump out of the
--     glass, then its walk.
-- Now:
--   * PARKED: a row standing over a ride set's joint (within PARK_R on the ground, PARK_UP or more above the joint -
--     the lift is down under it) is not drawn until a ride takes it (native 97 bit 0x20) or PARK_MAX s pass: it comes
--     up inside the capsule, as the lift's own design has it;
--   * STEPS OUT: the mode-2 placement is a WALK from the joint to the spot 25 u along z (the script's next walk, native
--     61, takes over from wherever it is); mode 1 stays on the joint (no jump either way).
-- RECONSTRUCTED (not traced in start.dol): the game's own way of keeping the waiting row out of sight; the step out
-- as a walk (the game's mode-2 turn / step is not ported - Colo45). No game data here.

local M = {}
M.ENABLED = true
M.PARK_R = 10      -- u on the ground from the ride joint
M.PARK_UP = 3      -- u above the joint (the lift is down under the row)
M.PARK_MAX = 6.0   -- s a row stays parked without a ride
M.parked = setmetatable({}, { __mode = "k" })
M.stats = { parked = 0, unparked = 0, timeouts = 0, walks = 0, places = 0 }

local function noDraw() return 0 end

local function rideSets(f, C45)
  local okT, t = pcall(function() return require("src.colosseum.field.Door23").table(f) end)
  local doors = f.props and f.props.doors
  if not (okT and t and doors) then return nil end
  local out
  for id, d in pairs(doors) do
    local row = t[id]
    if d and d.a and row and row.joint and (row.clip5 or -1) >= 0 then
      local x, y, z = C45.jointPos(d.a, row.joint + 1)
      if x then out = out or {}; out[#out + 1] = { x = x, y = y, z = z } end
    end
  end
  return out
end

function M.unpark(who, why)
  local p = M.parked[who]
  if not p then return end
  M.parked[who] = nil
  who.draw = p.draw -- (nil: the class's own draw again)
  if why == "timeout" then M.stats.timeouts = M.stats.timeouts + 1 else M.stats.unparked = M.stats.unparked + 1 end
end

-- pure: does a row at (x, y, z) stand over a lowered ride joint j?
function M.over(x, y, z, j)
  local dx, dz = x - j.x, z - j.z
  return dx * dx + dz * dz <= M.PARK_R * M.PARK_R and y >= j.y + M.PARK_UP
end

function M.update(f, dt, C45)
  -- 1. the mode-1 / 2 placements: on the joint, then (mode 2) a walk out instead of the jump
  for i = #C45.pending, 1, -1 do
    local p = C45.pending[i]
    if p.act.clip ~= p.clip or p.act.frame >= p.frames then
      table.remove(C45.pending, i)
      C45.riders[p.who] = nil
      M.unpark(p.who)
      local x, y, z = C45.jointPos(p.act, p.joint)
      if x then
        p.who.x, p.who.y, p.who.z = x, y, z
        if p.step then
          p.who.move = nil
          p.who.path, p.who.pathIx = { { x = x, y = y, z = z + C45.STEP_Z } }, 1
          M.stats.walks = M.stats.walks + 1
        end
        C45.stats.places = C45.stats.places + 1
        M.stats.places = M.stats.places + 1
      end
    end
  end
  -- 2. rows waiting over a lowered lift: not drawn until their ride
  for who, p in pairs(M.parked) do
    if C45.riders[who] then M.unpark(who)
    else
      p.t = p.t + (dt or 0)
      if p.t > M.PARK_MAX then M.unpark(who, "timeout") end
    end
  end
  local sets = rideSets(f, C45)
  if not sets then return end
  for _, n in ipairs(f.npcs or {}) do
    if not M.parked[n] and not C45.riders[n] and not n._lift1Seen and n.x then
      for _, j in ipairs(sets) do
        if M.over(n.x, n.y or 0, n.z, j) then
          M.parked[n] = { t = 0, draw = rawget(n, "draw") }
          n.draw = noDraw
          n._lift1Seen = true -- (parked once: a row left standing there after its own ride is drawn)
          M.stats.parked = M.stats.parked + 1
          break
        end
      end
    end
  end
end

function M.install(C45)
  if not M.ENABLED or type(C45) ~= "table" or C45._lift1 then return end
  C45._lift1 = true
  local oUpdate = C45.update
  C45.update = function(f, dt)
    local ok, e = pcall(M.update, f, dt, C45)
    if not ok then M.lastError = tostring(e) end
    return oUpdate(f, dt)
  end
  local oChar = C45.character
  C45.character = function(f, a, res, wait)
    local r = oChar(f, a, res, wait)
    for who in pairs(C45.riders) do if M.parked[who] then M.unpark(who) end end
    return r
  end
end

return M
