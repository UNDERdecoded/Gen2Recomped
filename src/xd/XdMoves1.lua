-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, round xdmoves1: WHICH SEQUENCE-TABLE ROW A MOVE PLAYS (XD battles only).
--
-- FROM DATA (Dolphin RAM, the sim battle state mv0 MEM1: XD's move table, 0x38-byte rows from 0x80BBB4D0, the row read
-- by the move getters at 0x8013DFEC (count [r13-0x7630], base [r13-0x762C])): every move row carries two u16 ids,
-- +0x1E = the move's own id and +0x34 = its ANIMATION row. They agree for moves 1..354; the Shadow moves are shifted
-- by one (355 is an empty placeholder row with +0x34 = 0):
--   356 SHADOW BLITZ +0x34 355 (wzx_darkattack), 357 SHADOW RUSH 356 (darkrush2), 358 SHADOW BREAK 357 (darkbreak),
--   359 SHADOW END 358 (darkend) ... 372 SHADOW SHED 371 (darkremove), 373 SHADOW HALF 372 (darkhalf).
-- The move -> sequence table (Wzx33Import, 0x1C-byte rows) ends at row 372, its keys run 2000 + row = the moves'
-- name ids (SHADOW BREAK 2357, SHADOW HALF 2372), and the sequence names match the moves' Japanese names only under
-- +0x34. The port indexed the table by the move id: every Shadow move played its neighbour's sequence (SHADOW BREAK
-- played darkend, SHADOW SKY darkhold, ...) and SHADOW HALF had no sequence at all. The code site that reads +0x34
-- for the table is NOT traced (no direct lhz 0x34 after the getter; data-derived rule).
-- The cache (v33) does not keep +0x34: M.seqRow uses the row's `anim` field when a later cache carries it (V34
-- candidate), else the measured rule (356..373 -> move - 1).
-- XDMOVES1ROW=0 (env) or M.ROW1 = false: the old row (= the move id).

