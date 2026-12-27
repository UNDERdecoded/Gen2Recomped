-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (-- xdbag1, USER BUG 2026-12-25): THE BAG IN BATTLE IS THE FIELD'S BAG SCREEN.
-- The battle's ITEM command drew a port-made plain list (XdBattleHud's "xd7" page). Dolphin (kit xd/bag1, wild GLIGAR at
-- a POKe SPOT, dumps bg2 / bg3) shows the game opening the SAME bag screen as the field (Xd11Bag: the pocket header between
-- arrows, the five pocket discs, the list window, the help window) with "Return to the battle." (pocket_menu 15010) on
-- CANCEL; the battle's windows (HP boxes, the name bar, the command window) go away first, the bag slides in from the left,
-- and slides out to the left on leaving, the windows coming back after it. As Colosseum (battle/Bag2: start.dol 0x80018F88
-- mode 1 = the field's bag, scene pocket_menu), the chosen item is handed to the battle's own USE path (Battle19: a heal item
-- asks for the POKeMON, a ball picks the foe).
-- Ported: the bag object is a FieldBag of the battle's field with Xd46Bag's saved order; left / right the pocket, up / down
-- the row incl. CANCEL, A on an item = the item window (USE / CANCEL, Xd46Bag's frame), B / CANCEL = back to the command
-- window (ITEM kept). Hooked per battle (XdBattle.new -> M.attach: the instance's keypressed / touchpressed), so no global
-- wrap order matters. XDBAG1=0 = the old list.
-- RECONSTRUCTED: the slide's timing (measured on the dumps, not read), the item window's rows in battle (USE / CANCEL, as
-- Colosseum's battle list on the USA disc - XD's pocket table is not read), the pocket remembered per battle.

local M = {}
M.ON = os.getenv("XDBAG1") ~= "0"
-- s (battle clock): A -> the bag starts in (bg3 f556 -> f608: 52 frames); the slide in (f608 -> f620); the slide out (f1124 ->
-- f1132); B -> the battle's windows back (f1124 -> f1174: 50 frames). Back from the POKeMON page the bag is in at once (f1050 -> f1070).
M.HIDE_T, M.SLIDE_T, M.OUT_T, M.BACK_T = 52 / 30, 12 / 30, 8 / 30, 50 / 30
-- xdbag2 (Dolphin bg3 re-filmed, kit xd/bag2): the help window + the MOVE / SORT plates (x >= 362) lead the list in by 2 frames
-- (in place f610; the list + header f610 -> f620) and trail it out (the list f1124 -> f1128, the help by f1138); a pocket
-- change scrolls the list's rows and the header's name sideways inside their windows (right: old out left, new in from the
-- right; f690 -> f702 = 12 frames), the discs and the help change at once.
M.HELP_X, M.HELP_IN, M.LIST_OUT, M.HELP_OUT, M.POCKET_T = 362, 2 / 30, 4 / 30, 14 / 30, 12 / 30
M.OUT_T, M.BACK_T = M.HELP_OUT, 44 / 30 -- xdbag2: the windows hold off until the help has gone (same 58 frames in all)
M.CLIP = { { 24, 132, 324, 300 }, { 52, 40, 266, 35 } } -- xdbag2: the list's rows and the header's name (480 frame; Xd11Bag LIST / HEAD inside their rims)
M.TEXT_BATTLE = 15010 -- "Return to the battle."
M.ROWS = { "use", "cancel" }
M.stats = { attached = 0, opened = 0, used = 0, draws = 0, keys = 0, touches = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }
local function wrap(i, n) return n > 0 and ((i - 1) % n + 1) or 1 end

-- a field bag for this battle (its own ui; the field's bag is closed during the battle)
function M.bag(self)
  if self._xdbag1 == nil then
    local ok, B = pcall(require, "src.colosseum.field.FieldBag")
    local bag = ok and B.new(self.f) or false
    if bag then pcall(require("src.xd.Xd46Bag").install, bag) end -- the pockets' saved order (X MOVE / R SORT)
    self._xdbag1 = bag
  end
  return self._xdbag1 or nil
end

local function now(self) return self.t or 0 end

function M.open(self, c)
  local bag = M.bag(self)
  if not bag then return false end
  self._xdbag1Tab = self._xdbag1Tab or 1
  local back = self._xdbag1Items ~= nil and c.items == self._xdbag1Items
  bag.ui = { kind = "bag", tab = self._xdbag1Tab, sel = back and self._xdbag1Sel or 1, battle1 = true }
  c.xdbag1 = bag
  c.xdbag1T = now(self) - (back and M.HIDE_T or 0) -- back from the POKeMON page / the foe pick: in at once
  self._xdbag1Items, self._xdbag1Out = nil, nil
  c.xdbag1PT = nil -- the POKeMON page slides in again next time
  M.stats.opened = M.stats.opened + 1
  return true
end

-- the bag is the battle's ITEM page now (XD battles only, M.ON)
local function active(self, c) return M.ON and self.xd and c and c.stage == "bag" and not M.using end

local function close(self, c)
  c.xdbag1, c.stage, c.sel = nil, "cmd", 2
  self._xdbag1Out = now(self)
end

-- keys while the bag is up; true = used
function M.key(self, key)
  local c = self.cmd
  if M.ON and self.xd and self._xdbag1Out and now(self) - self._xdbag1Out < M.OUT_T + M.BACK_T then return true end -- the windows are still coming back
  if not active(self, c) then return nil end
  if not c.xdbag1 and not M.open(self, c) then return nil end
  M.stats.keys = M.stats.keys + 1
  local bag = c.xdbag1
  local u = bag.ui
  if now(self) - (c.xdbag1T or 0) < M.HIDE_T + M.SLIDE_T then return true end -- the game takes no input while the bag comes in
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  if u.kind == "bag" then
    u.help46 = nil -- the last answer ("It won't have any effect.") goes with the next key
    if key == "c" or key == "r" or u.move46 then -- X MOVE / R SORT (shown in battle too: Dolphin bg3 f620)
      local okM, usedM = pcall(require("src.xd.Xd46Bag").key, bag, key)
      if okM and usedM then return true end
    end
    local list = bag:tabItems(u.tab)
    if left or right then u.pt2 = { t = now(self), dir = right and 1 or -1, from = u.tab }; u.tab, u.sel = wrap(u.tab + (right and 1 or -1), 5), 1; self._xdbag1Tab = u.tab; self:sound(self.WIN.CMD, "move") -- xdbag2: + the rows' sideways scroll
    elseif up or down then u.sel = wrap(u.sel + (down and 1 or -1), #list + 1); self:sound(self.WIN.CMD, "move")
    elseif Bk[key] or (A[key] and u.sel > #list) then
      self:sound(self.WIN.CMD, "cancel")
      self._xdbag1Sel = nil
      close(self, c)
    elseif A[key] then
      self:sound(self.WIN.CMD, "decide")
      self._xdbag1Sel = u.sel
      bag.ui = { kind = "item46", item = list[u.sel], sel = 1, back = u, rows1 = M.ROWS }
    end
    return true
  end
  if u.kind == "item46" then
    local n = #M.ROWS
    if up or down then u.sel = wrap(u.sel + (down and 1 or -1), n); self:sound(self.WIN.CMD, "move")
    elseif Bk[key] then bag.ui = u.back; self:sound(self.WIN.CMD, "cancel")
    elseif A[key] then
      if M.ROWS[u.sel] ~= "use" then bag.ui = u.back; self:sound(self.WIN.CMD, "cancel"); return true end
      -- USE: the battle's own path for this one item (Battle19.bagItems holds the usable ones)
      local B19 = require("src.colosseum.battle.Battle19")
      local ok = false
      for _, id in ipairs(B19.bagItems(self)) do if id == u.item then ok = true end end
      if not ok then
        bag.ui = u.back
        bag.ui.help46 = "It won't have any effect."
        self:sound(self.WIN.CMD, "cancel")
        return true
      end
      if M.refuseBall(self, u.item) then -- xdplay4: the Snag Machine gate in the bag (XdMich1, start.dol 0x800A4C40)
        bag.ui = u.back
        bag.ui.help46 = M.refuseText(self)
        self:sound(self.WIN.CMD, "cancel")
        return true
      end
      M.stats.used = M.stats.used + 1
      c.xdbag1 = nil
      c.stage, c.items, c.sel = "bag", { u.item }, 1
      self._xdbag1Items = c.items -- B on the POKeMON page / the foe pick comes back with this list: the bag in at once
      M.using = true
      local B2 = package.loaded["src.colosseum.battle.Bag2"]
      local was2 = B2 and B2.using
      if B2 then B2.using = true end -- Colosseum's own bag wrap (if installed in this process) stays out of an XD battle
      local okU, r = pcall(M.classKey, self, "return")
      M.using = false
      if B2 then B2.using = was2 end
      if not okU then error(r, 0) end
      return r
    end
    return true
  end
  bag.ui = { kind = "bag", tab = self._xdbag1Tab or 1, sel = 1, battle1 = true }
  return true
end

-- xdplay4: ITEM > a BALL in a trainer battle without the SNAG MACHINE (XdMich1.canThrow: the snag byte is not 2 and the
-- battle kind is not 12 / 13) - the game (0x800A4C40) shows msg 0x5000 and goes back to the bag, nothing spent; the port
-- refused only later, at the throw (XdMich1's Battle19.doBall wrap stays as the backstop). Balls = item ids 1 .. 12.
M.BALL_MAX = 12
function M.refuseBall(self, item)
  local okM, Mi = pcall(require, "src.xd.XdMich1")
  if not (okM and type(Mi) == "table" and Mi.ON and Mi.canThrow) then return false end
  item = tonumber(item)
  if not (item and item >= 1 and item <= M.BALL_MAX) or not self.xd17 or self.xdWild then return false end
  local f = self.f
  local st = f and f.scripts and f.scripts.state
  if type(st) ~= "table" then local okS, S = pcall(require, "src.xd.XdState"); st = okS and S and S.current or nil end
  local row = self.xdBattle
  if Mi.canThrow(st, row and row.kind) then return false end
  Mi.stats.refused = (Mi.stats.refused or 0) + 1
  M.stats.refusedBall = (M.stats.refusedBall or 0) + 1
  return true
end
function M.refuseText(self)
  local okL, s = pcall(function() return self:line(0x5000, {}) end)
  if not (okL and type(s) == "string" and s ~= "") then return "You need the SNAG MACHINE." end
  return (s:gsub("[%z\1-\31]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- touch: a pocket disc = that pocket, a row = pick (again = A), the item window's rows, outside = B
function M.touch(self, x, y)
  local c = self.cmd
  if M.ON and self.xd and c and c.stage == "party" and c.purpose == "item" and self.f and self.f.layout then -- the POKeMON page: a panel = pick (again = A), elsewhere = B
    local pb = M.partyBag(self, c)
    local okR, R = pcall(require("src.xd.Xd11Party").rects, pb, self.f:layout())
    if okR and R then
      for _, row in ipairs(R.rows or {}) do
        if x >= row.x and y >= row.y and x < row.x + row.w and y < row.y + row.h and row.i <= #pb.party() then
          if c.sel == row.i then return M.classKey(self, "return") end
          c.sel = row.i
          return true
        end
      end
      return M.classKey(self, "escape")
    end
  end
  if not active(self, c) then return nil end
  if not c.xdbag1 and not M.open(self, c) then return nil end
  M.stats.touches = M.stats.touches + 1
  local bag = c.xdbag1
  local u = bag.ui
  local L = self.f and self.f.layout and self.f:layout()
  if not L then return M.key(self, "return") end
  local function inside(r) return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end
  if u.kind == "item46" then
    local r = u.rects46
    if r then
      local k = math.floor((y - r.y) / r.pitch) + 1
      if x >= r.x and x <= r.x + r.w and k >= 1 and k <= #M.ROWS then u.sel = k; return M.key(self, "return") end
    end
    return M.key(self, "escape")
  end
  local R = require("src.xd.Xd11Bag").rects(bag, L)
  for _, t in ipairs(R.tabs) do if inside(t) then if t.k ~= u.tab then u.pt2 = { t = now(self), dir = t.k > u.tab and 1 or -1, from = u.tab } end; u.tab, u.sel = t.k, 1; self._xdbag1Tab = t.k; return true end end -- xdbag2: + the scroll
  for _, row in ipairs(R.rows) do
    if inside(row) then
      if u.sel == row.i then return M.key(self, "return") end
      u.sel = row.i
      return true
    end
  end
  if not inside(R.panel) then return M.key(self, "escape") end
  return true
end

-- the slide: 0 = in place, 1 = off to the left (open: windows off M.HIDE_T, then in over M.SLIDE_T)
function M.slide(t)
  if t < M.HIDE_T + M.HELP_IN then return 1 end -- xdbag2: the list follows the help by M.HELP_IN
  local k = math.min(1, (t - M.HIDE_T - M.HELP_IN) / (M.SLIDE_T - M.HELP_IN))
  return (1 - k) * (1 - k)
end
-- xdbag2: the help group's slide in (it leads: in place M.HELP_IN after the windows go) and the two groups' slide out
function M.slideHelp(t)
  if t < M.HIDE_T then return 1 end
  local k = math.min(1, (t - M.HIDE_T) / M.HELP_IN)
  return (1 - k) * (1 - k)
end
function M.slideOut(t) -- -> list, help (0 in place .. 1 off)
  local a, b = math.min(1, t / M.LIST_OUT), math.min(1, t / M.HELP_OUT)
  return a * a, b * b
end

-- XdBattleHud: true = the bag page drew (or holds the screen), the old list and the command windows stay off
function M.draw(me, L)
  local c = me.phase == "command" and me.cmd
  local t = now(me)
  if M.ON and me.xd and c and c.stage == "party" and c.purpose == "item" then return M.drawParty(me, L, c) end
  if not (M.ON and me.xd and c and c.stage == "bag" and not M.using) then
    -- leaving: the bag slides out, then the windows hold off a moment (Dolphin bg3 f1124 .. f1174)
    local out = me._xdbag1Out
    if out and c and c.stage == "cmd" and t - out < M.OUT_T + M.BACK_T then
      local kl, kh = M.slideOut(t - out) -- xdbag2: the list leaves first, the help trails
      if kh < 1 and me._xdbag1 and me._xdbag1.ui then M.drawAt(me, me._xdbag1, L, -kl, -kh) end
      return true
    end
    me._xdbag1Out = nil
    return false
  end
  if not c.xdbag1 and not M.open(me, c) then return false end
  M.stats.draws = M.stats.draws + 1
  local sl = M.slide(t - (c.xdbag1T or t))
  local sh = M.slideHelp(t - (c.xdbag1T or t)) -- xdbag2: the help group leads
  if sl >= 1 and sh >= 1 then return true end
  M.drawAt(me, c.xdbag1, L, -sl, -sh)
  return true
end

-- USE on a heal item: the POKeMON page is the field's party screen (Xd11Party) with "Use on which POKeMON?" (pocket_menu
-- 15045; Dolphin bg3 f1000), the battle's own members and HP, Battle19's cursor (c.sel)
function M.partyBag(me, c)
  local list = {}
  for _, m in ipairs(me.b and me.b.sides[1].party or {}) do
    local src = m.src and m.src.member
    list[#list + 1] = { name = m.name, level = m.level, hp = m.hp, max = m.max, species = m.species, gender = m.gender or (src and src.gender),
      shadow = m.shadowId and true or nil, purified = src and src.purified, pid = src and src.pid, member = src }
  end
  me._xdbag1PB = me._xdbag1PB or { f = me.f, ui = {} }
  local pb = me._xdbag1PB
  pb.party = function() return list end
  pb.common = function(_, _, fb) return fb end
  if c.xdbag1PT == nil then c.xdbag1PT = now(me) end
  local prompt = { "Use on which", "POKéMON?" }
  pcall(function() local X20 = require("src.xd.Xd20Menu"); local p = X20.fmt(X20.pm(me.f, 15045)); if type(p) == "table" and p[1] then prompt = p[1] end end)
  pb.ui = { kind = "party", sel = c.sel or 1, prompt = prompt }
  return pb
end

function M.drawParty(me, L, c)
  local ui = require("src.xd.Xd7Ui").get(me.f)
  if not ui then return false end
  local pb = M.partyBag(me, c)
  local ok, drawn = pcall(require("src.xd.Xd11Party").draw, ui, pb, L, now(me) - c.xdbag1PT)
  love.graphics.setColor(1, 1, 1, 1)
  if not ok then M.stats.err = tostring(drawn) return false end
  M.stats.party = (M.stats.party or 0) + 1
  return drawn and true or false
end

-- xdbag2: one draw of the bag into a cached full-window canvas (premultiplied)
local function toCanvas(me, i, fn)
  local g = love.graphics
  local prev0 = g.getCanvas()
  local w, h = g.getDimensions()
  if prev0 then w, h = prev0:getDimensions() end -- the canvas being drawn to (the window when none)
  me._xdbag2C = me._xdbag2C or {}
  local cv = me._xdbag2C[i]
  if not cv or cv:getWidth() ~= w or cv:getHeight() ~= h then cv = g.newCanvas(w, h); me._xdbag2C[i] = cv end
  local prev = g.getCanvas()
  g.push("all")
  g.setCanvas(cv); g.clear(0, 0, 0, 0); g.origin()
  local ok, err = pcall(fn)
  g.pop()
  g.setCanvas(prev)
  if not ok then M.stats.err = tostring(err) end
  return cv
end
local function drawBag(ui, bag, L)
  local u = bag.ui
  if u and u.kind == "item46" then return require("src.xd.Xd46Bag").drawItem(ui, bag, L) end
  return require("src.xd.Xd11Bag").draw(ui, bag, L)
end
-- xdbag2: the list group at dx, the help group (x >= M.HELP_X) at dxHelp; a pocket change scrolls the rows / the header's name
function M.drawAt(me, bag, L, dx, dxHelp)
  local u0 = bag.ui
  local pk = u0 and u0.kind == "bag" and u0.pt2 and now(me) - u0.pt2.t < M.POCKET_T and u0.pt2 or nil
  if u0 and u0.pt2 and not pk then u0.pt2 = nil end
  local ident = true
  do local ax, ay = love.graphics.transformPoint(0, 0); local bx, by = love.graphics.transformPoint(1, 1); ident = ax == 0 and ay == 0 and bx == 1 and by == 1 end -- the canvases are drawn in screen space: only with no transform active
  if ident and (pk or (dxHelp and dxHelp ~= dx)) then
    local ui = require("src.xd.Xd7Ui").get(me.f)
    if not ui then return false end
    local g = love.graphics
    local s = math.min(L.view.w / 640, L.view.h / 480)
    local ox, oy = L.view.x + (L.view.w - 640 * s) / 2, L.view.y + (L.view.h - 480 * s) / 2
    local cA = toCanvas(me, 1, function() drawBag(ui, bag, L) end)
    local cB
    if pk then
      local cur = bag.ui
      bag.ui = { kind = "bag", tab = pk.from, sel = 1, battle1 = true }
      cB = toCanvas(me, 2, function() drawBag(ui, bag, L) end)
      bag.ui = cur
    end
    local gw, gh = cA:getDimensions()
    local hx = math.floor(ox + M.HELP_X * s)
    g.push("all")
    g.setColor(1, 1, 1, 1)
    g.setBlendMode("alpha", "premultiplied")
    local function rectsStencil() for _, r in ipairs(M.CLIP) do g.rectangle("fill", ox + r[1] * s, oy + r[2] * s, r[3] * s, r[4] * s) end end
    if pk then if pcall(g.stencil, rectsStencil, "replace", 1) then g.setStencilTest("equal", 0) else pk = nil end end -- no stencil buffer here: the pocket's rows change at once
    g.setScissor(0, 0, math.max(1, hx), gh); g.draw(cA, dx * 640 * s, 0)
    g.setScissor(hx, 0, math.max(1, gw - hx), gh); g.draw(cA, (dxHelp or dx) * 640 * s, 0)
    g.setScissor()
    if pk then
      g.setStencilTest()
      local k = math.min(1, (now(me) - pk.t) / M.POCKET_T)
      for _, r in ipairs(M.CLIP) do
        local x0, y0, wr, hr = ox + r[1] * s + dx * 640 * s, oy + r[2] * s, r[3] * s, r[4] * s
        local d = math.floor(k * wr + 0.5)
        if pk.dir > 0 then -- right: the old rows out to the left, the new in from the right
          if wr - d > 0 then g.setScissor(math.floor(x0), math.floor(y0), math.max(1, math.floor(wr - d)), math.ceil(hr)); g.draw(cB, dx * 640 * s - d, 0) end
          if d > 0 then g.setScissor(math.floor(x0 + wr - d), math.floor(y0), d, math.ceil(hr)); g.draw(cA, dx * 640 * s + wr - d, 0) end
        else -- left: the old rows out to the right, the new in from the left
          if d > 0 then g.setScissor(math.floor(x0), math.floor(y0), d, math.ceil(hr)); g.draw(cA, dx * 640 * s - wr + d, 0) end
          if wr - d > 0 then g.setScissor(math.floor(x0 + d), math.floor(y0), math.max(1, math.floor(wr - d)), math.ceil(hr)); g.draw(cB, dx * 640 * s + d, 0) end
        end
      end
      g.setScissor()
    end
    g.pop()
    g.setColor(1, 1, 1, 1)
    M.stats.split2 = (M.stats.split2 or 0) + 1
    return true
  end
  local ui = require("src.xd.Xd7Ui").get(me.f)
  if not ui then return false end
  local g = love.graphics
  local s = math.min(L.view.w / 640, L.view.h / 480)
  g.push()
  g.translate(dx * 640 * s, 0)
  local u = bag.ui
  local ok, err
  if u and u.kind == "item46" then ok, err = pcall(require("src.xd.Xd46Bag").drawItem, ui, bag, L)
  else ok, err = pcall(require("src.xd.Xd11Bag").draw, ui, bag, L) end
  g.pop()
  g.setColor(1, 1, 1, 1)
  if not ok then M.stats.err = tostring(err) end
  return ok
end

-- per battle: the instance's keypressed / touchpressed go to the bag while it is up
function M.attach(self)
  if not self or self._xdbag1Attached then return end
  self._xdbag1Attached = true
  M.stats.attached = M.stats.attached + 1
  local BA = getmetatable(self) and getmetatable(self).__index
  M.classKey = M.classKey or function(me, key) return BA.keypressed(me, key) end
  local oKey = rawget(self, "keypressed")
  self.keypressed = function(me, key, ...)
    local r = M.key(me, key)
    if r ~= nil then return r end
    if oKey then return oKey(me, key, ...) end
    return BA.keypressed(me, key, ...)
  end
  local oTouch = rawget(self, "touchpressed")
  self.touchpressed = function(me, id, x, y, ...)
    if type(x) == "number" and type(y) == "number" then
      local r = M.touch(me, x, y)
      if r ~= nil then return r end
    end
    if oTouch then return oTouch(me, id, x, y, ...) end
    return BA.touchpressed(me, id, x, y, ...)
  end
end

return M
