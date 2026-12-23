-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 24 (XD-STORY) AT IMPORT (cacheVersion 24; XdImport `-- xd20 (r24 story)` lines). No love.* here.
-- From the player's disc (docs/xd/FORMATS.md "Round 24 (XD-STORY)"):
--   * THE COMMON SCRIPT: common_rel's own TCOD (the functions the rooms call through 0.142 with the id
--     0x0596xxxx: tv_flag_check, watch_common_news, use_pcbox ...) stored as read -> COMMON_TCOD.
--   * THE PRIZE TABLES (start.dol 0x8021A790, the battle script's prize command):
--       TRAINER CLASSES  slot 0x804E8954 (r13 - 0x74CC; the getter 0x801FD7DC), 0x0C-byte rows: +0x00 u16 the
--                        class's PAY (0x801FD7C4), +0x06 u16 the class name id
--       BATTLE KINDS     slot 0x804E8974 (r13 - 0x74AC; 0x801EFA24), 0x20-byte rows: +0x0A u8 the "bank" flag
--                        (0x801EF8E0: set = the prize goes to the running total, factor 4)
--       BATTLE STYLES    slot 0x804E8944 (r13 - 0x74DC; 0x801F02F8), 0x08-byte rows: +0x02 u8 the trainers a side
--                        (0x801F0258: factor 1 for one, 2 for more)
--     The battle row (slot 0x804E8984, 0x3C bytes) gives the kind (+0x00, 0x801F19B4) and the style (+0x02).
--   * THE BATTLE ROW'S WHITEOUT BYTE +0x04 (0x801F19CC row; 0x801F16B8 reads it in the runner's whiteout test
--     0x801F0D9C): kept per battle id.
--   * THE DECK ROWS' +0x1E / +0x1F (DPKM): (+0x1E >> 3) & 0x1F the nature (0x8028BB04), +0x1E & 1 the ability slot,
--     +0x1F bit 7 random PID / IVs - by deck name and row.
--   * THE TV SETS: a room whose own script calls 38.34 (the TV table's movie on a render target), 38.50 (a movie on a model)
--     or 0.142 (the common script: tv_flag_check's screensaver on the room's TV model) gets every
--     static model set (no AnimJoints) tagged like models/SetHide114 (their parts become materials of their own,
--     rec.sets114 = { { set, hide = { material numbers } } }); the field binds the movie frame to the set the TV
--     row's +0x08 object names (0x800F89F4: every DObj's first TObj of that object).
-- Cache 26 adds: evo = { [species] = { { m, p, t } } } (+0xA6, 5 x 6 bytes), kinds[k].evo (+0x08).
-- Cache 25 adds: typing = { { key, sound } } (common_rel 0x804E88BC, XD-MENUS' typing voices).
-- Written: xd_r24.lua = { version, pay = { [class] = n }, kinds = { [k] = { bank } }, styles = { [s] = { trainers } },
--   wo = { [battle] = byte }, deckTail = { [deck] = { [row] = { b1e, b1f } } }, common = COMMON_TCOD, counts }

local X = {}
X.PATH = "data/generated/xd_r24.lua"
X.COMMON_TCOD = "data/generated/xd_scripts/common24.tcod"
X.SLOT = { pay = 0x804E8954, kinds = 0x804E8974, styles = 0x804E8944, battles = 0x804E8984, typing = 0x804E88BC } -- typing: cache 25 (XD-MENUS' typing voices: count at 0x804E88B8)
X.ROW = { pay = 0x0C, kinds = 0x20, styles = 0x08, battles = 0x3C, mon = 0x20, species = 0x124 }
X.SLOT.species = 0x804EA638
X.EVO_AT, X.EVO_N, X.EVO_ROW = 0xA6, 5, 6 -- cache 26: the species row's evolutions (0x8014A554 reads them: 0x80145C18 the method, 0x80145BE4 the parameter, 0x80145BB0 the target)
-- (pure) a species row's evolution entries { { m = method, p = parameter, t = target } } (nil when none)
function X.evoRow(s, o)
  local out
  for k = 0, X.EVO_N - 1 do
    local p = o + X.EVO_AT + k * X.EVO_ROW
    local mt, _, a, b, c, d = string.byte(s, p + 1, p + 6)
    if mt and d and mt > 0 then out = out or {}; out[#out + 1] = { m = mt, p = a * 256 + b, t = c * 256 + d } end
  end
  return out
end
X.TV_NATIVES = { { 38, 34 }, { 38, 50 }, { 0, 142 } } -- the TV table's movie, a movie on a model, the common script (tv_flag_check's screensaver)

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

local function table_(m, tabs, slot, row, s, cap)
  local Rel = require("src.colosseum.RelModule")
  local off, n = Rel.table(m, tabs, slot)
  if not off or not n or n <= 0 or n > (cap or 4096) or off + n * row > #s then return nil end
  return off, n
end

-- (pure) the prize tables + the battle rows' whiteout byte from common_rel's bytes
function X.tables(commonRel)
  local out = { pay = {}, kinds = {}, styles = {}, wo = {}, counts = { pay = 0, kinds = 0, styles = 0, battles = 0 } }
  if type(commonRel) ~= "string" then return out end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(commonRel)
  if not m then return out end
  local tabs = Rel.prologTables(m)
  local s = commonRel
  local off, n = table_(m, tabs, X.SLOT.pay, X.ROW.pay, s, 1024)
  if off then for i = 0, n - 1 do out.pay[i] = u16(s, off + i * X.ROW.pay) end; out.counts.pay = n end
  off, n = table_(m, tabs, X.SLOT.kinds, X.ROW.kinds, s, 256)
  if off then for i = 0, n - 1 do out.kinds[i] = { bank = (byte(s, off + i * X.ROW.kinds + 0x0A + 1) or 0) ~= 0, evo = (byte(s, off + i * X.ROW.kinds + 0x08 + 1) or 0) ~= 0 } end; out.counts.kinds = n end -- evo: cache 26 (+0x08, 0x801EF904: a won battle of this kind lets members evolve)
  off, n = table_(m, tabs, X.SLOT.species, X.ROW.species, s, 1024) -- cache 26: the species' five evolution entries
  out.evo = {}
  if off then for sp = 0, n - 1 do local e = X.evoRow(s, off + sp * X.ROW.species); if e then out.evo[sp] = e; out.counts.evo = (out.counts.evo or 0) + 1 end end end
  off, n = table_(m, tabs, X.SLOT.styles, X.ROW.styles, s, 256)
  if off then for i = 0, n - 1 do out.styles[i] = { trainers = byte(s, off + i * X.ROW.styles + 0x02 + 1) or 1 } end; out.counts.styles = n end
  off, n = table_(m, tabs, X.SLOT.typing, 4, s, 256) -- cache 25: the typing-sound rows { u16 key, u16 sound } (XD-MENUS, Xd24Msg.VOICES)
  out.typing = {}
  if off then for i = 0, n - 1 do out.typing[#out.typing + 1] = { key = u16(s, off + i * 4), sound = u16(s, off + i * 4 + 2) } end; out.counts.typing = n end
  off, n = table_(m, tabs, X.SLOT.battles, X.ROW.battles, s, 8192)
  if off then for i = 0, n - 1 do out.wo[i] = byte(s, off + i * X.ROW.battles + 0x04 + 1) or 0 end; out.counts.battles = n end
  return out
end

-- (pure) the common script (TCOD) inside common_rel, or nil
function X.commonScript(commonRel)
  if type(commonRel) ~= "string" then return nil end
  local at = commonRel:find("TCOD", 1, true)
  if not at then return nil end
  local size = u32(commonRel, at - 1 + 4)
  if not size or size < 0x10 or at - 1 + size > #commonRel then return nil end
  return commonRel:sub(at, at - 1 + size)
end

-- (pure) a deck file's DPKM rows' +0x1E / +0x1F
function X.deckTail(s)
  local B = require("src.xd.XdBattleImport")
  local sec = B.sections(s)
  local p = sec and sec.DPKM
  if not p then return nil end
  local out = {}
  for i = 0, p.count - 1 do
    local o = p.at + i * X.ROW.mon
    if o + X.ROW.mon > #s then break end
    local a, b = byte(s, o + 0x1E + 1, o + 0x1F + 1)
    if a and (a ~= 0 or b ~= 0) then out[i] = { a, b } end
  end
  return out
end

-- (pure) does an XD script (TCOD bytes) call native class.fn?
function X.callsNative(tcod, class, fn)
  local okC, C = pcall(require, "src.xd.XdScriptCode")
  if not okC then return false end
  local ok, sc = pcall(C.parse, tcod)
  if not (ok and sc and sc.code) then return false end
  local k = 0
  while k < (sc.n or #sc.code) do
    local w = sc.code[k]
    if not w then break end
    local op, sub, p = C.split(w)
    if op == C.OP.NATIVE and sub == class and p == fn then return true end
    k = k + C.length(w)
  end
  return false
end

-- IMPORT: the TV rooms' static sets tagged through models/SetHide114 (wrapped while the XD import runs)
local function tvSets(dat, fs, e)
  if not (dat and fs and e and e.fileType == 0x02) then return nil end
  local tv = false
  for _, s in ipairs(fs.entries or {}) do
    if s.fileType == 0x0E then
      local ok, raw = pcall(fs.read, fs, s)
      if ok and type(raw) == "string" and raw:sub(1, 4) == "TCOD" then for _, c in ipairs(X.TV_NATIVES) do if X.callsNative(raw, c[1], c[2]) then tv = true end end end
      if tv then break end
    end
  end
  if not tv then return nil end
  local RP = require("src.colosseum.RoomProps")
  local floor = math.floor
  local function joints(j, into, guard)
    while j and guard.n < 4096 do
      guard.n = guard.n + 1
      into[j] = true
      local child = dat:ptr(j + 8)
      if child and floor(dat:u32(j + 4) / 0x1000) % 2 == 0 then joints(child, into, guard) end
      j = dat:ptr(j + 0x0C)
    end
    return into
  end
  local tagOf, sets = {}, {}
  for _, s in ipairs(RP.sets(dat)) do
    if s.root and #s.anims == 0 and s.index > 1 then
      for j in pairs(joints(s.root, {}, { n = 0 })) do tagOf[j] = s.index end
      sets[#sets + 1] = s.index
    end
  end
  if #sets == 0 then return nil end
  table.sort(sets)
  X.stats.tvRooms = X.stats.tvRooms + 1
  X.stats.tvSets = X.stats.tvSets + #sets
  return function(j) return tagOf[j] end, sets
end
X.stats = { tvRooms = 0, tvSets = 0 }

function X.collect(imp, fs, archive)
  if not imp._xd24wrap then
    imp._xd24wrap = true
    local SH = require("src.colosseum.models.SetHide114")
    if not SH._xd24 then
      local o = SH.importTags
      SH._xd24 = o
      SH.importTags = function(dat, fs2, e)
        local t, s = o(dat, fs2, e)
        if t then return t, s end
        if SH._xd24on then
          local ok, t2, s2 = pcall(tvSets, dat, fs2, e)
          if ok and t2 then return t2, s2 end
        end
        return nil
      end
    end
    SH._xd24on = true
  end
  if archive == "deck_archive" then
    for _, e in ipairs(fs.entries or {}) do
      local nm = tostring(e.name or "")
      local deckName = nm:match("^DeckData_(%a+)%.bin$")
      if e.fileType == 0x34 and deckName then
        local ok, s = pcall(fs.read, fs, e)
        local t = ok and X.deckTail(s)
        if t then imp.deckTail24 = imp.deckTail24 or {}; imp.deckTail24[deckName] = t end
      end
    end
  end
end

function X.finish(imp, commonRel)
  local SH = package.loaded["src.colosseum.models.SetHide114"]
  if SH then SH._xd24on = false end
  local doc = X.tables(commonRel)
  doc.version = 1
  doc.deckTail = imp.deckTail24 or {}
  local tcod = X.commonScript(commonRel)
  if tcod then imp:_write(X.COMMON_TCOD, tcod); doc.common = X.COMMON_TCOD end
  doc.counts.tvRooms, doc.counts.tvSets = X.stats.tvRooms, X.stats.tvSets
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.xd24 = doc.counts end
  imp.deckTail24 = nil
  imp.xdRels22 = nil -- XdImport kept the room RELs for Xd22MovieImport's TV tables (its finish runs before this one)
  return doc
end

function X.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

-- the common script's bytes from the cache (nil before cache 24)
function X.loadCommon(cache)
  local d = X.load(cache)
  if not (d and d.common and cache and cache.read) then return nil end
  local ok, s = pcall(cache.read, cache, d.common)
  return ok and type(s) == "string" and #s > 0 and s or nil
end

return X
