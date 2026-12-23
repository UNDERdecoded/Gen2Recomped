-- COLOSSEUM+ assets round 2 (asset library): Phenac City (disc room M1_out, by reference) - kit BUILDINGS:
--   * GYM 4's EXTERIOR (user feedback 2026-12-16): the PHENAC PUMP HALL (the Waterworks' pump house), a two-storey
--     block of the Phenac building kit (bk_phenac: the city's white plaster, sandstone and blue glyph panels, by
--     reference), gym sign, emblem, lamps, the game's own Phenac door panel (M1_out prop set 1). Round 2b (user: the
--     east-terrace spot sat in the terrace wall and its door was not visible from the default camera): moved by a
--     collision-fit pass to the south plaza's west pocket, back towards the outer ring wall, turned 30 deg to it, the
--     lit, signed entrance facing the camera. The door leads to Plus r9's plus:gym4_pumps (entry 1); the hall's exit
--     should come back with `to = { room = "M1_out", entry = 1, at = { -66, 307, 30 } }`.
--   * the CANAL TERRACE gate: an arch at the foot of the east terrace between the plazas, facing the camera
--     -> plus:phenac_canal (a new district).
local GYM_OPEN = { any = { { all = { { badges = 3 }, { discFlag = 1101 } } }, { flag = "hm.circuit_open" } } }
return {
  kind = "overlay",
  room = "M1_out",
  buildings = {
    -- polish7 (r6's pathfinder found no path to the door; hand-checked on M1_out's collision): the pump hall stood across
    -- the whole paved ring between the two canals, so its door (facing down the ring toward the south road, where the
    -- ring is walled off) was in a pocket nobody could reach. Narrowed 40 -> 30 and set 6 u toward the inner canal: a
    -- 13 u walk now runs past its outer side from the west bridge to the door; the standing gym sign moved to the
    -- door's inner side (it blocked that walk), the planter dropped. The hall's exit: at = { -61.3, 303.8, 30 }.
    { id = "gym4", style = "phenac", kit = "shell_hall", wing = false, x = -76.8, y = 0, z = 277, f = 30, w = 30, d = 26, floors = 2, windows = 1,
      sign = { w = 24, h = 8, y = 32 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym4_pumps", entry = 1 }, when = GYM_OPEN },
      parts = {
        { piece = "original.gym_sign", x = 19, z = 22, f = 0 }, -- polish7: was x -20 (in the new walk)
        { piece = "original2.gym_emblem", x = 0, y = 44, z = 13.6, f = 0 },
        { piece = "lights.glass_lamp", x = -10, z = 18, f = 0 },
        { piece = "lights.glass_lamp", x = 10, z = 18, f = 0 },
      } },
    -- the Canal Terrace gate (the south plaza's west rim, facing the fountain): a Phenac arch with the city's door panel
    -- polish5 (user 2026-12-18: "just a lone door with no building around the entrance"): the arch's free-standing door
    -- panel becomes a GATEHOUSE built into the terrace's foot - a Phenac hut of the city's own plaster, sandstone and blue
    -- glyph panels (bk_phenac), its lit door to the camera, glass lamps either side; the door's spot (z 80) is unchanged
    { id = "canal_gate", style = "phenac", kit = "shell_hut", x = 90, y = 0, z = 64, f = 0, w = 44, d = 24, windows = 1,
      sign = { w = 26, h = 7, y = 20 },
      door = { stepIn = true, at = 0, to = { room = "plus:phenac_canal", entry = 1 } },
      parts = {
        { piece = "phenac.palm_planter", x = -30, z = 18, f = 0, scale = 0.8 },
        { piece = "phenac.palm_planter", x = 30, z = 18, f = 0, scale = 0.8 },
        { piece = "lights.glass_lamp", x = -13, z = 15, f = 0 },
        { piece = "lights.glass_lamp", x = 13, z = 15, f = 0 },
      } },
  },
}
