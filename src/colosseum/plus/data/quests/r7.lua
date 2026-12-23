-- COLOSSEUM+ POSTGAME round 13: the scripts and the gates of R7 THE RAIL LINE (COLOSSEUM_PLUS.md 15.3: Pyrite -> Ironhollow Rail
-- Depot). Not a tracked quest (no offer). THE RAIL-LINE GATE on R4 (legends/LegendRoad roadMark + newDoor; LegendEntries
-- reserves "r7:to_road_r7" on R4 after the earlier keys): on the rider's right just past Pyrite, 650 u before I7's freight
-- platform spur. It opens with I7's gate (the Under's lab chain, disc flag 1101). The road room (plus:road_r7) hands its a end
-- to Pyrite itself and its b end (umbral/R13Road M.JOINS) into IRONHOLLOW RAIL DEPOT's west gate (roomAdds below).
local OPEN = { discFlag = 1101 }
return {
  kind = "quest",
  id = "r7",
  title = "R7 The Rail Line",
  placeholder = true,
  flags = { "met_signalman" },
  speakers = { signalman = { name = "signalman_name", npc = "r7_signalman" } },
  roadMark = {
    room = "plus:road_r4", door = "to_road_r7", open = OPEN,
    newDoor = { x = -420, y = 0, z = 1250, r = 14, h = 4000, to = { room = "plus:road_r7", entry = 4 } },
    newEntry = { at = { -320, 0, 1250, 90 } },
    decor = {
      { "original.road_gate_post", -380, 1214, 90, 1.0 }, { "original.road_gate_post", -380, 1286, 90, 1.0 },
      { "lights.street_lamp", -356, 1190, 90, 1.0 }, { "lights.street_lamp", -356, 1310, 90, 1.0 },
      { "pg13.rail_bank", -470, 1180, 0, 1.0, solid = false }, { "pg13.rail_bank", -470, 1320, 0, 1.0, solid = false },
      { "pyrite.crates_low", -440, 1120, 20, 0.8 }, { "desert.rock_ledge", -460, 1380, 180, 1.2 },
    },
    sand = { { -380, 1250, 260 } },
    gate = { id = "r7_line_gate", piece = "original.road_barrier", x = -380, y = 0, z = 1250, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -380, z0 = 1190, z1 = 1310, depth = 40 } },
    trigger = { id = "r7_line_closed", x = -362, z = 1250, w = 14, d = 40, script = "r7.gate_closed" },
  },
  roadAdds = {
    room = "plus:road_r4",
    obstacles = {
      { id = "r7_sign_r4", kind = "sign", x = -330, y = 0, z = 1340, f = 60, look = "r7.sign_line", piece = "original3.signpost_old", _legendSign = "r7" },
    },
  },
  -- IRONHOLLOW RAIL DEPOT's west gate: the south fence's west gap, the line's way in (door) and out (entry, keyed)
  roomAdds = {
    { room = "plus:lq03_depot",
      doors = { { id = "to_road_r7", x = -190, y = 0, z = 236, r = 10, to = { room = "plus:road_r7", entry = 5 } } },
      entries = { { key = "r7:depot_rail", at = { -190, 0, 200, 180 } } },
      obstacles = { { id = "r7_depot_sign", kind = "sign", x = -198, y = 0, z = 182, f = 180, look = "r7.sign_depot", piece = "original3.signpost_old" } },
      props = {
        { id = "r7_dgate_lamp1", piece = "original3.lantern_post", x = -212, y = 0, z = 230, f = 180, solid = false },   -- the gate's way framed (two lanterns flanking it)
        { id = "r7_dgate_lamp2", piece = "original3.lantern_post", x = -168, y = 0, z = 230, f = 180, solid = false },
      } },
  },
  scripts = {
    gate_closed = function(p) if not p.discFlag or not p.discFlag(1101) then p.speaker(nil); p.say("gate_closed") end end,
    talk_signalman = function(p)
      p.speaker("signalman")
      if not p.flag("met_signalman") then p.say("signalman_hello"); p.setFlag("met_signalman") else p.say("signalman_again") end
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("signalman_bye")
    end,
  },
}
