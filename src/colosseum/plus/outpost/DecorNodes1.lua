-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-RES-1 (-- cpres1; user 2026-12-28: "almost every rock tree etc should be mineable ... more shrubs for scrub fiber ...
-- some of the trees with no branches minable for wood"): THE ROAD'S OWN NATURAL DECOR IS HARVESTABLE.
--   * one table (M.TABLE: piece name pattern -> node kind) tags every roadside / biome decor actor on every land road (and any
--     road segment the + road data adds), so every room that uses those pieces gets it - nothing is hand-placed per room;
--   * the decor actor itself is the node (no second model): Outpost.buildNodes' "-- cpres1" line adds them to Outpost.nodes with
--     n.dec = the actor (n.actor stays nil, so Outpost.tick's per-node matrix loop never re-scales a scaled biome piece);
--   * the shared harvest path is unchanged (Outpost.gather: S.hit -> the bag, the floating "+2 WOOD", chips, sound, the A prompt,
--     tools / helpers / thrown POKeMON) and the save is the outpost state's sparse o.nodes[id] (regrow on the kinds' timers);
--   * feedback: the hit piece shakes and squashes, shrinks with its saved hits (as the outpost nodes do), and when spent it goes
--     (a stump / rubble in its place for trees / rocks) with its collider parked; it regrows on the timer;
--   * a decor piece baked into the road's static mesh (road/RoadMerge) is DETACHED on its first hit (its vertices collapsed in the
--     baked mesh, RoadMerge.detach) and draws as its own actor from then on - the batching stays for everything untouched;
--   * landmarks, buildings, town / story pieces, flat ground slabs and the huge rock spires stay non-mineable (not in the table,
--     or in M.SKIP); online: nodes are local to each player (the outpost state is per save), nothing is sent.
-- Pure but for the live road it reads (st.decor / st.coll / st.frame) and Outpost's own functions; no love.* calls.
local M = {}
M.ON = true
M.stats = { built = 0, kinds = {}, detached = 0, skipped = 0 }
local floor, abs, sin, min, max = math.floor, math.abs, math.sin, math.min, math.max

