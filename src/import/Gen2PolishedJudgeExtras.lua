-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE JUDGE SCREEN'S EXTRAS (round 112), read off the cartridge at import as
-- field.polished.judge112 (Gen2PolishedObjects.extenders: Polished only).
--
--   marks      RenderEVChart / RenderIVChart's sprites: SparkleMaxStat puts
--              `ld a, n` (the max-stat sparkle) at a stat whose chart value
--              is $ff, SparkleMaxStatOrShowBottleCap the next anim (the
--              bottle cap) at a hyper-trained one.  Per stat the struct's
--              `ld de, yx`; per anim its OAM row (SpriteAnimSeqData ->
--              SpriteAnimFrameData -> SpriteAnimOAMData); the two tiles
--              JudgeSystem copies to vTiles0 (`ld hl, vTiles2 + n / ld de,
--              vTiles0 / ld bc, len`); the orbit AnimSeq_MaxStatSparkle
--              draws (Sine / Cosine amplitudes); the palettes
--              _CGB_JudgeSystem.SparkleAndBottleCapPalette loads
--   colorVary  VaryColorsByDVs: the wInitialOptions bit that turns it on,
--              and Smeargle's DV-picked colour tables
local M = {}

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

local function wordAt(x, bank, address)
  local lo, hi = byteAt(x, bank, address), byteAt(x, bank, address + 1)
  return lo and hi and lo + hi * 256 or nil
end

