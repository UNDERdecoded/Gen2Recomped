-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIX-CORE 2: THE MULTI-TURN AND STATEFUL MOVE EFFECTS (user report: BIDE does not work).
--
-- The port's rules (battle/BattleRules) resolved most of these as a plain hit or as "But it failed!"
-- (effect not ported). Colosseum (and XD on the same engine) runs Ruby / Sapphire's battle engine: the
-- move rows carry Gen 3's effect numbers and the fight text (fight.lua 30000..) is R / S's battle string
-- table in its own order - every line below is that table's (ids in the code). The effects follow Gen 3
-- (pokeruby / pokeemerald battle scripts and end-of-turn order); RECONSTRUCTED: Colosseum's own effect
-- script table was not located in start.dol (the scripts are referenced from code, not from one pointer
-- table), so each effect's script was not traced byte by byte - the timers (Bide 2, rampage 2-3, uproar 2-5,
-- disable 2-5, encore 3-6, taunt 2, wrap 3-6 incl. the first end of turn, yawn 2, perish 3, future sight /
-- doom desire 3, wish 2), the damage rules and the line order are Gen 3's.
--
-- Over BattleRules (wrapped: R.turn, R.act, R.hurt, R.hits, R.damage, R.choose; installed after Charge48 /
-- Weather1 / Hyper so its wrappers are outermost). State on the battler: m.t2 = { ... }; on the battle: b.t2.
-- Covered: Bide 26, Thrash / Outrage / Petal Dance 27, Rollout / Ice Ball 117 (+ Defense Curl 156), Fury
-- Cutter 119, the charge moves (Charge48 + Skull Bash's defense, the semi-invulnerable exceptions), Hyper Beam
-- 80, Uproar 159, Rage 81, Counter 89 / Mirror Coat 144, Focus Punch 170, Future Sight / Doom Desire 148,
-- Perish Song 114, Wish 179, Stockpile 160 / Spit Up 161 / Swallow 162, Encore 90, Disable 86, Taunt 175,
-- Torment 165, Leech Seed 84, the binding moves 42, Protect / Detect 111 + Endure 116, Destiny Bond 98,
-- Grudge 194, Yawn 187, Spikes 112. Weather: battle/Weather1 (from code, 5 turns).

local M = {}
M.ON = true
M.stats = {}
local function stat(k) M.stats[k] = (M.stats[k] or 0) + 1 end

M.E = { BIDE = 26, RAMPAGE = 27, TRAP = 42, LEECH = 84, RECHARGE = 80, RAGE = 81, DISABLE = 86, COUNTER = 89, ENCORE = 90,
  DBOND = 98, PROTECT = 111, SPIKES = 112, PERISH = 114, ENDURE = 116, ROLLOUT = 117, FURY = 119, MIRRORCOAT = 144,
  SKULLBASH = 145, FUTURE = 148, CURL = 156, UPROAR = 159, STOCKPILE = 160, SPITUP = 161, SWALLOW = 162, TORMENT = 165,
  FOCUSPUNCH = 170, TAUNT = 175, WISH = 179, YAWN = 187, GRUDGE = 194, SEMI = 155 }
local E = M.E

-- lines (fight text)
M.L = { STORING = 30121, UNLEASHED = 30122, FATIGUE = 30123, FAILED = 30279, RECHARGE = 30131, RAGE = 30132,
  DISABLED = 30133, DISABLE_END = 30134, ENCORE = 30135, ENCORE_END = 30136, DBOND = 30139, DBOND_TOOK = 30140,
  SPIKES_SET = 30148, SPIKES_HURT = 30149, PERISH_COUNT = 30151, PERISH_SONG = 30304, BRACED = 30152, ENDURED = 30153,
  FORESAW = 30161, FUTURE_HIT = 30162, DOOM = 30163, TORMENT = 30169, FOCUS = 30170, TAUNT = 30171, WISH = 30178,
  WISH_TRUE = 30179, YAWN = 30183, GRUDGE = 30187, GRUDGE_PP = 30188, LOST_FOCUS = 30200, USE_DISABLED = 30205,
  USE_TORMENT = 30206, USE_TAUNT = 30207, SEEDED = 30105, SEED_EVADE = 30106, SAPPED = 30107, TRAP_HURT = 30094,
  TRAP_FREE = 30095, PROTECT_SELF = 30101, PROTECTED = 30015, UPROAR_START = 30112, UPROAR_GOING = 30113,
  UPROAR_CALM = 30114, UPROAR_WAKE = 30111, UPROAR_NOSLEEP = 30115, STOCK = 30116, STOCK_MAX = 30117,
  SPIT_FAIL = 30296, SWALLOW_FAIL = 30297, HP_FULL = 30071, REGAINED = 30070, MISSED = 30014, USED = 30349,
  CONFUSED = 30062, FELL_ASLEEP = 30029, SHARPLY = 30246, ROSE = 30247, STAT = 30251 }
local L = M.L
-- the binding moves' start lines by move id (Bind, Wrap, Fire Spin, Clamp, Whirlpool, Sand Tomb)
M.TRAP_LINE = { [20] = 30089, [35] = 30092, [83] = 30090, [128] = 30093, [250] = 30090, [328] = 30091 }
M.DOOM_DESIRE = 353
-- moves that reach a semi-invulnerable target (Gen 3): Fly / Bounce <- Gust, Twister (x2), Thunder, Sky Uppercut;
-- Dig <- Earthquake, Magnitude (x2); Dive <- Surf, Whirlpool (x2)
M.SEMI_MOVES = { [19] = "air", [340] = "air", [91] = "under", [291] = "water" }
M.REACH = { air = { [16] = 2, [239] = 2, [87] = 1, [327] = 1 }, under = { [89] = 2, [222] = 2 }, water = { [57] = 2, [250] = 2 } }
M.NO_ENCORE = { [144] = true, [119] = true, [227] = true, [165] = true } -- Transform, Mirror Move, Encore, Struggle (move ids)

local R -- BattleRules
local function t2(m) m.t2 = m.t2 or {}; return m.t2 end
local function slotOf(m, a) return m.moves and m.moves[a.move] end
local function idOf(m, a) local s = slotOf(m, a); return s and s.id end
local function mvOf(b, id) return id and b.data.moves[id] end
local function foesOf(b, m) local out = {} for _, x in ipairs(b.sides[R.foe(m.side)].active) do if R.alive(x) then out[#out + 1] = x end end return out end
local function msg(ev, id, vars) ev[#ev + 1] = { t = "msg", id = id, vars = vars or {} } end
local function used(ev, m, id) msg(ev, L.USED, { [0x0F] = m, [0x28] = { move = id or 165 }, [0x0E] = "!" }) end
local function statUp(ev, m, stat, n)
  local cur = m.stages[stat] or 0
  local v = math.max(-6, math.min(6, cur + n))
  if v == cur then msg(ev, 30056, { [0x10] = m, [0x0D] = R.STAGE_NAME[stat] }); return end
  m.stages[stat] = v
  ev[#ev + 1] = { t = "stat", mon = m, stat = stat, n = n }
  msg(ev, L.STAT, { [0x10] = m, [0x0D] = R.STAGE_NAME[stat], [0x0E] = math.abs(n) >= 2 and { msg = L.SHARPLY } or "", [0x41] = { msg = L.ROSE } })
end
local function hitEvents(b, ev, m, d, dmg)
  ev[#ev + 1] = { t = "motion", mon = m, motion = "attack", targets = { d } }
  ev[#ev + 1] = { t = "motion", mon = d, motion = "damage", hit = true } -- xdaud4: a move's hit (XD's hit sound)
  local before = d.hp
  R.hurt(b, d, dmg, ev, true)
  if d.hp == 0 then R.fainted(d, ev) end
  return before - d.hp
end
-- the move slot index of a move id
local function slotIndex(m, id) for i, s in ipairs(m.moves or {}) do if s.id == id then return i end end return nil end

-- ---- the turn: locks, restrictions, the turn-start lines, the end of the turn ---------------------------
-- a locked battler's action this turn (Bide / rampage / Rollout / Uproar / Encore): move index + target, or nil
function M.forced(b, m)
  local s = m.t2
  if not s then return nil end
  for _, k in ipairs({ "bide", "rampage", "rollout", "uproar" }) do
    local l = s[k]
    if l and l.idx and m.moves[l.idx] then return l.idx, l.target end
  end
  if s.encore and s.encore.idx and m.moves[s.encore.idx] and m.moves[s.encore.idx].pp > 0 then return s.encore.idx, nil end
  return nil
end

-- may a battler pick this move now? (Disable / Taunt / Torment); returns the refusal line id or nil
function M.refusal(b, m, idx)
  local s = m.t2
  local slot = m.moves and m.moves[idx]
  if not (s and slot) then return nil end
  if s.disable and s.disable.id == slot.id then return L.USE_DISABLED end
  local mv = mvOf(b, slot.id)
  if s.taunt and mv and (mv.power or 0) == 0 then return L.USE_TAUNT end
  if s.torment and s.last == slot.id then return L.USE_TORMENT end
  return nil
end

local function endTurn(b, ev)
  local function say(id, vars) msg(ev, id, vars) end
  local all = {}
  for k = 1, 2 do for _, m in ipairs(b.sides[k].active) do if R.alive(m) then all[#all + 1] = m end end end
  -- Wish (field end of turn)
  for k = 1, 2 do
    local w = b.t2 and b.t2.wish and b.t2.wish[k]
    for slot, wi in pairs(w or {}) do
      wi.n = wi.n - 1
      if wi.n <= 0 then
        w[slot] = nil
        local m = b.sides[k].active[slot]
        if R.alive(m) then
          say(L.WISH_TRUE, { [0x0D] = wi.from })
          if m.hp >= m.max then say(L.HP_FULL, { [0x10] = m }) else R.heal(m, math.max(1, math.floor(wi.max / 2)), ev); say(L.REGAINED, { [0x10] = m }) end
          stat("wish")
        end
      end
    end
  end
  for _, m in ipairs(all) do
    local s = m.t2
    if s and R.alive(m) then
      -- Leech Seed: the seeder's slot gets the HP
      if s.seeded then
        local d = math.max(1, math.floor(m.max / 8))
        say(L.SAPPED, { [0x0F] = m })
        local before = m.hp
        R.hurt(b, m, d, ev)
        local to = b.sides[s.seeded.side].active[s.seeded.slot]
        if R.alive(to) then R.heal(to, before - m.hp, ev) end
        stat("leech")
      end
      -- the binding moves
      if s.trap and R.alive(m) then
        s.trap.n = s.trap.n - 1
        if s.trap.n > 0 and R.alive(s.trap.by) then
          say(L.TRAP_HURT, { [0x0F] = m, [0x0D] = { move = s.trap.id } })
          R.hurt(b, m, math.max(1, math.floor(m.max / 16)), ev)
        else
          say(L.TRAP_FREE, { [0x0F] = m, [0x0D] = { move = s.trap.id } }); s.trap = nil
        end
      end
      -- Uproar's end
      if s.uproar and s.uproar.n <= 0 then s.uproar = nil; say(L.UPROAR_CALM, { [0x0F] = m }) end
      -- Disable / Encore / Taunt timers
      if s.disable then s.disable.n = s.disable.n - 1; if s.disable.n <= 0 then s.disable = nil; say(L.DISABLE_END, { [0x0F] = m }) end end
      if s.encore then s.encore.n = s.encore.n - 1; if s.encore.n <= 0 then s.encore = nil; say(L.ENCORE_END, { [0x0F] = m }) end end
      if s.taunt then s.taunt.n = s.taunt.n - 1; if s.taunt.n <= 0 then s.taunt = nil end end
      -- Yawn
      if s.yawn then
        s.yawn = s.yawn - 1
        if s.yawn <= 0 then
          s.yawn = nil
          if not m.status and not M.uproarOn(b) then m.status = "slp"; m.sleep = 2 + b.rand(4); ev[#ev + 1] = { t = "status", mon = m, status = "slp" }; say(L.FELL_ASLEEP, { [0x12] = m }); stat("yawn") end
        end
      end
    end
  end
  -- Uproar wakes the sleepers
  if M.uproarOn(b) then
    for _, m in ipairs(all) do if R.alive(m) and m.status == "slp" then m.status, m.sleep = nil, nil; ev[#ev + 1] = { t = "status", mon = m }; say(L.UPROAR_WAKE, { [0x0F] = m }) end end
  end
  -- Perish Song
  for _, m in ipairs(all) do
    local s = m.t2
    if s and s.perish and R.alive(m) then
      say(L.PERISH_COUNT, { [0x0F] = m, [0x2F] = tostring(s.perish) })
      if s.perish <= 0 then s.perish = nil; R.hurt(b, m, m.hp, ev); stat("perished") else s.perish = s.perish - 1 end
    end
  end
  -- Future Sight / Doom Desire
  for k = 1, 2 do
    local fs = b.t2 and b.t2.future and b.t2.future[k]
    for slot, f in pairs(fs or {}) do
      f.n = f.n - 1
      if f.n <= 0 then
        fs[slot] = nil
        local d = b.sides[k].active[slot]
        if R.alive(d) then
          say(L.FUTURE_HIT, { [0x10] = d, [0x0D] = f.from })
          ev[#ev + 1] = { t = "motion", mon = d, motion = "damage" }
          R.hurt(b, d, f.dmg, ev)
          stat("futureHit")
        end
      end
    end
  end
end

function M.uproarOn(b)
  for k = 1, 2 do for _, m in ipairs(b.sides[k].active) do if R.alive(m) and m.t2 and m.t2.uproar then return true end end end
  return false
end

-- Spikes on a POKeMON that comes in (the switch events of a list, from index i0)
function M.spikesOn(b, ev, i0)
  local i = i0 or 1
  while i <= #ev do
    local e = ev[i]
    if e.t == "switch" and e.mon and R.alive(e.mon) and require("src.colosseum.battle.KoSpike80").deferred(b, e) then i = i + 1 -- r80: the player's KO pick: Spikes when it plays (battle/KoSpike80)
    elseif e.t == "switch" and e.mon and R.alive(e.mon) then
      local n = b.t2 and b.t2.spikes and b.t2.spikes[e.side or e.mon.side] or 0
      local m = e.mon
      local flying = m.types and (m.types[1] == 2 or m.types[2] == 2) -- type 2 = FLYING (Gen 3 order)
      if n > 0 and not flying and (R.abilityOf and R.abilityOf(m) or m.ability) ~= 26 then -- 26 = LEVITATE -- cpfix1: the species' ability too (BattleRules.abilityOf)
        local frac = ({ 8, 6, 4 })[math.min(3, n)]
        local extra = {}
        extra[#extra + 1] = { t = "msg", id = L.SPIKES_HURT, vars = { [0x1E] = m } }
        local from = m.hp
        m.hp = math.max(0, m.hp - math.max(1, math.floor(m.max / frac)))
        extra[#extra + 1] = { t = "hp", mon = m, from = from, to = m.hp }
        if m.hp == 0 then
          extra[#extra + 1] = { t = "motion", mon = m, motion = "faint" }
          extra[#extra + 1] = { t = "msg", id = 30465, vars = { [0x1E] = m } }
          extra[#extra + 1] = { t = "faint", mon = m }
        end
        -- after the switch's own line
        local at = i + 1
        if ev[at] and ev[at].t == "msg" then at = at + 1 end
        for k, x in ipairs(extra) do table.insert(ev, at + k - 1, x) end
        stat("spikes")
        i = at + #extra
      else
        i = i + 1
      end
    else
      i = i + 1
    end
  end
end

-- ---- the move itself ----------------------------------------------------------------------------
-- what happened to the targets in the action's events: hp lost per target
local function dealt(ev, n0, m)
  local out = {}
  for i = n0 + 1, #ev do local e = ev[i]; if e.t == "hp" and e.mon ~= m and e.to < e.from then out[e.mon] = (out[e.mon] or 0) + (e.from - e.to) end end
  return out
end
local function removeFail(ev, n0, e)
  for i = #ev, n0 + 1, -1 do if ev[i].t == "msg" and ev[i].unported == e then table.remove(ev, i); return i end end
  return nil
end

-- the action before the rules' act: true = handled here (the rules' act is skipped)
local function preAct(b, a, ev, say)
  local m = a.mon
  local s = t2(m)
  local slot = slotOf(m, a)
  local id = slot and slot.id
  local mv = a.mv or mvOf(b, id) or {}
  local e = mv.effect or 0
  s.dbond, s.grudge = nil, nil -- the user acts again: Destiny Bond / Grudge end
  if s.recharge then
    s.recharge = nil
    msg(ev, L.RECHARGE, { [0x0F] = m }); stat("recharge"); return true
  end
  -- a restricted move (the menu lets it through; the game's own menu refuses it - same line)
  local why = M.refusal(b, m, a.move)
  if why and not (s.bide or s.rampage or s.rollout or s.uproar) then
    msg(ev, why, { [0x11] = m, [0x0F] = m, [0x28] = { move = id }, [0x0D] = { move = id } }); stat("refused"); return true
  end
  -- Focus Punch: hit this turn by a damaging move -> lost focus
  if e == E.FOCUSPUNCH and s.hitTurn == b.turn then msg(ev, L.LOST_FOCUS, { [0x0F] = m }); stat("lostFocus"); return true end
  -- Bide: the storing turns and the release
  if s.bide and s.bide.idx == a.move then
    local bd = s.bide
    bd.n = bd.n - 1
    ev[#ev + 1] = { t = "motion", mon = m, motion = "special", targets = {} }
    if bd.n > 0 then msg(ev, L.STORING, { [0x0F] = m }); stat("bideStore"); return true end
    s.bide = nil
    msg(ev, L.UNLEASHED, { [0x0F] = m })
    local d = bd.by
    if not R.alive(d) then d = foesOf(b, m)[1] end
    if bd.dmg <= 0 or not d then msg(ev, L.FAILED); stat("bideFail"); return true end
    if R.effectiveness(b, mv.type or 0, d) == 0 then msg(ev, 30019, { [0x10] = d }); return true end
    hitEvents(b, ev, m, d, bd.dmg * 2)
    stat("bideRelease")
    return true
  end
  -- Bide's first turn (setbide): "used BIDE!" and the motion; the disc's row has a power (1), so the rules would hit
  if e == E.BIDE and not s.bide then
    used(ev, m, id); if slot then slot.pp = math.max(0, slot.pp - 1) end
    ev[#ev + 1] = { t = "motion", mon = m, motion = "special", targets = {} }
    s.bide = { idx = a.move, n = 2, dmg = 0, by = nil }
    stat("bideStart")
    return true
  end
  -- Counter / Mirror Coat: twice the last physical / special hit taken this turn
  if e == E.COUNTER or e == E.MIRRORCOAT then
    used(ev, m, id); if slot then slot.pp = math.max(0, slot.pp - 1) end
    local tk = s.taken
    local want = e == E.COUNTER and R.PHYSICAL or R.SPECIAL
    if not (tk and tk.turn == b.turn and tk.cat == want and tk.dmg > 0 and R.alive(tk.by) and tk.by.side ~= m.side) then msg(ev, L.FAILED); stat("counterFail"); return true end
    hitEvents(b, ev, m, tk.by, tk.dmg * 2); stat("counter"); return true
  end
  -- Spit Up: 100 x stockpile
  if e == E.SPITUP then
    if (s.stock or 0) <= 0 then used(ev, m, id); if slot then slot.pp = math.max(0, slot.pp - 1) end; msg(ev, L.SPIT_FAIL); stat("spitFail"); return true end
    local c = {}
    for k, v in pairs(mv) do c[k] = v end
    c.power = 100 * s.stock
    a.mv = c
    s.spit = true
    return false
  end
  -- Future Sight / Doom Desire: the damage now, the hit in 2 turns
  if e == E.FUTURE then
    used(ev, m, id); if slot then slot.pp = math.max(0, slot.pp - 1) end
    local d = R.targets(b, m, mv, a.target)[1]
    if not d then msg(ev, L.FAILED); return true end
    b.t2 = b.t2 or {}; b.t2.future = b.t2.future or { {}, {} }
    local fs = b.t2.future[d.side]
    if fs[d.slot or 1] then msg(ev, L.FAILED); stat("futureFail"); return true end
    ev[#ev + 1] = { t = "motion", mon = m, motion = "special", targets = { d } }
    local c = {}
    for k, v in pairs(mv) do c[k] = v end
    c.type = -1 -- typeless (no chart, no STAB)
    local dmg = R.damage(b, m, d, c, { roll = 100 })
    fs[d.slot or 1] = { n = 3, dmg = math.max(1, dmg), id = id, from = m }
    msg(ev, id == M.DOOM_DESIRE and L.DOOM or L.FORESAW, { [0x0F] = m, [0x28] = { move = id } })
    stat("future")
    return true
  end
  -- Rollout / Ice Ball and Fury Cutter: the power ramp
  if e == E.ROLLOUT then
    local r = s.rollout
    local k = r and r.k or 0
    local c = {}
    for kk, v in pairs(mv) do c[kk] = v end
    c.power = (mv.power or 30) * (2 ^ k) * (s.curl and 2 or 1)
    a.mv = c
    if not r then s.rollout = { idx = a.move, target = a.target, k = 0 } end
    return false
  end
  if e == E.FURY then
    local k = (s.fury and s.furyLast == b.turn - 1) and s.fury or 0
    local c = {}
    for kk, v in pairs(mv) do c[kk] = v end
    c.power = math.min(160, (mv.power or 10) * (2 ^ k))
    a.mv = c
    s.furyK = k
    return false
  end
  return false
end

-- the action after the rules' act
local function postAct(b, a, ev, say, n0)
  local m = a.mon
  local s = t2(m)
  local slot = slotOf(m, a)
  local id = slot and slot.id
  local mv = mvOf(b, id) or a.mv or {}
  local e = mv.effect or 0
  local hit = dealt(ev, n0, m)
  local anyHit = next(hit) ~= nil
  local targets
  for i = n0 + 1, #ev do local x = ev[i]; if x.t == "motion" and x.mon == m and x.targets then targets = x.targets; break end end
  targets = targets or {}
  local function at() return removeFail(ev, n0, e) end
  local function put(i, id2, vars) if i then table.insert(ev, i, { t = "msg", id = id2, vars = vars or {} }) else msg(ev, id2, vars) end end

  if e == E.RAMPAGE and anyHit then
    if not s.rampage then s.rampage = { idx = a.move, target = targets[1], n = 2 + b.rand(2) } end
    s.rampage.n = s.rampage.n - 1
    if s.rampage.n <= 0 then
      s.rampage = nil
      if not m.confused and R.alive(m) then m.confused = 2 + b.rand(4); msg(ev, L.FATIGUE, { [0x0F] = m }); stat("fatigue") end
    end
  elseif e == E.RAMPAGE then
    s.rampage = nil
  elseif e == E.ROLLOUT then
    local r = s.rollout
    if anyHit and r then r.k = r.k + 1; if r.k >= 5 then s.rollout = nil end
    else s.rollout = nil end
  elseif e == E.FURY then
    if anyHit then s.fury, s.furyLast = math.min(4, (s.furyK or 0) + 1), b.turn else s.fury = nil end
  elseif e == E.RECHARGE and anyHit then
    s.recharge = true
  elseif e == E.UPROAR and anyHit then
    if not s.uproar then
      s.uproar = { idx = a.move, target = targets[1], n = 2 + b.rand(4) }
      msg(ev, L.UPROAR_START, { [0x0F] = m })
    else msg(ev, L.UPROAR_GOING, { [0x0F] = m }) end
    s.uproar.n = s.uproar.n - 1
  elseif e == E.TRAP and anyHit then
    for d in pairs(hit) do
      if R.alive(d) then
        local ds = t2(d)
        if not ds.trap then ds.trap = { n = 3 + b.rand(4), id = id, by = m }; msg(ev, M.TRAP_LINE[id] or 30092, { [0x10] = d, [0x0F] = m }); stat("trap") end
      end
    end
  elseif e == E.SPITUP and s.spit then
    s.spit, s.stock = nil, 0
  elseif e == E.SKULLBASH and m.charge48 then
    statUp(ev, m, "def", 1)
  end

  -- status-type effects the rules left "not ported" (per target)
  local d = targets[1]
  local function fail(i) put(i, L.FAILED) end
  if e == E.PERISH then
    local i = at()
    if i then
      put(i, L.PERISH_SONG)
      for k = 1, 2 do for _, x in ipairs(b.sides[k].active) do if R.alive(x) and not t2(x).perish then x.t2.perish = 3 end end end
      stat("perish")
    end
  elseif e == E.WISH then
    local i = at()
    if i then
      b.t2 = b.t2 or {}; b.t2.wish = b.t2.wish or { {}, {} }
      local w = b.t2.wish[m.side]
      if w[m.slot or 1] then fail(i) else w[m.slot or 1] = { n = 2, max = m.max, from = m }; put(i, L.WISH, { [0x0F] = m }); stat("wishMade") end
    end
  elseif e == E.STOCKPILE then
    local i = at()
    if i then
      if (s.stock or 0) >= 3 then put(i, L.STOCK_MAX, { [0x0F] = m }) else s.stock = (s.stock or 0) + 1; put(i, L.STOCK, { [0x0F] = m, [0x2F] = tostring(s.stock) }); stat("stock") end
    end
  elseif e == E.SWALLOW then
    local i = at()
    if i then
      local n = s.stock or 0
      if n <= 0 then put(i, L.SWALLOW_FAIL)
      elseif m.hp >= m.max then put(i, L.HP_FULL, { [0x10] = m }); s.stock = 0
      else
        local heal = ({ math.floor(m.max / 4), math.floor(m.max / 2), m.max })[math.min(3, n)]
        local tmp = {}
        R.heal(m, math.max(1, heal), tmp)
        for k, x in ipairs(tmp) do table.insert(ev, i + k - 1, x) end
        put(i + #tmp, L.REGAINED, { [0x10] = m })
        s.stock = 0; stat("swallow")
      end
    end
  elseif e == E.CURL then
    local i = at()
    if i then
      local tmp = {}
      statUp(tmp, m, "def", 1)
      for k, x in ipairs(tmp) do table.insert(ev, i + k - 1, x) end
      s.curl = true
    end
  elseif e == E.PROTECT or e == E.ENDURE then
    local i = at()
    if i then
      local n = s.protectN or 0
      local last = M.actedAll(b, m)
      local ok = not last and b.rand(0x10000) <= math.floor(0xFFFF / (2 ^ math.min(3, n)))
      if ok then
        s.protectN = n + 1
        if e == E.PROTECT then s.protected = b.turn; put(i, L.PROTECT_SELF, { [0x0F] = m }) else s.endure = b.turn; put(i, L.BRACED, { [0x0F] = m }) end
        stat("protect")
      else s.protectN = 0; fail(i); stat("protectFail") end
    end
  elseif e == E.DBOND then
    local i = at()
    if i then s.dbond = true; put(i, L.DBOND, { [0x0F] = m }) end
  elseif e == E.GRUDGE then
    local i = at()
    if i then s.grudge = true; put(i, L.GRUDGE, { [0x0F] = m }) end
  elseif e == E.SPIKES then
    local i = at()
    if i then
      b.t2 = b.t2 or {}; b.t2.spikes = b.t2.spikes or { 0, 0 }
      local side = R.foe(m.side)
      if b.t2.spikes[side] >= 3 then fail(i) else b.t2.spikes[side] = b.t2.spikes[side] + 1; put(i, L.SPIKES_SET, { [0x43] = side == 1 and "Your" or "The opposing" }); stat("spikesSet") end
    end
  elseif d and d ~= m and R.alive(d) then
    local ds = t2(d)
    if e == E.LEECH then
      local i = at()
      if i then
        local grass = d.types and (d.types[1] == 12 or d.types[2] == 12) -- type 12 = GRASS
        if grass then put(i, L.SEED_EVADE, { [0x10] = d }) elseif ds.seeded then fail(i)
        else ds.seeded = { side = m.side, slot = m.slot or 1 }; put(i, L.SEEDED, { [0x10] = d }); stat("seeded") end
      end
    elseif e == E.DISABLE then
      local i = at()
      if i then
        local li = ds.last and slotIndex(d, ds.last)
        if ds.disable or not li or d.moves[li].pp <= 0 then fail(i)
        else ds.disable = { id = ds.last, n = 2 + b.rand(4) }; put(i, L.DISABLED, { [0x10] = d, [0x0D] = { move = ds.last } }); stat("disable") end
      end
    elseif e == E.ENCORE then
      local i = at()
      if i then
        local li = ds.last and slotIndex(d, ds.last)
        if ds.encore or not li or M.NO_ENCORE[ds.last] or d.moves[li].pp <= 0 then fail(i)
        else ds.encore = { idx = li, n = 3 + b.rand(4) }; put(i, L.ENCORE, { [0x10] = d }); stat("encore") end
      end
    elseif e == E.TAUNT then
      local i = at()
      if i then if ds.taunt then fail(i) else ds.taunt = { n = 2 }; put(i, L.TAUNT, { [0x10] = d }); stat("taunt") end end
    elseif e == E.TORMENT then
      local i = at()
      if i then if ds.torment then fail(i) else ds.torment = true; put(i, L.TORMENT, { [0x10] = d }); stat("torment") end end
    elseif e == E.YAWN then
      local i = at()
      if i then if ds.yawn or d.status or M.uproarOn(b) then fail(i) else ds.yawn = 2; put(i, L.YAWN, { [0x0F] = m, [0x10] = d }); stat("yawn") end end
    end
  end

  -- sleep in an uproar: undone
  if M.uproarOn(b) then
    for i = n0 + 1, #ev do
      local x = ev[i]
      if x.t == "status" and x.status == "slp" and x.mon and x.mon.status == "slp" then
        x.mon.status, x.mon.sleep = nil, nil
        ev[i] = { t = "msg", id = L.UPROAR_NOSLEEP, vars = { [0x10] = x.mon } }
        if ev[i + 1] and ev[i + 1].t == "msg" and ev[i + 1].id == L.FELL_ASLEEP then table.remove(ev, i + 1) end
      end
    end
  end
  -- Destiny Bond / Grudge: a target fainted by this move
  for tgt in pairs(hit) do
    local ts = tgt.t2
    if ts and tgt.hp == 0 and R.alive(m) then
      if ts.dbond then
        ts.dbond = nil
        msg(ev, L.DBOND_TOOK, { [0x10] = tgt, [0x0F] = m })
        R.hurt(b, m, m.hp, ev)
        stat("dbond")
      end
      if ts.grudge and slot then
        ts.grudge = nil
        slot.pp = 0
        msg(ev, L.GRUDGE_PP, { [0x0F] = m, [0x0D] = { move = id } })
        stat("grudge")
      end
    end
  end
  -- Rage: the user keeps raging until it uses another move
  s.rage = (e == E.RAGE) or nil
  if not (e == E.PROTECT or e == E.ENDURE) then s.protectN = 0 end
  if id and id ~= 165 then s.last = id end
end

-- has every other active battler already acted this turn? (Protect fails when it moves last)
function M.actedAll(b, m)
  local n, acted = 0, 0
  for k = 1, 2 do
    for _, x in ipairs(b.sides[k].active) do
      if x ~= m and R.alive(x) then n = n + 1; if x.t2 and x.t2.actedTurn == b.turn then acted = acted + 1 end end
    end
  end
  return n > 0 and acted >= n
end

-- ---- the player's command: a locked / recharging battler gets no menu (the game skips its command) --------
function M.installApp(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._turns2 then return end
  BA._turns2 = true
  local oNext = BA.nextChooser
  function BA:nextChooser(...)
    local r = oNext(self, ...)
    local c = self.cmd
    local m = c and c.mon
    if M.ON and m and self.phase == "command" and self.b then
      local idx = M.forced(self.b, m) or (m.charge48 and m.charge48.move)
      local s = m.t2
      if idx or (s and s.recharge) then
        self.choices[#self.choices + 1] = { mon = m, move = idx or 1, target = nil }
        stat("menuSkipped")
        return self:nextChooser()
      end
    end
    return r
  end
end

-- ---- install -----------------------------------------------------------------------------------
function M.install(rules)
  R = rules or require("src.colosseum.battle.BattleRules")
  if R._turns2 then return end
  R._turns2 = true
  pcall(function() require("src.colosseum.battle.Charge48").install(R) end)
  local oTurn, oAct, oHurt, oHits, oDamage, oChoose, oCheckEnd = R.turn, R.act, R.hurt, R.hits, R.damage, R.choose, R.checkEnd

  R.choose = function(b, m, ...)
    if not M.ON then return oChoose(b, m, ...) end
    local idx, tgt = M.forced(b, m)
    if idx then return { move = idx, target = tgt } end
    -- the AI does not pick a move it cannot use (the game's menu would not offer it)
    local hidden = {}
    for i, sl in ipairs(m.moves or {}) do if M.refusal(b, m, i) and sl.pp > 0 then hidden[i] = sl.pp; sl.pp = 0 end end
    local c = oChoose(b, m, ...)
    for i, pp in pairs(hidden) do m.moves[i].pp = pp end
    return c
  end

  R.turn = function(b, actions, ...)
    if not M.ON then return oTurn(b, actions, ...) end
    b.t2 = b.t2 or {}
    local focus = {}
    for _, a in ipairs(actions or {}) do
      local m = a.mon
      if m and R.alive(m) and (a.kind == nil or a.move ~= nil) and a.kind ~= "switch" then
        local idx, tgt = M.forced(b, m)
        if idx then a.move = idx; if tgt then a.target = tgt end; a.t2forced = true end
        local s = m.moves and m.moves[a.move]
        local mv = s and b.data.moves[s.id]
        if mv and mv.effect == E.FOCUSPUNCH then focus[#focus + 1] = m end
      end
    end
    local ev = oTurn(b, actions, ...)
    -- the turn-start lines (Focus Punch tightens before anyone moves)
    for k, m in ipairs(focus) do table.insert(ev, k, { t = "msg", id = L.FOCUS, vars = { [0x0F] = m } }) end
    if not b.over then
      local n0 = #ev
      endTurn(b, ev)
      if #ev > n0 then local n1 = #ev; oCheckEnd(b, ev); M.spikesOn(b, ev, n1 + 1); pcall(require("src.colosseum.battle.KoSpike80").again, b, ev, oCheckEnd, M.spikesOn) end -- r80: n1 (Spikes only on this checkEnd's switches) + a Spikes KO is replaced
    end
    return ev
  end

  R.checkEnd = function(b, ev, ...)
    local n0 = #ev
    local r = oCheckEnd(b, ev, ...)
    if M.ON then pcall(M.spikesOn, b, ev, n0 + 1) end
    if M.ON then pcall(require("src.colosseum.battle.KoSpike80").again, b, ev, oCheckEnd, M.spikesOn) end -- r80: a Spikes KO on entry is replaced (or its side loses)
    return r
  end

  R.act = function(b, a, ev, say, ...)
    if not M.ON or not (a and a.mon) or a.kind == "switch" then return oAct(b, a, ev, say, ...) end
    local m = a.mon
    local s = t2(m)
    s.actedTurn = b.turn
    M.cur = { m = m, a = a, b = b, protected = {} }
    local n0 = #ev
    if preAct(b, a, ev, say) then M.cur = nil; return end
    -- a locked turn: no PP again
    local slot = slotOf(m, a)
    local refund = a.t2forced and slot and not (s.encore and s.encore.idx == a.move and not (s.rampage or s.rollout or s.uproar))
    local r = oAct(b, a, ev, say, ...)
    if refund and slot then slot.pp = math.min(slot.max or slot.pp + 1, slot.pp + 1) end
    -- a protected target: the miss line becomes "protected itself"
    if #M.cur.protected > 0 then
      local k = 1
      for i = n0 + 1, #ev do
        local x = ev[i]
        if x.t == "msg" and x.id == L.MISSED and M.cur.protected[k] then ev[i] = { t = "msg", id = L.PROTECTED, vars = { [0x10] = M.cur.protected[k] } }; k = k + 1 end
      end
    end
    M.cur = nil
    postAct(b, a, ev, say, n0)
    return r
  end

  R.hits = function(b, att, def, mv, ...)
    if not M.ON then return oHits(b, att, def, mv, ...) end
    local ds = def and def.t2
    if ds and ds.protected == b.turn and att ~= def and def.side ~= att.side then
      if M.cur then M.cur.protected[#M.cur.protected + 1] = def end
      stat("blocked")
      return false
    end
    -- a semi-invulnerable target: the moves that still reach it
    if def and def.semi48 and def.charge48 then
      local cid = def.moves[def.charge48.move] and def.moves[def.charge48.move].id
      local kind = M.SEMI_MOVES[cid or -1]
      local aid
      for id, row in pairs(kind and b.data.moves or {}) do if row == mv then aid = id; break end end
      if kind and aid and M.REACH[kind][aid] then
        local keep = def.semi48; def.semi48 = nil
        local r = oHits(b, att, def, mv, ...)
        def.semi48 = keep
        return r
      end
    end
    return oHits(b, att, def, mv, ...)
  end

  R.damage = function(b, att, def, mv, o, ...)
    local d, eff, crit = oDamage(b, att, def, mv, o, ...)
    if M.ON and def and def.semi48 and def.charge48 and d and d > 0 then
      local cid = def.moves[def.charge48.move] and def.moves[def.charge48.move].id
      local kind = M.SEMI_MOVES[cid or -1]
      if kind then for id, row in pairs(b.data.moves) do if row == mv and M.REACH[kind][id] == 2 then d = d * 2; break end end end
    end
    return d, eff, crit
  end

  R.hurt = function(b, m, d, ev, later, ...)
    local c = M.ON and M.cur
    if c and c.m ~= m and m and d and d > 0 then
      local s = t2(m)
      -- Endure: 1 HP left
      if s.endure == b.turn and d >= m.hp then d = m.hp - 1; ev[#ev + 1] = { t = "msg", id = L.ENDURED, vars = { [0x10] = m } } end
      local before = m.hp
      local r = oHurt(b, m, d, ev, later, ...)
      local lost = before - m.hp
      if lost > 0 then
        local mvv = c.a.mv or {}
        s.taken = { turn = b.turn, dmg = lost, by = c.m, cat = R.category(b, mvv) }
        s.hitTurn = b.turn
        if s.bide then s.bide.dmg = s.bide.dmg + lost; s.bide.by = c.m end
        if s.rage and R.alive(m) then
          local tmp = {}
          if (m.stages.atk or 0) < 6 then m.stages.atk = (m.stages.atk or 0) + 1; ev[#ev + 1] = { t = "stat", mon = m, stat = "atk", n = 1 } end
          ev[#ev + 1] = { t = "msg", id = L.RAGE, vars = { [0x10] = m } }
          stat("rage")
        end
      end
      return r
    end
    return oHurt(b, m, d, ev, later, ...)
  end
end

return M
