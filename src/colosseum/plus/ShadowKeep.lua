-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ smallbugs (2026-12-31): A + SHADOW POKeMON NEVER TAKES ITSELF OUT before it is snagged (played: MAJOR STATIC's EXPLOUD fainted from
-- SHADOW RUSH's own recoil). Every + Shadow on the foe's side (the roster's ids, PlusShadow.BASE and up), until it is caught:
--   * its OWN damage (recoil, crash, Hyper Mode's or confusion's self-hit, a paid cost) stops at 1 HP;
--   * a move that ends its user or counts it out (SELFDESTRUCT / EXPLOSION, MEMENTO, PERISH SONG) is played as another of its moves.
-- Wes's hits, poison and weather are as before; the disc's own Shadows keep the disc's rules. The snagged POKeMON keeps all its moves.
-- PlusBattle.inject installs it; the act / hurt wraps go on at the first turn, outside every other battle module's.
local M = { OFF = false, stats = { held = 0, swapped = 0 } }
M.FATAL = { [7] = true, [168] = true, [114] = true }                  -- Gen 3 effects: EXPLOSION, MEMENTO, PERISH SONG

function M.held(m)
  return not M.OFF and m and m.side == 2 and not m.caught and (m.hp or 0) > 0 and require("src.colosseum.plus.PlusShadow").isPlus(m.shadowId) or false
end
-- the strongest move it may use instead (slot index, row)
function M.other(b, m)
  local best, row
  for i, s in ipairs(m.moves or {}) do
    local mv = b.data.moves[s.id]
    if mv and (s.pp or 0) > 0 and not M.FATAL[mv.effect] and (not row or (mv.power or 0) > (row.power or 0)) then best, row = i, mv end
  end
  return best, row
end
-- the order a held Shadow really follows
function M.order(b, a)
  local m = a and a.mon
  if not M.held(m) then return a end
  local s = m.moves and m.moves[a.move]
  local mv = a.mv or (s and b.data.moves[s.id])
  if not (mv and M.FATAL[mv.effect]) then return a end
  local i, row = M.other(b, m)
  if not i then return a end
  a.move, a.mv = i, a.mv and row
  M.stats.swapped = M.stats.swapped + 1
  return a
end
local function late(R)
  if R._shadowKeepLate then return end
  R._shadowKeepLate = true
  local oAct, oHurt = R.act, R.hurt
  R.act = function(b, a, ev, say, ...)
    M.order(b, a)
    local prev = b.keepActor
    b.keepActor = a and a.mon
    local r1, r2 = oAct(b, a, ev, say, ...)
    b.keepActor = prev
    return r1, r2
  end
  R.hurt = function(b, m, d, ev, ...)
    if b and m and b.keepActor == m and (d or 0) >= (m.hp or 0) and M.held(m) then
      d = m.hp - 1
      M.stats.held = M.stats.held + 1
    end
    return oHurt(b, m, d, ev, ...)
  end
end
function M.install(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._shadowKeep then return R end
  R._shadowKeep = true
  local oTurn = R.turn
  R.turn = function(b, actions, ...)
    late(R)
    for _, a in ipairs(actions or {}) do M.order(b, a) end
    return oTurn(b, actions, ...)
  end
  return R
end
return M
