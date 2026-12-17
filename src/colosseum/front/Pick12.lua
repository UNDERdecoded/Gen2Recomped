-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE'S MEMBER PICK (front round 12; scene 0x397's 0x80063D14, after the VS card, before the battle 0x80069A60).
-- From code (start.dol, FORMATS "Front end round 12"):
--   * the page is window 0xC6 (frame 0x800693A4, input 0x800676EC -> 0x800679C0): every player picks AT ONCE and
--     in secret, each member box tied to a pad button - box 0 D-pad LEFT, 1 UP, 2 Y, 3 DOWN, 4 RIGHT, 5 X (the button
--     pictures 706 / 707 / 710 / 708 / 709 / 711 in the boxes); a press appends that member to the side's order
--     (0x8025D644: refused when already picked or when the count is full) with sound 0x3C3; L takes the last pick
--     back (0x8025D584) with sound 0x25; how many: 0x80077DB8 - 3 for a single battle, 4 for a double, 6 for the
--     four-trainer rule (never more than the team);
--   * each side's bar (sprite 703) shows the count: an outline mark (704) per member to pick, a filled mark (705)
--     per member picked; a new filled mark slides in from the bar's last slot ((5 - slot) x 24 px) by
--     clamp(8 x rest x dt, -8, 8) a frame, snapped within the step or 1 px, its alpha 255 - 2 x rest;
--   * the opponent (side 1) "presses" the buttons of the table 0x802EDB64 (LEFT, UP, Y, DOWN, RIGHT, X: its members in
--     order) one every 0.8 s (r2 - 0x76B4) - it takes its first members, the player sees only its marks fill;
--   * when the player's count is full and the last mark has settled, window 0xC5 asks its question (message 0x3C1A) with
--     two rows, messages 0x66 / 0x30DB (B = the second row: 0x8025D744 clears the picks); YES marks the side done; the opponent is done when
--     its count is full and settled (0x8006905C); when every side is done the page closes and the battle starts with
--     each side's picked members IN THE PICKED ORDER (the first one leads);
--   * the page's line (element 4261): message 0x3C1E with the count (arg 0x2F) or message 0x3DB4,
--     by the battle-mode data's +0x08 (0x8025DAD0; RECONSTRUCTED here: the count line, the field's meaning
--     is not read); the colosseum's title pictures 4247-4260 (0x80060EF4, as the VS card);
--   * the side panels (0x80065A48): name line message 0x30DC (args: pad + 1, the trainer's name), faces, held-item marks (712, shown
--     when the member holds an item: 0x801230E0 = field 0x82), species names, levels; the button pictures and the
--     large frame 3055 only for a GameCube pad (0x8025D9F0 = 0); the box tinted by the pad's colour (0x802ED9F0).
-- Not ported: holding R + a member's button shows its stats (window 0xC7; ATTACK .. SPEED); the GBA-controller pick
-- (0x800681B4) and the four-trainer panels (gang rule). Port input: keys / pad as the game (keys W A S D = the D-pad,
-- Y / X keys, 1-6 = box 1-6, L / Q / Backspace = take back); touch: tap a box (tap the last picked again = take back).

local M = {}

