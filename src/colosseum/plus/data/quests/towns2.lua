-- COLOSSEUM+ assets round 2 (asset library): the people of the new areas built from the building kit - Phenac's
-- Canal Terrace, Pyrite's Scrap Market, Saltwind Cove (rest house heal + save, the stores' marts through p.mart:
-- the disc's own mart windows and lists, assets/Buildings.installScript). Not a tracked quest (placeholder: no offer,
-- no JOURNAL entry). Original lines only (text/en/towns2.lua).
local function line(sp, key) return function(p) p.speaker(sp); p.say(key) end end
return {
  kind = "quest",
  id = "towns2",
  title = "New districts and Saltwind Cove",
  placeholder = true,
  flags = { "met_nurse" },
  speakers = {
    mother = { name = "canal_mother_name", npc = "canal_mother" }, clerk = { name = "clerk_name", npc = "canal_clerk" },
    keeper = { name = "canal_keeper_name", npc = "canal_keeper" }, girl = { name = "girl_name", npc = "canal_girl" },
    scholar = { name = "scholar_name", npc = "canal_scholar" }, junk = { name = "junk_name", npc = "junk_clerk" },
    tinker = { name = "tinker_name", npc = "tinker" }, stall_a = { name = "stall_name", npc = "stall_keeper_a" },
    stall_b = { name = "stall_name", npc = "stall_keeper_b" }, mkid = { name = "kid_name", npc = "market_kid" },
    nurse = { name = "nurse_name", npc = "cove_nurse" }, cclerk = { name = "clerk_name", npc = "cove_clerk" },
    gran = { name = "gran_name", npc = "fisher_gran" }, fisher = { name = "fisher_name", npc = "old_fisher" },
    worker = { name = "worker_name", npc = "dock_worker" }, boy = { name = "kid_name", npc = "cove_boy" },
    lady = { name = "lady_name", npc = "cove_lady" },
  },
  scripts = {
    talk_canal_mother = line("mother", "canal_mother"),
    talk_canal_keeper = line("keeper", "canal_keeper"),
    talk_canal_girl = line("girl", "canal_girl"),
    talk_canal_scholar = line("scholar", "canal_scholar"),
    talk_canal_clerk = function(p)
      p.speaker("clerk"); p.say("clerk_hello")
      if p.mart then p.mart(1) end
      p.speaker("clerk"); p.say("clerk_bye")
    end,
    talk_junk_clerk = function(p)
      p.speaker("junk"); p.say("junk_hello")
      if p.mart then p.mart(5) end
      p.speaker("junk"); p.say("junk_bye")
    end,
    talk_tinker = line("tinker", "tinker"),
    talk_stall_a = line("stall_a", "stall_a"),
    talk_stall_b = line("stall_b", "stall_b"),
    talk_market_kid = line("mkid", "market_kid"),
    talk_cove_nurse = function(p)
      p.speaker("nurse")
      if not p.flag("met_nurse") then p.say("nurse_hello"); p.setFlag("met_nurse") else p.say("nurse_again") end
      if p.yesno("nurse_rest") then p.heal(); p.say("nurse_rested") end
      if p.yesno("nurse_save") then if p.save() then p.say("nurse_saved") else p.say("nurse_not_saved") end end
    end,
    talk_cove_clerk = function(p)
      p.speaker("cclerk"); p.say("cove_clerk_hello")
      if p.mart then p.mart(3) end
      p.speaker("cclerk"); p.say("clerk_bye")
    end,
    talk_fisher_gran = line("gran", "fisher_gran"),
    talk_old_fisher = line("fisher", "old_fisher"),
    talk_dock_worker = line("worker", "dock_worker"),
    talk_cove_boy = line("boy", "cove_boy"),
    talk_cove_lady = line("lady", "cove_lady"),
  },
}
