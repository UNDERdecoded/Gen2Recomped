-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- OUTPOST-CRAFT-1 (tag "-- ocraft1"). User 2026-12-29: "they should be able to make poker balls with gathered resources
-- and items and other things like that as well maybe TMS maybe some special key items and summoning books etc."
--
-- SUPPLIES: WORKBENCH recipes whose product is a real item of the player's own BAG, not a building piece.
--   * ids in a recipe's need / out: "i:<n>" = the disc's item number n (FieldShop's st.bag), "k:<key>" = one of our own KEY
--     ITEMS (a + item row, plus/items/PlusItems: owned = the + flag items.has_<key>), else OutpostState's own ids.
--     Item names and prices are never written here: they are read from the player's disc data while the game runs.
--   * POKe BALLS, MEDICINE, FIELD and BATTLE items; TMs (a BLANK DISC recorded again with a TM the player has already held
--     once: G.scanTms keeps that list in the + var ocraft.tms); our KEY ITEMS (made once, kept for ever):
--       FIELD WORKBENCH    bench recipes and repairs anywhere on a road (OutpostMenu.atBench)
--       FORAGE SATCHEL     +1 of a node's own materials per hit (OutpostState.hit)
--       LURE CHARM         used from the bag: wild POKeMON appear more often, on / off (PlusBattle.roll)
--       TUNED COIL         the DOWSING MCHN reaches twice as far (Research.ping)
--   * no MASTER / SAFARI BALL, no story key item, nothing a gate asks for.
--   * BALANCE: G.WORTH = what a unit of a material counts for in money; what a recipe eats is worth at least what its
--     product sells for (tests/colosseum_ocraft1_test.lua checks every recipe against the real prices).
--   * SAFE: G.craft checks everything first (a full pocket refuses BEFORE anything is taken), then takes and gives in one
--     step with the + record marked changed, then asks for ONE save - the shop's save writes the bag and the + record
--     together (PlusSaveRules), so a quit at any moment keeps both sides or neither.
-- Pure but for the session lookups (G.testShop / G.testStore stand in for them in the tests). The menu: OutpostGoodsMenu1.
-- Hooks: OutpostData's "-- ocraft1" line (G.registerOutpost), PlusBoot newSession's "-- ocraft1" line (G.install).

local G = {}
G.VAR_TMS = "ocraft.tms"
G.FLAG_LURE = "ocraft.lure"
G.LURE_RATE = 1.5
G.COIL_RANGE = 2
G.STACK = 999
G.stats = { crafts = 0, items = 0, refused = 0, tms = 0, satchel = 0, lured = 0, installs = 0 }

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil

-- ---- the tables --------------------------------------------------------------------------------------------------------------
-- a unit's worth in money (materials can't be sold; this is only the yardstick of the balance rule)
G.WORTH = { wood = 10, fibre = 8, stone = 8, clay = 8, sand = 8, gravel = 8, ore = 15, berry = 20, coal = 12, rope = 25,
  plank = 6, brick = 15, metal = 45, glass = 40, steel = 110, diamond = 500, emerald = 600, starshard = 900, disc_blank = 412 }

G.CATS = { "POKe BALLS", "MEDICINE", "FIELD", "BATTLE", "HELD ITEMS", "TMS", "TOMES", "KEY ITEMS" }

G.DISC = { id = "disc_blank", name = "BLANK DISC", tier = 3, desc = "A pressed metal disc under glass. Record a TM you have held before on it." }

