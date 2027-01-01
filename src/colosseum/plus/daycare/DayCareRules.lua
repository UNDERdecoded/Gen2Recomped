-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEX round 2: THE AGATE DAY-CARE'S RULES (pure; COLOSSEUM_PLUS.md section 6).
--
-- Colosseum is a Gen 3 game, so the + Day-Care breeds by the GBA games' rules. Where the repo already
-- has them, they are CALLED, through a thin adapter from Colosseum's party records (species index
-- numbers, pid, ivs in HP Atk Def SpA SpD Spe order, otId / otSid, item ids) to the repo's mon shape:
--   src/pokemon/DayCare.lua      gen3Score (compatibility: Ditto, genders, egg groups, same OT / species
--                                -> 0 / 20 / 50 / 70 %), parents (which is mother / father), baseForm
--                                (the evolution chain walked back), inheritMoves (father's egg moves,
--                                father's TM / HM moves, both parents' level-up moves; a full egg drops
--                                its first move), gender (personality low byte vs the ratio)
--   src/pokemon/Gen3Breeding.lua species (Wynaut / Azurill need Lax / Sea Incense, Nidoran / Illumise by
--                                the personality's bit 15), inheritIVs (Emerald's three picks, its
--                                repeated-stat quirk kept), inheritNature (Everstone: half the time the
--                                mother's / Ditto's nature)
--   src/pokemon/Gen3EggCycles.lua the egg counter (every 256th step one cycle off each egg; Flame Body /
--                                Magma Armor in the party takes two; an egg at 0 cycles hatches). Its
--                                Abilities lookup needs the repo's own battle data, so the same rule is
--                                written here on Colosseum's ability numbers (Flame Body 49, Magma Armor 40).
-- Emerald's egg roll (DayCare.step's emerald branch): once every 256 steps of the SECOND resident
-- (steps % 256 == 255) floor(rand16 x 100 / 65535) < the score. Day-care EXP: +1 per step (Gen 3), paid
-- out on withdrawal (levels, level-up moves - a full set drops its oldest - and the fee 100 + 100 per level).
-- RECONSTRUCTED here: the egg's own constructor (pid / IVs as the game's constructor draws them, the
-- first moves by field/Gift27's rule at level 5), Volt Tackle by move number (344), the bike's steps
-- (DayCarePlus), the fee wording; nothing of these is read from a disc (Colosseum has no Day-Care).

local DayCare = require("src.pokemon.DayCare")
local Gen3Breeding = require("src.pokemon.Gen3Breeding")

local R = {}
R.EGG_PERIOD = 256
R.HATCH_LEVEL = 5
R.HATCH_FRIENDSHIP = 120   -- Gen 3: a hatched POKeMON starts at 120
R.FEE_BASE, R.FEE_PER_LEVEL = 100, 100
R.ABILITY = { FLAME_BODY = 49, MAGMA_ARMOR = 40 }
R.SPECIES = { DITTO = 132, NIDORAN_F = 29, NIDORAN_M = 32, MARILL = 183, AZURILL = 350, WOBBUFFET = 202,
  WYNAUT = 360, VOLBEAT = 386, ILLUMISE = 387, PICHU = 172 }
