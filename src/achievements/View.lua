-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the drawing the launcher's page and the in-game list share
-- (ach1): one card per achievement, the totals line, the bar.
-- F = { title, body, small } fonts; C = { ink, dim, card, line, accent, gold };
-- s = the interface scale.

local Icons = require("src.achievements.Icons")
local Strings = require("src.core.Strings")

local View = {}

View.DARK = {
  ink = { 0.95, 0.96, 1.00 }, dim = { 0.66, 0.70, 0.80 }, card = { 0.12, 0.14, 0.20 },
  line = { 0.32, 0.37, 0.50 }, accent = { 0.42, 0.68, 1.00 }, gold = { 1.00, 0.80, 0.25 },
}

local function set(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end

-- text cut to a width, never inside a UTF-8 character
function View.fit(font, text, w)
  if font:getWidth(text) <= w then return text end
  local cut = #text
  while cut > 0 do
    cut = cut - 1
    while cut > 0 and (text:byte(cut + 1) or 0) >= 0x80 and (text:byte(cut + 1) or 0) < 0xC0 do cut = cut - 1 end
    local t = text:sub(1, cut) .. "..."
    if font:getWidth(t) <= w then return t end
  end
  return ""
end

function View.date(t)
  if not t or t <= 0 then return "" end
  return os.date("%Y-%m-%d", t)
end

-- newest first among the earned, then the rest in list order
function View.order(rows)
  local out = {}
  for i, r in ipairs(rows) do out[i] = r; r.n = i end
  table.sort(out, function(a, b)
    if (a.u ~= nil) ~= (b.u ~= nil) then return a.u ~= nil end
    if a.u and a.u.t ~= b.u.t then return a.u.t > b.u.t end
    return a.n < b.n
  end)
  return out
end

function View.bar(x, y, w, h, k, C)
  local g = love.graphics
  set(C.line, 0.45); g.rectangle("fill", x, y, w, h, h / 2, h / 2)
  if k > 0 then set(k >= 1 and C.gold or C.accent); g.rectangle("fill", x, y, math.max(h, w * math.min(1, k)), h, h / 2, h / 2) end
end

function View.points(p) return Strings("%d points", p) end

-- the small line under a card's text: earned when, how, or how far along
function View.status(row)
  local u, e = row.u, row.e
  local parts = {}
  if u then
    parts[#parts + 1] = u.earlier and Strings("Earned earlier") or Strings("Earned %s", View.date(u.t))
    if u.casual then parts[#parts + 1] = Strings("Casual") end
  elseif row.skip then parts[#parts + 1] = Strings("Done before the reset") -- achsave1
  elseif row.cur then parts[#parts + 1] = ("%d / %d"):format(row.cur, row.want)
  else parts[#parts + 1] = Strings("Not earned yet") end
  if e.bonus then parts[#parts + 1] = Strings("Bonus") end
  if e.type == "missable" then parts[#parts + 1] = Strings("Can be missed") end
  return table.concat(parts, "  -  ")
end

-- wrapped description lines at a width (cached on the row)
local function lines(row, font, text, w)
  if row._w ~= w or row._f ~= font then
    local _, ls = font:getWrap(text, w)
    row._w, row._f, row._ls = w, font, ls
  end
  return row._ls
end

local function layout(row, w, F, s)
  local hidden = row.e.secret and not row.u
  local pad, ir = 12 * s, 22 * s
  local tx = pad * 2 + ir * 2
  local desc = hidden and Strings("Keep playing to find out.") or Strings(row.e.desc)
  local ls = lines(row, F.body, desc, math.max(40, w - tx - pad))
  local h = pad * 2 + F.title:getHeight() + 3 * s + #ls * F.body:getHeight() + 4 * s + F.small:getHeight()
  return h, hidden, pad, ir, tx, ls
end

function View.rowHeight(row, w, F, s) return (layout(row, w, F, s)) end

function View.row(row, x, y, w, F, C, s, focus)
  local g = love.graphics
  local h, hidden, pad, ir, tx, ls = layout(row, w, F, s)
  local got = row.u ~= nil
  set(C.card, got and 0.96 or 0.72); g.rectangle("fill", x, y, w, h, 10 * s, 10 * s)
  g.setLineWidth(math.max(1, (focus and 2.5 or 1) * s))
  set(focus and C.accent or C.line, focus and 1 or 0.5); g.rectangle("line", x, y, w, h, 10 * s, 10 * s)
  g.setLineWidth(1)
  Icons.draw(hidden and "secret:gray" or row.e.icon, x + pad + ir, y + h / 2, ir, not got)
  local pts = tostring(row.e.points)
  local pw = F.title:getWidth(pts)
  g.setFont(F.title)
  set(got and C.gold or C.dim); g.print(pts, x + w - pad - pw, y + pad)
  set(C.ink, got and 1 or 0.8)
  g.print(View.fit(F.title, hidden and "???" or Strings(row.e.title), w - tx - pad * 2 - pw), x + tx, y + pad)
  local ty = y + pad + F.title:getHeight() + 3 * s
  g.setFont(F.body); set(C.dim, got and 1 or 0.85)
  for _, l in ipairs(ls) do g.print(l, x + tx, ty); ty = ty + F.body:getHeight() end
  ty = ty + 4 * s
  g.setFont(F.small); set(got and C.gold or C.dim, 0.9)
  local st = View.status(row)
  g.print(View.fit(F.small, st, w - tx - pad), x + tx, ty)
  if row.cur and row.want > 1 and not got then
    local bx = x + tx + F.small:getWidth(st) + 10 * s
    local bw = math.min(160 * s, x + w - pad - bx)
    if bw > 30 * s then View.bar(bx, ty + F.small:getHeight() / 2 - 2.5 * s, bw, 5 * s, row.cur / row.want, C) end
  end
  g.setColor(1, 1, 1, 1)
  return h
end

-- "12 of 52   -   95 of 700 points", the bar, BEATEN / MASTERED
function View.totals(sum, x, y, w, F, C, s)
  local g = love.graphics
  local tag = sum.mastered and "MASTERED" or sum.beaten and "BEATEN" or nil
  local right = 0
  if tag then
    local label = Strings(tag)
    right = F.small:getWidth(label) + 18 * s
    set(C.gold, 0.22); g.rectangle("fill", x + w - right, y - 2 * s, right, F.small:getHeight() + 6 * s, 8 * s, 8 * s)
    set(C.gold); g.setFont(F.small); g.print(label, x + w - right + 9 * s, y + s)
  end
  g.setFont(F.body); set(C.ink)
  local text = Strings("%d of %d", sum.got, sum.total) .. "   -   " .. Strings("%d of %d points", sum.points, sum.maxPoints)
  g.print(View.fit(F.body, text, w - right - 8 * s), x, y)
  local by = y + F.body:getHeight() + 6 * s
  View.bar(x, by, w, 7 * s, sum.percent, C)
  g.setColor(1, 1, 1, 1)
  return by + 7 * s - y
end

return View
