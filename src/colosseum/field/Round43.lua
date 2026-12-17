-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 43'S PIECES, installed with the room's natives (FieldScripts), after round 42's:
--   * SaveRules43: the port's automatic saves wait while a story sequence is
--     unfinished (the dome-11 mail soft lock); the game's own saves (PC, native
--     223) always save. M.SAVE_RULES = false turns it off.
--   * field/Path43: native 74's mode 3 (a looping path: Phenac's pond runners).
--   * SaveQueue42 is now scoped to Colosseum's field (see that file).
--   * SCENE CAMERAS DRAW EVERYONE (user report: arriving in Pyrite, the camera
--     pans to CAIL and OFFICER JOHNSON and neither is there). The graphics
--     options' CHARACTER DISTANCE (render/gfx/Gfx.lodSkip) leaves out people
--     farther than the setting from the WALKING camera's target - Wes - also
--     while a scene's script / event camera (natives 40 / 140 / 42) looks
--     somewhere else: a scene shot far from Wes lost its actors. The game has
--     no such distance rule; while a scene camera is up nobody is left out.
--     M.SCENE_LOD = false turns this off.
local M = {}
M.stats = { sceneDraws = 0 }

-- is a scene's camera (script or event camera) showing the field now?
function M.sceneCamera(owner)
  local cut = owner and owner.scripts and owner.scripts.cut
  return cut ~= nil and cut.cam ~= nil
end

function M.installLod()
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if type(Gfx) ~= "table" or type(Gfx.lodSkip) ~= "function" or Gfx._r43lod then return end
  Gfx._r43lod = true
  local oSkip = Gfx.lodSkip
  Gfx.lodSkip = function(a, ...)
    local st = Gfx.frame
    if M.SCENE_LOD ~= false and st and st.kind == "field" and M.sceneCamera(st.owner) then
      M.stats.sceneDraws = M.stats.sceneDraws + 1
      return false
    end
    return oSkip(a, ...)
  end
end

function M.install(scripts, t)
  pcall(M.installLod)
  pcall(function() require("src.colosseum.field.Path43").install(scripts, t) end) -- looping character paths (native 74's mode)
  if M.SAVE_RULES ~= false then pcall(function() require("src.colosseum.field.SaveRules43").install(scripts, t) end) end
end

return M
