-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: WHAT A SHINY POKeMON LOOKS LIKE (-- xdrun4), read at import (no love.* here). XD's twin of
-- Colosseum's Shiny1Import; written in the SAME doc shape so battle/Shiny1Look draws it unchanged.
--
-- FROM THE GAME'S CODE (XD start.dol, USA):
--   * the model maker 0x801D28F8 (species, form, shiny) -> 0x801D9510 -> the POKeMON model handler's
--     constructor 0x801D8E20. Its callers (the field / menus' picker 0x80140004 -> 0x8014001C, the battle's
--     0x80205744 ...) pass the shiny test 0x80141C44 (-> 0x8014415C: pid halves xor id halves < 8).
--     With shiny set (0x801D8FD8) it first looks the species up in a SECOND table (0x801D9020 .. 0x801D906C:
--     count = the word at r13 - 0x7908, rows from the lis / addi pair at 0x801D9024 / 0x801D9028: 12-byte rows
--     +0x00 u16 species, +0x04 u32 archive id, +0x08 u32 file) - the species with their own shiny model. DEOXYS
--     (0x19A) uses its own form rows instead (0x801D8FF4: 8-byte rows by form, count r13 - 0x78F8). With a row
--     the handler's +0x5C "own model" flag (r30) is set and nothing is recoloured.
--   * the recolour block of XD's .pkx: the loader 0x801D8370 (the file's u16 +0x1A must be 0x0C) points the
--     handler's +0x80 at the file's +0x70 (0x801D8508): four u32 CHANNEL SOURCES (red, green, blue, alpha; a
--     word outside 0..3 is reset to its own channel, 0x801D8510 .. 0x801D858C) then four COLOUR bytes at +0x80
--     (red, green, blue, alpha in memory order). +0x5E = the sources are not 0,1,2,3 (0x801D85C4); +0x5F = the
--     colour is not 7F7F7F7F (0x801D8600). XD has a fixed header slot where Colosseum's block follows the
--     motion table.
--   * applied once per handler (+0x60) at 0x801D90E4 .. 0x801D9164 for a shiny POKeMON without its own model:
--     the sources (as bytes) -> 0x800F8CF4 (every material, as Colosseum's 0x800E5E34); the colour with its
--     ALPHA BYTE FORCED TO 0xFF (0x801D914C) -> 0x800F8C1C -> 0x800EEEE0 (material +0x0C .. +0x0F) + 0x800EF090
--     (mode bit 1) - Colosseum's 0x800E5BE0 / 0x800DF1E4 exactly.
--   * the send-out's sparkle: 0x8020687C asks 0x80141C44 and, shiny, plays kind-4 event 0x67 (li r4, 0x67 at
--     0x80206890 -> 0x801D0298) - Colosseum's number; XD's kind-4 rows are u16 sequence indexes at 0x8040DDC0
--     into the 8-byte table 0x804100F0 { u32 wzx archive id, u32 file } (FORMATS Round 17).
-- Written: xd_shiny1.lua = { version, models = { [archive] = { s = {r,g,b,a sources}, c = {r,g,b,a bytes} } },
--   rare = { [species] = archive }, deoxys = { [form] = archive }, sparkle = <wzx archive id>, counts }.
-- RECONSTRUCTED (the port, battle/Shiny1Look, as for Colosseum): the TEV arithmetic out = swapped x byte / 0x7F;
-- the alpha factor is kept at 0x7F (unchanged) here because the game forces the byte to 0xFF.
--
-- STATUS (xdcache34): IN CACHE 34 - M.ON by default (env XDSHINY_IMPORT=0 = off). Was a V34 candidate, kit-only; the
-- runtime (src/xd/XdShiny) uses the file when the cache has it and does nothing when it does not.

local M = {}
M.ON = not (os.getenv and os.getenv("XDSHINY_IMPORT") == "0") -- xdcache34: ON from cache 34 (XDSHINY_IMPORT=0 = the cache-33 output)
M.PATH = "data/generated/xd_shiny1.lua"
M.VERSION = 1
M.FILE_TYPE = 0x1E
M.BLOCK = 0x70            -- the file's recolour block (0x801D8508: addi r0, r30, 0x70)
M.VER_AT, M.VER = 0x1A, 0x0C
M.RARE_COUNT_AT = 0x801D9020 -- lwz r0, -0x7908(r13)
M.RARE_TABLE_AT = 0x801D9024 -- lis r3, hi ; addi r3, r3, lo
M.DEOXYS_COUNT_AT = 0x801D8FF4 -- lwz r5, -0x78F8(r13)
M.DEOXYS_TABLE_AT = 0x801D8FF8 -- lis r3, hi ; addi r4, r3, lo
M.SPARKLE_AT = 0x80206890 -- li r4, 0x67
M.KIND4_TABLE = 0x8040DDC0 -- u16 sequence index by event id
M.SEQ_TABLE, M.SEQ_ROW = 0x804100F0, 8

local function u32(s, o)
  local a, b, c, d = string.byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o)
  local a, b = string.byte(s, o + 1, o + 2)
  if not b then return nil end
  return a * 256 + b
end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

