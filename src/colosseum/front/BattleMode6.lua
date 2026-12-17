-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE, FRONT ROUND 6 (BattleMode5 calls in here): the team page as
-- the game draws it, the rules check, the challenge's rounds / continues and
-- the battle music. FORMATS "Front end round 6".
--
-- FROM THE GAME'S CODE:
--   * the team pages 0xB1 / 0xCC are page STATES; what they show is window
--     0xDA (the team) + window 0xD6 (YES / NO), run with the team, its origin
--     kind, the rule row (0xB1 only) and no question; 0xD6 is moved up 42 px
--     (its fourth argument, 0x8005AFC8 / 0x8005B1A8);
--   * 0xDA's element callback 0x8006CCC0 by element: 0xF2C + s the face
--     (0x8010B718 = the HUD's poke_face picture), 0xF44 + s the name (EGG /
--     BAD EGG for those; the gender sign 92 px right of the name's start),
--     0xF4A + s "Lv" + the level (message 0x41FA) drawn RED (top byte of the
--     colour 0xFF, the rest 0) when the member breaks a level rule; 0xFCB
--     "Name:", 0xFCA the team's name, 0xFC9 the origin (0x3D8D COLOSSEUM, 0x3D8F
--     GBA by the team's kind);
--   * 0xDA's window callback 0x8006DC28 per slot s (rows 0x8026858C: frame /
--     face box / mark elements): the frame takes sprite 0x375 when the member
--     is not legal data, 0x25B when it breaks any rule; the face box 0x274,
--     0x25C (breaks a rule) or 0x341 (a Shadow POKeMON); the mark element (a
--     red check) shows ONLY on a member that breaks a rule;
--   * 0xD6's callback 0x8006DAE4: the YES / NO labels from its first two
--     arguments (0x3D47 / 0x3D49), the question (third) on 0xE8A (20 px higher
--     when taller than 50 px) with the A-button picture 0xE87 only when there
--     is one;
--   * the check (0x80076054, front/Rules6) runs when YES is chosen on 0xB1
--     (not on BATTLE NOW's 0xCC): a failing check shows its message and the
--     page closes; the rule row is cfg + 8 (0xAE / Mt. Battle set 2, BATTLE
--     NOW 0);
--   * a challenge starts at round 0 with FIVE continues (0x8005B5C8); after a
--     battle (0x80063060): won - a colosseum's round 7 (the final) or Mt.
--     Battle's 100th makes the run end (colosseum: the champion flag
--     0x800637B0); otherwise a win where no member fainted ("perfect",
--     0x80062284) adds a continue (message 0x3C10), then "CONTINUE BATTLE?"
--     (0x30DD) - YES = the next round (0x8025DB80), NO = suspend (back to
--     the mode page); lost - no continues left ends the run, else "Would you
--     like to continue? / No. of continues left" (0x3C13) - YES uses one
--     (0x8025DAF4) and fights the round again, NO asks 0x44DF (quit = the
--     challenge is lost);
--   * the battle music (0x80069C0C -> 0x8020DF00, the battle row's music
--     override read by 0x8020DD80): colosseum rounds 0..6 row 0x1F, the final
--     0x20 (colosseums 0 / 1 / 2 / 4) or 0x21 (3 / 5); Mt. Battle by the
--     round: < 30 0x1A, < 60 0x17, < 99 0x18, else 0x3D5; BATTLE NOW the three
--     rows NOW_MUSIC in turn (a counter, r13 - 0x6248).
-- RECONSTRUCTED: the suspended run lives in colosseum_bm5.lua (the game's
-- Memory Card copy of the battle data); every member is healed between rounds.

local M = {}

