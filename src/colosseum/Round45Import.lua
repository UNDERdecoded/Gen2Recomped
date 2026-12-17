-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45'S IMPORT PIECES (cacheVersion 51). No love.* here.
--   * the ending credits movie movie/staffroll.thp, copied in 4 MiB parts as
--     front/Front1Import copies the other movies (front/ThpMovie reads them):
--     movies.staffroll = { name, size, parts, part, dir }
--   * the scents' table (start.dol: the scent handler 0x80022B3C copies three
--     12-byte rows: u16 item, u16 0, u32 the "used" line, u32 the "heart
--     opened" line; USA 0x80266C30). Found by shape: the rows whose items are
--     the items of bag pocket 6 (the scents) in order.
--   * the CALL chance per heart level 0..6 (0x80212D6C -> 0x8011F634 ->
--     0x8011CBF4: the nature row's +0x1F + level), from common.rel's nature
--     rows (Battle20Import's table).
--   * the Hyper Mode battle sequences: 0x80208404's kinds 0 / 1 / 2 / other =
--     effect ids 0x3A / 0x88 / 0x57 / 0xD9 -> the effect table (WzxFormat.TABLE,
--     12-byte rows, +0x00 the archive id).
--   * the ending floor: the floor row whose native Pre function opens movie/staffroll.thp (M.ending).
-- Written: colosseum_round45.lua = { version, movies = { staffroll = rec }, scents = { [item] = { used, opened } }, ending = { floor, pre, song },
--   call = { [nature] = { [0..6] = percent } }, hyperSeq = { [kind] = archive id }, counts }

local M = {}
M.PATH = "data/generated/colosseum_round45.lua"
M.DIR = "data/generated/colosseum_round45/"
M.PART = 4 * 1024 * 1024
M.VERSION = 2 -- 2: the ending floor
M.CALL_AT = 0x1F
M.HYPER_EFFECTS = { [0] = 0x3A, [1] = 0x88, [2] = 0x57, [3] = 0xD9 } -- 0x80208404's li r29 values

local byte = string.byte
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

function M.movie(imp, doc)
  local disc = imp.disc
  if not (disc and disc.find and disc.img) then return end
  local e = disc:find("movie/staffroll.thp")
  if not (e and e.size and e.size > 0) then return end
  local parts = 0
  for off = 0, e.size - 1, M.PART do
    local n = math.min(M.PART, e.size - off)
    local s = disc.img:read(e.offset + off, n)
    if not s or #s ~= n then break end
    imp:_write(("%smovies/%s.%03d"):format(M.DIR, "staffroll", parts), s)
    parts = parts + 1
  end
  doc.movies.staffroll = { name = "staffroll", size = e.size, parts = parts, part = M.PART, dir = M.DIR .. "movies/" }
  doc.counts.movies = 1
end

-- the scent rows: { [item] = { used = msg, opened = msg } }
function M.scents(dol)
  local I = require("src.colosseum.ColosseumItems")
  local t = I.findItemTable(dol)
  if not t then return nil end
  local items = I.decodeItems(dol, t)
  -- item NUMBERS (what the table holds) -> item table rows through the getter's u16 array (Items26Import)
  local d26 = require("src.colosseum.Items26Import").build(dol)
  local ids = {}
  for id = 1, (d26.ids or 0) - 1 do
    local row = d26.map[id] or id
    local it = items[row]
    if it and it.b == 6 then ids[#ids + 1] = id end
  end
  table.sort(ids)
  if #ids == 0 then return nil end
  local UL = require("src.colosseum.UiLayout")
  for _, s in ipairs(UL.sections(dol)) do
    if not s.text then
      for o = s.off, s.off + s.size - 12 * #ids, 4 do
        local ok = true
        for k, id in ipairs(ids) do
          local q = o + (k - 1) * 12
          if u16(dol, q) ~= id or u16(dol, q + 2) ~= 0 then ok = false; break end
          local a, b = u32(dol, q + 4), u32(dol, q + 8)
          if not (a and b and a > 0 and a < 0x10000 and b > 0 and b < 0x10000) then ok = false; break end
        end
        if ok then
          local out = {}
          for k, id in ipairs(ids) do local q = o + (k - 1) * 12; out[id] = { used = u32(dol, q + 4), opened = u32(dol, q + 8) } end
          return out, s.addr + o - s.off
        end
      end
    end
  end
  return nil
end

function M.calls(rel)
  if type(rel) ~= "string" then return nil end
  local B = require("src.colosseum.Battle20Import")
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return nil end
  local off, cnt = Rel.table(m, tabs, B.SLOT.natures)
  local s = m.raw
  if not off or not cnt or cnt <= 0 or cnt > 64 or off + cnt * B.ROW.natures > #s then return nil end
  local out = {}
  for i = 0, cnt - 1 do
    local r = {}
    for j = 0, 6 do r[j] = byte(s, off + i * B.ROW.natures + M.CALL_AT + j + 1) end
    out[i] = r
  end
  return out
end

function M.hyperSeqs(dol)
  local UL = require("src.colosseum.UiLayout")
  local W = require("src.colosseum.WzxFormat")
  local secs = UL.sections(dol)
  local out = {}
  for kind, id in pairs(M.HYPER_EFFECTS) do
    local o = UL.offsetOf(secs, W.TABLE + id * 0x0C)
    local a = o and u32(dol, o)
    if a and a > 0 and a < 0x10000 then out[kind] = a end
  end
  return out
end

-- the ending floor: the floor row whose native Pre function (row +0x3C, a module-0 ADDR32
-- relocation in common_rel) is the DOL function that opens movie/staffroll.thp (0x800361C0 on the
-- USA disc: lis r3, hi ; li r4, 0 ; addi r3, r3, lo ; bl <movie open> ; li r3, <song> ...).
-- -> { floor = FloorID, pre = address, song = the li r3 after the call }
M.FLOOR_PRE = 0x3C
function M.ending(dol, rel)
  if type(dol) ~= "string" or type(rel) ~= "string" then return nil end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local soff = dol:find("movie/staffroll.thp", 1, true)
  if not soff then return nil end
  soff = soff - 1
  local saddr
  for _, sc in ipairs(secs) do if soff >= sc.off and soff < sc.off + sc.size then saddr = sc.addr + soff - sc.off end end
  if not saddr then return nil end
  local hi, lo = math.floor((saddr + 0x8000) / 0x10000), saddr % 0x10000
  local fn, song
  for _, sc in ipairs(secs) do
    if sc.text and not fn then
      for o = sc.off, sc.off + sc.size - 16, 4 do
        local w = u32(dol, o)
        -- addi r3, r3, lo
        if w == 0x38630000 + lo then
          for b = 1, 3 do
            local w0 = u32(dol, o - 4 * b)
            if w0 == 0x3C600000 + hi then -- lis r3, hi
              -- the function start: walk back to its stwu r1
              local q = o
              while q > sc.off and math.floor(u32(dol, q) / 0x10000) ~= 0x9421 do q = q - 4 end
              fn = sc.addr + q - sc.off
              local wl = u32(dol, o + 8) -- after the bl: li r3, song
              if wl and math.floor(wl / 0x10000) == 0x3860 then song = wl % 0x10000 end
              break
            end
          end
        end
        if fn then break end
      end
    end
  end
  if not fn then return nil end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  if not m then return nil end
  for _, r in ipairs(m.relocs) do
    if r.module == 0 and r.type == 1 and r.addend == fn then
      local sec = m.sections[r.sec]
      local at = sec and sec.off + r.off
      if at and at >= M.FLOOR_PRE then
        local rowAt = at - M.FLOOR_PRE
        local id = u32(rel, rowAt + 0x0C)
        if id and id > 0 and id < 0x10000 then return { floor = id, pre = fn, song = song } end
      end
    end
  end
  return nil
end

function M.build(imp)
  local doc = { version = M.VERSION, movies = {}, counts = { movies = 0 } }
  pcall(M.movie, imp, doc)
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if okD and type(dol) == "string" then
    local okS, sc, at = pcall(M.scents, dol)
    if okS and sc then doc.scents = sc; doc.counts.scents = 0; for _ in pairs(sc) do doc.counts.scents = doc.counts.scents + 1 end end
    local okH, hs = pcall(M.hyperSeqs, dol)
    if okH and hs then doc.hyperSeq = hs end
  end
  if okD and type(dol) == "string" then
    local okE, en = pcall(M.ending, dol, imp.commonRel)
    if okE and en then doc.ending = en end
  end
  local okC, c = pcall(M.calls, imp.commonRel)
  if okC and c then doc.call = c end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.round45 = (doc.counts.movies or 0) + (doc.counts.scents or 0) end
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
