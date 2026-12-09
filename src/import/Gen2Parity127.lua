-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 127, read off the player's ROM for field.gen2RomTables
-- (registered into src/import/Gen2RomTables.lua's `readers`).
--
--   plural127   Polished Crystal's <PLURAL> text command (TextCommand_PLURAL):
--               `ld a, [count] / dec a / ret z` -- one of a thing prints
--               nothing -- then `push hl / push bc / ld hl, table`, a list of
--               (ending read backwards, replacement) string pairs walked
--               until one matches the end of what was printed; an empty
--               ending is the catch-all.  Kept as { source = <count symbol>,
--               rules = { { ending, replacement }, ... } }, the strings
--               decoded through the cartridge's own charmap.  A cartridge
--               without the command (Gold, Silver, Crystal, Prism) gives nil.
-- Nothing here holds cartridge data.
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end

local function plural127(x)
  local ok, s = pcall(x.symbol, x, "TextCommand_PLURAL")
  if not (ok and s) then return nil end
  local b, a = s.bank, s.address
  -- ld a, [nn] / dec a / ret z / push hl / push bc / ld hl, nn
  if byte(x, b, a) ~= 0xFA or byte(x, b, a + 3) ~= 0x3D or byte(x, b, a + 4) ~= 0xC8
     or byte(x, b, a + 5) ~= 0xE5 or byte(x, b, a + 6) ~= 0xC5 or byte(x, b, a + 7) ~= 0x21 then
    return nil
  end
  local src = (byte(x, b, a + 1) or 0) + (byte(x, b, a + 2) or 0) * 256
  local tbl = (byte(x, b, a + 8) or 0) + (byte(x, b, a + 9) or 0) * 256
  local tb = tbl < 0x4000 and 0 or b
  local charmap
  pcall(function() charmap = x:readSourceTable("charmap") end)
  local function str(p)
    local out = {}
    for _ = 1, 24 do
      local c = byte(x, tb, p)
      if c == nil then return nil end
      p = p + 1
      if c == 0x53 then return out, p end
      out[#out + 1] = x:textGlyph(charmap, c)
    end
    return nil
  end
  local rules = {}
  local p = tbl
  for _ = 1, 64 do
    local back, np = str(p)
    if not back then return nil end
    local repl, np2 = str(np)
    if not repl then return nil end
    -- the ending is stored last glyph first (the routine walks backwards)
    local fwd = {}
    for i = #back, 1, -1 do fwd[#fwd + 1] = back[i] end
    local ending = table.concat(fwd)
    rules[#rules + 1] = { ending, table.concat(repl) }
    p = np2
    if ending == "" then break end
  end
  if #rules == 0 or rules[#rules][1] ~= "" then return nil end
  local okN, N = pcall(require, "src.import.Gen2NumText127")
  local source = okN and N.name(x, src) or nil
  return { source = source or string.format("%04X", src), rules = rules }
end

-- ---------------------------------------------- the Bug-Catching Contest
-- RomExtractorGen2:gen2BugContest read every contestant's three picks as
-- Crystal's 3-byte rows (species, dw score).  ComputeAIContestantScores says
-- the row size itself: `ld c, a / ld b, 0` then one `add hl, bc` per byte --
-- three on Gold / Crystal, FOUR on Polished, whose rows carry a form byte
-- after the species.  Read 3-byte, Polished's contestants caught Ambipom and
-- scored 17920.  The picks are re-read at the routine's stride here.
--
-- And BugContestJudging (Polished) picks the prize itself, into a WRAM byte
-- the results script `readmem`s: after `ldh [hScriptVar], a` a dec / jr z
-- chain to first (`ld hl, table / call GetValueByTimeOfDay`), second and
-- third (`ld a, n`), a fall-through `ld a, n`, and `ld [addr], a`.
-- GetValueByTimeOfDay's hour bounds come off its own `cp n` rows.  Kept as
-- out.prizes127 = { addr, first = {morn, day, eve, nite}, second, third,
-- other, hours = {wrapBelow, wrapTo, b1, b2, b3} }.
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    local ok = true
    for k, v in ipairs(want) do
      if v ~= false and byte(x, bank, from + i + k - 1) ~= v then ok = false break end
    end
    if ok then return from + i end
  end
  return nil
end

local function stride(x)
  local ok, s = pcall(x.symbol, x, "ComputeAIContestantScores")
  if not (ok and s) then return nil end
  local k = find(x, s.bank, s.address, 0x40, { 0x4F, 0x06, 0x00, 0x09 })
  if not k then return nil end
  local n = 0
  while n < 8 and byte(x, s.bank, k + 3 + n) == 0x09 do n = n + 1 end
  return n >= 3 and n or nil
end

local function prizes(x)
  local ok, s = pcall(x.symbol, x, "BugContestJudging")
  if not (ok and s) then return nil end
  local b, a = s.bank, s.address
  -- ldh [hScriptVar], a / dec a / jr z, first / dec a / jr z, second / dec a / jr z, third / ld a, n / jr finish
  local k = find(x, b, a, 0x10, { 0xE0, false, 0x3D, 0x28, false, 0x3D, 0x28, false, 0x3D, 0x28, false, 0x3E, false })
  if not k then return nil end
  local function target(at) local d = byte(x, b, at) return d and (at + 1 + (d >= 0x80 and d - 0x100 or d)) end
  local first, second, third = target(k + 4), target(k + 7), target(k + 10)
  local out = { other = byte(x, b, k + 12) }
  -- first: ld hl, table / call GetValueByTimeOfDay
  if byte(x, b, first) ~= 0x21 or byte(x, b, first + 3) ~= 0xCD then return nil end
  local tbl = byte(x, b, first + 1) + byte(x, b, first + 2) * 256
  local fn = byte(x, b, first + 4) + byte(x, b, first + 5) * 256
  if byte(x, b, second) ~= 0x3E or byte(x, b, third) ~= 0x3E then return nil end
  out.second, out.third = byte(x, b, second + 1), byte(x, b, third + 1)
  -- the shared store: ld [addr], a
  local st = find(x, b, third + 2, 0x08, { 0xEA, false, false, 0xC9 })
  if not st then return nil end
  out.addr = byte(x, b, st + 1) + byte(x, b, st + 2) * 256
  local tb = tbl < 0x4000 and 0 or b
  out.first = { byte(x, tb, tbl), byte(x, tb, tbl + 1), byte(x, tb, tbl + 2), byte(x, tb, tbl + 3) }
  -- GetValueByTimeOfDay: ldh a, [hHours] / cp w / jr nc / ld a, to / cp b1 / jr c / inc hl / cp b2 / jr c / inc hl / cp b3
  local fb = fn < 0x4000 and 0 or b
  local h = find(x, fb, fn, 0x08, { 0xFE, false, 0x30, false, 0x3E, false, 0xFE, false, 0x38, false, 0x23, 0xFE, false, 0x38, false, 0x23, 0xFE, false })
  if not h then return nil end
  out.hours = { byte(x, fb, h + 1), byte(x, fb, h + 5), byte(x, fb, h + 7), byte(x, fb, h + 12), byte(x, fb, h + 17) }
  for _, v in ipairs(out.first) do if not v then return nil end end
  return out
end

function M.bugContest(x, out)
  if type(out) ~= "table" then return end
  local n = stride(x)
  local listSym = x:symbol("BugContestantPointers")
  if n and n ~= 3 and listSym then
    out.pickStride127 = n
    for _, c in ipairs(out.contestants or {}) do
      local address = x.rom:word(listSym.bank, listSym.address + (c.id - 1) * 2)
      for pick = 0, 2 do
        local base = address + 2 + pick * n
        c.picks[pick + 1] = {
          species = string.format("SPECIES_%03d", x.rom:byte(listSym.bank, base)),
          form = n >= 4 and x.rom:byte(listSym.bank, base + 1) or nil,
          score = x.rom:word(listSym.bank, base + n - 2),
        }
      end
    end
  end
  out.prizes127 = prizes(x)
end

function M.register(T)
  T.readers.plural127 = plural127
end

M._plural127 = plural127

return M
