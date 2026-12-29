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
    -- townfit3: off the ring road for good (it left 10 u of a 49-55 u way, stood on one of the town's palm planters and over the
    -- canal): on the upper terrace's west lawn beside the stadium walk, facing the camera; no lane loses width (the west nook
    -- at -120,78 was tried: a town roof hides Wes there)
    { id = "gym4", style = "phenac", kit = "shell_hall", wing = false, x = -96.8, y = 33, z = -162.5, f = 15, w = 28, d = 20, floors = 2, windows = 1, -- townfit3
      -- townfit4 (was -91,-167 facing 0, 30 x 22): turned a little and away from the palm, so the walking camera sees the whole door,
      -- frame and lamps past the town house's corner; the terrace wall runs through its back only (hole: the doorway ends before it)
      sign = { w = 24, h = 8, y = 32 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym4_pumps", entry = 1 }, when = GYM_OPEN, hole = 10 }, -- townfit4: hole
      parts = {
        { piece = "original2.gym_emblem", x = 0, y = 44, z = 10.6, f = 0 }, -- townfit4: 20 deep now -- townfit3: z 13.6 (22 deep now); the standing gym sign is gone (the sign band and the emblem name the hall)
        { piece = "lights.glass_lamp", x = -11, z = 12, f = 0 }, -- townfit3: tight to the front (was 10 / 18) -- townfit4
        { piece = "lights.glass_lamp", x = 11, z = 12, f = 0 }, -- townfit3 -- townfit4
      } },
    -- the Canal Terrace gate (the south plaza's west rim, facing the fountain): a Phenac arch with the city's door panel
    -- polish5 (user 2026-12-18: "just a lone door with no building around the entrance"): the arch's free-standing door
    -- panel becomes a GATEHOUSE built into the terrace's foot - a Phenac hut of the city's own plaster, sandstone and blue
    -- glyph panels (bk_phenac), its lit door to the camera, glass lamps either side; the door's spot (z 80) is unchanged
    { id = "canal_gate", style = "phenac", kit = "shell_hut", x = 80, y = 0, z = 62, f = 0, w = 32, d = 14, windows = 1, -- townfit3: 90,64 (44 x 24): it halved the walk in front and stood by a townsman
      sign = { w = 26, h = 7, y = 20 },
      door = { stepIn = true, at = 0, to = { room = "plus:phenac_canal", entry = 1 } },
      parts = {
        { piece = "lights.glass_lamp", x = -11, z = 8.5, f = 0 }, -- townfit3: tight to the front; the two palm planters are gone (they stood in the walk)
        { piece = "lights.glass_lamp", x = 11, z = 8.5, f = 0, solid = false }, -- townfit3 (not solid: the way past is 52 u)
      } },
  },
}
