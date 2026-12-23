-- COLOSSEUM+ ENEMY CAMPS round 1 (COLOSSEUM_PLUS.md 47): side quest CAMP1 "The Rustfang Ring" - five poacher camps of the
-- RUSTFANG RING on the open roads, each holding one POKeMON in a cage. Beat the camp (lookout, gate guard, patrol, RING BOSS),
-- break the cage with a party POKeMON of the right type, and the freed POKeMON joins Wes. The camps' places, people, cages and
-- the scenes are plus/enemycamp (EnemyCamp places them on the roads at load; CampScript gives these scripts their p.camp*
-- calls - quest scripts have no `require`). Original lines (text/en/camp1.lua).
local IDS = { "scrub", "talus", "fern", "salt", "rime" }
local ROAD = { scrub = "plus:road_r2", talus = "plus:road_r4", fern = "plus:road_r5", salt = "plus:road_r6", rime = "plus:ice_road" }
local Z = { scrub = 15600, talus = 11600, fern = 6000, salt = 12000, rime = 10000 }

local flags, steps, speakers, scripts = {}, {}, {}, {}
for _, id in ipairs(IDS) do
  for _, w in ipairs({ "seen", "alarm", "cleared", "broken", "pending", "claimed" }) do flags[#flags + 1] = id .. "_" .. w end
  -- (EnemyCamp.apply fills each step's `where.x` with the camp's real place on its road)
  steps[#steps + 1] = { id = "free_" .. id, text = "step_" .. id, flag = id .. "_claimed", where = { room = ROAD[id], x = 0, z = Z[id] } }
  speakers["look_" .. id] = { name = id .. "_lookout_name", npc = "camp1_" .. id .. "_lookout" }
  speakers["guard_" .. id] = { name = id .. "_guard_name", npc = "camp1_" .. id .. "_guard" }
  speakers["patrol_" .. id] = { name = id .. "_patrol_name", npc = "camp1_" .. id .. "_patrol" }
  speakers["boss_" .. id] = { name = id .. "_boss_name", npc = "camp1_" .. id .. "_boss" }
  scripts["reveal_" .. id] = function(p) p.campReveal(id) end
  scripts["alarm_" .. id] = function(p) p.campAlarm(id) end
  scripts["lookout_" .. id] = function(p) p.campLookout(id) end
  scripts["grunt_" .. id .. "_guard"] = function(p) p.campGrunt(id, "guard") end
  scripts["grunt_" .. id .. "_patrol"] = function(p) p.campGrunt(id, "patrol") end
  scripts["boss_" .. id] = function(p) p.campBoss(id) end
  scripts["cage_" .. id] = function(p) p.campCage(id) end
  scripts["throw_" .. id] = function(p, arg) p.campCage(id, arg) end -- camp2: a POKeMON thrown at the cage (BUILD's throw)
end
flags[#flags + 1] = "done"

return {
  kind = "quest",
  id = "camp1",
  title = "The Rustfang Ring",
  type = "side",
  chapter = "I2",
  offerHint = "offer_hint",
  doneHint = "done_hint",
  flags = flags,
  vars = { "cleared_n", "freed_n" },
  speakers = speakers,
  steps = steps,
  scripts = scripts,
}
