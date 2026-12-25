-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, CACHE 34 (-- xdcache34, XD-CACHE-34, user-approved 33 -> 34): THE ROBO KYOGRE CROSSING's DATA.
-- No love.* here; nothing from the disc in the repo (all read at import).
--   * mechkyogre_movedemo.fsys: the two nulls null_umi_r1 / null_umi_l1 (Xd45Kyogre.collect / decodeNull) -> paths,
--     which Xd45Kyogre's cachedPaths reads in place of its labelled M.PATHS (V34 candidate 2, xd45s).
--   * the same archive's six spray particle banks (ids 0x2139, 0x213A, 0x213B, 0x213C, 0x21DE, 0x21DF: ptl / teil / arm
--     on joints 5 / 0x13 / 0x1A / 0xC, V34 candidate 3, xd46s), kept whole (data/generated/xd_r45/<name>.p32 | .gpt1 |
--     .raw) with Xd30Import.describe's texture groups / generator table. No runtime reader yet (the spray itself is
--     not ported): the data is there so the port needs no further bump.
-- Written: xd_r45.lua = { version, paths = { [0] = path, [1] = path }, banks = { [name] = { id, type, file, size,
--   fmt, groups, first, n, roots } }, counts }.

local M = {}
M.VERSION = 1
M.DIR = "data/generated/xd_r45/"
M.SPRAY = { [0x2139] = true, [0x213A] = true, [0x213B] = true, [0x213C] = true, [0x21DE] = true, [0x21DF] = true }

local function K() return require("src.xd.Xd45Kyogre") end
local function safe(name, id) return ((name and name ~= "") and tostring(name) or ("id%04X"):format(id or 0)):gsub("[^%w_%-]", "_") end

-- per archive (XdImport's loop)
function M.collect(imp, fs, archive)
  if archive ~= K().ARCHIVE then return end
  local d = { version = M.VERSION, paths = {}, banks = {}, counts = { paths = 0, banks = 0 } }
  local okP, paths = pcall(K().collect, fs)
  if okP and type(paths) == "table" then
    for k, p in pairs(paths) do d.paths[k] = p; d.counts.paths = d.counts.paths + 1 end
  end
  local X30 = require("src.xd.Xd30Import")
  for _, e in ipairs(fs.entries or {}) do
    if e.id and M.SPRAY[e.id] then
      local ok, b = pcall(fs.read, fs, e)
      if ok and type(b) == "string" and #b > 0 then
        local name = safe(e.name, e.id)
        local okD, r = pcall(X30.describe, b)
        r = okD and r or { size = #b, fmt = "raw" }
        r.file = M.DIR .. name .. (r.fmt == "gpt1" and ".gpt1" or (r.fmt == "p32" and ".p32" or ".raw"))
        r.id, r.type = e.id, e.fileType
        imp:_write(r.file, b)
        d.banks[name] = r
        d.counts.banks = d.counts.banks + 1
      end
    end
  end
  imp.xd34 = d
end

function M.finish(imp)
  local d = imp.xd34
  if not d then return nil end
  imp:_write(K().CACHE_PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then imp.stats.xd34paths, imp.stats.xd34banks = d.counts.paths, d.counts.banks end
  imp.xd34 = nil
  return d
end

return M
