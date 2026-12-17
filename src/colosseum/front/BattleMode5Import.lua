-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE'S TABLES FROM start.dol (front round 5), read at import time by
-- Front1Import (v6) into colosseum_front1.lua's `battleMode5`. No love.* here;
-- the addresses are where the USA game keeps them (format constants), the
-- values are the player's disc's:
--
--   * TRAINERS (0x802EE618, u16 rows, the count is the sdata word r13 - 0x7EE8):
--     the Battle Mode opponents by index (0x80069C0C): a colosseum challenge's
--     round r of colosseum c in style s (0 single / 1 double) is row
--     c * 16 + s * 8 + r (r < 8); Mt. Battle's round r is 0x60 + s * 100 + r;
--     BATTLE NOW draws two rows 0x60 + s * 100 + (b - 1) with b from NOW_PICK.
--   * NOW_PICK (0x80267C54, 64 bytes = 0x80267C18 + 0x3C): [s * 32 + k * 8 + (rand & 7)]
--     by style s and the difficulty k of window 0xBC (0 Ultimate .. 3 Easy).
--   * NOW_NAMES (sdata2 r2 - 0x7678, three u16 message ids): the name the
--     player's random team carries (one of three, rand % 3).
--   * COLO_ROWS (0x80267EA8 + 0x1C8, ten 8-byte rows: u16 element, u32 message)
--     window 0xAE's labels (0x8006FEE4): six colosseums, "Check rules", Exit,
--     the two style labels; COLO_PICS (+0x218, six u32): each colosseum's
--     preview sprite; a locked colosseum shows message LOCKED / sprite NO_PIC
--     (immediates in 0x8006FEE4, kept in BattleMode5).
--   * DIFF_ROWS (0x8026864C, five 8-byte rows: u16 element, u32 message):
--     window 0xBC's labels (0x8006D98C).
--   * HELP (0x80267EA8 + 0x28 .. + 0xC0, u32 words): the help line lists of the
--     pages (0x800704AC's jump table 0x802EE0F0 picks a list per page; the
--     cursor indexes it). BattleMode5 keeps each page's offset.

local M = {}

M.VERSION = 1
M.DOL = {
  trainers = 0x802EE618, trainerCount = 0x80480820 - 0x7EE8,
  nowPick = 0x80267C54, nowPickN = 64,
  nowNames = 0x804836A0 - 0x7678, nowNamesN = 3,
  coloRows = 0x80267EA8 + 0x1C8, coloRowsN = 10,
  coloPics = 0x80267EA8 + 0x218, coloPicsN = 6,
  diffRows = 0x8026864C, diffRowsN = 5,
  help = 0x80267EA8 + 0x28, helpN = (0xC0 - 0x28) / 4,
  -- the window system's box fill (element callback 0x80105634, its first case): a quad whose top edge takes the
  -- colour at r2 - 0x68B0 and the bottom edge r2 - 0x68AC (RGBA), alpha x the element's - the YES / NO window's
  -- inner box (elements 130 / 131) and other menus' plain boxes
  boxFill = 0x804836A0 - 0x68B0,
}

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end

-- address -> file offset (the DOL's section table)
local function offset(dol, addr)
  for i = 0, 17 do
    local fo, ad, sz = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if fo and ad and sz and sz > 0 and addr >= ad and addr < ad + sz then return fo + addr - ad end
  end
  return nil
end
M.offset = offset

-- read(dol) -> the table (nil without a DOL)
function M.read(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil end
  local D = M.DOL
  local out = { version = M.VERSION, trainers = {}, nowPick = {}, nowNames = {}, coloRows = {}, coloPics = {}, diffRows = {}, help = {} }
  local co = offset(dol, D.trainerCount)
  local n = co and u32(dol, co) or 0
  if n > 0x400 then n = 0 end
  local o = offset(dol, D.trainers)
  if o then for k = 0, n - 1 do out.trainers[k] = u16(dol, o + k * 2) end end
  out.trainerCount = n
  o = offset(dol, D.nowPick)
  if o then for k = 0, D.nowPickN - 1 do out.nowPick[k] = dol:byte(o + k + 1) end end
  o = offset(dol, D.nowNames)
  if o then for k = 0, D.nowNamesN - 1 do out.nowNames[k] = u16(dol, o + k * 2) end end
  o = offset(dol, D.coloRows)
  if o then for k = 0, D.coloRowsN - 1 do out.coloRows[k] = { el = u16(dol, o + k * 8), msg = u32(dol, o + k * 8 + 4) } end end
  o = offset(dol, D.coloPics)
  if o then for k = 0, D.coloPicsN - 1 do out.coloPics[k] = u32(dol, o + k * 4) end end
  o = offset(dol, D.diffRows)
  if o then for k = 0, D.diffRowsN - 1 do out.diffRows[k] = { el = u16(dol, o + k * 8), msg = u32(dol, o + k * 8 + 4) } end end
  o = offset(dol, D.boxFill)
  if o then out.boxFill = { u32(dol, o), u32(dol, o + 4) } end
  o = offset(dol, D.help)
  if o then for k = 0, D.helpN - 1 do out.help[0x28 + k * 4] = u32(dol, o + k * 4) end end
  return out
end

return M
