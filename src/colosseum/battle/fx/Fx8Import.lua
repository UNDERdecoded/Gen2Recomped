-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX ROUND 8 FOR THE CACHE (needs a cacheVersion bump - the coordinator owns the number). No love.*.
-- From the player's disc at import time:
--   * THE SPECIES' OWN SEQUENCES (start.dol 0x801DDEE4, the move -> sequence lookup): when the battler the
--     sequence is loaded on is a POKeMON (handler +0x75) the 16-byte rows of the table at 0x80373750 are
--     searched first (+0x00 u8 variant, +0x02 u16 species (handler +0x70), +0x04 u16 move, +0x08 u32 archive
--     id, +0x0C u32 file; both words non-zero): kind 1 (the attacker's) rows 1 .. 0x11B, kind 2 (the
--     defender's) 0x11E .. 0x129, kind 3 0x12C .. 0x15D, kind 4 row 0x160; a non-zero variant byte (the effect
--     class's second function's result) for kinds 1 / 3 searches rows 0x162 .. 0x16D instead when it is
--     below 0x801DDC10's count. Only then the move's own row (round 33's table). SELF-DESTRUCT / EXPLOSION
--     have their own for GRAVELER and ELECTRODE (wzx_jibaku_golone / _marumine, wzx_daibakuhatsu_marumine).
--   * A SEQUENCE'S END MARKER (start.dol 0x801DC014 type 1 body, 0x801D81CC case 1): a type-1 record (691 on
--     the disc) is a timer - body +0x00 mode (0: +0x04 ticks x the frame rate / 60 (0x800D37CC), 1: +0x04
--     ticks, 2: a float, 3: a list, none), started at its key time like any record; when it runs out it
--     sets the sequence's done byte (+0x15: -1, or 1), the sequence update (0x801DB988) then reports it over
--     and waitanimation 6 (0x801DA5C4) / the attacker's wait (0x801DA94C) let the battle go on. Round 1 waited
--     for the last record's last key instead.
-- Written: colosseum_fx8.lua = { version, species = { [kind] = { [species] = { [move] = archive } } },
--   variants = { [kind] = { [species] = { [move] = { [variant] = archive } } } }, ends = { [archive] = {
--   { rec, mode, ticks } } }, counts }.

local M = {}
M.PATH = "data/generated/colosseum_fx8.lua"
M.VERSION = 1
M.TABLE = 0x80373750
M.ROW = 0x10
-- row ranges per kind (0x801DDEE4: first row, row after the last)
M.RANGES = { [1] = { 1, 0x11C }, [2] = { 0x11E, 0x12A }, [3] = { 0x12C, 0x15E }, [4] = { 0x160, 0x160 } }
M.VARIANT_RANGE = { 0x162, 0x16E }
M.WZX_FILE = 0x20

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
M.u16, M.u32 = u16, u32

local function doc(imp)
  imp.fx8 = imp.fx8 or { version = M.VERSION, species = {}, variants = {}, ends = {},
    counts = { species = 0, variants = 0, ends = 0, seqs = 0 } }
  return imp.fx8
end

-- the species table (pure: tbl = the table's bytes from its first row; tests feed invented rows)
function M.speciesRows(tbl)
  local species, variants, ns, nv = {}, {}, 0, 0
  local function row(i)
    local o = i * M.ROW
    if o + M.ROW > #tbl then return nil end
    return byte(tbl, o + 1), u16(tbl, o + 2), u16(tbl, o + 4), u32(tbl, o + 8), u32(tbl, o + 12)
  end
  for kind, r in pairs(M.RANGES) do
    for i = r[1], r[2] - 1 do
      local var, sp, mv, arc, file = row(i)
      if arc and arc ~= 0 and file ~= 0 and sp and sp > 0 and mv and mv > 0 then
        species[kind] = species[kind] or {}
        species[kind][sp] = species[kind][sp] or {}
        if species[kind][sp][mv] == nil then species[kind][sp][mv] = arc; ns = ns + 1 end
      end
    end
  end
  for i = M.VARIANT_RANGE[1], M.VARIANT_RANGE[2] - 1 do
    local var, sp, mv, arc, file = row(i)
    if arc and arc ~= 0 and file ~= 0 and sp and mv and var and var > 0 then
      -- the variant rows serve kinds 1 / 3 (0x801DDF48: not kind 2 / 4)
      for _, kind in ipairs({ 1, 3 }) do
        variants[kind] = variants[kind] or {}
        variants[kind][sp] = variants[kind][sp] or {}
        variants[kind][sp][mv] = variants[kind][sp][mv] or {}
        variants[kind][sp][mv][var] = arc
      end
      nv = nv + 1
    end
  end
  return species, variants, ns, nv
end

-- a type-1 record's timer in ticks at 60 frames a second (nil: no timer)
function M.timerTicks(mode, value)
  if mode == 0 or mode == 1 then return value end
  return nil
end

-- every type-1 record of one sequence file (s = the wzx file's bytes): { { rec, mode, ticks } }
function M.endsOf(s)
  local W = require("src.colosseum.battle.fx.WzxWalk")
  local seq = W.walk(s)
  if not seq then return nil end
  local out = {}
  for i, r in ipairs(seq.recs) do
    if r.type == 1 and r.body then
      local mode, v = W.u32(s, r.body), W.s32(s, r.body + 4)
      out[#out + 1] = { rec = i, mode = mode, ticks = M.timerTicks(mode, v) }
    end
  end
  return out
end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^wzx_") then return end
  local d = doc(imp)
  for _, e in ipairs(fs.entries) do
    if e.fileType == M.WZX_FILE then
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then
        local okE, list = pcall(M.endsOf, s)
        if okE and list then
          d.counts.seqs = d.counts.seqs + 1
          if #list > 0 then d.ends[fs.archiveId] = list; d.counts.ends = d.counts.ends + #list end
        end
      end
      break
    end
  end
end

function M.build(imp)
  local d = doc(imp)
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if okD and type(dol) == "string" then
    local UL = require("src.colosseum.UiLayout")
    local secs = UL.sections(dol)
    local o = UL.offsetOf(secs, M.TABLE)
    if o then
      local tbl = dol:sub(o + 1, o + M.ROW * M.VARIANT_RANGE[2])
      d.species, d.variants, d.counts.species, d.counts.variants = M.speciesRows(tbl)
    end
  end
  return d
end

function M.write(imp)
  local d = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then imp.stats.fx8Species, imp.stats.fx8Ends = d.counts.species, d.counts.ends end
  imp.fx8 = nil
  return d
end

-- run time: the cache's document (nil on an older cache)
function M.load(f)
  if not f then return nil end
  if f._fx8 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, M.PATH)
    f._fx8 = ok and type(v) == "table" and v or false
  end
  return f._fx8 or nil
end

return M
