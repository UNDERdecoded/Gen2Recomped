-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 26 (XD-MENUS): THE BATTLE'S HP BOXES, PARTY BALL ROWS AND TURN BOX FROM THEIR OWN WINDOWS (start.dol).
--
-- Read (kit xd24m tools/fx.py; docs/xd/FORMATS.md "Round 26 (XD-MENUS)"):
--   * HP BOXES = window 0x37 (the player's, 24, 46: 28 elements) and 0x38 (the foe's, 382, 46: 13, mirrored), group 5.
--     Every element's callback 0x8001641C first runs 0x8001760C (visibility: 0x8010E6A4(el, 1) = SHOWN): byte +0x29
--     of the box's POKeMON record picks the panel - 0 the grey 0x8A (+ strip 0x8B, the EXP frame 0x97 / fill 0x92), else
--     the purple 0x9D (+ strip 0x9E, the five gauge segments 0x93 / fills 0x91) and for 2 the magenta 0xF0 / 0xF1 over
--     it; byte +0x16 == 1 hides every strip / bar of the bottom row. Then per element (jump table 0x80321E80):
--       0xE7 / 0xF3 the name (code 0x37, message 0x4279) and the gender after it (+0x28: 0 message 0x9C5, 1 0x9C6, at
--       the name's measured width + 4); 0xE9 / 0xF5 the level (+0x17) right-aligned in the element unless +0x2D; 0xEA /
--       0xF7 the "Lv" picture 0x95 (hidden when +0x2D); 0xE8 / 0xF4 the HP numbers: the shown HP right-aligned to x 24,
--       "/" (message 0x42C2) at 32, the maximum (+0x18) right-aligned to the element's width; 0xEB / 0xF8 the status
--       picture (+0x24: 0x85 SLP, 0x84 PKRS, 0x83 PSN, 0x82 FRZ, 0x81 BRN, 0x80 PAR, 0x7F / 0x7E FNT) at the element's
--       size; 0xDA / 0xF2 the HP fill: hp <= 0 none, <= 20 % part 0xA0 (red), <= 50 % 0x9F (yellow), else 0x90
--       (green), ceil(hp x w / max) wide; 0xDC the EXP fill 0x92, ceil(w x got / span); 0xE2 .. 0xE6 the gauge fills
--       0x91: segment k (from the left) = clamp((r - 0.2 k) / 0.2) x w, r = gauge / maximum; 0xD2 / 0xED the face.
--   * PARTY BALLS: window 0x42's 0xB1 .. 0xB6 (the player's, 36 + 15 k, 39) and 0x44's 0xC4 .. 0xC9 (the foe's,
--     515 + 15 k, 39), callback 0x8001C1B8: the slot's state byte 0 / 1 / 2 / 3 -> part 0x8C / 0x8D / 0x8E / 0x8F.
--   * TURN = window 0xB5: the picture 0x236 (258, 57, 124 x 32: "Turn" and the dark well) and the number (element 2,
--     339, 64; callback 0x800178FC: message 0x4351 at x 8 for one digit, 0 for two).
-- RECONSTRUCTED: the text faces (the game's battle font is not in the cache: font 1 scaled, MEASURED on Dolphin xd12
-- c2 / c3), the ball states from the party (1 healthy, 2 a status, 3 fainted, 0 empty), the strip shown only when
-- the POKeMON carries EXP (byte +0x16 not read from the battle), the gender colours.

