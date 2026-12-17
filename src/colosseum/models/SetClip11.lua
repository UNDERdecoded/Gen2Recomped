-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ROOM SETS PLAYED BY THE SCRIPTS IN FIELD ROOMS (models round 11, the sweep after the item-box bug: "the action
-- before the message"). No disc data here.
--
-- FROM CODE (start.dol; FORMATS "Natives 115 / 116 / 117 in field rooms"):
--   * 115 (ref, clip, frame, loop) = 0x801CB834: ref -> object (0x80113F48); a character (0x8018D998) plays it as
--     native 51 does (0x8018B368), else the SET's model (0x800F9318): clip (0x800ECCA8), start frame (0x800ECA78),
--     rate 0.5 a tick (sda2 -0x5550 -> 0x800EC9DC / 0x800EC308), loop flag (0x800ECB74), start (0x800EC990).
--   * 117 (ref, wait) = 0x801CB708: a character -> 0x8018B07C (as native 53); a set: while its clip has not ended
--     (0x800EC954) it yields a tick (0x800F0308) when wait != 0, else answers 0; 1 once ended.
--   * 116 (ref) = 0x801CB7C4: a character -> 0x8018B220; a set -> 0x800EC96C (clears the model's play bits: the
--     clip stops where it is).
-- The port handled them only in the train event rooms (field/Event34): in walkable rooms 115 / 116 / 117 were
-- logging stubs, so every room set a script animates stood still (Pyrite windmill machines M2_windmill_1F fn 1 /
-- 12, Realgam dome 9's disk slots fn 1 / 7-11, the mayor's house M1_houseA_1F fn 10, the garage gate
-- D1_garage_B2_2 fn 2 / 8, M2_out fn 1, S2_out_3 fn 2) and 117 returned at once: the script's next step (a line,
-- a flag, the camera) came before the set had moved. 48 x 115, 12 x 117, 1 x 116 on the USA disc (12 of them in
-- the *_ev_* event rooms, which stay Event34's).
-- So the PORT (field rooms; object ids file << 16 | 0x1000 | k = set k + 1, the doors' rule): 115 holds / loops
-- the set's clip from the frame at 0.5 a tick (models/PropAnim steps it), 117 waits the clip's remaining ticks
-- (wait = 1) or answers ended / not, 116 freezes it. Characters (refs outside 0x1000..0x1FFF) keep the old path.

local M = {}
M.OFF = false
M.stats = { n115 = 0, n116 = 0, n117 = 0, waits = 0, noSet = 0 }
M.log = {}

local function num(v) return type(v) == "number" and v or 0 end
local function note(s) M.log[#M.log + 1] = s; if #M.log > 40 then table.remove(M.log, 1) end end
local function PA() return require("src.colosseum.models.PropAnim") end
local function clipFrames(c) return c and math.max(0, (c.frames or 1) - 1) or 0 end

-- the room's actor of set k + 1 for an object id (file << 16 | 0x1000 | k)
function M.setActor(P, ref)
  local low = num(ref) % 0x10000
  if low < 0x1000 or low >= 0x2000 then return nil end
  local k = low - 0x1000 + 1
  for _, a in ipairs(P and P.list or {}) do if a.prop and a.prop.set == k then return a end end
  for _, a in ipairs(P and P.ambient or {}) do if a.ambSet == k then return a end end
  return nil
end

function M.isSetRef(ref) local low = num(ref) % 0x10000; return low >= 0x1000 and low < 0x2000 end

-- 115: clip (0-based) from frame, looping or held at its end
function M.play(act, clip, frame, loop)
  local c = PA().hold(act, clip, false)
  if not c then return false end
  act.frame = math.max(0, math.min(clipFrames(c), frame or 0))
  if loop then act.loop, act.hold = true, nil else act.loop, act.hold = nil, true end
  act.queue = nil
  act.set115 = true
  return true
end

-- 117: ticks left of a set's clip (0 = ended; a loop never ends - the port answers ended, see the header)
function M.ticksLeft(act)
  local c = act and act.clip
  if not c or act.loop then return 0 end
  local left = clipFrames(c) - (act.frame or 0)
  if left <= 1e-6 then return 0 end
  return math.ceil(left * 60 / PA().RATE - 1e-6)
end

function M.natives(P, t, log)
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local o115, o116, o117 = t[115], t[116], t[117]
  t[115] = function(vm, th, a, recv)
    if M.OFF or not M.isSetRef(a[2]) then return o115 and o115(vm, th, a, recv) or 0 end
    M.stats.n115 = M.stats.n115 + 1
    local act = M.setActor(P, a[2])
    if not act then -- not a set of this field room (an event room's set: field/Event34's own handler)
      M.stats.noSet = M.stats.noSet + 1
      if log then log(("native 115 ref 0x%X: no set in this room"):format(num(a[2]))) end
      return o115 and o115(vm, th, a, recv) or 0
    end
    local ok = M.play(act, num(a[3]), num(a[4]), num(a[5]) ~= 0)
    note(("115 set %s clip %d frame %d loop %d -> %s"):format(tostring(act.prop and act.prop.set or act.ambSet), num(a[3]), num(a[4]), num(a[5]), tostring(ok)))
    return 0
  end
  t[117] = function(vm, th, a, recv)
    if M.OFF or not M.isSetRef(a[2]) then return o117 and o117(vm, th, a, recv) or 0 end
    M.stats.n117 = M.stats.n117 + 1
    local act = M.setActor(P, a[2])
    if not act then return o117 and o117(vm, th, a, recv) or 1 end
    local left = M.ticksLeft(act)
    if left <= 0 then return 1 end
    if num(a[3]) == 0 then return 0 end
    M.stats.waits = M.stats.waits + 1
    note(("117 set %s waits %d ticks"):format(tostring(act.prop and act.prop.set or act.ambSet), left))
    if th then th.wait, th.state = left, "wait" end
    return 1
  end
  t[116] = function(vm, th, a, recv)
    if M.OFF or not M.isSetRef(a[2]) then return o116 and o116(vm, th, a, recv) or 0 end
    M.stats.n116 = M.stats.n116 + 1
    local act = M.setActor(P, a[2])
    if not act then return o116 and o116(vm, th, a, recv) or 0 end
    act.loop, act.hold, act.queue = nil, true, nil
    return 0
  end
  H[115], H[116], H[117] = true, true, true
end

function M.hudLine()
  local s = M.stats
  return ("setclip11 115 %d 116 %d 117 %d waits %d noSet %d"):format(s.n115, s.n116, s.n117, s.waits, s.noSet)
end

return M
