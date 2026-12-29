-- The look shared by Adventure Red's own screens (journal, clock, move page): flat colour panels with stepped pixel corners,
-- white lettering with a dark edge on colour, chips for types and buttons.  Drawing only, whole pixels only.
local Font = require("src.render.Font")
local S = {}

S.NAVY, S.INK, S.CARD, S.EDGE = { 0.13, 0.17, 0.30 }, { 0.20, 0.22, 0.30 }, { 0.98, 0.98, 0.95 }, { 0.08, 0.10, 0.19 }
S.GREEN, S.GREY, S.GOLD = { 0.22, 0.65, 0.36 }, { 0.62, 0.65, 0.72 }, { 1.00, 0.85, 0.38 }

S.TYPE = {
  NORMAL = { 0.58, 0.57, 0.47 }, FIRE = { 0.89, 0.42, 0.18 }, WATER = { 0.28, 0.51, 0.88 }, GRASS = { 0.33, 0.66, 0.27 }, ELECTRIC = { 0.84, 0.65, 0.10 },
  ICE = { 0.33, 0.70, 0.74 }, FIGHTING = { 0.73, 0.21, 0.17 }, POISON = { 0.60, 0.26, 0.61 }, GROUND = { 0.74, 0.58, 0.27 }, FLYING = { 0.51, 0.47, 0.84 },
  PSYCHIC = { 0.92, 0.32, 0.50 }, BUG = { 0.55, 0.62, 0.12 }, ROCK = { 0.62, 0.53, 0.22 }, GHOST = { 0.42, 0.33, 0.57 }, DRAGON = { 0.40, 0.21, 0.92 },
  DARK = { 0.40, 0.32, 0.27 }, STEEL = { 0.48, 0.49, 0.62 }, FAIRY = { 0.86, 0.46, 0.63 },
}
S.CATEGORY = { physical = { 0.78, 0.30, 0.18 }, special = { 0.27, 0.38, 0.72 }, status = { 0.45, 0.47, 0.52 } }

function S.typeColour(name)
  local k = tostring(name or ""):upper()
  return S.TYPE[k] or (k:find("PSYCHIC", 1, true) and S.TYPE.PSYCHIC) or S.TYPE.NORMAL
end

local function shade(c, k) return { c[1] * k, c[2] * k, c[3] * k } end
S.shade = shade

function S.rect(c, x, y, w, h, a)
  love.graphics.setColor(c[1], c[2], c[3], a or 1)
  love.graphics.rectangle("fill", x, y, w, h)
end

--- A filled panel whose corners step in by `r` pixels.
function S.panel(c, x, y, w, h, r, a)
  r = r or 2
  S.rect(c, x, y + r, w, h - 2 * r, a)
  for i = 0, r - 1 do
    local inset = r == 1 and 1 or (r - i)
    S.rect(c, x + inset, y + i, w - 2 * inset, 1, a)
    S.rect(c, x + inset, y + h - 1 - i, w - 2 * inset, 1, a)
  end
end

--- The same with a one-pixel edge and a lighter line under its top.
function S.card(fill, edge, x, y, w, h, r)
  S.panel(edge, x, y, w, h, r)
  S.panel(fill, x + 1, y + 1, w - 2, h - 2, math.max(1, (r or 2) - 1))
end

--- Text in any colour; `edge` = the lettering's own shadow.
function S.text(text, x, y, ink, edge)
  love.graphics.setColor(1, 1, 1, 1)
  local two = Font.beginTwoTone({ ink[1], ink[2], ink[3], 1 }, { edge[1], edge[2], edge[3], 1 })
  if not two then love.graphics.setColor(ink[1], ink[2], ink[3], 1) end
  Font.draw(text, x, y)
  if two then Font.endTwoTone() end
end
S.WHITE = { 1, 1, 1 }
function S.dark(text, x, y) return S.text(text, x, y, S.INK, { 0.80, 0.81, 0.82 }) end
function S.light(text, x, y, on) return S.text(text, x, y, S.WHITE, shade(on, 0.6)) end

--- Run `f` with the small face when the cartridge has one.
function S.small(f)
  local pushed = Font.pushFace("small")
  f()
  if pushed then Font.popFace() end
end

--- A coloured chip with small white lettering, `w` wide (or as wide as its word).  Answers its width.
function S.chip(text, c, x, y, w)
  S.small(function()
    local tw = Font.width(text)
    w = w or tw + 8
    S.panel(shade(c, 0.65), x, y, w, 13, 2)
    S.panel(c, x + 1, y + 1, w - 2, 11, 1)
    S.light(text, x + math.floor((w - tw) / 2), y, c)
  end)
  return w
end

--- "[R] Great Ball": a button and what it does, on a dark strip.
function S.button(key, text, x, y)
  S.small(function()
    local kw, tw = Font.width(key) + 6, Font.width(text)
    S.panel(S.EDGE, x, y, kw + tw + 10, 15, 2, 0.85)
    S.panel(S.WHITE, x + 2, y + 2, kw, 11, 1)
    S.dark(key, x + 5, y + 1)
    S.light(text, x + kw + 5, y + 1, S.NAVY)
  end)
end

--- A bar from 0 to 1.
function S.bar(c, x, y, w, h, part)
  S.panel(S.EDGE, x, y, w, h, 1)
  local full = math.floor((w - 2) * math.max(0, math.min(1, part)) + 0.5)
  if full > 0 then S.rect(c, x + 1, y + 1, full, h - 2); S.rect(S.WHITE, x + 1, y + 1, full, 1, 0.35) end
end

--- A small picture from rows of characters: '#' ink, '+' the second colour.
function S.icon(rows, x, y, ink, second)
  for r, row in ipairs(rows) do for c = 1, #row do
    local k = row:sub(c, c)
    if k ~= "." and k ~= " " then S.rect(k == "+" and (second or ink) or ink, x + c - 1, y + r - 1, 1, 1) end
  end end
end
S.TICK = { ".......##", "......###", "##...###.", "###.###..", ".#####...", "..###....", "...#....." }
S.PLAY = { "##.......", "####.....", "######...", "########.", "######...", "####.....", "##......." }
S.DOT = { "...###...", "..#...#..", ".#.....#.", ".#.....#.", ".#.....#.", "..#...#..", "...###..." }
S.INFO = { "....#....", ".........", "...##....", "....#....", "....#....", "....#....", "...###..." }
S.LOCK = { "...###...", "..#...#..", "..#...#..", ".#######.", ".#######.", ".#######.", ".#######." }
S.MOON = { "..###....", ".###.....", "###......", "###......", "###...#..", ".######..", "..####..." }
S.SUN = { "....#....", ".#.....#.", "...###...", "..#####..", "#.#####.#", "..#####..", "...###...", ".#.....#.", "....#...." }
S.DUSK = { "....#....", ".#.....#.", "...###...", "..#####..", "#.#####.#", ".........", "#########", ".........", "..#####.." }

return S
