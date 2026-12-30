-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-GEMS-1 (-- cpgems1): WHAT THE LEGENDARY GEMS DO. USER 2026-12-26 (verbatim): "Add all of this for the gem
-- cutter explain it's only taking a small piece and you can keep the stone so they're still usable" + "Jirachi and celebi
-- still need the gems for other features". GLOBAL RULE: a gem is NEVER used up - nothing here clears lgem.<lq> or
-- items.has_gem_* (they stay for LegendGems' JIRACHI / CELEBI seals and everything else). This round:
--   9. THE GEM CUTTER - HOSK in Pyrite (overlays/M2_out_gcut.lua, quest gcut): takes ONLY A SLIVER off a gem (his lines say
--      so, and the gem goes straight back) and cuts a CHARM worn in the field: a small cut copy of that gem's model circling
--      Wes's shoulder (M.tickWear). Once per gem; which charm is worn (or none) is chosen at his stall (var gcut.wear).
--   1. THE RESONANCE ALTAR - rooms/gem_altar.lua off the RELIC CIRCLE (quest gshrine, SEFA's mail): offering a gem at its
--      pedestal lights the socket (the altar keeps a "resonance imprint", the gem stays in the bag), a statue of that legendary
--      rises (statue/StatueField: the player's own disc model, stone material), its story is read; a family imprinted whole
--      wakes its mural panel (gshrine.set_*). JIRACHI's / CELEBI's empty sockets tell what opens their doors (LegendGems.NEED:
--      the normal areas' keys + gems - no key moved).
--   2. THE SIGNATURE CHARMS - the altar gives each imprinted legendary's CHARM (KEY ITEMS rows M.CHARM_BASE + i): when THAT
--      species battles on Wes's side, its moves of its own types get +20% attacking stat (Gen 3's type-boost hold items are
--      +10% / +20%: battle/Held50 applyStats, wrapped once). It needs no held-item slot. Not in link / Battle Mode battles
--      (Held50's noWriteBack50 = opts.link / battleMode), so link play never desyncs.
--   8 (part). All eighteen lit -> the HEART OF ORRE CREST (key row M.CREST_ROW, flag gshrine.crest, SEFA's mail). The crest's
--      true-ending scene at Mt. Battle + the last MEW / MEWTWO rematch are GEMS-2.
-- Hooks: one "-- cpgems1" line in legends/LegendField.tick (M.tick). Quest scripts are stand-ins until M.apply puts the real
-- talks in (data files run sandboxed). Original code and words; no disc data.

local M = {}
M.OFF = false
M.CHARM_BASE = 0x7EC1        -- charm rows 0x7EC2 .. 0x7ED3 (CHARM_BASE + the LegendGems.GEMS index)
M.CREST_ROW = 0x7ED4
M.CREST_KEY = "gem_crest"
M.BOOST = 20                 -- % on the attacking stat (Gen 3 type-boost items: param 10 / 20)
M.ALTAR = "plus:gem_altar"
M.PAGE = 6                   -- gems per page in HOSK's list
M.WEAR_SCALE = 0.75         -- (0.42 read as a speck from the field camera in the first real-app look)
M.WEAR_R, M.WEAR_Y, M.WEAR_SPIN = 9, 19, 1.5
M.stats = { applied = 0, cuts = 0, imprints = 0, boosted = 0, crest = 0, wearSpawn = 0, wearFail = 0, statues = 0, err = nil }

local LG = require("src.colosseum.plus.legends.LegendGems")

-- the families (mural panels on the altar's back wall; GEMS-2's set bonuses build on them)
M.SETS = {
  { id = "birds", lqs = { "lq01", "lq02", "lq03" } }, { id = "regis", lqs = { "lq10", "lq11", "lq12" } },
  { id = "eons", lqs = { "lq06", "lq07" } }, { id = "stars", lqs = { "lq13", "lq15", "lq14" } },
  { id = "weather", lqs = { "lq04", "lq05", "lq09" } }, { id = "bells", lqs = { "lq08", "lq16" } }, { id = "mew", lqs = { "lq17", "lq18" } },
}
-- the charm's types in words (the battle uses the battler's own types)
M.TYPE_WORDS = {
  lq01 = "ICE and FLYING", lq02 = "ELECTRIC and FLYING", lq03 = "FIRE and FLYING", lq04 = "GROUND", lq05 = "WATER", lq06 = "DRAGON and PSYCHIC",
  lq07 = "DRAGON and PSYCHIC", lq08 = "PSYCHIC and FLYING", lq09 = "DRAGON and FLYING", lq10 = "ROCK", lq11 = "ICE", lq12 = "STEEL",
  lq13 = "STEEL and PSYCHIC", lq14 = "PSYCHIC", lq15 = "PSYCHIC and GRASS", lq16 = "FIRE and FLYING", lq17 = "PSYCHIC", lq18 = "PSYCHIC",
}

M.INDEX = {}
for i, g in ipairs(LG.GEMS) do M.INDEX[g.lq] = i end
function M.mkey(g) return (g.key:gsub("^gem_", "")) end
function M.charmKey(g) return "charm_" .. M.mkey(g) end
function M.charmRow(g) return M.CHARM_BASE + M.INDEX[g.lq] end

local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end
local function set(store, k, v) store:setFlag(k, v); store.dirty = true end

-- ---- pure rules ---------------------------------------------------------------------------------------------------------
function M.isCut(store, lq) return fl(store, "gcut." .. lq) end
function M.isLit(store, lq) return fl(store, "gshrine." .. lq) end
function M.hasCharm(store, g) return fl(store, "items.has_" .. M.charmKey(g)) end
function M.count(store, pre)
  local n = 0
  for _, g in ipairs(LG.GEMS) do if fl(store, pre .. g.lq) then n = n + 1 end end
  return n
end
function M.cutCount(store) return M.count(store, "gcut.") end
function M.litCount(store) return M.count(store, "gshrine.") end

-- HOSK's cut: a held gem not cut yet -> the charm flag. The gem's own flags are only READ.
function M.cut(store, lq)
  local g = LG.BY_LQ[lq]
  if not (store and g and LG.hasGem(store, lq)) or M.isCut(store, lq) then return false end
  set(store, "gcut." .. lq, true)
  set(store, "gcut.first", true)
  if M.cutCount(store) >= #LG.GEMS then set(store, "gcut.all", true) end
  if (store:var("gcut.wear") or "") == "" then store:setVar("gcut.wear", lq) end
  M.stats.cuts = M.stats.cuts + 1
  return true
end

-- the altar's imprint: a held gem not imprinted yet -> lit socket + the charm (+ families, the crest). -> info table | nil
function M.imprint(store, lq)
  local g = LG.BY_LQ[lq]
  if not (store and g and LG.hasGem(store, lq)) or M.isLit(store, lq) then return nil end
  set(store, "gshrine." .. lq, true)
  set(store, "gshrine.first", true)
  set(store, "items.has_" .. M.charmKey(g), true)
  local info = { sets = {}, crest = false }
  for _, s in ipairs(M.SETS) do
    local all = true
    for _, l in ipairs(s.lqs) do if not M.isLit(store, l) then all = false end end
    if all and not fl(store, "gshrine.set_" .. s.id) then set(store, "gshrine.set_" .. s.id, true); info.sets[#info.sets + 1] = s.id end
  end
  local n = M.litCount(store)
  for _, k in ipairs({ 6, 12, 18 }) do if n >= k then set(store, "gshrine.lit" .. k, true) end end
  if n >= #LG.GEMS and not fl(store, "gshrine.crest") then
    set(store, "gshrine.crest", true)
    set(store, "items.has_" .. M.CREST_KEY, true)
    info.crest = true
    M.stats.crest = M.stats.crest + 1
  end
  M.stats.imprints = M.stats.imprints + 1
  return info
end

-- the charm in battle: +BOOST % when the attacker is that legendary on Wes's side (1), its charm owned, the move of its type
function M.charmBoost(store, b, att, mv)
  if M.OFF or not (store and att and mv) or att.side ~= 1 then return nil end
  if b and b.noWriteBack50 then return nil end -- link / Battle Mode: never
  local g = LG.BY_SPECIES[att.species]
  if not g or not M.hasCharm(store, g) then return nil end
  local t = att.types or {}
  if mv.type ~= nil and (mv.type == t[1] or mv.type == t[2]) then return M.BOOST end
  return nil
end
function M.boostStats(R, b, att, mv, undo)
  local pct = M.charmBoost(M.session and M.session.store, b, att, mv)
  if not (pct and att.stats) then return false end
  local cat = R.category(b, mv)
  local ak = (cat == R.SPECIAL) and "spa" or "atk"
  if type(att.stats[ak]) ~= "number" then return false end
  undo[#undo + 1] = { att, ak, att.stats[ak] }
  att.stats[ak] = math.floor(att.stats[ak] * (100 + pct) / 100)
  M.stats.boosted = M.stats.boosted + 1
  return true
end
function M.installBattle()
  local ok, H = pcall(require, "src.colosseum.battle.Held50")
  if not ok or type(H) ~= "table" or type(H.applyStats) ~= "function" or H._cpgems1 then return end
  H._cpgems1 = true
  local o = H.applyStats
  H.applyStats = function(R, b, att, def, mv, ...)
    local undo = o(R, b, att, def, mv, ...)
    if not M.OFF and type(undo) == "table" then
      local okB, err = pcall(M.boostStats, R, b, att, mv, undo)
      if not okB then M.stats.err = tostring(err) end
    end
    return undo
  end
end

-- the KEY ITEMS rows (plus/items/PlusItems: owned = items.has_<key>)
function M.installItems(PI)
  if type(PI) ~= "table" or type(PI.ROWS) ~= "table" then return false end
  for _, g in ipairs(LG.GEMS) do
    local row = M.charmRow(g)
    if PI.ROWS[row] == nil then
      local r = { key = M.charmKey(g), id = row, charm = g.lq }
      PI.ROWS[row] = r
      if PI.BY_KEY then PI.BY_KEY[r.key] = r end
    end
  end
  if PI.ROWS[M.CREST_ROW] == nil then
    local r = { key = M.CREST_KEY, id = M.CREST_ROW }
    PI.ROWS[M.CREST_ROW] = r
    if PI.BY_KEY then PI.BY_KEY[r.key] = r end
  end
  return true
end

-- what a sealed hunt still needs, in words (JIRACHI / CELEBI's empty sockets)
function M.needWords(store, c, lq)
  local need = LG.NEED[lq]
  if not need then return "" end
  local have = 0
  for _, l in ipairs(need.gems) do if LG.hasGem(store, l) then have = have + 1 end end
  local keys = (lq == "lq13") and "the STAR CHART, STORM GLASS and GALE KEY" or "the HOURS KEY, CROWN KEY and SEAL KEYSTONE"
  if fl(store, need.open) then return "its door is open now." end
  return ("%d of the %d other gems, and %s."):format(have, #need.gems, keys)
end

-- ---- scenes -------------------------------------------------------------------------------------------------------------
local function showGem(f, g)
  local okV, GV = pcall(require, "src.colosseum.plus.legends.GemView")
  if okV and f and f.player and GV.KEY then
    local pl = f.player
    GV.showing = { f = f, key = GV.KEY[g.lq], i = GV.INDEX[g.lq], x = pl.x, y = (pl.y or 0) + 21, z = pl.z, t = 0 }
  end
end
local function fieldOf(s) return s and s.field and s.field.field and s.field:field() end

-- a gem pick over pages of M.PAGE: list = gem rows; -> g | nil
local function pickGem(p, key, list)
  local page = 1
  while true do
    local labels, map = {}, {}
    local n0 = (page - 1) * M.PAGE
    for i = n0 + 1, math.min(#list, n0 + M.PAGE) do labels[#labels + 1] = list[i].gem; map[#labels] = list[i] end
    local more = #list > n0 + M.PAGE
    if more then labels[#labels + 1] = "MORE..." end
    labels[#labels + 1] = "BACK"
    local i = p.choose(key, labels)
    if not i or labels[i] == "BACK" then return nil end
    if more and i == #labels - 1 then page = page + 1 else return map[i] end
  end
end

function M.cutterTalk(p)
  local s = M.session
  local store = s and s.store
  if not store then return end
  local f = fieldOf(s)
  p.speaker("hosk")
  if LG.gemCount(store) == 0 then p.say("gcut.no_gem"); return end
  if not fl(store, "gcut.asked") then
    p.say("gcut.intro")
    set(store, "gcut.asked", true)
    pcall(store.setQuest, store, "gcut", "active")
  end
  while true do
    local i = p.ask("gcut.menu", { "gcut.opt_cut", "gcut.opt_wear", "gcut.opt_ask", "gcut.opt_leave" }, { cut = tostring(M.cutCount(store)) })
    if i == 1 then
      local list = {}
      for _, g in ipairs(LG.GEMS) do if LG.hasGem(store, g.lq) and not M.isCut(store, g.lq) then list[#list + 1] = g end end
      if #list == 0 then p.say("gcut.none_left")
      else
        local g = pickGem(p, "gcut.which", list)
        if g then
          local v = { gem = g.gem, mon = g.name }
          if p.yesno("gcut.confirm", v) then
            showGem(f, g)
            p.say("gcut.cutting")
            local firstWear = (store:var("gcut.wear") or "") == ""
            M.cut(store, g.lq)
            if p.sound then pcall(p.sound, 0x3CA) end
            p.say("gcut.back", v)
            local okZ, shown = pcall(function() return require("src.colosseum.plus.legends.GemCrafts3").closeUp(p, f, g, "gcut.made", v) end) -- cpgems3: the new charm in close-up
            if not (okZ and shown) then p.say("gcut.made", v) end
            p.say("items.got_row", { item = g.name .. " CHARM" })
            if firstWear then p.say("gcut.worn_now") end
            if fl(store, "gcut.all") then p.say("gcut.all_done"); pcall(store.setQuest, store, "gcut", "done") end
          else p.say("gcut.later") end
        end
      end
    elseif i == 2 then
      local labels, map = {}, {}
      for _, g in ipairs(LG.GEMS) do if M.isCut(store, g.lq) then labels[#labels + 1] = g.name; map[#labels] = g end end
      if #labels == 0 then p.say("gcut.no_charm")
      else
        labels[#labels + 1] = "NONE"
        local j = p.choose("gcut.wear_which", labels)
        if j and map[j] then store:setVar("gcut.wear", map[j].lq); store.dirty = true; p.say("gcut.wear_set", { mon = map[j].name })
        elseif j then store:setVar("gcut.wear", "-"); store.dirty = true; p.say("gcut.wear_off") end
      end
    elseif i == 3 then p.say("gcut.explain")
    else p.say("gcut.later"); return end
  end
end

function M.enterTalk(p)
  local store = M.session and M.session.store
  if not store then return end
  p.speaker(nil)
  p.say("gshrine.enter")
  set(store, "gshrine.asked", true)
  pcall(store.setQuest, store, "gshrine", "active")
end

function M.altarTalk(p)
  local store = M.session and M.session.store
  if not store then return end
  p.speaker(nil)
  if fl(store, "gshrine.crest") then p.say("gshrine.altar_crest") else p.say("gshrine.altar", { n = tostring(M.litCount(store)) }) end
  if not fl(store, "gshrine.asked") then set(store, "gshrine.asked", true); pcall(store.setQuest, store, "gshrine", "active") end
end

function M.pedTalk(p, lq)
  local s = M.session
  local store = s and s.store
  local g = LG.BY_LQ[lq]
  if not (store and g) then return end
  local f = fieldOf(s)
  p.speaker(nil)
  local v = { gem = g.gem, mon = g.name, types = M.TYPE_WORDS[lq] or "" }
  if M.isLit(store, lq) then p.say("gshrine.story_" .. lq, v); return end
  if not LG.hasGem(store, lq) then
    if LG.NEED[lq] then
      v.need = M.needWords(store, s.watcher and s.watcher.content, lq)
      p.say("gshrine.empty_sealed", v)
    else p.say("gshrine.empty", v) end
    return
  end
  if not p.yesno("gshrine.offer", v) then p.say("gshrine.later", v); return end
  if not fl(store, "gshrine.asked") then set(store, "gshrine.asked", true); pcall(store.setQuest, store, "gshrine", "active") end
  p.lock()
  showGem(f, g)
  p.say("gshrine.imprint", v)
  local info = M.imprint(store, lq)
  if p.sound then pcall(p.sound, 0x3CA) end
  if p.sceneShake then pcall(p.sceneShake, 0.25, 0.6) end
  M._statuesDirty = true
  p.wait(0.6)
  p.say("gshrine.rise", v)
  p.say("gshrine.story_" .. lq, v)
  local okZ, shown = pcall(function() return require("src.colosseum.plus.legends.GemCrafts3").closeUp(p, f, g, "gshrine.charm", v) end) -- cpgems3: the new charm in close-up
  if not (okZ and shown) then p.say("gshrine.charm", v) end
  p.say("items.got_row", { item = g.name .. " CHARM" })
  for _, sid in ipairs(info and info.sets or {}) do
    local okT, line = pcall(function() return require("src.colosseum.plus.PlusContent").text(s.watcher.content, "gshrine", "set_" .. sid, "en") end)
    p.say("gshrine.set_lit", { set = (okT and type(line) == "string") and line or sid })
  end
  if info and info.crest then
    p.say("gshrine.crest")
    p.say("items.got_row", { item = "HEART CREST" })
    pcall(store.setQuest, store, "gshrine", "done")
  end
  p.unlock()
end

-- content load: the real talks in place of the data files' stand-ins (data runs sandboxed)
function M.apply(c)
  if M.OFF or type(c) ~= "table" or type(c.quests) ~= "table" then return false end
  local q = c.quests.gcut
  if q and q.scripts and not q._cpgems1 then
    q._cpgems1 = true
    q.scripts.talk_hosk = function(p) local ok, err = pcall(M.cutterTalk, p); if not ok then M.stats.err = tostring(err); error(err, 0) end end
  end
  local h = c.quests.gshrine
  if h and h.scripts and not h._cpgems1 then
    h._cpgems1 = true
    h.scripts.enter = function(p) M.enterTalk(p) end
    h.scripts.altar = function(p) M.altarTalk(p) end
    for _, g in ipairs(LG.GEMS) do
      local lq = g.lq
      h.scripts["ped_" .. lq] = function(p) local ok, err = pcall(M.pedTalk, p, lq); if not ok then M.stats.err = tostring(err); error(err, 0) end end
    end
  end
  M.stats.applied = M.stats.applied + 1
  return true
end

-- ---- the worn charm (field) ---------------------------------------------------------------------------------------------
local function now() return (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock() end
local function dropActor(f, a) if f and f.npcs and a then for i, b in ipairs(f.npcs) do if b == a then table.remove(f.npcs, i); return end end end end
local function hasActor(f, a) for _, b in ipairs(f.npcs or {}) do if b == a then return true end end return false end

-- pure: the charm's spot beside Wes at time t -> x, y, z
function M.wearPos(px, py, pz, t)
  local a = t * M.WEAR_SPIN
  return px + math.sin(a) * M.WEAR_R, (py or 0) + M.WEAR_Y + math.sin(t * 2.3) * 0.8, pz + math.cos(a) * M.WEAR_R
end

function M.tickWear(session, f)
  local store = session.store
  local lq = store:var("gcut.wear")
  local g = type(lq) == "string" and LG.BY_LQ[lq] or nil
  if g and not M.isCut(store, lq) then g = nil end
  local w = M.wear
  if w and (w.f ~= f or w.rec ~= f.rec or not g or w.lq ~= g.lq) then dropActor(w.f, w.a); M.wear = nil; w = nil end
  if not g or not f.player then return end
  if not w then
    if M._wearFailed == (g.lq .. tostring(f.rec)) then return end
    local okV, GV = pcall(require, "src.colosseum.plus.legends.GemView")
    local MI = require("src.colosseum.plus.PlusModelImport")
    local content = session.watcher and session.watcher.content
    local ok, m = pcall(MI.fieldModel, f, okV and GV.modelId(GV.KEY[g.lq], "lo") or "", content)
    if not (ok and m and m.mesh and okV) then M._wearFailed = g.lq .. tostring(f.rec); M.stats.wearFail = M.stats.wearFail + 1; return end
    local pl = f.player
    local a = GV.actor(m, pl.x, (pl.y or 0) + M.WEAR_Y, pl.z, M.INDEX[g.lq], 2.4, M.WEAR_SCALE, false)
    a.cpWear = true
    w = { f = f, rec = f.rec, lq = g.lq, a = a }
    M.wear = w
    M.stats.wearSpawn = M.stats.wearSpawn + 1
  end
  local pl = f.player
  w.a.x, w.a.y, w.a.z = M.wearPos(pl.x, pl.y, pl.z, now())
  f.npcs = f.npcs or {}
  if not hasActor(f, w.a) then f.npcs[#f.npcs + 1] = w.a end
end

-- ---- the altar's statues (field) ----------------------------------------------------------------------------------------
function M.tickAltar(session, f)
  local pf = session.field
  local def = f.rec and f.rec.plusRoom and pf and pf.roomSet and pf:roomSet(f)
  if not (def and def.id == M.ALTAR) then return end
  local n = M.litCount(session.store)
  if f._cpgems1 == f.rec and M._statueN == n and not M._statuesDirty then return end
  f._cpgems1, M._statueN, M._statuesDirty = f.rec, n, false
  local SF = require("src.colosseum.plus.statue.StatueField")
  SF.clear(f, "cpgems1")
  local list = {}
  for _, pr in ipairs(def.props or {}) do
    if pr.gemLq and M.isLit(session.store, pr.gemLq) and pr.dex then
      list[#list + 1] = { species = pr.dex, fam = pr.fam, shape = pr.shape, x = pr.x, y = pr.y or 0, z = pr.z, f = pr.f, h = 22 }
    end
  end
  M.stats.statues = SF.place(f, list, "cpgems1")
end

-- gcut.gem_held: a legendary gem is held (data conditions can't name LegendGems' { gems = n }: HOSK, SEFA's mail, the door)
function M.syncHeld(store)
  local want = LG.gemCount(store) > 0
  if fl(store, "gcut.gem_held") ~= want then set(store, "gcut.gem_held", want) end
  return want
end

-- ---- per frame (LegendField.tick's "-- cpgems1" line) ---------------------------------------------------------------------
function M.tick(session, f, dt)
  if M.OFF or not (session and session.store) then return end
  M.session = session
  local c = session.watcher and session.watcher.content
  if c and M._content ~= c then
    pcall(M.apply, c)
    local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
    if okP then M.installItems(PI) end
    M._content = c
  end
  M.installBattle()
  M.syncHeld(session.store)
  if not (f and f.rec) then return end
  local ok, err = pcall(M.tickWear, session, f)
  if not ok then M.stats.err = tostring(err) end
  ok, err = pcall(M.tickAltar, session, f)
  if not ok then M.stats.err = tostring(err) end
  ok, err = pcall(function() require("src.colosseum.plus.legends.GemCrafts2").tick(session, f, dt) end) -- cpgems2: the crest's ending, the families' gifts, spirits, the radar, the old moves
  if not ok then M.stats.err = tostring(err) end
end

return M
