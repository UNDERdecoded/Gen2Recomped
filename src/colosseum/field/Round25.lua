-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 25'S FIELD PIECES, installed with the room's natives (FieldScripts):
--   * treasure boxes (field/Box25),
--   * prize money: natives 133 / 183 / 187 / 188 and the won battle's pay
--     (battle/Prize25),
--   * the trainer AI's switch and item actions (battle/Battle25AI),
--   * the HUD's floor: Field only noted the floor triangle when Wes walked,
--     so after a warp or a scene's placement (native 59, which already snaps
--     him to the floor) the HUD read "floor -" though he stood on it. The
--     floor under him is looked up again whenever something other than a
--     walk moved him.

local M = {}

local function floorHud(f)
  local p = f.player
  if not (p and f.coll) then return end
  if p._r25x == p.x and p._r25y == p.y and p._r25z == p.z and p.floorAttr then return end
  local _, t = f.coll:floorAt(p.x, p.z, p.y + 1, 2)
  p.floorAttr = t and t.attr or nil
  p._r25x, p._r25y, p._r25z = p.x, p.y, p.z
end

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Box25").install(scripts) end)
  pcall(function() require("src.colosseum.battle.Prize25").natives(scripts, t) end)
  pcall(function() require("src.colosseum.battle.Prize25").install(require("src.colosseum.battle.BattleApp")) end)
  pcall(function() require("src.colosseum.battle.Battle25AI").install(require("src.colosseum.battle.BattleApp")) end)
  local f = scripts and scripts.f
  if f and not f._round25 then
    f._round25 = true
    local orig = f.update
    f.update = function(self, dt, ...)
      local r = orig(self, dt, ...)
      pcall(floorHud, self)
      return r
    end
  end
end

return M
