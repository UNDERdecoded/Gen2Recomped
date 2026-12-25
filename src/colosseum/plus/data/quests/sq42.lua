-- COLOSSEUM+ LEGENDS round 13: side quest SQ42 "Farewells" (NPC, chapter I8; COLOSSEUM_PLUS.md 4). On the eve of the tower,
-- four people Wes met on the way have come to say goodbye, one in each town: OSSIE (I7's lamp man, retired to watch Phenac's
-- fountains), DEPUTY RHEA (I3's SQ20, back on her beat in Pyrite), OLD TOBIN (I5's hermit, down from Mt. Battle to Agate) and
-- MERRIT (I7's collector, at his stall in the Under). Each farewell is a short scene (the camera over that town). Any order
-- (step.npc: the quest markers stand over every one still waiting). The fourth gives the plan's RARE CANDY.
local OFFER = { discFlag = 1117 }
local function bye(who, n, shots)
  return function(p)
    p.speaker(who)
    if p.flag(who) then p.say(who .. "_again"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    if shots and p.sceneCam and p.lock and not p.flag("scene_" .. who) then
      p.setFlag("scene_" .. who)
      p.lock(); p.wait(0.2); p.sceneBars(true)
      for i, s in ipairs(shots) do
        p.sceneCam({ eye = s.eye, at = s.at, secs = (i == 1) and 0 or (s.secs or 1.8) })
        p.wait(((i == 1) and 0 or (s.secs or 1.8)) + (s.hold or 0.5))
      end
      p.say(who .. "_bye")
      p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
    else p.say(who .. "_bye") end
    p.setFlag(who)
    local n2 = 0
    for _, k in ipairs({ "ossie", "rhea", "tobin", "merrit" }) do if p.flag(k) then n2 = n2 + 1 end end
    if n2 >= 4 and not p.flag("done") then
      p.speaker(nil); p.say("all_said")
      p.giveItem(68, 1) -- RARE CANDY (the plan's SQ42 reward)
      p.setFlag("done"); p.setQuest("done")
    end
  end
end
return {
  kind = "quest",
  id = "sq42",
  title = "Farewells",
  type = "side",
  chapter = "I8",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 0, z = 0, label = "sq42.where" },
  giver = "rhea",
  flags = { "asked", "ossie", "rhea", "tobin", "merrit", "scene_ossie", "scene_rhea", "scene_tobin", "scene_merrit", "done" },
  speakers = {
    ossie = { name = "ossie_name", npc = "sq42_ossie" }, rhea = { name = "rhea_name", npc = "sq42_rhea" },
    tobin = { name = "tobin_name", npc = "sq42_tobin" }, merrit = { name = "merrit_name", npc = "sq42_merrit" },
  },
  steps = {
    { id = "ossie", text = "step_ossie", flag = "ossie", npc = "sq42_ossie", where = { room = "M1_out", x = 60, z = 250 } },
    { id = "rhea", text = "step_rhea", flag = "rhea", npc = "sq42_rhea", where = { room = "M2_out", x = 42, z = 190 } }, -- townfit1: was 66,196
    { id = "tobin", text = "step_tobin", flag = "tobin", npc = "sq42_tobin", where = { room = "M3_out", x = -96, z = 168 } },
    { id = "merrit", text = "step_merrit", flag = "merrit", npc = "sq42_merrit", where = { room = "M4_out", x = 76, z = -80 } },
  },
  scripts = {
    -- (each scene, by subject (scenes interim rule 2026-12-19): the person from the field camera's own line (eye south of and
    -- above them - the disc town's geometry never stands there), then the same line pulled back and up: the town round them)
    talk_ossie = bye("ossie", 1, { { eye = { 60, 62, 298 }, at = { 60, 14, 250 }, hold = 0.3 }, { eye = { 60, 92, 334 }, at = { 60, 12, 250 }, secs = 2.6, hold = 0.6 } }),
    talk_rhea = bye("rhea", 2, { { eye = { 66, 62, 244 }, at = { 66, 14, 196 }, hold = 0.3 }, { eye = { 66, 92, 280 }, at = { 66, 12, 196 }, secs = 2.6, hold = 0.6 } }),
    talk_tobin = bye("tobin", 3, { { eye = { -96, 102, 216 }, at = { -96, 54, 168 }, hold = 0.3 }, { eye = { -96, 132, 252 }, at = { -96, 52, 168 }, secs = 2.6, hold = 0.6 } }),
    talk_merrit = bye("merrit", 4, { { eye = { 76, 62, -32 }, at = { 76, 14, -80 }, hold = 0.3 }, { eye = { 76, 92, 4 }, at = { 76, 12, -80 }, secs = 2.6, hold = 0.6 } }),
  },
}
