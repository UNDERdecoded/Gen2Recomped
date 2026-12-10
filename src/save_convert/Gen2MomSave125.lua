-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 125: MOM'S SAVINGS IN THE .SAV.
--
-- wMomsMoney (three bytes, big-endian) and wMomSavingMoney (bit 7: the
-- account is open; the low bits: how much of a prize she keeps) sit in the
-- saved player block a few bytes past wMoney -- Prism keeps its Spurge Bank
-- balance and the direct-deposit bit in the same two places.  The codecs
-- read and wrote the wallet only, so a cartridge save brought in lost Mom's
-- money and a port save taken to the cartridge came back with an empty
-- account.
--
-- Where they are is what WinTrainerBattle hands AddBattleMoneyToAccount
-- (field.gen2RomTables.mom125: the setting byte, both accounts' last bytes),
-- counted from the wallet the codec already places; nothing is written
-- unless every byte lands inside the block the codec checksums.  Nothing
-- here holds cartridge data.
local M = {}

local function tables(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  return type(t) == "table" and t.mom125 or nil
end

-- file offsets of { account (3 bytes), setting }, or nil
function M.offsets(data, moneyOff, lo, hi)
  local R = tables(data)
  if not (R and R.setting and R.accountEnd and R.walletEnd and moneyOff) then return nil end
  local wallet = R.walletEnd - 2
  local acc = moneyOff + (R.accountEnd - 2 - wallet)
  local set = moneyOff + (R.setting - wallet)
  for _, o in ipairs({ acc, acc + 2, set }) do
    if lo and hi and (o < lo or o >= hi) then return nil end
  end
  return { account = acc, setting = set }, R
end

-- getByte(off) -> 0..255
function M.decode(save, data, version, moneyOff, getByte, lo, hi)
  local o, R = M.offsets(data, moneyOff, lo, hi)
  if not o then return false end
  local amount = getByte(o.account) * 65536 + getByte(o.account + 1) * 256 + getByte(o.account + 2)
  local s = getByte(o.setting)
  local mask = tonumber(R.mask) or 7
  if version == "prism" then
    save.g2Bank = save.g2Bank or {}
    save.g2Bank.balance = amount
    save.g2Bank.direct = (s % (mask + 1)) ~= 0 or nil
  else
    save.g2MomMoney = amount
    -- the account-open bit: what "start saving" writes above the saving bits
    local on = tonumber(R.onValue) or 0
    local active = on - on % (mask + 1)
    if active > 0 and math.floor(s / active) % 2 == 1 then save.g2MomBankOpen = true end
    save.g2MomSaving = (s % (mask + 1)) ~= 0
  end
  return true
end

-- setByte(off, v)
function M.encode(save, data, version, moneyOff, setByte, getByte, lo, hi)
  local o, R = M.offsets(data, moneyOff, lo, hi)
  if not o then return false end
  local amount, s
  local on = tonumber(R.onValue) or 1
  local mask = tonumber(R.mask) or 7
  local old = getByte and getByte(o.setting) or 0
  if version == "prism" then
    local bank = save.g2Bank or {}
    amount = tonumber(bank.balance) or 0
    -- only the direct-deposit bits; the byte's other bits are the template's
    s = old - (old % (mask + 1)) + (bank.direct and (on % (mask + 1)) or 0)
  else
    amount = tonumber(save.g2MomMoney) or 0
    if save.g2MomBankOpen == nil then s = 0
    elseif save.g2MomSaving then s = on
    else s = on - (on % (mask + 1)) end
  end
  amount = math.max(0, math.min(math.floor(amount), 16777215))
  setByte(o.account, math.floor(amount / 65536) % 256)
  setByte(o.account + 1, math.floor(amount / 256) % 256)
  setByte(o.account + 2, amount % 256)
  setByte(o.setting, s)
  return true
end

return M
