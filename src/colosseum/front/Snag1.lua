-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SNAG / CATCH SEQUENCE (front round 1, user bug c): the ball throw from
-- the Snag Machine, the ball landing on the POKeMON, the shakes and the
-- snatch (or the break-out) as the game's own battle sequences.
--
-- What the disc / start.dol give (FORMATS "Battle sequences by event", read
-- in rounds 37 and front 1): each ball kind has a 0x30-byte row (0x80367AF0,
-- by the ball's index, the item's +0x1E; row 0 = POKe BALL) naming kind-4
-- sequences: throw, snag ATTACK (Wes's Snag Machine throw), ball LAND (the
-- ball hits and takes the POKeMON in), MISS, POKE OUT (it breaks free),
-- SHAKE, SNATCHED (the click) - wzx_snatch_attack_<ball>,
-- wzx_snatch_ball_land_<ball>, wzx_snatch_shake_<ball>, wzx_snatch_snatch,
-- wzx_snatch_poke_out (front/Front1Import's `balls`). The snag code
-- (0x801FBAD4 / 0x802087C0) starts them; its exact order and waits are NOT
-- read: the port plays ATTACK on Wes, LAND on the POKeMON (hidden after it),
-- SHAKE once per shake the catch formula gave, then SNATCHED (caught) or POKE
-- OUT (the POKeMON shows again) - round 1's reconstructed order; round 2 reads it from code (M.steps). Each sequence's camera
-- runs through Cam36Battle (its particles / models are the FX agent's; when
-- battle/fx is installed it sees the same events). Every step waits at most
-- M.CAP seconds (logged when it gives up).

local M = {}
M.CAP = 4
M.stats = { throws = 0, steps = 0, gaveUp = 0, missing = 0 }

local function ballRow(self, item)
  local f = self.f
  local doc = f and f.cache and require("src.colosseum.front.Front1Import").load(f.cache)
  if not (doc and doc.balls) then return nil end
  local idx
  pcall(function()
    local s = f.scripts and f.scripts.shop
    local items = s and s.items and s:items()
    idx = require("src.colosseum.battle.Catch40").ballIndex(items and items.items, item)
  end)
  return doc.balls[idx or 0] or doc.balls[0]
end

-- pure: the steps for a throw: caught (bool), shakes (0..3)
-- ROUND 2, FROM CODE (0x80213E94 -> 0x801FBAD4 (the thrower, kind 0x12 = the row's +0x18 ATTACK; event 0x57 =
-- wzx_noeffect_damage) and 0x802087C0 (the target)): n = the checks passed (0..4, 4 = caught);
--   ATTACK on the thrower, waited;
--   SNATCH (+0x2C, wzx_snatch_snatch) waited, ball LAND (+0x1C) waited, SHAKE (+0x28) waited max(1, min(3, n))
--   times (the loop shakes once even at n = 0), then when n < 4 MISS (+0x20, the ball bursts) waited;
--   n < 4: POKE OUT (+0x24) started with the break-out line (table 0x80279E1C by n), waited;
--   n = 4: event 0x57 on the thrower with the caught line 0x771F and fanfare 0x3F6, waited.
M.AFTER_CAUGHT = 1473 -- event 0x57's archive (event table 0x803727C8): wzx_noeffect_damage
M.FANFARE = 0x3F6
function M.steps(row, caught, shakes)
  if not row then return {} end
  local out = {}
  local function add(name, who, extra, seq)
    local id = seq or row[name]
    if id then local e = { t = "snagseq", seq = id, who = who, step = name }; for k, v in pairs(extra or {}) do e[k] = v end; out[#out + 1] = e end
  end
  local n = caught and 4 or math.max(0, math.min(3, shakes or 0))
  add("attack", "trainer")
  add("snatched", "mon")
  add("land", "mon", { hideAfter = true })
  for _ = 1, math.max(1, math.min(3, n)) do add("shake", "mon") end
  if n < 4 then
    add("miss", "mon")
    add("pokeOut", "mon", { showAt = true })
  else
    add("caught", "trainer", { sound = M.FANFARE }, M.AFTER_CAUGHT)
  end
  return out
end

function M.install()
  local B19 = require("src.colosseum.battle.Battle19")
  local BA = require("src.colosseum.battle.BattleApp")
  if B19._front1Snag then return end
  B19._front1Snag = true
  local oBall = B19.doBall
  B19.doBall = function(self, ch, ev)
    local n0 = #ev
    local r = oBall(self, ch, ev)
    local m = ch.target
    -- the throw's events: the "damage" motion stands for the old picture; find the result
    local dmg, caught, shakes
    for i = n0 + 1, #ev do
      local e = ev[i]
      if e.t == "motion" and e.mon == m and e.motion == "damage" and not dmg then dmg = i end
      if e.t == "faint" and e.caught then caught = true end
      if e.t == "msg" then
        for k, id in ipairs(B19.TEXT.ALMOST or {}) do if e.id == id then shakes = k - 1 end end
      end
    end
    if not dmg then return r end
    local steps = M.steps(ballRow(self, ch.item), caught, caught and 3 or shakes)
    if #steps == 0 then M.stats.missing = M.stats.missing + 1; return r end
    M.stats.throws = M.stats.throws + 1
    table.remove(ev, dmg)
    for k, e in ipairs(steps) do e.mon = m; table.insert(ev, dmg + k - 1, e) end
    return r
  end
  local oNext, oDone = BA.next, BA.eventDone
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "snagseq" then
      M.stats.steps = M.stats.steps + 1
      local a = e.who == "trainer" and self.trainers and self.trainers[1] or self.actors[e.mon]
      if e.showAt and self.actors[e.mon] then self.actors[e.mon].hidden = false; self.actors[e.mon].fade = 1 end
      if e.sound then pcall(function() require("src.colosseum.ColosseumAudio").play(e.sound, self.f and self.f.cache) end) end -- round 2: the caught fanfare (0x3F6)
      local Cam = require("src.colosseum.battle.BattleCam36")
      local D = Cam.data(self.f)
      local seq = D and D.seqs and D.seqs[e.seq]
      if a and seq then
        pcall(require("src.colosseum.battle.Cam36Battle").start, self, a, e.who == "trainer" and 1 or 2, seq, e.who == "trainer" and "idle" or "idle")
        e.live = true
      end
    end
    return r
  end
  BA.eventDone = function(self, e, dt)
    if e and e.t == "snagseq" then
      local age = self.t - (e.t0 or self.t)
      local done = (e.live and age > 0.25 and not self.cam36active) or (not e.live and age > 0.6)
      if age > M.CAP then
        done = true; M.stats.gaveUp = M.stats.gaveUp + 1
        pcall(function() require("src.core.Logger").info("colosseum snag step %s gave up after %.1f s", tostring(e.step), age) end)
      end
      if done and e.hideAfter and self.actors[e.mon] then self.actors[e.mon].hidden = true end
      return done
    end
    return oDone(self, e, dt)
  end
end

return M
