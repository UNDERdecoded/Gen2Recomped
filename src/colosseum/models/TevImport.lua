-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- TOBJ TEV / KONST COLOURS AT IMPORT (models round 4). No love.* here.
--
-- Read from the disc (FORMATS "TObj TEV colours ... the .ctev file"): TObjDesc +0x58 -> a 0x20-byte
-- TEV desc { u8 colour op, alpha op, colour bias, alpha bias, colour scale, alpha scale, colour
-- clamp, alpha clamp, colour a b c d, alpha a b c d; GXColor konst (+0x10), tev0 (+0x14), tev1
-- (+0x18); u32 active (+0x1C: 0x40000000 the colour stage, 0x80000000 the alpha stage, low bits the
-- registers the stage loads) }. The TObj anim callback (start.dol 0x801BE85C, a 25-way switch on
-- the track type) writes tracks 12-23 into the run-time copy: byte = (int)(255 * clamp(v, 0, 1))
-- into +0x10 .. +0x1B (12-15 KONST r g b a, 16-19 TEV0, 20-23 TEV1); track 24 (TS blend) clamps
-- into the TObj's +0x50.
--
-- What this writes: <id>.ctev next to the model's .canm (rooms too: /a/<id>.ctev) - one entry per
-- (.cmdl material, drawn layer) whose TObj has an active stage: u16 material (1-based), u8 layer
-- (0 base map, 1 environment map), u8 0, then the 32 desc bytes as on the disc. The material key
-- (HsdScene meshFor, "-- models r4" line) carries M.key so MObjs whose TEV differs never share a
-- material (93 materials merged differing descs before: D1_labo_1F, M4_out, the caves ...).
--
-- Hooks: HsdScene meshFor (M.key), ColosseumImport:_model (M.write), models/BigSetImport (the
-- rooms' moving parts). Run time: models/TevColor (the accessor the renderer reads).

local M = {}
M.MAGIC, M.VERSION = "CTEV", 1
M.ACTIVE_COLOR, M.ACTIVE_ALPHA = 0x40000000, 0x80000000
M.stats = { models = 0, entries = 0 }

local floor = math.floor

-- the base / environment TObj of an MObj, by HsdScene meshFor's rule
function M.layers(dat, mobj)
  local t = dat:ptr(mobj + 8)
  local base, env, first, g = nil, nil, t, 0
  while t and g < 8 do
    g = g + 1
    local coord = dat:u32(t + 0x40) % 16
    if require("src.colosseum.models.BumpTObj10").skip(dat, t, mobj) then coord = -1 end -- r10: HsdScene meshFor's bump rule (models/BumpTObj10)
    if coord == 0 and not base then base = t elseif (coord == 1 or coord == 2) and not env then env = t end
    t = dat:ptr(t + 4)
  end
  if not base and not env and not (first and require("src.colosseum.models.BumpTObj10").skip(dat, first, mobj)) then base = first end -- r10: never a lone skipped bump map
  if not base and env then base, env = env, nil end
  return base, env
end

-- the TObj's TEV desc when a stage is active: the 32 bytes, or nil
function M.desc(dat, tobj)
  local tev = tobj and dat:ptr(tobj + 0x58)
  if not tev then return nil end
  local active = dat:u32(tev + 0x1C)
  if floor(active / M.ACTIVE_COLOR) == 0 then return nil end -- neither stage bit
  return dat:bytes(tev, 0x20)
end

local function hex(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end

-- HsdScene's material key part: "" without an active TEV (keys of other models unchanged)
function M.key(dat, mobj)
  if not mobj then return "" end
  local ok, b, e = pcall(M.layers, dat, mobj)
  if not ok then return "" end
  local db, de = M.desc(dat, b), M.desc(dat, e)
  if not (db or de) then return "" end
  return "|t" .. (db and hex(db) or "-") .. "/" .. (de and hex(de) or "-")
end

-- res: HsdScene result after Cmdl.build (meshes with m.mobjs) -> entries { mat, layer, bytes }
function M.collect(dat, res)
  local out, n = {}, 0
  for _, m in ipairs(res.meshes or {}) do
    if m.verts and #m.verts >= 12 then
      n = n + 1
      local mobj = next(m.mobjs or {})
      if mobj then
        local b, e = M.layers(dat, mobj)
        local db, de = M.desc(dat, b), M.desc(dat, e)
        if db then out[#out + 1] = { mat = n, layer = 0, bytes = db } end
        if de then out[#out + 1] = { mat = n, layer = 1, bytes = de } end
      end
    end
  end
  return out
end

local function u16le(v) return string.char(v % 256, floor(v / 256) % 256) end
local function u32le(v) return string.char(v % 256, floor(v / 256) % 256, floor(v / 65536) % 256, floor(v / 16777216) % 256) end

function M.build(entries)
  local out = { M.MAGIC, u32le(M.VERSION), u32le(#entries) }
  for _, e in ipairs(entries) do out[#out + 1] = u16le(e.mat) .. string.char(e.layer, 0) .. e.bytes end
  return table.concat(out)
end

-- -> { { mat, layer, bytes } } or nil
function M.parse(bytes)
  if type(bytes) ~= "string" or #bytes < 12 or bytes:sub(1, 4) ~= M.MAGIC then return nil end
  local b = { bytes:byte(5, 12) }
  if b[1] + b[2] * 256 ~= M.VERSION then return nil end
  local n = b[5] + b[6] * 256 + b[7] * 65536
  if n > 65535 or 12 + n * 36 > #bytes then return nil end
  local out, o = {}, 12
  for i = 1, n do
    local lo, hi, layer = bytes:byte(o + 1, o + 3)
    out[i] = { mat = lo + hi * 256, layer = layer, bytes = bytes:sub(o + 5, o + 36) }
    o = o + 36
  end
  return out
end

-- ColosseumImport:_model's hook (and BigSetImport's): writes <id>.ctev when a material has an active TEV
function M.write(imp, dat, res, id, rec, path)
  local entries = M.collect(dat, res)
  if #entries == 0 then return false end
  local file = path
  if not file then file = require("src.colosseum.ColosseumImport").ANIM_DIR .. id .. ".ctev" end
  if imp then imp:_write(file, M.build(entries)) end
  if rec then rec.tev = file end
  M.stats.models = M.stats.models + 1
  M.stats.entries = M.stats.entries + #entries
  if imp and imp.stats then imp.stats.tevModels = (imp.stats.tevModels or 0) + 1 end
  return true, entries
end

return M
