-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD-RULES-1 (tag xdrules1): THE STATUS MOVES THE RULES LEFT "NOT PORTED" ("But it failed!"), for Colosseum AND XD.
--
-- Both games run Ruby / Sapphire's battle engine (the move rows carry Gen 3's effect numbers - checked on the XD cache:
-- SUBSTITUTE 79, PROTECT 111, CURSE 109, ... the same as Colosseum's), so the rule is the same in both games and the
-- fix is here, shared, over battle/BattleRules (wrapped R.act / R.hurt / R.hits / R.damage / R.turn / R.checkEnd;
-- installed after Turns2 so these wrappers are outermost). The root of the XD report was twofold:
--   1. XD battles never installed battle/Turns2 (PROTECT, DETECT, ENDURE, SPIKES, PERISH SONG, DESTINY BOND, ENCORE,
--      LEECH SEED, DEFENSE CURL ...), battle/Weather1's rules (RAIN DANCE, SUNNY DAY, SANDSTORM) or FixCore1's
--      TRANSFORM: only Colosseum's field (field/FieldScripts, field/FixCore1) and Battle Mode installed them.
--      xd/Xd17Battle.install now installs them for XD too (M.installXd).
--   2. ~30 Gen 3 effects were implemented nowhere (Colosseum failed them too): below.
-- The lines are Colosseum's fight text ids (R / S's battle string table; XD's twins in xd/XdBattle FIGHT_IDS, matched
-- by text on the two discs). RECONSTRUCTED (Gen 3's rules, pokeruby / pokeemerald battle scripts; Colosseum's /
-- XD's own effect scripts are not traced): the turn counts (screens / MIST / SAFEGUARD 5), the costs (SUBSTITUTE 1/4,
-- BELLY DRUM 1/2, ghost CURSE 1/2 then 1/4 a turn), METRONOME's excluded moves, the end-of-turn order (these lines
-- come after Turns2's), the screens' x1/2 (x2/3 in a double with two foes up). Not done here: MEAN LOOK / SPIDER WEB
-- set the trap flag (m.e3.trapped) but the switch / run menus do not read it yet; SKETCH / MIMIC last for the battle.
--
-- A MOVE THAT FAILS PLAYS NO ANIMATION (item 2): Gen 3's attackanimation is skipped whenever the move result is
-- missed / doesn't affect / failed (the fail checks run before the animation call), and the stat moves at +6 / -6
-- jump past it. The move's motion event gets fail3 = true when its events hold a failure line and no effect; the
-- app clears the move (fx1move / move33: no sequence, no move shot) before that motion starts, as xd/Xd40Miss does
-- for a miss. SPLASH is not a failure: it animates, then "But nothing happened!" (30278).
-- XDRULES1=0 (env) or M.ON = false: before.

local M = {}
M.ON = not (os.getenv and os.getenv("XDRULES1") == "0")
M.stats = {}
local function stat(k) M.stats[k] = (M.stats[k] or 0) + 1 end

M.E = { HAZE = 25, CONVERSION = 30, HEAL = 32, REST = 37, LIGHTSCREEN = 35, MIST = 46, FOCUS = 47, REFLECT = 65,
  SUBSTITUTE = 79, MIMIC = 82, METRONOME = 83, SPLASH = 85, PAINSPLIT = 91, CONVERSION2 = 93, LOCKON = 94, SKETCH = 95,
  SPITE = 100, HEALBELL = 102, MEANLOOK = 106, MINIMIZE = 108, CURSE = 109, FORESIGHT = 113, SWAGGER = 118,
  ATTRACT = 120, SAFEGUARD = 124, BELLYDRUM = 142, PSYCHUP = 143, SOFTBOILED = 157, WISP = 167, IMPRISON = 192,
  DREAMEATER = 8, TOXIC = 33, POISON = 66 }
