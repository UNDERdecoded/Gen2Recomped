-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S MENU ART AT RUN TIME (round 9), for field/FieldSkin.
--
-- Reads what UiAssets wrote at import (the user's cache): the menu atlases
-- (each with its pieces: boxes found at import) and the game's bitmap
-- fonts. Nothing is drawn from our own shapes here; FieldSkin lays the
-- pieces out.
--
--   * a 640 x 480 SPACE (the GameCube frame) centred in the field view:
--     begin(L) / finish(); pieces and text are placed in that space
--   * piece(tex, fx, fy): the piece of an atlas holding the point (fx, fy)
--     (fractions of the atlas) - FieldSkin names pieces by where they sit,
--     not by a number; pieceBy(tex, test) for a colour test
--   * draw / slice (nine-slice) / band (a piece cut in rows and repeated)
--   * text(font, s, x, y, opts): the disc's glyphs (UTF-8 in, control codes
--     skipped), one SpriteBatch per string (cached) - one draw call a line
--   * images load on first use and stay (a few MB of RGBA at most: the
--     field uses ~10 atlases); release() frees them
--
-- GameUi.get(field) -> the field's instance, or nil when the cache has no
-- UI index (an older import): the old port-drawn menus stay then.

local G = {}
G.__index = G

G.DISABLE = false -- harnesses: draw the round-8 menus (side-by-side shots)
G.W, G.H = 640, 480
G.BATCH_CAP = 96   -- cached text batches before the cache is cleared
G.SPACE_HALF_CELL = true -- uifx1: spaces advance cell / 2 (start.dol 0x800FCEB4 / 0x800FD3F0), as the game's text
-- uifx1: Colosseum's fonts only (an XD field's text - Xd7Ui's instance, field.xd7ui - keeps its measured layouts)
G.SPACE_HALF_XD = true -- xd52m: XD's text renderer 0x8010A144 also advances a space by (cell >> 1) (Dolphin t50opt: help lines 445 / 430 px = cell / 2 spaces; 426 / 414 with the glyph's)
function G:halfSpace(f)
  if self.field and self.field.xd7ui then return G.SPACE_HALF_XD and f and f.cell and true or false end -- xd52m: XD's own switch
  return G.SPACE_HALF_CELL and f and f.cell and not (self.field and self.field.xd7ui) end

local PATH = "data/generated/colosseum_ui.lua"

function G.get(field)
  if G.DISABLE or not field then return nil end
  if field.gameUi ~= nil then return field.gameUi or nil end
  local ok, doc = pcall(field.cache.loadLua, field.cache, PATH)
  if not ok or type(doc) ~= "table" or type(doc.textures) ~= "table" then field.gameUi = false; return nil end
  local self = setmetatable({ field = field, doc = doc, images = {}, quads = {}, batches = {}, nb = 0,
    fonts = {}, stats = { images = 0, bytes = 0, batches = 0 } }, G)
  for _, f in ipairs(doc.fonts or {}) do if not self.fonts[f.id] then self.fonts[f.id] = f end end
  field.gameUi = self
  return self
end

function G:has(tex) return self.doc.textures[tex] ~= nil end

-- ---- images -------------------------------------------------------------------------
function G:image(file)
  local img = self.images[file]
  if img ~= nil then return img or nil end
  local s = self.field.cache:read(file)
  local TexCodec = require("src.colosseum.TexCodec")
  local data, w, h = nil, nil, nil
  if s then data, w, h = TexCodec.unpackRgba(s, true) end
  if not data then self.images[file] = false; return nil end
  local ok, id = pcall(love.image.newImageData, w, h, "rgba8", data)
  if not ok then self.images[file] = false; return nil end
  img = love.graphics.newImage(id)
  img:setFilter("linear", "linear")
  self.images[file] = img
  self.stats.images = self.stats.images + 1
  self.stats.bytes = self.stats.bytes + w * h * 4
  return img
end

