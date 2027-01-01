-- COLOSSEUM+ room "plus:fossil_lab" (FOS1, user 2026-12-30: "turned back into real pokemon at a laboratory", "make the room circular like
-- the outside of the building"): THE DEEP TIME LABORATORY by R1 - DR. SEDGE's reviver on its dais in the middle of a round hall. The
-- hall is one original model (fossil1.lab_hall); the ground below gives the floor and bounds only (`drawn = "own"`), its
-- blocks keep Wes inside the ring. Open from Pyrite's Colosseum on, long before the cups' DR. FENWICK (quests/e12).
return {
  kind = "room",
  id = "plus:fossil_lab",
  base = "M1_houseA_1F",
  title = "DEEP TIME LABORATORY",
  entries = { { 0, 0, 100, 180 } },
  ground = {
    seatProps = false,
    drawn = "own",
    kind = "hall", x0 = -140, z0 = -140, x1 = 140, z1 = 136,
    wallH = 14,
    south = { h = 9, gaps = { { -17, 17 } }, porch = 30 },
    exitMark = true,
    blocks = { { -150, -140, 150, -132 }, { -150, -132, 150, -124 }, { -150, -124, -22, -116 }, { 22, -124, 150, -116 }, { -150, -116, -49, -108 }, { 49, -116, 150, -108 }, { -150, -108, -64, -100 }, { 64, -108, 150, -100 }, { -150, -100, -76, -92 }, { 76, -100, 150, -92 }, { -150, -92, -86, -84 }, { 86, -92, 150, -84 }, { -150, -84, -93, -76 }, { 93, -84, 150, -76 }, { -150, -76, -100, -68 }, { 100, -76, 150, -68 }, { -150, -68, -106, -60 }, { 106, -68, 150, -60 }, { -150, -60, -110, -52 }, { 110, -60, 150, -52 }, { -150, -52, -114, -44 }, { 114, -52, 150, -44 }, { -150, -44, -118, -36 }, { 118, -44, 150, -36 }, { -150, -36, -120, -28 }, { 120, -36, 150, -28 }, { -150, -28, -122, -20 }, { 122, -28, 150, -20 }, { -150, -20, -124, -12 }, { 124, -20, 150, -12 }, { -150, -12, -125, -4 }, { 125, -12, 150, -4 }, { -150, -4, -125, 4 }, { 125, -4, 150, 4 }, { -150, 4, -125, 12 }, { 125, 4, 150, 12 }, { -150, 12, -124, 20 }, { 124, 12, 150, 20 }, { -150, 20, -122, 28 }, { 122, 20, 150, 28 }, { -150, 28, -120, 36 }, { 120, 28, 150, 36 }, { -150, 36, -118, 44 }, { 118, 36, 150, 44 }, { -150, 44, -114, 52 }, { 114, 44, 150, 52 }, { -150, 52, -110, 60 }, { 110, 52, 150, 60 }, { -150, 60, -106, 68 }, { 106, 60, 150, 68 }, { -150, 68, -100, 76 }, { 100, 68, 150, 76 }, { -150, 76, -93, 84 }, { 93, 76, 150, 84 }, { -150, 84, -86, 92 }, { 86, 84, 150, 92 }, { -150, 92, -76, 100 }, { 76, 92, 150, 100 }, { -150, 100, -64, 108 }, { 64, 100, 150, 108 }, { -150, 108, -49, 116 }, { 49, 108, 150, 116 }, { -150, 116, -22, 124 }, { 22, 116, 150, 124 }, { -150, 124, -17, 132 }, { 17, 124, 150, 132 }, { -150, 132, -17, 140 }, { 17, 132, 150, 140 } },
    clear = { 0.03, 0.035, 0.035 },
    light = { amb = { 0.62, 0.62, 0.58 }, inf = { { 0.3, 0.9, 0.4, 0.58, 0.56, 0.50 } }, pts = { { 0, 50, -10, 0.5, 1.0, 0.85 }, { 0, 70, 70, 1.0, 0.95, 0.82 } } },
  },
  look = { cam = { dist = 235, pitch = 0.80 }, pools = { { 0, -10, 52, c = { 0.45, 1.0, 0.85 }, a = 0.30 } }, glows = { { 0, 36, -10, 30, c = { 0.4, 1.0, 0.85 }, a = 0.30, pulse = 3 } } },
  npcs = {
    { id = "fl_sedge", char = 29, x = 62, y = 0, z = 34, f = 330, talk = "fos1.talk_sedge", name = "fos1.sedge_name" },
    { id = "fl_aide", char = 55, x = -84, y = 0, z = -52, f = 30, talk = "fos1.talk_aide", name = "fos1.aide_name" },
  },
  triggers = { { id = "fl_rev", x = 0, y = 0, z = 46, w = 26, d = 14, h = 30, script = "fos1.look_reviver", uxHint = "clue" } },
  props = {
    { id = "fl_hall", piece = "fossil1.lab_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "fl_reviver", piece = "fossil1.reviver", x = 0, y = 1.7, z = -10, f = 0, scale = 1 },
    { id = "fl_f1", piece = "fossil1.fossil_helix", x = -92, y = 0, z = 20, f = 60, scale = 0.8 },
    { id = "fl_f2", piece = "fossil1.fossil_ribs", x = 88, y = 0, z = -46, f = 300, scale = 0.8 },
    { id = "fl_desk", piece = "radio1.radio_desk", x = 0, y = 0, z = -102, f = 180, scale = 0.8 },
    { id = "fl_rack1", piece = "radio1.tape_rack", x = -40, y = 0, z = -108, f = 12, scale = 1 },
    { id = "fl_rack2", piece = "radio1.tape_rack", x = 40, y = 0, z = -108, f = 348, scale = 1 },
    { id = "fl_plant1", piece = "phenac.palm_planter", x = -78, y = 0, z = 72, f = 0, scale = 0.8 },
    { id = "fl_plant2", piece = "phenac.palm_planter", x = 78, y = 0, z = 72, f = 0, scale = 0.8 },
  },
  doors = { { id = "fl_out", x = 0, y = 0, z = 160, r = 11, to = { room = "plus:road_r1", entry = 1 } } },
  finds = { { id = "fl_box", x = -106, z = -10, item = 24, n = 1 } },
}
