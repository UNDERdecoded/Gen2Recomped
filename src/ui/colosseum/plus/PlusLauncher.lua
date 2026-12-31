-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ on the launcher's Colosseum card.
--
-- A COLOSSEUM+ button in the card's tool row (next to Touch Controls) opens a
-- small modal: pick one of three COLOSSEUM+ slots, then CONTINUE or NEW GAME
-- (a used slot asks before it is started over). The choice is filed with
-- PlusMode.request and Play starts the game; PlusBoot takes it from there.
-- The vanilla Play button and the vanilla save are not changed.
--
-- Input: mouse / touch on the rows; keyboard P (or +) opens it on the
-- Colosseum page, arrows / W S move, Enter / Space / Z choose, Esc /
-- Backspace go back; pad Y opens it, D-pad moves, A chooses, B goes back
-- (the launcher's virtual cursor can also click the rows).
--
-- RomImporter has single "-- plus" lines in its tool row, draw, mousepressed,
-- keypressed and gamepadpressed that call into here.

local M = {}

M.VERSION = "colosseum"
M.LABEL = "HEART OF ORRE" -- cprename1: COLOSSEUM: HEART OF ORRE (short form on the tool-row button)
M.FRESH = 0.3 -- seconds a drawn button stays clickable (the card is on screen)

local function Mode() return require("src.colosseum.plus.PlusMode") end
local function now() return love.timer and love.timer.getTime() or os.clock() end
local function inside(r, x, y)
  if not r then return false end
  local w, h = r.width or r.w, r.height or r.h
  return x >= r.x and y >= r.y and x < r.x + w and y < r.y + h
end

-- the card's tool row (RomImporter, the game panel): one more button
function M.tools(imp, version, tools, ready)
  if version ~= M.VERSION then imp._coloPlusT = nil; return end
  tools[#tools + 1] = { rect = "coloPlusRect", label = M.LABEL, enabled = ready and true or false }
  imp._coloPlusT = now()
  imp._coloPlusReady = ready and true or false
end

local function onPage(imp)
  return imp._coloPlusT ~= nil and now() - imp._coloPlusT < M.FRESH
end

-- ---- the modal ------------------------------------------------------------------------
function M.open(imp)
  if not imp._coloPlusReady then return false end
  imp._coloPlus = { state = "slots", sel = 1, slots = Mode().slots() }
  return true
end

function M.close(imp) imp._coloPlus = nil end

function M.rows(m)
  local out = {}
  if m.state == "slots" then
    for i, s in ipairs(m.slots) do
      out[#out + 1] = { id = "slot", slot = i, label = ("SLOT %d"):format(i),
        detail = s.damaged and "save files (damaged + state)" or s.used and ("%s   %s   quests done %d"):format(Mode().formatTime(s.time), tostring(s.room and s.room.id or "-"), s.quests or 0) or "empty" } -- story56
    end
    out[#out + 1] = { id = "back", label = "BACK" }
  elseif m.state == "slot" then
    local s = m.slots[m.slot]
    if s.used and s.canContinue ~= false then out[#out + 1] = { id = "continue", label = "CONTINUE", detail = s.damaged and "+ progress unreadable: the game save goes on" or Mode().formatTime(s.time) } end -- story56: (a slot whose + state is cut but whose game save loads still continues)
    out[#out + 1] = { id = "new", label = "NEW GAME", detail = s.used and "starts this slot over" or nil }
    if s.used and s.canContinue ~= false then out[#out + 1] = { id = "cinema", label = "CINEMATICS", detail = "watch the HEART OF ORRE cutscenes again" } end -- cpintro5 -- cprename1
    out[#out + 1] = { id = "back", label = "BACK" }
  elseif m.state == "cine" then -- cpintro5: the CpiReplay entries (locked ones stay listed, greyed)
    local okR, R = pcall(require, "src.colosseum.plus.intro.CpiReplay")
    local flags = m.slots[m.slot] and m.slots[m.slot].flags
    for _, e in ipairs(okR and R.list() or {}) do
      local open = R.unlocked(e, flags)
      out[#out + 1] = { id = "cine_entry", cine = e.id, label = e.label, locked = not open or nil, detail = open and e.detail or ("LOCKED - " .. tostring(e.fn and (e.detail or "not seen yet") or "coming later")) }
    end
    out[#out + 1] = { id = "back", label = "BACK" }
  elseif m.state == "start" then
    out[#out + 1] = { id = "start_prologue", label = "YES", detail = "PROLOGUE: LAST JOB - Wes's last night in Team Snagem, then the game's own opening" } -- plus18: NEW GAME asks "Play the prologue first?"
    out[#out + 1] = { id = "start_normal", label = "NO", detail = "THE OPENING - the game's own opening, as a new game" } -- plus18
    if Mode().editorEnabled() then out[#out + 1] = { id = "start_phenac", label = "DEV: START AT PHENAC", detail = "test start (developers): Phenac City, story at the arrival" } end -- plus17: (the dev start only with the editor's gate)
  elseif m.state == "confirm" then
    out[#out + 1] = { id = "yes", label = "YES, START OVER", detail = ("slot %d's HEART OF ORRE progress is erased"):format(m.slot) } -- cprename1
    out[#out + 1] = { id = "no", label = "NO" }
  end
  return out
end

function M.back(imp)
  local m = imp._coloPlus
  if not m then return end
  if m.state == "slots" then M.close(imp)
  elseif m.state == "start" then m.state, m.sel = "slot", 1
  elseif m.state == "cine" then m.state, m.sel = "slot", 1 -- cpintro5
  elseif m.state == "slot" then m.state, m.sel = "slots", m.slot
  else m.state, m.sel = "slot", 1 end
  m.confirmed = nil
end

function M.launch(imp, slot, newGame, start, cinema) -- cpintro5: cinema = a CpiReplay id
  Mode().request(slot, newGame, start, cinema)
  M.close(imp)
  M.launched = { slot = slot, newGame = newGame, start = start, cinema = cinema }
  imp:play(M.VERSION)
  -- play() refused (not ready / busy): drop the request so a later vanilla Play stays vanilla
  if not imp._handedOff then Mode().take() end
end

function M.choose(imp, row)
  local m = imp._coloPlus
  if not (m and row) then return end
  if row.id == "back" or row.id == "no" then return M.back(imp) end
  if row.id == "slot" then m.slot, m.state, m.sel = row.slot, "slot", 1; return end
  if row.id == "continue" then return M.launch(imp, m.slot, false) end
  if row.id == "cinema" then m.state, m.sel = "cine", 1; return end -- cpintro5
  if row.id == "cine_entry" then if row.locked then return end; return M.launch(imp, m.slot, false, nil, row.cine) end -- cpintro5
  -- round 2: NEW GAME's start choice (the dev start only with the editor's gate)
  local function newGame()
    m.state, m.sel = "start", 2; do return end -- plus18: the question "Play the prologue first?" (YES / NO; the cursor on NO, as the game's own YES / NO opens) -- plus17: always the start choice (THE OPENING / PROLOGUE: LAST JOB; the dev start only with the editor's gate)
    if Mode().editorEnabled() then m.state, m.sel = "start", 1; return end
    return M.launch(imp, m.slot, true, "normal")
  end
  if row.id == "new" then
    if m.slots[m.slot].used then m.state, m.sel = "confirm", 2; return end
    return newGame()
  end
  if row.id == "yes" then return newGame() end
  if row.id == "start_normal" then return M.launch(imp, m.slot, true, "normal") end
  if row.id == "start_phenac" then return M.launch(imp, m.slot, true, "phenac") end
  if row.id == "start_prologue" then return M.launch(imp, m.slot, true, "prologue") end -- plus17
end

function M.move(imp, d)
  local m = imp._coloPlus
  local n = #M.rows(m)
  m.sel = (m.sel - 1 + d) % n + 1
end

-- ---- input hooks (true = taken) ----------------------------------------------------------
function M.mousepressed(imp, x, y, button)
  local m = imp._coloPlus
  if m then
    if button ~= 1 then return true end
    for i, r in ipairs(m.rects or {}) do
      if inside(r, x, y) then m.sel = i; M.choose(imp, M.rows(m)[i]); return true end
    end
    if m.panel and not inside(m.panel, x, y) then M.close(imp) end
    return true
  end
  if button == 1 and onPage(imp) and inside(imp.coloPlusRect, x, y) then return M.open(imp) end
  return false
end

function M.keypressed(imp, key)
  local m = imp._coloPlus
  if m then
    if key == "up" or key == "w" then M.move(imp, -1)
    elseif key == "down" or key == "s" or key == "tab" then M.move(imp, 1)
    elseif key == "return" or key == "kpenter" or key == "space" or key == "z" then M.choose(imp, M.rows(m)[m.sel])
    elseif key == "escape" or key == "backspace" or key == "x" then M.back(imp) end
    return true
  end
  if onPage(imp) and (key == "p" or key == "kp+" or key == "=") then return M.open(imp) end
  return false
end

function M.gamepadpressed(imp, button)
  local okMap, GM = pcall(require, "src.core.GamepadMap")
  local action = okMap and GM.mapGamepadButton(button) or button
  local m = imp._coloPlus
  if m then
    if button == "dpup" then M.move(imp, -1)
    elseif button == "dpdown" then M.move(imp, 1)
    elseif action == "a" then M.choose(imp, M.rows(m)[m.sel])
    elseif action == "b" or button == "back" then M.back(imp) end
    return true
  end
  if onPage(imp) and (action == "y" or button == "y") then return M.open(imp) end
  return false
end

-- ---- drawing -------------------------------------------------------------------------
function M.draw(imp)
  local m = imp._coloPlus
  if not m then return end
  local g = love.graphics
  local W, H = g.getDimensions()
  local s = imp._s or 1
  g.setColor(0, 0, 0, 0.6)
  g.rectangle("fill", 0, 0, W, H)
  local rows = M.rows(m)
  local titleF = imp.labelFont or g.getFont()
  local rowF = imp.saveBtnFont or g.getFont()
  local hintF = imp.hintFont or g.getFont()
  local rowH = math.floor(rowF:getHeight() + hintF:getHeight() + 22 * s)
  local pw = math.min(W - 32, math.floor(560 * s))
  local ph = math.floor(titleF:getHeight() + hintF:getHeight() * 2 + 48 * s + #rows * (rowH + 8 * s))
  local px, py = math.floor((W - pw) / 2), math.floor((H - ph) / 2)
  m.panel = { x = px, y = py, width = pw, height = ph }
  g.setColor(0.06, 0.09, 0.2, 0.97)
  g.rectangle("fill", px, py, pw, ph, 14 * s, 14 * s)
  g.setColor(0.95, 0.72, 0.18, 1)
  g.setLineWidth(2)
  g.rectangle("line", px, py, pw, ph, 14 * s, 14 * s)
  g.setLineWidth(1)
  local y = py + 16 * s
  g.setFont(titleF)
  g.printf(m.state == "cine" and "CINEMATICS" or (m.state == "confirm" and "START OVER?" or (m.state == "start" and "Play the prologue first?" or (m.state == "slot" and ("HEART OF ORRE  SLOT %d"):format(m.slot) or "HEART OF ORRE"))), px, y, pw, "center") -- cprename1 -- plus18: (the NEW GAME question) -- cpintro5: CINEMATICS
  y = y + titleF:getHeight() + 6 * s
  g.setFont(hintF)
  g.setColor(0.8, 0.85, 1, 1)
  g.printf("A separate save. Your Pokemon Colosseum save is never touched.", px + 16 * s, y, pw - 32 * s, "center")
  y = y + hintF:getHeight() * 2 + 14 * s
  m.guard = m.state == "confirm"
  m.rects = {}
  for i = 1, #rows do m.rects[i] = { x = px + 20 * s, y = y + (i - 1) * (rowH + 8 * s), width = pw - 40 * s, height = rowH } end
  require("src.import.PopupPointer").follow(imp, m, m.state) -- ptr1: the row under the mouse / the pad's cursor is the highlighted one
  for i, r in ipairs(rows) do
    local rect = { x = px + 20 * s, y = y, width = pw - 40 * s, height = rowH }
    m.rects[i] = rect
    local sel = i == m.sel
    g.setColor(sel and 0.95 or 0.18, sel and 0.72 or 0.22, sel and 0.18 or 0.36, sel and 1 or 0.9)
    g.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 10 * s, 10 * s)
    g.setFont(rowF)
    g.setColor(sel and 0.08 or 1, sel and 0.05 or 1, sel and 0.02 or 1, r.locked and 0.45 or 1) -- cpintro5: a locked cinematic is greyed
    g.print(require("src.achievements.View").fit(rowF, r.label, rect.width - 32 * s), rect.x + 16 * s, rect.y + 8 * s)
    if r.detail then
      g.setFont(hintF)
      g.setColor(sel and 0.15 or 0.75, sel and 0.1 or 0.8, sel and 0.05 or 0.95, 1)
      g.print(require("src.achievements.View").fit(hintF, r.detail, rect.width - 32 * s), rect.x + 16 * s, rect.y + 10 * s + rowF:getHeight())
    end
    y = y + rowH + 8 * s
  end
  g.setColor(1, 1, 1, 1)
end

return M
