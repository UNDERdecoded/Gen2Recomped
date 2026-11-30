-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 107: the Temple of Droplets' shafts of light (TEMPLE_OF_DROPLETS_MANAGER's BG3), which ToDObjects left
-- undrawn (its todBg flag only).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/manager/templeOfDropletsManager.c):
--   * sub_0805AAF0(n): LoadGfxGroup(gUnk_08108648[n]) ($31 .. $35: the BG3 screen map into gBG3Buffer, 32 x 32
--     entries, 32 x 64 for $34 / $35), BLDCNT $3E48 (BG3 the first target, alpha, BG1-BG3 / OBJ / backdrop the
--     second), BLDALPHA (8, 16), BG3 control BGCNT_SCREENBASE(30) | BGCNT_CHARBASE(1) (characters at $4000: the
--     room's tileset; priority 0), WIN1 on with BG3 inside it only.  n = unk_23: type 0 1 / 2 by its local flag,
--     type 1 1, type 2 1 / type 3 2, type 4 3 or 4, type 6 0.
--   * The manager's EntityData is copied over the manager from +$30, so unk_34 / unk_36 = the low / high halves of
--     its paramB.  sub_0805A94C (types 0-3, 6): BG3 offset = (scroll - origin) + (unk_34, unk_36), WIN1 = the
--     256 x 256 square of the picture on screen (no wrap): the light sits at room (-unk_34, -unk_36).
--     sub_0805A9CC (type 4): x the same; y: t = (scroll_y - origin_y) + unk_36, yOffset = t & $3F, the map from
--     row (t / 64) * 8 of the 64-row buffer, WIN1 the full height: the 256 x 512 picture scrolls 1:1 with the room.
--   * sub_0805AA58 every frame: every 8 frames palette 5 = gUnk_085A97A0[unk_21 = (unk_21 + 1) & 3]; every 16
--     frames BLDALPHA = gUnk_081085B8[unk_22 = (unk_22 + 1) & $F] (EVA 5 .. 9, EVB 16).  Type 6's sub_0805A68C
--     writes its own unk_2c ($1000 .. $1008) instead unless it is at $1008 with Link near.
-- PORT: the managers are found among the dungeon's tracked tickers each frame; one picture per (room, group, palette phase) from the room's tileset characters, the group's map and the
--   room's palettes (bank 5 from gUnk_085A97A0); drawn after the world's priority passes (R33.drawWorld, as
--   LIGHT_RAY_MANAGER's BG3) with love's additive blend at EVA / 16 (GBA alpha with EVB 16 is src * EVA / 16 + dst).
-- The tables come from the player's ROM (RomTables "ToDBg107.*").
local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = {}
M.MGR_TOD = 0x15
local RT = require("src.zelda.tmc.RomTables")

local function s16(v) v = band(v or 0, 0xFFFF) if v >= 0x8000 then v = v - 0x10000 end return v end
local function u16(s, o) return (s:byte(o + 1) or 0) + (s:byte(o + 2) or 0) * 256 end
local function rgb(c)
  local r5, g5, b5 = band(c, 31), band(rshift(c, 5), 31), band(rshift(c, 10), 31)
  return { math.floor(r5 * 255 / 31), math.floor(g5 * 255 / 31), math.floor(b5 * 255 / 31) }
end

-- the group's gBG3Buffer map and the tileset's VRAM (characters at $4000)
local function sources(r, g)
  local A = r.assets
  local h = r.maps.header
  local info = A:area(r.area)
  local ts = info and info.tilesets and info.tilesets[h.ts]
  if not ts then return nil end
  local lo = A.store:read(ts.file) or ""
  if #lo < 0xC000 then lo = lo .. string.rep("\0", 0xC000 - #lo) else lo = lo:sub(1, 0xC000) end
  local hi = ts.hiFile and A.store:read(ts.hiFile) or string.rep("\0", 0x4000)
  local vram = lo .. hi:sub(1, 0x4000)
  local map
  A.gfxBlob = A.gfxBlob or A.store:read("gfxgroups.bin") or ""
  for _, it in ipairs(A.manifest.gfxGroups and A.manifest.gfxGroups[g] or {}) do
    local bytes = A.gfxBlob:sub(it[2] + 1, it[2] + it[3])
    if it[1] >= 0x06000000 and it[1] < 0x06010000 then
      local o = it[1] - 0x06000000
      vram = vram:sub(1, o) .. bytes .. vram:sub(o + #bytes + 1)
    elseif it[1] == 0x02001A40 then map = bytes end
  end
  return vram, map
end

function M.groupFor(n)
  local G = RT.t("ToDBg107.GROUPS")
  return G and G[n] or 0
end

-- the picture for unk_23 = n and palette phase ph (cached on the room)
function M.picture(r, n, ph)
  r.todBg107 = r.todBg107 or {}
  local key = n .. ":" .. ph
  local c = r.todBg107[key]
  if c ~= nil then return c or nil end
  local ok, img = pcall(function()
    local g = M.groupFor(n)
    if g == 0 then return nil end
    local vram, map = sources(r, g)
    if not (vram and map) then return nil end
    local rows = math.floor(#map / 64)
    local A = r.assets
    local pals = r.atlas and r.atlas.palettes or A:areaPalettes(r.area, r.maps.header.ts)
    local P = RT.t("ToDBg107.PALS")
    local pal5 = {}
    for i = 0, 15 do pal5[i] = P and P[ph * 16 + i] and rgb(P[ph * 16 + i]) or (pals[5] and pals[5][i]) end
    local imgd, ptr = A.newPixels(256, rows * 8)
    for ty = 0, rows - 1 do
      for tx = 0, 31 do
        local se = u16(map, (ty * 32 + tx) * 2)
        local tile = band(se, 0x3FF)
        local hf, vf = band(se, 0x400) ~= 0, band(se, 0x800) ~= 0
        local bank = rshift(se, 12)
        local pal = bank == 5 and pal5 or pals[bank]
        local tb = 0x4000 + tile * 32
        for py = 0, 7 do
          local sy = vf and (7 - py) or py
          for px = 0, 7 do
            local sx = hf and (7 - px) or px
            local byte = vram:byte(tb + sy * 4 + rshift(sx, 1) + 1) or 0
            local ci = (sx % 2 == 0) and band(byte, 15) or rshift(byte, 4)
            local col = ci ~= 0 and pal and pal[ci]
            if col then A.putPixel(imgd, ptr, 256, tx * 8 + px, ty * 8 + py, col[1], col[2], col[3], 255) end
          end
        end
      end
    end
    M.lastData = imgd -- (tests / harness: the last picture's pixels)
    local image = love.graphics.newImage(imgd)
    image:setFilter("nearest", "nearest")
    return image
  end)
  if not ok then r.todBg107[key] = false return nil end
  r.todBg107[key] = img or false
  return img
end

-- the room's TEMPLE_OF_DROPLETS_MANAGERs: the dungeon's tracked tickers (Dungeon:track via R26.ticker)
function M.managers(f)
  local d = f._dungeon
  local out = {}
  for _, m in ipairs(d and d.objs or {}) do
    if m.kind == 9 and m.id == M.MGR_TOD and m.ticker and not m.deleted then
      if not m.room107 then m.room107, m.u21, m.u22, m.t8, m.t16 = f.room, 0, 0, 8, 16 end
      if m.room107 == f.room then out[#out + 1] = m end
    end
  end
  return out
end

-- sub_0805AA58 (once per frame, from Field:update's R27A frame hook)
function M.step(m)
  m.t8 = (m.t8 or 8) - 1
  if m.t8 <= 0 then m.t8 = 8; m.u21 = band((m.u21 or 0) + 1, 3) end
  m.t16 = (m.t16 or 16) - 1
  if m.t16 <= 0 then m.t16 = 16; m.u22 = band((m.u22 or 0) + 1, 0xF) end
end

function M.eva(f, m)
  local B = RT.t("ToDBg107.BLEND")
  local cyc = B and B[m.u22 or 0] or 0x1008
  if m.type == 6 then
    local a = m.alpha or 0x1000
    local near = f:playerInRegion(m.x, m.y, 0x18, 0x18)
    if not (near and a > 0x1007) then cyc = a end
  end
  return band(cyc, 0x1F)
end

function M.frame(f)
  if f.isAux107 then return nil end
  local l = M.managers(f)
  for _, m in ipairs(l) do M.step(m) end
  f.todBg107 = #l > 0 and l or nil
  return nil
end

-- the light over the picture
function M.draw(f)
  local l = f.todBg107
  if not l then return end
  local g = love.graphics
  for _, m in ipairs(l) do
    if m.bg3 and not m.deleted and m.room107 == f.room and m.unk23 then
      local img = M.picture(f.room, m.unk23, m.u21 or 0)
      local eva = M.eva(f, m)
      if img and eva > 0 then
        local camX, camY = math.floor(f.camX or 0), math.floor(f.camY or 0)
        local ox, oy = s16(m.b16), s16(m.b32)
        g.push("all")
        g.setBlendMode("add")
        g.setColor(1, 1, 1, math.min(16, eva) / 16)
        if m.type == 4 then
          -- the 256 x 512 map scrolls 1:1 (sub_0805A9CC), WIN1 the full height
          g.draw(img, -ox - camX, -oy - camY)
        else
          local sx, sy = -ox - camX, -oy - camY
          g.draw(img, sx, sy) -- WIN1: the 256 x 256 square, no wrap
        end
        g.pop()
      end
    end
  end
end

do
  local R33 = require("src.zelda.tmc.R33")
  if not R33._todBg107 then
    R33._todBg107 = true
    local d0 = R33.drawWorld
    R33.drawWorld = function(f, ...)
      local x = d0(f, ...)
      if not f._todPass108 then M.draw(f) end -- (no priority-0 pass this picture: drawn over the world as before)
      f._todPass108 = nil
      return x
    end
  end
  -- round 108: the light in the priority-0 slot of Priority.compose (BG3 priority 0: over the BGs and the OBJ
  -- priority 1 .. 3 sprites, under the priority-0 ones), not over every sprite
  local R37 = require("src.zelda.tmc.R37")
  if not R37._todBg108 then
    R37._todBg108 = true
    local bp0 = R37.bgPass
    R37.bgPass = function(f, r, p, camX, camY)
      bp0(f, r, p, camX, camY)
      if p == 0 and r == f.room and f.todBg107 then M.draw(f); f._todPass108 = true end
    end
  end
end

return M
