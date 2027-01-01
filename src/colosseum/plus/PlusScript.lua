-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SCRIPTS: Lua scripts for + content (decision 14.2.6: Lua, not
-- .scd), run as coroutines over the port's field and battle code.
--
-- A quest file defines its scripts:  scripts = { talk = function(p) ... end }
-- and every script gets `p`, the small safe API below. Calls that wait (a
-- message, a choice, a battle, a walk, wait / fade) yield the coroutine; the
-- runner resumes it once the field reports the thing done. The host (PlusField
-- in the app, a fake in the tests) does the actual work:
--
--   p.say(key | { key, ... }, vars)   message box(es), waits for the close
--   p.ask(key, { optKey, ... })       a question + a choice list -> index (1-based)
--   p.yesno(key)                      the game's YES / NO -> true / false
--   p.flag(name) / p.setFlag(name, v) + flags ("name" = this quest's, "ns.name" read-only elsewhere)
--   p.var(name) / p.setVar(name, v)   + vars (numbers, strings, booleans)
--   p.quest() / p.setQuest(state)     this quest's state ("active", "done", ...)
--   p.giveItem(id, n) / p.itemCount(id)   disc item ids (references, not data)
--   p.givePokemon(species, level)     into the party (false when it is full)
--   p.battle(discBattleId)            a disc battle by id -> "won" / "lost"
--   p.trainer("id" | "ns.id")         a + trainer (data kind "trainers") as a real battle
--                                     -> "won" / "lost" / "whiteout" (round 2; PlusBattle)
--   p.trainer(ref, { rematch = true })  round 3: the trainer's rematch (its `rematch` record)
--   p.trainerVars(ref)                round 3: { player, trainer, wins, rematches, prize, level } for p.say
--   p.today()                         round 3: "YYYY-MM-DD" (daily rematches)
--   p.wild("table" | "ns.table")      a wild battle from a + encounter table -> "won" / "lost" / "fled"
--   p.speaker(id | nil)               who speaks the next lines (round 2): a quest's speakers = { id =
--                                     { name = "text key", npc = "<entity id>", face = { species } } },
--                                     "player", or nil (narration); talk scripts start with the NPC's own
--   p.warp(room, entry)               a disc room or a "plus:" room
--   p.camera({ yaw, pitch, dist }) / p.cameraReset()
--   p.wait(seconds) / p.fade("out" | "in", seconds)
--   p.face(npcId, "player" | degrees) / p.walk(npcId, x, z)
--   p.lock() / p.unlock()             player movement (unlocked when the script ends)
--   p.story(n)                        the disc story point >= n (READ ONLY)
--   p.discFlag(id)                    a disc flag (READ ONLY)
--   p.hasBadge(n) / p.badges() / p.giveBadge(n, nameKey?)   round 7: the circuit's badges (16.7)
--   p.hasHm(id) / p.giveHm(id) / p.teachHm(id)   round 7: HMs (hm/hms.lua ids); teachHm picks a party
--                                     POKeMON and runs the forget flow (an HM move is never forgotten there)
--   p.yesno(key, vars) / p.ask(key, opts, vars)  round 7: line variables in questions too
-- There is no way to set a disc flag, run a disc native or touch the disc's
-- script VM from here: + content only reads the story as a gate.

local Save = require("src.colosseum.plus.PlusSave")

local M = {}

-- round 2: the step cap is the SANDBOX'S BUDGET (PlusSandbox): every + data
-- file is instrumented with a tick in each loop / function, and each resume
-- gets M.STEP_CAP ticks and PlusSandbox.SECONDS of CPU time. No debug hook (the
-- round-1 count hook did not work under LuaJIT in the app: a runaway script
-- froze the game). Works with the JIT on.
local Sandbox = require("src.colosseum.plus.PlusSandbox")
M.STEP_CAP = Sandbox.STEP_CAP
-- the round-1 count hook stays as an OPTIONAL extra for functions that were not
-- loaded through the sandbox (tests that build scripts in plain Lua); off in the app
M.useHook = false
M.FRAME_CAP = 60 * 60 * 30 -- frames a single script may live (30 min at 60 fps)
M.LINE_CHARS = 38        -- message box line width (characters)
M.PAGE_LINES = 2

