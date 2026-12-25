-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RANGER round 1 (COLOSSEUM_PLUS.md 49): the RANGER CALLS - pure rules (no love.*, tests drive it).
--
-- Eight RANGER SPOTS around Orre (one per HM stage), each with a MAIN quest; finishing a spot's quest unlocks its
-- RANGER CALL(S). A call summons the spot ranger's partner POKeMON to clear ONE kind of field obstacle when no party
-- POKeMON can: it runs in, does the work (breaks the rock, pushes for Wes, lights the cave, carries him over water...)
-- and leaves. A call stands in for the PARTY MEMBER only - the obstacle's HM gate is the spot's quest gate (each spot's
-- quest opens with the badge of the HM it backs up), so a call never opens a place earlier than the HM would.
-- Three calls have no HM: SPARK (a dead `relay` machine), FREEZE (a burst-pipe `jet`), BURN (a dry `bramble`); a party
-- POKeMON that knows one of the call's moves does those too.
-- The call is unlocked by its spot quest's `done` flag (+ state "<quest>.done"); ranger.call_<id> is the debug / grant
-- flag (tests, a future "RANGER CREST" reward).

local M = {}

-- species are the disc's species rows by number (Gen 1-2 rows: national = internal), models by reference
-- stage = the HM stage the call backs up (16.3 / StrengthReach34.HM_ORDER; 1 ROCK SMASH .. 8 FLY)
M.CALLS = {
  { id = "smash",  spot = "rs1", stage = 1, hm = "rock_smash", kinds = { crack = true },                                   species = 67,  partner = "MACHOKE",  anim = "smash" },
  { id = "haul",   spot = "rs2", stage = 2, hm = "strength",   kinds = { boulder = true, crevice = true, stepslot = true }, species = 217, partner = "URSARING", anim = "push" },
  { id = "light",  spot = "rs3", stage = 3, hm = "flash",      room = "dark",                                               species = 181, partner = "AMPHAROS", anim = "flash" },
  { id = "spark",  spot = "rs3", stage = 3,                    kinds = { relay = true },                                    species = 181, partner = "AMPHAROS", anim = "flash",
    moves = { 84, 85, 87, 9, 209, 86 } },  -- ThunderShock, Thunderbolt, Thunder, ThunderPunch, Spark, Thunder Wave
  { id = "ferry",  spot = "rs4", stage = 4, hm = "surf",       kinds = { water = true },                                    species = 131, partner = "LAPRAS",   anim = "surf" },
  { id = "freeze", spot = "rs4", stage = 4,                    kinds = { jet = true },                                      species = 131, partner = "LAPRAS",   anim = "push",
    moves = { 58, 59, 8, 196, 181 } },     -- Ice Beam, Blizzard, Ice Punch, Icy Wind, Powder Snow
  { id = "climb",  spot = "rs5", stage = 5, hm = "rock_climb", kinds = { climb = true },                                    species = 112, partner = "RHYDON",   anim = "climb" },
  { id = "burn",   spot = "rs5", stage = 5,                    kinds = { bramble = true },                                  species = 219, partner = "MAGCARGO", anim = "smash",
    moves = { 52, 53, 126, 7, 83, 257 } }, -- Ember, Flamethrower, Fire Blast, Fire Punch, Fire Spin, Heat Wave
  { id = "gust",   spot = "rs6", stage = 6, hm = "defog",      room = "fog",                                                species = 18,  partner = "PIDGEOT",  anim = "fog" },
  { id = "dive",   spot = "rs7", stage = 7, hm = "dive",       kinds = { deep = true, shaft = true },                      species = 230, partner = "KINGDRA",  anim = "surf" },
  { id = "soar",   spot = "rs8", stage = 8, hm = "fly",        map = true,                                                  species = 227, partner = "SKARMORY", anim = "push" },
}
-- the spots: quest id, the stage its quest opens at (= the badge), the place (16.x roads / areas)
M.SPOTS = {
  rs1 = { quest = "ranger_rs1", stage = 1, offer = { flag = "hm.badge_1" }, room = "plus:road_r4", place = "MINE ROAD POST (R4, by the Rustgate camp)", ranger = "TESS CALDWELL" },
  rs2 = { quest = "ranger_rs2", stage = 2, offer = { flag = "hm.badge_2" }, room = "plus:road_r5", place = "VALLEY ROAD POST (R5, below Mt. Battle)", ranger = "HUGO FENWRIGHT" },
  rs3 = { quest = "ranger_rs3", stage = 3, offer = { flag = "hm.badge_3" }, room = "plus:road_r6", place = "LAB TRACK RELAY POST (R6, the abandoned research outpost)", ranger = "NELL ARDEN" }, -- ranger3: re-sited from the Under (49.8)
  rs4 = { quest = "ranger_rs4", stage = 4, offer = { flag = "hm.badge_4" }, room = "plus:oasis_r2", place = "OASIS DOCK POST (the WASH-BEND OASIS off R2)", ranger = "CORMAC REEDE" }, -- ranger3: re-sited from R6 (no water there; 49.8)
  rs5 = { quest = "ranger_rs5", stage = 5, offer = { flag = "hm.badge_5" }, room = "plus:road_r10", place = "CALDERA RIM POST (R10)", ranger = "SOLENE VAUX" },
  rs6 = { quest = "ranger_rs6", stage = 6, offer = { flag = "hm.badge_6" }, room = "plus:road_r12", place = "WINDWARD POST (R12)", ranger = "PIP HARLOW" },
  rs7 = { quest = "ranger_rs7", stage = 7, offer = { flag = "hm.badge_7" }, room = "plus:road_r11", place = "COVE JETTY POST (R11)", ranger = "MAREK DUNN" },
  rs8 = { quest = "ranger_rs8", stage = 8, offer = { flag = "hm.badge_8" }, room = "plus:road_r13", place = "MESA WATCH (R13, the rangers' head post)", ranger = "AUDRA KESTREL" },
}
M.BUILT = { smash = true, haul = true } -- round 1: the calls whose field action is wired (RangerCall); the rest are designed
M.BUILT.light, M.BUILT.spark, M.BUILT.ferry, M.BUILT.freeze = true, true, true, true -- ranger3: RS3 / RS4's calls (RangerCall.offerLight / ranger/RangerObstacles / HmSurf with the partner)
M.BUILT.climb, M.BUILT.burn, M.BUILT.gust, M.BUILT.dive, M.BUILT.soar = true, true, true, true, true -- ranger4: RS5-RS8's calls (RangerCall.standIn: the partner stands in for the HM user at ROCK CLIMB / DIVE / DEFOG / FLY; BURN = the `bramble` of ranger/RangerObstacles)
-- ranger4: the RANGER CREST (RS8 "The Rangers' Crest", the head ranger's reward): every call, whichever spot quests were
-- skipped, and the badge of honour CPLUS-LEAGUE's Victory Road gate checks beside the 8 badges (M.hasCrest)
M.CREST_FLAG = "ranger_rs8.crest"
function M.hasCrest(store)
  if not store then return false end
  local ok, v = pcall(store.flag, store, M.CREST_FLAG)
  return ok and v == true
end

M.byId = {}
for _, c in ipairs(M.CALLS) do M.byId[c.id] = c end

function M.def(id) return M.byId[id] end

-- the call that clears an obstacle kind / a room-wide need ("dark", "fog")
function M.forKind(kind)
  for _, c in ipairs(M.CALLS) do if c.kinds and c.kinds[kind] then return c end end
  return nil
end
function M.forRoom(need)
  for _, c in ipairs(M.CALLS) do if c.room == need then return c end end
  return nil
end
function M.forHm(hm)
  for _, c in ipairs(M.CALLS) do if c.hm == hm then return c end end
  return nil
end

-- is the call unlocked? (the spot quest's `done`, or the grant flag)
function M.unlocked(store, id)
  local c = M.byId[id]
  if not (c and store) then return false end
  if store:flag("ranger.call_" .. id) then return true end
  if M.hasCrest(store) then return true end -- ranger4: the RANGER CREST holds every call
  local s = M.SPOTS[c.spot]
  return s ~= nil and store:flag(s.quest .. ".done") == true
end

-- the unlocked calls as a set
function M.unlockedSet(store)
  local out = {}
  for _, c in ipairs(M.CALLS) do if M.unlocked(store, c.id) then out[c.id] = true end end
  return out
end

-- the calls a player holds at a stage if every spot quest up to it is done (the audit's model)
function M.setAt(stage)
  local out = {}
  for _, c in ipairs(M.CALLS) do if c.stage <= (stage or 0) then out[c.id] = true end end
  return out
end

-- the HM set a call set stands in for (StrengthReach34's hms table)
function M.hmsOf(calls)
  local out = {}
  for id in pairs(calls or {}) do local c = M.byId[id]; if c and c.hm then out[c.hm] = true end end
  return out
end

-- a no-HM call's kind: can the party do it itself? (a POKeMON that knows one of the call's moves; a fainted one too,
-- the HM rule of kyogre2) -> member, index
function M.partyCan(c, party)
  if not (c and c.moves) then return nil end
  for i, m in ipairs(party or {}) do
    if not m.egg then
      for _, mv in ipairs(m.moves or {}) do
        local id = type(mv) == "table" and mv.id or mv
        for _, want in ipairs(c.moves) do if id == want then return m, i end end
      end
    end
  end
  return nil
end

-- the partner as a stand-in party member (HmAnim / HmSurf take a member table)
function M.partner(c)
  return { species = c.species, pid = 0, name = c.partner, ranger = c.id, moves = {}, hp = 1, level = 50 }
end

return M
