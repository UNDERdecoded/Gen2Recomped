-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 13 (COLOSSEUM_PLUS.md 43.48, tag "-- build13"): MORE PIECES, the GAME'S OWN PROPS as build items,
-- both unlocked by BUILDER LEVEL. Pure (no love.*), applied onto OutpostData by its "-- build13" line (after round 8):
--   * ORIGINAL PIECES (catalog theme outbuild13, tools/colosseum_plus/assets/make_library_models_b13.py, data/models/
--     library_b13.lua): six HOUSE KITS (cottage, workshop, market stall, watchtower, greenhouse, bike garage) and twelve yard /
--     town pieces. A house kit is ONE piece: solid `boxes` for its walls (open bays stay walkable), and `door` = its front
--     door's spot { x, z, w, h, y } in the piece's own units (FRONT = +Z) - BUILD-14 hangs the warp / open doors there.
--   * GAME PROPS (`game = true`): the game's own town objects, cut AT RUN TIME from the player's imported cache through the
--     piece catalog (assets/catalog/<theme>.lua: a disc room NAME + a box; Pieces.fieldModel). Nothing from the disc is here:
--     only the catalog refs, a scale, a level, a cost and a collision rule. w / d / h are first guesses (the catalog box x
--     scale); outpost/OutpostB13.measure replaces them with the cut's real bounds the first time the model loads. A prop whose
--     source room is not in the player's cache is HIDDEN (OutpostB13.available) - never offered, never drawn.
-- Units: the piece's origin = the middle of its footprint at its BOTTOM; w along local X, d along Z, h up; FRONT = +Z.

local M = {}

local function O(t) t.grid = t.grid or 8; t.layer = t.layer or "object"; if t.solid == nil then t.solid = true end; t.b13 = true; return t end

