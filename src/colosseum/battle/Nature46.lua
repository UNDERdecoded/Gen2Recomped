-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 46: A TRAINER POKeMON'S PERSONALITY AND NATURE AS THE GAME'S BUILDER MAKES THEM (start.dol)
--
--   * The builder 0x801F9F78 (row = a TRAINER POKeMON row, through the table getter 0x801FB1C0)
--     reads the row's gender (field 0x1A = byte +0x01) and nature (field 0x1B = byte +0x02) as
--     SIGNED bytes (0xFF = -1 = "any") and hands them to the personality maker 0x80124410
--     (mon, gender, nature, shiny = 0, id word), which loops:
--         pid = rand16 << 16 | rand16            (0x800E0C54 twice)
--         gender >= 0 and the species is gendered (ratio not 0x00 / 0xFE / 0xFF, the table
--           0x803635D8 read by 0x80131574): the pid's gender (ratio > pid & 0xFF -> 1 female,
--           else 0 male) must equal it
--         nature >= 0: pid % 25 must equal it
--         shiny = 0: (pid >> 16) ^ (pid & 0xFFFF) ^ (id >> 16) ^ (id & 0xFFFF) < 8 is rejected
--     and stores the result as the member's personality (field 0x6F). There is no separate nature:
--     a row whose nature is 0xFF (every Shadow row on the USA disc) gets the nature of the
--     personality drawn, pid % 25. A Shadow row met again (0x801EE8F4 = 1) reuses the stored
--     personality (0x801EE750).
--   * Round 45 stored the row's 0xFF as a snagged member's nature and fixed it at the next battle's
--     start with pid % 25, but the stats were already computed without a nature. Now:
--       - the foes: a row without a nature gets a personality by the loop above (the battle's rand)
--         and its nature / stats / gender come from it; a row with a nature gets a matching one;
--       - the snag stores that personality and its nature on the member;
--       - a member saved before this (nature past 24) gets its nature from its personality (a
--         personality drawn by the same loop when it has none) BEFORE the battle's setup, so the
--         battle's stats are computed with it (the "recomputed" stats).
--   RECONSTRUCTED: the id word (the trainer record's field 2 via 0x8012A5B0) is not read: 0 is used,
--   which only moves which of the rare shiny personalities is rerolled.
local M = { ENABLED = true, stats = { foes = 0, members = 0, snags = 0, rolls = 0 } }

local R41 -- Round41Import (the species gender ratios)

-- the species' gender of pid: 0 male, 1 female, nil when the species is not gendered
function M.genderOf(ratio, pid)
  if ratio == nil or ratio == 0x00 or ratio == 0xFE or ratio == 0xFF then return nil end
  return (ratio > pid % 256) and 1 or 0
end

local function signed(b)
  if type(b) ~= "number" then return -1 end
  if b >= 128 then return b - 256 end
  return b
end
M.signed = signed

-- pure: the personality maker 0x80124410. rand16() -> 0..65535; gender / nature signed (-1 any);
-- ratio = the species' gender ratio; id = the id word (0 here). Returns pid, rolls.
function M.personality(rand16, gender, nature, ratio, id, cap)
  gender, nature, id = signed(gender), signed(nature), id or 0
  local idx = math.floor(id / 65536) % 65536
  local bxor = bit and bit.bxor or function(a, b)
    local r, p = 0, 1
    while a > 0 or b > 0 do
      local x, y = a % 2, b % 2
      if x ~= y then r = r + p end
      a, b, p = (a - x) / 2, (b - y) / 2, p * 2
    end
    return r
  end
  local tsv = bxor(idx, id % 65536)
  for n = 1, cap or 100000 do
    local hi = rand16()
    local lo = rand16()
    local pid = hi * 65536 + lo
    local ok = true
    if gender >= 0 then
      local g = M.genderOf(ratio, pid)
      if g ~= nil and gender ~= 2 and g ~= gender then ok = false end
    end
    if ok and nature >= 0 and pid % 25 ~= nature then ok = false end
    if ok and bxor(bxor(hi, lo), tsv) < 8 then ok = false end
    if ok then return pid, n end
  end
  return nil, cap or 100000
end

local function ratios(f)
  if f and f._ratio46 ~= nil then return f._ratio46 or nil end
  local m
  local ok = pcall(function()
    R41 = R41 or require("src.colosseum.Round41Import")
    m = R41.genderMap(R41.load(f.cache))
  end)
  if f then f._ratio46 = ok and m or false end
  return ok and m or nil
end

local function natureOk(n) return type(n) == "number" and n >= 0 and n <= 24 end

-- a saved member without a nature: its personality's (a personality drawn by the loop when none)
function M.fixMember(mem, ratio, rand16)
  if type(mem) ~= "table" or natureOk(mem.nature) then return false end
  if type(mem.pid) ~= "number" then
    local g = (mem.gender == 0 or mem.gender == 1) and mem.gender or -1
    local pid = M.personality(rand16, g, -1, ratio, 0)
    if not pid then return false end
    mem.pid = pid
  end
  mem.nature = mem.pid % 25
  return true
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not okB or not BA then return end
  M.installed = true
  local B19 = require("src.colosseum.battle.Battle19")
  local B20 = require("src.colosseum.battle.Battle20")
  local lrand = function() return (love and love.math and love.math.random or math.random)(0, 65535) end

  local oNew = BA.new
  BA.new = function(f, battleId, opts)
    -- the members first: their nature before the battle's setup computes their stats
    local s = f and f.scripts and f.scripts.shop
    local rmap = ratios(f) or {}
    for _, list in ipairs({ s and s.st and s.st.party or {}, s and s.st and s.st.box19 or {} }) do
      for _, mem in ipairs(list) do
        if M.fixMember(mem, rmap[mem.species], lrand) then M.stats.members = M.stats.members + 1 end
      end
    end
    local self, err = oNew(f, battleId, opts)
    if not (self and self.b) then return self, err end
    -- the foes: the builder's personality loop (the battle's rand)
    local r16 = function() return self.b.rand(65536) end
    for _, m in ipairs(self.b.sides[2].party or {}) do
      local src = m.src or {}
      local rowNat = signed(type(src.nature) == "number" and src.nature % 256 or 0xFF)
      local rowGen = m.gender
      local pid, n = M.personality(r16, (rowGen == 0 or rowGen == 1) and rowGen or -1, rowNat, rmap[m.species], 0)
      if pid then
        M.stats.foes = M.stats.foes + 1
        M.stats.rolls = M.stats.rolls + n
        m.pid = pid
        local nat = pid % 25
        if m.nature ~= nat then
          m.nature = nat
          if src.base then
            local st = B20.statsFor(src.base, m.level, nat, m.ivs, m.evs)
            local full = m.hp == m.max
            st.hp = m.max -- HP has no nature part
            m.stats = st
            if full then m.hp, m.disp = m.max, m.max end
          end
        end
        local g = M.genderOf(rmap[m.species], pid)
        if g ~= nil and not (rowGen == 0 or rowGen == 1) then m.gender = g end
      end
    end
    return self, err
  end

  -- the snag keeps the personality (and so the nature) the builder made
  local oSnag = B19.snagged
  B19.snagged = function(self, m, item)
    oSnag(self, m, item)
    local mem = self.snaggedList and self.snaggedList[#self.snaggedList]
    if mem and m.pid then
      mem.pid = m.pid
      mem.nature = m.pid % 25
      if m.gender == 0 or m.gender == 1 then mem.gender = m.gender end
      M.stats.snags = M.stats.snags + 1
    end
  end
end

return M