local M = {}
M.ON = true
M.MINE, M.FOE, M.BALLS_MINE, M.BALLS_FOE, M.TURN = 0x37, 0x38, 0x42, 0x44, 0xB5
M.EL = {
  [0x37] = { panel = { 0xD3, 0xD5, 0xD7 }, strip = { 0xD4, 0xD6, 0xD8 }, face = 0xD2, hpFrame = 0xD9, hpFill = 0xDA, expFrame = 0xDB, expFill = 0xDC,
    gauge = { 0xE1, 0xE0, 0xDF, 0xDE, 0xDD }, gaugeFill = { 0xE6, 0xE5, 0xE4, 0xE3, 0xE2 }, name = 0xE7, hp = 0xE8, level = 0xE9, lv = 0xEA, status = 0xEB },
  [0x38] = { panel = { 0xEE, 0xEF, 0xF0 }, face = 0xED, hpFrame = 0xF1, hpFill = 0xF2, name = 0xF3, hp = 0xF4, level = 0xF5, lv = 0xF7, status = 0xF8 },
}
M.BALL_EL = { [0x42] = { 0xB1, 0xB2, 0xB3, 0xB4, 0xB5, 0xB6 }, [0x44] = { 0xC4, 0xC5, 0xC6, 0xC7, 0xC8, 0xC9 } }
M.BALL_PART = { [0] = 0x8C, 0x8D, 0x8E, 0x8F }
M.STATUS_PART = { slp = 0x85, pkrs = 0x84, psn = 0x83, tox = 0x83, frz = 0x82, brn = 0x81, par = 0x80, fnt = 0x7E }
M.FILL = { green = 0x90, yellow = 0x9F, red = 0xA0, exp = 0x92, gauge = 0x91 }
M.HP_SLASH_X, M.HP_NUM_RIGHT = 32, 24
M.TURN_NUM_DX = 8
-- the text faces { font, sx, sy, dx, dy } (MEASURED: Dolphin xd12 c2 / c3 ink; see FORMATS "Round 26")
M.FACE = {
  name = { font = 1, sx = 0.59, sy = 0.81, dx = 0, dy = -4 },
  level = { font = 1, sx = 0.74, sy = 0.84, dx = 0, dy = -4 },
  hp = { font = 1, sx = 0.72, sy = 0.84, dx = 0, dy = -4 },
  turn = { font = 0, sx = 0.85, sy = 0.9, dx = 0, dy = -4 },
}
-- the bottom strip (EXP / gauge) hidden (byte +0x16 == 1): RECONSTRUCTED as the battle kinds without EXP - the opening
-- simulation / tutorial 0x0F / 0x0E (Dolphin xd12 c1 .. c4: no strip), Battle Bingo 0x0D, 6 / 7
M.NO_STRIP_KIND = { [0x0F] = true, [0x0E] = true, [0x0D] = true, [6] = true, [7] = true }
function M.noStrip(kind) return kind ~= nil and M.NO_STRIP_KIND[kind] == true end
M.GENDER_COL = { m = { 0.35, 0.6, 1, 1 }, f = { 0.92, 0.16, 0.27, 1 } } -- f measured on Dolphin c2
M.stats = { boxes = 0, balls = 0, turn = 0 }

-- ---- pure rules --------------------------------------------------------------------------------------------------
-- the HP fill's part and width (0x80016A24): hp <= 0 none; <= 20 % red; <= 50 % yellow; else green; ceil(hp w / max)
function M.hpFill(hp, max, w)
  max = math.max(1, max or 1)
  hp = math.max(0, math.min(hp or 0, max))
  if hp <= 0 then return nil, 0 end
  local part = M.FILL.green
  if hp <= 20 * max / 100 then part = M.FILL.red elseif hp <= 50 * max / 100 then part = M.FILL.yellow end
  return part, math.floor((hp * w + max - 1) / max)
end
-- the EXP fill's width (0x80016D44): got = min(got, span), ceil(got w / span)
function M.expFill(got, span, w)
  if not span or span <= 0 then return 0 end
  got = math.max(0, math.min(got or 0, span))
  return math.floor((got * w + span - 1) / span)
end
-- a gauge segment's fill (0x80016FD4 ..): segment k = 0 .. 4 from the left, r = the gauge's share
function M.gaugeFill(r, k, w)
  r = r or 0
  if r >= 0.2 * (k + 1) - 1e-6 then return w end -- each segment first asks "r >= its top" (full)
  local f = (r - 0.2 * k) / 0.2
  return math.max(0, math.floor(f * w + 1e-6))
