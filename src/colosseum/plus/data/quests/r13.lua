-- COLOSSEUM+ POSTGAME round 10: the scripts and the trail mouth of R13 THE STAR TRAIL (E8's road segment, COLOSSEUM_PLUS.md
-- 15.3: Watchtower Mesa -> Starfall Basin, "the meteor scar, an astronomer's van"). Not a tracked quest (no offer).
-- THE TRAIL MOUTH on R3 (legends/LegendRoad roadMark + newDoor; LegendEntries reserves "r13:to_road_r13" on R3 after
-- ROAD-HM's two): on the mesa side (x > 0), 520 u before the relay station's service road. It opens with E8 STAR WATCH
-- (`e8.asked` or `e8.done`, as the service road does for E8). The road room (plus:road_r13) is joined at both ends by
-- umbral/R13Road: its a end leads back onto R3 by this mouth, its b end into STARFALL BASIN by a gate in the basin's east
-- rim (roomAdds below). Original lines only (text/en/r13.lua).
local OPEN = { any = { { flag = "e8.asked" }, { flag = "e8.done" } } }
return {
  kind = "quest",
  id = "r13",
  title = "R13 The Star Trail",
  placeholder = true,
  flags = { "met_keeper" },
  speakers = {
    keeper = { name = "keeper_name", npc = "r13_keeper" },
  },
  roadMark = {
    room = "plus:road_r3", door = "to_road_r13", open = OPEN,
    newDoor = { x = 420, y = 0, z = 10600, r = 14, h = 4000, to = { room = "plus:road_r13", entry = 4 } },
    newEntry = { at = { 316, 0, 10600, 270 } },
    decor = {
      { "original.road_gate_post", 380, 10564, 270, 1.0 }, { "original.road_gate_post", 380, 10636, 270, 1.0 },
      { "original3.lantern_post", 356, 10540, 270, 1.0 }, { "original3.lantern_post", 356, 10660, 270, 1.0 },
      { "desert.rock_ledge", 450, 10500, 0, 1.2 }, { "desert.rock_ledge", 450, 10700, 180, 1.2 },
      { "desert.hoodoo_pair", 520, 10520, 0, 1.4 }, { "legends.sighting_stone", 470, 10690, 300, 0.7 },
      { "original.desert_shrub", 400, 10470, 0, 1.0 }, { "original3.dry_grass", 410, 10740, 0, 1.0 },
    },
    sand = { { 380, 10600, 260 } },
    gate = { id = "r13_trail_gate", piece = "original.road_barrier", x = 380, y = 0, z = 10600, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = 380, z0 = 10540, z1 = 10660, depth = 40 } },
    trigger = { id = "r13_trail_line", x = 362, z = 10600, w = 14, d = 40, script = "r13.gate_closed" },
  },
  -- the trail's signpost beside the mouth (a library board, lit and stood on the land: legends/LegendField.roadPieces)
  roadAdds = {
    room = "plus:road_r3",
    obstacles = {
      { id = "r13_sign_r3", kind = "sign", x = 330, y = 0, z = 10690, f = 300, look = "r13.sign_trail", piece = "original3.signpost_old", _legendSign = "r13" },
    },
  },
  -- STARFALL BASIN's east gate: the dry wash's head in the east rim, the trail's way in (door) and out (entry, keyed)
  roomAdds = {
    { room = "plus:e8_basin",
      doors = { { id = "to_road_r13", x = 238, y = 0, z = 90, r = 12, to = { room = "plus:road_r13", entry = 5 } } },
      entries = { { key = "r13:basin_east", at = { 212, 0, 90, 270 } } },
      obstacles = { { id = "r13_basin_sign", kind = "sign", x = 220, y = 0, z = 118, f = 270, look = "r13.sign_basin", piece = "original3.signpost_old" } },
      props = {
        { id = "r13_bgate_post1", piece = "original.road_gate_post", x = 240, y = 0, z = 68, f = 270 },
        { id = "r13_bgate_post2", piece = "original.road_gate_post", x = 240, y = 0, z = 112, f = 270 },
        { id = "r13_bgate_lamp1", piece = "original3.lantern_post", x = 226, y = 0, z = 60, f = 270, solid = false },
        { id = "r13_bgate_lamp2", piece = "original3.lantern_post", x = 226, y = 0, z = 120, f = 270, solid = false },
        { id = "r13_bgate_spur1", piece = "legends.mesa_spur", x = 262, y = 0, z = 36, f = 270, scale = 0.7 },
        { id = "r13_bgate_spur2", piece = "legends.mesa_spur", x = 262, y = 0, z = 146, f = 270, scale = 0.7 },
      } },
  },
  scripts = {
    gate_closed = function(p) if not (p.flag("e8.asked") or p.flag("e8.done")) then p.speaker(nil); p.say("gate_closed") end end,
    talk_keeper = function(p)
      p.speaker("keeper")
      if not p.flag("met_keeper") then
        p.say("keeper_hello")
        p.setFlag("met_keeper")
      else
        p.say("keeper_again")
      end
      if p.yesno("rest") then
        p.heal()
        p.say("rested")
      end
      if p.yesno("save") then
        if p.save() then p.say("saved") else p.say("not_saved") end
      end
      p.say("keeper_bye")
    end,
  },
}