-- { id, item, n made, builder level, cat, need, icon { kind, colour, colour }, what it does (our words) }
local function R(id, item, n, lvl, cat, need, icon, desc) return { id = id, item = item, n = n, lvl = lvl, goods = cat, need = need, icon = icon, desc = desc } end
G.ITEMS = {
  -- POKe BALLS (never the MASTER BALL or the SAFARI BALL)
  R("ball_poke", 4, 2, 4, "POKe BALLS", { metal = 3, coal = 2, berry = 3 }, { "ball", "#dd3a30", "#f2f2f2" }, "The everyday ball. An iron shell, a berry-wax seal."),
  R("ball_premier", 12, 2, 6, "POKe BALLS", { metal = 2, glass = 2, sand = 4 }, { "ball", "#f6f6f6", "#e6e6ea", "#d04038" }, "Works like the everyday ball. Made to look good."),
  R("ball_great", 3, 2, 8, "POKe BALLS", { ["i:4"] = 2, metal = 4, glass = 4, berry = 3 }, { "ball", "#3a78d0", "#f2f2f2", "#d84038" }, "Two everyday balls rebuilt with a better catch."),
  R("ball_net", 6, 1, 10, "POKe BALLS", { rope = 8, metal = 4, glass = 3 }, { "ball", "#2f9c9c", "#dfeeee", "#20343c" }, "Rope mesh inside: best on WATER and BUG POKeMON."),
  R("ball_nest", 8, 1, 10, "POKe BALLS", { fibre = 20, wood = 10, berry = 8, metal = 2 }, { "ball", "#5f9a3a", "#e8dcae", "#c8a24a" }, "Lined with scrub fibre: best on low-level POKeMON."),
  R("ball_dive", 7, 1, 12, "POKe BALLS", { glass = 8, metal = 4, clay = 2 }, { "ball", "#3f8fd8", "#d8ecf8", "#1f4f88" }, "Thick glass, sealed with clay: made for deep water."),
  R("ball_ultra", 2, 1, 14, "POKe BALLS", { ["i:3"] = 1, steel = 2, glass = 2 }, { "ball", "#2c2c30", "#f2f2f2", "#e8c030" }, "A steel rebuild of the ball below it. Catches very well."),
  R("ball_repeat", 9, 1, 16, "POKe BALLS", { metal = 6, coal = 10, rope = 5 }, { "ball", "#d8582c", "#f2f2f2", "#26262a" }, "Best on a kind of POKeMON you have caught before."),
  R("ball_timer", 10, 1, 16, "POKe BALLS", { steel = 2, glass = 4, sand = 15 }, { "ball", "#f2f2f2", "#f2f2f2", "#c83028" }, "Sand runs inside it: better the longer the battle lasts."),
  R("ball_luxury", 11, 1, 22, "POKe BALLS", { ["i:12"] = 1, diamond = 1 }, { "ball", "#26262c", "#3a3a42", "#d8a83a" }, "Trimmed with a cut gem. A POKeMON caught in it grows fond of you faster."),
  -- MEDICINE
  R("med_antidote", 14, 1, 2, "MEDICINE", { berry = 2, fibre = 2 }, { "spray", "#c8a83a" }, "Cures poison."),
  R("med_potion", 13, 1, 2, "MEDICINE", { berry = 6, fibre = 4 }, { "spray", "#8a5ac8" }, "Heals a little HP."),
  R("med_paralyze", 18, 1, 3, "MEDICINE", { berry = 4, fibre = 3 }, { "spray", "#d8c040" }, "Cures paralysis."),
  R("med_awakening", 17, 1, 3, "MEDICINE", { berry = 5, sand = 4 }, { "spray", "#7a9ad8" }, "Wakes a sleeping POKeMON."),
  R("med_burn", 15, 1, 3, "MEDICINE", { berry = 4, clay = 6 }, { "spray", "#d8683a" }, "Cures a burn with cool clay."),
  R("med_ice", 16, 1, 4, "MEDICINE", { berry = 4, coal = 4 }, { "spray", "#7ad0e0" }, "Thaws a frozen POKeMON."),
  R("med_super", 22, 1, 8, "MEDICINE", { ["i:13"] = 1, berry = 8, glass = 1 }, { "spray", "#d07038" }, "Heals more HP. Made from the plain one."),
  R("med_full_heal", 23, 1, 12, "MEDICINE", { berry = 10, glass = 2, fibre = 3 }, { "spray", "#e0c840" }, "Cures every status problem."),
  R("med_hyper", 21, 1, 14, "MEDICINE", { ["i:22"] = 1, berry = 10, glass = 2 }, { "spray", "#e05a9a" }, "Heals a lot of HP. Made from the one before it."),
  R("med_revive", 24, 1, 18, "MEDICINE", { berry = 18, diamond = 1 }, { "gem", "#e8c040" }, "Brings a fainted POKeMON back with half its HP."),
  R("med_ether", 34, 1, 20, "MEDICINE", { berry = 16, glass = 4, steel = 2 }, { "spray", "#4aa8a0" }, "Restores some PP of one move."),
  R("med_max", 20, 1, 26, "MEDICINE", { ["i:21"] = 1, emerald = 1, berry = 5 }, { "spray", "#3a78d0" }, "Heals all HP."),
  R("med_restore", 19, 1, 32, "MEDICINE", { ["i:20"] = 1, ["i:23"] = 1, berry = 4 }, { "spray", "#38a858" }, "Heals all HP and every status problem."),
  -- FIELD
  R("fld_repel", 86, 1, 5, "FIELD", { fibre = 8, berry = 4, coal = 3 }, { "spray", "#5a9a50" }, "Keeps weak wild POKeMON away for a while."),
  R("fld_rope", 85, 1, 6, "FIELD", { rope = 10, metal = 1 }, { "rope", "#c8a868" }, "Gets you out of a cave at once."),
  R("fld_super_repel", 83, 1, 10, "FIELD", { ["i:86"] = 1, berry = 4 }, { "spray", "#6a78c8" }, "Keeps weak wild POKeMON away for longer."),
  R("fld_max_repel", 84, 1, 16, "FIELD", { ["i:83"] = 1, berry = 4, fibre = 4 }, { "spray", "#d0a030" }, "Keeps weak wild POKeMON away the longest."),
  -- BATTLE
  R("btl_attack", 75, 1, 9, "BATTLE", { berry = 8, metal = 1, coal = 4 }, { "vial", "#d84838" }, "Raises ATTACK for one battle."),
  R("btl_defend", 76, 1, 9, "BATTLE", { berry = 8, stone = 8, metal = 2 }, { "vial", "#4878c8" }, "Raises DEFENSE for one battle."),
  R("btl_speed", 77, 1, 9, "BATTLE", { berry = 7, fibre = 5 }, { "vial", "#48b0c0" }, "Raises SPEED for one battle."),
  R("btl_special", 79, 1, 9, "BATTLE", { berry = 7, glass = 1 }, { "vial", "#8858c0" }, "Raises SP. ATK for one battle."),
  R("btl_accuracy", 78, 1, 15, "BATTLE", { berry = 10, glass = 5, sand = 10 }, { "vial", "#d8b838" }, "Raises ACCURACY for one battle."),
  R("btl_dire", 74, 1, 15, "BATTLE", { berry = 9, metal = 2, coal = 5 }, { "vial", "#e08030" }, "Critical hits land more often for one battle."),
  R("btl_guard", 73, 1, 15, "BATTLE", { berry = 8, glass = 3, clay = 10 }, { "vial", "#58a878" }, "Stops the other side lowering your stats for a while."),
}

