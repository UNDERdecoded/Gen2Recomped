-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-12 (-- xdcut12): THE MT. BATTLE MEW TUTOR's tables (D2_pc_1F talk_108_gyma_m0, natives
-- 40.77 / 40.78 in XdCut14). Read from start.dol at import into data/generated/xd_mew12.lua.
-- xdre42: IN CACHE 42 (hook on by default; XDCUT12MEW=0 = off). Was a NEXT CACHE candidate (XDCUT12MEW=1);
-- a kit may write the file itself (tools) to test the run side before the bump.
-- FROM CODE (start.dol USA):
--   * 0x8041CAF4: six result-category pointers (0x802A4D68) -> 12-byte rows { u16 a, u16 tier, u16 move x4 }, a = 0
--     ends a list. A move with bit 0x8000 is a GROUP placeholder resolved by 0x802A4BF4 / 0x802A4A74.
--   * 0x8041C780: the group list, words { u16 move, u16 flags }, move 0 ends it (sorted by flags >> 8).
--   (the written tables are 1-based: category c = cats[c + 1], text index i = text[i + 1])
--   * 0x8041CB10: the quiz's text ids (35 words: Q1 answers 0..2, Q2 3..6, Q3 7..10, Q4 questions 11..13, Q5
--     questions 14..18, Q4 answer pairs 19..24, Q5 answer pairs 25..34).
--   * 0x802FBAC8: the five "next question" lines (Q2 / Q3 / Q4 open with one at random).

local M = { ON = os.getenv("XDCUT12MEW") ~= "0" } -- xdre42 (cache 42): hook ON by default (XDCUT12MEW=0 = off); was == "1"
M.PATH = "data/generated/xd_mew12.lua"
M.CAT, M.GRP, M.TEXT, M.INTRO = 0x8041CAF4, 0x8041C780, 0x8041CB10, 0x802FBAC8
M.NTEXT, M.NINTRO, M.NCAT = 35, 5, 6

local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function M.dolAt(dol, addr)
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and addr >= a and addr < a + size then return off + addr - a end
  end
  return nil
end

-- (pure on a DOL string) the tables, or nil + why
function M.fromDol(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil, "no start.dol" end
  local function w(a) local o = M.dolAt(dol, a); return o and u32(dol, o) end
  local function h(a) local o = M.dolAt(dol, a); return o and u16(dol, o) end
  local out = { version = 1, cats = {}, grp = {}, text = {}, intro = {} }
  for c = 0, M.NCAT - 1 do
    local p = w(M.CAT + 4 * c)
    if not p then return nil, "category pointer " .. c end
    local rows = {}
    while #rows < 64 do
      local a = h(p)
      if not a or a == 0 then break end
      rows[#rows + 1] = { a = a, tier = h(p + 2), h(p + 4), h(p + 6), h(p + 8), h(p + 10) }
      p = p + 12
    end
    out.cats[c + 1] = rows -- 1-based: category c = cats[c + 1]
  end
  local a = M.GRP
  while #out.grp < 256 do
    local v = w(a)
    if not v or math.floor(v / 65536) == 0 then break end
    out.grp[#out.grp + 1] = { math.floor(v / 65536), v % 65536 }
    a = a + 4
  end
  for i = 0, M.NTEXT - 1 do out.text[i + 1] = w(M.TEXT + 4 * i) end -- 1-based: the game's index i = text[i + 1]
  for i = 0, M.NINTRO - 1 do out.intro[i + 1] = w(M.INTRO + 4 * i) end
  if #out.grp == 0 or #out.cats[1] == 0 then return nil, "empty tables" end
  return out
end

function M.finish(imp, dol)
  local t, why = M.fromDol(dol)
  if not t then imp.log[#imp.log + 1] = "xdcut12 mew import: " .. tostring(why); return nil end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(t) .. "\n")
  return t
end

-- the run side (nil before the bump unless a kit wrote the file)
function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and type(v.cats) == "table" and type(v.grp) == "table" and v or nil
end

return M
