-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 126: THE HUD'S RUPEES COUNT TOWARD THE TOTAL.
--
-- The cartridge keeps two rupee words: the goal (the literal of 0x080A7284,
-- what a purchase or a pick-up changes; the port's stats.rupees) and the
-- shown count (the literal of 0x080A7280). Hud_RefillLogic (0x080A7228, run
-- once a frame by 0x080AA6D8 from the play modules) steps the shown count one
-- toward the goal (`adds r0, r1, #1` 0x080A72AC with the cap of the literal
-- of 0x080A72B2, `subs r0, r1, #1` 0x080A72C4) and plays sound `movs r0, #n`
-- 0x080A72EC on every `movs r0, #7` (0x080A72E4) + 1 th counted frame (the
-- delay field, the literal of 0x080A72DA, cleared when they are equal). The
-- HUD's digits (0x080A7658: the literal there) are the SHOWN count; their
-- full-purse colour (0x080A7660) tests the GOAL against the cap.
-- **Found**: the port's HUD drew stats.rupees -- the new total at once (the
-- count and its sound already ran, Music34's hudFrame, but only for the
-- sound). Now the HUD's rupee digits are Music34's shown count while it
-- runs; the full colour stays on the goal. The step, mask, sound and cap
-- Music34 uses are checked against these sites at import.
-- Hud_RefillLogic is called (through 0x080AA6D8) from the play modules'
-- frames, the refill routines of modules 0x13 / 0x15 / 0x16 and two item-menu
-- steps (the table at the literal of 0x080B172A) -- not from the message
-- module: the count waits for a text (Music34 already), and so do the bomb /
-- arrow fillers of the same routine (0x080A72F4 / 0x080A7316). **Found**:
-- Receipt52's fillers ran under a text (the bomb shop's bag filled during
-- its thanks text); now they wait.

local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = { NAME = "rupee126" }

M.SITES = {
  shownLit = 0x080A7280, goalLit = 0x080A7284, inc = 0x080A72AC, capLit = 0x080A72B2, dec = 0x080A72C4,
  delayLit = 0x080A728E, delayLit2 = 0x080A72DA, mask = 0x080A72E4, sound = 0x080A72EC,
  hudShown = 0x080A7658, hudGoal = 0x080A7660, hudCap = 0x080A7664,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

local function off(a) return a - 0x08000000 end
-- adds / subs rd, rn, #imm3 -> imm3, rn
local function addSub3(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFE00) ~= op then return nil end
  return band(bit.rshift(h, 6), 7), band(bit.rshift(h, 3), 7)
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local shown, goal = lit(rom, S.shownLit), lit(rom, S.goalLit)
  local inc, incR = addSub3(rom, S.inc, 0x1C00)
  local dec, decR = addSub3(rom, S.dec, 0x1E00)
  local t = {
    cap = lit(rom, S.capLit), mask = imm8(rom, S.mask, 0xFF00, 0x2000), sound = imm8(rom, S.sound, 0xFF00, 0x2000),
    step = inc,
  }
  local ok = shown and goal and shown ~= goal and inc and dec and inc == dec and incR == decR
    and t.cap and t.cap == lit(rom, S.hudCap) and t.mask and t.sound
    and lit(rom, S.delayLit) == lit(rom, S.delayLit2)
    and lit(rom, S.hudShown) == shown and lit(rom, S.hudGoal) == goal
  -- the sound is the one Music34 plays for the count
  local MU = require("src.zelda.alttp.Music34")
  ok = ok and MU.SOUND and MU.SOUND.rupeeCount == S.sound
  if not ok then check(false, "rupee126: Hud_RefillLogic's rupee count and the HUD's shown word") return {} end
  check(true, "rupee126: Hud_RefillLogic's rupee count and the HUD's shown word")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.cap and t
end
M.T = T
-- Music34's count follows the cartridge's (one a frame, a sound every 8th)
local function matches(t) return t.step == 1 and t.mask == 7 end
local function on(game) local t = T(game) return not M.disabled and t ~= nil and matches(t) end

-- the shown count (nil: the goal)
function M.shown(game)
  if not on(game) then return nil end
  if game.state ~= "play" and game.state ~= "room" then return nil end
  local v = game.mus34Rupees
  local g = game.stats and game.stats.rupees
  if v == nil or g == nil or v == g then return nil end
  return v
end

-- the HUD words with the rupee digits of the shown count (the goal's full colour)
function M.patch(ui, words0, st, shown, cap)
  local proxy = setmetatable({ rupees = shown }, { __index = st })
  local w = words0(ui, proxy)
  local full = (st.rupees or 0) >= cap
  local at = ui.at and ui.at.rupees
  if at then
    for i = 0, 2 do
      local v = w[at + i + 1]
      if v then w[at + i + 1] = bor(band(v, 0x7FFF), full and 0x8000 or 0) end
    end
  end
  return w
end

function M.install(G)
  if G.rupee126Installed then return end
  G.rupee126Installed = true
  local Hud = require("src.zelda.alttp.Hud")
  local words0 = Hud.words
  function Hud.words(ui, st)
    local p = M.pending
    if p and st then
      M.pending = nil
      return M.patch(ui, words0, st, p.shown, p.cap)
    end
    return words0(ui, st)
  end
  -- the bomb / arrow fillers are the same routine's (0x080A72F4 / 0x080A7316): they wait for a text too
  local R52 = require("src.zelda.alttp.Receipt52")
  local rf0 = R52.refill
  if rf0 then
    function R52.refill(game, ...)
      if game and game.textBox and not M.disabled and T(game) then
        game.fillHeld126 = (game.fillHeld126 or 0) + 1
        return
      end
      return rf0(game, ...)
    end
  end
  local hud0 = G.drawHud
  if hud0 then
    function G:drawHud(...)
      local s = M.shown(self)
      M.pending = s and { shown = s, cap = T(self).cap } or nil
      if s then self.rupeeShownFrames126 = (self.rupeeShownFrames126 or 0) + 1 end
      local r = hud0(self, ...)
      M.pending = nil
      return r
    end
  end
end

return M
