-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SHINY ODDS round 1: WHAT A SHINY POKeMON LOOKS LIKE, read at import (no love.* here).
--
-- FROM THE GAME'S CODE (start.dol, USA):
--   * the model maker 0x801DE190 (species, personality, shiny) - the battle (0x80207C6C) and the
--     summary (0x8010AE2C ..) pass it the result of the shiny test 0x80125390. With shiny set it first
--     looks the species up in a SECOND species table (count: the word at r13 - 0x7B28, rows from the
--     lis / addi pair at 0x801DE268: 12-byte rows, +0x00 u16 species, +0x04 u32 archive id, +0x08 u32
--     file) - the species with a model of their own for the shiny form (the disc's pkx_rare_*
--     archives). Without a row the ordinary model is made and 0x801DCE0C recolours it.
--   * the recolour block of the .pkx (the loader 0x801DD5E8): when the header's word +0x10 is 0 or >= 5
--     (or 4) and the sign bit of +0x14 is set (3: +0x14 non-zero), right after the motion table
--     (count x 0xD0 bytes, 32-byte aligned for +0x10 >= 4) come four u32 CHANNEL SOURCES (red, green,
--     blue, alpha; 0, 1, 2, 3 = unchanged) and one u32 COLOUR whose bytes, low to high, are the red,
--     green, blue, alpha factors (0x7F = unchanged). 0x801DCE0C hands the sources to every material
--     (0x800E5E34 -> 0x800DF208: material +0x10 .. +0x1C, mode bit 2) and the colour (0x800E5BE0 ->
--     0x800DF1E4: material +0x0C .. +0x0F, mode bit 1) - only for a channel set that is not 0,1,2,3
--     and a colour that is not 7F7F7F7F (0x801DDA78 .. 0x801DDB10).
--   * the send-out's sparkle: 0x80208C18 asks 0x80125390 after OUT and, shiny, starts and waits for
--     kind-4 sequence 0x67 (the immediate at 0x80208E58) - its row in the kind-4 table 0x803727C8
--     (0x0C bytes, +0x00 the wzx archive id; FORMATS "Who starts which battle sequence").
-- Written: colosseum_shiny1.lua = { models = { [archive] = { s = { r, g, b, a sources }, c = { r, g,
-- b, a bytes } } }, rare = { [species] = archive }, sparkle = <wzx archive id>, counts }.
-- RECONSTRUCTED (the port, battle/Shiny1Look): how the TEV combines the two (the material code
-- that reads +0x0C / +0x10 was not followed into the TEV setup): out = source-swapped colour x byte
-- / 0x7F.

