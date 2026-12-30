-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 38 (-- xd38m): THE SUMMARY SCREEN FROM ITS OWN WINDOWS (start.dol), replacing round 11's
-- reconstruction (Xd11Summary's measured rows). USER (2026-12-22): "Make the XD summary screen use the proper ROM art too".
-- No game data in this file: every number is a window / element / picture-part id, a message id or a code address of
-- start.dol; the windows, parts, textures and texts come from the player's cache at run time (docs/xd/FORMATS.md "xd38m").
--
-- Read from start.dol (kit xd/sum1, dt/ tools):
--   * the screen = window 0x5E (group 1, sound set 6: cursor 0x10, decide 0x11, cancel 0x12; created by 0x80037194) + one
--     page window from the table at 0x80322AC8 { 0x5F INFO, 0x60 STATUS, 0x62 MOVES, 0x63 RIBBONS } (0x80037098: the page
--     index +0x9E of 0x5E picks it; the others are closed). Page turns are instant (no window animation; Dolphin: one frame).
--   * 0x5E's callback 0x80035F98: the page digits 0x80F / 0x80E / 0x80D / 0x80C white on the page, else 0x808080FF; the B
--     capsule (0x810 / 0x813 / 0x814, "CANCEL" 15422) always; the A capsule (0x811 / 0x812 / 0x815, text 0x81C) on the
--     MOVES page only: INFO 15075 (SWITCH 15076 in the move-info mode when moves can be reordered, SET 15419 in the move-
--     learn mode), hidden in the info mode for a Shadow POKeMON; the ball 0x816 (the record's +0x0F ball -> its part,
--     common_rel's table at [r13 - 0x7554]); the marks 0x817..0x81A (bits 8 / 4 / 2 / 1 of the markings) shown only when
--     set; "Lv" 0x81D (15064) + the level 3 px after it; the nickname 0x81E + the gender 120 px on (0x9C5 / 0x9C6); the
--     status 0x805 (0x80015EA8: FNT / PSN / PAR / BRN / FRZ / SLP parts, table 0x80321E48); the 3D model in 0x81F's
--     rectangle (0x801132C4 the viewport, 0x801123E4 the turn (-0.1, 0.3, 0)).
--   * 0x5F / 0x60 (callback 0x80035088): NAME = the SPECIES' name (+ gender), TYPE = the type pictures (type row +0x02),
--     OT / ID No. (five digits 13 px apart; "?????" 15060 for a Shadow POKeMON), ITEM (the item or "None" 15386), the
--     memo 0x25C (15073 "<nature> nature, Lv <met>," - the nature "????" (common 2373) while the heart level is < 3 - or
--     15095 for the EEVEE family; then the place line); STATUS: HP "cur/ max" 0x854 + its bar 0x83B (parts 0xF3 / 0xF4 /
--     0xF5 at >= 0.5 / >= 0.2 / less), the five stats right-aligned, EXP.POINTS / NEXT LV. + the EXP bar 0xF6 (hidden
--     for a Shadow POKeMON: 0x80034F38), whose label 0x849 becomes the heart line 15085 + level and 0x845 "HEART GAUGE"
--     15377 with the gauge (0x8005F604: five 38 px segments, the remaining heart filled); the ability 0x844 / 0x843.
--   * 0x62 (callback 0x80033E9C): four rows (five in the learn mode, 0x1FD / 0x200 shown, the MOVES header 0x388..0x38B
--     hidden), each a type picture 0x200..0x204 (none for a Shadow move 0x164..0x175), the name, "cur/ max" PP ("--"
--     15093 for a Shadow move), NEW (part 0xF8) on a Shadow POKeMON's locked moves and the learn mode's new move; the
--     cursor frame 0x205 (part 0xF2; 0xF7 the held move); in the info / learn mode the DESCRIPTION panel (0x1E1..0x1E7),
--     POWER 15081 / ACCURACY 15082 with the values right-aligned ("---" 15094 when <= 1), the move's text, and the
--     chart: the type names are the texture's own (part 0x359), each mark element 0x1E8..0x1F8 is one defending type
--     (the case chain at 0x80034A08: TYPE_AT below) drawn with the effectiveness code's part (0x3F 0x35D o, 0x41 0x35F
--     double, 0x42 0x360 triangle, 0x43 0x35E x).
--   * 0x63 (0x80033440): the ribbons' pictures (none owned in the port), RIBBONS TOTAL (part 0x348) and the count 0x25B.
--   * the fades: 0x801A7854 (2, 0.25 s) from black on opening, (3, 0.5 s) to black on closing (r2 - 0x7C0C / - 0x7C08).
-- RECONSTRUCTED (marked): the text colour of code 0x38 (orange, measured on Dolphin), the fonts / alignment of the value
-- texts (measured), the model's camera distance, the type tag part (type row +0x02 is not in cache 27: the row's +0x04
-- small-icon part - 0x12A, the relation of all 18 rows), the ball table, the NEW rule for a Shadow POKeMON's moves.

local M = {}
M.ON = true
M.MAIN = 0x5E
M.PAGE_WIN = { 0x5F, 0x60, 0x62, 0x63 } -- 0x80322AC8
M.PAGES = 4
M.SND = { cursor = 0x10, decide = 0x11, cancel = 0x12 } -- window 0x5E's sound set 6
M.FADE_IN, M.FADE_OUT = 0.25, 0.5
M.ORANGE = { 1, 173 / 255, 0, 1 } -- RECONSTRUCTED: message code 0x38's colour as Dolphin draws it (255, 173, 0)
M.GREY = { 128, 128, 128, 255 }
M.SHINY_NAME = { 1, 220 / 255, 0, 1 } -- xdrun4: 0x5E's callback, element 0x81E (the nickname): the shiny test 0x80141C44 -> colour 0xFFDC00 | the window's alpha (0x800366CC), else 0xFFFFFF | alpha
M.TURN = { -0.1, 0.3 } -- 0x801123E4's vector (r2 - 0x7C18 / - 0x7C14)
M.ZOOM = 1.0 -- RECONSTRUCTED: the viewer's distance factor (tuned on Dolphin: TEDDIURSA / URSARING)
M.TXT = { lv = 15064, cancel = 15422, info = 15075, switch = 15076, set = 15419, details = 15078, none = 15386, hidden = 15060,
  exp = 15376, gauge = 15377, heart = 15085, natureLine = 15073, natureOnly = 15095, unknown = 2373, dash1 = 15092, dash2 = 15093,
  dash3 = 15094, power = 15081, acc = 15082, slash = 15080 }
