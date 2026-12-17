-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CATCHING AND RUNNING in + wild battles (foundation round 3).
--
-- The port's battle only lets a ball hit a Shadow POKeMON (Battle19.doBall:
-- "It's not a Shadow POKeMON" otherwise). In a + WILD battle (PlusBattle sets
-- b.plusSpec.kind = "wild") a ball thrown at a non-Shadow POKeMON goes through
-- the SAME throw as a Snag: the whole doBall chain (Battle19's throw, Catch39 /
-- Catch40's catch formula from the code - ball index, TIMER / NEST / NET
-- situations, status bonus, the four shake checks - and front/Snag1's ball
-- sequences: Wes's throw, the ball landing, the shakes, the click or the break
-- out). For that one call the target carries a stand-in Shadow id whose row in
-- the in-memory Shadow table holds the SPECIES' catch rate (PlusImport, read
-- from the player's disc), and both are taken away again before the next
-- event, so the caught POKeMON joins as an ordinary POKeMON (shadow = nil):
-- party, or the PC box when six are along (Battle19.snagged -> box19 -> the
-- PC, field/Pc33) - all inside the + slot's files (PlusSave).
--   catch rate: PlusImport's species row value; a cache imported before round
--   3 has none -> the encounter entry's `catch`, else M.DEFAULT_RATE (logged).
--
-- RUN: B / Esc / Backspace / X at the first command, and the pad's own B and
-- BACK buttons (the battle maps pad B to the same key; BACK is added here).
-- The odds are the Gen 3 engine's rule (pokeemerald TryRunFromBattle):
-- escape when Wes's lead is at least as fast as the foe, else when
-- floor(speed x 128 / foe speed) + 30 x earlier tries > a random byte. The
-- Colosseum start.dol routine for this was NOT located (Colosseum has no wild
-- battles); this is the engine family's rule, not read from this disc's code.
-- A failed run spends the turn: the foe moves, the "can't escape" line first.
--
-- Bonding: a caught + POKeMON gets `plus = { caught = <room>, bond = 0 }` on its
-- party record (the Light system's Bond meter starts there, later rounds).

local M = {}
M.SENTINEL = 0x7F00        -- the stand-in Shadow id (above every disc row: ~90)
M.DEFAULT_RATE = 45
M.stats = { throws = 0, caught = 0, missed = 0, runs = 0, escaped = 0, blocked = 0, noRate = 0 }

-- ---- pure rules (tests) -------------------------------------------------------------------
-- Gen 3 run: (escaped, odds 0..255+) for Wes's speed, the foe's, the earlier tries; rand(n) -> 0..n-1
function M.runOdds(mySpeed, foeSpeed, tries)
  if (mySpeed or 0) >= (foeSpeed or 0) then return 256 end
  return math.floor((mySpeed or 0) * 128 / math.max(1, foeSpeed)) + 30 * (tries or 0)
end
function M.tryRun(mySpeed, foeSpeed, tries, rand)
  local odds = M.runOdds(mySpeed, foeSpeed, tries)
  if odds >= 256 then return true, odds end
  return odds > rand(256), odds
end

-- the catch rate of a species: PlusImport's table, the encounter's own, the default
function M.rateOf(cache, species, fallback)
  local doc = require("src.colosseum.plus.PlusImport").load(cache)
  local r = doc and doc.catch and doc.catch[species]
  if r then return r, "disc" end
  M.stats.noRate = M.stats.noRate + 1
  if type(fallback) == "number" then return fallback, "data" end
  return M.DEFAULT_RATE, "default"
end

-- ---- install (once, the first + wild battle) ------------------------------------------------
local function wild(self) return self and self.plusSpec and self.plusSpec.kind == "wild" end

function M.install()
  local B19 = require("src.colosseum.battle.Battle19")
  if B19._plusCatch then return end
  B19._plusCatch = true
  -- the outermost doBall: every earlier wrapper (Catch40's ball index, Snag1's sequences) runs inside
  local oBall = B19.doBall
  B19.doBall = function(self, ch, ev)
    local m = ch and ch.target
    if not (wild(self) and m and not m.shadowId) then return oBall(self, ch, ev) end
    local d = B19.data(self.f)
    if not (d and d.shadow) then return oBall(self, ch, ev) end
    local rate, src = M.rateOf(self.f and self.f.cache, m.species, self.plusSpec.catch and self.plusSpec.catch[m.species])
    local prev = d.shadow[M.SENTINEL]
    d.shadow[M.SENTINEL] = { rate = rate, species = m.species, plus = true }
    m.shadowId = M.SENTINEL
    M.stats.throws = M.stats.throws + 1
    M.last = { species = m.species, rate = rate, src = src, hp = m.hp, max = m.max, status = m.status }
    local n0 = #ev
    local ok, err = pcall(oBall, self, ch, ev)
    m.shadowId = nil
    d.shadow[M.SENTINEL] = prev
    if not ok then error(err, 0) end
    local caught = false
    for i = n0 + 1, #ev do if ev[i].t == "faint" and ev[i].caught then caught = true end end
    M.last.caught = caught
    if caught then M.stats.caught = M.stats.caught + 1; self.plusCaught = m else M.stats.missed = M.stats.missed + 1 end
  end
  -- the caught member: no Shadow id, the + bond record
  local oSnag = B19.snagged
  B19.snagged = function(self, m, item)
    local r = oSnag(self, m, item)
    if wild(self) and self.snaggedList then
      local mem = self.snaggedList[#self.snaggedList]
      if mem then
        mem.shadow = nil
        mem.plus = { caught = self.f and self.f.rec and self.f.rec.name or "?", bond = 0 }
        M.lastMember = mem
      end
    end
    return r
  end
end

-- ---- RUN with odds (called from PlusBattle's wild key handler) ------------------------------
-- returns true when the key was taken
function M.run(self, BAtext)
  local foe = self.b.sides[2].active[1]
  local mine = self.b.sides[1].active[1]
  local R = require("src.colosseum.battle.BattleRules")
  local my = mine and R.speed(mine) or 0
  local fs = foe and R.speed(foe) or 0
  self.plusRunTries = self.plusRunTries or 0
  local ok, odds = M.tryRun(my, fs, self.plusRunTries, self.b.rand)
  self.plusRunTries = self.plusRunTries + 1
  M.stats.runs = M.stats.runs + 1
  M.lastRun = { my = my, foe = fs, odds = odds, ok = ok, tries = self.plusRunTries }
  self.cmd, self.msg = nil, nil
  if ok then
    self.phase = "play"
    self.result = "fled"
    self.queue = { { t = "msg", id = "plus_fled" }, { t = "finish" } }
    self.cur = nil
    M.stats.escaped = M.stats.escaped + 1
    return true
  end
  -- the turn is spent: the foe moves, the line first
  M.stats.blocked = M.stats.blocked + 1
  self.choices = {}
  self:runTurn()
  table.insert(self.queue, 1, { t = "msg", id = "plus_norun" })
  return true
end

return M
