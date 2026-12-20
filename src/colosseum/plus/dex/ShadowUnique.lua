-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ROSTER round 1: ONE SHADOW PER SPECIES (the user's rule of 2026-12-18; COLOSSEUM_PLUS.md 3.7 / 10.6).
--
-- "make sure theres no duplicates of any shadow pokemon able to be captured no pokemon are off limits of being shadow
-- from trainers": in a COLOSSEUM+ run every SPECIES can be snagged as a Shadow at most once in the whole game, across
--   * the disc's own Shadow rows (read at RUN TIME from the player's imported cache: colosseum_battle19's `shadow`
--     table - never written into the repo),
--   * the + roster (plus/data/shadow/roster.lua, sh01..),
--   * the legendary quests (shadow/legendaries.lua) and the starters' main quest (shadow/starters.lua) - each of their
--     Shadows must BE a roster row (the same individual); one without a row counts as a source of its own,
--   * the + trainers' Shadow mons (`shadow = "shXX"`): the species they field must be the row's species.
-- The same row fielded twice is the same individual, not a duplicate (shared rows, the 3.7 re-issue, E2's recovery
-- cells); co-op's `copies = "per_player"` is one per player. And NO species is off limits: nothing here (or anywhere)
-- refuses a species for being a legendary, a starter, a baby or an evolved form.
--
--   M.check(opts) -> { dups = { { species, name, rows = { "disc 12", "sh26", ... } } }, mismatches = { text }, rows = n }
--     opts.roster / opts.legends / opts.starters  the data files (default: required from plus/data/shadow)
--     opts.disc       { { id, species } } the disc's Shadow rows (default none; M.discRows(cache) reads them)
--     opts.trainers   PlusContent's c.trainers (optional: the species-vs-row check)
--     opts.names      { [species index] = name } (default: dex_plan's names)
--   M.discRows(cache) -> the disc's rows from an imported cache (nil when it cannot be read)
--   M.apply(c)        PlusContent.load's hook: every duplicate / mismatch becomes a content error (logged; its toast in
--                     the developer view, plus/ux/ContentSafety); the disc's rows come from the cache when one is open
-- Pure apart from M.apply's cache read (pcall'd).

local M = {}
M.stats = { checks = 0, dups = 0, mismatches = 0, discRows = 0 }

local function req(name)
  local ok, v = pcall(require, name)
  return ok and type(v) == "table" and v or nil
end

function M.names()
  local plan = req("src.colosseum.plus.data.encounters.dex_plan")
  local out = {}
  for _, s in pairs(plan and plan.species or {}) do if s.index then out[s.index] = s.name end end
  return out
end

