-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 112: THE TRIFORCE ROOM'S OWN PICTURE (Module19), traced with the
-- r112 kit.
--
--   The GBA never builds this room from an overworld screen or from
--   Overworld_LoadOverlays2 (r111's "0x93 for room 0x189" is never drawn
--   here): Module19's steps load three 32 x 32 maps of their own with
--   LZ77UnCompVram (`svc #0x12` 0x08135B8C):
--     0x0806B4C8 / 0x0806B4CA: the map to 0x0600A000 (BG1: BG1CNT `=0xF441`,
--       priority 1, as module 0x18 left it -- 0x0806B38C / 0x08076C5C);
--     0x0806B596 / 0x0806B598: the map to 0x0600C000 (BG2: BG2CNT `=0xF842`,
--       priority 2 -- 0x08076C64);
--     0x0806B59E / 0x0806B5A0: the map to 0x0600E000 (BG3: BG3CNT `=0xFC41`
--       written at 0x0806B5DC, priority 1).
--   All over the tiles / palette Module19 loads (Ending104's sheets 36 / 81
--   and palette); BLDCNT `=0x3C42` (0x0806B5E4: alpha, BG1 the first target,
--   BG2 / BG3 / OBJ / backdrop the second), BLDALPHA 12 / 12 (`movs r1, #0xc`
--   0x0806B5EC to +0x998 / +0x999); BG1 / BG2 scroll (8, 0x30) (0x0806B5FA /
--   0x0806B608), the three BGs scrolled together (the module-0x19 branch of the
--   VBlank copy 0x08068850), which is the port's camera here (8, 48).
--   Layers, bottom up: the backdrop, BG2 (priority 2: the floor, the green
--   drapes), BG3 (priority 1: the dais and the carpet again), BG1 (priority 1:
--   the curtains' light) blended 12/16 + 12/16 over what is under it; Link
--   walks over BG3's carpet, so his OBJ is above them all (priority <= 1).
--
-- Before this round the port drew overworld screen 0x88's maps with those
-- tiles (a wrong picture: the tiles do not belong to it) and added BG1.
-- OURS: Link's OBJ priority in this room was not traced (put above the BGs, as
-- the carpet under him requires); the Triforce polyhedron (Poly107) stays over
-- the BGs; the blend is done in 8 bits.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "tri112" }

-- (site of the `ldr rX, =src`, site of the `ldr rY, =vram`)
M.MAPS = { { 0x0806B4C8, 0x0806B4CA }, { 0x0806B596, 0x0806B598 }, { 0x0806B59E, 0x0806B5A0 } }
M.CNT = { bg1 = 0x0806B38C, bg1b = 0x08076C5C, bg2 = 0x08076C64, bg3 = 0x0806B5DC }
M.BLD = 0x0806B5E4
M.IMM = { alpha = { 0x0806B5EC, 0x2100 }, sx = { 0x0806B5FA, 0x2100 }, sy = { 0x0806B608, 0x2100 } }
M.SWI = 0x08135B8C            -- svc #0x12
M.CALLS = { 0x0806B4CC, 0x0806B59A, 0x0806B5A2 }

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
-- the target of a Thumb bl at a
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a + 2))
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end
M.blTarget = blTarget

-- the screen base of a BGxCNT value
function M.screenBase(cnt) return 0x06000000 + band(rshift(cnt, 8), 0x1F) * 0x800 end

