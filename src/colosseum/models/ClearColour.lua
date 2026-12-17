-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COLOUR BEHIND THE ROOM (models round 5, user bug "blue outside the room geometry indoors"). No disc data.
--
-- READ (start.dol): the frame's copy clear (GXSetCopyClear, 0x800B9BDC: BP registers 0x4F / 0x50 / 0x51) has
-- two callers; the frame's is the HSD video set-up 0x801BFA1C, which passes its struct's +0x48 colour (the
-- struct at 0x80466BC0 + n x 0x60, zero-initialised .bss). No room, floor, scene, camera, light or fog code
-- writes a colour there (no store to those fields outside the video set-up's own copies; the battle and field
-- floors only register their camera 0x1800 / fog 0x1A00 sets) - so every room and battle stage clears to
-- BLACK (0, 0, 0), alpha 0, and what lies outside the geometry is black unless a sky dome covers it
-- (models/SkyFar). Dolphin agrees: the Outskirt Stand bar clears to black (GRAPHICS round 10).
-- The port cleared the field to (0.36, 0.42, 0.5) and battles to (0.05, 0.05, 0.08) - both RECONSTRUCTED
-- placeholders. Hooks: one "-- models r5" line in field/Field.lua (draw3d) and battle/BattleApp.lua (draw3d).

local M = {}
M.OFF = false
M.COLOUR = { 0, 0, 0 }

-- the clear colour for a field / battle 3D canvas (the old placeholder when OFF)
function M.get(old)
  if M.OFF then return old[1], old[2], old[3] end
  return M.COLOUR[1], M.COLOUR[2], M.COLOUR[3]
end

return M
