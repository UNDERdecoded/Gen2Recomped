-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ITEMS ROUND 1 (2026-12-16): EVERY ITEM'S OUT-OF-BATTLE USE, over field/FieldBag (installed by
-- FieldScripts' "-- items" line; FieldBag, FieldBag15 and FieldPartyActions are not edited).
--
-- The audit (COLOSSEUM_PLUS.md 18.4) found the field bag used only HP items (pocket 2 with an amount, on any
-- member - a fainted one too), the scents (Scent45), the HMs (+ runs, hm/HmItems) and items a room script
-- registered on a spot (native 17, Link23). Everything else said "This can't be used here.": status cures,
-- revives, ethers, vitamins, RARE CANDY, PP UP / MAX, the evolution stones, the TMs the marts sell; the party
-- menu's ITEM row said "No item to give." (no TAKE); move PP was never kept between battles (every battle
-- started at full PP, so ETHERs had nothing to restore).
--
-- What this module does (item NUMBERS are references to the player's own item table; amounts / cure bits
-- come from the disc's item rows and effect rows when the cache has them - ColosseumItems' `v`, Items26's
-- effect rows - else the GBA games' published rules, RECONSTRUCTED: the field-use code of start.dol is not read):
--   * HP items: not on a fainted POKeMON, not at full HP; FULL RESTORE also cures; ENERGYPOWDER 50 /
--     ENERGY ROOT 200 (their rows carry no amount) and the herbs' friendship loss (-5 / -10 / -15 bands).
--   * status cures (ANTIDOTE .. LUM BERRY, BLUE FLUTE), REVIVE (half) / MAX REVIVE / REVIVAL HERB (full),
--     SACRED ASH (every fainted member, full).
--   * ETHER / MAX ETHER / LEPPA BERRY (one move, picked), ELIXIR / MAX ELIXIR (all moves): PP now carried
--     between battles (member.pp / ppFor by slot; the Pokemon Center heal restores it).
--   * HP UP .. ZINC (+10 EVs while the stat's EVs are below 100 and the total below 510, stats again,
--     friendship +5 / +3 / +2), RARE CANDY (one level, EXP to the level's floor, stats, the level's moves -
--     the forget list when four are known - then the level-up evolution check), PP UP / PP MAX (a move's
--     maximum +20 % of its base per step, three steps).
--   * EVOLUTION STONES: the species' evolution entries of method 7 whose parameter is the item (Round30Import)
--     -> the game's evolution scene (field/Evo30), not cancellable (an item evolution, as the GBA games).
--     Shadow POKeMON and EGGs refuse every growth item. A held EVERSTONE (hold effect 0x26) blocks, as 0x80128A64.
--   * TMs: the move from start.dol's TM table, the species' TM bits (both from the DEX round-2 import piece
--     colosseum_dex2.lua; a cache without it refuses with a note); learned into a free slot or through the
--     forget list; the TM is used up (GBA rule), friendship +1 / +1 / 0.
--   * the party menu's ITEM row: TAKE when the member holds something, else GIVE (the bag opens on it).
-- Extension point for COLOSSEUM+ (plus/items/PlusItems): M.ext handlers (use / useOn / name / item) are asked
-- first; outside a + run there are none.
--
-- No game data here (numbers only as references).

local M = { ENABLED = true, PP_CARRY = true }
M.stats = { used = 0, noEffect = 0, healed = 0, cured = 0, revived = 0, pp = 0, ev = 0, candy = 0, ppUp = 0,
  stones = 0, tms = 0, forgot = 0, taken = 0, given = 0, ppCarried = 0, ppRestored = 0, refusedShadow = 0 }
M.ext = {}

-- ---- the rules by item number (the GBA games' item numbers = this disc's item rows) -------------------------
M.ALL = { "slp", "psn", "tox", "brn", "frz", "par" }
M.CURE = { [14] = { "psn", "tox" }, [15] = { "brn" }, [16] = { "frz" }, [17] = { "slp" }, [18] = { "par" },
  [19] = M.ALL, [23] = M.ALL, [32] = M.ALL, [38] = M.ALL, [39] = { "slp" }, [141] = M.ALL,
  [133] = { "par" }, [134] = { "slp" }, [135] = { "psn", "tox" }, [136] = { "brn" }, [137] = { "frz" } }
-- HP amounts used when neither the item row nor its effect row names one (255 = all)
M.HP = { [13] = 20, [19] = 255, [20] = 255, [21] = 200, [22] = 50, [26] = 50, [27] = 60, [28] = 80, [29] = 100,
  [30] = 50, [31] = 200, [44] = 20, [139] = 10, [142] = 30 }
M.REVIVE = { [24] = "half", [25] = "full", [33] = "full" }
M.SACRED_ASH = 45
M.PP = { [34] = { n = 10, one = true }, [35] = { n = "full", one = true }, [36] = { n = 10 }, [37] = { n = "full" },
  [138] = { n = 10, one = true } }
M.EV = { [63] = 1, [64] = 2, [65] = 3, [67] = 4, [70] = 5, [66] = 6 } -- stat index: hp atk def spa spd spe
M.EV_STEP, M.EV_CAP, M.EV_TOTAL = 10, 100, 510
M.RARE_CANDY, M.PP_UP, M.PP_MAX = 68, 69, 71
M.STONES = { [93] = true, [94] = true, [95] = true, [96] = true, [97] = true, [98] = true }
M.TM_FIRST, M.TM_LAST = 289, 338
M.EVERSTONE_HOLD = 0x26
M.FRIEND = { [30] = { -5, -5, -10 }, [31] = { -10, -10, -15 }, [32] = { -5, -5, -10 }, [33] = { -15, -15, -20 } }
M.FRIEND_VITAMIN, M.FRIEND_LEVEL, M.FRIEND_TM = { 5, 3, 2 }, { 5, 3, 2 }, { 1, 1, 0 }
M.SOOTHE_BELL = 184
M.LINES = {
  NO_EFFECT = "It won't have any effect.",
  CANT = "This can't be used here.",
  HP = "%s's HP was restored by %d point(s).",
  CURED = "%s was cured.",
  REVIVED = "%s was revived!",
  ASH = "%d POKeMON were revived!",
  PP = "%s's PP was restored.",
  EV = "%s's %s rose.",
  LEVEL = "%s grew to Lv. %d!",
  PPUP = "%s's PP increased.",
  SHADOW = "It can't be used on a SHADOW POKeMON.",
  EGG = "It can't be used on an EGG.",
  WHICH_MOVE = "Restore which move?",
  WHICH_UP = "Boost which move?",
  KNOWS = "%s already knows %s.",
  CANT_LEARN = "%s can't learn %s.",
  LEARNED = "%s learned %s!",
  FORGET = "%s wants to learn %s. Forget which move?",
  FORGOT = "1, 2 and... Poof! %s forgot %s. And... %s learned %s!",
  NOT_LEARNED = "%s did not learn %s.",
  NO_TM_DATA = "The TM's data needs a newer import (re-import the disc).",
  TOOK = "Took the %s from %s.",
  HOLDS_NONE = "%s isn't holding anything.",
  GIVE_TO = "Give which item to %s?",
  GAVE = "%s is now holding the %s.",
  STATS = { "HP", "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED" },
}

-- ---- pure helpers ---------------------------------------------------------------------------------------------
local function band(a, b) local r, bit = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + bit end; a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2 end; return r end
M.CURE_BITS = { slp = 0x20, psn = 0x10, tox = 0x10, brn = 0x08, frz = 0x04, par = 0x02 }

function M.isShadow(m) return type(m) == "table" and (m.shadow or 0) ~= 0 and m.purified ~= true end
function M.isTm(id) return type(id) == "number" and id >= M.TM_FIRST and id <= M.TM_LAST end

-- friendship band change (Gen 3: three bands < 100, < 200, >= 200); SOOTHE BELL x1.5 on a rise
function M.friendDelta(m, bands)
  local f = m.friendship or 70
  local d = bands[f < 100 and 1 or (f < 200 and 2 or 3)] or 0
  if d > 0 and m.item == M.SOOTHE_BELL then d = math.floor(d * 150 / 100) end
  m.friendship = math.max(0, math.min(255, f + d))
  return d
end

-- the HP an item restores on m (nil = none): effect row hp (from the disc) > item row v > the rule table
-- (only HP items: a held item's or a REPEL's row parameter is not an amount - the port healed with them)
function M.hpAmount(id, it, x, maxHp)
  if not M.HP[id] then return nil end -- (RARE CANDY / vitamins carry a non-zero effect-row byte there too)
  local v = (x and (x.hp or 0) > 0 and x.hp) or (it and (it.v or 0) > 0 and it.v) or M.HP[id]
  if not v or v <= 0 then return nil end
  if v == 255 then return maxHp end
  if v == 254 then return math.floor(maxHp / 2) end
  return v
end

-- does item id cure m's status? (effect row's cure bits from the disc, else the rule table)
function M.cures(id, x, status)
  if not status then return false end
  if x and (x.cure or 0) > 0 then local bit = M.CURE_BITS[status]; return bit ~= nil and band(x.cure, bit) > 0 end
  for _, s in ipairs(M.CURE[id] or {}) do if s == status then return true end end
  return false
