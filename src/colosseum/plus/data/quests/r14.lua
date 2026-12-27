-- COLOSSEUM+ POSTGAME round 15: the scripts and the mouth of R14 THE GLASS FLATS (COLOSSEUM_PLUS.md 15.3: (deep desert) -> Glass
-- Labyrinth, opens with E14). Not a tracked quest (no offer). THE GLASS ROAD MOUTH on R1 (legends/LegendRoad roadMark + newDoor;
-- LegendEntries reserves "r14:to_road_r14" on R1 after E2's cell and ROAD-HM's way-back): on the rider's right 1,600 u past E14's
-- own turn-off. It opens with E14 THE GLASS LABYRINTH (`e14.asked` or `e14.done`). The road room (plus:road_r14) is joined at both
-- ends by umbral/R13Road: its a end leads back onto R1 by this mouth, its b end into the labyrinth flats (roomAdds below: a gate at
-- the flats' south-east, beside E14's own track to R1).
local OPEN = { all = { { any = { { flag = "e14.asked" }, { flag = "e14.done" } } }, { credits = true } } } -- cpcred1: E14 is pre-credits now; the post-game road R14 (Lv 66-75) waits for the credits
return {
  kind = "quest",
  id = "r14",
  title = "R14 The Glass Flats",
  placeholder = true,
  flags = { "met_tracker" },
  speakers = { tracker = { name = "tracker_name", npc = "r14_tracker" } },
  roadMark = {
    room = "plus:road_r1", door = "to_road_r14", open = OPEN,
    newDoor = { x = -1420, y = 0, z = 13400, r = 14, h = 4000, to = { room = "plus:road_r14", entry = 4 } },
    newEntry = { at = { -1320, 0, 13400, 90 } },
    decor = {
      { "original.road_gate_post", -1380, 13364, 90, 1.0 }, { "original.road_gate_post", -1380, 13436, 90, 1.0 },
      { "original3.lantern_post", -1356, 13340, 90, 1.0 }, { "original3.lantern_post", -1356, 13460, 90, 1.0 },
      { "glasslab.fulgurite", -1470, 13300, 0, 0.9 }, { "glasslab.shards", -1480, 13520, 60, 0.7 },
    },
    sand = { { -1380, 13400, 240 } },
    gate = { id = "r14_road_gate", piece = "original.road_barrier", x = -1380, y = 0, z = 13400, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -1380, z0 = 13340, z1 = 13460, depth = 40 } },
    trigger = { id = "r14_road_closed", x = -1362, z = 13400, w = 14, d = 40, script = "r14.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r1",
    obstacles = {
      { id = "r14_sign_r1", kind = "sign", x = -1330, y = 0, z = 13490, f = 60, look = "r14.sign_road", piece = "original3.signpost_old", _legendSign = "r14" },
    },
  },
  -- the labyrinth flats' south-east gate: beside E14's own track in from R1, the glass road's way in (door) and out (entry, keyed)
  roomAdds = {
    { room = "plus:e14_flats",
      doors = { { id = "to_road_r14", x = 96, y = 0, z = 438, r = 10, to = { room = "plus:road_r14", entry = 5 } } },
      entries = { { key = "r14:flats_south", at = { 92, 0, 404, 180 } } },
      obstacles = { { id = "r14_flats_sign", kind = "sign", x = 124, y = 0, z = 420, f = 180, look = "r14.sign_flats", piece = "original3.signpost_old" } },
      props = {
        { id = "r14_fgate_post1", piece = "original.road_gate_post", x = 74, y = 0, z = 444, f = 180 },
        { id = "r14_fgate_post2", piece = "original.road_gate_post", x = 118, y = 0, z = 444, f = 180 },
      } },
  },
  scripts = {
    gate_closed = function(p) if not (p.flag("e14.asked") or p.flag("e14.done")) then p.speaker(nil); p.say("gate_closed") end end,
    talk_tracker = function(p)
      p.speaker("tracker")
      if not p.flag("met_tracker") then p.say("tracker_hello"); p.setFlag("met_tracker") else p.say("tracker_again") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("tracker_bye")
    end,
  },
}
