-- COLOSSEUM+ overlay on the disc room M1_out (Phenac City), by reference.
-- Positions are room units; char = a row of the game's character table.
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "tamsin", char = 25, x = -62, y = 0, z = 92, f = 270, talk = "test_ledger.talk_tamsin", name = "test_ledger.tamsin_name", when = { dev = true } }, -- coordfix testnpc: user "remove the test characters" -> developer-only (like annex_door)
    -- TEST (round 2): a + trainer, a real battle on talk or when he sees Wes
    { id = "corwin", char = 7, x = -30, y = 0, z = 122, f = 180, -- phwall1: -40,120 -> -30,122 (he stood 14 u inside the plaza's palm planter: the wallin audit)
 trainer = "test_ledger.corwin", sight = 30,
      name = "test_ledger.corwin_name", when = { dev = true } }, -- coordfix testnpc
    -- TEST (round 3): a + trainer whose loss is a real whiteout; talk only (no sight)
    { id = "brask", char = 7, x = -90, y = 0, z = 100, f = 90, trainer = "test_ledger.brask", name = "test_ledger.brask_name", when = { dev = true } }, -- coordfix testnpc
  },
  zones = {
    -- TEST (round 2): wild encounters while walking here
    { id = "sand_patch", x = -80, y = 0, z = 128, w = 8, d = 8, table = "test_ledger.sand", rate = 0.25, when = { dev = true } }, -- coordfix testnpc
  },
  doors = {
    -- TEST: a + door into the + room "plus:test_annex" (opens once Tamsin was helped)
    -- polish6 (user 2026-12-18: "the TEST annex_door: hide it from players or give it an entrance"): a bare door spot with
    -- no building, so it is a DEVELOPER-only door now (PlusCond { dev = true }: colosseum_plus/dev/editor.txt)
    { id = "annex_door", x = -78, y = 0, z = 66, r = 5, to = { room = "plus:test_annex", entry = 1 },
      when = { all = { { flag = "test_ledger.helped" }, { dev = true } } } },
  },
}