-- ---- the node kinds (registered into OutpostData.NODES once) ----------------------------------------------------------------
-- (no `piece`: the decor actor is the look; `spent` = the look while it regrows, placed only when one is spent)
local TREE_HELP = { types = { "FIGHTING", "GRASS", "BUG", "STEEL" }, move = "cut" }
local ROCK_HELP = { types = { "ROCK", "GROUND", "FIGHTING" }, hm = "rock_smash" }
local LEAF_HELP = { types = { "GRASS", "BUG", "NORMAL" } }
M.KINDS = {
  dec_tree = { title = "TREE", spent = "outbuild1.tree_stump", gives = { wood = { 2, 3 } }, bonus = { fibre = 0.2 }, hits = 3, regrow = 360,
    help = TREE_HELP, verb = "CHOP", sound = "chop", r = 10, decor = true },
  dec_trunk = { title = "BARE TRUNK", spent = "outbuild1.tree_stump", gives = { wood = { 2, 3 } }, hits = 2, regrow = 320,
    help = TREE_HELP, verb = "CHOP", sound = "chop", r = 9, decor = true },
  dec_log = { title = "FALLEN LOG", gives = { wood = { 2, 4 } }, bonus = { fibre = 0.2 }, hits = 3, regrow = 420,
    help = TREE_HELP, verb = "CHOP", sound = "chop", r = 13, decor = true },
  dec_stump = { title = "OLD STUMP", gives = { wood = { 1, 2 } }, hits = 2, regrow = 300, help = TREE_HELP, verb = "CHOP", sound = "chop", r = 8, decor = true },
  dec_cactus = { title = "CACTUS", gives = { wood = { 1, 2 } }, bonus = { fibre = 0.45, berry = 0.2 }, hits = 2, regrow = 280,
    help = { types = { "GRASS", "BUG", "GROUND" } }, verb = "CUT", sound = "leaf", r = 9, decor = true },
  dec_shrub = { title = "SCRUB", gives = { fibre = { 2, 3 } }, bonus = { berry = 0.25 }, hits = 2, regrow = 180,
    help = LEAF_HELP, verb = "PULL", sound = "leaf", r = 9, decor = true },
  dec_grass = { title = "DRY GRASS", gives = { fibre = { 1, 2 } }, hits = 1, regrow = 150, help = LEAF_HELP, verb = "PULL", sound = "leaf", r = 7, decor = true },
  dec_rock = { title = "ROCK", spent = "desert.rock_shards", gives = { stone = { 2, 3 } }, bonus = { gravel = 0.2 }, hits = 3, regrow = 360,
    help = ROCK_HELP, verb = "BREAK", sound = "rock", r = 12, decor = true },
  dec_pebbles = { title = "STONES", gives = { stone = { 1, 2 } }, bonus = { gravel = 0.3 }, hits = 1, regrow = 240,
    help = ROCK_HELP, verb = "BREAK", sound = "rock", r = 8, decor = true },
  dec_rock_big = { title = "BOULDER", spent = "desert.rock_shards", gives = { stone = { 3, 5 } }, bonus = { ore = 0.15, gravel = 0.3 }, hits = 5, regrow = 480,
    help = ROCK_HELP, verb = "BREAK", sound = "rock", r = 18, decor = true },
  dec_basalt = { title = "BASALT", spent = "desert.rock_shards", gives = { stone = { 2, 3 } }, bonus = { coal = 0.2, ore = 0.15 }, hits = 3, regrow = 400,
    help = ROCK_HELP, verb = "BREAK", sound = "rock", r = 13, decor = true },
  dec_snowrock = { title = "GRANITE", spent = "desert.rock_shards", gives = { stone = { 2, 4 } }, bonus = { glass = 0.12 }, hits = 4, regrow = 420,
    help = ROCK_HELP, verb = "BREAK", sound = "rock", r = 15, decor = true },
  dec_scrap = { title = "SCRAP", gives = { metal = { 1, 2 } }, bonus = { ore = 0.3 }, hits = 3, regrow = 900,
    help = { types = { "STEEL", "FIGHTING", "ELECTRIC" } }, verb = "SALVAGE", sound = "rock", r = 12, decor = true },
}
M.TOOL_OF = { dec_tree = "axe", dec_trunk = "axe", dec_log = "axe", dec_stump = "axe", dec_cactus = "sickle", dec_shrub = "sickle", dec_grass = "sickle",
  dec_rock = "pickaxe", dec_pebbles = "pickaxe", dec_rock_big = "pickaxe", dec_basalt = "pickaxe", dec_snowrock = "pickaxe", dec_scrap = "pickaxe" }
M.RARE = { dec_tree = "berry", dec_trunk = "berry", dec_cactus = "berry", dec_shrub = "berry", dec_rock = "emerald", dec_rock_big = "emerald",
  dec_basalt = "diamond", dec_snowrock = "diamond", dec_scrap = "steel" }
M.CHIP = { dec_tree = { 0.75, 0.55, 0.35 }, dec_trunk = { 0.62, 0.55, 0.48 }, dec_log = { 0.7, 0.55, 0.38 }, dec_stump = { 0.7, 0.55, 0.38 },
  dec_cactus = { 0.45, 0.62, 0.35 }, dec_shrub = { 0.7, 0.65, 0.4 }, dec_grass = { 0.85, 0.78, 0.5 }, dec_rock = { 0.65, 0.6, 0.55 },
  dec_pebbles = { 0.7, 0.62, 0.55 }, dec_rock_big = { 0.65, 0.6, 0.55 }, dec_basalt = { 0.3, 0.28, 0.27 }, dec_snowrock = { 0.85, 0.86, 0.9 },
  dec_scrap = { 0.55, 0.45, 0.4 } }

