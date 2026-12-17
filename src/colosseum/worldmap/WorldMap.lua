-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WORLD MAP SCREEN'S RULES (world map round 1), from start.dol's world
-- map code (0x80023E60 .. 0x80026478; FORMATS.md "The world map screen").
-- No love.* here: plain tables in, plain tables out (tests use invented data).
--
-- The screen is window 0xBD (start.dol's window table; its rows' callbacks
-- 0x80023E60 = input, 0x80024308 = per frame), run as a menu by the floor's
-- main 0x80025730. Its elements are the map picture, one 33 x 33 MARKER per
-- place (the place row's +0x08 "part" IS the marker's element id), the
-- "you are here" dot, a crosshair, four corner brackets, the place picture
-- in a bracketed frame, the description window and an A / B legend.
--
--   OPEN (0x80025730 / 0x800259B0): every place row's marker is CHOOSABLE
--     (element flag 0x80, 0x8005D8F8) when its flag is 0 or set (native 81's
--     test); hidden markers are not drawn (their callbacks, 0x80109220). The
--     cursor (an index among the choosable markers in element order) and
--     the HOME marker (the dot) start on the row whose floor is the floor
--     Wes came from (floor 0x7B counts as 0x66); otherwise row 0.
--   MOVE (0x80024160, input 0x80023E60): the pressed directions make a mask
--     (up 1, right 2, down 4, left 8); the first NEIGHBOUR row (12 bytes: u8
--     dir, from element, to element) in table order whose from is the
--     cursor's marker, whose dir holds every pressed bit and whose target is
--     choosable is taken. A move lasts while a timer runs 90 -> 0 at 4.5 a
--     frame (20 frames); the cursor glides from the old marker to the new
--     one by cos(timer) (0x800E0CA0: a cosine table of half degrees). Input
--     is ignored while moving; the move sound is row 0x464. The byte that
--     picks the journey's row set is SET when the new marker lies west of
--     HOME (the x of (target - home) normalised < 0) and cleared otherwise.
--   PER FRAME (0x80024308): A (pad bit 0x10) decides when not moving, B
--     (0x20) cancels at any time; the brackets' spread bounces 12 <-> 20 at
--     0.5 a frame; the dot's alpha bounces 64 <-> 255 at 8 a frame
--     (0x80024CDC).
--   ELEMENTS: the dot sits at HOME + 8; the crosshair lines at the cursor
--     + 15 (0x8002537C / 0x80025490); the four corners at the cursor + 9 +-
--     spread (0x80024DBC .. 0x8002520C); the place picture: the target
--     row's +0x0C picture word (floor 0x66 with flag 0x45D: 0x0C5F1200), the
--     old row's picture on top fading out by timer / 90 (0x80024BA4 /
--     0x80024A2C); the description (0x800246FC): the FIRST description row
--     whose flag is 0 or set, its text column = the column byte of the
--     cursor's row index (start.dol 0x802E4F58), fading out the old text
--     while timer > 45 then in with the new; the legend's two texts
--     (0x800246CC / 0x8002469C).
--   PICK (0x80025730): the chosen marker's row's floor (0x66 -> 0x7B once
--     flag 0x45D is set); the floor Wes came from, or 0x7A <-> 0x0F, is no
--     journey; otherwise the screen transition, the journey (0x80025F84) and
--     the floor change. Cancel goes back to the floor Wes came from.

local M = {}

M.WINDOW = 0xBD
M.UP, M.RIGHT, M.DOWN, M.LEFT = 1, 2, 4, 8
M.TIMER, M.TIMER_STEP, M.TIMER_HALF = 90, 4.5, 45
M.SPREAD_MIN, M.SPREAD_MAX, M.SPREAD_STEP = 12, 20, 0.5
M.DOT_MIN, M.DOT_MAX, M.DOT_STEP = 64, 255, 8
M.DOT_OFF, M.LINE_OFF, M.CORNER_OFF = 8, 15, 9
M.SOUND_MOVE = 0x464
M.SOUND_JOURNEY = 0x449
M.MUSIC = 1118              -- the world map script's sound function: native 138 (song row, fade 500 ms)
M.SPECIAL = { from = 0x66, flag = 0x45D, to = 0x7B, picture = 0x0C5F1200 }
M.SAME = { { 0x7A, 0x0F } }
M.NO_TEXT = 1

