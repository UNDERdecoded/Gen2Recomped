-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 150: THE DEATH SPIN'S STEP-13 OBJECT (char 0x5A under Link).
--
-- Traced (scratch r150 kit: py145/tdis.py; lua150/go150.lua runs module 0x12
-- in FrontRun with the OAM cleared each frame):
--   * 0x080AF310 (the spin's step, Death149): while the step +0x1796 is
--     `cmp r0, #0xd` (0x080AF364) and +0x1700 is not `cmp r0, #0xc`
--     (0x080AF370, Link not hidden), it puts one OBJ in slot `movs r0, #0x74`
--     (0x080AF3C8) through 0x080C6368: y = link y - (BG2VOFS - `subs #0x10`)
--     (0x080AF380), x = link x - (BG2HOFS - `subs #7`) (0x080AF398), char
--     `movs r0, #0x5a` (0x080AF3C0), flags the byte table at the literal of
--     0x080AF3AE [+0xA10, Link's level] | `movs r3, #2`, size `movs r0, #2`
--     (16 x 16) -- under Link's own OBJ (slots 0x66 / 0x67 come first).
--   * The module's own run (the same machine as Death149's): the OBJ on the
--     calls where the step is 13 (its timer from the table at the literal of
--     0x080AF356), at x + 7 / y + 16 from Link.
-- Found: not drawn (r149 OURS).
-- Now: drawn on those calls of the port's game over, under Link.
-- OURS: Link's "hidden" state (+0x1700 = 0x0C) is not tested.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "spin150" }

M.SITES = {
  stepCmp = 0x080AF364, hideCmp = 0x080AF370, ySub = 0x080AF380, xSub = 0x080AF398, flagsLit = 0x080AF3AE,
  orImm = 0x080AF3BA, charImm = 0x080AF3C0, sizeImm = 0x080AF3C4, slotImm = 0x080AF3C8, oamCall = 0x080AF3CA, oamFn = 0x080C6368,
  stepLit = 0x080AF328, levelAdd = 0x080AF3B0,
}
local B = 0x03002230
local CAP = 200

-- module 0x12 from its first call until state 5: the calls with the step-13 OBJ in its slot
function M.run(bytes, slot)
  local FR = require("src.zelda.alttp.FrontRun")
  local S = FR.new(bytes)
  local r = S.r
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  S.hooks[0x0812A324] = ret   -- sound player
  S.hooks[0x080BEA28] = ret   -- pan wrapper
  S.hooks[0x08134708] = ret   -- song
  S.hooks[0x08135B8C] = ret   -- LZ77 to VRAM
  for i = 0, 511 do local v = i % 32; S.w16(0x02000C00 + i * 2, v + v * 32 + v * 1024); S.w16(0x02001000 + i * 2, v + v * 32 + v * 1024) end
  S.w8(B + 0x9AD, 0)
  local out = { calls = {} }
  local a = 0x03002780 + slot * 8
  for c = 0, CAP do
    for i = 0, 0x3FF do S.w8(0x03002780 + i, 0) end
    if not pcall(S.call, 0x080B1728, S.steps + 30000000) then return nil end
    local a0, a1, a2 = S.r16(a), S.r16(a + 2), S.r16(a + 4)
    if a0 ~= 0 or a1 ~= 0 or a2 ~= 0 then
      local ly, lx = S.r16(B + 0x16C0), S.r16(B + 0x16C4)
      local vy, hx = S.r16(B + 0x958), S.r16(B + 0x952)
      local y, x = band(a0, 0xFF), band(a1, 0x1FF)
      out.calls[#out.calls + 1] = { c = c, step = S.r8(B + 0x1796), dy = (y - band(ly - vy, 0xFF)) % 256, dx = (x - band(lx - hx, 0x1FF)) % 512,
                                    char = band(a2, 0x3FF), big = band(rshift(a1, 14), 3), shape = band(rshift(a0, 14), 3) }
    end
    if S.r8(B + 0x9AD) >= 5 then return out end
  end
  return nil   -- (gave up: state 5 not reached within the cap)
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then if check then check(false, "spin150: no ROM") end return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
  local S = M.SITES
  local t = {}
  t.step = imm8(rom, S.stepCmp, 0xFF00, 0x2800)
  t.hide = imm8(rom, S.hideCmp, 0xFF00, 0x2800)
  t.dy = imm8(rom, S.ySub, 0xFF00, 0x3800)
  t.dx = imm8(rom, S.xSub, 0xFF00, 0x3800)
  t.char = imm8(rom, S.charImm, 0xFF00, 0x2000)
  t.orv = imm8(rom, S.orImm, 0xFF00, 0x2300)
  t.size = imm8(rom, S.sizeImm, 0xFF00, 0x2000)
  t.slot = imm8(rom, S.slotImm, 0xFF00, 0x2000)
  local fl = lit(rom, S.flagsLit)
  local ok = t.step and t.hide and t.dy and t.dx and t.char and t.orv and t.size and t.slot and fl
    and blTarget(rom, S.oamCall) == S.oamFn and lit(rom, S.stepLit) == 0x1796
  if ok then
    t.flags = {}
    for i = 0, 3 do t.flags[i] = rom:u8(fl - 0x08000000 + i) end
    local run = M.run(rom.data, t.slot)
    ok = run ~= nil and #run.calls > 0
    if ok then
      t.calls = {}
      for _, e in ipairs(run.calls) do
        -- relations: every call is the step's, at the immediates' offsets, the immediate's char, a 16 x 16 square
        ok = ok and e.step == t.step and e.dy == t.dy and e.dx == t.dx and e.char == t.char and e.big == 1 and e.shape == 0
        t.calls[e.c] = true
      end
      t.first, t.last = run.calls[1].c, run.calls[#run.calls].c
      ok = ok and (t.last - t.first + 1) == #run.calls
    end
  end
  if check then check(ok == true, "spin150: the death spin's step-13 OBJ (step / hide / offsets / char / flags / size / slot immediates, OAM call checked; module 0x12 run to state 5)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the SNES-style flags (vhoopppc) for Link's level
function M.flagsFor(t, lower)
  return bit.bor(t.flags[lower and 1 or 0] or 0, t.orv)
end

function M.install(G)
  if G.spin150Installed then return end
  G.spin150Installed = true
  local dl0 = G.drawLink
  function G:drawLink(lk, tint, ...)
    local t = not M.disabled and T(self)
    local go = self.gameOver
    local D = require("src.zelda.alttp.Death149")
    if t and go and not go.revive105 and lk == self.link and not tint and D.T(self) and not D.disabled then
      local c = D.callOf(go)
      if t.calls[c] then
        local spr = self.shadowSprites and self:shadowSprites()
        if spr then
          local lower = self.interior and self.interior.lower or false
          local x = lk.x - self.cam.x + t.dx
          local y = lk.y - self.cam.y + t.dy
          pcall(spr.oam, spr, x, y, t.char, M.flagsFor(t, lower), 2)
          self.spin150Draws = (self.spin150Draws or 0) + 1
        end
      end
    end
    return dl0(self, lk, tint, ...)
  end
end

return M
