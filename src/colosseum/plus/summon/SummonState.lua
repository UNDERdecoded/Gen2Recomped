-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL (SUMMON round 1, COLOSSEUM_PLUS.md 45): the SAVED record and its rules. Pure (no love.*).
--
--   store.doc.summon = { v = 1, tomes = { [tome id] = n }, signals = { [signal key] = { rest = os.time when it may summon
--     again, last = os.time, n = summons } }, best = { [summon id] = highest tier won }, elder = { [summon id] = tier lifted
--     to }, log = { { t, sid, tier, res, egg, shiny, key } (newest last) }, stats = { summons, wins, losses, eggs, tomes } }
--
-- `inv` = the field side's purse (SummonField.inv; the tests fake it): count(id) / take(id, n) / give(id, n) for the
-- disc's items, mat(m) / matTake(m, n) / matGive(m, n) for the outpost bag.

local D = require("src.colosseum.plus.summon.SummonData")

local M = {}
local floor, max, min = math.floor, math.max, math.min

function M.fresh() return { v = D.VERSION, tomes = {}, signals = {}, best = {}, elder = {}, log = {}, stats = { summons = 0, wins = 0, losses = 0, eggs = 0, tomes = 0 } } end

function M.of(store)
  local d = store and store.doc
  if not d then return M.fresh() end
  local r = d.summon
  if type(r) ~= "table" then r = M.fresh(); d.summon = r; store.dirty = true end
  for _, k in ipairs({ "tomes", "signals", "best", "elder", "log", "stats" }) do if type(r[k]) ~= "table" then r[k] = {} end end
  r.v = r.v or D.VERSION
  return r
end

