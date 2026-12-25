-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PAD'S ON-SCREEN KEYBOARD (online round 7) for the Colosseum online
-- windows that take text (the chat line, a world / trade / battle code):
-- a grid of keys walked with the d-pad / stick, A types the key under the
-- hand, B deletes (or closes when the line is empty), X deletes, Y a space,
-- L / R switch the page (CAPITALS / small / signs), START = OK. The keyboard
-- keeps working too (typed letters go to the line as before); a tap on a key
-- types it. Pure state + a draw through ColoUi; no game data.

local K = {}
K.__index = K

K.COLS = 10
K.PAGES = {
  chat = {
    { name = "ABC", keys = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?" },
    { name = "abc", keys = "abcdefghijklmnopqrstuvwxyz0123456789.,!?" },
    { name = "#+-", keys = "'\"-:;/()&@#+=*%~<>_$^[]{}|\\0123456789.,!?" },
  },
  -- a code: what InviteCode / the hub's short codes are made of (and a dash)
  code = {
    { name = "ABC", keys = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-+" }, -- priv3: "+" = <world code>+<guest code>
  },
}
-- the last row: actions, each one cell wide or more
K.ACTIONS = { { id = "space", label = "SPACE", w = 3 }, { id = "del", label = "DEL", w = 2 },
              { id = "paste", label = "PASTE", w = 2 }, { id = "ok", label = "OK", w = 3 } }

-- kind = "chat" | "code"; max = the line's length cap (characters)
function K.new(kind, max)
  return setmetatable({ kind = kind or "chat", page = 1, row = 1, col = 1, max = max or 60 }, K)
end

function K:pages() return K.PAGES[self.kind] or K.PAGES.chat end

-- the grid of the current page: rows of cells { ch } / { act }
function K:grid()
  local keys = self:pages()[self.page].keys
  local rows, cur = {}, {}
  for i = 1, #keys do
    cur[#cur + 1] = { ch = keys:sub(i, i) }
    if #cur == K.COLS then rows[#rows + 1] = cur; cur = {} end
  end
  if #cur > 0 then rows[#rows + 1] = cur end
  local last = {}
  for _, a in ipairs(K.ACTIONS) do
    if not (a.id == "space" and self.kind == "code") then
      for _ = 1, a.w do last[#last + 1] = { act = a.id, label = a.label, w = a.w } end
    end
  end
  rows[#rows + 1] = last
  return rows
end

function K:cell()
  local g = self:grid()
  self.row = math.max(1, math.min(#g, self.row))
  self.col = math.max(1, math.min(#g[self.row], self.col))
  return g[self.row][self.col], g
end

-- moves the hand; an action key several cells wide is one stop
function K:move(dr, dc)
  local _, g = self:cell()
  if dr ~= 0 then
    self.row = ((self.row - 1 + dr) % #g) + 1
    self.col = math.min(self.col, #g[self.row])
  end
  if dc ~= 0 then
    local row = g[self.row]
    -- the stops: each key's first cell (a wide action key is one stop)
    local stops, at = {}, 1
    for c = 1, #row do
      if not (c > 1 and row[c].act and row[c - 1].act == row[c].act) then stops[#stops + 1] = c end
      if stops[#stops] <= self.col then at = #stops end
    end
    self.col = stops[((at - 1 + dc) % #stops) + 1]
  end
end

-- the line after typing ch (UTF-8 safe count against max)
local function count(s) local n = 0; for _ in tostring(s):gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end return n end
K.count = count
local function dropLast(s)
  local chars = {}
  for c in tostring(s):gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = c end
  chars[#chars] = nil
  return table.concat(chars)
end
K.dropLast = dropLast

-- a pad / keyboard button on the keyboard: returns the new line and what happened
-- ("ok" | "close" | "typed" | "moved" | nil). paste = fn() -> text or nil
function K:button(b, buf, paste)
  buf = buf or ""
  if b == "up" then self:move(-1, 0) return buf, "moved"
  elseif b == "down" then self:move(1, 0) return buf, "moved"
  elseif b == "left" then self:move(0, -1) return buf, "moved"
  elseif b == "right" then self:move(0, 1) return buf, "moved"
  elseif b == "l" or b == "r" then
    local n = #self:pages()
    self.page = ((self.page - 1 + (b == "l" and -1 or 1)) % n) + 1
    self:cell()
    return buf, "moved"
  elseif b == "x" then return dropLast(buf), "typed"
  elseif b == "y" then
    if self.kind ~= "code" and count(buf) < self.max then return buf .. " ", "typed" end
    return buf, nil
  elseif b == "start" then return buf, "ok"
  elseif b == "b" then
    if buf ~= "" then return dropLast(buf), "typed" end
    return buf, "close"
  elseif b == "a" then
    local c = self:cell()
    if not c then return buf, nil end
    if c.ch then
      if count(buf) < self.max then return buf .. c.ch, "typed" end
      return buf, nil
    elseif c.act == "space" then return self:button("y", buf, paste)
    elseif c.act == "del" then return dropLast(buf), "typed"
    elseif c.act == "paste" then
      local p = paste and paste() or ""
      p = tostring(p):gsub("[%c]", " ")
      local out = buf
      for ch in p:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if count(out) >= self.max then break end
        out = out .. ch
      end
      return out, "typed"
    elseif c.act == "ok" then return buf, "ok" end
  end
  return buf, nil
end

-- the keyboard's height in the 640 x 480 space
function K:height(ctx)
  local U = require("src.ui.online.colosseum.ColoUi")
  local _, g = self:cell()
  return 34 + #g * (U.lineHeight(ctx, 0.85) + 10) + 22
end

-- draws the keyboard at (x, y) w wide; remembers the cells' rectangles for taps
function K:draw(ctx, x, y, w, t)
  local U = require("src.ui.online.colosseum.ColoUi")
  local g = love.graphics
  local cur, grid = self:cell()
  local lh = U.lineHeight(ctx, 0.85) + 10
  local h = self:height(ctx)
  U.window(ctx, x, y, w, h, t, 0.95)
  local pages = self:pages()
  local names = {}
  for i, p in ipairs(pages) do names[#names + 1] = i == self.page and ("[" .. p.name .. "]") or p.name end
  U.text(ctx, table.concat(names, "  ") .. (#pages > 1 and "   L / R: page" or ""), x + 18, y + 8, U.DIM, { scale = 0.75 })
  local cw = (w - 36) / K.COLS
  self.rects = {}
  for r, row in ipairs(grid) do
    local cy = y + 30 + (r - 1) * lh
    local c = 1
    while c <= #row do
      local cell = row[c]
      local span = cell.act and cell.w or 1
      local cx = x + 18 + (c - 1) * cw
      local sel = (r == self.row and c <= self.col and self.col < c + span)
      if sel then
        g.setColor(1, 0.86, 0.35, 0.35)
        g.rectangle("fill", cx + 2, cy - 2, cw * span - 4, lh - 4, 5, 5)
      end
      local label = cell.ch or cell.label
      U.text(ctx, label, cx, cy, sel and U.GOLD or (cell.act and U.GREEN or U.WHITE), { align = "center", w = cw * span, scale = 0.85 })
      self.rects[#self.rects + 1] = { x = cx, y = cy - 2, w = cw * span, h = lh - 4, row = r, col = c }
      c = c + span
    end
  end
  U.text(ctx, "A: type  B / X: delete  Y: space  START: OK", x + 18, y + h - 20, U.DIM, { scale = 0.7 })
  g.setColor(1, 1, 1, 1)
end

-- a tap in 640 space: types the key there (returns like :button), or nil
function K:tap(x, y, buf, paste)
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      self.row, self.col = r.row, r.col
      local out, what = self:button("a", buf, paste)
      return out, what or "noop"
    end
  end
  return nil
end

return K
