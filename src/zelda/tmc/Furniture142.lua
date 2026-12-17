-- Round 142: FURNITURE ($4D) whose cfg flags are $80 -- the climbable
-- ladder of the Minish Village barrel (Minish House Interiors, BarrelMinish:
-- LADDER, type2 1, down to the village) -- drew the wrong picture.  An R27A
-- module: it wraps ObjStatic.FRAME[$4D] when R27A loads its modules (before
-- the first object of a room is spawned: Dungeon:spawnObject runs R27A
-- first, ObjStatic.apply after it).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/object/furniture.c FurnitureInit):
--   sub_08090DC4 reads the FurnitureCfg; with cfg flags $8000 the per-type2
--   table entry is used and frameIndex = type2.  Then the switch on the
--   entry's flags & $7FFF: case $80 sets frameIndex = 0 (and y = (y & ~15)
--   | 6, SPECIAL_TILE_38 -- Collide31 does that part).  ObjStatic kept
--   frameIndex = type2 (1): the LADDER showed frame 1, a broken ladder
--   piece over a dark square, not the ladder.
-- No ROM data here: the cfg comes from the player's ROM (ObjStatic's
-- reader); $80 and frame 0 are code constants of FurnitureInit.
local bit = require("bit")
local band = bit.band

local M = {}

M.FURNITURE, M.FLAGS_LADDER = 0x4D, 0x80
M.OFF = false

function M.ladderFrame(e, frame)
  local fu = e and e.furniture
  if not M.OFF and fu and band(fu.flags or 0, 0x7FFF) == M.FLAGS_LADDER then return 0 end
  return frame
end

do
  local OS = require("src.zelda.tmc.ObjStatic")
  local orig = OS.FRAME[M.FURNITURE]
  if orig and not OS.furniture142 then
    OS.furniture142 = orig
    OS.FRAME[M.FURNITURE] = function(field, e, t, t2)
      return M.ladderFrame(e, orig(field, e, t, t2))
    end
  end
end

return M
