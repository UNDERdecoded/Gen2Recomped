-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS (BUILD round 1, COLOSSEUM_PLUS.md 43): the SAVED state and its rules. Pure (no love.*): the crafting bag,
-- tools, kits, the gathering nodes' hits / regrow, the bases (claim, pieces, machines) - all in the + state
-- (store.doc.outpost, saved with the slot by PlusSaveRules like every other + record).
--
--   doc.outpost = { v = 1, bag = { [mat] = n }, tools = { [id] = true }, kits = { [build id] = n },
--     nodes = { [node id] = { hits = n, at = play s when spent } },
--     bases = { [room] = { x, z (road units: the plot's centre), seq, pieces = { { n, b, x, z, r (0..3 quarter turns) } },
--       machines = { [n] = { q = { recipe ids }, cur, prog, fuel, out = { [mat] = n }, worker = {...} | nil, real = os.time } } } },
--     stats = { gathered, crafted, placed } }

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.VERSION = 1

local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local Gear1 = require("src.colosseum.plus.outpost.OutpostGear1") -- outunlock1
local Xp1 = require("src.colosseum.plus.outpost.OutpostXp1") -- obxp1
function M.fresh() return { v = M.VERSION, bag = {}, tools = {}, kits = {}, nodes = {}, bases = {}, stats = { gathered = 0, crafted = 0, placed = 0, xpv = Xp1.ON and Xp1.V or nil } } end -- obxp1: xpv = the XP curve this record counts on

-- the record inside a store (created on first use); store = PlusSave's store ({ doc, dirty })
function M.of(store)
  local d = store and store.doc
  if not d then return M.fresh() end
  local o = d.outpost
  if type(o) ~= "table" then o = M.fresh(); d.outpost = o; store.dirty = true end
  for _, k in ipairs({ "bag", "tools", "kits", "nodes", "bases", "stats" }) do if type(o[k]) ~= "table" then o[k] = {} end end
  o.v = o.v or M.VERSION
  return o
end

-- ---- the bag --------------------------------------------------------------------------------------------------------------
function M.count(o, id)
  if type(id) ~= "string" then return 0 end
  if id:sub(1, 2) == "t:" then local v = o.tools[M.toolId(id:sub(3))]; return (v == true or (tonumber(v) or 0) > 0) and 1 or 0 end
  if id:sub(1, 2) == "b:" then return o.kits[id:sub(3)] or 0 end
  return o.bag[id] or 0
end

function M.add(o, id, n)
  n = floor(n or 1)
  if n == 0 then return 0 end
  if id:sub(1, 2) == "t:" then local k = M.toolId(id:sub(3)); if n > 0 then o.tools[k] = (D.TOOL and D.TOOL[k] and D.TOOL[k].dur) or true else o.tools[k] = nil end; return n end
  if id:sub(1, 2) == "b:" then local k = id:sub(3); o.kits[k] = max(0, (o.kits[k] or 0) + n); if o.kits[k] == 0 then o.kits[k] = nil end; return n end
  local had = o.bag[id] or 0
  local now = max(0, n > 0 and max(had, min(Gear1.cap(o), had + n)) or had + n) -- outunlock1: storage gear raises the limit (taken down again: what is there stays)
  o.bag[id] = now > 0 and now or nil
  return now - had
end

function M.has(o, need)
  for id, n in pairs(need or {}) do if M.count(o, id) < n then return false, id end end
  return true
end

function M.take(o, need)
  if not M.has(o, need) then return false end
  for id, n in pairs(need) do M.add(o, id, -n) end
  return true
end

-- the best working tool's tier index for a node kind (0 = none)
function M.toolTier(o, kind) local _, tr = M.bestTool(o, kind); return tr and tr.ix or 0 end

-- ---- BUILDER LEVEL / XP (doc 43.12) ---------------------------------------------------------------------------------------
function M.xpFor(level) local X = D.XP; if level <= 1 then return 0 end; return floor(X.XP_K * (level - 1) ^ X.XP_P) end
function M.levelOf(xp) local L = 1; while L < D.XP.MAX_LEVEL and (xp or 0) >= M.xpFor(L + 1) do L = L + 1 end; return L end
-- the XP of the n-th catch of one species (more for repeats, flat after CATCH_CAP)
function M.catchXp(n) local X = D.XP; return floor(X.CATCH_BASE * (1 + X.CATCH_STEP * math.min(math.max(0, (n or 1) - 1), X.CATCH_CAP)) + 0.5) end
-- add XP -> gained, levelled (the new level when it went up)
function M.addXp(o, amount, why)
  amount = floor(amount or 0)
  if amount <= 0 then return 0 end
  amount = Gear1.xp(o, amount) -- outunlock1: this road's BUILDER XP gear
  local before = M.levelOf(o.xp or 0)
  o.xp = (o.xp or 0) + amount
  local after = M.levelOf(o.xp)
  o.level = after
  local up = after > before and after or nil
  if M.onXp then pcall(M.onXp, o, amount, why, up) end -- (build2: the popups / missions, outpost/OutpostProgress)
  return amount, up
end
-- a catch of species sp (the round-2 hook in PlusCatch) -> XP
function M.onCatch(o, sp)
  o.catches = o.catches or {}
  local k = tostring(sp)
  o.catches[k] = (o.catches[k] or 0) + 1
  return M.addXp(o, M.catchXp(o.catches[k]), "catch")
end
function M.recipeLevel(r) return (r and D.RECIPE_LVL[r.id]) or 1 end
-- is a recipe open: gating off, the level reached, or unlocked early with a BLUEPRINT TOKEN (o.unlocked[id])
function M.unlocked(o, r)
  if not D.XP.GATE then return true end
  if o.unlocked and o.unlocked[r.id] then return true end
  return M.levelOf(o.xp or 0) >= M.recipeLevel(r)
end
-- unlock a recipe early with a token (at most TOKEN_REACH levels ahead) -> ok, why
function M.unlockWithToken(o, r)
  if M.unlocked(o, r) then return false, "open" end
  if M.recipeLevel(r) - M.levelOf(o.xp or 0) > (D.TOKEN_REACH or 5) then return false, "far" end
  if (o.bag.token or 0) < 1 then return false, "token" end
  M.add(o, "token", -1)
  o.unlocked = o.unlocked or {}
  o.unlocked[r.id] = true
  return true
end

-- ---- crafting -------------------------------------------------------------------------------------------------------------
-- can `r` be made now? at = { hand = true, bench = bool } -> ok, why ("place" | "mat:<id>" | "have" (a tool owned))
function M.canCraft(o, r, at)
  if not r then return false, "none" end
  if r.at == "bench" and not (at and at.bench) then return false, "bench" end
  if r.at ~= "hand" and r.at ~= "bench" then return false, "machine" end
  if not M.unlocked(o, r) then return false, "level" end
  local out = r.out[1]
  if out:sub(1, 2) == "t:" and M.count(o, out) > 0 then return false, "have" end
  local ok, miss = M.has(o, r.need)
  if not ok then return false, "mat:" .. tostring(miss) end
  return true
end

function M.craft(o, r, at)
  local ok, why = M.canCraft(o, r, at)
  if not ok then return false, why end
  M.take(o, r.need)
  M.add(o, r.out[1], r.out[2] or 1)
  o.stats.crafted = (o.stats.crafted or 0) + 1
  M.addXp(o, Xp1.craftXp(r), "craft") -- obxp1: by what it is made of (was D.XP.craft for anything)
  return true
end

-- ---- gathering nodes ------------------------------------------------------------------------------------------------------
-- the node's live state at play time `now`: hitsLeft, spent
function M.nodeState(o, id, kind, now)
  local def = D.NODES[kind]
  local r = o.nodes[id]
  if not r then return def.hits, false end
  if r.at and now - r.at >= def.regrow * (M.regrowK or 1) then o.nodes[id] = nil; return def.hits, false end
  if r.at then return 0, true end
  return def.hits - (r.hits or 0), false
end

-- one hit on a node -> gains ({ [mat] = n }) or nil, why. rnd() -> 0..1 (seeded by the caller); helper = a party member
-- whose type helps (bonus +1 per mat), tier = the tool tier (2 doubles the main yield), hm = the HM skips a hit
-- opts: { tool = a TOOL_TIERS row (round 2: swings / bonus / rare / mines), tier = 0..2 (round 1's numbers: 2 doubles),
-- helper = a helping party POKeMON (+1), hm = the HM (a hit more), thrown = a thrown POKeMON (its own rate: 1 hit) }
function M.hit(o, id, kind, now, rnd, opts)
  opts = opts or {}
  local def = D.NODES[kind]
  if not def then return nil, "kind" end
  local left, spent = M.nodeState(o, id, kind, now)
  if spent then return nil, "spent" end
  local tool = opts.tool
  local mines = tool and tool.mines or ((opts.tier or 0) >= 1 and 1 or 0)
  if def.needsTool and ((opts.thrown and (def.mines or 1) > 1) or (not opts.thrown and mines < (def.mines or 1))) then return nil, "tool:" .. def.needsTool .. ":" .. tostring(def.mines or 1) end
  local gains = {}
  for mat, range in pairs(def.gives) do
    local n = range[1] + floor((rnd() or 0) * (range[2] - range[1] + 1))
    if (opts.tier or 0) >= 2 and not tool then n = n * 2 end
    if tool then n = n + (tool.bonus or 0) end
    if opts.helper then n = n + D.HELP_BONUS end
    gains[mat] = n
  end
  for mat, p in pairs(def.bonus or {}) do if (rnd() or 1) < p then gains[mat] = (gains[mat] or 0) + 1 end end
  if tool and (tool.rare or 0) > 0 and D.RARE and D.RARE[kind] and (rnd() or 1) < tool.rare then
    local rm = D.RARE[kind]; gains[rm] = (gains[rm] or 0) + 1; opts.rareHit = rm
  end
  local units = 0
  for mat, n in pairs(gains) do M.add(o, mat, n); units = units + n end
  M.addXp(o, D.XP.gather * units, "gather")
  local step = tool and (1 / (tool.swings or 1)) or 1
  local used = (def.hits - left) + step + (opts.hm and 1 or 0)
  if used >= def.hits - 1e-6 then o.nodes[id] = { at = now } else o.nodes[id] = { hits = math.floor(used * 100 + 0.5) / 100 } end
  o.stats.gathered = (o.stats.gathered or 0) + 1
  if M.onGather then pcall(M.onGather, o, kind, gains) end
  return gains, used >= def.hits - 1e-6
end

-- ---- tools (round 2): o.tools[id] = swings left (durability); 0 = broken (repair at the bench) -------------------------
function M.toolId(id) return (D.LEGACY_TOOL and D.LEGACY_TOOL[id]) or id end
-- the best working tool for a node kind -> tool def, tier row, swings left
function M.bestTool(o, nodeKind)
  local kind = D.KIND_OF_NODE and D.KIND_OF_NODE[nodeKind]
  if not kind then return nil end
  local best, bt, bl
  for id, left in pairs(o.tools) do
    local td = D.TOOL[M.toolId(id)]
    if td and td.kind == kind and (left == true or (tonumber(left) or 0) > 0) then
      local tr = D.TOOL_TIERS[td.tier]
      if not bt or tr.ix > bt.ix then best, bt, bl = td, tr, left end
    end
  end
  return best, bt, bl
end
-- one swing's wear -> swings left (0 = it broke now)
function M.wear(o, toolId)
  local v = o.tools[toolId]
  if v == true then v = (D.TOOL[toolId] and D.TOOL[toolId].dur) or 60 end
  if type(v) ~= "number" then return nil end
  if Gear1.wears(o) then v = math.max(0, v - 1) end -- outunlock1: tool racks
  o.tools[toolId] = v
  return v
end
function M.repair(o, toolId)
  local td = D.TOOL[toolId]
  if not (td and o.tools[toolId] ~= nil) then return false, "none" end
  local need = D.repairCost(toolId)
  if not M.has(o, need) then return false, "mats" end
  M.take(o, need)
  o.tools[toolId] = td.dur
  return true
end

-- ---- bases ----------------------------------------------------------------------------------------------------------------
function M.base(o, room) return o.bases[room] end

function M.baseCount(o) local n = 0; for _ in pairs(o.bases) do n = n + 1 end; return n end

function M.claim(o, room, x, z)
  if o.bases[room] then return nil, "have" end
  if M.baseCount(o) >= D.RULES.maxBases then return nil, "max" end
  local b = { x = floor(x + 0.5), z = floor(z + 0.5), seq = 0, pieces = {}, machines = {}, made = os.time() }
  o.bases[room] = b
  return b
end

-- ---- THE PIECE MODEL (ready for the editor rounds, doc 43.10) ---------------------------------------------------------
-- A placed piece = { n, b, x, z [, y] [, r] [, rx, ry, rz] [, sx, sy, sz] [, mat] [, col] [, g] } - only non-defaults are
-- stored (compact saves / blueprints): y = lift above the land (u), r = quarter turns (round 1's grid placement), rx / ry /
-- rz = free rotation on three axes (degrees; ry wins over r when present), sx / sy / sz = scale per axis (size), mat = a
-- MATERIAL id (OutpostData.MATERIALS), col = a colour "#rrggbb" (tint), g = a GROUP id (base.groups[g] = { name }).
M.DEFAULT_T = { y = 0, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1 }
function M.T(p)
  return { x = p.x, y = p.y or 0, z = p.z, rx = p.rx or 0, ry = p.ry or ((p.r or 0) * 90), rz = p.rz or 0, sx = p.sx or 1, sy = p.sy or 1, sz = p.sz or 1 }
end
-- write a transform onto a piece, keeping only what differs from the defaults (r is kept when ry is a quarter turn)
function M.setT(p, t)
  for k, v in pairs(t) do if k ~= "x" and k ~= "z" then p[k] = v end end
  if t.x then p.x = t.x end
  if t.z then p.z = t.z end
  local ry = p.ry
  if ry then
    ry = ry % 360
    if ry % 90 == 0 then p.r = floor(ry / 90) % 4; p.ry = nil else p.ry = ry; p.r = nil end
  end
  for k, d in pairs(M.DEFAULT_T) do if p[k] == d then p[k] = nil end end
  return p
end
-- is the piece's transform the plain grid one (no lift, tilt, free turn or size)?
function M.plainT(p) return not (p.y or p.rx or p.ry or p.rz or p.sx or p.sy or p.sz or p.mx) end -- (build4: + mx)

-- the footprint (axis box, road units) of a build `bd` at x, z turned r quarter turns (or a piece `p`: its free turn and size)
function M.footprint(bd, x, z, r, p)
  local w, d = bd.w / 2, bd.d / 2
  if p and not M.plainT(p) then
    local t = M.T(p)
    w, d = w * t.sx, d * t.sz
    local a = math.rad(t.ry)
    local c, s = abs(math.cos(a)), abs(math.sin(a))
    w, d = w * c + d * s, w * s + d * c
    return { x - w, z - d, x + w, z + d }
  end
  if (r or 0) % 2 == 1 then w, d = d, w end
  return { x - w, z - d, x + w, z + d }
end

-- the world matrix of a piece (row-major 4x4, the field's actors' layout): T * Ry * Rx * Rz * S; wx / wy / wz = its world
-- spot, dirDeg = the road frame's turn (local -> world)
function M.matrix(p, wx, wy, wz, dirDeg)
  local t = M.T(p)
  local ry, rx, rz = math.rad(t.ry + (dirDeg or 0)), math.rad(t.rx), math.rad(t.rz)
  local cy, sy = math.cos(ry), math.sin(ry)
  local cx, sx = math.cos(rx), math.sin(rx)
  local cz, sz = math.cos(rz), math.sin(rz)
  -- Ry = [cy 0 sy; 0 1 0; -sy 0 cy] (the actors' facing), Rx = [1 0 0; 0 cx -sx; 0 sx cx], Rz = [cz -sz 0; sz cz 0; 0 0 1]
  local a11, a12, a13 = cy, sy * sx, sy * cx
  local a21, a22, a23 = 0, cx, -sx
  local a31, a32, a33 = -sy, cy * sx, cy * cx
  local r11, r12, r13 = a11 * cz + a12 * sz, -a11 * sz + a12 * cz, a13
  local r21, r22, r23 = a21 * cz + a22 * sz, -a21 * sz + a22 * cz, a23
  local r31, r32, r33 = a31 * cz + a32 * sz, -a31 * sz + a32 * cz, a33
  local mx = p.mx and -1 or 1 -- build4: a MIRRORED piece (its own X flipped: asymmetric shapes - a roof corner, a door's hinge side - mirror for real)
  return { r11 * t.sx * mx, r12 * t.sy, r13 * t.sz, wx, r21 * t.sx * mx, r22 * t.sy, r23 * t.sz, wy, r31 * t.sx * mx, r32 * t.sy, r33 * t.sz, wz, 0, 0, 0, 1 }
end

-- groups (multi-select / group moves in the editor round): pieces carry g; base.groups[g] = { name }
function M.group(base, name, ns)
  base.groups = base.groups or {}
  base.gseq = (base.gseq or 0) + 1
  base.groups[base.gseq] = { name = name or ("GROUP " .. base.gseq) }
  for _, n in ipairs(ns or {}) do local p = M.pieceAt(base, n); if p then p.g = base.gseq end end
  return base.gseq
end
function M.members(base, g) local out = {}; for _, p in ipairs(base.pieces) do if p.g == g then out[#out + 1] = p end end; return out end

local function overlap(a, b, pad)
  pad = pad or 0
  return a[1] < b[3] - pad and a[3] > b[1] + pad and a[2] < b[4] - pad and a[4] > b[2] + pad
end

-- snap a position to the build's grid inside the base (cell edges for walls / fences: the wall runs along a cell side)
function M.snap(base, bd, x, z, r)
  local g = bd.grid or 8
  local lx, lz = x - base.x, z - base.z
  if bd.layer == "wall" then
    -- a wall's line lies on a cell edge: along its length it centres on a cell, across it sits on the edge
    local along, across = lx, lz
    if (r or 0) % 2 == 1 then along, across = lz, lx end
    along = floor(along / g) * g + g / 2
    across = floor(across / g + 0.5) * g
    if (r or 0) % 2 == 1 then lx, lz = across, along else lx, lz = along, across end
  elseif g >= 32 then
    lx, lz = floor(lx / g) * g + g / 2, floor(lz / g) * g + g / 2
  else
    lx, lz = floor(lx / g + 0.5) * g, floor(lz / g + 0.5) * g
  end
  return base.x + lx, base.z + lz
end

-- can `bd` stand at x, z (turned r) in `base`? -> ok, why. blocked(x0, z0, x1, z1) -> true when the land refuses (the
-- field's own test: water, steep, a keep circle; nil in the pure tests)
function M.canPlace(o, base, bd, x, z, r, blocked)
  if not base then return false, "noclaim" end
  if #base.pieces >= D.RULES.maxPieces then return false, "full" end
  if bd.unique then for _, p in ipairs(base.pieces) do if p.b == bd.id then return false, "unique" end end end
  local fp = M.footprint(bd, x, z, r)
  local P = tonumber(base.plot) or D.RULES.plot -- build8: a BIG CLAIM's own plot (base.plot)
  if fp[1] < base.x - P or fp[3] > base.x + P or fp[2] < base.z - P or fp[4] > base.z + P then return false, "plot" end
  for _, p in ipairs(base.pieces) do
    local pd = D.BUILD[p.b]
    if pd then
      local pf = M.footprint(pd, p.x, p.z, p.r, p)
      if overlap(fp, pf, 0.5) then
        -- floors / roofs stack with anything; two of the same layer may not share space
        if pd.layer == bd.layer and not (bd.layer == "wall" and ((p.r or 0) % 2) ~= ((r or 0) % 2)) then return false, "overlap" end
        if bd.layer == "object" and pd.layer == "wall" and pd.solid then return false, "overlap" end
        if bd.layer == "wall" and pd.layer == "object" and pd.solid then return false, "overlap" end
      end
    end
  end
  if bd.layer == "roof" then
    -- a roof needs a wall under one of its edges
    local ok = false
    for _, p in ipairs(base.pieces) do local pd = D.BUILD[p.b]; if pd and pd.layer == "wall" and overlap(fp, M.footprint(pd, p.x, p.z, p.r, p), -1) then ok = true end end
    if not ok then return false, "roof" end
  end
  if blocked and blocked(fp[1], fp[2], fp[3], fp[4]) then return false, "land" end
  return true
end

-- opts (the editor rounds / blueprints): { y, rx, ry, rz, sx, sy, sz, mat, col, g, free = true (no kit taken: a blueprint
-- preview) }
function M.place(o, base, bd, x, z, r, opts)
  opts = opts or {}
  if (o.kits[bd.id] or 0) < 1 and not opts.free then return nil, "kit" end
  base.seq = (base.seq or 0) + 1
  local p = { n = base.seq, b = bd.id, x = floor(x * 2 + 0.5) / 2, z = floor(z * 2 + 0.5) / 2, r = (r or 0) % 4 }
  local t = {}
  for _, k in ipairs({ "y", "rx", "ry", "rz", "sx", "sy", "sz" }) do if opts[k] then t[k] = opts[k] end end
  if opts.dy then p.dy = opts.dy end -- build3: a blueprint's datum height
  if next(t) then M.setT(p, t) end
  if p.r == 0 then p.r = nil end
  p.mat, p.col, p.g = opts.mat, opts.col, opts.g
  base.pieces[#base.pieces + 1] = p
  if not opts.free then M.add(o, "b:" .. bd.id, -1) end
  if bd.machine then base.machines[p.n] = { q = {}, out = {}, fuel = 0, prog = 0, real = os.time() } end
  o.stats.placed = (o.stats.placed or 0) + 1
  if not opts.free and not Xp1.ON then M.addXp(o, D.XP.place, "place") end -- obxp1: a placement is paid once, by the "place" event (OutpostProgress.event -> OutpostXp1.placed)
  return p
end

-- pick a piece up again: its kit back to the bag (a machine's output and fuel too; its worker goes home)
function M.pickUp(o, base, n)
  for i, p in ipairs(base.pieces) do
    if p.n == n then
      if p.b == "claim" and #base.pieces > 1 then return nil, "claimlast" end
      table.remove(base.pieces, i)
      M.add(o, "b:" .. p.b, 1)
      local m = base.machines[n]
      if m then
        for mat, k in pairs(m.out or {}) do M.add(o, mat, k) end
        base.machines[n] = nil
      end
      return p
    end
  end
  return nil, "none"
end

-- ---- the load filter (PlusSave.open's "-- build1" line): only the known shape survives a load ---------------------------
local function num(v, lo, hi) v = tonumber(v); if not v or v ~= v then return nil end; if lo and v < lo then v = lo end; if hi and v > hi then v = hi end; return v end
local function str(v, n) return type(v) == "string" and #v <= (n or 64) and v or nil end
function M.clean(d)
  local o = M.fresh()
  if type(d) ~= "table" then return o end
  o.stats.xpv = nil -- obxp1: only the save itself says which curve its XP is on (its stats, below)
  for k, v in pairs(type(d.bag) == "table" and d.bag or {}) do if D.MAT[k] then o.bag[k] = floor(num(v, 0, D.BAG_MAX + Gear1.CAP.store) or 0); if o.bag[k] == 0 then o.bag[k] = nil end end end
  for k, v in pairs(type(d.tools) == "table" and d.tools or {}) do
    local id = M.toolId(k)
    if D.TOOL[id] and v then o.tools[id] = (v == true) and D.TOOL[id].dur or floor(num(v, 0, D.TOOL[id].dur) or 0) end
  end
  if type(d.unlocked) == "table" then o.unlocked = {}; for k, v in pairs(d.unlocked) do if (D.RECIPE[k] or (D.BUILD[k] and D.BUILD[k].lvl14)) and v then o.unlocked[k] = true end end end -- obxp1: + a WARP DOOR tier bought with a token (it has no recipe: the unlock was lost at every load)
  if type(d.missions) == "table" then local okP, P = pcall(require, "src.colosseum.plus.outpost.OutpostProgress"); if okP then o.missions = P.clean(d.missions) end end
  if type(d.equip) == "string" and D.TOOL[d.equip] then o.equip = d.equip end
  for k, v in pairs(type(d.kits) == "table" and d.kits or {}) do if D.BUILD[k] then local n = floor(num(v, 0, 999) or 0); if n > 0 then o.kits[k] = n end end end
  for k, v in pairs(type(d.nodes) == "table" and d.nodes or {}) do
    if str(k, 80) and type(v) == "table" then o.nodes[k] = { hits = num(v.hits, 0, 99), at = num(v.at) } end
  end
  for k, v in pairs(type(d.stats) == "table" and d.stats or {}) do if str(k, 24) then o.stats[k] = num(v, 0) end end
  o.xp = floor(num(d.xp, 0) or 0); o.level = M.levelOf(o.xp)
  if type(d.catches) == "table" then o.catches = {}; for k, v in pairs(d.catches) do if str(k, 8) and tonumber(k) then o.catches[k] = floor(num(v, 0, 9999) or 0) end end end
  if type(d.ui) == "table" then -- opad2: the editor's favourites, last built pieces, hints switch (outpost/OutpostPad2; a save without them is fine)
    local function keys(t, n) local out, seen = {}, {}; for _, k in ipairs(type(t) == "table" and t or {}) do if #out < n and str(k, 48) and not seen[k] then seen[k] = true; out[#out + 1] = k end end; return out end
    o.ui = { fav = keys(d.ui.fav, 8), rec = keys(d.ui.rec, 10) }
    if d.ui.hints == false then o.ui.hints = false end
  end
  if d.digs then o.digs = require("src.colosseum.plus.outpost.OutpostDig1").clean(d.digs) end -- outunlock1: the ground already searched, by road (outlives the claim)
  local nb = 0
  for room, b in pairs(type(d.bases) == "table" and d.bases or {}) do
    if str(room, 64) and type(b) == "table" and num(b.x) and num(b.z) and nb < D.RULES.maxBases then
      nb = nb + 1
      local base = { x = num(b.x), z = num(b.z), seq = floor(num(b.seq, 0) or 0), made = num(b.made), cooler = num(b.cooler, 0), coolT = num(b.coolT),
        pieces = {}, machines = {}, groups = {}, gseq = num(b.gseq, 0) }
      base.plot = num(b.plot, D.RULES.plot, 400) -- build8: a BIG CLAIM's half size (nil: the rule's plot)
      for _, p in ipairs(type(b.pieces) == "table" and b.pieces or {}) do
        if type(p) == "table" and D.BUILD[p.b] and num(p.n) and num(p.x) and num(p.z) and #base.pieces < D.RULES.maxPieces then
          local q = { n = floor(num(p.n)), b = p.b, x = num(p.x), z = num(p.z), r = p.r and floor(num(p.r, 0, 3)) or nil,
            y = num(p.y, -64, 256), rx = num(p.rx), ry = num(p.ry), rz = num(p.rz), sx = num(p.sx, 0.1, 20), sy = num(p.sy, 0.1, 20), sz = num(p.sz, 0.1, 20),
            mat = (p.mat and D.MATERIAL[p.mat]) and p.mat or nil, col = D.rgb(p.col) and p.col or nil, g = num(p.g),
            dy = num(p.dy, -200, 400), -- build3: the editor's datum height
            seatY = (not p.dy) and num(p.seatY, -200, 400) or nil, -- obuild3: a snapped kit piece's level (OutpostPlace.SNAP2) survives a load (it was dropped here: the row stood on the bumpy land again)
            off = (p.off == true and D.BUILD[p.b].gear and D.BUILD[p.b].gear.switch) or nil, -- outunlock1: a ward / lure switched off
            mx = (p.mx == true or p.mx == 1) or nil } -- build4: a mirrored piece
          if D.BUILD[p.b].statue then local sp = num(p.sp, 1, 999); q.sp = sp and floor(sp) or nil; q.sh = (q.sp and (p.sh == true or p.sh == 1)) or nil end -- cpstat2: a statue pedestal's POKeMON (disc species index) + purified flag
          base.pieces[#base.pieces + 1] = q
          base.seq = math.max(base.seq, q.n)
        end
      end
      for n, m in pairs(type(b.machines) == "table" and b.machines or {}) do
        n = num(n)
        if n and type(m) == "table" and M.pieceAt(base, n) then
          local mm = { q = {}, out = {}, fuel = num(m.fuel, 0) or 0, prog = num(m.prog, 0) or 0, real = num(m.real), made = num(m.made, 0),
            cur = (str(m.cur) and D.RECIPE[m.cur]) and m.cur or nil, hand = m.hand == true or nil, status = str(m.status, 16) }
          for _, id in ipairs(type(m.q) == "table" and m.q or {}) do if D.RECIPE[id] and #mm.q < 9 then mm.q[#mm.q + 1] = id end end
          for k, v in pairs(type(m.out) == "table" and m.out or {}) do if D.MAT[k] then mm.out[k] = floor(num(v, 0, 999) or 0) end end
          local w = m.worker
          if type(w) == "table" and num(w.species) then
            mm.worker = { species = floor(num(w.species)), pid = num(w.pid) or 0, name = str(w.name, 20) or "?", level = num(w.level, 1, 100) or 5,
              happy = num(w.happy, 0, 255) or 70, shift = num(w.shift, 0) or 0, types = { num(type(w.types) == "table" and w.types[1]), num(type(w.types) == "table" and w.types[2]) } }
          end
          base.machines[floor(n)] = mm
        end
      end
      -- build3: the editor's LEVELS (ceiling h / floor t per level) and the DUG cells ("i:j" = basement level)
      if type(b.lv) == "table" then base.lv = {}; for _, e in ipairs(b.lv) do if type(e) == "table" and num(e.L, -4, 8) and #base.lv < 16 then base.lv[#base.lv + 1] = { L = floor(num(e.L, -4, 8)), h = num(e.h, 8, 80), t = num(e.t, 1, 12) } end end end
      if type(b.dig) == "table" then base.dig = {}; for k, v in pairs(b.dig) do if type(k) == "string" and k:match("^%-?%d+:%-?%d+$") and num(v, -4, -1) then base.dig[k] = floor(num(v, -4, -1)) end end; if not next(base.dig) then base.dig = nil end end
      for g, gr in pairs(type(b.groups) == "table" and b.groups or {}) do if num(g) and type(gr) == "table" then base.groups[floor(num(g))] = { name = str(gr.name, 32) } end end
      o.bases[room] = base
    end
  end
  Xp1.onLoad(o) -- obxp1: an older save's XP -> the same level and share of the bar on the slower curve, once (o.stats.xpv)
  return o
end

function M.pieceAt(base, n) for _, p in ipairs(base and base.pieces or {}) do if p.n == n then return p end end return nil end

return M
