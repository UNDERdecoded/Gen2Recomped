-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE NAME ENTRY (round 31): the game's keyboard screen, from start.dol's code
-- (FORMATS.md "The name entry"). After a purification YES to the nickname
-- question (0x8025E9BC -> 0x80029660 (2, slot)) the game opens scene 0x390
-- (name_entry_menu) whose script runs native 23 (0x80028FBC):
--   * the record 0x803A2068: +0 the name, +0x18 the kind (0 player, 1 partner,
--     2 a party POKeMON, 3 a box), +0x1C the slot, +0x20 "changed";
--   * the kind's row (0x80266DD8, 16 bytes): title message, longest name,
--     default names (a list for kinds 0 / 1 only), model;
--   * window 0x6F (the backdrop, the title bar, the title "\1N's nickname?"
--     with N = the species) and window 0x6E (the keyboard, 0x800281F4): the
--     name starts EMPTY; the loop ends on YES to message 0x2EF6 ("Is M OK?",
--     M = the name, sound 0x440); an empty name (or one space) keeps the old
--     name; then 0x8011DEE4 stores it as the member's nickname.
-- Window 0x6E's input (0x80027D58, the menu pad's pressed / repeat bits):
--   A on the grid adds the character under the cursor (the last one is
--   overwritten when full; the blank key adds a space), sound 0x24; a full
--   name moves the cursor to DONE; A on the right column: row 0 = the other
--   page (0x27), rows 1-2 = BACK (delete the last, 0x25), row 3 = DONE;
--   B deletes the last (0x25); the page button flips the page (0x27); R flips
--   the last character's case through message 0x2EF7's pairs (0x80027960,
--   0x24); START ends. The cursor: column 0..15 (15 = the buttons), row
--   0..3; at column 15 down from row 1 goes to 3 and up from row 2 to 0;
--   each move that changes it plays 0x23.
-- Drawing (the elements' callbacks): the page's four row messages, a
-- character every 27 pixels (centred), rows 35 apart from element 1039; the
-- name every 26 pixels at the name box of the kind's length (7 / 8 / 10:
-- three element sets); the next character shown at the end at alpha
-- 255 * (1 - t); the cursor / the button cursor grow by 0.25 * t and fade by
-- (1 - t) with t a 30-frame saw (0x800280FC); the grid frame and the page
-- button take the page row's colour bytes; the gender mark (1037 / 1038).
-- RECONSTRUCTED: the POKeMON in the backdrop is the summary picture's model
-- (field/FieldSummary17) in element 3386's box, not the scene's own object;
-- fonts (the messages' font byte is not cached): font 0 for the keys and the
-- name, font 1 for the labels; the keyboard's keys (port: arrows / WASD, A =
-- Enter / Space / Z, B = Esc / Backspace / X, page = Tab / Q, R = E /
-- PageDown, START = M; pad: A B X R start, D-pad).

local M = {}

M.WIN_BG, M.WIN_KEYS = 0x6F, 0x6E
-- the kinds' rows (0x80266DD8): title message, longest name
M.KIND = { [0] = { title = 0x2EED, max = 7 }, [1] = { title = 0x2EED, max = 7 }, [2] = { title = 0x2EEE, max = 10 }, [3] = { title = 0x2EEF, max = 8 } }
-- the pages (0x80266E18, 0x18 bytes): colour bytes, the page's name, its four rows
M.PAGES = {
  { color = { 0x0B, 0x57, 0x02 }, name = 0x2EF0, rows = { 0x2F04, 0x2F05, 0x2F06, 0x2F07 } },
  { color = { 0x02, 0x3C, 0x57 }, name = 0x2EF1, rows = { 0x2F08, 0x2F09, 0x2F0A, 0x2F0B } },
}
M.MSG = { SPACE = 0x2EF9, BLANK = 0x2EFC, CASES = 0x2EF7, ASK = 0x2EF6, RHINT = 0x2EF5, BACK = 0x2EF4, DONE = 0x2EF3 }
M.CODE_NAME, M.CODE_SPECIES = 0x4D, 0x4E
M.SND = { MOVE = 0x23, TYPE = 0x24, DELETE = 0x25, PAGE = 0x27, ASK = 0x440 }
M.COLS, M.BUTTONS = 15, 15          -- grid columns 0..14, column 15 = the buttons
M.CELL_W, M.CELL_H, M.NAME_W = 27, 35, 26
M.SAW = 1 / 30                      -- 0x800280FC: t += 1/30 per frame, wraps at 1
M.HINT_COLOR = { 0x50 / 255, 0x91 / 255, 0x00 / 255 } -- 0x80027740: 0x509100xx
M.BUTTON_EL = { [0] = 1034, 1035, 1035, 1036 }        -- r2 - 0x7D78: the button cursor per row
-- the name box element sets by the longest name: frame, underscores, the moving underscore, the text
M.NAMEBOX = {
  [7] = { frame = { 1023, 1024, 1025, 1026, 1027 }, under = { 1028, 1029, 1030, 1031, 1032, 4800, 4799 }, cur = 1033, text = 1040 },
  [8] = { frame = { 1045, 1046, 1047, 1048, 1049 }, under = { 1057, 1056, 1055, 1054, 1053, 1052, 1051, 1050 }, cur = 1058, text = 1059 },
  [10] = { frame = { 4801, 4802, 4803, 4804, 4805 }, under = { 4815, 4814, 4813, 4812, 4811, 4810, 4809, 4808, 4806, 4807 }, cur = 4816, text = 4817 },
}
M.EL = { GRID = 1039, CURSOR = 1022, GRIDFRAME = 1007, PAGEBTN = 1008, LABELS = { 1041, 1042, 1043 }, HINT = 1044,
  TITLE = 1006, MALE = 1037, FEMALE = 1038, MODEL = 3386 }
