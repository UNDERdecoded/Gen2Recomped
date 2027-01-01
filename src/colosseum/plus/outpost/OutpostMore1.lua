-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, OUTPOST-UNLOCKS-1 (tag "-- outunlock1"; user 2026-12-30: "add more unlocks to the outpost menus and craftable
-- items etc should have 5-10 for each level", "make sure the new unlocks aren't just buildable furniture ... but also some
-- useful things for the bases"): what fills the thin BUILDER LEVELS. Pure tables:
--   * M.BUILDS: WORKBENCH kits that show pieces the asset library already has, by catalog ref (originals; `game = true` =
--     cut from the player's own cache at run time, hidden when its room is missing - OutpostData13's rule). BASE GEAR
--     (`gear` / `machine`, always an original) does something in play: outpost/OutpostGear1 holds the effects, `does` = the
--     card's words. The rest is decor. w / d / h: a game prop's are first guesses (OutpostB13.measure), an original's its
--     model's bounds; `box` = the solid part of a model that is off its origin or has a thin foot.
--   * M.MACHINES: automatic collectors (the berry plot's `grows` rule with another material); `perDay` = units a real day of
--     each kind for the whole save, however many stand: with the berry plots they must not become an item machine.
--   * M.ITEMS: more SUPPLIES (OutpostGoods1 adds them to its own list): real bag items by number, material cost above the
--     sell price. tests/colosseum_outunlock1_test.lua checks all of it.
-- ORDER MATTERS: extend() must stay the LAST thing that adds to D.BUILDS - the short base string (OB1) carries a piece's index.
-- OLDER VERSIONS ONLINE: a whole base is refused there over one unknown piece, so every piece here names an old STAND-IN
-- (`old`): OutpostNet sends that and the real id beside it in a "group" line, which an older client skips.

local M = {}

M.MACHINES = {
  dry_rack = { title = "DRYING RACK", power = { "GRASS" }, alt = { "BUG", "FIRE" }, recipes = {}, grows = "fibre", growSecs = 60, perDay = 60, fx = "leaf", spot = { 0, -12 } },
  scrap_sort = { title = "SCRAP SORTER", power = { "STEEL", "GROUND" }, alt = { "ROCK", "FIGHTING" }, recipes = {}, grows = "ore", growSecs = 90, perDay = 60, fx = "dust", spot = { 0, -14 } },
  log_yard = { title = "LOG YARD", power = { "FIGHTING" }, alt = { "BUG", "NORMAL" }, recipes = {}, grows = "wood", growSecs = 60, perDay = 60, fx = "dust", spot = { 0, -10 } },
  coal_hoist = { title = "COAL HOIST", power = { "ROCK", "GROUND" }, alt = { "FIGHTING", "STEEL" }, recipes = {}, grows = "coal", growSecs = 60, perDay = 60, fx = "dust", spot = { 0, -22 } },
}

-- { catalog ref, level, name, chip, cost, w, d, h, options }
local P = {
  { "original2.net_rack", 5, "DRYING RACK", "MACHINES", { wood = 4, rope = 2 }, 22, 3, 15, { machine = "dry_rack", does = "Collects 2 SCRUB FIBRE at a time by itself: holds 30, 60 a day at most. Much faster with a GRASS worker." } },
  { "original2.mailbox_post", 7, "MAILBOX", "BASE GEAR", { plank = 2, metal = 1 }, 9, 5, 14, { gear = { parcel = "small" }, does = "Once a day: a parcel of 10 WILD BERRY, 10 SCRUB FIBRE, 10 TIMBER and 2 ROPE." } },
  { "original2.rope_coil", 7, "COIL OF ROPE", "DECOR", { rope = 2 }, 6, 8, 3, { solid = false } },
  { "original2.produce_crates", 8, "PRODUCE CRATES", "BASE GEAR", { plank = 4, rope = 1 }, 20, 8, 5, { gear = { store = 100 }, does = "You can carry 100 more of every material (counts once)." } },
  { "original.campfire", 10, "CAMPFIRE", "BASE GEAR", { wood = 6, stone = 6 }, 16, 16, 8, { box = { -5, -5, 5, 5 }, gear = { heal = 600 }, does = "Rest here: your party is healed. Again after 10 minutes." } },
  { "furnish.under_plant", 11, "POTTED TREE", "DECOR", { clay = 3, berry = 2, wood = 1 }, 12, 11, 20, { game = true } },
  { "original3.laundry_line", 11, "LAUNDRY LINE", "DECOR", { wood = 3, rope = 2, fibre = 4 }, 32, 8, 21, { box = { -16, -2, 16, 2 } } },
  { "original2.scrap_fence", 13, "SCRAP FENCE", "WALLS", { metal = 2, wood = 2 }, 45, 3, 15, { box = { -20, -1.5, 25, 1.5 } } },
  { "original2.roof_tank", 13, "RAIN TANK", "BASE GEAR", { plank = 6, metal = 3 }, 12, 12, 20, { gear = { plot = 0.5 }, does = "BERRY PLOTS in this outpost grow 50% faster (counts once)." } },
  { "original3.lantern_post", 14, "WARDING LANTERN", "BASE GEAR", { wood = 3, glass = 2, berry = 8 }, 5, 9, 25, { box = { -2, -2, 2, 2 }, gear = { repel = 0.3, switch = true }, does = "Wild POKeMON come 30% less often on this road. A turns it on / off." } },
  { "camp1.rack", 15, "TOOL RACK", "BASE GEAR", { plank = 6, metal = 3 }, 26, 8, 24, { box = { -13, -5, 13, 2 }, gear = { wear = 2 }, does = "Your tools wear out half as fast on this road." } },
  { "salvage.crates", 16, "STORAGE CRATES", "BASE GEAR", { plank = 12, metal = 4 }, 31, 18, 18, { gear = { store = 150 }, does = "You can carry 150 more of every material (counts once)." } },
  { "interiors.tv_set", 17, "OLD TV SET", "FURNITURE", { metal = 3, glass = 3 }, 13, 10, 16, { game = true } },
  { "original2.scrap_pile", 17, "SCRAP SORTER", "MACHINES", { metal = 8, wood = 6 }, 16, 14, 10, { machine = "scrap_sort", does = "Sorts out 2 IRON ORE at a time by itself: holds 30, 60 a day at most. Much faster with a STEEL or GROUND worker." } },
  { "interiors.office_chair", 18, "OFFICE CHAIR", "FURNITURE", { metal = 2, fibre = 4 }, 8, 8, 11, { game = true } },
  { "original.camp_tent", 18, "SMALL TENT", "BASE GEAR", { fibre = 16, wood = 6, rope = 4 }, 24, 43, 17, { box = { -12, -14, 12, 14 }, gear = { heal = 240 }, does = "Rest here: your party is healed and your workers wake fresh. Again after 4 minutes." } },
  { "furnish.agate_bed", 19, "LOG BED", "FURNITURE", { wood = 8, fibre = 8 }, 14, 24, 10, { game = true } },
  { "original3.workbench", 19, "DRAFTING BENCH", "BASE GEAR", { plank = 10, metal = 3, glass = 2 }, 34, 11, 11, { gear = { xp = 0.10 }, does = "10% more BUILDER XP for what you do on this road." } },
  { "original2.rowboat", 20, "ROWBOAT", "DECOR", { plank = 10, wood = 6, rope = 2 }, 28, 10, 7 },
  { "original2.fish_crates", 20, "COMPOST CRATES", "BASE GEAR", { plank = 8, berry = 20 }, 14, 6, 9, { gear = { regrow = 0.2 }, does = "Gathering spots on this road grow back 20% sooner." } },
  { "furnish.tv_flat", 21, "FLAT TV", "FURNITURE", { metal = 4, glass = 6 }, 15, 6, 16, { game = true } },
  { "camp1.banner", 21, "TEAM BANNER", "BASE GEAR", { wood = 5, fibre = 12, rope = 2 }, 14, 7, 40, { box = { -3, -3, 3, 3 }, gear = { work = 0.10 }, does = "POKeMON at work in this outpost are 10% faster." } },
  { "furnish.agate_bookcase", 22, "LONG BOOKCASE", "FURNITURE", { plank = 12, wood = 4 }, 43, 15, 17, { game = true } },
  { "original3.ruin_column", 22, "RUIN COLUMN", "DECOR", { stone = 16 }, 19, 19, 24, { box = { -6, -6, 6, 6 } } },
  { "interiors.bar_counter", 23, "BAR COUNTER", "FURNITURE", { plank = 12, glass = 6, metal = 2 }, 36, 16, 23, { game = true } },
  { "original3.fallen_log", 23, "LOG YARD", "MACHINES", { wood = 16, rope = 4, steel = 1 }, 29, 5, 5, { machine = "log_yard", does = "Cuts 2 TIMBER at a time by itself: holds 30, 60 a day at most. Much faster with a FIGHTING worker." } },
  { "salvage.barrels", 23, "FUEL DRUMS", "BASE GEAR", { steel = 3, metal = 8, coal = 20 }, 23, 23, 10, { gear = { power = 4 }, does = "4 power for what stands near it, with no POKeMON at work." } },
  { "salvage.worklight", 24, "WORK LIGHT", "BASE GEAR", { metal = 5, glass = 4 }, 17, 19, 36, { box = { -5, -5, 5, 5 }, use = 2, gear = { work = 0.15 }, does = "With power, POKeMON at work in this outpost are 15% faster." } },
  { "interiors.diner_table_set", 24, "DINER TABLE", "FURNITURE", { metal = 4, plank = 4 }, 7, 17, 8, { game = true } },
  { "camp1.cargo", 25, "SUPPLY CARGO", "BASE GEAR", { plank = 14, steel = 2, rope = 4 }, 25, 11, 20, { gear = { store = 200 }, does = "You can carry 200 more of every material (counts once)." } },
  { "interiors.kitchen_counter", 25, "KITCHEN COUNTER", "FURNITURE", { brick = 8, plank = 6, metal = 3 }, 39, 19, 13, { game = true } },
  { "original2.anchor", 26, "SHIP ANCHOR", "DECOR", { metal = 10 }, 14, 9, 19 },
  { "original3.harbour_lamp", 26, "LURE LAMP", "BASE GEAR", { steel = 2, glass = 6, berry = 20 }, 4, 4, 29, { use = 2, gear = { lure = 0.4, switch = true }, does = "With power, wild POKeMON come 40% more often on this road. A turns it on / off." } },
  { "original3.orre_oak", 27, "SHADE OAK", "DECOR", { wood = 20, berry = 10, clay = 8 }, 34, 24, 40, { box = { -4, -4, 4, 4 } } },
  { "camp1.palisade", 27, "LOG PALISADE", "WALLS", { wood = 16, rope = 4 }, 48, 15, 25, { box = { -24, -3, 24, 3 } } },
  { "salvage.bench", 27, "REPAIR BENCH", "BASE GEAR", { plank = 10, metal = 6, steel = 2 }, 38, 10, 22, { gear = { wear = 4 }, does = "Your tools wear out four times slower on this road (instead of the TOOL RACK's half)." } },
  { "salvage.board", 28, "SURVEY BOARD", "BASE GEAR", { plank = 10, steel = 2, glass = 2 }, 34, 11, 31, { gear = { digTier = 0.15 }, does = "Digging in this outpost turns up valuable things more often in place of plain ones." } },
  { "original3.orre_pine", 29, "TALL PINE", "DECOR", { wood = 26, clay = 10 }, 24, 24, 58, { box = { -3, -3, 3, 3 } } },
  { "furnish.agate_kitchen", 29, "FULL KITCHEN", "FURNITURE", { brick = 10, metal = 8, glass = 4 }, 39, 15, 18, { game = true } },
  { "camp1.tent", 29, "CANVAS TENT", "BASE GEAR", { fibre = 30, wood = 12, rope = 6 }, 36, 52, 19, { box = { -17, -17, 17, 17 }, gear = { heal = 0 }, does = "Rest here: your party is healed and your workers wake fresh, as often as you like." } },
  { "original2.market_stall", 30, "HARBOUR STALL", "DECOR", { plank = 14, fibre = 12, metal = 4 }, 28, 17, 19, { box = { -13, -3.5, 13, 3.5 } } },
  { "salvage.tarp", 30, "CARGO UNDER A TARP", "DECOR", { fibre = 24, plank = 8, rope = 6 }, 32, 26, 15 },
  { "cpol2.cargo_42", 30, "FREIGHT CONTAINER", "BASE GEAR", { steel = 6, metal = 8 }, 32, 40, 16, { gear = { store = 300 }, does = "You can carry 300 more of every material (counts once)." } },
  { "salvage.hoist", 31, "COAL HOIST", "MACHINES", { steel = 6, rope = 8, wood = 16 }, 61, 42, 59, { scale = 0.7, box = { -20, -18, 20, 18 }, machine = "coal_hoist", does = "Brings up 2 CHARCOAL at a time by itself: holds 30, 60 a day at most. Much faster with a ROCK or GROUND worker." } },
  { "interiors.bookshelf_desk", 31, "BOOKSHELF AND CABINET", "FURNITURE", { plank = 18, glass = 4 }, 23, 29, 32, { game = true } },
  { "salvage.crystal", 32, "SKYFALL CRYSTAL", "BASE GEAR", { glass = 14, diamond = 2 }, 23, 19, 23, { gear = { dig = 0.3 }, does = "It hums over buried things: digging in this outpost finds something 30% more often." } },
  { "radio1.tape_rack", 33, "TAPE MACHINE RACK", "BASE GEAR", { steel = 4, glass = 6, metal = 6 }, 24, 18, 47, { use = 2, gear = { xp = 0.15 }, does = "With power: 15% more BUILDER XP for what you do on this road (adds to the DRAFTING BENCH)." } },
  { "original.badge_plinth", 33, "TROPHY PLINTH", "DECOR", { stone = 20, steel = 2 }, 16, 16, 11 },
  { "original3.basalt_rock", 33, "BASALT PILLAR", "DECOR", { stone = 24, coal = 8 }, 9, 14, 14 },
  { "radio1.radio_desk", 34, "BROADCAST DESK", "BASE GEAR", { steel = 5, glass = 8, plank = 10 }, 80, 32, 34, { scale = 0.6, use = 3, gear = { parcel = "big" }, does = "With power, once a day: call in 4 STEEL BAR, 6 GLASS PANE, 6 IRON BAR and a DIAMOND." } },
  { "cpol4.net_shed", 34, "NET SHED", "DECOR", { plank = 22, rope = 10, metal = 4 }, 38, 24, 26 },
  { "camp1.watchtower", 35, "SCOUT TOWER", "BASE GEAR", { wood = 34, rope = 10, steel = 3 }, 22, 22, 62, { gear = { repel = 0.45, switch = true }, does = "Wild POKeMON come 45% less often on this road (adds to the WARDING LANTERN). A turns it on / off." } },
  { "offroad1.snow_pine", 35, "SNOW PINE", "DECOR", { wood = 34, glass = 4 }, 64, 62, 93, { scale = 0.7, box = { -5, -5, 5, 5 } } },
  { "radio1.transmitter", 36, "MAIN TRANSMITTER", "BASE GEAR", { steel = 10, glass = 10, emerald = 1 }, 74, 30, 60, { scale = 0.6, use = 4, gear = { work = 0.25 }, does = "With power, POKeMON at work in this outpost are 25% faster." } },
  { "cpol2.cargo_52", 37, "LONG CONTAINER", "BASE GEAR", { steel = 10, metal = 12 }, 32, 50, 15, { gear = { store = 400 }, does = "You can carry 400 more of every material (counts once)." } },
  { "original3.ship_bow", 37, "BEACHED SHIP BOW", "DECOR", { steel = 6, plank = 24, metal = 10 }, 31, 66, 25 },
  { "salvage.tent", 37, "EXPEDITION TENT", "BASE GEAR", { fibre = 50, steel = 3, rope = 12 }, 54, 44, 22, { gear = { tireless = true }, does = "POKeMON at work in this outpost never get tired." } },
  { "radio1.hauler_wreck", 38, "DESERT HAULER", "DECOR", { steel = 14, metal = 16, glass = 4 }, 145, 57, 54, { scale = 0.5, box = { -52, -17, 52, 17 } } },
  { "salvage.tent_b", 38, "COMMAND TENT", "DECOR", { fibre = 70, steel = 5, rope = 16 }, 68, 64, 27, { box = { -30, -24, 30, 24 } } },
  { "offroad1.pylon", 38, "POWER PYLON", "BASE GEAR", { steel = 16, metal = 12 }, 68, 36, 154, { scale = 0.6, box = { -15, -15, 15, 15 }, gear = { range = 2 }, does = "Power in this outpost reaches twice as far." } },
  { "salvage.mast", 39, "MAST GENERATOR", "BASE GEAR", { steel = 14, glass = 8, diamond = 1 }, 70, 70, 102, { box = { -7, -7, 7, 7 }, gear = { power = 14 }, does = "14 power for what stands near it, with no POKeMON at work." } },
  { "realgam.sphere_tank", 39, "SPHERE TANK", "DECOR", { steel = 14, glass = 16, emerald = 1 }, 200, 200, 225, { game = true, scale = 0.24 } },
  { "under.girder_tower", 39, "GIRDER TOWER", "DECOR", { steel = 16, metal = 20 }, 106, 57, 101, { game = true, scale = 0.6 } },
  { "radio1.radio_tower", 40, "OUTPOST RADIO TOWER", "BASE GEAR", { steel = 24, glass = 20, brick = 30, starshard = 2 }, 156, 168, 468, { scale = 0.3, box = { -60, -60, 60, 60 }, use = 6, gear = { work = 0.25, regrow = 0.3 },
    does = "With power: POKeMON at work are 25% faster and gathering spots on this road grow back 30% sooner." } },
  { "salvage.winch", 40, "EXCAVATION WINCH", "BASE GEAR", { steel = 20, metal = 20, rope = 20, diamond = 3 }, 32, 50, 26, { box = { -12, -7, 12, 7 }, gear = { dig = 0.4, digTier = 0.1 }, does = "Digging in this outpost finds something 40% more often, and better things." } },
  { "realgam.dome_pod", 40, "DOME POD", "DECOR", { steel = 18, glass = 24, emerald = 2 }, 98, 94, 42, { game = true, scale = 0.6 } },
  { "realgam.tower_column", 40, "CITY COLUMN", "DECOR", { steel = 20, brick = 30, diamond = 2 }, 115, 115, 296, { game = true, scale = 0.3 } },
}

M.BUILDS, M.RECIPES, M.LEVELS, M.USE = {}, {}, {}, {}
M.STAND_IN = { WALLS = "fence" } -- (any other chip: "crates")
for _, e in ipairs(P) do
  local ref, L, name, chip, need, w, d, h, op = e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9] or {}
  local id = (op.game and "g_" or "o_") .. ref:gsub("%.", "_")
  local sc = op.scale or 1
  local bd = { id = id, name = name, piece = ref, scale = sc, w = math.max(3, w * sc), d = math.max(3, d * sc), h = math.max(2, h * sc), grid = 8,
    layer = chip == "WALLS" and "wall" or "object", solid = op.solid ~= false, cat = chip, game = op.game, b13 = true, old = M.STAND_IN[chip] or "crates",
    gear = op.gear, machine = op.machine, does = op.does, act = (op.machine and "machine") or (op.gear and "gear") or nil }
  if op.box then bd.boxes = { { op.box[1] * sc, 0, op.box[2] * sc, op.box[3] * sc, bd.h, op.box[4] * sc } } end
  M.BUILDS[#M.BUILDS + 1] = bd
  M.RECIPES[#M.RECIPES + 1] = { id = id, at = "bench", need = need, out = { "b:" .. id, 1 }, game = op.game }
  M.LEVELS[id] = L
  if op.use then M.USE[id] = op.use end
end

-- ---- SUPPLIES (OutpostGoods1's rows: id, item, n, level, chip, need, icon, what it does) -------------------------------------
M.HELD = "HELD ITEMS"
local H = M.HELD
M.ITEMS = {
  { "med_heal_powder", 32, 1, 11, "MEDICINE", { berry = 8, fibre = 10 }, { "satchel", "#a8b868" }, "Cures every status problem. It is bitter: the POKeMON likes you a little less." },
  { "held_sand", 203, 1, 13, H, { sand = 40, glass = 2 }, { "satchel", "#d8b870" }, "Held: GROUND moves hit harder." },
  { "held_stone", 204, 1, 13, H, { stone = 40, metal = 2 }, { "gem", "#8a8078" }, "Held: ROCK moves hit harder." },
  { "held_seed", 205, 1, 14, H, { berry = 24, fibre = 20 }, { "gem", "#58a848" }, "Held: GRASS moves hit harder." },
  { "held_magnet", 208, 1, 17, H, { metal = 12, coal = 8 }, { "coil", "#d84838" }, "Held: ELECTRIC moves hit harder." },
  { "held_water", 209, 1, 17, H, { glass = 10, clay = 10 }, { "vial", "#4890d8" }, "Held: WATER moves hit harder." },
  { "held_scarf", 217, 1, 18, H, { fibre = 60, rope = 4 }, { "rope", "#f0e8d8" }, "Held: NORMAL moves hit harder." },
  { "held_belt", 207, 1, 19, H, { fibre = 40, rope = 10, coal = 6 }, { "rope", "#3a3a42" }, "Held: FIGHTING moves hit harder." },
  { "held_beak", 210, 1, 19, H, { stone = 30, steel = 2 }, { "gem", "#c8b890" }, "Held: FLYING moves hit harder." },
  { "held_ice", 212, 1, 21, H, { glass = 16, diamond = 1 }, { "gem", "#a0e0f0" }, "Held: ICE moves hit harder." },
  { "held_spoon", 214, 1, 21, H, { steel = 6 }, { "coil", "#c0c8d8" }, "Held: PSYCHIC moves hit harder." },
  { "held_brace", 181, 1, 22, H, { steel = 12, rope = 12 }, { "coil", "#b85038" }, "Held: slower, but battles train its stats twice as fast." },
  { "med_max_ether", 35, 1, 23, "MEDICINE", { ["i:34"] = 1, emerald = 1 }, { "spray", "#3888c0" }, "Restores all PP of one move." },
  { "held_tag", 213, 1, 23, H, { plank = 20, coal = 12, diamond = 1 }, { "disc", "#8858a8" }, "Held: GHOST moves hit harder." },
  { "evo_leaf", 98, 1, 24, "FIELD", { emerald = 1, berry = 20, fibre = 15 }, { "gem", "#68b848" }, "Makes some POKeMON evolve." },
  { "evo_water", 97, 1, 24, "FIELD", { diamond = 2, glass = 5 }, { "gem", "#4888e0" }, "Makes some POKeMON evolve." },
  { "evo_fire", 95, 1, 25, "FIELD", { diamond = 2, coal = 20 }, { "gem", "#e86830" }, "Makes some POKeMON evolve." },
  { "evo_thunder", 96, 1, 25, "FIELD", { diamond = 2, metal = 5 }, { "gem", "#e8c838" }, "Makes some POKeMON evolve." },
  { "med_elixir", 36, 1, 26, "MEDICINE", { ["i:34"] = 1, diamond = 2, berry = 5 }, { "vial", "#48b0a8" }, "Restores some PP of every move." },
  { "held_herb", 180, 1, 26, H, { berry = 40, emerald = 1 }, { "gem", "#e8f0e0" }, "Held: undoes lowered stats, once." },
  { "evo_sun", 93, 1, 27, "FIELD", { diamond = 2, glass = 5, coal = 5 }, { "gem", "#f0a030" }, "Makes some POKeMON evolve." },
  { "held_fang", 216, 1, 27, H, { stone = 30, emerald = 2 }, { "gem", "#5868c8" }, "Held: DRAGON moves hit harder." },
  { "held_claw", 183, 1, 29, H, { steel = 8, emerald = 2 }, { "gem", "#e8d8a0" }, "Held: sometimes lets its holder move first." },
  { "vit_hp", 63, 1, 29, "MEDICINE", { emerald = 8, berry = 20 }, { "vial", "#e87890" }, "Raises a POKeMON's HP training." },
  { "med_max_revive", 25, 1, 30, "MEDICINE", { ["i:24"] = 1, emerald = 2, berry = 10 }, { "gem", "#f0d858" }, "Brings a fainted POKeMON back with all its HP." },
  { "evo_scale", 201, 1, 30, H, { emerald = 2, glass = 4 }, { "gem", "#4870b0" }, "For the LINK CORD: held, it lets one kind of POKeMON evolve as if traded." },
  { "med_max_elixir", 37, 1, 31, "MEDICINE", { ["i:36"] = 1, emerald = 2 }, { "vial", "#3068b8" }, "Restores all PP of every move." },
  { "vit_carbos", 66, 1, 31, "MEDICINE", { emerald = 8, fibre = 60 }, { "vial", "#58b8d8" }, "Raises a POKeMON's SPEED training." },
  { "vit_protein", 64, 1, 32, "MEDICINE", { diamond = 10, berry = 20 }, { "vial", "#e05848" }, "Raises a POKeMON's ATTACK training." },
  { "evo_upgrade", 218, 1, 32, H, { steel = 6, glass = 6, diamond = 2 }, { "disc", "#d878a8" }, "For the LINK CORD: held, it lets one kind of POKeMON evolve as if traded." },
  { "vit_iron", 65, 1, 33, "MEDICINE", { metal = 40, diamond = 7 }, { "vial", "#8898a8" }, "Raises a POKeMON's DEFENSE training." },
  { "held_lens", 198, 1, 33, H, { glass = 30, emerald = 4 }, { "disc", "#c84848" }, "Held: critical hits land more often." },
  { "vit_calcium", 67, 1, 34, "MEDICINE", { emerald = 7, clay = 60, berry = 20 }, { "vial", "#f0f0e8" }, "Raises a POKeMON's SP. ATK training." },
  { "held_band", 196, 1, 34, H, { fibre = 80, diamond = 6 }, { "rope", "#d83838" }, "Held: sometimes holds on with 1 HP." },
  { "vit_zinc", 70, 1, 35, "MEDICINE", { steel = 25, emerald = 4 }, { "vial", "#a0c878" }, "Raises a POKeMON's SP. DEF training." },
  { "held_bell", 219, 1, 35, H, { glass = 30, diamond = 5, emerald = 3 }, { "charm", "#e8c8a0" }, "Held: heals a little with every hit dealt." },
  { "held_rock", 187, 1, 36, H, { stone = 80, steel = 6, starshard = 2 }, { "gem", "#b0a050" }, "Held: hits may make the target flinch." },
  { "vit_pp_up", 69, 1, 37, "MEDICINE", { starshard = 5, emerald = 1 }, { "vial", "#e8a030" }, "Raises the most PP of one move." },
  { "held_powder", 179, 1, 37, H, { sand = 80, glass = 20, starshard = 3 }, { "satchel", "#f0e080" }, "Held: makes its holder harder to hit." },
  { "fld_candy", 68, 1, 38, "FIELD", { starshard = 3, berry = 40 }, { "ball", "#5878d8", "#e8ecf8" }, "Raises a POKeMON by one level." },
  { "held_leftovers", 200, 1, 38, H, { berry = 120, starshard = 4 }, { "satchel", "#a87848" }, "Held: heals a little every turn." },
  { "held_choice", 186, 1, 39, H, { fibre = 100, steel = 12, starshard = 6 }, { "rope", "#e878a0" }, "Held: ATTACK soars, but only one move can be used." },
  { "vit_pp_max", 71, 1, 39, "MEDICINE", { ["i:69"] = 1, starshard = 4 }, { "vial", "#f0d040" }, "Raises the PP of one move as far as it goes." },
  { "held_egg", 197, 1, 40, H, { berry = 150, starshard = 10, diamond = 8, emerald = 8 }, { "ball", "#f0e8b0", "#f8f4dc" }, "Held: its holder earns more EXP in battle." },
}

function M.extend(D)
  for k, mc in pairs(M.MACHINES) do D.MACHINES[k] = D.MACHINES[k] or mc end
  for id, n in pairs(M.USE) do D.POWER.use[id] = n; D.POWER.priority[id] = 6 end -- (after the PC, cooler, lamps, sign and radio)
  for _, b in ipairs(M.BUILDS) do
    if not D.BUILD[b.id] then D.BUILDS[#D.BUILDS + 1] = b; b.ix = #D.BUILDS; D.BUILD[b.id] = b end
  end
  for _, r in ipairs(M.RECIPES) do
    if not D.RECIPE[r.id] then D.RECIPES[#D.RECIPES + 1] = r; r.ix = #D.RECIPES; D.RECIPE[r.id] = r end
    D.RECIPE_LVL[r.id] = M.LEVELS[r.id]
  end
  return D
end

return M