local M = {}
M.PATH = "data/generated/colosseum_shiny1.lua"
M.VERSION = 1
M.FILE_TYPE = 0x1E
M.MOTION_ROW = 0xD0
M.MAKER_TABLE_AT = 0x801DE268   -- lis r3, hi ; addi r4, r3, lo  (the shiny model table)
M.MAKER_COUNT_AT = 0x801DE264   -- lwz r0, d(r13)               (its row count)
M.SPARKLE_AT = 0x80208E58       -- li r4, 0x67                  (the sparkle's sequence number)
M.KIND4_TABLE, M.KIND4_ROW = 0x803727C8, 0x0C

local function u32(s, o)
  local a, b, c, d = string.byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end
local function align32(n) return math.floor((n + 0x1F) / 0x20) * 0x20 end

-- pure: a .pkx file -> { s = {4}, c = {4} } or nil (no block, or a neutral one)
function M.parse(s)
  if type(s) ~= "string" or #s < 0x40 then return nil end
  local dat, trail, count, ver, h14 = u32(s, 0), u32(s, 4), u32(s, 8), u32(s, 0x10), u32(s, 0x14)
  if not (dat and count and ver and h14) or count > 64 then return nil end
  local flag, r4
  if ver == 1 or ver == 2 then flag, r4 = false, -0x10
  elseif ver == 3 then flag, r4 = h14 ~= 0, -0x0C
  elseif ver == 4 then flag, r4 = h14 >= 0x80000000, -0x0C
  else flag, r4 = h14 >= 0x80000000, 0 end
  if not flag then return nil end
  local head = math.floor((r4 + 0x43) / 0x20) * 0x20
  local o = head + align32(dat)
  if trail and trail > 0 then o = o + align32(trail) end
  local mot = count * M.MOTION_ROW
  if ver >= 4 then mot = align32(mot) end
  o = o + mot
  if o + 0x14 > #s then return nil end
  local src = { u32(s, o), u32(s, o + 4), u32(s, o + 8), u32(s, o + 12) }
  local w = u32(s, o + 16)
  local col = { w % 256, math.floor(w / 256) % 256, math.floor(w / 65536) % 256, math.floor(w / 16777216) % 256 }
  local swap = not (src[1] == 0 and src[2] == 1 and src[3] == 2 and src[4] == 3)
  local tint = not (col[1] == 0x7F and col[2] == 0x7F and col[3] == 0x7F and col[4] == 0x7F)
  for i = 1, 4 do if src[i] > 3 then return nil end end
  if not (swap or tint) then return nil end
  return { s = swap and src or nil, c = tint and col or nil }
end

-- per archive (FieldImport.collect): the pkx_ archive's recolour block
function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^pkx_") then return end
  imp.shiny1 = imp.shiny1 or { models = {}, byId = {} }
  if fs.archiveId then imp.shiny1.byId[fs.archiveId] = archive end
  local e
  for _, x in ipairs(fs.entries or {}) do if x.fileType == M.FILE_TYPE then e = x; break end end
  if not e then return end
  local ok, s = pcall(fs.read, fs, e)
  local r = ok and M.parse(s)
  if r then imp.shiny1.models[archive] = r end
end

-- pure: start.dol -> rare = { [species] = archive id }, sparkle archive id
function M.fromDol(dol)
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local function word(a) local o = UL.offsetOf(secs, a); return o and u32(dol, o) end
  local out = { rare = {} }
  -- the table's address: lis rX, hi ; addi rY, rX, lo
  local w1, w2 = word(M.MAKER_TABLE_AT), word(M.MAKER_TABLE_AT + 4)
  local wc = word(M.MAKER_COUNT_AT)
  local r13
  pcall(function() r13 = require("src.colosseum.Round46Import").r13(dol) end)
  if w1 and w2 and wc and r13 and math.floor(w1 / 0x4000000) == 15 and math.floor(w2 / 0x4000000) == 14
    and math.floor(wc / 0x4000000) == 32 and math.floor(wc / 0x10000) % 32 == 13 then
    local base = ((w1 % 0x10000) * 0x10000 + s16(w2 % 0x10000)) % 4294967296
    local count = word(r13 + s16(wc % 0x10000))
    if count and count > 0 and count < 512 then
      for k = 0, count - 1 do
        local sp, id = word(base + 12 * k), word(base + 12 * k + 4)
        if sp and id then out.rare[math.floor(sp / 65536)] = id end
      end
    end
  end
  -- the sparkle: li r4, n (0x3880xxxx) -> the kind-4 row's archive id
  local ws = word(M.SPARKLE_AT)
  if ws and math.floor(ws / 0x10000) == 0x3880 then
    local n = ws % 0x10000
    out.sparkleNum = n
    out.sparkle = word(M.KIND4_TABLE + M.KIND4_ROW * n)
  end
  return out
end

function M.write(imp)
  local col = imp.shiny1 or { models = {}, byId = {} }
  local doc = { version = M.VERSION, models = col.models, rare = {}, counts = { models = 0, rare = 0 } }
  for _ in pairs(col.models) do doc.counts.models = doc.counts.models + 1 end
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if okD and type(dol) == "string" then
    local okF, d = pcall(M.fromDol, dol)
    if okF and d then
      for sp, id in pairs(d.rare) do
        local a = col.byId[id]
        if a then doc.rare[sp] = a; doc.counts.rare = doc.counts.rare + 1 end
      end
      doc.sparkle = d.sparkle
    end
  end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.shiny1 = doc.counts.models end
  imp.shiny1 = nil
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
