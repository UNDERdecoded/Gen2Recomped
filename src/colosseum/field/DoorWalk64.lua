-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WES AND RUI WALK THROUGH WHILE A DOOR MOVES, AND INSIDE A SCENE (round 64, start.dol USA).
--
-- NATIVES 32 / 33 ARE THE SAME TWO ROUTINES (script native table 0x802E1D00, 12-byte entries, native n at entry n - 2: entry 30
-- word 2 = 0x8012BCA4, entry 31 = 0x8012BBA8;
-- models/LockIdle8 read them for the clips): a scene's native 32 takes the walls / characters away from Wes and Rui
-- and native 33 gives 0x700 back (no saved word here: 0x8012BBA8 alone). M4_enter_1F fn 13 / 14 (The Under's
-- walk-in / walk-out) walk Wes between 32 and 33 through .ccd object 0 (a quad at z -31 facing the walk-in side).
--
-- FROM CODE (native 96 = 0x80116958, its animated states 0 = open and 2 = close, after the clip is started):
--   * 0x80116C9C: saved0 = the flag word (+0x24) of character 100 (0x64, Wes), saved1 = that of 101 (0x65, Rui)
--     (0x8018C558(0, id) returns +0x24; the ids are sda2 -0x6670 / -0x666C);
--   * 0x8012BCA4: for each of the two controlled slots in use (0x80426BD0 + k * 0x20, +0x04 bit 0; slot 0 = 100,
--     slot 1 = 101): 0x8012C660(0.0, k), word |= 0x80000008 (0x8018C7C8), word &= ~0x100 (WALLS, 0x8018C69C),
--     word &= ~0x400 (CHARACTERS), 0x8018CA20(.., 0) (native 151's routine: out of the field object list);
--   * the native then waits, a tick at a time (0x800F0308), until the door's clip has ended (0x800EC960) -
--     the script is blocked, the characters keep moving (a native-61 walk started before the door goes on);
--   * 0x8012BBA8: for each slot in use: 0x8018CA20(.., 1) (back in the list), word |= 0x700, word &= ~0x80000008;
--   * 0x8018C8F4(0, 100, saved0) / (0, 101, saved1): the saved words are written back as they were.
-- So while a door opens or closes, Wes and Rui have no wall and no character collision. That is how Pyrite's
-- colosseum lets Wes through: M2_enter_1F fn 9 starts the walk to -20.25 and then closes door 37 (38 ticks without
-- walls: he passes .ccd object 0, the counter-gap box), fn 10 starts the walk to -12.23 and then closes the gate
-- (door 36, whose object 1 comes on at once, 0x80116A78) - he walks out through it while it closes. Round 63's
-- holds (Stall63: 70 / 225 frames, then placed) and the slide into the gate's seam came from walls the game had off.
-- PORT: natives 32 / 33 (FieldCutscene's LOCK / UNLOCK) are wrapped: 32 clears 0x100 / 0x400 on "p" / "r" and takes
-- them out of the list, 33 puts them in and sets 0x700. Native 96 (Door23's handler) is wrapped; when the call blocked the thread (states 0 / 2 with a clip), the
-- words of Wes ("p") and Rui ("r", when she is in the room) lose 0x100 / 0x400 (field/Bits53) and both leave the
-- object list (Bits53's list53); the field update puts them back when that thread's wait is over (the words as
-- saved, the list entries on). 0x8012C660 is not modelled; the 0x80000008 bits are (story65: native 31 reads 0x80000000, field/Trig65).
-- RECONSTRUCTED: the restore is seen by the field update right after the script VM's tick that ended the wait (the
-- game restores inside the native, before its script goes on) - at most one frame later; natives 32 / 33 / 96 run the
-- pending restores first, so a scene's 32 right after a door is never undone.
-- No game data here (the constants are the code's).

local M = {}
M.ON = true
M.CLEAR = 0x100 + 0x400 -- walls + characters
M.SET = 0x700
M.NOTRIG = 0x80000008 -- story65: 0x8012BCA4 ORs it in, 0x8012BBA8 clears it; native 31 skips its plane pass while 0x80000000 is set (field/Trig65)
M.stats = { doors = 0, restored = 0 }

local function num(v) return type(v) == "number" and v or 0 end

local function keys(f)
  local out = { "p" }
  if f and f.partner then out[#out + 1] = "r" end
  return out
end

-- after native 96 blocked thread th: walls / characters off for the controlled characters
function M.begin(scripts, th)
  local B = require("src.colosseum.field.Bits53")
  local f = scripts and scripts.f
  if not (f and th and B.words(scripts)) then return nil end
  local e = { th = th, saved = {}, wait = th.wait or 0, list = {}, pc = th.pc } -- story67: the wait's own pc
  for _, k in ipairs(keys(f)) do
    e.saved[k] = B.word(scripts, k)
    B.apply(scripts, k, M.CLEAR, false)
    B.apply(scripts, k, M.NOTRIG, true) -- story65
    scripts.list53[k] = false
    e.list[#e.list + 1] = k
  end
  scripts.door64 = scripts.door64 or {}
  scripts.door64[#scripts.door64 + 1] = e
  M.stats.doors = M.stats.doors + 1
  return e
end

-- the words as saved, the list entries back on (0x8012BBA8 + 0x8018C8F4)
function M.finish(scripts, e)
  local B = require("src.colosseum.field.Bits53")
  local w = B.words(scripts)
  if w then
    for k, v in pairs(e.saved) do
      B.apply(scripts, k, M.SET, true)
      w[k] = v
    end
    for _, k in ipairs(e.list) do scripts.list53[k] = true end
  end
  M.stats.restored = M.stats.restored + 1
end

-- the field update: a door's wait that is over (the thread runs again, or waits on something newer) restores
function M.tick(scripts)
  local l = scripts and scripts.door64
  if not (l and #l > 0) then return end
  for i = #l, 1, -1 do
    local e = l[i]
    local th = e.th
    local over = (th.state ~= "wait") or (num(th.wait) > e.wait)
    -- story67 (y67i, D4_dome_2 fn 4 from d41d_s03: N96(4, 0, 2) then the main loop's "wait 1" every frame - the thread
    -- was always waiting with a wait of 1, never "over"; Wes kept 0x80000000 and no plane worked in the dome): the
    -- thread waiting at another pc has left the door's wait
    or (e.pc ~= nil and th.pc ~= e.pc)
    if over then
      table.remove(l, i)
      M.finish(scripts, e)
    else e.wait = num(th.wait) end
  end
end

-- native 32 (0x8012BCA4) / 33 (0x8012BBA8)
function M.lock(scripts)
  local B = require("src.colosseum.field.Bits53")
  if not (scripts and scripts.f and B.words(scripts)) then return end
  for _, k in ipairs(keys(scripts.f)) do
    B.apply(scripts, k, M.CLEAR, false)
    B.apply(scripts, k, M.NOTRIG, true) -- story65
    scripts.list53[k] = false
  end
  M.stats.locks = (M.stats.locks or 0) + 1
end
function M.unlock(scripts)
  local B = require("src.colosseum.field.Bits53")
  if not (scripts and scripts.f and B.words(scripts)) then return end
  for _, k in ipairs(keys(scripts.f)) do
    scripts.list53[k] = true
    B.apply(scripts, k, M.SET, true)
    B.apply(scripts, k, M.NOTRIG, false) -- story65
  end
  M.stats.unlocks = (M.stats.unlocks or 0) + 1
end

function M.install(scripts, t)
  if not (M.ON and scripts and t and t[96]) then return end
  local f = scripts.f
  local o32, o33 = t[32], t[33]
  M.stats.wrapped = (o32 and 1 or 0) + (o33 and 2 or 0)
  local function run(fn) local ok, e = pcall(fn, scripts); if not ok then M.stats.err = tostring(e) end end
  -- a door's restore comes first (the game restores inside native 96, before its script goes on: a 32 right after a
  -- door's 96 must not be undone by the restore - M4_enter_1F fn 13: N96(78, 0) then N32)
  if o32 then t[32] = function(vm, th, a, recv) run(M.tick); local r = o32(vm, th, a, recv); run(M.lock); return r end end
  if o33 then t[33] = function(vm, th, a, recv) run(M.tick); local r = o33(vm, th, a, recv); run(M.unlock); return r end end
  local orig = t[96]
  t[96] = function(vm, th, a, recv)
    pcall(M.tick, scripts)
    local w0 = th and th.state == "wait" and th.wait or nil
    local r = orig(vm, th, a, recv)
    local st = num(a and a[4])
    if th and (st == 0 or st == 2) and th.state == "wait" and num(th.wait) > 0 and th.wait ~= w0 then
      pcall(M.begin, scripts, th)
    end
    return r
  end
  if f and not f._door64 then
    f._door64 = true
    local F = getmetatable(f) and getmetatable(f).__index or {}
    local o = f.update or F.update
    f.update = function(self, dt, ...)
      local res = o(self, dt, ...)
      pcall(M.tick, self.scripts)
      return res
    end
  end
end

return M
