-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 28 XD-STORY (-- xd28s): THE ENDING AND THE STAFF ROLL (installed by Xd24Story).
-- D6_dome_2F's ev_last_fight ends with 38.49 (183, 0, 0, 0x05960008): floor 183 is not a room. Its floor row
-- (common_rel's floor table, row 265: area 14, no characters / entries, archive 0x9CC = ending_event.fsys,
-- a dummy) carries three FUNCTIONS at +0x1C / +0x20 / +0x24 (relocations into start.dol), like the menu
-- floors (FORMATS "Round 28 (XD-STORY)"):
--   * floor 183 (THE ENDING): init 0x800865F8 = the screen to black (0x801A7854 (2, 0.0), 0x801A770C (1)),
--     the THP player on movie 0x8EB (`ending`, 0x801E3D8C), the song slot 8 stopped (0x80183744 (8, 0, 0x7F));
--     update 0x8008652C = wait while the movie plays (0x801E3D1C; no button skips it), the song slot faded
--     (0x801836A0 (8, 1000 ms, 0, 0x7F)), then: came from floor 0x4A (D6_dome_2F) and value 0x8EA (2282) set
--     -> floor 0x8C (140, M5_labo_1F) entry 0 (0x801202E0 (0x8C, 0)); came from 0x4A without it -> the menu
--     floor 0x39F (927, the staff roll); from anywhere else -> the field (0x384);
--     exit 0x800864F4 = fade 3 (0x801A7854 (3, 0.0)).
--   * floor 927 (THE STAFF ROLL, row 136): init 0x800864C4 (the black), update 0x800861B0 =
--     (unless the previous process was the field, 0x384) the SAVE QUESTION in a loop: start.dol message
--     0x3C38 (15416 "Your progress up to now will be saved. Is that okay?") + YES / NO at (0x3C, 0xAA)
--     (0x80065180, cursor on YES); YES -> the card save (0x801CE5AC; a card holding another file asks 0x3BF3
--     "overwrite?" first), NO -> 0x3C39 (15417 "If you do not save now ...") + YES / NO (cursor on NO):
--     YES = go on unsaved, NO = the first question again. Then the THP player on movie 0x7DD (`staffroll`),
--     the song slot 8 stopped; while it plays a clock (0x8005C230, seconds) runs and sound 0xE0 is played
--     from 186.16 s (0x8010EE54 (0xE0, 0)) and stopped at 193.12 s (0x8010ED88 (0xE0)) (the doubles at
--     r2 - 0x7640 / - 0x7648); at the movie's end the song slot is stopped, process 0x384 (the field) and
--     0x8011E954 (0, 0x05960008): the field again, the common script's function 8 on the arrival.
-- The port: the same order over a black screen (the field frozen: its scripts, walking and drawing; the
-- movie drawn 4:3 over the whole view's height), the questions in the field's own text box / YES / NO.
-- RECONSTRUCTED: the field after the staff roll = the RESTART SPOT ev_last_fight set right before (38.21:
-- floor 138, M5_apart_1F, entry 2 - 0x8011E954's own target is not read); the YES save is written once
-- the player stands there (the port's save keeps the player's room: written over the black floor it would
-- CONTINUE in Citadark's dome) - as Colosseum's Ending48; the card's "overwrite?" never shows (the port's
-- save is always this game's); the staff roll's clock = the time since its movie started.
-- No game data here.

local M = { ON = true }
M.FLOOR_ENDING, M.FLOOR_STAFF = 183, 927
M.MOVIE_ENDING, M.MOVIE_STAFF = 0x8EB, 0x7DD
M.FROM_DOME = 0x4A
M.VAL_SKIP = 0x8EA
M.LAB = { floor = 0x8C, entry = 0 }
M.MSG_SAVE, M.MSG_NOSAVE = 0x3C38, 0x3C39
M.SE = { id = 0xE0, on = 186.16, off = 193.12 }
M.DEFAULT_SPOT = { a = 138, mode = 2 }
M.stats = { endings = 0, staffrolls = 0, asked = 0, saved = 0, unsaved = 0, lab = 0, field = 0, se = 0, missing = 0 }

local function log(s, msg)
  M.stats.last = msg
  if s and s.log then pcall(s.log, s, "xd28s ending: " .. msg) end
end

-- (pure) where the ending floor goes after its movie: "lab" / "staff" / "field" (0x8008652C)
function M.afterEnding(fromFloor, skipVal)
  if fromFloor == M.FROM_DOME then
    if (skipVal or 0) ~= 0 then return "lab" end
    return "staff"
  end
  return "field"
end

-- (pure) the save question's step: answer to question 1 / 2 -> "save" / "nosave" / "ask2" / "ask1"
function M.answer(q, pick)
  if q == 1 then return pick == 0 and "save" or "ask2" end
  return pick == 0 and "nosave" or "ask1"
end

-- (pure) the staff roll's sound 0xE0 at clock t: "on" / "off" / nil (no change), given whether it plays
function M.seStep(t, playing)
  if t >= M.SE.off then if playing then return "off" end return nil end
  if t >= M.SE.on and not playing then return "on" end
  return nil
end

-- (pure) the movie's rectangle: 4:3 over the whole view's height, centred
function M.rect(view)
  local h = view.h
  local w = h * 4 / 3
  if w > view.w then w = view.w; h = w * 3 / 4 end
  return view.x + (view.w - w) / 2, view.y + (view.h - h) / 2, w, h
end

local function Movie() return require("src.xd.Xd22Movie") end

local function stopMusic()
  pcall(function() require("src.xd.XdMusic").stop() end)
end

local function startMovie(s, e, id, why)
  local m = Movie().start(s, id, false, why)
  if not m then M.stats.missing = M.stats.missing + 1 end
  e.movie = m
  e.t = 0
  return m
end

local function restartSpot(s)
  local r = s.state and s.state.restart20
  if not (r and r.a and r.a ~= 0) then r = M.DEFAULT_SPOT end
  return r
end

-- leave the black floors: a floor change through the field's own path
local function toFloor(s, e, rid, entry, why)
  local f = s.f
  f.black28 = nil
  s.end28 = nil
  s.floorAsked = false
  local i, rec = s:roomOfRid(rid)
  log(s, ("%s -> floor %d entry %d (%s)%s"):format(why, rid, entry, tostring(rec and rec.archive), e.save and ", save after the arrival" or ""))
  if e.save and rec then f.post28 = { room = rec.archive, t = 0 } end
  s.floorAsked = true
  pcall(s.floorChange, s, rid, entry)
end

-- the staff roll floor (927): the save question, then the movie
local function staffroll(s, e)
  local f = s.f
  M.stats.staffrolls = M.stats.staffrolls + 1
  e.floor, e.phase = M.FLOOR_STAFF, "ask"
  local ev = f.events
  local function play()
    e.phase = "staff"
    stopMusic()
    startMovie(s, e, M.MOVIE_STAFF, "the staff roll (floor 927)")
    if not e.movie then e.phase = "staffdone" end
  end
  local ask
  local function q(id, n)
    M.stats.asked = M.stats.asked + 1
    local ok = ev and ev:openText(id, nil, function()
      ev:openChoice(function(pick)
        local step = M.answer(n, pick)
        if step == "save" then e.save = true; M.stats.saved = M.stats.saved + 1; play()
        elseif step == "nosave" then M.stats.unsaved = M.stats.unsaved + 1; play()
        elseif step == "ask2" then q(M.MSG_NOSAVE, 2)
        else ask() end
      end)
    end)
    if not ok then play() end
  end
  ask = function() q(M.MSG_SAVE, 1) end
  ask()
end

-- floor 183 entered (38.49): the ending
function M.begin(s, rid, entry)
  local f = s.f
  M.stats.endings = M.stats.endings + 1
  local from = s.rec and s.rec.field and s.rec.field.rid
  local e = { floor = M.FLOOR_ENDING, from = from, phase = "ending", t = 0 }
  s.end28 = e
  f.black28 = e
  M.hook(f)
  stopMusic()
  log(s, ("floor %d from floor %s: the movie `ending`"):format(rid, tostring(from)))
  startMovie(s, e, M.MOVIE_ENDING, "the ending (floor 183)")
  if not e.movie then e.phase = "endingdone" end
  return true
end

function M.update(s, dt)
  local e = s and s.end28
  if not e then return end
  local f = s.f
  if e.movie and e.movie.mv then
    local done = e.movie.mv:update(dt)
    e.t = e.t + (dt or 0)
    if e.phase == "staff" then
      local st = M.seStep(e.t, e.se)
      if st == "on" then e.se = true; M.stats.se = M.stats.se + 1; pcall(function() require("src.xd.Xd19Audio").play(f.cache, M.SE.id) end)
      elseif st == "off" then e.se = false; pcall(function() require("src.xd.Xd19Audio").stop(M.SE.id) end) end
    end
    if done then
      pcall(e.movie.mv.stop, e.movie.mv)
      e.movie = nil
      e.phase = e.phase == "ending" and "endingdone" or (e.phase == "staff" and "staffdone" or e.phase)
    end
  end
  if e.phase == "endingdone" then
    pcall(function() require("src.xd.XdMusic").fadeOut(1.0) end)
    local St = require("src.xd.XdState")
    local where = M.afterEnding(e.from, s.state and St.val(s.state, M.VAL_SKIP))
    log(s, ("the movie `ending` ended (from %s): %s"):format(tostring(e.from), where))
    if where == "lab" then M.stats.lab = M.stats.lab + 1; return toFloor(s, e, M.LAB.floor, M.LAB.entry, "value 2282") end
    if where == "staff" then return staffroll(s, e) end
    local r = restartSpot(s)
    M.stats.field = M.stats.field + 1
    return toFloor(s, e, r.a, r.mode or 0, "the field")
  elseif e.phase == "staffdone" then
    if e.se then e.se = false; pcall(function() require("src.xd.Xd19Audio").stop(M.SE.id) end) end
    stopMusic()
    local r = restartSpot(s)
    M.stats.field = M.stats.field + 1
    return toFloor(s, e, r.a, r.mode or 0, "after the staff roll, the field")
  end
end

-- the YES save once the player stands in the restart room
function M.tick(f, dt)
  local p = f.post28
  if not p then return end
  p.t = p.t + (dt or 0)
  if p.t > 60 then f.post28 = nil; return end
  local ev = f.events
  local busy = ev and (ev.phase or ev.box)
  if f.rec and f.rec.archive == p.room and not busy and p.t > 1.0 then
    f.post28 = nil
    local s = f.scripts
    if s and s.state then
      local okS = pcall(require("src.xd.XdState").save, s.state)
      if okS then M.stats.saved_written = (M.stats.saved_written or 0) + 1 end
      log(s, "saved in " .. tostring(p.room))
    end
  end
end

function M.draw(f, L)
  local e = f.black28
  if not (e and L and L.view) then return false end
  local g = love.graphics
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  local m = e.movie
  if m and m.mv and m.mv.image then
    local x, y, w, h = M.rect(L.view)
    m.mv:draw(x, y, w, h)
  end
  g.setColor(1, 1, 1, 1)
  return true
end

-- the field frozen under the black floors: only its text box / YES / NO and the movie run
function M.hook(f)
  if f._xd28hook then return end
  f._xd28hook = true
  local oUpdate, oDraw3d = f.update, f.draw3d
  f.update = function(self, dt, ...)
    if self.post28 then pcall(M.tick, self, dt) end
    if self.black28 then
      local s = self.scripts
      local ok, err = pcall(M.update, s, dt)
      if not ok then log(s, "update: " .. tostring(err)); self.black28 = nil; if s then s.end28 = nil end end
      local ev = self.events
      if ev and ev.box and ev.updateBox then pcall(ev.updateBox, ev, dt) end
      pcall(function() require("src.xd.XdMusic").update(dt) end)
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      return
    end
    return oUpdate(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    if self.black28 then return M.draw(self, L) end
    return oDraw3d(self, L, ...)
  end
  -- the movie over the whole window (as Colosseum's credits, field/Ending45): the field's 3D pass draws into its
  -- own canvas / shader state, where a picture drawn from draw3d came out black (seen in play: r28 f3)
  local oDraw = f.draw
  f.draw = function(self, ...)
    local e = self.black28
    local m = e and e.movie
    if m and m.mv then
      local g = love.graphics
      g.clear(0, 0, 0, 1)
      local w, h = g.getDimensions()
      local x, y, rw, rh = M.rect({ x = 0, y = 0, w = w, h = h })
      pcall(m.mv.draw, m.mv, x, y, rw, rh)
      return
    end
    return oDraw(self, ...)
  end
  for _, name in ipairs({ "keypressed", "gamepadpressed", "touchpressed" }) do
    local o = f[name]
    if o then
      f[name] = function(self, ...)
        if self.black28 then
          local ev = self.events
          if ev and (ev.box or ev.choiceBox) then return o(self, ...) end
          return
        end
        return o(self, ...)
      end
    end
  end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oFc = XS.floorChange
  XS.floorChange = function(s, rid, entry)
    if M.ON and rid == M.FLOOR_ENDING and s.f then
      local ok, r = pcall(M.begin, s, rid, entry)
      if ok and r then return end
      log(s, "begin: " .. tostring(r))
    end
    return oFc(s, rid, entry)
  end
end

return M
