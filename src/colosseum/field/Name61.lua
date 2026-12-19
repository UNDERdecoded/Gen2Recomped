-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SCRIPT NATIVE 22: THE NAME ENTRY FROM THE FIELD (story round 61), from start.dol:
--
-- Native 22 is 0x80029760(kind, slot) itself (the native table's entry). Kinds 0 / 1 (the player / the partner)
-- are accepted for any slot, kind 2 only for a party slot that holds a POKeMON (0x8012A5B0 + 0x80123FBC), kind 3
-- for slots 0..2; anything else returns 0 without a screen. It fills the record 0x803A2068 (+0x18 kind, +0x1C
-- slot, +0x20 = 0 "changed", +0x24 = 1, +0x28 = 1), opens scene 0x390 (0x800FF730) and runs it to its end
-- (0x800F0308), then returns +0x20. Phenac's M1_out fn 6 (Rui out of the bag) calls it as N106(44, 0) N22(1, 0)
-- N105(44, 0, 110): the partner's name, the music faded around it.
-- The scene's native 23 (0x80028FBC, front/Name60 holds its rules): with +0x28 set there is NO fade in at the start
-- (0x80029248: the screen cuts to the entry); the end always fades to black (0x801C41C8(3, 0.5) + wait); with
-- +0x28 set it then hands the scene back (0x800FF660: the transition codes 0x05960009 / 0x05960008 through
-- 0x8011288C) - the field comes back; the partner's name goes to the partner's record (0x8012A450(0, 0x17)).
-- The port opens front/Name60's entry (the list of three names, NEW NAME -> field/Name31's keyboard, "Is M OK?"
-- in the field's own text box + YES / NO) over the field, blocks the script's thread until it is done, stores the
-- name (front/Name60.save: colosseum_names60.lua, read by field/FieldNames everywhere) and resumes with 1.
-- RECONSTRUCTED: the field coming back fades in over 0.5 s (the transition pair's exact effect is not read).
-- No game data here: the numbers are the game's own.

local M = {}
M.N = 22
M.OFF = false
M.FADE_IN = 0.5
M.stats = { calls = 0, opened = 0, named = 0, refused = 0, drawErr = nil }

local function num(v) return type(v) == "number" and v or 0 end
local function audio(id) pcall(function() require("src.colosseum.ColosseumAudio").play(id) end) end

-- 0x80029760's argument check: kinds 0 / 1 always, 2 = a party slot with a POKeMON, 3 = slots 0..2
function M.accepts(kind, slot, partyHas)
  if kind == 0 or kind == 1 then return true end
  if kind == 2 then return partyHas and partyHas(slot) or false end
  if kind == 3 then return slot >= 0 and slot < 3 end
  return false
end

-- the host's question: "Is M OK?" (0x2EF6, code 0x4D = the name) in the field's box, then YES / NO
local function askIn(f)
  return function(_, answer, name)
    local ev = f.events
    local N31 = require("src.colosseum.field.Name31")
    ev.msgCodes = { [N31.CODE_NAME] = name }
    N31.ensureText(f, N31.MSG.ASK)
    if not ev:openText(N31.MSG.ASK, nil, function() ev:openChoice(function(pick) answer(pick == 0) end) end) then answer(true) end
  end
end

-- open the entry for kind 0 / 1 over field f; done(name) once it has faded out
function M.open(f, kind, done)
  local N60 = require("src.colosseum.front.Name60")
  local W = require("src.colosseum.field.GameWindows").get(f)
  if not W then return nil end
  local ask = askIn(f)
  local e
  e = N60.new({ kind = kind, text = function(id) return W:text(id) end, sound = audio,
    ask = function(q, answer) ask(q, answer, e.pending) end,
    done = function(name)
      f.name61 = nil
      if done then done(name) end
    end })
  local Cur = require("src.colosseum.front.Cursor6")
  e.mover = function(sel, d)
    local rects = {}
    for k, c in ipairs(W:choices(N60.WIN_LIST)) do rects[k] = { x = c.e.x, y = c.e.y, w = c.e.w, h = c.e.h, i = c.i } end
    local okM, n = pcall(Cur.move, rects, sel + 1, 0, d, Cur.mode(W:window(N60.WIN_LIST)) == 2)
    return okM and n and n - 1 or nil
  end
  M.hookField(f)
  f.name61 = e
  M.stats.opened = M.stats.opened + 1
  return e
end

-- store the name and bring the field back
function M.store(f, kind, name)
  local N60 = require("src.colosseum.front.Name60")
  if name and name ~= "" then
    if kind == 0 then N60.save(name, nil) else N60.save(nil, name) end
    M.stats.named = M.stats.named + 1
  end
  f.names = nil -- field/FieldNames.get reads the file again
  local cut = f.scripts and f.scripts.cut
  if cut then cut.fadeWhite = false; cut.fadeA = 1; cut.fadeTo = 0; cut.fadeRate = 1 / M.FADE_IN end
end

function M.install(scripts, t)
  local VM = require("src.colosseum.ScriptVM")
  local f = scripts.f
  t[M.N] = function(vm, th, a)
    M.stats.calls = M.stats.calls + 1
    local kind, slot = num(a[2]), num(a[3])
    if M.OFF or not (f and f.events) or not (kind == 0 or kind == 1) then
      -- kinds 2 / 3 are the purification's / the box's (field/Name31 through field/Relic29); not from a script here
      M.stats.refused = M.stats.refused + 1
      return 0
    end
    local e = M.open(f, kind, function(name)
      M.store(f, kind, name)
      if vm == scripts.vm then vm:resume(th, 1) end
    end)
    if not e then return 0 end
    return VM.block(th, "name61")
  end
  require("src.colosseum.ScriptNatives").HANDLED[M.N] = true
end

-- ---- the field overlay -------------------------------------------------------------------------
local function host(f)
  return { pf = f, W = require("src.colosseum.field.GameWindows").get(f), ui = require("src.colosseum.field.GameUi").get(f) }
end

function M.key(f, key)
  local e = f.name61
  local ev = f.events
  if ev and (ev.box or ev.choiceBox) then return ev:keypressed(key) end
  if e.phase == "keys" then
    local N31 = require("src.colosseum.field.Name31")
    local typing = f._name61text or (love and love.keyboard and love.keyboard.hasTextInput and love.keyboard.hasTextInput())
    if #key == 1 and key:match("[%w]") and typing then return true end -- textinput types it (port)
    local b = N31.KEYMAP[key]
    if (key == "return" or key == "kpenter") and e.typedLast then b = "start" end -- port: Enter after typing = DONE
    e.typedLast = nil
    if b then e:press(b) end
    return true
  end
  local N60 = require("src.colosseum.front.Name60")
  local b = N60.FE_KEYS[key] or ({ w = "up", s = "down" })[key]
  if b then e:press(b) end
  return true
end

function M.hookField(f)
  if f._name61 then return end
  f._name61 = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local function orig(name) return f[name] or F[name] end
  local up, d3, kp, gp, tp, ti = orig("update"), orig("draw3d"), orig("keypressed"), orig("gamepadpressed"),
    orig("touchpressed"), orig("textinput")
  f.update = function(self, dt, ...)
    local e = self.name61
    if e and not self.battle then
      dt = math.min(dt or 0, 1 / 20)
      e.acc = (e.acc or 0) + dt
      local n = math.floor(e.acc * 60)
      if n > 0 then e.acc = e.acc - n / 60; e:step(n) end
      local ev = self.events
      if ev and ev.box then pcall(ev.updateBox, ev, dt) end
      pcall(function() require("src.colosseum.ColosseumMusic").update(dt) end)
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      return
    end
    return up(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    local e = self.name61
    if e and not self.battle then
      local ok, err = pcall(require("src.colosseum.front.Name60").draw, e, host(self), L)
      if not ok then M.stats.drawErr = tostring(err) end
      return
    end
    return d3(self, L, ...)
  end
  f.keypressed = function(self, key, ...)
    if self.name61 and not self.battle then return M.key(self, key) end
    return kp(self, key, ...)
  end
  f.textinput = function(self, t, ...)
    local e = self.name61
    if e and not self.battle then
      self._name61text = true
      local ev = self.events
      if e.phase == "keys" and t ~= " " and not (ev and (ev.box or ev.choiceBox)) then
        local up2 = t:upper()
        if not e:typeChar(t) and up2 ~= t then e:typeChar(up2) end
      end
      return
    end
    if ti then return ti(self, t, ...) end
  end
  f.gamepadpressed = function(self, j, b, ...)
    local e = self.name61
    if e and not self.battle then
      local N31 = require("src.colosseum.field.Name31")
      local k = N31.PADMAP[b]
      if k then return M.key(self, e.phase == "keys" and k or (k == "m" and "return" or k)) end
      return
    end
    if gp then return gp(self, j, b, ...) end
  end
  f.touchpressed = function(self, id, x, y, ...)
    local e = self.name61
    if e and not self.battle then
      local L = self.layout and self:layout()
      local ev = self.events
      if ev and (ev.box or ev.choiceBox) and L then return ev:touchpressed(L, x, y) end
      local h = host(self)
      local ui = h.ui
      if ui then
        local s, ox, oy = ui.s or 1, ui.ox or 0, ui.oy or 0
        pcall(require("src.colosseum.front.Name60").touch, e, h, (x - ox) / s, (y - oy) / s)
      end
      return
    end
    if tp then return tp(self, id, x, y, ...) end
  end
end

return M