end

function M.maxPP(base, ups) return (base or 0) + math.floor((base or 0) * 20 * (ups or 0) / 100) end

-- the member's current / maximum PP of slot k (base = the move's base PP)
function M.ppOf(m, k, base)
  local mv = m.moves and m.moves[k]
  local mx = M.maxPP(base, m.ppUps and m.ppUps[mv] or 0)
  local cur = m.pp and m.pp[k]
  if m.ppFor and m.ppFor[k] ~= nil and m.ppFor[k] ~= mv then cur = nil end
  if cur == nil or cur > mx then cur = mx end
  return cur, mx
end
function M.setPP(m, k, v)
  m.pp = m.pp or {}
  m.ppFor = m.ppFor or {}
  m.pp[k] = v
  m.ppFor[k] = m.moves and m.moves[k]
end

-- EVs: +step on stat i while below the cap and the total below 510 -> added (0 = no effect)
function M.addEv(m, i, step, cap)
  m.evs = m.evs or { 0, 0, 0, 0, 0, 0 }
  local total = 0
  for k = 1, 6 do m.evs[k] = m.evs[k] or 0; total = total + m.evs[k] end
  if m.evs[i] >= (cap or M.EV_CAP) or total >= M.EV_TOTAL then return 0 end
  local add = math.min(step or M.EV_STEP, (cap or M.EV_CAP) - m.evs[i], M.EV_TOTAL - total)
  m.evs[i] = m.evs[i] + add
  return add
