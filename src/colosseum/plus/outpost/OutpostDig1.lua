-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, OUTPOST-UNLOCKS-1 (tag "-- outunlock1"; user 2026-12-30: "when digging out your base sometimes find expensive
-- rare ores and items"): FINDS in the ground under a base. Pure but for the bag / toast it borrows.
--   * M.dug(ed, before, after): OutpostEdit.run calls it after a change that dug cells (DIG by hand, a basement floor that digs
--     its own pit, a blueprint with a basement). Undo / redo never come here.
--   * Each cell has four LAYERS (basement -1 .. -4). Digging searches the layers not searched before, deepest first, and stops
--     at the first find: deeper = a better chance AND a better table (M.CHANCE, M.TIER). Digging straight to -4 searches all four.
--   * PAID ONCE: the record is kept by ROAD and by the LAND's own cell (world units, not the base's), beside the bases in the
--     outpost's save (o.digs): filling in, undoing, moving the claim or taking it down and claiming again finds nothing twice.
--     A cell that paid is finished for good; at most M.ROOM_MAX finds a road.
--   * NO RE-ROLLS: what lies where follows from a seed kept in the save, so loading an older save digs up the same thing.
--   * Bag items go in the way OutpostGoods1.craft gives them (the shop's bag, one save); no room = gems instead.
--   * BASE GEAR (OutpostGear1: dig / digTier) raises the chance / moves ordinary finds up to valuable ones.
local M = {}
M.ON = true
M.CHANCE = { 0.10, 0.13, 0.16, 0.20 }              -- a layer holds something
M.TIER = { { 0.85, 0.14 }, { 0.74, 0.23 }, { 0.62, 0.32 }, { 0.50, 0.40 } } -- of the finds: ordinary, valuable (the rest: rare)
M.ROOM_MAX = 24
M.CELL_CAP = 1600                                    -- cells remembered a road (a BIG CLAIM is at most 25 x 25)
M.stats = { searched = 0, finds = 0, rare = 0, swapped = 0 }

-- { id, how many, weight, first layer }
M.TABLE = {
  common = { { "stone", 6, 5, 1 }, { "clay", 6, 4, 1 }, { "sand", 6, 3, 1 }, { "gravel", 5, 3, 1 }, { "ore", 4, 5, 1 }, { "coal", 4, 4, 1 }, { "ore", 8, 4, 3 }, { "metal", 3, 3, 3 } },
  good = { { "diamond", 1, 5, 1 }, { "emerald", 1, 4, 1 }, { "i:108", 1, 5, 1 }, { "i:106", 1, 5, 1 }, { "i:204", 1, 2, 1 }, { "i:95", 1, 1, 2 }, { "i:96", 1, 1, 2 },
    { "i:97", 1, 1, 2 }, { "i:98", 1, 1, 2 }, { "i:93", 1, 1, 2 }, { "diamond", 3, 3, 3 }, { "emerald", 2, 3, 3 }, { "starshard", 1, 2, 3 } },
  rare = { { "i:110", 1, 5, 1 }, { "i:109", 1, 4, 1 }, { "i:107", 1, 4, 1 }, { "starshard", 3, 3, 2 }, { "i:68", 1, 2, 3 }, { "i:69", 1, 1, 4 } },
}
M.ICON = { [108] = { "satchel", "#d8a0a0" }, [106] = { "ball", "#f0eef4", "#e0dce8" }, [107] = { "ball", "#f8f0f8", "#e8d8ec" }, [109] = { "gem", "#e05868" }, [110] = { "gem", "#f0c038" } }

local floor, min = math.floor, math.min
local function D() return require("src.colosseum.plus.outpost.OutpostData") end
local function S() return require("src.colosseum.plus.outpost.OutpostState") end
local function G() return require("src.colosseum.plus.outpost.OutpostGoods1") end
local function E() return require("src.colosseum.plus.outpost.OutpostEdit") end
local function Gear() return require("src.colosseum.plus.outpost.OutpostGear1") end

-- three even numbers in 0..1 for a layer of a land cell (the same ones for ever)
function M.roll(seed, room, cx, cz, layer)
  local h = (floor(seed) % 2147483646) + 1
  local function mix(v) h = ((h + v) % 2147483647) * 48271 % 2147483647 end
  for i = 1, #room do mix(room:byte(i)) end
  mix(cx + 1000003); mix(cz + 2000003); mix(layer * 7919); mix(17)
  local a = h; mix(1); mix(5); local b = h; mix(2); mix(9); local c = h
  return a / 2147483647, b / 2147483647, c / 2147483647
end

-- what layer L of a cell holds -> id, n, tier | nil; more / better = the outpost's gear (0 = none)
function M.holds(seed, room, cx, cz, L, more, better)
  local a, b, c = M.roll(seed, room, cx, cz, L)
  if a >= M.CHANCE[L] * (1 + (more or 0)) then return nil end
  local t = M.TIER[L]
  local plain = t[1] - (better or 0)
  local tier = (b < plain and "common") or (b < t[1] + t[2] and "good") or "rare"
  local sum = 0
  for _, e in ipairs(M.TABLE[tier]) do if e[4] <= L then sum = sum + e[3] end end
  local at = c * sum
  local pick
  for _, e in ipairs(M.TABLE[tier]) do
    if e[4] <= L then pick = e; at = at - e[3]; if at < 0 then break end end
  end
  return pick[1], pick[2], tier
end

-- a base's cell -> the land's own cell
function M.landCell(base, i, j)
  local P, C = D().RULES.plot, E().CELL
  return floor((base.x - P + (i + 0.5) * C) / C), floor((base.z - P + (j + 0.5) * C) / C)
end

-- the record of a road: c["x:z"] = the deepest layer searched (negative: this cell has paid)
function M.record(o, room, base)
  o.digs = o.digs or { rooms = {} }
  o.digs.seed = o.digs.seed or floor(tonumber(base and base.made) or 0) + 1
  local r = o.digs.rooms[room]
  if not r then r = { n = 0, c = {} }; o.digs.rooms[room] = r end
  return r, o.digs.seed
end

-- search a cell down to layer `depth` (1..4) -> id, n, tier | nil
function M.search(o, room, base, i, j, depth)
  local rec, seed = M.record(o, room, base)
  local cx, cz = M.landCell(base, i, j)
  local k = cx .. ":" .. cz
  local was = rec.c[k]
  if was and was < 0 then return nil end
  was = was or 0
  if depth <= was then return nil end
  if was == 0 then
    local cells = 0
    for _ in pairs(rec.c) do cells = cells + 1 end
    if cells >= M.CELL_CAP then return nil end
  end
  rec.c[k] = depth
  M.stats.searched = M.stats.searched + 1
  if rec.n >= M.ROOM_MAX then return nil end
  local more, better = Gear().sum(base, "dig"), Gear().sum(base, "digTier")
  for L = depth, was + 1, -1 do
    local id, n, tier = M.holds(seed, room, cx, cz, L, more, better)
    if id then rec.c[k] = -depth; rec.n = rec.n + 1; return id, n, tier end
  end
  return nil
end

-- put a find in the bag -> what went in, how many, a bag item?
function M.give(o, id, n)
  local g = G()
  local item = g.itemOf(id)
  if item then
    local sh = g.shop()
    if sh and sh.st and sh.st.bag and (sh.st.bag[item] or 0) + n <= g.STACK and not g.pocketFull(item) then
      sh.st.bag[item] = (sh.st.bag[item] or 0) + n
      return id, n, true
    end
    M.stats.swapped = M.stats.swapped + 1
    id, n = "diamond", 2 -- (no room in the pocket)
  end
  S().add(o, id, n)
  return id, n, false
end

function M.show(id, n)
  pcall(function()
    local g = G()
    local item = g.itemOf(id)
    local row = item and g.BY_ITEM[item]
    local name = (item and g.nameOf(id)) or (D().MAT[id] and D().MAT[id].name) or id
    require("src.colosseum.plus.outpost.OutpostMade1").push("found", name, nil,
      { n = n, mat = (not item) and id or nil, goods = item and (M.ICON[item] or (row and row.icon) or { "gem", "#c0d0e0" }) or nil })
  end)
end

-- a change dug: before / after = the base's dig tables ("i:j" -> -1..-4) -> the finds { { id, n, tier } }
function M.dug(ed, before, after)
  local out = {}
  if not (M.ON and ed and ed.room and ed.o and ed.base and type(after) == "table") then return out end
  local keys = {}
  for k, L in pairs(after) do local b = type(before) == "table" and before[k] or 0; if L < b then keys[#keys + 1] = k end end
  table.sort(keys)
  local bag = false
  for _, k in ipairs(keys) do
    local i, j = k:match("^(%-?%d+):(%-?%d+)$")
    local id, n, tier
    if i then id, n, tier = M.search(ed.o, ed.room, ed.base, tonumber(i), tonumber(j), min(4, -after[k])) end
    if id then
      local isItem
      id, n, isItem = M.give(ed.o, id, n)
      bag = bag or isItem
      out[#out + 1] = { id = id, n = n, tier = tier }
      M.stats.finds = M.stats.finds + 1
      if tier == "rare" then M.stats.rare = M.stats.rare + 1 end
      M.show(id, n)
    end
  end
  if #keys > 0 then
    local st = G().store()
    if st then st.dirty = true end
    if bag then local sh = G().shop(); pcall(sh.save, sh) end -- (the bag and the outpost's record in one save, as a craft does)
  end
  return out
end

-- the load filter (OutpostState.clean)
function M.clean(d)
  if type(d) ~= "table" or type(d.rooms) ~= "table" then return nil end
  local seed = tonumber(d.seed)
  local out = { seed = seed and seed == seed and math.abs(seed) < 1e15 and floor(seed) or nil, rooms = {} }
  for room, r in pairs(d.rooms) do
    if type(room) == "string" and #room <= 64 and type(r) == "table" and type(r.c) == "table" then
      local q, cells = { n = 0, c = {} }, 0
      for k, v in pairs(r.c) do
        v = tonumber(v)
        if type(k) == "string" and #k <= 24 and k:match("^%-?%d+:%-?%d+$") and v and v == floor(v) and v ~= 0 and v >= -4 and v <= 4 and cells < M.CELL_CAP then
          q.c[k] = v; cells = cells + 1
          if v < 0 then q.n = q.n + 1 end
        end
      end
      out.rooms[room] = q
    end
  end
  return out
end

return M
