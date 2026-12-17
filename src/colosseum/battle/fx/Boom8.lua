-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SELF-DESTRUCT / EXPLOSION (move fx round 8, user bug "doesn't work properly"). From start.dol:
--   * THE BATTLE SCRIPT of effect 7 (the effect -> script table at 0x80379BFF, read by 0x80219FB8; the script at
--     0x8037613C): attackcanceler, attackstring, ppreduce, FAINTIFABILITYNOTDAMP (0x78 = 0x8021D090),
--     SETATKHPTOZERO (0x79 = 0x8021D010), waitstate; the attacker's animation (attackanimation, phase 0) is
--     played whether the move hit or not (a missed move goes through the "preserve the missed bit" call
--     0x803761D6 that plays it too); then for each target: movevaluescleanup, the damage, accuracycheck (a
--     miss: the miss line, no hit), attackanimation (phase 1: the DEFENDER's sequence), hitanimation, the HP
--     bar, the result lines, tryfaintmon (target); after the last target TRYFAINTMON (attacker) - the user
--     faints even when every target was missed / protected.
--   * 0x8021D090: an ability check over the field (0x801F349C(0, 6): DAMP) - found: the line "<holder>'s DAMP
--     prevents <user> from using <move>!" (string set 0x42, the script 0x803797BB) and nothing else (no
--     animation, no faint; the PP is already spent); not found: the attacker's HP box is set to 0 AT ONCE
--     (0x80011E68: the box's shown HP written, no drain) BEFORE the animation, then 0x8021D010 sets the HP 0.
--   * the damage (0x80232110 at 0x80232924): move field 9 (the effect) = 7 halves the defender's DEFENSE.
--   * the spread cut (0x80232AB4 / 0x80232C10): only target kind 4 (both foes) with two of them standing is
--     halved - SELF-DESTRUCT / EXPLOSION's kind 6 (every other POKeMON) is not (the port's rules halved every
--     move hitting more than one).
--   * the effect class (move rows 120 / 153 of 0x8035C430: 0x802107BC / 0x80210880): phase 0 loads the
--     attacker's kind 1 and the defender's kind 2 and starts the attacker's with NO wait (waitanimation 6 then
--     waits for the sequence's end marker, battle/fx/Fx8Import); phase 1 starts the defender's kind 2 (no wait)
--     at each hit target. The port's events already run that way (the attack event, then each target's damage
--     motion starting its sequence - battle/fx/MoveFx1 + Spread4).
-- RECONSTRUCTED: the DAMP holder's ability (a member's own ability, else the species' first ability, or its
-- second by the personality's low bit when it has one - the foes' own slot is not carried into battle);
-- a Hyper Mode "selfish" SELF-DESTRUCT (battle/Battle20's own call) is not covered.

local M = {}
M.OFF = false
M.EFFECT = 7       -- Gen 3's EFFECT_EXPLOSION (the move row's field 9)
M.DAMP = 6         -- the ability 0x8021D090 looks for
M.TEXT_DAMP = 30212 -- "<0x10>'s <0x1B> prevents <0x0F> from using <0x28>!"
M.ALL = 6          -- target kind: every other POKeMON
M.FOES = 4         -- target kind: both foes (the only kind the spread cut halves)
M.stats = { used = 0, damp = 0, faints = 0, instant = 0, halved = 0, spreadKept = 0 }

-- ---- the DAMP check --------------------------------------------------------------------------------------
M.summary = nil -- colosseum_summary.lua (species abilities), set at the battle's start (battle/fx/Fx8)
function M.abilityOf(m)
  if type(m.ability) == "number" then return m.ability end
  local mem = m.src and m.src.member
  if mem and type(mem.ability) == "number" then return mem.ability end
  local sp = M.summary and M.summary.species and m.species and M.summary.species[m.species]
  local a = sp and sp.a
  if not a then return nil end
  local pid = (mem and mem.pid) or (m.src and m.src.pid)
  if type(pid) == "number" and pid % 2 == 1 and (a[2] or 0) ~= 0 then return a[2] end
  return a[1]
end

function M.dampHolder(b)
  for k = 1, 2 do
    for _, x in ipairs(b.sides[k] and b.sides[k].active or {}) do
      if x.hp > 0 and M.abilityOf(x) == M.DAMP then return x end
    end
  end
  return nil
end

