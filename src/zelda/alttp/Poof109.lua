-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 109 (r102 102.7): THE PROJECTILE POOF AND THE BOSS POOF.
--
--   * THE PROJECTILE POOF. A blocked arrow / a broken javelin (sprite 0x1B,
--     Troop102) goes to state 6 (Sprite_ScheduleForBreakage, 0x1F frames):
--     SpriteDeath_MainEx runs its routine (the ricochet) while the delay is
--     >= 10 and draws SpriteDeath_DrawPoof over it every frame -- the death
--     puff's 4 OAMs of kPerishOverlay from i = ((delay & 0x1C) ^ 0x1C) + 3
--     down, 4 px up / left for a small sprite (flags3 & 0x20). Troop102 ran
--     the ricochet but drew only the arrow; now the poof is drawn with it
--     (Effects.lua's tables, the same routine as a killed sprite's puff).
--   * THE BOSS POOF. SpawnBossPoof (0x08100840) spawns sprite 0xCE with
--     sprite_A 1 at (x + 16, y + 40), delay 0x2F: Blind's poof (ThievesTown:
--     graphics kBlind_Gfx0[delay >> 3] = 15.., drawn from kBlindPoof_Dmd,
--     gone at delay 0). ThievesTown spawns it for Blind; Phantom Ganon's two
--     poofs (Ganon100, 0x080EE9FE / 0x080EEA04) were the port's death puff --
--     now the same Blind poof, as the cartridge (M.boss, asked by Ganon100).
--
-- No new ROM reads (Effects' kPerishOverlay, ThievesTown's poof tables,
-- Ganon100's poof offsets / delay are already imported).
-- OURS: the boss poof is drawn above the room's sprites (its OAM slot order
-- against the bat is not kept).

local bit = require("bit")
local band, bxor, rshift = bit.band, bit.bxor, bit.rshift

local M = { NAME = "poof109" }

function M.extract() return {} end

-- SpriteDeath_DrawPoof's 4 OAMs for delay at the sprite's screen spot (x, y
-- with z taken off): { { x, y, char, flags }, ... } (char 0 = no OAM)
function M.perishOams(fx, delay, x, y, small)
  local r12 = small and 4 or 0
  local ox, oy = x - r12, y - r12
  local out = {}
  local i = bxor(band(delay, 0x1C), 0x1C) + 3
  for _ = 3, 0, -1 do
    local k = i + 1
    local ch = fx.perishChar[k] or 0
    if ch ~= 0 then
      out[#out + 1] = { ox + (fx.perishX[k] or 0), oy + (fx.perishY[k] or 0), ch, fx.perishFlags[k] or 4 }
    end
    i = i - 1
  end
  return out
end

-- the arrow / javelin in state 6 (Troop102: st ~= the flight state)
local function projectilePoof(spr, a, x, y)
  local t = spr.data and spr.data.t and spr.data.t.troop102
  local fx = spr.data and spr.data.roomIdx and spr.data.roomIdx.combat and spr.data.roomIdx.combat.fx
  if not (t and fx and a.arrow102 and a.st and a.st ~= t.aState) then return end
  local f3 = spr.info and spr.info.flags3 and spr.info.flags3[a.type + 1] or 0
  local zy = (a.zdraw102 and (a.z or 0)) or 0
  for _, o in ipairs(M.perishOams(fx, a.delay or 0, x, y - zy, band(f3, 0x20) ~= 0)) do
    spr:oam(o[1], o[2], o[3], o[4], 0)
  end
  M.projectilePoofs = (M.projectilePoofs or 0) + 1
end

-- ------------------------------------------------------------ the boss poof
local function thieves(game)
  local d = game.data and game.data.t and game.data.t.d26
  local tb = d and d.thieves
  return tb and tb.gfx0 and tb.poof and tb.poofOff and tb
end

-- SpawnBossPoof at the spot (x, y) already offset; false when the tables are missing
function M.boss(game, x, y, lower, delay)
  if M.disabled or not thieves(game) then return false end
  game.poofs109 = game.poofs109 or {}
  local p = { x = x, y = y, lower = lower, delay = delay or 0x2F, gfx = 15, fresh = true,
              room = game.interior and game.interior.room }
  game.poofs109[#game.poofs109 + 1] = p
  game.bossPoofs109 = (game.bossPoofs109 or 0) + 1
  return p
end

-- one frame of the poofs (Sprite timers, then the 0xCE A 1 routine)
function M.step(game)
  local list = game.poofs109
  if not list then return end
  local tb = thieves(game)
  local room = game.interior and game.interior.room
  for i = #list, 1, -1 do
    local p = list[i]
    if p.room ~= room or not tb then table.remove(list, i)
    elseif p.fresh then p.fresh = nil
    else
      p.delay = p.delay - 1
      if p.delay <= 0 then table.remove(list, i)
      else p.gfx = tb.gfx0[rshift(p.delay, 3) + 1] or p.gfx end
    end
  end
  if #list == 0 then game.poofs109 = nil end
end

function M.draw(game)
  local list = game.poofs109
  local tb = thieves(game)
  if not (list and tb) then return end
  local spr = game.shadowSprites and game:shadowSprites()
  if not (spr and spr.drawDmd) then return end
  local cam = (game.state == "room" and game.interior and game.roomCam) or game.cam
  if not cam then return end
  -- OURS: the type's name-table bit (flags3 0xCE & 1) is left out, so the poof's own page-1 chars stay page 1
  local f = band(spr.info and spr.info.flags3 and spr.info.flags3[0xCE + 1] or 0, 0x0E)
  for _, p in ipairs(list) do
    local j = (p.gfx or 15) - 15
    local o0, o1 = tb.poofOff[j], tb.poofOff[j + 1]
    if j >= 0 and o0 and o1 then
      pcall(spr.drawDmd, spr, p, tb.poof, o0, o1 - o0, p.x - cam.x, p.y - cam.y, f)
      game.bossPoofDraws109 = (game.bossPoofDraws109 or 0) + 1
    end
  end
end

function M.install(G)
  if G.poof109Installed then return end
  G.poof109Installed = true
  local TR = require("src.zelda.alttp.Troop102")
  local d0 = TR.draw
  TR.draw = function(spr, a, x, y, ...)
    local r = d0(spr, a, x, y, ...)
    if r and a.arrow102 and not M.disabled then pcall(projectilePoof, spr, a, x, y) end
    return r
  end
  local up0 = G.update
  function G:update(dt)
    local r = up0(self, dt)
    if self.poofs109 then M.step(self) end
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.poofs109 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
end

return M
