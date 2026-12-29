-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PC'S POKeMON STORAGE (round 33). Replaces round 32's stopgap (Box32: snags
-- past a full party in a side list).
--
-- From start.dol (FORMATS "The PC's POKeMON storage"):
--   * 0x801347E0 returns the box count (3); 0x801347E8 walks 30 slots per box
--     (0x1E), boxes 0x24A4 bytes apart (a 0x14 head + 30 x 0x138 POKeMON).
--   * the storage code (0x800552D4.. 0x80059034) runs windows by id through
--     0x8010264C: 0x8F the screen (the preview box 11,93 203 x 181 with the
--     member's 3D picture, the name / level rows, the four mark icons, the
--     party panel 231 x 466 with six 66 x 66 frames and their 64 x 64 icon
--     boxes, "PKMN Data" / "Party PKMN" titles, Exit), 0x93 the box (6 x 5
--     slots 64 apart from 246,95; the box name at 414,48), 0x9B the help line,
--     0x9C the action menu (Move / Place / Shift, Summary, Withdraw /
--     Deposit, Mark, Release, Cancel: messages 7029..7036, 7061), 0xA3 the box
--     choice (7040 "Deposit in which BOX?", the box name, arrows), 0xA7 YES /
--     NO (7052 / 7053), 0xA0 the hand cursor.
--   * the lines: 7028 "Do what with <name>?", 7037 the party is full, 7038
--     holding a POKeMON, 7041 the box is full, 7056 the last POKeMON, 7057 /
--     7058 / 7059 release, 7060 a Shadow POKeMON cannot be released; box
--     names = 13001 ("BOX" + the number).
-- RECONSTRUCTED (the callbacks that draw the slots are not read): a slot
-- shows the member's face picture (the battle HUD's face, 42 x 42) in its
-- 64 x 64 box; the preview is the summary picture's model; the hand sits
-- on the slot's top-left; the panel's slide and the windows' animations are
-- not played; Summary opens the field summary for party members only; Mark
-- is not ported (the line says so).
--
-- The boxes are saved in their own small file next to the field state
-- (colosseum_pc33.lua), as the PC's items are (round 17). Box32's side list
-- (st.box19, a snag made with six in the party) is moved into the first
-- free slots on load and before every save - the game sends such a snag to
-- the PC.

local M = {}
M.BOXES, M.SLOTS, M.COLS = 3, 30, 6
M.FILE = "colosseum_pc33.lua"
M.WIN = { SCREEN = 0x8F, BOX = 0x93, HELP = 0x9B, MENU = 0x9C, PICK = 0xA3, YESNO = 0xA7, HAND = 0xA0 }
M.EL = {
  PREVIEW = 3380, NAME = 1577, LEVEL = 1578, GENDER = 1579, SPECIES = 1580, ITEM = 1581,
  PARTY_ICONS = { 2182, 1583, 1584, 1585, 1586, 1587 },
  PARTY_FRAMES = { 1569, 1570, 1571, 1572, 1574, 1573 },
  PANEL = { 1567, 1568, 1569, 1570, 1571, 1572, 1573, 1574, 1576, 3382, 2182, 1583, 1584, 1585, 1586, 1587 },
  EXIT = 1568, EXIT_TEXT = 1576, LOADING = { 3383, 3384 }, BOXNAME = 1737, HELP = 1796, HAND = 1903,
  MENU_ROWS = { move = 1810, place = 1916, shift = 1917, summary = 1809, withdraw = 1897, deposit = 1808, mark = 1807, release = 4508, cancel = 1806 },
  MENU_CURSOR = { 4511, 1813, 1816, 1819, 1822, 1825 },
  PICK_NAME = 1970, PICK_COUNT = 1969, YES = 2078, NO = 2077, YESNO_CURSOR = { 2081, 2084 },
}
M.MSG = { DO_WHAT = 7028, MOVE = 7029, SUMMARY = 7030, WITHDRAW = 7031, MARK = 7032, CANCEL = 7033, DEPOSIT = 7034,
  PLACE = 7035, SHIFT = 7036, PARTY_FULL = 7037, HOLDING = 7038, WHICH_BOX = 7040, BOX_FULL = 7041, LV = 7042,
  EXIT = 7043, LAST = 7056, RELEASE_ASK = 7057, RELEASED = 7058, BYE = 7059, NO_SHADOW = 7060, RELEASE = 7061,
  YES = 7052, NO = 7053, BOX = 13001 }
