-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A COLOSSEUM BATTLE'S RULES (round 18). No love.* here: a battle is a table,
-- a turn is a list of events the scene plays (messages, motions, HP changes).
--
-- FROM THE DISC (the cache): the moves' rows (power, accuracy, PP, type,
-- priority, target, effect: Gen 3's effect numbers - Growl 18, Swords Dance
-- 50, Thunderbolt 6, Earthquake 147 ...), the type chart and each type's
-- physical / special category (start.dol), base stats, the species' types,
-- the trainers' POKeMON (species, level, nature, moves).
-- THE GEN 3 RULES (Colosseum runs Ruby / Sapphire's battle engine; the
-- formulas below are Gen 3's, not read from start.dol): the stat formula,
-- damage = ((2L/5 + 2) x power x A / D) / 50, halved for a move that hits
-- both foes in a double, + 2, x2 critical (1/16, 1/8 for effect 43), x1.5
-- same type, the chart per defending type, x(85..100)/100; stat stages
-- (2+n)/2, accuracy stages (3+n)/3; priority then speed (paralysis / 4);
-- burn halves physical attack; poison / burn 1/8 a turn; paralysis 1/4 full;
-- sleep 2-5 turns; confusion hurts itself half the time (40 power typeless).
-- RECONSTRUCTED: the trainers' AI (best expected damage, some chance of a
-- random move), the effects not listed in EFFECTS (they do their damage only),
-- abilities and held items (none), IVs 15 / EVs 0 for every POKeMON.

local R = {}

R.STATS = { "atk", "def", "spa", "spd", "spe" }
R.STAGE_NAME = { atk = "ATTACK", def = "DEFENSE", spa = "SP. ATK", spd = "SP. DEF", spe = "SPEED", acc = "ACCURACY", eva = "EVASIVENESS" }
-- Gen 3 targets as the disc's move rows hold them (0 one chosen, 4 both foes, 5 the user /
-- its side, 6 every other POKeMON); the rest are treated as one chosen target
R.TARGET = { ONE = 0, FOES = 4, SELF = 5, ALL = 6 }
R.PHYSICAL, R.SPECIAL = 1, 2

-- Gen 3 effect numbers -> what they do here
local STAT_UP = { [10] = { "atk", 1 }, [11] = { "def", 1 }, [12] = { "spe", 1 }, [13] = { "spa", 1 }, [14] = { "spd", 1 },
  [15] = { "acc", 1 }, [16] = { "eva", 1 }, [50] = { "atk", 2 }, [51] = { "def", 2 }, [52] = { "spe", 2 }, [53] = { "spa", 2 },
  [54] = { "spd", 2 }, [55] = { "acc", 2 }, [56] = { "eva", 2 } }
local STAT_DOWN = { [18] = { "atk", -1 }, [19] = { "def", -1 }, [20] = { "spe", -1 }, [21] = { "spa", -1 }, [22] = { "spd", -1 },
  [23] = { "acc", -1 }, [24] = { "eva", -1 }, [58] = { "atk", -2 }, [59] = { "def", -2 }, [60] = { "spe", -2 }, [61] = { "spa", -2 },
  [62] = { "spd", -2 }, [63] = { "acc", -2 }, [64] = { "eva", -2 } }
local STAT_DOWN_HIT = { [68] = "atk", [69] = "def", [70] = "spe", [71] = "spa", [72] = "spd", [73] = "acc", [74] = "eva" }
local STATUS_HIT = { [2] = "psn", [4] = "brn", [5] = "frz", [6] = "par" }
local STATUS_MOVE = { [1] = "slp", [66] = "psn", [67] = "par", [33] = "psn" }
R.EFFECTS = { stat = true, status = true, absorb = 3, flinch = 31, heal = 32, highCrit = 43, recoil = 48, confuse = 49,
  confuseHit = 76, alwaysHit = 17, multi = 29, double = 44, level = 87, dragonRage = 41, superFang = 40 }

