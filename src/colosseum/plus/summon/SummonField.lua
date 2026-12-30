-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL (SUMMON round 1, COLOSSEUM_PLUS.md 45): THE FIELD SIDE.
--
-- It plugs into BUILD's ORRE OUTPOSTS (plus/outpost, COLOSSEUM_PLUS.md 43) through their DATA TABLES and a few run-time wraps - no line
-- of an outpost file is changed:
--   * OutpostData: the BLANK TOME material (+ its bench recipe), the SUMMONING SIGNAL buildable (+ its bench recipe) - so
--     the bag, the CRAFT tab, the BUILD tab, the ghost / grid / turn / red-green placement, the plot rules (ROADS ONLY),
--     pick up, saving and the online base string all take them as their own;
--   * Outpost.act: A at a placed SIGNAL (act "summon") starts the signal's script (M.signalScript, a + script thread: the
--     game's own boxes and choices, so pad / keyboard / touch all work);
--   * Outpost.tick / Outpost.draw3d: the signal's glow (ready / resting), the summoning effects (rings of fire, a pillar of
--     light, sparks, the dust), the boss taking shape on the dais (follow/Follow's builder: its own disc model);
--   * OutpostChunks.static: a signal is never batched (it glows and animates);
--   * Outpost.gather: an ORE ROCK hit may turn up a BLANK TOME (1 %).
-- Elsewhere: PlusBattle.finish (wrapped at install: a won road wild battle may drop a TIER I tome, 2 %), the BATTLE HALL's
-- BP CLERK (its talk script wrapped: SUMMONING TOMES for BP), the JOURNAL's SIGNAL tab (M.drawJournal).
-- Hooks (one "-- summon1" line each): PlusBoot newSession (M.install), PlusScript api (M.script: p.summonFight /
-- p.giveTome), PlusBattle.start (SummonBattle.attach), PlusJournal (the SIGNAL tab + its draw).

local D = require("src.colosseum.plus.summon.SummonData")
local S = require("src.colosseum.plus.summon.SummonState")

local M = {}
M.ON = true
M.stats = { installs = 0, scripts = 0, summons = 0, wins = 0, losses = 0, eggs = 0, drops = 0, vendor = 0, inscribed = 0, fx = 0, bodies = 0 }
M.fxs = {}      -- active signal effects: [key] = { rec, phase = "charge" | "burst" | "after", t }
M.body = nil    -- the boss taking shape on the dais { fo, fake, rec, t }

local floor, max, min, sin, cos, pi, rad, deg, atan2 = math.floor, math.max, math.min, math.sin, math.cos, math.pi, math.rad, math.deg, math.atan2

local function session() local B = package.loaded["src.colosseum.plus.PlusBoot"]; return B and B.active end
local function fieldOf(s) s = s or session(); return s and s.field and s.field:field() end
local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ summon: %s", s) end) end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
M.SOUNDS = { hum = 0x41, charge = 0x3CA, burst = 0x2C, refuse = 0x47 }

function M.record(s) s = s or session(); return s and s.store and S.of(s.store) end

-- ---- the purse: disc items (the bag) + the outpost bag ---------------------------------------------------------------------
function M.inv(f)
  local shop = f and f.scripts and f.scripts.shop
  local OS = require("src.colosseum.plus.outpost.OutpostState")
  local OP = require("src.colosseum.plus.outpost.Outpost")
  local o = OP.state()
  return {
    count = function(id) return shop and shop.st and shop.st.bag and shop.st.bag[id] or 0 end,
    take = function(id, n) if shop then shop:add(id, -n) end end,
    give = function(id, n) if shop then shop:add(id, n) end end,
    mat = function(m) return o and OS.count(o, m) or 0 end,
    matTake = function(m, n) if o then OS.add(o, m, -n) end end,
    matGive = function(m, n) if o then OS.add(o, m, n) end end,
  }
end

function M.itemName(f, id)
  local shop = f and f.scripts and f.scripts.shop
  local ok, n = pcall(function() return shop and shop:itemName(id) end)
  if ok and type(n) == "string" and n ~= "" then return n:upper() end
  return D.itemLabel(id)
end
function M.matName(m)
  if m == D.BLANK then return D.BLANK_MAT.name end
  local ok, OD = pcall(require, "src.colosseum.plus.outpost.OutpostData")
  local mm = ok and OD.MAT[m]
  return mm and mm.name or tostring(m)
end
-- "NUGGET x2 (3), IRON BAR x4 (1)" from a cost (have counts in brackets)
function M.costLine(f, cost, inv)
  local parts = {}
  for _, e in ipairs(D.sorted(cost.items or {})) do parts[#parts + 1] = ("%s x%d (%d)"):format(M.itemName(f, e[1]), e[2], inv and inv.count(e[1]) or 0) end
  for _, e in ipairs(D.sorted(cost.mats or {})) do parts[#parts + 1] = ("%s x%d (%d)"):format(M.matName(e[1]), e[2], inv and inv.mat(e[1]) or 0) end
  return table.concat(parts, ", ")
end
function M.gainLine(f, items, mats)
  local parts = {}
  for _, e in ipairs(D.sorted(items or {})) do parts[#parts + 1] = ("%s x%d"):format(M.itemName(f, e[1]), e[2]) end
  for _, e in ipairs(D.sorted(mats or {})) do parts[#parts + 1] = ("%s x%d"):format(M.matName(e[1]), e[2]) end
  return table.concat(parts, ", ")
end

-- ---- registration into BUILD's tables (idempotent) -------------------------------------------------------------------------
function M.registerOutpost(OD)
  OD = OD or require("src.colosseum.plus.outpost.OutpostData")
  if not OD.MAT[D.BLANK_MAT.id] then
    local m = {}
    for k, v in pairs(D.BLANK_MAT) do m[k] = v end
    OD.MATS[#OD.MATS + 1] = m; m.ix = #OD.MATS; OD.MAT[m.id] = m
  end
  for _, src in ipairs({ D.BLANK_RECIPE, D.SIGNAL_RECIPE }) do
    if not OD.RECIPE[src.id] then
      local r = {}
      for k, v in pairs(src) do r[k] = v end
      OD.RECIPES[#OD.RECIPES + 1] = r; r.ix = #OD.RECIPES; OD.RECIPE[r.id] = r
    end
  end
  if not OD.BUILD[D.SIGNAL_BUILD.id] then
    local b = {}
    for k, v in pairs(D.SIGNAL_BUILD) do b[k] = v end
    OD.BUILDS[#OD.BUILDS + 1] = b; b.ix = #OD.BUILDS; OD.BUILD[b.id] = b
  end
  return true
end

-- ---- install (PlusBoot newSession's "-- summon1" line) -------------------------------------------------------------------------
function M.install(s)
  M.stats.installs = M.stats.installs + 1
  M.registerOutpost()
  local OP = require("src.colosseum.plus.outpost.Outpost")
  if not OP._summon1 then
    OP._summon1 = true
    local oAct = OP.act
    OP.act = function(f, rec)
      if rec and rec.bd and rec.bd.act == "summon" then return M.act(f, rec) end
      return oAct(f, rec)
    end
    local oTick = OP.tick
    OP.tick = function(sess, f, dt)
      local r = oTick(sess, f, dt)
      local ok, err = pcall(M.tick, sess, f, dt)
      if not ok then M.lastError = tostring(err) end
      return r
    end
    local oDraw = OP.draw3d
    OP.draw3d = function(st, f, vp, view, opts)
      local r = oDraw(st, f, vp, view, opts)
      if OP.st and st == OP.st then local ok, err = pcall(M.draw3d, st, f, vp, view, opts); if not ok then M.lastError = tostring(err) end end
      return r
    end
    local oGather = OP.gather
    OP.gather = function(f, n, ...) -- coordinator 2026-12-22: forward extra args (BUILD r2's tool opts) and all returns
      local function pk(...) return { n = select("#", ...), ... } end -- LuaJIT/5.1: no table.pack
      local r = pk(oGather(f, n, ...))
      pcall(M.afterGather, f, n)
      return (table.unpack or unpack)(r, 1, r.n)
    end
  end
  local okC, CH = pcall(require, "src.colosseum.plus.outpost.OutpostChunks")
  if okC and not CH._summon1 then
    CH._summon1 = true
    local oStatic = CH.static
    CH.static = function(rec) if rec and rec.bd and rec.bd.id == D.SIGNAL_BUILD.id then return false end; return oStatic(rec) end
  end
  local PB = require("src.colosseum.plus.PlusBattle")
  if not PB._summon1 then
    PB._summon1 = true
    local oFinish = PB.finish
    PB.finish = function(f, spec, result, battle, done, deps)
      pcall(M.afterBattle, f, spec, result)
      return oFinish(f, spec, result, battle, done, deps)
    end
  end
  if s and s.watcher then pcall(M.wrapVendor, s.watcher.content) end
  -- summon2: the ROADSIDE ALTARS into R1-R3's content (props + A-only triggers; SummonPlace)
  if s and s.watcher then pcall(function() require("src.colosseum.plus.summon.SummonPlace").addAltars(s.watcher.content) end) end
  -- summon2: the signal's card panel drawn over the outpost HUD and taking the keys / buttons / taps while it is open
  if not OP._summon2 then
    OP._summon2 = true
    local oD = OP.draw
    OP.draw = function(sess, ...)
      local r = oD(sess, ...)
      local SP = package.loaded["src.colosseum.plus.summon.SummonPanel"]
      if SP and SP.isOpen() then
        local f = fieldOf(sess)
        if f then local ok, err = pcall(SP.draw, f, f:layout()); if not ok then M.lastError = "panel: " .. tostring(err) end end
      end
      return r
    end
    local function wrapIn(name, fn)
      local o = OP[name]
      OP[name] = function(sess, ...)
        local SP = package.loaded["src.colosseum.plus.summon.SummonPanel"]
        if SP and SP.isOpen() then local ok, used = pcall(fn, SP, ...); if ok then return used ~= false end end
        return o(sess, ...)
      end
    end
    wrapIn("keypressed", function(SP, key) return SP.key(key) end)
    wrapIn("gamepadpressed", function(SP, b) return SP.pad(b) end)
    wrapIn("touchpressed", function(SP, id, x, y) return SP.touch(x, y) end)
  end
  return true
end

-- summon2: the card panel is used when BUILD r3's skin is there and a window to draw on (the app); tests / old builds keep
-- the game's own boxes and choices
M.PANEL = true
function M.panelOk()
  if not (M.PANEL and love and love.graphics) then return false end
  local ok = pcall(require, "src.colosseum.plus.outpost.OutpostSkin")
  return ok
end

-- ---- A at a signal -------------------------------------------------------------------------------------------------------------
function M.keyOf(rec)
  local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]
  local room = OP and OP.roomName(OP.st) or "?"
  return tostring(room) .. "#" .. tostring(rec.p and rec.p.n)
end

function M.act(f, rec)
  local s = session()
  if not (s and s.runner) then return false end
  if s.runner:busy() then return true end
  f.player.facing = deg(atan2(rec.x - f.player.x, rec.z - f.player.z))
  M.stats.scripts = M.stats.scripts + 1
  s.runner:start("summon.signal", { interactive = true, fn = M.signalScript, arg = { key = M.keyOf(rec), rec = rec } })
  return true
end

-- ---- the script API (PlusScript's "-- summon1" line) -----------------------------------------------------------------------------
function M.script(p, runner, th, host)
  function p.summonFight(spec) return runner:fight(th, spec) end
  function p.giveTome(id, n) -- for + quests: a tome as a reward
    local r = M.record()
    if not (r and D.TOME[id]) then return false end
    S.giveTome(r, id, n or 1)
    local st = session() and session().store
    if st then st.dirty = true end
    return true
  end
  function p.tomeCount(id) local r = M.record(); return r and S.tomes(r, id) or 0 end
  -- summon2: the signal's card panel (SummonPanel) - the thread waits until it closes, the result comes back
  function p.summonPanel(model)
    th.blocked, th.result = true, nil
    local f = fieldOf()
    require("src.colosseum.plus.summon.SummonPanel").open(f, model, function(res) th.result = res; th.blocked = false end)
    if th.blocked then coroutine.yield() end
    return th.result
  end
  -- summon2: a ROADSIDE ALTAR's trigger (quests/summon.lua) -> the signal's own script on that altar
  function p.summonAltar(arg)
    local id = arg and arg.trigger and tostring(arg.trigger):match("^sm_altar_(.-)_a$")
    local P = require("src.colosseum.plus.summon.SummonPlace")
    local a = id and P.altars[id]
    if not a then return false end
    local f = fieldOf()
    if f and f.player then f.player.facing = deg(atan2(a.x - f.player.x, a.z - f.player.z)) end
    M.stats.altars = (M.stats.altars or 0) + 1
    return M.signalScript(p, { key = a.key, rec = a, altar = true })
  end
  return p
end

-- ---- the signal's script ---------------------------------------------------------------------------------------------------------
local function romanOf(t) return ({ "I", "II", "III" })[t] or tostring(t) end

-- the shot on the signal (a world point subject: SceneCam frames it and guards the eye)
local function signalShot(p, rec, frame, from, elev, secs, hold)
  if not p.shot then return end
  -- summon2: bearings relative to the place's FRONT (the lectern side), so the spire / standing stones never hide the circle
  local fb = 0
  pcall(function()
    local P = require("src.colosseum.plus.summon.SummonPlace")
    local cx, _, cz = P.spot(rec, "centre")
    local x2, _, z2 = P.spot(rec, "front")
    fb = math.deg(math.atan2(x2 - cx, z2 - cz))
  end)
  p.shot({ on = { x = rec.x, y = (rec.y or 0) + 14, z = rec.z, id = "summon_signal", r = 18 }, frame = frame, from = fb + (from or 0), elev = elev, secs = secs or 1.2, hold = hold or 0.3, wait = true }) -- (yields: never inside a pcall)
end

local function deliverEggs(p, f, r)
  if not (r.eggs and #r.eggs > 0) then return end
  local E = require("src.colosseum.plus.summon.SummonEgg")
  local keep = {}
  for _, m in ipairs(r.eggs) do
    local res = E.give(f, m)
    if res == "party" then p.say("summon.egg_waiting_given") else keep[#keep + 1] = m end
  end
  r.eggs = keep
end

function M.signalScript(p, arg)
  local s = session()
  local f = fieldOf(s)
  local r = M.record(s)
  if not (f and r) then return end
  local rec, key = arg.rec, arg.key
  local inv = M.inv(f)
  p.speaker(nil)
  deliverEggs(p, f, r)
  local rest = S.rest(r, key)
  p.say(rest > 0 and "summon.signal_resting" or (arg.altar and "summon.altar_hi" or "summon.signal_hi"), { m = floor(rest / 60), sec = rest % 60 })
  -- summon2: the card panel in BUILD r3's look when it is there (the game's boxes / choices otherwise: tests, old builds)
  if p.summonPanel and M.panelOk() then
    while true do
      local model = { r = r, inv = inv, key = key, rest = S.rest(r, key), title = arg.altar and (rec.def and rec.def.title or "ROADSIDE ALTAR") or "THE SUMMONING SIGNAL",
        itemName = function(id) return M.itemName(f, id) end, matName = M.matName }
      local res = p.summonPanel(model) or { act = "leave" }
      if res.act == "leave" then p.say("summon.leave"); return end
      if res.act == "log" then M.sayLog(p, f, r)
      elseif res.act == "elder" then M.elderFlow(p, f, r)
      elseif res.act == "inscribe" then M.inscribeOne(p, f, r, inv, D.SUMMON[res.sid])
      elseif res.act == "summon" then
        if M.summonTier(p, f, r, inv, D.SUMMON[res.sid], res.tier, rec, key) then return end
      end
    end
  end
  while true do
    local known = S.known(r)
    local labels, acts = {}, {}
    for _, sm in ipairs(known) do
      labels[#labels + 1] = ("%s (TIER %s)"):format(sm.name, romanOf(S.maxTier(r, sm.id)))
      acts[#acts + 1] = { "summon", sm }
    end
    local blank = inv.mat(D.BLANK)
    if blank > 0 then labels[#labels + 1] = ("INSCRIBE (%d)"):format(blank); acts[#acts + 1] = { "inscribe" } end
    if S.tomes(r, "elder") > 0 then labels[#labels + 1] = ("ELDER TOME (%d)"):format(S.tomes(r, "elder")); acts[#acts + 1] = { "elder" } end
    labels[#labels + 1] = "SUMMON LOG"; acts[#acts + 1] = { "log" }
    labels[#labels + 1] = "LEAVE"; acts[#acts + 1] = { "leave" }
    if #known == 0 and blank == 0 then p.say("summon.no_tome") end
    local i = p.choose("summon.which", labels)
    local a = acts[i or #acts] or { "leave" }
    if a[1] == "leave" then p.say("summon.leave"); return end
    if a[1] == "log" then M.sayLog(p, f, r)
    elseif a[1] == "inscribe" then M.inscribeFlow(p, f, r, inv)
    elseif a[1] == "elder" then M.elderFlow(p, f, r)
    elseif a[1] == "summon" then
      local res = M.summonFlow(p, f, r, inv, a[2], rec, key)
      if res then return end
    end
  end
end

function M.sayLog(p, f, r)
  if #r.log == 0 then p.say("summon.log_empty"); return end
  local st = r.stats
  p.say("summon.log_head", { n = st.summons or 0, w = st.wins or 0, l = st.losses or 0, e = st.eggs or 0 })
  for k = #r.log, max(1, #r.log - 4), -1 do
    local e = r.log[k]
    local sm = D.SUMMON[e.sid]
    local egg = ""
    if e.egg then
      local okN, nm = pcall(function() return require("src.colosseum.plus.daycare.DayCarePlus").speciesName(f, e.egg) end)
      egg = (" - an EGG of %s%s"):format(okN and nm or ("#" .. e.egg), e.shiny and " (it glitters)" or "")
    end
    p.say("summon.log_line", { d = os.date("%m-%d %H:%M", e.t), mon = sm and sm.name or e.sid, t = romanOf(e.tier), res = e.res == "won" and "WON" or "LOST", egg = egg })
  end
end

function M.inscribeFlow(p, f, r, inv)
  local labels = {}
  for _, sm in ipairs(D.SUMMONS) do labels[#labels + 1] = sm.name end
  labels[#labels + 1] = "BACK"
  p.say("summon.inscribe_hi")
  local i = p.choose("summon.inscribe_which", labels)
  local sm = D.SUMMONS[i or 0]
  if not sm then return end
  return M.inscribeOne(p, f, r, inv, sm)
end

-- summon2: inscribe one boss's tome (the panel's INSCRIBE on an UNKNOWN card, or the dialog flow above)
function M.inscribeOne(p, f, r, inv, sm)
  if not sm then return end
  if inv.mat(D.BLANK) < 1 then p.say("summon.inscribe_noblank"); return end
  local cost = D.inscription(sm)
  local miss = S.missing(cost, inv)
  if #miss > 0 then p.say("summon.inscribe_short", { list = M.costLine(f, cost, inv) }); return end
  p.say("summon.inscribe_cost", { mon = sm.name, list = M.costLine(f, cost, inv) })
  if not p.yesno("summon.inscribe_confirm", { mon = sm.name }) then return end
  S.pay(cost, inv)
  S.giveTome(r, sm.id, 1)
  session().store.dirty = true
  M.stats.inscribed = M.stats.inscribed + 1
  sound(f, M.SOUNDS.charge)
  p.say("summon.inscribe_done", { mon = sm.name })
end

function M.elderFlow(p, f, r)
  local labels = {}
  local list = S.known(r)
  for _, sm in ipairs(list) do labels[#labels + 1] = ("%s (TIER %s)"):format(sm.name, romanOf(S.maxTier(r, sm.id))) end
  labels[#labels + 1] = "BACK"
  p.say("summon.elder_hi")
  local i = p.choose("summon.elder_which", labels)
  local sm = list[i or 0]
  if not sm then return end
  local ok, t = S.useElder(r, sm.id)
  if not ok then p.say("summon.elder_top", { mon = sm.name }); return end
  session().store.dirty = true
  p.say("summon.elder_done", { mon = sm.name, t = romanOf(t) })
end

-- the summon itself: tier, offering, the scene, the battle, the end. true = the script ends (a summon ran)
function M.summonFlow(p, f, r, inv, sm, rec, key)
  local top = S.maxTier(r, sm.id)
  local labels = {}
  for t = 1, top do labels[#labels + 1] = ("TIER %s  Lv%d"):format(romanOf(t), D.TIERS[t].lv) end
  labels[#labels + 1] = "BACK"
  p.say("summon.tome_read", { mon = sm.name, types = sm.types })
  local t = p.choose("summon.tier_which", labels)
  if not D.TIERS[t or 0] then return false end
  return M.summonTier(p, f, r, inv, sm, t, rec, key)
end

-- summon2: one summon at a chosen tier (the panel's SUMMON, or the dialog flow above). true = a summon ran
function M.summonTier(p, f, r, inv, sm, t, rec, key)
  if not (sm and D.TIERS[t or 0]) then return false end
  local ok, why, cost, miss = S.canSummon(r, sm.id, t, key, inv)
  if not ok then
    if why and why:sub(1, 5) == "rest:" then local s2 = tonumber(why:sub(6)) or 0; p.say("summon.signal_resting", { m = floor(s2 / 60), sec = s2 % 60 })
    elseif why == "cost" then p.say("summon.offer_short", { list = M.costLine(f, cost, inv) })
    elseif why == "tier" then p.say("summon.tier_closed", { mon = sm.name })
    else p.say("summon.cannot") end
    return false
  end
  p.say("summon.offer_list", { list = M.costLine(f, cost, inv) })
  if not p.yesno("summon.offer_confirm", { mon = sm.name, t = romanOf(t) }) then return false end
  -- the offering burns
  S.pay(cost, inv)
  session().store.dirty = true
  M.stats.summons = M.stats.summons + 1
  log(("summon %s tier %d at %s"):format(sm.id, t, key))
  M.scene(p, f, rec, key, sm, t)
  local B = require("src.colosseum.plus.summon.SummonBattle")
  -- summon2: the place's own battle stage (the one its wild battles use; SummonPlace.stageAt)
  local stage
  pcall(function() stage = require("src.colosseum.plus.summon.SummonPlace").stageAt(f, rec.x, rec.z) end)
  local spec = B.spec(sm.id, t, { key = key, seed = S.seed(key, sm.id, t, os.time()), name = sm.name, stage = stage })
  log(("summon %s stage %s"):format(sm.id, tostring(spec.stage or "(room default)")))
  local res = p.summonFight and p.summonFight(spec) or "failed"
  M.endFx(key)
  M.body = nil
  if res == "won" then M.win(p, f, r, inv, sm, t, key, rec)
  elseif res == "failed" then
    -- no battle (a field that cannot run one): the offering comes back whole, the signal does not rest
    for id, n in pairs(cost.items) do inv.give(id, n) end
    for m, n in pairs(cost.mats) do inv.matGive(m, n) end
    p.say("summon.failed")
  else M.lose(p, f, r, inv, sm, t, key, cost) end
  session().store.dirty = true
  return true
end

-- summon2: the bearing (SceneCam `from`, degrees) of a two-shot of the boss at (cx, cz) and Wes: 70 deg off the line between
-- them, on the side the field camera looks from (SceneCam's 0 = the field camera's side)
function M.sideOf(f, cx, cz, rec)
  local p = f and f.player
  if not p then return 20 end
  local a = math.atan2(p.x - cx, p.z - cz)
  local c1, c2 = a + math.rad(70), a - math.rad(70)
  -- summon2: the eye on the place's FRONT (the lectern side: the spire / standing stones stay BEHIND the boss), else the
  -- field camera's side
  local fx, fz = 0, 1
  if rec then
    local okS, P = pcall(require, "src.colosseum.plus.summon.SummonPlace")
    if okS then local x2, _, z2 = P.spot(rec, "front"); if x2 then fx, fz = x2 - cx, z2 - cz end end
  end
  local function score(y) return math.sin(y) * fx + math.cos(y) * fz end
  local pick = (score(c1) >= score(c2)) and c1 or c2
  return math.deg(pick)
end
-- THE SUMMONING SCENE (doc 45.4): the circle lights, the offering burns, the pillar, the shake, the boss takes shape
function M.scene(p, f, rec, key, sm, t)
  local hasCam = p.shot and p.sceneBars
  p.lock()
  if hasCam then p.sceneBars(true) end
  M.startFx(key, rec, "charge")
  pcall(function() -- cpfxp3: the boss's model is asked for as the offering burns, so it stands there when the light goes (it was asked for only then)
    local fr = require("src.colosseum.follow.Follow").recFor(f, { species = sm.species, pid = 0, name = sm.name })
    if fr then require("src.colosseum.follow.FollowLoad").request(f, fr) end
  end)
  sound(f, M.SOUNDS.charge)
  signalShot(p, rec, "medium", 25, 14, 0, 0.5)
  p.say("summon.scene_1", { mon = sm.name, t = romanOf(t) })
  M.startFx(key, rec, "burst")
  signalShot(p, rec, "wide", -30, 32, 1.6, 0.2)
  if p.sceneShake then pcall(p.sceneShake, 2.2, 1.0) end
  sound(f, M.SOUNDS.burst)
  p.wait(1.0)
  M.startBody(f, rec, sm)
  -- summon2: the boss on the dais and Wes in ONE frame (a two-shot from Wes's side of the circle)
  if p.shot then
    local P = require("src.colosseum.plus.summon.SummonPlace")
    local cx, cy, cz = P.spot(rec, "centre")
    local bh = 22
    p.shot({ on = { { x = cx, y = cy + bh * 0.5, z = cz, id = "summon_boss", r = 14 }, "player" }, frame = "two", from = M.sideOf(f, cx, cz, rec), elev = 10, secs = 1.4, hold = 0.6, wait = true })
  end
  p.say("summon.scene_2", { mon = sm.name })
  pcall(function() require("src.colosseum.field.Evo31").cry(f, sm.species) end)
  p.say("summon.scene_3_" .. sm.id, { mon = sm.name })
  if hasCam then if p.sceneEnd then p.sceneEnd(0.4) end; p.wait(0.45); p.sceneBars(false) end
  p.unlock()
end

function M.win(p, f, r, inv, sm, t, key, rec)
  M.stats.wins = M.stats.wins + 1
  local rnd = S.rng(S.seed(key, sm.id, t, os.time()) + 17)
  local rw = S.rewards(r, sm.id, t, rnd)
  for id, n in pairs(rw.items) do inv.give(id, n) end
  for m, n in pairs(rw.mats) do inv.matGive(m, n) end
  local store = session().store
  pcall(function() store:setVar("bt.bp", (tonumber(store:var("bt.bp")) or 0) + rw.bp) end)
  M.startFx(key, rec, "after")
  p.say("summon.win_1", { mon = sm.name })
  p.say("summon.win_items", { list = M.gainLine(f, rw.items, rw.mats), bp = rw.bp })
  if rw.tome then S.giveTome(r, rw.tome, 1); p.say("summon.win_tome", { tome = D.TOME[rw.tome].name }) end
  if rw.elder then S.giveTome(r, "elder", 1); p.say("summon.win_elder") end
  -- THE SPECIAL EGG
  local E = require("src.colosseum.plus.summon.SummonEgg")
  local egg = E.make(f, sm.id, t)
  if egg then
    M.stats.eggs = M.stats.eggs + 1
    local res = E.give(f, egg)
    p.say("summon.egg_1", { mon = sm.name })
    if res == "party" then p.say("summon.egg_got") else r.eggs = r.eggs or {}; r.eggs[#r.eggs + 1] = egg; p.say("summon.egg_full") end
    if egg.shiny then p.say("summon.egg_glitter") end
  end
  S.finish(r, key, sm.id, t, "won", os.time(), egg)
  if t < D.MAX_TIER and S.maxTier(r, sm.id) > t then p.say("summon.tier_open", { mon = sm.name, t = romanOf(t + 1) }) end
  M.lastResult = { res = "won", sid = sm.id, tier = t, rewards = rw, egg = egg and { species = egg.species, shiny = egg.shiny, moves = egg.moves, ivs = egg.ivs } }
end

function M.lose(p, f, r, inv, sm, t, key, cost)
  M.stats.losses = M.stats.losses + 1
  local back = S.refund(cost)
  for id, n in pairs(back) do inv.give(id, n) end
  S.finish(r, key, sm.id, t, "lost", os.time())
  p.say("summon.lose_1", { mon = sm.name })
  if next(back) then p.say("summon.lose_refund", { list = M.gainLine(f, back, nil) }) end
  M.lastResult = { res = "lost", sid = sm.id, tier = t, refund = back }
end

-- ---- drops and the vendor --------------------------------------------------------------------------------------------------------
function M.toast(text, secs) local s = session(); if s then s:toast(text, secs or 4) end end

-- a won road wild battle (not a summon): a TIER I tome at dropWild
function M.afterBattle(f, spec, result)
  if not (M.ON and result == "won" and spec and spec.kind == "wild" and not spec.summon) then return end
  local room = f and f.rec and f.rec.name or ""
  if not room:find("road_", 1, true) then return end
  if math.random() >= D.RULES.dropWild then return end
  local r = M.record()
  if not r then return end
  local sm = D.SUMMONS[math.random(1, #D.SUMMONS)]
  S.giveTome(r, sm.id, 1)
  session().store.dirty = true
  M.stats.drops = M.stats.drops + 1
  M.toast(("Something was lying in the grass where the fight was - a %s!"):format(D.TOME[sm.id].name), 5)
end

-- an ORE ROCK hit: a BLANK TOME at dropOre (an old waxed book in the seam)
function M.afterGather(f, n)
  if not (M.ON and n and n.kind == "ore") then return end
  local OP = require("src.colosseum.plus.outpost.Outpost")
  if not (OP.lastGather and OP.lastGather.node == n.id) then return end
  if math.random() >= D.RULES.dropOre then return end
  local o = OP.state()
  require("src.colosseum.plus.outpost.OutpostState").add(o, D.BLANK, 1)
  M.stats.drops = M.stats.drops + 1
  OP.float(n.x, (n.y or 0) + 46, n.z, "+1 BLANK TOME", { 0.85, 0.7, 1 })
end

-- the BATTLE HALL's BP CLERK: ITEMS (the hall's own counter) or SUMMONING TOMES (BP)
function M.vendorScript(orig)
  return function(p, arg)
    p.speaker("clerk")
    local i = p.choose("summon.vendor_hi", { "ITEMS", "SUMMONING TOMES", "CANCEL" })
    if i == 1 then return orig(p, arg) end
    if i ~= 2 then p.say("bt.clerk_bye"); return end
    M.stats.vendor = M.stats.vendor + 1
    local bp = tonumber(p.var("bp")) or 0
    local labels = {}
    for k, tm in ipairs(D.TOMES) do labels[k] = ("%s  %d BP"):format(tm.summon and D.SUMMON[tm.summon].name or tm.name, tm.bp) end
    labels[#labels + 1] = "CANCEL"
    local k = p.choose("summon.vendor_which", labels, { bp = bp })
    local tm = D.TOMES[k or 0]
    if not tm then p.say("bt.clerk_bye"); return end
    if bp < tm.bp then p.say("bt.clerk_short", { bp = bp }); return end
    p.setVar("bp", bp - tm.bp)
    local r = M.record()
    if r then S.giveTome(r, tm.id, 1) end
    p.say("summon.vendor_done", { tome = tm.name, bp = bp - tm.bp })
  end
end
function M.wrapVendor(content)
  local q = content and content.quests and content.quests.bt
  local sc = q and q.scripts
  if not (sc and type(sc.talk_clerk) == "function") or M.vendorWrapped == sc.talk_clerk then return false end
  local w = M.vendorScript(sc.talk_clerk)
  sc.talk_clerk = w
  M.vendorWrapped = w
  return true
end

-- ---- per frame (Outpost.tick, wrapped) ----------------------------------------------------------------------------------------------
function M.startFx(key, rec, phase) M.fxs[key] = { rec = rec, phase = phase, t = 0 }; M.stats.fx = M.stats.fx + 1 end
function M.endFx(key) local e = M.fxs[key]; if e then e.phase = "fade"; e.t = 0 end end

function M.startBody(f, rec, sm)
  for _, e in pairs(M.fxs) do if e.rec == rec then e.phase, e.t = "reveal", 0 end end -- (the pillar fades as the boss takes shape: it never washes it out)
  M.body = { rec = rec, sid = sm.id, fo = { trail = {}, visible = true, appear = 0 }, fake = { species = sm.species, pid = 0, name = sm.name }, t = 0 }
end

local function push(OP, e) if #OP.fx < 320 then OP.fx[#OP.fx + 1] = e end end

-- summon2: every summon place on this road: the placed SIGNALS (Outpost.pieces) and the ROADSIDE ALTARS (SummonPlace)
function M.places(OP)
  local out = {}
  for n, rec in pairs(OP.pieces) do
    if rec.bd and rec.bd.id == D.SIGNAL_BUILD.id and rec.x then out[#out + 1] = { rec = rec, key = M.keyOf(rec), n = n } end
  end
  local okP, P = pcall(require, "src.colosseum.plus.summon.SummonPlace")
  if okP then for id, a in pairs(P.tickAltars(OP.st)) do out[#out + 1] = { rec = a, key = a.key, n = #out + 7 } end end
  return out
end

-- the boss's field scale: the game's per-species field size (wild/WildRules.scaleFor: the battle model's height brought to
-- the field's 11-26 u band), as every wild POKeMON in the field is drawn
function M.bossScale(body)
  local h = body and body.rig and body.rig.height
  local okW, WR = pcall(require, "src.colosseum.plus.wild.WildRules")
  if not (okW and h and h > 0) then return body and body.scale or 1 end
  return WR.scaleFor(h)
end

function M.tick(sess, f, dt)
  local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]
  if not (OP and OP.st) then M.fxs, M.body = {}, nil; return end
  if sess and sess.watcher and M.vendorWrapped == nil then local okV, did = pcall(M.wrapVendor, sess.watcher.content); if not (okV and did) then M.vendorWrapped = false end end
  local P = require("src.colosseum.plus.summon.SummonPlace")
  local r = M.record(sess)
  M.clock = (M.clock or 0) + dt
  M.spark = (M.spark or 0) + dt
  local emit = M.spark >= 0.07
  if emit then M.spark = 0 end
  -- every signal / altar: idle motes off the crystal (ready: violet, rising; resting: a dull ember)
  for _, pl in ipairs(M.places(OP)) do
    if emit and not M.fxs[pl.key] then
      local ready = r and S.rest(r, pl.key) == 0
      if math.random() < (ready and 0.5 or 0.15) then
        local cx, cy, cz = P.spot(pl.rec, "crystal")
        local a = math.random() * pi * 2
        push(OP, { kind = "puff", x = cx + cos(a) * 3, y = cy - 4, z = cz + sin(a) * 3, vy = ready and 9 or 4, t = 0, life = 1.4,
          col = ready and { 0.75, 0.55, 1 } or { 0.8, 0.35, 0.2 }, size = ready and 3.2 or 2.2, add = true })
      end
    end
  end
  -- the active summoning effects (round the dais CENTRE)
  for key, e in pairs(M.fxs) do
    e.t = e.t + dt
    local rec = e.rec
    if not (rec and rec.x) then M.fxs[key] = nil
    elseif emit then
      local x, y, z = P.spot(rec, "centre")
      if e.phase == "charge" then
        for k = 0, 7 do
          local a = k / 8 * pi * 2 + M.clock * 1.8
          push(OP, { kind = "puff", x = x + cos(a) * 22, y = y, z = z + sin(a) * 22, vy = 12, t = 0, life = 0.55, col = { 1, 0.5, 0.2 }, size = 5, add = true })
        end
        local a = math.random() * pi * 2
        push(OP, { kind = "chip", x = x + cos(a) * 40, y = y + 6, z = z + sin(a) * 40, vx = -cos(a) * 60, vy = 18, vz = -sin(a) * 60, t = 0, life = 0.65, col = { 0.8, 0.6, 1 }, size = 2.2, add = true })
      elseif e.phase == "burst" then
        for _ = 1, 4 do
          local a = math.random() * pi * 2
          local sp = 50 + math.random() * 60
          push(OP, { kind = "chip", x = x, y = y + 18, z = z, vx = cos(a) * sp, vy = 40 + math.random() * 60, vz = sin(a) * sp, t = 0, life = 0.9, col = { 1, 0.85, 0.5 }, size = 2.6, add = true })
        end
        local a = math.random() * pi * 2
        push(OP, { kind = "puff", x = x + cos(a) * 30, y = y - 2, z = z + sin(a) * 30, vy = 6, vx = cos(a) * 25, vz = sin(a) * 25, t = 0, life = 1.8, col = { 0.7, 0.62, 0.5 }, size = 9, grow = 1.5 })
      elseif e.phase == "after" then
        if e.t > 4 then M.fxs[key] = nil
        else
          local a = math.random() * pi * 2
          push(OP, { kind = "puff", x = x + cos(a) * 8, y = y + 14 + math.random() * 20, z = z + sin(a) * 8, vy = 14, t = 0, life = 1.2, col = { 1, 0.9, 0.6 }, size = 3.4, add = true })
        end
      elseif e.phase == "reveal" then
        if math.random() < 0.5 then
          local a = math.random() * pi * 2
          push(OP, { kind = "chip", x = x + cos(a) * 16, y = y, z = z + sin(a) * 16, vx = cos(a) * 30, vy = 30, vz = sin(a) * 30, t = 0, life = 0.7, col = { 0.8, 0.6, 1 }, size = 2, add = true })
        end
      elseif e.phase == "fade" then
        if e.t > 1.5 then M.fxs[key] = nil end
      end
    end
  end
  -- the boss taking shape on the dais CENTRE (summon2), at the game's field size for its species, facing Wes
  local b = M.body
  if b then
    b.t = b.t + dt
    local F = require("src.colosseum.follow.Follow")
    if not b.fo.body and b.fake and not b.failed then
      local Load = require("src.colosseum.follow.FollowLoad")
      local okR, frec = pcall(F.recFor, f, b.fake)
      if okR and frec and not Load.ready(f, frec) then pcall(Load.request, f, frec)
      else
        local okB, body = pcall(F.build, f, b.fake)
        if okB and body then
          body.scale = M.bossScale(body)
          if body.gait then body.gait.scale = body.scale end
          b.fo.body = body; M.stats.bodies = M.stats.bodies + 1
          M.lastBody = { species = b.fake.species, scale = body.scale, height = body.rig and body.rig.height, disc = body.disc }
        else b.failed = true; M.lastError = "body " .. tostring(body) end
        b.fake = nil
      end
    end
    local fo = b.fo
    if fo.body and b.rec.x then
      local cx, cy, cz = P.spot(b.rec, "centre")
      fo.x, fo.y, fo.z = cx, cy, cz
      fo.facing = deg(atan2(f.player.x - fo.x, f.player.z - fo.z))
      fo.speedS = 0
      fo.appear = min(1, (fo.appear or 0) + dt / 1.2)
      fo.mode = "land"
      pcall(F.animate, fo, dt, 0)
      M.lastBody = M.lastBody or {}
      M.lastBody.x, M.lastBody.z, M.lastBody.cx, M.lastBody.cz = fo.x, fo.z, cx, cz
    end
  end
end

-- ---- drawing (Outpost.draw3d, wrapped: inside the road's 3D pass) -----------------------------------------------------------------
function M.draw3d(st, f, vp, view, opts)
  local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]
  local P = require("src.colosseum.plus.summon.SummonPlace")
  local F = require("src.colosseum.follow.Follow")
  local G = love.graphics
  local tm = love.timer.getTime()
  if M.body and M.body.fo.body and M.body.fo.x then pcall(F.drawFollower, f, M.body.fo, vp, view, opts) end
  G.push("all")
  G.setDepthMode("lequal", false)
  local r = M.record()
  for _, pl in ipairs(M.places(OP)) do
    local rec, key = pl.rec, pl.key
    local ready = r and S.rest(r, key) == 0
    local e = M.fxs[key]
    -- the crystal's glow (violet when ready, a low ember while it rests)
    local gx, gy, gz = P.spot(rec, "crystal")
    local pulse = 0.75 + 0.25 * sin(tm * 2.4 + pl.n)
    local K9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: the crystal's light through the painter (gone near the eye, one draw with the rest)
    if K9.on() then -- cpfxp2
      if ready then K9.sprite("glow", gx, gy, gz, 11 * pulse, 0.5, 0.62, 0.42, 1, 0.5, 1); K9.sprite("blink", gx, gy, gz, 3.4 + pulse, 0.3, 1, 0.95, 1, 0.9, 1)
      else K9.sprite("glow", gx, gy, gz, 5.5, 0.5, 0.9, 0.35, 0.15, 0.4 * pulse, 1) end
    elseif ready then F.billboard(vp, gx, gy, gz, 9 * pulse, 0.7, 0.5, 1, 0.55, true); F.billboard(vp, gx, gy, gz, 3.5, 1, 0.95, 1, 0.9, true)
    else F.billboard(vp, gx, gy, gz, 5, 0.9, 0.35, 0.15, 0.4 * pulse, true) end
    if e then
      local x, y, z = P.spot(rec, "centre")
      local k = e.phase == "charge" and min(1, e.t / 2) or (e.phase == "burst" and 1) or (e.phase == "reveal" and max(0, 1 - e.t / 0.9)) or (e.phase == "after" and max(0, 1 - e.t / 4) * 0.6) or max(0, 1 - e.t / 1.5)
      -- THE PILLAR: stacked glows up from the dais centre, widening as it climbs
      local hgt = (e.phase == "charge") and 60 + 140 * k or 260
      local steps = 18
      local PF = require("src.colosseum.plus.fx.PillarFx") -- cpfxp2: the column, the ribbons, the circle of signs, the running ring (one mesh, one draw)
      local new = PF.on() and PF.draw(vp, view, x, y, z, e.phase, e.t, tm) -- cpfxp2
      for i = 0, new and -1 or steps do -- cpfxp2 (was 0, steps)
        local u = i / steps
        local fl = 0.8 + 0.2 * sin(tm * 9 + i)
        F.billboard(vp, x, y + 2 + u * hgt, z, (13 + u * 24) * fl, 0.85, 0.7, 1, 0.3 * k * (1 - u * 0.7), true)
      end
      if not new then F.billboard(vp, x, y + 8, z, 34 * k, 1, 0.9, 0.7, 0.45 * k, true) end -- cpfxp2 (the guard)
    end
  end
  G.pop()
end
function M.speciesName(f, sp)
  local ok, nm = pcall(function() return require("src.colosseum.plus.daycare.DayCarePlus").speciesName(f, sp) end)
  return (ok and type(nm) == "string" and nm ~= "") and nm or ("#" .. tostring(sp))
end

-- ---- the JOURNAL's TOMES tab (PlusJournal's "-- summon1/2" lines): every book (owned and unknown), the totals, the log -------------
function M.journalLines(r, f)
  local out = {}
  out[#out + 1] = { "SUMMONING TOMES", "gold" }
  for _, sm in ipairs(D.SUMMONS) do
    if S.tomes(r, sm.id) > 0 then
      local best = r.best[sm.id]
      out[#out + 1] = { ("%-10s %-15s open: TIER %-3s best: %s"):format(sm.name, sm.types, romanOf(S.maxTier(r, sm.id)), best and ("TIER " .. romanOf(best)) or "-"), "white" }
    else
      out[#out + 1] = { ("%-10s %-15s not found"):format("??????", "?"), "dim" }
    end
  end
  local inv = f and M.inv(f)
  out[#out + 1] = { ("ELDER TOME x%d    BLANK TOME x%d"):format(S.tomes(r, "elder"), inv and inv.mat(D.BLANK) or 0), S.tomes(r, "elder") > 0 and "white" or "dim" }
  local st = r.stats
  out[#out + 1] = { ("SUMMONS %d   WON %d   LOST %d   EGGS %d"):format(st.summons or 0, st.wins or 0, st.losses or 0, st.eggs or 0), "gold" }
  out[#out + 1] = { "THE SUMMONING LOG", "gold" }
  if #r.log == 0 then out[#out + 1] = { "(no summon yet)", "dim" } end
  for k = #r.log, max(1, #r.log - 2), -1 do
    local e = r.log[k]
    local sm = D.SUMMON[e.sid]
    out[#out + 1] = { ("%s  %-10s TIER %-3s %s%s"):format(os.date("%m-%d %H:%M", e.t), sm and sm.name or tostring(e.sid), romanOf(e.tier), e.res == "won" and "WON" or "LOST", e.egg and ("  EGG: " .. M.speciesName(f, e.egg) .. (e.shiny and " *" or "")) or ""), e.res == "won" and "white" or "dim" }
  end
  return out
end
function M.drawJournal(session_, f, ui, a, th)
  local r = M.record(session_)
  if not r then return false end
  local COL = { gold = { 1, 0.86, 0.35, a }, white = { 1, 1, 1, a }, dim = { 0.65, 0.75, 0.68, a } }
  local y = 146
  for _, l in ipairs(M.journalLines(r, f)) do
    ui:text(1, l[1], 42, y, { color = COL[l[2]] or COL.white })
    y = y + th + 1
    if y > 424 then break end
  end
  ui:text(1, "Left/Right tab   B back", 42, 440, { color = COL.dim })
  return true
end

return M
