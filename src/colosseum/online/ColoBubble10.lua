-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CHAT BUBBLES THAT NEVER COVER EACH OTHER (online round 10).
--
-- Round 9 (r9a) saw two players' bubbles at the same height drawn over each
-- other. ColoOnline's drawTags put every bubble straight above its player's
-- name tag. Here (a run-time replacement of CO.drawTags, ColoRound10):
--   * the nearest player's tag + bubble keep their spot; each farther one
--     that would touch an already placed box moves to the nearest free spot
--     (up above it preferred, else below / beside it), and a thin stem
--     points back to its player when it moved;
--   * every box stays inside the visible part of the screen and off the
--     corner pills (ONLINE n / CHAT / LINK: a phone in portrait put a bubble
--     over them, c10e);
--   * a bubble wraps to at most three lines and breaks a long word (a line
--     with no spaces used to run off the bubble), its width capped by the
--     screen's width (phones in portrait: the 640-wide space is small);
--   * on a small window the bubble and tag text grow (MIN_PX: the smallest
--     on-screen line height wanted), so a phone can still read them.
-- Name tags (NAME TAGS option) and emotes behave as before.

local B = {}

B.ENABLED = true
B.GAP = 4
B.MAX_LINES = 3
B.MAX_W = 300        -- 640-space units, before the screen cap
B.SCREEN_FRAC = 0.46 -- a bubble is at most this share of the visible width
B.MIN_PX = 13        -- the smallest line height on screen (pixels) for tags / bubbles
B.stats = { frames = 0, moved = 0, maxMoved = 0 }
B.WAY_COST = { 1.0, 1.6, 1.2, 1.2 } -- up, down, right, left: a bubble belongs above its player

local function overlaps(a, b, gap)
  return a.x < b.x + b.w + gap and b.x < a.x + a.w + gap and a.y < b.y + b.h + gap and b.y < a.y + a.h + gap
end

