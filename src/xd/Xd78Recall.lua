-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CATCH-18 (-- xdcatch18): THE RECALL before a switch's send-out. XD battles only (app.xd17).
-- Installed from Xd60Catch.install (one tagged line). XDCATCH18_RECALL=0 = before (the old POKeMON vanished at once).
--
-- SEEN (Dolphin, kit xd/catch1 dump k18p = xd/bag2 pt2: SHIFT EEVEE -> TEDDIURSA, 30 fps): "EEVEE, that's enough! Come
--   back!" up to ~D362; D366 the recall starts (a side shot of MICHAEL + EEVEE, lightning, the stage dims, EEVEE darkens);
--   EEVEE full size to ~D396, a speck at D402, gone by D408; sparkles stream back to MICHAEL D408..D414; D420..D432 MICHAEL
--   alone; D438 "Go! TEDDIURSA!" and the throw.
-- FROM DATA (kit tools18/recs18.lua, cache v35): the ball row's IN event = wzx_<ball>_in (Front1Import / Xd18Cmd ball rows,
--   field 1); its role-6 path (49 frames) holds scale 1 to frame 28, 0 from frame 40 = ticks 56..80 at 0.5 frame/tick =
--   D394..D406 from D366 - the same as the dump (Xd60Catch.GROW18 applies it). Its first type-1 timer (#6, 76 ticks)
--   is the stage's wait (SendOut9.waitOf), so the throw follows ~D404 + the THROW's own lead.
-- RECONSTRUCTED: the recall runs as the first stage of the switch's send-out list (the game's switch handler order
--   IN -> THROW -> OPEN -> OUT is not traced, only seen); the old POKeMON is hidden once its scale reaches 0.

local M = {}
M.ON = not (os.getenv and os.getenv("XDCATCH18_RECALL") == "0")
M.stats = { recalls = 0, hides = 0, missing = 0 }
M.MIRROR = not (os.getenv and os.getenv("XDCATCH18_RMIR") == "0")

-- (pure) the IN event id for a ball row / sequence names table / ball name
function M.inId(row, names, ball)
  if row and (row.recall or row.ballIn) then return row.recall or row.ballIn end
  if names then return names["wzx_" .. tostring(ball or "monsterball") .. "_in"] or names["wzx_monsterball_in"] end
  return nil
end

-- (pure) put the recall stage first in the switch's first send-out list
function M.prepend(list, id, old)
  if not (list and list[1] and list[1].stages and id and old) then return false end
  -- not st.show: SnagFx1 re-shows a stage's show actor when the stage's wait ends (after the IN's scale reached 0 = run
  -- k18r: the recalled EEVEE came back under the new TEDDIURSA); the old POKeMON is shown at the stage start instead
  table.insert(list[1].stages, 1, { id = id, a = old, recall18 = old })
  return true
end

