-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: SOUND EFFECTS AT IMPORT (round 19, cacheVersion 20). No love.* here.
--
-- XD keeps Colosseum's MusyX effect banks (docs/xd/FORMATS.md "Round 19"): snd_se (group 2),
-- snd_se_battle (group 3) and snd_music_atmos (group 1); their sdir / proj / pool are common.fsys
-- entries (type 0), the samples sound/<bank>.samp on the disc root. The sound table (common_rel slot
-- 0x804E8A24, 12-byte rows by sound id; Xd5Import reads its STREAM rows) is dispatched by
-- 0x801860C0 on the byte +0x02: bit 0x40 = a stream (0x80186204), bit 0x20 = an effect on a held
-- voice (0x801864C0), else an effect (0x80186560); an effect row starts the MusyX effect +0x04 u16
-- (0x801689F8 / 0x801770B8) of the group (+0x00 >> 4) - 0x21 rows are snd_se's, 0x31 rows
-- snd_se_battle's; +0x01 the volume (0xFF = the default 0x64 / 0x7F, 0x801861C4).
-- Written (by reference to Colosseum's code, cache only):
--   * colosseum_sound.lua + colosseum_sound/<bank>.bnk in SoundImport's shape, the ids = XD's
--     effect rows { f = 0x80, g = group, id = effect } - ColosseumAudio plays them unchanged;
--   * xd_r19.lua = { cries = { [k] = path }, cryOf = { [species] = sound id }, cryCount,
--     doorType = { [door row] = +0x07 }, doorByFlag = { [open flag] = row }, vol = { [id] = v } }.
--   * the cries: a stream row's index k is a row of common_rel's STREAM TABLE (slot 0x804E8844 = r13 - 0x75DC,
--     read by 0x80186204 with the sound row's +0x06 u16; 12-byte rows { u32 the archive id, u32 the header
--     entry's id << 16 | 0x28 << 8, u32 the data entry's id << 16 | 0x2A << 8 }; a song's row names its whole
--     archive with both ids 0). The rows on stm_se_nakigoe_archive's id are the cries -> its two entries ->
--     data/generated/xd_cries19/<k>.isf (XdMusic's .isf shape). The species row's +0x0C is its cry's sound id.

local X = {}

X.PATH = "data/generated/xd_r19.lua"
X.CRY_DIR = "data/generated/xd_cries19/"
X.SOUNDS_SLOT, X.SOUNDS_ROW = 0x804E8A24, 12
X.STREAMS_SLOT, X.STREAMS_ROW = 0x804E8844, 12
X.SPECIES_SLOT, X.SPECIES_ROW, X.CRY_AT = 0x804EA638, 0x124, 0x0C
X.DOORS_SLOT, X.DOORS_ROW, X.DOOR_TYPE_AT = 0x804E890C, 0x18, 0x07
X.BANKS = { "snd_se", "snd_se_battle", "snd_music_atmos" }
X.CRIES = "stm_se_nakigoe_archive"
X.STREAM_BIT, X.HELD_BIT = 0x40, 0x20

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
X.slotTable = slotTable

-- one 12-byte row -> { kind, vol, bits, effect, stream } (pure)
function X.row(s, o)
  local kind, vol, bits = byte(s, o + 1), byte(s, o + 2), byte(s, o + 3)
  if not bits then return nil end
  local r = { kind = kind, vol = vol, bits = bits }
  if bits % 0x80 >= X.STREAM_BIT then r.stream = u32(s, o + 4)
  elseif kind % 16 == 1 then r.effect, r.group = u16(s, o + 4), math.floor(kind / 16) end
  return r
end

-- the table at (off, n) -> SoundImport rows { [id] = { f = 0x80, g, id } } for the effect rows, + volumes
function X.effectRows(s, off, n)
  local rows, vol, count = {}, {}, 0
  for i = 0, n - 1 do
    local r = X.row(s, off + i * X.SOUNDS_ROW)
    if r and r.effect then
      rows[i] = { f = 0x80, g = r.group, id = r.effect }
      if r.vol ~= 0x80 then vol[i] = r.vol end
      count = count + 1
    end
  end
  return rows, vol, count
end

-- the species' cry sound ids (+0x0C) (pure over a table at off, n rows)
function X.cryIds(s, off, n)
  local out = {}
  for i = 1, n - 1 do
    local v = u16(s, off + i * X.SPECIES_ROW + X.CRY_AT)
    if v and v > 0 then out[i] = v end
  end
  return out
end

-- the stream table's rows on one archive -> { [k] = { head = entry, data = entry } } (pure over Fsys entries)
function X.cryPairs(s, off, n, archiveId, entries)
  local byId = {}
  for _, e in ipairs(entries or {}) do if e.id then byId[e.id % 0x10000] = e end end
  local out = {}
  for k = 0, n - 1 do
    local o = off + k * X.STREAMS_ROW
    if u32(s, o) == archiveId then
      local h, d = byId[math.floor((u32(s, o + 4) or 0) / 0x10000)], byId[math.floor((u32(s, o + 8) or 0) / 0x10000)]
      if h and d and h.fileType == 0x28 and d.fileType == 0x2A then out[k] = { head = h, data = d } end
    end
  end
  return out
end

function X.finish(imp, commonRel)
  local Base = require("src.colosseum.ColosseumImport")
  local SI = require("src.colosseum.SoundImport")
  local Fsys = require("src.colosseum.Fsys")
  local disc = imp.disc
  if not (disc and commonRel) then return nil end
  local doc = { version = 1, cries = {}, cryOf = {}, doorType = {}, doorByFlag = {}, vol = {} }
  -- the effect rows
  local off, n = slotTable(commonRel, X.SOUNDS_SLOT, X.SOUNDS_ROW)
  local rows = {}
  if off then rows, doc.vol, doc.effectRows = X.effectRows(commonRel, off, n) end
  -- the banks (SoundImport's .bnk shape) + its index
  local fs = Fsys.fromDisc(disc, "common.fsys")
  local banks = {}
  for _, name in ipairs(X.BANKS) do
    local function part(sfx) local e = fs and fs:find(name .. sfx, 0); return e and fs:read(e) or nil end
    local sdir, proj, pool = part("_sdir"), part("_proj"), part("_pool")
    local okS, samp = pcall(disc.readFile, disc, "sound/" .. name .. ".samp")
    if sdir and proj and pool and okS and samp then banks[name] = { sdir, proj, pool, samp } end
  end
  local sdoc = SI.build(banks, rows)
  local bytes = 0
  for name, b in pairs(banks) do
    local blob = SI.pack(b[1], b[2], b[3], b[4])
    imp:_write(SI.DIR .. name .. ".bnk", blob)
    bytes = bytes + #blob
  end
  sdoc.songs, sdoc.xd = {}, 19
  sdoc.counts.songs, sdoc.counts.bytes = 0, bytes
  imp:_write(SI.PATH, "return " .. Base.serialize(sdoc) .. "\n")
  -- the species' cries + the cries archive's streams
  local so, sn = slotTable(commonRel, X.SPECIES_SLOT, X.SPECIES_ROW)
  if so then doc.cryOf = X.cryIds(commonRel, so, sn) end
  local cf = disc:find(X.CRIES .. ".fsys")
  local cbytes = 0
  local sto, stn = slotTable(commonRel, X.STREAMS_SLOT, X.STREAMS_ROW)
  if cf and sto then
    local raw = disc:readFile(cf)
    local cfs = raw and Fsys.parse(raw, cf.path)
    local n = 0
    for k, p in pairs(cfs and cfs.archiveId and X.cryPairs(commonRel, sto, stn, cfs.archiveId, cfs.entries) or {}) do
      local h, d = cfs:read(p.head), cfs:read(p.data)
      if h and d and h:sub(1, 4) == "I_SF" then
        local rel = X.CRY_DIR .. k .. ".isf"
        imp:_write(rel, h:sub(1, 0xC0) .. d)
        doc.cries[k] = rel
        cbytes = cbytes + #d
        n = n + 1
      end
    end
    doc.cryCount = n
    raw, cfs = nil, nil
    collectgarbage("step", 2000)
  end
  -- the door rows' kind (+0x07: 0x80121ED8 picks the open / close sound by it)
  local dof, dn = slotTable(commonRel, X.DOORS_SLOT, X.DOORS_ROW)
  if dof then
    for i = 0, dn - 1 do
      local o = dof + i * X.DOORS_ROW
      doc.doorType[i] = byte(commonRel, o + 1 + X.DOOR_TYPE_AT)
      local fl = u16(commonRel, o + 0x0E)
      if fl and fl > 0 and doc.doorByFlag[fl] == nil then doc.doorByFlag[fl] = i end
    end
  end
  imp:_write(X.PATH, "return " .. Base.serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.xdEffects = doc.effectRows
    imp.stats.xdEffectBytes = bytes
    imp.stats.xdCryBytes = cbytes
  end
  return doc, sdoc
end

-- the run-time doc (nil on an older cache)
function X.load(cache)
  if not cache then return nil end
  if cache._xd19 ~= nil then return cache._xd19 or nil end
  local ok, d = pcall(cache.loadLua, cache, X.PATH)
  cache._xd19 = ok and type(d) == "table" and d or false
  return cache._xd19 or nil
end

return X
