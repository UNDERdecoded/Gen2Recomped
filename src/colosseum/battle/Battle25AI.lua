-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TRAINER AI'S SWITCH AND ITEM ACTIONS (round 25). Round 24 rolled the
-- AI profile's switch (+0x07) and item (+0x08) chances and only counted
-- them. Here they are taken (FORMATS.md "The trainer AI - FOUND"):
--   * SWITCH (0x802342CC -> 0x8024E578): the WITHDRAW judgement (label
--     0xEC05) sums the points of its conditions that hold for the POKeMON in
--     play; a total > 0 sends out the bench POKeMON with the best SEND-OUT
--     judgement (0xEC1D) total. The switch comes before the turn's moves.
--   * ITEM (0x802502EC), only when the battle KIND allows items (the kind
--     table's +0x04, battle flag 0x20; Box25Import): every item left in the
--     trainer's bag (the trainer row's eight +0x14 items, one of each, put in
--     the side's bag at the start: 0x801F9CBC) gets the ITEM judgement's
--     (0xF238) points of the conditions that hold; the best total > 0 is
--     used on the POKeMON and leaves the bag.
-- FROM THE DISC: the profiles, every condition's points, the trainer's items,
-- the kind's items flag, the order (switch roll, then item roll, then the
-- move action), "HP is low" = 100 x HP / max HP below the profile's byte
-- +0x0D (0x8023753C reads profile field 44).
-- RECONSTRUCTED (from the editor's condition names, not decoded test by
-- test): which conditions the port can test (the statuses the port's battle
-- has: confusion, stat stages, no usable move, HP; the others - infatuation,
-- Perish Song, wrap, Nightmare, curse, Foresight, Torment, Leech Seed,
-- Lock-On, Yawn, Imprison, Grudge, Disable, Encore, Taunt, abilities, the
-- "key player" / ace marks - never hold here), the item kinds (Gen 3 item
-- numbers: potions, status cures, X items) and "HP is high" = not low.

