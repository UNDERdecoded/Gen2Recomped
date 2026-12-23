-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: SHADOW RAIDS - the pure raid state (COLOSSEUM_PLUS.md 19.42m; the approved idea list's ONLINE
-- CO-OP SHADOW RAIDS). No love.*, no I/O: the host's raid and every member's copy of it run through these functions.
--
-- A RAID = one powered-up Shadow boss and 1-4 SEATS (players; offline: the player + AI partners). Every seat fights the
-- boss in its own battle (plus/raid/RaidBattle: a + wild battle, the boss alone on its side, a double for the player).
-- The boss's HP is ONE POOL for the raid: every battle's boss has max = the pool's max, and before each turn its HP is set
-- to the pool. TURN SYNC = ROUNDS: round r opens when the host has resolved round r - 1 (every live seat reported the
-- damage it dealt in its turn r - 1, or ROUND_WAIT ran out: a seat that missed it deals 0); a seat's battle waits before
-- its turn r until round r is open. The host sums the round's damage, takes it off the pool and sends the state.
-- AI partners (offline, or a seat that left) deal a seeded share each round. MAX_ROUNDS without the pool emptied: the boss
-- breaks free (a loss). Every random number comes from the raid's SEED (M.rng), so the host and the members agree.
-- REWARDS per seat (seeded by seed + seat): BP, items; the SNAG RULE (the host picks it in the lobby):
--   "one"  ONE SNAGS - the seat that dealt the most damage (humans only) gets the SNAG CHANCE (three seeded throws) at the
--          Shadow boss; the others a PURIFIED REWARD (below);
--   "all"  PURIFIED FOR EACH - nobody snags; every seat gets the PURIFIED REWARD.
-- The PURIFIED REWARD: the boss's species as an ordinary (purified) POKeMON at PURE_LEVEL - once per species per save
-- (raid.pure_<boss>); after that, extra items. A save that already snagged that boss's Shadow (shadow.snag_<sh>) gets the
-- purified reward instead of a snag (one Shadow per species).

local M = {}
M.MAX_SEATS = 4
M.MAX_ROUNDS = 12
M.ROUND_WAIT = 45        -- s: a seat that has not reported by then deals 0 this round (it stays in the raid)
M.DROP_WAIT = 90         -- s: no report at all for this long = the seat left (its POKeMON fight on as an AI seat)
M.HP_BASE = 9            -- the boss's own max HP x this ... (r31 played solo at 6.5: three rounds vs a Lv 70 party - raised for 4-6)
M.HP_SEAT = 0.75         -- ... x (1 + this per extra seat)
M.STAT_UP = 1.25         -- powered-up: the boss's other stats x this
M.PURE_LEVEL = 40
M.SNAG_TRIES = 3
M.SNAG_CHANCE = 0.55     -- per throw (+ 0.1 per extra human seat: the team weakened it together)
M.AI_NAMES = { "RUI", "DUKING", "PROF. HALDANE" }

-- the bosses (Shadow roster rows sh165..sh168: one Shadow per species; none of them is a Shadow anywhere else)
M.BOSSES = {
  { id = "charizard", sh = "sh165", species = 6, level = 62, name = "CHARIZARD" },
  { id = "blastoise", sh = "sh166", species = 9, level = 62, name = "BLASTOISE" },
  { id = "venusaur", sh = "sh167", species = 3, level = 62, name = "VENUSAUR" },
  { id = "blissey", sh = "sh168", species = 242, level = 64, name = "BLISSEY" },
}
M.BY_ID = {}
for _, b in ipairs(M.BOSSES) do M.BY_ID[b.id] = b end

-- items by reference (disc item ids): RARE CANDY 68, PP UP 69, ZINC 70, NUGGET 110, ULTRA BALL 2, MAX REVIVE 25, HP UP 63
M.ITEMS = { { id = 68, w = 4 }, { id = 69, w = 2 }, { id = 70, w = 1 }, { id = 110, w = 3 }, { id = 2, w = 3, n = 3 }, { id = 25, w = 2 }, { id = 63, w = 1 } }

-- ---- seeded numbers -----------------------------------------------------------------------------------------------------
-- a small LCG (same numbers on every machine for one seed)
function M.rng(seed)
  local s = (math.floor(tonumber(seed) or 1) % 2147483646) + 1
  return function(a, b)
    s = (s * 16807) % 2147483647
    local u = (s - 1) / 2147483646
    if a and b then return a + math.floor(u * (b - a + 1)) end
    return u
  end
