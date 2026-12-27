-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE HEART GAUGE AND REVERSE MODE (round 7), from start.dol.
--
-- THE GAUGE (a party member's `heart`, in the Shadow deck's units: a snagged
-- POKeMON starts full - 0x8013F00C sets it to its DDPK row's gauge):
--   * the HEART ACTION 0x8013ED18 (mon, item, action): d = the action's base
--     change (Xd7Import's ACTIONS row, s8); action 2 (CALL) uses -3.0; action 5
--     (a share) is -1 x the whole gauge; action 4 (an item) needs a scent (item
--     kind 6) and multiplies by its value; then, for actions 0..4, the member's
--     NATURE row names a PAIR (pick 0 = none): d x num / den (a den of 0: no
--     change); the gauge gets d x 100 (0x8013EF0C: never below 0, 0x8013EF6C
--     truncates).
--   * who calls it: action 0 the battle's (0x80226148 -> 0x8013ED18(mon, 0, 0):
--     ported at every send-out of the player's Shadow POKeMON - RECONSTRUCTED
--     reading of its caller), action 1 the field's STEP callback 0x801ED174 (a
--     Shadow party member's step count + the steps >= 0x100 -> action 1, the
--     count back to 0; the step's length is not read: Colosseum's 7.0 units are
--     used, RECONSTRUCTED), action 2 the battle's CALL (0x8020F0D4).
--   * the HEART LEVEL 0x8013EBD0: p = 100 x gauge / max; >= 99.9 -> 0, >= 80 -> 1,
--     >= 60 -> 2, >= 40 -> 3, >= 20 -> 4, > 0 -> 5, 0 -> 6 (7 = not Shadow).
-- REVERSE MODE (0x802266F4 (mon, mode), status 0x3E):
--   * mode 0, after a POKeMON's move (0x80209C24): not in Reverse Mode already,
--     a Shadow POKeMON, rand % 100 < the chance 0x8013EAD4 = the 5 x 5 table
--     (Xd7Import.reverse) at [the heart level, clamped to 4][the Shadow row's
--     column, clamped to 4] -> REVERSE MODE, line 20450;
--   * mode 1, at the turn's end (0x802289B4): one in Reverse Mode shows line
--     20451;
--   * the CALL (0x8020F0D4): one in Reverse Mode comes to its senses (line 20435)
--     and gets heart action 2.
-- RECONSTRUCTED: the column is the DDPK row's +0x14 byte (the game reads the Shadow
-- save record's +0x40, filled from the deck: the copy is not read); Reverse Mode's
-- own harm (line 20489) and its end by itself (20439, mode 2) are not ported.

local M = {}

