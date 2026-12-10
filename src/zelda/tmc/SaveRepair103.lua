-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 103: the bug98 save repair (user-approved).
--
-- bug98 (committed build 886aea62): a bush / grass / rock / sign lifted from the map and thrown or dropped went
-- through BreakPot, which leaves a GROUND_ITEM of item "FX type" (Lift98.lua has the cause).  The lift entries of
-- gUnk_080047F6 whose object is SPECIAL_FX carry FX types 3 (bushes, grass), 4 (rocks) and $2D (signs), so the
-- picked-up items were:
--   3   ITEM_RED_SWORD   (the "earth and fire elements infused your blade" message)
--   4   ITEM_BLUE_SWORD
--   $2D ITEM_BOTTLE_PICOLYTE_BLUE (bottle contents: Field:giveItem -> CrenelPath.giveItem pours it into the first
--       empty bottle, nothing without one)
-- GiveItem -> PutItemOnSlot (itemUtils.c) also put a sword on an empty A / B button, or on the button holding the
-- same menu slot (the Smith's / White Sword was replaced there).
--
-- CARTRIDGE RULES (zeldaret/tmc).  Swords are never taken away: each upgrade is SetInventoryValue(new, 1) and the
-- older ones stay owned (script.c / npc4E.c pick the best of 1, 2, 3, 4, 6).
--   1 ITEM_SMITH_SWORD   script_PlayerGetSword (intro).                          Never a bug98 item: kept.
--   2 ITEM_GREEN_SWORD   script_PlayerGetWhiteSword (Melari, Mt. Crenel).          Never a bug98 item: kept.
--   3 ITEM_RED_SWORD     only script_Npc4EPedestal, in list gUnk_080F5508, which sub_StateChange_Sanctuary_Main
--                        (roomInit.c) loads only with GREEN_SWORD, no RED_SWORD, ITEM_EARTH_ELEMENT ($40) and
--                        ITEM_FIRE_ELEMENT ($41), local $7A clear.  The same visit runs script_Npc4ESanctuaryIntro
--                        (list gUnk_080F54E8 while local $79 is clear), which sets local $79.
--                        -> earned: items 2, $40, $41 and the Sanctuary visited (local $79 / $7A / $7B / $7C), or the
--                           Four Sword owned.
--                        (Not local $7A alone: script_Npc4ESpawnTextBoard sets it after the sword; port saves from
--                        rounds 44-71 left that scene early and have the sword without $7A -- they are legitimate.)
--   4 ITEM_BLUE_SWORD    only script_Npc4ESecondSanctuary, list gUnk_080F5558: local $7A set, RED_SWORD, no
--                        BLUE_SWORD, ITEM_WATER_ELEMENT ($42); the same script sets local $7B after the sword.
--                        -> earned: red earned, item $42 and local $7B or $7C, or the Four Sword owned.
--   6 ITEM_FOURSWORD     script_Npc4EThirdSanctuary.                               Never a bug98 item: kept.
--   $2D (Blue Picolyte)  only Beedle's shop (script_Beedle: type 1 = gBeedleItems[1] is sold only with global
--                        DRUG_2 = $3C, "blue pico bloomed").  -> earned: global $3C.  Otherwise each bottle holding
--                        it is emptied (ITEM_BOTTLE_EMPTY $20).
-- The Sanctuary's local flags are in its area's bank (AREA_SANCTUARY $78: LOCAL_BANK_3, areaMetadata.c), read from
-- the imported area table (Field.BANK_OFFSET[area.flagBank]); FLAG_BANK_3 = $300 when there is none.
--
-- An equip slot holding a removed sword gets the best sword still owned (as PutItemOnSlot / NPC4E_RestoreEquipped
-- would have left it), or nothing when the other slot already holds a sword.
--
-- Runs once per save (save.repair103 is written, with the list of changes), when a file is started or continued
-- (Game:startGame).  Logged through Game:log and print.  No game data here.
local M = {}

M.VERSION = 1
M.SANCTUARY_AREA = 0x78
M.FLAG_BANK_3 = 0x300 -- include/flags.h FLAG_BANK_3 (LOCAL_BANK_3)
M.F_INTRO, M.F_RED, M.F_BLUE, M.F_FOUR = 0x79, 0x7A, 0x7B, 0x7C
M.ITEM = { SMITH = 1, GREEN = 2, RED = 3, BLUE = 4, UNUSED = 5, FOUR = 6,
           EARTH = 0x40, FIRE = 0x41, WATER = 0x42, WIND = 0x43,
           PICOLYTE_BLUE = 0x2D, BOTTLE_EMPTY = 0x20 }
M.DRUG_2 = 0x3C
local I = M.ITEM

