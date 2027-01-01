-- The bag defaults to 20 slots (BAG_ITEM_CAPACITY,
-- constants/menu_constants.asm), but mods may replace that limit through
-- Data.constants.bagSize.  A distinct item id occupies one slot regardless
-- of quantity; badges live in the inventory table but are not bag items.
-- save.bagOrder keeps acquisition order like wBagItems (SELECT can reorder
-- it).
--
-- Gen 2 has four pockets (GetPocketCapacity 03:$528E): ITEM 20, BALL 20,
-- KEY_ITEM 20, TM_HM unlimited.  The single-pocket Gen 1 limit still applies
-- when not in Gen 2 mode.

local Bag = {}

local DEFAULT_CAPACITY = 20

-- Gen2 pocket capacities (GetPocketCapacity.not_bag / not_pc):
-- ITEM=20, BALL=20, KEY_ITEM=20, TM_HM=unlimited.
local GEN2_POCKET_CAP = {
  ITEM = 20, BALL = 20, KEY_ITEM = 20, TM_HM = math.huge,
}

-- Determine which Gen2 pocket an item belongs to, mirroring BagMenu's
-- pocketOf logic so both agree on classification.
local function pocketOf(id, data)
  local def = data and data.items and data.items[id]
  if def and def.pocket then return def.pocket end
  if def and def.machine then return "TM_HM" end
  if def and def.ball    then return "BALL" end
  if def and def.keyItem then return "KEY_ITEM" end
  if type(id) == "string" and (id:find("^TM_") or id:find("^HM_")) then
    return "TM_HM"
  end
  return "ITEM"
end

-- `data` is injectable for the save editor and headless mod tests.  Normal
-- gameplay may omit it because the loader merges mods into the Data
-- singleton before any item can be added.  The fallback keeps old/stale
-- generated caches and isolated callers at the vanilla limit.
function Bag.capacity(data)
  data = data or require("src.core.Data")
  local configured = data and data.constants and data.constants.bagSize
  if type(configured) == "number" and configured >= 1 then
    return math.floor(configured)
  end
  local pockets=Bag.gen4Pockets(data) or Bag.gen3Pockets(data)
  if pockets then
    local total=0
    for _,capacity in pairs(pockets) do if type(capacity)=='number' then total=total+capacity end end
    if total>0 then return total end
  end
  return DEFAULT_CAPACITY
end

local ADVENTURE_RED_POCKETS = { ITEM = 200, KEY_ITEM = 60, BALL = 28, TM_HM = 128, BERRY = 67 }

-- The five pocket sizes a Gen 3 dataset carries, or nil for one that does
-- not -- which is every Gen 1 and Gen 2 cache, and an older Gen 3 one.
function Bag.gen3Pockets(data)
  data = data or require("src.core.Data")
  local record = data and data.constants and data.constants.gen3Bag
  local pockets = record and record.pockets
  if type(pockets) == "table" and next(pockets) ~= nil then return pockets end
  -- a cache imported before the importer read them (RomExtractorGen3:adventureRedPocketSizes)
  if require("src.core.GameVersion").get() == "adventure_red" then return ADVENTURE_RED_POCKETS end
  return nil
end

-- Platinum's eight pockets and native ordinary/TM stack limits.
local GEN4_POCKET_CAP={ITEMS=165,MEDICINE=40,POKE_BALLS=15,TM_HM=100,
 BERRIES=64,MAIL=12,BATTLE_ITEMS=30,KEY_ITEMS=50}
function Bag.gen4Pockets(data)
 data=data or require('src.core.Data')
 local constants=data and data.constants
 if constants and constants.gen==4 then
  return constants.gen4Bag and constants.gen4Bag.pockets or GEN4_POCKET_CAP
 end
