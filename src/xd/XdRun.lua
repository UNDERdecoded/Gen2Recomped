-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: RUN MODES (xdrun1, user request 2026-12-24): SHINY ODDS, NUZLOCKE and the RANDOMIZER, as in
-- Colosseum (src/colosseum/runmodes). The rules and picks are Colosseum's game-neutral modules, unchanged:
--   * runmodes/ColoNuzRules (pure): the record (XdState `runModes`, the same shape), areas, the graveyard, the cap;
--   * runmodes/ColoRandom (pure): seeded picks (species / moves / BST band / legends);
--   * runmodes/Shiny1: the dial (OPTIONS TEXT & GAMEPLAY "SHINY ODDS", XD's own options document while XD runs),
--     the roll, the game's shiny personality (shinyPid);
--   * runmodes/ColoRun's battle wraps (Battle19 doBall / snagged / applyExp / doItem, BattleApp writeBack): they
--     read the record from f.scripts.shop.st.runModes - XD's shop adapter (Xd6Field.shop) is given that key here,
--     so the same wraps run XD's snags, level cap, no-items and fainted = dead. ColoRun.onBattle (the area line,
--     the cap) is called from XdBattle.new (XD does not go through BattleApp.new).
-- What is XD's own here:
--   * THE TRAINER ID: XD's state had none (the card / summary printed ""); a new game - or the first roll - draws
--     one 32-bit id word (secret id << 16 | id, the word 60.20 / Xd35Spot.shiny tests against), XdState.trainerId.
--   * SHINY: the POKeMON the player can get in the port - Shadow POKeMON in trainer battles, the POKe SPOT's wild
--     POKeMON, the new game's EEVEE - get the extra roll (DEFAULT: nothing rolled). A spot POKeMON keeps its own
--     personality (Xd35Spot's pid): shiny by the game's own test when it holds, kept when caught. A snag / catch
--     copies the personality and the player's ids into the member (Battle19.snagged).
--     NOT IN THIS ROUND: the 3D recolour / sparkle (Colosseum's Shiny1Import table is not in XD's cache - the next
--     XD cache bump); the port has no XD gift POKeMON natives yet (the gifts are not ported).
--   * NUZLOCKE: the areas are the room archives' place groups (Rules.areaOf: "M2_out" -> "M2"); each POKe SPOT
--     room is its own area (esaba_A / B / C). The first SNAG or CATCH in an area uses it; a wild catch in a used
--     area is refused like a snag. Fainted = dead, swept on the next field frame (the record keeps them); RUN OVER
--     offers KEEP PLAYING (rules off) / END RUN. NICKNAMES opens XD's name entry for a kept POKeMON.
--   * RANDOMIZER: Shadow / trainer POKeMON (XdBattle.trainer copies), the POKe SPOT's wild POKeMON (the battle's
--     copy), the starter, random moves, similar strength, keep legends. Seeded by the save; picked at load from the
--     cache's rows - nothing is written to the cache.
--   * SCREENS in XD's own window (Xd22Options' port page: band, value box, arrows, help box): the NEW GAME setup
--     after the name entry, and the OPTIONS page RUN RULES (the record, spoiler log, randomizer switches).
-- Off switch: XDRUN_OFF=1. No love.* at load.

local Rules = require("src.colosseum.runmodes.ColoNuzRules")
local Rnd = require("src.colosseum.runmodes.ColoRandom")

local M = {}
M.OFF = os.getenv and os.getenv("XDRUN_OFF") ~= nil
M.stats = { installs = 0, shinyShadow = 0, shinyWild = 0, shinyStarter = 0, wildTruth = 0, copied = 0, randomMons = 0,
  randomWild = 0, starters = 0, refusedWild = 0, buried = 0, named = 0, setups = 0, records = 0 }
M.pending = nil
M.HOST_NAME = os.getenv and os.getenv("XDRUN2_HOSTNAME") == "1" -- xdrun2: experiment, see M.openName
M.log = {}
local function note(s) M.log[#M.log + 1] = s; if #M.log > 200 then table.remove(M.log, 1) end end
M.note = note

local function St() return require("src.xd.XdState") end
local function CR() return require("src.colosseum.runmodes.ColoRun") end
local floor = math.floor

-- ---- the record -------------------------------------------------------------------------------------------
function M.rm(st)
  st = st or St().current
  local rm = st and st.runModes
  return type(rm) == "table" and rm or nil
end
function M.random(st) local rm = M.rm(st); return rm and not rm.rulesOffRandom and rm.random or nil end

-- XD's randomizer options: Colosseum's catalog (ColoRandom.CATALOG) + the POKe SPOT's wild POKeMON (xdrun2: the
-- item / mart rows are wired too - Xd21Box.give, Xd20MenuMart.open - and NUZLOCKE gets XD's DUPES CLAUSE)
M.CATALOG = {
  { key = "shadow", label = "SHADOW POKeMON", help = "Shadow POKeMON species are randomized. They stay Shadow: snag and purify as usual." },
  { key = "trainers", label = "TRAINER POKeMON", help = "Every other trainer's POKeMON (story, Mt. Battle, Colosseums)." },
  { key = "spots", label = "POKe SPOT POKeMON", help = "The wild POKeMON that come to the POKe SPOTs." },
  { key = "gifts", label = "STARTER POKeMON", help = "Your first POKeMON, and the gift and trade POKeMON." }, -- xdgift1: XdGift1 applies it to 43.37's gifts too
  { key = "moves", label = "RANDOM MOVES", help = "Trainer, wild and starter POKeMON get random move sets (Shadow moves stay)." },
  { key = "items", label = "FIELD ITEMS", help = "Treasure boxes and item gifts (same pocket; key items stay)." }, -- xdrun2
  { key = "marts", label = "MART STOCK", help = "Shops sell random items of the same pocket; POKe BALLS stay." }, -- xdrun2
  { key = "bst", label = "SIMILAR STRENGTH", help = "A random POKeMON keeps the original's strength band." },
  { key = "keepLegends", label = "KEEP LEGENDS", help = "Legendary-strength POKeMON (BST 580+) are never changed or picked." },
}
M.KEYS = {}
for _, c in ipairs(M.CATALOG) do M.KEYS[c.key] = true end
function M.full() local t = {}; for _, c in ipairs(M.CATALOG) do t[c.key] = true end; return t end
function M.any(random) if type(random) ~= "table" then return false end; for k, v in pairs(random) do if M.KEYS[k] and v then return true end end; return false end

-- the setup's choice -> a record (nil: every mode off); pure
function M.recordOf(choice, seed)
  if type(choice) ~= "table" then return nil end
  local anyR = M.any(choice.random)
  if not choice.nuzlocke and not anyR then return nil end
  local rm = Rules.new(choice, seed or CR().newSeed())
  rm.nuzlocke = choice.nuzlocke == true or nil
  rm.game = "xd"
  rm.opts.dupes = choice.dupes == true -- xdrun2: XD's DUPES CLAUSE (not one of Colosseum's Rules.OPTS)
  if anyR then
    rm.random = {}
    for k, v in pairs(choice.random) do if v and M.KEYS[k] then rm.random[k] = true end end
  end
  return rm
end

