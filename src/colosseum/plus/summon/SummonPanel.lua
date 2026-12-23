-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL, round 2 (COLOSSEUM_PLUS.md 45.13): THE SIGNAL'S PANEL in BUILD r3's card / panel look
-- (outpost/OutpostSkin: the game's own windows, boxes, selection outline, hand and font by reference; a plain look in the
-- same colours without the art). One window over the field while the signal's script waits on it (p.summonPanel):
--   * a grid of TOME CARDS: the 8 bosses (owned: name, types, the open tier, the best win; not found: "UNKNOWN TOME" and
--     where tomes come from), the ELDER TOME, the BLANK TOMES (the outpost bag);
--   * the chosen card's page: the TIER buttons (closed ones dim), the OFFERING with what Wes has (green / red), the
--     signal's rest, and the ACTION (SUMMON / INSCRIBE / READ); the LOG and LEAVE buttons.
-- Keys: arrows choose, Q / E (or [ / ]) the tier, ENTER / SPACE act, L the log, ESC / BACKSPACE leave. Pad: d-pad, LB / RB,
-- A, Y, B. Touch: tap a card (again = act), the tier / action / LOG / LEAVE buttons.
-- The result goes back to the script: { act = "summon", sid, tier } | { act = "inscribe", sid } | { act = "elder" } |
-- { act = "log" } | { act = "leave" }.

local D = require("src.colosseum.plus.summon.SummonData")
local S = require("src.colosseum.plus.summon.SummonState")

local M = {}
M.p = nil
M.COLS = 5
M.stats = { opened = 0, keys = 0, pads = 0, touches = 0, draws = 0 }
local floor, max, min = math.floor, math.max, math.min

local function roman(t) return ({ "I", "II", "III" })[t] or tostring(t) end
function M.isOpen() return M.p ~= nil end

