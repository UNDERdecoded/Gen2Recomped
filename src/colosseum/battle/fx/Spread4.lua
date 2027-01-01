-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A MOVE'S LATER TARGETS AND LATER HITS (fx round 4). The default effect class (0x80211040, called by 0x8020955C
-- for each hit of each target with the target's number) reads the move row's byte +3 - the TARGET kind (getter
-- 0x8011BEB4 field 5 -> 0x8011C9B8): for kinds 1, 4, 6 (random / both foes / every other POKeMON) and a target
-- after the first it loads and starts only the DEFENDER's kind-2 sequence (0x80208750 kind 2, 0x802085C4 with no
-- wait); otherwise it plays the attacker's kind-1 sequence out (wait 1) and then the defender's - so every hit of
-- a multi-hit move (Gen 3's multihit script loops its attack animation) shows both again.
-- Round 1 (battle/fx/MoveFx1) started the damage sequence on the FIRST damage motion only: a spread move's second
-- target and a multi-hit move's later hits had no effect at all. Here (MoveFx1.onEvent wrapped):
--   * a damage motion of the same move on ANOTHER of its targets, target kind 1 / 4 / 6: its damage sequence;
--   * a damage motion of the same move on the SAME target again (a later hit): the attacker's sequence and the
--     defender's (RECONSTRUCTED: both start together - the port's hit is one damage event, the attacker's wait
--     is kept by holding that event until the attacker's sequence has played out, as MoveFx1 does for attacks);
--   * other target kinds on another target: both, as the class does.

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.SPREAD = { [1] = true, [4] = true, [6] = true }
M.stats = { spread = 0, hits = 0 }

local function startSeq(self, id, actor, other)
  local s = SP.new(self, id, actor, other)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
  end
  return s
end

-- the move row's target kind (byte +3; the port keeps it as `target`)
function M.targetKind(self, move)
  local data = self.b and self.b.data or self.d and self.d.battle -- spread3d1: another game's battle in this UI keeps the rows there
  local mv = data and data.moves and data.moves[move]
  return mv and mv.target or nil
end

function M.onEvent(MF, self, e)
  if M.OFF or MF.OFF or e.t ~= "motion" then return end
  if e.motion == "attack" or e.motion == "special" then
    local mv = self.fx1move
    if mv and mv.mon == e.mon and e.targets then
      self.fx4move = { move = mv.move, user = e.mon, targets = e.targets, seen = {} }
    else
      self.fx4move = nil
    end
    return
  end
  if e.motion ~= "damage" then return end
  local st = self.fx4move
  if not st then return end
  if not st.seen[e.mon] then
    st.seen[e.mon] = true
    if e.fx1handled then return end -- the first damage motion: MoveFx1 started it
    local isTarget = false
    for _, t in ipairs(st.targets) do if t == e.mon then isTarget = true end end
    if not isTarget then return end
    local fx = MF.forMove(self, st.move)
    if not (fx and fx.damage) then return end
    local a = self.actors and self.actors[e.mon]
    local u = self.actors and self.actors[st.user]
    if not a then return end
    local kind = M.targetKind(self, st.move)
    if not M.SPREAD[kind or -1] and fx.attack and u then
      e.fx1seq = startSeq(self, fx.attack, u, a)
    end
    startSeq(self, fx.damage, a, u)
    e.fx1handled = true
    M.stats.spread = M.stats.spread + 1
  else
    -- a later hit on the same target: the class runs again with both sequences
    local fx = MF.forMove(self, st.move)
    local a = self.actors and self.actors[e.mon]
    local u = self.actors and self.actors[st.user]
    if not (fx and a) then return end
    -- fx r5: the multi-hit class (0x80210B08) and Triple Kick (0x802103E8) start only the defender's kind 2 on a
    -- later hit (battle/fx/Class5); the default class runs again with both
    local C5 = package.loaded["src.colosseum.battle.fx.Class5"]
    local only = C5 and not C5.OFF and C5.laterHitDefenderOnly(self.f, st.move)
    if fx.attack and u and not only then e.fx1seq = startSeq(self, fx.attack, u, a) end
    if only then C5.stats.laterOnly = C5.stats.laterOnly + 1 end
    if fx.damage then startSeq(self, fx.damage, a, u) end
    e.fx1handled = true
    M.stats.hits = M.stats.hits + 1
  end
end

function M.install()
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  if MF._fxSpread4 then return end
  MF._fxSpread4 = true
  local o = MF.onEvent
  function MF.onEvent(self, e, ...)
    local r = o(self, e, ...)
    local ok, err = pcall(M.onEvent, MF, self, e)
    if not ok then M.lastError = tostring(err) end
    return r
  end
end

return M
