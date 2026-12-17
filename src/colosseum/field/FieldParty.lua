-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE STORY PARTY (round 9), for field/FieldShop.
--
-- A new field state starts with the new game's POKeMON (ColosseumParty:
-- the DOL's starter functions, cached at import): species, level, moves,
-- the name from the common text (the species table's name id), HP from the
-- species' base stats (Gen 3 formula, IVs 15 / EVs 0: UNVERIFIED). A saved
-- state with the round-7/8 placeholders ("PARTY 1" ...) is upgraded the same
-- way; a saved real party is kept.

local FP = {}

function FP.data(field)
  if field.partyData ~= nil then return field.partyData or nil end
  local Party = require("src.colosseum.ColosseumParty")
  local ok, v = pcall(field.cache.loadLua, field.cache, Party.PATH)
  field.partyData = ok and type(v) == "table" and v or false
  return field.partyData or nil
end

local function common(field)
  local ok, v = pcall(field.cache.loadLua, field.cache, "data/generated/colosseum_text/common.lua")
  return ok and type(v) == "table" and v or {}
end

-- one party member for species / level / moves
function FP.member(field, species, level, moves, text)
  local d = FP.data(field)
  local sp = d and d.species and d.species[species]
  if not sp then return nil end
  text = text or common(field)
  local name = text[sp.n]
  name = type(name) == "string" and (name:gsub("[%z\1-\31]", "")) or ("#" .. species)
  local st = require("src.colosseum.ColosseumParty").stats(sp.b, level)
  return { name = name, hp = st[1], max = st[1], species = species, level = level, moves = moves, stats = st }
end

-- the new game's party, or nil (no cache data)
function FP.starters(field)
  local d = FP.data(field)
  if not (d and d.starters and #d.starters > 0) then return nil end
  local text = common(field)
  local out = {}
  for _, s in ipairs(d.starters) do
    local m = FP.member(field, s.species, s.level, s.moves, text)
    if m then out[#out + 1] = m end
  end
  return #out > 0 and out or nil
end

-- true when party is the round-7/8 placeholder
function FP.isPlaceholder(party)
  if type(party) ~= "table" or #party == 0 then return true end
  for _, m in ipairs(party) do if m.species then return false end end
  return true
end

-- FieldShop.new: give the state the story party when it has none
function FP.apply(shop)
  if not FP.isPlaceholder(shop.st.party) then return false end
  local ok, party = pcall(FP.starters, shop.f)
  if ok and party then shop.st.party = party; shop.partyFromDisc = true; return true end
  return false
end

return FP