M.stats = { started = 0, finished = 0, failed = 0 }

-- word wrap a line into box pages
function M.pages(lines, vars)
  if type(lines) == "string" then lines = { lines } end
  local out = {}
  for _, s in ipairs(lines) do
    s = tostring(s):gsub("{(%w+)}", function(k) local v = vars and vars[k]; return v ~= nil and tostring(v) or "{" .. k .. "}" end)
    local wrapped, cur = {}, ""
    for word in s:gmatch("%S+") do
      if cur == "" then cur = word
      elseif #cur + 1 + #word <= M.LINE_CHARS then cur = cur .. " " .. word
      else wrapped[#wrapped + 1] = cur; cur = word end
    end
    if cur ~= "" then wrapped[#wrapped + 1] = cur end
    for i = 1, #wrapped, M.PAGE_LINES do
      local pg = {}
      for j = i, math.min(#wrapped, i + M.PAGE_LINES - 1) do pg[#pg + 1] = wrapped[j] end
      out[#out + 1] = pg
    end
  end
  return out
end

local Runner = {}
Runner.__index = Runner
M.Runner = Runner

-- content: PlusContent set; store: PlusSave store; host: the field side
function M.newRunner(content, store, host)
  return setmetatable({ content = content, store = store, host = host, threads = {}, log = {} }, Runner)
end

function Runner:note(s)
  self.log[#self.log + 1] = s
  if #self.log > 50 then table.remove(self.log, 1) end
  if self.host and self.host.log then pcall(self.host.log, s) end
end

function Runner:busy()
  for _, th in ipairs(self.threads) do if th.interactive then return true end end
  return false
end

-- the api for one thread
local function api(self, th)
  local ns, host, store = th.ns, self.host, self.store
  local p = {}
  -- callers set th.blocked BEFORE handing the host a callback (a host may call it at once)
  local function wait()
    if th.blocked then coroutine.yield() end
    return th.result
  end
  local function block() th.blocked = true; th.result = nil end
  local function own(name)
    if type(name) ~= "string" then error("a + flag / var name is a string", 3) end
    if name:find("%.") then
      local n2 = name:match("^([^%.]+)%.")
      if n2 ~= ns then error(("quest %s may only change its own flags (%s)"):format(ns, name), 3) end
      return name
    end
    return ns .. "." .. name
  end
  local function any(name)
    if type(name) ~= "string" then error("a + flag / var name is a string", 3) end
    return name:find("%.") and name or (ns .. "." .. name)
  end
  local function text(key)
    local s, full = require("src.colosseum.plus.PlusContent").text(self.content, ns, key, host.lang and host.lang() or "en")
    if s == nil then self:note("missing text " .. full); return { "[" .. full .. "]" } end
    return type(s) == "table" and s or { s }
  end
  local function vars(extra)
    local v = { player = host.playerName and host.playerName() or "WES" }
    for k, x in pairs(extra or {}) do v[k] = x end
    return v
  end
  function p.say(keys, extra)
    if type(keys) == "string" then keys = { keys } end
    local lines = {}
    for _, k in ipairs(keys) do for _, l in ipairs(text(k)) do lines[#lines + 1] = l end end
    block()
    host.text(M.pages(lines, vars(extra)), function() th.blocked = false end, th.speaker)
    return wait()
  end
  function p.speaker(id)
    if id == nil or id == false then th.speaker = nil; return end
    if id == "player" then th.speaker = { name = vars().player, player = true }; return end
    local q = self.content.quests[ns]
    local sp = q and q.speakers and q.speakers[id]
    if not sp then self:note("no speaker " .. tostring(id) .. " in " .. ns); th.speaker = { name = tostring(id) }; return end
    th.speaker = { id = id, name = sp.name and table.concat(text(sp.name), " ") or id, npc = sp.npc, face = sp.face }
  end
  function p.trainer(ref, opts)
    ref = tostring(ref)
    if not ref:find("%.") then ref = ns .. "." .. ref end
    local t = self.content.trainers and self.content.trainers[ref]
    if not t then self:note("no trainer " .. ref); return "failed" end
    local tns = ref:match("^([^%.]+)")
    if tns ~= ns then error(("quest %s may only fight its own trainers (%s)"):format(ns, ref), 2) end
    local B = require("src.colosseum.plus.PlusBattle")
    local spec = B.trainerSpec(ref, t, table.concat(text(t.name), " "))
    -- round 3: a rematch (opts.rematch): the trainer's rematch party / levels / prize
    if type(opts) == "table" and opts.rematch then spec = B.rematchSpec(spec, t, store:var(ns .. ".rematches_" .. t.id) or 0) end
    return self:fight(th, spec)
  end
  -- round 3: the trainer's line variables ({player} {trainer} {wins} {prize} {level} {rematches})
  function p.trainerVars(ref, opts)
    ref = tostring(ref)
    if not ref:find("%.") then ref = ns .. "." .. ref end
    local t = self.content.trainers and self.content.trainers[ref]
    if not t then return vars() end
    local B = require("src.colosseum.plus.PlusBattle")
    local v = B.lineVars(t, table.concat(text(t.name), " "), store:var(ns .. ".wins_" .. t.id) or 0, store:var(ns .. ".rematches_" .. t.id) or 0)
    -- the coming rematch's numbers (its count, its top level, its prize)
    if type(opts) == "table" and opts.rematch and t.rematch then
      local sp = B.rematchSpec(B.trainerSpec(ref, t, v.trainer), t, v.rematches)
      v.rematches, v.prize, v.level = sp.rematch, sp.prize or v.prize, 0
      for _, m in ipairs(sp.mons) do v.level = math.max(v.level, m.level or 0) end
    end
    return vars(v)
  end
  function p.today() return os.date("%Y-%m-%d") end
  function p.wild(ref)
    ref = tostring(ref)
    if not ref:find("%.") then ref = ns .. "." .. ref end
    local tbl = self.content.encounters and self.content.encounters[ref]
    if not tbl then self:note("no encounter table " .. ref); return "failed" end
    local B = require("src.colosseum.plus.PlusBattle")
    local mon = B.pick(tbl, host.random or math.random)
    if not mon then return "failed" end
    return self:fight(th, B.wildSpec(ref, tbl, mon, host.speciesName and host.speciesName(mon.species)))
  end
  function p.ask(key, opts, extra)
    local labels = {}
    for i, k in ipairs(opts or {}) do labels[i] = table.concat(text(k), " ") end
    if #labels == 0 then error("p.ask needs options", 2) end
    block()
    host.choice(M.pages(text(key), vars(extra)), labels, function(i) th.result = i; th.blocked = false end)
    return wait()
  end
  function p.yesno(key, extra) -- round 7: line variables ({move}, {mon})
    block()
    host.choice(M.pages(text(key), vars(extra)), nil, function(i) th.result = i; th.blocked = false end)
    return wait() == 1
  end
  -- round 7 (16.1, 16.6): BADGES and HMs (hm/HmCore; + flags hm.badge_<n> / hm.has_<id>)
  local function hmCore() return require("src.colosseum.plus.hm.HmCore") end
  function p.hasBadge(n) return hmCore().hasBadge(store, tonumber(n) or 0) end
  function p.badges() return hmCore().badgeCount(store) end
  function p.hasHm(id) return hmCore().hasHm(store, tostring(id)) end
  function p.giveBadge(n, nameKey)
    n = math.floor(tonumber(n) or 0)
    if n < 1 or n > hmCore().BADGES then error("p.giveBadge: badge 1-8", 2) end
    local new = hmCore().giveBadge(store, n)
    th.changed = true
    if new then p.say("hm.got_badge", { badge = nameKey and table.concat(text(nameKey), " ") or ("BADGE " .. n) }) end
    return new
  end
  function p.giveHm(id)
    local H = hmCore()
    local def = H.def(self.content, tostring(id))
    if not def then self:note("no HM " .. tostring(id)); return false end
    local new = H.giveHm(store, def.id)
    th.changed = true
    -- round 8: the HM is an item, HM01..HM08 in HM (badge) order
    local num = 0
    for i, h in ipairs(self.content.hms or {}) do if h.id == def.id then num = i end end
    if new then p.say("hm.got_hm", { move = table.concat(text("hm." .. def.title), " "), hm = ("HM%02d"):format(num) }) end
    return new
  end
  -- teach an owned HM's move to a party POKeMON (pick, check, forget flow) -> "learned" | "known" | "cant" | "cancel"
  function p.teachHm(id, who) -- round 8: who = a party index chosen already (the HM item used from the bag)
    local H = hmCore()
    if not H.hasHm(store, tostring(id)) then return "no_hm" end
    local io = {
      say = function(key, v) p.say(key, v) end,
      yesno = function(key, v) return p.yesno(key, v) end,
      choose = function(key, v, labels)
        block()
        host.choice(M.pages(text(key), vars(v)), labels, function(i) th.result = i; th.blocked = false end)
        return wait()
      end,
      party = function() return host.party and host.party() or {} end,
      moveName = function(mv) return host.moveName and host.moveName(mv) or ("MOVE " .. tostring(mv)) end,
      types = function(sp) return host.speciesTypes and host.speciesTypes(sp) or nil end,
      compat = function() return require("src.colosseum.plus.hm.HmCompat").forHost(host) end, -- round 8 (D-G2)
      saved = function() if host.partySaved then host.partySaved() end end,
    }
    return require("src.colosseum.plus.hm.HmTeach").run(io, self.content, tostring(id), tonumber(who))
  end
  -- round 5 (open road stops): rest = the party healed as at a POKeMON Center; save = an explicit
  -- save (the game's own save rules: the disc save + the + state, like the PC's SAVE)
  function p.heal() return host.heal and host.heal() or false end
  function p.save() return host.save and host.save() or false end
  function p.flag(name) return store:flag(any(name)) end
  function p.setFlag(name, v) store:setFlag(own(name), v); th.changed = true end
  function p.var(name) return store:var(any(name)) end
  function p.setVar(name, v) store:setVar(own(name), v); th.changed = true end
  function p.quest() return store:quest(ns) end
  function p.setQuest(st) store:setQuest(ns, st); th.changed = true end
  function p.giveItem(id, n)
    n = math.max(1, math.floor(tonumber(n) or 1))
    local name = host.giveItem(id, n)
    if not name then return false end
    local got = self.content.text.en and self.content.text.en.plus and self.content.text.en.plus.got_item
    if n > 1 and self.content.text.en.plus.got_items then got = self.content.text.en.plus.got_items end -- pt_h2: "x2" for a gift of more than one
    if got then
      block()
      host.text(M.pages(type(got) == "table" and got or { got }, vars({ item = name, n = n })), function() th.blocked = false end)
      wait()
    end
    return true
  end
  function p.itemCount(id) return host.itemCount(id) or 0 end
  function p.givePokemon(species, level) return host.givePokemon(species, level) end
  pcall(function() require("src.colosseum.plus.legends.LegendEgg").script(p, host) end) -- legends r8: p.giveEgg / p.giveCoupons
  pcall(function() require("src.colosseum.plus.trade.FieldTrade").script(p, host) end) -- legends28: p.trade / p.tradeUndo / p.traded (plus/trade/FieldTrade)
  pcall(function() require("src.colosseum.plus.facility.BattleHall").script(p, host) end) -- legends29: p.btParty / p.btRent / p.btReturn / p.btDaySlot (plus/facility/BattleHall)
  pcall(function() require("src.colosseum.plus.research.Research").script(p, host) end) -- legends30: p.researchToday / researchClaimable / researchClaim / researchLeads / researchUseLead (plus/research/Research)
  pcall(function() require("src.colosseum.plus.raid.RaidScript").script(p, host) end) -- legends31: p.raidBeacon (the RAID BEACON's lobby; plus/raid)
  pcall(function() require("src.colosseum.plus.prologue.PrologueScript").script(p, self) end) -- plus17: p.prologueCard / p.prologueEnd (plus/prologue)
  pcall(function() require("src.colosseum.plus.polish.TowerFall1").script(p) end) -- fos1: p.towerHold / p.towerFall (the COILSTONE TOWER comes down)
  pcall(function() require("src.colosseum.plus.umbral.UmbralScript").script(p, host) end) -- umbral1: p.light / p.lightOwned / p.lightGate / p.sound (plus/umbral)
  pcall(function() require("src.colosseum.plus.deepsea.DeepSea").api(p, host) end) -- deep1: p.deepClam / p.deepSnap (the giant clams; plus/deepsea)
  pcall(function() require("src.colosseum.plus.ocean.OceanField").api(p, host) end) -- kyogre1: p.ocean* (the deep's wheels, sonar, lead; plus/ocean)
  pcall(function() require("src.colosseum.plus.postgame.PostScript").script(p, host) end) -- postgame1: p.pgMissing / p.pgSnagged (plus/postgame)
  pcall(function() require("src.colosseum.plus.space.SpaceScene").script(p, self, th) end) -- deoxys2: cutscene tools p.sceneCam / scenePath / sceneEnd / sceneBars / sceneTitle / sceneShake / alert (plus/space)
  pcall(function() require("src.colosseum.plus.scene.SceneCam").script(p, self, th) end) -- scenes1: shot-based scene camera p.shot / p.scenePlay / p.sceneSubject; p.sceneCam / scenePath / say wrapped (plus/scene/SceneCam)
  pcall(function() require("src.colosseum.plus.mine.MineCart7").script(p, self, th) end) -- cpmine7: p.mineCart() (THE ESCAPE: the playable, unfailable cart ride; plus/mine/MineCart7)
  pcall(function() require("src.colosseum.plus.mine.MineCine8").script(p, self, th) end) -- cpmine8: p.mineCine(id) (C3 THE REFINERY / C5 COLLAPSE: 3D cinematics; plus/mine/MineCine8)
  pcall(function() require("src.colosseum.plus.desert.SandDrift1").script(p, self, th) end) -- sanddig1: p.dig(propId) / p.driftsLeft (plus/desert/SandDrift1)
  pcall(function() require("src.colosseum.plus.railbike.RailScript").script(p, self, th, host) end) -- railbike1: p.rail* (the ORRE RAIL LINE) / p.bike* / p.trial* (bike tuning, time trials; plus/railbike)
  pcall(function() require("src.colosseum.plus.summon.SummonField").script(p, self, th, host) end) -- summon1: p.summonFight / p.giveTome / p.tomeCount (plus/summon)
  pcall(function() require("src.colosseum.plus.enemycamp.CampScript").script(p, self, th, host) end) -- camp1: p.campReveal / campAlarm / campLookout / campGrunt / campBoss / campCage (the enemy camps; plus/enemycamp)
  pcall(function() require("src.colosseum.plus.league.LeagueFame").script(p, self, th) end) -- league6: p.fameRecord / p.fameView / p.fameCount / p.credits (the HALL OF FAME record + viewer, the RETRO RECOMPED roll; plus/league/LeagueFame)
  function p.battle(id)
    block()
    local ok, err = host.battle(id, function(result) th.result = result; th.blocked = false end)
    if not ok then th.blocked = false; self:note("battle " .. tostring(id) .. ": " .. tostring(err)); return "failed" end
    return wait()
  end
  function p.warp(room, entry) block(); host.warp(room, entry); host.afterWarp(function() th.blocked = false end); return wait() end
  function p.camera(t) host.camera(t or {}) end
  function p.cameraReset() host.camera(nil) end
  function p.wait(s) th.waitT = math.max(0, tonumber(s) or 0); coroutine.yield() end
  function p.fade(dir, s)
    block()
    host.fade(dir == "in" and "in" or "out", tonumber(s) or 0.4, function() th.blocked = false end)
    return wait()
  end
  function p.face(id, to) host.face(id, to) end
  function p.walk(id, x, z)
    block()
    if host.walk(id, x, z, function() th.blocked = false end) then return wait() end
    th.blocked = false
  end
  function p.lock() th.locked = true; host.lock(true) end
  function p.unlock() th.locked = false; host.lock(false) end
  function p.choose(key, labels, extra) -- plus14: a choice whose labels are ready-made words (party names, stops)
    if type(labels) ~= "table" or #labels == 0 then error("p.choose needs labels", 2) end
    block()
    host.choice(M.pages(text(key), vars(extra)), labels, function(i) th.result = i; th.blocked = false end)
    return wait()
  end
  function p.story(n) return (host.storyPoint() or 0) >= (tonumber(n) or 0) end
  function p.discFlag(id) return host.discFlag(id) and true or false end
  p.ns = ns
  return p
end

-- a + battle from a thread (p.trainer / p.wild): waits for its end; a whiteout ends the thread
function Runner:fight(th, spec)
  local host = self.host
  if not host.plusBattle then self:note("no + battles in this host"); return "failed" end
  th.blocked, th.result = true, nil
  local ok, err = host.plusBattle(spec, function(result) th.result = result; th.blocked = false end)
  if not ok then th.blocked = false; self:note("battle " .. tostring(spec.ref) .. ": " .. tostring(err)); return "failed" end
  if th.blocked then coroutine.yield() end
  local r = th.result
  if r == "whiteout" then th.killed = "whiteout"; coroutine.yield() end
  return r
end

-- start script "ns.name" (interactive = a talk / a trigger that takes the player)
function Runner:start(ref, opts)
  opts = opts or {}
  local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
  local q = ns and self.content.quests[ns]
  local fn = opts.fn or (q and q.scripts and q.scripts[name])
  if type(fn) ~= "function" then self:note("no script " .. tostring(ref)); return nil end
  if M.useHook and jit and jit.off then pcall(jit.off, fn, true) end
  local th = { ref = ref, ns = ns, interactive = opts.interactive ~= false, frames = 0, waitT = 0, npc = opts.npc }
  th.speaker = opts.speaker
  local p = api(self, th)
  th.co = coroutine.create(function() return fn(p, opts.arg) end)
  self.threads[#self.threads + 1] = th
  M.stats.started = M.stats.started + 1
  self:note("start " .. ref)
  self:step(th, 0)
  return th
end

function Runner:finish(th, err, why)
  for i, t in ipairs(self.threads) do if t == th then table.remove(self.threads, i); break end end
  th.done = true
  if th.locked and self.host.lock then self.host.lock(false) end
  if err then
    M.stats.failed = M.stats.failed + 1
    th.error = err
    self:note("script " .. th.ref .. " failed: " .. tostring(err))
    if self.host.scriptError then pcall(self.host.scriptError, th.ref, err) end
  else
    M.stats.finished = M.stats.finished + 1
    self:note((why and (why .. ": ") or "") .. "end " .. th.ref)
  end
  -- round 2: the host's save rules decide when + state is written (PlusSaveRules); without them, now
  if self.store.dirty and not self.host.deferSave then self.store:save() end
  if self.host.changed then self.host.changed() end
end

function Runner:step(th, dt)
  if th.done then return end
  th.frames = th.frames + 1
  if th.frames > M.FRAME_CAP then return self:finish(th, "gave up after " .. M.FRAME_CAP .. " frames") end
  if th.killed then return self:finish(th, nil, th.killed) end
  if th.blocked then return end
  if th.waitT > 0 then th.waitT = th.waitT - dt; if th.waitT > 0 then return end end
  -- the budget counts from this resume (PlusSandbox): a script that loops
  -- without waiting is stopped with an error instead of freezing the frame
  Sandbox.begin(M.STEP_CAP, "script " .. th.ref)
  local hooked = M.useHook and debug and debug.sethook
  if hooked then
    local hook = function() error(("script %s ran %d steps without waiting"):format(th.ref, M.STEP_CAP), 2) end
    if jit then debug.sethook(hook, "", M.STEP_CAP) else debug.sethook(th.co, hook, "", M.STEP_CAP) end
  end
  local ok, err = coroutine.resume(th.co)
  if hooked then if jit then debug.sethook() else debug.sethook(th.co) end end
  th.lastTicks = Sandbox.ticks()
  local tripped = Sandbox.stop()
  if tripped and ok and coroutine.status(th.co) ~= "dead" then ok, err = false, "ran too long without waiting (stopped)" end
  if not ok then return self:finish(th, err) end
  if coroutine.status(th.co) == "dead" then return self:finish(th) end
  if th.changed then th.changed = false; if self.host.changed then self.host.changed() end end
end

function Runner:update(dt)
  local list = {}
  for i, th in ipairs(self.threads) do list[i] = th end
  for _, th in ipairs(list) do self:step(th, dt) end
end

-- save key check exported for the tests
M.validKey = Save.validKey

return M
