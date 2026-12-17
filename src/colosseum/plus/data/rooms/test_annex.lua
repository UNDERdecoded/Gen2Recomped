-- COLOSSEUM+ room "plus:test_annex": the geometry and collision of a disc house
-- (M1_houseA_1F) used BY REFERENCE, without its NPC rows, links or script.
return {
  kind = "room",
  id = "plus:test_annex",
  base = "M1_houseA_1F",
  title = "TEST: Ledger storeroom",
  entries = { { base = 1 } },
  triggers = {
    { id = "arrive_hint", x = 1, y = 0, z = 16, w = 6, d = 6, script = "test_ledger.annex_hint", once = true },
    { id = "shelf", x = 1, y = 0, z = -10, w = 8, d = 4, script = "test_ledger.annex_shelf" },
  },
  doors = {
    { id = "back_out", x = 1, y = 0, z = 25, r = 5, to = { room = "M1_out", entry = 5 } },
  },
  props = {
    { id = "ledger_crate", model = "t_box_00", x = 12, y = 0, z = 0, f = 0, solid = true },
  },
}
