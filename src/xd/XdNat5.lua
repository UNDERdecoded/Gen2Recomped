-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-5 (-- xdnat5): ROOM-SET CLIPS FROM THE SCRIPTS - 45.19 / 45.20 / 45.21 / 45.26 and the
-- lift / sliding-set control 38.25 - so a set the script moves really moves, and a character riding one of its
-- joints (XdCut8's 35.74) moves with it. Installed from XdCut1.install after XdCut9. Env XDNAT5=0 = before.
-- FROM CODE (start.dol USA; class 45 table 0x8040BAA0; a room object id = room file << 16 | 0x1000 | k = set k + 1,
-- looked up by 0x80105AEC(0x80120BD0() room handle, id); an id that names a CHARACTER (0x8029E360) takes the
-- character path instead - not modelled here, the old handlers keep those):
--   * 45.19 (id, clip, frame, loop) = case 0x801BA48C -> 0x801C960C: the model's joint clip = clip (0x800F399C), its
--     frame = frame (int -> float, 0x800F3524), rate 0.5 (r2-0x562C, 0x800F33D0), the same clip / frame / rate on its
--     material animation (0x800F2350 / 0x800F222C / 0x800F22F8), loop mode = loop ~= 0 (0x800F3770), then started
--     (0x800F3384: flag 0x20 on, 0x4000 off). 307 calls (M6_out pier_move / zack_repair, D6_fort_5F crane_move, ...).
--   * 45.20 (id) = case 0x801BA590 -> 0x801C9380 -> 0x800F3358: STOP - flag 0x20 cleared (the clip holds its frame).
--   * 45.21 (id, wait) = case 0x801BA5D0 -> 0x801C92CC: no model -> 0; the model's flag 0x4000 set (the clip has run
--     out) -> 0; else wait == 0 -> 1 (still playing); wait ~= 0 -> the thread yields (0x801034E8) until it has, -> 0.
--   * 45.26 (id, joint) = case 0x801BA8D4: no model -> 0; else the model's joint `joint` (0x800FC918) world place
--     (0x801002C8 / 0x801007E4) returned as a VECTOR (the VM's vector slot +0x138, type 4). crane_move reads it.
--   * 38.25 (room, row, mode) = case 0x801C08F8 -> 0x80121B14(room, row, mode, 0, 0) on the door rows (Door23 layout,
--     Xd13Import.lifts): modes 1 / 2 / 0x81 / 0x82 / 0xC0 are the door walk-in / out modes (not here); any other mode
--     (0x80121D54): clip = row +5 when bit 0x04, else row +6 when bit 0x08 (negative -> -1); the set must have clips
--     (0x800F213C, else -1); bit 0x20 puts the call's characters on the row's joint (38.25 passes none); bit 0x10 =
--     start at the clip's end - 1.0 (0x800F25D0, r2-0x6514 = 1.0: "already there"); 0x801223EC plays it once at
--     rate 0.5 (r2-0x651C) from that frame; bit 0x40 then waits for the clip (the mode-0xC0 call), bit 0x80 plays the
--     ride sound 0x29; returns the clip's length in 1/100 s (end frame x 2 / fps x 100, r2-0x650C / -0x6510).
--     D1_labo_B1: preprocess 0x24 / 0x14 (ride clip from the start / already at the end), center_elevator_open 0x84
--     (row 91 = set 3, ride clip 2, joint 1: the two 35.74 riders go down with it).
--   * 35.24 (char) = case 0x801C40E4 -> 0x8029E4E8(group, id, 1) -> char lookup 0x802982D8 -> 0x8029E528(rec, 1, 1):
--     the character is DELETED - its collision (0x8029DEC0, when +0xD), its talk / route state (0x802A3820), its
--     model (+8, 0x800F8270) freed, the record cleared (0x802978DC: +0 = 0), so later lookups of it fail (a 35.16 (1)
--     can't bring it back). 45 calls: M6_out ev_mana_look_sea 18 / ev_bigboss_on_board 11 / preprocess, M1_out
--     preprocess 5, D5_factory_hat, D5_out, common mark_move. PORT: a REL row is hidden for good in this room
--     (s._del24; XS.setRow refuses to show it again); the player / other kinds are left alone (logged).
-- PORT: the set's prop / ambient actor (XdCut8.setActor) gets the clip through PropAnim's fields (a.clip / a.frame /
-- a.loop / a.hold, stepped at 0.5 a tick by PropAnim.step); 45.20 holds the frame (a.stop5, re-applied each tick).
-- RECONSTRUCTED: flag 0x4000 taken to be set when a play-once clip reaches its end (the per-frame update was not
-- read); the material-animation half of 45.19 is not applied (PropAnim drives joints only).
-- No game data here.

local M = { ON = os.getenv("XDNAT5") ~= "0" }
M.RATE = 30                 -- CODE: rate 0.5 a 60 Hz frame
M.RIDE_SND = 0x29           -- CODE: 0x80121E68
M.DOOR_MODES = { [1] = true, [2] = true, [0x81] = true, [0x82] = true, [0xC0] = true }
M.stats = { clip19 = 0, stop20 = 0, wait21 = 0, ask21 = 0, pos26 = 0, lift25 = 0, miss = 0, skip = 0, del24 = 0, kept24 = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function band(a, b) return math.floor(a / b) % 2 == 1 end

-- ---- pure ---------------------------------------------------------------------------------------------
-- a play-once clip's last frame (PropAnim's END64 rule: the end frame = c.frames)
function M.lastFrame(c) return c and math.max(0, num(c.frames)) or 0 end

-- 38.25's clip for a door row and mode (nil = not this branch, -1 = the game returns -1)
function M.liftClip(row, mode)
  if type(row) ~= "table" then return nil end
  mode = math.floor(num(mode))
  if M.DOOR_MODES[mode] or mode < 1 then return nil end
  local k
  if band(mode, 4) then k = row.clip5 elseif band(mode, 8) then k = row.clip6 end
  if type(k) ~= "number" or k < 0 then return -1 end
  return k
end

-- 38.25's return: the clip's length in 1/100 s at rate 0.5
function M.lengthCs(c) return math.floor(M.lastFrame(c) * 2 / 60 * 100) end

-- has the set's clip run out? (45.21's flag 0x4000)
function M.done(a)
  if not a or not a.clip then return true end
  if a.loop then return false end
  return num(a.frame) >= M.lastFrame(a.clip) - 1e-3
end

-- ---- the set side --------------------------------------------------------------------------------------
local function setActor(s, id)
  local X8 = package.loaded["src.xd.XdCut8"] or require("src.xd.XdCut8")
  if not (X8 and X8.setOf(id)) then return nil, false end
  return X8.setActor(s.f, id), true
end

-- clip k (0-based) on a set actor from `frame`, looping or once
function M.play(a, k, frame, loop)
  local Actor = require("src.colosseum.field.FieldActor")
  local c = a and a.m and k and k >= 0 and Actor.clip(a.m, k + 1) or nil
  if not c then return nil end
  a.clip, a.clipIx = c, k + 1
  a.frame = math.max(0, math.min(num(frame), M.lastFrame(c)))
  a.loop = loop and true or nil
  a.hold = not loop or nil
  a.state, a.after = "nat5", nil
  a.stop5 = nil
  a.rate29 = nil -- xdcut10: 45.19's own rate 0.5 (45.29 sets its rate after this)
  if a.ambSet then a.paHeld = true; a.matFrame = nil end -- a big set: models/Ambient leaves it to PropAnim
  return c
end

-- the rows 35.24 deleted in this room (reset when the room record changes)
function M.deleted(s)
  local d = s._del24
  if not d or d.rec ~= s.rec then d = { rec = s.rec, rows = {} }; s._del24 = d end
  return d.rows
end

-- per tick: a stopped clip keeps its frame
function M.step(s)
  local P = s and s.f and s.f.props
  if not P then return end
  for _, a in ipairs(P.list or {}) do if a.stop5 then a.frame = a.stop5 end end
  for _, a in ipairs(P.ambient or {}) do if a.stop5 then a.frame = a.stop5 end end
end

-- ---- natives -------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  local C = require("src.xd.XdScriptCode")
  nat[45] = nat[45] or {}
  nat[38] = nat[38] or {}
  local c45, c38 = nat[45], nat[38]
  local o19, o20, o21, o26, o25 = c45[19], c45[20], c45[21], c45[26], c38[25]
  local function prev(o, vm, th, n) if type(o) == "function" then return o(vm, th, n) end return 0 end
  local function special()
    local ar = s.rec and s.rec.archive or ""
    local X39 = package.loaded["src.xd.Xd39Lights"]
    local SP = package.loaded["src.xd.Xd35Spot"]
    return (X39 and X39.SKY_FLOORS and X39.SKY_FLOORS[ar]) or (SP and SP.ROOMS and SP.ROOMS[ar])
  end
  c45[19] = function(vm, th, n)
    if special() then return prev(o19, vm, th, n) end
    local a, isSet = setActor(s, argN(n, 1))
    if not isSet then return prev(o19, vm, th, n) end
    if a and M.play(a, math.floor(argN(n, 2)), argN(n, 3), argN(n, 4) ~= 0) then M.stats.clip19 = M.stats.clip19 + 1
    else M.stats.miss = M.stats.miss + 1 end
    return 0
  end
  c45[20] = function(vm, th, n)
    if special() then return prev(o20, vm, th, n) end
    local a, isSet = setActor(s, argN(n, 1))
    if not isSet then return prev(o20, vm, th, n) end
    if a and a.clip then a.stop5 = num(a.frame); M.stats.stop20 = M.stats.stop20 + 1 end
    return 0
  end
  c45[21] = function(vm, th, n)
    local a, isSet = setActor(s, argN(n, 1))
    if not isSet then return prev(o21, vm, th, n) end
    if not a then M.stats.miss = M.stats.miss + 1; return 0 end
    if argN(n, 2) == 0 then M.stats.ask21 = M.stats.ask21 + 1; return M.done(a) and 0 or 1 end
    M.stats.wait21 = M.stats.wait21 + 1
    return s:wait(th, "clip45", nil, function() return M.done(a) end)
  end
  c45[26] = function(vm, th, n)
    local a, isSet = setActor(s, argN(n, 1))
    if not isSet then return prev(o26, vm, th, n) end
    local LD = require("src.colosseum.models.LiftDoors")
    local x, y, z
    if a then x, y, z = LD.jointPos(a, require("src.xd.XdCnst8").target(a, math.max(0, math.floor(argN(n, 2))))) end -- xdcut8: a constrained locator's place = its RObj target's (crane_move: the claw, D6_fort_5F)
    if not x then M.stats.miss = M.stats.miss + 1; return 0 end
    M.stats.pos26 = M.stats.pos26 + 1
    return VM.V(C.T.VECTOR, { x, y, z })
  end
  nat[35] = nat[35] or {}
  local o24 = nat[35][24]
  nat[35][24] = function(vm, th, n)
    if not s.actorOf then return prev(o24, vm, th, n) end
    local _, kind, row = s:actorOf(n.recv)
    if kind == "row" and row then
      M.deleted(s)[row] = true
      if s.setRow then s:setRow(row, false) end
      M.stats.del24 = M.stats.del24 + 1
      if s.log then s:log(("xdnat5: 35.24 row %d deleted"):format(row)) end
      return 0
    end
    if s.log then s:log(("xdnat5: 35.24 on %s (not a REL row) - left"):format(tostring(kind))) end
    return prev(o24, vm, th, n)
  end
  c38[25] = function(vm, th, n)
    local room, rowId, mode = argN(n, 1), argN(n, 2), math.floor(argN(n, 3))
    local okR, rows = pcall(function() return require("src.xd.Xd13Lift").rows(s.f) end)
    local row = okR and type(rows) == "table" and rows[rowId] or nil
    local k = M.liftClip(row, mode)
    if k == nil then M.stats.skip = M.stats.skip + 1; return prev(o25, vm, th, n) end
    if k < 0 then return -1 end
    local a = setActor(s, row.model)
    local Actor = require("src.colosseum.field.FieldActor")
    if not (a and a.m and Actor.clip(a.m, k + 1)) then M.stats.miss = M.stats.miss + 1; return -1 end
    local function start()
      local c = M.play(a, k, 0, false)
      if band(mode, 0x10) then a.frame = math.max(0, M.lastFrame(c) - 1) end -- CODE: end - 1.0, played on to the end
      M.stats.lift25 = M.stats.lift25 + 1
      if s.log then s:log(("xdnat5: 38.25 room %d row %d mode 0x%X: set clip %d from %.1f (%d frames)"):format(room, rowId, mode, k, a.frame, M.lastFrame(c))) end
      if band(mode, 0x80) then
        pcall(function()
          local LD = require("src.colosseum.models.LiftDoors")
          local id = LD.SND and LD.SND.RIDE or M.RIDE_SND
          require("src.colosseum.models.PropAnim").sound(s.f, id)
        end)
      end
      return M.lengthCs(c)
    end
    -- bit 0x40: the clip is waited for (a blocked native runs again each tick: the clip starts once, in the wait's start)
    if band(mode, 0x40) then return s:wait(th, "lift5", function(w) w.result = start() end, function() return M.done(a) end) end
    return start()
  end
end

function M.install(XS)
  if XS._xdnat5 then return end
  XS._xdnat5 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oU = XS.update
  if type(oU) == "function" then
    XS.update = function(s, dt, ...)
      local r = oU(s, dt, ...)
      if M.ON then local ok, e = pcall(M.step, s); if not ok then M.lastError = e end end
      return r
    end
  end
  local oR = XS.setRow
  if type(oR) == "function" then
    XS.setRow = function(s, row, on, ...)
      if M.ON and on and row and s._del24 and s._del24.rec == s.rec and s._del24.rows[row] then M.stats.kept24 = M.stats.kept24 + 1; return end -- CODE: a deleted record is not found again
      return oR(s, row, on, ...)
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat5: 45.19 %d 45.20 %d 45.21 ask %d wait %d 45.26 %d 38.25 %d (skip %d) 35.24 %d (kept hidden %d) miss %d"):format(
    t.clip19, t.stop20, t.ask21, t.wait21, t.pos26, t.lift25, t.skip, t.del24, t.kept24, t.miss)
end

return M
