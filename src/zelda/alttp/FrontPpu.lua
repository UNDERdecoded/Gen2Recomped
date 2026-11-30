-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- A SMALL GBA PICTURE PROCESSOR for the front end's screens (round 102).
--
-- The front end's screens are what the cartridge's own code leaves in VRAM,
-- palette RAM, OAM and the display registers (FrontRun runs that code at
-- import; Front102 keeps whole snapshots). This draws one snapshot the way
-- the GBA would: text-mode BG0-3 (4 / 8 bpp, 256 / 512 maps, scroll), the
-- regular OBJs (1D or 2D mapping, flips, 4 / 8 bpp), priorities (BGs under
-- the OBJs of the same priority, lower numbers on top), the colour effects of
-- BLDCNT (alpha with BLDALPHA, brighten / darken with BLDY) and the forced
-- blank. Not drawn: affine BGs / OBJs, windows, mosaic (the front end's
-- snapshots do not use them; `unsupported` reports any).
--
-- A snapshot: { vram = string (0x18000), pal = string (0x400),
--               oam = string (0x400), io = string (>= 0x56) }.

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local P = {}

local W, H = 240, 160

local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return (a or 0) + (b or 0) * 256 end

local OBJ_SIZES = {
  [0] = { [0] = { 8, 8 }, { 16, 16 }, { 32, 32 }, { 64, 64 } },
  [1] = { [0] = { 16, 8 }, { 32, 8 }, { 32, 16 }, { 64, 32 } },
  [2] = { [0] = { 8, 16 }, { 8, 32 }, { 16, 32 }, { 32, 64 } },
}
P.OBJ_SIZES = OBJ_SIZES

-- the display registers of a snapshot
function P.regs(snap)
  local io = snap.io
  local t = { disp = u16(io, 0), bld = u16(io, 0x50), alpha = u16(io, 0x52), y = u16(io, 0x54) % 32, bgs = {} }
  for i = 0, 3 do
    t.bgs[i] = { cnt = u16(io, 8 + 2 * i), x = u16(io, 0x10 + 4 * i) % 512, y = u16(io, 0x12 + 4 * i) % 512,
                 on = band(t.disp, lshift(0x100, i)) ~= 0 }
  end
  return t
end

