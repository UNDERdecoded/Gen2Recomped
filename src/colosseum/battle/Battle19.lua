-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 19 ON TOP OF THE ROUND-18 BATTLE (battle/BattleApp): installed once by
-- BattleApp (its last line). Everything here is new code; BattleApp's own
-- methods are wrapped, not edited.
--
-- THE HP BOXES (windows 0x45-0x4A) drawn the way start.dol's two element
-- callbacks pick their pieces (0x80011EA4 draws, 0x80012858 shows / hides;
-- both switch on the element id) from the box's data (filled by 0x8011FDC8):
--   +0x16 the foe flag: hides the EXP / heart strip, and the HP numbers
--   +0x29 the Shadow state (0 none, 1 Shadow, 2 Hyper Mode): 0 shows the plain
--         body + frame (sprites 63 / 64) and the EXP strip (426 + the fill
--         sprite 428); 1 / 2 the purple body + frame (11 / 10) and the heart
--         strip (67, the fill 427 under the segments 16)
--   the HP bar: sprite 433 (more than 50 %), 432 (more than 20 %), 429, its
--         width ceil(hp * w / max); while the HP moves the old width is under
--         it in 0x008000 / 0x646400 / 0x800000; the shown HP and the numbers
--         run from the old value to the new one
--   the numbers: the HP right-aligned at x 24, "/" at 32, the max at the
--         element's right edge; the level right-aligned
--   +0x24 the status sprite: 58 poison / bad poison, 59 paralysis, 60 burn,
--         61 freeze, 62 sleep (conditions 3-8 in the game's order)
--   +0x26 the face: drawn into the 42 x 42 element (0x8010B9E8): the face id
--         of the species row (Battle19Import) -> a poke_face texture
-- RECONSTRUCTED: the two no-callback elements on the frame (sprites 421 / 65,
-- alpha 204) are not drawn (nothing in the box's code shows them); sprite rows
-- that name common's menu003 but whose rectangle is a piece of the window's
-- other atlas (63: menu001's plain body, 17: menu_009's left cap) are drawn
-- from that atlas (the shape of the atlases says so; how the game resolves
-- texture 0xEE in battle is not read); the gender mark (0xD67 / 0xD68 are
-- not resolved: U+2642 / U+2640 when the font has them); the message box
-- backing (the field's message box art, window 0x50's rectangle padded).
--
-- THE COMMANDS: PKMN (window 0x63's party page, as the field's party menu:
-- the battle's own party code is not read), ITEMS (the bag's HP items + BALLS:
-- a list on the field's dark window), CALL (the call lines; no Hyper Mode
-- yet), the KO switch asks which POKeMON comes in. A BALL on a Shadow POKeMON
-- is a Snag: the Gen 3 catch formula with the Shadow table's catch rate
-- (RECONSTRUCTED: the ball bonuses 1 / 1.5 / 2 / 255 by item id 4 / 3 / 2 / 1);
-- on another trainer's POKeMON the partner's "not a SHADOW POKeMON" line.
-- EXP after a foe falls: Gen 3 (base EXP * level / 7, x 1.5 in a trainer
-- battle, split over the player's POKeMON in battle), level-ups recompute the
-- stats (HP grows by the max's change), moves from the species' level-up list
-- (the disc's) are learned into a free slot, else "did not learn" (the
-- forget-a-move menu is not ported). The trainers' lines (the trainer row's
-- three text ids: before / the trainer won / the trainer lost) come from
-- fight_common's fight + tool_fight tables.

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")
local R = require("src.colosseum.battle.BattleRules")

local M = {}
M.HP_ROLE = { "heartStrip", "face", "body", "frame", "shadowBody", "shadowFrame", "hpLabel", "lvLabel", "hpText",
  "level", "name", "status", "hpFill", "expStrip", "expFill", "heartVis", "heartFill", "pic421", "pic65" }
M.SPR = { GREEN = 433, YELLOW = 432, RED = 429, EXP = 428, HEART = 427 }
M.STATUS_SPRITE = { psn = 58, tox = 58, par = 59, brn = 60, frz = 61, slp = 62 }
M.DRAIN = { { 0, 0x80 / 255, 0 }, { 0x64 / 255, 0x64 / 255, 0 }, { 0x80 / 255, 0, 0 } }
M.TEXT = { GAINED = 30002, GREW = 30005, LEARNED = 30006, TRYING = 30007, FOUR = 30008, NOT_LEARN = 30012,
  ENOUGH = 30335, GO = 30330, USED = 30363, REGAINED = 30070, SNAG = 30467, GOTCHA = 30495, FREE = 30496,
  ALMOST = { 30496, 30489, 30490, 30488 }, NOT_SHADOW = 30466, CALLED = 30468, RESPONDED = 30470,
  FAINTED = 30465, NO_ENERGY = 30462, ALREADY = 30460 }
M.BALL_BONUS = { [1] = 255, [2] = 2, [3] = 1.5, [4] = 1 }
M.BALL_POCKET, M.HEAL_POCKET = 1, 2
M.PARTY_WINDOW = 0x63
M.stats = { snags = 0, snagTries = 0, items = 0, switches = 0, exp = 0, levels = 0, learned = 0 }

local WHITE, GOLD, GREY, SHADOW = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0.55, 0.55, 0.55, 1 }, { 0, 0, 0, 0.6 }
local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

-- ---- data ------------------------------------------------------------------------------------
function M.data(f)
  if f._battle19 ~= nil then return f._battle19 or nil end
  local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Battle19Import").PATH)
  f._battle19 = ok and type(v) == "table" and v or false
  return f._battle19 or nil
end

local function loadText(f, name)
  local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/" .. name .. ".lua")
  return ok and type(v) == "table" and v or nil
end

-- ---- pure rules (tested headless) --------------------------------------------------------------
-- Gen 3 EXP for beating `foe`: floor(base * level / 7), x 1.5 in a trainer battle, split over n
function M.expGain(baseExp, level, n, trainer)
  local e = math.floor((baseExp or 0) * (level or 1) / 7)
  if trainer then e = math.floor(e * 3 / 2) end
  return math.max(1, math.floor(e / math.max(1, n or 1)))
end

-- Gen 3 catch: (caught, shakes) for max / hp / rate / ball bonus / status, rand(n) -> 0..n-1
function M.catch(maxHp, hp, rate, bonus, status, rand)
  if bonus >= 255 then return true, 4 end
  local st = (status == "slp" or status == "frz") and 2 or ((status and status ~= "") and 1.5 or 1)
  local a = math.floor(((3 * maxHp - 2 * hp) * (rate or 0) * bonus) / (3 * maxHp) * st)
  if a >= 255 then return true, 4 end
  if a <= 0 then return false, 0 end
  local b = math.floor(1048560 / math.sqrt(math.sqrt(16711680 / a)))
  for k = 1, 4 do if rand(65536) >= b then return false, k - 1 end end
  return true, 4
end

-- the HP bar's colour band (0 green, 1 yellow, 2 red) and its width, as 0x80011EA4 computes them
function M.hpBand(hp, max)
  if hp <= max * 20 / 100 then return 2 end
  if hp <= max * 50 / 100 then return 1 end
  return 0
end
function M.barWidth(v, max, w)
  if max <= 0 or v <= 0 then return 0 end
  return math.floor((v * w + max - 1) / max)
end

-- which HP box elements show (start.dol 0x80011EA4 / 0x80012858): role -> bool
function M.visible(role, shadow, foe)
  if role == "heartStrip" or role == "heartVis" or role == "heartFill" then return shadow ~= 0 and not foe end
  if role == "expStrip" or role == "expFill" then return shadow == 0 and not foe end
  if role == "body" or role == "frame" then return shadow == 0 end
  if role == "shadowBody" or role == "shadowFrame" then return shadow ~= 0 end
  if role == "hpText" then return not foe end
  if role == "pic421" or role == "pic65" then return false end
  return true
end

-- EXP into the current level / to the next (SummaryImport's Gen 3 table)
function M.expProgress(m)
  m = require("src.colosseum.battle.ExpBar1").view(m) -- expbar1
  local I = require("src.colosseum.SummaryImport")
  local g = m.growth or 0
  local lo, hi = I.expFor(g, m.level), I.expFor(g, m.level + 1)
  return math.max(0, (m.exp or lo) - lo), math.max(1, hi - lo)
end

-- ---- sprites: an atlas fix for battle windows ---------------------------------------------------
local function overlapArea(ax, ay, aw, ah, b)
  local x0, y0 = math.max(ax, b.x), math.max(ay, b.y)
  local x1, y1 = math.min(ax + aw, b.x + b.w), math.min(ay + ah, b.y + b.h)
  if x1 <= x0 or y1 <= y0 then return 0 end
  return (x1 - x0) * (y1 - y0)
end
local function pieceCover(ui, tex, sp)
  local t = ui.doc.textures[tex]
  if not t then return 0 end
  if sp.x + sp.w > t.w + 2 or sp.y + sp.h > t.h + 2 then return 0 end
  local best = 0
  for _, p in ipairs(t.parts or {}) do
    local a = overlapArea(sp.x, sp.y, sp.w, sp.h, p)
    -- a piece much bigger than the rectangle (a whole merged band) still covers it
    if a > best then best = a end
  end
  return best / math.max(1, sp.w * sp.h)
end

-- per window: { [sprite] = texture } for rows naming menu003 whose rectangle is a piece of the
-- window's other atlas and not of menu003 (RECONSTRUCTED rule: see the header)
function M.atlasFix(W, ui, id)
  W.fix19 = W.fix19 or {}
  local fx = W.fix19[id]
  if fx then return fx end
  fx = {}
  local other
  for _, el in ipairs(W:elements(id)) do
    local sp = el.e.s > 0 and W.doc.sprites[el.e.s]
    if sp and type(sp.t) == "string" and sp.t ~= "menu003" and not sp.t:match("^menu_033") then other = other or sp.t end
  end
  if other then
    for _, el in ipairs(W:elements(id)) do
      local sp = el.e.s > 0 and W.doc.sprites[el.e.s]
      -- ... and has a twin of its size among the window's sprites on the other atlas (63 = 11's
      -- size: the plain and the Shadow body; 17 = 19's: the left and the right cap)
      local twin = false
      for _, el2 in ipairs(W:elements(id)) do
        local sp2 = el2.e.s > 0 and W.doc.sprites[el2.e.s]
        if sp2 and sp2.t == other and sp2.w == (sp and sp.w) and sp2.h == (sp and sp.h) then twin = true end
      end
      if sp and sp.t == "menu003" and twin and pieceCover(ui, "menu003", sp) < 0.5 and pieceCover(ui, other, sp) >= 0.5 then fx[el.e.s] = other end
    end
  end
  fx._atlas = other
  W.fix19[id] = fx
  return fx
end

-- GameWindows:sprite with the fix when a battle window is drawn (M.active set around the draw)
local origSprite = GameWindows.sprite
function GameWindows:sprite(s, winTex)
  local fx = M.activeFix
  if fx and s and fx[s] then
    local sp = self.doc.sprites[s]
    if sp then return fx[s], sp end
  end
  return origSprite(self, s, winTex)
end

local function drawSprite(W, ui, s, x, y, w, h, fx)
  local sp = s and s > 0 and W.doc.sprites[s]
  if not sp then return end
  local tex = (fx and fx[s]) or sp.t
  -- texture 0: a picture the game makes at run time on the window's own atlas (sprite 10, the
  -- Shadow frame, sits on menu001 under the plain frame)
  if type(tex) ~= "string" then tex = fx and fx._atlas end
  if type(tex) ~= "string" then return end
  if w < 0 then
    love.graphics.push(); love.graphics.translate(x - w, y); love.graphics.scale(-1, 1)
    ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, -w, h)
    love.graphics.pop()
  else
    ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, w, h)
  end