-- the cards (pure)
function M.cards(r, inv)
  local out = {}
  for _, s in ipairs(D.SUMMONS) do
    local own = S.tomes(r, s.id) > 0
    out[#out + 1] = { kind = "boss", s = s, own = own, top = S.maxTier(r, s.id), best = r.best[s.id] }
  end
  out[#out + 1] = { kind = "elder", n = S.tomes(r, "elder") }
  out[#out + 1] = { kind = "blank", n = inv and inv.mat(D.BLANK) or 0 }
  return out
end

-- open over the field: model = { r, inv, key, rest, title, itemName = fn(id), matName = fn(m) }; done(result)
function M.open(f, model, done)
  local cards = M.cards(model.r, model.inv)
  local sel = 1
  for i, c in ipairs(cards) do if c.kind == "boss" and c.own then sel = i; break end end
  M.p = { f = f, m = model, cards = cards, sel = sel, tier = {}, done = done, t0 = love and love.timer and love.timer.getTime() or 0, rects = {} }
  M.stats.opened = M.stats.opened + 1
  return M.p
end

function M.close(res)
  local p = M.p
  M.p = nil
  if p and p.done then p.done(res or { act = "leave" }) end
end

local function card() return M.p.cards[M.p.sel] end
function M.tierOf(c)
  if not (c and c.kind == "boss") then return 1 end
  return min(M.p.tier[c.s.id] or c.top, c.top)
end

-- what the chosen card's action is now -> label, enabled, result
function M.action(c)
  local m = M.p.m
  if c.kind == "boss" then
    if c.own then
      local t = M.tierOf(c)
      local ok, why = S.canSummon(m.r, c.s.id, t, m.key, m.inv)
      return "SUMMON", ok, { act = "summon", sid = c.s.id, tier = t }, why
    end
    local miss = S.missing(D.inscription(c.s), m.inv)
    return "INSCRIBE", #miss == 0, { act = "inscribe", sid = c.s.id }, #miss > 0 and "cost" or nil
  elseif c.kind == "elder" then
    return "READ", c.n > 0, { act = "elder" }, c.n > 0 and nil or "none"
  end
  return nil, false
end

local function act()
  local c = card()
  local label, on, res = M.action(c)
  if not label then return M.sound("refuse") end
  -- (a disabled action still goes back to the script, which says why in the game's own box)
  M.sound(on and "decide" or "refuse")
  M.close(res)
end
function M.sound(kind) pcall(function() require("src.colosseum.plus.outpost.OutpostSkin").sound(M.p and M.p.f, kind) end) end

local function move(dx, dy)
  local n = #M.p.cards
  local i = M.p.sel - 1
  local col, row = i % M.COLS, floor(i / M.COLS)
  col = (col + dx) % M.COLS
  row = (row + dy) % max(1, math.ceil(n / M.COLS))
  local j = min(n, row * M.COLS + col + 1)
  if j ~= M.p.sel then M.p.sel = j; M.sound("cursor") end
end
local function tierStep(d)
  local c = card()
  if not (c and c.kind == "boss" and c.own) then return end
  local t = M.tierOf(c) + d
  if t < 1 or t > c.top then M.sound("refuse"); return end
  M.p.tier[c.s.id] = t
  M.sound("cursor")
end

function M.key(key)
  if not M.p then return false end
  M.stats.keys = M.stats.keys + 1
  if key == "left" or key == "a" then move(-1, 0)
  elseif key == "right" or key == "d" then move(1, 0)
  elseif key == "up" or key == "w" then move(0, -1)
  elseif key == "down" or key == "s" then move(0, 1)
  elseif key == "q" or key == "[" then tierStep(-1)
  elseif key == "e" or key == "]" then tierStep(1)
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then act()
  elseif key == "l" or key == "tab" then M.sound("decide"); M.close({ act = "log" })
  elseif key == "escape" or key == "backspace" or key == "x" then M.sound("cancel"); M.close({ act = "leave" }) end
  return true
end
function M.pad(b)
  if not M.p then return false end
  M.stats.pads = M.stats.pads + 1
  local map = { dpleft = "left", dpright = "right", dpup = "up", dpdown = "down", leftshoulder = "q", rightshoulder = "e", a = "return", b = "escape", y = "l", back = "escape" }
  if map[b] then return M.key(map[b]) end
  return true
end
local function hit(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
function M.touch(x, y)
  if not M.p then return false end
  M.stats.touches = M.stats.touches + 1
  local R = M.p.rects
  for i, r in ipairs(R.cards or {}) do
    if hit(r, x, y) then if M.p.sel == i then act() else M.p.sel = i; M.sound("cursor") end; return true end
  end
  for t, r in pairs(R.tiers or {}) do if hit(r, x, y) then local c = card(); if c.kind == "boss" and c.own and t <= c.top then M.p.tier[c.s.id] = t; M.sound("cursor") else M.sound("refuse") end; return true end end
  if hit(R.action, x, y) then act(); return true end
  if hit(R.log, x, y) then M.close({ act = "log" }); return true end
  if hit(R.leave, x, y) then M.sound("cancel"); M.close({ act = "leave" }); return true end
  return true
end

-- the cost lines of a card: { text, ok }
function M.costLines(c)
  local m = M.p.m
  local cost
  if c.kind == "boss" and c.own then cost = D.offering(c.s, M.tierOf(c))
  elseif c.kind == "boss" then cost = D.inscription(c.s) end
  if not cost then return {} end
  local out = {}
  for _, e in ipairs(D.sorted(cost.items)) do local have = m.inv.count(e[1]); out[#out + 1] = { ("%s  %d / %d"):format(m.itemName(e[1]), have, e[2]), have >= e[2] } end
  for _, e in ipairs(D.sorted(cost.mats)) do local have = m.inv.mat(e[1]); out[#out + 1] = { ("%s  %d / %d"):format(m.matName(e[1]), have, e[2]), have >= e[2] } end
  return out
end

-- csys2: the height of card c's page (the same lines M.draw writes; the "why" line over the action button included) - the
-- window is sized to the tallest page so no card's page is cut and no empty band stays under the cards
M.TEXT = {
  unknown = "Not found yet. Inscribe a BLANK TOME here, buy one at the BATTLE HALL's BP COUNTER, or find one on the roads.",
  elder = "Lifts one summon a TIER past what you have proven. Used up when read.",
  blank = "Crafted at a WORKBENCH. Choose an UNKNOWN TOME card to inscribe it.",
}
function M.pageHeight(f, c, W, sc, lh)
  local K = require("src.colosseum.plus.outpost.OutpostSkin")
  local pw = W - W * 0.6 - 52 * sc
  local big, small, wrapL = lh + 4 * sc, lh * 0.9 + 4 * sc, lh * 0.85 + 4 * sc
  local h = big
  local function wrapped(key) local ok, t = pcall(K.wrap, f, M.TEXT[key], pw, sc * 0.85); return (ok and type(t) == "table" and #t or 3) * wrapL end
  if c.kind == "boss" and c.own then h = h + small + lh + 22 * sc + small
  elseif c.kind == "boss" then h = h + wrapped("unknown") + small
  else h = h + wrapped(c.kind == "elder" and "elder" or "blank") end
  local okC, cl = pcall(M.costLines, c)
  h = h + (okC and #cl or 0) * small
  return h + lh + 8 * sc
end

-- ---- drawing (the outpost HUD's pass, wrapped by SummonField) -------------------------------------------------------------------
function M.draw(f, L)
  local p = M.p
  if not (p and L) then return end
  M.stats.draws = M.stats.draws + 1
  local K = require("src.colosseum.plus.outpost.OutpostSkin")
  local g = love.graphics
  local sc = max(0.8, min(2, L.view.h / 600))
  local now = love.timer.getTime()
  local x0, y0, W, H = K.safe(L, 12 * sc)
  W, H = min(W, 900 * sc), min(H, 560 * sc)
  local lh = K.lineH(f, sc)
  local hh = lh + 14 * sc
  do -- csys2: the window fits its content (r2's fixed 560 left an empty band under the cards): header, the two card rows, the tallest page, the buttons and the hint
    local cardH = lh * 4.4
    local rows = math.ceil(#p.cards / M.COLS)
    local pageH = 0
    for _, c in ipairs(p.cards) do pageH = max(pageH, M.pageHeight(f, c, W, sc, lh)) end
    local body = max(rows * cardH + (rows - 1) * 10 * sc, pageH)
    H = min(H, hh + 22 * sc + body + 24 * sc + lh * 2 + 44 * sc + 10 * sc)
  end
  local ox = L.view.x + (L.view.w - W) / 2
  local oy = L.view.y + (L.view.h - H) / 2
  local dy = K.slide(now - p.t0, 30 * sc)
  oy = oy + dy
  g.push("all")
  K.window(f, ox, oy, W, H, now - p.t0)
  local rest = p.m.rest or 0
  K.header(f, ox + 10 * sc, oy + 10 * sc, W - 20 * sc, hh, p.m.title or "THE SUMMONING SIGNAL", sc)
  K.text(f, rest > 0 and ("RESTING  %d:%02d"):format(floor(rest / 60), rest % 60) or "READY", ox + 10 * sc, oy + 10 * sc + (hh - lh) / 2,
    { scale = sc, align = "right", w = W - 34 * sc, color = rest > 0 and K.COL.red or K.COL.green })
  -- the cards
  local gx, gy = ox + 18 * sc, oy + hh + 22 * sc
  local gw = W * 0.6
  local cw = (gw - (M.COLS - 1) * 8 * sc) / M.COLS
  local byTop = oy + H - lh * 2 - 44 * sc -- (the buttons' row)
  local ch = max(lh * 3.4, min(lh * 5.6, (byTop - gy - 24 * sc) / 2)) -- summon2: the cards fill the window's height
  p.rects = { cards = {}, tiers = {} }
  for i, c in ipairs(p.cards) do
    local col, row = (i - 1) % M.COLS, floor((i - 1) / M.COLS)
    local cx, cy = gx + col * (cw + 8 * sc), gy + row * (ch + 10 * sc)
    local own = (c.kind == "boss" and c.own) or ((c.kind == "elder" or c.kind == "blank") and c.n > 0)
    K.card(f, cx, cy, cw, ch, i == p.sel, not own)
    p.rects.cards[i] = { cx, cy, cw, ch }
    local t1, t2, t3
    if c.kind == "boss" then
      if c.own then t1, t2, t3 = c.s.name, c.s.types, ("TIER %s%s"):format(roman(c.top), c.best and "  *" or "")
      else t1, t2, t3 = "UNKNOWN", "TOME", "not found" end
    elseif c.kind == "elder" then t1, t2, t3 = "ELDER", "TOME", "x" .. c.n
    else t1, t2, t3 = "BLANK", "TOME", "x" .. c.n end
    local ty = cy + (ch - lh * 3) / 2
    K.text(f, t1, cx + 4 * sc, ty, { scale = sc * 0.82, w = cw - 8 * sc, align = "center", fit = true, color = own and K.COL.gold or K.COL.dim })
    K.text(f, t2, cx + 4 * sc, ty + lh, { scale = sc * 0.72, w = cw - 8 * sc, align = "center", fit = true, color = own and K.COL.text or K.COL.dim })
    K.text(f, t3, cx + 4 * sc, ty + lh * 2, { scale = sc * 0.72, w = cw - 8 * sc, align = "center", fit = true, color = own and K.COL.green or K.COL.dim })
  end
  if p.cards[p.sel] then local r = p.rects.cards[p.sel]; K.outline(f, r[1] - 3 * sc, r[2] - 3 * sc, r[3] + 6 * sc, r[4] + 6 * sc, true); K.hand(f, r[1] + 10 * sc, r[2] + r[4] - 6 * sc, sc) end -- summon2: the chosen card in the red frame, the hand at its foot
  -- the page of the chosen card
  local c = p.cards[p.sel]
  local px, py, pw = ox + gw + 34 * sc, gy, W - gw - 52 * sc
  local y = py
  local function line(s, col, s2) K.text(f, s, px, y, { scale = s2 or sc * 0.9, w = pw, fit = true, color = col or K.COL.text }); y = y + lh * ((s2 or sc * 0.9) / sc) + 4 * sc end
  if c.kind == "boss" and c.own then
    line("TOME OF " .. c.s.name, K.COL.gold, sc)
    line(c.s.types .. ("   best: %s"):format(c.best and ("TIER " .. roman(c.best)) or "-"), K.COL.dim)
    -- tier buttons
    local bw = (pw - 16 * sc) / 3
    for t = 1, D.MAX_TIER do
      local bx = px + (t - 1) * (bw + 8 * sc)
      local open = t <= c.top
      p.rects.tiers[t] = K.button(f, bx, y, bw, lh + 12 * sc, ("%s  Lv%d"):format(roman(t), D.TIERS[t].lv), sc * 0.85, open and t == M.tierOf(c), not open)
    end
    y = y + lh + 22 * sc
    line("THE OFFERING", K.COL.gold)
  elseif c.kind == "boss" then
    line("UNKNOWN TOME", K.COL.gold, sc)
    for _, l in ipairs(K.wrap(f, M.TEXT.unknown, pw, sc * 0.85)) do line(l, K.COL.dim, sc * 0.85) end
    line("TO INSCRIBE", K.COL.gold)
  elseif c.kind == "elder" then
    line("ELDER TOME  x" .. c.n, K.COL.gold, sc)
    for _, l in ipairs(K.wrap(f, M.TEXT.elder, pw, sc * 0.85)) do line(l, K.COL.dim, sc * 0.85) end
  else
    line("BLANK TOME  x" .. c.n, K.COL.gold, sc)
    for _, l in ipairs(K.wrap(f, M.TEXT.blank, pw, sc * 0.85)) do line(l, K.COL.dim, sc * 0.85) end
  end
  for _, cl in ipairs(M.costLines(c)) do line(cl[1], cl[2] and K.COL.green or K.COL.red) end
  -- the buttons
  local by = oy + H - lh * 2 - 44 * sc
  local label, on, _, why = M.action(c)
  if label then
    p.rects.action = K.button(f, px, by, pw * 0.55, lh + 14 * sc, label, sc, on, not on)
    if not on and why then
      local wtxt = (why:sub(1, 5) == "rest:" and "the signal is resting") or (why == "cost" and "the offering is short") or (why == "none" and "none held") or why
      K.text(f, wtxt, px, by - lh - 4 * sc, { scale = sc * 0.8, w = pw, color = K.COL.red })
    end
  else p.rects.action = nil end
  p.rects.log = K.button(f, ox + 18 * sc, by, 120 * sc, lh + 14 * sc, "LOG", sc, false, false)
  p.rects.leave = K.button(f, ox + 18 * sc + 130 * sc, by, 120 * sc, lh + 14 * sc, "LEAVE", sc, false, false)
  -- the device hint
  local hint = "ARROWS choose   Q/E tier   ENTER act   L log   ESC leave"
  pcall(function()
    local okJ, n = pcall(love.joystick.getJoystickCount)
    if okJ and n and n > 0 then hint = "D-PAD choose   LB/RB tier   A act   Y log   B leave" end
    if love.system and (love.system.getOS() == "Android" or love.system.getOS() == "iOS") then hint = "TAP a card (again to act)   TAP the buttons" end
  end)
  K.text(f, hint, ox + 18 * sc, oy + H - lh - 14 * sc, { scale = sc * 0.75, w = W - 36 * sc, color = K.COL.dim, fit = true })
  g.pop()
end

return M
