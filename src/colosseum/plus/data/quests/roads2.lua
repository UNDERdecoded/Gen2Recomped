-- COLOSSEUM+ OPEN ROAD, ROAD round 2 (COLOSSEUM_PLUS.md 15.15): the scripts of the round-2 road content: outposts (rest houses, marts, side quests, enemy
-- compounds' bosses), road events (forced battles that stop the bike, road/RoadEvents), roadside lines, the item
-- finds (road/RoadFinds). Original lines only (text/en/roads2.lua). Not a tracked quest (no offer).
local function rest(nameKey, id)
  return function(p)
    p.say(id .. "_rest_hello")
    if p.yesno("rest") then p.heal(); p.say("rested") end
    if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
  end
end
local function mart(id, n)
  return function(p)
    p.say(id .. "_clerk_hello")
    if p.mart then p.mart(n) end
    p.say("clerk_bye")
  end
end
-- a side quest: find a hidden item somewhere on the road (road/RoadFinds' flag), bring the news, get a reward
local function quest(id, find, reward, n)
  return function(p)
    if p.flag(id .. "_rewarded") then p.say(id .. "_q_done"); return end
    if p.flag("_find_" .. find) then
      p.say(id .. "_q_thanks")
      if p.giveItem(reward, n) then p.setFlag(id .. "_rewarded") end
      return
    end
    p.say(id .. "_q_ask")
    p.setFlag(id .. "_asked")
  end
end
-- an ENEMY OUTPOST's boss: beaten = the compound is cleared (its guards leave, the freed people and a ranger come)
local function boss(id, trainer, loot)
  return function(p)
    if p.flag(id .. "_cleared") then p.say(id .. "_boss_gone"); return end
    p.say(id .. "_boss_stop")
    local r = p.trainer(trainer)
    if r == "won" then
      p.say(id .. "_boss_win")
      p.setFlag(id .. "_cleared")
      p.giveItem(loot, 2)
    else p.say(id .. "_boss_lose") end
  end
end
local function line(id) return function(p) p.say(id .. "_line") end end
-- a ROAD EVENT (road/RoadEvents stops the bike; this runs on foot): its trainer, then the + flag on a win
local function event(id, trainer)
  return function(p)
    if p.flag(id .. "_cleared") then p.say(id .. "_gone"); return end
    p.say(trainer .. "_intro")
    local r = p.trainer(trainer)
    if r == "won" then p.say(trainer .. "_after"); p.setFlag(id .. "_cleared") else p.say(id .. "_wins") end
  end
end
return {
  kind = "quest",
  id = "roads2",
  title = "The open road (round 2)",
  placeholder = true,
  flags = {
    "busstop_asked",
    "busstop_rewarded",
    "isle_asked",
    "isle_rewarded",
    "r1_patrol_cleared",
    "r4_ambush_cleared",
    "r5_patrol_cleared",
    "r8_convoy_cleared",
    "r9_chase_cleared",
    "research_asked",
    "research_rewarded",
    "riverbend_asked",
    "riverbend_rewarded",
    "rustgate_asked",
    "rustgate_rewarded",
    "sable_ranch_asked",
    "sable_ranch_rewarded",
    "scrapyard_cleared",
    "wash_depot_cleared",
  },
  scripts = {
    find_empty = function(p) p.say("find_empty") end,
    rest_sable_ranch = rest("sable_ranch_nurse_name", "sable_ranch"),
    mart_sable_ranch = mart("sable_ranch", 2),
    quest_sable_ranch = quest("sable_ranch", "r1_spur", 69, 1),
    line_sable_ranch_folk1 = line("sable_ranch_folk1"),
    line_sable_ranch_folk2 = line("sable_ranch_folk2"),
    line_sable_ranch_folk3 = line("sable_ranch_folk3"),
    ev_r1_patrol = event("r1_patrol", "r1_ev"),
    boss_wash_depot = boss("wash_depot", "roads2.depot_admin", 24),
    mart_wash_depot = mart("wash_depot", 4),
    line_wash_depot_folk1 = line("wash_depot_folk1"),
    line_wash_depot_folk2 = line("wash_depot_folk2"),
    ranger_wash_depot = rest("wash_depot_ranger_name", "wash_depot_ranger"),
    rest_rustgate = rest("rustgate_nurse_name", "rustgate"),
    mart_rustgate = mart("rustgate", 5),
    quest_rustgate = quest("rustgate", "r4_lamp", 64, 1),
    line_rustgate_folk1 = line("rustgate_folk1"),
    line_rustgate_folk2 = line("rustgate_folk2"),
    line_rustgate_folk3 = line("rustgate_folk3"),
    ev_r4_ambush = event("r4_ambush", "r4_ev"),
    rest_riverbend = rest("riverbend_nurse_name", "riverbend"),
    mart_riverbend = mart("riverbend", 6),
    quest_riverbend = quest("riverbend", "r5_charm", 68, 1),
    line_riverbend_folk1 = line("riverbend_folk1"),
    line_riverbend_folk2 = line("riverbend_folk2"),
    line_riverbend_folk3 = line("riverbend_folk3"),
    ev_r5_patrol = event("r5_patrol", "r5_ev"),
    rest_research = rest("research_nurse_name", "research"),
    mart_research = mart("research", 7),
    quest_research = quest("research", "r6_disk", 65, 1),
    line_research_folk1 = line("research_folk1"),
    line_research_folk2 = line("research_folk2"),
    line_research_folk3 = line("research_folk3"),
    rest_busstop = rest("busstop_nurse_name", "busstop"),
    mart_busstop = mart("busstop", 8),
    quest_busstop = quest("busstop", "r8_ticket", 66, 1),
    line_r8b_trader = line("r8b_trader"),
    line_r8b_scholar = line("r8b_scholar"),
    line_r8b_ferry = line("r8b_ferry"),
    line_r8b_farmer = line("r8b_farmer"),
    line_busstop_folk1 = line("busstop_folk1"),
    line_busstop_folk2 = line("busstop_folk2"),
    line_busstop_folk3 = line("busstop_folk3"),
    ev_r8_convoy = event("r8_convoy", "r8_ev"),
    boss_scrapyard = boss("scrapyard", "roads2.scrap_boss", 25),
    mart_scrapyard = mart("scrapyard", 9),
    line_scrapyard_folk1 = line("scrapyard_folk1"),
    line_scrapyard_folk2 = line("scrapyard_folk2"),
    ranger_scrapyard = rest("scrapyard_ranger_name", "scrapyard_ranger"),
    ev_r9_chase = event("r9_chase", "r9_ev"),
    rest_isle = rest("isle_nurse_name", "isle"),
    mart_isle = mart("isle", 10),
    quest_isle = quest("isle", "sea_bar_hidden", 70, 1),
    line_isle_folk1 = line("isle_folk1"),
    line_isle_folk2 = line("isle_folk2"),
    line_isle_folk3 = line("isle_folk3"),
  },
}
