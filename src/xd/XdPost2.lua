-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-2 (-- xdpost2): HOW A MISSED SHADOW POKeMON COMES BACK - FROM start.dol. No game data here.
-- Env XDPOST2=0: all of it off (the port as before).
--   * MISSED (0x80209998, at a battle's end, for every foe POKeMON with a Shadow record): its DDPK row's +0x00 byte is
--     not 0 (the "flags" byte: 0 on the six Cipher Lab rows 3-7 / 14, which the scripts re-field themselves) AND (the
--     row's +0x15 byte OR the player won, 0x801F2434) AND the record's state < 2 -> state 2 (0x8014B31C), the record
--     +0x20 = 0x80153130 (an order stamp), and fight line 20491 "<POKeMON> fled somewhere..." (0x500B; not when the
--     caller passes 0x17D7). Never in battle 349 (0x15D, ZANGOOSE's first: 0x80209888). State 3 = snagged, 4 = purified
--     (0x8014B2F4); a missed POKeMON snagged later is 3 as usual. PORT: st.snags[id].missed (Xd23Story.shadowState = 2).
--     FITTED: the cache has no DDPK +0x15, so only a won battle marks a miss; the order stamp is a counter.
--     xdcache35: cache 35 has +0x15 (row.miss) and +0x03 (row.used); a v34 cache keeps the fitted rules above.
--   * WHO BRINGS IT BACK: MIROR B. The list (0x801FBB80): ids 0..127 in state 2 whose row's flags byte and POKeMON are
--     not 0 (the sort 0x801FBA88 compares a boolean key, so the order stays the id order). The picker (0x801FB890):
--     each listed id is taken when rand % 100 > 80 - 20 / count, never twice, up to 100 passes, until MODE are taken
--     (and the foe's party has room: own + taken < MODE + 2 for the spot teams, one for the colosseum's).
--       - battle 115 (0x73, 0x801FB480): MIROR B. at a colosseum: the Colosseum deck's trainer 1 + r (field 31,
--         PYRITE) or 5 + r (field 33, REALGAM), r = rand % 4 (0x8020CA90), + 1 missed Shadow (mode 1).
--       - a battle of kind 16 (battle 423, the POKe SPOT's MIROR B.; 0x801FB67C): the Story deck's trainer 2 + 2v + c
--         (v = value 1500, c = rand % 2), + 1 missed Shadow, 2 when 7 or more are listed.
--     After either battle (0x80209834): values 1450 (level), 1452 (where), 1451 (time present) = 0.
--     FITTED: the colosseum's field (31 / 33) is taken from the room (M2_enter_1F = PYRITE, the rest REALGAM); the missed
--     POKeMON comes at its DDPK level with its Shadow moves (the record's own fields are not read).
--   * HIS ROUNDS (0x80295C0C, called first by the POKe SPOTs' walk tick 0x80294E1C, t = the tick count): while flag `on`
--     (1191) is set, `held` (1415) clear and a missed Shadow exists (0x8014BAB4): absent (value `where` 1452 = 0):
--     ticks += t; every `every` ticks a roll rand % `mod`: < `up` -> level + 1 (at max - 1: inside the story range
--     [740, 790] the level stays, else he APPEARS); < up + down -> level - 1. Present: inside the story range, or after
--     `stay` ticks, he leaves (16005 "The MIROR RADAR lost the signal..."). APPEAR (0x80295F78): a weighted pick of the
--     seven places; PYRITE needs flag 993 and the player not in room 113; REALGAM flags 2257 + 1004 and not room 59 (else
--     PYRITE's rule); a POKe SPOT must be empty (60.17 = 0) and not the player's room, else PYRITE's rule; PYRITE / REALGAM
--     failing -> a random empty POKe SPOT. Found: where = room, time = 0, flag `variant` (1764) = rand & 1, 16004 "Oh!
--     MIROR B. may have appeared!"; none: ticks = 0, level = max - 2. The esaba_* / M2_enter_1F / D4_tower_1F_1 scripts
--     then field him (their preprocess compares value 1452 with their room id).
--     The table is V35 CANDIDATE data (XdMiror35Import, xd_mirorb35.lua): without it the rounds do nothing.
--     xdcache35: in cache 35 (XdImport writes xd_mirorb35.lua); on a v34 cache there is no table and no stand-in - no rounds.
--   * 43.64 (0x801C265C -> 0x8014BFA8) = the count of in-use DDPK rows (+0x03 bit 7) - the port had the party count,
--     which made every "all snagged / all purified" test (Hexa, MIROR B.'s under_taker, complete_relive_all, ...) pass
--     early (MIROR B. stopped after his first spot battle). FITTED: a row counts when its +0x04 names a POKeMON.

local M = { ON = os.getenv("XDPOST2") ~= "0", stats = { missed = 0, appear = 0, leave = 0, rolls = 0, teams = 0, brought = 0 } }
M.BATTLE_COLO, M.KIND_SPOT, M.NO_MISS = 115, 16, 349
M.FLED = 20491
M.MSG_APPEAR, M.MSG_LEAVE = 16004, 16005
M.V_SPOT_TIER = 1500
M.COLO_DECK, M.STORY_DECK = 6, 1
M.PYRITE_ROOMS = { M2_enter_1F = true } -- FITTED: battle 115's field 31 room (the PYRITE COLOSSEUM)
M.FIELD42 = os.getenv("XDPOST3_FIELD") ~= "0" -- xdpost3: 42.23's battle field (31 PYRITE / 33 REALGAM) for battle 115
M.FIELD_PYRITE = 31 -- xdpost3: 42.23(31) in M2_enter_1F, 42.23(33) in D4_tower_1F_1 (colosiamu_battle_control)
M.FLAGS = { pyrite = 993, realgamA = 2257, realgamB = 1004 } -- 0x80296060 [r13 - 0x7644 +0x94], 0x8029613C 0x8D1 / [+0x190]
M.ROOM_NOT_PYRITE, M.ROOM_NOT_REALGAM = 113, 59 -- 0x71 / 0x3B
M.SPOT_ROOMS = { 90, 91, 92 } -- 0x802FAEA8
M.CFG = nil -- the xd_mirorb35 table (cache, a kit, or a test)

local function log(s, msg) if s and s.log then pcall(s.log, s, "xdpost2 " .. msg) end end
local function S() return require("src.xd.XdState") end

-- ---- the missed list ------------------------------------------------------------------------------
-- (pure) a Shadow id's port state: 4 purified, 3 snagged, 2 missed, 0 otherwise
function M.state(st, id)
  local okX, X23 = pcall(require, "src.xd.Xd23Story")
  local base = okX and X23.shadowState0 and X23.shadowState0(st, id) or (okX and X23.shadowState(st, id)) or 0
  if base >= 3 then return base end
  local r = st and st.snags and st.snags[id]
  return (r and r.missed) and 2 or base
end

-- (pure) 0x801FBB80: the listed ids (state 2, flags byte and POKeMON not 0), id order
function M.missedList(st, dark)
  local out = {}
  for id = 0, 127 do
    local row = dark and dark[id]
    if row and (row.flags or 0) ~= 0 and (row.mon or 0) ~= 0 and M.state(st, id) == 2 then out[#out + 1] = id end
  end
  return out
end

-- (pure) 0x801FB890: the ids taken from the list; rnd(n) -> 0 .. n - 1; own = the foe's own POKeMON, room = how many more fit
function M.pick(list, mode, rnd, own, room)
  local n = #list
  local got, seen = {}, {}
  if n == 0 or mode <= 0 then return got end
  local limit = room or mode
  local thr = 80 - 20 / n
  for _ = 1, 101 do
    for _, id in ipairs(list) do
      if not seen[id] and rnd(100) > thr then
        seen[id] = true
        got[#got + 1] = id
        if #got >= limit then return got end
      end
    end
    if #got >= mode or n < mode then break end
  end
  return got
end

-- (pure) 43.64: the in-use Shadow rows
function M.shadowTotal(dark)
  local n = 0
  for id = 0, 255 do
    local r = dark and dark[id]
    if r then
      if r.used ~= nil then -- xdcache35: cache 35 has the row's +0x03 byte - bit 7 = in use (FROM DATA, 0x8014BFA8)
        if r.used >= 0x80 then n = n + 1 end
      elseif (r.mon or 0) ~= 0 then n = n + 1 end -- xdcache35: v34 cache fallback (FITTED: +0x04 names a POKeMON)
    end
  end
  return n
end

-- (pure) does this battle mark a miss? (not 349, flags byte set, (won or the row's +0x15 byte), state < 2)
function M.marksMiss(st, id, row, battleId, won)
  if battleId == M.NO_MISS then return false end
  if not row or (row.flags or 0) == 0 then return false end
  if not won and (row.miss or 0) == 0 then return false end -- xdcache35: +0x15 (cache 35) marks a miss without a win; a v34 row has no .miss -> won only
  return M.state(st, id) < 2
end

-- ---- MIROR B.'s team -------------------------------------------------------------------------------
-- (pure) the trainer that replaces the row's: deck, index
function M.teamFor(battleId, kind, ctx, rnd)
  if battleId == M.BATTLE_COLO then
    local base = ctx.pyrite and 1 or 5
    return M.COLO_DECK, base + rnd(4), 1
  elseif kind == M.KIND_SPOT then
    local v = math.max(0, math.min(2, ctx.tier or 0))
    return M.STORY_DECK, 2 + 2 * v + rnd(2), (ctx.missed or 0) >= 7 and 2 or 1
  end
  return nil
end

-- a missed Shadow as a foe member (XdBattle.trainer's Shadow slot: the DDPK row's level, Shadow moves first)
function M.member(d, id)
  local XB = require("src.xd.XdBattle")
  local BA = require("src.colosseum.battle.BattleApp")
  XB.shadowOf(d, 1, -1)
  local sh = d.shadowBySlot and d.shadowBySlot[id]
  local deck = d.xd and d.xd.decks and d.xd.decks.Story
  local m = sh and deck and deck.mons and deck.mons[sh.row.mon]
  if not m then return nil end
  local mv = {}
  for _, x in ipairs(sh.row.moves or {}) do if x and x > 0 then mv[#mv + 1] = x end end
  for _, x in ipairs(m.moves or {}) do if x and x > 0 and #mv < 4 then mv[#mv + 1] = x end end
  return BA.src(d, m.sp, sh.row.lv or m.lv or 5, mv, { shadowId = id, shadow = true, heart = sh.row.gauge })
end

-- ---- MIROR B.'s rounds -----------------------------------------------------------------------------
-- (pure) in the story range where he neither appears nor stays
function M.inRange(cfg, story)
  return cfg.storyA and cfg.storyB and story >= cfg.storyA and story <= cfg.storyB or false
end

-- (pure) 0x80295F78: the room he appears in (0 = none). ctx = { rnd, flag(id), room (rid), spotBusy(k) }
function M.appearRoom(cfg, ctx)
  local total = 0
  for _, d in ipairs(cfg.dest) do total = total + (d.weight or 0) end
  if total <= 0 then return 0 end
  local r, acc, room = ctx.rnd(total), 0, 0
  for _, d in ipairs(cfg.dest) do acc = acc + (d.weight or 0); if r < acc then room = d.room; break end end
  local cur = ctx.room or 0
  local dests = cfg.dest
  local function pyriteOk() return ctx.flag(M.FLAGS.pyrite) and cur ~= M.ROOM_NOT_PYRITE end
  local function anySpot()
    local free = {}
    for k = 0, 2 do if not ctx.spotBusy(k) then free[#free + 1] = k end end
    if #free == 0 then return 0 end
    return M.SPOT_ROOMS[free[ctx.rnd(#free) + 1] + 1]
  end
  if room == dests[1].room then
    return pyriteOk() and room or anySpot()
  elseif room == dests[2].room then
    if ctx.flag(M.FLAGS.realgamA) and ctx.flag(M.FLAGS.realgamB) and cur ~= M.ROOM_NOT_REALGAM then return room end
    if pyriteOk() then return dests[1].room end
    return anySpot()
  end
  for k = 0, 2 do
    if room == dests[3 + k].room then
      if not ctx.spotBusy(k) and cur ~= room then return room end
      return pyriteOk() and dests[1].room or 0
    end
  end
  return 0
end

-- (pure-ish) 0x80295C0C on a state; ctx = { rnd, story, room, spotBusy(k), say(msgId), missedAny }
function M.step(st, cfg, t, ctx)
  local St = S()
  if not (st and cfg and cfg.dest) then return nil end
  if St.flag(st, cfg.on) == 0 or St.flag(st, cfg.held) ~= 0 or not ctx.missedAny then return nil end
  local story = ctx.story or 0
  if St.val(st, cfg.where) == 0 then
    local acc = St.val(st, cfg.ticks) + t
    local ev
    if acc >= cfg.every then
      M.stats.rolls = M.stats.rolls + 1
      local r = ctx.rnd(cfg.mod)
      if r < cfg.up then
        local lv = St.val(st, cfg.level) + 1
        if lv >= cfg.max - 1 then
          if M.inRange(cfg, story) then lv = lv - 1
          else
            local room = M.appearRoom(cfg, { rnd = ctx.rnd, room = ctx.room, spotBusy = ctx.spotBusy, flag = function(id) return St.flag(st, id) ~= 0 end })
            if room ~= 0 then
              St.setVal(st, cfg.where, room); St.setVal(st, cfg.time, 0); St.setFlag(st, cfg.variant, ctx.rnd(2) == 1)
              M.stats.appear = M.stats.appear + 1
              if ctx.say then ctx.say(M.MSG_APPEAR) end
              ev = "appear " .. room
            end
          end
        end
        St.setVal(st, cfg.level, lv)
      elseif r < cfg.up + cfg.down then
        local lv = St.val(st, cfg.level)
        St.setVal(st, cfg.level, lv > 0 and lv - 1 or 0)
      end
      acc = acc - cfg.every
    end
    St.setVal(st, cfg.ticks, acc)
    return ev
  end
  local leave = M.inRange(cfg, story)
  local tm = St.val(st, cfg.time) + t
  if not leave and tm >= cfg.stay then leave = true end
  if leave then
    St.setVal(st, cfg.where, 0); St.setVal(st, cfg.ticks, 0); St.setVal(st, cfg.level, 0); St.setVal(st, cfg.time, 0)
    M.stats.leave = M.stats.leave + 1
    if ctx.say then ctx.say(M.MSG_LEAVE) end
    return "leave"
  end
  St.setVal(st, cfg.time, tm)
  return nil
end

-- ---- install -----------------------------------------------------------------------------------------
local function darkOf(f)
  local XB = require("src.xd.XdBattle")
  local d = f and XB.data(f)
  return d, d and d.xd and d.xd.decks and d.xd.decks.DarkPokemon and d.xd.decks.DarkPokemon.shadow
end

local function cleanText(t) return ((t or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end

function M.say(f, id, vars)
  local okT, T = pcall(require, "src.xd.Xd20Menu")
  local txt = okT and T.sys(f, id)
  if not txt then
    local XB = require("src.xd.XdBattle")
    local d = XB.data(f)
    txt = d and d.fight and d.fight[id]
  end
  if not txt or not (f and f.events and f.events.say) then return false end
  txt = cleanText(txt)
  if vars and vars.name then txt = vars.name .. " " .. txt end
  pcall(f.events.say, f.events, { txt }, 3.0)
  return true
end

function M.loadCfg(f)
  if M.CFG == nil and not M._triedCfg and f and f.cache then
    M._triedCfg = true
    M.CFG = require("src.xd.XdMiror35Import").load(f.cache) or false
  end
  return M.CFG or nil
end

function M.install(XS)
  if M._done then return end
  M._done = true
  -- 43.64 (natives installed after Xd20Story's)
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if M.ON then
      nat[43] = nat[43] or {}
      nat[43][64] = function() local _, dark = darkOf(s.f); return dark and M.shadowTotal(dark) or 0 end
      -- xdpost3: 42.23 (field) before the knockout's battles (M2_enter_1F colosiamu_battle_control 42.23(31), D4_tower_1F_1
      -- 42.23(33)): the battle field the next battle is fought on. Unported before: battle 115 (MIROR B.) at REALGAM was
      -- fought on its row's PYRITE COLOSSEUM stage (banner "PYRITE COLOSSEUM", run x3e). Kept on the scripts object; read
      -- by the battle 115 / kind 16 wrapper below only. XDPOST3_FIELD=0 = before.
      if M.FIELD42 then
        nat[42] = nat[42] or {}
        local o23 = nat[42][23]
        nat[42][23] = function(vm, th, n)
          local v = n and n.top and n.top(1)
          s.field42 = v and tonumber(v.v) or nil
          log(s, "42.23 battle field " .. tostring(s.field42))
          return o23 and o23(vm, th, n) or 0
        end
      end
    end
    return nat
  end
  -- Xd23Story's shadowState: + 2 = missed
  local okX, X23 = pcall(require, "src.xd.Xd23Story")
  if okX and X23.shadowState and not X23.shadowState0 then
    X23.shadowState0 = X23.shadowState
    X23.shadowState = function(st, id)
      local v = X23.shadowState0(st, id)
      if M.ON and v < 3 and st and st.snags and st.snags[id] and st.snags[id].missed then return 2 end
      return v
    end
  end
  local XB = require("src.xd.XdBattle")
  -- MIROR B.'s team (outermost XB.new)
  local oNew = XB.new
  XB.new = function(f, id, opts)
    if not M.ON then return oNew(f, id, opts) end
    local d, dark = darkOf(f)
    local row = d and d.xd and d.xd.battles and d.xd.battles[id]
    local st = f and f.scripts and f.scripts.state
    if not (row and st and dark) or (id ~= M.BATTLE_COLO and row.kind ~= M.KIND_SPOT) or (opts and opts.wild) then return oNew(f, id, opts) end
    local list = M.missedList(st, dark)
    local rnd = function(n) return math.random(0, math.max(1, n) - 1) end
    local arch = f.rec and f.rec.archive
    local fld = M.FIELD42 and id == M.BATTLE_COLO and f.scripts and f.scripts.field42 or nil -- xdpost3: 42.23's field (nil = not called)
    local pyr = arch and M.PYRITE_ROOMS[arch]
    if fld then pyr = fld == M.FIELD_PYRITE end -- xdpost3: the field decides (0x801FB480 reads the battle's field), the room rule is the fallback
    local deckNo, idx, mode = M.teamFor(id, row.kind, { pyrite = pyr, tier = S().val(st, M.V_SPOT_TIER), missed = #list }, rnd)
    local oT = XB.trainer
    XB.trainer = function(dd, dn, ix)
      local out = oT(dd, deckNo or dn, idx or ix)
      if out and out.party then
        local own = #out.party
        local room = id == M.BATTLE_COLO and 1 or math.max(0, (mode or 1) + 2 - own)
        for _, sid in ipairs(M.pick(list, mode or 1, rnd, own, room)) do
          local mm = M.member(dd, sid)
          if mm and #out.party < 6 then out.party[#out.party + 1] = mm; M.stats.brought = M.stats.brought + 1 end
        end
      end
      return out
    end
    local oField = row.field
    local dd0 = d and d.b18 and d.b18.fields
    if fld and dd0 and dd0[fld] and dd0[fld].archive then row.field = fld end -- xdpost3: the stage of 42.23's field for this battle only (restored below)
    local ok, b, why = pcall(oNew, f, id, opts)
    row.field = oField
    if fld then f.scripts.field42 = nil; log(f.scripts, ("battle %d on field %d (42.23)"):format(id, fld)) end
    XB.trainer = oT
    M.stats.teams = M.stats.teams + 1
    if f.scripts then log(f.scripts, ("battle %d: MIROR B. deck %s trainer %s, %d missed listed"):format(id, tostring(deckNo), tostring(idx), #list)) end
    if not ok then error(b, 0) end
    return b, why
  end
  -- the battle's end (outermost XB.start): misses, MIROR B. gone
  local oStart = XB.start
  XB.start = function(scripts, id, done)
    return oStart(scripts, id, function(result)
      if M.ON then pcall(M.afterBattle, scripts, id, result) end
      return done(result)
    end)
  end
  -- his rounds: on the POKe SPOTs' walk tick
  local okP, SP = pcall(require, "src.xd.Xd35Spot")
  if okP and SP.tick and not SP._xdpost2 then
    SP._xdpost2 = true
    local oStep, oTick = SP.step, SP.tick
    SP.step = function(s, dt) M._s = s; return oStep(s, dt) end
    SP.tick = function(st, T, t, ctx)
      if M.ON then pcall(M.tickFor, M._s, st, t) end
      return oTick(st, T, t, ctx)
    end
  end
end

function M.tickFor(s, st, t)
  local f = s and s.f
  local cfg = M.loadCfg(f)
  if not cfg then return end
  local _, dark = darkOf(f)
  local SP = require("src.xd.Xd35Spot")
  local ev = M.step(st, cfg, t, {
    rnd = function(n) return math.random(0, math.max(1, n) - 1) end,
    story = S().val(st, 964), room = s.rec and s.rec.field and s.rec.field.rid or 0,
    spotBusy = function(k) return (SP.spot(st, k).species or 0) ~= 0 end,
    say = function(id)
      if id == M.MSG_APPEAR then pcall(function() require("src.xd.XdNat12").openFor(s, 3.0) end) end -- xdnat12: 0x80296410 / 0x8029667C open window 0xC1 around 16004 (the say's 3 s)
      M.say(f, id)
    end,
    missedAny = dark and #M.missedList(st, dark) > 0,
  })
  if ev then log(s, "MIROR B. " .. ev) end
end

function M.afterBattle(scripts, id, result)
  local st = scripts and scripts.state
  local f = scripts and scripts.f
  local b = f and f._xd6LastBattle
  if not (st and b and b.id == id) then return end
  local row = b.xdBattle
  local St = S()
  if id == M.BATTLE_COLO or (row and row.kind == M.KIND_SPOT) then
    St.setVal(st, 1450, 0); St.setVal(st, 1452, 0); St.setVal(st, 1451, 0) -- 0x8020985C: level, where, time
  end
  local _, dark = darkOf(f)
  local XB = require("src.xd.XdBattle")
  local won = result == XB.WON
  for _, m in ipairs(b.b and b.b.sides[2].party or {}) do
    local sid = m.shadowId
    if sid and not m.caught and M.marksMiss(st, sid, dark and dark[sid], id, won) then
      st.snags = st.snags or {}
      local r = st.snags[sid] or { species = m.species, level = m.level }
      r.seen, r.missed = true, true
      M._order = (M._order or 0) + 1
      r.missedAt = (st.vals and st.vals[964] or 0) * 1000 + M._order
      st.snags[sid] = r
      st.dirty = true
      M.stats.missed = M.stats.missed + 1
      log(scripts, ("Shadow %d missed (battle %d): fled somewhere"):format(sid, id))
      local name = m.name or (m.src and m.src.name)
      M.say(f, M.FLED, { name = name and tostring(name):gsub("[%z\1-\31]", "") or nil })
    end
  end
end

return M
