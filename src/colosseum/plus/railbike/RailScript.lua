-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAILBIKE round 1: the quest scripts' calls for THE ORRE RAIL LINE and BIKE TUNING (one "-- railbike1" line in
-- PlusScript's api, after SceneCam's). Quest files stay data + small scripts; the rules live in RailLine / BikeTune.
--   p.railOpen()                    the RAIL PASS owned (every station sells rides)
--   p.railGivePass()                the pass into KEY ITEMS (once) -> true when new
--   p.railDestinations(here)        -> labels, ids  (the served stations but `here`)
--   p.railTimetable(here)           -> { "TO PHENAC CITY  dep 10:40  arr 11:05", ... } (the + clock)
--   p.railBoard(here, toId)         sets the ride (rail.from / rail.to / rail.ride_n / rail.hijack) and warps Wes into the
--                                   passenger car (the car's own trigger runs the ride scene)
--   p.railRide()                    -> { from, to, fromTitle, toTitle, mins, hijack, n } of the ride under way (nil = none)
--   p.railArrive()                  ends the ride: Wes steps off at the destination office (its `at` spot), the ride cleared
--   p.bikeStats()                   -> "SPEED 1/3  HANDLING 0/3 ..."
--   p.bikeSlotLabels()              -> labels, slot ids (with the fitted part's name)
--   p.bikePartLabels(slot)          -> labels, part keys ("(none)" last)
--   p.bikeFit(slot, key|false)      fit / take off -> true
--   p.bikeOwns(key) / p.bikeGive(key)   own / give a part (a + item row in KEY ITEMS) -> true when new
--   p.trialBoard()                  -> lines of the best times ("R1  1:12.4  (MARK 1:10.0)")
--   p.trialSignUp()                 time trials on (bike.trials)
-- Original code.

local RL = require("src.colosseum.plus.railbike.RailLine")
local BT = require("src.colosseum.plus.railbike.BikeTune")
local M = {}
M.stats = { boards = 0, arrivals = 0, installs = 0 }

local function sess() local ok, B = pcall(require, "src.colosseum.plus.PlusBoot"); return ok and B.active or nil end
local function itemName(runner, key)
  local ok, s = pcall(function() return require("src.colosseum.plus.PlusContent").text(runner.content, "items", key .. "_name", "en") end)
  if ok and type(s) == "table" then s = table.concat(s, " ") end
  return ok and type(s) == "string" and s or key:upper()
end

function M.script(p, runner, th, host)
  M.stats.installs = M.stats.installs + 1
  BT.installRows()
  local store = runner.store
  local function cond(c)
    local s = sess()
    local PF = s and s.field
    if PF and PF.cond then local ok, r = pcall(PF.cond, PF, c, PF.field and PF:field()); if ok then return r end end
    return true
  end
  local function wait() if th.blocked then coroutine.yield() end return th.result end
  -- a warp whose arrival spot is set (PlusField's pendingWarp.at, as a + door's `to.at`)
  local function warpAt(room, entry, at)
    local s = sess()
    local PF = s and s.field
    th.blocked, th.result = true, nil
    if not (PF and PF.warp and PF:warp(room, entry or 1)) then th.blocked = false; return false end
    if at and PF.pendingWarp then PF.pendingWarp.at = { at[1], at[2], at[3] } end
    local function done() th.blocked = false end
    if host and host.afterWarp then host.afterWarp(done) elseif PF.pendingWarp then PF.pendingWarp.cb = done else th.blocked = false end
    return wait()
  end

  function p.railOpen() return store:flag(RL.PASS_FLAG) and true or false end
  function p.railGivePass()
    local had = store:flag(RL.PASS_FLAG)
    store:setFlag(RL.PASS_FLAG, true); th.changed = true
    if not had then p.say("plus.got_item", { item = itemName(runner, "rail_pass"), n = 1 }) end
    return not had
  end
  function p.railDestinations(here)
    local labels, ids = {}, {}
    for _, s in ipairs(RL.destinations(here, cond)) do labels[#labels + 1] = s.title; ids[#ids + 1] = s.id end
    return labels, ids
  end
  function p.railTimetable(here)
    local minute = 720
    pcall(function() minute = require("src.colosseum.plus.road.RoadPatch").clockMinutes() end)
    local out = {}
    for _, l in ipairs(RL.timetable(here, minute, cond)) do
      out[#out + 1] = ("%s%s  %s > %s"):format(l.to, l.halt and " (HALT)" or "", l.dep, l.arr)
    end
    return out
  end
  function p.railBoard(here, to)
    if not (RL.station(here) and RL.station(to)) then return false end
    local n = (tonumber(store:var("rail.ride_n")) or 0) + 1
    local hij = RL.hijackRoll(n, store:flag("rail.last_hijack"), math.random())
    store:setVar("rail.ride_n", n)
    store:setVar("rail.from", here); store:setVar("rail.to", to)
    store:setFlag("rail.hijack", hij)
    store:setFlag("rail.riding", true)
    th.changed = true
    M.stats.boards = M.stats.boards + 1
    RL.stats.rides = RL.stats.rides + 1
    -- railbike2: first the train seen from outside on R7's line (RailView), then the passenger car
    local RN = require("src.colosseum.plus.road.RoadNet")
    local rec = RN.record(store)
    local keep = rec.spot and {} or nil
    for k, v in pairs(rec.spot or {}) do keep[k] = v end
    -- cpol2 (coordinator: "the R7 view adds load every ride"): the train is watched from outside on the FIRST ride only (R7 is
    -- a big road to load); later rides go straight into the car (RailLine.VIEW = "always" brings it back every ride)
    if RL.VIEW == "always" or not store:flag("rail.view_seen") then
      local okV, eV = pcall(p.railView)
      if not okV then M.stats.viewErr = tostring(eV) end
      store:setFlag("rail.view_seen", true)
    else
      M.stats.viewSkipped = (M.stats.viewSkipped or 0) + 1
    end
    local r = warpAt(RL.CAR, RL.CAR_ENTRY)
    rec = RN.record(store)
    rec.spot = keep -- (Wes's spot on R7 as it was before the visit: the parked bike, where he got off)
    store.dirty = true
    return r
  end
  -- railbike2: the train on R7 (plus/railbike/RailView): a SceneCam watch from the signal box, the train panned past
  function p.railView()
    if RL.VIEW == false then return false end
    local RV = require("src.colosseum.plus.railbike.RailView")
    if not (runner.content.rooms and runner.content.rooms[RV.ROAD]) then return false end
    warpAt(RV.ROAD, RV.ENTRY)
    local RP = require("src.colosseum.plus.road.RoadPatch")
    local st
    for i = 1, 900 do
      st = RP.state
      local f = st and st.f
      if st and st.isSegment and f and f.rec and f.rec.name == RV.ROAD and not st.holdT and not (f.events and f.events.phase) then break end
      st = nil
      p.wait(0)
    end
    if not st then M.stats.viewErr = "no road state"; return false end
    local f = st.f
    f.playerHidden = true
    if f.partner then f.partner.hidden = true end
    if not RV.spawn(st) then return false end
    p.lock()
    p.sceneBars(true)
    if p.sceneTitle then p.sceneTitle("rail.scene_open") end
    local eye = RV.eye(st)
    local t = 0
    while true do
      local dt = (love and love.timer and love.timer.getDelta()) or (1 / 60)
      local more = RV.step(st, dt)
      local T = st.rbTrainView
      if T and T.front then p.sceneCam({ eye = eye, at = { T.front[1], T.frontY, T.front[2] }, secs = 0, raw = true }) end
      t = t + dt
      if not more or t > 9 then break end
      p.wait(0)
    end
    p.sceneEnd(0.3); p.wait(0.35); p.sceneBars(false)
    M.stats.views = (M.stats.views or 0) + 1
    return true
  end
  function p.railRide()
    if not store:flag("rail.riding") then return nil end
    local a, b = RL.station(store:var("rail.from")), RL.station(store:var("rail.to"))
    if not (a and b) then return nil end
    return { from = a.id, to = b.id, fromTitle = a.title, toTitle = b.title, mins = RL.runMinutes(a.id, b.id),
      hijack = store:flag("rail.hijack") and true or false, n = tonumber(store:var("rail.ride_n")) or 0 }
  end
  function p.railArrive(back)
    local id = back and store:var("rail.from") or store:var("rail.to")
    local s = RL.station(id) or RL.station("pyrite")
    store:setFlag("rail.last_hijack", store:flag("rail.hijack") and true or false)
    store:setFlag("rail.riding", false); store:setFlag("rail.hijack", false)
    th.changed = true
    M.stats.arrivals = M.stats.arrivals + 1
    RL.stats.arrivals = RL.stats.arrivals + 1
    return warpAt(s.room, 1, s.at)
  end
  -- railbike2: FARES (P$, the + money in the shop state: f.scripts.shop.st.money) and the party-scaled hijackers
  local function shopSt() local s = sess(); local ok, sh = pcall(function() return s.field:field().scripts.shop end); return ok and sh and sh.st or nil end
  function p.railFare(here, to) return RL.fare(here, to) end
  function p.railMoney() local st = shopSt(); return st and (st.money or 0) or 0 end
  function p.railPay(n)
    local st = shopSt()
    n = math.floor(tonumber(n) or 0)
    if not st or (st.money or 0) < n then return false end
    st.money = st.money - n
    M.stats.paid = (M.stats.paid or 0) + n
    return true
  end
  function p.railFight(id)
    local B = require("src.colosseum.plus.PlusBattle")
    local ref = "rail." .. tostring(id)
    local t = runner.content.trainers and runner.content.trainers[ref]
    if not t then return "failed" end
    local nm = require("src.colosseum.plus.PlusContent").text(runner.content, "rail", (tostring(t.name):gsub("^rail%.", "")), "en")
    local spec = B.trainerSpec(ref, t, type(nm) == "table" and table.concat(nm, " ") or tostring(nm or "CIPHER PEON"))
    local top = 0
    local okP, party = pcall(function() return host.party and host.party() or {} end)
    for _, m in ipairs(okP and party or {}) do top = math.max(top, tonumber(m.level) or 0) end
    for k, m in ipairs(spec.mons or {}) do m.level = RL.scaledLevel(m.level, top, k, #spec.mons) end
    M.stats.fights = (M.stats.fights or 0) + 1
    return runner:fight(th, spec)
  end
  -- railbike2: the passenger car's scenery in motion (plus/railbike/RailCar), one background thread at a time
  function p.railScenery()
    for _, t in ipairs(runner.threads or {}) do if t.ref == "rail.scenery" and not t.done then return false end end
    runner:start("rail.scenery", { interactive = false, fn = function(p2) require("src.colosseum.plus.railbike.RailCar").loop(p2) end })
    return true
  end
  -- bike tuning
  function p.bikeStats() return BT.statLine(store) end
  function p.bikeSlotLabels()
    local labels, ids = {}, {}
    for _, sl in ipairs(BT.SLOTS) do
      local k = BT.fitted(store, sl)
      labels[#labels + 1] = ("%s: %s"):format(BT.SLOT_TITLE[sl], k and itemName(runner, k) or "-")
      ids[#ids + 1] = sl
    end
    return labels, ids
  end
  function p.bikePartLabels(slot)
    local labels, keys = {}, {}
    for _, k in ipairs(BT.ownedFor(store, slot)) do labels[#labels + 1] = ("%s (LV %d)"):format(itemName(runner, k), BT.PARTS[k].level); keys[#keys + 1] = k end
    labels[#labels + 1] = "(NONE)"; keys[#keys + 1] = false
    return labels, keys
  end
  function p.bikeFit(slot, key) local ok = BT.fit(store, slot, key); th.changed = true; return ok end
  function p.bikeOwns(key) return BT.owns(store, key) end
  function p.bikeGive(key)
    local new = BT.give(store, key)
    th.changed = true
    if new then p.say("plus.got_item", { item = itemName(runner, key), n = 1 }) end
    return new
  end
  function p.bikePartName(key) return itemName(runner, key) end
  -- railbike2: TALLY builds parts from ORRE OUTPOSTS' materials (BUILD's OutpostState: of / count / take; BUILD r3's leave)
  function p.bikeCraftLabels()
    local OS = require("src.colosseum.plus.outpost.OutpostState")
    local o = OS.of(store)
    local labels, keys = {}, {}
    for _, k in ipairs(BT.CRAFT) do
      local r = BT.PARTS[k].recipe
      local need = {}
      for _, id in ipairs({ "metal", "plank", "glass" }) do if r[id] then need[#need + 1] = ("%s %d/%d"):format(id == "metal" and "IRON BAR" or id:upper(), OS.count(o, id), r[id]) end end
      labels[#labels + 1] = ("%s%s: %s"):format(itemName(runner, k), BT.owns(store, k) and " (HAVE)" or "", table.concat(need, ", "))
      keys[#keys + 1] = k
    end
    labels[#labels + 1] = "BACK"
    return labels, keys
  end
  function p.bikeCraft(key)
    local p0 = BT.PARTS[key]
    if not (p0 and p0.recipe) or BT.owns(store, key) then return "have" end
    local OS = require("src.colosseum.plus.outpost.OutpostState")
    local o = OS.of(store)
    if not BT.canCraft(o, key, OS.count) then return "short" end
    if not OS.take(o, p0.recipe) then return "short" end
    store.dirty = true
    p.bikeGive(key)
    M.stats.crafted = (M.stats.crafted or 0) + 1
    return "built"
  end
  function p.trialSignUp() store:setFlag(BT.TRIAL_FLAG, true); th.changed = true end
  function p.trialBoard()
    local list = {}
    for road, r in pairs(BT.trialRec(sess() or { store = store })) do
      if type(r) == "table" and r.best then list[#list + 1] = { road = road, t = r.best, runs = r.runs or 0 } end
    end
    table.sort(list, function(a, b) return a.road < b.road end)
    local out = {}
    for _, e in ipairs(list) do out[#out + 1] = ("%s  BEST %s  (%d runs)"):format(e.road, BT.fmt(e.t), e.runs) end
    return out
  end
end

return M