local function isSet(flags, f)
  if not f or f == 0 then return true end
  if not flags then return false end
  if type(flags) == "function" then return flags(f) and true or false end
  if flags.test then return flags:test(f) and true or false end
  return flags[f] and true or false
end
M.isSet = isSet

-- ---- the screen's model --------------------------------------------------------------------
-- doc = { places = { { flag, floor, part, w0c } }, links = { { dir, from, to } },
--   desc = { { flag, t = { ids } } }, column = { bytes }, order = { element ids in the window's order } (optional) }
-- here = the floor Wes came from; flags = a flags object / predicate / set
function M.new(doc, here, flags)
  local s = { doc = doc, flags = flags, places = doc.places or {}, links = doc.links or {}, desc = doc.desc or {},
    column = doc.column or {}, timer = 0, moving = false, spread = 0, spreadV = M.SPREAD_STEP, dot = 255,
    dotV = M.DOT_STEP, west = false, frames = 0, moves = 0 }
  if here == M.SPECIAL.to then here = M.SPECIAL.from end
  s.here = here
  -- the markers: place rows by element; their order = the window's element order (or the rows')
  s.rowOf = {}
  for i, p in ipairs(s.places) do s.rowOf[p.part] = i end
  local order = {}
  if doc.order then for _, e in ipairs(doc.order) do if s.rowOf[e] then order[#order + 1] = e end end end
  if #order == 0 then for _, p in ipairs(s.places) do order[#order + 1] = p.part end end
  s.order = order
  M.refresh(s)
  -- the home marker + the cursor (0x80025730)
  s.home = s.places[1] and s.places[1].part or nil
  s.sel = 0
  local k = 0
  for _, p in ipairs(s.places) do
    if here and p.floor == here then s.sel = k; s.home = p.part end
    if isSet(flags, p.flag) then k = k + 1 end
  end
  if s.sel >= #s.choosable then s.sel = math.max(0, #s.choosable - 1) end
  s.cur, s.target = s.sel, s.sel
  return s
end

-- which markers can be chosen (each open: 0x8005D8F8)
function M.refresh(s)
  s.shown, s.choosable = {}, {}
  for _, e in ipairs(s.order) do
    local p = s.places[s.rowOf[e]]
    local on = p and isSet(s.flags, p.flag)
    s.shown[e] = on or false
    if on then s.choosable[#s.choosable + 1] = e end
  end
end

function M.element(s, index) return s.choosable[(index or 0) + 1] end
function M.indexOf(s, e) for i, v in ipairs(s.choosable) do if v == e then return i - 1 end end return nil end
function M.rowAt(s, index) local e = M.element(s, index); return e and s.rowOf[e] or nil, e end

-- the neighbour a direction mask leads to (0x80024160), or nil
function M.neighbour(s, mask)
  if not mask or mask == 0 then return nil end
  local cur = M.element(s, s.cur)
  if not cur then return nil end
  for _, k in ipairs(s.links) do
    local d = k.dir or 0
    if k.from == cur and M.band(mask, d) == mask then
      local i = M.indexOf(s, k.to)
      if i then return i, k end
    end
  end
  return nil
end

function M.band(a, b)
  local r, bit = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + bit end
    a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2
  end
  return r
end

-- a direction press: returns true when the cursor starts moving
-- pos(e) -> x, y of a marker element (for the journey's direction byte)
function M.press(s, mask, pos)
  if s.moving or s.done then return false end
  local i = M.neighbour(s, mask)
  if not i or i == s.cur then return false end
  s.target = i
  s.moving, s.timer = true, M.TIMER
  s.moves = s.moves + 1
  if pos and s.home then
    local tx, ty = pos(M.element(s, i))
    local hx, hy = pos(s.home)
    if tx and hx then
      local dx, dy = tx - hx, ty - hy
      if dx ~= 0 or dy ~= 0 then s.west = (dx / math.sqrt(dx * dx + dy * dy)) < 0 end
    end
  end
  return true
end

-- per frame (frames = dt * 60): the move timer, the brackets' spread, the dot
function M.step(s, frames)
  s.frames = s.frames + frames
  s.spread = s.spread + s.spreadV * frames
  if s.spread < M.SPREAD_MIN then s.spread, s.spreadV = M.SPREAD_MIN, -s.spreadV
  elseif s.spread > M.SPREAD_MAX then s.spread, s.spreadV = M.SPREAD_MAX, -s.spreadV end
  local d = math.floor(s.dot + s.dotV * frames)
  if d < M.DOT_MIN then d, s.dotV = M.DOT_MIN, -s.dotV elseif d > M.DOT_MAX then d, s.dotV = M.DOT_MAX, -s.dotV end
  s.dot = d
  if s.moving then
    s.timer = s.timer - M.TIMER_STEP * frames
    if s.timer < 0 then s.timer, s.moving, s.cur = 0, false, s.target end
  end
end

-- the glide (0x800E090C with cos(timer)): 0 at the start, 1 at the end
function M.progress(s)
  if not s.moving then return 1 end
  return math.cos(math.rad(math.max(0, math.min(90, s.timer))))
end

-- the cursor's position (marker top-left) given pos(e)
function M.cursorPos(s, pos)
  local ex, ey = pos(M.element(s, s.cur))
  if not s.moving then return ex, ey end
  local tx, ty = pos(M.element(s, s.target))
  if not (ex and tx) then return ex or tx, ey or ty end
  local t = M.progress(s)
  return ex + (tx - ex) * t, ey + (ty - ey) * t
end

-- a place row's picture word (0x80024BA4)
function M.picture(s, row, flags)
  local p = row and s.places[row]
  if not p then return nil end
  if p.floor == M.SPECIAL.from and isSet(flags or s.flags, M.SPECIAL.flag) and M.SPECIAL.flag ~= 0 then return M.SPECIAL.picture end
  return p.w0c
end

-- the description's text id for a place row (0x800246FC)
function M.textOf(s, row)
  local d
  for _, r in ipairs(s.desc) do if isSet(s.flags, r.flag) then d = r; break end end
  if not d then return M.NO_TEXT end
  if not row then return M.NO_TEXT end
  local idx = row - 1
  if idx > 9 then idx = 0 end
  local col = s.column[idx + 1] or 0
  return (d.t and d.t[col + 1]) or M.NO_TEXT
end

-- what the description and the pictures show now: { text, alpha }, pictures { new, old, oldAlpha }
function M.showing(s)
  local curRow = M.rowAt(s, s.cur)
  local tgtRow = M.rowAt(s, s.target)
  local out = {}
  if s.moving then
    if s.timer > M.TIMER_HALF then
      out.text, out.alpha = M.textOf(s, curRow), math.floor(255 * (s.timer - M.TIMER_HALF) / M.TIMER_HALF)
    else
      out.text, out.alpha = M.textOf(s, tgtRow), math.floor(255 * (M.TIMER_HALF - s.timer) / M.TIMER_HALF)
    end
    out.oldAlpha = math.floor(255 * s.timer / M.TIMER)
  else
    out.text, out.alpha, out.oldAlpha = M.textOf(s, curRow), 255, 255
  end
  out.picture, out.oldPicture = M.picture(s, tgtRow), M.picture(s, curRow)
  return out
end

-- the floor a pick goes to (0x80025730): floor, journey (bool), row
function M.pick(s)
  local row = M.rowAt(s, s.cur)
  local p = row and s.places[row]
  if not p then return s.here, false, nil end
  local floor = p.floor
  if floor == M.SPECIAL.from and isSet(s.flags, M.SPECIAL.flag) then floor = M.SPECIAL.to end
  return floor, not M.same(s.here, floor), row
end

function M.same(a, b)
  if a == b then return true end
  if a == M.SPECIAL.to then a = M.SPECIAL.from end
  if b == M.SPECIAL.to and a == M.SPECIAL.from then return true end
  for _, pr in ipairs(M.SAME) do
    if (pr[1] == a and pr[2] == b) or (pr[1] == b and pr[2] == a) then return true end
  end
  return false
end

-- held directions -> the mask (up 1, right 2, down 4, left 8)
function M.mask(up, right, down, left)
  return (up and 1 or 0) + (right and 2 or 0) + (down and 4 or 0) + (left and 8 or 0)
end

-- the text as lines (the message codes: 0x01 0x00 = a new line, other 0x01 xx dropped)
function M.lines(text)
  if type(text) ~= "string" then return {} end
  local s = text:gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
  local out = {}
  for ln in (s .. "\n"):gmatch("(.-)\n") do out[#out + 1] = ln end
  while #out > 0 and out[#out] == "" do out[#out] = nil end
  return out
end

return M
