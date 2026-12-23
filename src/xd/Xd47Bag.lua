-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 47 (XD-MENUS, -- xd47m): TOSS's QUANTITY PROMPT (Dolphin kit xd/menus47 mov/t47 -> frames/t47:
-- from m1, ITEMS, RARE CANDY, TOSS: f781 .. 1201). The item window closes, the bag stays with the help line
-- "Toss how many?" (pocket_menu 15018) and start.dol's three-digit box WINDOW 0x2F (x 502 .. 618, y 277 .. 338: the
-- grey capsule parts 216 / 215 / 214 with the "x", the bar 225, three digit cells, part 99 = the up / down arrows
-- over / under the chosen cell, the digits in the text slots 241 / 242 / 243 at x 527 / 553 / 579 y 300 w 13). Starts
-- at 001 on the ones digit (Dolphin f781 "x 001"); up / down change the chosen digit (Xd30Mart's dial: 9 -> carry,
-- above the count -> the count, below 1 -> 1), left / right pick the digit; A tosses that many, B goes back to the bag
-- (Dolphin f1201 -> f1261). RECONSTRUCTED: the game's "Threw away" confirmation after A (not filmed), the arrow
-- part's frames (the cell's arrows shown only on the chosen digit, as the mart's box).

local M = {}
M.ON = true
M.WIN = 0x2F
M.TEXT_ASK = 15018
M.DIGIT_EL = { 241, 242, 243 }
M.ARROW_EL = { 238, 239, 240 }
M.FONT = 0
M.stats = { opens = 0, tossed = 0 }

-- (pure) the dial: digit k (1 = hundreds .. 3 = ones) of n moved by d (+1 / -1), held to 1 .. most
function M.dial(n, k, d, most)
  most = math.max(1, math.min(999, most or 1))
  local p = 10 ^ (3 - k)
  local v = n + d * p
  if v > most then v = (n == most) and 1 or most end
  if v < 1 then v = (n == 1) and most or 1 end
  return math.floor(v)
end

-- (pure) the three digits of n
function M.digits(n)
  n = math.max(0, math.min(999, math.floor(n or 0)))
  return { math.floor(n / 100) % 10, math.floor(n / 10) % 10, n % 10 }
end

-- the item window's TOSS: open the prompt on the item window's ui u
function M.open(bag, u)
  local sh = bag.shop and bag:shop()
  local most = sh and sh.st and sh.st.bag and sh.st.bag[u.item] or 1
  u.qty47 = { n = 1, cur = 3, most = math.max(1, most) }
  M.stats.opens = M.stats.opens + 1
  return true
end

-- keys while the prompt is up; true = used
function M.key(bag, u, key)
  local q = u.qty47
  if not q then return false end
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  if key == "up" or key == "w" then q.n = M.dial(q.n, q.cur, 1, q.most) return true end
  if key == "down" or key == "s" then q.n = M.dial(q.n, q.cur, -1, q.most) return true end
  if key == "left" or key == "a" then q.cur = math.max(1, q.cur - 1) return true end
  if key == "right" or key == "d" then q.cur = math.min(3, q.cur + 1) return true end
  if B then u.qty47 = nil; bag.ui = u.back return true end
  if A then
    local sh = bag:shop()
    if sh then sh:add(u.item, -q.n); M.stats.tossed = M.stats.tossed + q.n end
    u.qty47 = nil
    bag.ui = u.back
    return true
  end
  return true
end

-- touch on the prompt: the box's upper third = up, lower third = down, the middle = A, outside = B
function M.touch(bag, u, x, y)
  local r = u.rects47
  if not r then return M.key(bag, u, "escape") end
  if x < r.x or x > r.x + r.w or y < r.y or y > r.y + r.h then return M.key(bag, u, "escape") end
  local t = (y - r.y) / r.h
  if t < 1 / 3 then return M.key(bag, u, "up") elseif t > 2 / 3 then return M.key(bag, u, "down") end
  return M.key(bag, u, "return")
end

-- the bag with "Toss how many?" and window 0x2F over it; true = drawn
function M.draw(ui, bag, L)
  local u = bag.ui
  local q = u and u.qty47
  if not (M.ON and q) then return false end
  local f = ui.f
  local back = u.back
  back.help46 = require("src.xd.Xd11Bag").text(f, M.TEXT_ASK, "Toss how many?")
  bag.ui = back
  local ok = pcall(require("src.xd.Xd11Bag").draw, ui, bag, L)
  bag.ui = u
  back.help46 = nil
  if not ok then return false end
  local W = require("src.xd.Xd21Win")
  local d = W.doc(f and f.cache)
  if not (d and W.window(d, M.WIN)) then return true end
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  u.qtyw47 = u.qtyw47 or W.open(d, M.WIN) or false
  local inst = u.qtyw47 or nil
  if not inst then return true end
  W.clock(inst, love.timer.getTime())
  local dg = M.digits(q.n)
  W.draw(f, inst, ox, oy, s, {
    show = function(el)
      for k, aid in ipairs(M.ARROW_EL) do if el.i == aid then return k == q.cur end end
      return true
    end,
    other = function(el, x, y, w, h, a)
      for k, did in ipairs(M.DIGIT_EL) do
        if el.i == did then
          local t = tostring(dg[k])
          ui.g:text(M.FONT, t, ox + (x + (math.abs(w) - ui.g:textWidth(M.FONT, t) * 0.8) / 2) * s, oy + (y - 3) * s, { scale = 0.8 * s, color = { 1, 1, 1, a } })
        end
      end
    end })
  u.rects47 = { x = ox + 502 * s, y = oy + 277 * s, w = 116 * s, h = 61 * s }
  return true
end

return M