-- xd40b31: BOX31 (XD31BOX=0 off) - THE RECALLED POKeMON'S HP BOX STAYS UP THROUGH THE RECALL. FROM CODE (Dolphin RAM image
-- bfx10 tmp/mem1.bin, kit xd/bfx12 tmp/r31): the recall is battle-script command 0x59 (table 0x802F8AF8 -> 0x8021ACEC):
-- IN phase 0 (0x80206AC8: the ball row +0x04 = the IN event, 0x8015EEAC), 0x8023910C / 0x80238EF8 (the box set up), IN
-- phase 1 (start), phase 2 (wait: 0x801D0230 each frame), phase 3 (stop), phase 4 (hide the model 0x80203EBC, then
-- 0x80238FB8(mon, side, 1) = the box goes, 0x80238FDC), then 0x80238FB8(.., 0). So the old POKeMON's box is up from the
-- recall's start until its IN wait ends (not when its scale reaches 0). The port draws boxes from the sides' active lists
-- (Battle19.hpBoxes), which already hold the new POKeMON (hidden) - so no box showed. Here, while the recall stage runs,
-- the draw sees the old POKeMON in its slot.
-- The IN's wait (traced for the "throw ~144 ticks" leftover): 0x801D0230 = handle +0x14 set and +0x17 clear; +0x17 is set
-- by 0x801D9EE0 when the per-sequence tick 0x801D0BD4 returns 0, which happens when no record is pending or blocking
-- (state 1) and the motion end has passed, OR when handle +0x15 is set - and +0x15 is set by the type-1 timer record when
-- its time runs out (0x801DC5E0). = the first type-1 timer, the rule the port already uses (SendOut9.waitOf; IN ~106
-- ticks). 0x4D (0x8021B724: battler copy) and 0x4E (0x8021B5AC: the THROW's phase 0 + 1, 0x801FD6AC) that follow have no
-- timed wait, so Dolphin's extra ~38 ticks before the throw are not a script / sequence wait - NOT changed (not fitted).
M.BOX31 = not (os.getenv and os.getenv("XD31BOX") == "0") -- xd40b31

-- (pure) xd40b31: put the recalled POKeMON back in its slot for the box draw; returns what to undo (or nil)
function M.swapIn(app) -- xd40b31
  local r = app and app.recall31
  local b = app and app.b
  if not (M.BOX31 and r and b and b.sides and app.actors) then return nil end
  local oa = app.actors[r.old]
  if not oa then return nil end
  local undo = { hidden = oa.hidden, a = oa, new = r.new }
  for k, sd in ipairs(b.sides) do
    if (r.side == nil or r.side == k) and sd.active then
      for i, m in ipairs(sd.active) do
        if m == r.new then undo.side, undo.i, undo.m = sd, i, m; sd.active[i] = r.old; break end
      end
    end
    if undo.side then break end
  end
  -- KoOrder1 draws from its roster and writes the switch event's POKeMON into it on every draw (run b31a: no box) -
  -- so the event shows the old POKeMON for the draw too, and the roster slot is put back after it
  local c = app.cur
  if c and c.t == "switch" and c.mon == r.new then
    undo.cur = c; c.mon = r.old
    local rt = app.fxRoster and c.side and app.fxRoster[c.side]
    if rt and c.fxSlot then undo.rt, undo.rslot, undo.rval = rt, c.fxSlot, rt[c.fxSlot] end
  end
  if not undo.side and not undo.cur then
    if not M.active(b, r.old) then return nil end
  end
  oa.hidden = false
  M.stats.boxes31 = (M.stats.boxes31 or 0) + 1
  return undo
end

function M.swapOut(undo) -- xd40b31
  if not undo then return end
  if undo.side then undo.side.active[undo.i] = undo.m end
  if undo.cur then undo.cur.mon = undo.new end
  if undo.rt then undo.rt[undo.rslot] = undo.rval end
  undo.a.hidden = undo.hidden
end

-- (pure) is mon on the field (any side's active list)?
function M.active(b, mon)
  for _, sd in ipairs(b and b.sides or {}) do for _, m in ipairs(sd.active or {}) do if m == mon then return true end end end
  return false
end

-- (pure) keep every recalled (gone18) actor hidden while its POKeMON is off the field; clear the mark once it is back
function M.keep(b, actors)
  for mon, a in pairs(actors or {}) do
    if type(a) == "table" and a.gone18 then
      if M.active(b, mon) and not a.recall18 then a.gone18 = nil
      elseif not a.hidden then a.hidden = true; M.stats.kept = (M.stats.kept or 0) + 1 end
    end
  end
end

function M.install()
  if M._installed then return end
  M._installed = true
  local S9 = require("src.colosseum.battle.fx.SendOut9")
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oBuild = S9.build
  S9.build = function(self, mons, tr, ballRowFor, ...)
    local list = oBuild(self, mons, tr, ballRowFor, ...)
    local e = self and self.cur
    if M.ON and self.xd17 and e and e.t == "switch" and e.out and e.out ~= e.mon and self.actors then
      local old = self.actors[e.out]
      if old and old ~= self.actors[e.mon] then
        local okR, row = pcall(ballRowFor, self, e.out)
        local D = SP.data(self.f)
        local ball = e.out.src and e.out.src.member and e.out.src.member.ball
        local id = M.inId(okR and row or nil, D and D.names, ball)
        M.wrapStage()
        if id and M.prepend(list, id, old) then
          old.recall18 = true
          list[1].stages[1].side18 = e.side
          self.recall31 = { side = e.side, old = e.out, new = e.mon } -- xd40b31: the box stays up until the THROW starts
          M.stats.recalls = M.stats.recalls + 1
        else
          M.stats.missing = M.stats.missing + 1
        end
      end
    end
    return list
  end
  M.wrapStage = function() -- wrapped at the first switch build, so it sits OUTSIDE Xd40Text's onStage (installed after Xd60Catch)
  if M._stageWrapped then return end
  M._stageWrapped = true
  local oStage = S9.onStage
  S9.onStage = function(self, so, st, s, ...) -- the recall stage starts: the old POKeMON on screen again (BattleApp's switch hid it)
    if st and st.recall18 then st.recall18.hidden = false; st.recall18.fade = 1 end
    -- the next stage (THROW) starts: the IN leaves the list, so the THROW is the list's first stage again for the rules that
    -- key on it (Xd40Text.firstStage: the "Go!" line at the throw; Dolphin k18p shows no line during the recall)
    if so and so.stages and so.stages[1] and so.stages[1].recall18 and st ~= so.stages[1] then
      table.remove(so.stages, 1); so.i = math.max(1, (so.i or 2) - 1); M.stats.dropped = (M.stats.dropped or 0) + 1
      if self then self.recall31 = nil end -- xd40b31: the IN's wait is over - its box goes (0x80238FB8 in IN phase 4)
    end
    -- the IN's camera DAT shot on the player's handler is world-z mirrored like OPEN's (Xd40Open.camAdjust: FROM CODE
    -- 0x801A6FEC, handler +0x55 != 0 and head flag 0x80 clear -> mode 4; SEEN k18p D366: MICHAEL left, EEVEE right)
    if M.MIRROR and st and st.recall18 and s and st.side18 then s.open19 = st.side18; M.stats.mirror = (M.stats.mirror or 0) + 1 end
    if st and st.recall18 then -- the IN is not the send-out's first stage for the rules downstream (no "Go!" line yet)
      return oStage(self, setmetatable({ stages = { false } }, { __index = so }), st, s, ...)
    end
    return oStage(self, so, st, s, ...)
  end
  end
  -- a recalled POKeMON stays hidden until it is on the field again (no later stage / event may bring it back)
  local BA = require("src.colosseum.battle.BattleApp")
  local oBaUpdate = BA.update
  BA.update = function(self, ...)
    local r = oBaUpdate(self, ...)
    if M.ON and self.xd17 and self.actors and self.b then M.keep(self.b, self.actors) end
    if self.recall31 and self.cur and self.cur.t ~= "switch" then self.recall31 = nil end -- xd40b31: never past the switch
    return r
  end
  -- xd40b31: XD's boxes are drawn by XdBattleHud.drawIn (Xd26Hud / its own boxes from the sides' active lists; looked up
  -- at call time by XdBattleHud.draw) - the recalled POKeMON is in its slot for that draw while the recall runs
  local okH, XH = pcall(require, "src.xd.XdBattleHud")
  if okH and type(XH) == "table" and XH.drawIn then
    local oIn = XH.drawIn
    XH.drawIn = function(me, ...)
      local undo = M.ON and me and me.recall31 and M.swapIn(me)
      local ok, a, b2 = pcall(oIn, me, ...)
      M.swapOut(undo or nil)
      if not ok then error(a, 0) end
      return a, b2
    end
  end
  -- the recalled POKeMON goes once its IN scale reached 0 (Xd60Catch.grow64 leaves grow64 = 0 there) or its IN is over
  local oUpdate = SP.update
  SP.update = function(app, s, ...)
    local alive, x2 = oUpdate(app, s, ...)
    local a = s and s.a
    if M.ON and app and app.xd17 and a and a.recall18 and s.def and tostring(s.def.name or ""):find("ball_in$") then
      if a.grow64 == 0 or alive == false then
        a.hidden, a.grow64, a.recall18, a.gone18 = true, nil, nil, true
        M.stats.hides = M.stats.hides + 1
      end
    end
    return alive, x2
  end
end

return M
