-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PARTY'S ACTION WINDOW AND THE SUMMARY AS THE GAME'S WINDOWS (round 14),
-- over field/FieldBag (installed after FieldBagWindows, before FieldMenuFlow).
--
-- FROM THE GAME'S DATA (start.dol's window rows, round 11's tables):
--   * window 0x6B (the field party's action window, natives 19 / 20 and the
--     field menu's POKeMON run it): a frame of three sprites (409..581 x
--     322..449) and four choosable text rows whose message ids name them
--     (summary / switch from pocket_menu 11023 / 11024, item / cancel from
--     common 317 / 308). Its row's byte 0 & 7 = sound set 1 (FieldMenuFlow plays them).
--     0x6C / 0x6D / 0x108 / 0x10F are the same frame with other rows (give /
--     deposit, shift / summary, send out / summary, summary / switch): the
--     battle / PC callers' (not used in the field).
--   * window 0x53 = the summary's frame (full screen: its first element is a
--     640 x 480 fill whose sprite 398 is a run-time picture), the left panel
--     (the POKeMON's picture box 19,116 195x177, name 36,316, species line
--     36,337 with the Lv label 11204 at 145,337, gender 194,316, item 36,392),
--     the page title box (430,47) and the exit label (7006 at 555,47).
--   * window 0x54 = the info page over it: the labels' message ids place
--     the trainer (11201) and trainer number (11202), the type (11203), the
--     six stats (11205-11210, values in the callback boxes at x 350 / 548),
--     experience / to the next level (11211 / 11212, values at 515), the EXP bar (343: frame 195 x 14,
--     344 its run-time fill), two text lines (186 / 206: the ability; 402 /
--     421: the nature line 11213).
-- RECONSTRUCTED (the callbacks that fill them are not read): the full-screen
-- fill colour, the chosen row's colour + hand, which value goes into which
-- unlabelled box (by its place next to its label), the EXP bar's fill. Types,
-- ability, nature and EXP are not in the port's party yet: their boxes stay
-- empty.

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")

local PA = {}
PA.DISABLE = false
PA.ACTION, PA.SUMMARY, PA.INFO = 0x6B, 0x53, 0x54
PA.LABEL_COLOUR = { 248 / 255, 168 / 255, 0, 1 } -- uifx1
PA.AFTER_GAP = 0 -- uifx1
PA.FILL = { 0, 0, 0, 1 }  -- reconstructed: the summary's full-screen fill (uifx1: black as Dolphin's panels, was navy 0.07 / 0.13 / 0.20)
PA.WHITE, PA.GOLD, PA.SHADOW = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0, 0, 0, 0.6 }
PA.ROWS = { "summary", "switch", "item", "cancel" }
-- the stat boxes of window 0x54, by their label's message id (value box = the
-- callback box on the same line right of the label)
PA.STAT_LABELS = { 11205, 11206, 11207, 11208, 11209, 11210 }
PA.EXP_LABELS = { 11211, 11212 }

local function isChoice(e) return math.floor(e.f / 0x80) % 2 == 1 end

