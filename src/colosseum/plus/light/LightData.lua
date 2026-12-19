-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: THE LIGHT SYSTEM'S NUMBERS (COLOSSEUM_PLUS.md 7, user answers 14.3 R1-R7).
-- Original data only: every rate, gate and move here is the plan's own (tunable; P11 measures them in
-- real play). Nothing in this file comes from the disc. Light moves borrow a DISC move's battle row
-- and sequence BY REFERENCE (`anim` = the disc move number, read from the player's own cache at run time),
-- as plus/data/moves/plus_moves.lua does for ROCK CLIMB / DEFOG.

return {
  version = 1,

  -- where Glow starts: I4 "The First Glow" sets this + flag (R2: from then on ANY POKeMON can grow Glow)
  unlock = { flag = "light.unlocked" },

  -- 7.2 tiers: 0 none, 1 LIGHT, 2 RADIANT, 3 IRIDESCENT (LIGHT round 2, user request 2026-12-18)
  tiers = {
    light = { glow = 4500, friendship = 255 },                        -- + friendship at maximum
    radiant = { glow = 13500, wins = 50, trial = true },               -- + 50 wins since LIGHT + the Radiant trial
    -- IRIDESCENT (tier 3): PROPOSED by the coordinator, the user may adjust every number here.
    -- RADIANT already + Glow 40,500 (3 x RADIANT) + 150 wins since turning RADIANT + 10 Shadow POKeMON snagged or
    -- purified while it was in the party + the IRIDESCENT trial at the Relic Circle (post-game: after E9) + at most
    -- ONE IRIDESCENT POKeMON per 7 days of play time (+ var light.iridAt).
    iridescent = { glow = 40500, wins = 150, shadows = 10, trial = true, after = { flag = "e9.done" },
      cooldown = 7 * 24 * 3600 },
  },
  -- the IRIDESCENT trial (LightRitual.iridescent): a gauntlet of strong Shadow foes at the Relic Circle, won with the
  -- chosen POKeMON leading (original foes; their Shadows are echoes the Circle shows - never snaggable, no roster row)
  iridescentTrial = {
    { name = "ECHO OF THE SEALED", mons = { { species = 248, level = 72 }, { species = 229, level = 70 } } },   -- TYRANITAR, HOUNDOOM
    { name = "ECHO OF THE STORM", mons = { { species = 130, level = 74 }, { species = 376, level = 72 } } },   -- GYARADOS, ABSOL (the disc's index)
    { name = "ECHO OF THE DEEP", mons = { { species = 400, level = 76 }, { species = 397, level = 75 } } },    -- METAGROSS, SALAMENCE (the disc's index)
  },
  maxGlow = 99999,
  bars = 5,                     -- 5 bars toward LIGHT, then 5 gold bars toward RADIANT (the summary gauge)

  -- 7.3 sources
  rates = {
    stepsPerGlow = 8,           -- walking in the party: 1 per 8 steps (a step = Heart44's 7 units; the bike: RoadPatch's ride steps)
    dayCareStepsPerGlow = 16,   -- in the Day-Care: half rate
    battle = 20,                -- a battle it took part in and did not faint in
    battleShadow = 30,          -- ... against Cipher / Shadow foes (a foe POKeMON with a Shadow id)
    battleBoss = 100,           -- ... boss battles (a + trainer with boss / gym / phase rules / a legendary)
    relicStone = 150,           -- in the party at the Relic Stone, once per 2 hours of play (per POKeMON)
    relicCircle = 250,          -- in the party at the Relic Circle (after I4), once per 2 hours of play
    visitCooldown = 7200,       -- seconds of play time
    questMin = 300, questMax = 1000, -- board requests / Light quests (SQ57 ...): the script names the amount in this range
    faint = 20,                 -- fainting: -20, never below the current tier's floor
    partyLight = 0.20,          -- + 20 % for each OTHER Light POKeMON in the party
    partyRadiant = 0.40,        -- + 40 % for each other Radiant one
    partyCap = 0.80,            -- at most + 80 % in all
  },
  -- the places the visits are counted in (rooms by name: the disc's Relic Stone room; the + Relic Circle room once built)
  places = {
    relicStone = { "M3_shrine_1F" },
    relicCircle = { "plus:relic_circle" },
  },
  -- bosses by + trainer reference (ns.id) besides the automatic rules (spec.boss / gym / phase / legendary)
  bossTrainers = {},

  -- the walking friendship the Light gate needs (+ runs only; the port had no friendship from walking):
  -- the Gen 3 rule, +1 for each party POKeMON every 128 steps (SOOTHE BELL: Items51 already scales rises)
  friendshipWalk = { steps = 128, add = 1, cap = 255 },

  -- 7.5 the stat bonus (battle only; never stored in the member's record, so no peer ever sees it)
  bonus = { [1] = 0.05, [2] = 0.10, [3] = 0.15 }, -- IRIDESCENT +15 % (proposed)
  radiantIv = 5,                -- once, on becoming RADIANT: +5 to each IV (cap 31)
  iridescentIv = 5,             -- once more, on becoming IRIDESCENT (cap 31; proposed)

  -- 7.5 LIGHT BURST: once per battle per POKeMON
  burst = {
    heavyHit = 0.33,            -- a hit that takes at least a third of its maximum HP is "heavy"
    partnerFaint = true,        -- ... or its partner faints
    turns = { [1] = 2, [2] = 3, [3] = 3 },
    uses = { [1] = 1, [2] = 1, [3] = 2 },  -- IRIDESCENT BURST: may start twice in one battle (proposed)
    stages = 1,                 -- +1 to every stat stage for the Burst (taken back when it ends)
    noMiss = true,
    radiantPower = 1.5,         -- RADIANT: Light moves x1.5 during the Burst
    radiantCallSnap = true,     -- RADIANT: a CALL during the Burst snaps adjacent foe Shadows out of Hyper Mode
  },

  -- 7.5 LIGHT MOVES (original names; + move numbers 0x210.. inside PlusMoves' 0x200 range)
  lightType = -2,               -- typeless here (as Battle20's SHADOW RUSH is -1): super effective vs a Shadow, neutral otherwise
  shadowFactor = 2,             -- super effective against a Shadow POKeMON
  moves = {
    { id = "gleam_rush", num = 0x210, name = "GLEAM RUSH", tier = 1, power = 70, acc = 100, pp = 15, cat = "physical",
      anim = 98, desc = "A rush of warm light. Hits one foe." },                              -- borrows QUICK ATTACK's sequence (priority dropped)
    { id = "kindle", num = 0x211, name = "KINDLE", tier = 1, power = 0, acc = 0, pp = 10, fx = "kindle",
      anim = 215, desc = "Heals the partner 1/4 HP. Calms Shadow foes' Hyper Mode for 3 turns." }, -- HEAL BELL's sequence
    { id = "dawn_wave", num = 0x212, name = "DAWN WAVE", tier = 2, power = 80, acc = 100, pp = 10, cat = "special",
      anim = 304, desc = "A wave of dawn light that hits all foes." },                        -- HYPER VOICE's sequence (both foes)
    { id = "halo_guard", num = 0x213, name = "HALO GUARD", tier = 2, power = 0, acc = 0, pp = 10, fx = "halo",
      anim = 182, desc = "Protects the user. A Shadow foe that hits it loses heart." },      -- PROTECT's sequence
    { id = "clear_sky", num = 0x214, name = "CLEAR SKY", tier = 2, power = 0, acc = 0, pp = 5, fx = "clear",
      anim = 114, desc = "Ends weather and Shadow-made field effects." },                     -- HAZE's sequence
    -- LIGHT round 2: the IRIDESCENT move (original; proposed numbers)
    { id = "opal_lance", num = 0x215, name = "OPAL LANCE", tier = 3, power = 100, acc = 100, pp = 5, cat = "special",
      anim = 161, noMiss = true, desc = "A shifting lance of opal light. Hits one foe and never misses." }, -- TRI ATTACK's sequence
  },
  kindleTurns = 3,
  haloHeart = 0.05,             -- a Shadow foe that hits HALO GUARD: 5 % of its full heart gauge (applied if it is snagged)

  -- 7.6 party boost on the heart drain of party Shadows (additive, capped)
  partyBoost = { light = 0.15, radiant = 0.30, cap = 2.0 },

  -- 7.6 / 7.7 THE LIGHT RITUAL (R3: ONE RADIANT or THREE LIGHT; no Glow spent)
  ritual = {
    radiant = 1, light = 3,
    heartDrop = 0.40,           -- a Shadow POKeMON's heart gauge drops by 40 % of its full gauge at once
    cooldown = 7200,            -- again after 2 hours of play
    places = { "plus:relic_circle", "M3_shrine_1F" }, -- the Relic Circle; the Relic Stone after E4
    relicStoneAfter = { flag = "e4.done" },
    -- R6 (user, 2026-12-18): these sealed hearts open only with SEVERAL RADIANT POKeMON (count in data)
    multiRadiant = { count = 3, quests = { "LQ04", "LQ05", "LQ09", "LQ18" } }, -- GROUDON, KYOGRE, RAYQUAZA, MEWTWO
  },
  -- 7.7 the seal line: walking, battles and the Relic Stone stop at 1 bar left
  sealBars = 1,

  -- 7.8 / R7: Light in link battles between COLOSSEUM+ players is ON by default; a "classic" room rule turns it off.
  -- Against a vanilla Colosseum port or a Gen 3 port the Light layer is OFF for both sides (ColoLight9.battleLight).
  linkDefault = true,

  -- SQ57 "First Light" (LIGHT round 2): a ribbon for the save's FIRST POKeMON to turn LIGHT, the first RADIANT and the
  -- first IRIDESCENT (member.ribbons + 1, the record's `rib` list; + flags sq57.ribbon1..3), and a Glow bonus to the party
  sq57 = { ribbons = { [1] = "FIRST LIGHT RIBBON", [2] = "RADIANT RIBBON", [3] = "IRIDESCENT RIBBON" }, glow = 500 },
}
