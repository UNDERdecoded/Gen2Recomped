-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 49 (XD-MENUS, -- xd49m): THE LEVEL-UP MOVE ASKED IN THE BATTLE, AS THE GAME DOES. r48 (Xd48Learn) kept the
-- waiting move and asked after the battle; the coordinator relayed XD-STORY r32: the game asks DURING it. Filmed in Dolphin
-- (kit xd/menus49: xd31d's d395g1 = battle 395, EEVEE poked to Lv 22 one EXP short of 23 / QUICK ATTACK, ALAKAZAM's HP 1,
-- an OnFrame HP lock on EEVEE; movies l49a .. l49g / l49n, frames/l49c .. l49g, l49n):
--   "EEVEE grew to Lv. 23!" (the stat box) -> "EEVEE is trying to learn QUICK ATTACK." (20008) -> "But EEVEE can't learn more
--   than four moves." (20009) -> "Delete a move to make room for QUICK ATTACK?" (20010) in the battle's line box, with start.dol's
--   window 0x35 (YES / NO, at its own place 450, 192 - the field's) once the line is typed.
--   YES: the battle fades to black (~0.33 s), the MOVE-REPLACE SCREEN (the summary's MOVES page with A SET / B CANCEL, the five
--   rows, NEW - the field's, Xd35Learn) fades in; A on an old move: fade to black, back to the battle, then 20252 "1, 2, and...
--   ... ...\nPoof!", 20011 "EEVEE forgot SAND-ATTACK.", 20253 "And...", 20007 "EEVEE learned QUICK ATTACK!".
--   NO: 20012 "Stop learning QUICK ATTACK?" + YES / NO; YES -> 20013 "EEVEE did not learn QUICK ATTACK."; NO -> 20010 again.
-- RECONSTRUCTED: the fade lengths (measured on the frames: out 20 frames, in ~50, back ~45 + ~45); B on the move-replace screen /
-- A on the NEW row -> back to the battle and 20012 (not filmed); the touch rows.
-- THE TEXT FIX: fight_common's lines with code 0x09 (20012, 20252) came out of the import as CJK-looking text - the code carries
-- ONE argument byte (Dolphin RAM: "ff ff 09 20 00 53 00 74 ..."), the import read none and every later character one byte off
-- until the next code. M.fix9 re-reads such a run (no game data here; the cache keeps the misread text until a re-import).

local M = {}
M.ON = true
M.ID = { DELETE = 20010, STOP = 20012, POOF = 20252, AND = 20253 }
M.FADE = { out = 20 / 60, pickIn = 0.5, pickOut = 0.5, backIn = 0.5 } -- RECONSTRUCTED: by eye on frames l49f / l49g
M.YESNO = { x = 450, y = 192, rows = { { 471, 202, 117, 28 }, { 471, 239, 117, 28 } } } -- window 0x35's frame + rows 75 / 76 (start.dol)
M.stats = { asked = 0, picks = 0, forgot = 0, stopped = 0, fixed9 = 0 }

-- ---- code 0x09's argument byte (pure) -----------------------------------------------------------------------------------
local function cps(s) -- UTF-8 -> code points
  local t, i = {}, 1
  while i <= #s do
    local c = s:byte(i)
    if c < 0x80 then t[#t + 1] = c; i = i + 1
    elseif c < 0xE0 then t[#t + 1] = (c % 0x20) * 64 + (s:byte(i + 1) or 0) % 64; i = i + 2
    elseif c < 0xF0 then t[#t + 1] = ((c % 0x10) * 64 + (s:byte(i + 1) or 0) % 64) * 64 + (s:byte(i + 2) or 0) % 64; i = i + 3
    else t[#t + 1] = 0xFFFD; i = i + 4 end
  end
  return t
end
local function u8(cp)
  if cp < 0x80 then return string.char(cp) end
  if cp < 0x800 then return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64) end
  return string.char(0xE0 + math.floor(cp / 4096), 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
end

-- (pure) a decoded line with its code-9 runs re-read; unchanged when it holds none
function M.fix9(s)
  if type(s) ~= "string" or not s:find("\1\9", 1, true) then return s end
  local out, i = {}, 1
  while true do
    local a, b = s:find("\1\9", i, true)
    if not a then out[#out + 1] = s:sub(i); break end
    out[#out + 1] = s:sub(i, b)
    local e = s:find("\1", b + 1, true) or (#s + 1)
    local by = {}
    local run = cps(s:sub(b + 1, e - 1))
    -- xd30c: cache 30 decodes the argument byte at import (XdImport.MSG_ARGS30): a run that starts with a plain character
    -- (< 0x100) is already right and is kept - a misread run's first unit is (argument << 8 | next high byte), >= 0x100
    if #run == 0 or run[1] < 0x100 then out[#out + 1] = s:sub(b + 1, e - 1); M.stats.kept30 = (M.stats.kept30 or 0) + 1; run = {} end
    for _, cp in ipairs(run) do by[#by + 1] = math.floor(cp / 256) % 256; by[#by + 1] = cp % 256 end
    local j = 2 -- by[1] = the code's argument
    while j <= #by do
      if by[j] == 0xFF and by[j + 1] == 0xFF and by[j + 2] then
        local c = by[j + 2]
        out[#out + 1] = "\1" .. string.char(c)
        j = j + 3
        if c == 9 then j = j + 1 end
      elseif by[j + 1] then
        local cp = by[j] * 256 + by[j + 1]
        if cp ~= 0 then out[#out + 1] = u8(cp) end
        j = j + 2
      else break end
    end
    i = e
  end
  return table.concat(out)
end

-- (in place) every line of a text table
function M.fixTable(t)
  if type(t) ~= "table" then return t end
  for k, v in pairs(t) do
    if type(v) == "string" and v:find("\1\9", 1, true) then t[k] = M.fix9(v); M.stats.fixed9 = M.stats.fixed9 + 1 end
  end
  return t
end

-- ---- the battle's ask ------------------------------------------------------------------------------------------------------
local function now() return love and love.timer and love.timer.getTime() or os.clock() end
local function isXd(self) return self ~= nil and self.xdBattle ~= nil end

function M.say(self, id, vars)
  local B20 = require("src.colosseum.battle.Battle20")
  local e = self.forget.e
  self.msg = { text = self:line(id, vars or { [0x0D] = e.mon, [0x0E] = { move = e.move } }), t = 0 }
  self.forget.t0 = now()
  return B20
end

function M.start(self, e)
  self.phase = "forget20"
  self.forget = { e = e, stage = "ask", sel = 1, xd49 = true, st = {} }
  M.stats.asked = M.stats.asked + 1
  M.say(self, M.ID.DELETE)
end

local function front(self, list)
  for i = #list, 1, -1 do table.insert(self.queue, 1, list[i]) end
end

-- the end: the lines into the queue, the battle on
function M.finish(self, list)
  local fg = self.forget
  self.forget = nil
  self.phase = "play"
  self.msg = nil
  if fg and fg.e then fg.e.done = true end
  front(self, list or {})
end

local function lines(self, kind, old)
  local B20 = require("src.colosseum.battle.Battle20")
  local e = self.forget.e
  local v = function(mv) return { [0x0D] = e.mon, [0x0E] = { move = mv } } end
  if kind == "learned" then
    return { { t = "msg", id = M.ID.POOF, vars = v(e.move) }, { t = "msg", id = B20.TEXT.FORGOT, vars = v(old) },
      { t = "msg", id = M.ID.AND, vars = v(e.move) }, { t = "msg", id = B20.TEXT.LEARNED, vars = v(e.move) } }
  end
  return { { t = "msg", id = B20.TEXT.NOT_LEARN, vars = v(e.move) } }
end

-- the member the move-replace screen shows (the battle's moves / PP over the party member)
function M.member(mon)
  local mem = mon.src and mon.src.member or {}
  local ids, pp = {}, {}
  for i, mv in ipairs(mon.moves or {}) do ids[i] = type(mv) == "table" and mv.id or mv; pp[i] = type(mv) == "table" and mv.pp or nil end
  return setmetatable({ moves = ids, pp = pp, level = mon.level or mem.level, name = mon.name or mem.name }, { __index = mem })
end

-- the pick: slot (1..4) or nil (B / the NEW row)
function M.picked(self, slot)
  local fg = self.forget
  fg.slot, fg.stage, fg.t0 = slot or false, "pickOut", now()
end

local function apply(self, slot)
  local e = self.forget.e
  local old = e.mon.moves[slot]
  local B = self.d and self.d.battle
  local row = B and B.moves and B.moves[e.move]
  e.mon.moves[slot] = { id = e.move, pp = row and row.pp or 1, max = row and row.pp or 1 }
  M.stats.forgot = M.stats.forgot + 1
  pcall(function() local B20 = require("src.colosseum.battle.Battle20"); B20.counts.forgets = B20.counts.forgets + 1 end)
  return type(old) == "table" and old.id or old
end

-- the stages that move by time (called every frame from the draw; t = now)
function M.tick(self, t)
  local fg = self.forget
  if not (fg and fg.xd49) then return end
  local age = t - (fg.t0 or t)
  if fg.stage == "out" and age >= M.FADE.out then
    local f = self.f
    fg.stage, fg.t0 = "pick", t
    M.stats.picks = M.stats.picks + 1
    f.evo30Pick = { m = M.member(fg.e.mon), move = fg.e.move, sel = 1, xd35 = true, xd49 = true, t0 = t, cb = function(slot) M.picked(self, slot) end }
  elseif fg.stage == "pickOut" and age >= M.FADE.pickOut then
    fg.stage, fg.t0 = "backIn", t
  elseif fg.stage == "backIn" and age >= M.FADE.backIn then
    if fg.slot then
      local old = apply(self, fg.slot)
      M.finish(self, lines(self, "learned", old))
    else
      fg.stage, fg.sel = "stop", 1
      M.say(self, M.ID.STOP)
    end
  end
end

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

function M.key(self, key)
  local fg = self.forget
  if fg.stage == "pick" then
    local f = self.f
    if f.evo30Pick and f.evo30Pick.xd49 then require("src.xd.Xd35Learn").pickKey(f, key) end
    return true
  end
  if fg.stage ~= "ask" and fg.stage ~= "stop" then return true end
  local m = self.msg
  if m and not m.full then -- A / B finish the typing first
    if A[key] or Bk[key] then m.full = true end
    return true
  end
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  if up or down then fg.sel = 3 - fg.sel; self:sound(self.WIN.CMD, "move"); return true end
  local yes = A[key] and fg.sel == 1
  local no = Bk[key] or (A[key] and fg.sel == 2)
  if not (yes or no) then return true end
  self:sound(self.WIN.CMD, yes and "decide" or "cancel")
  fg.st = {}
  if fg.stage == "ask" then
    if yes then fg.stage, fg.t0 = "out", now()
    else fg.stage, fg.sel = "stop", 1; M.say(self, M.ID.STOP) end
  else -- "Stop learning X?"
    if yes then M.stats.stopped = M.stats.stopped + 1; M.finish(self, lines(self, "not"))
    else fg.stage, fg.sel = "ask", 1; M.say(self, M.ID.DELETE) end
  end
  return true
end

-- touch: the YES / NO rows; on the move-replace screen a row (a second tap = A), the CANCEL capsule = B
function M.touch(self, x, y)
  local fg = self.forget
  local L = self._L49
  if not (fg and L) then return self:keypressed("return") end
  local ox, oy, s = require("src.xd.Xd20Menu").view(L)
  local gx, gy = (x - ox) / s, (y - oy) / s
  local function inside(r) return gx >= r[1] and gx <= r[1] + r[3] and gy >= r[2] and gy <= r[2] + r[4] end
  if fg.stage == "pick" then
    local p = self.f.evo30Pick
    if not p then return true end
    if inside({ 478, 56, 130, 30 }) then return M.key(self, "escape") end
    local R = require("src.xd.Xd35Learn").ROWS
    for i = 1, #(p.m.moves or {}) + 1 do
      if inside({ R.x, R.y0 + (i - 1) * R.pitch, R.w, R.h }) then
        if p.sel == i then return M.key(self, "return") end
        p.sel = i
        return true
      end
    end
    return true
  end
  if fg.stage == "ask" or fg.stage == "stop" then
    for i, r in ipairs(M.YESNO.rows) do
      if inside(r) then fg.sel = i; return M.key(self, "return") end
    end
    if self.msg and not self.msg.full then return M.key(self, "return") end
  end
  return true
end

-- the draw, over XD's HUD (screen space)
function M.draw(self, L)
  local fg = self.forget
  if not (fg and fg.xd49) then return false end
  self._L49 = L
  local t = now()
  M.tick(self, t)
  fg = self.forget
  if not fg then return true end
  local g = love.graphics
  local age = t - (fg.t0 or t)
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local function black(a) g.setColor(0, 0, 0, math.max(0, math.min(1, a))); g.rectangle("fill", vx, vy, vw, vh); g.setColor(1, 1, 1, 1) end
  if fg.stage == "ask" or fg.stage == "stop" then
    local m = self.msg
    if m and not m.full then
      m.t = age
      local n = #(m.text or "")
      if age * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50) >= n then m.full = true end
    end
    if m and m.full then
      local okU, ui = pcall(require("src.xd.Xd7Ui").get, self.f)
      if okU and ui and ui.g then
        local ox, oy, s = require("src.xd.Xd20Menu").view(L)
        pcall(require("src.xd.Xd20Menu").yesNo, ui, self.f, fg.sel == 1, ox, oy, s, fg.st)
      end
    end
  elseif fg.stage == "out" then
    black(age / M.FADE.out)
  elseif fg.stage == "pick" or fg.stage == "pickOut" then
    black(1)
    local f = self.f
    if fg.stage == "pickOut" and not f.evo30Pick then f.evo30Pick = fg.lastPick end
    if f.evo30Pick then fg.lastPick = f.evo30Pick; pcall(require("src.xd.Xd35Learn").drawPick, f, L) end
    if fg.stage == "pickOut" then f.evo30Pick = nil; black(age / M.FADE.pickOut)
    else black(1 - age / M.FADE.pickIn) end
  elseif fg.stage == "backIn" then
    black(1 - age / M.FADE.backIn)
  end
  g.setColor(1, 1, 1, 1)
  return true
end

function M.install()
  if M._done then return end
  M._done = true
  local B20 = require("src.colosseum.battle.Battle20")
  local oStart, oKey, oDraw = B20.startForget, B20.forgetKey, B20.drawForget
  B20.startForget = function(self, e)
    if M.ON and isXd(self) then return M.start(self, e) end
    return oStart(self, e)
  end
  B20.forgetKey = function(self, key)
    if self.forget and self.forget.xd49 then return M.key(self, key) end
    return oKey(self, key)
  end
  B20.drawForget = function(self, ui)
    if self.forget and self.forget.xd49 then return end -- drawn over XD's HUD (M.draw)
    return oDraw(self, ui)
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oTouch = BA.touchpressed
  BA.touchpressed = function(self, x, y, ...)
    if self.phase == "forget20" and self.forget and self.forget.xd49 then return M.touch(self, x, y) end
    return oTouch(self, x, y, ...)
  end
  pcall(function() require("src.xd.Xd48Learn").ON = false end) -- r48's after-the-battle chain stands down (the move is asked here)
end

return M
