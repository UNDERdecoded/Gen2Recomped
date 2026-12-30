-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-GIFTS-1 (-- xdgift1): THE GIFT AND TRADE POKeMON (native 43.37) + the two trade natives the
-- scripts use around it (43.45, 43.69). Installed by Xd28Post after XdPg1Mt (this 43.37 runs first; ids it does
-- not know fall through to XdPg1Mt's). XDGIFTS1=0 = before (XdPg1Mt's ids 12 .. 14 only, no trades).
-- FROM CODE (start.dol USA; class 43 table 0x8040BE60):
--   * 43.37 (id) (0x801C2084 -> 0x801C86D0). Ids 1 .. 6 go to 0x8015279C .. 0x8015224C (prebuilt teams);
--     NO SCRIPT CALLS THEM (every 43.37 in the cache: D2_crater_colo win_100 12 / 13 / 14, M2_guild_1F_2
--     ginzaru_pokemon_change 9 / 10 / 11, S1_shop_1F talk_105_research1_m 7 / 8) - not ported. Ids 7 .. 14 =
--     jump table 0x8040C274 over a 0x24-byte record on the stack (r1 + 0x0C), filled first with the defaults
--     (0x801C8774 ..): +0x00 OT gender = the player's (0x8014DF08), +0x01 level 5, +0x02 species, +0x04 Shadow id 0,
--     +0x06 friendship 70, +0x08 .. +0x0E four moves (default POUND), +0x10 OT id = the player's (0x8014E118),
--     +0x14 OT name = the player's (0x8014E130), +0x18 nickname 0 (= the species name), +0x1C met place
--     (0x801262FC, the room). The cases:
--        7 TOGEPI lv 25, Shadow id 81, friendship 0: FOLLOW ME, TRI ATTACK, ANCIENTPOWER, HELPING HAND
--        8 ELEKID lv 20, OT HORDEL (common 6184) id 41400, OT gender 0, NICKNAME = the ASCII string at r2 - 0x563C
--          (every language case of 0x8005C070 copies the same one): ICE PUNCH, FIRE PUNCH, THUNDERPUNCH, CROSS CHOP
--        9 MEDITITE (0x164) lv 20, OT DUKING (6073) id 37149: DYNAMICPUNCH, CONFUSION, SHADOW BALL, DETECT
--       10 SHUCKLE lv 20, OT DUKING: TOXIC, SUBSTITUTE, SLUDGE BOMB, ENCORE
--       11 LARVITAR lv 20, OT DUKING: SANDSTORM, DRAGON DANCE, BITE, OUTRAGE
--       12 .. 14 the MT. BATTLE starters (XdPg1Mt.GIFTS, lv 5, the player's OT)
--     Then the OT id word = (0x80153180's high half = the PLAYER'S secret id) | the record's low half (0x801C8AD4),
--     so a trade POKeMON is shiny by its personality against (HORDEL / DUKING's id, the player's secret id).
--     0x80152AE0 builds it: 0x801413A4 (species, level: stats, default moves), friendship (+6, capped 255),
--     met place / met level = level / BALL 4 (POKe BALL) / OT gender / OT id / OT name / nickname when set, the
--     moves (0 and 0x176 skipped), then the personality 0x80141540 (gender -1, nature -1, SHINY, OT id) with
--     shiny = 0 (NEVER) for a Shadow-id record and -1 (the natural roll) otherwise; Shadow id -> 0x8013F00C.
--     0x8014CEC0 places it: the first free party slot (>= 0), else the PC (-1, 0x801572E8), else -2.
--     A Shadow-id gift (7) then gets its Shadow record (state 3 at 0x80152CA8, then state 4 = PURIFIED at
--     0x801C8B2C, the purification count + 1, the room): a PURIFIED TOGEPI.
--     No naming screen: none of the three scripts calls a naming native after 43.37 (and 43.37 has none).
--   * 43.45 (mon) (0x801C21E8 -> 0x8014CE04): 1 when the member's OT id (field 0x75) is the player's AND its OT
--     name (field 0x76) is the player's name (0x80106ED0), else 0. The researcher's TOGEPI -> ELEKID trade asks it.
--   * 43.69 (slot) (0x801C28BC -> 0x80152E98): clears party slot `slot` (0x8014B9B4: 0xC4 zero bytes, no shift)
--     and returns 1 (0: no valid member there). The next 43.37 fills that first free slot, so a trade's POKeMON
--     takes the traded one's place. PORT: the member is removed and its slot remembered for the next 43.37.
--   * NOT MODELLED: 59.22 (81, 5, 0) after the ELEKID trade (0x8014BCC8: the Shadow record's place = 5 for the
--     traded TOGEPI); the met place (+0x1C) is not kept by the port.
-- RUN MODES (as Colosseum's ColoRun.onGift + XD's DUPES CLAUSE): the randomizer's gift switch re-species the gift
-- (key "gift<id>", random moves when on), NUZLOCKE's GIFTS USE AN AREA (Rules.gift: kept / released), a dupe
-- (XdRun.isDupe, DUPES CLAUSE on) is free, the SHINY ODDS dial rolls once (Shiny1.hit) like the new game's EEVEE.

local M = {}
M.ON = os.getenv("XDGIFTS1") ~= "0"
M.PLAYER = 0 -- OT kind: the player's own ids / name
M.GIFTS = {
  [7] = { sp = 175, lv = 25, moves = { 266, 161, 246, 270 }, shadow = 81, friendship = 0 },
  [8] = { sp = 239, lv = 20, moves = { 8, 7, 9, 238 }, otTid = 41400, otName = 6184, otGender = 0, nick = true },
  [9] = { sp = 356, lv = 20, moves = { 223, 93, 247, 197 }, otTid = 37149, otName = 6073, otGender = 0 },
  [10] = { sp = 213, lv = 20, moves = { 92, 164, 188, 227 }, otTid = 37149, otName = 6073, otGender = 0 },
  [11] = { sp = 246, lv = 20, moves = { 201, 349, 44, 200 }, otTid = 37149, otName = 6073, otGender = 0 },
}
do -- 12 .. 14: XdPg1Mt's records (the defaults: lv 5, friendship 70, the player's OT)
  local okP, P = pcall(require, "src.xd.XdPg1Mt")
  for id, g in pairs(okP and P.GIFTS or {}) do
    if not M.GIFTS[id] then M.GIFTS[id] = { sp = g.sp, lv = g.lv, moves = g.moves } end
  end