end

-- ---- the HP box ---------------------------------------------------------------------------------
function M.faceImage(self, m)
  if m.faceImg ~= nil then return m.faceImg or nil end
  local d = M.data(self.f)
  local B = require("src.colosseum.Battle19Import")
  local file = d and B.faceFile(d, m.species, m.shiny)
  local ui = GameUi.get(self.f)
  local img = file and ui and ui:image(file)
  m.faceImg = img or false
  return img
end

-- the HP shown and the value it is moving from (the current "hp" event)
local function hpShown(self, m)
  local e = self.cur
  if e and e.t == "hp" and e.mon == m and m.shown then return m.shown, e.from end
  -- the rules run the whole turn at once: the box keeps the HP its last "hp" event showed
  return m.disp or m.hp, nil
end

function M.hpBox(self, W, ui, id, m, foe)
  local w = W:window(id)
  if not w then return end
  m = require("src.colosseum.battle.ExpBar1").view(m) -- expbar1
  local g = love.graphics
  local fx = M.atlasFix(W, ui, id)
  local shadow = m.hyper and 2 or (m.shadowId and 1 or 0)
  local hp, from = hpShown(self, m)
  local max = math.max(1, m.max)
  for k, el in ipairs(W:elements(id)) do
    local role = M.HP_ROLE[k]
    local e = el.e
    local x, y = w.x + e.x, w.y + e.y
    if role and M.visible(role, shadow, foe) then
      g.setColor(1, 1, 1, e.a / 255)
      if role == "face" then
        local img = M.faceImage(self, m)
        if img then
          g.setColor(1, 1, 1, 1)
          local q = ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight()))
          local aw = math.abs(e.w)
          if e.w < 0 then g.draw(img, q, x + aw, y, 0, -aw / 42, e.h / 42) else g.draw(img, q, x, y, 0, aw / 42, e.h / 42) end
        end
      elseif role == "hpFill" then
        if from and from > hp then
          local c = M.DRAIN[M.hpBand(from, max) + 1]
          g.setColor(c[1], c[2], c[3], 1)
          g.rectangle("fill", x, y, M.barWidth(from, max, e.w), e.h)
          g.setColor(1, 1, 1, 1)
        end
        local band = M.hpBand(hp, max)
        local s = ({ M.SPR.GREEN, M.SPR.YELLOW, M.SPR.RED })[band + 1]
        local bw = M.barWidth(hp, max, e.w)
        if bw > 0 then drawSprite(W, ui, s, x, y, bw, e.h, fx) end
      elseif role == "expFill" then
        local have, need = M.expProgress(m)
        local bw = M.barWidth(have, need, e.w)
        if bw > 0 then drawSprite(W, ui, M.SPR.EXP, x, y, bw, e.h, fx) end
      elseif role == "heartFill" then
        -- round 20: counter / max wide (0x80012758: the fill 427, at least 1 px while above 0); full
        -- when the gauge is not known (round 19's drawing)
        local hw = e.w
        if m.heartPts and m.heartCounter then
          local cur = math.min(m.heartCounter / 100, m.heartPts)
          hw = cur > 0 and math.max(1, math.floor(cur * e.w / m.heartPts)) or 0
        end
        if hw > 0 then drawSprite(W, ui, M.SPR.HEART, x, y, hw, e.h, fx) end
        drawSprite(W, ui, e.s, x, y, e.w, e.h, fx)
      elseif role == "status" then
        local st = m.dispSet and m.dispStatus or (not m.dispSet and m.status) or nil
        local s = st and M.STATUS_SPRITE[st]
        if s then drawSprite(W, ui, s, x, y, e.w, e.h, fx) end
      elseif role == "name" then
        local gch = m.gender == 0 and "\226\153\130" or (m.gender == 1 and "\226\153\128" or nil)
        local f1 = ui:font(1)
        -- round 20: name + mark fit before the box's "Lv" label (a long name is drawn narrower)
        local nsc = 0.8
        local lvE = W:elements(id)[8]
        if lvE and lvE.e and lvE.e.x > e.x then
          local room = (w.x + lvE.e.x - 2) - x - (gch and ui:textWidth(1, gch) * 0.8 + 2 or 0)
          local nw = ui:textWidth(1, m.name) * 0.8
          if nw > room and room > 20 then nsc = 0.8 * room / nw end
        end
        ui:text(1, m.name, x, y - 4, { color = WHITE, shadow = SHADOW, scale = nsc })
        if gch and f1 and f1.glyphs and f1.glyphs[m.gender == 0 and 0x2642 or 0x2640] then
          local tw = ui:textWidth(1, m.name) * nsc
          -- round 20: never past the box's "Lv" label (long names put the mark over it)
          local lvEl = W:elements(id)[8]
          local gw = ui:textWidth(1, gch) * 0.8
          local gx = x + tw + 2
          if lvEl and lvEl.e and lvEl.e.x > e.x then gx = math.max(x + tw, math.min(gx, w.x + lvEl.e.x - gw - 2)) end
          ui:text(1, gch, gx, y - 4, { color = m.gender == 0 and { 0.45, 0.7, 1, 1 } or { 1, 0.5, 0.55, 1 }, shadow = SHADOW, scale = 0.8 })
        end
      elseif role == "level" then
        ui:text(1, tostring(m.level), x, y - 3, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "right", w = e.w })
      elseif role == "hpText" then
        local cur = math.floor(hp + 0.5)
        ui:text(1, tostring(cur), x, y - 3, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "right", w = 24 })
        ui:text(1, "/", x + 26, y - 3, { color = WHITE, shadow = SHADOW, scale = 0.8 })
        ui:text(1, tostring(m.max), x, y - 3, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "right", w = e.w })
      elseif role ~= "heartVis" and e.s > 0 then
        drawSprite(W, ui, e.s, x, y, e.w, e.h, fx)
      end
    end
  end
  g.setColor(1, 1, 1, 1)
