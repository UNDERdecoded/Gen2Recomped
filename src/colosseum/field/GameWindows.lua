-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S MENU WINDOWS AT RUN TIME (round 11), for the field's menus.
--
-- Reads UiLayout's tables from the user's cache (cacheVersion 10): the
-- game's WINDOWS (a first element, a position), their ELEMENTS (a sprite,
-- a screen rectangle in the 640 x 480 frame, an alpha, a message id) and
-- the ANIMATIONS its menu code plays on them (12-byte commands). What the
-- game draws, where, and how it moves is data here, not the port's:
--
--   W.get(field)            the field's instance (nil without the tables)
--   W:elements(id)          a window's elements in the game's order
--   W:choices(id)           its choosable entries (flag 0x80) in order
--   W:drawWindow(ui, id, o) every element: the sprite stretched to the
--                           element's rectangle (negative width = mirrored),
--                           its alpha x the window's colour, at the window's
--                           position + the element's animated offset;
--                           o.label(e, k) -> text, colour for an entry
--   W.player(doc, anim, obj) / W.step(p, obj)  the animation interpreter:
--                           one step per 60 Hz frame, as the game's
--                           (moves with the game's three curves, colour and
--                           scale fades, waits, loops, sprite swaps)
--
-- The interpreter follows start.dol's (FORMATS.md "Menu windows"); the
-- curves: 1 linear, 2 (t/d)^2, 3 sqrt(t/d); positions are truncated to
-- whole pixels like the game's (fctiwz).

local Layout = require("src.colosseum.UiLayout")

local W = {}
W.__index = W
W.FPS = 60
W.TEXTS = { "data/generated/colosseum_text/common.lua", "data/generated/colosseum_text/pda_menu.lua",
  "data/generated/colosseum_text/pocket_menu.lua", "data/generated/colosseum_text/name_entry_menu.lua" }

function W.get(field)
  if not field then return nil end
  if field.gameWindows ~= nil then return field.gameWindows or nil end
  local ok, doc = pcall(field.cache.loadLua, field.cache, Layout.PATH)
  if not ok or type(doc) ~= "table" or type(doc.windows) ~= "table" then field.gameWindows = false; return nil end
  local self = setmetatable({ f = field, doc = doc, texts = nil, stats = { windows = 0, frames = 0, sprites = 0 } }, W)
  field.gameWindows = self
  return self
end

-- ---- tables -------------------------------------------------------------------------------
function W:window(id) return self.doc.windows[id] end

