-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS (BUILD round 1, COLOSSEUM_PLUS.md 43): the tables. Pure (no love.*): materials, gathering nodes and
-- where they grow on the roads, recipes, buildables, machines and the POKeMON WORK rules. Every name here is original.
-- Units: road units (Wes ~17.5 u tall). Times: seconds of play (the store's clock) unless named *_real (os.time).

local M = {}

-- ---- MATERIALS (the CRAFTING BAG) -------------------------------------------------------------------------------------
-- tier 0 = gathered by hand, 1 = needs a tool / a machine, 2 = made in a machine
M.MATS = {
  { id = "wood",    name = "TIMBER",      tier = 0, desc = "Split wood from a marked tree." },
  { id = "fibre",   name = "SCRUB FIBRE", tier = 0, desc = "Tough strands from desert scrub." },
  { id = "stone",   name = "STONE",       tier = 0, desc = "Rough stone from a boulder pile." },
  { id = "ore",     name = "IRON ORE",    tier = 1, desc = "Rust-red ore. A furnace smelts it." },
  { id = "clay",    name = "CLAY",        tier = 0, desc = "Wet clay from a wash bank." },
  { id = "sand",    name = "FINE SAND",   tier = 0, desc = "Sifted sand. A furnace makes glass." },
  { id = "berry",   name = "WILD BERRY",  tier = 0, desc = "A scrub berry. POKeMON love them." },
  { id = "coal",    name = "CHARCOAL",    tier = 2, desc = "Furnace fuel made from timber." },
  { id = "metal",   name = "IRON BAR",    tier = 2, desc = "Smelted iron. Hinges, tools, machines." },
  { id = "glass",   name = "GLASS PANE",  tier = 2, desc = "Clear glass for windows and lamps." },
  { id = "brick",   name = "ADOBE BRICK", tier = 2, desc = "Fired clay brick." },
  { id = "gravel",  name = "GRAVEL",      tier = 2, desc = "Crushed stone for floors and paths." },
  { id = "plank",   name = "PLANK",       tier = 2, desc = "Sawn boards." },
  { id = "rope",    name = "ROPE",        tier = 1, desc = "Twisted scrub fibre." },
  -- round 2 (tool tiers, doc 43.11): made / mined later
  { id = "steel",   name = "STEEL BAR",   tier = 3, desc = "Iron refined with charcoal. Strong tool heads." },
  { id = "sunstone", name = "SUNSTONE",   tier = 3, desc = "A pale cyan crystal from deep canyon veins." },
  { id = "verdite", name = "VERDITE",     tier = 3, desc = "A green crystal from deep canyon veins." },
  { id = "starshard", name = "STARSHARD", tier = 4, desc = "Meteor metal from the scars past the Star Trail." },
}
M.MAT = {}
for i, m in ipairs(M.MATS) do m.ix = i; M.MAT[m.id] = m end
M.BAG_MAX = 999

-- ---- GATHERING NODES -----------------------------------------------------------------------------------------------------
-- kind -> what it looks like (library pieces by reference, `spent` = the look while it regrows), what it gives per hit,
-- hits before it is spent, regrow time (s of play), the HM / POKeMON type that helps, Wes's action clip
M.NODES = {
  tree = { title = "MARKED TREE", piece = "outbuild1.timber_tree", spent = "outbuild1.tree_stump", gives = { wood = { 2, 3 } }, bonus = { fibre = 0.25 },
    hits = 3, regrow = 300, help = { types = { "FIGHTING", "GRASS", "BUG", "STEEL" }, move = "cut" }, verb = "CHOP", sound = "chop", r = 9 },
  ore = { title = "ORE ROCK", piece = "outbuild1.ore_rock", spent = "desert.rock_shards", gives = { ore = { 1, 2 } }, bonus = { stone = 0.5 },
    hits = 3, regrow = 420, help = { types = { "ROCK", "GROUND", "FIGHTING", "STEEL" }, hm = "rock_smash" }, verb = "MINE", sound = "rock", r = 12, needsTool = "pick" },
  boulders = { title = "BOULDER PILE", piece = "desert.rock_trio", spent = "desert.rock_shards", gives = { stone = { 2, 3 } },
    hits = 4, regrow = 360, help = { types = { "ROCK", "GROUND", "FIGHTING" }, hm = "strength" }, verb = "BREAK", sound = "rock", r = 14, scale = 0.6 },
  scrub = { title = "DRY SCRUB", piece = "offroad1.scrub_patch", spent = nil, gives = { fibre = { 2, 3 } }, bonus = { berry = 0.35 },
    hits = 2, regrow = 200, help = { types = { "GRASS", "BUG", "NORMAL" } }, verb = "PULL", sound = "leaf", r = 8, solid = false },
  clay = { title = "CLAY BANK", piece = "outbuild1.clay_bank", spent = nil, gives = { clay = { 2, 3 } },
    hits = 3, regrow = 300, help = { types = { "GROUND", "WATER" } }, verb = "DIG", sound = "dig", r = 12, solid = false },
  sand = { title = "SAND SIFT", piece = "outbuild1.sand_sift", spent = nil, gives = { sand = { 2, 4 } },
    hits = 3, regrow = 240, help = { types = { "GROUND", "FLYING" } }, verb = "SIFT", sound = "dig", r = 9, solid = false },
}

-- where the nodes grow: per road room, GATHERING GROUNDS (road units: z along the road, side -1 / 1 = left / right of
-- the ribbon, off = u from the road's centre line) - a ground is a cluster of nodes in a ring round (off, z). Spots that
-- fall on water, a stop, a door / person / find / keep circle or steep ground are dropped at run time (OutpostField).
M.GROUNDS = {
  ["plus:road_r1"] = {
    { id = "r1a", z = 2900, side = 1, off = 430, kinds = { "tree", "tree", "boulders", "ore", "scrub", "scrub", "sand", "tree" } },
    { id = "r1b", z = 11200, side = -1, off = 480, kinds = { "tree", "boulders", "ore", "ore", "scrub", "clay", "tree" } },
  },
  ["plus:road_r2"] = {
    { id = "r2a", z = 3200, side = -1, off = 450, kinds = { "tree", "tree", "scrub", "clay", "clay", "boulders", "sand" } },
    { id = "r2b", z = 13000, side = 1, off = 470, kinds = { "ore", "ore", "boulders", "scrub", "tree", "sand" } },
  },
  ["plus:road_r3"] = {
    { id = "r3a", z = 3300, side = 1, off = 460, kinds = { "ore", "ore", "boulders", "boulders", "scrub", "tree" } },
    { id = "r3b", z = 9600, side = -1, off = 520, kinds = { "ore", "boulders", "sand", "scrub", "tree", "ore" } },
  },
}
M.GROUND_R = 150 -- the cluster's ring radius (u)

-- ---- TOOLS --------------------------------------------------------------------------------------------------------------
-- a tool is crafted once and kept (the bag's TOOLS row); tier 2 doubles the yield of its nodes
M.TOOLS = {
  { id = "axe", name = "STONE AXE", for_ = { "tree" }, tier = 1 },
  { id = "pick", name = "STONE PICK", for_ = { "ore", "boulders" }, tier = 1 },
  { id = "axe2", name = "IRON AXE", for_ = { "tree" }, tier = 2 },
  { id = "pick2", name = "IRON PICK", for_ = { "ore", "boulders" }, tier = 2 },
}
M.TOOL = {}
for _, t in ipairs(M.TOOLS) do M.TOOL[t.id] = t end

-- ---- TOOL TIERS (users 2026-12-22; the table laid in round 1, the tools / swings / models in round 2, doc 43.11) -----------
-- kinds: AXE (trees), PICKAXE (stone, ore, gem veins), SHOVEL (clay, sand), SICKLE (scrub, berries). Each tier: swings = the
-- hits a node takes from it (fewer = quicker), cycle = s per swing, bonus = extra units per hit, rare = the chance of a rare
-- drop per hit, dur = swings before it needs a REPAIR at the bench (half its head material), lvl = the builder level that
-- unlocks its recipe, mines = the vein tiers it can break, head = its look (an original model per tier). Thrown POKeMON have
-- no tier: 1 unit per 2.2 s (about a STONE tool's pace) with their type bonus.
M.TOOL_KINDS = { axe = { "tree" }, pickaxe = { "boulders", "ore", "vein_gem", "vein_star" }, shovel = { "clay", "sand" }, sickle = { "scrub" } }
M.TOOL_TIERS = {
  { id = "stone", name = "STONE", swings = 1.0, cycle = 0.75, bonus = 0, rare = 0.00, dur = 60, lvl = 1, mines = 1, head = "#8a8378",
    need = { stone = 3, wood = 2, rope = 1 } },
  { id = "iron", name = "IRON", swings = 0.8, cycle = 0.65, bonus = 1, rare = 0.02, dur = 150, lvl = 6, mines = 2, head = "#4a4e54",
    need = { metal = 3, wood = 2 } },
  { id = "steel", name = "STEEL", swings = 0.65, cycle = 0.55, bonus = 1, rare = 0.04, dur = 300, lvl = 12, mines = 2, head = "#b8c4cc",
    need = { steel = 3, plank = 2 } },
  { id = "sunstone", name = "SUNSTONE", swings = 0.5, cycle = 0.48, bonus = 2, rare = 0.07, dur = 500, lvl = 20, mines = 3, head = "#bfe8f0",
    need = { steel = 2, sunstone = 3 } },   -- (the pale cyan crystal tier: SUNSTONE, original)
  { id = "verdite", name = "VERDITE", swings = 0.4, cycle = 0.42, bonus = 2, rare = 0.10, dur = 800, lvl = 28, mines = 3, head = "#3fb070",
    need = { steel = 2, verdite = 3 } },    -- (the green crystal tier: VERDITE, original)
  { id = "starmetal", name = "STARMETAL", swings = 0.3, cycle = 0.36, bonus = 3, rare = 0.15, dur = 1400, lvl = 36, mines = 4, head = "#c9a2e8",
    need = { steel = 2, starshard = 4, verdite = 1 } }, -- (endgame: STARSHARD from the meteor veins past the STAR TRAIL)
}
M.TOOL_TIER = {}
for i, t in ipairs(M.TOOL_TIERS) do t.ix = i; M.TOOL_TIER[t.id] = t end
-- the rare veins (round 2): `tier` = the lowest tool tier (mines) that breaks them, where they lie
M.VEINS = {
  vein_gem = { gives = { "sunstone", "verdite" }, tier = 2, where = "canyon walls and wash beds off R3 / R4, 1-2 per road, regrow 1,800 s" },
  vein_star = { gives = { "starshard" }, tier = 3, where = "meteor scars off R13 THE STAR TRAIL, 1 per road, regrow 3,600 s" },
}
M.THROWN_RATE = 2.2 -- s per unit for a thrown POKeMON of a matching type (no tier)

-- ---- RECIPES --------------------------------------------------------------------------------------------------------------
-- at = where it is made: "hand" (anywhere on a road), "bench" (within reach of a placed WORKBENCH), or a machine id
-- (made there over time - the machines' own queues, OutpostWork); out = { id, n } (a material, a tool or a buildable kit)
M.RECIPES = {
  -- by hand
  { id = "rope", at = "hand", need = { fibre = 3 }, out = { "rope", 1 } },
  { id = "workbench", at = "hand", need = { wood = 6, stone = 2 }, out = { "b:workbench", 1 } },
  { id = "claim", at = "hand", need = { wood = 3, fibre = 2 }, out = { "b:claim", 1 } },
  -- at the bench: tools
  { id = "axe", at = "bench", need = { wood = 3, stone = 3, rope = 1 }, out = { "t:axe", 1 } },
  { id = "pick", at = "bench", need = { wood = 3, stone = 4, rope = 1 }, out = { "t:pick", 1 } },
  { id = "axe2", at = "bench", need = { wood = 2, metal = 3 }, out = { "t:axe2", 1 } },
  { id = "pick2", at = "bench", need = { wood = 2, metal = 4 }, out = { "t:pick2", 1 } },
  { id = "plank", at = "bench", need = { wood = 2 }, out = { "plank", 2 } },
  -- at the bench: buildables (kits go to the bag's BUILD row, placed from the BUILD tab)
  { id = "foundation", at = "bench", need = { stone = 4, wood = 2 }, out = { "b:foundation", 1 } },
  { id = "floor_plank", at = "bench", need = { plank = 4 }, out = { "b:floor_plank", 1 } },
  { id = "wall_timber", at = "bench", need = { plank = 3, wood = 1 }, out = { "b:wall_timber", 1 } },
  { id = "wall_adobe", at = "bench", need = { brick = 4 }, out = { "b:wall_adobe", 1 } },
  { id = "wall_window", at = "bench", need = { plank = 3, glass = 1 }, out = { "b:wall_window", 1 } },
  { id = "wall_door", at = "bench", need = { plank = 4, metal = 1 }, out = { "b:wall_door", 1 } },
  { id = "roof_tin", at = "bench", need = { plank = 2, metal = 2 }, out = { "b:roof_tin", 1 } },
  { id = "fence", at = "bench", need = { wood = 2, rope = 1 }, out = { "b:fence", 1 } },
  { id = "lamp", at = "bench", need = { metal = 1, glass = 1, wood = 1 }, out = { "b:lamp", 1 } },
  { id = "chest", at = "bench", need = { plank = 4, metal = 1 }, out = { "b:chest", 1 } },
  { id = "cot", at = "bench", need = { plank = 3, fibre = 4 }, out = { "b:cot", 1 } },
  { id = "nest", at = "bench", need = { fibre = 6, wood = 1 }, out = { "b:nest", 1 } },
  { id = "sign", at = "bench", need = { plank = 2 }, out = { "b:sign", 1 } },
  { id = "berry_plot", at = "bench", need = { wood = 2, clay = 2, berry = 2 }, out = { "b:berry_plot", 1 } },
  { id = "pc", at = "bench", need = { metal = 4, glass = 2 }, out = { "b:pc", 1 } },
  { id = "crates", at = "bench", need = { plank = 3 }, out = { "b:crates", 1 } },
  { id = "barrel", at = "bench", need = { plank = 2, metal = 1 }, out = { "b:barrel", 1 } },
  { id = "furnace", at = "bench", need = { stone = 10, clay = 4 }, out = { "b:furnace", 1 } },
  { id = "sawmill", at = "bench", need = { wood = 6, metal = 2 }, out = { "b:sawmill", 1 } },
  { id = "crusher", at = "bench", need = { wood = 8, metal = 4, stone = 4 }, out = { "b:crusher", 1 } },
  { id = "dynamo", at = "bench", need = { metal = 3, stone = 2, rope = 1 }, out = { "b:dynamo", 1 } },
  { id = "radio", at = "bench", need = { metal = 1, plank = 1 }, out = { "b:radio", 1 } },
  { id = "cooler", at = "bench", need = { metal = 3, plank = 1 }, out = { "b:cooler", 1 } },
  { id = "kiln_brick", at = "bench", need = { stone = 6, clay = 6 }, out = { "b:kiln", 1 } },
  -- in the machines (over time, worked by a POKeMON or by hand at a slower rate)
  { id = "smelt_iron", at = "furnace", need = { ore = 2 }, fuel = 1, out = { "metal", 1 }, secs = 40 },
  { id = "smelt_glass", at = "furnace", need = { sand = 3 }, fuel = 1, out = { "glass", 1 }, secs = 30 },
  { id = "char", at = "furnace", need = { wood = 3 }, fuel = 0, out = { "coal", 2 }, secs = 25 },
  { id = "fire_brick", at = "kiln", need = { clay = 2 }, fuel = 1, out = { "brick", 2 }, secs = 30 },
  { id = "saw", at = "sawmill", need = { wood = 1 }, out = { "plank", 2 }, secs = 12 },
  { id = "crush", at = "crusher", need = { stone = 2 }, out = { "gravel", 3 }, secs = 20 },
  { id = "crush_sand", at = "crusher", need = { gravel = 2 }, out = { "sand", 2 }, secs = 16 },
}
M.RECIPE = {}
for i, r in ipairs(M.RECIPES) do r.ix = i; M.RECIPE[r.id] = r end
-- what burns in a furnace / kiln (one unit = one fuel)
M.FUEL = { coal = 2, wood = 1 } -- (charcoal lasts two smelts)

-- ---- BUILDABLES ---------------------------------------------------------------------------------------------------------
-- piece = the library piece (catalog theme "outbuild1" = this round's originals, tools/colosseum_plus/assets/
-- make_library_models_ob1.py; others reused by reference), w / d = the footprint (u, before turning), grid = snap step,
-- h = height; layer: "floor" (walkable, stacks under others), "wall" (sits on a cell edge), "object"; solid = collides;
-- machine = a working machine (OutpostWork.MACHINES); act = what A does at it
M.BUILDS = {
  { id = "claim", name = "CLAIM MARKER", piece = "outbuild1.claim_post", w = 10, d = 10, h = 30, grid = 8, layer = "object", solid = true, act = "claim", unique = true },
  { id = "workbench", name = "WORKBENCH", piece = "outbuild1.workbench", w = 30, d = 14, h = 16, grid = 8, layer = "object", solid = true, act = "bench" },
  { id = "foundation", name = "STONE FOUNDATION", piece = "outbuild1.foundation", w = 32, d = 32, h = 4, grid = 32, layer = "floor", solid = false, walkH = 1.5 }, -- cpopux1: walkH = the slab's real top (lib_foundation_ob1: 1.54 u above its origin; the 4 u box floated Wes)
  { id = "floor_plank", name = "PLANK FLOOR", piece = "outbuild1.floor_plank", w = 32, d = 32, h = 2, grid = 32, layer = "floor", solid = false },
  { id = "wall_timber", name = "TIMBER WALL", piece = "outbuild1.wall_timber", w = 32, d = 4, h = 26, grid = 32, layer = "wall", solid = true },
  { id = "wall_adobe", name = "ADOBE WALL", piece = "outbuild1.wall_adobe", w = 32, d = 5, h = 26, grid = 32, layer = "wall", solid = true },
  { id = "wall_window", name = "WINDOW WALL", piece = "outbuild1.wall_window", w = 32, d = 4, h = 26, grid = 32, layer = "wall", solid = true },
  { id = "wall_door", name = "DOOR WALL", piece = "outbuild1.wall_door", w = 32, d = 4, h = 26, grid = 32, layer = "wall", solid = false, act = "door" },
  { id = "roof_tin", name = "TIN ROOF", piece = "outbuild1.roof_tin", w = 32, d = 32, h = 6, grid = 32, layer = "roof", solid = false, y = 26 },
  { id = "fence", name = "RANCH FENCE", piece = "outbuild1.fence", w = 32, d = 4, h = 10, grid = 32, layer = "wall", solid = true },
  { id = "lamp", name = "LANTERN POST", piece = "outbuild1.lamp_post", w = 6, d = 6, h = 26, grid = 8, layer = "object", solid = true, light = true },
  { id = "chest", name = "STORAGE CHEST", piece = "outbuild1.chest", w = 14, d = 9, h = 9, grid = 8, layer = "object", solid = true, act = "chest" },
  { id = "cot", name = "CAMP COT", piece = "outbuild1.cot", w = 12, d = 24, h = 7, grid = 8, layer = "object", solid = true, act = "rest" },
  { id = "nest", name = "POKeMON BED", piece = "outbuild1.nest", w = 16, d = 16, h = 5, grid = 8, layer = "object", solid = false, act = "nest" },
  { id = "sign", name = "SIGNBOARD", piece = "outbuild1.signboard", w = 12, d = 4, h = 16, grid = 8, layer = "object", solid = true, act = "sign" },
  { id = "berry_plot", name = "BERRY PLOT", piece = "outbuild1.berry_plot", w = 24, d = 16, h = 6, grid = 8, layer = "object", solid = false, machine = "plot", act = "machine" },
  { id = "pc", name = "OUTPOST PC", piece = "outbuild1.pc_terminal", w = 12, d = 10, h = 18, grid = 8, layer = "object", solid = true, act = "pc" },
  { id = "crates", name = "CRATE STACK", piece = "pyrite.crates_low", w = 20, d = 16, h = 14, grid = 8, layer = "object", solid = true, scale = 0.8 },
  { id = "barrel", name = "WATER BARREL", piece = "pyrite.barrel", w = 10, d = 10, h = 12, grid = 8, layer = "object", solid = true },
  { id = "furnace", name = "STONE FURNACE", piece = "outbuild1.furnace", w = 24, d = 20, h = 34, grid = 8, layer = "object", solid = true, machine = "furnace", act = "machine" },
  { id = "kiln", name = "BRICK KILN", piece = "outbuild1.kiln", w = 22, d = 22, h = 24, grid = 8, layer = "object", solid = true, machine = "kiln", act = "machine" },
  { id = "sawmill", name = "SAWMILL", piece = "outbuild1.sawmill", w = 34, d = 16, h = 16, grid = 8, layer = "object", solid = true, machine = "sawmill", act = "machine" },
  { id = "crusher", name = "WATERWHEEL CRUSHER", piece = "outbuild1.crusher", w = 40, d = 24, h = 32, grid = 8, layer = "object", solid = true, machine = "crusher", act = "machine" },
  -- POWER (user addition 2026-12-22): a SPARK DYNAMO an Electric POKeMON runs; powered pieces draw from it (doc 43.6)
  { id = "dynamo", name = "SPARK DYNAMO", piece = "outbuild1.dynamo", w = 22, d = 18, h = 22, grid = 8, layer = "object", solid = true, machine = "dynamo", act = "machine" },
  { id = "radio", name = "CAMP RADIO", piece = "outbuild1.radio", w = 10, d = 8, h = 10, grid = 8, layer = "object", solid = true, act = "radio" },
  { id = "cooler", name = "BERRY COOLER", piece = "outbuild1.cooler", w = 14, d = 12, h = 20, grid = 8, layer = "object", solid = true, act = "cooler" },
}
M.BUILD = {}
for i, b in ipairs(M.BUILDS) do b.ix = i; M.BUILD[b.id] = b end

-- ---- MACHINES and POKeMON WORK ------------------------------------------------------------------------------------------
-- a machine runs one recipe at a time from its queue while it has power: `power` = the POKeMON type(s) that run it (a
-- worker of that type keeps it going: the Fire type keeps the furnace lit, a Water type turns the crusher's wheel); with
-- no worker it runs only while Wes works it by hand (A, held), at HAND_RATE. `pose` = what the worker does (the clip role
-- and the effect drawn: fire puffs at the firebox, splashes at the wheel, sparks, leaves)
M.MACHINES = {
  furnace = { title = "STONE FURNACE", power = { "FIRE" }, alt = { "DRAGON" }, recipes = { "smelt_iron", "smelt_glass", "char" }, fuel = true, fx = "fire", spot = { -17, -15 } },
  kiln = { title = "BRICK KILN", power = { "FIRE" }, alt = { "GROUND" }, recipes = { "fire_brick" }, fuel = true, fx = "fire", spot = { -15, -14 } },
  sawmill = { title = "SAWMILL", power = { "FIGHTING", "STEEL" }, alt = { "BUG", "NORMAL" }, recipes = { "saw" }, fx = "dust", spot = { 0, -16 } },
  crusher = { title = "WATERWHEEL CRUSHER", power = { "WATER" }, alt = { "ICE" }, recipes = { "crush", "crush_sand" }, fx = "water", spot = { -26, -6 } },
  plot = { title = "BERRY PLOT", power = { "GRASS" }, alt = { "BUG", "WATER" }, recipes = {}, grows = "berry", growSecs = 90, fx = "leaf", spot = { 0, -14 } },
  dynamo = { title = "SPARK DYNAMO", power = { "ELECTRIC" }, alt = {}, recipes = {}, generator = true, fx = "spark", spot = { -18, -4 } },
}
-- ---- POWER (user addition 2026-12-22; doc 43.6) ---------------------------------------------------------------------------
-- a SPARK DYNAMO with an ELECTRIC worker SUPPLIES power: SUPPLY_BASE x its work rate (level / happiness / tiredness, the
-- same M.rate as every machine) - no worker, no power. Every POWERED piece within RANGE u of a running dynamo DRAWS its
-- `use`; when the base's demand passes its supply, pieces switch on in PRIORITY order (lower first) until the supply is
-- spent - the rest show OFF (dark lamp, blank screen) and do not work (the PC will not open, the radio is silent, the cooler
-- does not keep berries, the crusher's electric drive stops).
M.POWER = {
  SUPPLY_BASE = 10, RANGE = 140,
  use = { lamp = 2, pc = 3, radio = 1, cooler = 3, sign = 1 },
  priority = { pc = 1, cooler = 2, lamp = 3, sign = 4, radio = 5 },
}
-- the work-rate rules: a worker's rate multiplies the recipe's base speed
M.WORK = {
  main = 1.0,       -- a worker of the machine's own type
  alt = 0.6,        -- a type that can help (`alt`)
  hand = 0.35,      -- Wes alone, A held at the machine
  levelK = 0.012,   -- + per level above 10 (Lv 50 = +0.48)
  happyK = 0.25,    -- + up to this at full happiness (255)
  maxRate = 2.0,
  awayCap_real = 8 * 3600, -- s of REAL time a base works while the game is closed (offline catch-up cap)
  tire = 600,       -- s of work before a worker naps (its rate halves until it rests at a POKeMON BED: then full again)
}
-- the type -> gathering help: a party POKeMON of these types gathers +1 per hit and the HM move skips a hit
M.HELP_BONUS = 1

-- ---- BUILDER LEVEL (user 2026-12-22; the data model laid in round 1, the gate / unlock menu / missions in round 2) -----------
-- XP for gathering, crafting, placing, wild wins, catches (a per-species counter: the n-th catch of a species gives
-- CATCH_BASE * (1 + CATCH_STEP * min(n - 1, CATCH_CAP)) - more for repeats, flat after CATCH_CAP repeats), snags, missions.
-- LEVEL n needs XP_K * n ^ XP_P in total (level 1 = 0; 40 levels to start). A recipe's `lvl` = the level that unlocks it
-- (default 1); GATE = false this round (every recipe open, the core loop as filmed), round 2 turns it on with the UNLOCK menu.
M.XP = { gather = 2, craft = 4, place = 3, wildWin = 12, catch = 20, snag = 60, mission = 50,
  CATCH_BASE = 20, CATCH_STEP = 0.25, CATCH_CAP = 8, XP_K = 40, XP_P = 1.6, MAX_LEVEL = 40, GATE = false }
M.RECIPE_LVL = { rope = 1, workbench = 1, claim = 1, axe = 1, pick = 1, plank = 1, foundation = 2, floor_plank = 2, wall_timber = 2, fence = 2,
  sign = 2, chest = 3, cot = 3, nest = 3, crates = 3, barrel = 3, furnace = 4, wall_window = 5, wall_door = 5, roof_tin = 5, lamp = 6,
  berry_plot = 6, kiln_brick = 7, sawmill = 8, axe2 = 9, pick2 = 9, wall_adobe = 9, dynamo = 10, pc = 11, radio = 11, cooler = 12, crusher = 14 }

-- ---- MATERIALS (the piece model's material slot, doc 43.10; the editor round 3 gives them textures / weathering / PBR) ------
-- a piece may name `mat` (one of these) and `col` ("#rrggbb"); round 1 draws them as a TINT on the piece's own model
-- (kind = the GFX material class the renderer will map: rough / metal / glass)
M.MATERIALS = {
  { id = "wood", name = "WOOD", tint = "#ffffff", kind = "rough", rough = 0.85, metal = 0 },
  { id = "stone", name = "STONE", tint = "#d8d2c8", kind = "rough", rough = 0.9, metal = 0 },
  { id = "brick", name = "BRICK", tint = "#e0a088", kind = "rough", rough = 0.9, metal = 0 },
  { id = "adobe", name = "ADOBE", tint = "#f0c8a0", kind = "rough", rough = 0.95, metal = 0 },
  { id = "plaster", name = "PLASTER", tint = "#f4efe6", kind = "rough", rough = 0.8, metal = 0 },
  { id = "concrete", name = "CONCRETE", tint = "#c8c8c4", kind = "rough", rough = 0.85, metal = 0 },
  { id = "metal", name = "METAL", tint = "#b8c0c8", kind = "metal", rough = 0.4, metal = 1 },
  { id = "tin", name = "TIN", tint = "#d0d4d0", kind = "metal", rough = 0.55, metal = 1 },
  { id = "glass", name = "GLASS", tint = "#c8e8f0", kind = "glass", rough = 0.1, metal = 0 },
}
M.MATERIAL = {}
for i, m in ipairs(M.MATERIALS) do m.ix = i; M.MATERIAL[m.id] = m end
-- a tint "#rrggbb" -> r, g, b (0..1) | nil
function M.rgb(hex)
  if type(hex) ~= "string" then return nil end
  local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
  if not r then return nil end
  return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end
-- the tint of a piece (its colour, else its material's, else none)
function M.tintOf(p)
  if p.col then local r, g, b = M.rgb(p.col); if r then return r, g, b end end
  local m = p.mat and M.MATERIAL[p.mat]
  if m and m.tint ~= "#ffffff" then return M.rgb(m.tint) end
  return nil
end

-- ---- BASE RULES -----------------------------------------------------------------------------------------------------------
M.RULES = {
  rooms = { ["plus:road_r1"] = true, ["plus:road_r2"] = true, ["plus:road_r3"] = true, -- round 1's buildable roads
    ["plus:road_r10"] = true, ["plus:road_r11"] = true, ["plus:road_r12"] = true, ["plus:road_r14"] = true }, -- build2: POSTGAME r15 / r16's roads, their levelled LOTS only (segment.buildable)
  minOff = 260,      -- u from the road centre (the ribbon 56 + its 230 u walk stays clear: OFFROAD's keep)
  maxOff = 1300,     -- u from the road centre (past it the land is mesa / canyon wall)
  gateClear = 1500,  -- u from either end (the gates, the town vistas)
  keepPad = 120,     -- u beyond any keep circle (doors, people, finds, obstacles, triggers, entries, stops)
  plot = 96,         -- half size of a base's plot (192 x 192 u)
  maxPieces = 80,
  maxBases = 3,      -- per save (one per road this round)
  slopeMax = 14,     -- u of height change across the plot's corners
  nodeClear = 60,    -- u from a gathering node
}

require("src.colosseum.plus.outpost.OutpostData2").extend(M) -- build2: tools x tiers, veins, steel, gating, tokens (outpost/OutpostData2)
require("src.colosseum.plus.outpost.OutpostData3").extend(M) -- build3: the editor's modular kit, levels, R10-R14 gathering, node looks (outpost/OutpostData3)
require("src.colosseum.plus.outpost.OutpostData4").extend(M) -- build4: the animated door, 4,000 pieces, performance budgets / LOD classes, the basement pit (outpost/OutpostData4)
require("src.colosseum.plus.outpost.OutpostData8").extend(M) -- build8: claim anywhere (every land road), the BIG CLAIM upgrade, route resource spots (outpost/OutpostData8)
require("src.colosseum.plus.outpost.OutpostData13").extend(M) -- build13: house kits, yard / town pieces, the game's own props by level (outpost/OutpostData13)
require("src.colosseum.plus.outpost.OutpostData17").extend(M) -- build17: nine new node kinds (boulder, rich seam, coal, gravel, cactus, log, driftwood, quartz, scrap), the resource field's tables, the ice road gathers (outpost/OutpostData17)
require("src.colosseum.plus.outpost.OutpostData14").extend(M) -- build14: OPEN / WARP doors, the rooms behind doors (shell rows), the collision audit's fixes (outpost/OutpostData14)
pcall(function() require("src.colosseum.plus.statue.StatueDecor").extend(M) end) -- cpstat2: the POKeMON STATUE pedestals as DECOR (one per family x shape, unlocked through play; plus/statue/StatueDecor)
pcall(function() require("src.colosseum.plus.bag.BagUpgrade").registerOutpost(M) end) -- cpbag1: the BAG UPGRADE I-V recipes (WORKBENCH; out "u:bag1".."u:bag5", plus/bag/BagUpgrade)
pcall(function() require("src.colosseum.plus.outpost.OutpostGoods1").registerOutpost(M) end) -- ocraft1: SUPPLIES - POKe BALLS, medicine, field / battle items, the BLANK DISC, our KEY ITEMS (out "i:<item>" / "k:<key>"; outpost/OutpostGoods1)
require("src.colosseum.plus.outpost.OutpostXp1").extend(M) -- obxp1: LAST - the slower BUILDER LEVEL (pay, curve, unlock spread, save conversion; outpost/OutpostXp1)
require("src.colosseum.plus.outpost.OutpostMore1").extend(M) -- outunlock1: base gear and more kits for the thin levels; stays AFTER everything that adds a build (the short base string carries indexes; outpost/OutpostMore1)

return M
