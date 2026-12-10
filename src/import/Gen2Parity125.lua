-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 125, read off the player's ROM for field.gen2RomTables
-- (registered into src/import/Gen2RomTables.lua's `readers`).  Each reader
-- checks the routine's instruction shape first; a cartridge laid out another
-- way contributes nothing and the runtime keeps its previous path.
--
--   mom125      WinTrainerBattle's split of the prize (Gold / Silver /
--               Crystal / Polished: Mom's savings; Prism: the bank's direct
--               deposit, which reuses the same bytes):
--                 `ld a, [setting] / and mask / cp n / jr nz +1 / inc`
--               -- the quarters that go to the account are the setting's
--               low bits, except that value n sends one more;
--                 CheckMaxedOutMomMoney `cp lo / ld a,[hl-] / sbc mid /
--               ld a,[hl] / sbc hi` -- the account's ceiling: at or above
--               it the whole prize goes to the wallet;
--                 SentToMomTexts (`ld hl, table / dec a / ld c, a / ld b, 0
--               / add hl, bc / add hl, bc`) -- the line for each setting --
--               and the keep-it-all line (`ld hl, text / jp`), as the text
--               labels at those pointers (the bank that holds all of them);
--                 the value Mom's "start saving" writes (`ld a, n /
--               ld [setting], a` after a YesNoBox in BankOfMom).
--   evoHappy125 EvolveAfterBattle's happiness threshold (cp n after the
--               load of wTempMonHappiness): 220 on GSC / Prism, Polished's own.
--   berries125  Polished Crystal's held berries in battle:
--                 _HeldHPHealingItem: the HP-berry effect (`ld a, b / cp n`),
--               the items that heal a quarter (`cp item / jr z`) and the one
--               that heals a third (`cp item / call z, GetThirdMaxHP`);
--                 HandleHPHealingItem: the HP fraction it waits for (the
--               GetHalfMaxHP / GetQuarterMaxHP it calls first) and the item
--               that waits for QuarterPinchOrGluttony instead;
--                 _HeldStatusHealingItem / _HeldConfusionHealingItem: the
--               status-cure and confusion effects (the item's param is the
--               status mask; all ones also cures confusion);
--                 HandleLeppaBerry / LeppaRestorePP: the PP effect and the
--               PP it gives back (`add a, n`);
--                 _HeldStatBoostBerry: the pinch effect, the param that means
--               "a random stat", and the focus (critical) effect; and the
--               pinch fraction (QuarterPinchOrGluttony's first call);
--                 GetHealingItemAmount (field use): the items that heal a
--               quarter / a third out of battle.
-- Nothing here holds cartridge data.
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function sym(x, name)
  local ok, v = pcall(x.symbol, x, name)
  return ok and v or nil
end
local ANY = false
local function code(x, bank, a, want)
  for i, v in ipairs(want) do
    if v ~= false and byte(x, bank, a + i - 1) ~= v then return false end
  end
  return true
end
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then return from + i end
  end
  return nil
end
-- the symbol a `call` / `jp` target names (home calls: bank 0)
local function nameAt(x, bank, a)
  local best
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[2]) == a
       and (tonumber(loc[1]) == bank or (a < 0x4000 and tonumber(loc[1]) == 0)) then
      if not best or #name < #best then best = name end
    end
  end
  return best
end
-- the Text labels at each pointer, all from the one bank that has them all
local function textLabels(x, ptrs)
  local byBank = {}
  for i, p in ipairs(ptrs) do
    for name, loc in pairs(x.symbols or {}) do
      if type(loc) == "table" and tonumber(loc[2]) == p and type(name) == "string"
         and name:find("Text$") and not name:find("%.") then
        local b = tonumber(loc[1])
        byBank[b] = byBank[b] or {}
        local cur = byBank[b][i]
        if not cur or (cur:sub(1, 1) == "_" and name:sub(1, 1) ~= "_") then byBank[b][i] = name end
      end
    end
  end
  local pick
  for b, row in pairs(byBank) do
    local full = true
    for i = 1, #ptrs do if not row[i] then full = false end end
    if full then
      if pick then return nil end -- ambiguous: say nothing
      pick = row
    end
  end
  return pick
end

-- ------------------------------------------------------------- mom125
local function mom125(x)
  local s = sym(x, "WinTrainerBattle")
  if not s then return nil end
  local b = s.bank
  -- `ld a, [setting] / and mask / cp n` then (`ld b, a`) `jr nz, +1 / inc`
  local k, from = nil, s.address
  while true do
    k = find(x, b, from, s.address + 0x140 - from, { 0xFA, ANY, ANY, 0xE6, ANY, 0xFE, ANY })
    if not k then return nil end
    local j = k + 7
    if byte(x, b, j) == 0x47 then j = j + 1 end
    if byte(x, b, j) == 0x20 and byte(x, b, j + 1) == 0x01
       and (byte(x, b, j + 2) == 0x3C or byte(x, b, j + 2) == 0x04) then break end
    from = k + 1
  end
  local setting = word(x, b, k + 1)
  local mask, bump = byte(x, b, k + 4), byte(x, b, k + 6)
  -- the ceiling: `cp lo / ld a, [hl-] / sbc mid / ld a, [hl] / sbc hi`
  local c = find(x, b, s.address, 0x180, { 0xFE, ANY, 0x3A, 0xDE, ANY, 0x7E, 0xDE, ANY })
  if not c then return nil end
  local limit = byte(x, b, c + 1) + byte(x, b, c + 4) * 256 + byte(x, b, c + 7) * 65536
  -- the lines: `ld hl, table / dec a / ld c, a / ld b, 0 / add hl, bc x2`,
  -- then `ld a,[hl+] / ld h,[hl] / ld l,a / jp|jr` and the keep line
  local t = find(x, b, k, 0x60, { 0x21, ANY, ANY, 0x3D, 0x4F, 0x06, 0x00, 0x09, 0x09, 0x2A, 0x66, 0x6F })
  if not t then return nil end
  local tbl = word(x, b, t + 1)
  -- the settings that print: 1 .. the highest value `and mask` lets through
  -- that the jumptable covers (three words on every cartridge read so far)
  local ptrs = {}
  for i = 0, 2 do ptrs[#ptrs + 1] = word(x, b, tbl + i * 2) end
  local keep = find(x, b, t + 12, 0x10, { 0x21, ANY, ANY })
  if keep then ptrs[#ptrs + 1] = word(x, b, keep + 1) end
  local labels = textLabels(x, ptrs)
  -- what "start saving" writes: in the bank routine, `ld a, n / ld [setting], a`
  local onValue
  for _, nm in ipairs({ "BankOfMom", "Special_BankOfMom", "EnableOrDisableDirectDepositing" }) do
    local m = sym(x, nm)
    if m and not onValue then
      local p = find(x, m.bank, m.address, 0x300, { 0x3E, ANY, 0xEA, setting % 256, math.floor(setting / 256) })
      -- the "yes" branch writes the active bit plus the saving bits; the
      -- "no" branch writes the active bit alone -- the one with saving bits
      local q = p
      while q do
        local v = byte(x, m.bank, q + 1)
        if v and v % (mask + 1) ~= 0 then onValue = v break end
        q = find(x, m.bank, q + 1, 0x300 - (q + 1 - m.address), { 0x3E, ANY, 0xEA, setting % 256, math.floor(setting / 256) })
      end
      -- Prism: `ld hl, setting / ... set bit, [hl]` (CB C6 + 8*bit)
      if not onValue then
        local h = find(x, m.bank, m.address, 0x40, { 0x21, setting % 256, math.floor(setting / 256) })
        local sb = h and find(x, m.bank, h, 0x10, { 0xCB, ANY })
        local op = sb and byte(x, m.bank, sb + 1)
        if op and op >= 0xC6 and (op - 0xC6) % 8 == 0 and op <= 0xFE then onValue = 2 ^ ((op - 0xC6) / 8) end
      end
    end
  end
  -- the two accounts' last bytes: `ld de, account` (to Mom) then
  -- `ld de, wallet`, the WRAM addresses .AddMoneyToMom / .AddMoneyToWallet
  -- hand AddBattleMoneyToAccount (for the save codecs: the setting byte and
  -- the account sit beside the wallet in the same saved block)
  local ends, q = {}, t + 12
  while #ends < 2 do
    local d = find(x, b, q, 0x40 - (q - t - 12), { 0x11, ANY, ANY })
    if not d then break end
    local v = word(x, b, d + 1)
    if v >= 0xC000 and v < 0xE000 then ends[#ends + 1] = v end
    q = d + 1
  end
  local out = {
    setting = setting, accountEnd = ends[1], walletEnd = ends[2],
    mask = mask, bump = bump, limit = limit, onValue = onValue and math.floor(onValue) or nil,
    texts = labels and { labels[1], labels[2], labels[3] } or nil,
    keepText = labels and labels[4] or nil,
  }
  return out
end

-- --------------------------------------------------------- berries125
local function callTarget(x, bank, a)
  if byte(x, bank, a) ~= 0xCD then return nil end
  return nameAt(x, bank, word(x, bank, a + 1))
end
local FRACTION = { GetHalfMaxHP = 2, GetQuarterMaxHP = 4, GetThirdMaxHP = 3 }

local function berries125(x)
  local hp = sym(x, "_HeldHPHealingItem")
  local handle = sym(x, "HandleHPHealingItem")
  if not (hp and handle) then return nil end
  local b = hp.bank
  -- `ld a, b / cp effect / ret nz / ld b, 0 / ld a, [hl]`
  if not code(x, b, hp.address, { 0x78, 0xFE, ANY, 0xC0, 0x06, 0x00, 0x7E }) then return nil end
  local out = { hpEffect = byte(x, b, hp.address + 2), quarter = {}, third = {} }
  local p = hp.address + 7
  for _ = 1, 8 do
    if code(x, b, p, { 0xFE, ANY, 0x28, ANY }) then
      out.quarter[#out.quarter + 1] = byte(x, b, p + 1)
      p = p + 4
    elseif code(x, b, p, { 0xFE, ANY, 0xCC }) and FRACTION[nameAt(x, b, word(x, b, p + 3)) or ""] then
      local f = FRACTION[nameAt(x, b, word(x, b, p + 3))]
      if f == 3 then out.third[#out.third + 1] = byte(x, b, p + 1) end
      p = p + 5
    else
      break
    end
  end
  if #out.quarter == 0 and #out.third == 0 then return nil end
  -- the fraction HandleHPHealingItem waits for
  out.wait = FRACTION[callTarget(x, handle.bank, handle.address) or ""]
  if not out.wait then return nil end
  -- `cp item / jr nz / call QuarterPinchOrGluttony`: that item waits for the pinch
  local pinchSym = sym(x, "QuarterPinchOrGluttony")
  out.pinch = pinchSym and FRACTION[callTarget(x, pinchSym.bank, pinchSym.address) or ""] or nil
  local w = find(x, handle.bank, handle.address, 0x20, { 0xFE, ANY, 0x20, ANY, 0xCD })
  if w and pinchSym and word(x, handle.bank, w + 5) == pinchSym.address then
    out.pinchItems = { byte(x, handle.bank, w + 1) }
  end
  -- status / confusion
  local st = sym(x, "_HeldStatusHealingItem")
  if st and code(x, st.bank, st.address, { 0x78, 0xFE, ANY }) then
    out.statusEffect = byte(x, st.bank, st.address + 2)
    local a = find(x, st.bank, st.address, 0x10, { 0x79, 0xFE, ANY })
    out.allMask = a and byte(x, st.bank, a + 2) or nil
  end
  local cf = sym(x, "_HeldConfusionHealingItem")
  if cf and code(x, cf.bank, cf.address, { 0x78, 0xFE, ANY }) then out.confusionEffect = byte(x, cf.bank, cf.address + 2) end
  -- Leppa
  local hl = sym(x, "HandleLeppaBerry")
  if hl then
    local c = find(x, hl.bank, hl.address, 0x20, { 0x78, 0xFE, ANY, 0xC0 })
    if c then out.ppEffect = byte(x, hl.bank, c + 2) end
  end
  local lr = sym(x, "LeppaRestorePP")
  if lr then
    local c = find(x, lr.bank, lr.address, 0x10, { 0x7E, 0xC6, ANY })
    if c then out.ppAmount = byte(x, lr.bank, c + 2) end
  end
  -- stat berries: `ld a, b / ld b, c / cp stat / jr z / cp crit / ret nz`
  local sb = sym(x, "_HeldStatBoostBerry")
  if sb and code(x, sb.bank, sb.address, { 0x78, 0x41, 0xFE, ANY, 0x28, ANY, 0xFE, ANY, 0xC0 }) then
    out.statEffect = byte(x, sb.bank, sb.address + 3)
    out.critEffect = byte(x, sb.bank, sb.address + 7)
    local r = find(x, sb.bank, sb.address, 0x40, { 0xE6, 0x0F, 0xFE, ANY })
    out.randomStat = r and byte(x, sb.bank, r + 3) or nil
  end
  -- out of battle: GetHealingItemAmount `cp item / jr z, target`
  local g = sym(x, "GetHealingItemAmount")
  if g then
    out.field = { quarter = {}, third = {} }
    local q = g.address
    for _ = 1, 6 do
      local c = find(x, g.bank, q, 0x10, { 0xFE, ANY, 0x28, ANY })
      if not c then break end
      local d = byte(x, g.bank, c + 3)
      local target = c + 4 + (d >= 128 and d - 256 or d)
      -- the target: `call set_de_to_hp`, then srl d (quarter) or GetThirdBC
      if code(x, g.bank, target + 3, { 0xCB, 0x3A }) then
        out.field.quarter[#out.field.quarter + 1] = byte(x, g.bank, c + 1)
      else
        local t3 = find(x, g.bank, target + 3, 8, { 0xCD })
        if t3 and tostring(nameAt(x, g.bank, word(x, g.bank, t3 + 1)) or ""):find("Third") then
          out.field.third[#out.field.third + 1] = byte(x, g.bank, c + 1)
        end
      end
      q = c + 4
    end
  end
  return out
end

-- -------------------------------------------------------- evoHappy125
-- EvolveAfterBattle's EVOLVE_HAPPINESS arm: `ld a, [wTempMonHappiness] /
-- cp n / jp c, .dont_evolve` -- the happiness a mon must have reached.
local function evoHappy125(x)
  local s = sym(x, "EvolveAfterBattle")
  if not s then return nil end
  local h = sym(x, "wTempMonHappiness")
  local from = s.address
  for _ = 1, 4 do
    local k = find(x, s.bank, from, s.address + 0x200 - from, { 0xFA, ANY, ANY, 0xFE, ANY, 0xDA })
    if not k then return nil end
    if not h or word(x, s.bank, k + 1) == h.address then
      return { threshold = byte(x, s.bank, k + 4) }
    end
    from = k + 1
  end
  return nil
end

function M.register(T)
  T.readers.evoHappy125 = evoHappy125
  T.readers.mom125 = mom125
  T.readers.berries125 = berries125
end

M._mom125, M._berries125, M._evoHappy125 = mom125, berries125, evoHappy125

return M
