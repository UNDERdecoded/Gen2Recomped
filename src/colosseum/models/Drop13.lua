-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 178: A CHARACTER DROPS DOWN INTO PLACE (models round 13, "NPC clips from code"). No game data here.
--
-- FROM CODE (start.dol, native table 0x802E1CF0 + 12 x 178 -> 0x801821B8, argument types int, int, float):
--   * the character (scope, id) is looked up as every character native does; its model is shown (0x8018FB60(c, 1):
--     +0x21 = 1, 0x800E4014), its flag 8 is CLEARED (0x8018FBAC(c, 8): the per-frame speed rule 0x80185B90 no
--     longer picks its clip), sound 0x49E (0x80166A28);
--   * motion kind 7 (+0x90 = 7 -> 0x8018F4C8: the character table's byte +7, LOOPING) = the fall;
--   * every tick (0x800D3088 = ticks this frame) the height left h = 40.0 (sda2 -0x5EC8) - 1.3 (sda2 -0x5EC0,
--     a double) x ticks, clamped at 0; the character's y = its y when the native started + h (0x8018FC74 /
--     0x8018FBDC); the thread waits a frame (0x800F0308) until h reaches 0 - so it STARTS 40 units up and lands
--     on its placed spot ~31 ticks later;
--   * motion kind 8 (byte +8, ONCE) = the landing; the native waits until that clip has ended (0x800EC954; a
--     looping clip there only logs an error and goes on);
--   * motion kind 1 (byte +1, looping) = idle; flag 8 stays cleared.
--   The float argument (53.0 in the lab / Realgam / S2 rooms, 18.0 in M3_cave_1F_1) is NEVER READ (f1 is not
--   used anywhere in 0x801821B8): every drop is 40 units.
--   14 calls on the disc (scratch models13 out/nat178.txt): the Cipher peons that jump down in front of Wes
--   (D1_labo_B1 fn 11-13, D1_labo_B2 fn 10, D1_labo_B3 fn 13 / 14, D4_dome_9 fn 5, M3_cave_1F_1 fn 12,
--   S2_building_1F_2 fn 23-28: native 59 places the row, 50 shows it, 178 drops it, 54 / 55 talk, the battle).
-- Before round 13 the port had no handler: the peon simply stood there (no fall, no landing, no sound).
--
-- THE REST OF THE CHARACTER-TABLE MOTION KINDS (0x8018F4C8, jump table 0x8036C540), for the record:
--   kind 1 = byte +1 loop (idle), 2 = +2 loop (walk), 3 = +3 loop (run), 4 = +4 once (the pad mover's "back",
--   0x8012C660, Wes / Rui only), 5 = +1 loop (idle again: byte +5 is never read), 6 = +6 once (no caller sets
--   it), 7 = +7 loop / 8 = +8 once (this native only). Every flag-8 character (all placed rows, scripted walkers)
--   gets kind 1 / 2 / 3 each frame from its measured ground speed (0x80181850 -> 0x80185B90, the port's
--   field/Path44); a look-round (movement type 3, 0x801819A0) or a talk turn changes only the yaw (0x80184A90:
--   9 degrees (0.15708 rad) x the turn factor +0x44 a tick for flag-8 characters = the port's 540 degrees a
--   second), so the clip stays idle - no separate look or talk clip exists in the code. A clip a script plays
--   with native 51 (seated people) is kept while the kind does not change (a turn on the spot never changes it).

local M = {}
M.OFF = false
M.HEIGHT = 40.0 -- sda2 -0x5EC8
M.STEP = 1.3 -- sda2 -0x5EC0 (double): units a tick
M.SOUND = 0x49E
M.SLOT_FALL, M.SLOT_LAND = 7, 8 -- motion kinds 7 (loop) / 8 (once) -> the character table's bytes +7 / +8
M.CAP = 900 -- ticks: a drop that never ends is finished here (logged in stats)
M.stats = { calls = 0, falls = 0, lands = 0, noActor = 0, noFallClip = 0, noLandClip = 0, capped = 0, done = 0 }

