-- COLOSSEUM+ POSTGAME round 15: the scripts and the gates of R11 THE COAST ROAD (COLOSSEUM_PLUS.md 15.3: (west) -> Saltwind Cove,
-- opens with E5). Not a tracked quest (no offer). THE COAST ROAD GATE on R6 (legends/LegendRoad roadMark + newDoor; LegendEntries
-- reserves "r11:to_road_r11" on R6 after ROAD-HM's way-back): on the rider's left 700 u out of Phenac. It opens with E5 SALTWIND
-- (`e5.asked` or `e5.done`; a save that has reached the cove by R2's track opens it too - the cove's own visitedIf). The road room
-- (plus:road_r11) hands its a end to Phenac itself and its b end (umbral/R13Road M.JOINS) to SALTWIND COVE's west gate (roomAdds
-- below; the cove's east gate stays R2's SALTWIND COVE TRACK).
local OPEN = { any = { { flag = "e5.asked" }, { flag = "e5.done" } } }
return {
  kind = "quest",
  id = "r11",
  title = "R11 The Coast Road",
  placeholder = true,
  flags = { "met_fisher" },
  speakers = { fisher = { name = "fisher_name", npc = "r11_fisher" } },
  roadMark = {
    room = "plus:road_r6", door = "to_road_r11", open = OPEN,
    newDoor = { x = 500, y = 0, z = 2200, r = 14, h = 4000, to = { room = "plus:road_r11", entry = 4 } },
    newEntry = { at = { 400, 0, 2200, 270 } },
    decor = {
      { "original.road_gate_post", 460, 2164, 270, 1.0 }, { "original.road_gate_post", 460, 2236, 270, 1.0 },
      { "original3.lantern_post", 436, 2140, 270, 1.0 }, { "original3.lantern_post", 436, 2260, 270, 1.0 },
      { "original3.dry_grass", 520, 2100, 0, 1.1 }, { "original.desert_shrub", 530, 2310, 0, 1.0 }, { "desert.rock_flat_b", 560, 2200, 0, 1.0 },
    },
    sand = { { 460, 2200, 240 } },
    gate = { id = "r11_road_gate", piece = "original.road_barrier", x = 460, y = 0, z = 2200, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = 460, z0 = 2140, z1 = 2260, depth = 40 } },
    trigger = { id = "r11_road_closed", x = 442, z = 2200, w = 14, d = 40, script = "r11.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r6",
    obstacles = {
      { id = "r11_sign_r6", kind = "sign", x = 410, y = 0, z = 2290, f = 300, look = "r11.sign_road", piece = "original3.signpost_old", _legendSign = "r11" },
    },
  },
  -- SALTWIND COVE's west gate: the hamlet's west edge, the coast road's way in (door) and out (entry, keyed)
  roomAdds = {
    { room = "plus:saltwind_cove",
      doors = { { id = "to_road_r11", x = -226, y = 0, z = 112, r = 10, to = { room = "plus:road_r11", entry = 5 } } },
      entries = { { key = "r11:cove_west", at = { -196, 0, 112, 90 } } },
      obstacles = { { id = "r11_cove_sign", kind = "sign", x = -206, y = 0, z = 140, f = 0, look = "r11.sign_cove", piece = "original3.village_sign" } }, -- (the cove's signs face the camera and wear the village signpost: polish1 / polish2)
      props = {
        { id = "r11_cgate_post1", piece = "original.road_gate_post", x = -230, y = 0, z = 90, f = 90 },
        { id = "r11_cgate_post2", piece = "original.road_gate_post", x = -230, y = 0, z = 134, f = 90 },
      } },
  },
  scripts = {
    gate_closed = function(p) if not (p.flag("e5.asked") or p.flag("e5.done")) then p.speaker(nil); p.say("gate_closed") end end,
    talk_fisher = function(p)
      p.speaker("fisher")
      if not p.flag("met_fisher") then p.say("fisher_hello"); p.setFlag("met_fisher") else p.say("fisher_again") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("fisher_bye")
    end,
  },
}
