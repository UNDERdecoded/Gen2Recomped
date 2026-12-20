-- COLOSSEUM+ RAYQUAZA round 3: the trainers of LQ11 "The Ice Vault" (COLOSSEUM_PLUS.md 8 LQ11, 31.10) - RIME's Snagem vault
-- diggers (new characters). Post-game E7 levels (10.4: E6-E9 62-72), the disc's trainer AI by reference (ai = 8, as LQ09 /
-- LQ12). Battle floor by reference: the valley's (D2_valley_1_bf), as the NORTHREACH's diggers (ice_key).
-- + Shadows (10.6, appended after the last row): sh137 DEWGONG (DRIFT), sh138 CLOYSTER (SHALE) - none a Shadow anywhere else
-- (roster / legendaries / starters / the disc's 48, kit rayquaza3 lua2/cand.lua); RIME's SHADOW REGICE is the plan's sh35.
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 200 LEFTOVERS, 212 NEVERMELTICE.
local AI = 8
local STAGE = "D2_valley_1_bf"
return {
  kind = "trainers",
  ns = "lq11",
  list = {
    -- the cold caves: the diggers' camp guard (sight): + Shadow DEWGONG
    { id = "drift", name = "drift_name", model = "pkx_snach_zako_a1", stage = STAGE, prize = 6400, lose = "whiteout", ai = AI,
      intro = "drift_intro", after = "drift_after", beaten = "drift_beaten",
      mons = {
        { species = 87, level = 63, shadow = "sh137" },
        { species = 131, level = 62, moves = { 57, 58, 85, 109 }, item = 142 },   -- Lapras (Surf, Ice Beam, Thunderbolt, Confuse Ray; Sitrus)
        { species = 215, level = 62, moves = { 185, 8, 163, 97 }, item = 183 },   -- Sneasel (Faint Attack, Ice Punch, Slash, Agility; Quick Claw)
      } },
    -- the RIME FLOOR's north landing (sight): + Shadow CLOYSTER
    { id = "shale", name = "shale_name", model = "pkx_snach_zako_a2", stage = STAGE, prize = 6600, lose = "whiteout", ai = AI,
      intro = "shale_intro", after = "shale_after", beaten = "shale_beaten",
      mons = {
        { species = 91, level = 64, shadow = "sh138" },
        { species = 221, level = 63, moves = { 89, 59, 157, 36 }, item = 141 },  -- Piloswine (Earthquake, Blizzard, Rock Slide, Take Down; Lum)
        { species = 342, level = 63, moves = { 57, 58, 34, 156 }, item = 200 },  -- Sealeo (Surf, Ice Beam, Body Slam, Rest; Leftovers)
      } },
    -- RIME in the ICE VAULT: Shadow REGICE Lv 66 + WALREIN / GLALIE / JYNX (section 8)
    { id = "rime", name = "rime_name", model = "pkx_hunter_f_a2", stage = STAGE, prize = 12000, lose = "whiteout", ai = AI,
      mons = {
        { species = 402, level = 66, shadow = "sh35" },
        { species = 343, level = 65, moves = { 57, 58, 34, 156 }, item = 200 },  -- Walrein (Surf, Ice Beam, Body Slam, Rest; Leftovers)
        { species = 347, level = 65, moves = { 58, 242, 89, 153 }, item = 212 }, -- Glalie (Ice Beam, Crunch, Earthquake, Explosion; NeverMeltIce)
        { species = 124, level = 64, moves = { 94, 58, 142, 347 }, item = 142 }, -- Jynx (Psychic, Ice Beam, Lovely Kiss, Calm Mind; Sitrus)
      } },
    -- the rematch after a snag followed by a lost battle (REGICE kept, as LQ09 / LQ12)
    { id = "rime2", name = "rime_name", model = "pkx_hunter_f_a2", stage = STAGE, prize = 12000, lose = "whiteout", ai = AI,
      mons = {
        { species = 343, level = 65, moves = { 57, 58, 34, 156 }, item = 200 },
        { species = 347, level = 65, moves = { 58, 242, 89, 153 }, item = 212 },
        { species = 124, level = 64, moves = { 94, 58, 142, 347 }, item = 142 },
      } },
  },
}
