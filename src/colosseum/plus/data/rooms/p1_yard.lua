-- COLOSSEUM+ round 17 / 18 room "plus:p1_yard": the SNAGEM HIDEOUT's YARD, BEFORE THE OPENING (COLOSSEUM_PLUS.md 3.4 P1,
-- chapter P1 "Last Job"). Round 18: the disc's own canyon floor in front of the hideout as the opening movie shows it
-- (S2_out_1: the machinery front built into the cliff, the crates and drums stacked neatly, no wreckage) BY REFERENCE -
-- the INTACT yard (round 17 stood on S2_out_2, the yard after the explosion, holes and scrap everywhere). No collision on
-- the disc: built from the room's own render triangles over the walked part of the canyon (`discColl.clip`). The
-- hideout's front door leads back into the halls; the canyon road runs out south (only with the job).
--   entries: 1 out of the front door, 2 in from the canyon road (south).
local ASKED = { flag = "p1.asked" }
local NOT_ASKED = { flag = "p1.asked", is = false }
return {
  kind = "room",
  id = "plus:p1_yard",
  base = "S2_building_1F_2",
  visual = "S2_out_1",
  discColl = { ceiling = 90, clip = { -260, -60, 260, 560 } },
  title = "SNAGEM HIDEOUT YARD",
  music = 0x3FA, -- cpprofix1: the disc's Snagem hideout song (S2_out_2 asks for 0x3FA on entry; prologue/Prologue.roomMusic)
  -- cpprofix1 (user 2026-12-27: "the warp to the zigzagoon little girl and old man is in a wall as well as some of the
  -- grunts"): the canyon way out, its arrival (entry 2), the gate's grunt and BRISK stood at x -80..-130 - west of the
  -- yard's south cliff (the wall at x ~50 from z 470 down), inside the rock where Wes can't go. The yard's open floor runs
  -- south between that cliff and the east scarp: the way out is now at its south end (x 110, z 532), marked as the gang's
  -- gate (two barrel lanterns and a signpost), the gate's grunt beside it and BRISK waiting on the road in front.
  entries = { { 4, 0, 82, 0 }, { 110, 0, 496, 180 } }, -- cpprofix1 (was -100, 505)
  arrive = "p1.yard_first", -- round 18: the hideout's front on first sight (prologue/Prologue.tick)
  doors = {
    { id = "in_main", x = 4, y = 0, z = 64, r = 9, to = { room = "plus:p1_hall", entry = 2 } },
    { id = "to_canyon", x = 110, y = 0, z = 534, r = 20, to = { room = "plus:p1_canyon", entry = 1 }, when = ASKED }, -- cpprofix1 (was -100, 548, r 22: in the rock)
  },
  npcs = {
    { id = "p1_brisk_yard", char = 108, x = 136, y = 0, z = 472, f = 180, talk = "p1.talk_brisk_yard", name = "p1.brisk_name", when = { flag = "p1.canyon", is = false } }, -- cpprofix1 (was -80, 470: in the rock)
    { id = "p1_hand2", char = 108, x = 70, y = 0, z = 200, f = 270, talk = "p1.talk_spar2", name = "p1.hand_name" },
    { id = "p1_hand3", char = 108, x = -90, y = 0, z = 290, f = 90, talk = "p1.talk_spar3", name = "p1.hand_name" },
    { id = "p1_gateman", char = 108, x = 72, y = 0, z = 514, f = 90, name = "p1.grunt_name", talk = "p1.gate_closed" }, -- cpprofix1 (was -130, 500: in the rock)
    { id = "sq02_marill_out", char = 121, x = 0, y = 0, z = 330, f = 0, talk = "sq02.release", name = "sq02.marill_name",
      when = { all = { { flag = "sq02.freed" }, { flag = "sq02.done", is = false } } } },
  },
  props = {
    { id = "p1_truck", piece = "cipher_lab.cipher_truck", x = 120, y = 0, z = 330, f = 300, scale = 0.8 },
    { id = "p1_lamp_y1", piece = "lights.barrel_lantern", x = -20, y = 0, z = 128, f = 0, solid = false },
    { id = "p1_lamp_y2", piece = "lights.barrel_lantern_b", x = 30, y = 0, z = 128, f = 0, solid = false },
    -- cpprofix1: the gate out to the canyon road (the way out's cue)
    { id = "p1_gate_lamp_w", piece = "lights.barrel_lantern", x = 84, y = 0, z = 540, f = 0, solid = false },
    { id = "p1_gate_lamp_e", piece = "lights.barrel_lantern_b", x = 136, y = 0, z = 540, f = 0, solid = false },
    { id = "p1_gate_sign", piece = "original3.signpost_old", x = 150, y = 0, z = 520, f = 0, solid = false },
  },
  triggers = {
    { id = "p1_gate_line", x = 110, y = 0, z = 512, w = 100, d = 8, script = "p1.gate_closed", when = NOT_ASKED }, -- cpprofix1 (was -100, 500)
    { id = "sq01_tag", x = 60, y = 0, z = 260, w = 8, d = 8, script = "sq01.tag", when = { all = { { flag = "sq01.asked" }, { flag = "sq01.tag", is = false } } } },
  },
}