end
function M.mix(seed, ...)
  local h = math.floor(tonumber(seed) or 0) % 2147483647
  for _, v in ipairs({ ... }) do
    local x = type(v) == "number" and math.floor(v) or 0
    if type(v) == "string" then for i = 1, #v do x = (x * 31 + v:byte(i)) % 2147483647 end end
    h = (h * 69069 + x + 12345) % 2147483647 -- (products stay below 2^53: exact in a double)
  end
  return h
end

function M.bossFor(day) return M.BOSSES[(math.floor(tonumber(day) or 0) % #M.BOSSES) + 1] end
function M.hpx(seats) return M.HP_BASE * (1 + M.HP_SEAT * (math.max(1, seats) - 1)) end

-- ---- the raid -----------------------------------------------------------------------------------------------------------
-- seats = { { pid?, name, ai? } } (seat 1 = the host); bossHp = the boss's own max HP (its battle's), rule = "one" | "all"
function M.new(seed, bossId, seats, bossHp, rule)
  local boss = M.BY_ID[bossId]
  if not boss or type(seats) ~= "table" or #seats < 1 or #seats > M.MAX_SEATS then return nil, "bad raid" end
  local hpMax = math.floor((tonumber(bossHp) or 200) * M.hpx(#seats) + 0.5)
  local r = { seed = seed, boss = bossId, rule = rule == "all" and "all" or "one", seats = {}, hpMax = hpMax, hp = hpMax,
    round = 1, state = "fight", reports = {}, total = {}, log = {} }
  for i, s in ipairs(seats) do
    r.seats[i] = { pid = s.pid, name = tostring(s.name or ("SEAT " .. i)), ai = s.ai == true, down = false, gone = false }
    r.total[i] = 0
  end
  return r
end
function M.humans(r) local n = 0; for _, s in ipairs(r.seats) do if not s.ai then n = n + 1 end end; return n end
function M.seatOf(r, pid) for i, s in ipairs(r.seats) do if s.pid == pid and not s.ai then return i end end return nil end

-- a seat's report for a round: dmg dealt in its turn, down = its side is out
function M.report(r, round, seat, dmg, down)
  if not (r and r.state == "fight" and r.seats[seat]) then return false end
  if round ~= r.round then return false end
  r.reports[round] = r.reports[round] or {}
  r.reports[round][seat] = math.max(0, math.floor(tonumber(dmg) or 0))
  if down then r.seats[seat].down = true end
  return true
end

-- has every live human seat reported this round?
function M.ready(r)
  local rep = r.reports[r.round] or {}
  for i, s in ipairs(r.seats) do
    if not s.ai and not s.gone and not s.down and rep[i] == nil then return false end
  end
  return true
end

-- an AI seat's damage in a round: a seeded share of the humans' mean this round (at least 3 % of the pool)
function M.aiDamage(r, seat, round, humanMean)
  local u = M.rng(M.mix(r.seed, "ai", seat, round))()
  local base = math.max(r.hpMax * 0.03, humanMean or 0)
  return math.floor(base * (0.6 + 0.5 * u) + 0.5)
end

-- resolve the round (the host): sum, take off the pool, next round; returns { [seat] = dmg }, the total
function M.resolve(r)
  if r.state ~= "fight" then return {}, 0 end
  local rep = r.reports[r.round] or {}
  local out, sum, hs, hn = {}, 0, 0, 0
  for i, s in ipairs(r.seats) do
    if not s.ai then local d = rep[i] or 0; out[i] = d; hs = hs + d; hn = hn + 1 end
  end
  local mean = hn > 0 and hs / hn or 0
  for i, s in ipairs(r.seats) do
    if s.ai and not s.down then out[i] = M.aiDamage(r, i, r.round, mean) end
  end
  for i, d in pairs(out) do sum = sum + d; r.total[i] = (r.total[i] or 0) + d end
  r.hp = math.max(0, r.hp - sum)
  r.log[#r.log + 1] = { round = r.round, dmg = out, hp = r.hp }
  r.reports[r.round] = nil
  -- the humans all down: lost; the pool empty: won; the round cap: the boss breaks free
  local up = false
  for _, s in ipairs(r.seats) do if not s.ai and not s.down and not s.gone then up = true end end
  if r.hp <= 0 then r.state = "won"
  elseif not up then r.state = "lost"
  elseif r.round >= M.MAX_ROUNDS then r.state = "lost"; r.freed = true
  else r.round = r.round + 1 end
  return out, sum
end

-- a seat left (dropped / quit): it becomes an AI seat (its POKeMON fight on)
function M.leave(r, seat)
  local s = r.seats[seat]
  if not s or s.ai then return false end
  s.gone, s.ai = true, true
  return true
end

-- the MVP: the human seat with the most damage (ties: the lower seat)
function M.mvp(r)
  local best, bd
  for i, s in ipairs(r.seats) do
    if not s.ai then
      local d = r.total[i] or 0
      if not bd or d > bd then best, bd = i, d end
    end
  end
  return best
end

-- ---- rewards (each seat's own, seeded) ------------------------------------------------------------------------------------
-- won: { bp, items = { { id, n } }, snag = bool, pure = bool } ; flags: hasSnag (that save holds the boss's Shadow already),
-- hadPure (already got the purified reward for this boss)
function M.rewards(r, seat, flags)
  flags = flags or {}
  local out = { bp = 0, items = {}, snag = false, pure = false }
  if r.state ~= "won" then
    out.bp = 1
    return out
  end
  local rnd = M.rng(M.mix(r.seed, "reward", seat))
  out.bp = 6 + 2 * (#r.seats - 1) + rnd(0, 3)
  local function roll()
    local tw = 0
    for _, it in ipairs(M.ITEMS) do tw = tw + it.w end
    local x = rnd() * tw
    for _, it in ipairs(M.ITEMS) do x = x - it.w; if x <= 0 then return it end end
    return M.ITEMS[1]
  end
  local n = 2 + (seat == M.mvp(r) and 1 or 0)
  for _ = 1, n do local it = roll(); out.items[#out.items + 1] = { id = it.id, n = it.n or 1 } end
  if r.rule == "one" and seat == M.mvp(r) and not flags.hasSnag then out.snag = true
  elseif not flags.hadPure then out.pure = true
  else out.items[#out.items + 1] = { id = 68, n = 2 } end -- (the purified reward already had: two RARE CANDY more)
  return out
end

-- the snag chance: three seeded throws; returns the throw that caught (1..3) or nil, and the rolls
function M.snagRolls(r, seat)
  local rnd = M.rng(M.mix(r.seed, "snag", seat))
  local p = M.SNAG_CHANCE + 0.1 * math.max(0, M.humans(r) - 1)
  local rolls = {}
  for k = 1, M.SNAG_TRIES do
    local u = rnd()
    rolls[k] = u
    if u < p then return k, rolls end
  end
  return nil, rolls
end

-- ---- the wire (plain data) ------------------------------------------------------------------------------------------------
function M.wire(r)
  local seats = {}
  for i, s in ipairs(r.seats) do seats[i] = { pid = s.pid, name = s.name, ai = s.ai, down = s.down, gone = s.gone } end
  local tot = {}
  for i = 1, #r.seats do tot[i] = r.total[i] or 0 end
  local last = r.log[#r.log]
  local dmg = {}
  for i = 1, #r.seats do dmg[i] = last and last.dmg[i] or 0 end
  return { seed = r.seed, boss = r.boss, rule = r.rule, seats = seats, hpMax = r.hpMax, hp = r.hp, round = r.round, state = r.state,
    total = tot, dmg = dmg, lastRound = last and last.round or 0, freed = r.freed }
end
-- a member's copy from the host's state (checked)
function M.fromWire(t)
  if type(t) ~= "table" or not M.BY_ID[t.boss] or type(t.seats) ~= "table" or #t.seats < 1 or #t.seats > M.MAX_SEATS then return nil end
  local hpMax, hp = tonumber(t.hpMax), tonumber(t.hp)
  if not (hpMax and hp and hpMax > 0 and hp >= 0 and hp <= hpMax) then return nil end
  local r = { seed = tonumber(t.seed) or 0, boss = t.boss, rule = t.rule == "all" and "all" or "one", seats = {}, hpMax = hpMax, hp = hp,
    round = math.max(1, math.floor(tonumber(t.round) or 1)), state = (t.state == "won" or t.state == "lost") and t.state or "fight",
    reports = {}, total = {}, log = {}, freed = t.freed == true }
  for i, s in ipairs(t.seats) do
    if type(s) ~= "table" then return nil end
    r.seats[i] = { pid = tonumber(s.pid), name = tostring(s.name or "?"):sub(1, 16), ai = s.ai == true, down = s.down == true, gone = s.gone == true }
    r.total[i] = math.max(0, math.floor(tonumber(type(t.total) == "table" and t.total[i]) or 0))
  end
  if type(t.dmg) == "table" and (tonumber(t.lastRound) or 0) > 0 then
    local d = {}
    for i = 1, #r.seats do d[i] = math.max(0, math.floor(tonumber(t.dmg[i]) or 0)) end
    r.log[1] = { round = tonumber(t.lastRound), dmg = d, hp = hp }
  end
  return r
end

return M
