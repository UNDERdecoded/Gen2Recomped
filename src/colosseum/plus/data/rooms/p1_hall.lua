-- COLOSSEUM+ round 18 room "plus:p1_hall": the SNAGEM HIDEOUT's HALLS, BEFORE THE OPENING (COLOSSEUM_PLUS.md 3.4 P1, chapter P1
-- "Last Job"; the prologue's FIRST room). The disc's own hallway from the opening (S2_hallway_1: the cross of corridors the
-- movie's grunts run down) BY REFERENCE: it has no collision on the disc, so its collision is built from its own render
-- triangles (`discColl`, prologue/DiscColl); `visual` draws that room's model. The room is the hideout INTACT: the one loose
-- piece of wreckage the model carries (a crumpled wall plate and bent pipes in the south-east store) is left out (`hide`:
-- the disc's own triangles, collapsed - prologue/DiscColl.hide). Its plan is the disc's: a cross of halls, a bunk room in the
-- north-east, the north stair to the boss's lounge, the south hall out to the yard, and the VAULT behind the steel door at
-- the east hall's end. By day the gang's hands hang about; at night (after JORY's whisper) the night shift stands guard
-- (sight trainers: walk behind them or fight them) and the vault door is the way to the SNAG MACHINE.
--   entries: 1 the bunk room (the start), 2 the south hall from the yard, 3 the foot of the north stair (from the lounge).
local NIGHT = { flag = "p1.whisper" }
local DAY = { flag = "p1.whisper", is = false }
return {
  kind = "room",
  id = "plus:p1_hall",
  base = "S2_building_1F_2",
  visual = "S2_hallway_1",
  discColl = { ceiling = 20, translucentFloors = true, flight = "up" }, -- (the roof slab at 26 cut: Wes walks the floor at 0; the grates carry him) -- cpstair1: flight
  hide = { boxes = { { 17, -2, -43, 47, 18, -20 },
    -- cpstair1 (user: "both seem to look like they go down"): the north pit is closed by a flight UP (prologue/P1Stairs):
    -- the pit's railing and the wall box + pipes behind the new steps left out
    { -21.5, -1, -131, 1.2, 12, -102.2 }, { -12.7, -1, -138.95, 5.4, 16, -136 },
    -- FIX-PLUS round 2 (user: "inside the building, the way out is just a plain wall with no door"): the south wall's
    -- "shutter" was only its texture - the two middle bays cut out (both faces) for a real doorway
    { -10.4, 0.15, 44.2, 7.3, 26.3, 44.6 }, { -10.4, 0.15, 48.5, 7.3, 26.3, 48.9 } } },
  title = "SNAGEM HIDEOUT",
  -- cpprofix1: the room's song (prologue/Prologue.roomMusic): the disc's own Snagem hideout song (S2_out_2 / S2_building_2F_2
  -- ask for 0x3FA ev_snatch_song on entry) by day; the night shift's break-in under the disc's DUNGEON song (0x3D1)
  music = 0x3FA, musicNight = 0x3D1,
  backdrop = { kind = "none", flight = "up", around = "auto" }, -- polish13: the dark ground and ring round the building (audit e VOID; prologue/P1Backdrop `around`) -- cpstair1: + the flight up to the lounge
  entries = { { 44, 0, -112, 270 }, { 2, 0, 30, 180 }, { -7, 0, -96, 0 } }, -- cpstair1: 3 = the foot of the flight, facing away from it (was -2, -104: on the pit's railing)
  doors = {
    { id = "up_n", x = -10.3, y = 14, z = -127, r = 11, h = 12, -- cpstair1: some five steps up the flight (was the pit's north edge: "up" was a step down)
      to = { room = "plus:p1_lounge", entry = 1 } },
    { id = "out_s", x = -1.5, y = 0, z = 40, r = 7, to = { room = "plus:p1_yard", entry = 1 }, when = DAY,
      look = { room = "S2_building_1F_2", set = 3, x = -1.5, y = 0, z = 45.4, f = 0, hall = false }, stepIn = true, _bld = "fixplus2" }, -- FIX-PLUS r2: the hideout's own double door (its set 3, as on the cross's side arms) in the cut doorway (hm/HmDoor), Wes stops, it opens, he walks out (polish/DoorStepB); shut, not gone, at night
  },
  npcs = {
    { id = "p1_jory", char = 90, x = 34, y = 0, z = -100, f = 120, talk = "p1.talk_jory", name = "p1.jory_name" },
    { id = "p1_hand1", char = 108, x = 30, y = 0, z = -66, f = 270, talk = "p1.talk_spar1", name = "p1.hand_name", when = DAY },
    { id = "p1_doorman", char = 108, x = 50, y = 0, z = -60, f = 270, talk = "p1.vault_shut", name = "p1.grunt_name", when = DAY },
    { id = "sq02_cask", char = 108, x = 6, y = 0, z = 7, f = 270, talk = "sq02.talk_cask", name = "sq02.cask_name", when = DAY }, -- cpprofix1 (was 10, 8: his shoulder in the south hall's east wall)
    { id = "sq02_marill", char = 121, x = -8, y = 0, z = 22, f = 90, talk = "sq02.cage", name = "sq02.marill_name", when = { flag = "sq02.freed", is = false } },
    -- the night shift (sight trainers; P1's trainers): the south hall watches the cross from behind, the vault's guard stands at the vault door (the east hall's end)
    { id = "p1_guard_w", char = 108, x = 5, y = 0, z = -14, f = 180, trainer = "p1.guard_w", sight = 40, name = "p1.guard_name", when = NIGHT }, -- cpprofix1 (was 8, -12: half in the east wall)
    { id = "p1_guard_n", char = 108, x = 2, y = 0, z = -118, f = 180, trainer = "p1.guard_n", sight = 40, name = "p1.guard_name", when = NIGHT },
    { id = "p1_guard_v", char = 108, x = 52, y = 0, z = -58, f = 270, trainer = "p1.guard_v", sight = 36, name = "p1.guard_name", when = NIGHT },
  },
  props = {
    -- the bunk room: bunks against the east wall, JORY's locker
    { id = "p1_bunk_a", piece = "interiors.bed_teal", x = 56, y = 0, z = -124, f = 270, scale = 0.7 },
    { id = "p1_bunk_b", piece = "interiors.bed_purple", x = 56, y = 0, z = -98, f = 270, scale = 0.7 },
    { id = "p1_locker_a", piece = "interiors.locker", x = 30, y = 0, z = -128, f = 0, scale = 0.7 },
    -- MARILL's cage in the south hall (SQ02)
    { id = "sq02_cage", piece = "snagem.scrap_bars", x = -11, y = 0, z = 22, f = 90, scale = 0.14, solid = false, when = { flag = "sq02.freed", is = false } },
    -- lamps (barrel lanterns: the gang's own)
    { id = "p1_lamp1", piece = "lights.barrel_lantern", x = -8, y = 0, z = -80, f = 0, solid = false },
    { id = "p1_lamp2", piece = "lights.barrel_lantern_b", x = 10, y = 0, z = 6, f = 0, solid = false },
    { id = "p1_lamp3", piece = "lights.barrel_lantern", x = 52, y = 0, z = -46, f = 0, solid = false },
  },
  triggers = {
    { id = "p1_bunk", x = 40, y = 0, z = -126, w = 6, d = 6, script = "p1.bunk" },
    { id = "p1_photo", x = 50, y = 0, z = -90, w = 6, d = 6, script = "p1.photo" },
    { id = "p1_board", x = -14, y = 0, z = -91, w = 4, d = 4, script = "p1.board" }, -- cpstair1 (was -12, -98: its mark hung over the new steps)
    { id = "sq01_locker", x = 34, y = 0, z = -122, w = 8, d = 8, script = "sq01.locker", when = { flag = "p1.intro" } },
    { id = "sq01_cap", x = 28, y = 0, z = -52, w = 8, d = 8, script = "sq01.cap", when = { all = { { flag = "sq01.asked" }, { flag = "sq01.cap", is = false } } } },
    -- the night: the guards' first sight of the halls (a scene), the vault door (the charge)
    { id = "p1_night", x = 22, y = 0, z = -98, w = 10, d = 18, script = "p1.night", when = { all = { NIGHT, { flag = "p1.night_seen", is = false } } } },
    { id = "p1_vault", x = 59, y = 0, z = -58, w = 6, d = 14, script = "p1.vault", when = NIGHT },
    { id = "p1_out_night", x = 2, y = 0, z = 38, w = 22, d = 6, script = "p1.no_leave", when = NIGHT },
  },
}