R.MOVE = { VOLT_TACKLE = 344 }
R.NO_EGGS = 15
R.DEFAULT_CYCLES = 20
-- the repo's species keys <-> Colosseum's numbers (DayCare's Ditto test reads "SPECIES_132")
function R.key(sp) return ("SPECIES_%03d"):format(sp) end
function R.num(key) return tonumber(tostring(key):match("(%d+)$")) end
-- Gen3Breeding.species speaks Emerald's names for the species it changes
local NAME_OF = { [R.SPECIES.WYNAUT] = "WYNAUT", [R.SPECIES.AZURILL] = "AZURILL", [R.SPECIES.NIDORAN_F] = "NIDORAN",
  [R.SPECIES.ILLUMISE] = "ILLUMISE" }
local FROM_NAME = { WOBBUFFET = R.SPECIES.WOBBUFFET, MARILL = R.SPECIES.MARILL, NIDORAN_032 = R.SPECIES.NIDORAN_M,
  VOLBEAT = R.SPECIES.VOLBEAT }
-- Colosseum's IV order (HP Atk Def SpA SpD Spe) <-> the repo's keys
local IV_KEYS = { "hp", "attack", "defense", "spatk", "spdef", "speed" }

-- ---- the species data the repo's rules read --------------------------------------------------
-- src = { eggs = EggImport doc | nil, learn = { [sp] = { { lv, move } } }, evo = { [sp] = { { t = target } } },
--         gender = { [sp] = ratio }, pp = { [move] = pp } | function(move), abilities = { [sp] = { a1, a2 } } }
-- Returns the repo-shaped data: data.pokemon[key] / data.moves[move]; data.fallback when the cache had no
-- egg columns (section 6's fallback: the same evolution line or Ditto, 20 cycles, no egg / TM moves).
function R.data(src)
  src = src or {}
  local eg = src.eggs
  local data = { pokemon = {}, moves = setmetatable({}, { __index = function(t, mv)
    if type(mv) ~= "number" then return nil end
    local pp = type(src.pp) == "function" and src.pp(mv) or (type(src.pp) == "table" and src.pp[mv]) or nil
    local row = { pp = pp or 10 }
    rawset(t, mv, row)
    return row
  end }), fallback = eg == nil, src = src }
  local tmMoves = eg and eg.tmMoves or {}
  local seen = {}
  local function add(sp)
    if seen[sp] then return end
    seen[sp] = true
    local def = { species = sp }
    def.genderRatio = (eg and eg.gender and eg.gender[sp]) or (src.gender and src.gender[sp])
    def.eggCycles = (eg and eg.eggCycles and eg.eggCycles[sp]) or require("src.colosseum.plus.egg.EggData").cycles(sp) -- eg1: by how rare it is (it was 20 for all)
    def.eggGroups = eg and eg.eggGroups and eg.eggGroups[sp] or nil
    def.eggMoves = eg and eg.eggMoves and eg.eggMoves[sp] or {}
    local tm = {}
    local bits = eg and eg.tm and eg.tm[sp]
    if type(bits) == "string" then
      for k = 1, #bits do if bits:sub(k, k) == "1" and tmMoves[k] then tm[#tm + 1] = tmMoves[k] end end
    end
    def.tmhm = tm
    local ls, l1 = {}, {}
    for _, e in ipairs(src.learn and src.learn[sp] or {}) do
      if e[1] and e[2] and e[2] ~= 0 then
        ls[#ls + 1] = { level = e[1], move = e[2] }
        if e[1] <= 1 then l1[#l1 + 1] = e[2] end
      end
    end
    def.learnset, def.level1Moves = ls, l1
    local evs = {}
    for _, e in ipairs(src.evo and src.evo[sp] or {}) do if e.t and e.t ~= 0 then evs[#evs + 1] = { species = R.key(e.t) } end end
    def.evolutions = evs
    def.abilities = src.abilities and src.abilities[sp] or nil
    data.pokemon[R.key(sp)] = def
  end
  local function each(t) for sp in pairs(t or {}) do if type(sp) == "number" then add(sp) end end end
  each(src.learn); each(src.evo); each(src.gender)
  if eg then each(eg.eggCycles) end
  return data
end

-- ---- party record <-> repo mon ----------------------------------------------------------------
-- itemName(id) -> "EVERSTONE" | "LAX_INCENSE" | ... (upper case, spaces as "_"), nil when none
function R.toRepo(m, itemName)
  if not m then return nil end
  local ivs = {}
  for i, k in ipairs(IV_KEYS) do ivs[k] = m.ivs and m.ivs[i] or nil end
  local moves = {}
  for _, mv in ipairs(m.moves or {}) do
    local id = type(mv) == "table" and (mv.id or mv[1]) or mv
    if type(id) == "number" and id > 0 then moves[#moves + 1] = { id = id } end
  end
  local item = m.item and m.item ~= 0 and itemName and itemName(m.item) or nil
  return { species = R.key(m.species), personality = m.pid or 0, ivs = ivs, moves = moves,
    otId = (m.otId or 0) * 65536 + (m.otSid or 0), item = item, isEgg = m.egg and true or nil, member = m }
end

-- the repo's save shape around two residents (slot 1 = DayCare.MAN, 2 = DayCare.LADY)
function R.pen(a, b, itemName)
  return { daycare = { breed = { [DayCare.MAN] = a and { mon = R.toRepo(a, itemName) } or nil,
    [DayCare.LADY] = b and { mon = R.toRepo(b, itemName) } or nil } } }
end

-- the base form of a species line (DayCare.baseForm)
function R.baseForm(data, sp) return R.num(DayCare.baseForm(data, R.key(sp))) or sp end

-- ---- compatibility ---------------------------------------------------------------------------
-- the score 0 / 20 / 50 / 70 (DayCare.gen3Score); data.fallback: the same line or Ditto only
function R.score(data, a, b, itemName)
  if not (a and b) then return 0 end
  if a.shadow or b.shadow or a.egg or b.egg then return 0 end
  local save = R.pen(a, b, itemName)
  local s = DayCare.gen3Score(data, save)
  if data.fallback and s > 0 then
    local da, db = a.species == R.SPECIES.DITTO, b.species == R.SPECIES.DITTO
    if not (da or db) and R.baseForm(data, a.species) ~= R.baseForm(data, b.species) then return 0 end
  end
  return s
end
-- the day-care man's line for a score (the GBA games' four answers)
function R.scoreLine(s)
  if s >= 70 then return "compat_high" elseif s >= 50 then return "compat_mid" elseif s >= 20 then return "compat_low" end
  return "compat_none"
end

-- Emerald's egg roll: called once per step with the second resident's steps; rand16() -> 0..65535
function R.eggRoll(score, secondSteps, rand16)
  if (score or 0) <= 0 or (secondSteps or 0) % R.EGG_PERIOD ~= R.EGG_PERIOD - 1 then return false end
  return math.floor(rand16() * 100 / 65535) < score
end

-- ---- the egg -----------------------------------------------------------------------------------
-- rand(n) -> 0..n-1. Returns the new party record (egg = true) or nil.
-- ctx = { learnMoves(sp, lv) -> { move }, name(sp), ratio(sp), abilities(sp) -> { a1, a2 }, ids = { otId, otSid },
--         itemName(id) }
function R.makeEgg(data, a, b, rand, ctx)
  ctx = ctx or {}
  local save = R.pen(a, b, ctx.itemName)
  local ra, rb = DayCare.pair(data, save)
  if not ra then
    -- gen3Score passes pairs DayCare.pair (Gen 2's tiers) would not when egg groups are missing
    ra, rb = save.daycare.breed[1].mon, save.daycare.breed[2].mon
  end
  local mother = DayCare.parents(data, save) or rb
  local function rng(lo, hi) return lo + rand(hi - lo + 1) end
  local egg = { ivs = {}, personality = rng(0, 65535) * 65536 + rng(0, 65535) }
  if egg.personality == 0 then egg.personality = 1 end
  -- Everstone first: it may re-roll the personality (Gen3Breeding.inheritNature; its Ditto test reads Emerald's
  -- name, so the Ditto parent is shown to it as "DITTO")
  local function asEmerald(m) if m and m.species == "SPECIES_132" then return setmetatable({ species = "DITTO" }, { __index = m }) end return m end
  Gen3Breeding.inheritNature(data, egg, mother, asEmerald(ra), asEmerald(rb), rng)
  -- the species: the mother's line (with a Ditto: the other parent's) - DayCare.eggSpecies, its base form
  local base = DayCare.eggSpecies(data, save)
  if not base then
    local other = (ra.species == "SPECIES_132") and rb or ((rb.species == "SPECIES_132") and ra or mother)
    base = DayCare.baseForm(data, other.species)
  end
  local nm = NAME_OF[R.num(base)]
  local sp = R.num(base)
  if nm then
    local out = Gen3Breeding.species(nm, ra, rb, egg.personality)
    sp = FROM_NAME[out] or sp
  end
  egg.species = R.key(sp)
  for _, k in ipairs(IV_KEYS) do egg.ivs[k] = rand(32) end
  Gen3Breeding.inheritIVs(egg, ra, rb, rng)
  -- the first moves (level 5, the game's constructor rule), then what the parents give
  egg.moves = {}
  for _, mv in ipairs(ctx.learnMoves and ctx.learnMoves(sp, R.HATCH_LEVEL) or {}) do egg.moves[#egg.moves + 1] = { id = mv } end
  local given = DayCare.inheritMoves(data, save, egg)
  -- Volt Tackle: a Pichu egg from a parent holding a Light Ball (Gen3Breeding.voltTackle, by number)
  if sp == R.SPECIES.PICHU and ((ra.item == "LIGHT_BALL") or (rb.item == "LIGHT_BALL")) then
    local has = false
    for _, mv in ipairs(egg.moves) do if mv.id == R.MOVE.VOLT_TACKLE then has = true end end
    if not has then
      if #egg.moves >= 4 then table.remove(egg.moves, 1) end
      egg.moves[#egg.moves + 1] = { id = R.MOVE.VOLT_TACKLE }
    end
  end
  -- the party record
  local pid = egg.personality
  local ivs = {}
  for i, k in ipairs(IV_KEYS) do ivs[i] = egg.ivs[k] or 0 end
  local moves = {}
  for _, mv in ipairs(egg.moves) do moves[#moves + 1] = mv.id end
  local def = data.pokemon[egg.species] or {}
  local ratio = def.genderRatio or (ctx.ratio and ctx.ratio(sp))
  local gender = nil
  if ratio and ratio ~= 255 then
    if ratio == 0 then gender = 0 elseif ratio == 254 then gender = 1 else gender = (pid % 256) < ratio and 1 or 0 end
  end
  local ab = (ctx.abilities and ctx.abilities(sp)) or def.abilities
  local ability = nil
  if type(ab) == "table" then ability = (pid % 2 == 1 and ab[2] and ab[2] ~= 0) and ab[2] or ab[1] end
  local ids = ctx.ids or {}
  return {
    egg = true, name = "EGG", species = sp, level = R.HATCH_LEVEL, pid = pid, nature = pid % 25, ivs = ivs,
    evs = { 0, 0, 0, 0, 0, 0 }, moves = moves, gender = gender, ability = ability,
    otId = ids.otId, otSid = ids.otSid, metLevel = 0, eggCycles = def.eggCycles or R.DEFAULT_CYCLES,
    friendship = def.eggCycles or R.DEFAULT_CYCLES, made6 = ctx.made6, inherited = given,
    parents = { R.num(ra.species), R.num(rb.species) },
  }
end

-- ---- walking -----------------------------------------------------------------------------------
-- the party's egg-cycle step (Gen3EggCycles.advance's rule on Colosseum records).
-- state = { counter = 0..255 }; returns the egg that hatches now (or nil)
function R.hatchSub(party)
  for _, m in ipairs(party or {}) do
    if not m.egg and (m.ability == R.ABILITY.FLAME_BODY or m.ability == R.ABILITY.MAGMA_ARMOR) then return 2 end
  end
  return 1
end
-- eg1 (user 2026-12-31: carrying the egg first "give a boost to the hatching time"): cycles an egg loses at a turn of the counter -
-- 1, + 0.5 for the egg he carries (the first of the party), + 1 with a warm POKeMON along: 1 / 1.5 / 2 / 2.5. The half is kept on
-- the egg (eggHalf) for the next turn.
R.CARRY = 0.5
function R.eggLoss(m, party)
  local v = R.hatchSub(party) + (party and party[1] == m and R.CARRY or 0) + (tonumber(m.eggHalf) == 0.5 and 0.5 or 0)
  local n = math.floor(v)
  return n, v - n
end
-- eg1: state.bad[m] = an egg nothing can hatch from (an unknown species): it waits, the others go on
function R.eggStep(state, party)
  state.counter = ((tonumber(state.counter) or 0) + 1) % 256
  if state.counter ~= 255 then return nil end
  for _, m in ipairs(party or {}) do
    if m.egg and not m.badEgg and not (state.bad and state.bad[m]) then
      local c = tonumber(m.eggCycles) or R.DEFAULT_CYCLES
      if c == 0 then return m end
      local sub, half = R.eggLoss(m, party) -- eg1
      m.eggCycles = math.max(0, c - sub)
      m.eggHalf = half > 0 and half or nil
    end
  end
  return nil
end
-- the Egg's own line in the summary (the GBA games' four stages by the cycles left)
function R.eggStage(cycles)
  cycles = tonumber(cycles) or R.DEFAULT_CYCLES
  if cycles > 40 then return "egg_stage_1" elseif cycles > 10 then return "egg_stage_2" elseif cycles > 5 then return "egg_stage_3" end
  return "egg_stage_4"
end

-- ---- the resident's growth --------------------------------------------------------------------
-- deposit refusals: nil = ok, else the reason ("shadow" | "egg" | "last" | "full")
function R.canDeposit(party, i, residents)
  local m = party and party[i]
  if not m then return "none" end
  if m.shadow then return "shadow" end
  if m.egg then return "egg" end
  local others = 0
  for k, x in ipairs(party) do if k ~= i and not x.egg and (x.hp or 1) >= 0 then others = others + 1 end end
  if others == 0 then return "last" end
  if (residents or 0) >= 2 then return "full" end
  return nil
end
-- what a resident would be on withdrawal: { level, exp, gained, moves, fee }
-- deps = { expFor(growth, level), growth, movesAt(level) -> { move } }
function R.grown(slot, deps)
  local m = slot.mon
  local lv0 = m.level or 1
  local exp = (m.exp or deps.expFor(deps.growth or 0, lv0)) + (slot.steps or 0)
  local lv = lv0
  while lv < 100 and exp >= deps.expFor(deps.growth or 0, lv + 1) do lv = lv + 1 end
  local moves = {}
  for _, mv in ipairs(m.moves or {}) do moves[#moves + 1] = mv end
  for L = lv0 + 1, lv do
    for _, mv in ipairs(deps.movesAt and deps.movesAt(L) or {}) do
      local known = false
      for _, x in ipairs(moves) do if x == mv then known = true end end
      if not known then
        if #moves >= 4 then table.remove(moves, 1) end
        moves[#moves + 1] = mv
      end
    end
  end
  local gained = lv - lv0
  return { level = lv, exp = exp, gained = gained, moves = moves, fee = R.FEE_BASE + R.FEE_PER_LEVEL * gained }
end

-- the + store's day-care record as read back from a save (PlusSave.open): { slots = { { mon, steps, level } x <= 2 },
-- egg = record | nil, counter = 0..255, met = { name = true } }; anything else is dropped
function R.cleanStore(d)
  local out = { slots = {}, counter = 0, met = {} }
  if type(d) ~= "table" then return out end
  for _, s in ipairs(type(d.slots) == "table" and d.slots or {}) do
    if #out.slots < 2 and type(s) == "table" and type(s.mon) == "table" and type(s.mon.species) == "number" then
      out.slots[#out.slots + 1] = { mon = s.mon, steps = math.max(0, math.floor(tonumber(s.steps) or 0)), level = tonumber(s.level) }
    end
  end
  if type(d.egg) == "table" and type(d.egg.species) == "number" then out.egg = d.egg end
  out.counter = math.max(0, math.min(255, math.floor(tonumber(d.counter) or 0)))
  for k, v in pairs(type(d.met) == "table" and d.met or {}) do if type(k) == "string" and v then out.met[k] = true end end
  return out
end

-- the hatched POKeMON: level 5, friendship 120, its own name; stats by statsFor(base, level, nature, ivs, evs)
function R.hatch(m, name, base, statsFor, expFor, growth)
  m.egg = nil
  m.eggCycles, m.eggHalf = nil, nil -- eg1
  m.name = name or m.name
  m.level = R.HATCH_LEVEL
  m.friendship = R.HATCH_FRIENDSHIP
  m.metLevel = 0
  m.hatched = true
  m.faceImg = nil
  if statsFor and base then
    local st = statsFor(base, m.level, m.nature, m.ivs, m.evs)
    m.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe }
    m.max, m.hp = st.hp, st.hp
  end
  if expFor then m.exp = expFor(growth or 0, m.level) end
  return m
end

return R
