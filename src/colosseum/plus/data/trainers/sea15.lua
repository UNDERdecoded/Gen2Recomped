-- COLOSSEUM+ KYOGRE round 15: the sea expansion's trainer (ns "sea15"; "Charted Waters"): OLD SALT MARLOW on GULL STACK's
-- landing (a sight trainer, no Shadow). Post-game Isles levels; the disc's trainer AI by reference (ai = 8).
-- Item rows: 141 LUM, 142 SITRUS, 200 LEFTOVERS, 198 SCOPE LENS.
local AI = 8
return {
  kind = "trainers",
  ns = "sea15",
  list = {
    { id = "marlow", name = "marlow_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "marlow_intro", after = "marlow_after", beaten = "marlow_beaten",
      mons = {
        { species = 310, level = 60, moves = { 57, 17, 182, 58 }, item = 142 },  -- Pelipper (Surf, Wing Attack, Protect, Ice Beam; Sitrus)
        { species = 171, level = 60, moves = { 57, 85, 109, 156 }, item = 141 }, -- Lanturn (Surf, Thunderbolt, Confuse Ray, Rest; Lum)
        { species = 230, level = 62, moves = { 57, 225, 58, 97 }, item = 198 },  -- Kingdra (Surf, DragonBreath, Ice Beam, Agility; Scope Lens)
      } },
  },
}
