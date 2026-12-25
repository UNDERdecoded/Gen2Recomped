-- COLOSSEUM+ RANGER round 1 (COLOSSEUM_PLUS.md 49.3): RANGER SPOT 2, MAIN QUEST "Snares on the Valley Road" - unlocks
-- the RANGER CALL "HAUL" (a ranger's URSARING pushes boulders for Wes when no party POKeMON knows STRENGTH).
-- Giver: RANGER HUGO FENWRIGHT (original; a disc character model by reference) at the VALLEY ROAD POST, the west edge of
-- R5's RIVERBEND CAMP (ranger2: re-sited, see PX / PZ). Opens with the RIVET BADGE (badge 2 = the stage STRENGTH is usable from), so the call is
-- held before any place that needs it (49.5's audit). Steps: talk to Hugo -> spring three SNARES a RUSTFANG trapper
-- hid round the camp -> beat the trapper -> back to Hugo: HAUL.
-- The post (tent, sign, Hugo, the trapper) stands on the road through roadAdds (no edit to road_r5.lua).
local OPEN = { flag = "hm.badge_2" }
local ASKED = { flag = "ranger_rs2.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs2.snare" .. n, is = false } } } end -- ranger2
-- ranger2: RE-SITED from the riverbend stop's old spot (-2330: a riverbank slope behind the camp, floors -28..-2, out of
-- sight of the road) onto RIVERBEND CAMP's level ground (road_r5.lua flats: x -1500 r 330, y 20), in its open north-east
-- quarter (tries beside the rest house and by the north house put Wes's camera inside their walls), Hugo looking over
-- the camp. PX / PZ = Hugo; the camp is placed round him; the three snares (S1-S3) sit at fixed spots round the camp
-- (west bank slope, south-east edge, north edge).
local PX, PZ, Y = -1290, 11190, 20 -- ranger2: the open NE quarter of the camp flat (huts 155+ u off, the lane-side lamps 160 u)
local S1X, S1Z, S2X, S2Z, S3X, S3Z = -1960, 10960, -1230, 10940, -1720, 11380
return {
  kind = "quest",
  id = "ranger_rs2",
  title = "Snares on the Valley Road",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r5", label = "ranger_rs2.where", x = PX, z = PZ },
  giver = "hugo",
  flags = { "asked", "snare1", "snare2", "snare3", "snares", "done" },
  speakers = { hugo = { name = "hugo_name", npc = "rs2_hugo" }, trapper = { name = "trapper_name", npc = "rs2_trapper" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "snares", text = "step_snares", flag = "snares" },
    { id = "trapper", text = "step_trapper", flag = "beat_trapper" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r5",
    npcs = {
      { id = "rs2_hugo", char = 30, x = PX, y = Y, z = PZ, f = 235, talk = "ranger_rs2.talk_hugo", name = "ranger_rs2.hugo_name", when = OPEN },
      { id = "rs2_trapper", char = 43, x = PX - 90, y = Y, z = PZ - 70, f = 45, trainer = "ranger_rs2.trapper", sight = 60,
        name = "ranger_rs2.trapper_name", when = { all = { ASKED, { flag = "ranger_rs2.snares" } } } },
    },
    props = {
      { id = "rs2_tent", piece = "original.camp_tent", x = PX + 60, y = Y, z = PZ + 50, f = 200 },
      { id = "rs2_fire", piece = "original.campfire", x = PX + 10, y = Y, z = PZ + 45, f = 0 },
      { id = "rs2_crates", piece = "pyrite.crate_pair", x = PX - 60, y = Y, z = PZ + 25, f = 70 }, -- ranger2: was outskirt.crate_weathered_b (its mesh sits ~340 u off its origin: a floating cube)
      -- ranger2: the three SNARES (a stake each, gone once sprung), looked at with A (walkIn = false below)
      { id = "rs2_stake1", piece = "pg7.snare_stake", x = S1X, y = Y, z = S1Z, f = 30, solid = false, when = FIND(1) },
      { id = "rs2_stake2", piece = "pg7.snare_stake", x = S2X, y = Y, z = S2Z, f = 200, solid = false, when = FIND(2) },
      { id = "rs2_stake3", piece = "pg7.snare_stake", x = S3X, y = Y, z = S3Z, f = 110, solid = false, when = FIND(3) },
    },
    obstacles = {
      { id = "rs2_sign", kind = "sign", x = PX + 50, y = Y, z = PZ - 10, f = 235, look = "ranger1.post_sign", piece = "original3.signpost_old" },
    },
    triggers = {
      { id = "rs2_snare1", x = S1X, y = Y, z = S1Z, w = 12, d = 12, script = "ranger_rs2.snare1", when = FIND(1), walkIn = false },
      { id = "rs2_snare2", x = S2X, y = Y, z = S2Z, w = 12, d = 12, script = "ranger_rs2.snare2", when = FIND(2), walkIn = false },
      { id = "rs2_snare3", x = S3X, y = Y, z = S3Z, w = 12, d = 12, script = "ranger_rs2.snare3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_hugo = function(p)
      p.speaker("hugo")
      if p.flag("done") then p.say("hugo_after"); return end
      if not p.flag("asked") then
        p.say("hugo_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("snares") then
        local n = (p.flag("snare1") and 1 or 0) + (p.flag("snare2") and 1 or 0) + (p.flag("snare3") and 1 or 0)
        p.say("hugo_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_trapper") then p.say("hugo_trapper"); return end
      p.say("hugo_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("hugo")
      p.say("hugo_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    snare1 = function(p) if p.flag("snare1") then return end; p.say("snare_found"); p.setFlag("snare1"); if p.flag("snare2") and p.flag("snare3") then p.setFlag("snares"); p.say("snares_all") end end,
    snare2 = function(p) if p.flag("snare2") then return end; p.say("snare_found"); p.setFlag("snare2"); if p.flag("snare1") and p.flag("snare3") then p.setFlag("snares"); p.say("snares_all") end end,
    snare3 = function(p) if p.flag("snare3") then return end; p.say("snare_found"); p.setFlag("snare3"); if p.flag("snare1") and p.flag("snare2") then p.setFlag("snares"); p.say("snares_all") end end,
  },
}