-- what this processor leaves out (for checks)
function P.unsupported(snap)
  local r = P.regs(snap)
  local out = {}
  local mode = band(r.disp, 7)
  if mode ~= 0 and not (mode == 1 and not r.bgs[2].on) then out[#out + 1] = "mode " .. mode end
  if band(r.disp, 0xE000) ~= 0 then out[#out + 1] = "windows" end
  return out
end

-- colour word -> r, g, b (0-31)
local function c5(c) return band(c, 31), band(rshift(c, 5), 31), band(rshift(c, 10), 31) end

-- the pixel colour index of a BG layer at screen (x, y): nil = transparent,
-- else the palette entry (0-255)
local function bgPixel(snap, b, x, y)
  local cnt = b.cnt
  local cb = band(rshift(cnt, 2), 3) * 0x4000
  local sb = band(rshift(cnt, 8), 31) * 0x800
  local bpp8 = band(cnt, 0x80) ~= 0
  local size = rshift(cnt, 14)
  local w = (size == 1 or size == 3) and 512 or 256
  local h = (size == 2 or size == 3) and 512 or 256
  local px, py = (x + b.x) % w, (y + b.y) % h
  local tx, ty = rshift(px, 3), rshift(py, 3)
  local blk = 0
  if size == 1 then blk = rshift(tx, 5)
  elseif size == 2 then blk = rshift(ty, 5)
  elseif size == 3 then blk = rshift(tx, 5) + 2 * rshift(ty, 5) end
  local word = u16(snap.vram, sb + blk * 0x800 + ((ty % 32) * 32 + (tx % 32)) * 2)
  local tile = band(word, 1023)
  local sx, sy = px % 8, py % 8
  if band(word, 1024) ~= 0 then sx = 7 - sx end
  if band(word, 2048) ~= 0 then sy = 7 - sy end
  local ci
  if bpp8 then
    local o = cb + tile * 64 + sy * 8 + sx
    if o >= 0x10000 then return nil end
    ci = snap.vram:byte(o + 1) or 0
    if ci == 0 then return nil end
    return ci
  end
  local o = cb + tile * 32 + sy * 4 + rshift(sx, 1)
  if o >= 0x10000 then return nil end
  local v = snap.vram:byte(o + 1) or 0
  ci = (sx % 2 == 1) and rshift(v, 4) or band(v, 15)
  if ci == 0 then return nil end
  return rshift(word, 12) * 16 + ci
end

-- the regular OBJs in OAM order: { x, y, w, h, tile, pal, hf, vf, prio, bpp8, semi }
function P.objects(snap)
  local out = {}
  local o = snap.oam
  for k = 0, 127 do
    local a0, a1, a2 = u16(o, k * 8), u16(o, k * 8 + 2), u16(o, k * 8 + 4)
    local mode = band(rshift(a0, 8), 3)
    if mode == 0 then
      local shape, size = rshift(a0, 14), rshift(a1, 14)
      local wh = OBJ_SIZES[shape] and OBJ_SIZES[shape][size]
      if wh then
        local x, y = band(a1, 511), band(a0, 255)
        if x >= 256 then x = x - 512 end
        if y >= 160 then y = y - 256 end
        out[#out + 1] = { index = k, x = x, y = y, w = wh[1], h = wh[2], tile = band(a2, 1023), pal = rshift(a2, 12),
                          hf = band(a1, 0x1000) ~= 0, vf = band(a1, 0x2000) ~= 0, prio = band(rshift(a2, 10), 3),
                          bpp8 = band(a0, 0x2000) ~= 0, semi = band(rshift(a0, 10), 3) == 1 }
      end
    end
  end
  return out
end

-- one snapshot -> raw RGBA bytes (W x (y1 - y0)), drawn as the GBA would.
-- opts (all optional):
--   skip = { [oam index] = true }  OBJs left out (the parts the runtime draws)
--   only = { [oam index] = true }  only these OBJs, no BGs, clear backdrop
--   pal  = { [oam index] = bank }  an OBJ drawn with another palette bank
--   y0, y1                          the rows (default 0, 160)
--   noBg = { [bg] = true }          BG layers left out
function P.render(snap, opts)
  opts = opts or {}
  local r = P.regs(snap)
  local pal = snap.pal
  local oneD = band(r.disp, 0x40) ~= 0
  local y0, y1 = opts.y0 or 0, opts.y1 or H
  local only, skip, palOv, noBg = opts.only, opts.skip or {}, opts.pal or {}, opts.noBg or {}
  local function colour(i) return c5(u16(pal, i * 2)) end
  local objs = band(r.disp, 0x1000) ~= 0 and P.objects(snap) or {}
  local objC, objP, objSemi = {}, {}, {}
  for k = #objs, 1, -1 do
    local ob = objs[k]
    local idx = ob.index
    if (only and only[idx]) or (not only and not skip[idx]) then
      local bank = palOv[idx] or ob.pal
      for yy = 0, ob.h - 1 do
        local sy = ob.y + yy
        if sy >= y0 and sy < y1 then
          for xx = 0, ob.w - 1 do
            local sx = ob.x + xx
            if sx >= 0 and sx < W then
              local tx, ty = ob.hf and (ob.w - 1 - xx) or xx, ob.vf and (ob.h - 1 - yy) or yy
              local ci
              if ob.bpp8 then
                local t = ob.tile + (oneD and (rshift(ty, 3) * (ob.w / 8) * 2) or (rshift(ty, 3) * 32)) + rshift(tx, 3) * 2
                local o = 0x10000 + band(t, 1023) * 32 + (ty % 8) * 8 + tx % 8
                ci = snap.vram:byte(o + 1) or 0
                if ci ~= 0 then ci = 256 + ci else ci = nil end
              else
                local t = ob.tile + (oneD and (rshift(ty, 3) * (ob.w / 8)) or (rshift(ty, 3) * 32)) + rshift(tx, 3)
                local o = 0x10000 + band(t, 1023) * 32 + (ty % 8) * 4 + rshift(tx % 8, 1)
                local v = snap.vram:byte(o + 1) or 0
                local c = (tx % 2 == 1) and rshift(v, 4) or band(v, 15)
                ci = c ~= 0 and (256 + bank * 16 + c) or nil
              end
              if ci then
                local i = sy * W + sx
                if objP[i] == nil or ob.prio <= objP[i] then objC[i], objP[i], objSemi[i] = ci, ob.prio, ob.semi end
              end
            end
          end
        end
      end
    end
  end
  local bld, eva, evb = r.bld, math.min(16, band(r.alpha, 31)), math.min(16, band(rshift(r.alpha, 8), 31))
  local effect = band(rshift(bld, 6), 3)
  local evy = math.min(16, r.y)
  local order = {}
  if not only then
    for prio = 0, 3 do
      for i = 0, 3 do
        local b = r.bgs[i]
        if b.on and not noBg[i] and band(b.cnt, 3) == prio then order[#order + 1] = i end
      end
    end
  end
  local forced = band(r.disp, 0x80) ~= 0
  local raw = {}
  for y = y0, y1 - 1 do
    for x = 0, W - 1 do
      local i = y * W + x
      local c1, t1, c2, t2, semi
      local op = objP[i]
      local k = 1
      for prio = 0, 3 do
        if op == prio and not c2 then
          if not c1 then c1, t1, semi = objC[i], 16, objSemi[i] elseif not c2 then c2, t2 = objC[i], 16 end
        end
        while k <= #order and band(r.bgs[order[k]].cnt, 3) == prio do
          if not c2 then
            local ci = bgPixel(snap, r.bgs[order[k]], x, y)
            if ci then
              if not c1 then c1, t1 = ci, lshift(1, order[k]) else c2, t2 = ci, lshift(1, order[k]) end
            end
          end
          k = k + 1
        end
        if c2 then break end
      end
      if only and not c1 then
        raw[#raw + 1] = "\0\0\0\0"
      else
        if not c1 then c1, t1 = 0, 32 end
        if not c2 then c2, t2 = 0, 32 end
        local R, G, B = colour(c1)
        if forced then R, G, B = 31, 31, 31
        elseif not only and (semi or (effect == 1 and band(bld, t1) ~= 0)) and band(rshift(bld, 8), t2) ~= 0 then
          local R2, G2, B2 = colour(c2)
          R = math.min(31, rshift(R * eva + R2 * evb, 4))
          G = math.min(31, rshift(G * eva + G2 * evb, 4))
          B = math.min(31, rshift(B * eva + B2 * evb, 4))
        elseif not only and effect == 2 and band(bld, t1) ~= 0 then
          R = R + rshift((31 - R) * evy, 4); G = G + rshift((31 - G) * evy, 4); B = B + rshift((31 - B) * evy, 4)
        elseif not only and effect == 3 and band(bld, t1) ~= 0 then
          R = R - rshift(R * evy, 4); G = G - rshift(G * evy, 4); B = B - rshift(B * evy, 4)
        end
        raw[#raw + 1] = string.char(R * 8 + rshift(R, 2), G * 8 + rshift(G, 2), B * 8 + rshift(B, 2), 255)
      end
    end
  end
  return table.concat(raw), W, y1 - y0
end

-- raw RGBA (from render) -> a LOVE Image
function P.image(raw, w, h)
  local id = love.image.newImageData(w, h, "rgba8", raw)
  local img = love.graphics.newImage(id)
  img:setFilter("nearest", "nearest")
  return img
end

-- a whole snapshot from FrontRun's machine (tables indexed from 0)
function P.capture(S)
  local function str(t, n)
    local parts, buf = {}, {}
    for i = 0, n - 1 do
      buf[#buf + 1] = t[i] or 0
      if #buf == 4096 then parts[#parts + 1] = string.char(unpack(buf)); buf = {} end
    end
    if #buf > 0 then parts[#parts + 1] = string.char(unpack(buf)) end
    return table.concat(parts)
  end
  return { vram = str(S.vram, 0x18000), pal = str(S.pal, 0x400), oam = str(S.oam, 0x400), io = str(S.io, 0x60) }
end

return P
