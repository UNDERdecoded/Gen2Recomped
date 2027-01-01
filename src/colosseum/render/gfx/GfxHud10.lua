-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WIDESCREEN HUD (graphics round 10, HUD LAYOUT row).
--
-- The game's windows live in a 640 x 480 space (field/GameUi) centred in the
-- view and scaled to fit: on a 16:9 (or wider) screen the 4:3 frame sits in
-- the middle and the battle's HP boxes stay near the centre, far from the
-- screen's corners where the GameCube put them. The field's own bar and stick
-- already use the full width (FieldSkin reads GameUi:spaceOf).
--
-- HUD LAYOUT = WIDESCREEN moves each battle HP box sideways by the extra width
-- on its side, so it keeps the game's distance to the screen edge; message
-- boxes, the command menu and every other window stay where the game placed
-- them in the 4:3 frame (they are centred). Nothing changes at 4:3 or taller.
-- GAME keeps the round-9 layout. No story-agent file is edited: Battle19's
-- module function hpBox is wrapped (it is looked up through the module table
-- on every call), the shift is a love.graphics.translate inside the
-- 640 x 480 transform GameUi:begin made.

local H = {}

H.mode = "wide"
H.stats = { shifted = 0 }

-- the shift (in 640 x 480 units) for a window whose centre is cx, with the
-- visible space x0 .. x1 (GameUi:spaceOf); the box never moves further than
-- the extra width, and never at 4:3
function H.shift(cx, x0, x1)
  if not (cx and x0 and x1) then return 0 end
  local extraL, extraR = math.max(0, -x0), math.max(0, x1 - 640)
  if extraL < 1 and extraR < 1 then return 0 end
  if cx < 320 then return -extraL end
  return extraR
end

-- how far HP box window `id` is moved right now (arrowwide1: the target arrow and the taps go with the box)
function H.boxShift(W, ui, id)
  local v = H._view
  if H.mode ~= "wide" or not (H._installed and id and v and ui and ui.s and W and W.bounds) then return 0 end
  local okW, w = pcall(W.bounds, W, id)
  if not (okW and w) then return 0 end
  local s, ox = ui.s, ui.ox or 0
  return H.shift(w.x + (w.w or 0) / 2, (v.x - ox) / s, (v.x + v.w - ox) / s)
end

function H.apply_settings(eff)
  H.mode = (eff and eff.hudLayout) or "wide"
end

function H.install()
  if H._installed then return end
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okB and type(B19) == "table" and B19.hpBox) then return end
  H._installed = true
  local BA = package.loaded["src.colosseum.battle.BattleApp"]
  if BA and BA.draw then
    local oDraw = BA.draw
    BA.draw = function(self, L, ...)
      H._view = L and L.view
      return oDraw(self, L, ...)
    end
  end
  local oBox = B19.hpBox
  B19.hpBox = function(self, W, ui, id, m, foe)
    if H.mode ~= "wide" or not (ui and ui.s and W and W.window) then return oBox(self, W, ui, id, m, foe) end
    local v = H._view
    local okW, w = pcall(W.bounds, W, id)
    if not (okW and w and v) then return oBox(self, W, ui, id, m, foe) end
    local s, ox = ui.s, ui.ox or 0
    local x0, x1 = (v.x - ox) / s, (v.x + v.w - ox) / s
    local dx = H.shift(w.x + (w.w or 0) / 2, x0, x1)
    if dx == 0 then return oBox(self, W, ui, id, m, foe) end
    love.graphics.push()
    love.graphics.translate(dx, 0)
    local ok, r = pcall(oBox, self, W, ui, id, m, foe)
    love.graphics.pop()
    H.stats.shifted = H.stats.shifted + 1
    if not ok then error(r, 0) end
    return r
  end
end

return H
