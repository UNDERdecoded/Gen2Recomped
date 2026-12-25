-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 5'S LAYERS AT IMPORT (cacheVersion 7). No love.* here.
--
-- Read from the player's disc (docs/xd/FORMATS.md "Round 5"):
--   * SPEAKER NAMES: common_rel's name table (slot NAMES_SLOT, its count at
--     slot - 4): 8-byte rows { u16 the "known" game value, u16 0, u32 the name's
--     message id }. A room REL's character row names its row with the u16 at
--     +0x08 (start.dol 0x80122558); the message box (0x802A3258) sets the \1Y
--     value (code 0x59) to the row's name when its value is set, else to the
--     generic speaker mark (0x1772). Row 0 = no name.
--   * THE SOUND TABLE (slot SOUNDS_SLOT; 0x80183768 reads it): 12-byte rows by
--     sound id: +0x00 u8 the kind (0x1C = a STREAM), +0x04 u32 the stream index.
--     Stream index k = the k-th cry of the cries archive (1-based), or for k >
--     the cry count the (k - cries - 1)-th stm_ archive in GSfsys.toc's order
--     (the cries archive is one slot of that list) - checked on the title (the
--     song start.dol's title code plays), the HQ lab, the port, the world map.
--   * GSfsys.toc ("GLLA"): +0x08 u32 the row count, +0x10 u32 the rows'
--     offset; 16-byte rows { u32 archive id, u32 the name's offset, 0, 0 }.
--   * THE MUSIC: each stm_ archive is one I_SF stream: the 0xC0-byte header
--     (type 0x28) + the block-interleaved DSP-ADPCM data (type 0x2A). Kept AS
--     READ (header .. data) in data/generated/xd_music5/<archive>.isf; XdMusic
--     decodes it while it plays. The 66 KB stand-in streams are skipped.
--   * the title's song: the sound id start.dol's title code passes to the
--     song call (TITLE_SONG_AT: li r3, id).
-- Written: xd_r5.lua = { names = { [row] = { v, n } }, sounds = { [id] = stream },
--   streams = { [index] = { name, path } }, cries, titleSong }

local X = {}

X.PATH = "data/generated/xd_r5.lua"
X.MUSIC_DIR = "data/generated/xd_music5/"
X.NAMES_SLOT, X.NAMES_ROW = 0x804E89EC, 8
X.SOUNDS_SLOT, X.SOUNDS_ROW = 0x804E8A24, 12
X.STREAM_KIND = 0x1C
X.CRIES = "stm_se_nakigoe_archive"
X.TOC = "GSfsys.toc"
X.MIN_STREAM = 0x20000 -- smaller streams are the stand-ins (silence)
X.TITLE_SONG_AT = 0x800A3D0C -- start.dol: li r3, <sound id> before the song call (0x80183744) -- xdaud1: the title's (0x800A3CF4: "if the current song ~= 0x5E2, play it"); 0x80235C84 was the EVOLUTION scene's second jingle (0x3D1 after 0x3D0)
-- xdaud1: THE STREAM TABLE (common_rel slot 0x804E8844 = r13 - 0x75DC): 0x80186204 indexes it with the sound row's
-- +0x06 u16 = the stream index k; 12-byte rows { u32 the archive id, u32 header entry id << 16 | .., u32 data entry .. }
-- (a song's row names its whole archive, both entry words 0; the cries' rows name stm_se_nakigoe_archive's entries).
-- The archive id -> name is GSfsys.toc's row { u32 archive id, u32 name offset }. Checked against Dolphin DSP dumps
-- (kit xd/audio1): the opening's 1419 -> stm_bgm_title, the sim battle's 1265 -> stm_bgm_B_virtual, the HQ lab's 1124 ->
-- stm_bgm_pokelabo, the title's 0x5E2 -> stm_bgm_open_roll. The toc-ORDER rule below (round 5) is only the fallback.
X.STREAMS_SLOT, X.STREAMS_ROW = 0x804E8844, 12

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function slotTable(commonRel, slot, row)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), slot)
  if not off or not n or n <= 0 or n > 65536 or off + n * row > #commonRel then return nil end
  return off, n
end

-- the name table -> { [row] = { v = value id, n = name id } } (row 0 included)
function X.names(commonRel)
  local off, n = slotTable(commonRel, X.NAMES_SLOT, X.NAMES_ROW)
  if not off then return nil end
  local out = {}
  for i = 0, n - 1 do
    local o = off + i * X.NAMES_ROW
    out[i] = { v = u16(commonRel, o), n = u32(commonRel, o + 4) }
  end
  return out
end

-- the sound table -> { [sound id] = stream index } (stream rows only), count
function X.sounds(commonRel)
  local off, n = slotTable(commonRel, X.SOUNDS_SLOT, X.SOUNDS_ROW)
  if not off then return nil end
  local out = {}
  for i = 0, n - 1 do
    local o = off + i * X.SOUNDS_ROW
    if byte(commonRel, o + 1) == X.STREAM_KIND then out[i] = u32(commonRel, o + 4) end
  end
  return out, n
end

-- GSfsys.toc -> the stm_ archive names in the toc's order
function X.tocStreams(toc)
  if type(toc) ~= "string" or toc:sub(1, 4) ~= "GLLA" then return nil end
  local n, ro = u32(toc, 8), u32(toc, 0x10)
  if not n or not ro or ro + n * 16 > #toc then return nil end
  local out = {}
  for k = 0, n - 1 do
    local no = u32(toc, ro + k * 16 + 4)
    local e = no and toc:find("%z", no + 1)
    local name = e and toc:sub(no + 1, e - 1)
    if name and name:sub(1, 4) == "stm_" then out[#out + 1] = name end
  end
  return out
end

-- stream index -> archive name: cries 1..cries; then the toc's stm_ list from cries + 1
function X.streamIndex(list, cries)
  local out = {}
  for j, name in ipairs(list or {}) do out[cries + j] = name end
  return out
end

-- xdaud1: GSfsys.toc -> { [archive id] = name } (every row)
function X.tocIds(toc)
  if type(toc) ~= "string" or toc:sub(1, 4) ~= "GLLA" then return nil end
  local n, ro = u32(toc, 8), u32(toc, 0x10)
  if not n or not ro or ro + n * 16 > #toc then return nil end
  local out = {}
  for k = 0, n - 1 do
    local id, no = u32(toc, ro + k * 16), u32(toc, ro + k * 16 + 4)
    local e = no and toc:find("%z", no + 1)
    if id and e then out[id] = toc:sub(no + 1, e - 1) end
  end
  return out
end

-- xdaud1: the stream table (common_rel slot STREAMS_SLOT) + the toc's ids -> { [k] = stm_ archive name } for the rows
-- naming a whole archive (both entry words 0), or nil when the table is missing
function X.streamTable(commonRel, ids)
  local off, n = slotTable(commonRel, X.STREAMS_SLOT, X.STREAMS_ROW)
  if not off or type(ids) ~= "table" then return nil end
  return X.streamRows(commonRel, off, n, ids)
end
-- (pure) n rows at off -> { [k] = name } or nil
function X.streamRows(s, off, n, ids)
  local out, count = {}, 0
  for k = 0, n - 1 do
    local o = off + k * X.STREAMS_ROW
    local name = ids[u32(s, o) or -1]
    if name and name:sub(1, 4) == "stm_" and u32(s, o + 4) == 0 and u32(s, o + 8) == 0 then out[k] = name; count = count + 1 end
  end
  return count > 0 and out or nil
end

-- one I_SF header's fields (XdMusic reads the same)
function X.isf(h)
  if type(h) ~= "string" or h:sub(1, 4) ~= "I_SF" or #h < 0xC0 then return nil end
  return { rate = u32(h, 8), samples = u32(h, 0x0C), nibbles = u32(h, 0x10), channels = u32(h, 0x14),
    interleave = u32(h, 0x18), loop = u32(h, 0x1C) ~= 0, loopStart = u32(h, 0x20), loopEnd = u32(h, 0x28) }
end

-- THE DOOR ROWS (slot DOORS_SLOT, 0x18-byte rows; native 38.24's second argument is a row
-- number: 0x80121ED8): +0x08 u32 the door's index in its room, +0x0C u16 the room id,
-- +0x0E u16 its OPEN flag, +0x10 u16 its LOCK flag, +0x14 u16 the room archive's id,
-- +0x16 u16 0x1000 + k (the room model's prop set k + 1). Round 3 read 40 of them by a
-- scan from +0x04; the slot holds them all.
X.DOORS_SLOT, X.DOORS_ROW = 0x804E890C, 0x18
function X.doors(commonRel)
  local off, n = slotTable(commonRel, X.DOORS_SLOT, X.DOORS_ROW)
  if not off then return nil end
  local rows, byRoom = {}, {}
  for i = 0, n - 1 do
    local o = off + i * X.DOORS_ROW
    local part = u16(commonRel, o + 0x16) or 0
    local r = { index = u32(commonRel, o + 8), room = u16(commonRel, o + 0x0C), open = u16(commonRel, o + 0x0E),
      lock = u16(commonRel, o + 0x10), set = part >= 0x1000 and part < 0x1100 and part - 0x1000 + 1 or nil }
    rows[i] = r
    if r.room and r.room > 0 then
      byRoom[r.room] = byRoom[r.room] or {}
      table.insert(byRoom[r.room], { row = i, index = r.index, flag = r.open, lock = r.lock, set = r.set })
    end
  end
  return rows, byRoom
end

-- the title's sound id from start.dol (li r3, imm at TITLE_SONG_AT)
function X.titleSong(dol)
  if type(dol) ~= "string" then return nil end
  for i = 0, 17 do
    local off, addr, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and X.TITLE_SONG_AT >= addr and X.TITLE_SONG_AT < addr + size then
      local w = u32(dol, off + X.TITLE_SONG_AT - addr)
      if w and math.floor(w / 0x10000) == 0x3860 then return w % 0x10000 end -- li r3, imm
    end
  end
  return nil
end

-- at the end of the import (the disc still open): everything above -> xd_r5.lua
function X.finish(imp, commonRel)
  local Base = require("src.colosseum.ColosseumImport")
  local Fsys = require("src.colosseum.Fsys")
  local disc = imp.disc
  local doc = { version = 1, names = X.names(commonRel) or {}, streams = {} }
  doc.doorRows, doc.doorsByRoom = X.doors(commonRel)
  local sounds, nsounds = X.sounds(commonRel)
  doc.sounds = sounds or {}
  local okD, dol = pcall(disc.readDol, disc)
  doc.titleSong = okD and X.titleSong(dol) or nil
  -- the cries' count (their archive's 0x28 entries) and the toc's stream order
  local cries = 0
  local cf = disc:find(X.CRIES .. ".fsys")
  if cf then
    local raw = disc:readFile(cf)
    local fs = raw and Fsys.parse(raw, cf.path)
    for _, e in ipairs(fs and fs.entries or {}) do if e.fileType == 0x28 then cries = cries + 1 end end
  end
  doc.cries = cries
  local tf = disc:find(X.TOC)
  local tocBytes = tf and disc:readFile(tf) -- xdaud1
  local list = tocBytes and X.tocStreams(tocBytes) or {}
  local byIndex = X.streamTable(commonRel, X.tocIds(tocBytes)) -- xdaud1: the game's stream table (0x80186204)
  doc.streamRule = byIndex and "table" or "toc" -- xdaud1
  byIndex = byIndex or X.streamIndex(list, cries)
  local wanted = {}
  for _, k in pairs(doc.sounds) do if byIndex[k] and byIndex[k] ~= X.CRIES then wanted[k] = byIndex[k] end end
  local nOut, bytes = 0, 0
  for k, name in pairs(wanted) do
    local f = disc:find(name .. ".fsys")
    if f and f.size >= X.MIN_STREAM then
      local raw = disc:readFile(f)
      local fs = raw and Fsys.parse(raw, f.path)
      local head, data
      for _, e in ipairs(fs and fs.entries or {}) do
        if e.fileType == 0x28 then head = fs:read(e) elseif e.fileType == 0x2A then data = fs:read(e) end
      end
      if X.isf(head) and data then
        local rel = X.MUSIC_DIR .. name .. ".isf"
        imp:_write(rel, head:sub(1, 0xC0) .. data)
        doc.streams[k] = { name = name, path = rel }
        nOut, bytes = nOut + 1, bytes + #data
      end
      raw, fs, head, data = nil, nil, nil, nil
      collectgarbage("step", 2000)
    end
  end
  if imp.stats then imp.stats.xdSounds, imp.stats.xdStreams, imp.stats.xdStreamBytes = nsounds, nOut, bytes end
  imp:_write(X.PATH, "return " .. Base.serialize(doc) .. "\n")
  return doc
end

-- the cache's doc (runtime)
function X.load(cache)
  if not cache then return nil end
  local ok, doc = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(doc) == "table" and doc or nil
end

return X
