-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 8: GIFT EGGS and POKe COUPONS for quest scripts (chapter I1 "Dust Trail": CORRA's eggs,
-- COLOSSEUM_PLUS.md 3.4 I1 / 4 SQ09 / SQ11).
--
--   p.giveEgg(species)   an EGG of that species (the disc's species index) into the party: "party", or "full" with six
--                        along (an egg is never sent to the PC - the quest waits until there is room). The record is
--                        the same as the AGATE DAY-CARE's eggs (plus/daycare: egg = true, name "EGG", hatchName,
--                        eggCycles, friendship = the cycles): it hatches on foot through DayCarePlus's step counter and
--                        hatch scene, is left out of battles and shows the egg model in the party.
--   p.giveCoupons(n)     n POKe COUPONS (the field state's coupon count, as the disc's own native 186 adds them).
--
-- Wired by one "-- legends r8" line each in PlusField (the host) and PlusScript (the script API).

local M = {}
M.HATCH_LEVEL = 5
-- Gen 3 egg cycles of the species a + quest gives (the disc's species index); others fall back to the Day-Care's data
M.CYCLES = { [172] = 10, [350] = 10, [175] = 10, [360] = 20 } -- PICHU, AZURILL, TOGEPI, WYNAUT
M.DEFAULT_CYCLES = 20
M.stats = { eggs = 0, full = 0, coupons = 0 }

local function shopOf(f) return f and f.scripts and f.scripts.shop end

-- the egg cycles of a species: our table, else the Day-Care's imported egg data, else 20
function M.cyclesOf(f, sp)
  if M.CYCLES[sp] then return M.CYCLES[sp] end
  local n
  pcall(function()
    local DC = require("src.colosseum.plus.daycare.DayCarePlus")
    local R = require("src.colosseum.plus.daycare.DayCareRules")
    local d = DC.data(f)
    local def = d and d.pokemon and d.pokemon[R.key(sp)]
    n = def and def.eggCycles
  end)
  return tonumber(n) or require("src.colosseum.plus.egg.EggData").cycles(sp) -- eg1
end

-- turn a fresh party record into an egg (pure: tests)
function M.asEgg(m, cycles)
  m.hatchName = m.name
  m.name = "EGG"
  m.egg = true
  m.level = M.HATCH_LEVEL
  m.eggCycles = cycles or M.DEFAULT_CYCLES
  m.friendship = m.eggCycles
  m.metLevel = 0
  m.status = nil
  if not (m.hp and m.max) then m.hp, m.max = 1, 1 end
  return m
end

function M.give(f, sp)
  local shop = shopOf(f)
  local party = shop and shop.st and shop.st.party
  if not (party and type(sp) == "number") then return false end
  if #party >= 6 then M.stats.full = M.stats.full + 1; return "full" end
  local ok, m = pcall(function() return require("src.colosseum.field.FieldParty").member(f, sp, M.HATCH_LEVEL) end)
  if not (ok and m) then return false end
  pcall(function() require("src.colosseum.field.Gift26").fill(f, m) end)
  M.asEgg(m, M.cyclesOf(f, sp))
  m.eggGift = true -- eggui1: its page doesn't name the Day-Care
  party[#party + 1] = m
  pcall(shop.save, shop)
  M.stats.eggs = M.stats.eggs + 1
  pcall(function() require("src.core.Logger").info("colosseum+ legends: gift egg species %d (%d cycles)", sp, m.eggCycles) end)
  return "party"
end

function M.coupons(f, n)
  local shop = shopOf(f)
  n = math.max(0, math.floor(tonumber(n) or 0))
  if not (shop and shop.st) or n == 0 then return false end
  shop.st.coupons = (shop.st.coupons or 0) + n
  pcall(shop.save, shop)
  M.stats.coupons = M.stats.coupons + n
  return true
end

-- PlusField's host: h.giveEgg / h.giveCoupons (F = the host's field getter)
function M.host(h, F)
  h.giveEgg = function(sp) return M.give(F(), sp) end
  h.giveCoupons = function(n) return M.coupons(F(), n) end
  return h
end

-- PlusScript's p: p.giveEgg / p.giveCoupons (false when the host has none)
function M.script(p, host)
  function p.giveEgg(sp) return host.giveEgg and host.giveEgg(tonumber(sp)) or false end
  function p.giveCoupons(n) return host.giveCoupons and host.giveCoupons(tonumber(n)) or false end
  return p
end

return M