-- the disc's Shadow rows from the imported cache: { { id = n, species = index } } (the order of the disc's ids)
function M.discRows(cache)
  if not cache then
    local okC, C = pcall(require, "src.colosseum.ColosseumCache")
    if not okC then return nil end
    local okO, ca = pcall(C.open, "colosseum")
    if not okO then return nil end
    cache = ca
  end
  local okP, B = pcall(require, "src.colosseum.Battle19Import")
  if not okP then return nil end
  local okL, d = pcall(cache.loadLua, cache, B.PATH)
  if not (okL and type(d) == "table" and type(d.shadow) == "table") then return nil end
  local ids = {}
  for id, r in pairs(d.shadow) do
    if type(id) == "number" and type(r) == "table" and type(r.species) == "number" and r.species > 0 and not r.plus then ids[#ids + 1] = id end
  end
  table.sort(ids)
  local out = {}
  for _, id in ipairs(ids) do out[#out + 1] = { id = id, species = d.shadow[id].species } end
  return out
end

function M.check(opts)
  opts = opts or {}
  local roster = opts.roster or req("src.colosseum.plus.data.shadow.roster") or { list = {} }
  local legends = opts.legends or req("src.colosseum.plus.data.shadow.legendaries") or { quests = {} }
  local starters = opts.starters or req("src.colosseum.plus.data.shadow.starters") or { quests = {} }
  local names = opts.names or M.names()
  local rep = { dups = {}, mismatches = {}, rows = 0 }
  local by, order = {}, {}
  local function add(species, label, name)
    if type(species) ~= "number" then return end
    if not by[species] then by[species] = { name = name or names[species] or ("#" .. species), rows = {} }; order[#order + 1] = species end
    local b = by[species]
    if name and b.name:sub(1, 1) == "#" then b.name = name end
    b.rows[#b.rows + 1] = label
    rep.rows = rep.rows + 1
  end
  for _, r in ipairs(opts.disc or {}) do add(r.species, "disc " .. tostring(r.id)) end
  local rowById, rowOfSpecies = {}, {}
  for _, r in ipairs(roster.list or {}) do
    add(r.species, tostring(r.id), r.name)
    rowById[r.id] = r
    rowOfSpecies[r.species] = rowOfSpecies[r.species] or r
  end
  -- quests: their Shadows are roster rows (the same individual); one with no row is a source of its own
  for _, q in ipairs(legends.quests or {}) do
    local r = rowOfSpecies[q.species]
    if not r then add(q.species, tostring(q.id), q.name) end
  end
  for _, q in ipairs(starters.quests or {}) do
    for _, s in ipairs(q.snags or {}) do
      local r = s.roster and rowById[s.roster]
      if not r then add(s.species, tostring(q.id) .. " " .. tostring(s.name), s.name)
      elseif r.species ~= s.species then rep.mismatches[#rep.mismatches + 1] = ("%s: %s is roster %s, but the row is #%s"):format(tostring(q.id), tostring(s.name), tostring(s.roster), tostring(r.species)) end
    end
  end
  for _, sp in ipairs(order) do
    local b = by[sp]
    if #b.rows > 1 then rep.dups[#rep.dups + 1] = { species = sp, name = b.name, rows = b.rows } end
  end
  -- the trainers' Shadow mons field their row's species
  local keys = {}
  for k in pairs(opts.trainers or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local t = opts.trainers[k]
    for j, m in ipairs(type(t) == "table" and t.mons or {}) do
      if type(m) == "table" and m.shadow then
        local r = rowById[m.shadow]
        if not r then rep.mismatches[#rep.mismatches + 1] = ("trainer %s mon %d: Shadow %s is not a roster row"):format(k, j, tostring(m.shadow))
        elseif m.species ~= r.species then
          rep.mismatches[#rep.mismatches + 1] = ("trainer %s mon %d: fields #%s as Shadow %s, but %s is #%d %s"):format(k, j, tostring(m.species), tostring(m.shadow), tostring(m.shadow), r.species, tostring(r.name))
        end
      end
    end
  end
  M.stats.checks = M.stats.checks + 1
  M.stats.dups, M.stats.mismatches = #rep.dups, #rep.mismatches
  return rep
end

function M.lines(rep)
  local out = {}
  for _, d in ipairs(rep.dups or {}) do
    out[#out + 1] = ("shadow roster: %s (#%d) is a Shadow %d times (%s) - one Shadow per species"):format(tostring(d.name), d.species, #d.rows, table.concat(d.rows, ", "))
  end
  for _, s in ipairs(rep.mismatches or {}) do out[#out + 1] = "shadow roster: " .. s end
  return out
end

-- PlusContent.load's hook (roster1)
function M.apply(c, opts)
  if type(c) ~= "table" then return 0 end
  opts = opts or {}
  local disc = opts.disc
  if disc == nil and love and love.filesystem then disc = M.discRows(opts.cache) end -- run time only: the player's imported cache
  M.stats.discRows = disc and #disc or 0
  local rep = M.check({ disc = disc, trainers = c.trainers })
  local lines = M.lines(rep)
  c.errors = c.errors or {}
  for _, l in ipairs(lines) do c.errors[#c.errors + 1] = l end
  c.shadowUnique = { rows = rep.rows, dups = #rep.dups, mismatches = #rep.mismatches, disc = M.stats.discRows }
  pcall(function() require("src.core.Logger").info("colosseum+ shadow unique: %d Shadows checked (%d disc rows from the cache), %d duplicate species, %d trainer mismatches",
    rep.rows, M.stats.discRows, #rep.dups, #rep.mismatches) end)
  return #lines
end

return M
