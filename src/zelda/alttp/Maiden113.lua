-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 113: the room's BG1 / BG2 switched off for the crystal maiden's
-- cutscene (no ROM reads; r112's open point), traced with the r113 kit.
--
--   CrystalCutscene_Initialize (0x081271C8, run when the maiden is spawned
--   after Module07_18's darkening) writes the layer mirror +0x50C
--   (`=0x50C` 0x08127204): & `=0xF9FF` (0x0812720A, BG1 and BG2 off) |
--   0x800 (`movs r5, #0x80; lsls #4`: BG3 on, the crystal's map); the VBlank
--   copies it to DISPCNT (its 0x1900 branch 0x08068744.. scrolls BG3 with
--   BG1). Nothing turns BG1 / BG2 back on while the maiden talks: her last
--   state (0x080FDBE0) only toggles BG3 (`eors` 0x800 at 0x080FDBFE) and
--   leaves the palace through 0x08075804 (the maiden rooms' exits). So from
--   her appearance to the exit the screen shows the backdrop colour, the
--   crystal, the sprites and the text -- the room's floor and walls are gone.
--   The port drew the whole room under her (r8 had the same mask only for
--   the telepathy screen).
--
-- OURS: the room's own BG3 cells outside the crystal's 8 x 8 block are not
-- drawn (Crystal112 places only the crystal there); the backdrop is the
-- room's colour 0 with the port's darkening factor.

local M = { NAME = "maiden113" }

function M.active(game)
  local c = game.crystal27
  return c ~= nil and c.phase == "maiden" and game.state == "room" and not M.disabled
end

function M.install(G)
  if G.maiden113Installed then return end
  G.maiden113Installed = true
  local f0 = G.drawRoomField
  if not f0 then return end
  function G:drawRoomField(rooms, sprites, bgOff, ...)
    if bgOff or not M.active(self) then return f0(self, rooms, sprites, bgOff, ...) end
    -- the backdrop stays (the GBA's colour 0 is not a BG); BG1 / BG2 are off
    local cur = rooms and rooms[#rooms]
    local c = cur and cur.im and cur.im.backdrop
    if c then
      local Palette = require("src.zelda.alttp.Palette")
      local cr, cg, cb = Palette.rgb(c)
      local k = self.darkFactor and self:darkFactor()
      k = (type(k) == "number") and k or 1
      love.graphics.setColor(cr * k, cg * k, cb * k, 1)
      love.graphics.rectangle("fill", cur.x, cur.y, 512, 512)
      love.graphics.setColor(1, 1, 1, 1)
    end
    self.maiden113Draws = (self.maiden113Draws or 0) + 1
    return f0(self, rooms, sprites, true, ...)
  end
end

function M.extract() return {} end

return M
