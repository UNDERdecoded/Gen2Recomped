-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL (SUMMON round 1, COLOSSEUM_PLUS.md 45.6): the SPECIAL EGG a won summon leaves on the signal.
-- The egg is the AGATE DAY-CARE's own egg record (daycare/DayCareRules.makeEgg's shape: egg = true, name "EGG", pid,
-- nature = pid % 25, ivs, evs, moves, gender, ability, OT ids, eggCycles = friendship), so it hatches on foot through
-- DayCarePlus's step counter and hatch scene like any egg. Its VARIANT (the summon's mark):
--   * the boss's line (SummonData egg.species: LARVITAR for TYRANITAR, DRATINI for DRAGONITE ...);
--   * a SPECIAL MOVE the hatchling already knows (DRAGON DANCE, EXTREMESPEED, HEAT WAVE, MEGAHORN ...);
--   * tier I / II / III: 3 / 4 / 5 of its six IVs set to 31;
--   * shiny odds 1 in 256 / 128 / 64 (MAGIKARP's x4) - the game's own shiny personality (runmodes/Shiny1.makeShiny);
--   * the SIGNAL MARK: m.summonMark = { by = summon id, tier, at = "YYYY-MM-DD" } (the summary's mark line; kept on hatch).

local D = require("src.colosseum.plus.summon.SummonData")

local M = {}
M.HATCH_LEVEL = 5
M.DEFAULT_CYCLES = 20
M.stats = { made = 0, shiny = 0, given = 0, full = 0 }

local floor = math.floor

-- pure: the variant record (no field). rnd(n) -> 1..n, rnd() -> 0..1; base = { moves = level-5 moves, cycles, ratio, abilities }
function M.build(sid, t, rnd, base)
  local s, T = D.SUMMON[sid], D.TIERS[t]
  if not (s and T) then return nil end
  base = base or {}
  local sp = s.egg.species
  local hi, lo = rnd(65536) - 1, rnd(65536) - 1
  local pid = hi * 65536 + lo
  if pid == 0 then pid = 1 end
  -- IVs: random, then ivMax of them (picked at random) set to 31
  local ivs = {}
  for i = 1, 6 do ivs[i] = rnd(32) - 1 end
  local order = { 1, 2, 3, 4, 5, 6 }
  for i = 6, 2, -1 do local j = rnd(i); order[i], order[j] = order[j], order[i] end
  for k = 1, T.ivMax do ivs[order[k]] = 31 end
  -- moves: the level-5 set, the SPECIAL move added (the oldest dropped when four)
  local moves = {}
  for _, mv in ipairs(base.moves or {}) do if mv ~= s.egg.move then moves[#moves + 1] = mv end end
  while #moves >= 4 do table.remove(moves, 1) end
  moves[#moves + 1] = s.egg.move
  local ratio = base.ratio
  local gender
  if ratio and ratio ~= 255 then
    if ratio == 0 then gender = 0 elseif ratio == 254 then gender = 1 else gender = (pid % 256) < ratio and 1 or 0 end
  end
  local ability
  if type(base.abilities) == "table" then ability = (pid % 2 == 1 and base.abilities[2] and base.abilities[2] ~= 0) and base.abilities[2] or base.abilities[1] end
  local cycles = base.cycles or require("src.colosseum.plus.egg.EggData").cycles(sp) -- eg1
  local odds = floor(T.shiny / (s.egg.shinyX or 1))
  local m = {
    egg = true, name = "EGG", species = sp, level = M.HATCH_LEVEL, pid = pid, nature = pid % 25, ivs = ivs,
    evs = { 0, 0, 0, 0, 0, 0 }, moves = moves, gender = gender, ability = ability, metLevel = 0,
    eggCycles = cycles, friendship = cycles, hp = 1, max = 1,
    summonMark = { by = sid, tier = t },
  }
  m.wantShiny = odds <= 1 or rnd(odds) == 1
  M.stats.made = M.stats.made + 1
  return m, odds
end

-- the field side: the egg's level-5 data from the player's disc (learnset, gender ratio, abilities, cycles, stats), the
-- shiny personality against the player's ids, then into the party (six along -> "full": the egg waits at the signal)
function M.make(f, sid, t, rnd)
  local s = D.SUMMON[sid]
  if not s then return nil end
  local sp = s.egg.species
  local base = {}
  pcall(function()
    local d19 = require("src.colosseum.battle.Battle19").data(f)
    base.moves = require("src.colosseum.field.Gift26").defaultMoves(d19, sp, M.HATCH_LEVEL)
  end)
  pcall(function()
    local DC = require("src.colosseum.plus.daycare.DayCarePlus")
    local R = require("src.colosseum.plus.daycare.DayCareRules")
    local d = DC.data(f)
    local def = d and d.pokemon and d.pokemon[R.key(sp)]
    if def then base.cycles, base.ratio, base.abilities = def.eggCycles, def.genderRatio, def.abilities end
  end)
  rnd = rnd or function(n) if n then return math.random(1, n) end return math.random() end
  local m, odds = M.build(sid, t, rnd, base)
  if not m then return nil end
  m.summonMark.at = os.date("%Y-%m-%d")
  pcall(function() local i = require("src.colosseum.online.ColoGen3").myIds(f); m.otId, m.otSid = i.tid, i.sid end)
  pcall(function() m.hatchName = require("src.colosseum.plus.daycare.DayCarePlus").speciesName(f, sp) end)
  pcall(function() m.made6 = require("src.colosseum.online.ColoMake").VERSION end)
  -- the level-5 stats (the HUD / heal / PC code read hp and max)
  pcall(function()
    local dp = require("src.colosseum.plus.daycare.DayCarePlus").deps(f, sp)
    if dp and dp.base then
      local st = require("src.colosseum.battle.Battle20").statsFor(dp.base, m.level, m.nature, m.ivs, m.evs)
      m.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe }
      m.hp, m.max = st.hp, st.hp
      m.exp = dp.expFor and dp.expFor(dp.growth or 0, m.level) or 0
    end
  end)
  if m.wantShiny and m.otId then
    local ok = pcall(function() require("src.colosseum.runmodes.Shiny1").makeShiny(m, m.otId, m.otSid or 0) end)
    if ok and m.shiny then M.stats.shiny = M.stats.shiny + 1 end
  end
  m.wantShiny = nil
  return m, odds
end

-- into the party: "party" | "full" (the egg is kept on the signal's record until there is room) | false
function M.give(f, m)
  local shop = f and f.scripts and f.scripts.shop
  local party = shop and shop.st and shop.st.party
  if not (party and m) then return false end
  if #party >= 6 then M.stats.full = M.stats.full + 1; return "full" end
  party[#party + 1] = m
  pcall(shop.save, shop)
  M.stats.given = M.stats.given + 1
  return "party"
end

return M
