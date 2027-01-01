-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE "SPOTTED" MARK (story round 60; user bug: the port drew a white disc with a red "!").
-- Script native 131 (s, id, k) = 0x80181EB0 in start.dol (USA): it makes a temporary character object from
-- model id 0x0F850400 (0x801CBA0C -> 0x8018E050: the field's common surprise model, the cache's `bikkuri00`
-- in field_common - a small 3D "!" with its own 24-frame clip), attaches it to the named character
-- (0x801845E4 with the character model's attach byte, row +0x09, 0x8018F698), plays its clip
-- (0x801CB834(obj, 0, 0, 0)) and plays sound 0x47. Trainers that spot Wes run the same native from their
-- sight scripts, so both cases are this mark.
-- RECONSTRUCTED: the attach point (the port puts the model's own bottom a little over the character's head
-- - online/ColoEmote7's placement - instead of the attach joint), the mark turned to the camera, and its time
-- on screen (the clip once, then held, M.SECONDS in all).
-- No game data here (the model is named by its file name; ids are the game's numbers).

local M = {}
M.ON = true
M.SND = 0x47
M.SECONDS = 1.2
M.UNLIT = { amb = { 1, 1, 1 }, inf = {} }
M.stats = { shown = 0, drawn = 0, noModel = 0 }

-- native 131 for actor `who` (cut = the FieldCutscene); false -> the port's old mark
function M.add(cut, who)
  if not (M.ON and cut and who and cut.f) then return false end
  local E7 = require("src.colosseum.online.ColoEmote7")
  if not E7.actor(cut.f) then M.stats.noModel = M.stats.noModel + 1; return false end
  cut.spot60 = cut.spot60 or {}
  cut.spot60[#cut.spot60 + 1] = { a = who, t = 0 }
  pcall(function() require("src.colosseum.ColosseumAudio").play(M.SND) end)
  M.stats.shown = M.stats.shown + 1
  return true
end

function M.update(cut, dt)
  local l = cut and cut.spot60
  if not l then return end
  local keep = {}
  for _, s in ipairs(l) do s.t = s.t + dt; if s.t < M.SECONDS then keep[#keep + 1] = s end end
  cut.spot60 = #keep > 0 and keep or nil
end

-- crown1 (seen 2026-12-31): the clip runs at the game's own rate like every other model (0.5 a tick = 30 frames a second, field/FieldActor
-- CLIP_RATE); at 60 the crown was gone after a third of a second
function M.rate()
  local A = require("src.colosseum.field.FieldActor")
  return (A.FPS or 60) * (A.CLIP_RATE or 0.5)
end

-- in the field's 3D pass
function M.draw3d(f, vp, view, opts)
  local cut = f.scripts and f.scripts.cut
  local l = cut and cut.spot60
  if not l then return end
  local E7 = require("src.colosseum.online.ColoEmote7")
  local a = E7.actor(f)
  if not a then return end
  local facing = math.deg(f.camYaw or 0) + (E7.FACING_ADD or 0)
  local base = a.m and a.m.rec and a.m.rec.bmin and a.m.rec.bmin[2] or 0
  for _, s in ipairs(l) do
    local w = s.a
    a.x, a.y, a.z = w.x, w.y + (w.height or 17) + (E7.GAP or 2) - base, w.z
    a.facing = facing
    a.frame = math.min((a.clip and a.clip.frames or 1) - 0.001, s.t * M.rate())
    love.graphics.setColor(1, 1, 1, 1)
    local rec = a.m and a.m.rec
    local keep = rec and rec.lights
    if rec and M.UNLIT then rec.lights = M.UNLIT end -- RECONSTRUCTED: drawn at full light (the model's own light set left it dark)
    if pcall(a.draw, a, vp, view, opts) then M.stats.drawn = M.stats.drawn + 1 end
    if rec then rec.lights = keep end
  end
end

return M
