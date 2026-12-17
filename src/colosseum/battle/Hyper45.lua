-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45: HYPER MODE, CALL AND THE SEND-OUT HEART DROP AS start.dol DOES THEM
-- (user request), over battle/Battle20 (wrapped, not edited). Installed by field/Round45.
--
-- READ IN start.dol (USA); the battle script commands follow Emerald's numbering
-- (0x8027A00C: 0x04 critcalc 0x80227DB8, 0x4E switch-in animation 0x8021F458,
-- 0x52 switch-in effects 0x8021EF24):
--   * SEND-OUT (0x8022E6F0, from the intro 0x8020C108 and switch-in effects): a
--     player's Shadow POKeMON whose member flag 0xD1 is clear gets heart action 0
--     (-1 point x the nature's pair: a few percent of the gauge) and the flag is
--     set. The flag is cleared again by 0x80206C94, which the switch-in
--     animation (0x8021F458) runs on the side's slot record: so EVERY send-out
--     (the battle's start, a switch, a replacement after a faint) drops the gauge
--     once. Round 20 dropped it once a battle.
--   * ENTERING (0x8022EDEC mode 0, inside the move canceller 0x8022F2F8, i.e.
--     BEFORE the move runs): a player's Shadow POKeMON not in Hyper Mode (status
--     0x3E) and not asleep (status 8), battle flag 0x31 set; r = rand % 100 is
--     drawn, then: r < the nature's chance for its heart level (0x8011F6D8: row
--     +0x18 + level) AND the move about to be used is SHADOW RUSH (0x164) ->
--     Hyper Mode, sequence kind 1 (effect 0x88) on it, line 30491; the move then
--     goes on (canceller result 2). Round 20 rolled AFTER the move.
--   * IT COMES TO ITS SENSES BY ITSELF (mode 2, same canceller, every action of a
--     POKeMON in Hyper Mode): (rand & 0xFF) == 0 -> Hyper Mode, sleep (8) and
--     status 0x17 cleared, line 30494; the action goes on as ordered.
--   * THE END-OF-TURN LINE (mode 1, from the end-of-turn handler 0x80230568): a
--     POKeMON in Hyper Mode shows sequence kind 2 (effect 0x57) and line 30492.
--   * THE DISOBEDIENCE (0x8022A6C8, order not SHADOW RUSH): r = rand % 100 against
--     the nature's eight chances added up (row +0x0B..): 1 a random move of its
--     own (slots with PP, not 0x163 / 0x165, not disabled) on a target the code
--     picks, 2 / 3 attacked the trainer / partner (lines + trainer motions only),
--     4 hurt itself (0x80232110: power 40), 5 nothing (30480), 6 30481 when it
--     holds an item else 30482, 7 30483 (returned to its BALL and came back:
--     the recall + send-out sequences, no switch), 8 30484; past the sum: obeys.
--     Round 20 had 6 = 30482 always and 7 = 30484.
--   * CRITICAL HITS (critcalc 0x80227DB8): a missed critical roll gets a second
--     one for SHADOW RUSH used in Hyper Mode: rand % 100 < 90 -> critical.
--   * CALL (0x80212D6C): "WES called X!" (30468), "X!" (30469), then by case:
--     Shadow + Hyper Mode: rand % 100 < the nature's CALL chance for its heart
--     level (row +0x1F + level, Round45Import) -> 30471 (Hyper Mode off, heart
--     action 2, wakes it if asleep); else 30472, and an asleep one wakes when
--     rand % 100 < chance / 2. Shadow, not in Hyper Mode: asleep -> 30470 and it
--     wakes, else 30493. Not Shadow: asleep -> 30470 and wakes, else 30473.
--     Statuses 0x2E / 0x15 / 0x28 are cleared by every CALL (not in the port's
--     statuses: not ported). Round 20 only handled Hyper Mode (always cured).
--   * Hyper Mode is the MEMBER's flag (0x80121ADC(member, 0x3E)): it stays after
--     the battle (the scents 0x80022B3C and the Day Care clear it); a faint
--     (command 0x1B area 0x80223F1C) or a snag clears it. Round 20 ended it with
--     the battle.
-- RECONSTRUCTED: the canceller's earlier cases (paralysis, confusion) are not
-- placed before the entry roll; outcome 1's target is a random standing foe;
-- outcomes 2 / 3 / 7's trainer motions are not played (their lines are).
--
-- No game data here.

