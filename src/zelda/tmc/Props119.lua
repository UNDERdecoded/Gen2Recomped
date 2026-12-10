-- Round 119: a room's properties past a NULL one.
--
-- CARTRIDGE BEHAVIOUR (src/room.c GetCurrentRoomProperty, src/manager/delayedEntityLoadManager.c):
--   GetCurrentRoomProperty(idx) returns word idx of the room's property table as it is: a NULL word is only
--   "no list" for that index; the words after it are read the same way.  Hyrule Town's table has a NULL at
--   index $33 and its delayed-NPC lists after it (property $38: the carpenter "by the post", fuser 35, loaded
--   by sub_StateChange_HyruleTown_0's gUnk_080EEA5C once a house is rented).
-- Entrance55.extendProps (round 55) stopped at the first word that is not a ROM pointer, so every property past
-- index $32 of the town was missing: the DELAYED_ENTITY_LOAD_MANAGER of property $38 spawned nothing and the
-- carpenter never stood by the post (world event 13's fusion could not be offered).
-- Here the words 32 .. 63 are read on past a NULL (a NULL stays no list); a word that is neither NULL nor a ROM
-- pointer still ends the table (Entrance55's rule for the end of the header).
-- One anchored line in Entrance55.extendProps calls fill before it marks the header read.
local M = {}

M.FIRST, M.LAST = 32, 63
M.ROM_LO, M.ROM_HI = 0x08000000, 0x0A000000

-- props: the room header's property table (index -> ROM address); b: the entity-region blob; hdr: the header's
-- offset in b; u32(b, o): a little-endian word.  Returns how many properties it added.
function M.fill(props, b, hdr, u32)
  if type(props) ~= "table" or type(b) ~= "string" or type(hdr) ~= "number" or type(u32) ~= "function" then return 0 end
  local added = 0
  for k = M.FIRST, M.LAST do
    local q = hdr + 4 * k
    if q < 0 or q + 4 > #b then break end
    local v = u32(b, q)
    if v ~= 0 then
      if v < M.ROM_LO or v >= M.ROM_HI then break end
      if props[k] == nil then props[k] = v; added = added + 1 end
    end
  end
  return added
end

return M