local function num(v) return tonumber(v) or 0 end

-- the model clip (0-based) of a character-table slot, or nil
function M.slotClip(a, slot)
  local row = type(a.crow) == "table" and a.crow or nil
  local v = row and row.slots and row.slots[slot]
  local n = a.m and a.m.anims and a.m.anims.clips and #a.m.anims.clips or 0
  if type(v) == "number" and v >= 0 and v + 1 <= n then return v end
  return nil
end

-- the height left after `ticks` ticks (the game's per-tick sum, clamped at 0)
function M.heightAfter(ticks) return math.max(0, M.HEIGHT - M.STEP * ticks) end

function M.start(cut, a, cache)
  M.stats.calls = M.stats.calls + 1
  local d = { y0 = num(a.y), h = M.HEIGHT, phase = "fall", n = 0 }
  a.drop13 = d
  a.move, a.path, a.turnTo = nil, nil, nil
  if a.hidden then a.hidden = false end
  pcall(require("src.colosseum.ColosseumAudio").play, M.SOUND, cache)
  local c = M.slotClip(a, M.SLOT_FALL)
  if c and cut:playClip(a, c, true) then M.stats.falls = M.stats.falls + 1 else M.stats.noFallClip = M.stats.noFallClip + 1 end
  a.y = d.y0 + d.h
  return d
end

-- one frame (dt seconds; the game's ticks are 60 a second)
function M.step(cut, a, dt)
  local d = a.drop13
  if not d then return end
  d.n = d.n + 1
  if d.phase == "fall" then
    d.h = d.h - M.STEP * (dt or 0) * 60
    if d.h < 0 then d.h = 0 end
    a.y = d.y0 + d.h
    if d.h <= 0 then
      local c = M.slotClip(a, M.SLOT_LAND)
      if c and cut:playClip(a, c, false) then d.phase = "land"; M.stats.lands = M.stats.lands + 1
      else d.phase = "done"; M.stats.noLandClip = M.stats.noLandClip + 1 end
    end
  elseif d.phase == "land" then
    if not a.oneShot or a.oneShotDone then d.phase = "done" end
  end
  if d.n > M.CAP then d.phase = "done"; M.stats.capped = M.stats.capped + 1 end
  if d.phase == "done" then
    a.y = d.y0
    a.drop13 = nil
    cut:stand(a) -- kind 1: the idle clip
    M.stats.done = M.stats.done + 1
  end
end

function M.install(scripts, t)
  if not (scripts and t) then return end
  local cut = scripts.cut
  if not cut then return end
  local C = require("src.colosseum.field.FieldCutscene")
  if not C._drop13 then
    C._drop13 = true
    local oUp = C.update
    C.update = function(self, dt, ...)
      local r = oUp(self, dt, ...)
      if not M.OFF and self.f then
        local list = { self.f.player, self.f.partner }
        for _, a in ipairs(self.f.npcs or {}) do list[#list + 1] = a end
        for _, a in pairs(list) do
          if a and a.drop13 then local ok, e = pcall(M.step, self, a, dt or 0); if not ok then a.drop13 = nil; M.lastError = e end end
        end
      end
      return r
    end
  end
  local o178 = t[178]
  t[178] = function(vm, th, a, recv)
    if M.OFF then M.lastWho = cut:who(a[2], a[3]); return o178 and o178(vm, th, a, recv) or 0 end
    local who = cut:who(a[2], a[3])
    if not who then M.stats.noActor = M.stats.noActor + 1; return 0 end
    M.start(cut, who, scripts.f and scripts.f.cache)
    return cut:block(th, "drop13", function() return who.drop13 == nil end)
  end
  local H = require("src.colosseum.ScriptNatives").HANDLED
  if H then H[178] = true end
end

function M.hudLine()
  local s = M.stats
  return ("drop13 calls %d falls %d lands %d done %d noActor %d noFall %d noLand %d capped %d"):format(s.calls, s.falls, s.lands, s.done, s.noActor, s.noFallClip, s.noLandClip, s.capped)
end

return M
