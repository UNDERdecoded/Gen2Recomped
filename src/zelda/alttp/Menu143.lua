-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 143: THE ITEM MENU'S AND THE WORLD MAP'S SOUNDS (the menu audit).
--
-- Traced on the GBA: the item menu (module 0x0E submodule 1, 0x080AA808, its
-- state table at the literal of 0x080AA816):
--   state 0 0x080AABC0 (load the map): `movs r0, #n` 0x080AABE8, `bl`
--     0x0812A324 -- the opening sound;
--   state 4 0x080A9F5C (nothing owned): a held key -> state 6 with `movs r0,
--     #n` 0x080A9FAE;
--   state 5 0x080AA4F8 (choose): a new A / B / SELECT (& `movs r0, #7`
--     0x080AA50C) -> the next state with `movs r0, #n` 0x080AA522 -- the
--     closing sound; a moved cursor `movs r0, #n` 0x080AA664 (Music34's).
-- The port (Sfx r33) played the closing sound's id when the menu OPENED (its
-- "menuOpen" site is 0x080AA522, "OURS: by its place") and nothing when it
-- closed.
-- The world map (submodule 7, 0x080B33C8): the load plays `movs r0, #n`
-- 0x080B1D6A; the zoom switch (a new +0x546 & `movs r0, #0x70` 0x080B200E
-- after the wait +0x9EA) `movs r0, #n` 0x080B2016; the way out `movs r0, #n`
-- 0x080B2276. The port's map made no sound.
-- Now: the item menu opens with state 0's id and closes with state 4 / 5's;
-- the world map sounds its opening, each zoom switch and its closing.
-- OURS: the sounds start on the port's frame of the change (the map's
-- closing at B, the cartridge's after its own way out).

local M = { NAME = "menu143" }

M.SITES = {
  menuTable = 0x080AA816, open = 0x080AABE8, openCall = 0x080AABEA, empty = 0x080A9FAE, emptyCall = 0x080A9FB0,
  close = 0x080AA522, closeCall = 0x080AA524, closeKeys = 0x080AA50C, move = 0x080AA664,
  state0 = 0x080AABC1, state4 = 0x080A9F5D, state5 = 0x080AA4F9,
  mapOpen = 0x080B1D6A, mapOpenCall = 0x080B1D6E, mapZoomKeys = 0x080B200E, mapZoom = 0x080B2016, mapZoomCall = 0x080B201A,
  mapClose = 0x080B2276, mapCloseCall = 0x080B227A, player = 0x0812A324,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end
local MOVS0 = 0x2000

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  t.open = imm8(rom, S.open, 0xFF00, MOVS0)
  t.close = imm8(rom, S.close, 0xFF00, MOVS0)
  t.move = imm8(rom, S.move, 0xFF00, MOVS0)
  t.closeKeys = imm8(rom, S.closeKeys, 0xFF00, MOVS0)
  t.mapOpen = imm8(rom, S.mapOpen, 0xFF00, MOVS0)
  t.mapZoom = imm8(rom, S.mapZoom, 0xFF00, MOVS0)
  t.mapClose = imm8(rom, S.mapClose, 0xFF00, MOVS0)
  local zk = imm8(rom, S.mapZoomKeys, 0xFF00, MOVS0)
  local empty = imm8(rom, S.empty, 0xFF00, MOVS0)
  local ok = t.open and t.close and t.move and t.closeKeys and t.mapOpen and t.mapZoom and t.mapClose and zk and empty
    and true or false
  ok = ok and empty == t.close and t.open ~= t.close and t.move ~= t.close
  for _, a in ipairs({ S.openCall, S.emptyCall, S.closeCall, S.mapOpenCall, S.mapZoomCall, S.mapCloseCall }) do
    if ok and blTarget(rom, a) ~= S.player then ok = false end
  end
  if ok then
    local tb = lit(rom, S.menuTable)
    ok = tb ~= nil
    ok = ok and rom:u32(off(tb)) == S.state0 and rom:u32(off(tb) + 4 * 4) == S.state4 and rom:u32(off(tb) + 5 * 4) == S.state5
  end
  if check then check(ok == true, "menu143: the item menu's / world map's sounds (immediates / calls / the state table checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local function snd(game, id, ev) require("src.zelda.alttp.Text143").snd(game, id, ev) end

function M.install(G)
  if G.menu143Installed then return end
  G.menu143Installed = true
  -- the item menu's opening: state 0's id in place of Sfx's (which was the closing id)
  local Sfx = require("src.zelda.alttp.Sfx")
  if not Sfx.menu143 then
    Sfx.menu143 = true
    local play0 = Sfx.play
    Sfx.play = function(game, ev, arg)
      local t = ev == "menuOpen" and not M.disabled and T(game)
      if t then
        game.menu143Opens = (game.menu143Opens or 0) + 1
        return Sfx.start(game, t.open, "menuOpen")
      end
      return play0(game, ev, arg)
    end
  end
  -- the closing: state 4 / 5 -> 6
  local um0 = G.updateMenu
  function G:updateMenu(...)
    local mn = self.menu
    local st0 = mn and mn.state
    local r = um0(self, ...)
    local t = not M.disabled and T(self)
    if t and mn and (st0 == 4 or st0 == 5) and mn.state == 6 then
      self.menu143Closes = (self.menu143Closes or 0) + 1
      snd(self, t.close, "menuClose")
    end
    return r
  end
  -- the world map
  local oo0 = G.openOwMap
  function G:openOwMap(...)
    local r = oo0(self, ...)
    local t = not M.disabled and T(self)
    if t and self.owmap then snd(self, t.mapOpen, "mapOpen") end
    return r
  end
  local uo0 = G.updateOwMap
  function G:updateOwMap(...)
    local om = self.owmap
    local z0 = om and om.flags
    local r = uo0(self, ...)
    local t = not M.disabled and T(self)
    if t and om then
      if om.done then snd(self, t.mapClose, "mapClose")
      elseif om.flags ~= z0 then snd(self, t.mapZoom, "mapZoom") end
    end
    return r
  end
end

return M
