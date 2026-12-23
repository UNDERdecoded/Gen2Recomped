-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- uifx1: THE FIELD'S MESSAGE BOX AND YES / NO AS THE GAME DRAWS THEM (start.dol), for field/FieldEvents.
--
-- Read from the code (UI+FX round 1; docs/colosseum/FORMATS.md "The field message box"):
--   * Natives 7 / 54 / 182 / 224 open window 0x40 (0x801067E8 / 0x80106698 -> 0x801026A4, the style byte
--     r13 - 0x7CF0 = 3). Its one element (53, 303, 535 x 121) has the callback 0x801058CC: the text's origin
--     is the element's (x, y + h - 4 - h) = (53, 299) (0x800FE6D0), and 0x8001EC08(0, 2, w, h, alpha, 1)
--     draws a BLACK SHADE, not a framed window: a rounded rectangle (0, 2) .. (w, h + 4) whose corners are
--     8-point arcs; a fan from the centre to the radius-15 ring at the window's alpha HALVED (the last
--     argument), then a strip from that ring (alpha) to the radius-30 ring (alpha 0) - a soft edge. The
--     framed teal windows (0xF / 0x10, sprites on texture 0x031A) are the marts' / menus' (0x80106D3C
--     with style 1 / 2), not a talk's.
--   * Text (the text slot renderer 0x800FC7E0): font 0 (22 px), white, no shadow; a space advances
--     cell width / 2 (11 px; field/GameUi); a new line (0x801327E0) moves cell height + the slot's line
--     spacing (0x42: 11) = 33 px down. Lines start at the origin; a page is never centred.
--   * The page-wait arrow (the slot's +0x46, set by code 0x03 = another page follows; not on the last
--     page, not under a choice): sprite 185 (texture 0x031A, cyan) at the pen after the last character
--     + (2, 8 + trunc(4 cos(pi c / 25))), c = frames mod 50 (0x800FD1E4).
--   * YES / NO (native 11 = 0x8001E184): window 0x12 at (50, 200) - the frame 342 and the dark box 341
--     (texture 0x0622), YES / NO (common 102 / 103), the pointer 343 on the chosen row; the question's
--     page stays in the message box without its arrow.
-- Checked against Dolphin (Phenac mart M1_shop_1F talk c14, the POKeMON CENTER nurse K07: box, text
-- rows, arrow, YES / NO; scratch_claude/colosseum/uifx1).
--
-- Drawn only when the cache has the game's fonts (GameUi); the LOVE-font box is untouched.

local GameUi = require("src.colosseum.field.GameUi")

local M = {}

M.ON = true            -- harnesses: false = FieldSkin's framed box (before / after shots)
M.YESNO_ON = true
M.WIN = 0x40
M.YESNO = 0x12
M.FONT = 0
M.LINE = 33            -- 22 + 11 (0x801327E0)
M.ORIGIN_DY = -4       -- 0x801058CC: y + (h - 4 - h)
M.ALPHA = 255 / 2 / 255 -- 0x8001EC08: the window's alpha (255) halved
M.R_IN, M.R_OUT = 15, 30
M.ARROW = 185
M.ARROW_DX, M.ARROW_DY, M.ARROW_BOB, M.ARROW_PERIOD = 2, 8, 4, 50
M.WHITE = { 1, 1, 1, 1 }
M.stats = { boxes = 0, arrows = 0, yesno = 0, fallback = 0 }

local function trunc(v) if v >= 0 then return math.floor(v) end return -math.floor(-v) end

-- the window 0x40 element's rectangle (the game's table) or its known values
function M.rect(f)
  local okW, W = pcall(function() return require("src.colosseum.field.GameWindows").get(f) end)
  W = okW and W or nil
  local el = W and W:window(M.WIN) and W:elements(M.WIN)[1]
  if el and el.e.w > 0 and el.e.h > 0 then return el.e.x, el.e.y, el.e.w, el.e.h, W end
  return 53, 303, 535, 121, W
end

-- 0x8001EC08's two rings + centre for (x, y, w, h) (the call's arguments, before the translation)
function M.shapePoints(x, y, w, h)
  local corner = { { x + w, y + h + 2 }, { x + w, y }, { x, y }, { x, y + h + 2 } }
  local inner, outer = {}, {}
  for i = 0, 31 do
    local a = 2 * math.pi * i / 32
    local s, c = math.sin(a), math.cos(a)
    local k = corner[math.floor(i / 8) + 1]
    outer[i + 1] = { trunc(M.R_OUT * s + x) + k[1], trunc(M.R_OUT * c + y) + k[2] }
    inner[i + 1] = { trunc(M.R_IN * s + x) + k[1], trunc(M.R_IN * c + y) + k[2] }
  end
  local cx = x + trunc(w / 2)
  local cy = y + trunc(h / 2)
  return inner, outer, { cx, cy }
end

