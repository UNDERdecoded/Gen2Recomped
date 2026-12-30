-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- OUTPOST-CRAFT-1 (tag "-- ocraft1"): the SUPPLIES tab of the OUTPOST menu (rules and recipes: outpost/OutpostGoods1).
--   * a tab of its own beside CRAFT, a chip per kind: POKe BALLS, MEDICINE, FIELD, BATTLE, TMS, TOMES, KEY ITEMS; the same
--     recipes are left out of the CRAFT tab (they would bury the building kits) and show in the UNLOCK tab by level.
--   * how many: x1 / x5 / MAX in SUPPLIES and CRAFT, the button beside CRAFT (tap / click), R on the keyboard, Y or BACK on a
--     pad. The costs shown are for that many; CRAFT x<n> is what will really be made.
--   * TOMES: the whole chain - the BLANK TOME and the SUMMONING SIGNAL (WORKBENCH), then each boss's tome with what its
--     inscription takes, what is missing and where it is done. Inscribing itself stays at the signal / a roadside altar.
--   * the icons are drawn here in code (our own pictures).

local G = require("src.colosseum.plus.outpost.OutpostGoods1")

local M = {}
M.TAB = "SUPPLIES"
M.AMOUNTS = { 1, 5, "MAX" }
M.stats = { crafts = 0, cycles = 0, icons = 0 }

local floor, max, min, sin, cos, pi = math.floor, math.max, math.min, math.sin, math.cos, math.pi

local function OM() return require("src.colosseum.plus.outpost.OutpostMenu") end
local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function S() return require("src.colosseum.plus.outpost.OutpostState") end
local function D() return require("src.colosseum.plus.outpost.OutpostData") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local GREEN, RED, GOLD, DIM = { 0.45, 1, 0.45, 1 }, { 1, 0.42, 0.36, 1 }, { 1, 0.86, 0.35, 1 }, { 0.66, 0.74, 0.72, 1 }