-- the action window's rows: { el, label message id } top to bottom
function PA.actionRows(W)
  local rows = {}
  for _, el in ipairs(W:elements(PA.ACTION)) do
    if isChoice(el.e) and el.e.s == 0 then rows[#rows + 1] = el end
  end
  table.sort(rows, function(a, b) return a.e.y < b.e.y end)
  return rows
end

-- window 0x54's value boxes next to each label (same y +-3, the first box to its right)
function PA.valueBoxes(W, id)
  local labels, boxes = {}, {}
  for _, el in ipairs(W:elements(id)) do
    local e = el.e
    if e.s == 0 and (e.m or 0) > 0 then labels[e.m] = el end
    if e.s == 0 and (e.m or 0) == 0 and e.cb and e.h > 0 and e.h <= 20 then boxes[#boxes + 1] = el end
  end
  local out = {}
  for m, lab in pairs(labels) do
    local best
    for _, b in ipairs(boxes) do
      if math.abs(b.e.y - lab.e.y) <= 3 and b.e.x > lab.e.x and (not best or b.e.x < best.e.x) then best = b end
    end
    out[m] = { label = lab, box = best }
  end
  return out
end

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

-- a window's input sound (its row's byte 0 & 7 = the sound set; the window code plays
-- +0 open, +2 close, +4 move, +6 decide, +8 cancel - FORMATS.md)
function PA.sound(self, W, id, what)
  local w = W:window(id)
  local MF = require("src.colosseum.field.FieldMenuFlow")
  local doc = MF.tables(self.f)
  if not (w and type(w.f) == "number" and doc and doc.soundSets) then return nil end
  local set = doc.soundSets[math.floor(w.f / 256) % 8]
  local sid = set and set[what]
  if sid and sid > 0 then pcall(require("src.colosseum.ColosseumAudio").play, sid, self.f and self.f.cache) end
  return sid
end

function PA.install(B)
  pcall(require, "src.colosseum.field.FieldSummary15") -- round 15: the other fields and pages
  pcall(require, "src.colosseum.field.FieldSummary17") -- round 17: the POKeMON picture (its 3D model)
  local oKey, oDraw = B.keypressed, B.draw
  local A = { ["return"] = true, space = true, z = true, kpenter = true }
  local Bk = { escape = true, backspace = true, x = true }

  local function wins(self)
    if PA.DISABLE then return nil end
    local W = GameWindows.get(self.f)
    if W and W:window(PA.ACTION) and W:window(PA.SUMMARY) then return W end
    return nil
  end

  function B:keypressed(key)
    local u = self.ui
    local W = u and wins(self)
    if not W then return oKey(self, key) end
    local party = self:party()
    -- A on a member of the party page (not while an item is being used): the action window
    if u.kind == "party" and not u.use and A[key] and u.sel <= #party then
      if u.swap then
        local a, b = u.swap, u.sel
        party[a], party[b] = party[b], party[a]
        u.swap, u.note = nil, nil
        self.stats.switched = (self.stats.switched or 0) + 1
        return true
      end
      self.ui = { kind = "partyAction", sel = 1, mon = u.sel, back = u }
      PA.sound(self, W, PA.ACTION, "open")
      return true
    end
    if u.kind == "party" and u.swap and Bk[key] then u.swap, u.note = nil, nil; return true end
    if u.kind == "partyAction" then
      local n = #PA.actionRows(W)
      if key == "up" then u.sel = (u.sel - 2) % n + 1; PA.sound(self, W, PA.ACTION, "move")
      elseif key == "down" then u.sel = u.sel % n + 1; PA.sound(self, W, PA.ACTION, "move")
      elseif Bk[key] then self.ui = u.back; PA.sound(self, W, PA.ACTION, "cancel")
      elseif A[key] then
        local what = PA.ROWS[u.sel]
        PA.sound(self, W, PA.ACTION, what == "cancel" and "cancel" or "decide")
        if what == "summary" then
          self.ui = { kind = "summary", mon = u.mon, back = u.back, page = PA.INFO }
          PA.sound(self, W, PA.SUMMARY, "open")
        elseif what == "switch" then
          self.ui = u.back
          self.ui.swap = u.mon
          self.ui.note = clean(self:pocketText(11024, "SWITCH")) -- reconstructed prompt: the row's own label
        elseif what == "item" then
          self.ui = u.back
          self.ui.note = "No item to give."
        else self.ui = u.back end
      end
      return true
    end
    if u.kind == "summary" and u.page and PA.pageKey and PA.pageKey(self, W, u, key) then return true end -- round 15
    if u.kind == "summary" and u.page then
      if A[key] or Bk[key] then self.ui = u.back; PA.sound(self, W, PA.SUMMARY, "close"); return true end
      local n = #party
      if key == "up" and n > 1 then u.mon = (u.mon - 2) % n + 1 elseif key == "down" and n > 1 then u.mon = u.mon % n + 1 end
      return true
    end
    return oKey(self, key)
  end

  local function drawAction(self, W, ui, u)
    local o = { els = {}, skip = {} }
    local rows = PA.actionRows(W)
    W:drawWindow(ui, PA.ACTION, o)
    local th = ui:lineHeight(1)
    local K = require("src.colosseum.field.FieldSkin")
    for k, el in ipairs(rows) do
      local e = el.e
      local s = W:label(e.m, ui, 1) or self:pocketText(e.m, nil) or self:common(e.m, "?")
      local chev = PA.CHEVRON ~= false and k == u.sel and el.e.s2 and el.e.s2 > 0 -- uifx1: Dolphin - white rows, the chosen row's cursor chain (sprite 111 ..)
      ui:text(1, clean(s), e.x, e.y + (e.h - th) / 2, { color = (k == u.sel and not chev) and PA.GOLD or PA.WHITE, shadow = PA.SHADOW })
      if chev then
        local okU, U = pcall(require, "src.colosseum.field.UiFx1Msg")
        if not (okU and U.cursorChain(W, ui, PA.ACTION, el, 0, 0) > 0) then K.hand(ui, e.x - 14, e.y + e.h / 2, 0.42) end
      elseif k == u.sel then K.hand(ui, e.x - 14, e.y + e.h / 2, 0.42) end
    end
  end

  local function drawSummary(self, W, ui, u)
    local g = love.graphics
    local m = self:party()[u.mon] or {}
    -- the full-screen fill (element 0: sprite 398 is made at run time)
    g.setColor(PA.FILL)
    g.push(); g.origin()
    local sx, sy, sw, sh = g.getScissor()
    g.setScissor()
    g.rectangle("fill", 0, 0, g.getDimensions())
    if sx then g.setScissor(sx, sy, sw, sh) end
    g.pop()
    g.setColor(1, 1, 1, 1)
    -- flag-0x10 elements wait for an animation (skipped, as on the P*DA); the page-name
    -- pictures (three callback sprites at the top left) show one per page: the info page shows the first
    local P = require("src.colosseum.field.FieldPdaScreen")
    local o = P.windowOpts(W, ui, PA.SUMMARY, {})
    local names = {}
    for _, el in ipairs(W:elements(PA.SUMMARY)) do
      local e = el.e
      if e.cb and e.s > 0 and e.y >= 40 and e.y < 60 and e.w > 100 and e.h >= 30 then names[#names + 1] = el end
    end
    local pageK = PA.pageIndex and PA.pageIndex(u.page) or 1 -- round 15: the page's own picture
    for k, el in ipairs(names) do if k ~= pageK then o.skip[el.i] = true end end
    do local okU, U = pcall(require, "src.colosseum.field.UiFx1Summary"); if okU and U.tint then U.tint(W, U.PAGE[u.page or PA.INFO], u.moveInfo) end end -- uifx1: the page's colour on its frame pieces
    W:drawWindow(ui, PA.SUMMARY, o)
    if PA.picture then PA.picture(self, W, ui, u, m) end -- round 17: the model in the picture box
    W:drawWindow(ui, u.page or PA.INFO, P.windowOpts(W, ui, u.page or PA.INFO, {})) -- round 15: the page's window
    require("src.colosseum.field.GameWindows").TINT = nil -- uifx1
    do local okU, U = pcall(require, "src.colosseum.field.UiFx1Summary"); if okU and U.drawBall then pcall(U.drawBall, W, ui, m) end end -- uifx1: the caught-in ball mark (Dolphin)
    local th = ui:lineHeight(1)
    local function put(e, s, opts)
      if not (e and s) then return end
      opts = opts or {}
      local y = e.h > 24 and e.y or e.y + (e.h - th) / 2
      ui:text(1, s, e.x, y, { color = opts.color or PA.WHITE, shadow = PA.SHADOW, align = opts.align, w = opts.align and e.w or nil })
    end
    -- window 0x53's text boxes by place
    local L = {}
    for _, el in ipairs(W:elements(PA.SUMMARY)) do
      local e = el.e
      if e.s == 0 and e.h > 0 and e.h <= 20 then
        if e.m and e.m > 0 then L["m" .. e.m] = e
        elseif e.y >= 300 and e.y < 330 and e.w >= 60 then L.name = e
        elseif e.y >= 300 and e.y < 330 then L.gender = e
        elseif e.y >= 330 and e.y < 350 and e.w >= 60 then L.species = e
        elseif e.y >= 380 then L.item = e
        elseif e.y < 80 and e.w >= 60 then L.title = e end
      end
    end
    put(L.name, m.name or "?")
    put(L.species, "/" .. (m.speciesName or m.name or "")) -- uifx1: Dolphin's summary prints the species as "/UMBREON"
    do local gi = (m.gender == 0 or m.gender == "m" or m.gender == "M") and 0 or ((m.gender == 1 or m.gender == "f" or m.gender == "F") and 1 or nil); local gs, gc = require("src.colosseum.front.Gender50").sign(W, gi, ui, 1); if not m.egg and gs then put(L.gender, gs, { color = gc }) end end -- r50: the gender sign (message 0xD67 / 0xD68 in its colour) in its box
    do local sh = self.shop and self:shop(); if (m.item or 0) > 0 and sh and sh.itemName then put(L.item, sh:itemName(m.item)) end end -- r50: the held item's name in the ITEM box
    local lv = L["m11204"]
    if lv then
      local lab = clean(W:label(11204, ui, 1) or "Lv")
      put(lv, lab .. tostring(m.level or "?"), { align = "right" })
    end
    if u.page == (PA.INFO_HINT_PAGE or 0x56) then put(L.title, clean(self:pocketText(11215, "INFO")), { align = "center" }) end -- uifx1: Dolphin shows "A INFO" on the MOVES page (A = the move info), not on INFO
    local exit = L["m7006"]
    if exit then put(exit, clean(W:label(7006, ui, 1) or "")) end
    -- round 15: the other pages draw their own values (FieldSummary15)
    if u.page ~= PA.INFO then
      if PA.extra then PA.extra(self, W, ui, u, put, m, L) end
      g.setColor(1, 1, 1, 1)
      return
    end
    -- window 0x54: labels + values
    local vb = PA.valueBoxes(W, PA.INFO)
    for mid, v in pairs(vb) do
      local lab = clean(W:label(mid, ui, 1) or self:pocketText(mid, "") or "")
      local raw = W:text(mid) or self:pocketText(mid, "") or ""
      local col = (PA.LABEL_COLOUR and type(raw) == "string" and raw:find("^\1" .. "8")) and PA.LABEL_COLOUR or nil -- uifx1: the label's colour code 0x38 (Dolphin: orange 248, 168, 0)
      if not mid or mid ~= 11213 then put(v.label.e, lab, col and { color = col } or nil) end
    end
    local st = m.stats or {}
    for k, mid in ipairs(PA.STAT_LABELS) do
      local v = vb[mid]
      local val = st[k]
      if k == 1 and m.max then val = ("%d/%3d"):format(m.hp or m.max, m.max) end -- uifx1: Dolphin "91/ 93"
      if v and v.box and val then put(v.box.e, tostring(val), { align = "right" }) end
    end
    -- OT / ID No.: the value right after the label inside the same box
    local N = require("src.colosseum.field.FieldNames")
    local names = N.get(self.f)
    local function after(mid, value)
      local v = vb[mid]
      if not (v and value) then return end
      local e = v.label.e
      local lab = clean(W:label(mid, ui, 1) or "")
      local lw = ui:textWidth(1, lab) or (#lab * 9)
      ui:text(1, value, e.x + lw + (PA.AFTER_GAP or 10), e.y + (e.h - th) / 2, { color = PA.WHITE, shadow = PA.SHADOW }) -- uifx1: Dolphin "OT/WES", "ID No.08447" (no gap)
    end
    local otName, otId = require("src.colosseum.PlayerName").trainer(m, names and names.player) -- myname2: a traded POKeMON's own trainer
    after(11201, otName or names and names.player)
    local okC, Card = pcall(require, "src.colosseum.field.FieldCard")
    if okC and Card then
      local okc, c = pcall(Card.get, self.f)
      if okc and c then after(11202, otName and (otId or "?????") or c:idText()) end
    end
    if PA.extra then PA.extra(self, W, ui, u, put, m, L, vb) end -- round 15: type, ability, nature, EXP
    g.setColor(1, 1, 1, 1)
  end

  function B:draw(L)
    local u = self.ui
    local W = u and (u.kind == "partyAction" or (u.kind == "summary" and u.page)) and wins(self)
    local ui = W and GameUi.get(self.f)
    if not (W and ui) then return oDraw(self, L) end
    if u.kind == "partyAction" then
      -- the party page under the action window
      self.ui = u.back
      oDraw(self, L)
      self.ui = u
      ui:begin(L)
      drawAction(self, W, ui, u)
      ui:finish()
      return
    end
    ui:begin(L)
    drawSummary(self, W, ui, u)
    ui:finish()
  end
  -- round 15: the bag's item actions as the game lists them (sees the keys first)
  pcall(function() require("src.colosseum.field.FieldBag15").install(B) end)
end

return PA
