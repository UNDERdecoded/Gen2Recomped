-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 150: THE HOOKSHOT'S WALL-HIT SPARK (ancilla 6), DRAWN.
--
-- Traced (scratch r150 kit, py145/tdis.py):
--   * The hook's wall turn (0x0811CE8C..0x0811CE92, Hook149) adds it with
--     +0x1784 & 3 clear: AncillaAdd 0x080AC1E0 -> the allocator with type
--     `movs r1, #6` (0x080AC1F6); the new ancilla's stage +0xE29 = 0 (the
--     allocator's result), its timer +0x1832 = `movs r1, #1` (0x080AC21C);
--     its spot = the hook's (0x080ABAD4) + the u16 tables at the literals of
--     0x080AC238 (y) / 0x080AC256 (x) by the hook's direction (+0xE3D).
--   * Ancilla 6 (the handler table 0x081717C4, entry 5 = 0x0811BEB1): the
--     timer - 1; when it turns negative the stage + 1 -- at `cmp r0, #5`
--     (0x0811BEE6) it ends -- and the timer is 1 again; drawn through
--     0x0811C17C (`bl` 0x0811BECE / 0x0811BF08), the routine Wall110 ported
--     for the sword's wall tap (stage * 4 entries of its char / flags / y / x
--     tables, the floor's OAM priority): this spark is its stages 0..4.
--   * The executor runs the ancillas from slot 9 down (0x080C172C), the
--     allocator gives the highest free slot of 4..0: the spark's slot is
--     below the hook's, so it runs (and is drawn) on the frame it is added.
-- Found: the port played the wall-hit sound (Hook149) but drew no spark
-- (r149 OURS).
-- Now: the spark at the hook's spot + the tables, stage 0 on the turn's
-- frame, then two frames a stage, gone at stage 5 (9 frames drawn).
-- OURS: drawn over the sprites under the HUD (as Wall110); one spark at a
-- time; a hook added when slots above it were taken (spark above the hook)
-- would run a frame later on the cartridge.

local bit = require("bit")
local band = bit.band

local M = { NAME = "spark150" }

M.SITES = {
  add = 0x080AC1E0, typeImm = 0x080AC1F6, timerImm = 0x080AC21C, yLit = 0x080AC238, xLit = 0x080AC256,
  table = 0x081717C4, handler = 0x0811BEB0, endCmp = 0x0811BEE6, draw1 = 0x0811BECE, draw2 = 0x0811BF08, drawFn = 0x0811C17C,
  timerLit = 0x0811BEBA, stageLit = 0x0811BEDC,
}

function M.extract(rom, R, check)
  if not (rom and rom.data) then if check then check(false, "spark150: no ROM") end return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
  local S = M.SITES
  local t = {}
  t.type = imm8(rom, S.typeImm, 0xFF00, 0x2100)
  t.timer0 = imm8(rom, S.timerImm, 0xFF00, 0x2100)
  t.stageEnd = imm8(rom, S.endCmp, 0xFF00, 0x2800)
  local yl, xl = lit(rom, S.yLit), lit(rom, S.xLit)
  local ok = t.type and t.timer0 and t.stageEnd and yl and xl
    and rom:u32(S.table - 0x08000000 + (t.type - 1) * 4) == S.handler + 1
    and blTarget(rom, S.draw1) == S.drawFn and blTarget(rom, S.draw2) == S.drawFn
    and lit(rom, S.timerLit) == 0x1832 and lit(rom, S.stageLit) == 0xE29
  if ok then
    t.offY, t.offX = {}, {}
    for i = 0, 3 do
      local y, x = rom:u16(yl - 0x08000000 + i * 2), rom:u16(xl - 0x08000000 + i * 2)
      t.offY[i] = y >= 0x8000 and y - 0x10000 or y
      t.offX[i] = x >= 0x8000 and x - 0x10000 or x
      ok = ok and math.abs(t.offY[i]) < 32 and math.abs(t.offX[i]) < 32
    end
    ok = ok and t.stageEnd > 0 and t.stageEnd <= 8
  end
  if check then check(ok == true, "spark150: the hookshot's wall-hit ancilla (type, timer, stage end, spot tables, handler / draw calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the spark at the hook's spot (stage 0, its first frame already run)
function M.start(t, a)
  local d = a.dir or 0
  local s = { stage = 0, timer = t.timer0, x = a.x + (t.offX[d] or 0), y = a.y + (t.offY[d] or 0), lower = a.lower and true or false }
  M.step(t, s)
  return s
end

-- one frame of ancilla 6: false once it ended
function M.step(t, s)
  s.timer = s.timer - 1
  if s.timer < 0 then
    s.stage = s.stage + 1
    if s.stage >= t.stageEnd then return false end
    s.timer = 1
  end
  return true
end

local function cartCam(game)
  if game.state == "room" and game.interior then return game.roomCam end
  return game.coreCam or game.cam
end

function M.draw(game)
  local s, t = game.spark150, T(game)
  local W = require("src.zelda.alttp.Wall110")
  local tw = W.T(game)
  if not (s and t and tw) or M.disabled then return end
  if require("src.zelda.alttp.Go150").on(game) then return end   -- (module 0x12 runs no ancillas, Go150)
  local cam = cartCam(game)
  if not cam then return end
  local x, y = s.x - cam.x, s.y - cam.y
  if x < -16 or x > 256 or y < -16 or y > 240 then return end
  local spr = game.shadowSprites and game:shadowSprites()
  if not spr then return end
  for _, o in ipairs(W.oams(tw, s.stage, x, y, s.lower)) do
    pcall(spr.oam, spr, o[1], o[2], o[3], o[4], 0)
  end
  game.spark150Draws = (game.spark150Draws or 0) + 1
end

function M.install(G)
  if G.spark150Installed then return end
  G.spark150Installed = true
  local up0 = G.update
  function G:update(...)
    local t = not M.disabled and T(self)
    local st0 = self.state
    local had = self.spark150
    local r = up0(self, ...)
    if not t then return r end
    -- the running spark's frame (not on the frame it was added)
    local s = self.spark150
    if s and s == had then
      if self.state ~= st0 or not (self.state == "play" or self.state == "room") or not M.step(t, s) then self.spark150 = nil end
    end
    -- a wall turn this frame (Hook149 marked the hook, its sound id = R14 & 3 clear): the spark
    local last = self.hook149Last
    if self.anc and last and last.id then
      for _, a in ipairs(self.anc) do
        if a.kind == "hook" and a.hit149 and not a.spark150 then
          a.spark150 = true
          self.spark150 = M.start(t, a)
          self.spark150Starts = (self.spark150Starts or 0) + 1
        end
      end
    end
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.spark150 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
end

return M
