-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 21 (XD-STORY): EXP AS XD AWARDS IT (installed by Xd6Field `-- xd20`).
--   * THE LINES: XD's fight table has the EXP / level-up lines at its own numbers (the same
--     text as Colosseum's, matched on the two discs): 20003 "gained EXP. Points", 20006 "grew to
--     Lv.", 20007 "learned", 20008 "is trying to learn", 20009 "can't learn more than four",
--     20010 "Delete a move", 20011 "forgot", 20013 "did not learn". The battle engine asks for
--     Colosseum's 30002 / 30005 .. 30010 / 30012: without these the "gained" line was empty.
--   * THE POINTS: a member enters the battle with its own EXP (XdState member.exp; a member that
--     has none starts at its level's floor) and its species' growth group (XD's species row
--     +0x00, the summary's table) - the engine counted every member on group 0 and a member
--     without points went back to its level's floor after the battle (the "EXP went down").
--   * A SHADOW POKeMON gains no EXP in battle: the points are kept (member.storedExp) and given
--     when it is purified, level by level (Xd8Field.purify wrap) - XD's rule as Colosseum's
--     (0x8025E640 there). RECONSTRUCTED: the purification's own EXP line is not shown here
--     (the relic stone / chamber flows print their own).
--   * EVs: the members that get EXP gain the foe's EV yields (species row +0x9A; Ev49's Gen 3 caps).
-- No game data here.

local M = {}
M.FIGHT = { [30002] = 20003, [30005] = 20006, [30006] = 20007, [30007] = 20008, [30008] = 20009,
  [30009] = 20010, [30010] = 20011, [30012] = 20013 }
M.stats = { stored = 0, released = 0, levels = 0, seeded = 0 }

local function expFor(g, n) return require("src.colosseum.SummaryImport").expFor(g or 0, n) end

-- (pure) a Shadow member not yet purified
function M.isShadow(mem) return mem ~= nil and mem.shadow ~= nil and mem.shadow ~= false and not mem.purified end

-- (pure) the battle member's EXP / growth from the party member and the species row
function M.seed(s, mem, sp)
  local g = sp and sp.g or 0
  s.growth = g
  s.exp = mem and mem.exp or expFor(g, s.level or 1)
  if s.exp < expFor(g, s.level or 1) then s.exp = expFor(g, s.level or 1) end
  return s
end

-- (pure) the stored EXP given at the purification: the levels it reaches
function M.release(mem, sp)
  local stored = mem and mem.storedExp or 0
  if stored <= 0 then return 0 end
  local g = sp and sp.g or 0
  local lv = mem.level or 1
  local e = math.max(mem.exp or 0, expFor(g, lv)) + stored
  local levels = 0
  while lv < 100 and e >= expFor(g, lv + 1) do lv = lv + 1; levels = levels + 1 end
  mem.exp, mem.level, mem.storedExp = e, lv, 0
  M.stats.released = M.stats.released + stored
  M.stats.levels = M.stats.levels + levels
  return levels
end

-- (pure) the purification gives back the POKeMON's own moves: its Shadow row (DeckData_DarkPokemon, +0x04
-- the Story deck's POKeMON row) names the POKeMON whose +0x14..+0x1A are its moves (checked: Shadow 1 -> Story
-- row 28 = TEDDIURSA lv 11); the Shadow row's +0x0C..+0x12 are the Shadow moves (round 8 kept them after the
-- purification: a purified TEDDIURSA used SHADOW BLITZ)
function M.ownMoves(dark, shadowId, story)
  local sr = dark and dark.shadow and dark.shadow[shadowId]
  local mr = sr and story and story.mons and story.mons[sr.mon]
  if not mr then return nil end
  local out = {}
  for _, id in ipairs(mr.moves or {}) do if id and id > 0 then out[#out + 1] = id end end
  return #out > 0 and out or nil
end
function M.restoreMoves(mem)
  local XB = require("src.xd.XdBattle")
  local d = XB.lastData21
  local decks = d and d.xd and d.xd.decks
  local own = decks and M.ownMoves(decks.DarkPokemon, mem.shadow, decks.Story)
  if own then mem.moves = own; M.stats.restored = (M.stats.restored or 0) + 1 end
  return own
end

-- the EVs: every member that gets EXP gains the foe's yields (Xd21StoryImport evYield; Colosseum's Ev49 caps);
-- a Shadow member (its EXP stored) gains none. A cache without the yields (v21) gains nothing.
function M.gainEvs(events, foe, cache)
  local r21 = cache and require("src.xd.Xd21StoryImport").load(cache)
  local y = r21 and r21.evYield and foe and r21.evYield[foe.species]
  if not y then return 0 end
  local EV = require("src.colosseum.battle.Ev49")
  local n = 0
  for _, e in ipairs(events or {}) do
    local mem = e.t == "exp19" and e.mon and e.mon.src and e.mon.src.member
    if mem then mem.evs = mem.evs or { 0, 0, 0, 0, 0, 0 }; n = n + EV.add(mem.evs, y) end
  end
  M.stats.evs = (M.stats.evs or 0) + n
  return n
