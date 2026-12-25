-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON XD: THE BATTLE MODELS' PER-ANIMATION-FRAME BOUND BOXES (-- xdcatch6), read at import (no love.* here).
--
-- FROM CODE (start.dol, USA): the battle camera's box (Xd40Cam; 0x801A14E8, the box object = model +0x3C, read
-- through handler +0x94): u16 flags at +0x00 - with flag 8 the box is the row [+0x14 table][anim +0x08] + frame
-- (+0x0C, truncated) x 0x18, min = row +0x04..+0x0C, max = row +0x10..+0x18 (the table entry points at the frame
-- count word, so the rows start 4 bytes in); without it a fixed box at +0x08 / +0x14. FROM DATA (the loaded DATs in
-- Dolphin's RAM, kit tools5/bbwalk.py): every POKeMON DAT has a second public root "bound_box" (after "scene_data"):
--     +0x00 u16 the animation count, +0x02 u16 0,
--     then per animation (the DAT's animation order): u32 n = its frame count, n rows of
--     f32 min x, y, z, max x, y, z (0x18 bytes).
-- (3 USA models checked: 9 / 12 animations, 861 / 770 rows; idle 60 / 61 frames.)
-- The cache had none of it; Xd40Cam.jointBox stood in with the posed skeleton's joint box (~1.7x too big:
-- XD-CATCH-5, the POKE OUT shot too far).
--
-- Written: data/generated/xd_box66/<archive>.lua = { v = 1, a = { [anim 1-based] = { n = frames, minx, miny, minz,
-- maxx, maxy, maxz, ... (6 numbers a frame, 2 decimals) } } } - one small file per pkx_ archive (loaded per battler).
--
-- STATUS (xdcache34): IN CACHE 34 - XdImport's archive loop calls this while M.ON (default; XDBOX_IMPORT=0 = off). Was kit-only (the kit import
-- scratch_claude/xd/catch1/tools5/kitbox.lua); src/xd/Xd40Cam reads the files when the cache has them and keeps the
-- joint box when it does not.

local M = {}
M.ON = not (os.getenv and os.getenv("XDBOX_IMPORT") == "0") -- xdcache34: ON from cache 34 (XdImport's archive loop; XDBOX_IMPORT=0 = the cache-33 output)
M.DIR = "data/generated/xd_box66/"
M.VERSION = 1
M.ROOT = "bound_box"

local function u32(s, o)
  local a, b, c, d = string.byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o)
  local a, b = string.byte(s, o + 1, o + 2)
  if not b then return nil end
  return a * 256 + b
end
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

-- pure: an HSD archive's public root offset by name (data-relative), or nil
function M.rootOffset(dat, name)
  if type(dat) ~= "string" or #dat < 0x20 then return nil end
  local dataSize, relocs, roots = u32(dat, 4), u32(dat, 8), u32(dat, 12)
  local refs = u32(dat, 16) or 0
  if not (dataSize and relocs and roots) or roots > 64 then return nil end
  local rt = 0x20 + dataSize + relocs * 4
  local strt = rt + (roots + refs) * 8
  for i = 0, roots - 1 do
    local off, so = u32(dat, rt + i * 8), u32(dat, rt + i * 8 + 4)
    if not (off and so) then return nil end
    local s0 = strt + so + 1
    local e = dat:find("\0", s0, true)
    if e and dat:sub(s0, e - 1) == name then return off end
  end
  return nil
end

local function r2(v) return math.floor(v * 100 + 0.5) / 100 end

-- pure: a DAT -> { [anim 1-based] = { n = frames, 6 numbers a frame } } or nil
function M.parse(dat)
  local off = M.rootOffset(dat, M.ROOT)
  if not off then return nil end
  local b = 0x20 + off
  local na = u16(dat, b)
  if not na or na == 0 or na > 512 then return nil end
  local p = b + 4
  local out = {}
  for a = 1, na do
    local n = u32(dat, p)
    if not n or n > 4096 or p + 4 + n * 24 > #dat then return nil end
    local t = { n = n }
    for f = 0, n - 1 do
      local r = p + 4 + f * 24
      for q = 0, 5 do t[f * 6 + q + 1] = r2(f32(dat, r + q * 4)) end
    end
    out[a] = t
    p = p + 4 + n * 24
  end
  return out
end

-- pure: the box of anim (1-based) at frame (truncated, clamped to the anim's frames; the game truncates, 0x801A1530)
function M.box(doc, anim, frame)
  local t = doc and doc[anim]
  if not (t and t.n and t.n > 0) then return nil end
  local f = math.floor(tonumber(frame) or 0)
  if f < 0 then f = 0 elseif f >= t.n then f = t.n - 1 end
  local k = f * 6
  return { min = { t[k + 1], t[k + 2], t[k + 3] }, max = { t[k + 4], t[k + 5], t[k + 6] } }
end

-- per archive (an import loop): fs = an Fsys with the pkx_ archive's 0x1E entry; dat = XdFormats.pkxDat
function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^pkx_") then return end
  local e
  for _, x in ipairs(fs.entries or {}) do if x.fileType == 0x1E then e = x; break end end
  if not e then return end
  local ok, raw = pcall(fs.read, fs, e)
  if not (ok and raw) then return end
  local okD, dat = pcall(function() return require("src.xd.XdFormats").pkxDat(raw) end)
  local doc = okD and dat and M.parse(dat)
  if not doc then return end
  local parts = { "return { v = " .. M.VERSION .. ", a = {" }
  for a, t in ipairs(doc) do
    parts[#parts + 1] = ("[%d] = { n = %d, %s },"):format(a, t.n, table.concat(t, ","))
  end
  parts[#parts + 1] = "} }\n"
  imp:_write(M.DIR .. archive .. ".lua", table.concat(parts, "\n"))
  imp.xdBox66 = (imp.xdBox66 or 0) + 1
  return doc
end

-- run time: the boxes of an archive from a cache (nil = none); cached on the cache object
function M.load(cache, archive)
  if not (cache and archive) then return nil end
  local memo = cache._xdBox66
  if not memo then memo = {}; cache._xdBox66 = memo end
  local v = memo[archive]
  if v == nil then
    local ok, d = pcall(cache.loadLua, cache, M.DIR .. archive .. ".lua")
    v = (ok and type(d) == "table" and d.v == M.VERSION and d.a) or false
    memo[archive] = v
  end
  return v or nil
end

return M
