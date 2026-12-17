-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WES IN THE SAVE SUMMARY (front round 4): the CONTINUE screen's 3D Wes.
--
-- FROM CODE (start.dol): the top menu hands the member viewer a CHARACTER
-- (0x8010A010 with id 0x00F70400: file 0xF7 of type 4 - the cache's
-- characters row with file 247, Wes's field model ken_b1); the viewer's task
-- (0x8010A88C, the character path) makes it with 0x80113D58, plays its
-- motion at rate 0.5 (0x800EC9DC with .sdata2 0.5) and turns its root by
-- (-5, 15, 0) degrees like a POKeMON's; the camera (0x8010AB00) is the
-- member viewer's - fov 35, d = 0.8 x max(size) / class / tan(17.5) x zoom
-- with class and zoom both 1.0 for a character (the .sdata2 1.0 the
-- character path loads). Window 0x16's element 722 (-10, -80, 320 x 640,
-- no picture) is where the viewer's texture lands.
-- RECONSTRUCTED: the motion (the viewer's +0x1C motion word is not read:
-- the model's idle clip), the texture's size (the viewer clamps 256..640 x
-- 256..480: the port renders the element's own aspect), the bounding box
-- (the cache's bind-pose box, as the summary's POKeMON).

local M = {}
M.OFF = false
M.FILE = 0xF7          -- character id 0x00F70400: file 0xF7, type 4
M.EL = 722             -- window 0x16's model box
M.RATE = 0.5           -- 0x800EC9DC(model, 0.5)
M.stats = { draws = 0, err = nil }

-- pure: the viewer's camera distance for a character (class 1.0, zoom 1.0)
function M.distance(size, fill, halfTan)
  return (fill or 0.8) * size / 1.0 / math.tan(halfTan or math.rad(17.5)) * 1.0
end

-- the character's model record (Field:modelRec's rule over the cache index)
local function record(pf)
  local idx = pf.index or {}
  local name
  for _, row in pairs(idx.characters or {}) do if row.file == M.FILE and row.name then name = row.name; break end end
  if not name then return nil end
  local best
  for _, list in ipairs({ idx.models or {}, idx.trainers or {} }) do
    for _, rec in ipairs(list) do
      if rec.name == name and rec.anim then
        if rec.archive == "field_common" then return rec end
        best = best or rec
      end
    end
  end
  return best
end

-- the view state (FieldSummary17's shape: model, clip, frame, cam)
function M.view(fe)
  if fe.front4wes ~= nil then return fe.front4wes or nil end
  fe.front4wes = false
  local pf = fe.pf
  if not (pf and pf.texCache) then return nil end
  local rec = record(pf)
  if not (rec and rec.bmin and rec.bmax) then M.stats.err = "no record"; return nil end
  local A = require("src.colosseum.field.FieldActor")
  local ok, model = pcall(A.model, pf, rec)
  if not (ok and model and model.mesh) then M.stats.err = "model: " .. tostring(ok and model and model.err or model); return nil end
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(pf)
  local v = d and d.view or {}
  local mn, mx = rec.bmin, rec.bmax
  local cx, cy, cz = (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2, (mn[3] + mx[3]) / 2
  local size = math.max(mx[1] - mn[1], mx[2] - mn[2])
  local dist = M.distance(size, v.fill, v.halfTan)
  local eye = { v.eyeX or 1, cy, dist }
  local st = { key = "wes", rec = rec, model = model, frame = 0, t = love.timer.getTime() }
  st.clipIx = A.roleClip(model, nil, "idle")
  st.clip = A.clip(model, st.clipIx)
  st.cam = { eye = eye, target = { 0, cy, cz }, light = { eye[1] - (v.lightDx or 20), eye[2] + (v.lightDy or 40), eye[3] },
    centre = { cx, cy, cz }, dist = dist, fovy = math.rad(v.fovy or 35), aspect = 0.5,
    rotX = v.rotX or math.rad(-5), rotY = v.rotY or math.rad(15),
    ambient = (v.ambient and v.ambient[1] or 80) / 255, white = (v.light and v.light[1] or 255) / 255 }
  fe.front4wes = st
  return st
end

-- draw Wes into window 0x16's element 722 (inside the front end's ui:begin)
function M.draw(fe)
  if M.OFF then return false end
  local W, ui = fe.W, fe.ui
  if not (W and ui) then return false end
  local box
  for _, el in ipairs(W:elements(0x16)) do if el.i == M.EL then box = el.e end end
  if not box then return false end
  local st = M.view(fe)
  if not st then return false end
  local S = require("src.colosseum.field.FieldSummary17")
  local s = math.min(2, ui.s or 1)
  local bw, bh = math.abs(box.w), box.h
  local w, h = math.max(32, math.floor(bw * s + 0.5)), math.max(32, math.floor(bh * s + 0.5))
  st.cam.aspect = bw / bh
  -- the motion at rate 0.5: half of the time since the last frame
  local now = love.timer.getTime()
  if st.t then st.t = now - (now - st.t) * M.RATE end
  local ok, cv = pcall(S.render, st, w, h)
  if not (ok and cv) then M.stats.err = tostring(cv); return false end
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  g.draw(cv, box.x, box.y, 0, bw / w, bh / h)
  M.stats.draws = M.stats.draws + 1
  return true
end

return M
