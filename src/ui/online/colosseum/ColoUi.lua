-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- DRAWING THE ONLINE WINDOWS IN COLOSSEUM'S OWN STYLE (online round 1).
--
-- The field's menus draw from the disc's menu art and bitmap fonts
-- (field/GameUi, laid out by field/FieldSkin: the dark window piece, the
-- pointing hand, font 1). The online windows use the same pieces through
-- the same helpers, in the same 640 x 480 space centred in the view, so
-- they sit beside the game's own windows without looking pasted on. When
-- the cache has no menu art (an old import, a test) they fall back to plain
-- rectangles and LÖVE's font.

local U = {}

U.W, U.H = 640, 480
U.FONT = 1
U.WHITE = { 1, 1, 1, 1 }
U.DIM = { 0.62, 0.66, 0.7, 1 }
U.GOLD = { 1, 0.86, 0.35, 1 }
U.GREEN = { 0.45, 1, 0.55, 1 }
U.RED = { 1, 0.45, 0.4, 1 }
U.SHADOW = { 0, 0, 0, 0.6 }

local fallbackFonts = {}
local function lfont(px)
  px = math.max(8, math.floor(px + 0.5))
  local f = fallbackFonts[px]
  if not f then f = love.graphics.newFont(px); fallbackFonts[px] = f end
  return f
end

-- a drawing context for this frame: { ui = GameUi | nil, L, s, ox, oy }
function U.begin(f, L)
  local ctx = { L = L, f = f }
  local okG, GameUi = pcall(require, "src.colosseum.field.GameUi")
  local ui = okG and f and GameUi.get(f) or nil
  if ui and not ui:font(U.FONT) then ui = nil end
  ctx.ui = ui
  local v = L.view
  local s = math.min(v.w / U.W, v.h / U.H)
  ctx.s, ctx.ox, ctx.oy = s, v.x + (v.w - U.W * s) / 2, v.y + (v.h - U.H * s) / 2
  love.graphics.push("all")
  love.graphics.translate(ctx.ox, ctx.oy)
  love.graphics.scale(s, s)
  if ui then ui.s, ui.ox, ui.oy = s, ctx.ox, ctx.oy end
  return ctx
end

function U.finish(ctx)
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1, 1)
end

-- the visible part of the 640 x 480 space (wide screens show more)
function U.space(ctx)
  local v = ctx.L.view
  return (v.x - ctx.ox) / ctx.s, (v.y - ctx.oy) / ctx.s, (v.x + v.w - ctx.ox) / ctx.s, (v.y + v.h - ctx.oy) / ctx.s
end

-- screen point -> 640 x 480 space
function U.toSpace(ctx, x, y) return (x - ctx.ox) / ctx.s, (y - ctx.oy) / ctx.s end
function U.toScreen(ctx, x, y, w, h)
  return { x = ctx.ox + x * ctx.s, y = ctx.oy + y * ctx.s, w = (w or 0) * ctx.s, h = (h or 0) * ctx.s }
end

-- the game's dark window (FieldSkin.window); t = seconds since it opened
function U.window(ctx, x, y, w, h, t, alpha)
  local g = love.graphics
  if ctx.ui then
    local okK, K = pcall(require, "src.colosseum.field.FieldSkin")
    if okK and K.window then
      g.setColor(1, 1, 1, alpha or 1)
      local ok, drawn = pcall(K.window, ctx.ui, x, y, w, h, t)
      g.setColor(1, 1, 1, 1)
      if ok and drawn then return end
    end
  end
  g.setColor(0.05, 0.08, 0.1, 0.88 * (alpha or 1))
  g.rectangle("fill", x, y, w, h, 10, 10)
  g.setColor(0.55, 0.7, 0.8, 0.9 * (alpha or 1))
  g.setLineWidth(2)
  g.rectangle("line", x + 1, y + 1, w - 2, h - 2, 10, 10)
  g.setColor(1, 1, 1, 1)
end

-- the game's pointing hand, finger at (x, y)
function U.hand(ctx, x, y)
  if ctx.ui then
    local okK, K = pcall(require, "src.colosseum.field.FieldSkin")
    if okK and K.hand then
      local ok = pcall(K.hand, ctx.ui, x, y)
      if ok then return end
    end
  end
  local g = love.graphics
  g.setColor(1, 0.86, 0.35, 1)
  g.polygon("fill", x - 14, y - 7, x - 2, y, x - 14, y + 7)
  g.setColor(1, 1, 1, 1)
end

function U.lineHeight(ctx, scale)
  scale = scale or 1
  if ctx.ui then return ctx.ui:lineHeight(U.FONT) * scale end
  return lfont(18 * scale):getHeight()
end

