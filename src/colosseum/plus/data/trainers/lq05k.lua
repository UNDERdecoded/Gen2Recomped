-- COLOSSEUM+ KYOGRE round 2: the KEY QUEST's trainer (ns "lq05k"; "The Tide Bell"): LIEUTENANT VASK, the dome's hatch-watch,
-- comes up to the Blackwater Trench's pressure hatch when the TIDE BELL rings - + Shadow MILOTIC (sh100, appended this round);
-- he carries the TIDE KEY. Post-game E5 levels, a full team, the disc's trainer AI by reference (ai = 8).
-- Item rows: 141 LUM, 142 SITRUS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq05k",
  list = {
    -- LIEUTENANT VASK at the pressure hatch, after the TIDE BELL rang (the key quest): + Shadow MILOTIC (sh100) - he drops
    -- the TIDE KEY
    { id = "vask", name = "vask_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 7400, lose = "whiteout", ai = AI,
      intro = "vask_intro", after = "vask_after", beaten = "vask_beaten",
      mons = {
        { species = 329, level = 62, shadow = "sh100" },
        { species = 130, level = 62, moves = { 127, 242, 89, 349 }, item = 141 },  -- Gyarados (Waterfall, Crunch, Earthquake, Dragon Dance; Lum)
        { species = 121, level = 62, moves = { 57, 94, 85, 105 }, item = 200 },    -- Starmie (Surf, Psychic, Thunderbolt, Recover; Leftovers)
        { species = 73, level = 61, moves = { 188, 57, 58, 92 }, item = 142 },     -- Tentacruel (Sludge Bomb, Surf, Ice Beam, Toxic; Sitrus)
      } },
    -- kyogre3 (the round-2 debt: VASK's MILOTIC was knocked out, never snagged): VASK held by the wardens at HOLLOWMERE
    -- after LQ05 - MILOTIC (sh100) RE-ISSUED once (COLOSSEUM_PLUS.md 3.7: knocked out -> owed); knocked out again it is
    -- GONE to the postgame recovery like any re-issued row
    { id = "vask2", double = false, name = "vask_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 7400, lose = "whiteout", ai = AI,
      intro = "vask2_intro", after = "vask2_after", beaten = "vask2_beaten",
      mons = {
        { species = 329, level = 63, shadow = "sh100", reissued = "sh100" }, -- (a 3.7 re-issue of the knocked-out row: PlusShadow keeps it in the team and marks it spent after)
        { species = 130, level = 63, moves = { 127, 242, 89, 349 }, item = 141 },
        { species = 121, level = 63, moves = { 57, 94, 85, 105 }, item = 200 },
      } },
  },
}
