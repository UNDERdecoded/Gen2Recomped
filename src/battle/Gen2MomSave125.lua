-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 125: MOM KEEPS PART OF WHAT YOU WIN.
--
-- WinTrainerBattle never paid the prize in one go.  wBattleReward is a
-- QUARTER of it, added four times: the first b quarters to the account at
-- wMomsMoney (.AddMoneyToMom), the rest to the wallet -- each add capped at
-- MaxMoney by AddBattleMoneyToAccount.  b is the low bits of wMomSavingMoney
-- (one more when they equal the ROM's `cp` value), and 0 when the account is
-- already at its ceiling (CheckMaxedOutMomMoney).  Then the line: the
-- SentToMomTexts row for the setting -- "Sent some to MOM!" -- or the plain
-- "for winning" line when nothing went to her.
--
-- The port had none of it: Mom's "start saving" switch (g2MomSaving, set by
-- Commands.g2_bank_of_mom) was stored and never read, so the whole prize
-- always went to the wallet.  Prism reuses the same bytes for its Spurge Bank
-- DIRECT DEPOSIT (EnableOrDisableDirectDepositing sets bit 0), with the
-- bank's own lines; the port's old direct-deposit branch moved a quarter but
-- never checked the ceiling, never capped the balance and never said so.
--
-- Every number and line comes from field.gen2RomTables.mom125
-- (src/import/Gen2Parity125.lua) and money123 (MaxMoney); a cache imported
-- before them returns nil here and the caller keeps its old path.  Nothing
-- here holds cartridge data.
local M = {}

local function tables(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  return type(t) == "table" and t.mom125 or nil, type(t) == "table" and t.money123 or nil
end

-- the setting byte's value for this save, and where the account lives
function M.account(save, version, R)
  if version == "prism" then
    local bank = save.g2Bank
    local on = type(bank) == "table" and bank.direct
    return on and (R.onValue or 1) or 0, "bank"
  end
  if save.g2MomBankOpen == nil then return 0, "mom" end
  return save.g2MomSaving and (R.onValue or 1) or 0, "mom"
end

local function balanceOf(save, where)
  if where == "bank" then return math.floor(tonumber(save.g2Bank and save.g2Bank.balance) or 0) end
  return math.floor(tonumber(save.g2MomMoney) or 0)
end
local function setBalance(save, where, v)
  if where == "bank" then
    save.g2Bank = save.g2Bank or {}
    save.g2Bank.balance = v
  else
    save.g2MomMoney = v
  end
end

-- pure: how a prize splits.  R = mom125, setting = the byte's value,
-- account / wallet = before, max = MaxMoney (accMax: the account's own, Prism's bank).  Answers the new account and
-- wallet, the quarters sent, and the line index (nil = the plain line).
function M.split(R, setting, prize, account, wallet, max, accMax)
  accMax = accMax or max
  local q = math.floor((tonumber(prize) or 0) / 4)
  local mask = tonumber(R.mask) or 7
  local v = setting % (mask + 1)
  local maxed = account >= (tonumber(R.limit) or max)
  local b = 0
  if not maxed then
    b = v
    if v == tonumber(R.bump) then b = v + 1 end
  end
  if b > 4 then b = 4 end
  for _ = 1, b do account = math.min(accMax, account + q) end
  for _ = 1, 4 - b do wallet = math.min(max, wallet + q) end
  local line
  if not maxed and v > 0 then line = v end
  return account, wallet, b, line
end

-- the cartridge's line for setting v, with the prize in it
function M.line(data, R, v, name, prize)
  local label = R.texts and R.texts[v]
  local text = label and data.text and data.text[label]
  if type(text) ~= "string" then return nil end
  -- (r126: the loader no longer strips Polished's {NUM} -- src/core/Data.lua,
  -- src/render/Gen2NumToken126.lua -- so the r125 put-it-back pass is gone)
  text = text:gsub("{RAM:wBattleReward}", tostring(prize)):gsub("{NUM:?[%w_]*}", tostring(prize)) -- r127: {NUM:<symbol>}
             :gsub("{RAM:wPlayerName}", "{PLAYER}")
  if name then text = text:gsub("{PLAYER}", (tostring(name):gsub("%%", "%%%%"))) end
  return text
end

-- BattleState's hook, in place of `money = money + prize`.  Answers nil
-- (the caller pays the old way) or { sent = n, line = text|nil }.
function M.apply(battle, prize)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local game = battle and battle.game
  local save = game and game.save
  local data = battle.data or (game and game.data)
  local R, money = tables(data)
  if not (R and save) then return nil end
  local max = tonumber(money and money.max) or tonumber(R.limit) or 999999
  local version = GV.get()
  local setting, where = M.account(save, version, R)
  local acc0, wal0 = balanceOf(save, where), math.floor(tonumber(save.money) or 0)
  -- Prism's bank: the ceiling the ATM imports (money123.bank.max)
  local accMax = where == "bank" and money and money.bank and tonumber(money.bank.max) or max
  local acc, wal, b, v = M.split(R, setting, prize, acc0, wal0, max, accMax)
  save.money = wal
  if acc ~= acc0 then setBalance(save, where, acc) end
  local line = v and M.line(data, R, v, save.player and save.player.name, prize) or nil
  return { sent = acc - acc0, quarters = b, line = line, where = where }
end

return M
