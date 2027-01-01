-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- DRAWING THE PC'S POKeMON STORAGE (round 33; the rules are field/Pc33). The
-- game's windows in its 640 x 480 space: 0x8F the screen, 0x93 the box's
-- slots, 0x9B the help line, 0x9C the action menu, 0xA3 the box choice,
-- 0xA7 YES / NO, 0xA0 the hand. RECONSTRUCTED: the backdrop is the PC's
-- gradient (window 0x18's colours, round 17), a slot shows the member's
-- face picture, the box name sits centred on element 1737's point, the
-- "Loading..." banner (3383 / 3384) is not drawn.

local P = require("src.colosseum.field.Pc33")
local D = {}
D.stats = { frames = 0, faces = 0, previews = 0, ms = 0 }

local WHITE, GOLD, DIM = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0.75, 0.8, 0.9, 1 }
local faceCache = {}

local function face(f, ui, m)
  local key = tostring(m.species) .. (m.shiny and "s" or "")
  local v = faceCache[key]
  if v == nil then
    v = false
    pcall(function()
      local B19 = require("src.colosseum.battle.Battle19")
      local B = require("src.colosseum.Battle19Import")
      local d = B19.data(f)
      local file = d and B.faceFile(d, m.species, m.shiny)
      v = (file and ui:image(file)) or false
    end)
    faceCache[key] = v
  end
  return v or nil
end
D.face = face

local function drawFace(f, ui, m, x, y, size, alpha)
  if m and m.egg then -- eggui1: an egg shows the egg, not who is in it
    D.eggHold = D.eggHold or {}
    local okE, drawn = pcall(function() return require("src.colosseum.plus.daycare.DayCarePlus").eggPicture(f, D.eggHold, ui, x, y, size, size, alpha, m) end)
    if okE and drawn then return end
    return
  end
  do local okI, r = pcall(function() return require("src.colosseum.field.Pc2Icons").draw(f, ui, m, x, y, size, alpha) end); if okI and r then D.stats.faces = D.stats.faces + 1; return true end end -- front: the game's PC icons (poke_body) + the Shadow flash (field/Pc2Icons)
  local img = face(f, ui, m)
  if not img then return false end
  local g = love.graphics
  g.setColor(1, 1, 1, alpha or 1)
  local q = ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight()))
  g.draw(img, q, x, y, 0, size / 42, size / 42)
  D.stats.faces = D.stats.faces + 1
  return true
end

