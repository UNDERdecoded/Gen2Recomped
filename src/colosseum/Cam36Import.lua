-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 36'S IMPORT PIECE (cacheVersion 36): what the BATTLE CAMERA reads
-- (battle/BattleCam36 runs it). No love.* here.
--
-- From the disc, into the player's cache (nothing in the repo):
--   * every wzx_ sequence's head as 0x801DC5F0 keeps it: the kind (+0x00), the
--     flags (+0x08; mode <= 3 adds 0x78, mode <= 5 clears 0x8000 .. 0x100000),
--     the effect joint row (the run-time byte +0x17: 2, or the word +0x0C in
--     mode 5) and - when the head carries a DAT (+0x14 bytes at the 32-byte
--     boundary after +0x37, loaded into bank 20000 and its "scene_data"
--     camera registered: 0x801012E8) - that CAMERA ANIMATION (EventCamera's
--     decode: the CObj, its eye / interest WObj tracks, the fov track);
--   * the .pkx motion rows as the model maker 0x801DD5E8 copies them
--     (0xD0-byte file rows -> 0xD4 run-time rows): +0x00 the timing count,
--     +0x08, the timings from +0x0C (frames), the joint words +0x4C .. +0x88;
--   * start.dol's battle-camera constants: the small-data floats the shot code
--     reads (r2 - 0x54C8 .. - 0x5300, r2 - 0x5F80 .. - 0x5F30) and the two
--     zoom TIMELINE tables (0x80371F60: 8 rows, 0x803721C0: 13 rows; 0x4C
--     bytes: a weight, two 0x24-byte segments) that 0x801D2B4C picks from.

local M = {}
M.PATH = "data/generated/colosseum_cam36.lua"
M.VERSION = 1
M.WZX_FILE = 0x20
M.PKX_FILE = 0x1E
M.MOTION_ROW = 0xD0
M.SDA = { { -0x54C8, -0x5300 }, { -0x5F80, -0x5F30 } }
M.TIMELINES = { A = { 0x80371F60, 8 }, B = { 0x803721C0, 13 } }
M.TIMELINE_ROW = 0x4C

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32 = f32
local function q(v) return v and math.floor(v * 100000 + 0.5) / 100000 end

-- ---- the sequence head (pure) ---------------------------------------------------------------
-- s = a .wzx file -> { kind, flags, mode, j17, datOff, datSize } (0x801DC46C + 0x801DC5F0)
function M.head(s)
  if type(s) ~= "string" or #s < 0x100 then return nil end
  local top = (s32(s, 0x68) == 1) and 0x6C or 0x70
  local kind, flags, w0c, mode, size = s32(s, top), u32(s, top + 8), s32(s, top + 0x0C), s32(s, top + 0x10), u32(s, top + 0x14)
  if not (kind and flags and mode) then return nil end
  local h = { kind = kind, mode = mode, j17 = 2 }
  if mode == 5 then h.j17 = w0c end
  h.flags = flags -- as stored; M.keepFlags applies 0x801DC5F0's changes
  if mode ~= 1 and mode ~= 2 and size and size > 0 then
    h.datOff = math.floor((top + 0x37) / 32) * 32
    h.datSize = size
  end
  return h
end

-- the flag word 0x801DC5F0 keeps (pure arithmetic: bit k set?)
local function has(v, b) return math.floor(v / b) % 2 == 1 end
M.has = has
function M.keepFlags(flags, mode)
  if mode <= 3 then
    for _, b in ipairs({ 0x08, 0x10, 0x20, 0x40 }) do if not has(flags, b) then flags = flags + b end end
  end
  if mode <= 5 then
    for _, b in ipairs({ 0x8000, 0x10000, 0x20000, 0x40000, 0x80000, 0x100000 }) do if has(flags, b) then flags = flags - b end end
  end
  return flags
end

