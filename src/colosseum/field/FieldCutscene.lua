-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CUTSCENES (round 7): the room's MAIN function and the natives its story
-- scenes block on, for field/FieldScripts (ScriptVM).
--
-- THE MAIN FUNCTION: every room script has one function that loops forever
-- ("poll native 31, wait one frame"); it is function 4 in most rooms, 5-11
-- in the story-heavy ones (round 6 read "function 4" as a fixed slot: the
-- round-7 survey found the loop elsewhere in 15 rooms). It tests the story
-- flags each frame and calls the room's scene functions (Phenac's arrival,
-- the raid, ...). It starts after the room is loaded and runs as a thread
-- with the VM's per-thread / per-frame step caps; it yields every frame.
--
-- CHARACTER HANDLES: natives name a character by (scope, id). Scope 0 is the
-- global set: 100 = the player, 101 = the partner (character table row 2);
-- any other scope is the room (the main / setup functions get it in local 1)
-- and id is the room's character row (0-based). Talk functions get
-- local 1 = the room scope and local 2 = the talking NPC's row.
--
-- NATIVES handled here (FORMATS.md "Scripts"):
--   32 / 33          scene start / end (the player's control locked; 33 gives
--                    the field camera back)
--   36 (mode)        3 = the script camera, 0 = the follow camera
--   37 (s, id)       the follow camera follows id (back to the field camera)
--   40 (x, y, z) / 41 (pitch, yaw, roll)   the script camera (radians;
--                    yaw 0 looks along -z)
--   140 (0, x, y, z, t) / 141 (0, p, y, r, t)   tween them over t seconds
--   160 (1)          wait for the camera tween   179 (t, n) camera back
--   28 (kind, t)     fade: 3 to black, 2 from black (1 / 0 white)
--   29 (1)           wait for the fade and the camera tween
--   157 (t)          wait t seconds
--   50 (s, id, on)   show / hide a character (rows: FieldScripts; 100 / 101)
--   51 (s, id, clip, 0, loop) play the model's clip (0-based), once or looping
--   53 (s, id, 1)    wait for the clip
--   59 (s, id, x, y, z) place   60 (s, id, rx, ry, rz) set the facing (ry)
--   61 (s, id, 1, x, y, z) walk to     69 (s, id, k) the walk speed (x k)
--   62 (s, id, 1)    wait for the move / turn
--   66 (s, id, x, y, z) turn to face a point   68 (s, id, deg) turn to a facing
--   72 (s, id, n) / 73 (s, id, x, y, z) / 74 (s, id, 0)  a path: begin, add, walk
--   65 / 67 (s, id)  stand (stop the move, idle clip)
--   63 / 64 (s, id, bits)  character flag bits clear / set (kept, not used)
--   76 / 77 (s, id)  the character's own behaviour paused / resumed (kept), and its walls + character collision off / on (field/Bits53, hold76)
--   126 (1, on)      the partner follows the player (on / off)
--   131 (s, id, k)   an exclamation mark over the character
--   58 (0, 100, x1, z1, x2, z2)  is the player inside the box
--   92 () / 94 ()    this room's id / the room the player came from
--   93 ()            the room's character scope (walk-in events: "L0 = 93()")
--   152 (trainer, 1, 0) a story battle (not ported: counted as won)
--   136 / 49 / 161 / 216 / 46   scene bookkeeping (no visible effect here)
-- The rest stay logging stubs (ScriptVM).

local VM = require("src.colosseum.ScriptVM")
local MM = require("src.colosseum.render.ModelMesh")
local Actor = require("src.colosseum.field.FieldActor")

local C = {}
C.__index = C

C.GLOBAL, C.PLAYER_ID, C.PARTNER_ID = 0, 100, 101
C.PARTNER_ROW = 2           -- the character table's row for the partner
C.N31_FOLLOW = true        -- story60: the follower steps on the room loop's native 31 (0x8012EBD4)
C.PARTNER_FROM = 996        -- debug default: the partner is shown from this story milestone
C.HIDDEN_WALK66 = true     -- story66: scripted walks of a hidden partner still run (see C:update)
C.TURN_DEG = 540            -- scripted turns, degrees a second
C.WAIT_CAP = 60 * 20        -- a blocked wait gives up after 20 s (logged)
C.LONG_WAIT = 240           -- waits longer than this are logged
C.FOLLOW_GAP = 16           -- the partner keeps this far behind the player
C.FOV = math.rad(45)

C.N = {
  LOCK = 32, UNLOCK = 33, CAM_MODE = 36, CAM_FOLLOW = 37, CAM_POS = 40, CAM_ROT = 41, CAM_APPLY = 49,
  CAM_POS_T = 140, CAM_ROT_T = 141, CAM_WAIT = 160, CAM_BACK = 179, FADE = 28, FADE_WAIT = 29, SLEEP = 157,
  SHOW = 50, CLIP = 51, CLIP_WAIT = 53, PLACE = 59, ROTATE = 60, WALK = 61, MOVE_WAIT = 62,
  FLAG_CLR = 63, FLAG_SET = 64, STAND = 65, FACE_POINT = 66, STAND2 = 67, FACE = 68, SPEED = 69,
  PATH = 72, PATH_ADD = 73, PATH_GO = 74, HOLD = 76, RELEASE = 77, FOLLOW = 126, EMOTE = 131,
  IN_BOX = 58, ROOM_ID = 92, SCOPE = 93, PREV_ROOM = 94, STORY_BATTLE = 152,
  QUIET = { 136, 161, 216, 46 },
}

local function num(v) return type(v) == "number" and v or 0 end
local function angDiff(a, b)
  local d = (b - a) % 360
  if d > 180 then d = d - 360 end
  return d
