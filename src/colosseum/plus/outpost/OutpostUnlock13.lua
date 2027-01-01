-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 13 (COLOSSEUM_PLUS.md 43.48, tag "-- build13"; user: "for the unlocks page break them down by
-- level, showing the level on the left and the objects it unlocks to the right in the grid for that level"): THE UNLOCK
-- PAGE as LEVEL ROWS. One row per BUILDER LEVEL that unlocks something: on the left a big "LV n" plate (gold = your level,
-- a check = reached, a padlock = locked), on the right a grid of that level's items (turning thumbnails, names, a padlock on
-- the locked ones). A strip at the top = your level, XP to the next, tokens; at the bottom = the picked item (what it is,
-- its cost against your bag, LOCKED / UNLOCKED) and its action (UNLOCK with a BLUEPRINT TOKEN when within reach; on an
-- unlocked item A opens the CRAFT tab). Pad: D-pad / stick move, LB / RB a level row, A do. Keyboard: arrows / WASD, Q / E,
-- PAGE UP / DOWN, ENTER. Touch: tap = pick, tap again = do, drag = scroll. The wheel scrolls. Hidden game props
-- (outpost/OutpostB13.available) never appear. Called through OutpostCards' functions for the grid whose id is "UNLOCK".
local M = {}
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
M.stats = { draws = 0, acts = 0, unlocked = 0 }

local function D() return require("src.colosseum.plus.outpost.OutpostData") end
local function S() return require("src.colosseum.plus.outpost.OutpostState") end
local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function Menu() return require("src.colosseum.plus.outpost.OutpostMenu") end
local function Sk() return require("src.colosseum.plus.outpost.OutpostSkin") end
local function Cards() return require("src.colosseum.plus.outpost.OutpostCards") end