M.LINES = { ENTER = 20450, IS = 20451, CALLED = 20435 }
-- xdsnag4: ONLY THE PLAYER's SIDE enters Reverse Mode. FROM CODE: 0x802266F4 mode 0 returns early unless 0x80203F20(mon)
-- holds - 0x801F44B8(0, mon) finds the mon's trainer, 0x801FD2E0 (0x801FE2E8 -> 0x801FD36C) == 0 on it, i.e. the
-- player's side (RECONSTRUCTED name of that trainer test). The port tested every battler with a shadowId, and the foes'
-- Shadow POKeMON carry one (XdBattle's deck rows): a foe at a full gauge (level 0) rolled the table's level-0 chance (6 %
-- in column 3) after each of its moves. Also read there: status 8 (0x802025F0(mon, 8)) blocks it too (ported, xdsnag5: M.awake5).
-- XDSNAG4_REV=0 = before (any Shadow battler).
M.PLAYER_ONLY4 = true
do local e = os.getenv and os.getenv("XDSNAG4_REV"); if e == "0" then M.PLAYER_ONLY4 = false end end
-- (pure) may battler m of battle b enter Reverse Mode by side (the player's side = b.sides[1])
function M.sideOk4(b, m)
  if not M.PLAYER_ONLY4 then return true end
  for _, x in ipairs(b and b.sides and b.sides[1] and b.sides[1].party or {}) do if x == m then return true end end
  for _, x in ipairs(b and b.sides and b.sides[1] and b.sides[1].active or {}) do if x == m then return true end end
  return false
end
-- xdsnag5: STATUS 8 = SLEEP. 0x802266F4 mode 0 also returns when 0x802025F0(mon, 8) holds; the shared battle engine's
-- status 8 is sleep (Colosseum's Hyper Mode entry 0x8022EDEC tests the same "not asleep (status 8)", and its mode 2 clears
-- "sleep (8)" - src/colosseum/battle/Hyper45.lua), so an asleep Shadow POKeMON's turn ("fast asleep") never rolls the table.
-- RECONSTRUCTED: the status-number mapping is Colosseum's (same engine); XD's own status table not re-read. XDSNAG5_REV=0 = before.
M.SLEEP5 = true
do local e = os.getenv and os.getenv("XDSNAG5_REV"); if e == "0" then M.SLEEP5 = false end end
-- (pure) may battler m roll Reverse Mode by status (not asleep)
function M.awake5(m)
  if not M.SLEEP5 then return true end
  return not (m and m.status == "slp")
end
M.STEP_UNITS = 7.0  -- xd9: READ - 0x8014F918 adds the move to an accumulator and fires a step each 7.0 units (r2 - 0x61C4)
M.STEPS = 0x100     -- 0x801ED174: steps >= 0x100 -> action 1
M.stats = { actions = 0, entries = 0, calls = 0, steps = 0 }

function M.doc(cache)
  if M._doc == nil then M._doc = require("src.xd.Xd7Import").load(cache) or false end
  return M._doc or nil
end

-- the heart level (pure)
function M.level(cur, max)
  if not max then return 7 end
  if max <= 0 then max = 1 end
  local p = 100 * (cur or 0) / max
  if p >= 99.9 then return 0 elseif p >= 80 then return 1 elseif p >= 60 then return 2
  elseif p >= 40 then return 3 elseif p >= 20 then return 4 elseif p > 0 then return 5 end
  return 6
end

-- the change of one heart action (pure): heart = the tables (Xd7Import.heart)
function M.change(heart, nature, action, cur, itemValue)
  if not heart then return 0 end
  local d = heart.actions and heart.actions[action] or 0
  if action == 2 then d = -3.0 end
  if action == 4 then if not itemValue then return 0 end; d = d * itemValue end
  if action == 5 then return -(cur or 0) end
  local row = heart.natures and heart.natures[nature or 0]
  local pick = row and action >= 0 and action <= 4 and row[action + 1] or 0
  if pick ~= 0 then
    local pr = heart.pairs and heart.pairs[pick]
    if not pr or (pr[2] or 0) == 0 then return 0 end
    d = d * pr[1] / pr[2]
  end
  return d * 100
end

-- apply an action to a party member (mem.heart / mem.heartMax)
function M.act(cache, mem, action, itemValue)
  if not (mem and mem.shadow and mem.heart) then return 0 end
  local doc = M.doc(cache)
  local d = M.change(doc and doc.heart, mem.nature, action, mem.heart, itemValue)
  mem.heart = math.max(0, math.floor(mem.heart + d)) -- 0x8013EF0C / 0x8013EF6C (truncation)
  M.stats.actions = M.stats.actions + 1
  return d
end

-- the Shadow row of a member / battle mon
function M.shadowRow(f, id)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  local dark = ok and d and d.xd and d.xd.decks and d.xd.decks.DarkPokemon
  return dark and dark.shadow and dark.shadow[id] or nil
end

-- ---- the field's steps (action 1) -----------------------------------------------------------
function M.step(scripts, dist)
  local st = scripts and scripts.state
  if not (st and dist and dist > 0 and dist < 50) then return end
  scripts.walk7 = (scripts.walk7 or 0) + dist
  while scripts.walk7 >= M.STEP_UNITS do
    scripts.walk7 = scripts.walk7 - M.STEP_UNITS
    M.stats.steps = M.stats.steps + 1
    for _, mem in ipairs(st.party or {}) do
      if mem.shadow and mem.heart and mem.heart > 0 then
        mem.steps7 = (mem.steps7 or 0) + 1
        if mem.steps7 >= M.STEPS then mem.steps7 = 0; M.act(scripts.f.cache, mem, 1); st.dirty = true end
      end
    end
  end
end

-- xd9: REVERSE MODE's harm, READ: the turn's end (0x802280F8, status 0x3E set) takes
-- 0x80140710 (mon, 0x10) = max(1, 0x801493F0 (mon) / 16) - that value taken as the maximum
-- HP (RECONSTRUCTED name) - adds rand % 3 and takes 1 (at least 1) and runs battle sequence
-- 0x804174DF with it as the amount. No natural end: 0x802266F4's mode 2 (a 1 / 256 chance,
-- line 0x4FD7) has no caller (only modes 0 at 0x80209C24 and 1 at 0x802289B4): Reverse Mode
-- ends by the CALL (the lab's line 40100 says the same). (pure: r3 = rand % 3)
function M.reverseHurt(max, r3)
  local q = math.max(1, math.floor((max or 1) / 16))
  return math.max(1, q + (r3 or 1) - 1)
end

-- ---- battles ---------------------------------------------------------------------------------
local function memberOf(m) return m and m.src and m.src.member end

-- (pure) the POKeMON a turn's events switched in for a fainted one (the rules' KO replacements, checkEnd's "switch"
-- events; a chosen switch's POKeMON was out at the turn's end and still takes it): the turn end's
-- Reverse Mode self-harm skips them - the game runs the turn's end (0x802280F8) before the replacement is sent out
-- (0x80213E94's order); the port's rules put it in at once, so a 1 HP Shadow replacement fainted unseen before its
-- own send-out and the KO page opened on a fainted POKeMON (round 23: the harness's 60000-frame stall at Zook) -- xd20 (r23 story)
function M.cameIn(ev)
  local out = {}
  for _, e in ipairs(ev or {}) do if e.t == "switch" and e.mon and e.out and (e.out.hp or 0) <= 0 then out[e.mon] = true end end
  return out
end

function M.install()
  if M.installed then return end
  M.installed = true
  local R = require("src.colosseum.battle.BattleRules")
  local oAct = R.act
  -- mode 0: after the move
  R.act = function(b, a, ev, say)
    local r = oAct(b, a, ev, say)
    local x = b.xd7
    local m = a and a.mon
    if x and m and m.shadowId and R.alive(m) and not m.reverse7 and M.sideOk4(b, m) and M.awake5(m) then -- xdsnag4: the player's side only; xdsnag5: not asleep
      local mem = memberOf(m)
      local cur, max = (mem and mem.heart) or m.heartPts, (mem and mem.heartMax) or m.heartMax
      local row = x.rows and x.rows[m.shadowId]
      local lv = M.level(cur, max or (row and row.gauge))
      local c = require("src.xd.Xd7Import").reverseChance(x.reverse, lv, row and row.rev or 0)
      if c > 0 and b.rand(100) < c then
        m.reverse7 = true
        if mem then mem.reverse = true end
        M.stats.entries = M.stats.entries + 1
        ev[#ev + 1] = { t = "msg", id = M.LINES.ENTER, vars = { [0x0F] = m } }
      end
    end
    return r
  end
  -- mode 1: the turn's end
  local oTurn = R.turn
  R.turn = function(b, actions)
    local ev = oTurn(b, actions)
    if b.xd7 and not b.over then
      local cameIn = M.cameIn(ev) -- xd20 (r23 story): a KO's replacement the rules put in this turn was not out at the turn's end
      for k = 1, 2 do
        for _, m in ipairs(b.sides[k].active) do
          if m.reverse7 and R.alive(m) and not cameIn[m] then
            R.hurt(b, m, M.reverseHurt(m.max, b.rand(3)), ev, true) -- xd9: the turn end's self-harm (0x802280F8, before 0x802289B4's line)
            if m.hp > 0 then ev[#ev + 1] = { t = "msg", id = M.LINES.IS, vars = { [0x0F] = m } } else R.fainted(m, ev) end
          end
        end
      end
    end
    if b.xd7 and not b.over and R.checkEnd then R.checkEnd(b, ev) end -- xd9: a self-harm can end the battle
    return ev
  end
  -- the CALL: out of Reverse Mode, heart action 2
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB and B19.doCall then
    local oCall = B19.doCall
    B19.doCall = function(self, ch, ev)
      local m = ch and ch.mon
      if self.b and self.b.xd7 and m and m.reverse7 then
        ev[#ev + 1] = { t = "msg", id = 30468, vars = { [0x13] = "WES", [0x0F] = m } }
        m.reverse7 = nil
        local mem = memberOf(m)
        if mem then mem.reverse = nil; M.act(self.f.cache, mem, 2) end
        M.stats.calls = M.stats.calls + 1
        ev[#ev + 1] = { t = "msg", id = M.LINES.CALLED, vars = { [0x0F] = m } }
        return
      end
      return oCall(self, ch, ev)
    end
  end
end

-- a battle starts (XdBattle.new): the data the rules read, the send-outs' action 0
function M.attach(battle)
  M.install()
  local f = battle.f
  local doc = M.doc(f.cache)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  local dark = ok and d and d.xd and d.xd.decks and d.xd.decks.DarkPokemon
  battle.b.xd7 = { reverse = doc and doc.reverse, rows = dark and dark.shadow or {} }
  for _, m in ipairs(battle.b.sides[1].party or {}) do
    local mem = memberOf(m)
    if mem and mem.shadow and not mem.purified then -- xd9: a purified POKeMON is no Shadow in battle
      m.shadowId = mem.shadow
      if not mem.heartMax then local row = dark and dark.shadow and dark.shadow[mem.shadow]; mem.heartMax = row and row.gauge or mem.heart end
      m.reverse7 = mem.reverse
    end
  end
  -- action 0 at each send-out (the battle's first and every switch-in)
  for _, m in ipairs(battle.b.sides[1].active or {}) do
    local mem = memberOf(m)
    if mem and mem.shadow and not mem.purified then M.act(f.cache, mem, 0) end -- xd9
  end
end

return M
