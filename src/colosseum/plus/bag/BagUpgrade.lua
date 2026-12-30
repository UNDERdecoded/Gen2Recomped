-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-BAG-1 (tag "-- cpbag1", 2026-12-27): THE BAG UPGRADES (COLOSSEUM_PLUS.md "CPLUS-BAG-1").
-- User 2026-12-27: "Make the pokemon bag upgradable with resources from the crafting menu".
--
-- THE BAG: the port's field bag is FieldShop's st.bag ({ [item id] = count }, the port's own save file - the disc's GCI save
-- block is never written). Before this round it never filled. In a COLOSSEUM+ run each pocket now holds a number of item
-- KINDS (slots; a kind already held always stacks): the disc save's own pocket sizes to start - ITEMS 20, POKe BALLS 16,
-- TMs 64, BERRIES 46 - raised by five BAG UPGRADES. KEY ITEMS and COLOGNES are never capped (story items must always fit).
-- Vanilla Colosseum is unchanged (no cap outside a + run). Stacks are not capped (as before).
--
-- FULL POCKET: nothing is ever lost. A new kind into a full pocket goes to the PC's item box (FieldShop17 st.pcItems) with a
-- toast ("ITEMS POCKET FULL ... is in the PC") - gifts, script items, treasure boxes, held items taken back. A mart refuses
-- the purchase with a note; a PC withdrawal leaves it in the PC with a note.
--
-- THE UPGRADES: CRAFT-tab recipes made at a WORKBENCH (out "u:bag1".."u:bag5"), gated by BUILDER LEVEL, each needs the one
-- before; the tier is a + var (bagup.tier: old saves = 0 = the disc sizes; it only goes up). Crafting one toasts the new
-- sizes. The bag window shows "12/20" beside the pocket's name; the OUTPOST BAG tab shows a POKeMON BAG card (a backpack in
-- the tier's colour). The tip comes by P*DA mail from RONA, the Pyrite outfitter (quest "bagup", mail only) at BUILDER
-- LEVEL 3 or the first time a pocket overflows.
-- Hooks: PlusBoot newSession's "-- cpbag1" line (install), OutpostData's "-- cpbag1" line (registerOutpost).

local M = {}
M.ON = true
M.VAR = "bagup.tier"
M.TIP = "bagup.tip"
M.stats = { overflow = 0, refused = 0, upgrades = 0, titles = 0, installs = 0 }