-- ---- random numbers (a seedable LCG: the same seed plays the same battle) ---------------------
function R.rng(seed)
  local s = (seed or os.time()) % 2147483647
  if s <= 0 then s = 1 end
  return function(n)
    s = (s * 16807) % 2147483647
    if n then return s % n end
    return s / 2147483647
  end
end

-- ---- POKeMON -------------------------------------------------------------------------------------
-- Gen 3 stats (IV 15, EV 0); nature: +10 % / -10 % on (atk, def, spe, spa, spd) by id / 5, id % 5
local NATURE_ORDER = { "atk", "def", "spe", "spa", "spd" }
function R.stats(base, level, nature)
  local iv = 15
  local st = { hp = math.floor((2 * base[1] + iv) * level / 100) + level + 10 }
  local idx = { atk = 2, def = 3, spa = 4, spd = 5, spe = 6 }
  for k, i in pairs(idx) do st[k] = math.floor((2 * base[i] + iv) * level / 100) + 5 end
  if nature and nature >= 0 and nature < 25 then
    local up, down = NATURE_ORDER[math.floor(nature / 5) + 1], NATURE_ORDER[nature % 5 + 1]
    if up ~= down then st[up] = math.floor(st[up] * 11 / 10); st[down] = math.floor(st[down] * 9 / 10) end
  end
  return st
end

