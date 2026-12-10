-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 122: the rest of the lists the port carried by hand, read off
-- the player's ROM for field.gen2RomTables (registered into
-- src/import/Gen2RomTables.lua's `readers`).  Each reader checks the
-- routine's instruction shape first; a cartridge laid out another way
-- contributes nothing and the runtime keeps a generic stand-in.
--
--   callDelays122  NextCallReceiveDelay: `cp n / jr c / ld a, n` caps the
--                  index into `ld hl, ReceiveCallDelays` (minutes)
--   weekdays122    SetDayOfWeek.WeekdayStrings: seven pointers to names
--   monChecks122   BeastsCheck's `ld a, species / ld [wScriptVar], a` x3;
--                  Polished's Special{Beasts,Birds,Duo}Check `ld a, [addr]
--                  / or mask / inc a` and the EngineFlags rows on addr
--   togepi122      HatchEggs: `cp species / jr nz / ld de, event / ld b, 1`
--   dayCare122     the breeding routine's Ditto (`cp n` on a breed mon's
--                  species) and the Nidoran split (`cp f / jr nz / call
--                  Random / cp t / ld a, f / jr c / ld a, m`)
--   relearner122   Prism's MoveRelearner: the item (`ld a, n / ld
--                  [wCurItem], a`) and its texts, in the order it prints them
--   bank122        Prism's Spurge Bank ATM: its texts in code order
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

local function charmap(x)
  if x._g2p122Charmap == nil then
    local ok, c = pcall(x.readSourceTable, x, "charmap")
    x._g2p122Charmap = ok and c or false
  end
  return x._g2p122Charmap or nil
end
local function glyphs(x, bank, a, max)
  local bytes = {}
  for i = 0, (max or 24) - 1 do
    local b = byte(x, bank, a + i)
    if b == nil then return nil end
    if b == 0x50 then break end
    bytes[#bytes + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes, charmap(x))
  return ok and type(s) == "string" and s or nil
end
-- a text the routine hands PrintText, decoded the way the extractor decodes
-- this cartridge's texts
local function textAt(x, bank, a)
  local ok, s
  if x.version == "prism" and x.gen2PrismDecodeTextAt then
    ok, s = pcall(x.gen2PrismDecodeTextAt, x, bank, a, charmap(x))
  else
    ok, s = pcall(x.decodeGen2TextAt, x, bank, a, charmap(x), true)
  end
  if ok and type(s) == "string" and s ~= "" then return s end
  return nil
end

-- ------------------------------------------------------------ phone delays
local function callDelays122(x)
  local s = sym(x, "NextCallReceiveDelay")
  if not s then return nil end
  local k = find(x, s.bank, s.address, 0x20, { 0xFE, ANY, 0x38, 0x02, 0x3E })
  if not k or byte(x, s.bank, k + 1) ~= byte(x, s.bank, k + 5) then return nil end
  local cap = byte(x, s.bank, k + 1)
  local t = find(x, s.bank, k, 0x20, { 0x21 })
  if not (t and cap and cap < 16) then return nil end
  local at = word(x, s.bank, t + 1)
  local out = {}
  for i = 0, cap do out[i + 1] = byte(x, s.bank, at + i) end
  return #out == cap + 1 and { delays = out } or nil
end

-- ---------------------------------------------------------------- weekdays
local function weekdays122(x)
  local s = sym(x, "SetDayOfWeek.WeekdayStrings") or sym(x, "Special_SetDayOfWeek.WeekdayStrings")
  if not s then return nil end
  local out = {}
  for i = 0, 6 do
    local p = word(x, s.bank, s.address + i * 2)
    local name = p and glyphs(x, s.bank, p, 12)
    if not name or name == "" then return nil end
    out[i + 1] = name
  end
  return out
end

-- -------------------------------------------------------------- mon checks
local function engineRows(x, addr)
  local ef = sym(x, "EngineFlags")
  if not ef then return nil end
  local rows = {}
  for i = 0, 400 do
    local w, m = word(x, ef.bank, ef.address + i * 3), byte(x, ef.bank, ef.address + i * 3 + 2)
    if not w then break end
    if w == addr then
      for bit = 0, 7 do if m == 2 ^ bit then rows[bit] = i end end
    end
  end
  return rows
end

local function monChecks122(x)
  local out = {}
  -- Gold / Silver / Crystal: three CheckOwnMonAnywhere calls on species
  local b = sym(x, "BeastsCheck")
  if b then
    local list, p = {}, b.address
    for _ = 1, 3 do
      local k = find(x, b.bank, p, 0x10, { 0x3E, ANY, 0xEA, ANY, ANY, 0xCD })
      if not k then break end
      list[#list + 1] = byte(x, b.bank, k + 1)
      p = k + 8
    end
    if #list == 3 then out.beasts = { species = list } end
  end
  -- Polished Crystal: one byte of caught bits, set by `setflag` on the
  -- EngineFlags rows that point at it
  for key, label in pairs({ beasts = "SpecialBeastsCheck", birds = "SpecialBirdsCheck", duo = "SpecialDuoCheck" }) do
    local s = sym(x, label)
    if s and code(x, s.bank, s.address, { 0xFA, ANY, ANY, 0xF6, ANY, 0x3C }) then
      local addr, mask = word(x, s.bank, s.address + 1), byte(x, s.bank, s.address + 4)
      local rows = engineRows(x, addr) or {}
      local need = {}
      for bit = 0, 7 do
        if math.floor(mask / 2 ^ bit) % 2 == 0 then
          if rows[bit] == nil then need = nil break end
          need[#need + 1] = rows[bit]
        end
      end
      if need and #need > 0 then out[key] = { engineFlags = need } end
    end
  end
  return next(out) and out or nil
end

-- ------------------------------------------------------------------ Togepi
local function togepi122(x)
  local s = sym(x, "HatchEggs")
  if not s then return nil end
  -- `cp species / jr nz / ld de, event / ld b, SET_FLAG / call EventFlagAction`
  local k = find(x, s.bank, s.address, 0x200, { 0xFE, ANY, 0x20, ANY, 0x11, ANY, ANY, 0x06, 0x01, 0xCD })
  local ev = sym(x, "EventFlagAction")
  if k and (not ev or word(x, s.bank, k + 10) == ev.address) then
    return { species = byte(x, s.bank, k + 1), event = word(x, s.bank, k + 5) }
  end
  -- Polished: `ld de, species / call CompareSpeciesWithDE / jr nz / ld hl,
  -- wEventFlags + n / set b, [hl]` -- the event is 8n + b
  local cmp, flags = sym(x, "CompareSpeciesWithDE"), sym(x, "wEventFlags")
  if not (cmp and flags) then return nil end
  k = find(x, s.bank, s.address, 0x200, { 0x11, ANY, ANY, 0xCD, cmp.address % 256, math.floor(cmp.address / 256),
    0x20, ANY, 0x21, ANY, ANY, 0xCB })
  if not k then return nil end
  local op = byte(x, s.bank, k + 12)
  if not (op and op >= 0xC6 and (op - 0xC6) % 8 == 0) then return nil end
  local addr = word(x, s.bank, k + 9)
  if addr < flags.address or addr > flags.address + 0x200 then return nil end
  return { species = word(x, s.bank, k + 1), event = (addr - flags.address) * 8 + (op - 0xC6) / 8 }
end

-- ---------------------------------------------------------------- day care
local function dayCare122(x)
  local out = {}
  -- the Nidoran split, three shapes ({ from = species that roll, below =
  -- Random under this gives `low`, else `high` }):
  --   GSC       `cp f / jr nz / call Random / cp t / ld a, f / jr c / ld a, m`
  --   Polished  `cp a / jr z / cp b / jr nz / call Random / cp t / sbc a /
  --             and m / add a, base`
  --   Prism     `cp a / jr z / cp b / jr nz / call Random / add a, a /
  --             sbc a / add a, base`
  local rnd = sym(x, "Random")
  for _, label in ipairs({ "DayCare_InitBreeding", "DayCare_GenerateEgg" }) do
    local s = sym(x, label)
    if s and rnd then
      local R = { 0xCD, rnd.address % 256, math.floor(rnd.address / 256) }
      local k = find(x, s.bank, s.address, 0x200, { 0xFE, ANY, 0x20, ANY, R[1], R[2], R[3], 0xFE, ANY, 0x3E, ANY, 0x38, ANY, 0x3E })
      if k and byte(x, s.bank, k + 1) == byte(x, s.bank, k + 10) then
        out.nidoran = { from = { byte(x, s.bank, k + 1) }, below = byte(x, s.bank, k + 8),
          low = byte(x, s.bank, k + 1), high = byte(x, s.bank, k + 14) }
        break
      end
      k = find(x, s.bank, s.address, 0x200, { 0xFE, ANY, 0x28, 0x04, 0xFE, ANY, 0x20, ANY, R[1], R[2], R[3] })
      if k then
        local from = { byte(x, s.bank, k + 1), byte(x, s.bank, k + 5) }
        local p = k + 11
        if code(x, s.bank, p, { 0xFE, ANY, 0x9F, 0xE6, ANY, 0xC6 }) then
          local base, m = byte(x, s.bank, p + 6), byte(x, s.bank, p + 4)
          out.nidoran = { from = from, below = byte(x, s.bank, p + 1), low = (m + base) % 256, high = base }
          break
        elseif code(x, s.bank, p, { 0x87, 0x9F, 0xC6 }) then
          local base = byte(x, s.bank, p + 3)
          out.nidoran = { from = from, below = 0x80, low = base, high = (base + 0xFF) % 256 }
          break
        end
      end
    end
  end
  -- Ditto: CheckBreedmonCompatibility's `ld a, [wBreedMon?Species] / cp n`
  local c = sym(x, "CheckBreedmonCompatibility")
  if c then
    local k = find(x, c.bank, c.address, 0x100, { 0xFA, ANY, ANY, 0xFE, ANY, 0x28 })
    if k then out.ditto = byte(x, c.bank, k + 4) end
  end
  return next(out) and out or nil
end

-- ------------------------------------------------------- Prism's relearner
-- the `ld hl, text` loads PrintText (or a shared print tail) takes, in code
-- order, over the routine's span
local function printLoads(x, s, span)
  local pt = sym(x, "PrintText")
  if not pt then return nil end
  local out, seen = {}, {}
  for i = 0, span - 1 do
    local a = s.address + i
    if byte(x, s.bank, a) == 0x21 then
      local t = word(x, s.bank, a + 1)
      -- a text in this bank, printed: PrintText within a few bytes, or a
      -- `jr` to a shared PrintText
      if t and t >= 0x4000 and t < 0x8000 and not seen[t] then
        local nearPrint = find(x, s.bank, a + 3, 6, { ANY, pt.address % 256, math.floor(pt.address / 256) })
        local tail = byte(x, s.bank, a + 3)
        if nearPrint or tail == 0x18 or tail == 0x28 or tail == 0x38 or tail == 0x30 or tail == 0x20 then
          local txt = textAt(x, s.bank, t)
          if txt then
            seen[t] = true
            out[#out + 1] = { at = t, text = txt }
          end
        end
      end
    end
  end
  return out
end

local function relearner122(x)
  local s = sym(x, "MoveRelearner")
  if not (s and x.version == "prism") then return nil end
  local item
  local k = find(x, s.bank, s.address, 8, { 0x3E, ANY, 0xEA })
  if k then item = byte(x, s.bank, k + 1) end
  local texts = printLoads(x, s, 0x9A)
  if not (item and texts and #texts >= 6) then return nil end
  return { item = item, texts = texts }
end

local function bank122(x)
  local s = sym(x, "Special_SpurgeMartBank")
  if not (s and x.version == "prism") then return nil end
  local stop = sym(x, "BankInterfacePseudoMenuHeader")
  local span = stop and stop.bank == s.bank and stop.address - s.address or 0x400
  local texts = printLoads(x, s, math.min(span, 0x600))
  if not (texts and #texts > 0) then return nil end
  local out = { texts = texts }
  -- EnableOrDisableDirectDepositing: `ld de, word / set 0, [hl]` (on) and
  -- `ld de, word / res 0, [hl]` (off), CopyName1'd into the status line
  local e = sym(x, "EnableOrDisableDirectDepositing")
  if e then
    local on = find(x, e.bank, e.address, 0x20, { 0x11, ANY, ANY, 0xCB, 0xC6 })
    local off = find(x, e.bank, e.address, 0x20, { 0x11, ANY, ANY, 0xCB, 0x86 })
    out.on = on and glyphs(x, e.bank, word(x, e.bank, on + 1), 8) or nil
    out.off = off and glyphs(x, e.bank, word(x, e.bank, off + 1), 8) or nil
  end
  return out
end

function M.register(T)
  T.readers.callDelays122 = callDelays122
  T.readers.weekdays122 = weekdays122
  T.readers.monChecks122 = monChecks122
  T.readers.togepi122 = togepi122
  T.readers.dayCare122 = dayCare122
  T.readers.relearner122 = relearner122
  T.readers.bank122 = bank122
end

M._callDelays122, M._weekdays122, M._monChecks122, M._togepi122 = callDelays122, weekdays122, monChecks122, togepi122
M._dayCare122, M._relearner122, M._bank122 = dayCare122, relearner122, bank122

return M
