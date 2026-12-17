-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ROOMS' MOVING PARTS IN THE FIELD (models round 2): rec.ambient (models/BigSetImport)
-- - fans, windmill blades, rollers, lamps - each a skinned model of its big set's
-- skeleton, looping its first clip at 0.5 frames per 60 Hz tick, its material clip following
-- (round 4: FROM CODE, the room loader 0x801134E4 - models/RoomAnim; in 15 floors the material
-- clip runs on its own at 0.35 a tick, a.matFrame).
-- While one plays, the room's static copy of those parts (rec.ambient[i].hide: the room
-- materials) is not drawn. Hooks: field/FieldProps load / update / draw / release
-- ("-- models" lines). MatAnim's CmdlMesh.draw wrapper honours cm._maHide.

local Amb = {}
Amb.OFF = false
Amb.RATE = 0.5 * 60 -- clip frames per second
Amb.stats = { loaded = 0, hidden = 0, frames = 0 }

function Amb.load(props, rec)
  Amb.release(props)
  if Amb.OFF or type(rec) ~= "table" or type(rec.ambient) ~= "table" then return 0 end
  local f = props.f
  local Actor = require("src.colosseum.field.FieldActor")
  local list = {}
  local hide = {}
  -- r4: the room loader's rule (models/RoomAnim): material layer at 0.35 on its own in 15 floors
  local RA = require("src.colosseum.models.RoomAnim")
  local slow = RA.slowMat(RA.doc(f), rec.archive, rec.field and rec.field.rid)
  props.matRate = RA.matRate(slow)
  props.slowMat = slow
  if f and f.room then f.room._maRate = props.matRate end
  for _, r in ipairs(rec.ambient) do
    if r.file and r.anim then
      local m = Actor.model(f, r)
      local clip = m and m.mesh and m.mesh.skin and m.anims and Actor.clip(m, 1)
      if clip then
        local a = Actor.new(m, nil, 0, 0, 0, 0)
        a.clip, a.clipIx, a.frame, a.role = clip, 1, 0, "ambient"
        a.ambSet = r.set -- r5: the room set it is (a door row / native 97 can take it over: models/PropAnim)
        if slow then a.matFrame = 0 end -- r4: its own material clock (MatAnim.posed reads it)
        list[#list + 1] = a
        for _, k in ipairs(r.hide or {}) do hide[k] = true; Amb.stats.hidden = Amb.stats.hidden + 1 end
        Amb.stats.loaded = Amb.stats.loaded + 1
      end
    end
  end
  props.ambient = list
  if f and f.room and next(hide) then f.room._maHide, f.room._maVisible = hide, nil end
  return #list
end

function Amb.release(props)
  props.ambient = nil
  local f = props.f
  if f and f.room then f.room._maHide, f.room._maVisible = nil, nil end
end

function Amb.update(props, dt)
  for _, a in ipairs(props.ambient or {}) do
    if a.paHeld then goto continue end -- r5: a door row / native 97 holds this set's clip (models/PropAnim steps it)
    local len = math.max(1, a.clip.frames or 1)
    a.frame = (a.frame + (dt or 0) * Amb.RATE) % len
    if a.matFrame then a.matFrame = a.matFrame + (dt or 0) * (props.matRate or Amb.RATE) end -- MatAnim loops it by the clip's end
    ::continue::
  end
end

function Amb.draw(props, vp, view, opts)
  local n = 0
  for _, a in ipairs(props.ambient or {}) do n = n + (a:draw(vp, view, opts) or 0); Amb.stats.frames = Amb.stats.frames + 1 end
  return n
end

-- the parts a hidden set leaves (CmdlMesh parts by material number), cached on the mesh
function Amb.visible(cm)
  local v = cm._maVisible
  if v then return v end
  local hideFirst = {}
  for k, mat in ipairs((cm.info and cm.info.materials) or {}) do if cm._maHide[k] then hideFirst[(mat.first or 0) + 1] = true end end
  v = {}
  for _, p in ipairs(cm.parts or {}) do if not hideFirst[p.first] then v[#v + 1] = p end end
  cm._maVisible = v
  return v
end

return Amb