end

-- (pure) the EXP events split: a Shadow member's points are stored, the rest shown
function M.split(events)
  local out = {}
  for _, e in ipairs(events or {}) do
    local mem = e.mon and e.mon.src and e.mon.src.member
    if e.t == "exp19" and M.isShadow(mem) then
      mem.storedExp = (mem.storedExp or 0) + (e.amount or 0)
      M.stats.stored = M.stats.stored + (e.amount or 0)
    else out[#out + 1] = e end
  end
  return out
end

local function speciesRow(species)
  local XB = require("src.xd.XdBattle")
  local d = XB.lastData21
  return d and d.xd and d.xd.species and d.xd.species[species]
end

-- a started battle's members: growth groups / EXP / yields from XD's own rows (Battle19's setup
-- read Colosseum's summary rows, absent on an XD cache: group 0, yield 60)
function M.fix(b, f)
  local XB = require("src.xd.XdBattle")
  local okD, d = pcall(XB.data, f)
  if not (okD and d and d.xd and d.xd.species and b.b) then return end
  XB.lastData21 = d
  local r21 = require("src.xd.Xd21StoryImport").load(f.cache)
  local yields = r21 and r21.baseExp or {}
  for k = 1, 2 do
    for _, m in ipairs(b.b.sides[k].party or {}) do
      local sp = d.xd.species[m.species]
      if sp then
        m.growth = sp.g or 0
        if k == 2 then m.baseExp = yields[m.species] or m.baseExp
        else
          M.seed(m, m.src and m.src.member, sp)
          M.stats.seeded = M.stats.seeded + 1
        end
      end
    end
  end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local XB = require("src.xd.XdBattle")
  for k, v in pairs(M.FIGHT) do if XB.FIGHT_IDS[k] == nil then XB.FIGHT_IDS[k] = v end end
  local oNew = XB.new
  XB.new = function(f, id, opts)
    local b, err = oNew(f, id, opts)
    if b then pcall(M.fix, b, f) end
    return b, err
  end
  local B19 = require("src.colosseum.battle.Battle19")
  if not B19._xd21 then
    B19._xd21 = true
    local oExp = B19.expEvents
    B19.expEvents = function(self, foe)
      local ev = oExp(self, foe)
      if self.xd then
        local out = M.split(ev)
        pcall(M.gainEvs, out, foe, self.f and self.f.cache)
        return out
      end
      return ev
    end
  end
  local BA = require("src.colosseum.battle.BattleApp")
  if not BA._xd21 then
    BA._xd21 = true
    local oWB = BA.writeBack
    BA.writeBack = function(self, ...)
      local keep = {}
      for _, m in ipairs(self.b and self.b.sides[1].party or {}) do
        local mem = m.src and m.src.member
        if mem then keep[mem] = { exp = mem.exp, stored = mem.storedExp } end
      end
      local r = oWB(self, ...)
      for mem, k in pairs(keep) do
        if mem.exp == nil then mem.exp = k.exp end
        if k.exp and mem.exp and mem.exp < k.exp then mem.exp = k.exp end -- points never go back
      end
      return r
    end
  end
  if not BA._xd21name then
    BA._xd21name = true
    -- the loss lines (20024 "is out of usable POKeMON!" / 20025 "whited out!") name the player: XD's, not WES
    local oPush = BA.push
    BA.push = function(self, e)
      if e and (e.id == BA.TEXT.OUT or e.id == BA.TEXT.WHITED) and e.vars and e.vars[0x13] == "WES" then
        local sc = self.f and self.f.scripts
        if self.xd and sc and sc.state and self.f.cache then
          local ok, nm = pcall(require("src.xd.XdState").playerName, sc.state, self.f.cache)
          if ok and type(nm) == "string" and nm ~= "" then e.vars[0x13] = nm end
        end
      end
      return oPush(self, e)
    end
  end
  local X8 = require("src.xd.Xd8Field")
  if not X8._xd21 then
    X8._xd21 = true
    local oP = X8.purify
    X8.purify = function(mem, st)
      local ok = oP(mem, st)
      if ok and not require("src.xd.XdBattle").lastData21 then pcall(function() require("src.xd.XdBattle").lastData21 = require("src.xd.XdBattle").data(s.f) end) end -- xd20 (r26 story): a purification before any battle of the run had no data: no EXP growth row, no moves restored
      if ok then pcall(M.release, mem, speciesRow(mem.species)); pcall(M.restoreMoves, mem) end
      return ok
    end
  end
end

return M
