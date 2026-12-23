-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 29 XD-STORY (-- xd29s): THE ORRE COLOSSEUM'S BATTLES (D7_out colo_control). Installed by Xd28Post.
-- FROM CODE (start.dol; docs/xd/FORMATS.md "Round 29 (XD-STORY)"):
--   * 43.39 (0x801C20EC -> 0x801CF3A4): every party member through 0x8013F594 (HP, status, PP) - the rest without
--     43.57's jingle. The desk heals before each battle and after the set.
--   * 40.72 (battle) (0x801C3CAC -> 0x800A15FC): the battle id kept (r13 - 0x5400), the result cleared (r13 - 0x53FE),
--     then the process floor 0x38A = 906 (common_rel floor row 260: init 0x800A1514, update 0x800A14E8, exit 0x800A1494;
--     no room). 906: the choose-four screen, the battle (0x801F19CC row -> 0x801FA41C), the four picks put back in the
--     party (0x80147108), 0x801F0E94 (battle) -> the result. 40.74 (0x800A15F4) = that result (2 won, 3 lost).
--   * The screen's own lines are D7_out's: 35533 "Please choose four POKeMON." (the list), a member's menu at
--     (350, 180) from the table 0x802EBB5C: ENTER / SUMMARY / CANCEL (35534 / 35535 / 35536) for a member not yet
--     entered, CANCEL ENTRY / SUMMARY / CANCEL (35569 ...) for an entered one; 0x800A2CF8: 35537 "Are you happy with
--     these choices?" YES / NO at (0x40, 0xC8), cursor on YES.
--   * The battle rows 87 .. 114 (the 7 sets x 4: D7_out preprocess' array 0x200 = 87 + set * 4 + round): kind 6 / 7,
--     +0x03 = 4 POKeMON a player, the foe deck 6 = DeckData_Colosseum (the DECK header +0x08; XdBattleImport).
--   * 40.70 (x, y) / 40.71 (0x8005EAF8 / 0x8005EAD4): window 0x102 opened at (x, y) / closed - the coupons.
-- RECONSTRUCTED (no Dolphin reference near the post-game exists): the screen's layout (the party list, the member
-- menu, the question - XD's fonts, the port's panels); the foe's four = its deck row's first four; DOUBLE BATTLES
-- (the desk's own rule, 35518; xd31s: the row's style byte 2 says the same - XdBattle.doubleOf, Dolphin-checked).

local M = { ON = true }
M.FLOOR = 0x38A
M.WON, M.LOST = 2, 3
M.PICK = 4
M.FIRST_ROW, M.SETS, M.ROUNDS = 87, 7, 4
M.MSG = { choose = 35533, enter = 35534, summary = 35535, cancel = 35536, happy = 35537, begin = 35552, cancelEntry = 35569 }
M.MENU_AT = { 350, 180 }
M.COUPON_WIN = 0x102
M.stats = { heals = 0, opened = 0, battles = 0, won = 0, lost = 0, coupons = 0 }

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end
local function log(s, msg) if s and s.log then pcall(s.log, s, "xd29s " .. msg) end end
local function plain(t) return ((t or ""):gsub("\1Y: ", ""):gsub("\1.", ""):gsub("[%z\2-\31]", " ")) end -- \1Y = the speaker's name (none on this screen)

-- (pure) the heal: every party member as 0x8013F594
function M.heal(st)
  local H = require("src.xd.Xd23Story")
  local c = 0
  for _, m in ipairs(st and st.party or {}) do if H.healMember(m) then c = c + 1 end end
  if st then st.dirty = true end
  return c
end

-- (pure) a colosseum battle row's set / round (0-based set, 1-based round) or nil
function M.setRound(id)
  local k = (id or 0) - M.FIRST_ROW
  if k < 0 or k >= M.SETS * M.ROUNDS then return nil end
  return math.floor(k / M.ROUNDS), k % M.ROUNDS + 1
end

-- (pure) the member menu's rows for an entered / not entered member (0x802EBB5C)
function M.menuIds(entered)
  if entered then return { M.MSG.cancelEntry, M.MSG.summary, M.MSG.cancel } end
  return { M.MSG.enter, M.MSG.summary, M.MSG.cancel }
end