function D.draw(shop, L, scr)
  local t0 = love.timer.getTime()
  local f = shop.f
  local g = love.graphics
  local ui = require("src.colosseum.field.GameUi").get(f)
  local W = require("src.colosseum.field.GameWindows").get(f)
  if not (ui and W) then return end
  local M28 = require("src.colosseum.field.Mail28")
  local drawEl, textIn = M28.drawEl, M28.textIn
  local byId = {}
  for _, id in pairs(P.WIN) do for _, el in ipairs(W:elements(id)) do byId[el.i] = el.e end end
  local function el(i) return byId[i] end
  local st = scr.st
  ui:begin(L)
  -- the backdrop (RECONSTRUCTED: the PC's gradient)
  local S17 = require("src.colosseum.field.FieldShop17")
  local top, bot = S17.GRAD_TOP, S17.GRAD_BOTTOM
  for k = 0, 47 do
    local a = k / 47
    g.setColor(top[1] + (bot[1] - top[1]) * a, top[2] + (bot[2] - top[2]) * a, top[3] + (bot[3] - top[3]) * a, 1)
    g.rectangle("fill", -200, k * 10, 1040, 10)
  end
  -- the box's slots (0x93)
  local box = P.boxes(st)[scr.box]
  local slots = W:elements(P.WIN.BOX)
  local slotAt = {}
  for k = 1, P.SLOTS do
    local x = slots[k] and slots[k].e
    if x then
      slotAt[k] = x
      g.setColor(1, 1, 1, 0.10)
      g.rectangle("fill", x.x + 2, x.y + 2, 60, 60, 6, 6)
      local m = box[k]
      if m and not (scr.held and scr.held.from.where == "box" and scr.held.from.b == scr.box and scr.held.from.i == k) then drawFace(f, ui, m, x.x + 4, x.y + 4, 56) end
    end
  end
  -- the screen (0x8F) without the party panel unless the hand is in it
  local winTex = W:windowTexture(P.WIN.SCREEN)
  local panel = {}
  for _, i in ipairs(P.EL.PANEL) do panel[i] = true end
  local textEls = { [P.EL.NAME] = true, [P.EL.LEVEL] = true, [P.EL.GENDER] = true, [P.EL.SPECIES] = true, [P.EL.ITEM] = true, [P.EL.PREVIEW] = true }
  for _, i in ipairs(P.EL.LOADING) do textEls[i] = true end -- the "Loading..." banner over the picture
  local showPanel = scr.area == "party"
  do local okA, A7 = pcall(require, "src.colosseum.front.WinAnim7"); if okA then local sk = {}; for i in pairs(textEls) do sk[i] = true end; if not showPanel then for i in pairs(panel) do sk[i] = true end end; pcall(A7.pc, W, ui, P.WIN.SCREEN, sk) end end -- front r7: leaving, window 0x8F slides up 512 (0x103, 0x800544A8 state 3; the other PC windows go at once)
  for _, x in ipairs(W:elements(P.WIN.SCREEN)) do
    local e = x.e
    if not textEls[x.i] and (showPanel or not panel[x.i]) then
      drawEl(W, ui, e, 1, winTex)
      if e.m and e.m > 0 and (showPanel or not panel[x.i]) then textIn(ui, e, scr:line(e.m), 1, WHITE, "center", 1) end
    end
  end
  -- the party's faces in the panel
  local party = st.party or {}
  if showPanel then
    for k, i in ipairs(P.EL.PARTY_ICONS) do
      local e = el(i)
      local m = party[k]
      if e and m and not (scr.held and scr.held.from.where == "party" and scr.held.from.i == k) then drawFace(f, ui, m, e.x + 4, e.y + 4, 56) end
    end
  end
  -- the box name (0x93 1737's point)
  local bn = el(P.EL.BOXNAME)
  if bn then
    local s = scr:boxName(scr.box)
    local th = ui:lineHeight(1)
    ui:text(1, s, bn.x - 110, bn.y - th / 2, { color = scr.area == "header" and GOLD or WHITE, align = "center", w = 220 })
    ui:text(0, ("%d/%d"):format(P.count(st, scr.box), P.SLOTS), bn.x - 110, bn.y + 16, { color = DIM, align = "center", w = 220 })
  end
  -- the member under the hand: its picture and rows (RECONSTRUCTED: the summary picture's model)
  local m = scr.held and scr.held.m or scr:current()
  local pe = el(P.EL.PREVIEW)
  if m and pe then
    local FS = require("src.colosseum.field.FieldSummary17")
    scr.hold = scr.hold or { f = f }
    local ok, vst = nil, nil
    if not m.egg then ok, vst = pcall(FS.view, scr.hold, m) end -- eggui1
    if ok and vst and vst.model and vst.cam then
      local okr, cv = pcall(FS.render, vst, pe.w, math.floor(pe.w * FS.RT_H / FS.RT_W))
      if okr and cv then g.setColor(1, 1, 1, 1); g.draw(cv, pe.x, pe.y); D.stats.previews = D.stats.previews + 1 end
    else
      drawFace(f, ui, m, pe.x + (pe.w - 120) / 2, pe.y + (pe.h - 120) / 2, 120)
    end
    textIn(ui, el(P.EL.NAME), m.name or "?", 1, WHITE, "left", 1)
    if not m.egg then textIn(ui, el(P.EL.LEVEL), scr:line(P.MSG.LV) .. tostring(m.level or "?"), 1, WHITE, "left", 1) end
    if m.shadow then textIn(ui, el(P.EL.SPECIES), "SHADOW", 1, { 0.8, 0.6, 1, 1 }, "left", 1) end
  end
  -- the hand (0xA0's first pose)
  local hx, hy
  if scr.area == "box" and slotAt[scr.cur] then hx, hy = slotAt[scr.cur].x + 26, slotAt[scr.cur].y - 6
  elseif scr.area == "party" then
    local e = scr.cur == 7 and el(P.EL.EXIT) or el(P.EL.PARTY_ICONS[scr.cur])
    if e then hx, hy = e.x + 26, e.y - 6 end
  elseif scr.area == "header" and bn then hx, hy = bn.x - 70, bn.y - 6 end
  do local okH, x2, y2 = pcall(function() return require("src.colosseum.front.PcHand4").place(scr, slotAt, el, hx, hy) end); if okH and x2 then hx, hy = x2, y2 end end -- front: the hand at the chosen element (0x80057830, front/PcHand4)
  if hx then
    if scr.held then drawFace(f, ui, scr.held.m, hx - 10, hy - 30, 48, 0.9) end
    local he = el(P.EL.HAND)
    if he then drawEl(W, ui, he, 1, W:windowTexture(P.WIN.HAND), hx - he.x, hy - he.y) end
  end
  -- the action menu (0x9C): its frame, the rows of this menu, the cursor on the chosen row
  if scr.menu then
    local tex = W:windowTexture(P.WIN.MENU)
    local rowEl = {}
    for _, r in ipairs(scr.menu.rows) do rowEl[P.EL.MENU_ROWS[r]] = r end
    local allRows = {}
    for _, i in pairs(P.EL.MENU_ROWS) do allRows[i] = true end
    local selY = el(P.EL.MENU_ROWS[scr.menu.rows[scr.menu.sel]])
    selY = selY and selY.y
    for _, x in ipairs(W:elements(P.WIN.MENU)) do
      local e = x.e
      if allRows[x.i] then
        if rowEl[x.i] then textIn(ui, e, scr:line(e.m), 1, rowEl[x.i] == scr.menu.rows[scr.menu.sel] and GOLD or WHITE, "left", 1) end
      elseif e.s == 465 or e.s == 771 or e.s == 772 then
        if selY and math.abs(e.y - selY) <= 2 then drawEl(W, ui, e, 1, tex) end
      else drawEl(W, ui, e, 1, tex) end
    end
  end
  -- the box choice (0xA3)
  if scr.pick then
    local tex = W:windowTexture(P.WIN.PICK)
    for _, x in ipairs(W:elements(P.WIN.PICK)) do
      local e = x.e
      if x.i == P.EL.PICK_NAME then textIn(ui, e, scr:boxName(scr.pick.b), 1, GOLD, "center", 1)
      elseif x.i == P.EL.PICK_COUNT then textIn(ui, e, ("%d/%d"):format(P.count(st, scr.pick.b), P.SLOTS), 1, WHITE, "center", 1)
      else drawEl(W, ui, e, 1, tex) end
    end
  end
  -- YES / NO (0xA7)
  if scr.ask then
    local tex = W:windowTexture(P.WIN.YESNO)
    local sel = scr.ask.sel == 1 and P.EL.YES or P.EL.NO
    local sy = el(sel) and el(sel).y
    for _, x in ipairs(W:elements(P.WIN.YESNO)) do
      local e = x.e
      if x.i == P.EL.YES or x.i == P.EL.NO then textIn(ui, e, scr:line(e.m), 1, x.i == sel and GOLD or WHITE, "left", 1)
      elseif e.s == 465 or e.s == 771 or e.s == 772 then if sy and math.abs(e.y - sy) <= 2 then drawEl(W, ui, e, 1, tex) end
      else drawEl(W, ui, e, 1, tex) end
    end
  end
  -- the help line (0x9B)
  if scr.msg and scr.msg ~= "" then
    local tex = W:windowTexture(P.WIN.HELP)
    for _, x in ipairs(W:elements(P.WIN.HELP)) do
      if x.i == P.EL.HELP then textIn(ui, x.e, scr.msg, 1, WHITE, "left", 1) else drawEl(W, ui, x.e, 1, tex) end
    end
  end
  ui:finish()
  g.setColor(1, 1, 1, 1)
  D.stats.frames = D.stats.frames + 1
  D.stats.ms = (love.timer.getTime() - t0) * 1000
end

return D