local M = {}
M.ROW1 = not (os.getenv and os.getenv("XDMOVES1ROW") == "0")
M.SHADOW_FIRST, M.SHADOW_LAST = 356, 373 -- FROM DATA (RAM rows' animation u16 at 0-based +0x32 = id - 1; xdmoves3: was written "+0x34", corrected per XD-CACHE-34)
M.stats = { remapped = 0 }

-- (pure) the sequence-table row of an XD move; moveRow = the battle data's move row (may carry `anim`)
function M.seqRow(move, moveRow)
  if type(move) ~= "number" then return move end
  if moveRow and type(moveRow.anim) == "number" and moveRow.anim > 0 then return moveRow.anim end
  if move >= M.SHADOW_FIRST and move <= M.SHADOW_LAST then return move - 1 end
  return move
end

local function moveRow(self, move)
  local ok, d = pcall(function() return self.f and require("src.xd.XdBattle").data(self.f) end)
  local doc = ok and type(d) == "table" and d.xd or nil
  return doc and doc.moves and doc.moves[move] or nil
end

-- THE STATUS MOVES' DEFENDER SEQUENCE (xdmoves1 item 2). MoveFx1 starts a move's kind-2 (defender's) sequence on the
-- target's DAMAGE motion; a move that does no damage (THUNDER WAVE, TOXIC, SLEEP POWDER, CONFUSE RAY, STRING SHOT,
-- SCREECH ...) has no damage motion, so its kind-2 sequence (61 of XD's 1..354 have one) never played. FROM CODE
-- (Colosseum's start.dol, battle/fx/Class5): the DEFAULT effect class 0x80211040 plays the attacker's kind 1 (waited)
-- and then the defender's kind 2 whether or not the move hits for damage; TARGET STATUS / SELF / NONE / the other read
-- classes do not. XD's own class table is NOT located (the XD cache has no `classes`; the Colosseum pattern at
-- 0x8035C430 has no XD twin found yet): M.STATUS_DEF = the 45 of those 61 moves whose Colosseum class is DEFAULT
-- (COLOSSEUM-DERIVED; SCARY FACE / SANDSTORM / SLEEP TALK / HAIL = TARGET STATUS, MIMIC / SKETCH / TRICK / SKILL SWAP
-- / CURSE / PERISH SONG / SPIKES / IMPRISON / PAIN SPLIT / SNATCH / MIRROR MOVE / NATURE POWER = other classes, left).
-- Started at the first event after the attack motion that is not the target's damage motion; a miss / failure line
-- first (30014 missed, 30019 "It doesn't affect", 30279 "But it failed!" - the port's ids, XdBattle.FIGHT_IDS) drops it
-- (RECONSTRUCTED: the game's effect call is per hit target; its failure path is not traced).
-- XDMOVES1STATUS=0 (env) or M.STATUS2 = false: before.
M.STATUS2 = not (os.getenv and os.getenv("XDMOVES1STATUS") == "0")
M.STATUS_DEF = {}
for _, m in ipairs({ 18, 28, 46, 48, 50, 73, 77, 78, 79, 81, 86, 92, 95, 103, 108, 109, 139, 142, 147, 148, 169, 170, 171,
  178, 180, 186, 193, 199, 207, 212, 213, 227, 230, 259, 260, 261, 269, 281, 297, 298, 316, 319, 320, 321, 335 }) do M.STATUS_DEF[m] = true end
-- xdmoves4: non-damaging moves of the other XD classes whose singles call plays the defender's kind 2 too.
-- FROM CODE: SPIKES 0x8022C048 (SPIKES, SHADOW SHED; no partner = kind 1 waited + kind 2 on the defender, every call)
-- and IMPRISON 0x8022B88C (kind 2 on the foe slots 0xF / 0x10 - in singles the defender). FROM CODE + DOLPHIN (mv0,
-- SINGLES, frames moves1/out/xm4_dol_*.jpg): the BOOM layout 0x8022BE50 / 0x8022BEEC starts kind 2 only on a later
-- call (index >= 1) and the script makes it: PAIN SPLIT (kind 2 on METAGROSS), PERISH SONG (kind 2 on the user, then on
-- the foe: M.K2SELF). CURSE (non-ghost) shows its kind 1 only in Dolphin -> left out. XDMOVES4K2=0 = before.
M.K2X = not (os.getenv and os.getenv("XDMOVES4K2") == "0") -- xdmoves4
M.K2X_MOVES = { [191] = true, [372] = true, [286] = true, [220] = true, [195] = true } -- xdmoves4
M.K2SELF = { [195] = true } -- xdmoves4
-- xdmoves6: the chained (foe's) kind 2 is held like the user's: the event waits for its end too. Before, eventDone let
-- the line event finish the moment the foe's sequence started, so the next move's line + camera cut came at once and the
-- chained rings played behind the next move (run x4 m3_220: horobinouta_damage@0, next line the same frame;
-- Dolphin xm4_dol_perish_b: foe rings f304-388, the next move's line at f402). XDMOVES6HOLD=0 = before.
M.K2HOLD6 = not (os.getenv and os.getenv("XDMOVES6HOLD") == "0") -- xdmoves6
-- (pure) xdmoves6: the first live active battler (with an actor) on the side that does not hold `user`
function M.foe6(self, user)
  local sides = self and self.b and self.b.sides
  if not sides then return nil end
  for si = 1, 2 do
    local sd, mine = sides[si], false
    for _, m in ipairs(sd and sd.active or {}) do if m == user then mine = true end end
    if sd and not mine then
      for _, m in ipairs(sd.active or {}) do if (m.hp or 0) > 0 and self.actors and self.actors[m] then return m end end
    end
  end
  return nil
end
-- xdmoves7: BOOM-class status moves (PERISH SONG: XD class 0x8022BEEC + a kind 2 the port plays, M.K2X_MOVES): the
-- attack event unwaited and the kind 2 deferred to the end of the next line (BA:eventDone below). XDMOVES7BOOM=0 = before.
M.BOOM7 = not (os.getenv and os.getenv("XDMOVES7BOOM") == "0")
function M.boom7(self) -- (pure on self.fx1move) the current move is a BOOM-class move whose kind 2 the port starts
  local mv = self and self.fx1move and self.fx1move.move
  return type(mv) == "number" and M.K2X and M.K2X_MOVES[mv] == true and M.xdClass(mv) == M.XDC.BOOM or false
end
function M.boomDefer7(self, p, e, fn)
  if not (M.BOOM7 and self and self.xd17 and e and M.boom7(self)) then return false end
  e.xm7k2 = { p = p, fn = fn, att = p and p.xm1 and p.xm1.fx1seq }
  M.stats.boom7defer = (M.stats.boom7defer or 0) + 1
  return true
end
M.MISS_LINE = 30014
M.NO_SEQ_LINES = { [30014] = true, [30019] = true, [30279] = true }
local function noSeq(e) return e and e.t == "msg" and (M.NO_SEQ_LINES[e.id] or e.miss14) and true or false end

-- XD'S OWN EFFECT-CLASS TABLE (xdmoves2 item 2; FROM CODE, XD start.dol in Dolphin RAM, the sim battle state mv0).
-- 0x80215D98 (the battle script's move-animation command) calls 0x801F03AC(move, attacker, defender, index) with
-- index = the battle byte +0x160A1 (both it and the charge byte +0x16002 go up by one after every call; reset
-- together at 0x8020E204 / 0x8020F634 / 0x8020FA60 - so the index counts the move's animation calls: a later hit or
-- target is index >= 1). 0x801F03AC reads the move's row of the 0x18-byte table at 0x803FCC88, indexed by the MOVE
-- ID (+0x1E of the move row, NOT the +0x34 animation row; getter 0x8013E2A4 -> 0x8013E018), calls +0x14 then
-- +0x10 = the CLASS function (Colosseum's twin is the 0x14-byte table 0x8035C430, battle/fx/Class5). Read:
--   0x8022C46C DEFAULT (252 moves): index 0: load kind 1 (attacker) + kind 2 (defender), start kind 1 WAITED
--     (0x8022C5D4 flag 1) then kind 2 (0x8022C580); index >= 1: the defender's kind 2 ONLY. XD has NO separate
--     multi-hit class (Colosseum's 0x80210B08): every DEFAULT move's later hit plays the defender's sequence only.
--   0x8022C3C0 (SEISMIC TOSS, ROLLOUT, RETURN, PRESENT, FRUSTRATION, MAGNITUDE, PURSUIT): the same order (kind 1's
--     load passes 0 for the last argument).
--   0x8022C304 SELF (49): kind 3 on the attacker, NO wait (0x8022C52C flag 0). TELEPORT / DESTINY BOND / SNATCH
--     are SELF in XD.
--   0x8022C354 TWO-TURN (9: RAZOR WIND, FLY, SOLARBEAM, DIG, BIDE, SKULL BASH, SKY ATTACK, DIVE, BOUNCE): charge byte
--     != 1 -> kind 3 alone, no wait; == 1 -> DEFAULT (as Colosseum).
--   0x8022BDF4 TARGET STATUS (24): kind 1 on index 0 only, NO wait, no defender's sequence.
--   0x8022BF88 SCREENS (MIST, LIGHT SCREEN, REFLECT, HEAL BELL, SAFEGUARD, AROMATHERAPY): kind 3 on the attacker
--     (no wait) and, when the partner is up (0x80204A70), kind 3 on the partner too (the attacker's then waited) -
--     the port plays SELF (the singles reading).
--   0x8022C208 DRAIN (ABSORB, MEGA DRAIN, LEECH LIFE, GIGA DRAIN): index 0 = kind 1 (waited) + kind 2; index 1 = the
--     attacker's kind 3 (the return) -> battle/fx/Drain6's class.
--   0x8022C520 NONE (MIRROR MOVE, NATURE POWER, rows 0 / 355 / 374): a bare blr.
--   not ported (default order kept): 0x8022BEEC (SELFDESTRUCT, EXPLOSION, CURSE, PERISH SONG: index 0 starts kind 1
--     unwaited and only LOADS kind 2; index >= 1 starts kind 2), 0x8022C048 (SPIKES, SHADOW SHED)
--     [0x8022C140 COPY (MIMIC, DREAM EATER, SKETCH, TRICK, SKILL SWAP) ported by xdmoves3 -> Drain6 DREAM, below], and the one-move classes (TRANSFORM 0x8022BAF8, SUBSTITUTE
--     0x8022BA0C, PAIN SPLIT, HELPING HAND, WISH, MAGIC COAT, BRICK BREAK, IMPRISON).
-- The cache (v33) has no classes: the move lists below are this table's (V34 candidate: import it from start.dol).
-- XDMOVES2CLS=0 (env) or M.CLS2 = false: before (XD plays every move in the default order).
M.CLS2 = not (os.getenv and os.getenv("XDMOVES2CLS") == "0") -- xdmoves2
M.SHOT2 = not (os.getenv and os.getenv("XDMOVES2SHOT") == "0") -- xdmoves2: the status defender sequence's Xd40Cam shot (below)
M.WAIT3 = not (os.getenv and os.getenv("XDMOVES3WAIT") == "0") -- xdmoves3: status kind 2 after kind 1's end marker (below)
M.XDC = { DEFAULT = 0x8022C46C, DEFAULT2 = 0x8022C3C0, SELF = 0x8022C304, TWO_TURN = 0x8022C354, TARGET_STATUS = 0x8022BDF4,
  SCREEN = 0x8022BF88, DRAIN = 0x8022C208, NONE = 0x8022C520, BOOM = 0x8022BEEC, COPY = 0x8022C140, SPIKES = 0x8022C048 }
local XD_LISTS = {
  SELF = { 14, 74, 96, 97, 100, 104, 105, 106, 107, 110, 111, 112, 114, 116, 133, 135, 151, 156, 159, 160, 176, 182, 194, 197, 203,
    208, 226, 234, 235, 236, 244, 254, 256, 266, 268, 274, 275, 278, 287, 289, 293, 294, 300, 303, 334, 336, 339, 347, 349 },
  TARGET_STATUS = { 39, 43, 45, 118, 134, 137, 150, 184, 187, 201, 204, 214, 240, 241, 248, 258, 272, 288, 298, 313, 322, 346, 353, 367 },
  TWO_TURN = { 13, 19, 76, 91, 117, 130, 143, 291, 340 },
  DEFAULT2 = { 69, 205, 216, 217, 218, 222, 228 },
  SCREEN = { 54, 113, 115, 215, 219, 312 },
  DRAIN = { 71, 72, 141, 202 },
  NONE = { 0, 119, 267, 355, 374 },
  BOOM = { 120, 153, 174, 195 },
  COPY = { 102, 138, 166, 271, 285 },
  SPIKES = { 191, 372 },
}
M.XD_CLASS = {}
for k, l in pairs(XD_LISTS) do for _, m in ipairs(l) do M.XD_CLASS[m] = M.XDC[k] end end
for m, c in pairs({ [144] = 0x8022BAF8, [164] = 0x8022BA0C, [220] = 0x8022BE50, [270] = 0x8022BD30, [273] = 0x8022BCE0,
  [277] = 0x8022BC74, [280] = 0x8022BBF8, [286] = 0x8022B88C }) do M.XD_CLASS[m] = c end

-- (pure) XD's class function of a move id (1..373; unlisted = DEFAULT)
function M.xdClass(move)
  if type(move) ~= "number" or move < 0 or move > 374 then return nil end
  local t = M.importedClasses -- xdmoves3: cache v34's doc.moveClasses (start.dol 0x803FCC88 +0x10); v33 = the lists above
  if t and type(t[move]) == "number" and t[move] ~= 0 then return t[move] end
  return M.XD_CLASS[move] or M.XDC.DEFAULT
end
-- xdmoves3: pick up the imported class table from a battle's doc (nil / absent on a v33 cache -> the lists)
function M.useDoc(f)
  local ok, d = pcall(function() return f and require("src.xd.XdBattle").data(f) end)
  local doc = ok and type(d) == "table" and d.xd or nil
  local t = doc and type(doc.moveClasses) == "table" and doc.moveClasses or nil
  M.importedClasses = t
  return t ~= nil
end
-- (pure) the Colosseum class (battle/fx/Class5 / Drain6 constants) that plays the same order; nil = keep the default
local COLO = { [M.XDC.DEFAULT] = 0x80211040, [M.XDC.DEFAULT2] = 0x80211040, [M.XDC.SELF] = 0x80210E5C, [M.XDC.SCREEN] = 0x80210E5C,
  [M.XDC.TWO_TURN] = 0x80210EC8, [M.XDC.TARGET_STATUS] = 0x8020FAC0, [M.XDC.NONE] = 0x80211164, [M.XDC.DRAIN] = 0x80210D04,
  -- xdmoves3 (FROM CODE): COPY 0x8022C140 (MIMIC, DREAM EATER, SKETCH, TRICK, SKILL SWAP) = index 0: load kinds 1/2/3,
  -- kind 1 waited then kind 2; index 1: the attacker's kind 3 unwaited (0x8022C52C) - Colosseum's DREAM 0x80210BF8
  -- order without the ooze check (Drain6; its kind 3 rides the user's HP-raise event, so only DREAM EATER gets one)
  [M.XDC.COPY] = 0x80210BF8 }
function M.coloClass(move) local c = M.xdClass(move); return c and COLO[c] or nil end
-- (pure) a later animation call (index >= 1) plays the defender's kind 2 only
function M.laterDefenderOnly(move) local c = M.xdClass(move); return c == M.XDC.DEFAULT or c == M.XDC.DEFAULT2 end
local function isXd(f) return type(f) == "table" and type(f._xdBattle) == "table" end
M.isXd = isXd

-- (pure) a non-damaging move whose defender sequence the default order plays: with XD's class table (M.CLS2) the
-- Colosseum-derived list less the moves XD does not put in DEFAULT (TEETER DANCE is TARGET STATUS in XD) -- xdmoves2
function M.statusDef(move)
  if M.K2X and M.K2X_MOVES[move] then return true end -- xdmoves4
  if not M.STATUS_DEF[move] then return false end
  if M.CLS2 then local c = M.xdClass(move); return c == M.XDC.DEFAULT or c == M.XDC.DEFAULT2 end
  return true
end

-- (pure) does event e end the wait for a status move's defender sequence? (pend = self.fx1pend with .xm1 = the attack event)
function M.firesOn(pend, e)
  if not (pend and pend.xm1 and e) or e == pend.xm1 then return false end
  if e.t == "motion" and e.motion == "damage" then return false end
  if noSeq(e) then return false end
  return true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  local oEv = MF.onEvent
  MF.onEvent = function(self, e, ...)
    if M.STATUS2 and self and self.xd17 and self.fx1pend and self.fx1pend.xm1 then
      local p = self.fx1pend
      if noSeq(e) then self.fx1pend = nil; M.stats.statusMiss = (M.stats.statusMiss or 0) + 1
      elseif M.firesOn(p, e) then
        self.fx1pend = nil
        local function startK2(self, p) -- xdmoves7: the kind-2 start, now also called deferred (BOOM class: M.boomDefer7)
        local a = p.mon and self.actors and self.actors[p.mon]
        -- xdmoves4 (Dolphin mv0 p2): PERISH SONG's kind 2 plays on the USER first, then on the foe (chained in eventDone)
        if M.K2X and a and self.fx1move and M.K2SELF[self.fx1move.move] and p.user and self.actors[p.user] then
          self.xm4next = { id = p.id, mon = p.mon, user = p.user }
          a = self.actors[p.user]; M.stats.k2self = (M.stats.k2self or 0) + 1
        end
        local s = a and require("src.colosseum.battle.fx.SeqPlayer1").new(self, p.id, a, self.actors[p.user])
        if s and self.xm4next and not self.xm4next.after then self.xm4next.after = s end -- xdmoves4
        if s then self.fx1seqs = self.fx1seqs or {}; self.fx1seqs[#self.fx1seqs + 1] = s; M.stats.status2 = (M.stats.status2 or 0) + 1
          -- xdmoves3: the kind 2 is started by 0x8022C580 like a damage sequence: the same clock (half-tick words, shift)
          if M.WAIT3 then pcall(require("src.xd.Xd56Timing").retime, self, s, "damage"); M.stats.status2Retimed = (M.stats.status2Retimed or 0) + 1 end
          do local s1 = p.xm1 and p.xm1.fx1seq
            if s1 and s1.t0 then M.stats.st2fire = ("%d/%s"):format(math.floor((self.t - s1.t0) * require("src.colosseum.battle.fx.SeqPlayer1").TICK + 0.5), tostring(s1.waitLen)) end end
          -- every sequence start places its camera shot (0x801DBCCC -> 0x801D30BC, MoveFx1's note): the hit shot on the target
          local C = require("src.colosseum.battle.Cam36Battle")
          local okD, CD = pcall(function() return require("src.colosseum.battle.BattleCam36").data(self.f) end)
          local seq = okD and CD and CD.seqs and CD.seqs[p.id]
          local side = (self.xm4next and self.xm4next.after == s) and (type(p.user) == "table" and p.user.side or 1) or (p.mon.side or 2) -- xdmoves4
          if seq and not C.OFF then pcall(C.start, self, a, side, seq, "damage"); M.stats.status2Shots = (M.stats.status2Shots or 0) + 1 end
          -- xdmoves2: XD's code-built shot (Xd40Cam: sequences with no camera rows, e.g. THUNDER WAVE's denjiha_damage)
          -- is placed only for sequences started at motion events; this one starts at a later event, so the camera
          -- stayed on the attacker (Dolphin auS D1395-1455: the cut to METAGROSS with the purple ring)
          local okX, act = false, nil
          if M.SHOT2 then okX, act = pcall(function() return require("src.xd.Xd40Cam").start(self, s, "damage") end) end
          if okX and act then M.stats.status2X40 = (M.stats.status2X40 or 0) + 1 end
        end
        end -- startK2 (xdmoves7)
        if not M.boomDefer7(self, p, e, startK2) then startK2(self, p) end -- xdmoves7
      end
    end
    local r = oEv(self, e, ...)
    if M.STATUS2 and self and self.xd17 and e and e.t == "motion" and (e.motion == "attack" or e.motion == "special")
      and self.fx1pend and not self.fx1pend.xm1 and self.fx1move and M.statusDef(self.fx1move.move) then self.fx1pend.xm1 = e end
    return r
  end
  -- xdmoves2: XD's class table for battle/fx/Class5 (and Drain6 / Spread4 through it) in XD battles
  local C5 = require("src.colosseum.battle.fx.Class5")
  if not C5._xdmoves2 then
    C5._xdmoves2 = true
    local oOf, oLater = C5.of, C5.laterHitDefenderOnly
    C5.of = function(f, move, ...)
      if M.CLS2 and isXd(f) then
        if M._docF ~= f then M._docF = f; M.stats.clsImported = M.useDoc(f) and 1 or 0 end -- xdmoves3
        local c = M.coloClass(move); M.stats.cls2 = (M.stats.cls2 or 0) + 1; return c end
      return oOf(f, move, ...)
    end
    C5.laterHitDefenderOnly = function(f, move, ...)
      if M.CLS2 and isXd(f) then return M.laterDefenderOnly(move) end
      return oLater(f, move, ...)
    end
    -- the one-turn two-turn move (Class5's compressed order: the charge, then the attack held in e.fx5next): XD's
    -- Xd56Timing ends the attacker's event at the CHARGE sequence's end marker from outside Class5's eventDone, so the
    -- held attack never started (run v2: FLY / RAZOR WIND played the charge then straight the damage). Installed after
    -- Xd56Timing (Xd17Battle.install order), i.e. outside it: start the held attack here as Class5 does.
    local BA = require("src.colosseum.battle.BattleApp")
    local oDone = BA.eventDone
    function BA:eventDone(e, dt, ...)
      local done = oDone(self, e, dt, ...)
      -- xdmoves7: BOOM class (0x8022BEEC, FROM CODE above: index 0 starts kind 1 UNWAITED, only loads kind 2): the attack
      -- event ends as soon as kind 1 is running - the script goes straight on to the next line (PERISH SONG: Dolphin
      -- xm4_dol_perish_a "All affected..." at f100, kind 1's orb f120-180 under it; the port held the line to kind 1's
      -- end marker, f167 after the "used" line). The deferred kind 2 (M.boomDefer7) starts when that line is done and
      -- kind 1 has reached its end marker (Dolphin: line gone f160, the user's rings f190+; RECONSTRUCTED: the index-1
      -- call's own wait is not traced).
      if M.BOOM7 and self.xd17 and e and not done and self.fx1pend and self.fx1pend.xm1 == e and M.boom7(self) and e.fx1seq then
        M.stats.boom7att = (M.stats.boom7att or 0) + 1
        return true
      end
      if M.BOOM7 and done and self.xd17 and e and e.xm7k2 then
        local d = e.xm7k2
        -- the line's own wait is over: its window closes (Xd40Text CLOSE27's mark) while the kind 2s play under no text
        -- (Dolphin perish_a: text gone f160, the user's rings f190-220 with no window)
        if e.t == "msg" and type(self.msg) == "table" then local okT, XT = pcall(require, "src.xd.Xd40Text"); if okT and XT.CLOSE27 then self.msg.closed27 = true end end
        local SP = require("src.colosseum.battle.fx.SeqPlayer1")
        local s1 = d.att
        local need = s1 and (s1.waitLen or s1.len) or 0
        if s1 and s1.t0 and (self.t - s1.t0) * SP.TICK < need and (self.t - s1.t0) < 12 then M.stats.boom7wait = (M.stats.boom7wait or 0) + 1; return false end
        e.xm7k2 = nil
        local okK, errK = pcall(d.fn, self, d.p)
        if not okK then M.lastError = tostring(errK) end
        M.stats.boom7k2 = (M.stats.boom7k2 or 0) + 1
        return false
      end
      -- xdmoves3: a DEFAULT status move (0x8022C46C) starts kind 1 WAITED (0x8022C5D4 flag 1) and only then kind 2:
      -- hold the attack event to the attacker sequence's end marker (Xd56Timing's waitLen) - the port's motion mark
      -- ended it earlier and the defender's sequence (fired at the next event) came early (THUNDER WAVE, run v5)
      if done and M.WAIT3 and self.xd17 and e and self.fx1pend and self.fx1pend.xm1 == e then
        local s = e.fx1seq
        if s and s.xd56 and s.waitLen and (self.t - s.t0) * require("src.colosseum.battle.fx.SeqPlayer1").TICK < s.waitLen then
          M.stats.wait3 = (M.stats.wait3 or 0) + 1
          return false
        end
      end
      -- xdmoves4: PERISH SONG - hold until the user's kind 2 ends, then the foe's (Dolphin p2: user f120-290, foe f304-388)
      if done and M.K2X and self.xd17 and self.xm4next then
        local n = self.xm4next
        local SP = require("src.colosseum.battle.fx.SeqPlayer1")
        if n.after and (self.t - n.after.t0) * SP.TICK < (n.after.len or 0) and (self.t - n.after.t0) < 12 then return false end
        self.xm4next = nil
        -- xdmoves6: PERISH SONG's sim event names the USER as its target (run x6: both kind 2s played on EEVEE, the chained
        -- shot framed the user); the second one belongs to the foe (Dolphin xm4_dol_perish_b f304-388: METAGROSS).
        -- Singles: the first live active battler of the other side (doubles: the game's per-slot calls are not traced).
        if M.K2HOLD6 and n.mon and n.mon == n.user then
          local f6 = M.foe6(self, n.user)
          if f6 then n.mon = f6; M.stats.k2foe6 = (M.stats.k2foe6 or 0) + 1 end
        end
        local a = n.mon and self.actors and self.actors[n.mon]
        local ok, s = false, nil
        if a then ok, s = pcall(SP.new, self, n.id, a, self.actors[n.user]) end
        if ok and s then
          self.fx1seqs = self.fx1seqs or {}; self.fx1seqs[#self.fx1seqs + 1] = s
          if M.WAIT3 then pcall(require("src.xd.Xd56Timing").retime, self, s, "damage") end
          local C = require("src.colosseum.battle.Cam36Battle")
          local okD, CD = pcall(function() return require("src.colosseum.battle.BattleCam36").data(self.f) end)
          local seq = okD and CD and CD.seqs and CD.seqs[n.id]
          if seq and not C.OFF then pcall(C.start, self, a, n.mon.side or 2, seq, "damage") end
          if M.SHOT2 then pcall(function() return require("src.xd.Xd40Cam").start(self, s, "damage") end) end
          M.stats.k2chain = (M.stats.k2chain or 0) + 1
          if M.K2HOLD6 then self.xm6hold = { s = s, t0 = self.t } end -- xdmoves6
          return false
        end
      end
      if done and self.xm6hold then -- xdmoves6: the chained foe sequence holds the event to its end (12 s cap, as the user's)
        local h = self.xm6hold
        local SP = require("src.colosseum.battle.fx.SeqPlayer1")
        if M.K2HOLD6 and self.xd17 and (self.t - h.s.t0) * SP.TICK < (h.s.len or 0) and (self.t - h.t0) < 12 then
          M.stats.k2hold6 = (M.stats.k2hold6 or 0) + 1; return false end
        self.xm6hold = nil
      end
      if done and M.CLS2 and self.xd17 and e and e.fx5next and not C5.OFF then
        local n = e.fx5next
        e.fx5next = nil
        local SP = require("src.colosseum.battle.fx.SeqPlayer1")
        local ok, s = pcall(SP.new, self, n.id, n.user, n.tgt)
        if ok and s then
          self.fx1seqs = self.fx1seqs or {}
          self.fx1seqs[#self.fx1seqs + 1] = s
          e.fx1seq = s
          s.move, s.moveKind = n.move, 1
          local motion = s.def and s.def.kind
          do local okW, w = pcall(require("src.colosseum.battle.fx.Fx6").motionWord, n.user, motion); if okW then motion = w end end
          if motion and motion >= 1 and motion <= 15 then pcall(require("src.colosseum.battle.fx.SnagFx1").playMotion, self, n.user, motion) end
          local C = require("src.colosseum.battle.Cam36Battle")
          local okD, CD = pcall(function() return require("src.colosseum.battle.BattleCam36").data(self.f) end)
          local seq = okD and CD and CD.seqs and CD.seqs[n.id]
          if seq and not C.OFF then pcall(C.start, self, n.user, n.side or 1, seq, n.motion) end
          M.stats.held2 = (M.stats.held2 or 0) + 1
          return false
        end
      end
      return done
    end
  end
  local oRow = MF.row
  MF.row = function(self, move, ...)
    if M.ROW1 and self and self.xd17 then
      local D = require("src.colosseum.battle.fx.SeqPlayer1").data(self.f)
      if not (D and D.moveKeys) then
        local r = M.seqRow(move, moveRow(self, move))
        if r ~= move then M.stats.remapped = M.stats.remapped + 1 end
        return r
      end
    end
    return oRow(self, move, ...)
  end
end

return M