-- the record as read back from a save (PlusSave.open's "-- summon1" line): anything unknown or malformed is dropped
function M.clean(d)
  local r = M.fresh()
  if type(d) ~= "table" then return r end
  local function num(v, lo, hi) v = tonumber(v); if not v or v ~= v then return nil end; if lo and v < lo then v = lo end; if hi and v > hi then v = hi end; return v end
  for id, n in pairs(type(d.tomes) == "table" and d.tomes or {}) do if D.TOME[id] then local k = floor(num(n, 0, 99) or 0); if k > 0 then r.tomes[id] = k end end end
  for key, s in pairs(type(d.signals) == "table" and d.signals or {}) do
    if type(key) == "string" and #key <= 80 and type(s) == "table" then r.signals[key] = { rest = num(s.rest), last = num(s.last), n = floor(num(s.n, 0) or 0) } end
  end
  for id, t in pairs(type(d.best) == "table" and d.best or {}) do if D.SUMMON[id] and num(t, 1, D.MAX_TIER) then r.best[id] = floor(num(t, 1, D.MAX_TIER)) end end
  for id, t in pairs(type(d.elder) == "table" and d.elder or {}) do if D.SUMMON[id] and num(t, 1, D.MAX_TIER) then r.elder[id] = floor(num(t, 1, D.MAX_TIER)) end end
  for _, e in ipairs(type(d.log) == "table" and d.log or {}) do
    if type(e) == "table" and D.SUMMON[e.sid] and num(e.t) and num(e.tier, 1, D.MAX_TIER) and (e.res == "won" or e.res == "lost") and #r.log < D.RULES.logMax then
      r.log[#r.log + 1] = { t = num(e.t), sid = e.sid, tier = floor(num(e.tier, 1, D.MAX_TIER)), res = e.res, egg = num(e.egg, 1, 1024), shiny = e.shiny == true or nil,
        key = type(e.key) == "string" and #e.key <= 80 and e.key or nil }
    end
  end
  for k, v in pairs(type(d.stats) == "table" and d.stats or {}) do if type(k) == "string" and #k <= 16 then r.stats[k] = floor(num(v, 0) or 0) end end
  if type(d.eggs) == "table" then
    r.eggs = {}
    for _, m in ipairs(d.eggs) do if type(m) == "table" and m.egg == true and num(m.species, 1, 1024) and #r.eggs < 6 then r.eggs[#r.eggs + 1] = m end end
  end
  r.v = D.VERSION
  return r
end

-- ---- tomes ----------------------------------------------------------------------------------------------------------------
function M.tomes(r, id) return r.tomes[id] or 0 end
function M.giveTome(r, id, n)
  if not D.TOME[id] then return false end
  n = floor(n or 1)
  r.tomes[id] = max(0, (r.tomes[id] or 0) + n)
  if r.tomes[id] == 0 then r.tomes[id] = nil end
  if n > 0 then r.stats.tomes = (r.stats.tomes or 0) + n end
  return true
end
-- the summons Wes can call now (he holds their tome), in data order
function M.known(r)
  local out = {}
  for _, s in ipairs(D.SUMMONS) do if M.tomes(r, s.id) > 0 then out[#out + 1] = s end end
  return out
end

-- ---- tiers ----------------------------------------------------------------------------------------------------------------
-- the highest tier open for a summon: TIER I, then one past the best won, (+ an ELDER TOME's lift)
function M.maxTier(r, sid)
  local t = min(D.MAX_TIER, (r.best[sid] or 0) + 1)
  if r.elder[sid] then t = max(t, min(D.MAX_TIER, r.elder[sid])) end
  return t
end
-- use an ELDER TOME on summon sid: its tier cap goes one past what is open (false when it is at the top already)
function M.useElder(r, sid)
  if M.tomes(r, "elder") < 1 then return false, "none" end
  local cur = M.maxTier(r, sid)
  if cur >= D.MAX_TIER then return false, "top" end
  M.giveTome(r, "elder", -1)
  r.elder[sid] = cur + 1
  return true, cur + 1
end

-- ---- the signal's rest ------------------------------------------------------------------------------------------------------
function M.rest(r, key, now)
  local s = r.signals[key]
  if not s or not s.rest then return 0 end
  return max(0, s.rest - (now or os.time()))
end

-- ---- can / pay -------------------------------------------------------------------------------------------------------------
-- what the offering still lacks: list of { kind = "item" | "mat", id, need, have }
function M.missing(cost, inv)
  local out = {}
  for _, e in ipairs(D.sorted(cost.items)) do
    local have = inv.count(e[1]) or 0
    if have < e[2] then out[#out + 1] = { kind = "item", id = e[1], need = e[2], have = have } end
  end
  for _, e in ipairs(D.sorted(cost.mats)) do
    local have = inv.mat(e[1]) or 0
    if have < e[2] then out[#out + 1] = { kind = "mat", id = e[1], need = e[2], have = have } end
  end
  return out
end

-- may summon sid at tier t from signal `key` now? -> ok, why ("tome" | "tier" | "rest:<s>" | "cost"), cost, missing
function M.canSummon(r, sid, t, key, inv, now)
  local s = D.SUMMON[sid]
  if not s then return false, "none" end
  if M.tomes(r, sid) < 1 then return false, "tome" end
  if not D.TIERS[t] or t > M.maxTier(r, sid) then return false, "tier" end
  local rest = M.rest(r, key, now)
  if rest > 0 then return false, "rest:" .. rest end
  local cost = D.offering(s, t)
  local miss = M.missing(cost, inv)
  if #miss > 0 then return false, "cost", cost, miss end
  return true, nil, cost
end

-- take the offering (after canSummon): returns the cost taken (the refund on a loss reads it)
function M.pay(cost, inv)
  for _, e in ipairs(D.sorted(cost.items)) do inv.take(e[1], e[2]) end
  for _, e in ipairs(D.sorted(cost.mats)) do inv.matTake(e[1], e[2]) end
  return cost
end

-- ---- the outcome ------------------------------------------------------------------------------------------------------------
-- a deterministic random from a seed (co-op: every trainer of one summon rolls the same boss / the same shared numbers)
function M.rng(seed)
  local s = floor(seed or 1) % 2147483647
  if s <= 0 then s = s + 2147483646 end
  return function(n)
    s = (s * 48271) % 2147483647
    local u = s / 2147483647
    if n then return 1 + floor(u * n) end
    return u
  end
end

-- the rewards of a won summon (pure): { items = { [id] = n }, mats = { [m] = n }, bp, tome = id | nil, elder = bool }
-- rnd() -> 0..1; r = the record (a new tome prefers one Wes does not hold)
function M.rewards(r, sid, t, rnd)
  local s, T = D.SUMMON[sid], D.TIERS[t]
  local out = { items = {}, mats = {}, bp = T.bp }
  for id, n in pairs(T.reward.items) do out.items[id] = (out.items[id] or 0) + n end
  if T.reward.vitamin > 0 then out.items[s.vitamin] = (out.items[s.vitamin] or 0) + T.reward.vitamin end
  if T.reward.held then out.items[s.held] = (out.items[s.held] or 0) + 1 end
  for m, n in pairs(T.reward.mats) do out.mats[m] = n end
  if T.reward.tome > 0 and rnd() < T.reward.tome then
    local pool = {}
    for _, o in ipairs(D.SUMMONS) do if o.id ~= sid and M.tomes(r, o.id) == 0 then pool[#pool + 1] = o.id end end
    if #pool == 0 then for _, o in ipairs(D.SUMMONS) do if o.id ~= sid then pool[#pool + 1] = o.id end end end
    out.tome = pool[1 + floor(rnd() * #pool) % #pool]
  end
  if T.reward.elder > 0 and rnd() < T.reward.elder then out.elder = true end
  return out
end

-- the refund of a lost summon: lossRefundK of each offering item (floor); materials are spent
function M.refund(cost)
  local out = {}
  for id, n in pairs(cost.items or {}) do local k = floor(n * D.RULES.lossRefundK); if k > 0 then out[id] = k end end
  return out
end

-- record a summon's end: result "won" | "lost"; the signal rests; best tier; the log
function M.finish(r, key, sid, t, res, now, egg)
  now = now or os.time()
  local sg = r.signals[key] or {}
  r.signals[key] = sg
  local rest = D.RULES.cooldown_real
  if res ~= "won" then rest = floor(rest * D.RULES.lossCooldownK) end
  sg.rest, sg.last, sg.n = now + rest, now, (sg.n or 0) + 1
  r.stats.summons = (r.stats.summons or 0) + 1
  if res == "won" then
    r.stats.wins = (r.stats.wins or 0) + 1
    if t > (r.best[sid] or 0) then r.best[sid] = t end
    if r.elder[sid] and r.elder[sid] <= (r.best[sid] or 0) + 1 then r.elder[sid] = nil end -- (the lift is used: the win opens it)
    if egg then r.stats.eggs = (r.stats.eggs or 0) + 1 end
  else
    r.stats.losses = (r.stats.losses or 0) + 1
  end
  local e = { t = now, sid = sid, tier = t, res = res, key = key }
  if egg then e.egg, e.shiny = egg.species, egg.shiny and true or nil end
  r.log[#r.log + 1] = e
  while #r.log > D.RULES.logMax do table.remove(r.log, 1) end
  return e
end

-- ---- co-op, later rounds (doc 45.8): one summon = one SEED shared by every trainer ----------------------------------------
-- the seed of a summon (host side): the signal key, the time, the summon -> a number every client rolls the same from
function M.seed(key, sid, t, now)
  local h = 7
  local s = tostring(key) .. "|" .. tostring(sid) .. "|" .. tostring(t) .. "|" .. tostring(floor(now or 0))
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end
  return h
end
-- the boss's HP bulk for n trainers fighting it together
function M.hpxFor(t, n)
  n = max(1, min(D.RULES.coopMax, floor(n or 1)))
  return D.TIERS[t].hpx * (1 + D.RULES.coopHpK * (n - 1))
end

return M
