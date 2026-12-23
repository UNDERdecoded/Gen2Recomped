-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 37 (XD BATTLE-FX, -- xd37b): THE GSparticle 3.2 BANKS' TEXTURES, ALL OF THEM.
-- Pure Lua (no love.*). Xd18Battle (one tagged line) replaces a 3.2 bank's texture groups with these at run time.
--
-- READ (the banks themselves, kit scratch_claude/xd/bfx1 tools/bankdump.lua; the Shadow aura's x145 as the case):
--   the texture row (12 bytes at +0x10): u8 the id, +4 the KIND, +8 the offset from the bank's start.
--     kind 0 = ONE texture header there (u16 w, u16 h, +5 count, +0x08 the format CODE, +0x28 the image offset);
--     kind 2 = an ANIMATED list there: u32 n, then n u32 offsets (from the list) of n texture headers (x145's texture 0:
--              15 frames of 96 x 96 I8 - the Shadow aura's purple FLAME).
--   format codes: 0x40 = I4 (x145's texture 1: 32 x 32, 0x200 bytes of image = 4 bits a texel), plus Fx4Import's table.
-- Round 17's Xd17Bank.textures read kind 0 only and Fx4Import's code table has no 0x40: every animated texture and
-- every I4 texture of XD's 3.2 banks came out EMPTY (w 0, no image) - their billboards were never drawn (the aura's
-- flames, its sparks; the same for any move bank using them).

local M = {}
M.ON = true
M.CODE = { [0x40] = 0 } -- + Fx4Import.FORMAT_CODE
M.stats = { banks = 0, anim = 0, i4 = 0, filled = 0 }

local byte, floor = string.byte, math.floor
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- one texture header at off -> { w, h, fmt, image } or nil
function M.header(s, off)
  if not off or off + 0x2C > #s then return nil end
  local w, h, code, img = u16(s, off), u16(s, off + 2), u32(s, off + 8), u32(s, off + 0x28)
  if not (w and h and code and img) or w == 0 or h == 0 or w > 1024 or h > 1024 then return nil end
  local F4 = require("src.colosseum.battle.fx.Fx4Import")
  local fmt = M.CODE[code]
  if fmt == nil then fmt = F4.FORMAT_CODE and F4.FORMAT_CODE[code] end
  if fmt == nil or off + img >= #s then return nil end
  if code == 0x40 then M.stats.i4 = M.stats.i4 + 1 end
  return { w = w, h = h, fmt = fmt, image = off + img }
end

-- the bank's texture groups (Fx1's shape: { w, h, fmt, images = { offset ... } }), one per texture row
function M.groups(s)
  if type(s) ~= "string" or u32(s, 0) ~= 0x01F056DA then return nil end
  local nt = u16(s, 0x0A)
  if not nt or nt > 64 then return nil end
  local out = {}
  for t = 0, nt - 1 do
    local row = 0x10 + t * 12
    local kind, off = u32(s, row + 4), u32(s, row + 8)
    local g
    if kind == 2 and off and off + 4 <= #s then
      local n = u32(s, off)
      if n and n >= 1 and n <= 64 then
        local imgs, h0 = {}, nil
        for k = 0, n - 1 do
          local fo = u32(s, off + 4 + 4 * k)
          local h = fo and M.header(s, off + fo)
          if h and (not h0 or (h.w == h0.w and h.h == h0.h and h.fmt == h0.fmt)) then h0 = h0 or h; imgs[#imgs + 1] = h.image end
        end
        if h0 and #imgs > 0 then g = { w = h0.w, h = h0.h, fmt = h0.fmt, images = imgs, anim = true }; M.stats.anim = M.stats.anim + 1 end
      end
    else
      local h = M.header(s, off)
      if h then
        local n = byte(s, off + 6) or 1
        local imgs = {}
        if n >= 2 and n <= 32 then
          for i = 0, n - 1 do local io = u32(s, off + 0x28 + 4 * i); if io and io > 0 and off + io < #s then imgs[#imgs + 1] = off + io end end
        end
        if #imgs == 0 then imgs[1] = h.image end
        g = { w = h.w, h = h.h, fmt = h.fmt, images = imgs }
      end
    end
    out[#out + 1] = g or { w = 0, h = 0, images = {} }
  end
  return out
end

-- (run time) a 3.2 bank's groups fixed in the shared doc once; returns SeqPlayer1-shaped groups (frames keys)
function M.fix(f, D, file, bytes)
  if not M.ON or not (f and D and file and bytes) then return nil end
  f._xd37tex = f._xd37tex or {}
  if f._xd37tex[file] == nil then
    local gs = M.groups(bytes)
    local old = D.groups and D.groups[file]
    local better = false
    if gs then for i, g in ipairs(gs) do local o = old and old[i]; if #(g.images or {}) > #((o and o.images) or {}) then better = true end end end
    if better then
      D.groups = D.groups or {}
      D.groups[file] = gs
      if f._fx1groups then f._fx1groups[file] = nil end
      if f._fx1img then for k in pairs(f._fx1img) do if k:sub(1, #file + 1) == file .. "#" then f._fx1img[k] = nil end end end
      if f._xd18img then for k in pairs(f._xd18img) do if k:sub(1, #file + 1) == file .. "#" then f._xd18img[k] = nil end end end
      M.stats.filled = M.stats.filled + 1
    end
    f._xd37tex[file] = true
    M.stats.banks = M.stats.banks + 1
  end
  local gs = D.groups and D.groups[file]
  if not gs then return nil end
  local out = {}
  for gi, g in ipairs(gs) do
    local fr = {}
    for ii = 1, #(g.images or {}) do fr[ii] = file .. "#" .. gi .. "#" .. ii end
    out[gi] = { frames = fr, w = g.w, h = g.h, anim = g.anim }
  end
  return out
end

return M
