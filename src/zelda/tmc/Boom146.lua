-- Round 146: the flying boomerang was never drawn (port bug).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/playerItem/playerItemBoomerang.c): PLAYER_ITEM_BOOMERANG is an ordinary
-- sprite entity -- once thrown (animIndex != 11) it is drawn spinning (SetAffineInfo) wherever it flies, for the
-- Boomerang and the Magic Boomerang alike.
--
-- The port's flying boomerang (ItemBoomerang.lua, round 26) has a drawGhost (M.drawFly) but no `sprite` field, and
-- Field:drawEntities only gathers entities with a sprite: the flight, the hover of the Magic Boomerang and the way
-- back were invisible (only the boomerang in Link's hand was drawn, by ItemBoomerang.draw).  Found in round 146 while
-- the Magic Boomerang was played (harness shots: Link throwing, nothing in the air).
--
-- Here: while Field:drawEntities gathers its list, Link's flying boomerang (action 2 / 3, not deleted) carries the
-- fly sprite's id, so it is sorted with the other sprites (ResolveOamDrawPriority's y order) and drawn by its own
-- drawGhost; the field is taken off again at once (no other pass sees it).  No ROM data here.
local Field = require("src.zelda.tmc.Field")
local IB = require("src.zelda.tmc.ItemBoomerang")

local M = {}
M.OFF = false -- tests / before-after runs

-- the boomerang Field:drawEntities should gather this frame, or nil
function M.flying(f)
  if M.OFF then return nil end
  local p = f and f.player
  local b = p and p._r26boom
  if not b or b.deleted or b.hidden or (b.action or 1) == 1 or b.sprite ~= nil or not b.drawGhost then return nil end
  return b
end

local gather0 = Field.drawEntities
M.gather0 = gather0
Field.drawEntities = function(self, top)
  local b = M.flying(self)
  if not b then return gather0(self, top) end
  b.sprite = IB.SPRITE_FLY
  local ok, res = pcall(gather0, self, top)
  b.sprite = nil
  if not ok then error(res, 0) end
  return res
end

return M
