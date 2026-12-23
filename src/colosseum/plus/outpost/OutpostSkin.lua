-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 3 (user 2026-12-22: "make the ui look better and fit the game better"): the BUILD panels in
-- THE GAME'S OWN UI ART. Windows, title bars, the pointing hand, the selection outline and the text are drawn with the
-- disc's menu atlases and fonts by reference at run time (field/GameUi + field/FieldSkin, as the field menus, the bag and
-- the + journal draw them); the menu sounds are the front end's (CURSOR / DECIDE / CANCEL / OPEN / CLOSE). Without the
-- art (an old cache, the pure tests) everything falls back to a plain look in the same colours. Screen coordinates
-- throughout (the BUILD menus lay themselves out for any window, phones and their safe area included).

local M = {}
M.SND = { cursor = 0x23, decide = 0x24, cancel = 0x25, open = 0x27, close = 0x28, refuse = 0x47 }
M.COL = { text = { 1, 1, 1, 1 }, dim = { 0.66, 0.74, 0.72, 1 }, gold = { 1, 0.86, 0.35, 1 }, green = { 0.45, 1, 0.45, 1 }, red = { 1, 0.42, 0.36, 1 },
  shadow = { 0, 0, 0, 0.55 }, panel = { 0.07, 0.12, 0.14, 0.92 }, edge = { 0.55, 0.78, 0.86, 1 }, sel = { 0.35, 0.75, 1, 0.35 } }
M.stats = { art = 0, plain = 0 }
local floor, max, min = math.floor, math.max, math.min

function M.ui(f)
  if not f then return nil end
  local ok, GU = pcall(require, "src.colosseum.field.GameUi")
  if not ok then return nil end
  local okG, ui = pcall(GU.get, f)
  if okG and ui and ui.fonts and next(ui.fonts) then return ui end
  return nil
end
local function skin() local ok, K = pcall(require, "src.colosseum.field.FieldSkin"); return ok and K or nil end

function M.sound(f, kind) pcall(function() require("src.colosseum.ColosseumAudio").play(M.SND[kind] or kind, f and f.cache) end) end

-- the usable part of the view (the device's safe area inside the field's view), with a margin
function M.safe(L, pad)
  local v = L.view
  local x0, y0, x1, y1 = v.x, v.y, v.x + v.w, v.y + v.h
  local ok, sx, sy, sw, sh = pcall(function() return love.window.getSafeArea() end)
  if ok and sx and sw and sw > 0 then x0, y0, x1, y1 = max(x0, sx), max(y0, sy), min(x1, sx + sw), min(y1, sy + sh) end
  pad = pad or 8
  return x0 + pad, y0 + pad, (x1 - x0) - pad * 2, (y1 - y0) - pad * 2
end

