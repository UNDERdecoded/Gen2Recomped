-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ITEMS, HEALING, MARTS AND THE PC (round 7), for field/FieldScripts.
--
-- THE FIELD STATE: a bag ({ [item id] = count }), money, coupons and a
-- minimal party ({ name, hp, max }: placeholders until battles bring the
-- real Pokemon), saved with the story flags in the save directory
-- (SAVE_FILE) whenever one of them changes and on every room load; a fresh
-- field (Play from the launcher) loads it.
--
-- NATIVES (FORMATS.md "Scripts"):
--   25 (mart)          open the mart: the cache's list for that mart number
--                      (ColosseumItems: pocket_menu's REL), names and prices
--                      from the item table; blocks until the mart closes
--   83 (s, id, 0)      the Pokemon Center heal: the party back to full, a
--                      short healing pause; blocks
--   THE PC is not a native: it is the common function 0x0D of press-A
--   interaction rows (every Pokemon Center, the hideouts' and buildings' PCs:
--   15 rooms); FieldEvents opens openPC() for it: a placeholder menu (bag,
--   party, money). (Native 98, one use per PC room with 913, stays a stub.)
--   119 (item, n)      give an item with a "got it" note
--   219 (item, n)      add (n < 0: take) an item, no note
--   120 (item)         how many of an item the bag holds
--   186 (n)            add coupons

local VM = require("src.colosseum.ScriptVM")

local S = {}
S.__index = S

S.SAVE_FILE = "colosseum_field_state.lua"
S.START_MONEY = 3000          -- placeholder until the new-game data is read
S.HEAL_SECONDS = 2.2
S.MAX_QTY = 99
S.NO_LOAD = false             -- harnesses: start without the saved state
S.N = { MART = 25, HEAL = 83, GIVE = 119, ADD = 219, COUNT = 120, COUPONS = 186 }
S.COMMON_PC = 0x0D -- the interaction table's common function: the PC

local function num(v) return type(v) == "number" and v or 0 end

function S.new(scripts)
  local self = setmetatable({ s = scripts, f = scripts.f, ui = nil, saves = 0, buys = 0, heals = 0 }, S)
  self.st = S.fresh()
  if not S.NO_LOAD then self:load(scripts.freshFlags) end
  -- round 9: the story party (the new game's POKeMON from the disc: FieldParty)
  pcall(require("src.colosseum.field.FieldParty").apply, self)
  return self
end

function S.fresh()
  return { bag = {}, money = S.START_MONEY, coupons = 0,
    party = { { name = "PARTY 1", hp = 23, max = 40 }, { name = "PARTY 2", hp = 31, max = 38 } } }
end

-- ---- data ---------------------------------------------------------------------------
function S:items()
  if self.data == nil then
    local ok, v = pcall(self.f.cache.loadLua, self.f.cache, require("src.colosseum.ColosseumItems").PATH)
    self.data = ok and type(v) == "table" and v or false
  end
  return self.data or nil
end

function S:common()
  local ev = self.f.events
  if ev and ev.common ~= nil then return ev.common or nil end
  local ok, v = pcall(self.f.cache.loadLua, self.f.cache, "data/generated/colosseum_text/common.lua")
  local t = ok and type(v) == "table" and v or false
  if ev then ev.common = t end
  return t or nil
end

local function clean(s) return (s:gsub("[%z\1-\31]", "")) end

function S:itemName(id)
  local d = self:items()
  local it = d and d.items and d.items[id]
  local c = it and self:common()
  local s = c and c[it.n]
  if type(s) == "string" and #s > 0 then return clean(s) end
  return ("ITEM %d"):format(id)
end

function S:price(id)
  local d = self:items()
  local it = d and d.items and d.items[id]
  return it and it.p or 0
end

function S:martList(k)
  local d = self:items()
  return d and d.marts and d.marts[k] or nil
end

-- ---- the state ----------------------------------------------------------------------
function S:add(id, n)
  local bag = self.st.bag
  local v = math.max(0, (bag[id] or 0) + n)
  bag[id] = v > 0 and v or nil
  self:save()
  return v
end

function S:heal()
  for _, m in ipairs(self.st.party) do m.hp = m.max; m.status = nil end
  self.heals = self.heals + 1
  self:save()
end

local function ser(v, out)
  local t = type(v)
  if t == "number" then out[#out + 1] = tostring(v)
  elseif t == "string" then out[#out + 1] = ("%q"):format(v)
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" then
    out[#out + 1] = "{"
    for k, x in pairs(v) do
      out[#out + 1] = type(k) == "number" and ("[%d]="):format(k) or ("[%q]="):format(tostring(k))
      ser(x, out)
      out[#out + 1] = ","
    end
    out[#out + 1] = "}"
  else out[#out + 1] = "nil" end
end

function S.serialize(t)
  local out = { "return " }
  ser(t, out)
  return table.concat(out)
end

function S:save()
  if not (love and love.filesystem) then return false end
  local doc = { version = 1, flags = self.s.flags:dump(), bag = self.st.bag, money = self.st.money,
    coupons = self.st.coupons, party = self.st.party, room = self.f.rec and self.f.rec.archive or nil }
  doc.runModes = self.st.runModes -- nuz: the run modes record (src/colosseum/runmodes; absent = off)
  doc.snag95 = self.st.snag95 -- r95: the save's Shadow records (floor met / snagged in, gender: field/SnagDetail95)
  local ok = pcall(love.filesystem.write, S.SAVE_FILE, S.serialize(doc))
  if ok then self.saves = self.saves + 1 end
  return ok
end

function S:load(withFlags)
  if not (love and love.filesystem) then return false end
  local ok, src = pcall(love.filesystem.read, S.SAVE_FILE)
  if not ok or type(src) ~= "string" then return false end
  local chunk = loadstring(src)
  if not chunk then return false end
  setfenv(chunk, {})
  local ok2, doc = pcall(chunk)
  if not ok2 or type(doc) ~= "table" then return false end
  local st = S.fresh()
  if type(doc.bag) == "table" then for k, v in pairs(doc.bag) do if type(k) == "number" and type(v) == "number" and v > 0 then st.bag[k] = v end end end
  st.money = type(doc.money) == "number" and doc.money or st.money
  st.coupons = type(doc.coupons) == "number" and doc.coupons or 0
  if type(doc.party) == "table" and #doc.party > 0 then st.party = doc.party end
  if type(doc.runModes) == "table" then st.runModes = doc.runModes end -- nuz: the run modes record
  if type(doc.snag95) == "table" then st.snag95 = doc.snag95 end -- r95: the save's Shadow records (field/SnagDetail95)
  self.st = st
  if withFlags and type(doc.flags) == "table" then self.s.flags:load(doc.flags) end
  if withFlags then pcall(require("src.colosseum.field.Warp82").repair, self.s.flags) end -- r82: a pre-r82 Mt. Battle save stuck at 2500 without 3564 (field/Warp82)
  self.loaded = true
  return true
end

-- ---- natives ------------------------------------------------------------------------
function S:natives(t)
  local selfRef = self
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  h(S.N.MART, function(_, th, a) return selfRef:open(th, "mart", { mart = num(a[2]) }) end)
  h(S.N.HEAL, function(_, th) return selfRef:open(th, "heal", { tLen = S.HEAL_SECONDS }) end)
  h(S.N.GIVE, function(_, _, a)
    local id, n = num(a[2]), math.max(1, num(a[3]))
    selfRef:add(id, n)
    local ev = selfRef.f.events
    if ev then ev:say({ ("Got %s%s."):format(selfRef:itemName(id), n > 1 and (" x" .. n) or "") }, 2.5) end
    return 0
  end)
  h(S.N.ADD, function(_, _, a) return selfRef:add(num(a[2]), num(a[3])) end)
  h(S.N.COUNT, function(_, _, a) return selfRef.st.bag[num(a[2])] or 0 end)
  h(S.N.COUPONS, function(_, _, a) selfRef.st.coupons = selfRef.st.coupons + num(a[2]); selfRef:save(); return 0 end)
end

-- a menu the thread waits on
function S:open(th, kind, data)
  local vm = self.s.vm
  self.ui = { kind = kind, th = th, vm = vm, sel = 1, top = 1, qty = nil, note = nil, t = 0 }
  for k, v in pairs(data or {}) do self.ui[k] = v end
  if kind == "mart" then
    local list = self:martList(self.ui.mart)
    self.ui.list = list or {}
    if not list then self.ui.note = ("Mart %d is not in the cache (re-import the disc)."):format(self.ui.mart) end
  end
  return VM.block(th, kind)
end

-- the PC (press-A on a PC: FieldEvents), no script thread waits
function S:openPC()
  self.ui = { kind = "pc", sel = 1, top = 1, t = 0 }
  self.pcs = (self.pcs or 0) + 1
  return true
end

function S:close()
  local u = self.ui
  self.ui = nil
  if u and u.vm and u.th and u.vm == self.s.vm then u.vm:resume(u.th, 0) end
end

function S:busy() return self.ui ~= nil end

function S:update(dt)
  local u = self.ui
  if not u then return end
  u.t = u.t + dt
  if u.kind == "heal" and u.t >= (u.tLen or S.HEAL_SECONDS) then self:heal(); self:close() end
end

-- buy qty of the selected item
function S:buy(id, qty)
  local cost = self:price(id) * qty
  if cost > self.st.money then return false, "Not enough money." end
  self.st.money = self.st.money - cost
  self.buys = self.buys + 1
  self.lastBuy = { id = id, qty = qty, cost = cost }
  self:add(id, qty)
  return true
end

-- ---- input --------------------------------------------------------------------------
local A = { ["return"] = true, space = true, z = true, kpenter = true }
local B = { escape = true, backspace = true, x = true }

function S:keypressed(key)
  local u = self.ui
  if not u then return false end
  if u.kind == "heal" then return true end
  if u.kind == "pc" then
    if A[key] or B[key] then self:close() end
    return true
  end
  -- mart
  local n = #u.list
  if u.qty then
    local id = u.list[u.sel]
    local maxQ = math.max(1, math.min(S.MAX_QTY, math.floor(self.st.money / math.max(1, self:price(id)))))
    if key == "up" or key == "w" then u.qty = u.qty % maxQ + 1
    elseif key == "down" or key == "s" then u.qty = (u.qty - 2) % maxQ + 1
    elseif key == "right" or key == "d" then u.qty = math.min(maxQ, u.qty + 10)
    elseif key == "left" or key == "a" then u.qty = math.max(1, u.qty - 10)
    elseif A[key] then
      local ok, why = self:buy(id, u.qty)
      u.note = ok and ("Bought %s x%d for %d."):format(self:itemName(id), u.qty, self:price(id) * u.qty) or why
      u.qty = nil
    elseif B[key] then u.qty = nil end
    return true
  end
  if B[key] or n == 0 and A[key] then self:close(); return true end
  if key == "up" or key == "w" then u.sel = (u.sel - 2) % (n + 1) + 1
  elseif key == "down" or key == "s" then u.sel = u.sel % (n + 1) + 1
  elseif A[key] then
    if u.sel > n then self:close()
    elseif self:price(u.list[u.sel]) > self.st.money then u.note = "Not enough money."
    else u.qty = 1; u.note = nil end
  end
  return true
end

function S:gamepadpressed(b)
  if not self.ui then return false end
  local map = { a = "return", b = "escape", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right",
    leftshoulder = "pageup", rightshoulder = "pagedown" } -- r41: LB / RB = the PC's box (keys Q / E, PageUp / PageDown)
  return self:keypressed(map[b] or b)
end

-- ---- drawing ------------------------------------------------------------------------
function S:rects(L)
  local u = self.ui
  local fn = self.f:font(19 * L.u)
  local lh = math.floor(fn:getHeight() * 1.45)
  local w = math.floor(math.min(L.view.w - 32 * L.u, 560 * L.u))
  local rows = u.kind == "mart" and (#u.list + 1) or 0
  local maxRows = math.max(3, math.floor((L.view.h - 170 * L.u) / lh))
  local shown = math.min(rows, maxRows)
  local h = shown * lh + 110 * L.u
  local x = L.view.x + (L.view.w - w) / 2
  local y = L.view.y + math.max(10 * L.u, (L.view.h - h) / 2)
  local out = { panel = { x = x, y = y, w = w, h = h }, lh = lh, fn = fn }
  if u.kind == "mart" then
    if u.sel < u.top then u.top = u.sel end
    if u.sel > u.top + shown - 1 then u.top = u.sel - shown + 1 end
    for i = u.top, math.min(rows, u.top + shown - 1) do
      out[#out + 1] = { i = i, x = x + 12 * L.u, y = y + 58 * L.u + (i - u.top) * lh, w = w - 24 * L.u, h = lh }
    end
  end
  return out
end

function S:touchpressed(L, x, y)
  local u = self.ui
  if not u then return false end
  if u.kind ~= "mart" then if u.kind == "pc" then self:close() end return true end
  local r = self:rects(L)
  for _, b in ipairs(r) do
    if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h then
      if u.sel == b.i then
        if u.qty then self:keypressed("return") else self:keypressed("return"); if u.qty then self:keypressed("return") end end
      else u.sel = b.i; u.qty = nil end
      return true
    end
  end
  local p = r.panel
  if not (x >= p.x and y >= p.y and x < p.x + p.w and y < p.y + p.h) then
    if u.qty then u.qty = nil else self:close() end
  end
  return true
end

local function panel(g, p, u)
  g.setColor(0.08, 0.1, 0.16, 0.95)
  g.rectangle("fill", p.x, p.y, p.w, p.h, 10 * u, 10 * u)
  g.setColor(0.55, 0.72, 0.95, 1)
  g.setLineWidth(math.max(1, 2 * u))
  g.rectangle("line", p.x + 3 * u, p.y + 3 * u, p.w - 6 * u, p.h - 6 * u, 8 * u, 8 * u)
  g.setLineWidth(1)
end

function S:draw(L)
  local u = self.ui
  if not u then return end
  local g = love.graphics
  if u.kind == "heal" then
    local fn = self.f:font(22 * L.u)
    local w, h = 360 * L.u, 110 * L.u
    local p = { x = L.view.x + (L.view.w - w) / 2, y = L.view.y + L.view.h * 0.3, w = w, h = h }
    panel(g, p, L.u)
    g.setFont(fn)
    g.setColor(1, 1, 1, 1)
    g.printf("Healing your POKeMON...", p.x, p.y + 16 * L.u, p.w, "center")
    local n = #self.st.party
    local lit = math.floor(u.t / (S.HEAL_SECONDS / math.max(1, n + 1)))
    for i = 1, math.max(1, n) do
      local cx = p.x + p.w / 2 + (i - (n + 1) / 2) * 34 * L.u
      g.setColor(i <= lit and 1 or 0.35, i <= lit and 0.35 or 0.35, i <= lit and 0.4 or 0.4, 1)
      g.circle("fill", cx, p.y + 72 * L.u, 11 * L.u)
    end
    g.setColor(1, 1, 1, 1)
    return
  end
  if u.kind == "pc" then
    local fn = self.f:font(18 * L.u)
    local lines = { "PC (placeholder: the PC box is not ported)", "",
      ("Money %d   Coupons %d"):format(self.st.money, self.st.coupons), "Party:" }
    for _, m in ipairs(self.st.party) do lines[#lines + 1] = ("  %s  HP %d/%d"):format(m.name, m.hp, m.max) end
    lines[#lines + 1] = "Bag:"
    local ids = {}
    for id in pairs(self.st.bag) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do lines[#lines + 1] = ("  %s x%d"):format(self:itemName(id), self.st.bag[id]) end
    if #ids == 0 then lines[#lines + 1] = "  (empty)" end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "A / B: log off"
    local lh = fn:getHeight() * 1.3
    local w = math.min(L.view.w - 32 * L.u, 560 * L.u)
    local p = { x = L.view.x + (L.view.w - w) / 2, y = L.view.y + 20 * L.u, w = w, h = #lines * lh + 28 * L.u }
    panel(g, p, L.u)
    g.setFont(fn)
    g.setColor(1, 1, 1, 1)
    for i, l in ipairs(lines) do g.print(l, p.x + 16 * L.u, p.y + 14 * L.u + (i - 1) * lh) end
    return
  end
  -- the mart
  local r = self:rects(L)
  local p, fn = r.panel, r.fn
  panel(g, p, L.u)
  g.setFont(fn)
  g.setColor(1, 0.85, 0.4, 1)
  g.print(("MART %d"):format(u.mart), p.x + 16 * L.u, p.y + 16 * L.u)
  g.printf(("MONEY  %d"):format(self.st.money), p.x, p.y + 16 * L.u, p.w - 16 * L.u, "right")
  for _, b in ipairs(r) do
    local id = u.list[b.i]
    if b.i == u.sel then
      g.setColor(0.3, 0.45, 0.75, 0.9)
      g.rectangle("fill", b.x, b.y, b.w, b.h, 6 * L.u, 6 * L.u)
    end
    g.setColor(1, 1, 1, 1)
    local label = id and self:itemName(id) or "CANCEL"
    g.print((b.i == u.sel and "> " or "  ") .. label, b.x + 8 * L.u, b.y + (b.h - fn:getHeight()) / 2)
    if id then
      local have = self.st.bag[id]
      g.printf(("%s%d"):format(have and ("(%d)  "):format(have) or "", self:price(id)), b.x, b.y + (b.h - fn:getHeight()) / 2, b.w - 8 * L.u, "right")
    end
  end
  local foot
  if u.qty then
    local id = u.list[u.sel]
    foot = ("%s  x%d  =  %d   (up/down, A buys, B back)"):format(self:itemName(id), u.qty, self:price(id) * u.qty)
  else foot = u.note or "A: choose   B: leave" end
  g.setColor(1, 0.95, 0.75, 1)
  g.printf(foot, p.x + 16 * L.u, p.y + p.h - 40 * L.u, p.w - 32 * L.u, "left")
  g.setColor(1, 1, 1, 1)
end

function S:hudLine()
  local n = 0
  for _, c in pairs(self.st.bag) do n = n + c end
  local party = {}
  for _, m in ipairs(self.st.party) do party[#party + 1] = ("%d/%d"):format(m.hp, m.max) end
  return ("money %d  coupons %d  bag %d items  party %s  buys %d  heals %d  saves %d%s"):format(self.st.money, self.st.coupons,
    n, table.concat(party, " "), self.buys, self.heals, self.saves, self.ui and ("  [" .. self.ui.kind .. "]") or "")
end

-- round 9: the game's own menu art when the cache has it (FieldSkin)
require("src.colosseum.field.FieldSkin").shop(S)
pcall(function() require("src.colosseum.field.FieldShop17").install(S) end) -- round 17: the mart / PC on the game's windows
pcall(function() require("src.colosseum.field.PcSave58").install(S) end) -- story58: the PC's SAVE asks first (0x80038A0C: 0x3C01 YES, 0x1B60 NO)

return S
