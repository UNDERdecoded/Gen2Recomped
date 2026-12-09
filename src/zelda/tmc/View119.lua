-- Round 119: what a widescreen / zoomed view draws for one 240 x 160 window of a room with a tileset manager.
--
-- View.drawLayer (OURS: the zoomed-out and widescreen views) draws such a room (Hyrule Town, ...) window by window,
-- each with the swap a camera there would load.  It drew every window from a fresh copy of the room (Room.load: the
-- ROM's map) with the window's swap computed from empty groups.  So in the real app (1280 x 720: the wide view) the
-- live room's tile edits never showed in those rooms -- the oracle's house of Hyrule Town (Field.buildOracleHouse,
-- BuildSecondOracleHouse: the frame at TATEKAKE_TOCHU, the house at TATEKAKE_HOUSE) stayed the ROM's empty lot drawn
-- with the wrong graphics, and the house's graphics block (the "oracle" swap, BuildSecondOracleHouse's VRAM copy)
-- was never in a window's swap.  The 240 x 160 harness view (no View.drawLayer) showed them right.
-- Now (not the cartridge's own code; the cartridge has only the one camera):
--   * the window whose swap is the live one (the field's current groups at its camera) draws the live room itself;
--   * other windows draw a copy with their swap, with the oracle's house state the field has (the flags) applied
--     as Field:updateTileSwap applies it (buildOracleHouse when slot 2 holds group 2, the "oracle" group when
--     TATEKAKE_HOUSE is set).
-- One anchored line in View.drawLayer calls pick.
local M = {}

local variants, nVariants = {}, 0
M.MAX_VARIANTS = 32

local function F() return require("src.zelda.tmc.Field") end

local function copy(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end

local function isTown(room) return room and room.area == 0x02 and room.room == 0x00 end

-- the live swap key of the field's room (its groups at its camera), or nil
function M.liveKey(f, room)
  if not (f and room and f.room == room and f.swapGroups) then return nil end
  local spec = F().swapFor(f.assets, room, f.camX or 0, f.camY or 0, copy(f.swapGroups))
  return spec and spec.key or nil
end

-- the oracle's house state the field has: house, tochu (both false away from the town)
function M.oracle(f, room)
  if not (isTown(room) and f and f.flag) then return false, false end
  local Fd = F()
  return f:flag("global", Fd.FLAG_TATEKAKE_HOUSE) and true or false, f:flag("global", Fd.FLAG_TATEKAKE_TOCHU) and true or false
end

local function variant(f, room, spec, groups, house, tochu)
  local k = (room.area * 256 + room.room) .. "|" .. spec.key .. "|" .. (house and "H" or "-") .. (tochu and "T" or "-")
  local v = variants[k]
  if v == nil then
    local Room = require("src.zelda.tmc.Room")
    local ok, r = pcall(Room.load, f.assets, room.area, room.room)
    if ok and r then
      if isTown(room) and groups[2] == 2 then pcall(F().buildOracleHouse, r, house, tochu) end
      if not pcall(r.applySwap, r, spec) then r = false end
    else r = false end
    if nVariants > M.MAX_VARIANTS then variants, nVariants = {}, 0 end
    variants[k], nVariants = r, nVariants + 1
    v = r
  end
  return v or nil
end

-- the room to draw for the window whose camera is (camX, camY)
function M.pick(f, room, camX, camY)
  local house, tochu = M.oracle(f, room)
  local groups = { oracle = house or nil }
  local spec = F().swapFor(f.assets, room, camX, camY, groups)
  if not spec then return room end
  if f.room == room and spec.key == M.liveKey(f, room) then return room end
  return variant(f, room, spec, groups, house, tochu) or room
end

-- (tests) forget the copies
function M.reset() variants, nVariants = {}, 0 end

return M
