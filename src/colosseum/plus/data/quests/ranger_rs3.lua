-- COLOSSEUM+ RANGER round 3 (COLOSSEUM_PLUS.md 49.8, "-- ranger3"): RANGER SPOT 3, MAIN QUEST "Lights Out on the Lab Track" -
-- unlocks the RANGER CALLS "LIGHT" (a ranger's AMPHAROS lights a dark room when no party POKeMON knows FLASH) and
-- "SPARK" (it powers a dead machine: the `relay` obstacles, plus/ranger/RangerObstacles).
-- Giver: RANGER NELL ARDEN (original; a disc character model by reference) at the LAB TRACK RELAY POST, beside R6's
-- ABANDONED RESEARCH OUTPOST (re-sited from the Under in round 3: the Under's street is full - gym 3's own lamp quest,
-- the lift landing, the shops - and a road post is found while travelling, as RS1 / RS2). Opens with the LANTERN BADGE
-- (badge 3 = FLASH's stage), so LIGHT is held before the first room that needs it (LQ03's dark B4, 49.4).
-- Steps: talk to Nell -> splice the three CUT CABLES of her signal mast (a RUSTFANG peon cut them) -> beat the peon ->
-- back to Nell: LIGHT + SPARK. Then the mast's dead GENERATOR (a `relay`) is the first thing SPARK powers (its lamp
-- lights; a supply cache once).
-- The post stands on the road through roadAdds (no edit to road_r6.lua); road units (x across, z along from Phenac).
local OPEN = { flag = "hm.badge_3" }
local ASKED = { flag = "ranger_rs3.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs3.cable" .. n, is = false } } } end
-- the post: south-east of the outpost camp (stop x 400 z 5500 r 320) on the open salt pan, clear of the camp's decor
local PX, PZ, Y = 640, 5300, 0
local C1X, C1Z, C2X, C2Z, C3X, C3Z = 470, 5160, 800, 5420, 560, 5470
return {
  kind = "quest",
  id = "ranger_rs3",
  title = "Lights Out on the Lab Track",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r6", label = "ranger_rs3.where", x = PX, z = PZ },
  giver = "nell",
  flags = { "asked", "cable1", "cable2", "cable3", "cables", "done", "mast" },
  speakers = { nell = { name = "nell_name", npc = "rs3_nell" }, peon = { name = "peon_name", npc = "rs3_peon" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "cables", text = "step_cables", flag = "cables" },
    { id = "peon", text = "step_peon", flag = "beat_peon" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r6",
    npcs = {
      { id = "rs3_nell", char = 13, x = PX, y = Y, z = PZ, f = 300, talk = "ranger_rs3.talk_nell", name = "ranger_rs3.nell_name", when = OPEN },
      { id = "rs3_peon", char = 43, x = PX + 150, y = Y, z = PZ - 130, f = 315, trainer = "ranger_rs3.peon", sight = 60,
        name = "ranger_rs3.peon_name", when = { all = { ASKED, { flag = "ranger_rs3.cables" } } } },
    },
    props = {
      { id = "rs3_tent", piece = "original.camp_tent", x = PX + 70, y = Y, z = PZ + 40, f = 210, when = OPEN },
      { id = "rs3_fire", piece = "original.campfire", x = PX + 20, y = Y, z = PZ + 50, f = 0, when = OPEN },
      { id = "rs3_crates", piece = "pyrite.crate_pair", x = PX - 55, y = Y, z = PZ + 30, f = 70, when = OPEN },
      { id = "rs3_mast", piece = "legends.relay_dish", x = PX - 70, y = Y, z = PZ - 50, f = 120, when = OPEN }, -- Nell's signal mast
      -- the three CUT CABLES (a reel each, gone once spliced), looked at with A (walkIn = false)
      { id = "rs3_reel1", piece = "crawler.cable", x = C1X, y = Y, z = C1Z, f = 30, solid = false, when = FIND(1) },
      { id = "rs3_reel2", piece = "crawler.cable", x = C2X, y = Y, z = C2Z, f = 200, solid = false, when = FIND(2) },
      { id = "rs3_reel3", piece = "crawler.cable", x = C3X, y = Y, z = C3Z, f = 110, solid = false, when = FIND(3) },
    },
    obstacles = {
      { id = "rs3_sign", kind = "sign", x = PX + 45, y = Y, z = PZ - 25, f = 300, look = "ranger1.post_sign", piece = "original3.signpost_old", when = OPEN },
      -- the mast's dead GENERATOR: the first `relay` (SPARK); powered = the mast lamp on (flag), a supply cache once
      { id = "rs3_relay", kind = "relay", x = PX - 40, y = Y, z = PZ - 80, f = 120, r = 12, piece = "cipher_lab.generator", scale = 0.42, flag = "ranger_rs3.mast",
        item = 2, n = 2, when = OPEN },
      { id = "rs3_lamp", kind = "lantern", x = PX - 95, y = Y, z = PZ - 25, lit = "ranger_rs3.mast", look = "ranger_rs3.lamp_look", when = OPEN },
    },
    triggers = {
      { id = "rs3_cable1", x = C1X, y = Y, z = C1Z, w = 12, d = 12, script = "ranger_rs3.cable1", when = FIND(1), walkIn = false },
      { id = "rs3_cable2", x = C2X, y = Y, z = C2Z, w = 12, d = 12, script = "ranger_rs3.cable2", when = FIND(2), walkIn = false },
      { id = "rs3_cable3", x = C3X, y = Y, z = C3Z, w = 12, d = 12, script = "ranger_rs3.cable3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_nell = function(p)
      p.speaker("nell")
      if p.flag("done") then p.say(p.flag("mast") and "nell_after" or "nell_after_mast"); return end
      if not p.flag("asked") then
        p.say("nell_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("cables") then
        local n = (p.flag("cable1") and 1 or 0) + (p.flag("cable2") and 1 or 0) + (p.flag("cable3") and 1 or 0)
        p.say("nell_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_peon") then p.say("nell_peon"); return end
      p.say("nell_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("nell")
      p.say("nell_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    cable1 = function(p) if p.flag("cable1") then return end; p.say("cable_found"); p.setFlag("cable1"); if p.flag("cable2") and p.flag("cable3") then p.setFlag("cables"); p.say("cables_all") end end,
    cable2 = function(p) if p.flag("cable2") then return end; p.say("cable_found"); p.setFlag("cable2"); if p.flag("cable1") and p.flag("cable3") then p.setFlag("cables"); p.say("cables_all") end end,
    cable3 = function(p) if p.flag("cable3") then return end; p.say("cable_found"); p.setFlag("cable3"); if p.flag("cable1") and p.flag("cable2") then p.setFlag("cables"); p.say("cables_all") end end,
  },
}
