-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- RUI IN THE COLOSSEUM+ ROOMS (fix-core 2 round 2, user bug 2026-12-22: "Rui sometimes won't follow in the newly
-- created maps"). No game data here.
--
-- CAUSES (port):
--   1. THE FOLLOW STEP NEVER RAN IN A + ROOM. Story60 moved Rui's follow onto the room loop's native 31 (the game:
--      0x8012EBD4 -> 0x8012DE94, the follower steps only when the room script's loop polls it): FieldCutscene.update
--      steps her only when native 31 was polled since the last frame. A COLOSSEUM+ room has no disc script (PlusField
--      builds its record with no script, links or rows): no loop, no native 31 - so she stood where she arrived while
--      Wes walked off. FieldCutscene.padOpen already lets Wes's pad move in a room with no loop; her follow did not
--      get the same rule. ("Sometimes": a + room reached while an older room's poll count had just changed stepped her
--      for one frame, then never again.)
--   2. THE CODE-ACCURATE FOLLOW WAS NOT INSTALLED in a run that had not loaded a disc room yet (a + game started or
--      continued in a + room: the prologue, a + town save): Partner44 (trail, catch-up after 100 units / 5 s,
--      walls), Place70 (the arrival spot 9.0 behind Wes) and Turn53 are installed with a disc room's natives (Round44,
--      Bits53). Until then she used round 7's follow (no walls, no catch-up rule) and stood 16 behind Wes with no
--      floor test.
--   3. THE ARRIVAL SPOT IN A + ROOM: the game's rule (Place70: 9.0 behind Wes, no wall test) is right for the disc
--      floors; the + tools' rooms (walls, props, cliffs and water edges right behind an entry) put her inside a wall
--      or off the walkable floor, where the mover cannot step her out.
-- FIX (vanilla rooms unchanged: they have their loop and the disc geometry):
--   * M.install (from FieldCutscene.new, one anchored line: every run has it): Partner44 / Place70 / Turn53 installed at
--     once; FieldCutscene.update steps the follower every frame in a room with no script (a + room; a disc room
--     keeps its loop's rule) while she is shown, following, not scene-driven, the scene lock is off and no door holds
--     the pass (DoorHold66) - the same gate as Wes's pad there;
--   * after the arrival placement, in a + room only: a spot where she cannot stand (Partner44.standAt) or more than
--     a step above / below Wes -> Partner44.placeNear (behind him first, then round him);
--   * ROAD SEGMENTS (RoadPatch puts Wes at the segment's start AFTER the room load: she arrived 950-1190 units away and
--     came only with the 5 s catch-up): in a + room, for 1.5 s after the load, Wes more than 100 units away -> she is
--     put near him (placeNear);
--   * the catch-up stays the game's (Partner44: 100+ units away for 5 s -> the newest trail point she can stand on).
-- RECONSTRUCTED: + rooms are not disc floors; "a room with no loop follows every frame" is the port's rule, as
-- padOpen's.

local M = {}
M.ON = true
M.stats = { steps = 0, arrivalFixes = 0 }
M.ARRIVE_S = 1.5   -- a + room: for this long after the load, Wes moved far by the + host (a road segment's start) takes her along
M.ARRIVE_FAR = 100 -- Partner44.STUCK_DIST

-- pure: does the follower step this frame on its own (no loop to do it)?
function M.ownStep(cut, f, pa)
  if not (M.ON and cut and f and pa) then return false end
  local rec = f.rec
  local s = cut.s
  if s and s.vm ~= nil and not (rec and rec.plusRoom) then return false end -- a disc room: its script decides (native 31), as before
  if cut.mainTh ~= nil and cut.mainTh.state ~= "done" then return false end
  if cut.locked or not cut.follow then return false end
  if not cut:partnerShown() then return false end
  if pa.move or pa.path or pa.turnTo then return false end
  if pa.oneShot and not pa.oneShotDone then return false end
  local DH = package.loaded["src.colosseum.field.DoorHold66"]
  if DH and DH.holding and DH.holding(f.events) then return false end
  return true
end

-- a + room's arrival spot she cannot stand on -> a spot near Wes she can
function M.fixArrival(cut)
  local f = cut and cut.f
  local pa, p = f and f.partner, f and f.player
  if not (M.ON and pa and p and f.rec and f.rec.plusRoom and cut:partnerShown()) then return false end
  local P44 = require("src.colosseum.field.Partner44")
  local y = P44.standAt(f, pa.x, pa.y, pa.z, pa.radius or 4, pa.height or 17)
  if y and math.abs(y - p.y) < 13 then return false end
  P44.placeNear(f, pa, p, P44.GAP)
  M.stats.arrivalFixes = M.stats.arrivalFixes + 1
  return true
end

-- smallbugs (played: CONTINUE at Agate's bridge, a map arrival at Phenac): she was not shown yet when the room loaded, so neither the arrival spot
-- (Place70) nor the fix above placed her, and the room's script then showed her ON Wes until his first steps. From the load until Wes first
-- walks: shown, following, nothing scripted and within 2 u of him -> the game's own spot, 9.0 behind him (else round him, where she can stand).
M.ON_WES = 2
function M.offWes(cut)
  local f = cut.f
  local pa, p = f and f.partner, f and f.player
  if not (M.ON and pa and p) or cut._sbWalked then return false end
  local lx, lz = cut._sbX or p.x, cut._sbZ or p.z
  local d = math.abs(p.x - lx) + math.abs(p.z - lz)
  cut._sbX, cut._sbZ = p.x, p.z
  if d > 0.01 and d < 20 then cut._sbWalked = true; return false end -- his own steps (a jump farther than that is a placing)
  if cut.locked or not cut.follow or not cut:partnerShown() or pa.move or pa.path then return false end
  if (pa.x - p.x) ^ 2 + (pa.z - p.z) ^ 2 > M.ON_WES ^ 2 then return false end
  local P44, P70 = require("src.colosseum.field.Partner44"), require("src.colosseum.field.Place70")
  local x, z = P70.spot(p.x, p.z, p.facing, P70.D)
  local y = P44.standAt(f, x, p.y, z, pa.radius or 4, pa.height or 17)
  if y and math.abs(y - p.y) < 13 then pa.x, pa.y, pa.z, pa.facing = x, y, z, p.facing
  elseif not P44.placeNear(f, pa, p, P70.D) then cut._sbWalked = true; return false end -- no room anywhere round him: once is enough
  M.stats.offWes = (M.stats.offWes or 0) + 1
  return true
end

function M.install(C)
  if M.DISABLED then return end -- harness: the before run
  C = C or require("src.colosseum.field.FieldCutscene")
  if C._ruiFollow2 then return end
  C._ruiFollow2 = true
  pcall(function() require("src.colosseum.field.Partner44").install() end)
  pcall(function() require("src.colosseum.field.Place70").install() end)
  pcall(function() require("src.colosseum.field.Turn53").install() end)
  local oUpdate = C.update
  function C:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    local f = self.f
    local pa = f and f.partner
    if pa and not self._sbWalked then pcall(M.offWes, self) end -- smallbugs
    if pa and self._rf2arrive and f.player then -- a + host / road segment that moves Wes after the room load
      self._rf2arrive = self._rf2arrive - (dt or 0)
      local p = f.player
      if self._rf2arrive <= 0 then self._rf2arrive = nil
      elseif self:partnerShown() and ((pa.x - p.x) ^ 2 + (pa.z - p.z) ^ 2) > M.ARRIVE_FAR ^ 2 then
        pcall(function() local P44 = require("src.colosseum.field.Partner44"); P44.placeNear(f, pa, p, P44.GAP); self._p44state = nil end)
        M.stats.arrivalMoves = (M.stats.arrivalMoves or 0) + 1
      end
    end
    if pa and M.ownStep(self, f, pa) then
      if pa.role == "script" then pa.oneShot = nil; pcall(pa.setRole, pa, "idle") end
      local ok = pcall(self.followPartner, self, pa, dt)
      if ok then M.stats.steps = M.stats.steps + 1 end
    end
    return r
  end
  -- cause 1b: FieldScripts.update returns at once in a room with no script (no VM), so FieldCutscene.update - her
  -- follow, her own clip (pa:update) - never ran in a + room at all
  local okS, S = pcall(require, "src.colosseum.field.FieldScripts")
  if okS and type(S) == "table" and not S._ruiFollow2 then
    S._ruiFollow2 = true
    local oS = S.update
    function S:update(dt, ...)
      local r = oS(self, dt, ...)
      if M.ON and not self.vm and self.cut then
        local ok = pcall(self.cut.update, self.cut, dt)
        if ok then M.stats.noVmTicks = (M.stats.noVmTicks or 0) + 1 end
      end
      return r
    end
  end
  local oAfter = C.afterLoad
  function C:afterLoad(...)
    local r = oAfter(self, ...)
    self._sbWalked, self._sbX, self._sbZ = nil, nil, nil -- smallbugs
    pcall(M.fixArrival, self)
    self._rf2arrive = (M.ON and self.f and self.f.rec and self.f.rec.plusRoom) and M.ARRIVE_S or nil
    return r
  end
end

return M
