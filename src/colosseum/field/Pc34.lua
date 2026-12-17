-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PC STORAGE'S LEFTOVERS (round 34), on top of field/Pc33:
--   * SUMMARY for a boxed (or held) POKeMON: the field's own summary screen
--     (FieldBag kind "summary") shows that member - the bag's party list is
--     the one member while the summary is open from the storage;
--   * MARK: the four marks (circle, triangle, square, heart: window 0x9D's
--     four icons) kept per member as a bit field (m.marks, saved with the
--     member); the action opens a small mark row: left / right pick, A
--     toggles, B closes. RECONSTRUCTED: the row is drawn by the port (window
--     0x9D's elements are not laid out from the game's table yet).

local M = {}
M.MARKS = 4
M.GLYPH = { "O", "^", "#", "<3" } -- circle, triangle, square, heart (drawn as plain glyphs)
M.stats = { summaries = 0, toggles = 0 }

function M.toggle(m, k)
  if not m or k < 1 or k > M.MARKS then return false end
  local v = m.marks or 0
  local bit = 2 ^ (k - 1)
  if math.floor(v / bit) % 2 == 1 then v = v - bit else v = v + bit end
  m.marks = v
  M.stats.toggles = M.stats.toggles + 1
  return true
end

function M.has(m, k) return m and math.floor((m.marks or 0) / 2 ^ (k - 1)) % 2 == 1 or false end

function M.patch()
  local P = require("src.colosseum.field.Pc33")
  local E = P.E
  if not E or E._pc34 then return end
  E._pc34 = true
  local oAct, oKey = E.act, E.keypressed
  function E:act(what)
    if what == "summary" and (self.area ~= "party" or self.held) then
      local m = self.held and self.held.m or self:current()
      if m and self.boxSummary then
        self.menu = nil
        self.sound("decide")
        self.boxSummary(m)
        M.stats.summaries = M.stats.summaries + 1
        return
      end
    end
    if what == "mark" then
      local m = self:current()
      if m then
        self.menu = nil
        self.marking = { m = m, sel = 1 }
        self.msg, self.msgSticky = nil, false
        self.sound("decide")
        return
      end
    end
    return oAct(self, what)
  end
  if oKey then
    function E:keypressed(key)
      local mk = self.marking
      if mk then
        if key == "left" then mk.sel = (mk.sel - 2) % M.MARKS + 1; self.sound("move")
        elseif key == "right" then mk.sel = mk.sel % M.MARKS + 1; self.sound("move")
        elseif P.A[key] then M.toggle(mk.m, mk.sel); self.sound("decide")
        elseif P.B[key] then self.marking = nil; self.save(); self.sound("cancel") end
        return
      end
      return oKey(self, key)
    end
  end
  -- the bag's party list while a boxed member's summary is open
  local B = require("src.colosseum.field.FieldBag")
  if not B._pc34 then
    B._pc34 = true
    local oParty = B.party
    function B:party(...)
      local u = self.ui
      if u and u.kind == "summary" and u.boxView then return { u.boxView } end
      return oParty(self, ...)
    end
  end
  -- the storage opens with the box summary hook
  local oOpen = P.open
  function P.open(shop, ...)
    local scr = oOpen(shop, ...)
    if scr then
      scr.boxSummary = function(m)
        local bag = shop.f and shop.f.bag
        local PA = require("src.colosseum.field.FieldPartyActions")
        if bag then bag.ui = { kind = "summary", mon = 1, page = PA.INFO, boxView = m } end
      end
    end
    return scr
  end
  -- the mark row over the storage screen
  local D = require("src.colosseum.field.Pc33Draw")
  if not D._pc34 then
    D._pc34 = true
    local oDraw = D.draw
    function D.draw(shop, L, scr, ...)
      local r = oDraw(shop, L, scr, ...)
      if scr and scr.marking then pcall(M.drawMarks, L, scr.marking) end
      return r
    end
  end
end

function M.drawMarks(L, mk)
  local g = love.graphics
  local u = L.u or 1
  local w, h = 260 * u, 56 * u
  local x, y = (L.w - w) / 2, (L.h - h) / 2
  g.setColor(0, 0, 0, 0.8)
  g.rectangle("fill", x, y, w, h, 8 * u, 8 * u)
  local font = g.getFont()
  for k = 1, M.MARKS do
    local cx = x + (k - 0.5) * w / M.MARKS
    local on = M.has(mk.m, k)
    g.setColor(on and 1 or 0.45, on and 0.85 or 0.45, on and 0.3 or 0.5, 1)
    local s = M.GLYPH[k]
    g.print(s, cx - font:getWidth(s) / 2, y + h / 2 - font:getHeight() / 2)
    if k == mk.sel then
      g.setColor(1, 1, 1, 1)
      g.rectangle("line", cx - 22 * u, y + 8 * u, 44 * u, h - 16 * u, 4 * u, 4 * u)
    end
  end
  g.setColor(1, 1, 1, 1)
end

function M.install() pcall(M.patch) end

return M
