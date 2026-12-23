-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 3 (user 2026-12-22: "For the base building menus use a picture / model rotating card grid
-- instead of a list separated by type"): THE CARD GRID shared by the OUTPOST menu (BAG, CRAFT, BUILD, UNLOCK) and the
-- editor's palette.
--   * a card = the item's 3D MODEL as a thumbnail (rendered once into its own small cached canvas; only the SELECTED /
--     hovered card re-renders, turning - phones draw one model a frame), its name, and its key facts: cost chips with
--     counts (red when the bag is short), tier, a level LOCK (greyed, the model as a dark silhouette, "LV n"), power;
--   * CHIPS across the top filter by category (no long list split by headers), a SEARCH box (keyboard: / or CTRL+F, type,
--     ENTER), the selected card ENLARGED in a DETAIL panel (a big turntable, description, recipe / needs, the action
--     button: CRAFT / PLACE / UNLOCK / EQUIP ...);
--   * keyboard: arrows / WASD move, Q / E (TAB) chips, ENTER acts, ESC back; pad: d-pad moves, LB / RB page the chips
--     (inside a menu the field's LB throw / RB swing do not apply), A acts, B back; mouse: hover, click, wheel; touch: tap
--     to select, tap again (or the button) to act, drag to scroll.
-- Drawn in the game's own UI art (outpost/OutpostSkin).

local Sk = require("src.colosseum.plus.outpost.OutpostSkin")

local M = {}
M.stats = { thumbs = 0, spins = 0, draws = 0, acts = 0 }
M.THUMB_CAP = 96
local floor, max, min, abs, sqrt, sin, cos = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos

function M.new(opts)
  local g = { chips = opts.chips or { { id = "all", label = "ALL" } }, chip = 1, sel = 1, scroll = 0, search = "", searching = false, items = opts.items, t0 = love and love.timer and love.timer.getTime() or 0, compact = opts.compact, id = opts.id }
  return g
end

-- the visible list (the chip's filter + the search)
function M.list(g, f)
  local chip = g.chips[g.chip] or g.chips[1]
  local all = g.items(chip and chip.id or "all", f) or {}
  local q = g.search and g.search:lower() or ""
  if q == "" then g.cur = all; return all end
  local out = {}
  for _, it in ipairs(all) do if tostring(it.title or ""):lower():find(q, 1, true) or tostring(it.tags or ""):lower():find(q, 1, true) then out[#out + 1] = it end end
  g.cur = out
  return out
end
function M.selected(g) local l = g.cur or {}; return l[max(1, min(#l, g.sel))] end

-- ---- thumbnails --------------------------------------------------------------------------------------------------------------
M.cache = {}   -- [ref .. size] = { canvas, model, t }
M.order = {}
local function modelOf(f, ref, scale)
  M.models = M.models or {}
  local k = ref .. "@" .. tostring(scale or 1)
  local m = M.models[k]
  if m == nil then
    local okS, s = pcall(function() return require("src.colosseum.plus.PlusBoot").active end)
    local content = okS and s and s.watcher and s.watcher.content
    local ok, mm = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, ref, scale or 1, content)
    m = (ok and mm and mm.mesh) and mm or false
    M.models[k] = m
  end
  return m or nil
end
-- render `ref` turned `ang` into canvas c (size px)
local function render(f, c, m, scale, ang, dark)
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local info = (m.piece and m.piece.info) or m.rec or {}
  local bmin, bmax = info.bmin or { -10, 0, -10 }, info.bmax or { 10, 20, 10 }
  local cx, cy, cz = (bmin[1] + bmax[1]) / 2, (bmin[2] + bmax[2]) / 2, (bmin[3] + bmax[3]) / 2
  local r = max(bmax[1] - bmin[1], bmax[2] - bmin[2], bmax[3] - bmin[3]) * (scale or 1) * 0.5
  local dist = r * 2.6 + 4
  local ex, ez = cx + sin(ang) * dist, cz + cos(ang) * dist
  local view = MM.lookAt(ex, cy + r * 0.9, ez, cx, cy, cz)
  local w, h = c:getWidth(), c:getHeight()
  local proj = MM.perspective(math.rad(36), w / h, 0.5, dist * 4 + 50)
  local lights = dark and { amb = { 0.02, 0.02, 0.03 }, inf = {} } or { amb = { 0.55, 0.55, 0.55 }, inf = { { 0.4, 0.7, 0.5, 0.78, 0.74, 0.66 } } }
  g.push("all")
  g.origin(); g.setScissor()
  g.setCanvas({ c, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  if dark then g.setColor(0.08, 0.08, 0.1, 1) else g.setColor(1, 1, 1, 1) end
  pcall(m.mesh.draw, m.mesh, MM.mul4(proj, view), { flipY = -1, texMatrix = true, view = view, lights = lights })
  g.setCanvas()
  g.pop()
end
-- the thumbnail canvas of a model (cached; spin = re-render now at the turning angle)
function M.thumb(f, ref, scale, size, spin, dark)
  if not ref or not love.graphics then return nil end
  size = max(32, floor(size))
  local key = ref .. "#" .. size .. (dark and "d" or "")
  local e = M.cache[key]
  local m = modelOf(f, ref, scale)
  if not m then return nil end
  if not e then
    local ok, c = pcall(love.graphics.newCanvas, size, size, { dpiscale = 1 })
    if not ok then return nil end
    e = { canvas = c }
    M.cache[key] = e
    M.order[#M.order + 1] = key
    if #M.order > M.THUMB_CAP then local old = table.remove(M.order, 1); local o = M.cache[old]; if o and o.canvas then pcall(o.canvas.release, o.canvas) end; M.cache[old] = nil end
    render(f, e.canvas, m, scale, 0.7, dark)
    M.stats.thumbs = M.stats.thumbs + 1
  elseif spin then
    render(f, e.canvas, m, scale, 0.7 + love.timer.getTime() * 0.9, dark)
    e.spun = true
    M.stats.spins = M.stats.spins + 1
  elseif e.spun then
    render(f, e.canvas, m, scale, 0.7, dark); e.spun = nil
  end
  return e.canvas
end

-- ---- layout ------------------------------------------------------------------------------------------------------------------
-- r = { x, y, w, h }; -> the parts: chips row, search, grid area, detail panel (right, or a drawer at the bottom on narrow screens)
function M.layout(g, r, sc)
  local x, y, w, h = r[1], r[2], r[3], r[4]
  local chipH = floor(26 * sc)
  do local okD, _, wh = pcall(function() return love.graphics.getDimensions() end); if okD and wh and wh < 480 and not g.compact then chipH = max(chipH, 30) end end -- build6: phone touch targets for the chips / SEARCH (r5 phone sheet: 20 px)
  local lay = { chipY = y, chipH = chipH }
  local wide = w >= 620 * sc and not g.compact
  local detW = wide and floor(min(300 * sc, w * 0.36)) or 0
  local detH = (not wide and not g.compact) and floor(min(170 * sc, h * 0.38)) or 0
  lay.det = wide and { x + w - detW, y + chipH + 6, detW, h - chipH - 6 } or (detH > 0 and { x, y + h - detH, w, detH } or nil)
  local gx, gy = x, y + chipH * (g.compact and 2 or 1) + 8
  local gw = w - detW - (wide and 8 or 0)
  local gh = h - (gy - y) - detH - (detH > 0 and 6 or 0)
  local cw = floor((g.cardW or (g.compact and 96 or 124)) * sc) -- build6: a grid may ask for bigger cards (the HUB board: g.cardW)
  local cols = max(g.compact and 2 or 2, floor(gw / cw))
  cw = floor(gw / cols)
  local ch = floor(cw * (g.compact and 1.12 or 1.18))
  if g.cardW and ch * 2 > gh and gh > 0 then ch = max(floor(gh / 2), floor(cw * 0.9)) end -- build6: two rows of big cards fit (a short phone panel: one row scrolls)
  lay.textK = g.cardW and max(1, min(1.35, cw / (124 * sc))) or 1 -- build6: the card's name / facts grow with it
  lay.grid = { gx, gy, gw, gh }
  lay.cols, lay.cw, lay.ch = cols, cw, ch
  lay.rows = max(1, floor(gh / ch))
  return lay
end

-- ---- drawing -----------------------------------------------------------------------------------------------------------------
local MATCOL = { wood = "#9a7650", fibre = "#c8b27a", stone = "#a69682", ore = "#9a5230", clay = "#b0624a", sand = "#e0c890", berry = "#b03a4a",
  coal = "#2e2a28", metal = "#7a8088", glass = "#9cc8d4", brick = "#b8603c", gravel = "#8a8378", plank = "#c09a6c", rope = "#b89a60", steel = "#b8c4cc",
  diamond = "#bfe8f0", emerald = "#3fb070", starshard = "#c9a2e8", token = "#ffd24a" }
local function hexc(h) local r, gg, b = tostring(h or "#888888"):match("#(%x%x)(%x%x)(%x%x)"); return { tonumber(r or "88", 16) / 255, tonumber(gg or "88", 16) / 255, tonumber(b or "88", 16) / 255, 1 } end
M.MATCOL = MATCOL

-- a cost chip: a material swatch and its count (red when short) -> width
function M.costChip(f, id, n, have, x, y, sc)
  local G = love.graphics
  local s = floor(11 * sc)
  local c = hexc(MATCOL[id] or "#888888")
  G.setColor(c); G.rectangle("fill", x, y + 2, s, s, 2, 2)
  G.setColor(0, 0, 0, 0.6); G.rectangle("line", x, y + 2, s, s, 2, 2)
  local short = have ~= nil and have < n
  local t = tostring(n)
  Sk.text(f, t, x + s + 2, y, { scale = sc * 0.85, color = short and Sk.COL.red or Sk.COL.text })
  return s + 4 + Sk.width(f, t, sc * 0.85) + 6
end

function M.draw(g, f, r, sc, now)
  local G = love.graphics
  now = now or love.timer.getTime()
  M.stats.draws = M.stats.draws + 1
  local list = M.list(g, f)
  if g.sel > #list then g.sel = max(1, #list) end
  local lay = M.layout(g, r, sc)
  g.lay, g.hits = lay, {}
  -- chips (+ the search box)
  local cx = r[1]
  local cy = lay.chipY
  local chipsW = r[3] - (g.compact and 0 or floor(150 * sc))
  for i, c in ipairs(g.chips) do
    local w = floor(Sk.width(f, c.label, sc * 0.85) + 18 * sc)
    if cx + w > r[1] + chipsW then cx = r[1]; cy = cy + lay.chipH + 2; if not g.compact then break end end
    local rr = Sk.button(f, cx, cy, w, lay.chipH, c.label, sc * 0.85, g.chip == i)
    rr.chip = i
    g.hits[#g.hits + 1] = rr
    cx = cx + w + 3
  end
  if not g.compact then
    local sw = floor(140 * sc)
    local rr = Sk.button(f, r[1] + r[3] - sw, lay.chipY, sw, lay.chipH, (g.searching and (g.search .. "_") or (g.search ~= "" and g.search or "SEARCH ( / )")), sc * 0.85, g.searching)
    rr.search = true
    g.hits[#g.hits + 1] = rr
  end
  -- the grid
  local gr = lay.grid
  local cols, cw, ch = lay.cols, lay.cw, lay.ch
  local selRow = floor((g.sel - 1) / cols)
  if selRow < g.scroll then g.scroll = selRow end
  if selRow >= g.scroll + lay.rows then g.scroll = selRow - lay.rows + 1 end
  g.scroll = max(0, min(g.scroll, max(0, math.ceil(#list / cols) - lay.rows)))
  G.setScissor(gr[1], gr[2], gr[3], gr[4])
  local pad = floor(4 * sc)
  local okM, mx, my = pcall(love.mouse.getPosition)
  g.hover = nil
  for i, it in ipairs(list) do
    local row, col = floor((i - 1) / cols), (i - 1) % cols
    if row >= g.scroll and row < g.scroll + lay.rows + 1 then
      local x, y = gr[1] + col * cw + pad, gr[2] + (row - g.scroll) * ch + pad
      local w, h = cw - pad * 2, ch - pad * 2
      local selected = i == g.sel
      local hov = okM and mx and mx >= x and mx <= x + w and my >= y and my <= y + h
      if hov then g.hover = i end
      local pop = selected and (1 + 0.03 * (0.5 + 0.5 * sin(now * 5))) or 1
      local ex, ey = (pop - 1) * w / 2, (pop - 1) * h / 2
      Sk.card(f, x - ex, y - ey, w + ex * 2, h + ey * 2, selected, it.locked or it.dim)
      -- the model
      local ts = min(w - 8, h - floor(34 * sc * (lay.textK or 1))) -- (build6: room for the bigger text)
      local c
      if it.thumb then local okT, cT = pcall(it.thumb, f, ts, selected or hov); c = okT and cT or nil -- build5: a whole blueprint's turntable (outpost/OutpostBpThumb)
      elseif it.ref then c = M.thumb(f, it.ref, it.scale, ts, selected or hov, it.locked) end
      if c then
        G.setColor(1, 1, 1, (it.dim and not it.locked) and 0.55 or 1)
        G.draw(c, x + (w - ts) / 2, y + 2, 0, ts / c:getWidth(), ts / c:getHeight())
      elseif it.mat then
        local col = hexc(MATCOL[it.mat] or "#888888")
        local s2 = ts * 0.42
        G.setColor(col); G.circle("fill", x + w / 2, y + ts / 2, s2); G.setColor(1, 1, 1, 0.35); G.circle("fill", x + w / 2 - s2 * 0.3, y + ts / 2 - s2 * 0.35, s2 * 0.35)
      elseif it.icon then Sk.text(f, it.icon, x, y + ts / 2 - 10 * sc, { scale = sc * 1.6, align = "center", w = w, color = Sk.COL.gold }) end
      G.setColor(1, 1, 1, 1)
      if it.locked then
        G.setColor(0, 0, 0, 0.45); G.rectangle("fill", x + 4, y + 4, w - 8, ts - 4, 4, 4); G.setColor(1, 1, 1, 1)
        Sk.text(f, "LV " .. it.locked, x, y + ts / 2 - 8 * sc, { scale = sc * 1.1, align = "center", w = w, color = Sk.COL.gold })
      end
      if it.badge then Sk.text(f, it.badge, x + 4, y + 4, { scale = sc * 0.8, align = "right", w = w - 10, color = Sk.COL.gold }) end
      -- name + one line of facts
      local tk = lay.textK or 1 -- build6
      Sk.text(f, it.title, x + 4, y + h - floor(32 * sc * tk), { scale = sc * 0.78 * tk, align = "center", w = w - 8, fit = true, color = it.locked and Sk.COL.dim or Sk.COL.text })
      local fx = x + 6
      local fy = y + h - floor(16 * sc * tk)
      for _, inf in ipairs(it.info or {}) do
        if fx > x + w - 20 * sc then break end
        if inf.kind == "cost" then fx = fx + M.costChip(f, inf.id, inf.n, inf.have, fx, fy, sc * 0.85)
        else Sk.text(f, inf.text, fx, fy, { scale = sc * 0.72 * tk, color = inf.col or Sk.COL.dim }); fx = fx + Sk.width(f, inf.text, sc * 0.72 * tk) + 6 end
      end
      local hit = { x, y, w, h, card = i }
      g.hits[#g.hits + 1] = hit
    end
  end
  G.setScissor()
  if #list == 0 then Sk.text(f, g.empty or "Nothing here yet.", gr[1], gr[2] + 20 * sc, { scale = sc, align = "center", w = gr[3], color = Sk.COL.dim }) end
  -- scroll marks
  local totalRows = math.ceil(#list / cols)
  if totalRows > lay.rows then
    local bx = gr[1] + gr[3] - 4
    local k = lay.rows / totalRows
    G.setColor(1, 1, 1, 0.25); G.rectangle("fill", bx, gr[2], 3, gr[4])
    G.setColor(Sk.COL.gold); G.rectangle("fill", bx, gr[2] + gr[4] * g.scroll / totalRows, 3, max(8, gr[4] * k))
    G.setColor(1, 1, 1, 1)
  end
  -- the DETAIL panel: the selected card enlarged
  local it = list[g.sel]
  local d = lay.det
  if d and it then
    Sk.window(f, d[1], d[2], d[3], d[4], now - (g.t0 or 0))
    local x, y, w, h = d[1] + 10 * sc, d[2] + 10 * sc, d[3] - 20 * sc, d[4] - 20 * sc
    local big = min(w * (d[3] > d[4] and 0.42 or 1), h * (d[3] > d[4] and 1 or 0.48))
    if d[3] > d[4] then big = min(h - 8, w * 0.4) end
    local c = it.ref and M.thumb(f, it.ref, it.scale, big, true, it.locked)
    if it.thumb then local okT, cT = pcall(it.thumb, f, big, true, true); c = okT and cT or nil end -- build5: the blueprint's big 3D turntable
    local tx, ty = x, y
    if c then G.setColor(1, 1, 1, 1); G.draw(c, x, y, 0, big / c:getWidth(), big / c:getHeight()) end
    if d[3] > d[4] then tx = x + big + 10 * sc else ty = y + big + 6 * sc end
    local tw = x + w - tx
    Sk.text(f, it.title, tx, ty, { scale = sc * 1.0, color = Sk.COL.gold, w = tw, fit = true })
    ty = ty + Sk.lineH(f, sc) + 2
    for _, l in ipairs(it.detail or {}) do
      for _, wl in ipairs(Sk.wrap(f, l, tw, sc * 0.8)) do
        if ty > y + h - 40 * sc then break end
        Sk.text(f, wl, tx, ty, { scale = sc * 0.8, color = Sk.COL.text }); ty = ty + Sk.lineH(f, sc * 0.8) + 1
      end
    end
    local fx = tx
    for _, inf in ipairs(it.info or {}) do if inf.kind == "cost" and ty < y + h - 34 * sc then fx = fx + M.costChip(f, inf.id, inf.n, inf.have, fx, ty, sc) end end
    if it.action then
      local bw, bh = min(tw, floor(150 * sc)), floor(30 * sc)
      local rr = Sk.button(f, x + w - bw, y + h - bh, bw, bh, it.action.label, sc, it.action.ok, not it.action.ok)
      rr.act = true
      g.hits[#g.hits + 1] = rr
      if g.focusBtn then Sk.hand(f, x + w - bw - 2, y + h - bh / 2, sc) end
      if it.action2 then local bw2 = min(floor(tw * 0.4), floor(110 * sc)); local r2 = Sk.button(f, x + w - bw - bw2 - 8 * sc, y + h - bh, bw2, bh, it.action2.label, sc * 0.85, false); r2.act2 = true; g.hits[#g.hits + 1] = r2 end -- build5: a second, smaller action (REPORT)
    end
  elseif it and not d then
    -- compact: the selected card's name and action on one line under the grid
  end
  -- the pointing hand at the selected card
  local srow, scol = floor((g.sel - 1) / cols) - g.scroll, (g.sel - 1) % cols
  if it and srow >= 0 and srow < lay.rows then Sk.hand(f, gr[1] + scol * cw + pad + 2, gr[2] + srow * ch + ch * 0.35, sc) end
end

-- ---- input ---------------------------------------------------------------------------------------------------------------------
local function moveSel(g, f, d)
  local n = #(g.cur or {})
  if n == 0 then return end
  local s = max(1, min(n, g.sel + d))
  if s ~= g.sel then g.sel = s; Sk.sound(f, "cursor") end
end
local function chipStep(g, f, d) g.chip = (g.chip - 1 + d) % #g.chips + 1; g.sel, g.scroll = 1, 0; Sk.sound(f, "cursor") end
M.chipStep = chipStep
-- the selected card's action -> true when something happened
function M.act(g, f)
  local it = M.selected(g)
  if not it then return false end
  if it.action and it.action.fn and it.action.ok ~= false then M.stats.acts = M.stats.acts + 1; Sk.sound(f, "decide"); it.action.fn(f, it); return true end
  Sk.sound(f, "refuse")
  return false
end
local LETTER = "abcdefghijklmnopqrstuvwxyz0123456789"
function M.key(g, f, k, ctrl)
  if g.searching then
    if k == "return" or k == "kpenter" or k == "escape" then g.searching = false; if k == "escape" then g.search = "" end
    elseif k == "backspace" then g.search = g.search:sub(1, -2)
    elseif k == "space" then g.search = g.search .. " "
    elseif #k == 1 and LETTER:find(k, 1, true) then g.search = g.search .. k end
    g.sel, g.scroll = 1, 0
    return true
  end
  local cols = (g.lay and g.lay.cols) or 4
  if k == "/" or (ctrl and k == "f") then g.searching = true; return true end
  if k == "left" or k == "a" then moveSel(g, f, -1) elseif k == "right" or k == "d" then moveSel(g, f, 1)
  elseif k == "up" or k == "w" then moveSel(g, f, -cols) elseif k == "down" or k == "s" then moveSel(g, f, cols)
  elseif k == "q" then chipStep(g, f, -1) elseif k == "e" or k == "tab" then chipStep(g, f, 1)
  elseif k == "pageup" then moveSel(g, f, -cols * 3) elseif k == "pagedown" then moveSel(g, f, cols * 3)
  elseif k == "return" or k == "space" or k == "kpenter" or k == "z" then M.act(g, f)
  elseif k == "r" and M.selected(g) and M.selected(g).action2 then Sk.sound(f, "decide"); pcall(M.selected(g).action2.fn, f, M.selected(g)) -- build5: R = the second action
  else return false end
  return true
end
function M.pad(g, f, b)
  local cols = (g.lay and g.lay.cols) or 4
  if b == "dpleft" then moveSel(g, f, -1) elseif b == "dpright" then moveSel(g, f, 1)
  elseif b == "dpup" then moveSel(g, f, -cols) elseif b == "dpdown" then moveSel(g, f, cols)
  elseif b == "leftshoulder" then chipStep(g, f, -1) elseif b == "rightshoulder" then chipStep(g, f, 1)
  elseif b == "a" then M.act(g, f)
  elseif b == "back" and M.selected(g) and M.selected(g).action2 then Sk.sound(f, "decide"); pcall(M.selected(g).action2.fn, f, M.selected(g)) -- build5: BACK / SELECT = the second action
  else return false end
  return true
end
-- a stick on the grid (repeat-limited by the caller)
function M.stick(g, f, dx, dy)
  local cols = (g.lay and g.lay.cols) or 4
  if abs(dx) > abs(dy) then moveSel(g, f, dx > 0 and 1 or -1) else moveSel(g, f, dy > 0 and cols or -cols) end
end
local function inR(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
-- a press (touch or mouse) -> taken
function M.press(g, f, x, y, id)
  for _, h in ipairs(g.hits or {}) do
    if inR(h, x, y) then
      if h.chip then g.chip = h.chip; g.sel, g.scroll = 1, 0; Sk.sound(f, "cursor")
      elseif h.search and (id == "touch" or (id ~= "mouse" and (function() local ok, d = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end); return ok and d == "touch" end)())) then require("src.colosseum.plus.outpost.OutpostOsk").open("SEARCH", g.search or "", 24, function(t) if t then g.search = t:lower(); g.sel, g.scroll = 1, 0 end end) -- build5: a finger has no keyboard: the on-screen one
      elseif h.search then g.searching = not g.searching
      elseif h.act then M.act(g, f)
      elseif h.act2 then local it2 = M.selected(g); if it2 and it2.action2 then Sk.sound(f, "decide"); pcall(it2.action2.fn, f, it2) end -- build5
      elseif h.card then
        g.drag = { y0 = y, s0 = g.scroll, card = h.card, moved = false, id = id }
        return true
      end
      return true
    end
  end
  if g.lay and inR(g.lay.grid, x, y) then g.drag = { y0 = y, s0 = g.scroll, moved = false, id = id }; return true end
  return false
end
function M.moved(g, f, x, y, id)
  local d = g.drag
  if not d then return false end
  if abs(y - d.y0) > 10 then
    d.moved = true
    local ch = (g.lay and g.lay.ch) or 100
    g.scroll = max(0, d.s0 - floor((y - d.y0) / ch + 0.5))
  end
  return true
end
function M.released(g, f, x, y, id)
  local d = g.drag
  g.drag = nil
  if not d then return false end
  if not d.moved and d.card then
    if g.sel == d.card then M.act(g, f) else g.sel = d.card; Sk.sound(f, "cursor") end
  end
  return true
end
function M.wheel(g, f, dy)
  local cols = (g.lay and g.lay.cols) or 4
  moveSel(g, f, dy > 0 and -cols or cols)
  return true
end

return M