end
local function smooth(t) t = math.max(0, math.min(1, t)); return t * t * (3 - 2 * t) end

function C.new(scripts)
  local self = setmetatable({ s = scripts, f = scripts.f, waits = {}, stats = { scenes = 0, waitsGaveUp = 0, natives = {} } }, C)
  self:reset()
  return self
end

function C:log(line) if self.s and self.s.log then self.s:log(line) end end

-- a new room (or the setup again): no scene state carries over
function C:reset()
  self.waits = {}
  self.evcam = nil        -- round 8: an event camera playing (FieldEventCam)
  self.cam = nil          -- the script camera { pos, rot, tp, tr }
  self.fadeA, self.fadeTo, self.fadeRate, self.fadeWhite = self.fadeA or 0, 0, 0, false
  self.locked = false
  self.rowPlace = {}      -- [row 1-based] = { x, y, z, f } placed by the scripts
  self.playerPlace = nil
  self.emotes = {}
  self.mainTh = nil
  self.follow = true
end

-- ---- characters -----------------------------------------------------------------------
-- the partner (character table row 2), one per field
function C:partner(create)
  local f = self.f
  if f.partner or not create then return f.partner end
  local row = f:character(C.PARTNER_ROW)
  local rec = row and f:modelRec(row.name, "field_common")
  if not rec then return nil end
  local m = Actor.model(f, rec)
  if not m.mesh then return nil end
  local p = f.player
  local a = Actor.new(m, row, p and p.x or 0, p and p.y or 0, p and p.z or 0, p and p.facing or 0)
  a.isPartner = true
  f.partner = a
  return a
end

function C:partnerShown()
  local f = self.f
  if f.partnerOn ~= nil then return f.partnerOn end
  return self.s.flags:test(C.PARTNER_FROM)
end

-- (scope, id) -> actor, kind ("player" | "partner" | "row"), row (1-based)
function C:who(scope, id)
  scope, id = num(scope), num(id)
  local f = self.f
  if scope == C.GLOBAL and id == C.PLAYER_ID then return f.player, "player" end
  if scope == C.GLOBAL and id == C.PARTNER_ID then return self:partner(true), "partner" end
  local row = math.floor(id) + 1
  for _, n in ipairs(f.npcs or {}) do if n.row == row then return n, "row", row end end
  return nil, "row", row
end

-- where a hidden row will stand once shown
function C:placeRow(row, x, y, z, fac)
  local p = self.rowPlace[row] or {}
  self.rowPlace[row] = p
  if x then p.x, p.y, p.z = x, y, z end
  if fac then p.f = fac end
end

function C:floorY(x, y, z)
  local coll = self.f.coll
  if not coll then return y end
  local fy = coll:floorAt(x, z, y + 12, 24)
  if fy then return fy end
  return y
end

C.CLIP_RATE = 0.5 -- r50: native 51's clip rate (sda2 -0x5EFC = 0.5 -> 0x800EC9DC), was 1 a tick
-- a scripted clip (0-based clip number of the model) on an actor
function C:playClip(a, clip, loop)
  local ci = math.floor(clip) + 1
  if not (a and a.m and a.m.anims and ci >= 1 and ci <= #a.m.anims.clips) then return false end
  a.role = "script"
  a.clipIx = ci
  a.clip = Actor.clip(a.m, ci)
  a.frame = 0
  a.oneShot = not loop
  a.oneShotDone = false
  a.oneShotT = 0
  a.waited53 = nil -- cpflow2
  return true
end

function C:stand(a)
  if not a then return end
  a.move, a.path, a.turnTo = nil, nil, nil
  a.oneShot = nil
  a.role = nil
  a:setRole("idle")
end

-- cpflow2: a scripted walk (61) / path (74) that STARTS after a one-shot clip has ENDED (51 + 53 wait, then the walk)
-- is no longer held by that clip: the game picks the walker's clip from the distance moved (0x80185B90), so it walks /
-- runs. The port kept role "script" (moveActor only re-picks the clip when not a.oneShot), so the walker slid on the
-- clip's last frame (Duking's house M2_guild_1F_1 fn 4: SILVA slid out of the door on clip 15's end frame; also
-- M1_out fn 5 row 2, M4_subway_B3 fn 5 / fn 6 row 0). Only a clip the script WAITED for (native 53 between the 51
-- and the walk): a one-shot not waited for keeps its pose through the walks (D2_valley_1 fn 73: row 9's knock-back
-- slide on clip 6, 53 only after its four 61s - unchanged).
C.DONE_ONESHOT_WALK = true
C.stats = { doneOneShotWalks = 0 }
function C.walkHandOff(a)
  if C.DONE_ONESHOT_WALK and a and a.role == "script" and a.oneShot and a.oneShotDone and a.waited53 then
    a.oneShot, a.oneShotDone, a.waited53 = nil, nil, nil
    C.stats.doneOneShotWalks = C.stats.doneOneShotWalks + 1
    return true
  end
  return false
end

function C:busyActor(a)
  return a and (a.move ~= nil or a.path ~= nil or a.turnTo ~= nil)
end

