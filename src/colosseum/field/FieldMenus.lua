-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIELD MENUS (round 6), mixed into field/FieldEvents:
--   * the YES / NO choice a script asks for (native 11): the question's last
--     page stays up, the choice sits above its right end; A picks, B = NO
--   * the WORLD MAP placeholder: map-edge exits (warps to room 0x38E) open
--     a list of the matched area rooms (the "_out" archives); A travels to
--     the picked one (entry point 1), B stays
--   * lift arrival: a lift link carries its target lift; Wes arrives at the
--     entry point nearest that lift's trigger plane in the target room

return function(E)
  E.CHOICES = { "YES", "NO" }

  function E:openChoice(cb)
    self.choiceBox = { sel = 1, opts = E.CHOICES, cb = cb }
    return true
  end

  -- the area rooms the map lists (matched "_out" rooms with collision)
  function E:mapRooms()
    local list = {}
    for i, rec in ipairs(self.f.rooms) do
      if rec.archive == rec.name and rec.archive:match("_out") and rec.field and rec.field.rid then
        list[#list + 1] = { ix = i, name = rec.archive, rid = rec.field.rid }
      end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
  end

  function E:openMap()
    local list = self:mapRooms()
    if #list == 0 then self:say({ "The world map is not ported yet." }); return end
    self.map = { sel = 1, list = list }
    self.maps = (self.maps or 0) + 1
  end

  local function pick(self, i)
    if self.choiceBox then
      local c = self.choiceBox
      self.choiceBox = nil
      self.lastPage = nil
      if c.cb then c.cb(i - 1) end -- 0 = YES, 1 = NO
    elseif self.map then
      local m = self.map
      self.map = nil
      local d = i and m.list[i]
      if d then
        self.phase, self.fade, self.target = "out", 0, { ix = d.ix, entry = 1, from = self.f.rec.archive, trig = -1 }
        pcall(require("src.colosseum.field.Warp82").kill, self.f, "room change map") -- r83: the room's threads end with the room change (0x800FF58C)
        self.armed = false
        self.warps = (self.warps or 0) + 1
      end
    end
  end

  function E:menuKey(key)
    local m = self.choiceBox or self.map
    local n = self.choiceBox and #self.choiceBox.opts or #self.map.list
    if key == "up" or key == "w" or key == "left" or key == "a" then m.sel = (m.sel - 2) % n + 1
    elseif key == "down" or key == "s" or key == "right" or key == "d" then m.sel = m.sel % n + 1
    elseif E.A_KEYS[key] then pick(self, m.sel)
    elseif key == "escape" or key == "backspace" or key == "x" then
      if self.choiceBox then pick(self, #self.choiceBox.opts) else pick(self, nil) end
    end
    return true
  end

  -- the rectangles of the open menu's items
  function E:menuRects(L)
    local fn = self.f:font(20 * L.u)
    local lh = math.floor(fn:getHeight() * 1.5)
    local out = {}
    if self.choiceBox then
      local w = math.floor(140 * L.u)
      local x = L.view.x + L.view.w / 2 + math.min(L.view.w - 32 * L.u, 900 * L.u) / 2 - w
      local h = #self.choiceBox.opts * lh + 16 * L.u
      local y = L.view.y + L.view.h - 16 * L.u - (18 * L.u * 2 + 3 * fn:getHeight() * 1.25) - h - 8 * L.u
      for i = 1, #self.choiceBox.opts do out[i] = { x = x, y = y + 8 * L.u + (i - 1) * lh, w = w, h = lh } end
      out.panel = { x = x, y = y, w = w, h = h }
    elseif self.map then
      local w = math.floor(math.min(L.view.w - 40 * L.u, 420 * L.u))
      local n = #self.map.list
      local h = n * lh + 70 * L.u
      local x = L.view.x + (L.view.w - w) / 2
      local y = L.view.y + math.max(10 * L.u, (L.view.h - h) / 2)
      for i = 1, n do out[i] = { x = x + 12 * L.u, y = y + 56 * L.u + (i - 1) * lh, w = w - 24 * L.u, h = lh } end
      out.panel = { x = x, y = y, w = w, h = h }
    end
    return out, fn
  end

  function E:menuTouch(L, x, y)
    local r = self:menuRects(L)
    for i, b in ipairs(r) do
      if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h then
        local m = self.choiceBox or self.map
        m.sel = i
        pick(self, i)
        return true
      end
    end
    if self.map then local p = r.panel; if not (x >= p.x and y >= p.y and x < p.x + p.w and y < p.y + p.h) then pick(self, nil) end end
    return true
  end

  function E:drawMenus(L)
    local g = love.graphics
    -- the question stays up under the choice
    if self.choiceBox and self.lastPage and not self.box then
      self.box = { pages = { self.lastPage }, page = 1, shown = 1e9 }
      self:drawBox(L)
      self.box = nil
    end
    local r, fn = self:menuRects(L)
    local p = r.panel
    g.setColor(0.08, 0.1, 0.16, 0.95)
    g.rectangle("fill", p.x, p.y, p.w, p.h, 10 * L.u, 10 * L.u)
    g.setColor(0.55, 0.72, 0.95, 1)
    g.setLineWidth(math.max(1, 2 * L.u))
    g.rectangle("line", p.x + 3 * L.u, p.y + 3 * L.u, p.w - 6 * L.u, p.h - 6 * L.u, 8 * L.u, 8 * L.u)
    g.setLineWidth(1)
    g.setFont(fn)
    local m = self.choiceBox or self.map
    if self.map then
      g.setColor(1, 0.85, 0.4, 1)
      g.print("WORLD MAP (placeholder): where to?", p.x + 14 * L.u, p.y + 14 * L.u)
    end
    for i, b in ipairs(r) do
      local label = self.choiceBox and self.choiceBox.opts[i] or ("%s  (room %d)"):format(self.map.list[i].name, self.map.list[i].rid)
      if i == m.sel then
        g.setColor(0.3, 0.45, 0.75, 0.9)
        g.rectangle("fill", b.x + 4 * L.u, b.y, b.w - 8 * L.u, b.h, 6 * L.u, 6 * L.u)
      end
      g.setColor(1, 1, 1, 1)
      g.print((i == m.sel and "> " or "  ") .. label, b.x + 12 * L.u, b.y + (b.h - fn:getHeight()) / 2)
    end
    g.setColor(1, 1, 1, 1)
  end

  -- after a lift ride: stand at the entry point nearest the target lift
  function E:arriveAtLift(t)
    local f = self.f
    local links = self:links(f.rec)
    local tl = f.triggerList or {}
    local best
    for _, k in ipairs(links) do
      if k.k == "lift" and ((t.toLift and k.lift == t.toLift) or (not t.toLift and k.to == t.from)) and tl[k.t] then
        best = tl[k.t]; break
      end
    end
    if not best then return end
    local c = best.center
    local entries = f.rec.field and f.rec.field.entries or {}
    local bi, bd
    for i, e in ipairs(entries) do
      local d = (e[1] - c[1]) ^ 2 + (e[3] - c[3]) ^ 2 + ((e[2] - c[2]) * 2) ^ 2
      if not bd or d < bd then bi, bd = i, d end
    end
    if bi and bd < 60 * 60 then f:spawn(bi); self.liftArrivals = (self.liftArrivals or 0) + 1; return end
    local fl = f.coll:nearestFloor(c[1], c[3])
    if fl then
      local p = f.player
      p.x, p.y, p.z = fl[1], fl[2], fl[3]
      self.liftArrivals = (self.liftArrivals or 0) + 1
    end
  end
end
