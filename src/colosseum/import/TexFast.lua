-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- IMPORT SPEED: TexCodec's mip chain for a Lua WITHOUT the JIT (iOS, phones
-- running LuaJIT interpreted, consoles).
--
-- TexCodec works on FFI byte buffers wherever FFI exists. With the JIT on
-- that is the fast road; with it off every cdata index is a slow C call and
-- the texture work was ~40% of a JIT-off import (93 s of 219 s). This module
-- does the same work on plain Lua tables (1-based) and string.byte /
-- string.char, with the same integer arithmetic (lookup tables built from
-- TexCodec's own formulas), so every byte out is the same: the tests compare
-- it with TexCodec on invented images, and the import's cache per file.
--
-- install(T) wraps T.decodeDxt1, T.halve, T.encodeDxt1 and T.mipChain: each
-- checks the JIT on every call and hands over to the original while it is
-- on. No love.* here.

local M = {}

local byte, char, concat = string.byte, string.char, table.concat
local unpack = unpack or table.unpack
local floor = math.floor

-- TexCodec's 565 conversions, as tables (same formulas)
local TO5, TO6, FROM5, FROM6 = {}, {}, {}, {}
for v = 0, 255 do
  TO5[v] = floor(v * 31 / 255 + 0.5)
  TO6[v] = floor(v * 63 / 255 + 0.5)
end
for v = 0, 31 do FROM5[v] = floor(v * 255 / 31 + 0.5) end
for v = 0, 63 do FROM6[v] = floor(v * 255 / 63 + 0.5) end
-- 2-bit fields of a byte, LSB first: IDX[x][bits]
local IDX = { [0] = {}, {}, {}, {} }
for b = 0, 255 do
  IDX[0][b] = b % 4
  IDX[1][b] = floor(b / 4) % 4
  IDX[2][b] = floor(b / 16) % 4
  IDX[3][b] = floor(b / 64) % 4
end

local function jitOn()
  local j = rawget(_G, "jit")
  if type(j) ~= "table" or type(j.status) ~= "function" then return false end
  local ok, on = pcall(j.status)
  return ok and on == true
end
M.jitOn = jitOn

-- string -> 1-based byte table
function M.bytes(s)
  local t, n = {}, #s
  for k = 1, n, 4096 do
    local e = k + 4095
    if e > n then e = n end
    local chunk = { byte(s, k, e) }
    for j = 1, #chunk do t[k + j - 1] = chunk[j] end
  end
  return t
end

-- 1-based byte table (n bytes) -> string
function M.str(t, n)
  local parts = {}
  for k = 1, n, 4096 do
    local e = k + 4095
    if e > n then e = n end
    parts[#parts + 1] = char(unpack(t, k, e))
  end
  return concat(parts)
end

-- DXT1 (string, from 0-based off) -> 1-based RGBA table
function M.decodeDxt1Table(data, w, h, off)
  off = off or 0
  local out = {}
  local bw, bh = math.max(1, floor((w + 3) / 4)), math.max(1, floor((h + 3) / 4))
  local pr, pg, pb, pa = {}, {}, {}, {}
  for by = 0, bh - 1 do
    for bx = 0, bw - 1 do
      local s = off + (by * bw + bx) * 8 + 1
      local a0, a1, a2, a3, k0, k1, k2, k3 = byte(data, s, s + 7)
      local c0 = a0 + a1 * 256
      local c1 = a2 + a3 * 256
      local r0, g0, b0 = FROM5[(c0 - c0 % 2048) / 2048], FROM6[((c0 - c0 % 32) / 32) % 64], FROM5[c0 % 32]
      local r1, g1, b1 = FROM5[(c1 - c1 % 2048) / 2048], FROM6[((c1 - c1 % 32) / 32) % 64], FROM5[c1 % 32]
      pr[0], pg[0], pb[0], pa[0] = r0, g0, b0, 255
      pr[1], pg[1], pb[1], pa[1] = r1, g1, b1, 255
      if c0 > c1 then
        local v
        v = 2 * r0 + r1; pr[2] = (v - v % 3) / 3
        v = 2 * g0 + g1; pg[2] = (v - v % 3) / 3
        v = 2 * b0 + b1; pb[2] = (v - v % 3) / 3
        pa[2] = 255
        v = r0 + 2 * r1; pr[3] = (v - v % 3) / 3
        v = g0 + 2 * g1; pg[3] = (v - v % 3) / 3
        v = b0 + 2 * b1; pb[3] = (v - v % 3) / 3
        pa[3] = 255
      else
        local v
        v = r0 + r1; pr[2] = (v - v % 2) / 2
        v = g0 + g1; pg[2] = (v - v % 2) / 2
        v = b0 + b1; pb[2] = (v - v % 2) / 2
        pa[2] = 255
        local TC = package.loaded["src.colosseum.TexCodec"]
        if TC and TC.CMPR_CLEAR_BLACK then pr[3], pg[3], pb[3] = 0, 0, 0 else pr[3], pg[3], pb[3] = pr[2], pg[2], pb[2] end; pa[3] = 0 -- models r14: as TexCodec.decodeDxt1 (GX CMPR's transparent texel = the average, alpha 0)
      end
      local rows = { k0, k1, k2, k3 }
      for y = 0, 3 do
        local py = by * 4 + y
        if py < h then
          local bits = rows[y + 1]
          for x = 0, 3 do
            local px = bx * 4 + x
            if px < w then
              local q = IDX[x][bits]
              local i = (py * w + px) * 4 + 1
              out[i], out[i + 1], out[i + 2], out[i + 3] = pr[q], pg[q], pb[q], pa[q]
            end
          end
        end
      end
    end
  end
  return out
end

-- 1-based RGBA table -> 1-based half-size table, w2, h2
function M.halveTable(p, w, h)
  local w2, h2 = math.max(1, floor(w / 2)), math.max(1, floor(h / 2))
  local out = {}
  for y = 0, h2 - 1 do
    local y0, y1 = y * 2, y * 2 + 1
    if y0 > h - 1 then y0 = h - 1 end
    if y1 > h - 1 then y1 = h - 1 end
    for x = 0, w2 - 1 do
      local x0, x1 = x * 2, x * 2 + 1
      if x0 > w - 1 then x0 = w - 1 end
      if x1 > w - 1 then x1 = w - 1 end
      local a, b, c, d = (y0 * w + x0) * 4 + 1, (y0 * w + x1) * 4 + 1, (y1 * w + x0) * 4 + 1, (y1 * w + x1) * 4 + 1
      local o = (y * w2 + x) * 4 + 1
      for k = 0, 3 do
        local v = p[a + k] + p[b + k] + p[c + k] + p[d + k] + 2
        out[o + k] = (v - v % 4) / 4
      end
    end
  end
  return out, w2, h2
end

-- 1-based RGBA table -> DXT1 string (TexCodec.encodeDxt1's bounding box)
function M.encodeDxt1Table(px, w, h)
  local bw, bh = math.max(1, floor((w + 3) / 4)), math.max(1, floor((h + 3) / 4))
  local out = {}
  local pr, pg, pb = {}, {}, {}
  local br, bg, bb, ba = {}, {}, {}, {}
  for by = 0, bh - 1 do
    for bx = 0, bw - 1 do
      local n = 0
      local minR, minG, minB, maxR, maxG, maxB = 255, 255, 255, 0, 0, 0
      local anyClear = false
      for y = 0, 3 do
        local sy = by * 4 + y
        if sy > h - 1 then sy = h - 1 end
        for x = 0, 3 do
          local sx = bx * 4 + x
          if sx > w - 1 then sx = w - 1 end
          local i = (sy * w + sx) * 4 + 1
          local r, g, b, a = px[i], px[i + 1], px[i + 2], px[i + 3]
          n = n + 1
          br[n], bg[n], bb[n], ba[n] = r, g, b, a
          if a < 128 then anyClear = true
          else
            if r < minR then minR = r end; if r > maxR then maxR = r end
            if g < minG then minG = g end; if g > maxG then maxG = g end
            if b < minB then minB = b end; if b > maxB then maxB = b end
          end
        end
      end
      local c0 = TO5[maxR] * 2048 + TO6[maxG] * 32 + TO5[maxB]
      local c1 = TO5[minR] * 2048 + TO6[minG] * 32 + TO5[minB]
      if maxR < minR then c0, c1 = 0, 0 end -- every pixel clear
      local np
      if anyClear then
        if c0 > c1 then c0, c1 = c1, c0 end
        np = 3
      else
        if c0 < c1 then c0, c1 = c1, c0 end
        np = c0 == c1 and 1 or 4
      end
      local r0, g0, b0 = FROM5[(c0 - c0 % 2048) / 2048], FROM6[((c0 - c0 % 32) / 32) % 64], FROM5[c0 % 32]
      local r1, g1, b1 = FROM5[(c1 - c1 % 2048) / 2048], FROM6[((c1 - c1 % 32) / 32) % 64], FROM5[c1 % 32]
      pr[1], pg[1], pb[1] = r0, g0, b0
      pr[2], pg[2], pb[2] = r1, g1, b1
      local v
      if np == 4 then
        v = 2 * r0 + r1; pr[3] = (v - v % 3) / 3
        v = 2 * g0 + g1; pg[3] = (v - v % 3) / 3
        v = 2 * b0 + b1; pb[3] = (v - v % 3) / 3
        v = r0 + 2 * r1; pr[4] = (v - v % 3) / 3
        v = g0 + 2 * g1; pg[4] = (v - v % 3) / 3
        v = b0 + 2 * b1; pb[4] = (v - v % 3) / 3
      else
        v = r0 + r1; pr[3] = (v - v % 2) / 2
        v = g0 + g1; pg[3] = (v - v % 2) / 2
        v = b0 + b1; pb[3] = (v - v % 2) / 2
      end
      local d = (by * bw + bx) * 8 + 1
      out[d], out[d + 1] = c0 % 256, (c0 - c0 % 256) / 256
      out[d + 2], out[d + 3] = c1 % 256, (c1 - c1 % 256) / 256
      for y = 0, 3 do
        local bits, mul = 0, 1
        for x = 0, 3 do
          local k = y * 4 + x + 1
          local idx
          if anyClear and ba[k] < 128 then idx = 3
          elseif np == 1 then idx = 0
          else
            local best, bd = 0, math.huge
            local r, g, b = br[k], bg[k], bb[k]
            for q = 1, np do
              local dr, dg, db = r - pr[q], g - pg[q], b - pb[q]
              local dd = dr * dr + dg * dg + db * db
              if dd < bd then bd, best = dd, q - 1 end
            end
            idx = best
          end
          bits = bits + idx * mul
          mul = mul * 4
        end
        out[d + 4 + y] = bits
      end
    end
  end
  return M.str(out, bw * bh * 8)
end

-- GX CMPR (string, 0-based off) -> DXT1 level-0 string (TexCodec.cmprToDxt1)
local REV = {}
for v = 0, 255 do
  local a, b, c, d = floor(v / 64) % 4, floor(v / 16) % 4, floor(v / 4) % 4, v % 4
  REV[v] = d * 64 + c * 16 + b * 4 + a
end
function M.cmprToDxt1(src, off, w, h)
  local bw, bh = math.max(1, floor((w + 3) / 4)), math.max(1, floor((h + 3) / 4))
  local out = {}
  local o = off + 1
  local tw, th = floor((w + 7) / 8), floor((h + 7) / 8)
  for ty = 0, th - 1 do
    for tx = 0, tw - 1 do
      for sub = 0, 3 do
        local bx, by = tx * 2 + sub % 2, ty * 2 + (sub >= 2 and 1 or 0)
        if bx < bw and by < bh then
          local d = (by * bw + bx) * 8 + 1
          local a0, a1, a2, a3, k0, k1, k2, k3 = byte(src, o, o + 7)
          out[d], out[d + 1], out[d + 2], out[d + 3] = a1, a0, a3, a2
          out[d + 4], out[d + 5], out[d + 6], out[d + 7] = REV[k0], REV[k1], REV[k2], REV[k3]
        end
        o = o + 8
      end
    end
  end
  return M.str(out, bw * bh * 8)
end

-- the last decode's table, keyed by the string it returned (the import hands
-- that string straight back to mipChain)
local last = { s = nil, t = nil }

function M.install(T)
  if type(T) ~= "table" or T._speedFast then return end
  T._speedFast = true
  local origDecode, origHalve, origEncode, origMip = T.decodeDxt1, T.halve, T.encodeDxt1, T.mipChain
  local origCmpr = T.cmprToDxt1
  T.cmprToDxt1 = function(src, off, w, h)
    if jitOn() or type(src) ~= "string" or (off or 0) + floor((w + 7) / 8) * floor((h + 7) / 8) * 32 > #src then
      return origCmpr(src, off, w, h)
    end
    return M.cmprToDxt1(src, off, w, h)
  end
  T.decodeDxt1 = function(data, w, h, off)
    if jitOn() or type(data) ~= "string" then return origDecode(data, w, h, off) end
    local t = M.decodeDxt1Table(data, w, h, off)
    local s = M.str(t, w * h * 4)
    last.s, last.t = s, t
    return s
  end
  T.halve = function(rgba, w, h)
    if jitOn() or type(rgba) ~= "string" then return origHalve(rgba, w, h) end
    local t, w2, h2 = M.halveTable(M.bytes(rgba), w, h)
    return M.str(t, w2 * h2 * 4), w2, h2
  end
  T.encodeDxt1 = function(rgba, w, h)
    if jitOn() or type(rgba) ~= "string" then return origEncode(rgba, w, h) end
    return M.encodeDxt1Table(M.bytes(rgba), w, h)
  end
  T.mipChain = function(level0, rgba, w, h, maxLevels)
    if jitOn() or type(rgba) ~= "string" then return origMip(level0, rgba, w, h, maxLevels) end
    local cur
    if last.s == rgba and last.t then cur = last.t else cur = M.bytes(rgba) end
    last.s, last.t = nil, nil
    local levels = { level0 }
    local cw, ch = w, h
    local guard = 0
    while (cw > 1 or ch > 1) and guard < (maxLevels or 16) do
      guard = guard + 1
      cur, cw, ch = M.halveTable(cur, cw, ch)
      levels[#levels + 1] = M.encodeDxt1Table(cur, cw, ch)
    end
    return levels
  end
end

return M
