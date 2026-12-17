-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 145: THE LIVE FRONT END'S PICTURE FOR PHONES (JIT off).
--
-- FrontFast144 draws FrontPpu's picture in ~4 ms a frame with LuaJIT's JIT,
-- but ~26 ms with the JIT off (iOS / phone builds run the interpreter): every
-- pixel went through bit-library calls and four FFI byte stores. This draws
-- the same picture (the same rules, checked pixel for pixel against
-- FrontFast144 over the r144 import script's frames) with:
--   * each BG layer decoded whole once and kept until the cartridge writes
--     BG VRAM again (FrontRun's S.bgDirty: 32 of 2600 front-end frames);
--   * the BG lines decoded a tile row at a time (one map word and four
--     pattern bytes for eight pixels), nibbles / flips / banks from small
--     lookup tables instead of bit calls;
--   * the colours packed once a frame (one 32-bit store a pixel);
--   * the OBJ layer stamped with a frame number instead of cleared, and a
--     line with no OBJ and no colour effect composed by a short loop.
-- No ROM reads; FrontLive144's render takes it through FrontFast144's
-- toImageData (install below).

local bit = require("bit")
local band, rshift, lshift = bit.band, bit.rshift, bit.lshift

local M = { NAME = "front145" }

local W, H = 240, 160
local SIZES = require("src.zelda.alttp.FrontPpu").OBJ_SIZES

local okFfi, ffi = pcall(require, "ffi")
M.hasFfi = okFfi and ffi ~= nil

-- lookup tables (byte -> low / high nibble; map high byte -> flips, bank, tile high bits)
local LO, HI, HF, VF, BANK, THI = {}, {}, {}, {}, {}, {}
for v = 0, 255 do
  LO[v], HI[v] = v % 16, (v - v % 16) / 16
  HF[v] = band(v, 4) ~= 0
  VF[v] = band(v, 8) ~= 0
  BANK[v] = rshift(v, 4) * 16
  THI[v] = band(v, 3) * 256
end
local HALF, ODD = {}, {}
for k = 0, 7 do HALF[k], ODD[k] = (k - k % 2) / 2, k % 2 == 1 end
local FIVE = {}   -- 5-bit channel -> 8-bit (c * 8 + c >> 2)
local T1, T2, MA, MB, BR, DK = {}, {}, {}, {}, {}, {}
local SH4 = {}    -- (a * eva + b * evb) >> 4, at most 31
for v = 0, 31 * 32 do SH4[v] = math.min(31, rshift(v, 4)) end
T1[32], T2[32] = false, false   -- (all six set each frame from BLDCNT)
for c = 0, 31 do FIVE[c] = c * 8 + rshift(c, 2) end

-- reused buffers
local objC, objP, objS, objF, objRow = {}, {}, {}, {}, {}
for i = 0, W * H - 1 do objF[i] = -1 end
local stamp = 0
local lineCI = { {}, {}, {}, {} }
local colR, colG, colB, col32 = {}, {}, {}, {}
local rowPix = {}

local function h16(t, o) return t[o] + t[o + 1] * 256 end

-- one BG line into L[0..239] (FrontFast144's per-pixel rules, a tile row at a time)
local function bgLine(L, e, y, vram, width)
  local WW = width or W
  local py = (y + e.hy) % e.h
  local ty = (py - py % 8) / 8
  local syy = py % 8
  local cb, sb, size, bpp8, w = e.cb, e.sb, e.size, e.bpp8, e.w
  local tyb = ty % 32
  local blkY = 0
  if size == 2 then blkY = (ty - tyb) / 32 elseif size == 3 then blkY = 2 * ((ty - tyb) / 32) end
  local px = e.hx % w
  local x = 0
  while x < WW do
    local sx0 = px % 8
    local tx = (px - sx0) / 8
    local txb = tx % 32
    local blk = blkY
    if size == 1 or size == 3 then blk = blk + (tx - txb) / 32 end
    local mo = sb + blk * 0x800 + (tyb * 32 + txb) * 2
    local hb = vram[mo + 1]
    local t = vram[mo] + THI[hb]
    local sy = VF[hb] and (7 - syy) or syy
    local hf = HF[hb]
    -- the tile row's eight pixels (after the flip)
    if bpp8 then
      local o = cb + t * 64 + sy * 8
      for k = 0, 7 do
        local oo = o + (hf and (7 - k) or k)
        rowPix[k] = (oo < 0x10000) and (vram[oo] or 0) or 0
      end
    else
      local o = cb + t * 32 + sy * 4
      local bank = BANK[hb]
      for k = 0, 3 do
        local oo = o + k
        local v = (oo < 0x10000) and (vram[oo] or 0) or 0
        local a, b = LO[v], HI[v]
        local ka, kb = 2 * k, 2 * k + 1
        if hf then ka, kb = 7 - ka, 7 - kb end
        rowPix[ka] = (oo < 0x10000 and a ~= 0) and (bank + a) or 0
        rowPix[kb] = (oo < 0x10000 and b ~= 0) and (bank + b) or 0
      end
    end
    local n = 8 - sx0
    if x + n > WW then n = WW - x end
    for k = 0, n - 1 do L[x + k] = rowPix[sx0 + k] end
    x = x + n
    px = px + n
    if px >= w then px = px - w end
  end
end

-- a whole BG layer decoded once (its colour indices, w x h), kept while the BG VRAM is unwritten
local layerCache = {}
local scratchLine = {}
local function layer(e, vram)
  local key = e.cb .. ":" .. e.sb .. ":" .. e.size .. ":" .. (e.bpp8 and 8 or 4)
  local m = layerCache[key]
  if m then return m end
  m = {}
  local w = e.w
  local e0 = { cb = e.cb, sb = e.sb, size = e.size, bpp8 = e.bpp8, w = w, h = e.h, hx = 0, hy = 0 }
  for y = 0, e.h - 1 do
    bgLine(scratchLine, e0, y, vram, w)
    local rb = y * w
    for x = 0, w - 1 do m[rb + x] = scratchLine[x] end
  end
  layerCache[key] = m
  return m
end
M.layerCache = layerCache

function M.draw(S, out32)
  local io, vram, pal, oam = S.io, S.vram, S.pal, S.oam
  local disp = h16(io, 0)
  local bld, alpha, bldy = h16(io, 0x50), h16(io, 0x52), band(h16(io, 0x54), 31)
  local oneD = band(disp, 0x40) ~= 0
  local forced = band(disp, 0x80) ~= 0
  for i = 0, 511 do
    local lo, hi = pal[i * 2], pal[i * 2 + 1]
    local c = lo + hi * 256
    local r, g, b = c % 32, ((c - c % 32) / 32) % 32, ((c - c % 1024) / 1024) % 32
    colR[i], colG[i], colB[i] = r, g, b
    col32[i] = FIVE[r] + FIVE[g] * 256 + FIVE[b] * 65536 + 0xFF000000
  end
  local white = FIVE[31] + FIVE[31] * 256 + FIVE[31] * 65536 + 0xFF000000
  local prof = M.prof
  local pt0 = prof and os.clock()
  stamp = stamp + 1
  local st = stamp
  local anyObj = false
  if band(disp, 0x1000) ~= 0 then
    for k = 127, 0, -1 do
      local a0, a1, a2 = h16(oam, k * 8), h16(oam, k * 8 + 2), h16(oam, k * 8 + 4)
      if band(rshift(a0, 8), 3) == 0 then
        local shape, size = rshift(a0, 14), rshift(a1, 14)
        local wh = SIZES[shape] and SIZES[shape][size]
        if wh then
          local ow, oh = wh[1], wh[2]
          local x, y = band(a1, 511), band(a0, 255)
          if x >= 256 then x = x - 512 end
          if y >= 160 then y = y - 256 end
          local tile, bank, prio = band(a2, 1023), rshift(a2, 12), band(rshift(a2, 10), 3)
          local hf, vf = band(a1, 0x1000) ~= 0, band(a1, 0x2000) ~= 0
          local bpp8, semi = band(a0, 0x2000) ~= 0, band(rshift(a0, 10), 3) == 1
          local bank16 = 256 + bank * 16
          local tw = ow / 8
          if y < H and y + oh > 0 and x < W and x + ow > 0 then
            for yy = 0, oh - 1 do
              local sy = y + yy
              if sy >= 0 and sy < H then
                local ty = vf and (oh - 1 - yy) or yy
                local tm = ty % 8
                local tr = (ty - tm) / 8
                local rowT = oneD and (tr * tw * (bpp8 and 2 or 1)) or (tr * 32)
                local base = sy * W
                -- a tile row (8 pixels) at a time
                for j = 0, tw - 1 do
                  local sx0 = x + j * 8
                  if sx0 < W and sx0 + 8 > 0 then
                    local tc = hf and (tw - 1 - j) or j
                    local o
                    if bpp8 then o = 0x10000 + ((tile + rowT + tc * 2) % 1024) * 32 + tm * 8
                    else o = 0x10000 + ((tile + rowT + tc) % 1024) * 32 + tm * 4 end
                    for k = 0, 7 do
                      local sx = sx0 + k
                      if sx >= 0 and sx < W then
                        local tmx = hf and (7 - k) or k
                        local ci
                        if bpp8 then
                          local c = vram[o + tmx]
                          if c ~= 0 then ci = 256 + c end
                        else
                          local v = vram[o + HALF[tmx]]
                          local c = ODD[tmx] and HI[v] or LO[v]
                          if c ~= 0 then ci = bank16 + c end
                        end
                        if ci then
                          local i = base + sx
                          if objF[i] ~= st or prio <= objP[i] then
                            objC[i], objP[i], objS[i], objF[i] = ci, prio, semi, st
                            anyObj = true
                            objRow[sy] = st
                          end
                        end
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  local pt1 = prof and os.clock()
  -- the BGs in drawing order (priority, then number)
  local info = {}
  for prio = 0, 3 do
    for b = 0, 3 do
      local cnt = h16(io, 8 + 2 * b)
      if band(disp, lshift(0x100, b)) ~= 0 and band(cnt, 3) == prio then
        local size = rshift(cnt, 14)
        info[#info + 1] = { b = b, prio = prio, cb = band(rshift(cnt, 2), 3) * 0x4000, sb = band(rshift(cnt, 8), 31) * 0x800,
          bpp8 = band(cnt, 0x80) ~= 0, size = size, w = (size == 1 or size == 3) and 512 or 256,
          h = (size == 2 or size == 3) and 512 or 256, hx = h16(io, 0x10 + 4 * b) % 512, hy = h16(io, 0x12 + 4 * b) % 512,
          bit = lshift(1, b) }
      end
    end
  end
  local n = #info
  if S.bgDirty ~= false then
    for k in pairs(layerCache) do layerCache[k] = nil end
    S.bgDirty = false
  end
  for k = 1, n do info[k].map = layer(info[k], vram) end
  local eva, evb = math.min(16, band(alpha, 31)), math.min(16, band(rshift(alpha, 8), 31))
  local effect = band(rshift(bld, 6), 3)
  local evy = math.min(16, bldy)
  local tgt2 = rshift(bld, 8)
  local plain = (effect == 0) and not forced   -- no colour effect but the semi-transparent OBJs
  -- the effect as tables: which layer bits are first / second targets, the channel maths
  for sh = 0, 5 do local tb = lshift(1, sh); T1[tb], T2[tb] = band(bld, tb) ~= 0, band(tgt2, tb) ~= 0 end
  for v = 0, 31 do
    MA[v], MB[v] = v * eva, v * evb
    BR[v] = v + rshift((31 - v) * evy, 4)
    DK[v] = v - rshift(v * evy, 4)
  end
  local L1, L2, L3, L4 = lineCI[1], lineCI[2], lineCI[3], lineCI[4]
  local p1, p2, p3, p4 = info[1] and info[1].prio, info[2] and info[2].prio, info[3] and info[3].prio, info[4] and info[4].prio
  local b1, b2, b3, b4 = info[1] and info[1].bit, info[2] and info[2].bit, info[3] and info[3].bit, info[4] and info[4].bit
  local eff1, eff2, eff3 = effect == 1, effect == 2, effect == 3
  local q1v, q2v, q3v, q4v = p1 or 9, p2 or 9, p3 or 9, p4 or 9
  for y = 0, H - 1 do
    local pb = prof and os.clock()
    for k = 1, n do
      local e = info[k]
      local m = e.map
      local L = lineCI[k]
      local w = e.w
      local rb = ((y + e.hy) % e.h) * w
      local start = e.hx % w
      local n1 = w - start
      if n1 > W then n1 = W end
      local o = rb + start
      for x = 0, n1 - 1 do L[x] = m[o + x] end
      o = rb - n1
      for x = n1, W - 1 do L[x] = m[o + x] end
    end
    if prof then prof.bg = (prof.bg or 0) + os.clock() - pb end
    local row = y * W
    local objLine = objRow[y] == st
    if not objLine and plain then
      -- no OBJ on the line, no colour effect: the first non-0 BG colour in priority order
      if n == 0 then
        local c = col32[0]
        for x = 0, W - 1 do out32[row + x] = c end
      elseif n == 1 then
        for x = 0, W - 1 do out32[row + x] = col32[L1[x]] end
      elseif n == 2 then
        for x = 0, W - 1 do
          local c = L1[x]
          if c == 0 then c = L2[x] end
          out32[row + x] = col32[c]
        end
      elseif n == 3 then
        for x = 0, W - 1 do
          local c = L1[x]
          if c == 0 then c = L2[x]; if c == 0 then c = L3[x] end end
          out32[row + x] = col32[c]
        end
      else
        for x = 0, W - 1 do
          local c = L1[x]
          if c == 0 then c = L2[x]; if c == 0 then c = L3[x]; if c == 0 then c = L4[x] end end end
          out32[row + x] = col32[c]
        end
      end
    else
      for x = 0, W - 1 do
        -- the first two non-0 BG colours in priority order (colour, layer bit, priority)
        local c1, t1, q1, c2, t2, q2 = 0, 32, 9, 0, 32, 9
        if n >= 1 then
          local c = L1[x]
          if c ~= 0 then c1, t1, q1 = c, b1, q1v end
          if n >= 2 then
            c = L2[x]
            if c ~= 0 then if t1 == 32 then c1, t1, q1 = c, b2, q2v else c2, t2, q2 = c, b2, q2v end end
            if n >= 3 and t2 == 32 then
              c = L3[x]
              if c ~= 0 then if t1 == 32 then c1, t1, q1 = c, b3, q3v else c2, t2, q2 = c, b3, q3v end end
              if n >= 4 and t2 == 32 then
                c = L4[x]
                if c ~= 0 then if t1 == 32 then c1, t1, q1 = c, b4, q4v else c2, t2, q2 = c, b4, q4v end end
              end
            end
          end
        end
        local semi = false
        local i = row + x
        if objLine and objF[i] == st then
          -- the OBJ is first at its level: before every BG colour of a higher priority number
          local op = objP[i]
          if q1 < op then
            if not (q2 < op) then c2, t2 = objC[i], 16 end
          else
            c2, t2 = c1, t1
            c1, t1, semi = objC[i], 16, objS[i]
          end
        end
        local v
        if forced then v = white
        elseif (semi or (eff1 and T1[t1])) and T2[t2] then
          v = FIVE[SH4[MA[colR[c1]] + MB[colR[c2]]]] + FIVE[SH4[MA[colG[c1]] + MB[colG[c2]]]] * 256
            + FIVE[SH4[MA[colB[c1]] + MB[colB[c2]]]] * 65536 + 0xFF000000
        elseif eff2 and T1[t1] then
          v = FIVE[BR[colR[c1]]] + FIVE[BR[colG[c1]]] * 256 + FIVE[BR[colB[c1]]] * 65536 + 0xFF000000
        elseif eff3 and T1[t1] then
          v = FIVE[DK[colR[c1]]] + FIVE[DK[colG[c1]]] * 256 + FIVE[DK[colB[c1]]] * 65536 + 0xFF000000
        else
          v = col32[c1]
        end
        out32[i] = v
      end
    end
  end
  if prof then prof.obj = (prof.obj or 0) + pt1 - pt0; prof.all = (prof.all or 0) + os.clock() - pt0; prof.n = (prof.n or 0) + 1 end
end

-- into a LOVE ImageData (240 x 160 rgba8, little-endian words) through its FFI pointer; else FrontFast144's way
-- a slow device (the picture's running average over M.BUDGET seconds, e.g. a phone with the JIT off) draws
-- every other frame; the cartridge itself still runs every frame (its timing and sounds stay its own)
M.BUDGET = 0.007
M.ema, M.calls, M.drawn = 0, 0, 0
function M.toImageData(S, id)
  local ptr = M.hasFfi and ffi.abi("le") and id.getFFIPointer and id:getFFIPointer()
  if not ptr then return M.fallback(S, id) end
  M.calls = M.calls + 1
  if M.ema > M.BUDGET and M.calls % 2 == 0 and not M.noSkip then return id end
  local t0 = os.clock()
  M.draw(S, ffi.cast("uint32_t*", ptr))
  M.ema = M.ema * 0.9 + (os.clock() - t0) * 0.1
  M.drawn = M.drawn + 1
  return id
end

-- raw RGBA bytes (checks)
function M.raw(S)
  local t = {}
  M.draw(S, t)
  local parts = {}
  for i = 0, W * H - 1 do
    local v = t[i]
    local r, g, b = v % 256, ((v - v % 256) / 256) % 256, ((v - v % 65536) / 65536) % 256
    parts[i + 1] = string.char(r, g, b, 255)
  end
  return table.concat(parts)
end

function M.extract() return { ok = true } end

function M.install(G)
  if G.front145Installed then return end
  G.front145Installed = true
  local FF = require("src.zelda.alttp.FrontFast144")
  if FF.front145 then return end
  FF.front145 = true
  M.fallback = FF.toImageData
  FF.toImageData = function(S, id)
    if M.disabled then return M.fallback(S, id) end
    return M.toImageData(S, id)
  end
end
M.fallback = function(S, id) return require("src.zelda.alttp.FrontFast144").toImageData(S, id) end

return M
