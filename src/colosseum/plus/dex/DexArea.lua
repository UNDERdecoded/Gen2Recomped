-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- dexw1: THE STRATEGY MEMO's AREA PAGE (HEART OF ORRE only; user 2026-12-29: "add an area button which shows then on the map
-- and the location name where they are if there's a cave or something"). A on the memo (field/Memo2) opens it for the chosen
-- POKeMON - met or not: the world map with every place marked, and beside it the places in words, easiest first.
--
--   places       data/dex/places.lua, made by tools/colosseum_plus/dex/make_dex_places.lua from the real content (own words)
--   evolutions / eggs / the story's own Shadows: the player's import, read when the page opens (colosseum_round30,
--                colosseum_dex2, plus/dex/StoryShadows) - never in the repo
--   the map      the game's own world map picture (worldmap/WorldMapScreen's data and sprites, without opening the screen: no
--                music, no temporary flags); a place's spot = ux/QuestDest.areaOf + PlusMap.spotXY, as for the quests
-- Keys: up / down a place, A = AREA of the POKeMON it evolves / hatches from, B back. Touch: a row, a mark, the links, BACK.
-- Every text table is built once when the page opens; a frame draws from them.

local M = {}
M.stats = { opened = 0, rows = 0, draws = 0 }
M.HOW = { walk = "on foot", smash = "ROCK SMASH", surf = "surfing", fish = "fishing", dive = "diving", static = "standing there", once = "only once" }
M.DAYCARE = { room = "plus:agate_daycare", name = "Agate Day-Care", at = "M3_out" } -- an egg's mark
M.TIME = { day = "by day", night = "at night" }
M.INCENSE = { [298] = 220, [360] = 221 } -- by national number: AZURILL = SEA INCENSE, WYNAUT = LAX INCENSE (GBA item numbers)
M.MAP = { x = 20, y = 100, w = 366, h = 246 }   -- the map's box (640 x 480)
M.LIST = { x = 396, y = 100, w = 226, h = 324 } -- the places
M.INFO = { x = 20, y = 352, w = 366, h = 72 }  -- the chosen place in full
M.BACK = { x = 396, y = 428, w = 226, h = 26 }
M.SC, M.SC2 = 0.8, 0.68                          -- the two text sizes
M.ROWH = 38

local GREEN, WHITE, DIM, GOLD, BLUE = { 0.12, 0.94, 0, 1 }, { 1, 1, 1, 1 }, { 0.65, 0.75, 0.68, 1 }, { 1, 0.86, 0.35, 1 }, { 0.62, 0.85, 1, 1 }
local O = {} -- ui:text's option tables, one per use
for k, c in pairs({ green = GREEN, white = WHITE, dim = DIM, gold = GOLD, blue = BLUE }) do
  O[k] = { color = c }
  O[k .. "1"] = { color = c, scale = M.SC }
  O[k .. "2"] = { color = c, scale = M.SC2 }
end

-- ---- is the page there? -------------------------------------------------------------------------------------------------
function M.session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  return s and s.watcher and s.watcher.content and s or nil
end
function M.table()
  if M._table == nil then
    local ok, t = pcall(require, "src.colosseum.plus.data.dex.places")
    M._table = ok and type(t) == "table" and t or false
  end
  return M._table or nil
end
function M.on() return M.session() ~= nil and M.table() ~= nil end

-- ---- words (pure) ----------------------------------------------------------------------------------------------------------
function M.levels(a, b) if not a then return nil end; if b and b ~= a then return ("Lv %d-%d"):format(a, b) end; return "Lv " .. a end