-- (pure) the picking: toggle member i in the order list (at most M.PICK); returns the new count
function M.toggle(order, i, max)
  for k, j in ipairs(order) do if j == i then table.remove(order, k); return #order end end
  if #order < (max or M.PICK) then order[#order + 1] = i end
  return #order
end

-- (pure) the picked members in order
function M.picked(party, order)
  local out = {}
  for _, i in ipairs(order or {}) do if party[i] then out[#out + 1] = party[i] end end
  return out
end

-- ---- the choose-four screen (over the field like the PURIFY CHAMBER: f.battle holds it) ----------------------
local P = {}
P.__index = P

function M.newScreen(f, st, id, onDone)
  local self = setmetatable({ f = f, st = st, id = id, sel = 1, order = {}, menu = nil, ask = nil, t = 0, onDone = onDone, rects = {} }, P)
  local okT, txt = pcall(function() return f.events and f.events:text(f.rec) end)
  self.text = okT and type(txt) == "table" and txt or {}
  M.stats.opened = M.stats.opened + 1
  return self
end
function P:msg(id, fb) local t = plain(self.text[id]); if t == "" then return fb or tostring(id) end; return t end
function P:party() return self.st and self.st.party or {} end
function P:isEntered(i) for _, j in ipairs(self.order) do if j == i then return true end end return false end
function P:update(dt) self.t = self.t + (dt or 0) end
function P:release() end
function P:hudLine() return ("XD ORRE COLOSSEUM: battle %d, entered %d / %d%s"):format(self.id or 0, #self.order, M.PICK, self.sum and " (summary)" or "") end

function P:finish(ok)
  if self.closed then return end
  self.closed = true
  if self.onDone then self.onDone(ok and M.picked(self:party(), self.order) or nil) end
end

function P:a()
  if self.ask then
    if self.ask.sel == 1 then return self:finish(true) end
    self.ask = nil
    return
  end
  if self.menu then
    local row = self.menu.sel
    local i = self.menu.i
    self.menu = nil
    if row == 1 then
      M.toggle(self.order, i, M.PICK)
      if #self.order >= M.PICK then self.ask = { sel = 1 } end
    elseif row == 2 then -- xd30s: SUMMARY = the summary screen itself (Xd38Summary's overlay, as the PURIFY CHAMBER's)
      local okS, X38 = pcall(require, "src.xd.Xd38Summary")
      local okO, st = false, nil
      if okS and X38.ON then okO, st = pcall(X38.overlay, self.f, self:party(), i) end
      if okO and st then self.sum = st; M.stats.summaries = (M.stats.summaries or 0) + 1 else self.detail = (self.detail == i) and nil or i end
    end
    return
  end
  if self:party()[self.sel] then self.menu = { i = self.sel, sel = 1 } end
end

function P:b()
  if self.ask then self.ask = nil; return end
  if self.menu then self.menu = nil; return end
  if self.detail then self.detail = nil; return end
  if #self.order > 0 then table.remove(self.order) end
end

function P:keypressed(key)
  if self.sum then -- xd30s: the summary screen has the keys until its B fade has run
    local X38 = require("src.xd.Xd38Summary")
    if X38.overlayDone(self.sum) then self.sum = nil else pcall(X38.overlayKey, self.sum, key); if X38.overlayDone(self.sum) then self.sum = nil end; return true end
  end
  local n = #self:party()
  if key == "up" or key == "w" then
    if self.ask then self.ask.sel = 3 - self.ask.sel elseif self.menu then self.menu.sel = (self.menu.sel - 2) % 3 + 1 elseif n > 0 then self.sel = (self.sel - 2) % n + 1 end
  elseif key == "down" or key == "s" then
    if self.ask then self.ask.sel = 3 - self.ask.sel elseif self.menu then self.menu.sel = self.menu.sel % 3 + 1 elseif n > 0 then self.sel = self.sel % n + 1 end
  elseif key == "return" or key == "space" or key == "z" then self:a()
  elseif key == "escape" or key == "backspace" or key == "x" then self:b() end
  return true
end
function P:gamepadpressed(b)
  local m = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "return", b = "escape" }
  if m[b] then return self:keypressed(m[b]) end
  return true
end
function P:touchpressed(_, x, y)
  if self.sum then -- xd30s: a tap on the summary turns the page; on its left fifth it closes (B)
    local w = love.graphics.getWidth()
    return self:keypressed(x < w * 0.2 and "escape" or "right")
  end
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
      if r.ask then if self.ask and self.ask.sel == r.ask then self:a() elseif self.ask then self.ask.sel = r.ask end
      elseif r.menu then if self.menu and self.menu.sel == r.menu then self:a() elseif self.menu then self.menu.sel = r.menu end
      elseif r.member then if not self.menu and not self.ask then if self.sel == r.member then self:a() else self.sel = r.member end end end
      return true
    end
  end
  if self.menu or self.ask then self:b() end
  return true
end
function P:mousepressed(x, y, b) if b == 1 then return self:touchpressed(nil, x, y) end end

function P:xui() if self._ui == nil then local ok, u = pcall(function() return require("src.xd.Xd7Ui").get(self.f) end); self._ui = ok and u or false end; return self._ui or nil end
function P:font(size) self.fonts = self.fonts or {}; size = math.max(8, math.floor(size)); if not self.fonts[size] then self.fonts[size] = love.graphics.newFont(size) end; return self.fonts[size] end
function P:tx(s, x, y, size, col, align, w)
  local ui = self:xui()
  s = s or ""
  if ui then
    local fid = size >= 20 and 0 or 1
    local scale = size / (fid == 0 and 22 or 18)
    local tw = ui.g:textWidth(fid, s) * scale
    local xx = x
    if align == "center" and w then xx = x + (w - tw) / 2 elseif align == "right" and w then xx = x + w - tw end
    ui.g:text(fid, s, xx, y, { scale = scale, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } })
    return
  end
  local g = love.graphics
  g.setFont(self:font(size)); g.setColor(col or { 1, 1, 1, 1 })
  if align and w then g.printf(s, x, y, w, align) else g.print(s, x, y) end
