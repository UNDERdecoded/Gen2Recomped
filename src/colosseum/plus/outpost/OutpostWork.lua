-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS (BUILD round 1, COLOSSEUM_PLUS.md 43.5): POKeMON WORK and the MACHINES. Pure (no love.*).
--
-- A machine record (OutpostState): { q = { recipe ids, in order }, cur = recipe id | nil, prog = s done of cur, fuel = burns
-- left, out = { [mat] = n } (made, waiting to be collected), worker = { species, pid, name, level, happy, types = { ids },
-- shift = s worked since its last rest } | nil, real = os.time of the last step, hand = true while Wes works it }.
-- M.step(o, base, n, m, dt) runs it dt seconds: the current recipe's inputs are taken when it starts (from the bag: the
-- base shares Wes's CRAFTING BAG), a furnace / kiln burns one fuel per smelt (charcoal 2 smelts, timber 1), the output
-- lands in m.out; the worker's RATE (M.rate) scales the speed; no worker and no hand = it stands still.
-- M.catchUp(...) = the same with the real seconds since m.real (capped: WORK.awayCap_real) - the base worked on while
-- Wes was away or the game was closed.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
local floor, max, min = math.floor, math.max, math.min

local TYPE_ID = { NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5, BUG = 6, GHOST = 7, STEEL = 8,
  FIRE = 10, WATER = 11, GRASS = 12, ELECTRIC = 13, PSYCHIC = 14, ICE = 15, DRAGON = 16, DARK = 17 }
M.TYPE_ID = TYPE_ID

local function hasType(types, name)
  local id = TYPE_ID[name]
  for _, t in ipairs(types or {}) do if t == id or t == name then return true end end
  return false
end

-- how well a worker (or nobody: nil) runs machine kind `kind` -> rate (0 = cannot), why ("main" | "alt" | "hand" | "type")
function M.rate(kind, worker, hand)
  local mc = D.MACHINES[kind]
  if not mc then return 0, "kind" end
  local W = D.WORK
  local base, why = 0, "type"
  if worker then
    for _, t in ipairs(mc.power or {}) do if hasType(worker.types, t) then base, why = W.main, "main" end end
    if base == 0 then for _, t in ipairs(mc.alt or {}) do if hasType(worker.types, t) then base, why = W.alt, "alt" end end end
  end
  if base == 0 then
    if hand then return W.hand, "hand" end
    return 0, why
  end
  local lv = max(0, (tonumber(worker.level) or 10) - 10)
  local r = base + lv * W.levelK + (min(255, tonumber(worker.happy) or 70) / 255) * W.happyK
  if (worker.shift or 0) >= W.tire then r = r * 0.5 end
  if hand then r = r + W.hand * 0.5 end
  return min(W.maxRate, r), why
end

