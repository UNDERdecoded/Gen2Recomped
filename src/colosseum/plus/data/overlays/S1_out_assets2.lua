-- COLOSSEUM+ assets round 2 (asset library): Outskirt Stand (disc room S1_out, by reference) - GYM 2's EXTERIOR
-- (user feedback 2026-12-16): the STAND RAIL YARD gym as a real building of the Stand - an engine shed of the
-- Outskirt building kit (bk_outskirt: the diner's rusty panels and checker trim, by reference) by the freight cars
-- next to Plus r9's original door spot (user: "looked better in its old location"; round 2b: turned 15 deg so it
-- clears the cars - collision-fit pass - its lit entrance facing the camera), a gym sign and lamps at a lit entrance, the game's own sliding car
-- door (M4_train_1F prop set 1). The door leads to Plus r9's plus:gym2_yard (entry 1); the yard's exit should
-- come back with `to = { room = "S1_out", entry = 1, building = "gym2" }` (round 3 spot: at = { -72, 57.9, 15 }).
local GYM_OPEN = { any = { { all = { { badges = 1 }, { discFlag = 1071 } } }, { flag = "hm.circuit_open" } } }
return {
  kind = "overlay",
  room = "S1_out",
  buildings = {
    -- round 3 (user 2026-12-16: never hide another building / NPC; "Outskirt near its old r9 spot"; fronts toward the
    -- fixed camera): the 80 x 40 shed stood in front of the freight cars (hid them from the camera); a 44 x 26 shed
    -- passes every hard rule of the placement fit at (-80, 28), 15 deg off south, south of the cars at r9's spot
    { id = "gym2", style = "outskirt", kit = "shell_hall", wing = false, x = -80, y = 0, z = 28, f = 15, w = 44, d = 26, floors = 1, roof = "shed", rise = 10, windows = 2,
      sign = { w = 32, h = 8, y = 18 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym2_yard", entry = 1 }, when = GYM_OPEN },
      parts = {
        { piece = "original.gym_sign", x = -21, z = 20, f = 0 }, -- cpdoor1: clear of the doorway (was -17; the lamps -9 / 9)
        { piece = "original2.gym_emblem", x = 0, y = 32, z = 13.6, f = 0 },
        { piece = "lights.street_lamp", x = -12, z = 18, f = 0 },
        { piece = "lights.street_lamp", x = 12, z = 18, f = 0 },
        { piece = "outskirt.drums_green_pair", x = 26, z = 4, f = 0 },
      } },
  },
}
