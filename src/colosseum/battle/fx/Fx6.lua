-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 6: installs this round's pieces (called from battle/fx/Fx5.install; every
-- piece guards itself).
--   * battle/fx/Drain6: the drain classes' second phase - the user's kind-3 sequence (the stream from the
--     target back to the user) when the drained HP comes in.
--   * battle/fx/Shot6: the procedural shots' world-axis steps (kind 1's truck, the 0x400000 slot test) in the
--     port's axes.
--   * M.motionWord: a sequence head's motion word as 0x801DC620 keeps it (Fly's 5 / 6 ...).

local M = {}

-- a sequence head's motion word as 0x801DC620 keeps it (handler +0x0C): words below 11 as they are; 11 -> 0
-- (none) when the model has no motion 11; 12..15 -> 1 when the model lacks it. The battle's own damage (8),
-- recoil (9) and down-in (10) words stay with their events (HitDrain1 / FaintFx1). Fly's up / down (5 / 6),
-- the "special" pair (3 / 4) etc. now play (round 2 played 1..4 only).
function M.motionWord(a, w)
  if not (w and a and a.info and a.info.mot) then return nil end
  local mot = a.info.mot
  if w == 11 then if not mot[11] then return nil end
  elseif w >= 12 and w <= 15 then if not mot[w] then w = 1 end
  elseif w < 1 or w > 15 or w == 8 or w == 9 or w == 10 then return nil end
  if not mot[w] then return nil end
  return w
end

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Drain6").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Shot6").install() end)
  pcall(function() require("src.colosseum.battle.fx.Fx8").install(BA) end) -- fx r8: SELF-DESTRUCT / EXPLOSION, species' own sequences, end markers
end

return M
