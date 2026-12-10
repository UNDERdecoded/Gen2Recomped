-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 104: A LIGHT WORLD DEATH CONTINUES AT THE STARTING POINT.
--
-- Death_Func15 (GBA 0x080B128C; zelda3 0x09F50F): outdoors -- and indoors
-- outside a palace, or with Zelda following -- player_is_indoors is cleared
-- and death_var4 keeps the health; the continue then runs Module05_LoadFile.
-- Its Light World branch: with sram_progress_indicator < 2 or
-- which_starting_point 5 (the old man's cave) the file loads at the starting
-- point (LoadDungeonRoomRebuildHUD); otherwise the location menu: message
-- 0x184 (0x185 once the mirror is owned, link_item_mirror == 2) and module
-- 0x1B, Module1B_SpawnSelect (GBA 0x0806BD04): which_starting_point =
-- kLocationMenuStartPos[choice - 1] (the GBA's choice byte +0x1AE2 counts
-- from 1: `subs r0, #1` at 0x0806BD1C; table via `ldr r3` at 0x0806BD14),
-- the starting point loaded, the old which_starting_point put back.
--
-- The port continued an outdoor Light World death where Link fell (round 7
-- OURS); the Dark World half is Save103's (the pyramid). Now: outdoors in the
-- Light World (and indoors where Escape's continue already used the starting
-- point) the menu or the starting point as above. The table is read at
-- import (refused, old behaviour, on a code mismatch).
-- OURS: the message's choice box is the port's text box (Text.lua); the
-- progress level is progress.sramProgress, else 2 once escaped (Zelda in
-- the sanctuary), 1 with the sword, 0.

local bit = require("bit")
local band = bit.band

local M = { NAME = "death104" }

M.CODE = {
  tab = 0x0806BD14,       -- ldr r3, =kLocationMenuStartPos
  choice = 0x0806BD16,    -- ldr r6, =0x1AE2 (choice_in_multiselect_box)
  subs = { 0x0806BD1C, 0x3801 },   -- subs r0, #1
}
M.MSG, M.MSG_MIRROR = 0x184, 0x185
M.OLD_MAN = 5

local function off(a) return a - 0x08000000 end
local function litOf(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u16(off(la)) + rom:u16(off(la) + 2) * 65536
end
M.litOf = litOf

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local p = litOf(rom, C.tab)
  local ok = (p ~= nil and p >= 0x08000000 and litOf(rom, C.choice) == 0x1AE2 and rom:u16(off(C.subs[1])) == C.subs[2]) == true
  check(ok, "Module1B_SpawnSelect (kLocationMenuStartPos)")
  if not ok then return {} end
  local tab = rom:bytesU8(off(p), 3)
  check(tab[1] == 0 and tab[2] ~= tab[1], "kLocationMenuStartPos")
  return { startPos = tab }
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.startPos and t
end
M.T = T

-- sram_progress_indicator as the port keeps it
function M.progressLevel(p)
  p = p or {}
  local v = tonumber(p.sramProgress)
  if v then return v end
  if p.escaped or p.zelda == 2 then return 2 end
  if p.sword then return 1 end
  return 0
end

-- link_item_mirror == 2 (the receipt 0x1A's byte, Menu.RECEIPT_SLOT from the GBA's give tables)
local function mirror(game)
  local Mn = require("src.zelda.alttp.Menu")
  local s = Mn.RECEIPT_SLOT and Mn.RECEIPT_SLOT[0x1A]
  if not s then return false end
  local ok, inv = pcall(Mn.inventory, game)
  return ok and inv[0x1F + s[1]] == 2
end

-- the continue after the game over's last frame: true when this module took it
function M.continueAt(game)
  local t = T(game)
  if not t or M.disabled then return false end
  local p = game.progress or {}
  local sp = p.startPoint or 0
  if M.progressLevel(p) < 2 or sp == M.OLD_MAN or not game.showMessage then
    -- indoors Escape's continue already loaded the starting point (or the entrance)
    if game.interior and not game.deathOutdoors104 then return false end
    game:enterStart(sp, game.interior and game.interior.entranceId)
    M.starts = (M.starts or 0) + 1
    return true
  end
  local msg = mirror(game) and M.MSG_MIRROR or M.MSG
  if not game:showMessage(msg) then
    game:enterStart(sp, game.interior and game.interior.entranceId)
    return true
  end
  game.spawnSelect104 = true
  game.onTextDone = function(g)
    g.spawnSelect104 = nil
    local c = (g.lastChoice or 0) + 1
    local pick = t.startPos[c] or sp
    -- Module1B_SpawnSelect: the chosen point is loaded, which_starting_point put back
    g:enterStart(pick, g.interior and g.interior.entranceId)
    g.progress.startPoint = sp
    M.picks = (M.picks or 0) + 1
    M.lastPick = pick
  end
  M.menus = (M.menus or 0) + 1
  return true
end

function M.install(G)
  if G.death104Installed then return end
  G.death104Installed = true
  -- Module05 / Module1B: the menu on its own (EraseTileMaps, TM = BG3 only): black under the text
  local dr0 = G.draw
  function G:draw(...)
    if self.spawnSelect104 and self.textBox and not self.headless and love and love.graphics then
      love.graphics.clear(0, 0, 0, 1)
      -- a zoomed / widescreen field: the text comes with the overlay (drawOverlay below)
      if self.drawText and not self.zoomOverlay then self:drawText() end
      return
    end
    return dr0(self, ...)
  end
  local ov0 = G.drawOverlay
  if ov0 then
    function G:drawOverlay(...)
      if self.spawnSelect104 and self.textBox then
        if self.drawText then self:drawText() end
        return
      end
      return ov0(self, ...)
    end
  end
  local go0 = G.updateGameOver
  if not go0 then return end
  function G:updateGameOver(...)
    local go = self.gameOver
    local last = go and (go.t or 0) + 1 >= (G.GAMEOVER_FRAMES or 96)
    local lw = self.link and self.link.world ~= "dw"
    local outdoors = not self.interior
    local inside = self.interior
    local palace = inside and inside.entrance and inside.entrance.palace or 0xFF
    local zelda = self.progress and self.progress.zelda == 1
    local r = go0(self, ...)
    if last and lw and not self.gameOver and T(self) and not M.disabled then
      -- outdoors, or indoors where the cartridge clears player_is_indoors (no palace / Zelda following)
      if outdoors or palace == 0xFF or zelda then
        self.deathOutdoors104 = outdoors
        M.continueAt(self)
        self.deathOutdoors104 = nil
        self.continues104 = (self.continues104 or 0) + 1
      end
    end
    return r
  end
end

return M
