-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 8: installs this round's pieces (called from battle/fx/Fx6.install; every piece
-- guards itself).
--   * battle/fx/Boom8: SELF-DESTRUCT / EXPLOSION's rules and HP box (effect 7's battle script).
--   * battle/fx/Drain8: a drain move's target faints after the drain (Gen 3's absorb script order).
--   * THE SPECIES' OWN SEQUENCES (0x801DDEE4, Fx8Import `species`): a POKeMON's own attack / damage / special
--     sequence for a move replaces the move's (GRAVELER's and ELECTRODE's SELF-DESTRUCT, ELECTRODE's EXPLOSION,
--     BLASTOISE's HYDRO PUMP ... 344 rows); the shot follows it (as a remapped row).
--   * A SEQUENCE'S END MARKER (Fx8Import `ends`): the attacker's sequence is waited for until its first type-1
--     timer runs out (the sequence's done byte), not to its last record's last key; the records themselves still
--     play out (RECONSTRUCTED: the game stops the sequence there - whether its generators' particles live on is not
--     read).

local M = {}
M.OFF = false
M.SPECIES = true
M.ENDS = true
M.CLAMP13 = os.getenv("FX8CLAMP13") == "1" -- cbfx13: the waitLen clamp to s.len (off by default: the code lets the type-1 timer run on)
M.stats = { species = 0, ends = 0, shorter = 0 }

local function D8(f) return require("src.colosseum.battle.fx.Fx8Import").load(f) end

-- the species' own sequence of a kind for a move (nil: the move's own)
function M.speciesSeq(f, kind, mon, move)
  if M.OFF or not M.SPECIES or not (mon and mon.species and move) then return nil end
  local d = D8(f)
  local t = d and d.species and d.species[kind]
  local arc = t and t[mon.species] and t[mon.species][move]
  if not arc then return nil end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local D = SP.data(f)
  if not (D and D.seqs and D.seqs[arc]) then return nil end
  return arc
end

-- the wait length of a sequence (ticks): its first end marker (nil: none)
function M.waitLen(f, s)
  if M.OFF or not M.ENDS or not s then return nil end
  local d = D8(f)
  local list = d and d.ends and d.ends[s.id]
  if not list then return nil end
  local best
  for _, x in ipairs(list) do
    local st = s.starts and s.starts[x.rec]
    if st and x.ticks then
      local e = st + x.ticks
      if not best or e < best then best = e end
    end
  end
  return best
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  pcall(function() require("src.colosseum.battle.fx.Boom8").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Drain8").wrapRules() end)
  pcall(function() require("src.colosseum.battle.fx.Fx9").install(BA) end) -- fx r9: the send-out run
  if M._installed then return end
  M._installed = true
  local MF = require("src.colosseum.battle.fx.MoveFx1")
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")

  -- the battle's start: the species' abilities and the common text for battle/fx/Boom8's DAMP line
  local oNew = BA.new
  function BA.new(f, ...)
    local self, err = oNew(f, ...)
    if self and f then
      pcall(function()
        local B8 = require("src.colosseum.battle.fx.Boom8")
        if not B8.summary then
          local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_summary.lua")
          B8.summary = ok and type(v) == "table" and v or nil
        end
        if not B8.common then
          local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/common.lua")
          B8.common = ok and type(v) == "table" and v or nil
        end
      end)
    end
    return self, err
  end

  -- who the move's sequences are loaded on, for the species lookup (attack: the user / its first target;
  -- a damage motion: the move's user / this target)
  local oOn = MF.onEvent
  function MF.onEvent(self, e, ...)
    local ctx
    if e and e.t == "motion" and not M.OFF then
      if e.motion == "attack" or e.motion == "special" then
        ctx = { user = e.mon, target = e.targets and e.targets[1] }
      elseif e.motion == "damage" then
        local st = self.fx4move
        local u = (st and st.user) or (self.fx1pend and self.fx1pend.user) or (self.fx1move and self.fx1move.mon)
        ctx = { user = u, target = e.mon }
      end
    end
    local old = self.fx8ctx
    self.fx8ctx = ctx
    local ok, r = pcall(oOn, self, e, ...)
    self.fx8ctx = old
    if not ok then error(r, 0) end
    return r
  end
  local oFor = MF.forMove
  function MF.forMove(self, move, ...)
    local fx = oFor(self, move, ...)
    local ctx = self.fx8ctx
    if M.OFF or not ctx then return fx end
    local a = M.speciesSeq(self.f, 1, ctx.user, move)
    local g = M.speciesSeq(self.f, 2, ctx.target, move)
    local t3 = M.speciesSeq(self.f, 3, ctx.user, move)
    if not (a or g or t3) then return fx end
    local out = {}
    for k, v in pairs(fx or {}) do out[k] = v end
    if a and not out.third then out.attack = a; out.remapped = true end
    if t3 and (out.third or not out.attack) then out.attack, out.third, out.remapped = t3, true, true end
    if g then out.damage = g end
    out.species8 = true
    M.stats.species = M.stats.species + 1
    return out
  end

  -- the end marker on every new sequence
  local oNewSeq = SP.new
  function SP.new(app, id, ...)
    local s = oNewSeq(app, id, ...)
    if s and app and app.f then
      local ok, w = pcall(M.waitLen, app.f, s)
      if ok and w then
        -- the sequence also ends when no record waits or runs (0x801DB988): the earlier of the two
        -- cbfx13: FROM CODE 0x801D842C / 0x801DB988: a running type-1 record keeps the sequence alive past the motion word, so its timer wins (FX8CLAMP13=1 = old clamp to s.len)
        if M.CLAMP13 and s.len and w > s.len then w = s.len end
        if w > (s.len or 0) then M.stats.longer = (M.stats.longer or 0) + 1 end -- cbfx13
        s.waitLen = w
        M.stats.ends = M.stats.ends + 1
        if w < (s.len or 0) then M.stats.shorter = M.stats.shorter + 1 end
      end
    end
    return s
  end
end

return M
