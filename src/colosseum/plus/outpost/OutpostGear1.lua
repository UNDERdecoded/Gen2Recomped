-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, OUTPOST-UNLOCKS-1 (tag "-- outunlock1"; user 2026-12-30: "some useful things for the bases"): BASE GEAR, the
-- placed pieces that DO something (OutpostMore1's rows with `gear = { ... }`). Pure but for the session look-ups.
--   store n     every material's bag limit + n, from every outpost (OutpostState.add / OutpostGoods1.room)
--   heal s      A: the party is healed, the workers rest; again after s seconds (0 = at once)
--   parcel k    A: M.PARCEL[k], once in 20 hours of real time, once a save however many stand
--   plot k      the outpost's BERRY PLOTS + k            work k      its workers + k          tireless  its workers never tire
--   power n     n power with no worker (OutpostWork.power)                range k     dynamos and sources reach k times as far
--   repel / lure k   wild POKeMON on this road - k / + k, `switch` = A turns it on / off (p.off, saved with the piece)
--   wear n      a tool loses one use in n swings on this road (the best one counts)
--   xp k        BUILDER XP + k on this road               regrow k    gathering spots here grow back k sooner
--   dig k       more finds in the dug ground, digTier k = better ones (OutpostDig1)
-- Two of the SAME piece in an outpost do no more than one; different ones add up (M.CAP). A powered piece works only while it
-- has power. Nothing here gives money: parcels hold materials, which can't be sold.
local M = {}
M.ON = true
M.CAP = { work = 0.8, repel = 0.75, lure = 0.6, regrow = 0.5, xp = 0.25, dig = 0.7, digTier = 0.25, plot = 1.0, store = 1500 }
M.PARCEL = { small = { berry = 10, fibre = 10, wood = 10, rope = 2 }, big = { steel = 4, glass = 6, metal = 6, diamond = 1 } }
M.PARCEL_EVERY = 20 * 3600
M.stats = { heals = 0, parcels = 0, rolls = 0, spared = 0 }
M.testNow, M.testRoom = nil, nil

local floor, max, min = math.floor, math.max, math.min
local function D() return require("src.colosseum.plus.outpost.OutpostData") end
local function W() return require("src.colosseum.plus.outpost.OutpostWork") end
local function G() return require("src.colosseum.plus.outpost.OutpostGoods1") end
local function now() return M.testNow or os.time() end

-- the outpost on the road the player is on
function M.here(o)
  if not (o and o.bases) then return nil end
  if M.testRoom then return o.bases[M.testRoom] end
  local O = package.loaded["src.colosseum.plus.outpost.Outpost"]
  if not (O and O.st) then return nil end
  local ok, room = pcall(O.roomName, O.st)
  return ok and room and o.bases[room] or nil
end

-- the working gear of an outpost, each build once -> { [build id] = gear }
function M.active(base)
  local out = {}
  if not (M.ON and base) then return out end
  local Dt, pw = D(), nil
  for _, p in ipairs(base.pieces or {}) do
    local bd = p and Dt.BUILD[p.b]
    if bd and bd.gear and not p.off and not out[p.b] then
      local on = true
      if Dt.POWER.use[p.b] then pw = pw or W().power(base); on = pw.on[p.n] or false end
      if on then out[p.b] = bd.gear end
    end
  end
  return out
end
function M.sum(base, key)
  local s = 0
  for _, g in pairs(M.active(base)) do s = s + (tonumber(g[key]) or 0) end
  return min(M.CAP[key] or s, s)
end

-- ---- effects ------------------------------------------------------------------------------------------------------------------
-- a material's bag limit (each storage piece once, whichever outpost it stands in)
function M.cap(o)
  local base = D().BAG_MAX
  if not (M.ON and o and o.bases) then return base end
  local seen, s = {}, 0
  for _, b in pairs(o.bases) do
    for _, p in ipairs(b.pieces or {}) do
      local bd = p and D().BUILD[p.b]
      if bd and bd.gear and bd.gear.store and not seen[p.b] then seen[p.b] = true; s = s + bd.gear.store end
    end
  end
  return base + min(M.CAP.store, s)
end

-- the extra speed of a machine of build kind `kind` -> a factor (1 = plain), tireless?
function M.boost(base, kind)
  local k = M.sum(base, "work")
  local tireless = false
  for _, g in pairs(M.active(base)) do if g.tireless then tireless = true end end
  if kind == "dynamo" then k = 0 end -- (its rate is its power: a lamp that needs it may not feed it)
  if kind == "plot" then k = k + M.sum(base, "plot") end
  return 1 + k, tireless
end

function M.regrowK(base) return 1 - M.sum(base, "regrow") end

-- the encounter rate's factor on this road
function M.wildK(base) return max(0.1, 1 - M.sum(base, "repel") + M.sum(base, "lure")) end

-- does this swing cost the tool a use?
function M.wears(o)
  local n = 1
  for _, g in pairs(M.active(M.here(o))) do n = max(n, g.wear or 1) end
  if n <= 1 then return true end
  o.stats = o.stats or {}
  o.stats.gwear = ((tonumber(o.stats.gwear) or 0) + 1) % n
  if o.stats.gwear == 0 then return true end
  M.stats.spared = M.stats.spared + 1
  return false
end

-- BUILDER XP with this road's extra; the parts of a point are kept (one unit gathered pays 1 point)
function M.xp(o, amount)
  local k = M.sum(M.here(o), "xp")
  if k <= 0 or not o.stats then return amount end
  local part = (tonumber(o.stats.gxp) or 0) + floor(amount * k * 100 + 0.5)
  local more = floor(part / 100)
  o.stats.gxp = part - more * 100
  return amount + more
end

-- an automatic collector's day: how much of its kind is left / used (a day starts with its first unit)
function M.dayLeft(o, kind, perDay)
  o.stats = o.stats or {}
  local t, from = now(), tonumber(o.stats["gd_" .. kind])
  if from and from > t then from = t; o.stats["gd_" .. kind] = t end
  if not from or t - from >= 86400 then return perDay end
  return max(0, perDay - (tonumber(o.stats["gn_" .. kind]) or 0))
end
function M.dayUse(o, kind, n)
  local t, from = now(), tonumber(o.stats["gd_" .. kind])
  if not from or t - from >= 86400 then o.stats["gd_" .. kind] = t; o.stats["gn_" .. kind] = 0 end
  o.stats["gn_" .. kind] = (tonumber(o.stats["gn_" .. kind]) or 0) + n
end

-- ---- A at a piece ----------------------------------------------------------------------------------------------------------------
-- -> ok, the words to show
function M.use(o, base, p)
  local bd = D().BUILD[p.b]
  local g = bd and bd.gear
  if not g then return false, "" end
  o.stats = o.stats or {}
  if g.heal then
    local key = "gh_" .. g.heal
    local t, last = now(), tonumber(o.stats["gh_" .. g.heal])
    if last and last > t then last = t; o.stats[key] = t end -- (the clock was turned back)
    if g.heal > 0 and last and t - last < g.heal then
      local left = g.heal - (t - last)
      return false, ("You rested here not long ago. Again in %d min."):format(max(1, math.ceil(left / 60)))
    end
    local sh = G().shop()
    if not (sh and sh.heal) then return false, "There is nobody to rest." end
    if g.heal > 0 then o.stats[key] = t end
    if g.heal < 600 then for _, m in pairs(base and base.machines or {}) do if m.worker then m.worker.shift = 0 end end end
    sh:heal()
    M.stats.heals = M.stats.heals + 1
    return true, g.heal < 600 and "You rest a while. Your party is healed, your workers wake fresh." or "You rest by the fire. Your party is healed."
  end
  if g.parcel then
    local key = "gp_" .. g.parcel
    local t, last = now(), tonumber(o.stats[key])
    if last and last > t then last = t; o.stats[key] = t end
    if last and t - last < M.PARCEL_EVERY then
      return false, ("Nothing new yet. Come back in %d h."):format(max(1, math.ceil((M.PARCEL_EVERY - (t - last)) / 3600)))
    end
    o.stats[key] = t
    local S = require("src.colosseum.plus.outpost.OutpostState")
    local keys, parts = {}, {}
    for id in pairs(M.PARCEL[g.parcel]) do keys[#keys + 1] = id end
    table.sort(keys)
    for _, id in ipairs(keys) do
      local n = M.PARCEL[g.parcel][id]
      S.add(o, id, n)
      parts[#parts + 1] = ("%d %s"):format(n, D().MAT[id].name)
    end
    M.stats.parcels = M.stats.parcels + 1
    return true, "A parcel: " .. table.concat(parts, ", ") .. "."
  end
  if g.switch then
    p.off = (not p.off) or nil
    return true, ("The %s is %s."):format(bd.name, p.off and "OFF" or "ON")
  end
  return true, bd.does or bd.name
end

function M.act(f, rec)
  local O = require("src.colosseum.plus.outpost.Outpost")
  local o = O.state()
  local base = o.bases[O.roomName(O.st)]
  local p = require("src.colosseum.plus.outpost.OutpostState").pieceAt(base, rec.p.n) or rec.p
  local ok, text = M.use(o, base, p)
  O.store().dirty = true
  pcall(function() require("src.colosseum.ColosseumAudio").play(ok and 0x3CA or 0x47, f and f.cache) end)
  O.session():toast(text, 4)
  return true
end

-- ---- wraps ------------------------------------------------------------------------------------------------------------------------
function M.wrapWild(B)
  if not B or B._outunlock1 or not B.roll then return false end
  B._outunlock1 = true
  local oRoll = B.roll
  local t0, k0, room0 = nil, 1, nil
  B.roll = function(state, dist, rate, ...)
    if M.ON then
      local O = package.loaded["src.colosseum.plus.outpost.Outpost"]
      local st, t = O and O.st, now()
      if M.testNow or t ~= t0 or st ~= room0 then -- (once a second, and on a new road)
        t0, room0, k0 = t, st, 1
        local ok, k = pcall(function() return M.wildK(M.here(M.testState or O.state())) end)
        if ok then k0 = k end
      end
      if k0 ~= 1 then rate = (rate or B.RATE) * k0; M.stats.rolls = M.stats.rolls + 1 end
    end
    return oRoll(state, dist, rate, ...)
  end
  return true
end
function M.install() pcall(function() M.wrapWild(require("src.colosseum.plus.PlusBattle")) end) end

return M
