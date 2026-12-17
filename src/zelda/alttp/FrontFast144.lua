-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 144: FrontPpu's picture, made fast enough for every frame of the
-- live front end (FrontLive144).
--
-- FrontPpu.render works on string snapshots and decodes every pixel of every
-- layer through a function call (fine for the import's handful of shots,
-- ~9 ms a frame). This draws the same picture from FrontRun's own memory
-- tables (no snapshot), one BG line at a time, with the palette turned into
-- colours once a frame, into a LOVE ImageData through its FFI pointer. The
-- rules are FrontPpu's, kept the same on purpose (text BGs, regular OBJs,
-- priorities with the OBJ first at a level, BLDCNT alpha / brighten / darken
-- / semi-transparent OBJs, forced blank); FrontLive144's checks compare the
-- two pictures (the r144 test and its scratch kit).

local bit = require("bit")
local band, rshift, lshift, bor = bit.band, bit.rshift, bit.lshift, bit.bor

local M = {}

local W, H = 240, 160
local SIZES = require("src.zelda.alttp.FrontPpu").OBJ_SIZES

local okFfi, ffi = pcall(require, "ffi")
M.hasFfi = okFfi and ffi ~= nil

-- reused buffers
local objC, objP, objS = {}, {}, {}
local lineCI = { {}, {}, {}, {} }
local colR, colG, colB = {}, {}, {}

local function h16(t, o) return t[o] + t[o + 1] * 256 end

