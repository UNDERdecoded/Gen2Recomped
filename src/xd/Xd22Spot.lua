-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 22 (XD-STORY): THE PLAYER SPOTS A SHADOW POKeMON IN BATTLE (user report "missing the scene in battle
-- where the player spots a shadow pokemon"; installed by Xd22Story).
-- READ (start.dol 0x80226148, called for every POKeMON out by the intro's last phase 0x8020A364 and by the
-- switch-in 0x8021AECC):
--   * only for a Shadow POKeMON (0x8013EFEC) whose battle record's byte +0xDC is clear (0x80148E54; set to 1 at the
--     end by 0x801477E4: ONCE A BATTLE PER POKeMON - the record is the battle's, so every battle shows it again);
--   * the PLAYER's own Shadow POKeMON: data fields 0xC5 / 0xD1 synced (0x8022B1A4 / 0x8022B0B0 -> 0x80200A48 copy a
--     POKeMON data field between the battle record and the party record), no look, no line;
--   * a FOE's, in a trainer battle (0x801F717C (0) = 1) with the player's trainer handle (0x801F3070 (0)):
--       1. the player's REACTION model from the battle-model table (0x801D2918 -> 0x801D919C: id 0x42 when the
--          player controller's byte +0x959 is 2, 0x43 when it is 1 - pkx_rinto_1102 / pkx_rinto_2102) takes the
--          trainer's place and turn (0x801D1D28 / 0x801D1CA4 -> 0x801D1E8C / 0x801D1E1C); the trainer is hidden
--          (0x801D2888 (0)), the new model shown, the HUD off (0x801A274C);
--       2. the battle camera on the POKeMON (0x80238EF8 (0, battler, ..., 1)) and the kind-4 sequence 0xA0 on the
--          reaction model (0x801D0298 / 0x801D2358: wzx_dark_pokemon_look, as Colosseum's reveal), waited out
--          (0x801D06E8 / 0x801D0230);
--       3. the line by the battle (0x801F7D84 (0) = the battle row's +0x12): 0xE0 -> 20431 "?! What is that?",
--          0x191 -> 20496 "The AURA READER is responding! It is a SHADOW POKeMON!", else 20430 "Oh! A SHADOW
--          POKeMON!" (0x80237264 / 0x80237188);
--       4. the record's +0xDC = 1, battle event 0xD1 on the POKeMON (0x8022B0B0: the dark aura), the reaction
--          model freed, the trainer shown again, the HUD back (0x801A2678).
-- PORT: Colosseum's ShadowReveal events (look, line) with XD's model, sequence (kind 4 0xA0 = the event table's
-- wzx_dark_pokemon_look) and lines; the camera follows the POKeMON from the look's end (the port's battle camera); Battle19's
-- guessed "AURA READER" line after every foe Shadow switch-in (ShadowReveal removes it) is not XD's either.
-- RECONSTRUCTED: which of +0x959's values the port's player is (the reaction model follows the player's own
-- battle model: *_2101 -> pkx_rinto_2102, else pkx_rinto_1102); the camera 0x80238EF8 is the sequence's.
-- No game data here.

local M = { ON = true, stats = { spots = 0, lines = {}, aura = 0 } }
M.LINE = { default = 20430, [0xE0] = 20431, [0x191] = 20496 }
M.MODEL = { "pkx_rinto_1102", "pkx_rinto_2102" }
M.LOOK_SEQ = "wzx_dark_pokemon_look"
M.DONE_FIELD = 0xD1 -- the data field the done flag is copied through (0x8022B0B0)

-- (pure) the line for a battle id
function M.lineFor(battleId) return M.LINE[battleId] or M.LINE.default end

-- (pure) the reaction model for the player's battle model archive
function M.modelFor(own) return (type(own) == "string" and own:match("_2%d%d%d$")) and M.MODEL[2] or M.MODEL[1] end

-- (pure) the plan for a POKeMON coming out: nil, or { look, line, aura }
function M.plan(ctx)
  if not (ctx and ctx.shadow) or ctx.seen then return nil end
  if ctx.own then return { own = true } end
  if not ctx.trainer then return nil end
  return { look = true, line = M.lineFor(ctx.battle), aura = true }
end

function M.events(self, m)
  self.spot22 = self.spot22 or {}
  local own = m and m.side == 1
  local p = M.plan({ shadow = m and m.shadowId ~= nil and not m.purified, seen = self.spot22[m], own = own,
    trainer = not self.xdWild and self.trainers and self.trainers[1] ~= nil, battle = self.id })
  if m then self.spot22[m] = true end
  if not p then return nil end
  M.stats.spots = M.stats.spots + 1
  if p.own then return nil end
  M.stats.lines[p.line] = (M.stats.lines[p.line] or 0) + 1
  if M.DARK37 ~= false then -- xd37b: 0x80226148's order - the look (0xA0) waited out, THEN event 0x3A on the POKeMON (0x80205C9C phase 1), the line over it, 0x3A waited out (phase 2), the end
    return { { t = "shadowlook", mon = m, xd22 = true }, { t = "shadowaura", mon = m, xd22 = true, phase37 = "start" },
      { t = "msg", id = p.line, vars = { [0x16] = m, [0x0D] = m }, sr = true }, { t = "shadowaura", mon = m, xd22 = true, phase37 = "end" } }
  end
  return { { t = "shadowlook", mon = m, xd22 = true }, { t = "msg", id = p.line, vars = { [0x16] = m, [0x0D] = m }, sr = true },
    { t = "shadowaura", mon = m, xd22 = true } }
end

-- the look: the reaction model in the trainer's place playing the look sequence, the camera on the POKeMON
M.LOOK_MAX = 3.0
function M.focus(self, m)
  local X = self.xd17
  if X and m then X.focus = { kind = "appear", mon = m, t = self.t } end
end
function M.look(self, e)
  local SR = require("src.colosseum.battle.ShadowReveal")
  SR.stats.reveals = SR.stats.reveals + 1
  self.srHud = false
  self.msg = nil
  local tr = self.trainers and self.trainers[1]
  local x, z = tr and tr.x or 0, tr and tr.z or 0
  if self.spotModel22 == nil then
    local ok, a = pcall(self.actorFor, self, M.modelFor(self.ownModel22), x, z, tr and tr.facing or 180)
    self.spotModel22 = ok and a or false
  end
  local r = self.spotModel22 or nil
  if r then
    r.hidden = false; r.x, r.z = x, z
    self.actors.srRui = r -- ShadowReveal.endLook hides it and shows the trainer again
    if tr then tr.hidden = true end
  end
  local s = r and require("src.xd.Xd17Battle").startSeq(self, M.LOOK_SEQ, r, self.actors[e.mon])
  e.until22 = self.t + math.min(M.LOOK_MAX, math.max(1.2, s and (s.len or 60) / 60 or 1.5))
  local len37 = r and s and M.lookMotion(self, r, s)
  if len37 then e.until22 = self.t + len37 end -- xd37b
  M.focus(self, e.mon)
  M.stats.looks = (M.stats.looks or 0) + 1
end

-- xd37b (user report "he's putting his hand out"): THE LOOK'S OWN MOTION. The sequence head's motion word (0x801DC620:
-- wzx_dark_pokemon_look's = 6) is played on the reaction model (0x801DD100): pkx_rinto_1102 / _2102 row 6 = clip 64 (85
-- frames, the AURA READER look; the sequence's camera is 85 frames too, fov 30, placed on the model). The port played
-- none: the model's idle fell back to its first 30+-frame clip = clip 63 (150 frames) = row 7, the SNAG THROW (the hand
-- out). Returns the look's length in seconds (the clip at 0.5 a tick, MotionRate1), nil when not played.
M.LOOK_MOTION = "look37"
function M.lookMotion(self, r, s)
  if M.MOTION37 == false then return nil end
  local def = s and s.def
  local mot = def and tonumber(def.kind)
  local BA = require("src.colosseum.battle.BattleApp")
  if not (mot and mot > 0 and r.info and r.info.mot and r.info.mot[mot]) then M.stats.noMotion37 = (M.stats.noMotion37 or 0) + 1; return nil end
  BA.MOTION[M.LOOK_MOTION] = mot
  local ok = pcall(self.play, self, r, M.LOOK_MOTION)
  if not (ok and r.clip) then return nil end
  r.once = true
  M.stats.motion37, M.stats.clip37 = mot, r.clipIx
  return r.clip.frames / 30
end
-- xd37b: event 0x3A (wzx_dark_pokemon_battle) on the POKeMON after the look, under the line; the end waits for it
M.DARK_SEQ = "wzx_dark_pokemon_battle"
M.DARK_MAX = 6
function M.darkStart(self, e)
  local a = self.actors and self.actors[e.mon]
  local s = a and require("src.xd.Xd17Battle").startSeq(self, M.DARK_SEQ, a)
  self.spot37 = s or false
  e.t0d = self.t
  self.srHud = false -- the HUD stays off until the end (0x801A2678 after 0x3A: Dolphin frames/b224i f926-)
  M.stats.dark37 = (M.stats.dark37 or 0) + (s and 1 or 0)
  M.focus(self, e.mon)
end
function M.darkLive(self)
  local s = self.spot37
  if not s then return false end
  for _, q in ipairs(self.fx1seqs or {}) do if q == s then return true end end
  return false
end

function M.install()
  local SR = require("src.colosseum.battle.ShadowReveal")
  SR.install()
  if SR._xd22 then return end
  SR._xd22 = true
  local oEvents, oLook, oAura = SR.events, SR.startLook, SR.startAura
  SR.events = function(self, m)
    if self and self.xd and M.ON then return M.events(self, m) end
    return oEvents(self, m)
  end
  SR.startLook = function(self, e)
    if not (self and self.xd and M.ON) then return oLook(self, e) end
    M.look(self, e)
  end
  local oLookDone = SR.lookDone
  SR.lookDone = function(self, e)
    if not (self and self.xd and e and e.xd22) then return oLookDone(self, e) end
    return self.t >= (e.until22 or 0)
  end
  SR.startAura = function(self, e)
    if not (self and self.xd and M.ON) then return oAura(self, e) end
    -- XD: the look ends; no aura sequence (0x8022B0B0 (battler, 0xD1) copies the POKeMON data field 0xD1 - the
    -- done flag - from the battle record to the party record through 0x80142E7C / 0x80141D14: not an event)
    SR.endLook(self, e)
    if e.phase37 == "start" then M.darkStart(self, e) elseif e.phase37 == "end" then self.srHud = false end -- xd37b
    e.done = true
  end
  -- xd37b: the end step waits for 0x3A to finish (0x80205C9C phase 2), capped
  local BA = require("src.colosseum.battle.BattleApp")
  local oDone = BA.eventDone
  BA.eventDone = function(self, e, dt)
    if self and self.xd and e and e.xd22 and e.t == "shadowaura" and e.phase37 then
      e.t0e = e.t0e or self.t
      if e.phase37 == "start" then return true end
      local over = not M.darkLive(self) or self.t - e.t0e >= M.DARK_MAX
      if over then self.srHud = nil end
      return over
    end
    return oDone(self, e, dt)
  end
  -- the player's own Shadow POKeMON: no scene (fields 0xC5 / 0xD1 synced only): nothing to show
end

return M
