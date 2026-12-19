-- COLOSSEUM+ round 17 room "plus:p1_bunks": the SNAGEM HIDEOUT, GROUND FLOOR, BEFORE THE OPENING (COLOSSEUM_PLUS.md 9 #1,
-- chapter P1 "Last Job"). The disc's own hideout floor (S2_building_1F_2) BY REFERENCE - its walls, floors, stairs, doors,
-- crates and drums - without its NPC rows, links or script (a + room). `discDoors`: the floor's own swing doors stand open
-- (plus/prologue/Prologue.roomDoors - the disc's door rows, props and collision objects). The "before" layer is the gang
-- still living here: the barracks' bunks and locker, the job board, lamps, the hands at their posts, JORY, CASK and the
-- caged MARILL. The + doors stand on the disc's own stair / door trigger spots (read from the room's collision, round 17).
-- The floor's two halves (round 17 reach maps): the WEST - the barracks (the prologue's start), the winding west passage,
-- the north-west stairs; the CENTRE - the main door, the main hall, the north stairs, the east store corner. Both stairs
-- go up to the boss's LOUNGE (plus:p1_lounge); the yard joins the barracks' side door and the main door.
--   entries (the base room's): 1 the barracks by its side door (the start), 2 inside the main door, 3 / 6 at the feet of
--   the north / north-west stairs, 4 / 5 / 7 (unused: the east half).
local ASKED = { flag = "p1.asked" }
local NOT_ASKED = { flag = "p1.asked", is = false }
return {
  kind = "room",
  id = "plus:p1_bunks",
  base = "S2_building_1F_2",
  backdrop = { kind = "dark", x0 = -120, z0 = -176, x1 = 119, z1 = 123 }, -- plus17: the ground round the building (prologue/P1Backdrop; no void past its walls)
  discDoors = true,
  title = "SNAGEM HIDEOUT 1F",
  entries = { { base = 1 }, { base = 2 }, { base = 3 }, { base = 4 }, { base = 5 }, { base = 6 }, { base = 7 } },
  doors = {
    -- the north and north-west stairs: up to the lounge's landing
    { id = "up_n", x = -11.5, y = 0, z = -124.0, r = 15, to = { room = "plus:p1_lounge", entry = 3 } },
    { id = "up_nw", x = -53.9, y = 0, z = -130.6, r = 8, to = { room = "plus:p1_lounge", entry = 3 } }, -- (the west half's stairs)
    -- out to the yard: the main door and the barracks' side door
    { id = "out_main", x = -1.5, y = 0, z = 50.0, r = 7, to = { room = "plus:p1_yard", entry = 2 } },
    { id = "out_side", x = -79.8, y = 0, z = 98.5, r = 7, to = { room = "plus:p1_yard", entry = 3 } },
  },
  npcs = {
    { id = "p1_jory", char = 90, x = -66, y = 0, z = 74, f = 200, talk = "p1.talk_jory", name = "p1.jory_name", when = NOT_ASKED },
    { id = "p1_jory_hall", char = 90, x = -6, y = 0, z = -100, f = 0, talk = "p1.talk_jory", name = "p1.jory_name", when = ASKED },
    { id = "p1_hand1", char = 108, x = 10, y = 0, z = -30, f = 270, talk = "p1.talk_spar1", name = "p1.hand_name" },
    { id = "sq02_cask", char = 108, x = 46, y = 0, z = -96, f = 270, talk = "sq02.talk_cask", name = "sq02.cask_name" },
    { id = "sq02_marill", char = 121, x = 48, y = 0, z = -116, f = 0, talk = "sq02.cage", name = "sq02.marill_name", when = { flag = "sq02.freed", is = false } },
  },
  props = {
    -- the barracks (the "before" layer): two bunks against the west wall, JORY's locker
    { id = "p1_bunk_a", piece = "interiors.bed_teal", x = -104, y = 0, z = 64, f = 90, scale = 0.7 },
    { id = "p1_bunk_b", piece = "interiors.bed_purple", x = -104, y = 0, z = 84, f = 90, scale = 0.7 },
    { id = "p1_locker_a", piece = "interiors.locker", x = -100, y = 0, z = 44, f = 90, scale = 0.7 },
    -- the cage (SQ02): scrap bars round MARILL's corner of the store
    { id = "sq02_cage", piece = "snagem.scrap_bars", x = 50, y = 0, z = -124, f = 0, scale = 0.16, when = { flag = "sq02.freed", is = false } },
    -- lamps in the halls
    { id = "p1_lamp1", piece = "lights.barrel_lantern", x = 14, y = 0, z = 30, f = 0, solid = false },
    { id = "p1_lamp2", piece = "lights.barrel_lantern_b", x = -20, y = 0, z = -90, f = 0, solid = false },
    { id = "p1_lamp3", piece = "lights.barrel_lantern", x = 50, y = 0, z = -70, f = 0, solid = false },
  },
  triggers = {
    { id = "p1_bunk", x = -88, y = 0, z = 72, w = 6, d = 8, script = "p1.bunk" },
    { id = "p1_photo", x = -86, y = 0, z = 88, w = 6, d = 6, script = "p1.photo" },
    { id = "p1_board", x = 0, y = 0, z = -62, w = 8, d = 6, script = "p1.board" },
    -- SQ01: JORY's locker (the ask, the hand-in) and his CAP on the west passage
    { id = "sq01_locker", x = -80, y = 0, z = 50, w = 8, d = 8, script = "sq01.locker", when = { flag = "p1.intro" } },
    { id = "sq01_cap", x = 40, y = 0, z = -56, w = 8, d = 8, script = "sq01.cap", when = { all = { { flag = "sq01.asked" }, { flag = "sq01.cap", is = false } } } },
  },
}
