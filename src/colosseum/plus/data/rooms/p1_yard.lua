-- COLOSSEUM+ round 17 room "plus:p1_yard": the SNAGEM HIDEOUT's YARD, BEFORE THE OPENING (COLOSSEUM_PLUS.md 9 #1, chapter P1
-- "Last Job"). The disc's own yard (S2_out_2) BY REFERENCE, without its NPC row, links or script. The disc's yard is the one
-- the game shows AFTER the explosion (holes in the walls, scrap everywhere); the "before" layer stands the gang's yard
-- over it: scrap plates and crates stacked against the blown-out walls, the gang's bikes parked by the door, the truck,
-- lamps and drums, BRISK by the gate, a hand sparring, JORY's ID TAG (SQ01) and MARILL's way out (SQ02).
--   entries (the base room's): 1 in from the canyon road (south), 2 out of the main door, 3 out of the barracks' door.
local ASKED = { flag = "p1.asked" }
local NOT_ASKED = { flag = "p1.asked", is = false }
return {
  kind = "room",
  id = "plus:p1_yard",
  base = "S2_out_2",
  backdrop = { kind = "canyon", x0 = -200, z0 = 26, x1 = 164, z1 = 345 }, -- plus17: the canyon round the yard (prologue/P1Backdrop)
  discDoors = true, -- plus17: the disc floor's own swing doors open (plus/prologue/Prologue.roomDoors)
  title = "SNAGEM HIDEOUT YARD",
  entries = { { base = 1 }, { base = 2 }, { base = 3 } },
  doors = {
    { id = "in_main", x = 0.1, y = 0, z = 50.0, r = 17, to = { room = "plus:p1_bunks", entry = 2 } },
    { id = "in_side", x = -50.3, y = 0, z = 112.0, r = 13, to = { room = "plus:p1_bunks", entry = 1 } },
    -- the canyon road (the disc's map link spot): only with the job
    { id = "to_canyon", x = -35.8, y = 0, z = 240.0, r = 14, to = { room = "plus:p1_canyon", entry = 1 }, when = ASKED },
  },
  npcs = {
    { id = "p1_brisk_yard", char = 108, x = -10, y = 0, z = 214, f = 0, talk = "p1.talk_brisk_yard", name = "p1.brisk_name", when = { flag = "p1.canyon", is = false } },
    { id = "p1_hand2", char = 108, x = 60, y = 0, z = 150, f = 270, talk = "p1.talk_spar2", name = "p1.hand_name" },
    { id = "p1_hand3", char = 108, x = -96, y = 0, z = 284, f = 90, talk = "p1.talk_spar3", name = "p1.hand_name" },
    { id = "p1_gateman", char = 108, x = -64, y = 0, z = 232, f = 90, name = "p1.grunt_name", talk = "p1.gate_closed" },
    { id = "sq02_marill_out", char = 121, x = 0, y = 0, z = 300, f = 0, talk = "sq02.release", name = "sq02.marill_name",
      when = { all = { { flag = "sq02.freed" }, { flag = "sq02.done", is = false } } } },
  },
  props = {
    -- the "before" layer: the gang's bikes and truck, lamps, crates over the blown-out walls
    { id = "p1_truck", model = "truck_b1", x = 90, y = 0, z = 230, f = 300 },
    { id = "p1_lamp_y1", piece = "lights.barrel_lantern", x = -34, y = 0, z = 84, f = 0, solid = false },
    { id = "p1_lamp_y2", piece = "lights.barrel_lantern_b", x = 34, y = 0, z = 84, f = 0, solid = false },
    { id = "p1_lamp_y3", piece = "lights.barrel_lantern", x = -70, y = 0, z = 240, f = 0 },
    -- the barracks' side door (the disc's yard shows it blown out): a door panel stands in it again
    { id = "p1_side_door", piece = "outskirt.door_panel", x = -50, y = 0, z = 104, f = 0, scale = 1.0, solid = false },
    { id = "p1_scrap_w", piece = "snagem.scrap_plate", x = -60, y = 0, z = 60, f = 0, scale = 0.3 },
    { id = "p1_drums_y", piece = "outskirt.drums_green_trio", x = 120, y = 0, z = 160, f = 270, scale = 0.9 },
    { id = "p1_crates_y", piece = "outskirt.crate_weathered_a", x = -120, y = 0, z = 170, f = 90, scale = 0.6 },
  },
  triggers = {
    { id = "p1_gate_line", x = -35.8, y = 0, z = 228, w = 22, d = 8, script = "p1.gate_closed", when = NOT_ASKED },
    { id = "sq01_tag", x = 60, y = 0, z = 260, w = 8, d = 8, script = "sq01.tag", when = { all = { { flag = "sq01.asked" }, { flag = "sq01.tag", is = false } } } },
  },
}
