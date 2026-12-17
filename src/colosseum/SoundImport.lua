-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SOUND AT IMPORT (round 14, cacheVersion 13). No love.* here.
--
-- From the user's disc into the cache (never the repo):
--   * common_rel's sound table (MusyX.soundTable: the game's sound id ->
--     MusyX group + effect / song id) -> colosseum_sound.lua `ids`
--   * per MusyX bank (common.fsys `<bank>_sdir/_proj/_pool` + the disc's
--     `sound/<bank>.samp`): ONE file colosseum_sound/<bank>.bnk =
--     "CSB1", u32 x4 the sizes of sdir / proj / pool / samp, then the four
--     (the samples stay DSP-ADPCM: 8 bytes per 14 samples, 3.5x smaller
--     than 16-bit PCM; ColosseumAudio decodes one when it first sounds -
--     measured in PROGRESS.md round 14)
--   * the songs (bgm_archive type 0x08 entries) -> colosseum_sound/songs/
--     <name>.son (not played yet: the sequencer is round 15's)
-- Each bank is parsed here once (sample / effect / macro counts, every
-- effect's macro present) and the counts go to the index.

local MusyX = require("src.colosseum.MusyX")

local S = {}

S.PATH = "data/generated/colosseum_sound.lua"
S.DIR = "data/generated/colosseum_sound/"
S.BANKS = { "snd_se", "snd_se_battle", "snd_se_motion", "snd_se_nakigoe", "snd_se_nakigoe2", "snd_music", "snd_music_atmos" }
S.SONG_TYPE = 0x08
S.SONG_ARCHIVE = "bgm_archive.fsys"

local function be32(v)
  return string.char(math.floor(v / 16777216) % 256, math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256)
end

function S.pack(sdir, proj, pool, samp)
  return table.concat({ "CSB1", be32(#sdir), be32(#proj), be32(#pool), be32(#samp), sdir, proj, pool, samp })
end

-- the four parts of a .bnk (or nil)
function S.unpack(b)
  if type(b) ~= "string" or b:sub(1, 4) ~= "CSB1" then return nil end
  local n = {}
  for i = 0, 3 do n[i + 1] = MusyX.u32(b, 4 + 4 * i) end
  local o = 20
  local parts = {}
  for i = 1, 4 do parts[i] = b:sub(o + 1, o + n[i]); o = o + n[i] end
  if #parts[4] ~= n[4] then return nil end
  return parts[1], parts[2], parts[3], parts[4]
end

-- build the index from the parts (pure: tests feed invented banks)
-- banks = { [name] = { sdir, proj, pool, samp } }, rows = MusyX.soundTable rows
function S.build(banks, rows)
  local doc = { version = 1, ids = {}, banks = {}, counts = { ids = 0, effects = 0, samples = 0, macros = 0, missing = 0 } }
  for name, b in pairs(banks) do
    local samples, ns = MusyX.sdir(b[1])
    local groups = MusyX.proj(b[2])
    local pool = MusyX.pool(b[3])
    local fx, missing, songGroups = 0, 0, 0
    local gid
    for _, g in ipairs(groups) do
      gid = gid or g.id
      if g.sfx then
        for _, e in pairs(g.sfx) do
          fx = fx + 1
          if not pool.macros[e.macro] then missing = missing + 1 end
        end
      else songGroups = songGroups + 1 end
    end
    -- the last sample must end inside the .samp
    local over = 0
    for _, r in pairs(samples) do
      if (r.off or 0) + math.ceil((r.n or 0) / 14) * 8 > #b[4] then over = over + 1 end
    end
    doc.banks[name] = { group = gid, file = S.DIR .. name .. ".bnk", samples = ns, effects = fx, macros = pool.count,
      missing = missing, songGroups = songGroups, outside = over, bytes = #b[4] }
    if gid then doc.banks[gid] = name end
    doc.counts.effects = doc.counts.effects + fx
    doc.counts.samples = doc.counts.samples + ns
    doc.counts.macros = doc.counts.macros + pool.count
    doc.counts.missing = doc.counts.missing + missing
  end
  for i, r in pairs(rows or {}) do
    if r.f ~= 0 or r.id ~= 0 or r.g ~= 0 then
      doc.ids[i] = { f = r.f, g = r.g, id = r.id }
      doc.counts.ids = doc.counts.ids + 1
    end
  end
  return doc
end

-- the import step (FieldImport.finish, one pcall'd line)
function S.write(imp, commonRel)
  local disc = imp.disc
  if not disc then return nil end
  local Fsys = require("src.colosseum.Fsys")
  local fs = Fsys.fromDisc(disc, "common.fsys")
  if not fs then return nil end
  local banks = {}
  for _, name in ipairs(S.BANKS) do
    local function part(suffix)
      local e = fs:find(name .. suffix, 0)
      return e and fs:read(e) or nil
    end
    local sdir, proj, pool = part("_sdir"), part("_proj"), part("_pool")
    local samp = disc:readFile("sound/" .. name .. ".samp")
    if sdir and proj and pool and samp then
      banks[name] = { sdir, proj, pool, samp }
    end
  end
  local rows = commonRel and MusyX.soundTable(commonRel) or {}
  local doc = S.build(banks, rows)
  local bytes = 0
  for name, b in pairs(banks) do
    local blob = S.pack(b[1], b[2], b[3], b[4])
    imp:_write(S.DIR .. name .. ".bnk", blob)
    bytes = bytes + #blob
  end
  -- the songs (kept for the sequencer)
  doc.songs = {}
  local ok, bg = pcall(Fsys.fromDisc, disc, S.SONG_ARCHIVE)
  if ok and bg then
    for _, e in ipairs(bg.entries) do
      if e.fileType == S.SONG_TYPE then
        local s = bg:read(e)
        if s then
          imp:_write(S.DIR .. "songs/" .. e.name .. ".son", s)
          doc.songs[#doc.songs + 1] = { name = e.name, id = e.id, size = #s }
          bytes = bytes + #s
        end
      end
    end
  end
  doc.counts.songs = #doc.songs
  doc.counts.bytes = bytes
  imp:_write(S.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.soundIds = doc.counts.ids
    imp.stats.soundEffects = doc.counts.effects
    imp.stats.soundBytes = bytes
  end
  return doc
end

return S