end
-- BLACK / WHITE'S FIVE POCKETS, by the item's own `bwPocket` -- READ FROM
-- CODE, arm9 0x02007D00 (each pocket's start in the bag block and its
-- size): 0 items 310, 1 medicine 48, 2 TMs & HMs 109, 3 berries 64, 4 key
-- items 83. Without it a BW bag fell to the Gen 1 limit of twenty DISTINCT
-- items in all, and the twenty-first gift was refused ("Too bad! There is no
-- more room for ...", Castelia's painter's berries).
Bag.GEN5_POCKET_CAP = { [0] = 310, 48, 109, 64, 83 }
function Bag.gen5Pockets(data)
 data=data or require('src.core.Data')
 local constants=data and data.constants
 if constants and constants.gen==5 then return Bag.GEN5_POCKET_CAP end
end
local function bwPocketOf(id,data)
 local items=data and data.items
 local def=items and items[id]
 return def and tonumber(def.bwPocket) or 0
end
function Bag.stackLimit(id,data)
 data=data or require('src.core.Data')
 -- BW, READ FROM CODE: the add check (arm9 0x02007DF8) passes 0x02007D94 a
 -- most of 999 a stack and of ONE in the TM & HM pocket (pocket 2, from
 -- 0x02007D6C) -- BW's TMs are not used up; arm9 0x0200823C says the same
 -- per item (1 for items 328..425 and 618..620, 0x02021288; else 999)
 if Bag.gen5Pockets(data) then return bwPocketOf(id,data)==2 and 1 or 999 end
 if Bag.gen4Pockets(data) and pocketOf(id,data)~='TM_HM' then return 999 end
 return 99
end

-- Adventure Red's Orange Islands badges are ordinary key items (gItems 171-174):
-- they are carried in the bag, and the Orange League checks for them there.
local CARRIED_BADGES = { STAR_BADGE = true, SPIKE_BADGE = true,
  RUBY_BADGE = true, CORAL_BADGE = true }

local function isBadge(id)
  return type(id) == "string" and id:find("BADGE", 1, true) ~= nil
    and not CARRIED_BADGES[id]
end

-- exported so item lists that share save.inventory (e.g. the PC deposit
-- menu) can exclude badges the same way the bag does
Bag.isBadge = isBadge

function Bag.slots(save)
  local n = 0
  for id in pairs(save.inventory) do
    if not isBadge(id) then n = n + 1 end
  end
  return n
end

-- Count slots used by a specific Gen2 pocket.
function Bag.pocketSlots(save, pocket, data)
  local n = 0
  for id in pairs(save.inventory) do
    if not isBadge(id) and pocketOf(id, data) == pocket then
      n = n + 1
    end
  end
  return n
end

-- Acquisition-ordered id list (wBagItems).  Rebuilt sorted once for
-- saves from before the order existed, then maintained incrementally.
function Bag.order(save)
  local order = save.bagOrder
  if not order then
    order = {}
    for id in pairs(save.inventory) do
      if not isBadge(id) then table.insert(order, id) end
    end
    table.sort(order,function(a,b)
      if type(a)=='number' and type(b)=='number' then return a<b end
      if type(a)=='number' then return true end
      if type(b)=='number' then return false end
      return tostring(a)<tostring(b)
    end)
    save.bagOrder = order
  end
  -- drop stale ids, append unknown ones (defensive against direct
  -- inventory writes)
  local seen = {}
  for i = #order, 1, -1 do
    local id = order[i]
    if not save.inventory[id] or seen[id] then
      table.remove(order, i)
    else
      seen[id] = true
    end
  end
  for id in pairs(save.inventory) do
    if not isBadge(id) and not seen[id] then table.insert(order, id) end
  end
  return order
end

-- Add qty of an item; returns false (and adds nothing) when a new slot
-- is needed and the pocket (Gen2) or bag (Gen1) is full, or when the
-- stack would pass 99 (AddItemToInventory's per-slot quantity cap).
function Bag.add(save, id, qty, data)
  -- resolve the dataset ONCE: pocketOf and the pocket sizes have to agree
  -- about which dataset they are reading, and pocketOf's own fallback is
  -- "everything is an ITEM", which would count a Poke Ball against the item
  -- pocket's thirty
  data = data or require("src.core.Data")
  local inv = save.inventory
  -- INSIDE THE BATTLE PYRAMID the bag is its own ten slots, no pockets
  -- (AddPyramidBagItem; see Gen3BattlePyramid.syncBag)
  if save.gen3PyramidBag then
    local slots = 0
    for _ in pairs(inv) do slots = slots + 1 end
    if not inv[id] and slots >= 10 then return false end
    if (inv[id] or 0) + (qty or 1) > 99 then return false end
    local isNew = not inv[id]
    inv[id] = (inv[id] or 0) + (qty or 1)
    if isNew then table.insert(Bag.order(save), id) end
    return true
  end
  if not inv[id] and not isBadge(id) then
    -- EMERALD'S BAG IS FIVE POCKETS, and the sizes are the cartridge's:
    -- they fall out of the save layout, where each pocket starts where the
    -- last one ends (constants.gen3Bag).  Falling through to the Gen 1 arm
    -- below capped a Hoenn player at twenty DISTINCT items in the whole game
    -- -- the twenty-first was refused with "you can't carry any more", with
    -- 186 slots of empty pockets behind it.
    local gen3 = Bag.gen3Pockets(data)
    local gen4=Bag.gen4Pockets(data)
    local gen5=Bag.gen5Pockets(data)
    if gen5 then
      local pocket=bwPocketOf(id,data)
      local n=0
      for other in pairs(inv) do
        if not isBadge(other) and bwPocketOf(other,data)==pocket then n=n+1 end
      end
      if n>=(gen5[pocket] or gen5[0]) then return false end
    elseif gen4 then
      local pocket=pocketOf(id,data)
      local cap=gen4[pocket] or gen4.ITEMS
      if Bag.pocketSlots(save,pocket,data)>=cap then return false end
    elseif gen3 then
      local pocket = pocketOf(id, data)
      local cap = gen3[pocket]
      if cap and Bag.pocketSlots(save, pocket, data) >= cap then
        return false
      end
      -- FireRed/LeafGreen AddBagItem automatically puts the TM CASE in the
      -- KEY ITEMS pocket when the first TM/HM is acquired.  The TM is refused
      -- if that key-item slot cannot be made.  Without this, Brock could hand
      -- over TM39 while the UI truthfully had no TM CASE to open afterwards.
      if pocket == "TM_HM"
         and require("src.core.GameVersion").get() == "firered"
         and not save.inventory.TM_CASE then
        if not Bag.add(save, "TM_CASE", 1, data) then return false end
      end
      -- Adventure Red keeps that code (0809A0F4), and its second half: the first Berry brings the BERRY POUCH (0809A132).
      local holder = Bag.AR_HOLDERS[pocket]
      if holder and require("src.core.GameVersion").get() == "adventure_red" and not save.inventory[holder] then
        if not Bag.add(save, holder, 1, data) then return false end
        if holder == "BERRY_POUCH" and save.flags then save.flags.FLAG_G3_0847 = true end   -- FLAG_SYS_GOT_BERRY_POUCH
      end
    elseif require("src.core.GameVersion").isGen2() then
      -- Gen2: each pocket has its own limit; TM/HM pocket is unlimited
      local pocket = pocketOf(id, data)
      local cap = GEN2_POCKET_CAP[pocket] or 20
      if Bag.pocketSlots(save, pocket, data) >= cap then
        return false
      end
    else
      if Bag.slots(save) >= Bag.capacity(data) then
        return false
      end
    end
  end
  if not isBadge(id) and (inv[id] or 0) + (qty or 1) > Bag.stackLimit(id,data) then
    return false
  end
  local isNew = not inv[id]
  inv[id] = (inv[id] or 0) + (qty or 1)
  if isNew and not isBadge(id) then
    table.insert(Bag.order(save), id)
  end
  return true
end

-- Saves made before the FRLG AddBagItem parity fix could contain TMs/HMs but
-- no TM CASE.  Retail never permits that state: acquiring the first machine
-- inserts ITEM_TM_CASE at the same time.  Repair such old port saves on load
-- so players regain access to machines they already own.
--
-- This intentionally bypasses the normal KEY ITEM capacity check.  A pre-fix
-- save may have filled that pocket after receiving a TM without the case;
-- refusing the repair would strand those machines forever.  Future Bag.add
-- calls still enforce the cartridge capacity, so the repair cannot compound.
function Bag.repairFireRedTMCase(save, data)
  if require("src.core.GameVersion").get() == "adventure_red" then return Bag.repairAdventureRedHolders(save, data) end
  if require("src.core.GameVersion").get() ~= "firered" then return false end
  if type(save) ~= "table" or type(save.inventory) ~= "table" then return false end
  if save.inventory.TM_CASE then return false end
  data = data or require("src.core.Data")
  if not Bag.gen3Pockets(data) then return false end

  local hasMachine = false
  for id, qty in pairs(save.inventory) do
    if tonumber(qty) and tonumber(qty) > 0 and pocketOf(id, data) == "TM_HM" then
      hasMachine = true
      break
    end
  end
  if not hasMachine then return false end

  save.inventory.TM_CASE = 1
  -- Bag.order rebuilds/normalizes legacy order tables and appends TM_CASE once.
  Bag.order(save)
  return true
end

-- The key item each of the two inner pockets needs, and the same repair for Adventure Red saves made without them.
Bag.AR_HOLDERS = { TM_HM = "TM_CASE", BERRIES = "BERRY_POUCH", BERRY = "BERRY_POUCH" }
function Bag.repairAdventureRedHolders(save, data)
  if type(save) ~= "table" or type(save.inventory) ~= "table" then return false end
  data = data or require("src.core.Data")
  if not Bag.gen3Pockets(data) then return false end
  local missing = {}
  for id, qty in pairs(save.inventory) do
    local holder = (tonumber(qty) or 0) > 0 and Bag.AR_HOLDERS[pocketOf(id, data)]
    if holder and not save.inventory[holder] then missing[holder] = true end
  end
  for holder in pairs(missing) do save.inventory[holder] = 1 end
  if not next(missing) then return false end
  Bag.order(save)
  return true
end

-- Remove qty (default 1); clears the slot and its order entry at zero.
function Bag.remove(save, id, qty)
  local inv = save.inventory
  inv[id] = (inv[id] or 0) - (qty or 1)
  if inv[id] <= 0 then
    inv[id] = nil
    local order = save.bagOrder
    if order then
      for i, oid in ipairs(order) do
        if oid == id then table.remove(order, i) break end
      end
    end
  end
end

-- GSC held items (engine/items/pack.asm GiveItem / TryGiveItemToMon).  Give
-- returns whatever the mon was already holding -- the ROM offers to swap and
-- the old item goes straight back into the pack.
-- A held item can change a Gen 4 form: Giratina is Origin Forme exactly while
-- it holds the Griseous Orb (`Pokemon_SetGiratinaFormByHeldItem`, which the
-- cartridge's party menu calls after every give and take).
-- Arceus's Plate (BoxPokemon_SetArceusForm) and BW's Giratina / Genesect's
-- Drive follow the held item the same way (src/pokemon/Gen45FormData.lua).
local function heldItemForm(mon, data)
  local g = data and (data.constants or {}).gen
  if g ~= 4 and g ~= 5 then return end
  pcall(function()
    require("src.pokemon.Gen45FormData").heldItem(data, mon)
  end)
end

function Bag.giveHeld(save, mon, id, data)
  local previous = mon.item
  mon.item = id
  Bag.remove(save, id, 1)
  if previous then Bag.add(save, previous, 1, data) end
  heldItemForm(mon, data)
  return previous
end

-- TakeItem: nil when the mon holds nothing, or nil + "full" when the pack has
-- no room for it (the mon keeps holding it).
function Bag.takeHeld(save, mon, data)
  local id = mon.item
  if not id then return nil end
  if not Bag.add(save, id, 1, data) then return nil, "full" end
  mon.item = nil
  heldItemForm(mon, data)
  return id
end

return Bag
