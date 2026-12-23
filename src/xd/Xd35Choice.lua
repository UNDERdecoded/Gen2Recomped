-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 35 (-- xd35): EVERY FIELD YES / NO IN XD'S OWN WINDOW (USER BUG: "the yes and no boxes aren't using
-- the games art"). The field's choice (FieldEvents.openChoice / a script's two-option choiceBox) was drawn by Colosseum's
-- FieldMenus (a flat panel). XD draws its YES / NO as WINDOW 0x35 (start.dol's window tables, Xd21Win: the frame parts,
-- the YES / NO texts, the cursor chain - Xd20Menu.yesNo, as the PC / save / mart already do), over the question's last
-- page (the talk box 0x52, Xd24Msg). Installed on the field's events by one tagged line in Xd24Msg.installEvents.
-- Lists of more than two options keep the field's list. No game data here.

local M = { ON = true, stats = { drawn = 0, fallback = 0 } }

-- (pure) is this choice a YES / NO (two options: the field's E.CHOICES or labels "YES" / "NO")
function M.isYesNo(c)
  if type(c) ~= "table" or type(c.opts) ~= "table" or #c.opts ~= 2 then return false end
  local a, b = tostring(c.opts[1]):upper(), tostring(c.opts[2]):upper()
  return a == "YES" and b == "NO"
end

function M.install(ev, field)
  if not ev or ev._xd35choice then return end
  ev._xd35choice = true
  local oMenus = ev.drawMenus
  ev.drawMenus = function(e, L, ...)
    local c = e.choiceBox
    if M.ON and M.isYesNo(c) then
      local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
      if okU and ui and ui.g then
        local Msg = require("src.xd.Xd24Msg")
        ui.g:begin(L)
        -- the question stays up under the choice (the talk box, whole)
        if e.lastPage and not e.box then pcall(Msg.drawTalk, ui, { pages = { e.lastPage }, page = 1, shown = 1e9 }, 0, 0, 1, { alpha = 255, arrow = false }) end
        c._xd35 = c._xd35 or {}
        local ok = pcall(require("src.xd.Xd20Menu").yesNo, ui, field, (c.sel or 1) == 1, 0, 0, 1, c._xd35)
        ui.g:finish()
        if ok then M.stats.drawn = M.stats.drawn + 1; return end
      end
      M.stats.fallback = M.stats.fallback + 1
    end
    return oMenus(e, L, ...)
  end
end

return M
