-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SCRIPT NATIVES the field needs (round 6), for ScriptVM.
--
-- No love.* here. A native is called with its arguments (args[1] = the
-- native's number) and a receiver; what is known (FORMATS.md "Scripts",
-- found from how the disc's scripts use them):
--   54 (speaker, listener, message)  show a message: blocks until closed
--   55 (speaker, listener)           the talk ends (the NPC turns back)
--   11 ()                            YES / NO: blocks; 0 = YES, 1 = NO
--    8 (n)                           closes the choice window
--   78 / 79 / 81 (flag)              set / clear / test a story flag
--   80 (flag, n) / 82 (flag)         store / read a number in the flag store
--    2 (n)                           a random number 0..n-1
--   50 (who, row, on)                show / hide the room's character row
--   118 (group, on)                  show / hide a group (rows whose flag
--                                    word has that bit; > 31: other objects)
--   102 (trainer) / 103 ()           a trainer battle / its result (2 = won)
--   104 / 105 / 109                  music / ambient sound (not ported: logged)
--   180 ()                           the entry point the room was entered by
--   31 ()                            the per-frame poll of the room loop
--   218 (n)                          a Pokemon cry (logged)
--   71 (who, whom)                   a character's per-frame step (NPC
--                                    behaviour loops call it with no wait:
--                                    it waits one frame)
-- Everything else is a logging stub (ScriptVM logs each number once and
-- returns 0).

local VM = require("src.colosseum.ScriptVM")

local N = {}

N.MESSAGE, N.TALK_END, N.YES_NO, N.CHOICE_CLOSE = 54, 55, 11, 8
N.FLAG_SET, N.FLAG_CLEAR, N.FLAG_TEST, N.VALUE_SET, N.VALUE_GET = 78, 79, 81, 80, 82
N.RANDOM, N.ROW_SHOW, N.GROUP_SHOW = 2, 50, 118
N.BATTLE, N.BATTLE_RESULT, N.BATTLE_WON = 102, 103, 2
N.MUSIC, N.AMBIENT, N.SOUND = 104, 105, 109
N.ENTRY, N.POLL, N.CRY = 180, 31, 218
N.FRAME_STEP = 71

N.HANDLED = {}

local function num(v) return type(v) == "number" and v or 0 end

-- host = { flags (StoryFlags), message(th, speaker, listener, id) -> bool,
--   choice(th) -> bool, talkEnd(speaker, listener), row(i, on), group(k, on),
--   battle(id), entry() -> n, random(n) -> n, note(kind, ...) }
function N.table(host)
  local t = {}
  local function h(n, f) t[n] = f; N.HANDLED[n] = true end
  h(N.MESSAGE, function(_, th, a)
    if host.message and host.message(th, a[2], a[3], num(a[4])) then return VM.block(th, "message", num(a[4])) end
    return 0
  end)
  h(N.TALK_END, function(_, _, a) if host.talkEnd then host.talkEnd(a[2], a[3]) end return 0 end)
  h(N.YES_NO, function(_, th)
    if host.choice and host.choice(th) then return VM.block(th, "choice") end
    return 0
  end)
  h(N.CHOICE_CLOSE, function() return 0 end)
  h(N.FLAG_SET, function(_, _, a) host.flags:set(num(a[2]), 1); return 0 end)
  h(N.FLAG_CLEAR, function(_, _, a) host.flags:clear(num(a[2])); return 0 end)
  h(N.FLAG_TEST, function(_, _, a) return host.flags:test(num(a[2])) and 1 or 0 end)
  h(N.VALUE_SET, function(_, _, a) host.flags:set(num(a[2]), num(a[3])); return 0 end)
  h(N.VALUE_GET, function(_, _, a) return host.flags:get(num(a[2])) end)
  h(N.RANDOM, function(_, _, a)
    local n = math.max(1, math.floor(num(a[2])))
    return host.random and host.random(n) or (math.random(n) - 1)
  end)
  h(N.ROW_SHOW, function(_, _, a) if host.row then host.row(num(a[3]), num(a[4]) ~= 0) end return 0 end)
  h(N.GROUP_SHOW, function(_, _, a) if host.group then host.group(num(a[2]), num(a[3]) ~= 0) end return 0 end)
  h(N.BATTLE, function(_, _, a) if host.note then host.note("battle", num(a[2])) end return 0 end)
  h(N.BATTLE_RESULT, function() return N.BATTLE_WON end)
  h(N.MUSIC, function(_, _, a) if host.note then host.note("music", num(a[2])) end return 0 end)
  h(N.AMBIENT, function() return 0 end)
  h(N.SOUND, function() return 0 end)
  h(N.ENTRY, function() return host.entry and host.entry() or 0 end)
  h(N.POLL, function() return 0 end)
  h(N.CRY, function() return 0 end)
  h(N.FRAME_STEP, function(_, th) th.wait, th.state = 1, "wait"; return 0 end)
  return t
end

return N
