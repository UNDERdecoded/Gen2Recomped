-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45: THE SUMMARY'S INFO PAGE OF A SHADOW POKeMON (the heart gauge), over
-- FieldPartyActions / FieldSummary15 (installed by field/Round45; neither is edited).
--
-- FROM THE GAME'S CODE (start.dol, USA):
--   * the page's window (0x80097480 / 0x800975B0): page 0 opens window 0x55 when the
--     member's Shadow id (member field 0xC2) is not 0, else 0x54; pages 1 / 2 are the
--     same for every member (0x56 / 0x57 by the caller's mode, 0x58).
--   * window 0x55 is 0x54's twin with the EXP lines and bar replaced: a frame
--     sprite at 428,326 (195 x 14) and FIVE run-time boxes on it (36 x 14 at x 430,
--     469, 508, 547, 586), and a text line at 253,345.
--   * the boxes' callback (0x800963CC, by the element's index: 0x595, 0x12B8..0x12BB
--     = segment 0..4): f = min(counter / 100, points) / points in single precision
--     (counter = member field 0xC5 through 0x8011FC14, points = field 0xC4; points 0
--     -> f = 1.0); lit = 4 when f >= 0.8, 3 >= 0.6, 2 >= 0.4, 1 >= 0.2, else 0
--     (sda2 constants); a segment k < lit draws sprite 278 over the whole box, the
--     segment k == lit draws it over w x 5 x (f - 0.2 x lit) (truncated, 0x800C46B0),
--     the others nothing. Colour = white with the window's alpha.
--   * the text line (element 0x582, 0x80095E84): message 11225 + the heart level
--     (0x8011F77C: 0..6).
--   * the nature line (element 0x581, 0x80095988): message 11213 with its nature
--     variable (0x55) set to message 0x934 while the heart level is below 3, else the
--     nature's name; the level variable (0x34) = the met level (member field 0x72,
--     0 -> 5).
-- RECONSTRUCTED: the partial segment is the sprite drawn into the narrower box
-- (0x80104160 is not followed: stretched, not cropped); the met level is the
-- port's m.metLevel.
--
-- No game data here.

local M = {}
M.ENABLED = true
M.INFO, M.SHADOW_INFO = 0x54, 0x55
M.SEGMENTS = { 0x595, 0x12B8, 0x12B9, 0x12BA, 0x12BB } -- 0x800963CC's switch: segment 0..4
M.HEART_LINE, M.NATURE_LINE = 0x582, 0x581
M.LOWER_LINE = 0x599 -- the lowest text line (callback 0x80095BC8, not ported): kept off round 15's nature placement
M.FILL_SPRITE = 278 -- li r9, 0x116
M.LEVEL_TEXT = 11225 -- 0x2BD9 + level
M.HIDDEN_NATURE = 0x934
M.NATURE_TEXT = 11213
M.stats = { draws = 0, lastLit = nil, lastLevel = nil }

local active, hide = false, nil

local Heart = function() return require("src.colosseum.field.Heart44") end

-- the gauge's lit count and fraction (0x800963CC) for a counter and points
function M.gauge(counter, points)
  local f32 = Heart().f32
  local f
  if not points or points == 0 then f = 1.0
  else
    local cur = f32((counter or 0) / 100)
    local mx = f32(points)
    if cur > mx then cur = mx end
    f = f32(cur / mx)
  end
  local lit
  if f >= f32(0.8) then lit = 4 elseif f >= f32(0.6) then lit = 3 elseif f >= f32(0.4) then lit = 2
  elseif f >= f32(0.2) then lit = 1 else lit = 0 end
  return lit, f
end

-- segment k's width (0 = none) for an element width w
function M.segmentWidth(k, lit, f, w)
  local f32 = Heart().f32
  if lit > k then return w end
  if lit ~= k then return 0 end
  local part = f32(f32(5.0) * f32(f - f32(0.2 * lit)))
  local v = w * part
  return v >= 0 and math.floor(v) or -math.floor(-v)
end

local function points(f, m)
  local ok, d = pcall(function() return require("src.colosseum.battle.Battle20").data(f) end)
  local row = ok and d and d.heart and m.shadow and d.heart[m.shadow]
  return row and row.points or nil
end

local function isShadow(m) return m and m.shadow and m.shadow ~= 0 and m.shadow ~= false end

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

