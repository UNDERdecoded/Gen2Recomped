-- COLOSSEUM+ POSTGAME round 15: the scripts and the gates of R12 THE HIGHMESA CLIMB (COLOSSEUM_PLUS.md 15.3: Agate -> Highmesa
-- plateau, opens with E6). Not a tracked quest (no offer). THE HIGHMESA CLIMB GATE on R5 (legends/LegendRoad roadMark + newDoor;
-- LegendEntries reserves "r12:to_road_r12" on R5 after R10's gate): on the rider's right 1,450 u out of Agate. It opens with E6
-- HIGHMESA (`e6.asked`, `e6.arrived` or `e6.done`). The road room (plus:road_r12) hands its a end to Agate itself and its b end
-- (umbral/R13Road M.JOINS) to the WINDWARD CAMP's east gate (roomAdds below: the TROPIUS GROVE path's east end).
local OPEN = { any = { { flag = "e6.asked" }, { flag = "e6.arrived" }, { flag = "e6.done" } } }
return {
  kind = "quest",
  id = "r12",
  title = "R12 The Highmesa Climb",
  placeholder = true,
  flags = { "met_nomad" },
  speakers = { nomad = { name = "nomad_name", npc = "r12_nomad" } },
  roadMark = {
    room = "plus:road_r5", door = "to_road_r12", open = OPEN,
    newDoor = { x = -620, y = 0, z = 2600, r = 14, h = 4000, to = { room = "plus:road_r12", entry = 4 } },
    newEntry = { at = { -520, 0, 2600, 90 } },
    decor = {
      { "original.road_gate_post", -580, 2564, 90, 1.0 }, { "original.road_gate_post", -580, 2636, 90, 1.0 },
      { "original3.lantern_post", -556, 2540, 90, 1.0 }, { "original3.lantern_post", -556, 2660, 90, 1.0 },
      { "desert.hoodoo_pair", -680, 2480, 0, 1.2 }, { "desert.rock_ledge", -680, 2740, 180, 1.1 },
    },
    sand = { { -580, 2600, 240 } },
    gate = { id = "r12_road_gate", piece = "original.road_barrier", x = -580, y = 0, z = 2600, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -580, z0 = 2540, z1 = 2660, depth = 40 } },
    trigger = { id = "r12_road_closed", x = -562, z = 2600, w = 14, d = 40, script = "r12.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r5",
    obstacles = {
      { id = "r12_sign_r5", kind = "sign", x = -530, y = 0, z = 2690, f = 60, look = "r12.sign_road", piece = "original3.signpost_old", _legendSign = "r12" },
    },
  },
  -- the WINDWARD CAMP's east gate: the TROPIUS GROVE path's east end, the climb's way in (door) and out (entry, keyed)
  roomAdds = {
    { room = "plus:e6_camp",
      doors = { { id = "to_road_r12", x = 204, y = 0, z = 160, r = 10, to = { room = "plus:road_r12", entry = 5 } } },
      entries = { { key = "r12:camp_east", at = { 176, 0, 160, 270 } } },
      obstacles = { { id = "r12_camp_sign", kind = "sign", x = 190, y = 0, z = 128, f = 270, look = "r12.sign_camp", piece = "original3.signpost_old" } },
      props = {
        { id = "r12_cgate_post1", piece = "original.road_gate_post", x = 208, y = 0, z = 138, f = 270, solid = false },
        { id = "r12_cgate_post2", piece = "original.road_gate_post", x = 208, y = 0, z = 182, f = 270, solid = false }, -- (not solid: E6's scene cameras look past the grove's east end - rayquaza5)
      } },
  },
  scripts = {
    gate_closed = function(p) if not (p.flag("e6.asked") or p.flag("e6.arrived") or p.flag("e6.done")) then p.speaker(nil); p.say("gate_closed") end end,
    talk_nomad = function(p)
      p.speaker("nomad")
      if not p.flag("met_nomad") then p.say("nomad_hello"); p.setFlag("met_nomad") else p.say("nomad_again") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("nomad_bye")
    end,
  },
}