-- ---- THE TABLE: piece name pattern -> kind (first match wins). Big landmarks / buildings / slabs are in M.SKIP. ----------------
M.TABLE = {
  -- trees (leaf-card trees, disc trees the roads place, palms)
  { "^original3%.orre_pine$", "dec_tree" }, { "^original3%.orre_oak$", "dec_tree" }, { "^offroad1%.snow_pine$", "dec_tree" },
  { "^agate%.spire_tree_", "dec_tree" }, { "^relic_forest%.tree_", "dec_tree" }, { "^original%.palm_short$", "dec_tree" },
  { "^original2%.palm_short_v2$", "dec_tree" },
  -- trees with no leaves / no branches, logs, stumps
  { "^offroad1%.dead_tree$", "dec_trunk" }, { "^offroad1%.bare_trunk$", "dec_trunk" }, { "^original3%.fallen_log$", "dec_log" },
  { "^agate%.stump$", "dec_stump" },
  -- cacti
  { "^original3%.cactus_saguaro$", "dec_cactus" }, { "^original3%.cactus_barrel$", "dec_cactus" }, { "^original3%.prickly_pear$", "dec_cactus" },
  -- shrubs / scrub / bushes / ferns / reeds -> scrub fibre
  { "^original%.desert_shrub$", "dec_shrub" }, { "^offroad1%.scrub_patch$", "dec_shrub" }, { "^mt_battle%.bush_", "dec_shrub" },
  { "^mt_battle%.fern", "dec_shrub" }, { "^relic_forest%.tall_plants$", "dec_shrub" }, { "^original%.reeds$", "dec_shrub" },
  { "^original3%.dry_grass$", "dec_grass" }, { "^mt_battle%.leaf_plant$", "dec_grass" }, { "^mt_battle%.sprout$", "dec_grass" },
  -- rocks / boulders / stones
  { "^desert%.boulder_", "dec_rock" }, { "^desert%.rock_split$", "dec_rock" }, { "^desert%.rock_stack$", "dec_rock" },
  { "^desert%.rock_trio$", "dec_rock" }, { "^desert%.rock_blocks$", "dec_rock" }, { "^offroad1%.rock_scatter$", "dec_pebbles" },
  { "^desert%.stone_[abc]$", "dec_pebbles" }, { "^desert%.rock_ledge$", "dec_rock_big" }, { "^desert%.rock_pair_tall$", "dec_rock_big" },
  { "^original3%.basalt_rock$", "dec_basalt" }, { "^offroad1%.snow_rock$", "dec_snowrock" }, { "^original%.boulder$", "dec_rock_big" },
  -- scrap
  { "^original2%.scrap_pile$", "dec_scrap" },
}
-- never mineable (landmarks / spires / arches / ground slabs / HM obstacles' own pieces)
M.SKIP = { "^desert%.hoodoo", "^desert%.rock_arch", "^desert%.stone_peak", "^desert%.mushroom_rock", "^desert%.rock_flat", "^desert%.dune",
  "^original%.cracked_rock$", "^original%.climb_face", "^original2%.climb_face" }
M.MAX_R = 70        -- a piece whose box radius x its scale is wider than this (a rock wall) stays scenery
M.NEAR_NODE = 14    -- u (road units) from an outpost node: the decor piece is left out (no two A targets on one spot)

M._kind = {}
function M.kindOf(ref)
  if type(ref) ~= "string" then return nil end
  local c = M._kind[ref]
  if c ~= nil then return c or nil end
  local k = false
  local skip = false
  for _, p in ipairs(M.SKIP) do if ref:find(p) then skip = true break end end
  if not skip then for _, row in ipairs(M.TABLE) do if ref:find(row[1]) then k = row[2] break end end end
  M._kind[ref] = k
  return k or nil
end

-- ---- install (once): the kinds into OutpostData; tool kinds; rare finds; chip colours ---------------------------------------
function M.install(D, OP)
  if M._installed or not D or not D.NODES then return end
  M._installed = true
  for kind, def in pairs(M.KINDS) do if not D.NODES[kind] then D.NODES[kind] = def end end
  if D.TOOL_KINDS and D.KIND_OF_NODE then
    for kind, tk in pairs(M.TOOL_OF) do
      local row = D.TOOL_KINDS[tk]
      if row and row.nodes and not D.KIND_OF_NODE[kind] then row.nodes[#row.nodes + 1] = kind; D.KIND_OF_NODE[kind] = tk end
    end
  end
  if D.RARE then for kind, m in pairs(M.RARE) do if D.RARE[kind] == nil and (not D.MAT or D.MAT[m]) then D.RARE[kind] = m end end end
  if OP and OP.CHIP then for kind, c in pairs(M.CHIP) do OP.CHIP[kind] = OP.CHIP[kind] or c end end
end

-- does this road grow decor nodes? (every land road segment; not the sea legs / seabed)
function M.wants(st)
  if not (M.ON and st and st.isSegment and st.decor) then return false end
  local def = st.segDef or {}
  return not (def.sea or def.seabed)
end

-- the stable id of a decor piece (its road-unit spot: the decor is seeded, so the same spot every visit / preset)
function M.idOf(room, lx, lz) return ("%s:dn_%d_%d"):format(tostring(room), floor(lx + 0.5), floor(lz + 0.5)) end

-- the collider a decor piece added (RoadDecor.place's "-- cpres1" a.collCircle; else the circle at its spot)
local function circleOf(st, a)
  if a.collCircle then return a.collCircle end
  for _, c in ipairs(st.coll and st.coll.circles or {}) do if abs(c.x - a.x) < 0.6 and abs(c.z - a.z) < 0.6 and c.r > 0 then return c end end
  return nil
end

-- the decor nodes of this road (Outpost.buildNodes' "-- cpres1" line, after its own nodes)
function M.build(OP, st, f)
  if not M.wants(st) then return 0 end
  local D = require("src.colosseum.plus.outpost.OutpostData")
  local S = require("src.colosseum.plus.outpost.OutpostState")
  M.install(D, OP)
  M.f = f
  local room = OP.roomName(st)
  local o, now = OP.state(), OP.now()
  if not o then return 0 end
  local nodes = OP.nodes
  -- existing nodes' spots (road units), a coarse grid for the near test
  local cell, grid = 64, {}
  local function gk(x, z) return floor(x / cell) .. "," .. floor(z / cell) end
  for _, n in ipairs(nodes) do if n.lx then local k = gk(n.lx, n.lz); grid[k] = grid[k] or {}; table.insert(grid[k], n) end end
  local function nearNode(x, z)
    for dx = -1, 1 do for dz = -1, 1 do
      for _, n in ipairs(grid[(floor(x / cell) + dx) .. "," .. (floor(z / cell) + dz)] or {}) do
        if (n.lx - x) ^ 2 + (n.lz - z) ^ 2 < M.NEAR_NODE * M.NEAR_NODE then return true end
      end
    end end
    return false
  end
  M.stats = { built = 0, kinds = {}, detached = 0, skipped = 0, room = room }
  local seen = {}
  local list = st.decor
  for i = 1, #list do
    local a = list[i]
    local kind = a and not a.outpost and not a.find and a.roadDecor and M.kindOf(a.pieceRef)
    if kind then
      local okL, lx, lz = pcall(st.frame.toLocal, st.frame, a.x, a.z)
      local wide = (a.decBoxR or 0) * (a.decScale or 1)
      if okL and lx and wide <= M.MAX_R and not nearNode(lx, lz) then
        local id = M.idOf(room, lx, lz)
        if not seen[id] then
          seen[id] = true
          local def = D.NODES[kind]
          local _, spent = S.nodeState(o, id, kind, now)
          local n = { id = id, kind = kind, lx = lx, lz = lz, f = 0, x = a.x, y = a.y, z = a.z, baseY = a.y, dec = a, decCircle = circleOf(st, a) }
          n.decR = n.decCircle and n.decCircle.r
          n.entry = { id = "ob_node_" .. id, x = n.x, z = n.z, y = n.y, uxHint = { icon = "hand", verb = def.verb, y = 22 }, node = n }
          n.entry.canA = function() return OP.target == n.entry end
          nodes[#nodes + 1] = n
          M.stats.built = M.stats.built + 1
          M.stats.kinds[kind] = (M.stats.kinds[kind] or 0) + 1
          if spent then M.show(OP, n, true) end
        end
      else M.stats.skipped = M.stats.skipped + 1 end
    end
  end
  OP.stats.nodes = #nodes
  return M.stats.built
end

-- a merged (baked) decor piece leaves the baked mesh and draws as its own actor (road/RoadMerge.detach)
function M.detach(st, a)
  if not a.merged or a.merged == "dn" then return true end
  local RM = package.loaded["src.colosseum.plus.road.RoadMerge"]
  local ok = RM and RM.detach and RM.detach(st, a)
  if ok then a.merged = false; M.stats.detached = M.stats.detached + 1 end
  return ok and true or false
end

-- show / hide a decor node (Outpost.showNode's "-- cpres1" line) -> true when handled
function M.show(OP, n, spent)
  local a = n.dec
  if not a then return false end
  local st = OP.st
  n.spent = spent
  if spent then
    if st then M.detach(st, a) end
    if not a.merged then a.merged = "dn" end -- (RoadPatch draws decor that is not merged; "dn" = spent, drawn by nobody)
    if n.decCircle then n.decCircle.r = 0; require("src.colosseum.plus.assets.CollFit").follow(n.decCircle, 0) end
    local D = require("src.colosseum.plus.outpost.OutpostData")
    local def = D.NODES[n.kind]
    if def and def.spent and not n.spentActor and st and st.frame then
      pcall(function()
        local RD = require("src.colosseum.plus.road.RoadDecor")
        local s = OP.session and OP.session()
        local content = s and s.watcher and s.watcher.content
        local sa = M.f and RD.place(st, M.f, content, def.spent, n.lx, n.lz, 0, 1, false)
        if sa then sa.noMerge, sa.outpost = true, true; sa.drawFar = a.drawFar or 2400; n.spentActor = sa end
      end)
    end
    if n.spentActor then n.spentActor.obHide = false end
  else
    if a.merged == "dn" then a.merged = false end
    if n.decCircle and n.decR then n.decCircle.r = n.decR; require("src.colosseum.plus.assets.CollFit").follow(n.decCircle, n.decR) end
    if n.spentActor then n.spentActor.obHide = true end
    if n.decWorld0 then rawset(a, "world", n.decWorldRaw); n.decWorld0, n.decWorldRaw = nil, nil end -- (regrown at full size)
    n.sc, n.shake = nil, nil
  end
  return true
end

-- per frame (Outpost.tick's "-- cpres1" line): the worked decor pieces shake, squash and shrink with their saved hits
M.active = setmetatable({}, { __mode = "k" })
local function scaled(W, s, sy, ox)
  return { W[1] * s, W[2] * sy, W[3] * s, W[4] + ox, W[5] * s, W[6] * sy, W[7] * s, W[8], W[9] * s, W[10] * sy, W[11] * s, W[12], 0, 0, 0, 1 }
end
function M.tick(OP, f, dt)
  local D = package.loaded["src.colosseum.plus.outpost.OutpostData"]
  local S = package.loaded["src.colosseum.plus.outpost.OutpostState"]
  if not (D and S and OP.st) then return end
  if f then M.f = f end
  local o, now = OP.state(), OP.now()
  if not o then return end
  for _, n in ipairs(OP.nodes) do
    local a = n.dec
    if a then -- a piece a claim cleared (outpost/OutpostClear: obCleared) is no A target while cleared (Outpost.pick needs n.x)
      if a.obCleared then if n.x then n.clrX, n.x = n.x, nil end elseif n.clrX then n.x, n.clrX = n.clrX, nil end
    end
    if a and n.x and not n.spent and (n.shake or o.nodes[n.id]) then M.active[n] = true end
  end
  for n in pairs(M.active) do
    local a = n.dec
    if not a or n.spent then M.active[n] = nil
    else
      local def = D.NODES[n.kind]
      local left = S.nodeState(o, n.id, n.kind, now)
      local want = 0.35 + 0.65 * (left / def.hits)
      n.sc = n.sc or 1
      n.sc = n.sc + (want - n.sc) * min(1, dt * (want > n.sc and 1.5 or 10))
      local sx, k = 0, 0
      if n.shake then
        n.shake = n.shake - dt
        sx = sin(n.shake * 70) * 1.2 * max(0, n.shake) * 3
        k = max(0, n.shake) / 0.35
        if n.shake <= 0 then n.shake = nil; sx, k = 0, 0 end
      end
      if (n.sc < 0.999 or n.shake) and M.detach(OP.st, a) then
        if not n.decWorld0 then n.decWorldRaw = rawget(a, "world"); n.decWorld0 = n.decWorldRaw or a.world end
        local w0 = n.decWorld0
        local sxz, sy, ox = n.sc * (1 + 0.12 * k), n.sc * (1 - 0.22 * k), sx
        rawset(a, "world", function(self) local okW, W = pcall(w0, self); if not (okW and type(W) == "table") then return W end; return scaled(W, sxz, sy, ox) end)
      elseif n.decWorld0 and n.sc >= 0.999 and not n.shake then
        rawset(a, "world", n.decWorldRaw) -- (the piece's own scaled world, or nil = the actor's class world)
        n.decWorld0, n.decWorldRaw = nil, nil
        M.active[n] = nil
      end
      if n.decCircle and n.decR then n.decCircle.r = n.decR * max(0.5, n.sc); require("src.colosseum.plus.assets.CollFit").follow(n.decCircle, n.decCircle.r) end
    end
  end
end

return M
