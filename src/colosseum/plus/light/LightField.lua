-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: GLOW IN THE FIELD (COLOSSEUM_PLUS.md 7.2 / 7.3 / 7.6 / 7.7).
--
-- PlusBoot (+ runs only) calls install(session) once, tick(session, f, dt) every frame and draw(session)
-- after the field. Nothing here runs in a vanilla run, and nothing of the disc is written: the Light record
-- is a field of the + slot's own party members (LightRules), the timers are + vars.
--   * Glow sources (7.3): walking (1 / 8 steps; the bike's ride steps count as steps), the Day-Care (1 / 16 of
--     the resident's steps), battles (afterBattle: 20 / 30 Shadow foes / 100 bosses, not if it fainted; the
--     faint loss), the Relic Stone (150) and the Relic Circle (250) once per 2 hours of play, quests
--     (M.award); the party multiplier for other Light / Radiant members.
--   * nothing before the unlock (+ flag light.unlocked, set by I4 "The First Glow"); then ANY POKeMON (R2),
--     never a Shadow one;
--   * the tier gates (friendship at maximum for LIGHT; 50 wins + the trial for RADIANT) and the TIER-UP
--     moment: LightFx's bloom, then a + script with the lines and the Light-move teaching;
--   * walking friendship (the Gen 3 rule; the port had none and the LIGHT gate needs the maximum);
--   * hearts: the seal line of sealed + Shadows (7.7) and the party boost on the heart drain (7.6).

local Rules = require("src.colosseum.plus.light.LightRules")

local M = {}
M.STEP_UNITS = 7.0 -- Heart44's step (0x8012EF2C)
M.stats = { steps = 0, rideSteps = 0, awards = 0, glow = 0, battles = 0, tierUps = 0, visits = 0, dayCare = 0,
  friendship = 0, seals = 0, boosts = 0, scenes = 0, taught = 0 }
M.events = {}       -- recent awards (the harness log reads them)

