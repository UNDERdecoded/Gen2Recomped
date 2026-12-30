-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26: "We probably need a road heading to it"): the scripts and the mouth of
-- R15 THE CRASH ROAD (rooms/road_r15.lua). Not a tracked quest (no offer). THE CRASH ROAD MOUTH on R1 (legends/LegendRoad
-- roadMark + newDoor; LegendEntries reserves "r15:to_road_r15" on R1, after R14's): on the rider's right 300 u off the road,
-- west of the Sable Flats relay hut. It opens with THE AERIE WRECK's offer (quests/cpwreck.lua: Mt. Battle's story + HM02 +
-- two badges before the credits; any time after them). Before that a road barrier holds and the closed line plays.
-- The road room is joined at both ends by umbral/R13Road: a end back onto R1 by this mouth, b end into the ruins field's east
-- track (roomAdds below).
local EARLY = { all = { { credits = false }, { discFlag = 1071 }, { flag = "hm_strength.done" }, { badges = 2 } } }
local OPEN = { any = { EARLY, { credits = true }, { flag = "cpwreck.asked" } } }
return {
  kind = "quest",
  id = "r15",
  title = "R15 The Crash Road",
  placeholder = true,
  flags = { "met_camp" },
  speakers = { camp = { name = "camp_name", npc = "r15_quartermaster" } },
  roadMark = {
    room = "plus:road_r1", door = "to_road_r15", open = OPEN,
    newDoor = { x = -300, y = 0, z = 9300, r = 14, h = 4000, to = { room = "plus:road_r15", entry = 4 } },
    newEntry = { at = { -200, 0, 9300, 90 } },
    decor = {
      { "original.road_gate_post", -260, 9264, 90, 1.0 }, { "original.road_gate_post", -260, 9336, 90, 1.0 },
      { "original3.lantern_post", -236, 9240, 90, 1.0 }, { "crawler.racks", -360, 9200, 30, 0.7 }, { "glasslab.shards", -380, 9420, 60, 0.6 },
    },
    sand = { { -260, 9300, 220 } },
    gate = { id = "r15_road_gate", piece = "original.road_barrier", x = -260, y = 0, z = 9300, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -260, z0 = 9240, z1 = 9360, depth = 40 } },
    trigger = { id = "r15_road_closed", x = -242, z = 9300, w = 14, d = 40, script = "r15.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r1",
    obstacles = { { id = "r15_sign_r1", kind = "sign", x = -210, y = 0, z = 9390, f = 60, look = "r15.sign_road", piece = "original3.signpost_old" } },
  },
  roomAdds = {
    { room = "plus:aerie_ruins",
      doors = { { id = "to_road_r15", x = 428, y = 0, z = 120, r = 14, to = { room = "plus:road_r15", entry = 5 } } },   -- (the canyon edge stands ~20 u in from x1)
      entries = { { key = "r15:ruins_east", at = { 390, 0, 120, 270 } } } },
  },
  scripts = {
    gate_closed = function(p)
      if not (p.flag("cpwreck.asked") or (p.discFlag(1071) and p.flag("hm_strength.done") and p.badges() >= 2) or p.discFlag(1144)) then
        p.speaker(nil); p.say("gate_closed")
      end
    end,
    talk_camp = function(p)
      p.speaker("camp")
      if not p.flag("met_camp") then p.say("camp_hello"); p.setFlag("met_camp") else p.say("camp_again") end
      if not p.flag("cpwreck.asked") then p.setFlag("cpwreck.asked") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("camp_bye")
    end,
  },
}
