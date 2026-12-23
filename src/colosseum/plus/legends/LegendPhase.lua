-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 1: BOSS PHASE RULES for the legendary quests (COLOSSEUM_PLUS.md section 8, "common rules":
-- "optional phase rules (a team or field change at an HP threshold, the weather calls above) run by a battle hook").
--
-- A + trainer row may carry
--   phase = { { at = "hp", species = <disc species>, below = 0.5, weather = "hail", line = "<text key>" },
--             { at = "start", weather = "rain", line = "<text key>" } }
-- * at = "start": before the first command (as a field weather would start, battle/Weather1.opening's place);
-- * at = "hp": checked after every turn; fires ONCE when a foe POKeMON of that species (or, without `species`, the
--   foe's first POKeMON) is still standing with HP <= below x max.
-- legends21: a rule may also carry `boost = { atk = n, spa = n, ... }` (stat stages on the watched foe - the "start" rule:
-- its first POKeMON) and `turns = n` (the boost is taken back after n more turns; omitted = for the rest of the battle),
-- as MQH's Shadow lamp flaring over ADMIN THESSALY's MUDKIP.
-- A rule's weather is an ordinary 5-turn weather (battle/Weather1: hail / rain / sun / sand, the disc's own start
-- line, the kind-4 weather sequence, the end-of-turn hurt and end lines) - the boss's line is shown first.
-- The rules live on the rules battle (b.plusPhase) of ONE + battle; a vanilla battle never has any, and the wrapped
-- BattleRules.turn only looks when the battle carries them.

local M = {}
M.OFF = false
M.stats = { attached = 0, fired = 0, start = 0, hp = 0 }

-- pure (tests): should rule r fire now on rules battle b? returns the watched foe or nil
function M.due(r, b)
  if r.fired or r.at ~= "hp" then return nil end
  local side = b and b.sides and b.sides[2]
  if not side then return nil end
  local list = {}
  for _, m in ipairs(side.active or {}) do list[#list + 1] = m end
  for _, m in ipairs(side.party or {}) do list[#list + 1] = m end
  for _, m in ipairs(list) do
    if m and (r.species == nil or m.species == r.species) and (m.hp or 0) > 0 and (m.max or 0) > 0 then
      if m.hp <= (r.below or 0.5) * m.max then return m end
      if r.species == nil then return nil end
    end
  end
  return nil
end

-- the events of one rule (appended to a turn's / the opening's event list)
function M.events(r, b, ev, mon)
  local W = require("src.colosseum.battle.Weather1")
  local kind = type(r.weather) == "string" and W.KIND[r.weather] or r.weather
  r.fired = true
  M.stats.fired = M.stats.fired + 1
  if r.lineKey then ev[#ev + 1] = { t = "msg", id = r.lineKey, vars = {}, focus = mon } end -- csys2: `focus` = the watched foe (summon/SummonBattle turns the camera to it for the line; nothing else reads it)
  -- legends21: stat stages on the watched foe (pure on b's tables; the turn's "stat" events show it)
  if type(r.boost) == "table" then
    local m = mon or (b and b.sides and b.sides[2] and b.sides[2].active and b.sides[2].active[1])
    if m and m.stages then
      local given = {}
      for stat, n in pairs(r.boost) do
        local cur = m.stages[stat]
        if type(cur) == "number" then
          local v = math.max(-6, math.min(6, cur + n))
          if v ~= cur then m.stages[stat] = v; given[stat] = v - cur; ev[#ev + 1] = { t = "stat", mon = m, stat = stat, n = v - cur } end
        end
      end
      if r.turns then r.boostLeft, r.boostMon, r.boostGiven = r.turns, m, given end
    end
  end
  if type(kind) == "number" and kind > 0 then
    W.set(b, kind, false, "plus_phase")
    ev[#ev + 1] = { t = "weather", kind = kind, what = "cont" }
    local T = W.TEXT[kind]
    if T and T.start then ev[#ev + 1] = { t = "msg", id = T.start, vars = {} } end
  end
  return ev
end

-- after a turn (the wrapped BattleRules.turn): every due "hp" rule
function M.afterTurn(b, ev)
  if M.OFF or not (b and b.plusPhase) or b.over then return end
  for _, r in ipairs(b.plusPhase) do
    -- legends21: a timed boost runs out (taken back from the stages it gave)
    if r.boostLeft then
      r.boostLeft = r.boostLeft - 1
      if r.boostLeft <= 0 then
        local m = r.boostMon
        for stat, n in pairs(r.boostGiven or {}) do
          if m and m.stages and type(m.stages[stat]) == "number" then
            m.stages[stat] = math.max(-6, math.min(6, m.stages[stat] - n))
            ev[#ev + 1] = { t = "stat", mon = m, stat = stat, n = -n }
          end
        end
        r.boostLeft, r.boostMon, r.boostGiven = nil, nil, nil
      end
    end
    local m = M.due(r, b)
    if m then M.events(r, b, ev, m); M.stats.hp = M.stats.hp + 1 end
  end
end

function M.wrapRules(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._legendPhase then return R end
  R._legendPhase = true
  local oTurn = R.turn
  R.turn = function(b, actions, ...)
    local ev = oTurn(b, actions, ...)
    if b and b.plusPhase and type(ev) == "table" then
      local ok, err = pcall(M.afterTurn, b, ev)
      if not ok then M.lastError = tostring(err) end
    end
    return ev
  end
  return R
end

-- PlusBattle.start's "-- legends" line: the battle app `app` of + spec `spec`; content = the + content
function M.attach(app, spec, content)
  if M.OFF or not (app and app.b and spec and spec.kind == "trainer") then return false end
  local t = content and content.trainers and content.trainers[spec.ref]
  if not (t and type(t.phase) == "table" and #t.phase > 0) then return false end
  M.wrapRules()
  local Content = require("src.colosseum.plus.PlusContent")
  local rules = {}
  for i, src in ipairs(t.phase) do
    local r = {}
    for k, v in pairs(src) do r[k] = v end
    if r.line then
      local s = Content.text(content, spec.ns or "plus", r.line, "en")
      if type(s) == "table" then s = table.concat(s, " ") end
      if s then
        r.lineKey = "plus_phase_" .. tostring(spec.ref) .. "_" .. i
        if app.ctx and app.ctx.fight then rawset(app.ctx.fight, r.lineKey, s) end
      end
    end
    rules[#rules + 1] = r
  end
  app.b.plusPhase = rules
  M.stats.attached = M.stats.attached + 1
  -- "start" rules: before the first command (as a field weather would open)
  local ev = {}
  for _, r in ipairs(rules) do if r.at == "start" then M.events(r, app.b, ev); M.stats.start = M.stats.start + 1 end end
  if #ev > 0 then
    local q = app.queue or {}
    local at = #q + 1
    for i, e in ipairs(q) do if e.t == "command" then at = i; break end end
    for j, e in ipairs(ev) do table.insert(q, at + j - 1, e) end
  end
  return true
end

return M
