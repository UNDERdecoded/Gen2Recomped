-- COLOSSEUM+ RANGER round 1 (COLOSSEUM_PLUS.md 49.3): RANGER SPOT 1, MAIN QUEST "Rockfall on the Mine Road" - unlocks
-- the RANGER CALL "SMASH" (a ranger's MACHOKE breaks a cracked rock when no party POKeMON knows ROCK SMASH).
-- Giver: RANGER TESS CALDWELL (original; a disc character model by reference) at the MINE ROAD POST, the south end of
-- R4's RUSTGATE MINE CAMP stop. Opens with the STRATA BADGE (badge 1 = the stage ROCK SMASH is usable from), so the call
-- is held before any place that needs it (49.5's audit). Steps: talk to Tess -> find her three SIGNAL FLARE cases the
-- rockfall scattered round the camp -> stop the RUSTFANG blaster who set the rockfall off -> back to Tess: SMASH.
-- The post itself (tent, sign, Tess, the blaster) stands on the road through roadAdds (no edit to road_r4.lua).
local OPEN = { flag = "hm.badge_1" }
local ASKED = { flag = "ranger_rs1.asked" }
local function FIND(n) return { all = { ASKED, { flag = "ranger_rs1.flare" .. n, is = false } } } end -- ranger2
local STOP_X, STOP_Z, Y = -760, 10500, 18 -- R4's rustgate_camp stop (road_r4.lua stops)
return {
  kind = "quest",
  id = "ranger_rs1",
  title = "Rockfall on the Mine Road",
  type = "main",
  offer = OPEN,
  offerHint = "offer_hint",
  where = { room = "plus:road_r4", label = "ranger_rs1.where", x = STOP_X + 20, z = STOP_Z - 170 },
  giver = "tess",
  flags = { "asked", "flare1", "flare2", "flare3", "flares", "done" },
  speakers = { tess = { name = "tess_name", npc = "rs1_tess" }, blaster = { name = "blaster_name", npc = "rs1_blaster" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked" },
    { id = "flares", text = "step_flares", flag = "flares" },
    { id = "blaster", text = "step_blaster", flag = "beat_blaster" },
    { id = "back", text = "step_back", flag = "done" },
  },
  roadAdds = {
    room = "plus:road_r4",
    npcs = {
      { id = "rs1_tess", char = 19, x = STOP_X + 20, y = Y, z = STOP_Z - 170, f = 0, talk = "ranger_rs1.talk_tess", name = "ranger_rs1.tess_name", when = OPEN },
      { id = "rs1_blaster", char = 43, x = STOP_X + 150, y = Y, z = STOP_Z + 190, f = 200, trainer = "ranger_rs1.blaster", sight = 60,
        name = "ranger_rs1.blaster_name", when = { all = { ASKED, { flag = "ranger_rs1.flares" } } } },
    },
    props = {
      { id = "rs1_tent", piece = "original.camp_tent", x = STOP_X - 30, y = Y, z = STOP_Z - 210, f = 20 },
      { id = "rs1_fire", piece = "original.campfire", x = STOP_X + 40, y = Y, z = STOP_Z - 215, f = 0 },
      { id = "rs1_crates", piece = "pyrite.crate_pair", x = STOP_X - 80, y = Y, z = STOP_Z - 160, f = 70 },
      { id = "rs1_case1", piece = "ranger2.flare_case", x = STOP_X - 150, y = Y, z = STOP_Z + 40, f = 30, solid = false, when = FIND(1) }, -- ranger2
      { id = "rs1_case2", piece = "ranger2.flare_case", x = STOP_X + 120, y = Y, z = STOP_Z + 90, f = 200, solid = false, when = FIND(2) }, -- ranger2
      { id = "rs1_case3", piece = "ranger2.flare_case", x = STOP_X - 60, y = Y, z = STOP_Z + 230, f = 110, solid = false, when = FIND(3) }, -- ranger2
    },
    obstacles = {
      { id = "rs1_sign", kind = "sign", x = STOP_X + 60, y = Y, z = STOP_Z - 150, f = 180, look = "ranger1.post_sign", piece = "original3.signpost_old" },
    },
    triggers = {
      -- ranger2: each find is a FLARE CASE lying on the ground (a prop, gone once picked up) looked at with A (walkIn = false:
      -- the build-right TRIGGERS rule, no text on bump); FIND(n) = asked and not yet found
      { id = "rs1_flare1", x = STOP_X - 150, y = Y, z = STOP_Z + 40, w = 12, d = 12, script = "ranger_rs1.flare1", when = FIND(1), walkIn = false },
      { id = "rs1_flare2", x = STOP_X + 120, y = Y, z = STOP_Z + 90, w = 12, d = 12, script = "ranger_rs1.flare2", when = FIND(2), walkIn = false },
      { id = "rs1_flare3", x = STOP_X - 60, y = Y, z = STOP_Z + 230, w = 12, d = 12, script = "ranger_rs1.flare3", when = FIND(3), walkIn = false },
    },
  },
  scripts = {
    talk_tess = function(p)
      p.speaker("tess")
      if p.flag("done") then p.say("tess_after"); return end
      if not p.flag("asked") then
        p.say("tess_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("flares") then
        local n = (p.flag("flare1") and 1 or 0) + (p.flag("flare2") and 1 or 0) + (p.flag("flare3") and 1 or 0)
        p.say("tess_waiting", { n = tostring(n) })
        return
      end
      if not p.flag("beat_blaster") then p.say("tess_blaster"); return end
      p.say("tess_thanks")
      p.speaker(nil)
      p.say("call_unlocked")
      p.speaker("tess")
      p.say("tess_explain")
      p.setFlag("done")
      p.setQuest("done")
    end,
    flare1 = function(p) if p.flag("flare1") then return end; p.say("flare_found"); p.setFlag("flare1"); if p.flag("flare2") and p.flag("flare3") then p.setFlag("flares"); p.say("flares_all") end end,
    flare2 = function(p) if p.flag("flare2") then return end; p.say("flare_found"); p.setFlag("flare2"); if p.flag("flare1") and p.flag("flare3") then p.setFlag("flares"); p.say("flares_all") end end,
    flare3 = function(p) if p.flag("flare3") then return end; p.say("flare_found"); p.setFlag("flare3"); if p.flag("flare1") and p.flag("flare2") then p.setFlag("flares"); p.say("flares_all") end end,
  },
}
