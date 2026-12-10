-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 116: THE SWORD'S CHARGE SPARKLES (ancillae 0x3C and 0x0D), for the
-- plain spin attack and the Hurricane Spin's long charge (Hurricane115).
--
--   Player_Sword_SpinAttackJerks_HoldDown's charge tail (GBA 0x0809D286):
--     before the counter +0x1739 moves: above 5 (`cmp r0, #5` 0x0809D28E)
--     and (frame counter +0x996 & 3) == 0 (`movs r0, #3` 0x0809D298) ->
--     0x080B008C: the first free ancilla slot from 9 down (`movs r1, #9`
--     0x080B008E) gets AncillaAdd 0x3C (0x080AEF4C). The counter reaching
--     0x30 (`cmp r0, #0x30` 0x0809D324, with the charge sound) -> 0x081163C8:
--     the highest slot holding a 0x3C (`cmp r0, #0x3c` 0x081163D6) turns into
--     0x0D (0x08116428: `movs r2, #0xd` 0x08116436, timer `movs r1, #6`
--     0x08116450). The Hurricane Spin's charge past 0x60 does the same every
--     8 frames (`movs r0, #7` 0x0809D2D0, bl 0x081163C8 at 0x0809D2D8).
--   AncillaAdd 0x3C (0x080AEF4C): type `movs r1, #0x3c` 0x080AEF60, stage
--     0, timer `movs r1, #4` 0x080AEF72, Link's floor. d = facing / 2; t =
--     counter >> 2, 0x10 above 0x3F (`cmp r1, #0x3f` 0x080AEFA8 / `movs r3,
--     #0x10` 0x080AEFAC). Masks A[d] / B[d] (literals at 0x080AEFAE /
--     0x080AEFF8): A[d] == 0 -> dy = (d == 0 and -t or t), B[d] == 0 -> dx =
--     (d == 2 and -t or t). One GetRandomNumber r: y = Link y + dy + Y[d] +
--     (r & A[d]), x = Link x + dx + X[d] + ((s8 r & B[d]) >> 4) (Y / X
--     halfword tables at the literals of 0x080AF086 / 0x080AF0CE).
--   Ancilla 0x3C (0x080C0904, entry 0x3B of the ancilla table 0x081717C4):
--     at timer 0 the timer is 4 again (`movs r0, #4` 0x080C0928) and the
--     stage + 1; stage 3 (`cmp r0, #3` 0x080C093C) ends it. Else one 8 x 8
--     OAM at its own spot: char[stage], flags[stage] | Link's OAM priority
--     (the tables at the literals of 0x080C09A6 / 0x080C09AC).
--   Ancilla 0x0D (0x081163F8 -> 0x08116010): timer 0 ends it; else one 8 x 8
--     OAM at Link + (X0D[d], Y0D[d]) (literals of 0x0811608A / 0x08116056),
--     char `movs r4, #0xb7` 0x081160C8, flags `movs r3, #2` 0x081160C2 | the
--     floor's priority (table at the literal of 0x081160A6, also written to
--     Link's OAM priority byte +0x1724).
--
--   The spin's start (0x0809D11A..): AncillaAdd(0, 0x2A, 0) (`movs r1, #0x2a`
--     0x0809D122, bl 0x080AC344): stage 0, timer `movs r1, #4` 0x080AC3AA,
--     a start delay +0x1844 = `movs r1, #3` 0x080AC3B8, at Link + (X[d], Y[d])
--     (literals of 0x080AC368 / 0x080AC366), kept there.
--   Ancilla 0x2A (0x080C018C, entry 0x29): the delay counts down; on its
--     wrap (bit 7) it stays 0 and, with the timer at 0, the stage + 1 and
--     the timer from the table at the literal of 0x080C01D2 [stage]; stage 5
--     (`cmp r0, #5` 0x080C01DE) hands over to 0x2B. Drawn from stage 1
--     (0x080C0260): four 8 x 8 OAMs (stage - 1) * 4 .. + 3: char (0xFF none,
--     `cmp r0, #0xff` 0x080C028C), x / y offsets, flags & 0xCF (`movs r4,
--     #0xcf` 0x080C02C6) | Link's priority (tables at the literals of
--     0x080C0286 / 0x080C0298 / 0x080C02AE / 0x080C02C0).
--
-- OURS: the ten ancilla slots are the sparkles' own (the cartridge shares
-- them with every other ancilla); the charge's ancilla 0x30 / 0x31 / 0x44
-- check (0x0809D262) is not repeated; the sparkles are drawn over the sprites
-- under the HUD (as Wall110's spark); the orbiting spin sparkle 0x2B
-- (0x080C03F0, also started by each hurricane repeat at 0x080C19B4) is not
-- ported: 0x2A ends where it would hand over.

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "spark116" }

