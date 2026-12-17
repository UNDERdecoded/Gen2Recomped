-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A MOVE'S EFFECT CLASS (fx round 5), from start.dol. 0x8020955C calls two functions per hit of each target -
-- move fields 0x20 / 0x21 of the getter 0x8011BEB4, i.e. the 0x14-byte rows at 0x8035C430 indexed by the MOVE
-- NUMBER (+0x0C / +0x10; round 1 called it "the effect id": the moves of each class show it is the number -
-- every multi-hit move shares one class, every two-turn move another). Imported per move by Fx4Import v2
-- (`classes`). The first function of each class, read:
--   * 0x80211040 DEFAULT (216 moves): attacker's kind 1 (wait), then the defender's kind 2; a later target of
--     target kind 1 / 4 / 6: the defender's only (battle/fx/MoveFx1 + Spread4).
--   * 0x80210B08 MULTI-HIT (DoubleSlap, Comet Punch, Double Kick, Fury Attack, Twineedle, Pin Missile, Spike
--     Cannon, Barrage, Fury Swipes, Bonemerang, Bone Rush, Beat Up, Arm Thrust, Bullet Seed, Icicle Spear, Rock
--     Blast) and 0x802103E8 TRIPLE KICK: the first hit as the default; every LATER HIT loads and starts only the
--     defender's kind 2 (no attacker's sequence) - Spread4 asks here.
--   * 0x80210EC8 TWO-TURN (Razor Wind, Fly, Solar Beam, Dig, Bide, Skull Bash, Sky Attack, Dive, Bounce): the
--     battle's charge byte (0x8038FF5A) != 1 -> the FIRST TURN: only the attacker's KIND 3 sequence (the
--     "_special" archive: flying up, digging, the beam's charge), started with no wait and no defender's
--     sequence; == 1 -> the SECOND TURN: as the default. The battlers' hide / show are the sequences' own
--     type-6 records (battle/fx/Place2).
--   * 0x80210E5C SELF (Swords Dance, Growth, Meditate, Agility, Double Team, Recover, Harden ...: 44 moves):
--     the attacker's kind 3, NO wait (the battle goes on under it).
--   * 0x8020FAC0 TARGET STATUS (Tail Whip, Leer, Growl, Kinesis, Glare, Scary Face ...: 22 moves): the
--     attacker's kind 1 on the first target only, NO wait, no defender's sequence.
--   * 0x80211164 NONE (Teleport, Mirror Move, Nature Power ...): a bare blr - no sequence.
-- The other 25 classes (drains, Self-Destruct, Transform, Substitute, Spikes, Rollout ...) are not read: they
-- keep the default order.
-- The port's battle rules (STORY) resolve a two-turn move in ONE turn: until they mark a charge turn (the
-- attack event's `charge` = true: first turn; false: second turn), the first turn's sequence plays before the
-- second turn's in that one event (RECONSTRUCTED compression - the game shows them a turn apart).

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.CLASS = { DEFAULT = 0x80211040, MULTI = 0x80210B08, TRIPLE = 0x802103E8, TWO_TURN = 0x80210EC8, SELF = 0x80210E5C,
  TARGET_STATUS = 0x8020FAC0, NONE = 0x80211164 }
M.NAMES = {}
for k, v in pairs(M.CLASS) do M.NAMES[v] = k end
M.stats = { charge = 0, compressed = 0, noWait = 0, none = 0, laterOnly = 0 }

-- the class's first function of a move (nil: an older cache - the default order)
function M.of(f, move)
  if not (f and move) then return nil end
  local D = require("src.colosseum.battle.fx.Cmd4").data(f)
  return D and D.classes and D.classes[move] or nil
end
function M.name(f, move) local c = M.of(f, move); return c and (M.NAMES[c] or ("0x%08X"):format(c)) or nil end

-- a later hit of this move plays only the defender's sequence (multi-hit / Triple Kick)
function M.laterHitDefenderOnly(f, move)
  local c = M.of(f, move)
  return c == M.CLASS.MULTI or c == M.CLASS.TRIPLE
end

-- the move's kind-3 sequence (archive id) when imported
function M.kind3(self, move)
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  local d = require("src.colosseum.battle.Wzx33").data(self.f)
  local D = SP.data(self.f)
  local row = MF.row(self, move)
  local r = row and d and d.moves and d.moves[row]
  local id = r and r.third and r.third[1]
  if id and D and D.seqs and D.seqs[id] then return id end
  return nil
end

local function drop(self, s)
  if not (s and self.fx1seqs) then return end
  for i = #self.fx1seqs, 1, -1 do if self.fx1seqs[i] == s then table.remove(self.fx1seqs, i) end end
end

local function shot(self, user, side, id, motion)
  local C = require("src.colosseum.battle.Cam36Battle")
  if C.OFF or not id then return end
  local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
  local seq = CD and CD.seqs and CD.seqs[id]
  if seq then pcall(C.start, self, user, side or 1, seq, motion) end
end

local function startSeq(self, id, actor, other)
  local s = SP.new(self, id, actor, other)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
  end
  return s
end

-- after MoveFx1 (and Spread4) handled an attack event: the class's own order
function M.onEvent(MF, self, e)
  if M.OFF or MF.OFF or e.t ~= "motion" then return end
  if not (e.motion == "attack" or e.motion == "special") then return end
  local mv = self.fx1move
  if not (mv and mv.mon == e.mon and e.fx1handled) then return end
  local c = M.of(self.f, mv.move)
  if not c then return end
  local user = self.actors and self.actors[e.mon]
  if c == M.CLASS.TWO_TURN then
    if e.charge == false then return end -- the second turn: the default order (MoveFx1 started it)
    local k3 = M.kind3(self, mv.move)
    if not (k3 and user) then return end
    local atk = e.fx1seq
    local tgt = e.targets and e.targets[1]
    drop(self, atk)
    local s = startSeq(self, k3, user, tgt and self.actors[tgt])
    if not s then return end
    do -- fx r6: the charge sequence's head motion word on the attacker (Fly's up, 0x801DC620)
      local ok, w = pcall(require("src.colosseum.battle.fx.Fx6").motionWord, user, s.def and s.def.kind)
      if ok and w then pcall(require("src.colosseum.battle.fx.SnagFx1").playMotion, self, user, w) end
    end
    shot(self, user, e.mon.side, k3, e.motion)
    if e.charge == true then
      -- the first turn: the charge alone, no wait, no defender's sequence
      e.fx1seq = nil
      self.fx1pend = nil
      M.stats.charge = M.stats.charge + 1
    else
      -- one-turn rules: the charge first, then the second turn's attack (held in eventDone)
      e.fx1seq = s
      e.fx5next = atk and atk.id and { id = atk.id, move = mv.move, user = user, tgt = tgt and self.actors[tgt], side = e.mon.side, motion = e.motion } or nil
      M.stats.compressed = M.stats.compressed + 1
    end
  elseif c == M.CLASS.SELF or c == M.CLASS.TARGET_STATUS then
    if e.fx1seq then e.fx1seq = nil; M.stats.noWait = M.stats.noWait + 1 end
    if c == M.CLASS.TARGET_STATUS then self.fx1pend = nil end
  elseif c == M.CLASS.NONE then
    drop(self, e.fx1seq)
    e.fx1seq = nil
    self.fx1pend = nil
    M.stats.none = M.stats.none + 1
  end
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  if MF._fxClass5 then return end
  MF._fxClass5 = true
  local o = MF.onEvent
  function MF.onEvent(self, e, ...)
    local r = o(self, e, ...)
    local ok, err = pcall(M.onEvent, MF, self, e)
    if not ok then M.lastError = tostring(err) end
    return r
  end
  -- the compressed two-turn move: when the charge has played out, the attack sequence starts (and is waited for)
  local oDone = BA.eventDone
  function BA:eventDone(e, dt)
    local done = oDone(self, e, dt)
    if done and e.fx5next and not M.OFF then
      local n = e.fx5next
      e.fx5next = nil
      local ok, s = pcall(startSeq, self, n.id, n.user, n.tgt)
      if ok and s then
        e.fx1seq = s
        -- the second turn's start: the move / kind for the effect scale, the head's motion on the attacker
        -- (as battle/fx/Fx2 does at an attack event)
        s.move, s.moveKind = n.move, 1
        local motion = s.def and s.def.kind
        do local ok, w = pcall(require("src.colosseum.battle.fx.Fx6").motionWord, n.user, motion); if ok then motion = w end end -- fx r6
        if motion and motion >= 1 and motion <= 15 then
          pcall(require("src.colosseum.battle.fx.SnagFx1").playMotion, self, n.user, motion)
        end
        shot(self, n.user, n.side, n.id, n.motion)
        return false
      end
    end
    return done
  end
end

return M
