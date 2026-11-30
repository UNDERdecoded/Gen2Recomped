-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM: Special_GoldenrodHappinessMoveTutor, read off the player's ROM
-- (round 116).  Registered into Gen2PrismParity.extenders as
-- field.prismParity.happinessTutor; the runtime is Gen2Specials
-- g2_happiness_tutor.  Nothing here holds cartridge data.
--
-- The routine is walked as code, not assumed: its `ld hl, n` operands in
-- order are the texts it prints, the `cp n` after the happiness read is the
-- threshold, `cp n` after the species read is the egg id, and the
-- `ld hl, HappinessMoves / add hl, bc / ld a, [hl]` names the per-species
-- move table (indexed by species - 1, one byte each, `dec a` so 256 rows).
-- A build whose routine is laid out differently contributes nothing.
local M = {}

local function decode(x, bank, address, cm)
  local ok, s = pcall(x.decodeGen2TextAt, x, bank, address, cm, true)
  if ok and type(s) == "string" and s ~= "" then return s end
  return nil
end

function M.read(x)
  local s = x:symbol("Special_GoldenrodHappinessMoveTutor")
  local tbl = x:symbol("HappinessMoves")
  local printText = x:symbol("PrintText")
  local farPrint = x:symbol("FarPrintText")
  local yesNo = x:symbol("YesNoBox")
  if not (s and tbl and printText and farPrint and yesNo) or tbl.bank ~= s.bank then return nil end
  local bank = s.bank
  local function b(a) return x.rom:byte(bank, a) end
  local function w(a) return x.rom:word(bank, a) end
  -- every `ld hl, n` in code order up to the first text the routine prints
  -- (texts follow the code in this bank), plus the `cp n` immediates
  local loads, cps, far = {}, {}, nil
  local stop = math.min(s.address + 0x100, tbl.address)
  local pc = s.address
  local happinessParam
  -- walked by instruction length (SM83), so operand bytes are never read
  -- as opcodes; this build's `rst FarCall` carries an inline dba and
  -- `rst Predef` an inline predef id
  local TWO, THREE = {}, {}
  for _, o in ipairs({ 0x06, 0x0E, 0x16, 0x1E, 0x26, 0x2E, 0x36, 0x3E, 0xC6, 0xCE, 0xD6, 0xDE,
      0xE6, 0xEE, 0xF6, 0xFE, 0x18, 0x20, 0x28, 0x30, 0x38, 0xE0, 0xF0, 0xE8, 0xF8, 0xCB, 0x10, 0xE7 }) do
    TWO[o] = true
  end
  for _, o in ipairs({ 0x01, 0x11, 0x21, 0x31, 0x08, 0xC2, 0xC3, 0xC4, 0xCA, 0xCC, 0xCD, 0xD2,
      0xD4, 0xDA, 0xDC, 0xEA, 0xFA }) do
    THREE[o] = true
  end
  local predefAt
  while pc < stop do
    local op = b(pc)
    if op == 0x3E and b(pc + 2) == 0x21 and b(pc + 5) == 0xC3 and w(pc + 6) == farPrint.address then
      -- ld a, bank / ld hl, text / jp FarPrintText
      far = { bank = b(pc + 1), address = w(pc + 3) }
      pc = pc + 8
    else
      if op == 0x21 and w(pc + 1) >= 0x4000 and w(pc + 1) < 0x8000 then
        -- ROM pointers only (the RAM loads -- nicknames, the name buffer --
        -- are not texts)
        loads[#loads + 1] = { at = pc, value = w(pc + 1) }
      elseif op == 0xFE then
        cps[#cps + 1] = { at = pc, value = b(pc + 1) }
      elseif op == 0x3E and b(pc + 2) == 0xCD and not happinessParam then
        -- ld a, MON_HAPPINESS / call GetPartyParam
        happinessParam = { at = pc, param = b(pc + 1) }
      elseif op == 0xE7 and not predefAt then
        predefAt = pc
      end
      if op == 0xCF then pc = pc + 4
      elseif TWO[op] then pc = pc + 2
      elseif THREE[op] then pc = pc + 3
      else pc = pc + 1 end
    end
    -- the texts follow the code
    for _, l in ipairs(loads) do if l.value ~= tbl.address and l.value <= pc then stop = pc end end
  end
  -- the table load and the texts around it
  local tableAt
  for i, l in ipairs(loads) do if l.value == tbl.address then tableAt = i break end end
  if not tableAt or not happinessParam then return nil end
  local threshold, egg
  for _, c in ipairs(cps) do
    if c.at > happinessParam.at and not threshold then threshold = c.value end
    if c.at < happinessParam.at and not egg then egg = c.value end
  end
  -- ld hl texts by role: intro, which, egg, invalid, unhappy (before the
  -- table); offer, declined, known (after it)
  local before, after = {}, {}
  for i, l in ipairs(loads) do
    if i < tableAt then before[#before + 1] = l.value
    elseif i > tableAt then after[#after + 1] = l.value end
  end
  if #before ~= 5 or #after ~= 3 or not (threshold and egg and far) then return nil end
  -- the learn step: `rst Predef / db n` whose PredefPointers row is LearnMove
  local learn = x:symbol("LearnMove")
  local preds = x:symbol("PredefPointers")
  local learnOk = false
  if learn and preds and predefAt then
    local n = b(predefAt + 1)
    local pb = x.rom:byte(preds.bank, preds.address + n * 3)
    local pa = x.rom:word(preds.bank, preds.address + n * 3 + 1)
    learnOk = pb == learn.bank and pa == learn.address
  end
  if not learnOk then return nil end
  local cm
  pcall(function() cm = x:readSourceTable("charmap") end)
  local texts = {
    intro = decode(x, bank, before[1], cm), which = decode(x, bank, before[2], cm),
    egg = decode(x, bank, before[3], cm), invalid = decode(x, bank, before[4], cm),
    unhappy = decode(x, bank, before[5], cm), offer = decode(x, bank, after[1], cm),
    declined = decode(x, bank, after[2], cm), known = decode(x, bank, after[3], cm),
    after = decode(x, far.bank, far.address, cm),
  }
  local moves = {}
  for i = 0, 255 do moves[i + 1] = x.rom:byte(tbl.bank, tbl.address + i) end
  return { moves = moves, threshold = threshold, egg = egg, texts = texts }
end

function M.register(parity)
  parity.extenders[#parity.extenders + 1] = function(x)
    return "happinessTutor", M.read(x)
  end
end

return M