-- ---- the trainer id (XD's state had none) --------------------------------------------------------------------
function M.ids(st, rand)
  st = st or St().current
  if not st then return nil end
  if type(st.trainerId) ~= "number" then
    rand = rand or (love and love.math and love.math.random) or math.random
    st.trainerId = rand(0, 65535) * 65536 + rand(0, 65535)
    st.dirty = true
  end
  return { tid = st.trainerId % 65536, sid = floor(st.trainerId / 65536) % 65536 }
end

-- a personality for a POKeMON that has none (nature kept when known); pure over rand
function M.pidFor(nature, rand)
  rand = rand or (love and love.math and love.math.random) or math.random
  local p = rand(0, 65535) * 65536 + rand(0, 65535)
  if type(nature) == "number" and nature >= 0 and nature < 25 then
    p = p - p % 25 + nature
    if p > 0xFFFFFFFF then p = p - 25 end
  end
  return p
end

-- ---- the data ----------------------------------------------------------------------------------------------
M.cache = nil
function M.learnOf(sp)
  if M._learn == nil and M.cache then
    local ok, d = pcall(function() return require("src.xd.Xd10Import").load(M.cache) end)
    M._learn = ok and d and d.learn or false
  end
  return M._learn and M._learn[sp] or nil
end
function M.fill(sp, level)
  local out = require("src.xd.XdBattle").fillMoves(M.learnOf(sp), level or 5)
  return #out > 0 and out or nil
end
function M.pool(d)
  if d._xdrunPool then return d._xdrunPool end
  local pk = d.pkx and d.pkx.species
  local function hasModel(sp) return not pk or pk[sp] ~= nil end
  d._xdrunPool = { list = Rnd.pool(d.party and d.party.species, hasModel), species = d.party and d.party.species }
  return d._xdrunPool
end
local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
function M.name(d, sp)
  local r = d and d.party and d.party.species and d.party.species[sp]
  local nm = r and d.common and d.common[r.n]
  nm = nm and clean(nm) or ""
  return nm ~= "" and nm or ("#" .. tostring(sp))
end
M.SHADOW_MOVE_MIN = 355 -- XD's Shadow moves follow PSYCHO BOOST (354): kept on a randomized Shadow POKeMON
function M.moveTable(d) return d and d.battle and d.battle.moves end

-- a battle source (BattleApp.src shape) re-species'd; kind / key for the picks; pure over d
function M.reSrc(d, s, rm, kind, key)
  local random = rm and rm.random
  if not (s and s.species and random) then return s end
  local p = M.pool(d)
  local nsp = Rnd.on(random, kind) and Rnd.species(random, rm.seed, kind, key, s.species, p.list, p.species) or s.species
  local changed = nsp ~= s.species
  local c = s
  if changed or Rnd.on(random, "moves") then
    c = {}
    for k, v in pairs(s) do c[k] = v end
  end
  if changed then
    c.origSp, c.species = s.species, nsp
    c.name = M.name(d, nsp)
    local row = d.party.species[nsp]
    local srow = d.summary and d.summary.species and d.summary.species[nsp]
    c.base = row and row.b or c.base
    c.types = srow and srow.t or c.types
    local keep = {}
    for _, id in ipairs(s.moves or {}) do if id >= M.SHADOW_MOVE_MIN then keep[#keep + 1] = id end end
    local fill = M.fill(nsp, s.level) or {}
    for _, id in ipairs(fill) do
      if #keep >= 4 then break end
      local dup = false
      for _, x in ipairs(keep) do if x == id then dup = true end end
      if not dup then keep[#keep + 1] = id end
    end
    if #keep > 0 then c.moves = keep end
    M.stats.randomMons = M.stats.randomMons + 1
  end
  if Rnd.on(random, "moves") then
    local mv = Rnd.moves(rm.seed, kind .. ":" .. tostring(key), M.moveTable(d))
    if mv then
      local keep = {}
      for _, id in ipairs(c.moves or {}) do if id >= M.SHADOW_MOVE_MIN then keep[#keep + 1] = id end end
      for _, id in ipairs(mv) do if #keep < 4 then keep[#keep + 1] = id end end
      c.moves = keep
    end
  end
  return c
end

-- a new member of species sp at level (XdState's member shape)
function M.member(d, sp, level, moves)
  local R = require("src.colosseum.battle.BattleRules")
  local row = d.party.species[sp]
  local st = R.stats(row and row.b or { 50, 50, 50, 50, 50, 50 }, level)
  return { species = sp, level = level, moves = moves or M.fill(sp, level) or { 33 }, hp = st.hp, max = st.hp, name = M.name(d, sp) }
end

-- ---- the new game ------------------------------------------------------------------------------------------
-- after XdApp.begin made the new state: the record, the starter's re-species, the starter's shiny roll
function M.newGame(cache, st, choice)
  st = st or St().current
  if not st then return nil end
  M.cache = cache or M.cache
  M.ids(st)
  local rm = M.recordOf(choice, type(choice) == "table" and tonumber(choice.seed) or nil) -- onlmods4: a pasted SEED CODE's seed (else a new one)
  st.runModes = rm
  local d = cache and require("src.xd.XdBattle").data({ cache = cache })
  if rm and rm.random and rm.random.gifts and d then
    for i, m in ipairs(st.party or {}) do
      if m.species then
        local p = M.pool(d)
        local nsp = Rnd.species(rm.random, rm.seed, "gifts", "starter" .. i, m.species, p.list, p.species)
        if nsp ~= m.species then
          local n = M.member(d, nsp, m.level or 10)
          if rm.random.moves then n.moves = Rnd.moves(rm.seed, "starter:" .. i, M.moveTable(d)) or n.moves end
          n.origSpecies = m.species
          st.party[i] = n
          M.stats.starters = M.stats.starters + 1
          note(("starter %d: %s -> %s"):format(i, tostring(m.species), tostring(nsp)))
        end
      end
    end
  end
  -- SHINY ODDS: the starter
  local Sh = require("src.colosseum.runmodes.Shiny1")
  local odds = Sh.odds()
  if odds then
    local ids = M.ids(st)
    for _, m in ipairs(st.party or {}) do
      if type(m) == "table" and m.species and not m.shiny and Sh.hit(odds) then
        m.pid = m.pid or M.pidFor(m.nature)
        m.otId, m.otSid = ids.tid, ids.sid
        Sh.makeShiny(m, ids.tid, ids.sid)
        m.nature = m.pid % 25
        M.stats.shinyStarter = M.stats.shinyStarter + 1
      end
    end
  end
  st.dirty = true
  note(("new game: nuzlocke=%s random=%s"):format(tostring(rm and rm.nuzlocke), tostring(rm and rm.random ~= nil)))
  return rm
end

-- ---- the battle seams ---------------------------------------------------------------------------------------
local done = setmetatable({}, { __mode = "k" })
local function wrap(tbl, key, make)
  if type(tbl) ~= "table" or type(tbl[key]) ~= "function" then return end
  done[tbl] = done[tbl] or {}
  if done[tbl][key] then return end
  done[tbl][key] = true
  tbl[key] = make(tbl[key])
end
M.wrap = wrap

-- the shiny roll over a new XD battle (foe side): Shadow POKeMON + the wild one
function M.rollBattle(self, odds, ids, rand)
  local Sh = require("src.colosseum.runmodes.Shiny1")
  local n = 0
  for _, m in ipairs(self.b and self.b.sides[2] and self.b.sides[2].party or {}) do
    if self.xdWild and not m.shadowId then
      local w = self.opts and self.opts.wild
      m.pid = m.pid or (w and type(w.pid) == "number" and w.pid) or M.pidFor(m.nature, rand)
      m.xdrunCatch = true
      if ids and Sh.truth(m.pid, ids.tid, ids.sid) then m.shiny = true; M.stats.wildTruth = M.stats.wildTruth + 1
      elseif odds and Sh.rollFoe(self.f, m, odds, rand, ids) then n = n + 1; M.stats.shinyWild = M.stats.shinyWild + 1 end
    elseif m.shadowId and odds then
      m.pid = m.pid or M.pidFor(m.nature, rand)
      m.xdrunCatch = true
      if Sh.rollFoe(self.f, m, odds, rand, ids) then n = n + 1; M.stats.shinyShadow = M.stats.shinyShadow + 1 end
    end
  end
  return n
end

-- ---- xdrun2: the DUPES CLAUSE (XD option) ----------------------------------------------------------------------
-- A snag / catch of a POKeMON whose evolution family the run already holds (party, PC, graveyard, the areas'
-- keeps) does not use up its area: the area stays OPEN for a new family. XD records only (rm.game == "xd"):
-- Colosseum's Rules.snagged is unchanged for its own records.
function M.familyRoot(evo, sp)
  if type(sp) ~= "number" then return sp end
  if type(evo) ~= "table" then return sp end
  if not evo._xdrunPrev then
    local prev = {}
    for from, list in pairs(evo) do
      if type(from) == "number" and type(list) == "table" then
        for _, e in ipairs(list) do if type(e) == "table" and type(e.t) == "number" and e.t > 0 and e.t ~= from then prev[e.t] = prev[e.t] or from end end
      end
    end
    evo._xdrunPrev = prev
  end
  local prev, seen = evo._xdrunPrev, {}
  while prev[sp] and not seen[sp] do seen[sp] = true; sp = prev[sp] end
  return sp
end
function M.evoTable()
  local f = M._field
  local ok, d = pcall(function() return f and require("src.xd.XdBattle").data(f) end)
  return ok and d and d.evo or nil
end
-- is mon a dupe of what the run holds? (st: party + boxes; rm: graveyard, released, used areas); mon itself skipped
function M.isDupe(rm, st, mon, evo)
  if type(mon) ~= "table" or not mon.species then return false end
  local root = M.familyRoot(evo, mon.species)
  local function same(m) return type(m) == "table" and m ~= mon and m.species and M.familyRoot(evo, m.species) == root end
  for _, m in ipairs(st and st.party or {}) do if same(m) then return true end end
  for _, b in ipairs(st and st.boxes or {}) do for _, m in pairs(b.mons or {}) do if same(m) then return true end end end
  for _, e in ipairs(rm.graveyard or {}) do if same(e.mon) then return true end end
  for _, e in ipairs(rm.released or {}) do if same(e.mon) then return true end end
  for _, a in pairs(rm.areas or {}) do if type(a) == "table" and a.species and a.species ~= mon and same({ species = a.species }) then return true end end
  return false
end
function M.wrapDupes()
  wrap(Rules, "snagged", function(o) return function(rm, area, mon, ...)
    if type(rm) == "table" and rm.game == "xd" and Rules.live(rm) and rm.opts and rm.opts.dupes and Rules.areaState(rm, area) ~= "used" then
      local okD, dupe = pcall(M.isDupe, rm, St().current, mon, M.evoTable())
      if okD and dupe then
        rm.dupes = (rm.dupes or 0) + 1
        M.stats.dupes = (M.stats.dupes or 0) + 1
        if type(mon) == "table" then mon.nuzDupe = true end
        note(("dupe kept free in %s: %s"):format(tostring(area), tostring(mon and mon.name)))
        return nil
      end
    end
    return o(rm, area, mon, ...)
  end end)
  -- xdrun2: Xd18Battle runs a wild catch through Battle19's snag path (m.shadowId = "xd18wild" around the call), so
  -- ColoRun's Shadow-snag refusal fires first with "The snag is refused" (run r2d). In an XD wild battle the line
  -- says catch. XD records only.
  wrap(Rules, "maySnag", function(o) return function(rm, area, ...)
    local ok, why = o(rm, area, ...)
    if not ok and type(rm) == "table" and rm.game == "xd" and M._wildBattle and type(why) == "string" then
      why = why:gsub("The snag is refused", "The catch is refused")
      M.stats.refusedWild = M.stats.refusedWild + 1
    end
    return ok, why
  end end)
end

-- ---- xdrun2: FIELD ITEMS (treasure boxes / item gifts, Xd21Box.give) and MART STOCK (Xd20MenuMart.open) -----------
-- Colosseum's picks (ColoRandom.item / mart: same pocket, key items and POKe BALLS kept) over XD's item table with
-- the key-item rows (350+, numbered 500+ by the scripts) left out, so a key item is never given or picked.
M.KEY_ROW = 350
local plain = setmetatable({}, { __mode = "k" })
function M.plainItems(items)
  if type(items) ~= "table" then return nil end
  if plain[items] then return plain[items] end
  local t = {}
  for id, it in pairs(items) do if type(id) == "number" and id > 0 and id < M.KEY_ROW then t[id] = it end end
  plain[items] = t
  return t
end
-- an item id given in room `archive` -> the randomized id (pure over items)
function M.boxItem(rm, archive, item, items)
  local rnd = rm and not rm.rulesOffRandom and rm.random
  if not (rnd and rnd.items) or type(item) ~= "number" or item <= 0 or item >= M.KEY_ROW then return item end
  return Rnd.item(rm.seed, "box", tostring(archive or "?") .. ":" .. item, item, M.plainItems(items))
end
function M.martList(rm, shopId, list, items)
  local rnd = rm and not rm.rulesOffRandom and rm.random
  if not (rnd and rnd.marts) or type(list) ~= "table" then return list end
  local pi = M.plainItems(items)
  local out = Rnd.mart(rm.seed, "xd" .. tostring(shopId), list, pi)
  for i, id in ipairs(list) do if type(id) ~= "number" or id >= M.KEY_ROW then out[i] = id end end
  return out
end
local function itemsOf(s)
  local sh = s and (s.shop or require("src.xd.Xd6Field").shop(s))
  local d = sh and sh.items and sh:items()
  return d and d.items or nil
end
function M.wrapItems()
  local Box = require("src.xd.Xd21Box")
  wrap(Box, "give", function(o) return function(s, kind, item, qty, done, ...)
    if (kind == 1 or kind == 4) and type(item) == "number" then
      local rm = M.rm(s and s.state)
      local nid = M.boxItem(rm, s and s.rec and s.rec.archive, item, itemsOf(s))
      if nid ~= item then
        M.stats.items = (M.stats.items or 0) + 1
        note(("item %d -> %d (%s)"):format(item, nid, tostring(s.rec and s.rec.archive)))
        item = nid
      end
    end
    return o(s, kind, item, qty, done, ...)
  end end)
  local Mart = require("src.xd.Xd20MenuMart")
  wrap(Mart, "open", function(o) return function(bag, shopId, ...)
    local r = o(bag, shopId, ...)
    local u = bag and bag.ui
    local okS, sh = pcall(function() return bag:shop() end)
    sh = okS and sh or nil
    local rm = sh and sh.st and sh.st.runModes or M.rm()
    if r and u and u.kind == "mart20" and u.row and type(rm) == "table" and rm.random and rm.random.marts and not rm.rulesOffRandom then
      local row = {}
      for k, v in pairs(u.row) do row[k] = v end
      local d = sh and sh.items and sh:items()
      row.items = M.martList(rm, shopId, u.row.items, d and d.items)
      u.row = row
      M.stats.marts = (M.stats.marts or 0) + 1
    end
    return r
  end end)
end

function M.ensureWraps()
  pcall(M.wrapDupes) -- xdrun2
  pcall(M.wrapItems) -- xdrun2
  local XB = require("src.xd.XdBattle")
  -- the randomizer: XdBattle.trainer's party, a copy
  wrap(XB, "trainer", function(o) return function(d, deckNo, idx, ...)
    local out = o(d, deckNo, idx, ...)
    local rm = M.rm()
    if out and rm and rm.random and (rm.random.shadow or rm.random.trainers or rm.random.moves) and not rm.rulesOffRandom then
      local c = {}
      for k, v in pairs(out) do c[k] = v end
      c.party = {}
      for k, s in ipairs(out.party or {}) do
        local kind = s.shadowId and "shadow" or "trainers"
        local key = s.shadowId and ("S" .. tostring(s.shadowId)) or (tostring(deckNo) .. ":" .. tostring(idx) .. ":" .. k)
        local ok, r = pcall(M.reSrc, d, s, rm, kind, key)
        c.party[k] = ok and r or s
      end
      return c
    end
    return out
  end end)
  wrap(XB, "new", function(o) return function(f, id, opts, ...)
    opts = opts or {}
    M.cache = f and f.cache or M.cache
    local rm = M.random() and M.rm()
    if opts.wild and rm and (rm.random.spots or rm.random.moves) then
      local d = XB.data(f)
      if d then
        local w = {}
        for k, v in pairs(opts.wild) do w[k] = v end
        local key = "spot" .. tostring(w.spot or "?") .. ":" .. tostring(w.species) .. ":" .. tostring(w.pid or "")
        local s = M.reSrc(d, { species = w.species, level = w.level or 10, moves = w.moves or M.fill(w.species, w.level or 10) }, rm, "spots", key)
        if s.species ~= w.species then w.origSpecies, w.species = w.species, s.species; M.stats.randomWild = M.stats.randomWild + 1 end
        if s.species ~= w.origSpecies or rm.random.moves then w.moves = s.moves end
        local o2 = {}
        for k, v in pairs(opts) do o2[k] = v end
        o2.wild = w
        opts = o2
      end
    end
    local self, why = o(f, id, opts, ...)
    M._wildBattle = self and self.xdWild and true or nil -- xdrun2: the refusal line's wording (Rules.maySnag wrap)
    if self then
      local st = St().current
      local odds = require("src.colosseum.runmodes.Shiny1").odds()
      local ids = (odds or self.xdWild) and M.ids(st) or nil
      pcall(M.rollBattle, self, odds, ids)
      pcall(CR().onBattle, self) -- the area line, the level cap (ColoRun reads the record through the shop)
    end
    return self, why
  end end)
  local B19 = require("src.colosseum.battle.Battle19")
  -- a wild catch in a used area: refused like a snag (ColoRun refuses Shadow ones)
  wrap(B19, "doBall", function(o) return function(self, ch, ev)
    local m = ch and ch.target
    if self.xd and self.xdWild and m and not m.shadowId and (m.hp or 0) > 0 then
      local rm = M.rm()
      if Rules.live(rm) then
        local ok, why = Rules.maySnag(rm, CR().areaOf(self.f))
        if not ok then
          M.stats.refusedWild = M.stats.refusedWild + 1
          why = why:gsub("The snag is refused", "The catch is refused")
          ev[#ev + 1] = { t = "msg", id = why, nuz = true }
          return
        end
      end
    end
    return o(self, ch, ev)
  end end)
  -- the personality / ids into the snagged or caught member
  wrap(B19, "snagged", function(o) return function(self, m, item, ...)
    local full = self.xd and M.partyFull(self) -- xdrun3
    local r = o(self, m, item, ...)
    if self.xd and M.PCLINE4 then pcall(M.pcLine4, self, m, full) -- xdcatch4: 20358 (PC) / 20482 (party) at the battle's end, FROM CODE 0x802097A8
    elseif full then pcall(M.pcLine, self, m) end -- xdrun3: XD's own "\1\22 was sent to the PC STORAGE SYSTEM." after the Gotcha line
    if self.xd and m and m.xdrunCatch and type(m.pid) == "number" then
      local list = self.snaggedList
      local mem = list and list[#list]
      local ids = M.ids()
      if mem and ids then
        mem.pid = m.pid
        mem.otId, mem.otSid = ids.tid, ids.sid
        if m.shiny then mem.shiny = true end
        if m.shiny or self.xdWild then mem.nature = m.pid % 25 end
        M.stats.copied = M.stats.copied + 1
        local st = St().current
        if st then st.dirty = true end
      end
    end
    return r
  end end)
  pcall(M.wrapChamber) -- xdrun3
  pcall(CR().ensureWraps)
end

-- xdrun3: PURIFICATION RULES (XD's PURIFY CHAMBER, Xd20Chamber), as Colosseum's "a dead Shadow POKeMON can never be
-- purified": while the Nuzlocke rules are live a dead POKeMON (fainted and flagged, before or after the sweep) can't be
-- put on a SET (place / placeFrom refused: "dead"), and a dead Shadow POKeMON is never purified (purify refused).
-- The chamber's POKeMON are the player's own and alive: RUN OVER counts them (pcAlive).
function M.chamberDead(st, m)
  return Rules.live(M.rm(st)) and Rules.isDead(m) or false
end
function M.wrapChamber()
  local C = require("src.xd.Xd20Chamber")
  wrap(C, "place", function(o) return function(st, k, i, ...)
    if M.chamberDead(st, st and st.party and st.party[i]) then M.stats.chamberRefused = (M.stats.chamberRefused or 0) + 1; return false, "dead" end
    return o(st, k, i, ...)
  end end)
  wrap(C, "placeFrom", function(o) return function(st, k, src, ...)
    if src and M.chamberDead(st, src.m) then M.stats.chamberRefused = (M.stats.chamberRefused or 0) + 1; return false, "dead" end
    return o(st, k, src, ...)
  end end)
  wrap(C, "purify", function(o) return function(st, k, ...)
    local set = st and st.chamber20 and st.chamber20.sets and st.chamber20.sets[k]
    if set and M.chamberDead(st, set.shadow) then M.stats.chamberRefused = (M.stats.chamberRefused or 0) + 1; return false, "dead" end
    return o(st, k, ...)
  end end)
end

-- xdrun3: THE SNAG's TEXT. XD's fight_common rows (read from the user's cache): the snag line is 20441 "\1\19 threw a
-- SNAG BALL!", the success line 20448 "Gotcha!\1\0\1\22 was caught!" - the game's own words for a snag too (no
-- "snagged" success row exists; XdBattle.FIGHT_IDS already maps Battle19's GOTCHA 30495 to it). A full party sends the
-- snagged POKeMON to the PC and the game says so: 20495 "\1\22 was sent to\1\0the PC STORAGE SYSTEM." (the port
-- boxed it silently). RECONSTRUCTED: the row is shown right after the Gotcha line (its caller in start.dol not traced).
M.PC_LINE = 20495
function M.partyFull(self)
  local s = self and self.f and self.f.scripts and self.f.scripts.shop
  local party = s and s.st and s.st.party
  return type(party) == "table" and #party >= 6 or false
end
function M.pcLine(self, m)
  if type(self.queue) ~= "table" then return false end
  table.insert(self.queue, 1, { t = "msg", id = M.PC_LINE, vars = { [0x16] = m } })
  M.stats.pcLines = (M.stats.pcLines or 0) + 1
  return true
end
-- xdcatch4: THE CAUGHT POKeMON's LINE, FROM CODE. start.dol's battle-end process (0x80209500..; after the win / prize
-- part 0x8020D83C) loops over the caught POKeMON (0x802096E8..0x802097FC): 0x80218EF0 puts each one in the party
-- (0x8014CF5C returns the slot, -1 = party full -> the PC, returns 1) and then 0x802097A8..0x802097E0 always shows
-- one battle line: 20358 (0x4F86) "\1\22 was sent to\1\0the PC STORAGE SYSTEM.\1m" when it returned 1, else 20482
-- (0x5002) "\1\22 joined your party!\1m" (0x80237264 line, 0x80237188 wait). So every catch / snag gets a line, at
-- the END of the battle (after the win and prize lines; a snag mid-battle waits for it), not right after Gotcha
-- (xdrun3's 20495 is not this row). The lines are queued here and put just before the battle's "finish" event: the
-- battle's own next() is wrapped per instance (Battle19 / Battle20 redefine BA.next, an instance field survives
-- that). XDCATCH4_PCLINE=0 reverts to xdrun3's pcLine (20495 after Gotcha, full party only). The nickname prompt in
-- 0x80218EF0 (20357, battle type 0xC only) is not ported.
M.PCLINE4 = os.getenv("XDCATCH4_PCLINE") ~= "0"
M.LINE_PC4, M.LINE_PARTY4 = 20358, 20482
function M.pcLine4(self, m, full)
  if type(self) ~= "table" or type(self.queue) ~= "table" then return false end
  local list = rawget(self, "_xdcatch4lines") or {}
  rawset(self, "_xdcatch4lines", list)
  list[#list + 1] = { t = "msg", id = full and M.LINE_PC4 or M.LINE_PARTY4, vars = { [0x16] = m }, xdcatch4 = true }
  if not rawget(self, "_xdcatch4next") then
    rawset(self, "_xdcatch4next", true)
    local BA = require("src.colosseum.battle.BattleApp")
    local prev = rawget(self, "next") -- an instance next already there (Xd41Text's sim47) is kept in the chain
    rawset(self, "next", function(app, ...)
      local r = (prev or BA.next)(app, ...)
      pcall(M.flushLines4, app)
      return r
    end)
  end
  M.stats.pcLines4 = (M.stats.pcLines4 or 0) + 1
  return true
end
-- (pure over app) once the event before "finish" is current (every win / prize / trainer line already queued before
-- "finish"), the caught lines go in front of it
function M.flushLines4(app)
  local list = rawget(app, "_xdcatch4lines")
  local q = app.queue
  if not (list and #list > 0 and type(q) == "table" and q[1] and q[1].t == "finish") then return false end
  for i = #list, 1, -1 do table.insert(q, 1, list[i]) end
  rawset(app, "_xdcatch4lines", nil)
  return true
end

-- XD's shop adapter (Xd6Field.shop): runModes on its state table (ColoRun's wraps read shop.st.runModes)
function M.wrapShop()
  local X6 = require("src.xd.Xd6Field")
  wrap(X6, "shop", function(o) return function(s, ...)
    local sh = o(s, ...)
    local proxy = sh and sh.st
    local mt = proxy and getmetatable(proxy)
    if mt and not mt._xdrun then
      local oi, on = mt.__index, mt.__newindex
      local st = s.state
      setmetatable(proxy, { _xdrun = true,
        __index = function(t, k) -- xdrun2: a function __index returning nil no longer falls through to oi[k] (run r2a crash)
          if k == "runModes" then return st.runModes end
          -- xdrun2: Battle19.snagged's full-party path appends to st.box19, which XD's proxy dropped (run r2b:
          -- "attempt to get length of field 'box19'", the snag lost). Each append goes to XD's PC (Xd20Chamber.toBox).
          if k == "box19" then
            return setmetatable({}, { __newindex = function(_, _, m)
              if type(m) == "table" then pcall(require("src.xd.Xd20Chamber").toBox, st, m); st.dirty = true; M.stats.toPc = (M.stats.toPc or 0) + 1 end
            end })
          end
          if type(oi) == "function" then return oi(t, k) end
          return oi and oi[k]
        end,
        __newindex = function(t, k, v) if k == "runModes" then st.runModes = v; st.dirty = true; return end; if on then return on(t, k, v) end; rawset(t, k, v) end })
    end
    return sh
  end end)
end

-- ---- the field: the sweep, notices, RUN OVER, nicknames (XD's window) -------------------------------------------
function M.areaLabel(area)
  local spot = { esaba_A = "POKe SPOT 1", esaba_B = "POKe SPOT 2", esaba_C = "POKe SPOT 3" }
  return spot[area] or ("AREA " .. tostring(area))
end

local function pcAlive(st)
  local n = 0
  for _, b in ipairs(st.boxes or {}) do
    for _, m in pairs(b.mons or {}) do if type(m) == "table" and m.species and not Rules.isDead(m) then n = n + 1 end end
  end
  for _, set in ipairs(st.chamber20 and st.chamber20.sets or {}) do -- xdrun3: the PURIFY CHAMBER's POKeMON count too
    local ms = { set.shadow or false }
    for _, x in ipairs(set.normals or {}) do ms[#ms + 1] = x end
    for _, m in ipairs(ms) do if type(m) == "table" and m.species and not Rules.isDead(m) then n = n + 1 end end
  end
  return n
end
M.pcAlive = pcAlive

function M.say(f, text)
  f._xdrunNotes = f._xdrunNotes or {}
  f._xdrunNotes[#f._xdrunNotes + 1] = text
  note("say: " .. text:gsub("\n", " "))
end

function M.revive(f, st)
  local rm = M.rm(st)
  if not rm then return 0 end
  local n = Rules.revive(rm, st.party, function(m) m.hp = m.max; m.status = nil end, function(m)
    for _, b in ipairs(st.boxes or {}) do
      b.mons = b.mons or {}
      for i = 1, 30 do if b.mons[i] == nil then b.mons[i] = m; return end end
    end
  end)
  rm.runOverOpen = nil
  st.dirty = true
  pcall(St().save, st)
  M.say(f, ("The run's %d POKeMON are back.\nThe rules are off for this save."):format(n))
  return n
end

function M.openRunOver(f, st)
  local rm = M.rm(st)
  rm.runOver, rm.runOverOpen = true, true
  pcall(St().save, st)
  f._xdrunPanel = M.panel({ cache = f.cache, field = f, title = "RUN OVER", modal = true, sel = 2, rows = {
    { kind = "section", label = "No POKeMON is left to fight. The save is kept; nothing was deleted." },
    { kind = "run", label = "KEEP PLAYING (RULES OFF)", note = "Every fallen POKeMON comes back, healed.", valueFn = function() return "GO" end, run = function(p) p:close(); M.revive(f, st) end },
    { kind = "run", label = "END RUN", note = "Save and go back.", valueFn = function() return "GO" end, run = function(p)
        p:close(); rm.runOverOpen = nil; rm.ended = true; pcall(St().save, st)
        if f.back then pcall(f.back, f) end
      end },
  } })
end

function M.frame(f)
  local s = f and f.scripts
  local st = s and s.state
  local rm = M.rm(st)
  if not rm or f.battle or f._xdrunPanel then return end
  if f.bag and f.bag.ui then return end
  if f.events and (f.events.box or f.events.choiceBox) then return end
  if s.busy and s:busy() then return end
  if Rules.live(rm) then
    local res = Rules.sweep(rm, st.party, os.time and os.time() or 0)
    if #res.buried > 0 then
      M.stats.buried = M.stats.buried + #res.buried
      local names = {}
      for _, e in ipairs(res.buried) do names[#names + 1] = tostring(e.mon.name or e.mon.species) end
      M.say(f, table.concat(names, ", ") .. (#names > 1 and " are" or " is") .. " gone for good.\n(NUZLOCKE: moved to the graveyard)")
      st.dirty = true
      pcall(St().save, st)
    end
    if (rm.runOverOpen or Rules.runOver(rm, st.party, pcAlive(st))) and not rm.ended then
      f._xdrunNotes = nil
      return M.openRunOver(f, st)
    end
  end
  local q = f._nuzName -- ColoRun's snagged wrap queues kept POKeMON to name (NICKNAMES)
  if q and #q > 0 then
    local mem = table.remove(q, 1)
    return M.openName(f, mem)
  end
  local n = f._xdrunNotes
  if n and #n > 0 then
    local text = table.remove(n, 1)
    local rows = {}
    for l in (text .. "\n"):gmatch("([^\n]*)\n") do if l ~= "" then rows[#rows + 1] = { kind = "section", label = l } end end
    rows[#rows + 1] = { kind = "run", label = "CONTINUE", note = "Press A to go on.", valueFn = function() return "OK" end, run = function(p) p:close() end } -- xdrun2: the value box read NIL (r2d)
    f._xdrunPanel = M.panel({ cache = f.cache, field = f, title = rm.nuzlocke and "NUZLOCKE" or "RUN", rows = rows })
  end
end

-- xdrun3: the name entry's text with its title row (15121 "Your name?") swapped for the game's own nickname question
-- (name_entry_menu 15122 "\1N's nickname?", \1N = the POKeMON's name); the raw code-7 font prefix is kept
M.NICK_TITLE = 15122
function M.nickText(txt, mem)
  if type(txt) ~= "table" then return nil end
  local t = {}
  for k, v in pairs(txt) do t[k] = v end
  local q = txt[M.NICK_TITLE]
  if type(q) == "string" then
    local nm = tostring(mem and (mem.name or mem.species) or "")
    t[15121] = (q:gsub("\1N", function() return nm end))
  end
  return t
end

-- NICKNAMES: XD's name entry for the kept POKeMON (its species name the default)
function M.openName(f, mem)
  local ok, scr = pcall(function()
    local N = require("src.xd.XdName")
    local okT, txt = pcall(f.cache.loadLua, f.cache, N.TEXT)
    txt = M.nickText(okT and type(txt) == "table" and txt or nil, mem); okT = txt ~= nil -- xdrun3: the title is the game's "\1N's nickname?" (15122), not "Your name?"
    -- xdrun3: it IS shown (the g.origin fix of r2f); the shots looked empty because the harness closed the entry in the
    -- same tick it asked for the shot (captureScreenshot reads the frame drawn after). M.HOST_NAME stays off.
    local app = M._app
    local host = app and app.screen == f and app or nil
    local mode0 = host and host.mode
    local e
    e = N.new({ text = okT and type(txt) == "table" and txt or {}, defaults = { tostring(mem.name or "") }, done = function(name)
      if type(name) == "string" and name ~= "" then mem.name = name end
      M.stats.named = M.stats.named + 1
      if host and host.screen == e then host.screen, host.mode = f, mode0 end
      f._xdrunPanel = nil
      local st = f.scripts and f.scripts.state
      if st then st.dirty = true; pcall(St().save, st) end
    end })
    pcall(e.loadArt, e, f.cache, nil) -- xdrun3: no index = no Michael on the left (this names a POKeMON, not the player)
    if host and M.HOST_NAME then host.screen, host.mode = e, "front"; M.stats.nameHosted = (M.stats.nameHosted or 0) + 1 end
    return e
  end)
  if ok and scr then scr.xdrunLove = true; f._xdrunPanel = scr end
end

function M.hookField(f)
  if not f or rawget(f, "_xdrunHooked") then return end
  rawset(f, "_xdrunHooked", true)
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local function orig(name) return rawget(f, name) or F[name] end
  local up, dr, kp, gp, tp = orig("update"), orig("draw"), orig("keypressed"), orig("gamepadpressed"), orig("touchpressed")
  local function live(self) local p = self._xdrunPanel; return p and not self.battle and not p.closed and not p.finished and p end
  f.update = function(self, dt, ...)
    local p = self._xdrunPanel
    if p and not self.battle then
      if p.closed and not p.closing or p.finished then self._xdrunPanel = nil
      else
        local okU, e = pcall(p.update, p, dt)
        if not okU and not rawget(p, "_xdrunErrU") then rawset(p, "_xdrunErrU", true); note("panel update: " .. tostring(e)); print("xdrun panel update: " .. tostring(e)) end -- xdrun2
        return
      end
    end
    local r = up(self, dt, ...)
    pcall(M.frame, self)
    return r
  end
  f.draw = function(self, ...)
    local r = dr(self, ...)
    local p = live(self)
    if p then
      M.stats.panelDraws = (M.stats.panelDraws or 0) + 1
      -- xdrun2: the field leaves its transform set; XdName draws without g.origin (Xd22Options does it itself), so the
      -- name entry was drawn off screen (r2e: 60 draws, no error, the field in the shot)
      local G = love and love.graphics
      if G and p.xdrunLove then G.push("all"); G.origin(); G.setShader(); G.setScissor() end
      local okD, e = pcall(p.draw, p)
      if G and p.xdrunLove then G.pop() end
      if not okD and not rawget(p, "_xdrunErr") then rawset(p, "_xdrunErr", true); note("panel draw: " .. tostring(e)); print("xdrun panel draw: " .. tostring(e)) end -- xdrun2
    end
    return r
  end
  f.keypressed = function(self, key, ...)
    local p = live(self)
    if p then pcall(p.keypressed, p, key); return end
    return kp(self, key, ...)
  end
  f.gamepadpressed = function(self, j, b, ...)
    local p = live(self)
    if p then if p.xdrunLove then pcall(p.gamepadpressed, p, j, b) else pcall(p.gamepadpressed, p, b) end; return end
    if gp then return gp(self, j, b, ...) end
  end
  f.touchpressed = function(self, id, x, y, ...)
    local p = live(self)
    if p then if p.xdrunLove then pcall(p.touchpressed, p, id, x, y) else pcall(p.touchpressed, p, x, y) end; return end
    if tp then return tp(self, id, x, y, ...) end
  end
end

-- ---- XD's window: a panel on Xd22Options' port page ------------------------------------------------------------
-- o = { cache, field, title, rows = { {kind = "run"|"section", label, note, valueFn, greyFn, run(panel, dir)} }, sel,
--       modal (B does nothing), onBack, onClose }
function M.panel(o)
  local O = require("src.xd.Xd22Options")
  local p = O.new({ cache = o.cache, field = o.field, onClose = o.onClose })
  local rows = o.rows
  p.titleText = o.title
  p.pageId = function() return "xdrun" end
  p.rows = function() return rows end
  p.setPage = function() end
  p.drawPageMark = function() end
  p.portKey = function(me, k)
    if k == "b" then
      if o.modal then return true end
      me:sound("cancel"); if o.onBack then pcall(o.onBack, me) end; me:close(); return true
    end
    if k == "up" or k == "down" then return O.portKey(me, k) end
    local r = rows[me.sel or 0]
    if not r or r.kind == "section" then return true end
    if r.greyFn and r.greyFn() then me:sound("cancel"); return true end
    local dir = k == "left" and -1 or ((k == "right" or k == "a") and 1 or nil)
    if not dir then return true end
    me:sound(k == "a" and "decide" or "cursor")
    if r.run then r.run(me, dir) end
    return true
  end
  p.sel = o.sel or #rows
  p.portAlpha = { [p.sel] = 255 }
  p.choice = o.choice
  return p
end

local function onoff(v) return v and "ON" or "OFF" end

M.NUZ_ROWS = {
  { key = "nuzlocke", label = "NUZLOCKE", help = "Keep one POKeMON per area (the first snag or catch). Fainted = gone for good." },
  { key = "giftsCount", label = "  GIFTS USE AN AREA", help = "ON: a gift uses up its area like a snag. OFF: gifts are free." }, -- xdrun2: the long label ran under the value box (r2a)
  { key = "nicknames", label = "  NICKNAMES", help = "Name every POKeMON you keep." },
  { key = "levelCap", label = "  LEVEL CAP", help = "EXP stops at the highest level on the foe's side." },
  { key = "noItems", label = "  NO ITEMS IN BATTLE", help = "The bag's items can't be used in battle (balls still can)." },
  { key = "dupes", label = "  DUPES CLAUSE", help = "A POKeMON whose evolution family you already have doesn't use up its area." }, -- xdrun2
}

function M.defaultChoice()
  local c = { nuzlocke = false, random = {} }
  for k, v in pairs(Rules.DEFAULT_OPTS) do c[k] = v end
  c.dupes = true -- xdrun2
  return c
end

-- the switch rows over a choice table c (fixedNuz: a running save's Nuzlocke rows can't change)
function M.choiceRows(c, fixedNuz)
  local rows = { { kind = "section", label = "NUZLOCKE" } }
  for _, r in ipairs(M.NUZ_ROWS) do
    local key = r.key
    rows[#rows + 1] = { kind = "run", label = r.label, note = r.help, valueFn = function() return onoff(c[key]) end,
      greyFn = function() return fixedNuz or (key ~= "nuzlocke" and not c.nuzlocke) end,
      run = function() c[key] = not c[key] end }
  end
  rows[#rows + 1] = { kind = "section", label = "RANDOMIZER" }
  for _, e in ipairs(M.CATALOG) do
    local key = e.key
    rows[#rows + 1] = { kind = "run", label = e.label, note = e.help, valueFn = function() return onoff(c.random[key]) end,
      run = function() c.random[key] = not c.random[key] or nil end }
  end
  rows[#rows + 1] = { kind = "run", label = "RANDOMIZER: FULL", note = "Every randomizer option on.", valueFn = function() return "SET" end, run = function() c.random = M.full() end }
  rows[#rows + 1] = { kind = "run", label = "RANDOMIZER: ALL OFF", note = "Every randomizer option off.", valueFn = function() return "SET" end, run = function() c.random = {} end }
  -- onlmods4: PLAY WITH A FRIEND - SEED CODE (copy) / PASTE SEED CODE (NEW GAME only), ColoRunSetup.seedRows'
  -- logic in XD's row shape; the row's note shows what happened
  local okS, CS = pcall(require, "src.colosseum.runmodes.ColoRunSetup")
  if okS and CS.seedRows then
    rows[#rows + 1] = { kind = "section", label = "PLAY WITH A FRIEND" }
    for _, sr in ipairs(CS.seedRows(c, fixedNuz, M.KEYS)) do
      local row = { kind = "run", label = sr.label, note = sr.help, valueFn = sr.value, greyFn = sr.grey }
      row.run = function() sr.run(); if c._seedNote then row.note = c._seedNote end end
      rows[#rows + 1] = row
    end
  end
  return rows
end

-- the NEW GAME setup screen (XD's window)
function M.setupPanel(cache, onDone)
  local c = M.defaultChoice()
  local rows = M.choiceRows(c, false)
  rows[#rows + 1] = { kind = "run", label = "START", note = "Begin with these rules. Nothing is ever deleted: the fallen stay in the record.",
    valueFn = function()
      local t = {}
      if c.nuzlocke then t[#t + 1] = "NUZLOCKE" end
      if M.any(c.random) then t[#t + 1] = "RANDOM" end
      return #t > 0 and table.concat(t, " + ") or "STANDARD"
    end,
    run = function(p) if p.xdrunPicked then return end; p.xdrunPicked = true; p:close(); onDone(c) end }
  M.stats.setups = M.stats.setups + 1
  local p = M.panel({ cache = cache, title = "NEW GAME: RUN MODES", rows = rows, modal = true, choice = c })
  return p, c
end

-- a screen object for app.screen around a panel (love's argument shapes)
function M.screenOf(p, finished)
  local scr = {}
  function scr:update(dt) p:update(dt); if p.finished or (p.closed and not p.inst) then finished() end end
  function scr:draw() p:draw() end
  function scr:keypressed(key) return p:keypressed(key) end
  function scr:gamepadpressed(_, b) return p:gamepadpressed(b) end
  function scr:touchpressed(_, x, y) return p:touchpressed(x, y) end
  function scr:mousepressed(x, y, b) if b == 1 then return p:touchpressed(x, y) end end
  function scr:textinput() end
  function scr:keyreleased() end
  function scr:mousereleased() end
  function scr:quit() end
  scr.panel = p
  return scr
end

-- XdApp: NEW GAME (after the name entry) -> the setup -> the game; the record written into the new state
function M.installApp(A)
  if M.OFF or not A or A._xdrun then return end
  A._xdrun = true
  local oBegin = A.begin
  A.begin = function(app, isNew, ...)
    M._app = app -- xdrun2: the name entry is hosted as the app's screen (M.openName)
    if not isNew then return oBegin(app, isNew, ...) end
    local function go(choice)
      local r = oBegin(app, isNew)
      pcall(function()
        local st = St().current
        M.newGame(app.cache, st, choice)
        St().save(st)
      end)
      return r
    end
    if M.pending ~= nil or CR().skipAsk() then
      local c = M.pending; M.pending = nil
      return go(c)
    end
    local ok, p = pcall(M.setupPanel, app.cache, function(choice) app._xdrunChoice = choice end)
    if not ok or not p then return go(nil) end
    local fired = false
    app.screen, app.mode = M.screenOf(p, function()
      if fired then return end
      fired = true
      go(app._xdrunChoice)
    end), "front"
    return true
  end
end

-- ---- the OPTIONS page RUN RULES (the record; Colosseum's P*DA entry) ---------------------------------------------
function M.recordLines(st, area)
  local rm = M.rm(st)
  if not rm then return { "No NUZLOCKE or RANDOMIZER on this save (they are chosen at NEW GAME)." } end
  local out = {}
  if rm.nuzlocke then
    if area then out[#out + 1] = ("You are in %s: %s."):format(M.areaLabel(area), Rules.areaState(rm, area) == "used" and "USED" or "OPEN") end
    for _, l in ipairs(Rules.lines(rm, M.areaLabel)) do out[#out + 1] = l end
    if rm.opts and rm.opts.dupes then out[#out + 1] = ("DUPES CLAUSE ON: %d dupe(s) kept without using an area."):format(rm.dupes or 0) end -- xdrun2
  end
  if rm.random and next(rm.random) then
    local on = {}
    for _, c in ipairs(M.CATALOG) do if rm.random[c.key] then on[#on + 1] = c.label end end
    out[#out + 1] = ("RANDOMIZER (seed %s): %s"):format(tostring(rm.seed), table.concat(on, ", "))
  end
  return out
end

function M.spoilerLines(f)
  local st = f and f.scripts and f.scripts.state or St().current
  local rm = M.rm(st)
  if not rm then return {} end
  local XB = require("src.xd.XdBattle")
  local d = f and XB.data(f)
  local list = {}
  for i, m in ipairs(st.party or {}) do if m.origSpecies and d then list[#list + 1] = ("starter %d: %s -> %s"):format(i, M.name(d, m.origSpecies), M.name(d, m.species)) end end
  if d and d.xd and d.xd.battles and rm.random and (rm.random.shadow or rm.random.trainers) then
    local ids = {}
    for id in pairs(d.xd.battles) do if type(id) == "number" then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
      for _, s in ipairs(d.xd.battles[id].sides or {}) do
        if s.deck and s.deck > 0 then
          local ok, t = pcall(XB.trainer, d, s.deck, s.trainer)
          if ok and t then
            local parts = {}
            for _, m in ipairs(t.party or {}) do if m.origSp then parts[#parts + 1] = ("%s->%s Lv%s%s"):format(M.name(d, m.origSp), M.name(d, m.species), tostring(m.level), m.shadowId and " (Shadow)" or "") end end
            if #parts > 0 then list[#list + 1] = ("battle %d %s: %s"):format(id, tostring(t.name), table.concat(parts, ", ")) end
          end
          break
        end
      end
    end
  end
  local out = Rnd.spoiler(rm, list)
  out[1] = "XD RANDOMIZER SPOILER LOG"
  return out
end
function M.writeSpoiler(f)
  local rm = M.rm(f and f.scripts and f.scripts.state)
  if not (rm and love and love.filesystem) then return nil end
  local path = ("xd_save/xd_spoiler_%s.txt"):format(tostring(rm.seed))
  local ok = pcall(love.filesystem.write, path, table.concat(M.spoilerLines(f), "\n") .. "\n")
  return ok and path or nil
end

-- xdrun2: a record line split at spaces to fit the page's band (r2a: the RANDOMIZER line ran past the window's edge)
M.LINE_MAX = 54
function M.wrapText(s, n)
  s = tostring(s or "")
  if #s <= n then return { s } end
  local out, cur = {}, ""
  for w in s:gmatch("%S+") do
    if cur ~= "" and #cur + 1 + #w > n then out[#out + 1] = cur; cur = "  " .. w
    else cur = cur == "" and w or (cur .. " " .. w) end
  end
  if cur ~= "" then out[#out + 1] = cur end
  return out
end

-- the page's rows (Xd22Options.pageRows "xdrun")
function M.recordRows(field)
  local st = (field and field.scripts and field.scripts.state) or St().current
  local rm = M.rm(st)
  local rows = {}
  local area = field and field.rec and Rules.areaOf(field.rec.archive)
  for _, l in ipairs(M.recordLines(st, area)) do
    for _, part in ipairs(M.wrapText(l, M.LINE_MAX)) do rows[#rows + 1] = { kind = "section", label = part } end -- xdrun2: long lines ran off the window (r2a)
  end
  if not rm then return rows end
  M.stats.records = M.stats.records + 1
  local c = { random = rm.random or {}, nuzlocke = rm.nuzlocke, seed = rm.seed } -- onlmods4: SEED CODE row shows the save's seed
  for _, k in ipairs(Rules.OPTS) do c[k] = rm.opts and rm.opts[k] end
  c.dupes = rm.opts and rm.opts.dupes -- xdrun2
  for _, r in ipairs(M.choiceRows(c, true)) do
    local run = r.run
    if run then r.run = function(...) run(...); if not rm.seed then rm.seed = CR().newSeed() end; rm.random = next(c.random) and c.random or nil; if st then st.dirty = true end end end
    rows[#rows + 1] = r
  end
  rows[#rows + 1] = { kind = "run", label = "WRITE SPOILER LOG", note = "The randomized picks, into a text file in the save folder (xd_save).", valueFn = function() return "WRITE" end,
    run = function(p) local path = field and M.writeSpoiler(field); p.note = path and ("Written: " .. path) or "Could not write the spoiler log here." end }
  if rm.nuzlocke and not rm.rulesOff and #(rm.graveyard or {}) > 0 then
    rows[#rows + 1] = { kind = "run", label = "KEEP PLAYING, NO RULES", note = "Every fallen POKeMON comes back; the rules are off for this save.", valueFn = function() return "GO" end,
      run = function(p) if field and st then M.revive(field, st); p.note = "The fallen are back. Rules off." end end }
  end
  return rows
end

function M.installOptions()
  local O = require("src.xd.Xd22Options")
  if O._xdrun then return end
  O._xdrun = true
  table.insert(O.PAGES, { id = "xdrun", title = "RUN RULES" })
  local oRows = O.pageRows
  O.pageRows = function(pageId, ...)
    if pageId == "xdrun" then
      local ok, r = pcall(M.recordRows, M._field)
      return ok and r or { { kind = "section", label = "RUN RULES: " .. tostring(r) } }
    end
    return oRows(pageId, ...)
  end
  local oKey = O.portKey
  O.portKey = function(me, k)
    local rows = me:rows() or {}
    local r = rows[me.sel or 0]
    if r and r.kind == "run" and k ~= "up" and k ~= "down" and k ~= "b" then
      if r.greyFn and r.greyFn() then me:sound("cancel"); return true end
      local dir = k == "left" and -1 or ((k == "right" or k == "a") and 1 or nil)
      if dir and r.run then me:sound("cursor"); r.run(me, dir) end
      return true
    end
    return oKey(me, k)
  end
end

-- ---- install (XdFieldScripts' "-- xdrun1" line) -----------------------------------------------------------------
function M.install(XS)
  if M.OFF or not XS or XS._xdrun then return end
  XS._xdrun = true
  M.installed = true
  pcall(M.wrapShop)
  pcall(M.ensureWraps)
  pcall(M.installOptions)
  pcall(function() require("src.xd.XdShiny").install() end) -- xdrun4: the shiny look (XD's own model table / recolour; nothing without xd_shiny1.lua)
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    local r = oLoad(s, rec, ...)
    M.stats.installs = M.stats.installs + 1
    M.cache = s.f and s.f.cache or M.cache
    M._field = s.f
    pcall(M.ensureWraps) -- other rounds' wraps (installed after) stay inside: ours re-checked once per function
    if s.shop and s.state then
      CR().cur = { f = s.f, shop = s.shop } -- ColoRun.linkSummary (online gate), its area / cap wraps
      if M.rm(s.state) then pcall(M.ids, s.state) end
    end
    pcall(M.hookField, s.f)
    return r
  end
end

return M
