-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 107: the figurine completion's item rule.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/playerItemUtils.c GiveItemWithCutscene, used by CreateItemEntity and
-- InitItemGetSequence -- chests, shops, rewards): ITEM_SHELLS with gSave.stats.hasAllFigurines becomes ITEM_RUPEE50
-- with type2 0.  (ITEM_SHELLS30, the shop's bag of 30, is not changed; a shell picked up from the ground goes through
-- the ground item's own GiveItem.)  hasAllFigurines is set by FigurineDevice_LostOrFinishedMessage (Figurines.lua).
-- The drop tables' no-shells modifier: Drops.lua (Drops.hasAllFigurines).
local M = {}

M.ITEM_SHELLS, M.ITEM_RUPEE50 = 0x3F, 0x57

function M.swap(f, item, param)
  if item == M.ITEM_SHELLS and require("src.zelda.tmc.Drops").hasAllFigurines(f) then return M.ITEM_RUPEE50, 0 end
  return item, param
end

do
  local Field = require("src.zelda.tmc.Field")
  if not Field._drops107 then
    Field._drops107 = true
    local give0 = Field.giveItem
    Field.giveItem = function(self, item, param, delay)
      item, param = M.swap(self, item, param)
      return give0(self, item, param, delay)
    end
  end
end

return M
