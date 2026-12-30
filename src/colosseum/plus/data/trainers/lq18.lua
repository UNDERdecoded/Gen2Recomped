-- COLOSSEUM+ RAYQUAZA round 7: the trainer of LQ18 "The Glass Labyrinth" (COLOSSEUM_PLUS.md 8 LQ18, 3.5 E14, 31.18) - CAPTAIN
-- VANE of the Collector's retrieval team (new) in the labyrinth's heart. A quest fights only its own trainers: his rows live
-- here (ns lq18). Post-game E14 levels (10.4), the disc's trainer AI by reference (ai = 8), Realgam's dome floor by reference.
-- Section 8 LQ18: Shadow MEWTWO Lv 78 (sh46, sealed heart that needs RADIANT POKeMON - 7.6 R6: 3) + ALAKAZAM / GARDEVOIR /
-- HYPNO / MR. MIME. Species by the disc's index (GARDEVOIR 394). Item rows: 141 LUM, 142 SITRUS, 179 BRIGHTPOWDER, 200 LEFTOVERS.
-- cpcred1 (user 2026-12-26: Mewtwo rescued BEFORE the credits): Mt. Battle's window - 72->43, 73->44, 78->46 (MEWTWO Lv 46).
local AI = 8
local GLASS = "D4_dome_2_bf"
-- (e14fin play: the support Lv 72-73 under MEWTWO's 78 - as LQ17's under MEW - and the cage's surge on MEWTWO alone
-- (`boostOnly`): with the boost on all four and the support at 74-75 a Lv 71-81 party was swept while Wes threw balls)
local SUPPORT = {
  { species = 65, level = 44 --[[cpcred1]], moves = { 94, 7, 8, 105 }, item = 179 },      -- Alakazam (Psychic, Fire Punch, Ice Punch, Recover; BrightPowder)
  { species = 394, level = 44 --[[cpcred1]], moves = { 94, 85, 347, 248 }, item = 142 },  -- Gardevoir (Psychic, Thunderbolt, Calm Mind, Future Sight; Sitrus)
  { species = 97, level = 43 --[[cpcred1]], moves = { 94, 95, 138, 115 }, item = 200 },   -- Hypno (Psychic, Hypnosis, Dream Eater, Reflect; Leftovers)
  { species = 122, level = 43 --[[cpcred1]], moves = { 94, 112, 113, 85 }, item = 141 },  -- Mr. Mime (Psychic, Barrier, Light Screen, Thunderbolt; Lum)
}
local function team(lead)
  local t = {}
  if lead then t[1] = lead end
  for _, m in ipairs(SUPPORT) do t[#t + 1] = m end
  return t
end
return {
  kind = "trainers",
  ns = "lq18",
  list = {
    -- the PSI CAGE's damper surges at half HP (MEWTWO's special attack + speed up), as the Collector's case did (UmbralPhase)
    { id = "vane", name = "vane_name", model = "pkx_agent_m_a3", stage = GLASS, prize = 22000, lose = "whiteout", ai = AI, boss = true,
      umbralPhase = {
        { at = "hp", species = 150, below = 0.5, line = "vane_phase", boost = { spa = 1, spe = 1 }, boostOnly = 150 },
      },
      mons = team({ species = 150, level = 46 --[[cpcred1]], shadow = "sh46" }) },
    -- after a snag and a lost battle: the team without MEWTWO
    { id = "vane2", name = "vane_name", model = "pkx_agent_m_a3", stage = GLASS, prize = 22000, lose = "whiteout", ai = AI, boss = true,
      mons = team(nil) },
  },
}