-- the shade (one fan + one strip, vertex colours), at (ox, oy) = the translation
function M.drawShade(ox, oy, w, h, alpha)
  local inner, outer, ctr = M.shapePoints(0, 2, w, h)
  local a = alpha or M.ALPHA
  local fan, strip = { { ctr[1] + ox, ctr[2] + oy, 0, 0, 0, 0, 0, a } }, {}
  for i = 1, 33 do
    local p = inner[(i - 1) % 32 + 1]
    fan[#fan + 1] = { p[1] + ox, p[2] + oy, 0, 0, 0, 0, 0, a }
  end
  for i = 1, 33 do
    local o, p = outer[(i - 1) % 32 + 1], inner[(i - 1) % 32 + 1]
    strip[#strip + 1] = { o[1] + ox, o[2] + oy, 0, 0, 0, 0, 0, 0 }
    strip[#strip + 1] = { p[1] + ox, p[2] + oy, 0, 0, 0, 0, 0, a }
  end
  local g = love.graphics
  local fmt = { { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
  local key = w .. "x" .. h .. "@" .. ox .. "," .. oy .. ":" .. a
  if M.meshKey ~= key then
    M.meshKey = key
    M.fanMesh = g.newMesh(fmt, fan, "fan", "static")
    M.stripMesh = g.newMesh(fmt, strip, "strip", "static")
  end
  g.setColor(1, 1, 1, 1)
  g.draw(M.fanMesh)
  g.draw(M.stripMesh)
end

-- the DOL's own textures (0x031A: the arrow; 0x0622: the YES / NO) joined to the field's windows / atlases
local function dolArt(f, W, ui)
  if f.uifx1Dol ~= nil then return f.uifx1Dol end
  f.uifx1Dol = false
  pcall(function()
    local doc = f.frontDoc58
    if doc == nil then doc = require("src.colosseum.front.Front1Import").load(f.cache) or false; f.frontDoc58 = doc end
    if doc then
      local BF = require("src.colosseum.front.BattleFix1")
      pcall(BF.addSprites, W, doc); pcall(BF.addDolSprites, W, doc); pcall(BF.addDolTex, ui, doc)
      f.uifx1Dol = true
    end
  end)
  return f.uifx1Dol
end

local function sprite(W, ui, id, x, y)
  local sp = W and W.doc.sprites[id]
  if not (sp and type(sp.t) == "string") then return false end
  love.graphics.setColor(1, 1, 1, 1)
  return ui:drawRect(sp.t, sp.x, sp.y, sp.w, sp.h, x, y, sp.w, sp.h)
end

function M.frame() return math.floor(love.timer.getTime() * 60) end

-- E:drawBox's body for the game's style (true = drawn)
function M.drawBox(E, L, ui, oldBox)
  local b = E.box
  if not (M.ON and b and ui and ui:font(M.FONT)) then return false end
  local f = E.f
  local x, y, w, h, W = M.rect(f)
  E.skinHadBox = true
  ui:begin(L)
  local ox, oy = x, y + M.ORIGIN_DY
  M.drawShade(ox, oy, w, h)
  local lines = b.pages[b.page] or {}
  local left = math.floor(b.shown)
  local lastX, lastY
  for i, l in ipairs(lines) do
    local part = E.cut(l, left)
    local n = #GameUi.codes(part)
    local ly = oy + (i - 1) * M.LINE
    if n > 0 then ui:text(M.FONT, l, ox, ly, { color = M.WHITE, max = n }) end
    lastX, lastY = ox + ui:textWidth(M.FONT, part), ly
    left = left - #l
    if left <= 0 then break end
  end
  if E:boxDone() and not E.choiceBox and b.page < #b.pages and lastX then
    if W then dolArt(f, W, ui) end
    local c = M.frame() % M.ARROW_PERIOD
    local by = trunc(M.ARROW_BOB * math.cos(math.pi * c / (M.ARROW_PERIOD / 2)))
    if W and sprite(W, ui, M.ARROW, lastX + M.ARROW_DX, lastY + M.ARROW_DY + by) then M.stats.arrows = M.stats.arrows + 1 end
  end
  ui:finish()
  M.stats.boxes = M.stats.boxes + 1
  return true
end

-- ---- YES / NO (window 0x12) ------------------------------------------------------------------
function M.isYesNo(E)
  local c = E.choiceBox
  return M.YESNO_ON and c and not c.plus and E.CHOICES and c.opts == E.CHOICES and not (E.f and (E.f.uifx1NoYesNo or E.f.xd7ui))
end

function M.yesNoRects(E, ui)
  local W = require("src.colosseum.field.GameWindows").get(E.f)
  local win = W and W:window(M.YESNO)
  if not win then return nil end
  local out = {}
  local x0, y0, x1, y1
  for i, el in ipairs(W:choices(M.YESNO)) do
    local e = el.e
    out[i] = { i = i, x = win.x + e.x - 40, y = win.y + e.y - 6, w = math.abs(e.w) + 70, h = e.h + 12 }
  end
  for _, el in ipairs(W:elements(M.YESNO)) do
    local e = el.e
    if e.w ~= 0 and e.h ~= 0 then
      local ax, ay = win.x + e.x, win.y + e.y
      x0, y0 = math.min(x0 or ax, ax), math.min(y0 or ay, ay)
      x1, y1 = math.max(x1 or ax + math.abs(e.w), ax + math.abs(e.w)), math.max(y1 or ay + e.h, ay + e.h)
    end
  end
  out.panel = { x = x0 or win.x, y = y0 or win.y, w = (x1 or win.x) - (x0 or win.x), h = (y1 or win.y) - (y0 or win.y) }
  return out, W
end

function M.drawYesNo(E, ui)
  local W = require("src.colosseum.field.GameWindows").get(E.f)
  if not (W and W:window(M.YESNO)) then return false end
  dolArt(E.f, W, ui)
  local sp = W.doc.sprites[342]
  if not (sp and type(sp.t) == "string") then return false end
  W:drawWindow(ui, M.YESNO, { label = function(el, k)
    if math.floor(el.e.f / 0x80) % 2 == 1 then
      return W:label(el.e.m, ui, 1) or (k == 1 and "YES" or "NO"), M.WHITE, 1, "left"
    end
  end })
  local ch = W:choices(M.YESNO)
  local c = ch[(E.choiceBox and E.choiceBox.sel) or 1]
  local win = W:window(M.YESNO)
  local okP, errP = pcall(function()
    local A7 = require("src.colosseum.front.WinAnim7")
    local cx, cy, cw, chh = A7.cursorRect(W, c and c.e)
    local tex, csp
    if c then tex, csp = W:sprite(c.e.s2) end
    if cx and tex and csp then
      local bx, by = A7.cursor(W, M.YESNO, c.i)
      love.graphics.setColor(1, 1, 1, 1)
      ui:drawRect(tex, csp.x, csp.y, csp.w, csp.h, win.x + cx + bx, win.y + cy + by, cw, chh)
      M.stats.pointer = { x = win.x + cx + bx, y = win.y + cy + by, sel = E.choiceBox and E.choiceBox.sel }
    end
  end)
  if not okP then M.stats.error = tostring(errP) end
  M.stats.yesno = M.stats.yesno + 1
  return true
end

-- ---- r7: the mart's BUY / SELL / QUIT window (0x62) -------------------------------------------
-- Dolphin c9 (Pyrite mart): the three rows (100, 60 + 30k, white) sit in a grey frame with the bottom notches,
-- outer (53, 41) 116 x 118 (MEASURED), with the rows' cursor sprite (s2 188, the red-arrow ball) left of the
-- chosen row. 0x62 has no frame element of its own (its 698 is a 0x0 placeholder); the frame is the front end's
-- YES / NO window 0x11's pieces (corners 187 / 184 mirrored, sides 186, top / bottom middles 183, the striped
-- fill inset 11) laid out on the measured rect (RECONSTRUCTED: which frame code 0x62's runtime element calls).
M.MART_MENU = 0x62
M.MART_RECT = { x = 52, y = 44, w = 118, h = 112 } -- the frame's visible grey (Dolphin c9_71: x 52..169, y 44..155)
local function piece(W, ui, s, x, y, w, h)
  local tex, sp = W:sprite(s, W:windowTexture(0x11))
  if not (tex and sp) then return false end
  if w < 0 then return ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x - w, y, w, h) end
  return ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, w, h)
end
-- 0x11's layout (window space; the pieces carry ~9 / 8 / 11 / 15 px of clear margin): left corners 2..52, the top /
-- bottom middles 52..52+m, right corners mirrored to R = 102+m, sides 26 wide from y 32 for sd, bottom corners
-- 33 high below them; native m = 77, sd = 75 (visible 163 x 115). The visible rect gives m = w - 85, sd = h - 40.
function M.drawFrame(f, W, ui, r)
  dolArt(f, W, ui)
  if not W:sprite(187) then return false end
  local m, sd = math.max(0, r.w - 85), math.max(0, r.h - 40)
  local ox, oy, R = r.x - 9, r.y - 11, 102 + m
  -- the fill: the framed windows' box (callback 0x80105634's gradient, BattleMode5Import boxFill) with the window
  -- system's white lines every 4 px (alpha 0x38), as BattleMode9.msgWindow draws 0x10's
  local ix, iy, iw, ih = ox + 13, oy + 13, m + 73, sd + 35
  local doc = f.frontDoc58
  local fill = doc and doc.battleMode5 and doc.battleMode5.boxFill
  if fill then
    require("src.colosseum.front.FrontEnd").gradientBox(ix, iy, iw, ih, fill[1], fill[2], 1)
    local g = love.graphics
    g.setColor(1, 1, 1, 0x38 / 255); g.setLineWidth(1)
    for yy = 0, ih - 1, 4 do g.line(ix, iy + yy + 0.5, ix + iw, iy + yy + 0.5) end
  else M.drawShade(ix, iy, iw, ih) end
  love.graphics.setColor(1, 1, 1, 1)
  piece(W, ui, 187, ox + 2, oy + 2, 50, 30); piece(W, ui, 187, ox + R - 50, oy + 2, -50, 30)
  piece(W, ui, 186, ox + 2, oy + 32, 26, sd); piece(W, ui, 186, ox + R - 26, oy + 32, 26, sd)
  piece(W, ui, 184, ox + 2, oy + 32 + sd, 50, 33); piece(W, ui, 184, ox + R - 50, oy + 32 + sd, -50, 33)
  piece(W, ui, 183, ox + 52, oy + 6, m, 21); piece(W, ui, 183, ox + 52, oy + 40 + sd, m, 21)
  return true
end
-- ---- r7: the PC main page's icon wheel ------------------------------------------------------------
-- Dolphin m7pc (K08): the chosen row's icon sits left of a wheel, the next row's above it, the previous one's below
-- (both cut by the screen's right edge), the fourth behind; a choice turns the wheel a quarter. The icons are windows
-- 0x23 (POKeMON 159), 0x21 (Items 161), 0x22 (Save 160), 0x20 (Exit 162) on texture menu_019. MEASURED from the frames:
-- icon centres (488, 299) chosen, (607, 167) next, (626, 418) previous -> a circle at (614, 293), r 126, the chosen
-- at 180 degrees, the next at 270, the previous at 90. The turn's speed is RECONSTRUCTED (the peeks are 1 s apart).
M.PC_WHEEL = { cx = 614, cy = 293, r = 126, rate = 14 }
M.PC_ICONS = { { win = 0x23, s = 159 }, { win = 0x21, s = 161 }, { win = 0x22, s = 160 }, { win = 0x20, s = 162 } }
function M.drawPcWheel(f, W, ui, u)
  local n = #M.PC_ICONS
  local sel = u.msel or 1
  local now = love.timer.getTime()
  local a = u.wheel7 or sel
  local d = (sel - a) % n
  if d > n / 2 then d = d - n end
  local dt = math.min(0.1, now - (u.wheel7t or now))
  a = a + d * math.min(1, M.PC_WHEEL.rate * dt)
  if math.abs(d) < 0.01 then a = sel end
  u.wheel7, u.wheel7t = a, now
  local P = M.PC_WHEEL
  local drawn = 0
  love.graphics.setColor(1, 1, 1, 1)
  for k, ic in ipairs(M.PC_ICONS) do
    local tex, sp = W:sprite(ic.s, W:windowTexture(ic.win))
    if tex and sp then
      local ang = math.rad(180 + 90 * (k - a))
      local x, y = P.cx + P.r * math.cos(ang), P.cy + P.r * math.sin(ang)
      ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, math.floor(x - sp.w / 2), math.floor(y - sp.h / 2), sp.w, sp.h)
      drawn = drawn + 1
    end
  end
  M.stats.pcWheel = drawn
  return drawn > 0
end

-- ---- r7: the save page's Wes (Dolphin m7sv from K08) --------------------------------------------
-- Left of the summary circle the player's field model stands in its idle loop, turned a little to the right, head
-- at y ~157, feet at ~397, centred on x ~215 (MEASURED, 640 x 480); the YES / NO window covers his legs. Drawn like
-- FieldShop17's PC model (a canvas, the model's own lights). The turn and the lens are RECONSTRUCTED by eye.
M.SAVE_WES = { x = 140, y = 150, w = 150, h = 254, turn = 14, fov = 30, fill = 0.94, rate = 0.5 }
function M.drawSaveWes(f, ui, u)
  local S = M.SAVE_WES
  local pl = f and f.player
  local m = pl and pl.m
  if not (S and m and m.mesh and m.rec and m.rec.bmin and m.rec.bmax) then return false end
  local g = love.graphics
  local sc = math.min(2, ui.s or 1)
  local cw, ch = math.max(32, math.floor(S.w * sc)), math.max(32, math.floor(S.h * sc))
  if not u.wes7 or u.wes7:getWidth() ~= cw or u.wes7:getHeight() ~= ch then u.wes7 = g.newCanvas(cw, ch, { dpiscale = 1, msaa = 0 }) end
  local A = require("src.colosseum.field.FieldActor")
  local ci = A.roleClip(m, type(pl.crow) == "table" and pl.crow or nil, "idle")
  local clip = ci and A.clip(m, ci)
  local now = love.timer.getTime()
  u.wes7t0 = u.wes7t0 or now
  if m.mesh.skin and clip then m.mesh:setPose(clip, ((now - u.wes7t0) * 60 * S.rate) % math.max(1, clip.frames or 1)) end
  local MM = require("src.colosseum.render.ModelMesh")
  local r = m.rec
  local hgt = r.bmax[2] - r.bmin[2]
  local cy = (r.bmin[2] + r.bmax[2]) / 2
  local d = hgt / 2 / math.tan(math.rad(S.fov / 2)) / S.fill
  local th = math.rad(S.turn)
  local view = MM.lookAt(d * math.sin(th), cy, d * math.cos(th), 0, cy, 0)
  local vp = MM.mul4(MM.perspective(math.rad(S.fov), cw / ch, d * 0.05, d * 10), view)
  g.push("all"); g.origin(); g.setScissor()
  g.setCanvas({ u.wes7, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  m.mesh:draw(vp, { flipY = -1, texMatrix = true, view = view, lights = r.lights })
  g.setCanvas(); g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(u.wes7, S.x, S.y, 0, S.w / cw, S.h / ch)
  M.stats.wes = (M.stats.wes or 0) + 1
  return true
end

-- the clerk's line in the framed message window 0x10 (front end's msgWindow, as PcSave58's saved message)
function M.drawMartMsg(f, W, ui, text)
  if not (text and text ~= "") then return false end
  dolArt(f, W, ui)
  local FE = require("src.colosseum.front.FrontEnd")
  local fe = { W = W, ui = ui, gradientBox = FE.gradientBox, doc = f.frontDoc58 or nil }
  FE.drawAsk(fe, { text = text, yesno = false })
  return true
end
function M.drawMartMenu(f, W, ui, sel, labels)
  if not (W and W:window(M.MART_MENU)) then return false end
  local ok, err = pcall(function()
    if not M.drawFrame(f, W, ui, M.MART_RECT) then error("no frame sprite") end
    local win = W:window(M.MART_MENU)
    local A7 = require("src.colosseum.front.WinAnim7")
    for k, c in ipairs(W:choices(M.MART_MENU)) do
      local e = c.e
      local s = (labels and labels[k]) or W:label(e.m, ui, 1) or ({ "BUY", "SELL", "QUIT" })[k]
      ui:text(1, s, win.x + e.x, win.y + e.y, { color = M.WHITE })
      if k == sel then
        local cx, cy, cw, chh = A7.cursorRect(W, e)
        local tex, csp = W:sprite(e.s2)
        if cx and tex and csp then
          local bx, by = A7.cursor(W, M.MART_MENU, c.i)
          love.graphics.setColor(1, 1, 1, 1)
          ui:drawRect(tex, csp.x, csp.y, csp.w, csp.h, win.x + cx + (bx or 0), win.y + cy + (by or 0), cw, chh)
          M.stats.martCursor = { x = win.x + cx, y = win.y + cy }
        end
      end
    end
  end)
  if not ok then M.stats.error = tostring(err) end
  return ok
end

-- ---- the battle's message line (window 0x50, the same callback 0x801058CC) --------------------
-- For 0x50 the shade's size is the TEXT's (0x800FA444: the whole message, not the typed part) and the
-- origin is (x, y + h - 4 - text height): the line sits on the element's bottom, the shade hugs it.
-- Dolphin (Phenac stadium double battle): "WES threw a SNAG BALL!" at (53, 415) in font 0, one row = 23
-- high (378 + 64 - 4 - 23).
M.BATTLE_ON = true
M.BATTLE_ARROW = true
-- the lines that wait for A (Gen 3's EXP / level-up lines; Dolphin: "gained ... EXP. Points!" carries the arrow,
-- "A critical hit!" / "WES threw a SNAG BALL!" / "Gotcha!" do not): 30002 gained, 30005 grew, 30006 learned
M.WAIT_LINES = { [30002] = true, [30005] = true, [30006] = true }
M.BATTLE_EL = 103
M.ROW1_H = 23
function M.battleBox(self, W, ui)
  local m = self.msg
  if not (M.BATTLE_ON and m and m.text and m.text ~= "" and ui and ui:font(M.FONT)) then return false end
  local e = W and W.doc and W.doc.elements[M.BATTLE_EL]
  local x, y, h = 53, 378, 64
  if e then x, y, h = e.x, e.y, e.h end
  local lines = {}
  for ln in (m.text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = ln end
  local tw = 0
  for _, ln in ipairs(lines) do tw = math.max(tw, ui:textWidth(M.FONT, ln)) end
  local th = M.ROW1_H + (#lines - 1) * M.LINE
  local ox, oy = x, y + h - 4 - th
  M.drawShade(ox, oy, tw, th)
  local shown = m.full and #m.text or math.floor((m.t or 0) * (self.TYPE_SPEED or 60))
  local used = 0
  for i, ln in ipairs(lines) do
    local left = shown - used
    if left <= 0 then break end
    local n = #GameUi.codes(ln:sub(1, left))
    if n > 0 then ui:text(M.FONT, ln, ox, oy + (i - 1) * M.LINE, { color = M.WHITE, max = n }) end
    used = used + #ln + 1
  end
  -- r4 (Dolphin "ESPEON gained 279 EXP. Points!"): the battle line waits for A with the same arrow (sprite 185 after
  -- the last character, 0x800FD1E4) once it is fully typed
  local cur = self.cur
  if M.BATTLE_ARROW and #lines > 0 and shown >= #m.text and W and cur and cur.t == "msg" and M.WAIT_LINES[cur.id] then
    local last = lines[#lines]
    local c = M.frame() % M.ARROW_PERIOD
    local by = trunc(M.ARROW_BOB * math.cos(math.pi * c / (M.ARROW_PERIOD / 2)))
    local okD = pcall(dolArt, self.f, W, ui)
    if okD then sprite(W, ui, M.ARROW, ox + ui:textWidth(M.FONT, last) + M.ARROW_DX, oy + (#lines - 1) * M.LINE + M.ARROW_DY + by) end
  end
  M.stats.battle = (M.stats.battle or 0) + 1
  return true
end

-- the command / move windows (0x4B / 0x4C; Dolphin, Phenac stadium): the tab (element 180 / 193, a callback) holds
-- the POKeMON's NAME in font 0 (the port wrote "What will X do?"); every row's label is white and the chosen row
-- carries its cursor sprite (the element's second sprite 54, the red chevrons, 0x80104CA0) - the port painted
-- the chosen label gold instead.
M.CMD_ON = true
M.PP_PAD = true
M.HP_FONT = 3
M.SNAG_BOXES = true
M.MOVE_FONT = 3
M.MOVE_NAME_EL = { [196] = true, [197] = true, [198] = true, [199] = true }
M.TAB_DY = -6
-- the party balls (windows 0xF1 player / 0xF3 foe, six 15 x 15 slots; slot callback 0x8000FFA8: element
-- 4522 + k = slot k, state 0 / 1 / 2 / 3 -> sprite 436 / 940 / 942 / 941 on menu003 = empty / healthy / fainted /
-- a status) shown with the command windows (Dolphin: above the first HP boxes while a command is chosen)
M.BALLS_ON = true
M.BALL_WIN = { 0xF1, 0xF3 }
M.BALL_SPRITE = { empty = 436, ok = 940, fainted = 942, status = 941 }
function M.ballState(m)
  if not m then return "empty" end
  if (m.hp or 0) <= 0 then return "fainted" end
  if m.status then return "status" end
  return "ok"
end
function M.drawBalls(self, W, ui)
  for k = 1, 2 do
    local id = M.BALL_WIN[k]
    local win = W:window(id)
    local side = self.b and self.b.sides[k]
    if win and side then
      for j, el in ipairs(W:elements(id)) do
        if j > 6 then break end
        local sp = W.doc.sprites[M.BALL_SPRITE[M.ballState(side.party and side.party[j])]]
        if sp and type(sp.t) == "string" then
          love.graphics.setColor(1, 1, 1, 1)
          ui:drawRect(sp.t, sp.x, sp.y, sp.w, sp.h, win.x + el.e.x, win.y + el.e.y, sp.w, sp.h)
        end
      end
    end
  end
end

function M.commandExtras(self, W, ui, c)
  if M.BALLS_ON then pcall(M.drawBalls, self, W, ui) end
  local id = c.stage == "cmd" and 0x4B or 0x4C
  local tab = W.doc.elements[id == 0x4B and 180 or 193]
  local name = c.mon and c.mon.name
  if tab and name then ui:text(M.FONT, name, tab.x, tab.y + M.TAB_DY, { color = M.WHITE }) end
  local sel = c.stage == "target" and c.move or c.sel
  local ch = W:choices(id)
  local el = ch[sel or 1]
  if el and M.cursorChain(W, ui, id, el, 0, 0) > 0 then M.stats.cursor = (M.stats.cursor or 0) + 1 end
end

-- 0x80104CA0: a chosen element's cursor OBJECT is a CHAIN of sprite rows - the element's second sprite, then each
-- row's +0x14 next row until a row with flag 0x80 (54 -> 55 on the battle menus: the big chevron at (-15, 0) and the
-- small one at (-18, 3) bouncing on its own loop 56 = Dolphin's ">>"). Each object: the element's point + the row's
-- bytes 5 / 6 (WinAnim7's cursor table), its own size, its own animation (the row's loop). The port's rows carry
-- no next field: the next row is id + 1 (DOL rows 54 / 55 checked).
M.CHAIN_MAX = 4
function M.cursorChain(W, ui, id, el, ox, oy)
  local A7 = require("src.colosseum.front.WinAnim7")
  local t = A7.tables(W)
  local sid, n = el.e.s2, 0
  for k = 1, M.CHAIN_MAX do
    local sp = sid and sid > 0 and W.doc.sprites[sid]
    if not sp then break end
    local tex = W:sprite(sid)
    local off = t and t.cursor and t.cursor[sid]
    if not off then break end
    local bx, by = 0, 0
    if k == 1 then bx, by = A7.cursor(W, id, el.i)
    else local o = A7.loopObj(W, "uifx1cur" .. sid, sid); if o then bx, by = o.x - (o.hx or 0), o.y - (o.hy or 0) end end
    if tex then
      love.graphics.setColor(1, 1, 1, 1)
      ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, ox + el.e.x + off[1] + bx, oy + el.e.y + off[2] + by, sp.w, sp.h)
      n = n + 1
    end
    if math.floor((sp.f or 0) / 0x80) % 2 == 1 then break end
    sid = sid + 1
  end
  return n
end

-- uifx1 r4: which HP boxes show outside the command phase. Dolphin (Phenac stadium, dol_r3battle / x120 .. x1500):
-- with the command windows every box; otherwise only the boxes of the POKeMON the current action involves (the snag
-- target from "WES threw a SNAG BALL!" to the ball's end, SPINARAK alone on its own turn). RECONSTRUCTED rule: the
-- code that opens a battler's box outside the command phase was not found (the command input 0x80264C78 opens all
-- through 0x80011288, the battle end closes them through 0x801EF2D4); the port keeps the last action's set between
-- events that name no POKeMON. nil = every box.
M.FOCUS_ON = true
local function addMon(set, v) if type(v) == "table" and v.side and v.max then set[v] = true; return true end return false end
function M.focus(self)
  if self.phase == "command" or self.cmd and self.phase == "command" then self.uifx1Focus = nil; return nil end
  local e, q = self.cur, self.queue
  local set, any = {}, false
  if e then
    if e.t == "snagseq" then any = addMon(set, e.mon)
    elseif e.t == "msg" and q and q[1] and q[1].t == "snagseq" then any = addMon(set, q[1].mon)
    elseif M.FOCUS_ON then
      any = addMon(set, e.mon) or any
      -- r5: a motion names only its own battler (Dolphin: the attacker's box alone during its move, the target's alone
      -- during the hit and the "A critical hit!" that follows); other events add their targets
      if e.t ~= "motion" then for _, t in ipairs(e.targets or {}) do any = addMon(set, t) or any end end
      if e.t == "msg" then for _, v in pairs(e.vars or {}) do any = addMon(set, v) or any end end
    end
  end
  if any then self.uifx1Focus = set; return set end
  if not M.FOCUS_ON then return nil end
  return self.uifx1Focus
end

-- r6: the level-up STAT WINDOW (Dolphin gym battle, m6gym p13): after "<mon> grew to Lv. N!" a shade box (the same
-- 0x8001EC08 shade) with two columns of three rows - HP / ATTACK / DEFENSE and SP. ATK / SP. DEF / SPEED, each "+ n" -
-- font 0, rows 32 apart from (102, 328), the "+" at x 217 / 417, the gains right-aligned at 259 / 459. RECONSTRUCTED:
-- the window's id / callback (not read), the hold (A or STATWIN_HOLD seconds), no second page with the totals.
M.STATWIN_ON = true
M.STATWIN_HOLD = 2.0
M.STATWIN = { x = 102, y = 328, w = 357, row = 32, plus = { 217, 417 }, right = { 259, 459 }, label = { 102, 302 } }
M.STAT_ORDER = { { "hp", 11205, "HP" }, { "atk", 11206, "ATTACK" }, { "def", 11207, "DEFENSE" },
  { "spa", 11208, "SP. ATK" }, { "spd", 11209, "SP. DEF" }, { "spe", 11210, "SPEED" } }
local STAT_KEYS = { "hp", "atk", "def", "spa", "spd", "spe" }
function M.statGains(old, new)
  local d = {}
  for i, k in ipairs(STAT_KEYS) do
    local o = old and (old[k] or old[i]) or 0
    local n = new and (new[k] or new[i]) or 0
    d[k] = (n or 0) - (o or 0)
  end
  return d
end
function M.drawStatWin(self, W, ui, e)
  local S = M.STATWIN
  M.drawShade(S.x, S.y, S.w, S.row * 2 + M.ROW1_H)
  for i, r in ipairs(M.STAT_ORDER) do
    local col, row = i <= 3 and 1 or 2, (i - 1) % 3
    local y = S.y + row * S.row
    local lab
    pcall(function() lab = W:label(r[2], ui, M.FONT) end)
    lab = (lab and lab:gsub("^%s+", "")) or r[3]
    if lab == "" then lab = r[3] end
    ui:text(M.FONT, lab, S.label[col], y, { color = M.WHITE })
    ui:text(M.FONT, "+", S.plus[col], y, { color = M.WHITE })
    local v = tostring((e.gains and e.gains[r[1]]) or 0)
    ui:text(M.FONT, v, S.right[col] - ui:textWidth(M.FONT, v), y, { color = M.WHITE })
  end
  M.stats.statwin = (M.stats.statwin or 0) + 1
end

M.INTRO_CLASS = true
M.WANTS, M.WOULD = 30318, 30317
function M.trainerClassName(f, tid)
  if not (f and f.cache and tid) then return nil end
  local okB, box = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_box25.lua")
  local cls = okB and type(box) == "table" and box.trainerClass and box.trainerClass[tid]
  if not cls then return nil end
  local CN = require("src.colosseum.online.ColoClassNames")
  local t = CN.tables(f)
  local id = t and t.classText and t.classText[cls]
  return id and CN.clean(t.common[id]) or nil
end
function M.introLine(self)
  if self.xdBattle then return end
  local opp = self.foeTrainer
  for _, e in ipairs(self.queue or {}) do
    if e.t == "msg" and e.id == M.WANTS then
      local cls = M.trainerClassName(self.f, opp)
      if cls and cls ~= "" then
        -- the id stays 30318 (PlusBattle's wild intro and others key on BA.TEXT.WANTS); the swap is at format time
        e.vars = e.vars or {}
        e.vars[0x22], e.vars[0x23], e.vars.uifx1Would = cls, self.foeName, true
        M.stats.intro = (M.stats.intro or 0) + 1
      end
      return
    end
  end
end

local function installBattle()
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okB and type(B19) == "table" and B19.messageBox) or B19._uifx1 then return end
  B19._uifx1 = true
  local old = B19.messageBox
  local function box(self, W, ui)
    if M.STATWIN_ON and self.cur and self.cur.t == "statwin19" then
      local okS, errS = pcall(M.drawStatWin, self, W, ui, self.cur)
      if okS then return end
      M.stats.error = tostring(errS)
    end
    local ok, drawn = pcall(M.battleBox, self, W, ui)
    if ok and drawn then return end
    if not ok then M.stats.error = tostring(drawn) end
    return old(self, W, ui)
  end
  B19.messageBox = box
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if okA and type(BA) == "table" and BA.messageBox == old then BA.messageBox = box end
  -- the HP boxes' name / level / HP numbers: Dolphin draws them in the narrow 18 px font (3) at full size; the
  -- port used font 1 at 0.8 (wider letters). The gender marks stay in font 1 (font 3 has no glyph for them).
  -- r6: the stat window event after a level-up's "grew to" line (Battle19.levelUp wrapped), held like a waiting line
  if okB and B19.levelUp and not B19._uifx1Lv then
    B19._uifx1Lv = true
    local oLv = B19.levelUp
    B19.levelUp = function(self, m, lv, ...)
      local old = {}
      for i, k in ipairs(STAT_KEYS) do old[k] = (m.stats and (m.stats[k] or m.stats[i])) or nil end
      old.hp = old.hp or m.max
      local out = oLv(self, m, lv, ...)
      if M.STATWIN_ON and type(out) == "table" and out[1] then
        local new = {}
        for i, k in ipairs(STAT_KEYS) do new[k] = (m.stats and (m.stats[k] or m.stats[i])) or nil end
        new.hp = new.hp or m.max
        table.insert(out, 2, { t = "statwin19", mon = m, gains = M.statGains(old, new) })
      end
      return out
    end
  end
  -- r6: the trainer's challenge line (Dolphin m5gym / m6gym: "COOLTRAINER LIQUI would like to battle!", "LADY GWIN
  -- would like to battle!") is fight 30317 = class (code 0x22) + name (0x23) + "would like to battle!"; the port used
  -- 30318 "<name> wants to battle!". The class: box25's trainerClass[trainer] -> the class table's name (ColoImport4,
  -- as online's ColoClassNames). Kept as 30318 when the class is unknown or two trainers fight together.
  local okT, BT = pcall(require, "src.colosseum.battle.BattleText")
  if okT and type(BT) == "table" and BT.format and not BT._uifx1Would then
    BT._uifx1Would = true
    local oFmt = BT.format
    BT.format = function(ctx, id, vars, ...)
      if id == M.WANTS and type(vars) == "table" and vars.uifx1Would and ctx and ctx.fight and ctx.fight[M.WOULD] then
        id = M.WOULD
      end
      return oFmt(ctx, id, vars, ...)
    end
  end
  if okA and type(BA) == "table" and BA.new and not BA._uifx1Intro then
    BA._uifx1Intro = true
    local oNew = BA.new
    BA.new = function(f, battleId, opts, ...)
      local self, err = oNew(f, battleId, opts, ...)
      if self and M.INTRO_CLASS then pcall(M.introLine, self) end
      return self, err
    end
  end
  if okA and type(BA) == "table" and BA.eventDone and not BA._uifx1Sw then
    BA._uifx1Sw = true
    local oDone = BA.eventDone
    BA.eventDone = function(self, e, dt, ...)
      if e and e.t == "statwin19" then return (self.t - (e.t0 or self.t)) >= M.STATWIN_HOLD or e.skip == true end
      return oDone(self, e, dt, ...)
    end
  end
  if okA and type(BA) == "table" and BA.hpBoxes and not BA._uifx1Hp then
    BA._uifx1Hp = true
    local oHp = BA.hpBoxes
    BA.hpBoxes = function(self, W, ui, ...)
      if not (M.HP_FONT and ui) then return oHp(self, W, ui, ...) end
      local oText = ui.text
      ui.text = function(u, f, str, x, y, o)
        if f == 1 and type(str) == "string" and not str:find("\226\153[\128\130]") then
          local o2 = {}
          for k2, v2 in pairs(o or {}) do o2[k2] = v2 end
          local sc = o2.scale or 1
          o2.scale = nil
          return oText(u, M.HP_FONT, str, x, y + (sc < 1 and 1 or 0), o2)
        end
        return oText(u, f, str, x, y, o)
      end
      -- Dolphin (Phenac stadium, x120 .. x1500): from "WES threw a SNAG BALL!" to the ball's end only the TARGET's HP
      -- box shows (the player's boxes and the other foe's go away while the throw plays)
      local hid = {}
      if M.SNAG_BOXES then
        local keep = M.focus(self)
        if keep then
          for k = 1, 2 do for _, mm in ipairs(self.b.sides[k].active) do
            local a = self.actors and self.actors[mm]
            if a and not keep[mm] and not a.hidden then a.hidden = true; hid[#hid + 1] = a end
          end end
        end
      end
      local ok, err = pcall(oHp, self, W, ui, ...)
      for _, a in ipairs(hid) do a.hidden = false end
      ui.text = nil
      if rawget(ui, "text") then ui.text = oText end
      if not ok then error(err, 0) end
    end
  end
  if okA and type(BA) == "table" and BA.commandWindows and not BA._uifx1Cmd then
    BA._uifx1Cmd = true
    local oCmd = BA.commandWindows
    BA.commandWindows = function(self, W, ui, L, ...)
      local c = self.cmd
      if not (M.CMD_ON and c and (c.stage == "cmd" or c.stage == "move" or c.stage == "target") and W and ui) then return oCmd(self, W, ui, L, ...) end
      local P = require("src.colosseum.field.FieldPdaScreen")
      local oOpts, prompt = P.windowOpts, c.prompt
      P.windowOpts = function(W2, ui2, id, o)
        local lab = o and o.label
        if lab then o.label = function(el, ...) local t, col, f, al = lab(el, ...); if col and col[1] == 1 and col[3] and col[3] < 0.5 then col = M.WHITE end
          if t and id == 0x4C and el and M.MOVE_NAME_EL[el.i] then f = M.MOVE_FONT end -- Dolphin: the move names in the narrow 18 px font (3)
          return t, col, f, al end end
        return oOpts(W2, ui2, id, o)
      end
      c.prompt = nil
      -- the PP field: Dolphin "22/ 25" (the max in a 3-wide field); the port printed "22/25"
      local oText = ui.text
      if M.PP_PAD then
        ui.text = function(u, f, str, ...)
          local a1, a2 = tostring(str or ""):match("^(%d+)/(%d+)$")
          if a1 and c.stage ~= "cmd" then str = ("%2d/%3d"):format(tonumber(a1), tonumber(a2)) end
          return oText(u, f, str, ...)
        end
      end
      local ok, err = pcall(oCmd, self, W, ui, L, ...)
      ui.text = oText
      if rawget(ui, "text") == oText and getmetatable(ui) and getmetatable(ui).text == oText then ui.text = nil end
      P.windowOpts, c.prompt = oOpts, prompt
      if ok then pcall(M.commandExtras, self, W, ui, c) end
      if not ok then error(err, 0) end
    end
  end
end
M.installBattle = installBattle

function M.install(E)
  pcall(installBattle)
  if not E or E._uifx1 then return end
  E._uifx1 = true
  local oBox, oSkin, oMenus = E.drawBox, E.skinMenu, E.drawMenus
  function E:drawBox(L, ...)
    local ui = GameUi.get(self.f)
    if ui then
      local ok, drawn = pcall(M.drawBox, self, L, ui)
      if ok and drawn then return end
      if not ok then M.stats.error = tostring(drawn); pcall(ui.finish, ui) end
    end
    M.stats.fallback = M.stats.fallback + 1
    return oBox(self, L, ...)
  end
  if oSkin then
    function E:skinMenu(ui, L)
      if M.isYesNo(self) then
        local r = M.yesNoRects(self, ui)
        if r then return r end
      end
      return oSkin(self, ui, L)
    end
  end
  if oMenus then
    function E:drawMenus(L)
      local ui = GameUi.get(self.f)
      if not (ui and M.isYesNo(self)) then return oMenus(self, L) end
      if self.lastPage and not self.box then
        self.box = { pages = { self.lastPage }, page = 1, shown = 1e9 }
        self.skinHadBox = true
        self:drawBox(L)
        self.box = nil
      end
      ui:begin(L)
      local ok, drawn = pcall(M.drawYesNo, self, ui)
      ui:finish()
      if ok and drawn then return end
      if not ok then M.stats.error = tostring(drawn) end
      if self.f then self.f.uifx1NoYesNo = true end -- this field has no window 0x12 art: the old box from now on
      return oMenus(self, L)
    end
  end
end

return M
