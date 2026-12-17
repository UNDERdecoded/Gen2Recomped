-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX ROUND 12 FOR THE CACHE: the POKeMON MODELS' OWN PARTICLES (MOLTRES's head / wing / tail flames, CHARIZARD's
-- tail flame, the gas of GASTLY / KOFFING / WEEZING, BLASTOISE's cannons ...). Needs a cacheVersion bump (the
-- coordinator / STORY owns the number); an older cache has no file and the run time draws none. No love.*.
--
-- FROM CODE (start.dol, USA):
--   * the .pkx header's +0x04 (the trailing block's size) is a whole GPT1 BANK (particle part + textures) right
--     after the DAT (32-byte aligned). The battle model maker's load 0x801DD45C: when the handler has one
--     (+0x0C), 0x801195AC loads it ("GPT1", version 0x43, 0x8016A17C) and 0x800E3C08 gives it to the model's
--     handler (+0x144). The summary's viewer (0x8010A88C) makes its model the same way.
--   * the model's CLIPS carry HSD PARTICLE TRACKS (AObj track type 40, HSD_A_J_PTCL) on some joints: each key is
--     a u32 (value format 0x00 read as an integer, LITTLE-endian like every key value) followed by its wait (the
--     7-bit packed count, also after op 6 KEY); value & 0x3F = a bank number (3 on the disc; ignored, below),
--     value >> 6 = the GENERATOR (descriptor) index. The anim update (0x801A20C8 at 0x801A29D4, or the queued
--     list of the JObj +0x18 run by 0x80197344) calls the particle callback (r13 - 0x5580 / - 0x55E0, set to
--     0x80119BD0 by 0x801198F8) with (0, value & 0x3F, value >> 6 & 0xFFFFFF, jobj).
--   * 0x80119BD0: walks the JObj up to its root, finds the handler (0x800E3B6C) and ITS bank (+0x144 - the bank
--     argument is not used), the joint's index in the model (0x800EE22C, 0 = the root: the depth-first order)
--     and makes the generator (0x801190DC -> 0x80173718); the generator then FOLLOWS that joint every frame
--     (wrapper +0x44 = the handler's +0x148 mode, +0x48 handler, +0x4C joint; 0x801183EC: mode 1 (the handler's
--     default, 0x800E5220) = the joint's world POSITION, no turn, scale 1).
-- 15 .pkx carry a bank and such tracks on the USA disc (the fire / gas / water ones; many other fire POKeMON draw
-- their flames with their own textures, not particles).
-- Written: colosseum_ptcl12.lua = { version, models = { [archive] = { bank = file, groups = { { w, h, fmt,
--   images } }, clips = { [clip (1-based, the importer's clip order)] = { { j = joint (0-based), keys = { { t, gen,
--   bank } } } } } } }, counts }, and the banks as data/generated/colosseum_ptcl12/<archive>.gpt1.

local M = {}
M.PATH = "data/generated/colosseum_ptcl12.lua"
M.DIR = "data/generated/colosseum_ptcl12/"
M.VERSION = 1
M.FILE_TYPE = 0x1E
M.TRACK_PTCL = 40
M.MAX_KEYS = 256

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function align32(n) return floor((n + 0x1F) / 0x20) * 0x20 end

