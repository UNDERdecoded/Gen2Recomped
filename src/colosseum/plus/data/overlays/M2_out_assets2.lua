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
    -- townfit3: -108,52 f15 (40 x 28) stood in the open plaza: 0 u of its 60 u way was left beside it and from behind it filled
    -- 55% of the picture (Wes gone). Now against the north street's back wall, facing the camera, on the way to the Colosseum:
    -- nobody walks behind it, no lane loses width (a front in the west wall at -134,-83 was tried: a town building hid it)
    { id = "gym1", style = "pyrite", kit = "shell_hall", wing = false, x = 10, y = 0, z = -322, f = 0, w = 22, d = 24, floors = 1, windows = 2, -- townfit3
      -- townfit6: 26 -> 22 wide, two storeys -> one: its east wall stood 5 u inside the disc's gate block at the bridge's mouth and the tall wall
      -- filled half the picture of whoever walked onto the bridge (the door and the front keep their place)
      -- townfit4 (was 2,-338, 36 wide): the disc's generator stood over the left third of the front. Forward out of the alcove and
      -- narrowed to stand between the generator and the north road's mouth: the whole front is free, back and sides stay in the gap
      sign = false, -- townfit6: the emblem over the door names it (was a 22 x 8 band at y 34, over the roof now) -- townfit4: 30 wide
      door = { stepIn = true, at = 0, to = { room = "plus:gym1_hall", entry = 1 }, when = GYM_OPEN },
      parts = {
        { piece = "original2.gym_emblem", x = 0, y = 29.5, z = 12.6, f = 0 }, -- townfit6: y 50 (one storey now) -- townfit3: z 14.6 (the shell is 24 deep now)
        { piece = "lights.street_lamp", x = -10.5, z = 14, f = 0 }, -- townfit3: tight to the front (was 10 / 20) -- townfit4: 26 wide now -- townfit6: 22
        { piece = "lights.street_lamp", x = 10.5, z = 14, f = 0 }, -- townfit3 -- townfit4
        -- townfit3: the standing sign, the badge plinth, the crates and the barrels are gone (they stood in the way in front; the
        -- hall's own sign band and emblem name it)
      } },
    -- the market gate (east cliff, south entrance): a Pyrite arch with the town's door panel
    -- polish5 (user 2026-12-18, the Phenac report: a + door standing alone without a building): the arch becomes a
    -- GATEHOUSE in Pyrite's riveted iron and plank (bk_pyrite), 8 u further back so its door keeps the arch's spot
    -- townfit3: 70,158 f345 (40 x 24) closed the way from the canyon up into town once its walls were solid, and stood on a
    -- townsman; 28 x 18 now, set into the east cliff beside the same spot
    { id = "market_gate", style = "pyrite", kit = "shell_hut", x = 76, y = 0, z = 126, f = 338, w = 26, d = 18, windows = 1, -- townfit4: was 79,132 f345 28 wide: the rock cut into the front's right corner -- townfit3 (97,161 was tried: out of the camera's sight)
      door = { stepIn = true, at = 0, to = { room = "plus:pyrite_market", entry = 1 } },
      parts = {
        { piece = "bk_pyrite.sign", x = 0, y = 6, z = 10, f = 0, kit = { w = 22, h = 7, y = 16 } }, -- townfit3: over the door (was a post 30 u to its side)
        { piece = "lights.barrel_lantern", x = 12, z = 12, f = 0, solid = false }, -- townfit3: by the door (was 24 / 16)
      } },
  },
}