local R = require("src.colosseum.battle.BattleRules")
local B20 = require("src.colosseum.Battle20Import")

local M = {}
M.ENABLED = true
M.SHADOW_RUSH, M.HIDDEN, M.EXCLUDED = 0x164, 0x165, 0x163
M.TEXT = { ENTER = 30491, IS = 30492, SENSES_SELF = 30494, CALLED = 30468, NAME = 30469, EAGER = 30470, CAME_TO = 30471,
  IGNORING = 30472, NOT_LISTENING = 30473, FAILED = 30493,
  OUT = { 30476, 30477, 30478, 30479, 30480, false, 30483, 30484 }, ITEM_NO_HOW = 30481, ITEM_NONE = 30482 }
M.CRIT_HYPER = 90
M.stats = { sendOuts = 0, entries = 0, rolls = 0, selfEnds = 0, reminders = 0, outcomes = {}, crits = 0, calls = 0, callOk = 0, wakes = 0, seqs = 0 }

local function doc(f)
  if not f then return nil end
  if f._r45 == nil then f._r45 = require("src.colosseum.Round45Import").load(f.cache) or false end
  return f._r45 or nil
end

-- pure: the CALL result. returns line, cameTo (bool), wake (bool), draws used
function M.callRule(shadow, hyper, asleep, chance, rand)
  if shadow then
    if hyper then
      if rand(100) < chance then return M.TEXT.CAME_TO, true, asleep end
      local wake = asleep and rand(100) < math.floor(chance / 2) % 128
      return M.TEXT.IGNORING, false, wake and true or false
    end
    if asleep then return M.TEXT.EAGER, false, true end
    return M.TEXT.FAILED, false, false
  end
  if asleep then return M.TEXT.EAGER, false, true end
  return M.TEXT.NOT_LISTENING, false, false
end

-- pure: outcome k (1..8) or nil (obeys) for r (0..99) and the nature's eight chances
function M.outcome(nat, r)
  local acc = 0
  for i = 1, 8 do
    acc = acc + ((nat and nat.hyper and nat.hyper[i]) or 0)
    if r < acc then return i end
  end
  return nil
end

-- the sequence for 0x80208404's kind on a battler (through the FX player as the Shadow reveal does)
function M.seq(self, m, kind)
  local d = doc(self.f)
  local id = d and d.hyperSeq and d.hyperSeq[kind]
  local a = self.actors and self.actors[m]
  if not (id and a) then return false end
  local okR, SR = pcall(require, "src.colosseum.battle.ShadowReveal")
  local ok = okR and SR.fx and SR.fx(self, id, a)
  if ok then M.stats.seqs = M.stats.seqs + 1 end
  return ok
end