function M.extract(rom, R, check)
  if not rom then return {} end
  local ok = rom:u16(off(M.SWI)) == 0xDF12
  for _, c in ipairs(M.CALLS) do ok = ok and blTarget(rom, c) == M.SWI end
  local cnt = {}
  for k, a in pairs(M.CNT) do cnt[k] = lit(rom, a); ok = ok and cnt[k] ~= nil end
  local v = {}
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); ok = ok and v[k] ~= nil end
  local bld = lit(rom, M.BLD)
  ok = ok and bld ~= nil and cnt.bg1 == cnt.bg1b
  if not ok then check(false, "tri112: Module19's map loads / BG registers") return {} end
  -- each map to the BG whose screen base is its VRAM destination
  local t = { bld = bld, eva = v.alpha, evb = v.alpha, sx = v.sx, sy = v.sy, prio = {}, maps = {} }
  local byBase = {}
  for _, k in ipairs({ "bg1", "bg2", "bg3" }) do byBase[M.screenBase(cnt[k])] = k; t.prio[k] = band(cnt[k], 3) end
  for _, m in ipairs(M.MAPS) do
    local src, dst = lit(rom, m[1]), lit(rom, m[2])
    local k = dst and byBase[dst]
    local d = src and k and rom:lz77(off(src))
    if not (d and #d == 2048) then check(false, "tri112: a Triforce room map") return {} end
    local words = {}
    for i = 0, 1023 do words[i + 1] = d:byte(i * 2 + 1) + d:byte(i * 2 + 2) * 256 end
    t.maps[k] = words
  end
  -- BLDCNT: alpha mode with BG1 the only first target
  ok = t.maps.bg1 and t.maps.bg2 and t.maps.bg3 and band(bld, 0xC0) == 0x40 and band(bld, 0x3F) == 0x02
       and band(bld, 0x3C00) == 0x3C00 and t.prio.bg3 < t.prio.bg2 and t.prio.bg1 <= t.prio.bg3 and t.eva <= 16 and true or false
  check(ok, "tri112: the Triforce room's maps / layers / blend")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.maps and t.maps.bg2 and t
end
M.T = T

-- a 32 x 32 map's palette indices (0 transparent) over 8 x 64 tiles
function M.decode(words, v)
  local idx = {}
  for ty = 0, 31 do
    for tx = 0, 31 do
      local w = words[ty * 32 + tx + 1] or 0
      local tile, hf, vf, pr = band(w, 0x3FF), band(w, 0x400) ~= 0, band(w, 0x800) ~= 0, rshift(w, 12) * 16
      local px = v[tile]
      for y = 0, 7 do
        local sy = vf and 7 - y or y
        local row = (ty * 8 + y) * 256 + tx * 8
        for x = 0, 7 do
          local c = px and px[sy * 8 + (hf and 7 - x or x) + 1] or 0
          idx[row + x] = c ~= 0 and (pr + c) or 0
        end
      end
    end
  end
  return idx
end

local function tiles(data)
  local E104 = require("src.zelda.alttp.Ending104")
  local sheets = E104.triforceSheets(data)
  if not sheets then return nil end
  local v = {}
  for slot = 0, 7 do
    local raw = data:sheet(sheets[slot + 1])
    for tt = 0, 63 do
      local px = {}
      for i = 0, 31 do
        local b = raw and raw:byte(tt * 32 + i + 1) or 0
        px[i * 2 + 1], px[i * 2 + 2] = band(b, 15), rshift(b, 4)
      end
      v[slot * 64 + tt] = px
    end
  end
  return v
end

-- the three layers as 512 x 512 images (the map in the first 256 x 256)
local function images(game)
  local data = game.data
  if data.tri112 ~= nil then return data.tri112 end
  data.tri112 = false
  local t = T(game)
  local v = t and tiles(data)
  if not v then return false end
  local E104 = require("src.zelda.alttp.Ending104")
  local pal = E104.triforcePalette(data)
  local out = { backdrop = pal[0] }
  for _, k in ipairs({ "bg1", "bg2", "bg3" }) do
    local idx = M.decode(t.maps[k], v)
    local big = {}
    for y = 0, 255 do for x = 0, 255 do big[y * 512 + x] = idx[y * 256 + x] end end
    for i = 0, 512 * 512 - 1 do if big[i] == nil then big[i] = 0 end end
    local img = love.image.newImageData(512, 512)
    require("src.zelda.alttp.View").fill(img, 512, 512, big, pal, nil)
    out[k] = love.graphics.newImage(img)
    out[k]:setFilter("nearest", "nearest")
  end
  data.tri112 = out
  return out
end

local function cam(game) return game.cam or { x = 8, y = 48 } end

-- the room under Link: the backdrop, BG2, BG3, then BG1 blended
-- (EVA * BG1 + EVB * below)
function M.draw(game)
  local t = T(game)
  local ok, v = pcall(images, game)
  if not (t and ok and v) then return false end
  local lg = love.graphics
  local c = cam(game)
  local r, g2, b = require("src.zelda.alttp.Palette").rgb(v.backdrop or 0)
  lg.setColor(r, g2, b, 1); lg.rectangle("fill", 0, 0, 240, 160); lg.setColor(1, 1, 1, 1)
  lg.draw(v.bg2, -c.x, -c.y)
  lg.draw(v.bg3, -c.x, -c.y)
  local O111 = require("src.zelda.alttp.Overlay111")
  O111.blit(v.bg1, c.x, c.y, 240, 160, { blend = true, eva = t.eva, evb = t.evb }, t.eva, t.evb, 0, 0)
  lg.setColor(1, 1, 1, 1)
  game.tri112Draws = (game.tri112Draws or 0) + 1
  return true
end

function M.install(G)
  if G.tri112Installed then return end
  G.tri112Installed = true
  local okE, E104 = pcall(require, "src.zelda.alttp.Ending104")
  if not okE then return end
  local room0 = E104.drawTriforceRoom
  E104.drawTriforceRoom = function(game, ...)
    if M.disabled or not T(game) then return room0(game, ...) end
    if M.draw(game) then return true end
    return room0(game, ...)
  end
end

return M