M.HP_PART = { 0xF3, 0xF4, 0xF5 } -- green / yellow / red
M.EXP_PART, M.CSR_PART, M.HELD_PART, M.NEW_PART = 0xF6, 0xF2, 0xF7, 0xF8
M.EFF_PART = { [0x3F] = 0x35D, [0x41] = 0x35F, [0x42] = 0x360, [0x43] = 0x35E }
M.STATUS_PART = { fnt = 0x7E, psn = 0x83, tox = 0x83, par = 0x80, brn = 0x81, frz = 0x82, slp = 0x85 } -- 0x80321E48 (mode 1)
M.BALL_PART = { [1] = 0x18F, [2] = 0x190, [3] = 0x191, [4] = 0x192, [5] = 0x187, [6] = 0x18E, [7] = 0x18D, [8] = 0x18C, [9] = 0x18B,
  [10] = 0x18A, [11] = 0x189, [12] = 0x188 } -- RECONSTRUCTED from the game's RAM (common_rel's table, [r13 - 0x7554]); not in cache 27
M.TAG_FROM_ICON = 0x12A
-- the ball's part: cache 28+ keeps common_rel's table (xd.balls), else the table above
function M.ballPart(f, ball)
  local d = f and (function() local ok, x = pcall(require("src.xd.XdBattle").data, f); return ok and x or nil end)()
  local t = d and d.xd and d.xd.balls
  local p = t and t[ball]
  if p and p > 0 then return p end
  return M.BALL_PART[ball] or M.BALL_PART[4]
end
-- the chart's mark elements -> the defending type (0x80034A08's case chain)
M.TYPE_AT = { [0x1F8] = 0, [0x1F7] = 1, [0x1F4] = 2, [0x1F6] = 3, [0x1F5] = 4, [0x1F2] = 5, [0x1F3] = 6, [0x1F1] = 7, [0x1F0] = 8,
  [0x1EF] = 10, [0x1EE] = 11, [0x1EC] = 12, [0x1ED] = 13, [0x1EA] = 14, [0x1EB] = 15, [0x1E9] = 16, [0x1E8] = 17 }
M.SHADOW_MOVES = { 0x164, 0x175 }
M.stats = { draws = 0, models = 0, pages = {}, tags = 0, tagFallback = 0, keys = 0 }

local function W() return require("src.xd.Xd21Win") end
local function H() return require("src.xd.Xd20Menu") end

-- ---- pure helpers ----------------------------------------------------------------------------------------------------
function M.isShadowMove(id) return type(id) == "number" and id >= M.SHADOW_MOVES[1] and id <= M.SHADOW_MOVES[2] end
function M.isShadow(m) return m and m.shadow and not m.purified and true or false end
function M.hpPart(hp, max)
  local r = (hp or 0) / math.max(1, max or 1)
  if r >= 0.5 then return M.HP_PART[1] elseif r >= 0.2 then return M.HP_PART[2] end
  return M.HP_PART[3]
end
-- the EXP bar's width (0x80035C20: ceil(w x (exp - e0) / (e1 - e0)))
function M.expWidth(w, exp, e0, e1)
  local span = (e1 or 0) - (e0 or 0)
  if span <= 0 then return 0 end
  local v = math.max(0, math.min(span, (exp or 0) - e0))
  return math.floor((v * w + span - 1) / span)