-- the first queued recipe whose inputs are in the bag (and fuel, for a fuelled machine) -> recipe | nil, why
local function nextRecipe(o, m, mc)
  for i, id in ipairs(m.q or {}) do
    local r = D.RECIPE[id]
    if r and S.has(o, r.need) then
      local fuelNeed = mc.fuel and (r.fuel or 0) > 0
      if not fuelNeed or (m.fuel or 0) >= r.fuel or M.fuelAvailable(o) then return r, i end
      return nil, "fuel"
    end
  end
  return nil, (#(m.q or {}) == 0) and "idle" or "mats"
end

function M.fuelAvailable(o) for id in pairs(D.FUEL) do if (o.bag[id] or 0) > 0 then return id end end return nil end

local function burn(o, m, need)
  while (m.fuel or 0) < need do
    local id = M.fuelAvailable(o)
    if not id then return false end
    S.add(o, id, -1)
    m.fuel = (m.fuel or 0) + D.FUEL[id]
  end
  m.fuel = m.fuel - need
  return true
end

-- run machine `m` (kind) for dt seconds -> made (count of finished recipes), status ("work" | "idle" | "mats" | "fuel" |
-- "nopower")
function M.step(o, kind, m, dt, hand)
  local mc = D.MACHINES[kind]
  if not mc then return 0, "kind" end
  m.out = m.out or {}
  local rate = M.rate(kind, m.worker, hand)
  local boost = m.boost or 1 -- outunlock1: the outpost's gear (set by Outpost.stepMachines, never saved)
  if mc.grows then
    -- a berry plot: grows berries while tended (a Grass worker, or slowly by itself at the hand rate)
    rate = (rate > 0 and rate or D.WORK.hand) * boost
    m.prog = (m.prog or 0) + dt * rate
    local made = 0
    if mc.perDay then -- outunlock1: an automatic collector's daily limit (counted for the whole save)
      local left = require("src.colosseum.plus.outpost.OutpostGear1").dayLeft(o, kind, mc.perDay)
      local room = min(floor((30 - (m.out[mc.grows] or 0)) / 2), floor(left / 2))
      local k = min(floor(m.prog / mc.growSecs), max(0, room))
      if k > 0 then m.out[mc.grows] = (m.out[mc.grows] or 0) + 2 * k; require("src.colosseum.plus.outpost.OutpostGear1").dayUse(o, kind, 2 * k) end
      m.prog = min(m.prog - k * mc.growSecs, mc.growSecs) -- (full or spent for today: it waits)
      if m.worker then m.worker.shift = (m.worker.shift or 0) + dt end
      return k, "work"
    end
    while m.prog >= mc.growSecs do m.prog = m.prog - mc.growSecs; m.out[mc.grows] = min(30, (m.out[mc.grows] or 0) + 2); made = made + 1 end
    if m.worker then m.worker.shift = (m.worker.shift or 0) + dt end
    return made, "work"
  end
  if rate <= 0 then m.status = "nopower"; return 0, "nopower" end
  if mc.generator then -- power: the dynamo makes no goods; its worker's rate is its supply (M.power)
    if m.worker then m.worker.shift = (m.worker.shift or 0) + dt end
    m.status = "work"
    return 0, "work"
  end
  local made, left, status = 0, dt * rate * boost, "work"
  local guard = 0
  while left > 0 and guard < 500 do
    guard = guard + 1
    if not m.cur then
      local r, why = nextRecipe(o, m, mc)
      if not r then status = why; break end
      if mc.fuel and (r.fuel or 0) > 0 and not burn(o, m, r.fuel) then status = "fuel"; break end
      S.take(o, r.need)
      table.remove(m.q, why) -- (the queued order is used up: `why` = its index)
      m.cur, m.prog = r.id, 0
    end
    local r = D.RECIPE[m.cur]
    local need = (r and r.secs or 10) - (m.prog or 0)
    if left >= need then
      left = left - need
      m.out[r.out[1]] = (m.out[r.out[1]] or 0) + (r.out[2] or 1)
      m.cur, m.prog = nil, 0
      made = made + 1
      m.made = (m.made or 0) + 1
    else
      m.prog = (m.prog or 0) + left
      left = 0
    end
  end
  if m.worker and status == "work" then m.worker.shift = (m.worker.shift or 0) + dt end
  m.status = status
  return made, status
end

-- the real seconds since the last step (the game closed / Wes elsewhere), capped -> made
function M.catchUp(o, kind, m, nowReal)
  local last = tonumber(m.real) or nowReal
  local dt = max(0, min(D.WORK.awayCap_real, (nowReal or last) - last))
  m.real = nowReal
  if dt <= 0 or not m.worker then return 0, dt end
  return (M.step(o, kind, m, dt, false)), dt
end

-- collect a machine's output into the bag -> { [mat] = n }
function M.collect(o, m)
  local got = {}
  for mat, n in pairs(m.out or {}) do if n > 0 then S.add(o, mat, n); got[mat] = n end end
  m.out = {}
  return got
end

-- a worker record from a party member (FieldParty member) and its species' types (ids)
function M.workerOf(member, types)
  if not member then return nil end
  return { species = member.species, pid = member.pid or 0, name = member.name or member.nick or ("#" .. tostring(member.species)),
    level = member.level or 5, happy = member.happiness or member.happy or member.friendship or 70, types = { types and types[1], types and types[2] }, shift = 0 }
end

-- POWER (doc 43.6): a base's supply / demand and which powered pieces are ON -> { supply, demand, on = { [n] = true },
-- gens = { [n] = supply }, fed = { [n] = true } (in range of a running dynamo) }
function M.power(base)
  local P = D.POWER
  local out = { supply = 0, demand = 0, used = 0, on = {}, gens = {}, fed = {} }
  if not base then return out end
  local gens = {}
  local reach = P.RANGE -- outunlock1: a POWER PYLON
  for _, p in ipairs(base.pieces or {}) do
    local bd = D.BUILD[p.b]
    if bd and bd.machine == "dynamo" then
      local m = base.machines and base.machines[p.n]
      local r = m and m.worker and M.rate("dynamo", m.worker, false) or 0
      local s = floor(P.SUPPLY_BASE * r + 0.5)
      out.gens[p.n] = s
      if s > 0 then gens[#gens + 1] = p; out.supply = out.supply + s end
    elseif bd and bd.gear and bd.gear.power then -- outunlock1: a source with no worker
      out.gens[p.n] = bd.gear.power
      gens[#gens + 1] = p; out.supply = out.supply + bd.gear.power
    elseif bd and bd.gear and bd.gear.range then reach = P.RANGE * bd.gear.range end
  end
  local want = {}
  for _, p in ipairs(base.pieces or {}) do
    local use = P.use[p.b]
    if use then
      out.demand = out.demand + use
      for _, g in ipairs(gens) do if (p.x - g.x) ^ 2 + (p.z - g.z) ^ 2 <= reach * reach then out.fed[p.n] = true end end
      if out.fed[p.n] then want[#want + 1] = { p = p, use = use, pr = P.priority[p.b] or 9 } end
    end
  end
  table.sort(want, function(a, b) if a.pr ~= b.pr then return a.pr < b.pr end return a.p.n < b.p.n end)
  local left = out.supply
  for _, w in ipairs(want) do if w.use <= left then left = left - w.use; out.on[w.p.n] = true; out.used = out.used + w.use end end
  return out
end

-- the progress of the current recipe 0..1 (HUD bars)
function M.progress(m)
  local r = m and m.cur and D.RECIPE[m.cur]
  if not r then return 0 end
  return max(0, min(1, (m.prog or 0) / (r.secs or 10)))
end

return M
