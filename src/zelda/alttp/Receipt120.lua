-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 120: WHAT THE ITEM RECEIPT FREEZES (sprites yes, ancillae no).
--
-- Traced on the GBA (Link's block 0x03002230):
--   * Link_Main (0x0809E2FC) clears +0x1605 every frame (0x0809E31C) before
--     Link's control handler (skipped while +0x1770, Link held, is set).
--   * Sprite_Main (0x080C1B40) runs Ancilla_Main (0x080C171C: slots 9..0,
--     the ancilla table at the literal of 0x080BF144) first, then the garnish
--     (0x080CD4E4), then the sprites 15..0 (0x080C33A8).
--   * The receipt ancilla 0x22 (0x08119098) runs its logic (0x081183E4) while
--     the submodule (+0x9AD) is 0 / 0x2B / 0xA; the logic's first act is
--     +0x1605 += 1 (0x081183EC). So on every frame of the hold-up the flag is
--     set when the sprites run.
--   * The sprites read it: Sprite_TimersAndOam (0x080C1D70: the timers count
--     down only while +0x9AD | +0x1605 is 0, 0x080C1DD0) and
--     Sprite_ReturnIfInactive (0x080C3468: returns 1 while +0x1605 is set,
--     0x080C3472) -- a sprite stands still, its timers stop, it is still drawn.
--     The garnish loop (0x080CD4FC) and its countdown (0x080CD63A) stop too.
--   * The ancillae do not read it: the bomb (0x0811AC24) tests only the
--     submodule (0 -> its normal frame), the ancilla executor (0x080BF0C4)
--     counts +0xE33 down while the submodule is 0. A bomb's fuse, an arrow,
--     the boomerang, a Somaria block keep going while Link holds the item up.
--   * Once the message opens (module 0x0E) the submodule is not 0: then the
--     ancillae stop too (the receipt's own handler sets +0xE33 = 0x10 at
--     submodule 2, 0x081190D4).
--
-- The port's G:updateReceipt held the whole room frame (sprites and
-- ancillae). Here, on the frames of the rise (before the text), the
-- ancillae's frame (G:updateAncillae) runs; the sprites stay held. The
-- Magic Bat (Items27's "bat", a sprite run from that pass) is kept out of it.
-- No ROM reads (engine rule; the addresses above are where it was traced).

local M = { NAME = "rcpt120" }

function M.extract() return {} end

-- the ancillae's frame while the receipt holds the sprites
function M.ancillaFrame(game)
  if not game.updateAncillae then return false end
  local hidden = {}
  if game.actors and game.actors.list then
    for _, a in ipairs(game.actors.list) do
      if a.i27 == "bat" then hidden[#hidden + 1] = a; a.i27 = "bat120" end
    end
  end
  game.receiptFreeze120 = true
  local ok, err = pcall(game.updateAncillae, game)
  game.receiptFreeze120 = nil
  for _, a in ipairs(hidden) do a.i27 = "bat" end
  if not ok then error(err, 0) end
  game.receiptAncFrames120 = (game.receiptAncFrames120 or 0) + 1
  return true
end

function M.install(G)
  if G.rcpt120Installed then return end
  G.rcpt120Installed = true
  local upd0 = G.updateReceipt
  if not upd0 then return end
  function G:updateReceipt(...)
    local r = self.receipt
    local rising = r ~= nil and not r.waiting and not self.textBox
    local held = upd0(self, ...)
    if held and rising and not M.disabled and not self.textBox then M.ancillaFrame(self) end
    return held
  end
end

return M
