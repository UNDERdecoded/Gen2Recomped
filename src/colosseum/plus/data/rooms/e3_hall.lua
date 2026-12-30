-- COLOSSEUM+ POSTGAME round 2 room "plus:e3_hall": E3 SNAGEM REGROUPS - the HIDEOUT's HALLS, REBUILT (COLOSSEUM_PLUS.md 3.5 E3,
-- 9 #12). The gang put the blown-up halls back the way they were: the disc's own hallway from the opening (S2_hallway_1, the
-- intact cross of corridors) BY REFERENCE, its collision built from its own render triangles (prologue/DiscColl, as P1's
-- p1_hall), the loose wreck piece left out (`hide`). The + layer: the rebuild crew's stores (new plate in crates, drums,
-- work lamps), two hands, P1 (crates nailed shut up the north stair: FIGHTING), the vault door (the PEN KEY), the west dig
-- door (JORY's bolt key). Fixed camera, fronts face it; nothing tall between the camera and the walk.
--   entries: 1 the south hall from the yard's new gate, 2 the foot of the north stair (from the lounge), 3 the east hall's end
--   (from the vault), 4 the west hall's end (from the dig).
local FREE = { all = { { flag = "e3.jory_free" }, { flag = "e3.done", is = false } } }
return {
  kind = "room",
  id = "plus:e3_hall",
  base = "S2_building_1F_2",
  visual = "S2_hallway_1",
  discColl = { ceiling = 20, translucentFloors = true, flight = "up" }, -- cpstair1: the north pit closed by a flight UP, as p1_hall (prologue/P1Stairs)
  -- the dark ground and rock ring round the building past its walls (prologue/P1Backdrop: no void for a free / zoomed-out camera)
  backdrop = { kind = "none", flight = "up", around = { kind = "dark", x0 = -70, z0 = -140, x1 = 70, z1 = 46 } }, -- cpstair1: + the flight (the dark ground is now its `around`)
  hide = { boxes = { { 17, -2, -43, 47, 18, -20 },
    { -21.5, -1, -131, 1.2, 12, -102.2 }, { -12.7, -1, -138.95, 5.4, 16, -136 } } }, -- cpstair1: the pit's railing, the wall box behind the steps
  title = "SNAGEM HIDEOUT",
  entries = { { 2, 0, 30, 180 }, { -7, 0, -96, 0 }, { 50, 0, -58, 270 }, { -56, 0, -58, 90 } }, -- cpstair1: 2 = the foot of the flight (was -2, -100)
  doors = {
    { id = "out_s", x = 2, y = 0, z = 41, r = 9, to = { room = "S2_out_2", entry = 1, at = { 0, 82, 0 } } },
    { id = "up_n", x = -10.3, y = 14, z = -127, r = 11, h = 12, to = { room = "plus:e3_office", entry = 1 }, when = { flag = "e3.crates" } }, -- cpstair1: some five steps up (was the pit's edge)
    { id = "to_vault", x = 62, y = 0, z = -58, r = 6, to = { room = "plus:e3_vault", entry = 1 }, when = { flag = "e3.vault_open" } },
    { id = "to_dig", x = -66, y = 0, z = -58, r = 6, to = { room = "plus:e3_dig", entry = 1 }, when = { flag = "e3.dig_open" } },
  },
  obstacles = {
    -- P1: crates of new plate nailed shut across the foot of the stair (FIGHTING; the RANGERS' loan)
    { id = "e3_crates", kind = "type", thing = "heavy_crate", x = -10, y = 0, z = -99, f = 0, w = 20, d = 9, flag = "e3.crates", -- cpstair1 (was -2, -110, 34 x 10: inside the new flight)
      look = "e3.crates_look", hint = "e3.crates_hint", solvedLine = "e3.crates_solved", doneLook = "e3.crates_done" },
  },
  npcs = {
    { id = "e3_nock", char = 108, x = 34, y = 0, z = -64, f = 270, trainer = "e3.nock", sight = 40, name = "e3.nock_name" },
    { id = "e3_burl", char = 108, x = -40, y = 0, z = -52, f = 90, trainer = "e3.burl", sight = 40, name = "e3.burl_name" },
    { id = "e3_jory_hall", char = 90, x = -48, y = 0, z = -66, f = 90, talk = "e3.talk_jory_dig", name = "e3.jory_name", when = FREE },
  },
  triggers = {
    { id = "e3_hall_in", x = 2, y = 0, z = 18, w = 22, d = 8, script = "e3.hall_in", when = { flag = "e3.seen_hall", is = false } },
    { id = "e3_vault_door", x = 54, y = 0, z = -58, w = 6, d = 16, script = "e3.vault_door", when = { flag = "e3.vault_open", is = false } },
    { id = "e3_dig_door", x = -58, y = 0, z = -58, w = 6, d = 16, script = "e3.dig_door", when = { flag = "e3.dig_open", is = false } },
    { id = "e3_aid_hall", x = 40, y = 0, z = 22, w = 10, d = 10, script = "e3.first_aid" }, -- the crew's first-aid crate (the south store)
    -- SQ48: JORY's go-bag in his old locker (the bunk room, P1's SQ01 locker)
    { id = "sq48_locker", x = 34, y = 0, z = -122, w = 8, d = 8, script = "sq48.locker", when = { all = { { flag = "sq48.asked" }, { flag = "sq48.bag", is = false } } } },
  },
  props = {
    -- the rebuild crew's stores in the south-east store (new plate in crates, drums, a lamp) and along the halls' ends
    { id = "e3_aid_box", piece = "original2.produce_crates", x = 46, y = 0, z = 26, f = 270, scale = 0.35, solid = false },
    { id = "e3_st_1", piece = "pyrite.crate_stack_a", x = 40, y = 0, z = 30, f = 0, scale = 0.45 },
    { id = "e3_st_2", piece = "under.crate_pair", x = 30, y = 0, z = 10, f = 90, scale = 0.5 },
    { id = "e3_st_3", piece = "outskirt.drums_green_pair", x = 44, y = 0, z = -8, f = 0, scale = 0.55 },
    { id = "e3_st_4", piece = "snagem.scrap_plate", x = 28, y = 0, z = -16, f = 30, scale = 0.35, solid = false },
    { id = "e3_st_lamp", piece = "lights.lamp_stand", x = 46, y = 0, z = 14, f = 0, scale = 0.8, solid = false },
    { id = "e3_w_1", piece = "pyrite.crates_low", x = -60, y = 0, z = -70, f = 90, scale = 0.5 },
    { id = "e3_w_2", piece = "pyrite.barrel", x = -60, y = 0, z = -46, f = 0, scale = 0.6 },
    { id = "e3_e_1", piece = "under.metal_box", x = 54, y = 0, z = -46, f = 0, scale = 0.55 },
    { id = "e3_n_lamp", piece = "lights.barrel_lantern", x = 10, y = 0, z = -96, f = 0, solid = false },
    { id = "e3_s_lamp", piece = "lights.barrel_lantern_b", x = -12, y = 0, z = 34, f = 0, solid = false },
    { id = "e3_x_lamp", piece = "lights.barrel_lantern", x = -26, y = 0, z = -68, f = 0, solid = false },
    { id = "e3_paint", piece = "pyrite.barrel_lying", x = 10, y = 0, z = -44, f = 90, scale = 0.45, solid = false },
  },
  look = {
    glows = {
      { 46, 10, 14, 16, c = { 1.0, 0.85, 0.55 }, a = 0.25 },
      { 62, 12, -58, 8, c = { 1.0, 0.3, 0.2 }, a = 0.4, pulse = 2, when = { flag = "e3.vault_open", is = false } },
    },
  },
}
