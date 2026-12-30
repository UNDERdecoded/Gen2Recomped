-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIX-CORE 1: THE USER'S BATTLE BUGS (installed last, so its wrappers are the outermost).
--
-- (c) THE FAINT -> PARTY CHOICE -> SEND-OUT FLOW. BattleRules runs a whole turn before the queue plays and puts the
--     next healthy POKeMON in a fainted one's slot itself (checkEnd: a "switch" event). Battle19 opened the party page
--     only AFTER that switch event had started - the rules' pick was already sent out (fx/SnagFx1 + fx/SendOut9 start
--     the ball run in the same next()) and the page's swap only hid that actor and put the chosen one in at the slot,
--     idle, with no ball, no camera and no HP box (fx/KoOrder1's roster still held the rules' pick); in a double KO
--     the second switch event still named the POKeMON the player had just chosen for the first slot (the same
--     POKeMON on both tiles). The game (0x80213E94's order, Battle19 notes): the fainted POKeMON leaves, the party
--     page asks, then the chosen one is sent out. Here the page opens BEFORE the switch event starts; the choice is
--     written into the rules (slot, active list) and into the event, a later switch event of the same turn that named
--     the chosen POKeMON gets the rules' first pick instead, and then the event plays normally (ball, camera, cry,
--     HP box at OPEN) for the chosen POKeMON. One battler per slot.
-- (a) THE EXTRA BALL. fx/Snag9 held each ball step's sequence (LAND, SHAKE, MISS) frozen at its end marker until the
--     snag's events were over, so the LAND ball stood still in the middle of the SHAKE ball (user report: a static
--     extra Poke Ball in the middle of the shaking one). A new ball step now lets go of the held ball steps of the
--     other kinds (the SHAKE ball still stays on the ground after the last shake, as Snag9 had it).
-- (b) THE TARGET'S HP BOX. The rules mark a caught POKeMON at once (m.caught) and SnagFx1 hides the actor after LAND;
--     Battle19's HP boxes leave out a hidden or caught battler, so the box went with the throw. The box now stays up
--     while the ball sequence plays and goes when the result is known (the caught step or the POKeMON's removal).
-- (d) TRANSFORM (Gen 3 effect 57). The rules said "But it failed!" (unported) while the move's effect played on the
--     user. Ported as Gen 3 (the engine Colosseum's battle code is): the user takes the target's species look, types,
--     stats but HP, stat stages, ability and moves (5 PP each); the line is the disc's fight text 30126 ("<user>
--     transformed into <target>!"); the user's battle model is swapped for the target's (a "transform" event after
--     the move's motion) and its HP box stays. Leaving the field or the battle's end undoes it (the party keeps its
--     own moves). RECONSTRUCTED: the swap's moment (after the move's motion; the effect's own model swap is not read).

local M = {}
M.ON = true
M.EFFECT_TRANSFORM = 57
M.TEXT_TRANSFORMED = 30126
M.stats = { koAsked = 0, koChosen = 0, koSwapped = 0, released = 0, boxesKept = 0, transforms = 0, restored = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }

local function R() return require("src.colosseum.battle.BattleRules") end
local function B19() return require("src.colosseum.battle.Battle19") end

-- ---- (c) the KO choice ----------------------------------------------------------------------------
-- pure: the slot / rules / queue rewrite when the player picks `m` for switch event `e` (side 1)
function M.applyChoice(b, queue, e, m)
  local old = e.mon
  if m == old then return false end
  local side = b.sides[1]
  local otherSlot
  for i, x in ipairs(side.active) do if x == m and i ~= e.slot then otherSlot = i end end
  side.active[e.slot] = m
  m.slot, m.side = e.slot, 1
  old.slot = nil
  e.mon = m
  -- the "Go! <mon>" line of this switch
  for _, q in ipairs(queue) do
    if q.t == "msg" and q.vars and q.vars[0x0D] == old then q.vars[0x0D] = m; break end
  end
  -- a later switch of the same turn (a double KO) that named the chosen POKeMON gets the rules' pick instead
  for qi, q in ipairs(queue) do
    if q ~= e and q.t == "switch" and q.side == 1 and q.mon == m then
      q.mon = old
      if otherSlot then side.active[otherSlot] = old end
      old.slot, old.side = q.slot, 1
      for k = qi + 1, #queue do
        local x = queue[k]
        if x.t == "msg" and x.vars and x.vars[0x0D] == m then x.vars[0x0D] = old; break end
      end
      M.stats.koSwapped = M.stats.koSwapped + 1
      break
    end
  end
  return true
end

local function koPending(self)
  local q = self.queue and self.queue[1]
  if not (q and q.t == "switch" and q.side == 1 and q.out and q.mon and not R().alive(q.out)) then return nil end
  if q.fc1Asked then return nil end
  if self.opts and self.opts.autoKo then return nil end
  return q
end

local function openKo(self, q)
  q.fc1Asked = true
  self.ko = { e = q, sel = 1, purpose = "ko", stage = "party", fc1 = true }
  local bench = B19().bench(self)
  self.ko = nil
  if #bench <= 1 then return false end
  self.phase = "ko19"
  self.ko = { e = q, sel = 1, purpose = "ko", stage = "party", fc1 = true }
  for i, m in ipairs(self.b.sides[1].party) do if m == q.mon then self.ko.sel = i end end
  M.stats.koAsked = M.stats.koAsked + 1
  return true
end

function M.koKey(self, key)
  local k = self.ko
  if not A[key] then
    if key == "escape" or key == "x" or key == "backspace" then return true end -- no cancel: a POKeMON must come out
    return B19().koKey(self, key) -- moving the hand (koKey only swaps on A)
  end
  local list = self.b.sides[1].party
  local m = list[k.sel]
  local ok = false
  for _, x in ipairs(B19().bench(self)) do if x == m then ok = true end end
  if not ok then return B19().koKey(self, key) end -- its own note ("already in battle" / "no energy")
  local e = k.e
  M.applyChoice(self.b, self.queue, e, m)
  M.stats.koChosen = M.stats.koChosen + 1
  self.ko = nil
  self.phase = "play"
  pcall(self.sound, self, self.WIN and self.WIN.CMD, "decide")
  return true
end

-- ---- (a) / (b) the snag pictures ------------------------------------------------------------------
local BALL_STEPS = { land = true, shake = true, miss = true }
function M.installSnag()
  local okS, S9 = pcall(require, "src.colosseum.battle.fx.Snag9")
  if okS and S9 and not S9._fc1 then
    S9._fc1 = true
    local oStep = S9.onStep
    S9.onStep = function(self, e, s, ...)
      local r = oStep(self, e, s, ...)
      if M.ON and e and BALL_STEPS[e.step] and s then
        for _, x in ipairs(self.fx1seqs or {}) do
          if x ~= s and x.snag9 and x.hold9 and not x.release9 and x.id ~= s.id then x.release9 = true; M.stats.released = M.stats.released + 1 end
        end
      end
      return r
    end
  end
end

-- ---- (d) transform --------------------------------------------------------------------------------
local function copyMoves(t)
  local o = {}
  for i, s in ipairs(t or {}) do o[i] = { id = s.id, pp = s.pp, max = s.max } end
  return o
end

function M.transform(m, d)
  if not m.fc1Orig then
    m.fc1Orig = { types = m.types, stats = m.stats, moves = m.moves, stages = m.stages, ability = m.ability, look = m.lookSpecies }
  end
  m.types = { d.types and d.types[1] or 0, d.types and d.types[2] or 0 }
  local st = { hp = m.stats and m.stats.hp }
  for _, k in ipairs({ "atk", "def", "spa", "spd", "spe" }) do st[k] = d.stats and d.stats[k] end
  m.stats = st
  local sg = {}
  for k, v in pairs(d.stages or {}) do sg[k] = v end
  m.stages = sg
  m.ability = d.ability
  local mv = {}
  for i, s in ipairs(d.moves or {}) do mv[i] = { id = s.id, pp = math.min(5, s.max or 5), max = math.min(5, s.max or 5) } end
  m.moves = mv
  m.lookSpecies = d.lookSpecies or d.species
  m.transformed = true
  M.stats.transforms = M.stats.transforms + 1
end

function M.restore(m)
  local o = m and m.fc1Orig
  if not o then return false end
  m.types, m.stats, m.moves, m.stages, m.ability, m.lookSpecies = o.types, o.stats, o.moves, o.stages, o.ability, o.look
  m.fc1Orig, m.transformed = nil, nil
  m.fc1Rebuild = true
  M.stats.restored = M.stats.restored + 1
  return true
end

function M.installRules()
  local RR = R()
  if RR._fc1 then return end
  RR._fc1 = true
  local oAct = RR.act
  RR.act = function(b, a, ev, say, ...)
    local n0 = #ev
    local r = oAct(b, a, ev, say, ...)
    if not M.ON then return r end
    local m = a and a.mon
    -- the rules' "But it failed!" for the unported transform: the target is the move's motion's first target
    for i = n0 + 1, #ev do
      local x = ev[i]
      if x.t == "msg" and x.unported == M.EFFECT_TRANSFORM then
        local d
        for j = i - 1, n0 + 1, -1 do local y = ev[j]; if y.t == "motion" and y.mon == m and y.targets then d = y.targets[1]; break end end
        if d and d ~= m and RR.alive(d) and not d.transformed then
          M.transform(m, d)
          table.remove(ev, i)
          table.insert(ev, i, { t = "transform", mon = m, into = d })
          table.insert(ev, i + 1, { t = "msg", id = M.TEXT_TRANSFORMED, vars = { [0x0F] = m, [0x0D] = d } })
        end
        break
      end
    end
    return r
  end
end

-- the battle model of the POKeMON it looks like (the target's species), at its own place
function M.rebuildActor(self, m)
  local old = self.actors[m]
  local sp = m.species
  if m.lookSpecies then m.species = m.lookSpecies end
  self.actors[m] = nil
  local ok, na = pcall(self.monActor, self, m, m.side or 1, m.slot or 1)
  m.species = sp
  if not (ok and na) then self.actors[m] = old; return nil end
  if old then
    na.x, na.z, na.facing = old.x, old.z, old.facing
    na.hidden = old.hidden
  end
  na.hidden, na.fade, na.fading = false, 1, nil
  pcall(self.play, self, na, "idle")
  return na
end

-- ---- install ---------------------------------------------------------------------------------------
function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  M.installSnag()
  M.installRules()
  pcall(function() local T2 = require("src.colosseum.battle.Turns2"); T2.install(); T2.installApp(BA) end) -- fixcore2: the multi-turn / stateful move effects
  pcall(function() local E3 = require("src.colosseum.battle.Effects3"); E3.install(); E3.installApp(BA) end) -- xdrules1: the not-ported status moves (SUBSTITUTE, CURSE, screens ...), a failed move plays no animation
  pcall(function() require("src.colosseum.render.gfx.GfxGuardFc1").install() end) -- fix-core 1: NEXT GEN on OpenGL ES (Battle Mode has no room)
  if BA._fc1 then return end
  BA._fc1 = true
  local oNext, oKey, oBoxes, oWriteBack = BA.next, BA.keypressed, BA.hpBoxes, BA.writeBack
  local B = B19()
  local oSwitch = B.doSwitch

  -- a player's switch takes a transformed POKeMON off the field: it is itself again
  if oSwitch and not B._fc1 then
    B._fc1 = true
    B.doSwitch = function(self, ch, ev, ...)
      local out = ch and ch.mon -- (Battle19.runTurn calls M.doSwitch through its module table)
      if M.ON and out and out.fc1Orig then M.restore(out) end
      return oSwitch(self, ch, ev, ...)
    end
  end

  function BA:next(...)
    if M.ON and self.ko and self.ko.fc1 then return end -- the party page is waiting for the player
    if M.ON and self.b then
      self.b.fc80Defer = true -- r80: Spikes on the player's KO pick wait for the choice (battle/KoSpike80)
      local q = koPending(self)
      if q and openKo(self, q) then self.cur = nil; return end
      pcall(require("src.colosseum.battle.KoSpike80").applyPending, self) -- r80: the chosen POKeMON takes the Spikes
      -- a POKeMON coming back after a transform is its own model again
      local q1 = self.queue and self.queue[1]
      if q1 and q1.t == "switch" and q1.mon and q1.mon.fc1Rebuild then q1.mon.fc1Rebuild = nil; self.actors[q1.mon] = nil end
    end
    local autoKo = self.opts and self.opts.autoKo
    local q1 = self.queue and self.queue[1]
    local chosen = M.ON and q1 and q1.fc1Asked
    if chosen and self.opts then self.opts.autoKo = true end -- Battle19's late page: the choice is made already
    local r = oNext(self, ...)
    if chosen and self.opts then self.opts.autoKo = autoKo end
    local e = self.cur
    if M.ON and e then
      if e.t == "transform" and e.mon then
        M.rebuildActor(self, e.mon)
        e.done = true
      elseif e.t == "snagseq" and e.mon then
        self.fc1SnagMon = e.mon
        if e.step == "caught" then self.fc1SnagMon = nil end
      elseif self.fc1SnagMon and (e.t == "faint" or (e.t ~= "msg" and e.t ~= "snagseq")) then
        self.fc1SnagMon = nil
      end
    end
    return r
  end

  function BA:keypressed(key, ...)
    if M.ON and self.phase == "ko19" and self.ko and self.ko.fc1 then return M.koKey(self, key) end
    return oKey(self, key, ...)
  end

  -- (b): the snag target's box stays while its ball sequence plays
  function BA:hpBoxes(W, ui, ...)
    local m = M.ON and self.fc1SnagMon
    local a = m and self.actors and self.actors[m]
    if not (m and a) then return oBoxes(self, W, ui, ...) end
    local hid, cau = a.hidden, m.caught
    a.hidden, m.caught = false, nil
    M.stats.boxesKept = M.stats.boxesKept + 1
    local ok, err = pcall(oBoxes, self, W, ui, ...)
    a.hidden, m.caught = hid, cau
    if not ok then error(err, 0) end
  end

  -- (d): the party keeps its own moves after a transform
  function BA:writeBack(...)
    for k = 1, 2 do
      for _, m in ipairs(self.b and self.b.sides[k] and self.b.sides[k].party or {}) do if m.fc1Orig then M.restore(m) end end
    end
    return oWriteBack(self, ...)
  end
end

return M