end
-- the heart gauge (0x8005F740): five segments, 38 px with 2 px gaps from x + 1; the filled share = remaining / max
function M.gaugeSegments(x, y, frac)
  local segs = {}
  frac = math.max(0, math.min(1, frac or 0))
  local total = 5 * 38
  local fill = frac * total
  for k = 0, 4 do
    local sx = x + 1 + k * 40
    local f = math.max(0, math.min(38, fill - k * 38))
    segs[#segs + 1] = { x = sx, y = y + 1, w = 38, h = 12, fill = f }
  end
  return segs
end
-- message segments: code 0x38 toggles the orange colour; 0x00 a new line; other codes dropped; vars by code letter
function M.segments(raw, vars)
  vars = vars or {}
  local lines, line, orange, buf, small = {}, {}, false, {}, false
  local function flush() if #buf > 0 then line[#line + 1] = { t = table.concat(buf), o = orange, small = small }; buf = {} end end
  local i, n = 1, #(raw or "")
  while i <= n do
    local c = raw:sub(i, i)
    if c == "\1" then
      local k = raw:sub(i + 1, i + 1)
      i = i + 2
      if k == "8" then flush(); orange = not orange
      elseif k == "\7" then flush(); small = true -- RECONSTRUCTED: code 0x07's narrower print (measured: "HEART GAUGE" 117 px)
      elseif k == "\0" then flush(); lines[#lines + 1] = line; line = {}
      elseif k == "\2" or k == "\3" then break
      elseif vars[k] ~= nil then buf[#buf + 1] = tostring(vars[k]) end
    else buf[#buf + 1] = c; i = i + 1 end
  end
  flush(); lines[#lines + 1] = line
  return lines
end
function M.plain(raw, vars)
  local out = {}
  for _, l in ipairs(M.segments(raw, vars)) do local t = {}; for _, s in ipairs(l) do t[#t + 1] = s.t end; out[#out + 1] = table.concat(t) end
  return table.concat(out, " ")
end
-- the page key: left / right within 1 .. 4 (no wrap: Dolphin, page 4 + right stays)
function M.turn(page, dir) return math.max(1, math.min(M.PAGES, (page or 1) + dir)) end
-- the A capsule's text and visibility (0x80035F98, pages: 1-based)
function M.aButton(page, mode, shadow, canSwitch)
  if page ~= 3 then return nil end
  if mode == "learn" then return M.TXT.set end
  if mode == "info" or mode == "held" then
    if shadow or not canSwitch then return nil end
    return M.TXT.switch
  end
  return M.TXT.info
end
-- the type tag part of a type row (RECONSTRUCTED: +0x02 = +0x04 - 0x12A)
function M.tagPart(row)
  if row and row.tag and row.tag > 0 then return row.tag end -- cache 28+: the row's own +0x02
  local icon = row and row.name and math.floor(row.name / 0x10000)
  if not icon or icon <= M.TAG_FROM_ICON then return nil end
  return icon - M.TAG_FROM_ICON
end

-- ---- data ------------------------------------------------------------------------------------------------------------
local function battleData(f) local ok, d = pcall(require("src.xd.XdBattle").data, f); return ok and d or nil end
local function textOf(f, id) return H().sys(f, id) or H().pm(f, id) or H().common(f, id) end
local function species(f, sp) local d = battleData(f); return d and d.xd and d.xd.species and d.xd.species[sp] end
local function speciesName(f, sp)
  local d = battleData(f)
  local row = d and d.xd and d.xd.species and d.xd.species[sp]
  local nm = row and row.n and d.common and d.common[row.n]
  if nm then return H().flat(nm) end
  return nil
end
function M.list(doc, win)
  local w = W().window(doc, win)
  local ch = W().chain(doc, win)
  if not (w and ch) then return nil end
  local t = {}
  for _, c in ipairs(ch) do t[#t + 1] = { i = c.i, x = w.x + c.e.x, y = w.y + c.e.y, w = c.e.w, h = c.e.h, part = c.e.part, text = c.e.text, f = c.e.f, alpha = c.e.alpha } end
  return t
end

-- ---- drawing context -------------------------------------------------------------------------------------------------
local Ctx = {}
Ctx.__index = Ctx
function Ctx:part(pid, x, y, w, h, a, col)
  if not pid or pid == 0 then return false end
  local c = col or { 255, 255, 255, 255 }
  return W().drawPart(self.f, self.doc, pid, x, y, w, h, { c[1], c[2], c[3], (c[4] or 255) * (a or 1) * self.alpha }, self.ox, self.oy, self.s)
end
function Ctx:partNat(pid, x, y, a)
  local p = self.doc.parts[pid]
  if not p then return false end
  return self:part(pid, x, y, math.abs(p.w), math.abs(p.h), a)
end
function Ctx:width(t, font) return self.ui.g:textWidth(font or self.font, t) * (self.ts or 1) end
function Ctx:text(t, x, y, col, font, sc)
  if not t or t == "" then return 0 end
  font = font or self.font
  local k = (sc or 1) * (self.ts or 1)
  local c = col or { 1, 1, 1, 1 }
  self.ui.g:text(font, t, self.ox + x * self.s, self.oy + (y + (self.dy or 0)) * self.s, { scale = k * self.s, color = { c[1], c[2], c[3], (c[4] or 1) * self.alpha } })
  return self.ui.g:textWidth(font, t) * k
end
-- a message with its 0x38 colour toggles; align "r" = right edge at x + w; returns the width of the first line
function Ctx:msg(raw, x, y, w, align, vars, lineH, font, white)
  local lines = M.segments(raw or "", vars)
  local first
  for li, segs in ipairs(lines) do
    local tw = 0
    for _, sg in ipairs(segs) do tw = tw + (sg.small and self:smallWidth(sg.t, font) or self:width(sg.t, font)) end
    local xx = x
    if align == "r" and w then xx = x + w - tw elseif align == "c" and w then xx = x + (w - tw) / 2 end
    for _, sg in ipairs(segs) do
      local col = (sg.o and not white) and M.ORANGE or nil
      if sg.small then xx = xx + self:small(sg.t, xx, y + (li - 1) * (lineH or 22), col, font) else xx = xx + self:text(sg.t, xx, y + (li - 1) * (lineH or 22), col, font) end
    end
    first = first or tw
  end
  return first or 0
end
-- a value text (0x80108510's print): the glyphs M.TRACK px closer than the labels' (RECONSTRUCTED: measured on Dolphin,
-- "None" 40 px / "TEDDIURSA" 91 px against the labels' exact widths)
local function chars(t) local out = {}; for ch in tostring(t):gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out + 1] = ch end; return out end
function Ctx:strWidth(t, font)
  local cs = chars(t)
  local w = 0
  for _, ch in ipairs(cs) do w = w + self:width(ch, font) end
  return w + M.TRACK * math.max(0, #cs - 1)
end
function Ctx:str(t, x, y, w, align, col, font)
  t = tostring(t or "")
  local tw = self:strWidth(t, font)
  local xx = x
  if align == "r" and w then xx = x + w - tw elseif align == "c" and w then xx = x + (w - tw) / 2 end
  for _, ch in ipairs(chars(t)) do xx = xx + self:text(ch, xx, y, col, font) + M.TRACK end
  return tw
end
M.TRACK = -2
M.SMALL = 0.85 -- code 0x07's glyph scale (with M.TRACK)
function Ctx:smallWidth(t, font) local o = self.ts; self.ts = o * M.SMALL; local w = self:strWidth(t, font); self.ts = o; return w end
function Ctx:small(t, x, y, col, font) local o = self.ts; self.ts = o * M.SMALL; local w = self:str(t, x, y + 2, nil, nil, col, font); self.ts = o; return w end

-- ---- the member ----------------------------------------------------------------------------------------------------
local function member(bag)
  local u = bag.ui
  local party = u.party20 or bag:party()
  return party and party[u.mon or 1], party
end
local function moveIds(m) return require("src.xd.Xd10Field").ids(m) end
local function moveRow(f, id) local d = battleData(f); return d and d.battle and d.battle.moves and d.battle.moves[id] end
local function typeRow(f, t) local d = battleData(f); return d and d.xd and d.xd.types and d.xd.types[t] end

-- the moves the page lists: the member's (+ the learn mode's new one)
function M.rows(m, learn)
  local ids = {}
  for i, id in ipairs(moveIds(m)) do ids[i] = id end
  if learn then ids[#ids + 1] = learn.move end
  return ids
end
-- the cursor's row k (1-based) -> the move id
function M.cursorMove(m, u)
  local rows = M.rows(m, u.learn35)
  local k = u.learn35 and u.learn35.sel or u.info38
  return k and rows[k], rows
end

-- ---- the model ---------------------------------------------------------------------------------------------------------
-- xd42m: URSARING was framed ~20 % small: the idle clip's FIRST frame has its arms flung out (the widest pose), so the box
-- the camera fits was wide. Dolphin's move-replace screen (evodol1 l4) shows the arms in. "minpose" = the posed box of the
-- idle frame (of POSE_SAMPLES spread over the clip) whose largest extent is smallest. RECONSTRUCTED (XD's viewer numbers
-- are not read); "posed" = xd38m's first frame, "rest" = the model's own box.
M.FRAME_BOX, M.POSE_SAMPLES = "minpose", 8
-- (pure over a bounds function) the box with the smallest largest extent: bounds(frame) -> min, max ({x, y, z})
function M.minPoseBox(bounds, frames, n)
  n = n or 8
  local bestMin, bestMax, best
  for k = 0, n - 1 do
    local fr = (frames - 1) * k / n
    local a, b = bounds(fr)
    if a and b then
      local ext = math.max(b[1] - a[1], b[2] - a[2], b[3] - a[3])
      if not best or ext < best then best, bestMin, bestMax = ext, a, b end
    end
  end
  return bestMin, bestMax
end
function M.modelView(bag, m, w, h)
  local S = require("src.colosseum.field.FieldSummary17")
  local f = bag.f
  local d = battleData(f)
  local pk = d and d.pkx
  if not (pk and pk.species) then return nil end
  local okK, dark28 = pcall(function() return require("src.xd.Xd28Dark").archive(pk, m) end) -- xd28s: an unpurified Shadow LUGIA = pkx_darklugia
  dark28 = okK and dark28 or nil
  local key = tostring(m.species) .. ":" .. tostring(m.shadow and not m.purified) .. (dark28 and "d" or "")
  local st = bag._sum38
  if st and st.key == key then return st end
  local archive = dark28 or pk.species[m.species]
  local rec = S.record(f, archive)
  st = { key = key, archive = archive, rec = rec, frame = 0, t = love.timer.getTime() }
  bag._sum38 = st
  if not rec then return st end
  local A = require("src.colosseum.field.FieldActor")
  local okm, model = pcall(A.model, f, rec)
  if not (okm and model and model.mesh) then return st end
  st.model = model
  local info = pk.models and pk.models[archive]
  local r0 = info and info.mot and info.mot[0]
  local idle = r0 and r0.a and r0.a[1]
  st.clipIx = (idle and model.anims and idle + 1 <= #model.anims.clips) and idle + 1 or A.roleClip(model, nil, "idle")
  st.clip = A.clip(model, st.clipIx)
  -- RECONSTRUCTED: framed on the POSED box (the idle clip's first frame, LegendSummary.posedBounds), max(w, h) as
  -- Colosseum's viewer; Dolphin: XD001 / TEDDIURSA close, URSARING drawn ~20 % smaller than the game's (XD's own viewer
  -- numbers are not read)
  local vd = { view = { rotX = M.TURN[1], rotY = M.TURN[2] }, models = {}, zoomDefault = M.ZOOM }
  local r2 = rec
  if M.FRAME_BOX ~= "rest" then pcall(function() -- xd42m: M.FRAME_BOX = "rest" frames on the model's own box (harness compare)
    local LS = require("src.colosseum.plus.legends.LegendSummary")
    local pmin, pmax
    if M.FRAME_BOX == "minpose" and st.clip and (st.clip.frames or 0) > 1 and not M.POSE_FRAME then
      pmin, pmax = M.minPoseBox(function(fr) return LS.posedBounds(model.mesh, st.clip, fr) end, st.clip.frames, M.POSE_SAMPLES)
    else
      pmin, pmax = LS.posedBounds(model.mesh, st.clip, M.POSE_FRAME or 0)
    end
    if pmin and pmax then r2 = setmetatable({ bmin = pmin, bmax = pmax }, { __index = rec }) end
  end) end
  st.cam = S.frame(vd, r2, m.species, w / h) or S.frame(vd, rec, m.species, w / h)
  return st
end
function M.drawModel(c, bag, m, e)
  local S = require("src.colosseum.field.FieldSummary17")
  local w, h = math.max(32, math.floor(e.w * c.s)), math.max(32, math.floor(e.h * c.s))
  local ok, st = pcall(M.modelView, bag, m, e.w, e.h)
  if not (ok and st and st.model and st.cam) then return false end
  local okr, cv = pcall(S.render, st, w, h)
  if not (okr and cv) then return false end
  local x, y = c.ox + e.x * c.s, c.oy + e.y * c.s
  local S3 = require("src.xd.XdShadow3") -- xdparty3
  if S3.ON and M.isShadow(m) then -- xdparty3: the game's look (Dolphin sh2 / sh3): the model untinted, blue-violet wisps over and round it
    S3.aura(cv, x, y, w, h, c.alpha, c.s, false)
    love.graphics.setColor(S3.TINT[1], S3.TINT[2], S3.TINT[3], c.alpha); love.graphics.draw(cv, x, y)
    S3.aura(cv, x, y, w, h, c.alpha, c.s, true)
    M.stats.models = M.stats.models + 1
    return true
  end -- xdparty3
  if M.isShadow(m) then M.aura(cv, x, y, w, h, c.alpha, c.s, false) end
  love.graphics.setColor(M.isShadow(m) and M.AURA_TINT[1] or 1, M.isShadow(m) and M.AURA_TINT[2] or 1, M.isShadow(m) and M.AURA_TINT[3] or 1, c.alpha)
  love.graphics.draw(cv, x, y)
  if M.isShadow(m) then M.aura(cv, x, y, w, h, c.alpha, c.s, true) end
  M.stats.models = M.stats.models + 1
  return true
end

-- A Shadow member's aura in the picture box (Dolphin: purple smoke over and round the model, the model tinted).
-- RECONSTRUCTED: the game's is a particle effect (not decoded); here the model's silhouette blurred upward in purple
-- behind it and soft purple puffs rising in front, by the clock.
M.AURA_TINT = { 0.92, 0.66, 1.0 }
M.AURA_COL = { 0.55, 0.12, 0.95 }
function M.aura(cv, x, y, w, h, alpha, s, front)
  local g = love.graphics
  local t = love.timer.getTime()
  g.push("all")
  g.setScissor(math.floor(x), math.floor(y), w, h)
  g.setBlendMode("add")
  if not front then
    for k = 1, 9 do
      local sc = 1 + 0.035 * k
      local wob = math.sin(t * 2.3 + k) * 3 * s
      g.setColor(M.AURA_COL[1], M.AURA_COL[2], M.AURA_COL[3], 0.16 * alpha)
      g.draw(cv, x + w / 2 + wob, y + h / 2 - k * 2.2 * s, 0, sc, sc, w / 2, h / 2)
    end
  else
    for k = 1, 46 do
      local seed = (k * 7919) % 997 / 997
      local life = 1.6 + seed
      local ph = ((t + seed * 9) % life) / life
      local px = x + w * (0.22 + 0.56 * ((k * 0.618) % 1)) + math.sin(t * 1.7 + k) * 6 * s
      local py = y + h * (0.92 - 0.8 * ph)
      local r = (5 + 9 * seed) * s * (0.6 + ph)
      g.setColor(M.AURA_COL[1], M.AURA_COL[2] * 0.8, M.AURA_COL[3], 0.11 * alpha * math.sin(ph * math.pi))
      g.circle("fill", px, py, r)
    end
  end
  g.pop()
end

-- ---- the windows -------------------------------------------------------------------------------------------------------
local function eff(f, mt, t)
  local r = typeRow(f, mt)
  local v = r and r.eff and r.eff[t]
  if v == nil then return nil end
  if v <= 0 then return 0x43 elseif v < 1 then return 0x42 elseif v > 1 then return 0x41 end
  return 0x3F
end

function M.tag(c, t, x, y, w, h)
  local part = M.tagPart(typeRow(c.f, t))
  if part and c.doc.parts[part] and c:part(part, x, y, w, h) then M.stats.tags = M.stats.tags + 1; return true end
  M.stats.tagFallback = M.stats.tagFallback + 1
  return pcall(require("src.xd.Xd11Summary").typeTag, c.ui, t, c.ox + x * c.s, c.oy + y * c.s, w * c.s, h * c.s)
end

-- 0x5E: the frame, the header, the buttons, the model
function M.drawMain(c, bag, m, u)
  local list = M.list(c.doc, M.MAIN)
  if not list then return false end
  local page = u.page or 1
  local mode = u.learn35 and "learn" or (u.held38 and "held") or (u.info38 and "info") or nil
  local shadow = M.isShadow(m)
  local aText = M.aButton(page, mode, shadow, u.canSwitch38 ~= false and not u.learn35)
  if u.pick14 and page == 3 then aText = M.TXT.set end -- xdcut14: state 7 (0x80036174: 0x3C3B SET) - the MOVE DELETER's pick (mode 0x11)
  local DIGIT = { [0x80F] = 1, [0x80E] = 2, [0x80D] = 3, [0x80C] = 4 }
  local ACAP = { [0x811] = true, [0x812] = true, [0x815] = true }
  local MARK = { [0x817] = 8, [0x818] = 4, [0x819] = 2, [0x81A] = 1 }
  for _, e in ipairs(list) do
    local i = e.i
    local a = (e.alpha or 255) / 255
    if DIGIT[i] then c:part(e.part, e.x, e.y, e.w, e.h, 1, DIGIT[i] == page and { 255, 255, 255, 255 } or M.GREY)
    elseif ACAP[i] then if aText then c:part(e.part, e.x, e.y, e.w, e.h, a) end
    elseif MARK[i] then if (m.marks or 0) % (MARK[i] * 2) >= MARK[i] then c:part(e.part, e.x, e.y, e.w, e.h, a) end
    elseif i == 0x81F then M.drawModel(c, bag, m, e)
    elseif i == 0x816 then c:part(M.ballPart(c.f, m.ball or 4), e.x, e.y, e.w, e.h)
    elseif i == 0x805 then
      local st = (m.hp or 1) <= 0 and "fnt" or (type(m.status) == "string" and m.status:lower():sub(1, 3)) or nil
      if st and M.STATUS_PART[st] then c:part(M.STATUS_PART[st], e.x, e.y, e.w, e.h) end
    elseif i == 0x804 then -- the POKeRUS mark (0xB5): the port keeps none
    elseif i == 0x81B then c:msg(textOf(c.f, M.TXT.cancel), e.x, e.y, nil, nil, nil, nil, nil, true)
    elseif i == 0x81C then if aText then c:msg(textOf(c.f, aText), e.x, e.y, nil, nil, nil, nil, nil, true) end
    elseif i == 0x81D then
      local lw = c:str(H().flat(textOf(c.f, M.TXT.lv) or "Lv"), e.x, e.y, nil, nil, M.ORANGE)
      c:str(tostring(m.level or "?"), e.x + lw + 3, e.y)
    elseif i == 0x81E then
      c:str(m.name or "?", e.x, e.y, nil, nil, m.shiny == true and M.SHINY_NAME or nil) -- xdrun4: a shiny POKeMON's nickname in gold (0x800366B8: 0xFFDC00 | alpha)
      M.genderMark(c, m, e.x + 120, e.y)
    elseif e.part ~= 0 then c:part(e.part, e.x, e.y, e.w, e.h, a) end
  end
  return true
end
function M.genderMark(c, m, x, y)
  local sp = species(c.f, m.species)
  if sp and sp.r == 255 then return end -- a genderless species shows none (Dolphin: LUGIA)
  local gm = require("src.xd.Xd11Summary").gender(sp and sp.r, m)
  if gm ~= "m" and gm ~= "f" then return end
  local raw = textOf(c.f, gm == "m" and 0x9C5 or 0x9C6)
  local t = raw and H().flat(raw) or (gm == "m" and "\226\153\130" or "\226\153\128")
  c:text(t, x, y, gm == "m" and { 0.13, 0.47, 1, 1 } or { 1, 0.35, 0.5, 1 })
end

-- 0x5F: INFO
function M.drawInfo(c, bag, m, list)
  local f = c.f
  local shadow = M.isShadow(m)
  local sp = species(f, m.species)
  for _, e in ipairs(list) do
    local i = e.i
    if e.part ~= 0 then c:part(e.part, e.x, e.y, e.w, e.h, (e.alpha or 255) / 255)
    elseif i == 0x264 then c:str(speciesName(f, m.species) or m.name or "?", e.x, e.y); M.genderMark(c, m, e.x + 120, e.y)
    elseif i == 0x21D or i == 0x21C then
      local t = sp and sp.t and sp.t[i == 0x21D and 1 or 2]
      if t and not (i == 0x21C and t == sp.t[1]) then M.tag(c, t, e.x, e.y, e.w, e.h) end
    elseif i == 0x261 then
      if shadow then c:msg(textOf(f, M.TXT.hidden), e.x, e.y)
      else local St = require("src.xd.XdState"); c:str(St.playerName(f.scripts and f.scripts.state or St.get(), f.cache) or "", e.x, e.y) end
    elseif i == 0x25F then
      if shadow then c:msg(textOf(f, M.TXT.hidden), e.x, e.y)
      else
        local id = (m.otId or (f.scripts and f.scripts.state and f.scripts.state.trainerId) or 0) % 100000
        local s5 = ("%05d"):format(id)
        for k = 1, 5 do c:str(s5:sub(k, k), e.x + (k - 1) * 13, e.y) end
      end
    elseif i == 0x25D then
      local sh = bag.shop and bag:shop()
      local name = m.item and m.item ~= 0 and sh and sh:itemName(m.item)
      c:str(name or H().flat(textOf(f, M.TXT.none) or "None"), e.x, e.y)
    elseif i == 0x25C then M.drawMemo(c, m, e)
    elseif e.text and e.text ~= 0 then c:msg(textOf(f, e.text), e.x, e.y) end
  end
end
-- the memo (0x80035088 case 0x25C): line 1 = 15073 (nature "????" while the heart level < 3) or 15095 (the EEVEE family);
-- line 2 = the place (Xd20Menu.memo's second line)
M.EEVEE = { [133] = true, [134] = true, [135] = true, [136] = true, [196] = true, [197] = true }
function M.memoLines(f, m)
  local shadow = M.isShadow(m)
  local lvl = shadow and H().heartLevel(m.heart, m.heartMax) or 7
  local nat = (shadow and lvl < 3) and textOf(f, M.TXT.unknown) or (m.nature and H().common(f, 3201 + m.nature))
  local natT = nat and H().flat(nat) or ""
  local l1 = textOf(f, M.EEVEE[m.species] and M.TXT.natureOnly or M.TXT.natureLine)
  local vars = { U = natT, ["4"] = m.metLv or m.metLevel or m.level or "" }
  local out = { { raw = l1, vars = vars } }
  local okM, lines = pcall(H().memo, f, { species = m.species, nature = m.nature, metLv = m.metLv or m.metLevel, level = m.level, metRoom = m.metRoom, shadow = m.shadow, purified = true })
  if okM and lines and lines[2] then out[2] = { plain = lines[2] } end
  return out
end
function M.drawMemo(c, m, e)
  for k, l in ipairs(M.memoLines(c.f, m)) do
    local y = e.y + M.MEMO_DY + (k - 1) * M.MEMO_PITCH
    if l.raw then c:msg(l.raw, e.x, y, nil, nil, l.vars, nil, M.FONT_BIG) elseif l.plain then c:msg(l.plain, e.x, y, nil, nil, nil, nil, M.FONT_BIG) end
  end
end
M.MEMO_PITCH, M.MEMO_DY = 33, -4 -- RECONSTRUCTED (measured: Dolphin's two memo lines)

-- 0x60: STATUS
function M.drawStatus(c, bag, m, list)
  local f = c.f
  local shadow = M.isShadow(m)
  local sp = species(f, m.species)
  local okR, real = pcall(H().statsOf, f, m)
  local st = (okR and real) and { [0x852] = real.atk, [0x850] = real.def, [0x84E] = real.spa, [0x84C] = real.spd, [0x84A] = real.spe } or {}
  local maxHp = (okR and real and real.hp) or m.max
  local lv = m.level or 1
  local S11 = require("src.xd.Xd11Summary")
  local e0, e1 = S11.expAt(sp and sp.g, lv), S11.expAt(sp and sp.g, lv + 1)
  local have = m.exp or e0
  local EXP_ONLY = { [0x837] = true, [0x83C] = true, [0x846] = true, [0x847] = true, [0x848] = true }
  local GAUGE = { [0x83D] = true, [0x83F] = true, [0x840] = true, [0x841] = true, [0x842] = true }
  for _, e in ipairs(list) do
    local i = e.i
    if shadow and EXP_ONLY[i] then -- 0x80034F38: hidden for a Shadow POKeMON
    elseif GAUGE[i] then -- hidden; 0x83E draws the gauge
    elseif e.part ~= 0 then c:part(e.part, e.x, e.y, e.w, e.h, (e.alpha or 255) / 255)
    elseif i == 0x854 then
      c:str(tostring(m.hp or 0), e.x, e.y, 55, "r")
      c:msg(textOf(f, M.TXT.slash) or "/", e.x + 55, e.y)
      c:str(tostring(m.max or maxHp or 0), e.x, e.y, e.w, "r")
    elseif i == 0x83B then
      local r = (m.hp or 0) / math.max(1, m.max or maxHp or 1)
      local w = math.floor(e.w * math.max(0, math.min(1, r)) + 0.5)
      if w > 0 then c:part(M.hpPart(m.hp, m.max or maxHp), e.x, e.y, w, e.h) end
    elseif st[i] then c:str(tostring(st[i]), e.x, e.y, e.w, "r")
    elseif i == 0x849 then
      if shadow then c:msg(textOf(f, M.TXT.heart + H().heartLevel(m.heart, m.heartMax)), e.x, e.y, nil, nil, nil, 22, M.FONT_BIG)
      else c:msg(textOf(f, e.text ~= 0 and e.text or 15071), e.x, e.y) end
    elseif i == 0x848 then c:str(tostring(have), e.x, e.y, e.w, "r")
    elseif i == 0x846 then c:str(tostring(math.max(0, e1 - have)), e.x, e.y, e.w, "r")
    elseif i == 0x83C then local w = M.expWidth(e.w, have, e0, e1); if w > 0 then c:part(M.EXP_PART, e.x, e.y, w, e.h) end
    elseif i == 0x845 then c:msg(textOf(f, shadow and M.TXT.gauge or M.TXT.exp), e.x, e.y, nil, nil, nil, nil, nil, true)
    elseif i == 0x83E then if shadow then M.drawGauge(c, m, e) end
    elseif i == 0x844 or i == 0x843 then
      local ab = sp and sp.a and sp.a[1]
      if ab and ab > 0 then
        local raw = H().common(f, (i == 0x844 and 3100 or 3300) + ab)
        if raw then c:msg(raw, e.x, e.y, nil, nil, nil, 22, i == 0x844 and nil or M.FONT_BIG, true) end
      end
    elseif e.text and e.text ~= 0 then c:msg(textOf(f, e.text), e.x, e.y) end
  end
end
M.GAUGE_FILL, M.GAUGE_EMPTY, M.GAUGE_TOP = { 134, 0, 225 }, { 117, 117, 117 }, { 173, 52, 225 } -- measured (Dolphin)
function M.drawGauge(c, m, e)
  local g = love.graphics
  local frac = (m.heart or 0) / math.max(1, m.heartMax or 1)
  for _, sg in ipairs(M.gaugeSegments(e.x, e.y, frac)) do
    local X, Y = c.ox + sg.x * c.s, c.oy + sg.y * c.s
    g.setColor(M.GAUGE_EMPTY[1] / 255, M.GAUGE_EMPTY[2] / 255, M.GAUGE_EMPTY[3] / 255, c.alpha)
    g.rectangle("fill", X, Y, sg.w * c.s, sg.h * c.s)
    if sg.fill > 0 then
      g.setColor(M.GAUGE_FILL[1] / 255, M.GAUGE_FILL[2] / 255, M.GAUGE_FILL[3] / 255, c.alpha)
      g.rectangle("fill", X, Y, sg.fill * c.s, sg.h * c.s)
      g.setColor(M.GAUGE_TOP[1] / 255, M.GAUGE_TOP[2] / 255, M.GAUGE_TOP[3] / 255, c.alpha)
      g.rectangle("fill", X, Y, sg.fill * c.s, 1 * c.s)
    end
  end
  g.setColor(1, 1, 1, 1)
end

-- 0x62: MOVES
M.ROW_TYPE = { [0x204] = 1, [0x203] = 2, [0x202] = 3, [0x201] = 4, [0x200] = 5 }
M.ROW_NAME = { [0x253] = 1, [0x252] = 2, [0x251] = 3, [0x250] = 4, [0x24F] = 5 }
M.ROW_PP = { [0x258] = 1, [0x257] = 2, [0x256] = 3, [0x255] = 4, [0x254] = 5 }
M.DETAIL = { [0x1E1] = true, [0x1E2] = true, [0x1E3] = true, [0x1E4] = true, [0x1E5] = true, [0x1E6] = true, [0x1E7] = true, [0x24C] = true, [0x24D] = true, [0x24E] = true }
M.HEADER = { [0x388] = true, [0x389] = true, [0x38A] = true, [0x38B] = true }
function M.drawMoves(c, bag, m, list, u)
  local f = c.f
  local learn = u.learn35
  local shadow = M.isShadow(m)
  local rows = M.rows(m, learn)
  local detail = learn or u.info38
  local sel = learn and learn.sel or u.info38
  local selMove = sel and rows[sel]
  -- slot k of the element rows: in the normal mode the top row is the header (row k + 1 shows move k)
  local function slot(k) if learn then return k end return k - 1 end
  for _, e in ipairs(list) do
    local i = e.i
    if M.DETAIL[i] and not detail then -- 0x80034F38: the description panel only with a cursor
    elseif M.TYPE_AT[i] then
      if detail and selMove and not M.isShadowMove(selMove) then
        local mv = moveRow(f, selMove)
        local code = mv and mv.type and eff(f, mv.type, M.TYPE_AT[i])
        if code and M.EFF_PART[code] then c:part(M.EFF_PART[code], e.x, e.y, e.w, e.h) end
      end
    elseif M.HEADER[i] then if not learn then c:part(e.part, e.x, e.y, e.w, e.h, (e.alpha or 255) / 255) end
    elseif i == 0x1FD then if learn then c:part(e.part, e.x, e.y, e.w, e.h) end
    elseif e.part ~= 0 then c:part(e.part, e.x, e.y, e.w, e.h, (e.alpha or 255) / 255)
    elseif M.ROW_TYPE[i] then
      local k = slot(M.ROW_TYPE[i])
      local id = k >= 1 and rows[k]
      if id and not M.isShadowMove(id) then
        local mv = moveRow(f, id)
        if mv and mv.type then M.tag(c, mv.type, e.x, e.y, e.w, e.h) end
      end
      local new = (learn and k == #rows) or (id and shadow and not M.isShadowMove(id) and k > 1 and M.lockedNew(m, k))
      if id and new then c:partNat(M.NEW_PART, e.x + 7, e.y + 20) end
    elseif M.ROW_NAME[i] then
      local k = slot(M.ROW_NAME[i])
      local id = k >= 1 and rows[k]
      if id then c:str(require("src.xd.Xd35Learn").moveName(f, id), e.x, e.y)
      elseif k >= 1 and k <= 4 then c:msg(textOf(f, M.TXT.dash1), e.x, e.y) end
    elseif M.ROW_PP[i] then
      local k = slot(M.ROW_PP[i])
      local id = k >= 1 and rows[k]
      if id then
        local sw = c:width(H().flat(textOf(f, M.TXT.slash) or "/"))
        local half = math.floor((e.w - sw) / 2)
        if M.isShadowMove(id) then
          local dd = H().flat(textOf(f, M.TXT.dash2) or "--")
          c:str(dd, e.x, e.y, half, "r"); c:str(dd, e.x, e.y, e.w, "r")
        else
          local mv = moveRow(f, id)
          local mx = mv and (mv.pp or mv.p) or 0
          local cur = (not (learn and k == #rows)) and m.pp and m.pp[k] or mx
          c:str(tostring(cur), e.x, e.y, half, "r"); c:str(tostring(mx), e.x, e.y, e.w, "r")
        end
        c:msg(textOf(f, M.TXT.slash) or "/", e.x + half, e.y)
      end
    elseif i == 0x205 then
      if sel then c:partNat(M.CSR_PART, e.x, e.y + (learn and (sel - 1) or sel) * 44) end
      if u.held38 then c:partNat(M.HELD_PART, e.x, e.y + u.held38 * 44) end
    elseif i == 0x24E or i == 0x24D then
      if selMove then
        local mv = moveRow(f, selMove)
        local v = mv and (i == 0x24E and mv.power or mv.acc)
        c:msg(textOf(f, e.text), e.x, e.y)
        if v and v > 1 then c:str(tostring(v), e.x, e.y, e.w, "r") else c:msg(textOf(f, M.TXT.dash3), e.x + e.w - c:width("---"), e.y) end
      end
    elseif i == 0x24C then
      local raw = selMove and H().sys(f, M.descId(selMove, f))
      if raw then c:msg(raw, e.x, e.y, nil, nil, nil, 24, M.FONT_BIG, true) end
    end
  end
end
-- RECONSTRUCTED: a Shadow POKeMON's normal moves after the first carry NEW until the heart opens them (the record's +0x44
-- bytes, 0x8014B234; the port keeps m.markBits like Xd24Battle.markShown)
function M.lockedNew(m, k)
  return not (m.markBits and m.markBits[k - 1])
end

-- the move's description: start.dol's message 10500 + the move (RECONSTRUCTED: the move row's own field is not in cache 27);
-- by the move's name id: a normal move's text = its name + 8500 (TACKLE 2033 -> 10533), a Shadow move's = its name + 8502
-- (Dolphin: SHADOW BLITZ 2356 -> 10858, SHADOW MIST 2368 -> 10870: the Shadow texts sit two further on)
function M.descId(id, f)
  local mv = f and moveRow(f, id)
  if mv and type(mv.desc) == "number" and mv.desc > 0 then return mv.desc end -- cache 28+: the row's own +0x2C
  local nm = mv and mv.name
  if type(nm) == "number" and nm > 0 then return nm + 8500 + (M.isShadowMove(id) and 2 or 0) end
  return 10500 + id
end

-- 0x63: RIBBONS
M.RIBBON_DETAIL = { [0x21E] = true, [0x220] = true, [0x229] = true, [0x259] = true, [0x25A] = true }
function M.drawRibbons(c, bag, m, list)
  for _, e in ipairs(list) do
    local i = e.i
    if e.part ~= 0 and e.part >= 0xFC and e.part <= 0x11B then -- the ribbons' pictures: none owned
    elseif M.RIBBON_DETAIL[i] then -- 0x80033440: the description panel only with a ribbon under the cursor (none)
    elseif e.part ~= 0 then c:part(e.part, e.x, e.y, e.w, e.h, (e.alpha or 255) / 255)
    elseif i == 0x25B then c:str(tostring(m.ribbons and #m.ribbons or 0), e.x, e.y, e.w, "r") end
  end
end

-- ---- the screen ---------------------------------------------------------------------------------------------------------
M.FONT, M.FONT_BIG = 1, 0
M.TS = 1.0     -- RECONSTRUCTED: the value / label font's scale on the 640 x 480 frame (measured)
M.TEXT_DY = -1 -- RECONSTRUCTED: the text's offset in its element (measured)
function M.draw(ui, bag, L)
  if not M.ON then return false end
  local u = bag.ui
  local f = ui.f
  local doc = f and W().doc(f.cache)
  if not doc then return false end
  local m = member(bag)
  if not m then return false end
  u.page = u.page or 1
  if not u.ensured20 then u.ensured20 = true; pcall(function() if H().ensure(f, m, nil, f.rec and f.rec.archive) and f.scripts and f.scripts.state then f.scripts.state.dirty = true end end) end
  local now = love.timer.getTime()
  u.t38 = u.t38 or now
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local c = setmetatable({ ui = ui, f = f, doc = doc, ox = ox, oy = oy, s = s, alpha = 1, font = M.FONT, ts = M.TS, dy = M.TEXT_DY }, Ctx)
  g.setColor(0, 0, 0, 1); g.rectangle("fill", vx, vy, vw, vh)
  g.push("all")
  g.setScissor(math.floor(ox), math.floor(oy), math.ceil(640 * s), math.ceil(480 * s))
  local ok, err = pcall(function()
    M.drawMain(c, bag, m, u)
    local win = M.PAGE_WIN[u.page]
    local list = win and M.list(doc, win)
    if list then
      if u.page == 1 then M.drawInfo(c, bag, m, list)
      elseif u.page == 2 then M.drawStatus(c, bag, m, list)
      elseif u.page == 3 then M.drawMoves(c, bag, m, list, u)
      else M.drawRibbons(c, bag, m, list) end
    end
  end)
  g.pop()
  if not ok then M.err = err; print("xd38 summary: " .. tostring(err)) end
  -- the fades (0x801A7854): from black on opening, to black on closing
  local a = 0
  if u.closing38 then a = math.min(1, (now - u.closing38) / M.FADE_OUT)
  else a = 1 - math.min(1, (now - u.t38) / M.FADE_IN) end
  if a > 0 then g.setColor(0, 0, 0, a); g.rectangle("fill", vx, vy, vw, vh) end
  g.setColor(1, 1, 1, 1)
  if u.closing38 and now - u.closing38 >= M.FADE_OUT then M.finishClose(bag) end
  M.stats.draws = M.stats.draws + 1
  M.stats.pages[u.page] = (M.stats.pages[u.page] or 0) + 1
  return ok
end

function M.finishClose(bag)
  local u = bag.ui
  if not (u and u.kind == "summary" and u.closing38) then return end
  if love.timer.getTime() - u.closing38 < M.FADE_OUT then return end
  bag._sum38 = nil
  local back = u.back
  if u.learn35 then return end
  bag.ui = back
  if back then back.t38back = love.timer.getTime() end
  if back and back.kind == "party" and not back.sub and not back.pick8 and not back.use then back.sub = { sel = 1 } end -- Dolphin: B returns to the member's SUMMARY / SWITCH / ITEM / CANCEL window
end

-- THE MOVE-LEARN LINES' BACKDROP: Dolphin (kit evodol1 frames/l1 .. l3) shows the PARTY screen (the field + the member
-- panels with their HP bars, the learner selected) behind "wants to learn the move" and its YES / NO, not the evolution
-- room. f.learn38 = { m } while Xd35Learn's chain runs (outside the replace screen).
function M.drawLearnBack(f, L)
  local ctx = f and f.learn38
  if not (M.ON and ctx) or f.evo30Pick then return false end
  if f._evo30d3 then pcall(f._evo30d3, f, L) end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, f)
  local bag = f.bag
  if not (okU and ui and bag) then return true end
  local sel = 1
  for k, mm in ipairs(bag:party() or {}) do if mm == ctx.m then sel = k end end
  local keep = bag.ui
  bag.ui = { kind = "party", sel = sel, bare38 = true }
  local ok = pcall(require("src.xd.Xd11Party").draw, ui, bag, L, 10)
  bag.ui = keep
  M.stats.learnBack = (M.stats.learnBack or 0) + 1
  return ok
end

-- THE SUMMARY OVER ANOTHER SCREEN (the Purify Chamber's member menu SUMMARY, ...): st = M.overlay(f, members, k);
-- each frame M.overlayDraw(st, L) (screen space) and keys through M.overlayKey(st, key); M.overlayDone(st) once B's fade
-- has run. The same windows / rules / fades as the party's summary.
function M.overlay(f, list, k)
  local st = { f = f }
  st.bag = { f = f, ui = { kind = "summary", mon = k or 1, party20 = list, page = 1 } }
  function st.bag:party() return list end
  function st.bag:shop() return f.bag and f.bag.shop and f.bag:shop() or nil end
  M.stats.overlays = (M.stats.overlays or 0) + 1
  return st
end
function M.overlayDone(st) return not (st and st.bag and st.bag.ui) end
function M.overlayDraw(st, L)
  if M.overlayDone(st) then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, st.f)
  if not (okU and ui) then return false end
  return M.draw(ui, st.bag, L)
end
function M.overlayKey(st, key)
  if M.overlayDone(st) then return false end
  local before = st.bag.ui.page .. ":" .. tostring(st.bag.ui.info38) .. ":" .. tostring(st.bag.ui.held38) .. ":" .. tostring(st.bag.ui.closing38)
  local used = M.key(st.bag, key)
  local u = st.bag.ui
  if u then
    local after = u.page .. ":" .. tostring(u.info38) .. ":" .. tostring(u.held38) .. ":" .. tostring(u.closing38)
    if after ~= before then
      local what = (key == "escape" or key == "backspace" or key == "x") and "cancel" or ((key == "return" or key == "space" or key == "z" or key == "kpenter") and "decide" or "cursor")
      pcall(H().play, st.f, M.SND[what])
    end
  end
  return used
end

-- keys: left / right turn the page (1 .. 4), A on MOVES = the info mode (up / down: the cursor; A: hold / swap when the
-- moves can be reordered), B leaves the info mode / closes (the fade to black); A elsewhere does nothing
local function isA(k) return k == "return" or k == "space" or k == "z" or k == "kpenter" end
local function isB(k) return k == "escape" or k == "backspace" or k == "x" end
function M.key(bag, key)
  if not M.ON then return false end
  local u = bag.ui
  if not (u and u.kind == "summary") or u.learn35 then return false end
  local f = bag.f
  local m = member(bag)
  M.stats.keys = M.stats.keys + 1
  if u.closing38 then return true end
  u.page = u.page or 1
  if u.info38 then
    local n = #moveIds(m)
    if key == "up" or key == "w" then u.info38 = math.max(1, u.info38 - 1); return true end
    if key == "down" or key == "s" then u.info38 = math.min(math.max(1, n), u.info38 + 1); return true end
    if isB(key) then if u.held38 then u.held38 = nil else u.info38 = nil end; return true end
    if isA(key) then
      if M.isShadow(m) or u.canSwitch38 == false then return true end
      if not u.held38 then u.held38 = u.info38
      else
        local a, b = u.held38, u.info38
        if a ~= b and m.moves then
          m.moves[a], m.moves[b] = m.moves[b], m.moves[a]
          if m.pp then m.pp[a], m.pp[b] = m.pp[b], m.pp[a] end
          if f.scripts and f.scripts.state then f.scripts.state.dirty = true end
        end
        u.held38 = nil
      end
      return true
    end
    return true
  end
  if key == "right" or key == "d" then u.page = M.turn(u.page, 1); return true end
  if key == "left" or key == "a" then u.page = M.turn(u.page, -1); return true end
  if key == "up" or key == "down" or key == "w" or key == "s" then return true end
  if isA(key) then
    if u.page == 3 and #moveIds(m) > 0 then u.info38 = 1 end
    return true
  end
  if isB(key) then u.closing38 = love.timer.getTime(); return true end
  return false
end
-- the sound a key's change plays (Xd20Menu.pick -> Xd19Audio's bag wrapper: window 0x5E's set 6)
function M.sound(u, what) return M.SND[what] end

-- touch: the page digits / the screen's halves turn the page, the B capsule closes, a move row = the info cursor
function M.touch(bag, L, x, y)
  local u = bag.ui
  if not (M.ON and u and u.kind == "summary") or u.learn35 then return false end
  local s = math.min(L.view.w / 640, L.view.h / 480)
  local ox, oy = L.view.x + (L.view.w - 640 * s) / 2, L.view.y + (L.view.h - 480 * s) / 2
  local px, py = (x - ox) / s, (y - oy) / s
  if px >= 480 and py >= 58 and py <= 86 then return M.key(bag, "escape") end -- the B capsule (0x814 .. 0x810)
  if px >= 340 and px <= 465 and py >= 40 and py <= 75 then -- the digits 0x80F .. 0x80C
    local k = math.max(1, math.min(4, math.floor((px - 340) / 31) + 1))
    u.page = k; u.info38, u.held38 = nil, nil
    return true
  end
  if u.page == 3 and px >= 328 and py >= 136 and py < 312 then
    local k = math.floor((py - 136) / 44) + 1
    if u.info38 == k then return M.key(bag, "return") end
    if u.info38 or #moveIds(member(bag)) >= k then u.info38 = math.min(k, math.max(1, #moveIds(member(bag)))); return true end
  end
  if px < 320 then return M.key(bag, u.info38 and "escape" or "left") end
  return M.key(bag, u.info38 and "escape" or "right")
end

return M
