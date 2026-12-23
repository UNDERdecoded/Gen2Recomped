-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS round 2 (BUILD r2, COLOSSEUM_PLUS.md 43.14-43.18): the tables round 2 adds or changes, applied onto
-- OutpostData at load (its last line). Pure.
--   * TOOLS as real items: AXE / PICKAXE / SHOVEL / SICKLE x the tiers STONE -> IRON -> STEEL -> DIAMOND -> EMERALD ->
--     STARMETAL (user: "stone, iron, steel, diamond, emerald etc"); a tool = `t:<kind>_<tier>` with DURABILITY (swings) and a
--     REPAIR at the bench; round 1's axe / pick / axe2 / pick2 become axe_stone / pickaxe_stone / axe_iron / pickaxe_iron
--   * STEEL BAR in the furnace; DIAMOND / EMERALD / STARSHARD veins on the roads (a pickaxe of a high enough tier)
--   * LEVEL GATING on (every recipe's unlock level), MISSIONS, the blueprint tokens

local X = {}

function X.extend(M)
  -- ---- materials -----------------------------------------------------------------------------------------------------
  local keep = {}
  for _, m in ipairs(M.MATS) do if m.id ~= "sunstone" and m.id ~= "verdite" then keep[#keep + 1] = m end end
  local function addMat(id, name, tier, desc) keep[#keep + 1] = { id = id, name = name, tier = tier, desc = desc } end
  addMat("diamond", "DIAMOND", 3, "A clear, hard crystal from deep veins. Diamond tool heads.")
  addMat("emerald", "EMERALD", 3, "A green crystal from deep veins. Emerald tool heads.")
  addMat("token", "BLUEPRINT TOKEN", 3, "Earned from missions. Unlocks blueprints early.")
  M.MATS = keep
  M.MAT = {}
  for i, m in ipairs(M.MATS) do m.ix = i; M.MAT[m.id] = m end

  -- ---- tool tiers and kinds ------------------------------------------------------------------------------------------
  -- swings = the share of a node's hits one swing of it counts for the reverse (hits per swing = 1 / swings); cycle = s a
  -- swing takes; bonus = + units a hit; rare = a rare drop's chance a hit; dur = swings before it needs a repair; lvl =
  -- the builder level of its recipe; mines = the vein tier it breaks; head = its colour; need = the head's materials
  M.TOOL_TIERS = {
    { id = "stone", name = "STONE", swings = 1.0, cycle = 0.75, bonus = 0, rare = 0.00, dur = 60, lvl = 1, mines = 1, head = "#8a8378", need = { stone = 3 } },
    { id = "iron", name = "IRON", swings = 0.8, cycle = 0.65, bonus = 1, rare = 0.02, dur = 150, lvl = 6, mines = 2, head = "#4a4e54", need = { metal = 3 } },
    { id = "steel", name = "STEEL", swings = 0.65, cycle = 0.55, bonus = 1, rare = 0.04, dur = 300, lvl = 12, mines = 2, head = "#b8c4cc", need = { steel = 3 } },
    { id = "diamond", name = "DIAMOND", swings = 0.5, cycle = 0.48, bonus = 2, rare = 0.07, dur = 500, lvl = 20, mines = 3, head = "#bfe8f0", need = { steel = 1, diamond = 3 } },
    { id = "emerald", name = "EMERALD", swings = 0.4, cycle = 0.42, bonus = 2, rare = 0.10, dur = 800, lvl = 28, mines = 3, head = "#3fb070", need = { steel = 1, emerald = 3 } },
    { id = "starmetal", name = "STARMETAL", swings = 0.3, cycle = 0.36, bonus = 3, rare = 0.15, dur = 1400, lvl = 36, mines = 4, head = "#c9a2e8", need = { steel = 2, starshard = 4, emerald = 1 } },
  }
  M.TOOL_TIER = {}
  for i, t in ipairs(M.TOOL_TIERS) do t.ix = i; M.TOOL_TIER[t.id] = t end
  M.TOOL_KINDS = {
    axe = { name = "AXE", nodes = { "tree" }, handle = { wood = 2 } },
    pickaxe = { name = "PICKAXE", nodes = { "ore", "boulders", "diamond_vein", "emerald_vein", "star_vein" }, handle = { wood = 2 } },
    shovel = { name = "SHOVEL", nodes = { "clay", "sand" }, handle = { wood = 2 } },
    sickle = { name = "SICKLE", nodes = { "scrub" }, handle = { wood = 1, rope = 1 } },
  }
  M.TOOL_KIND_ORDER = { "axe", "pickaxe", "shovel", "sickle" }
  M.KIND_OF_NODE = {}
  for k, v in pairs(M.TOOL_KINDS) do for _, n in ipairs(v.nodes) do M.KIND_OF_NODE[n] = k end end
  -- every tool: TOOLS (the menu / bag rows) and its recipe
  M.TOOLS, M.TOOL = {}, {}
  M.LEGACY_TOOL = { axe = "axe_stone", pick = "pickaxe_stone", axe2 = "axe_iron", pick2 = "pickaxe_iron" }
  local recipes = {}
  for _, r in ipairs(M.RECIPES) do if not M.LEGACY_TOOL[r.id] then recipes[#recipes + 1] = r end end
  for _, kind in ipairs(M.TOOL_KIND_ORDER) do
    local kd = M.TOOL_KINDS[kind]
    for _, t in ipairs(M.TOOL_TIERS) do
      local id = kind .. "_" .. t.id
      local tool = { id = id, kind = kind, tier = t.ix, tierId = t.id, name = t.name .. " " .. kd.name, for_ = kd.nodes, dur = t.dur, model = "outbuild2.tool_" .. id }
      M.TOOLS[#M.TOOLS + 1] = tool
      M.TOOL[id] = tool
      local need = {}
      for k, v in pairs(t.need) do need[k] = v end
      for k, v in pairs(kd.handle) do need[k] = (need[k] or 0) + v end
      recipes[#recipes + 1] = { id = id, at = "bench", need = need, out = { "t:" .. id, 1 }, tool = true }
    end
  end
  -- the furnace makes STEEL (iron + charcoal)
  recipes[#recipes + 1] = { id = "smelt_steel", at = "furnace", need = { metal = 2, coal = 1 }, fuel = 1, out = { "steel", 1 }, secs = 60 }
  M.MACHINES.furnace.recipes[#M.MACHINES.furnace.recipes + 1] = "smelt_steel"
  M.RECIPES = recipes
  M.RECIPE = {}
  for i, r in ipairs(M.RECIPES) do r.ix = i; M.RECIPE[r.id] = r end
  -- the repair: half the head's materials (rounded up), at the bench
  function M.repairCost(toolId)
    local tool = M.TOOL[toolId]
    local t = tool and M.TOOL_TIERS[tool.tier]
    if not t then return nil end
    local need = {}
    for k, v in pairs(t.need) do need[k] = math.ceil(v / 2) end
    return need
  end

  -- ---- the rare veins (nodes) and the rare drops -------------------------------------------------------------------------
  M.NODES.diamond_vein = { title = "DIAMOND VEIN", piece = "outbuild2.diamond_vein", spent = "desert.rock_shards", gives = { diamond = { 1, 1 } }, bonus = { stone = 0.6 },
    hits = 5, regrow = 1800, help = { types = { "ROCK", "STEEL", "GROUND" } }, verb = "MINE", sound = "rock", r = 13, needsTool = "pickaxe", mines = 2 }
  M.NODES.emerald_vein = { title = "EMERALD VEIN", piece = "outbuild2.emerald_vein", spent = "desert.rock_shards", gives = { emerald = { 1, 1 } }, bonus = { stone = 0.6 },
    hits = 5, regrow = 1800, help = { types = { "ROCK", "STEEL", "GRASS" } }, verb = "MINE", sound = "rock", r = 13, needsTool = "pickaxe", mines = 3 }
  M.NODES.star_vein = { title = "STAR VEIN", piece = "outbuild2.star_vein", spent = "desert.rock_shards", gives = { starshard = { 1, 1 } },
    hits = 6, regrow = 3600, help = { types = { "STEEL", "PSYCHIC" } }, verb = "MINE", sound = "rock", r = 14, needsTool = "pickaxe", mines = 4 }
  M.NODES.ore.needsTool = "pickaxe"
  M.NODES.ore.mines = 1
  -- a rare drop a tier's `rare` chance gives (per node kind)
  M.RARE = { tree = "berry", scrub = "berry", ore = "diamond", boulders = "emerald", clay = "sand", sand = "glass", diamond_vein = "diamond", emerald_vein = "emerald", star_vein = "starshard" }
  -- the veins in the gathering grounds (one or two a road; deeper ones on R3)
  local function addKinds(room, gid, kinds)
    for _, g in ipairs(M.GROUNDS[room] or {}) do if g.id == gid then for _, k in ipairs(kinds) do g.kinds[#g.kinds + 1] = k end end end
  end
  addKinds("plus:road_r1", "r1a", { "diamond_vein" })
  addKinds("plus:road_r1", "r1b", { "diamond_vein", "emerald_vein" })
  addKinds("plus:road_r2", "r2b", { "diamond_vein" })
  addKinds("plus:road_r3", "r3a", { "emerald_vein", "diamond_vein" })
  addKinds("plus:road_r3", "r3b", { "star_vein", "emerald_vein" })
  M.VEINS = { diamond_vein = M.NODES.diamond_vein, emerald_vein = M.NODES.emerald_vein, star_vein = M.NODES.star_vein }

  -- ---- level gating on (round 2), the tools' levels ------------------------------------------------------------------
  M.XP.GATE = true
  for _, t in ipairs(M.TOOLS) do M.RECIPE_LVL[t.id] = M.TOOL_TIERS[t.tier].lvl end
  M.RECIPE_LVL.smelt_steel = 12
  for k in pairs(M.LEGACY_TOOL) do M.RECIPE_LVL[k] = nil end
  M.RECIPE_LVL.kiln_brick = 7
  -- a blueprint TOKEN unlocks a recipe up to TOKEN_REACH levels early (the UNLOCK menu)
  M.TOKEN_REACH = 5
  return M
end

return X