-- pure: a PTCL track's key stream (bytes s from 0-based o, len bytes, value format vfmt) -> { { t, gen, bank } }
function M.decodeKeys(s, o, len, vfmt)
  local p, stop = o, o + len
  local function rd() if p >= stop then error("short", 0) end; p = p + 1; return byte(s, p) end
  local function packed()
    local v, sh = 0, 0
    for _ = 1, 5 do
      local b = rd()
      v = v + (b % 128) * 2 ^ sh
      sh = sh + 7
      if b < 128 then break end
    end
    return v
  end
  local kind = floor((vfmt or 0) / 32) * 32
  local function value()
    if kind == 0x00 then local a, b, c, d = rd(), rd(), rd(), rd(); return ((d * 256 + c) * 256 + b) * 256 + a
    elseif kind == 0x20 or kind == 0x40 then local a, b = rd(), rd(); return b * 256 + a
    else return rd() end
  end
  local keys, clock = {}, 0
  local ok, err = pcall(function()
    while p < stop and #keys < M.MAX_KEYS do
      local h = rd()
      local op = h % 16
      local count = floor(h / 16) % 8
      if h >= 128 then
        local sh = 3
        for _ = 1, 4 do local b = rd(); count = count + (b % 128) * 2 ^ sh; sh = sh + 7; if b < 128 then break end end
      end
      count = count + 1
      if op == 0 then break end
      for _ = 1, count do
        local v = 0
        if op ~= 5 then v = value() end
        if op == 4 or op == 5 then value() end -- a slope (not used by particle tracks)
        local wait = (op ~= 5) and packed() or 0
        if op ~= 5 then keys[#keys + 1] = { t = clock, gen = floor(v / 64) % 0x1000000, bank = v % 64 } end
        clock = clock + wait
      end
    end
  end)
  if not ok and #keys == 0 then return nil, err end
  return keys, clock
end

-- pure: one .pkx file -> { bankAt, bankSize, clips = { [clip] = { { j, keys } } } } or nil
function M.parsePkx(s)
  if type(s) ~= "string" or #s < 0x40 then return nil end
  local datSize, trail = u32(s, 0), u32(s, 4)
  if not (datSize and trail and datSize > 0 and 0x40 + datSize <= #s) then return nil end
  local out = { clips = {}, tracks = 0 }
  if trail > 0x20 then
    local at = 0x40 + align32(datSize)
    if s:sub(at + 1, at + 4) == "GPT1" and at + trail <= #s then out.bankAt, out.bankSize = at, trail end
  end
  local okD, dat = pcall(require("src.colosseum.HalDat").parse, s:sub(0x41, 0x40 + datSize), "pkx")
  if not (okD and dat) then return out end
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd)
  local set = list and dat:ptr(list)
  local aj = set and dat:ptr(set + 4)
  for k = 0, 255 do
    local root = aj and dat:ptr(aj + k * 4)
    if not root then break end
    local index, guard, found = 0, 0, {}
    local function walk(n)
      while n and guard < 8192 do
        guard = guard + 1
        index = index + 1
        local aobj = dat:ptr(n + 8)
        if aobj then
          local fo, g = dat:ptr(aobj + 8), 0
          while fo and g < 64 do
            g = g + 1
            if dat:u8(fo + 0x0C) == M.TRACK_PTCL then
              local data, len = dat:ptr(fo + 0x10), dat:u32(fo + 4)
              local keys = data and len and len > 0 and M.decodeKeys(dat.raw, 0x20 + data, len, dat:u8(fo + 0x0D))
              if keys and #keys > 0 then
                local st = dat:f32(fo + 8) or 0
                if st ~= 0 then for _, key in ipairs(keys) do key.t = key.t - st end end
                found[#found + 1] = { j = index - 1, keys = keys }
                out.tracks = out.tracks + 1
              end
            end
            fo = dat:ptr(fo)
          end
        end
        local c = dat:ptr(n)
        if c then walk(c) end
        n = dat:ptr(n + 4)
      end
    end
    walk(root)
    if #found > 0 then out.clips[k + 1] = found end
  end
  return out
end

local function doc(imp)
  imp.ptcl12 = imp.ptcl12 or { version = M.VERSION, models = {}, counts = { models = 0, tracks = 0, banks = 0 } }
  return imp.ptcl12
end

-- per archive (FieldImport.collect): a pkx_ archive's bank + particle tracks
function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^pkx_") then return end
  local e
  local name = archive:sub(5)
  e = fs.find and fs:find(name, M.FILE_TYPE)
  if not e then for _, x in ipairs(fs.entries or {}) do if x.fileType == M.FILE_TYPE then e = x; break end end end
  if not e then return end
  local ok, s = pcall(fs.read, fs, e)
  if not (ok and type(s) == "string") then return end
  local r = M.parsePkx(s)
  if not (r and r.bankAt and r.tracks > 0) then return end
  local d = doc(imp)
  local b = s:sub(r.bankAt + 1, r.bankAt + r.bankSize)
  local file = M.DIR .. archive .. ".gpt1"
  imp:_write(file, b)
  local groups = {}
  for _, grp in ipairs(require("src.colosseum.Wzx33Import").textureGroups(b, 0) or {}) do
    groups[#groups + 1] = { w = grp.w, h = grp.h, fmt = grp.fmt, images = grp.images }
  end
  d.models[archive] = { bank = file, groups = groups, clips = r.clips }
  d.counts.models = d.counts.models + 1
  d.counts.banks = d.counts.banks + 1
  d.counts.tracks = d.counts.tracks + r.tracks
end

function M.write(imp)
  local d = doc(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then imp.stats.ptcl12 = d.counts.models end
  imp.ptcl12 = nil
  return d
end

-- run time: the cache's document (nil on an older cache)
function M.load(f)
  if not (f and f.cache) then return nil end
  if f._ptcl12 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, M.PATH)
    f._ptcl12 = ok and type(v) == "table" and v or false
  end
  return f._ptcl12 or nil
end

return M