-- (address, opcode high byte) -> the 8-bit immediate
M.IMM = {
  spawnAt = { 0x0809D28E, 0x2800 },   -- cmp r0, #5
  spawnMask = { 0x0809D298, 0x2000 }, -- movs r0, #3
  fullAt = { 0x0809D324, 0x2800 },    -- cmp r0, #0x30
  hurMask = { 0x0809D2D0, 0x2000 },   -- movs r0, #7
  slots = { 0x080B008E, 0x2100 },     -- movs r1, #9
  type3C = { 0x080AEF60, 0x2100 },    -- movs r1, #0x3c
  timer3C = { 0x080AEF72, 0x2100 },   -- movs r1, #4
  capAt = { 0x080AEFA8, 0x2900 },     -- cmp r1, #0x3f
  capT = { 0x080AEFAC, 0x2300 },      -- movs r3, #0x10
  restart = { 0x080C0928, 0x2000 },   -- movs r0, #4
  stages = { 0x080C093C, 0x2800 },    -- cmp r0, #3
  find3C = { 0x081163D6, 0x2800 },    -- cmp r0, #0x3c
  type0D = { 0x08116436, 0x2200 },    -- movs r2, #0xd
  timer0D = { 0x08116450, 0x2100 },   -- movs r1, #6
  flags0D = { 0x081160C2, 0x2300 },   -- movs r3, #2
  char0D = { 0x081160C8, 0x2400 },    -- movs r4, #0xb7
  type2A = { 0x0809D122, 0x2100 },    -- movs r1, #0x2a
  timer2A = { 0x080AC3AA, 0x2100 },   -- movs r1, #4
  delay2A = { 0x080AC3B8, 0x2100 },   -- movs r1, #3
  end2A = { 0x080C01DE, 0x2800 },     -- cmp r0, #5
  none2A = { 0x080C028C, 0x2800 },    -- cmp r0, #0xff
  mask2A = { 0x080C02C6, 0x2400 },    -- movs r4, #0xcf
}
M.LIT = { a = 0x080AEFAE, b = 0x080AEFF8, y = 0x080AF086, x = 0x080AF0CE, chars = 0x080C09A6, flags = 0x080C09AC,
          y0D = 0x08116056, x0D = 0x0811608A, prio = 0x081160A6,
          y2A = 0x080AC366, x2A = 0x080AC368, tim2A = 0x080C01D2, ch2A = 0x080C0286, dx2A = 0x080C0298,
          dy2A = 0x080C02AE, fl2A = 0x080C02C0 }
M.CALL = { { 0x0809D2A0, 0x080B008C }, { 0x0809D32E, 0x081163C8 }, { 0x0809D2D8, 0x081163C8 },
           { 0x080B00A2, 0x080AEF4C }, { 0x081163DE, 0x08116428 }, { 0x08116414, 0x08116010 },
           { 0x0809D126, 0x080AC344 }, { 0x080C0248, 0x080C0260 } }
M.ANC = { table = 0x081717C4, fn3C = 0x080C0904, fn0D = 0x081163F8, fn2A = 0x080C018C }

local function off(a) return a - 0x08000000 end
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end
local function s8(v) return v >= 0x80 and v - 0x100 or v end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

