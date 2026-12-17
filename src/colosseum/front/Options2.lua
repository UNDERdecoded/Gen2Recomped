-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TOP MENU'S OPTIONS PAGE (front round 2), for front/FrontEnd. No love.* outside draw.
--
-- FROM THE GAME'S CODE (start.dol, USA): OPTIONS (0x80020C9C) waits for window 0xAA to
-- close, opens windows 0x7F (the help box), 0x80 (three rows), 0x7C (the title bar),
-- 0x7D / 0x7E (the row marks) and runs 0x7B (the values) as a task. Its per-frame
-- controller 0x80020618: up / down move the row 0..2 (struct 0x803A1FC8 +0x00); on row 0
-- left / right set the SOUND mode (0x80166CC0: STEREO / MONO), on row 1 the RUMBLE system
-- flag (0x80135030(0, 9, v)) - switching it on rumbles pad 1 once (0x800F78A4: strength
-- 0xFF, 0x1E frames); the marks pulse at scale 1.1 + 0.1 sin (0x8002092C / 0x800209BC /
-- 0x80020A4C: one per row, shown on the chosen row only). B (the task returns < 0) puts
-- the sound mode and the rumble flag back as they were on entry; A on row 2 leaves keeping
-- them; when the rumble flag changed and a save exists the game asks 0x3D82 (save now?)
-- with YES / NO at (0x3C, 0xAA) and saves (0x801D0748 7, 2) - the port's options are saved
-- at once (ColoOptionsSettings), so the question is not asked (RECONSTRUCTED).
-- RECONSTRUCTED: where the marks sit (the windows' rows are drawn as the table says; the
-- marks go to the chosen row's label), the values' colours (the chosen one white, the
-- other dimmed).

local O = {}
O.WIN = { HELP = 0x7F, ROWS = 0x80, TITLE = 0x7C, MARKS = 0x7D, MARK2 = 0x7E, VALUES = 0x7B }
O.ROWS = 3
O.VALUE_EL = { [0] = { stereo = 1313, mono = 1312 }, [1] = { on = 1311, off = 1310 } }
O.HILITE = { [0] = 1297, 1298, 1299 }
O.DIM = { [0] = 1300, 1301, 1302 }
O.LABEL = { [0] = 1305, 1304, 1303 }
O.RUMBLE_PULSE = { strength = 0xFF, frames = 0x1E }
O.TITLE_EL, O.TITLE_MSG = 1326, 0x1932 -- front round 9: the title bar's text (0x800205C8)
O.FRAME_SPRITE = 0x192 -- front round 9: the chosen value's frame (0x80020BA0)
O.BOX = { stereo = 1317, mono = 1316, on = 1314, off = 1315 }

-- front round 10: in a COLOSSEUM+ run the page gets a fourth row, SHINY ODDS (the port's option, runmodes/Shiny1),
-- between Rumble and Done, in the game's row style: the four rows close up to fit above the help box (rows every
-- 57 px from 116 instead of 75; RECONSTRUCTED - the game has three rows), the new row reuses the Done row's bars,
-- its label is the font's (the game's row labels are pictures), its value sits in the value frame, left / right step
-- through the odds. O.SHINY_OFF = true keeps three rows.
O.SHINY_OFF = false
O.Y = { [0] = 116, 192, 267 }
O.Y4 = { [0] = 116, 173, 230, 287 }
O.GAME_ROW = { [0] = 0, [1] = 1, [3] = 2 } -- 4-row page row -> the game row whose graphics it uses
O.SHINY_HELP = "Change the odds of finding a shiny POK\195\169MON." -- RECONSTRUCTED port line

function O.new(plus)
  local S = require("src.colosseum.ColoOptionsSettings")
  local shiny = false
  if plus and not O.SHINY_OFF then
    pcall(function() require("src.colosseum.runmodes.Shiny1").options(S) end)
    shiny = S.BY_ID.shinyOdds ~= nil
  end
  local doc = S.doc()
  return { row = 0, shiny = shiny, entry = { soundMode = S.get(doc, "soundMode"), vibration = S.get(doc, "vibration"), shinyOdds = shiny and S.get(doc, "shinyOdds") or nil }, t = 0 }