local function text(bag, id)
  local s = bag:pocketText(id, nil)
  if type(s) ~= "string" then s = bag:shop() and bag:shop():common() and bag:shop():common()[id] end
  return type(s) == "string" and s or nil
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okW, GW = pcall(require, "src.colosseum.field.GameWindows")
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  local okP, PA = pcall(require, "src.colosseum.field.FieldPartyActions")
  if not (okW and okB and okP and type(B) == "table" and B.draw and PA.extra) then return end
  M.installed = true
  -- the info page's window for a Shadow member (0x80097480)
  local oElements = GW.elements
  GW.elements = function(self, id)
    if active and id == M.INFO and self.doc.windows[M.SHADOW_INFO] then
      local out = oElements(self, M.SHADOW_INFO)
      if hide then
        local kept = {}
        for _, el in ipairs(out) do if not hide[el.i] then kept[#kept + 1] = el end end
        return kept
      end
      return out
    end
    return oElements(self, id)
  end
  local oDrawWindow = GW.drawWindow
  GW.drawWindow = function(self, ui, id, o)
    if active and id == M.INFO and self.doc.windows[M.SHADOW_INFO] then id = M.SHADOW_INFO end
    return oDrawWindow(self, ui, id, o)
  end
  local oDraw = B.draw
  B.draw = function(self, L)
    local u = self.ui
    local m = u and u.kind == "summary" and u.page == M.INFO and self:party()[u.mon]
    if not (M.ENABLED and isShadow(m)) then return oDraw(self, L) end
    active = true
    local ok, e = pcall(oDraw, self, L)
    active, hide = false, nil
    if not ok then error(e, 0) end
  end
  -- the page's values: round 15's (type, ability, stats) with the two Shadow lines kept off, then
  -- the heart line, the nature line and the gauge from the code
  local oExtra = PA.extra
  PA.extra = function(bag, W, ui, u, put, m, L, vb)
    if not (active and u.page == M.INFO and vb) then return oExtra(bag, W, ui, u, put, m, L, vb) end
    hide = { [M.HEART_LINE] = true, [M.NATURE_LINE] = true, [M.LOWER_LINE] = true }
    -- round 47: round 15's own nature line (the third 351 x 18 line) is window 0x54's: on 0x55 the
    -- nature line is 0x581's alone (hidden below heart level 3). Since round 46 fixed the Shadow
    -- members' natures, round 15 printed the real nature there (a leak of the hidden nature).
    local l15 = {}
    for _, el in ipairs(W:elements(M.INFO)) do local x = el.e; if x.s == 0 and x.cb and x.w == 351 and x.h == 18 then l15[#l15 + 1] = x end end
    table.sort(l15, function(a, b) return a.y < b.y end)
    local skip = l15[3]
    local put0 = put
    put = function(e, ...) if skip and e == skip then return end; return put0(e, ...) end
    local okE, e = pcall(oExtra, bag, W, ui, u, put, m, L, vb)
    put = put0
    hide = nil
    if not okE then error(e, 0) end
    M.draw(bag, W, ui, u, put, m)
  end
end

-- a line wider than its box is narrowed to fit (RECONSTRUCTED, as round 28's mail page does)
function M.fit(ui, put, e, text)
  local tw = ui.textWidth and ui:textWidth(1, text) or nil
  if not tw or tw <= e.w then return put(e, text) end
  local sc = e.w / tw
  local th = ui:lineHeight(1)
  ui:text(1, text, e.x, e.y + (e.h - th * sc) / 2, { color = { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 }, scale = sc })
end

function M.draw(bag, W, ui, u, put, m)
  local doc = W.doc
  local pts = points(bag.f, m)
  local counter = m.heart or (pts and pts * 100) or 0
  local level = Heart().level(counter, pts)
  M.stats.draws, M.stats.lastLevel = M.stats.draws + 1, level
  local wx, wy = 0, 0
  local win = doc.windows[M.SHADOW_INFO]
  if win then wx, wy = win.x or 0, win.y or 0 end
  -- the heart level's line
  local hl = doc.elements[M.HEART_LINE]
  local s = text(bag, M.LEVEL_TEXT + level)
  if hl and s then M.fit(ui, put, { x = wx + hl.x, y = wy + hl.y, w = hl.w, h = hl.h }, clean(s)) end
  -- the nature line (the nature hidden below heart level 3)
  local nl = doc.elements[M.NATURE_LINE]
  if nl then
    local name
    if level < 3 then name = text(bag, M.HIDDEN_NATURE)
    else
      local d = require("src.colosseum.field.FieldSummary15").data(bag.f)
      local nat = m.nature
      if (type(nat) ~= "number" or nat > 24) and type(m.pid) == "number" then nat = m.pid % 25 end -- 0xFF on Shadow rows
      name = d and d.natures and nat and text(bag, d.natures[nat])
    end
    local raw = text(bag, M.NATURE_TEXT)
    if raw and name then
      local lv = m.metLevel or m.level
      if not lv or lv == 0 then lv = 5 end
      local line = raw:gsub("\1U", clean(name)):gsub("\0014", tostring(lv))
      M.fit(ui, put, { x = wx + nl.x, y = wy + nl.y, w = nl.w, h = nl.h }, clean(line))
    end
  end
  -- the five segments
  local lit, f = M.gauge(counter, pts)
  M.stats.lastLit = lit
  local tex, sp = W:sprite(M.FILL_SPRITE, W:windowTexture(M.SHADOW_INFO))
  if not (tex and sp) then return end
  love.graphics.setColor(1, 1, 1, 1)
  for k, idx in ipairs(M.SEGMENTS) do
    local e = doc.elements[idx]
    if e then
      local w = M.segmentWidth(k - 1, lit, f, e.w)
      if w > 0 then ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, wx + e.x, wy + e.y, w, e.h) end
    end
  end
end

return M
