-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAILBIKE round 2: THE PASSENGER CAR IN MOTION (COLOSSEUM_PLUS.md 42.5). plus:rail_car's scenery strips (props
-- `rail_sc_<layer>_<n>`, original models lib_rb2_far / _mid / _near) slide past the windows at the speed of their layer -
-- far mesas slow, the rock cut faster, the telegraph poles fastest (parallax) - wrapping round so the desert never ends, with
-- a slight sway (the land bobbing against the car). A non-interactive script thread runs it (RailScript's p.railScenery, from
-- the car's walk-in and from the ride): it stops by itself when Wes leaves the car. No hook in a shared file.
-- Pure where it can be (M.advance takes plain numbers; the test drives it).

local M = {}
M.ROOM = "plus:rail_car"
-- layer -> { speed u/s (the land runs toward -x: the train heads +x), strip length (wrap span = 2 strips) }
M.LAYERS = { far = { speed = 22, len = 800 }, mid = { speed = 120, len = 600 }, near = { speed = 380, len = 400 }, south = { speed = 380, len = 400 } }
M.SWAY = { amp = 0.7, hz = 1.3 }
M.stats = { frames = 0, wraps = 0, runs = 0 }

-- one strip's new x after dt (pure): moving -x, wrapping back by 2 strips once past -len
function M.advance(x, speed, len, dt)
  x = x - speed * dt
  if x < -len then x = x + 2 * len; M.stats.wraps = M.stats.wraps + 1 end
  return x
end

local function sess() local ok, B = pcall(require, "src.colosseum.plus.PlusBoot"); return ok and B.active or nil end
local function field() local s = sess(); local ok, f = pcall(function() return s.field:field() end); return ok and f or nil end

-- the strips of the room now: { actor, layer, y0 }
function M.strips(f)
  local out = {}
  for _, a in ipairs(f and f.npcs or {}) do
    local id = a.plus and a.plus.id
    local layer = type(id) == "string" and id:match("^rail_sc_(%a+)_%d+$")
    if layer and M.LAYERS[layer] then
      a._rbY0 = a._rbY0 or a.y
      out[#out + 1] = { a = a, layer = layer }
    end
  end
  return out
end

function M.step(f, dt, t)
  dt = math.min(dt or 0, 0.1)
  local bob = math.sin((t or 0) * math.pi * 2 * M.SWAY.hz) * M.SWAY.amp
  for _, s in ipairs(M.strips(f)) do
    local L = M.LAYERS[s.layer]
    s.a.x = M.advance(s.a.x, L.speed, L.len, dt)
    s.a.y = s.a._rbY0 + (s.layer == "far" and bob * 0.3 or bob)
    s.a.merged = nil
  end
  M.stats.frames = M.stats.frames + 1
end

-- the thread's body (p = a script api; returns when the car is left)
function M.loop(p)
  M.stats.runs = M.stats.runs + 1
  local t = 0
  while true do
    local f = field()
    if not (f and f.rec and f.rec.name == M.ROOM) then return end
    local dt = (love and love.timer and love.timer.getDelta()) or (1 / 60)
    t = t + dt
    M.step(f, dt, t)
    p.wait(0)
  end
end

return M
