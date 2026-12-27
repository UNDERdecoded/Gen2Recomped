-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2, user 2026-12-26): the scripts and the mouth of R16 THE BRIGHTVEIN CUT (rooms/road_r16.lua).
-- Not a tracked quest (no offer). THE BRIGHTVEIN MOUTH on R4 (legends/LegendRoad roadMark + newDoor; LegendEntries reserves
-- "r16:to_road_r16" on R4, LAST): in R4's canyon (2,400-9,200), on its east wall at road z 5,600 - between the J1 quarry door
-- (z 4,300) and ROAD-HM's SEALED ADIT (z 6,800). R4's road line stands at x ~610 there and the canyon floor
-- runs 250 u either side: the mouth is cut into the wall's foot at x 850. It opens with chapter I9's offer (disc flag 1117,
-- READ ONLY; or once DELL's letter was read); before that a chained survey gate holds and the closed line plays.
-- The road room is joined at both ends by umbral/R13Road: a end back onto R4 by this mouth, b end into the claim yard.
local OPEN = { any = { { discFlag = 1117 }, { flag = "i9.told" } } }
return {
  kind = "quest",
  id = "r16",
  title = "R16 The Brightvein Cut",
  placeholder = true,
  flags = { "met_camp" },
  speakers = { camp = { name = "camp_name", npc = "r16_ranger" } },
  roadMark = {
    room = "plus:road_r4", door = "to_road_r16", open = OPEN,
    -- cpmine2 (roadhm1 fix): moved from z 6800 (ROAD-HM's SEALED ADIT rh1_r4_gate stands there) to z 5600 (road x ~610)
    newDoor = { x = 850, y = 0, z = 5600, r = 14, h = 4000, to = { room = "plus:road_r16", entry = 4 } },
    newEntry = { at = { 760, 0, 5600, 270 } },
    decor = {
      { "original.road_gate_post", 810, 5564, 90, 1.0 }, { "original.road_gate_post", 810, 5636, 90, 1.0 },
      { "lights.street_lamp", 790, 5530, 270, 1.0 }, { "league3.shoring_frame", 860, 5600, 90, 0.7 },
      { "desert.rock_shards", 820, 5500, 40, 0.9 }, { "glasslab.shards", 840, 5700, 120, 0.6 },
    },
    gate = { id = "r16_road_gate", piece = "original.road_barrier", x = 810, y = 0, z = 5600, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = 810, z0 = 5540, z1 = 5660, depth = 40 } },
    trigger = { id = "r16_road_closed", x = 792, z = 5600, w = 14, d = 40, script = "r16.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r4",
    obstacles = { { id = "r16_sign_r4", kind = "sign", x = 760, y = 0, z = 5700, f = 270, look = "r16.sign_road", piece = "original3.signpost_old" } },
  },
  roomAdds = {
    { room = "plus:i9_claim",
      doors = { { id = "to_road_r16", x = 0, y = 0, z = 292, r = 16, to = { room = "plus:road_r16", entry = 5 } } },
      entries = { { key = "r16:claim_south", at = { 0, 0, 250, 180 } } } },
  },
  scripts = {
    gate_closed = function(p)
      if not (p.discFlag(1117) or p.flag("i9.told")) then p.speaker(nil); p.say("i9.gate_closed") end
    end,
    talk_camp = function(p)
      p.speaker("camp")
      if not p.flag("met_camp") then p.say("camp_hello"); p.setFlag("met_camp") else p.say("camp_again") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("camp_bye")
    end,
  },
}
