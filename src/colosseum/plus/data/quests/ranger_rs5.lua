-- COLOSSEUM+ RANGER round 4 (COLOSSEUM_PLUS.md 49.9, "-- ranger4"): RANGER SPOT 5, MAIN QUEST "Ash on the Rim" - unlocks
-- the RANGER CALLS "CLIMB" (a ranger's RHYDON hauls Wes up / down a rock face when no party POKeMON knows ROCK CLIMB) and
-- "BURN" (MAGCARGO burns away a dry thorn thicket: the `bramble` obstacles, plus/ranger/RangerObstacles).
-- Giver: RANGER SOLENE VAUX (original; a disc character model by reference) at the CALDERA RIM POST, the east edge of R10's
-- GEOLOGISTS' CAMP flat (sited by survey: kit ranger1 out/s4 - level with the camp, clear of its tents / bench / scope,
-- between the camp and the road). Opens with the CINDER BADGE (badge 5 = ROCK CLIMB's stage), so CLIMB is held before the
-- first room that needs it (cinder_cave3's steps, 49.4).
-- Steps: talk to Solene -> restack the three SURVEY CAIRNS the brush fire toppled -> beat the RUSTFANG firebug -> back:
-- CLIMB + BURN. Then the thicket over the post's supply cache (a `bramble`) is the first thing BURN clears.
-- The post stands on the road through roadAdds (no edit to road_r10.lua); road units (x across, z along from Mt. Battle).
local OPEN = { flag = "hm.badge_5" }
local ASKED = { flag = "ranger_rs5.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs5.cairn" .. n, is = false } } } end
local PX, PZ, Y = -320, 3690, 50
local C1X, C1Z, C2X, C2Z, C3X, C3Z = -640, 3460, -590, 3800, -660, 3260
return {
  kind = "quest",
  id = "ranger_rs5",
  title = "Ash on the Rim",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r10", label = "ranger_rs5.where", x = PX, z = PZ },
  giver = "solene",
  flags = { "asked", "cairn1", "cairn2", "cairn3", "cairns", "done", "cache" },
  speakers = { solene = { name = "solene_name", npc = "rs5_solene" }, firebug = { name = "firebug_name", npc = "rs5_firebug" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "cairns", text = "step_cairns", flag = "cairns" },
    { id = "firebug", text = "step_firebug", flag = "beat_firebug" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r10",
    npcs = {
      { id = "rs5_solene", char = 13, x = PX, y = Y, z = PZ, f = 90, talk = "ranger_rs5.talk_solene", name = "ranger_rs5.solene_name", when = OPEN },
      { id = "rs5_firebug", char = 43, x = -600, y = Y, z = 3480, f = 60, trainer = "ranger_rs5.firebug", sight = 60,
        name = "ranger_rs5.firebug_name", when = { all = { ASKED, { flag = "ranger_rs5.cairns" } } } },
    },
    props = {
      { id = "rs5_tent", piece = "original.camp_tent", x = PX - 55, y = Y, z = PZ + 25, f = 90, when = OPEN },
      { id = "rs5_fire", piece = "original.campfire", x = PX - 20, y = Y, z = PZ - 32, f = 0, when = OPEN },
      { id = "rs5_crates", piece = "pyrite.crate_pair", x = PX - 50, y = Y, z = PZ - 40, f = 0, when = OPEN },
      -- the three toppled SURVEY CAIRNS (a spill of stones each, gone once restacked), looked at with A (walkIn = false)
      { id = "rs5_cairn1", piece = "desert.rock_shards", scale = 0.5, x = C1X, y = Y, z = C1Z, f = 30, solid = false, when = FIND(1) },
      { id = "rs5_cairn2", piece = "desert.rock_shards", scale = 0.5, x = C2X, y = Y, z = C2Z, f = 200, solid = false, when = FIND(2) },
      { id = "rs5_cairn3", piece = "desert.rock_shards", scale = 0.5, x = C3X, y = Y, z = C3Z, f = 110, solid = false, when = FIND(3) },
    },
    obstacles = {
      { id = "rs5_sign", kind = "sign", x = PX + 25, y = Y, z = PZ - 40, f = 90, look = "ranger1.post_sign", piece = "original3.signpost_old", when = OPEN },
      -- the thicket grown over the post's supply cache: the first `bramble` (BURN); burnt = for good, the cache once
      { id = "rs5_bramble", kind = "bramble", x = PX - 15, y = Y, z = PZ + 62, f = 30, r = 12, look = "ranger4.bramble_look", flag = "ranger_rs5.cache", item = 21, n = 2, when = OPEN },
    },
    triggers = {
      { id = "rs5_c1", x = C1X, y = Y, z = C1Z, w = 12, d = 12, script = "ranger_rs5.cairn1", when = FIND(1), walkIn = false },
      { id = "rs5_c2", x = C2X, y = Y, z = C2Z, w = 12, d = 12, script = "ranger_rs5.cairn2", when = FIND(2), walkIn = false },
      { id = "rs5_c3", x = C3X, y = Y, z = C3Z, w = 12, d = 12, script = "ranger_rs5.cairn3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_solene = function(p)
      p.speaker("solene")
      if p.flag("done") then p.say(p.flag("cache") and "solene_after" or "solene_after_cache"); return end
      if not p.flag("asked") then
        p.say("solene_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("cairns") then
        local n = (p.flag("cairn1") and 1 or 0) + (p.flag("cairn2") and 1 or 0) + (p.flag("cairn3") and 1 or 0)
        p.say("solene_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_firebug") then p.say("solene_firebug"); return end
      p.say("solene_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("solene")
      p.say("solene_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    cairn1 = function(p) if p.flag("cairn1") then return end; p.say("cairn_found"); p.setFlag("cairn1"); if p.flag("cairn2") and p.flag("cairn3") then p.setFlag("cairns"); p.say("cairns_all") end end,
    cairn2 = function(p) if p.flag("cairn2") then return end; p.say("cairn_found"); p.setFlag("cairn2"); if p.flag("cairn1") and p.flag("cairn3") then p.setFlag("cairns"); p.say("cairns_all") end end,
    cairn3 = function(p) if p.flag("cairn3") then return end; p.say("cairn_found"); p.setFlag("cairn3"); if p.flag("cairn1") and p.flag("cairn2") then p.setFlag("cairns"); p.say("cairns_all") end end,
  },
}
