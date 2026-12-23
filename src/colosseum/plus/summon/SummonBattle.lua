-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL (SUMMON round 1, COLOSSEUM_PLUS.md 45.5): THE SUMMON BATTLE. A summon is a + WILD battle
-- (PlusBattle: the boss already on the field, its cry, the wild intro) with:
--   * the boss's SPECIAL set (SummonData moves), its tier's level, a HELD item at TIER III;
--   * HP BULK: max HP x the tier's hpx (x the co-op factor later) - a long fight, not a one-shot;
--   * PHASE RULES (legends/LegendPhase's engine: b.plusPhase): a "start" rule (weather / stat stages, its line before the
--     first command) and an "hp" rule (below a share of its HP: weather, a boost, timed or not, its line);
--   * NO CATCHING: a ball or the SNAG MACHINE is knocked away by the signal's light (its line; the ball is not used up) -
--     Battle19.doBall wrapped outermost (over PlusCatch's), only for a summon (b.plusSpec.summon);
--   * no RUN (flee = false: the circle holds); a loss = lose "continue" (healed, no whiteout) - the signal's own rules
--     (refund, rest) follow in SummonField.
-- One "-- summon1" line in PlusBattle.start (after the deoxys line) calls M.attach.

local D = require("src.colosseum.plus.summon.SummonData")

local M = {}
M.OFF = false
M.stats = { specs = 0, attached = 0, bulked = 0, blocked = 0, phases = 0 }
M.LINES = {
  appear = "The SIGNAL's light folds in on itself - {mon} steps out of the glare!",
  ball = "The SIGNAL's glare knocks the BALL away! A summoned POKeMON can't be caught.",
  snag = "The SNAG MACHINE sparks and dies - the summoned POKeMON is bound to the SIGNAL.",
}

-- pure: the battle spec of summon sid at tier t (co-op n trainers: the HP bulk only; doc 45.8)
function M.spec(sid, t, opts)
  opts = opts or {}
  local s, T = D.SUMMON[sid], D.TIERS[t]
  if not (s and T) then return nil end
  local mon = { species = s.species, level = T.lv, moves = s.moves }
  if T.reward.held then mon.item = s.held end
  local hpx = T.hpx
  if opts.coop and opts.coop > 1 then hpx = require("src.colosseum.plus.summon.SummonState").hpxFor(t, opts.coop) end
  M.stats.specs = M.stats.specs + 1
  return { kind = "wild", ref = "summon." .. sid, ns = "summon", id = sid, name = opts.name or s.name, mons = { mon },
    stage = opts.stage or D.RULES.stage, double = false, lose = "continue", flee = false, catch = {}, catchable = false,
    summon = { id = sid, tier = t, hpx = hpx, phase = s.phase, key = opts.key, seed = opts.seed, coop = opts.coop or 1 } }
end

-- pure: the HP bulk on a battle POKeMON (max and hp x hpx)
function M.bulk(m, hpx)
  if not (m and m.max and hpx and hpx > 1) then return false end
  local mx = math.floor(m.max * hpx + 0.5)
  m.hp = math.floor((m.hp or m.max) / m.max * mx + 0.5)
  m.max = mx
  return true
end

-- the ball block (installed once; only a summon battle is touched)
function M.installBall()
  local B19 = require("src.colosseum.battle.Battle19")
  pcall(function() require("src.colosseum.plus.PlusCatch").install() end) -- (PlusCatch's wrapper first: ours stays outermost)
  if B19._summonBall then return end
  B19._summonBall = true
  local oBall = B19.doBall
  B19.doBall = function(self, ch, ev)
    if not (self and self.plusSpec and self.plusSpec.summon) then return oBall(self, ch, ev) end
    M.stats.blocked = M.stats.blocked + 1
    if ch and ch.target then ev[#ev + 1] = { t = "motion", mon = ch.target, motion = "damage" } end
    ev[#ev + 1] = { t = "msg", id = "plus_summon_ball" }
    ev[#ev + 1] = { t = "msg", id = "plus_summon_snag" }
    return
  end
end

-- csys2: a PHASE LINE turns the battle camera to the boss (the coordinator: "the boss is not visible in the phase-line
-- battle frames" - the line came on whatever shot was up, the player's own POKeMON from behind). The line's event carries
-- `focus` (legends/LegendPhase.events); for a summon battle the battle camera's own shot (battle/Cam36Battle.start, the
-- idle camera's framing of one battler) is started at the boss as the line shows. Wrapped on the battle INSTANCE (PlusBattle's
-- wild intro wraps b.next per instance before the summon is attached, so a class-level wrap installed here would miss the
-- first battle).
M.stats.focus = 0
function M.focusWrap(app)
  if not app or rawget(app, "_summonFocus") then return false end
  rawset(app, "_summonFocus", true)
  local oNext = app.next
  app.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if not M.OFF and self.plusSummon and e and e.t == "msg" and e.focus and self.actors then
      local a = self.actors[e.focus]
      if a and not a.hidden then
        local ok = pcall(function() require("src.colosseum.battle.Cam36Battle").start(self, a, 2, nil, nil) end)
        if ok then M.stats.focus = M.stats.focus + 1 end
      end
    end
    return r
  end
  return true
end
-- PlusBattle.start's "-- summon1" line: the battle app `app` of spec `spec`
function M.attach(app, spec, deps)
  if M.OFF or not (app and app.b and spec and spec.summon) then return false end
  local sm = spec.summon
  local s = D.SUMMON[sm.id]
  if not s then return false end
  M.installBall()
  pcall(M.focusWrap, app) -- csys2
  local fight = app.ctx and app.ctx.fight
  local foe = app.b.sides and app.b.sides[2]
  local boss = foe and ((foe.active and foe.active[1]) or (foe.party and foe.party[1]))
  if fight then
    local nm = boss and boss.name or s.name
    rawset(fight, "plus_wild", (M.LINES.appear:gsub("{mon}", tostring(nm))))
    rawset(fight, "plus_summon_ball", M.LINES.ball)
    rawset(fight, "plus_summon_snag", M.LINES.snag)
  end
  if boss and M.bulk(boss, sm.hpx) then M.stats.bulked = M.stats.bulked + 1 end
  -- the phase rules (LegendPhase's engine on this battle; the lines from ns "summon")
  local LP = require("src.colosseum.plus.legends.LegendPhase")
  LP.wrapRules()
  local content = deps and deps.content
  local rules = {}
  for i, src in ipairs(sm.phase or {}) do
    local r = {}
    for k, v in pairs(src) do r[k] = v end
    r.species = r.species or s.species
    if r.line then
      local line
      pcall(function()
        local t = require("src.colosseum.plus.PlusContent").text(content, "summon", r.line, "en")
        line = type(t) == "table" and table.concat(t, " ") or t
      end)
      if line and fight then
        r.lineKey = "plus_summon_phase_" .. i
        rawset(fight, r.lineKey, (line:gsub("{mon}", tostring(boss and boss.name or s.name))))
      end
    end
    rules[#rules + 1] = r
  end
  app.b.plusPhase = rules
  local ev = {}
  for _, r in ipairs(rules) do if r.at == "start" then LP.events(r, app.b, ev, boss); M.stats.phases = M.stats.phases + 1 end end
  if #ev > 0 then
    local q = app.queue or {}
    local at = #q + 1
    for i, e in ipairs(q) do if e.t == "command" then at = i; break end end
    for j, e in ipairs(ev) do table.insert(q, at + j - 1, e) end
  end
  app.plusSummon = sm
  M.stats.attached = M.stats.attached + 1
  M.last = { id = sm.id, tier = sm.tier, hp = boss and boss.hp, max = boss and boss.max, rules = #rules }
  return true
end

return M
