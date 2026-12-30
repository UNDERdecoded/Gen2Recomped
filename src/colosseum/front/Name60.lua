-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PLAYER'S / THE PARTNER'S NAME ENTRY (story round 60), from start.dol:
--
-- NEW GAME (the top menu's loop 0x800210F0, state 5): after YES to 0x3C3A / 0x3C35 the windows 0xAA / 0x7A /
-- 0x7F close, the music fades (0x80165A20), then 0x80029760(0, 0) - the name entry for kind 0 (the player) - and
-- the name goes to the player's record (0x80029638 -> 0x80128E38(0, name)); only then scene 0x3A0 (the opening).
-- Script native 22 is the same 0x80029760 (kind, slot); M1_out fn 6 (Rui out of the bag) calls it with kind 1:
-- the partner's name (stored by 0x8012A450(0, 0x17, record)).
--
-- 0x80029760 fills the record 0x803A2068 (+0x18 kind, +0x1C slot, +0x28 = 1: no fade in) and opens scene 0x390,
-- whose script runs native 23 = 0x80028FBC:
--   * the old name = the kind's first default (0x800FA280 of the row's list[0]);
--   * the backdrop object 0x803A2094 = the kind's character (0x80266E48: 0x00F70400 Wes, 0x00F30400 Rui), placed
--     at element 3385 (kinds 0 / 1 / 3; 3386 for a POKeMON), its motion played;
--   * window 0x6F (the tiles, the title bar, "Your name?" = the kind row's title 0x2EED);
--   * the kind row (0x80266DD8 + 16 x kind: title, longest name 7, default list, count 3): with defaults the loop
--     runs window 0x70 - NEW NAME (element 1068, message 0x2EFD) over the three names (element 1067 / 1066 / 1065
--     <- list[0] / [1] / [2], callbacks 0x800284E4 / 0x80028494 / 0x80028444 through var 0x37 and message 0xCF);
--     the four choosable rows 1069..1072 with the hand (sprite 225); the runner starts on row 0;
--       row 0 (NEW NAME): sound 0x24 -> the keyboard 0x800281F4(record, old, kind, slot, 0);
--       row k: sound 0x440, var 0x4D = the name, message 0x2EF6 ("Is \1M OK?") in the message window + YES / NO
--              (0x8001E074(0, -1, -1, 0): window 0x11 at its home, the cursor on YES); YES ends, NO / B -> the
--              list again; B on the list (-1) -> the list again;
--   * the keyboard (field/Name31's rules; the name starts EMPTY; an empty name / one space = the old name), then
--     sound 0x440 + the same question; with defaults (last argument 0) NO goes back to the LIST (the call returns
--     0), without them (1) only YES leaves;
--   * the end: fade to black (0x801C41C8(3, 0.5) + wait), the backdrop released, window 0x6F closed.
-- The record's name is what the caller stores.
--
-- The port keeps the names in colosseum_names60.lua beside the field save (a run file: NEW GAME moves it away with
-- the rest); field/FieldNames.get reads it first, so every screen that names the player / partner (messages'
-- 0x2B / 0x2C codes, battles, the trainer card, the save summary, mail, online) shows the typed name.
-- RECONSTRUCTED: the backdrop character's camera (front/Wes4's member-viewer rule in element 3385's box) and its
-- motion (the model's idle clip; the game plays motion 1 of the character's set); the window open / close
-- animations are WinAnim7's; touch (port: tap a row / a key) and typing on a keyboard (port: a character of
-- either page is entered as if picked) are additions.
-- No game data here: message ids, element ids, sounds and model ids are the game's own numbers.

local M = {}
M.OFF = false
M.WIN_BG, M.WIN_LIST, M.WIN_KEYS = 0x6F, 0x70, 0x6E
M.WIN_YESNO = 0x11
M.MSG_ASK, M.MSG_NEW = 0x2EF6, 0x2EFD
-- the kinds' rows (0x80266DD8): title, longest name, default names (0x80266DC0), character file (0x80266E48)
M.KIND = {
  [0] = { title = 0x2EED, max = 7, names = { 0x2EFE, 0x2EFF, 0x2F00 }, file = 0xF7 },
  [1] = { title = 0x2EED, max = 7, names = { 0x2F01, 0x2F02, 0x2F03 }, file = 0xF3 },
}
-- window 0x70: the label elements by row (0 = NEW NAME, k = list[k - 1]); the choosable rows in order
M.LABEL = { [1068] = 0, [1067] = 1, [1066] = 2, [1065] = 3 }
M.EL_CHAR = 3385
M.SND = { NEW = 0x24, PICK = 0x440, CURSOR = 0x23, DECIDE = 0x24, CANCEL = 0x25 }
M.FADE = 0.5            -- 0x801C41C8(3, .sdata2 0.5)
M.FILE = "colosseum_names60.lua"
M.stats = { opened = 0, picked = 0, typed = 0, asked = 0, no = 0, named = 0, touches = 0, textin = 0, saved = 0, drawErr = nil }

local function plain(s) return ((s or ""):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

-- ---- the saved names --------------------------------------------------------------------------
function M.load()
  local ok, t = pcall(function()
    if not (love and love.filesystem and love.filesystem.getInfo(M.FILE)) then return nil end
    local c = love.filesystem.load(M.FILE)
    return c and c()
  end)
  return ok and type(t) == "table" and t or nil
end

function M.save(player, partner)
  local t = M.load() or {}
  if player then t.player = player end
  if partner then t.partner = partner end
  local function q(s) return s and ("%q"):format(s) or "nil" end
  local ok = pcall(love.filesystem.write, M.FILE, ("return { player = %s, partner = %s }\n"):format(q(t.player), q(t.partner)))
  if ok then M.stats.saved = M.stats.saved + 1 end
  require("src.colosseum.PlayerName").forget() -- myname1
  return ok
end

-- myname2: the name typed at NEW GAME goes to the run's own files. Every newGameFiles calls it (plus/PlusFront has its own for
-- a Heart of Orre slot, which left it out: the name was lost and every screen fell back to WES)
function M.commit(FE)
  if not (FE and FE._name60Pending) then return false end
  M.save(FE._name60Pending, nil)
  FE._name60Pending = nil
  return true
end

-- myname2: a Heart of Orre run with a save and no name in its slot
function M.askAgain(fe)
  if M.OFF or not (fe and fe.W and fe.ui) or fe.noFront then return false end
  local okS, Save = pcall(require, "src.colosseum.plus.PlusSave")
  if not (okS and Save.activeDir and Save.activeDir()) then return false end
  if not (love and love.filesystem and love.filesystem.getInfo("colosseum_field_state.lua")) then return false end
  local t = M.load()
  return not (t and t.player)
end

-- ---- the state machine (no love.* here: tests drive it) ---------------------------------------
local E = {}
E.__index = E
M.Entry = E

-- opts: kind (0 / 1), text(id) -> raw message, sound(id), ask(text, onAnswer(yes)) the host's question,
-- done(name) once the screen has faded out
function M.new(opts)
  local k = M.KIND[opts.kind or 0] or M.KIND[0]
  local self = setmetatable({ kind = opts.kind or 0, row = k, text = opts.text or function() return nil end,
    sound = opts.sound or function() end, askHost = opts.ask, done = opts.done, phase = "list", sel = 0, t = 0,
    fadeA = 0 }, E)
  self.defaults = {}
  for i, id in ipairs(k.names) do self.defaults[i] = plain(self.text(id)) end
  self.old = self.defaults[1] or ""
  if #self.defaults == 0 or self.defaults[1] == "" then self.phase = "keys"; self:openKeys() end
  M.stats.opened = M.stats.opened + 1
  return self
end

function E:hasList() return #self.defaults > 0 and self.defaults[1] ~= "" end

function E:openKeys()
  local N31 = require("src.colosseum.field.Name31")
  self.keys = N31.new({ kind = self.kind, text = self.text, sound = self.sound, old = self.old })
  self.phase = "keys"
end

-- the question: var 0x4D = name, message 0x2EF6 + YES / NO; yes -> the end, no -> back
function E:ask(name, back)
  self.phase = "ask"
  self.pending = name
  M.stats.asked = M.stats.asked + 1
  local q = plain((self.text(M.MSG_ASK) or "Is \1M OK?"):gsub("\1M", function() return name end))
  local me = self
  local function answer(yes)
    if yes then me:finish(name) else M.stats.no = M.stats.no + 1; back() end
  end
  if self.askHost then self.askHost(q, answer) else self.question = { text = q, sel = 1, onAnswer = answer } end
end

function E:finish(name)
  self.name = name
  self.phase = "out"
  self.fadeA = 0
  M.stats.named = M.stats.named + 1
end

-- list row k (0 = NEW NAME)
function E:pick(k)
  if k == 0 then
    self.sound(M.SND.NEW)
    self:openKeys()
    return
  end
  local name = self.defaults[k]
  if not name then return end
  M.stats.picked = M.stats.picked + 1
  self.sound(M.SND.PICK)
  local me = self
  self:ask(name, function() me.phase = "list" end)
end

-- the keyboard said DONE: the name (empty = the old one), sound 0x440, the question
function E:keysDone()
  local name = self.keys:result()
  self.keys.phase = "ask" -- the next key's preview is drawn only while typing
  self.sound(M.SND.PICK)
  local me = self
  self:ask(name, function()
    if me:hasList() then me.phase = "list"; me.keys = nil else me.keys.phase = "keys"; me.phase = "keys" end
  end)
end

-- a game button: up / down / left / right / a / b / page / r / start
function E:press(b)
  if self.phase == "list" then
    if b == "up" or b == "down" then
      local n = (self.sel + (b == "down" and 1 or -1)) % 4 -- RECONSTRUCTED wrap (window 0x70's input mode: Cursor6 when known)
      if self.mover then n = self.mover(self.sel, b == "down" and 1 or -1) or n end
      if n ~= self.sel then self.sel = n; self.sound(M.SND.CURSOR) end
    elseif b == "a" or b == "start" then self:pick(self.sel)
    end
    -- B: the runner returns -1 and the loop opens the list again (nothing changes)
    return
  end
  if self.phase == "keys" and self.keys then
    self.keys.phase = "keys"
    local r = self.keys:press(b)
    if r == "done" then self:keysDone() end
    return
  end
  local q = self.question
  if self.phase == "ask" and q then
    if b == "up" or b == "down" then q.sel = q.sel == 1 and 2 or 1; self.sound(M.SND.CURSOR); return end
    if b == "a" or b == "start" or b == "b" then
      local yes = b ~= "b" and q.sel == 1
      self.question = nil
      self.sound(yes and M.SND.DECIDE or M.SND.CANCEL)
      q.onAnswer(yes)
    end
  end
end

-- port: a typed character that one of the pages holds is entered as if picked (the cursor goes there)
function E:typeChar(ch)
  if self.phase ~= "keys" or not self.keys then return false end
  local k = self.keys
  for p = 0, 1 do
    for r = 1, 4 do
      for c, x in ipairs(k.rows[p + 1][r] or {}) do
        if x == ch and x ~= k.blank then
          k.page, k.col, k.row = p, c - 1, r - 1
          k:press("a")
          self.typedLast = true
          M.stats.textin = M.stats.textin + 1
          return true
        end
      end
    end
  end
  return false
end

-- frames at 60 Hz: the keyboard's saw, the fade out; returns true once done (done(name) called)
function E:step(frames)
  if self.keys then self.keys:step(frames) end
  self.t = (self.t + frames / 30) % 1
  if self.phase == "out" then
    self.fadeA = math.min(1, self.fadeA + frames / (60 * M.FADE))
    if self.fadeA >= 1 then
      self.phase = "done"
      if self.done then self.done(self.name) end
      return true
    end
  end
  return self.phase == "done"
end

-- ---- the character in the backdrop ----------------------------------------------------------------
local function record(pf, file)
  local idx = pf.index or {}
  local name
  for _, row in pairs(idx.characters or {}) do if row.file == file and row.name then name = row.name; break end end
  if not name then return nil end
  local best
  for _, list in ipairs({ idx.models or {}, idx.trainers or {} }) do
    for _, rec in ipairs(list) do
      if rec.name == name and rec.anim then
        if rec.archive == "field_common" then return rec end
        best = best or rec
      end
    end
  end
  return best
end

function M.view(pf, kind, holder)
  holder = holder or pf
  local key = "_name60view" .. tostring(kind)
  if holder[key] ~= nil then return holder[key] or nil end
  holder[key] = false
  if not (pf and pf.texCache) then return nil end
  local rec = record(pf, (M.KIND[kind] or M.KIND[0]).file)
  if not (rec and rec.bmin and rec.bmax) then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local ok, model = pcall(A.model, pf, rec)
  if not (ok and model and model.mesh) then return nil end
  local S = require("src.colosseum.field.FieldSummary17")
  local W4 = require("src.colosseum.front.Wes4")
  local d = S.data(pf)
  local v = d and d.view or {}
  local mn, mx = rec.bmin, rec.bmax
  local cx, cy, cz = (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2, (mn[3] + mx[3]) / 2
  local size = math.max(mx[1] - mn[1], mx[2] - mn[2])
  local dist = W4.distance(size, v.fill, v.halfTan)
  local eye = { v.eyeX or 1, cy, dist }
  local st = { key = "name60" .. kind, rec = rec, model = model, frame = 0, t = love.timer.getTime() }
  st.clipIx = A.roleClip(model, nil, "idle")
  st.clip = A.clip(model, st.clipIx)
  st.cam = { eye = eye, target = { 0, cy, cz }, light = { eye[1] - (v.lightDx or 20), eye[2] + (v.lightDy or 40), eye[3] },
    centre = { cx, cy, cz }, dist = dist, fovy = math.rad(v.fovy or 35), aspect = 0.5,
    rotX = v.rotX or math.rad(-5), rotY = v.rotY or math.rad(15),
    ambient = (v.ambient and v.ambient[1] or 80) / 255, white = (v.light and v.light[1] or 255) / 255 }
  holder[key] = st
  return st
end

-- inside ui:begin: the character in element 3385's box
function M.drawChar(pf, W, ui, kind, holder)
  local box = W.doc.elements[M.EL_CHAR]
  if not box then return false end
  local st = M.view(pf, kind, holder)
  if not st then return false end
  local S = require("src.colosseum.field.FieldSummary17")
  local s = math.min(2, ui.s or 1)
  local bw, bh = math.abs(box.w), math.abs(box.h)
  local w, h = math.max(32, math.floor(bw * s + 0.5)), math.max(32, math.floor(bh * s + 0.5))
  st.cam.aspect = bw / bh
  local now = love.timer.getTime()
  if st.t then st.t = now - (now - st.t) * require("src.colosseum.front.Wes4").RATE end
  local ok, cv = pcall(S.render, st, w, h)
  if not (ok and cv) then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(cv, box.x, box.y, 0, bw / w, bh / h)
  return true
end

-- ---- drawing (640 x 480 space) ------------------------------------------------------------------
-- host: { pf, W, ui, kind holder, drawAsk = function(a) (inside ui:begin) or nil }
function M.draw(e, host, L)
  local g = love.graphics
  local W, ui = host.W, host.ui
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  if not (W and ui) then return end
  if e.phase == "keys" or (e.phase == "ask" and e.keys) or ((e.phase == "out" or e.phase == "done") and e.keys) then
    -- the keyboard: field/Name31's screen (window 0x6F + 0x6E) with this kind's character
    local N31 = require("src.colosseum.field.Name31")
    local f = host.pf
    f.name31 = e.keys
    e.keys.drawModel = function() M.drawChar(host.pf, W, ui, e.kind, host.pf) end
    local ok, err = pcall(N31.draw, f, L)
    f.name31 = nil
    if not ok then M.stats.drawErr = tostring(err) end
    ui:begin(L)
  else
    ui:begin(L)
    M.drawBackdrop(e, host)
    M.drawList(e, host)
  end
  if e.phase == "ask" then
    local a = e.question or host.question
    if a and host.drawAsk then
      local yn = W:window(M.WIN_YESNO)
      pcall(host.drawAsk, { text = a.text, yesno = true, sel = a.sel or 1, x = yn and yn.x or 449, y = yn and yn.y or 148 })
    end
  end
  ui:finish()
  if e.fadeA > 0 then
    g.setColor(0, 0, 0, e.fadeA)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    g.setColor(1, 1, 1, 1)
  end
end

-- window 0x6F (inside ui:begin): the tiles, the title bar, the title, the character
function M.drawBackdrop(e, host)
  local W, ui = host.W, host.ui
  local M28 = require("src.colosseum.field.Mail28")
  local N31 = require("src.colosseum.field.Name31")
  local bgTex = W:windowTexture(M.WIN_BG)
  for _, x in ipairs(W:elements(M.WIN_BG)) do
    if x.e.s and x.e.s > 0 then
      local sp = W.doc.sprites[x.e.s]
      local alt = sp and sp.x == 0 and sp.y == 0 and N31.tileFor(ui, sp)
      if alt then
        love.graphics.setColor(1, 1, 1, (x.e.a or 255) / 255)
        ui:drawRect(alt, 0, 0, sp.w, sp.h, x.e.x, x.e.y, x.e.w, x.e.h)
      else M28.drawEl(W, ui, x.e, 1, bgTex) end
    end
  end
  M.drawChar(host.pf, W, ui, e.kind, host.pf)
  local te = W.doc.elements[N31.EL.TITLE]
  if te then ui:text(1, plain(W:text(e.row.title) or ""), te.x, te.y, { color = { 1, 1, 1, 1 } }) end
end

-- window 0x70 (inside ui:begin): the frame, the four labels, the hand on the chosen row
function M.drawList(e, host)
  local W, ui = host.W, host.ui
  W:drawWindow(ui, M.WIN_LIST, { label = function(el)
    local k = M.LABEL[el.i]
    if k == nil then return nil end
    local s = k == 0 and plain(W:text(M.MSG_NEW) or "NEW NAME") or e.defaults[k]
    return s, { 1, 1, 1, 1 }, 1, "left"
  end })
  local ch = W:choices(M.WIN_LIST)
  local c = ch[e.sel + 1]
  if c then
    local A7 = require("src.colosseum.front.WinAnim7")
    local tex, sp = W:sprite(c.e.s2, W:windowTexture(M.WIN_LIST))
    if tex and sp then
      local cx, cy, cw, chh = A7.cursorRect(W, c.e)
      cx, cy, cw, chh = cx or c.e.x, cy or c.e.y, cw or c.e.w, chh or c.e.h
      local bx, by = A7.cursor(W, M.WIN_LIST, c.i)
      ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, cx + bx, cy + by, cw, chh)
    end
  end
end

-- ---- touch (port): a list row, a keyboard key / button, YES / NO --------------------------------
-- gx, gy in the 640 x 480 space; returns true when used
function M.touch(e, host, gx, gy)
  local W = host.W
  M.stats.touches = M.stats.touches + 1
  local function inside(r, pad) pad = pad or 0; return r and gx >= r.x - pad and gx <= r.x + math.abs(r.w) + pad and gy >= r.y - pad and gy <= r.y + math.abs(r.h) + pad end
  if e.phase == "ask" and e.question then
    local yn = W:window(M.WIN_YESNO)
    for k, c in ipairs(W:choices(M.WIN_YESNO)) do
      local r = { x = c.e.x + (yn and yn.x or 0), y = c.e.y + (yn and yn.y or 0), w = c.e.w, h = c.e.h }
      if inside(r, 4) then
        if e.question.sel ~= k then e.question.sel = k; e.sound(M.SND.CURSOR) else e:press("a") end
        return true
      end
    end
    return false
  end
  if e.phase == "list" then
    for k, c in ipairs(W:choices(M.WIN_LIST)) do
      local r = { x = c.e.x, y = c.e.y, w = 160, h = c.e.h + 10 }
      if inside(r) then
        if e.sel ~= k - 1 then e.sel = k - 1; e.sound(M.SND.CURSOR) else e:press("a") end
        return true
      end
    end
    return false
  end
  if e.phase == "keys" and e.keys then
    local N31 = require("src.colosseum.field.Name31")
    local k = e.keys
    local ge, ce = W.doc.elements[N31.EL.GRID], W.doc.elements[N31.EL.CURSOR]
    if ge then
      local col = math.floor((gx - ge.x) / N31.CELL_W)
      local row = math.floor((gy - ge.y + (ce and 0 or 0)) / N31.CELL_H)
      if col >= 0 and col < N31.COLS and row >= 0 and row < 4 then
        k.col, k.row = col, row
        e:press("a")
        return true
      end
    end
    for row, i in pairs(N31.BUTTON_EL) do
      local be = W.doc.elements[i]
      local r = be and { x = be.x, y = be.y + (row == 2 and be.h / 2 or 0), w = be.w, h = (row == 1 or row == 2) and be.h / 2 or be.h }
      if r and inside(r) then
        k.col, k.row = N31.BUTTONS, row
        e:press("a")
        return true
      end
    end
  end
  return false
end

-- ---- the front end (NEW GAME): installed once on front/FrontEnd -------------------------------------
M.FE_KEYS = { up = "up", down = "down", left = "left", right = "right", ["return"] = "a", kpenter = "a", z = "a", space = "a",
  x = "b", escape = "b", backspace = "b" }

function M.installFront(FE)
  if M.OFF or FE._name60 then return end
  FE._name60 = true
  local oGo, oUpdate, oDraw, oAction, oKey, oPad, oTouch, oText = FE.go, FE.update, FE.draw, FE.action, FE.keypressed,
    FE.gamepadpressed, FE.touchpressed, FE.textinput
  local oFiles = FE.newGameFiles
  -- the typed name is written after the old run's files moved away (handoff -> newGameFiles -> the field)
  FE.newGameFiles = function(...)
    local r = oFiles(...)
    M.commit(FE)
    return r
  end
  -- myname2: Heart of Orre games begun before the name was kept there: the name is asked once, on the way into a CONTINUE
  local oHand = FE.handoff
  FE.handoff = function(self, newGame, ...)
    if not newGame and not self.left and not self._name60e and M.askAgain(self) then
      local me, W, rest = self, self.W, { ... }
      local e = M.new({ kind = 0, text = function(id) return W:text(id) end, sound = function(id) me:sound(id) end,
        done = function(name)
          me._name60e = nil
          M.save(name, nil)
          M.stats.asked2 = (M.stats.asked2 or 0) + 1
          if me.fade then me.fade.a, me.fade.to = 0, 0 end
          me:handoff(newGame, (unpack or table.unpack)(rest))
        end })
      self._name60e = e
      return
    end
    return oHand(self, newGame, ...)
  end
  local function host(self)
    return { pf = self.pf, W = self.W, ui = self.ui, drawAsk = function(a) self:drawAsk(a) end }
  end
  FE.go = function(self, state, arg)
    if state == "movie" and arg and arg.after == "story" and self.newGame and not arg._name60 and self.W and self.ui then
      local me = self
      local W = self.W
      local e = M.new({ kind = 0, text = function(id) return W:text(id) end, sound = function(id) me:sound(id) end,
        done = function(name)
          me._name60e = nil
          FE._name60Pending = name
          arg._name60 = true
          me.fade.a, me.fade.to = 0, 0 -- the name entry ended on black; the opening starts from it
          me:go(state, arg)
        end })
      local Cur = require("src.colosseum.front.Cursor6")
      e.mover = function(sel, d)
        local rects = {}
        for k, c in ipairs(W:choices(M.WIN_LIST)) do rects[k] = { x = c.e.x, y = c.e.y, w = c.e.w, h = c.e.h, i = c.i } end
        local okM, n = pcall(Cur.move, rects, sel + 1, 0, d, Cur.mode(W:window(M.WIN_LIST)) == 2)
        return okM and n and n - 1 or nil
      end
      self._name60e = e
      self:sound(FE.SND.OPEN)
      return
    end
    return oGo(self, state, arg)
  end
  FE.update = function(self, dt)
    local e = self._name60e
    if e and not self.next then
      dt = math.min(dt or 0, 0.1)
      e.acc = (e.acc or 0) + dt
      local n = math.floor(e.acc * 60)
      if n > 0 then e.acc = e.acc - n / 60; e:step(n) end
      pcall(function() require("src.colosseum.ColosseumMusic").update(dt) end)
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      return
    end
    return oUpdate(self, dt)
  end
  FE.draw = function(self, ...)
    local e = self._name60e
    if e and not self.next then
      local ok, err = pcall(M.draw, e, host(self), FE.layout())
      if not ok then M.stats.drawErr = tostring(err) end
      return
    end
    return oDraw(self, ...)
  end
  FE.action = function(self, a)
    local e = self._name60e
    if e and not self.next then return e:press(a) end
    return oAction(self, a)
  end
  FE.keypressed = function(self, key, ...)
    local e = self._name60e
    if e and not self.next then
      if e.phase == "keys" then
        local N31 = require("src.colosseum.field.Name31")
        local b = N31.KEYMAP[key]
        -- letters type themselves (port); the keyboard's own keys: arrows, Enter / Space = A, Backspace / Esc = B,
        -- Tab = page, PageDown = R (letters - WASD / Z / X / Q / E / M too - type themselves: a name is being typed)
        if #key == 1 and key:match("[%w]") then return end -- textinput enters it
        if (key == "return" or key == "kpenter") and e.typedLast then b = "start" end -- port: Enter after typing = DONE
        e.typedLast = nil
        if b then e:press(b) end
        return
      end
      local a = M.FE_KEYS[key]
      if a then e:press(a) end
      return
    end
    return oKey(self, key, ...)
  end
  FE.textinput = function(self, t, ...)
    local e = self._name60e
    if e and not self.next then
      if e.phase == "keys" and t ~= " " then
        local up = t:upper()
        if not e:typeChar(t) and up ~= t then e:typeChar(up) end
      end
      return
    end
    if oText then return oText(self, t, ...) end
  end
  FE.gamepadpressed = function(self, j, b, ...)
    local e = self._name60e
    if e and not self.next then
      if e.phase == "keys" then
        local N31 = require("src.colosseum.field.Name31")
        local k = N31.PADMAP[b]
        local bb = k and N31.KEYMAP[k]
        e.typedLast = nil
        if bb then e:press(bb) end
        return
      end
      local a = FE.PAD[b]
      if a then e:press(a) end
      return
    end
    return oPad(self, j, b, ...)
  end
  FE.touchpressed = function(self, id, x, y, ...)
    local e = self._name60e
    if e and not self.next then
      local ui = self.ui
      if ui then
        local s, ox, oy = ui.s or 1, ui.ox or 0, ui.oy or 0
        M.touch(e, host(self), (x - ox) / s, (y - oy) / s)
      end
      return
    end
    return oTouch(self, id, x, y, ...)
  end
end

return M
