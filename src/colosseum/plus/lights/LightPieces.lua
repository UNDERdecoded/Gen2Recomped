-- COLOSSEUM+ NIGHT LIGHTS (lights round 1): the per-piece light table (COLOSSEUM_PLUS.md 20.2).
-- Pieces BY REFERENCE (catalog refs `theme.id`): which ones give light at night, of what kind, where on the piece
-- (`at` = socket as fractions of the piece's bounds, model space), and any colour / size of their own. Kinds,
-- defaults and the auto-tagging rules for pieces not listed here: lights/LightTable.lua. `false` = never a light.
-- Original data only (no disc data): a ref names a piece the player's own cache cuts at run time.
return {
  -- disc lamps (theme "lights")
  ["lights.street_lamp"] = { kind = "lamp", at = { 0.5, 0.95, 0.5 } },
  ["lights.barrel_lantern"] = { kind = "lantern", at = { 0.5, 0.82, 0.5 } },
  ["lights.barrel_lantern_b"] = { kind = "lantern", at = { 0.5, 0.82, 0.5 } },
  ["lights.glass_lamp"] = { kind = "lamp", at = { 0.5, 0.6, 0.5 }, r = 60 },
  ["lights.lamp_cone"] = { kind = "lamp", at = { 0.5, 0.75, 0.5 }, col = { 0.62, 1.0, 0.55 }, r = 50 },
  ["lights.wall_lamp_round"] = { kind = "lamp", at = { 0.5, 0.55, 0.9 }, r = 70 },
  ["lights.wall_sconce"] = { kind = "lamp", at = { 0.5, 0.7, 0.9 }, r = 60 },
  ["lights.lamp_stand"] = { kind = "lamp", at = { 0.5, 0.92, 0.5 }, r = 70 },
  ["lights.tube_light"] = { kind = "neon", col = { 0.82, 0.95, 1.0 }, at = { 0.5, 0.5, 0.9 } },
  ["lights.tube_light_b"] = { kind = "neon", col = { 0.82, 0.95, 1.0 }, at = { 0.5, 0.5, 0.9 } },
  ["lights.red_light_bar"] = { kind = "neon", col = { 1.0, 0.18, 0.14 }, at = { 0.5, 0.9, 0.5 }, r = 55, panel = false },
  -- disc signs / screens / machines
  ["signage.neon_station"] = { kind = "neon", col = { 0.45, 0.9, 1.0 } },
  ["signage.neon_arrow"] = { kind = "neon", col = { 1.0, 0.42, 0.7 } },
  ["signage.screen_green"] = { kind = "screen", col = { 0.45, 1.0, 0.55 } },
  ["signage.wall_terminal"] = { kind = "screen" },
  ["signage.lit_panel"] = { kind = "neon", col = { 0.95, 0.92, 0.8 } },
  ["signage.chimney_tv"] = false,
  ["under.chimney_tv"] = false,
  ["under.lamp_platform"] = { kind = "lamp", at = { 0.5, 0.95, 0.5 } },
  ["under.lamp_platform_small"] = { kind = "lamp", at = { 0.5, 0.95, 0.5 } },
  ["interiors.tv_set"] = { kind = "screen" },
  ["interiors.tv_bookcase"] = { kind = "screen", at = { 0.3, 0.55, 0.9 } },
  ["interiors.tv_flat"] = { kind = "screen" },
  ["interiors.pc_terminal"] = { kind = "screen", col = { 0.45, 1.0, 0.55 } },
  ["pyrite.furnace_shed"] = { kind = "fire", at = { 0.5, 0.22, 0.85 }, r = 120 },
  -- vehicles: two headlights at the front (+z) and a pool ahead
  ["cipher_lab.cipher_truck"] = { kind = "vehicle", sockets = { { 0.25, 0.3, 1.0 }, { 0.75, 0.3, 1.0 } }, fwd = { 0, 1 } },
  ["outskirt.locomotive"] = { kind = "vehicle", sockets = { { 0.5, 0.72, 1.0 } }, fwd = { 0, 1 }, r = 90 },
  ["snagem.wreck_hull"] = false,
  -- the originals (assets/catalog/original*.lua)
  ["original.campfire"] = { kind = "fire", at = { 0.5, 0.3, 0.5 } },
  ["original2.lamp_post"] = { kind = "lamp", at = { 0.5, 0.93, 0.5 } },
  ["original2.neon_frame"] = { kind = "neon", col = { 1.0, 0.4, 0.75 } },
  ["original3.lantern_post"] = { kind = "lantern", at = { 0.5, 0.86, 0.5 } },
  ["original3.harbour_lamp"] = { kind = "lamp", at = { 0.5, 0.93, 0.5 } },
  ["original3.lava_vent"] = { kind = "lava", at = { 0.5, 0.2, 0.5 } },
  ["original.fog_vent"] = false,
  ["original.gym_sign"] = false,
  ["original.road_gate_post"] = false,
}
