-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 123: THE HP MEDICINES AND THE BITTER HERBS, as each cartridge's
-- _DoItemEffect table sends them (field.gen2RomTables.items123,
-- src/import/Gen2Parity123.lua).
--
-- Before: the herbs had a branch for Gold / Silver / Crystal only, keyed by
-- name, and no Gen 2 herb ever opened the party picker (needsTarget knew no
-- herb), so EnergyPowder & co. said "This isn't the time" everywhere; on the
-- hacks even the branch was skipped.  The HP amounts were Gold's numbers for
-- every cartridge -- Polished's Super / Hyper Potion heal 60 / 120 (its item
-- param), Prism's Gold Berry heals a quarter of max HP.
--
-- Now, for an item the ROM's table points at:
--   hp          RestoreHPEffect / RecoverHPItem: GetHealingItemAmount's
--               amount (GSC: the word table; Prism: the byte table, small
--               values are max-HP shifts; Polished: the item's param, $FF =
--               all, Sitrus a quarter, Figy a third)
--   herbHP      the same heal, then ChangeHappiness with the herb's reason
--   herbStatus  a full status cure (not on a fainted mon), then the reason
--   herbRevive  a full revive, then the reason
-- and "It looks bitter..." in the ROM's own words.  Nothing here holds
-- cartridge data.
local M = {}

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

function M.tables(data)
  if not isGen2() then return nil end
  local f = data and data.field
  local t = f and f.gen2RomTables
  local T = t and t.items123
  if type(T) == "table" and type(T.effects) == "table" then return T end
  return nil
end

local function itemIndex(def, id)
  local n = def and tonumber(def.index)
  if n then return n end
  if type(id) == "string" then return tonumber(id:match("^ITEM_(%d+)$")) end
  return nil
end

function M.effect(data, id, def)
  local T = M.tables(data)
  if not T then return nil end
  def = def or (data and data.items and data.items[id])
  local idx = itemIndex(def, id)
  return idx and T.effects[idx] or T.effects[tostring(idx)], T, idx
end

-- GetHealingItemAmount for this item on `mon` (nil: the ROM gave none)
function M.amount(T, idx, def, mon)
  local H = T and T.heal
  if not H then return nil end
  local maxHP = mon and mon.stats and tonumber(mon.stats.hp) or 1
  if H.mode == "table" then
    local a = H.amounts and (H.amounts[idx] or H.amounts[tostring(idx)])
    if a == nil then return nil end
    if H.shiftBelow and a < H.shiftBelow then
      return math.max(1, math.floor(maxHP / 2 ^ a))
    end
    return a
  end
  if H.mode == "param" then
    local sp = H.special and (H.special[idx] or H.special[tostring(idx)])
    if sp and sp.divide then return math.max(1, math.floor(maxHP / sp.divide)) end
    local p = def and tonumber(def.heldParam)
    if p == nil then return nil end
    p = p % 256
    if p == 255 then return H.full or 999 end
    return p
  end
  return nil
end

function M.needsTarget(id, def)
  local G = package.loaded["src.core.Game"]
  local data = G and G.data or package.loaded["src.core.Data"]
  local e = M.effect(data, id, def)
  if e then return true end
  return nil
end

local function monName(data, mon)
  local def = data.pokemon and data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or tostring(mon.species)
end

local function fail(Strings)
  return "failed", { Strings("It won't have\nany effect.") }
end

-- answers like ItemEffects.use, or nil for "not one of mine"
function M.use(data, save, id, def, target, battle, ItemEffects)
  local e, T, idx = M.effect(data, id, def)
  if not e then return nil end
  local Strings = require("src.core.Strings")
  if not target then return fail(Strings) end
  if require("src.pokemon.Party").isEgg(target) then return fail(Strings) end
  local kind, msgs, extra
  if e.kind == "hp" or e.kind == "herbHP" then
    local amount = M.amount(T, idx, def, target)
    if not amount then return nil end
    local maxHP = target.stats and tonumber(target.stats.hp) or 0
    local hp = tonumber(target.hp) or 0
    if hp <= 0 or hp >= maxHP then return fail(Strings) end
    target.hp = math.min(maxHP, hp + amount)
    pcall(function() require("src.core.Sound").play(data, "Heal_HP") end)
    kind, msgs, extra = "consumed", { Strings("%s's HP\nwas restored!", monName(data, target)) }, { healedFrom = hp }
  elseif e.kind == "herbStatus" then
    -- UseStatusHealer: IsMonFainted first
    if (tonumber(target.hp) or 0) <= 0 then return fail(Strings) end
    kind, msgs, extra = ItemEffects.use(data, save, "FULL_HEAL", target, battle)
  elseif e.kind == "herbRevive" then
    kind, msgs, extra = ItemEffects.use(data, save, "MAX_REVIVE", target, battle)
  else
    return nil
  end
  if kind == "consumed" and e.reason then
    require("src.pokemon.Gen2Friendship").change(target, e.reason)
    msgs = msgs or {}
    msgs[#msgs + 1] = T.bitterText
      or (data.text and (data.text._ItemLooksBitterText or data.text.ItemLooksBitterText or data.text.LooksBitterText))
      or Strings("It looks bitter…")
  end
  return kind, msgs or {}, extra
end

return M
