-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE COLOSSEUM RANDOMIZER: the picks (pure: no love, no field, no disc data).
--
-- Every pick is a hash of (the save's seed, what is picked, where), so the
-- same save always sees the same POKeMON / items, a reload replays them, and
-- nothing is written anywhere: ColoRun.lua asks these functions while the
-- game runs and hands the battle / box / mart code a randomized COPY of the
-- disc's rows (from the cache). The cache and the disc are never changed.
--
-- The options (save: runModes.random = { [key] = true }):
--   shadow       the Shadow POKeMON's species (they stay Shadow: snag, heart
--                gauge, Hyper Mode and purification follow the trainer row's
--                Shadow id, not the species)
--   trainers     every other trainer POKeMON (story, Mt. Battle, Colosseums)
--   gifts        the new game's two POKeMON and the script gifts
--   moves        trainer / gift POKeMON get a random move set
--   items        treasure boxes and script item gifts (same pocket; key items never)
--   marts        mart stock (same pocket; the POKe BALLS stay)
--   bst          SIMILAR STRENGTH: a pick keeps the base-stat-total band
--   keepLegends  POKeMON with a base stat total of 580+ keep their species
--                and are never picked as a replacement
-- FULL = all of them.
--
-- Species without a battle model on the disc: the pool only holds species
-- the cache's POKeMON model table names (ColoRun builds it), so a pick never
-- needs the model fallback.

local Hash = require("src.runmodes.RunModes").hash

local R = {}

R.CATALOG = {
  { key = "shadow", label = "SHADOW POKeMON", help = "Shadow POKeMON species are randomized. They stay Shadow: snag and purify as usual." },
  { key = "trainers", label = "TRAINER POKeMON", help = "Every other trainer's POKeMON (story, Mt. Battle, Colosseums)." },
  { key = "gifts", label = "GIFT POKeMON", help = "Your first two POKeMON and the gifts." },
  { key = "moves", label = "RANDOM MOVES", help = "Trainer and gift POKeMON get random move sets." },
  { key = "items", label = "FIELD ITEMS", help = "Treasure boxes and item gifts (same pocket; key items stay)." },
  { key = "marts", label = "MART STOCK", help = "Shops sell random items of the same pocket; POKe BALLS stay." },
  { key = "bst", label = "SIMILAR STRENGTH", help = "A random POKeMON keeps the original's strength band." },
  { key = "keepLegends", label = "KEEP LEGENDS", help = "Legendary-strength POKeMON (BST 580+) are never changed or picked." },
}
R.KEYS = {}
for _, c in ipairs(R.CATALOG) do R.KEYS[c.key] = true end
R.KEYS.spots = true -- xdrun2: XD's POKe SPOT key (src/xd/XdRun), so R.any / the link gate see a spots-only XD run; Colosseum never offers it
R.LEGEND_BST = 580
R.MIN_BAND = 20 -- candidates a strength band is widened to
R.BALL_POCKET, R.KEY_POCKET = 1, 5
R.STRUGGLE = 165

function R.full()
  local t = {}
  for _, c in ipairs(R.CATALOG) do t[c.key] = true end
  return t
end

function R.any(random)
  if type(random) ~= "table" then return false end
  for k, v in pairs(random) do if R.KEYS[k] and v then return true end end
  return false
end

local function on(random, k) return type(random) == "table" and random[k] == true end
R.on = on

local function bstOf(b)
  local s = 0
  for i = 1, 6 do s = s + (tonumber(b and b[i]) or 0) end
  return s
end
R.bstOf = bstOf