end
-- the panel variant (byte +0x29): 0 grey, 1 purple (a Shadow POKeMON), 2 magenta
function M.variant(m) return (m and m.shadowId and not m.purified) and 1 or 0 end
-- the ball state of a party slot
function M.ballState(mm)
  if not mm then return 0 end
  if ((M.SLOT13 ~= false and mm.disp) or mm.hp or 0) <= 0 then return 3 end -- xd40b13: the HP shown (m.disp), so a ball goes dark when its member's faint plays, not from the turn's first frame (kit bfx12 g2)
  if mm.status and mm.status ~= "" then return 2 end
  return 1
end
function M.statusPart(st)
  if not st or st == "" then return nil end
  return M.STATUS_PART[tostring(st):lower()]
end

-- ---- drawing ---------------------------------------------------------------------------------------------------
local function els(doc, win)
  local W = require("src.xd.Xd21Win")
  local w = W.window(doc, win)
  local ch = W.chain(doc, win)
  if not (w and ch) then return nil end
  local t = {}
  local base = M.BASE[win] -- xd20 (r27 menus): the other boxes' chains (0x40 / 0x41 / 0x69 / 0x6A) keyed as 0x37's / 0x38's ids
  for k, c in ipairs(ch) do t[base and (base + k - 1) or c.i] = { x = w.x + c.e.x, y = w.y + c.e.y, w = c.e.w, h = c.e.h, part = c.e.part } end
  return t
end
-- xd20 (r27 menus): the box windows by their chain shape: the player's (28 elements, as 0x37: 0xD0 ..) and the foe's
-- (13, as 0x38: 0xEC ..); the DOUBLES layout = 0x37 / 0x40 (11, 111) for the player's two, 0x38 / 0x41 (395, 111) for
-- the foe's, the ball rows 0x43 (16 + 15 k, 172) / 0x45 (535 + 15 k, 172). (0x69 / 0x6A: the same pair swapped -
-- player at the right - not used by the port.)
M.BASE = { [0x37] = 0xD0, [0x40] = 0xD0, [0x69] = 0xD0, [0x38] = 0xEC, [0x41] = 0xEC, [0x6A] = 0xEC }
M.KIND = { [0x37] = 0x37, [0x40] = 0x37, [0x69] = 0x37, [0x38] = 0x38, [0x41] = 0x38, [0x6A] = 0x38 }
M.DOUBLES = { mine = { 0x37, 0x40 }, foe = { 0x38, 0x41 }, balls = { 0x43, 0x45 } }
M.BALL_EL[0x43] = { 0xBE, 0xBF, 0xC0, 0xC1, 0xC2, 0xC3 }
M.BALL_EL[0x45] = { 0xCA, 0xCB, 0xCC, 0xCD, 0xCE, 0xCF }
M.els = els

local function text(gu, face, t, x, y, ox, oy, s, align, w, col)
  if not t or t == "" then return 0 end
  local g = love.graphics
  local tw = gu:textWidth(face.font, t) * face.sx
  local xx = x + (face.dx or 0)
  if align == "right" and w then xx = x + w - tw end
  g.push(); g.translate(ox + xx * s, oy + (y + (face.dy or 0)) * s); g.scale(face.sx, face.sy)
  gu:text(face.font, t, 0, 0, { scale = s, color = col or { 1, 1, 1, 1 } })
  g.pop()
  return tw
end
M.textWidth = function(gu, face, t) return gu:textWidth(face.font, t) * face.sx end

local function part(f, doc, id, e, ox, oy, s, w, h, a)
  if not (id and e) then return end
  require("src.xd.Xd21Win").drawPart(f, doc, id, e.x, e.y, w or e.w, h or e.h, { 255, 255, 255, a or 255 }, ox, oy, s)
end