-- mon = { name, species, level, hp, max, types = {t1, t2}, moves = { ids }, stats }
function R.newMon(src, data)
  local m = { name = src.name or "?", species = src.species, level = src.level or 5, types = src.types or { 0, 0 },
    side = src.side, status = src.status, stages = { atk = 0, def = 0, spa = 0, spd = 0, spe = 0, acc = 0, eva = 0 }, moves = {} }
  m.stats = src.stats or R.stats(src.base or { 50, 50, 50, 50, 50, 50 }, m.level, src.nature)
  m.max = src.max or m.stats.hp
  m.hp = math.max(0, math.min(m.max, src.hp or m.max))
  for i, id in ipairs(src.moves or {}) do
    local mv = data.moves[id]
    if mv then
      local pp = src.pp and src.pp[i] or mv.pp
      m.moves[#m.moves + 1] = { id = id, pp = pp, max = mv.pp }
    end
  end
  m.friendship = src.friendship
  m.src = src
  return m
end

-- ---- the battle --------------------------------------------------------------------------------
-- data = { moves = {[id] = row}, types = {[t] = {cat, eff}} }; sides[k] = { name, party = { src... }, ai = bool }
function R.new(data, sides, opts)
  opts = opts or {}
  local b = { data = data, rand = R.rng(opts.seed), turn = 0, sides = {}, double = opts.double ~= false, over = nil }
  for k, s in ipairs(sides) do
    local side = { k = k, name = s.name, ai = s.ai, party = {}, active = {}, trainer = s.trainer }
    for _, src in ipairs(s.party) do
      local m = R.newMon(src, data)
      m.side = k
      side.party[#side.party + 1] = m
    end
    local n = b.double and 2 or 1
    for _, m in ipairs(side.party) do
      if #side.active < n and m.hp > 0 then side.active[#side.active + 1] = m; m.slot = #side.active end
    end
    b.sides[k] = side
  end
  return b
end

function R.foe(k) return k == 1 and 2 or 1 end
function R.alive(m) return m and m.hp > 0 end
function R.usable(side)
  for _, m in ipairs(side.party) do if m.hp > 0 then return true end end
  return false
end

local function stageRatio(n) if n >= 0 then return (2 + n) / 2 end return 2 / (2 - n) end
local function accRatio(n) if n >= 0 then return (3 + n) / 3 end return 3 / (3 - n) end
R.stageRatio, R.accRatio = stageRatio, accRatio

function R.speed(m)
  local s = m.stats.spe * stageRatio(m.stages.spe)
  if m.status == "par" then s = s / 4 end
  return s
end

function R.category(b, mv)
  local t = b.data.types and b.data.types[mv.type]
  if t and t.cat == R.SPECIAL then return R.SPECIAL end
  return R.PHYSICAL
end

function R.effectiveness(b, mvType, def)
  local t = b.data.types and b.data.types[mvType]
  if not t then return 1 end
  local e = 1
  local t1, t2 = def.types[1], def.types[2]
  e = e * (t.eff[t1] or 1)
  if t2 ~= t1 then e = e * (t.eff[t2] or 1) end
  if e > 0 and R.levitates(mvType, def) then R.cpfix1.levitate = R.cpfix1.levitate + 1; return 0 end -- cpfix1: LEVITATE (Gen 3 typecalc)
  return e
end

-- cpfix1: a battler's ability id (Gen 3 numbers). The battler's / its member's own, else the species row's pair
-- (BattleApp.src's `abilities` = the summary's a = { a1, a2 }; a2 by the personality's low bit when it has one - the
-- rule battle/fx/Boom8 and battle/Weather1 use), else the species tables those two hold for the running battle.
R.LEVITATE, R.TYPE_GROUND = 26, 4
R.cpfix1 = { levitate = 0 }
function R.abilityOf(m)
  if type(m) ~= "table" then return nil end
  if type(m.ability) == "number" then return m.ability end
  local src = type(m.src) == "table" and m.src or {}
  if type(src.ability) == "number" then return src.ability end
  local mem = type(src.member) == "table" and src.member or nil
  if mem and type(mem.ability) == "number" then return mem.ability end
  local a = type(src.abilities) == "table" and src.abilities or nil
  if not a then
    local W, B8 = package.loaded["src.colosseum.battle.Weather1"], package.loaded["src.colosseum.battle.fx.Boom8"]
    local sp = m.species or src.species
    for _, S in ipairs({ type(W) == "table" and W.summary or false, type(B8) == "table" and B8.summary or false }) do
      local row = S and S.species and sp and S.species[sp]
      if row and type(row.a) == "table" then a = row.a; break end
    end
  end
  if not a then return nil end
  local pid = (mem and mem.pid) or src.pid
  if type(pid) == "number" and pid % 2 == 1 and (a[2] or 0) ~= 0 then return a[2] end
  return (a[1] or 0) ~= 0 and a[1] or nil
end

-- cpfix1: Gen 3's LEVITATE: a GROUND move does not touch the holder (typecalc: MISSED | DOESN'T AFFECT, the miss
-- line "<0x10> makes GROUND moves miss with <0x1B>!" = 30017). No Mold Breaker in Gen 3.
function R.levitates(mvType, def)
  return mvType == R.TYPE_GROUND and R.abilityOf(def) == R.LEVITATE
end
R.TEXT_GROUND_MISS = 30017
function R.abilityName(id)
  local okB, B8 = pcall(require, "src.colosseum.battle.fx.Boom8")
  local S = okB and B8.summary or nil
  local W = package.loaded["src.colosseum.battle.Weather1"]
  S = S or (type(W) == "table" and W.summary) or nil
  local key = S and S.abilities and S.abilities[id]
  local common = (okB and B8.common) or (type(W) == "table" and W.common) or nil
  local s = key and common and common[key]
  if type(s) == "string" then return (s:gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
  return id == R.LEVITATE and "LEVITATE" or ("ABILITY " .. tostring(id))
end

-- Gen 3 damage: returns damage, effectiveness, critical
function R.damage(b, att, def, mv, o)
  o = o or {}
  local power = mv.power or 0
  if power == 1 then power = R.variablePower(att, mv) end
  if power == 0 then return 0, 1, false end
  local cat = R.category(b, mv)
  local ak, dk = cat == R.SPECIAL and "spa" or "atk", cat == R.SPECIAL and "spd" or "def"
  local crit = o.crit
  local as, ds = att.stages[ak], def.stages[dk]
  if crit then as, ds = math.max(0, as), math.min(0, ds) end
  local A = math.floor(att.stats[ak] * stageRatio(as))
  local D = math.max(1, math.floor(def.stats[dk] * stageRatio(ds)))
  if cat == R.PHYSICAL and att.status == "brn" then A = math.floor(A / 2) end
  local d = math.floor(math.floor(math.floor(2 * att.level / 5 + 2) * power * A / D) / 50)
  if o.spread then d = math.floor(d / 2) end
  if R.weatherBase then d = R.weatherBase(b, att, def, mv, d) end -- weather: rain / sun / Solar Beam / Weather Ball on the base (battle/Weather1)
  d = d + 2
  if crit then d = d * 2 end
  if mv.type == att.types[1] or mv.type == att.types[2] then d = math.floor(d * 3 / 2) end
  local eff = R.effectiveness(b, mv.type, def)
  d = math.floor(d * eff)
  if eff == 0 then return 0, 0, false end
  local r = o.roll or (85 + b.rand(16))
  d = math.floor(d * r / 100)
  return math.max(1, d), eff, crit and true or false
end

-- variable power (Gen 3): Return (effect 121) friendship x 10 / 25, Frustration (123)
-- (255 - friendship) x 10 / 25; the rest (Low Kick, Flail ...) a middle 70 (RECONSTRUCTED)
R.FRIENDSHIP = 70
function R.variablePower(att, mv)
  local fr = att.friendship or R.FRIENDSHIP
  if mv.effect == 121 then return math.max(1, math.floor(fr * 10 / 25)) end
  if mv.effect == 123 then return math.max(1, math.floor((255 - fr) * 10 / 25)) end
  return 70
end

function R.hits(b, att, def, mv)
  if (mv.acc or 0) == 0 or mv.effect == R.EFFECTS.alwaysHit then return true end
  local n = math.max(-6, math.min(6, att.stages.acc - def.stages.eva))
  return b.rand(100) + 1 <= mv.acc * accRatio(n)
end

-- the move's targets for a user and its chosen target
function R.targets(b, att, mv, chosen)
  local foe = b.sides[R.foe(att.side)]
  local own = b.sides[att.side]
  local out = {}
  local t = mv.target or 0
  if t == R.TARGET.SELF then return { att }, false end
  if t == R.TARGET.FOES then
    for _, m in ipairs(foe.active) do if R.alive(m) then out[#out + 1] = m end end
    return out, #out > 1
  end
  if t == R.TARGET.ALL then
    for _, m in ipairs(foe.active) do if R.alive(m) then out[#out + 1] = m end end
    for _, m in ipairs(own.active) do if m ~= att and R.alive(m) then out[#out + 1] = m end end
    return out, #out > 1
  end
  local tg = chosen
  if not R.alive(tg) or tg == att or (tg.side == att.side and not R.allyTargets) then -- front r8: a chosen partner stays the target (0x8026503C entry 0x0E; R.allyTargets set by front/Target8)
    tg = nil
    for _, m in ipairs(foe.active) do if R.alive(m) then tg = m; break end end
  end
  return { tg }, false
end

-- ---- the AI (RECONSTRUCTED) ------------------------------------------------------------------------
function R.choose(b, m)
  local foe = b.sides[R.foe(m.side)]
  local best, bestScore, any = nil, -1, {}
  for i, slot in ipairs(m.moves) do
    if slot.pp > 0 then
      any[#any + 1] = i
      local mv = b.data.moves[slot.id]
      for _, d in ipairs(foe.active) do
        if R.alive(d) then
          local score = 0
          if (mv.power or 0) > 0 then
            score = (mv.power > 1 and mv.power or R.variablePower(m, mv)) * R.effectiveness(b, mv.type, d)
            if mv.type == m.types[1] or mv.type == m.types[2] then score = score * 1.5 end
            score = score * ((mv.acc or 0) > 0 and mv.acc / 100 or 1)
          else
            score = 15
          end
          if score > bestScore then best, bestScore = { move = i, target = d }, score end
        end
      end
    end
  end
  if #any == 0 then return { move = 0 } end
  if b.rand(100) < 20 then
    local i = any[b.rand(#any) + 1]
    local d
    for _, x in ipairs(foe.active) do if R.alive(x) then d = x; if b.rand(2) == 0 then break end end end
    return { move = i, target = d }
  end
  return best or { move = any[1] }
end

-- ---- a turn -------------------------------------------------------------------------------------
-- actions: { { mon, move = index (0 = Struggle), target = mon } }; returns events
function R.turn(b, actions)
  b.turn = b.turn + 1
  local ev = {}
  local function say(id, vars) ev[#ev + 1] = { t = "msg", id = id, vars = vars or {} } end
  local order = {}
  for _, a in ipairs(actions) do
    if R.alive(a.mon) then
      local slot = a.mon.moves[a.move]
      local mv = slot and b.data.moves[slot.id] or { power = 50, type = 0, acc = 0, pp = 1, effect = 48, pri = 0 }
      a.mv, a.pri, a.spd, a.tie = mv, mv.pri or 0, R.speed(a.mon), b.rand(1000)
      if a.pri > 127 then a.pri = a.pri - 256 end
      order[#order + 1] = a
    end
  end
  table.sort(order, function(x, y)
    if x.pri ~= y.pri then return x.pri > y.pri end
    if x.spd ~= y.spd then return x.spd > y.spd end
    return x.tie < y.tie
  end)
  for _, a in ipairs(order) do
    local m = a.mon
    -- round 19: nothing left to fight (the other side is out of POKeMON): the battle is over
    if R.alive(m) and not b.over and R.usable(b.sides[R.foe(m.side)]) then R.act(b, a, ev, say) end
    m.flinch = nil
  end
  -- a flinch lasts to the end of the turn it was caused in
  for k = 1, 2 do for _, m in ipairs(b.sides[k].active) do m.flinch = nil end end
  if R.weatherEndTurn then R.weatherEndTurn(b, ev, say) end -- weather: the end-of-turn weather before poison / burn (battle/Weather1)
  -- residual damage
  for k = 1, 2 do
    for _, m in ipairs(b.sides[k].active) do
      if R.alive(m) and (m.status == "psn" or m.status == "brn") then
        local d = math.max(1, math.floor(m.max / 8))
        say(m.status == "psn" and 30036 or 30042, { [0x0F] = m })
        R.hurt(b, m, d, ev)
      end
    end
  end
  R.checkEnd(b, ev)
  return ev
end

function R.hurt(b, m, d, ev, later)
  local from = m.hp
  m.hp = math.max(0, m.hp - d)
  ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp }
  if m.hp == 0 and not later then R.fainted(m, ev) end
end

function R.fainted(m, ev)
  ev[#ev + 1] = { t = "motion", mon = m, motion = "faint" }
  ev[#ev + 1] = { t = "msg", id = 30465, vars = { [0x1E] = m } }
  ev[#ev + 1] = { t = "faint", mon = m }
end

function R.heal(m, d, ev)
  local from = m.hp
  m.hp = math.min(m.max, m.hp + d)
  if m.hp ~= from then ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp } end
end

local function stageChange(b, m, stat, n, ev, say)
  local cur = m.stages[stat]
  local v = math.max(-6, math.min(6, cur + n))
  if v == cur then say(n > 0 and 30056 or 30057, { [0x10] = m, [0x0D] = R.STAGE_NAME[stat] }); return end
  m.stages[stat] = v
  ev[#ev + 1] = { t = "stat", mon = m, stat = stat, n = n }
  say(30251, { [0x10] = m, [0x0D] = R.STAGE_NAME[stat], [0x0E] = math.abs(n) >= 2 and { msg = n > 0 and 30246 or 30248 } or "",
    [0x41] = { msg = n > 0 and 30247 or 30249 } })
end

local function setStatus(b, m, st, ev, say)
  if m.status or not R.alive(m) then return false end
  m.status = st
  if st == "slp" then m.sleep = 2 + b.rand(4) end
  ev[#ev + 1] = { t = "status", mon = m, status = st }
  say(({ slp = 30029, psn = 30034, brn = 30040, frz = 30044, par = 30050 })[st], { [0x12] = m })
  return true
end

function R.act(b, a, ev, say)
  local m = a.mon
  -- status before moving
  if m.status == "slp" then
    m.sleep = (m.sleep or 1) - 1
    if m.sleep > 0 then say(30108, { [0x0F] = m }); return end
    m.status = nil; say(30109, { [0x0F] = m }); ev[#ev + 1] = { t = "status", mon = m }
  elseif m.status == "frz" then
    if b.rand(5) ~= 0 then say(30046, { [0x0F] = m }); return end
    m.status = nil; ev[#ev + 1] = { t = "status", mon = m }
  end
  if m.flinch then say(30069, { [0x0F] = m }); return end
  if m.confused then
    m.confused = m.confused - 1
    if m.confused <= 0 then m.confused = nil; say(30061, { [0x0F] = m })
    else
      say(30060, { [0x0F] = m })
      if b.rand(2) == 0 then
        say(30280)
        local d = R.damage(b, m, m, { power = 40, type = 9, acc = 0 }, { roll = 100 })
        ev[#ev + 1] = { t = "motion", mon = m, motion = "damage" }
        R.hurt(b, m, d, ev)
        return
      end
    end
  end
  if m.status == "par" and b.rand(4) == 0 then say(30052, { [0x0F] = m }); return end
  local slot = m.moves[a.move]
  local mv = a.mv
  if slot then slot.pp = math.max(0, slot.pp - 1) end
  ev[#ev + 1] = { t = "msg", id = 30349, vars = { [0x0F] = m, [0x28] = { move = slot and slot.id or 165 }, [0x0E] = "!" } }
  local targets, spread = R.targets(b, m, mv, a.target)
  ev[#ev + 1] = { t = "motion", mon = m, motion = (mv.power or 0) > 0 and "attack" or "special", targets = targets }
  if #targets == 0 then say(30279); return end
  local e = mv.effect or 0
  for _, d in ipairs(targets) do
    if R.alive(d) and not b.over then
      if d ~= m and not R.hits(b, m, d, mv) then
        say(30014, { [0x0F] = m })
      elseif (mv.power or 0) > 0 or e == R.EFFECTS.level or e == R.EFFECTS.dragonRage or e == R.EFFECTS.superFang then
        local hits = 1
        if e == R.EFFECTS.multi then hits = ({ 2, 2, 2, 3, 3, 3, 4, 5 })[b.rand(8) + 1] elseif e == R.EFFECTS.double then hits = 2 end
        local total, n = 0, 0
        for _ = 1, hits do
          if not R.alive(d) then break end
          local dmg, eff, crit
          if e == R.EFFECTS.level then dmg, eff = m.level, R.effectiveness(b, mv.type, d) > 0 and 1 or 0
          elseif e == R.EFFECTS.dragonRage then dmg, eff = 40, 1
          elseif e == R.EFFECTS.superFang then dmg, eff = math.max(1, math.floor(d.hp / 2)), R.effectiveness(b, mv.type, d) > 0 and 1 or 0
          else
            local critChance = e == R.EFFECTS.highCrit and 8 or 16
            dmg, eff, crit = R.damage(b, m, d, mv, { spread = spread, crit = b.rand(critChance) == 0 })
          end
          if eff == 0 and R.levitates(mv.type, d) then say(R.TEXT_GROUND_MISS, { [0x10] = d, [0x1B] = { name = R.abilityName(R.LEVITATE) } }); break end -- cpfix1
          if eff == 0 then say(30019, { [0x10] = d }); break end
          ev[#ev + 1] = { t = "motion", mon = d, motion = "damage", eff = eff, hit = true } -- xdaud4: the hit's effectiveness (XD's hit sound 0x540 / 0x541 / 0x544)
          if crit then say(30257) end
          local before = d.hp
          R.hurt(b, d, dmg, ev, true)
          total, n = total + (before - d.hp), n + 1
          -- the effectiveness line comes before the fall (as the games show it)
          if eff > 1 and n == 1 then say(30263) elseif eff < 1 and n == 1 then say(30262) end
          if d.hp == 0 then R.fainted(d, ev) end
        end
        if hits > 1 and n > 0 then say(30028, { [0x2F] = tostring(n) }) end
        -- secondary effects of a damaging move
        if R.alive(d) and total > 0 then
          local chance = mv.chance or 0
          local roll = chance == 0 or b.rand(100) < chance
          if STATUS_HIT[e] and chance > 0 and roll then setStatus(b, d, STATUS_HIT[e], ev, say) end
          if STAT_DOWN_HIT[e] and chance > 0 and roll then stageChange(b, d, STAT_DOWN_HIT[e], -1, ev, say) end
          if e == R.EFFECTS.flinch and roll then d.flinch = true end
          if e == R.EFFECTS.confuseHit and chance > 0 and roll and not d.confused then d.confused = 2 + b.rand(4); say(30062, { [0x12] = d }) end
        end
        if e == R.EFFECTS.absorb and total > 0 then R.heal(m, math.max(1, math.floor(total / 2)), ev); say(30039, { [0x10] = d }) end
        if e == R.EFFECTS.recoil and total > 0 and R.alive(m) then say(30100, { [0x0F] = m }); R.hurt(b, m, require("src.colosseum.battle.Recoil41").forBattle(b, m, slot, total), ev) end -- r41: SHADOW RUSH's own branch (battle/Recoil41)
      else
        -- status moves
        if STAT_UP[e] then stageChange(b, d == m and m or m, STAT_UP[e][1], STAT_UP[e][2], ev, say)
        elseif STAT_DOWN[e] then stageChange(b, d, STAT_DOWN[e][1], STAT_DOWN[e][2], ev, say)
        elseif STATUS_MOVE[e] then
          if R.effectiveness(b, mv.type, d) == 0 and e == 67 then say(30019, { [0x10] = d })
          elseif not setStatus(b, d, STATUS_MOVE[e], ev, say) then say(30279) end
        elseif e == R.EFFECTS.confuse then
          if d.confused then say(30063, { [0x10] = d }) else d.confused = 2 + b.rand(4); say(30062, { [0x12] = d }) end
        elseif e == R.EFFECTS.heal then
          if m.hp >= m.max then say(30279) else R.heal(m, math.floor(m.max / 2), ev) end
        else
          say(30279) -- not ported: "But it failed!"
          ev[#ev].unported = e
        end
      end
    end
  end
end

-- KOs: the next healthy POKeMON comes in (the player's too: RECONSTRUCTED, the game asks);
-- a side with none left loses
function R.checkEnd(b, ev)
  for k = 1, 2 do
    local side = b.sides[k]
    for i, m in ipairs(side.active) do
      if not R.alive(m) then
        local nxt
        for _, x in ipairs(side.party) do
          local inUse = false
          for _, y in ipairs(side.active) do if y == x then inUse = true end end
          if R.alive(x) and not inUse then nxt = x; break end
        end
        if nxt then
          side.active[i] = nxt
          nxt.slot = i
          nxt.side = k
          ev[#ev + 1] = { t = "switch", side = k, slot = i, mon = nxt, out = m }
          if k == 1 then ev[#ev + 1] = { t = "msg", id = 30330, vars = { [0x0D] = nxt } }
          else ev[#ev + 1] = { t = "msg", id = 30326, vars = { [0x25] = side.name or "", [0x0D] = nxt } } end
        end
      end
    end
  end
  for k = 1, 2 do
    if not R.usable(b.sides[k]) then
      b.over = k == 1 and "lost" or "won"
      ev[#ev + 1] = { t = "end", result = b.over }
      return b.over
    end
  end
  return nil
end

return R
