-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 SCRIPTS, ROUND 123.
--
--   special MagnetTrain (Prism: callasm -1 -> MagnetTrainAnimation)
--     round 121 made the arrival the cartridge's (warpcheck + newloadmap
--     MAPSETUP_TRAIN) but the ride itself showed nothing.  Now the ride's
--     picture plays first (src/ui/Gen2MagnetTrain123.lua on
--     field.gen2RomTables.train123), facing the way the cartridge reads it:
--     wScriptVar (GSC / Polished) or the WRAM byte Prism's station block
--     parks the current station in.
--   special BankOfMom / Prism's Spurge Bank
--     MaxMoney (999999 on Gold / Silver / Crystal, 9999999 on the hacks) and
--     the digit box's width (DigitQuantities' rows; Prism's ATM ceiling)
--     from field.gen2RomTables.money123; the port had 999999 and six digits.
-- Nothing here holds cartridge data.
local Commands = require("src.script.Commands")

local M = {}

local function tables(game, name)
  return require("src.import.Gen2RomTables").get(game, name)
end

-- -------------------------------------------------------------- the ride
function M.ride(ctx, backward)
  local game, runner = ctx.game, ctx.runner
  local T = tables(game, "train123")
  if not (T and game and game.stack and runner) then return false end
  local ow = ctx.overworld or game.overworld
  local tod = "DAY"
  if ow and ow.timeOfDay then
    local ok, t = pcall(ow.timeOfDay, ow)
    if ok and t then tod = t end
  end
  local G = require("src.script.Gen2Commands")
  local screen = require("src.ui.Gen2MagnetTrain123").new(game, T, {
    backward = backward,
    tileset = ow and ow.map and ow.map.tileset,
    tod = tod,
    sprite = ow and ow.player and ow.player.sprite,
    music = T.music and function(id) G.g2_music(ctx, id) end or nil,
    sound = function(id) G.g2_sfx(ctx, id) end,
    onDone = function() runner:resume() end,
  })
  game.stack:push(screen)
  runner:yield()
  return true
end

local function backwardFor(ctx, T)
  local d = T and T.direction
  if d and d.wram then
    local mem = ctx.save and ctx.save.g2Wram
    return ((mem and tonumber(mem[d.wram])) or 0) ~= 0
  end
  return (tonumber(ctx.g2Var) or 0) ~= 0
end
M.backwardFor = backwardFor

-- -------------------------------------------------------------- money
function M.money(game)
  return tables(game, "money123")
end

-- Prism's ATM entry ceiling: deposit = min(wallet, cap - balance),
-- withdraw = min(balance, cap - wallet)
function M.bankCap(ctx, choice, save, bank)
  local m = M.money(ctx.game)
  local wallet = math.floor(tonumber(save.money) or 0)
  local balance = math.floor(tonumber(bank.balance) or 0)
  local cap = m and m.bank and m.bank.max or (m and m.max)
  if choice == "in" then
    if not cap then return wallet end
    return math.max(0, math.min(wallet, cap - balance))
  end
  if not cap then return balance end
  return math.max(0, math.min(balance, (m.max or cap) - wallet))
end

function M.bankDigits(ctx)
  local m = M.money(ctx.game)
  return m and m.bank and m.bank.digits or nil
end

-- -------------------------------------------------------------- readvar
-- the port's readvar number for the cartridge's var `id` (nil: no import)
function M.varFor(id)
  local G = package.loaded["src.core.Game"]
  local data = (G and G.data) or package.loaded["src.core.Data"]
  local f = type(data) == "table" and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.var123
  local m = t and t.map
  if not (m and tonumber(id)) then return nil end
  return m[tonumber(id)] or m[tostring(id)]
end

local installed = false
function M.install()
  if installed then return end
  local ok = pcall(require, "src.script.Gen2Commands")
  if not ok or type(Commands.g2_magnet_train) ~= "function" then return end
  installed = true
  pcall(require, "src.script.Gen2PrismTables")
  -- special MagnetTrain: round 121's flag, then the ride
  local rawTrain = Commands.g2_magnet_train
  Commands.g2_magnet_train = function(ctx, ...)
    local r = rawTrain(ctx, ...)
    local T = tables(ctx.game, "train123")
    if T then M.ride(ctx, backwardFor(ctx, T)) end
    return r
  end
  -- Prism: callasm -1 to MagnetTrainAnimation
  local rawAsm = Commands.g2_callasm_halfword
  if type(rawAsm) == "function" then
    Commands.g2_callasm_halfword = function(ctx, ...)
      local ref = ctx.g2HalfwordRef
      local name = type(ref) == "table" and ref.asm or nil
      local T = tables(ctx.game, "train123")
      if name == "MagnetTrainAnimation" and T then
        M.ride(ctx, backwardFor(ctx, T))
        return
      end
      return rawAsm(ctx, ...)
    end
  end
  -- BankOfMom: the ROM's ceiling and digit count for the raw handler
  local rawMom = Commands.g2_bank_of_mom
  if type(rawMom) == "function" then
    Commands.g2_bank_of_mom = function(ctx, ...)
      local m = M.money(ctx.game)
      if m then ctx.g2MoneyMax123, ctx.g2MoneyDigits123 = m.max, m.momDigits end
      return rawMom(ctx, ...)
    end
  end
end

return M
