-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 144: two leftovers of round 143's START dialogue (no ROM reads).
--
--   * The sleep message names the buttons that wake the game (SELECT + L +
--     R: Start143.sleepStep reads the real R button). Controls' A-action mode
--     swaps the messages' A / R glyphs so the hints name the button that does
--     the action -- right for "R: lift", wrong here: the message read
--     SELECT + L + A. Now the sleep message is parsed with the cartridge's
--     own glyphs (Text.BUTTON 0x5B = R, 0x5E = A) whatever the mode.
--   * The cartridge's save prints its own "Saving..." / "Saved." messages;
--     the runtime's "Saved." toast came on top of them. Now the toast is left
--     out for the dialogue's save (a failed save still toasts its error).

local M = { NAME = "fix144" }

M.disabled = false

function M.extract() return { ok = true } end

-- the cartridge's glyphs for the two swapped codes while fn runs
function M.withCartridgeGlyphs(fn, ...)
  local Text = require("src.zelda.alttp.Text")
  local B = Text.BUTTON
  local r, a = B[0x5B], B[0x5E]
  B[0x5B], B[0x5E] = 0x0B, 0x0E
  local res = { pcall(fn, ...) }
  B[0x5B], B[0x5E] = r, a
  if not res[1] then error(res[2], 0) end
  return unpack(res, 2)
end

function M.install(G)
  if G.fix144Installed then return end
  G.fix144Installed = true
  local S = require("src.zelda.alttp.Start143")
  local show0 = G.showMessage
  function G:showMessage(n, ...)
    local t = not M.disabled and self.start143 and S.T(self)
    if t and t.msgSleepTxt and n == S.bmg(t.msgSleepTxt) then
      self.fix144SleepGlyphs = (self.fix144SleepGlyphs or 0) + 1
      return M.withCartridgeGlyphs(show0, self, n, ...)
    end
    return show0(self, n, ...)
  end
  if not S.fix144 then
    S.fix144 = true
    local save0 = S.save
    S.save = function(game, ...)
      local h = game.opts and game.opts.host
      if M.disabled or not (h and h.toast) then return save0(game, ...) end
      local had = rawget(h, "toast")
      local toast0 = h.toast
      h.toast = function(self, msg, ...)
        if msg == "Saved." then game.fix144Quiet = (game.fix144Quiet or 0) + 1; return end
        return toast0(self, msg, ...)
      end
      local res = { pcall(save0, game, ...) }
      h.toast = had
      if not res[1] then error(res[2], 0) end
      return unpack(res, 2)
    end
  end
end

return M
