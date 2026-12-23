-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE WEATHER (weather round 1): SUNNY DAY / RAIN DANCE / SANDSTORM / HAIL and every rule that reads the
-- weather, for every battle (vanilla's too: the four moves did nothing but "But it failed!" before), plus a
-- FIELD weather a battle can start with (COLOSSEUM+'s sandstorms, plus/weather; nothing sets it in vanilla).
--
-- FROM CODE (start.dol; the battle script engine is Ruby / Sapphire's, the command numbers match):
--   * the weather is a FIELD CONDITION of the condition table 0x8035BBA8 (0x14-byte rows, byte 0 = group 7 =
--     the weathers, byte 4 = turns): 0x52 hail, 0x53 sun, 0x54 rain, 0x55 sand (5 turns, the moves) and the
--     PERMANENT 0x4F sun, 0x50 rain, 0x51 sand (turns 0, the abilities). The current weather kind
--     (0x801F453C): 0 none, 1 sun, 2 rain, 3 sand, 4 hail; asked "with the abilities" it is 0 while a battler
--     has CLOUD NINE (13) or AIR LOCK (77) (0x801F37B0).
--   * the moves (commands 0x7D setrain 0x8021CC5C, 0x95 setsandstorm 0x8021AB18, 0xBB setsunny 0x80217524,
--     0xC8 sethail 0x80216780): the condition added if it can be (0x801F2988 -> 0x8011B444), else the move
--     fails (result flag 0x40); the line from the table (0 rain, 2 failed, 3 sand, 4 sun, 5 hail).
--   * THE WEATHER TABLE 0x80363B88 (0x18-byte rows by kind): +0x00 Solar Beam at full power (none / sun),
--     +0x08 the line a battle that STARTS in the weather shows (rain 30378 "It is raining.", sand 30379 "A
--     sandstorm is raging."; read by the battle-start step 0x8020AF30, in the start-phase list 0x80375C04),
--     +0x0C started, +0x10 continues, +0x14 ended (30282-30295).
--   * the end of a turn (0x802317E4): rain, sand, sun, hail in that order: a permanent one goes on; a 5-turn
--     one counts (0x801F288C / 0x801F2838) and ends on its 5th end of turn (0x801F2A30). Each goes on with the
--     weather animation 0x1E (battle anim dispatcher 0x80221104: kind-4 sequences 0x80 rain / 0x7F sun / 0x7E
--     sand / 0x7D hail = wzx_amagoi_all / wzx_hare_all / wzx_sunaarashi_all / wzx_arare_all, table 0x803727C8)
--     then its line; an end plays 0x1F (0x9D wzx_noeffect_all) then the line (scripts 0x80378968 / 0x80378A4D
--     / 0x80378A5F / 0x80378A7C / 0x80378A8E).
--   * weatherdamage (command 0x96, 0x8021A984): SAND hurts a battler that is not ROCK / STEEL / GROUND, has no
--     SAND VEIL (8) and is not underground / underwater (statuses 0x20 / 0x21: DIG, DIVE); HAIL one that is not
--     ICE and not underground / underwater; 1/16 of its max HP (0x80203B5C); the line 30102 / 30103.
--   * damage (0x80232110, at 0x80232C30): RAIN: FIRE / 2, WATER x 15 / 10; SOLAR BEAM (move 0x4C) / 2 unless
--     the table's +0x00 (no weather or sun); SUN: FIRE x 15 / 10, WATER / 2 - on the base damage before the + 2.
--   * accuracy (0x802284B0 at 0x80228AA0): THUNDER (effect 0x98) in sun has 50 accuracy; SAND VEIL in sand
--     x 80 / 100; THUNDER in rain always hits (0x80228DAC at 0x802293B4).
--   * speed (0x802043D4 at 0x80204680): SWIFT SWIM (33) in rain, CHLOROPHYLL (34) in sun double the speed.
--   * WEATHER BALL (command 0xE9, 0x80214864): rain WATER, sand ROCK, sun FIRE, hail ICE, the damage x 2
--     (field 0x2C = 2); no weather: NORMAL.
--   * MORNING SUN / SYNTHESIS / MOONLIGHT (command 0xC0, 0x802170B4): full HP fails; none 1/2, sun 20/30,
--     other weather 1/4 of the max HP.
--   * SOLAR BEAM does not charge while the weather is sun (0x802274F0 at 0x802277CC, no ability check).
--   * switch-in abilities (0x8022E410): DRIZZLE (2) / SAND STREAM (45) / DROUGHT (70) add the permanent rain /
--     sand / sun (lines 30209 / 30230 / 30231); RAIN DISH (44) heals 1/16 at the end of a rain turn
--     (0x8022DF08), line 30229.
-- RECONSTRUCTED: the animation of a FIELD weather at the start (the start step runs the phase's own script -
-- the "goes on" animation is shown), the order of the weather's hurt lines (the turn's speed order),
-- FORECAST (Castform's change) and the AI's weather conditions are not ported; abilities are the member's,
-- else the species' by the personality's low bit (battle/fx/Boom8's rule).

local M = {}
M.OFF = false
M.KIND = { none = 0, sun = 1, rain = 2, sand = 3, hail = 4 }
M.NAME = { [1] = "sun", [2] = "rain", [3] = "sand", [4] = "hail" }
M.MOVE_EFFECT = { [137] = 1, [136] = 2, [115] = 3, [164] = 4 } -- Sunny Day, Rain Dance, Sandstorm, Hail
M.TURNS = 5
M.TEXT = {
  [1] = { start = 30290, cont = 30291, stop = 30292 },
  [2] = { field = 30378, start = 30282, cont = 30284, stop = 30286 },
  [3] = { field = 30379, start = 30287, cont = 30288, stop = 30289 },
  [4] = { start = 30293, cont = 30294, stop = 30295 },
}
M.FAILED = 30279
M.HURT = { [3] = 30102, [4] = 30103 }
M.HP_FULL, M.REGAINED = 30071, 30070
M.ABILITY = { CLOUD_NINE = 13, AIR_LOCK = 77, SAND_VEIL = 8, SWIFT_SWIM = 33, CHLOROPHYLL = 34, RAIN_DISH = 44,
  DRIZZLE = 2, SAND_STREAM = 45, DROUGHT = 70 }
M.ABILITY_KIND = { [2] = 2, [45] = 3, [70] = 1 }
M.ABILITY_TEXT = { [2] = 30209, [45] = 30230, [70] = 30231 }
M.RAIN_DISH_TEXT = 30229
M.TYPE = { NORMAL = 0, GROUND = 4, ROCK = 5, STEEL = 8, FIRE = 10, WATER = 11, ICE = 15 }
M.BALL_TYPE = { [0] = 0, [1] = 10, [2] = 11, [3] = 5, [4] = 15 }
M.EFFECT = { SOLAR = 151, THUNDER = 152, BALL = 203, MORNING = 132, SYNTH = 133, MOON = 134, SEMI = 155 }
M.UNDER = { [91] = true, [291] = true } -- DIG, DIVE (statuses 0x20 / 0x21)
-- the weather sequences (kind-4 rows of 0x803727C8: wzx archive ids) and their names in the fx cache
M.SEQ = { [1] = "wzx_hare_all", [2] = "wzx_amagoi_all", [3] = "wzx_sunaarashi_all", [4] = "wzx_arare_all", stop = "wzx_noeffect_all" }
M.SEQ_ID = { [1] = 1601, [2] = 1602, [3] = 1600, [4] = 1599, stop = 1638 }
M.stats = { set = 0, failed = 0, ended = 0, hurt = 0, field = 0, ability = 0, boosted = 0, balls = 0, recover = 0, fx = 0, solarNoCharge = 0 }

-- a field weather for battles started now (plus/weather sets it; nil = none, the vanilla default)
M.fieldProvider = nil
M.summary = nil -- colosseum_summary.lua (species abilities), from the battle's data at its start

-- ---- the weather ----------------------------------------------------------------------------------------------
local function actives(b)
  local out = {}
  for k = 1, 2 do for _, m in ipairs(b.sides[k] and b.sides[k].active or {}) do if m and m.hp > 0 then out[#out + 1] = m end end end
  return out
end
M.actives = actives

function M.abilityOf(m)
  if not m then return nil end
  if type(m.ability) == "number" then return m.ability end
  if m.src and type(m.src.ability) == "number" then return m.src.ability end
  local mem = m.src and m.src.member
  if mem and type(mem.ability) == "number" then return mem.ability end
  local S = M.summary
  if not S then local okB, B8 = pcall(require, "src.colosseum.battle.fx.Boom8"); S = okB and B8.summary or nil end
  local sp = S and S.species and m.species and S.species[m.species]
  local a = sp and sp.a
  if not a then return nil end
  local pid = (mem and mem.pid) or (m.src and m.src.pid)
  if type(pid) == "number" and pid % 2 == 1 and (a[2] or 0) ~= 0 then return a[2] end
  return a[1]
end

function M.abilityName(id)
  local S = M.summary
  local okB, B8 = pcall(require, "src.colosseum.battle.fx.Boom8")
  if not S and okB then S = B8.summary end
  local key = S and S.abilities and S.abilities[id]
  local common = M.common or (okB and B8.common)
  local s = key and common and common[key]
  if type(s) == "string" then return (s:gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
  return ({ [2] = "DRIZZLE", [45] = "SAND STREAM", [70] = "DROUGHT", [44] = "RAIN DISH" })[id] or "?"
end

-- 0x801F453C: the weather kind; withAbilities: 0 while CLOUD NINE / AIR LOCK is on the field
function M.kind(b, withAbilities)
  local w = b and b.weather
  if M.OFF or not (w and w.kind and w.kind ~= 0) then return 0 end
  if withAbilities then
    for _, m in ipairs(actives(b)) do
      local a = M.abilityOf(m)
      if a == M.ABILITY.CLOUD_NINE or a == M.ABILITY.AIR_LOCK then return 0 end
    end
  end
  return w.kind
end

function M.set(b, kind, permanent, why)
  b.weather = { kind = kind, turns = 0, permanent = permanent and true or false, why = why }
  return b.weather
end

local function hasType(m, t) return m.types and (m.types[1] == t or m.types[2] == t) end

local function underground(m)
  if not m.semi48 then return false end
  local c = m.charge48
  local slot = c and m.moves and m.moves[c.move]
  return slot ~= nil and M.UNDER[slot.id] == true
end

-- command 0x96: the weather's damage to one battler (0 = none)
function M.damageTo(b, m)
  if not (m and m.hp > 0) then return 0 end
  local k = M.kind(b, true)
  if k == 3 then
    if hasType(m, M.TYPE.ROCK) or hasType(m, M.TYPE.STEEL) or hasType(m, M.TYPE.GROUND) then return 0 end
    if M.abilityOf(m) == M.ABILITY.SAND_VEIL or underground(m) then return 0 end
  elseif k == 4 then
    if hasType(m, M.TYPE.ICE) or underground(m) then return 0 end
  else
    return 0
  end
  return math.max(1, math.floor(m.max / 16))
end

-- the "weather" event (the presentation plays the kind-4 sequence; the rules only order it)
local function fxEvent(ev, kind, what)
  ev[#ev + 1] = { t = "weather", kind = kind, what = what }
end

-- the end of a turn (BattleRules.turn's "-- weather" line: before poison / burn, as 0x802317E4 runs first)
function M.endTurn(R, b, ev, say)
  if M.OFF then return end
  -- a side out of POKeMON: the battle is decided, no end-of-turn effects (Gen 3's BattleTurnPassed)
  if b.over or not (R.usable(b.sides[1]) and R.usable(b.sides[2])) then return end
  local w = b.weather
  if w and w.kind and w.kind ~= 0 then
    local k = w.kind
    local T = M.TEXT[k]
    if not w.permanent then w.turns = (w.turns or 0) + 1 end
    if not w.permanent and w.turns >= M.TURNS then
      b.weather = nil
      fxEvent(ev, k, "stop")
      say(T.stop)
      M.stats.ended = M.stats.ended + 1
    else
      fxEvent(ev, k, "cont")
      say(T.cont)
      if k == 3 or k == 4 then
        local list = actives(b)
        table.sort(list, function(x, y) return R.speed(x) > R.speed(y) end)
        for _, m in ipairs(list) do
          local d = M.damageTo(b, m)
          if d > 0 and not b.over then
            say(M.HURT[k], { [0x0F] = m })
            R.hurt(b, m, d, ev)
            M.stats.hurt = M.stats.hurt + 1
          end
        end
      end
    end
  end
  -- RAIN DISH (0x8022DF08): 1/16 at the end of a rain turn
  if M.kind(b, true) == 2 then
    for _, m in ipairs(actives(b)) do
      if M.abilityOf(m) == M.ABILITY.RAIN_DISH and m.hp < m.max then
        say(M.RAIN_DISH_TEXT, { [0x0F] = m, [0x1A] = { name = M.abilityName(M.ABILITY.RAIN_DISH) } })
        R.heal(m, math.max(1, math.floor(m.max / 16)), ev)
      end
    end
  end
end

-- the damage hook (BattleRules.damage's "-- weather" line): the base damage before the + 2
function M.base(b, att, def, mv, d)
  if M.OFF or not mv then return d end
  local k = M.kind(b, true)
  local t = mv.type
  if k == 2 then
    if t == M.TYPE.FIRE then d = math.floor(d / 2) elseif t == M.TYPE.WATER then d = math.floor(d * 15 / 10) end
  end
  if (k == 2 or k == 3 or k == 4) and (mv.effect == M.EFFECT.SOLAR or mv._solar) then d = math.floor(d / 2) end
  if k == 1 then
    if t == M.TYPE.FIRE then d = math.floor(d * 15 / 10) elseif t == M.TYPE.WATER then d = math.floor(d / 2) end
  end
  if mv._ball then d = d * 2 + 2; M.stats.balls = M.stats.balls + 1 end -- (d + 2) x 2 once the rules add the 2
  return d
end

-- switch-in abilities of the given battlers (in that order): the permanent weathers
function M.switchIn(b, list, ev)
  if M.OFF then return end
  for _, m in ipairs(list) do
    local a = m and m.hp > 0 and M.abilityOf(m)
    local k = a and M.ABILITY_KIND[a]
    local w = b.weather
    if k and not (w and w.permanent and w.kind == k) then
      M.set(b, k, true, "ability")
      ev[#ev + 1] = { t = "msg", id = M.ABILITY_TEXT[a], vars = { [0x1E] = m, [0x1C] = { name = M.abilityName(a) } } }
      fxEvent(ev, k, "cont")
      M.stats.ability = M.stats.ability + 1
    end
  end
end

-- ---- the rules' wraps ----------------------------------------------------------------------------------------
local function copyMove(mv)
  local c = {}
  for k, v in pairs(mv) do c[k] = v end
  return c
end

function M.act(R, oAct, b, a, ev, say)
  local m, mv = a.mon, a.mv
  if M.OFF or not (m and mv) then return oAct(b, a, ev, say) end
  local e = mv.effect or 0
  local n0 = #ev
  -- WEATHER BALL: its type and the x 2 for this use
  if e == M.EFFECT.BALL then
    local k = M.kind(b, true)
    local c = copyMove(mv)
    c.type = M.BALL_TYPE[k] or 0
    c._ball = k ~= 0
    a.mv = c
    oAct(b, a, ev, say)
    a.mv = mv
    return
  end
  -- SOLAR BEAM in sun: no charging turn (round 48's Charge48 sees a one-turn move)
  if e == M.EFFECT.SOLAR and M.kind(b, false) == 1 and not m.charge48 then
    local c = copyMove(mv)
    c.effect, c._solar = 0, true
    a.mv = c
    oAct(b, a, ev, say)
    a.mv = mv
    M.stats.solarNoCharge = M.stats.solarNoCharge + 1
    return
  end
  oAct(b, a, ev, say)
  local k = M.MOVE_EFFECT[e]
  local recover = e == M.EFFECT.MORNING or e == M.EFFECT.SYNTH or e == M.EFFECT.MOON
  if not (k or recover) then return end
  -- the port's "But it failed!" (not ported) line of this move becomes the move's own result
  for i = #ev, n0 + 1, -1 do
    local x = ev[i]
    if x.t == "msg" and x.unported == e then
      x.unported = nil
      if k then
        local cur = b.weather
        if cur and cur.kind == k then
          x.id = M.FAILED -- setsandstorm & co.: the condition is there already
          for j = i - 1, n0 + 1, -1 do local y = ev[j]; if y.t == "motion" and y.mon == m then table.remove(ev, j); break end end
          M.stats.failed = M.stats.failed + 1
        else
          M.set(b, k, false, "move")
          x.id, x.vars = M.TEXT[k].start, {}
          M.stats.set = M.stats.set + 1
        end
      else
        -- command 0xC0: full HP fails; none 1/2, sun 20/30, other 1/4
        if m.hp >= m.max then
          x.id, x.vars = M.HP_FULL, { [0x10] = m }
        else
          local wk = M.kind(b, true)
          local h
          if wk == 0 then h = math.floor(m.max / 2) elseif wk == 1 then h = math.floor(m.max * 20 / 30) else h = math.floor(m.max / 4) end
          table.remove(ev, i)
          local tmp = {}
          R.heal(m, math.max(1, h), tmp)
          for j, y in ipairs(tmp) do table.insert(ev, i + j - 1, y) end
          table.insert(ev, i + #tmp, { t = "msg", id = M.REGAINED, vars = { [0x10] = m } })
          M.stats.recover = M.stats.recover + 1
        end
      end
      break
    end
  end
end

function M.wrapRules(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._weather1 then return R end
  R._weather1 = true
  -- the two "-- weather" lines in BattleRules call these
  R.weatherEndTurn = function(b, ev, say) local ok, err = pcall(M.endTurn, R, b, ev, say); if not ok then M.lastError = tostring(err) end end
  R.weatherBase = function(b, att, def, mv, d)
    local ok, v = pcall(M.base, b, att, def, mv, d)
    if ok and type(v) == "number" then return v end
    M.lastError = tostring(v)
    return d
  end
  local oAct, oHits, oSpeed, oTurn, oCheckEnd = R.act, R.hits, R.speed, R.turn, R.checkEnd
  R.act = function(b, a, ev, say, ...)
    local rest = { ... }
    local ok, err = pcall(M.act, R, function(b2, a2, ev2, say2) return oAct(b2, a2, ev2, say2, unpack(rest)) end, b, a, ev, say)
    if not ok then M.lastError = tostring(err) end
  end
  R.hits = function(b, att, def, mv, ...)
    if M.OFF or not (mv and def) or def == att or def.semi48 then return oHits(b, att, def, mv, ...) end
    local k = M.kind(b, true)
    local e = mv.effect or 0
    if e == M.EFFECT.THUNDER and k == 2 then return true end
    local acc = mv.acc or 0
    if acc == 0 then return oHits(b, att, def, mv, ...) end
    local c
    if e == M.EFFECT.THUNDER and k == 1 then c = c or copyMove(mv); c.acc = 50 end
    if k == 3 and M.abilityOf(def) == M.ABILITY.SAND_VEIL then c = c or copyMove(mv); c.acc = (c.acc or acc) * 80 / 100 end
    return oHits(b, att, def, c or mv, ...)
  end
  R.speed = function(m, ...)
    local s = oSpeed(m, ...)
    local b = M.cur
    if b and not M.OFF and m then
      local k = M.kind(b, true)
      local a = (k == 1 or k == 2) and M.abilityOf(m)
      if (k == 2 and a == M.ABILITY.SWIFT_SWIM) or (k == 1 and a == M.ABILITY.CHLOROPHYLL) then s = s * 2; M.stats.boosted = M.stats.boosted + 1 end
    end
    return s
  end
  R.turn = function(b, actions, ...)
    local prev = M.cur
    M.cur = b
    local ok, ev = pcall(oTurn, b, actions, ...)
    M.cur = prev
    if not ok then error(ev, 0) end
    return ev
  end
  R.checkEnd = function(b, ev, ...)
    local n0 = #ev
    local r = oCheckEnd(b, ev, ...)
    -- a KO's replacement switches in: its ability
    local ins = {}
    for i = n0 + 1, #ev do local e = ev[i]; if e.t == "switch" and e.mon and not require("src.colosseum.battle.KoSpike80").koPick(b, e) then ins[#ins + 1] = e.mon end end -- r81: the player's KO pick's ability waits for the choice (battle/KoSpike80.applyPending)
    if #ins > 0 and not b.over then pcall(M.switchIn, b, ins, ev) end
    return r
  end
  return R
end

-- ---- the presentation (BattleApp) ----------------------------------------------------------------------------
local function seqId(app, which)
  local okS, SP = pcall(require, "src.colosseum.battle.fx.SeqPlayer1")
  local D = okS and app and app.f and SP.data(app.f)
  if not (D and D.seqs) then return nil end
  local id = D.names and D.names[M.SEQ[which]] or M.SEQ_ID[which]
  if id and D.seqs[id] then return id, SP end
  return nil
end
M.seqId = seqId

function M.startFx(app, e)
  if M.OFF then return end
  local id, SP = seqId(app, e.what == "stop" and "stop" or e.kind)
  if not id then return end
  local a
  for k = 1, 2 do
    for _, m in ipairs(app.b and app.b.sides[k] and app.b.sides[k].active or {}) do
      if not a and m and m.hp > 0 and app.actors and app.actors[m] then a = app.actors[m] end
    end
  end
  if not a then return end
  local s = SP.new(app, id, a, nil)
  if not s then return end
  app.fx1seqs = app.fx1seqs or {}
  app.fx1seqs[#app.fx1seqs + 1] = s
  e.fx1seq = s -- MoveFx1's eventDone waits for it (the scripts' waitanimation)
  M.stats.fx = M.stats.fx + 1
end

-- a battle's start: the field weather (0x8020AF30) and the switch-in abilities, before the first command
function M.opening(app)
  local b = app and app.b
  if not b then return end
  local ev = {}
  local kind = M.fieldProvider and M.fieldProvider(app)
  if type(kind) == "string" then kind = M.KIND[kind] end
  if type(kind) == "number" and kind > 0 and not b.weather then
    M.set(b, kind, true, "field")
    local T = M.TEXT[kind]
    fxEvent(ev, kind, "cont")
    local fl = T.field or T.cont -- weather2: SUN / HAIL have no battle-start line on the disc: their "goes on" line ("The sunlight is strong." / "Hail continues to fall.")
    if fl then ev[#ev + 1] = { t = "msg", id = fl, vars = {} } end
    M.stats.field = M.stats.field + 1
  end
  local list = actives(b)
  local R = require("src.colosseum.battle.BattleRules")
  table.sort(list, function(x, y) return R.speed(x) > R.speed(y) end)
  M.switchIn(b, list, ev)
  if #ev == 0 then return end
  local q = app.queue or {}
  local at = #q + 1
  for i, e in ipairs(q) do if e.t == "command" then at = i; break end end
  for j, e in ipairs(ev) do table.insert(q, at + j - 1, e) end
end

function M.install(BA)
  M.wrapRules()
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._weather1 then return end
  BA._weather1 = true
  local oNew, oNext = BA.new, BA.next
  BA.new = function(f, battleId, opts, ...)
    local self, err = oNew(f, battleId, opts, ...)
    if self then
      if self.d then M.summary = self.d.summary or M.summary; M.common = self.d.common or M.common end
      local ok, e = pcall(M.opening, self)
      if not ok then M.lastError = tostring(e) end
    end
    return self, err
  end
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "weather" then local ok, err = pcall(M.startFx, self, e); if not ok then M.lastError = tostring(err) end end
    return r
  end
end

return M
