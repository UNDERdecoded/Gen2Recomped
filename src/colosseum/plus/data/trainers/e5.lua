-- COLOSSEUM+ KYOGRE round 6: chapter E5 SALTWIND "The Net Raiders" (ns "e5"): CAPTAIN ONDRA's remnant divers raiding
-- Saltwind Cove's nets from a camp on the Saltwind Isles. + Shadows SEALEO (sh124), GOREBYSS (sh125), WAILORD (sh126) -
-- appended to the roster this round, not a Shadow anywhere else. Post-game E5 levels (56-60), the disc's trainer AI by
-- reference (ai = 8). Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "e5",
  list = {
    -- RAIDER SKATE on the Cove's jetty, caught at the nets (scripted): + Shadow SEALEO
    { id = "skate", double = false, name = "skate_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 5200, lose = "whiteout", ai = AI,
      after = "skate_after",
      mons = {
        { species = 342, level = 56, shadow = "sh124" },
        { species = 87, level = 55, moves = { 58, 57, 156, 34 }, item = 142 },    -- Dewgong (Ice Beam, Surf, Rest, Body Slam; Sitrus)
      } },
    -- NETTER BRISA on the Isles' beach (sight; no Shadow)
    { id = "brisa", name = "brisa_name", model = "pkx_akami_f_a1", stage = "M1_out_bf", prize = 5000, lose = "whiteout", ai = AI,
      intro = "brisa_intro", after = "brisa_after", beaten = "brisa_beaten",
      mons = {
        { species = 117, level = 56, moves = { 57, 58, 104, 239 }, item = 198 },  -- Seadra (Surf, Ice Beam, Double Team, Twister; Scope Lens)
        { species = 326, level = 56, moves = { 152, 242, 14, 57 }, item = 183 },  -- Corphish (Crabhammer, Crunch, Swords Dance, Surf; Quick Claw)
        { species = 73, level = 57, moves = { 188, 57, 58, 92 }, item = 142 },    -- Tentacruel (Sludge Bomb, Surf, Ice Beam, Toxic; Sitrus)
      } },
    -- RAIDER GULLY on the reef path (sight): + Shadow GOREBYSS
    { id = "gully", name = "gully_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 5600, lose = "whiteout", ai = AI,
      intro = "gully_intro", after = "gully_after", beaten = "gully_beaten",
      mons = {
        { species = 375, level = 58, shadow = "sh125" },
        { species = 91, level = 57, moves = { 58, 57, 191, 48 }, item = 141 },    -- Cloyster (Ice Beam, Surf, Spikes, Supersonic; Lum)
        { species = 171, level = 57, moves = { 85, 57, 109, 86 }, item = 142 },   -- Lanturn (Thunderbolt, Surf, Confuse Ray, Thunder Wave; Sitrus)
      } },
    -- BOSUN KELLAN at the raiders' winch (the chapter's boss, scripted, single battle): + Shadow WAILORD
    { id = "kellan", double = false, name = "kellan_name", model = "pkx_hunter_m_a1", stage = "D1_labo_B1_bf", prize = 8800, lose = "whiteout", ai = AI,
      after = "kellan_after",
      mons = {
        { species = 314, level = 60, shadow = "sh126" },
        { species = 331, level = 59, moves = { 242, 57, 89, 104 }, item = 183 },  -- Sharpedo (Crunch, Surf, Earthquake, Double Team; Quick Claw)
        { species = 130, level = 59, moves = { 127, 242, 89, 349 }, item = 200 }, -- Gyarados (Waterfall, Crunch, Earthquake, Dragon Dance; Leftovers)
        { species = 119, level = 58, moves = { 127, 32, 97, 104 }, item = 198 },  -- Seaking (Waterfall, Horn Drill, Agility, Double Team; Scope Lens)
      } },
  },
}