end
M.FRIENDSHIP = 70 -- the record's default (0x801C878C)
M.BALL = 4        -- POKe BALL (0x80152B54)
M.stats = { gifts = 0, pc = 0, removed = 0, own = 0, random = 0, nuzKept = 0, nuzReleased = 0, dupes = 0, shiny = 0, rerolled = 0 }
M.log = {}

local floor = math.floor
local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n and n.top and n.top(k)) end
local function log(s, msg)
  M.log[#M.log + 1] = msg
  if #M.log > 50 then table.remove(M.log, 1) end
  if s and s.log then pcall(s.log, s, "xdgift1 " .. msg) end
end
local function clean(x) return type(x) == "string" and (x:gsub("%c", "")) or nil end

-- the player's ids (XdRun's trainer id word; nil when XdRun is off) and name
function M.playerIds(st)
  local okR, XR = pcall(require, "src.xd.XdRun")
  if okR and XR.ids then local ok, ids = pcall(XR.ids, st); if ok and ids then return ids end end
  return nil
end
function M.playerName(st, cache)
  local okS, S = pcall(require, "src.xd.XdState")
  if okS and S.playerName then local ok, nm = pcall(S.playerName, st, cache); if ok and nm then return nm end end
  return st and st.name or nil
end

-- (pure over rand) a personality for record g against (tid, sid): the natural roll, a Shadow record never shiny
function M.pid(g, tid, sid, rand)
  rand = rand or (love and love.math and love.math.random) or math.random
  local Sh = require("src.colosseum.runmodes.Shiny1")
  for _ = 1, 64 do
    local p = rand(0, 65535) * 65536 + rand(0, 65535)
    if not (g.shadow and Sh.truth(p, tid, sid)) then return p end
    M.stats.rerolled = M.stats.rerolled + 1
  end
  return 0
end