-- ---- .pkx motion rows (pure) ----------------------------------------------------------------------
function M.motionRows(s)
  if type(s) ~= "string" or #s < 0x40 then return nil end
  local dat, trail, count = u32(s, 0), u32(s, 4), u32(s, 8)
  if not (dat and dat > 0 and dat < #s and count and count <= 64) then return nil end
  local function a32(n) return math.floor((n + 0x1F) / 0x20) * 0x20 end
  local o = 0x40 + a32(dat)
  if trail and trail > 0 then o = o + a32(trail) end
  local rows = {}
  for k = 0, count - 1 do
    local b = o + k * M.MOTION_ROW
    if b + M.MOTION_ROW > #s then break end
    local r = { c = s32(s, b), w8 = s32(s, b + 8), t = {}, j = {} }
    for i = 0, 15 do r.t[i] = s32(s, b + 0x0C + 4 * i) end
    for i = 0, 15 do r.j[i] = s32(s, b + 0x4C + 4 * i) end
    rows[k] = r
  end
  return rows
end

-- ---- start.dol constants (pure) ----------------------------------------------------------------
function M.dolConstants(dol)
  local UL = require("src.colosseum.UiLayout")
  local PI = require("src.colosseum.PkxImport")
  local secs = UL.sections(dol)
  local r2 = PI.findR2(dol, secs)
  if not r2 then return nil end
  local K = {}
  for _, rg in ipairs(M.SDA) do
    for off = rg[1], rg[2], 4 do
      local o = UL.offsetOf(secs, r2 + off)
      if o then K[off] = q(f32(dol, o)) end
    end
  end
  local T = {}
  for name, t in pairs(M.TIMELINES) do
    local rows = {}
    for i = 0, t[2] - 1 do
      local o = UL.offsetOf(secs, t[1] + i * M.TIMELINE_ROW)
      if o then
        local r = { weight = q(f32(dol, o)), seg = {} }
        for sgi = 0, 1 do
          local b = o + 4 + sgi * 0x24
          r.seg[sgi + 1] = { type = s32(dol, b), dur = s32(dol, b + 4), c = { q(f32(dol, b + 8)), q(f32(dol, b + 0x0C)), q(f32(dol, b + 0x10)) },
            first = s32(dol, b + 0x18), profile = s32(dol, b + 0x1C), anchor = s32(dol, b + 0x20) }
        end
        rows[#rows + 1] = r
      end
    end
    T[name] = rows
  end
  return { K = K, timelines = T }
end

-- ---- the import ----------------------------------------------------------------------------------
local function doc(imp)
  imp.cam36 = imp.cam36 or { version = M.VERSION, seqs = {}, names = {}, pkx = {}, counts = { seqs = 0, cams = 0, pkx = 0 } }
  return imp.cam36
end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" then return end
  if archive:match("^wzx_") then
    local d = doc(imp)
    for _, e in ipairs(fs.entries) do
      if e.fileType == M.WZX_FILE then
        local ok, s = pcall(fs.read, fs, e)
        local h = ok and M.head(s)
        if h then
          local rec = { name = archive, kind = h.kind, flags = M.keepFlags(h.flags, h.mode), mode = h.mode, j17 = h.j17 }
          if h.datOff then
            local HalDat = require("src.colosseum.HalDat")
            local okD, dat = pcall(HalDat.parse, s:sub(h.datOff + 1, h.datOff + h.datSize))
            local okC, cam = false, nil
            if okD and dat then okC, cam = pcall(require("src.colosseum.EventCamera").decode, dat) end
            if okC and cam then rec.cam = cam; d.counts.cams = d.counts.cams + 1 end
          end
          d.seqs[fs.archiveId] = rec
          d.names[archive] = fs.archiveId
          d.counts.seqs = d.counts.seqs + 1
        end
        break
      end
    end
  elseif archive:match("^pkx_") then
    local d = doc(imp)
    for _, e in ipairs(fs.entries) do
      if e.fileType == M.PKX_FILE then
        local ok, s = pcall(fs.read, fs, e)
        local rows = ok and M.motionRows(s)
        if rows then d.pkx[archive] = rows; d.counts.pkx = d.counts.pkx + 1 end
        break
      end
    end
  end
end

function M.write(imp)
  local d = doc(imp)
  local dol = imp.disc and imp.disc:readDol()
  if type(dol) == "string" then
    local ok, c = pcall(M.dolConstants, dol)
    if ok and c then d.K, d.timelines = c.K, c.timelines end
  end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  imp.stats.cam36Seqs, imp.stats.cam36Cams, imp.stats.cam36Pkx = d.counts.seqs, d.counts.cams, d.counts.pkx
  imp.cam36 = nil
end

return M