local function log(fmt, ...) local a = { ... }; pcall(function() require("src.core.Logger").info("colosseum+ light: " .. fmt, unpack(a)) end) end
local function note(s) M.events[#M.events + 1] = s; if #M.events > 40 then table.remove(M.events, 1) end end

local function shopOf(f) return f and f.scripts and f.scripts.shop end
local function partyOf(f) local s = shopOf(f); return s and s.st and s.st.party or {} end
M.partyOf = partyOf

-- ---- the lines (original; + text ns "light") ----------------------------------------------------
M.TEXT = {
  tier1 = { "...!", "{mon}'s heart is shining with a warm, golden light!",
    "RUI: Wes... look! That glow - it's the opposite of a Shadow aura. Warm, like sunlight on the Relic Stone.",
    "{mon} became a LIGHT POKeMON!" },
  tier2 = { "The light around {mon} grows brighter and brighter...",
    "RUI: It's so bright... I can feel it from here. It's reaching all of us!",
    "{mon} became a RADIANT POKeMON!" },
  -- LIGHT r2: IRIDESCENT (tier 3)
  tier3 = { "The light around {mon} breaks into colours... red, gold, green, blue, violet, all at once!",
    "RUI: Wes... it's like the inside of a pearl. I've never seen a heart like this. I don't think anyone has.",
    "{mon} became an IRIDESCENT POKeMON!" },
  moves3 = { "{mon} can now learn the IRIDESCENT move: OPAL LANCE." },
  ribbon = { "{mon} received the {ribbon}!" },
  moves1 = { "{mon} can now learn LIGHT moves: GLEAM RUSH and KINDLE." },
  moves2 = { "{mon} can now learn every LIGHT move: DAWN WAVE, HALO GUARD and CLEAR SKY too." },
  teach_ask = { "Teach {mon} a LIGHT move now?" },
  teach_which = { "Which LIGHT move?" },
  teach_slot = { "Forget which move for {move}?" },
  teach_done = { "{mon} learned {move}!" },
  teach_later = { "{mon} can learn LIGHT moves later from its summary's LIGHT page... or at the Relic Stone." },
  teach_none = { "{mon} already knows every LIGHT move it can learn." },
  teach_who = { "Which POKeMON will learn a LIGHT move?" },
  teach_nobody = { "No POKeMON in the party shines yet." },
  trial_intro = { "The old carvings around the stone begin to glow..." },
  trial_who = { "Which POKeMON will face the RADIANT trial?" },
  trial_notready = { "{mon} isn't ready yet. ({why})" },
  trial_pass = { "{mon} stood in the light and did not look away.", "The trial is passed!" },
  ritual_intro = { "The LIGHT POKeMON gather around the stone. Their glow joins together..." },
  ritual_nopower = { "The light is too faint. It needs one RADIANT POKeMON or three LIGHT POKeMON." },
  ritual_cool = { "The stone is still resting. Try again a little later." },
  ritual_none = { "There is no SHADOW POKeMON in the party for the light to reach." },
  ritual_drop = { "The light reached {mon}'s closed heart! It opened a little." },
  ritual_unseal = { "The seal on {mon}'s heart broke!" },
  ritual_short = { "{mon}'s seal held... It needs {n} more RADIANT POKeMON." },
  ritual_done = { "The light fades back into the stone." },
  -- LIGHT r2: the IRIDESCENT trial (LightRitual.iridescent) at the Relic Circle
  irid_intro = { "The carvings of the Circle wake one by one... the oldest ones, the ones no one has read in centuries.",
    "SEFA: This is the trial the archive calls the PRISM. The Circle shows echoes of the darkest hearts it ever met.",
    "SEFA: Your POKeMON must lead, and must not fall back. Three echoes. Win them all." },
  irid_who = { "Which RADIANT POKeMON will face the PRISM?" },
  irid_after = { "The oldest carvings stay dark. The archive says they answer only to one who has walked the Relic Depths." },
  irid_cool = { "The Circle's colours are still resting. It shows the PRISM only once in a long while. (Come back in {days} days of play.)" },
  irid_notready = { "{mon} isn't ready for the PRISM yet. ({why})" },
  irid_echo = { "An echo rises from the Circle: {echo}!" },
  irid_lost = { "The echo fades... {mon}'s light flickers. The PRISM is not passed. (Try again when you're ready.)" },
  irid_pass = { "The last echo breaks into colours and is gone.", "{mon} passed the PRISM!" },
  echo1_name = { "ECHO OF THE SEALED" }, echo2_name = { "ECHO OF THE STORM" }, echo3_name = { "ECHO OF THE DEEP" },
}

function M.installText(session)
  local c = session and session.watcher and session.watcher.content
  if not c then return false end
  c.text = c.text or {}
  c.text.en = c.text.en or {}
  if c.text.en.light ~= M.TEXT then c.text.en.light = M.TEXT end
  if session.runner and session.runner.content and session.runner.content ~= c then
    local rc = session.runner.content
    rc.text = rc.text or {}; rc.text.en = rc.text.en or {}; rc.text.en.light = M.TEXT
  end
  return true
end

-- ---- the store ----------------------------------------------------------------------------------
function M.unlocked(store)
  local D = Rules.data()
  return store ~= nil and store.flag ~= nil and store:flag(D.unlock.flag) and true or false
end
local function now(session) return session and session.store and session.store.doc and session.store.doc.time or 0 end

-- ---- awards -------------------------------------------------------------------------------------
-- base points to one member (gated by the unlock); returns the points added
M.LUMEN = 1.2 -- cpmine7: the LUMEN HEART (i9.lumen, quests/i9k; plan 3.6 (a), user-approved): Glow +20 %
M.lumenCarry = setmetatable({}, { __mode = "k" }) -- cpmine7: per-member fractions (not saved)
M.LUMEN_HEART = 1.25 -- cpmine7: the LUMEN HEART: heart-counter drops x1.25 (M.boostHearts)
function M.give(session, m, base, why, party)
  if not M.unlocked(session and session.store) then return 0 end
  do -- cpmine7: the LUMEN HEART in the bag -> every award x1.2 (fractions carried per member, so 1-point steps gain too)
    local st = session and session.store
    local ok, has = pcall(function() return st and st:flag("i9.lumen") end)
    if ok and has and type(m) == "table" and (tonumber(base) or 0) > 0 then
      local b = base * M.LUMEN + (M.lumenCarry[m] or 0)
      base = math.floor(b); M.lumenCarry[m] = b - base
      M.stats.lumen = (M.stats.lumen or 0) + 1
    end
  end
  local n = Rules.add(m, base, party or partyOf(session.field and session.field:field()))
  if n > 0 then
    M.stats.awards, M.stats.glow = M.stats.awards + 1, M.stats.glow + n
    if why ~= "step" and why ~= "daycare" then note(("%s +%d (%s) = %d"):format(tostring(m.name), n, tostring(why), m.light.glow)); log("%s +%d Glow (%s) = %d", tostring(m.name), n, tostring(why), m.light.glow) end
  end
  return n
end

-- a quest / board request: amount (300..1000) to the party, or to one member
function M.award(session, amount, who, why)
  local D = Rules.data()
  amount = math.max(D.rates.questMin, math.min(D.rates.questMax, tonumber(amount) or 0))
  local f = session.field and session.field:field()
  local party = partyOf(f)
  local total = 0
  for i, m in ipairs(party) do if who == nil or who == i or who == m then total = total + M.give(session, m, amount, why or "quest", party) end end
  return total
end

-- one walking step: 1 Glow per 8 steps (counted per member so a member that joins later starts its own count)
function M.step(session, f)
  local D = Rules.data()
  local party = partyOf(f)
  M.stats.steps = M.stats.steps + 1
  local unlocked = M.unlocked(session.store)
  for _, m in ipairs(party) do
    if Rules.eligible(m) then
      -- walking friendship (Gen 3: +1 every 128 steps), + runs only
      m.lightFs = (m.lightFs or 0) + 1
      if m.lightFs >= D.friendshipWalk.steps then
        m.lightFs = 0
        if (m.friendship or 70) < D.friendshipWalk.cap then
          m.friendship = math.min(D.friendshipWalk.cap, (m.friendship or 70) + D.friendshipWalk.add)
          M.stats.friendship = M.stats.friendship + 1
        end
      end
      if unlocked then
        local L = Rules.rec(m, true)
        L.st = (L.st or 0) + 1
        if L.st >= D.rates.stepsPerGlow then L.st = 0; M.give(session, m, 1, "step", party) end
      end
    end
  end
end

local function busy(session, f)
  return f.battle or (f.events and (f.events.phase or f.events.box or f.events.choiceBox)) or (shopOf(f) and shopOf(f).ui)
    or (session.runner and session.runner:busy()) or M.scene ~= nil
end

function M.countSteps(session, f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local p = f.player
  if not p then return end
  if st and st.f == f and st.mode == "ride" then
    local rs = st.rideSteps or 0
    if M.lastRide and rs > M.lastRide and not f.battle then
      for _ = 1, math.min(50, rs - M.lastRide) do M.stats.rideSteps = M.stats.rideSteps + 1; M.step(session, f) end
    end
    M.lastRide, M.lastPos = rs, nil
    return
  end
  M.lastRide = nil
  local lp = M.lastPos
  M.lastPos = { p.x, p.z, f.rec }
  if not lp or lp[3] ~= f.rec or f.battle or (f.events and f.events.phase) then return end
  local dx, dz = p.x - lp[1], p.z - lp[2]
  local d = math.sqrt(dx * dx + dz * dz)
  if d <= 0 or d >= 50 then return end
  M.walk = (M.walk or 0) + d
  local n = 0
  while M.walk >= M.STEP_UNITS and n < 20 do M.walk = M.walk - M.STEP_UNITS; n = n + 1; M.step(session, f) end
end

-- the Day-Care residents (store.doc.daycare.slots): 1 Glow per 16 of their steps
function M.dayCare(session)
  local D = Rules.data()
  local dc = session.store and session.store.doc and session.store.doc.daycare
  if not (dc and dc.slots) or not M.unlocked(session.store) then return end
  for _, s in ipairs(dc.slots) do
    local m = s.mon
    if m and Rules.eligible(m) then
      local L = Rules.rec(m, true)
      local steps = s.steps or 0
      if L.dc == nil or steps < L.dc then L.dc = steps end
      local n = math.floor((steps - L.dc) / D.rates.dayCareStepsPerGlow)
      if n > 0 then
        L.dc = L.dc + n * D.rates.dayCareStepsPerGlow
        M.give(session, m, n, "daycare", {})
        M.stats.dayCare = M.stats.dayCare + n
      end
    end
  end
end

-- the Relic Stone / Relic Circle visits (in the party, once per 2 hours of play each)
local function inList(list, a, b) for _, n in ipairs(list or {}) do if n == a or n == b then return true end end return false end
function M.visits(session, f)
  local D = Rules.data()
  local rec = f.rec
  if not rec or M.lastRoom == rec then return end
  M.lastRoom = rec
  local stone = inList(D.places.relicStone, rec.name, rec.archive)
  local circle = inList(D.places.relicCircle, rec.name, rec.archive)
  if not (stone or circle) or not M.unlocked(session.store) then return end
  local t = now(session)
  local party = partyOf(f)
  if circle then pcall(function() session.store:setVar("light.circleVisits", (session.store:var("light.circleVisits") or 0) + 1) end) end -- LIGHT r2
  for _, m in ipairs(party) do
    if Rules.eligible(m) then
      local L = Rules.rec(m, true)
      local key = circle and "circleAt" or "relicAt"
      if not L[key] or t - L[key] >= D.rates.visitCooldown then
        L[key] = t
        M.give(session, m, circle and D.rates.relicCircle or D.rates.relicStone, circle and "Relic Circle" or "Relic Stone", party)
        M.stats.visits = M.stats.visits + 1
      end
    end
  end
end

-- ---- after a battle (LightBattle's write-back wrapper) ---------------------------------------------
function M.isBoss(app)
  local spec = app and app.plusSpec
  if not spec then return false end
  local D = Rules.data()
  if spec.boss or spec.gym or spec.phase or spec.phases then return true end
  for _, ref in ipairs(D.bossTrainers or {}) do if ref == spec.ref then return true end end
  local okR, PS = pcall(require, "src.colosseum.plus.PlusShadow")
  local roster = okR and PS.roster()
  for _, m in ipairs(spec.mons or {}) do
    if m.shadow and roster then for _, e in ipairs(roster.list or {}) do if e.id == m.shadow and e.legend then return true end end end
  end
  return false
end

function M.afterBattle(app)
  local session = M.session
  if not (session and app and app.b) then return 0 end
  local D = Rules.data()
  local result = app.result or "won"
  local shadowFoe = false
  for _, m in ipairs(app.b.sides[2].party or {}) do if m.shadowId then shadowFoe = true end end
  local boss = M.isBoss(app)
  local base = boss and D.rates.battleBoss or (shadowFoe and D.rates.battleShadow or D.rates.battle)
  local party = partyOf(app.f)
  M.stats.battles = M.stats.battles + 1
  local n = 0
  for _, m in ipairs(app.b.sides[1].party or {}) do
    local mem = m.src and m.src.member
    if mem and Rules.eligible(mem) then
      if m.lightFainted or (m.hp or 0) <= 0 then
        local lost = Rules.faint(mem, D)
        if lost > 0 then note(("%s -%d (fainted)"):format(tostring(mem.name), lost)) end
      elseif m.lightTook and result ~= "fled" then
        n = n + M.give(session, mem, base, boss and "boss battle" or (shadowFoe and "Shadow battle" or "battle"), party)
      end
      -- RADIANT's gate: battles WON since turning LIGHT
      if result == "won" and m.lightTook and Rules.tier(mem) == 1 then mem.light.wins = (mem.light.wins or 0) + 1 end
      -- LIGHT r2: IRIDESCENT's gate: battles WON since turning RADIANT
      if result == "won" and m.lightTook and Rules.tier(mem) == 2 then mem.light.rwins = (mem.light.rwins or 0) + 1 end
    end
  end
  log("after battle %s (%s, base %d): +%d Glow", tostring(app.id), tostring(result), base, n)
  return n
end

-- ---- hearts ---------------------------------------------------------------------------------------
local function heartPoints(f, m)
  local ok, d = pcall(function() return require("src.colosseum.battle.Battle20").data(f) end)
  local row = ok and d and d.heart and m.shadow and d.heart[m.shadow]
  return row and row.points or nil
end
M.heartPoints = heartPoints
local function roster() local ok, PS = pcall(require, "src.colosseum.plus.PlusShadow"); return ok and PS.roster() or nil end

function M.clampSeals(f)
  local n = 0
  local ro = roster()
  for _, m in ipairs(partyOf(f)) do
    if Rules.clampSeal(m, heartPoints(f, m), ro) then n = n + 1 end
  end
  M.stats.seals = M.stats.seals + n
  return n
end

-- the party boost: a drop in a party Shadow's heart counter since the last frame is made larger
function M.boostHearts(f)
  local party = partyOf(f)
  local x = Rules.heartBoost(party)
  do -- cpmine7: the LUMEN HEART (i9.lumen; plan 3.6 (b)): a party Shadow's heart opens 25 % faster (sooner ready for the Relic Stone)
    local ok, has = pcall(function() local B = require("src.colosseum.plus.PlusBoot"); return B.active and B.active.store and B.active.store:flag("i9.lumen") end)
    if ok and has then x = x * M.LUMEN_HEART end
  end
  for _, m in ipairs(party) do
    if Rules.isShadow(m) and m.heart then
      local prev = m.lightHeartPrev
      if prev and m.heart < prev and x > 1 and not f.battle then
        local extra = math.floor((prev - m.heart) * (x - 1))
        if extra > 0 then m.heart = math.max(0, m.heart - extra); M.stats.boosts = M.stats.boosts + 1 end
      end
      m.lightHeartPrev = m.heart
    end
  end
end

-- ---- tiers --------------------------------------------------------------------------------------
function M.checkTiers(session, f)
  for i, m in ipairs(partyOf(f)) do
    if Rules.eligible(m) and type(m.light) == "table" then
      local t = Rules.earned(m)
      if t > m.light.tier and not m.light.pending then m.light.pending = t end
      if m.light.pending and not busy(session, f) then return M.tierUp(session, f, m, m.light.pending) end
    end
  end
end

-- the tier-up moment: the bloom, then the lines and the Light-move teaching (a + script)
M.SCENE_TIME = 2.4
M.SCENE_TIME3 = 4.2 -- LIGHT r2: IRIDESCENT's moment is longer
function M.tierUp(session, f, m, t)
  m.light.pending = nil
  if not Rules.promote(m, t) then return false end
  M.stats.tierUps = M.stats.tierUps + 1
  note(("%s -> %s"):format(tostring(m.name), Rules.tierName(t) or "?"))
  log("%s became %s (Glow %d, friendship %s, wins %s, rwins %s, shadows %s)", tostring(m.name), Rules.tierName(t) or "?", m.light.glow, tostring(m.friendship), tostring(m.light.wins), tostring(m.light.rwins), tostring(m.light.sh))
  local len = t >= 3 and M.SCENE_TIME3 or M.SCENE_TIME
  M.scene = { t = 0, tier = t, mon = m, len = len }
  M.installText(session)
  session.runner:start("light.tierup", { interactive = true, fn = function(p)
    p.lock()
    p.wait(len)
    local v = { mon = tostring(m.name) }
    p.say(t >= 3 and "tier3" or (t >= 2 and "tier2" or "tier1"), v)
    M.ribbon(p, session, m, t) -- LIGHT r2: SQ57 "First Light"'s ribbons
    p.say(t >= 3 and "moves3" or (t >= 2 and "moves2" or "moves1"), v)
    M.teachFlow(p, m)
    p.unlock()
  end })
  pcall(function() session.store.dirty = true end)
  return true
end

-- LIGHT r2: SQ57 "First Light" - the save's FIRST POKeMON at each tier gets that tier's ribbon (member.ribbons + 1, the
-- record's rib list; + flag sq57.ribbon<t>) and the party a Glow bonus (LightData.sq57.glow, through M.award)
function M.ribbon(p, session, m, t)
  local D = Rules.data()
  local q = D.sq57
  local store = session and session.store
  if not (q and q.ribbons[t] and store) then return false end
  local fl = "sq57.ribbon" .. t
  if store:flag(fl) then return false end
  store:setFlag(fl, true)
  store:setVar("sq57.ribbon" .. t .. "_mon", tostring(m.name))
  local L = Rules.rec(m, true)
  L.rib = L.rib or {}
  L.rib[t] = true
  m.ribbons = (m.ribbons or 0) + 1
  M.stats.ribbons = (M.stats.ribbons or 0) + 1
  note(("%s: %s"):format(tostring(m.name), q.ribbons[t]))
  p.say("ribbon", { mon = tostring(m.name), ribbon = q.ribbons[t] })
  if (q.glow or 0) > 0 then pcall(M.award, session, q.glow, nil, "SQ57 " .. q.ribbons[t]) end
  store.dirty = true
  return true
end

-- LIGHT r2: SQ57's state - ACTIVE once I4 is done (SEFA's lesson), DONE with all three ribbons (the journal reads it)
function M.sq57(session)
  local st = session and session.store
  if not (st and st.quest) then return end
  local q = st:quest("sq57")
  if q == "done" then return end
  if st:flag("sq57.ribbon1") and st:flag("sq57.ribbon2") and st:flag("sq57.ribbon3") then st:setQuest("sq57", "done"); return end
  if q == nil and st:flag("i4.done") then st:setQuest("sq57", "active") end
end

-- LIGHT r2: a party Shadow purified (its Shadow id gone since the last frame) counts toward IRIDESCENT for every RADIANT
-- (or better) member in the party at that moment
function M.purifyWatch(f)
  local party = partyOf(f)
  M.shadowSeen = M.shadowSeen or setmetatable({}, { __mode = "k" })
  local purified = 0
  for _, m in ipairs(party) do
    local was = M.shadowSeen[m]
    local now = Rules.isShadow(m)
    if was and not now and not f.battle then purified = purified + 1 end
    M.shadowSeen[m] = now
  end
  if purified > 0 then
    for _ = 1, purified do
      for _, x in ipairs(party) do if Rules.noteShadow(x) then M.stats.shadowCredits = (M.stats.shadowCredits or 0) + 1 end end
    end
    note(("%d purified: IRIDESCENT count"):format(purified))
  end
  return purified
end

-- the Light-move teaching (YES / NO, which move, which slot); also from the Relic Stone (LightRitual)
function M.teachFlow(p, m)
  local v = { mon = tostring(m.name) }
  local avail = {}
  for _, def in ipairs(Rules.movesFor(Rules.tier(m))) do
    local known = false
    for _, id in ipairs(m.moves or {}) do if id == def.num then known = true end end
    if not known then avail[#avail + 1] = def end
  end
  if #avail == 0 then p.say("teach_none", v); return "none" end
  if not p.yesno("teach_ask", v) then p.say("teach_later", v); return "later" end
  local labels = {}
  for i, d in ipairs(avail) do labels[i] = d.name end
  labels[#labels + 1] = "CANCEL"
  local k = p.choose("teach_which", labels, v)
  local def = avail[k or 0]
  if not def then p.say("teach_later", v); return "later" end
  v.move = def.name
  local slot
  if #(m.moves or {}) >= 4 then
    local names = {}
    local f = M.session and M.session.field and M.session.field:field()
    for i, id in ipairs(m.moves) do names[i] = M.moveName(f, id) end
    names[#names + 1] = "CANCEL"
    slot = p.choose("teach_slot", names, v)
    if not slot or slot > #m.moves then p.say("teach_later", v); return "later" end
  end
  local ok = Rules.teach(m, def.num, slot)
  if ok then
    M.stats.taught = M.stats.taught + 1
    p.say("teach_done", v)
    log("%s learned %s (slot %s)", tostring(m.name), def.name, tostring(slot or "free"))
    return "learned"
  end
  return "failed"
end

function M.moveName(f, id)
  local def = Rules.moveDef(id)
  if def then return def.name end
  local ok, s = pcall(function()
    local BA = require("src.colosseum.battle.BattleApp")
    local d = BA.data(f)
    return require("src.colosseum.battle.BattleText").moveName(d.battle.moves, d.common, id)
  end)
  return ok and s and tostring(s):gsub("[%z\1-\31]", "") or ("MOVE " .. tostring(id))
end

-- LIGHT r2: the Light-move teaching as its own thread (the Relic Circle's teaching stone; LightScript p.lightTeach)
function M.teachStart(session)
  session = session or M.session
  if not (session and session.runner) then return nil end
  M.installText(session)
  return session.runner:start("light.teach", { interactive = true, fn = function(p)
    p.lock()
    local f = session.field and session.field:field()
    local list, labels = {}, {}
    for _, m in ipairs(partyOf(f)) do if Rules.tier(m) >= 1 then list[#list + 1] = m; labels[#labels + 1] = tostring(m.name) end end
    if #list == 0 then p.say("teach_nobody"); p.unlock(); return end
    labels[#labels + 1] = "CANCEL"
    local k = p.choose("teach_who", labels)
    if list[k or 0] then M.teachFlow(p, list[k]) end
    p.unlock()
  end })
end

-- LIGHT r2: the I4 gate - "the first Relic Stone purification": any disc purification flag (field/Relic29's table) or a
-- purification seen in the party sets the + flag light.first_purify (read by the chapter's offer)
function M.firstPurify(session, f)
  local store = session and session.store
  if not store or store:flag("light.first_purify") then return false end
  M.purT = (M.purT or 0) + 1
  if M.purT % 120 ~= 1 then return false end
  local hit = false
  pcall(function()
    local R29 = require("src.colosseum.field.Relic29")
    local d = R29.doc(f)
    for _, fl in pairs(d and d.purified or {}) do if type(fl) == "number" and f.flags and f.flags:test(fl) then hit = true; break end end
  end)
  if not hit then for _, m in ipairs(partyOf(f)) do if m.purified then hit = true end end end
  if hit then store:setFlag("light.first_purify", true); store.dirty = true; log("first purification seen: I4 can start") end
  return hit
end

-- ---- the seam -----------------------------------------------------------------------------------
function M.install(session)
  M.session = session
  M.installText(session)
  pcall(function() require("src.colosseum.plus.light.LightScript").wrap(session) end) -- LIGHT r2: the Light calls in + scripts
  pcall(function() require("src.colosseum.plus.light.LightHollow").install() end) -- LIGHT r2: the Relic Hollow's carvings / shafts / motes
  pcall(function() require("src.colosseum.plus.light.LightWild").install() end) -- LIGHT r3: day / night tables for + room zones
  pcall(function() require("src.colosseum.plus.light.LightQuests").install(session) end) -- LIGHT r3: SQ25's second pen, SQ29's night conditions
  pcall(function() require("src.colosseum.plus.light.LightBattle").install() end)
  pcall(function() require("src.colosseum.plus.light.LightUi").install() end)
  pcall(function() require("src.colosseum.plus.light.LightLink").install() end)
  pcall(function() require("src.colosseum.plus.lava.LavaLook").install() end) -- groudon1: the deep lava cavern's crusts, gates, valves, conduits, heat meter (plus/lava)
  log("installed (unlocked %s)", tostring(M.unlocked(session.store)))
  return true
end

function M.tick(session, f, dt)
  if M.OFF or not (session and f) then return end
  M.session = session
  M.installText(session)
  if session.runner and not session.runner._light2 then pcall(function() require("src.colosseum.plus.light.LightScript").wrap(session) end) end -- LIGHT r2
  if M.scene then M.scene.t = M.scene.t + (dt or 0); if M.scene.t >= (M.scene.len or M.SCENE_TIME) then M.scene = nil end end
  if not f.player then return end
  -- the Light move rows in this field's battle data BEFORE any battle builds its battlers (a battler drops a move
  -- with no row, and the write-back would then lose it)
  if not (f._battle18 and f._battle18.battle and f._battle18.battle.moves and f._battle18.battle.moves._lightMoves) then
    pcall(function() require("src.colosseum.plus.light.LightBattle").installRows(require("src.colosseum.battle.BattleApp").data(f)) end)
  end
  M.countSteps(session, f)
  M.dayCare(session)
  M.visits(session, f)
  M.clampSeals(f)
  M.boostHearts(f)
  M.purifyWatch(f) -- LIGHT r2
  M.firstPurify(session, f) -- LIGHT r2
  M.sq57(session) -- LIGHT r2
  pcall(function() require("src.colosseum.plus.light.LightDepths").tick(session, f) end) -- LIGHT r4: E9's gate (the three sealed hearts) and the shifting hall's sight
  do local okLv, eLv = pcall(require("src.colosseum.plus.lava.LavaField").tick, session, f, dt); if not okLv then M.lavaError = tostring(eLv) end end -- groudon1: LQ04's crusts, sluices, heat (plus/lava)
  do local okDl, eDl = pcall(require("src.colosseum.plus.deeplab.DeepField").tick, session, f, dt); if not okDl then M.deepError = tostring(eDl) end end -- registeel1: LQ12's magnet plates, laser curtains, shutters, vault (plus/deeplab)
  do local okSp, eSp = pcall(require("src.colosseum.plus.spire.SpireField").tick, session, f, dt); if not okSp then M.spireError = tostring(eSp) end end -- rayquaza1: LQ09's updraft well, gale bridges, veiled stair (plus/spire)
  pcall(function() require("src.colosseum.plus.light.LightQuests").tickNight(session.store) end) -- LIGHT r3: + flag light.night (SQ29)
  if M.unlocked(session.store) then M.checkTiers(session, f) end
end

function M.draw(session)
  local sc = M.scene
  if not sc then return end
  local w, h = love.graphics.getDimensions()
  require("src.colosseum.plus.light.LightFx").drawBloom(w, h, math.min(1, sc.t / (sc.len or M.SCENE_TIME)), sc.tier)
end

return M
