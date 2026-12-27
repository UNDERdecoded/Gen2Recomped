-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- RUN MODES FOR POKEMON COLOSSEUM: the seams. Colosseum does not run on the
-- Gen 1-5 engine (no OverworldController / BattleState / SaveData), so the
-- Nuzlocke rules (ColoNuzRules) and the randomizer (ColoRandom) are wired in
-- here, from three "-- nuz" lines:
--   * field/FieldScripts.lua: M.install(scripts, t) with the room's natives
--     (after the story rounds' installs): the new game's choice, the gift
--     (217) and item (119) natives, the module wraps below, the field's frame;
--   * field/FieldShop.lua save / load: the record rides in the field state
--     (colosseum_field_state.lua `runModes`; a COLOSSEUM+ slot's own copy of
--     that file through PlusSave's path map) - absent = every mode off;
--   * front/FrontEnd.lua: M.installFront(FE): NEW GAME's YES opens the RUN
--     MODES panel before the opening movie.
-- Everything else is a wrap of a module function, re-checked at every battle
-- (other rounds wrap the same functions; ours stays outermost):
--   battle/Battle19 doBall (a used area refuses the snag), snagged (the area
--   is used), applyExp (level cap), doItem (no items); battle/BattleApp new
--   (the area's status line, the cap), writeBack (0 HP = dead), line (plain
--   text lines); ColosseumTables.battle (randomized trainer POKeMON);
--   field/Box25 give (treasure boxes); field/FieldShop martList (marts);
--   field/FieldPdaScreen rows (the P*DA's RUN RULES entry); online/ColoLink
--   eligible / send / handle (dead POKeMON stay home, the randomizer gate).
--
-- For the ONLINE agent's co-op: M.isDead(mon), M.usable(mon),
-- M.usableParty(list), M.linkSummary(), M.linkAllowed(a, b). A dead POKeMON
-- carries mon.nuzDead = true (the same flag src/runmodes/RunModes.isDead reads).

local Rules = require("src.colosseum.runmodes.ColoNuzRules")
local Rnd = require("src.colosseum.runmodes.ColoRandom")

local M = {}
M.pending = nil       -- the NEW GAME choice waiting for the field (front end)
M.cur = nil           -- { f, shop } of the live field
M.ROW_M, M.DESC_M = 990201, 990202 -- the P*DA entry's label / description ids (not disc ids)
M.stats = { installs = 0, refused = 0, snags = 0, dead = 0, buried = 0, gifts = 0, randomBattles = 0, items = 0, marts = 0, capped = 0, noItems = 0, linkGated = 0 }
M.log = {}

local mine = setmetatable({}, { __mode = "k" }) -- our wrapper functions

local function note(s) M.log[#M.log + 1] = s; if #M.log > 200 then table.remove(M.log, 1) end; pcall(print, "colonuz " .. s) end
M.note = note

-- ---- the record ---------------------------------------------------------------------------------
local function shopOf(f) return f and f.scripts and f.scripts.shop end
function M.rm(shop)
  shop = shop or (M.cur and M.cur.shop)
  local st = shop and shop.st
  local rm = st and st.runModes
  return type(rm) == "table" and rm or nil
end
function M.live(shop) return Rules.live(M.rm(shop)) end
function M.random(shop) local rm = M.rm(shop); return rm and not rm.rulesOffRandom and rm.random or nil end

local function seedOf(rm) return rm and rm.seed or 0 end

function M.newSeed()
  local t = os.time() or 0
  local c = math.floor((os.clock() or 0) * 1000000)
  return (t * 2654435761 + c * 40503 + math.random(0, 0x7fffffff)) % 0x7fffffff
end

-- the setup's choice -> a record (nil: every mode off)
function M.recordOf(choice, seed)
  if type(choice) ~= "table" then return nil end
  local anyR = Rnd.any(choice.random)
  if not choice.nuzlocke and not anyR then return nil end
  local rm = Rules.new(choice, seed or M.newSeed())
  rm.nuzlocke = choice.nuzlocke == true or nil
  if anyR then
    rm.random = {}
    for k, v in pairs(choice.random) do if v and Rnd.KEYS[k] then rm.random[k] = true end end
  end
  rm.startedAt = os.time and os.time() or nil
  return rm
end

-- ---- data from the cache ---------------------------------------------------------------------
local function loadDoc(f, path)
  if not (f and f.cache) then return nil end
  local ok, v = pcall(f.cache.loadLua, f.cache, path)
  return ok and type(v) == "table" and v or nil
end

function M.pool(f)
  if f._nuzPool then return f._nuzPool end
  local party = loadDoc(f, require("src.colosseum.ColosseumParty").PATH)
  local pkx = loadDoc(f, require("src.colosseum.PkxImport").PATH)
  local species = party and party.species or {}
  local function hasModel(sp)
    if not pkx then return true end
    if sp == 201 then return pkx.unown ~= nil and #pkx.unown > 0 end
    return pkx.species and pkx.species[sp] ~= nil
  end
  f._nuzPool = { list = Rnd.pool(species, hasModel), species = species }
  return f._nuzPool
end

local function learnMoves(f, sp, lv)
  local okG, G26 = pcall(require, "src.colosseum.field.Gift26")
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okG and okB) then return nil end
  local d = B19.data(f)
  local mv = G26.defaultMoves(d, sp, lv)
  return mv and #mv > 0 and mv or nil
end

local function itemsDoc(f)
  local shop = shopOf(f)
  local d = shop and shop.items and shop:items()
  return d and d.items or nil
end

-- a POKeMON's name (the species table's name id in the common text)
function M.speciesName(f, sp)
  local okP, FP = pcall(require, "src.colosseum.field.FieldParty")
  local m = okP and FP.member(f, sp, 5, { 1 })
  return m and m.name or ("#" .. tostring(sp))
end

-- a member rebuilt as another species (level kept; default moves; the gift / shadow marks kept)
function M.reSpecies(f, m, sp)
  local FP = require("src.colosseum.field.FieldParty")
  local n = FP.member(f, sp, m.level or 5, nil)
  if not n then return m end
  for _, k in ipairs({ "gift", "shadow", "ball", "exp", "friendship", "pid", "gender" }) do n[k] = m[k] end
  n.origSpecies = m.species
  return n
end

-- ---- the new game --------------------------------------------------------------------------------
function M.skipAsk()
  local env = os.getenv and os.getenv("POKEPORT_RUNMODES")
  if env == "skip" or env == "off" then return true end
  if env == "show" then return false end
  if os.getenv and (os.getenv("POKEPORT_DRIVER") or os.getenv("POKEPORT_AUTOPILOT") or os.getenv("FIELDSTEPS")) then return true end
  return false
end

-- write a choice into a fresh field state
function M.applyChoice(f, shop, choice)
  local rm = M.recordOf(choice, choice and choice.seed)
  shop.st.runModes = rm
  if not rm then note("new game: every mode off"); return nil end
  M.cur = { f = f, shop = shop }
  if rm.random and rm.random.gifts then
    for i, m in ipairs(shop.st.party or {}) do
      if m.species then
        local p = M.pool(f)
        local nsp = Rnd.species(rm.random, rm.seed, "starter", i, m.species, p.list, p.species)
        if nsp ~= m.species then
          local n = M.reSpecies(f, m, nsp)
          if rm.random.moves then n.moves = Rnd.moves(rm.seed, "starter:" .. i, M.moveTable(f)) or n.moves end
          shop.st.party[i] = n
          note(("starter %d: %s -> %s"):format(i, tostring(m.species), tostring(nsp)))
        end
      end
    end
  end
  pcall(shop.save, shop)
  note(("new game: nuzlocke=%s random=%s seed=%s"):format(tostring(rm.nuzlocke), tostring(rm.random and next(rm.random) ~= nil), tostring(rm.seed)))
  return rm
end

function M.moveTable(f)
  local d = loadDoc(f, "data/generated/colosseum_battle.lua")
  return d and d.moves or nil
end

-- ---- the area ------------------------------------------------------------------------------------
function M.areaOf(f) return Rules.areaOf(f and f.rec and f.rec.archive) end
function M.areaLabel(a) return "AREA " .. tostring(a) end

-- ---- install ---------------------------------------------------------------------------------------
M.OFF = os.getenv and os.getenv("COLONUZ_OFF") ~= nil -- baseline runs: every seam inert

function M.install(scripts, t)
  if M.OFF then return end
  local f, shop = scripts and scripts.f, scripts and scripts.shop
  if not (f and shop and shop.st) then return end
  M.stats.installs = M.stats.installs + 1
  M.cur = { f = f, shop = shop }
  -- the new game's choice
  if not shop.loaded and shop.st.runModes == nil and not f._nuzAsked then
    f._nuzAsked = true
    if M.pending then
      local c = M.pending
      M.pending = nil
      M.applyChoice(f, shop, c)
    elseif not M.skipAsk() then
      local Setup = require("src.colosseum.runmodes.ColoRunSetup")
      f._nuzPanel = Setup.panel(function(choice) M.applyChoice(f, shop, choice) end)
      f._nuzPanel.newGame = true
    end
  end
  M.pending = nil
  M.wrapNatives(scripts, t)
  M.ensureWraps()
  M.hookField(f)
end

M._tables = setmetatable({}, { __mode = "k" })
function M.wrapNatives(scripts, t)
  if not t or M._tables[t] then return end
  M._tables[t] = true
  local o217, o119 = t[217], t[119]
  if o217 then
    t[217] = function(vm, th, a, recv)
      local r = o217(vm, th, a, recv)
      pcall(M.onGift, scripts, r)
      return r
    end
  end
  if o119 then
    t[119] = function(vm, th, a, recv)
      local rnd = M.random(scripts.shop)
      if rnd and rnd.items and type(a) == "table" and type(a[2]) == "number" then
        local f = scripts.f
        local id = a[2]
        local nid = Rnd.item(seedOf(M.rm(scripts.shop)), "give", (f.rec and f.rec.archive or "?") .. ":" .. id, id, itemsDoc(f))
        if nid ~= id then
          local b = {}
          for k, v in pairs(a) do b[k] = v end
          b[2] = nid
          a = b
          M.stats.items = M.stats.items + 1
          note(("item gift %d -> %d"):format(id, nid))
        end
      end
      return o119(vm, th, a, recv)
    end
  end
end

-- a script gift arrived (native 217 returned its party slot, 0-based)
function M.onGift(scripts, r)
  local shop, f = scripts.shop, scripts.f
  local rm = M.rm(shop)
  if not rm or type(r) ~= "number" or r < 0 then return end
  local party = shop.st.party
  local m = party[r + 1]
  if not (m and m.species) then return end
  M.stats.gifts = M.stats.gifts + 1
  if rm.random and rm.random.gifts then
    local p = M.pool(f)
    local nsp = Rnd.species(rm.random, rm.seed, "gift", m.gift or r, m.species, p.list, p.species)
    if nsp ~= m.species then
      local n = M.reSpecies(f, m, nsp)
      if rm.random.moves then n.moves = Rnd.moves(rm.seed, "gift:" .. tostring(m.gift), M.moveTable(f)) or n.moves end
      party[r + 1] = n
      note(("gift %s: %s -> %s"):format(tostring(m.gift), tostring(m.species), tostring(nsp)))
      m = n
    end
  end
  if Rules.live(rm) then
    local area = M.areaOf(f)
    local v = Rules.gift(rm, area, m, false)
    if v == "released" then
      table.remove(party, r + 1)
      M.say(f, ("NUZLOCKE: %s was already used.\n%s is set aside (kept in the record, not usable)."):format(M.areaLabel(area), tostring(m.name)))
    elseif v == "kept" then
      M.say(f, ("NUZLOCKE: %s is used by the gift %s."):format(M.areaLabel(area), tostring(m.name)))
    end
  end
  pcall(shop.save, shop)
end

-- ---- the module wraps --------------------------------------------------------------------------
local function wrap(tbl, key, make)
  if type(tbl) ~= "table" then return end
  local cur = rawget(tbl, key) or tbl[key]
  if type(cur) ~= "function" or mine[cur] then return end
  local w = make(cur)
  mine[w] = true
  tbl[key] = w
end
M.wrap = wrap

local function battleShop(self) return self and self.f and shopOf(self.f) end

function M.ensureWraps()
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if okB then
    wrap(B19, "doBall", function(o) return function(self, ch, ev)
      local shop = battleShop(self)
      local rm = M.rm(shop)
      local m = ch and ch.target
      if Rules.live(rm) and m and m.shadowId and (m.hp or 0) > 0 then
        local okS, why = Rules.maySnag(rm, M.areaOf(self.f))
        if not okS then
          M.stats.refused = M.stats.refused + 1
          ev[#ev + 1] = { t = "msg", id = why, nuz = true }
          note("snag refused: " .. why:gsub("\n", " "))
          return
        end
      end
      return o(self, ch, ev)
    end end)
    wrap(B19, "snagged", function(o) return function(self, m, item)
      local r = o(self, m, item)
      local shop = battleShop(self)
      local rm = M.rm(shop)
      if Rules.live(rm) then
        local list = self.snaggedList or {}
        local mem = list[#list]
        local area = M.areaOf(self.f)
        Rules.snagged(rm, area, mem)
        M.stats.snags = M.stats.snags + 1
        note(("snag kept in %s: %s"):format(area, tostring(mem and mem.name)))
        if mem and Rules.opt(rm, "nicknames") then
          self.f._nuzName = self.f._nuzName or {}
          table.insert(self.f._nuzName, mem)
        end
        pcall(shop.save, shop)
      end
      return r
    end end)
    wrap(B19, "applyExp", function(o) return function(self, m, amount)
      local rm = M.rm(battleShop(self))
      if Rules.opt(rm, "levelCap") and self._nuzCap and m then
        local I = require("src.colosseum.SummaryImport")
        local a2 = Rules.capExp(rm, m.level or 1, m.exp or I.expFor(m.growth or 0, m.level or 1), amount, self._nuzCap,
          function(lv) return I.expFor(m.growth or 0, lv) end)
        if a2 < amount then M.stats.capped = M.stats.capped + 1 end
        amount = a2
      end
      return o(self, m, amount)
    end end)
    wrap(B19, "doItem", function(o) return function(self, ch, ev)
      local rm = M.rm(battleShop(self))
      if Rules.opt(rm, "noItems") then
        M.stats.noItems = M.stats.noItems + 1
        ev[#ev + 1] = { t = "msg", id = "NUZLOCKE: no items in battle.", nuz = true }
        return
      end
      return o(self, ch, ev)
    end end)
  end
  if okA then
    wrap(BA, "line", function(o) return function(self, id, vars)
      -- road2: a string id that is a KEY of the battle's text (PlusBattle's "plus_wild" / "plus_fled" / "plus_norun" lines in
      -- ctx.fight) is a line to format, not literal text - this wrapper showed the raw key "plus_wild" in every + wild battle
      if type(id) == "string" and not (self.ctx and self.ctx.fight and type(self.ctx.fight[id]) == "string") then
        self.log = self.log or {}
        self.log[#self.log + 1] = id:gsub("\n", " ")
        return id
      end
      return o(self, id, vars)
    end end)
    wrap(BA, "writeBack", function(o) return function(self, ...)
      local r = o(self, ...)
      local shop = battleShop(self)
      local rm = M.rm(shop)
      if Rules.live(rm) and not self.linkMode then
        local n = Rules.markFainted(rm, shop.st.party)
        if n > 0 then M.stats.dead = M.stats.dead + n; note(("%d fainted -> dead"):format(n)); pcall(shop.save, shop) end
      end
      return r
    end end)
    wrap(BA, "new", function(o) return function(f, battleId, opts)
      M.ensureWraps()
      local self, err = o(f, battleId, opts)
      if self then pcall(M.onBattle, self) end
      return self, err
    end end)
  end
  local okT, CT = pcall(require, "src.colosseum.ColosseumTables")
  if okT then
    wrap(CT, "battle", function(o) return function(doc, id)
      local out = o(doc, id)
      local cur = M.cur
      local rm = cur and M.rm(cur.shop)
      if not (out and rm and rm.random and (rm.random.shadow or rm.random.trainers or rm.random.moves)) then return out end
      local f = cur.f
      local d19 = nil
      pcall(function() d19 = require("src.colosseum.battle.Battle19").data(f) end)
      local p = M.pool(f)
      local res = Rnd.battle(out, { random = rm.random, seed = rm.seed, pool = p.list, species = p.species,
        firstOf = function(tid) local tr = doc.trainers and doc.trainers[tid]; return tr and tr.first end,
        shadowOf = function(idx) return type(idx) == "number" and d19 and d19.monShadow and d19.monShadow[idx] or nil end,
        defaultMoves = function(sp, lv) return learnMoves(f, sp, lv) end,
        moves = M.moveTable(f) })
      M.stats.randomBattles = M.stats.randomBattles + 1
      return res
    end end)
  end
  local okX, Box = pcall(require, "src.colosseum.field.Box25")
  if okX then
    wrap(Box, "give", function(o) return function(f, row, done)
      local rm = M.rm(shopOf(f))
      if rm and rm.random and rm.random.items and row and (row.give == 1 or row.give == 3 or row.give == 4) and row.item then
        local key = tostring(row.taken or "") .. ":" .. tostring(f.rec and f.rec.archive)
        local nid = Rnd.item(seedOf(rm), "box", key, row.item, itemsDoc(f))
        if nid ~= row.item and row.give ~= 3 then
          local c = {}
          for k, v in pairs(row) do c[k] = v end
          c.item, c.origItem = nid, row.item
          note(("treasure box %s: item %d -> %d"):format(key, row.item, nid))
          M.stats.items = M.stats.items + 1
          row = c
        end
      end
      return o(f, row, done)
    end end)
  end
  local okS, Shop = pcall(require, "src.colosseum.field.FieldShop")
  if okS then
    wrap(Shop, "martList", function(o) return function(self, k)
      local list = o(self, k)
      local rm = M.rm(self)
      if list and rm and rm.random and rm.random.marts then
        M.stats.marts = M.stats.marts + 1
        local d = self:items()
        return Rnd.mart(seedOf(rm), k, list, d and d.items)
      end
      return list
    end end)
  end
  local okP, PdaS = pcall(require, "src.colosseum.field.FieldPdaScreen")
  if okP then
    PdaS.DESC = PdaS.DESC or {}
    PdaS.DESC[M.ROW_M] = M.DESC_M
    wrap(PdaS, "rows", function(o) return function(W, flags, ...)
      local out = o(W, flags, ...)
      if M.rm() then pcall(M.addPdaRow, out, PdaS) end
      return out
    end end)
  end
  local okL, L = pcall(require, "src.colosseum.online.ColoLink")
  if okL then M.wrapLink(L) end
end

-- a battle opens: the level cap, the area's status line
function M.onBattle(self)
  local rm = M.rm(battleShop(self))
  if not rm then return end
  local cap = 0
  for _, m in ipairs(self.b and self.b.sides[2] and self.b.sides[2].party or {}) do cap = math.max(cap, m.level or 0) end
  self._nuzCap = cap > 0 and cap or nil
  if not Rules.live(rm) then return end
  local hasShadow = false
  for _, m in ipairs(self.b.sides[2].party or {}) do if m.shadowId then hasShadow = true end end
  local area = M.areaOf(self.f)
  local text
  local rec = rm.areas and rm.areas[area]
  if hasShadow then
    if rec and rec.state == "used" then
      text = ("NUZLOCKE: %s is used (%s kept).\nSnags here are refused."):format(M.areaLabel(area), tostring(rec.name or "?"))
    else
      text = ("NUZLOCKE: %s is open.\nYou may keep one POKeMON here."):format(M.areaLabel(area))
    end
  end
  if Rules.opt(rm, "levelCap") and self._nuzCap then
    text = (text and (text .. "\n") or "") .. ("LEVEL CAP: %d"):format(self._nuzCap)
  end
  if text then
    for i, e in ipairs(self.queue or {}) do
      if e.t == "command" then table.insert(self.queue, i, { t = "msg", id = text, nuz = true }); break end
    end
    self.nuzLine = text
  end
end

-- ---- the P*DA's RUN RULES entry -------------------------------------------------------------------
function M.addPdaRow(out, PdaS)
  if type(out) ~= "table" or #out == 0 then return end
  for _, r in ipairs(out) do if r.m == M.ROW_M then return end end
  local cancelIx = #out
  for i, r in ipairs(out) do if r.m == PdaS.CANCEL then cancelIx = i end end
  local gap = 56
  if #out >= 2 then gap = math.max(20, (out[#out].base or 0) - (out[#out - 1].base or 0)) end
  local cancel = out[cancelIx]
  table.insert(out, cancelIx, { el = cancel.el, m = M.ROW_M, nuzRow = true })
  for k = cancelIx, #out do
    local r = out[k]
    r.base = (k == cancelIx) and cancel.base or (out[k - 1].base + gap)
    r.y = r.base - (PdaS.LIFT or 6)
    r.slot = k
  end
end

function M.recordLines(f)
  local rm = M.rm(shopOf(f))
  if not rm then return {} end
  local out = {}
  if rm.nuzlocke then
    for _, l in ipairs(Rules.lines(rm, M.areaLabel)) do out[#out + 1] = l end
    local here = M.areaOf(f)
    table.insert(out, 1, ("You are in %s: %s."):format(M.areaLabel(here), Rules.areaState(rm, here) == "used" and "USED" or "OPEN"))
  end
  if rm.random and next(rm.random) then
    local on = {}
    for _, c in ipairs(Rnd.CATALOG) do if rm.random[c.key] then on[#on + 1] = c.label end end
    out[#out + 1] = ("RANDOMIZER (seed %s): %s"):format(tostring(rm.seed), table.concat(on, ", "))
  end
  return out
end

function M.openRecord(f)
  local rm = M.rm(shopOf(f))
  if not rm then return nil end
  local Setup = require("src.colosseum.runmodes.ColoRunSetup")
  local shop = shopOf(f)
  local p = Setup.view(rm, {
    lines = function() return M.recordLines(f) end,
    spoiler = function(panel) local path = M.writeSpoiler(f); M.say(f, path and ("Spoiler log written:\n" .. path) or "Could not write the spoiler log.") end,
    revive = (rm.nuzlocke and not rm.rulesOff and #(rm.graveyard or {}) > 0) and function(panel) panel:close(); M.revive(f) end or nil,
    push = function(panel) panel.closed = false; f._nuzPanel = panel end,
    onClose = function()
      if rm.random and next(rm.random) == nil then rm.random = nil end
      if not rm.seed then rm.seed = M.newSeed() end
      pcall(shop.save, shop)
    end,
  })
  -- a randomizer switched on later still needs a seed
  if not rm.seed then rm.seed = M.newSeed() end
  f._nuzPanel = p
  return p
end

-- ---- the field: sweep, notices, panels, names ----------------------------------------------------
function M.say(f, text)
  f._nuzNotes = f._nuzNotes or {}
  f._nuzNotes[#f._nuzNotes + 1] = text
  note("say: " .. text:gsub("\n", " "))
end

local function pcAlive(st)
  local n = 0
  for _, box in pairs(st.pc33 or {}) do
    if type(box) == "table" then for _, m in pairs(box) do if type(m) == "table" and m.species and not m.nuzDead then n = n + 1 end end end
  end
  return n
end

function M.revive(f)
  local shop = shopOf(f)
  local rm = M.rm(shop)
  if not rm then return 0 end
  local Pc = nil
  pcall(function() Pc = require("src.colosseum.field.Pc33") end)
  local n = Rules.revive(rm, shop.st.party, function(m) m.hp = m.max; m.status = nil end, function(m)
    if Pc then local b, i = Pc.firstFree(shop.st); if b then Pc.boxes(shop.st)[b][i] = m end end
  end)
  rm.runOverOpen = nil
  pcall(shop.save, shop)
  M.say(f, ("The run's %d POKeMON are back.\nThe rules are off for this save."):format(n))
  return n
end

function M.openRunOver(f)
  local shop = shopOf(f)
  local rm = M.rm(shop)
  local Panel = require("src.colosseum.runmodes.ColoPanel")
  rm.runOver, rm.runOverAt, rm.runOverOpen = true, os.time and os.time() or nil, true
  pcall(shop.save, shop)
  f._nuzPanel = Panel.new({
    title = "RUN OVER", modal = true,
    lines = function()
      local s = Rules.summary(rm)
      return { "No POKeMON is left to fight.", ("Areas used %d, fallen %d."):format(s.used, s.dead),
        "The save is kept. Nothing was deleted." }
    end,
    rows = {
      { label = "KEEP PLAYING (RULES OFF)", help = "Every fallen POKeMON comes back, healed.", run = function(p) p:close(); M.revive(f) end },
      { label = "END RUN", help = "Save and go back to the launcher.", run = function(p)
          p:close()
          rm.runOverOpen = nil
          rm.ended = true
          pcall(shop.save, shop)
          if f.back then pcall(f.back, f) end
        end },
    },
  })
  note("RUN OVER shown")
end

function M.frame(f)
  local shop = shopOf(f)
  local rm = M.rm(shop)
  if not rm or f.battle or f._nuzPanel or f.name31 then return end
  if f.bag and f.bag.ui then return end -- a menu is open: the sweep / notices wait for the field
  if Rules.live(rm) then
    local res = Rules.sweep(rm, shop.st.party, os.time and os.time() or 0)
    if #res.buried > 0 then
      M.stats.buried = M.stats.buried + #res.buried
      local names = {}
      for _, e in ipairs(res.buried) do names[#names + 1] = tostring(e.mon.name or e.mon.species) end
      M.say(f, table.concat(names, ", ") .. (#names > 1 and " are" or " is") .. " gone for good.\n(NUZLOCKE: moved to the graveyard)")
      pcall(shop.save, shop)
    end
    if (rm.runOverOpen or Rules.runOver(rm, shop.st.party, pcAlive(shop.st))) and not rm.ended then
      f._nuzNotes = nil
      return M.openRunOver(f)
    end
  end
  -- a snag to name (NICKNAMES)
  local q = f._nuzName
  if q and #q > 0 and not (f.events and (f.events.box or f.events.choiceBox)) then
    local mem = table.remove(q, 1)
    local okN, Name = pcall(require, "src.colosseum.field.Name31")
    if okN then pcall(Name.open, f, mem, function() pcall(shop.save, shop) end); return end
  end
  local n = f._nuzNotes
  if n and #n > 0 and not (f.events and (f.events.box or f.events.choiceBox)) then
    local Panel = require("src.colosseum.runmodes.ColoPanel")
    local text = table.remove(n, 1)
    local lines = {}
    for l in (text .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = l end
    f._nuzPanel = Panel.new({ title = rm.nuzlocke and "NUZLOCKE" or "RUN", lines = lines,
      rows = { { label = "OK", run = function(p) p:close() end } } })
  end
end

function M.hookField(f)
  if f._nuzHooked then return end
  f._nuzHooked = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local function orig(name) return rawget(f, name) or F[name] end
  local up, dr, kp, gp, tp = orig("update"), orig("draw"), orig("keypressed"), orig("gamepadpressed"), orig("touchpressed")
  local function ui() local okU, G = pcall(require, "src.colosseum.field.GameUi"); return okU and G.get(f) or nil end
  f.update = function(self, dt, ...)
    local p = self._nuzPanel
    if p and not self.battle then
      if p.closed then self._nuzPanel = nil else return end
    end
    local r = up(self, dt, ...)
    pcall(M.frame, self)
    return r
  end
  f.draw = function(self, ...)
    local r = dr(self, ...)
    local p = self._nuzPanel
    if p and not p.closed and not self.battle then
      local L = self:layout()
      pcall(p.draw, p, L, ui())
    end
    return r
  end
  f.keypressed = function(self, key, ...)
    local p = self._nuzPanel
    if p and not p.closed and not self.battle then p:key(key); return end
    if M.pdaKey(self, key) then return end
    return kp(self, key, ...)
  end
  f.gamepadpressed = function(self, j, b, ...)
    local p = self._nuzPanel
    if p and not p.closed and not self.battle then p:pad(b); return end
    if b == "a" and M.pdaKey(self, "return") then return end
    if gp then return gp(self, j, b, ...) end
  end
  f.touchpressed = function(self, id, x, y, ...)
    local p = self._nuzPanel
    if p and not p.closed and not self.battle then p:touch(self:layout(), ui(), x, y); return end
    if tp then return tp(self, id, x, y, ...) end
  end
  -- the P*DA entry's label
  local okW, GW = pcall(require, "src.colosseum.field.GameWindows")
  local W = okW and GW.get(f) or nil
  if W and not rawget(W, "_nuzLabel") then
    rawset(W, "_nuzLabel", true)
    local ol = W.label
    W.label = function(w, id, ...)
      if id == M.ROW_M then return "RUN RULES" end
      if id == M.DESC_M then return "This save's NUZLOCKE / RANDOMIZER rules and record." end
      return ol(w, id, ...)
    end
  end
end

-- A on the P*DA's RUN RULES entry
function M.pdaKey(f, key)
  if not (key == "return" or key == "space" or key == "z" or key == "kpenter") then return false end
  local u = f.bag and f.bag.ui
  local ps = u and u.kind == "pda" and u.pda
  if not (ps and ps.phase == "page" and not u.page) then return false end
  local sel = u.sel or ps.sel
  local r = ps.rows and ps.rows[sel or 0]
  if r and r.m == M.ROW_M then
    ps.sel = sel
    M.openRecord(f)
    return true
  end
  return false
end

-- ---- the spoiler log -----------------------------------------------------------------------------
function M.spoilerLines(f)
  local rm = M.rm(shopOf(f))
  if not rm then return {} end
  local list = {}
  local cur = M.cur
  local okT, CT = pcall(require, "src.colosseum.ColosseumTables")
  local doc = nil
  pcall(function() doc = require("src.colosseum.field.FieldMenuFlow").tables(f) end)
  if okT and doc and doc.battles and rm.random and (rm.random.shadow or rm.random.trainers) then
    local saved = M.cur
    M.cur = { f = f, shop = shopOf(f) }
    local ids = {}
    for id in pairs(doc.battles) do if type(id) == "number" then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
      local okB, opp = pcall(CT.battle, doc, id)
      if okB and opp then
        local parts = {}
        for _, o in ipairs(opp) do
          for _, m in ipairs(o.mons or {}) do
            if m.origSp then parts[#parts + 1] = ("%s->%s Lv%s"):format(M.speciesName(f, m.origSp), M.speciesName(f, m.sp), tostring(m.lv)) end
          end
        end
        if #parts > 0 then list[#list + 1] = ("battle %d: %s"):format(id, table.concat(parts, ", ")) end
      end
    end
    M.cur = saved or cur
  end
  return Rnd.spoiler(rm, list)
end

function M.writeSpoiler(f)
  local rm = M.rm(shopOf(f))
  if not (rm and love and love.filesystem) then return nil end
  local path = ("colosseum_spoiler_%s.txt"):format(tostring(rm.seed))
  local ok = pcall(love.filesystem.write, path, table.concat(M.spoilerLines(f), "\n") .. "\n")
  return ok and path or nil
end

-- ---- online: dead POKeMON stay home; randomized runs link only with the same randomizer ---------------
function M.isDead(mon) return Rules.isDead(mon) end
function M.usable(mon) return type(mon) == "table" and mon.species ~= nil and not Rules.isDead(mon) end
function M.usableParty(list)
  local out = {}
  for _, m in ipairs(list or {}) do if M.usable(m) then out[#out + 1] = m end end
  return out
end

-- what a hello carries (nil = a plain run)
function M.linkSummary(shop)
  local rm = M.rm(shop)
  if not rm then return nil end
  local s = {}
  if Rules.live(rm) then s.nuz = true end
  if rm.random and Rnd.any(rm.random) then
    local keys = {}
    for k, v in pairs(rm.random) do if v then keys[#keys + 1] = k end end
    table.sort(keys)
    s.rnd = tostring(require("src.runmodes.RunModes").hash(rm.seed, table.concat(keys, ",")))
    s.rs = require("src.runmodes.SeedCode").orreLinkSig(rm) -- onlmods4
  end
  if next(s) then s.rsv = 1 end -- onlmods4: this build gates link trades / battles on the DATA signature only (M.dataLinkAllowed)
  return next(s) and s or nil
end

-- onlmods4: may two runs link-trade / link-battle? The cartridge games' rule (SeedCode.linkOk): only a
-- randomizer DATA difference splits them (SeedCode.ORRE_DATA_KEYS; none today), picks never do. An older
-- build's summary (no rsv) keeps the old rule (it refuses us on its side anyway). Co-op (ColoCoop11) still
-- uses M.linkAllowed: there the partner fights beside the host's run.
function M.dataLinkAllowed(a, b)
  local newA = a == nil or (type(a) == "table" and a.rsv ~= nil)
  local newB = b == nil or (type(b) == "table" and b.rsv ~= nil)
  if not (newA and newB) then return M.linkAllowed(a, b) end
  return (type(a) == "table" and a.rs or nil) == (type(b) == "table" and b.rs or nil)
end
M.DATA_GATE_TEXT = "The other player's randomizer changes the game's data (another SEED CODE): you can see each other, but trades and battles need the same code."

-- may two runs link-battle? A randomized run only with the same randomizer (seed + options)
function M.linkAllowed(a, b)
  local ra = type(a) == "table" and a.rnd or nil
  local rb = type(b) == "table" and b.rnd or nil
  if ra == nil and rb == nil then return true end
  return ra == rb
end
M.GATE_TEXT = "Randomized runs link-battle only with the same randomizer (seed and options)."
M.DEAD_TEXT = "That POKeMON has fainted for good. (NUZLOCKE)"

function M.wrapLink(L)
  wrap(L, "eligible", function(o) return function(mode, party, lines)
    local out = o(mode, party, lines)
    for i, m in ipairs(party or {}) do
      if Rules.isDead(m) and out[i] then out[i].ok, out[i].why = false, M.DEAD_TEXT end
    end
    return out
  end end)
  wrap(L, "send", function(o) return function(self, msg)
    if type(msg) == "table" and msg.type == "c_hello" then msg.rm = M.linkSummary() end
    return o(self, msg)
  end end)
  wrap(L, "handle", function(o) return function(self, msg)
    if type(msg) == "table" and msg.type == "c_hello" and (self.mode == "battle" or self.mode == "trade") then -- onlmods4: trades too, data rule
      local okA = M.dataLinkAllowed(M.linkSummary(), msg.rm)
      if not okA then M.stats.linkGated = M.stats.linkGated + 1; return self:cancel(M.DATA_GATE_TEXT) end
    end
    return o(self, msg)
  end end)
end

-- ---- the front end: NEW GAME -> RUN MODES -> the opening ----------------------------------------
function M.installFront(FE)
  if M.OFF or FE._nuz then return end
  FE._nuz = true
  local oGo, oDraw, oAction, oTouch = FE.go, FE.draw, FE.action, FE.touchpressed
  FE.go = function(self, state, arg)
    if state == "movie" and arg and arg.after == "story" and self.newGame and not self._nuzDone and not M.skipAsk() then
      self._nuzDone = true
      local Setup = require("src.colosseum.runmodes.ColoRunSetup")
      local me = self
      M.pending = nil
      self._nuzPanel = Setup.panel(function(choice)
        M.pending = choice
        me._nuzPanel = nil
        oGo(me, state, arg)
      end, function()
        -- B: back to the top menu, no new game
        me._nuzPanel = nil
        me._nuzDone = nil
        me.newGame = nil
      end)
      return
    end
    return oGo(self, state, arg)
  end
  FE.draw = function(self, ...)
    local r = oDraw(self, ...)
    local p = self._nuzPanel
    if p and not self.next then pcall(p.draw, p, FE.layout(), self.ui) end
    return r
  end
  FE.action = function(self, a)
    local p = self._nuzPanel
    if p and not self.next then
      local what = p:action(a)
      if what == "move" then self:sound(FE.SND.CURSOR) elseif what then self:sound(FE.SND.DECIDE) end
      return
    end
    return oAction(self, a)
  end
  FE.touchpressed = function(self, id, x, y)
    local p = self._nuzPanel
    if p and not self.next then p:touch(FE.layout(), self.ui, x, y); return end
    return oTouch(self, id, x, y)
  end
end

return M
