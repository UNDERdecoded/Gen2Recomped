-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE BATTLE STAGES' MOVING PARTS (models round 4). The battle stages are floors too (M1_out_bf is
-- floor 202 ...): the same room loader (models/RoomAnim, start.dol 0x801134E4) plays every model
-- set's first clip there. Here the stage's rec.ambient models (models/BigSetImport) are loaded,
-- stepped and drawn with the stage exactly as models/Ambient does in the field, and the stage's
-- static copy of those parts is hidden; the static stage's material clips run at the floor's rate.
-- Installed on battle/BattleApp by its "-- models r4" line (wraps loadScene / update / release;
-- the stage mesh's own draw draws the moving parts in the same pass and camera).

local S = {}
S.OFF = false
S.stats = { stages = 0, parts = 0 }

function S.load(ba)
  S.release(ba)
  pcall(function() require("src.colosseum.models.SkyFar").attachBattle(ba) end) -- r5: the stage's sky lies past the battle camera's 4,000 far plane
  local stage, rec, f = ba.stage, ba.stageRec, ba.f
  if S.OFF or not (stage and rec and f) then return 0 end
  local RA = require("src.colosseum.models.RoomAnim")
  stage._maRate = RA.matRate(RA.slowMat(RA.doc(f), rec.archive or ba.stageName, rec.field and rec.field.rid))
  -- r5: the stage's SMALL sets (rec.props: RoomProps, kept apart from the static stage mesh) - the battle drew
  -- none of them; on Phenac's / Pyrite's / Agate's stages one of them is the SKY (a 2-joint set turning its
  -- dome: M1_out_bf set 3, r 1,843). The room loader loops every set's first clip at 0.5 a tick (RoomAnim).
  local Actor = require("src.colosseum.field.FieldActor")
  local small = {}
  for _, pr in ipairs(type(rec.props) == "table" and rec.props or {}) do
    if pr.file and pr.anim then
      local okM, m = pcall(Actor.model, f, pr)
      if okM and m and m.mesh and m.mesh.skin and m.anims then
        local a = Actor.new(m, nil, 0, 0, 0, 0)
        local c = Actor.clip(m, 1)
        a.clip, a.clipIx, a.frame, a.role = c or false, c and 1 or nil, 0, "prop"
        small[#small + 1] = a
      end
    end
  end
  local Amb = require("src.colosseum.models.Ambient")
  local props = { f = setmetatable({ room = stage }, { __index = f }), small = small }
  local n = (type(rec.ambient) == "table" and #rec.ambient > 0) and Amb.load(props, rec) or 0
  if n == 0 and #small == 0 then return 0 end
  S.stats.small = (S.stats.small or 0) + #small
  ba._stageAmb = props
  local oDraw = stage.draw
  stage.draw = function(self, vp, opts, ...)
    local r = oDraw(self, vp, opts, ...)
    if ba._stageAmb == props then
      local o2 = { flipY = opts and opts.flipY, texMatrix = opts and opts.texMatrix }
      pcall(Amb.draw, props, vp, opts and opts.view, o2)
      for _, a in ipairs(props.small or {}) do pcall(a.draw, a, vp, opts and opts.view, o2) end -- r5: the small sets (the sky)
    end
    return r
  end
  S.stats.stages = S.stats.stages + 1
  S.stats.parts = S.stats.parts + n
  return n
end

function S.update(ba, dt)
  local props = ba._stageAmb
  if props then
    require("src.colosseum.models.Ambient").update(props, dt)
    for _, a in ipairs(props.small or {}) do
      if a.clip then a.frame = (a.frame + (dt or 0) * 30) % math.max(1, a.clip.frames or 1) end -- 0.5 frames a tick, looping
    end
  end
end

function S.release(ba)
  local props = ba._stageAmb
  if props then pcall(require("src.colosseum.models.Ambient").release, props) end
  ba._stageAmb = nil
  if ba.stage then ba.stage.draw = nil end -- back to the class's draw
end

function S.install(BA)
  if type(BA) ~= "table" or BA._stageAnim then return end
  BA._stageAnim = true
  local oLoad, oUpdate, oRelease = BA.loadScene, BA.update, BA.release
  BA.loadScene = function(self, ...)
    local r = oLoad(self, ...)
    local ok, e = pcall(S.load, self)
    if not ok then S.stats.lastError = e end
    return r
  end
  BA.update = function(self, dt, ...)
    pcall(S.update, self, dt)
    return oUpdate(self, dt, ...)
  end
  BA.release = function(self, ...)
    pcall(S.release, self)
    return oRelease(self, ...)
  end
end

return S