-- ---- waits ----------------------------------------------------------------------------
function C:block(th, kind, cond)
  self.waits[#self.waits + 1] = { th = th, kind = kind, cond = cond, n = 0 }
  return VM.block(th, kind)
end

-- every script frame, before the VM runs
function C:step()
  local vm = self.s.vm
  if not vm or #self.waits == 0 then return end
  local keep = {}
  for _, w in ipairs(self.waits) do
    w.n = w.n + 1
    local done = w.th.state ~= "block" or w.cond()
    if not done and w.n >= C.WAIT_CAP then
      done = true
      self.stats.waitsGaveUp = self.stats.waitsGaveUp + 1
      self:log(("wait %s gave up after %d frames"):format(w.kind, w.n))
    end
    if done then
      if w.n >= C.LONG_WAIT then self:log(("wait %s took %d frames"):format(w.kind, w.n)) end
      if w.th.state == "block" then vm:resume(w.th, 0) end
    else keep[#keep + 1] = w end
  end
  self.waits = keep
end

-- ---- the main function --------------------------------------------------------------
-- the function holding the per-frame loop: a native-31 call (push 31; native
-- with one argument). Standard functions 0..3 are skipped.
function C.findMain(bytes, h)
  if type(bytes) ~= "string" or not h then return nil end
  local pat = "\0\0\0\31\37\0\1\0\1"
  local best
  local at = 1
  while true do
    local i = bytes:find(pat, at, true)
    if not i then break end
    at = i + 1
    local off = i - 3 -- the push's opcode (0-based offset)
    if off >= 0 and bytes:byte(off + 1) == 0x08 then
      -- the function whose code holds off
      local fnAt, start = nil, -1
      for fn = 0, h.count - 1 do
        local s = h.funcs[fn]
        if s and s >= 0x18 and s <= off and s > start then
          -- the function's end: the next start
          local stop = h.size
          for _, v in ipairs(h.starts) do if v > s then stop = v; break end end
          if off < stop then fnAt, start = fn, s end
        end
      end
      if fnAt and fnAt >= 4 and (not best or fnAt < best) then best = fnAt end
    end
  end
  return best
end

-- after the room is placed: the setup's player placement, the partner, the main loop
function C:afterLoad()
  local f, s = self.f, self.s
  local pp = self.playerPlace
  if pp and f.player then
    f.player.x, f.player.z = pp.x, pp.z
    f.player.y = self:floorY(pp.x, pp.y, pp.z)
    if pp.f then f.player.facing = pp.f end
  end
  local pa = self:partner(self:partnerShown())
  if pa and f.player then
    local r = math.rad(f.player.facing or 0)
    pa.x, pa.z = f.player.x - math.sin(r) * C.FOLLOW_GAP, f.player.z - math.cos(r) * C.FOLLOW_GAP
    pa.y = self:floorY(pa.x, f.player.y, pa.z)
    pa.facing = f.player.facing
    self:stand(pa)
  end
  local vm = s.vm
  if not vm then return end
  local main = C.findMain(vm.s, vm.h)
  s.mainFn = main
  if main then
    self.mainTh = vm:spawn(main, { [0] = 0, [1] = s.SCOPE or 1, [2] = 0 }, { tag = "main" })
  end
end

-- ---- natives --------------------------------------------------------------------------
function C:natives(t)
  local selfRef = self
  local N = C.N
  local function h(n, fn)
    t[n] = function(vm, th, a, recv)
      selfRef.stats.natives[n] = (selfRef.stats.natives[n] or 0) + 1
      return fn(vm, th, a, recv)
    end
    require("src.colosseum.ScriptNatives").HANDLED[n] = true
  end
  h(N.LOCK, function() selfRef.locked = true; selfRef.stats.scenes = selfRef.stats.scenes + 1; return 0 end)
  h(N.UNLOCK, function()
    local wasLocked = selfRef.locked -- story59
    selfRef.locked = false
    selfRef.cam = nil -- the field camera again (a script that wants its camera sets it after 33)
    local p = selfRef.f.player
    -- story59: 33 (0x8012BBA8) only hands the clip back to the pad mover; a main loop that calls it every frame
    -- (Agate's M3_out) must not stand a pad-driven Wes (the walk / run clip was reset to frame 0 every frame)
    if p and (wasLocked or selfRef:busyActor(p) or not (p.role == "idle" or p.role == "walk" or p.role == "run")) then selfRef:stand(p) end
    return 0
  end)
  -- camera
  h(N.CAM_MODE, function(_, _, a)
    if num(a[2]) == 0 then selfRef.cam = nil
    else selfRef:scriptCam() end
    return 0
  end)
  h(N.CAM_FOLLOW, function() selfRef.cam = nil; return 0 end)
  h(N.CAM_POS, function(_, _, a) local c = selfRef:scriptCam(); c.pos = { num(a[2]), num(a[3]), num(a[4]) }; c.tp = nil; return 0 end)
  h(N.CAM_ROT, function(_, _, a) local c = selfRef:scriptCam(); c.rot = { num(a[2]), num(a[3]), num(a[4]) }; c.tr = nil; return 0 end)
  h(N.CAM_APPLY, function() return 0 end)
  h(N.CAM_POS_T, function(_, _, a)
    local c = selfRef:scriptCam()
    local to, d = { num(a[3]), num(a[4]), num(a[5]) }, num(a[6])
    if d <= 0 then c.pos, c.tp = to, nil else c.tp = { from = { c.pos[1], c.pos[2], c.pos[3] }, to = to, t = 0, d = d } end
    return 0
  end)
  h(N.CAM_ROT_T, function(_, _, a)
    local c = selfRef:scriptCam()
    local to, d = { num(a[3]), num(a[4]), num(a[5]) }, num(a[6])
    if d <= 0 then c.rot, c.tr = to, nil else c.tr = { from = { c.rot[1], c.rot[2], c.rot[3] }, to = to, t = 0, d = d } end
    return 0
  end)
  local function camIdle() local c = selfRef.cam; return not c or (not c.tp and not c.tr) end
  h(N.CAM_WAIT, function(_, th) if camIdle() then return 0 end return selfRef:block(th, "camera", camIdle) end)
  h(N.CAM_BACK, function() selfRef.cam = nil; return 0 end)
  -- fades
  h(N.FADE, function(_, _, a)
    local kind, d = num(a[2]), math.max(0, num(a[3]))
    selfRef.fadeWhite = kind <= 1
    selfRef.fadeTo = (kind % 2 == 1) and 1 or 0
    if d <= 0 then selfRef.fadeA = selfRef.fadeTo; selfRef.fadeRate = 0 else selfRef.fadeRate = 1 / d end
    return 0
  end)
  local function fadeIdle() return selfRef.fadeA == selfRef.fadeTo and camIdle() end
  h(N.FADE_WAIT, function(_, th) if fadeIdle() then return 0 end return selfRef:block(th, "fade", fadeIdle) end)
  h(N.SLEEP, function(_, th, a)
    local frames = math.floor(num(a[2]) * 60 + 0.5)
    if frames <= 0 then return 0 end
    th.wait, th.state = frames, "wait"
    return 0
  end)
  -- characters (rows show / hide stay with FieldScripts; 100 / 101 here)
  local rowShow = t[N.SHOW]
  h(N.SHOW, function(vm, th, a, recv)
    local scope, id, on = num(a[2]), num(a[3]), num(a[4]) ~= 0
    if scope == C.GLOBAL and id == C.PARTNER_ID then
      selfRef.f.partnerOn = on
      if on then
        local pa = selfRef:partner(true)
        if pa and selfRef.pendingPartner then
          local q = selfRef.pendingPartner
          pa.x, pa.y, pa.z = q.x, selfRef:floorY(q.x, q.y, q.z), q.z
        end
      end
      return 0
    end
    if scope == C.GLOBAL and id == C.PLAYER_ID then selfRef.f.playerHidden = not on; return 0 end
    return rowShow and rowShow(vm, th, a, recv) or 0
  end)
  h(N.CLIP, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then selfRef:playClip(who, num(a[4]), num(a[6]) ~= 0) end
    return 0
  end)
  h(N.CLIP_WAIT, function(_, th, a)
    local who = selfRef:who(a[2], a[3])
    if who then who.waited53 = true end -- cpflow2: the script waited for this clip (C.walkHandOff)
    if not (who and who.oneShot and not who.oneShotDone) then return 0 end
    return selfRef:block(th, "clip", function() return not who.oneShot or who.oneShotDone end)
  end)
  h(N.PLACE, function(_, _, a)
    local x, y, z = num(a[4]), num(a[5]), num(a[6])
    local who, kind, row = selfRef:who(a[2], a[3])
    if kind == "player" and selfRef.s.inSetup then selfRef.playerPlace = { x = x, y = y, z = z } end
    if kind == "partner" then selfRef.pendingPartner = { x = x, y = y, z = z } end
    if who then
      who.move, who.path = nil, nil
      who.x, who.z = x, z
      who.y = selfRef:floorY(x, y, z)
    elseif row then selfRef:placeRow(row, x, y, z) end
    if row and who then selfRef:placeRow(row, x, y, z) end
    return 0
  end)
  h(N.ROTATE, function(_, _, a)
    local who, kind, row = selfRef:who(a[2], a[3])
    local fac = num(a[5])
    if who then who.facing, who.turnTo = fac, nil end
    if kind == "player" and selfRef.playerPlace then selfRef.playerPlace.f = fac end
    if row then selfRef:placeRow(row, nil, nil, nil, fac) end
    return 0
  end)
  h(N.WALK, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then
      C.walkHandOff(who) -- cpflow2: an ended one-shot clip does not hold the walk
      who.path = nil
      who.move = { x = num(a[5]), y = num(a[6]), z = num(a[7]) }
      if C.KEEP_FACING63 and num(a[4]) == 0 then who.move.keepFacing63 = true end -- story63: mode 0 clears the turn flag +0x22 (0x8018AE94): the body keeps its facing
      if C.heading64 then C.heading64.start(who) end -- story64: the walk's yaw +0x40 is set once (0x8018AE84, field/Heading64)
    end
    return 0
  end)
  h(N.SPEED, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then who.speedK = num(a[4]) > 0 and num(a[4]) or 1 end
    return 0
  end)
  h(N.MOVE_WAIT, function(_, th, a)
    local who = selfRef:who(a[2], a[3])
    if not selfRef:busyActor(who) then return 0 end
    return selfRef:block(th, "move", function() return not selfRef:busyActor(who) end)
  end)
  h(N.FACE_POINT, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then
      local dx, dz = num(a[4]) - who.x, num(a[6]) - who.z
      if dx * dx + dz * dz > 1e-4 then who.turnTo = math.deg(math.atan2(dx, dz)) end
    end
    return 0
  end)
  h(N.FACE, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then who.turnTo = num(a[4]) end
    return 0
  end)
  local function standFn(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who and not selfRef:busyActor(who) and who.role == "script" and not who.oneShot then selfRef:stand(who) end
    return 0
  end
  h(N.STAND, standFn)
  h(N.STAND2, standFn)
  h(N.FLAG_SET, function(_, _, a) local who = selfRef:who(a[2], a[3]); if who then who.cflags = (who.cflags or 0) end return 0 end)
  h(N.FLAG_CLR, function() return 0 end)
  h(N.HOLD, function(_, _, a) local who = selfRef:who(a[2], a[3]); if who then who.held = true end return 0 end)
  h(N.RELEASE, function(_, _, a) local who = selfRef:who(a[2], a[3]); if who then who.held = nil end return 0 end)
  h(N.PATH, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then who.pathNext = {} end
    return 0
  end)
  h(N.PATH_ADD, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who then
      who.pathNext = who.pathNext or {}
      who.pathNext[#who.pathNext + 1] = { x = num(a[4]), y = num(a[5]), z = num(a[6]) }
    end
    return 0
  end)
  h(N.PATH_GO, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who and who.pathNext and #who.pathNext > 0 then
      C.walkHandOff(who) -- cpflow2: an ended one-shot clip does not hold the path walk
      who.path, who.pathNext, who.move = who.pathNext, nil, nil
      who.pathIx = 1
    end
    return 0
  end)
  h(N.FOLLOW, function(_, _, a) selfRef.follow = num(a[3]) ~= 0; return 0 end)
  h(31, function() selfRef.n31 = (selfRef.n31 or 0) + 1; selfRef.n31Clock = selfRef.clock60 or 0; return 0 end) -- story60: the room loop's per-frame poll runs the player's pad (0x8012E7B8) and the follower (0x8012DE94): 0x8012EBD4
  h(N.EMOTE, function(_, _, a)
    local who = selfRef:who(a[2], a[3])
    if who and select(2, pcall(require("src.colosseum.field.Spot60").add, selfRef, who)) == true then return 0 end -- story60: the game's 3D surprise model (field/Spot60)
    if who then selfRef.emotes[#selfRef.emotes + 1] = { a = who, t = 1.2 } end
    return 0
  end)
  h(N.IN_BOX, function(_, _, a)
    local p = selfRef.f.player
    if not p then return 0 end
    local x1, z1, x2, z2 = num(a[4]), num(a[5]), num(a[6]), num(a[7])
    local inside = p.x >= math.min(x1, x2) and p.x <= math.max(x1, x2) and p.z >= math.min(z1, z2) and p.z <= math.max(z1, z2)
    return inside and 1 or 0
  end)
  h(N.SCOPE, function() return selfRef.s.SCOPE or 1 end)
  h(N.ROOM_ID, function() local fr = selfRef.f.rec and selfRef.f.rec.field; return fr and fr.rid or 0 end)
  h(N.PREV_ROOM, function() return selfRef.f.prevRid or 0 end)
  h(N.STORY_BATTLE, function(_, _, a)
    local note = selfRef.s.hostTable and nil
    selfRef.s.battles = (selfRef.s.battles or 0) + 1
    local ev = selfRef.f.events
    if ev then ev:say({ ("Story battle %d - battles are not ported yet (counted as won)."):format(num(a[2])) }, 2.5) end
    return 0
  end)
  for _, n in ipairs(N.QUIET) do h(n, function() return 0 end) end
end

function C:scriptCam()
  if not self.cam then
    -- start from where the field camera is
    local f = self.f
    local c = f.camTarget or { 0, 0, 0 }
    local cp = math.cos(f.camPitch or 0.8)
    local dist = f.camDistEff or f.camDist or 80
    local ex = c[1] + math.sin(f.camYaw or 0) * cp * dist
    local ey = c[2] + math.sin(f.camPitch or 0.8) * dist
    local ez = c[3] + math.cos(f.camYaw or 0) * cp * dist
    self.cam = { pos = { ex, ey, ez }, rot = { -(f.camPitch or 0.8), f.camYaw or 0, 0 } }
  end
  return self.cam
end

-- the script camera's matrices (nil: the field camera)
function C:camera(vw, vh, far)
  local c = self.cam
  if not c then return nil end
  local p, r = c.pos, c.rot
  local pitch, yaw = r[1], r[2]
  local cp = math.cos(pitch)
  local fx, fy, fz = -math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp
  do local okG, p2 = pcall(function() return require("src.colosseum.plus.polish.PolishCamGuard").scene(self.f, p, fx, fy, fz) end); if okG and type(p2) == "table" then p = p2 end end -- polish12: a scene camera inside a + room's rock moved out along its view (polish/PolishCamGuard)
  local view = MM.lookAt(p[1], p[2], p[3], p[1] + fx * 100, p[2] + fy * 100, p[3] + fz * 100)
  local vp = MM.mul4(MM.perspective(c.fov or C.FOV, vw / vh, 2, far or 4000), view) -- round 8: c.fov (event cameras)
  return vp, view
end

-- ---- per frame ------------------------------------------------------------------------
local function tween(tw, dt)
  tw.t = tw.t + dt
  local k = smooth(tw.t / tw.d)
  local o = {}
  for i = 1, 3 do o[i] = tw.from[i] + (tw.to[i] - tw.from[i]) * k end
  return o, tw.t >= tw.d
end

-- one actor's scripted move / path / turn
function C:moveActor(a, dt)
  if a.turnTo then
    local d = angDiff(a.facing, a.turnTo)
    local step = C.TURN_DEG * dt
    if math.abs(d) <= step then a.facing, a.turnTo = a.turnTo, nil
    else a.facing = a.facing + (d > 0 and step or -step) end
  end
  local tgt = a.move
  if not tgt and a.path then
    tgt = a.path[a.pathIx]
    if not tgt then a.path = nil end
  end
  if not tgt then
    if a.role == "walk" or a.role == "run" then a:setRole("idle") end
    return
  end
  -- hold76xd: Colosseum's walker rules (Bits53's circles, Stall63, Heading64) are switched on for good by the first
  -- Colosseum / Heart of Orre room; XD played after it in the same launcher session took them too, and its scenes jammed at
  -- doors (a fresh XD session never had them). XD has its own nets (Xd10Field / Xd20Story); its 35.58 / 35.59 are natives
  -- 76 / 77 (flags 0x100 / 0x400 off / back, 0x80298F80): a held actor passes the walls
  local xd = self.f and self.f.index and self.f.index.game == "xd"
  if xd then a.noWalls53, a.noFloor53, a.noChars53 = a.hold22 and true or nil, nil, true end
  if C.bits53 and not xd then C.bits53(self, a) end -- r53: the walker's +0x24 bits 0x100 walls / 0x200 floor / 0x400 characters (field/Bits53)
  local k = a.speedK or 1
  local role = k >= 1.5 and "run" or "walk"
  local code44 = C.speed44 and C.speed44(a, k) -- round 44: speed + clip from the game's code (field/Path44)
  if code44 then role = code44.role end
  if a.role ~= "script" or not a.oneShot then
    local shown = C.stallRole63 and not xd and C.stallRole63(a, role) or role -- story63: a held walker shows the idle clip (field/Stall63)
    if a.role ~= shown then a.role = nil; a:setRole(shown) end
  end
  local speed = (a.clipIx and Actor.clipSpeed(a.m, a.clipIx) or Actor.DEFAULT_SPEED[role] or 30)
  if role == "walk" then speed = speed * k end
  if code44 then speed = code44.v end
  local dx, dz = tgt.x - a.x, tgt.z - a.z
  local d = math.sqrt(dx * dx + dz * dz)
  local stepLen = speed * dt
  local h64x, h64z, h64w -- story64: a native-61 walk steps along its start yaw (field/Heading64)
  if C.heading64 and not xd and a.move then h64x, h64z, h64w = C.heading64.dir(a) end
  if d > 1e-3 then
    local want = h64w or math.deg(math.atan2(dx, dz)) -- story64: + the walk's yaw
    if not a.turnTo and not (a.move and a.move.keepFacing63) then -- story63: + a native-61 mode-0 walk does not turn
      local dd = angDiff(a.facing, want)
      local turn = C.TURN_DEG * dt
      a.facing = (math.abs(dd) <= turn) and want or (a.facing + (dd > 0 and turn or -turn))
    end
  end
  -- colift1 (user bug 2026-12-28, Pyrite building 4F fn 9: "they walk down the stairs but don't disappear down the stairs
  -- when they should", "it takes forever"): a path leg whose point lies well UNDER the floor there (73 (-22, -22, -28):
  -- the hunters' secret stair; the room's collision has no stair floor) follows its straight 3D line down, as the
  -- disc's path does, with no floor snap and no character push - the first runner stood on the floor at the leg's end
  -- (y 0) and held the second there for good, so 62 never returned and 50 never hid them.
  local down3 = false
  if C.PATH_DOWN and a.path and not a.move and type(tgt.y) == "number" then
    if a.down3 ~= tgt then
      local fy = self:floorY(tgt.x, a.y, tgt.z)
      if tgt.y < fy - C.PATH_DOWN_DY and tgt.y < a.y - C.PATH_DOWN_DY then a.down3 = tgt; C.stats.pathDown = (C.stats.pathDown or 0) + 1 end
    end
    down3 = a.down3 == tgt
  end
  if d <= stepLen then
    a.x, a.z = tgt.x, tgt.z
    if down3 then a.y = tgt.y -- colift1
    elseif not a.noFloor53 then a.y = self:floorY(a.x, a.y, a.z) end -- r53: bit 0x200 clear = no floor step
    if a.move then a.move = nil
    elseif a.path then
      a.pathIx = a.pathIx + 1
      if a.pathIx > #a.path then a.path = nil end
    end
    if not a.move and not a.path then a.role = nil; a:setRole("idle") end
  else
    local ox63, oy63, oz63 = a.x, a.y, a.z -- story63: the position before the step (field/Stall63)
    local nx, nz = a.x + dx / d * stepLen, a.z + dz / d * stepLen
    if h64x then nx, nz = a.x + h64x * stepLen, a.z + h64z * stepLen end -- story64: along +0x40 (0x80188214)
    -- round 8: the room's walls stop a scripted walk (as the player's) unless
    -- native 151 turned them off for this character; a walk a wall holds
    -- for STALL seconds is placed at its target (logged)
    local coll = self.f.coll
    if C.chars53 and not a.noChars53 and not down3 and a.pathFree ~= tgt then nx, nz = C.chars53(self, a, nx, nz) end -- r53: bit 0x400 = the other characters' circles (0x8010FDF8); colift1: not on a leg down under the floor
    local through2 = (C.PATH_THROUGH and a.path and not a.move and a.through2 == tgt) or down3 -- cpflow2: this path leg goes on through the wall that held it; colift1: + a leg down under the floor
    if coll and not a.noWalls and not a.noWalls53 and C.WALK_WALLS and not through2 then -- r53: + bit 0x100 clear = no walls
      local px, pz = coll:pushWalls(nx, a.y, nz, a.radius or 4, a.height or 17)
      local ex, ez = tgt.x - px, tgt.z - pz
      if not (C.stall63 and a.move and not xd) and math.sqrt(ex * ex + ez * ez) > d - stepLen * 0.25 then -- story63: a native-61 walk (a.move) takes the game's rule instead (paths: no counter in 0x8018524C)
        a.stallT = (a.stallT or 0) + dt
        -- cpflow2 (RECONSTRUCTED): a scripted PATH (74) held by a wall ran in place with its run clip, then popped to the
        -- point after C.STALL s (Pyrite building 4F fn 9: the two hunters at the secret stair, collision object 5 -
        -- on until fn 11 - across their path). The game has no held counter for paths (0x8018524C) and its scene plays
        -- through, so its path walker is not held there: after PATH_THROUGH_T s held, this leg goes on through the wall
        -- with its walk / run clip. Native-61 walks keep the game's held rule (Stall63); the player is not affected.
        if C.PATH_THROUGH and a.path and not a.move and a.stallT > C.PATH_THROUGH_T then
          a.through2, a.stallT = tgt, 0
          C.stats.pathThrough = (C.stats.pathThrough or 0) + 1
          self:log("scripted path held by a wall: the leg goes on through it (cpflow2)")
          px, pz = nx, nz
        end
        if a.stallT > C.STALL then
          px, pz = tgt.x, tgt.z
          a.stallT = 0
          self.stats.wallStalls = (self.stats.wallStalls or 0) + 1
          self:log(("scripted walk held by a wall for %.1f s: placed at its target"):format(C.STALL))
        end
      else a.stallT = 0 end
      nx, nz = px, pz
    end
    a.x, a.z = nx, nz
    -- hold76: a path leg another CHARACTER holds (a scene that did not take its actors' circles away with native 76) goes
    -- on past them after C.PATH_FREE_T s: the wait for it lasted its whole cap (20 s) with everyone walking on the spot
    if a.path and not a.move and C.PATH_FREE_T then
      if d - math.sqrt((tgt.x - nx) ^ 2 + (tgt.z - nz) ^ 2) < stepLen * 0.25 then
        a.heldT = (a.heldT or 0) + dt
        if a.heldT > C.PATH_FREE_T then a.pathFree, a.heldT = tgt, 0; C.stats.pathFree = (C.stats.pathFree or 0) + 1 end
      else a.heldT = 0 end
    end
    if down3 then a.y = a.y + (tgt.y - a.y) * math.min(1, stepLen / d) -- colift1: the straight 3D line down
    elseif not a.noFloor53 then a.y = self:floorY(a.x, a.y, a.z) end -- r53: bit 0x200 clear = no floor step
    if h64x and C.heading64.after(self, a, tgt, d) then -- story64: farther than before the step -> on the target, the walk ends (0x80185B2C)
      a.move = nil
      if not a.path then a.role = nil; a:setRole("idle") end
    elseif C.stall63 and a.move and not xd and C.stall63(self, a, ox63, oy63, oz63, tgt, dt) then -- story63: held > 60 frames -> placed at the target, the walk ends (0x801858C4)
      if a.move then a.move = nil elseif a.path then a.pathIx = a.pathIx + 1; if a.pathIx > #a.path then a.path = nil end end
      if not a.move and not a.path then a.role = nil; a:setRole("idle") end
    end
  end
end
C.WALK_WALLS = true -- round 8
C.KEEP_FACING63 = true -- story63: native 61's mode argument (0 = walk without turning, 0x8018AACC)
C.STALL = 1.0
C.PATH_THROUGH = true    -- cpflow2: a held path leg goes on through the wall (see moveActor)
C.PATH_THROUGH_T = 0.15  -- cpflow2: seconds held before it does (RECONSTRUCTED)
C.PATH_FREE_T = 1.0       -- hold76: seconds a path leg may be held by another character
C.PATH_DOWN = true       -- colift1: a path leg to a point under the floor walks its 3D line down (see moveActor)
C.PATH_DOWN_DY = 12      -- colift1: u under the floor (and under the walker) that makes a leg go down (more than a raised floor's 8)

-- the partner trails the player
function C:followPartner(pa, dt)
  local p = self.f.player
  if not (p and pa) then return end
  local dx, dz = p.x - pa.x, p.z - pa.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d > 120 then
    -- too far (a warp, a placement): next to the player
    local r = math.rad(p.facing or 0)
    pa.x, pa.z = p.x - math.sin(r) * C.FOLLOW_GAP, p.z - math.cos(r) * C.FOLLOW_GAP
    pa.y = self:floorY(pa.x, p.y, pa.z)
    return
  end
  if d > C.FOLLOW_GAP + 2 then
    local role = d > C.FOLLOW_GAP * 2.5 and "run" or "walk"
    if pa.role ~= role then pa:setRole(role) end
    local speed = (pa.clipIx and Actor.clipSpeed(pa.m, pa.clipIx) or Actor.DEFAULT_SPEED[role])
    local stepLen = math.min(d - C.FOLLOW_GAP, speed * dt)
    pa.facing = math.deg(math.atan2(dx, dz))
    pa.x, pa.z = pa.x + dx / d * stepLen, pa.z + dz / d * stepLen
    pa.y = self:floorY(pa.x, pa.y, pa.z)
  elseif pa.role == "walk" or pa.role == "run" then
    pa:setRole("idle")
  end
end

-- story60 (user bugs: Wes walks during scenes / between a scene's actors): the player's pad moves Wes only from
-- native 31 (0x8012EBD4 -> 0x8012E7B8 -> 0x8012E388), which the room loop calls once a frame; a scene the loop
-- runs (inline or by waiting on it) holds the loop, so the pad does nothing until the loop polls again - with or
-- without the scene lock 32. The port lets the pad move Wes only while the loop polled within the last frames.
C.PAD_GATE = true
C.PAD_SLACK = 3 / 60
function C:padOpen()
  if not C.PAD_GATE then return true end
  local th = self.mainTh
  if not th or th.state == "done" or self.n31Clock == nil then return true end -- a room with no loop / before its first poll
  return (self.clock60 or 0) - self.n31Clock <= C.PAD_SLACK + 1e-6
end

function C:update(dt)
  local f = self.f
  self.clock60 = (self.clock60 or 0) + (dt or 0) -- story60
  -- camera tweens
  if self.evcam then require("src.colosseum.field.FieldEventCam").update(self, dt) end -- round 8: an event camera
  local c = self.cam
  if c then
    if c.tp then local done; c.pos, done = tween(c.tp, dt); if done then c.pos = c.tp.to; c.tp = nil end end
    if c.tr then local done; c.rot, done = tween(c.tr, dt); if done then c.rot = c.tr.to; c.tr = nil end end
  end
  -- fade
  if self.fadeA ~= self.fadeTo then
    if self.fadeRate <= 0 then self.fadeA = self.fadeTo
    else
      local step = self.fadeRate * dt
      if self.fadeA < self.fadeTo then self.fadeA = math.min(self.fadeTo, self.fadeA + step)
      else self.fadeA = math.max(self.fadeTo, self.fadeA - step) end
    end
  end
  -- actors: scripted moves, one-shot clips
  local list = {}
  for _, n in ipairs(f.npcs or {}) do list[#list + 1] = n end
  if f.player then list[#list + 1] = f.player end
  local pa = f.partner
  if pa and self:partnerShown() then
    list[#list + 1] = pa
    pa:update(dt)
  elseif pa and C.HIDDEN_WALK66 and (pa.move or pa.path or pa.turnTo) then -- story66: native 50 (0x8018C1E8) only writes +0x21 and the model's draw flag (0x8018FB60 -> 0x800E4014): a hidden Rui still walks (M2_out fn 24: N50 by fn 30, then N61 / N62 on 101 held the scene)
    list[#list + 1] = pa
  end
  for _, a in ipairs(list) do
    if a.move or a.path or a.turnTo then self:moveActor(a, dt) end
    if a.oneShot and a.clip then
      local len = math.max(1, a.clip.frames)
      a.oneShotT = (a.oneShotT or 0) + dt * Actor.FPS * C.CLIP_RATE -- r50: native 51 (0x8018B76C) plays at 0.5 a tick
      if a.oneShotT >= len then a.frame = len - 1; a.oneShotDone = true -- r50: ended at the clip's end frame (0x800EC954), not one before
      else a.frame = math.min(len - 1, a.oneShotT) end
    end
  end
  -- story60 (user bug: Rui stood after the sack / after a scene until a room change): in the game the follower moves
  -- when the room loop runs native 31 (0x8012EBD4 -> 0x8012DE94) - not while a scene holds that loop - and its
  -- mover sets her walk / run clip over a scene's last clip; the port waited for the clip role to be cleared
  local n31 = C.N31_FOLLOW and self.n31 ~= nil and self.n31 ~= self._n31seen
  do local DH = package.loaded["src.colosseum.field.DoorHold66"]; if n31 and DH and DH.holding(f.events) then n31 = false end end -- story66: native 31 is held inside a door's native 96
  self._n31seen = self.n31
  if n31 and pa and self:partnerShown() and self.follow and not (pa.move or pa.path or pa.turnTo) and not (pa.oneShot and not pa.oneShotDone) then
    if pa.role == "script" then pa.oneShot = nil; pa:setRole("idle") end
    self:followPartner(pa, dt)
  elseif not C.N31_FOLLOW and pa and self:partnerShown() and self.follow and not (pa.move or pa.path or pa.turnTo or pa.role == "script") then
    self:followPartner(pa, dt)
  end
  -- emotes
  local keep = {}
  for _, e in ipairs(self.emotes) do e.t = e.t - dt; if e.t > 0 then keep[#keep + 1] = e end end
  if self.spot60 then pcall(require("src.colosseum.field.Spot60").update, self, dt) end -- story60
  self.emotes = keep
end

-- is the player's walk under the script (a scene's moves, clips)?
-- (anims: a scripted clip counts too; doors only ask about walks)
function C:drivesPlayer(anims)
  local p = self.f.player
  if self.locked then return true end
  if not p then return false end
  if p.move or p.path then return true end
  return anims and (p.turnTo ~= nil or p.role == "script") or false
end

-- ---- drawing --------------------------------------------------------------------------
-- the screen point of a world point with the last frame's matrices
function C:project(L, x, y, z)
  local vp = self.f.viewProj
  if not vp then return nil end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.01 then return nil end
  return L.view.x + (cx / cw * 0.5 + 0.5) * L.view.w, L.view.y + (0.5 - cy / cw * 0.5) * L.view.h
end

function C:drawOverlay(L)
  local g = love.graphics
  for _, e in ipairs(self.emotes) do
    local a = e.a
    local sx, sy = self:project(L, a.x, a.y + (a.height or 17) + 4, a.z)
    if sx then
      local r = 14 * L.u
      g.setColor(1, 1, 1, 0.95)
      g.circle("fill", sx, sy - r, r)
      g.setColor(0.85, 0.1, 0.1, 1)
      g.setFont(self.f:font(22 * L.u))
      g.printf("!", sx - r, sy - r - self.f:font(22 * L.u):getHeight() / 2, r * 2, "center")
    end
  end
  if self.fadeA > 0 then
    local w = self.fadeWhite and 1 or 0
    g.setColor(w, w, w, self.fadeA)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  end
  g.setColor(1, 1, 1, 1)
end

function C:hudLine()
  local n = 0
  for _ in pairs(self.stats.natives) do n = n + 1 end
  return ("main fn %s  scene %s  scenes %d  camera %s  fade %.2f  waits %d  partner %s  cut natives used %d"):format(
    tostring(self.s.mainFn or "-"), self.locked and "ON" or "off", self.stats.scenes, self.cam and "script" or "follow",
    self.fadeA, #self.waits, self:partnerShown() and (self.follow and "follows" or "held") or "-", n)
end

do local oNew = C.new; function C.new(...) pcall(function() require("src.colosseum.field.RuiFollow2").install() end); return oNew(...) end end -- fixcore2: Rui follows in rooms with no script loop (the + rooms) and stands where she can (field/RuiFollow2)

return C
