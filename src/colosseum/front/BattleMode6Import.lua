-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FRONT ROUND 6 TABLES, read at import time by Front1Import (v7) into
-- colosseum_front1.lua's `battleMode6`. No love.* here; the addresses are
-- where the USA game keeps them (format constants), the values are the
-- player's disc's (FORMATS "Front end round 6"):
--
--   * RULES (0x80268940, 0x54-byte rows, getter 0x80077E50: rows 0..2; the
--     Battle Mode save's own rows otherwise): +0 i16 lowest level, +2 i16
--     highest level, +4 i16 the level-sum cap, +6 i16 the fewest members,
--     +8 u32 the item mode (0 any, 1 none, 2 the banned list), +0x0C u8
--     identical species allowed, +0x0D u8 identical items allowed, +0x18..
--     one byte per ITEMS row (non-zero = banned in item mode 2).
--   * ITEMS (0x802EE458, u16, the count is the sdata word r13 - 0x7EF8): the
--     item list the rules' banned bytes index.
--   * MESSAGES: the per-POKeMON checks' (0x80076398 k = 0..5) at 0x80268940 +
--     0xFC (six u16); the member rules' (level / level / item) at r2 - 0x75D0
--     (three u16); the team rules' (level sum / species / items / members) at
--     r2 - 0x75C8 (four u16).
--   * NOW_MUSIC (0x80267C18, three u32): BATTLE NOW's battle music rows, taken
--     in turn by a counter (0x80069C0C).
--   * MEMO_LISTS (0x802E52C8 + 0x24C, four pointers to zero-ended u32 lists of
--     message ids): the Strategy Memo search's Name / Color / Type / Order values
--     (0x8003F464 draws them; the Name / Color / Order lists start with Nonuse).
--   * TYPE_PICS (the type table 0x8035B500, 0x2C-byte rows, +0x02 u16): the
--     sprite row of each type's picture (0x8010C46C; the summary's type boxes
--     0x8009567C and the moves page's 0x80094650 draw it with 0x801040F0).
--   * SPECIES (common_rel's 0x11C-byte species rows, found as ColosseumParty
--     finds them: the name-id column is row + 0x18): +0x0A u16 the height
--     (feet x 100 + inches), +0x0C u16 the weight (pounds x 10), +0x10C u8
--     the body colour (1 Red .. 10 Pink, 0x8011E1D4) - the Strategy Memo's
--     Size tab and its Search (0x8003D4C8).

local M = {}

M.VERSION = 1
local R13, R2 = 0x80480820, 0x804836A0
M.DOL = {
  rules = 0x80268940, rulesN = 3, ruleSize = 0x54,
  items = 0x802EE458, itemCount = R13 - 0x7EF8,
  monMsgs = 0x80268940 + 0xFC, monMsgsN = 6,
  memberMsgs = R2 - 0x75D0, memberMsgsN = 3,
  teamMsgs = R2 - 0x75C8, teamMsgsN = 4,
  nowMusic = 0x80267C18, nowMusicN = 3,
  memoLists = 0x802E52C8 + 0x24C, memoListsN = 4,
  typeTable = 0x8035B500, typeRow = 0x2C, typePic = 0x02, types = 18,
}
M.SPECIES = { fromName = -0x18, height = 0x0A, weight = 0x0C, color = 0x10C, max = 412 }

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function i16(s, o) local v = u16(s, o); if v and v >= 0x8000 then v = v - 0x10000 end; return v end

local function offset(dol, addr)
  for i = 0, 17 do
    local fo, ad, sz = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if fo and ad and sz and sz > 0 and addr >= ad and addr < ad + sz then return fo + addr - ad end
  end
  return nil
end

local function u16list(dol, addr, n)
  local o, out = offset(dol, addr), {}
  if o then for k = 0, n - 1 do out[k] = u16(dol, o + k * 2) end end
  return out
end

-- the species rows' Size / Search fields from common_rel
function M.species(rel)
  if type(rel) ~= "string" then return nil end
  local P = require("src.colosseum.ColosseumParty")
  local first, stride, run = P.longestRun(rel, 0x100, 0x200)
  if not first or not run or run < 100 or stride ~= 0x11C then return nil end
  local S, out = M.SPECIES, {}
  for idx = 1, S.max do
    local row = first + (idx - 1) * stride + S.fromName
    if row < 0 or row + stride > #rel then break end
    out[idx] = { h = u16(rel, row + S.height), w = u16(rel, row + S.weight), c = rel:byte(row + S.color + 1) }
  end
  return out
end

function M.read(dol, rel)
  local out = { version = M.VERSION }
  if type(dol) == "string" and #dol > 0x100 then
    local D = M.DOL
    local co = offset(dol, D.itemCount)
    local n = co and u32(dol, co) or 0
    if n > 0x200 then n = 0 end
    out.items = u16list(dol, D.items, n)
    out.itemCount = n
    out.rules = {}
    local ro = offset(dol, D.rules)
    if ro then
      for k = 0, D.rulesN - 1 do
        local o = ro + k * D.ruleSize
        local ban = {}
        for j = 0, math.min(n, D.ruleSize - 0x18) - 1 do if dol:byte(o + 0x18 + j + 1) ~= 0 then ban[j] = true end end
        out.rules[k] = { minLv = i16(dol, o), maxLv = i16(dol, o + 2), sumMax = i16(dol, o + 4), minCount = i16(dol, o + 6),
          itemMode = u32(dol, o + 8), speciesOk = dol:byte(o + 0x0C + 1) ~= 0, itemOk = dol:byte(o + 0x0D + 1) ~= 0, ban = ban }
      end
    end
    out.monMsgs = u16list(dol, D.monMsgs, D.monMsgsN)
    out.memberMsgs = u16list(dol, D.memberMsgs, D.memberMsgsN)
    out.teamMsgs = u16list(dol, D.teamMsgs, D.teamMsgsN)
    out.memoLists = {}
    local lo = offset(dol, D.memoLists)
    if lo then
      for k = 0, D.memoListsN - 1 do
        local p = offset(dol, u32(dol, lo + k * 4) or 0)
        local t = {}
        if p then for j = 0, 40 do local v = u32(dol, p + j * 4); if not v or v == 0 or v >= 0x10000 then break end; t[#t + 1] = v end end
        out.memoLists[k + 1] = t
      end
    end
    out.typePics = {}
    local to = offset(dol, D.typeTable)
    if to then for t = 0, D.types - 1 do out.typePics[t] = u16(dol, to + t * D.typeRow + D.typePic) end end
    out.nowMusic = {}
    local mo = offset(dol, D.nowMusic)
    if mo then for k = 0, D.nowMusicN - 1 do out.nowMusic[k] = u32(dol, mo + k * 4) end end
  end
  local okS, sp = pcall(M.species, rel)
  out.species = okS and sp or nil
  return out
end

return M
