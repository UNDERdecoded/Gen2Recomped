-- COLOSSEUM+ round 17 room "plus:p1_lounge": the SNAGEM HIDEOUT, GONZAP's LOUNGE, BEFORE THE OPENING (COLOSSEUM_PLUS.md 9 #1,
-- chapter P1 "Last Job"). The disc's own second floor (S2_building_2F_2) BY REFERENCE, without its NPC rows, links or
-- script; `discDoors` (its swing doors stand open). Only the floor's LOUNGE is walked (the round 17 reach maps: the long
-- orange room with the sofa, the long table, the gang's banner on its north wall and its own stair from the ground floor):
-- the stairs from the ground floor arrive on its landing (entry 3). The "before" layer: GONZAP under the gang's banner on the north wall, the cook HABB
-- by the north wall with his crate of berries (a rest; SQ02's ORAN BERRY), a hand by the stair, the ledger on a crate by the
-- banner, JORY's DECK under the table (SQ01) and - after the report - the gang's new SNAG MACHINE in its crate under the
-- banner (the chapter's LAST BEAT: p.prologueEnd -> the disc's opening).
local REPORTED = { flag = "p1.reported" }
local NOT_REPORTED = { flag = "p1.reported", is = false }
return {
  kind = "room",
  id = "plus:p1_lounge",
  base = "S2_building_2F_2",
  backdrop = { kind = "dark", x0 = -118, z0 = -157, x1 = 149, z1 = 120 }, -- plus17: the ground round the building (prologue/P1Backdrop)
  discDoors = true,
  title = "SNAGEM HIDEOUT LOUNGE",
  entries = { { base = 1 }, { base = 2 }, { base = 3 }, { base = 4 }, { base = 5 }, { base = 6 } },
  doors = {
    -- the lounge's own stair down to the ground floor (the foot of the main hall's north stairs)
    { id = "down_e", x = 116.8, y = 0, z = 5.4, r = 8, to = { room = "plus:p1_bunks", entry = 3 } },
  },
  npcs = {
    { id = "p1_gonzap", char = 79, x = 96, y = 0, z = -26, f = 0, talk = "p1.talk_gonzap", name = "p1.gonzap_name", when = NOT_REPORTED },
    { id = "p1_cook", char = 26, x = 66, y = 0, z = -18, f = 90, talk = "p1.talk_cook", name = "p1.cook_name" },
    { id = "p1_lounger", char = 108, x = 120, y = 0, z = -26, f = 270, name = "p1.grunt_name", talk = "p1.lounge_in", when = NOT_REPORTED },
  },
  props = {
    { id = "p1_berries", piece = "original2.produce_crates", x = 62, y = 0, z = -28, f = 90, scale = 0.6 },
    { id = "p1_lamp_a", piece = "lights.barrel_lantern", x = 64, y = 0, z = 88, f = 0 },
    -- the SNAG MACHINE's crate under the banner (the report's night)
    { id = "p1_machine_crate", piece = "cipher_lab.metal_crate", x = 96, y = 0, z = -30, f = 0, scale = 0.45, when = REPORTED },
    { id = "p1_machine", piece = "cipher_lab.machine_pipes", x = 96, y = 9, z = -30, f = 0, scale = 0.16, solid = false, when = REPORTED },
  },
  triggers = {
    { id = "p1_ledger", x = 104, y = 0, z = -6, w = 6, d = 4, script = "p1.ledger" },
    { id = "sq02_berry", x = 70, y = 0, z = -26, w = 8, d = 6, script = "sq02.berry", when = { flag = "sq02.fed", is = false } },
    { id = "sq01_deck", x = 88, y = 0, z = -12, w = 6, d = 8, script = "sq01.deck", when = { all = { { flag = "sq01.asked" }, { flag = "sq01.deck", is = false } } } },
    { id = "p1_machine_t", x = 96, y = 0, z = -18, w = 8, d = 5, script = "p1.machine", when = { all = { REPORTED, { flag = "p1.whisper" }, { flag = "p1.machine", is = false } } } },
  },
  look = {
    glows = { { 96, 14, -30, 9, c = { 1.0, 0.2, 0.15 }, a = 0.5, pulse = 3, when = REPORTED } },
  },
}