-- the gift member (d = XdBattle.data(f) or nil; ctx = { st, cache, ids = {tid, sid}, name, nick = {[id]=str}, rand, sp, moves })
function M.member(id, d, ctx)
  local g = M.GIFTS[id]
  if not g then return nil end
  ctx = ctx or {}
  local sp, lv = ctx.sp or g.sp, g.lv
  local moves = {}
  for i, mv in ipairs(ctx.moves or g.moves) do moves[i] = mv end
  local m = { species = sp, level = lv, moves = moves, ball = M.BALL, metLevel = lv, metLv = lv,
    friendship = g.friendship or M.FRIENDSHIP, gift = id }
  -- the OT: the player's, or the record's (TID) with the player's secret id
  local ids = ctx.ids
  local tid, sid = ids and ids.tid, ids and ids.sid
  if g.otTid then tid = g.otTid end
  if tid then m.otId, m.otSid = tid, sid or 0 end
  local otName
  if g.otName then otName = clean(d and d.common and d.common[g.otName]) else otName = ctx.name end
  if g.otName then m.otNameId = g.otName end
  m.gcx = { otName = otName, otGender = g.otGender } -- GcSavePort's save-only fields (the export's OT)
  m.otName = otName
  -- the personality + the game's shiny test
  m.pid = M.pid(g, tid or 0, sid or 0, ctx.rand)
  m.nature = m.pid % 25
  local Sh = require("src.colosseum.runmodes.Shiny1")
  if tid and Sh.truth(m.pid, tid, sid) then m.shiny = true end
  -- the name: the record's nickname (cache), else the species name
  local row = d and d.party and d.party.species and d.party.species[sp]
  local spName = row and clean(d.common and d.common[row.n]) or nil
  m.name = (g.nick and ctx.nick and ctx.nick[id] and sp == g.sp) and ctx.nick[id] or spName
  if row then
    local okR, R = pcall(require, "src.colosseum.battle.BattleRules")
    local st = okR and row.b and R.stats(row.b, lv, nil)
    if st and st.hp then m.max, m.hp = st.hp, st.hp end
  end
  local xs = d and d.xd and d.xd.species and d.xd.species[sp]
  local okS, S = pcall(require, "src.xd.Xd11Summary")
  if okS and xs and xs.g then m.exp = S.expAt(xs.g, lv) end
  if g.shadow then m.shadow, m.purified, m.heart = g.shadow, true, 0 end
  return m
end

-- the randomizer's pick for gift id (nil = unchanged): { sp, moves }
function M.randomFor(rm, d, id)
  if not (rm and not rm.rulesOffRandom and rm.random and d) then return nil end
  local g = M.GIFTS[id]
  local okR, XR = pcall(require, "src.xd.XdRun")
  local Rnd = require("src.colosseum.runmodes.ColoRandom")
  if not (g and okR) then return nil end
  local out
  if rm.random.gifts then
    local p = XR.pool(d)
    local nsp = Rnd.species(rm.random, rm.seed, "gifts", "gift" .. id, g.sp, p.list, p.species)
    if nsp and nsp ~= g.sp then out = { sp = nsp, moves = XR.fill(nsp, g.lv) or { 33 } } end
  end
  if rm.random.moves then
    local mv = Rnd.moves(rm.seed, "gift:" .. id, XR.moveTable(d))
    if mv then out = out or { sp = g.sp }; out.moves = mv end
  end
  return out
end

