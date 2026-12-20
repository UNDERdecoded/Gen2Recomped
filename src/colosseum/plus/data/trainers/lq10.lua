-- COLOSSEUM+ RAYQUAZA round 4: the trainers of LQ10 "The Rock Vault" (COLOSSEUM_PLUS.md 8 LQ10, 31.12) - CRAG's Snagem vault
-- diggers (new characters). Post-game E7 levels (10.4: E6-E9 62-72), the disc's trainer AI by reference (ai = 8). Battle floor by
-- reference: the valley's (D2_valley_1_bf), as LQ11.
-- + Shadows (10.6, appended after the last row): sh139 KABUTOPS (TALUS), sh140 OMASTAR (SCREE) - none a Shadow anywhere else
-- (roster / legendaries / starters / the disc's 48, kit rayquaza4 lua2/cand.lua); CRAG's SHADOW REGIROCK is the plan's sh34.
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 200 LEFTOVERS, 213 HARD STONE.
local AI = 8
local STAGE = "D2_valley_1_bf"
return {
  kind = "trainers",
  ns = "lq10",
  list = {
    { id = "talus", name = "talus_name", model = "pkx_snach_zako_a3", stage = STAGE, prize = 6400, lose = "whiteout", ai = AI,
      intro = "talus_intro", after = "talus_after", beaten = "talus_beaten",
      mons = {
        { species = 141, level = 63, shadow = "sh139" },
        { species = 111, level = 62, moves = { 89, 157, 30, 39 }, item = 183 },   -- Rhyhorn (Earthquake, Rock Slide, Horn Attack, Tail Whip; Quick Claw)
        { species = 74, level = 62, moves = { 89, 157, 120, 111 }, item = 141 },   -- Geodude (Earthquake, Rock Slide, Selfdestruct, Defense Curl; Lum)
      } },
    { id = "scree", name = "scree_name", model = "pkx_snach_zako_a1", stage = STAGE, prize = 6600, lose = "whiteout", ai = AI,
      intro = "scree_intro", after = "scree_after", beaten = "scree_beaten",
      mons = {
        { species = 139, level = 64, shadow = "sh140" },
        { species = 247, level = 63, moves = { 157, 242, 89, 103 }, item = 213 }, -- Pupitar (Rock Slide, Crunch, Earthquake, Screech; Hard Stone)
        { species = 140, level = 63, moves = { 57, 157, 163, 182 }, item = 142 }, -- Kabuto (Surf, Rock Slide, Slash, Protect; Sitrus)
      } },
    -- CRAG in the ROCK VAULT: Shadow REGIROCK Lv 66 + GOLEM / STEELIX / AGGRON (section 8)
    { id = "crag", name = "crag_name", model = "pkx_snach_zako_a2", stage = STAGE, prize = 12000, lose = "whiteout", ai = AI,
      mons = {
        { species = 401, level = 66, shadow = "sh34" },
        { species = 76, level = 65, moves = { 89, 157, 153, 111 }, item = 200 },  -- Golem (Earthquake, Rock Slide, Explosion, Defense Curl; Leftovers)
        { species = 208, level = 65, moves = { 89, 242, 157, 231 }, item = 141 }, -- Steelix (Earthquake, Crunch, Rock Slide, Iron Tail; Lum)
        { species = 384, level = 66, moves = { 231, 89, 157, 334 }, item = 142 }, -- Aggron (Iron Tail, Earthquake, Rock Slide, Iron Defense; Sitrus)
      } },
    { id = "crag2", name = "crag_name", model = "pkx_snach_zako_a2", stage = STAGE, prize = 12000, lose = "whiteout", ai = AI,
      mons = {
        { species = 76, level = 65, moves = { 89, 157, 153, 111 }, item = 200 },
        { species = 208, level = 65, moves = { 89, 242, 157, 231 }, item = 141 },
        { species = 384, level = 66, moves = { 231, 89, 157, 334 }, item = 142 },
      } },
  },
}