function M.extract(rom, R, check)
  if not rom then return {} end
  local A113 = require("src.zelda.alttp.Ambient113")
  local imm8, lit = A113.imm8, A113.lit
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] or band(L[k], 0xFF000000) ~= 0x08000000 then ok = false end end
  for _, c in ipairs(M.CALL) do if blTarget(rom, c[1]) ~= c[2] then ok = false end end
  ok = ok and v.type3C and v.type0D
       and rom:u32(off(M.ANC.table + (v.type3C - 1) * 4)) == M.ANC.fn3C + 1
       and rom:u32(off(M.ANC.table + (v.type0D - 1) * 4)) == M.ANC.fn0D + 1
       and v.find3C == v.type3C and v.type2A
       and rom:u32(off(M.ANC.table + (v.type2A - 1) * 4)) == M.ANC.fn2A + 1
  if not ok then check(false, "spark116: the charge sparkles (calls / immediates / literals / ancilla table)") return {} end
  local t = {
    spawnAt = v.spawnAt, spawnMask = v.spawnMask, fullAt = v.fullAt, hurMask = v.hurMask, slots = v.slots,
    timer3C = v.timer3C, capAt = v.capAt, capT = v.capT, restart = v.restart, stages = v.stages,
    timer0D = v.timer0D, flags0D = v.flags0D, char0D = v.char0D,
    timer2A = v.timer2A, delay2A = v.delay2A, end2A = v.end2A, none2A = v.none2A, mask2A = v.mask2A,
    y2A = {}, x2A = {}, tim2A = {}, ch2A = {}, dx2A = {}, dy2A = {}, fl2A = {},
    a = {}, b = {}, y = {}, x = {}, y0D = {}, x0D = {}, chars = {}, flags = {}, prio = {},
  }
  for d = 0, 3 do
    t.a[d], t.b[d] = rom:u8(off(L.a) + d), rom:u8(off(L.b) + d)
    t.y[d], t.x[d] = s16(rom:u16(off(L.y) + d * 2)), s16(rom:u16(off(L.x) + d * 2))
    t.y0D[d], t.x0D[d] = s16(rom:u16(off(L.y0D) + d * 2)), s16(rom:u16(off(L.x0D) + d * 2))
  end
  for s = 0, t.stages - 1 do t.chars[s], t.flags[s] = rom:u8(off(L.chars) + s), rom:u8(off(L.flags) + s) end
  t.prio[0], t.prio[1] = rom:u8(off(L.prio)), rom:u8(off(L.prio) + 1)
  for d = 0, 3 do t.y2A[d], t.x2A[d] = s16(rom:u16(off(L.y2A) + d * 2)), s16(rom:u16(off(L.x2A) + d * 2)) end
  for i = 0, (t.end2A or 0) do t.tim2A[i] = rom:u8(off(L.tim2A) + i) end
  for i = 0, ((t.end2A or 1) - 1) * 4 - 1 do
    t.ch2A[i], t.fl2A[i] = rom:u8(off(L.ch2A) + i), rom:u8(off(L.fl2A) + i)
    t.dx2A[i], t.dy2A[i] = s16(rom:u16(off(L.dx2A) + i * 2)), s16(rom:u16(off(L.dy2A) + i * 2))
  end
  ok = t.stages >= 2 and t.stages <= 8 and t.timer3C > 0 and t.restart > 0 and t.timer0D > 0 and t.slots >= 1
       and t.capAt > t.spawnAt and t.fullAt <= t.capAt and t.spawnMask > 0 and t.hurMask > 0
  for d = 0, 3 do ok = ok and ((t.a[d] == 0) ~= (t.b[d] == 0)) end
  for s = 0, t.stages - 1 do ok = ok and t.chars[s] ~= 0 end
  ok = ok and t.end2A >= 2 and t.end2A <= 8 and t.timer2A > 0 and t.delay2A > 0 and t.ch2A[0] ~= t.none2A
  check(ok, "spark116: the numbers agree (stages, timers, masks, chars)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.chars and t.stages and t
end
M.T = T

local function rnd(game)
  if game.dropRng then
    local ok, st = pcall(game.dropRng, game)
    if ok and type(st) == "table" then return require("src.zelda.alttp.Drops").rng(st) end
  end
  return math.random(0, 255)
end
M.rnd = rnd

-- the first free slot from the top
local function freeSlot(game, t)
  local used = {}
  for _, s in ipairs(game.spark116 or {}) do used[s.slot] = true end
  for k = t.slots, 0, -1 do if not used[k] then return k end end
  return nil
end

-- AncillaAdd 0x3C
function M.spawn(game, t, charge, r)
  local k = freeSlot(game, t)
  if not k then return nil end
  local lk = game.link
  local d = math.floor((lk.facing or 2) / 2) % 4
  local tt = charge > t.capAt and t.capT or rshift(band(charge, 0xFF), 2)
  local dy, dx = 0, 0
  if t.a[d] == 0 then dy = (d == 0) and -tt or tt end
  if t.b[d] == 0 then dx = (d == 2) and -tt or tt end
  r = r or rnd(game)
  local s = { slot = k, kind = 0x3C, stage = 0, timer = t.timer3C, lower = lk.lower and true or false,
              y = lk.y + dy + t.y[d] + band(r, t.a[d]),
              x = lk.x + dx + t.x[d] + bit.arshift(band(s8(band(r, 0xFF)), t.b[d]), 4) }
  game.spark116 = game.spark116 or {}
  table.insert(game.spark116, s)
  game.sparks116 = (game.sparks116 or 0) + 1
  return s
end

-- 0x081163C8: the highest slot's 0x3C -> 0x0D
function M.full(game, t)
  local best
  for _, s in ipairs(game.spark116 or {}) do
    if s.kind == 0x3C and (not best or s.slot > best.slot) then best = s end
  end
  if not best then return nil end
  best.kind, best.timer = 0x0D, t.timer0D
  best.lower = game.link.lower and true or false
  game.fullSparks116 = (game.fullSparks116 or 0) + 1
  return best
end

-- AncillaAdd(0, 0x2A, 0) at the spin's start
function M.spawn2A(game, t)
  local k = freeSlot(game, t)
  if not k then return nil end
  local lk = game.link
  local d = math.floor((lk.facing or 2) / 2) % 4
  local s = { slot = k, kind = 0x2A, stage = 0, timer = t.timer2A, delay = t.delay2A, lower = lk.lower and true or false,
              y = lk.y + t.y2A[d], x = lk.x + t.x2A[d] }
  game.spark116 = game.spark116 or {}
  table.insert(game.spark116, s)
  game.spinSparks116 = (game.spinSparks116 or 0) + 1
  return s
end

-- one frame of the charge tail: c0 the counter before, c1 after, hurCap the long
-- charge's last counting value (Hurricane115's 0x5F) when the riddle byte is set
function M.charge(game, t, c0, c1, hurCap)
  local f = game.frame or 0
  if c0 > t.spawnAt and band(f, t.spawnMask) == 0 then M.spawn(game, t, c0) end
  if c1 ~= c0 and c1 == t.fullAt then M.full(game, t) end
  if hurCap and c0 > hurCap and band(f, t.hurMask) == 0 then M.full(game, t) end
