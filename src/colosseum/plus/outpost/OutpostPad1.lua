-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, OUTPOST-PAD-1 (user: "we also need a lot more work to make the build mode workable with controller and
-- being able to access all features of it"): THE EDITOR'S CONTROLLER LAYOUT 2 and pad access to EVERY feature. -- opad1
--   VIEW (nothing focused):
--     L-STICK crosshair (the pivot)     R-STICK orbit        LT / RT zoom
--     LB / RB  the palette TABS (categories; while placing a blueprint: the previous / next blueprint)
--     D-PAD    LEFT / RIGHT turn (the piece in hand, the selection, a blueprint); UP / DOWN height (the selection rises /
--              lowers one grid step; with nothing selected: the level)
--     A place / select / dig / drop       B cancel (grab, blueprint, selection; twice with nothing to cancel = EXIT)
--     X delete the selection, or PICK UP the piece under the crosshair (select + grab it)       Y the RADIAL (3 pages)
--     START the PIECES palette -> START again the PROPERTIES PANEL -> START back      SELECT mode (place / select / dig)
--     L3 undo   R3 redo
--   PIECES (the palette has the pad): D-pad / L-stick pick a card, LB / RB tab, A take, START the panel, B back.
--   PANEL (the properties panel + the top bar have the pad): D-pad / L-stick move a gold frame over any button (TRANSFORM
--     fields, EDIT, ALIGN, LEVEL, ROOF / ARC builders, BLUEPRINTS: name (the on-screen keyboard), save selection / building
--     / base, duplicate building, import, the library list, place / export / share / delete), the panel scrolls to follow;
--     A presses; LB / RB jump between the sections; R-stick scrolls; B / START back. A numeric field: D-pad LEFT / RIGHT
--     -/+ one step (the grid, the snap angle, 0.1 size), UP / DOWN ten steps, A sets, B cancels.
--   RADIAL page 3 "MORE": tilt / roll, mirror Z, duplicate, group / ungroup, select the building, multi-select, angle snap
--     steps, build it, the panel.
--   PROMPTS: a row of the pad's own glyphs (Xbox letters, or the PlayStation shapes when the pad says so) for what each
--     button does right now, in place of the hint text.
-- opad2: OutpostPad2 sits on top and changes / adds: hold A (box select / lay a row), X = the SAME PIECE into the hand (hold X =
--   the PICK UP above), LT + LB / RB tilt, RT + LB / RB roll, trigger + A / X / Y, X on a palette card = favourite, the
--   radial's FAVS page, HELP, its own per-mode prompts with the player's button mapping. The final map: OutpostPad2.HELP.
-- M.ON = false: the cpopux1 layout (OutpostEditor.padPress) exactly as before. Keyboard / mouse / touch are not touched.

local M = {}
M.ON = true
M.FAMILY = nil -- nil = from the pad's name; "xbox" | "ps" forces the glyphs
M.stats = { presses = 0, panel = 0, panelMoves = 0, panelPress = 0, fieldSteps = 0, pickups = 0, deletes = 0, tabs = 0, exits = 0, prompts = 0, scrolls = 0 }
local floor, max, min, abs, sqrt = math.floor, math.max, math.min, math.abs, math.sqrt

local function E() return require("src.colosseum.plus.outpost.OutpostEdit") end
local function D() return require("src.colosseum.plus.outpost.OutpostData") end
local function Pn() return require("src.colosseum.plus.outpost.OutpostEditorPanel") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function now() local ok, t = pcall(function() return love.timer.getTime() end); return ok and t or os.clock() end
local function joysticks() local ok, js = pcall(function() return love.joystick.getJoysticks() end); return ok and js or {} end

-- ---- the radial's third page ------------------------------------------------------------------------------------------------
M.SLICES3 = { { "TILT +", "tilt", 1 }, { "TILT -", "tilt", -1 }, { "ROLL +", "roll", 1 }, { "ROLL -", "roll", -1 }, { "MIRROR Z", "mirror", "z" },
  { "DUPLICATE", "dup" }, { "GROUP", "group" }, { "UNGROUP", "ungroup" }, { "SEL BUILDING", "opad_building" }, { "MULTI-SELECT", "opad_multi" },
  { "ANGLE +", "angleStep", 1 }, { "ANGLE -", "angleStep", -1 }, { "BUILD IT", "build" }, { "PANEL", "opad_panel" } }

function M.install(Ed)
  if Ed._opad1 then return end
  Ed._opad1 = true
  Ed.SLICES3 = M.SLICES3
  local have = false
  for _, p in ipairs(Ed.PAGES or {}) do if p[2] == "SLICES3" then have = true end end
  if M.ON and Ed.PAGES and not have then Ed.PAGES[#Ed.PAGES + 1] = { "MORE", "SLICES3" } end
  local oldCmd, oldPad, oldTick, oldDraw = Ed.cmd, Ed.padPress, Ed.tick, Ed.draw
  Ed.cmd = function(f, id, arg)
    if type(id) == "string" and id:sub(1, 5) == "opad_" then return M.cmd(Ed, f, id, arg) end
    return oldCmd(f, id, arg)
  end
  Ed.padPress = function(f, b)
    if not M.ON then return oldPad(f, b) end
    return M.press(Ed, f, b)
  end
  Ed.tick = function(f, dt)
    local r = oldTick(f, dt)
    if M.ON and Ed.on then pcall(M.tick, Ed, f, dt) end
    return r
  end
  Ed.draw = function(f, L, sc)
    local r = oldDraw(f, L, sc)
    if M.ON and Ed.on then local ok, e = pcall(M.draw, Ed, f, L, sc); if not ok then M.lastError = tostring(e) end end
    return r
  end
  local oldClose = Ed.close
  Ed.close = function(...) Ed.panFocus, Ed.padMulti, Ed.padExitT = nil, nil, nil; return oldClose(...) end
end

-- the commands the radial's MORE page adds
function M.cmd(Ed, f, id, arg)
  local ed = Ed.ed
  if id == "opad_panel" then return M.focusPanel(Ed, f) end
  if id == "opad_palette" then Ed.panFocus = nil; Ed.palFocus = true; return true end
  if id == "opad_multi" then Ed.padMulti = not Ed.padMulti; Ed.say(Ed.padMulti and "MULTI-SELECT ON: A adds / removes" or "MULTI-SELECT OFF"); return true end
  if id == "opad_building" then
    if #ed.sel == 0 then Ed.say("SELECT A PIECE OF THE BUILDING FIRST"); return false end
    local ok, ns = pcall(function() return require("src.colosseum.plus.outpost.OutpostLibrary").building(Ed.base, ed.sel[1]) end)
    if ok and ns and #ns > 0 then ed.sel = ns; Ed.mode = "select"; Ed.say(#ns .. " PIECES SELECTED (THE BUILDING)"); return true end
    Ed.say("NO BUILDING HERE"); return false
  end
  return false
end

-- ---- the pad family (glyphs) ----------------------------------------------------------------------------------------------
function M.family()
  if M.FAMILY then return M.FAMILY end
  for _, j in ipairs(joysticks()) do
    local okG, g = pcall(j.isGamepad, j)
    if okG and g then
      local okN, n = pcall(j.getName, j)
      n = (okN and n or ""):lower()
      if n:find("ps%d") or n:find("dualshock") or n:find("dualsense") or n:find("playstation") or n:find("wireless controller") then return "ps" end
      return "xbox"
    end
  end
  return "xbox"
end

-- ---- pad presses ----------------------------------------------------------------------------------------------------------
local DIRS = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" }

function M.cycleMode(Ed, f)
  if Ed.bpPlace then Ed.cmd(f, "bp_cancel") end
  local nx = (Ed.mode == "place" and "select") or (Ed.mode == "select" and "dig") or "place"
  return Ed.cmd(f, "mode", nx)
end

function M.tab(Ed, f, d)
  local n = #D().CATS
  Ed.cat = ((Ed.cat or 1) - 1 + d) % n + 1
  Ed.pickItem(1)
  M.stats.tabs = M.stats.tabs + 1
  local it = Ed.current()
  sound(f, 0x23)
  Ed.say(("TAB %s: %s"):format(D().CATS[Ed.cat], it and it.name or "(EMPTY)"))
  return true
end

function M.pickUp(Ed, f)
  local n = Ed.pickAt(Ed.cx or 0, Ed.cy or 0)
  if not n then Ed.say("NOTHING UNDER THE CROSSHAIR"); sound(f, 0x47); return false end
  E().select(Ed.ed, n, "set")
  Ed.mode = "select"
  local px, py, pz = Ed.pivot()
  Ed.grab = { px = px, py = py, pz = pz, cx = Ed.cam.x, cz = Ed.cam.z }
  M.stats.pickups = M.stats.pickups + 1
  sound(f, 0x44)
  Ed.say("PICKED UP: L-stick moves it, A drops, B puts it back")
  return true
end

function M.press(Ed, f, b)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.pad(f, b) end end
  M.stats.presses = M.stats.presses + 1
  Ed.pad, Ed.touchMode = true, false
  local ed = Ed.ed
  if b ~= "b" then Ed.padExitT = nil end
  -- a numeric field being set
  if Ed.field and Ed.field.pad then return M.fieldPad(Ed, f, b) end
  -- the radial (as cpopux1; Y / B close it)
  if Ed.radial then
    if b == "a" then Ed.radialPick(f) elseif b == "b" or b == "y" then Ed.radial = nil
    elseif b == "leftshoulder" or b == "dpleft" then Ed.radialPage(-1) elseif b == "rightshoulder" or b == "dpright" then Ed.radialPage(1)
    elseif b == "dpup" or b == "dpdown" then local n = #Ed.slices(); Ed.radial.sel = ((Ed.radial.sel or 1) - 1 + (b == "dpup" and -1 or 1)) % n + 1 end
    return true
  end
  -- the PIECES palette
  if Ed.palFocus then
    local pg = Ed.palette(); pg.chip, pg.sel = Ed.cat, Ed.item
    if b == "b" or b == "y" then Ed.palFocus = nil; sound(f, 0x44); if b == "y" then Ed.openRadial("pad") end; return true end
    if b == "start" then Ed.palFocus = nil; return M.focusPanel(Ed, f) end
    if b == "a" then Ed.palSync(); Ed.palFocus = nil; Ed.mode = "place"; sound(f, 0x44); local it = Ed.current(); Ed.say("IN HAND: " .. tostring(it and it.name or "-")); return true end
    if DIRS[b] or b == "leftshoulder" or b == "rightshoulder" then pcall(require("src.colosseum.plus.outpost.OutpostCards").pad, pg, f, b); Ed.palSync(); return true end
    return true
  end
  -- the PROPERTIES PANEL
  if Ed.panFocus then
    if b == "b" or b == "start" then Ed.panFocus = nil; sound(f, 0x25); return true end
    if b == "y" then Ed.panFocus = nil; Ed.openRadial("pad"); return true end
    if b == "a" then return M.panelPress(Ed, f) end
    if DIRS[b] then M.panelMove(Ed, DIRS[b]); return true end
    if b == "leftshoulder" or b == "rightshoulder" then M.panelMove(Ed, b == "leftshoulder" and "secUp" or "secDown"); return true end
    return true
  end
  -- the VIEW
  if b == "y" then Ed.openRadial("pad"); return true end
  if b == "start" then Ed.palFocus = true; Ed.stats.palFocus = (Ed.stats.palFocus or 0) + 1; sound(f, 0x44); return true end
  if b == "back" then return M.cycleMode(Ed, f) end
  if b == "leftstick" then return Ed.cmd(f, "undo") end
  if b == "rightstick" then return Ed.cmd(f, "redo") end
  if Ed.bpPlace then
    if b == "dpleft" or b == "dpright" then return Ed.cmd(f, "bp_turn", b == "dpleft" and -1 or 1) end
    if b == "x" then return Ed.cmd(f, "bp_mirror") end
    if b == "b" then return Ed.cmd(f, "bp_cancel") end
    if b == "leftshoulder" or b == "rightshoulder" then
      local l = Pn().entries()
      if #l > 0 then Ed.lib = Ed.lib or { sel = 1 }; Ed.lib.sel = ((Ed.lib.sel or 1) - 1 + (b == "leftshoulder" and -1 or 1)) % #l + 1; return Pn().startPlace(Ed, f, l[Ed.lib.sel]) end
      return true
    end
  end
  if b == "leftshoulder" or b == "rightshoulder" then return M.tab(Ed, f, b == "leftshoulder" and -1 or 1) end
  if b == "dpleft" or b == "dpright" then return Ed.cmd(f, "turn", b == "dpleft" and -1 or 1) end
  if b == "dpup" or b == "dpdown" then
    local d = b == "dpup" and 1 or -1
    if Ed.mode == "select" and #ed.sel > 0 then return Ed.cmd(f, "nudge", { 0, 0, d }) end
    return Ed.cmd(f, "level", d)
  end
  if b == "a" then
    if Ed.grab then Ed.commitDrag(f, Ed.pv and Ed.pv.r); Ed.grab, Ed.pv = nil, nil; return true end
    if Ed.mode == "place" then Ed.placeGhost(f)
    elseif Ed.mode == "dig" then Ed.digAt(f, Ed.cx, Ed.cy)
    elseif Ed.padMulti then
      local n = Ed.pickAt(Ed.cx or 0, Ed.cy or 0)
      if n then E().select(ed, n, "toggle"); sound(f, 0x44); Ed.say(#ed.sel .. " SELECTED") end
    else Ed.selectAt(f, Ed.cx, Ed.cy) end
    return true
  end
  if b == "x" then
    if Ed.grab then return true end
    if Ed.mode == "select" and #ed.sel > 0 then M.stats.deletes = M.stats.deletes + 1; return Ed.cmd(f, "delete") end
    return M.pickUp(Ed, f)
  end
  if b == "b" then
    if Ed.grab then Ed.grab, Ed.pv = nil, nil; Ed.say("PUT BACK"); return true end
    if #ed.sel > 0 then ed.sel = {}; return true end
    if Ed.padMulti then Ed.padMulti = nil; Ed.say("MULTI-SELECT OFF"); return true end
    local t = now()
    if Ed.padExitT and t - Ed.padExitT < 2.5 then Ed.padExitT = nil; M.stats.exits = M.stats.exits + 1; Ed.close(); return true end
    Ed.padExitT = t
    Ed.say("B AGAIN TO LEAVE THE EDITOR", 2.5)
    return true
  end
  return true
end

-- ---- the PROPERTIES PANEL on a pad ----------------------------------------------------------------------------------------
function M.focusPanel(Ed, f)
  Ed.palFocus, Ed.radial = nil, nil
  Ed.panFocus = { first = true }
  M.stats.panel = M.stats.panel + 1
  sound(f, 0x44)
  return true
end

-- the focusable buttons: the top bar and the panel (screen rects, the panel's with their content y)
function M.focusables(Ed)
  local out = {}
  local scroll = Ed.propScroll or 0
  for _, h in ipairs(Ed.hits or {}) do
    if not h.radial and h[3] > 2 and h[4] > 2 then
      out[#out + 1] = { h = h, x = h[1] + h[3] / 2, y = h[2] + h[4] / 2, cy = h.panel and (h[2] + h[4] / 2 + scroll) or nil, label = h.label, panel = h.panel }
    end
  end
  return out
end

local function isHeader(label) return type(label) == "string" and (label:sub(1, 3) == "+  " or label:sub(1, 3) == "-  ") end

-- re-find the focused button after a redraw / scroll
function M.resolve(Ed)
  local F = Ed.panFocus
  if not F then return nil end
  local list = M.focusables(Ed)
  if #list == 0 then return nil end
  if F.first then
    F.first = nil
    local best
    for _, c in ipairs(list) do if c.panel and (not best or c.y < best.y or (c.y == best.y and c.x < best.x)) then best = c end end
    best = best or list[1]
    F.label, F.x, F.y, F.cy, F.panel = best.label, best.x, best.y, best.cy, best.panel
    return best
  end
  local best, bd
  for _, c in ipairs(list) do
    local d
    if F.panel and c.panel then d = abs(c.cy - F.cy) + abs(c.x - F.x) * 0.5
    elseif not F.panel and not c.panel then d = abs(c.y - F.y) + abs(c.x - F.x) * 0.5
    else d = 1e6 + abs(c.y - F.y) + abs(c.x - F.x) end
    if c.label ~= F.label then d = d + 40 end
    if not bd or d < bd then best, bd = c, d end
  end
  if best then F.label, F.x, F.y, F.cy, F.panel = best.label, best.x, best.y, best.cy, best.panel end
  return best
end

-- keep the focused panel button inside the panel's clip (scroll to it)
function M.follow(Ed, c)
  local r = Ed.propRect
  if not (c and c.panel and r) then return end
  local h = c.h
  local full = h.full or h[4]
  if h[2] <= r[2] + 1 and (Ed.propScroll or 0) > 0 then Pn().scroll(Ed, -max(24, full)); M.stats.scrolls = M.stats.scrolls + 1
  elseif h[2] + h[4] >= r[2] + r[4] - 1 and (Ed.propScroll or 0) < (Ed.propMax or 0) then Pn().scroll(Ed, max(24, full)); M.stats.scrolls = M.stats.scrolls + 1 end
end

-- a move: "up" / "down" / "left" / "right" / "secUp" / "secDown"; when nothing is that way inside the clip, the panel scrolls
-- and the move is tried again after the next draw
function M.panelMove(Ed, dir)
  local F = Ed.panFocus
  if not F then return end
  local cur = M.resolve(Ed)
  if not cur then F.pend = dir; return end
  local list = M.focusables(Ed)
  local best, bd
  for _, c in ipairs(list) do
    if c.h ~= cur.h then
      local dx, dy = c.x - cur.x, c.y - cur.y
      local ok, d = false, nil
      local rowTol = max(4, cur.h[4] * 0.45)
      local hx = abs(dx)
      if cur.h[3] > c.h[3] * 1.5 then hx = abs(c.h[1] - cur.h[1]) end -- from a wide button (a section header) to a row: its first button
      if dir == "down" then ok = dy > rowTol; d = dy + hx * 0.35
      elseif dir == "up" then ok = dy < -rowTol; d = -dy + hx * 0.35
      elseif dir == "right" then ok = abs(dy) <= rowTol and dx > 2; d = dx
      elseif dir == "left" then ok = abs(dy) <= rowTol and dx < -2; d = -dx
      elseif dir == "secDown" then ok = isHeader(c.label) and dy > rowTol; d = dy
      elseif dir == "secUp" then ok = isHeader(c.label) and dy < -rowTol; d = -dy end
      -- from the panel, UP reaches the top bar only when the panel is scrolled to its top
      if ok and cur.panel and not c.panel and (dir == "up" or dir == "secUp") and (Ed.propScroll or 0) > 0 then ok = false end
      -- the top bar's DOWN goes into the panel (not into the palette's area)
      if ok and not cur.panel and dir == "down" and not c.panel and abs(dy) > cur.h[4] * 2.5 then ok = false end
      if ok and (not bd or d < bd) then best, bd = c, d end
    end
  end
  if best then
    F.label, F.x, F.y, F.cy, F.panel, F.pend, F.tries = best.label, best.x, best.y, best.cy, best.panel, nil, nil
    M.stats.panelMoves = M.stats.panelMoves + 1
    F.follow = true
    return true
  end
  -- nothing that way inside the clip: scroll and try again after the next draw
  if cur.panel and (dir == "down" or dir == "secDown") and (Ed.propScroll or 0) < (Ed.propMax or 0) then
    Pn().scroll(Ed, 40); M.stats.scrolls = M.stats.scrolls + 1; F.pend = dir; F.tries = (F.tries or 0) + 1
  elseif cur.panel and (dir == "up" or dir == "secUp") and (Ed.propScroll or 0) > 0 then
    Pn().scroll(Ed, -40); M.stats.scrolls = M.stats.scrolls + 1; F.pend = dir; F.tries = (F.tries or 0) + 1
  end
  if F.tries and F.tries > 40 then F.pend, F.tries = nil, nil end
  return false
end

function M.panelPress(Ed, f)
  local c = M.resolve(Ed)
  if not c then return true end
  M.stats.panelPress = M.stats.panelPress + 1
  local fieldBefore = Ed.field
  local ok, e = pcall(c.h.fn, f)
  if not ok then M.lastError = tostring(e) end
  sound(f, 0x44)
  -- a numeric field: set it with the D-pad
  if Ed.field and Ed.field ~= fieldBefore and Ed.field.kind ~= "text" then
    local k = Ed.field.k
    local v = tonumber(Ed.fieldValue(k)) or 0
    Ed.field = { k = k, text = M.fmt(v), pad = true, v = v }
    Ed.say("D-PAD SETS " .. k:upper() .. ", A OK, B CANCEL", 3)
  end
  return true
end

-- ---- a numeric field by pad -------------------------------------------------------------------------------------------------
function M.fmt(v) local s = ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", ""); if s == "-0" then s = "0" end; return s end
function M.step(Ed, k)
  local ed = Ed.ed
  local a = k:sub(1, 1)
  if a == "r" then return (ed.angleOn and ed.angle) or 15 end
  if a == "s" then return 0.1 end
  return (ed.gridOn and ed.grid) or 1
end
function M.fieldPad(Ed, f, b)
  local F = Ed.field
  if b == "a" then F.text = M.fmt(F.v); F.pad = nil; Ed.commitField(f); return true end
  if b == "b" then Ed.field = nil; sound(f, 0x25); return true end
  local d = (b == "dpright" and 1) or (b == "dpleft" and -1) or (b == "dpup" and 10) or (b == "dpdown" and -10) or nil
  if d then
    local st = M.step(Ed, F.k)
    F.v = F.v + d * st
    if F.k:sub(1, 1) == "s" then F.v = max(0.1, min(20, F.v)) end
    if F.k:sub(1, 1) == "r" then F.v = F.v % 360 end
    F.v = floor(F.v * 100 + 0.5) / 100
    F.text = M.fmt(F.v)
    M.stats.fieldSteps = M.stats.fieldSteps + 1
    sound(f, 0x23)
  end
  return true
end

-- ---- per frame (after the editor's own tick) --------------------------------------------------------------------------------
local function padAxes()
  for _, j in ipairs(joysticks()) do
    local okG, g = pcall(j.isGamepad, j)
    if okG and g then
      local function ax(n) local v = j:getGamepadAxis(n) or 0; return abs(v) > 0.35 and v or 0 end
      return ax("leftx"), ax("lefty"), ax("rightx"), ax("righty")
    end
  end
  return 0, 0, 0, 0
end

function M.tick(Ed, f, dt)
  if not (Ed.panFocus or (Ed.field and Ed.field.pad)) then return end
  local lx, ly, rx, ry = padAxes()
  local t = now()
  if Ed.panFocus and not (Ed.field and Ed.field.pad) and (lx ~= 0 or ly ~= 0) and t - (M.stickT or 0) > 0.2 then
    M.stickT = t
    if abs(ly) >= abs(lx) then M.panelMove(Ed, ly > 0 and "down" or "up") else M.panelMove(Ed, lx > 0 and "right" or "left") end
  end
  if Ed.panFocus and ry ~= 0 then Pn().scroll(Ed, ry * dt * 600) end
end

-- ---- drawing: the focus frame and the glyph prompts --------------------------------------------------------------------------
M.FACE = { a = { 0.36, 0.78, 0.28 }, b = { 0.86, 0.26, 0.22 }, x = { 0.25, 0.5, 0.95 }, y = { 0.95, 0.78, 0.2 } }
M.PSCOL = { a = { 0.45, 0.62, 0.95 }, b = { 0.95, 0.35, 0.4 }, x = { 0.9, 0.5, 0.8 }, y = { 0.3, 0.85, 0.7 } }
M.NAMES = { xbox = { leftshoulder = "LB", rightshoulder = "RB", triggerleft = "LT", triggerright = "RT", start = "START", back = "VIEW", leftstick = "L3", rightstick = "R3" },
  ps = { leftshoulder = "L1", rightshoulder = "R1", triggerleft = "L2", triggerright = "R2", start = "OPTIONS", back = "SHARE", leftstick = "L3", rightstick = "R3" } }

-- one glyph at (x, y) (its left, the row's middle) -> its width
function M.glyph(G, fam, b, x, y, s, font)
  G.setLineWidth(max(1, s * 0.08))
  local r = s * 0.5
  if M.FACE[b] then
    local c = (fam == "ps" and M.PSCOL or M.FACE)[b]
    G.setColor(0.08, 0.08, 0.1, 0.9); G.circle("fill", x + r, y, r)
    G.setColor(c[1], c[2], c[3], 1); G.circle("line", x + r, y, r)
    if fam == "ps" then
      local k = r * 0.48
      if b == "a" then G.line(x + r - k, y - k, x + r + k, y + k); G.line(x + r - k, y + k, x + r + k, y - k)
      elseif b == "b" then G.circle("line", x + r, y, k)
      elseif b == "x" then G.rectangle("line", x + r - k, y - k, k * 2, k * 2)
      else G.polygon("line", x + r, y - k * 1.1, x + r + k, y + k * 0.7, x + r - k, y + k * 0.7) end
    else
      G.setFont(font); local t = b:upper()
      G.print(t, floor(x + r - font:getWidth(t) / 2), floor(y - font:getHeight() / 2))
    end
    return s
  end
  if b == "dpad" or DIRS[b] or b == "dplr" or b == "dpud" then
    local a = s * 0.3
    G.setColor(0.08, 0.08, 0.1, 0.9); G.rectangle("fill", x + r - a / 2, y - r, a, s); G.rectangle("fill", x, y - a / 2, s, a)
    G.setColor(0.85, 0.85, 0.85, 1); G.rectangle("line", x + r - a / 2, y - r, a, s); G.rectangle("line", x, y - a / 2, s, a)
    G.setColor(1, 0.86, 0.35, 1)
    local function arm(d)
      if d == "up" then G.rectangle("fill", x + r - a / 2 + 1, y - r + 1, a - 2, r - a / 2) elseif d == "down" then G.rectangle("fill", x + r - a / 2 + 1, y + a / 2, a - 2, r - a / 2 - 1)
      elseif d == "left" then G.rectangle("fill", x + 1, y - a / 2 + 1, r - a / 2, a - 2) else G.rectangle("fill", x + r + a / 2, y - a / 2 + 1, r - a / 2 - 1, a - 2) end
    end
    if DIRS[b] then arm(DIRS[b]) elseif b == "dplr" then arm("left"); arm("right") elseif b == "dpud" then arm("up"); arm("down") end
    return s
  end
  if b == "ls" or b == "rs" then
    G.setColor(0.08, 0.08, 0.1, 0.9); G.circle("fill", x + r, y, r)
    G.setColor(0.85, 0.85, 0.85, 1); G.circle("line", x + r, y, r); G.circle("line", x + r, y, r * 0.55)
    G.setFont(font); local t = b == "ls" and "L" or "R"
    G.print(t, floor(x + r - font:getWidth(t) / 2), floor(y - font:getHeight() / 2))
    return s
  end
  local t = (M.NAMES[fam] or M.NAMES.xbox)[b] or b:upper()
  G.setFont(font)
  local w = max(s * 1.3, font:getWidth(t) + s * 0.5)
  G.setColor(0.08, 0.08, 0.1, 0.9); G.rectangle("fill", x, y - r, w, s, r * 0.5, r * 0.5)
  G.setColor(0.85, 0.85, 0.85, 1); G.rectangle("line", x, y - r, w, s, r * 0.5, r * 0.5)
  G.print(t, floor(x + (w - font:getWidth(t)) / 2), floor(y - font:getHeight() / 2))
  return w
end

-- what each button does right now: { { glyph(s), label } }
function M.prompts(Ed)
  local ed = Ed.ed
  if Ed.field and Ed.field.pad then return { { "dplr", "-/+ STEP" }, { "dpud", "x10" }, { "a", "SET" }, { "b", "CANCEL" } } end
  if Ed.radial then return { { "ls", "AIM" }, { "a", "PICK" }, { { "leftshoulder", "rightshoulder" }, "PAGE" }, { "b", "CLOSE" } } end
  if Ed.palFocus then return { { "dpad", "PICK" }, { { "leftshoulder", "rightshoulder" }, "TAB" }, { "a", "TAKE IT" }, { "start", "PANEL" }, { "b", "BACK" } } end
  if Ed.panFocus then return { { "dpad", "MOVE" }, { "a", "PRESS" }, { { "leftshoulder", "rightshoulder" }, "SECTION" }, { "rs", "SCROLL" }, { "b", "BACK" } } end
  if Ed.grab then return { { "ls", "MOVE IT" }, { "a", "DROP" }, { "dplr", "TURN" }, { "b", "PUT BACK" } } end
  if Ed.bpPlace then return { { "ls", "MOVE" }, { "a", "STAMP" }, { "dplr", "TURN" }, { "x", "MIRROR" }, { { "leftshoulder", "rightshoulder" }, "BLUEPRINT" }, { "b", "CANCEL" } } end
  local sel = Ed.mode == "select" and #ed.sel > 0
  local out = { { "ls", "MOVE" }, { "rs", "CAMERA" }, { { "triggerleft", "triggerright" }, "ZOOM" } }
  if Ed.mode == "place" then out[#out + 1] = { "a", "PLACE" } elseif Ed.mode == "dig" then out[#out + 1] = { "a", "DIG" } else out[#out + 1] = { "a", Ed.padMulti and "ADD" or "SELECT" } end
  out[#out + 1] = { "x", sel and "DELETE" or "PICK UP" }
  out[#out + 1] = { "b", (sel and "DESELECT") or (Ed.padExitT and "EXIT") or "BACK" }
  out[#out + 1] = { "dplr", "TURN" }
  out[#out + 1] = { "dpud", sel and "RAISE/LOWER" or "LEVEL" }
  out[#out + 1] = { { "leftshoulder", "rightshoulder" }, "TAB" }
  out[#out + 1] = { "y", "MORE" }
  out[#out + 1] = { "start", "PIECES" }
  out[#out + 1] = { "back", "MODE" }
  out[#out + 1] = { "leftstick", "UNDO" }
  out[#out + 1] = { "rightstick", "REDO" }
  return out
end

function M.drawPrompts(Ed, f, L, sc, x0, y0, w)
  local G = love.graphics
  local O = require("src.colosseum.plus.outpost.Outpost")
  local list = M.prompts(Ed)
  local fam = M.family()
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local function measure(k)
    local s = 18 * sc * k
    local okF, font = pcall(O.uiFont, max(8, floor(11 * sc * k)))
    if not okF or not font then font = G.getFont() end
    local tot = 0
    for _, p in ipairs(list) do
      local gs = type(p[1]) == "table" and p[1] or { p[1] }
      for _, g in ipairs(gs) do
        local t = (M.NAMES[fam] or M.NAMES.xbox)[g]
        tot = tot + ((t and max(s * 1.3, font:getWidth(t) + s * 0.5)) or s) + 3 * sc * k
      end
      tot = tot + font:getWidth(p[2]) + 14 * sc * k
    end
    return tot, s, font
  end
  local k = 1
  local tot, s, font = measure(1)
  if tot > w then k = max(0.55, w / tot); tot, s, font = measure(k) end
  local x = x0
  for _, p in ipairs(list) do
    local gs = type(p[1]) == "table" and p[1] or { p[1] }
    for _, g in ipairs(gs) do x = x + M.glyph(G, fam, g, x, y0, s, font) + 3 * sc * k end
    G.setFont(font); G.setColor(0.92, 0.92, 0.86, 1)
    G.print(p[2], floor(x), floor(y0 - font:getHeight() / 2))
    x = x + font:getWidth(p[2]) + 14 * sc * k
  end
  M.stats.prompts = M.stats.prompts + 1
  M.lastPrompts = list
  M.lastFamily = fam
  local _ = Sk
end

function M.draw(Ed, f, L, sc)
  local G = love.graphics
  G.push("all")
  -- the panel focus: resolve, follow, a pending move, the gold frame
  if Ed.panFocus then
    local c = M.resolve(Ed)
    if c and Ed.panFocus.follow then M.follow(Ed, c); Ed.panFocus.follow = nil end
    if Ed.panFocus.pend then local d = Ed.panFocus.pend; Ed.panFocus.pend = nil; M.panelMove(Ed, d) end
    if c then
      local h = c.h
      local pulse = 0.6 + 0.4 * abs(math.sin(now() * 5))
      G.setLineWidth(3); G.setColor(1, 0.86, 0.35, pulse)
      G.rectangle("line", h[1] - 2, h[2] - 2, h[3] + 4, h[4] + 4, 5, 5)
      Ed.panFocus.hit = h
    end
  end
  -- the glyph prompts in place of the hint line (the editor's bottom bar)
  if Ed.pad then
    local by = L.view.y + L.view.h - 66 * sc
    M.drawPrompts(Ed, f, L, sc, L.view.x + 16, by + 42 * sc, L.view.w - 32)
  end
  G.pop()
end

return M
