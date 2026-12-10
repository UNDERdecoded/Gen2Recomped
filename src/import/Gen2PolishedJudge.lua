-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S EV / IV JUDGE (round 111), read off the cartridge at import
-- as field.polished.judge111 (Gen2PolishedObjects.extenders, so only for
-- version 'polishedcrystal').  src/script/Gen2PolishedJudge.lua runs
-- JudgeMachine's dialogue on it and src/ui/Gen2JudgeScreen.lua draws
-- JudgeSystem's screen.
--
--   texts      JudgeMachine's lines (NewsMachine*Text)
--   onEvent    the flag JudgeMachine tests before anything else (`ld hl,
--              <byte> / bit b, [hl]`): { event = n } in wEventFlags, or
--              { engine = n } for the EngineFlags row naming that bit
--   gfx        JudgeSystemGFX, decompressed, as a 10-tile-wide 2bpp sheet
--   headings   JudgeSystem.EVHeading / .IVHeading; labels its six stat names
--   dexGlyphs  the two font codes JudgeSystem writes before the dex number
--   pals       EVChartPals / IVChartPals (six BG palettes each) and the
--              gender mark's (GenderAndExpBarPals), as 0..255 colours
--   chart      OutlineRadarChart's geometry: the vertex constants (checked
--              against the instructions that hold them), the two diagonal
--              axis Y tables the vertices are read off, and the four tables
--              the fill runs to (_FillRadarVertical / _FillRadarHorizontal)
local M = {}

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