M.WIN_TEAM, M.WIN_YESNO = 0xDA, 0xD6
M.YESNO_DY = -42
M.EL = { FACE = 0xF2C, NAME = 0xF44, LEVEL = 0xF4A, ORIGIN = 0xFC9, TEAMNAME = 0xFCA, NAMELBL = 0xFCB,
  FRAME = 3878, BOX = 3890, ITEM = 3896, MARK = 3902, Q1 = 0xE8A, Q2 = 0xE8B, YES = 0xE8C, NO = 0xE8D, ABTN = 0xE87 }
M.SPR = { ILLEGAL = 0x375, BREAKS = 0x25B, BOX = 0x274, BOX_BREAKS = 0x25C, BOX_SHADOW = 0x341 }
M.TEXT = { LV = 0x41FA, NAME = 0x3D8B, ORIGIN = { [0] = 0x3D8D, [1] = 0x3D8F, [2] = 0x3D8F }, EGG = 0x56B, BAD_EGG = 0x56C,
  YES = 0x3D47, NO = 0x3D49, PERFECT = 0x3C10, CONTINUE_BATTLE = 0x30DD, CONTINUE_LEFT = 0x3C13, QUIT_SURE = 0x44DF }
M.GENDER_DX = 0x5C
M.RULE_ROW = { colosseum = 2, mt = 2, now = 0 }
M.CONTINUES = 5
M.FINAL_ROUND = 7
M.MUSIC = { ROUND = 0x1F, FINAL = 0x20, FINAL_ORRE = 0x21, MT = { { 30, 0x1A }, { 60, 0x17 }, { 99, 0x18 } }, MT_LAST = 0x3D5 }
M.stats = { teamPages = 0, checks = 0, failed = 0, music = 0, lastMusic = nil, perfect = 0, continuesUsed = 0 }

local RED, WHITE = { 1, 0, 0, 1 }, { 1, 1, 1, 1 }

function M.doc(bm)
  local F1 = bm and bm.fe and require("src.colosseum.front.Front1Import").load(bm.fe.cache)
  return F1 and F1.battleMode6 or nil
end

