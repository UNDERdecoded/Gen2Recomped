-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EGGS (tag "-- eg1"): THE HATCHING SCREEN's egg (daycare/DayCarePlus.drawScene; its phases, times and keys are unchanged):
--   "oh"      the painted egg stands, stirs once in a while
--   "wobble"  three shakes, each stronger; the shell cracks a step further with each, light in its type's colour comes out
--   "flash"   it bursts: eleven pieces of shell fly off, the light fills the screen
--   "reveal"  the POKeMON stands there, the last pieces fall
-- back() draws what is behind the POKeMON (glow, rays, the egg), front() the falling pieces. Nothing here moves the scene on.
local E = {}
local sin, cos, pi, max, min, floor = math.sin, math.cos, math.pi, math.max, math.min, math.floor
local function Look() return require("src.colosseum.plus.egg.EggLook") end
local function clamp(u) return max(0, min(1, u)) end

-- how far it is open (0..3), how much light comes out (0..1)
function E.state(phase, t, T)
  if phase == "oh" then return 0, 0 end
  if phase == "wobble" then
    local u = t / T.wobble
    return u < 0.13 and 0 or u < 0.45 and 1 or u < 0.78 and 2 or 3, clamp((u - 0.13) / 0.87) ^ 1.6 * 0.75
  end
  return 3, 1
end
-- the shaking: roll (rad), hop (egg heights), yaw
function E.shake(phase, t, T)
  if phase == "oh" then local u = t % 2.2; return u < 0.6 and 0.05 * sin(u / 0.6 * pi * 4) * (1 - u / 0.6) or 0, 0, 0 end
  if phase ~= "wobble" then return 0, 0, 0 end
  local n = T.wobble / 3
  local k, u = floor(t / n), (t % n) / n
  local a = u < 0.62 and (0.13 + 0.09 * k) * sin(u / 0.62 * pi * 4) * (1 - 0.6 * u) or 0
  if t > T.wobble - 0.45 then a = a + 0.035 * sin(t * 95) end
  return a, 0.05 * k * math.abs(sin(clamp(u / 0.62) * pi * 2)), a * 0.5
end

local fan, ray
local function shapes()
  if fan then return end
  local g = love.graphics
  local v = { { 0, 0, 0, 0, 1, 1, 1, 1 } }
  for i = 0, 32 do v[#v + 1] = { cos(i / 32 * 2 * pi), sin(i / 32 * 2 * pi), 0, 0, 1, 1, 1, 0 } end
  fan = g.newMesh(v, "fan", "static")
  ray = g.newMesh({ { 0, 0, 0, 0, 1, 1, 1, 1 }, { 1, -0.085, 0, 0, 1, 1, 1, 0 }, { 1, 0.085, 0, 0, 1, 1, 1, 0 } }, "triangles", "static")
end
E.O, E.F = {}, {}
function E.back(f, sc, W, H, T)
  local g, L = love.graphics, Look()
  local s = sc.shell
  local stage, light = E.state(sc.phase, sc.t, T)
  local fade = sc.phase == "done" and clamp(1 - sc.t / 0.9) or 1
  local c = L.GLOW[s.a]
  local cx, cy, sz = W / 2, H * 0.40, min(W, H)
  shapes()
  if light * fade > 0.01 then
    g.setBlendMode("add")
    local r = sz * (0.34 + 0.22 * light)
    g.setColor(c[1], c[2], c[3], 0.55 * light * fade); g.draw(fan, cx, cy, 0, r, r)
    for i = 1, 11 do
      local a = i * 2.399 + sc.t * (i % 2 == 0 and 0.35 or -0.28)
      local l = sz * (0.42 + 0.20 * sin(i * 1.7 + sc.t * 5)) * (0.5 + light)
      g.setColor(c[1], c[2], c[3], 0.34 * light * light * fade); g.draw(ray, cx, cy, a, l, l * (1 + i % 3))
    end
    g.setBlendMode("alpha")
  end
  if sc.phase == "reveal" or sc.phase == "done" then return true end
  if sc.phase == "oh" and stage == 0 then local n = 1 + floor(sc.t / 0.08); if n <= 3 then L.image(s, n) end end -- (the cracks' pictures, one at a time)
  local roll, hop, yaw = E.shake(sc.phase, sc.t, T)
  local O = E.O
  O.yaw, O.roll, O.stage, O.zoom, O.fly = yaw, roll, stage, 1.75, nil
  O.x, O.y = -0.5 * sin(roll), hop - 0.5 * (1 - cos(roll)) -- it rocks on its lower end
  local px = floor(sz * 0.92)
  if sc.phase == "flash" then O.fly = 0.42 * (sc.t / T.flashIn) ^ 0.8; px = floor(sz * 1.56); O.zoom = 1.75 * 1.56 / 0.92 end -- (room for the pieces)
  local cv = L.live(f, sc.views, s, px, px, O)
  if not cv then return false end
  g.setColor(1, 1, 1, 1); g.draw(cv, cx - px / 2, cy - px / 2)
  if light > 0.05 then g.setBlendMode("add"); g.setColor(c[1], c[2], c[3], 0.30 * light); g.draw(fan, cx, cy, 0, sz * 0.24, sz * 0.27); g.setBlendMode("alpha") end
  return true
end
function E.front(f, sc, W, H, T)
  local t = sc.phase == "reveal" and sc.t or sc.phase == "done" and sc.t + T.flashOut or nil
  if not t or t > 1.1 then return end
  local g, sz = love.graphics, min(W, H)
  local px = floor(sz * 1.56)
  local F = E.F
  F.zoom, F.stage, F.fly = 1.75 * 1.56 / 0.92, 3, 0.42 + t * 0.95
  local cv = Look().live(f, sc.views, sc.shell, px, px, F)
  if cv then g.setColor(1, 1, 1, clamp((1.1 - t) / 0.35)); g.draw(cv, W / 2 - px / 2, H * 0.40 - px / 2) end
end
return E
