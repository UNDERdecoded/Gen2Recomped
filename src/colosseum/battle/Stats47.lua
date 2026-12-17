-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 47: A MEMBER'S STATS AS THE GAME STORES THEM. The game keeps each
-- party POKeMON's six stats in its party record, computed from the species'
-- base stats, the member's own IVs / EVs, its level and its nature (the
-- Gen 3 formula: round 20's Battle20.statsFor, used for the trainers'
-- POKeMON, the evolution (Evo30) and the purification (Relic29)). The port
-- had three gaps:
--   * the battle's level-up (Battle19.levelUp) and the player's side at a
--     battle's start (Battle20) used IV 15 / EV 0 for every member;
--   * the stored stats (`member.stats`, shown on the summary's INFO page)
--     were written once when a gift was made and never again (a Lv62
--     UMBREON showed its Lv26 numbers);
--   * a snagged member had no stored stats: the Shadow INFO page (window
--     0x55, round 45) showed no stat values.
-- Now: the battle's members use their IVs / EVs (HP stays the stored maximum
-- until the next level-up recomputes it, as the game's level-up does), the
-- level-up recomputes all six from the member's record, the battle's
-- write-back stores them, and the summary's INFO page computes them for a
-- member whose stored stats are missing or stale (Shadow ones included).
-- RECONSTRUCTED: when exactly the game refreshes the record outside a
-- level-up (the port refreshes it when the page is drawn).
--
-- No game data here.

local M = { ENABLED = true, stats = { battles = 0, members = 0, levelUps = 0, pages = 0 } }

local function B20() return require("src.colosseum.battle.Battle20") end

local function natureOf(mem, m)
  local n = (m and m.nature) or (mem and mem.nature)
  if type(n) ~= "number" or n < 0 or n > 24 then n = mem and type(mem.pid) == "number" and mem.pid % 25 or nil end
  return n
end

-- the six stats of a member record from a species' base row (nil without one)
function M.compute(base, mem, level)
  if not (base and mem) then return nil end
  return B20().statsFor(base, level or mem.level or 5, natureOf(mem), mem.ivs, mem.evs)
end

-- the stored array (hp, atk, def, spa, spd, spe), HP = the record's maximum
function M.array(st, max) return { max or st.hp, st.atk, st.def, st.spa, st.spd, st.spe } end

local function speciesBase(f, sp)
  local ok, d = pcall(function() return require("src.colosseum.battle.BattleApp").data(f) end)
  local prow = ok and d and d.party and d.party.species and d.party.species[sp]
  return prow and prow.b or nil
end

-- the summary page: a member's stored stats, computed when missing or not matching its record
function M.refresh(f, mem)
  if type(mem) ~= "table" or not mem.species then return false end
  local base = speciesBase(f, mem.species)
  local st = M.compute(base, mem)
  if not st then return false end
  local want = M.array(st, mem.max)
  local cur = mem.stats
  local same = type(cur) == "table"
  if same then for i = 1, 6 do if cur[i] ~= want[i] then same = false end end end
  if same then return false end
  mem.stats = want
  M.stats.pages = M.stats.pages + 1
  return true
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okA and okB and BA.new and B19.levelUp) then return end
  M.installed = true

  -- the battle's members: their own IVs / EVs (after Battle20 / Nature46 set their nature)
  local oNew = BA.new
  BA.new = function(f, battleId, opts)
    local self, err = oNew(f, battleId, opts)
    if self and self.b and self.b.sides and self.b.sides[1] then
      M.stats.battles = M.stats.battles + 1
      for _, m in ipairs(self.b.sides[1].party or {}) do
        local mem = m.src and m.src.member
        local base = m.src and m.src.base
        if mem and base and mem.ivs then
          local st = B20().statsFor(base, m.level, natureOf(mem, m), mem.ivs, mem.evs)
          st.hp = m.max -- the stored maximum until a level-up recomputes it
          m.stats = st
          M.stats.members = M.stats.members + 1
        end
      end
    end
    return self, err
  end

  -- the level-up: all six from the member's record
  local oLevel = B19.levelUp
  B19.levelUp = function(self, m, lv)
    local before = m.max
    local out = oLevel(self, m, lv)
    local mem = m.src and m.src.member
    local base = m.src and m.src.base
    if mem and base and mem.ivs and before then
      local st = B20().statsFor(base, lv, natureOf(mem, m), mem.ivs, mem.evs)
      local alive = (m.hp or 0) > 0
      local hp = (m.hp or 0) - ((m.max or before) - before) + (st.hp - before)
      m.max = st.hp
      m.stats = st
      if alive then m.hp = math.max(1, math.min(m.max, hp)) end
      M.stats.levelUps = M.stats.levelUps + 1
    end
    return out
  end

  -- the write-back stores the six stats in the record
  local oWrite = BA.writeBack
  if oWrite then
    BA.writeBack = function(self, ...)
      local r = oWrite(self, ...)
      for _, m in ipairs(self.b and self.b.sides and self.b.sides[1] and self.b.sides[1].party or {}) do
        local mem = m.src and m.src.member
        if mem and m.stats and m.stats.atk and mem.ivs then mem.stats = M.array(m.stats, mem.max or m.max) end
      end
      return r
    end
  end

  -- the summary's INFO page (window 0x54 / 0x55): the record's stats, computed when missing / stale
  local okP, PA = pcall(require, "src.colosseum.field.FieldPartyActions")
  local okF, FB = pcall(require, "src.colosseum.field.FieldBag")
  if okP and okF and type(FB) == "table" and FB.draw then
    local oDraw = FB.draw
    FB.draw = function(self, L)
      local u = self.ui
      if M.ENABLED and u and u.kind == "summary" and u.page == PA.INFO and self.party then
        local okM, list = pcall(self.party, self)
        local mem = okM and list and list[u.mon]
        if mem then pcall(M.refresh, self.f, mem) end
      end
      return oDraw(self, L)
    end
  end
end

return M
