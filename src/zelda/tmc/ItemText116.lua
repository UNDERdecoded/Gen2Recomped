-- Round 116: the item-get message for an item Link already has.
--
-- CARTRIDGE BEHAVIOUR (src/itemUtils.c GiveItem, src/object/linkHoldingItem.c):
--   GiveItem reads uVar4 = GetInventoryValue(item) BEFORE it changes anything
--   and returns *(u16*)&gItemMetaData[item].textId when uVar4 == 0, else
--   *(u16*)&gItemMetaData[item].unk6 (bytes 6 / 7 of the entry); for timers
--   0 / 1 LinkHoldingItem_Action1 keeps that as the message (unk_68), and for
--   timer 5 it reads GetInventoryValue the same way (no give).  Timer 2 (a
--   shop item) takes gUnk_080FD964[item].gotItemMessageId instead.
--   Only a few entries have different texts: the Bomb Bag (the first bag's
--   "ten bombs in it" vs a bigger bag) and the Shells (the first time vs
--   later).  The port always showed the first text: a Great Fairy's bigger
--   bag (script_GreatFairyBombs' GivePlayerItem ITEM_BOMBBAG) said "You got
--   a Bomb Bag! And it has ten bombs in it!".
--
-- The importer already keeps bytes 6 / 7 (manifest.itemMeta[item].gfx /
-- .unk7); no cache change.  Field:giveItem notes the value before the give
-- (one anchored line), ItemGet.messageFor asks textFor (one anchored line).
local M = {}

-- f._inv116 = { item, v (inventory value before the give), delay }
function M.note(f, item, delay)
  local items = f.save and f.save.items or {}
  f._inv116 = { item = item, v = items[item] or 0, delay = delay or 0 }
end

-- idx: the port's first-get text (textCategory * 256 + textId)
function M.textFor(f, item, m, idx)
  local n = f._inv116
  if not (n and n.item == item and m) then return idx end
  if n.delay == 2 then return idx end -- a shop item: gotItemMessageId (not this table)
  if (n.v or 0) == 0 then return idx end
  local alt = (m.unk7 or 0) * 256 + (m.gfx or 0)
  if alt == 0 then return idx end
  return alt
end

return M
