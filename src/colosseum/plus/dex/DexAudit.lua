-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- cpdex1: COLOSSEUM+ ALL-386 AUDIT (headless; COLOSSEUM_PLUS.md 10.10b). Takes the REAL + content (PlusContent.load),
-- the plan, the + source files and - when given - the player's imported disc data (evolutions, disc Shadow rows,
-- breeding data, read at run time from their cache; never stored here), then proves for each of the 386 species a
-- working route in ONE save:
--   WILD    a loaded table (after DexRoute) that a linked room / overlay / module really rolls, weight > 0, the
--           mon's species index matching the plan's, min <= max
--   SHADOW  a + roster row fielded by a trainer (mons[].shadow == row id) that is placed (room npc / script call)
--   DISC    the disc's own Shadow rows (colosseum_battle19 `shadow`, vanilla story)
--   GIFT    givePokemon / giveEgg / cup prizes / fossils / the disc's starter pair + Plusle
--   EVO     an obtainable base whose disc evolution row has a method the port can run in C+ (level, friendship,
--           day / night friendship via PlusItems.clockTarget, an item that can be bought / found, a trade via the
--           LINK CORD (+ the held item), beauty via berry feeding, Shedinja via PlusItems' second POKeMON)
--   EGG     an obtainable parent breeding at the Agate Day-Care (baby = chain base; Azurill / Wynaut need SEA / LAX
--           INCENSE obtainable; genderless parents need Ditto; undiscovered parents cannot breed)
-- Without disc data (the repo test) the evolution / egg links are the PLAN's own (`from` / `parent`, assumed runnable) and
-- the disc Shadows are the plan's claim; with it (the kit tool) every link is the disc's row and its method is checked.
--   M.run(opts) -> rep { rows = { [dex] = { dex, name, plan, ok, method, where, gate, routes } }, count, missing = { dex },
--                        byMethod, planMismatch, tableIssues, rosterIssues, unlinked, dead, weak, daycare, linkCord }
--     opts.content  PlusContent.load's result (default: loaded here)
--     opts.plan     dex_plan (default: required)
--     opts.disc     { evo = round30.evo, shadow = battle19.shadow, eggGroups = dex2.eggGroups, gender = dex2.gender,
--                     starters = party.starters } or nil
--     opts.root     the repo folder (default ".": run from the repo)
local M = {}
local PLUSDIR = "src/colosseum/plus/"

function M.listFiles(root)
  local dir = (root or ".") .. "/" .. PLUSDIR
  local out = {}
  local cmd = package.config:sub(1, 1) == "\\" and ('dir /s /b /a-d "' .. dir:gsub("/", "\\") .. '*.lua"') or ('find "' .. dir .. '" -name "*.lua"')
  local p = io.popen(cmd)
  if p then for line in p:lines() do out[#out + 1] = (line:gsub("\\", "/")) end; p:close() end
  return out
end

function M.run(opts)
opts = opts or {}
local PLUS = PLUSDIR
local plan = opts.plan or require("src.colosseum.plus.data.encounters.dex_plan")
local c = opts.content
if not c then
  local C = require("src.colosseum.plus.PlusContent")
  c = C.load({})
end
-- the run-time installs that add to the content's rooms (E12 fossils, ...): call the pure ones that take rooms
pcall(function() require("src.colosseum.plus.umbral.E12Link").fossils(c.rooms) end)
local DR = require("src.colosseum.plus.dex.DexRoute")
local disc = opts.disc
local r30, b19, dex2, party
if disc then
  r30 = { evo = disc.evo or {} }
  b19 = { shadow = disc.shadow or {} }
  dex2 = { eggGroups = disc.eggGroups or {}, gender = disc.gender or {} }
  party = { starters = disc.starters or {} }
else
  -- the plan's own links: an evo row's `from` (a level-up link, assumed runnable), egg rows by `parent`
  r30 = { evo = {} }
  local byName = {}
  for d = 1, 386 do local s = plan.species[d]; if s then byName[s.name] = s end end
  for d = 1, 386 do
    local s = plan.species[d]
    local from = s and ((s.method == "evo" and s.from) or s.alsoFrom) -- alsoFrom: a planned-wild species' real route
    from = from and byName[from]
    if from then r30.evo[from.index] = r30.evo[from.index] or {}; table.insert(r30.evo[from.index], { m = 4, p = 1, t = s.index }) end
  end
  b19 = { shadow = {} }
  for d = 1, 386 do local s = plan.species[d]; if s and s.method == "disc_shadow" then b19.shadow[#b19.shadow + 1] = { species = s.index, lv = 0 } end end
  dex2 = { eggGroups = {}, gender = {} }
  party = { starters = {} }
  for d = 1, 386 do local s = plan.species[d]; if s and s.method == "gift" and s.how and s.how:find("starter pair") then party.starters[#party.starters + 1] = { species = s.index, level = 0 } end end
end

-- ---- species maps ----------------------------------------------------------------------------------------------
local sp, idx2dex, name2dex = plan.species, {}, {}
for d = 1, 386 do idx2dex[sp[d].index] = d; name2dex[sp[d].name] = d end
local areaDef = {}
for _, a in ipairs(plan.areas) do areaDef[a.id] = a end

-- ---- the source files: every quoted string -> files ----------------------------------------------------------
local files = opts.files or M.listFiles(opts.root)
local quote, text = {}, {}
for _, f in ipairs(files) do
  local rel = f:match("src/colosseum/plus/(.*)$") or f
  local h = io.open(f, "rb")
  if h then
    local s = h:read("*a"); h:close()
    text[rel] = s
    for q in s:gmatch('"([^"\r\n]+)"') do
      quote[q] = quote[q] or {}
      quote[q][rel] = true
    end
  end
end
local function quotedOutside(str, own)
  local out = {}
  for f in pairs(quote[str] or {}) do if f ~= own then out[#out + 1] = f end end
  table.sort(out)
  return out
end

-- ---- recursive scan of a record: every string value with its key path ------------------------------------------
local function scan(rec, fn)
  -- never walk back into the content itself (DayNight's `_dn1` back-reference holds c)
  local seen = { [c] = true }
  for _, v in pairs(c) do if type(v) == "table" then seen[v] = true end end
  for _, coll in ipairs({ c.rooms, c.overlays, c.quests, c.trainers, c.encounters }) do
    for _, v in pairs(coll or {}) do if type(v) == "table" and v ~= rec then seen[v] = true end end
  end
  local function walk(t, path, parent)
    if seen[t] then return end
    seen[t] = true
    for k, v in pairs(t) do
      if type(v) == "string" then fn(v, k, t, path)
      elseif type(v) == "table" then walk(v, path .. "." .. tostring(k), t) end
    end
  end
  walk(rec, "", nil)
end

-- ---- rooms: linked? -----------------------------------------------------------------------------------------
local linked, linkWhy = {}, {}
local doorRefs = {}
local function noteDoor(target, from)
  doorRefs[target] = doorRefs[target] or {}
  doorRefs[target][from] = true
end
-- a door / warp target only: { to = { room = X } } or out = X / to = X (never a journal marker's `where`)
local function doorish(k, path) return ((k == "room") and (path:match("%.to$") or path:match("%.newDoor%.to$"))) or k == "out" or k == "to" end
for id, r in pairs(c.rooms) do
  scan(r, function(v, k, t, path) if c.rooms[v] and v ~= id and doorish(k, path) then noteDoor(v, id) end end)
end
for id, o in pairs(c.overlays) do
  scan(o, function(v, k, t, path) if c.rooms[v] and doorish(k, path) then noteDoor(v, "overlay:" .. id) end end)
end
for id, q in pairs(c.quests) do
  scan(q, function(v, k, t, path) if c.rooms[v] and doorish(k, path) and not path:find("where") then noteDoor(v, "quest:" .. id) end end)
end
-- module tables that open doors / warps (legend links, road segment links, world map stops): a quoted room id in a
-- non-data module counts as an entry only through warp( above; segment ends: { room = X } under `links` / `exits`
for id, r in pairs(c.rooms) do
  scan(r, function(v, k, t, path) if c.rooms[v] and v ~= id and k == "room" and (path:find("links") or path:find("exits") or path:find("ends")) then noteDoor(v, id) end end)
end
-- script warps: p.warp("plus:x"
for rel, s in pairs(text) do
  for target in s:gmatch('warp%(%s*"([^"]+)"') do if c.rooms[target] then noteDoor(target, "warp:" .. rel) end end
end
-- road segments: both ends are vanilla towns (segment.a / b .place)
for id, r in pairs(c.rooms) do
  local seg = r.segment
  if type(seg) == "table" and ((type(seg.a) == "table" and seg.a.place) or (type(seg.b) == "table" and seg.b.place)) then noteDoor(id, "segment-end:" .. tostring(seg.a and seg.a.place)) end
end
-- module / script entries: a room constant (M.ROOM = "plus:x", START_ROOM), a script's `local room = "plus:x"` or warp
for rel, s in pairs(text) do
  if not rel:find("^data/rooms/") and not rel:find("^data/dress/") and not rel:find("^polish/") and not rel:find("Shape") then
    for line in s:gmatch("[^\n]+") do
      if not line:find("where%s*=") then
        for rid in line:gmatch('"(plus:[%w_]+)"') do
          if c.rooms[rid] and (line:find("M%.[%u_]+%s*=%s*\"plus:") or line:find("local room%s*=") or line:find("room = \"plus:[%w_]+\" end")) then noteDoor(rid, "module:" .. rel) end
        end
      end
    end
  end
end
-- BFS from the overlays (vanilla towns) and the quests / warps; rooms only reached from orphan rooms stay unlinked
do
  local adj = {}
  for target, froms in pairs(doorRefs) do
    for from in pairs(froms) do adj[from] = adj[from] or {}; adj[from][target] = true end
  end
  local queue = {}
  for from in pairs(adj) do
    if not c.rooms[from] then queue[#queue + 1] = from end
  end
  -- doors are two-way in practice (a room that links out is reached back through the same door)
  for target, froms in pairs(doorRefs) do
    for from in pairs(froms) do if c.rooms[from] then adj[target] = adj[target] or {}; adj[target][from] = true end end
  end
  local qi = 1
  while queue[qi] do
    local n = queue[qi]; qi = qi + 1
    for t in pairs(adj[n] or {}) do
      if not linked[t] then linked[t] = true; linkWhy[t] = n; queue[#queue + 1] = t end
    end
  end
end

-- ---- wild: which tables are really rolled -----------------------------------------------------------------------
local live = {}   -- table ref -> { where = { "room" } }
local function markLive(ref, where)
  local to = DR.target(ref, plan.routes, c.encounters)
  if not c.encounters[to] then return end
  live[to] = live[to] or { where = {} }
  live[to].where[where] = true
end
for id, r in pairs(c.rooms) do
  scan(r, function(v, k) if c.encounters[v] or plan.routes[v] then if linked[id] then markLive(v, id) else markLive(v, "UNLINKED " .. id) end end end)
end
for id, o in pairs(c.overlays) do
  scan(o, function(v) if c.encounters[v] or plan.routes[v] then markLive(v, "overlay:" .. id) end end)
end
-- modules / scripts quoting a ref (DayNight night tables, Weather2's sand tables, WildZones' visible spawns, script
-- p.wild, ...): a line that also names a room is that room's (linked or not); otherwise the module file's
local function moduleRefs(ref)
  for f in pairs(quote[ref] or {}) do
    if not f:find("^data/encounters/") and not f:find("^data/rooms/") and not f:find("^data/overlays/") then
      local s = text[f]
      local attributed = false
      for line in s:gmatch("[^\n]+") do
        if line:find('"' .. ref .. '"', 1, true) then
          local rid = line:match('"(plus:[%w_]+)"')
          if rid and c.rooms[rid] then
            attributed = true
            markLive(ref, (linked[rid] and "" or "UNLINKED ") .. rid .. " (" .. f:match("([^/]+)%.lua$") .. ")")
          end
        end
      end
      if not attributed then markLive(ref, "file:" .. f) end
    end
  end
end
for ref in pairs(c.encounters) do moduleRefs(ref) end
for ref in pairs(plan.routes) do moduleRefs(ref) end
-- fishing: an area's fish table is rolled where the rod finds that area (a live table of the area with water, fishArea)
local areaLive = {}
for ref, L in pairs(live) do
  local t = c.encounters[ref]
  if t.area then areaLive[t.area] = areaLive[t.area] or {}; for w in pairs(L.where) do if not w:find("^UNLINKED") then areaLive[t.area][w] = true end end end
end
local fishArea = {}
for id, r in pairs(c.rooms) do scan(r, function(v, k) if k == "fishArea" then fishArea[v] = fishArea[v] or {}; fishArea[v][id] = true end end) end
for ref, t in pairs(c.encounters) do
  if t.method == "fish" and t.area and not live[ref] then
    local w
    for rid in pairs(fishArea[t.area] or {}) do if linked[rid] and (not w or "fish@" .. rid < w) then w = "fish@" .. rid end end -- dexw1: (the first by name: the same answer every run)
    if not w then for x in pairs(areaLive[t.area] or {}) do local v = "fish(area live)@" .. x; if not w or v < w then w = v end end end -- dexw1: (was the first of pairs)
    if w then live[ref] = { where = { [w] = true }, fishGuess = true } end
  end
end

-- ---- sources per species ---------------------------------------------------------------------------------------
local src = {}
for d = 1, 386 do src[d] = {} end
local function add(d, kind, where, gate, note)
  if not d then return end
  src[d][#src[d] + 1] = { kind = kind, where = where, gate = gate or "", note = note }
end

local tableIssues = {}
for ref, L in pairs(live) do
  local t = c.encounters[ref]
  local whereList = {}
  for w in pairs(L.where) do whereList[#whereList + 1] = w end
  table.sort(whereList)
  local linkedOnly = {}
  for _, w in ipairs(whereList) do if not w:find("^UNLINKED") then linkedOnly[#linkedOnly + 1] = w end end
  local a = areaDef[t.area or ""]
  for _, m in ipairs(t.mons or {}) do
    local d = m.dex or idx2dex[m.species]
    local okSp = d and sp[d] and sp[d].index == m.species
    local okW = (m.weight or 1) > 0
    local okL = (m.min or 1) <= (m.max or m.min or 1) and (m.min or 1) >= 1 and (m.max or 1) <= 100
    if not (okSp and okW and okL) then tableIssues[#tableIssues + 1] = ("%s: mon dex %s species %s weight %s lv %s-%s"):format(ref, tostring(m.dex), tostring(m.species), tostring(m.weight), tostring(m.min), tostring(m.max))
    elseif #linkedOnly > 0 then
      add(d, "wild", ("%s(%s %s) Lv%d-%d @%s"):format(ref, t.method or "walk", t.time or "any", m.min or 0, m.max or 0, linkedOnly[1]), a and (a.chapter .. " " .. a.gate) or "", L.fishGuess and "fish table: area-level check" or nil)
    else
      add(d, "wild_unlinked", ref .. " @" .. whereList[1], a and a.chapter or "")
    end
  end
end

-- trainers placed?
local trainerPlaced = {}
for id, r in pairs(c.rooms) do scan(r, function(v, k) if k == "trainer" and c.trainers[v] then trainerPlaced[v] = linked[id] and id or (trainerPlaced[v] or ("UNLINKED " .. id)) end end) end
for id, o in pairs(c.overlays) do scan(o, function(v, k) if k == "trainer" and c.trainers[v] then trainerPlaced[v] = "overlay:" .. id end end) end
for key, t in pairs(c.trainers) do
  if not trainerPlaced[key] or trainerPlaced[key]:find("^UNLINKED") then
    local ns, tid = key:match("^([^%.]+)%.(.+)$")
    local outside = quotedOutside(key, nil)
    if #outside > 0 then trainerPlaced[key] = "ref:" .. outside[1]
    else
      for rel, s in pairs(text) do
        if s:find('trainer%(%s*"' .. tid:gsub("%p", "%%%0") .. '"') or s:find('fight%(%s*"' .. tid:gsub("%p", "%%%0") .. '"') then
          if s:find('"' .. ns .. '"', 1, true) or rel:find(ns, 1, true) then trainerPlaced[key] = "script:" .. rel; break end
        end
      end
      -- a cup bracket / boss list of ids in its quest file, fought through p.trainer(<variable>)
      if not trainerPlaced[key] then
        for rel, s in pairs(text) do
          if rel:find("^data/quests/") and (rel:match("([^/]+)%.lua$") == ns) then
            local n = 0
            for _ in s:gmatch('"' .. tid:gsub("%p", "%%%0") .. '"') do n = n + 1 end
            if n >= 2 or (n >= 1 and s:find("trainer%(%s*[%a_][%w_%[%]]*%s*%)")) then trainerPlaced[key] = "quest:" .. rel end
          end
        end
      end
    end
  end
end

-- + Shadow rows
local roster = dofile(PLUS .. "data/shadow/roster.lua")
local rowFielded = {}
for key, t in pairs(c.trainers) do
  for _, m in ipairs(t.mons or {}) do
    if m.shadow then
      rowFielded[m.shadow] = rowFielded[m.shadow] or {}
      rowFielded[m.shadow][#rowFielded[m.shadow] + 1] = key
    end
  end
end
local rosterIssues = {}
for _, row in ipairs(roster.list) do
  local d = row.dex
  local where, placed
  for _, key in ipairs(rowFielded[row.id] or {}) do
    if trainerPlaced[key] and not trainerPlaced[key]:find("^UNLINKED") then placed = key; where = trainerPlaced[key]; break end
  end
  -- module-run Shadows (roamers, the enemy camp's captive, raid bosses): the row id in a non-data module
  local modFile
  if not placed then
    for f in pairs(quote[row.id] or {}) do if not f:find("^data/") then modFile = f end end
  end
  if placed then add(d, "shadow", ("%s %s Lv%d (%s @%s)"):format(row.id, row.holder, row.level, placed, where), (row.chapter or "") .. " " .. (row.gate or ""))
  elseif modFile then add(d, "shadow", ("%s %s Lv%d (module %s)"):format(row.id, row.side or "", row.level, modFile), (row.chapter or "") .. " " .. (row.gate or ""))
  else
    local why = rowFielded[row.id] and ("fielded by " .. table.concat(rowFielded[row.id], ",") .. " but not placed") or "no trainer fields it"
    add(d, "shadow_dead", row.id .. " " .. why, row.chapter)
    rosterIssues[#rosterIssues + 1] = ("%s #%d %s: %s"):format(row.id, d, row.name, why)
  end
end

-- disc Shadows (vanilla story)
local discSet = {}
for id, r in pairs(b19.shadow or {}) do
  if type(r) == "table" and not r.plus and r.species and r.species > 0 then
    local d = idx2dex[r.species]
    discSet[#discSet + 1] = d
    add(d, "disc_shadow", ("disc Shadow row %d Lv%d"):format(id, r.lv or 0), "vanilla story")
  end
end

-- gifts
for rel, s in pairs(text) do
  for spx, lv in s:gmatch('givePokemon%(%s*(%d+)%s*,%s*(%d+)') do add(idx2dex[tonumber(spx)], "gift", rel .. " Lv" .. lv, "quest") end
  for spx in s:gmatch('giveEgg%(%s*(%d+)') do add(idx2dex[tonumber(spx)], "gift_egg", rel, "quest") end
end
do -- e12: cup prizes + fossils (tables in the quest file)
  local s = text["data/quests/e12.lua"] or ""
  local pr = s:match("local PRIZE = (%b{})")
  if pr then for tier, spx, lv in pr:gmatch("(%w+) = { (%d+), (%d+) }") do add(idx2dex[tonumber(spx)], "gift", "e12 " .. tier .. " cup prize Lv" .. lv, "E12 post-game") end end
  local fo = s:match("local FOSSILS = (%b{})")
  local E12L = require("src.colosseum.plus.umbral.E12Link")
  local siteOk = {}
  for _, site in ipairs(E12L.FOSSIL_SITES) do siteOk[site.k] = linked[site.room] and site.room or nil end
  if fo then for k, spx, lv in fo:gmatch("(%w+) = { (%d+), (%d+) }") do
    if siteOk[k] then add(idx2dex[tonumber(spx)], "gift", ("e12 fossil %s (site %s) revived Lv%s"):format(k, siteOk[k], lv), "E12 post-game")
    else add(idx2dex[tonumber(spx)], "gift_dead", "fossil " .. k .. " site room not linked", "E12") end
  end end
end
-- sq05: a CHOICE (one of two per save) - not counted as a guaranteed route for either
do
  local s = text["data/quests/sq05.lua"] or ""
  local a, b = s:match("c == 2 and (%d+) or (%d+)")
  if a then
    for _, x in ipairs({ a, b }) do
      local d = idx2dex[tonumber(x)]
      for i = #src[d], 1, -1 do if src[d][i].kind == "gift" and src[d][i].where:find("sq05") then table.remove(src[d], i) end end
      add(d, "gift_choice", "sq05 Brigg: pick one of SANDSHREW / ZIGZAGOON", "quest")
    end
  end
end
-- the disc's starter pair + the story gift Plusle (vanilla)
for _, st in ipairs(party.starters or {}) do add(idx2dex[st.species], "gift", "disc starter pair Lv" .. (st.level or 0), "start") end
add(name2dex["Plusle"], "gift", "disc story gift (Duking, vanilla)", "vanilla story")

-- ---- items obtainable ------------------------------------------------------------------------------------------
local itemHave = {}
local place = dofile(PLUS .. "data/items/placement.lua")
for _, list in pairs(place.marts or {}) do for _, it in ipairs(list) do itemHave[it] = "mart" end end
for _, list in pairs(place.finds or {}) do for _, f in ipairs(list) do itemHave[f.item] = itemHave[f.item] or "find" end end
for _, g in pairs(place.gifts or {}) do if g.item then itemHave[g.item] = itemHave[g.item] or "gift" end end
for id, r in pairs(c.rooms) do
  for _, f in ipairs(r.finds or {}) do if type(f) == "table" and f.item and linked[id] then itemHave[f.item] = itemHave[f.item] or ("find " .. id) end end
end
for rel, s in pairs(text) do for it in s:gmatch("giveItem%(%s*(%d+)") do itemHave[tonumber(it)] = itemHave[tonumber(it)] or ("giveItem " .. rel) end end
local linkCord = false
for _, g in pairs(place.gifts or {}) do if g.row == "link_cord" then linkCord = true end end

-- ---- closure: evolution + breeding ------------------------------------------------------------------------------
local function evoFeasible(e)
  local m = e.m
  if m == 4 or (m >= 8 and m <= 12) or m == 14 or m == 1 then return true, ({ [1] = "friendship", [14] = "Shedinja (free slot)" })[m] or ("level " .. e.p) end
  if m == 2 or m == 3 then return true, (m == 2 and "day" or "night") .. " friendship (PlusItems.clockTarget)" end
  if m == 7 then return itemHave[e.p] ~= nil, "item " .. e.p .. (itemHave[e.p] and (" (" .. itemHave[e.p] .. ")") or " NOT OBTAINABLE") end
  if m == 5 then return linkCord, "trade (LINK CORD)" end
  if m == 6 then return linkCord and itemHave[e.p] ~= nil, "trade holding " .. e.p .. " (LINK CORD" .. (itemHave[e.p] and (", item " .. itemHave[e.p]) or ", item NOT OBTAINABLE") .. ")" end
  if m == 15 then return true, "beauty (berry feeding)" end
  return false, "method " .. tostring(m)
end
local prevOf = {}
for idx, list in pairs(r30.evo or {}) do
  for _, e in ipairs(list) do
    if e.t and e.t > 0 then prevOf[e.t] = prevOf[e.t] or {}; prevOf[e.t][#prevOf[e.t] + 1] = { from = idx, e = e } end
  end
end
local function chainBase(idx)
  local seen = {}
  while prevOf[idx] and not seen[idx] do seen[idx] = true; idx = prevOf[idx][1].from end
  return idx
end
local ditto = name2dex["Ditto"]

local have = {}
local function primaryOk(d)
  for _, s in ipairs(src[d]) do
    if s.kind == "wild" or s.kind == "shadow" or s.kind == "disc_shadow" or s.kind == "gift" or s.kind == "gift_egg" then return true end
  end
  return false
end
for d = 1, 386 do if primaryOk(d) then have[d] = true end end
local daycareOk = linked["plus:agate_daycare"] or false
local changed = true
while changed do
  changed = false
  for d = 1, 386 do
    if have[d] then
      local idx = sp[d].index
      for _, e in ipairs(r30.evo[idx] or {}) do
        local td = idx2dex[e.t]
        local ok, how = evoFeasible(e)
        if td and ok then
          local already = false
          for _, s in ipairs(src[td]) do if s.kind == "evo" and s.where:find(sp[d].name, 1, true) then already = true end end
          if not already then add(td, "evo", sp[d].name .. " -> " .. how, "") end
          if not have[td] then have[td] = true; changed = true end
        elseif td and not ok then
          local already = false
          for _, s in ipairs(src[td]) do if s.kind == "evo_dead" then already = true end end
          if not already then add(td, "evo_dead", sp[d].name .. " -> " .. how, "") end
        end
      end
      -- breeding
      if daycareOk then
        local g = dex2.eggGroups[idx]
        local undisc = g and (g[1] == 15 or g[2] == 15)
        local genderless = dex2.gender and dex2.gender[idx] == 255
        local okPair = not undisc and (not genderless or have[ditto]) and idx ~= sp[ditto].index
        if okPair and not disc then
          -- plan links: the egg rows whose `parent` is this species
          for d2 = 1, 386 do
            local s2 = sp[d2]
            local incNeed = ({ Azurill = 220, Wynaut = 221 })[s2.name] -- SEA / LAX INCENSE must be obtainable
            if ((s2.method == "egg" and s2.parent == sp[d].name) or s2.alsoParent == sp[d].name) and (not incNeed or itemHave[incNeed]) then
              local already = false
              for _, s in ipairs(src[d2]) do if s.kind == "egg" then already = true end end
              if not already then add(d2, "egg", "Day-Care from " .. sp[d].name .. " (plan link)", "Agate Day-Care") end
              if not have[d2] then have[d2] = true; changed = true end
            end
          end
        elseif okPair then
          local base = chainBase(idx)
          local babies = { base }
          -- incense babies (Gen 3): without the incense the egg is the next stage
          local inc = { [name2dex["Azurill"]] = 220, [name2dex["Wynaut"]] = 221 } -- SEA / LAX INCENSE (GBA item numbers)
          local bd = idx2dex[base]
          if inc[bd] then
            local after = nil
            for _, e in ipairs(r30.evo[base] or {}) do after = e.t end
            if not itemHave[inc[bd]] then babies = { after } else babies = { base, after } end
          end
          for _, b in ipairs(babies) do
            local bdd = idx2dex[b]
            if bdd and b ~= idx then -- an egg of its own species proves nothing
              local already = false
              for _, s in ipairs(src[bdd]) do if s.kind == "egg" then already = true end end
              if not already then add(bdd, "egg", "Day-Care from " .. sp[d].name .. (inc[bdd] and (" holding item " .. inc[bdd] .. " (" .. tostring(itemHave[inc[bdd]]) .. ")") or ""), "Agate Day-Care") end
              if not have[bdd] then have[bdd] = true; changed = true end
            end
          end
        end
      end
    end
  end
end

-- ---- the table ---------------------------------------------------------------------------------------------------
local ORDER = { wild = 1, shadow = 2, disc_shadow = 3, gift = 4, gift_egg = 5, egg = 6, evo = 7 }
local rep = { rows = {}, disc = disc ~= nil }
local count, byMethod, missing, planMismatch = 0, {}, {}, {}
for d = 1, 386 do
  local s = sp[d]
  local best
  for _, r in ipairs(src[d]) do
    if ORDER[r.kind] and (not best or ORDER[r.kind] < ORDER[best.kind]) then best = r end
  end
  -- the plan's own method first when it verifies
  local pm = s.method == "disc_shadow" and "disc_shadow" or s.method
  for _, r in ipairs(src[d]) do if r.kind == pm then best = r; break end end
  local v = have[d] and "Y" or "N"
  if have[d] then count = count + 1 else missing[#missing + 1] = d end
  local mk = best and best.kind or "-"
  byMethod[mk] = (byMethod[mk] or 0) + 1
  if best and best.kind ~= pm and not (pm == "gift" and best.kind == "gift_egg") then planMismatch[#planMismatch + 1] = ("#%d %s plan %s -> real %s"):format(d, s.name, pm, best.kind) end
  local all = {}
  for _, r in ipairs(src[d]) do all[#all + 1] = r.kind .. ":" .. r.where end
  rep.rows[d] = { dex = d, name = s.name, plan = pm, ok = have[d] == true, method = mk, where = best and best.where or "",
    gate = best and best.gate or "", routes = table.concat(all, " | ") }
end
rep.count, rep.byMethod, rep.missing, rep.planMismatch = count, byMethod, missing, planMismatch
rep.missingWhy = {}
for _, d in ipairs(missing) do
  local why = {}
  for _, r in ipairs(src[d]) do why[#why + 1] = r.kind .. ":" .. r.where end
  rep.missingWhy[#rep.missingWhy + 1] = ("MISSING #%d %s (plan %s): %s"):format(d, sp[d].name, sp[d].method, table.concat(why, " | "))
end
-- weak: every primary route of the species rests on a module quote or a fish area guess (checked by hand)
local weak = {}
for d = 1, 386 do
  local strong, any = false, false
  for _, r in ipairs(src[d]) do
    if r.kind == "wild" or r.kind == "shadow" or r.kind == "gift" or r.kind == "disc_shadow" or r.kind == "gift_egg" then
      any = true
      if not (r.where:find("@file:") or r.where:find("fish%(area")) then strong = true end
    end
  end
  if any and not strong then
    local w = {}
    for _, r in ipairs(src[d]) do if r.kind == "wild" then w[#w + 1] = r.where end end
    weak[#weak + 1] = ("#%d %s: %s"):format(d, sp[d].name, table.concat(w, " | "):sub(1, 300))
  end
end
rep.weak, rep.tableIssues, rep.rosterIssues = weak, tableIssues, rosterIssues
local unl = {}
for id in pairs(c.rooms) do if not linked[id] then unl[#unl + 1] = id end end
table.sort(unl)
local dead = {}
for ref, t in pairs(c.encounters) do if not live[ref] and not t.runtime then dead[#dead + 1] = ref end end
table.sort(dead)
rep.unlinked, rep.dead, rep.daycare, rep.linkCord = unl, dead, daycareOk, linkCord
rep.src = src
rep.live, rep.linkedRooms, rep.trainerPlaced, rep.rowFielded, rep.roster, rep.content, rep.areaDef, rep.idx2dex, rep.itemHave = live, linked, trainerPlaced, rowFielded, roster, c, areaDef, idx2dex, itemHave -- dexw1: the parts the place table's tool reads (tools/colosseum_plus/dex/make_dex_places.lua)
return rep
end

-- the report as text lines (the kit tool prints them; the test prints the failing ones)
function M.lines(rep)
  local o = {}
  o[#o + 1] = ("AUDIT: %d / 386 obtainable in one save (%s)"):format(rep.count, rep.disc and "disc links" or "plan links")
  local ms = {}
  for k, n in pairs(rep.byMethod) do ms[#ms + 1] = k .. "=" .. n end
  table.sort(ms)
  o[#o + 1] = "by method: " .. table.concat(ms, " ")
  for _, s in ipairs(rep.missingWhy) do o[#o + 1] = s end
  o[#o + 1] = "weak primary routes (module quote / fish guess only): " .. #rep.weak
  for _, s in ipairs(rep.weak) do o[#o + 1] = "  " .. s end
  o[#o + 1] = "plan vs real method differences: " .. #rep.planMismatch
  for _, s in ipairs(rep.planMismatch) do o[#o + 1] = "  " .. s end
  o[#o + 1] = "table issues: " .. #rep.tableIssues
  for _, s in ipairs(rep.tableIssues) do o[#o + 1] = "  " .. s end
  o[#o + 1] = "roster rows not live: " .. #rep.rosterIssues
  for _, s in ipairs(rep.rosterIssues) do o[#o + 1] = "  " .. s end
  o[#o + 1] = "unlinked rooms: " .. #rep.unlinked .. " " .. table.concat(rep.unlinked, " ")
  o[#o + 1] = "tables never rolled: " .. #rep.dead .. " " .. table.concat(rep.dead, " ")
  o[#o + 1] = "daycare linked: " .. tostring(rep.daycare) .. "  link cord: " .. tostring(rep.linkCord)
  return o
end

function M.tsv(rep)
  local o = { "dex\tspecies\tplan_method\tverified\tmethod\twhere\tstory_gate\tall_routes" }
  for d = 1, 386 do
    local r = rep.rows[d]
    o[#o + 1] = ("%d\t%s\t%s\t%s\t%s\t%s\t%s\t%s"):format(d, r.name, r.plan, r.ok and "Y" or "N", r.method, r.where, r.gate, r.routes)
  end
  return table.concat(o, "\n") .. "\n"
end

return M
