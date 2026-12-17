-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FRONT ROUND 9's IMPORT PIECE (Front1Import v10: doc.battleMode9). Read from
-- the player's disc at import time; the addresses are where the USA start.dol
-- keeps them (format constants), never the data:
--   * ELEMENT ANIMATIONS of the Battle Mode pages (0x80070D84, called by every
--     page window's per-frame callback): the (open, close) animation pair per
--     kind at 0x80267EA8 + 4 kind (kinds 0..11), and the windows' own lists of
--     (u16 element, u32 kind) rows that override the kind by position.
--   * CHECK RULES (window 0xC0, callback 0x8006F720): the (u16 element, u32
--     message) rows at 0x80267EA8 + 0x3DC (26 rows: the row labels and value
--     words), and the three rule bytes BattleMode6Import does not keep: rule
--     row + 0x0E (two or more may sleep), + 0x0F (two or more may freeze),
--     + 0x10 (SKILL SWAP allowed).
--   * POKe COUPONS a won challenge earns (0x8025D164): the base (r2 - 0x5048)
--     and the per-member factor (r2 - 0x5044), Mt. Battle's table by tens of
--     wins (0x8039A664, 11 floats) and the colosseums' (0x8039A648, 7 floats).
--   * OPTIONS' help line per row (0x80020EA4: 0x802E4EF0 + 4 row, three u32 message ids).
--   * THE MARTS' FLOW byte (pocket_menu's REL: the mart table's word + 1, read
--     by 0x8002D91C): 0 BUY / SELL mart, 1 buy only, 2 and up the coupon
--     exchange (EXCHANGE / PRIZE LIST / INFO / EXIT, window 0x83).

local M = {}

M.VERSION = 1
local R2 = 0x804836A0
M.DOL = {
  kinds = 0x80267EA8, kindsN = 12,
  lists = { [0xD6] = { 0x8026860C, 8 }, [0xC1] = { 0x80268414, 2 }, [0xC0] = { 0x80268378, 2 },
    [0xBF] = { 0x802681B4, 16 }, [0xB3] = { 0x80268184, 6 }, [0xAE] = { 0x80268120, 11 }, [0xAC] = { 0x80267FE8, 17 } },
  ruleLabels = 0x80267EA8 + 0x3DC, ruleLabelsN = 26,
  rules = 0x80268940, rulesN = 3, ruleSize = 0x54,
  couponBase = R2 - 0x5048, couponFactor = R2 - 0x5044,
  couponMt = 0x8039A664, couponMtN = 11, couponColo = 0x8039A648, couponColoN = 7,
  optionsHelp = 0x802E4EF0, optionsHelpN = 3, -- OPTIONS' help line per row (0x80020EA4)
}

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end

local function offset(dol, addr)
  for i = 0, 17 do
    local fo, ad, sz = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if fo and ad and sz and sz > 0 and addr >= ad and addr < ad + sz then return fo + addr - ad end
  end
  return nil
end

-- the marts' flow bytes from pocket_menu's REL (nil when the table is not found)
function M.martFlows(rel)
  if type(rel) ~= "string" then return nil end
  local ok, marts, info = pcall(require("src.colosseum.ColosseumItems").findMarts, rel)
  if not (ok and marts and info and info.table) then return nil end
  local out = {}
  for k in pairs(marts) do
    local b = rel:byte(info.table + 4 * k + 2)
    if b then out[k] = b end
  end
  return out
end

function M.read(dol, pocketRel)
  local out = { version = M.VERSION }
  if type(dol) == "string" and #dol > 0x100 then
    local D = M.DOL
    out.kinds = {}
    local ko = offset(dol, D.kinds)
    if ko then for k = 0, D.kindsN - 1 do out.kinds[k] = { u16(dol, ko + 4 * k), u16(dol, ko + 4 * k + 2) } end end
    out.lists = {}
    for win, l in pairs(D.lists) do
      local o = offset(dol, l[1])
      if o then
        local t = {}
        for r = 0, l[2] - 1 do
          local el, kind = u16(dol, o + 8 * r), u32(dol, o + 8 * r + 4)
          if el and kind and kind < D.kindsN then t[el] = kind end
        end
        out.lists[win] = t
      end
    end
    out.ruleLabels = {}
    local lo = offset(dol, D.ruleLabels)
    if lo then for r = 0, D.ruleLabelsN - 1 do out.ruleLabels[r + 1] = { u16(dol, lo + 8 * r), u32(dol, lo + 8 * r + 4) } end end
    out.rulesExtra = {}
    local ro = offset(dol, D.rules)
    if ro then
      for k = 0, D.rulesN - 1 do
        local o = ro + k * D.ruleSize
        out.rulesExtra[k] = { sleep = dol:byte(o + 0x0E + 1) ~= 0, freeze = dol:byte(o + 0x0F + 1) ~= 0, skillSwap = dol:byte(o + 0x10 + 1) ~= 0 }
      end
    end
    local bo, fo = offset(dol, D.couponBase), offset(dol, D.couponFactor)
    out.coupon = { base = bo and f32(dol, bo) or nil, factor = fo and f32(dol, fo) or nil, mt = {}, colo = {} }
    local mo, co = offset(dol, D.couponMt), offset(dol, D.couponColo)
    if mo then for k = 0, D.couponMtN - 1 do out.coupon.mt[k] = f32(dol, mo + 4 * k) end end
    if co then for k = 0, D.couponColoN - 1 do out.coupon.colo[k] = f32(dol, co + 4 * k) end end
    out.optionsHelp = {}
    local ho = offset(dol, D.optionsHelp)
    if ho then for k = 0, D.optionsHelpN - 1 do out.optionsHelp[k] = u32(dol, ho + 4 * k) end end
  end
  local okF, fl = pcall(M.martFlows, pocketRel)
  out.martFlow = okF and fl or nil
  return out
end

return M
