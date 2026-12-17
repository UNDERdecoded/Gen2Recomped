-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WORLD MAP SCREEN AT IMPORT (world map round 1). No love.* here.
-- Everything is read from the player's disc when the cache is built; the
-- repo holds no table, text or picture of it (docs/colosseum/FORMATS.md
-- "The world map screen").
--
-- From world_map.fsys (the archive the game loads for floor 0x38E):
--   * its menu textures' FILE IDS -> entry names (type 0x12): the place
--     rows' +0x0C word is a picture's id << 16 | 0x1200 (the place's
--     snapshot, "mapsnapNNN"), and the window's sprites name the map and
--     its atlas by id;
--   * its message table (type 0x0A): the place descriptions and the A / B
--     labels (start.dol 0x800246fc / 0x8002469c / 0x800246cc read them by
--     id through 0x800fa280);
--   * the worldmap_menu_rel's DESCRIPTION table (the prolog stores it at
--     r13 - 0x7A3C = DESC_SLOT, its count at DESC_SLOT - 4): 0x28-byte rows,
--     +0x00 a story flag (0 = always), +0x04 + 4k nine text ids (1 = none).
--     0x800246fc takes the FIRST row whose flag is 0 or set;
--   * the world map's own script (type 0x0E; the floor row's 0x0200000k
--     script ids name its functions) - kept for the flag bookkeeping it runs.
-- From start.dol (code shape, 0x800249b4): the byte table that turns a
--   place's row index into the description column:
--     lis rA,hi ; lwz rB,DESC(r13) ; mulli rC,rD,0x28 ; addi rA,rA,lo ;
--     lbzx rE,rA,rF
-- Written: colosseum_wmap1.lua = { ids = { [file id] = name }, texts =
--   { [id] = text }, desc = { { flag, t = { 9 ids } } }, column = { bytes },
--   script = path or nil, counts }

local M = {}
M.PATH = "data/generated/colosseum_wmap1.lua"
M.SCRIPT = "data/generated/colosseum_wmap1/world_map.scd"
M.ARCHIVE = "world_map"
M.REL = "worldmap_menu_rel"
M.TEX, M.MSG, M.SCD, M.RELTYPE = 0x12, 0x0A, 0x0E, 0x1C
M.DESC_SLOT = 0x80478DE4     -- r13 - 0x7A3C (start.dol reads it at 0x80024720)
M.DESC_ROW = 0x28
M.DESC_TEXTS = 9

local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- the description rows from the REL's prolog tables
function M.descTable(rel)
  if type(rel) ~= "string" then return nil end
  local Rel = require("src.colosseum.RelModule")
  local ok, m = pcall(Rel.parse, rel)
  if not ok or not m then return nil end
  local tabs = Rel.prologTables(m)
  if not tabs then return nil end
  local off, n = Rel.table(m, tabs, M.DESC_SLOT)
  if not off or not n or n <= 0 or n > 256 or off + n * M.DESC_ROW > #rel then return nil end
  local out = {}
  for i = 0, n - 1 do
    local o = off + i * M.DESC_ROW
    local t = {}
    for k = 0, M.DESC_TEXTS - 1 do t[k + 1] = u32(rel, o + 4 + 4 * k) end
    out[i + 1] = { flag = u32(rel, o), t = t }
  end
  return out
end

-- ---- start.dol: the column bytes (code shape) -------------------------------------------
local function op(w) return math.floor(w / 67108864) end
local function rD(w) return math.floor(w / 2097152) % 32 end
local function rA(w) return math.floor(w / 65536) % 32 end
local function simm(w) local v = w % 65536; return v >= 32768 and v - 65536 or v end

function M.columnBytes(dol, count)
  if type(dol) ~= "string" or #dol < 0x100 then return nil end
  local L = require("src.colosseum.UiLayout")
  local secs = L.sections(dol)
  local r13 = L.findR13(dol, secs)
  if not r13 then return nil end
  local want = M.DESC_SLOT - r13
  for _, s in ipairs(secs) do
    if s.text then
      for o = s.off, s.off + s.size - 4, 4 do
        local w = u32(dol, o)
        -- mulli rC, rD, 0x28
        if op(w) == 7 and w % 65536 == M.DESC_ROW then
          local lis, lo, lwzOk, reg
          for p = o - 12, o + 12, 4 do
            local x = u32(dol, p)
            if x then
              if op(x) == 32 and rA(x) == 13 and simm(x) == want then lwzOk = true end
              if op(x) == 15 and rA(x) == 0 then lis = { r = rD(x), v = x % 65536 } end
            end
          end
          if lwzOk and lis then
            for p = o, o + 12, 4 do
              local x = u32(dol, p)
              if x and op(x) == 14 and rA(x) == lis.r then lo = simm(x); break end
            end
          end
          if lwzOk and lis and lo then
            local addr = lis.v * 65536 + lo
            local fo = L.offsetOf(secs, addr)
            if fo then
              local out = {}
              for k = 0, (count or 9) - 1 do out[k + 1] = string.byte(dol, fo + k + 1) end
              return out, addr
            end
          end
        end
      end
    end
  end
  return nil
end

-- ---- import hooks ---------------------------------------------------------------------------
-- FieldImport.collect: the world map archive passes by
function M.collect(imp, fs, archive)
  if archive ~= M.ARCHIVE or imp.wmap1 then return end
  local st = { ids = {}, texts = {}, desc = nil, script = nil }
  for _, e in ipairs(fs.entries) do
    if e.fileType == M.TEX and e.id then st.ids[e.id] = e.name
    elseif e.fileType == M.MSG then
      local ok, s = pcall(fs.read, fs, e)
      local t = ok and require("src.colosseum.MsgTable").decode(s)
      if type(t) == "table" then for id, v in pairs(t) do st.texts[id] = v end end
    elseif e.fileType == M.RELTYPE and e.name == M.REL then
      local ok, s = pcall(fs.read, fs, e)
      if ok then
        st.desc = M.descTable(s)
        local okP, d = pcall(require("src.colosseum.Mail27Import").build, nil, s)
        if okP and d and d.counts then st.places = d.counts.places end
      end
    elseif e.fileType == M.SCD then
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then imp:_write(M.SCRIPT, s); st.script = M.SCRIPT end
    end
  end
  imp.wmap1 = st
end

-- FieldImport.finish: the column bytes from start.dol, then one file
function M.write(imp, dol)
  local st = imp.wmap1
  if not st then return nil end
  local places = (st.places and st.places > 0) and st.places or 9
  local col, at = M.columnBytes(dol, places)
  local doc = { version = 1, ids = st.ids, texts = st.texts, desc = st.desc or {}, column = col or {},
    columnAt = at, script = st.script, counts = { texts = 0, desc = st.desc and #st.desc or 0, column = col and #col or 0 } }
  for _ in pairs(st.texts) do doc.counts.texts = doc.counts.texts + 1 end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.wmap1Texts, imp.stats.wmap1Desc = doc.counts.texts, doc.counts.desc
  imp.wmap1 = nil
  return doc
end

return M