-- ---- how many -----------------------------------------------------------------------------------------------------------------
function M.amount(m) return M.AMOUNTS[(m and m.qty) or 1] or 1 end
function M.cycle(f)
  local m = OM().m
  if not m then return end
  m.qty = ((m.qty or 1) % #M.AMOUNTS) + 1
  M.stats.cycles = M.stats.cycles + 1
  for _, g in pairs(OM().grids or {}) do g.dirty = true end
  sound(f, 0x44)
end
-- the crafts one press makes now: the amount asked for, held to the material and the room (0 = none)
function M.plan(o, r, m)
  local most = G.most(o, r)
  local want = M.amount(m)
  if G.once(r) then want = 1 end
  return want == "MAX" and most or min(want, most), most, want
end

-- make it: the menu's own craft with an amount (event, pose, float, toast)
function M.make(f, r, bench)
  local o = OP().state()
  local n = max(1, (M.plan(o, r, OM().m)))
  local ok, why, made = G.craft(o, r, { bench = bench }, n)
  if not ok then
    sound(f, 0x47)
    local t = G.whyText(r, why)
    if t then pcall(function() OP().session():toast(t, 2.5) end) end
    return false, why
  end
  M.stats.crafts = M.stats.crafts + made
  local st, name, out = OM().stats, OP().matName(r.out[1]), (r.out[2] or 1) * made
  st.crafts = st.crafts + made
  OP().stats.crafts = OP().stats.crafts + made
  OP().store().dirty = true
  sound(f, 0x3CA)
  pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").event(o, "craft", r.id, made) end)
  pcall(function() require("src.colosseum.plus.outpost.OutpostTools").craftPose(f) end)
  pcall(function() local p = f.player; OP().float(p.x, p.y + 24, p.z, ("MADE: %s%s"):format(name, out > 1 and (" x" .. out) or ""), { 0.6, 1, 0.9 }) end)
  pcall(function()
    local ref, scl = OM().previewRef(r)
    local mm = OM().MAT_MODEL[r.out[1]]
    if not ref and mm then ref, scl = mm[1], mm[2] end
    local spent = {}
    for id, k in pairs(r.need or {}) do spent[id] = k * made end
    require("src.colosseum.plus.outpost.OutpostMade1").push("made", name, spent, { ref = ref, scale = scl, mat = r.out[1], goods = r.icon, n = out, sound = false })
  end)
  return true, nil, made
end

-- ---- the cards ----------------------------------------------------------------------------------------------------------------------
local function costs(o, need, n)
  local keys, info = {}, {}
  for k in pairs(need or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do info[#info + 1] = { kind = "cost", id = k, n = need[k] * n, have = S().count(o, k) } end
  return info
end
-- the action and the amount button of a recipe's card
local function buttons(f, it, o, r, bench, m)
  local can, why = S().canCraft(o, r, { bench = bench })
  local n, most, want = M.plan(o, r, m)
  local show = max(1, (want == "MAX") and n or want)
  it.info = costs(o, r.need, show)
  it.action = { label = n > 1 and ("CRAFT x%d"):format(n) or "CRAFT", ok = can, fn = function(ff) M.make(ff, r, bench) end }
  if not G.once(r) then it.action2 = { label = "AMOUNT " .. (want == "MAX" and "MAX" or ("x" .. want)), fn = function(ff) M.cycle(ff) end } end
  return can, why, most
end

function M.card(f, r, o, bench, m)
  local it = { title = OP().matName(r.out[1]), detail = { r.desc }, iconKind = "goods", goods = r.icon, cat = r.goods, id = r.id }
  if r.tm then local mv = G.tmLabel(r.tm); if mv then it.title = it.title .. " " .. mv end end
  local n = r.out[2] or 1
  if n > 1 then it.title = it.title .. " x" .. n end
  local can, why = buttons(f, it, o, r, bench, m)
  local have = S().count(o, r.out[1])
  if have > 0 and not G.once(r) then it.badge = "HAVE " .. have end
  local lvl = S().recipeLevel(r)
  if not S().unlocked(o, r) then
    it.locked = lvl
    it.detail[#it.detail + 1] = ("Opens at BUILDER LEVEL %d (or sooner with a BLUEPRINT TOKEN, UNLOCK tab)."):format(lvl)
  end
  it.dim = not can
  if why == "have" then
    it.info = { { kind = "text", text = "OWNED", col = GREEN } }
    it.action.label = "OWNED"
  elseif not it.locked then
    local t = G.whyText(r, why)
    if t then it.detail[#it.detail + 1] = t end
  end
  if not bench then it.detail[#it.detail + 1] = "MADE AT A WORKBENCH" end
  return it
end

-- the summoning tomes: what is held, what an inscription takes, where
function M.tomeCards(f, o, bench, m)
  local out = {}
  local ok, SD = pcall(require, "src.colosseum.plus.summon.SummonData")
  if not ok then return out end
  local DD = D()
  local blank = DD.RECIPE[SD.BLANK]
  if blank then
    local it = M.card(f, { id = blank.id, at = blank.at, need = blank.need, out = blank.out, goods = "TOMES", icon = { "book", "#c8b890" },
      desc = "STEP 1. An empty book. Inscribe it at a SUMMONING SIGNAL or a ROADSIDE ALTAR to turn it into a boss's tome." }, o, bench, m)
    out[#out + 1] = it
  end
  local sig = DD.RECIPE[SD.SIGNAL_RECIPE.id]
  if sig then
    local it = M.card(f, { id = sig.id, at = sig.at, need = sig.need, out = sig.out, goods = "TOMES", desc = "STEP 2. Place it in your outpost: tomes are inscribed and bosses are called there." }, o, bench, m)
    it.ref, it.scale, it.iconKind = SD.SIGNAL_BUILD.piece, SD.SIGNAL_BUILD.scale or 1, nil
    out[#out + 1] = it
  end
  local okR, rec = pcall(function() return require("src.colosseum.plus.summon.SummonField").record() end)
  rec = okR and rec or nil
  for _, s in ipairs(SD.SUMMONS) do
    local known = rec and (rec.tomes[s.id] or 0) > 0
    local it = { title = "TOME OF " .. s.name, iconKind = "goods", goods = { "book", known and "#b04848" or "#6a6058", true }, cat = "TOMES", id = "tome_" .. s.id, info = {}, detail = {} }
    if known then
      it.info[1] = { kind = "text", text = "YOU HAVE IT", col = GREEN }
      local best = rec.best and rec.best[s.id] or 0
      it.detail = { ("%s. A tome is kept: only the offering is used up when you summon."):format(s.types),
        best > 0 and ("BEST WIN: TIER %s"):format(({ "I", "II", "III" })[best] or best) or "NOT BEATEN YET" }
      it.action = { label = "OWNED", ok = false }
    else
      local c = SD.inscription(s)
      local need = {}
      for id, n in pairs(c.items) do need["i:" .. id] = n end
      for id, n in pairs(c.mats) do need[id] = n end
      it.info = costs(o, need, 1)
      it.detail = { s.types .. ".", "STEP 3. Open INSCRIBE at a SUMMONING SIGNAL in your outpost, or at a ROADSIDE ALTAR on the first three roads, with these in your bag." }
      it.dim = not S().has(o, need)
      it.action = { label = it.dim and "NOT READY" or "GO TO A SIGNAL", ok = false }
    end
    out[#out + 1] = it
  end
  return out
end

-- every card of the tab (chip = one kind | "ALL"): what can be made first, then short of something, then locked by level
function M.items(f, chip)
  local m = OM().m or {}
  local o = OP().state()
  local bench = m.bench or OM().atBench(f)
  local out = {}
  pcall(G.scanTms)
  local list = {}
  for _, r in ipairs(D().RECIPES) do if r.goods then list[#list + 1] = r end end
  for _, r in ipairs(G.tmRecipes()) do list[#list + 1] = r end
  for _, r in ipairs(list) do if chip == "ALL" or not chip or chip == r.goods then out[#out + 1] = M.card(f, r, o, bench, m) end end
  if chip == "ALL" or not chip or chip == "TOMES" then for _, it in ipairs(M.tomeCards(f, o, bench, m)) do out[#out + 1] = it end end
  local function rank(it) return it.locked and 3 or ((it.action and it.action.ok) and 0 or 2) end
  for i, it in ipairs(out) do it._ord = i end
  if chip ~= "TOMES" then
    table.sort(out, function(a, b)
      local ra, rb = rank(a), rank(b)
      if ra ~= rb then return ra < rb end
      if (a.locked or 0) ~= (b.locked or 0) then return (a.locked or 0) < (b.locked or 0) end
      return a._ord < b._ord
    end)
  end
  if chip == "TMS" then
    local n = 0
    for _ in pairs(G.tms()) do n = n + 1 end
    table.insert(out, { title = "TMS YOU HAVE HELD", iconKind = "ring", ringText = tostring(n), frac = n / (G.TM_LAST - G.TM_FIRST + 1), info = { { kind = "text", text = ("%d / %d"):format(n, G.TM_LAST - G.TM_FIRST + 1) } },
      detail = { "A TM can be recorded once you have held it: found, bought or won. One you have never held can't be made." } })
  end
  return out
end

-- ---- icons (our own, drawn in code) --------------------------------------------------------------------------------------------------
local function hex(h, k)
  local r, g, b = tostring(h or "#888888"):match("#(%x%x)(%x%x)(%x%x)")
  k = k or 1
  return min(1, tonumber(r or "88", 16) / 255 * k), min(1, tonumber(g or "88", 16) / 255 * k), min(1, tonumber(b or "88", 16) / 255 * k), 1
end
M.DRAW = {
  ball = function(g, r, a, b, band)
    g.setColor(hex(a)); g.arc("fill", 0, 0, r, pi, 2 * pi)
    g.setColor(hex(b)); g.arc("fill", 0, 0, r, 0, pi)
    if band then g.setColor(hex(band)); g.setLineWidth(r * 0.16); g.arc("line", "open", 0, 0, r * 0.72, pi * 1.15, pi * 1.85) end
    g.setColor(0.08, 0.08, 0.1, 1); g.setLineWidth(max(1, r * 0.1)); g.circle("line", 0, 0, r); g.line(-r, 0, r, 0)
    g.circle("fill", 0, 0, r * 0.3); g.setColor(0.96, 0.96, 0.96, 1); g.circle("fill", 0, 0, r * 0.19)
    g.setColor(1, 1, 1, 0.4); g.circle("fill", -r * 0.42, -r * 0.5, r * 0.15)
  end,
  spray = function(g, r, a)
    g.setColor(hex(a)); g.rectangle("fill", -r * 0.5, -r * 0.3, r, r * 1.3, r * 0.2, r * 0.2)
    g.setColor(hex(a, 0.7)); g.rectangle("fill", -r * 0.3, -r * 0.62, r * 0.6, r * 0.36)
    g.setColor(0.9, 0.92, 0.94, 1); g.rectangle("fill", -r * 0.42, -r * 0.98, r * 0.95, r * 0.36, r * 0.08, r * 0.08)
    g.rectangle("fill", -r * 0.36, r * 0.1, r * 0.72, r * 0.5, r * 0.06, r * 0.06)
    g.setColor(hex(a)); g.rectangle("fill", -r * 0.08, r * 0.17, r * 0.16, r * 0.36); g.rectangle("fill", -r * 0.18, r * 0.27, r * 0.36, r * 0.16)
    g.setColor(1, 1, 1, 0.3); g.rectangle("fill", -r * 0.42, -r * 0.2, r * 0.12, r * 1.05, r * 0.05, r * 0.05)
  end,
  vial = function(g, r, a)
    g.setColor(0.85, 0.9, 0.94, 1); g.polygon("fill", -r * 0.22, -r * 0.85, r * 0.22, -r * 0.85, r * 0.22, -r * 0.3, r * 0.7, r * 0.9, -r * 0.7, r * 0.9, -r * 0.22, -r * 0.3)
    g.setColor(hex(a)); g.polygon("fill", -r * 0.4, r * 0.2, r * 0.4, r * 0.2, r * 0.62, r * 0.8, -r * 0.62, r * 0.8)
    g.setColor(0.5, 0.36, 0.22, 1); g.rectangle("fill", -r * 0.28, -r * 1.02, r * 0.56, r * 0.24, r * 0.06, r * 0.06)
    g.setColor(1, 1, 1, 0.55); g.circle("fill", -r * 0.15, r * 0.5, r * 0.09); g.circle("fill", r * 0.18, r * 0.38, r * 0.06)
  end,
  gem = function(g, r, a)
    g.setColor(hex(a)); g.polygon("fill", 0, -r, r * 0.8, -r * 0.2, 0, r, -r * 0.8, -r * 0.2)
    g.setColor(hex(a, 0.75)); g.polygon("fill", 0, -r * 0.2, r * 0.8, -r * 0.2, 0, r)
    g.setColor(hex(a, 1.35)); g.polygon("fill", 0, -r, 0, -r * 0.2, -r * 0.8, -r * 0.2)
  end,
  rope = function(g, r, a)
    g.setLineWidth(r * 0.2)
    for i = 0, 3 do g.setColor(hex(a, 1 - i * 0.12)); g.ellipse("line", 0, r * (0.55 - i * 0.34), r * 0.82, r * 0.34) end
  end,
  disc = function(g, r, a)
    g.setColor(hex(a)); g.circle("fill", 0, 0, r)
    g.setColor(1, 1, 1, 0.28); g.arc("fill", 0, 0, r * 0.96, -pi * 0.75, -pi * 0.5); g.arc("fill", 0, 0, r * 0.96, pi * 0.25, pi * 0.5)
    g.setColor(hex(a, 0.6)); g.setLineWidth(max(1, r * 0.05)); g.circle("line", 0, 0, r); g.circle("line", 0, 0, r * 0.62)
    g.setColor(0.9, 0.92, 0.94, 1); g.circle("fill", 0, 0, r * 0.34); g.setColor(0.08, 0.1, 0.12, 1); g.circle("fill", 0, 0, r * 0.13)
  end,
  book = function(g, r, a, mark)
    g.setColor(hex(a, 0.6)); g.rectangle("fill", -r * 0.72, -r * 0.9, r * 1.5, r * 1.8, r * 0.1, r * 0.1)
    g.setColor(0.94, 0.91, 0.8, 1); g.rectangle("fill", -r * 0.6, -r * 0.8, r * 1.32, r * 1.6)
    g.setColor(hex(a)); g.rectangle("fill", -r * 0.8, -r * 0.94, r * 1.42, r * 1.8, r * 0.1, r * 0.1)
    g.setColor(hex(a, 0.7)); g.rectangle("fill", -r * 0.8, -r * 0.94, r * 0.24, r * 1.8, r * 0.08, r * 0.08)
    if mark then
      g.setColor(0.95, 0.8, 0.4, 1); g.setLineWidth(max(1, r * 0.08)); g.circle("line", r * 0.04, -r * 0.04, r * 0.4)
      g.polygon("line", r * 0.04, -r * 0.36, r * 0.32, r * 0.14, -r * 0.24, r * 0.14)
    end
  end,
  satchel = function(g, r, a)
    g.setColor(hex(a, 0.6)); g.setLineWidth(r * 0.13); g.arc("line", "open", 0, -r * 0.2, r * 0.75, pi * 1.05, pi * 1.95)
    g.setColor(hex(a)); g.rectangle("fill", -r * 0.85, -r * 0.35, r * 1.7, r * 1.25, r * 0.22, r * 0.22)
    g.setColor(hex(a, 0.75)); g.polygon("fill", -r * 0.85, -r * 0.3, r * 0.85, -r * 0.3, r * 0.5, r * 0.3, -r * 0.5, r * 0.3)
    g.setColor(0.95, 0.84, 0.45, 1); g.rectangle("fill", -r * 0.12, r * 0.18, r * 0.24, r * 0.26)
    g.setColor(0.4, 0.7, 0.35, 1); g.ellipse("fill", r * 0.42, -r * 0.5, r * 0.14, r * 0.3)
  end,
  bench = function(g, r, a)
    g.setColor(hex(a, 0.65)); g.setLineWidth(r * 0.13); g.line(-r * 0.7, r * 0.85, r * 0.1, -r * 0.05); g.line(r * 0.7, r * 0.85, -r * 0.1, -r * 0.05)
    g.setColor(hex(a)); g.rectangle("fill", -r, -r * 0.3, r * 2, r * 0.3, r * 0.05, r * 0.05)
    g.setColor(0.6, 0.64, 0.68, 1); g.rectangle("fill", -r * 0.15, -r * 0.8, r * 0.62, r * 0.26, r * 0.04, r * 0.04)
    g.setColor(0.5, 0.34, 0.2, 1); g.rectangle("fill", r * 0.08, -r * 0.56, r * 0.13, r * 0.28)
  end,
  charm = function(g, r, a)
    g.setColor(0.85, 0.75, 0.5, 1); g.setLineWidth(r * 0.09); g.arc("line", "open", 0, -r * 0.55, r * 0.42, pi * 0.9, pi * 2.1)
    g.setColor(hex(a)); g.arc("fill", 0, -r * 0.02, r * 0.62, pi, 2 * pi); g.polygon("fill", -r * 0.62, -r * 0.04, r * 0.62, -r * 0.04, r * 0.82, r * 0.55, -r * 0.82, r * 0.55)
    g.setColor(hex(a, 0.7)); g.rectangle("fill", -r * 0.9, r * 0.5, r * 1.8, r * 0.16, r * 0.06, r * 0.06)
    g.setColor(0.95, 0.85, 0.5, 1); g.circle("fill", 0, r * 0.8, r * 0.17)
    g.setColor(1, 1, 1, 0.35); g.ellipse("fill", -r * 0.28, r * 0.05, r * 0.1, r * 0.3)
  end,
  coil = function(g, r, a)
    g.setColor(0.35, 0.4, 0.46, 1); g.rectangle("fill", -r * 0.75, r * 0.5, r * 1.5, r * 0.4, r * 0.08, r * 0.08)
    g.setLineWidth(r * 0.14)
    for i = 0, 3 do g.setColor(0.86, 0.55, 0.28, 1); g.ellipse("line", 0, r * (0.34 - i * 0.26), r * (0.55 - i * 0.06), r * 0.13) end
    local t = love.timer and love.timer.getTime() or 0
    g.setColor(hex(a)); g.circle("fill", 0, -r * 0.76, r * 0.19)
    local cr, cg, cb = hex(a)
    g.setColor(cr, cg, cb, 0.35 + 0.3 * sin(t * 4)); g.setLineWidth(max(1, r * 0.06)); g.circle("line", 0, -r * 0.76, r * 0.36)
  end,
}
function M.drawIcon(spec, cx, cy, r)
  local fn = spec and M.DRAW[spec[1]]
  if not fn then return false end
  local g = love.graphics
  g.push("all")
  g.translate(cx, cy)
  fn(g, r * 0.92, spec[2], spec[3], spec[4])
  g.pop()
  g.setColor(1, 1, 1, 1)
  M.stats.icons = M.stats.icons + 1
  return true
end

-- ---- install (each wrap once) ----------------------------------------------------------------------------------------------------------
function M.wrapCards(C)
  if not C or C._ocraft1 then return false end
  C._ocraft1 = true
  local oIcon, oName = C.drawIcon, C.matName
  C.drawIcon = function(f, kind, cx, cy, r, sc, it)
    if kind == "goods" then return M.drawIcon(it and it.goods, cx, cy, r) end
    return oIcon(f, kind, cx, cy, r, sc, it)
  end
  C.matName = function(id) return G.nameOf(id) or oName(id) end
  for _, r in ipairs(G.ITEMS) do C.MATCOL["i:" .. r.item] = r.icon[2] end -- (the cost swatches of the items a recipe takes)
  C.MATCOL.disc_blank = C.MATCOL.disc_blank or "#b8c4cc"
  C.MATCOL.tome_blank = C.MATCOL.tome_blank or "#c8b890"
  C.MATCOL["i:110"] = "#e8c040"
  return true
end

local function clean(t) return (tostring(t or ""):gsub("^%s+", ""):gsub("%s*%[WORKBENCH%]", "")) end
function M.wrapMenu(Menu)
  if not Menu or Menu._ocraft1 then return false end
  Menu._ocraft1 = true
  local at = #Menu.TABS + 1
  for i, t in ipairs(Menu.TABS) do if t == "CRAFT" then at = i + 1 end end
  table.insert(Menu.TABS, at, M.TAB)
  Menu.CARD_TABS[M.TAB] = true
  local ch = { { id = "ALL", label = "ALL" } }
  for _, c in ipairs(G.CATS) do ch[#ch + 1] = { id = c, label = c } end
  Menu.CHIPS[M.TAB] = ch
  -- the CRAFT tab keeps the building side
  local oRows, oItems, oBench, oPad = Menu.rows, Menu.cardItems, Menu.atBench, Menu.cardPad
  Menu.rows = function(f, ...)
    local rows = oRows(f, ...)
    local m = Menu.m
    if m and not m.panel and Menu.TABS[m.tab] == "CRAFT" then
      local out = {}
      for _, r in ipairs(rows) do if not (r.recipe and r.recipe.goods) then out[#out + 1] = r end end
      return out
    end
    return rows
  end
  Menu.cardItems = function(f, tab, chip, ...)
    if tab == M.TAB then return M.items(f, chip) end
    local out = oItems(f, tab, chip, ...)
    local m = Menu.m
    if tab == "CRAFT" and m then -- the amount on every kit and material (tools and bags are made one at a time)
      local by, o, bench = {}, OP().state(), m.bench or Menu.atBench(f)
      for _, r in ipairs(D().RECIPES) do
        if not r.goods and not G.once(r) and (r.at == "hand" or r.at == "bench") then by[clean(OP().matName(r.out[1]) .. ((r.out[2] or 1) > 1 and (" x" .. r.out[2]) or ""))] = r end
      end
      for _, it in ipairs(out) do
        local r = it.action and it.action.label == "CRAFT" and by[it.title]
        if r then
          local extra = {}
          for _, inf in ipairs(it.info or {}) do if inf.kind ~= "cost" then extra[#extra + 1] = inf end end
          buttons(f, it, o, r, bench, m)
          for _, e in ipairs(extra) do it.info[#it.info + 1] = e end
        end
      end
    end
    return out
  end
  Menu.atBench = function(f) return G.hasKey("field_bench") or oBench(f) end -- the FIELD WORKBENCH
  Menu.cardPad = function(f, b)
    local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]
    local tab = Menu.m and Menu.TABS[Menu.m.tab]
    if b == "y" and (tab == M.TAB or tab == "CRAFT") and not (K and K.active()) then M.cycle(f); return true end
    return oPad(f, b)
  end
  return true
end

function M.install()
  M.wrapCards(require("src.colosseum.plus.outpost.OutpostCards"))
  M.wrapMenu(OM())
  return true
end

return M