end
function O.rows(st) return st.shiny and 4 or O.ROWS end
-- the row that leaves the page (Done)
function O.doneRow(st) return st.shiny and 3 or 2 end
-- the next odds value (pure): dir -1 / +1 through the option's values
function O.stepValue(values, v, dir)
  local k = 1
  for i, x in ipairs(values or {}) do if x == v then k = i end end
  k = math.max(1, math.min(#(values or {}), k + dir))
  return values and values[k]
end

local function setting(id, v)
  local S = require("src.colosseum.ColoOptionsSettings")
  local doc = S.doc()
  if S.get(doc, id) == v then return false end
  S.set(doc, id, v)
  pcall(S.save)
  pcall(S.apply, id)
  return true
end

-- pure-ish: one action; returns "close" when the page leaves
function O.action(st, a, sound)
  local nrows = O.rows(st)
  if a == "up" then st.row = (st.row - 1) % nrows; sound("move")
  elseif a == "down" then st.row = (st.row + 1) % nrows; sound("move")
  elseif (a == "left" or a == "right") and st.shiny and st.row == 2 then -- front r10: SHINY ODDS
    local S = require("src.colosseum.ColoOptionsSettings")
    local e = S.BY_ID.shinyOdds
    local v = O.stepValue(e and e.values, S.get(S.doc(), "shinyOdds"), a == "left" and -1 or 1)
    if v ~= nil and setting("shinyOdds", v) then sound("move") end
  elseif (a == "left" or a == "right") and st.row == 0 then
    if setting("soundMode", a == "left" and "stereo" or "mono") then sound("move") end
  elseif (a == "left" or a == "right") and st.row == 1 then
    -- (ColoOptionsSettings.apply rumbles once when it is switched on, as 0x80020618 does)
    if setting("vibration", a == "left") then sound("move") end
  elseif a == "b" then
    -- the task returned < 0: the entry values come back
    setting("soundMode", st.entry.soundMode)
    setting("vibration", st.entry.vibration)
    if st.shiny and st.entry.shinyOdds ~= nil then setting("shinyOdds", st.entry.shinyOdds) end -- front r10
    sound("cancel")
    return "close"
  elseif (a == "a" or a == "start") and st.row == O.doneRow(st) then
    sound("decide")
    return "close"
  end
  return nil
end

function O.scale(t) return 1.1 + 0.1 * math.sin(2 * math.pi * (t % 1)) end

-- front round 10: the game row (0..2) an element of the rows' windows belongs to, by its y (nil = none)
function O.gameRowOf(y)
  for g = 0, 2 do if y >= O.Y[g] - 16 and y < O.Y[g] + 60 then return g end end
  return nil
end
-- the four-row page's shift for a game row g (pure): its new row's y - its own
function O.shift(g)
  for r, gg in pairs(O.GAME_ROW) do if gg == g then return O.Y4[r] - O.Y[g] end end
  return 0
end

-- front round 10: the four-row page (a + run): the game's three rows moved to rows 0 / 1 / 3, SHINY ODDS at row 2
function O.draw4(st, W, ui, help, textOf)
  local S = require("src.colosseum.ColoOptionsSettings")
  local doc = S.doc()
  local mono = S.get(doc, "soundMode") == "mono"
  local vib = S.get(doc, "vibration") and true or false
  local function shifted(id, extra)
    local els = {}
    for _, el in ipairs(W:elements(id)) do
      local e = el.e
      local g = O.gameRowOf(e.y)
      if g then els[el.i] = { x = e.x, y = e.y + O.shift(g), r = 255, g = 255, b = 255, a = 255 } end
    end
    for k, v in pairs(extra or {}) do els[k] = v end
    return els
  end
  W:drawWindow(ui, O.WIN.TITLE, { label = function(el)
    if el.i == O.TITLE_EL then return ((W:label(O.TITLE_MSG, ui, 1) or ""):gsub("^[%z\1-\31]+", "")), { 1, 1, 1, 1 }, 1, "left" end
  end })
  local gsel = O.GAME_ROW[st.row] -- nil on the SHINY ODDS row
  local skip = {}
  for g = 0, 2 do if g ~= gsel then skip[O.HILITE[g]] = true else skip[O.DIM[g]] = true end end
  local els = shifted(O.WIN.ROWS)
  if gsel then
    local hl = W.doc.elements[O.HILITE[gsel]]
    if hl then local k = O.scale(st.t); els[O.HILITE[gsel]] = { x = hl.x, y = hl.y + O.shift(gsel), sx = k, sy = k, r = 255, g = 255, b = 255, a = 255 } end
  end
  W:drawWindow(ui, O.WIN.ROWS, { skip = skip, els = els })
  -- the SHINY ODDS row: the Done row's bars at row 2
  local dy2 = O.Y4[2] - O.Y[2]
  local only = { [1296] = true, [st.row == 2 and O.HILITE[2] or O.DIM[2]] = true }
  local skip2, els2 = {}, {}
  for _, el in ipairs(W:elements(O.WIN.ROWS)) do
    if not only[el.i] then skip2[el.i] = true
    else
      local e = el.e
      local k = (el.i == O.HILITE[2]) and O.scale(st.t) or 1
      els2[el.i] = { x = e.x, y = e.y + dy2, sx = k, sy = k, r = 255, g = 255, b = 255, a = 255 }
    end
  end
  W:drawWindow(ui, O.WIN.ROWS, { skip = skip2, els = els2, noAnim7 = true })
  W:drawWindow(ui, mono and O.WIN.MARK2 or O.WIN.MARKS, { els = shifted(mono and O.WIN.MARK2 or O.WIN.MARKS) })
  local tex, sp = W:sprite(O.FRAME_SPRITE)
  local box0 = W.doc.elements[O.BOX.stereo]
  if tex and sp then
    for _, id in ipairs({ mono and O.BOX.mono or O.BOX.stereo, vib and O.BOX.on or O.BOX.off }) do
      local b = W.doc.elements[id]
      if b then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, b.x, b.y + O.shift(O.gameRowOf(b.y) or 0), sp.w, sp.h) end
    end
    if box0 then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, box0.x, box0.y - O.Y[0] + O.Y4[2], sp.w, sp.h) end
  end
  W:drawWindow(ui, O.WIN.VALUES, { els = shifted(O.WIN.VALUES), label = function(el)
    local e = el.e
    if e.m and e.m > 0 then
      local s = (W:label(e.m, ui, 1) or ""):gsub("^[%z\1-\31]+", "")
      return s, { 1, 1, 1, 1 }, 1
    end
  end })
  -- the row's label (font; the game's labels are pictures) and its value in the value frame
  local lab = W.doc.elements[O.LABEL[1]]
  local th = ui:lineHeight(1)
  local y2 = O.Y4[2]
  local Sh = require("src.colosseum.runmodes.Shiny1")
  local e = S.BY_ID.shinyOdds
  ui:text(1, (e and e.label) or "SHINY ODDS", (lab and lab.x or 36) + 4, y2 + (53 - th) / 2, { color = { 1, 1, 1, 1 }, shadow = { 0.1, 0.1, 0.35, 1 } })
  if box0 then
    local v = Sh.label(S.get(doc, "shinyOdds"))
    ui:text(1, v, box0.x, box0.y - O.Y[0] + y2 + (box0.h - th) / 2, { color = { 1, 1, 1, 1 }, align = "center", w = box0.w })
  end
  W:drawWindow(ui, O.WIN.HELP, {})
  local A7 = require("src.colosseum.front.WinAnim7")
  local t9 = A7.tables9 and A7.tables9(W)
  local rowHelp = gsel and t9 and t9.optionsHelp and t9.optionsHelp[gsel]
  if rowHelp and rowHelp > 0 then
    local t = textOf and textOf(rowHelp) or (W:text(rowHelp) or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
    if t and t ~= "" then help = t end
  elseif not gsel then help = O.SHINY_HELP end
  if help and help ~= "" then
    local he = W.doc.elements[2698]
    local x, y = he and he.x or 95, he and he.y or 375
    for part in (help .. "\n"):gmatch("([^\n]*)\n") do ui:text(1, part, x, y, { color = { 1, 1, 1, 1 } }); y = y + 32 end
  end
end

-- draw on the front end's ui (between ui:begin and ui:finish)
function O.draw(st, W, ui, help, textOf)
  if st.shiny then return O.draw4(st, W, ui, help, textOf) end -- front r10
  local S = require("src.colosseum.ColoOptionsSettings")
  local doc = S.doc()
  local mono = S.get(doc, "soundMode") == "mono"
  local vib = S.get(doc, "vibration") and true or false
  local skip = {}
  for r = 0, O.ROWS - 1 do if r ~= st.row then skip[O.HILITE[r]] = true else skip[O.DIM[r]] = true end end
  -- front round 9: the title bar's text element 1326 (callback 0x800205C8: message r13 - 0x7FA0 [r13 - 0x64D0 = 0,
  -- set by 0x800205C0(0) on entry] = O.TITLE_MSG, white x the element's alpha, at the element's corner)
  W:drawWindow(ui, O.WIN.TITLE, { label = function(el)
    if el.i == O.TITLE_EL then return ((W:label(O.TITLE_MSG, ui, 1) or ""):gsub("^[%z\1-\31]+", "")), { 1, 1, 1, 1 }, 1, "left" end
  end })
  -- front round 9 (vs Dolphin): the chosen row's bar pulses (its callbacks 0x8002092C / 0x800209BC / 0x80020A4C scale
  -- the element by 1.1 + 0.1 sin - round 2 put that on a "mark"); window 0x7D (two speakers) shows in STEREO, 0x7E
  -- (one) in MONO (0x80020B34 / 0x80020ADC: the elements' hidden bit by 0x80166C74); element 1310's callback
  -- 0x80020BA0 draws sprite 0x192 (the value frame) at the chosen value's box (1317 STEREO / 1316 MONO, 1314 ON /
  -- 1315 OFF); both values' texts are white; the help line is the row's (0x80020EA4: 0x802E4EF0 + 4 row).
  local els = {}
  local hl = W.doc.elements[O.HILITE[st.row]]
  if hl then local k = O.scale(st.t); els[O.HILITE[st.row]] = { x = hl.x, y = hl.y, sx = k, sy = k, r = 255, g = 255, b = 255, a = 255 } end
  W:drawWindow(ui, O.WIN.ROWS, { skip = skip, els = els })
  W:drawWindow(ui, mono and O.WIN.MARK2 or O.WIN.MARKS, {})
  local tex, sp = W:sprite(O.FRAME_SPRITE)
  if tex and sp then
    for _, id in ipairs({ mono and O.BOX.mono or O.BOX.stereo, vib and O.BOX.on or O.BOX.off }) do
      local b = W.doc.elements[id]
      if b then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, b.x, b.y, sp.w, sp.h) end
    end
  end
  W:drawWindow(ui, O.WIN.VALUES, { label = function(el)
    local e = el.e
    if e.m and e.m > 0 then
      local s = (W:label(e.m, ui, 1) or ""):gsub("^[%z\1-\31]+", "")
      return s, { 1, 1, 1, 1 }, 1
    end
  end })
  W:drawWindow(ui, O.WIN.HELP, {})
  local A7 = require("src.colosseum.front.WinAnim7")
  local t9 = A7.tables9 and A7.tables9(W)
  local rowHelp = t9 and t9.optionsHelp and t9.optionsHelp[st.row]
  if rowHelp and rowHelp > 0 then
    local t = textOf and textOf(rowHelp) or (W:text(rowHelp) or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
    if t and t ~= "" then help = t end
  end
  if help and help ~= "" then
    local he = W.doc.elements[2698]
    local x, y = he and he.x or 95, he and he.y or 375
    for part in (help .. "\n"):gmatch("([^\n]*)\n") do ui:text(1, part, x, y, { color = { 1, 1, 1, 1 } }); y = y + 32 end
  end
end

return O
