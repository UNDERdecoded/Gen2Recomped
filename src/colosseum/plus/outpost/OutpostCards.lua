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
-- obuild2 (user 2026-12-28: "quite a bit of lag when opening the outpost menu and switching tabs"): the OUTPOST-BUILD-2 kit
-- measured the UNLOCK tab's first visit as ONE 732 ms frame - 29 new thumbnails (model + canvas + render each) in one draw -
-- and the CRAFT tab rebuilding its whole card list (the menu's rows) every frame (3-6 ms).
--   * THUMB_BUDGET2: inside a grid's draw, new thumbnails stop once THUMB_MS2 of that draw went on them (at least one a draw);
--     the others draw as their plain card for a frame or two and fill in over the next draws (M.stats.deferred);
--   * LIST_TTL2: a grid keeps its card list LIST_TTL2 s; an action (M.act), a chip change or g.dirty rebuilds it at once.
--   (Loading the card models ahead was tried and dropped: a disc piece's first cut loads its whole source room, 0.6-1.7 s on the
--   kit's box - ahead of time that froze the field instead; one such load a draw is what the budget allows.)
M.THUMB_BUDGET2 = true
M.THUMB_MS2 = 4
M.LIST_TTL2 = 0.25
M.stats.deferred, M.stats.listBuilds = 0, 0
local function clock() return love and love.timer and love.timer.getTime() or os.clock() end -- obuild2

function M.new(opts)
  local g = { chips = opts.chips or { { id = "all", label = "ALL" } }, chip = 1, sel = 1, scroll = 0, search = "", searching = false, items = opts.items, t0 = love and love.timer and love.timer.getTime() or 0, compact = opts.compact, id = opts.id }
  return g
end

-- the visible list (the chip's filter + the search)
function M.list(g, f)
  local chip = g.chips[g.chip] or g.chips[1]
  local cid = chip and chip.id or "all"
  local all
  local tl = clock()
  if M.LIST_TTL2 and g.lcache and not g.dirty and g.lchip == cid and tl - (g.lT or 0) < M.LIST_TTL2 then all = g.lcache -- obuild2: the kept list
  else all = g.items(cid, f) or {}; g.lcache, g.lchip, g.lT, g.dirty = all, cid, tl, nil; M.stats.listBuilds = M.stats.listBuilds + 1 end -- obuild2
  local q = g.search and g.search:lower() or ""
  if g.follow and q == "" then local t = g.follow; g.follow = nil; for i, it in ipairs(all) do if it.title == t then g.sel = i; break end end end -- build10
  if q == "" then g.cur = all; return all end
  g.follow = nil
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
  M.failedAt = M.failedAt or {} -- canvasleak1: a model that could not be made once (no memory just then) stayed a plain card for the whole session
  if m == false and love.timer.getTime() - (M.failedAt[k] or 0) > 15 then m = nil end
  if m == nil then
    local okW, w = pcall(function() return require("src.colosseum.plus.assets.PieceStore3").want(f, ref, scale or 1) end) -- obuild3: a disc piece still being cut by the worker: the plain card until it is there (no long frame)
    if okW and w == "pending" then M.stats.pending = (M.stats.pending or 0) + 1; return nil end
    local okS, s = pcall(function() return require("src.colosseum.plus.PlusBoot").active end)
    local content = okS and s and s.watcher and s.watcher.content
    local ok, mm = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, ref, scale or 1, content)
    m = (ok and mm and mm.mesh) and mm or false
    M.models[k] = m
    if not m then M.failedAt[k] = love.timer.getTime(); M.lastModelError = tostring(mm) end
  end
  return m or nil
end
-- build12: the eye distance that fits a box (its 8 corners, projected) in a square 36 deg view turned `ang`, looking down
-- `pitch` -> dist, the box's half-size
M.FIT_T = math.tan(math.rad(18)) * 0.92 -- (an 8 % margin)
function M.fitDist(bmin, bmax, ang, pitch)
  local cx, cy, cz = (bmin[1] + bmax[1]) / 2, (bmin[2] + bmax[2]) / 2, (bmin[3] + bmax[3]) / 2
  local cp, sp, ca, sa = math.cos(pitch), math.sin(pitch), math.cos(ang), math.sin(ang)
  local e = { sa * cp, sp, ca * cp }        -- toward the eye
  local rt = { ca, 0, -sa }                 -- screen right
  local up = { -sp * sa, cp, -sp * ca }     -- screen up
  local dist, half = 1, 0
  for i = 0, 7 do
    local d = { ((i % 2 == 0) and bmin[1] or bmax[1]) - cx, ((floor(i / 2) % 2 == 0) and bmin[2] or bmax[2]) - cy, ((floor(i / 4) == 0) and bmin[3] or bmax[3]) - cz }
    local xv = d[1] * rt[1] + d[3] * rt[3]
    local yv = d[1] * up[1] + d[2] * up[2] + d[3] * up[3]
    local zv = d[1] * e[1] + d[2] * e[2] + d[3] * e[3]
    dist = max(dist, zv + max(math.abs(xv), math.abs(yv)) / M.FIT_T)
    half = max(half, math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3]))
  end
  return dist + 1, half
