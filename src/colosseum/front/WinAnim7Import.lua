-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FRONT ROUND 7 TABLES (the windows' open / close animations), read at import
-- time by Front1Import (v8) into colosseum_front1.lua's `winAnim7`. No love.*
-- here; the addresses are where the USA game keeps them (format constants),
-- the values are the player's disc's (FORMATS "Front end round 7"):
--
--   * SPRITE ANIMATIONS: a sprite row's word at the getter's address
--     (0x8005D858 returns base + 24 i; the window code reads the u16 there)
--     & 0xFFF is an animation id; 0x80104A94 (an element's object, made when
--     its window opens in 0x80104E80) starts it on the element (0x80108518).
--     The count is the sdata word r13 - 0x7F18.
--   * BAR ELEMENTS (Battle Mode's bar window 0xBE, callback 0x80070318): 16
--     rows of 8 bytes at 0x80267F68 (+0 u16 element, +4 u32 kind); per kind
--     a u16 pair (open, close) at 0x80267EA8 + 4 kind. Window 0xBC (callback
--     0x8006D98C) takes kind 3 (6 with its argument 0 set) for every element.
--   * CURSOR OFFSETS (v2): the sprite row's +5 / +6 (signed bytes): where
--     0x80104CA0 puts a chosen element's cursor object (its second sprite)
--     relative to the element; the object's size is the sprite's own w / h.

local M = {}

M.VERSION = 2
local R13 = 0x80480820
M.DOL = {
  sprites = 0x802E7CE8, spriteSize = 24, spriteCount = R13 - 0x7F18,
  bar = 0x80267F68, barRows = 16, kinds = 0x80267EA8, kindsN = 8,
}

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end

local function offset(dol, addr)
  for i = 0, 17 do
    local fo, ad, sz = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if fo and ad and sz and sz > 0 and addr >= ad and addr < ad + sz then return fo + addr - ad end
  end
  return nil
end
M.offset = offset

function M.read(dol)
  local out = { version = M.VERSION, sprite = {}, bar = {}, kinds = {}, cursor = {} }
  if type(dol) ~= "string" or #dol < 0x100 then return out end
  local D = M.DOL
  local co = offset(dol, D.spriteCount)
  local n = co and u32(dol, co) or 0
  if n > 4096 then n = 0 end
  local so = offset(dol, D.sprites)
  local count = 0
  if so then
    for i = 0, n - 1 do
      local v = u16(dol, so + i * D.spriteSize)
      local a = v and v % 0x1000 or 0
      if a ~= 0 then out.sprite[i] = a; count = count + 1 end
      local dx, dy = dol:byte(so + i * D.spriteSize + 6), dol:byte(so + i * D.spriteSize + 7)
      if dx and dy and (dx ~= 0 or dy ~= 0) then out.cursor[i] = { dx >= 128 and dx - 256 or dx, dy >= 128 and dy - 256 or dy } end
    end
  end
  out.spriteAnims = count
  local ko = offset(dol, D.kinds)
  if ko then
    for k = 0, D.kindsN - 1 do
      local o, c = u16(dol, ko + 4 * k), u16(dol, ko + 4 * k + 2)
      out.kinds[k] = { o, c }
    end
  end
  local bo = offset(dol, D.bar)
  if bo then
    for r = 0, D.barRows - 1 do
      local el, kind = u16(dol, bo + 8 * r), u32(dol, bo + 8 * r + 4)
      if el and kind and kind < D.kindsN then out.bar[#out.bar + 1] = { el, kind } end
    end
  end
  return out
end

return M
