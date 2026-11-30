-- Round 109: SetWorldMapPos (gameUtils.c) in the room code that calls it.
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * SetWorldMapPos(area, room, x, y): gRoomTransition.player_status.overworld_map_x / _y = that room header's
--     map_x + x / map_y + y -- the spot the map menu marks Link at while he is in a room that is not overworld (the
--     port's save.mapStatus.owx / owy, MapMenu.track only updates them in the overworld).
--   * sub_StateChange_HouseInteriors1_SchoolWest ($21:0B): when the room was not entered by a scroll
--     (gRoomVars.didEnterScrolling) -> SetWorldMapPos(2, 0, $2C8, $A8) (Hyrule Town, by the school).
--   * sub_StateChange_WindTribeTower_Entrance ($30:00) and sub_StateChange_WindTribeTowerRoof_Main ($31:00):
--     SetWorldMapPos(8, 0, $1E8, $158) (WindTribe76.lua ported the rest of their code and left this out).
-- The room code's arguments are immediates of the cartridge's code; the room headers are the player's import.
local M = {}

M.CALLS = {
  [0x210B] = { 0x02, 0x00, 0x2C8, 0xA8, scroll = true },   -- SchoolWest: only when not entered by a scroll
  [0x3000] = { 0x08, 0x00, 0x1E8, 0x158 },                 -- WindTribeTower_Entrance
  [0x3100] = { 0x08, 0x00, 0x1E8, 0x158 },                 -- WindTribeTowerRoof_Main
}

function M.setWorldMapPos(f, area, room, x, y)
  local a = f.assets and f.assets:area(area)
  local hdr = a and a.rooms and a.rooms[room]
  if not hdr then return false end
  f.save.mapStatus = f.save.mapStatus or {}
  f.save.mapStatus.owx, f.save.mapStatus.owy = (hdr.x or 0) + x, (hdr.y or 0) + y
  return true
end

function M.roomInit(f)
  local r = f.room
  local scrolled = f.enterScroll109
  f.enterScroll109 = nil
  if not r or f.isAux107 or (f.save and f.save.aux107) then return end
  local c = M.CALLS[r.area * 256 + r.room]
  if not c then return end
  if c.scroll and scrolled then return end
  M.setWorldMapPos(f, c[1], c[2], c[3], c[4])
end

-- gRoomVars.didEnterScrolling: the room change in progress is a scroll into the next room of the area
do
  local Field = require("src.zelda.tmc.Field")
  if not Field._rooms109 then
    Field._rooms109 = true
    local ts0 = Field.transitionSwitch
    function Field:transitionSwitch(tr, ...)
      self.enterScroll109 = (tr and tr.exit and tr.exit.scroll) and true or false
      return ts0(self, tr, ...)
    end
  end
end

return M
