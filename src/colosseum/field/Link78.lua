-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- story78: THE GBA TRADE DESK AND THE e-READER COUNTERS WITHOUT THE HARDWARE (natives 199, 198, 201, 202, 212).
--
-- FROM CODE (start.dol):
--   * native 199 (0x801C8DD0 -> 0x8001D8E8(1, list, count, x, y)): a list menu of `count` message ids passed by
--     reference (the script's local array); returns the picked row (B: the last row, the scripts' CANCEL).
--     Used by Phenac's trade desk (M1_pc_B1 fn 7: TRADE / INFO / CANCEL, then INFO's topics) and Mt. Battle's
--     rest stops (D2_rest_* / D2_pc_1F). Needs ScriptVM's th.lastRef (one line there).
--   * native 198 (0x80032564): scene 0x394 (floor 916 pokemonchange_menu, the GBA trade). Its main 0x80031B4C
--     polls the GBA link (0x800849B4) in state 0; the lost-link path shows p_exchange 17480 ("The Game Boy
--     Advance system has been disconnected!") and leaves (0x80032078).
--   * native 200 (0x801C89F8; M1_carde_1 fn 9, the registration counter): the conversation in code, spoken as the
--     counter's character (0x80189990): 15201 YES/NO (0x8001E184) -> 15202, the link set up (0x8007B090) and
--     polled (0x8007AB10) -> 15203 / 15204 / 15206 YES/NO -> on a failed link 15234 (try again?) -> ... ->
--     15235 "Please come again!" and 0; a made link ends in 15215 / 15232 / 15233 / 15210 and 1 (the script then
--     opens the VIRTUAL CAPSULE: fn 1 -> native 201).
--   * natives 201 / 202 (0x80035DA0 / 0x80035D70): scene 0x393 (floor 915 carde_menu, the e-Reader) with byte
--     r13 - 0x63E7 = 0 (the VIRTUAL CAPSULE, M1_carde_1 fn 1, after a registration) / 1 (the RECORD screen:
--     the information counter's script (fn 8: its own 15205 menu through native 199) opens it after 15211 when
--     native 220 says there is a record; with none it says 15207 itself).
--   * native 212 (0x80089C10): 1 when the save's e-Reader block (0x80083CFC(0) + 0x4000) is in use - always 0
--     here (no card was ever scanned).
-- RECONSTRUCTED (the scenes' state machines are not traced line by line; the lines and their order are the
-- game's own, picked from the scene's message ids): with no Game Boy Advance on the port,
--   * the trade scene shows 17480 and returns (the desk's script then says its goodbye);
--   * the registration counter (native 200): 15201 (battle?) YES -> 15202, 15203 (ready?) YES -> 15204 (the GBA
--     shows "Access saved data"?) YES -> 15208 "Checking the link..." -> 15234 (communication failure, try
--     again?) YES -> 15203 again; NO anywhere -> 15235 "Please come again!"; returns 0 (not registered);
--   * the capsule (native 201, only after a registration - not reachable offline): 15243 (failure, start again
--     with registration);
--   * the RECORD screen (native 202; only reached with a record): 15552 "There is no BATTLE RECORD." (the
--     scene's own empty-record line).
-- The e-Reader's name is drawn with the game font's "e" glyph at U+03B2: shown as "e" here.
-- Online: story79 wires the desk's TRADE to the port's own link trade when a partner is online (field/TradeDesk79).

local M = {}

M.ON = true
M.CARD_TEXT = "data/generated/colosseum_text/card_e.lua"
M.TRADE_TEXT = "data/generated/colosseum_text/p_exchange.lua"
M.MSG = {
  GBA_LOST = 17480,
  REG_ASK = 15201, REG_LINK = 15202, REG_READY = 15203, REG_START = 15204, CHECKING = 15208, FAIL_RETRY = 15234,
  COME_AGAIN = 15235, CAPSULE_FAIL = 15243,
  NO_RECORD = 15552,
}
M.stats = { menus = 0, trade = 0, card = 0, info = 0, picks = {} }

local function tbl(f, path, key)
  f.link78 = f.link78 or {}
  if f.link78[key] == nil then
    local ok, t = pcall(f.cache.loadLua, f.cache, path)
    f.link78[key] = ok and type(t) == "table" and t or false
  end
  return f.link78[key] or nil
end

-- FieldEvents.openText's fallback: the e-Reader scene's and the trade scene's lines
function M.lookup(ev, id)
  local f = ev and ev.f
  if not (f and id) then return nil end
  local t = tbl(f, M.CARD_TEXT, "card")
  local s = t and t[id]
  if not s then t = tbl(f, M.TRADE_TEXT, "trade"); s = t and t[id] end
  if type(s) == "string" then s = s:gsub("\206\178", "e") end -- U+03B2: the font's e-Reader "e"
  return s
end

-- a menu label: the message's first line without its control codes
function M.label(ev, id)
  local s = M.lookup(ev, id)
  if not s then
    local t = ev:text(ev.f.rec)
    s = t and t[id]
    if not s then
      if ev.common == nil then
        local ok, v = pcall(ev.f.cache.loadLua, ev.f.cache, "data/generated/colosseum_text/common.lua")
        ev.common = ok and type(v) == "table" and v or false
      end
      s = ev.common and ev.common[id]
    end
  end
  if type(s) ~= "string" then return tostring(id) end
  local p = require("src.colosseum.MsgTable").pages(s, {})
  return (p[1] and p[1][1]) or tostring(id)
end

-- the message ids of native 199's list: the array the script passed by reference
function M.listIds(vm, th, first, count)
  local ids = {}
  local r = th and th.lastRef
  for k = 0, math.max(1, count) - 1 do
    local v = (r and vm.get) and vm:get(th, r.t, r.idx + k) or (k == 0 and first) or nil
    ids[#ids + 1] = tonumber(v) or 0
  end
  return ids
end

-- ---- a small flow of lines and questions (each step opens a box; the native's thread waits) ----
local function flow(f, done)
  local ev = f.events
  local F = {}
  function F.say(id, nxt) if not ev:openText(id, nil, nxt) then nxt() end end
  function F.ask(id, yes, no)
    F.say(id, function() ev:openChoice(function(pick) if pick == 0 then yes() else no() end end) end)
  end
  function F.menu(id, rows, cb)
    F.say(id, function()
      local opts = {}
      for i, r in ipairs(rows) do opts[i] = M.label(ev, r) end
      ev.choiceBox = { sel = 1, opts = opts, cb = cb }
    end)
  end
  F.done = done
  return F
end

function M.tradeScene(f, done)
  M.stats.trade = M.stats.trade + 1
  local F = flow(f, done)
  F.say(M.MSG.GBA_LOST, done)
end

function M.cardScene(f, mode, done)
  local m = M.MSG
  local F = flow(f, done)
  local function bye() F.say(m.COME_AGAIN, done) end
  if mode == 0 then
    M.stats.card = M.stats.card + 1
    local ready
    local function check()
      F.say(m.CHECKING, function() F.ask(m.FAIL_RETRY, ready, bye) end)
    end
    ready = function() F.ask(m.REG_READY, function() F.ask(m.REG_START, check, bye) end, bye) end
    F.ask(m.REG_ASK, function() F.say(m.REG_LINK, ready) end, bye)
  elseif mode == 2 then
    M.stats.card = M.stats.card + 1
    F.say(m.CAPSULE_FAIL, done)
  else
    M.stats.info = M.stats.info + 1
    F.say(m.NO_RECORD, done)
  end
end

function M.install(scripts, t)
  if not M.ON then return end
  local f = scripts.f
  local VM = require("src.colosseum.ScriptVM")
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) if t[n] == nil then t[n] = fn; H[n] = true end end
  local function num(v) return type(v) == "number" and v or tonumber(v) or 0 end
  local function wait(vm, th, start)
    start(function() if vm and th then vm:resume(th, 0) end end)
    return VM.block(th, "link78")
  end
  h(199, function(vm, th, a)
    local ev = f.events
    if not ev then return 0 end
    local ids = M.listIds(vm, th, a[2], num(a[3]))
    local opts = {}
    for i, id in ipairs(ids) do opts[i] = M.label(ev, id) end
    M.stats.menus = M.stats.menus + 1
    ev.choiceBox = { sel = 1, opts = opts, cb = function(pick) M.stats.picks[#M.stats.picks + 1] = pick; vm:resume(th, pick or (#opts - 1)) end }
    return VM.block(th, "choice")
  end)
  h(198, function(vm, th) if not f.events then return 0 end return wait(vm, th, function(done)
    local D79 = require("src.colosseum.field.TradeDesk79") -- story79: a link partner online -> the port's own trade
    local okD, took = pcall(D79.open, f, done)
    if not (okD and took) then M.tradeScene(f, done) end
  end) end)
  h(128, function(_, _, a) return require("src.colosseum.field.TradeDesk79").record(f, a) end) -- story79: the menu floor's return place
  h(200, function(vm, th) if not f.events then return 0 end return wait(vm, th, function(done) M.cardScene(f, 0, done) end) end) -- 0: not registered
  h(201, function(vm, th) if not f.events then return 0 end return wait(vm, th, function(done) M.cardScene(f, 2, done) end) end)
  h(202, function(vm, th) if not f.events then return 0 end return wait(vm, th, function(done) M.cardScene(f, 1, done) end) end)
  h(212, function() return 0 end)
  -- native 235 (0x801C766C; the trade desk after its "Is it okay to save?"): the restart place = this room (the
  -- words 5 / 7 / 8, as the PC's SAVE: field/FixCore1.restartHere), then the save (0x801D0748(4, 2, 0)); 1 when
  -- it saved. PORT: the field's own save (FieldShop.save), no save screen.
  h(235, function()
    pcall(function() require("src.colosseum.field.FixCore1").restartHere(scripts) end)
    local shop = scripts.shop
    local ok = shop and pcall(shop.save, shop)
    M.stats.saves = (M.stats.saves or 0) + 1
    return ok and 1 or 0
  end)
  -- native 123 (0x801CB078): how many of the six party slots hold a POKeMON (0x8012AC08 + 0x80123FBC: a
  -- species that reads back from the table) - the trade desk's "at least two" check (17641)
  h(123, function()
    local shop = scripts.shop
    local party = shop and shop.st and shop.st.party or {}
    local n = 0
    for i = 1, 6 do local m = party[i]; if m and (tonumber(m.species) or 0) > 0 then n = n + 1 end end
    return n
  end)
end

return M
