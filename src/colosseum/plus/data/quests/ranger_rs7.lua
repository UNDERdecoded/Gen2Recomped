-- COLOSSEUM+ RANGER round 4 (COLOSSEUM_PLUS.md 49.9, "-- ranger4"): RANGER SPOT 7, MAIN QUEST "The Sunken Trap" - unlocks
-- the RANGER CALL "DIVE" (a ranger's KINGDRA takes Wes down at a deep patch while he is on the water - SURF or the FERRY
-- call - and brings him back up through a light shaft, when no party POKeMON knows DIVE).
-- Giver: RANGER MAREK DUNN (original; a disc character model by reference) at the COVE JETTY POST, on R11's FISHING SHACK
-- flat between the shack and its LAGOON (sited by survey: kit ranger1 out/s4). Opens with the FLOE BADGE (badge 7 =
-- DIVE's stage), so DIVE is held before the first deep water that needs it (sea_s1 / whirl_cave, 49.4).
-- Steps: talk to Marek -> open the three TRAP CAGES pulled up on the lagoon shore -> beat the RUSTFANG diver -> back: DIVE.
-- The post stands on the road through roadAdds (no edit to road_r11.lua); road units (x across, z along from Phenac).
local OPEN = { flag = "hm.badge_7" }
local ASKED = { flag = "ranger_rs7.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs7.cage" .. n, is = false } } } end
local PX, PZ, Y = -470, 10010, 9
local K1X, K1Z, K2X, K2Z, K3X, K3Z = -630, 10050, -700, 9960, -560, 9680
return {
  kind = "quest",
  id = "ranger_rs7",
  title = "The Sunken Trap",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r11", label = "ranger_rs7.where", x = PX, z = PZ },
  giver = "marek",
  flags = { "asked", "cage1", "cage2", "cage3", "cages", "done" },
  speakers = { marek = { name = "marek_name", npc = "rs7_marek" }, diver = { name = "diver_name", npc = "rs7_diver" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "cages", text = "step_cages", flag = "cages" },
    { id = "diver", text = "step_diver", flag = "beat_diver" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r11",
    npcs = {
      { id = "rs7_marek", char = 20, x = PX, y = Y, z = PZ, f = 90, talk = "ranger_rs7.talk_marek", name = "ranger_rs7.marek_name", when = OPEN },
      { id = "rs7_diver", char = 40, x = -650, y = Y, z = 9880, f = 60, trainer = "ranger_rs7.diver", sight = 60,
        name = "ranger_rs7.diver_name", when = { all = { ASKED, { flag = "ranger_rs7.cages" } } } },
    },
    props = {
      { id = "rs7_tent", piece = "original.camp_tent", x = PX - 55, y = Y, z = PZ + 25, f = 90, when = OPEN },
      { id = "rs7_fire", piece = "original.campfire", x = PX - 20, y = Y, z = PZ - 32, f = 0, when = OPEN },
      { id = "rs7_crates", piece = "pyrite.crate_pair", x = PX - 50, y = Y, z = PZ - 40, f = 0, when = OPEN },
      -- the three TRAP CAGES pulled up on the shore (gone once opened), looked at with A (walkIn = false)
      { id = "rs7_cage1", piece = "camp1.cage_wood", scale = 0.35, x = K1X, y = Y, z = K1Z, f = 30, solid = false, when = FIND(1) },
      { id = "rs7_cage2", piece = "camp1.cage_wood", scale = 0.35, x = K2X, y = Y, z = K2Z, f = 200, solid = false, when = FIND(2) },
      { id = "rs7_cage3", piece = "camp1.cage_wood", scale = 0.35, x = K3X, y = Y, z = K3Z, f = 110, solid = false, when = FIND(3) },
    },
    obstacles = {
      { id = "rs7_sign", kind = "sign", x = PX + 25, y = Y, z = PZ - 40, f = 90, look = "ranger1.post_sign", piece = "original3.signpost_old", when = OPEN },
    },
    triggers = {
      { id = "rs7_k1", x = K1X, y = Y, z = K1Z, w = 12, d = 12, script = "ranger_rs7.cage1", when = FIND(1), walkIn = false },
      { id = "rs7_k2", x = K2X, y = Y, z = K2Z, w = 12, d = 12, script = "ranger_rs7.cage2", when = FIND(2), walkIn = false },
      { id = "rs7_k3", x = K3X, y = Y, z = K3Z, w = 12, d = 12, script = "ranger_rs7.cage3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_marek = function(p)
      p.speaker("marek")
      if p.flag("done") then p.say("marek_after"); return end
      if not p.flag("asked") then
        p.say("marek_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("cages") then
        local n = (p.flag("cage1") and 1 or 0) + (p.flag("cage2") and 1 or 0) + (p.flag("cage3") and 1 or 0)
        p.say("marek_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_diver") then p.say("marek_diver"); return end
      p.say("marek_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("marek")
      p.say("marek_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    cage1 = function(p) if p.flag("cage1") then return end; p.say("cage_found"); p.setFlag("cage1"); if p.flag("cage2") and p.flag("cage3") then p.setFlag("cages"); p.say("cages_all") end end,
    cage2 = function(p) if p.flag("cage2") then return end; p.say("cage_found"); p.setFlag("cage2"); if p.flag("cage1") and p.flag("cage3") then p.setFlag("cages"); p.say("cages_all") end end,
    cage3 = function(p) if p.flag("cage3") then return end; p.say("cage_found"); p.setFlag("cage3"); if p.flag("cage1") and p.flag("cage2") then p.setFlag("cages"); p.say("cages_all") end end,
  },
}
