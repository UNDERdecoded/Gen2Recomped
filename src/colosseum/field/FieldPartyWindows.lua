-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PARTY PAGE ON THE GAME'S WINDOW 0x63 (round 12), over field/FieldBag
-- (installed after FieldMenuFlow).
--
-- The field menu's POKeMON runs start.dol's party menu (0x8001BDF4, also
-- natives 19 / 20); its code runs window 0x63 (the page) and, for the
-- chosen POKeMON, one of the small action windows 0x6B / 0x6C / 0x6D /
-- 0x108 / 0x10F (SUMMARY / SWITCH / ITEM / CANCEL rows by text id).
-- Window 0x63's rows: its six choosable elements are the six party slots
-- (two big slots on the left, four on the right) and element 943 is the
-- prompt's line inside the bottom frame (three sprite elements). The port
-- draws the frame's sprites and places each member at its slot's
-- rectangle; WHAT a slot shows (name, level, HP) and the slot's panel are
-- still the round-9 pieces (the game draws slots in their callbacks: not
-- read), the CANCEL row (the port's; the game backs out with B) sits in the
-- frame's right end.

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")

local PW = {}
PW.WINDOW = 0x63
PW.PROMPT_EL = 6       -- the window's 6th element (no sprite, a text callback): the prompt line
PW.CANCEL = { x = 470, y = 398, w = 128, h = 38 } -- reconstructed

local WHITE, GOLD, SHADOW = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0, 0, 0, 0.6 }

-- the slots' rectangles (game space) for n members + the CANCEL row
function PW.layout(W, n)
  local rows = {}
  local ch = W:choices(PW.WINDOW)
  for i = 1, math.min(n, #ch) do
    local e = ch[i].e
    rows[i] = { i = i, x = e.x, y = e.y, w = math.abs(e.w), h = e.h }
  end
  rows[#rows + 1] = { i = #rows + 1, x = PW.CANCEL.x, y = PW.CANCEL.y, w = PW.CANCEL.w, h = PW.CANCEL.h, cancel = true }
  return rows
end

function PW.install(B)
  local oDraw, oRects = B.draw, B.rects

  local function win(self)
    local W = GameWindows.get(self.f)
    local u = self.ui
    if not (W and u and u.kind == "party" and W:window(PW.WINDOW)) then return nil end
    if #W:choices(PW.WINDOW) < 6 then return nil end
    return W
  end

  function B:rects(L)
    local W = win(self)
    local ui = W and GameUi.get(self.f)
    if not ui then return oRects(self, L) end
    ui:begin(L); ui:finish()
    local r = { rows = {}, tabs = {}, lh = 40 * (ui.s or 1), fn = self.f:font(19 * L.u) }
    for i, b in ipairs(PW.layout(W, #self:party())) do r.rows[i] = ui:toScreen(b) end
    r.panel = ui:toScreen({ x = 0, y = 0, w = 640, h = 480 })
    return r
  end

  function B:draw(L)
    local W = win(self)
    local ui = W and GameUi.get(self.f)
    if not ui then return oDraw(self, L) end
    local K = require("src.colosseum.field.FieldSkin")
    local u = self.ui
    local party = self:party()
    ui:begin(L)
    -- the bottom frame (the window's sprite elements)
    W:drawWindow(ui, PW.WINDOW)
    for _, b in ipairs(PW.layout(W, #party)) do
      local sel = b.i == u.sel
      if b.cancel then
        if not u.under9 then -- front r9: the port's CANCEL row is not drawn under the action window (the game's 0x63 has none; front/Party4)
        K.window(ui, b.x, b.y, b.w, b.h)
        ui:text(K.F_MENU, self:common(B.TEXT.CANCEL, "CANCEL"), b.x, b.y + (b.h - 18) / 2, { color = sel and GOLD or WHITE, shadow = SHADOW, align = "center", w = b.w })
        if sel then K.hand(ui, b.x + 8, b.y + b.h / 2, 0.45) end
        end -- front r9
      else
        local m = party[b.i]
        if not (PW.drawSlot and PW.drawSlot(self, W, ui, b, m, sel)) then -- front: round 4's game panels (front/Party4)
        K.put(ui, "WIDE", b.x, b.y, b.w, b.h, 16)
        if sel then love.graphics.setColor(1, 1, 1, 1) end
        local big = b.h >= 80
        local ty = big and b.y + 14 or b.y + 6
        ui:text(K.F_MENU, m.name or "?", b.x + 22, ty, { color = sel and GOLD or WHITE, shadow = SHADOW })
        if m.level then ui:text(K.F_MENU, ("Lv%d"):format(m.level), b.x, ty, { color = WHITE, shadow = SHADOW, align = "right", w = b.w - 14 }) end
        local hy = big and b.y + 50 or b.y + 32
        K.hpBar(ui, b.x + 22, hy, math.min(160, b.w - 110), m)
        ui:text(K.F_SMALL or K.F_MENU, ("%d/%d"):format(m.hp or 0, m.max or 0), b.x, hy - 3, { color = WHITE, shadow = SHADOW, align = "right", w = b.w - 14 })
        if sel then K.hand(ui, b.x + 10, b.y + b.h / 2, 0.5) end
        end -- front
      end
    end
    -- the prompt on the window's own line (element 943)
    local pe = W:elements(PW.WINDOW)[PW.PROMPT_EL]
    local text = u.note or K.clean(self:pocketText(u.use and B.TEXT.USE_ON or B.TEXT.CHOOSE, "POKEMON"))
    if pe then ui:text(K.F_MENU, text, pe.e.x, pe.e.y, { color = WHITE, shadow = SHADOW }) end
    ui:finish()
  end
end

return PW
