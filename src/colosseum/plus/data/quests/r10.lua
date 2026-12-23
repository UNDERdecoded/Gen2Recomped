-- COLOSSEUM+ POSTGAME round 15: the scripts and the gates of R10 THE CALDERA ROAD (COLOSSEUM_PLUS.md 15.3: (east) -> Sunscar
-- Caldera, opens with E4). Not a tracked quest (no offer). THE CALDERA ROAD GATE on R5 (legends/LegendRoad roadMark + newDoor;
-- LegendEntries reserves "r10:to_road_r10" on R5 after the earlier keys and E2's cells): on the rider's right 1,070 u before
-- Mt. Battle, clear of the volcanic stretch's lava pools. It opens with E4 THE DRY SEASON (`e4.asked`, `e4.wells` or `e4.done`).
-- The road room (plus:road_r10) hands its a end to Mt. Battle itself and its b end (umbral/R13Road M.JOINS) to the SUNSCAR
-- CALDERA's RIM TRAIL landing (roomAdds below: a road gate beside the trail down to Cinderstep).
local OPEN = { any = { { flag = "e4.asked" }, { flag = "e4.wells" }, { flag = "e4.done" } } }
return {
  kind = "quest",
  id = "r10",
  title = "R10 The Caldera Road",
  placeholder = true,
  flags = { "met_geologist" },
  speakers = { geologist = { name = "geologist_name", npc = "r10_geologist" } },
  roadMark = {
    room = "plus:road_r5", door = "to_road_r10", open = OPEN,
    newDoor = { x = -440, y = 0, z = 24400, r = 14, h = 4000, to = { room = "plus:road_r10", entry = 4 } },
    newEntry = { at = { -340, 0, 24400, 90 } },
    decor = {
      { "original.road_gate_post", -400, 24364, 90, 1.0 }, { "original.road_gate_post", -400, 24436, 90, 1.0 },
      { "original3.lantern_post", -376, 24340, 90, 1.0 }, { "original3.lantern_post", -376, 24460, 90, 1.0 },
      { "mt_battle.magma_rock", -480, 24290, 0, 1.2 }, { "mt_battle.magma_rock", -480, 24520, 180, 1.1 },
      { "original3.lava_vent", -520, 24600, 0, 0.8, solid = false },
    },
    sand = { { -400, 24400, 240 } },
    gate = { id = "r10_road_gate", piece = "original.road_barrier", x = -400, y = 0, z = 24400, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -400, z0 = 24340, z1 = 24460, depth = 40 } },
    trigger = { id = "r10_road_closed", x = -382, z = 24400, w = 14, d = 40, script = "r10.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r5",
    obstacles = {
      { id = "r10_sign_r5", kind = "sign", x = -350, y = 0, z = 24490, f = 60, look = "r10.sign_road", piece = "original3.signpost_old", _legendSign = "r10" },
    },
  },
  -- the SUNSCAR CALDERA's RIM TRAIL landing: the trail's south end, where the road to Mt. Battle leaves the way down to Cinderstep
  roomAdds = {
    { room = "plus:e4_rim",
      doors = { { id = "to_road_r10", x = 0, y = 0, z = 300, r = 10, to = { room = "plus:road_r10", entry = 5 } } },
      entries = { { key = "r10:caldera_road", at = { 0, 0, 280, 180 } } },
      obstacles = { { id = "r10_rim_sign", kind = "sign", x = 30, y = 0, z = 284, f = 0, look = "r10.sign_rim", piece = "original3.signpost_old" } },
      props = {
        { id = "r10_rgate_lamp1", piece = "original3.lantern_post", x = -14, y = 0, z = 292, f = 0, solid = false },   -- (the gap between the landing's two south rocks is the gate)
        { id = "r10_rgate_lamp2", piece = "original3.lantern_post", x = 14, y = 0, z = 292, f = 0, solid = false },
      } },
  },
  scripts = {
    gate_closed = function(p) if not (p.flag("e4.asked") or p.flag("e4.wells") or p.flag("e4.done")) then p.speaker(nil); p.say("gate_closed") end end,
    talk_geologist = function(p)
      p.speaker("geologist")
      if not p.flag("met_geologist") then p.say("geologist_hello"); p.setFlag("met_geologist") else p.say("geologist_again") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("geologist_bye")
    end,
  },
}
