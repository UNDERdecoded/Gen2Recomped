-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ UMBRAL round 3: THE DIRECTOR'S PHASE RULES (chapter E17's boss, COLOSSEUM_PLUS.md 21.5). LegendPhase (the
-- LEGENDS rounds) knows weather calls only; the Works' boss needs more, so this is a LOCAL phase module beside it (same
-- shape, its own record key, LegendPhase untouched). A + trainer row may carry
--   umbralPhase = {
--     { at = "start" },                                   -- before the first command
--     { at = "fainted", n = 2 },                          -- once n of the foe's POKeMON have fainted
--     { at = "hp", species = <disc species>?, below = 0.5 }, -- a foe POKeMON (that species / the first) at <= below x max
--   -- what a rule does when it fires (each optional):
--     line = "<text key>",                                -- the boss's line (the trainer's text namespace)
--     boost = { atk = 1, spa = 1, spe = 1 },              -- every STANDING foe on the field: stat stages up (max +6)
--     boostOnly = <disc species>,                         -- (optional, e14fin) the boost on that standing POKeMON alone
--     vents = { hurt = 0.1, line = "<key>", light = "<key>" } -- THE VENTS OPEN: from now on, at the end of every turn each of
--                                                         -- the player's POKeMON on the field WITHOUT light (lightTier < 1,
--                                                         -- plus/light/LightBattle's mark) loses hurt x max HP (never below
--                                                         -- 0; it can faint); a LIGHT / RADIANT one's glow holds it off
--   }
-- The TEAM SWAP (the second phase) is the quest's: E17's script starts the director's second battle straight after the
-- first, with no heal or menu between (quests/e17.lua talk_thane) - his reserve team, with its own rules.
-- Installed by one "-- umbral3" line in PlusBattle.start (beside LegendPhase's); a battle without umbralPhase costs one
-- table lookup. Pure helpers (due / ventsHurt / boostEvents) are tested in tests/colosseum_umbral3_test.lua.

local M = {}
M.OFF = false
M.stats = { attached = 0, fired = 0, vents = 0, held = 0, boosts = 0 }

local function alive(m) return m and (m.hp or 0) > 0 end
local function standing(b, k)
  local out = {}
  local side = b and b.sides and b.sides[k]
  for _, m in ipairs(side and side.active or {}) do if alive(m) then out[#out + 1] = m end end
  return out
end
M.standing = standing

-- pure: should rule r fire now on rules battle b? (start rules fire at attach)
function M.due(r, b)
  if r.fired or not b then return false end
  local side = b.sides and b.sides[2]
  if not side then return false end
  if r.at == "fainted" then
    local n = 0
    for _, m in ipairs(side.party or {}) do if (m.hp or 0) <= 0 then n = n + 1 end end
    -- a smaller team (played: a rematch after a loss fields fewer - a snagged / knocked-out Shadow is gone, 3.7) still
    -- reaches the rule while one of it stands: at most all but one
    local need = math.min(r.n or 1, math.max(1, #(side.party or {}) - 1))
    return n >= need
  elseif r.at == "hp" then
    local list = {}
    for _, m in ipairs(side.active or {}) do list[#list + 1] = m end
    for _, m in ipairs(side.party or {}) do list[#list + 1] = m end
    for _, m in ipairs(list) do
      if (r.species == nil or m.species == r.species) and alive(m) and (m.max or 0) > 0 then
        if m.hp <= (r.below or 0.5) * m.max then return true end
        if r.species == nil then return false end
      end
    end
  end
  return false
end

-- pure: the stat events of a boost on the foe's standing POKeMON (stages changed in place, capped at +6); `only` (a disc
-- species, optional - e14fin: a rule's `boostOnly`) limits it to that POKeMON (LQ18: the PSI CAGE's surge is MEWTWO's alone)
function M.boostEvents(b, boost, ev, only)
  ev = ev or {}
  for _, m in ipairs(standing(b, 2)) do
    m.stages = m.stages or {}
    for _, st in ipairs((only == nil or m.species == only) and { "atk", "def", "spa", "spd", "spe" } or {}) do
      local n = boost[st]
      if n and n ~= 0 then
        local cur = m.stages[st] or 0
        local v = math.max(-6, math.min(6, cur + n))
        if v ~= cur then m.stages[st] = v; ev[#ev + 1] = { t = "stat", mon = m, stat = st, n = v - cur }; M.stats.boosts = M.stats.boosts + 1 end
      end
    end
  end
  return ev
end

-- pure: the vents' damage on one player POKeMON (0 for a Light one or a fainted one)
function M.ventsHurt(m, frac)
  if not alive(m) or (m.lightTier or 0) >= 1 then return 0 end
  return math.max(1, math.ceil((m.max or m.hp) * (frac or 0.1)))
end

-- one rule fires: line, boost, vents
function M.fire(r, b, ev)
  r.fired = true
  M.stats.fired = M.stats.fired + 1
  if r.lineKey then ev[#ev + 1] = { t = "msg", id = r.lineKey, vars = {} } end
  if type(r.boost) == "table" then M.boostEvents(b, r.boost, ev, r.boostOnly) end
  if type(r.vents) == "table" then b.umbralVents = r.vents end
  return ev
end

-- the vents at the end of a turn (after the rules; then the battle's own end check, as Weather1's hurt sits before it)
function M.ventsTurn(R, b, ev)
  local v = b.umbralVents
  if not v or b.over then return end
  local any, held = false, false
  for _, m in ipairs(standing(b, 1)) do
    local d = M.ventsHurt(m, v.hurt)
    if d > 0 then
      if not any and v.lineKey then ev[#ev + 1] = { t = "msg", id = v.lineKey, vars = {} } end
      any = true
      R.hurt(b, m, d, ev)
      M.stats.vents = M.stats.vents + 1
    elseif alive(m) then held = true end
  end
  if held and v.lightKey and not v.toldLight then v.toldLight = true; ev[#ev + 1] = { t = "msg", id = v.lightKey, vars = {} }; M.stats.held = M.stats.held + 1 end
  if any and R.checkEnd then R.checkEnd(b, ev) end
end

function M.afterTurn(R, b, ev)
  if M.OFF or not (b and b.umbralPhase) or b.over then return end
  for _, r in ipairs(b.umbralPhase) do if r.at ~= "start" and M.due(r, b) then M.fire(r, b, ev) end end
  M.ventsTurn(R, b, ev)
end

function M.wrapRules(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._umbralPhase then return R end
  R._umbralPhase = true
  local oTurn = R.turn
  R.turn = function(b, actions, ...)
    local ev = oTurn(b, actions, ...)
    if b and b.umbralPhase and type(ev) == "table" then
      local ok, err = pcall(M.afterTurn, R, b, ev)
      if not ok then M.lastError = tostring(err) end
    end
    return ev
  end
  return R
end

-- PlusBattle.start's "-- umbral3" line: the battle app `app` of + spec `spec`; content = the + content
function M.attach(app, spec, content)
  if M.OFF or not (app and app.b and spec and spec.kind == "trainer") then return false end
  local t = content and content.trainers and content.trainers[spec.ref]
  if not (t and type(t.umbralPhase) == "table" and #t.umbralPhase > 0) then return false end
  M.wrapRules()
  local Content = require("src.colosseum.plus.PlusContent")
  local n = 0
  local function key(k)
    if type(k) ~= "string" then return nil end
    local s = Content.text(content, spec.ns or "plus", k, "en")
    if type(s) == "table" then s = table.concat(s, " ") end
    if not s then return nil end
    n = n + 1
    local id = "plus_uphase_" .. tostring(spec.ref) .. "_" .. n
    if app.ctx and app.ctx.fight then rawset(app.ctx.fight, id, s) end
    return id
  end
  local rules = {}
  for _, src in ipairs(t.umbralPhase) do
    local r = {}
    for k, v in pairs(src) do r[k] = v end
    r.lineKey = key(r.line)
    if type(src.vents) == "table" then
      r.vents = {}
      for k, v in pairs(src.vents) do r.vents[k] = v end
      r.vents.lineKey = key(src.vents.line)
      r.vents.lightKey = key(src.vents.light)
    end
    rules[#rules + 1] = r
  end
  app.b.umbralPhase = rules
  M.stats.attached = M.stats.attached + 1
  local ev = {}
  for _, r in ipairs(rules) do if r.at == "start" then M.fire(r, app.b, ev) end end
  if #ev > 0 then
    local q = app.queue or {}
    local at = #q + 1
    for i, e in ipairs(q) do if e.t == "command" then at = i; break end end
    for j, e in ipairs(ev) do table.insert(q, at + j - 1, e) end
  end
  return true
end

return M