-- pure: an XD .pkx file -> { s = {4}, c = {4} } or nil (no block / a neutral one / not this header)
function M.parse(s)
  if type(s) ~= "string" or #s < 0x84 then return nil end
  if (u32(s, 0) or 0) == 0 or u16(s, M.VER_AT) ~= M.VER then return nil end
  local src = {}
  for i = 1, 4 do
    local v = u32(s, M.BLOCK + 4 * (i - 1))
    if v >= 0x80000000 or v >= 4 then v = i - 1 end -- 0x801D8510 ..: signed < 0 or >= 4 -> the channel itself
    src[i] = v
  end
  local col = { string.byte(s, M.BLOCK + 0x10 + 1, M.BLOCK + 0x13 + 1) }
  local swap = not (src[1] == 0 and src[2] == 1 and src[3] == 2 and src[4] == 3)
  local tint = not (col[1] == 0x7F and col[2] == 0x7F and col[3] == 0x7F and col[4] == 0x7F)
  if not (swap or tint) then return nil end
  local out = { s = swap and src or nil }
  if tint then out.c = { col[1], col[2], col[3], 0x7F }; out.a = col[4] end -- a = the disc byte (the game forces 0xFF)
  return out
end

-- per archive (XdImport's loop): the pkx_ archive's block
function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^pkx_") then return end
  imp.xdShiny1 = imp.xdShiny1 or { models = {}, byId = {} }
  if fs.archiveId then imp.xdShiny1.byId[fs.archiveId] = archive end
  local e
  for _, x in ipairs(fs.entries or {}) do if x.fileType == M.FILE_TYPE then e = x; break end end
  if not e then return end
  local ok, s = pcall(fs.read, fs, e)
  local r = ok and M.parse(s)
  if r then imp.xdShiny1.models[archive] = r end
end

-- pure: start.dol -> { rare = { [species] = archive id }, deoxys = { [form] = archive id }, sparkle, sparkleNum }
function M.fromDol(dol)
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local function word(a) local o = UL.offsetOf(secs, a); return o and u32(dol, o) end
  local function half(a) local o = UL.offsetOf(secs, a); return o and u16(dol, o) end
  local r13
  pcall(function() r13 = require("src.colosseum.Round46Import").r13(dol) end)
  local function sdaCount(at) -- lwz rX, d(r13)
    local w = word(at)
    if not (w and r13 and math.floor(w / 0x4000000) == 32 and math.floor(w / 0x10000) % 32 == 13) then return nil end
    return word(r13 + s16(w % 0x10000))
  end
  local function addr(at) -- lis rX, hi ; addi rY, rX, lo
    local w1, w2 = word(at), word(at + 4)
    if not (w1 and w2 and math.floor(w1 / 0x4000000) == 15 and math.floor(w2 / 0x4000000) == 14) then return nil end
    return ((w1 % 0x10000) * 0x10000 + s16(w2 % 0x10000)) % 4294967296
  end
  local out = { rare = {}, deoxys = {} }
  local base, count = addr(M.RARE_TABLE_AT), sdaCount(M.RARE_COUNT_AT)
  if base and count and count > 0 and count < 512 then
    for k = 0, count - 1 do
      local sp, id = half(base + 12 * k), word(base + 12 * k + 4)
      if sp and id and id ~= 0 then out.rare[sp] = id end
    end
  end
  local dbase, dcount = addr(M.DEOXYS_TABLE_AT), sdaCount(M.DEOXYS_COUNT_AT)
  if dbase and dcount and dcount > 0 and dcount < 16 then
    for k = 0, dcount - 1 do
      local id = word(dbase + 8 * k)
      if id and id ~= 0 then out.deoxys[k] = id end
    end
  end
  local ws = word(M.SPARKLE_AT)
  if ws and math.floor(ws / 0x10000) == 0x3880 then
    local n = ws % 0x10000
    out.sparkleNum = n
    local seq = half(M.KIND4_TABLE + 2 * n)
    if seq then out.sparkleSeq = seq; out.sparkle = word(M.SEQ_TABLE + M.SEQ_ROW * seq) end
  end
  return out
end

-- pure: collected models + byId + the dol's tables -> the doc
function M.build(col, d)
  col = col or { models = {}, byId = {} }
  local doc = { version = M.VERSION, models = col.models or {}, rare = {}, deoxys = {}, counts = { models = 0, rare = 0 } }
  for _ in pairs(doc.models) do doc.counts.models = doc.counts.models + 1 end
  if d then
    for sp, id in pairs(d.rare or {}) do
      local a = col.byId and col.byId[id]
      if a then doc.rare[sp] = a; doc.counts.rare = doc.counts.rare + 1 end
    end
    for k, id in pairs(d.deoxys or {}) do
      local a = col.byId and col.byId[id]
      if a then doc.deoxys[k] = a end
    end
    doc.sparkle = d.sparkle
  end
  return doc
end

function M.write(imp, dol)
  local d
  if type(dol) == "string" then
    local okF, r = pcall(M.fromDol, dol)
    if okF then d = r end
  end
  local doc = M.build(imp.xdShiny1, d)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.xdShiny1 = doc.counts.models end
  imp.xdShiny1 = nil
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