M.WIN, M.ASK = 0xC6, 0xC5
M.BUTTON_TABLE = { "left", "up", "y", "down", "right", "x" } -- box k <- this pad button (0x800679C0's bit tests)
M.CPU_STEP = 0.8            -- r2 - 0x76B4
M.SLIDE_RATE, M.SLIDE_MAX, M.SLIDE_SNAP = 8, 8, 1.0 -- r2 - 0x7690 / - 0x768C / - 0x7688
M.SLOT_DX = 24              -- (5 - slot) x 0x18
M.SND_PICK, M.SND_UNDO = 0x3C3, 0x25
M.MSG = { COUNT = 0x3C1E, CHOOSE = 0x3DB4, OK = 0x3C1A, NAME = 0x30DC, YES = 0x66, RESELECT = 0x30DB, LV = 0x30D4 }
M.PAD_RGB = { [0] = { 0, 69, 128 }, [1] = { 0, 88, 38 }, [2] = { 88, 0, 0 }, [3] = { 88, 86, 0 } } -- 0x802ED9F0
M.ASK_TOP, M.ASK_BOT = { 0x21, 0x3A, 0x44, 0xF2 }, { 0x11, 0x27, 0x2B, 0xF2 } -- element 2696's GX quad (r2 - 0x76D8 / - 0x76D4)
-- the side panels' elements (window 0xC6): panel 0 = side 0 (top left), panel 1 = side 1 (top right)
M.PANEL = {
  [0] = { bar = 2694, name = 2876, empty = 2877, full = 2883, box = 2931, face = 2932, btn = 2938, item = 2944, mname = 2950, lv = 2956, frame = 3055 },
  [1] = { bar = 2903, name = 2904, empty = 2905, full = 2911, box = 2993, face = 2994, btn = 3000, item = 3006, mname = 3012, lv = 3018 },
}
M.TITLE = { [4247] = 6, [4248] = 6, [4249] = 6, [4250] = 6, [4251] = -1, [4252] = 3, [4253] = 3, [4254] = 4, [4255] = 4,
  [4256] = 2, [4257] = 2, [4258] = 1, [4259] = 1, [4260] = 0 } -- 0x800643D4 -> 0x80060EF4(index)
M.LINE = 4261
M.ASK_EL = { box = 2696, q = 2718, yes = 2719, reselect = 2720, hand = { 2722, 2721 } }
M.OFF = false
M.stats = { shown = 0, picks = 0, undos = 0, cpu = 0, asks = 0, reselect = 0, battles = 0, errors = 0 }

-- ---- pure rules ------------------------------------------------------------------------------------------------
-- how many to pick (0x80077DB8): rule mode 2 (four trainers) with +8 = 0 -> 6; style 1 (double) -> 4; else 3
function M.need(mode, style, eight, teamCount)
  local n
  if mode == 2 and (eight or 0) == 0 then n = 6 elseif style == 1 then n = 4 else n = 3 end
  return math.min(n, teamCount or n)
end

-- 0x8025D644: append member k (0-based) to order; returns its slot (0-based) or -1
function M.pick(order, k, need, count)
  if k == nil or k < 0 or k >= (count or 6) then return -1 end
  if #order >= need then return -1 end
  for _, v in ipairs(order) do if v == k then return -1 end end
  order[#order + 1] = k
  return #order - 1
end

-- 0x8025D584: take the last pick back; returns the new count
function M.undo(order)
  if #order > 0 then order[#order] = nil end
  return #order
end

-- one frame of a mark's slide (0x800693A4)
function M.slideStep(s, dt)
  if s.v == s.to then return true end
  local step = M.SLIDE_RATE * (s.to - s.v) * dt
  if step > M.SLIDE_MAX then step = M.SLIDE_MAX end
  if step <= -M.SLIDE_MAX then step = -M.SLIDE_MAX end
  s.v = s.v + step
  local rest = math.abs(s.to - s.v)
  if rest <= math.abs(step) or rest < M.SLIDE_SNAP then s.v = s.to end
  return s.v == s.to
end
function M.slideStart(slot) return { v = (5 - slot) * M.SLOT_DX, to = 0 } end
function M.markAlpha(s) return math.max(0, math.min(255, 255 - 2 * math.abs(s.to - s.v))) end

-- a side is full and its last mark settled (0x800679C0's tail / 0x8006905C)
function M.settled(side)
  local n = #side.order
  if n < side.need then return false end
  local s = side.slides[n]
  return not s or s.v == s.to
end

-- a key / pad button -> box index (0-based) | "undo" | nil
M.KEY = { left = 0, a = 0, up = 1, w = 1, y = 2, down = 3, s = 3, right = 4, d = 4, x = 5,
  ["1"] = 0, ["2"] = 1, ["3"] = 2, ["4"] = 3, ["5"] = 4, ["6"] = 5, l = "undo", q = "undo", backspace = "undo" }
M.PAD = { dpleft = 0, dpup = 1, y = 2, dpdown = 3, dpright = 4, x = 5, leftshoulder = "undo" }

-- ---- the flow ---------------------------------------------------------------------------------------------------
local function sound(bm, id) if bm.fe and bm.fe.sound then bm.fe:sound(id) end end

-- Vs10's finish: true = the pick page runs (the battle starts when every side is done)
function M.begin(bm)
  if M.OFF or bm._pick12go then return false end
  local W = bm.W
  if not (W and W:window(M.WIN)) then return false end
  local okS, sides = pcall(require("src.colosseum.front.Vs10").sides, bm)
  if not (okS and sides) then M.stats.errors = M.stats.errors + 1; return false end
  local cfg = bm.cfg or {}
  local p = { page = "pick", t = 0, cpuT = 0, cpuN = 0, sides = {}, askSel = 1, mode = cfg.mode or 0, colo = cfg.colo or 0 }
  if p.mode == 1 then p.colo = 6 end
  for side = 0, 1 do
    local team = sides[side].team or {}
    local need = M.need(cfg.mode, cfg.style, 0, #team)
    p.sides[side] = { team = team, name = sides[side].name, order = {}, slides = {}, need = need, done = false }
  end
  bm.pick12 = p
  M.stats.shown = M.stats.shown + 1
  return true
end

local function startBattle(bm)
  local p = bm.pick12
  p.page = "go"
  bm._pick12result = { [0] = p.sides[0].order, [1] = p.sides[1].order } -- both orders, read by startBattle
  bm._vs10go = true
  bm._pick12go = true
  bm:startBattle()
  bm._pick12go = nil
  if bm.battle then M.stats.battles = M.stats.battles + 1 end
  bm.pick12 = nil
  if not bm.battle then bm.vs10 = nil end
end

-- one 60 Hz frame
local function frame(bm, p)
  local dt = 1 / 60
  for side = 0, 1 do
    local sd = p.sides[side]
    for _, s in pairs(sd.slides) do M.slideStep(s, dt) end
  end
  -- the opponent's presses (0x802EDB64 every 0.8 s) - also while the player's question is up
  local foe = p.sides[1]
  if not foe.done then
    p.cpuT = p.cpuT + dt
    if p.cpuT >= M.CPU_STEP then
      p.cpuT = 0
      local k = p.cpuN
      p.cpuN = p.cpuN + 1
      local slot = M.pick(foe.order, k, foe.need, #foe.team)
      if slot >= 0 then foe.slides[slot + 1] = M.slideStart(slot); sound(bm, M.SND_PICK); M.stats.cpu = M.stats.cpu + 1 end
    end
    if M.settled(foe) then foe.done = true end
  end
  local me = p.sides[0]
  if p.page == "pick" and not me.done and M.settled(me) then p.page = "ask"; p.askSel = 1; M.stats.asks = M.stats.asks + 1 end
  if me.done and foe.done and p.page == "pick" then startBattle(bm) end
end

function M.update(bm, dt)
  local p = bm.pick12
  if not p then return false end
  local c = bm.vs10
  p.acc = (p.acc or 0) + math.min(dt or 0, 0.1)
  local k = 0
  while p.acc >= 1 / 60 and k < 6 and bm.pick12 == p do
    p.acc = p.acc - 1 / 60
    k = k + 1
    p.t = p.t + 1 / 60
    if c and c.bg then pcall(bm.fe.stepScene, bm.fe, c.bg, 1); c.camT = (c.camT or 0) + 1 end
    frame(bm, p)
  end
  return true
end

-- the player's input: what = box index | "undo" | "up" / "down" / "a" / "b" (the question)
function M.input(bm, what)
  local p = bm.pick12
  if not p then return false end
  local me = p.sides[0]
  if p.page == "ask" then
    if what == 1 or what == 3 or what == "up" or what == "down" then p.askSel = p.askSel == 1 and 2 or 1; sound(bm, bm.fe and bm.fe.SND and bm.fe.SND.CURSOR); return true end
    if what == "a" then
      if p.askSel == 1 then
        me.done = true
        sound(bm, bm.fe and bm.fe.SND and bm.fe.SND.DECIDE)
      else
        me.order, me.slides = {}, {}
        M.stats.reselect = M.stats.reselect + 1
        sound(bm, bm.fe and bm.fe.SND and bm.fe.SND.CANCEL)
      end
      p.page = "pick"
      if me.done and p.sides[1].done then startBattle(bm) end
      return true
    end
    if what == "b" then -- the window's B: row -1 -> RESELECT (0x8025D744)
      me.order, me.slides = {}, {}
      M.stats.reselect = M.stats.reselect + 1
      sound(bm, bm.fe and bm.fe.SND and bm.fe.SND.CANCEL)
      p.page = "pick"
      return true
    end
    return true
  end
  if me.done then return true end
  if what == "undo" then
    local before = #me.order
    if M.undo(me.order) ~= before then me.slides[before] = nil; sound(bm, M.SND_UNDO); M.stats.undos = M.stats.undos + 1 end
    return true
  end
  if type(what) == "number" then
    local slot = M.pick(me.order, what, me.need, #me.team)
    if slot >= 0 then me.slides[slot + 1] = M.slideStart(slot); sound(bm, M.SND_PICK); M.stats.picks = M.stats.picks + 1 end
    return true
  end
  return true
end

-- FrontEnd's raw keys / pad buttons while the page is up
function M.key(bm, key)
  local p = bm.pick12
  if not p then return false end
  if p.page == "ask" then
    local A = { ["return"] = "a", kpenter = "a", z = "a", space = "a", escape = "b", backspace = "b", x = "b",
      up = "up", down = "down", w = "up", s = "down" }
    return M.input(bm, A[key] or key)
  end
  local v = M.KEY[key]
  if v ~= nil then return M.input(bm, v) end
  return true
end
function M.pad(bm, b)
  local p = bm.pick12
  if not p then return false end
  if p.page == "ask" then
    local A = { a = "a", start = "a", b = "b", dpup = "up", dpdown = "down" }
    return M.input(bm, A[b] or b)
  end
  local v = M.PAD[b]
  if v ~= nil then return M.input(bm, v) end
  return true
end

-- touch (screen x, y): a member box picks it (the last picked again: take it back); the question's rows
function M.touch(bm, x, y)
  local p = bm.pick12
  if not (p and bm.ui) then return false end
  local s, ox, oy = bm.ui.s or 1, bm.ui.ox or 0, bm.ui.oy or 0
  local gx, gy = (x - ox) / s, (y - oy) / s
  local E = bm.W.doc.elements
  local function inside(e) return e and gx >= e.x and gy >= e.y and gx < e.x + math.abs(e.w) and gy < e.y + e.h end
  if p.page == "ask" then
    for row, id in ipairs({ M.ASK_EL.yes, M.ASK_EL.reselect }) do
      local e = E[id]
      if e and gx >= e.x - 40 and gx < e.x + 160 and gy >= e.y - 4 and gy < e.y + e.h + 4 then
        if p.askSel == row then return M.input(bm, "a") end
        p.askSel = row; return true
      end
    end
    return true
  end
  local me = p.sides[0]
  local P = M.PANEL[0]
  for k = 0, 5 do
    local face, mn = E[P.face + k], E[P.mname + k]
    local box = face and { x = face.x - 54, y = face.y - 4, w = 100, h = 62 }
    if box and gx >= box.x and gy >= box.y and gx < box.x + box.w and gy < box.y + box.h then
      if me.order[#me.order] == k then return M.input(bm, "undo") end
      return M.input(bm, k)
    end
  end
  return true
end

-- ---- drawing --------------------------------------------------------------------------------------------------
local function spr(W, ui, s, x, y, w, h, col, a)
  local tex, sp = W:sprite(s)
  if not (tex and sp) then return end
  local c = col or { 255, 255, 255 }
  love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a or 1)
  w, h = w or sp.w, h or sp.h
  if w < 0 then -- a mirrored piece covers x .. x + |w| (the window's frame caps)
    local g = love.graphics
    g.push(); g.translate(x + (-w), 0); g.scale(-1, 1)
    ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, y, -w, h)
    g.pop()
    return
  end
  ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, w, h)
end

-- a text in an element's box: the font scaled to the element's height, squeezed to its width (RECONSTRUCTED: the
-- game's small type for these 13 px rows is not read; the window's own font is scaled to the row)
local function fit(ui, s, e, color, align)
  if not (s and s ~= "" and e) then return end
  local th = ui:lineHeight(1)
  local sc = math.min(1, (e.h + 3) / th)
  local w = ui:textWidth(1, s) * sc
  local sq = (w > math.abs(e.w) and w > 0) and math.abs(e.w) / w or 1
  local g = love.graphics
  local x = e.x
  if align == "center" and sq == 1 then x = e.x + (math.abs(e.w) - w) / 2 end
  g.push(); g.translate(x, e.y + (e.h - th * sc) / 2); g.scale(sq, 1)
  ui:text(1, s, 0, 0, { color = color, shadow = { 0, 0, 0, 0.5 * (color[4] or 1) }, scale = sc })
  g.pop()
end

local function speciesName(bm, m)
  local ok, name = pcall(function()
    local BA = require("src.colosseum.battle.BattleApp")
    local d = BA.data(bm.f)
    return BA.src(d, m.species, m.level or 5).name
  end)
  return ok and name or m.name
end

local function panel(bm, p, side, W, ui, a)
  local fe = bm.fe
  local E = W.doc.elements
  local P = M.PANEL[side]
  local sd = p.sides[side]
  local B6 = require("src.colosseum.front.BattleMode6")
  local th = ui:lineHeight(1)
  local function el(id) return E[id] end
  local e = el(P.bar); if e then spr(W, ui, e.s, e.x, e.y, e.w, e.h, nil, a) end
  e = el(P.name)
  if e then
    local s = B6.textv(fe, M.MSG.NAME, { [0x34] = side + 1, [0x37] = sd.name or "" }) -- RECONSTRUCTED: the opponent's pad number = 2
    fit(ui, s, e, { 1, 1, 1, a })
  end
  for k = 0, 5 do
    if k < sd.need then e = el(P.empty + k); if e then spr(W, ui, e.s, e.x, e.y, e.w, e.h, nil, a) end end
  end
  for k = 0, 5 do
    local s = sd.slides[k + 1]
    if k < #sd.order and s then
      e = el(P.full + k)
      if e then spr(W, ui, e.s, e.x + math.floor(s.v), e.y, e.w, e.h, nil, a * M.markAlpha(s) / 255) end
    end
  end
  if side == 0 then e = el(P.frame); if e then spr(W, ui, e.s, e.x, e.y, e.w, e.h, nil, a) end end -- a GameCube pad (0x8025D9F0 = 0)
  e = el(P.box); if e then spr(W, ui, e.s, e.x, e.y, e.w, e.h, M.PAD_RGB[side], a) end
  for k = 0, 5 do
    local m = sd.team[k + 1]
    if m then
      local f = el(P.face + k)
      if f then
        local okF, img = pcall(function() return require("src.colosseum.battle.Battle19").faceImage({ f = bm.f }, m) end)
        if okF and img then
          love.graphics.setColor(1, 1, 1, a)
          love.graphics.draw(img, ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight())), f.x, f.y, 0, f.w / 42, f.h / 42)
        end
      end
      local b = el(P.btn + k); if b and (b.s or 0) > 0 then spr(W, ui, b.s, b.x, b.y, b.w, b.h, nil, a) end
      local it = el(P.item + k); if it and m.item and m.item > 0 then spr(W, ui, it.s, it.x, it.y, it.w, it.h, nil, a) end
      local mn = el(P.mname + k)
      if mn then fit(ui, speciesName(bm, m) or "", mn, { 1, 1, 1, a }) end
      local lv = el(P.lv + k)
      if lv then fit(ui, B6.textv(fe, M.MSG.LV, { [0x34] = m.level or 1 }), lv, { 1, 1, 1, a }) end
    end
  end
end

local function drawAsk(bm, p, W, ui, a)
  local fe = bm.fe
  local E = W.doc.elements
  local g = love.graphics
  local B6 = require("src.colosseum.front.BattleMode6")
  local th = ui:lineHeight(1)
  local box = E[M.ASK_EL.box]
  if box then
    local t, b = M.ASK_TOP, M.ASK_BOT
    local mesh = g.newMesh({ { box.x, box.y, 0, 0, t[1] / 255, t[2] / 255, t[3] / 255, t[4] / 255 * a },
      { box.x + box.w, box.y, 0, 0, t[1] / 255, t[2] / 255, t[3] / 255, t[4] / 255 * a },
      { box.x + box.w, box.y + box.h, 0, 0, b[1] / 255, b[2] / 255, b[3] / 255, b[4] / 255 * a },
      { box.x, box.y + box.h, 0, 0, b[1] / 255, b[2] / 255, b[3] / 255, b[4] / 255 * a } }, "fan", "static")
    g.setColor(1, 1, 1, 1); g.draw(mesh); mesh:release()
  end
  for _, el in ipairs(W:elements(M.ASK)) do
    local e = el.e
    if (e.s or 0) > 0 then spr(W, ui, e.s, e.x, e.y, e.w, e.h, nil, a) end
  end
  local q = E[M.ASK_EL.q]
  if q then ui:text(1, B6.textv(fe, M.MSG.OK, {}), q.x, q.y + (q.h - th) / 2, { color = { 1, 1, 1, a }, align = "center", w = q.w }) end
  local rows = { M.ASK_EL.yes, M.ASK_EL.reselect }
  local msgs = { M.MSG.YES, M.MSG.RESELECT }
  local K = require("src.colosseum.field.FieldSkin")
  for r, id in ipairs(rows) do
    local e = E[id]
    if e then
      local sel = p.askSel == r
      ui:text(1, B6.textv(fe, msgs[r], {}), e.x, e.y + (e.h - th) / 2, { color = sel and { 1, 0.86, 0.35, a } or { 1, 1, 1, a } })
      if sel then pcall(K.hand, ui, e.x - 14, e.y + e.h / 2, 0.42) end
    end
  end
end

-- Vs10.draw (after the card): the page over the card's background
function M.draw(bm, L)
  local p = bm.pick12
  if not p then return false end
  local W, ui, fe = bm.W, bm.ui, bm.fe
  ui:begin(L)
  local ok, err = pcall(function()
    local E = W.doc.elements
    local a = math.min(1, p.t / 0.25) -- RECONSTRUCTED: the page fades in over its open animation
    for id, idx in pairs(M.TITLE) do
      local e = E[id]
      if e and require("src.colosseum.front.Vs10").titleShown(idx, p.mode, p.colo) then spr(W, ui, e.s, e.x, e.y, e.w, e.h, nil, a) end
    end
    local line = E[M.LINE]
    if line then
      local s = require("src.colosseum.front.BattleMode6").textv(fe, M.MSG.COUNT, { [0x2F] = p.sides[0].need })
      ui:text(1, s, line.x, line.y + (line.h - ui:lineHeight(1)) / 2, { color = { 1, 1, 1, a }, align = "center", w = line.w })
    end
    for side = 0, 1 do panel(bm, p, side, W, ui, a) end
    if p.page == "ask" then drawAsk(bm, p, W, ui, 1) end
  end)
  love.graphics.setColor(1, 1, 1, 1)
  ui:finish()
  if not ok then M.stats.errors = M.stats.errors + 1; M.stats.lastError = tostring(err) end
  return true
end

-- BattleMode5:startBattle: the player's picked members in order (nil = no pick ran: the whole team)
function M.party(bm, party)
  local p = bm._pick12result
  if not (p and party) then return party end
  local out = {}
  for _, k in ipairs(p[0] or {}) do if party[k + 1] then out[#out + 1] = party[k + 1] end end
  return #out > 0 and out or party
end

-- the opponent's picked members for this battle: ColosseumTables.battle wrapped around BattleApp.new; returns the undo
function M.wrapFoe(bm)
  local p = bm._pick12result
  if not (p and p[1] and #p[1] > 0) then return nil end
  local CT = require("src.colosseum.ColosseumTables")
  local orig = CT.battle
  CT.battle = function(doc, id)
    local out = orig(doc, id)
    if out and out[1] and out[1].mons then
      local mons = {}
      for _, k in ipairs(p[1]) do if out[1].mons[k + 1] then mons[#mons + 1] = out[1].mons[k + 1] end end
      if #mons > 0 then out[1].mons = mons end
    end
    return out
  end
  return function() CT.battle = orig end
end

return M
