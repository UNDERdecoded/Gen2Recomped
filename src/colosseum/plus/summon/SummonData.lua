-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL (SUMMON round 1, COLOSSEUM_PLUS.md 45; user 2026-12-22: "add in the ability to create a summoning
-- signal with expensive items that require books to summon strong pokemon for battling that can't be caught but give rewards
-- and a special egg"). THE TABLES. Pure (no love.*). Every name and line here is original; species, moves and items are the
-- disc's own NUMBERS (references, read from the player's imported disc at run time), never their data.
--
--   SUMMONS  the 8 bosses a SUMMONING TOME can call (species, moves, the FOCUS item of its offering, its phase rules, its egg)
--   TOMES    a tome per boss + the ELDER TOME (rare: the next tier up for any boss); the BLANK TOME is an outpost material
--            (crafted at a WORKBENCH, inscribed at the signal)
--   TIERS    1-3: level, HP bulk, the offering, the rewards, the egg's variant odds
--   SIGNAL   the buildable (OUTPOST data: a recipe at the bench, a piece placed on a road plot - BUILD's route-only rule)

local M = {}
M.VERSION = 1

-- ---- disc item numbers (references) ------------------------------------------------------------------------------------
M.ITEM = {
  NUGGET = 110, STAR_PIECE = 109, STARDUST = 108, BIG_PEARL = 107, PEARL = 106,
  SUN_STONE = 93, MOON_STONE = 94, FIRE_STONE = 95, THUNDER_STONE = 96, WATER_STONE = 97, LEAF_STONE = 98,
  HP_UP = 63, PROTEIN = 64, IRON = 65, CARBOS = 66, CALCIUM = 67, RARE_CANDY = 68, PP_UP = 69, ZINC = 70, PP_MAX = 71,
  QUICK_CLAW = 183, CHOICE_BAND = 186, KINGS_ROCK = 187, FOCUS_BAND = 196, SCOPE_LENS = 198, LEFTOVERS = 200,
}
-- names for the tests / a cache without item names (the app shows the disc's own names)
M.ITEM_LABEL = {
  [110] = "NUGGET", [109] = "STAR PIECE", [108] = "STARDUST", [107] = "BIG PEARL", [106] = "PEARL",
  [93] = "SUN STONE", [94] = "MOON STONE", [95] = "FIRE STONE", [96] = "THUNDERSTONE", [97] = "WATER STONE", [98] = "LEAF STONE",
  [63] = "HP UP", [64] = "PROTEIN", [65] = "IRON", [66] = "CARBOS", [67] = "CALCIUM", [68] = "RARE CANDY", [69] = "PP UP",
  [70] = "ZINC", [71] = "PP MAX", [183] = "QUICK CLAW", [186] = "CHOICE BAND", [187] = "KING'S ROCK", [196] = "FOCUS BAND",
  [198] = "SCOPE LENS", [200] = "LEFTOVERS",
}

-- ---- the bosses -----------------------------------------------------------------------------------------------------------
-- species / egg = the disc's species numbers; moves = the disc's move numbers (the boss's SPECIAL set); focus = the item its
-- offering needs (the tome's "key"); vitamin / held = its T2 / T3 reward; phase = LegendPhase rules (start / hp, weather,
-- stat boosts; lines = text keys in ns "summon"); egg = { species, move = an egg / special move the hatchling knows };
-- types are for the preview line only (names, not data)
M.SUMMONS = {
  { id = "tyranitar", name = "TYRANITAR", species = 248, types = "ROCK / DARK", focus = 94, vitamin = 64, held = 200,
    moves = { 242, 157, 89, 349 }, -- CRUNCH, ROCK SLIDE, EARTHQUAKE, DRAGON DANCE
    phase = { { at = "start", weather = "sand", line = "ph_tyranitar_start" },
              { at = "hp", below = 0.5, boost = { atk = 1, def = 1 }, line = "ph_tyranitar_hp" } },
    egg = { species = 246, move = 349 } }, -- LARVITAR with DRAGON DANCE
  { id = "dragonite", name = "DRAGONITE", species = 149, types = "DRAGON / FLYING", focus = 109, vitamin = 65, held = 186,
    moves = { 200, 245, 349, 7 }, -- OUTRAGE, EXTREMESPEED, DRAGON DANCE, FIRE PUNCH
    phase = { { at = "start", boost = { spe = 1 }, line = "ph_dragonite_start" },
              { at = "hp", below = 0.5, weather = "rain", boost = { atk = 1 }, turns = 3, line = "ph_dragonite_hp" } },
    egg = { species = 147, move = 245 } }, -- DRATINI with EXTREMESPEED
  { id = "gyarados", name = "GYARADOS", species = 130, types = "WATER / FLYING", focus = 97, vitamin = 63, held = 187,
    moves = { 127, 242, 349, 89 }, -- WATERFALL, CRUNCH, DRAGON DANCE, EARTHQUAKE
    phase = { { at = "start", weather = "rain", line = "ph_gyarados_start" },
              { at = "hp", below = 0.4, boost = { atk = 2 }, turns = 2, line = "ph_gyarados_hp" } },
    egg = { species = 129, move = 175, shinyX = 4 } }, -- MAGIKARP with FLAIL, four times the shiny odds (the red one)
  { id = "arcanine", name = "ARCANINE", species = 59, types = "FIRE", focus = 95, vitamin = 66, held = 183,
    moves = { 53, 245, 242, 315 }, -- FLAMETHROWER, EXTREMESPEED, CRUNCH, OVERHEAT
    phase = { { at = "start", weather = "sun", line = "ph_arcanine_start" },
              { at = "hp", below = 0.5, boost = { spa = 1, spe = 1 }, line = "ph_arcanine_hp" } },
    egg = { species = 58, move = 257 } }, -- GROWLITHE with HEAT WAVE
  { id = "steelix", name = "STEELIX", species = 208, types = "STEEL / GROUND", focus = 107, vitamin = 65, held = 200,
    moves = { 231, 89, 157, 242 }, -- IRON TAIL, EARTHQUAKE, ROCK SLIDE, CRUNCH
    phase = { { at = "start", boost = { def = 1 }, line = "ph_steelix_start" },
              { at = "hp", below = 0.5, weather = "sand", boost = { atk = 1 }, line = "ph_steelix_hp" } },
    egg = { species = 95, move = 157 } }, -- ONIX with ROCK SLIDE
  { id = "aerodactyl", name = "AERODACTYL", species = 142, types = "ROCK / FLYING", focus = 96, vitamin = 66, held = 198,
    moves = { 157, 17, 89, 246 }, -- ROCK SLIDE, WING ATTACK, EARTHQUAKE, ANCIENTPOWER
    phase = { { at = "start", boost = { spe = 1 }, line = "ph_aerodactyl_start" },
              { at = "hp", below = 0.5, boost = { spe = 1, atk = 1 }, turns = 3, line = "ph_aerodactyl_hp" } },
    egg = { species = 142, move = 211 } }, -- AERODACTYL with STEEL WING
  { id = "snorlax", name = "SNORLAX", species = 143, types = "NORMAL", focus = 98, vitamin = 63, held = 200,
    moves = { 34, 156, 89, 174 }, -- BODY SLAM, REST, EARTHQUAKE, CURSE
    phase = { { at = "start", boost = { def = 1, spd = 1 }, line = "ph_snorlax_start" },
              { at = "hp", below = 0.35, boost = { atk = 2 }, turns = 3, line = "ph_snorlax_hp" } },
    egg = { species = 143, move = 174 } }, -- SNORLAX with CURSE
  { id = "heracross", name = "HERACROSS", species = 214, types = "BUG / FIGHTING", focus = 93, vitamin = 64, held = 196,
    moves = { 224, 280, 157, 89 }, -- MEGAHORN, BRICK BREAK, ROCK SLIDE, EARTHQUAKE
    phase = { { at = "start", weather = "sun", line = "ph_heracross_start" },
              { at = "hp", below = 0.5, boost = { atk = 2 }, turns = 2, line = "ph_heracross_hp" } },
    egg = { species = 214, move = 224 } }, -- HERACROSS with MEGAHORN (a hatchling that knows it)
}
M.SUMMON = {}
for i, s in ipairs(M.SUMMONS) do s.ix = i; M.SUMMON[s.id] = s end

-- ---- the tomes ----------------------------------------------------------------------------------------------------------
-- a tome TEACHES one summon and is KEPT (the offering is what a summon consumes); the ELDER TOME is used up: it lifts one
-- summon a tier past what Wes has unlocked (once); BP = the BATTLE HALL's counter price (the vendor)
M.TOMES = {}
for _, s in ipairs(M.SUMMONS) do
  M.TOMES[#M.TOMES + 1] = { id = s.id, name = "TOME OF " .. s.name, summon = s.id, bp = 24 }
end
M.TOMES[#M.TOMES + 1] = { id = "elder", name = "ELDER TOME", rare = true, bp = 64 }
M.TOME = {}
for i, t in ipairs(M.TOMES) do t.ix = i; M.TOME[t.id] = t end
M.BLANK = "tome_blank" -- the outpost material (OutpostData.MATS): crafted at a WORKBENCH

-- ---- tiers ---------------------------------------------------------------------------------------------------------------
-- lv = the boss's level; hpx = its HP bulk (max HP x); ivMax = how many of the egg's IVs are set to 31; shiny = the egg's shiny
-- odds (1 in n; the game's own default is 1 in 8192); items = the offering's disc items (+ the boss's FOCUS x focus);
-- mats = the offering's outpost materials (smelted metal, glass, fired brick); bp = BATTLE POINTS won
M.TIERS = {
  { n = 1, name = "TIER I", lv = 45, hpx = 1.8, ivMax = 3, shiny = 256, bp = 6, focus = 1,
    items = { [110] = 1, [108] = 2 }, mats = { metal = 2 },
    reward = { items = { [68] = 1, [69] = 1, [110] = 1 }, mats = { metal = 3, coal = 4 }, vitamin = 0, held = false, tome = 0, elder = 0 } },
  { n = 2, name = "TIER II", lv = 60, hpx = 2.4, ivMax = 4, shiny = 128, bp = 12, focus = 2,
    items = { [110] = 2, [109] = 1 }, mats = { metal = 4, glass = 2 },
    reward = { items = { [68] = 2, [69] = 1, [109] = 1 }, mats = { metal = 6, glass = 3, brick = 4 }, vitamin = 2, held = false, tome = 0.25, elder = 0 } },
  { n = 3, name = "TIER III", lv = 75, hpx = 3.0, ivMax = 5, shiny = 64, bp = 24, focus = 3,
    items = { [110] = 3, [109] = 2, [107] = 1 }, mats = { metal = 6, glass = 4, brick = 4 },
    reward = { items = { [68] = 3, [71] = 1 }, mats = { metal = 10, glass = 6, brick = 8 }, vitamin = 3, held = true, tome = 0.35, elder = 0.5 } },
}
M.MAX_TIER = #M.TIERS

-- ---- the rules -------------------------------------------------------------------------------------------------------------
M.RULES = {
  cooldown_real = 20 * 60,   -- s of REAL time (os.time) a signal rests after a summon (won or lost)
  lossCooldownK = 0.5,       -- a lost summon: the signal rests half as long
  lossRefundK = 0.5,         -- a lost summon: this share of the offering's ITEMS comes back (floor); materials are spent
  logMax = 40,               -- summoning log entries kept
  stage = nil,               -- summon2: no fixed stage - the summon fights on the stage the place's own wild battles use (SummonField.stageAt), else the room's own "<room>_bf" (PlusBattle.defaultStage)
  dropWild = 0.02,           -- a won road wild battle: a random tome (TIER I species) drops at this chance
  dropOre = 0.01,            -- an ORE ROCK hit: a BLANK TOME at this chance (an old book in the seam)
  inscribe = { items = { [110] = 1 }, focus = 1 }, -- a BLANK TOME + this + the boss's focus x1 = that boss's tome
  -- co-op (later rounds; doc 45.8): the boss's HP bulk grows per extra trainer
  coopHpK = 0.6, coopMax = 4,
}

-- ---- the buildable (OUTPOST: registered into OutpostData at run time by SummonField.registerOutpost) ---------------------
M.SIGNAL_BUILD = { id = "signal", name = "SUMMONING SIGNAL", piece = "summon1.signal", w = 26, d = 26, h = 40, grid = 8,
  layer = "object", solid = true, act = "summon", unique = true }
M.SIGNAL_RECIPE = { id = "signal", at = "bench", need = { metal = 6, stone = 10, glass = 2, brick = 4 }, out = { "b:signal", 1 } }
M.BLANK_MAT = { id = "tome_blank", name = "BLANK TOME", tier = 2, desc = "Bound plank boards, glass-pressed pages. Inscribe it at a SUMMONING SIGNAL." }
M.BLANK_RECIPE = { id = "tome_blank", at = "bench", need = { plank = 2, rope = 2, glass = 1, metal = 1 }, out = { "tome_blank", 1 } }

-- ---- summon2: THE ROADSIDE ALTARS (for players without an outpost) ---------------------------------------------------------
-- an old summoning circle by the road: the same script as a placed SIGNAL (its own rest / cooldown key "altar:<id>").
-- Road units: z along the road, off = from the road's centre line (|off| 150-200: the roadside walk, clear of every outpost
-- plot (>= 212 u off), the gathering grounds (>= 280 u off), the stops / camps and the jump sites - checked at run time
-- (SummonField.altarCheck) and in the test). f = the front (the lectern) toward the road.
M.ALTARS = {
  { id = "r1", room = "plus:road_r1", z = 3800, off = -180, title = "SABLE ROADSIDE ALTAR" },
  { id = "r2", room = "plus:road_r2", z = 11500, off = 180, title = "WASH ROADSIDE ALTAR" },
  { id = "r3", room = "plus:road_r3", z = 6300, off = 180, title = "DUST ROADSIDE ALTAR" }, -- (summon2 run g: moved off CIPHER CHECKPOINT #1 at z 4,900)
}
M.ALTAR_PIECE = "summon1.altar"
M.ALTAR_SCALE = 1.3 -- (it reads as a ruin from the road at this size: the stones ~31 u, Wes ~17.5)
M.ALTAR_LIFT = 0.8 -- (the floor's rim over the land's small waves)
M.ALTAR_BUILD = { id = "altar", name = "ROADSIDE ALTAR", piece = M.ALTAR_PIECE, w = 30, d = 30, h = 26, act = "summon", altar = true }
-- where things stand on each piece (piece-local road units: x right, z back; h up): the crystal, the dais centre (the boss),
-- the solid parts (circles) of the altar
-- (the models' FRONT - the lectern - is piece-local +z: Blender's -Y front lands on +z through the export and the road decor;
-- measured in the app, summon2 run d: the spire / stones are at local -z)
M.SPOTS = {
  signal = { crystal = { 0, -10.2, 31 }, centre = { 0, 0, 4.5 }, front = { 0, 20, 0 } },
  altar = { crystal = { 0, -8.8, 21.5 }, centre = { 0, 0, 2.9 }, front = { 0, 20, 0 }, solid = { { -8, -8.6, 3.2 }, { 8, -8.6, 3.2 }, { 0, 10, 2.6 } } },
}
-- ---- pure helpers ----------------------------------------------------------------------------------------------------------
function M.itemLabel(id) return M.ITEM_LABEL[id] or ("ITEM " .. tostring(id)) end

-- the offering of summon `s` at tier `t`: items { [id] = n } (the focus added), mats { [mat] = n }
function M.offering(s, t)
  local T = M.TIERS[t]
  if not (s and T) then return nil end
  local items, mats = {}, {}
  for id, n in pairs(T.items) do items[id] = n end
  items[s.focus] = (items[s.focus] or 0) + T.focus
  for m, n in pairs(T.mats) do mats[m] = n end
  return { items = items, mats = mats }
end

-- the inscription cost of a boss's tome (a BLANK TOME, the NUGGET, its focus)
function M.inscription(s)
  local items = {}
  for id, n in pairs(M.RULES.inscribe.items) do items[id] = n end
  items[s.focus] = (items[s.focus] or 0) + M.RULES.inscribe.focus
  return { items = items, mats = { [M.BLANK] = 1 } }
end

-- sorted list of { id, n } from a { [id] = n } (stable lines and tests)
function M.sorted(t)
  local out = {}
  for k, v in pairs(t or {}) do out[#out + 1] = { k, v } end
  table.sort(out, function(a, b) return tostring(a[1]) < tostring(b[1]) end)
  return out
end

return M
