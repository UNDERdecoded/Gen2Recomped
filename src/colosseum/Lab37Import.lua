-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 37'S IMPORT PIECE (cacheVersion 37): what the SHADOW POKEMON LAB's
-- DNA samples and DNA lock read from start.dol (field/Lab37 runs them).
-- No love.* here. Nothing in the repo: the numbers are read from the
-- player's start.dol at import into the cache.
--
--   * NATIVE 205 (0x801C8834) maps a DNA SAMPLE item (0x200 .. 0x211) to a
--     POKeMON through a jump table (lis / addi r3 = the table; each case is
--     `li r31, species`); native 204 (0x801C8688) has the same cases three
--     times. Read here from the code itself: the table address from the
--     lis / addi pair, every case's `li` immediate.
--   * 0x800884BC's 3 x 3 table (0x8026F488, nine u16 POKeMON): the lock's
--     grid, row by row (the lock screen 0x80087C64 reads the same table).

local M = {}
M.PATH = "data/generated/colosseum_lab37.lua"
M.VERSION = 1
M.NATIVE205 = 0x801C8834
M.GRID = 0x8026F488
M.ITEM0, M.ITEMS = 0x200, 0x12

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

-- PPC fields (pure)
local function op(w) return math.floor(w / 0x4000000) end
local function rD(w) return math.floor(w / 0x200000) % 32 end
local function rA(w) return math.floor(w / 0x10000) % 32 end
M.op, M.rD, M.rA = op, rD, rA

-- the jump table a switch loads: the first `lis rX, hi` + `addi rX, rX, lo` pair in n words from `fn`
-- (offsetOf maps an address to a file offset). Returns the table address or nil.
function M.switchTable(dol, offsetOf, fn, n)
  local hi, reg
  for k = 0, (n or 40) - 1 do
    local o = offsetOf(fn + 4 * k)
    local w = o and u32(dol, o)
    if not w then return nil end
    if op(w) == 15 and rA(w) == 0 then hi, reg = s16(w % 0x10000), rD(w)
    elseif hi and op(w) == 14 and rA(w) == reg and rD(w) == reg then
      return (hi * 0x10000 + s16(w % 0x10000)) % 0x100000000
    end
  end
  return nil
end

-- the immediate of the first `li rX, imm` (addi rX, 0, imm) at a case address (within 3 words)
function M.caseValue(dol, offsetOf, a)
  for k = 0, 2 do
    local o = offsetOf(a + 4 * k)
    local w = o and u32(dol, o)
    if w and op(w) == 14 and rA(w) == 0 then return s16(w % 0x10000) end
  end
  return nil
end

-- item -> POKeMON (the keys: item numbers 0x200 ..) and the 3 x 3 grid, from the DOL bytes
function M.read(dol)
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local function off(a) return UL.offsetOf(secs, a) end
  local t = M.switchTable(dol, off, M.NATIVE205, 40)
  if not t then return nil, "native 205's table not found" end
  local items = {}
  for i = 0, M.ITEMS - 1 do
    local o = off(t + 4 * i)
    local target = o and u32(dol, o)
    local v = target and M.caseValue(dol, off, target)
    if v then items[M.ITEM0 + i] = v end
  end
  local grid = {}
  for i = 0, 8 do
    local o = off(M.GRID + 2 * i)
    grid[i + 1] = o and u16(dol, o) or 0
  end
  -- a sanity check: every grid POKeMON is one of the samples'
  local seen = {}
  for _, v in pairs(items) do seen[v] = true end
  local okGrid = true
  for _, v in ipairs(grid) do if not seen[v] then okGrid = false end end
  return { version = M.VERSION, items = items, grid = grid, gridOk = okGrid, table205 = t }
end

function M.write(imp)
  local dol = imp.disc and imp.disc:readDol()
  local d = { version = M.VERSION, items = {}, grid = {} }
  if type(dol) == "string" then
    local ok, r = pcall(M.read, dol)
    if ok and r then d = r end
  end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  local n = 0
  for _ in pairs(d.items or {}) do n = n + 1 end
  imp.stats.lab37Items, imp.stats.lab37Grid = n, #(d.grid or {})
end

return M
