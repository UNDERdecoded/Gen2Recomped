-- COLOSSEUM+ assets round 2 (asset library): Pyrite Town (disc room M2_out, by reference) - kit BUILDINGS
-- (assets/Buildings, COLOSSEUM_PLUS.md 17.10), nothing of the disc room is changed:
--   * GYM 1's EXTERIOR (user feedback 2026-12-16: "the + gym entrances aren't obvious"): the PYRITE ORE HALL as
--     a real building on the north plaza (west of the landing ring, clear of the path to the Colosseum), built
--     from the Pyrite building kit (bk_pyrite: rusted panels, riveted steel, the town's own atlas by reference),
--     a gym sign, a badge plinth and two street lamps at a lit entrance; its door is the game's own Pyrite door
--     (round 2b, user feedback: "sits inside a wall", then "put it back where it was and rotate it so the door and
--     the face look onto the walkable plaza, visible from the default camera": a collision-fit pass around round
--     8's door spot (-40, 107) - clean disc floor, no NPC / entry / warp, door reachable - stands it on the plaza's
--     west side just north-west of that spot, turned 60 deg so the lit entrance faces the plaza and the camera)
--     panel (M2_out prop set 3: clip + sound) and leads to Plus r9's interior plus:gym1_hall (entry 1); the
--     hall's exit should come back with `to = { room = "M2_out", entry = 1, building = "gym1" }` (round 3 spot: at = { -99.7, 82.9, 15 }).
--   * the SCRAP MARKET's gate: an arch against the east cliff above the south entrance, facing the camera -> plus:pyrite_market.
local GYM_OPEN = { any = { { all = { { visited = "M2_out" }, { discFlag = 1033 } } }, { flag = "hm.circuit_open" } } }
return {
  kind = "overlay",
  room = "M2_out",
  buildings = {
    -- round 3 (user 2026-12-16: never block / hide another building or an NPC; fronts toward the fixed camera): the
    -- placement fit with every hard rule (clean floor + margin, no NPC row / walker / door / approach under or behind
    -- it from the camera, no geometry over it, approach walkable, nothing cut off) leaves no clean 60 x 40 or 48 x 32
    -- spot near round 8's door (-40, 107); a 40 x 28 hall passes them all at (-108, 52), 15 deg off south, 75 u from it
    { id = "gym1", style = "pyrite", kit = "shell_hall", wing = false, x = -108, y = 0, z = 52, f = 15, w = 40, d = 28, floors = 2, windows = 2,
      sign = { w = 30, h = 8, y = 34 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym1_hall", entry = 1 }, when = GYM_OPEN },
      parts = {
        { piece = "original.gym_sign", x = -17, z = 24, f = 0 },
        { piece = "original2.gym_emblem", x = 0, y = 50, z = 14.6, f = 0 },
        { piece = "lights.street_lamp", x = -10, z = 20, f = 0 },
        { piece = "lights.street_lamp", x = 10, z = 20, f = 0 },
        { piece = "original.badge_plinth", x = 17, z = 24, f = 0 },
        { piece = "pyrite.crate_stack_a", x = -25, z = 4, f = 90 },
        { piece = "pyrite.barrel_group", x = 25, z = 6, f = 0 },
      } },
    -- the market gate (east cliff, south entrance): a Pyrite arch with the town's door panel
    -- polish5 (user 2026-12-18, the Phenac report: a + door standing alone without a building): the arch becomes a
    -- GATEHOUSE in Pyrite's riveted iron and plank (bk_pyrite), 8 u further back so its door keeps the arch's spot
    { id = "market_gate", style = "pyrite", kit = "shell_hut", x = 70.1, y = 0, z = 158.3, f = 345, w = 40, d = 24, windows = 1,
      door = { stepIn = true, at = 0, to = { room = "plus:pyrite_market", entry = 1 } },
      parts = {
        { piece = "bk_pyrite.sign", x = -30, z = 16, f = 0, kit = { w = 22, h = 7, y = 16 } },
        { piece = "lights.barrel_lantern", x = 24, z = 16, f = 0 },
      } },
  },
}