local function isShadow(m) return m and m.heartPts and m.side == 1 end
local function asleep(m) return m.status == "slp" end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local B20R = require("src.colosseum.battle.Battle20")
  if not okB or not BA._r20 or not R._r20 then return end
  M.installed = true
  local B19 = require("src.colosseum.battle.Battle19")

  -- ---- the rules (BattleRules is pure: the app's events come back through ev) ----
  local oAct = R.act
  R.act = function(b, a, ev, say)
    local m = a.mon
    local slot = m and m.moves and m.moves[a.move]
    local isRush = slot and slot.id == M.SHADOW_RUSH
    local h = b.hyper20
    if not (h and m and m.side == 1 and m.heartPts and R.alive(m)) then return oAct(b, a, ev, say) end
    -- mode 2: in Hyper Mode, every action first: 1 in 256 it comes to its senses
    if m.hyper then
      if b.rand(256) == 0 then
        m.hyper = nil
        if m.status == "slp" then m.status, m.sleep = nil, nil; ev[#ev + 1] = { t = "status", mon = m } end
        ev[#ev + 1] = { t = "hyper20", mon = m, on = false }
        ev[#ev + 1] = { t = "msg", id = M.TEXT.SENSES_SELF, vars = { [0x0F] = m } }
        M.stats.selfEnds = M.stats.selfEnds + 1
      end
      return oAct(b, a, ev, say)
    end
    -- mode 0: before the move, the roll; SHADOW RUSH enters Hyper Mode, the move then runs
    local sleeping = m.status == "slp" and (m.sleep or 1) > 1
    if not sleeping and m.status ~= "frz" then
      M.stats.rolls = M.stats.rolls + 1
      local r = b.rand(100)
      local nat = h.nature(m)
      local c = nat and nat.enter and nat.enter[B20R.heartLevel(m)] or 0
      if r < c and isRush then
        m.hyper = true
        M.stats.entries = M.stats.entries + 1
        ev[#ev + 1] = { t = "hyper20", mon = m, on = true, kind = 1 }
        ev[#ev + 1] = { t = "msg", id = M.TEXT.ENTER, vars = { [0x0F] = m } }
      end
    end
    -- Battle20's own after-move roll is kept off (the roll above is the game's)
    b.hyper20 = nil
    local ok, e = pcall(oAct, b, a, ev, say)
    b.hyper20 = h
    if not ok then error(e, 0) end
  end

  -- outcomes: replace Battle20's hyperTurn (lines 6 / 7, the move pool, obeying past the sum)
  B20R.hyperTurn = function(b, a, ev, say, inner)
    local m = a.mon
    local h = b.hyper20
    local k = M.outcome(h.nature(m), b.rand(100))
    M.stats.outcomes[k or 0] = (M.stats.outcomes[k or 0] or 0) + 1
    if not k then
      local hy = m.hyper; m.hyper = nil; oAct(b, a, ev, say); m.hyper = hy; return
    end
    if k == 1 then
      local can = {}
      for i, s in ipairs(m.moves) do if s.pp > 0 and s.id ~= M.HIDDEN and s.id ~= M.EXCLUDED and not s.hidden then can[#can + 1] = i end end
      if #can == 0 then say(M.TEXT.OUT[5], { [0x0F] = m }); return end
      local i = can[b.rand(#can) + 1]
      local mv = b.data.moves[m.moves[i].id]
      say(M.TEXT.OUT[1], { [0x0F] = m, [0x28] = { move = m.moves[i].id } })
      local tgt
      for _, x in ipairs(b.sides[R.foe(m.side)].active) do if R.alive(x) then tgt = x; if b.rand(2) == 0 then break end end end
      local hy = m.hyper
      m.hyper = nil
      oAct(b, { mon = m, move = i, target = tgt, mv = mv }, ev, say)
      if R.alive(m) then m.hyper = hy end
    elseif k == 4 then
      say(M.TEXT.OUT[4], { [0x0F] = m })
      local d = R.damage(b, m, m, { power = 40, type = B20R.SHADOW_TYPE, acc = 0 }, { roll = 100 })
      ev[#ev + 1] = { t = "motion", mon = m, motion = "damage" }
      R.hurt(b, m, d, ev)
    elseif k == 6 then
      say((m.item and m.item ~= 0) and M.TEXT.ITEM_NO_HOW or M.TEXT.ITEM_NONE, { [0x0F] = m })
    else
      say(M.TEXT.OUT[k], { [0x0F] = m, [0x13] = "WES" })
    end
  end

  -- critical hits: SHADOW RUSH in Hyper Mode gets a second roll (90 %)
  local oDamage = R.damage
  R.damage = function(b, att, def, mv, o)
    if o and o.crit == false and att and att.hyper == true and mv and mv.shadow and (mv.power or 0) > 0 and b and b.rand then
      if b.rand(100) < M.CRIT_HYPER then o.crit = true; M.stats.crits = M.stats.crits + 1 end
    end
    return oDamage(b, att, def, mv, o)
  end

  -- the end-of-turn line for every Hyper Mode member out (mode 1)
  local oTurn = R.turn
  R.turn = function(b, actions)
    local ev = oTurn(b, actions)
    if b.hyper20 and not b.over then
      for _, m in ipairs(b.sides[1].active) do
        if m.hyper and R.alive(m) then
          ev[#ev + 1] = { t = "hyper20", mon = m, on = true, kind = 2, remind = true }
          ev[#ev + 1] = { t = "msg", id = M.TEXT.IS, vars = { [0x0F] = m } }
          M.stats.reminders = M.stats.reminders + 1
        end
      end
    end
    return ev
  end

  -- CALL
  B19.doCall = function(self, ch, ev)
    local m = ch.mon
    if not m then return end
    M.stats.calls = M.stats.calls + 1
    ev[#ev + 1] = { t = "msg", id = M.TEXT.CALLED, vars = { [0x13] = "WES", [0x0F] = m } }
    ev[#ev + 1] = { t = "msg", id = M.TEXT.NAME, vars = { [0x0F] = m } }
    local shadow = m.heartPts ~= nil
    local chance = 0
    if shadow then
      local d = doc(self.f)
      local row = d and d.call and d.call[m.nature or 0]
      chance = row and row[B20R.heartLevel(m)] or 0
    end
    local line, cameTo, wake = M.callRule(shadow, m.hyper and true or false, asleep(m), chance, self.b.rand)
    if wake then m.status, m.sleep = nil, nil; ev[#ev + 1] = { t = "status", mon = m }; M.stats.wakes = M.stats.wakes + 1 end
    if cameTo then
      m.hyper = nil
      ev[#ev + 1] = { t = "hyper20", mon = m, on = false }
      M.stats.callOk = M.stats.callOk + 1
    end
    ev[#ev + 1] = { t = "msg", id = line, vars = { [0x0F] = m, [0x13] = "WES" } }
    if cameTo and m.side == 1 then B20R.heartChange(self, m, 2) end
  end

  -- a nature byte past 24 (0xFF on the Shadow rows: "not set") stored on snagged members made every
  -- nature lookup fail (Hyper Mode's entry chance 0, the heart pairs' default): the personality's
  -- nature instead (pid % 25, the Gen 3 rule; RECONSTRUCTED - the builder's 0xFF case is not read)
  local oNew = BA.new
  BA.new = function(f, battleId, opts)
    local self, err = oNew(f, battleId, opts)
    if self and self.b then
      for _, m in ipairs(self.b.sides[1].party) do
        local mem = m.src and m.src.member
        local n = mem and mem.nature
        if mem and (type(n) ~= "number" or n < 0 or n > 24) and type(mem.pid) == "number" then
          mem.nature = mem.pid % 25
          m.nature = mem.nature
          if m.src then m.src.nature = mem.nature end
          M.stats.natureFixes = (M.stats.natureFixes or 0) + 1
        end
      end
    end
    return self, err
  end

  -- send-outs: the member flag 0xD1 is cleared by every switch-in, so action 0 runs on each one;
  -- the Hyper Mode sequences; Hyper Mode kept on the member after the battle
  local oNext, oWriteBack = BA.next, BA.writeBack
  BA.next = function(self, ...)
    local e = self.queue and self.queue[1]
    if e and e.t == "switch" and e.side == 1 then
      if e.mon then
        e.mon.sent20 = nil
        if e.mon.heartPts then
          M.stats.sendOuts = M.stats.sendOuts + 1
          M.lastSendOut = { name = e.mon.name, before = e.mon.heartCounter }
        end
      end
      if e.out then e.out.sent20 = nil end
    end
    local r = oNext(self, ...)
    local c = self.cur
    if c and c.t == "switch" and c.side == 1 and c.mon and M.lastSendOut and M.lastSendOut.name == c.mon.name then
      M.lastSendOut.after = c.mon.heartCounter
    end
    if c and c.t == "hyper20" and c.mon then
      if c.on then pcall(M.seq, self, c.mon, c.kind or 1) end
    end
    return r
  end
  BA.writeBack = function(self)
    oWriteBack(self)
    for _, m in ipairs(self.b.sides[1].party) do
      local mem = m.src and m.src.member
      if mem and m.heartPts then mem.hyper = (m.hyper and R.alive(m)) and true or nil end
    end
  end
  -- a Shadow POKeMON sent at the battle's start: count it too (Battle20.setup ran before)
  local oSent = B20R.sentOut
  B20R.sentOut = function(self, m)
    local before = m and m.heartCounter
    oSent(self, m)
    if m and m.heartPts and before ~= m.heartCounter then
      M.stats.drops = (M.stats.drops or 0) + 1
      M.lastDrop = { name = m.name, before = before, after = m.heartCounter }
      M.dropLog = M.dropLog or {}
      if #M.dropLog < 60 then M.dropLog[#M.dropLog + 1] = M.lastDrop end
    end
  end
end

return M
