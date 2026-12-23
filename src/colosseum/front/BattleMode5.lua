-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MODE FROM THE TOP MENU (front round 5): COLOSSEUM BATTLE and BATTLE
-- NOW, the game's scene 0x395 (colosseumbattle_menu; init 0x8005CD88, main
-- 0x80059BDC, exit 0x8005CCD0) - FORMATS "Front end round 5".
--
-- FROM THE GAME'S CODE:
--   * the entry 0x8005CEE8(mode): mode 0 = COLOSSEUM BATTLE, 3 = BATTLE NOW;
--     the first page (0x8006B5D0): mode 3 -> window 0xAF (kind 0), else 0xA8
--     (kind 4). Pages are WINDOWS on a stack (0x803B6D88: window, cursor; a
--     page's choice pushes the next, B / Quit pops; an empty stack leaves the
--     scene for the top menu 0x3A1);
--   * 0xA8 SOLO BATTLE -> 0xAC (mode 0, style 0, kind 0) / GANG BATTLE -> 0xB3
--     (mode 2, style 2, kind 4) / Quit;
--   * 0xAC (table 0x80267840 + 0x18): COLOSSEUM BATTLE -> 0xAE, MT. BATTLE
--     VS 100 -> 0xAF (mode 1, colosseum 6), CONTINUE -> 0xAD (message 0x4415
--     without suspended data), REGISTER POKeMON -> 0xB0, POKe COUPON
--     EXCHANGE -> 0xB9, Quit; the first two need a registered team (else
--     message 0x3BFE);
--   * 0xAE the colosseum list (labels 0x8006FEE4: six colosseums, locked ones
--     "?????" and the NO DATA picture; Champ! marks per style), Check rules
--     (-> 0xC0), Exit; a colosseum sets the index the field table takes;
--   * 0xAF SINGLE / DOUBLE BATTLE (style); BATTLE NOW opens window 0xBC
--     (Ultimate / Hard / Normal / Easy / Cancel) -> 0xCC (the two random
--     teams, YES / NO) -> the battle (0xD1 -> scene 0x397); the colosseum
--     modes go on to 0xB1 (kind 0) or 0xBF (kind 4, gang);
--   * 0x80069C0C builds the battle: battle row 0x20A + style, the field from
--     ColoImport10's table (Mt. Battle: by the round), the opponents from the
--     trainer list (BattleMode5Import: colosseum c round r style s = row c *
--     16 + s * 8 + r; Mt. Battle 0x60 + s * 100 + r; BATTLE NOW two rows 0x60
--     + s * 100 + (b - 1), b from the pick table, the player's team is the
--     second one, named one of the three default names);
--   * the unlocks (0x8006B800: colosseums 0 / 1 / 2 / 4 open on a fresh
--     battle-mode save), the champion flags per colosseum and style, and the
--     unlock rule 0x800637B0 (ORRE COLOSSEUM when 0-2 are won in both styles,
--     ORRE COLOSSEUM (Lv 100) when 4 is);
--   * the title bar (window 0xBE: 0x80070A9C - COLOSSEUM BATTLE + the mode's
--     subtitle, BATTLE NOW) and the help line per page / cursor (0x800704AC).
-- RECONSTRUCTED (the port's choices, not the game's code):
--   * eight rounds per colosseum (the trainer table holds eight per colosseum
--     and style; the round counter's upper bound 8 is asserted in 0x80069C0C;
--     how the game counts a won challenge is not read), the party healed
--     between rounds, Mt. Battle's run ends at the first loss;
--   * no Memory Card: the registered team is a copy of the story save's party
--     (colosseum_bm5.lua keeps it with the unlocks / champion flags / Mt.
--     Battle record); GANG BATTLE, POKe COUPONS, Check rules, the GBA
--     registration and suspended battles are not ported (a port line says so);
--   * the 0xB1 / 0xCC team pages show names and levels in the slots (the
--     slots' callbacks are not read), the battle runs the story's battle code
--     (battle/BattleApp + every round's wrappers) over a small field stand-in.
-- FRONT ROUND 10: every battle first shows the VS card (window 0xBA of scene 0x397: front/Vs10).

local BM = {}
BM.__index = BM

BM.PAGE = { COLO_FIRST = 0xA8, SOLO = 0xAC, RESUME = 0xAD, LIST = 0xAE, STYLE = 0xAF, REGISTER = 0xB0, TEAM = 0xB1,
  GANG = 0xB3, COUPON = 0xB9, DIFF = 0xBC, BAR = 0xBE, NOW_OK = 0xCC, YESNO = 0x11 }
BM.MODE = { COLOSSEUM = 0, MT_BATTLE = 1, GANG = 2, NOW = 3 }
BM.TEXT = { NO_TEAM = 0x3BFE, NO_SUSPEND = 0x4415, NO_STORY = 0x44DB, REGISTERED = 0x3C5E,
  TITLE_COLO = 0x3D3A, TITLE_NOW = 0x3D6E, SUB = { [0] = 0x3DAB, [1] = 0x423C, [2] = 0x3D2D }, SUB_PAGE = { [0xAC] = 0x3F3E,
  [0xAD] = 0x3DA6, [0xB0] = 0x3D50, [0xB2] = 0x3D50, [0xB3] = 0x3D2D, [0xB9] = 0x3D42 }, LOCKED = 0x3DAA, LOCKED_HELP = 0x43FE,
  YES = 0x3D47, NO = 0x3D49 }
-- 0x800704AC: the help list per page (offsets into BattleMode5Import's HELP words); 0xAF: with window 0xBC up 0x90
BM.HELP = { [0xA8] = 0x58, [0xAA] = 0x28, [0xAC] = 0x40, [0xAE] = 0x78, [0xAF] = 0x9C, [0xB0] = 0xA8, [0xB3] = 0x64, [0xB9] = 0xB4 }
BM.HELP_DIFF = 0x90
BM.SUB_SCALE = 0.82 -- front r9: the subtitle's smaller type (RECONSTRUCTED size from Dolphin's picture)
BM.NO_PIC = 0x26C -- 0x8006FEE4: the locked colosseum's picture
BM.PIC_EL = 0x957 -- the colosseum picture element
BM.NO_DATA_EL = { 2392, 2393, 2394, 4044, 2395 } -- window 0xAE's NO DATA letters (menu_065_1)
BM.UNLOCK0 = { [0] = true, [1] = true, [2] = true, [3] = false, [4] = true, [5] = false } -- 0x8006B800
BM.ROUNDS = 8       -- RECONSTRUCTED (see the header)
BM.MT_ROUNDS = 100
BM.SAVE = "colosseum_bm5.lua"
BM.stats = { opened = 0, pages = {}, battles = 0, won = 0, lost = 0, errors = 0 }

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- ---- the battle-mode save ----------------------------------------------------------------------
local function serialize(v, ind)
  ind = ind or ""
  local t = type(v)
  if t == "number" or t == "boolean" then return tostring(v) end
  if t == "string" then return ("%q"):format(v) end
  if t ~= "table" then return "nil" end
  local parts = {}
  for k, x in pairs(v) do
    local key = type(k) == "number" and ("[" .. k .. "]") or ("[%q]"):format(tostring(k))
    parts[#parts + 1] = ind .. "  " .. key .. " = " .. serialize(x, ind .. "  ")
  end
  return "{\n" .. table.concat(parts, ",\n") .. "\n" .. ind .. "}"
end
BM.serialize = serialize

function BM.loadSave()
  local ok, t = pcall(function()
    if not (love and love.filesystem and love.filesystem.getInfo(BM.SAVE)) then return nil end
    local c = love.filesystem.load(BM.SAVE)
    return c and c()
  end)
  t = ok and type(t) == "table" and t or {}
  t.unlock = t.unlock or {}
  for k, v in pairs(BM.UNLOCK0) do if t.unlock[k] == nil then t.unlock[k] = v end end
  t.champ = t.champ or {}
  return t
end

function BM.writeSave(t)
  pcall(love.filesystem.write, BM.SAVE, "return " .. serialize(t) .. "\n")
end

-- 0x800637B0: a won challenge (colosseum c, style s) -> champion flag; ORRE (3) opens when 0-2 are won in both
-- styles, ORRE Lv 100 (5) when TOWER (4) is
function BM.champion(save, c, s)
  save.champ[c] = save.champ[c] or {}
  save.champ[c][s] = true
  local function both(k) local r = save.champ[k]; return r and r[0] and r[1] end
  if not save.unlock[3] and both(0) and both(1) and both(2) then save.unlock[3] = true end
  if not save.unlock[5] and both(4) then save.unlock[5] = true end
end

-- ---- the trainer picks (pure; doc = colosseum_front1's battleMode5) --------------------------------
function BM.colosseumTrainer(doc, c, s, round)
  return doc and doc.trainers and doc.trainers[c * 16 + s * 8 + round]
end
function BM.mtTrainer(doc, s, round)
  return doc and doc.trainers and doc.trainers[0x60 + s * 100 + round]
end
-- BATTLE NOW: (foe, mine, nameId); rnd(n) -> 0 .. n - 1
function BM.nowTrainers(doc, s, kind, rnd)
  if not (doc and doc.nowPick and doc.trainers) then return nil end
  local function pick()
    local b = doc.nowPick[s * 32 + kind * 8 + rnd(8)]
    if not b or b < 1 or b > 100 then return nil end
    return doc.trainers[0x60 + s * 100 + b - 1]
  end
  local foe = pick()
  local mine
  for _ = 1, 64 do mine = pick(); if mine ~= foe then break end end -- 0x8006A0F0 loops until they differ
  local nameId = doc.nowNames and doc.nowNames[rnd(3)]
  return foe, mine, nameId
end
-- the battle field (ColoImport10's table; Mt. Battle by the round)
function BM.field(online10, mode, colo, round)
  local bm = online10 and online10.battleMode
  if not bm then return nil end
  if mode == BM.MODE.MT_BATTLE and bm.mtBattle and bm.mtBattle.fields then
    local r = bm.mtBattle.rounds or { 30, 60, 99 }
    local f = bm.mtBattle.fields
    if round < (r[1] or 30) then return f[1] elseif round < (r[2] or 60) then return f[2] elseif round < (r[3] or 99) then return f[3] end
    return f[4]
  end
  return bm.fields and bm.fields[(colo or 0) + 1]
end

-- ---- construction -----------------------------------------------------------------------------
function BM.new(fe, mode)
  local self = setmetatable({ fe = fe, W = fe.W, ui = fe.ui, cache = fe.cache, t = 0 }, BM)
  local F1 = require("src.colosseum.front.Front1Import").load(fe.cache)
  self.doc = F1 and F1.battleMode5
  local okO, o10 = pcall(fe.cache.loadLua, fe.cache, require("src.colosseum.online.ColoImport10").PATH)
  self.online10 = okO and type(o10) == "table" and o10 or nil
  self.save = BM.loadSave()
  self.cfg = { mode = mode, style = 0, colo = 0, kind = mode == BM.MODE.NOW and 0 or 4, round = 0 }
  self.stack = {}
  self:push(mode == BM.MODE.NOW and BM.PAGE.STYLE or BM.PAGE.COLO_FIRST)
  BM.stats.opened = BM.stats.opened + 1
  pcall(function() self.shownAt9 = require("src.colosseum.front.WinAnim7").frame end) -- front r9: the hand fades in with the first page
  BM.last = self
  return self
end

-- front round 9: the windows a page draws (what must finish closing before the next page opens, 0x80071344)
function BM.pageWins(page)
  if page == BM.PAGE.TEAM or page == BM.PAGE.NOW_OK then return { 0xDA, 0xD6 } end
  if page == 0xAD then return { 0xC8, 0xD6 } end
  return { page }
end
BM.WAIT_CAP = 90 -- frames (a close that never ends does not hold the page longer)
-- (Dolphin, COLOSSEUM BATTLE -> SOLO: the bar 0xBE closes with the page - its 16 element rows' kinds 0 / 1 / 2 -
-- and opens again with the next page, together with it)
function BM:pageChanged(old)
  if not old or BM.SEQ_OFF then return end
  local wins = BM.pageWins(old.page)
  wins[#wins + 1] = BM.PAGE.BAR
  self.wait9 = { wins = wins, n = 0 }
end

function BM:push(page)
  self:pageChanged(self:top()) -- front r9
  self.stack[#self.stack + 1] = { page = page, sel = 1 }
  BM.stats.pages[page] = (BM.stats.pages[page] or 0) + 1
  self.fe:sound(self.fe.SND.OPEN)
end
function BM:pop()
  self:pageChanged(self:top()) -- front r9
  self.stack[#self.stack] = nil
  self.fe:sound(self.fe.SND.CANCEL)
  if #self.stack == 0 then self.closed = true end
end
function BM:top() return self.stack[#self.stack] end

function BM:text(id) return id and id > 0 and self.fe:text(id) or "" end

-- a message in the help box (msgSet(2, id) + 0x801069FC: wait for A); onDone after it
function BM:message(text, onDone)
  self.msg = { text = text, onDone = onDone }
end
-- front r11: onNo = the cursor starts on NO (0x8001E074's 4th argument: 1 -> row 1); the game opens 0x44DF (quit?)
-- and 0x3D54 / 0x3C0F / 0x3C41 (lose the prizes?) on NO, the other Battle Mode questions on YES
function BM:ask(text, onAnswer, onNo)
  self.msg = { text = text, yesno = true, sel = onNo and 2 or 1, onAnswer = onAnswer }
end

-- ---- the registered team ------------------------------------------------------------------------
local function copy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local t = {}
  seen[v] = t
  for k, x in pairs(v) do t[k] = copy(x, seen) end
  return t
end
BM.copy = copy

function BM.storyParty()
  local ok, st = pcall(function()
    if not love.filesystem.getInfo("colosseum_field_state.lua") then return nil end
    local c = love.filesystem.load("colosseum_field_state.lua")
    return c and c()
  end)
  local party = ok and type(st) == "table" and st.party
  if type(party) ~= "table" then return nil end
  local out = {}
  for _, m in ipairs(party) do if type(m) == "table" and m.species and not m.egg then out[#out + 1] = copy(m) end end
  return #out > 0 and out or nil
end

function BM:registered() return self.save.team and #self.save.team > 0 and self.save.team or nil end

-- ---- choices ------------------------------------------------------------------------------------
function BM:choose(k)
  local page = self:top().page
  local cfg = self.cfg
  local sel = k - 1 -- the game's index
  local P = BM.PAGE
  self.fe:sound(self.fe.SND.DECIDE)
  if page == P.COLO_FIRST then
    if sel == 0 then cfg.mode, cfg.style, cfg.kind = 0, 0, 0; self:push(P.SOLO)
    elseif sel == 1 then cfg.mode, cfg.style, cfg.kind = 2, 2, 4; self:push(P.GANG)
    else self:pop() end
  elseif page == P.SOLO then
    if sel == 0 or sel == 1 then
      if not self:registered() then return self:message(self:text(BM.TEXT.NO_TEAM)) end
      if sel == 0 then cfg.mode = 0; self:push(P.LIST)
      else cfg.mode, cfg.colo = 1, 6; self:push(P.STYLE) end
    elseif sel == 2 then
      local sus = self.save.suspend -- front round 6: the suspended challenge (RECONSTRUCTED store, see BattleMode6)
      if not (sus and self:registered()) then return self:message(self:text(BM.TEXT.NO_SUSPEND)) end
      if require("src.colosseum.front.BattleMode9").openResume(self) then return end -- front r9: window 0xC8 + 0xD6 first (0x80059F20)
      cfg.mode, cfg.colo, cfg.style, cfg.round, cfg.continues = sus.mode, sus.colo, sus.style, sus.round, sus.continues
      self.save.suspend = nil
      BM.writeSave(self.save)
      self:push(P.TEAM)
      self:startBattle()
    elseif sel == 3 then self:push(P.REGISTER)
    elseif sel == 4 then self:push(P.COUPON)
    else self:pop() end
  elseif page == P.LIST then
    if sel >= 0 and sel <= 5 then
      if not self.save.unlock[sel] then self.fe:sound(self.fe.SND.CANCEL); return end -- RECONSTRUCTED: a locked row does nothing
      cfg.colo = sel; self:push(P.STYLE)
    elseif sel == 6 then self:push(require("src.colosseum.front.BattleMode9").PAGE.RULES) -- front r9: Check rules (0x8005B9F8, read only)
    else self:pop() end
  elseif page == P.STYLE then
    if sel < 0 or sel >= 2 then return self:pop() end
    cfg.style = sel
    if cfg.mode == BM.MODE.NOW then self.diff = { sel = 1 }; self.fe:sound(self.fe.SND.OPEN)
    else cfg.round = 0; self:push(P.TEAM) end
  elseif page == P.REGISTER then
    if sel == 0 then
      local party = BM.storyParty()
      if not party then return self:message(self:text(BM.TEXT.NO_STORY)) end
      self.save.team = party
      BM.writeSave(self.save)
      self:message(self:text(BM.TEXT.REGISTERED))
    elseif sel == 1 then self:message(BM.PORT.GBA)
    else self:pop() end
  elseif page == P.COUPON and k == 1 then require("src.colosseum.front.BattleMode9").openExchange(self) -- front r9: mart 11, the coupon exchange
  elseif page == P.GANG or page == P.COUPON then
    local n = #(self.W:choices(page) or {})
    if k >= n then self:pop() else self:message(page == P.GANG and BM.PORT.GANG or BM.PORT.GBA) end
  elseif page == 0xC0 then self:pop() -- front r9: Check rules is read only (A / B leave)
  elseif page == 0xAD then require("src.colosseum.front.BattleMode9").chooseResume(self, k) -- front r9: CONTINUE / DON'T RESUME
  elseif page == P.TEAM or page == P.NOW_OK then
    if k ~= 1 then return self:pop() end
    if page == P.TEAM then
      -- front round 6: the rules check (0x80076054) on YES; a failing check shows its message and the page closes
      local M6 = require("src.colosseum.front.BattleMode6")
      local why = M6.check(self, self:registered() or {})
      if why then return self:message(why, function() if self:top() and self:top().page == P.TEAM then self:pop() end end) end
      cfg.round, cfg.continues = 0, M6.CONTINUES -- 0x8005B5C8: round 0, five continues
    end
    self:startBattle()
  end
end

-- RECONSTRUCTED port lines (not the game's text)
BM.PORT = {
  GANG = "GANG BATTLE links Game Boy Advance systems. In this port use LINK (online) in the field menu.",
  COUPON = "POKe COUPON EXCHANGE is not in this port yet.",
  RULES = "The rules page is not in this port yet.",
  GBA = "There is no Game Boy Advance link in this port: register POKeMON from POKeMON COLOSSEUM.",
}

-- window 0xBC (BATTLE NOW's difficulty): rows 0..3 -> 0xCC; Cancel closes it
function BM:chooseDiff(k)
  self.fe:sound(self.fe.SND.DECIDE)
  if k >= 5 then self.diff = nil; self.fe:sound(self.fe.SND.CANCEL); return end
  self.cfg.kind = k - 1
  self.diff = nil
  self:prepareNow()
  self:push(BM.PAGE.NOW_OK)
end

-- BATTLE NOW's two teams (0x80069C0C mode 3)
function BM:prepareNow()
  local rnd = function(n) return love.math.random(0, n - 1) end
  local foe, mine, nameId = BM.nowTrainers(self.doc, self.cfg.style, self.cfg.kind, rnd)
  self.cfg.foe, self.cfg.mine, self.cfg.myName = foe, mine, nameId and self:text(nameId) or "WES"
end

-- ---- the battle ---------------------------------------------------------------------------------
-- the battle code's wrappers (FieldScripts installs them with the first room; Battle Mode may come first)
function BM.installBattle()
  if BM._installed then return end
  BM._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local list = {
    function() require("src.colosseum.battle.Prize25").install(BA) end,
    function() require("src.colosseum.battle.Battle25AI").install(BA) end,
    function() require("src.colosseum.battle.Prize26").install(BA) end,
    function() require("src.colosseum.battle.Battle26AI").install(BA) end,
    function() require("src.colosseum.battle.Wzx33").install() end,
    function() require("src.colosseum.battle.Ps35Battle").install() end,
    function() require("src.colosseum.battle.Cam36Battle").install() end,
    function() require("src.colosseum.battle.Cam37Battle").install() end,
    function() require("src.colosseum.battle.Intro38").install() end,
    function() require("src.colosseum.battle.Flow52").install() end, -- story54: the side's line goes up with its THROW (the same intro 0x8020CA98 as the story's; Round38 installs it only with a room)
    function() require("src.colosseum.battle.Box39").install() end,
    function() require("src.colosseum.battle.Catch39").install() end,
    function() require("src.colosseum.battle.Catch40").install() end,
    function() require("src.colosseum.battle.Cure44").install() end,
    function() require("src.colosseum.battle.Hyper45").install() end,
    function() require("src.colosseum.battle.Nature46").install() end,
    function() require("src.colosseum.battle.Items47").install() end,
    function() require("src.colosseum.battle.Stats47").install() end,
    function() require("src.colosseum.front.FrontBattle").install() end,
    function() require("src.colosseum.battle.fx.Fx1").install() end,
    function() require("src.colosseum.battle.Held50").install(BA) end, -- r50: held items in battle (battle/Held50)
    function() require("src.colosseum.runmodes.Shiny1").installDisplay() end, -- shiny: a shiny team POKeMON's look in Battle Mode
    function() require("src.colosseum.battle.FixCore1").install(BA) end, -- fixcore1: KO choice before the send-out, snag ball / box, Transform (battle/FixCore1)
  }
  for _, fn in ipairs(list) do pcall(fn) end
end

-- the field stand-in a battle draws with (what BattleApp / FieldActor / GameUi read)
function BM:fieldStandIn()
  local fe = self.fe
  local f = { cache = fe.cache, index = fe.pf.index, texCache = fe.pf.texCache, flags = nil, battleMode5 = true }
  function f.layout()
    local w, h = love.graphics.getDimensions()
    local u = math.max(0.75, math.min(w, h) / 720)
    return { w = w, h = h, u = u, top = 0, view = { x = 0, y = 0, w = w, h = h } }
  end
  return f
end

-- a trainer's POKeMON as party members (BATTLE NOW's own team)
local function trainerParty(tables, tid)
  local tr = tables and tables.trainers and tables.trainers[tid]
  if not tr then return nil end
  local out = {}
  for j = 0, 5 do
    local m = tables.mons[tr.first + j]
    if m then out[#out + 1] = { species = m.sp, level = m.lv, moves = copy(m.moves), nature = m.nature } end
  end
  return #out > 0 and out or nil
end
BM.trainerParty = trainerParty

function BM:startBattle()
  if require("src.colosseum.front.Vs10").begin(self) then return end -- front r10: the VS card (window 0xBA) first
  local cfg = self.cfg
  BM.installBattle()
  local BA = require("src.colosseum.battle.BattleApp")
  self.f = self.f or self:fieldStandIn()
  local f = self.f
  local d = BA.data(f)
  if not d then BM.stats.errors = BM.stats.errors + 1; return self:message("The battle data is missing (re-import the disc).") end
  local foe, party
  if cfg.mode == BM.MODE.NOW then
    foe = cfg.foe
    party = trainerParty(d.tables, cfg.mine)
  else
    foe = cfg.mode == BM.MODE.MT_BATTLE and BM.mtTrainer(self.doc, cfg.style, cfg.round) or BM.colosseumTrainer(self.doc, cfg.colo, cfg.style, cfg.round)
    party = copy(self:registered() or {})
    for _, m in ipairs(party) do if m.max then m.hp = m.max end; m.status = nil end -- RECONSTRUCTED: full health every round
    do local okH, H54 = pcall(require, "src.colosseum.field.Heal54"); if okH then for _, m in ipairs(party) do H54.mon(m) end end end -- story54: the team copy is healed by 0x8012086C (0x8006A990 / 0x8006AABC): HP, status AND PP
  end
  if not (foe and party and #party > 0) then BM.stats.errors = BM.stats.errors + 1; return self:message("This battle has no opponent in the disc's tables.") end
  local id = 0x20A + (cfg.style == 1 and 1 or 0) -- 0x80069C0C: battle row 0x20A + the style
  local stage = BM.field(self.online10, cfg.mode, cfg.colo, cfg.round)
  -- the battle row's opponents / field for this battle only (the game writes them into the row the same way)
  local battles = d.tables and d.tables.battles or {}
  local oldB, oldR = battles[id], d.b18.battles and d.b18.battles[id]
  battles[id] = { sides = { 1, foe } }
  d.b18.battles = d.b18.battles or {}
  local row = copy(oldR or {})
  if stage then row.field = stage end
  if cfg.style == 1 then row.style = 1 else row.style = row.style or 0 end
  d.b18.battles[id] = row
  local me = self
  local unpick12 = require("src.colosseum.front.Pick12").wrapFoe(self); party = require("src.colosseum.front.Pick12").party(self, party) -- front r12: both sides' picked members in the picked order
  local okN, b, err = pcall(BA.new, f, id, { party = party, seed = love.math.random(1, 0x7FFFFFFF), onDone = function(result, battle) me:battleDone(result, battle) end })
  battles[id], d.b18.battles[id] = oldB, oldR
  if unpick12 then unpick12() end; self._pick12result = nil -- front r12
  if not okN or not b then
    BM.stats.errors = BM.stats.errors + 1
    BM.stats.lastError = tostring(okN and err or b)
    return self:message("The battle could not start: " .. tostring(okN and err or b))
  end
  rawset(b, "_paid25", true) -- no prize money in Battle Mode
  if cfg.myName then pcall(function() b.b.sides[1].name = cfg.myName end) end
  self.battle = b
  pcall(function() require("src.colosseum.battle.fx.Trans9").battleMode(self, b) end) -- fx r9: the battle row's transition (0x80069A60 -> 0x8020DAD0)
  self.post = nil
  self.fe:musicStop()
  pcall(require("src.colosseum.front.BattleMode6").playMusic, self) -- front round 6: the battle row's music (0x80069C0C)
  BM.stats.battles = BM.stats.battles + 1
  BM.stats.lastBattle = { id = id, foe = foe, stage = stage, style = cfg.style, mode = cfg.mode, round = cfg.round, double = b.b and b.b.double }
end

function BM:battleDone(result, b)
  if require("src.colosseum.front.Res11").begin(self, result, b) then return end -- front r11: the results card (window 0xBA mode 1) first
  self.vs10 = nil -- front r10: the VS card's background goes with the battle
  local perfect = result == "won" and require("src.colosseum.front.BattleMode6").perfect(b)
  pcall(b.release, b)
  self.battle = nil
  local cfg = self.cfg
  self.fe:music(self.fe.SND.TOP_MUSIC)
  if result == "won" then BM.stats.won = BM.stats.won + 1 else BM.stats.lost = BM.stats.lost + 1 end
  BM.stats.lastResult = result
  if cfg.mode == BM.MODE.NOW then return end
  -- front round 6: the challenge after a battle (0x80063060, BattleMode6's header)
  local M6 = require("src.colosseum.front.BattleMode6")
  local fe = self.fe
  self.post = true
  local function over()
    -- the run ends / is suspended: back to the mode page 0xAC (0x80063060: r27 = 0xAC)
    cfg.round, cfg.continues, self.post = 0, nil, nil
    while #self.stack > 1 and self:top().page ~= BM.PAGE.SOLO do self.stack[#self.stack] = nil end
    self.fe:sound(self.fe.SND.CANCEL)
  end
  if result ~= "won" then
    local left = cfg.continues or 0
    if left <= 0 then return require("src.colosseum.front.BattleMode9").runEnd(self, false, over) end -- front r9: a lost Mt. Battle run -> page 0x105
    local function askContinue()
      self:ask(M6.textv(fe, M6.TEXT.CONTINUE_LEFT, { [0x30] = left }), function(yes)
        if yes then
          cfg.continues = left - 1
          M6.stats.continuesUsed = M6.stats.continuesUsed + 1
          self:startBattle()
        else
          self:ask(fe:text(M6.TEXT.QUIT_SURE), function(sure) if sure then over() else askContinue() end end, true)
        end
      end)
    end
    return askContinue()
  end
  local B9 = require("src.colosseum.front.BattleMode9")
  pcall(B9.afterWin, self) -- front r9: the coupons a win earns (0x8025D164)
  if cfg.mode == BM.MODE.MT_BATTLE then
    self.save.mtBest = math.max(self.save.mtBest or 0, cfg.round + 1)
    BM.writeSave(self.save)
    if cfg.round + 1 >= BM.MT_ROUNDS then return B9.runEnd(self, true, over) end -- front r9
  elseif cfg.round >= M6.FINAL_ROUND then
    BM.champion(self.save, cfg.colo, cfg.style)
    BM.writeSave(self.save)
    return B9.runEnd(self, true, over) -- front r9: "Obtained N POKe COUPONS!" + page 0x105
  end
  local function askNext()
    self:ask(fe:text(M6.TEXT.CONTINUE_BATTLE), function(yes)
      if yes then
        cfg.round = cfg.round + 1
        self:startBattle()
      else
        -- NO: the run is suspended (CONTINUE on the mode page resumes it)
        self.save.suspend = { mode = cfg.mode, colo = cfg.colo, style = cfg.style, round = cfg.round + 1, continues = cfg.continues }
        BM.writeSave(self.save)
        over()
      end
    end)
    if self.msg then self.msg.win = M6.WIN_CONTINUE end -- front r7: the game's window 0xEC for this choice
  end
  if perfect then
    cfg.continues = (cfg.continues or 0) + 1
    M6.stats.perfect = M6.stats.perfect + 1
    return self:message(fe:text(M6.TEXT.PERFECT), askNext)
  end
  askNext()
end

-- ---- drawing ------------------------------------------------------------------------------------
local WHITE, GOLD = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }

function BM:helpLine()
  local tp = self:top()
  if not tp then return nil end
  local off = BM.HELP[tp.page]
  local sel = tp.sel - 1
  if tp.page == BM.PAGE.STYLE and self.diff then off, sel = BM.HELP_DIFF, self.diff.sel - 1 end
  if not off or not (self.doc and self.doc.help) then return nil end
  if tp.page == BM.PAGE.LIST and sel <= 5 and not self.save.unlock[sel] then return self:text(BM.TEXT.LOCKED_HELP) end
  return self:text(self.doc.help[off + 4 * sel])
end

function BM:titles()
  local m = self.cfg.mode
  if m == BM.MODE.NOW then return self:text(BM.TEXT.TITLE_NOW), nil end
  local page = self:top() and self:top().page
  -- front r9 (0x80070A9C): the rules pages' title - 0x4237 in the colosseum modes, else 0x3D7C + the rule row; no subtitle
  if page == 0xC0 or page == 0xC1 then
    if (self.cfg.mode or 0) == 0 then return self:text(0x4237), nil end
    return self:text(0x3D7C + math.max(0, math.min(5, self.cfg.ruleRow or 2))), nil
  end
  local sub = BM.TEXT.SUB_PAGE[page]
  if page == BM.PAGE.COLO_FIRST then sub = nil elseif not sub then sub = BM.TEXT.SUB[m] end
  return self:text(BM.TEXT.TITLE_COLO), sub and self:text(sub)
end

function BM:drawHelp(help)
  if not help or help == "" then return end
  local he = self.W.doc.elements[2365]
  local x, y = he and he.x or 95, he and he.y or 369
  if self.msg and (self:top() and (self:top().page == BM.PAGE.TEAM or self:top().page == BM.PAGE.NOW_OK)) then
    -- a message over a team page: the bar's own box drawn again over the page (RECONSTRUCTED order)
    for _, i in ipairs({ 2362, 2363, 2364 }) do local e = self.W.doc.elements[i]; local tex, sp = e and self.W:sprite(e.s); if tex and sp then self.ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, e.x, e.y, e.w, e.h) end end
  end
  pcall(require("src.colosseum.front.WinAnim7").elFollow, BM.PAGE.BAR, 2365) -- front r7: follows the help box's slide / fade
  for part in (help .. "\n"):gmatch("([^\n]*)\n") do
    if part ~= "" then self.ui:text(1, part, x, y, { color = WHITE }); y = y + 28 end
  end
  pcall(require("src.colosseum.front.WinAnim7").setFollow, nil) -- front r7
end

-- front round 9: the question tab under the title bar (element callback 0x800706C4, jump table 0x802EE20C): per page
-- a message and a kind - 1: the short tab (pieces 0xEF6-0xEF8, text 0x808), 2: the tall tab (0x937-0x939, text 0xEF9);
-- the middle piece's width = the text's width - 0x20, the right piece after it; element 0x809 is never shown.
-- 0xB1 asks 0x3BFC only when the registered team passes the rules (0x800767B8); 0xBC keeps the page's under it.
BM.QUESTION = { [0xA8] = { 0x3BE5, 1 }, [0xAF] = { 0x3C2A, 1 }, [0xB5] = { 0x3C1C, 1 }, [0xB0] = { 0x3C52, 1 }, [0xAD] = { 0x3D87, 2 },
  [0xBF] = { 0x3C18, 2 }, [0xC2] = { 0x3C1A, 2 }, [0xB2] = { 0x3C5A, 2 }, [0xEB] = { 0x4402, 2 }, [0xB9] = { 0x3D32, 1 },
  [0xCC] = { 0x3BFC, 2 }, [0xD7] = { 0x44C7, 2 } }
BM.QTAB = { [1] = { left = 0xEF6, mid = 0xEF7, right = 0xEF8, text = 0x808 }, [2] = { left = 0x937, mid = 0x938, right = 0x939, text = 0xEF9 },
  never = 0x809 }
function BM:question()
  local tp = self:top()
  local page = tp and tp.page
  if page == BM.PAGE.TEAM then
    local ok, why = pcall(function() return require("src.colosseum.front.BattleMode6").check(self, self:registered() or {}) end)
    if ok and why == nil and self:registered() then return 0x3BFC, 2 end
    return nil
  end
  local q = page and BM.QUESTION[page]
  if q then return q[1], q[2] end
  return nil
end

function BM:drawBar(help)
  local W, ui = self.W, self.ui
  local title, sub = self:titles()
  -- front r9: the question tab (0x800706C4) and the subtitle (drawn below, condensed)
  local qmsg, qkind
  if BM.QUESTION_OFF ~= true then qmsg, qkind = self:question() end
  local qtext = qmsg and self:text(qmsg) or nil
  local skip, els = { [BM.QTAB.never] = true }, {}
  for k, t in pairs(BM.QTAB) do
    if type(t) == "table" and (k ~= qkind or not qtext or qtext == "") then skip[t.left], skip[t.mid], skip[t.right], skip[t.text] = true, true, true, true end
  end
  local qt = qkind and BM.QTAB[qkind]
  if qt and qtext and qtext ~= "" then
    local E = W.doc.elements
    local m, r = E[qt.mid], E[qt.right]
    local w = math.max(1, ui:textWidth(1, qtext) - 0x20)
    if m and m.w ~= 0 then els[qt.mid] = { x = m.x + (w - m.w) / 2, y = m.y, sx = w / m.w, sy = 1, r = 255, g = 255, b = 255, a = 255 } end
    if r and m then els[qt.right] = { x = m.x + w, y = r.y, r = 255, g = 255, b = 255, a = 255 } end
  end
  W:drawWindow(ui, BM.PAGE.BAR, { skip = skip, els = els })
  if qt and qtext and qtext ~= "" then
    local A7q = require("src.colosseum.front.WinAnim7")
    local te2 = W.doc.elements[qt.text]
    A7q.elFollow(BM.PAGE.BAR, qt.text)
    if te2 then ui:text(1, qtext, te2.x, te2.y + (te2.h - ui:lineHeight(1)) / 2, { color = WHITE }) end
    A7q.setFollow(nil)
  end
  -- the title: shrunk to end before the subtitle's line (the port's font is wider than the game's)
  local te, se = W.doc.elements[2203], W.doc.elements[2366]
  local A7 = require("src.colosseum.front.WinAnim7")
  A7.elFollow(BM.PAGE.BAR, 2203) -- front r7: the title follows its bar element's slide / fade (0x80070318)
  if title and te then
    local room = (sub and se) and (se.x - te.x - 12) or 520
    local tw = ui:textWidth(1, title)
    local sc = tw > room and room / tw or 1
    local g = love.graphics
    g.push(); g.translate(te.x, te.y + (te.h - ui:lineHeight(1)) / 2); g.scale(sc, 1)
    ui:text(1, title, 0, 0, { color = WHITE })
    g.pop()
  end
  if sub and se then -- front r9: the subtitle right-aligned in its element (as Dolphin shows it: its message's small type), condensed to fit
    A7.elFollow(BM.PAGE.BAR, 2366)
    local tw = ui:textWidth(1, sub) * BM.SUB_SCALE
    local sc = tw > se.w and se.w / tw or 1
    local g = love.graphics
    g.push(); g.translate(se.x + se.w - tw * sc, se.y + (se.h - ui:lineHeight(1) * BM.SUB_SCALE) / 2); g.scale(BM.SUB_SCALE * sc, BM.SUB_SCALE)
    ui:text(1, sub, 0, 0, { color = WHITE })
    g.pop()
  end
  A7.elFollow(BM.PAGE.BAR, 2365) -- front r7: the help box's slide / fade
  if help and help ~= "" then
    local he = W.doc.elements[2365]
    local x, y = he and he.x or 95, he and he.y or 369
    for part in (help .. "\n"):gmatch("([^\n]*)\n") do
      if part ~= "" then ui:text(1, part, x, y, { color = WHITE }); y = y + 28 end
    end
  end
  A7.setFollow(nil) -- front r7
end

function BM:drawHand(winId, k)
  local ch = self.W:choices(winId)
  local c = ch and ch[k]
  if not c then return end
  local e = c.e
  local tex, sp = self.W:sprite(e.s2)
  local A7h = require("src.colosseum.front.WinAnim7")
  local bx, by = A7h.cursor(self.W, winId, c.i) -- round 7: the hand's bob (sprite 606's animation 0x186)
  -- front r9: the cursor object's open animation 0x1CA (0x80070D84: alpha 0 -> 1 over 8 frames) when the page opens
  local a = self.shownAt9 and math.max(0, math.min(1, (A7h.frame - self.shownAt9) / 8)) or 1
  if tex and sp then love.graphics.setColor(1, 1, 1, a); self.ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, e.x + bx, e.y + by, e.w, e.h); love.graphics.setColor(1, 1, 1, 1) end
end

-- the colosseum list's labels / picture / Champ! marks (0x8006FEE4)
function BM:listLabel(el)
  local doc = self.doc
  if not (doc and doc.coloRows) then return nil end
  for r = 0, 9 do
    local row = doc.coloRows[r]
    if row and row.el == el.i then
      if r <= 5 and not self.save.unlock[r] then return self:text(BM.TEXT.LOCKED), WHITE, 1, "left" end
      return self:text(row.msg), WHITE, 1, r <= 5 and "left" or nil
    end
  end
end

function BM:drawList(tp)
  local W, ui = self.W, self.ui
  local sel = tp.sel - 1
  local pic = sel >= 0 and sel <= 5 and self.save.unlock[sel] and self.doc and self.doc.coloPics and self.doc.coloPics[sel] or BM.NO_PIC
  local champ = self.save.champ[sel] or {}
  -- the Champ! marks: elements 2396..2401 (menu_058) are the two rows (single over double); shown when won
  local skip = {}
  local champEls = { [2396] = 1, [2397] = 1, [2398] = 1, [2399] = 0, [2400] = 0, [2401] = 0 }
  for i, s in pairs(champEls) do if not champ[s] then skip[i] = true end end
  -- the NO DATA letters over the picture (menu_065_1 rows) only for a locked colosseum (0x8006FEE4 binds the picture)
  if pic ~= BM.NO_PIC then for _, i in ipairs(BM.NO_DATA_EL) do skip[i] = true end end
  W:drawWindow(ui, BM.PAGE.LIST, { skip = skip, els = { [BM.PIC_EL] = { sprite = pic, x = W.doc.elements[BM.PIC_EL].x, y = W.doc.elements[BM.PIC_EL].y, r = 255, g = 255, b = 255, a = 255 } },
    label = function(el) return self:listLabel(el) end })
end

-- the six slots of a team page (windows 0xB1 / 0xCC share the layout: name lines 108 x 18 at x 121 / 291 / 465,
-- y 250 / 312; the header lines at (87, 157) / (87, 187)); the slots' callbacks are not read: RECONSTRUCTED
BM.SLOT_X, BM.SLOT_Y = { 121, 291, 465 }, { 250, 312 }
function BM.slotOf(e)
  if e.w ~= 108 or e.h ~= 18 then return nil end
  for r, y in ipairs(BM.SLOT_Y) do for c, x in ipairs(BM.SLOT_X) do if e.x == x and e.y == y then return (r - 1) * 3 + c end end end
  return nil
end
function BM:teamLabels(team, header)
  local names = {}
  local d = self.f and require("src.colosseum.battle.BattleApp").data(self.f)
  for i, m in ipairs(team or {}) do
    local nm = m.name
    if not nm and d and d.party and d.party.species and d.party.species[m.species] then
      nm = (d.common[d.party.species[m.species].n] or ""):gsub("[%z\1-\31]", "")
    end
    names[i] = { nm or ("#" .. tostring(m.species)), "Lv" .. tostring(m.level or "?") }
  end
  self._slotNames = names
  return function(el)
    local e = el.e
    if header and e.x == 87 and e.y == 157 and header[1] then return header[1], WHITE, 1, "left" end
    if header and e.x == 87 and e.y == 187 and header[2] then return header[2], WHITE, 1, "left" end
    if e.m == 102 or e.m == 103 then return self.W:label(e.m, self.ui, 1) or (e.m == 102 and "YES" or "NO"), WHITE, 1, "left" end
  end
end

function BM:drawTeamPage(tp)
  -- front round 6: the game's windows 0xDA + 0xD6 (BattleMode6); the slots of 0xB1 / 0xCC are not what it shows
  self.f = self.f or self:fieldStandIn()
  local cfg = self.cfg
  local M6 = require("src.colosseum.front.BattleMode6")
  local team, header, rules
  if tp.page == BM.PAGE.NOW_OK then
    local d = require("src.colosseum.battle.BattleApp").data(self.f)
    team = d and trainerParty(d.tables, cfg.mine)
    header = { name = cfg.myName, kind = 0 }
  else
    team = self:registered()
    header = { name = self.save.teamName or self:playerName(), kind = 0 }
    rules = M6.ruleRow(self)
  end
  local sel = (not self.msg) and tp.sel or nil
  M6.drawTeamPage(self, team, header, rules, sel, self.msg ~= nil)
end

-- the registered team's name (the story save's player name; the game keeps the team's own)
function BM:playerName()
  if self._pname then return self._pname end
  local ok, n = pcall(function()
    self.f = self.f or self:fieldStandIn()
    return require("src.colosseum.field.FieldNames").get(self.f).player
  end)
  self._pname = ok and n or "WES"
  return self._pname
end

function BM:draw(L)
  local W, ui, fe = self.W, self.ui, self.fe
  if self.battle then
    local f = self.f
    local ok, err = pcall(self.battle.draw, self.battle, f.layout())
    if not ok then BM.stats.drawError = tostring(err) end
    return true
  end
  if self.vs10 and require("src.colosseum.front.Vs10").draw(self, L) then return true end -- front r10: the VS card
  fe:drawScene(fe.st.bg, fe.CAM.MENU, fe.st.camT, L)
  ui:begin(L)
  local tp = self:top()
  -- front r9: the previous page's windows finish closing first (0x80071344 runs each page modally)
  local w9 = self.wait9
  if w9 then
    local A7w = require("src.colosseum.front.WinAnim7")
    local still = false
    for _, id in ipairs(w9.wins) do if A7w.pending(id) then still = true end end
    w9.n = w9.n + 1
    if still and w9.n < BM.WAIT_CAP then
      ui:finish()
      return true
    end
    self.wait9 = nil
    self.shownAt9 = require("src.colosseum.front.WinAnim7").frame
  end
  if tp then
    local page = tp.page
    local team = page == BM.PAGE.TEAM or page == BM.PAGE.NOW_OK
    local help = self.msg and self.msg.text or (not team and self:helpLine()) or nil
    if self.shop then -- front r9: 0x8005C620 closes window 0xB9 and the bar 0xBE before the exchange runs (only the scene stays)
      pcall(require("src.colosseum.front.BattleMode9").drawShop, self)
      if self.msg and not require("src.colosseum.front.BattleMode9").msgWindow(fe, self.msg.text) then self:drawHelp(self.msg.text) end -- front r9
      ui:finish()
      return true
    end
    self:drawBar(nil) -- window 0xBE opens with the scene, under the pages
    if page == 0xC0 then require("src.colosseum.front.BattleMode9").drawRules(self) -- front r9
    elseif page == 0xAD then require("src.colosseum.front.BattleMode9").drawResume(self, (not self.msg) and tp.sel or nil) -- front r9
    elseif page == BM.PAGE.LIST then self:drawList(tp)
    elseif page == BM.PAGE.TEAM or page == BM.PAGE.NOW_OK then if not self.post then self:drawTeamPage(tp) end -- front r6: after a battle only the messages (the team window closed before it)
    else W:drawWindow(ui, page, {}) end
    if self.diff then
      pcall(require("src.colosseum.front.BattleMode6").drawScanBox, self, 2285) -- front r6: the box under the rows (0x8006C5D8)
      W:drawWindow(ui, BM.PAGE.DIFF, { label = function(el)
        for r = 0, 4 do local row = self.doc and self.doc.diffRows and self.doc.diffRows[r]; if row and row.el == el.i then return self:text(row.msg), WHITE, 1, "left" end end
      end })
      self:drawHand(BM.PAGE.DIFF, self.diff.sel)
    elseif (not self.msg or not self.msg.yesno) and not team and page ~= 0xC0 and page ~= 0xAD and not self.shop then
      self:drawHand(page, tp.sel)
    end
    -- front r9: a message / question shows in the message window 0x10 (0x80106D3C kind 2), the page's help under it
    if self.msg and self.msg.text then
      self:drawHelp(self:helpLine())
      if not require("src.colosseum.front.BattleMode9").msgWindow(fe, self.msg.text) then self:drawHelp(help) end
    else
      self:drawHelp(help)
    end
    if self.msg and self.msg.yesno and not (self.msg.win == 0xEC and require("src.colosseum.front.BattleMode6").drawContinue(self, self.msg.sel)) then fe:drawAsk({ text = "", yesno = true, x = 0x3C, y = 0x9E, sel = self.msg.sel }) end -- front r7: 0xEC
  end
  ui:finish()
  return true
end

-- ---- input --------------------------------------------------------------------------------------
function BM:action(a)
  local fe = self.fe
  if self.battle then return end
  if self.vs10 and not self.vs10.after then return require("src.colosseum.front.Vs10").action(self, a) end -- front r10: the VS card
  if self.wait9 then return end -- front r9: no input while the previous page closes
  local msg = self.msg
  if msg then
    if msg.yesno and (a == "up" or a == "down") then msg.sel = msg.sel == 1 and 2 or 1; fe:sound(fe.SND.CURSOR); return end
    if a == "a" or a == "b" or a == "start" then
      self.msg = nil
      fe:sound(a == "b" and fe.SND.CANCEL or fe.SND.DECIDE)
      if msg.yesno and msg.onAnswer then msg.onAnswer(a ~= "b" and msg.sel == 1) end
      if not msg.yesno and msg.onDone then msg.onDone() end
    end
    return
  end
  local dirs = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  if self.shop then return require("src.colosseum.front.BattleMode9").shopAction(self, a) end -- front r9
  if self:top() and self:top().page == 0xC0 then if a == "a" or a == "b" or a == "start" then self:pop() end return end -- front r9: read only
  if self.diff then
    local n = #(self.W:choices(BM.PAGE.DIFF) or {})
    if a == "up" or a == "down" then self.diff.sel = clamp(self.diff.sel + (a == "up" and -1 or 1), 1, math.max(1, n)); fe:sound(fe.SND.CURSOR)
    elseif a == "a" or a == "start" then self:chooseDiff(self.diff.sel)
    elseif a == "b" then self.diff = nil; fe:sound(fe.SND.CANCEL) end
    return
  end
  local tp = self:top()
  if not tp then return end
  if dirs[a] then
    local rects = {}
    for k, el in ipairs(self.W:choices(BM.choiceWindow(tp.page)) or {}) do rects[k] = { x = el.e.x, y = el.e.y, w = el.e.w, h = el.e.h } end
    local n = fe.neighbour(rects, tp.sel, dirs[a][1], dirs[a][2], require("src.colosseum.front.Cursor6").mode(self.W:window(BM.choiceWindow(tp.page))) == 2)
    if n ~= tp.sel then tp.sel = n; fe:sound(fe.SND.CURSOR) end
  elseif a == "a" or a == "start" then self:choose(tp.sel)
  elseif a == "b" then self:pop() end
end

-- the window whose entries a page's cursor walks (front round 6: the team pages run window 0xD6)
function BM.choiceWindow(page)
  if page == 0xAD then return 0xD6 end -- front r9: CONTINUE's window 0xD6
  if page == BM.PAGE.TEAM or page == BM.PAGE.NOW_OK then return require("src.colosseum.front.BattleMode6").WIN_YESNO end
  return page
end

function BM:keypressed(key)
  if self.battle then return self.battle:keypressed(key) end
  return false
end
function BM:gamepadpressed(btn)
  if self.battle then return self.battle:gamepadpressed(btn) end
  return false
end

function BM:update(dt)
  if self.vs10 and not self.battle and require("src.colosseum.front.Vs10").update(self, dt) then return end -- front r10: the VS card
  if self.battle then
    local ok, err = pcall(self.battle.update, self.battle, dt)
    if not ok then
      BM.stats.errors = BM.stats.errors + 1
      BM.stats.lastError = tostring(err)
      local b = self.battle
      self.battle = nil
      pcall(b.release, b)
      self:message("The battle stopped: " .. tostring(err))
    end
    pcall(function() require("src.colosseum.ColosseumAudio").update() end)
  end
end

return BM