end

-- one ancilla frame (the timer counts down first); false once it ended
function M.step(t, s)
  if s.timer > 0 then s.timer = s.timer - 1 end
  if s.kind == 0x0D then return s.timer ~= 0 end
  if s.kind == 0x2A then
    s.delay = (s.delay or 0) - 1
    if s.delay >= 0 then return true end
    s.delay = 0
    if s.timer ~= 0 then return true end
    s.stage = s.stage + 1
    s.timer = t.tim2A[s.stage] or 0
    return s.stage < t.end2A   -- (0x2B not ported: it ends here)
  end
  if s.timer == 0 then
    s.timer = t.restart
    s.stage = s.stage + 1
    if s.stage >= t.stages then return false end
  end
  return true
end

-- ancilla 0x2A's OAMs at camera (cx, cy): { { x, y, char, flags }, ... }
function M.oams2A(t, s, cx, cy)
  local out = {}
  if (s.stage or 0) < 1 then return out end
  local pr = t.prio[s.lower and 1 or 0] or 0x20
  for i = (s.stage - 1) * 4, (s.stage - 1) * 4 + 3 do
    local c = t.ch2A[i]
    if c and c ~= t.none2A then
      out[#out + 1] = { s.x + t.dx2A[i] - cx, s.y + t.dy2A[i] - cy, c, bor(band(t.fl2A[i], t.mask2A), pr) }
    end
  end
  return out
end

-- the OAM of one sparkle at camera (cx, cy): x, y, char, flags
function M.oam(t, s, lk, cx, cy)
  local pr = t.prio[s.lower and 1 or 0] or 0x20
  if s.kind == 0x0D then
    local d = math.floor((lk.facing or 2) / 2) % 4
    return lk.x + t.x0D[d] - cx, lk.y + t.y0D[d] - cy, t.char0D, bor(t.flags0D, pr)
  end
  return s.x - cx, s.y - cy, t.chars[s.stage], bor(t.flags[s.stage] or 0, pr)
end

local function cartCam(game)
  if game.state == "room" and game.interior then return game.roomCam end
  return game.coreCam or game.cam
end

function M.draw(game)
  local t = T(game)
  local l = game.spark116
  if not (t and l) or M.disabled then return end
  local cam = cartCam(game)
  local spr = game.shadowSprites and game:shadowSprites()
  if not (cam and spr and spr.oam) then return end
  local bx0, by0, bx1, by1 = require("src.zelda.alttp.Wide117").bounds(game, -16, -16, 256, 240)   -- r117: a wide / zoomed view's own edges
  for _, s in ipairs(l) do
    local list = s.kind == 0x2A and M.oams2A(t, s, cam.x, cam.y) or { { M.oam(t, s, game.link, cam.x, cam.y) } }
    for _, o in ipairs(list) do
      local x, y, c, f = o[1], o[2], o[3], o[4]
      if x > bx0 and x < bx1 and y > by0 and y < by1 then
        pcall(spr.oam, spr, x, y, c, f, 0)
        game.sparkDraws116 = (game.sparkDraws116 or 0) + 1
      end
    end
  end
end

-- the sword's frame ran the charge tail?
local function charged(game, st)
  local s = game.swing
  return s ~= nil and s == st.s and st.held and s.held and s.step == 9 and game.swordHeld == 9 and (game.swde or 0) == 0
end

local function pre(game)
  local s = game.swing
  return { s = s, held = s and s.held, charge = s and s.charge or 0 }
end
local function post(game, st)
  local t = T(game)
  if not t or M.disabled then return end
  local s = game.swing
  if s and s == st.s and st.held and s.spin and (s.step or 0) == 0 then M.spawn2A(game, t) end
  if not charged(game, st) then return end
  local H = require("src.zelda.alttp.Hurricane115")
  local ht = H.T and H.T(game)
  local hurCap = ht and H.learned(game, ht) and ht.cap or nil
  M.charge(game, t, st.charge or 0, game.swing.charge or 0, hurCap)
end
M.pre, M.post = pre, post

function M.install(G)
  if G.spark116Installed then return end
  G.spark116Installed = true
  local er0 = G.escapeRoomFrame
  function G:escapeRoomFrame(inp, ...)
    local st = pre(self)
    local r = er0(self, inp, ...)
    pcall(post, self, st)
    return r
  end
  local OS = require("src.zelda.alttp.OwSword")
  local of0 = OS.frame
  function OS.frame(game, ...)
    local st = pre(game)
    local r = of0(game, ...)
    pcall(post, game, st)
    return r
  end
  local up0 = G.update
  function G:update(dt, ...)
    local st0 = self.state
    local r = up0(self, dt, ...)
    local l, t = self.spark116, T(self)
    if l and t then
      if self.state ~= st0 or not (self.state == "play" or self.state == "room") then
        self.spark116 = nil
      else
        for i = #l, 1, -1 do if not M.step(t, l[i]) then table.remove(l, i) end end
        if #l == 0 then self.spark116 = nil end
      end
    end
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.spark116 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
end

return M
