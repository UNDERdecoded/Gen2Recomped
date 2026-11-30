-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 109: TWO MORE OF THE CREDIT SCENES' SPRITES.
--
--   * THE WITCH (0x36, scene 7): the case runs her main, Witch_Draw
--     (0x080D17F4, traced with the r109 kit): records kWitch_Dmd + graphics *
--     16 (`ldr r7, =0x08174AAC`), two 8 x 8 OAMs, then the cauldron's rows --
--     the same three tables Items27 draws her with in the potion shop
--     (items27.witchA / B / C, read at import), so the credits draw her with
--     Items27's Witch_Draw at the case's graphics (stirring 0..7), the OAM
--     flags' palette of the case (0x39).
--   * THE FAIRIES (0xE3, scene 10): the absorbable's own single draw
--     (Sprites:drawAbsorbable's kind for 0xE3) at the case's graphics.
--
-- No new ROM reads. OURS: the Zora splashes (0x55), the smiths' shadow, the
-- BG1 overlays (mist, the waterfall's front) and the crystal maiden are still
-- not drawn in the credits.

local bit = require("bit")
local band = bit.band

local M = { NAME = "credits109" }

function M.extract() return {} end

M.WITCH, M.FAIRY = 0x36, 0xE3

function M.drawActor(spr, a, x, y, frame)
  if M.disabled then return nil end
  if a.type == M.WITCH then
    local I27 = require("src.zelda.alttp.Items27")
    if not (I27.WITCH_A and I27.WITCH_A[1] and I27.WITCH_B and I27.WITCH_C) then return nil end
    -- Items27's Witch_Draw takes the graphics as frame >> 3 & 7
    local info = spr.info
    local f0 = info.flags3[M.WITCH + 1]
    if a.oam then info.flags3[M.WITCH + 1] = band(f0 or 0, 0xF0) + band(a.oam, 0x0F) end
    local ok, r = pcall(I27.drawThing, spr, { type = M.WITCH, i27 = "witch" }, x, y, (a.gfx or 0) * 8)
    info.flags3[M.WITCH + 1] = f0
    M.witchDraws = (M.witchDraws or 0) + 1
    return ok and r or nil
  elseif a.type == M.FAIRY then
    local tabs = spr.data and spr.data.t and spr.data.t.drops
    if not tabs then return nil end
    local k = tabs.absorbKind[M.FAIRY - 0xD8 + 1] or 0
    local gr = band(a.gfx or 0, 1)
    if k == 0 then
      local ch = spr.info.single2[(spr.info.single1[M.FAIRY + 1] or 0) + gr + 1]
      if ch then spr:oam(x, y, ch, band(spr.info.flags3[M.FAIRY + 1] or 0, 0x0F), 0) end
    else
      spr:single({ type = M.FAIRY }, x, y, gr, 0, k == 1)
    end
    M.fairyDraws = (M.fairyDraws or 0) + 1
    return true
  end
  return nil
end

function M.install(G)
  if G.credits109Installed then return end
  G.credits109Installed = true
  local C8 = require("src.zelda.alttp.Credits108")
  local d0 = C8.drawActor
  C8.drawActor = function(spr, a, x, y, frame)
    local r = M.drawActor(spr, a, x, y, frame)
    if r ~= nil then return r end
    return d0(spr, a, x, y, frame)
  end
end

return M
