-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 106: THE STAFF ROLL'S "COOL BACKGROUND".
--
-- EndSequence_32 (GBA 0x080B8A48) calls Credits_LoadCoolBackground
-- (0x080B82B4): main tile theme `movs r0, #0x21` (0x080B82C4), aux theme
-- `movs r0, #0x3b` (0x080B82CC), sprite set `movs r0, #0x2d` (0x080B82D4),
-- the area `adds r0, #0x5b` (0x080B82E8); its BG palette set is
-- kOverworldBgPalettes (`ldr r0, =0x0814C8E8` 0x080B82F6, `adds r0, #0x5b`)
-- [0x5B]; overworld_palette_aux2_bp5to7_hi = 3 (`movs r0, #3` 0x080B8306),
-- Palette_Load_OWBG2; then Overworld_LoadOverlays2 (0x08072F1C), which for
-- an ordinary area past the escape picks overlay 0x96 (`movs r4, #0x96`
-- 0x08073090) and decompresses that screen's BG map (the map table's entry
-- 0x96) into the overlay's BG. EndSequence_32 then sets that BG's scroll:
-- vertical `ldr r0, =0xFFB8` (0x080B8B8E, -0x48), horizontal
-- `movs r0, #0x90` (0x080B8B96).
--
-- The port drew the roll on black (Ending27's triangles over it). Now the
-- background is that map with those tile sheets and that palette, at that
-- scroll, under the roll's text. All the numbers above are read at import
-- (refused -- the black roll -- on a mismatch).
-- OURS (zelda3's SNES rules, the GBA's not traced): the colour fade-in
-- (the fixed colour 31 / 31 / 31 subtracted from BG2 and the backdrop, one
-- step every 16 frames, red then green then blue: Credits_FadeOutFixedCol),
-- the slow drift (+1 horizontal every 4 frames:
-- Credits_FadeColorAndBeginAnimating) without the HDMA's parallax bands.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "roll106" }

M.CODE = {
  main = 0x080B82C4, aux = 0x080B82CC, sprSet = 0x080B82D4, area = 0x080B82E8,
  palLit = 0x080B82F6, palArea = 0x080B82F8, aux2 = 0x080B8306,
  overlay = 0x08073090, vofs = 0x080B8B8E, hofs = 0x080B8B96,
}
M.BGPAL_TABLE = 0x0814C8E8      -- kOverworldBgPalettes (the literal must be this table)
M.FADE_STEP, M.DRIFT_STEP = 16, 4   -- OURS (zelda3)
M.PHASES = { brighten = true, roll = true, stop = true, disperse = true }

local function off(a) return a - 0x08000000 end
local function litOf(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u16(off(la)) + rom:u16(off(la) + 2) * 65536
end
M.litOf = litOf
-- `movs rD, #imm` -> imm (rD checked)
local function movs(rom, a, rd)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x2000 or band(rshift(h, 8), 7) ~= rd then return nil end
  return band(h, 0xFF)
end
-- `adds rD, #imm` (0x3000 | rD << 8 | imm)
local function addsImm(rom, a, rd)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x3000 or band(rshift(h, 8), 7) ~= rd then return nil end
  return band(h, 0xFF)
end
M.movs, M.addsImm = movs, addsImm

-- read at import; {} (the black roll) on any mismatch
function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {
    main = movs(rom, C.main, 0), aux = movs(rom, C.aux, 0), sprSet = movs(rom, C.sprSet, 0),
    area = addsImm(rom, C.area, 0), aux2 = movs(rom, C.aux2, 0), overlay = movs(rom, C.overlay, 4),
    hofs = movs(rom, C.hofs, 0),
  }
  local palLit = litOf(rom, C.palLit)
  local palArea = addsImm(rom, C.palArea, 0)
  local v = litOf(rom, C.vofs)
  if v then t.vofs = v >= 0x8000 and v - 0x10000 or v end
  local ok = t.main and t.aux and t.sprSet and t.area and t.aux2 and t.overlay and t.hofs and t.vofs
             and palLit == M.BGPAL_TABLE and palArea == t.area and t.overlay >= 0x80 and t.overlay < 0xA0 and true or false
  check(ok, "roll106: Credits_LoadCoolBackground's themes / area / palette, the overlay number, the roll's BG scroll")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.overlay and t
end
M.T = T

-- the eight BG sheets of the main / aux themes (Ending104.triforceSheets' rule)
function M.sheets(data, main, aux)
  local t = data.t
  local mt, at = t.mainTilesets and t.mainTilesets[main + 1], t.auxTilesets and t.auxTilesets[aux + 1]
  if not (mt and at) then return nil end
  local s = { mt[1], mt[2], mt[3] }
  for k = 1, 4 do s[3 + k] = (at[k] ~= 0xFF) and at[k] or mt[3 + k] end
  s[8] = mt[8]
  return s
end

-- the area's overworld palette with aux2 (bp5-7 high) replaced, the backdrop black (EndSequence_32)
function M.palette(data, area, aux2)
  local P = require("src.zelda.alttp.Palette")
  local pal = P.overworld(data, area)
  local t = data.t
  if t.palIndexAux12 and t.palIndexAux12[aux2 + 1] then P._rows(data, t.palIndexAux12[aux2 + 1] + 0xE00, 3, 0x58, pal) end
  pal[0] = 0
  return pal
end

local function image(game)
  local data = game.data
  if data.roll106 ~= nil then return data.roll106 end
  data.roll106 = false
  local t = T(game)
  local sheets = t and M.sheets(data, t.main, t.aux)
  if not sheets then return false end
  local O = require("src.zelda.alttp.Overworld")
  local View = require("src.zelda.alttp.View")
  local v = {}
  for slot = 0, 7 do
    local raw = data:sheet(sheets[slot + 1])
    for tt = 0, 63 do
      local px = {}
      for i = 0, 31 do
        local b = raw:byte(tt * 32 + i + 1) or 0
        px[i * 2 + 1], px[i * 2 + 2] = band(b, 15), rshift(b, 4)
      end
      v[slot * 64 + tt] = px
    end
  end
  local fake = setmetatable({ data = data, vramFor = function() return v end }, { __index = O })
  local pal = M.palette(data, t.area, t.aux2)
  local img = love.image.newImageData(512, 512)
  View.fill(img, 512, 512, O.decodeLayer(fake, t.overlay, "bg2"), pal, pal[0])
  local im = love.graphics.newImage(img)
  im:setFilter("nearest", "nearest")
  im:setWrap("repeat", "repeat")
  data.roll106 = { image = im, quad = love.graphics.newQuad(0, 0, 240, 160, 512, 512) }
  return data.roll106
end

-- the fixed colour subtracted after t frames of the roll (r, g, b in 0..31)
function M.fade(t)
  local s = math.floor((t or 0) / M.FADE_STEP)
  local r = math.max(0, 31 - s)
  local g = math.max(0, 31 - math.max(0, s - 31))
  local b = math.max(0, 31 - math.max(0, s - 62))
  return r, g, b
end
-- the scroll after t frames: base + the drift
function M.scroll(tb, t)
  return (tb.hofs or 0) + math.floor((t or 0) / M.DRIFT_STEP), tb.vofs or 0
end

function M.draw(game, e)
  local tb = T(game)
  if not tb then return false end
  local ok, v = pcall(image, game)
  if not ok and not M.err then M.err = tostring(v); print("roll106: the staff roll's background: " .. M.err) end
  if not (ok and v) then return false end
  local lg = love.graphics
  local sx, sy = M.scroll(tb, e.r106t)
  v.quad:setViewport(sx % 512, sy % 512, 240, 160, 512, 512)
  lg.setColor(1, 1, 1, 1)
  lg.draw(v.image, v.quad, 0, 0)
  local r, g, b = M.fade(e.r106t)
  if r + g + b > 0 then
    local bm, am = lg.getBlendMode()
    lg.setBlendMode("subtract")
    lg.setColor(r / 31, g / 31, b / 31, 1)
    lg.rectangle("fill", 0, 0, 240, 160)
    lg.setBlendMode(bm, am)
    lg.setColor(1, 1, 1, 1)
  end
  game.roll106Draws = (game.roll106Draws or 0) + 1
  return true
end

function M.install(G)
  if G.roll106Installed then return end
  G.roll106Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local up0 = E.endingUpdate
  if up0 then
    function E.endingUpdate(game, ...)
      local r = up0(game, ...)
      local e = game.ending27
      if e and M.PHASES[e.phase or ""] then e.r106t = (e.r106t or 0) + 1 end
      return r
    end
  end
  local dr0 = E.endingDraw
  if dr0 then
    function E.endingDraw(game, ...)
      local e = game.ending27
      if M.disabled or game.headless or not (love and love.graphics) or not e
         or not M.PHASES[e.phase or ""] or not T(game) then
        return dr0(game, ...)
      end
      local lg = love.graphics
      lg.clear(0, 0, 0, 1)
      if not M.draw(game, e) then return dr0(game, ...) end
      local saved = lg.clear
      lg.clear = function() end
      local ok, err = pcall(dr0, game, ...)
      lg.clear = saved
      if not ok then error(err) end
    end
  end
end

return M