function G:texImage(tex)
  local t = self.doc.textures[tex]
  return t and self:image(t.file), t
end

function G:quad(img, x, y, w, h)
  local key = tostring(img) .. x .. "," .. y .. "," .. w .. "," .. h
  local q = self.quads[key]
  if not q then
    local iw, ih = img:getDimensions()
    q = love.graphics.newQuad(x, y, w, h, iw, ih)
    self.quads[key] = q
  end
  return q
end

function G:release()
  for _, img in pairs(self.images) do if img then img:release() end end
  self.images, self.quads, self.batches, self.nb = {}, {}, {}, 0
end

-- ---- pieces -------------------------------------------------------------------------
-- the piece holding (fx, fy) (fractions of the atlas), or the nearest one
function G:piece(tex, fx, fy)
  local t = self.doc.textures[tex]
  if not t then return nil end
  local px, py = fx * t.w, fy * t.h
  local best, bd
  for _, p in ipairs(t.parts or {}) do
    if px >= p.x and py >= p.y and px < p.x + p.w and py < p.y + p.h then return p end
    local dx = math.max(p.x - px, 0, px - (p.x + p.w))
    local dy = math.max(p.y - py, 0, py - (p.y + p.h))
    local d = dx * dx + dy * dy
    if not bd or d < bd then best, bd = p, d end
  end
  return best
end

-- the first piece (top to bottom) passing test(p) (p.c = its average colour)
function G:pieceBy(tex, test)
  local t = self.doc.textures[tex]
  if not t then return nil end
  for _, p in ipairs(t.parts or {}) do if test(p) then return p end end
  return nil
end

-- ---- the 640 x 480 space ----------------------------------------------------------------
function G:begin(L)
  G.follow7 = nil -- front r7
  local v = L.view
  local s = math.min(v.w / G.W, v.h / G.H)
  local ox, oy = v.x + (v.w - G.W * s) / 2, v.y + (v.h - G.H * s) / 2
  self.s, self.ox, self.oy = s, ox, oy
  love.graphics.push()
  love.graphics.translate(ox, oy)
  love.graphics.scale(s, s)
end

function G:finish()
  G.follow7 = nil -- front r7
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1, 1)
end

-- a rectangle of the 640 x 480 space -> screen (for touch)
function G:toScreen(r)
  local s = self.s or 1
  return { x = (self.ox or 0) + r.x * s, y = (self.oy or 0) + r.y * s, w = r.w * s, h = r.h * s, i = r.i, k = r.k }
end

-- the visible 640 x 480 space's edges in game units (wide screens show more)
function G:spaceOf(L)
  local v = L.view
  local s = math.min(v.w / G.W, v.h / G.H)
  local ox, oy = v.x + (v.w - G.W * s) / 2, v.y + (v.h - G.H * s) / 2
  return (v.x - ox) / s, (v.y - oy) / s, (v.x + v.w - ox) / s, (v.y + v.h - oy) / s
end

-- ---- drawing pieces -----------------------------------------------------------------------
function G:draw(tex, p, x, y, w, h)
  if not p then return false end
  local img = self:texImage(tex)
  if not img then return false end
  love.graphics.draw(img, self:quad(img, p.x, p.y, p.w, p.h), x, y, 0, (w or p.w) / p.w, (h or p.h) / p.h)
  return true
end

-- a sub-rectangle of an atlas (texture pixels)
function G:drawRect(tex, sx, sy, sw, sh, x, y, w, h)
  local img = self:texImage(tex)
  if not img or sw <= 0 or sh <= 0 then return false end
  love.graphics.draw(img, self:quad(img, sx, sy, sw, sh), x, y, 0, (w or sw) / sw, (h or sh) / sh)
  return true
end