-- the frame's pixels into out[4 * i .. 4 * i + 3] (r, g, b, 255; i = y * 240 + x): an FFI uint8_t* or a table
function M.draw(S, out)
  local io, vram, pal, oam = S.io, S.vram, S.pal, S.oam
  local disp = h16(io, 0)
  local bld, alpha, bldy = h16(io, 0x50), h16(io, 0x52), band(h16(io, 0x54), 31)
  local oneD = band(disp, 0x40) ~= 0
  local forced = band(disp, 0x80) ~= 0
  for i = 0, 511 do
    local c = pal[i * 2] + pal[i * 2 + 1] * 256
    colR[i], colG[i], colB[i] = band(c, 31), band(rshift(c, 5), 31), band(rshift(c, 10), 31)
  end
  -- the OBJs (FrontPpu.objects / render's loop): later OAM entries first, a lower or equal priority wins
  for i = 0, W * H - 1 do objP[i] = false end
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
          for yy = 0, oh - 1 do
            local sy = y + yy
            if sy >= 0 and sy < H then
              local ty = vf and (oh - 1 - yy) or yy
              for xx = 0, ow - 1 do
                local sx = x + xx
                if sx >= 0 and sx < W then
                  local tx = hf and (ow - 1 - xx) or xx
                  local ci
                  if bpp8 then
                    local t = tile + (oneD and (rshift(ty, 3) * (ow / 8) * 2) or (rshift(ty, 3) * 32)) + rshift(tx, 3) * 2
                    local c = vram[0x10000 + band(t, 1023) * 32 + (ty % 8) * 8 + tx % 8] or 0
                    if c ~= 0 then ci = 256 + c end
                  else
                    local t = tile + (oneD and (rshift(ty, 3) * (ow / 8)) or (rshift(ty, 3) * 32)) + rshift(tx, 3)
                    local v = vram[0x10000 + band(t, 1023) * 32 + (ty % 8) * 4 + rshift(tx % 8, 1)] or 0
                    local c = (tx % 2 == 1) and rshift(v, 4) or band(v, 15)
                    if c ~= 0 then ci = 256 + bank * 16 + c end
                  end
                  if ci then
                    local i = sy * W + sx
                    local p = objP[i]
                    if p == false or prio <= p then objC[i], objP[i], objS[i] = ci, prio, semi end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  -- the BGs in drawing order (priority, then number)
  local order, info = {}, {}
  for prio = 0, 3 do
    for b = 0, 3 do
      local cnt = h16(io, 8 + 2 * b)
      if band(disp, lshift(0x100, b)) ~= 0 and band(cnt, 3) == prio then
        order[#order + 1] = b
        local size = rshift(cnt, 14)
        info[#order] = { b = b, prio = prio, cb = band(rshift(cnt, 2), 3) * 0x4000, sb = band(rshift(cnt, 8), 31) * 0x800,
          bpp8 = band(cnt, 0x80) ~= 0, size = size, w = (size == 1 or size == 3) and 512 or 256,
          h = (size == 2 or size == 3) and 512 or 256, hx = h16(io, 0x10 + 4 * b) % 512, hy = h16(io, 0x12 + 4 * b) % 512,
          bit = lshift(1, b) }
      end
    end
  end
  local n = #order
  local eva, evb = math.min(16, band(alpha, 31)), math.min(16, band(rshift(alpha, 8), 31))
  local effect = band(rshift(bld, 6), 3)
  local evy = math.min(16, bldy)
  local tgt2 = rshift(bld, 8)
  for y = 0, H - 1 do
    -- each BG's line
    for k = 1, n do
      local L, e = lineCI[k], info[k]
      local py = (y + e.hy) % e.h
      local ty = rshift(py, 3)
      local syy = py % 8
      local cb, sb, size, bpp8 = e.cb, e.sb, e.size, e.bpp8
      for x = 0, W - 1 do
        local px = (x + e.hx) % e.w
        local tx = rshift(px, 3)
        local blk = 0
        if size == 1 then blk = rshift(tx, 5) elseif size == 2 then blk = rshift(ty, 5)
        elseif size == 3 then blk = rshift(tx, 5) + 2 * rshift(ty, 5) end
        local mo = sb + blk * 0x800 + ((ty % 32) * 32 + (tx % 32)) * 2
        local word = vram[mo] + vram[mo + 1] * 256
        local t = band(word, 1023)
        local sx, sy = px % 8, syy
        if band(word, 1024) ~= 0 then sx = 7 - sx end
        if band(word, 2048) ~= 0 then sy = 7 - sy end
        local ci = 0
        if bpp8 then
          local o = cb + t * 64 + sy * 8 + sx
          if o < 0x10000 then ci = vram[o] or 0 end
        else
          local o = cb + t * 32 + sy * 4 + rshift(sx, 1)
          if o < 0x10000 then
            local v = vram[o] or 0
            local c = (sx % 2 == 1) and rshift(v, 4) or band(v, 15)
            if c ~= 0 then ci = rshift(word, 12) * 16 + c end
          end
        end
        L[x] = ci
      end
    end
    -- compose (FrontPpu.render's loop)
    for x = 0, W - 1 do
      local i = y * W + x
      local c1, t1, c2, t2, semi
      local op = objP[i]
      local k = 1
      for prio = 0, 3 do
        if op == prio and not c2 then
          if not c1 then c1, t1, semi = objC[i], 16, objS[i] elseif not c2 then c2, t2 = objC[i], 16 end
        end
        while k <= n and info[k].prio == prio do
          if not c2 then
            local ci = lineCI[k][x]
            if ci ~= 0 then
              if not c1 then c1, t1 = ci, info[k].bit else c2, t2 = ci, info[k].bit end
            end
          end
          k = k + 1
        end
        if c2 then break end
      end
      if not c1 then c1, t1 = 0, 32 end
      if not c2 then c2, t2 = 0, 32 end
      local R, G, B = colR[c1], colG[c1], colB[c1]
      if forced then R, G, B = 31, 31, 31
      elseif (semi or (effect == 1 and band(bld, t1) ~= 0)) and band(tgt2, t2) ~= 0 then
        R = math.min(31, rshift(R * eva + colR[c2] * evb, 4))
        G = math.min(31, rshift(G * eva + colG[c2] * evb, 4))
        B = math.min(31, rshift(B * eva + colB[c2] * evb, 4))
      elseif effect == 2 and band(bld, t1) ~= 0 then
        R = R + rshift((31 - R) * evy, 4); G = G + rshift((31 - G) * evy, 4); B = B + rshift((31 - B) * evy, 4)
      elseif effect == 3 and band(bld, t1) ~= 0 then
        R = R - rshift(R * evy, 4); G = G - rshift(G * evy, 4); B = B - rshift(B * evy, 4)
      end
      local o = i * 4
      out[o], out[o + 1], out[o + 2], out[o + 3] = R * 8 + rshift(R, 2), G * 8 + rshift(G, 2), B * 8 + rshift(B, 2), 255
    end
  end
end

-- into a LOVE ImageData (240 x 160 rgba8): through its FFI pointer when there is one
function M.toImageData(S, id)
  local ptr = M.hasFfi and id.getFFIPointer and id:getFFIPointer()
  if ptr then
    M.draw(S, ffi.cast("uint8_t*", ptr))
  else
    local t = {}
    M.draw(S, t)
    for i = 0, W * H - 1 do
      id:setPixel(i % W, math.floor(i / W), t[i * 4] / 255, t[i * 4 + 1] / 255, t[i * 4 + 2] / 255, 1)
    end
  end
  return id
end

-- raw RGBA bytes (for checks against FrontPpu.render)
function M.raw(S)
  local t = {}
  M.draw(S, t)
  local parts = {}
  for i = 0, W * H - 1 do parts[i + 1] = string.char(t[i * 4], t[i * 4 + 1], t[i * 4 + 2], 255) end
  return table.concat(parts)
end

return M