end

-- the evolution of m by item (method 7 = use, the parameter = the item); the LAST passing entry (0x80128A64)
function M.itemTarget(evo, item, holdEffect)
  if (holdEffect or 0) == M.EVERSTONE_HOLD then return 0 end
  local t = 0
  for _, e in ipairs(evo or {}) do if e.m == 7 and e.p == item then t = e.t end end
  return t
end

-- the TM's move and whether species sp can learn it (doc = colosseum_dex2.lua)
function M.tmMove(doc, item, it)
  local k = it and it.v
  if type(k) ~= "number" then k = item - M.TM_FIRST end
  return doc and doc.tmMoves and doc.tmMoves[k + 1], k
end
function M.tmCompatible(doc, sp, k)
  local bits = doc and doc.tm and doc.tm[sp]
  return type(bits) == "string" and bits:sub(k + 1, k + 1) == "1"
end

-- ---- data ------------------------------------------------------------------------------------------------------
local function battleData(f)
  local ok, d = pcall(function() return require("src.colosseum.battle.BattleApp").data(f) end)
  return ok and d or nil
end
M.battleData = battleData
local function effectRow(id)
  local ok, I = pcall(require, "src.colosseum.field.Items26")
  local d = ok and (I.doc or (I.cache and I.load(I.cache)))
  return d and d.ai and d.ai[id] or nil
end
function M.basePP(f, mv)
  local d = battleData(f)
  local r = d and d.battle and d.battle.moves and d.battle.moves[mv]
  return r and r.pp or 0
end
local dexDocs = setmetatable({}, { __mode = "k" })
function M.dexDoc(f)
  local cache = f and f.cache
  if not cache then return nil end
  local d = dexDocs[cache]
  if d == nil then
    local ok, v = pcall(cache.loadLua, cache, "data/generated/colosseum_dex2.lua")
    d = ok and type(v) == "table" and v or false
    dexDocs[cache] = d
  end
  return d or nil
end
function M.holdEffect(f, id)
  if not id or id == 0 then return 0 end
  local ok, h = pcall(function() return require("src.colosseum.field.Items26").holdEffect(f.cache, id) end)
  return ok and h or 0
end
local function evoDoc(f) return require("src.colosseum.field.Evo30").doc(f) end
local function moveName(f, mv) return require("src.colosseum.field.Evo30").moveName(f, mv) end

-- the member's stats again (level / EVs changed): max HP grows, HP follows while alive
function M.restat(f, m)
  local d = battleData(f)
  local prow = d and d.party and d.party.species and d.party.species[m.species]
  if not (prow and prow.b) then return false end
  local nat = m.nature
  if type(nat) ~= "number" or nat > 24 then nat = type(m.pid) == "number" and m.pid % 25 or nil end
  local ok, st = pcall(require("src.colosseum.battle.Battle20").statsFor, prow.b, m.level or 5, nat, m.ivs, m.evs)
  if not (ok and st) then return false end
  local grow = st.hp - (m.max or st.hp)
  m.max = st.hp
  if (m.hp or 0) > 0 then m.hp = math.max(1, math.min(m.max, (m.hp or 0) + grow)) end
  m.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe }
  return true
end

-- ---- the field bag -----------------------------------------------------------------------------------------------
local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

local function shopOf(bag) return bag:shop() end
local function nameOf(bag, id) local s = shopOf(bag); return s and s:itemName(id) or ("ITEM " .. tostring(id)) end
local function consume(bag, id) local s = shopOf(bag); if s then s:add(id, -1) end end
local function say(bag, s) if bag.ui then bag.ui.note = s end end

