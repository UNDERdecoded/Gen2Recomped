-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SEND-OUT RUN (move fx round 9; COLOSSEUM+ r10 measured the player's send-out at ~8 s at SPEED 1, the game
-- takes ~4 s in Dolphin's BATTLE NOW capture). fx/SnagFx1 builds the stages (THROW, OPEN, OUT) and plays them; the
-- "-- fx r9" lines there ask this module for the order, each stage's wait and what a stage start does.
--
-- FROM CODE (start.dol):
--   * the intro 0x8020CA98, per side with a trainer: 0x801FBC20(trainer, mon, 1) starts the ball row's THROW on the
--     trainer ONCE (not per POKeMON), the "Go! ..." line is put up (0x8020CFE0 -> 0x802624CC), then
--     0x801FBC20(.., 2) waits for the THROW (0x801DA94C each frame);
--   * then for each POKeMON of the side IN TURN (the loop at 0x8020CE38), the send-out 0x80208C18:
--       phase 1 starts OPEN (0x801DA9E8); 0x80265598 opens the POKeMON's HP BOX right then (the box shows while the
--       ball is still in the air); phase 2 waits for OPEN (0x801DA94C); phase 3 starts OUT; phase 4 waits for
--       0x801DA5C4(0) (role 0 -> 0x801DB3F8 answers the sequence's own start word: at once), plays the CRY
--       (0x80166A50 with the species' cry), waits for OUT (0x801DA94C), then a shiny POKeMON's sparkle
--       (kind-4 sequence 0x67, battle/Shiny1Look adds that stage) started and waited;
--   * 0x801DA94C ("still playing") ends at the sequence's first type-1 timer (move fx round 8, fx/Fx8 waitLen),
--     not at its last record's last key: THROW 42 / OPEN 50 / OUT 148 ticks for the Poke Ball = 4.0 s for a
--     single POKeMON (the port waited 70 + 180 + 180 = 7.2 s, both POKeMON at once).
-- The records of a sequence still play out after its wait (fx/Fx8's reading); a later stage starts over them.
-- Not ported here (STORY's flow): the "Go! ..." line shows AFTER the run in the port (the game puts it up while the
-- THROW plays); Dolphin's BATTLE NOW sends the foe's side out first.

local M = {}
M.ON = true
M.CRY = true
M.stats = { builds = 0, sequential = 0, throws = 0, boxes = 0, cries = 0 }

-- the stages of a side's send-out: one THROW (the trainer's, towards the first POKeMON) in the first POKeMON's list,
-- every later POKeMON's list waits for the one before (so.after)
function M.build(self, mons, tr, ballRowFor)
  local list, prev = {}, nil
  for _, m in ipairs(mons or {}) do
    local a = self.actors and self.actors[m]
    local row = a and ballRowFor(self, m)
    if row then
      local st = {}
      if #list == 0 and tr and not tr.hidden and row.throw then
        st[#st + 1] = { id = row.throw, a = tr, other = a, motion = true }
        M.stats.throws = M.stats.throws + 1
      end
      if row.open then st[#st + 1] = { id = row.open, a = a, open9 = a } end
      if row.out then st[#st + 1] = { id = row.out, a = a, show = a, out9 = m } end
      if #st > 0 then
        a.hidden = true
        local so = { stages = st, i = 1, after = prev }
        if prev then M.stats.sequential = M.stats.sequential + 1 end
        list[#list + 1] = so
        prev = so
      end
    end
  end
  M.stats.builds = M.stats.builds + 1
  return list
end

-- a stage's wait (ticks): the sequence's end marker (fx/Fx8), else its length
function M.waitOf(s)
  return (s and (s.waitLen or s.len)) or 0
end

-- a stage has started: OPEN opens the HP box, OUT plays the cry
function M.onStage(self, so, st, s)
  if not M.ON or not st then return end
  if st.open9 then
    st.open9.fx9box = true
    M.stats.boxes = M.stats.boxes + 1
  end
  if st.out9 and M.CRY then
    local SP = require("src.colosseum.battle.fx.SeqPlayer1")
    if not SP.MUTE and st.out9.species then
      local ok = pcall(require("src.colosseum.field.Evo31").cry, self.f, st.out9.species)
      if ok then M.stats.cries = M.stats.cries + 1 end
    end
  end
end

-- the HP boxes: an actor whose OPEN has started shows its box although its model is still hidden. The draw is
-- re-wrapped whenever another module replaced BattleApp.hpBoxes (Battle19 / KoOrder1 / ShadowReveal install theirs).
local function wrapBoxes(BA)
  local cur = BA.hpBoxes
  if not cur or cur == M._wrapped then return end
  local inner = cur
  M._wrapped = function(self, ...)
    if not M.ON or not self.actors then return inner(self, ...) end
    local shown = nil
    for _, a in pairs(self.actors) do
      if a and a.fx9box and a.hidden then a.hidden = false; shown = shown or {}; shown[#shown + 1] = a end
    end
    local ok, r = pcall(inner, self, ...)
    if shown then for _, a in ipairs(shown) do if a.hidden == false then a.hidden = true end end end
    if not ok then error(r, 0) end
    return r
  end
  BA.hpBoxes = M._wrapped
end
M.wrapBoxes = wrapBoxes

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxSendOut9 then return end
  BA._fxSendOut9 = true
  local oNext, oDone = BA.next, BA.eventDone
  function BA:next(...)
    pcall(wrapBoxes, BA)
    return oNext(self, ...)
  end
  -- the box flag ends with the send-out (the actor is shown by then)
  function BA:eventDone(e, dt)
    local r = oDone(self, e, dt)
    if r and e and (e.t == "appear" or e.t == "switch") and self.actors then
      for _, a in pairs(self.actors) do if a then a.fx9box = nil end end
    end
    return r
  end
end

return M
