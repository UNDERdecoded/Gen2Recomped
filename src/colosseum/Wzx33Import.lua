-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 33'S IMPORT PIECE (cacheVersion 32): battle moves' effects.
-- No love.* here. From the player's disc at import time (FORMATS ".wzx"):
--   * THE MOVE -> SEQUENCE TABLE (start.dol; found by the code that reads it,
--     0x801DDC10: `mulli r7, r6, 0x1C` with the table's address from a lis /
--     addi pair and its count from an r13 slot): 0x1C-byte rows by move id,
--     +0x00 the key (2000 + the move: the move row's own field), then three
--     8-byte pairs (u32 archive id, u32 file = entry << 16 | 0x20 << 8) for
--     the kinds 1 / 2 / 3 (1 = the attack sequence, 2 = the damage sequence;
--     kind 3 is empty on the rows looked at).
--   * TYPE-3 RECORDS (the particle banks, 0x801DCAA0): body +0x00 / +0x04
--     two words, +0x08 the bank size, +0x0C mode (3: a 0x14 head, else
--     0x10); the bank follows (the parser shares an earlier record's bank
--     when its run-time record's +0x18 is set: how that maps to the file's
--     header is **unverified**; every bank seen is inline). The bank is a
--     "GPT1" block: +0x04
--     the particle part's offset (0x20), +0x08 the texture part's offset,
--     +0x0C the size of both, +0x10 the bank size (structure as observed;
--     the bank's loader 0x800F9418 is **not traced**). The texture part:
--     u32 group count, u32 offsets (from the part); a group: u32 image count,
--     u32 GX format, u32 palette format, u32 width, u32 height, u32 -, then
--     the images' offsets (from the group).
-- Written: colosseum_wzx33.lua = { moves = { [move] = { key, attack = {a, f},
--   damage = {a, f} } }, banks = { [archive] = { { id, keys, times, t0, t1,
--   share, groups = { { w, h, fmt, frames = { file, ... } } } } } }, counts }
-- and each image as data/generated/colosseum_wzx33/<archive>_<rec>_<g>_<i>.crgb.

local M = {}

M.PATH = "data/generated/colosseum_wzx33.lua"
M.DIR = "data/generated/colosseum_wzx33/"
M.VERSION = 1
M.ROW, M.TYPE_BANK = 0x1C, 3
M.MAX_GROUPS, M.MAX_IMAGES, M.MAX_SIDE = 16, 24, 256
-- the moves whose banks are imported (the rest keep their table rows only): the six move families round 32
-- looked at and the moves of the party played in round 33
M.MOVES = { 52, 94, 93, 60, 84, 44, 75, 129, 216, 34, 241, 235, 185 }

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

-- ---- the move -> sequence table (pure: tests feed invented bytes) -------------------------------
-- dol: start.dol; secs / r13: UiLayout.sections / findR13; returns { base, count } or nil
function M.findTable(dol, secs, r13)
  local UL = require("src.colosseum.UiLayout")
  for _, s in ipairs(secs) do
    if s.text then
      for o = s.off, s.off + s.size - 4, 4 do
        if u32(dol, o) == 0x1CE6001C then -- mulli r7, r6, 0x1C
          local count, base
          for k = 1, 6 do -- lwz rX, d(r13) before it: the count
            local w = u32(dol, o - 4 * k)
            if w and floor(w / 0x4000000) == 32 and floor(w / 0x10000) % 32 == 13 then count = r13 + s16(w % 0x10000); break end
          end
          local hi
          for k = 1, 6 do -- lis r3, hi / addi r0, r3, lo after it
            local w = u32(dol, o + 4 * k)
            if w and floor(w / 0x10000) == 0x3C60 then hi = w % 0x10000 end
            if w and hi and floor(w / 0x10000) == 0x3803 then base = hi * 0x10000 + s16(w % 0x10000); break end
          end
          if count and base then
            local oc = UL.offsetOf(secs, count)
            local n = oc and u32(dol, oc)
            local ob = UL.offsetOf(secs, base)
            if n and ob and n > 0 and n < 2000 then return { base = base, off = ob, count = n } end
          end
        end
      end
    end
  end
end

function M.readTable(dol, t)
  local moves = {}
  for m = 1, t.count - 1 do
    local o = t.off + m * M.ROW
    local key = u32(dol, o)
    if key and key ~= 0 then
      local r = { key = key }
      local a1, f1, a2, f2 = u32(dol, o + 4), u32(dol, o + 8), u32(dol, o + 12), u32(dol, o + 16)
      if a1 and a1 ~= 0 then r.attack = { a1, f1 } end
      if a2 and a2 ~= 0 then r.damage = { a2, f2 } end
      local a3 = u32(dol, o + 20)
      if a3 and a3 ~= 0 then r.third = { a3, u32(dol, o + 24) } end
      moves[m] = r
    end
  end
  return moves
end

-- ---- GPT1 banks (pure) ---------------------------------------------------------------------------
-- the texture part of a bank at o (the bank's bytes in s): { { w, h, fmt, tlutFmt, images = { off } } }
function M.textureGroups(s, o)
  if s:sub(o + 1, o + 4) ~= "GPT1" then return nil, "not GPT1" end
  local texAt = u32(s, o + 8)
  if not texAt then return nil, "short" end
  local t = o + texAt
  local n = u32(s, t)
  if not n or n < 1 or n > M.MAX_GROUPS then return nil, "groups" end
  local out = {}
  for g = 0, n - 1 do
    local go = t + (u32(s, t + 4 + g * 4) or 0)
    local cnt, fmt, tfmt, w, h = u32(s, go), u32(s, go + 4), u32(s, go + 8), u32(s, go + 12), u32(s, go + 16)
    if not h or cnt < 1 or cnt > M.MAX_IMAGES or w < 1 or h < 1 or w > M.MAX_SIDE or h > M.MAX_SIDE then return nil, "group " .. g end
    local grp = { w = w, h = h, fmt = fmt, tlutFmt = tfmt, images = {} }
    for i = 0, cnt - 1 do grp.images[#grp.images + 1] = t + (u32(s, go + 0x18 + i * 4) or 0) end -- fx: image offsets count from the texture part, not the group (group 1+ ran past the bank)
    out[#out + 1] = grp
  end
  return out
end

-- the type-3 records of one .wzx file: { { id, keys, times, share, bank = offset or nil } }
function M.bankRecords(s)
  local W = require("src.colosseum.WzxFormat")
  local out = {}
  local p = 0
  while true do
    local i = s:find("GPT1", p + 1, true)
    if not i then break end
    local bank = i - 1
    -- the body sits 0x10 (or 0x14) before the bank; the record header 0x70 / 0x6C before the body
    for _, head in ipairs({ 0x10, 0x14 }) do
      local body = bank - head
      local size = body >= 0 and u32(s, body + 8)
      if size and size > 0x20 and body + head + size <= #s then
        for _, hs in ipairs({ 0x70, 0x6C }) do
          local r = body - hs
          if r >= 0 and s32(s, r + 4) == M.TYPE_BANK then
            local h = W.header(s, r)
            if h.size == hs then
              local t0, t1 = W.window(h)
              local rec = { id = h.id, keys = h.keys, t0 = t0, t1 = t1, times = {}, share = h.w18, bank = bank, size = size }
              for k = 1, math.max(1, math.min(16, h.keys or 1)) do rec.times[k] = h.times[k] end
              out[#out + 1] = rec
            end
          end
        end
      end
    end
    p = i + 3
  end
  return out
end

-- ---- the import (FieldImport.collect / finish) ----------------------------------------------------
local function tableFor(imp)
  if imp.wzx33 then return imp.wzx33 end
  local doc = { version = M.VERSION, moves = {}, banks = {}, counts = { moves = 0, banks = 0, images = 0 } }
  imp.wzx33 = doc
  local dol = imp.disc and imp.disc:readDol()
  if type(dol) ~= "string" then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r13 = UL.findR13(dol, secs)
  local t = r13 and M.findTable(dol, secs, r13)
  if not t then return doc end
  doc.moves = M.readTable(dol, t)
  for _ in pairs(doc.moves) do doc.counts.moves = doc.counts.moves + 1 end
  -- the archive ids whose banks are wanted
  doc.wantIds = {}
  for _, m in ipairs(M.MOVES) do
    local r = doc.moves[m]
    if r then
      if r.attack then doc.wantIds[r.attack[1]] = true end
      if r.damage then doc.wantIds[r.damage[1]] = true end
    end
  end
  return doc
end

function M.collect(imp, fs, archive)
  if not archive:match("^wzx_") then return end
  local doc = tableFor(imp)
  if not (doc.wantIds and doc.wantIds[fs.archiveId]) then return end
  local Gx = require("src.colosseum.GxTexture")
  local TexCodec = require("src.colosseum.TexCodec")
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x20 then
      local ok, data = pcall(fs.read, fs, e)
      if ok and type(data) == "string" then
        local recs = M.bankRecords(data)
        local list = {}
        for _, r in ipairs(recs) do
          local groups = M.textureGroups(data, r.bank)
          local rec = { id = r.id, keys = r.keys, t0 = r.t0, t1 = r.t1, times = r.times, share = r.share, groups = {} }
          for g, grp in ipairs(groups or {}) do
            local gg = { w = grp.w, h = grp.h, fmt = grp.fmt, frames = {} }
            for i, off in ipairs(grp.images) do
              local okd, rgba = pcall(Gx.decode, data, off, grp.w, grp.h, grp.fmt)
              if okd and type(rgba) == "string" then
                local file = ("%s%s_%d_%d_%d.crgb"):format(M.DIR, archive, r.id, g, i)
                imp:_write(file, TexCodec.packRgba(rgba, grp.w, grp.h, true))
                gg.frames[#gg.frames + 1] = file
                doc.counts.images = doc.counts.images + 1
              end
            end
            rec.groups[#rec.groups + 1] = gg
          end
          list[#list + 1] = rec
        end
        doc.banks[fs.archiveId] = { archive = archive, records = list }
        doc.counts.banks = doc.counts.banks + #list
      end
    end
  end
end

function M.write(imp)
  local doc = tableFor(imp)
  doc.wantIds = nil
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.wzx33Moves, imp.stats.wzx33Banks, imp.stats.wzx33Images = doc.counts.moves, doc.counts.banks, doc.counts.images
  imp.wzx33 = nil
end

return M