-- what kind of field use item id has (nil = none of ours)
function M.kind(bag, id)
  for _, h in ipairs(M.ext) do if h.kind then local k = h.kind(bag, id); if k then return k end end end
  if M.CURE[id] or M.REVIVE[id] or id == M.SACRED_ASH or M.PP[id] or M.EV[id] or M.STONES[id]
    or id == M.RARE_CANDY or id == M.PP_UP or id == M.PP_MAX or M.isTm(id) or M.HP[id] then return "party" end
  return nil
end

-- an item FieldBag would take for an HP item (pocket 2 with a row parameter) that is not one
function M.falseHp(bag, id)
  local it = bag:item(id)
  return it and it.b == 2 and (it.v or 0) > 0 and M.kind(bag, id) == nil
end

-- the evolution scene from the bag (stones, RARE CANDY's level, + trade): bag closed, the game's scene
function M.evolve(bag, m, target, opts)
  opts = opts or {}
  local f = bag.f
  local E = require("src.colosseum.field.Evo30")
  bag:close()
  E.hookField(f)
  local s = E.newScene(f, m, target, function(evolved)
    f.evo30 = nil
    if evolved and opts.after then pcall(opts.after, m) end
    local shop = f.scripts and f.scripts.shop
    if shop and shop.save then pcall(shop.save, shop) end
  end)
  if opts.noCancel then s.cancelable = function() return false end end
  f.evo30 = s
  M.lastEvolve = { species = m.species, target = target, item = opts.item }
  s:start()
  return true
end

-- RARE CANDY on m: one level; returns the moves still waiting and the level-up evolution target
function M.levelUp(f, m)
  local d = battleData(f)
  local s = d and d.summary and d.summary.species and d.summary.species[m.species]
  local I = require("src.colosseum.SummaryImport")
  m.level = (m.level or 1) + 1
  local ok, floorExp = pcall(I.expFor, s and s.g or 0, m.level)
  if ok and floorExp then m.exp = math.max(m.exp or 0, floorExp) end
  M.restat(f, m)
  M.friendDelta(m, M.FRIEND_LEVEL)
  local waiting = {}
  local ok19, d19 = pcall(function() return require("src.colosseum.battle.Battle19").data(f) end)
  local list = (ok19 and d19) and require("src.colosseum.Battle19Import").movesAt(d19, m.species, m.level) or {}
  m.moves = m.moves or {}
  local learned = {}
  for _, mv in ipairs(list) do
    local have = false
    for _, x in ipairs(m.moves) do if x == mv then have = true end end
    if not have then
      if #m.moves < 4 then m.moves[#m.moves + 1] = mv; if m.pp then m.pp[#m.moves] = nil end; learned[#learned + 1] = mv
      else waiting[#waiting + 1] = mv end
    end
  end
  local E = require("src.colosseum.field.Evo30")
  local ed = E.doc(f)
  local party = f.scripts and f.scripts.shop and f.scripts.shop.st.party or {}
  local target = 0
  if not M.isShadow(m) then target = E.levelTarget(m, ed and ed.evo and ed.evo[m.species], M.holdEffect(f, m.item), #party) or 0 end
  return waiting, target, learned
end

-- USE on member i of item id: true = handled (consumed or not), false = no effect (the note says why)
function M.useOn(bag, id, i)
  local f = bag.f
  local m = bag:party()[i]
  if not m then return false end
  for _, h in ipairs(M.ext) do if h.useOn then local r = h.useOn(bag, id, i, m); if r ~= nil then return r end end end
  local it = bag:item(id)
  local x = effectRow(id)
  local name = tostring(m.name or "?")
  local function noEffect(why) M.stats.noEffect = M.stats.noEffect + 1; say(bag, why or M.LINES.NO_EFFECT); return false end
  if m.egg then return noEffect(M.LINES.EGG) end
  local alive = (m.hp or 0) > 0
  -- revives
  -- (RARE CANDY's effect row carries the revive bit too - its level-up heal - so it is not a revive)
  if M.REVIVE[id] or (x and x.rev == 1 and id ~= M.RARE_CANDY and not M.EV[id] and not M.PP[id]) then
    if alive then return noEffect() end
    local full = M.REVIVE[id] == "full" or (it and (it.v or 0) >= 100)
    m.hp = full and m.max or math.max(1, math.floor((m.max or 1) / 2))
    m.status = nil
    consume(bag, id)
    if M.FRIEND[id] then M.friendDelta(m, M.FRIEND[id]) end
    M.stats.revived = M.stats.revived + 1; M.stats.used = M.stats.used + 1
    say(bag, M.LINES.REVIVED:format(name))
    return true
  end
  if id == M.SACRED_ASH then
    local n = 0
    for _, o in ipairs(bag:party()) do if not o.egg and (o.hp or 0) <= 0 then o.hp, o.status = o.max, nil; n = n + 1 end end
    if n == 0 then return noEffect() end
    consume(bag, id)
    M.stats.revived = M.stats.revived + n; M.stats.used = M.stats.used + 1
    say(bag, M.LINES.ASH:format(n))
    return true
  end
  -- HP / cures (FULL RESTORE both)
  local hpv = (it and it.b ~= 4 and it.b ~= 1) and M.hpAmount(id, it, x, m.max or 0) or nil
  local cure = M.cures(id, x, m.status)
  local hasCure = M.CURE[id] ~= nil
  if hpv or hasCure then
    if not alive then return noEffect() end
    local heal = hpv and (m.hp or 0) < (m.max or 0)
    if not heal and not cure then return noEffect() end
    local before = m.hp or 0
    if heal then m.hp = math.min(m.max, before + hpv) end
    if cure then m.status = nil; m.sleep = nil end
    consume(bag, id)
    if M.FRIEND[id] then M.friendDelta(m, M.FRIEND[id]) end
    M.stats.used = M.stats.used + 1
    if heal then M.stats.healed = M.stats.healed + (m.hp - before) end
    if cure then M.stats.cured = M.stats.cured + 1 end
    bag.lastUse = { id = id, mon = i, from = before, to = m.hp }
    say(bag, heal and M.LINES.HP:format(name, m.hp - before) or M.LINES.CURED:format(name))
    return true
  end
  -- PP
  local pp = M.PP[id]
  if pp then
    local any = false
    for k, mv in ipairs(m.moves or {}) do local c, mx = M.ppOf(m, k, M.basePP(f, mv)); if c < mx then any = true end end
    if not any then return noEffect() end
    if pp.one then
      bag.ui = { kind = "items51move", purpose = "pp", item = id, mon = i, sel = 1, back = bag.ui, note = M.LINES.WHICH_MOVE }
      return true
    end
    for k, mv in ipairs(m.moves or {}) do
      local c, mx = M.ppOf(m, k, M.basePP(f, mv))
      M.setPP(m, k, pp.n == "full" and mx or math.min(mx, c + pp.n))
    end
    consume(bag, id)
    M.stats.pp = M.stats.pp + 1; M.stats.used = M.stats.used + 1
    say(bag, M.LINES.PP:format(name))
    return true
  end
  -- growth items: never on a Shadow POKeMON (its heart is closed)
  local growth = M.EV[id] or id == M.RARE_CANDY or id == M.PP_UP or id == M.PP_MAX or M.STONES[id] or M.isTm(id)
  if growth and M.isShadow(m) then M.stats.refusedShadow = M.stats.refusedShadow + 1; return noEffect(M.LINES.SHADOW) end
  if M.EV[id] then
    local k = M.EV[id]
    local add = M.addEv(m, k)
    if add <= 0 then return noEffect() end
    M.restat(f, m)
    M.friendDelta(m, M.FRIEND_VITAMIN)
    consume(bag, id)
    M.stats.ev = M.stats.ev + 1; M.stats.used = M.stats.used + 1
    say(bag, M.LINES.EV:format(name, M.LINES.STATS[k]))
    return true
  end
  if id == M.RARE_CANDY then
    if (m.level or 1) >= 100 then return noEffect() end
    consume(bag, id)
    M.stats.candy = M.stats.candy + 1; M.stats.used = M.stats.used + 1
    local waiting, target, learned = M.levelUp(f, m)
    local note = M.LINES.LEVEL:format(name, m.level)
    for _, mv in ipairs(learned) do note = note .. " " .. M.LINES.LEARNED:format(name, moveName(f, mv)) end
    say(bag, note)
    M.queue(bag, i, waiting, target)
    return true
  end
  if id == M.PP_UP or id == M.PP_MAX then
    bag.ui = { kind = "items51move", purpose = "ppup", item = id, mon = i, sel = 1, back = bag.ui, note = M.LINES.WHICH_UP }
    return true
  end
  if M.STONES[id] then
    local E = require("src.colosseum.field.Evo30")
    local ed = E.doc(f)
    local target = M.itemTarget(ed and ed.evo and ed.evo[m.species], id, M.holdEffect(f, m.item))
    if not target or target == 0 then return noEffect() end
    consume(bag, id)
    M.stats.stones = M.stats.stones + 1; M.stats.used = M.stats.used + 1
    M.evolve(bag, m, target, { noCancel = true, item = id })
    return true
  end
  if M.isTm(id) then return M.teach(bag, id, i, m) end
  return nil
end

-- a TM on member m
function M.teach(bag, id, i, m)
  local f = bag.f
  local doc = M.dexDoc(f)
  local it = bag:item(id)
  local mv, k = M.tmMove(doc, id, it)
  if not mv then say(bag, M.LINES.NO_TM_DATA); return false end
  local name, mvName = tostring(m.name or "?"), moveName(f, mv)
  for _, x in ipairs(m.moves or {}) do if x == mv then say(bag, M.LINES.KNOWS:format(name, mvName)); return false end end
  if not M.tmCompatible(doc, m.species, k) then say(bag, M.LINES.CANT_LEARN:format(name, mvName)); return false end
  m.moves = m.moves or {}
  if #m.moves < 4 then
    m.moves[#m.moves + 1] = mv
    if m.pp then m.pp[#m.moves] = nil end
    consume(bag, id)
    M.friendDelta(m, M.FRIEND_TM)
    M.stats.tms = M.stats.tms + 1; M.stats.used = M.stats.used + 1
    say(bag, M.LINES.LEARNED:format(name, mvName))
    return true
  end
  bag.ui = { kind = "items51forget", item = id, mon = i, move = mv, sel = 1, back = bag.ui,
    note = M.LINES.FORGET:format(name, mvName) }
  return true
end

-- after RARE CANDY: the waiting moves (forget list each), then the evolution
function M.queue(bag, i, waiting, target)
  local q = {}
  for _, mv in ipairs(waiting or {}) do q[#q + 1] = { move = mv } end
  if target and target > 0 then q[#q + 1] = { evolve = target } end
  if #q == 0 then return end
  local back = bag.ui
  M.runQueue(bag, i, q, back)
end
function M.runQueue(bag, i, q, back)
  local step = table.remove(q, 1)
  if not step then bag.ui = back; return end
  local m = bag:party()[i]
  if step.evolve then M.evolve(bag, m, step.evolve, { item = M.RARE_CANDY }); return end
  bag.ui = { kind = "items51forget", mon = i, move = step.move, sel = 1, back = back, queue = q, candy = true,
    note = M.LINES.FORGET:format(tostring(m.name), moveName(bag.f, step.move)) }
end

-- the move list (ether / PP UP) and the forget list (TM / level): keys
function M.moveKey(bag, key)
  local u = bag.ui
  local m = bag:party()[u.mon]
  if not m then bag.ui = u.back; return true end
  local n = #(m.moves or {}) + 1 -- + CANCEL (move list) / the new move (forget list)
  if key == "up" or key == "w" then u.sel = (u.sel - 2) % n + 1; return true end
  if key == "down" or key == "s" then u.sel = u.sel % n + 1; return true end
  local cancel = Bk[key] or (A[key] and u.sel == n)
  local name = tostring(m.name or "?")
  if u.kind == "items51forget" then
    if cancel then
      M.stats.notLearned = (M.stats.notLearned or 0) + 1
      local note = M.LINES.NOT_LEARNED:format(name, moveName(bag.f, u.move))
      if u.queue then M.runQueue(bag, u.mon, u.queue, u.back) else bag.ui = u.back end
      if bag.ui then bag.ui.note = note end
      return true
    end
    if not A[key] then return true end
    local k = u.sel
    local old = m.moves[k]
    m.moves[k] = u.move
    if m.pp then m.pp[k] = nil end
    if m.ppFor then m.ppFor[k] = nil end
    if u.item then consume(bag, u.item); M.friendDelta(m, M.FRIEND_TM); M.stats.tms = M.stats.tms + 1; M.stats.used = M.stats.used + 1 end
    M.stats.forgot = M.stats.forgot + 1
    local note = M.LINES.FORGOT:format(name, moveName(bag.f, old), name, moveName(bag.f, u.move))
    if u.queue then M.runQueue(bag, u.mon, u.queue, u.back) else bag.ui = u.back end
    if bag.ui then bag.ui.note = note end
    return true
  end
  -- items51move
  if cancel then bag.ui = u.back; return true end
  if not A[key] then return true end
  local k = u.sel
  local mv = m.moves[k]
  local base = M.basePP(bag.f, mv)
  local c, mx = M.ppOf(m, k, base)
  if u.purpose == "pp" then
    if c >= mx then u.note = M.LINES.NO_EFFECT; return true end
    local pp = M.PP[u.item]
    M.setPP(m, k, pp.n == "full" and mx or math.min(mx, c + pp.n))
    consume(bag, u.item)
    M.stats.pp = M.stats.pp + 1; M.stats.used = M.stats.used + 1
    bag.ui = u.back
    bag.ui.note = M.LINES.PP:format(name)
    return true
  end
  -- PP UP / PP MAX
  m.ppUps = m.ppUps or {}
  local ups = m.ppUps[mv] or 0
  if ups >= 3 or base <= 0 or base * 20 / 100 < 1 then u.note = M.LINES.NO_EFFECT; return true end
  local newUps = u.item == M.PP_MAX and 3 or ups + 1
  local gain = M.maxPP(base, newUps) - mx
  m.ppUps[mv] = newUps
  M.setPP(m, k, c + gain)
  consume(bag, u.item)
  M.stats.ppUp = M.stats.ppUp + 1; M.stats.used = M.stats.used + 1
  bag.ui = u.back
  bag.ui.note = M.LINES.PPUP:format(moveName(bag.f, mv))
  return true
end

-- the move list's panel (drawn over the bag's own page, in its palette)
function M.drawMoves(bag, L)
  local u = bag.ui
  local m = bag:party()[u.mon]
  if not m then return end
  local g = love.graphics
  local fn = bag.f:font(18 * L.u)
  g.setFont(fn)
  local rows = {}
  for k, mv in ipairs(m.moves or {}) do
    local c, mx = M.ppOf(m, k, M.basePP(bag.f, mv))
    rows[k] = { moveName(bag.f, mv), ("PP %d/%d"):format(c, mx) }
  end
  if u.kind == "items51forget" then rows[#rows + 1] = { moveName(bag.f, u.move), "NEW" }
  else rows[#rows + 1] = { "CANCEL", "" } end
  local lh = math.floor(fn:getHeight() * 1.5)
  local w = math.floor(math.min(L.view.w - 32 * L.u, 460 * L.u))
  local h = #rows * lh + 120 * L.u
  local x = L.view.x + (L.view.w - w) / 2
  local y = L.view.y + (L.view.h - h) / 2
  g.setColor(0.08, 0.1, 0.16, 0.96)
  g.rectangle("fill", x, y, w, h, 10 * L.u, 10 * L.u)
  g.setColor(0.55, 0.72, 0.95, 1)
  g.setLineWidth(math.max(1, 2 * L.u))
  g.rectangle("line", x + 3 * L.u, y + 3 * L.u, w - 6 * L.u, h - 6 * L.u, 8 * L.u, 8 * L.u)
  g.setLineWidth(1)
  g.setColor(1, 0.85, 0.4, 1)
  g.print(tostring(m.name or "?"), x + 16 * L.u, y + 14 * L.u)
  for k, r in ipairs(rows) do
    local ry = y + 50 * L.u + (k - 1) * lh
    if k == u.sel then g.setColor(0.3, 0.45, 0.75, 0.9); g.rectangle("fill", x + 12 * L.u, ry, w - 24 * L.u, lh, 6 * L.u, 6 * L.u) end
    g.setColor(1, 1, 1, 1)
    if u.kind == "items51forget" and k == #rows then g.setColor(1, 0.9, 0.4, 1) end
    g.print((k == u.sel and "> " or "  ") .. r[1], x + 20 * L.u, ry + (lh - fn:getHeight()) / 2)
    g.printf(r[2], x, ry + (lh - fn:getHeight()) / 2, w - 24 * L.u, "right")
  end
  if u.note then
    g.setColor(1, 0.95, 0.75, 1)
    g.printf(u.note, x + 16 * L.u, y + h - 58 * L.u, w - 32 * L.u, "left")
  end
  g.setColor(1, 1, 1, 1)
end

-- ---- install ------------------------------------------------------------------------------------------------------
function M.installBag()
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if not (okB and type(B) == "table") or B._items51 then return false end
  B._items51 = true
  local oUse, oUseOn, oKey, oDraw = B.use, B.useOn, B.keypressed, B.draw
  function B:use(id)
    if not M.ENABLED then return oUse(self, id) end
    pcall(function() require("src.colosseum.field.Link23").gather(self.f) end)
    local sc = self.f and self.f.scripts
    if sc and sc.itemUse and sc.itemUse[id] then return oUse(self, id) end -- a room script's spot first (native 17)
    for _, h in ipairs(M.ext) do if h.use then local r = h.use(self, id); if r ~= nil then return r end end end
    if M.kind(self, id) == "party" then
      self.ui = { kind = "party", sel = 1, use = id, back = self.ui and self.ui.back or self.ui }
      return true
    end
    if M.falseHp(self, id) then self:say(M.LINES.CANT); M.stats.refusedFalseHp = (M.stats.refusedFalseHp or 0) + 1; return false end
    return oUse(self, id)
  end
  function B:useOn(id, i)
    if not M.ENABLED then return oUseOn(self, id, i) end
    if M.kind(self, id) == "party" then
      local ok, r = pcall(M.useOn, self, id, i)
      if not ok then M.lastError = tostring(r); self:say(M.LINES.NO_EFFECT); return false end
      if r == nil then self:say(M.LINES.NO_EFFECT); return false end
      return r
    end
    if M.falseHp(self, id) then self:say(M.LINES.CANT); return false end
    return oUseOn(self, id, i)
  end
  function B:keypressed(key)
    local u = self.ui
    if M.ENABLED and u and (u.kind == "items51move" or u.kind == "items51forget") then return M.moveKey(self, key) end
    -- the party menu's ITEM row: TAKE / GIVE (FieldPartyActions said "No item to give.")
    if M.ENABLED and u and u.kind == "partyAction" and not u.fm and A[key] then
      local PA = package.loaded["src.colosseum.field.FieldPartyActions"]
      if PA and PA.ROWS and PA.ROWS[u.sel] == "item" then
        local m = self:party()[u.mon]
        local shop = self:shop()
        if m and shop then
          if m.item and m.item > 0 then
            shop:add(m.item, 1)
            local nm = nameOf(self, m.item)
            m.item = nil
            M.stats.taken = M.stats.taken + 1
            self.ui = u.back
            self.ui.note = M.LINES.TOOK:format(nm, tostring(m.name))
          elseif m.egg then
            self.ui = u.back
            self.ui.note = M.LINES.NO_EFFECT
          else
            self.ui = { kind = "bag", tab = 1, sel = 1, back = u.back, giveTo = u.mon, note = M.LINES.GIVE_TO:format(tostring(m.name)) }
          end
          return true
        end
      end
    end
    -- the bag's GIVE (FieldBag15) of a + HM / + row lent to the list: refused (it would leave the + state)
    if M.ENABLED and u and u.kind == "party" and type(u.give) == "number" and u.give >= 0x7E00 and A[key] then
      u.give = nil
      u.note = "That can't be held."
      return true
    end
    -- the bag opened from the party's ITEM row: A on an item gives it
    if M.ENABLED and u and u.kind == "bag" and u.giveTo and A[key] then
      local list = self:tabItems(u.tab)
      local id = list[u.sel]
      if not id then self.ui = u.back; return true end
      local it = self:item(id)
      local m = self:party()[u.giveTo]
      local shop = self:shop()
      if (it and (it.b == 5 or it.b == 6)) or id >= 0x7E00 then u.note = "That can't be held."; return true end -- key items, scents, the + HMs / rows
      if m and shop and (shop.st.bag[id] or 0) > 0 then
        if m.item and m.item > 0 then shop:add(m.item, 1) end
        shop:add(id, -1)
        m.item = id
        M.stats.given = M.stats.given + 1
        self.ui = u.back
        self.ui.note = M.LINES.GAVE:format(tostring(m.name), nameOf(self, id))
      end
      return true
    end
    return oKey(self, key)
  end
  function B:draw(L)
    local u = self.ui
    if M.ENABLED and u and (u.kind == "items51move" or u.kind == "items51forget") then
      -- the party page under the list
      local back = u.back
      local okD = true
      if back then self.ui = back; okD = pcall(oDraw, self, L); self.ui = u end
      if not okD then self.ui = u end
      return M.drawMoves(self, L)
    end
    return oDraw(self, L)
  end
  return true
end

-- PP carried between battles (BattleApp; battle files not edited), the heal restores it
function M.installPP()
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okA and type(BA) == "table" and BA.src and BA.new and BA.writeBack) or BA._items51 then return false end
  BA._items51 = true
  local oSrc, oNew, oWrite = BA.src, BA.new, BA.writeBack
  BA.src = function(d, sp, level, moves, extra)
    local s = oSrc(d, sp, level, moves, extra)
    local mem = extra and extra.member
    if M.PP_CARRY and mem and type(moves) == "table" and d and d.battle and d.battle.moves then
      local pp, mx = {}, {}
      for k, mv in ipairs(moves) do
        local row = d.battle.moves[mv]
        local c, max = M.ppOf(mem, k, row and row.pp or 0)
        pp[k], mx[mv] = c, max
      end
      s.pp, s.ppMaxById = pp, mx
      M.stats.ppCarried = M.stats.ppCarried + 1
    end
    return s
  end
  BA.new = function(f, battleId, opts, ...)
    local self, err = oNew(f, battleId, opts, ...)
    if self and self.b and self.b.sides and self.b.sides[1] then
      for _, bm in ipairs(self.b.sides[1].party or {}) do
        local mx = bm.src and bm.src.ppMaxById
        if mx then for _, x in ipairs(bm.moves or {}) do if mx[x.id] then x.max = mx[x.id]; if (x.pp or 0) > x.max then x.pp = x.max end end end end
      end
    end
    return self, err
  end
  BA.writeBack = function(self, ...)
    local r = oWrite(self, ...)
    if M.PP_CARRY and self.b and self.b.sides and self.b.sides[1] then
      for _, bm in ipairs(self.b.sides[1].party or {}) do
        local mem = bm.src and bm.src.member
        if mem and bm.moves then
          mem.pp, mem.ppFor = {}, {}
          for k, x in ipairs(bm.moves) do mem.pp[k], mem.ppFor[k] = x.pp, x.id end
        end
      end
    end
    return r
  end
  local okS, S = pcall(require, "src.colosseum.field.FieldShop")
  if okS and type(S) == "table" and S.heal and not S._items51 then
    S._items51 = true
    local oHeal = S.heal
    S.heal = function(self, ...)
      for _, m in ipairs(self.st and self.st.party or {}) do if m.pp then M.stats.ppRestored = M.stats.ppRestored + 1 end; m.pp, m.ppFor = nil, nil end
      return oHeal(self, ...)
    end
  end
  return true
end

function M.install()
  if not M.ENABLED then return end
  pcall(M.installBag)
  pcall(M.installPP)
end

return M
