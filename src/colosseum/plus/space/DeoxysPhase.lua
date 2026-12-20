-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEOXYS round 2: SHADOW DEOXYS's FORM PHASES (LQ14's boss, MARRICK; COLOSSEUM_PLUS.md 24). The disc carries ONE
-- DEOXYS model (the Normal one: no form models, checked in the kit) - so a form is a STATE of that model: its base stats
-- swap to the form's row (the Gen 3 numbers below), the battle says so, the model plays its attack motion as it shifts
-- (the only motion the disc gives it for a "power" beat) and its stat stages are kept. A + trainer row may carry
--   deoxysForms = {
--     species = 410,                                  -- the disc's species row (DEOXYS)
--     steps = { { below = 0.75, form = "attack" }, { below = 0.5, form = "defense" }, { below = 0.25, form = "speed" } },
--     line = "form_%s",                               -- the trainer namespace's line per form (%s = the form id)
--     heal = 0.0?,                                    -- a share of max HP restored at each shift (0 = none)
--     hpScale = 3?,                                   -- the boss's shell: DEOXYS's max HP x n for this battle
--   }
-- Each step fires once, when DEOXYS (alive) is at or below `below` x its max HP at the end of a turn; HP and max HP stay
-- (every form has the same HP base). Installed by one "-- deoxys2" line in PlusBattle.start (beside UmbralPhase's);
-- a battle without deoxysForms costs one table lookup. Pure helpers (formStats / due) tested in
-- tests/colosseum_deoxys2_test.lua.

local M = {}
M.OFF = false
M.stats = { attached = 0, shifts = 0 }
-- Gen 3 base stats per form: hp, atk, def, spa, spd, spe (the order BattleRules.stats reads)
M.FORMS = {
  normal = { 50, 150, 50, 150, 50, 150 },
  attack = { 50, 180, 20, 180, 20, 150 },
  defense = { 50, 70, 160, 70, 160, 90 },
  speed = { 50, 95, 90, 95, 90, 180 },
}
M.NAMES = { normal = "NORMAL FORME", attack = "ATTACK FORME", defense = "DEFENSE FORME", speed = "SPEED FORME" }

-- pure: a form's stats at a level / nature (hp kept from the mon itself by the caller)
function M.formStats(form, level, nature)
  local R = require("src.colosseum.battle.BattleRules")
  local base = M.FORMS[form]
  if not base then return nil end
  return R.stats(base, level or 50, nature)
end

local function alive(m) return m and (m.hp or 0) > 0 end
local function findDeoxys(b, species)
  local side = b and b.sides and b.sides[2]
  if not side then return nil end
  for _, m in ipairs(side.party or {}) do if m.species == species then return m end end
  return nil
end
M.findDeoxys = findDeoxys

-- pure: the next step due for mon m (nil = none)
function M.due(rule, m)
  if not (alive(m) and (m.max or 0) > 0) then return nil end
  for _, st in ipairs(rule.steps or {}) do
    if not st.fired and m.hp <= (st.below or 0.5) * m.max then return st end
  end
  return nil
end

-- apply a form to mon m in place (stats; HP / max / stages kept)
function M.shift(m, form)
  local st = M.formStats(form, m.level, m.src and m.src.nature)
  if not st then return false end
  local hp, max = m.hp, m.max
  local keepHp = m.stats and m.stats.hp
  m.stats = st
  if keepHp then m.stats.hp = keepHp end
  m.hp, m.max = hp, max
  m.plusForm = form
  M.stats.shifts = M.stats.shifts + 1
  return true
end

function M.afterTurn(R, b, ev)
  local rule = b and b.deoxysForms
  if M.OFF or not rule or b.over then return end
  local m = findDeoxys(b, rule.species or 410)
  local st = M.due(rule, m)
  -- one shift per turn (a big hit past two lines shifts once now, once next turn)
  if st then
    st.fired = true
    M.shift(m, st.form)
    if (rule.heal or 0) > 0 then m.hp = math.min(m.max, m.hp + math.floor(m.max * rule.heal)) end
    local onField = false
    for _, a in ipairs(b.sides[2].active or {}) do if a == m then onField = true end end
    if onField then ev[#ev + 1] = { t = "motion", mon = m, motion = "attack" } end
    if st.lineKey then ev[#ev + 1] = { t = "msg", id = st.lineKey, vars = {} } end
  end
end

function M.wrapRules(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._deoxysForms then return R end
  R._deoxysForms = true
  local oTurn = R.turn
  R.turn = function(b, actions, ...)
    local ev = oTurn(b, actions, ...)
    if b and b.deoxysForms and type(ev) == "table" then
      local ok, err = pcall(M.afterTurn, R, b, ev)
      if not ok then M.lastError = tostring(err) end
    end
    return ev
  end
  return R
end

-- PlusBattle.start's "-- deoxys2" line
function M.attach(app, spec, content)
  if M.OFF or not (app and app.b and spec and spec.kind == "trainer") then return false end
  local t = content and content.trainers and content.trainers[spec.ref]
  local src = t and t.deoxysForms
  if type(src) ~= "table" then return false end
  M.wrapRules()
  local Content = require("src.colosseum.plus.PlusContent")
  local rule = { species = src.species or 410, heal = src.heal, steps = {} }
  for i, st in ipairs(src.steps or {}) do
    local r = { below = st.below, form = st.form }
    if src.line then
      local key = src.line:format(st.form)
      local s = Content.text(content, spec.ns or "plus", key, "en")
      if type(s) == "table" then s = table.concat(s, " ") end
      if s then
        local id = "plus_dxform_" .. tostring(spec.ref) .. "_" .. i
        if app.ctx and app.ctx.fight then rawset(app.ctx.fight, id, s) end
        r.lineKey = id
      end
    end
    rule.steps[#rule.steps + 1] = r
  end
  app.b.deoxysForms = rule
  local m = findDeoxys(app.b, rule.species)
  if m then
    m.plusForm = "normal"
    -- the boss's SHELL (hpScale): DEOXYS's HP base is 50 - a post-game team knocked it out in one hit in play, before any
    -- form could show; the boss row multiplies its max HP (a phase battle's bulk; the snag rules read the same HP)
    local k = tonumber(src.hpScale)
    if k and k > 1 and (m.max or 0) > 0 then
      m.max = math.floor(m.max * k); m.hp = m.max
      if m.stats then m.stats.hp = m.max end
      M.stats.shelled = (M.stats.shelled or 0) + 1
    end
  end
  M.stats.attached = M.stats.attached + 1
  return true
end

return M