function W:elements(id)
  local w = self.doc.windows[id]
  if not w then return {} end
  local out = {}
  for _, i in ipairs(Layout.walk(self.doc, w.first)) do out[#out + 1] = { i = i, e = self.doc.elements[i] } end
  return out
end

function W:choices(id)
  local out = {}
  for _, el in ipairs(self:elements(id)) do
    if math.floor(el.e.f / 0x80) % 2 == 1 then out[#out + 1] = el end
  end
  return out
end

-- the bounding box of a window's drawn elements (game pixels)
function W:bounds(id)
  local x0, y0, x1, y1
  local w = self.doc.windows[id] or { x = 0, y = 0 }
  for _, el in ipairs(self:elements(id)) do
    local e = el.e
    if e.w ~= 0 and e.h ~= 0 and e.w > -640 then
      local ax, ay, aw = w.x + e.x, w.y + e.y, math.abs(e.w)
      x0, y0 = math.min(x0 or ax, ax), math.min(y0 or ay, ay)
      x1, y1 = math.max(x1 or ax + aw, ax + aw), math.max(y1 or ay + e.h, ay + e.h)
    end
  end
  if not x0 then return nil end
  return { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
end

-- a message by id (the common text, then the menus' texts)
function W:text(id)
  if not id or id == 0 then return nil end
  if not self.texts then
    self.texts = {}
    for _, p in ipairs(W.TEXTS) do
      local ok, t = pcall(self.f.cache.loadLua, self.f.cache, p)
      if ok and type(t) == "table" then self.texts[#self.texts + 1] = t end
    end
  end
  for _, t in ipairs(self.texts) do
    local s = t[id]
    if type(s) == "string" then return s end
  end
  return nil
end

-- a message ready to draw: the player's / partner's name codes (0x2B /
-- 0x2C, field/FieldNames) filled in, the other control codes dropped; a
-- star the font has no glyph for becomes '*'
function W:label(id, ui, font)
  local s = self:text(id)
  if not s then return nil end
  s = require("src.colosseum.front.Gender50").repair(s) -- r50: colour code 0x08's four argument bytes (caches decoded before 67)
  local N = require("src.colosseum.field.FieldNames")
  local names = N.get(self.f)
  s = s:gsub("\1%+", function() return names.player end):gsub("\1,", function() return names.partner end)
  s = s:gsub("\1.", ""):gsub("[%z\2-\31]", "")
  local f = ui and ui:font(font or 1)
  if not (f and f.glyphs and f.glyphs[0x2605]) then s = s:gsub("\226\152\133", "*") end
  return s
end

-- a sprite's texture name + rectangle; pictures the game makes at run time
-- (texture words below 0x20000) borrow the window's own atlas
function W:sprite(s, winTex)
  local sp = s and s > 0 and self.doc.sprites[s]
  if not sp then return nil end
  local t = sp.t
  if type(t) ~= "string" then t = winTex end
  return t, sp
end

function W:windowTexture(id)
  for _, el in ipairs(self:elements(id)) do
    local sp = el.e.s > 0 and self.doc.sprites[el.e.s]
    if sp and type(sp.t) == "string" then return sp.t end
  end
  return nil
end

-- ---- the animation interpreter --------------------------------------------------------------
-- obj: { x, y (the current position), hx, hy (home), r, g, b, a (0..255),
--        sx, sy (scale), sprite, flag2, flag11 }
function W.newObj(x, y)
  return { x = x or 0, y = y or 0, hx = x or 0, hy = y or 0, r = 255, g = 255, b = 255, a = 255, sx = 1, sy = 1 }
end

function W.player(doc, anim, obj)
  local cmds = Layout.anim(doc, anim)
  return { cmds = cmds, pc = 1, wait = 0, done = #cmds == 0, anim = anim }
end

local function trunc(v) if v >= 0 then return math.floor(v) end return -math.floor(-v) end
local function curveK(c, t, d)
  if c == 2 then return (t * t) / (d * d) end
  if c == 3 then return math.sqrt(t) / math.sqrt(d) end
  return t / d
end
local function rgba(v)
  if v < 0 then v = v + 0x100000000 end
  local r = math.floor(v / 0x1000000) % 256
  local g = math.floor(v / 0x10000) % 256
  local b = math.floor(v / 0x100) % 256
  return r, g, b, v % 256
end
W.rgba = rgba

-- one frame; returns true while the animation still runs
function W.step(p, o)
  if not p or p.done and not (p.mv or p.col or p.sc) then return false end
  -- the running moves (before the commands, as the game's)
  local mv = p.mv
  if mv then
    mv.t = mv.t + 1
    local k = curveK(mv.c, mv.t, mv.d)
    o.x = trunc(k * (mv.tx - mv.fx) + mv.fx)
    o.y = trunc(k * (mv.ty - mv.fy) + mv.fy)
    if mv.t >= mv.d then p.mv = nil end
  end
  local col = p.col
  if col then
    col.t = col.t + 1
    local k = col.t / col.d
    o.r = trunc(k * (col.to[1] - col.from[1]) + col.from[1])
    o.g = trunc(k * (col.to[2] - col.from[2]) + col.from[2])
    o.b = trunc(k * (col.to[3] - col.from[3]) + col.from[3])
    o.a = trunc(k * (col.to[4] - col.from[4]) + col.from[4])
    if col.t >= col.d then p.col = nil end
  end
  local sc = p.sc
  if sc then
    sc.t = sc.t + 1
    local k = sc.t / sc.d
    o.sx = k * (sc.tx - sc.fx) + sc.fx
    o.sy = k * (sc.ty - sc.fy) + sc.fy
    if sc.t >= sc.d then p.sc = nil end
  end
  if p.done then return p.mv ~= nil or p.col ~= nil or p.sc ~= nil end
  -- the commands (at most a few hundred a frame: a loop with no wait stops)
  for _ = 1, 256 do
    if p.wait > 0 then p.wait = p.wait - 1; return true end
    local c = p.cmds[p.pc]
    if not c then p.done = true; return p.mv ~= nil or p.col ~= nil or p.sc ~= nil end
    local fl, op, n, a, b = c[1], c[2], c[3], c[4], c[5]
    local nextPc = p.pc + 1
    if op == 1 then
      p.wait = n
    elseif op == 3 or op == 9 then
      local tx, ty
      if op == 9 then tx, ty = o.hx, o.hy
      elseif math.floor(fl / 0x80) % 2 == 1 then tx, ty = o.x + a, o.y + b
      else tx, ty = a, b end
      local keep = math.floor(fl / 8) % 4
      if keep % 2 == 1 then tx = o.x end
      if keep >= 2 then ty = o.y end
      if n <= 0 then o.x, o.y, p.mv = tx, ty, nil
      else
        local cv = math.floor(fl / 32) % 4
        p.mv = { fx = o.x, fy = o.y, tx = tx, ty = ty, t = 0, d = n, c = (cv == 1 and 2) or (cv == 2 and 3) or 1 }
      end
    elseif op == 7 then
      local r, g, bb, aa = rgba(a)
      if n <= 0 then o.r, o.g, o.b, o.a, p.col = r, g, bb, aa, nil
      else p.col = { from = { o.r, o.g, o.b, o.a }, to = { r, g, bb, aa }, t = 0, d = n } end
    elseif op == 6 then
      if n <= 0 then o.sx, o.sy, p.sc = a / 100, b / 100, nil
      else p.sc = { fx = o.sx, fy = o.sy, tx = a / 100, ty = b / 100, t = 0, d = n } end
    elseif op == 2 then o.flag2 = a ~= 0
    elseif op == 8 then o.sprite = a
    elseif op == 11 then o.flag11 = a ~= 0
    elseif op == 10 then
      if not p.loop then p.loop, p.count = true, n end
      if math.floor(fl / 0x80) % 2 == 0 then p.count = p.count - 1 end
      if p.count < 0 then p.count, p.loop = 0, false
      else nextPc = a + 1 end
    end
    p.pc = nextPc
  end
  return true
end

-- run a player for whole frames from a time accumulator (60 Hz)
function W.advance(p, o, dt)
  p.acc = (p.acc or 0) + dt
  local n = 0
  while p.acc >= 1 / W.FPS and n < 30 do
    p.acc = p.acc - 1 / W.FPS
    W.step(p, o)
    n = n + 1
  end
  return n
end

-- ---- drawing --------------------------------------------------------------------------------
-- o: { win = obj (position offset from the window's home + colour),
--      els = { [element index] = obj }, label = function(el, k) -> text, colour, font,
--      tex = the atlas for run-time pictures, skip = { [element index] = true } }
-- story r71: an element's alpha at creation (0x80104B3C / 0x80104BD4) = its row alpha (+0x01) x its own sprite row's
-- alpha (+0x07) / 255; 18 sprite rows have alpha < 255 (the CONTINUE disc band 158 = 51, the message box marks 189 =
-- 128, menu_010's 192 = 204, ...). false = the old drawing (sprite alpha ignored).
W.SPRITE_ALPHA71 = true
function W:drawWindow(ui, id, o)
  local w = self.doc.windows[id]
  if not w then return false end
  do local okA, A = pcall(require, "src.colosseum.front.WinAnim7"); if okA and A.on then local okW, o2 = pcall(A.wrap, self, ui, id, o); if okW and o2 then o = o2 end end end -- front r7: the window's open / close / sprite animations from the game's window code (front/WinAnim7)
  o = o or {}
  local g = love.graphics
  local wo = o.win
  local wx, wy = w.x + (wo and (wo.x - wo.hx) or 0), w.y + (wo and (wo.y - wo.hy) or 0)
  local wr, wg, wb, wa = 1, 1, 1, 1
  if wo then wr, wg, wb, wa = wo.r / 255, wo.g / 255, wo.b / 255, wo.a / 255 end
  local winTex = o.tex or self:windowTexture(id)
  local k = 0
  for _, el in ipairs(self:elements(id)) do
    local e = el.e
    local eo = o.els and o.els[el.i]
    local ex, ey = e.x, e.y
    local er, eg, eb, ea = 1, 1, 1, e.a / 255
    if eo then
      ex, ey = eo.x, eo.y
      er, eg, eb, ea = eo.r / 255, eo.g / 255, eo.b / 255, ea * eo.a / 255
    end
    do local T = W.TINT; local c = T and T.els[el.i] and T.color; if c then er, eg, eb = er * c[1], eg * c[2], eb * c[3] end; if T and T.hide and T.hide[el.i] then ea = 0 end end -- uifx1: an element callback's colour (the summary's 0x80096C48: the page's colour)
    local s = eo and eo.sprite or e.s
    local tex, sp = self:sprite(s, winTex)
    do local sp0 = W.SPRITE_ALPHA71 and e.s and e.s > 0 and self.doc.sprites[e.s]; if sp0 and sp0.a and sp0.a < 255 then ea = ea * sp0.a / 255 end end -- story r71: 0x80104BD4
    if tex and sp and not (o.skip and o.skip[el.i]) and e.w ~= 0 and e.h ~= 0 then
      local aw = math.abs(e.w)
      local bk10 = require("src.colosseum.front.Vs10").blendBegin(e) -- front r10: the element's blend kind (row byte 0 bits 4-5: 1 multiply, 2 add; 0x80104A94 -> 0x80108C14)
      g.setColor(er * wr, eg * wg, eb * wb, ea * wa)
      local scl = eo and ((eo.sx or 1) ~= 1 or (eo.sy or 1) ~= 1); if scl then local cx, cy = wx + ex + aw / 2, wy + ey + math.abs(e.h) / 2; g.push(); g.translate(cx, cy); g.scale(eo.sx, eo.sy); g.translate(-cx, -cy) end -- front r7: an element's animated scale (op 6) about its centre (0x80108580)
      if e.h < 0 then local ah = -e.h; g.push(); g.translate(wx + ex + (e.w < 0 and aw or 0), wy + ey + ah); g.scale(e.w < 0 and -1 or 1, -1); ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, aw, ah); g.pop() -- front r6: a negative height flips over y .. y + |h| (as a negative width over x .. x + |w|)
      elseif e.w < 0 then
        -- mirrored: drawn right to left over the same rectangle
        g.push(); g.translate(wx + ex + aw, wy + ey); g.scale(-1, 1)
        ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, aw, e.h)
        g.pop()
      else
        ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, wx + ex, wy + ey, e.w, e.h)
      end
      if scl then g.pop() end -- front r7
      if bk10 then require("src.colosseum.front.Vs10").blendEnd(bk10) end -- front r10
      self.stats.sprites = self.stats.sprites + 1
    end
    if math.floor(e.f / 0x80) % 2 == 1 then k = k + 1 end
    if o.label then
      local text, color, font, align = o.label(el, k, wx + ex, wy + ey)
      if text then
        local f = font or 1
        local th = ui:lineHeight(f)
        local c = color or { 1, 1, 1, 1 }
        local cc = { c[1] * wr, c[2] * wg, c[3] * wb, (c[4] or 1) * wa * ea }
        if align == "left" then ui:text(f, text, wx + ex, wy + ey + (e.h - th) / 2, { color = cc })
        else ui:text(f, text, wx + ex, wy + ey + math.floor((e.h - th) / 2) - 2, { color = cc, align = "center", w = math.abs(e.w) }) end
      end
    end
  end
  g.setColor(1, 1, 1, 1)
  self.stats.windows = self.stats.windows + 1
  return true
end

return W
