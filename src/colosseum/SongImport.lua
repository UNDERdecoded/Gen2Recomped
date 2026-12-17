-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SONG ROWS AT IMPORT (round 15, cacheVersion 14). No love.* here.
--
-- How the game finds a song (read from start.dol): the music call
-- (0x80165A44, native 104's function) indexes the sound table (common_rel,
-- r13 - 0x7874, 12-byte rows) by the game's id; a song row (flags without
-- 0x40) has +0x01 the MusyX group, +0x03 an index into the BGM FILE TABLE
-- and +0x04 the MusyX song id (the group's MIDI setup). The BGM file table
-- is common_rel's table behind the DOL global r13 - 0x79EC (0x80478E34;
-- its count behind r13 - 0x79F0): 8-byte rows, u32 the bgm_archive file id
-- (archive entry id << 16 | type 0x08 << 8), u32 a name offset; a zero id is
-- an empty row. Rows with flags 0x40 (with 0x80) are effects the music call
-- starts in the music's place.
--
-- Written: colosseum_music.lua = { version, rows = { [game id] = { file =
-- the song's archive name (colosseum_sound/songs/<file>.son), song, group,
-- a = byte +0x02 (not read) } | { fx = true, g, id } }, files = { [i] = name } }.

local MusyX = require("src.colosseum.MusyX")

local I = {}

I.PATH = "data/generated/colosseum_music.lua"
I.FILE_SLOT = 0x80478E34
I.ROW = 8

-- pure: (sound-table rows, file table rows {fid}, archive ids -> names) -> doc
function I.build(rows, fileRows, names)
  local doc = { version = 1, rows = {}, files = {}, counts = { songs = 0, fx = 0, files = 0, missing = 0 } }
  for i, fr in pairs(fileRows or {}) do
    local name = fr.fid and fr.fid > 0 and names[math.floor(fr.fid / 65536)]
    if name then doc.files[i] = name; doc.counts.files = doc.counts.files + 1 end
  end
  for id, r in pairs(rows or {}) do
    if r.f >= 0x80 and math.floor(r.f / 0x40) % 2 == 1 then
      doc.rows[id] = { fx = true, g = r.g, id = r.id }
      doc.counts.fx = doc.counts.fx + 1
    elseif r.f < 0x80 and (r.id ~= 0 or r.b ~= 0 or r.g ~= 0) then
      local file = doc.files[r.b]
      doc.rows[id] = { file = file, song = r.id, group = r.g, a = r.a }
      doc.counts.songs = doc.counts.songs + 1
      if not file then doc.counts.missing = doc.counts.missing + 1 end
    end
  end
  return doc
end

-- common_rel's BGM file table: { [i] = { fid } } (0-based)
function I.fileTable(relBytes)
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(relBytes)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), I.FILE_SLOT)
  if not off or not n or n <= 0 or n > 1024 or off + n * I.ROW > #m.raw then return nil end
  local out = {}
  for i = 0, n - 1 do out[i] = { fid = MusyX.u32(m.raw, off + i * I.ROW) } end
  return out, n
end

-- the import step (FieldImport.finish, one pcall'd line)
function I.write(imp, commonRel)
  if not commonRel or not imp.disc then return nil end
  local rows = MusyX.soundTable(commonRel)
  local files = I.fileTable(commonRel)
  if not rows or not files then return nil end
  local names = {}
  local ok, bg = pcall(require("src.colosseum.Fsys").fromDisc, imp.disc, "bgm_archive.fsys")
  if ok and bg then
    for _, e in ipairs(bg.entries) do if e.fileType == 0x08 then names[e.id] = e.name end end
  end
  local doc = I.build(rows, files, names)
  -- round 16 (cacheVersion 15): the MusyX runtime's tables (volume / pan / MIDI-to-time)
  local okL, law = pcall(function() return require("src.colosseum.MusyXLaw").read(imp.disc:readDol()) end)
  if okL and law then law.found = nil; doc.law = law end
  imp:_write(I.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.songRows = doc.counts.songs end
  return doc
end

return I