-- ---- ORIGINAL PIECES ---------------------------------------------------------------------------------------------------------
M.BUILDS = {
  -- HOUSE KITS (cat HOUSES)
  O{ id = "h_cottage", name = "ADOBE COTTAGE", piece = "outbuild13.cottage", w = 56, d = 50, h = 44, cat = "HOUSES", house = true,
    boxes = { { -24.8, 0, -19, 24.8, 44, 15 }, { -10.9, 0, 22.3, -9.1, 20, 24.1 }, { 9.1, 0, 22.3, 10.9, 20, 24.1 }, { -27.3, 0, -11.7, -23.9, 9, -8.3 } },
    door = { x = 0, z = 15.6, w = 9, h = 16, y = 2.8 } },
  O{ id = "h_workshop", name = "TIMBER WORKSHOP", piece = "outbuild13.workshop", w = 66, d = 48, h = 40, cat = "HOUSES", house = true,
    boxes = { { -33, 0, -19, 19, 40, 19 }, { 29.1, 0, -12.9, 30.9, 20, -11.1 }, { 29.1, 0, 11.1, 30.9, 20, 12.9 }, { 23.6, 0, 4.6, 26.4, 8, 7.4 }, { 22.4, 0, -6.6, 27.6, 10, -1.4 } },
    door = { x = -13, z = 19.3, w = 12, h = 20, y = 4 } },
  O{ id = "h_stall", name = "MARKET STALL", piece = "outbuild13.market_stall", w = 34, d = 26, h = 25, cat = "HOUSES",
    boxes = { { -14, 0, 3.5, 14, 10, 8.5 }, { -14, 0, -8.5, 14, 12, -5.5 }, { -15.3, 0, 7.7, -13.7, 22, 9.3 }, { 13.7, 0, 7.7, 15.3, 22, 9.3 },
      { -15.3, 0, -9.3, -13.7, 23, -7.7 }, { 13.7, 0, -9.3, 15.3, 23, -7.7 } } },
  O{ id = "h_tower", name = "WATCHTOWER", piece = "outbuild13.watchtower", w = 26, d = 28, h = 56, cat = "HOUSES",
    boxes = { { -12.4, 0, -12.4, -8.6, 43, -8.6 }, { 8.6, 0, -12.4, 12.4, 43, -8.6 }, { -12.4, 0, 8.6, -8.6, 43, 12.4 }, { 8.6, 0, 8.6, 12.4, 43, 12.4 },
      { -11.5, 29, -11.5, 11.5, 31, 11.5 } } },
  O{ id = "h_greenhouse", name = "GREENHOUSE", piece = "outbuild13.greenhouse", w = 46, d = 28, h = 34, cat = "HOUSES", house = true,
    boxes = { { -19.5, 0, -13.5, 19.5, 33, 13.5 }, { -23, 0, -8.5, -19.5, 4, 9.5 } },
    door = { x = 0, z = 13.6, w = 8, h = 17, y = 0.8 } },
  O{ id = "h_garage", name = "BIKE GARAGE", piece = "outbuild13.bike_garage", w = 58, d = 44, h = 34, cat = "HOUSES", house = true,
    boxes = { { -18.5, 0, -20.5, 18.5, 34, 20.5 }, { -29, 0, 4, -19.6, 7, 14.5 }, { 19, 0, 10.5, 26, 6, 17.5 } },
    door = { x = 0, z = 21.2, w = 21, h = 14, y = 4, roller = true } },
  -- YARD / TOWN PIECES
  O{ id = "y_gate", name = "RANCH GATE", piece = "outbuild13.ranch_gate", w = 32, d = 4, h = 18, grid = 32, layer = "wall", cat = "WALLS",
    boxes = { { -16.4, 0, -1.4, -13.6, 17, 1.4 }, { 13.6, 0, -1.4, 16.4, 17, 1.4 } } }, -- (the gate leaf is passable: only the posts collide)
  O{ id = "y_garden_wall", name = "ADOBE GARDEN WALL", piece = "outbuild13.garden_wall", w = 32, d = 6, h = 15, grid = 32, layer = "wall", cat = "WALLS" },
  O{ id = "y_street_lamp", name = "TWIN STREET LAMP", piece = "outbuild13.street_lamp", w = 8, d = 8, h = 36, cat = "LIGHTING", light = true,
    boxes = { { -3.2, 0, -3.2, 3.2, 36, 3.2 } } },
  O{ id = "y_signpost", name = "DIRECTION SIGNPOST", piece = "outbuild13.signpost", w = 10, d = 10, h = 30, cat = "DECOR",
    boxes = { { -1.6, 0, -1.6, 1.6, 30, 1.6 } } },
  O{ id = "y_planter", name = "SANDSTONE PLANTER", piece = "outbuild13.stone_planter", w = 20, d = 20, h = 18, cat = "DECOR" },
  O{ id = "y_water_tank", name = "STAVE WATER TANK", piece = "outbuild13.water_tank", w = 28, d = 30, h = 52, cat = "DECOR",
    boxes = { { -12, 0, -12, 12, 52, 12 } } },
  O{ id = "y_canopy", name = "MARKET CANOPY", piece = "outbuild13.market_canopy", w = 34, d = 26, h = 28, cat = "DECOR",
    boxes = { { -16.1, 0, -12.1, -12.9, 21, -8.9 }, { 12.9, 0, -12.1, 16.1, 21, -8.9 }, { -16.1, 0, 8.9, -12.9, 21, 12.1 }, { 12.9, 0, 8.9, 16.1, 21, 12.1 } } },
  O{ id = "y_deck", name = "PLANK DECK", piece = "outbuild13.plank_deck", w = 32, d = 32, h = 4, grid = 32, layer = "floor", solid = false, walk = "flat", cat = "FLOORS" },
  O{ id = "y_buffer", name = "RAIL BUFFER STOP", piece = "outbuild13.rail_buffer", w = 18, d = 18, h = 14, cat = "DECOR",
    boxes = { { -8, 0, -6.4, 8, 14, -3 } } },
  O{ id = "y_fountain", name = "STONE FOUNTAIN", piece = "outbuild13.fountain", w = 28, d = 28, h = 18, cat = "DECOR",
    boxes = { { -12.6, 0, -12.6, 12.6, 7, 12.6 }, { -2.2, 0, -2.2, 2.2, 18, 2.2 } } },
  O{ id = "y_bench", name = "STONE BENCH", piece = "outbuild13.stone_bench", w = 20, d = 8, h = 11, cat = "FURNITURE" },
  O{ id = "y_pots", name = "CLAY POTS", piece = "outbuild13.clay_pots", w = 16, d = 14, h = 12, cat = "DECOR" },
}

