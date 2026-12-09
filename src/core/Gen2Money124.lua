-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 124: MONEY EARNED STOPS AT THE CARTRIDGE'S MaxMoney.
--
-- Every way the wallet grows on a Gen 2 cartridge ends in GiveMoney (or
-- AddBattleMoneyToAccount's same `CompareMoney` against MaxMoney): battle
-- prize money, Pay Day, the scripts' `givemoney`, selling at a mart.  The
-- ceiling is the ROM's own (field.gen2RomTables.money123.max: 999,999 on
-- Gold / Silver / Crystal, 9,999,999 on Polished Crystal and Prism).  The
-- port only capped Mom's and Prism's bank boxes; everything else grew without
-- limit and a save past the ceiling no longer fit what the cartridge prints.
--
-- On any other generation, and on a cache imported before money123, nothing
-- here changes anything (max() answers nil).  Nothing here holds cartridge
-- data.
local M = {}

local function gameOf(g)
  return g or package.loaded["src.core.Game"]
end

-- the ROM's MaxMoney, nil when not a Gen 2 cartridge or not imported
function M.max(g, data)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  data = data or (gameOf(g) and gameOf(g).data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  local m = type(t) == "table" and t.money123
  return type(m) == "table" and tonumber(m.max) or nil
end

-- the wallet after an add, cut at the ceiling (a value already over it, from
-- an older save, is cut too -- GiveMoney's compare leaves MaxMoney)
function M.clamp(g, value)
  local cap = M.max(g)
  value = tonumber(value) or 0
  if cap and value > cap then return cap end
  return value
end

-- cap save.money in place (the hooks call this right after an add)
function M.cap(g, save)
  g = gameOf(g)
  save = save or (g and g.save)
  if type(save) ~= "table" then return end
  local cap = M.max(g)
  if cap and (tonumber(save.money) or 0) > cap then save.money = cap end
end

local installed = false
function M.install()
  if installed then return end
  local ok, Commands = pcall(require, "src.script.Commands")
  if not (ok and type(Commands.give_money) == "function") then return end
  installed = true
  -- `givemoney` (and the hacks' Give_hMoneyTemp): GiveMoney's ceiling
  local raw = Commands.give_money
  Commands.give_money = function(ctx, amount, ...)
    local r = raw(ctx, amount, ...)
    if (tonumber(amount) or 0) > 0 and ctx and ctx.save then M.cap(ctx.game, ctx.save) end
    return r
  end
end

return M