end

function M.hpBoxes(self, W, ui)
  for k = 1, 2 do
    for i, m in ipairs(self.b.sides[k].active) do
      local a = self.actors[m]
      local id = self.WIN.HP[k][i]
      if a and not a.hidden and not m.caught then M.hpBox(self, W, ui, id, m, k == 2) end
    end
  end
end

-- the message line on the field's message-box art (RECONSTRUCTED backing), window 0x50's rectangle
function M.messageBox(self, W, ui)
  local m = self.msg
  if not m or not m.text or m.text == "" then return end
  local e = W.doc.elements[self.MSG_EL]
  local x, y, w, h = 53, 378, 535, 64
  if e then x, y, w, h = e.x, e.y, e.w, e.h end
  local K = require("src.colosseum.field.FieldSkin")
  if not K.window(ui, x - 18, y - 14, w + 36, h + 26) then
    love.graphics.setColor(0.02, 0.05, 0.12, 0.78)
    love.graphics.rectangle("fill", x - 10, y - 8, w + 20, h + 16, 10, 10)
    love.graphics.setColor(1, 1, 1, 1)
  end
  local shown = m.full and #m.text or math.floor(m.t * self.TYPE_SPEED)
  local lh = ui:lineHeight(1)
  local yy, used = y + 2, 0
  for ln in (m.text .. "\n"):gmatch("(.-)\n") do
    local left = shown - used
    if left <= 0 then break end
    ui:text(1, ln, x + 6, yy, { color = WHITE, shadow = SHADOW, max = left })
    used = used + #ln + 1
    yy = yy + lh + 2
  end
end

-- ---- the party page and the bag in battle ----------------------------------------------------------
local function party(self) return self.b.sides[1].party end
local function shop(self) return self.f.scripts and self.f.scripts.shop end

