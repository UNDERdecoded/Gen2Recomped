-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 150: ONLY LINK'S OBJ DURING THE GAME OVER (no sprites, no ancillas:
-- the bed's blanket over the red in a house death).
--
-- Traced (scratch r150 kit):
--   * The main loop (0x08068310..): on its normal path `bl` 0x080692D4
--     (0x0806837E) refills the whole OAM buffer 0x03002780 with the hidden
--     entry at the literal of 0x080692D8 before the task (the module
--     dispatcher 0x0806BE78) runs: an OBJ shows only on a frame its owner
--     puts it there again.
--   * Module 0x12 (0x080B1728) runs its state and then 0x080A3EE0 (LinkOam)
--     only: run in FrontRun for 330 frames (lua150/anc150.lua) it never
--     reaches Sprite_Main (0x080C1B40) nor Ancilla_Main (0x080C171C /
--     0x080C172C), so from its first frame no sprite, follower, drop or
--     ancilla (the blanket is ancilla slot 0, Bed142) is drawn -- Link (and
--     the module's own letters / fairy / step-13 OBJ) alone.
-- Found: the port kept drawing the room's actors, drops, carried / thrown
-- objects and the bed's blanket through the whole game over, and Death148's
-- sprites-only pass drew them again over the red (the blanket over the
-- red / black in a house death).
-- Now: while a game over runs (not the bottled fairy's revival, Revive105)
-- the actors, overworld actors, drops, the carried / thrown object, the
-- chest receipt and the blanket are not drawn; Link is.
-- OURS: the runtime's online peers stay drawn (not cartridge OBJ).
-- No ROM data: the routines' sites are checked at import (bl targets).

local M = { NAME = "go150" }

M.SITES = { clearCall = 0x0806837E, clear = 0x080692D4, dispatch = 0x0806BE78, entry = 0x080B1728, linkOamCall = 0x080B1744, linkOam = 0x080A3EE0 }

function M.extract(rom, R, check)
  if not (rom and rom.data) then if check then check(false, "go150: no ROM") end return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local S = M.SITES
  local ok = F.blTarget(rom, S.clearCall) == S.clear and F.blTarget(rom, S.linkOamCall) == S.linkOam
    and F.lit(rom, S.clear + 2) == 0x03002780
  if check then check(ok == true, "go150: the main loop's OAM clear and module 0x12's LinkOam call (bl targets / literal checked)") end
  if not ok then return {} end
  return { ok = true }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- a game over runs (module 0x12): only Link's OBJ
function M.on(game)
  local go = game.gameOver
  return not M.disabled and go ~= nil and not go.revive105 and T(game) ~= nil
end

function M.install(G)
  if G.go150Installed then return end
  G.go150Installed = true
  local function skip(name)
    local f0 = G[name]
    if not f0 then return end
    G[name] = function(self, ...)
      if M.on(self) then self.go150Skips = (self.go150Skips or 0) + 1; return end
      return f0(self, ...)
    end
  end
  for _, n in ipairs({ "drawActors", "drawDrops", "drawOwActors", "drawCarried", "drawThrown", "drawReceipt" }) do skip(n) end
  -- the blanket (Bed142 draws it with Link)
  local dl0 = G.drawLink
  function G:drawLink(lk, tint, ...)
    if lk == self.link and M.on(self) and rawget(self, "blanket142") then
      local bl = self.blanket142
      self.blanket142 = nil
      local ok, r = pcall(dl0, self, lk, tint, ...)
      self.blanket142 = bl
      if not ok then error(r, 0) end
      self.go150Blanket = (self.go150Blanket or 0) + 1
      return r
    end
    return dl0(self, lk, tint, ...)
  end
end

return M
