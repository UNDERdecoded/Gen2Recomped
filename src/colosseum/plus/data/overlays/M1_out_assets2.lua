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
    { id = "gym4", style = "phenac", kit = "shell_hall", wing = false, x = -82, y = 0, z = 280, f = 30, w = 40, d = 26, floors = 2, windows = 1,
      sign = { w = 30, h = 8, y = 32 },
      door = { at = 0, to = { room = "plus:gym4_pumps", entry = 1 }, when = GYM_OPEN },
      parts = {
        { piece = "original.gym_sign", x = -20, z = 22, f = 0 },
        { piece = "original2.gym_emblem", x = 0, y = 44, z = 13.6, f = 0 },
        { piece = "lights.glass_lamp", x = -11, z = 18, f = 0 },
        { piece = "lights.glass_lamp", x = 11, z = 18, f = 0 },
        { piece = "phenac.planter_round", x = 22, z = 20, f = 0, scale = 0.6 },
      } },
    -- the Canal Terrace gate (the south plaza's west rim, facing the fountain): a Phenac arch with the city's door panel
    { id = "canal_gate", style = "phenac", kit = "arch", x = 90, y = 0, z = 72, f = 0, w = 36, d = 8,
      door = { at = 0, to = { room = "plus:phenac_canal", entry = 1 } },
      parts = {
        { piece = "phenac.palm_planter", x = -30, z = 10, f = 0, scale = 0.8 },
        { piece = "phenac.palm_planter", x = 30, z = 10, f = 0, scale = 0.8 },
      } },
  },
}
