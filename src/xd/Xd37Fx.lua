-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 37 (XD BATTLE-FX, -- xd37b): battle sequence fixes measured against Dolphin (kit
-- scratch_claude/xd/bfx1: battle 224 NAPS by a battle-id swap; frames b224i = the spot scene, sn9 = the snag).
-- Installed by Xd17Battle.install (one tagged line). XD battles only (app.xd17); Colosseum's paths untouched.
--
-- 1. THE GENERATOR SCALE (FROM CODE): a sequence's particle record is started by 0x801DAD20.. which takes
--    0x801D42C4 (handler, (record flags & 0x10000000) == 0) - the battler's SIZE-CLASS scale (handler +0x50: -2 / -1 /
--    1 / 2 / 3 / else = 0.5 / 0.75 / 1.333 / 2 / 3.25 / 1, the same table the sequence camera uses: colosseum_cam36.lua
--    evo34, Xd34EvoCam) - as the generator's scale (0x801DB624 / 0x801DBF4C do the same for model scenes). Round 17 used
--    Colosseum's Place2 table, which the XD cache does not carry: XD particles always drew at scale 1 (TEDDIURSA's aura
--    a third too big). Not modelled: the flag-bit-clear branch's per-species override 0x801122E4.
-- 2. THE SNAG THROW (user: "michael doesnt play the right animation"): wzx_snatch_attack_* heads carry motion 7; on the
--    player's REACTION model (pkx_rinto_1102 / _2102: the spot scene's 0x42 / 0x43) row 7 = clip 63 (150 frames: the
--    Snag Machine charge, the throw, the hand out). The port's trainer model has no row 7: the reaction model stands in
--    for the trainer through the throw, as Xd22Spot does for the look.

local M = { ON = true, stats = { scaled = 0, throws = 0 } }

-- (pure) the size-class scale for a class (ev = cam36 evo34 or nil)
function M.classScale(ev, cls)
  local t = ev and ev.size
  if not t then return 1 end
  return t[cls or 0] or t[0] or 1
end

function M.scaleFor(app, s)
  local f = app and app.f
  local a = s and s.a
  if not (f and a and a.archive) then return nil end
  local E = require("src.xd.Xd30Evo")
  local okK, ev = pcall(E.evoK, f)
  local cls = a.info and tonumber(a.info.size)
  if cls == nil then local okC, c = pcall(E.sizeClass, f, a.archive); cls = okC and c or 0 end
  return M.classScale(okK and ev or nil, cls)
end

-- 3. THE BALL'S SHOTS: the snag / catch steps' sequences with head flag 4 (land, shake, miss, caught) carry WORLD-placed
--    camera animations aimed at the world origin, where the game's ball lands; the port's ball scenes ride the POKeMON
--    (SeqPlayer1's anchors), which stands elsewhere - the shots showed an empty field and a speck of a ball ("the ball
--    doesn't shake, disappears"). The shot is moved onto the POKeMON. RECONSTRUCTED placement (the game's world spot of
--    the target is not read).
function M.worldAt(self, s)
  if not (M.ON and self and self.xd17 and s and s.def and s.a) then return nil end
  local nm = tostring(s.def.name or "")
  if not (nm:find("^wzx_snatch_") or nm:find("^wzx_yasei_") or nm:find("ball_land") or nm:find("_shake") or nm:find("_miss") or nm:find("_get")) then return nil end
  M.stats.worldShots = (M.stats.worldShots or 0) + 1
  return s.a.x or 0, s.a.z or 0
end

-- the throw: the reaction model in the trainer's place playing the head's motion (row 7) for the throw step
M.THROW_STEPS = { attack = true, throw = true }
function M.throwStart(self, e)
  local s = e.fx1seq
  local tr = self.trainers and self.trainers[1]
  if not (s and tr and s.a == tr) then return end
  local Spot = require("src.xd.Xd22Spot")
  if self.spotModel22 == nil then
    local ok, a = pcall(self.actorFor, self, Spot.modelFor(self.ownModel22), tr.x or 0, tr.z or 0, tr.facing or 180)
    self.spotModel22 = ok and a or false
  end
  local r = self.spotModel22 or nil
  local mot = tonumber(s.def and s.def.kind)
  if not (r and mot and r.info and r.info.mot and r.info.mot[mot]) then M.stats.noThrowRow = (M.stats.noThrowRow or 0) + 1; return end
  r.x, r.z, r.facing, r.hidden = tr.x or 0, tr.z or 0, tr.facing or 180, false
  self.actors.srRui = r
  tr.hidden = true
  s.a = r -- the sequence's joints (the ball in the hand) follow the throwing model
  do -- xd40b5: and the records' times come from the throwing model's row (pkx_rinto_1102 row 7: release word 458, Dolphin ~+115; the trainer's pkx_rinto_0101 row has 560 -> +140)
    local X17 = require("src.xd.Xd17Battle")
    local okD, D = pcall(X17.rowsDoc, self.f)
    local rows = okD and D and D.pkx and D.pkx[r.archive]
    if rows and rows[mot] and rows[mot].t then
      local nr = {}
      for k, v in pairs(s.row or {}) do nr[k] = v end
      nr.t = rows[mot].t -- only the timing words: the joint words stay the trainer row's (the hand joint the ball sits on)
      s.row = nr; pcall(X17.unshift, s); M.stats.rowSwap = (M.stats.rowSwap or 0) + 1
    end
  end
  local BA = require("src.colosseum.battle.BattleApp")
  BA.MOTION.throw37 = mot
  pcall(self.play, self, r, "throw37")
  r.once = true
  self.throw37 = { r = r, tr = tr }
  M.stats.throws = M.stats.throws + 1
  M.stats.throwClip = r.clipIx
end
function M.throwEnd(self)
  local t = self.throw37
  if not t then return end
  self.throw37 = nil
  t.r.hidden = true
  if self.actors.srRui == t.r then self.actors.srRui = nil end
  t.tr.hidden = false
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oNext = BA.next
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if M.ON and self.xd17 and e then
      if e.t == "snagseq" and e.who == "trainer" and M.THROW_STEPS[e.step] then pcall(M.throwStart, self, e)
      elseif self.throw37 and not (e.t == "snagseq" and e.who == "trainer") then
        -- the throw model stays through the flight (the game frees it after the snatch), then the trainer again
        if e.t ~= "snagseq" or e.step ~= "snatched" then pcall(M.throwEnd, self) end
      end
      -- the POKeMON breaks out: shown again with its POKE OUT step (the port left it hidden after a miss)
      if e.t == "snagseq" and e.showAt and e.mon and self.actors[e.mon] then self.actors[e.mon].hidden = false; M.stats.shown = (M.stats.shown or 0) + 1 end
    end
    return r
  end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oScale = SP.genScale
  SP.genScale = function(app, s)
    if M.ON and app and app.xd17 and s then
      if s.genScale37 == nil then
        local ok, k = pcall(M.scaleFor, app, s)
        s.genScale37 = ok and k or false
        if ok and k then M.stats.scaled = M.stats.scaled + 1 end
      end
      if s.genScale37 then return s.genScale37 end
    end
    return oScale(app, s)
  end
end

return M
