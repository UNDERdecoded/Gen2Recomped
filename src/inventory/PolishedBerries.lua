-- Polished uses modern berry names and a different held-effect enum from
-- GSC. Keep this translation local to its cartridge.
local B={}
function B.enabled()
  return require('src.core.GameVersion').get()=='polishedcrystal'
end
function B.record(def)
  if not B.enabled() or not def then return nil end
  -- r125: what the berry does comes from its ItemAttributes effect / param and
  -- the ROM's routines (src/inventory/Gen2Berries125.lua, berries125)
  local r=require('src.inventory.Gen2Berries125').record(nil,def)
  if r then return r end
  -- r124: the EV berries are the items the ROM's _DoItemEffect sends to
  -- LowerEVBerry; src/inventory/Gen2EvBerry124.lua runs them (stat, amount,
  -- happiness row and text all imported).  `ev` here only opens the picker.
  local G=package.loaded['src.core.Game']
  if require('src.inventory.Gen2EvBerry124').isBerry(G and G.data or require('src.core.Data'),def)then return {ev=true,evBerry124=true}end
end
function B.held(def,mon)
  if not B.enabled() or not def then return nil end
  -- r125: effect and amount from the ROM (src/inventory/Gen2Berries125.lua)
  return require('src.inventory.Gen2Berries125').held(nil,def,mon)
end
return B
