-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (xdnat13): 40.16's YES / NO only where the script asks for one. No game data here.
--
-- FROM CODE (Xd23Story's notes, start.dol class 40 table 0x8040BF38): 40.16 (message, a, b) -> 0x801C2968 -> 0x80117310
-- opens the system window (kind 3) with a message of start.dol's tables and nothing else; the YES / NO is a separate
-- native, 40.21 (0x801C2CEC -> 0x80065290 -> 0x80065180 (1, -1, -1, 0)), whose pick the script compares with 0; 40.18
-- closes the window. The port's message box carries its choice with the line, so Xd23Story's 40.16 always asked
-- YES / NO - also where the script never calls 40.21: S1_out hero_main's "Oh! MIROR B. may have appeared!" (16004,
-- 40.61 radar -> 40.16 -> 40.18 -> 40.62), M6_out door_hoseb 54103, M2_police_1F lock_door 54135, M1_out's talks
-- (36342 / 36352 / 36365-7 / 36377), D2_crater_colo win_100, D6_fort_2F_1 hot_not_approach, M5_labo_1F snatch_give,
-- D5_factory_top ev_factory_stop_1, the tako machines' 50406 / 50408, esaba_C's 45718 / 45720 ... (census over every
-- cached script, v39: 78 40.16 calls, 19 of them followed by 40.21 -> YES / NO, 59 plain lines).
-- PORT: 40.16 asks YES / NO only when the next native call in its function is 40.21 (every 40.16 -> 40.21 pair on the
-- disc has no other native between: rest beds, tako machines, key_check, sound_change, floor_link_m6_out, esaba_C,
-- ev_mechakyogre_check, event_003, check_mana_bed). XDNAT13Q=0 = before (always YES / NO).

local M = {}
M.ON = not (os.getenv and os.getenv("XDNAT13Q") == "0")
M.SCAN = 48 -- code words looked at past the 40.16
M.stats = { asked = 0, plain = 0 }

-- (pure) does the first native call after pc in sc.code (stopping at a jump / call / return) = class.fn?
function M.nextNativeIs(sc, pc, cls, fn, scan)
  local C = require("src.xd.XdScriptCode")
  if not (sc and sc.code and pc) then return false end
  local i, stop = pc + 1, pc + 1 + (scan or M.SCAN)
  while i < stop do
    local w = sc.code[i]
    if not w then return false end
    local op, sub, p = C.split(w)
    if op == C.OP.NATIVE then return sub == cls and p == fn end
    if op == C.OP.CALL or op == C.OP.RETURN or op == C.OP.JUMP or op == C.OP.JUMP_FALSE or op == C.OP.JUMP_TRUE then return false end
    i = i + ((op == C.OP.PUSH and C.WIDE[sub]) and 2 or 1)
  end
  return false
end

-- the choice flag for Xd23Story's 40.16 (vm = the native's first argument)
function M.choice4016(vm, th)
  if not M.ON then return true end
  if not (vm and vm.sc and vm.sc.code and th and th.pc) then return true end -- no script to read (a host calling the native directly): keep the YES / NO
  local ask = M.nextNativeIs(vm and vm.sc, th and th.pc, 40, 21)
  if ask then M.stats.asked = M.stats.asked + 1 else M.stats.plain = M.stats.plain + 1 end
  return ask
end

return M