for _, t in ipairs(require("src.colosseum.plus.outpost.OutpostMore1").ITEMS) do G.ITEMS[#G.ITEMS + 1] = R(t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8]) end -- outunlock1: more supplies, levels 11-40

-- our own KEY ITEMS (+ item rows; made once, never used up). gate = a + flag the item needs first
G.KEYS = {
  { key = "gather_satchel", row = 0x7E18, name = "FORAGE SATCHEL", lvl = 22, need = { fibre = 60, rope = 12, steel = 4, emerald = 2 }, icon = { "satchel", "#b0803c" },
    desc = "Gathering gives one more of each main material per hit, for as long as you own it." },
  { key = "field_bench", row = 0x7E19, name = "FIELD WORKBENCH", lvl = 25, need = { plank = 30, steel = 8, rope = 8, diamond = 1 }, icon = { "bench", "#a87848" },
    desc = "A folding workbench. Craft and repair anywhere on a road, with no WORKBENCH near." },
  { key = "lure_charm", row = 0x7E1A, name = "LURE CHARM", lvl = 28, need = { berry = 40, glass = 6, rope = 4, emerald = 3 }, icon = { "charm", "#e070a0" },
    desc = "Use it from KEY ITEMS: wild POKeMON come more often. Use it again to stop." },
  { key = "tuned_coil", row = 0x7E1B, name = "TUNED COIL", lvl = 31, need = { steel = 8, glass = 8, diamond = 3, emerald = 3 }, icon = { "coil", "#58c890" }, gate = "research.dowser", gateName = "THE DOWSING MCHN",
    desc = "Fits the DOWSING MCHN: it picks up buried items from twice as far." },
}
for _, k in ipairs(require("src.colosseum.plus.glide.GlideData1").KEYS) do G.KEYS[#G.KEYS + 1] = k end -- glide1: the four gliders
G.KEY = {}
for _, k in ipairs(G.KEYS) do G.KEY[k.key] = k end
G.BY_ITEM = {}
for _, r in ipairs(G.ITEMS) do G.BY_ITEM[r.item] = r end

-- TMs: the disc + gems by the TM's own price + an ingredient by its move's type (type numbers: the game's)
G.TM_FIRST, G.TM_LAST, G.DISC_LVL = 289, 338, 16
G.TM_TYPE = { [0] = { "plank", 40 }, [1] = { "wood", 24 }, [2] = { "rope", 10 }, [3] = { "berry", 12 }, [4] = { "clay", 30 }, [5] = { "stone", 30 },
  [6] = { "fibre", 30 }, [7] = { "coal", 20 }, [8] = { "steel", 3 }, [10] = { "coal", 20 }, [11] = { "glass", 6 }, [12] = { "fibre", 30 },
  [13] = { "metal", 6 }, [14] = { "glass", 6 }, [15] = { "glass", 6 }, [16] = { "emerald", 1 }, [17] = { "coal", 20 } }
G.TM_GEM_MIN = 2
function G.tmNeed(price, ty)
  local t = G.TM_TYPE[ty or 0] or G.TM_TYPE[0]
  local left = (price or 0) / 2 - G.WORTH.disc_blank - G.WORTH[t[1]] * t[2]
  local need = { disc_blank = 1, diamond = max(G.TM_GEM_MIN, ceil(left / G.WORTH.diamond)) }
  need[t[1]] = (need[t[1]] or 0) + t[2]
  return need
end

-- ---- ids ----------------------------------------------------------------------------------------------------------------------
function G.itemOf(id) return type(id) == "string" and id:sub(1, 2) == "i:" and tonumber(id:sub(3)) or nil end
function G.keyOf(id) return type(id) == "string" and id:sub(1, 2) == "k:" and G.KEY[id:sub(3)] or nil end
-- a recipe that touches the bag or gives a key item
function G.special(r)
  if not (r and r.out) then return false end
  if G.itemOf(r.out[1]) or G.keyOf(r.out[1]) then return true end
  for id in pairs(r.need or {}) do if G.itemOf(id) then return true end end
  return false
end
-- made once only (a tool, a bag upgrade, a key item)
function G.once(r) local p = r and r.out and r.out[1]:sub(1, 2); return p == "t:" or p == "u:" or p == "k:" end

-- ---- the session's bag and + store ----------------------------------------------------------------------------------------------
G.testShop, G.testStore, G.testField = nil, nil, nil
function G.session() local B = package.loaded["src.colosseum.plus.PlusBoot"]; return B and B.active end
function G.field() if G.testField then return G.testField end; local s = G.session(); local ok, f = pcall(function() return s.field:field() end); return ok and f or nil end
function G.shop() if G.testShop then return G.testShop end; local f = G.field(); return f and f.scripts and f.scripts.shop or nil end
function G.store() if G.testStore then return G.testStore end; local s = G.session(); return s and s.store or nil end

function G.itemCount(id) local sh = G.shop(); return sh and sh.st and sh.st.bag and sh.st.bag[id] or 0 end
function G.hasKey(key) local st = G.store(); if not st then return false end; local ok, v = pcall(st.flag, st, "items.has_" .. key); return ok and v and true or false end
function G.itemName(id)
  local sh = G.shop()
  local ok, n = pcall(function() return sh:itemName(id) end)
  return (ok and type(n) == "string" and n ~= "") and n:upper() or ("ITEM " .. tostring(id))
end
function G.price(id) local sh = G.shop(); local ok, p = pcall(function() return sh:price(id) end); return ok and tonumber(p) or 0 end
function G.nameOf(id)
  local it, k = G.itemOf(id), G.keyOf(id)
  if it then return G.itemName(it) end
  return k and k.name or nil
end

-- the pocket that has no room for `item` -> its name, its size (nil = there is room)
G.POCKET = { "POKe BALLS", "ITEMS", "BERRIES", "TMS" } -- (the item table's pocket byte)
function G.pocketFull(item)
  local sh = G.shop()
  if not sh then return nil end
  local ok, full, p, c = pcall(function() return require("src.colosseum.plus.bag.BagUpgrade").full(sh, item) end)
  if ok and full then return G.POCKET[p] or "BAG", c end
  return nil
end

-- ---- TMs the player has held ------------------------------------------------------------------------------------------------------
function G.isTm(id) return type(id) == "number" and id >= G.TM_FIRST and id <= G.TM_LAST end
function G.tms()
  local st, set = G.store(), {}
  local ok, v = pcall(function() return st:var(G.VAR_TMS) end)
  for n in tostring(ok and v or ""):gmatch("%d+") do n = tonumber(n); if G.isTm(n) then set[n] = true end end
  return set
end
function G.noteTms(list)
  local st = G.store()
  if not st then return 0 end
  local set, new = G.tms(), 0
  for _, id in ipairs(list) do if G.isTm(id) and not set[id] then set[id] = true; new = new + 1 end end
  if new > 0 then
    local ids = {}
    for id in pairs(set) do ids[#ids + 1] = id end
    table.sort(ids)
    st:setVar(G.VAR_TMS, table.concat(ids, ",")); st.dirty = true
    G.stats.tms = G.stats.tms + new
  end
  return new
end
-- what the bag and the PC hold now, and the gym leaders' TMs already won (an older save that used one up)
function G.scanTms()
  local sh, st, list = G.shop(), G.store(), {}
  if not st then return 0 end
  for _, box in ipairs({ sh and sh.st and sh.st.bag or {}, sh and sh.st and sh.st.pcItems or {} }) do
    for id, n in pairs(box) do if G.isTm(id) and (tonumber(n) or 0) > 0 then list[#list + 1] = id end end
  end
  pcall(function()
    local pl = require("src.colosseum.plus.items.PlusItems").placement()
    for badge, id in pairs(pl and pl.gymTms or {}) do if st:flag("items.gym_tm_" .. tostring(badge)) then list[#list + 1] = id end end
  end)
  return G.noteTms(list)
end
-- the move a TM teaches and that move's type (the player's disc data) -> move, type
function G.tmMove(id)
  local f = G.field()
  local ok, mv = pcall(function() local I = require("src.colosseum.field.Items51"); return (I.tmMove(I.dexDoc(f), id, G.shop():items().items[id])) end)
  if not (ok and mv) then return nil end
  local okT, ty = pcall(function() return require("src.colosseum.battle.BattleApp").data(f).battle.moves[mv].type end)
  return mv, okT and tonumber(ty) or nil
end
function G.tmLabel(id)
  local mv = G.tmMove(id)
  local ok, n = pcall(function() return mv and require("src.colosseum.field.Evo30").moveName(G.field(), mv) end)
  return ok and n and tostring(n):upper() or nil
end
G._tm = {}
function G.tmRecipe(id)
  local r = G._tm[id]
  if not r then
    local _, ty = G.tmMove(id)
    r = { id = "tm_" .. id, at = "bench", need = G.tmNeed(G.price(id), ty), out = { "i:" .. id, 1 }, goods = "TMS", tm = id, icon = { "disc", "#c8a030" },
      desc = "Records the TM on a BLANK DISC. It is used up when it teaches, like any TM." }
    if ty and G.price(id) > 0 then G._tm[id] = r end -- (kept once the disc data answered)
  end
  return r
end
-- the recipes of every TM held once, in number order
function G.tmRecipes()
  local out, set = {}, G.tms()
  for id = G.TM_FIRST, G.TM_LAST do if set[id] then out[#out + 1] = G.tmRecipe(id) end end
  return out
end

-- ---- registration (OutpostData; idempotent) ------------------------------------------------------------------------------------
function G.registerOutpost(D)
  if not (D and D.RECIPES and D.RECIPE and D.MAT) then return false end
  D.RECIPE_LVL = D.RECIPE_LVL or {}
  if not D.MAT[G.DISC.id] then
    local m = {}
    for k, v in pairs(G.DISC) do m[k] = v end
    D.MATS[#D.MATS + 1] = m; m.ix = #D.MATS; D.MAT[m.id] = m
  end
  local function add(id, lvl, need, out, src)
    if not D.RECIPE[id] then
      local r = { id = id, at = "bench", need = {}, out = out, goods = src.goods, icon = src.icon, desc = src.desc, gate = src.gate, gateName = src.gateName }
      for k, v in pairs(need) do r.need[k] = v end
      D.RECIPES[#D.RECIPES + 1] = r; r.ix = #D.RECIPES; D.RECIPE[id] = r
    end
    D.RECIPE_LVL[id] = lvl
  end
  for _, r in ipairs(G.ITEMS) do add(r.id, r.lvl, r.need, { "i:" .. r.item, r.n }, r) end
  add("disc_blank", G.DISC_LVL, { metal = 4, glass = 4, coal = 6 }, { "disc_blank", 1 }, { goods = "TMS", icon = { "disc", "#b8c4cc" }, desc = G.DISC.desc })
  for _, k in ipairs(G.KEYS) do add("key_" .. k.key, k.lvl, k.need, { "k:" .. k.key, 1 }, { goods = "KEY ITEMS", icon = k.icon, desc = k.desc, gate = k.gate, gateName = k.gateName }) end
  return true
end

-- ---- crafting ---------------------------------------------------------------------------------------------------------------------
local function OS() return require("src.colosseum.plus.outpost.OutpostState") end
local function OD() return require("src.colosseum.plus.outpost.OutpostData") end

-- room for the product: how many crafts' worth (0 = none), why ("pocket" | "full" | "have")
function G.room(o, r)
  local S = OS()
  local out, n = r.out[1], r.out[2] or 1
  if G.once(r) then if S.count(o, out) > 0 then return 0, "have" end; return 1 end
  local item = G.itemOf(out)
  if item and G.pocketFull(item) then return 0, "pocket" end
  local cap = item and G.STACK or (out:sub(1, 2) == "b:" and 999 or require("src.colosseum.plus.outpost.OutpostGear1").cap(o)) -- outunlock1: storage gear
  local k = floor((cap - S.count(o, out)) / n)
  if k < 1 then return 0, "full" end
  return k
end
-- how many times `r` can be made now (materials and room; not the station / level)
function G.most(o, r)
  local S = OS()
  local k = G.room(o, r)
  for id, n in pairs(r.need or {}) do k = min(k, floor(S.count(o, id) / n)) end
  return max(0, k)
end

-- make `want` of them (as many as there is material and room for) -> ok, why, made
function G.craft(o, r, at, want)
  local S = OS()
  local ok, why = S.canCraft(o, r, at)
  if not ok then G.stats.refused = G.stats.refused + 1; return false, why, 0 end
  local n = min(max(1, floor(want or 1)), G.most(o, r))
  if n < 1 then return false, "mats", 0 end
  local sh, st = G.shop(), G.store()
  local touched = false
  for id, k in pairs(r.need or {}) do -- take
    local item = G.itemOf(id)
    if item then
      local left = (sh.st.bag[item] or 0) - k * n
      sh.st.bag[item] = left > 0 and left or nil
      touched = true
    else S.add(o, id, -k * n) end
  end
  local out, made = r.out[1], (r.out[2] or 1) * n
  local item, key = G.itemOf(out), G.keyOf(out)
  if item then sh.st.bag[item] = (sh.st.bag[item] or 0) + made; touched = true -- give
  elseif key then st:setFlag("items.has_" .. key.key, true); touched = true
  else S.add(o, out, made) end
  o.stats.crafted = (o.stats.crafted or 0) + n
  if st then st.dirty = true end
  S.addXp(o, require("src.colosseum.plus.outpost.OutpostXp1").craftXp(r) * n, "craft")
  if touched and sh then pcall(sh.save, sh) end -- one save: the bag and the + record together
  G.stats.crafts = G.stats.crafts + 1
  G.stats.items = G.stats.items + (item and made or 0)
  return true, nil, n
end

-- why a recipe can't be made, in words
function G.whyText(r, why)
  if why == "bench" then return "STAND AT A WORKBENCH" end
  if why == "have" then return "YOU HAVE IT" end
  if why == "gate" then return "NEEDS " .. tostring(r.gateName) .. " FIRST" end
  if why == "full" then return "YOU CAN'T CARRY MORE" end
  if why == "tm" then return "FIND THIS TM ONCE FIRST" end
  if why == "pocket" then local p, c = G.pocketFull(G.itemOf(r.out[1])); return ("%s POCKET FULL (%s KINDS)"):format(p or "BAG", tostring(c or "?")) end
  return nil
end

-- ---- wraps (each once) ---------------------------------------------------------------------------------------------------------------
function G.wrapState(S)
  if not S or S._ocraft1 then return false end
  S._ocraft1 = true
  local oCount, oAdd, oCan, oCraft, oHit = S.count, S.add, S.canCraft, S.craft, S.hit
  S.count = function(o, id)
    local item, key = G.itemOf(id), G.keyOf(id)
    if item then return G.itemCount(item) end
    if key then return G.hasKey(key.key) and 1 or 0 end
    return oCount(o, id)
  end
  S.add = function(o, id, n)
    if G.itemOf(id) or G.keyOf(id) then error("bag and key items go through OutpostGoods1.craft", 2) end -- never half a trade
    return oAdd(o, id, n)
  end
  S.canCraft = function(o, r, at)
    if r and r.goods then
      if G.special(r) and not G.shop() then return false, "bag" end
      if r.tm and not G.tms()[r.tm] then return false, "tm" end
      if r.gate then local st = G.store(); if not (st and st:flag(r.gate)) then return false, "gate" end end
    end
    local ok, why = oCan(o, r, at)
    if not ok then return ok, why end
    if r.goods or not G.once(r) then
      local k, w = G.room(o, r)
      if k < 1 then return false, w end -- (a product that would not fit is refused before anything is taken)
    end
    return true
  end
  local oLevel, oOpen = S.recipeLevel, S.unlocked -- a TM opens with the BLANK DISC (by level or by a token spent on the disc)
  S.recipeLevel = function(r) return oLevel(r and r.tm and OD().RECIPE.disc_blank or r) end
  S.unlocked = function(o, r) return oOpen(o, r and r.tm and OD().RECIPE.disc_blank or r) end
  S.craft = function(o, r, at)
    if G.special(r) then local ok, why = G.craft(o, r, at, 1); return ok, why end
    return oCraft(o, r, at)
  end
  S.hit = function(o, id, kind, ...)
    local gains, spent = oHit(o, id, kind, ...)
    if type(gains) == "table" and G.hasKey("gather_satchel") then
      for mat in pairs(OD().NODES[kind].gives) do gains[mat] = (gains[mat] or 0) + 1; S.add(o, mat, 1) end
      G.stats.satchel = G.stats.satchel + 1
    end
    return gains, spent
  end
  return true
end

function G.wrapOutpost(OP)
  if not OP or OP._ocraft1 then return false end
  OP._ocraft1 = true
  local oName = OP.matName
  OP.matName = function(id) return G.nameOf(id) or oName(id) end
  return true
end

-- every TM that enters the bag is remembered (bought, found, given, taken out of the PC)
function G.wrapShop(Shop)
  if not Shop or Shop._ocraft1 then return false end
  Shop._ocraft1 = true
  local oAdd = Shop.add
  function Shop:add(id, n)
    if G.isTm(id) and (tonumber(n) or 0) > 0 and G.session() then pcall(G.noteTms, { id }) end
    return oAdd(self, id, n)
  end
  return true
end

function G.wrapWild(B)
  if not B or B._ocraft1 or not B.roll then return false end
  B._ocraft1 = true
  local oRoll = B.roll
  B.roll = function(state, dist, rate, ...)
    if G.lureOn() then rate = (rate or B.RATE) * G.LURE_RATE; G.stats.lured = G.stats.lured + 1 end
    return oRoll(state, dist, rate, ...)
  end
  return true
end
function G.lureOn() if not G.hasKey("lure_charm") then return false end; local st = G.store(); return st:flag(G.FLAG_LURE) and true or false end

function G.wrapDowse(Re)
  if not Re or Re._ocraft1 or not Re.ping then return false end
  Re._ocraft1 = true
  local oPing = Re.ping
  Re.ping = function(d)
    local s, t = oPing(d)
    if s == 0 and d and d <= Re.DOWSE_RANGE * G.COIL_RANGE and G.hasKey("tuned_coil") then return 1, 1.9 end -- (past the plain range: the faintest, slowest ping)
    return s, t
  end
  return true
end

-- the KEY ITEMS rows (PlusItems' own way) and the LURE CHARM's use
function G.wrapItems(PI, I51)
  if PI and not PI._ocraft1 then
    PI._ocraft1 = true
    for _, k in ipairs(G.KEYS) do
      if not PI.ROWS[k.row] and not PI.BY_KEY[k.key] then local r = { key = k.key, id = k.row }; PI.ROWS[k.row] = r; PI.BY_KEY[k.key] = r end
    end
  end
  if I51 and I51.ext and not I51._ocraft1 then
    I51._ocraft1 = true
    table.insert(I51.ext, 1, { use = function(bag, id)
      local r = PI and PI.ROWS[id]
      local k = r and G.KEY[r.key]
      if not k then return nil end
      if k.key == "lure_charm" then
        local st = G.store()
        local on = not st:flag(G.FLAG_LURE)
        st:setFlag(G.FLAG_LURE, on); st.dirty = true
        bag:say(on and "The LURE CHARM rings softly. Wild POKeMON will come more often." or "The LURE CHARM falls silent.")
      else bag:say(require("src.colosseum.plus.glide.GlideData1").use(G.store(), k.key) or k.desc) end -- glide1: a glider is taken up
      return true
    end })
  end
  return true
end

function G.install()
  G.stats.installs = G.stats.installs + 1
  G._tm = {}
  pcall(function() G.registerOutpost(OD()) end)
  pcall(function() G.wrapState(OS()) end)
  pcall(function() G.wrapOutpost(require("src.colosseum.plus.outpost.Outpost")) end)
  pcall(function() G.wrapShop(require("src.colosseum.field.FieldShop")) end)
  pcall(function() G.wrapWild(require("src.colosseum.plus.PlusBattle")) end)
  pcall(function() G.wrapDowse(require("src.colosseum.plus.research.Research")) end)
  pcall(function() G.wrapItems(require("src.colosseum.plus.items.PlusItems"), require("src.colosseum.field.Items51")) end)
  pcall(function() require("src.colosseum.plus.outpost.OutpostGear1").install() end) -- outunlock1: wards and lures
  pcall(function() require("src.colosseum.plus.outpost.OutpostGoodsMenu1").install() end)
  return true
end

return G