-- place boxes (pure): items = { { x, y, w, h } ... } in priority order (first keeps its spot);
-- bounds = { x0, y0, x1, y1 }. Moves boxes in place; returns the count moved.
-- A box that touches a placed one tries four ways out - up above what it
-- touches, down below it, right of it, left of it (each followed until free
-- or off screen) - and takes the free spot NEAREST its own, up preferred
-- (B.WAY_COST weighs the distance; so a bubble
-- stays by its player; c10e had one thrown past the next player).
-- `fixed` boxes (the corner pills) are never moved.
function B.place(items, bounds, gap)
  gap = gap or B.GAP
  local placed, moved = {}, 0
  local x0, y0, x1, y1 = bounds[1], bounds[2], bounds[3], bounds[4]
  local function clampX(r) r.x = math.max(x0 + 2, math.min(r.x, x1 - 2 - r.w)) end
  local function clampY(r) r.y = math.max(y0 + 2, math.min(r.y, y1 - 2 - r.h)) end
  local function inside(x, y, r) return x >= x0 + 2 and x + r.w <= x1 - 2 and y >= y0 + 2 and y + r.h <= y1 - 2 end
  local function hitAt(r, x, y)
    local t = { x = x, y = y, w = r.w, h = r.h }
    for _, p in ipairs(placed) do if overlaps(t, p, gap) then return p end end
    return nil
  end
  local STEP = {
    function(r, q) return r.x, q.y - r.h - gap end,       -- up
    function(r, q) return r.x, q.y + q.h + gap end,       -- down
    function(r, q) return q.x + q.w + gap, r.y end,       -- right
    function(r, q) return q.x - r.w - gap, r.y end,       -- left
  }
  for _, r in ipairs(items) do
    if not r.fixed then clampX(r); clampY(r) end
    local ox, oy = r.x, r.y
    local q0 = (not r.fixed) and hitAt(r, ox, oy) or nil
    if q0 then
      local best, bestD
      for si, step in ipairs(STEP) do
        local cx, cy, q = ox, oy, q0
        for _ = 1, 32 do
          local t = { x = cx, y = cy, w = r.w, h = r.h }
          cx, cy = step(t, q)
          if not inside(cx, cy, r) then break end
          q = hitAt(r, cx, cy)
          if not q then
            local d = (math.abs(cx - ox) + math.abs(cy - oy)) * B.WAY_COST[si]
            if not bestD or d < bestD then best, bestD = { cx, cy }, d end
            break
          end
        end
      end
      if best then r.x, r.y = best[1], best[2] end -- else nowhere free: it stays (drawn under the nearer ones)
    end
    if r.x ~= ox or r.y ~= oy then moved = moved + 1; r.moved = true end
    placed[#placed + 1] = r
  end
  return moved
end

-- break a word wider than w into pieces (UTF-8 aware)
local function splitWord(Ui, ctx, word, w, scale)
  if Ui.textWidth(ctx, word, scale) <= w then return { word } end
  local P = require("src.online.world.WorldProtocol")
  local out, cur = {}, ""
  for _, ch in ipairs(P.utf8chars(word)) do
    if cur ~= "" and Ui.textWidth(ctx, cur .. ch, scale) > w then out[#out + 1] = cur; cur = ch else cur = cur .. ch end
  end
  if cur ~= "" then out[#out + 1] = cur end
  return out
end

-- wrap with long words broken; at most maxLines (the last one cut with "..")
function B.wrap(Ui, ctx, s, w, scale, maxLines)
  local lines, cur = {}, ""
  for word in tostring(s or ""):gmatch("%S+") do
    for _, piece in ipairs(splitWord(Ui, ctx, word, w, scale)) do
      local t = cur == "" and piece or (cur .. " " .. piece)
      if cur ~= "" and Ui.textWidth(ctx, t, scale) > w then lines[#lines + 1] = cur; cur = piece else cur = t end
    end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  maxLines = maxLines or B.MAX_LINES
  if #lines > maxLines then
    local rest = table.concat(lines, " ", maxLines)
    for i = #lines, maxLines, -1 do lines[i] = nil end
    lines[maxLines] = Ui.fit(ctx, rest, w, scale)
  end
  return lines
end

-- the text scale for a small window (line height on screen >= MIN_PX)
function B.scaleFor(base, lineH640, s)
  if not (lineH640 and s and lineH640 > 0 and s > 0) then return base end
  local px = lineH640 * s
  if px >= B.MIN_PX then return base end
  return math.min(base * 1.8, base * B.MIN_PX / px)
end

-- the pills' row in 640 space (last frame's touch rects, screen space, widened left for ONLINE n); nil when none
function B.pillsBox(co, ctx, Ui)
  local list = co and co.pills
  if type(list) ~= "table" or #list == 0 or not (ctx and ctx.s and ctx.s > 0) then return nil end
  local xa, ya, xb, yb
  for _, r in ipairs(list) do
    local x, y = (r.x - ctx.ox) / ctx.s, (r.y - ctx.oy) / ctx.s
    local w, h = (r.w or 0) / ctx.s, (r.h or 0) / ctx.s
    xa, ya = math.min(xa or x, x), math.min(ya or y, y)
    xb, yb = math.max(xb or x + w, x + w), math.max(yb or y + h, y + h)
  end
  local extra = (Ui and Ui.textWidth and Ui.textWidth(ctx, "ONLINE 99", 0.8) or 90) + 20
  return { x = xa - extra, y = ya, w = xb - xa + extra, h = yb - ya, fixed = true }
end

-- the replacement drawTags (self = the ColoOnline instance)
function B.drawTags(co, ctx, f, L, c)
  local Ui = require("src.ui.online.colosseum.ColoUi")
  local Pres = require("src.colosseum.online.ColoPresence")
  local g = love.graphics
  local tagsOn = require("src.ui.online.colosseum.ColoOnlineOptions").tagsOn()
  local tags = Pres.tags(f, L, c) -- farthest first
  local x0, y0, x1, y1 = Ui.space(ctx)
  local scale = B.scaleFor(0.8, Ui.lineHeight(ctx, 1), ctx.s)
  local lh = Ui.lineHeight(ctx, scale)
  local maxW = math.max(80, math.min(B.MAX_W * scale / 0.8, (x1 - x0) * B.SCREEN_FRAC))
  local boxes = {}
  for i = #tags, 1, -1 do -- nearest first: it keeps its spot
    local t = tags[i]
    local x, y = Ui.toSpace(ctx, t.x, t.y)
    local name = tostring(t.name or "?")
    local e = { t = t, ax = x, ay = y }
    if tagsOn then
      local w = Ui.textWidth(ctx, name, scale) + 16
      e.tag = { x = x - w / 2, y = y - lh - 4, w = w, h = lh + 4, name = name }
    end
    local bubble = t.bubble or (t.emote and ("(" .. t.emote .. ")"))
    if bubble then
      local lines = B.wrap(Ui, ctx, bubble, maxW - 22, scale)
      local bw = 0
      for _, l in ipairs(lines) do bw = math.max(bw, Ui.textWidth(ctx, l, scale)) end
      bw = bw + 22
      local bh = #lines * lh + 8
      e.bub = { x = x - bw / 2, y = y - lh - 14 - bh, w = bw, h = bh, lines = lines }
    end
    boxes[#boxes + 1] = e
  end
  -- one placement list: each player's tag, then its bubble (a bubble may move, its tag stays near the player)
  -- the corner pills (ONLINE n / CHAT / LINK, ColoOnline:drawStatus) are fixed: placed first, never moved
  local items = {}
  local pills = B.pillsBox(co, ctx, Ui)
  if pills then items[1] = pills end
  for _, e in ipairs(boxes) do
    if e.tag then items[#items + 1] = e.tag end
    if e.bub then items[#items + 1] = e.bub end
  end
  local moved = B.place(items, { x0, y0, x1, y1 })
  if pills and pills.moved then moved = moved - 1 end
  B.stats.frames = B.stats.frames + 1
  B.stats.moved = B.stats.moved + moved
  if moved > B.stats.maxMoved then B.stats.maxMoved = moved end
  -- draw farthest first (nearest on top)
  for i = #boxes, 1, -1 do
    local e = boxes[i]
    local tg, bb = e.tag, e.bub
    if tg then
      g.setColor(0, 0, 0, 0.55)
      g.rectangle("fill", tg.x, tg.y, tg.w, tg.h, 6, 6)
      Ui.text(ctx, tg.name, tg.x, tg.y + 2, e.t.busy and Ui.DIM or Ui.GREEN, { align = "center", w = tg.w, scale = scale })
    end
    if bb then
      g.setColor(1, 1, 1, 0.92)
      g.rectangle("fill", bb.x, bb.y, bb.w, bb.h, 8, 8)
      local cx = math.max(bb.x + 10, math.min(bb.x + bb.w - 10, e.ax))
      local anchorX = tg and (tg.x + tg.w / 2) or e.ax
      local anchorY = tg and tg.y or (e.ay - 4)
      local offAbove = math.abs((bb.y + bb.h) - anchorY) > 12 or anchorX < bb.x + 6 or anchorX > bb.x + bb.w - 6
      if bb.moved and offAbove then
        -- a stem from the moved bubble's nearest edge to its player's tag
        local below = bb.y > anchorY
        g.setLineWidth(2)
        g.line(cx, below and bb.y or (bb.y + bb.h), anchorX, below and (tg and tg.y + tg.h or e.ay) or anchorY)
      else
        g.polygon("fill", cx - 6, bb.y + bb.h, cx + 6, bb.y + bb.h, cx, bb.y + bb.h + 7)
      end
      for k, l in ipairs(bb.lines) do
        Ui.text(ctx, l, bb.x, bb.y + 3 + (k - 1) * lh, { 0.1, 0.12, 0.16, 1 }, { align = "center", w = bb.w,
                                                                                 scale = scale, shadow = { 0, 0, 0, 0 } })
      end
    end
  end
  g.setColor(1, 1, 1, 1)
  co._bubble10boxes = boxes -- the last frame's boxes (harness / tests)
end

function B.install(CO)
  if type(CO) ~= "table" or CO._bubble10 then return end
  local orig = CO.drawTags
  if type(orig) ~= "function" then return end
  CO._bubble10 = orig
  CO.drawTags = function(self, ctx, f, L, c, ...)
    if not B.ENABLED then return orig(self, ctx, f, L, c, ...) end
    local ok, err = pcall(B.drawTags, self, ctx, f, L, c)
    if not ok then
      B.stats.err = tostring(err)
      love.graphics.setColor(1, 1, 1, 1)
      return orig(self, ctx, f, L, c, ...)
    end
  end
end

return B
