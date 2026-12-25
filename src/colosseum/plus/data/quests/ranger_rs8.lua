-- COLOSSEUM+ RANGER round 4 (COLOSSEUM_PLUS.md 49.9, "-- ranger4"): RANGER SPOT 8, MAIN QUEST "The Rangers' Crest" - the
-- head ranger's post. Unlocks the RANGER CALL "SOAR" (a ranger's SKARMORY carries Wes to the FLY map from outdoors when no
-- party POKeMON knows FLY) and gives the RANGER CREST (RangerCalls.CREST_FLAG / hasCrest): every call, whichever spot
-- quests were skipped, and the badge of honour CPLUS-LEAGUE's Victory Road gate checks beside the 8 badges.
-- Giver: HEAD RANGER AUDRA KESTREL (original; a disc character model by reference) at the MESA WATCH on R13's STARGAZERS'
-- VAN flat, its south-west side (sited by survey: kit ranger1 out/s4). Opens with the CREST BADGE (badge 8 = FLY's stage).
-- Steps: talk to Audra -> light the Watch's three SIGNAL BEACONS (lantern obstacles lit by their flags: they stay lit)
-- -> Audra's own battle (talk; a loss just ends the talk) -> the CREST + SOAR.
-- The post stands on the road through roadAdds (no edit to road_r13.lua); road units (x across, z along from the mesa).
local OPEN = { flag = "hm.badge_8" }
local ASKED = { flag = "ranger_rs8.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs8.beacon" .. n, is = false } } } end
local PX, PZ, Y = -660, 3500, 0
local B1X, B1Z, B2X, B2Z, B3X, B3Z = -720, 3640, -560, 3790, -400, 3450
return {
  kind = "quest",
  id = "ranger_rs8",
  title = "The Rangers' Crest",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r13", label = "ranger_rs8.where", x = PX, z = PZ },
  giver = "audra",
  flags = { "asked", "beacon1", "beacon2", "beacon3", "beacons", "done", "crest" },
  speakers = { audra = { name = "audra_name", npc = "rs8_audra" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "beacons", text = "step_beacons", flag = "beacons" },
    { id = "audra", text = "step_audra", flag = "beat_audra" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r13",
    npcs = {
      { id = "rs8_audra", char = 19, x = PX, y = Y, z = PZ, f = 90, talk = "ranger_rs8.talk_audra", name = "ranger_rs8.audra_name", when = OPEN },
    },
    props = {
      { id = "rs8_tent", piece = "original.camp_tent", x = PX - 55, y = Y, z = PZ + 25, f = 90, when = OPEN },
      { id = "rs8_fire", piece = "original.campfire", x = PX - 20, y = Y, z = PZ - 32, f = 0, when = OPEN },
      { id = "rs8_crates", piece = "pyrite.crate_pair", x = PX - 50, y = Y, z = PZ - 40, f = 0, when = OPEN },
      { id = "rs8_scope", piece = "legends.scope_small", x = PX - 35, y = Y, z = PZ + 60, f = 90, when = OPEN }, -- the watch's spyglass
    },
    obstacles = {
      { id = "rs8_sign", kind = "sign", x = PX + 25, y = Y, z = PZ - 40, f = 90, look = "ranger1.post_sign", piece = "original3.signpost_old", when = OPEN },
      -- the Watch's three SIGNAL BEACONS: lanterns lit by their flags (they stay lit once the signal is sent)
      { id = "rs8_beacon1", kind = "lantern", x = B1X, y = Y, z = B1Z, lit = "ranger_rs8.beacon1", look = "ranger_rs8.beacon_look", litLook = "ranger_rs8.beacon_lit_look", noA = true, when = OPEN },
      { id = "rs8_beacon2", kind = "lantern", x = B2X, y = Y, z = B2Z, lit = "ranger_rs8.beacon2", look = "ranger_rs8.beacon_look", litLook = "ranger_rs8.beacon_lit_look", noA = true, when = OPEN },
      { id = "rs8_beacon3", kind = "lantern", x = B3X, y = Y, z = B3Z, lit = "ranger_rs8.beacon3", look = "ranger_rs8.beacon_look", litLook = "ranger_rs8.beacon_lit_look", noA = true, when = OPEN },
    },
    triggers = {
      -- round each beacon (the beacon itself is noA: never "in front"), A-only: light it
      { id = "rs8_b1", x = B1X, y = Y, z = B1Z, w = 24, d = 24, script = "ranger_rs8.beacon1", when = FIND(1), walkIn = false },
      { id = "rs8_b2", x = B2X, y = Y, z = B2Z, w = 24, d = 24, script = "ranger_rs8.beacon2", when = FIND(2), walkIn = false },
      { id = "rs8_b3", x = B3X, y = Y, z = B3Z, w = 24, d = 24, script = "ranger_rs8.beacon3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_audra = function(p)
      p.speaker("audra")
      if p.flag("done") then p.say("audra_after"); return end
      if not p.flag("asked") then
        p.say("audra_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("beacons") then
        local n = (p.flag("beacon1") and 1 or 0) + (p.flag("beacon2") and 1 or 0) + (p.flag("beacon3") and 1 or 0)
        p.say("audra_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_audra") then
        p.say("audra_battle")
        local r = p.trainer("audra")
        if r ~= "won" then p.speaker("audra"); p.say("audra_lost"); return end
        p.speaker("audra")
      end
      p.say("audra_crest")
      p.speaker(nil)
      p.setFlag("crest")
      p.say("crest_got")
      p.say("call_unlocked")
      p.speaker("audra")
      p.say("audra_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    beacon1 = function(p) if p.flag("beacon1") then return end; p.setFlag("beacon1"); p.say("beacon_found"); if p.flag("beacon2") and p.flag("beacon3") then p.setFlag("beacons"); p.say("beacons_all") end end,
    beacon2 = function(p) if p.flag("beacon2") then return end; p.setFlag("beacon2"); p.say("beacon_found"); if p.flag("beacon1") and p.flag("beacon3") then p.setFlag("beacons"); p.say("beacons_all") end end,
    beacon3 = function(p) if p.flag("beacon3") then return end; p.setFlag("beacon3"); p.say("beacon_found"); if p.flag("beacon1") and p.flag("beacon2") then p.setFlag("beacons"); p.say("beacons_all") end end,
  },
}
