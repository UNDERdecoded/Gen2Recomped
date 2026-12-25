-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, round xdaud4: THE MOVE SEQUENCES' CLOCK (run time, XD battles only).
--
-- MEASURED (Dolphin, kit scratch_claude/xd/audio1: the sim battle state mv0 with the sound call 0x801860C0 hooked,
-- out/sndlog_m1.txt; the port's run of the same battle out/log_m4b.txt with every sequence's record starts logged):
--   * THE MOTION WORDS ARE HALF TICKS on a move's sequences. SLUDGE BOMB: wzx_hedorobakudan_attack's 0xFB rides record
--     #1 on the attacker's motion word 1 (METAGROSS row 1: 280) -> Dolphin 0x501 -> 0xFB 2.333 s = 140 ticks (the port
--     at Xd17Battle.WORD_TICKS 0.25: 70 ticks, 1.18 s). The snag steps keep Xd40Bfx's own units (not changed here).
--   * THE ATTACKER'S SEQUENCE IS WAITED TO ITS END MARKER (Fx8.waitLen: a record's start + its end ticks), and the
--     damage sequence starts then - the attacker's motion mark does not hold the battle. Dolphin, gap from the attack
--     sound to the damage sequence's first sound against the end marker at half-tick words:
--       SLUDGE BOMB 0x501 (tick 0) -> 0x502 202 ticks   (marker: #4 on word 1 = 140, + 60 = 200);
--       EARTHQUAKE (wzx_jisin_sp2, SALAMENCE row 12) 0x1D9 (word 1 = 70) -> 0x1DA 32 ticks after (marker 70 + 30 = 100);
--       BRICK BREAK (row 3) 0x3B9 (tick 0) -> 0x36D 78 ticks   (marker: #1 on word 2 = 69, + 5 = 74).
--     The port waited the motion mark (BattleApp: word 2 / 2 frames, MotionRate1 0.5, cap 2.2 s): 2.3 .. 4.4 s.
--   * THE DAMAGE SEQUENCE KEEPS THE SHIFT (WzxWalk.starts: the records due before 0 push the whole sequence later) and
--     the HIT is at its aligned point: SLUDGE BOMB's damage #3 (keys 0 / 45 / 117, aligned on key 45) carries 0x502:
--     Dolphin 0x502 44 ticks before 0xFC + the hit sound 0x544; EARTHQUAKE's damage #1 (keys 0 / 30 / 100) carries
--     0x1DA: 28 ticks before the hit sound 0x540. Record times are whole ticks here (Xd40Bfx's half ticks are the
--     snag steps' only). The port (Xd17Battle.NO_SHIFT, xd40b5) started those records part-way at the hit.
--     So on a move's damage sequence the shift is kept and the hit sound waits for it (e.shift56, Xd19Audio).
-- XD56=0 (env) or M.ON = false: the round-xd40b behaviour.

local M = {}
M.ON = not (os.getenv and os.getenv("XD56") == "0")
M.MOVE_WORD_TICKS = 0.5 -- a motion word on a move's sequences (ticks)
M.stats = { attack = 0, damage = 0, gated = 0 }

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end
local function W() return require("src.colosseum.battle.fx.WzxWalk") end

local function snag(s) return tostring(s and s.def and s.def.name or ""):find("^wzx_snatch_") ~= nil end

-- (pure) a motion row with its words rescaled by k (a copy; nil when none)
function M.rescaledRow(row, k)
  if not (row and type(row.t) == "table") then return row end
  local c = {}
  for kk, v in pairs(row) do c[kk] = v end
  local t = {}
  for kk, v in pairs(row.t) do t[kk] = type(v) == "number" and v * k or v end
  c.t = t
  return c
end

-- (pure) the length of a sequence on starts st
local function lengthOf(def, st, row)
  local len = 0
  for i, r in ipairs(def.recs) do local e = (st[i] or 0) + W().length(r); if e > len then len = e end end
  local mt = 0
  if row and row.t then for k = 0, 15 do local v = row.t[k] or 0; if type(v) == "number" and v > mt then mt = v end end end
  return math.max(len, mt)
end

-- re-time a move's sequence s (kind "attack" / "special" / "damage") on app
function M.retime(app, s, kind)
  if not (M.ON and s and s.def and s.def.recs) or snag(s) or s.xd56 then return end
  s.xd56 = kind
  local X17 = require("src.xd.Xd17Battle")
  local k = M.MOVE_WORD_TICKS / ((X17.WORD_TICKS and X17.WORD_TICKS ~= 0) and X17.WORD_TICKS or 1)
  s.row = M.rescaledRow(s.row, k)
  local rowT = s.row and s.row.t
  if kind == "damage" then
    local shifted = W().starts(s.def, rowT)        -- the game's shift
    local plain = W().starts(s.def, rowT, true)
    s.starts = shifted
    s.shift56 = math.max(0, (shifted[1] or 0) - (plain[1] or 0))
    M.stats.damage = M.stats.damage + 1
  else
    s.starts = W().starts(s.def, rowT, X17.NO_SHIFT and true or nil)
    M.stats.attack = M.stats.attack + 1
  end
  s.len = lengthOf(s.def, s.starts, s.row)
  local okW, w = pcall(function() return require("src.colosseum.battle.fx.Fx8").waitLen(app.f, s) end)
  if okW and w then s.waitLen = math.min(w, s.len) else s.waitLen = nil end
end

function M.install()
  if M._installed then return end
  M._installed = true
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  local P = SP()
  -- which move event a sequence is started for (MoveFx1.onEvent starts the attack / damage sequences)
  local oOn = MF.onEvent
  MF.onEvent = function(self, e, ...)
    local was = self and self.xd56ev
    if self and self.xd17 and e and e.t == "motion" then self.xd56ev = e end
    local r = { pcall(oOn, self, e, ...) }
    if self then self.xd56ev = was end
    if not r[1] then error(r[2], 0) end
    return select(2, unpack(r))
  end
  local oNew = P.new
  P.new = function(app, ...)
    local s = oNew(app, ...)
    local e = app and app.xd17 and app.xd56ev
    if s and e and M.ON then
      local kind = (e.motion == "damage") and "damage" or ((e.motion == "attack" or e.motion == "special") and "attack" or nil)
      if kind then
        local ok, err = pcall(M.retime, app, s, kind)
        if not ok then M.lastError = tostring(err) end
        if kind == "damage" and s.shift56 then e.shift56 = s.shift56 end
      end
    end
    return s
  end
  -- the attacker's event ends at its sequence's end marker (not at the motion's mark)
  local BA = require("src.colosseum.battle.BattleApp")
  local oDone = BA.eventDone
  function BA:eventDone(e, dt, ...)
    local r = oDone(self, e, dt, ...)
    if r or not (M.ON and self.xd17 and e and e.t == "motion" and (e.motion == "attack" or e.motion == "special")) then return r end
    local s = e.fx1seq
    if s and s.xd56 and s.waitLen and (self.t - s.t0) * P.TICK >= s.waitLen then
      M.stats.gated = M.stats.gated + 1
      return true
    end
    return r
  end
end

return M
