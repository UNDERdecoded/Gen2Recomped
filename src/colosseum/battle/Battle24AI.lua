-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TRAINER AI'S MOVE ACTION (round 24). Round 18's AI (BattleRules.choose:
-- best power x type x STAB x accuracy, 20 % random) was reconstructed; the
-- game's AI is a POINTS system (FORMATS.md "The trainer AI", Ai24Import):
--   * the trainer row's +0x06 picks an AI PROFILE; a side with no profile is
--     not driven by the AI (the port keeps round 18's choice for it);
--   * per turn the profile's switch / item / combo chances are rolled first
--     (0x802342CC), then the MOVE ACTION: every (move, target) pair gets the
--     POINTS of the conditions that hold - the move-choice judgement
--     (label 0xEC32) and the target-choice judgement (0xEC2D) - each add
--     clamped to +-200 (0x80239984), and the best total is used.
-- FROM THE DISC: the profile per trainer, the points of every condition (the
-- condition table), the clamp, the order of the rolls.
-- RECONSTRUCTED (from the developers' condition labels, not decoded test by
-- test): what each condition tests (below, `test`); the per-move-category
-- conditions (judgement 0xF139, ~320 rows: Helping Hand partners, charge
-- moves, statuses ...) are not applied; a tie is broken at random; the
-- switch / item actions are rolled but not taken (the battle has no foe
-- switch or foe item yet) - `M.stats` counts the rolls that would have run.

local R = require("src.colosseum.battle.BattleRules")
local M = {}
M.stats = { chosen = 0, fallback = 0, switchRolls = 0, itemRolls = 0 }
M.JUDGE = { MOVE = 0xEC32, TARGET = 0xEC2D, WITHDRAW = 0xEC05, SENDOUT = 0xEC1D, ITEM = 0xF238 }
-- condition labels (message ids of the debug editor's names)
M.C = {
  HITS = 0xEC33, MISSES = 0xEC34, NOT_VERY = 0xEC35, NO_EFFECT = 0xEC36, ROLE = 0xEC37, LIKED_TYPE = 0xEC38,
  LIKED_KIND = 0xEC39, TOP_DAMAGE = 0xEC3A, WASTED = 0xEC3B, KNOCKS_OUT = 0xEC3C, KO_TOP_ACC = 0xEC3D,
  OWN_HP_LOW = 0xEC3E, ACCURATE = 0xEC3F, SPREAD = 0xEC40, LOW_PP = 0xEC41, RISKY = 0xEC42, ANYWAY_HITS = 0xEFF9,
  T_LOW_RATIO = 0xEC2E, T_LOW_LEVEL = 0xEC2F, T_MOST_TAKEN = 0xEC30, T_OWN_MAX = 0xEC31, T_PARTNER = 0xF130,
  T_HIGH_BASE = 0xF131, T_NO_HIT = 0xF132, T_KO_HIT = 0xF133,
}
M.CLAMP = 200
M.RISKY_EFFECTS = { [7] = true, [48] = true, [198] = true } -- self-destruct / recoil (Gen 3 effect ids)

local docs = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  if docs[cache] == nil then
    local ok, v = pcall(cache.loadLua, cache, require("src.colosseum.Ai24Import").PATH)
    docs[cache] = ok and type(v) == "table" and v or false
  end
  return docs[cache] or nil
end

-- points per condition label for one judgement
local function pointsOf(doc, judge)
  doc._pts = doc._pts or {}
  if doc._pts[judge] then return doc._pts[judge] end
  local t = {}
  for _, c in pairs(doc.conditions or {}) do
    if c.judge == judge and c.label then t[c.label] = c.pts or 0 end
  end
  doc._pts[judge] = t
  return t
end

local function add(score, pts)
  local v = score + (pts or 0)
  if v > M.CLAMP then v = M.CLAMP elseif v < -M.CLAMP then v = -M.CLAMP end
  return v
end

-- the profile of a battle side's trainer (nil: not AI-driven)
function M.profile(doc, trainerId)
  if not (doc and trainerId) then return nil end
  local idx = doc.trainers and doc.trainers[trainerId]
  return idx and doc.profiles and doc.profiles[idx], idx
end

local function expDamage(b, a, d, mv)
  if (mv.power or 0) == 0 then return 0 end
  local ok, dmg = pcall(R.damage, b, a, d, mv, { roll = 92 })
  return ok and dmg or 0
end

local function bst(m)
  local s = m.stats or {}
  return (s.hp or m.max or 0) + (s.atk or 0) + (s.def or 0) + (s.spa or 0) + (s.spd or 0) + (s.spe or 0)
end

-- the move action for AI mon m: { move = slot, target = mon } (nil: let the caller decide)
function M.choose(b, m, doc)
  local mp, tp = pointsOf(doc, M.JUDGE.MOVE), pointsOf(doc, M.JUDGE.TARGET)
  local foes = {}
  for _, d in ipairs(b.sides[R.foe(m.side)].active) do if R.alive(d) then foes[#foes + 1] = d end end
  if #foes == 0 then return nil end
  -- per target: expected damage of each move, KO, hit
  local info = {}
  local usable = {}
  for i, slot in ipairs(m.moves) do if slot.pp > 0 and b.data.moves[slot.id] then usable[#usable + 1] = i end end
  if #usable == 0 then return { move = 0 } end
  for _, d in ipairs(foes) do
    local t = { dmg = {}, eff = {}, max = 0, total = 0, hits = false, ko = false, koAcc = -1 }
    for _, i in ipairs(usable) do
      local mv = b.data.moves[m.moves[i].id]
      local e = (mv.power or 0) > 0 and R.effectiveness(b, mv.type, d) or 1
      local dm = expDamage(b, m, d, mv)
      t.dmg[i], t.eff[i] = dm, e
      if dm > t.max then t.max = dm end
      t.total = t.total + dm
      if e > 0 then t.hits = true end
      if dm >= d.hp and e > 0 then t.ko = true; t.koAcc = math.max(t.koAcc, (mv.acc or 0) == 0 and 101 or mv.acc) end
    end
    info[d] = t
  end
  -- the target-only conditions
  local lowRatio, lowLevel, mostTaken, ownMax, highBase
  for _, d in ipairs(foes) do
    local t = info[d]
    if not lowRatio or d.hp / math.max(1, d.max) < lowRatio.hp / math.max(1, lowRatio.max) then lowRatio = d end
    if not lowLevel or (d.level or 0) < (lowLevel.level or 0) then lowLevel = d end
    if not mostTaken or t.total > info[mostTaken].total then mostTaken = d end
    if not ownMax or t.max > info[ownMax].max then ownMax = d end
    if not highBase or bst(d) > bst(highBase) then highBase = d end
  end
  local partner = b._ai24picked or {}
  local best, bestScore, ties = nil, nil, 0
  for _, d in ipairs(foes) do
    local t = info[d]
    local ts = 0
    if #foes > 1 then
      if d == lowRatio then ts = add(ts, tp[M.C.T_LOW_RATIO]) end
      if d == lowLevel then ts = add(ts, tp[M.C.T_LOW_LEVEL]) end
      if d == mostTaken then ts = add(ts, tp[M.C.T_MOST_TAKEN]) end
      if d == ownMax then ts = add(ts, tp[M.C.T_OWN_MAX]) end
      if d == highBase then ts = add(ts, tp[M.C.T_HIGH_BASE]) end
      if partner[d] then ts = add(ts, tp[M.C.T_PARTNER]) end
    end
    if not t.hits then ts = add(ts, tp[M.C.T_NO_HIT]) end
    if t.ko then ts = add(ts, tp[M.C.T_KO_HIT]) end
    -- the moves on this target
    local top = 0
    for _, i in ipairs(usable) do top = math.max(top, t.dmg[i]) end
    for _, i in ipairs(usable) do
      local slot = m.moves[i]
      local mv = b.data.moves[slot.id]
      local dmg, e = t.dmg[i], t.eff[i]
      local s = ts
      local damaging = (mv.power or 0) > 0
      if e > 0 then s = add(s, mp[M.C.HITS]) else s = add(s, mp[M.C.MISSES]); s = add(s, mp[M.C.NO_EFFECT]) end
      if damaging and e > 0 and e < 1 then s = add(s, mp[M.C.NOT_VERY]) end
      if damaging and (mv.type == m.types[1] or mv.type == m.types[2]) then s = add(s, mp[M.C.LIKED_TYPE]) end
      if damaging then
        local special = R.category(b, mv) == R.SPECIAL
        local st = m.stats or {}
        if (special and (st.spa or 0) >= (st.atk or 0)) or (not special and (st.atk or 0) >= (st.spa or 0)) then s = add(s, mp[M.C.LIKED_KIND]) end
        if dmg > 0 and dmg >= top then s = add(s, mp[M.C.TOP_DAMAGE]) end
        if dmg > d.hp * 2 then s = add(s, mp[M.C.WASTED]) end
        if dmg >= d.hp and e > 0 then
          s = add(s, mp[M.C.KNOCKS_OUT])
          local acc = (mv.acc or 0) == 0 and 101 or mv.acc
          if acc >= t.koAcc then s = add(s, mp[M.C.KO_TOP_ACC]) end
        end
      elseif e > 0 then
        s = add(s, mp[M.C.ANYWAY_HITS])
      end
      if m.hp < m.max / 3 then s = add(s, mp[M.C.OWN_HP_LOW]) end
      if (mv.acc or 0) == 0 or mv.acc >= 90 then s = add(s, mp[M.C.ACCURATE]) end
      if (mv.target or 0) == R.TARGET.FOES and #foes > 1 then s = add(s, mp[M.C.SPREAD]) end
      if slot.pp <= 2 then s = add(s, mp[M.C.LOW_PP]) end
      if M.RISKY_EFFECTS[mv.effect or -1] then s = add(s, mp[M.C.RISKY]) end
      if M.extra then local okx, px = pcall(M.extra, b, m, i, d, doc, dmg, e); if okx and px then s = add(s, px) end end -- round 25: per-move-category points (Battle25AI)
      if not bestScore or s > bestScore then best, bestScore, ties = { move = i, target = d, score = s }, s, 1
      elseif s == bestScore then
        ties = ties + 1
        if b.rand(ties) == 0 then best = { move = i, target = d, score = s } end
      end
    end
  end
  return best
end

-- wrap BattleRules.choose: AI-profiled sides use the points; the rest keep round 18's choice
function M.wrapRules()
  if R._ai24 then return end
  R._ai24 = true
  local oChoose = R.choose
  R.choose = function(b, m)
    local doc = b.ai24
    local side = b.sides[m.side]
    local prof = doc and side and M.profile(doc, side.trainer)
    if prof then
      if b.rand(100) < (prof.switch or 0) then M.stats.switchRolls = M.stats.switchRolls + 1 end
      if b.rand(100) < (prof.item or 0) then M.stats.itemRolls = M.stats.itemRolls + 1 end
      local ok, c = pcall(M.choose, b, m, doc)
      if ok and c then
        M.stats.chosen = M.stats.chosen + 1
        if b.turn ~= b._ai24turn then b._ai24turn, b._ai24picked = b.turn, {} end
        if c.target then b._ai24picked[c.target] = true end
        return c
      end
    end
    M.stats.fallback = M.stats.fallback + 1
    return oChoose(b, m)
  end
end

function M.install(BA)
  if BA._r24ai then return end
  BA._r24ai = true
  M.wrapRules()
  local oNew = BA.new
  BA.new = function(f, battleId, opts)
    local self, err = oNew(f, battleId, opts)
    if self and self.b and f and f.cache then self.b.ai24 = M.load(f.cache) end
    return self, err
  end
end

return M
