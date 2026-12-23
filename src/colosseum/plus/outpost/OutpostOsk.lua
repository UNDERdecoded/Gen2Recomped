-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 5 (COLOSSEUM_PLUS.md 43.38; build4's leftover "on-screen keyboard naming for pad / touch"): THE
-- ON-SCREEN KEYBOARD - a blueprint's NAME in the editor and the HUB tab's SEARCH without a keyboard. -- build5
--   * a window in the game's own art (outpost/OutpostSkin): the text with its cursor, then five rows of big keys (A-Z, 0-9,
--     SPACE, -, DEL, OK) - 44 u keys on a phone;
--   * PAD: d-pad / stick moves the hand, A types the key, X deletes, Y a space, START (or OK) accepts, B cancels;
--     TOUCH / MOUSE: tap a key; KEYBOARD still types straight in (ENTER accepts, ESC cancels).

local M = {}
M.k = nil
M.stats = { opened = 0, typed = 0, accepted = 0, cancelled = 0 }
M.ROWS = { "ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZ-_ ", "0123456789", { "SPACE", "DEL", "CANCEL", "OK" } }
local floor, max, min = math.floor, math.max, math.min

function M.active() return M.k ~= nil end
-- title, text, max length, cb(text | nil when cancelled)
function M.open(title, text, maxLen, cb)
  M.k = { title = tostring(title or "NAME"), text = tostring(text or ""):upper(), max = maxLen or 32, cb = cb, r = 1, c = 1, t0 = love and love.timer and love.timer.getTime() or 0 }
  M.stats.opened = M.stats.opened + 1
  return true
end
local function finish(ok)
  local k = M.k
  M.k = nil
  if not k then return end
  if ok then M.stats.accepted = M.stats.accepted + 1 else M.stats.cancelled = M.stats.cancelled + 1 end
  if k.cb then pcall(k.cb, ok and k.text or nil) end
end
M.finish = finish

local function keyAt(r, c)
  local row = M.ROWS[r]
  if type(row) == "table" then return row[c] end
  local ch = row:sub(c, c)
  return ch ~= "" and ch or nil
end
local function rowLen(r) local row = M.ROWS[r]; return type(row) == "table" and #row or #row end
M.keyAt = keyAt

-- type one key label
function M.press(label)
  local k = M.k
  if not (k and label) then return false end
  if label == "OK" then finish(true)
  elseif label == "CANCEL" then finish(false)
  elseif label == "DEL" then k.text = k.text:sub(1, -2)
  elseif label == "SPACE" then if #k.text < k.max then k.text = k.text .. " " end
  elseif #k.text < k.max then k.text = k.text .. label end
  M.stats.typed = M.stats.typed + 1
  return true
end

local function sound(f, id) pcall(function() require("src.colosseum.plus.outpost.OutpostSkin").sound(f, id) end) end
local function move(dr, dc)
  local k = M.k
  k.r = (k.r - 1 + dr) % #M.ROWS + 1
  k.c = max(1, min(rowLen(k.r), k.c + dc))
  if dc ~= 0 then k.c = (k.c - 1) % rowLen(k.r) + 1 end
end

function M.pad(f, b)
  if not M.k then return false end
  if b == "dpup" then move(-1, 0) elseif b == "dpdown" then move(1, 0) elseif b == "dpleft" then move(0, -1) elseif b == "dpright" then move(0, 1)
  elseif b == "a" then M.press(keyAt(M.k.r, M.k.c)); sound(f, "decide")
  elseif b == "x" then M.press("DEL") elseif b == "y" then M.press("SPACE")
  elseif b == "start" then finish(true) elseif b == "b" then finish(false); sound(f, "cancel") end
  return true
end
local LET = "abcdefghijklmnopqrstuvwxyz0123456789"
function M.key(f, key)
  if not M.k then return false end
  if key == "return" or key == "kpenter" then finish(true)
  elseif key == "escape" then finish(false)
  elseif key == "backspace" then M.press("DEL")
  elseif key == "space" then M.press("SPACE")
  elseif key == "-" then M.press("-")
  elseif key == "up" then move(-1, 0) elseif key == "down" then move(1, 0) elseif key == "left" then move(0, -1) elseif key == "right" then move(0, 1)
  elseif #key == 1 and LET:find(key, 1, true) then M.press(key:upper()) end
  return true
end
function M.touch(f, x, y)
  local k = M.k
  if not k then return false end
  for _, h in ipairs(k.hits or {}) do
    if x >= h[1] and y >= h[2] and x <= h[1] + h[3] and y <= h[2] + h[4] then k.r, k.c = h.r, h.c; M.press(h.label); sound(f, "decide"); return true end
  end
  return true -- (a tap outside the keys stays with the keyboard)
end

function M.draw(f, L, sc)
  local k = M.k
  if not k then return end
  local G = love.graphics
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local phone = L.view.h < 480
  local kw = floor((phone and 44 or 38) * sc)
  local gap = floor(4 * sc)
  local W = min(L.view.w - 20, kw * 10 + gap * 9 + 40 * sc)
  kw = floor((W - 40 * sc - gap * 9) / 10)
  local kh = floor(kw * (phone and 0.82 or 0.9))
  local H = floor(70 * sc) + #M.ROWS * (kh + gap) + 14 * sc
  local x0, y0 = L.view.x + (L.view.w - W) / 2, L.view.y + max(4, (L.view.h - H) / 2)
  G.push("all")
  G.setColor(0, 0, 0, 0.45); G.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  G.setColor(1, 1, 1, 1)
  Sk.window(f, x0, y0, W, H, love.timer.getTime() - (k.t0 or 0))
  Sk.text(f, k.title, x0, y0 + 8 * sc, { scale = sc * 0.8, align = "center", w = W, color = Sk.COL.gold })
  local blink = (love.timer.getTime() * 2) % 2 < 1 and "_" or " "
  Sk.button(f, x0 + 20 * sc, y0 + 30 * sc, W - 40 * sc, floor(32 * sc), k.text .. blink, sc * 0.95, true)
  k.hits = {}
  local y = y0 + floor(70 * sc)
  for r = 1, #M.ROWS do
    local n = rowLen(r)
    local w = (type(M.ROWS[r]) == "table") and floor((W - 40 * sc - gap * (n - 1)) / n) or kw
    local x = x0 + 20 * sc
    for c = 1, n do
      local lab = keyAt(r, c)
      local shown = lab == " " and "SP" or lab
      local on = (k.r == r and k.c == c)
      Sk.button(f, x, y, w, kh, shown, sc * 0.85, on)
      k.hits[#k.hits + 1] = { x, y, w, kh, label = lab, r = r, c = c }
      if on then Sk.hand(f, x - 2, y + kh / 2, sc * 0.8) end
      x = x + w + gap
    end
    y = y + kh + gap
  end
  G.pop()
end

return M
