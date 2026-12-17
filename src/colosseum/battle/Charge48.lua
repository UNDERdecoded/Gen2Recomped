-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 48: TWO-TURN MOVES TAKE TWO TURNS (FX round 5's Class5 honours the attack event's `charge`:
-- true = the first turn, false = the second; the rules resolved them in one turn).
--
-- Over battle/BattleRules (wrapped, no edit there):
--   * a move whose effect is a two-turn one (Gen 3 effect numbers, the move rows' +0x1B: 39 Razor
--     Wind, 75 Sky Attack, 145 Skull Bash, 151 Solar Beam, 155 Fly / Dig / Dive / Bounce) first CHARGES:
--     the turn's status checks run as for any move, the PP is taken, the attack event carries
--     charge = true and the charge line follows (fight lines 30081..30088 by move); nothing is hit;
--   * the next turn the member uses that move on that target whatever was chosen (the command is
--     replaced in the rules), the attack event carries charge = false, no PP is taken again;
--   * effect 155 (Fly / Dig / Dive / Bounce): while charged the member cannot be hit (R.hits false).
-- RECONSTRUCTED (Gen 3 rules, the Colosseum battle script is not traced): the line table by move
-- number, no "used" line on the charge turn, Solar Beam always charges (the port has no weather),
-- Skull Bash's defense rise and the moves that still hit a semi-invulnerable target (Earthquake on
-- Dig, Gust on Fly ...) are not ported; the player's command menu still opens on the second turn
-- (its choice is replaced).
local M = { ENABLED = true }
M.EFFECTS = { [39] = true, [75] = true, [145] = true, [151] = true, [155] = true }
M.SEMI = 155
M.LINE = { [13] = 30081, [76] = 30082, [130] = 30083, [143] = 30084, [19] = 30085, [91] = 30086, [291] = 30087, [340] = 30088 }
M.FAILED = 30279
M.stats = { charges = 0, releases = 0, forced = 0, dodged = 0 }

function M.isTwoTurn(mv) return mv ~= nil and M.EFFECTS[mv.effect or -1] == true end

function M.install(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._charge48 or not M.ENABLED then return end
  R._charge48 = true
  local oTurn, oAct, oHits = R.turn, R.act, R.hits
  -- the second turn: the charged move on its target (whatever was chosen)
  R.turn = function(b, actions, ...)
    for _, a in ipairs(actions or {}) do
      local m = a.mon
      local c = m and m.charge48
      if c then
        if R.alive(m) and (a.kind == nil or a.kind == "move" or a.move ~= nil) then
          if a.move ~= c.move or a.target ~= c.target then M.stats.forced = M.stats.forced + 1 end
          a.move, a.target, a.kind = c.move, c.target, a.kind
          a.charge48second = true
        else
          m.charge48, m.semi48 = nil, nil
        end
      end
    end
    return oTurn(b, actions, ...)
  end
  R.act = function(b, a, ev, say, ...)
    local m = a and a.mon
    local mv = a and a.mv
    if not (m and mv and M.isTwoTurn(mv)) then return oAct(b, a, ev, say, ...) end
    local n0 = #ev
    if a.charge48second and m.charge48 then
      -- the second turn: the PP was taken on the first
      local slot = m.moves and m.moves[a.move]
      if slot then slot.pp = slot.pp + 1 end
      m.semi48 = nil
      local r = oAct(b, a, ev, say, ...)
      for i = n0 + 1, #ev do local e = ev[i]; if e.t == "motion" and e.mon == m and (e.motion == "attack" or e.motion == "special") then e.charge = false end end
      m.charge48 = nil
      M.stats.releases = M.stats.releases + 1
      return r
    end
    -- the first turn: the status checks / PP / motion of a move that hits nobody
    local stand = {}
    for k, v in pairs(mv) do stand[k] = v end
    stand.power, stand.effect, stand.target, stand.acc = 0, -48, R.TARGET and R.TARGET.SELF or 5, 0
    a.mv = stand
    local quiet = function(id, vars) if id ~= M.FAILED then return say(id, vars) end end
    local r = oAct(b, a, ev, quiet, ...)
    a.mv = mv
    local moved = false
    local keep = {}
    for i = n0 + 1, #ev do
      local e = ev[i]
      if e.t == "msg" and e.id == 30349 and e.vars and e.vars[0x0F] == m then
        -- no "used" line on the charge turn (Gen 3's first charging turn prints the charge line only)
      elseif e.t == "msg" and e.id == M.FAILED then
      else
        if e.t == "motion" and e.mon == m and (e.motion == "attack" or e.motion == "special") then
          moved = true
          e.charge = true
          e.motion = (mv.power or 0) > 0 and "attack" or "special"
          e.targets = { a.target }
        end
        keep[#keep + 1] = e
      end
    end
    for i = #ev, n0 + 1, -1 do ev[i] = nil end
    for _, e in ipairs(keep) do ev[#ev + 1] = e end
    if moved then
      -- the move's name for the effect player (MoveFx1 reads it from the "used" line's variable)
      local slot = m.moves and m.moves[a.move]
      local id = slot and slot.id
      for i = n0 + 1, #ev do
        if ev[i].t == "motion" and ev[i].mon == m then
          table.insert(ev, i, { t = "msg", id = M.LINE[id or -1] or 30084, vars = { [0x0F] = m, [0x28] = { move = id } } })
          break
        end
      end
      m.charge48 = { move = a.move, target = a.target }
      m.semi48 = mv.effect == M.SEMI or nil
      M.stats.charges = M.stats.charges + 1
    end
    return r
  end
  R.hits = function(b, att, def, mv, ...)
    if def and def.semi48 and def ~= att then M.stats.dodged = M.stats.dodged + 1; return false end
    return oHits(b, att, def, mv, ...)
  end
end

return M
