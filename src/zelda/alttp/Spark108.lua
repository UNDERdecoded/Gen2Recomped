-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 108 (r102 102.7): THE REPULSE SPARK, DRAWN.
--
-- Shield84 / Fire85 / Troop102 start the spark (game.spark84: Sprite_Place-
-- RepulseSpark, 0x080C444C: +0x15F0 = 5 at the sprite's x / y) and only
-- counted it. The GBA draws it in its own routine (0x080BEDD0, traced with
-- the r108 kit py108):
--
--   * THE CLOCK. Each frame the delay (+0x15F3) goes down; when it turns
--     negative (`movs r1, #0x80; ands`) the timer goes down and the delay is
--     1 again: two frames a step, timer 5 .. 1.
--   * WHERE. x / y minus the BG scroll's low bytes; off the screen (x > 0xF7,
--     `cmp r5, #0xf7`; y > 0xEF, `cmp r2, #0xef`) the spark ends.
--   * WHAT. Timer > 2: one 8 x 8 OAM, char 0x32 (0x30 above 8: `movs r3,
--     #0x30` / `#0x32`), flags kRepulseSpark_Flags[floor] (`ldr r1,
--     =0x081717B8`). Timer <= 2 (0x080BEF08): four 8 x 8 OAMs at (x - 4 / x + 4,
--     y - 4 / y + 4), char kRepulseSpark_Chars[timer] (`ldr r2, =0x081717BC`),
--     flags | the four flips (`ldr r7, =0x081717BF`).
--
-- Every number above is read at import ({} -> not drawn, as before).
-- OURS: the spark is drawn over the sprites under the HUD; the sword's own
-- spark at Link (0x080C43DC: the clink on an invulnerable sprite) is not
-- started by the port.

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "spark108" }

M.CODE = {
  timer = { 0x080BEDD6, 0x15F0 },       -- ldr r0, =0x15F0
  delayLit = { 0x080BEDEA, 0x15F3 },    -- ldr r0, =0x15F3
  start = 0x080C44B2,                   -- movs r0, #5 (Sprite_PlaceRepulseSpark)
  xMax = 0x080BEE62, yMax = 0x080BEE96, -- cmp r5, #0xf7; cmp r2, #0xef
  big = 0x080BEEDA,                     -- cmp r4, #8
  charHi = 0x080BEEDE, charLo = 0x080BEEF0,   -- movs r3, #0x30 / #0x32
  few = 0x080BEEB4,                     -- cmp r4, #2
  flagsLit = 0x080BEECC, charsLit = 0x080BEF3C, flipsLit = 0x080BEF50,
}

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm(rom, a, hi)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi then return nil end
  return band(h, 0xFF)
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local ok = ldrLit(rom, C.timer[1]) == C.timer[2] and ldrLit(rom, C.delayLit[1]) == C.delayLit[2]
  t.start = imm(rom, C.start, 0x2000)
  t.xMax, t.yMax = imm(rom, C.xMax, 0x2800), imm(rom, C.yMax, 0x2800)
  t.bigAt, t.few = imm(rom, C.big, 0x2800), imm(rom, C.few, 0x2800)
  t.charHi, t.charLo = imm(rom, C.charHi, 0x2000), imm(rom, C.charLo, 0x2000)
  local fl, ch, fp = ldrLit(rom, C.flagsLit), ldrLit(rom, C.charsLit), ldrLit(rom, C.flipsLit)
  ok = ok and t.start and t.xMax and t.yMax and t.bigAt and t.few and t.charHi and t.charLo and fl and ch and fp and true or false
  if ok then
    t.flags = { [0] = rom:u8(off(fl)), rom:u8(off(fl) + 1) }
    t.chars = {}
    for i = 0, t.few do t.chars[i] = rom:u8(off(ch) + i) end
    t.flips = { [0] = rom:u8(off(fp)), rom:u8(off(fp) + 1), rom:u8(off(fp) + 2), rom:u8(off(fp) + 3) }
    ok = t.start > t.few and t.flips[1] == 0x40
  end
  check(ok, "spark108: the repulse spark's clock, chars, flags and flips")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.chars and t
end
M.T = T

-- one frame of the spark's clock; false when it was already over (the GBA
-- still draws the frame the timer reaches 0, with kRepulseSpark_Chars[0])
function M.step(s)
  if s.timer <= 0 then return false end
  s.delay = band(s.delay - 1, 0xFF)
  if band(s.delay, 0x80) ~= 0 then s.timer = s.timer - 1; s.delay = 1 end
  return true
end

-- the OAMs for timer value / screen spot (timer 0 .. start): { { x, y, char, flags }, ... }
function M.oams(t, timer, x, y, lower)
  local f = t.flags[lower and 1 or 0] or 0x22
  if timer > t.few then
    return { { x, y, timer > t.bigAt and t.charHi or t.charLo, f } }
  end
  local c = t.chars[timer] or 0
  return { { x - 4, y - 4, c, bor(f, t.flips[0]) }, { x + 4, y - 4, c, bor(f, t.flips[1]) },
           { x - 4, y + 4, c, bor(f, t.flips[2]) }, { x + 4, y + 4, c, bor(f, t.flips[3]) } }
end

local function cartCam(game)
  if game.state == "room" and game.interior then return game.roomCam end
  return game.coreCam or game.cam
end

function M.draw(game)
  local s = game.spark108
  local t = T(game)
  if not (s and t and s.timer >= 0) or s.off or M.disabled then return end
  local cam = cartCam(game)
  if not cam then return end
  local x, y = band(s.x - cam.x, 0xFF), band(s.y - cam.y, 0xFF)
  if x > t.xMax or y > t.yMax then s.timer, s.off = 0, true return end
  local spr = game.shadowSprites and game:shadowSprites()
  if not spr then return end
  for _, o in ipairs(M.oams(t, s.timer, x, y, game.link and game.link.lower)) do
    pcall(spr.oam, spr, o[1], o[2], o[3], o[4], 0)
  end
  game.spark108Draws = (game.spark108Draws or 0) + 1
end

function M.install(G)
  if G.spark108Installed then return end
  G.spark108Installed = true
  local up0 = G.update
  function G:update(dt)
    local r = up0(self, dt)
    local t = T(self)
    if t and (self.state == "play" or self.state == "room") then
      local src = self.spark84
      if src and src ~= self.spark108src then
        self.spark108src = src
        self.spark108 = { timer = t.start, delay = 1, x = src.x or 0, y = src.y or 0 }
        self.spark108Starts = (self.spark108Starts or 0) + 1
      end
      local s = self.spark108
      if s and not M.step(s) then self.spark108 = nil end
    end
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.spark108 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
end

return M