M.stats = { opened = 0, withdrawn = 0, deposited = 0, moved = 0, released = 0, migrated = 0, saved = 0, loaded = 0 }

-- ---- the boxes (no love.* here) --------------------------------------------------------------
function M.boxes(st)
  st.pc33 = st.pc33 or {}
  for b = 1, M.BOXES do st.pc33[b] = st.pc33[b] or {} end
  return st.pc33
end

function M.count(st, b)
  local n, box = 0, M.boxes(st)[b]
  for i = 1, M.SLOTS do if box[i] then n = n + 1 end end
  return n
end

function M.firstFree(st, from)
  local bx = M.boxes(st)
  for k = 0, M.BOXES - 1 do
    local b = ((from or 1) - 1 + k) % M.BOXES + 1
    for i = 1, M.SLOTS do if not bx[b][i] then return b, i end end
  end
end

-- Box32's side list (snags past six) into the boxes
function M.migrate(st)
  if not (st and type(st.box19) == "table") then return 0 end
  local n = 0
  local rest = {}
  for _, m in ipairs(st.box19) do
    local b, i = M.firstFree(st, 1)
    if b then M.boxes(st)[b][i] = m; n = n + 1 else rest[#rest + 1] = m end
  end
  st.box19 = #rest > 0 and rest or nil
  M.stats.migrated = M.stats.migrated + n
  return n
end

function M.withdraw(st, b, i)
  local box = M.boxes(st)[b]
  local m = box[i]
  if not m then return false, "empty" end
  st.party = st.party or {}
  if #st.party >= 6 then return false, "full" end
  st.party[#st.party + 1] = m
  box[i] = nil
  M.stats.withdrawn = M.stats.withdrawn + 1
  return true
end

function M.deposit(st, k, b)
  local party = st.party or {}
  local m = party[k]
  if not m then return false, "empty" end
  if #party <= 1 then return false, "last" end
  local box = M.boxes(st)[b]
  for i = 1, M.SLOTS do
    if not box[i] then
      box[i] = m
      table.remove(party, k)
      M.stats.deposited = M.stats.deposited + 1
      return true, i
    end
  end
  return false, "full"
end

function M.release(st, where, b, i)
  local m
  if where == "party" then
    m = (st.party or {})[i]
    if not m then return false, "empty" end
    if #st.party <= 1 then return false, "last" end
    if m.shadow then return false, "shadow" end
    table.remove(st.party, i)
  else
    m = M.boxes(st)[b][i]
    if not m then return false, "empty" end
    if m.shadow then return false, "shadow" end
    M.boxes(st)[b][i] = nil
  end
  M.stats.released = M.stats.released + 1
  return true, m
end

-- a slot: { where = "box", b, i } or { where = "party", i }
local function get(st, s) if s.where == "party" then return (st.party or {})[s.i] end return M.boxes(st)[s.b][s.i] end
local function put(st, s, m)
  if s.where == "party" then
    st.party = st.party or {}
    if m then
      if s.i <= #st.party then st.party[s.i] = m else st.party[#st.party + 1] = m end
    else table.remove(st.party, s.i) end
  else M.boxes(st)[s.b][s.i] = m end
end
M.get, M.put = get, put

-- Move: a member picked up from `from` (it stays there until placed) goes to `to`; a member
-- already at `to` takes its place (Shift)
function M.place(st, from, to, held)
  st.party = st.party or {}
  local party = st.party
  if from.where == to.where and from.i == to.i and from.b == to.b then return true end
  local there = get(st, to)
  if from.where == "party" and to.where == "party" then
    local j = math.min(to.i, #party)
    party[from.i], party[j] = party[j], party[from.i]
  elseif from.where == "party" then
    if not there and #party <= 1 then return false, "last" end
    M.boxes(st)[to.b][to.i] = held
    if there then party[from.i] = there else table.remove(party, from.i) end
  elseif to.where == "party" then
    if not there and #party >= 6 then return false, "full" end
    if there then party[to.i] = held else party[#party + 1] = held end
    M.boxes(st)[from.b][from.i] = there
  else
    M.boxes(st)[to.b][to.i] = held
    M.boxes(st)[from.b][from.i] = there
  end
  M.stats.moved = M.stats.moved + 1
  return true
end

-- ---- the screen's state machine (no love.* here: tests drive it) ---------------------------
local E = {}
E.__index = E

-- opts: st (the field state), text(id) -> string, sound(what), save(), summary(partyIndex), close()
function M.new(opts)
  local self = setmetatable({ st = opts.st, text = opts.text or function() return nil end, sound = opts.sound or function() end,
    save = opts.save or function() end, summary = opts.summary, onClose = opts.close or function() end,
    box = 1, area = "box", cur = 1, t = 0 }, E)
  M.boxes(self.st)
  M.migrate(self.st)
  M.stats.opened = M.stats.opened + 1
  return self
end

local function plain(s) return ((s or ""):gsub("\1[%d]", "\0"):gsub("\1.", ""):gsub("[\2-\31]", " ")) end
function E:line(id, name, num)
  local s = self.text(id) or ""
  s = s:gsub("\1([%d])", function(d)
    if d == "2" or d == "6" then return name or "" end
    if d == "4" then return tostring(num or "") end
    return ""
  end)
  return (s:gsub("\1.", ""):gsub("[%z\2-\31]", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
E.plain = plain

function E:boxName(b)
  local s = self:line(M.MSG.BOX, nil, b)
  if not s:find("%d") then s = s .. " " .. tostring(b) end -- a text table that already dropped the variable
  return s
end

function E:slot()
  if self.area == "party" then return { where = "party", i = self.cur } end
  if self.area == "box" then return { where = "box", b = self.box, i = self.cur } end
end

function E:current()
  local s = self:slot()
  return s and get(self.st, s) or nil
end

function E:say(id, name, num) self.msg = self:line(id, name, num) end

function E:menuRows()
  if self.held then return { "place", "summary", "cancel" } end
  local m = self:current()
  local mid = self.area == "party" and "deposit" or "withdraw"
  local rows = { "move", "summary", mid, "mark", "release", "cancel" }
  if m and get(self.st, self:slot()) and self.held then rows[1] = "shift" end
  return rows
end

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local B = { escape = true, backspace = true, x = true }
M.A, M.B = A, B

function E:close()
  if self.held then return false end -- the game keeps the screen while a member is held (7038)
  self.save()
  self.onClose()
  self.closed = true
  return true
end

function E:keypressed(key)
  self.msg = self.msg and self.msgSticky and self.msg or nil
  self.msgSticky = nil
  -- YES / NO (release)
  if self.ask then
    local a = self.ask
    if key == "up" or key == "down" or key == "w" or key == "s" then a.sel = 3 - a.sel; self.sound("move")
    elseif B[key] or (A[key] and a.sel == 2) then self.ask = nil; self.sound("cancel")
    elseif A[key] then self.ask = nil; self.sound("decide"); a.yes() end
    return true
  end
  -- the box choice (Deposit)
  if self.pick then
    local p = self.pick
    if key == "left" or key == "a" then p.b = (p.b - 2) % M.BOXES + 1; self.sound("move")
    elseif key == "right" or key == "d" then p.b = p.b % M.BOXES + 1; self.sound("move")
    elseif B[key] then self.pick = nil; self.sound("cancel")
    elseif A[key] then
      local m = self:current()
      local ok, why = M.deposit(self.st, self.cur, p.b)
      self.pick = nil
      if ok then
        self.sound("decide")
        if self.cur > #(self.st.party or {}) then self.cur = math.max(1, #(self.st.party or {})) end
      elseif why == "full" then self:say(M.MSG.BOX_FULL); self.msgSticky = true; self.sound("error")
      elseif why == "last" then self:say(M.MSG.LAST); self.msgSticky = true; self.sound("error") end
      local _ = m
    end
    return true
  end
  -- the action menu
  if self.menu then
    local mm = self.menu
    local n = #mm.rows
    if key == "up" or key == "w" then mm.sel = (mm.sel - 2) % n + 1; self.sound("move")
    elseif key == "down" or key == "s" then mm.sel = mm.sel % n + 1; self.sound("move")
    elseif B[key] then self.menu = nil; self.sound("cancel")
    elseif A[key] then self:act(mm.rows[mm.sel]) end
    return true
  end
  -- moving the hand
  if self.area == "box" then
    local c, r = (self.cur - 1) % M.COLS + 1, math.floor((self.cur - 1) / M.COLS) + 1
    if key == "left" or key == "a" then
      if c == 1 then self.area, self.cur = "party", 1 else self.cur = self.cur - 1 end
      self.sound("move")
    elseif key == "right" or key == "d" then if c < M.COLS then self.cur = self.cur + 1; self.sound("move") end
    elseif key == "up" or key == "w" then
      if r == 1 then self.area = "header" else self.cur = self.cur - M.COLS end
      self.sound("move")
    elseif key == "down" or key == "s" then if r < M.SLOTS / M.COLS then self.cur = self.cur + M.COLS; self.sound("move") end
    elseif key == "q" or key == "pageup" then self.box = (self.box - 2) % M.BOXES + 1; self.sound("move")
    elseif key == "e" or key == "pagedown" then self.box = self.box % M.BOXES + 1; self.sound("move")
    elseif A[key] then self:pressA()
    elseif B[key] then if self.held then self:say(M.MSG.HOLDING); self.sound("error") else self.sound("cancel"); self:close() end end
    return true
  end
  if self.area == "header" then
    if key == "left" or key == "a" or key == "q" then self.box = (self.box - 2) % M.BOXES + 1; self.sound("move")
    elseif key == "right" or key == "d" or key == "e" then self.box = self.box % M.BOXES + 1; self.sound("move")
    elseif key == "down" or key == "s" then self.area = "box"; self.cur = math.min(self.cur, M.COLS); self.sound("move")
    elseif B[key] then if self.held then self:say(M.MSG.HOLDING); self.sound("error") else self.sound("cancel"); self:close() end end
    return true
  end
  if self.area == "party" then
    -- the party panel: 1..4 the right column, 5..6 the left one, 7 Exit
    local n = 7
    if key == "up" or key == "w" then self.cur = (self.cur - 2) % n + 1; self.sound("move")
    elseif key == "down" or key == "s" then self.cur = self.cur % n + 1; self.sound("move")
    elseif key == "right" or key == "d" then self.area, self.cur = "box", 1; self.sound("move")
    elseif key == "left" or key == "a" then if self.cur <= 4 then self.cur = math.min(6, 5 + (self.cur > 2 and 1 or 0)) end; self.sound("move")
    elseif A[key] then if self.cur == 7 then if self.held then self:say(M.MSG.HOLDING) else self.sound("cancel"); self:close() end else self:pressA() end
    elseif B[key] then if self.held then self:say(M.MSG.HOLDING); self.sound("error") else self.sound("cancel"); self:close() end end
    return true
  end
  return false
end

function E:pressA()
  local m = self:current()
  if self.held then
    local ok, why = M.place(self.st, self.held.from, self:slot(), self.held.m)
    if ok then self.held = nil; self.sound("decide")
    else self:say(why == "full" and M.MSG.PARTY_FULL or M.MSG.LAST); self.msgSticky = true; self.sound("error") end
    return
  end
  if not m then self.sound("error"); return end
  self.menu = { sel = 1, rows = self:menuRows() }
  self:say(M.MSG.DO_WHAT, m.name)
  self.msgSticky = true
  self.sound("decide")
end

function E:act(what)
  local m = self:current()
  local mm = self.menu
  self.menu = nil
  if what == "cancel" then self.sound("cancel"); return end
  if what == "move" or what == "shift" then
    self.held = { m = m, from = self:slot() }
    self.sound("decide")
  elseif what == "place" then self:pressA()
  elseif what == "summary" then
    if self.area == "party" and self.summary then self.sound("decide"); self.summary(self.cur)
    else self.msg = "SUMMARY: party members only (box summary not ported)."; self.msgSticky = true; self.sound("error") end
  elseif what == "withdraw" then
    local ok, why = M.withdraw(self.st, self.box, self.cur)
    if ok then self.sound("decide") else self:say(why == "full" and M.MSG.PARTY_FULL or M.MSG.LAST); self.msgSticky = true; self.sound("error") end
  elseif what == "deposit" then
    if #(self.st.party or {}) <= 1 then self:say(M.MSG.LAST); self.msgSticky = true; self.sound("error")
    else self.pick = { b = self.box }; self:say(M.MSG.WHICH_BOX); self.msgSticky = true; self.sound("decide") end
  elseif what == "mark" then
    self.msg = "MARK: not ported yet."; self.msgSticky = true; self.sound("error")
  elseif what == "release" then
    if m and m.shadow then self:say(M.MSG.NO_SHADOW); self.msgSticky = true; self.sound("error"); return end
    if self.area == "party" and #(self.st.party or {}) <= 1 then self:say(M.MSG.LAST); self.msgSticky = true; self.sound("error"); return end
    self:say(M.MSG.RELEASE_ASK); self.msgSticky = true
    self.ask = { sel = 2, yes = function()
      local ok, gone = M.release(self.st, self.area == "party" and "party" or "box", self.box, self.cur)
      if ok then
        self.msg = self:line(M.MSG.RELEASED, gone.name) .. " " .. self:line(M.MSG.BYE, gone.name)
        self.msgSticky = true
      end
    end }
  end
  local _ = mm
end

M.E = E

-- ---- saving / loading -------------------------------------------------------------------------
local function serialize(v, ind)
  ind = ind or ""
  if type(v) == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) if type(a) == type(b) then return a < b end return type(a) == "number" end)
    local out = { "{" }
    for _, k in ipairs(keys) do
      local kk = type(k) == "number" and ("[%d]"):format(k) or ("[%q]"):format(k)
      out[#out + 1] = ("%s %s=%s,"):format(ind, kk, serialize(v[k], ind .. " "))
    end
    out[#out + 1] = ind .. "}"
    return table.concat(out, "\n")
  elseif type(v) == "string" then return ("%q"):format(v)
  elseif type(v) == "number" or type(v) == "boolean" then return tostring(v) end
  return "nil"
end
M.serialize = serialize

function M.encode(st)
  local doc = { version = 1, boxes = {} }
  for b = 1, M.BOXES do
    local box = M.boxes(st)[b]
    local t = {}
    for i = 1, M.SLOTS do if box[i] then t[i] = box[i] end end
    doc.boxes[b] = t
  end
  return "return " .. serialize(doc)
end

function M.decode(st, src)
  local chunk = type(src) == "string" and loadstring(src)
  if not chunk then return false end
  setfenv(chunk, {})
  local ok, doc = pcall(chunk)
  if not (ok and type(doc) == "table" and type(doc.boxes) == "table") then return false end
  local bx = M.boxes(st)
  for b = 1, M.BOXES do
    bx[b] = {}
    for i, m in pairs(doc.boxes[b] or {}) do
      if type(i) == "number" and i >= 1 and i <= M.SLOTS and type(m) == "table" and type(m.species) == "number" then bx[b][i] = m end
    end
  end
  return true
end

function M.loadInto(shop)
  if not (shop and shop.st) then return end
  shop._pc33 = shop.st
  if love and love.filesystem then
    local ok, src = pcall(love.filesystem.read, M.FILE)
    if ok and src and M.decode(shop.st, src) then M.stats.loaded = M.stats.loaded + 1 end
  end
  M.migrate(shop.st)
end

function M.patchShop(S)
  if not S or S._pc33 then return end
  S._pc33 = true
  local oSave, oLoad, oKey, oDraw, oUpdate, oBusy, oTouch = S.save, S.load, S.keypressed, S.draw, S.update, S.busy, S.touchpressed
  function S:save(...)
    if self.st then M.migrate(self.st) end
    local r = oSave(self, ...)
    if love and love.filesystem and self.st then
      local ok = pcall(love.filesystem.write, M.FILE, M.encode(self.st))
      if ok then M.stats.saved = M.stats.saved + 1 end
    end
    return r
  end
  function S:load(...)
    local r = oLoad(self, ...)
    M.loadInto(self)
    return r
  end
  function S:keypressed(key)
    local scr = self.pc33
    if scr then
      local bag = self.f and self.f.bag
      if bag and bag.ui then return false end -- the summary on top
      scr:keypressed(key)
      if scr.closed then self.pc33 = nil end
      return true
    end
    local u = self.ui
    if u and u.kind == "pc" and u.stage == "main" and u.msel == 1 and A[key] then
      M.open(self)
      return true
    end
    return oKey(self, key)
  end
  function S:touchpressed(L, x, y)
    if self.pc33 then
      local F17 = require("src.colosseum.field.FieldShop17") -- coordfix marttap: beside the on-screen buttons a tap is nothing
      if F17.TAP_ROWS and F17.padUp() then return true end
      return self:keypressed("return")
    end
    return oTouch(self, L, x, y)
  end
  function S:busy(...)
    if self.pc33 then return true end
    return oBusy(self, ...)
  end
  function S:update(dt, ...)
    if self.pc33 then self.pc33.t = self.pc33.t + (dt or 0) end
    return oUpdate(self, dt, ...)
  end
  function S:draw(L)
    if self.pc33 then
      local ok, err = pcall(require("src.colosseum.field.Pc33Draw").draw, self, L, self.pc33)
      if not ok then M.lastError = tostring(err) end
      return
    end
    return oDraw(self, L)
  end
end

-- the storage screen over the PC (the PC menu stays open under it)
function M.open(shop)
  local f = shop.f
  local W
  pcall(function() W = require("src.colosseum.field.GameWindows").get(f) end)
  local function text(id)
    local b = f and f.bag
    local c = shop.common and shop:common() -- the raw lines (the bag's copy drops the variables)
    local s = c and c[id]
    if type(s) ~= "string" then s = b and (b:common(id, nil) or b:pocketText(id, nil)) end
    if type(s) ~= "string" and W then s = W:text(id) end
    return type(s) == "string" and s or nil
  end
  local function sound(what)
    if W then pcall(require("src.colosseum.field.FieldPartyActions").sound, { f = f }, W, M.WIN.SCREEN, what == "error" and "cancel" or what) end
  end
  shop.pc33 = M.new({ st = shop.st, text = text, sound = sound,
    save = function() shop:save() end,
    close = function() end,
    summary = function(k)
      local bag = f and f.bag
      local PA = require("src.colosseum.field.FieldPartyActions")
      if bag then bag.ui = { kind = "summary", mon = k, page = PA.INFO } end
    end })
  return shop.pc33
end

function M.install(scripts, t)
  local S = require("src.colosseum.field.FieldShop")
  M.patchShop(S)
  local shop = scripts and scripts.shop
  if shop and shop.st and shop._pc33 ~= shop.st and shop.loaded then M.loadInto(shop) end
  -- Field22 (round 22) gives the shop its OWN save (an instance field) that calls the class's
  -- save as it was before rounds 32 / 33 patched it: the boxes ride on that one too
  if shop and rawget(shop, "save") and not rawget(shop, "_pc33inst") then
    rawset(shop, "_pc33inst", true)
    local inst = rawget(shop, "save")
    rawset(shop, "save", function(self, ...)
      if self.st then M.migrate(self.st) end
      local r = inst(self, ...)
      if love and love.filesystem and self.st then
        local ok = pcall(love.filesystem.write, M.FILE, M.encode(self.st))
        if ok then M.stats.saved = M.stats.saved + 1 end
      end
      return r
    end)
  end
end

return M