function M.bagItems(self)
  local s = shop(self)
  local d = s and s:items()
  local out = {}
  if not (s and d and d.items) then return out end
  -- items already chosen this turn (the other POKeMON's choice) are taken out
  local held = {}
  for _, ch in ipairs(self.choices or {}) do if ch.item then held[ch.item] = (held[ch.item] or 0) + 1 end end
  for id, n in pairs(s.st.bag) do
    local it = d.items[id]
    n = n - (held[id] or 0)
    if n > 0 and it and ((it.b == M.HEAL_POCKET and (it.v or 0) > 0) or it.b == M.BALL_POCKET) then out[#out + 1] = id end
  end
  table.sort(out, function(a, b)
    local ia, ib = d.items[a], d.items[b]
    if ia.b ~= ib.b then return ia.b > ib.b end
    return a < b
  end)
  return out
end

function M.drawParty(self, W, ui, c)
  local K = require("src.colosseum.field.FieldSkin")
  local list = party(self)
  local fx = M.atlasFix(W, ui, M.PARTY_WINDOW)
  M.activeFix = fx
  W:drawWindow(ui, M.PARTY_WINDOW)
  M.activeFix = nil
  local ch = W:choices(M.PARTY_WINDOW)
  for i, m in ipairs(list) do
    local e = ch[i] and ch[i].e
    if e then
      local x, y, bw, bh = e.x, e.y, math.abs(e.w), e.h
      local sel = i == c.sel
      K.put(ui, "WIDE", x, y, bw, bh, 16)
      local img = M.faceImage(self, m)
      local fs = math.min(42, bh - 8)
      if img then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(img, ui:quad(img, 0, 0, 42, 42), x + 8, y + (bh - fs) / 2, 0, fs / 42, fs / 42) end
      local big = bh >= 80
      local tx = x + 14 + fs
      local ty = big and y + 14 or y + 6
      local active = false
      for _, a in ipairs(self.b.sides[1].active) do if a == m then active = true end end
      ui:text(K.F_MENU, m.name, tx, ty, { color = sel and GOLD or (R.alive(m) and WHITE or GREY), shadow = SHADOW })
      ui:text(K.F_MENU, ("Lv%d"):format(m.level), x, ty, { color = WHITE, shadow = SHADOW, align = "right", w = bw - 14 })
      local hy = big and y + 50 or y + 32
      -- the HP box's own pieces: sprite 422 ("HP" + the frame) and the fill at +27, +2 (126 wide)
      drawSprite(W, ui, 422, tx, hy, 156, 11, nil)
      local fw = M.barWidth(m.hp, math.max(1, m.max), 126)
      if fw > 0 then drawSprite(W, ui, ({ M.SPR.GREEN, M.SPR.YELLOW, M.SPR.RED })[M.hpBand(m.hp, math.max(1, m.max)) + 1], tx + 27, hy + 2, fw, 7, nil) end
      ui:text(K.F_SMALL or K.F_MENU, ("%d/%d"):format(m.hp, m.max), x, hy - 3, { color = WHITE, shadow = SHADOW, align = "right", w = bw - 14 })
      if active then ui:text(K.F_SMALL or K.F_MENU, "*", x + 2, y + 2, { color = GOLD, shadow = SHADOW }) end
      if sel then K.hand(ui, x + 10, y + bh / 2, 0.5) end
    end
  end
  local pe = W:elements(M.PARTY_WINDOW)[6]
  -- the prompts are the field party page's (pocket_menu 11105 / 11101)
  self.pocket19 = self.pocket19 or loadText(self.f, "pocket_menu") or {}
  local note = c.note or clean(self.pocket19[c.purpose == "item" and 11105 or 11101] or (c.purpose == "item" and "Use on which POKeMON?" or "Choose a POKeMON."))
  if pe then ui:text(K.F_MENU, note, pe.e.x, pe.e.y, { color = WHITE, shadow = SHADOW }) end
end

function M.drawBag(self, W, ui, c)
  local K = require("src.colosseum.field.FieldSkin")
  local s = shop(self)
  local items = c.items or {}
  local x, y, w = 192, 110, 256
  local rows = math.max(1, #items)
  local h = 24 + rows * 30
  K.window(ui, x, y, w, h)
  if #items == 0 then
    ui:text(K.F_MENU, "No items to use.", x + 20, y + 14, { color = GREY, shadow = SHADOW })
  end
  for i, id in ipairs(items) do
    local yy = y + 12 + (i - 1) * 30
    local sel = i == c.sel
    ui:text(K.F_MENU, s:itemName(id), x + 34, yy, { color = sel and GOLD or WHITE, shadow = SHADOW })
    ui:text(K.F_MENU, ("x%d"):format(s.st.bag[id] or 0), x, yy, { color = WHITE, shadow = SHADOW, align = "right", w = w - 18 })
    if sel then K.hand(ui, x + 28, yy + 10, 0.45) end
  end
  if c.note then ui:text(1, c.note, 40, 296, { color = GOLD, shadow = SHADOW, scale = 0.75 }) end
end

-- ---- the turn: switches, items, balls, calls before the moves ------------------------------------
local function itemName(self, id) local s = shop(self); return s and s:itemName(id) or ("ITEM " .. id) end

function M.partnerName(self)
  local ok, names = pcall(function() return require("src.colosseum.field.FieldNames").get(self.f) end)
  return ok and type(names) == "table" and names.partner or "RUI"
end

function M.doSwitch(self, ch, ev)
  local side = self.b.sides[1]
  local out, to = ch.mon, ch.to
  local slot = out.slot or 1
  ev[#ev + 1] = { t = "msg", id = M.TEXT.ENOUGH, vars = { [0x0D] = out } }
  side.active[slot] = to
  to.slot, to.side = slot, 1
  out.stages = { atk = 0, def = 0, spa = 0, spd = 0, spe = 0, acc = 0, eva = 0 }
  out.confused = nil
  ev[#ev + 1] = { t = "switch", side = 1, slot = slot, mon = to, out = out }
  ev[#ev + 1] = { t = "msg", id = M.TEXT.GO, vars = { [0x0D] = to } }
  M.stats.switches = M.stats.switches + 1
end

function M.doItem(self, ch, ev)
  local s = shop(self)
  local d = s and s:items()
  local it = d and d.items and d.items[ch.item]
  local m = ch.target
  if not (it and m) then return end
  ev[#ev + 1] = { t = "msg", id = M.TEXT.USED, vars = { [0x13] = "WES", [0x29] = itemName(self, ch.item) } }
  s:add(ch.item, -1)
  M.stats.items = M.stats.items + 1
  if R.alive(m) and m.hp < m.max then
    local from = m.hp
    m.hp = math.min(m.max, m.hp + (it.v or 0))
    ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp }
    ev[#ev + 1] = { t = "msg", id = M.TEXT.REGAINED, vars = { [0x10] = m } }
  else
    ev[#ev + 1] = { t = "msg", id = 30279 }
  end
end

function M.doBall(self, ch, ev)
  local m = ch.target
  local s = shop(self)
  if not (m and R.alive(m)) then return end
  if not m.shadowId then
    ev[#ev + 1] = { t = "msg", id = M.TEXT.NOT_SHADOW, vars = { [0x2C] = M.partnerName(self) } }
    return
  end
  if s then s:add(ch.item, -1) end
  M.stats.snagTries = M.stats.snagTries + 1
  ev[#ev + 1] = { t = "msg", id = M.TEXT.SNAG, vars = { [0x13] = "WES" } }
  local d = M.data(self.f)
  local row = d and d.shadow and d.shadow[m.shadowId]
  local rate = row and row.rate or 45
  local ok, shakes = M.catch(m.max, m.hp, rate, M.BALL_BONUS[ch.item] or 1, m.status, self.b.rand)
  ev[#ev + 1] = { t = "motion", mon = m, motion = "damage" }
  if ok then
    m.caught = true
    m.caughtHp = m.hp
    m.hp = 0
    ev[#ev + 1] = { t = "faint", mon = m, caught = true }
    ev[#ev + 1] = { t = "msg", id = M.TEXT.GOTCHA, vars = { [0x16] = m } }
    ev[#ev + 1] = { t = "snag19", mon = m, item = ch.item }
  else
    ev[#ev + 1] = { t = "msg", id = M.TEXT.ALMOST[math.min(4, shakes + 1)], vars = { [0x16] = m } }
  end
end

-- a snagged POKeMON joins the field party (or nothing: the PC box is not ported here)
function M.snagged(self, m, item)
  M.stats.snags = M.stats.snags + 1
  local s = shop(self)
  if not s then return end
  local mv = {}
  for _, x in ipairs(m.moves) do mv[#mv + 1] = x.id end
  local mem = { species = m.species, name = m.name, level = m.level, hp = m.caughtHp or m.max, max = m.max, moves = mv,
    shadow = m.shadowId, ball = item, exp = require("src.colosseum.SummaryImport").expFor(m.growth or 0, m.level) }
  local list = s.st.party
  if #list < 6 then list[#list + 1] = mem else s.st.box19 = s.st.box19 or {}; s.st.box19[#s.st.box19 + 1] = mem end
  self.snaggedList = self.snaggedList or {}
  self.snaggedList[#self.snaggedList + 1] = mem
end

function M.doCall(self, ch, ev)
  ev[#ev + 1] = { t = "msg", id = M.TEXT.CALLED, vars = { [0x13] = "WES", [0x0F] = ch.mon } }
  ev[#ev + 1] = { t = "msg", id = M.TEXT.RESPONDED, vars = { [0x0F] = ch.mon } }
end

function M.runTurn(self)
  if self.xd17 and M.SEED13 ~= false then for k = 1, 2 do for _, m in ipairs(self.b and self.b.sides[k] and self.b.sides[k].party or {}) do m.disp = m.hp end end end -- xd40b13 (XD only): the HP box shows m.disp (xd40b12); nothing set it before a member's first "hp" event, so its box showed the after-turn HP (0 / FNT) from the turn's first frame (kit bfx12 g1, battle 401). Every event of the last turn has played here: the box starts the turn at the HP it holds now
  local pre, acts = {}, {}
  for _, ch in ipairs(self.choices) do
    if ch.kind == "switch" then M.doSwitch(self, ch, pre)
    elseif ch.kind == "item" then M.doItem(self, ch, pre)
    elseif ch.kind == "ball" then M.doBall(self, ch, pre)
    elseif ch.kind == "call" then M.doCall(self, ch, pre)
    else acts[#acts + 1] = ch end
  end
  for _, m in ipairs(self.b.sides[2].active) do
    if R.alive(m) then
      local c = R.choose(self.b, m)
      acts[#acts + 1] = { mon = m, move = c.move, target = c.target }
    end
  end
  local ev = R.turn(self.b, acts)
  self.stats.turns = self.stats.turns + 1
  for _, e in ipairs(pre) do self:push(e) end
  for _, e in ipairs(ev) do self:push(e) end
  if not self.b.over then self:push({ t = "command" }) end
  self.phase = "play"
  self.cmd = nil
  self.msg = nil
end

-- ---- EXP --------------------------------------------------------------------------------------
-- xd33s (shared, XD-STORY round 33): EXP TO THE PARTICIPANTS. The rules run a whole turn before its events play, so
-- sides[1].active already holds a member sent in after a KO when a later faint of that turn plays: it gained EXP for a
-- foe it never faced (XD ORRE COLOSSEUM set 4: FORRETRESS for SWELLOW). The game pays the members that were out
-- against the foe. track33 follows what the events SHOW (appear / switch / faint, in play order) and keeps, per foe,
-- the player's members shown while it was shown; expEvents pays those still standing (no record: the old rule).
M.PARTICIPANTS = true
function M.track33(self, e)
  local t = self._part33
  if not t then
    t = { shown = { {}, {} }, part = {} }
    self._part33 = t
    for k = 1, 2 do for _, m in ipairs(self.b and self.b.sides[k].active or {}) do t.shown[k][m] = true end end
  end
  if e then
    if e.t == "switch" and e.side and t.shown[e.side] then
      if e.out then t.shown[e.side][e.out] = nil end
      if e.mon then t.shown[e.side][e.mon] = true end
    elseif e.t == "faint" and e.mon and e.mon.side == 1 then
      t.shown[1][e.mon] = nil
    end
  end
  for foe in pairs(t.shown[2]) do
    local p = t.part[foe] or {}
    t.part[foe] = p
    for m in pairs(t.shown[1]) do if ((m.disp or m.hp) or 0) > 0 then p[m] = true end end
  end
end

function M.expEvents(self, foe)
  local mine = {}
  local part = M.PARTICIPANTS and self._part33 and self._part33.part[foe]
  if part then
    for _, m in ipairs(self.b.sides[1].party) do if part[m] and (m.disp or m.hp) > 0 then mine[#mine + 1] = m end end
  end
  -- (no record) standing when this faint plays (the rules ran the whole turn: m.disp is the HP shown so far)
  if #mine == 0 then for _, m in ipairs(self.b.sides[1].active) do if (m.disp or m.hp) > 0 then mine[#mine + 1] = m end end end
  if not self.xd then local R2 = require("src.colosseum.battle.ExpRule2"); if not R2.OFF then return R2.events(self, foe, mine) end end -- exprule2: the disc's whole rule (0x802232F4)
  do local T1 = require("src.colosseum.battle.ExpTeam1"); if T1.on(self) then return T1.events(self, mine, M.expGain(foe.baseExp or 60, foe.level, 1, true)) end end -- expteam1: OPTIONS EXP SHARE = WHOLE TEAM
  local out = {}
  for _, m in ipairs(mine) do
    out[#out + 1] = { t = "exp19", mon = m, amount = M.expGain(foe.baseExp or 60, foe.level, #mine, true) }
  end
  return out
end

-- r90: NO EXP IN BATTLE MODE (STORY r90, BATTLE NOW played to its end: "SUICUNE gained 1119 EXP. Points!"). The
-- game's EXP routine 0x802232F4 leaves at once when battle flag 0x24 is 0 (0x80223380: 0x801F54A4 kind 0x24 = the
-- battle KIND row's byte +0x08, FORMATS "AFTER A BATTLE"). Battle Mode's rows 0x20A / 0x20B are kind 12, whose +0x08
-- is 0 (kinds 12-16 and 18 have it 0). The cache keeps that byte only from Box25Import's next import (kinds[k].f24);
-- until then a Battle Mode battle (the front end's field stand-in, f.battleMode5) counts as 0. M.EXP90_OFF = always.
M.EXP90_OFF = false
function M.expAllowed90(self)
  if M.EXP90_OFF then return true end
  local f = self.f
  local d = f and f.cache and (function()
    local ok, x = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Box25Import").PATH)
    return ok and type(x) == "table" and x or nil
  end)()
  local kind = d and d.battleKind and d.battleKind[self.id]
  local row = kind and d.kinds and d.kinds[kind]
  if row and row.f24 ~= nil then return row.f24 ~= 0 end
  if f and f.battleMode5 then return false end
  return true
end

function M.learnable(self, sp, lv)
  local d = M.data(self.f)
  return d and require("src.colosseum.Battle19Import").movesAt(d, sp, lv) or {}
end

-- apply EXP to m; returns the events for the level-ups it causes
function M.applyExp(self, m, amount)
  local I = require("src.colosseum.SummaryImport")
  m.exp = (m.exp or I.expFor(m.growth or 0, m.level)) + amount
  M.stats.exp = M.stats.exp + amount
  local out = {}
  while m.level < 100 and m.exp >= I.expFor(m.growth or 0, m.level + 1) do
    m.level = m.level + 1
    out[#out + 1] = { t = "lvl19", mon = m, level = m.level }
  end
  return out
end

function M.levelUp(self, m, lv)
  local src = m.src or {}
  local st = R.stats(src.base or { 50, 50, 50, 50, 50, 50 }, lv, src.nature)
  local grow = st.hp - m.max
  m.stats, m.max = st, st.hp
  if R.alive(m) then m.hp = math.min(m.max, m.hp + math.max(0, grow)) end
  M.stats.levels = M.stats.levels + 1
  local out = { { t = "msg", id = M.TEXT.GREW, vars = { [0x0D] = m, [0x2F] = tostring(lv) } } }
  for _, mv in ipairs(M.learnable(self, m.species, lv)) do
    local row = self.d.battle.moves[mv]
    local have = false
    for _, x in ipairs(m.moves) do if x.id == mv then have = true end end
    if row and not have then
      if #m.moves < 4 then
        m.moves[#m.moves + 1] = { id = mv, pp = row.pp, max = row.pp }
        M.stats.learned = M.stats.learned + 1
        out[#out + 1] = { t = "msg", id = M.TEXT.LEARNED, vars = { [0x0D] = m, [0x0E] = { move = mv } } }
      else
        out[#out + 1] = { t = "msg", id = M.TEXT.TRYING, vars = { [0x0D] = m, [0x0E] = { move = mv } } }
        out[#out + 1] = { t = "msg", id = M.TEXT.FOUR, vars = { [0x0D] = m } }
        out[#out + 1] = { t = "msg", id = M.TEXT.NOT_LEARN, vars = { [0x0D] = m, [0x0E] = { move = mv } } }
      end
    end
  end
  return out
end

local function front(self, list)
  for i = #list, 1, -1 do table.insert(self.queue, 1, list[i]) end
end

-- ---- install ------------------------------------------------------------------------------------
function M.install(BA)
  if BA._r19 then return end
  BA._r19 = true
  local oNew, oNext, oKey, oCmdWin, oWriteBack, oDone = BA.new, BA.next, BA.keypressed, BA.commandWindows, BA.writeBack, BA.eventDone

  function BA.new(f, battleId, opts)
    local self, err = oNew(f, battleId, opts)
    if not self then return self, err end
    pcall(M.setup, self)
    return self
  end

  BA.hpBoxes = M.hpBoxes
  BA.messageBox = M.messageBox
  BA.runTurn = M.runTurn

  function BA:draw(L)
    local t0 = love.timer.getTime()
    self:draw3d(L)
    local W = GameWindows.get(self.f)
    local ui = GameUi.get(self.f)
    if W and ui then
      ui:begin(L)
      local page = self.phase == "ko19" or (self.cmd and (self.cmd.stage == "party" or self.cmd.stage == "bag"))
      if not page then self:hpBoxes(W, ui) end
      if self.phase == "command" then self:commandWindows(W, ui, L) elseif self.phase ~= "ko19" then self:messageBox(W, ui) end
      M.drawKo(self, W, ui)
      if self.phase == "done" or (self.cur and self.cur.t == "finish") then
        love.graphics.setColor(0, 0, 0, 0.5); love.graphics.rectangle("fill", -200, -200, 1040, 880); love.graphics.setColor(1, 1, 1, 1)
      end
      ui:finish()
    end
    self.stats.drawMs = (love.timer.getTime() - t0) * 1000
  end

  function BA:commandWindows(W, ui, L)
    local c = self.cmd
    if not c then return end
    if c.stage == "party" then return M.drawParty(self, W, ui, c) end
    if c.stage == "bag" or c.stage == "btarget" then
      M.drawBag(self, W, ui, c.stage == "btarget" and { items = c.bagItems or {}, sel = c.bagSel or 1 } or c)
      if c.stage == "bag" then return end
    end
    M.activeFix = M.atlasFix(W, ui, c.stage == "cmd" and self.WIN.CMD or self.WIN.MOVES)
    -- every command is ported now: no grey entries
    local P = require("src.colosseum.field.FieldPdaScreen")
    local oOpts = P.windowOpts
    if c.stage == "cmd" then
      P.windowOpts = function(W2, ui2, id, o)
        local lab = o.label
        o.label = function(el, k, ...)
          local e = el.e
          if e.m and e.m > 0 then return clean(self.d.common[e.m] or ""), k == c.sel and GOLD or WHITE, 1 end
          return lab and lab(el, k, ...)
        end
        return oOpts(W2, ui2, id, o)
      end
    end
    local ok, err = true, nil
    if c.stage ~= "btarget" then ok, err = pcall(oCmdWin, self, W, ui, L) end
    P.windowOpts = oOpts
    M.activeFix = nil
    if c.stage == "btarget" then
      local t = c.foes and c.foes[c.sel]
      local a = t and self.actors[t]
      if a then
        local px, py = self:project(ui, L, a.x, (a.height or 12) + 4, a.z)
        if px then
          local bob = math.sin(self.t * 6) * 3
          love.graphics.setColor(1, 0.86, 0.35, 1)
          love.graphics.polygon("fill", px - 10, py - 18 + bob, px + 10, py - 18 + bob, px, py - 2 + bob)
          love.graphics.setColor(1, 1, 1, 1)
          ui:text(1, t.name, px - 60, py - 44 + bob, { color = GOLD, shadow = SHADOW, scale = 0.8, align = "center", w = 120 })
        end
      end
    end
    if not ok then error(err, 0) end
  end

  function BA:keypressed(key)
    if self.phase == "ko19" then return M.koKey(self, key) end
    local c = self.cmd
    if self.phase ~= "command" or not c then return oKey(self, key) end
    if c.stage == "party" or c.stage == "bag" or c.stage == "btarget" then return M.menuKey(self, key) end
    if c.stage == "cmd" and A[key] and c.sel ~= 1 then
      self:sound(self.WIN.CMD, "decide")
      if c.sel == 2 then
        c.stage, c.sel, c.items, c.note = "bag", 1, M.bagItems(self), nil
      elseif c.sel == 3 then
        c.stage, c.sel, c.purpose, c.note = "party", 1, "switch", nil
      else
        self.choices[#self.choices + 1] = { kind = "call", mon = c.mon }
        return self:nextChooser()
      end
      return true
    end
    return oKey(self, key)
  end

  function BA:next()
    oNext(self)
    local e = self.cur
    pcall(M.track33, self, e) -- xd33s: who has faced which foe, as the events show it
    if not e then return end
    if e.t == "hp" and e.mon then e.mon.disp = e.from
    elseif e.t == "status" and e.mon then e.mon.dispStatus, e.mon.dispSet = e.status, true
    end
    if e.t == "faint" and e.mon.side == 2 and not e.caught and M.expAllowed90(self) then -- r90: the kind row's EXP flag
      front(self, M.expEvents(self, e.mon))
    elseif e.t == "exp19" and e.team then -- expteam1: the bench's EXP, one line for all of them
      local T1 = require("src.colosseum.battle.ExpTeam1")
      local ups = T1.take(self, e, M.applyExp)
      e.t, e.mon, e.text90 = "msg", nil, T1.LINE
      self.msg = { text = T1.LINE, t = 0 }
      front(self, ups)
    elseif e.t == "exp19" then
      e.t = "msg"
      e.id, e.vars = M.TEXT.GAINED, { [0x0D] = e.mon, [0x0E] = e.boost and { msg = require("src.colosseum.battle.ExpRule2").BOOSTED } or nil, [0x2F] = tostring(e.amount) } -- exprule2: "a boosted"
      self.msg = { text = self:line(e.id, e.vars), t = 0 }
      local X1, m, lv0 = require("src.colosseum.battle.ExpBar1"), e.mon, e.mon.level -- expbar1: the bar fills after the line, up to each level's top
      local exp0 = m.exp or require("src.colosseum.SummaryImport").expFor(m.growth or 0, lv0)
      local ups = M.applyExp(self, m, e.amount)
      if X1.shows(self, m) then m.exp1 = { lv = lv0, exp = exp0 }; ups = X1.weave(m, lv0, exp0, m.exp, ups) end
      if #ups == 0 or ups[1].t ~= "exp1bar" then m.exp1 = nil end
      front(self, ups)
    elseif e.t == "exp1bar" then require("src.colosseum.battle.ExpBar1").start(self, e)
    elseif e.t == "exp1end" then e.mon.exp1, e.done = nil, true
    elseif e.t == "lvl19" then
      if e.mon.exp1 then e.mon.exp1.lv, e.mon.exp1.exp = e.level, require("src.colosseum.SummaryImport").expFor(e.mon.growth or 0, e.level) end -- expbar1
      local list = M.levelUp(self, e.mon, e.level)
      e.mon.disp = e.mon.hp
      local first = table.remove(list, 1)
      e.t, e.id, e.vars = "msg", first.id, first.vars
      self.msg = { text = self:line(e.id, e.vars), t = 0 }
      front(self, list)
    elseif e.t == "switch" and e.side == 2 and e.mon and e.mon.shadowId then
      -- after its "sent out" line
      local line = { t = "msg", id = 30474, vars = { [0x2C] = M.partnerName(self) } }
      table.insert(self.queue, (self.queue[1] and self.queue[1].t == "msg") and 2 or 1, line)
    elseif e.t == "snag19" then
      M.snagged(self, e.mon, e.item)
      e.done = true
    elseif e.t == "switch" and e.side == 1 and e.out and not R.alive(e.out) then
      -- the KO switch: the player picks who comes in when there is a choice
      self.ko = { e = e } -- the rules' pick counts as a choice
      local bench = M.bench(self)
      self.ko = nil
      if #bench > 1 and not self.opts.autoKo then
        self.phase = "ko19"
        self.ko = { e = e, sel = 1, purpose = "ko", stage = "party" }
        for i, m in ipairs(party(self)) do if m == e.mon then self.ko.sel = i end end
      end
    elseif e.t == "end" then
      local tr = self.d.tables and self.d.tables.trainers and self.d.tables.trainers[self.foeTrainer]
      local id = tr and tr.t and (e.result == "won" and tr.t[3] or tr.t[2])
      if id and id > 0 and self.ctx.fight[id] then
        for i = #self.queue, 1, -1 do
          if self.queue[i].t == "finish" then table.insert(self.queue, i, { t = "msg", id = id, vars = { [0x59] = self.foeName, [0x25] = self.foeName } }); break end
        end
      end
    end
  end

  function BA:eventDone(e, dt)
    if self.phase == "ko19" then return false end
    if e.t == "exp1bar" then return require("src.colosseum.battle.ExpBar1").step(self, e) end -- expbar1
    local done = oDone(self, e, dt)
    if done and e.t == "hp" and e.mon then e.mon.disp = e.to end
    return done
  end

  function BA:writeBack()
    oWriteBack(self)
    for _, m in ipairs(self.b.sides[1].party) do
      local mem = m.src and m.src.member
      if mem then
        mem.level, mem.max, mem.hp, mem.exp = m.level, m.max, m.hp, m.exp
        local mv = {}
        for _, x in ipairs(m.moves) do mv[#mv + 1] = x.id end
        mem.moves = mv
      end
    end
    local s = shop(self)
    if s and s.save then pcall(s.save, s) end
  end
end

-- healthy POKeMON not in battle (the KO switch's choices; the one rules picked included)
function M.bench(self)
  local out = {}
  local side = self.b.sides[1]
  for _, m in ipairs(side.party) do
    local inUse = false
    for _, a in ipairs(side.active) do if a == m then inUse = true end end
    if R.alive(m) and (not inUse or (self.ko and self.ko.e and self.ko.e.mon == m)) then out[#out + 1] = m end
  end
  return out
end

function M.setup(self)
  local f, d = self.f, self.d
  local d19 = M.data(f)
  -- the trainers' lines: fight + tool_fight
  local tool = loadText(f, "tool_fight") or {}
  local fight = d.fight
  self.ctx.fight = setmetatable({}, { __index = function(_, k) return fight[k] or tool[k] end })
  local sum = d.summary and d.summary.species or {}
  -- foes: the trainer POKeMON rows (their Shadow ids)
  local rows = {}
  local T = d.tables
  local b = T and T.battles and T.battles[self.id]
  if b then
    for k = 2, #b.sides do
      local tr = b.sides[k] and b.sides[k] > 0 and T.trainers[b.sides[k]]
      if tr then
        for j = 0, (require("src.colosseum.ColosseumTables").MON_SLOTS or 6) - 1 do
          local v = T.mons[tr.first + j]
          if v then rows[#rows + 1] = { idx = tr.first + j, row = v } end
        end
      end
    end
  end
  for i, m in ipairs(self.b.sides[2].party) do
    local r = rows[i]
    local sid = r and d19 and d19.monShadow and d19.monShadow[r.idx]
    if sid then m.shadowId = sid end
    if r and r.row.gender then m.gender = r.row.gender end
    local s = sum[m.species]
    m.baseExp, m.growth = s and s.x or 60, s and s.g or 0
  end
  for k = 1, 2 do for _, m in ipairs(self.b.sides[k].party) do m.disp, m.dispStatus, m.dispSet = m.hp, m.status, true end end
  local I = require("src.colosseum.SummaryImport")
  for _, m in ipairs(self.b.sides[1].party) do
    local s = sum[m.species]
    m.growth = s and s.g or 0
    local mem = m.src and m.src.member
    m.exp = mem and mem.exp or I.expFor(m.growth, m.level)
    m.shadowId = mem and mem.shadow or nil
  end
  -- the trainer's line before the battle
  local tr = T and T.trainers and T.trainers[self.foeTrainer]
  local pre = tr and tr.t and tr.t[1]
  if pre and pre > 0 and self.ctx.fight[pre] then
    table.insert(self.queue, 1, { t = "msg", id = pre, vars = { [0x59] = self.foeName, [0x25] = self.foeName } })
  end
  -- "There's a SHADOW POKeMON!" when one comes out (the partner's line)
  for _, m in ipairs(self.b.sides[2].active) do
    if m.shadowId then
      for i, e in ipairs(self.queue) do
        if e.t == "appear" and e.side == 2 then
          table.insert(self.queue, i + 2, { t = "msg", id = 30474, vars = { [0x2C] = M.partnerName(self) } })
          break
        end
      end
      break
    end
  end
end

-- keys on the party page / bag / ball target
function M.menuKey(self, key)
  local c = self.cmd
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  if c.stage == "bag" then
    local n = #(c.items or {})
    if (up or down) and n > 0 then c.sel = (c.sel - 1 + (down and 1 or -1)) % n + 1; c.note = nil; self:sound(self.WIN.CMD, "move") end
    if Bk[key] then c.stage, c.sel = "cmd", 2; self:sound(self.WIN.CMD, "cancel"); return true end
    if A[key] and n > 0 then
      local id = c.items[c.sel]
      local s = shop(self)
      local it = s:items().items[id]
      self:sound(self.WIN.CMD, "decide")
      if it.b == M.BALL_POCKET then
        local foes = {}
        for _, m in ipairs(self.b.sides[2].active) do if R.alive(m) then foes[#foes + 1] = m end end
        if #foes == 1 then
          self.choices[#self.choices + 1] = { kind = "ball", mon = c.mon, item = id, target = foes[1] }
          return self:nextChooser()
        end
        c.bagItems, c.bagSel = c.items, c.sel
        c.stage, c.sel, c.foes, c.item = "btarget", 1, foes, id
      else
        c.stage, c.sel, c.purpose, c.item = "party", 1, "item", id
      end
    end
    return true
  elseif c.stage == "btarget" then
    if left or right or up or down then c.sel = c.sel % #c.foes + 1; self:sound(self.WIN.MOVES, "move") end
    if Bk[key] then c.stage, c.sel = "bag", 1; return true end
    if A[key] then
      self.choices[#self.choices + 1] = { kind = "ball", mon = c.mon, item = c.item, target = c.foes[c.sel] }
      return self:nextChooser()
    end
    return true
  elseif c.stage == "party" then
    local n = #party(self)
    if up or left then c.sel = (c.sel - 2) % n + 1; c.note = nil; self:sound(self.WIN.CMD, "move") end
    if down or right then c.sel = c.sel % n + 1; c.note = nil; self:sound(self.WIN.CMD, "move") end
    if Bk[key] then
      self:sound(self.WIN.CMD, "cancel")
      if c.purpose == "item" then c.stage, c.sel = "bag", 1 else c.stage, c.sel = "cmd", 3 end
      return true
    end
    if A[key] then
      local m = party(self)[c.sel]
      if c.purpose == "item" then
        self.choices[#self.choices + 1] = { kind = "item", mon = c.mon, item = c.item, target = m }
        return self:nextChooser()
      end
      local inBattle = false
      for _, a in ipairs(self.b.sides[1].active) do if a == m then inBattle = true end end
      for _, ch in ipairs(self.choices) do if ch.kind == "switch" and ch.to == m then inBattle = true end end
      if not R.alive(m) then c.note = clean(self:line(M.TEXT.NO_ENERGY, { [0x0D] = m })); self:sound(self.WIN.CMD, "cancel")
      elseif inBattle then c.note = clean(self:line(M.TEXT.ALREADY, { [0x0D] = m })); self:sound(self.WIN.CMD, "cancel")
      else
        self:sound(self.WIN.CMD, "decide")
        self.choices[#self.choices + 1] = { kind = "switch", mon = c.mon, to = m }
        return self:nextChooser()
      end
      self.log[#self.log] = nil
      self.stats.lines = self.stats.lines - 1
    end
    return true
  end
  return true
end

-- the KO switch's party page
function M.koKey(self, key)
  local k = self.ko
  local list = party(self)
  local n = #list
  if key == "up" or key == "left" or key == "w" or key == "a" then k.sel = (k.sel - 2) % n + 1; k.note = nil end
  if key == "down" or key == "right" or key == "s" or key == "d" then k.sel = k.sel % n + 1; k.note = nil end
  if A[key] then
    local m = list[k.sel]
    local ok = false
    for _, x in ipairs(M.bench(self)) do if x == m then ok = true end end
    if not ok then k.note = R.alive(m) and clean(self:line(M.TEXT.ALREADY, { [0x0D] = m })) or clean(self:line(M.TEXT.NO_ENERGY, { [0x0D] = m })); return true end
    local e = k.e
    if m ~= e.mon then
      local side = self.b.sides[1]
      side.active[e.slot] = m
      m.slot, m.side = e.slot, 1
      e.mon.slot = nil
      local old = e.mon
      e.mon = m
      -- the actor: the one the event made is swapped for the chosen POKeMON's
      local a = self.actors[old]
      if a then a.hidden = true end
      local na = self.actors[m] or self:monActor(m, 1, e.slot)
      if na then
        na.x = (e.slot == 1 and -1 or 1) * self.MON_X
        na.z = self.MON_Z
        na.hidden, na.fade = false, 0
        self:play(na, "idle")
      end
      for _, q in ipairs(self.queue) do
        if q.t == "msg" and q.vars and q.vars[0x0D] == old then q.vars[0x0D] = m; break end
      end
    end
    self.ko = nil
    self.phase = "play"
  end
  return true
end

-- the KO page is drawn over the battle while it waits
function M.drawKo(self, W, ui)
  if self.phase == "ko19" and self.ko then M.drawParty(self, W, ui, self.ko) end
end

return M