-- one evolution row { m, p } in words; item(id) = an item's name
function M.evoWords(e, item)
  local m = e.m
  if m == 4 or m == 13 then return "at Lv " .. tostring(e.p) end
  if m == 1 then return "by friendship" elseif m == 2 then return "by friendship, by day" elseif m == 3 then return "by friendship, at night" end
  if m == 5 then return "with the LINK CORD (a trade)" end
  if m == 6 then return "with the LINK CORD, holding " .. item(e.p) end
  if m == 7 then return "with a " .. item(e.p) end
  if m == 8 then return ("at Lv %d, ATTACK above DEFENSE"):format(e.p) elseif m == 9 then return ("at Lv %d, ATTACK = DEFENSE"):format(e.p)
  elseif m == 10 then return ("at Lv %d, DEFENSE above ATTACK"):format(e.p) end
  if m == 11 or m == 12 then return ("at Lv %d, one of two by chance"):format(e.p) end
  if m == 14 then return "as a second POKeMON - keep a party slot free" end
  if m == 15 then return "when its beauty is high (feed it berries)" end
  return "in its own way"
end

-- the ways of one species that are not on the map. disc = { evo = { [species] = { { m, p, t } } }, eggGroups, gender };
-- dexOf(species) -> number, spOf(dex) -> species, item(id) -> name
-- -> { { kind = "evo" | "egg", from = species, words } }
function M.family(sp, disc, dexOf, item)
  local out = {}
  if not (disc and disc.evo) then return out end
  if not disc._prev then
    disc._prev = {}
    for from, list in pairs(disc.evo) do
      for _, e in ipairs(type(list) == "table" and list or {}) do
        if e.t and e.t > 0 then disc._prev[e.t] = disc._prev[e.t] or {}; table.insert(disc._prev[e.t], { from = from, e = e }) end
      end
    end
    for _, l in pairs(disc._prev) do table.sort(l, function(a, b) return a.from < b.from end) end
  end
  for _, p in ipairs(disc._prev[sp] or {}) do out[#out + 1] = { kind = "evo", from = p.from, words = M.evoWords(p.e, item) } end
  if not disc._prev[sp] then
    -- the first of its line: an egg from the nearest later one that can breed (Agate's Day-Care; the audit's rules)
    local q, seen = { sp }, { [sp] = true }
    local qi = 1
    while q[qi] do
      for _, e in ipairs(disc.evo[q[qi]] or {}) do
        if e.t and e.t > 0 and not seen[e.t] then
          seen[e.t] = true; q[#q + 1] = e.t
          local eg = disc.eggGroups and disc.eggGroups[e.t]
          if eg and eg[1] ~= 15 and eg[2] ~= 15 and eg[1] ~= 0 then
            local w = "leave it at Agate's DAY-CARE"
            if disc.gender and disc.gender[e.t] == 255 then w = w .. " with a DITTO" end
            local inc = M.INCENSE[dexOf(sp) or 0]
            if inc then w = w .. ", holding " .. item(inc) end
            out[#out + 1] = { kind = "egg", from = e.t, words = w }
            return out
          end
        end
      end
      qi = qi + 1
    end
  end
  return out
end

-- every way of national number dex -> rows { name, sub, opens, spots = { place }, link = species, kind }, places first
-- env = { t = the table, sp, placeName(place) -> name, monName(species) -> name or number, family = M.family's list,
--         story = StoryShadows.find's list or nil }
function M.rows(dex, env)
  local t = env.t
  local rows = {}
  local function add(r) rows[#rows + 1] = r; return r end
  local function join(...)
    local o = {}
    for i = 1, select("#", ...) do local s = select(i, ...); if s and s ~= "" then o[#o + 1] = s end end
    return table.concat(o, "  ")
  end
  for _, w in ipairs(t.wild[dex] or {}) do
    local p = t.places[w.p]
    add({ kind = w.how == "once" and "once" or "wild", name = env.placeName(p), sub = join(M.HOW[w.how] or w.how, M.TIME[w.t or ""], M.levels(w.a, w.b)), opens = p.opens, spots = { p }, lv = w.a })
  end
  local function people(list, kind, lead)
    for _, g in ipairs(list or {}) do
      local ps = {}
      for i, ix in ipairs(g.ps or {}) do ps[i] = t.places[ix] end
      local who = g.who:sub(1, 1):upper() .. g.who:sub(2)
      add({ kind = kind, name = #ps == 1 and env.placeName(ps[1]) or (#ps > 1 and (#ps .. " places - see the map")) or lead, sub = join(lead .. ": " .. g.who, M.TIME[g.t or ""], g.w, M.levels(g.lv)),
        who = who, opens = ps[1] and #ps == 1 and ps[1].opens or nil, spots = ps, lv = g.lv, many = #ps > 1 and ps or nil })
    end
  end
  people(t.gift[dex], "gift", "Gift")
  for _, e in ipairs(env.family or {}) do
    if e.kind == "evo" then add({ kind = "evo", name = "Evolve " .. env.monName(e.from), sub = e.words, link = e.from, opens = "A: AREA of " .. env.monName(e.from) })
    else add({ kind = "egg", name = "Egg of " .. env.monName(e.from), sub = e.words, link = e.from, opens = "A: AREA of " .. env.monName(e.from), spots = { M.DAYCARE } }) end
  end
  for _, s in ipairs(env.story or {}) do
    local who = join(s.cls, s.name)
    local first = s.rooms[1]
    local later = {}
    for i = 2, #s.rooms do local n = env.placeName({ room = s.rooms[i] }); later[#later + 1] = n end
    local ps = {}
    for i, r in ipairs(s.rooms) do ps[i] = { room = r } end
    add({ kind = "shadow", name = first and env.placeName(ps[1]) or "The original story", sub = "Shadow: held by " .. (who ~= "" and who or "a trainer") .. (s.lv and s.lv > 0 and ("  Lv " .. s.lv) or ""),
      opens = "The original story" .. (#later > 0 and (". Missed it? Again at " .. table.concat(later, ", ")) or ""), spots = ps, lv = s.lv })
  end
  people(t.shadow[dex], "shadow", "Shadow")
  -- easiest first: wild places by level, then gifts, evolution, Shadows, eggs, once-only meetings
  local RANK = { wild = 1, gift = 2, evo = 3, shadow = 4, egg = 5, once = 6 }
  for i, r in ipairs(rows) do r.ix = i end
  table.sort(rows, function(a, b)
    if RANK[a.kind] ~= RANK[b.kind] then return RANK[a.kind] < RANK[b.kind] end
    return a.ix < b.ix
  end)
  return rows
end

-- ---- the page's data ------------------------------------------------------------------------------------------------------
local function loadLua(f, name)
  local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/" .. name .. ".lua")
  return ok and type(v) == "table" and v or {}
end
function M.disc(f)
  if not f._dexw1disc then
    local dex2 = loadLua(f, "colosseum_dex2")
    f._dexw1disc = { evo = loadLua(f, "colosseum_round30").evo or {}, eggGroups = dex2.eggGroups or {}, gender = dex2.gender or {} }
  end
  return f._dexw1disc
end

-- the world map's data for the spots: a screen object that is never opened (every place counts as shown)
function M.mapOf(session, f)
  if f._dexw1map ~= nil then return f._dexw1map or nil end
  f._dexw1map = false
  local ok, scr = pcall(function()
    local WS = require("src.colosseum.worldmap.WorldMapScreen")
    local WM = require("src.colosseum.worldmap.WorldMap")
    local d = WS.data(f)
    local ui = require("src.colosseum.field.GameUi").get(f)
    if not (d and ui) then return nil end
    local s = setmetatable({ f = f, d = d, ui = ui, st = WM.new(d.model, nil, function() return true end), pos = {} }, { __index = WS })
    s.full, s.atlas = WS.textures(ui)
    for _, el in ipairs(d.els) do s.pos[el.i] = { el.e.x, el.e.y } end
    s.posOf = function(e) local p = s.pos[e]; if p then return p[1], p[2] end end
    -- Heart of Orre's towns at their own spots (TownMap's list, all of them)
    local TM = require("src.colosseum.plus.town.TownMap")
    local all = TM.towns(session.watcher.content, { visited = setmetatable({}, { __index = function() return true end }) }, { fly = true })
    s.plusTowns = {}
    for k, t in ipairs(all) do
      if t.at then local el = "dexw1:" .. k; s.pos[el] = { t.at[1], t.at[2] }; s.plusTowns[#s.plusTowns + 1] = { id = t.id, el = el, title = t.title } end
    end
    -- the part of the picture the marks use (the lower part is the screen's own text panel)
    local x0, y0, x1, y1 = 640, 480, 0, 0
    local function box(x, y) x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x + 33), math.max(y1, y + 33) end
    for _, p in ipairs(s.st.places) do local x, y = s.posOf(p.part); if x then box(x, y) end end
    for _, t in ipairs(s.plusTowns) do local x, y = s.posOf(t.el); box(x, y) end
    if x1 <= x0 then x0, y0, x1, y1 = 0, 0, 640, 320 end
    x0, y0, x1, y1 = math.max(0, x0 - 24), math.max(0, y0 - 24), math.min(640, x1 + 24), math.min(480, y1 + 24)
    local B = M.MAP
    local k = math.min(B.w / (x1 - x0), B.h / (y1 - y0))
    s.crop = { x = x0, y = y0, w = x1 - x0, h = y1 - y0, k = k, dx = B.x + (B.w - (x1 - x0) * k) / 2, dy = B.y + (B.h - (y1 - y0) * k) / 2 }
    return s
  end)
  if ok and scr then f._dexw1map = scr elseif not ok then M.lastError = tostring(scr) end
  return f._dexw1map or nil
end

-- a place's spot in the map box -> x, y, road { ax, ay, bx, by } | nil
function M.spot(session, scr, p)
  if p._sx ~= nil then return p._sx or nil, p._sy, p._road end
  p._sx = false
  local ok, x, y, road = pcall(function()
    local c = session.watcher.content
    local a = require("src.colosseum.plus.ux.QuestDest").areaOf(c, p.at or p.room)
    if not a then return nil end
    return require("src.colosseum.plus.PlusMap").spotXY(session, scr, a, p.z and { z = p.z } or nil)
  end)
  if ok and x and y then
    local c = scr.crop
    p._sx, p._sy = c.dx + (x - c.x) * c.k, c.dy + (y - c.y) * c.k
    if road and not p.z then
      p._road = { c.dx + (road[1] - c.x) * c.k, c.dy + (road[2] - c.y) * c.k, c.dx + (road[3] - c.x) * c.k, c.dy + (road[4] - c.y) * c.k }
    end
  elseif not ok then M.lastError = tostring(x) end
  return p._sx or nil, p._sy, p._road
end

-- a place's name: its own (Heart of Orre), else the player's disc's; for an inside, where its way in is
function M.placeName(f, p)
  if p.name then return p.name end
  local ok, n = pcall(function() return (require("src.online.PlaceNames").coloRoom(f, p.room, "colosseum")) end)
  return ok and type(n) == "string" and n or "Orre"
end
function M.wayIn(f, p)
  if not p.at then return nil end
  local at = p.at
  if at:sub(1, 5) == "plus:" then
    local ok, n = pcall(function() local PN = require("src.online.PlaceNames"); return PN.titleCase(PN.plusTitle(at)) end)
    return ok and type(n) == "string" and n or nil
  end
  return M.placeName(f, { room = at })
end

-- (re)build the rows and their wrapped lines
local function build(a, bag)
  local f = bag.f
  local Memo2 = require("src.colosseum.field.Memo2")
  local session = M.session()
  local d = Memo2.data(f)
  local rec = Memo2.load()
  local shop = bag:shop()
  local ui = require("src.colosseum.field.GameUi").get(f)
  local function item(id) local n; pcall(function() n = shop:itemName(id) end); return type(n) == "string" and n ~= "" and n or "an item" end
  local function monName(sp)
    if rec.seen[sp] or rec.caught[sp] then return Memo2.name(d, sp) end
    return ("No.%03d %s"):format(d.toDex[sp] or sp, Memo2.HIDDEN)
  end
  local dex = d.toDex[a.sp] or a.sp
  local SS = require("src.colosseum.plus.dex.StoryShadows")
  local job = SS.job(f)
  -- a story Shadow: its room comes from the scripts (read a few a frame while the page is up)
  local disc = M.disc(f)
  local isStory = false
  pcall(function() for _, r in pairs(require("src.colosseum.battle.Battle19").data(f).shadow or {}) do if type(r) == "table" and not r.plus and r.species == a.sp then isStory = true end end end)
  a.job = isStory and not job.done and job or nil
  a.rows = M.rows(dex, { t = M.table(), placeName = function(p) return M.placeName(f, p) end, monName = monName,
    family = M.family(a.sp, disc, function(s) return d.toDex[s] end, item), story = isStory and job.done and SS.find(f, job, a.sp) or nil })
  a.head = ("No.%03d  %s"):format(dex, (rec.seen[a.sp] or rec.caught[a.sp]) and Memo2.name(d, a.sp) or Memo2.HIDDEN)
  a.scr = M.mapOf(session, f)
  a.marks, a.nMap = {}, 0
  for i, r in ipairs(a.rows) do
    local at = {}
    for _, p in ipairs(r.spots or {}) do
      local x, y, road = nil, nil, nil
      if a.scr then x, y, road = M.spot(session, a.scr, p) end
      if x then
        at[#at + 1] = { x = x, y = y, road = road }
        local key = math.floor(x / 5) .. ":" .. math.floor(y / 5)
        if not a.marks[key] then a.marks[key] = { x = x, y = y, row = i }; a.nMap = a.nMap + 1 end
      end
    end
    r.at = at
    -- the texts, fitted once
    local w = (M.LIST.w - 14)
    r.t1 = r.name
    while #r.t1 > 6 and ui and ui:textWidth(1, r.t1) * M.SC > w do r.t1 = r.t1:sub(1, -4):gsub("[%s%-]+$", "") .. ".." end
    r.t2 = r.sub
    while #r.t2 > 6 and ui and ui:textWidth(1, r.t2) * M.SC2 > w do r.t2 = r.t2:sub(1, -4):gsub("%s+$", "") .. ".." end
    local info = {}
    local function para(s, o, sc) for _, l in ipairs(ui and ui:wrap(1, s, (M.INFO.w - 12) / sc) or { s }) do if #info < 4 then info[#info + 1] = { l, o } end end end
    local way = r.spots and #r.spots == 1 and M.wayIn(f, r.spots[1]) or nil
    if r.many then
      local ns = {}
      for _, p in ipairs(r.many) do ns[#ns + 1] = (M.placeName(f, p):match("^(R%d+)%s") or M.placeName(f, p)) end
      para(table.concat(ns, ", "), O.gold2, M.SC2)
    else para(r.name .. (way and way ~= r.name and ("  (way in: " .. way .. ")") or ""), O.gold2, M.SC2) end
    para(r.sub, O.white2, M.SC2)
    if r.opens then para(r.opens, r.link and O.green2 or O.dim2, M.SC2) end
    r.info = info
  end
  a.list = {}
  for _, m in pairs(a.marks) do a.list[#a.list + 1] = m end
  a.sel = math.max(1, math.min(a.sel or 1, #a.rows))
  M.stats.rows = M.stats.rows + #a.rows
end

function M.open(bag, u, sp, back)
  if not M.on() then return false end
  local a = { sp = sp, sel = 1, top = 1, back = back, t0 = love.timer.getTime() }
  local ok, err = pcall(build, a, bag)
  if not ok then M.lastError = tostring(err); return false end
  u.memo.area = a
  M.stats.opened = M.stats.opened + 1
  return true
end

-- ---- input ----------------------------------------------------------------------------------------------------------------
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }
local function sound(bag, what)
  pcall(function() require("src.colosseum.field.FieldPartyActions").sound({ f = bag.f }, require("src.colosseum.field.GameWindows").get(bag.f), require("src.colosseum.field.Memo2").ROWS_WIN, what) end)
end

function M.follow(bag, u, r)
  local a = u.memo.area
  if not (r and r.link) then return false end
  local ok = M.open(bag, u, r.link, a)
  if ok then sound(bag, "decide") end
  return ok
end

function M.key(bag, u, key)
  local a = u.memo.area
  local n = math.max(1, #a.rows)
  local per = math.max(1, a.shown or 8)
  if key == "up" or key == "w" then a.sel = (a.sel - 2) % n + 1; sound(bag, "move")
  elseif key == "down" or key == "s" then a.sel = a.sel % n + 1; sound(bag, "move")
  elseif key == "pageup" or key == "q" or key == "left" or key == "a" then a.sel = math.max(1, a.sel - per); sound(bag, "move")
  elseif key == "pagedown" or key == "e" or key == "right" or key == "d" then a.sel = math.min(n, a.sel + per); sound(bag, "move")
  elseif AK[key] then M.follow(bag, u, a.rows[a.sel])
  elseif BK[key] then u.memo.area = a.back; sound(bag, "cancel") end
  return true
end

local function inside(b, x, y) return x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h end
function M.touch(bag, u, x, y)
  local a = u.memo.area
  if inside(M.BACK, x, y) then return M.key(bag, u, "escape") end
  if inside(M.LIST, x, y) then
    local i = a.top + math.floor((y - M.LIST.y - 4) / M.ROWH)
    if i < a.top + (a.shown or 8) and a.rows[i] then
      if i == a.sel then M.follow(bag, u, a.rows[i]) else a.sel = i; sound(bag, "move") end
    end
    return true
  end
  if inside(M.INFO, x, y) then M.follow(bag, u, a.rows[a.sel]); return true end
  if inside(M.MAP, x, y) then
    local best, bd
    for _, m in ipairs(a.list) do local dd = (m.x - x) ^ 2 + (m.y - y) ^ 2; if not bd or dd < bd then best, bd = m, dd end end
    if best and bd < 26 * 26 then a.sel = best.row; sound(bag, "move") end
  end
  return true
end

-- ---- drawing (inside the P*DA's 640 x 480 space) -----------------------------------------------------------------------------
local function pin(g, x, y, s, r, gg, b)
  g.setColor(0, 0, 0, 0.8); g.polygon("fill", x, y - s - 2, x + s + 2, y, x, y + s + 2, x - s - 2, y)
  g.setColor(r, gg, b, 1); g.polygon("fill", x, y - s, x + s, y, x, y + s, x - s, y)
end

function M.draw(bag, W, ui, u)
  local a = u.memo.area
  local g = love.graphics
  if a.job then
    local SS = require("src.colosseum.plus.dex.StoryShadows")
    if SS.step(a.job, 0.004) then pcall(build, a, bag) end
  end
  local th = ui:lineHeight(1)
  local now = love.timer.getTime()
  local pulse = 0.5 + 0.5 * math.sin(now * 4)
  -- the page's own ground (over the memo's place; the title bar above it stays the P*DA's)
  g.setColor(0.02, 0.07, 0.05, 0.94); g.rectangle("fill", 12, 70, 616, 390, 6, 6)
  ui:text(1, a.head, 24, 75, O.gold)
  ui:text(1, "AREA", 562, 75, O.green)
  -- the map
  local B, scr = M.MAP, a.scr
  g.setColor(0, 0, 0, 0.6); g.rectangle("fill", B.x, B.y, B.w, B.h)
  if scr and scr.full then
    local c = scr.crop
    g.setColor(0.72, 0.72, 0.72, 1)
    ui:drawRect(scr.full, c.x, c.y, c.w, c.h, c.dx, c.dy, c.w * c.k, c.h * c.k)
  end
  g.setColor(0.3, 0.75, 0.45, 0.9); g.setLineWidth(1); g.rectangle("line", B.x, B.y, B.w, B.h)
  for _, m in ipairs(a.list) do pin(g, m.x, m.y, 5, 0.95, 0.30, 0.24) end
  local r = a.rows[a.sel]
  for _, s in ipairs(r and r.at or {}) do
    if s.road then g.setLineWidth(4); g.setColor(1, 0.8, 0.25, 0.35 + 0.3 * pulse); g.line(s.road[1], s.road[2], s.road[3], s.road[4]) end
  end
  for _, s in ipairs(r and r.at or {}) do
    g.setLineWidth(2.5); g.setColor(1, 0.86, 0.35, 1); g.circle("line", s.x, s.y, 11 + pulse * 4)
    pin(g, s.x, s.y, 6, 1, 0.86, 0.35)
  end
  g.setLineWidth(1)
  if a.nMap == 0 and #a.rows > 0 then ui:text(1, "No place on the map", B.x + 10, B.y + B.h - 24, O.dim1) end
  -- the places
  local K = M.LIST
  local per = math.floor((K.h - 8) / M.ROWH)
  a.shown = per
  if a.sel < a.top then a.top = a.sel elseif a.sel > a.top + per - 1 then a.top = a.sel - per + 1 end
  g.setColor(0, 0, 0, 0.45); g.rectangle("fill", K.x, K.y, K.w, K.h)
  for i = a.top, math.min(#a.rows, a.top + per - 1) do
    local q = a.rows[i]
    local y = K.y + 4 + (i - a.top) * M.ROWH
    if i == a.sel then g.setColor(0.12, 0.42, 0.24, 0.9); g.rectangle("fill", K.x + 2, y, K.w - 4, M.ROWH - 3, 4, 4) end
    ui:text(1, q.t1, K.x + 8, y + 1, i == a.sel and O.gold1 or (q.link and O.blue1 or O.white1))
    ui:text(1, q.t2, K.x + 8, y + 1 + th * M.SC, i == a.sel and O.white2 or O.dim2)
  end
  g.setColor(0.3, 0.75, 0.45, 0.9); g.rectangle("line", K.x, K.y, K.w, K.h)
  if #a.rows > per then -- the scroll bar
    local h = K.h * per / #a.rows
    g.setColor(0.3, 0.9, 0.5, 0.9); g.rectangle("fill", K.x + K.w - 4, K.y + (K.h - h) * (a.top - 1) / math.max(1, #a.rows - per), 3, h)
  end
  if a.job then ui:text(1, "Looking through the story...", K.x + 8, K.y + K.h - 22, O.blue2) end
  -- the chosen place in full
  local I = M.INFO
  g.setColor(0, 0, 0, 0.45); g.rectangle("fill", I.x, I.y, I.w, I.h)
  local y = I.y + 3
  for _, l in ipairs(r and r.info or {}) do ui:text(1, l[1], I.x + 6, y, l[2]); y = y + th * M.SC2 + 1 end
  -- the keys
  ui:text(1, (r and r.link) and "Up/Down choose   A its area" or "Up/Down choose", 24, 432, O.dim1)
  local K2 = M.BACK
  g.setColor(0.1, 0.3, 0.2, 0.9); g.rectangle("fill", K2.x, K2.y, K2.w, K2.h, 5, 5)
  ui:text(1, "B  BACK", K2.x + 80, K2.y + (K2.h - th * M.SC) / 2, O.white1)
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
  return true
end

return M
