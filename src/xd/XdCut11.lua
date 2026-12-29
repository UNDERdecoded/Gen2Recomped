-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-9 (-- xdcut9): the next one-use scene natives of class 38 - 38.41 (a lift ride WITH its
-- characters), 38.23 (a floor link with the door sound), 38.57 / 38.66 (the Purify Chamber checks M5_labo_1F's
-- hero_main makes). Installed from XdCut1.install after XdSnd8. Env XDCUT9=0 = before (the natives unhandled -> 0).
-- FROM CODE (start.dol USA; class 38 table 0x8040BD90, entry = fn - 16; arguments: slot k = n.top(k)):
--   * 38.41 (room, row, mode, char) = case 0x801C09D4: the 4th argument must be a character (type 0x23, else the
--     error line 0x802F4C68 and no character), then 0x80121B14(room, row, mode & 0xFFFF, char group, char id) - the
--     SAME call as 38.25 (XdNat5: 38.25 passes no character). In its "any other mode" branch (0x80121D54) bit 0x20
--     (0x80121DB0) puts the character on the row's joint (row +0x08 byte): 0x802994C4 -> 0x802994E8 (35.74's attach,
--     flag 0) and 0x8029BC70 (char, 0, 0, 0) -> 0x8029DE58: the place written while attached = the joint-local place
--     (0, 0, 0) - the character stands ON the joint. The clip / 0x10 / 0x40 / 0x80 bits are 38.25's.
--     D6_dome_2F ev_last_fight (row 177 = set 2's lift, joint 3): (74, 177, 0x18) the lift posed at its far end, then
--     (74, 177, 0xE4) the ride clip 2 with MICHAEL on it, waited, the ride sound; 35.52 takes him off after.
--   * 38.23 (floor, entry, sound) = case 0x801C075C -> 0x80120304 then 0x80125D58: the floor-change record 0x80446F2C
--     (+0 = this floor, +4 = the new one); when the two floors share their layout (0x80120D04 / 0x80125C08) the
--     player's place / facing are carried over, else +0x08 = 1, +0x0C = entry (the arrival by link number); the song
--     is changed when the floors' songs differ (0x8019DEF8); sound != 0 plays sound 0x1C (0x80185154); then the floor
--     change 0x80126320. M5_out hero_main at story 90 (FloorLink_labo1F: 38.24 opens door row 138, then
--     38.23 (140, 0, 1) -> M5_labo_1F).
--   * 38.66 () = case 0x801C1848: 0x8028CD60 (the chamber, 0x801CEFB4 (0, 0x15)) -> 0x8028D054: how many of the 9
--     sets (0x3D8 each) pass 0x8028D7F4 = a Shadow POKeMON in the middle (+0x310) that is READY (0x8028D758) or whose
--     heart gauge (0x8014AE00) is at / below 0 (r2 - 0x4730).
--   * 38.57 () = case 0x801C16F4 -> 0x8028CD90: 0 unless one set's Shadow POKeMON is species 0xF9 (249, LUGIA);
--     then 1 only when EVERY one of the 9 sets has the sum BASE[n] + links (the TEMPO before the facing multiplier,
--     Xd20Chamber's S) = 0x60 = 96 (four POKeMON, all four links super effective - the BEST CIRCLE).
--   hero_main: 43.51 == 1 -> count = 38.66; a new non-zero count, or 38.57 == 1 with global 4 == 0, clears global 2.
-- PORT: 38.41 = XdNat5's 38.25 handler (looked up at the call) + XdCut8's ride74 with a zero offset on the row's joint
-- (the lift row's own joint, Xd13Lift.rows). 38.23 = the field's 38.22 floor change (Xd10Field: entry at least 1)
-- + Xd19Audio sound 0x1C. 38.57 / 38.66 read the port's chamber store (Xd20Chamber.store: sets[k].shadow / normals).
-- RECONSTRUCTED: 38.23's "same layout" carry-over is not modelled (the arrival is the entry); 38.66's READY test =
-- Xd36Chamber.ready (heart 0, not purified).
-- NOT DONE (listed): 38.40 / 38.43 / 38.62 (the chamber's relive / chart screens 0x3A3 / 0x3A7, byte 0x804355E0 +0x15E),
-- 38.44 .. 38.56 / 38.65 / 40.76 (D4_tower_1F_2's save / sim natives - the XD-POSTGAME rounds' room), 40.75 (floor
-- 0x38C after a fade: esaba_A e1_esamon_get, M5_labo_1F ev_relive_room_in), the talk-event natives of class 40.
-- No game data here.

local M = { ON = os.getenv("XDCUT9") ~= "0" }
M.DOOR_SND = 0x1C        -- CODE: 0x80120478
M.LUGIA = 249            -- CODE: 0x8028CDE0 (0xF9)
M.BEST_S = 0x60          -- CODE: 0x8028D01C
M.stats = { n3841 = 0, rode = 0, n3823 = 0, n3857 = 0, n3866 = 0, miss = 0 }

local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function band(a, b) return math.floor(a / b) % 2 == 1 end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut9: " .. line) end end

-- ---- pure: the chamber checks ----------------------------------------------------------------------------
-- a set's S (BASE[n] + its links' NEUTRAL / SE, no facing multiplier): 0x8028CE00's per-set loop
function M.sumS(set, eff)
  local C = require("src.xd.Xd20Chamber")
  if not (set and set.normals) then return 0 end
  local n = math.min(#set.normals, C.RING)
  if n == 0 or not eff then return 0 end
  local s = C.BASE[n]
  for i = 1, n do
    local l = C.level(eff(set.normals[i], set.normals[i % n + 1]))
    if l == 2 then s = s + C.SE[n] elseif l == 1 then s = s + C.NEUTRAL[n] end
  end
  return s
end

-- 38.57: LUGIA in a set and every set at S = 96
function M.allBest(ch, eff, sets)
  sets = sets or 9
  if not (ch and ch.sets) then return 0 end
  local lugia = false
  for k = 1, sets do
    local set = ch.sets[k]
    if set and set.shadow and not set.shadow.purified and set.shadow.species == M.LUGIA then lugia = true end
  end
  if not lugia then return 0 end
  for k = 1, sets do if M.sumS(ch.sets[k], eff) ~= M.BEST_S then return 0 end end
  return 1
end

-- 38.66: the sets whose Shadow POKeMON is ready (heart at / below 0, not purified)
function M.readyCount(ch, sets)
  sets = sets or 9
  local c = 0
  for k = 1, sets do
    local set = ch and ch.sets and ch.sets[k]
    local m = set and set.shadow
    if m and not m.purified and (m.heart or 0) <= 0 then c = c + 1 end
  end
  return c
end

-- ---- natives -----------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  nat[38] = nat[38] or {}
  local c38 = nat[38]

  -- 38.41: the lift / door row control with characters (bit 0x20 = they ride the row's joint)
  c38[41] = function(vm, th, n)
    M.stats.n3841 = M.stats.n3841 + 1
    local rowId, mode = argN(n, 2), math.floor(argN(n, 3))
    if band(mode, 0x20) and s.actorOf then
      local a = s:actorOf(n.top(4))
      local okR, rows = pcall(function() return require("src.xd.Xd13Lift").rows(s.f) end)
      local row = okR and type(rows) == "table" and rows[rowId] or nil
      local X8 = require("src.xd.XdCut8")
      local act = row and X8.setActor(s.f, row.model)
      if a and act then
        local joint = math.max(0, math.floor(row.joint or 0))
        local pj = require("src.xd.XdCnst8").target(act, joint)
        local r = a.ride74
        if not (r and r.act == act and r.joint == joint) then
          a.ride74 = { act = act, joint = joint, pj = pj, off = { 0, 0, 0 } } -- CODE: 0x8029BC70 (0, 0, 0) while attached
          a.move, a.path = nil, nil
          M.stats.rode = M.stats.rode + 1
          log(s, ("38.41 row %d mode 0x%X: %s rides set %s joint %d"):format(rowId, mode, tostring(a.row or "player"), tostring(X8.setOf(row.model)), joint))
        end
      else
        M.stats.miss = M.stats.miss + 1
        log(s, ("38.41 row %d mode 0x%X: no %s"):format(rowId, mode, a and "set actor" or "character"))
      end
    end
    local o25 = c38[25] -- looked up now (XdNat5 installs it; later installers may wrap it)
    if type(o25) ~= "function" then return 0 end
    return o25(vm, th, n)
  end

  -- 38.23: a floor link (the arrival by link number) with the door sound
  c38[23] = function(vm, th, n)
    M.stats.n3823 = M.stats.n3823 + 1
    local floor, entry, snd = argN(n, 1), argN(n, 2), argN(n, 3)
    local ev = s.f and s.f.events
    if snd ~= 0 and not (ev and ev.phase) then
      pcall(function() require("src.xd.Xd19Audio").play(s.f.cache, M.DOOR_SND) end)
    end
    log(s, ("38.23 floor %d entry %d sound %d"):format(floor, entry, snd))
    local o22 = c38[22]
    if type(o22) ~= "function" then return 0 end
    return o22(vm, th, n)
  end

  -- 38.57 / 38.66: the Purify Chamber checks
  c38[57] = function()
    M.stats.n3857 = M.stats.n3857 + 1
    local st = s.state
    if not st then return 0 end
    local C = require("src.xd.Xd20Chamber")
    local ok, r = pcall(function() return M.allBest(C.store(st), C.effFor(s.f), C.SETS) end)
    return ok and r or 0
  end
  c38[66] = function()
    M.stats.n3866 = M.stats.n3866 + 1
    local st = s.state
    if not st then return 0 end
    local C = require("src.xd.Xd20Chamber")
    local ok, r = pcall(function() return M.readyCount(C.store(st), C.SETS) end)
    return ok and r or 0
  end
end

-- ---- the camera MODE byte (item 2) ---------------------------------------------------------------------------
-- FROM CODE: the per-frame update 0x80198100 computes a view (0x80198270) only for modes 0 / 1 / 5 when the
-- field-camera byte r13 - 0x4D14 is on (0x80123E0C / 0x80123E30), and for mode 7 (0x801983F8); modes 2 / 3 / 4 / 6 / 8
-- leave the camera where the script put it. 33.17 (3) and 33.48 clear the byte (0x80123E50), 33.47 = mode 0 + byte on
-- (0x80123E5C); 33.33 / 33.39 set the mode only (0x801980C4). PORT: a held mode = the script camera (XdCut6.camOf at
-- the current view, as 33.48 does); a follow mode with the byte on lets a camera the MODE held go (s.cut.cam = nil:
-- the field camera follows again) - a camera the scene placed after 33.48 stays until 33.46 / 33.47.
M.HOLD = { [2] = true, [3] = true, [4] = true, [6] = true, [8] = true }
M.FOLLOW = { [0] = true, [1] = true, [5] = true }
M.stats.hold = 0; M.stats.freed = 0

-- (pure) what a mode does: "hold" / "follow" / nil (no change); byteOn = the field-camera byte
function M.modeAction(mode, byteOn)
  mode = math.floor(tonumber(mode) or -1)
  if M.HOLD[mode] then return "hold" end
  if mode == 7 or (M.FOLLOW[mode] and byteOn ~= false) then return "follow" end
  return nil
end

function M.applyMode(s, mode, from17)
  if not (M.ON and s and s.cut) then return end
  mode = math.floor(tonumber(mode) or -1)
  if from17 and mode == 3 then s.camByte9 = false end
  local act = M.modeAction(mode, s.camByte9)
  if act == "hold" then
    if not s.cut.cam then
      local okC, X6 = pcall(require, "src.xd.XdCut6")
      if okC and X6 and X6.camOf then pcall(X6.camOf, s) end
      if s.cut.cam then s.camHold9 = true; M.stats.hold = M.stats.hold + 1; log(s, ("camera mode %d: held where it is"):format(mode)) end
    end
  elseif act == "follow" then
    if s.camHold9 and s.cut.cam then s.cut.cam = nil; M.stats.freed = M.stats.freed + 1; log(s, ("camera mode %d: the field camera follows again"):format(mode)) end
    s.camHold9 = nil
  end
end

function M.camNatives(s, nat)
  if not M.ON then return end
  nat[33] = nat[33] or {}
  local cam = nat[33]
  local o17, o33, o39, o47, o48, o46 = cam[17], cam[33], cam[39], cam[47], cam[48], cam[46]
  local function call(o, vm, th, n) if type(o) == "function" then return o(vm, th, n) end return 0 end
  local function mode1(n) local v = n and n.top and n.top(1); return v and type(v.v) == "number" and v.v or -1 end
  cam[17] = function(vm, th, n) local r = call(o17, vm, th, n); M.applyMode(s, mode1(n), true); return r end
  cam[33] = function(vm, th, n) local r = call(o33, vm, th, n); M.applyMode(s, mode1(n), false); return r end
  cam[39] = function(vm, th, n) M.applyMode(s, mode1(n), false); return call(o39, vm, th, n) end
  cam[48] = function(vm, th, n) s.camByte9 = false; s.camHold9 = nil; return call(o48, vm, th, n) end
  cam[46] = function(vm, th, n) s.camHold9 = nil; return call(o46, vm, th, n) end
  cam[47] = function(vm, th, n)
    local r = call(o47, vm, th, n)
    s.camByte9 = true
    if s.cut and s.cut.cam then s.cut.cam = nil; M.stats.freed = M.stats.freed + 1; log(s, "33.47: mode 0 + the field camera on") end -- CODE: 0x801BF8CC
    s.camHold9 = nil
    return r
  end
end

function M.install(XS)
  if XS._xdcut9 then return end
  XS._xdcut9 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    pcall(M.camNatives, s, nat)
    return nat
  end
  local oL = XS.loadRoom
  if oL then
    XS.loadRoom = function(s, rec)
      s.camByte9, s.camHold9 = nil, nil
      return oL(s, rec)
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut9: 38.41 %d (rode %d) 38.23 %d 38.57 %d 38.66 %d miss %d"):format(t.n3841, t.rode, t.n3823, t.n3857, t.n3866, t.miss)
end

return M