M.stats = { opened = 0, typed = 0, deleted = 0, pages = 0, cases = 0, asked = 0, named = 0, kept = 0 }

-- ---- characters (UTF-8 <-> lists) ---------------------------------------------------------
function M.chars(s)
  local out = {}
  for c in (s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out + 1] = c end
  return out
end

local function plain(s) -- a message without its control codes (\1 + one byte)
  return (s or ""):gsub("\1.", ""):gsub("[%z\2-\31]", "")
end

-- ---- the state machine (no love.* here: tests drive it) -----------------------------------
local E = {}
E.__index = E

-- text(id) -> the message (raw); sound(id); m: the member; done(changed, name)
function M.new(opts)
  local k = M.KIND[opts.kind or 2] or M.KIND[2]
  local self = setmetatable({ kind = opts.kind or 2, max = k.max, title = k.title, text = opts.text, sound = opts.sound or function() end,
    old = opts.old or "", name = {}, page = 0, col = 0, row = 0, t = 0, phase = "keys", done = opts.done }, E)
  self.rows = {}
  for p = 1, 2 do
    self.rows[p] = {}
    for r = 1, 4 do self.rows[p][r] = M.chars(plain(self.text(M.PAGES[p].rows[r]))) end
  end
  self.space = M.chars(plain(self.text(M.MSG.SPACE)))[1] or " "
  self.blank = M.chars(plain(self.text(M.MSG.BLANK)))[1]
  self.pairs = M.chars(plain(self.text(M.MSG.CASES)))
  M.stats.opened = M.stats.opened + 1
  return self
end

