-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 44'S PIECES, installed with the room's natives (FieldScripts), after round 43's:
--   * field/Path44: a scripted move's speed and clip from the game's code
--     (0x80188214 on the path's +0x58 = native 69's value, the character
--     table's walk / run strides); native 74 resets that speed to 1.0
--     (0x80183F8C), as the game does, so a path started without native 69
--     walks at the walk speed.
--   * field/Idle44: the room rows' own movement types (flag byte, low 3
--     bits): 2 = wander within 15 units of home, 3 = look round; a script
--     move on the character ends them, as in the game.
--   * field/Partner44: Rui's follow (trail, steering, stuck warp) from the code.
--   * field/Heart44: the heart gauge's change / level / walking steps from the code.
--   * battle/Cure44: the player's status-cure items in battle (effect row +0x03).
local M = {}

M._wrapped = setmetatable({}, { __mode = "k" })
M._tables = setmetatable({}, { __mode = "k" }) -- natives tables already done

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Path44").install() end)
  pcall(function() require("src.colosseum.field.Idle44").install(scripts, t) end) -- the rows' own movement types (wander / look round)
  pcall(function() require("src.colosseum.field.Partner44").install() end) -- Rui's follow: trail + steering from the code, the player's collision
  pcall(function() require("src.colosseum.field.Place70").install() end) -- story70: her arrival spot 9.0 behind Wes (0x8012F610), after Partner44's
  pcall(function() require("src.colosseum.field.Heart44").install() end) -- the heart gauge's change / level / steps exactly as the code
  pcall(function() require("src.colosseum.battle.Cure44").install() end) -- the player's status-cure items in battle (the effect rows' cure bits)
  local C = require("src.colosseum.field.FieldCutscene")
  local n = C.N and C.N.PATH_GO or 74
  local o = t and t[n]
  if o and not M._wrapped[o] and not M._tables[t] then
    M._tables[t] = true
    local f = function(vm, th, a, recv)
      local cut = scripts and scripts.cut
      local who = cut and cut:who(a[2], a[3])
      if who then who.speedK = nil end -- native 74: the path's speed back to the default (1.0)
      return o(vm, th, a, recv)
    end
    M._wrapped[f] = true
    t[n] = f
  end
end

return M
