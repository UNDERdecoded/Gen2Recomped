-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 104: THE ENDING DRAWN FROM THE CARTRIDGE (Module19 / Module1A).
--
-- Ending27.lua runs the ending's timing (the Triforce room's walk, the 16
-- credit scenes, the staff roll, THE END) but drew it with its own stand-ins:
-- a black Triforce room, the scenes at their target scroll without the pan,
-- black dungeon scenes, and every text in the message font. This module
-- keeps Ending27's timing and draws the pictures the GBA draws (traced in
-- the scratch Thumb interpreter, kit r104/py104):
--
--   * THE ENDING FONT. EndSequence_32 (0x080B8A48) calls 0x081293B0
--     (TransferFontToVRAM), which switches on the language byte (+0x98E,
--     table 0x08129420); English (cases 1 / 2, the same case the scene
--     texts' pointer table 0x080BB1A0 uses for 0x081965D4) is 0x081294F4:
--     ldr r0 = the 128-tile sheet -> 0x06004000 (0x400 words), ldr r0 = the
--     64-tile sheet -> 0x06005000 (0x200 words). The credits' map words are
--     GBA BG words (tile = w & 0x3FF from 0x06004000, h / v flip 0x400 /
--     0x800, palette w >> 12): capitals are tiles 0x01.. over 0x11.., the
--     letters 0x87.. over 0x97.. are the section headers.
--   * ITS COLOURS. Palette_Load_HUD (0x08130384, hud_palette 1): ldr r7 = the
--     HUD block (128 colours) -> BG rows 8..15 (0x02000900) through the
--     brightness filter 0x08133468 (identity at full brightness).
--   * THE SCENES' PANS. Credits_LoadScene_Overworld: the exit-table entry of
--     kEnding_Tab1[k] (rooms 0x1000.. in the GBA's exit table) gives the
--     start scroll (exits.scrollY / scrollX); Credits_ScrollScene_*: from
--     R16 >= 0x40, every 2nd frame, scroll += kEnding1_Yvel / Xvel while
--     not at kEnding1_TargetScrollY / X (Ending27's GBA tables). Dungeon
--     scenes (kEndSequence_Funcs' loader 0x080BDC09: the sanctuary,
--     entrances 0x5D / 0x87): Dungeon_LoadEntrance -- the room by its
--     entrance, the scroll from the entrance record (+0x14 / +0x12).
--     Scene 6 (0x1010) is special screen 0x81 (Zora's waterfall).
--   * THE TRIFORCE ROOM. Module19 (dungeon_room_index 0x189): the special
--     area of the exit table's 0x189 (screen 0x88, kSpExit_Top 0x200),
--     Link at the area's (120, 236) walking up.
--   * THE END. Credits_HangForever: the 4 OAM entries at 0x17099C (Ending27's
--     theEnd: 16 x 16, SNES-style char / flags, name table bit 1) with the
--     credits' sprite set (Credits_LoadCoolBackground: sprite_graphics_index
--     45, sprite palettes 0x13).
--
-- OURS / NOT PORTED: the scenes' people / animals (Credits_PrepAndLoadSprites,
-- Credits_SpriteDraw_*); the BG1 overlays (mist, the waterfall's front);
-- scene 15 (kEnding_Tab1 0x101A is not in the exit table: drawn from the
-- grove's exit 0x180); the Triforce room's tile set / palette overrides
-- (themes 36 / 81, OW palette 14: the special area's own are used), the
-- polyhedral Triforce (Ending27's drawn triangles), the mosaic; the staff
-- roll's "cool background" (BG2 overlay of 0x5B, HDMA wave) and its three
-- triangles (Ending27's); the death counts of the quest history; the text
-- rows' BG offset (Ending27's map row - 5). Ending27 stays the fallback.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "ending104" }

M.CODE = {
  caseTab = 0x08129420,   -- TransferFontToVRAM's language switch
  english = 0x081294F4,   -- its English case
  litA = 0x081294F4, sizeA = { 0x081294F8, 0x2280, 0x081294FA, 0x00D2 },   -- movs r2, #0x80; lsls r2, #3
  litB = 0x08129500, sizeB = { 0x08129528, 0x2280, 0x0812952A, 0x0092 },   -- movs r2, #0x80; lsls r2, #2
  palLit = 0x0813039E,    -- Palette_Load_HUD: ldr r7, =the HUD colours
  palDst = { 0x081303C4, 0x4E00 },   -- ldr r6, =0x02000900 (BG row 8)
  sceneCase = 0x080BB1A0, -- Credits_AddEndingSequenceText's language switch
}
M.TRIFORCE_ROOM, M.TRIFORCE_SCREEN = 0x189, 0x88
M.THE_END_SET, M.THE_END_PAL = 45, 0x13   -- Credits_LoadCoolBackground: sprite set 45, Overworld_LoadPalettes(.., 0x13)

local function off(a) return a - 0x08000000 end
local function litOf(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u16(off(la)) + rom:u16(off(la) + 2) * 65536
end
M.litOf = litOf

local HEX = "0123456789abcdef"
local function hexOf(rom, o, n)
  local t = {}
  for i = 0, n - 1 do
    local b = rom:u8(o + i)
    t[#t + 1] = HEX:sub(rshift(b, 4) + 1, rshift(b, 4) + 1) .. HEX:sub(band(b, 15) + 1, band(b, 15) + 1)
  end
  return table.concat(t)
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local ok = true
  local function need(c, msg) if not c then ok = false end check(c, msg) end
  need(rom:u32(off(C.caseTab) + 4) == C.english and rom:u32(off(C.caseTab) + 8) == C.english,
       "TransferFontToVRAM: the English case")
  local a, b = litOf(rom, C.litA), litOf(rom, C.litB)
  need(a and b and a >= 0x08000000 and b >= 0x08000000, "the ending font's literals")
  need(rom:u16(off(C.sizeA[1])) == C.sizeA[2] and rom:u16(off(C.sizeA[3])) == C.sizeA[4]
       and rom:u16(off(C.sizeB[1])) == C.sizeB[2] and rom:u16(off(C.sizeB[3])) == C.sizeB[4], "the ending font's sizes")
  local p = litOf(rom, C.palLit)
  need(p and litOf(rom, C.palDst[1]) == 0x02000900, "Palette_Load_HUD's colours (BG rows 8..15)")
  if not ok then return {} end
  local t = { font = hexOf(rom, off(a), 0x1000) .. hexOf(rom, off(b), 0x800), pal = rom:bytesU16(off(p), 128),
              credits = {}, scenes = {} }
  -- the staff roll's lines and the scene texts as map words (Ending27's tables, kept raw)
  local E = require("src.zelda.alttp.Ending27").OFF
  local sceneTab = litOf(rom, rom:u32(off(C.sceneCase) + 4) - 0) or 0
  need(sceneTab == 0x08000000 + E.sceneText, "the scene texts' English table")
  local n = rom:u32(E.creditCount)
  t.creditCount = n
  for i = 0, math.min(n, 511) - 1 do
    local q = rom:ptr(E.creditLines + i * 4)
    if q and rom:u16(q) ~= 0xFFFF then
      local m = rshift(rom:u16(q + 2) + 1, 1)
      t.credits[i] = { col = rom:u16(q), w = rom:bytesU16(q + 4, m) }
    end
  end
  for k = 0, 15 do
    local q = rom:ptr(E.sceneText + k * 4)
    local list = {}
    for _ = 1, 16 do
      if not q or rom:u16(q) == 0xFFFF then break end
      local pos, m = rom:u16(q), rshift(rom:u16(q + 2) + 1, 1)
      list[#list + 1] = { row = band(rshift(pos, 5), 31), col = band(pos, 31), w = rom:bytesU16(q + 4, m) }
      q = q + 4 + m * 2
    end
    t.scenes[k] = list
  end
  need(t.credits[0] and #t.scenes[0] >= 2 and #t.scenes[15] >= 2, "the credits' map words")
  -- the dungeon scenes' start scroll: the entrance record's scroll X / Y (+0x12 / +0x14)
  t.entScroll = {}
  local RM = R or require("src.zelda.alttp.RomMap")
  for k = 0, 15 do
    local v = rom:u16(E.endTab1 + k * 2)
    if v < 0x1000 and v < 0x100 then
      local o = RM.entrances + v * RM.entranceLen
      t.entScroll[v] = { rom:u16(o + 0x12), rom:u16(o + 0x14) }
    end
  end
  need(t.entScroll[2] and t.entScroll[2][1] > 0, "the sanctuary scene's entrance scroll")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data.t and game.data.t[M.NAME]
  return t and t.font and t
end
M.T = T

-- ------------------------------------------------------------ the ending font
local function fontBytes(t)
  if t._bytes then return t._bytes end
  local b = {}
  local s = t.font
  for i = 1, #s, 2 do b[#b + 1] = tonumber(s:sub(i, i + 1), 16) end
  t._bytes = b
  return b
end
local function colour(c) return band(c, 31) / 31, band(rshift(c, 5), 31) / 31, band(rshift(c, 10), 31) / 31 end

-- one row of map words (GBA BG words) -> an Image 8 * #words x 8 (cached by key)
local rowCache = setmetatable({}, { __mode = "v" })
function M.rowImage(t, key, words)
  local im = rowCache[key]
  if im then return im end
  if not (love and love.image) then return nil end
  local fb = fontBytes(t)
  local w = #words
  local img = love.image.newImageData(math.max(8, w * 8), 8)
  for k = 1, w do
    local v = words[k]
    if v ~= 0 then
      local tile, hf, vf, pr = band(v, 0x3FF), band(v, 0x400) ~= 0, band(v, 0x800) ~= 0, rshift(v, 12)
      if tile < 0xC0 and pr >= 8 then
        local base = tile * 32
        for y = 0, 7 do
          for x = 0, 7 do
            local byte = fb[base + y * 4 + rshift(x, 1) + 1] or 0
            local c = (band(x, 1) == 1) and rshift(byte, 4) or band(byte, 15)
            if c ~= 0 then
              local r, g, bb = colour(t.pal[(pr - 8) * 16 + c + 1] or 0x7FFF)
              img:setPixel((k - 1) * 8 + (hf and 7 - x or x), vf and 7 - y or y, r, g, bb, 1)
            end
          end
        end
      end
    end
  end
  im = love.graphics.newImage(img)
  im:setFilter("nearest", "nearest")
  rowCache[key] = im
  return im
end

-- ------------------------------------------------------------ the scenes' scroll
local function E27() return require("src.zelda.alttp.Ending27") end
local function E27T(game) local d = game.data.t and game.data.t.d26 return d and d[E27().NAME] end

local function exitOf(game, room)
  local ex = game.data.roomIdx and game.data.roomIdx.exits
  if not ex then return nil end
  for k = #ex.rooms, 1, -1 do
    if ex.rooms[k] == room then return { screen = ex.screens[k], sx = ex.scrollX[k], sy = ex.scrollY[k] } end
  end
end
M.exitOf = exitOf

-- the start scroll of scene k: { kind, sx, sy, screen / entrance }
function M.sceneStart(game, k)
  local tb = E27T(game)
  if not tb then return nil end
  local room = tb.endTab1[k + 1]
  if tb.sceneKind[k] == "dungeon" then
    local ent = room
    local rec = game.data.roomIdx and game.data.roomIdx.entrances and game.data.roomIdx.entrances[ent + 1]
    if not rec then return nil end
    local t = T(game)
    local sc = t and t.entScroll and t.entScroll[ent]
    return { kind = "dungeon", entrance = ent, room = rec.room, sx = sc and sc[1] or rec.x - 112, sy = sc and sc[2] or rec.y - 72 }
  end
  local e = exitOf(game, room) or (k == 15 and exitOf(game, 0x180)) or nil
  if not e then return nil end
  return { kind = "ow", screen = e.screen, sx = e.sx, sy = e.sy, guessed = (k == 15 and room ~= 0x180) or nil }
end

-- Credits_ScrollScene_*: from R16 >= 0x40, every 2nd frame, toward the target
function M.scrollStep(game, e)
  local tb = E27T(game)
  local s = e.s104
  if not (tb and s) then return end
  local k = e.scene
  local R = e.R or 0
  if R >= 0x40 and band(R, 1) == 0 then
    if s.sy ~= tb.endTargetY[k + 1] then s.sy = s.sy + tb.endYvel[k + 1] end
    if s.sx ~= tb.endTargetX[k + 1] then s.sx = s.sx + tb.endXvel[k + 1] end
  end
end

local function roomImages(game, s)
  if s.images then return s.images end
  local I = require("src.zelda.alttp.Interior")
  local View = require("src.zelda.alttp.View")
  local ok, inside = pcall(I.new, game.data, s.entrance, game.roomMemory)
  if not ok or not inside then s.images = false return false end
  local pal = inside:palette()
  local out = { backdrop = pal[0] }
  for _, layer in ipairs(inside.bg3 and { "bg3", "bg2", "bg1" } or { "bg2", "bg1" }) do
    local img = love.image.newImageData(512, 512)
    View.fill(img, 512, 512, inside:decodeLayer(layer), pal, nil)
    out[layer] = love.graphics.newImage(img)
    out[layer]:setFilter("nearest", "nearest")
  end
  s.images = out
  return out
end

function M.drawScene(game, e)
  local s = e.s104
  if not s then return false end
  local lg = love.graphics
  if s.kind == "ow" then
    if not game.view then return false end
    local ox, oy = 0, 0
    local sx0, sy0 = s.screen % 8, math.floor(s.screen / 8) % 8
    local base = s.screen - (s.screen % 64)      -- the grid of that world (0x00, 0x40, 0x80)
    if s.screen >= 0x80 then ox, oy = 0, 0 end
    for sy = math.floor(s.sy / 512), math.floor((s.sy + 159) / 512) do
      for sx = math.floor(s.sx / 512), math.floor((s.sx + 239) / 512) do
        if sx >= 0 and sx < 8 and sy >= 0 and sy < 8 then
          local scr = base + sy * 8 + sx
          local ok, v = pcall(game.view.screen, game.view, scr)
          if ok and v then
            lg.draw(v.bg2, sx * 512 - s.sx + ox, sy * 512 - s.sy + oy)
            lg.draw(v.bg1, sx * 512 - s.sx + ox, sy * 512 - s.sy + oy)
          end
        end
      end
    end
    return true
  elseif s.kind == "dungeon" then
    local im = roomImages(game, s)
    if not im then return false end
    local rx, ry = (s.room % 16) * 512, math.floor(s.room / 16) * 512
    if im.backdrop then
      local r, g, b = colour(im.backdrop)
      lg.setColor(r, g, b, 1); lg.rectangle("fill", 0, 0, 240, 160); lg.setColor(1, 1, 1, 1)
    end
    for _, layer in ipairs({ "bg3", "bg2", "bg1" }) do
      if im[layer] then lg.draw(im[layer], rx - s.sx, ry - s.sy) end
    end
    return true
  end
  return false
end

-- ------------------------------------------------------------ texts
function M.drawSceneText(game, k)
  local t = T(game)
  if not t then return false end
  for i, l in ipairs(t.scenes[k] or {}) do
    local im = M.rowImage(t, "s" .. k .. "_" .. i, l.w)
    if im then love.graphics.draw(im, l.col * 8, (l.row - 5) * 8) end
  end
  return true
end

function M.drawRoll(game, e)
  local t = T(game)
  if not t then return false end
  local first = math.floor((e.scroll or 0) / 8) - 21
  for i = math.max(0, first), math.min((t.creditCount or 0) - 1, first + 22) do
    local l = t.credits[i]
    if l then
      local im = M.rowImage(t, "c" .. i, l.w)
      if im then love.graphics.draw(im, l.col * 8, i * 8 - (e.scroll or 0) + 160) end
    end
  end
  return true
end

-- THE END: Credits_HangForever's four 16 x 16 OAMs from the credits' sprite set
function M.drawTheEnd(game)
  local tb = E27T(game)
  if not (tb and tb.theEnd and game.data.spr) then return false end
  local S = require("src.zelda.alttp.Sprites")
  M._spr = M._spr or S.new(game.data)
  local ok = pcall(M._spr.setOverworld, M._spr, false, M.THE_END_SET, M.THE_END_PAL)
  if not ok then return false end
  for _, o in ipairs(tb.theEnd) do pcall(M._spr.oam, M._spr, o.x, o.y, o.char, o.flags, 2) end
  return true
end

-- the Triforce room: special screen 0x88 with Module19's own graphics --
-- InitializeTilesets(main 36, aux 81), Overworld_LoadAreaPalettesEx(4),
-- Overworld_LoadPalettes(14, 0) -- under Ending27's camera
M.TF_MAIN, M.TF_AUX, M.TF_MODE, M.TF_BGSET = 36, 81, 4, 14
function M.triforcePalette(data)
  local P = require("src.zelda.alttp.Palette")
  local t = data.t
  local info = t.owBgPalInfo[M.TF_BGSET + 1] or {}
  local aux1, aux2, aux3 = 3, 3, 0
  if info[1] and info[1] ~= 0xFF then aux1 = info[1] end
  if info[2] and info[2] ~= 0xFF then aux2 = info[2] end
  if info[3] and info[3] ~= 0xFF then aux3 = info[3] end
  local pal = {}
  for i = 0, 255 do pal[i] = 0 end
  P._rows(data, t.palIndexMain[M.TF_MODE + 1] + 0xD00, 5, 0x20, pal)
  P._rows(data, t.palIndexAux12[aux1 + 1] + 0xE00, 3, 0x28, pal)
  P._rows(data, t.palIndexAux12[aux2 + 1] + 0xE00, 3, 0x58, pal)
  local r3 = t.palIndexAux3[aux3 + 1] + 0xC00
  for i = 0, 7 do pal[0x70 + i] = data:blobColor(r3 + i) end
  return pal
end
function M.triforceSheets(data)
  local t = data.t
  local mt, at = t.mainTilesets[M.TF_MAIN + 1], t.auxTilesets[M.TF_AUX + 1]
  if not (mt and at) then return nil end
  local s = { mt[1], mt[2], mt[3] }
  for k = 1, 4 do s[3 + k] = (at[k] ~= 0xFF) and at[k] or mt[3 + k] end
  s[8] = mt[8]
  return s
end
local function triforceImages(game)
  local data = game.data
  if data.tf104 ~= nil then return data.tf104 end
  data.tf104 = false
  local e = exitOf(game, M.TRIFORCE_ROOM)
  local sheets = M.triforceSheets(data)
  if not (e and sheets) then return false end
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
  local pal = M.triforcePalette(data)
  local out = {}
  for _, layer in ipairs({ "bg2", "bg1" }) do
    local img = love.image.newImageData(512, 512)
    View.fill(img, 512, 512, O.decodeLayer(fake, e.screen, layer), pal, layer == "bg2" and pal[0] or nil)
    out[layer] = love.graphics.newImage(img)
    out[layer]:setFilter("nearest", "nearest")
  end
  data.tf104 = out
  return out
end
function M.drawTriforceRoom(game)
  local ok, v = pcall(triforceImages, game)
  if not ok and not M.tfErr then M.tfErr = tostring(v); print("ending104: the Triforce room's picture: " .. M.tfErr) end
  if not (ok and v) then return false end
  local cam = game.cam or { x = 0, y = 96 }
  love.graphics.draw(v.bg2, -cam.x, -cam.y)
  -- Module19: CGWSEL 2 / CGADSUB 0x32 -- the subscreen (BG1, the light) is added to BG2 / OBJ / the backdrop
  local bm, am = love.graphics.getBlendMode()
  love.graphics.setBlendMode("add")
  love.graphics.draw(v.bg1, -cam.x, -cam.y)
  love.graphics.setBlendMode(bm, am)
  return true
end

-- ------------------------------------------------------------ install
function M.install(G)
  if G.ending104Installed then return end
  G.ending104Installed = true
  local E = E27()
  local up0 = E.endingUpdate
  function E.endingUpdate(game, ...)
    local r = up0(game, ...)
    local e = game.ending27
    if e and not M.disabled and T(game) then
      if e.phase == "scene" then
        if e.s104k ~= e.scene then
          e.s104k = e.scene
          e.s104 = M.sceneStart(game, e.scene)
          game.ending104Scenes = (game.ending104Scenes or 0) + 1
        end
        M.scrollStep(game, e)
      else
        e.s104, e.s104k = nil, nil
      end
    end
    return r
  end
  local dr0 = E.endingDraw
  function E.endingDraw(game, ...)
    local e = game.ending27
    if M.disabled or game.headless or not (love and love.graphics) or not T(game) or not e then return dr0(game, ...) end
    local lg = love.graphics
    local ph = e.phase
    if ph == "fadeout" then return dr0(game, ...) end
    if e.scene == nil and ph ~= "brighten" and ph ~= "roll" and ph ~= "stop" and ph ~= "disperse" and ph ~= "theend" and ph ~= "hang" then
      -- the Triforce room: the special area's picture, then Ending27's Triforce / Link / text
      lg.clear(0, 0, 0, 1)
      if not M.drawTriforceRoom(game) then return dr0(game, ...) end
      local saved = lg.clear
      lg.clear = function() end
      local ok, err = pcall(dr0, game, ...)
      lg.clear = saved
      if not ok then error(err) end
      return
    end
    if ph == "scene" then
      lg.clear(0, 0, 0, 1)
      M.drawScene(game, e)
      M.drawSceneText(game, e.scene)
    else
      lg.clear(0, 0, 0, 1)
      if ph ~= "theend" and ph ~= "hang" then
        -- Ending27's drawn triangles (r107: Poly107's polyhedral triangles when imported)
        local E = E27()
        if not (E.polyDraw and E.polyDraw(game, "roll")) then
          local cx, cy, sz = 120, 50, 30
          local h = sz * 0.866
          lg.setColor(1, 0.85, 0.2, 0.8)
          lg.polygon("fill", cx, cy, cx + sz / 2, cy + h, cx - sz / 2, cy + h)
          lg.polygon("fill", cx - sz / 2, cy + h, cx, cy + 2 * h, cx - sz, cy + 2 * h)
          lg.polygon("fill", cx + sz / 2, cy + h, cx + sz, cy + 2 * h, cx, cy + 2 * h)
        end
        lg.setColor(1, 1, 1, 1)
        M.drawRoll(game, e)
      elseif not M.drawTheEnd(game) then return dr0(game, ...) end
    end
    if (e.bright or 1) < 1 then
      lg.setColor(0, 0, 0, 1 - e.bright)
      lg.rectangle("fill", 0, 0, 240, 160)
    end
    if e.white then
      lg.setColor(1, 1, 1, e.white)
      lg.rectangle("fill", 0, 0, 240, 160)
    end
    lg.setColor(1, 1, 1, 1)
    if game.textBox and game.drawText then game:drawText() end
  end
end

return M
