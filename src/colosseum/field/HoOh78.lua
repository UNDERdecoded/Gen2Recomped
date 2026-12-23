-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- story78: THE HO-OH GIFT SCENE WITH THE GAME'S OWN CAMERA (HoOh78Import: sequence 161 = wzx_present_00's head
-- DAT = a camera set + a light set, no records). field/HoOh73 draws the scene; when the cache has the piece, the
-- model is drawn full screen through that camera (eye, interest, fov, near / far; the model at the origin as
-- 0x801DE190 makes it, unrotated) and lit by the set's ambient and first infinite light. The model's motion is
-- its own idle clip (sequence 161 has no motion records). Without the piece: round 74's framing (FieldSummary17).

local M = {}

M.ON = true

function M.doc(f)
  if not f then return nil end
  if f.hooh78 == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.HoOh78Import").PATH)
    f.hooh78 = (ok and type(d) == "table" and d.cam and d.cam.eye and d.cam.at) and d or false
  end
  return f.hooh78 or nil
end

-- the view's camera from the piece (aspect = the screen's); returns true when applied
function M.apply(view, d, aspect)
  if not (M.ON and view and view.cam and d and d.cam) then return false end
  local c, k = view.cam, d.cam
  local e, a = k.eye, k.at
  c.eye, c.target = { e[1], e[2], e[3] }, { a[1], a[2], a[3] }
  c.centre = { a[1], a[2], a[3] }
  c.dist = math.sqrt((e[1] - a[1]) ^ 2 + (e[2] - a[2]) ^ 2 + (e[3] - a[3]) ^ 2)
  c.fovy = math.rad((k.fov and k.fov > 1 and k.fov < 170) and k.fov or 35)
  c.aspect = aspect or c.aspect
  c.rotX, c.rotY = 0, 0
  local L = d.lights
  if L then
    if L.ambient then c.ambient = L.ambient[1] or c.ambient end
    local inf = L.infinite and L.infinite[1]
    if inf then
      c.light = { a[1] + inf[1] * 100, a[2] + inf[2] * 100, a[3] + inf[3] * 100 }
      c.white = inf[4] or c.white
    end
  end
  view.hooh78 = true
  return true
end

return M
