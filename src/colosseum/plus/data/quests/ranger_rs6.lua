-- COLOSSEUM+ RANGER round 4 (COLOSSEUM_PLUS.md 49.9, "-- ranger4"): RANGER SPOT 6, MAIN QUEST "Lost in the Haze" - unlocks
-- the RANGER CALL "GUST" (a ranger's PIDGEOT blows a fog-bound place clear when no party POKeMON knows DEFOG).
-- Giver: RANGER PIP HARLOW (original; a disc character model by reference) at the WINDWARD POST, the east edge of R12's
-- NOMADS' WAYSTATION flat (sited by survey: kit ranger1 out/s4 - level with the waystation, clear of its decor, between it
-- and the switchback). Opens with the GALE BADGE (badge 6 = DEFOG's stage), so GUST is held before the first fog that needs
-- it (gym 8's fog hall, hm_fog; 49.4).
-- Steps: talk to Pip -> ring the hand bell at the three old nests where the lost PIDGEY flocks huddle -> beat the RUSTFANG
-- smoke-bomber -> back: GUST.
-- The post stands on the road through roadAdds (no edit to road_r12.lua); road units (x across, z along from Agate).
local OPEN = { flag = "hm.badge_6" }
local ASKED = { flag = "ranger_rs6.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs6.flock" .. n, is = false } } } end
local PX, PZ, Y = -380, 4370, -29
local N1X, N1Z, N2X, N2Z, N3X, N3Z = -520, 4500, -630, 4220, -420, 4170
return {
  kind = "quest",
  id = "ranger_rs6",
  title = "Lost in the Haze",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r12", label = "ranger_rs6.where", x = PX, z = PZ },
  giver = "pip",
  flags = { "asked", "flock1", "flock2", "flock3", "flocks", "done" },
  speakers = { pip = { name = "pip_name", npc = "rs6_pip" }, smoker = { name = "smoker_name", npc = "rs6_smoker" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "flocks", text = "step_flocks", flag = "flocks" },
    { id = "smoker", text = "step_smoker", flag = "beat_smoker" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r12",
    npcs = {
      { id = "rs6_pip", char = 12, x = PX, y = Y, z = PZ, f = 90, talk = "ranger_rs6.talk_pip", name = "ranger_rs6.pip_name", when = OPEN },
      { id = "rs6_smoker", char = 43, x = -480, y = Y, z = 4540, f = 180, trainer = "ranger_rs6.smoker", sight = 60,
        name = "ranger_rs6.smoker_name", when = { all = { ASKED, { flag = "ranger_rs6.flocks" } } } },
    },
    props = {
      { id = "rs6_tent", piece = "original.camp_tent", x = PX - 55, y = Y, z = PZ + 25, f = 90, when = OPEN },
      { id = "rs6_fire", piece = "original.campfire", x = PX - 20, y = Y, z = PZ - 32, f = 0, when = OPEN },
      { id = "rs6_crates", piece = "pyrite.crate_pair", x = PX - 50, y = Y, z = PZ - 40, f = 0, when = OPEN },
      -- the three old nests where the lost flocks huddle (gone once the flock is sent home), looked at with A (walkIn = false)
      { id = "rs6_nest1", piece = "outbuild1.nest", x = N1X, y = Y, z = N1Z, f = 30, solid = false, when = FIND(1) },
      { id = "rs6_nest2", piece = "outbuild1.nest", x = N2X, y = Y, z = N2Z, f = 200, solid = false, when = FIND(2) },
      { id = "rs6_nest3", piece = "outbuild1.nest", x = N3X, y = Y, z = N3Z, f = 110, solid = false, when = FIND(3) },
    },
    obstacles = {
      { id = "rs6_sign", kind = "sign", x = PX + 25, y = Y, z = PZ - 40, f = 90, look = "ranger1.post_sign", piece = "original3.signpost_old", when = OPEN },
    },
    triggers = {
      { id = "rs6_n1", x = N1X, y = Y, z = N1Z, w = 12, d = 12, script = "ranger_rs6.flock1", when = FIND(1), walkIn = false },
      { id = "rs6_n2", x = N2X, y = Y, z = N2Z, w = 12, d = 12, script = "ranger_rs6.flock2", when = FIND(2), walkIn = false },
      { id = "rs6_n3", x = N3X, y = Y, z = N3Z, w = 12, d = 12, script = "ranger_rs6.flock3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_pip = function(p)
      p.speaker("pip")
      if p.flag("done") then p.say("pip_after"); return end
      if not p.flag("asked") then
        p.say("pip_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("flocks") then
        local n = (p.flag("flock1") and 1 or 0) + (p.flag("flock2") and 1 or 0) + (p.flag("flock3") and 1 or 0)
        p.say("pip_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_smoker") then p.say("pip_smoker"); return end
      p.say("pip_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("pip")
      p.say("pip_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    flock1 = function(p) if p.flag("flock1") then return end; p.say("flock_found"); p.setFlag("flock1"); if p.flag("flock2") and p.flag("flock3") then p.setFlag("flocks"); p.say("flocks_all") end end,
    flock2 = function(p) if p.flag("flock2") then return end; p.say("flock_found"); p.setFlag("flock2"); if p.flag("flock1") and p.flag("flock3") then p.setFlag("flocks"); p.say("flocks_all") end end,
    flock3 = function(p) if p.flag("flock3") then return end; p.say("flock_found"); p.setFlag("flock3"); if p.flag("flock1") and p.flag("flock2") then p.setFlag("flocks"); p.say("flocks_all") end end,
  },
}