end
-- render `ref` turned `ang` into canvas c (size px)
local function render(f, c, m, scale, ang, dark)
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local info = (m.piece and m.piece.info) or m.rec or {}
  local bmin, bmax = info.bmin or { -10, 0, -10 }, info.bmax or { 10, 20, 10 }
  local cx, cy, cz = (bmin[1] + bmax[1]) / 2, (bmin[2] + bmax[2]) / 2, (bmin[3] + bmax[3]) / 2
  -- build12 (tall thin models - the lantern post, the stair flight, tools - ran off the card's top and bottom): the
  -- distance fits the box's projected size at a fixed 19 deg look-down, whatever its shape and turn. The box is the mesh's
  -- own (a disc cut's info is already scaled; an original .glb ignores `scale`), so `scale` no longer enters.
  local pitch = math.rad(19)
  local cp, sp = math.cos(pitch), math.sin(pitch)
  local dist, r = M.fitDist(bmin, bmax, 0.7, pitch) -- (fitted at the card's resting turn; the spin keeps that distance)
  local ex, ez = cx + sin(ang) * dist * cp, cz + cos(ang) * dist * cp
  local view = MM.lookAt(ex, cy + dist * sp, ez, cx, cy, cz)
  local w, h = c:getWidth(), c:getHeight()
  local proj = MM.perspective(math.rad(36), w / h, 0.5, dist * 2 + r * 4 + 50)
  local lights = dark and { amb = { 0.02, 0.02, 0.03 }, inf = {} } or { amb = { 0.55, 0.55, 0.55 }, inf = { { 0.4, 0.7, 0.5, 0.78, 0.74, 0.66 } } }
  local ok, err = require("src.core.GfxStack").run(function() -- canvasleak1
    g.origin(); g.setScissor()
    g.setCanvas({ c, depth = true })
    g.clear(0, 0, 0, 0, true, 1)
    if dark then g.setColor(0.08, 0.08, 0.1, 1) else g.setColor(1, 1, 1, 1) end
    m.mesh:draw(MM.mul4(proj, view), { flipY = -1, texMatrix = true, view = view, lights = lights })
  end)
  if not ok then
    M.stats.drawFailed = (M.stats.drawFailed or 0) + 1; M.lastDrawError = tostring(err)
    if M.stats.drawFailed <= 3 then pcall(function() require("src.core.Logger").warn("outpost card: %s", M.lastDrawError) end) end
  end
end
-- the thumbnail canvas of a model (cached; spin = re-render now at the turning angle)
function M.thumb(f, ref, scale, size, spin, dark)
  if not ref or not love.graphics then return nil end
  size = max(32, floor(size))
  local key = ref .. "#" .. size .. (dark and "d" or "")
  local e = M.cache[key]
  local B = (not e) and M.THUMB_BUDGET2 and M.budget or nil -- obuild2: a new thumbnail inside a grid's draw counts against its budget
  if B and B.over then M.stats.deferred = M.stats.deferred + 1; return nil end
  local tb = B and clock()
  local function spent() if B then B.ms = B.ms + (clock() - tb) * 1000; B.n = B.n + 1; if B.ms >= M.THUMB_MS2 then B.over = true end end end -- obuild2
  local m = modelOf(f, ref, scale)
  if not m then spent(); return nil end
  if not e then
    local ok, c = pcall(love.graphics.newCanvas, size, size, { dpiscale = 1 })
    if not ok then return nil end
    e = { canvas = c }
    M.cache[key] = e
    M.order[#M.order + 1] = key
    if #M.order > M.THUMB_CAP then local old = table.remove(M.order, 1); local o = M.cache[old]; if o and o.canvas then pcall(o.canvas.release, o.canvas) end; M.cache[old] = nil end
    render(f, e.canvas, m, scale, 0.7, dark)
    M.stats.thumbs = M.stats.thumbs + 1
    spent() -- obuild2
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
  if not g.compact and (g.chipRows or 1) > 1 then gy = gy + (chipH + 2) * (g.chipRows - 1); if lay.det and wide then lay.det[2] = lay.det[2] + (chipH + 2) * (g.chipRows - 1); lay.det[4] = lay.det[4] - (chipH + 2) * (g.chipRows - 1) end end -- build10: the chips wrap to a second row (DECOR / TOOLS / MATERIALS were cut off)
  local gw = w - detW - (wide and 8 or 0)
  local gh = h - (gy - y) - detH - (detH > 0 and 6 or 0)
  local cw = floor((g.cardW or (g.compact and 96 or 124)) * sc) -- build6: a grid may ask for bigger cards (the HUB board: g.cardW)
  local cols = max(g.compact and 2 or 2, floor(gw / cw))
  cw = floor(gw / cols)
  local ch = floor(cw * (g.compact and 1.12 or (g.short and 1.0 or 1.18))) -- build10: g.short (a phone): flatter cards, two rows fit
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

-- build10 ("costs shown against what you have"): a cost's readable name, and the DETAIL panel's recipe table
function M.matName(id)
  id = tostring(id or "")
  local okD, D = pcall(require, "src.colosseum.plus.outpost.OutpostData")
  if okD and D then
    if D.MAT and D.MAT[id] then return D.MAT[id].name end
    if id:sub(1, 2) == "b:" and D.BUILD and D.BUILD[id:sub(3)] then return tostring(D.BUILD[id:sub(3)].name or id:sub(3)):upper() .. " KIT" end
    if id:sub(1, 2) == "t:" and D.TOOL and D.TOOL[id:sub(3)] then return tostring(D.TOOL[id:sub(3)].name or id:sub(3)):upper() end
  end
  return ((id:gsub("^[bt]:", "")):gsub("_", " "):upper())
end
-- rows: [swatch] NAME ........ have / need; then YOU HAVE EVERYTHING / "SHORT: n NAME" -> the next free y
function M.recipeRows(f, it, x, y, w, yMax, sc)
  local G = love.graphics
  local rows = {}
  for _, inf in ipairs(it.info or {}) do if inf.kind == "cost" then rows[#rows + 1] = inf end end
  if #rows == 0 then return y end
  local s = 0.8 * sc
  local lh = max(Sk.lineH(f, s) + 3, floor(14 * sc))
  if y + lh > yMax then return y end
  Sk.text(f, "NEEDS", x, y, { scale = s, color = Sk.COL.dim }); Sk.text(f, "HAVE / NEED", x, y, { scale = s, color = Sk.COL.dim, align = "right", w = w })
  y = y + lh
  local missing = {}
  for _, inf in ipairs(rows) do
    if y + lh > yMax then break end
    local short = inf.have ~= nil and inf.have < inf.n
    local sw = floor(11 * sc)
    local c = hexc(MATCOL[inf.id] or "#888888")
    G.setColor(c); G.rectangle("fill", x, y + 2, sw, sw, 2, 2); G.setColor(0, 0, 0, 0.6); G.rectangle("line", x, y + 2, sw, sw, 2, 2); G.setColor(1, 1, 1, 1)
    local hv = inf.have ~= nil and (tostring(inf.have) .. " / " .. tostring(inf.n)) or tostring(inf.n)
    local hw = Sk.width(f, hv, s)
    Sk.text(f, M.matName(inf.id), x + sw + 5, y, { scale = s, color = Sk.COL.text, w = w - sw - hw - 12, fit = true })
    Sk.text(f, hv, x, y, { scale = s, color = short and Sk.COL.red or Sk.COL.green, align = "right", w = w })
    if short then missing[#missing + 1] = (inf.n - inf.have) .. " " .. M.matName(inf.id) end
    y = y + lh
  end
  if y + lh <= yMax then
    local msg = #missing == 0 and "YOU HAVE EVERYTHING" or ("MISSING: " .. table.concat(missing, ", ")) -- ocraft1: was SHORT:
    for _, wl in ipairs(Sk.wrap(f, msg, w, s)) do
      if y + lh > yMax then break end
      Sk.text(f, wl, x, y, { scale = s, color = #missing == 0 and Sk.COL.green or Sk.COL.red }); y = y + lh
    end
  end
  return y
end

-- build10: drawn icons for the cards that are not items (BAG: the POKeMON to throw, the builder level)
function M.drawIcon(f, kind, cx, cy, r, sc, it)
  local G = love.graphics
  if kind == "ball" then
    G.setColor(0.95, 0.25, 0.2); G.arc("fill", cx, cy, r, math.pi, 2 * math.pi)
    G.setColor(0.96, 0.96, 0.96); G.arc("fill", cx, cy, r, 0, math.pi)
    G.setColor(0.08, 0.08, 0.08); G.setLineWidth(max(1, r * 0.09)); G.circle("line", cx, cy, r); G.line(cx - r, cy, cx + r, cy)
    G.setColor(0.96, 0.96, 0.96); G.circle("fill", cx, cy, r * 0.26); G.setColor(0.08, 0.08, 0.08); G.circle("line", cx, cy, r * 0.26)
    G.setColor(1, 1, 1, 0.35); G.circle("fill", cx - r * 0.4, cy - r * 0.45, r * 0.18)
  elseif kind == "level" then
    local k = max(0, min(1, (it and it.frac) or 0))
    G.setLineWidth(max(2, r * 0.16))
    G.setColor(0, 0, 0, 0.45); G.circle("line", cx, cy, r)
    G.setColor(Sk.COL.gold); if k > 0 then G.arc("line", "open", cx, cy, r, -math.pi / 2, -math.pi / 2 + k * 2 * math.pi, 40) end
    local ts = r / 16
    Sk.text(f, tostring((it and it.level) or "?"), cx - r, cy - Sk.lineH(f, ts) / 2, { scale = ts, align = "center", w = r * 2, color = Sk.COL.gold })
  elseif kind == "ring" then -- build12: a gauge ring with a short label (BASE power / pieces, MISSIONS progress)
    local k = max(0, min(1, (it and it.frac) or 0))
    G.setLineWidth(max(2, r * 0.18))
    G.setColor(0, 0, 0, 0.45); G.circle("line", cx, cy, r)
    if k >= 1 then G.setColor(Sk.COL.green) else G.setColor(Sk.COL.gold) end
    if k > 0 then G.arc("line", "open", cx, cy, r, -math.pi / 2, -math.pi / 2 + k * 2 * math.pi, 40) end
    local txt = tostring((it and it.ringText) or "")
    local ts = r / 16
    while ts > r / 40 and Sk.width(f, txt, ts) > r * 1.6 do ts = ts * 0.85 end
    Sk.text(f, txt, cx - r, cy - Sk.lineH(f, ts) / 2, { scale = ts, align = "center", w = r * 2, color = k >= 1 and Sk.COL.green or Sk.COL.gold })
  elseif kind == "net" then -- build12: a globe (ONLINE), lit when on
    local on = it and it.netOn
    G.setColor(on and 0.25 or 0.18, on and 0.55 or 0.22, on and 0.85 or 0.28, 1); G.circle("fill", cx, cy, r)
    G.setColor(on and 0.75 or 0.45, on and 0.95 or 0.5, on and 1 or 0.55, 1); G.setLineWidth(max(1, r * 0.07))
    G.circle("line", cx, cy, r); G.ellipse("line", cx, cy, r * 0.45, r); G.line(cx - r, cy, cx + r, cy)
    G.line(cx - r * 0.87, cy - r * 0.5, cx + r * 0.87, cy - r * 0.5); G.line(cx - r * 0.87, cy + r * 0.5, cx + r * 0.87, cy + r * 0.5)
    G.setColor(1, 1, 1, 0.25); G.circle("fill", cx - r * 0.4, cy - r * 0.45, r * 0.2)
  end
  G.setLineWidth(1); G.setColor(1, 1, 1, 1)
end

function M.draw(g, f, r, sc, now)
  local G = love.graphics
  now = now or love.timer.getTime()
  M.stats.draws = M.stats.draws + 1
  M.budget = M.THUMB_BUDGET2 and { ms = 0, n = 0 } or nil -- obuild2: this draw's new-thumbnail budget (cleared at its end)
  local list = M.list(g, f)
  if g.sel > #list then g.sel = max(1, #list) end
  do -- build10: how many chip rows the labels need (at most 2 beside the search box)
    local lim = r[3] - (g.compact and 0 or floor(150 * sc))
    local function count(k) local cx0, rows = r[1], 1; for _, c in ipairs(g.chips) do local w = floor(Sk.width(f, c.label, sc * k) + 18 * sc * k / 0.85); if cx0 + w > r[1] + lim then rows = rows + 1; cx0 = r[1] end; cx0 = cx0 + w + 3 end; return rows end
    g.chipK = 0.85
    local rows = count(0.85)
    if rows > 2 then g.chipK = 0.7; rows = count(0.7) end -- (a phone: smaller chip labels before any chip is lost)
    g.chipRows = min(rows, 2)
  end
  local lay = M.layout(g, r, sc)
  g.lay, g.hits = lay, {}
  -- chips (+ the search box)
  local cx = r[1]
  local cy = lay.chipY
  local chipsW = r[3] - (g.compact and 0 or floor(150 * sc))
  for i, c in ipairs(g.chips) do
    local ck = g.chipK or 0.85 -- build10
    local w = floor(Sk.width(f, c.label, sc * ck) + 18 * sc * ck / 0.85)
    if cx + w > r[1] + chipsW then cx = r[1]; cy = cy + lay.chipH + 2; if not g.compact and cy > lay.chipY + (lay.chipH + 2) * ((g.chipRows or 1) - 1) then break end end -- build10: up to chipRows rows
    local rr = Sk.button(f, cx, cy, w, lay.chipH, c.label, sc * ck, g.chip == i)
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
      elseif it.iconKind then M.drawIcon(f, it.iconKind, x + w / 2, y + 2 + ts / 2, ts * 0.36, sc, it) -- build10
      elseif it.icon then Sk.text(f, it.icon, x, y + ts / 2 - 10 * sc, { scale = sc * 1.6, align = "center", w = w, color = Sk.COL.gold }) end
      G.setColor(1, 1, 1, 1)
      if it.star then G.setColor(1, 0.86, 0.35, 1); require("src.colosseum.plus.outpost.OutpostPad2").star(G, x + 13 * sc, y + 13 * sc, 8 * sc); G.setColor(1, 1, 1, 1) end -- opad2: a favourite
      if it.locked then
        G.setColor(0, 0, 0, 0.45); G.rectangle("fill", x + 4, y + 4, w - 8, ts - 4, 4, 4); G.setColor(1, 1, 1, 1)
        Sk.text(f, "LV " .. it.locked, x, y + ts / 2 - 8 * sc, { scale = sc * 1.1, align = "center", w = w, color = Sk.COL.gold })
      end
      if it.badge then Sk.text(f, it.badge, x + 4, y + 4, { scale = sc * 0.8, align = "right", w = w - 10, color = Sk.COL.gold }) end
      -- name + one line of facts
      local tk = lay.textK or 1 -- build6
      do -- build10: a long name wraps to two lines (STONE FOUNDA.. / OPEN THE EDI.. were cut), the upper over a dark band
        local ns = sc * 0.78 * tk
        local ty = y + h - floor(32 * sc * tk)
        local wl = Sk.width(f, it.title or "", ns) > w - 8 and Sk.wrap(f, it.title, w - 8, ns * 0.92) or nil
        if wl and #wl >= 2 then
          local lh = Sk.lineH(f, ns * 0.92)
          G.setColor(0, 0, 0, 0.35); G.rectangle("fill", x + 3, ty - lh - 1, w - 6, lh + 2, 3, 3); G.setColor(1, 1, 1, 1)
          Sk.text(f, wl[1], x + 4, ty - lh, { scale = ns * 0.92, align = "center", w = w - 8, fit = true, color = it.locked and Sk.COL.dim or Sk.COL.text })
          Sk.text(f, table.concat(wl, " ", 2), x + 4, ty, { scale = ns * 0.92, align = "center", w = w - 8, fit = true, color = it.locked and Sk.COL.dim or Sk.COL.text })
        else
          Sk.text(f, it.title, x + 4, ty, { scale = ns, align = "center", w = w - 8, fit = true, color = it.locked and Sk.COL.dim or Sk.COL.text })
        end
      end
      local fx = x + 6
      local fy = y + h - floor(16 * sc * tk)
      for _, inf in ipairs(it.info or {}) do
        if fx > x + w - 20 * sc then break end
        if inf.kind == "cost" then fx = fx + M.costChip(f, inf.id, inf.n, inf.have, fx, fy, sc * 0.85)
        elseif inf.kind == "bar" then -- build12: a progress bar (BASE jobs, MISSIONS)
          local bw, bh = floor(min(w * 0.42, 48 * sc)), max(4, floor(6 * sc))
          local by = fy + floor(4 * sc)
          G.setColor(0, 0, 0, 0.55); G.rectangle("fill", fx, by, bw, bh, 2, 2)
          G.setColor(Sk.COL.gold); G.rectangle("fill", fx, by, bw * max(0, min(1, inf.frac or 0)), bh, 2, 2)
          G.setColor(1, 1, 1, 1); fx = fx + bw + 6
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
    local side = d[3] > d[4] * 1.4 -- build10: side by side only on a clearly wide panel (the phone's near-square one squeezed the text into a thin column)
    local big = side and min(h - 8, w * 0.4) or min(w, h * (g.short and 0.4 or 0.48))
    local ox = side and 0 or floor((w - big) / 2) -- build10: centred above the text
    local c = it.ref and M.thumb(f, it.ref, it.scale, big, true, it.locked)
    if it.thumb then local okT, cT = pcall(it.thumb, f, big, true, true); c = okT and cT or nil end -- build5: the blueprint's big 3D turntable
    local tx, ty = x, y
    if c then G.setColor(1, 1, 1, 1); G.draw(c, x + ox, y, 0, big / c:getWidth(), big / c:getHeight())
    elseif it.iconKind then M.drawIcon(f, it.iconKind, x + ox + big / 2, y + big / 2, big * 0.32, sc, it) -- build10: the panel was empty above the text
    elseif it.mat then local col = hexc(MATCOL[it.mat] or "#888888"); G.setColor(col); G.circle("fill", x + ox + big / 2, y + big / 2, big * 0.3); G.setColor(1, 1, 1, 1) end
    if side then tx = x + big + 10 * sc else ty = y + big + 6 * sc end
    local tw = x + w - tx
    Sk.text(f, it.title, tx, ty, { scale = sc * 1.0, color = Sk.COL.gold, w = tw, fit = true })
    ty = ty + Sk.lineH(f, sc) + 2
    for _, l in ipairs(it.detail or {}) do
      for _, wl in ipairs(Sk.wrap(f, l, tw, sc * 0.8)) do
        if ty > y + h - 40 * sc then break end
        Sk.text(f, wl, tx, ty, { scale = sc * 0.8, color = Sk.COL.text }); ty = ty + Sk.lineH(f, sc * 0.8) + 1
      end
    end
    ty = M.recipeRows(f, it, tx, ty, tw, y + h - (it.action and 34 or 4) * sc, sc) -- build10: the costs as a table: NAME  have / need (red when short), and what is missing
    if it.action then
      local bw, bh = min(w, max(floor(150 * sc), floor(Sk.width(f, it.action.label, sc) + 24 * sc))), floor(30 * sc) -- build10: wide enough for its label (UNLOCK (1 TOKEN) was cut)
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
  M.budget = nil -- obuild2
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
  if it.action and it.action.fn and it.action.ok ~= false then M.stats.acts = M.stats.acts + 1; Sk.sound(f, "decide"); g.follow = it.title; g.dirty = true; it.action.fn(f, it); return true end -- obuild2: g.dirty (the kept list rebuilt next draw) -- build10: g.follow keeps the selection on this card when the sorted list re-orders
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
