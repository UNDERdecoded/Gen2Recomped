-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SKIES BEYOND THE FAR PLANE (models round 5, user bug "no skybox in battles"). No disc data here.
--
-- The outdoor rooms and battle stages carry their sky as ordinary geometry of the room DAT: a textured
-- dome / backdrop set far out (read on the disc, scratch models5/lua/sky5.lua: S1_out_bf and D1_out_bf
-- r 10,301, D2_cloud_1_bf / D2_valley_1_bf 11,322, D4_casino_colo_bf 13,534, M2_out_bf 6,456, M3_out_bf
-- 2,310; the field rooms S1_out / D1_out 10,301, D4_out 9,527, D2_out 4,789, M2_out 3,917). The import
-- keeps it (it is in the stage mesh), but the battle camera (BattleApp:camera and battle/Cam36Battle.view)
-- projects with a far plane of 4,000 and the field with 1.5 x the room's core bounds (min 2,000), so the
-- sky was clipped away and the clear colour showed. Here the far plane of those projections is moved out
-- to FAR (the near plane and everything else kept): the battle per instance (models/StageAnim's load
-- hook), the field through FieldProps' per-frame update (models/PropAnim), field.far raised.
-- RECONSTRUCTED: the game's own far plane is not read (GX projection set-up); FAR only has to hold the
-- farthest sky vertex plus the camera's offset.

local M = {}
M.OFF = false
M.FAR = 16000
M.stats = { battles = 0, fields = 0 }

-- a perspective matrix (row-major, ModelMesh.perspective's layout) with its far plane moved to `far`
local function refar(P, far)
  local A, B = P[11], P[12]
  if not (A and B) or math.abs(A - 1) < 1e-9 then return nil end
  local near = B / (A - 1) -- A = (f + n) / (n - f), B = 2 f n / (n - f)
  if not (near > 0 and near < far) then return nil end
  local out = {}
  for i = 1, 16 do out[i] = P[i] end
  out[11] = (far + near) / (near - far)
  out[12] = 2 * far * near / (near - far)
  return out
end
M.refar = refar

-- the inverse of a rigid view matrix (rotation + translation, row-major 4x4)
local function invRigid(V)
  local r = { V[1], V[5], V[9], V[2], V[6], V[10], V[3], V[7], V[11] } -- R^T
  local tx, ty, tz = V[4], V[8], V[12]
  return { r[1], r[2], r[3], -(r[1] * tx + r[2] * ty + r[3] * tz),
           r[4], r[5], r[6], -(r[4] * tx + r[5] * ty + r[6] * tz),
           r[7], r[8], r[9], -(r[7] * tx + r[8] * ty + r[9] * tz),
           0, 0, 0, 1 }
end

-- vp = P * view -> P' * view with the far plane at `far`; nil when vp is not of that form
function M.extend(vp, view, far)
  local MM = require("src.colosseum.render.ModelMesh")
  if type(vp) ~= "table" or type(view) ~= "table" then return nil end
  local P = MM.mul4(vp, invRigid(view))
  local P2 = refar(P, far or M.FAR)
  if not P2 then return nil end
  return MM.mul4(P2, view)
end

-- a battle (BattleApp instance): its camera (whatever wraps BA.camera) projects to FAR
function M.attachBattle(ba)
  if M.OFF or not ba or ba._skyFar then return end
  ba._skyFar = true
  M.stats.battles = M.stats.battles + 1
  ba.camera = function(self, vw, vh, ...)
    local cls = getmetatable(self) and getmetatable(self).__index
    local vp, view = cls.camera(self, vw, vh, ...)
    if not M.OFF and vp and view then
      local far = M.FAR
      pcall(function() far = require("src.colosseum.models.Sky23").farFor(self.stage and self.stage.info, M.FAR) end) -- xd23 sky: the stage's own bounds (XD's ship deck sky lies past 16,000)
      local ok, vp2 = pcall(M.extend, vp, view, far)
      if ok and vp2 then return vp2, view end
    end
    return vp, view
  end
end

-- a field: its far plane (Field:camera uses self.far) at least FAR
function M.field(f)
  if M.OFF or not f then return end
  local want = M.FAR
  pcall(function() want = require("src.colosseum.models.Sky23").farFor(f.room and f.room.info, M.FAR) end) -- xd23 sky: the room's own bounds
  if (f.far or 0) < want then
    f.far = want
    M.stats.fields = M.stats.fields + 1
  end
end

return M
