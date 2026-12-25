-- COLOSSEUM+ RANGER round 3 (COLOSSEUM_PLUS.md 49.8, "-- ranger3"): RANGER SPOT 4, MAIN QUEST "Nets in the Oasis" - unlocks
-- the RANGER CALLS "FERRY" (a ranger's LAPRAS carries Wes over water when no party POKeMON knows SURF: hm/HmSurf with
-- the partner as the rider) and "FREEZE" (it plugs a burst pipe with ice: the `jet` obstacles, plus/ranger/RangerObstacles).
-- Giver: RANGER CORMAC REEDE (original; a disc character model by reference) at the OASIS DOCK POST on the east shore of
-- the WASH-BEND OASIS (plus:oasis_r2, off R2) - re-sited in round 3 from R6 (the design's "reservoir outfall": R6 is a
-- salt pan with no water). The oasis pool is one of the first places FERRY is wanted (49.4), so the call is learnt
-- beside it. Opens with the CURRENT BADGE (badge 4 = SURF's stage).
-- Steps: talk to Cormac -> cut three poacher's NETS strung round the pool -> beat the netter -> back to Cormac:
-- FERRY + FREEZE. The camp's burst irrigation pipe (a `jet`) by the south rocks is the first thing FREEZE plugs.
-- Added to the room through roomAdds (legends/LegendKeys; no edit to oasis_r2.lua); room units.
local OPEN = { flag = "hm.badge_4" }
local ASKED = { flag = "ranger_rs4.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs4.net" .. n, is = false } } } end
local PX, PZ, Y = 110, -60, 0 -- the east shore between the pool and the east rocks, Cormac looking over the water
local N1X, N1Z, N2X, N2Z, N3X, N3Z = 40, -84, -150, -80, 125, 90
return {
  kind = "quest",
  id = "ranger_rs4",
  title = "Nets in the Oasis",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:oasis_r2", label = "ranger_rs4.where", x = PX, z = PZ },
  giver = "cormac",
  flags = { "asked", "net1", "net2", "net3", "nets", "done", "pipe" },
  speakers = { cormac = { name = "cormac_name", npc = "rs4_cormac" }, netter = { name = "netter_name", npc = "rs4_netter" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "nets", text = "step_nets", flag = "nets" },
    { id = "netter", text = "step_netter", flag = "beat_netter" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roomAdds = { {
    room = "plus:oasis_r2",
    npcs = {
      { id = "rs4_cormac", char = 20, x = PX, y = Y, z = PZ, f = 270, talk = "ranger_rs4.talk_cormac", name = "ranger_rs4.cormac_name", when = OPEN },
      { id = "rs4_netter", char = 40, x = 40, y = Y, z = -150, f = 20, trainer = "ranger_rs4.netter", sight = 60,
        name = "ranger_rs4.netter_name", when = { all = { ASKED, { flag = "ranger_rs4.nets" } } } },
    },
    props = {
      { id = "rs4_tent", piece = "original.camp_tent", x = PX + 42, y = Y, z = PZ - 42, f = 290, when = OPEN },
      { id = "rs4_fire", piece = "original.campfire", x = PX + 22, y = Y, z = PZ + 32, f = 0, when = OPEN },
      { id = "rs4_crates", piece = "pyrite.crate_pair", x = PX + 50, y = Y, z = PZ + 8, f = 90, when = OPEN },
      { id = "rs4_net1", piece = "pg7.snare_net", x = N1X, y = Y, z = N1Z, f = 30, solid = false, when = FIND(1) },
      { id = "rs4_net2", piece = "pg7.snare_net", x = N2X, y = Y, z = N2Z, f = 200, solid = false, when = FIND(2) },
      { id = "rs4_net3", piece = "pg7.snare_net", x = N3X, y = Y, z = N3Z, f = 110, solid = false, when = FIND(3) },
    },
    obstacles = {
      { id = "rs4_sign", kind = "sign", x = PX - 25, y = Y, z = PZ - 35, f = 0, look = "ranger1.post_sign", piece = "original3.village_sign", when = OPEN }, -- (oasis_r2 is a polish room: its signs face the camera and wear the village signpost - polish1 / polish2 tests)
      -- the camp's burst irrigation pipe by the south rocks: the first `jet` (FREEZE); plugged = for good, a cache once
      { id = "rs4_jet", kind = "jet", x = 70, y = Y, z = -172, f = 0, r = 12, piece = "under.pipe_elbow", scale = 0.6, flag = "ranger_rs4.pipe", item = 3, n = 3, when = OPEN },
    },
    triggers = {
      { id = "rs4_cut1", x = N1X, y = Y, z = N1Z, w = 12, d = 12, script = "ranger_rs4.net1", when = FIND(1), walkIn = false },
      { id = "rs4_cut2", x = N2X, y = Y, z = N2Z, w = 12, d = 12, script = "ranger_rs4.net2", when = FIND(2), walkIn = false },
      { id = "rs4_cut3", x = N3X, y = Y, z = N3Z, w = 12, d = 12, script = "ranger_rs4.net3", when = FIND(3), walkIn = false },
    },
  } },
  scripts = {
    talk_cormac = function(p)
      p.speaker("cormac")
      if p.flag("done") then p.say(p.flag("pipe") and "cormac_after" or "cormac_after_pipe"); return end
      if not p.flag("asked") then
        p.say("cormac_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("nets") then
        local n = (p.flag("net1") and 1 or 0) + (p.flag("net2") and 1 or 0) + (p.flag("net3") and 1 or 0)
        p.say("cormac_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_netter") then p.say("cormac_netter"); return end
      p.say("cormac_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("cormac")
      p.say("cormac_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    net1 = function(p) if p.flag("net1") then return end; p.say("net_found"); p.setFlag("net1"); if p.flag("net2") and p.flag("net3") then p.setFlag("nets"); p.say("nets_all") end end,
    net2 = function(p) if p.flag("net2") then return end; p.say("net_found"); p.setFlag("net2"); if p.flag("net1") and p.flag("net3") then p.setFlag("nets"); p.say("nets_all") end end,
    net3 = function(p) if p.flag("net3") then return end; p.say("net_found"); p.setFlag("net3"); if p.flag("net1") and p.flag("net2") then p.setFlag("nets"); p.say("nets_all") end end,
  },
}
