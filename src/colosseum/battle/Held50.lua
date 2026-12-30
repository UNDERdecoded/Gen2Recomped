-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- HELD ITEMS IN BATTLE (round 50, user: "Fix held items."). No love.* here (the rules part).
--
-- FROM THE GAME'S CODE (start.dol, USA addresses):
--   * a battler's held item / hold effect / parameter: 0x802040E8 / 0x80203FE4 / 0x80203EDC (none
--     while the battler's status 0x3D blocks it). The item row's field 7 (0x80142CF4 -> 0x80143F6C:
--     u16 at +0x0A) is the HOLD EFFECT, field 10 (u32 at +0x18) the PARAMETER; the port has both in
--     the cache already (Items26 hold[row], the item rows' `v`). The effect numbers are Gen 3's
--     (Ruby / Sapphire): 1 RESTORE_HP .. 66 STICK. (0x80122FF4 returns 99 for QUICK CLAW / KING'S ROCK
--     while the debug byte r13-0x65A0 is set: a test switch, not ported.)
--   * 0x8022BE2C = the "normal" item check (Gen 3's ITEMEFFECT_NORMAL): a jump table over effects
--     0..0x2B (0x8039A3C8): RESTORE_HP (HP <= max / 2 -> + param, capped), CURE_PAR / SLP / PSN / BRN /
--     FRZ, RESTORE_PP (the first move at 0 PP, + param), CURE_CONFUSION, CURE_STATUS (Lum: one problem
--     names it, more "normalized"), the five flavour berries (HP <= max / 2 -> max / param; a nature that
--     dislikes the flavour (0x80201400 -> -1) is confused), ATTACK_UP .. SP_DEFENSE_UP (HP <= max /
--     param, stage < 12, +1), CRITICAL_UP (Lansat), RANDOM_STAT_UP (Starf, +2), RESTORE_STATS (White
--     Herb), CURE_ATTRACT (Mental Herb), LEFTOVERS (max / 16 at the end of the turn). The HP test
--     0x80122BC0 is HP <= max / n (unsigned compare), 0x80122B50 max / n (at least 1).
--   * 0x8022BB84 (after a hit): KING'S ROCK (random % 100 < param on a move that King's Rock affects,
--     the target flinches) and SHELL BELL (damage dealt / param back, not on itself).
--   * 0x8021AC1C / 0x802271E0: FOCUS BAND (random % 100 < param: the hit leaves 1 HP, line 30396).
--   * 0x802284B0: EVASION_UP (BrightPowder / Lax Incense) - accuracy x (100 - param) / 100.
--   * 0x80211170: the critical stage: SCOPE LENS +1, LUCKY PUNCH on species 0x71 +2, STICK on 0x53 +2,
--     the Lansat flag +2, a high-critical move +1; chances 1/16, 1/8, 1/4, 1/3, 1/2.
--   * 0x80232110 (the damage's stats): the type-boost table 0x80279ED0 (17 pairs hold effect -> type,
--     the attacking stat x (100 + param) / 100 by the move type's category), CHOICE BAND attack x1.5,
--     SOUL DEW sp. atk / sp. def x1.5 (species 0x197 / 0x198), DEEPSEA TOOTH sp. atk x2 / SCALE sp. def
--     x2 (0x175), LIGHT BALL sp. atk x2 (Pikachu), METAL POWDER defense x2 (Ditto), THICK CLUB attack
--     x2 (Cubone / Marowak).
--   * 0x8021FAD4 (the move pick): CHOICE BAND locks the first move (line 30395 for another).
--   * 0x8022D084 (a POKeMON enters): DOUBLE_PRIZE (Prize26) and RESTORE_STATS (White Herb).
--   * 0x802232F4 (EXP): EXP. SHARE (half the EXP split over the holders), LUCKY EGG x1.5.
--   * the lines (fight table): 30383-30394, 30396, 30252, 30198 + 30454-30458, 30199, 30395.
--   * the picture: the berry / item sequence wzx_kinomi_status on the holder (Gen 3's ITEM_EFFECT
--     animation) before the line, as the game's item scripts play it.
-- RECONSTRUCTED: which moves King's Rock affects (the move rows' flag byte is not in the cache: plain
-- damaging moves), the turn-order roll of QUICK CLAW (one roll per POKeMON per turn), MACHO BRACE
-- halving speed (Gen 3), where the "after a hit" check runs (after every action, every battler);
-- consumed items stay consumed after the battle (Gen 3: the party's held item is written when used).

local M = {}
M.OFF = false
M.H = { RESTORE_HP = 1, CURE_PAR = 2, CURE_SLP = 3, CURE_PSN = 4, CURE_BRN = 5, CURE_FRZ = 6, RESTORE_PP = 7,
  CURE_CONFUSION = 8, CURE_STATUS = 9, CONFUSE_SPICY = 10, CONFUSE_SOUR = 14, ATTACK_UP = 15, SP_DEFENSE_UP = 19,
  CRITICAL_UP = 20, RANDOM_STAT_UP = 21, EVASION_UP = 22, RESTORE_STATS = 23, MACHO_BRACE = 24, EXP_SHARE = 25,
  QUICK_CLAW = 26, CURE_ATTRACT = 28, CHOICE_BAND = 29, FLINCH = 30, DOUBLE_PRIZE = 32, SOUL_DEW = 34,
  DEEP_SEA_TOOTH = 35, DEEP_SEA_SCALE = 36, CAN_ALWAYS_RUN = 37, PREVENT_EVOLVE = 38, FOCUS_BAND = 39, LUCKY_EGG = 40,
  SCOPE_LENS = 41, LEFTOVERS = 43, LIGHT_BALL = 45, SHELL_BELL = 62, LUCKY_PUNCH = 63, METAL_POWDER = 64,
  THICK_CLUB = 65, STICK = 66 }
local H = M.H
-- 0x80279ED0: hold effect -> type
M.TYPE_BOOST = { [0x1F] = 6, [0x2A] = 8, [0x2E] = 4, [0x2F] = 5, [0x30] = 12, [0x31] = 17, [0x32] = 1, [0x33] = 13,
  [0x34] = 11, [0x35] = 2, [0x36] = 3, [0x37] = 15, [0x38] = 7, [0x39] = 14, [0x3A] = 10, [0x3B] = 16, [0x3C] = 0 }
M.SPECIES = { CHANSEY = 0x71, FARFETCHD = 0x53, CLAMPERL = 0x175, LATIAS = 0x197, LATIOS = 0x198, PIKACHU = 25,
  DITTO = 132, CUBONE = 104, MAROWAK = 105 }
M.CRIT = { 16, 8, 4, 3, 2 }
M.TEXT = { CURE = { par = 30383, psn = 30384, brn = 30385, frz = 30386, slp = 30387, conf = 30388 },
  CURED_ONE = 30389, NORMALIZED = 30390, HEALTH = 30391, PP = 30392, STATUS = 30393, LITTLE = 30394,
  ONLY = 30395, HUNG = 30396, STAT = 30252, SHARPLY = 30246, ROSE = 30247, FLAVOR = 30198, FLAVOR_WORD = 30454,
  CONFUSED = 30062, PUMPED = 30199 }
M.STATUS_WORD = { slp = 30418, psn = 30419, brn = 30420, par = 30421, frz = 30422, conf = 30423, love = 30424 }
M.SEQ = "wzx_kinomi_status"
M.STAT_OF = { [15] = "atk", [16] = "def", [17] = "spe", [18] = "spa", [19] = "spd" }
M.stats = { used = 0, consumed = 0, healed = 0, cured = 0, raised = 0, focus = 0, flinch = 0, shell = 0, quick = 0,
  boosted = 0, crit = 0, evade = 0, locked = 0, exp = 0, fx = 0, byEffect = {} }

-- ---- the item rows (the battle's own lookup; tests set b._held50 directly) -----------------------
-- b._held50 = { info = function(id) -> hold, param end, name = function(id) -> string }
local function info(b, id)
  if not (b and id and id > 0) then return 0, 0 end
  local L = b._held50 or M.lookup
  if not L then return 0, 0 end
  local h, p = L.info(id)
  return h or 0, p or 0
end
local function nameOf(b, id)
  local L = b and b._held50 or M.lookup
  return L and L.name and L.name(id) or ("ITEM " .. tostring(id))
end

function M.held(m)
  if not m then return 0 end
  if m.item ~= nil then return (type(m.item) == "number" and m.item) or 0 end
  local s = m.src
  local id = s and (s.item or (s.member and s.member.item))
  return type(id) == "number" and id or 0
end

function M.effect(b, m)
  local id = M.held(m)
  if id <= 0 then return 0, 0, 0 end
  local h, p = info(b, id)
  return h, p, id
end

-- the item is used up: gone from the battler and from the party member it came from
function M.consume(b, m)
  local id = M.held(m)
  m.item = 0
  m.usedItem50 = id
  local mem = m.src and m.src.member
  if mem and mem.item == id and not (b and b.noWriteBack50) then mem.item = 0 end
  M.stats.consumed = M.stats.consumed + 1
end

local function count(h)
  M.stats.used = M.stats.used + 1
  M.stats.byEffect[h] = (M.stats.byEffect[h] or 0) + 1
end

local function show(ev, m, id)
  ev[#ev + 1] = { t = "held50", mon = m, item = id, seq = M.SEQ }
end

local function heal(R, m, n, ev)
  local from = m.hp
  m.hp = math.min(m.max, m.hp + n)
  if m.hp ~= from then ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp } end
  M.stats.healed = M.stats.healed + (m.hp - from)
end

-- pure: HP <= max / n (0x80122BC0)
function M.atOrBelow(m, n)
  if not n or n <= 0 then return false end
  return m.hp <= math.floor(m.max / n)
end

-- the "normal" check (0x8022BE2C) for one battler; endTurn = the end-of-turn pass (LEFTOVERS, pinch berries)
function M.normal(R, b, m, ev, endTurn)
  if M.OFF or not (m and R.alive(m)) then return false end
  local h, p, id = M.effect(b, m)
  if h == 0 then return false end
  local nm = nameOf(b, id)
  local function line(msg, vars) vars = vars or {}; vars[0x1E] = vars[0x1E] or m; vars[0x29] = vars[0x29] or nm; ev[#ev + 1] = { t = "msg", id = msg, vars = vars } end
  if h == H.RESTORE_HP then
    if M.atOrBelow(m, 2) and m.hp < m.max then
      show(ev, m, id); line(M.TEXT.HEALTH); heal(R, m, p, ev); M.consume(b, m); count(h); return true
    end
  elseif h >= H.CURE_PAR and h <= H.CURE_FRZ then
    local want = ({ [2] = "par", [3] = "slp", [4] = "psn", [5] = "brn", [6] = "frz" })[h]
    if m.status == want then
      m.status, m.sleep = nil, nil
      show(ev, m, id); line(M.TEXT.CURE[want]); ev[#ev + 1] = { t = "status", mon = m }
      M.consume(b, m); count(h); M.stats.cured = M.stats.cured + 1; return true
    end
  elseif h == H.RESTORE_PP then
    for _, slot in ipairs(m.moves or {}) do
      if slot.pp == 0 and (slot.max or 0) > 0 then
        slot.pp = math.min(slot.max, p)
        show(ev, m, id); line(M.TEXT.PP, { [0x0D] = { move = slot.id } }); M.consume(b, m); count(h); return true
      end
    end
  elseif h == H.CURE_CONFUSION then
    if m.confused then
      m.confused = nil
      show(ev, m, id); line(M.TEXT.CURE.conf); M.consume(b, m); count(h); M.stats.cured = M.stats.cured + 1; return true
    end
  elseif h == H.CURE_STATUS then
    local list = {}
    if m.status then list[#list + 1] = m.status end
    if m.confused then list[#list + 1] = "conf" end
    if #list > 0 then
      m.status, m.sleep, m.confused = nil, nil, nil
      show(ev, m, id)
      if #list == 1 then line(M.TEXT.CURED_ONE, { [0x0D] = { msg = M.STATUS_WORD[list[1]] } }) else line(M.TEXT.NORMALIZED) end
      ev[#ev + 1] = { t = "status", mon = m }
      M.consume(b, m); count(h); M.stats.cured = M.stats.cured + 1; return true
    end
  elseif h >= H.CONFUSE_SPICY and h <= H.CONFUSE_SOUR then
    if M.atOrBelow(m, 2) and m.hp < m.max then
      local n = math.max(1, math.floor(m.max / math.max(1, p)))
      show(ev, m, id); line(M.TEXT.HEALTH); heal(R, m, n, ev)
      local flavor = h - H.CONFUSE_SPICY
      if M.dislikes(m, flavor) then
        line(M.TEXT.FLAVOR, { [0x0D] = { msg = M.TEXT.FLAVOR_WORD + flavor } })
        if not m.confused then m.confused = 2 + b.rand(4); ev[#ev + 1] = { t = "msg", id = M.TEXT.CONFUSED, vars = { [0x12] = m } } end
      end
      M.consume(b, m); count(h); return true
    end
  elseif h >= H.ATTACK_UP and h <= H.SP_DEFENSE_UP then
    local st = M.STAT_OF[h]
    if endTurn and M.atOrBelow(m, p) and (m.stages[st] or 0) < 6 then
      m.stages[st] = m.stages[st] + 1
      show(ev, m, id)
      ev[#ev + 1] = { t = "stat", mon = m, stat = st, n = 1 }
      line(M.TEXT.STAT, { [0x0D] = R.STAGE_NAME[st], [0x0E] = "", [0x41] = { msg = M.TEXT.ROSE } })
      M.consume(b, m); count(h); M.stats.raised = M.stats.raised + 1; return true
    end
  elseif h == H.CRITICAL_UP then
    if endTurn and M.atOrBelow(m, p) and not m.pumped50 then
      m.pumped50 = true
      show(ev, m, id); line(M.TEXT.PUMPED); M.consume(b, m); count(h); return true
    end
  elseif h == H.RANDOM_STAT_UP then
    if endTurn and M.atOrBelow(m, p) then
      local open = {}
      for _, st in ipairs({ "atk", "def", "spe", "spa", "spd" }) do if (m.stages[st] or 0) < 6 then open[#open + 1] = st end end
      if #open > 0 then
        local st = open[b.rand(#open) + 1]
        m.stages[st] = math.min(6, m.stages[st] + 2)
        show(ev, m, id)
        ev[#ev + 1] = { t = "stat", mon = m, stat = st, n = 2 }
        line(M.TEXT.STAT, { [0x0D] = R.STAGE_NAME[st], [0x0E] = { msg = M.TEXT.SHARPLY }, [0x41] = { msg = M.TEXT.ROSE } })
        M.consume(b, m); count(h); M.stats.raised = M.stats.raised + 1; return true
      end
    end
  elseif h == H.RESTORE_STATS then
    if M.whiteHerb(m) then show(ev, m, id); line(M.TEXT.STATUS); M.consume(b, m); count(h); return true end
  elseif h == H.CURE_ATTRACT then
    if m.infatuated then m.infatuated = nil; show(ev, m, id); line(M.TEXT.CURED_ONE, { [0x0D] = { msg = M.STATUS_WORD.love } }); M.consume(b, m); count(h); return true end
  elseif h == H.LEFTOVERS then
    if endTurn and m.hp < m.max then
      show(ev, m, id); line(M.TEXT.LITTLE); heal(R, m, math.max(1, math.floor(m.max / 16)), ev); count(h); return true
    end
  end
  return false
end

-- White Herb: every lowered stage back to 0; true when any was
function M.whiteHerb(m)
  local any = false
  for k, v in pairs(m.stages or {}) do if v < 0 then m.stages[k] = 0; any = true end end
  return any
end

-- the nature's flavour relation (0x80201400 -> 0x80120D6C): -1 = dislikes. Gen 3's nature table: the
-- nature's lowered stat (id % 5: atk spicy, def sour, spe sweet, spa dry, spd bitter) is the disliked
-- flavour; neutral natures (id / 5 == id % 5) dislike none. Flavours here: 0 spicy 1 dry 2 sweet 3 bitter 4 sour.
M.FLAVOR_OF_STAT = { [0] = 0, [1] = 4, [2] = 2, [3] = 1, [4] = 3 }
function M.dislikes(m, flavor)
  local n = m.nature or (m.src and m.src.nature)
  if type(n) ~= "number" or n < 0 or n >= 25 then return false end
  local up, down = math.floor(n / 5), n % 5
  if up == down then return false end
  return M.FLAVOR_OF_STAT[down] == flavor
end

-- ---- stat multipliers (0x80232110) -----------------------------------------------------------------
-- returns a table of temporary changes { {mon, stat, value} } already applied
function M.applyStats(R, b, att, def, mv)
  local undo = {}
  local function set(m, k, v) undo[#undo + 1] = { m, k, m.stats[k] }; m.stats[k] = v end
  local cat = R.category(b, mv)
  local ak, dk = cat == R.SPECIAL and "spa" or "atk", cat == R.SPECIAL and "spd" or "def"
  local h, p = M.effect(b, att)
  local sp = att.species
  if M.TYPE_BOOST[h] and M.TYPE_BOOST[h] == mv.type then set(att, ak, math.floor(att.stats[ak] * (100 + p) / 100)); if M.acting then M.stats.boosted = M.stats.boosted + 1; count(h) end end
  if h == H.CHOICE_BAND and ak == "atk" then set(att, "atk", math.floor(att.stats.atk * 150 / 100)); if M.acting then M.stats.boosted = M.stats.boosted + 1; count(h) end end
  if h == H.SOUL_DEW and ak == "spa" and (sp == M.SPECIES.LATIAS or sp == M.SPECIES.LATIOS) then set(att, "spa", math.floor(att.stats.spa * 150 / 100)) end
  if h == H.DEEP_SEA_TOOTH and ak == "spa" and sp == M.SPECIES.CLAMPERL then set(att, "spa", att.stats.spa * 2) end
  if h == H.LIGHT_BALL and ak == "spa" and sp == M.SPECIES.PIKACHU then set(att, "spa", att.stats.spa * 2) end
  if h == H.THICK_CLUB and ak == "atk" and (sp == M.SPECIES.CUBONE or sp == M.SPECIES.MAROWAK) then set(att, "atk", att.stats.atk * 2) end
  local dh = M.effect(b, def)
  local ds = def.species
  if def ~= att then
    if dh == H.SOUL_DEW and dk == "spd" and (ds == M.SPECIES.LATIAS or ds == M.SPECIES.LATIOS) then set(def, "spd", math.floor(def.stats.spd * 150 / 100)) end
    if dh == H.DEEP_SEA_SCALE and dk == "spd" and ds == M.SPECIES.CLAMPERL then set(def, "spd", def.stats.spd * 2) end
    if dh == H.METAL_POWDER and dk == "def" and ds == M.SPECIES.DITTO then set(def, "def", def.stats.def * 2) end
  end
  return undo
end
local function undoStats(undo) for i = #undo, 1, -1 do local u = undo[i]; u[1].stats[u[2]] = u[3] end end

-- the critical stage (0x80211170)
function M.critStage(b, att, mv)
  local h = M.effect(b, att)
  local s = 0
  if mv and mv.effect == 43 then s = s + 1 end
  if att.pumped50 then s = s + 2 end
  if h == H.SCOPE_LENS then s = s + 1 end
  if h == H.LUCKY_PUNCH and att.species == M.SPECIES.CHANSEY then s = s + 2 end
  if h == H.STICK and att.species == M.SPECIES.FARFETCHD then s = s + 2 end
  return math.min(#M.CRIT - 1, s)
end

-- ---- the rules' seams -----------------------------------------------------------------------------
function M.wrapRules(R)
  R = R or require("src.colosseum.battle.BattleRules")
  if R._held50 then return R end
  R._held50 = true
  local oDamage, oHits, oSpeed, oTurn, oAct, oHurt, oNewMon, oEnd = R.damage, R.hits, R.speed, R.turn, R.act, R.hurt, R.newMon, R.weatherEndTurn
  R.newMon = function(src, data, ...)
    local m = oNewMon(src, data, ...)
    if m and src then
      local id = src.item or (src.member and src.member.item)
      if type(id) == "number" and id > 0 then m.item = id end
    end
    return m
  end
  R.damage = function(b, att, def, mv, o, ...)
    if M.OFF or not (att and def and mv) or (mv.power or 0) == 0 or not att.stats then return oDamage(b, att, def, mv, o, ...) end
    o = o or {}
    -- the item / Lansat part of the critical stage: rolled again when it changes the chance
    if o.crit ~= nil and o.roll == nil then
      local stage = M.critStage(b, att, mv)
      local base = (mv.effect == 43) and 1 or 0
      if stage ~= base then local c = b.rand(M.CRIT[stage + 1]) == 0; if c ~= o.crit then M.stats.crit = M.stats.crit + 1 end; if M.acting then local hc = M.effect(b, att); if hc ~= 0 then count(hc) end end; o = setmetatable({ crit = c }, { __index = o }) end
    end
    local undo = M.applyStats(R, b, att, def, mv)
    local r = { pcall(oDamage, b, att, def, mv, o, ...) }
    undoStats(undo)
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
  R.hits = function(b, att, def, mv, ...)
    if M.OFF or not (def and mv) or def == att or (mv.acc or 0) == 0 then return oHits(b, att, def, mv, ...) end
    local h, p = M.effect(b, def)
    if h == H.EVASION_UP and p > 0 then
      local c = {}
      for k, v in pairs(mv) do c[k] = v end
      c.acc = mv.acc * (100 - p) / 100
      M.stats.evade = M.stats.evade + 1
      count(h)
      return oHits(b, att, def, c, ...)
    end
    return oHits(b, att, def, mv, ...)
  end
  R.speed = function(m, ...)
    local s = oSpeed(m, ...)
    if M.OFF or not m then return s end
    local b = M.cur
    local h = b and M.effect(b, m) or 0
    if h == H.MACHO_BRACE then s = s / 2 end
    if m.quick50 then s = s + 1e7 end
    return s
  end
  R.hurt = function(b, m, d, ev, later, ...)
    if not M.OFF and M.acting and m and R.alive(m) and m ~= M.acting.mon and d >= m.hp then
      local h, p, id = M.effect(b, m)
      if h == H.FOCUS_BAND and b.rand(100) < p then
        d = m.hp - 1
        M.focus = M.focus or {}
        M.focus[#M.focus + 1] = { m = m, id = id }
        M.stats.focus = M.stats.focus + 1
        count(h)
      end
    end
    local before = m and m.hp or 0
    local r = oHurt(b, m, d, ev, later, ...)
    if M.acting and m and m ~= M.acting.mon then M.acting.dealt = M.acting.dealt + math.max(0, before - m.hp) end
    if M.focus and #M.focus > 0 then
      for _, f in ipairs(M.focus) do ev[#ev + 1] = { t = "msg", id = M.TEXT.HUNG, vars = { [0x10] = f.m, [0x29] = nameOf(b, f.id) } } end
      M.focus = nil
    end
    return r
  end
  R.act = function(b, a, ev, say, ...)
    if M.OFF then return oAct(b, a, ev, say, ...) end
    local m = a.mon
    -- CHOICE BAND: the first move picked is the only one (0x8021FAD4)
    local h, _, id = M.effect(b, m)
    if h == H.CHOICE_BAND and a.move and a.move > 0 then
      local lock = m.choice50
      if lock and lock ~= a.move and m.moves[lock] and m.moves[lock].pp > 0 then
        ev[#ev + 1] = { t = "msg", id = M.TEXT.ONLY, vars = { [0x29] = nameOf(b, id), [0x28] = { move = m.moves[lock].id } } }
        a.move = lock
        a.mv = b.data.moves[m.moves[lock].id] or a.mv
        M.stats.locked = M.stats.locked + 1
        count(h)
      elseif not lock then m.choice50 = a.move end
    end
    local prev = M.acting
    M.acting = { mon = m, dealt = 0 }
    local n0 = #ev
    local ok, err = pcall(oAct, b, a, ev, say, ...)
    local info = M.acting
    M.acting = prev
    if not ok then error(err, 0) end
    pcall(M.afterAct, R, b, a, ev, info, n0)
  end
  R.turn = function(b, actions, ...)
    local prevB = M.cur
    M.cur = b
    -- QUICK CLAW: rolled for each holder this turn (RECONSTRUCTED: one roll per POKeMON)
    for _, a in ipairs(actions or {}) do
      local m = a.mon
      if m then
        m.quick50 = nil
        local h, p = M.effect(b, m)
        if h == H.QUICK_CLAW and b.rand(100) < p then m.quick50 = true; M.stats.quick = M.stats.quick + 1; count(h) end
      end
    end
    local ok, ev = pcall(oTurn, b, actions, ...)
    for _, a in ipairs(actions or {}) do if a.mon then a.mon.quick50 = nil end end
    M.cur = prevB
    if not ok then error(ev, 0) end
    -- after the poison / burn: the berries once more (Gen 3's second end-of-turn item pass)
    if not b.over then
      local add = {}
      for k = 1, 2 do for _, m in ipairs(b.sides[k].active) do pcall(M.normal, R, b, m, add, false) end end
      if #add > 0 then
        local at = #ev + 1
        for i, e in ipairs(ev) do if e.t == "switch" or e.t == "end" then at = i; break end end
        for j, e in ipairs(add) do table.insert(ev, at + j - 1, e) end
      end
    end
    return ev
  end
  -- the end of the turn, before poison / burn (Gen 3's ENDTURN_ITEMS1): LEFTOVERS and the pinch berries
  R.weatherEndTurn = function(b, ev, say, ...)
    if oEnd then oEnd(b, ev, say, ...) end
    if M.OFF then return end
    for k = 1, 2 do for _, m in ipairs(b.sides[k].active) do pcall(M.normal, R, b, m, ev, true) end end
  end
  return R
end

-- after one action: KING'S ROCK, SHELL BELL (0x8022BB84), then every battler's berries (after the hit)
function M.afterAct(R, b, a, ev, info, n0)
  local m = a.mon
  local mv = a.mv or {}
  local h, p, id = M.effect(b, m)
  local damaging = (mv.power or 0) > 0 and (info.dealt or 0) > 0
  if damaging and R.alive(m) then
    if h == H.FLINCH and M.kingsRock(mv, a.mon and a.mon.moves and a.mon.moves[a.move] and a.mon.moves[a.move].id) and b.rand(100) < p then -- r51: the move's own byte (Round51Import)
      -- the targets hit this action flinch if they have not moved yet
      for i = n0 + 1, #ev do
        local e = ev[i]
        if e.t == "hp" and e.mon ~= m and R.alive(e.mon) and e.to < e.from then e.mon.flinch = true end
      end
      M.stats.flinch = M.stats.flinch + 1
      count(h)
    elseif h == H.SHELL_BELL and p > 0 and m.hp < m.max then
      local n = math.max(1, math.floor(info.dealt / p))
      show(ev, m, id)
      ev[#ev + 1] = { t = "msg", id = M.TEXT.LITTLE, vars = { [0x1E] = m, [0x29] = nameOf(b, id) } }
      heal(R, m, n, ev)
      M.stats.shell = M.stats.shell + 1
      count(h)
    end
  end
  for k = 1, 2 do for _, x in ipairs(b.sides[k].active) do pcall(M.normal, R, b, x, ev, false) end end
end

-- RECONSTRUCTED: the moves King's Rock affects. The game reads the move row's byte +0x0B (0x8011BEB4 field 0x12 ->
-- 0x8011C880), which the cache does not hold yet: plain hits, never-miss, high-critical, multi / double / triple hits,
-- priority hits stand in (Gen 3 moves without a secondary effect of their own)
M.KINGS_ROCK_EFFECTS = { [0] = true, [17] = true, [29] = true, [43] = true, [44] = true, [103] = true, [104] = true }
function M.kingsRock(mv, id)
  local kr = M.kingsRockRows -- r51: the move rows' +0x0B from the disc (Round51Import); older caches: the effect list
  if kr and id then return kr[id] == true end
  return M.KINGS_ROCK_EFFECTS[mv.effect or 0] == true
end

-- a POKeMON enters (0x8022D084): WHITE HERB
function M.enter(R, b, m, ev)
  if M.OFF or not (m and R.alive(m)) then return false end
  local h, _, id = M.effect(b, m)
  if h == H.RESTORE_STATS and M.whiteHerb(m) then
    show(ev, m, id)
    ev[#ev + 1] = { t = "msg", id = M.TEXT.STATUS, vars = { [0x1E] = m, [0x29] = nameOf(b, id) } }
    M.consume(b, m); count(h)
    return true
  end
  return false
end

-- ---- EXP (0x802232F4) ------------------------------------------------------------------------------
-- pure: the amounts for the participants and the EXP. SHARE holders; lucky = { [mon] = true }
function M.expSplit(baseExp, level, participants, holders, trainer, lucky)
  local e = math.floor((baseExp or 0) * (level or 1) / 7)
  local out = {}
  local nh = #holders
  local partShare, holdShare = e, 0
  if nh > 0 then partShare = math.floor(e / 2); holdShare = math.floor(math.floor(e / 2) / nh) end
  partShare = math.floor(partShare / math.max(1, #participants))
  local function finish(m, x)
    if lucky and lucky[m] then x = math.floor(x * 150 / 100) end
    if trainer then x = math.floor(x * 150 / 100) end
    out[m] = (out[m] or 0) + math.max(1, x)
  end
  for _, m in ipairs(participants) do finish(m, partShare) end
  for _, m in ipairs(holders) do finish(m, holdShare) end
  return out
end

local function R_alive(m) return m and m.hp and m.hp > 0 end

-- exprule2: MACHO BRACE doubles the EVs Ev49 has just added
function M.braceEvs(self, foe, out)
  pcall(function()
    local EV = require("src.colosseum.battle.Ev49")
    local d = EV.data(self.f)
    local y = d and d.evYield and d.evYield[foe.species]
    for _, e in ipairs(y and out or {}) do
      local mem = e.t == "exp19" and e.mon and not e.mon.heartPts and e.mon.src and e.mon.src.member
      if mem and M.effect(self.b, e.mon) == H.MACHO_BRACE then mem.evs = mem.evs or { 0, 0, 0, 0, 0, 0 }; EV.add(mem.evs, y) end
    end
  end)
end

function M.installExp()
  local ok, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (ok and type(B19) == "table" and B19.expEvents) or B19._held50 then return end
  B19._held50 = true
  local oExp = B19.expEvents
  B19.expEvents = function(self, foe, ...)
    local out = oExp(self, foe, ...)
    if M.OFF or not (self and self.b and foe) then return out end
    if not self.xd and not require("src.colosseum.battle.ExpRule2").OFF then M.braceEvs(self, foe, out); return out end -- exprule2: the split is done; the holders' EVs are Ev49's
    local okE, res = pcall(function()
      local b = self.b
      local parts, inEv = {}, {}
      for _, e in ipairs(out) do if e.t == "exp19" and e.mon then parts[#parts + 1] = e.mon; inEv[e.mon] = e end end
      local holders, lucky, any = {}, {}, false
      for _, m in ipairs(b.sides[1].party) do
        local h = M.effect(b, m)
        if h == H.EXP_SHARE and R_alive(m) and not m.heartPts then holders[#holders + 1] = m; any = true end
        if h == H.LUCKY_EGG then lucky[m] = true; any = true end
      end
      if not any then return out end
      local team = require("src.colosseum.battle.ExpTeam1").on(self) -- expteam1: WHOLE TEAM pays everyone already: only the LUCKY EGG and MACHO BRACE count
      if team then
        holders = {}
        for _, e in ipairs(out) do if e.t == "exp19" and lucky[e.mon] then e.amount = math.floor(e.amount * 150 / 100) end end
      end
      local amounts = team and (function() local t = {}; for _, m in ipairs(parts) do t[m] = inEv[m].amount end return t end)() or M.expSplit(foe.baseExp or 60, foe.level, parts, holders, true, lucky)
      for m, n in pairs(amounts) do
        if inEv[m] then inEv[m].amount = n
        else out[#out + 1] = { t = "exp19", mon = m, amount = n } end
      end
      M.stats.exp = M.stats.exp + 1
      -- MACHO BRACE doubles the EVs (Gen 3); EXP. SHARE holders gain EVs too (Ev49's yields)
      local okV, EV = pcall(require, "src.colosseum.battle.Ev49")
      local d = okV and EV.data and EV.data(self.f)
      local y = d and d.evYield and d.evYield[foe.species]
      if y then
        for m in pairs(amounts) do
          local mem = not m.heartPts and m.src and m.src.member
          if mem then
            mem.evs = mem.evs or { 0, 0, 0, 0, 0, 0 }
            if not inEv[m] then EV.add(mem.evs, y) end
            if M.effect(b, m) == H.MACHO_BRACE then EV.add(mem.evs, y) end
          end
        end
      end
      return out
    end)
    if okE and type(res) == "table" then return res end
    if not okE then M.lastError = tostring(res) end
    return out
  end
end

-- ---- the presentation (BattleApp) ------------------------------------------------------------------
function M.lookupFor(app)
  local shop = app and app.f and app.f.scripts and app.f.scripts.shop
  local d = shop and shop.items and shop:items()
  local cache = app and app.f and app.f.cache
  local I26 = require("src.colosseum.field.Items26")
  return {
    info = function(id)
      local it = d and d.items and d.items[id]
      local h = (it and it.h) or (cache and I26.holdEffect(cache, id)) or 0
      return h, it and it.v or 0
    end,
    name = function(id) return shop and shop.itemName and shop:itemName(id) or ("ITEM " .. id) end,
  }
end

function M.startFx(app, e)
  if M.OFF then return end
  local okS, SP = pcall(require, "src.colosseum.battle.fx.SeqPlayer1")
  local D = okS and app and app.f and SP.data(app.f)
  local sid = D and D.names and D.names[e.seq or M.SEQ]
  local a = app.actors and app.actors[e.mon]
  if not (sid and D.seqs and D.seqs[sid] and a) then return end
  -- the camera on the holder (RECONSTRUCTED: the battle camera's plain shot of that battler, as its idle shots)
  pcall(function() require("src.colosseum.battle.Cam36Battle").start(app, a, e.mon.side, nil, "idle") end)
  local s = SP.new(app, sid, a, nil)
  if not s then return end
  app.fx1seqs = app.fx1seqs or {}
  app.fx1seqs[#app.fx1seqs + 1] = s
  e.fx1seq = s
  M.stats.fx = M.stats.fx + 1
end

-- SMOKE BALL (CAN_ALWAYS_RUN, Gen 3): a wild battle's RUN always works, line 30265 "fled using its X"
-- (Colosseum has no wild battles: only Colosseum+'s, through plus/PlusCatch.run)
M.TEXT.SMOKE = 30265
function M.installRun()
  local okC, PC = pcall(require, "src.colosseum.plus.PlusCatch")
  if not (okC and type(PC) == "table" and PC.run and PC.tryRun) or PC._held50 then return end
  PC._held50 = true
  local oRun = PC.run
  PC.run = function(self, ...)
    local mine = self and self.b and self.b.sides[1].active[1]
    local h, _, id = M.effect(self and self.b, mine)
    if M.OFF or h ~= H.CAN_ALWAYS_RUN then return oRun(self, ...) end
    local oTry = PC.tryRun
    PC.tryRun = function() return true, 256 end
    local ok, r = pcall(oRun, self, ...)
    PC.tryRun = oTry
    if not ok then error(r, 0) end
    if self.result == "fled" and self.queue and self.queue[1] then
      self.queue[1] = { t = "msg", id = M.TEXT.SMOKE, vars = { [0x0F] = mine, [0x29] = nameOf(self.b, id) } }
      count(h)
    end
    return r
  end
end

function M.install(BA)
  M.wrapRules()
  M.installExp()
  pcall(M.installRun)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._held50 then return end
  BA._held50 = true
  local R = require("src.colosseum.battle.BattleRules")
  local oNew, oNext = BA.new, BA.next
  BA.new = function(f, battleId, opts, ...)
    local self, err = oNew(f, battleId, opts, ...)
    if self and self.b then
      local okL, L = pcall(M.lookupFor, self)
      if okL then self.b._held50 = L; M.lookup = L end
      do local okK, d51 = pcall(function() return require("src.colosseum.Round51Import").load(f and f.cache) end); M.kingsRockRows = okK and d51 and d51.counts and d51.counts.kingsRock > 0 and d51.kingsRock or nil end -- r51
      self.b.noWriteBack50 = opts and (opts.battleMode or opts.link or opts.noWriteBack) and true or nil
      -- the held items of the party (R.newMon took them from the member) and the White Herb on entry
      local ev = {}
      for k = 1, 2 do for _, m in ipairs(self.b.sides[k].active) do pcall(M.enter, R, self.b, m, ev) end end
      if #ev > 0 then
        local q = self.queue or {}
        local at = #q + 1
        for i, e in ipairs(q) do if e.t == "command" then at = i; break end end
        for j, e in ipairs(ev) do table.insert(q, at + j - 1, e) end
      end
    end
    return self, err
  end
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "held50" then local ok, err = pcall(M.startFx, self, e); if not ok then M.lastError = tostring(err) end end
    if e and e.t == "switch" and e.mon and self.b and not e._held50 then
      e._held50 = true
      local ev = {}
      pcall(M.enter, R, self.b, e.mon, ev)
      for j = #ev, 1, -1 do table.insert(self.queue, 1, ev[j]) end
    end
    return r
  end
end

return M
