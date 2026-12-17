-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ DEX round 1: the AVAILABILITY VALIDATOR (pure; COLOSSEUM_PLUS.md 10.10).
--
--   M.check(plan, encounterRecs, roster, quests, opts) -> report
--     plan          data/encounters/dex_plan.lua    { areas, routes, species = { [dex] = { name, index, method, ... } } }
--     encounterRecs list of encounter records       { { ns, tables = { { id, area, method, time, mons } } } }
--     roster        data/shadow/roster.lua          { list = { { species, dex, level, area, legend, quest } } }
--     quests        data/shadow/legendaries.lua     { quests = { { id, dex, area, credits } }, disc = { { dex } } }
--     opts.total    species count (default 386)
--   report = { errors = { text }, counts = { wild, shadow, disc_shadow, gift, egg, evo }, signature = { [area] = { dex } } }
--
-- Rules (the plan's own, section 10.2):
--   * every species 1..total exactly once, a valid method, its index unique (1..251 = dex, Hoenn 277..411)
--   * wild = in at least one table and its `areas` match the tables; shadow = in the + roster;
--     gift = says how; egg = its parent obtainable; evo = its base obtainable (chains followed)
--   * no species only by a trade evolution (TRADE: those stay wild or Shadow somewhere)
--   * every LEGENDARY is a Shadow: a roster row with legend + quest, or one of the disc's own Shadows
--   * every table belongs to a plan area; levels inside the area's band (lo .. hi + 4), min <= max
--   * every area has tables, at least one SIGNATURE species no other area has, and no two areas share
--     the same species set
--   * every route target is a table
--   * (DEX round 2) a species of another method found in tables lists those areas in `wildToo`

local M = {}

M.TOTAL = 386
M.SLACK = 4 -- levels may run this far over an area's band (evolved / rare entries)
M.METHODS = { wild = true, shadow = true, disc_shadow = true, gift = true, egg = true, evo = true }
M.TRADE = { "Alakazam", "Machamp", "Golem", "Gengar", "Steelix", "Scizor", "Politoed", "Slowking", "Kingdra",
  "Porygon2", "Huntail", "Gorebyss" }

local function sorted(t) table.sort(t) return t end

function M.check(plan, recs, roster, quests, opts)
  opts = opts or {}
  local total = opts.total or M.TOTAL
  local errs = {}
  local function err(fmt, ...) errs[#errs + 1] = fmt:format(...) end
  local rep = { errors = errs, counts = { wild = 0, shadow = 0, disc_shadow = 0, gift = 0, egg = 0, evo = 0 }, signature = {} }
  if type(plan) ~= "table" or type(plan.species) ~= "table" then err("no plan"); return rep end
  local sp = plan.species
  local byName, seenIndex = {}, {}
  for d = 1, total do
    local s = sp[d]
    if type(s) ~= "table" then err("species #%d missing", d)
    else
      byName[s.name] = d
      if not M.METHODS[s.method] then err("#%d %s: method %s", d, tostring(s.name), tostring(s.method))
      else rep.counts[s.method] = rep.counts[s.method] + 1 end
      if type(s.index) ~= "number" then err("#%d: no index", d)
      else
        if d <= 251 and s.index ~= d then err("#%d %s: index %d (Gen 1-2 index = dex)", d, s.name, s.index) end
        if d > 251 and (s.index < 277 or s.index > 411) then err("#%d %s: Hoenn index %d out of 277..411", d, s.name, s.index) end
        if seenIndex[s.index] then err("#%d %s: index %d used twice", d, s.name, s.index) end
        seenIndex[s.index] = true
      end
    end
  end
  for d in pairs(sp) do if type(d) ~= "number" or d < 1 or d > total then err("extra species key %s", tostring(d)) end end
  -- areas
  local areas = {}
  for _, a in ipairs(plan.areas or {}) do
    if areas[a.id] then err("area %s twice", a.id) end
    areas[a.id] = { def = a, species = {}, tables = 0 }
  end
  -- tables
  local tables, wildAt = {}, {}
  for _, rec in ipairs(recs or {}) do
    for _, t in ipairs(rec.tables or {}) do
      local ref = tostring(rec.ns) .. "." .. tostring(t.id)
      if tables[ref] then err("table %s twice", ref) end
      tables[ref] = t
      local a = areas[t.area]
      if not a then err("table %s: area %s not in the plan", ref, tostring(t.area))
      else
        a.tables = a.tables + 1
        local lo, hi = a.def.band[1], a.def.band[2]
        for _, m in ipairs(t.mons or {}) do
          local d = m.dex
          local s = sp[d]
          if not s then err("table %s: dex %s not a species", ref, tostring(d))
          elseif s.index ~= m.species then err("table %s: %s index %s, plan %d", ref, s.name, tostring(m.species), s.index) end
          if not (m.min and m.max and m.min <= m.max) then err("table %s: bad levels", ref)
          elseif m.min < lo or m.max > hi + M.SLACK or m.min < 2 or m.max > 100 then
            err("table %s: #%s Lv %d-%d outside the band %d-%d", ref, tostring(d), m.min, m.max, lo, hi)
          end
          if (m.weight or 1) <= 0 then err("table %s: weight <= 0", ref) end
          if d then
            a.species[d] = true
            wildAt[d] = wildAt[d] or {}
            wildAt[d][t.area] = true
          end
        end
      end
    end
  end
  -- areas: tables, signature species, distinct species sets
  local sets = {}
  for id, a in pairs(areas) do
    if a.tables == 0 then err("area %s has no table", id) end
    local list, sig = {}, {}
    for d in pairs(a.species) do
      list[#list + 1] = d
      local only = true
      for other in pairs(wildAt[d] or {}) do if other ~= id then only = false end end
      if only then sig[#sig + 1] = d end
    end
    rep.signature[id] = sorted(sig)
    if a.tables > 0 and #sig == 0 then err("area %s has no signature species", id) end
    local k = table.concat(sorted(list), ",")
    if sets[k] then err("areas %s and %s have the same species", sets[k], id) end
    sets[k] = id
  end
  -- the roster
  local shadowOf, legendRow = {}, {}
  for _, r in ipairs(roster and roster.list or {}) do
    local s = sp[r.dex]
    if not s then err("roster %s: dex %s", tostring(r.id), tostring(r.dex))
    else
      if s.index ~= r.species then err("roster %s: index %s for %s", tostring(r.id), tostring(r.species), s.name) end
      shadowOf[r.dex] = true
      if r.legend then legendRow[r.dex] = r end
      if not (type(r.level) == "number" and r.level >= 2 and r.level <= 100) then err("roster %s: level", tostring(r.id)) end
      if s.legend and not r.legend then err("roster %s: %s is a legendary but not marked", tostring(r.id), s.name) end
    end
  end
  -- quests
  local questById, discLegend = {}, {}
  for _, q in ipairs(quests and quests.quests or {}) do
    questById[q.id] = q
    if not legendRow[q.dex] then err("quest %s: no roster row for #%s", tostring(q.id), tostring(q.dex)) end
    if q.credits ~= "before" and q.credits ~= "after" then err("quest %s: credits before/after", tostring(q.id)) end
  end
  for _, b in ipairs(quests and quests.disc or {}) do discLegend[b.dex] = true end
  -- species methods
  local memo = {}
  local function obtainable(d, depth)
    if memo[d] ~= nil then return memo[d] end
    if (depth or 0) > 6 then return false end
    local s = sp[d]
    local ok = false
    if s then
      if s.method == "wild" then ok = wildAt[d] ~= nil
      elseif s.method == "shadow" then ok = shadowOf[d] == true
      elseif s.method == "disc_shadow" or s.method == "gift" then ok = true
      elseif s.method == "egg" then ok = byName[s.parent] ~= nil and sp[byName[s.parent]].method ~= "egg" and obtainable(byName[s.parent], (depth or 0) + 1)
      elseif s.method == "evo" then ok = byName[s.from] ~= nil and obtainable(byName[s.from], (depth or 0) + 1) end
    end
    memo[d] = ok
    return ok
  end
  for d = 1, total do
    local s = sp[d]
    if s then
      if not obtainable(d) then err("#%d %s (%s) is not obtainable", d, s.name, s.method) end
      if s.method == "wild" then
        local listed = {}
        for _, a in ipairs(s.areas or {}) do listed[a] = true; if not (wildAt[d] or {})[a] then err("#%d %s: listed in %s but no table there", d, s.name, a) end end
        for a in pairs(wildAt[d] or {}) do if not listed[a] then err("#%d %s: in %s's tables but not listed", d, s.name, a) end end
      end
      if s.method == "gift" and type(s.how) ~= "string" then err("#%d %s: gift without how", d, s.name) end
      -- DEX round 2 (D-DEX3): a non-wild species may ALSO be wild (`wildToo` = its areas): listed <-> in the tables
      if s.method ~= "wild" then
        local too = {}
        for _, a in ipairs(s.wildToo or {}) do too[a] = true; if not (wildAt[d] or {})[a] then err("#%d %s: wildToo %s but no table there", d, s.name, a) end end
        for a in pairs(wildAt[d] or {}) do if not too[a] then err("#%d %s (%s) in %s's tables but not in wildToo", d, s.name, s.method, a) end end
      end
      if s.method == "evo" and not byName[s.from] then err("#%d %s: evo from unknown %s", d, s.name, tostring(s.from)) end
      if s.legend then
        local r = legendRow[d]
        if r then
          if not questById[r.quest] then err("#%d %s: quest %s missing", d, s.name, tostring(r.quest)) end
        elseif not (s.method == "disc_shadow" and discLegend[d]) then err("#%d %s: legendary not a Shadow", d, s.name) end
      end
    end
  end
  for _, n in ipairs(M.TRADE) do
    local d = byName[n]
    if d and sp[d].method == "evo" then err("%s only by a trade evolution", n) end
  end
  -- routes
  for from, to in pairs(plan.routes or {}) do
    if not tables[to] then err("route %s -> %s: no such table", tostring(from), tostring(to)) end
  end
  rep.tables = tables
  rep.wildAt = wildAt
  return rep
end

return M