-- the bytes at sym+offset match `want` (false = any); answers the wildcards
local function match(x, sym, offset, want)
  if not sym then return nil end
  local got = {}
  for i, w in ipairs(want) do
    local b = byteAt(x, sym.bank, sym.address + offset + i - 1)
    if b == nil then return nil end
    if w == false then got[#got + 1] = b elseif b ~= w then return nil end
  end
  return got
end

local function glyphs(x, bank, at, len, charmap)
  local bytes = {}
  for i = 0, len - 1 do
    local b = byteAt(x, bank, at + i)
    if b == nil or b == 0x53 or b == 0x50 then break end
    bytes[#bytes + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes, charmap)
  return ok and type(s) == "string" and s or nil
end

local function tableBetween(x, from, to, max)
  local a, b = x:symbol(from), x:symbol(to)
  if not (a and b) or a.bank ~= b.bank then return nil end
  local n = b.address - a.address
  if n < 1 or n > (max or 256) then return nil end
  local ok, list = pcall(function() return x.rom:bytes(a.bank, a.address, n) end)
  if not (ok and type(list) == "table") then return nil end
  local out = {}
  for i = 1, #list do out[i - 1] = list[i] end   -- indexed by coordinate
  return out
end

local function texts(x, charmap)
  local out = {}
  for key, label in pairs({ off = "NewsMachineOffText", intro = "NewsMachineIntroText",
                            which = "NewsMachineWhichMonText", prep = "NewsMachinePrepText",
                            again = "NewsMachineContinueText", cancel = "NewsMachineCancelText",
                            egg = "NewsMachineEggText" }) do
    local s = x:symbol(label)
    if not s then return nil end
    local ok, t = pcall(x.decodeGen2TextAt, x, s.bank, s.address, charmap, true)
    if not (ok and type(t) == "string" and t ~= "") then return nil end
    out[key] = t
  end
  return out
end

-- JudgeMachine: `ld hl, wEventFlags + n / bit b, [hl] / ld hl, OffText / jr z`
local function onEvent(x)
  local s, base = x:symbol("JudgeMachine"), x:symbol("wEventFlags")
  local got = match(x, s, 0, { 0x21, false, false, 0xCB, false })
  if not (got and base) then return nil end
  local address = got[1] + got[2] * 256
  local op = got[3]
  if op < 0x46 or op > 0x7E or op % 8 ~= 6 then return nil end
  local bit = math.floor((op - 0x46) / 8)
  if address >= base.address and address < base.address + 0x100 then
    return { event = (address - base.address) * 8 + bit }
  end
  -- ...or a byte EngineFlags names: the engine flag is that row
  for _, row in ipairs(x:gen2EngineFlags() or {}) do
    if row.address == address and row.bit == bit then return { engine = row.row } end
  end
  return nil
end

local function gfx(x)
  local raw = x:gen2Lz("JudgeSystemGFX")
  if not (raw and #raw >= 16) then return nil end
  local tiles = math.floor(#raw / 16)
  local rows = math.ceil(tiles / 10)
  local padded = {}
  for i = 1, rows * 10 * 16 do padded[i] = raw[i] or 0 end
  local ImageWriter = require("src.import.ImageWriter")
  local file = "ui/polished_judge.png"
  local ok = pcall(function()
    x:saveImage(ImageWriter.decode2bpp(padded, 80, rows * 8, false), file)
  end)
  return ok and { path = "assets/generated/" .. file, tiles = tiles } or nil
end

-- OutlineRadarChart:
--   ldh a, [hChartHP] / ld b, a / ld d, CX / ld c, RY / call CalcBTimesCOver256
--   cpl / add CY ...
--   ldh a, [hChartAtk] / ld b, a / ld c, RX / call .. / add CX2 / ld d, a / add lo / ld c, a / adc hi
local function chart(x)
  local s = x:symbol("OutlineRadarChart")
  local fwd, back = x:symbol("ForwardSlashAxisYCoords"), x:symbol("BackslashAxisYCoords")
  local hp = match(x, s, 0, { 0xF0, false, 0x47, 0x16, false, 0x0E, false, 0xCD, false, false, 0x2F, 0xC6, false })
  local atk = match(x, s, 0x10, { 0xF0, false, 0x47, 0x0E, false, 0xCD, false, false, 0xC6, false, 0x57, 0xC6, false, 0x4F, 0xCE, false })
  if not (hp and atk and fwd and back) then return nil end
  if atk[6] + atk[7] * 256 ~= fwd.address then return nil end
  local h = x:symbol("_FillRadarHorizontal")
  local hoff = match(x, h, 0, { 0xC5, 0x79, 0xD6, false })
  if not hoff then return nil end
  local out = {
    cx = hp[2], ry = hp[3], cy = hp[6], rx = atk[2], cx2 = atk[5], fillXBase = hoff[1],
    forward = tableBetween(x, "ForwardSlashAxisYCoords", "BackslashAxisYCoords"),
    backslash = tableBetween(x, "BackslashAxisYCoords", "UpperSlashAxesYCoords"),
    upper = tableBetween(x, "UpperSlashAxesYCoords", "LowerSlashAxesYCoords"),
    lower = tableBetween(x, "LowerSlashAxesYCoords", "LeftSlashAxesXCoords"),
    left = tableBetween(x, "LeftSlashAxesXCoords", "RightSlashAxesXCoords"),
    right = tableBetween(x, "RightSlashAxesXCoords", "JudgeSystemGFX"),
  }
  for _, k in ipairs({ "forward", "backslash", "upper", "lower", "left", "right" }) do
    if not out[k] then return nil end
  end
  return out
end

-- 0..255 colours, rounded as CardFlip's palettes are
local function rounded(list)
  for _, pal in ipairs(list or {}) do
    for _, color in ipairs(pal) do
      for ch = 1, 3 do color[ch] = math.floor(color[ch] * 255 + 0.5) end
    end
  end
  return list
end

local function pals(x)
  local ev, iv = x:gen2Palettes("EVChartPals", 6), x:gen2Palettes("IVChartPals", 6)
  if not (ev and iv) then return nil end
  local out = { ev = rounded(ev), iv = rounded(iv) }
  -- LoadPalette_White_Col1_Col2_Black: two colours between white and black
  local two = x:gen2Palettes("GenderAndExpBarPals", 1)
  if two and two[1] then
    out.gender = rounded({ { { 1, 1, 1 }, two[1][1], two[1][2], { 0, 0, 0 } } })[1]
  end
  return out
end

function M.extend(x)
  local charmap
  pcall(function() charmap = x:readSourceTable("charmap") end)
  local out = {}
  local ok, v = pcall(texts, x, charmap)
  if not (ok and v) then return nil end
  out.texts = v
  ok, v = pcall(onEvent, x)
  if ok and v then out.onEvent = v end
  ok, v = pcall(chart, x)
  if not (ok and v) then return nil end
  out.chart = v
  ok, v = pcall(pals, x)
  if not (ok and v) then return nil end
  out.pals = v
  ok, v = pcall(gfx, x)
  if not (ok and v) then return nil end
  out.gfx = v
  local js = x:symbol("JudgeSystem.EVHeading")
  local is = x:symbol("JudgeSystem.IVHeading")
  if js and is then
    out.headings = { ev = glyphs(x, js.bank, js.address, 16, charmap),
                     iv = glyphs(x, is.bank, is.address, 16, charmap) }
  end
  out.labels = {}
  for i, k in ipairs({ "HP", "Atk", "Def", "Spe", "SAt", "SDf" }) do
    local s = x:symbol("JudgeSystem." .. k)
    out.labels[i] = s and glyphs(x, s.bank, s.address, 8, charmap) or nil
  end
  -- `ld hl, <dex no.> / ld a, g1 / ld [hl+], a / ld a, g2 / ld [hl+], a / ld bc, $8203 / call PrintNum`
  local sys = x:symbol("JudgeSystem")
  if sys then
    for i = 0, 0x140 do
      local g = match(x, sys, i, { 0x3E, false, 0x22, 0x3E, false, 0x22, 0x01, 0x03, 0x82 })
      if g then out.dexGlyphs = { g[1], g[2] } break end
    end
  end
  return out
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    return "judge111", M.extend(x)
  end
end

return M