-- nine-slice: corners of c (texture pixels, cx / cy) kept, edges and middle stretched
function G:slice(tex, p, x, y, w, h, cx, cy)
  if not p then return false end
  cx = math.min(cx or 12, math.floor(p.w / 2) - 1, math.floor(w / 2))
  cy = math.min(cy or cx, math.floor(p.h / 2) - 1, math.floor(h / 2))
  local mw, mh = p.w - cx * 2, p.h - cy * 2
  local dw, dh = w - cx * 2, h - cy * 2
  local xs = { { p.x, cx, x, cx }, { p.x + cx, mw, x + cx, dw }, { p.x + p.w - cx, cx, x + w - cx, cx } }
  local ys = { { p.y, cy, y, cy }, { p.y + cy, mh, y + cy, dh }, { p.y + p.h - cy, cy, y + h - cy, cy } }
  for _, a in ipairs(ys) do
    for _, b in ipairs(xs) do
      if b[4] > 0 and a[4] > 0 then self:drawRect(tex, b[1], a[1], b[2], a[2], b[3], a[3], b[4], a[4]) end
    end
  end
  return true
end

-- a piece cut into horizontal bands { {sy, sh}, ... } (texture rows), drawn
-- top to bottom with the given repeats { n1, n2, ... }; returns the height
function G:band(tex, p, bands, reps, x, y, scale)
  scale = scale or 1
  local yy = y
  for i, b in ipairs(bands) do
    for _ = 1, reps[i] or 1 do
      self:drawRect(tex, p.x, b[1], p.w, b[2], x, yy, p.w * scale, b[2] * scale)
      yy = yy + b[2] * scale
    end
  end
  return yy - y
end

