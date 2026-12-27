-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ THE AERIE WRECK's KEY-ITEM ICONS (cpwreck5): the bag's icon square shows the pocket's ball for every item (the
-- disc's item icons are not found yet - field/FieldSkin drawList). The wreck's two + key items get their own picture there,
-- drawn in code (original art, no textures):
--   * AERIE TRACKING LOG (+ row 0x7E7C, quests/cpwreck.lua): a rugged slate tracker - radar rings on a green screen, MEW's tag
--     as a pulsing pink blip, a stub antenna, the lab's wing mark on the casing.
--   * PSI TRACE (+ row 0x7E7E, quests/cpwreck2.lua): a violet data crystal in a steel cradle - MEWTWO's recorded mind-print as
--     a moving wave inside, a slow inner glow.
-- A hook only: B.draw is wrapped from outside (after the skin and PlusItems' lend); the bag's own drawing is untouched, the
-- icon is laid over the square when the selected row is one of these. Original code. -- cpwreck5

local M = {}
M.ROWS = { [0x7E7C] = "aerie_log", [0x7E7E] = "psi_trace" }
M.stats = { draws = 0, err = nil }
M.BOX = { x = 462, y = 108, w = 56, h = 56 } -- (FieldSkin's ICONBOX 450, 96, 80 x 80 - the pocket ball sits at 470, 116, 40 x 40)

local sin, cos, pi = math.sin, math.cos, math.pi

-- draw one icon in the square x, y, s (pixels); t = seconds (for the pulse / wave)
function M.drawIcon(key, x, y, s, t)
  local g = love.graphics
  t = t or 0
  g.push("all")
  g.translate(x, y)
  g.scale(s / 64, s / 64)
  g.setLineJoin("bevel")
  if key == "aerie_log" then
    g.setColor(0, 0, 0, 0.35); g.rectangle("fill", 13, 9, 42, 52, 7, 7) -- shadow
    g.setColor(0.86, 0.88, 0.9, 1); g.rectangle("fill", 47, 2, 4, 10, 2, 2) -- antenna
    g.setColor(1, 0.45, 0.7, 0.5 + 0.5 * sin(t * 6)); g.circle("fill", 49, 2, 2.4)
    g.setColor(0.2, 0.24, 0.3, 1); g.rectangle("fill", 10, 6, 42, 52, 7, 7) -- casing
    g.setColor(0.38, 0.44, 0.52, 1); g.setLineWidth(2); g.rectangle("line", 10, 6, 42, 52, 7, 7)
    g.setColor(0.04, 0.12, 0.08, 1); g.rectangle("fill", 15, 11, 32, 28, 3, 3) -- screen
    g.setScissor() -- (the rings stay inside the screen: drawn small)
    g.setColor(0.3, 0.95, 0.55, 0.55); g.setLineWidth(1)
    for r = 4, 13, 4.5 do g.circle("line", 31, 25, r) end
    g.line(17, 25, 45, 25); g.line(31, 13, 31, 37)
    local a = t * 2.2 -- the sweep
    g.setColor(0.4, 1, 0.6, 0.85); g.setLineWidth(1.5); g.line(31, 25, 31 + cos(a) * 13, 25 + sin(a) * 13)
    local p = 0.5 + 0.5 * sin(t * 5) -- MEW's tag
    g.setColor(1, 0.5, 0.75, 0.35 * p); g.circle("fill", 38, 19, 4.5)
    g.setColor(1, 0.55, 0.8, 1); g.circle("fill", 38, 19, 2.2)
    g.setColor(0.55, 0.6, 0.66, 1) -- the wing mark
    g.polygon("fill", 31, 44, 21, 48, 25, 50, 31, 47)
    g.polygon("fill", 31, 44, 41, 48, 37, 50, 31, 47)
    g.setColor(0.9, 0.35, 0.3, 1); g.circle("fill", 18, 52, 2); g.setColor(0.35, 0.8, 0.95, 1); g.circle("fill", 44, 52, 2) -- buttons
  elseif key == "psi_trace" then
    g.setColor(0, 0, 0, 0.35); g.ellipse("fill", 34, 58, 20, 4)
    g.setColor(0.5, 0.54, 0.6, 1); g.polygon("fill", 14, 50, 50, 50, 46, 58, 18, 58) -- the cradle
    g.setColor(0.72, 0.76, 0.82, 1); g.rectangle("fill", 14, 47, 36, 4, 2, 2)
    local glow = 0.6 + 0.4 * sin(t * 2.4)
    g.setColor(0.7, 0.4, 1, 0.22 * glow); g.circle("fill", 32, 27, 24)
    local hex = { 32, 4, 44, 14, 44, 38, 32, 48, 20, 38, 20, 14 } -- the crystal
    g.setColor(0.42, 0.2, 0.7, 1); g.polygon("fill", hex)
    g.setColor(0.62, 0.38, 0.92, 1); g.polygon("fill", 32, 4, 44, 14, 32, 22, 20, 14)
    g.setColor(0.3, 0.12, 0.52, 1); g.polygon("fill", 32, 22, 44, 14, 44, 38, 32, 48)
    g.setScissor()
    g.setColor(1, 0.85, 1, 0.95); g.setLineWidth(1.6) -- the mind-print: a moving wave
    local pts = {}
    for i = 0, 20 do
      local xx = 22 + i
      local yy = 27 + sin(i * 0.9 + t * 5) * 4 * sin(i / 20 * pi) + sin(i * 2.3 - t * 3) * 1.2
      pts[#pts + 1] = xx; pts[#pts + 1] = yy
    end
    g.line(pts)
    g.setColor(1, 1, 1, 0.8); g.setLineWidth(1.2); g.line(25, 12, 29, 8) -- the glint
    g.setColor(0.85, 0.7, 1, 1); g.setLineWidth(1.5); g.polygon("line", hex)
  end
  g.pop()
end

-- the bag hook ------------------------------------------------------------------------------------------------------
function M.install()
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if not (okB and type(B) == "table") then return false end
  if B.draw == M._draw and B.tabItems == M._tab then return true end
  if B.tabItems ~= M._tab then
    local oTab = B.tabItems
    M._tab = function(self, tab, ...) local l = oTab(self, tab, ...); if self.ui and (self.ui.tab == tab) then self._cpwList = l end; return l end
    B.tabItems = M._tab
  end
  if B.draw ~= M._draw then
    local oDraw = B.draw
    M._draw = function(self, L, ...)
      self._cpwList = nil
      local r = oDraw(self, L, ...)
      local u = self.ui
      if u and u.kind == "bag" and self._cpwList then
        local key = M.ROWS[self._cpwList[u.sel or 0] or -1]
        if not key then pcall(function() require("src.colosseum.plus.legends.GemView").bagIcon(self, u, self._cpwList[u.sel or 0]) end) end -- cphome2: a legendary GEM's turning icon
        if key then
          local ok, e = pcall(function()
            local GameUi = require("src.colosseum.field.GameUi")
            local ui = GameUi.get(self.f)
            if not (ui and ui.toScreen) then return end
            local b = ui:toScreen(M.BOX)
            local g = love.graphics
            g.push("all")
            local ib = ui:toScreen({ x = 452, y = 98, w = 76, h = 76 }) -- (the square, cleared of the pocket ball)
            g.setColor(0.08, 0.1, 0.16, 0.92); g.rectangle("fill", ib.x + ib.w * 0.12, ib.y + ib.h * 0.12, ib.w * 0.76, ib.h * 0.76, 6, 6)
            g.pop()
            M.drawIcon(key, b.x, b.y, math.min(b.w, b.h), love.timer.getTime())
            M.stats.draws = M.stats.draws + 1
          end)
          if not ok then M.stats.err = tostring(e) end
        end
      end
      return r
    end
    B.draw = M._draw
  end
  return true
end

return M