-- a message with its variables: "\1" + slot byte = the value (the game's 0x80132A38 slots)
function M.textv(fe, id, vars)
  if not fe.sysText then fe:text(id) end
  local s = fe.sysText and fe.sysText[id]
  if type(s) ~= "string" then return fe:text(id) end
  s = s:gsub("\1(.)", function(c) local v = vars and vars[c:byte()]; if v ~= nil then return tostring(v) end end)
  return (s:gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", ""))
end

-- ---- the music (0x80069C0C) ---------------------------------------------------------------------
function M.musicFor(cfg, doc, counter)
  if cfg.mode == 0 then
    if (cfg.round or 0) < M.FINAL_ROUND then return M.MUSIC.ROUND end
    local c = cfg.colo or 0
    if c == 0 or c == 1 or c == 2 or c == 4 then return M.MUSIC.FINAL end
    return M.MUSIC.FINAL_ORRE
  elseif cfg.mode == 1 then
    local r = cfg.round or 0
    for _, row in ipairs(M.MUSIC.MT) do if r < row[1] then return row[2] end end
    return M.MUSIC.MT_LAST
  end
  local list = doc and doc.nowMusic
  if not (list and list[0]) then return nil end
  return list[(counter or 0) % 3]
end

function M.playMusic(bm)
  local doc = M.doc(bm)
  M.counter = M.counter or 0
  local id = M.musicFor(bm.cfg, doc, M.counter)
  if bm.cfg.mode ~= 0 and bm.cfg.mode ~= 1 then M.counter = M.counter + 1 end
  if id then
    bm.fe:music(id)
    M.stats.music = M.stats.music + 1
    M.stats.lastMusic = id
  end
  return id
end

-- ---- the rules ----------------------------------------------------------------------------------
function M.ruleRow(bm)
  local doc = M.doc(bm)
  local k = bm.cfg.mode == 3 and M.RULE_ROW.now or M.RULE_ROW.colosseum
  return doc and doc.rules and doc.rules[k] or nil, doc
end

function M.moveCount(bm)
  local ok, n = pcall(function()
    local d = require("src.colosseum.battle.BattleApp").data(bm.f)
    local mv = d and d.battle and d.battle.moves
    if type(mv) ~= "table" then return nil end
    local c = 0
    for k in pairs(mv) do if type(k) == "number" and k > c then c = k end end
    return c > 0 and c + 1 or nil
  end)
  return ok and n or nil
end

-- nil = the team may enter; else the message text
function M.check(bm, team)
  local r, doc = M.ruleRow(bm)
  if not doc then return nil end
  M.stats.checks = M.stats.checks + 1
  local id, tag, slot = require("src.colosseum.front.Rules6").check(team, r, doc, { moveCount = M.moveCount(bm) })
  if id then
    M.stats.failed = M.stats.failed + 1
    M.stats.lastFail = tag
    return bm:text(id), tag, slot
  end
  return nil
end

-- ---- the team page: windows 0xDA + 0xD6 ---------------------------------------------------------
local function memberName(bm, m, d)
  if m.egg then return bm:text(M.TEXT.EGG) ~= "" and bm:text(M.TEXT.EGG) or "EGG" end
  local nm = m.name
  if not nm and d and d.party and d.party.species and d.party.species[m.species] then
    nm = (d.common[d.party.species[m.species].n] or ""):gsub("[%z\1-\31]", "")
  end
  return nm or ("#" .. tostring(m.species))
end

-- text condensed to an element's width (the port's font is wider than the game's)
local function fit(ui, font, text, x, y, w, h, color)
  local tw = ui:textWidth(font, text)
  local sc = (tw > w and tw > 0) and w / tw or 1
  local th = ui:lineHeight(font)
  local g = love.graphics
  g.push(); g.translate(x, y + math.floor((h - th) / 2)); g.scale(sc, 1)
  ui:text(font, text, 0, 0, { color = color or WHITE })
  g.pop()
end

-- team = the members; header = { name = the team's name, kind = 0 colosseum / 1-2 GBA }; rules = row or nil;
-- sel = the YES / NO cursor (1 / 2) or nil
function M.drawTeamPage(bm, team, header, rules, sel, noYesNo)
  local W, ui = bm.W, bm.ui
  M.stats.teamPages = M.stats.teamPages + 1
  local doc = M.doc(bm)
  local R = require("src.colosseum.front.Rules6")
  local K = require("src.colosseum.field.FieldSkin")
  local d = bm.f and require("src.colosseum.battle.BattleApp").data(bm.f)
  local mc = M.moveCount(bm)
  team = team or {}
  -- the window callback's per-slot state (0x8006DC28)
  local skip, els = {}, {}
  for s = 0, 5 do
    local m = team[s + 1]
    if not m then
      skip[M.EL.MARK + s] = true; skip[M.EL.ITEM + s] = true
    else
      local illegal = not R.monCheck(m, 0, { moveCount = mc })
      local issue = illegal
      if not issue then for k = 1, 5 do if not R.monCheck(m, k, { moveCount = mc }) then issue = true end end end
      if not issue and rules then
        for c = 0, 2 do if not R.memberCheck(m, c, rules, doc and doc.items) then issue = true end end
      end
      if not issue then skip[M.EL.MARK + s] = true end
      if not (m.item and m.item ~= 0) then skip[M.EL.ITEM + s] = true end -- RECONSTRUCTED: the item picture only on a holder
      local fe = W.doc.elements[M.EL.FRAME + s]
      if fe and (illegal or issue) then els[M.EL.FRAME + s] = { sprite = illegal and M.SPR.ILLEGAL or M.SPR.BREAKS, x = fe.x, y = fe.y, r = 255, g = 255, b = 255, a = 255 } end
      local be = W.doc.elements[M.EL.BOX + s]
      if be then
        local spr = R.isShadow(m) and M.SPR.BOX_SHADOW or (issue and M.SPR.BOX_BREAKS or M.SPR.BOX)
        els[M.EL.BOX + s] = { sprite = spr, x = be.x, y = be.y, r = 255, g = 255, b = 255, a = 255 }
      end
    end
  end
  W:drawWindow(ui, M.WIN_TEAM, { skip = skip, els = els })
  -- the element callback's texts / faces (0x8006CCC0)
  local g = love.graphics
  local E = W.doc.elements
  local lbl = E[M.EL.NAMELBL]
  if lbl then fit(ui, K.F_MENU, bm:text(M.TEXT.NAME), lbl.x, lbl.y, 72, lbl.h) end
  local tn = E[M.EL.TEAMNAME]
  if tn and header and header.name then fit(ui, K.F_MENU, header.name, tn.x, tn.y, (E[M.EL.ORIGIN] and E[M.EL.ORIGIN].x or tn.x + 140) - tn.x - 8, tn.h) end
  local og = E[M.EL.ORIGIN]
  local okind = header and header.kind or 0
  if og and M.TEXT.ORIGIN[okind] then fit(ui, K.F_MENU, bm:text(M.TEXT.ORIGIN[okind]), og.x, og.y, 575 - og.x, og.h) end
  local P4 = require("src.colosseum.front.Party4")
  for s = 0, 5 do
    local m = team[s + 1]
    if m then
      local fe = E[M.EL.FACE + s]
      if fe and not m.egg then
        local okF, img = pcall(function() return require("src.colosseum.battle.Battle19").faceImage({ f = bm.f }, m) end)
        if okF and img then
          g.setColor(1, 1, 1, 1)
          local q = ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight()))
          g.draw(img, q, fe.x, fe.y, 0, fe.w / 42, fe.h / 42)
        end
      end
      local ne = E[M.EL.NAME + s]
      if ne then
        local name = memberName(bm, m, d)
        local gi = (not m.egg) and (m.gender == 0 or m.gender == "m" or m.gender == "M") and 0
          or ((not m.egg) and (m.gender == 1 or m.gender == "f" or m.gender == "F") and 1 or nil)
        local sign = gi and (require("src.colosseum.front.Gender50").sign(W, gi, ui, K.F_MENU)) or nil -- r50: the sign message's colour code (was "??")
        fit(ui, K.F_MENU, name, ne.x, ne.y, sign and M.GENDER_DX - 2 or ne.w, ne.h)
        if sign then ui:text(K.F_MENU, sign, ne.x + M.GENDER_DX, ne.y + math.floor((ne.h - ui:lineHeight(K.F_MENU)) / 2), { color = gi == 0 and { 0.45, 0.7, 1, 1 } or { 1, 0.5, 0.55, 1 } }) end
      end
      local le = E[M.EL.LEVEL + s]
      if le and not m.egg then
        local red = rules and R.memberBreaks(m, rules, doc and doc.items)
        fit(ui, K.F_MENU, M.textv(bm.fe, M.TEXT.LV, { [0x2F] = m.level or 1 }), le.x, le.y, le.w, le.h, red and RED or WHITE)
      end
    end
  end
  -- window 0xD6 (moved up 42 px): YES / NO, no question on the team pages; not open while the check's message is up
  if noYesNo then return end
  g.push(); g.translate(0, M.YESNO_DY)
  W:drawWindow(ui, M.WIN_YESNO, { skip = { [M.EL.ABTN] = true } })
  local ye, no = E[M.EL.YES], E[M.EL.NO]
  if ye then fit(ui, K.F_MENU, bm:text(M.TEXT.YES), ye.x, ye.y, ye.w, ye.h) end
  if no then fit(ui, K.F_MENU, bm:text(M.TEXT.NO), no.x, no.y, no.w, no.h) end
  if sel then bm:drawHand(M.WIN_YESNO, sel) end
  g.pop()
end

-- ---- window 0xBC's box (element 2285's callback 0x8006C5D8) ------------------------------------------
-- the same gradient quad as the window system's box (0x80105634: colours r2 - 0x68B0 / r2 - 0x68AC, kept by
-- BattleMode5Import as boxFill), then white lines every 4 px across it, alpha 0x38 x the element's / 255
M.SCAN_STEP, M.SCAN_ALPHA = 4, 0x38
function M.drawScanBox(bm, elId)
  local e = bm.W.doc.elements[elId]
  local fill = bm.doc and bm.doc.boxFill
  if not (e and fill) then return false end
  local a = (e.a or 255) / 255
  require("src.colosseum.front.FrontEnd").gradientBox(e.x, e.y, e.w, e.h, fill[1], fill[2], a)
  local g = love.graphics
  g.setColor(1, 1, 1, M.SCAN_ALPHA / 255 * a)
  g.setLineWidth(1)
  for y = 0, e.h - 1, M.SCAN_STEP do g.line(e.x, e.y + y + 0.5, e.x + e.w, e.y + y + 0.5) end
  g.setColor(1, 1, 1, 1)
  return true
