-- Round 119: the oracle's house going up after world event 13 (Kinstone 11, the carpenter by the post).
--
-- CARTRIDGE BEHAVIOUR (src/roomInit.c sub_unk3_HyruleTown_0, run each time Hyrule Town's room is set up, after
-- UpdateGlobalProgress and before the room's lists and sub_StateChange_HyruleTown_0):
--   if CheckKinstoneFused(KINSTONE_B):
--     TATEKAKE_TOCHU ($19) not set -> SetGlobalFlag(TATEKAKE_TOCHU)          (the house's frame on this visit)
--     else TATEKAKE_HOUSE ($18) not set -> SetGlobalFlag(TATEKAKE_HOUSE)     (finished on the next visit)
-- Neither flag was ever set by the port: Field.buildOracleHouse (round 15) and sub_StateChange_HyruleTown_0's
-- "not TATEKAKE_HOUSE" list choice (RoomCode) read them, but after the fusion the lot stayed empty, Gorman stayed on
-- his "rented, house not built" line and the chain (GOMAN_NEW_HOUSE, the oracle's move) could not go on.
-- One anchored line in Field:enterRoom (the town branch, after updateProgress) calls onEnter.
local M = {}

M.KINSTONE_B = 0x0B
M.TATEKAKE_HOUSE, M.TATEKAKE_TOCHU = 0x18, 0x19

-- f: the field (flag / setFlag / kinstoneFused).  Returns "tochu", "house" or nil (what it set).
function M.onEnter(f)
  if not (f and f.flag and f.setFlag and f.kinstoneFused) then return nil end
  if not f:kinstoneFused(M.KINSTONE_B) then return nil end
  if not f:flag("global", M.TATEKAKE_TOCHU) then
    f:setFlag("global", M.TATEKAKE_TOCHU, true)
    return "tochu"
  elseif not f:flag("global", M.TATEKAKE_HOUSE) then
    f:setFlag("global", M.TATEKAKE_HOUSE, true)
    return "house"
  end
  return nil
end

return M