end
function P:face(m)
  local okH, H = pcall(require, "src.xd.XdBattleHud")
  if not okH or not m or not m.species then return nil end
  local ok, img = pcall(H.face, self, m.species, m)
  return ok and img or nil
end
-- a face drawn in a square (the party panel's rule, Xd11Party: a square sheet of four faces -> the first)
function P:drawFace(img, x, y, size)
  local g = love.graphics
  local iw = math.min(img:getWidth(), img:getHeight())
  if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end
  g.setColor(1, 1, 1, 1)
  g.draw(img, g.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight()), x, y, 0, size / iw, size / iw)
end

local WHITE, DIM, GOLD = { 1, 1, 1, 1 }, { 0.65, 0.72, 0.78, 1 }, { 1, 0.86, 0.35, 1 }
function P:draw(L)
  local g = love.graphics
  if self.sum then -- xd30s: the summary over the screen
    local X38 = require("src.xd.Xd38Summary")
    if X38.overlayDone(self.sum) then self.sum = nil
    else g.setColor(0, 0, 0, 1); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h); local ok = pcall(X38.overlayDraw, self.sum, L); if ok then return end; self.sum = nil end
  end
  local v = L.view
  local s = math.min(v.w / 640, v.h / 480)
  local ox, oy = v.x + (v.w - 640 * s) / 2, v.y + (v.h - 480 * s) / 2
  local function X(x) return ox + x * s end
  local function Y(y) return oy + y * s end
  self.rects = {}
  g.setColor(0.04, 0.06, 0.12, 1); g.rectangle("fill", v.x, v.y, v.w, v.h)
  for k = 0, 23 do g.setColor(0.08, 0.16, 0.3, 0.18 + 0.1 * (k % 2)); g.rectangle("fill", v.x, Y(k * 20), v.w, 10 * s) end
  -- the title plate
  g.setColor(0.12, 0.3, 0.55, 0.95); g.rectangle("fill", X(24), Y(18), 592 * s, 40 * s, 12 * s)
  local rnd = select(2, M.setRound(self.id))
  self:tx(self:msg(M.MSG.choose, "Please choose four POKeMON."), X(40), Y(26), 22 * s, WHITE)
  if rnd then self:tx(("%d / %d"):format(rnd, M.ROUNDS), X(500), Y(26), 22 * s, GOLD, "right", 100 * s) end
  -- the party list
  for i, m in ipairs(self:party()) do
    local x, y, w, h = X(24), Y(70 + (i - 1) * 58), 300 * s, 52 * s
    local on = i == self.sel
    g.setColor(on and 0.75 or 0.1, on and 0.18 or 0.16, on and 0.16 or 0.24, 0.94); g.rectangle("fill", x, y, w, h, 14 * s)
    local img = self:face(m)
    if img then self:drawFace(img, x + 6 * s, y + 4 * s, 44 * s) end
    self:tx(m.name or "?", x + 58 * s, y + 4 * s, 20 * s, WHITE)
    self:tx(("Lv %d"):format(m.level or 0), x + 58 * s, y + 28 * s, 16 * s, DIM)
    local hp, mx = m.hp or 0, math.max(1, m.max or 1)
    g.setColor(0.15, 0.15, 0.15, 1); g.rectangle("fill", x + 130 * s, y + 34 * s, 110 * s, 8 * s)
    g.setColor(hp / mx > 0.5 and 0.3 or 0.95, hp / mx > 0.5 and 0.85 or 0.75, 0.3, 1); g.rectangle("fill", x + 130 * s, y + 34 * s, 110 * s * hp / mx, 8 * s)
    for k, j in ipairs(self.order) do
      if j == i then
        g.setColor(1, 0.8, 0.2, 1); g.circle("fill", x + w - 26 * s, y + h / 2, 16 * s)
        self:tx(tostring(k), x + w - 42 * s, y + h / 2 - 11 * s, 20 * s, { 0.1, 0.1, 0.1, 1 }, "center", 32 * s)
      end
    end
    self.rects[#self.rects + 1] = { x = x, y = y, w = w, h = h, member = i }
  end
  -- the entered POKeMON (right)
  g.setColor(0.1, 0.16, 0.26, 0.9); g.rectangle("fill", X(340), Y(70), 276 * s, 100 * s, 12 * s)
  for k = 1, M.PICK do
    local m = self:party()[self.order[k] or 0]
    local x, y = X(352 + (k - 1) * 66), Y(82)
    g.setColor(0.2, 0.3, 0.45, 1); g.rectangle("fill", x, y, 58 * s, 58 * s, 10 * s)
    local img = m and self:face(m)
    if img then self:drawFace(img, x + 5 * s, y + 5 * s, 48 * s) end
    self:tx(tostring(k), x, y + 60 * s, 16 * s, GOLD, "center", 58 * s)
  end
  -- SUMMARY (RECONSTRUCTED: the member's facts in the panel)
  local dm = self.detail and self:party()[self.detail]
  if dm then
    g.setColor(0.1, 0.16, 0.26, 0.9); g.rectangle("fill", X(340), Y(180), 276 * s, 120 * s, 12 * s)
    self:tx(("%s  Lv %d"):format(dm.name or "?", dm.level or 0), X(352), Y(188), 20 * s, WHITE)
    self:tx(("HP %d / %d"):format(dm.hp or 0, dm.max or 0), X(352), Y(214), 16 * s, DIM)
    local okT, T = pcall(require, "src.colosseum.battle.BattleText")
    local okD, d = pcall(function() return require("src.xd.XdBattle").data(self.f) end)
    for k, mv in ipairs(dm.moves or {}) do
      local nm = okT and okD and d and pcall(T.moveName, d.battle.moves, d.common, mv) and T.moveName(d.battle.moves, d.common, mv) or tostring(mv)
      self:tx(nm, X(352 + ((k - 1) % 2) * 130), Y(238 + math.floor((k - 1) / 2) * 24), 16 * s, WHITE)
    end
  end
  -- the member's menu (0x802EBB5C) at (350, 180)
  if self.menu then
    local ids = M.menuIds(self:isEntered(self.menu.i))
    for r, id in ipairs(ids) do
      local x, y, w, h = X(M.MENU_AT[1]), Y(M.MENU_AT[2] + 130 + (r - 1) * 40), 250 * s, 34 * s
      local on = r == self.menu.sel
      g.setColor(on and 0.75 or 0.1, on and 0.15 or 0.12, on and 0.15 or 0.16, 0.95); g.rectangle("fill", x, y, w, h, 14 * s)
      self:tx(self:msg(id, "?"), x + 16 * s, y + 6 * s, 20 * s, WHITE)
      self.rects[#self.rects + 1] = { x = x, y = y, w = w, h = h, menu = r }
    end
  end
  -- the question (0x800A2CF8): 35537 + YES / NO
  if self.ask then
    g.setColor(0.05, 0.05, 0.08, 0.92); g.rectangle("fill", X(24), Y(410), 592 * s, 56 * s, 12 * s)
    self:tx(self:msg(M.MSG.happy, "Are you happy with these choices?"), X(40), Y(426), 22 * s, WHITE)
    for r, lab in ipairs({ "YES", "NO" }) do
      local x, y, w, h = X(0x40 + 380), Y(0xC8 + 120 + (r - 1) * 40), 130 * s, 34 * s
      local on = r == self.ask.sel
      g.setColor(on and 0.75 or 0.1, on and 0.15 or 0.12, on and 0.15 or 0.16, 0.95); g.rectangle("fill", x, y, w, h, 14 * s)
      self:tx(lab, x, y + 6 * s, 20 * s, WHITE, "center", w)
      self.rects[#self.rects + 1] = { x = x, y = y, w = w, h = h, ask = r }
    end
  end
  g.setColor(1, 1, 1, 1)
end

-- open the screen over the field; done(members | nil)
function M.openScreen(s, id, done)
  local f = s.f
  if not f or f.battle then return false end
  local st = s.state or require("src.xd.XdState").get()
  local ok, scr = pcall(M.newScreen, f, st, id, function(members)
    f.battle = nil
    done(members)
  end)
  if not ok or not scr then log(s, "screen: " .. tostring(scr)); return false end
  pcall(function() require("src.colosseum.field.FieldBattle18").hookField(f) end)
  f.battle = scr
  M.screen = scr
  return true
end

-- the battle after the picks: doubles, the four picks against the deck row's first four
function M.fight(s, id, members, w)
  local XB = require("src.xd.XdBattle")
  M.stats.battles = M.stats.battles + 1
  XB.nextOpts = { double = true, members = members, foeMax = M.PICK } -- xd29s: XdBattle.start takes them for one start
  local prevSong = s.song
  local ok, why = XB.start(s, id, function(result)
    if prevSong then pcall(function() require("src.xd.XdMusic").play(s.f.cache, prevSong) end) end
    M.result = result
    if result == M.WON then M.stats.won = M.stats.won + 1 else M.stats.lost = M.stats.lost + 1 end
    log(s, ("battle %d ended: %s"):format(id, result == M.WON and "won" or "lost"))
    w.ended = true
  end)
  XB.nextOpts = nil
  local b = ok and s.f.battle
  if b and b.xdBattle and b.xdBattle.music and b.xdBattle.music > 0 then pcall(function() require("src.xd.XdMusic").play(s.f.cache, b.xdBattle.music) end) end
  if b and b.xdFoe and b.xdFoe.row and b.xdFoe.row.name and s.learnName then pcall(s.learnName, s, b.xdFoe.row.name) end
  if not ok then
    log(s, ("battle %d not started (%s): counted as lost"):format(id, tostring(why)))
    M.result = M.LOST
    w.ended = true
  else
    log(s, ("battle %d started: doubles, %d members"):format(id, #members))
  end
end

-- ---- the coupons' window (40.70 / 40.71): window 0x102, the count drawn in it ----------------------------------
function M.drawCoupons(f, L)
  local c = f.coupon29
  if not c or not L or not L.view then return end
  local st = f.scripts and f.scripts.state
  local n = st and st.coupons or 0 -- Xd10Field's 43.61 / 43.63
  local g = love.graphics
  local v = L.view
  local s = math.min(v.w / 640, v.h / 480)
  local ox, oy = v.x + (v.w - 640 * s) / 2, v.y + (v.h - 480 * s) / 2
  local x, y = ox + (c.x or 40) * s, oy + (c.y or 20) * s
  local okU, ui = pcall(function() return require("src.xd.Xd7Ui").get(f) end)
  local label, t = "POKé COUPONS", tostring(n)
  if okU and ui then
    local sc = s * 14 / 18
    local lw, nw = ui.g:textWidth(1, label) * sc, ui.g:textWidth(1, t) * sc
    local w = 12 * s + lw + 20 * s + nw + 12 * s
    g.setColor(0.08, 0.1, 0.16, 0.92); g.rectangle("fill", x, y, w, 36 * s, 10 * s)
    ui.g:text(1, label, x + 12 * s, y + 9 * s, { scale = sc, color = { 1, 1, 1, 1 } })
    ui.g:text(1, t, x + w - 12 * s - nw, y + 9 * s, { scale = sc, color = { 1, 0.86, 0.35, 1 } })
  else
    g.setColor(0.08, 0.1, 0.16, 0.92); g.rectangle("fill", x, y, 210 * s, 36 * s, 10 * s)
    g.setColor(1, 1, 1, 1)
    g.print(label .. "  " .. tostring(n), x + 12 * s, y + 12 * s)
  end
end

local function hookCoupons(f)
  if f._xd29hook then return end
  f._xd29hook = true
  local oDraw = f.draw
  f.draw = function(self, ...)
    local r = oDraw(self, ...)
    if self.coupon29 and not self.battle then pcall(function() M.drawCoupons(self, self:layout()) end) end
    return r
  end
end

M.hookCoupons = hookCoupons

function M.natives(s, nat)
  nat[40] = nat[40] or {}
  nat[43] = nat[43] or {}
  nat[43][39] = function()
    local c = M.heal(s.state)
    M.stats.heals = M.stats.heals + 1
    log(s, ("43.39: %d member(s) healed"):format(c))
    return 0
  end
  nat[40][72] = function(_, th, n)
    local id = A(n, 1)
    return s:wait(th, "battle", function(w)
      M.result = 0
      M.lastId = id
      local set, rnd = M.setRound(id)
      log(s, ("40.72 battle %d (set %s, round %s): the choose-four screen"):format(id, tostring(set), tostring(rnd)))
      local opened = M.openScreen(s, id, function(members)
        if not members or #members == 0 then M.result = M.LOST; w.ended = true; return end
        M.fight(s, id, members, w)
      end)
      if not opened then
        local party = s.state and s.state.party or {}
        M.fight(s, id, M.picked(party, { 1, 2, 3, 4 }), w)
      end
    end, function(w) return w.ended end)
  end
  nat[40][74] = function() return M.result or 0 end
  nat[40][70] = function(_, _, n)
    if s.f then s.f.coupon29 = { x = A(n, 1), y = A(n, 2) }; hookCoupons(s.f) end
    M.stats.coupons = M.stats.coupons + 1
    return 0
  end
  nat[40][71] = function() if s.f then s.f.coupon29 = nil end; return 0 end
  -- 35.73 mode 14 (14, msg, item, n) (0x8040C080 row 14 -> 0x801C50AC): the talk's line, then 0x801C8330 (item, n) ->
  -- 0x80121668 (4, item, n): the give without a "found" line (Xd21Box.give kind 4). EAGUN's set gifts (D7_out array 0x201).
  nat[35] = nat[35] or {}
  local o73 = nat[35][73]
  if o73 then
    nat[35][73] = function(vm, th, n)
      if A(n, 1) ~= 14 then return o73(vm, th, n) end
      local m14 = th.m14
      if not m14 or m14.pc ~= th.pc then m14 = { pc = th.pc, step = 1 }; th.m14 = m14 end
      if m14.step == 1 then
        local r = o73(vm, th, { recv = n.recv, top = function(k) if k == 1 then return { v = 1 } end return n.top(k) end }) -- the line as a plain talk (mode 1)
        if r == require("src.xd.XdScriptVM").BLOCK then return r end
        m14.step = 2
      end
      local item, qty = A(n, 3), A(n, 4)
      local r = s:wait(th, "message", function(w)
        log(s, ("35.73 mode 14: gift item %d x%d"):format(item, qty))
        M.stats.gifts = (M.stats.gifts or 0) + 1
        local ok = pcall(require("src.xd.Xd21Box").give, s, 4, item, qty, function() w.done = true end)
        if not ok then w.done = true end
      end, function(w) return w.done end)
      if r == require("src.xd.XdScriptVM").BLOCK then return r end
      th.m14 = nil
      return 0
    end
  end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if M.ON then pcall(M.natives, s, nat) end
    return nat
  end
end

pcall(function() local F = require("src.xd.Xd46Font"); F.wrap(P, "draw"); F.wrapFn(M, "drawCoupons") end) -- xd46m: the game's font (Xd46Font)
return M
