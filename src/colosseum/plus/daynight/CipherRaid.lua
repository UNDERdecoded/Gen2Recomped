-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DAYNIGHT round 1: CIPHER RAIDS - a world event on a schedule (COLOSSEUM_PLUS.md 44.5).
--
-- Cipher's leftover cells take over a town building for a few hours: two lookouts at the door, a peon inside and a
-- RAID CAPTAIN at the back. Wes clears it (the lookouts and the peon by sight, the captain by talking to him); the captain
-- escapes and the building is free again until the next raid. The people and their `when` are plain + data
-- (overlays/*_dn.lua, quests/dnraid.lua); this module is the schedule and the bookkeeping:
--
--   * the day is cut into SLOT_MIN slots (6 h); each slot is a raid with odds CHANCE (per save: the save's own seed),
--     at one of the TARGETS (pure: M.at(seed, day, minute) -> { occ, target } | nil);
--   * raids open once Wes has broken Cipher's first roadblock on R2 (GATE_FLAG) - before that the world is quiet;
--   * a cleared raid stays cleared for its slot (+ flag "dnraid.clr_<occ>"); a new raid at a target re-arms its trainers
--     (their "dnraid.beat_<id>" flags cleared when the occurrence changes);
--   * condition { raid = "<target>" } (DayClock / PlusCond): that target holds a live, uncleared raid now.
-- A developer / test override: M.force = { target = id, occ = n } (FIXTURE runs), M.off = true (no raids).

local M = {}
M.SLOT_MIN = 360
M.CHANCE = 0.45
-- daynight2: the slots are GAME hours (DayClock). Under NORMAL a 6 h slot is 45 real minutes, so 0.45 would mean a raid every
-- ~100 real minutes: NORMAL rolls CHANCE_NORMAL (about one raid per 3 real hours, each lasting 45 real minutes)
M.CHANCE_NORMAL = 0.25
function M.chance() local ok, DC = pcall(require, "src.colosseum.plus.daynight.DayClock"); return (ok and DC.mode() == "normal") and M.CHANCE_NORMAL or M.CHANCE end
M.GATE_FLAG = "road_r2.block_cleared"
M.stats = { checks = 0, resets = 0, reveals = 0 }

-- the raided buildings: the town room (disc, by reference), the building's own room, the trainers to re-arm
M.TARGETS = {
  { id = "phenac_mart", town = "M1_out", room = "M1_shop_1F", title = "PHENAC MART", place = "Phenac City",
    trainers = { "pm_g1", "pm_g2", "pm_peon", "pm_captain" } },
  { id = "agate_mart", town = "M3_out", room = "M3_shop_1F", title = "AGATE MART", place = "Agate Village",
    trainers = { "am_g1", "am_g2", "am_peon", "am_captain" } },
  { id = "stand_diner", town = "S1_out", room = "S1_shop_1F", title = "THE STAND's DINER", place = "Outskirt Stand",
    trainers = { "sd_g1", "sd_g2", "sd_peon", "sd_captain" } },
}
function M.target(id) for _, t in ipairs(M.TARGETS) do if t.id == id then return t end end return nil end

-- a small integer hash (pure, stable across Lua versions)
function M.hash(a, b, c)
  local h = 5381
  for _, v in ipairs({ a or 0, b or 0, c or 0 }) do
    v = math.floor(v) % 4294967296
    for _ = 1, 4 do
      h = (h * 33 + (v % 256)) % 2147483647 -- (exact in doubles: < 2^38)
      v = math.floor(v / 256)
    end
  end
  h = (h * 48271) % 2147483647
  return (h * 48271) % 2147483647
end

-- the real day number (days since 1970, local), the clock's minute
function M.day() return require("src.colosseum.plus.daynight.DayClock").dayIndex() end -- daynight2: the GAME day (DayClock)

-- pure: the raid of the slot holding `minute` on `day` for this seed (nil = a quiet slot)
function M.at(seed, day, minute, chance)
  local slot = math.floor((minute % 1440) / M.SLOT_MIN)
  local occ = day * math.floor(1440 / M.SLOT_MIN) + slot
  local h = M.hash(seed or 1, occ, 7)
  if (h % 1000) / 1000 >= (chance or M.CHANCE) then return nil end
  local t = M.TARGETS[(math.floor(h / 1000) % #M.TARGETS) + 1]
  local startMin = slot * M.SLOT_MIN
  return { occ = occ, target = t.id, t = t, from = startMin, to = startMin + M.SLOT_MIN }
end

-- the next raids from now (journal): up to n slots ahead
function M.upcoming(seed, day, minute, n)
  local out = {}
  local per = math.floor(1440 / M.SLOT_MIN)
  local slot = math.floor((minute % 1440) / M.SLOT_MIN)
  for k = 1, (n or 8) do
    local s = slot + k
    local d = day + math.floor(s / per)
    local r = M.at(seed, d, (s % per) * M.SLOT_MIN, M.chance())
    if r then r.inSlots = k; out[#out + 1] = r end
  end
  return out
end

-- the save's raid record (seed made once)
function M.rec(store)
  local doc = store and store.doc
  if not doc then return nil end
  doc.daynight = type(doc.daynight) == "table" and doc.daynight or {}
  local d = doc.daynight
  if type(d.seed) ~= "number" then d.seed = math.random(1, 2 ^ 30); store.dirty = true end
  d.raids = type(d.raids) == "table" and d.raids or {}
  return d
end

-- the live raid now (nil when none / gated / off); ctx.flag reads + flags
function M.current(store, flagFn)
  if M.off then return nil end
  if M.force then local t = M.target(M.force.target); return t and { occ = M.force.occ or 1, target = t.id, t = t, forced = true, from = 0, to = 1440 } or nil end
  flagFn = flagFn or (store and function(k) return store:flag(k) end)
  if flagFn and not flagFn(M.GATE_FLAG) then return nil end
  local d = M.rec(store)
  if not d then return nil end
  local DC = require("src.colosseum.plus.daynight.DayClock")
  return M.at(d.seed, M.day(), DC.minute(), M.chance())
end

function M.clearedFlag(occ) return "dnraid.clr_" .. tostring(occ) end

-- PlusCond / DayClock: { raid = id } holds
function M.activeFor(id, ctx)
  M.stats.checks = M.stats.checks + 1
  local store = M.session and M.session.store
  local flagFn = ctx and ctx.flag or (store and function(k) return store:flag(k) end)
  local cur = M.current(store, flagFn)
  if not cur or cur.target ~= id then return false end
  if flagFn and flagFn(M.clearedFlag(cur.occ)) then return false end
  return true
end

-- per frame (DayNight.tick): re-arm a target's trainers when a NEW raid begins there; the reveal scene on arrival
function M.tick(session, f)
  M.session = session
  local store = session and session.store
  if not store then return end
  local cur = M.current(store)
  -- published for the quest scripts (they have no require): the live raid's target / occurrence
  local tgt, occ = cur and not store:flag(M.clearedFlag(cur.occ)) and cur.target or false, cur and cur.occ or false
  if store:var("dnraid.cur_target") ~= tgt or store:var("dnraid.cur_occ") ~= occ then store:setVar("dnraid.cur_target", tgt); store:setVar("dnraid.cur_occ", occ) end
  if not cur then return end
  local d = M.rec(store)
  local key = cur.target
  if d.raids[key] ~= cur.occ then
    d.raids[key] = cur.occ
    for _, tid in ipairs(cur.t.trainers) do store:setFlag("dnraid.beat_" .. tid, false) end
    store.dirty = true
    M.stats.resets = M.stats.resets + 1
  end
  -- the takeover scene: the first time Wes is in the raided town during this raid
  if f and f.rec and f.rec.name == cur.t.town and not store:flag(M.clearedFlag(cur.occ)) and not store:flag("dnraid.seen_" .. cur.occ) then
    local pf = session.field
    if pf and pf:idle(f) and not (f.events and f.events.phase) and pf.npcIndex and pf.npcIndex["dnr_" .. cur.t.id .. "_g1"] then
      M.tried = M.tried or {}
      M.tried[cur.occ] = (M.tried[cur.occ] or 0) + 1
      if M.tried[cur.occ] > 3 then return end -- (a scene that cannot start never loops)
      M.stats.reveals = M.stats.reveals + 1
      session.runner:start("dnraid.reveal", { interactive = true, arg = { target = cur.t.id, occ = cur.occ } })
    end
  end
end

-- journal lines: the live raid and the next ones
function M.lines(session)
  local store = session and session.store
  local out = {}
  local d = M.rec(store)
  if not d then return out end
  if store and not store:flag(M.GATE_FLAG) and not M.force then
    out[#out + 1] = { text = "No raids yet - Cipher's cells lie low until their R2 roadblock falls.", dim = true }
    return out
  end
  local DC = require("src.colosseum.plus.daynight.DayClock")
  local now = DC.minute()
  local cur = M.current(store)
  if cur then
    local cleared = store:flag(M.clearedFlag(cur.occ))
    local left = math.max(0, cur.to - (now % 1440))
    out[#out + 1] = { text = ("%s - %s (%s)"):format(cur.t.title, cleared and "CLEARED" or "UNDER CIPHER RAID", cur.t.place), on = not cleared, done = cleared }
    if not cleared then out[#out + 1] = { text = ("  Cipher holds it for %dh %02dm more."):format(math.floor(left / 60), math.floor(left % 60)), dim = true } end
  else
    out[#out + 1] = { text = "No raid right now.", dim = true }
  end
  for _, r in ipairs(M.upcoming(d.seed, M.day(), now, 4)) do
    local inMin = r.inSlots * M.SLOT_MIN - (now % M.SLOT_MIN)
    out[#out + 1] = { text = ("  Rumour: %s in about %dh"):format(r.t.place, math.max(1, math.floor(inMin / 60 + 0.5))), dim = true }
    if #out >= 5 then break end
  end
  out[#out + 1] = { text = ("Raids cleared: %d"):format(store:var("dnraid.clears") or 0), dim = true }
  return out
end

return M
