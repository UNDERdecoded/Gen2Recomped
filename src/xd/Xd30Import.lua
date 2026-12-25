-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, CACHE 30 (-- xd30c, XD-CACHE-30, user-approved 29 -> 30): THE OPENING's PARTICLE BANKS, THE LENS FLARE
-- (raw) AND THE BOOT LOGOS' PICTURES. No love.* here; nothing from the disc in the repo (all read at import).
-- Queued by XD-OPENING (docs/xd/PLAN.md "Round 39 r6"):
--   * opening_event.fsys: its type-0x14 files are particle banks (lugiamouth, shipsphere, shipleave, tractorbeam_rel on
--     the USA disc). XD's bank loader 0x8012D5B4 takes 'GPT1' version 0x43 (Colosseum's: Ps35) and GSparticle 3.2
--     (magic 0x01F056DA: Xd18Ptcl). Each bank is kept whole (data/generated/xd_open30/<name>.gpt1 or .p32) with its
--     texture groups (Wzx33Import.textureGroups / Xd17Bank.textures) and its GENERATOR TABLE: the descriptor rows
--     (first .. n - 1) and the roots (rows no other program starts: the ones a caller starts; Ps35.scan).
--   * opening_event's type-0x22 file op_lensflare (the lens flare native 0.157 asks for): a format not decoded - kept
--     raw (.raw) with its id / size.
--   * nintendo_logo.fsys / genius_logo.fsys: their type-0x12 pictures (GTX, as poke_face's faces: Xd8Import) kept as
--     read (.gtx). The logo movies (movie_gs_logo / movie_tpc_logo) go through Xd22MovieImport's patterns.
-- Written: xd_r30.lua = { version, opening = { banks = { [name] = { id, type, file, size, fmt = "gpt1" | "p32" | "raw",
--   groups, first, n, roots } }, raw = { [name] = { id, type, file, size } } }, logos = { [name] = { archive, id,
--   file, size } }, counts }.

local M = {}
M.PATH = "data/generated/xd_r30.lua"
M.DIR = "data/generated/xd_open30/"
M.VERSION = 1
M.OPENING = "opening_event"
M.BANK_TYPE, M.RAW_TYPE, M.PIC_TYPE = 0x14, 0x22, 0x12
M.LOGO_ARCHIVES = { nintendo_logo = true, genius_logo = true }
M.P32_MAGIC = 0x01F056DA

local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

local function doc(imp)
  imp.xd30 = imp.xd30 or { version = M.VERSION, opening = { banks = {}, raw = {} }, logos = {}, counts = { banks = 0, raw = 0, logos = 0 } }
  return imp.xd30
end

local function safe(name, id) return ((name and name ~= "") and tostring(name) or ("id%04X"):format(id or 0)):gsub("[^%w_%-]", "_") end

-- (pure) a particle bank's description: fmt, texture groups, generator table
function M.describe(b)
  local out = { size = #b }
  if b:sub(1, 4) == "GPT1" then
    out.fmt = "gpt1"
    local groups = {}
    local okG, gl = pcall(require("src.colosseum.Wzx33Import").textureGroups, b, 0)
    for _, g in ipairs(okG and gl or {}) do groups[#groups + 1] = { w = g.w, h = g.h, fmt = g.fmt, images = g.images } end
    out.groups = groups
    local P = require("src.colosseum.Ps35")
    local okB, bank = pcall(P.parseBank, b, 0)
    if okB and bank then
      out.first, out.n, out.ver = bank.first, bank.n, bank.version
      local okS, sc = pcall(P.scan, bank)
      if okS and sc then out.roots = sc.roots end
    end
  elseif u32(b, 0) == M.P32_MAGIC then
    out.fmt = "p32"
    local XB = require("src.xd.Xd17Bank")
    local okH, h = pcall(XB.head, b)
    if okH and type(h) == "table" then out.first, out.n = 0, h.gens or h.generators or h[1] end
    local okT, gs = pcall(XB.textures, b)
    if okT and type(gs) == "table" then out.groups = gs end
  else
    out.fmt = "raw"
  end
  return out
end

function M.collect(imp, fs, archive)
  if archive == M.OPENING then
    local d = doc(imp)
    for _, e in ipairs(fs.entries or {}) do
      local t = e.fileType
      if t == M.BANK_TYPE or t == M.RAW_TYPE then
        local ok, b = pcall(fs.read, fs, e)
        if ok and type(b) == "string" and #b > 0 then
          local name = safe(e.name, e.id)
          if t == M.BANK_TYPE then
            local r = M.describe(b)
            r.file = M.DIR .. name .. (r.fmt == "gpt1" and ".gpt1" or (r.fmt == "p32" and ".p32" or ".raw"))
            r.id, r.type = e.id, t
            imp:_write(r.file, b)
            d.opening.banks[name] = r
            d.counts.banks = d.counts.banks + 1
          else
            local r = { id = e.id, type = t, size = #b, file = M.DIR .. name .. ".raw" }
            imp:_write(r.file, b)
            d.opening.raw[name] = r
            d.counts.raw = d.counts.raw + 1
          end
        end
      end
    end
  elseif M.LOGO_ARCHIVES[archive] then
    local d = doc(imp)
    for _, e in ipairs(fs.entries or {}) do
      if e.fileType == M.PIC_TYPE then
        local ok, b = pcall(fs.read, fs, e)
        if ok and type(b) == "string" and #b > 0 then
          local name = safe(e.name, e.id)
          local r = { archive = archive, id = e.id, size = #b, file = M.DIR .. name .. ".gtx" }
          imp:_write(r.file, b)
          d.logos[name] = r
          d.counts.logos = d.counts.logos + 1
        end
      end
    end
  end
end

function M.finish(imp)
  local d = doc(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then imp.stats.xd30banks, imp.stats.xd30logos = d.counts.banks, d.counts.logos end
  imp.xd30 = nil
  return d
end

-- run time: the cache's document (nil on a cache <= 29)
function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
