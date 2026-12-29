-- COLOSSEUM+ RAILBIKE round 1: Pyrite Town (disc room M2_out, by reference) - ORRE RAIL's PYRITE office and MECHANIC
-- TALLY's bike workshop on the plaza north of the canyon (a free, flat patch found by the kit's footprint probe: clear of
-- the disc's people, doors, the landing ring and the + buildings). Nothing of the disc room is changed.
--   * the TICKET OFFICE (rb1.station, original) facing the camera, STATIONMASTER HOLT under its awning (quest rail), the
--     TIMETABLE BOARD (A: the next departures on the + clock), a lamp; the first train's welcome on the arrival spot;
--   * TALLY's WORKSHOP: the bike stand + parts rack (rb1.bike_stand), a workbench, a time trial post, TALLY (quest bike).
local OPEN = { discFlag = 1101 }
return {
  kind = "overlay",
  room = "M2_out",
  npcs = {
    { id = "rail_holt", char = 18, x = 4, y = 0, z = 94, f = 0, talk = "rail.talk_holt", name = "rail.holt_name" },
    { id = "bike_tally", char = 49, x = -32, y = 0, z = 100, f = 0, talk = "bike.talk_tally", name = "bike.tally_name" }, -- townfit1: 46,126 -> -32,100 (the workshop moved to the office's west side)
  },
  triggers = {
    { id = "rail_pyrite_board", x = 22, y = 0, z = 153, w = 12, d = 6, script = "rail.board_pyrite", uxHint = "clue" }, -- cprail1: at the office townfit3 moved to 10,134 (was -24,86; townfit1: follows the board)
    { id = "rail_pyrite_arrive", x = 24, y = 0, z = 168, w = 14, d = 14, script = "rail.welcome", walkIn = true,
      when = { all = { { flag = "rail.cleared" }, { flag = "rail.welcomed", is = false } } } },
  },
  props = {
    { id = "rail_pyrite_office", piece = "rb1.station", x = 10, y = 0, z = 78, f = 0 },
    { id = "rail_pyrite_boardp", piece = "rb1.board", x = 22, y = 0, z = 147, f = 0, scale = 0.8 }, -- cprail1: with the office again (was -24,80, 54 u from it) -- townfit1: 40,82 -> -24,80 (west of the office: from entry 2's steep camera it was a grey slab 6 u off the disc door's forecourt)
    { id = "rail_pyrite_lamp", piece = "lights.street_lamp", x = -16, y = 0, z = 96, f = 0, solid = false },
    -- townfit1: TALLY's workshop moved off the forecourt of the disc house's door (entry 2, 56,76) to the open west side of
    -- the plaza, in one row with the office (stand 46,106 / bench 76,112 at scale 0.7 = a 60 u bench / post 70,132 were strewn
    -- between the office and that door); the bench at a bench's size
    { id = "bike_stand", piece = "rb1.bike_stand", x = -54, y = 0, z = 84, f = 0 }, -- townfit1
    { id = "bike_bench", piece = "original3.workbench", x = -54, y = 0, z = 112, f = 0, scale = 0.45 }, -- townfit1
    { id = "bike_post", piece = "rb1.trial_post", x = -80, y = 0, z = 126, f = 0 }, -- townfit1
  },
}