local function face(me, m, e, ox, oy, s)
  local H = require("src.xd.XdBattleHud")
  local fimg = m.species and H.face(me, m.species, m) -- xd38m: + the member (XD001's dark face)
  if not fimg then return end
  local g = love.graphics
  local r = math.abs(e.w) / 2 * s
  local cx, cy = ox + (e.x + math.abs(e.w) / 2) * s, oy + (e.y + e.h / 2) * s
  local okS = pcall(function() g.stencil(function() g.circle("fill", cx, cy, r) end, "replace", 1); g.setStencilTest("greater", 0) end)
  local fw, fh = fimg:getDimensions()
  local side = math.min(fw, fh)
  if fw == fh and side >= 84 then side = side / 2 end
  me._fq26 = me._fq26 or {}
  local low = m.shiny == true and fw < fh and fh >= 2 * side -- xdrun4: a shiny POKeMON's face = the lower one of the stacked pair (Dolphin: shiny EEVEE's yellow face; Colosseum's rule, Shiny1Look.lowerFace)
  local qk = low and (tostring(fimg) .. "s") or fimg
  local q = me._fq26[qk] or g.newQuad(0, low and side or 0, side, side, fw, fh)
  me._fq26[qk] = q
  local k = 2 * r / side
  g.setColor(1, 1, 1, 1)
  g.draw(fimg, q, cx - side * k / 2, cy - side * k / 2, 0, k, k)
  if okS then g.setStencilTest() end
end

local function genderOf(me, m)
  local okD, d = pcall(require("src.xd.XdBattle").data, me.f)
  local sp = okD and d and d.xd and d.xd.species and d.xd.species[m.species]
  return require("src.xd.Xd11Summary").gender(sp and sp.r, m), sp
end

function M.box(me, doc, gu, win, m, ox, oy, s)
  local f = me.f
  local E = els(doc, win)
  local K = M.EL[M.KIND[win] or win] -- xd20 (r27 menus): 0x40 / 0x41 read as 0x37 / 0x38
  if not (E and K) then return false end
  m = require("src.xd.Xd50Hud").view(me, m) -- xd50m: the level / EXP / max shown while the EXP bar counts up (Dolphin l49c)
  local v = M.variant(m)
  local row = me.xdBattle or (me.battle and me.battle.xdBattle)
  local strip = K.strip and not M.noStrip(row and row.kind) and (m.exp ~= nil or v == 1)
  part(f, doc, E[K.panel[1]].part, E[K.panel[1]], ox, oy, s)
  if v >= 1 and E[K.panel[2]] then part(f, doc, E[K.panel[2]].part, E[K.panel[2]], ox, oy, s) end
  if v == 2 and E[K.panel[3]] then part(f, doc, E[K.panel[3]].part, E[K.panel[3]], ox, oy, s) end
  if strip then
    local sid = K.strip[v == 0 and 1 or 2]
    part(f, doc, E[sid].part, E[sid], ox, oy, s)
    if v == 0 and m.exp then
      part(f, doc, 0x97, E[K.expFrame], ox, oy, s)
      local _, sp = genderOf(me, m)
      local okX, X = pcall(require, "src.colosseum.SummaryImport")
      if okX and X.expFor and (m.level or 100) < 100 then
        local g0 = sp and sp.g or 0
        local lo, hi = X.expFor(g0, m.level or 1), X.expFor(g0, (m.level or 1) + 1)
        local w = M.expFill(m.exp - lo, hi - lo, E[K.expFill].w)
        if w > 0 then part(f, doc, M.FILL.exp, E[K.expFill], ox, oy, s, w) end
        if m.xd50flash then require("src.xd.Xd50Hud").flash(m, E[K.expFill], ox, oy, s) end -- xd50m: the level tick's white flash
      end
    elseif v >= 1 then
      local r = m.heartMax and m.heartMax > 0 and (m.heart or m.heartMax) / m.heartMax or 1
      for k = 1, 5 do
        part(f, doc, 0x93, E[K.gauge[k]], ox, oy, s)
        local fe = E[K.gaugeFill[k]]
        local w = M.gaugeFill(r, k - 1, fe.w)
        if w > 0 then part(f, doc, M.FILL.gauge, fe, ox, oy, s, w) end
      end
    end
  end
  -- the HP bar
  part(f, doc, 0x96, E[K.hpFrame], ox, oy, s)
  local shown = m.shown or m.disp or m.hp or 0 -- xd40b12 (user report: the bar dropped before the move played): the rules run the whole turn at once, so m.hp is already the after-turn HP; m.disp is the HP the last "hp" event left (Battle19 / HitDrain1 drain it from the hit key), as Colosseum's box (Battle19.hpShown)
  if me.snag40 and m.caught and m.caughtHp then shown = m.caughtHp end -- xd40b: the snagged POKeMON's box keeps its HP through the snag (Dolphin sn9: a full bar, no FNT; Battle19 zeroes hp at the roll)
  local fp, fw = M.hpFill(shown, m.max, E[K.hpFill].w)
  if fp and fw > 0 then part(f, doc, fp, E[K.hpFill], ox, oy, s, fw) end
  -- the face
  face(me, m, E[K.face], ox, oy, s)
  -- the words
  local en = E[K.name]
  local nw = text(gu, M.FACE.name, tostring(m.name or ""), en.x, en.y + 1, ox, oy, s)
  local gm = genderOf(me, m)
  if gm then text(gu, M.FACE.name, gm == "m" and "\226\153\130" or "\226\153\128", en.x + nw + 4, en.y, ox, oy, s, nil, nil, M.GENDER_COL[gm]) end
  if not m.levelHidden then
    part(f, doc, 0x95, E[K.lv], ox, oy, s)
    local el = E[K.level]
    local X50 = require("src.xd.Xd50Hud") -- xd50m: a Shadow POKeMON's "Lv 43+" (0x800174E0: message 0x4443 right-aligned, the level left of it)
    local pw = X50.plus(m) and text(gu, M.FACE.level, X50.plusText(f), el.x, el.y + 1, ox, oy, s, "right", el.w) or 0
    text(gu, M.FACE.level, tostring(m.level or ""), el.x, el.y + 1, ox, oy, s, "right", el.w - pw * X50.PLUS_K)
  end
  local eh = E[K.hp]
  if M.KIND[win] ~= 0x38 or M.FOE_HP_NUMBERS then -- xd40b: the foe's box shows no HP numbers (Dolphin b224 / sn8 / l401a: element 0xF4 never drawn)
  text(gu, M.FACE.hp, tostring(math.floor(shown + 0.5)), eh.x, eh.y + 1, ox, oy, s, "right", M.HP_NUM_RIGHT)
  text(gu, M.FACE.hp, "/", eh.x + M.HP_SLASH_X, eh.y, ox, oy, s)
  text(gu, M.FACE.hp, tostring(m.max or 0), eh.x, eh.y + 1, ox, oy, s, "right", eh.w)
  end -- xd40b
  local sp = M.statusPart(m.status or ((m.hp or 1) <= 0 and shown <= 0 and "fnt" or nil)) -- xd40b: + shown (the snag's kept HP)
  if sp then part(f, doc, sp, E[K.status], ox, oy, s) end
  M.stats.boxes = M.stats.boxes + 1
  return true
end

function M.balls(me, doc, win, party, ox, oy, s)
  local E = els(doc, win)
  if not E then return false end
  for k, id in ipairs(M.BALL_EL[win]) do
    part(me.f, doc, M.BALL_PART[M.ballState(party[k])], E[id], ox, oy, s)
  end
  M.stats.balls = M.stats.balls + 1
  return true
end

function M.turn(me, doc, gu, n, ox, oy, s)
  local E = els(doc, M.TURN)
  if not E then return false end
  part(me.f, doc, 0x236, E[0x1], ox, oy, s)
  local e = E[0x2]
  n = math.max(1, n or 1)
  text(gu, M.FACE.turn, tostring(n), e.x + (n > 9 and 0 or M.TURN_NUM_DX), e.y, ox, oy, s)
  M.stats.turn = M.stats.turn + 1
  return true
end

-- the whole top of the battle screen; false (the caller's round-12 boxes) for doubles or without the tables
-- xd40b13 (battle 401 doubles, kit bfx12 f1): the rules run the whole turn first (BattleRules.checkEnd puts the next
-- member into side.active at once), so a fainted member's slot showed its replacement's box from the turn's first frame,
-- before the foe's move even played. The slot keeps the member whose actor is on the field until the "switch" event
-- plays (BattleApp builds the newcomer's actor there). M.SLOT13 = false: the old rule.
M.SLOT13 = true
function M.slotMon13(me, side, k, m)
  if M.SLOT13 == false or not (me and me.actors) then return m end
  me.slot13 = me.slot13 or { {}, {} }
  local mem = me.slot13[side]
  if not mem then return m end
  if m and me.actors[m] then mem[k] = m; return m end
  local old = mem[k]
  if old and old ~= m and me.actors[old] then M.stats.slot13 = (M.stats.slot13 or 0) + 1; return old end
  return m
end

function M.draw(me, ox, oy, s)
  if not M.ON then return false end
  if me.sim47 then return true end -- xd47m: the opening sim battle's first 1.5 s: no HUD (Dolphin open1 o1 f2130 .. 2190; Xd41Text.simOut47)
  local b = me.b
  if not (b and b.sides and #b.sides[1].active <= 2 and #b.sides[2].active <= 2) then return false end
  local W = require("src.xd.Xd21Win")
  local doc = me.f and W.doc(me.f.cache)
  if not doc then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
  local gu = okU and ui and require("src.xd.Xd24Msg").fontUi(ui)
  if not gu then return false end
  local doubles = #b.sides[1].active == 2 or #b.sides[2].active == 2 -- xd20 (r27 menus)
  local wins = doubles and { M.DOUBLES.mine, M.DOUBLES.foe } or { { M.MINE }, { M.FOE } }
  local snag40 = me.snag40 == true -- xd40b: the snag shows only the target's box (Dolphin sn9; Xd40Bfx.snagging)
  for side = 1, 2 do
    for k, win in ipairs(wins[side]) do
      local m = M.slotMon13(me, side, k, b.sides[side].active[k]) -- xd40b13
      local a = m and me.actors and me.actors[m]
      if m and not (a and a.hidden and not (snag40 and side == 2)) and not (snag40 and side == 1) and require("src.xd.Xd50Hud").only(me, side, m) and not (side == 2 and me.xdWild and require("src.xd.Xd43Wild").hudHide(me)) then M.box(me, doc, gu, win, m, ox, oy, s) end -- xd40b: + the snag rule (the target's box stays while its ball shakes) -- xd43s: no foe box in a wild battle's intro (Dolphin spb3)
      if m and side == 2 then pcall(function() local X48 = require("src.xd.Xd48Hud"); if X48.targetOf(me) == m then X48.outline(els(doc, win), M.EL[M.KIND[win] or win], ox, oy, s) end end) end -- xd48m: the targeted foe's box outlined red (Dolphin d395)
    end
  end
  if snag40 then love.graphics.setColor(1, 1, 1, 1); return true end -- xd40b: no ball rows / turn box during the snag
  if me.xd50chain then love.graphics.setColor(1, 1, 1, 1); return true end -- xd50m: nor while EXP / levels / moves run (Dolphin l49c .. g)
  if me.xdWild and require("src.xd.Xd43Wild").hudHide(me) then love.graphics.setColor(1, 1, 1, 1); return true end -- xd43s: a wild battle's intro shows no ball rows (Dolphin spb3)
  local bw48 = doubles and require("src.xd.Xd48Hud").ballWins(M.DOUBLES.balls) or M.DOUBLES.balls -- xd48m: Dolphin d395's rows above the first boxes (0x42 / 0x44)
  M.balls(me, doc, doubles and bw48[1] or M.BALLS_MINE, b.sides[1].party or {}, ox, oy, s)
  M.balls(me, doc, doubles and bw48[2] or M.BALLS_FOE, b.sides[2].party or {}, ox, oy, s)
  local row48 = me.xdBattle or (me.battle and me.battle.xdBattle)
  if require("src.xd.Xd48Hud").turnShown(row48 and row48.kind) then M.turn(me, doc, gu, b.turn, ox, oy, s) end -- xd48m: no turn box in the story's battles (Dolphin 224 / 395)
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
