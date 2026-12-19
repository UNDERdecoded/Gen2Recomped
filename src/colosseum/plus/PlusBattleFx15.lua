-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 15 (user bugs 2026-12-17): + WILD BATTLES had NO BATTLE MUSIC, NO BATTLE TRANSITION and the
-- intro CAMERA did not look at the wild POKeMON. The same held for every + battle (trainers, gym leaders, bosses):
-- PlusBattle.start builds a SYNTHETIC battle row and calls BattleApp.new itself, so
--   * MUSIC: the battle's song is chosen at 0x8020DD80 (battle/Colo48 + Round49Import.songFor): the battle row's
--     +0x0C, else the stage (field) row's +0x0C, else the foe trainer's CLASS song. The synthetic row had +0x0C = 0,
--     most stages ("M1_out_bf", "M2_out_bf", "S1_out_bf" ...) have no song of their own and a synthetic trainer has
--     no class -> songFor's last resort, song row 1 = null_bgm_song: silence.
--   * TRANSITION: battle/fx/Trans7 hooks field/FieldBattle18.start (natives 102 / 152) and fx/Trans9 BATTLE MODE /
--     link battles - a + battle starts through neither, so it cut straight from the field to the battle (and back).
--   * CAMERA: round 10's wild intro played the send-out's OUT shot (Cam37's ball pair) without the ball: that shot
--     is placed for the ball's landing spot, not the POKeMON (the log: camera at 22,2,-32 while LOTAD stood at
--     0,0,-35) - it looked at the floor; and with no transition the first frames were that shot.
-- The fix (+ code only; no battle file changed):
--   * the synthetic battle row carries a SONG in +0x0C (`raw0c`) - Colo48 then starts it as for any disc battle
--     (the "music" step before the opening lines) and puts the field's song back after;
--   * the field -> battle TRANSITION by a transition row of the disc's table (colosseum_fx7, battle row +0x10):
--     fx/Trans7's own code (the field copy, the row's sound, the field part, the 1.0 s reveal, the 1.0 s fade to
--     black at the end and the 0.5 s fade back), started as fx/Trans9 starts a link battle's;
--   * the wild intro's camera: the game's own BATTLER SHOT at the wild POKeMON (the shot the idle / faint camera
--     uses, 0x801D30BC with no sequence: framed by the model's size class and box) from the first frame of the
--     reveal, held while "A wild X appeared!" shows, then the player's send-out as before.
-- THE CHOICES (proposals - the songs / rows are the disc's own, by number; change them here):
--   kind      song (colosseum_music row)                     transition (colosseum_fx7 row)
--   wild      24 battle2_song  (Mt. Battle's run of fights)   6 the field trainers' random swirl (238 disc battles)
--   trainer   26 battle5_song  (the disc's field trainers)    6 the same swirl (Pyrite's trainers: 6 / battle5)
--   leader  1095 battle8_song  (the disc's stronger trainers) 9 the ring (Mt. Battle / battle8 rows)
--   boss    1100 battle9plus_song (the disc's last bosses)     4 the ripple (the battle9plus boss rows)
-- "boss" = a + trainer with a phase rule (legends/LegendPhase) or `boss = true`, or any LEGENDARY species on the
-- foe side (wild or trainer: the Shadow legendary quests). A + trainer / encounter table may name its own
-- `music` (song row) and `transition` (fx7 row).

local M = {}
M.OFF = false
M.SONG = { wild = 24, trainer = 26, leader = 1095, boss = 1100 }
M.TRANS = { wild = 6, trainer = 6, leader = 9, boss = 4 }
M.WILD_CAM = "shot" -- "shot" (the battler shot), "out" (round 10's OUT shot), "none"
M.LEGENDARY = {}
for _, n in ipairs({ 144, 145, 146, 150, 151, 243, 244, 245, 249, 250, 251, 377, 378, 379, 380, 381, 382, 383, 384, 385, 386 }) do M.LEGENDARY[n] = true end
M.stats = { songs = 0, transitions = 0, cams = 0, backs = 0, err = nil, last = nil }

-- ---- pure ---------------------------------------------------------------------------------
local function anyLegend(mons)
  for _, m in ipairs(mons or {}) do if M.LEGENDARY[m.species] then return true end end
  return false
end

-- is ref a gym leader's trainer ref? (content.gyms[*].leader, plus `leaders` lists)
function M.isLeader(ref, content)
  for _, g in pairs(content and content.gyms or {}) do
    if g.leader == ref then return true end
    for _, l in ipairs(type(g.leaders) == "table" and g.leaders or {}) do if l == ref then return true end end
  end
  return false
end

-- "wild" | "trainer" | "leader" | "boss"
function M.classOf(spec, content)
  if not spec then return "trainer" end
  if spec.kind == "wild" then return anyLegend(spec.mons) and "boss" or "wild" end
  local t = content and content.trainers and content.trainers[spec.ref]
  if t and (t.boss == true or (type(t.phase) == "table" and #t.phase > 0)) then return "boss" end
  if anyLegend(spec.mons) then return "boss" end
  if M.isLeader(spec.ref, content) then return "leader" end
  return "trainer"
end

-- the data's own choice (the trainer row / the encounter table), else the class's
function M.songFor(spec, content)
  if spec and type(spec.music) == "number" and spec.music > 0 then return spec.music end
  return M.SONG[M.classOf(spec, content)] or M.SONG.trainer
end
function M.transFor(spec, content)
  if spec and type(spec.transition) == "number" then return spec.transition end
  return M.TRANS[M.classOf(spec, content)] or M.TRANS.trainer
end

-- ---- in the app ---------------------------------------------------------------------------
-- the field -> battle transition for + battle b (f.battle not yet set), by fx7 row `row`
function M.transition(f, b, pid, row)
  if M.OFF or not (f and b and love and love.graphics) then return false end
  local T7 = require("src.colosseum.battle.fx.Trans7")
  if T7.DISABLE or f._trans7 then return false end
  local doc = T7.data(f)
  local had = doc and doc.battles and doc.battles[pid]
  if doc and doc.battles and row and doc.rows and doc.rows[row] then doc.battles[pid] = row end -- for the one rowFor call
  local drawField = function() local F = getmetatable(f) and getmetatable(f).__index; local d = rawget(f, "draw") or (F and F.draw); if d then d(f) end end
  local saved = f.battle
  f.battle = nil
  local ok, T = pcall(T7.begin, f, pid, drawField)
  f.battle = saved
  if doc and doc.battles then doc.battles[pid] = had end
  if not (ok and T) then M.stats.err = tostring(T); return false end
  f._trans7 = T
  T7.hookField(f)
  T7.hookBattle(f, b)
  M.stats.transitions = M.stats.transitions + 1
  M.stats.last = { row = row, kind = T.kind }
  return true
end

-- THE END'S FADE TO BLACK (0x801EFF4C: 1.0 s, waited for). fx/Trans7.hookBattle waits for phase "done" before the
-- battle's update - but BattleApp.update reaches its "finish" event, sets "done" and calls onDone in ONE call, so
-- that wait never runs (Trans7.stats.outs stays 0, also for disc battles: noted for the FX agent, not changed here).
-- For a + battle an event "plusFade" goes in front of the "finish" event: it holds the battle for M.OUT seconds and
-- feeds Trans7's own black overlay (b._t7out, drawn by its field hook); then "finish" ends the battle as before.
M.OUT = 1.0
function M.outFade(b)
  if M.OFF or not b or b._plusFade then return false end
  b._plusFade = true
  local oNext, oDone = b.next, b.eventDone
  b.next = function(self, ...)
    local q = self.queue
    if q and q[1] and q[1].t == "finish" and not self._plusFaded then
      self._plusFaded = true
      table.insert(q, 1, { t = "plusFade" })
    end
    return oNext(self, ...)
  end
  b.eventDone = function(self, e, dt, ...)
    if e and e.t == "plusFade" then
      e.age = (e.age or 0) + math.min(dt or 0, 1 / 20)
      self._t7out = math.min(M.OUT, e.age)
      if e.age >= M.OUT then M.stats.outs = (M.stats.outs or 0) + 1; return true end
      return false
    end
    return oDone(self, e, dt, ...)
  end
  return true
end

-- after a + battle (won / fled / caught / lost and went on; not a whiteout - its warp fades): the field back from
-- black over 0.5 s (0x8020DD18). Trans7.hookBattle sets this only inside the same never-reached "done" branch as its
-- fade out (above), so a + battle sets it here for every result
function M.fadeBack(f, result)
  if not (f and f._trans7hooked) or f.battle or f._trans7back or result == "whiteout" then return false end
  f._trans7back = { t = 0 }
  M.stats.backs = M.stats.backs + 1
  return true
end

-- the wild intro's camera on the wild POKeMON (battle app self, actor a)
function M.wildCam(self, a)
  if M.WILD_CAM == "none" or not a then return false end
  local C36 = require("src.colosseum.battle.Cam36Battle")
  if C36.OFF then return false end
  local D = require("src.colosseum.battle.BattleCam36").data(self.f)
  if not D then return false end
  if M.WILD_CAM == "out" then
    local _, outSeq = require("src.colosseum.battle.Cam37Battle").ballSeqs(D, "monsterball")
    C36.start(self, a, 2, outSeq, "idle")
  else
    C36.start(self, a, 2, nil, "idle") -- the battler shot (no sequence), as the idle / faint camera frames a battler
  end
  M.stats.cams = M.stats.cams + 1
  return true
end

return M
