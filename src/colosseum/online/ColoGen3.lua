-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CROSS-PLAY WITH GEN 3: THE CODEC MAPPING (online round 4 prototype, LIVE
-- in round 5 behind the GEN 3 LINKS setting).
--
-- Colosseum is a Gen 3 engine: its species index is the Gen 3 cartridges'
-- INTERNAL index (1-251 = national, 252-276 unused, Hoenn 277-411), its move
-- ids are the Gen 3 move numbers, and the item ids of the balls are the
-- cartridges' (1..12). The disc's species rows carry the national dex number
-- (ColoImport4: `national`), the key the cartridge packets cross by (`dex`).
--
-- Both directions go through the cartridge link protocol unchanged (the
-- Handshake hello, Protocol.TradeSession's party / pick / confirm, see
-- ColoGen3Link): a cartridge game never has to know Colosseum's data.
--
--   toGen3(p, ctx)        a ColoMonCodec packet (colo1) -> a MonCodec gen-3
--                         packet in NUMBERS (dex, move numbers, item / ball
--                         numbers + names, nature number) marked `coloWire`
--   resolve(data, q)      ON THE CARTRIDGE SIDE (MonCodec.unpack's one
--                         "-- online" line): a `coloWire` packet -> the same
--                         packet in that port's own keys (species / move /
--                         item / ball / nature names), full PP per move
--   fromGen3(q, ctx)      a cartridge's standard MonCodec packet -> a
--                         Colosseum party member (stats by the Gen 3 rules
--                         from the disc's base stats, IVs / EVs / nature)
--   registerCompat(CR)    the "colosseum" family + its links with R/S/E and
--                         FR/LG ("family": trade; battles host-authoritative
--                         are NOT offered yet) and Colosseum's per-mon gates
--                         (CompatRules' one "-- online" line)
--   enabled()             the GEN 3 LINKS setting (ColoOptions, default OFF)
--
-- Refused: a SHADOW POKeMON (never leaves Colosseum; a purified one may), an
-- EGG (Colosseum has no eggs), a species with no national number on this
-- disc, a move the other side does not know.
-- Dropped with a note: a held item with no match by NAME on the other side.
-- RECONSTRUCTED: a member the port made itself (the starters, snagged
-- POKeMON) has no personality / IVs / EVs yet: it crosses with IVs 15 / EVs 0
-- (the port's own stat rule, ColosseumParty.stats) and a personality made
-- from the member (stable, neutral nature); the player's secret id is made
-- once and kept in online/colosseum.json (the port keeps none).
-- No game data in this file.

local G = {}

G.ENABLED = false -- the default of the GEN 3 LINKS setting
G.ORIGIN = "colosseum"
G.WIRE = 1        -- `coloWire`: a packet in numbers that resolve() turns into keys
G.POKE_BALL = 4   -- the Gen 3 item number of a POKe BALL (format constant)
G.FAMILIES = { rse = true, frlg = true }
-- Colosseum's stat order (the species rows' base stats: HP, Atk, Def, SpA, SpD, Spe)
-- against MonCodec's STAT6 keys
G.COLO_ORDER = { "hp", "attack", "defense", "spatk", "spdef", "speed" }
-- the Gen 3 nature table's stat order (nature = up * 5 + down): Atk, Def, Spe, SpA, SpD
G.NATURE_STATS = { 2, 3, 6, 4, 5 } -- as indices into COLO_ORDER
G.NEUTRAL = { 0, 6, 12, 18, 24 }
G.STATUS = { slp = "SLP", psn = "PSN", brn = "BRN", frz = "FRZ", par = "PAR", tox = "TOX" }
G.FROM_STATUS = { SLP = "slp", PSN = "psn", BRN = "brn", FRZ = "frz", PAR = "par", TOX = "tox" }

local floor = math.floor

-- ------------------------------------------------------------ the setting
function G.enabled()
  local ok, on = pcall(function()
    local v = require("src.colosseum.online.ColoOptions").online().coloGen3
    if v == nil then return G.ENABLED end
    return v == true
  end)
  if ok then return on end
  return G.ENABLED
end

function G.setEnabled(on)
  pcall(function()
    local O = require("src.colosseum.online.ColoOptions")
    O.online().coloGen3 = on and true or false
    O.save()
  end)
end

-- a cartridge hello Colosseum may trade with (nil, why otherwise)
function G.acceptsHello(h)
  if type(h) ~= "table" or h.type ~= "hello" then return nil, "not a hello" end
  local fam = h.family
  if not fam then
    local ok, CR = pcall(require, "src.online.CompatRules")
    fam = ok and CR.familyOf(h.game) or nil
  end
  if not G.FAMILIES[fam or ""] then return nil, "That code is from another game." end
  if not G.enabled() then return nil, "Turn on GEN 3 LINKS (LINK menu) to trade with that game." end
  return fam
end

-- ------------------------------------------------------------ tables

-- { [species index] = dex }, { [dex] = species index } from ColoImport4's doc
function G.tables(doc)
  local toDex, toSp = {}, {}
  for _, p in ipairs(type(doc) == "table" and doc.national or {}) do
    if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" and p[2] > 0 then
      toDex[p[1]] = p[2]
      if not toSp[p[2]] or p[1] < toSp[p[2]] then toSp[p[2]] = p[1] end
    end
  end
  return toDex, toSp
end

local function clean(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("[%z\1-\31]", "")
  return s ~= "" and s or nil
end
local function norm(s)
  s = clean(s)
  if not s then return nil end
  -- the names compared across games: case, accents and spacing aside
  s = s:upper():gsub("\195\169", "E"):gsub("\195\137", "E"):gsub("[%s%-%.'_]", "")
  return s
end
G.norm = norm

-- the context both directions read, from a Colosseum cache. load(path) ->
-- the cache's Lua table (FieldApp's cache:loadLua, or a harness's dofile).
function G.ctxFromCache(load, ids)
  local function get(p)
    local ok, v = pcall(load, p)
    return ok and type(v) == "table" and v or nil
  end
  local doc = get("data/generated/colosseum_online4.lua")
  local party = get("data/generated/colosseum_party.lua") or {}
  local summary = get("data/generated/colosseum_summary.lua") or {}
  local battle = get("data/generated/colosseum_battle.lua") or {}
  local items = get("data/generated/colosseum_items.lua") or {}
  local common = get("data/generated/colosseum_text/common.lua") or {}
  if not doc or not doc.national then return nil, "the cache has no national numbers (import the disc again)" end
  local ctx = { ids = ids or {} }
  ctx.toDex, ctx.toSp = G.tables(doc)
  ctx.species = party.species or {}
  ctx.summary = summary.species or {}
  ctx.moves = battle.moves or {}
  ctx.common = common
  local itemRows = items.items or {}
  ctx.itemName = function(id)
    local r = itemRows[id]
    return r and clean(common[r.n]) or nil
  end
  local byName = {}
  for id, r in pairs(itemRows) do
    local nm = norm(common[r.n])
    if nm and (not byName[nm] or id < byName[nm]) then byName[nm] = id end
  end
  ctx.itemByName = function(name) local k = norm(name) return k and byName[k] or nil end
  ctx.speciesName = function(sp)
    local r = ctx.species[sp]
    return r and clean(common[r.n]) or nil
  end
  -- round 6: species by the disc's own name (the Hoenn rows: see G.spFor)
  local spByName = {}
  for sp, r in pairs(ctx.species) do
    local nm = type(sp) == "number" and type(r) == "table" and norm(common[r.n])
    if nm and (not spByName[nm] or sp < spByName[nm]) then spByName[nm] = sp end
  end
  ctx.spByName = function(name) local k = norm(name) return k and spByName[k] or nil end
  -- the disc's own nature names (the summary's table, 0..24)
  local natures = {}
  for i = 0, 24 do
    local id = summary.natures and summary.natures[i]
    local nm = id and norm(common[id])
    if nm then natures[nm] = i end
  end
  ctx.natureByName = function(name) local k = norm(name) return k and natures[k] or nil end
  ctx.knownMove = function(id) return type(id) == "number" and ctx.moves[id] ~= nil end
  return ctx
end

-- ------------------------------------------------------------ stats

-- Gen 3 stats from base stats (Colosseum order), IVs / EVs (Colosseum order)
-- and the nature number
function G.stats(b, level, iv, ev, nature)
  iv, ev = iv or {}, ev or {}
  local function i(k) return tonumber(iv[k]) or 15 end
  local function e(k) return tonumber(ev[k]) or 0 end
  local out = { floor((2 * b[1] + i(1) + floor(e(1) / 4)) * level / 100) + level + 10 }
  if b[1] == 1 then out[1] = 1 end -- SHEDINJA's rule
  for k = 2, 6 do out[k] = floor((2 * b[k] + i(k) + floor(e(k) / 4)) * level / 100) + 5 end
  local n = tonumber(nature)
  if n and n >= 0 and n <= 24 then
    local up, down = floor(n / 5) + 1, n % 5 + 1
    if up ~= down then
      local ku, kd = G.NATURE_STATS[up], G.NATURE_STATS[down]
      out[ku] = floor(out[ku] * 110 / 100)
      out[kd] = floor(out[kd] * 90 / 100)
    end
  end
  return out
end

-- a stable personality for a member the port made (RECONSTRUCTED; neutral nature)
function G.madePid(p)
  local s = ("%s|%s|%s|%s|%s"):format(tostring(p.sp), tostring(p.nm), tostring(p.met or p.lv),
                                       tostring(p.ot), table.concat(p.mv or {}, ","))
  local h = 2166136261
  for k = 1, #s do
    h = (h * 16777619 + s:byte(k)) % 4294967296
  end
  local want = G.NEUTRAL[h % 5 + 1]
  h = h - h % 25 + want
  if h >= 4294967296 then h = h - 25 end
  return h
end

local function block(list, default)
  local out = {}
  for i, k in ipairs(G.COLO_ORDER) do out[k] = tonumber(type(list) == "table" and list[i]) or default end
  return out
end
local function unblock(t, default)
  local out = {}
  for i, k in ipairs(G.COLO_ORDER) do out[i] = tonumber(type(t) == "table" and t[k]) or default end
  return out
end

-- ------------------------------------------------------------ Colosseum -> Gen 3

-- p: a ColoMonCodec packet (colo1); ctx: G.ctxFromCache (+ ids = { tid, sid, ot })
function G.toGen3(p, ctx)
  ctx = ctx or {}
  if type(p) ~= "table" or p.wire ~= "colo1" then return nil, "not a Colosseum POKeMON" end
  if p.sh and p.sh ~= 0 then return nil, "A SHADOW POKeMON can't be traded." end
  local dex = ctx.toDex and ctx.toDex[p.sp]
  if not dex then return nil, "no national number for this POKeMON" end
  local MonCodec = require("src.online.MonCodec")
  local made = p.pid == nil
  local pid = p.pid or G.madePid(p)
  local out = { wire = MonCodec.WIRE, gen = 3, coloWire = G.WIRE, dex = dex, level = p.lv, hp = p.hp,
                moves = {}, notes = {} }
  for _, id in ipairs(p.mv or {}) do
    out.moves[#out.moves + 1] = { index = id }
  end
  if #out.moves == 0 then return nil, "no moves" end
  if p.it then
    local nm = ctx.itemName and ctx.itemName(p.it)
    if nm then out.itemIndex, out.itemName = p.it, nm else out.notes[#out.notes + 1] = "item dropped" end
  end
  out.personality = pid
  out.natureIndex = (not made and p.nat) or (pid % 25)
  -- the ability: the second of the species' two when the member has it
  local row = ctx.summary and ctx.summary[p.sp]
  local a = row and row.a
  out.abilitySlot = (p.ab and a and a[2] and a[2] ~= 0 and p.ab == a[2] and a[1] ~= a[2]) and 2 or 1
  out.ivs = block(p.iv, 15)
  out.evs = block(p.ev, 0)
  out.exp = p.exp
  out.friendship = p.fr
  out.status = p.sts and G.STATUS[p.sts] or nil
  out.nickname = p.nick and p.nm or nil
  out.ot = p.ot or ctx.ids.ot
  out.otId = p.tid or ctx.ids.tid
  out.secretId = p.sid or (p.tid == nil and ctx.ids.sid) or nil
  out.metLevel = p.met
  local ball = p.bl or G.POKE_BALL
  out.ballIndex = ball
  out.ballName = ctx.itemName and ctx.itemName(ball) or nil
  out.gen3Origin = G.ORIGIN
  -- round 6: the species row's own index (the GBA games' internal species number: the
  -- disc's "+0xF6" column is NOT the national number past #275) and its name
  out.gen3Index = p.sp
  out.speciesName = ctx.speciesName and ctx.speciesName(p.sp) or nil
  return out
end

-- round 6: Colosseum's species for a cartridge packet. The disc's number column
-- (ColoImport4 "national") is the national number up to #251 and the GBA games'
-- internal order after it (TREECKO .. CHIMECHO = 252 .. 386 in index order), so
-- for #252 on the species is found by its NAME (the cartridge's species key /
-- name against the disc's own names); else the column.
function G.spFor(q, ctx)
  local dex = tonumber(q and q.dex)
  if not dex then return nil end
  if dex >= 252 and ctx.spByName then
    for _, k in ipairs({ "speciesName", "species", "name" }) do
      local nm = q[k]
      local sp = type(nm) == "string" and ctx.spByName(nm)
      if sp and sp > 251 then return sp end
    end
  end
  return ctx.toSp and ctx.toSp[dex]
end

-- ------------------------------------------------------------ the cartridge side

-- index tables of a cartridge port's data (cached per data table)
local idx = setmetatable({}, { __mode = "k" })
local function indexOf(data)
  local t = idx[data]
  if t then return t end
  t = { dex = {}, move = {}, item = {}, itemName = {}, index = {} }
  for id, def in pairs(data.pokemon or {}) do
    if type(def) == "table" then
      local ix = tonumber(def.index)
      if ix and (t.index[ix] == nil or tostring(id) < tostring(t.index[ix])) then t.index[ix] = id end
      local d = tonumber(def.dex)
      if d and d > 0 then
        local cur = t.dex[d]
        local rank = tonumber(def.index) or math.huge
        if not cur or rank < cur[2] or (rank == cur[2] and tostring(id) < tostring(cur[1])) then t.dex[d] = { id, rank } end
      end
    end
  end
  for id, def in pairs(data.moves or {}) do
    if type(def) == "table" then
      local n = tonumber(def.index) or (type(id) == "number" and id or nil)
      if n and not t.move[n] then t.move[n] = id end
    end
  end
  for id, def in pairs(data.items or {}) do
    if type(def) == "table" then
      local n = tonumber(def.index) or (type(id) == "number" and id or nil)
      if n and not t.item[n] then t.item[n] = id end
      local nm = norm(def.name)
      if nm and not t.itemName[nm] then t.itemName[nm] = id end
    end
  end
  idx[data] = t
  return t
end

-- a coloWire packet -> the receiving cartridge port's keys (a copy), or nil, why
function G.resolve(data, q)
  if type(q) ~= "table" or q.coloWire == nil then return q end
  if tonumber(q.coloWire) ~= G.WIRE then return nil, "update the other game to trade" end
  local t = indexOf(data or {})
  local out = {}
  for k, v in pairs(q) do out[k] = v end
  out.coloWire, out.notes, out.natureIndex, out.ballIndex = nil, nil, nil, nil
  local sp = t.dex[tonumber(q.dex) or -1]
  -- round 6: the species row's index first (the GBA internal number), checked by name when both have one
  local byIx = q.gen3Index and t.index[tonumber(q.gen3Index) or -1]
  if byIx ~= nil then
    local def = data.pokemon[byIx]
    local nm = norm(def and def.name)
    if not q.speciesName or not nm or nm == norm(q.speciesName) then sp = { byIx } end
  end
  if not sp then return nil, "unknown POKeMON" end
  out.species = sp[1]
  out.gen3Index, out.speciesName = nil, nil
  do local def = data.pokemon[sp[1]]; if def and tonumber(def.dex) then out.dex = tonumber(def.dex) end end
  -- EXP inside this port's band for the level (a member the port made may carry
  -- none, or one from a rounding of its own): else the level's first point
  local okG, Growth = pcall(require, "src.pokemon.Growth")
  local def = data.pokemon[sp[1]]
  local lv = tonumber(q.level)
  if okG and def and lv and lv >= 1 and lv <= 100 and q.exp ~= nil then
    local lo = Growth.expForLevel(def.growthRate, lv)
    local hi = lv < 100 and Growth.expForLevel(def.growthRate, lv + 1) or math.huge
    if type(q.exp) ~= "number" or q.exp < lo or q.exp >= hi then out.exp = lo end
  end
  out.moves = {}
  for _, mv in ipairs(type(q.moves) == "table" and q.moves or {}) do
    local id = type(mv) == "table" and t.move[tonumber(mv.index) or -1]
    if id == nil then return nil, "unknown move" end
    local mdef = data.moves[id]
    local pp = tonumber(mdef and (mdef.pp or mdef.maxPP)) or 0
    out.moves[#out.moves + 1] = { id = id, pp = math.max(0, math.min(255, floor(pp))), index = mv.index }
  end
  -- the held item: by name (the numbers are Colosseum's), else dropped
  out.item, out.itemIndex = nil, nil
  if q.itemName then
    local id = t.itemName[norm(q.itemName) or ""]
    if id ~= nil then out.item, out.itemIndex = id, tonumber(data.items[id].index) end
  end
  -- the ball: by name, else by number, else a POKe BALL
  local ball = q.ballName and t.itemName[norm(q.ballName) or ""] or t.item[tonumber(q.ballIndex) or -1]
  out.ball = ball or t.item[G.POKE_BALL] or nil
  out.ballName = nil
  -- the nature: the port's own name for the number
  local order = data.constants and data.constants.natureOrder
  local n = tonumber(q.natureIndex)
  if n and type(order) == "table" and order[n + 1] then out.nature = order[n + 1] end
  -- the status a Gen 3 port keeps
  if out.status == "TOX" then out.status = "PSN" end
  return out
end

-- ------------------------------------------------------------ Gen 3 -> Colosseum

-- q: a cartridge's MonCodec packet; ctx: G.ctxFromCache. -> a party member, notes | nil, why
function G.fromGen3(q, ctx)
  ctx = ctx or {}
  if type(q) ~= "table" or tonumber(q.gen) ~= 3 then return nil, "not a Gen 3 POKeMON" end
  if q.isEgg then return nil, "An EGG can't be traded here." end
  local sp = G.spFor(q, ctx) -- round 6: by name past #251 (G.spFor)
  if not sp then return nil, "this POKeMON is not in Colosseum" end
  local row = ctx.species and ctx.species[sp]
  local lv = tonumber(q.level)
  if not lv or lv < 1 or lv > 100 then return nil, "bad level" end
  local notes = {}
  local m = { species = sp, level = floor(lv), traded = true }
  m.name = clean(q.nickname) or (ctx.speciesName and ctx.speciesName(sp)) or ("#" .. sp)
  m.nickname = clean(q.nickname) and true or nil
  m.moves = {}
  for _, mv in ipairs(type(q.moves) == "table" and q.moves or {}) do
    local n = tonumber(type(mv) == "table" and (mv.index or (type(mv.id) == "number" and mv.id)))
    if not n or (ctx.knownMove and not ctx.knownMove(n)) then return nil, "a move Colosseum doesn't know" end
    m.moves[#m.moves + 1] = n
  end
  if #m.moves == 0 then return nil, "no moves" end
  local pid = tonumber(q.personality)
  m.pid = pid
  local nat = ctx.natureByName and type(q.nature) == "string" and ctx.natureByName(q.nature) or nil
  if not nat and type(q.nature) == "number" then nat = q.nature end
  if not nat and pid then nat = pid % 25 end
  m.nature = nat
  m.ivs = unblock(q.ivs, 0)
  m.evs = unblock(q.evs, 0)
  local srow = ctx.summary and ctx.summary[sp]
  local a = srow and srow.a
  local slot = tonumber(q.abilitySlot) or 1
  if a then m.ability = (slot == 2 and a[2] and a[2] ~= 0) and a[2] or a[1] end
  if row and row.b then
    m.stats = G.stats(row.b, m.level, m.ivs, m.evs, nat)
    m.max = m.stats[1]
  end
  local hp = tonumber(q.hp)
  m.hp = m.max and math.max(0, math.min(m.max, floor(hp or m.max))) or hp
  m.exp = tonumber(q.exp)
  m.friendship = tonumber(q.friendship or q.happiness)
  m.status = q.status and G.FROM_STATUS[q.status] or nil
  m.ot = clean(q.ot)
  m.otId = tonumber(q.otId) and (q.otId % 65536) or nil
  m.otSid = tonumber(q.secretId)
  m.metLevel = tonumber(q.metLevel)
  local item = q.itemName and ctx.itemByName and ctx.itemByName(q.itemName)
  if item then m.item = item elseif q.itemName then notes[#notes + 1] = "item dropped" end
  m.ball = (q.ballName and ctx.itemByName and ctx.itemByName(q.ballName)) or G.POKE_BALL
  if q.gen3Origin == G.ORIGIN then m.cameHome = true end
  return m, notes
end

-- ------------------------------------------------------------ CompatRules

-- the family entries (pure data) + Colosseum's per-mon gates; idempotent
function G.registerCompat(CR)
  if type(CR) ~= "table" or type(CR.FAMILY) ~= "table" then return false end
  CR.FAMILY.colosseum = "colosseum"
  CR.GEN.colosseum = 3
  local L = CR.LINKS
  if type(L) ~= "table" then return false end
  L.colosseum = L.colosseum or {}
  L.colosseum.colosseum = "same"
  for fam in pairs(G.FAMILIES) do
    L.colosseum[fam] = "family"
    if type(L[fam]) == "table" then L[fam].colosseum = "family" end
  end
  if not CR._coloGates then
    CR._coloGates = true
    local orig = CR.canSend
    CR.canSend = function(packed, localHello, remoteHello)
      local theirs = type(remoteHello) == "table" and (remoteHello.family or CR.familyOf(remoteHello.game))
      local mine = type(localHello) == "table" and (localHello.family or CR.familyOf(localHello.game))
      if theirs == "colosseum" and mine ~= "colosseum" and type(packed) == "table" then
        -- Colosseum takes no EGG and only the 386 national numbers
        if packed.isEgg then return false, "can't go to COLOSSEUM" end
        local dex = tonumber(packed.dex)
        if not dex or dex < 1 or dex > 386 then return false, "can't go to COLOSSEUM" end
      end
      return orig(packed, localHello, remoteHello)
    end
  end
  return true
end

-- the entry it registers (tests / docs)
function G.compat()
  return { colosseum = { colosseum = "same", rse = "family", frlg = "family" } }
end

-- the resolveSpecies of round 4 (kept for its test): the port's own species
-- for the packet's dex, full PP per move
function G.resolveSpecies(data, q)
  local want = tonumber(q and q.dex)
  if not want then return nil, "no national number" end
  local t = indexOf(data or {})
  local best = t.dex[want]
  if not best then return nil, "unknown POKeMON" end
  q.species = best[1]
  for _, mv in ipairs(q.moves or {}) do
    if mv.id == nil then mv.id = t.move[tonumber(mv.index) or -1] or mv.index end
    if mv.pp == nil then
      local mdef = data.moves and data.moves[mv.id]
      local pp = mdef and tonumber(mdef.pp or mdef.maxPP)
      mv.pp = pp and math.max(0, math.min(255, floor(pp))) or 0
    end
  end
  return q
end

-- ------------------------------------------------------------ ids

-- the player's trainer id (the P*DA card's) and secret id (made once, kept
-- in online/colosseum.json: RECONSTRUCTED, the port keeps none)
function G.myIds(f, name)
  local out = { ot = name }
  pcall(function()
    local card = require("src.colosseum.field.FieldCard").get(f)
    out.tid = card and card.tid
  end)
  pcall(function()
    local O = require("src.colosseum.online.ColoOptions")
    local doc = O.load()
    if type(doc.sid) ~= "number" then
      local rnd = (love and love.math and love.math.random) or math.random
      doc.sid = rnd(0, 65535)
      O.save()
    end
    out.sid = doc.sid
  end)
  return out
end

return G