function M.abilityName(id)
  local S = M.summary
  local key = S and S.abilities and S.abilities[id]
  local s = key and M.common and M.common[key]
  if type(s) == "string" then return (s:gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
  return "DAMP"
end

-- ---- the rules -----------------------------------------------------------------------------------------
local function isBoom(mv) return mv and mv.effect == M.EFFECT end

-- the turn's events for one action, with the move's own steps around the port's R.act
function M.act(R, oAct, b, a, ev, say)
  local m = a.mon
  local mv = a.mv
  if M.OFF or not isBoom(mv) or not R.alive(m) then return oAct(b, a, ev, say) end
  local n0 = #ev
  local holder = M.dampHolder(b)
  if holder then
    -- the move is used (statuses before it, the "used" line, the PP), then DAMP stops it: the port's act runs
    -- with a stand-in that changes nothing ("But it failed!"), whose motion / line are then replaced
    local stand = {}
    for k, v in pairs(mv) do stand[k] = v end
    stand.power, stand.acc, stand.effect, stand.target = 0, 0, -M.EFFECT, 5
    a.mv = stand
    oAct(b, a, ev, say)
    a.mv = mv
    local used = false
    for i = #ev, n0 + 1, -1 do
      local e = ev[i]
      if e.t == "motion" and e.mon == m then table.remove(ev, i); used = true
      elseif e.t == "msg" and e.unported == -M.EFFECT then table.remove(ev, i) end
    end
    if used then
      local slot = m.moves[a.move]
      ev[#ev + 1] = { t = "msg", id = M.TEXT_DAMP, vars = { [0x10] = holder, [0x1B] = { name = M.abilityName(M.DAMP) }, [0x0F] = m,
        [0x28] = { move = slot and slot.id or 0 } } }
      M.stats.damp = M.stats.damp + 1
    end
    return
  end
  oAct(b, a, ev, say)
  -- was the move used (its attack motion)? asleep / frozen / flinched / paralysed / confused: nothing more
  local at
  for i = n0 + 1, #ev do
    local e = ev[i]
    if e.t == "motion" and e.mon == m and (e.motion == "attack" or e.motion == "special") then at = i; break end
  end
  if not at then return end
  M.stats.used = M.stats.used + 1
  if m.hp > 0 then
    -- faintifabilitynotdamp: the HP box to 0 at once, before the animation; setatkhptozero
    table.insert(ev, at, { t = "hp", mon = m, from = m.hp, to = 0, fx8instant = true })
    m.hp = 0
    M.stats.instant = M.stats.instant + 1
    -- tryfaintmon (attacker) after the last target
    R.fainted(m, ev)
    M.stats.faints = M.stats.faints + 1
  end
end

function M.wrapRules()
  local R = require("src.colosseum.battle.BattleRules")
  if R._fx8boom then return end
  R._fx8boom = true
  local oAct, oDamage, oTargets = R.act, R.damage, R.targets
  R.act = function(b, a, ev, say, ...)
    local ok, err = pcall(M.act, R, function(b2, a2, ev2, say2) return oAct(b2, a2, ev2, say2) end, b, a, ev, say)
    if not ok then M.lastError = tostring(err) end
  end
  R.damage = function(b, att, def, mv, o, ...)
    if M.OFF or not isBoom(mv) or not (def and def.stats) then return oDamage(b, att, def, mv, o, ...) end
    -- 0x80232924: the defender's defense halved for effect 7
    local cat = R.category(b, mv)
    local k = cat == R.SPECIAL and "spd" or "def"
    local keep = def.stats[k]
    def.stats[k] = math.max(1, math.floor(keep / 2))
    local ok, d, e, c = pcall(oDamage, b, att, def, mv, o, ...)
    def.stats[k] = keep
    if not ok then error(d, 0) end
    M.stats.halved = M.stats.halved + 1
    return d, e, c
  end
  R.targets = function(b, att, mv, chosen, ...)
    local out, spread = oTargets(b, att, mv, chosen, ...)
    -- 0x80232AB4: the cut is for target kind 4 only
    if not M.OFF and spread and mv and (mv.target or 0) == M.ALL then spread = false; M.stats.spreadKept = M.stats.spreadKept + 1 end
    return out, spread
  end
end

-- ---- the presentation: the instant HP box ----------------------------------------------------------------
function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  M.wrapRules()
  if BA._fx8boom then return end
  BA._fx8boom = true
  local oNext = BA.next
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    -- the HP box shows 0 at once (0x80011E68): one frame instead of the drain (battle/fx/KoOrder1's length)
    if e and e.t == "hp" and e.fx8instant and not M.OFF then e.fxDur = 1 / 60 end
    return r
  end
end

return M