-- the level rows (pure but for the state): { { level, items = { { r, ref, scale, name, open, reach } } } }
function M.levels(f, o)
  local DD, SS = D(), S()
  o = o or OP().state()
  local lv = SS.levelOf(o and o.xp or 0)
  local B13 = package.loaded["src.colosseum.plus.outpost.OutpostB13"]
  local by, order = {}, {}
  for _, r in ipairs(DD.RECIPES) do
    if (r.at == "hand" or r.at == "bench") and not (B13 and B13.hiddenRecipe(f, r)) then
      local L = SS.recipeLevel(r)
      if not by[L] then by[L] = { level = L, items = {} }; order[#order + 1] = L end
      local ref, scl = Menu().previewRef(r)
      if not ref then local mm = Menu().MAT_MODEL[r.out[1]]; if mm then ref, scl = mm[1], mm[2] end end
      local open = (not o) or SS.unlocked(o, r)
      by[L].items[#by[L].items + 1] = { r = r, ref = ref, scale = scl or 1, name = OP().matName(r.out[1]), open = open,
        reach = (L - lv) <= (DD.TOKEN_REACH or 5) }
    end
  end
  -- build13: BUILD-14's editor rows with their own level (bd.lvl14: the WARP DOOR tiers) join their level's row
  local okD, D14 = pcall(require, "src.colosseum.plus.outpost.OutpostData14")
  for id, bd in pairs(DD.BUILD) do
    if bd.lvl14 then
      local L = bd.lvl14
      if not by[L] then by[L] = { level = L, items = {} }; order[#order + 1] = L end
      local open = (not o) or (okD and D14.open and D14.open(o, id)) or false
      by[L].items[#by[L].items + 1] = { r = { id = id, need = bd.cost or {} }, ref = bd.cardRef or bd.piece, scale = 1, name = bd.name or id,
        info = bd.info14, w14 = id, tier = bd.tier14 or 0, open = open, reach = (L - lv) <= (DD.TOKEN_REACH or 5) }
    end
  end
  for _, L in ipairs(order) do table.sort(by[L].items, function(a, b) if (a.w14 ~= nil) ~= (b.w14 ~= nil) then return a.w14 == nil end return (a.tier or 0) < (b.tier or 0) end) end
  table.sort(order)
  local out = {}
  for _, L in ipairs(order) do out[#out + 1] = by[L] end
  return out, lv
end

-- ---- state (kept on the grid object g) ------------------------------------------------------------------------------------
local function st(g)
  g.u13 = g.u13 or { row = nil, col = 1, scroll = 0, hits = {}, rowsY = {} }
  return g.u13
end
local function selItem(g)
  local u = st(g)
  local row = u.levels and u.levels[u.row or 1]
  return row and row.items[max(1, min(#row.items, u.col))], row
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------
local function lockGlyph(G, x, y, s, col)
  G.setColor(col[1], col[2], col[3], col[4] or 1)
  G.setLineWidth(max(1, s * 0.14))
  G.arc("line", "open", x, y - s * 0.18, s * 0.28, math.pi, 2 * math.pi)
  G.rectangle("fill", x - s * 0.38, y - s * 0.18, s * 0.76, s * 0.56, s * 0.08, s * 0.08)
  G.setColor(0, 0, 0, 0.6); G.circle("fill", x, y + 0.06 * s, s * 0.08)
end
local function checkGlyph(G, x, y, s, col)
  G.setColor(col[1], col[2], col[3], col[4] or 1); G.setLineWidth(max(2, s * 0.16))
  G.line(x - s * 0.35, y, x - s * 0.1, y + s * 0.25, x + s * 0.38, y - s * 0.3)
end

function M.layout(r, sc, phone)
  local top = floor((phone and 26 or 30) * sc)
  local bot = floor((phone and 54 or 64) * sc)
  return { x = r[1], y = r[2], w = r[3], h = r[4], top = top, bot = bot,
    list = { r[1], r[2] + top + 4 * sc, r[3], r[4] - top - bot - 8 * sc },
    lw = floor((phone and 84 or 104) * sc), cs = floor((phone and 70 or 78) * sc), gap = floor(6 * sc), nameH = floor((phone and 14 or 15) * sc) }
end

function M.draw(g, f, r, sc, now)
  local G = love.graphics
  local u = st(g)
  local o = OP().state()
  local levels, lv = M.levels(f, o)
  u.levels, u.lv = levels, lv
  M.stats.draws = M.stats.draws + 1
  local phone = g.short
  local Ly = M.layout(r, sc, phone)
  u.L = Ly
  -- the first time: the row of your level (or the next locked one) picked and scrolled to
  if not u.row then
    u.row = 1
    for i, row in ipairs(levels) do if row.level <= lv then u.row = i end end
    u.col = 1; u.wantShow = true
  end
  u.row = max(1, min(#levels, u.row))
  -- TOP STRIP: level, XP bar, tokens
  local SS = S()
  local a, b = SS.xpFor(lv), SS.xpFor(lv + 1)
  local frac = (b and b > a) and ((o and o.xp or 0) - a) / (b - a) or 1
  Sk().card(f, Ly.x, Ly.y, Ly.w, Ly.top, false)
  Sk().text(f, ("BUILDER LEVEL %d"):format(lv), Ly.x + 10 * sc, Ly.y + (Ly.top - Sk().lineH(f, sc * 0.9)) / 2, { scale = sc * 0.9, color = Sk().COL.gold })
  local bx, bw = Ly.x + Ly.w * 0.36, Ly.w * 0.34
  local by_, bh = Ly.y + Ly.top / 2 - 4 * sc, 8 * sc
  G.setColor(0, 0, 0, 0.5); G.rectangle("fill", bx, by_, bw, bh, 3, 3)
  G.setColor(0.45, 0.85, 1, 1); G.rectangle("fill", bx, by_, bw * max(0, min(1, frac)), bh, 3, 3)
  Sk().text(f, ("%d / %d XP"):format(o and o.xp or 0, b or 0), bx + bw + 8 * sc, Ly.y + (Ly.top - Sk().lineH(f, sc * 0.75)) / 2, { scale = sc * 0.75, color = Sk().COL.dim })
  Sk().text(f, ("TOKENS %d"):format(o and o.bag and o.bag.token or 0), Ly.x, Ly.y + (Ly.top - Sk().lineH(f, sc * 0.8)) / 2, { scale = sc * 0.8, align = "right", w = Ly.w - 10 * sc })
  -- THE LEVEL ROWS
  local lx, ly, lw_, lh = Ly.list[1], Ly.list[2], Ly.list[3], Ly.list[4]
  local gx0 = lx + Ly.lw + Ly.gap * 2
  local cols = max(1, floor((lx + lw_ - gx0 - 8 * sc + Ly.gap) / (Ly.cs + Ly.gap)))
  u.cols = cols
  local cellH = Ly.cs + Ly.nameH + Ly.gap
  local y = 0
  u.rowsY = {}
  for i, row in ipairs(levels) do
    local lines = max(1, math.ceil(#row.items / cols))
    local h = max(lines * cellH + Ly.gap, floor(Ly.cs * 0.9))
    u.rowsY[i] = { y, h, lines }
    y = y + h + Ly.gap
  end
  local total = y
  -- keep the picked cell in view after a move
  if u.wantShow and u.rowsY[u.row] then
    local ry = u.rowsY[u.row]
    local line = floor((u.col - 1) / cols)
    local cy0 = ry[1] + line * cellH
    if cy0 < u.scroll then u.scroll = cy0 end
    if cy0 + cellH + Ly.gap > u.scroll + lh then u.scroll = cy0 + cellH + Ly.gap - lh end
    if u.row == 1 then u.scroll = 0 end
    u.wantShow = false
  end
  u.scroll = max(0, min(max(0, total - lh), u.scroll))
  u.hits = {}
  G.push("all")
  G.setScissor(floor(lx), floor(ly), floor(lw_), floor(lh))
  for i, row in ipairs(levels) do
    local ry = u.rowsY[i]
    local yy = ly + ry[1] - u.scroll
    if yy + ry[2] >= ly and yy <= ly + lh then
      local reached = row.level <= lv
      local cur = row.level == lv or (i == #levels and lv > row.level and false)
      -- the level plate
      Sk().card(f, lx, yy, Ly.lw, ry[2], false, not reached)
      if cur then G.setColor(1, 0.86, 0.35, 1); G.setLineWidth(3); G.rectangle("line", lx + 1.5, yy + 1.5, Ly.lw - 3, ry[2] - 3, 6, 6) end
      if i == u.row then G.setColor(0.45, 0.85, 1, 0.18); G.rectangle("fill", lx + 3, yy + 3, Ly.lw - 6, ry[2] - 6, 5, 5) end
      local col = cur and Sk().COL.gold or (reached and Sk().COL.text or Sk().COL.dim)
      Sk().text(f, "LV", lx, yy + 6 * sc, { scale = sc * 0.7, align = "center", w = Ly.lw, color = col })
      Sk().text(f, tostring(row.level), lx, yy + 6 * sc + Sk().lineH(f, sc * 0.7), { scale = sc * 1.7, align = "center", w = Ly.lw, color = col })
      local gy = yy + 8 * sc + Sk().lineH(f, sc * 0.7) + Sk().lineH(f, sc * 1.7)
      if gy + 14 * sc < yy + ry[2] then
        if reached then checkGlyph(G, lx + Ly.lw / 2, gy + 6 * sc, 14 * sc, Sk().COL.green) else lockGlyph(G, lx + Ly.lw / 2, gy + 6 * sc, 16 * sc, Sk().COL.dim) end
        if cur and gy + 24 * sc + Sk().lineH(f, sc * 0.55) < yy + ry[2] then Sk().text(f, "YOU ARE HERE", lx, gy + 18 * sc, { scale = sc * 0.55, align = "center", w = Ly.lw, color = Sk().COL.gold, fit = true }) end
      end
      G.setColor(1, 1, 1, 1)
      -- the items' grid
      for k, it in ipairs(row.items) do
        local c = (k - 1) % cols
        local line = floor((k - 1) / cols)
        local cx, cy = gx0 + c * (Ly.cs + Ly.gap), yy + Ly.gap / 2 + line * cellH
        if cy + cellH >= ly and cy <= ly + lh then
          local sel = (i == u.row and k == u.col)
          Sk().card(f, cx, cy, Ly.cs, Ly.cs + Ly.nameH, false, not it.open)
          local ts = Ly.cs - 10 * sc
          local okT, cv = false, nil
          if it.ref then okT, cv = pcall(Cards().thumb, f, it.ref, it.scale, ts, sel, not it.open) end
          if okT and cv then G.setColor(1, 1, 1, it.open and 1 or 0.85); G.draw(cv, cx + 5 * sc, cy + 4 * sc, 0, ts / cv:getWidth(), ts / cv:getHeight())
          elseif not it.ref and it.r and it.r.icon then Cards().drawIcon(f, "goods", cx + Ly.cs / 2, cy + Ly.cs * 0.42, Ly.cs * 0.28, sc, { goods = it.r.icon }) -- ocraft1: a SUPPLIES recipe's own icon
          elseif not it.ref then G.setColor(0.35, 0.5, 0.55, 1); G.rectangle("fill", cx + Ly.cs * 0.3, cy + Ly.cs * 0.3, Ly.cs * 0.4, Ly.cs * 0.4, 3, 3) end
          if not it.open then lockGlyph(G, cx + Ly.cs - 12 * sc, cy + 13 * sc, 15 * sc, it.reach and Sk().COL.gold or Sk().COL.text) end
          G.setColor(1, 1, 1, 1)
          Sk().text(f, it.name, cx + 3 * sc, cy + Ly.cs - 2 * sc, { scale = sc * (phone and 0.5 or 0.52), w = Ly.cs - 6 * sc, align = "center", fit = true, color = it.open and Sk().COL.text or Sk().COL.dim })
          if sel then Sk().outline(f, cx - 2, cy - 2, Ly.cs + 4, Ly.cs + Ly.nameH + 4) end
          u.hits[#u.hits + 1] = { cx, cy, Ly.cs, Ly.cs + Ly.nameH, row = i, col = k }
        end
      end
    end
  end
  G.setScissor()
  G.pop()
  -- a scroll bar
  if total > lh then
    local t = lh / total
    G.setColor(1, 1, 1, 0.25); G.rectangle("fill", lx + lw_ - 4 * sc, ly + (u.scroll / total) * lh, 3 * sc, lh * t, 2, 2); G.setColor(1, 1, 1, 1)
  end
  -- BOTTOM: the picked item
  local it, row = selItem(g)
  local dy0 = Ly.y + Ly.h - Ly.bot
  Sk().card(f, Ly.x, dy0, Ly.w, Ly.bot, false)
  u.action = nil
  if it then
    local tx = Ly.x + 10 * sc
    Sk().text(f, it.name, tx, dy0 + 6 * sc, { scale = sc * 0.9, w = Ly.w * 0.5, fit = true })
    local status = it.open and ("UNLOCKED - craft it at a WORKBENCH (%s tab)"):format(it.r and it.r.goods and "SUPPLIES" or "CRAFT") or ("UNLOCKS AT BUILDER LEVEL %d"):format(row.level) -- ocraft1: + SUPPLIES
    do local ob = it.r and it.r.out and D().BUILD[tostring(it.r.out[1]):sub(3)]; local what = ob and ob.does or (it.r and it.r.goods and it.r.desc); if what then status = what .. (it.open and "  -  UNLOCKED" or "") end end -- outunlock1: what it does
    if it.w14 then status = (it.info and (it.info .. "  -  ") or "") .. (it.open and "UNLOCKED - place it in the EDITOR (BUILD tab)" or ("UNLOCKS AT BUILDER LEVEL %d"):format(row.level)) end
    Sk().text(f, status, tx, dy0 + 6 * sc + Sk().lineH(f, sc * 0.9), { scale = sc * 0.62, color = it.open and Sk().COL.green or Sk().COL.dim, w = Ly.w * 0.55, fit = true })
    -- the cost against the bag
    local keys = {}
    for k2 in pairs(it.r.need or {}) do keys[#keys + 1] = k2 end
    table.sort(keys)
    local cx = Ly.x + Ly.w * 0.5
    local cyy = dy0 + 8 * sc
    for _, k2 in ipairs(keys) do
      local okC, wC = pcall(Cards().costChip, f, k2, it.r.need[k2], S().count(o, k2), cx, cyy, sc)
      cx = cx + ((okC and wC) or 30 * sc)
    end
    local can = (not it.open) and it.reach and (o and o.bag and (o.bag.token or 0) > 0)
    local label = it.open and (it.w14 and "OPEN BUILD" or "CRAFT IT") or (can and "UNLOCK (1 TOKEN)" or (it.reach and "NO TOKEN" or "LOCKED"))
    local bw2 = floor(150 * sc)
    u.action = Sk().button(f, Ly.x + Ly.w - bw2 - 10 * sc, dy0 + Ly.bot - floor(28 * sc) - 6 * sc, bw2, floor(26 * sc), label, sc * 0.75, can or it.open, not (can or it.open))
  end
end

-- ---- acting / moving --------------------------------------------------------------------------------------------------------
function M.act(g, f)
  local it = selItem(g)
  if not it then return false end
  M.stats.acts = M.stats.acts + 1
  local o = OP().state()
  if it.open then
    local m = Menu().m
    local want = it.w14 and "BUILD" or (it.r and it.r.goods and "SUPPLIES") or "CRAFT" -- ocraft1: + SUPPLIES
    if m then for i, t in ipairs(Menu().TABS) do if t == want then m.tab = i; m.t0 = love.timer.getTime() end end end
    Sk().sound(f, "decide")
    return true
  end
  local ok
  if it.w14 then -- build13: a warp door tier (no recipe): the same token rule, on o.unlocked[id]
    ok = o and it.reach and (o.bag and (o.bag.token or 0) >= 1) or false
    if ok then S().add(o, "token", -1); o.unlocked = o.unlocked or {}; o.unlocked[it.w14] = true; it.open = true end
  else ok = o and S().unlockWithToken(o, it.r) end
  if ok then
    M.stats.unlocked = M.stats.unlocked + 1
    pcall(function() OP().store().dirty = true end)
    Sk().sound(f, "decide")
  else Sk().sound(f, "refuse") end
  return ok
end

function M.move(g, f, dx, dy)
  local u = st(g)
  local levels = u.levels or {}
  if #levels == 0 then return end
  local cols = u.cols or 4
  local row = levels[u.row] or levels[1]
  if dx ~= 0 then
    u.col = u.col + dx
    if u.col < 1 then if u.row > 1 then u.row = u.row - 1; u.col = #levels[u.row].items else u.col = 1 end
    elseif u.col > #row.items then if u.row < #levels then u.row = u.row + 1; u.col = 1 else u.col = #row.items end end
  elseif dy ~= 0 then
    local c = (u.col - 1) % cols
    local line = floor((u.col - 1) / cols)
    local lines = math.ceil(#row.items / cols)
    if dy > 0 then
      if line + 1 < lines then u.col = min(#row.items, u.col + cols)
      elseif u.row < #levels then u.row = u.row + 1; u.col = min(#levels[u.row].items, c + 1) end
    else
      if line > 0 then u.col = u.col - cols
      elseif u.row > 1 then u.row = u.row - 1; local n = #levels[u.row].items; local ln = math.ceil(n / cols) - 1; u.col = min(n, ln * cols + c + 1) end
    end
  end
  u.wantShow = true
  Sk().sound(f, "cursor")
end
function M.jump(g, f, d)
  local u = st(g)
  local n = #(u.levels or {})
  if n == 0 then return end
  u.row = max(1, min(n, (u.row or 1) + d)); u.col = 1; u.wantShow = true
  Sk().sound(f, "cursor")
end

function M.key(g, f, k)
  if k == "left" or k == "a" then M.move(g, f, -1, 0)
  elseif k == "right" or k == "d" then M.move(g, f, 1, 0)
  elseif k == "up" or k == "w" then M.move(g, f, 0, -1)
  elseif k == "down" or k == "s" then M.move(g, f, 0, 1)
  elseif k == "q" or k == "pageup" then M.jump(g, f, -1)
  elseif k == "e" or k == "pagedown" then M.jump(g, f, 1)
  elseif k == "home" then local u = st(g); u.row, u.col, u.wantShow = 1, 1, true
  elseif k == "return" or k == "kpenter" or k == "space" then M.act(g, f) end
  return true
end
function M.pad(g, f, b)
  if b == "dpleft" then M.move(g, f, -1, 0) elseif b == "dpright" then M.move(g, f, 1, 0)
  elseif b == "dpup" then M.move(g, f, 0, -1) elseif b == "dpdown" then M.move(g, f, 0, 1)
  elseif b == "leftshoulder" then M.jump(g, f, -1) elseif b == "rightshoulder" then M.jump(g, f, 1)
  elseif b == "a" then M.act(g, f) end
  return true
end
function M.stick(g, f, dx, dy)
  if abs(dx) >= abs(dy) and dx ~= 0 then M.move(g, f, dx > 0 and 1 or -1, 0) elseif dy ~= 0 then M.move(g, f, 0, dy > 0 and 1 or -1) end
  return true
end
local function inR(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
function M.press(g, f, x, y, id)
  local u = st(g)
  u.drag = { x = x, y = y, s0 = u.scroll, moved = 0 }
  return true
end
function M.moved(g, f, x, y, id)
  local u = st(g)
  if u.drag then
    u.drag.moved = max(u.drag.moved, abs(y - u.drag.y) + abs(x - u.drag.x))
    if u.drag.moved > 8 then u.scroll = u.drag.s0 - (y - u.drag.y) end
  end
  return true
end
function M.released(g, f, x, y, id)
  local u = st(g)
  local d = u.drag
  u.drag = nil
  if d and d.moved > 8 then return true end
  x, y = x or (d and d.x), y or (d and d.y)
  if not (x and y) then return true end
  if inR(u.action, x, y) then M.act(g, f); return true end
  for _, h in ipairs(u.hits or {}) do
    if inR(h, x, y) then
      if h.row == u.row and h.col == u.col then M.act(g, f) else u.row, u.col = h.row, h.col; Sk().sound(f, "cursor") end
      return true
    end
  end
  return true
end
function M.wheel(g, f, dy)
  local u = st(g)
  u.scroll = u.scroll - (dy or 0) * 40
  return true
end

return M
