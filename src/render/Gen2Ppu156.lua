-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- A GAME BOY COLOR PPU FRAME, DRAWN (round 156).
--
-- The screens src/import/Gen2Screens156.lua reads off the cartridge's own
-- run are whole PPU frames: a BG map scrolled by SCX / SCY, the window from
-- WX - 7 / WY, sprites from OAM.  This draws one such frame into an image
-- the way the hardware composes it (CGB):
--   BG / window tile  attr bits 0-2 palette, 3 VRAM bank, 5 x flip, 6 y flip,
--                     7 BG-over-OBJ priority; LCDC bit 4 picks $8000 or the
--                     signed $8800 addressing, bit 3 / 6 the BG / window map
--   sprite            OAM y - 16, x - 8, tile, attr (palette 0-2, bank 3,
--                     flips 5 / 6, behind-BG 7); 8 x 8 or 8 x 16 by LCDC
--                     bit 2; colour 0 is clear; a lower OAM index wins
-- Nothing in this file holds cartridge data: the frame (tiles, palettes,
-- maps) comes from the import.
local M = {}

local function tableOf(T, k)
  if type(T) ~= "table" then return nil end
  local v = T[k]
  if v == nil then v = T[tostring(k)] end
  return v
end
M.tableOf = tableOf

-- hex string -> 0-based byte array
function M.codes(h)
  local out = {}
  for i = 1, #(h or "") / 2 do out[i - 1] = tonumber(h:sub(i * 2 - 1, i * 2), 16) or 0 end
  return out
end

-- 2bpp tile (hex) -> 64 colour indices (1-based)
local pxCache = setmetatable({}, { __mode = "v" })
local function pixelsOf(h)
  if type(h) ~= "string" or #h < 32 then return nil end
  local c = pxCache[h]
  if c then return c end
  local px = {}
  for y = 0, 7 do
    local lo = tonumber(h:sub(y * 4 + 1, y * 4 + 2), 16) or 0
    local hi = tonumber(h:sub(y * 4 + 3, y * 4 + 4), 16) or 0
    for x = 0, 7 do
      local b = 7 - x
      px[y * 8 + x + 1] = math.floor(lo / 2 ^ b) % 2 + (math.floor(hi / 2 ^ b) % 2) * 2
    end
  end
  pxCache[h] = px
  return px
end
M.pixelsOf = pixelsOf

local function palList(P)
  local cols = {}
  for i = 1, 32 do
    local c = tableOf(P, i)
    cols[i] = type(c) == "table" and { (tableOf(c, 1) or 0) / 255, (tableOf(c, 2) or 0) / 255, (tableOf(c, 3) or 0) / 255 }
      or { 1, 1, 1 }
  end
  return cols
end
M.palList = palList

-- F = { bg = { tm = codes, at = codes, cols = 32 }, win = { ... cols = 20 } or nil,
--       tiles (key -> pool index), pool, bgp, obp, scx, scy, wx, wy, lcdc,
--       oam = { { y, x, id, attr }, ... } } -> ImageData 160 x 144
function M.render(F)
  local img = love.image.newImageData(160, 144)
  local lcdc = F.lcdc or 0xE3
  local bgp, obp = palList(F.bgp), palList(F.obp)
  local tiles, pool = F.tiles, F.pool
  local function tilePx(key)
    local idx = tableOf(tiles, key)
    return pixelsOf(idx and tableOf(pool, idx))
  end
  local scx, scy, wx, wy = F.scx or 0, F.scy or 0, F.wx or 167, F.wy or 144
  local winOn = F.win and math.floor(lcdc / 32) % 2 == 1 and wx <= 166 and wy <= 143
  local colour, prio = {}, {}
  for y = 0, 143 do
    for x = 0, 159 do
      local L, mx, my
      if winOn and y >= wy and x >= wx - 7 then
        L, mx, my = F.win, x - (wx - 7), y - wy
      else
        L, mx, my = F.bg, (x + scx) % 256, (y + scy) % 256
      end
      local cx, cy = math.floor(mx / 8), math.floor(my / 8)
      local i = cy * (L.cols or 32) + cx
      local t = (cx < (L.cols or 32) and L.tm[i]) or 0x7F
      local a = (cx < (L.cols or 32) and L.at[i]) or 0
      local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
      local px = tilePx(key)
      local tx, ty = mx % 8, my % 8
      if math.floor(a / 32) % 2 == 1 then tx = 7 - tx end
      if math.floor(a / 64) % 2 == 1 then ty = 7 - ty end
      local c = px and px[ty * 8 + tx + 1] or 0
      local col = bgp[(a % 8) * 4 + c + 1]
      img:setPixel(x, y, col[1], col[2], col[3], 1)
      colour[y * 160 + x] = c
      prio[y * 160 + x] = a >= 128
    end
  end
  if math.floor(lcdc / 2) % 2 == 1 and F.oam then
    local tall = math.floor(lcdc / 4) % 2 == 1
    for n = #F.oam, 1, -1 do
      local e = F.oam[n]
      local sy, sx, id, a = e[1] - 16, e[2] - 8, e[3], e[4]
      local h = tall and 16 or 8
      if tall then id = id - id % 2 end
      for yy = 0, h - 1 do
        for xx = 0, 7 do
          local X, Y = sx + xx, sy + yy
          if X >= 0 and X < 160 and Y >= 0 and Y < 144 then
            local tx = math.floor(a / 32) % 2 == 1 and 7 - xx or xx
            local ty = math.floor(a / 64) % 2 == 1 and h - 1 - yy or yy
            local px = tilePx(512 + (math.floor(a / 8) % 2 == 1 and 256 or 0) + id + math.floor(ty / 8))
            local c = px and px[(ty % 8) * 8 + tx + 1] or 0
            local under = colour[Y * 160 + X]
            if c ~= 0 and not ((a >= 128 or prio[Y * 160 + X]) and under ~= 0) then
              local col = obp[(a % 8) * 4 + c + 1]
              img:setPixel(X, Y, col[1], col[2], col[3], 1)
            end
          end
        end
      end
    end
  end
  return img
end

-- a cached Image per key (the caller's: what changes the frame)
local cache = setmetatable({}, { __mode = "k" })
function M.image(owner, key, build)
  local c = cache[owner]
  if not c then c = { n = 0 } cache[owner] = c end
  if c[key] then return c[key] end
  c.n = c.n + 1
  if c.n > 32 then c = { n = 1 } cache[owner] = c end
  local data = build()
  if not data then return nil end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  c[key] = img
  return img
end

return M
