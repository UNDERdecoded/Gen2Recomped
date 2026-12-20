-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE LEFTOVERS (front round 9), for front/BattleMode5: the Check rules
-- page, the CONTINUE page's suspended run (window 0xC8), POKe COUPONS (earned,
-- carried to the story save, the COUPON EXCHANGE). FORMATS "Front end round 9".
--
-- FROM THE GAME'S CODE (start.dol, USA):
--   * CHECK RULES: the colosseum list 0xAE's row 6 (0x8005A4D8: rule row 2,
--     mode 0) opens page 0xC0 (0x8005B9F8: a copy of the rule row, window 0xC0
--     with it as argument 0). 0x80077BD0 = rule rows 0..2 are fixed: READ
--     ONLY - the row bars 0xEE8-0xEEF hidden, A or B goes to the exit row
--     0x9D2 and leaves. Callback 0x8006F720: the labels / value words from the
--     (element, message) rows (BattleMode9Import ruleLabels); in COLOSSEUM
--     mode the level rows read 0x4238 and the digit wheels (0xD8D.., 0xE29..)
--     and 0xD9C / 0xD9A / 0x9D4 are empty; a value's frame (sprite 660) is
--     shown on the chosen value: 0xD80 / 0x9EB same species (+0x0C), 0x9EC /
--     0x9ED / 0x9EE hold items (+0x08 = 0 / 1 / 2), 0x9EF / 0x9F0 same items
--     (+0x0D), 0x9F1 / 0x9F2 sleep (+0x0E), 0x9F3 / 0x9F4 freeze (+0x0F),
--     0x9F5 / 0x8A2 SKILL SWAP (+0x10); "Unlimited" (0x9D4) only when the sum
--     cap >= 6 x the highest level; 0xFB0 (A: the item list) never read only.
--   * CONTINUE (page 0xAD, 0x80059F20): with a suspended run, window 0xC8 (the
--     team: callback 0x8006DC28 / elements 0x8006CCC0 - faces 0xE5C+s, names
--     0xE74+s, levels 0xE7A+s, "Name:" 0xE85, the team's name 0xE84, its origin
--     0xE83, the colosseum 0xE80 (by index: 0x3D91 / 0x3D93 / 0x3D94 / 0x3D95 /
--     0x3D9B / 0x3D9C / 0x3DAF), the style after it 0xE81 (0x3D9D / 0x3D9E),
--     the round line 0x12BC: mode 0 round < 6 0x3D9F (round + 1), 6 0x3DA0, 7
--     0x3DA1, mode 1 0x3DA2 (round), then 0x3DA4 (continues) at the text's
--     width + 0x24) and window 0xD6 asking 0x3D89 with CONTINUE 0x3DB0 / DON'T
--     RESUME 0x3DB1; CONTINUE resumes the run.
--   * COUPONS a win earns (0x8025D164): base x factor ^ n x (Mt. Battle: the
--     table by (round + 1) / 10, at most 10; else the colosseum's, at most 6),
--     truncated. After a battle (0x80063060): a colosseum's final round SETS
--     the run's coupons (save +0x59A4, 0x8006ADB4), every Mt. Battle win ADDS;
--     the run's end shows 0x3C11 (the coupons, sound 0x3CC); page 0x105
--     (0x8005C740) clears them and asks 0x3C03 (save them to the story save:
--     0x801293FC adds to +0xA88 and, when positive, the total +0xA8C); NO asks
--     0x3D54 (lose them?) - NO asks again. A Mt. Battle run lost with no
--     continues goes to page 0x105 too.
--   * POKe COUPON EXCHANGE (page 0xB9, 0x8005C620): choice 0 needs the story
--     save (0x44EA / 0x44DB) and runs mart 11 (0x8002D91C(0xB)) - its flow
--     byte (2) makes it the coupon exchange: menu window 0x83 (EXCHANGE / PRIZE
--     LIST / INFO / EXIT), the list window 0x60 with the coupon count (save
--     field 0xD) and the coupon rank picture (0x8002AB40, by the total 0xE);
--     choice 1 is the GBA exchange (mart 12, coupons from the Game Pak).
-- RECONSTRUCTED (not read / not portable):
--   * the coupon factor's member list (r13 - 0x7974 is set at run time by a
--     module not found): n = 0, no reduction;
--   * the exchange's own lines (the marts' message rows, r13 - 0x79E4, are not
--     found on the disc): port lines; one item per exchange with a YES / NO;
--     the rank picture by the coupons held (the port's story save keeps no total);
--   * the GBA exchange / transfer (no Game Boy Advance link in the port).

local B9 = {}

B9.PAGE = { RULES = 0xC0, RESUME = 0xAD, RESUME_WIN = 0xC8, COUPON = 0xB9, TRANSFER = 0x105, SHOP_MENU = 0x83, SHOP_LIST = 0x60, YESNO = 0xD6 }
B9.TEXT = { RULES_DIFFER = 0x4238, CONTINUE_Q = 0x3D89, CONTINUE = 0x3DB0, DONT = 0x3DB1, ROUND = 0x3D9F, SEMI = 0x3DA0,
  FINAL = 0x3DA1, STREAK = 0x3DA2, CONTINUES = 0x3DA4, NAME = 0x3D8B, ORIGIN = 0x3D8D,
  COLO = { [0] = 0x3D91, 0x3D93, 0x3D94, 0x3D95, 0x3D9B, 0x3D9C, 0x3DAF }, STYLE = { [0] = 0x3D9D, 0x3D9E },
  OBTAINED = 0x3C11, SAVE_Q = 0x3C03, LOST_Q = 0x3D54, NO_STORY = 0x44EA, NO_STORY2 = 0x44DB, LV = 0x41FA,
  SHOP = { 0x2B42, 0x2B43, 0x2B44, 0x2B45 }, CANCEL = 11006 }
B9.SND_COUPON = 0x3CC
B9.RULE = {
  ROWS = { 0xEE8, 0xEE9, 0xEEA, 0xEEB, 0xEEC, 0xEED, 0xEEE, 0xEEF },
  DIGITS = { 0xD8D, 0xD8E, 0xD8F, 0xD90, 0xD91, 0xD92, 0xD93, 0xD94, 0xD95 },
  DIGIT_BOXES = { 0xE29, 0xE2A, 0xE2B, 0xE2C, 0xE2D, 0xE2E, 0xE2F, 0xE30, 0xE31 },
  EDIT_A = 0xFB0, LV_MIN = 0xD9B, LV_TO = 0xD9C, LV_MAX = 0x9D3, MAXW = 0xD9A, UNLIMITED = 0x9D4,
  HI = { species = { 0xD80, 0x9EB }, items = { 0x9EC, 0x9ED, 0x9EE }, sameItems = { 0x9EF, 0x9F0 }, sleep = { 0x9F1, 0x9F2 },
    freeze = { 0x9F3, 0x9F4 }, skillSwap = { 0x9F5, 0x8A2 } },
  RULE_ROW = 2,
}
B9.RES = { FACE = 0xE5C, NAME = 0xE74, LEVEL = 0xE7A, COLO = 0xE80, STYLE = 0xE81, ROUND = 0x12BC, ORIGIN = 0xE83,
  TEAMNAME = 0xE84, NAMELBL = 0xE85, BOX = 0xE62, ITEM = 0xE68, MARK = 0xE6E }
B9.D6 = { Q1 = 0xE8A, YES = 0xE8C, NO = 0xE8D, ABTN = 0xE87 }
B9.MART = 11            -- 0x8005C620 -> 0x8002D91C(0xB)
B9.MENU_BOX = { 60, 46, 200, 140 } -- RECONSTRUCTED: the box behind window 0x83's rows (100, 60 + 30 k)
B9.RANK_EL = { 681, 682, 683, 684 }
B9.STORY = "colosseum_field_state.lua"
B9.EDGE = 632 -- the port condenses a text that would run past here (its font is wider than the game's)
B9.stats = { rules = 0, resumes = 0, earned = 0, transferred = 0, lost = 0, exchanged = 0, shop = 0, lastValue = nil }

local WHITE, GREY = { 1, 1, 1, 1 }, { 0.6, 0.6, 0.6, 1 }

function B9.doc(bm)
  local F1 = bm and bm.fe and require("src.colosseum.front.Front1Import").load(bm.fe.cache)
  return F1 and F1.battleMode9 or nil
end

-- text with the game's variable slots filled ("\1" + slot byte)
local function textv(bm, id, vars) return require("src.colosseum.front.BattleMode6").textv(bm.fe, id, vars) end
B9.textv = textv

local function fit(ui, text, x, y, w, h, color, align)
  if not text or text == "" then return end
  local tw = ui:textWidth(1, text)
  local sc = (w and tw > w and tw > 0) and w / tw or 1
  local th = ui:lineHeight(1)
  local g = love.graphics
  g.push(); g.translate(x + ((align == "right" and w) and (w - tw * sc) or 0), y + math.floor((h - th) / 2)); g.scale(sc, 1)
  ui:text(1, text, 0, 0, { color = color or WHITE })
  g.pop()
end
B9.fit = fit

-- ---- coupons (pure) ---------------------------------------------------------------------------
-- 0x8025D164: the coupons one won battle earns; cfg = { mode, round, colo }; n = members on the factor list
function B9.couponValue(c, cfg, n)
  if not (c and c.mt and c.colo) then return 0 end
  local v = (c.base or 1) * (c.factor or 1) ^ (n or 0)
  if cfg.mode == 1 then
    local k = math.min(10, math.floor(((cfg.round or 0) + 1) / 10))
    v = v * (c.mt[k] or 0)
  else
    v = v * (c.colo[math.min(6, cfg.colo or 0)] or 0)
  end
  return math.floor(v + 1e-6)
end

-- after a won battle (0x80063060): a colosseum's final round sets the run's coupons, a Mt. Battle win adds
function B9.afterWin(bm)
  local cfg, save = bm.cfg, bm.save
  local d = B9.doc(bm)
  local v = B9.couponValue(d and d.coupon, cfg, 0)
  B9.stats.lastValue = v
  if cfg.mode == 0 and (cfg.round or 0) >= 7 then save.coupons = v
  elseif cfg.mode == 1 then save.coupons = (save.coupons or 0) + v
  else return end
  B9.stats.earned = B9.stats.earned + v
  require("src.colosseum.front.BattleMode5").writeSave(save)
end

-- the story save's document (the field's state file) or nil
function B9.story()
  local ok, doc = pcall(function()
    local src = love.filesystem.getInfo(B9.STORY) and love.filesystem.read(B9.STORY)
    if type(src) ~= "string" then return nil end
    local chunk = loadstring(src)
    if not chunk then return nil end
    setfenv(chunk, {})
    return chunk()
  end)
  return ok and type(doc) == "table" and doc or nil
end
function B9.writeStory(doc)
  local S = require("src.colosseum.field.FieldShop")
  return pcall(love.filesystem.write, B9.STORY, S.serialize(doc))
end

-- page 0x105: the run's coupons to the story save (0x8005C740); then()
function B9.transfer(bm, done)
  local n = bm.save.coupons or 0
  if n <= 0 then return done and done() end
  bm.save.coupons = 0 -- 0x8006ADB4(0): cleared before the question
  require("src.colosseum.front.BattleMode5").writeSave(bm.save)
  local doc = B9.story()
  if not doc then B9.stats.lost = B9.stats.lost + n; return done and done() end
  local ask
  ask = function()
    bm:ask(bm:text(B9.TEXT.SAVE_Q), function(yes)
      if yes then
        doc.coupons = math.max(0, math.min(9999999, (tonumber(doc.coupons) or 0) + n)) -- 0x801293FC (+0xA88, cap 9,999,999)
        B9.writeStory(doc)
        B9.stats.transferred = B9.stats.transferred + n
        return done and done()
      end
      bm:ask(bm:text(B9.TEXT.LOST_Q), function(sure)
        if sure then B9.stats.lost = B9.stats.lost + n; return done and done() end
        ask()
      end, true) -- front r11: 0x8005C848 opens 0x3D54 on NO
    end)
  end
  ask()
end

-- the run ended (0x80063060 state 5 on a champion / the 100th Mt. Battle win): "Obtained N POKe COUPONS!",
-- then page 0x105; a lost Mt. Battle run goes to page 0x105 straight
function B9.runEnd(bm, won, done)
  local n = bm.save.coupons or 0
  if won and n > 0 then
    bm.fe:sound(B9.SND_COUPON)
    return bm:message(textv(bm, B9.TEXT.OBTAINED, { [0x30] = n }), function() B9.transfer(bm, done) end)
  end
  if bm.cfg.mode == 1 and n > 0 then return B9.transfer(bm, done) end
  return done and done()
end

-- ---- Check rules (page 0xC0) ------------------------------------------------------------------------
function B9.ruleOpts(bm, mode)
  local R = B9.RULE
  local M6 = require("src.colosseum.front.BattleMode6")
  local d6 = M6.doc(bm)
  local d9 = B9.doc(bm)
  local row = d6 and d6.rules and d6.rules[R.RULE_ROW] or {}
  local ex = d9 and d9.rulesExtra and d9.rulesExtra[R.RULE_ROW] or {}
  local skip = {}
  for _, i in ipairs(R.ROWS) do skip[i] = true end -- read only: no row bars
  skip[R.EDIT_A] = true
  local colo = (mode or 0) == 0
  if colo then for _, i in ipairs(R.DIGITS) do skip[i] = true end; for _, i in ipairs(R.DIGIT_BOXES) do skip[i] = true end end
  local function pick(list, k) for j, i in ipairs(list) do if j ~= k then skip[i] = true end end end
  pick(R.HI.species, row.speciesOk and 1 or 2)
  pick(R.HI.items, (row.itemMode or 0) + 1)
  pick(R.HI.sameItems, row.itemOk and 1 or 2)
  pick(R.HI.sleep, ex.sleep and 1 or 2)
  pick(R.HI.freeze, ex.freeze and 1 or 2)
  pick(R.HI.skillSwap, ex.skillSwap and 1 or 2)
  local labels = {}
  for _, p in ipairs(d9 and d9.ruleLabels or {}) do labels[p[1]] = p[2] end
  if colo then
    labels[R.LV_MIN], labels[R.LV_MAX] = B9.TEXT.RULES_DIFFER, B9.TEXT.RULES_DIFFER
    labels[R.LV_TO], labels[R.MAXW], labels[R.UNLIMITED] = 0, 0, 0
  elseif not ((row.sumMax or 0) >= 6 * (row.maxLv or 0)) then labels[R.UNLIMITED] = 0 end
  return skip, labels, row, colo
end

function B9.drawRules(bm)
  local W, ui = bm.W, bm.ui
  local R = B9.RULE
  local skip, labels, row, colo = B9.ruleOpts(bm, bm.cfg.mode)
  B9.stats.rules = B9.stats.rules + 1
  local digits = {}
  if not colo then
    local function put(els, v) local s = ("%3d"):format(math.max(0, math.min(999, v or 0))); for j, i in ipairs(els) do digits[i] = s:sub(j, j) end end
    put({ R.DIGITS[1], R.DIGITS[2], R.DIGITS[3] }, row.minLv); put({ R.DIGITS[4], R.DIGITS[5], R.DIGITS[6] }, row.maxLv)
    put({ R.DIGITS[7], R.DIGITS[8], R.DIGITS[9] }, row.sumMax)
  end
  local long = {}
  W:drawWindow(ui, B9.PAGE.RULES, { skip = skip, label = function(el)
    local m = labels[el.i]
    if m and m > 0 then
      local t = bm:text(m)
      if el.e.x + ui:textWidth(1, t) > B9.EDGE then long[#long + 1] = { el.e, t }; return nil end
      return t, WHITE, 1, "left"
    end
    local dg = digits[el.i]
    if dg and dg ~= " " then return dg, WHITE, 1 end
  end })
  -- (texts past the screen's edge in the port's wider font: condensed to it)
  for _, l in ipairs(long) do fit(ui, l[2], l[1].x, l[1].y, B9.EDGE - l[1].x, l[1].h) end
end

-- ---- CONTINUE (page 0xAD: window 0xC8 + 0xD6) ----------------------------------------------------
function B9.roundLine(bm, sus)
  local m, r = sus.mode or 0, sus.round or 0
  local a
  if m == 1 then a = textv(bm, B9.TEXT.STREAK, { [0x2F] = r })
  elseif r < 6 then a = textv(bm, B9.TEXT.ROUND, { [0x2F] = r + 1 })
  elseif r == 6 then a = bm:text(B9.TEXT.SEMI)
  else a = bm:text(B9.TEXT.FINAL) end
  return a, textv(bm, B9.TEXT.CONTINUES, { [0x2F] = sus.continues or 0 })
end

function B9.drawResume(bm, sel)
  local W, ui = bm.W, bm.ui
  local sus = bm.save.suspend or {}
  local team = bm:registered() or {}
  B9.stats.resumes = B9.stats.resumes + 1
  bm.f = bm.f or bm:fieldStandIn()
  local E = W.doc.elements
  local R = require("src.colosseum.front.Rules6")
  local skip = {}
  for s = 0, 5 do
    local m = team[s + 1]
    skip[B9.RES.MARK + s] = true -- a suspended run passed the rules
    if not (m and m.item and m.item ~= 0) then skip[B9.RES.ITEM + s] = true end
  end
  local els = {}
  for s = 0, 5 do
    local m, be = team[s + 1], E[B9.RES.BOX + s]
    if m and be and R.isShadow(m) then els[B9.RES.BOX + s] = { sprite = require("src.colosseum.front.BattleMode6").SPR.BOX_SHADOW, x = be.x, y = be.y, r = 255, g = 255, b = 255, a = 255 } end
  end
  W:drawWindow(ui, B9.PAGE.RESUME_WIN, { skip = skip, els = els })
  -- texts (0x8006CCC0)
  local g = love.graphics
  local function at(i) return E[i] end
  local lb = at(B9.RES.NAMELBL); if lb then fit(ui, bm:text(B9.TEXT.NAME), lb.x, lb.y, 80, lb.h) end
  local tn = at(B9.RES.TEAMNAME); if tn then fit(ui, bm.save.teamName or bm:playerName(), tn.x, tn.y, 140, tn.h) end
  local og = at(B9.RES.ORIGIN); if og then fit(ui, bm:text(B9.TEXT.ORIGIN), og.x, og.y, 575 - og.x, og.h) end
  local ce = at(B9.RES.COLO)
  if ce then
    local ct = bm:text(B9.TEXT.COLO[math.min(6, sus.colo or 0)] or 0)
    fit(ui, ct, ce.x, ce.y, nil, ce.h)
    local st = bm:text(B9.TEXT.STYLE[sus.style == 1 and 1 or 0])
    fit(ui, st, ce.x + ui:textWidth(1, ct), ce.y, nil, ce.h) -- 0xE81 at 0xE80's x + its text's width
  end
  local re = at(B9.RES.ROUND)
  if re then
    local a, c = B9.roundLine(bm, sus)
    fit(ui, a, re.x, re.y, nil, re.h)
    fit(ui, c, re.x + ui:textWidth(1, a) + 0x24, re.y, nil, re.h)
  end
  local d = require("src.colosseum.battle.BattleApp").data(bm.f)
  for s = 0, 5 do
    local m = team[s + 1]
    if m then
      local fe = at(B9.RES.FACE + s)
      if fe and not m.egg then
        local okF, img = pcall(function() return require("src.colosseum.battle.Battle19").faceImage({ f = bm.f }, m) end)
        if okF and img then
          g.setColor(1, 1, 1, 1)
          g.draw(img, ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight())), fe.x, fe.y, 0, fe.w / 42, fe.h / 42)
        end
      end
      local ne = at(B9.RES.NAME + s)
      if ne then
        local nm = m.name
        if not nm and d and d.party and d.party.species and d.party.species[m.species] then nm = (d.common[d.party.species[m.species].n] or ""):gsub("[%z\1-\31]", "") end
        fit(ui, nm or ("#" .. tostring(m.species)), ne.x, ne.y, ne.w, ne.h)
      end
      local le = at(B9.RES.LEVEL + s)
      if le and not m.egg then fit(ui, textv(bm, B9.TEXT.LV, { [0x2F] = m.level or 1 }), le.x, le.y, le.w, le.h) end
    end
  end
  -- window 0xD6 (no y offset here): the question, CONTINUE / DON'T RESUME
  W:drawWindow(ui, B9.PAGE.YESNO, {})
  local q = at(B9.D6.Q1)
  if q then
    local lines = {}
    for part in (bm:text(B9.TEXT.CONTINUE_Q) .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = part end
    local y = q.y - ((#lines * 28 > 50) and 20 or 0)
    for _, part in ipairs(lines) do fit(ui, part, q.x, y, B9.EDGE - q.x, 28); y = y + 28 end
  end
  local ye, no = at(B9.D6.YES), at(B9.D6.NO)
  if ye then fit(ui, bm:text(B9.TEXT.CONTINUE), ye.x, ye.y, ye.w, ye.h) end
  if no then fit(ui, bm:text(B9.TEXT.DONT), no.x, no.y, no.w, no.h) end
  if sel then bm:drawHand(B9.PAGE.YESNO, sel) end
end

-- CONTINUE on 0xAC: the page (nil = no suspended run)
function B9.openResume(bm)
  if not (bm.save.suspend and bm:registered()) then return false end
  bm:push(B9.PAGE.RESUME)
  return true
end

function B9.chooseResume(bm, sel)
  if sel ~= 1 then return bm:pop() end
  local cfg, sus = bm.cfg, bm.save.suspend
  if not sus then return bm:pop() end
  cfg.mode, cfg.colo, cfg.style, cfg.round, cfg.continues = sus.mode, sus.colo, sus.style, sus.round, sus.continues
  bm.save.suspend = nil -- 0x3D89: the suspended data is deleted
  require("src.colosseum.front.BattleMode5").writeSave(bm.save)
  bm.stack[#bm.stack] = { page = require("src.colosseum.front.BattleMode5").PAGE.TEAM, sel = 1 }
  bm:startBattle()
end

-- ---- the COUPON EXCHANGE (page 0xB9 choice 0 -> mart 11) -------------------------------------------
function B9.openExchange(bm)
  local doc = B9.story()
  if not doc then return bm:message(bm:text(B9.TEXT.NO_STORY)) end
  local okI, d = pcall(bm.fe.cache.loadLua, bm.fe.cache, "data/generated/colosseum_items.lua")
  local list = okI and type(d) == "table" and d.marts and d.marts[B9.MART] or nil
  if not list then return bm:message("The exchange's list is not in the cache (re-import the disc).") end
  bm.shop = { stage = "menu", msel = 1, sel = 1, list = list, items = d.items or {}, doc = doc, note = nil }
  B9.stats.shop = B9.stats.shop + 1
  bm.fe:sound(bm.fe.SND.OPEN)
  return true
end

-- a message as plain text, its line breaks as spaces
local function plain(W, id)
  local s = id and W:text(id)
  if type(s) ~= "string" then return "" end
  return (s:gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""))
end

local function itemName(bm, it)
  if not it then return "" end
  local s = bm.W:label(it.n, bm.ui, 1) or ""
  return (s:gsub("[%z\1-\31]", ""))
end

function B9.shopAction(bm, a)
  local sh = bm.shop
  local fe = bm.fe
  if sh.ask then
    if a == "up" or a == "down" then sh.ask.sel = sh.ask.sel == 1 and 2 or 1; fe:sound(fe.SND.CURSOR)
    elseif a == "a" or a == "b" then
      local yes = a == "a" and sh.ask.sel == 1
      local fn = sh.ask.fn
      sh.ask = nil
      fe:sound(a == "b" and fe.SND.CANCEL or fe.SND.DECIDE)
      fn(yes)
    end
    return
  end
  if sh.stage == "menu" then
    if a == "up" then sh.msel = (sh.msel - 2) % 4 + 1; fe:sound(fe.SND.CURSOR)
    elseif a == "down" then sh.msel = sh.msel % 4 + 1; fe:sound(fe.SND.CURSOR)
    elseif a == "b" or ((a == "a" or a == "start") and sh.msel == 4) then fe:sound(fe.SND.CANCEL); bm.shop = nil
    elseif a == "a" or a == "start" then
      fe:sound(fe.SND.DECIDE)
      if sh.msel == 1 or sh.msel == 2 then sh.stage, sh.view, sh.sel, sh.note = "list", sh.msel == 2, 1, nil
      else sh.note = "Choose a prize and trade POKe COUPONS for it." end -- RECONSTRUCTED: INFO's own line is not found
    end
    return
  end
  local n = #sh.list
  if a == "up" then sh.sel = (sh.sel - 2) % (n + 1) + 1; sh.note = nil; fe:sound(fe.SND.CURSOR)
  elseif a == "down" then sh.sel = sh.sel % (n + 1) + 1; sh.note = nil; fe:sound(fe.SND.CURSOR)
  elseif a == "b" or ((a == "a" or a == "start") and sh.sel > n) then sh.stage = "menu"; fe:sound(fe.SND.CANCEL)
  elseif (a == "a" or a == "start") and not sh.view then
    local id = sh.list[sh.sel]
    local it = sh.items[id]
    local cost = it and it.c or 0
    local have = tonumber(sh.doc.coupons) or 0
    if cost <= 0 then return end
    if cost > have then sh.note = "You don't have enough POKe COUPONS."; fe:sound(fe.SND.CANCEL); return end
    fe:sound(fe.SND.DECIDE)
    sh.ask = { sel = 1, text = ("Trade %d POKe COUPONS for %s?"):format(cost, itemName(bm, it)), fn = function(yes)
      if not yes then return end
      local doc = B9.story() or sh.doc
      if (tonumber(doc.coupons) or 0) < cost then sh.note = "You don't have enough POKe COUPONS."; return end
      doc.coupons = (tonumber(doc.coupons) or 0) - cost
      doc.bag = type(doc.bag) == "table" and doc.bag or {}
      doc.bag[id] = (doc.bag[id] or 0) + 1
      B9.writeStory(doc)
      sh.doc = doc
      B9.stats.exchanged = B9.stats.exchanged + 1
      sh.note = ("Traded for %s."):format(itemName(bm, it))
    end }
  end
end

-- the coupon rank picture for a count (Ui17Import's thresholds; 0x8002AB40 shows the element whose sprite matches)
function B9.rankSprite(cache, coupons)
  local ok, d = pcall(cache.loadLua, cache, require("src.colosseum.Ui17Import").PATH)
  local c = ok and type(d) == "table" and d.coupon
  if not (c and c.at and c.sprites) then return nil end
  local k = require("src.colosseum.field.FieldPda17").rank(c.at, coupons)
  return c.sprites[k + 1]
end

function B9.drawShop(bm)
  local sh = bm.shop
  local W, ui = bm.W, bm.ui
  local coupons = tonumber(sh.doc.coupons) or 0
  local E = W.doc.elements
  -- the list window 0x60 (from the EXCHANGE / PRIZE LIST choices) under the menu
  if sh.stage == "list" then
    local skip = { [1329] = true }
    local rs = B9.rankSprite(bm.fe.cache, coupons)
    for _, i in ipairs(B9.RANK_EL) do if not (E[i] and E[i].s == rs) then skip[i] = true end end
    local n = #sh.list
    local first = math.max(1, sh.sel - 8)
    local bar = E[642]
    local els = {}
    for _, i in ipairs({ 642, 643, 644, 645, 655 }) do
      local e = E[i]
      if e then els[i] = { x = e.x, y = e.y + (sh.sel - first) * 31, r = 255, g = 255, b = 255, a = 255 } end
    end
    W:drawWindow(ui, B9.PAGE.SHOP_LIST, { skip = skip, els = els })
    local panel = E[646] or { x = 318, y = 89, w = 282 }
    local y0 = bar and bar.y or 85
    for k = first, math.min(n + 1, first + 8) do
      local y = y0 + (k - first) * 31
      local id = sh.list[k]
      local it = id and sh.items[id]
      local name = it and itemName(bm, it) or (W:label(B9.TEXT.CANCEL, ui, 1) or "CANCEL"):gsub("[%z\1-\31]", "")
      fit(ui, name, panel.x + 12, y, 190, 30)
      if it then fit(ui, tostring(it.c or 0), panel.x, y, panel.w - 16, 30, WHITE, "right") end
    end
    local ce = E[658]
    if ce then fit(ui, tostring(coupons), ce.x, ce.y, ce.w, ce.h, WHITE, "right") end -- 0x8002ACB8: the coupons (field 0xD)
    local id = sh.list[sh.sel]
    local held = E[680]; if held then fit(ui, (W:label(11054, ui, 1) or "Quantity held"):gsub("[%z\1-\31]", ""), held.x, held.y, held.w, held.h) end
    local hv = E[679]; if hv and id then fit(ui, tostring(sh.doc.bag and sh.doc.bag[id] or 0), hv.x, hv.y, hv.w, hv.h, WHITE, "right") end
    local de = E[668]
    local it = id and sh.items[id]
    local desc = sh.note or (it and plain(W, it.d)) or ""
    if de and desc ~= "" then
      local th = ui:lineHeight(1)
      for i, ln in ipairs(ui:wrap(1, desc, de.w)) do if i > 3 then break end; ui:text(1, ln, de.x, de.y + (i - 1) * (th + 2), { color = WHITE }) end
    end
  else
    -- window 0x83: EXCHANGE / PRIZE LIST / INFO / EXIT (its rows carry the messages; the pointer is sprite 188).
    -- Its frame element (sprite 1, no size) is not read: the window box fill (0x80105634) stands in (RECONSTRUCTED)
    local fill = bm.fe.doc and bm.fe.doc.battleMode5 and bm.fe.doc.battleMode5.boxFill
    if fill then bm.fe.gradientBox(B9.MENU_BOX[1], B9.MENU_BOX[2], B9.MENU_BOX[3], B9.MENU_BOX[4], fill[1], fill[2], 0.9) end
    local ch = W:choices(B9.PAGE.SHOP_MENU)
    W:drawWindow(ui, B9.PAGE.SHOP_MENU, { label = function(el, k)
      if el.e.m and el.e.m > 0 then return (W:label(el.e.m, ui, 1) or ""), k == sh.msel and { 1, 0.86, 0.35, 1 } or WHITE, 1, "left" end
    end })
    local c = ch and ch[sh.msel]
    local A7 = require("src.colosseum.front.WinAnim7")
    local cx, cy, cw, chh = A7.cursorRect(W, c and c.e)
    if cx then
      local tex, sp = W:sprite(c.e.s2)
      local bx, by = A7.cursor(W, B9.PAGE.SHOP_MENU, c.i)
      if tex and sp then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, cx + bx, cy + by, cw, chh) end
    end
    if sh.note then bm:drawHelp(sh.note) end
  end
  if sh.ask then bm.fe:drawAsk({ text = sh.ask.text, yesno = true, x = 0x3C, y = 0x9E, sel = sh.ask.sel }) end
end

-- ---- the message window (0x80106D3C kind 2 -> window 0x10) -----------------------------------------------------
-- Battle Mode's and the top menu's messages / questions (Dolphin: the coupon exchange's "no story data" line, the
-- top menu's save questions) show in window 0x10: the frame sprites 183-189 (DOL texture 0x031A), the box fill of
-- elements 117 / 120 (callback 0x80105634's gradient, BattleMode5Import boxFill), the text on element 129. Its open /
-- close animations come from WinAnim7 (0x22 / 0x2A). B9.MSG_OFF = true: the old help-box text.
B9.MSG_WIN, B9.MSG_TEXT_EL, B9.MSG_BOXES = 0x10, 129, { 117 }
B9.MSG_LINE = 32
-- story r70: 0x80106D3C's kind picks the window (its jump table at 0x8035B3C8: 0 0x40, 1 0x0F, 2 0x10, 3 0x40, 4 0x50,
-- 5 0x51, 6 0x10C, 7 0xE6, 8 0xE8, 9 0x107); the top menu's CONTINUE question is kind 1 = window 0x0F (the lower,
-- shorter box Dolphin shows), the save / no-save lines kind 2 = 0x10. Element order: box (callback), the two Poke Ball
-- marks (sprite 189, callback elements), a second box element (callback), then the frame. Dolphin (r70 dol/c4): the
-- marks show only inside the box and darken it (34, 56, 65 -> 22, 33, 38: black at about 0.4), with the window
-- system's white lines every 4 px over box and marks; the port filled once and drew the marks solid black past it.
-- RECONSTRUCTED (the callbacks are not read): the second box element = the white lines (BattleMode6.drawScanBox's
-- rule, alpha 0x38), the marks' alpha 0.4 and their clip to the first box's rectangle.
B9.MSG_LAYOUT = { [0x10] = { text = 129, box1 = 117, marks = { 118, 119 }, box2 = 120 },
  [0x0F] = { text = 116, box1 = 104, marks = { 105, 106 }, box2 = 107 } }
B9.MARKS70 = true -- false: one fill under every element (the old drawing)
B9.MARK_ALPHA, B9.SCAN_STEP, B9.SCAN_ALPHA = 0.4, 4, 0x38
-- story r71: the marks' sprite row 189 carries alpha 128 (GameWindows.SPRITE_ALPHA71, from code), so the
-- RECONSTRUCTED part of the 0.4 measured in Dolphin is 0.4 / (128 / 255) = 0.8
do local okG, GW = pcall(require, "src.colosseum.field.GameWindows"); if okG and type(GW) == "table" and GW.SPRITE_ALPHA71 then B9.MARK_ALPHA = 0.4 * 255 / 128 end end
function B9.msgWindow(fe, text, win)
  win = win or B9.MSG_WIN
  local W, ui = fe.W, fe.ui
  if B9.MSG_OFF or not (W and ui and W:window(win)) then return false end
  local lay = B9.MSG_LAYOUT[win] or B9.MSG_LAYOUT[B9.MSG_WIN]
  local fill = fe.doc and fe.doc.battleMode5 and fe.doc.battleMode5.boxFill
  local E = W.doc.elements
  local A7 = require("src.colosseum.front.WinAnim7")
  local s = A7.st and A7.st["w" .. tostring(win)]
  local dx, dy = 0, 0
  if s and not s.dead then dx, dy = A7.offset(s) end
  local a = s and not s.dead and A7.alpha(s) or 1
  local g = love.graphics
  local function box(i)
    local b = fill and E[i]
    if b then fe.gradientBox(b.x + dx, b.y + dy, b.w, b.h, fill[1], fill[2], (b.a or 255) / 255 * a) end
  end
  local b1 = E[lay.box1]
  if B9.MARKS70 and fill and b1 then
    box(lay.box1)
    local onlyMarks, noMarks = {}, {}
    for _, el in ipairs(W:elements(win)) do onlyMarks[el.i] = true end
    for _, i in ipairs(lay.marks) do onlyMarks[i] = nil; noMarks[i] = true end
    local okS, x0, y0, x1, y1 = false
    if g.transformPoint then
      okS, x0, y0 = pcall(g.transformPoint, b1.x + dx, b1.y + dy)
      if okS then okS, x1, y1 = pcall(g.transformPoint, b1.x + dx + b1.w, b1.y + dy + b1.h) end
    end
    if okS then g.push("all"); g.intersectScissor(math.min(x0, x1), math.min(y0, y1), math.abs(x1 - x0), math.abs(y1 - y0)) end
    local w = W:window(win)
    W:drawWindow(ui, win, { skip = onlyMarks, win = { x = w.x, y = w.y, hx = w.x, hy = w.y, r = 255, g = 255, b = 255, a = 255 * B9.MARK_ALPHA * a } })
    if okS then g.pop() end
    local b2 = E[lay.box2] or b1
    g.setColor(1, 1, 1, B9.SCAN_ALPHA / 255 * (b2.a or 255) / 255 * a)
    g.setLineWidth(1)
    for y = 0, b2.h - 1, B9.SCAN_STEP do g.line(b2.x + dx, b2.y + dy + y + 0.5, b2.x + dx + b2.w, b2.y + dy + y + 0.5) end
    g.setColor(1, 1, 1, 1)
    W:drawWindow(ui, win, { skip = noMarks })
  else
    box(lay.box1)
    W:drawWindow(ui, win, {})
  end
  local te = E[lay.text]
  if te and text and text ~= "" then
    local y = te.y + dy
    for part in (text .. "\n"):gmatch("([^\n]*)\n") do
      ui:text(1, part, te.x + dx, y, { color = { 1, 1, 1, a } })
      y = y + B9.MSG_LINE
    end
  end
  B9.stats.msgWin = (B9.stats.msgWin or 0) + 1
  return true
end

return B9