-- pockets (the item table's pocket byte)
-- ocraft1: 3 = BERRIES, 4 = TMs, as the item table has them (they were swapped here: TMs were held to the berries' 46 kinds
-- and a full TM pocket was called BERRIES). A limit only ever refuses a NEW kind, so a bag past a limit keeps everything.
M.POCKET_NAME = { [1] = "POKe BALLS", [2] = "ITEMS", [3] = "BERRIES", [4] = "TMs", [5] = "KEY ITEMS", [6] = "COLOGNES" }
M.TAB_POCKET = { 2, 1, 4, 3 }            -- bag tab k -> its capped pocket (tab 5 = key items + colognes: never capped)
M.BASE = { [2] = 20, [1] = 16, [3] = 46, [4] = 64 } -- the disc save's pocket sizes (GC save layout) -- ocraft1
M.SHOW = { 2, 1, 4, 3 }                   -- the order pockets are listed in

-- the tiers: cap = the new pocket sizes (missing = unchanged), need = materials, lvl = BUILDER LEVEL, colour = the bag's look
M.TIERS = {
  { id = "bag1", name = "BAG UPGRADE I", look = "CANVAS PACK", lvl = 3, colour = "#c8a46a",
    cap = { [2] = 30, [1] = 20, [3] = 50 }, need = { fibre = 12, rope = 4, wood = 6 } }, -- ocraft1: [3] = berries (I-V)
  { id = "bag2", name = "BAG UPGRADE II", look = "FIELD PACK", lvl = 7, colour = "#5f8f4e",
    cap = { [2] = 40, [1] = 24, [3] = 55 }, need = { plank = 12, rope = 8, metal = 6 } },
  { id = "bag3", name = "BAG UPGRADE III", look = "EXPLORER PACK", lvl = 12, colour = "#4f6f9a",
    cap = { [2] = 55, [1] = 28, [3] = 60 }, need = { metal = 10, rope = 10, glass = 4, plank = 8 } },
  { id = "bag4", name = "BAG UPGRADE IV", look = "RANGER PACK", lvl = 20, colour = "#a8323a",
    cap = { [2] = 75, [1] = 34, [3] = 65 }, need = { steel = 12, rope = 12, diamond = 4, glass = 6 } },
  { id = "bag5", name = "BAG UPGRADE V", look = "MASTER PACK", lvl = 28, colour = "#d8b03a",
    cap = { [2] = 100, [1] = 40, [3] = 70 }, need = { steel = 16, rope = 12, emerald = 6, starshard = 3 } },
}
M.BY_ID = {}
for i, t in ipairs(M.TIERS) do t.n = i; M.BY_ID[t.id] = t end
M.MAX = #M.TIERS

local floor, max, min = math.floor, math.max, math.min

-- ---- the tier (a + var) --------------------------------------------------------------------------------------------------
M.testStore = nil -- tests: a store ({ var, setVar, flag, setFlag }) used without a session
function M.session() local B = package.loaded["src.colosseum.plus.PlusBoot"]; return B and B.active end
function M.store()
  if M.testStore then return M.testStore end
  local s = M.session()
  return s and s.store or nil
end
-- the tier now (nil outside a + run: no caps there)
function M.tier(store)
  store = store or M.store()
  if not store then return nil end
  local ok, v = pcall(store.var, store, M.VAR)
  v = ok and tonumber(v) or 0
  return max(0, min(M.MAX, floor(v)))
end
function M.setTier(store, n)
  store = store or M.store()
  if not store then return false end
  local cur = M.tier(store) or 0
  n = max(0, min(M.MAX, floor(tonumber(n) or 0)))
  if n <= cur then return false end -- never down
  store:setVar(M.VAR, n)
  store.dirty = true
  return true
end

-- the size of pocket p at tier t (nil = never capped)
function M.cap(p, t)
  local base = M.BASE[p]
  if not base then return nil end
  local c = base
  for i = 1, min(M.MAX, t or 0) do c = M.TIERS[i].cap[p] or c end
  return c
end

-- ---- the field bag (FieldShop) -------------------------------------------------------------------------------------------
function M.pocketOf(shop, id)
  local ok, d = pcall(shop.items, shop)
  local it = ok and d and d.items and d.items[id]
  return it and it.b or nil
end
-- the kinds pocket p holds now
function M.used(shop, p)
  local n = 0
  for id, c in pairs(shop.st and shop.st.bag or {}) do if (c or 0) > 0 and M.pocketOf(shop, id) == p then n = n + 1 end end
  return n
end
-- would `id` need a new slot in a full pocket? -> full, pocket, cap
function M.full(shop, id, t)
  if not M.ON then return false end
  t = t or M.tier()
  if not t then return false end
  if type(id) ~= "number" or (shop.st.bag[id] or 0) > 0 then return false end
  local p = M.pocketOf(shop, id)
  local c = p and M.cap(p, t)
  if not c then return false end
  return M.used(shop, p) >= c, p, c
end
-- "12/20" (nil when not capped / outside a + run)
function M.fillText(shop, p)
  local t = M.tier()
  local c = t and p and M.cap(p, t)
  if not c then return nil end
  return ("%d/%d"):format(M.used(shop, p), c)
end

local function toast(text, secs)
  pcall(function() local s = M.session(); if s and s.toast then s:toast(text, secs or 3) end end)
end
function M.tip(store)
  store = store or M.store()
  if store then pcall(function() if not store:flag(M.TIP) then store:setFlag(M.TIP, true) end end) end
end

-- a new kind into a full pocket: into the PC's item box (never lost)
function M.overflow(shop, id, n, p, c)
  local box
  if shop.pcItems then box = shop:pcItems() else shop.st.pcItems = shop.st.pcItems or {}; box = shop.st.pcItems end
  box[id] = (box[id] or 0) + n
  shop.bagOverflow = (shop.bagOverflow or 0) + 1
  shop.lastOverflow = { id = id, n = n, pocket = p, cap = c }
  M.stats.overflow = M.stats.overflow + 1
  pcall(shop.save, shop)
  local name = "IT"
  pcall(function() name = tostring(shop:itemName(id)) end)
  toast(("%s POCKET FULL (%d/%d): %s%s IS IN THE PC"):format(M.POCKET_NAME[p] or "BAG", c, c, name:upper(), n > 1 and (" x" .. n) or ""), 3.5)
  M.tip()
  return shop.st.bag[id] or 0
end
function M.fullNote(p, c)
  return ("The %s pocket is full (%d/%d). A BAG UPGRADE (WORKBENCH) makes room."):format(M.POCKET_NAME[p] or "BAG", c, c)
end

-- wrap a FieldShop class (S) once
function M.wrapShop(S)
  if not S or S._cpbag1 then return false end
  S._cpbag1 = true
  local oAdd, oBuy, oKey = S.add, S.buy, S.keypressed
  function S:add(id, n)
    if type(n) == "number" and n > 0 then
      local full, p, c = M.full(self, id)
      if full then return M.overflow(self, id, n, p, c) end
    end
    return oAdd(self, id, n)
  end
  if oBuy then
    function S:buy(id, qty)
      local full, p, c = M.full(self, id)
      if full then M.stats.refused = M.stats.refused + 1; return false, M.fullNote(p, c) end
      return oBuy(self, id, qty)
    end
  end
  if oKey then
    function S:keypressed(key, ...)
      local before = self.bagOverflow or 0
      local r = oKey(self, key, ...)
      if (self.bagOverflow or 0) ~= before and self.ui and self.lastOverflow then
        local lo = self.lastOverflow
        self.ui.note = ("The %s pocket is full (%d/%d) - it stays in the PC."):format(M.POCKET_NAME[lo.pocket] or "BAG", lo.cap, lo.cap)
      end
      return r
    end
  end
  return true
end

-- the bag window: "12/20" at the right of the pocket's name (FieldBag17's title on the game's window)
function M.wrapTitle(BW, T)
  if not (BW and T) or BW._cpbag1 then return false end
  local oTitle = BW.title17
  if not oTitle then return false end
  BW._cpbag1 = true
  BW.title17 = function(bag, W, ui, u, ...)
    local r = oTitle(bag, W, ui, u, ...)
    if r then
      pcall(function()
        local shop = bag:shop()
        local s = shop and u and M.fillText(shop, M.TAB_POCKET[u.tab])
        local e = s and W.doc.elements[T.NAME_EL]
        if e then
          local th = ui:lineHeight(1)
          local used, c = s:match("^(%d+)/(%d+)$")
          local col = (tonumber(used) or 0) >= (tonumber(c) or 1) and { 1, 0.55, 0.45, 1 } or { 0.85, 0.92, 1, 1 } -- (full: red)
          ui:text(1, s, e.x + 12, e.y + (e.h - th) / 2, { color = col }) -- (left end of the name bar: the window's right side can sit past a narrow screen)
          M.stats.titles = M.stats.titles + 1
        end
      end)
    end
    return r
  end
  return true
end

-- ---- the crafting side (OutpostData / OutpostState / OutpostMenu / OutpostCards) -------------------------------------------
function M.tierOfId(out)
  if type(out) ~= "string" or out:sub(1, 2) ~= "u:" then return nil end
  local t = M.BY_ID[out:sub(3)]
  return t and t.n or nil
end

function M.describe(n)
  local t = M.TIERS[n]
  if not t then return nil end
  local parts = {}
  for _, p in ipairs(M.SHOW) do
    local was, now = M.cap(p, n - 1), M.cap(p, n)
    if now and now ~= was then parts[#parts + 1] = ("%s %d -> %d"):format(M.POCKET_NAME[p], was, now) end
  end
  local s = ("%s: your POKeMON BAG holds more kinds - %s."):format(t.look, table.concat(parts, ", "))
  if n > 1 then s = s .. (" Needs %s first."):format(M.TIERS[n - 1].name) end
  return s
end

-- the recipes (OutpostData's "-- cpbag1" line; idempotent)
function M.registerOutpost(D)
  if not (D and D.RECIPES and D.RECIPE) then return false end
  D.RECIPE_LVL = D.RECIPE_LVL or {}
  for _, t in ipairs(M.TIERS) do
    if not D.RECIPE[t.id] then
      local need = {}
      for k, v in pairs(t.need) do need[k] = v end
      local r = { id = t.id, at = "bench", need = need, out = { "u:" .. t.id, 1 }, bagup = t.n }
      D.RECIPES[#D.RECIPES + 1] = r; r.ix = #D.RECIPES; D.RECIPE[r.id] = r
    end
    D.RECIPE_LVL[t.id] = t.lvl
  end
  return true
end

-- OutpostState: "u:bagN" counts 1 once the tier is reached; adding it raises the tier; it can't be made twice or out of order
function M.wrapState(S)
  if not S or S._cpbag1 then return false end
  S._cpbag1 = true
  local oCount, oAdd, oCan, oXp = S.count, S.add, S.canCraft, S.addXp
  S.count = function(o, id)
    local n = M.tierOfId(id)
    if n then return (M.tier() or 0) >= n and 1 or 0 end
    return oCount(o, id)
  end
  S.add = function(o, id, n)
    local t = M.tierOfId(id)
    if t then
      n = floor(n or 1)
      if n > 0 and M.setTier(nil, t) then
        M.stats.upgrades = M.stats.upgrades + 1
        local tr = M.TIERS[t]
        local parts = {}
        for _, p in ipairs(M.SHOW) do local c = M.cap(p, t); if c and c ~= M.cap(p, t - 1) then parts[#parts + 1] = M.POCKET_NAME[p] .. " " .. c end end
        toast(("%s - %s: %s"):format(tr.name, tr.look, table.concat(parts, "  ")), 4)
      end
      return n
    end
    return oAdd(o, id, n)
  end
  S.canCraft = function(o, r, at)
    local n = r and r.out and M.tierOfId(r.out[1])
    if n then
      local t = M.tier() or 0
      if t >= n then return false, "have" end
      if t < n - 1 then return false, "prev" end
    end
    return oCan(o, r, at)
  end
  if oXp then
    S.addXp = function(o, amount, why)
      local a, up = oXp(o, amount, why)
      if up and up >= M.TIERS[1].lvl then M.tip() end
      return a, up
    end
  end
  return true
end

function M.wrapOutpost(OP)
  if not OP or OP._cpbag1 then return false end
  OP._cpbag1 = true
  local oName = OP.matName
  OP.matName = function(id)
    local n = M.tierOfId(id)
    if n then return M.TIERS[n].name end
    return oName(id)
  end
  return true
end

-- the POKeMON BAG status row of the OUTPOST's BAG tab
M.STATUS = "POKeMON BAG"
function M.statusRow(f)
  local t = M.tier() or 0
  local shop = type(f) == "table" and f.scripts and f.scripts.shop or nil
  local parts = {}
  for _, p in ipairs(M.SHOW) do
    local c = M.cap(p, t)
    parts[#parts + 1] = ("%s %s"):format(M.POCKET_NAME[p], shop and (M.used(shop, p) .. "/" .. c) or tostring(c))
  end
  local nxt = M.TIERS[t + 1]
  local roman = { "I", "II", "III", "IV", "V" }
  return { bagStatus = true, text = M.STATUS .. (t > 0 and (" " .. roman[t]) or ""), right = table.concat(parts, "  "), on = false,
    desc = ("%s: %s. "):format(t > 0 and M.TIERS[t].look or "STANDARD BAG", table.concat(parts, ", "))
      .. (nxt and ("Next: %s at a WORKBENCH (BUILDER LEVEL %d). "):format(nxt.name, nxt.lvl) or "Fully upgraded. ")
      .. "A full pocket sends new kinds to the PC - nothing is lost." }
end

function M.wrapMenu(OM)
  if not OM or OM._cpbag1 then return false end
  OM._cpbag1 = true
  local oRows, oCat, oItems = OM.rows, OM.catOfOut, OM.cardItems
  OM.rows = function(f, ...)
    local rows = oRows(f, ...)
    local m = OM.m
    if type(rows) == "table" and m and not m.panel and M.tier() then
      local tab = OM.TABS and OM.TABS[m.tab]
      if tab == "BAG" then table.insert(rows, 1, M.statusRow(f))
      elseif tab == "CRAFT" then
        for _, r in ipairs(rows) do
          local n = r.recipe and M.tierOfId(r.recipe.out[1])
          if n and not r.desc then r.desc = M.describe(n) end
          if n and (M.tier() or 0) >= n then r.right = "OWNED" end
        end
      end
    end
    return rows
  end
  if oCat then OM.catOfOut = function(out) if M.tierOfId(out) then return "BAG" end; return oCat(out) end end
  for _, tab in ipairs({ "CRAFT", "UNLOCK" }) do
    local ch = OM.CHIPS and OM.CHIPS[tab]
    if ch then local has = false; for _, c in ipairs(ch) do if c.id == "BAG" then has = true end end; if not has then ch[#ch + 1] = { id = "BAG", label = "BAG" } end end
  end
  if oItems then
    OM.cardItems = function(f, tab, chip, ...)
      local out = oItems(f, tab, chip, ...)
      for _, it in ipairs(type(out) == "table" and out or {}) do
        local n = type(it.mat) == "string" and M.tierOfId(it.mat)
        if n then
          it.iconKind, it.bagTier, it.mat = "bagup", n, nil
          if (M.tier() or 0) >= n and tab == "CRAFT" then it.info = { { kind = "text", text = "YOUR BAG HAS IT", col = { 0.45, 1, 0.45, 1 } } } end -- (no "SHORT" costs on an owned tier)
        end
        if type(it.title) == "string" and it.title:sub(1, #M.STATUS) == M.STATUS then it.iconKind, it.bagTier = "bagup", M.tier() or 0 end
      end
      return out
    end
  end
  return true
end

local function hexc(h, a)
  local r, g, b = tostring(h or "#8a6a48"):match("#(%x%x)(%x%x)(%x%x)")
  return { tonumber(r or "8a", 16) / 255, tonumber(g or "6a", 16) / 255, tonumber(b or "48", 16) / 255, a or 1 }
end
-- a backpack in the tier's colour (tier 0 = the plain brown bag), tier pips under it
function M.drawBag(cx, cy, r, tier)
  local G = love.graphics
  local t = M.TIERS[tier or 0]
  local col = hexc(t and t.colour or "#8a6a48")
  local dk = { col[1] * 0.62, col[2] * 0.62, col[3] * 0.62, 1 }
  local w, h = r * 1.3, r * 1.5
  G.setColor(dk); G.setLineWidth(math.max(1, r * 0.1))
  G.arc("line", "open", cx, cy - h * 0.42, r * 0.34, math.pi, 2 * math.pi, 16)             -- the handle
  G.setColor(col); G.rectangle("fill", cx - w / 2, cy - h * 0.42, w, h * 0.92, r * 0.28, r * 0.28) -- the body
  G.setColor(dk); G.rectangle("fill", cx - w / 2, cy - h * 0.42, w, h * 0.36, r * 0.28, r * 0.28)  -- the flap
  G.setColor(col[1] * 0.85, col[2] * 0.85, col[3] * 0.85, 1); G.rectangle("fill", cx - w * 0.3, cy + h * 0.12, w * 0.6, h * 0.26, r * 0.1, r * 0.1) -- the pocket
  G.setColor(0.95, 0.85, 0.45, 1); G.rectangle("fill", cx - r * 0.12, cy - h * 0.12, r * 0.24, r * 0.2)  -- the buckle
  G.setColor(1, 1, 1, 0.22); G.rectangle("fill", cx - w / 2 + r * 0.12, cy - h * 0.36, w * 0.18, h * 0.7, r * 0.1, r * 0.1) -- a sheen
  for i = 1, M.MAX do
    local x = cx + (i - (M.MAX + 1) / 2) * r * 0.36
    if i <= (tier or 0) then G.setColor(1, 0.85, 0.35, 1) else G.setColor(0, 0, 0, 0.35) end
    G.circle("fill", x, cy + h * 0.66, r * 0.1)
  end
  G.setLineWidth(1); G.setColor(1, 1, 1, 1)
end

function M.wrapCards(C)
  if not C or C._cpbag1 or not C.drawIcon then return false end
  C._cpbag1 = true
  local oIcon = C.drawIcon
  C.drawIcon = function(f, kind, cx, cy, r, sc, it)
    if kind == "bagup" then return M.drawBag(cx, cy, r, it and it.bagTier or 0) end
    return oIcon(f, kind, cx, cy, r, sc, it)
  end
  return true
end

-- ---- install (PlusBoot newSession's "-- cpbag1" line; every wrap once) ------------------------------------------------------
function M.install(session)
  M.stats.installs = M.stats.installs + 1
  pcall(function() M.wrapShop(require("src.colosseum.field.FieldShop")) end)
  pcall(function()
    local T = require("src.colosseum.field.FieldBag17")
    M.wrapTitle(require("src.colosseum.field.FieldBagWindows"), T)
  end)
  pcall(function() M.registerOutpost(require("src.colosseum.plus.outpost.OutpostData")) end)
  pcall(function() M.wrapState(require("src.colosseum.plus.outpost.OutpostState")) end)
  pcall(function() M.wrapOutpost(require("src.colosseum.plus.outpost.Outpost")) end)
  pcall(function() M.wrapMenu(require("src.colosseum.plus.outpost.OutpostMenu")) end)
  pcall(function() M.wrapCards(require("src.colosseum.plus.outpost.OutpostCards")) end)
  -- an old save already past BUILDER LEVEL 3: the outfitter's mail comes now
  pcall(function()
    local st = session and session.store
    local o = st and st.doc and type(st.doc.outpost) == "table" and st.doc.outpost
    local S = require("src.colosseum.plus.outpost.OutpostState")
    if o and S.levelOf(o.xp or 0) >= M.TIERS[1].lvl then M.tip(st) end
  end)
  return true
end

return M