local function match(x, bank, address, want)
  local got = {}
  for i, w in ipairs(want) do
    local b = byteAt(x, bank, address + i - 1)
    if b == nil then return nil end
    if w == false then got[#got + 1] = b elseif b ~= w then return nil end
  end
  return got
end

local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

local function signed(b) return b >= 128 and b - 256 or b end

-- the OAM row anim `id` starts on
local function oamOf(x, id)
  local seq, fr, oam = x:symbol("SpriteAnimSeqData"), x:symbol("SpriteAnimFrameData"), x:symbol("SpriteAnimOAMData")
  if not (seq and fr and oam) then return nil end
  local frameset = byteAt(x, seq.bank, seq.address + id * 3)
  local fp = frameset and wordAt(x, fr.bank, fr.address + frameset * 2)
  local oamId = fp and byteAt(x, fr.bank, fp)
  if not oamId then return nil end
  local base = byteAt(x, oam.bank, oam.address + oamId * 3)
  local p = wordAt(x, oam.bank, oam.address + oamId * 3 + 1)
  local count = p and byteAt(x, oam.bank, p)
  if count ~= 1 then return nil end
  local y, xx, tile, attr = byteAt(x, oam.bank, p + 1), byteAt(x, oam.bank, p + 2),
                            byteAt(x, oam.bank, p + 3), byteAt(x, oam.bank, p + 4)
  if not (y and xx and tile and attr) then return nil end
  return { dy = signed(y), dx = signed(xx), tile = base + tile, pal = attr % 8 }
end

local function rounded(list)
  for _, pal in ipairs(list or {}) do
    for _, color in ipairs(pal) do
      for ch = 1, 3 do color[ch] = math.floor(color[ch] * 255 + 0.5) end
    end
  end
  return list
end

local function marks(x)
  local sp, cap = x:symbol("SparkleMaxStat"), x:symbol("SparkleMaxStatOrShowBottleCap")
  local ev, iv, chart = x:symbol("RenderEVChart"), x:symbol("RenderIVChart"), x:symbol("RenderChart")
  local hp = x:symbol("hChartHP")
  if not (sp and cap and ev and iv and chart and hp) then return nil end
  -- SparkleMaxStat: inc a / ret nz / ld a, n / jr InitSpriteAnimStruct_PreserveHL
  local s = match(x, sp.bank, sp.address, { 0x3C, 0xC0, 0x3E, false, 0x18 })
  -- ...OrShowBottleCap: rlc [hl] / inc a / ld a, n / jr z / inc a / ret nc
  local c = match(x, cap.bank, cap.address, { 0xCB, 0x06, 0x3C, 0x3E, false, 0x28, false, 0x3C, 0xD0 })
  if not (s and c and s[1] == c[1]) then return nil end
  local out = { sparkle = oamOf(x, s[1]), cap = oamOf(x, c[1] + 1), ev = {}, iv = {} }
  if not (out.sparkle and out.cap) then return nil end
  -- `ldh [hChartX], a / ld de, yx / call Sparkle...`, both charts
  local function scan(sym, list, target)
    for a = sym.address, chart.address - 7 do
      local g = match(x, sym.bank, a, { 0xE0, false, 0x11, false, false, 0xCD, lo(target), hi(target) })
      if g then
        local stat = g[1] - (hp.address % 256) + 1
        if stat >= 1 and stat <= 6 then list[stat] = { x = g[2], y = g[3] } end
      end
    end
    for i = 1, 6 do if not list[i] then return false end end
    return true
  end
  if not (scan(ev, out.ev, sp.address) and scan(iv, out.iv, cap.address)) then return nil end
  -- the two sprite tiles: ld hl, vTiles2 + n / ld de, vTiles0 / ld bc, len
  local js, v2, v0 = x:symbol("JudgeSystem"), x:symbol("vTiles2"), x:symbol("vTiles0")
  if not (js and v2 and v0) then return nil end
  for a = js.address, js.address + 0x80 do
    local g = match(x, js.bank, a, { 0x21, false, false, 0x11, lo(v0.address), hi(v0.address), 0x01, false, false })
    if g then
      local from = g[1] + g[2] * 256 - v2.address
      out.tileBase = math.floor(from / 16)
      out.tileCount = math.floor((g[3] + g[4] * 256) / 16)
      break
    end
  end
  if not out.tileBase then return nil end
  -- AnimSeq_MaxStatSparkle: ldh a, [hVBlankCounter] / push af / ld d, A / call Sine /
  -- ld hl, 7 / add hl, bc / ld [hl], a / pop af / ld d, B / call Cosine / ld hl, 6 ...
  local seq, sine, cosine = x:symbol("AnimSeq_MaxStatSparkle"), x:symbol("Sine"), x:symbol("Cosine")
  if seq and sine and cosine then
    local g = match(x, seq.bank, seq.address, { 0xF0, false, 0xF5, 0x16, false, 0xCD, lo(sine.address), hi(sine.address),
      0x21, 0x07, 0x00, 0x09, 0x77, 0xF1, 0x16, false, 0xCD, lo(cosine.address), hi(cosine.address),
      0x21, 0x06, 0x00, 0x09, 0x77 })
    -- Sine: `and $3f` (a 64-step period); Cosine: `add a, $10` then Sine
    local period = match(x, sine.bank, sine.address, { 0xE6, false })
    local quarter = match(x, cosine.bank, cosine.address, { 0xC6, false })
    if g and period and quarter then
      out.orbit = { y = g[2], x = g[3], period = period[1] + 1, quarter = quarter[1] }
    end
  end
  local pals = x:gen2Palettes("_CGB_JudgeSystem.SparkleAndBottleCapPalette", 2)
  if not pals then return nil end
  out.pals = rounded(pals)
  return out
end

local function colorVary(x)
  local v, opt = x:symbol("VaryColorsByDVs"), x:symbol("wInitialOptions")
  if not (v and opt) then return nil end
  -- ld a, [wInitialOptions] / bit n, a / jr nz, .continue
  local g = match(x, v.bank, v.address, { 0xFA, lo(opt.address), hi(opt.address), 0xCB, false, 0x20 })
  if not g or g[1] < 0x47 or (g[1] - 0x47) % 8 ~= 0 then return nil end
  local out = { optionBit = (g[1] - 0x47) / 8 }
  -- .continue ... ld a, [wColorVarySpecies] / cp SMEARGLE / jr nz, .VaryColors
  local c = x:symbol("VaryColorsByDVs.continue")
  local normal, shiny = x:symbol("VaryColorsByDVs.SmearglePals"), x:symbol("VaryColorsByDVs.SmeargleShinyPals")
  if c and normal and shiny then
    for a = c.address, c.address + 0x18 do
      local m = match(x, c.bank, a, { 0xFE, false, 0x20 })
      if m then
        local function list(sym)
          local t = {}
          for i = 0, 15 do t[i] = wordAt(x, sym.bank, sym.address + i * 2) end
          return t
        end
        out.smeargle = { species = m[1], normal = list(normal), shiny = list(shiny) }
        break
      end
    end
  end
  return out
end

function M.extend(x)
  local out = {}
  local ok, v = pcall(marks, x)
  if ok and v then out.marks = v end
  ok, v = pcall(colorVary, x)
  if ok and v then out.colorVary = v end
  return next(out) and out or nil
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    return "judge112", M.extend(x)
  end
end

return M
