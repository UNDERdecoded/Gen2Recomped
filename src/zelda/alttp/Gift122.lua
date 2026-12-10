-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 122: A GIFT IS HELD UP OUTDOORS TOO.
--
-- Round 121 (Gift121) held a person's gift for the receipt timer of
-- AncillaAdd_ItemReceipt (0x080AC8AC: `movs r7, #n` 0x080ACCF8 for method 0)
-- before its message, but only in rooms: the port's receipt (G.receipt) is
-- updated by the room frame (Escape's G:updateReceipt) and drawn by the room's
-- sprite pass (Layers). On the cartridge the receipt ancilla is the same
-- indoors and out: Ancilla_Main runs it in module 7 and module 9 alike, its
-- logic (0x081183E4) sets +0x1605 every frame so the sprites stand still
-- (Sprite_ReturnIfInactive 0x080C3468), Link is held (+0x1770), and the
-- message opens when the timer reaches 0 (0x08118460).
--
-- Here, on the overworld (state "play"), a gift the person hands over
-- (getItem, then its receipt message on the same frame: the stump kid's
-- shovel, the bottle merchant, King Zora's flippers, the dug flute, ...) is
-- held the same way: Gift121.hold starts the receipt with the person's timer
-- (read at import, data.t.gift121), the overworld sprites and drops are not
-- run while it counts (G.updateOwActors / G.updateDrops skipped), Link's
-- frame is replaced by the receipt's (G.escapeOwFrame: Receipt120 runs the
-- ancillae on those frames as indoors), and the item is drawn over Link's
-- head after Link. When the timer runs out the item's message opens and the
-- caller's onTextDone is kept (Escape's updateReceipt).
-- No ROM reads (the timers are Gift121's).
-- OURS: as Gift121, the item's spot (Link's x, 12 px above his y) and the
-- port's item icon; Link's hold-up pose is not drawn (as indoors).

local M = { NAME = "gift122" }

function M.extract() return {} end

local function G121() return require("src.zelda.alttp.Gift121") end

-- an outdoor gift being held (the receipt's timer still running)
function M.holding(game)
  local r = game.receipt
  return r ~= nil and r.gift121 == true and not r.waiting and game.state == "play" and not M.disabled
end

function M.install(G)
  if G.gift122Installed then return end
  G.gift122Installed = true
  -- the gift's message on the overworld: held (Gift121 only holds it in rooms)
  local show0 = G.showMessage
  function G:showMessage(n, ...)
    local gf = self.gift121
    if gf and not M.disabled and not G121().disabled and G121().T(self) and gf.frame == self.frame and self.state == "play"
       and not self.receipt and not self.textBox and not self.groveHold and not self.pondHold
       and self.receiptMessage and n == self:receiptMessage(gf.id) then
      self.gift121 = nil
      G121().hold(self, gf.id, n)
      self.giftHolds122 = (self.giftHolds122 or 0) + 1
      return true
    end
    return show0(self, n, ...)
  end
  -- the sprites stand still while the receipt counts (+0x1605)
  local ow0 = G.updateOwActors
  if ow0 then
    function G:updateOwActors(...)
      if M.holding(self) then return end
      return ow0(self, ...)
    end
  end
  local dr0 = G.updateDrops
  if dr0 then
    function G:updateDrops(...)
      if M.holding(self) then return end
      return dr0(self, ...)
    end
  end
  -- Link held: the receipt's frame instead of his (the ancillae run in it, Receipt120)
  local esc0 = G.escapeOwFrame
  if esc0 then
    function G:escapeOwFrame(inp, ...)
      if M.holding(self) then
        self:updateReceipt()
        self.gift122Frames = (self.gift122Frames or 0) + 1
        return true
      end
      return esc0(self, inp, ...)
    end
  end
  -- the item over Link's head, drawn after him
  local dl0 = G.drawLink
  function G:drawLink(lk, tint, ...)
    local res = dl0(self, lk, tint, ...)
    local r = self.receipt
    if lk == self.link and not tint and r and r.gift121 and self.state == "play" and self.drawReceipt and self.cam and not M.disabled then
      self:drawReceipt(self.cam.x, self.cam.y)
    end
    return res
  end
end

return M