-- 43.37: place m (the remembered 43.69 hole first, else the first free slot), else the PC; 0-based slot / -1 / -2
function M.place(st, m)
  st.party = st.party or {}
  local r
  if #st.party < 6 then
    local h = M.hole
    if h and h >= 0 and h <= #st.party then table.insert(st.party, h + 1, m); r = h
    else st.party[#st.party + 1] = m; r = #st.party - 1 end
  else
    local okC, C = pcall(require, "src.xd.Xd20Chamber")
    if okC and C.toBox(st, m) then r = -1; M.stats.pc = M.stats.pc + 1 else return -2 end
  end
  M.hole = nil
  st.dirty = true
  return r
end

-- the run rules after a gift landed at r (0-based slot / -1 = the PC); f = the field (area)
function M.runRules(f, st, m, r)
  local okR, XR = pcall(require, "src.xd.XdRun")
  if not okR or XR.OFF then return end
  local rm = XR.rm(st)
  local Sh = require("src.colosseum.runmodes.Shiny1")
  local odds = Sh.odds()
  if odds and not m.shiny and Sh.hit(odds) then
    Sh.makeShiny(m, m.otId or 0, m.otSid or 0)
    m.nature = m.pid % 25
    M.stats.shiny = M.stats.shiny + 1
  end
  local Rules = require("src.colosseum.runmodes.ColoNuzRules")
  if not (rm and Rules.live(rm)) then return end
  if rm.opts and rm.opts.dupes then
    local okD, dupe = pcall(XR.isDupe, rm, st, m, XR.evoTable and XR.evoTable() or nil)
    if okD and dupe then M.stats.dupes = M.stats.dupes + 1; return "free" end
  end
  local CR = require("src.colosseum.runmodes.ColoRun")
  local area = CR.areaOf(f)
  local v = Rules.gift(rm, area, m, false)
  if v == "released" then
    M.stats.nuzReleased = M.stats.nuzReleased + 1
    if r and r >= 0 and st.party[r + 1] == m then table.remove(st.party, r + 1) end
    if r == -1 then
      for _, b in ipairs(st.boxes or {}) do for k, x in pairs(b.mons or {}) do if x == m then b.mons[k] = nil end end end
    end
    if f then XR.say(f, ("NUZLOCKE: %s was already used.\n%s is set aside (kept in the record, not usable)."):format(XR.areaLabel(area), tostring(m.name))) end
  elseif v == "kept" then
    M.stats.nuzKept = M.stats.nuzKept + 1
    if f then XR.say(f, ("NUZLOCKE: %s is used by the gift %s."):format(XR.areaLabel(area), tostring(m.name))) end
  end
  return v
end

-- the whole 43.37 (s = the script host or a stand-in { state, f }); d = XdBattle.data or nil
function M.give(s, id, d, ctx)
  local st = s.state or {}
  if not M.GIFTS[id] then return nil end
  ctx = ctx or {}
  local cache = s.f and s.f.cache
  ctx.ids = ctx.ids or M.playerIds(st)
  ctx.name = ctx.name or M.playerName(st, cache)
  if ctx.nick == nil then
    local okI, I = pcall(require, "src.xd.XdGift1Import")
    local t = okI and I.load(cache)
    ctx.nick = t and t.nick or false
  end
  local okR, XR = pcall(require, "src.xd.XdRun")
  local rnd = okR and not XR.OFF and M.randomFor(XR.rm(st), d, id)
  if rnd then ctx.sp, ctx.moves = rnd.sp, rnd.moves; M.stats.random = M.stats.random + 1 end
  local m = M.member(id, d, ctx)
  if rnd and rnd.sp ~= M.GIFTS[id].sp then m.origSpecies = M.GIFTS[id].sp end
  local r = M.place(st, m)
  if r == -2 then return -2 end
  if m.shadow then -- the Shadow record: snagged, then PURIFIED (0x80152CA8, 0x801C8B2C)
    st.snags = st.snags or {}
    local rec = st.snags[m.shadow] or {}
    rec.snagged, rec.purified, rec.gift = true, true, id
    st.snags[m.shadow] = rec
  end
  M.stats.gifts = M.stats.gifts + 1
  pcall(M.runRules, s.f, st, m, r)
  st.dirty = true
  return r, m
end

-- 43.45 (pure over the player's ids / name): is the member the player's own (OT id + OT name)?
function M.isOwn(m, ids, name)
  if type(m) ~= "table" or not m.species then return 0 end
  local otName = m.otName or (type(m.gcx) == "table" and m.gcx.otName) or nil
  -- the port's own snags / catches carry no OT name (and an id copied from whatever trainer id the save had then):
  -- the player's. A member with an OT name (a gift from HORDEL / DUKING, a GC-imported trade) is checked as the game does.
  if otName == nil and m.otNameId == nil then return 1 end
  if m.otNameId ~= nil and otName == nil then return 0 end -- another trainer's gift whose name text was not at hand
  if name ~= nil and otName ~= name then return 0 end
  if m.otId ~= nil and ids and (m.otId ~= ids.tid or (m.otSid or ids.sid) ~= ids.sid) then return 0 end
  return 1
end

-- 43.69: clear party slot (0-based); 1 when a member was there
function M.remove(st, slot)
  local p = st and st.party
  if not (p and slot and slot >= 0 and p[slot + 1]) then return 0 end
  table.remove(p, slot + 1)
  M.hole = slot
  M.stats.removed = M.stats.removed + 1
  st.dirty = true
  return 1
end

function M.natives(s, nat)
  nat[43] = nat[43] or {}
  local function St() return s.state or {} end
  local o37 = nat[43][37]
  nat[43][37] = function(vm, th, n)
    local id = A(n, 1)
    if not M.GIFTS[id] then return o37 and o37(vm, th, n) or -2 end
    local d
    if s.f then local okX, XB = pcall(require, "src.xd.XdBattle"); if okX then local okD, dd = pcall(XB.data, s.f); if okD then d = dd end end end
    local r, m = M.give(s, id, d)
    log(s, ("43.37: gift %d -> %s (%s%s)"):format(id, tostring(r), tostring(m and m.name), m and m.shiny and ", shiny" or ""))
    return r or -2
  end
  nat[43][45] = function(_, _, n)
    local X8 = require("src.xd.Xd8Field")
    local m = X8.member(St().party, { v = A(n, 1) })
    local st = St()
    local r = M.isOwn(m, M.playerIds(st), M.playerName(st, s.f and s.f.cache))
    if r == 1 then M.stats.own = M.stats.own + 1 end
    log(s, ("43.45: member %d own %d"):format(A(n, 1), r))
    return r
  end
  nat[43][69] = function(_, _, n)
    local r = M.remove(St(), A(n, 1))
    log(s, ("43.69: slot %d cleared %d"):format(A(n, 1), r))
    return r
  end
  -- 0.148 (id): FROM CODE (class 0 table 0x8040BBD8, fn - 0x81; case 0x801BD78C) = 0x80107300 (id): the message's
  -- text, returned as a string value (type 8). The scripts only hand it to 40.28 (code 50 / 51: DUKING's "your
  -- [50] was traded for DUKING's [51]", M1_gym_B1 talk_117_obo). The port's 40.28 reads a message id's text
  -- itself (XdFieldScripts s:text), so the stand-in returns the id (the trade lines printed "0": not modelled).
  if M.MSG148 then
    nat[0] = nat[0] or {}
    if not nat[0][148] then nat[0][148] = function(_, _, n) M.stats.msg148 = (M.stats.msg148 or 0) + 1; return A(n, 1) end end
  end
  -- xdarr1: 59.22 (id, kind, arg) FROM CODE 0x8014BCC8 (record): the Shadow record's word 0 bits 14..16 = kind (3 bits),
  -- +0x11 = arg when kind is 1 (arg <= 6) / 2 / 3, else 0. The one call (S1_shop_1F talk_105_research1_m, after the
  -- ELEKID trade) is (81, 5, 0): the traded TOGEPI's record kind = 5. No script tests id 81 with 59.16 / 59.17; the port
  -- keeps it on an existing record only (rec22 / arg22, saved) - nothing reads it yet (the PDA / GC save export could).
  nat[59] = nat[59] or {}
  if not nat[59][22] then nat[59][22] = function(_, _, n) -- xdarr1
    local st = s.state
    local id, kind, arg = A(n, 1), A(n, 2), A(n, 3)
    local r = st and st.snags and st.snags[id]
    M.stats.n5922 = (M.stats.n5922 or 0) + 1
    if r then r.rec22 = kind % 8; r.arg22 = ((kind == 1 and arg <= 6) or kind == 2 or kind == 3) and arg or 0; st.dirty = true end
    return 0
  end end
end
M.MSG148 = os.getenv("XDGIFT1_MSG148") ~= "0" -- xdgift1: 0.148 stand-in (XDGIFT1_MSG148=0 = before: unmodelled, 0)

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if M.ON then pcall(M.natives, s, nat) end
    return nat
  end
end

return M