-- ---- text ---------------------------------------------------------------------------------
-- UTF-8 -> code points; the message control codes (0x01 + a byte, other C0
-- bytes) are skipped
local function codes(s)
  local out = {}
  local i, n = 1, #s
  while i <= n do
    local c = s:byte(i)
    if c == 1 then i = i + 2
    elseif c < 32 then i = i + 1
    elseif c < 0x80 then out[#out + 1] = c; i = i + 1
    elseif c >= 0xF0 then i = i + 4; out[#out + 1] = 0x3F
    elseif c >= 0xE0 then
      local b, d = s:byte(i + 1, i + 2)
      out[#out + 1] = ((c % 16) * 64 + (b or 0) % 64) * 64 + (d or 0) % 64
      i = i + 3
    elseif c >= 0xC0 then
      local b = s:byte(i + 1)
      out[#out + 1] = (c % 32) * 64 + (b or 0) % 64
      i = i + 2
    else i = i + 1 end
  end
  return out
end
G.codes = codes

-- a few code points the port's text uses that the font spells differently
local ALIAS = { [0x2605] = 0x2605, [0x2026] = 0x2026, [0x2019] = 0x27, [0x201C] = 0x22, [0x201D] = 0x22 }

function G:font(id) return self.fonts[id] or self.fonts[0] end

local function glyphOf(f, c)
  local g = f.glyphs[c] or f.glyphs[ALIAS[c] or -1]
  if not g and c >= 0xFF01 and c <= 0xFF5E then g = f.glyphs[c - 0xFEE0] end -- full width -> ASCII
  return g or f.glyphs[0x3F]
end

function G:textWidth(fontId, s)
  local f = self:font(fontId)
  if not f then return 0 end
  local w = 0
  for _, c in ipairs(codes(s or "")) do local g = glyphOf(f, c); w = w + ((c == 32 and self:halfSpace(f)) and math.floor(f.cell / 2) or (g and g[3] or 0)) end -- uifx1: a space = cell / 2
  return w
end

function G:lineHeight(fontId) local f = self:font(fontId); return f and f.cell or 16 end

-- opts: align ("left" / "center" / "right"), w (for the align), scale,
-- color {r,g,b,a}, shadow {r,g,b,a} (drawn 1 unit down-right first), max
-- (draw only the first max characters: typing)
function G:text(fontId, s, x, y, opts)
  local f = self:font(fontId)
  if not f or not s or s == "" then return 0 end
  opts = opts or {}
  do local F = G.follow7; if F then x, y = x + F.dx, y + F.dy; if F.a < 1 then local o2 = {}; for k, v in pairs(opts) do o2[k] = v end; local c = opts.color or { 1, 1, 1, 1 }; o2.color = { c[1], c[2], c[3], (c[4] or 1) * F.a }; local sh = opts.shadow; if sh then o2.shadow = { sh[1], sh[2], sh[3], (sh[4] or 1) * F.a } end; opts = o2 end end end -- front r7: text drawn for an opening / closing window follows its offset and fade (front/WinAnim7)
  local img = self:image(f.file)
  if not img then return 0 end
  local scale = opts.scale or 1
  local key = fontId .. "\0" .. s
  local b = self.batches[key]
  if not b then
    if self.nb >= G.BATCH_CAP then self.batches, self.nb = {}, 0 end
    local list = codes(s)
    b = { batch = love.graphics.newSpriteBatch(img, math.max(1, #list), "static"), w = 0, upTo = {}, n = #list }
    local pen, sprites = 0, 0
    for k = 1, #list do
      local g = glyphOf(f, list[k])
      if g then
        if list[k] ~= 32 then b.batch:add(self:quad(img, g[1], g[2], g[3], g[4]), pen, g[5] or 0); sprites = sprites + 1 end
        pen = pen + ((list[k] == 32 and self:halfSpace(f)) and math.floor(f.cell / 2) or g[3]) -- uifx1: the text renderer (0x800FCEB4) advances a space by the font's cell width / 2, not the glyph's
      end
      b.upTo[k] = sprites
    end
    b.w, b.sprites = pen, sprites
    self.batches[key] = b
    self.nb = self.nb + 1
    self.stats.batches = self.stats.batches + 1
  end
  -- typing: only the first opts.max characters (the batch's draw range)
  local count = b.sprites
  if opts.max then count = opts.max <= 0 and 0 or (b.upTo[math.min(opts.max, b.n)] or 0) end
  if count <= 0 then return 0 end
  if count < b.sprites then b.batch:setDrawRange(1, count) else b.batch:setDrawRange() end
  local w = b.w * scale
  local xx = x
  if opts.align == "center" and opts.w then xx = x + (opts.w - w) / 2
  elseif opts.align == "right" and opts.w then xx = x + opts.w - w end
  local g = love.graphics
  local r0, g0, b0, a0 = g.getColor()
  if opts.shadow then
    g.setColor(opts.shadow)
    g.draw(b.batch, xx + scale, y + scale, 0, scale, scale)
  end
  if opts.color then g.setColor(opts.color) else g.setColor(r0, g0, b0, a0) end
  g.draw(b.batch, xx, y, 0, scale, scale)
  g.setColor(r0, g0, b0, a0)
  return w
end

-- word wrap to width w (game units) -> lines
function G:wrap(fontId, s, w)
  local lines, cur = {}, ""
  for word in (s or ""):gmatch("%S+") do
    local t = cur == "" and word or (cur .. " " .. word)
    if self:textWidth(fontId, t) > w and cur ~= "" then lines[#lines + 1] = cur; cur = word else cur = t end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  return lines
end

-- ---- motion (the menus' animation helpers; timings are the port's, see FORMATS.md) ----------
function G.ease(t) t = math.max(0, math.min(1, t)); return 1 - (1 - t) * (1 - t) end
function G.now() return love.timer.getTime() end
-- a bob of a pixels at hz
function G.bob(a, hz) return math.floor(math.sin(G.now() * math.pi * 2 * (hz or 2)) * (a or 3) + 0.5) end
-- a pulse 0..1 at hz
function G.pulse(hz) return 0.5 + 0.5 * math.sin(G.now() * math.pi * 2 * (hz or 1.5)) end

-- round 10: pieces snapped to the game's sprite rectangles (FieldSprites)
require("src.colosseum.field.FieldSprites").install(G)

return G
