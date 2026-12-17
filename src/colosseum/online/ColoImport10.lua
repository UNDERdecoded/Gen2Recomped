-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONLINE ROUND 10'S IMPORT PIECE: BATTLE MODE'S COLOSSEUM -> FIELD, FROM CODE.
-- No love.* here; nothing in this file is disc data (instruction shapes are
-- format constants).
--
-- Found this round (start.dol, USA addresses for reference only - the code
-- below finds both places by their instruction shapes):
--   * 0x80069C0C builds Battle Mode's battle: battle row 0x20A / 0x20B /
--     0x20C by the mode (config +0x04), then the BATTLE FIELD (0x8020DF90:
--     the battle row's +0x04 u16):
--         mode 1 with colosseum 6 (the Mt. Battle challenge): by the round
--           (config +0x14): < 30, < 60, < 99, else -> four fields (immediates)
--         otherwise: a u16 TABLE indexed by the colosseum (config +0x0C,
--           asserted < 7): `lwz r0,0xC(r31) ; addi r3,r29,0xC ; slwi r0,r0,1 ;
--           lhzx r0,r3,r0`, r29 = the function's `lis r3,HI ; addi r29,r3,LO`.
--   * the colosseum menu (0x8006FEE4) lists its entries from 8-byte rows
--     (`addi r27,r31,OFF ; li r25,0 ; lhz r4,0(r27) ; mr r3,r30`): +0x00 u16
--     the menu element, +0x04 u32 the entry's NAME (system_tool text), a
--     locked entry shows "?????" instead; `cmpwi r25,N` = the row count;
--     r31 = `lis r3,HI ; addi r31,r3,LO` in the function. The menu's index is
--     the same index the field table takes (+0x0C).
--   (Round 9's 0x8003C7C0 is the P*DA's Snag List page: its ids 43-48 are
--   WINDOW ids, not fields.)
-- Written: colosseum_online10.lua = { version, battleMode = { fields = { u16 ... },
--   names = { name id ... }, count, namesCount, mtBattle = { rounds = { 30, 60, 99 },
--   fields = { ... } } } }
-- cacheVersion is NOT bumped for this file: a cache without it keeps round
-- 7's stage list (ColoStage10 falls back); the next import writes it.

local M = {}
M.PATH = "data/generated/colosseum_online10.lua"
M.VERSION = 1
M.MAX = 16

local floor = math.floor
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function lo16(w) local v = w % 0x10000; if v >= 0x8000 then v = v - 0x10000 end; return v end
local function hi16(w) return floor(w / 0x10000) end

-- `lis r3,HI` then `addi rD,r3,LO` (rD given) within `back` words before o: the address
local function baseBefore(dol, o, rd, back)
  local addiHi = 0x3803 + rd * 0x20 -- addi rD,r3: opcode 14, rD, rA = 3
  for k = 1, back do
    local p = o - 4 * k
    if p < 4 then break end
    local w = u32(dol, p)
    if w and hi16(w) == addiHi then
      local l = u32(dol, p - 4)
      if l and hi16(l) == 0x3C60 then return (l % 0x10000) * 0x10000 + lo16(w) end
    end
  end
  return nil
end

-- the field lookup; returns { base, count, at } (pure, on the DOL's bytes)
function M.findFieldTable(dol, secs)
  for _, s in ipairs(secs) do
    if s.text then
      for o = s.off + 8, s.off + s.size - 12, 4 do
        if u32(dol, o) == 0x387D000C and u32(dol, o + 4) == 0x5400083C and u32(dol, o + 8) == 0x7C03022E
           and u32(dol, o - 4) == 0x801F000C then
          -- the bound: `cmplwi r0,N` a few words before (the assert's test)
          local count
          for k = 2, 10 do
            local w = u32(dol, o - 4 * k)
            if w and hi16(w) == 0x2800 then count = w % 0x10000; break end
          end
          local base = baseBefore(dol, o, 29, 200)
          if base and count and count > 0 and count <= M.MAX then
            return { base = base, count = count, at = s.addr + o - s.off }
          end
        end
      end
    end
  end
  return nil
end

-- the colosseum menu's rows; returns { base, off, count, at }
function M.findMenuRows(dol, secs)
  for _, s in ipairs(secs) do
    if s.text then
      for o = s.off + 4, s.off + s.size - 16, 4 do
        local w = u32(dol, o)
        if w and hi16(w) == 0x3B7F and u32(dol, o + 4) == 0x3B200000 and u32(dol, o + 8) == 0xA09B0000
           and u32(dol, o + 12) == 0x7FC3F378 then
          local count
          for k = 4, 40 do
            local c = u32(dol, o + 4 * k)
            if c and hi16(c) == 0x2C19 then count = c % 0x10000; break end
          end
          local base = baseBefore(dol, o, 31, 64)
          if base and count and count > 0 and count <= M.MAX then
            return { base = base, off = w % 0x10000, count = count, at = s.addr + o - s.off }
          end
        end
      end
    end
  end
  return nil
end

-- the Mt. Battle challenge's round rule: `cmplwi r0,A ; bge ; li r4,F` x3 then `li r4,F`
-- right before the field table's lookup (four fields by the round)
function M.findMtBattle(dol, secs, tableAt)
  local o = tableAt and require("src.colosseum.UiLayout").offsetOf(secs, tableAt)
  if not o then return nil end
  -- the three nearest tests before the lookup (an earlier, similar run sets another value)
  local hits = {}
  for k = 1, 40 do
    local p = o - 4 * k
    local w = u32(dol, p)
    local li = u32(dol, p + 8)
    if w and hi16(w) == 0x2800 and li and hi16(li) == 0x3880 and hi16(u32(dol, p + 4) or 0) == 0x4080 then
      table.insert(hits, 1, p)
      if #hits == 3 then break end
    end
  end
  if #hits ~= 3 then return nil end
  local rounds, fields = {}, {}
  for _, p in ipairs(hits) do
    rounds[#rounds + 1] = u32(dol, p) % 0x10000
    fields[#fields + 1] = u32(dol, p + 8) % 0x10000
  end
  -- the last `li r4,F` after the third test's branch (`b` between)
  local last = u32(dol, hits[3] + 16)
  if not (last and hi16(last) == 0x3880) then return nil end
  fields[4] = last % 0x10000
  return { rounds = rounds, fields = fields }
end

function M.build(dol)
  local doc = { version = M.VERSION, battleMode = { fields = {}, names = {}, count = 0, namesCount = 0 } }
  if type(dol) ~= "string" or #dol < 0x100 then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local bm = doc.battleMode
  local ft = M.findFieldTable(dol, secs)
  if ft then
    local o = UL.offsetOf(secs, ft.base + 0x0C)
    for i = 0, ft.count - 1 do
      local v = o and u16(dol, o + 2 * i)
      if not v then break end
      bm.fields[#bm.fields + 1] = v
    end
    bm.count, bm.fieldsAt = #bm.fields, ft.at
    bm.mtBattle = M.findMtBattle(dol, secs, ft.at)
  end
  local mr = M.findMenuRows(dol, secs)
  if mr then
    local o = UL.offsetOf(secs, mr.base + mr.off)
    for i = 0, mr.count - 1 do
      local id = o and u32(dol, o + 8 * i + 4)
      if not id then break end
      bm.names[#bm.names + 1] = id
    end
    bm.namesCount, bm.menuAt = #bm.names, mr.at
  end
  return doc
end

function M.write(imp, dol)
  local doc = M.build(dol)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.online10Fields = doc.battleMode.count end
  return doc
end

return M
