-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONLINE ROUND 4'S IMPORT PIECE (cacheVersion 40). Everything is read from
-- the player's disc at import time into the player's cache (nothing here is
-- disc data; offsets / names are format constants):
--   * the TRAINER CLASS table (common_rel, the prolog slot r13 - 0x7904,
--     0x0C-byte rows, the same rows Box25Import reads the pay from): +0x04
--     u32 the class NAME's text id (common text) -> MY LOOK's names
--   * the Battle Mode menu's text (colosseumbattle_menu.fsys `system_tool`,
--     .msg): the colosseum names, SINGLE / DOUBLE BATTLE, the level rules
--     and their refusal lines, the SHADOW POKeMON entry ban
--   * the trade menu's text (pokemonchange_menu.fsys `p_exchange`): TRADE /
--     CANCEL, the SHADOW POKeMON trade ban, the trade lines
--   * the trade SCENE (pokemonchange_menu.fsys `poke_exchange_dat`, a scene
--     DAT with one 240-frame skeletal clip; imported as a skinned model so
--     the clip comes along) - its camera (`cam_poke_exchange_dat`) is
--     already in the event cameras (EventCamera)
--   * the species table's NATIONAL dex column (common_rel, the 0x11C-byte
--     species rows ColosseumParty finds; +0xF6 u16; the row's own index at
--     +0x16 checks the row) -> the Gen 3 cross-play mapping (ColoGen3)
-- Written: colosseum_online4.lua = { version, classList = { { class, text id }, ... },
--   national = { { species index, national dex }, ... },
--   counts, trade = { scene = model record, camera = "cam_poke_exchange_dat" } }
--   and colosseum_text/system_tool.lua, colosseum_text/p_exchange.lua.

local M = {}
M.PATH = "data/generated/colosseum_online4.lua"
M.VERSION = 1
M.R13 = 0x80480820
M.CLASS_SLOT = M.R13 - 0x7904
M.CLASS_ROW = 0x0C
M.CLASS_NAME = 0x04
M.TEXTS = {
  { archive = "colosseumbattle_menu", name = "system_tool" },
  { archive = "pokemonchange_menu", name = "p_exchange" },
}
M.TRADE = { archive = "pokemonchange_menu", name = "poke_exchange_dat", camera = "cam_poke_exchange_dat" }
M.NAT_COL, M.INDEX_COL, M.MAX_SPECIES = 0xF6, 0x16, 450
M.SKIN_TYPE = 0x04 -- decoded as a character (skeleton + clips), not a static room

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- the class list back into { [class] = text id } (run time)
function M.classMap(doc)
  local out = {}
  for _, p in ipairs(type(doc) == "table" and doc.classList or {}) do
    if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then out[p[1]] = p[2] end
  end
  return out
end

-- class -> name text id from common_rel's bytes (pure)
function M.classes(rel)
  local out, n = {}, 0
  if type(rel) ~= "string" then return out, 0 end
  local Rel = require("src.colosseum.RelModule")
  local okP, m = pcall(Rel.parse, rel)
  local tabs = okP and m and Rel.prologTables(m)
  if not tabs then return out, 0 end
  local off, count = Rel.table(m, tabs, M.CLASS_SLOT)
  if not off or not count or count <= 0 or count > 1024 or off + count * M.CLASS_ROW > #rel then return out, 0 end
  for i = 0, count - 1 do
    local id = u32(rel, off + i * M.CLASS_ROW + M.CLASS_NAME)
    if id and id > 0 and id < 0x100000 then out[i] = id; n = n + 1 end
  end
  return out, n
end

-- species index -> national dex from common_rel's species rows (pure):
-- { { index, dex } } for the rows whose own index column agrees
function M.national(rel)
  local out = {}
  if type(rel) ~= "string" then return out end
  local okP, sp, info = pcall(function() return require("src.colosseum.ColosseumParty").findSpecies(rel) end)
  if not (okP and info and info.first and info.stride) then return out end
  local function u16(o) local a, b = rel:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
  for i = 1, M.MAX_SPECIES do
    local row = info.first + (i - 1) * info.stride
    if row + info.stride > #rel then break end
    local own, dex = u16(row + M.INDEX_COL), u16(row + M.NAT_COL)
    if own == i and dex and dex >= 1 and dex <= 1023 then out[#out + 1] = { i, dex } end
  end
  return out
end

-- the archive's fsys from the disc (nil when absent)
local function archive(imp, name)
  local disc = imp.disc
  if not (disc and disc.files) then return nil end
  for _, f in ipairs(disc.files) do
    if f.path:lower() == (name .. ".fsys"):lower() or f.path:lower():match("/" .. name:lower() .. "%.fsys$") then
      local raw = disc:readFile(f)
      if not raw then return nil end
      local Fsys = require("src.colosseum.Fsys")
      return Fsys.parse(raw, f.path)
    end
  end
  return nil
end

function M.build(imp)
  local FI = require("src.colosseum.FieldImport")
  local doc = { version = M.VERSION, classList = {}, counts = { classes = 0, texts = 0, lines = 0 } }
  -- pairs, not a sparse table: the cache's serializer writes sequences by #
  local map, n = M.classes(imp.commonRel)
  doc.counts.classes = n
  local ks = {}
  for k in pairs(map) do ks[#ks + 1] = k end
  table.sort(ks)
  for _, k in ipairs(ks) do doc.classList[#doc.classList + 1] = { k, map[k] } end
  doc.national = M.national(imp.commonRel)
  doc.counts.national = #doc.national
  local cache = {}
  local function fs(name)
    if cache[name] == nil then cache[name] = archive(imp, name) or false end
    return cache[name] or nil
  end
  for _, t in ipairs(M.TEXTS) do
    local a = fs(t.archive)
    local e = a and a:find(t.name, FI.MSG_TYPE)
    local ok, s = false, nil
    if e then ok, s = pcall(a.read, a, e) end
    local msgs = ok and require("src.colosseum.MsgTable").decode(s)
    if msgs and next(msgs) then
      imp:_write(FI.textPath(t.name), FI.textSource(msgs))
      doc.counts.texts = doc.counts.texts + 1
      for _ in pairs(msgs) do doc.counts.lines = doc.counts.lines + 1 end
    end
  end
  -- the trade scene: a skinned model record (the importer's own model path)
  local a = fs(M.TRADE.archive)
  local e = a and a:find(M.TRADE.name)
  if e and imp._model then
    local e2 = setmetatable({ fileType = M.SKIN_TYPE }, { __index = e })
    local ok, rec = pcall(imp._model, imp, a, e2, M.TRADE.archive)
    if ok and rec then
      rec.type = M.SKIN_TYPE
      doc.trade = { scene = rec, camera = M.TRADE.camera }
    elseif not ok and imp.log then
      imp.log[#imp.log + 1] = "online4 trade scene: " .. tostring(rec)
    end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.online4Classes = doc.counts.classes
    imp.stats.online4Lines = doc.counts.lines
  end
  return doc
end

return M
