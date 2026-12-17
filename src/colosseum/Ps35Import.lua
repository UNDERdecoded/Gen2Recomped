-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 35'S IMPORT PIECE (cacheVersion 35): the GPT1 banks' PARTICLE parts
-- (the generator descriptors and their programs, run by Ps35) next to the
-- texture parts Wzx33Import already decodes:
--   * the battle moves' type-3 records (the same wanted .wzx archives as
--     Wzx33Import: its table is read while the archives are collected), with
--     the record body's two words (+0x00 / +0x04: kept by the run-time record
--     at +0x80 / +0x84, 0x801DCAA0)
--   * the world map's bike effect (world_map.fsys `bike_effect_poke`, file
--     type 0x14: the reference 0x0C831400 the journey 0x80025F84 gives the
--     rider through 0x800E3C08) - its particle part and its textures
-- The bytes go into the player's cache as they are on the disc (nothing in
-- the repo).

local M = {}
M.PATH = "data/generated/colosseum_ps35.lua"
M.DIR = "data/generated/colosseum_ps35/"
M.VERSION = 1
M.BIKE = { ARCHIVE = "world_map", NAME = "bike_effect_poke", TYPE = 0x14 }

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- the particle part of the GPT1 bank at o: the bytes from the bank's start up to its texture part
function M.particlePart(s, o)
  if s:sub(o + 1, o + 4) ~= "GPT1" then return nil end
  local cmdAt, texAt = u32(s, o + 4), u32(s, o + 8)
  if not (cmdAt and texAt) or texAt <= cmdAt or o + texAt > #s then return nil end
  return s:sub(o + 1, o + texAt)
end

local function doc(imp)
  imp.ps35 = imp.ps35 or { version = M.VERSION, banks = {}, counts = { banks = 0, bytes = 0 } }
  return imp.ps35
end

function M.collectBike(imp, fs)
  local e = fs:find(M.BIKE.NAME, M.BIKE.TYPE)
  if not e then return end
  local ok, data = pcall(fs.read, fs, e)
  if not (ok and type(data) == "string") then return end
  local o = (data:find("GPT1", 1, true) or 0) - 1
  if o < 0 then return end
  local part = M.particlePart(data, o)
  if not part then return end
  local d = doc(imp)
  local file = M.DIR .. "bike_effect.gpt"
  imp:_write(file, part)
  d.counts.bytes = d.counts.bytes + #part
  -- its textures (the same decode as Wzx33Import's)
  local W = require("src.colosseum.Wzx33Import")
  local Gx = require("src.colosseum.GxTexture")
  local TexCodec = require("src.colosseum.TexCodec")
  local groups = {}
  for g, grp in ipairs(W.textureGroups(data, o) or {}) do
    local gg = { w = grp.w, h = grp.h, fmt = grp.fmt, frames = {} }
    for i, off in ipairs(grp.images) do
      local okd, rgba = pcall(Gx.decode, data, off, grp.w, grp.h, grp.fmt)
      if okd and type(rgba) == "string" then
        local f = ("%sbike_%d_%d.crgb"):format(M.DIR, g, i)
        imp:_write(f, TexCodec.packRgba(rgba, grp.w, grp.h, true))
        gg.frames[#gg.frames + 1] = f
      end
    end
    groups[#groups + 1] = gg
  end
  d.bike = { file = file, groups = groups }
end

function M.collect(imp, fs, archive)
  if archive == M.BIKE.ARCHIVE then pcall(M.collectBike, imp, fs) end
  if not archive:match("^wzx_") then return end
  local w = imp.wzx33
  if not (w and w.wantIds and w.wantIds[fs.archiveId]) then return end
  local W = require("src.colosseum.Wzx33Import")
  local d = doc(imp)
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x20 then
      local ok, data = pcall(fs.read, fs, e)
      if ok and type(data) == "string" then
        local recs = {}
        for _, r in ipairs(W.bankRecords(data)) do
          local part = M.particlePart(data, r.bank)
          if part then
            local file = ("%s%s_%d.gpt"):format(M.DIR, archive, r.id)
            imp:_write(file, part)
            -- the record body (0x10 / 0x14 before the bank): its two words
            local body = r.bank - ((u32(data, r.bank - 0x14 + 8) == r.size) and 0x14 or 0x10)
            recs[#recs + 1] = { id = r.id, file = file, w0 = u32(data, body), w1 = u32(data, body + 4) }
            d.counts.banks = d.counts.banks + 1
            d.counts.bytes = d.counts.bytes + #part
          end
        end
        d.banks[fs.archiveId] = { archive = archive, recs = recs }
      end
    end
  end
end

function M.write(imp)
  local d = doc(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  imp.stats.ps35Banks, imp.stats.ps35Bytes = d.counts.banks, d.counts.bytes
  imp.ps35 = nil
end

return M
