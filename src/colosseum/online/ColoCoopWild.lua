-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CO-OP COLOSSEUM+ WILD BATTLES (onlinebusy1; the user: "so we both can throw them"). A + wild battle
-- (PlusBattle.start with spec.kind == "wild": a field POKeMON, a road) started by a co-op team leader in a
-- world asks the team, as a story battle does (ColoCoopBattle.gate): with a mate it is fought side by side
-- (a double: the host's lead left, the partner's right) and BOTH players throw their own balls:
--   * the host's game resolves every throw in the turn (Battle19.doBall -> PlusCatch's catch formula on the
--     battle's own seeded RNG), so the roll is the host's and both games play the same events (the throw,
--     the shakes, "Gotcha!" or the break-out);
--   * the snag event carries who threw (coopBy): only the THROWER's game keeps the POKeMON (Battle19.snagged
--     on that game: its party or its PC box, its save, so its player is the one who caught it); the host's
--     PlusBattle.finish counts a "caught" only for the host's own catch;
--   * the partner's ball leaves the partner's own bag (ColoCoopBattle: when the act is sent); healing items
--     work as in every co-op battle (own POKeMON only);
--   * RUN stays the host's (the battle is the host's encounter); the partner's game has no RUN of its own.
-- Trainer and Shadow battles keep their rules (ColoCoopBattle: a ball only at a Shadow POKeMON, each
-- player at their own copy; a trainer's ordinary POKeMON can't be caught).
--
-- The battle row is the host's + row (PlusBattle.inject): co_go carries the + spec (CW.wireSpec, plain
-- data) and the partner's game injects the same row into its own tables for the battle's length.
-- No game data in this file.

local W = {}
W.stats = { offered = 0, solo = 0, coop = 0, partner = 0, hostCaughtKept = 0, partnerCaughtCleared = 0 }

local function PB() return require("src.colosseum.plus.PlusBattle") end
local function CB() return require("src.colosseum.online.ColoCoopBattle") end

local KEYS = { "kind", "ref", "name", "stage", "double", "lose", "flee", "catchable", "music", "transition", "ns", "id" }

-- the + spec on the wire: plain values only
function W.wireSpec(spec)
  local out = {}
  for _, k in ipairs(KEYS) do
    local v = spec[k]
    if type(v) == "string" or type(v) == "number" or type(v) == "boolean" then out[k] = v end
  end
  out.mons = {}
  for i, m in ipairs(spec.mons or {}) do
    if i > 6 then break end
    local mv = {}
    for _, x in ipairs(type(m.moves) == "table" and m.moves or {}) do if type(x) == "number" then mv[#mv + 1] = x end end
    out.mons[i] = { species = tonumber(m.species), level = tonumber(m.level), nature = tonumber(m.nature), gender = m.gender,
                    moves = #mv > 0 and mv or nil }
  end
  out.catch = {}
  for sp, r in pairs(type(spec.catch) == "table" and spec.catch or {}) do
    if type(sp) == "number" and type(r) == "number" then out.catch[sp] = r end
  end
  return out
end

-- a spec back from the wire (checked)
function W.specFrom(t)
  if type(t) ~= "table" or t.kind ~= "wild" or type(t.mons) ~= "table" or #t.mons == 0 then return nil end
  local s = W.wireSpec(t)
  for _, m in ipairs(s.mons) do
    if not (m.species and m.level and m.level >= 1 and m.level <= 100) then return nil end
  end
  return s
end

-- what PlusBattle.start does to its battle after BA.new (here: on the battle the gate hands over)
function W.dress(b, spec, content, role)
  b.plusSpec = spec
  local s2 = spec
  if role == "partner" then
    -- the partner's game: no RUN of its own (the host's encounter)
    s2 = {}
    for k, v in pairs(spec) do s2[k] = v end
    s2.flee = false
  end
  pcall(PB().dressWild, b, s2, content or {})
  if role ~= "partner" then pcall(function() require("src.colosseum.runmodes.Shiny1").wild(b) end) end
end

function W.install(CC)
  if W.installed then return end
  W.installed = true
  local okP, P = pcall(PB)
  if not okP then return end
  local oStart = P.start
  P.start = function(f, spec, done, deps)
    if not (type(spec) == "table" and spec.kind == "wild" and spec.catchable ~= false and CC.team and CC.team:canStart()) then
      return oStart(f, spec, done, deps)
    end
    -- a team mate to ask? (no battle row yet: CC.offer's double-row test is for the story's rows)
    CC._anyRow = true
    local okO, ask = pcall(CC.offer, f, nil)
    CC._anyRow = nil
    if not (okO and ask) then return oStart(f, spec, done, deps) end
    -- side by side: a double (the wild POKeMON alone on its side)
    local spec2 = {}
    for k, v in pairs(spec) do spec2[k] = v end
    spec2.double = true
    W.stats.offered = W.stats.offered + 1
    ask.plusSpec = W.wireSpec(spec2)
    ask.after = function(b, how)
      if how == "coop" then W.stats.coop = W.stats.coop + 1 else W.stats.solo = W.stats.solo + 1 end
      W.dress(b, spec2, deps and deps.content, "host")
    end
    local BA = require("src.colosseum.battle.BattleApp")
    local origNew = BA.new
    BA.new = function(f2, battleId, opts)
      BA.new = origNew
      return CB().gate(f2, battleId, opts, origNew, ask)
    end
    local ok, r1, r2 = pcall(oStart, f, spec2, done, deps)
    BA.new = origNew
    if not ok then error(r1, 0) end
    -- (PlusBattle.start dressed the gate standing in f.battle: harmless; the real battle is dressed by ask.after)
    return r1, r2
  end
end

-- the partner's side of co_go: the host's + row injected here for the battle; returns battleId, restore
function W.partnerInject(f, wire)
  local spec = W.specFrom(wire)
  if not spec then return nil, nil, "bad + spec" end
  local BA = require("src.colosseum.battle.BattleApp")
  local d = BA.data(f)
  if not d then return nil, nil, "battle data missing" end
  local movesAt = function(sp, lv)
    local ok2, mv = pcall(function()
      local d19 = require("src.colosseum.battle.Battle19").data(f)
      return d19 and require("src.colosseum.field.Gift26").defaultMoves(d19, sp, lv)
    end)
    return ok2 and mv or {}
  end
  local pid, _, restore = PB().inject(d, spec, { room = f.rec and (f.rec.plusBase or f.rec.archive), movesAt = movesAt })
  W.stats.partner = W.stats.partner + 1
  return pid, restore, spec
end

-- host: a partner's catch is the partner's (the host's PlusBattle.finish must not count it)
function W.afterHostBall(app, ch, before)
  if ch and ch.coopBy and app.coop and ch.coopBy ~= app.coop.me then
    if app.plusCaught ~= before then
      app.plusCaught = before
      W.stats.partnerCaughtCleared = W.stats.partnerCaughtCleared + 1
    end
  end
end

return W
