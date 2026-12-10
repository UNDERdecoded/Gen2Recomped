-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 107: THE STAFF ROLL'S PARALLAX BANDS AND THE GBA'S FADE.
--
-- Roll106 drew the cool background with one scroll and zelda3's SNES fade
-- (the fixed colour subtracted). The GBA does neither (traced, kit py107):
--
--   * THE BANDS. The SNES's HDMA table becomes an HBlank handler
--     (0x08068B7C, mode 4): at VCOUNT 0x23 / 0x2D / 0x37 / 0x41 / 0x50
--     (`cmp r0, #imm` 0x08068C70 / 8A / A2 / BA / D2) it writes BG3HOFS
--     (0x0400001C, the cool background) from 0x03002230 + 0xB74 / 0x95C /
--     0xB76 / 0xB78 / 0x95C (the literals after each compare), so lines
--     0x24..0x2D use 0xB74, 0x2E..0x37 the BG's own scroll 0x95C, 0x38..0x41
--     0xB76, 0x42..0x50 0xB78, the rest 0x95C. Credits_FadeColorAndBegin-
--     Animating (0x080B8DE4) writes them when it moves the scroll (every
--     4th frame, `movs r0, #3` 0x080B8E00): 0xB78 = H >> 1 (literal
--     0x080B8E88), 0xB74 = 0xB78 + H (literal 0x080B8E8C), 0xB76 = 0xB74 >> 1
--     (H = 0x95C, signed 16 bit).
--   * THE FADE (0x080B8CA0, every 8th frame `movs r0, #7` 0x080B8CB2): the
--     16 colours from 0x50 (`adds r0, #0x50` 0x080B8CF0, `cmp r2, #0xf`
--     0x080B8DAA: BG palette row 5) step from the loaded palette (0x02000800)
--     toward it in the shown one (0x02000C00): stage 0 black while the
--     counter (0x40 from EndSequence_32, `movs r0, #0x40` 0x080B8C74) runs
--     out, then red, green, blue + 1 a step, 0x1F steps each (`movs r0,
--     #0x1f` 0x080B8CD8). Shown component = min(loaded, level).
--
-- Every number above is read at import ({} -> Roll106's own drawing).
--   * THE BLACK ROW. EndSequence_32 zero-fills BG row 2 of the loaded
--     palette (CpuSet `ldr r1, =0x02000840`, `ldr r2, =0x01000010`): the
--     overlay's row-2 part (the top band at the roll's scroll) stays black.
-- OURS: any other BG row of the background (none in overlay 0x96) would be
-- shown at full colour (the GBA's own copy of them is not traced).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "roll107" }

M.CMP = { 0x08068C70, 0x08068C8A, 0x08068CA2, 0x08068CBA, 0x08068CD2 }   -- cmp r0, #line
M.VAR = { 0x08068C84, 0x08068C9C, 0x08068CB4, 0x08068CCC, 0x08068CF4 }   -- literal: the RAM offset written
M.HALF = 0x080B8E88       -- literal 0xB78 (H >> 1)
M.SUM = 0x080B8E8C        -- literal 0xB74 (0xB78 + H)
M.DRIFT = { 0x080B8E00, 0x2000 }   -- movs r0, #3
M.FADE = { mask = 0x080B8CB2, base = 0x080B8CF0, last = 0x080B8DAA, first = 0x080B8C74, step = 0x080B8CD8 }
M.H_OFF = 0x95C
M.ZERO = { dst = 0x080B8BF0, ctl = 0x080B8BF4 }   -- EndSequence_32's CpuSet fill: 0x02000840, 0x01000010 (16 colours from 0x20)

local function off(a) return a - 0x08000000 end
local function op(rom, a, hi, rd)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi or band(rshift(h, 8), 7) ~= rd then return nil end
  return band(h, 0xFF)
end
M.op = op

function M.extract(rom, R, check)
  if not rom then return {} end
  local ok = true
  local bands = {}
  for i = 1, 5 do
    local line = op(rom, M.CMP[i], 0x2800, 0)
    local var = rom:u32(off(M.VAR[i]))
    if not line or var > 0x2000 then ok = false end
    bands[i] = { line = line, var = var }
  end
  local half, sum = rom:u32(off(M.HALF)), rom:u32(off(M.SUM))
  local drift = op(rom, M.DRIFT[1], 0x2000, 0)
  local F = M.FADE
  local t = { bands = bands, half = half, sum = sum, drift = drift,
              mask = op(rom, F.mask, 0x2000, 0), base = op(rom, F.base, 0x3000, 0), last = op(rom, F.last, 0x2800, 2),
              first = op(rom, F.first, 0x2000, 0), step = op(rom, F.step, 0x2000, 0) }
  -- 0xB76 = 0xB74 >> 1 sits 2 bytes under 0xB78 (`subs r5, #2` after the half's store)
  t.quarter = half - 2
  -- EndSequence_32 zero-fills BG row 2 of the loaded palette (`ldr r1, =0x02000840`, `ldr r2, =0x01000010`)
  local zd, zc = rom:u32(off(M.ZERO.dst)), rom:u32(off(M.ZERO.ctl))
  if zd >= 0x02000800 and zd < 0x02000A00 and band(zc, 0xFF000000) == 0x01000000 then
    t.zeroLo, t.zeroN = (zd - 0x02000800) / 2, band(zc, 0xFFFF)
  else ok = false end
  ok = ok and drift and t.mask and t.base and t.last and t.first and t.step and true or false
  ok = ok and bands[2].var == M.H_OFF and bands[5].var == M.H_OFF and bands[1].var == sum
       and bands[4].var == half and bands[3].var == t.quarter and rom:u16(off(0x080B8E52)) == 0x3D02
  for i = 2, 5 do if ok and not (bands[i].line > bands[i - 1].line) then ok = false end end
  check(ok, "roll107: the HBlank bands (lines / variables), the scroll formulas, the row-5 fade")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.bands and t
end
M.T = T

local function s16(v) v = band(v, 0xFFFF) return v >= 32768 and v - 65536 or v end
-- the band values for scroll H: { [RAM offset] = value }
function M.values(t, H)
  local h = s16(H)
  local a1 = s16(math.floor(h / 2))
  local a0 = s16(a1 + h)
  local b0 = s16(math.floor(a0 / 2))
  return { [M.H_OFF] = h, [t.half] = a1, [t.sum] = a0, [t.quarter] = b0 }
end
-- the line ranges: { { y0, y1, value }, ... } for lines 0..159
function M.ranges(t, H)
  local v = M.values(t, H)
  local out = {}
  local y = 0
  local cur = v[M.H_OFF]
  for _, b in ipairs(t.bands) do
    local y1 = math.min(159, b.line)
    if y1 >= y then out[#out + 1] = { y, y1, cur } end
    y = b.line + 1
    cur = v[b.var] or cur
  end
  if y <= 159 then out[#out + 1] = { y, 159, cur } end
  return out
end
-- the fade's component levels after n runs (min(loaded, level) is shown)
function M.levels(t, n)
  local s0 = t.first - 1
  local function c(k) return math.max(0, math.min(t.step, n - s0 - k * t.step)) end
  return c(0), c(1), c(2)
end

-- two images: the fading row and the rest
local function images(game)
  local data = game.data
  if data.roll107 ~= nil then return data.roll107 end
  data.roll107 = false
  local t, R6 = T(game), require("src.zelda.alttp.Roll106")
  local tb = R6.T(game)
  local sheets = tb and R6.sheets(data, tb.main, tb.aux)
  if not (t and sheets) then return false end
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
  local pal = R6.palette(data, tb.area, tb.aux2)
  local idx = O.decodeLayer(fake, tb.overlay, "bg2")
  local lo, hi = t.base, t.base + t.last
  local fadeIdx, restIdx = {}, {}
  local nFade = 0
  local rows = {}
  for i = 0, 512 * 512 - 1 do
    local c = idx[i] or 0
    if c >= lo and c <= hi then fadeIdx[i] = c; nFade = nFade + 1
    elseif not (c >= t.zeroLo and c < t.zeroLo + t.zeroN) then restIdx[i] = c end   -- the zeroed row stays black
    if c ~= 0 then
      local k = rshift(c, 4) .. ":" .. math.floor(math.floor(i / 512) / 64)
      rows[k] = (rows[k] or 0) + 1
    end
  end
  game.roll107Rows = rows
  local out = { nFade = nFade }
  for k, ix in pairs({ fade = fadeIdx, rest = restIdx }) do
    local img = love.image.newImageData(512, 512)
    View.fill(img, 512, 512, ix, pal, nil)
    out[k] = love.graphics.newImage(img)
    out[k]:setFilter("nearest", "nearest")
    out[k]:setWrap("repeat", "repeat")
  end
  out.quad = love.graphics.newQuad(0, 0, 240, 160, 512, 512)
  data.roll107 = out
  game.roll107Fade = nFade
  return out
end

function M.draw(game, e)
  local t = T(game)
  local R6 = require("src.zelda.alttp.Roll106")
  local tb = R6.T(game)
  if not (t and tb) then return false end
  local ok, im = pcall(images, game)
  if not ok and not M.err then M.err = tostring(im); print("roll107: " .. M.err) end
  if not (ok and im) then return false end
  local lg = love.graphics
  local H = e.r107H or tb.hofs
  local vy = tb.vofs or 0
  local rs = M.ranges(t, H)
  local function layer(img)
    for _, r in ipairs(rs) do
      im.quad:setViewport(r[3] % 512, (vy + r[1]) % 512, 240, r[2] - r[1] + 1, 512, 512)
      lg.draw(img, im.quad, 0, r[1])
    end
  end
  lg.setColor(1, 1, 1, 1)
  layer(im.fade)
  local lr, lgn, lb = M.levels(t, e.r107runs or 0)
  if lr < t.step or lgn < t.step or lb < t.step then
    local bm, am = lg.getBlendMode()
    lg.setBlendMode("darken", "premultiplied")
    lg.setColor(lr / 31, lgn / 31, lb / 31, 1)
    lg.rectangle("fill", 0, 0, 240, 160)
    lg.setBlendMode(bm, am)
    lg.setColor(1, 1, 1, 1)
  end
  layer(im.rest)
  game.roll107Draws = (game.roll107Draws or 0) + 1
  return true
end

function M.install(G)
  if G.roll107Installed then return end
  G.roll107Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local up0 = E.endingUpdate
  if up0 then
    function E.endingUpdate(game, ...)
      local r = up0(game, ...)
      local e = game.ending27
      local t = e and T(game)
      if t and e.phase == "roll" then
        local tb = require("src.zelda.alttp.Roll106").T(game)
        e.r107H = e.r107H or (tb and tb.hofs) or 0
        local f = game.frame or 0
        if band(f, t.drift) == 0 then e.r107H = band(e.r107H + 1, 0xFFFF) end
        if band(f, t.mask) == 0 then e.r107runs = (e.r107runs or 0) + 1 end
      end
      return r
    end
  end
  local R6 = require("src.zelda.alttp.Roll106")
  local d0 = R6.draw
  function R6.draw(game, e)
    if not M.disabled and T(game) and M.draw(game, e) then return true end
    return d0(game, e)
  end
end

return M
