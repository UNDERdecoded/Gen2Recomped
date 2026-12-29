-- COLOSSEUM+ POSTGAME round 2 room "plus:e3_vault": E3 SNAGEM REGROUPS - the VAULT, a HOLDING PEN now (COLOSSEUM_PLUS.md 3.5 E3).
-- The opening's machine room (S2_snatchroom_1: its green walls, the cage where the SNAG MACHINE stood, the breach in its south
-- wall - the gang bricked a door into it) BY REFERENCE, its collision from its own render triangles (prologue/DiscColl, as
-- P1's p1_snag). JORY in the machine's old cage (the disc model's own cage, west), WARDEN SLATE (sight), a side pen behind the north-east bars with a POKeMON tagged SOLD.
--   entries: 1 inside the south door (from the halls' east end).
local CAGED = { flag = "e3.jory_free", is = false }
return {
  kind = "room",
  id = "plus:e3_vault",
  base = "S2_building_1F_2",
  visual = "S2_snatchroom_1",
  discColl = { ceiling = 20, translucentFloors = true },
  -- the breach's white smoke sheet on the floor (the movie's smoke at the hole Wes came through) left out: the gang bricked
  -- a door into the breach (prologue/DiscColl.hide: the disc's own triangles collapsed, nothing added)
  backdrop = { kind = "dark", x0 = -34, z0 = -78, x1 = 58, z1 = 64 }, -- (prologue/P1Backdrop: no void past the walls)
  hide = { boxes = { { -30, 0.15, 26, 22, 8, 66 } } },
  title = "SNAGEM HIDEOUT - THE PENS",
  entries = { { -4, 0, 50, 180 } },
  doors = {
    { id = "out_s", x = -4, y = 0, z = 62, r = 7, to = { room = "plus:e3_hall", entry = 3 },
      look = { room = "M1_out", set = 1, x = -4, y = 0, z = 64, f = 0, hall = false } }, -- cpdoor1: hall = false: a way out toward the camera (a real breach) -- polishC: the door the gang hung in the breach (a disc double door whose clip visibly opens - D1_out set 2 / 3 panels stay shut in their clips; hm/HmDoor)
  },
  npcs = {
    { id = "e3_slate", char = 108, x = 24, y = 0, z = -14, f = 180, trainer = "e3.slate", sight = 36, name = "e3.slate_name" },
    { id = "e3_jory_vault", char = 90, x = -14, y = 0, z = 16, f = 90, talk = "e3.talk_jory", name = "e3.jory_name", when = CAGED },
  },
  triggers = {
    { id = "e3_vault_in", x = -4, y = 0, z = 40, w = 16, d = 8, script = "e3.vault_in", when = { flag = "e3.seen_vault", is = false } },
    { id = "sq48_ask", x = -4, y = 0, z = 30, w = 16, d = 6, script = "sq48.ask", when = { all = { { flag = "e3.jory_free" }, { flag = "sq48.asked", is = false } } } },
    { id = "e3_pen", x = 26, y = 0, z = -40, w = 8, d = 12, script = "e3.pen_mon", when = { flag = "e3.pen_mon", is = false } },
  },
  legendShow = { species = 52, x = 42, y = 0, z = -40, f = 270, h = 4, when = { flag = "e3.pen_mon", is = false } }, -- MEOWTH (disc model by reference)
  props = {
    { id = "e3_v_cages", piece = "pyrite.crate_pair", x = -24, y = 0, z = 40, f = 90, scale = 0.45 },
    { id = "e3_v_lamp", piece = "lights.lamp_stand", x = 8, y = 0, z = 52, f = 0, scale = 0.8, solid = false },
    { id = "e3_v_lamp2", piece = "lights.barrel_lantern", x = 14, y = 0, z = -60, f = 0, solid = false },
  },
  look = {
    glows = {
      { -12, 14, 16, 10, c = { 1.0, 0.3, 0.2 }, a = 0.4, pulse = 2, when = CAGED },
      { -12, 14, 16, 10, c = { 0.4, 1.0, 0.55 }, a = 0.35, when = { flag = "e3.jory_free" } },
    },
  },
}