end

-- ---- window 0xEC: the CONTINUE BATTLE choice (front round 7) ------------------------------------------
-- 0x80063060 runs window 0xEC (flags 8) and moves it to the sdata point r13 - 0x7F00 / - 0x7EFE (60, 158: the
-- same point the port's YES / NO used); element 4387's callback 0x800638F4 -> 0x80063AD4 draws the same box as
-- 0x8006C5D8 (the gradient r2 - 0x76D8 / - 0x76D4 = the window box's colours, white lines every 4 px, alpha
-- r2 - 0x76CC = 56); the frame is the window's sprite elements; the two choices carry their message ids and the
-- chosen one shows its second sprite (the bar, 0x80104CA0).
M.WIN_CONTINUE, M.CONTINUE_AT, M.CONTINUE_BOX = 0xEC, { 60, 158 }, 4387
function M.drawContinue(bm, sel)
  local W, ui = bm.W, bm.ui
  local w = W and W:window(M.WIN_CONTINUE)
  if not (w and ui) then return false end
  local g = love.graphics
  local GW = require("src.colosseum.field.GameWindows")
  local obj = GW.newObj(w.x, w.y)
  obj.x, obj.y = M.CONTINUE_AT[1], M.CONTINUE_AT[2]
  g.push(); g.translate(obj.x - w.x, obj.y - w.y)
  pcall(M.drawScanBox, bm, M.CONTINUE_BOX)
  g.pop()
  local ch = W:choices(M.WIN_CONTINUE)
  local skip = { [M.CONTINUE_BOX] = true }
  W:drawWindow(ui, M.WIN_CONTINUE, { win = obj, skip = skip, label = function(el, k)
    if el.e.m and el.e.m > 0 then return bm:text(el.e.m), k == sel and { 1, 0.86, 0.35, 1 } or { 1, 1, 1, 1 }, 1 end
  end })
  local c = ch[sel]
  local cx, cy, cw, chh = require("src.colosseum.front.WinAnim7").cursorRect(W, c and c.e)
  if cx then
    local tex, sp = W:sprite(c.e.s2)
    local bx, by = require("src.colosseum.front.WinAnim7").cursor(W, M.WIN_CONTINUE, c.i)
    if tex and sp then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, obj.x + cx + bx, obj.y + cy + by, cw, chh) end
  end
  M.stats.continueWin = (M.stats.continueWin or 0) + 1
  return true
end

-- ---- the challenge after a battle (0x80063060) ------------------------------------------------
-- a win where no member fainted
function M.perfect(b)
  local ok, v = pcall(function()
    for _, m in ipairs(b.b.sides[1].party) do if (m.hp or 0) <= 0 then return false end end
    return true
  end)
  return ok and v or false
end

return M