-- the species pool: { {sp, bst}, ... } sorted by bst, from the species table
-- ({ [sp] = { b = {6} } }) and hasModel(sp)
function R.pool(species, hasModel)
  local out = {}
  for sp, row in pairs(species or {}) do
    local b = bstOf(row.b)
    if type(sp) == "number" and b > 0 and (not hasModel or hasModel(sp)) then out[#out + 1] = { sp = sp, bst = b } end
  end
  table.sort(out, function(a, b) if a.bst ~= b.bst then return a.bst < b.bst end return a.sp < b.sp end)
  return out
end

-- one species for (kind, key) replacing sp
function R.species(random, seed, kind, key, sp, pool, species)
  if not pool or #pool == 0 then return sp end
  local row = species and species[sp]
  local bst = row and bstOf(row.b) or 0
  local keep = on(random, "keepLegends")
  if keep and bst >= R.LEGEND_BST then return sp end
  local cand = pool
  if keep then
    cand = {}
    for _, p in ipairs(pool) do if p.bst < R.LEGEND_BST then cand[#cand + 1] = p end end
  end
  if on(random, "bst") and bst > 0 then
    local band = {}
    local w = 0.1
    while #band < R.MIN_BAND and w < 2 do
      band = {}
      for _, p in ipairs(cand) do if math.abs(p.bst - bst) <= bst * w then band[#band + 1] = p end end
      w = w + 0.05
    end
    if #band > 0 then cand = band end
  end
  if #cand == 0 then return sp end
  local h = Hash(seed, "sp", kind, key, sp)
  local pick = cand[h % #cand + 1].sp
  if pick == sp and #cand > 1 then pick = cand[(h + 1) % #cand + 1].sp end
  return pick
end

-- four random move ids from the move table ({ [id] = row with power }); at least one attack
function R.moves(seed, key, moves)
  local ids, attacks = {}, {}
  for id, mv in pairs(moves or {}) do
    if type(id) == "number" and id > 0 and id ~= R.STRUGGLE and type(mv) == "table" and (mv.pp or 1) > 0 then
      ids[#ids + 1] = id
      if (tonumber(mv.power) or 0) > 1 then attacks[#attacks + 1] = id end
    end
  end
  table.sort(ids); table.sort(attacks)
  if #ids == 0 then return nil end
  local out, have = {}, {}
  local first = #attacks > 0 and attacks[Hash(seed, "mv0", key) % #attacks + 1] or ids[1]
  out[1], have[first] = first, true
  local i = 1
  while #out < math.min(4, #ids) and i < 64 do
    local id = ids[Hash(seed, "mv", key, i) % #ids + 1]
    if not have[id] then have[id] = true; out[#out + 1] = id end
    i = i + 1
  end
  return out
end

-- the item pool of a pocket (price > 0)
function R.itemPool(items, pocket)
  local out = {}
  for id, it in pairs(items or {}) do
    if type(id) == "number" and type(it) == "table" and it.b == pocket and (tonumber(it.p) or 0) > 0 then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

-- one item for (kind, key) replacing id (same pocket; key items and unknown ids unchanged)
function R.item(seed, kind, key, id, items)
  local it = items and items[id]
  if not it or it.b == R.KEY_POCKET or it.b == nil then return id end
  local pool = R.itemPool(items, it.b)
  if #pool == 0 then return id end
  return pool[Hash(seed, "it", kind, key, id) % #pool + 1]
end

-- a mart's list: balls kept, the rest random of their pocket, no repeats
function R.mart(seed, k, list, items)
  if type(list) ~= "table" then return list end
  local out, have = {}, {}
  for i, id in ipairs(list) do
    local it = items and items[id]
    local pick = id
    if it and it.b ~= R.BALL_POCKET and it.b ~= R.KEY_POCKET then
      local pool = R.itemPool(items, it.b)
      if #pool > 0 then
        local h = Hash(seed, "mart", k, i, id)
        for j = 0, #pool - 1 do
          local c = pool[(h + j) % #pool + 1]
          if not have[c] then pick = c; break end
        end
      end
    end
    have[pick] = true
    out[i] = pick
  end
  return out
end

-- a battle's opponents (ColosseumTables.battle's shape) -> a randomized copy.
-- ctx = { random, seed, pool, species, shadowOf(rowIdx) -> id|nil, firstOf(trainerId) -> row idx,
--         defaultMoves(sp, lv) -> list|nil, moves = move table }
function R.battle(opp, ctx)
  if type(opp) ~= "table" then return opp end
  local out = {}
  for _, o in ipairs(opp) do
    local c = {}
    for k, v in pairs(o) do c[k] = v end
    c.mons = {}
    local first = ctx.firstOf and ctx.firstOf(o.id)
    for j, m in ipairs(o.mons or {}) do
      local idx = first and (first + j - 1) or (tostring(o.id) .. ":" .. j)
      local shadow = ctx.shadowOf and ctx.shadowOf(idx)
      local kind = shadow and "shadow" or "trainers"
      local mm = {}
      for k, v in pairs(m) do mm[k] = v end
      if on(ctx.random, kind) and m.sp then
        local nsp = R.species(ctx.random, ctx.seed, kind, idx, m.sp, ctx.pool, ctx.species)
        if nsp ~= m.sp then
          mm.sp = nsp
          mm.origSp = m.sp
          if m.moves and #m.moves > 0 and ctx.defaultMoves then
            local dm = ctx.defaultMoves(nsp, m.lv or 5)
            if dm and #dm > 0 then mm.moves = dm end
          end
        end
      end
      if on(ctx.random, "moves") and m.moves and #m.moves > 0 and ctx.moves then
        mm.moves = R.moves(ctx.seed, "tr:" .. tostring(idx), ctx.moves) or mm.moves
      end
      c.mons[j] = mm
    end
    out[#out + 1] = c
  end
  return out
end

-- the spoiler log's lines. what = { starters = {...}, gifts = {...}, battles = {[id] = {...}}, names = fn(sp) }
function R.spoiler(rm, list)
  local out = { "COLOSSEUM RANDOMIZER SPOILER LOG", ("seed %s"):format(tostring(rm and rm.seed)) }
  local opts = {}
  for _, c in ipairs(R.CATALOG) do if on(rm and rm.random, c.key) then opts[#opts + 1] = c.label end end
  out[#out + 1] = "options: " .. (#opts > 0 and table.concat(opts, ", ") or "none")
  for _, l in ipairs(list or {}) do out[#out + 1] = l end
  return out
end

return R