-- a WINDOW (the game's dark box, growing in over its first 0.12 s: t = seconds since it opened)
function M.window(f, x, y, w, h, t)
  local ui, K = M.ui(f), skin()
  if ui and K then
    local ok, drawn = pcall(K.window, ui, x, y, w, h, t)
    if ok and drawn then M.stats.art = M.stats.art + 1; return true end
  end
  M.stats.plain = M.stats.plain + 1
  local g = love.graphics
  g.setColor(M.COL.panel); g.rectangle("fill", x, y, w, h, 8, 8)
  g.setColor(M.COL.edge); g.setLineWidth(2); g.rectangle("line", x + 1, y + 1, w - 2, h - 2, 8, 8)
  g.setColor(1, 1, 1, 1)
  return false
end
-- a striped TITLE BAR with its title
function M.header(f, x, y, w, h, title, sc)
  local ui, K = M.ui(f), skin()
  local drew = false
  if ui and K then local ok, d = pcall(K.put, ui, "HEADER", x, y, w, h, 10); drew = ok and d end
  if not drew then local g = love.graphics; g.setColor(0.16, 0.36, 0.44, 0.95); g.rectangle("fill", x, y, w, h, 6, 6); g.setColor(1, 1, 1, 1) end
  M.text(f, title, x + (drew and 40 or 12) * (sc or 1), y + (h - M.lineH(f, sc)) / 2, { color = M.COL.text, scale = sc, shadow = true }) -- (clear of the art's left swoosh)
end
-- a small panel (the bag's green / blue panels) for a card
function M.card(f, x, y, w, h, selected, dim)
  local ui, K = M.ui(f), skin()
  local g = love.graphics
  local drew = false
  if ui and K then
    if dim then g.setColor(0.55, 0.55, 0.55, 1) end
    local ok, d = pcall(K.put, ui, "BOX", x, y, w, h, 12)
    drew = ok and d
    g.setColor(1, 1, 1, 1)
  end
  if not drew then
    g.setColor(dim and 0.12 or 0.1, dim and 0.12 or 0.18, dim and 0.12 or 0.22, 0.95); g.rectangle("fill", x, y, w, h, 6, 6)
    g.setColor(0.4, 0.6, 0.68, 1); g.setLineWidth(1); g.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1, 6, 6)
  end
  if selected then M.outline(f, x - 2, y - 2, w + 4, h + 4) end
  g.setColor(1, 1, 1, 1)
end
-- the pulsing selection outline (the game's red / blue frame)
function M.outline(f, x, y, w, h, red)
  local ui, K = M.ui(f), skin()
  local g = love.graphics
  local pulse = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(love.timer.getTime() * math.pi * 2 * 1.6))
  local drew = false
  if ui and K then g.setColor(1, 1, 1, pulse); local ok, d = pcall(K.put, ui, red and "SEL_RED" or "SEL_BLUE", x, y, w, h, 10); drew = ok and d end
  if not drew then g.setColor(0.45, 0.85, 1, pulse); g.setLineWidth(3); g.rectangle("line", x, y, w, h, 6, 6) end
  g.setColor(1, 1, 1, 1)
end
-- the pointing HAND (bobbing), its finger at (x, y)
function M.hand(f, x, y, sc)
  local ui, K = M.ui(f), skin()
  if ui and K then local ok = pcall(K.hand, ui, x, y, 0.55 * (sc or 1)); if ok then return end end
  local g = love.graphics
  local b = math.sin(love.timer.getTime() * math.pi * 2 * 2.2) * 3
  g.setColor(1, 0.9, 0.4, 1); g.polygon("fill", x - 14 + b, y - 6, x - 2 + b, y, x - 14 + b, y + 6); g.setColor(1, 1, 1, 1)
end

-- TEXT in the game's menu font (scaled), else LOVE's
M.F = 1
local fontCache = {}
local function plainFont(px) px = floor(px); if not fontCache[px] then local ok, ft = pcall(love.graphics.newFont, px); fontCache[px] = ok and ft or love.graphics.getFont() end; return fontCache[px] end
function M.lineH(f, sc)
  local ui = M.ui(f)
  if ui then return ui:lineHeight(M.F) * (sc or 1) * M.k(f) end
  return plainFont(15 * (sc or 1)):getHeight()
end
-- the game's font cells are ~20 px; k keeps them about the size the BUILD menus were laid out for
function M.k(f) return 0.78 end
function M.width(f, s, sc)
  local ui = M.ui(f)
  if ui then return ui:textWidth(M.F, s) * (sc or 1) * M.k(f) end
  return plainFont(15 * (sc or 1)):getWidth(s)
end
-- opts: color, scale, align ("left" / "center" / "right" with w), shadow (true), max width (cut with "..")
function M.text(f, s, x, y, opts)
  opts = opts or {}
  s = tostring(s or "")
  local sc = opts.scale or 1
  if opts.fit and opts.w then while #s > 3 and M.width(f, s, sc) > opts.w do s = s:sub(1, -4) .. ".." end end
  local ui = M.ui(f)
  local c = opts.color or M.COL.text
  if ui then
    local k = sc * M.k(f)
    local ok = pcall(ui.text, ui, M.F, s, x, y, { color = c, scale = k, align = opts.align, w = opts.w, shadow = opts.shadow ~= false and M.COL.shadow or nil })
    if ok then return end
  end
  local g = love.graphics
  g.setFont(plainFont(15 * sc))
  if opts.shadow ~= false then g.setColor(0, 0, 0, 0.55 * (c[4] or 1)); g.printf(s, x + 1, y + 1, opts.w or 2000, opts.align or "left") end
  g.setColor(c[1], c[2], c[3], c[4] or 1)
  g.printf(s, x, y, opts.w or 2000, opts.align or "left")
  g.setColor(1, 1, 1, 1)
end
function M.wrap(f, s, w, sc)
  local out, line = {}, ""
  for word in tostring(s or ""):gmatch("%S+") do
    local t = line == "" and word or (line .. " " .. word)
    if M.width(f, t, sc) > w and line ~= "" then out[#out + 1] = line; line = word else line = t end
  end
  if line ~= "" then out[#out + 1] = line end
  return out
end

-- a BUTTON in the game's look -> its rect
function M.button(f, x, y, w, h, label, sc, on, dim)
  M.card(f, x, y, w, h, false, dim)
  if on then local g = love.graphics; g.setColor(M.COL.sel); g.rectangle("fill", x + 3, y + 3, w - 6, h - 6, 4, 4); g.setColor(1, 1, 1, 1) end
  M.text(f, label, x, y + (h - M.lineH(f, sc)) / 2, { scale = sc, align = "center", w = w, color = dim and M.COL.dim or M.COL.text, fit = true })
  return { x, y, w, h }
end

-- an easing slide-in offset (u px) for a panel opened t seconds ago
function M.slide(t, u) local k = math.min(1, (t or 1) / 0.18); k = 1 - (1 - k) * (1 - k); return (1 - k) * (u or 40), k end

return M
