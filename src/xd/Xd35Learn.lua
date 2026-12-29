-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 35 (-- xd35): THE NEW MOVE AFTER AN EVOLUTION, XD's own (USER BUG: "would you like to learn move 173",
-- Colosseum's YES / NO; XD-STORY's hang at story 900: the chain fell back on Colosseum's message ids and stalled).
-- Xd25Evo ran Colosseum's Evo30.forgetChain inside withXd(): only its FIRST line saw XD's ids (the swap ends when the call
-- returns, the later lines ran from callbacks with Colosseum's 16963.. "not in this room's text"), and its move names came
-- from Colosseum's battle data ("173"). This chain is XD's from end to end. No game data here.
--   * the lines (start.dol's message table, xd_r13): 50026 "\x32 wants to learn the move \x39 ... Should a move be deleted
--     and replaced with \x39?" + YES / NO; NO -> 50027 "Stop trying to teach \x39?" + YES / NO (YES -> 50028 "did not learn",
--     NO -> back to 50026); YES -> the move to forget (the four + the new one; B / the new one = the stop question);
--     a pick -> 50029 "1, 2 and... Poof! \x32 forgot how to use \x39. And..." -> 50030 "\x32 learned \x39!";
--   * \x32 = the member's name, \x39 = a move's name (XD's move table: Xd10Field.moveName), \x5D / \x5E (the fanfare / its
--     wait in 50029) print nothing;
--   * the YES / NO = XD's window 0x35 (src/xd/Xd35Choice draws every XD field YES / NO with it); the picker = XD's move
--     list (Xd35Learn.drawPick: window frame + rows drawn from XD's own UI pieces; the game's move-replace screen itself
--     is the next step - see docs/xd/PLAN.md round 35).

local M = {}
M.MSG = { WANTS = 50026, STOP_TRY = 50027, NOT_LEARN = 50028, FORGOT = 50029, LEARNED = 50030 }
M.CODE = { NAME = 0x32, MOVE = 0x39 }
M.stats = { chains = 0, asked = 0, forgot = 0, notLearned = 0, picks = 0 }

function M.moveName(f, id)
  local ok, n = pcall(require("src.xd.Xd10Field").moveName, f, id)
  if ok and type(n) == "string" and n ~= "" then return n end
  return "#" .. tostring(id)
end

-- (pure) the codes a line gets
function M.codes(name, mvName)
  return { [M.CODE.NAME] = name, [M.CODE.MOVE] = mvName, [0x5D] = "", [0x5E] = "" }
end

local function say(ev, id, codes, cb)
  ev.msgCodes = codes
  if not ev:openText(id, nil, cb) then cb() end
end

-- the waiting moves one after another, then done() (always: every branch ends in done)
function M.chain(f, m, list, done)
  M.stats.chains = M.stats.chains + 1
  local k = 0
  if list and #list > 0 then f.learn38 = { m = m } end -- xd38m: the party screen behind the lines (Xd38Summary.drawLearnBack)
  local function nextMove()
    k = k + 1
    local mv = list and list[k]
    if not mv then f.learn38 = nil; done(); return end
    M.one(f, m, mv, nextMove)
  end
  nextMove()
end

function M.one(f, m, move, done)
  local ev = f.events
  local name = m.name or "?"
  local mvName = M.moveName(f, move)
  local ask
  local function giveUp()
    say(ev, M.MSG.STOP_TRY, M.codes(name, mvName), function()
      ev:openChoice(function(pick)
        if pick == 0 then
          M.stats.notLearned = M.stats.notLearned + 1
          say(ev, M.MSG.NOT_LEARN, M.codes(name, mvName), done)
        else ask() end
      end)
    end)
  end
  ask = function()
    M.stats.asked = M.stats.asked + 1
    say(ev, M.MSG.WANTS, M.codes(name, mvName), function()
      ev:openChoice(function(pick)
        if pick ~= 0 then giveUp(); return end
        M.pick(f, m, move, function(slot)
          if not slot then giveUp(); return end
          local old = m.moves[slot]
          m.moves[slot] = move
          if m.pp then m.pp[slot] = nil end
          M.stats.forgot = M.stats.forgot + 1
          say(ev, M.MSG.FORGOT, M.codes(name, M.moveName(f, old)), function()
            say(ev, M.MSG.LEARNED, M.codes(name, mvName), done)
          end)
        end)
      end)
    end)
  end
  ask()
end

-- the move picker: the four moves + the new one (A on the new one / B = no move forgotten); Evo30.hookField routes
-- the keys / the draw of f.evo30Pick here when it is XD's (p.xd35)
function M.pick(f, m, move, cb)
  M.stats.picks = M.stats.picks + 1
  f.evo30Pick = { m = m, move = move, sel = 1, cb = cb, xd35 = true, t0 = love and love.timer and love.timer.getTime() or 0 }
end

function M.pickKey(f, key)
  local p = f.evo30Pick
  if not p then return false end
  if p.del14 then return require("src.xd.XdCut14").pickKey14(f, p, key) end -- xdcut14: the MOVE DELETER's mode 0x11 (four rows, A = the slot)
  local n = #(p.m.moves or {}) + 1
  local function sound(id) pcall(function() require("src.xd.Xd20Menu").play(f, id) end) end
  if key == "up" or key == "w" then p.sel = (p.sel - 2) % n + 1; sound(M.SND.MOVE)
  elseif key == "down" or key == "s" then p.sel = p.sel % n + 1; sound(M.SND.MOVE)
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then
    f.evo30Pick = nil; sound(M.SND.OK)
    p.cb(p.sel < n and p.sel or nil)
  elseif key == "escape" or key == "backspace" or key == "x" then
    f.evo30Pick = nil; sound(M.SND.BACK)
    p.cb(nil)
  end
  return true
end
-- the menu sounds XD's lists use (Xd20Menu: cursor 0x10 / accept 0x11 / back 0x12 - the ones its windows play)
M.SND = { MOVE = 0x10, OK = 0x11, BACK = 0x12 }

-- THE MOVE-REPLACE SCREEN. Dolphin (kit xd/evodol1 frames/l4, a Lv-31 URSARING learning REST): the game reuses the
-- SUMMARY's MOVES page (the red striped ground, the "POKeMON MOVES" title picture, 1 2 3 4 with 3 lit, the live model in
-- its window, Lv / name / gender / ball) with: A SET / B CANCEL, FIVE move rows (the four + the new one, its NEW tag),
-- the selected row outlined, a DESCRIPTION box (POWER / ACCURACY + the move's text) and the type chart of the selected
-- move (o 1x, x 0x, triangle 0.5x, double circle 2x). Drawn here through Xd11Summary.draw (page 3, u.learn35: one
-- tagged line there hands the right side to M.movesPage). The rows' places are measured on the Dolphin frames
-- (RECONSTRUCTED: the screen's code is not read); the texts are the disc's (POWER 51022, ACCURACY 51023, SET pocket_menu
-- 15419, the description = start.dol's message 10500 + the move id: 10533 TACKLE, 10656 REST - the rule observed on
-- the table, the move row's own description field is not imported).
M.DESC_BASE = 10500
M.ROWS = { x = 327, w = 313, y0 = 91, pitch = 44, h = 41 }
-- xd38m: the chart's type names are the summary texture's own (part 0x359, Xd38Summary): no hand mapping of names
M.CHART = { left = { 0, 1, 3, 4, 2, 6, 5, 7, 8 }, right = { 10, 11, 13, 12, 15, 14, 16, 17 } }
function M.symbol(e)
  if e == nil then return "o" end
  if e <= 0 then return "x" elseif e < 1 then return "tri" elseif e > 1 then return "dbl" end
  return "o"
end
-- (pure) the effectiveness of a move type against a type (XdBattle's xd.types[t].eff[t2])
function M.effOf(types, mt, t)
  local r = types and types[mt]
  local v = r and r.eff and r.eff[t]
  return v or 1
end

function M.drawPick(f, L)
  local p = f.evo30Pick
  if not (p and p.xd35) then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, f)
  if not (okU and ui and ui.g) then return false end
  p.bag = p.bag or { f = f, ui = { kind = "summary", page = 3, party20 = { p.m }, mon = 1, learn35 = p }, party = function() return { p.m } end }
  p.bag.ui.learn35 = p
  if p.del14 then require("src.xd.XdCut14").pickUi14(p) end -- xdcut14: mode 0x11 = the normal four-row MOVES page with the cursor (info layout), A SET
  local ok, err = pcall(require("src.xd.Xd11Summary").draw, ui, p.bag, L) -- screen space, as Xd7Ui.drawBag calls it
  if not ok then M.err = err end
  return ok
end

-- (Xd11Summary page 3, learn mode) the right side: five rows, the description, the chart
function M.movesPage(ui, bag, u, X, Y, s, say, sayR)
  local f = ui.f
  local p = u.learn35
  local g = love.graphics
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local moves = okD and d and d.battle and d.battle.moves
  local R = M.ROWS
  local ids = {}
  for i, mv in ipairs(p.m.moves or {}) do ids[i] = mv end
  ids[#ids + 1] = p.move
  local new = #ids
  for i, id in ipairs(ids) do
    local y = R.y0 + (i - 1) * R.pitch
    g.setColor(0.1, 0.1, 0.1, 0.92); g.rectangle("fill", X(R.x), Y(y), R.w * s, R.h * s, 6 * s, 6 * s)
    if i == p.sel then
      g.setColor(0.85, 0.1, 0.1, 1); g.setLineWidth(2.5 * s)
      g.rectangle("line", X(R.x), Y(y), R.w * s, R.h * s, 6 * s, 6 * s); g.setLineWidth(1)
    end
    local mv = moves and moves[id]
    if mv and mv.type then pcall(require("src.xd.Xd11Summary").typeTag, ui, mv.type, X(R.x + 8), Y(y + 5), 66 * s, 16 * s) end
    say(M.moveName(f, id), R.x + 86, y + 2, 0.75)
    local mx = mv and (mv.pp or mv.p)
    local cur = (i < new and p.m.pp and p.m.pp[i]) or mx
    if mx then sayR(("%d/ %d"):format(cur or mx, mx), R.x + R.w - 14, y + 20, 0.72) end
    if i == new then
      g.setColor(0.1, 0.1, 0.1, 1); g.rectangle("fill", X(R.x + 8), Y(y + 24), 46 * s, 15 * s, 4 * s, 4 * s)
      say("NEW", R.x + 13, y + 23, 0.6, { 1, 0.85, 0.1, 1 })
    end
  end
  -- the description box of the selected move
  local sel = ids[p.sel]
  local mv = sel and moves and moves[sel]
  local X20 = require("src.xd.Xd20Menu")
  g.setColor(0.08, 0.08, 0.08, 0.95); g.rectangle("fill", X(0), Y(328), 352 * s, 108 * s, 10 * s, 10 * s)
  g.setColor(0.18, 0.18, 0.18, 1); g.rectangle("fill", X(14), Y(318), 150 * s, 20 * s, 8 * s, 8 * s)
  say("DESCRIPTION", 26, 318, 0.62)
  say(X20.flat(X20.sys(f, 51022) or "POWER"), 36, 352, 0.75, { 1, 0.65, 0.1, 1 })
  sayR((mv and mv.power and mv.power > 1) and mv.power or "---", 165, 352, 0.75)
  say(X20.flat(X20.sys(f, 51023) or "ACCURACY"), 186, 352, 0.75, { 1, 0.65, 0.1, 1 })
  sayR((mv and mv.acc and mv.acc > 0) and mv.acc or "---", 330, 352, 0.75)
  local desc = sel and X20.sys(f, M.DESC_BASE + sel)
  if desc then
    local y = 384
    for line in (desc:gsub("\1\0", "\n"):gsub("[%z\1-\9\11-\31]", "") .. "\n"):gmatch("([^\n]*)\n") do say(line, 28, y, 0.8); y = y + 24 end
  end
  -- the type chart of the selected move
  g.setColor(0.08, 0.08, 0.08, 0.95); g.rectangle("fill", X(370), Y(316), 207 * s, 124 * s, 8 * s, 8 * s)
  local types = okD and d and d.xd and d.xd.types
  local tnames = okD and d and d.b18 and d.b18.types
  local function tname(t)
    local tr = tnames and (tnames[t] or tnames[t + 1])
    local nm = tr and tr.name and d.common and d.common[tr.name]
    return nm and (nm:gsub("[%z\1-\31]", "")) or ""
  end
  local function sym(kind, cx, cy)
    g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.3 * s)
    local r = 4.5 * s
    if kind == "o" then g.circle("line", cx, cy, r)
    elseif kind == "dbl" then g.circle("line", cx, cy, r); g.circle("line", cx, cy, r * 0.5)
    elseif kind == "tri" then g.polygon("line", cx, cy - r, cx - r, cy + r * 0.8, cx + r, cy + r * 0.8)
    else g.line(cx - r, cy - r, cx + r, cy + r); g.line(cx - r, cy + r, cx + r, cy - r) end
    g.setLineWidth(1)
  end
  for col, list in ipairs({ M.CHART.left, M.CHART.right }) do
    local x0 = col == 1 and 376 or 480
    for k, t in ipairs(list) do
      local y = 320 + (k - 1) * 13
      say(tname(t):upper(), x0, y, 0.5)
      if mv and mv.type then sym(M.symbol(M.effOf(types, mv.type, t)), X(x0 + 84), Y(y + 7)) end
    end
  end
  g.setColor(1, 1, 1, 1)
end

return M