function U.textWidth(ctx, s, scale)
  scale = scale or 1
  if ctx.ui then return ctx.ui:textWidth(U.FONT, s) * scale end
  return lfont(18 * scale):getWidth(s)
end

-- text in the disc's font (UTF-8; the font's missing glyphs show as '?')
function U.text(ctx, s, x, y, color, opts)
  opts = opts or {}
  local scale = opts.scale or 1
  s = tostring(s or "")
  if ctx.ui then
    return ctx.ui:text(U.FONT, s, x, y, { color = color or U.WHITE, shadow = opts.shadow or U.SHADOW,
                                          align = opts.align, w = opts.w, scale = scale })
  end
  local g = love.graphics
  local f = lfont(18 * scale)
  g.setFont(f)
  local xx = x
  if opts.align == "center" and opts.w then xx = x + (opts.w - f:getWidth(s)) / 2
  elseif opts.align == "right" and opts.w then xx = x + opts.w - f:getWidth(s) end
  g.setColor(0, 0, 0, 0.6)
  g.print(s, xx + 1, y + 1)
  g.setColor(color or U.WHITE)
  g.print(s, xx, y)
  g.setColor(1, 1, 1, 1)
  return f:getWidth(s)
end

-- the longest prefix of s (whole UTF-8 characters) that fits w
-- onlmods5: "TOWN - KIND" values (PLAYERS list) shortened by PlaceNames.shorten; nil when nothing fits
function U.placeFit(ctx, s, w, scale)
  local ok, r = pcall(function()
    return require("src.online.PlaceNames").shorten(tostring(s or ""), function(t) return U.textWidth(ctx, t, scale) <= w end)
  end)
  return ok and r or nil
end

function U.fit(ctx, s, w, scale)
  s = tostring(s or "")
  if U.textWidth(ctx, s, scale) <= w then return s end
  local P = require("src.online.world.WorldProtocol")
  local chars = P.utf8chars(s)
  local out = ""
  for _, ch in ipairs(chars) do
    if U.textWidth(ctx, out .. ch .. "..", scale) > w then break end
    out = out .. ch
  end
  return out .. ".."
end

function U.wrap(ctx, s, w, scale)
  local lines, cur = {}, ""
  for word in tostring(s or ""):gmatch("%S+") do
    local t = cur == "" and word or (cur .. " " .. word)
    if U.textWidth(ctx, t, scale) > w and cur ~= "" then lines[#lines + 1] = cur; cur = word else cur = t end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  return lines
end

-- a vertical list window: rows = { { label, value?, disabled? } }, sel;
-- returns the rows' rectangles (640 space) for touch
function U.list(ctx, x, y, w, title, rows, sel, t, opts)
  opts = opts or {}
  local lh = math.max(26, U.lineHeight(ctx) + 8)
  local top = title and (lh + 6) or 8
  local visible = opts.visible or #rows
  local first = 1
  if #rows > visible then
    first = math.max(1, math.min((sel or 1) - math.floor(visible / 2), #rows - visible + 1))
  end
  local n = math.min(visible, #rows)
  local h = top + n * lh + 14
  U.window(ctx, x, y, w, h, t)
  if title then U.text(ctx, title, x + 22, y + 12, U.GOLD) end
  local rects = {}
  for k = 0, n - 1 do
    local i = first + k
    local r = rows[i]
    local ry = y + top + k * lh
    local col = r.disabled and U.DIM or (r.color or U.WHITE)
    local vtxt = r.value and ((r.place and U.placeFit(ctx, r.value, w * 0.38)) or U.fit(ctx, r.value, w * 0.38)) -- r81; onlmods5: a place shortens the place way first ("PHENAC CITY - PC"): the label stops before the value's own left edge (the trade list's "METAGROSS" ran into "SHADOW")
    local lw = r.value and math.min(w * 0.55, (w * 0.97 - 20 - U.textWidth(ctx, vtxt)) - 44 - 8) or (w - 70)
    U.text(ctx, U.fit(ctx, r.label, lw), x + 44, ry + 4, col)
    if r.value then
      U.text(ctx, vtxt, x + w * 0.55, ry + 4, r.valueColor or U.GOLD,
             { align = "right", w = w * 0.42 - 20 })
    end
    if i == sel then U.hand(ctx, x + 40, ry + lh / 2) end
    rects[#rects + 1] = { i = i, x = x, y = ry, w = w, h = lh }
  end
  if first > 1 then U.text(ctx, "^", x + w - 30, y + top - lh * 0.6, U.DIM) end
  if first + n - 1 < #rows then U.text(ctx, "v", x + w - 30, y + h - lh * 0.75, U.DIM) end
  return rects, h
end

return U