local E = M.E
-- stand-in effects (not ported -> the rules' own fail path, its unported marker is ours)
M.SUBFAIL, M.DREAMFAIL, M.IMMUNE = -79, -8, -33

M.L = { FAILED = 30279, NOTHING = 30278, NO_EFFECT = 30019, HP_FULL = 30071, REST = 30080, USED = 30349,
  HAZE = 30299, TYPE = 30068, LSCREEN = 30072, REFLECT = 30074, VEIL = 30076, SAFE_BLOCK = 30077, SAFE_END = 30078,
  MIST = 30097, MIST_BLOCK = 30098, PUMPED = 30099, WORE_OFF = 30104, SUB = 30127, SUB_HAS = 30128, SUB_TOOK = 30129,
  SUB_FADE = 30130, SUB_WEAK = 30301, AIM = 30137, SKETCH = 30138, SPITE = 30141, TRAPPED = 30143, CURSE = 30146,
  CURSED = 30147, IDENT = 30150, BELLY = 30155, PSYCH = 30156, SEAL = 30186, SEALED = 30208, PAIN = 30302,
  BELL = 30303, MIMIC = 30315, LOVE = 30064, IN_LOVE = 30065, LOVE_STOP = 30066, CONFUSED = 30062,
  ALREADY_CONF = 30063, BURNED = 30040, DREAM = 30055, DREAM_NO = 30033, STAT = 30251, ROSE = 30247,
  SHARPLY = 30246, FELL = 30249, HARSHLY = 30248, NOT_HIGHER = 30056, NOT_LOWER = 30057,
  ALREADY = { slp = 30031, psn = 30037, par = 30053, brn = 30043 } }
local L = M.L
-- the failure lines (a move whose events hold one of these and no effect played no animation)
M.FAIL_LINES = { [30279] = true, [30019] = true, [30031] = true, [30032] = true, [30037] = true, [30043] = true,
  [30053] = true, [30063] = true, [30071] = true, [30128] = true, [30301] = true, [30033] = true, [30125] = true,
  [30056] = true, [30057] = true, [30098] = true, [30077] = true, [30106] = true,
  [30015] = true } -- (30015 = Turns2's "protected itself" for a move PROTECT blocked: Dolphin xr1_dol_protect, the foe's SLUDGE BOMB plays nothing)
M.EFFECT_EVENTS = { hp = true, stat = true, status = true, weather = true, transform = true, faint = true }

M.TYPE = { NORMAL = 0, FIGHTING = 1, POISON = 3, GHOST = 7, STEEL = 8, MYSTERY = 9, FIRE = 10 }
M.TYPE_NAME = { [0] = "NORMAL", "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL", "???",
  "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC", "ICE", "DRAGON", "DARK" }
M.TURNS = 5
M.STRUGGLE, M.METRONOME_ID, M.MIMIC_ID, M.SKETCH_ID = 165, 118, 102, 166
-- METRONOME never calls these (Gen 3's sMovesForbiddenToCopy): METRONOME, STRUGGLE, SKETCH, MIMIC, COUNTER, MIRROR COAT,
-- PROTECT, DETECT, ENDURE, DESTINY BOND, SLEEP TALK, THIEF, FOLLOW ME, SNATCH, HELPING HAND, COVET, TRICK, FOCUS PUNCH
M.NO_METRONOME = {}
for _, id in ipairs({ 118, 165, 166, 102, 68, 243, 182, 197, 203, 194, 214, 168, 266, 289, 270, 343, 271, 264 }) do M.NO_METRONOME[id] = true end
M.MAX_MOVE = 354
-- a target behind a SUBSTITUTE: these status moves fail (Gen 3's jumpifstatus2 SUBSTITUTE in their scripts)
M.SUB_BLOCK = { [1] = true, [33] = true, [66] = true, [67] = true, [49] = true, [118] = true, [167] = true, [84] = true,
  [106] = true, [91] = true, [166] = true, [107] = true }
for e = 18, 24 do M.SUB_BLOCK[e] = true end
for e = 58, 64 do M.SUB_BLOCK[e] = true end
M.STATUS_MOVE = { [1] = "slp", [33] = "psn", [66] = "psn", [67] = "par", [167] = "brn" }

local R -- BattleRules
M.cur = nil

local function e3(m) m.e3 = m.e3 or {}; return m.e3 end
local function sides3(b) b.e3 = b.e3 or { {}, {} }; return b.e3 end
local function msg(ev, id, vars) ev[#ev + 1] = { t = "msg", id = id, vars = vars or {} } end
local function hasType(m, t) return m and m.types and (m.types[1] == t or m.types[2] == t) end
local function team(side) return side == 1 and "Your team" or "The opposing team" end
local function slotIndex(m, id) for i, s in ipairs(m.moves or {}) do if s.id == id then return i end end return nil end
local function copy(t) local c = {} for k, v in pairs(t or {}) do c[k] = v end return c end
local function lastOf(d) local s = d and d.e3; return s and s.last end

local function stage(ev, m, st, n)
  local cur = m.stages[st] or 0
  local v = math.max(-6, math.min(6, cur + n))
  if v == cur then msg(ev, n > 0 and L.NOT_HIGHER or L.NOT_LOWER, { [0x10] = m, [0x0D] = R.STAGE_NAME[st] }); return false end
  m.stages[st] = v
  ev[#ev + 1] = { t = "stat", mon = m, stat = st, n = n }
  msg(ev, L.STAT, { [0x10] = m, [0x0D] = R.STAGE_NAME[st], [0x0E] = math.abs(n) >= 2 and { msg = n > 0 and L.SHARPLY or L.HARSHLY } or "",
    [0x41] = { msg = n > 0 and L.ROSE or L.FELL } })
  return true
end

-- the events of this act's own move (from its attack / special motion to the next "used" line)
local function moveSpan(ev, n0, m)
  local mi
  for i = n0 + 1, #ev do local x = ev[i]; if x.t == "motion" and x.mon == m and (x.motion == "attack" or x.motion == "special") then mi = i; break end end
  if not mi then return nil end
  local last = #ev
  for i = mi + 1, #ev do local x = ev[i]; if x.t == "msg" and x.id == L.USED then last = i - 1; break end end
  return mi, last
end

-- (pure over the events) item 2: the move's motion gets fail3 when its events hold a failure and no effect
function M.markFail(ev, n0, m)
  local mi, last = moveSpan(ev, n0, m)
  if not mi then return false end
  local failed, effect = false, false
  for i = mi + 1, last do
    local x = ev[i]
    if x.t == "msg" and M.FAIL_LINES[x.id] and not x.unported then failed = true end -- (a line still marked not ported may be turned into a result by an outer wrapper: the app decides on the final queue, M.queueFail)
    if M.EFFECT_EVENTS[x.t] or (x.t == "motion" and x.motion == "damage") then effect = true end
  end
  if failed and not effect then ev[mi].fail3 = true; stat("noAnim"); return true end
  return false
end

-- replace the unported fail line (marker e) of this act; returns its index (the line removed) or nil
local function takeFail(ev, n0, e)
  for i = #ev, n0 + 1, -1 do local x = ev[i]; if x.t == "msg" and x.unported == e then table.remove(ev, i); return i end end
  return nil
end
local function insertAt(ev, i, list) for k, x in ipairs(list) do table.insert(ev, i + k - 1, x) end end

local function targetOf(b, m, a, mv)
  local t = R.targets(b, m, mv or a.mv or {}, a.target)
  return t and t[1]
end

-- the chosen move's effect after the rules ran (tmp = the events to put where the fail line was)
local function resolve(b, a, e, id, d, tmp)
  local m = a.mon
  local s = e3(m)
  local function fail() msg(tmp, L.FAILED) end
  local sc = sides3(b)
  if e == E.HAZE then
    for k = 1, 2 do for _, x in ipairs(b.sides[k].active) do for st in pairs(x.stages or {}) do x.stages[st] = 0 end end end
    msg(tmp, L.HAZE)
  elseif e == E.CONVERSION then
    local pick = {}
    for _, sl in ipairs(m.moves or {}) do
      local mv = b.data.moves[sl.id]
      local t = mv and mv.type
      if t and t ~= M.TYPE.MYSTERY and sl.id ~= 174 and not hasType(m, t) then pick[#pick + 1] = t end -- (CURSE's ??? type left out)
    end
    if #pick == 0 then return fail() end
    local t = pick[b.rand(#pick) + 1]
    m.types = { t, t }
    msg(tmp, L.TYPE, { [0x0F] = m, [0x0D] = M.TYPE_NAME[t] or "???" })
  elseif e == E.CONVERSION2 then
    local lt = s.hitType
    if lt == nil then return fail() end
    local pick = {}
    for t = 0, 17 do
      if t ~= M.TYPE.MYSTERY and not hasType(m, t) then
        local row = b.data.types and b.data.types[lt]
        if row and (row.eff[t] or 1) < 1 then pick[#pick + 1] = t end
      end
    end
    if #pick == 0 then return fail() end
    local t = pick[b.rand(#pick) + 1]
    m.types = { t, t }
    msg(tmp, L.TYPE, { [0x0F] = m, [0x0D] = M.TYPE_NAME[t] or "???" })
  elseif e == E.LIGHTSCREEN or e == E.REFLECT or e == E.MIST or e == E.SAFEGUARD then
    local key = ({ [E.LIGHTSCREEN] = "lscreen", [E.REFLECT] = "reflect", [E.MIST] = "mist", [E.SAFEGUARD] = "safe" })[e]
    local side = sc[m.side]
    if side[key] then return fail() end
    side[key] = { n = M.TURNS, id = id }
    if e == E.LIGHTSCREEN then msg(tmp, L.LSCREEN, { [0x20] = team(m.side), [0x28] = { move = id } })
    elseif e == E.REFLECT then msg(tmp, L.REFLECT, { [0x20] = team(m.side), [0x28] = { move = id } })
    elseif e == E.MIST then msg(tmp, L.MIST, { [0x20] = team(m.side) })
    else msg(tmp, L.VEIL, { [0x1F] = team(m.side) }) end
  elseif e == E.FOCUS then
    if s.focus then return fail() end
    s.focus = true
    msg(tmp, L.PUMPED, { [0x0F] = m })
  elseif e == E.SUBSTITUTE then
    local cost = math.floor(m.max / 4)
    if s.sub then msg(tmp, L.SUB_HAS, { [0x0F] = m }); return end
    if cost < 1 or m.hp <= cost then msg(tmp, L.SUB_WEAK); return end
    R.hurt(b, m, cost, tmp)
    s.sub = cost
    msg(tmp, L.SUB, { [0x0F] = m })
  elseif e == E.MIMIC or e == E.SKETCH then
    local last = lastOf(d)
    local slot = m.moves[a.move]
    if not (d and slot and last) or last == M.STRUGGLE or last == M.SKETCH_ID or last == M.MIMIC_ID or last == M.METRONOME_ID or slotIndex(m, last) then return fail() end
    local row = b.data.moves[last]
    if not row then return fail() end
    s.copied = s.copied or {}
    s.copied[a.move] = s.copied[a.move] or { id = slot.id, pp = slot.pp, max = slot.max }
    slot.id = last
    if e == E.MIMIC then slot.pp, slot.max = math.min(5, row.pp or 5), math.min(5, row.pp or 5)
    else slot.pp, slot.max = row.pp or slot.pp, row.pp or slot.max end
    msg(tmp, e == E.MIMIC and L.MIMIC or L.SKETCH, { [0x0F] = m, [0x0D] = { move = last } })
  elseif e == E.PAINSPLIT then
    if not (d and d ~= m and R.alive(d)) then return fail() end
    local avg = math.floor((m.hp + d.hp) / 2)
    for _, x in ipairs({ m, d }) do
      if x.hp > avg then R.hurt(b, x, x.hp - avg, tmp, true) elseif x.hp < avg then R.heal(x, avg - x.hp, tmp) end
    end
    msg(tmp, L.PAIN)
  elseif e == E.LOCKON then
    if not (d and d ~= m) or (s.lockOn and s.lockOn.target == d and s.lockOn.turn >= b.turn) then return fail() end
    s.lockOn = { target = d, turn = b.turn + 1 }
    msg(tmp, L.AIM, { [0x0F] = m, [0x10] = d })
  elseif e == E.SPITE then
    local last = lastOf(d)
    local li = last and slotIndex(d, last)
    if not li or d.moves[li].pp <= 0 then return fail() end
    local n = math.min(d.moves[li].pp, 2 + b.rand(4))
    d.moves[li].pp = d.moves[li].pp - n
    msg(tmp, L.SPITE, { [0x10] = d, [0x0D] = { move = last }, [0x2F] = tostring(n) })
  elseif e == E.HEALBELL then
    msg(tmp, L.BELL)
    for _, x in ipairs(b.sides[m.side].party) do
      if x.status and R.alive(x) then x.status, x.sleep = nil, nil; tmp[#tmp + 1] = { t = "status", mon = x } end
    end
  elseif e == E.MEANLOOK then
    if not (d and d ~= m) or e3(d).trapped then return fail() end
    d.e3.trapped = m
    msg(tmp, L.TRAPPED, { [0x10] = d })
  elseif e == E.MINIMIZE then
    stage(tmp, m, "eva", 1)
    s.minimized = true
  elseif e == E.CURSE then
    if hasType(m, M.TYPE.GHOST) then
      if not (d and d ~= m) or e3(d).cursed then return fail() end
      R.hurt(b, m, math.max(1, math.floor(m.max / 2)), tmp)
      d.e3.cursed = true
      msg(tmp, L.CURSE, { [0x0F] = m, [0x10] = d })
    else
      if (m.stages.atk or 0) >= 6 and (m.stages.def or 0) >= 6 then return fail() end
      stage(tmp, m, "spe", -1); stage(tmp, m, "atk", 1); stage(tmp, m, "def", 1)
    end
  elseif e == E.FORESIGHT then
    if not (d and d ~= m) then return fail() end
    e3(d).foresight = true
    msg(tmp, L.IDENT, { [0x0F] = m, [0x10] = d })
  elseif e == E.SWAGGER then
    if not (d and d ~= m) then return fail() end
    if (d.stages.atk or 0) >= 6 and d.confused then return fail() end
    stage(tmp, d, "atk", 2)
    if d.confused then msg(tmp, L.ALREADY_CONF, { [0x10] = d }) else d.confused = 2 + b.rand(4); msg(tmp, L.CONFUSED, { [0x12] = d }) end
  elseif e == E.ATTRACT then
    local g1, g2 = m.gender, d and d.gender
    if not (d and d ~= m) or not (g1 == 0 or g1 == 1) or not (g2 == 0 or g2 == 1) or g1 == g2 or e3(d).attract then return fail() end
    d.e3.attract = m
    msg(tmp, L.LOVE, { [0x10] = d })
  elseif e == E.BELLYDRUM then
    local cost = math.floor(m.max / 2)
    if m.hp <= cost or (m.stages.atk or 0) >= 6 then return fail() end
    R.hurt(b, m, cost, tmp)
    local n = 6 - (m.stages.atk or 0)
    m.stages.atk = 6
    tmp[#tmp + 1] = { t = "stat", mon = m, stat = "atk", n = n }
    msg(tmp, L.BELLY, { [0x0F] = m })
  elseif e == E.PSYCHUP then
    if not (d and d ~= m) then return fail() end
    for st, v in pairs(d.stages or {}) do m.stages[st] = v end
    msg(tmp, L.PSYCH, { [0x0F] = m, [0x10] = d })
  elseif e == E.WISP then
    if not (d and d ~= m and R.alive(d)) then return fail() end
    if hasType(d, M.TYPE.FIRE) then msg(tmp, L.NO_EFFECT, { [0x10] = d }); return end
    if d.status then msg(tmp, d.status == "brn" and L.ALREADY.brn or L.FAILED, { [0x10] = d }); return end
    d.status = "brn"
    tmp[#tmp + 1] = { t = "status", mon = d, status = "brn" }
    msg(tmp, L.BURNED, { [0x12] = d })
  elseif e == E.IMPRISON then
    local any = false
    for _, x in ipairs(b.sides[R.foe(m.side)].active) do
      if R.alive(x) then for _, sl in ipairs(x.moves or {}) do if slotIndex(m, sl.id) then any = true end end end
    end
    if s.imprison or not any then return fail() end
    s.imprison = true
    msg(tmp, L.SEAL, { [0x0F] = m })
  elseif e == E.SOFTBOILED then
    if m.hp >= m.max then msg(tmp, L.HP_FULL, { [0x10] = m }); return end
    R.heal(m, math.floor(m.max / 2), tmp)
    msg(tmp, 30070, { [0x10] = m })
  elseif e == E.REST then
    if m.hp >= m.max then msg(tmp, L.HP_FULL, { [0x10] = m }); return end
    m.status, m.sleep = "slp", 3 -- asleep for two turns, wakes on the third (the counter goes down before each move)
    tmp[#tmp + 1] = { t = "status", mon = m, status = "slp" }
    msg(tmp, L.REST, { [0x0F] = m })
    R.heal(m, m.max - m.hp, tmp)
  elseif e == E.SPLASH then
    msg(tmp, L.NOTHING)
  else
    return false
  end
  stat("e" .. e)
  return true
end

-- METRONOME: a random move, used at once ("X used <move>!" through the whole act chain)
local function metronome(b, a, ev, say, i)
  local m = a.mon
  local pool = {}
  for id = 1, M.MAX_MOVE do if b.data.moves[id] and not M.NO_METRONOME[id] and not slotIndex(m, id) then pool[#pool + 1] = id end end
  if #pool == 0 then insertAt(ev, i, { { t = "msg", id = L.FAILED, vars = {} } }); return end
  local id = pool[b.rand(#pool) + 1]
  local keep, keepSt, keepConf = m.moves[a.move], m.status, m.confused
  local inner = { mon = m, move = a.move, target = a.target, mv = b.data.moves[id], pri = a.pri, spd = a.spd }
  m.moves[a.move] = { id = id, pp = 1, max = 1 }
  if keepSt == "par" then m.status = nil end -- (already checked for this turn)
  m.confused = nil
  local tail = {}
  local ok, err = pcall(R.act, b, inner, tail, function(lid, vars) tail[#tail + 1] = { t = "msg", id = lid, vars = vars or {} } end)
  m.moves[a.move] = keep
  if keepSt == "par" and m.status == nil then m.status = keepSt end
  if m.confused == nil then m.confused = keepConf end
  if not ok then M.lastError = tostring(err) end
  insertAt(ev, i, tail)
  stat("metronome")
end

-- a SUBSTITUTE takes a foe move's hit
local function subHurt(oHurt, b, m, d, ev, later, ...)
  local c = M.cur
  local s = m and m.e3
  if M.ON and c and later and s and s.sub and c.m ~= m and d and d > 0 then
    s.sub = s.sub - d
    msg(ev, L.SUB_TOOK, { [0x10] = m })
    if s.sub <= 0 then s.sub = nil; msg(ev, L.SUB_FADE, { [0x10] = m }) end
    stat("subTook")
    return
  end
  return oHurt(b, m, d, ev, later, ...)
end

-- end of turn: the ghost CURSE, the side conditions' turns
local function endTurn(b, ev)
  for k = 1, 2 do
    for _, m in ipairs(b.sides[k].active) do
      if R.alive(m) and m.e3 and m.e3.cursed then
        msg(ev, L.CURSED, { [0x0F] = m })
        R.hurt(b, m, math.max(1, math.floor(m.max / 4)), ev)
      end
    end
  end
  local sc = b.e3
  for k = 1, 2 do
    local side = sc and sc[k]
    for _, key in ipairs({ "reflect", "lscreen", "mist", "safe" }) do
      local c = side and side[key]
      if c then
        c.n = c.n - 1
        if c.n <= 0 then
          side[key] = nil
          if key == "safe" then msg(ev, L.SAFE_END, { [0x20] = team(k) }) else msg(ev, L.WORE_OFF, { [0x20] = team(k), [0x0D] = { move = c.id } }) end
        end
      end
    end
  end
end

-- MIST / SAFEGUARD: a foe's stat drop / status / confusion on a protected side is undone (its line replaced)
local function guard(b, ev, n0, m)
  local sc = b.e3
  if not sc then return end
  local i = n0 + 1
  while i <= #ev do
    local x = ev[i]
    local d = x.mon
    local side = d and sc[d.side]
    if x.t == "stat" and d and d.side ~= m.side and (x.n or 0) < 0 and side and side.mist then
      d.stages[x.stat] = (d.stages[x.stat] or 0) - x.n
      ev[i] = { t = "msg", id = L.MIST_BLOCK, vars = { [0x1E] = d } }
      if ev[i + 1] and ev[i + 1].t == "msg" and ev[i + 1].id == L.STAT then table.remove(ev, i + 1) end
      stat("mist")
    elseif x.t == "status" and x.status and d and d.side ~= m.side and side and side.safe and d.status == x.status then
      d.status, d.sleep = nil, nil
      ev[i] = { t = "msg", id = L.SAFE_BLOCK, vars = { [0x10] = d } }
      local nx = ev[i + 1]
      if nx and nx.t == "msg" and ({ [30029] = true, [30034] = true, [30040] = true, [30044] = true, [30050] = true })[nx.id] then table.remove(ev, i + 1) end
      stat("safeguard")
    elseif x.t == "msg" and x.id == L.CONFUSED then
      local cd = x.vars and x.vars[0x12]
      local cs = cd and sc[cd.side]
      if cd and cd.side ~= m.side and cs and cs.safe and cd.confused then cd.confused = nil; ev[i] = { t = "msg", id = L.SAFE_BLOCK, vars = { [0x10] = cd } }; stat("safeguard") end
    end
    i = i + 1
  end
end

local function preAct(b, a, ev)
  local m = a.mon
  local s = e3(m)
  local mv = a.mv or {}
  local e = mv.effect or 0
  -- infatuation (after the sleep / freeze checks the rules run: skipped while asleep or frozen)
  if s.attract and m.status ~= "slp" and m.status ~= "frz" then
    local by = s.attract
    local on = false
    for _, x in ipairs(b.sides[by.side or 0] and b.sides[by.side].active or {}) do if x == by and R.alive(x) then on = true end end
    if not on then s.attract = nil
    else
      msg(ev, L.IN_LOVE, { [0x0F] = m, [0x1E] = by })
      if b.rand(2) == 0 then msg(ev, L.LOVE_STOP, { [0x0F] = m }); stat("loveStop"); return true end
    end
  end
  -- stand-ins: the rules then say "used", play the motion and fail (no accuracy roll)
  if (mv.power or 0) == 0 and (M.SUB_BLOCK[e] or e == E.TOXIC or e == E.POISON) then
    local d = targetOf(b, m, a, mv)
    if d and d ~= m and d.e3 and d.e3.sub then
      a.e3keep = a.mv; local c = copy(mv); c.effect, c.acc = M.SUBFAIL, 0; a.mv = c; return false
    end
    if d and d ~= m and (e == E.TOXIC or e == E.POISON) and (hasType(d, M.TYPE.POISON) or hasType(d, M.TYPE.STEEL)) then
      a.e3keep = a.mv; local c = copy(mv); c.effect, c.acc = M.IMMUNE, 0; a.mv = c; a.e3immune = d; return false
    end
  end
  if e == E.DREAMEATER then
    local d = targetOf(b, m, a, mv)
    if d and d.status ~= "slp" then
      a.e3keep = a.mv; local c = copy(mv); c.effect, c.acc, c.power = M.DREAMFAIL, 0, 0; a.mv = c; a.e3dream = d; return false
    end
  end
  return false
end

local function postAct(b, a, ev, say, n0)
  local m = a.mon
  local s = e3(m)
  local slot = m.moves and m.moves[a.move]
  local id = slot and slot.id
  local mv = a.mv or {}
  local e = mv.effect or 0
  local mi = moveSpan(ev, n0, m)
  local d = mi and ev[mi].targets and ev[mi].targets[1]
  -- the stand-ins' lines
  if e == M.SUBFAIL then local i = takeFail(ev, n0, e); if i then insertAt(ev, i, { { t = "msg", id = L.FAILED, vars = {} } }) end end
  if e == M.IMMUNE then local i = takeFail(ev, n0, e); if i then insertAt(ev, i, { { t = "msg", id = L.NO_EFFECT, vars = { [0x10] = a.e3immune } } }) end end
  if e == M.DREAMFAIL then local i = takeFail(ev, n0, e); if i then insertAt(ev, i, { { t = "msg", id = L.DREAM_NO, vars = { [0x10] = a.e3dream } } }) end end
  if e == E.METRONOME then
    local i = takeFail(ev, n0, e)
    if i then metronome(b, a, ev, say, i) end
  else
    local i = takeFail(ev, n0, e)
    if i then
      local tmp = {}
      local ok, r = pcall(resolve, b, a, e, id, d, tmp)
      if not ok then M.lastError = tostring(r); tmp = { { t = "msg", id = L.FAILED, vars = {} } } end
      if ok and r == false then tmp = { { t = "msg", id = L.FAILED, vars = {}, unported = e } } end -- still not ported
      insertAt(ev, i, tmp)
    end
  end
  -- the rules' own failures: the Gen 3 lines (HP full, already asleep / poisoned / paralyzed / burned)
  if mi then
    for i = mi + 1, #ev do
      local x = ev[i]
      if x.t == "msg" and x.id == L.USED then break end
      if x.t == "msg" and x.id == L.FAILED and not x.unported then
        if e == E.HEAL and m.hp >= m.max then ev[i] = { t = "msg", id = L.HP_FULL, vars = { [0x10] = m } }
        elseif M.STATUS_MOVE[e] and d and d.status and L.ALREADY[d.status] and d.status == M.STATUS_MOVE[e] then ev[i] = { t = "msg", id = L.ALREADY[d.status], vars = { [0x10] = d } } end
      end
    end
  end
  -- DREAM EATER: half the damage dealt comes back (the hp event the return stream starts on)
  if e == E.DREAMEATER then
    local total = 0
    for i = n0 + 1, #ev do local x = ev[i]; if x.t == "hp" and x.mon ~= m and x.to < x.from then total = total + (x.from - x.to) end end
    if total > 0 and R.alive(m) then R.heal(m, math.max(1, math.floor(total / 2)), ev); msg(ev, L.DREAM, { [0x10] = d }); stat("dream") end
  end
  guard(b, ev, n0, m)
  -- the type that last hit a target (CONVERSION 2), the user's last move (MIMIC / SKETCH / SPITE)
  if (mv.power or 0) > 0 then
    for i = n0 + 1, #ev do local x = ev[i]; if x.t == "hp" and x.mon ~= m and x.to < x.from then e3(x.mon).hitType = mv.type end end
  end
  if id and id ~= M.STRUGGLE then s.last = id end
  M.markFail(ev, n0, m)
end

-- the battle's end: the copied moves (MIMIC / SKETCH) go back
local function restoreCopies(b)
  for k = 1, 2 do
    for _, m in ipairs(b.sides[k].party or {}) do
      local c = m.e3 and m.e3.copied
      if c then for i, o in pairs(c) do local sl = m.moves[i]; if sl then sl.id, sl.pp, sl.max = o.id, math.min(o.pp, o.max or o.pp), o.max end end; m.e3.copied = nil end
    end
  end
end

-- a battler that left the field loses its volatile state
local function clearOff(b)
  for k = 1, 2 do
    local side = b.sides[k]
    local on = {}
    for _, x in ipairs(side.active) do on[x] = true end
    for _, x in ipairs(side.party) do
      if x.e3 and not on[x] then local c = x.e3.copied; x.e3 = c and { copied = c } or nil end
    end
  end
end

function M.install(rules)
  R = rules or require("src.colosseum.battle.BattleRules")
  pcall(function() require("src.colosseum.battle.Turns2").install(R) end)
  if R._effects3 then return end
  R._effects3 = true
  local oAct, oHurt, oHits, oDamage, oTurn, oCheckEnd = R.act, R.hurt, R.hits, R.damage, R.turn, R.checkEnd

  R.act = function(b, a, ev, say, ...)
    if not M.ON or not (a and a.mon) or a.kind == "switch" then return oAct(b, a, ev, say, ...) end
    local keepCur = M.cur
    M.cur = { m = a.mon, a = a }
    local n0 = #ev
    if preAct(b, a, ev) then M.cur = keepCur; return end
    local r = oAct(b, a, ev, say, ...)
    local ok, err = pcall(postAct, b, a, ev, say, n0)
    if not ok then M.lastError = tostring(err) end
    if a.e3keep then a.mv, a.e3keep = a.e3keep, nil end
    a.e3immune, a.e3dream = nil, nil
    M.cur = keepCur
    return r
  end

  R.hurt = function(b, m, d, ev, later, ...) return subHurt(oHurt, b, m, d, ev, later, ...) end

  R.hits = function(b, att, def, mv, ...)
    if not M.ON or not (att and def) then return oHits(b, att, def, mv, ...) end
    local ds = def.e3
    local keepEva
    if ds and ds.foresight and (def.stages.eva or 0) > 0 then keepEva = def.stages.eva; def.stages.eva = 0 end
    local r = oHits(b, att, def, mv, ...)
    if keepEva then def.stages.eva = keepEva end
    if r then return r end
    local lk = att.e3 and att.e3.lockOn
    local protected = def.t2 and def.t2.protected == b.turn
    if lk and lk.target == def and lk.turn >= b.turn and not protected then stat("lockOnHit"); return true end
    return r
  end

  R.damage = function(b, att, def, mv, o, ...)
    if not M.ON or not (att and def) then return oDamage(b, att, def, mv, o, ...) end
    -- FOCUS ENERGY: two crit stages more (1/16 -> 1/4; the second roll after the rules' failed one)
    if att.e3 and att.e3.focus and type(o) == "table" and o.crit == false and b.rand(5) == 0 then o.crit = true end
    -- FORESIGHT: NORMAL / FIGHTING hit a GHOST
    local keepTypes
    if def.e3 and def.e3.foresight and (mv.type == M.TYPE.NORMAL or mv.type == M.TYPE.FIGHTING) and hasType(def, M.TYPE.GHOST) then
      keepTypes = def.types
      local t1, t2 = def.types[1], def.types[2]
      if t1 == M.TYPE.GHOST then t1 = t2 end
      if t2 == M.TYPE.GHOST then t2 = t1 end
      if t1 == M.TYPE.GHOST then t1, t2 = M.TYPE.MYSTERY, M.TYPE.MYSTERY end
      def.types = { t1, t2 }
    end
    local d, eff, crit = oDamage(b, att, def, mv, o, ...)
    if keepTypes then def.types = keepTypes end
    -- REFLECT / LIGHT SCREEN on the defender's side (not on a critical hit)
    local side = b.e3 and b.e3[def.side]
    if side and att.side ~= def.side and d and d > 0 and not crit then
      local key = R.category(b, mv) == R.SPECIAL and "lscreen" or "reflect"
      if side[key] then
        local up = 0
        for _, x in ipairs(b.sides[def.side].active) do if R.alive(x) then up = up + 1 end end
        d = math.max(1, (b.double and up > 1) and math.floor(d * 2 / 3) or math.floor(d / 2))
        stat("screen")
      end
    end
    return d, eff, crit
  end

  R.turn = function(b, actions, ...)
    if not M.ON then return oTurn(b, actions, ...) end
    pcall(clearOff, b)
    local ev = oTurn(b, actions, ...)
    if not b.over then
      local n0 = #ev
      local ok, err = pcall(endTurn, b, ev)
      if not ok then M.lastError = tostring(err) end
      if #ev > n0 then R.checkEnd(b, ev) end
    end
    if b.over then pcall(restoreCopies, b) end
    return ev
  end

  R.checkEnd = function(b, ev, ...)
    local r = oCheckEnd(b, ev, ...)
    if M.ON and b.over then pcall(restoreCopies, b) end
    return r
  end

  -- IMPRISON: a foe's sealed move is refused (Turns2's refusal: the menu / AI skip it, the act says the line)
  local okT, T2 = pcall(require, "src.colosseum.battle.Turns2")
  if okT and T2 and T2.refusal and not T2._e3 then
    T2._e3 = true
    local oRef = T2.refusal
    T2.refusal = function(b, m, idx, ...)
      local why = oRef(b, m, idx, ...)
      if why or not M.ON then return why end
      local sl = m and m.moves and m.moves[idx]
      if not sl then return nil end
      for _, x in ipairs(b.sides[R.foe(m.side)].active) do
        if R.alive(x) and x.e3 and x.e3.imprison and slotIndex(x, sl.id) then stat("sealed"); return L.SEALED end
      end
      return nil
    end
  end
end

-- (pure) the final queue: the move motion e at queue[1] is followed (to the next "used" line / move / command) by a
-- failure line and no effect -> true
function M.queueFail(queue, e)
  if not (e and e.t == "motion" and (e.motion == "attack" or e.motion == "special") and queue) then return false end
  local failed = false
  for i = 2, #queue do
    local q = queue[i]
    if q.t == "command" or q.t == "end" then break end
    if q.t == "msg" and q.id == L.USED then break end
    if q.t == "motion" and (q.motion == "attack" or q.motion == "special") then break end
    if M.EFFECT_EVENTS[q.t] or (q.t == "motion" and q.motion == "damage") then return false end
    if q.t == "msg" and M.FAIL_LINES[q.id] then failed = true end
  end
  return failed
end

-- xdmoves5: MEAN LOOK / SPIDER WEB / BLOCK's trap read by the switch menu (Battle19's party page): a trapped POKeMON
-- "can't be switched out!" (Colosseum 30459 / XD 20424) while the one that trapped it is still up. Gen 3 rule: a GHOST
-- is trapped too (the Gen 4 exemption is not in these games). XDTRAP5=0 = before.
M.TRAP5 = os.getenv("XDTRAP5") ~= "0" -- xdmoves5
M.NO_SWITCH = 30459 -- xdmoves5
-- (pure) the battler that still traps m, or nil
function M.trappedBy(b, m) -- xdmoves5
  local t = m and m.e3 and m.e3.trapped
  if not (M.ON and M.TRAP5 and t and b and b.sides) then return nil end
  if not R.alive(t) then return nil end
  for _, x in ipairs((b.sides[t.side] or {}).active or {}) do if x == t then return t end end
  return nil
end
local function installTrap5() -- xdmoves5
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okB and type(B19) == "table" and B19.menuKey) or B19._trap5 then return end
  B19._trap5 = true
  local oMenu = B19.menuKey
  B19.menuKey = function(self, key, ...)
    local c = self and self.cmd
    local isA = key == "return" or key == "space" or key == "z" or key == "kpenter"
    if isA and c and c.stage == "party" and c.purpose == "switch" and c.mon and M.trappedBy(self.b, c.mon) then
      local s = self:line(M.NO_SWITCH, { [0x0D] = c.mon })
      c.note = (type(s) == "string" and s ~= "") and s:gsub("\n", " ") or (tostring(c.mon.name) .. " can't be switched out!")
      if self.log then self.log[#self.log] = nil end
      if self.stats and self.stats.lines then self.stats.lines = self.stats.lines - 1 end
      pcall(self.sound, self, self.WIN and self.WIN.CMD, "cancel")
      stat("trapNoSwitch")
      return true
    end
    return oMenu(self, key, ...)
  end
end

-- the app: a failed move's motion starts with no move (no sequence, no move shot)
function M.installApp(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  pcall(installTrap5) -- xdmoves5
  if BA._effects3 then return end
  BA._effects3 = true
  local oNext = BA.next
  BA.next = function(self, ...)
    local e = self.queue and self.queue[1]
    if M.ON and e and e.t == "motion" and not e.fail3done and (e.fail3 or M.queueFail(self.queue, e)) then
      e.fail3done = true
      self.fx1move, self.move33 = nil, nil
      stat("appNoAnim")
    end
    return oNext(self, ...)
  end
end

-- xdmoves5: Turns2's SPIKES line 30148 fills code 0x43 with Colosseum's "Your" / "The opposing" (Colosseum's 30148 =
-- "\1C team had SPIKES ..."); XD's own line (20143) is "\1C's team had SPIKES ..." -> "Your's team". In XD the code
-- names the side's trainer: the player's name / the foe trainer's name (RECONSTRUCTED from the "'s": the code 0x43
-- handler in start.dol is not read). A side with no name (a wild foe) keeps the old word. XDTEAM5=0 = before.
M.XDTEAM5 = os.getenv("XDTEAM5") ~= "0" -- xdmoves5
M.SPIKES_SET = 30148 -- xdmoves5
-- (pure) the vars for an XD line: 30148's 0x43 word -> the side's trainer name (sides = { [1] = name, [2] = name })
function M.xdTeamVars(id, vars, names) -- xdmoves5
  if not (M.XDTEAM5 and id == M.SPIKES_SET and type(vars) == "table" and type(names) == "table") then return vars end
  local w = vars[0x43]
  local side = (w == "Your") and 1 or (w == "The opposing") and 2 or nil
  local nm = side and names[side]
  if type(nm) ~= "string" or nm == "" then return vars end
  local v2 = {}
  for k, v in pairs(vars) do v2[k] = v end
  v2[0x43] = nm
  stat("xdTeam5")
  return v2
end

-- XD battles: the rules Colosseum's field installs (Turns2, Weather1's rules, FixCore1's TRANSFORM), then these
function M.installXd(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  local RR = require("src.colosseum.battle.BattleRules")
  pcall(function() require("src.colosseum.battle.Weather1").wrapRules(RR) end)
  pcall(function() require("src.colosseum.battle.FixCore1").installRules() end)
  pcall(function() local T2 = require("src.colosseum.battle.Turns2"); T2.install(RR); T2.installApp(BA) end)
  M.install(RR)
  M.installApp(BA)
  if not BA._xdTeam5 then -- xdmoves5: XD's SPIKES line names the side's trainer
    BA._xdTeam5 = true
    local oLine = BA.line
    BA.line = function(self, id, vars, ...)
      if self.xd and id == M.SPIKES_SET and self.b and self.b.sides then
        local s = self.b.sides
        vars = M.xdTeamVars(id, vars, { s[1] and s[1].name, s[2] and s[2].name })
      end
      return oLine(self, id, vars, ...)
    end
  end
end

return M
