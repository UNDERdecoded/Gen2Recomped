-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 146: THE WORLD MAP'S MARKERS AND ITS FADES, AS THE GBA DOES THEM.
--
-- Read on the cartridge (module 0x0E submodule 7, the state table at the
-- literal of 0x080B33CA; states by +0xA4C):
--   * state 0 (0x080B1BCC) runs the palette fade 0x08069F08 every frame
--     (each 5-bit channel of all 512 colours - `subs #4` 0x08069F46, the
--     counter +0x99D reset after `cmp #7` 0x08069FC4 once all are 0: eight
--     frames), then on that frame the setup and the opening sound; states 1
--     (the load), 2 and 3 (the sprite sheet) a frame each, black; state 4
--     (0x080B3514) the brightening 0x08069FF4 (each channel + `adds #4`
--     0x0806A038 up to the target, until `cmp #8` 0x0806A096: eight frames);
--     state 5 the control (0x080B1EFC), state 6 (0x080B20FC) the same fade
--     out, state 7 (0x080B21CC) the closing sound and the overworld's
--     submodule 0x20, whose routine (0x08074788) brightens the field over
--     eight more frames before Link moves again.
--   * The control: a pending zoom (+0xBB3 & 0x80) takes its centre / far
--     scroll on the next frame; zoomed in (+0xBB3 == 1) B (+0x534 & 2)
--     closes; zoomed out GBA L (+0x546 & 0x40, the SNES X the joypad
--     routine 0x0806995C makes of L) or B closes; else with no wait
--     (+0x9EA low byte, 8 after a switch) GBA L / R (+0x546 & 0x70) switch
--     the zoom -- A does nothing. A closing or switching frame skips the
--     scroll and the markers.
--   * The markers (0x080B23F8, the control's last call): Link's head (char
--     0 = his own DMA'd top tiles, flags `movs` 0x080B243E, 16 x 16) when frame_counter (+0x996) & 0x10, at the
--     projected spot - 4 (y over `cmp` 0x080B242E -> 0), slot 0. Then,
--     unless the pyramid's hole is open (the literal of 0x080B24F8: the
--     overworld event byte of area 0x5B, `movs` 0x080B24FC) and only on the
--     world the map indicator (+0x1660, the SNES 0x7EF3C7) belongs to
--     (indicator >= `subs #6` 0x080B2512 == +0x164C, the Dark World flag),
--     seven markers k = 0..6 from three u16 tables each (x / y / char+flags
--     by indicator; literals of 0x080B2542.. for k = 0, the blocks after
--     for 1..6): a marker whose pendant (indicator 3, 0x080B3418) or
--     crystal (indicator 7, 0x080B3454) is already had, or whose x has bit
--     15, is left out; a 16 x 16 icon (flags byte != 0) blinks with
--     frame_counter & 0x10 unless its flags are 0xC4, which alternate with
--     the 8 x 8 sparkle (0x080B2E5C: flags `movs` 0x080B2EA4, char from the
--     literal of 0x080B2E94); a flags-0 marker is the 8 x 8 sparkle whose
--     char cycles every 8 frames (the literal of 0x080B2628). Slots 14 - k.
--     (+0x979 is the char, +0x978 the flags; an icon's u16 is char << 8 |
--     flags.) The icons' chars 0xC0-0xEF are state 3's sheet (0x0812FA28,
--     +0xCA2 = `movs` 0x080B34DE): its tiles 32-63 in OBJ rows 6-7.
--   * The projection (0x080B2C34) is single-precision soft float (libgcc
--     0x081373A4 mul / 0x08137344 add / 0x08137370 sub / 0x081378B0
--     int->float / 0x08137910, 0x081360BC float->int) with seven constants
--     from its literals; zoomed in it clips to the screen, zoomed out it
--     wraps to a byte. The OAM writer 0x080C6368 hides y past 0xBF.
--   * The map's OBJ palette target keeps the field's colours with rows 3
--     and 5 cleared (0x080B1E54 / 0x080B1E60, 16 halfwords each).
-- Found: the port's map opened and closed at once and drew Link's body cell
-- over its own guess of the spot; no pendant / crystal / castle marker; A
-- switched the zoom and L never closed the far map.
-- OURS: the sprite-slot-15 marker (0x080B2482: a sprite's own spot with
-- char 0xCA) is not drawn (the port keeps no GBA sprite slot 15); the
-- window's lines 2-157 clip the markers only where the renderer can
-- scissor.

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local M = { NAME = "owmap146" }

M.SITES = {
  marks = 0x080B23F8, frameMask = 0x080B2402, yCap = 0x080B242E, headChar = 0x080B243E, headExt = 0x080B2446,
  holeLit = 0x080B24F8, holeBit = 0x080B24FC, dwCmp = 0x080B2512, sparkleLit = 0x080B2628, sparkleChar = 0x080B2638,
  c4 = 0x080B2576, calc = 0x080B2C34, blink = 0x080B2E5C, blinkCmp = 0x080B2E90, blinkLit = 0x080B2E94, blinkChar = 0x080B2EA4,
  pendCmp = 0x080B3428, pendLit = 0x080B342C, pendMaskLit = 0x080B342E,
  crysCmp = 0x080B3464, crysLit = 0x080B3468, crysMaskLit = 0x080B346A,
  fK = { 0x080B2C90, 0x080B2C96, 0x080B2C9E, 0x080B2CC0, 0x080B2D90, 0x080B2DAC, 0x080B2DB4 },
  xOff = 0x080B2C66, yOff = 0x080B2C7A, lineCap = 0x080B2C84, xCap = 0x080B2D0C, yCap2 = 0x080B2D20, outSub = 0x080B2DA6,
  xLit = { 0x080B2542, 0x080B266A, 0x080B2766, 0x080B2856, 0x080B2946, 0x080B2A36, 0x080B2B26 },
  yLit = { 0x080B255A, 0x080B2682, 0x080B277E, 0x080B286E, 0x080B295E, 0x080B2A4E, 0x080B2B3E },
  fLit = { 0x080B2566, 0x080B268E, 0x080B278A, 0x080B287A, 0x080B296A, 0x080B2A5A, 0x080B2B4A },
  slot = { 0x080B2642, 0x080B273E, 0x080B283A, 0x080B292A, 0x080B2A1A, 0x080B2B0A, 0x080B2BFA },
  fadeSub = 0x08069F46, fadeCmp = 0x08069FC4, brightAdd = 0x0806A038, brightCmp = 0x0806A096,
  states = 0x080B33CA, ctlCall = 0x080B20DA, pal3 = 0x080B1E54, pal5 = 0x080B1E60,
  gfxIdx = 0x080B34DE, gfxCall = 0x080B34E2, gfxFn = 0x0812FA28, gfxSkipLit = 0x0812FA38, gfxSheetLit = 0x0812FAEC,
  gfxOdd = 0x0812FAD8, gfxBuf = 0x0812FB04, gfxSrc6 = 0x0812FB58, gfxDst6 = 0x0812FB5A, gfxSrc7 = 0x0812FB62, gfxDst7 = 0x0812FB64,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end

-- an IEEE single from its bits (the import's constants)
local function fromBits(u)
  local s = (u >= 0x80000000) and -1 or 1
  local e = band(rshift(u, 23), 0xFF)
  local m = band(u, 0x7FFFFF)
  if e == 0 then return s * m * 2 ^ -149 end
  return s * (1 + m / 0x800000) * 2 ^ (e - 127)
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = { xs = {}, ys = {}, fs = {}, k = {} }
  local ok = rom:u16(off(S.marks)) == 0xB5F0 and rom:u16(off(S.calc)) == 0xB5F0 and rom:u16(off(S.blink)) == 0xB5F0
  t.frameMask = imm8(rom, S.frameMask, 0xFF00, 0x2000)
  t.yCap = imm8(rom, S.yCap, 0xFF00, 0x2800)
  t.headFlags = imm8(rom, S.headChar, 0xFF00, 0x2000)   -- (+0x978; the char +0x979 is 0: Link's own DMA'd top tiles)
  t.headExt = imm8(rom, S.headExt, 0xFF00, 0x2000)
  local hole = lit(rom, S.holeLit)
  t.holeBit = imm8(rom, S.holeBit, 0xFF00, 0x2000)
  ok = ok and hole and hole >= 0x02002280 and hole < 0x02002380
  if ok then t.holeArea = hole - 0x02002280 end
  t.dw = imm8(rom, S.dwCmp, 0xFF00, 0x3800)              -- subs r0, #6
  t.c4 = imm8(rom, S.c4, 0xFF00, 0x2000)
  t.sparkleFlags = imm8(rom, S.sparkleChar, 0xFF00, 0x2000)
  t.blinkCmp = imm8(rom, S.blinkCmp, 0xFF00, 0x2800)
  t.blinkFlags = imm8(rom, S.blinkChar, 0xFF00, 0x2100)   -- movs r1, #n (+0x978)
  t.pendInd = imm8(rom, S.pendCmp, 0xFF00, 0x2800)
  t.crysInd = imm8(rom, S.crysCmp, 0xFF00, 0x2800)
  ok = ok and lit(rom, S.pendLit) == 0x02002354 and lit(rom, S.crysLit) == 0x0200235A
  local function bytes(a, n)
    if not a or a < 0x08000000 or a + n > 0x08000000 + #rom.data then return nil end
    local o = {}
    for i = 0, n - 1 do o[i] = rom:u8(off(a) + i) end
    return o
  end
  t.pendMask = bytes(lit(rom, S.pendMaskLit), 3)
  t.crysMask = bytes(lit(rom, S.crysMaskLit), 7)
  t.sparkle = bytes(lit(rom, S.sparkleLit), 4)
  t.blinkChars = bytes(lit(rom, S.blinkLit), 8)
  for k = 1, 7 do
    local xa, ya, fa = lit(rom, S.xLit[k]), lit(rom, S.yLit[k]), lit(rom, S.fLit[k])
    local sl = imm8(rom, S.slot[k], 0xFF00, 0x2000)
    if not (xa and ya and fa and sl) or xa < 0x08000000 or fa + 18 > 0x08000000 + #rom.data then ok = false; break end
    local xs, ys, fs = {}, {}, {}
    for i = 0, 8 do
      xs[i], ys[i], fs[i] = rom:u16(off(xa) + 2 * i), rom:u16(off(ya) + 2 * i), rom:u16(off(fa) + 2 * i)
    end
    t.xs[k - 1], t.ys[k - 1], t.fs[k - 1] = xs, ys, fs
    t.k[k - 1] = sl
  end
  for i, a in ipairs(S.fK) do
    local u = lit(rom, a)
    if not u then ok = false; break end
    t.k["f" .. i] = fromBits(u)
  end
  t.xOff = imm8(rom, S.xOff, 0xFF00, 0x3200)               -- adds r2, #n
  t.yOff = imm8(rom, S.yOff, 0xFF00, 0x3100)               -- adds r1, #n
  t.lineCap = imm8(rom, S.lineCap, 0xFF00, 0x2800)
  t.xCap = imm8(rom, S.xCap, 0xFF00, 0x2800)
  t.yCap2 = imm8(rom, S.yCap2, 0xFF00, 0x2800)
  t.outSub = imm8(rom, S.outSub, 0xFF00, 0x3800)           -- subs r0, #n
  -- the fades
  local fs = rom:u16(off(S.fadeSub))                      -- subs r0, r1, #imm3
  t.fadeSub = (band(fs, 0xFE00) == 0x1E00) and band(rshift(fs, 6), 7) or nil
  t.fadeCmp = imm8(rom, S.fadeCmp, 0xFF00, 0x2800)
  t.brightAdd = imm8(rom, S.brightAdd, 0xFF00, 0x3400)    -- adds r4, #n
  t.brightCmp = imm8(rom, S.brightCmp, 0xFF00, 0x2800)
  local st = lit(rom, S.states)
  ok = ok and st and st >= 0x08000000 and rom:u32(off(st) + 5 * 4) == 0x080B1EFD and blTarget(rom, S.ctlCall) == S.marks
    and rom:u32(off(st)) == 0x080B1BCD and rom:u32(off(st) + 4 * 4) == 0x080B3515 and rom:u32(off(st) + 6 * 4) == 0x080B20FD
  ok = ok and lit(rom, S.pal3) == 0x02000A60 and lit(rom, S.pal5) == 0x02000AA0
  -- state 3's sprite sheet (0x0812FA28 with +0xCA2 = n): table entry n - 1 skips the first branch (bit 7), n even takes
  -- `movs r4, #0x46`, whose path copies the sheet's tiles 32-63 to OBJ rows 6-7 (chars 0xC0-0xCF / 0xE0-0xEF)
  local gi = imm8(rom, S.gfxIdx, 0xFF00, 0x2000)
  local skipT, sheetT = lit(rom, S.gfxSkipLit), lit(rom, S.gfxSheetLit)
  ok = ok and gi and gi > 1 and gi % 2 == 0 and gi ~= 0x12 and blTarget(rom, S.gfxCall) == S.gfxFn and skipT and sheetT
    and imm8(rom, S.gfxOdd, 0xFF00, 0x2400) == 0x46 and lit(rom, S.gfxBuf) == 0x02032000
    and lit(rom, S.gfxSrc6) == 0x02032400 and lit(rom, S.gfxDst6) == 0x06011800
    and lit(rom, S.gfxSrc7) == 0x02032600 and lit(rom, S.gfxDst7) == 0x06011C00
  if ok then
    ok = band(rom:u8(off(skipT) + gi - 1), 0x80) ~= 0
    t.mapSheet = rom:u8(off(sheetT) + gi - 1)
  end
  ok = ok and t.frameMask and t.yCap and t.headFlags and t.headExt and t.holeBit and t.dw and t.c4 and t.sparkleFlags
    and t.blinkCmp and t.blinkFlags and t.blinkChars and t.pendInd and t.crysInd and t.pendMask and t.crysMask and t.sparkle
    and t.xOff and t.yOff and t.lineCap and t.xCap and t.yCap2 and t.outSub and t.fadeSub and t.fadeCmp and t.brightAdd and t.brightCmp
    and t.c4 == t.blinkCmp
  if check then check(ok == true, "owmap146: the world map's markers (tables via literals, slots, chars, masks, the projection's constants) and its fades (state table, steps) checked") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- ------------------------------------------------------------ single floats
local f32
do
  local okF, ffi = pcall(require, "ffi")
  if okF and ffi then
    local b = ffi.new("float[1]")
    f32 = function(x) b[0] = x; return tonumber(b[0]) end
  else
    f32 = function(x)
      if x == 0 then return 0 end
      local m, e = math.frexp(x)
      local s = 2 ^ 24
      local r = m * s
      local fl = math.floor(r)
      local d = r - fl
      if d > 0.5 or (d == 0.5 and fl % 2 == 1) then fl = fl + 1 end
      return fl / s * 2 ^ e
    end
  end
end
M.f32 = f32
local function fix(x) if x >= 0 then return math.floor(x) else return math.ceil(x) end end
local function u16(v) return v % 65536 end
local function s16(v) v = v % 65536; return v >= 0x8000 and v - 0x10000 or v end

-- 0x080B2C34: a spot (A = x, B = y in the field's units) -> screen x, y bytes, or nil
function M.project(t, st, A, B)
  local K = t.k
  if st.zoomed then
    local sb = rshift(u16(A), 4) + t.xOff
    local X0, Y0 = u16(st.X0), u16(st.Y0)
    local r4 = u16(sb - X0)
    local r1 = u16(rshift(u16(B), 4) + t.yOff - Y0)
    if r1 > t.lineCap then return nil end
    local f6 = s16(r1)
    local r7 = f32(f32(f6 * K.f1) + K.f2)
    local r8 = f32(r7 * K.f3)
    local f4 = s16(r4)
    local r5 = f32(f32(r7 * f4) - f4)
    local tt = f32(f32(r7 * K.f4) - K.f4)
    sb = u16(fix(f32(r5 - tt)) + sb)
    local sl = u16(fix(f32(r8 * f6)) + Y0)
    local dx = s16(sb) - s16(X0) + 10
    if dx < 0 or dx > t.xCap then return nil end
    local dy = s16(sl) - s16(Y0) + 10
    if dy < 0 or dy > t.yCap2 then return nil end
    return band(sb - X0, 0xFF), band(sl - Y0, 0xFF)
  end
  local sb = rshift(u16(A), 4)
  local sl = u16(fix(f32(rshift(u16(B), 4) * K.f5)))
  local r4 = s16(sl)
  local r7 = f32(f32((r4 - t.outSub) * K.f6) + K.f7)
  local r8 = f32(f32(r4 * K.f6) + K.f7)
  local r5 = f32(band(sb, 0xFF) * r7)
  local tt = f32(f32(r7 * K.f4) - K.f4)
  return band(fix(f32(r5 - tt)), 0xFF), band(fix(f32(band(sl, 0xFF) * r8)), 0xFF)
end

-- 0x080C6368's spot rule and 0x080B2E5C's blink: one OAM entry
local function oam(list, slot, x, y, cf, ext)
  y = u16(y)
  if u16(y + 0x40) > 0xFF then y = 0xC0 end
  list[#list + 1] = { slot = slot, x = band(x, 0x1FF), y = band(y, 0xFF), tile = band(cf, 0x1FF), flags = rshift(band(cf, 0xFFFF), 8), ext = ext }
end
-- (+0x979 = the char, +0x978 = the flags: the OAM word is char | flags << 8)
local function blink(t, list, st, slot, x, y, char, flags, ext)
  if band(rshift(st.frame, 4), 1) == 0 and char == t.blinkCmp then
    oam(list, slot, x, y, bor(t.blinkChars[slot - 8] or 0, lshift(t.blinkFlags, 8)), 0)
  else
    oam(list, slot, u16(x - 4), u16(y - 4), bor(char, lshift(flags, 8)), ext)
  end
end

-- the markers of one frame. st = { frame, zoomed, X0, Y0, lx, ly, indicator, pendants, crystals, holeOpen, dark }
-- -> { { slot, x, y, tile, flags, ext } } (GBA OAM: x 9 bits, y byte, tile 9 bits, SNES flags, ext 2 = 16 x 16)
function M.marks(t, st)
  local list = {}
  local fr = band(st.frame or 0, 0xFF)
  st.frame = fr
  if band(fr, t.frameMask) ~= 0 then
    local x, y = M.project(t, st, st.lx, st.ly)
    if x then
      x, y = band(x - 4, 0xFF), band(y - 4, 0xFF)
      if y > t.yCap then y = 0 end
      blink(t, list, st, 0, x, y, 0, t.headFlags, t.headExt)
    end
  end
  if st.holeOpen then return list end
  local ind = band(st.indicator or 0, 0xFF)
  local sInd = ind >= 0x80 and ind - 256 or ind
  if ((sInd - t.dw) >= 0) ~= (st.dark == true) then return list end
  for k = 0, 6 do
    local had = false
    if k <= 2 and ind == t.pendInd and band(st.pendants or 0, t.pendMask[k]) ~= 0 then had = true end
    if not had and ind == t.crysInd and band(st.crystals or 0, t.crysMask[k]) ~= 0 then had = true end
    local X = not had and t.xs[k][ind]
    if X and band(X, 0x8000) == 0 then
      local A, B, f = X, t.ys[k][ind], t.fs[k][ind]
      local hi = band(f, 0xFF00)
      local skip = false
      if hi ~= 0 then
        if hi ~= lshift(t.c4, 8) and band(fr, t.frameMask) ~= 0 then skip = true
        else A, B = u16(A - 4), u16(B - 4) end
      end
      if not skip then
        local x, y = M.project(t, st, A, B)
        if x then
          local slot = t.k[k]
          if hi ~= 0 then
            blink(t, list, st, slot, x, y, rshift(f, 8), band(f, 0xFF), 2)
          else
            blink(t, list, st, slot, x, y, t.sparkle[band(rshift(fr, 3), 3)], t.sparkleFlags, 0)
          end
        end
      end
    end
  end
  return list
end

-- the fades' colour levels (0..1 of a channel): after k frames of the step
function M.fadeOut(t, k) return math.min(1, k * t.fadeSub / 31) end
function M.brighten(t, k) return math.min(1, k * t.brightAdd / 31) end

-- the game's state for the marker routine
function M.state(game, om)
  local p = game.progress or {}
  local t = T(game)
  local ev = p.owEvents or {}
  local lk = game.link
  return {
    frame = game.frame or om.frame or 0, zoomed = om.flags == 1, X0 = om.x0 or 0, Y0 = om.y0 or 0,
    lx = math.floor(lk.x), ly = math.floor(lk.y), indicator = p.mapIcons or 0,
    pendants = p.pendants or 0, crystals = p.crystals or 0,
    holeOpen = t and band(ev[tostring(t.holeArea)] or 0, t.holeBit) ~= 0,
    dark = om.world == "dw",
  }
end

-- the map's OBJ: the field's sprite set and palettes with rows 3 and 5 cleared (the load's target)
local function mapSprites(game)
  local Sprites = require("src.zelda.alttp.Sprites")
  if not Sprites.available(game.data) then return nil end
  local s = Sprites.new(game.data)
  s:setOverworld(game.link.world == "dw", game.owSpriteSet and game:owSpriteSet() or nil)
  for _, r in ipairs({ 3, 5 }) do for c = 0, 15 do s.pal[r][c] = 0 end end
  s.cache = {}
  -- state 3's sheet in OBJ rows 6-7 (left half)
  local t = T(game)
  local ts0 = s.tileSource
  s.tileSource = function(self2, tile)
    local r, c = math.floor(tile / 32), tile % 32
    if t and tile < 256 and r >= 6 and c < 16 then return t.mapSheet, (r - 4) * 16 + c end
    return ts0(self2, tile)
  end
  return s
end

local function drawMarks(game, om, t)
  local list = M.marks(t, M.state(game, om))
  om.marks146 = list
  if #list == 0 or not game.view then return end
  om.spr146 = om.spr146 or mapSprites(game)
  local s = om.spr146
  if not s then return end
  local lg = love.graphics
  -- WIN0: lines 2..157 (OBJ outside the window is not shown)
  local R = require("src.zelda.alttp.RomMap").owmap
  local sx0, sy0, sx1, sy1
  if lg.transformPoint then
    sx0, sy0 = lg.transformPoint(0, R.winTop)
    sx1, sy1 = lg.transformPoint(240, R.winBottom)
  end
  local px, py, pw, ph = lg.getScissor()
  if sx0 then lg.intersectScissor(math.floor(sx0), math.floor(sy0), math.max(0, math.ceil(sx1 - sx0)), math.max(0, math.ceil(sy1 - sy0))) end
  table.sort(list, function(a, b) return a.slot > b.slot end)   -- slot 0 (Link) on top
  for _, e in ipairs(list) do
    local x = e.x >= 256 and e.x - 512 or e.x
    local y = e.y >= 160 and e.y - 256 or e.y
    if e.tile == 0 and e.ext == 2 then
      -- tile 0: Link's top tiles as his last pose DMA'd them (the head, Link's palette 7)
      local Link = require("src.zelda.alttp.Link")
      local lk = game.link
      local _, j = Link.pose(game.data, lk.facing or 4, lk.steps or 0)
      local src = j and game.data.t.linkDmaSrc1 and game.data.t.linkDmaSrc1[j + 1]
      if src then lg.draw(game.view:linkCell(src - 0x8000, game.linkPal, game.linkPalKey or "green"), x, y) end
    else
      s:oam(x, y, band(e.tile, 0xFF), bor(band(e.flags, 0xFE), rshift(e.tile, 8)), e.ext == 2 and 2 or 0)
    end
  end
  if px then lg.setScissor(px, py, pw, ph) else lg.setScissor() end
end

local function overlay0(mode, v)
  local lg = love.graphics
  lg.push("all")
  lg.origin()
  if mode == "out" then
    lg.setBlendMode("subtract")
    lg.setColor(v, v, v, 1)
  else
    lg.setBlendMode("darken", "premultiplied")
    lg.setColor(v, v, v, 1)
  end
  lg.rectangle("fill", 0, 0, 8192, 8192)
  lg.pop()
end
-- (after Bright146's curve when it draws the picture: the GBA's fades step the converted colours)
local function overlay(game, mode, v)
  local okB, B = pcall(require, "src.zelda.alttp.Bright146")
  if okB and B.post then return B.post(game, function() overlay0(mode, v) end) end
  overlay0(mode, v)
end

-- the field drawn as it stood (the map's stubs), under a fade
local function drawField(game, stub, mode, v)
  game.owmap = nil
  local ok, err = pcall(game.draw, game)
  game.owmap = stub
  if not ok then error(err, 0) end
  overlay(game, mode, v)
end

local function newStub(kind)
  return { stub146 = kind, k = 0, frame = 0, update = function() end,
           draw = function(self) end }
end

function M.install(G)
  if G.owmap146Installed then return end
  G.owmap146Installed = true
  local O = require("src.zelda.alttp.OwMap")
  -- the real map's states (O.open / O.update / O.draw)
  if not O.owmap146 then
    O.owmap146 = true
    local open0, update0, draw0 = O.open, O.update, O.draw
    function O:open(...)
      local r = open0(self, ...)
      local t = not M.disabled and T(self.game)
      if t then self.p146 = { phase = "load", k = 0 } end
      return r
    end
    function O:update(input)
      local s = self.p146
      local t = s and not M.disabled and T(self.game)
      if not t then return update0(self, input) end
      local function pressed(b) return input and input.wasPressed(b) end
      local function held(b) return input and input.isDown(b) end
      self.frame = self.frame + 1
      s.k = s.k + 1
      if s.phase == "load" then
        if s.k >= 3 then s.phase, s.k = "in", 0 end
        return
      elseif s.phase == "in" then
        if s.k >= 8 then s.phase, s.k, s.noMarks = "ctl", 0, true end   -- (the brightening's last frame: no markers yet)
        return
      elseif s.phase == "out" then
        if s.k >= 8 then s.phase, s.k = "exit", 0 end
        return
      elseif s.phase == "exit" then
        self.done = true
        return
      end
      -- the control (0x080B1EFC)
      s.noMarks = false
      if (self.flags == 1 and pressed("b")) or (self.flags == 0 and (pressed("l") or pressed("b"))) then
        s.phase, s.k, s.noMarks = "out", 0, true
        return
      end
      if self.wait > 0 then
        self.wait = self.wait - 1
      elseif pressed("l") or pressed("r") then
        self.wait = 8
        self:setZoom(1 - self.flags)
        s.noMarks = true
        return
      end
      if self.flags == 1 then
        local R = require("src.zelda.alttp.RomMap")
        local tt, S, L = self.t, R.owmap.step, R.owmap.limit
        local h = (held("up") and 8 or 0) + (held("down") and 4 or 0)
        local k = band(h, 0x0C)
        if self.y0 ~= s16(tt:u16(L + k)) then self.y0 = self.y0 + s16(tt:u16(S + k)) end
        local hx = (held("left") and 2 or 0) + (held("right") and 1 or 0)
        k = (hx * 2 + 1) * 2
        if self.x0 ~= s16(tt:u16(L + k)) then self.x0 = self.x0 + s16(tt:u16(S + k)) end
      end
    end
    function O:draw(...)
      local s = self.p146
      local t = s and not M.disabled and T(self.game)
      if not t then return draw0(self, ...) end
      if s.phase == "load" or s.phase == "exit" then
        love.graphics.clear(0, 0, 0, 1)
        return { 0, 0, 0 }
      end
      local f = self.frame
      self.frame = 0            -- (the port's own head marker is replaced by the cartridge's)
      local c = draw0(self, ...)
      self.frame = f
      if s.phase == "ctl" and not s.noMarks then drawMarks(self.game, self, t) end
      if s.phase == "in" then overlay(self.game, "in", M.brighten(t, s.k))
      elseif s.phase == "out" then overlay(self.game, "out", M.fadeOut(t, s.k)) end
      return c
    end
  end
  -- the opening's fade out of the field and the closing's brightening of it (stubs in game.owmap)
  local oo0 = G.openOwMap
  function G:openOwMap(...)
    local t = not M.disabled and not self.headlessNoFade146 and T(self)
    if not t or self.owmap146Real then return oo0(self, ...) end
    self.owmap = newStub("out")
    self.owmap146Count = (self.owmap146Count or 0) + 1
    return
  end
  local uo0 = G.updateOwMap
  function G:updateOwMap(...)
    local om = self.owmap
    if om and om.stub146 then
      local t = T(self)
      om.k = om.k + 1
      if om.stub146 == "out" then
        if not t or om.k >= 8 then
          -- the fade's last frame: the setup and the opening sound (state 0's end)
          self.owmap = nil
          self.owmap146Real = true
          local ok, err = pcall(G.openOwMap, self)
          self.owmap146Real = nil
          if not ok then error(err, 0) end
        end
      elseif om.stub146 == "back" then
        if not t or om.k >= 8 then self.owmap = nil end
      end
      return
    end
    local r = uo0(self, ...)
    if om and om.done and om.p146 and not M.disabled then
      self.owmap = newStub("back")   -- submodule 0x20: the field brightens before Link moves
    end
    return r
  end
  local dr0 = G.draw
  function G:draw(...)
    local om = self.owmap
    if om and om.stub146 and not self.headless then
      local t = T(self)
      if t then
        if om.stub146 == "out" then return drawField(self, om, "out", M.fadeOut(t, om.k)) end
        return drawField(self, om, "in", M.brighten(t, om.k))
      end
    end
    return dr0(self, ...)
  end
end

return M
