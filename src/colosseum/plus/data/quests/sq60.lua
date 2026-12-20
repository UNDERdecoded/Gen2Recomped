-- COLOSSEUM+ LEGENDS round 17: side quest SQ60 "Seeds for Tomorrow" (COL, chapter E10 - the GREEN AGE -> the TIME GROVE;
-- COLOSSEUM_PLUS.md 3.6 / 4). After the first purification CELEBI fusses at Wes's pockets: three seeds it has chosen - one
-- the opened VENUSAUR lets fall in the drowned grove, one from the tallest tree on the east slope, one where the river bends
-- under the west rise. Planted together in the ring of stones by CELEBI's glade, they become the TIME GROVE of the present
-- (the loop closes: nothing in the present changes - the grove was always theirs; the GROVE'S HEART shows the ring of the
-- three oldest trees). Reward: a MIRACLE SEED.
local function seed(n)
  return function(p)
    p.speaker(nil)
    if p.flag("s" .. n) then p.say("seed_gone"); return end
    p.setFlag("s" .. n)
    p.say("seed_" .. n)
    local have = 0
    for k = 1, 3 do if p.flag("s" .. k) then have = have + 1 end end
    p.say(have < 3 and "seed_more" or "seed_all", { n = have })
  end
end
return {
  kind = "quest",
  id = "sq60",
  title = "Seeds for Tomorrow",
  type = "side",
  chapter = "E10",
  offer = { flag = "e10.purified" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e10_valley", x = 44, z = 194, label = "sq60.where" },
  giver = "celebi",
  flags = { "asked", "s1", "s2", "s3", "done", "seen_ring" },
  speakers = { celebi = { name = "celebi_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e10_valley", x = 44, z = 194 } },
    { id = "s1", text = "step_s1", flag = "s1", where = { room = "plus:e10_valley", x = -96, z = -240 } },
    { id = "s2", text = "step_s2", flag = "s2", where = { room = "plus:e10_valley", x = 196, z = 210 } },
    { id = "s3", text = "step_s3", flag = "s3", where = { room = "plus:e10_valley", x = -150, z = 140 } },
    { id = "plant", text = "step_plant", flag = "done", where = { room = "plus:e10_valley", x = -14, z = 186 } },
  },
  scripts = {
    -- CELEBI's fuss (the glade trigger beside CELEBI, once the stone has done its work)
    ask = function(p)
      p.speaker(nil)
      if p.flag("asked") then return end
      p.say("celebi_fuss")
      p.setFlag("asked"); p.setQuest("active")
      p.say("celebi_seeds")
    end,
    seed1 = seed(1), seed2 = seed(2), seed3 = seed(3),
    plant = function(p)
      p.speaker(nil)
      if p.flag("done") then p.say("ring_grown"); return end
      p.say("ring_look")
      if not (p.flag("s1") and p.flag("s2") and p.flag("s3")) then p.say("ring_need"); return end
      if not p.yesno("ring_ask") then return end
      if p.scenePlay then
        p.scenePlay(nil, {
          { on = "sq60_stones", frame = "medium", from = 0, elev = 14, secs = 1.6, say = "ring_plant" },
          { on = { "sq60_stones", "player" }, frame = "wide", from = 20, elev = 24, secs = 1.6, say = "ring_celebi" },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_ring", who = "rui" },
        })
      else p.say("ring_plant") end
      p.setFlag("done"); p.setQuest("done")
      p.giveItem(205, 1) -- MIRACLE SEED
      p.say("ring_reward")
    end,
    -- the GROVE'S HEART, the present: the ring of the three oldest trees
    old_ring = function(p)
      p.speaker(nil)
      p.say("old_ring")
      if not p.flag("seen_ring") then p.setFlag("seen_ring"); p.speaker("rui"); p.say("rui_old_ring") end
    end,
  },
}