local R = require("src.colosseum.battle.BattleRules")
local A24 = require("src.colosseum.battle.Battle24AI")
local M = {}
M.stats = { switches = 0, items = 0, withdrawNo = 0, itemNo = 0, itemBanned = 0 }
M.JUDGE = { WITHDRAW = 0xEC05, SENDOUT = 0xEC1D, ITEM = 0xF238 }
M.C = {
  -- withdraw
  W_HP_HIGH = 0xEC07, W_STAGES_HIGH = 0xEC09, W_STAGES_LOW = 0xEC0A, W_NO_MOVE = 0xEC0B, W_CONFUSED = 0xEC0C,
  -- send out
  S_HP_LOW = 0xEC20, S_FEWEST_WEAK = 0xEC22, S_FASTEST = 0xEC23, S_GOOD_MOVE = 0xEC24, S_FOE_GOOD_MOVE = 0xEC25,
  S_SHARED_WEAK = 0xEC26,
  -- item
  I_HP_LOW = 0xF239, I_STATUS = 0xF23A, I_STAT_NOT_MAX = 0xF23B, I_ATTACKER = 0xF23C,
}
M.PROFILE_HP_LOW = 0x0D
-- Gen 3 item numbers by kind (the port's item rows carry the HP amount as v)
M.HP_ITEMS = { [13] = true, [19] = true, [20] = true, [21] = true, [22] = true, [26] = true, [27] = true, [28] = true, [29] = true }
M.CURE = { [14] = "psn", [15] = "brn", [16] = "frz", [17] = "slp", [18] = "par", [23] = "all", [19] = "all" }
M.X_ITEMS = { [69] = "atk", [70] = "def", [71] = "spe", [72] = "acc", [73] = "spa" }

local function pointsOf(doc, judge)
  doc._pts25 = doc._pts25 or {}
  if doc._pts25[judge] then return doc._pts25[judge] end
  local t = {}
  for _, c in pairs(doc.conditions or {}) do if c.judge == judge and c.label then t[c.label] = c.pts or 0 end end
  doc._pts25[judge] = t
  return t
end

local function add(s, p)
  local v = s + (p or 0)
  if v > A24.CLAMP then v = A24.CLAMP elseif v < -A24.CLAMP then v = -A24.CLAMP end
  return v
end

local function hpLow(prof, m)
  local th = prof and prof.b and prof.b[M.PROFILE_HP_LOW] or 0
  return 100 * m.hp / math.max(1, m.max) < th
end

local function stageSum(m)
  local n = 0
  for _, v in pairs(m.stages or {}) do n = n + v end
  return n
end

local function usableMove(b, m)
  for _, s in ipairs(m.moves or {}) do if s.pp > 0 and b.data.moves[s.id] then return true end end
  return false
end

local function weaknesses(b, m, foes)
  local n = 0
  for _, d in ipairs(foes) do
    for _, s in ipairs(d.moves or {}) do
      local mv = b.data.moves[s.id]
      if mv and (mv.power or 0) > 0 and R.effectiveness(b, mv.type, m) > 1 then n = n + 1 end
    end
  end
  return n
end

local function hasGoodMove(b, m, foes)
  for _, s in ipairs(m.moves or {}) do
    local mv = b.data.moves[s.id]
    if mv and (mv.power or 0) > 0 then
      for _, d in ipairs(foes) do if R.effectiveness(b, mv.type, d) > 1 then return true end end
    end
  end
  return false
end

-- the withdraw total for m (0x8024F8B4)
function M.withdrawScore(b, m, doc, prof)
  local p = pointsOf(doc, M.JUDGE.WITHDRAW)
  local s = 0
  if not hpLow(prof, m) then s = add(s, p[M.C.W_HP_HIGH]) end
  local ss = stageSum(m)
  if ss > 0 then s = add(s, p[M.C.W_STAGES_HIGH]) elseif ss < 0 then s = add(s, p[M.C.W_STAGES_LOW]) end
  if not usableMove(b, m) then s = add(s, p[M.C.W_NO_MOVE]) end
  if m.confused then s = add(s, p[M.C.W_CONFUSED]) end
  return s
end

-- the bench POKeMON to send out (0x8024E690), or nil
function M.sendOut(b, m, doc, prof)
  local side = b.sides[m.side]
  local foes = {}
  for _, d in ipairs(b.sides[R.foe(m.side)].active) do if R.alive(d) then foes[#foes + 1] = d end end
  local inPlay = {}
  for _, x in ipairs(side.active) do inPlay[x] = true end
  local bench = {}
  for _, x in ipairs(side.party) do if R.alive(x) and not inPlay[x] and not x.caught then bench[#bench + 1] = x end end
  if #bench == 0 then return nil end
  local p = pointsOf(doc, M.JUDGE.SENDOUT)
  local fewest, fastest, lowest
  for _, x in ipairs(bench) do
    x._w25 = weaknesses(b, x, foes)
    if not fewest or x._w25 < fewest._w25 then fewest = x end
    if not fastest or R.speed(x) > R.speed(fastest) then fastest = x end
    if not lowest or x.hp / math.max(1, x.max) < lowest.hp / math.max(1, lowest.max) then lowest = x end
  end
  local partner
  for _, x in ipairs(side.active) do if x ~= m and R.alive(x) then partner = x end end
  local best, bs
  for _, x in ipairs(bench) do
    local s = 0
    if x == lowest and hpLow(prof, x) then s = add(s, p[M.C.S_HP_LOW]) end
    if x == fewest then s = add(s, p[M.C.S_FEWEST_WEAK]) end
    if x == fastest then s = add(s, p[M.C.S_FASTEST]) end
    if hasGoodMove(b, x, foes) then s = add(s, p[M.C.S_GOOD_MOVE]) end
    if x._w25 > 0 then s = add(s, p[M.C.S_FOE_GOOD_MOVE]) end
    if partner then
      local shared = false
      for _, t in ipairs(x.types or {}) do for _, u in ipairs(partner.types or {}) do if t == u and t ~= 9 then shared = true end end end
      if shared then s = add(s, p[M.C.S_SHARED_WEAK]) end
    end
    if not bs or s > bs then best, bs = x, s end
  end
  return best
end

-- the item to use on m (0x802502EC), or nil
function M.pickItem(b, m, doc, prof, bag, items)
  local p = pointsOf(doc, M.JUDGE.ITEM)
  local best, bs
  for k, id in ipairs(bag) do
    if id then
      local s, useful = 0, false
      if M.HP_ITEMS[id] and m.hp < m.max then
        useful = true
        if not m.shadowId and hpLow(prof, m) then s = add(s, p[M.C.I_HP_LOW]) end
      end
      local cure = M.CURE[id]
      if cure and m.status and (cure == "all" or cure == m.status) then
        useful = true
        if not m.shadowId then s = add(s, p[M.C.I_STATUS]) end
      end
      local st = M.X_ITEMS[id]
      if st and (m.stages and (m.stages[st] or 0) < 6) then
        useful = true
        s = add(s, p[M.C.I_STAT_NOT_MAX])
        local ms = m.stats or {}
        if (st == "atk" and (ms.atk or 0) >= (ms.spa or 0)) or (st == "spa" and (ms.spa or 0) > (ms.atk or 0)) then s = add(s, p[M.C.I_ATTACKER]) end
      end
      if useful and s > 0 and (not bs or s > bs) then best, bs = k, s end
    end
  end
  return best
end

-- the trainer's bag for this battle (one of each listed item)
local function bagOf(b, side)
  b._bag25 = b._bag25 or {}
  if b._bag25[side.k] == nil then
    local list = {}
    local d = b._box25doc
    for _, id in ipairs(d and d.trainerItems and d.trainerItems[side.trainer] or {}) do list[#list + 1] = id end
    b._bag25[side.k] = list
  end
  return b._bag25[side.k]
end

function M.decide(b, m)
  local doc = b.ai24
  local side = b.sides[m.side]
  local prof = doc and side and A24.profile(doc, side.trainer)
  if not prof then return nil end
  if (prof.switch or 0) > 0 and b.rand(100) < prof.switch then
    if M.withdrawScore(b, m, doc, prof) > 0 then
      local to = M.sendOut(b, m, doc, prof)
      if to then return { kind = "switch", to = to } end
    end
    M.stats.withdrawNo = M.stats.withdrawNo + 1
  end
  if (prof.item or 0) > 0 and b.rand(100) < prof.item then
    if b._items25 == false then M.stats.itemBanned = M.stats.itemBanned + 1
    else
      local bag = bagOf(b, side)
      local k = M.pickItem(b, m, doc, prof, bag)
      if k then return { kind = "item", item = bag[k], slot = k } end
      M.stats.itemNo = M.stats.itemNo + 1
    end
  end
  return nil
end

-- the foe's switch / item, before the turn's moves (as the player's PKMN / ITEMS)
function M.apply(b, m, c, ev)
  local side = b.sides[m.side]
  local name = side.name or "?"
  if c.kind == "switch" then
    local slot
    for i, x in ipairs(side.active) do if x == m then slot = i end end
    if not slot then return end
    ev[#ev + 1] = { t = "msg", id = 30340, vars = { [0x25] = name, [0x0D] = m } }
    side.active[slot] = c.to
    c.to.slot, c.to.side = slot, m.side
    m.stages = { atk = 0, def = 0, spa = 0, spd = 0, spe = 0, acc = 0, eva = 0 }
    m.confused = nil
    ev[#ev + 1] = { t = "switch", side = m.side, slot = slot, mon = c.to, out = m }
    ev[#ev + 1] = { t = "msg", id = 30326, vars = { [0x25] = name, [0x0D] = c.to } }
    M.stats.switches = M.stats.switches + 1
  elseif c.kind == "item" then
    local bag = bagOf(b, side)
    bag[c.slot] = false
    local it = b._items25data and b._items25data[c.item]
    ev[#ev + 1] = { t = "msg", id = 30363, vars = { [0x13] = name, [0x29] = b._itemName25 and b._itemName25(c.item) or ("ITEM " .. c.item) } }
    if M.HP_ITEMS[c.item] and R.alive(m) then
      local from = m.hp
      local v = it and it.v or 20
      m.hp = math.min(m.max, m.hp + (v >= 255 and m.max or v))
      if m.hp ~= from then ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp }; ev[#ev + 1] = { t = "msg", id = 30070, vars = { [0x10] = m } } end
    end
    local cure = M.CURE[c.item]
    if cure and m.status and (cure == "all" or cure == m.status) then m.status = nil; m.sleep = nil; ev[#ev + 1] = { t = "status", mon = m } end
    local st = M.X_ITEMS[c.item]
    if st and m.stages then m.stages[st] = math.min(6, (m.stages[st] or 0) + 1); ev[#ev + 1] = { t = "stat", mon = m, stat = st, n = 1 } end
    M.stats.items = M.stats.items + 1
  end
end

-- THE PER-MOVE-CATEGORY POINTS (judgement 0xF139, ~470 rows on the disc): a
-- move's effect family x a situation. Ported here: the families whose
-- situation the port's battle can tell, matched to Gen 3 effect numbers
-- (RECONSTRUCTED: the evaluators' family -> effect mapping and tests are read
-- from the editor's names, not decoded): Fake Out on its user's first turn in
-- play, flinch hits / Sky Attack / Fly-Dig when faster than the target, the
-- charge turns of Razor Wind / Skull Bash / Sky Attack, draining, the
-- secondary stat-drop / confusion / burn hits, and Self-Destruct / Earthquake
-- knocking out the user's partner.
M.CAT = { FAKE_OUT_FIRST = 0xF066, FLINCH_FASTER = 0xF059, SKY_FASTER = 0xF064, SKY_CHARGE = 0xF065, RAZOR_CHARGE = 0xF009,
  SKULL_CHARGE = 0xF00B, DRAIN = 0xF00C, FLY_FASTER = 0xF01B, BOOM_PARTNER_KO = 0xF044, QUAKE_PARTNER_KO = 0xF058 }
M.SECONDARY = { [68] = 0xF068, [69] = 0xF06A, [70] = 0xF06C, [71] = 0xF06F, [72] = 0xF071, [73] = 0xF073, [76] = 0xF075, [4] = 0xF077 }
M.EFFECT = { FAKE_OUT = 158, FLINCH = 31, SKY_ATTACK = 75, RAZOR_WIND = 39, SKULL_BASH = 145, ABSORB = 3, FLY = 155, EXPLOSION = 7, EARTHQUAKE = 147 }
M.JUDGE.CATEGORY = 0xF139
M.stats.category = 0

function M.extra(b, m, i, d, doc, dmg, e)
  local slot = m.moves[i]
  local mv = slot and b.data.moves[slot.id]
  if not mv then return 0 end
  local p = pointsOf(doc, M.JUDGE.CATEGORY)
  local fx, E = mv.effect or -1, M.EFFECT
  local s = 0
  local faster = R.speed(m) > R.speed(d)
  if fx == E.FAKE_OUT and (m._seen25 or 0) == b.turn then s = s + (p[M.CAT.FAKE_OUT_FIRST] or 0) end
  if fx == E.FLINCH and faster then s = s + (p[M.CAT.FLINCH_FASTER] or 0) end
  if fx == E.SKY_ATTACK then s = s + (p[M.CAT.SKY_CHARGE] or 0); if faster then s = s + (p[M.CAT.SKY_FASTER] or 0) end end
  if fx == E.RAZOR_WIND then s = s + (p[M.CAT.RAZOR_CHARGE] or 0) end
  if fx == E.SKULL_BASH then s = s + (p[M.CAT.SKULL_CHARGE] or 0) end
  if fx == E.ABSORB then s = s + (p[M.CAT.DRAIN] or 0) end
  if fx == E.FLY and faster then s = s + (p[M.CAT.FLY_FASTER] or 0) end
  local sec = M.SECONDARY[fx]
  if sec and (e or 1) > 0 then s = s + (p[sec] or 0) end
  if fx == E.EXPLOSION or fx == E.EARTHQUAKE then
    for _, x in ipairs(b.sides[m.side].active) do
      if x ~= m and R.alive(x) then
        local okd, hit = pcall(R.damage, b, m, x, mv, { roll = 92 })
        if okd and hit and hit >= x.hp and R.effectiveness(b, mv.type, x) > 0 then
          s = s + (p[fx == E.EXPLOSION and M.CAT.BOOM_PARTNER_KO or M.CAT.QUAKE_PARTNER_KO] or 0)
        end
      end
    end
  end
  if s ~= 0 then M.stats.category = M.stats.category + 1 end
  return s
end

function M.wrapRules()
  if R._ai25 then return end
  R._ai25 = true
  local oChoose = R.choose
  R.choose = function(b, m)
    local ok, c = pcall(M.decide, b, m)
    if ok and c then
      m._ai25 = c
      return { move = 1, target = nil }
    end
    m._ai25 = nil
    return oChoose(b, m)
  end
  local oTurn = R.turn
  R.turn = function(b, actions)
    local pre, rest = {}, {}
    for _, a in ipairs(actions) do
      local c = a.mon and a.mon._ai25
      if c then
        a.mon._ai25 = nil
        pcall(M.apply, b, a.mon, c, pre)
      else rest[#rest + 1] = a end
    end
    local before = {}
    for k = 1, 2 do for _, x in ipairs(b.sides[k].active) do before[x] = true end end
    local ev = oTurn(b, rest)
    -- the turn a POKeMON came into play (Fake Out's "first turn": the next choice when it came in this turn)
    for k = 1, 2 do for _, x in ipairs(b.sides[k].active) do
      if x._seen25 == nil then x._seen25 = before[x] and -1 or b.turn end
    end end
    for _, e in ipairs(pre) do if e.t == "switch" and e.mon then e.mon._seen25 = b.turn end end
    if #pre == 0 then return ev end
    for _, e in ipairs(ev) do pre[#pre + 1] = e end
    return pre
  end
end

function M.install(BA)
  if BA._r25ai then return end
  BA._r25ai = true
  M.wrapRules()
  A24.extra = M.extra
  local oNew = BA.new
  BA.new = function(f, battleId, opts)
    local self, err = oNew(f, battleId, opts)
    if self and self.b and f and f.cache then
      local d = require("src.colosseum.field.Box25").load(f.cache)
      self.b._box25doc = d
      local kind = d and d.battleKind and d.battleKind[battleId]
      local k = kind and d.kinds and d.kinds[kind]
      self.b._items25 = not (k and k.f20 == 0)
      local shop = f.scripts and f.scripts.shop
      local data = shop and shop:items()
      self.b._items25data = data and data.items
      self.b._itemName25 = shop and function(id) return shop:itemName(id) end
    end
    return self, err
  end
end

return M