-- recipes (made at a WORKBENCH; the kit goes to the bag's BUILD row) and the BUILDER LEVEL that unlocks each
M.RECIPES = {
  { id = "h_cottage", at = "bench", need = { brick = 20, plank = 12, stone = 10, glass = 2 }, out = { "b:h_cottage", 1 } },
  { id = "h_workshop", at = "bench", need = { plank = 24, wood = 10, metal = 6, stone = 8 }, out = { "b:h_workshop", 1 } },
  { id = "h_stall", at = "bench", need = { plank = 8, fibre = 6, wood = 4 }, out = { "b:h_stall", 1 } },
  { id = "h_tower", at = "bench", need = { wood = 20, plank = 14, metal = 4, rope = 4 }, out = { "b:h_tower", 1 } },
  { id = "h_greenhouse", at = "bench", need = { glass = 14, metal = 8, brick = 8, clay = 4 }, out = { "b:h_greenhouse", 1 } },
  { id = "h_garage", at = "bench", need = { metal = 14, stone = 10, plank = 6 }, out = { "b:h_garage", 1 } },
  { id = "y_gate", at = "bench", need = { wood = 3, plank = 2, metal = 1 }, out = { "b:y_gate", 1 } },
  { id = "y_garden_wall", at = "bench", need = { clay = 3, stone = 2 }, out = { "b:y_garden_wall", 1 } },
  { id = "y_street_lamp", at = "bench", need = { metal = 3, glass = 2, stone = 1 }, out = { "b:y_street_lamp", 1 } },
  { id = "y_signpost", at = "bench", need = { plank = 2, wood = 1 }, out = { "b:y_signpost", 1 } },
  { id = "y_planter", at = "bench", need = { stone = 4, berry = 2 }, out = { "b:y_planter", 1 } },
  { id = "y_water_tank", at = "bench", need = { plank = 10, wood = 6, metal = 3 }, out = { "b:y_water_tank", 1 } },
  { id = "y_canopy", at = "bench", need = { wood = 4, fibre = 8 }, out = { "b:y_canopy", 1 } },
  { id = "y_deck", at = "bench", need = { plank = 4, stone = 1 }, out = { "b:y_deck", 1 } },
  { id = "y_buffer", at = "bench", need = { metal = 3, wood = 3 }, out = { "b:y_buffer", 1 } },
  { id = "y_fountain", at = "bench", need = { stone = 12, glass = 1 }, out = { "b:y_fountain", 1 } },
  { id = "y_bench", at = "bench", need = { stone = 3 }, out = { "b:y_bench", 1 } },
  { id = "y_pots", at = "bench", need = { clay = 4 }, out = { "b:y_pots", 1 } },
}
M.LEVELS = { y_pots = 3, y_gate = 4, y_garden_wall = 4, y_bench = 5, y_signpost = 5, y_deck = 6, y_planter = 7, h_stall = 8, y_street_lamp = 9,
  y_canopy = 10, y_buffer = 11, h_cottage = 12, y_water_tank = 13, y_fountain = 15, h_workshop = 16, h_tower = 18, h_greenhouse = 20, h_garage = 22 }

-- ---- GAME PROPS (the game's own objects by catalog ref; cut from the player's cache at run time) --------------------------------
-- { ref, level, chip, size class (cost), scale?, solid?, walk? }; w / d / h = the catalog box x scale (a first guess)
local S = { s = { plank = 1 }, m = { plank = 2, wood = 1 }, l = { plank = 4, wood = 2, metal = 1 }, x = { plank = 6, stone = 4, metal = 2 },
  st = { stone = 3 }, sx = { stone = 8, glass = 1 }, me = { metal = 2 }, gl = { metal = 1, glass = 1 }, pl = { clay = 2, berry = 1 }, fa = { plank = 2, fibre = 2 } }
M.GAME = {
  -- LV 2-5: crates, drums, small furniture
  { "outskirt.drum_green", 2, "DECOR", "me", w = 13, d = 13, h = 11 },
  { "pyrite.crate_stack_a", 2, "DECOR", "m", w = 22, d = 21, h = 23 },
  { "furnish.potted_plant", 2, "DECOR", "pl", w = 11, d = 11, h = 16 },
  { "pyrite.barrel_group", 3, "DECOR", "me", w = 24, d = 17, h = 10 },
  { "outskirt.drums_green_pair", 3, "DECOR", "me", w = 19, d = 16, h = 11 },
  { "phenac.planter_round", 3, "DECOR", "pl", w = 26, d = 26, h = 11 },
  { "interiors.chair_wood", 3, "FURNITURE", "s", w = 7, d = 7, h = 11 },
  { "interiors.side_table", 3, "FURNITURE", "s", w = 8, d = 8, h = 10 },
  { "pyrite.crates_red_teal", 4, "DECOR", "m", w = 25, d = 27, h = 23 },
  { "outskirt.wagon_wheel", 4, "DECOR", "m", w = 21, d = 5, h = 21, solid = false },
  { "agate.stump", 4, "DECOR", "s", w = 17, d = 15, h = 34 },
  { "furnish.trash_bin", 4, "DECOR", "me", w = 14, d = 15, h = 9 },
  { "signage.chalkboard", 4, "DECOR", "s", w = 17, d = 3, h = 22 },
  { "pyrite.crate_stack_barrel", 5, "DECOR", "l", w = 33, d = 37, h = 24 },
  { "outskirt.drums_green_trio", 5, "DECOR", "me", w = 31, d = 24, h = 11 },
  { "lights.barrel_lantern", 5, "LIGHTING", "gl", w = 9, d = 9, h = 19, light = true },
  { "interiors.bar_stool", 5, "FURNITURE", "s", w = 4, d = 4, h = 7 },
  { "interiors.vase_red", 5, "DECOR", "pl", w = 6, d = 6, h = 7 },
  { "interiors.vase_green", 5, "DECOR", "pl", w = 6, d = 6, h = 7 },
  -- LV 6-10
  { "lights.lamp_stand", 6, "LIGHTING", "gl", w = 5, d = 7, h = 17, light = true },
  { "agate.plank_square", 6, "FLOORS", "m", w = 37, d = 37, h = 4, solid = false, walk = "flat", layer = "floor" },
  { "furnish.bonsai", 6, "DECOR", "pl", w = 11, d = 12, h = 13 },
  { "interiors.armchair", 6, "FURNITURE", "fa", w = 9, d = 9, h = 13 },
  { "pyrite.crates_barrel", 7, "DECOR", "l", w = 36, d = 35, h = 23 },
  { "under.crates_barrels", 7, "DECOR", "l", w = 31, d = 40, h = 23 },
  { "under.barrels_pair", 7, "DECOR", "me", w = 14, d = 12, h = 10 },
  { "interiors.table_stools", 7, "FURNITURE", "l", w = 31, d = 26, h = 13 },
  { "outskirt.fence_corner", 8, "WALLS", "m", w = 50, d = 5, h = 50 },
  { "pyrite.barrel_sheet", 8, "DECOR", "me", w = 16, d = 12, h = 14 },
  { "interiors.dresser", 8, "FURNITURE", "l", w = 9, d = 20, h = 21 },
  { "interiors.fridge", 8, "FURNITURE", "me", w = 9, d = 9, h = 18 },
  { "snagem.scrap_seat", 8, "FURNITURE", "me", w = 11, d = 12, h = 4, walk = "flat" }, -- (3 tall: under the 5 step, so Wes stands on it)
  { "outskirt.crate_wheel", 9, "DECOR", "l", w = 56, d = 37, h = 43, scale = 0.7 },
  { "signage.signpost", 9, "DECOR", "m", w = 43, d = 38, h = 52, scale = 0.7, boxes = "post" },
  { "furnish.under_drums", 9, "DECOR", "me", w = 15, d = 20, h = 14 },
  { "interiors.locker", 9, "FURNITURE", "me", w = 8, d = 29, h = 22 },
  { "phenac.palm_planter", 10, "DECOR", "pl", w = 46, d = 44, h = 61, boxes = "trunk" },
  { "interiors.bed_teal", 10, "FURNITURE", "fa", w = 41, d = 30, h = 10 },
  { "furnish.wardrobe", 10, "FURNITURE", "l", w = 16, d = 8, h = 18 },
  -- LV 11-20: the big town pieces
  { "lights.street_lamp", 11, "LIGHTING", "gl", w = 14, d = 3, h = 74, scale = 0.6, light = true, boxes = "post" },
  { "outskirt.generator_slab", 11, "DECOR", "x", w = 58, d = 27, h = 20, scale = 0.7 },
  { "furnish.mart_shelf_wood", 11, "FURNITURE", "l", w = 45, d = 17, h = 25 },
  { "agate.deck_a", 12, "FLOORS", "l", w = 54, d = 86, h = 2, solid = false, walk = "flat", layer = "floor", scale = 0.6 },
  { "furnish.pc_terminal", 13, "DECOR", "x", w = 19, d = 19, h = 12 },
  { "realgam.planter_box", 13, "DECOR", "sx", w = 40, d = 34, h = 27, scale = 0.6 },
  { "outskirt.crate_weathered_a", 14, "DECOR", "x", w = 63, d = 56, h = 34, scale = 0.6 },
  { "pyrite.crate_pair", 14, "DECOR", "x", w = 68, d = 79, h = 23, scale = 0.5 },
  { "phenac.palm", 16, "DECOR", "pl", w = 46, d = 44, h = 54, boxes = "trunk" },
  { "pyrite.water_tank", 18, "DECOR", "x", w = 112, d = 112, h = 73, scale = 0.42 },
  { "phenac.fountain", 20, "DECOR", "sx", w = 87, d = 86, h = 32, scale = 0.55 },
}

-- the game-prop rows (built once): id "g_<theme>_<name>", the catalog ref as the piece, the scale; boxes "post" / "trunk" = a
-- thin collider in the middle (a lamp post, a palm's trunk: the crown / arms do not block)
local function gameRows()
  local out, rec, lv = {}, {}, {}
  for _, g in ipairs(M.GAME) do
    local ref, L, chip, cls = g[1], g[2], g[3], g[4]
    local theme, name = ref:match("^([%w_]+)%.([%w_]+)$")
    local id = "g_" .. theme .. "_" .. name
    local sc = g.scale or 1
    local w, d, h = math.max(3, (g.w or 10) * sc), math.max(3, (g.d or 10) * sc), math.max(2, (g.h or 10) * sc)
    local bd = { id = id, name = name:upper():gsub("_", " "), piece = ref, scale = sc, w = w, d = d, h = h, grid = 8, layer = g.layer or "object",
      solid = g.solid ~= false, walk = g.walk, light = g.light, cat = chip, game = true, b13 = true, gameBoxes = g.boxes }
    if g.boxes == "post" or g.boxes == "trunk" then local r = (g.boxes == "post") and 1.6 or 3.0; bd.boxes = { { -r, 0, -r, r, h, r } } end
    out[#out + 1] = bd
    rec[#rec + 1] = { id = id, at = "bench", need = S[cls] or S.m, out = { "b:" .. id, 1 }, game = true }
    lv[id] = L
  end
  return out, rec, lv
end
M.GAME_BUILDS, M.GAME_RECIPES, M.GAME_LEVELS = gameRows()

-- the menus' chip for a build id (BUILD-13 pieces and props); nil = not this round's
function M.catOf(id, D)
  local bd = D and D.BUILD[id]
  return bd and bd.b13 and bd.cat or nil
end

function M.extend(D)
  local function addB(b) if not D.BUILD[b.id] then D.BUILDS[#D.BUILDS + 1] = b; b.ix = #D.BUILDS; D.BUILD[b.id] = b end end
  local function addR(r) if not D.RECIPE[r.id] then D.RECIPES[#D.RECIPES + 1] = r; r.ix = #D.RECIPES; D.RECIPE[r.id] = r end end
  for _, b in ipairs(M.BUILDS) do addB(b) end
  for _, b in ipairs(M.GAME_BUILDS) do addB(b) end
  for _, r in ipairs(M.RECIPES) do addR(r) end
  for _, r in ipairs(M.GAME_RECIPES) do addR(r) end
  for k, v in pairs(M.LEVELS) do D.RECIPE_LVL[k] = v end
  for k, v in pairs(M.GAME_LEVELS) do D.RECIPE_LVL[k] = v end
  if D.POWER and D.POWER.use then D.POWER.use.y_street_lamp = 2; D.POWER.priority.y_street_lamp = 3 end -- (a lamp draws power like the LANTERN POST)
  D.B13 = M
  return D
end

return M
