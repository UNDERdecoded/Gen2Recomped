-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 148: THE ITEM MENU FRAME BY FRAME (the menu audit).
--
-- Traced: module 0x0E submodule 1 (0x080AA808) run a frame at a time in a
-- scratch FrontRun on made-up inventories and key scripts, next to Menu.lua
-- (scratch menu148.lua): the state (+0xA4C), the slide (+0x95A, - 8 a frame
-- to 0xFF48 and + 8 back to 0 -> 4), the cursor (+0xA4E), the blink counter
-- (+0xA53: + 1 a choose frame, 0x10 on a move), the sounds (0x43 open, 0x45
-- move, 0x44 close) and the slot jumps agree frame for frame. Two things did
-- not:
--   * the brackets. The chosen-item routine 0x080A9FCC (called by state 2,
--     `bl` 0x080A9EE6, and by every cursor move) queues, after the old
--     brackets' clear, the new brackets ON (the words via the literals of
--     0x080AA0DC / 0x080AA0E6 / 0x080AA0FE / 0x080AA108) round the chosen
--     slot. So the brackets are on the screen from state 2: through the whole
--     slide down and the frame of state 4. The port drew them only from the
--     first choose frame (Menu.drawCursor in state 5): 24 frames without.
--   * the equipped item. State 6 (the state table at the literal of 0x080AA816,
--     entry 6) rebuilds the HUD (0x080AA8BC: +0x9AE + 1) and stores the chosen
--     item at +0x178C (the literal of 0x080AA942) on its own frame, before the
--     slide up; the port took the chosen item when the slide had ended.
-- Now: Menu.drawSelected also puts the brackets on round the chosen slot (the
-- old ones cleared, as 0x080A9FCC's queue does); state 6 sets the chosen item.
-- OURS: the HUD's own layer during the slides (the port draws the menu in its
-- place while the menu is up) is not compared here.

local M = { NAME = "menu148" }

M.SITES = {
  state2Call = 0x080A9EE6, selected = 0x080A9FCC,
  brackets = { 0x080AA0DC, 0x080AA0E6, 0x080AA0FE, 0x080AA108 },
  table = 0x080AA816, state6 = 0x080AA921, equipLit = 0x080AA942,
}

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local S = M.SITES
  local t = { brackets = {} }
  for k, a in ipairs(S.brackets) do t.brackets[k] = F.lit(rom, a) end
  local tab = F.lit(rom, S.table)
  local ok = F.blTarget(rom, S.state2Call) == S.selected and tab ~= nil
    and rom:u32(tab - 0x08000000 + 6 * 4) == S.state6 and F.lit(rom, S.equipLit) == 0x178C
  for k = 1, 4 do
    local w = t.brackets[k]
    ok = ok and w ~= nil and w < 0x10000 and w ~= 0x80F5
  end
  if check then check(ok == true, "menu148: the chosen-item routine's brackets and state 6's equip (call / literals / table entry checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local BLANK = 0x80F5   -- the cleared bracket word (Menu.drawCursor's)

-- the brackets' four spots round a slot's map offset (Menu.drawCursor's order)
local SPOTS = { -2, 0x3E, 4, 0x44 }

function M.brackets(menu, t, old)
  if old and old >= 1 and old ~= menu.cur then
    local p = menu:gridPos(old)
    for _, o in ipairs(SPOTS) do menu:put(p + o, BLANK) end
  end
  if (menu.cur or 0) < 1 then return end
  local p = menu:gridPos(menu.cur)
  for k, o in ipairs(SPOTS) do menu:put(p + o, t.brackets[k]) end
end

function M.install(G)
  if G.menu148Installed then return end
  G.menu148Installed = true
  local Menu = require("src.zelda.alttp.Menu")
  if Menu.menu148 then return end
  Menu.menu148 = true
  local ds0 = Menu.drawSelected
  function Menu:drawSelected(...)
    local r = ds0(self, ...)
    local t = not M.disabled and T(self.game)
    if t then
      M.brackets(self, t, self.sel148)
      self.sel148 = self.cur
    end
    return r
  end
  local up0 = Menu.update
  function Menu:update(input, ...)
    local st = self.state
    local r = up0(self, input, ...)
    if st == 6 and not M.disabled and T(self.game) and self.game and self.game.progress then
      self.game.progress.curItem = self.cur   -- state 6: the chosen item stored on its own frame (+0x178C)
      self.equip148 = (self.equip148 or 0) + 1
    end
    return r
  end
end

return M