-- the character under the cursor (nil on the buttons / past a row's end)
function E:keyAt(col, row)
  col, row = col or self.col, row or self.row
  if col >= M.BUTTONS then return nil end
  local r = self.rows[self.page + 1] and self.rows[self.page + 1][row + 1]
  return r and r[col + 1] or nil
end

function E:nameString() return table.concat(self.name) end

-- add a character (the last one is replaced when full)
function E:add(c)
  local n = #self.name
  if n >= self.max then n = self.max - 1 end
  self.name[n + 1] = c
  for i = n + 2, #self.name do self.name[i] = nil end
  M.stats.typed = M.stats.typed + 1
  self.sound(M.SND.TYPE)
end

function E:delete()
  if #self.name == 0 then return false end
  self.name[#self.name] = nil
  M.stats.deleted = M.stats.deleted + 1
  self.sound(M.SND.DELETE)
  return true
end

function E:flipPage() self.page = (self.page + 1) % 2; M.stats.pages = M.stats.pages + 1; self.sound(M.SND.PAGE) end

-- 0x80027960: a character's case partner through the pairs message (first = form 0, second = form 1)
function E:otherCase(c)
  local p = self.pairs
  for i = 1, #p - 1, 2 do
    if p[i] == c then return p[i + 1] end
    if p[i + 1] == c then return p[i] end
  end
  return c
end

function E:flipCase()
  local n = #self.name
  if n > 0 then self.name[n] = self:otherCase(self.name[n]); M.stats.cases = M.stats.cases + 1 end
  self.sound(M.SND.TYPE)
end

-- A at the cursor (0x80027AA4): true = DONE
function E:select()
  if self.col < M.BUTTONS then
    local c = self:keyAt()
    if not c or c == self.blank then c = self.space end
    self:add(c)
    return false
  end
  if self.row == 0 then self:flipPage(); return false end
  if self.row == 3 then return true end
  self:delete()
  return false
end

function E:move(dc, dr)
  local col, row = self.col, self.row
  if dc ~= 0 then col = math.max(0, math.min(M.BUTTONS, col + dc)) end
  if dr > 0 then
    if col >= M.BUTTONS and row == 1 then row = row + 2 else row = row + 1 end
    row = math.min(3, row)
  elseif dr < 0 then
    if col >= M.BUTTONS and row == 2 then row = row - 2 else row = row - 1 end
    row = math.max(0, row)
  end
  if col ~= self.col or row ~= self.row then self.sound(M.SND.MOVE) end
  self.col, self.row = col, row
end

-- the name the screen settles on: empty / one space -> the old name
function E:result()
  local n = self.name
  if #n == 0 or (#n == 1 and n[1] == self.space) then return self.old, false end
  return self:nameString(), true
end

-- a game button: "a", "b", "page", "r", "start", "up", "down", "left", "right"; returns "done" when the
-- keyboard ends (the caller asks 0x2EF6 then)
function E:press(b)
  if self.phase ~= "keys" then return nil end
  if b == "up" then self:move(0, -1)
  elseif b == "down" then self:move(0, 1)
  elseif b == "left" then self:move(-1, 0)
  elseif b == "right" then self:move(1, 0)
  elseif b == "a" then
    if self:select() then return "done" end
    if #self.name >= self.max then self.col, self.row = M.BUTTONS, 3 end
  elseif b == "b" then self:delete()
  elseif b == "page" then self:flipPage()
  elseif b == "r" then self:flipCase()
  elseif b == "start" then return "done"
  end
  return nil
end

function E:step(frames)
  for _ = 1, frames or 1 do
    self.t = self.t + M.SAW
    if self.t >= 1 then self.t = self.t - 1 end
  end
end

M.Entry = E

-- ---- the field overlay ----------------------------------------------------------------------
local function audio(id) pcall(function() require("src.colosseum.ColosseumAudio").play(id) end) end

M.KEYMAP = { up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
  ["return"] = "a", space = "a", z = "a", kpenter = "a", escape = "b", backspace = "b", x = "b",
  tab = "page", q = "page", e = "r", pagedown = "r", m = "start" }
M.PADMAP = { a = "return", b = "escape", x = "tab", rightshoulder = "e", start = "m", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" }

-- open the screen for party member m (kind 2); done(changed) once the name is settled
function M.open(f, m, done)
  local W = require("src.colosseum.field.GameWindows").get(f)
  local function text(id) return W and W:text(id) or nil end
  local e = M.new({ kind = 2, text = text, sound = audio, old = m.name or "", done = done })
  e.f, e.m = f, m
  e.hold = { f = f }
  M.hookField(f)
  f.name31 = e
  return e
end

-- the question lives in name_entry_menu's text (not the room's / the common table the field's text box
-- reads): it is added to the box's common table once
function M.ensureText(f, id)
  local ev = f and f.events
  if not (ev and f.cache) then return end
  if ev.common == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/common.lua")
    ev.common = ok and type(v) == "table" and v or false
  end
  if ev.common and ev.common[id] == nil then
    local W = require("src.colosseum.field.GameWindows").get(f)
    local s = W and W:text(id)
    if s then ev.common[id] = s end
  end
end

function M.finish(f, e)
  local name, changed = e:result()
  local ev = f.events
  audio(M.SND.ASK)
  M.stats.asked = M.stats.asked + 1
  e.phase = "ask"
  ev.msgCodes = { [M.CODE_NAME] = name }
  local function after(pick)
    if pick == 0 then
      e.phase = "done"
      f.name31 = nil
      if changed then e.m.name = name; e.m.nickname = true; M.stats.named = M.stats.named + 1 else M.stats.kept = M.stats.kept + 1 end
      if e.done then e.done(changed, name) end
    else
      e.phase = "keys" -- NO: back to the keyboard, the name kept (kind 2 loops until YES)
    end
  end
  M.ensureText(f, M.MSG.ASK)
  if not ev:openText(M.MSG.ASK, nil, function() ev:openChoice(after) end) then after(0) end
end

function M.key(f, key)
  local e = f.name31
  if not e then return false end
  local ev = f.events
  if ev and (ev.box or ev.choiceBox) then return ev:keypressed(key) end
  local b = M.KEYMAP[key]
  if b and e:press(b) == "done" then M.finish(f, e) end
  return true
end

-- dinv1: a tap (640 x 480 space): a key = cursor there + A; a button = that
-- button + A; while the question is up, a tap answers it (A)
function M.tap(f, x, y)
  local e = f and f.name31
  if not e then return false end
  local ev = f.events
  if ev and (ev.box or ev.choiceBox) then return M.key(f, "return") end
  local h = e.hit
  if not h then return true end
  for r2, b in pairs(h.btn) do
    if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then
      e.col, e.row = M.BUTTONS, r2
      return M.key(f, "return")
    end
  end
  if h.x0 then
    local c, r = math.floor((x - h.x0) / h.cw), math.floor((y - h.y0) / h.ch)
    if c >= 0 and c < M.BUTTONS and r >= 0 and r <= 3 and e:keyAt(c, r) then
      e.col, e.row = c, r
      return M.key(f, "return")
    end
  end
  return true
end

-- dinv1: a typed character (a PC keyboard's text input): found on either page
-- (either case) and added
function M.typeChar(f, ch)
  local e = f and f.name31
  if not (e and e.phase == "keys" and type(ch) == "string") then return false end
  local ev = f.events
  if ev and (ev.box or ev.choiceBox) then return false end
  for _, want in ipairs({ ch, ch:upper(), ch:lower() }) do
    for p = 1, 2 do
      for r = 1, 4 do
        for c, x in ipairs(e.rows[p][r] or {}) do
          if x == want and x ~= " " then
            if #e.name < e.max then e:add(x) end
            return true
          end
        end
      end
    end
  end
  if ch == " " or ch == "_" then if #e.name < e.max then e:add(e.space) end return true end
  return false
end

-- RECONSTRUCTED: the texture of the same archive whose size is exactly the sprite's (else nil)
function M.tileFor(ui, sp)
  local own = ui.doc.textures[sp.t]
  if not own or (own.w == sp.w and own.h == sp.h) then return nil end
  for name, t in pairs(ui.doc.textures) do
    if name ~= sp.t and t.archive == own.archive and t.w == sp.w and t.h == sp.h then return name end
  end
  return nil
end

-- drawing: window 0x6F then 0x6E in the 640 x 480 space
function M.draw(f, L)
  local e = f.name31
  if not e then return end
  local g = love.graphics
  local ui = require("src.colosseum.field.GameUi").get(f)
  local W = require("src.colosseum.field.GameWindows").get(f)
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  if not (ui and W) then return end
  local M28 = require("src.colosseum.field.Mail28")
  local drawEl, textIn = M28.drawEl, M28.textIn
  local white = { 1, 1, 1, 1 }
  local byId = {}
  for _, id in ipairs({ M.WIN_BG, M.WIN_KEYS }) do for _, el in ipairs(W:elements(id)) do byId[el.i] = el.e end end
  local function el(i) return byId[i] end
  local box = M.NAMEBOX[e.max] or M.NAMEBOX[10]
  local mine = {}
  for _, set in pairs(M.NAMEBOX) do for _, list in pairs(set) do
    if type(list) == "table" then for _, i in ipairs(list) do mine[i] = set end else mine[list] = set end
  end end
  local skip = { [M.EL.GRID] = true, [M.EL.CURSOR] = true, [M.EL.TITLE] = true, [M.EL.MALE] = true, [M.EL.FEMALE] = true, [M.EL.HINT] = true,
    [1034] = true, [1035] = true, [1036] = true, [1008] = true, [1009] = true, [1010] = true, [M.EL.GRIDFRAME] = true }
  for _, i in ipairs(M.EL.LABELS) do skip[i] = true end
  local t = e.t
  ui:begin(L)
  -- window 0x6F: tiles, the title bar, the title
  local bgTex = W:windowTexture(M.WIN_BG)
  for _, x in ipairs(W:elements(M.WIN_BG)) do
    if not skip[x.i] and x.e.s and x.e.s > 0 then
      -- the backdrop tile: its sprite row names menu_014 at 0,0 with the size of the archive's other
      -- picture (menu_017, the tile) - one of the rows whose file word differs (FORMATS "Sprite rows")
      local sp = W.doc.sprites[x.e.s]
      local alt = sp and sp.x == 0 and sp.y == 0 and M.tileFor(ui, sp)
      if alt then
        g.setColor(1, 1, 1, (x.e.a or 255) / 255)
        ui:drawRect(alt, 0, 0, sp.w, sp.h, x.e.x, x.e.y, x.e.w, x.e.h)
      else drawEl(W, ui, x.e, 1, bgTex) end
    end
  end
  if e.drawModel then pcall(e.drawModel) end -- story60: the player's / partner's character (front/Name60, element 3385)
  -- the member (RECONSTRUCTED: the summary picture's model in element 3386's box)
  local me = el(M.EL.MODEL)
  if me and e.m then
    local S17 = require("src.colosseum.field.FieldSummary17")
    local ok, st = pcall(S17.view, e.hold, e.m)
    if ok and st and st.model and st.cam then
      local okr, cv = pcall(S17.render, st, me.w, math.floor(me.w * S17.RT_H / S17.RT_W))
      if okr and cv then g.setColor(1, 1, 1, 1); g.draw(cv, me.x, me.y) end
    end
  end
  local te = el(M.EL.TITLE)
  if te then
    local W30 = require("src.colosseum.field.Evo30")
    local sp = e.m and W30.speciesName(f, e.m.species) or ""
    local s = plain((W:text(e.title) or ""):gsub("\1N", sp))
    if e.titleText then s = e.titleText end -- dinv1: a port caller's own question (the Discord SEARCH)
    ui:text(1, s, te.x, te.y, { color = white })
  end
  -- window 0x6E
  local tex = W:windowTexture(M.WIN_KEYS)
  for _, x in ipairs(W:elements(M.WIN_KEYS)) do
    local set = mine[x.i]
    if set then
      if set == box then
        if x.i == box.cur then
          local n = math.min(#e.name, e.max - 1)
          drawEl(W, ui, x.e, math.max(0, 1 - t), tex, n * M.NAME_W, 0)
        elseif x.i ~= box.text then drawEl(W, ui, x.e, 1, tex) end
      end
    elseif not skip[x.i] then drawEl(W, ui, x.e, 1, tex) end
  end
  local pc = M.PAGES[e.page + 1].color
  local other = M.PAGES[(e.page + 1) % 2 + 1]
  local gf = el(M.EL.GRIDFRAME)
  if gf then drawEl(W, ui, gf, 1, tex, 0, 0, { pc[1] / 255, pc[2] / 255, pc[3] / 255, 1 }) end
  local pb = el(M.EL.PAGEBTN)
  if pb then local oc = other.color; drawEl(W, ui, pb, 1, tex, 0, 0, { oc[1] / 255, oc[2] / 255, oc[3] / 255, 1 }) end
  for _, i in ipairs({ 1009, 1010 }) do local x = el(i); if x then drawEl(W, ui, x, 1, tex) end end
  -- the grid: the page's rows, a character every 27 px (centred), rows 35 apart
  local ge = el(M.EL.GRID)
  if ge then
    for r = 1, 4 do
      for c, ch in ipairs(e.rows[e.page + 1][r] or {}) do
        if ch ~= " " then
          local w = ui:textWidth(0, ch)
          ui:text(0, ch, ge.x + (c - 1) * M.CELL_W + math.floor((M.CELL_W - w) / 2), ge.y + (r - 1) * M.CELL_H, { color = white })
        end
      end
    end
  end
  -- the cursor: grows by 0.25 t, fades by (1 - t); hidden on the buttons
  local ce = el(M.EL.CURSOR)
  if ce and e.col < M.BUTTONS then
    local k = 1 + 0.25 * t
    local cx, cy = ce.x + e.col * M.CELL_W + ce.w / 2, ce.y + e.row * M.CELL_H + ce.h / 2
    local x2 = { s = ce.s, s2 = ce.s2, a = ce.a, x = math.floor(cx - ce.w * k / 2), y = math.floor(cy - ce.h * k / 2), w = math.floor(ce.w * k), h = math.floor(ce.h * k) }
    drawEl(W, ui, x2, 1, tex)
  end
  if e.col >= M.BUTTONS then
    local be = el(M.BUTTON_EL[e.row])
    if be then
      local k = 1 + 0.25 * t
      local x2 = { s = be.s, s2 = be.s2, a = be.a, x = math.floor(be.x + be.w / 2 - be.w * k / 2), y = math.floor(be.y + be.h / 2 - be.h * k / 2), w = math.floor(be.w * k), h = math.floor(be.h * k) }
      drawEl(W, ui, x2, math.max(0, 1 - t), tex)
    end
  end
  do -- dinv1: where the keys / buttons are, for touch (M.tap), in this 640 x 480 space
    local h = { cw = M.CELL_W, ch = M.CELL_H, btn = {} }
    if ce then h.x0, h.y0 = ce.x + ce.w / 2 - M.CELL_W / 2, ce.y + ce.h / 2 - M.CELL_H / 2 end
    for r2, i in pairs(M.BUTTON_EL) do local b = el(i); if b then h.btn[r2] = { x = b.x, y = b.y, w = b.w, h = b.h } end end
    e.hit = h
  end
  -- the button labels: the other page's name, BACK, DONE (bottom-aligned in their boxes)
  local labels = { other.name, M.MSG.BACK, M.MSG.DONE }
  for k2, i in ipairs(M.EL.LABELS) do
    local x = el(i)
    if x then textIn(ui, x, plain(W:text(labels[k2]) or ""), 1, white, "center", 1) end
  end
  local he = el(M.EL.HINT)
  if he then ui:text(1, plain(W:text(M.MSG.RHINT) or ""), he.x, he.y, { color = { M.HINT_COLOR[1], M.HINT_COLOR[2], M.HINT_COLOR[3], 1 } }) end
  -- the gender mark (0x801231A4: 0 -> 1037, 1 -> 1038)
  if e.m and e.m.gender ~= nil then
    local gi = (e.m.gender == 0 or e.m.gender == "M") and M.EL.MALE or ((e.m.gender == 1 or e.m.gender == "F") and M.EL.FEMALE or nil)
    if gi and el(gi) then drawEl(W, ui, el(gi), 1, tex) end
  end
  -- the name, and the next character at the end (alpha 1 - t)
  local ne = el(box.text)
  if ne then
    for i, ch in ipairs(e.name) do
      local w = ui:textWidth(0, ch)
      ui:text(0, ch, ne.x + (i - 1) * M.NAME_W + math.floor((M.CELL_W - w) / 2), ne.y, { color = white })
    end
    local nx = e:keyAt()
    if #e.name < e.max and nx and nx ~= e.blank and e.phase == "keys" then
      local w = ui:textWidth(0, nx)
      ui:text(0, nx, ne.x + #e.name * M.NAME_W + math.floor((M.CELL_W - w) / 2), ne.y, { color = { 1, 1, 1, math.max(0, 1 - t) } })
    end
  end
  ui:finish()
end

function M.hookField(f)
  if f._name31 then return end
  f._name31 = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local function orig(name) return f[name] or F[name] end
  local up, d3, kp, gp = orig("update"), orig("draw3d"), orig("keypressed"), orig("gamepadpressed")
  f.update = function(self, dt, ...)
    local e = self.name31
    if e and not self.battle then
      dt = math.min(dt or 0, 1 / 20)
      e.acc = (e.acc or 0) + dt
      local n = math.floor(e.acc * 60)
      if n > 0 then e.acc = e.acc - n / 60; e:step(n) end
      local ev = self.events
      if ev and ev.box then pcall(ev.updateBox, ev, dt) end
      pcall(require("src.colosseum.ColosseumAudio").update)
      return
    end
    return up(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    if self.name31 and not self.battle then
      local ok, err = pcall(M.draw, self, L)
      if not ok then M.stats.drawError = tostring(err) end
      return
    end
    return d3(self, L, ...)
  end
  f.keypressed = function(self, key, ...)
    if self.name31 and not self.battle then return M.key(self, key) end
    return kp(self, key, ...)
  end
  f.gamepadpressed = function(self, j, b, ...)
    if self.name31 and not self.battle then return M.key(self, M.PADMAP[b] or b) end
    if gp then return gp(self, j, b, ...) end
  end
end

return M