-- the Sanctuary's flag bank offset (game: a TMC Game, optional)
function M.bankBase(game)
  local ok, base = pcall(function()
    local a = game and game.assets and game.assets.manifest and game.assets.manifest.areas
    local info = a and a[M.SANCTUARY_AREA]
    if not info or info.flagBank == nil then return nil end
    return require("src.zelda.tmc.Field").BANK_OFFSET[info.flagBank]
  end)
  return (ok and type(base) == "number") and base or M.FLAG_BANK_3
end

local function has(save, item) return (save.items and save.items[item] or 0) ~= 0 end
local function loc(save, base, idx)
  local l = save.flags and save.flags.loc
  return l ~= nil and l[base + idx] == true
end
local function global(save, idx)
  local g = save.flags and save.flags.global
  return g ~= nil and g[idx] == true
end

-- what the save has earned by the cartridge's rules (pure)
function M.earned(save, base)
  base = base or M.FLAG_BANK_3
  local four = has(save, I.FOUR)
  local visited = loc(save, base, M.F_INTRO) or loc(save, base, M.F_RED) or loc(save, base, M.F_BLUE)
    or loc(save, base, M.F_FOUR)
  local red = four or (has(save, I.GREEN) and has(save, I.EARTH) and has(save, I.FIRE) and visited)
  local blue = four or (red and has(save, I.WATER) and (loc(save, base, M.F_BLUE) or loc(save, base, M.F_FOUR)))
  return { [I.RED] = red and true or false, [I.BLUE] = blue and true or false,
           [I.PICOLYTE_BLUE] = global(save, M.DRUG_2) }
end

local function isSword(id) return type(id) == "number" and id >= I.SMITH and id <= I.FOUR end

-- the best sword still owned (npc4E.c / script.c order), or nil
function M.bestSword(save)
  for _, id in ipairs({ I.FOUR, I.BLUE, I.RED, I.GREEN, I.SMITH }) do
    if has(save, id) then return id end
  end
  return nil
end

-- the changes the repair would make (pure; nothing written): a list of strings + the plan
function M.plan(save, base)
  local e = M.earned(save, base)
  local plan = { removeItems = {}, bottles = {}, equip = {} }
  local log = {}
  for _, id in ipairs({ I.BLUE, I.RED }) do
    if has(save, id) and not e[id] then
      plan.removeItems[#plan.removeItems + 1] = id
      log[#log + 1] = string.format("item %d (%s sword) removed: not earned", id, id == I.RED and "red" or "blue")
    end
  end
  if has(save, I.PICOLYTE_BLUE) and not e[I.PICOLYTE_BLUE] then
    plan.removeItems[#plan.removeItems + 1] = I.PICOLYTE_BLUE
    log[#log + 1] = "item $2D (Blue Picolyte) removed from the inventory: not earned"
  end
  if not e[I.PICOLYTE_BLUE] and type(save.bottles) == "table" then
    for i = 1, 4 do
      if save.bottles[i] == I.PICOLYTE_BLUE then
        plan.bottles[#plan.bottles + 1] = i
        log[#log + 1] = string.format("bottle %d: Blue Picolyte ($2D) emptied: not earned", i)
      end
    end
  end
  -- the buttons
  local removed = {}
  for _, id in ipairs(plan.removeItems) do removed[id] = true end
  local eq = save.equip or {}
  if next(removed) then
    local after = {}
    for k, v in pairs(save.items or {}) do if not removed[k] then after[k] = v end end
    local best = M.bestSword({ items = after })
    for _, b in ipairs({ "a", "b" }) do
      local cur = eq[b]
      if cur ~= nil and removed[cur] then
        local other = eq[b == "a" and "b" or "a"]
        local new = nil
        if isSword(cur) and not (isSword(other) and not removed[other]) then new = best end
        plan.equip[b] = new or false
        log[#log + 1] = string.format("button %s: item %d -> %s", b:upper(), cur, new and tostring(new) or "nothing")
      end
    end
  end
  return plan, log
end

-- apply a plan to the save (in place)
function M.apply(save, plan)
  for _, id in ipairs(plan.removeItems) do save.items[id] = nil end
  for _, i in ipairs(plan.bottles) do save.bottles[i] = I.BOTTLE_EMPTY end
  save.equip = save.equip or {}
  for b, v in pairs(plan.equip) do save.equip[b] = v or nil end
end

-- the repair, once per save: returns the list of changes (empty when none / already done)
function M.run(game, save)
  if type(save) ~= "table" or type(save.items) ~= "table" then return {} end
  if type(save.repair103) == "table" and (save.repair103.v or 0) >= M.VERSION then return {} end
  local plan, log = M.plan(save, M.bankBase(game))
  M.apply(save, plan)
  save.repair103 = { v = M.VERSION, changes = log, at = os.time and os.time() or 0 }
  for _, s in ipairs(log) do
    local line = "save repair 103 (bug98): " .. s
    if game and game.log then pcall(game.log, game, line) end
    print("[tmc] " .. line)
  end
  if game then game.repair103 = log end
  return log
end

return M
