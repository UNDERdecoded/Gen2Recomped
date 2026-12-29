-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-2 (-- xdnat2): CHARACTER NATIVES 35.96 / 35.97 (talking mouth on / off), 35.74 / 35.52
-- (ride a room set's joint / get off) and 35.108 (model scale), plus the FIELD BLINK the game really plays.
-- Installed from XdCut1.install. Env XDNAT2=0 = before (the five return 0 and do nothing; no joint blink).
-- FROM CODE (start.dol USA; class 35 table 0x8040C0D8; every case ends at 0x801C5A0C `li r3, 0`: no result, so no
-- script can wait or loop on any of them):
--   * 35.96 (char) = case 0x801C5728 -> 0x80298248 -> char lookup 0x802982D8 -> 0x802A16EC: TALKING MOUTH ON. Not when
--     the character's flag 0x20000 is set (0x80297604) or the mouth already moves (+0x14D): for the row's 7 mouth parts
--     (row +0x28 .. +0x2E, signed bytes) 0x802A19E4(model, part, ANIM 2, LOOP 1, frame 0.0) -> handles +0x190 + 4k; when
--     any started: +0x14D = 1 and +0x1AC = 1.5 (r2-0x44B4). Per frame (0x802A1870): +0x1AC -= the frame's seconds;
--     below 0 -> 0x802A1644 (the 35.97 path). So one 35.96 moves the mouth for 1.5 s, and a 35.96 while it moves does
--     NOT restart the 1.5 s (D4_tower_1F_1 chirilu_mausu: 35.96, wait 2 s, 35.97 = 1.5 s of talk in every 2.5 s).
--   * 35.97 (char) = case 0x801C5738 -> 0x80298224 -> 0x802A1644: MOUTH OFF when on: every +0x190 handle removed
--     (0x800FF898 + 0x801007E4), +0x190 = -1, +0x14D = 0.
--   * THE PART CLIPS ARE JOINT CLIPS, not material clips: 0x802A19E4 -> 0x800FC918(model, part) (the model's joint
--     number `part`, +1 when the model flag 0x20000 is set) -> 0x800FFBE0(part, anim, loop, frame): anim < the model's
--     clip count (+0x6C); the model set's AnimJoint[anim] (+4) and, for a model with flag 8, ShapeAnimJoint[anim] (+0xC)
--     at that joint -> 0x802524D0 (HSD JObjAddAnim: joint, AnimJoint, MatAnim = NULL, ShapeAnim), the joint's own
--     rate = the model's +0x7C (35.103). So the field BLINK (0x802A193C, 35.94 / 95 = XD-NATIVES-1's XdCut7) plays
--     joint clip 1 (port clip 2) once on the row's 4 eye joints, and the mouth joint clip 2 (port clip 3) looped on
--     the 7 mouth joints. The disc's people have exactly that: e.g. lilya_0100 (Lovrina) clip 2 (9 frames) moves only
--     joints 32 / 38 (the lids, translate y / z), clip 3 (9 frames) only joint 26 (the jaw, rotate x 0 .. 0.262);
--     mana_0100 4 lid joints + 1 jaw joint. Both clips are already in the port's .canm (every clip is imported), so
--     the "559 models with no material animation" never needed one: no re-import.
--   * 35.74 (char, flag, joint, id) = case 0x801C546C -> 0x802994E8(char, room handle 0x80120BD0(), id = top(1),
--     joint = top(2), flag = top(3) byte): first gets off (0x8029942C(char, 1)), +0x11C / +0x120 / +0x124 = handle /
--     id / joint, 0x80299594: the model of (handle, id) - id = room file << 16 | 0x1000 | k = the room's SET k + 1
--     (Xd13Heal / XdDoors' rule) - its joint `joint` (0x800FC918) -> 0x800F8110(char model, joint, 7 or 8 (flag 1),
--     0, global byte): +0x5A8 = the parent; when the global byte is not 1 the character KEEPS its world place (its
--     place / turn / scale become the joint-local +0x5B4 / +0x5C0 / +0x5CC through the joint's inverse); then
--     +0xE = 0 and +0x40 from 0x80297694. While attached, position / scale writes go to the local fields
--     (0x800F7DDC / 0x800F7D24). Scripts: crane_move (S3_labo_B1up, D6_fort_5F), M6_out pier_move / zack_repair,
--     D6_out_dome wazuru_talk / ev_goligan_fight (set 4 joint 3), D4_out_2 carpet_move_2, elevators.
--   * 35.52 (char, b) = case 0x801C4784 -> 0x8029942C(char, b ~= 0): when attached (+0x124 >= 0): +0x11C..+0x124 = -1,
--     0x800F7F80(model, b) detaches (+0x5A8 = 0; b: the local place becomes the place), and for the player-type
--     ids 0x65 / 0x68 / 0x69 0x802979AC sets the mover's target to where the model now is (+0x54 = 0).
--   * 35.108 (char, vec) = case 0x801C5894 -> 0x800F7D24(model, vec): the model's SCALE +0x30 / +0x34 / +0x38 (the
--     local +0x5CC.. when attached). Scripts: D3_ship_B1_3 move_usohachi_* 1.5 / 1.3 / 1.2 then 1; S3_out / S3_labo_1F
--     1.1 (vector constants).
-- PORT:
--   * the face joints of a clip = the joints whose keys CHANGE inside a short clip (<= 16 frames, <= 8 joints):
--     RECONSTRUCTED stand-in for the row's eye / mouth part bytes; on the disc's people they are exactly the lid / jaw
--     joints. Over the 254 character .canm: 6 blink / 27 mouth this way (the rest: clip 2 / 3 is a 2-key body pose
--     whose eye joints only the row names, or empty = a flag-8 shape clip, not imported). With the NEXT CACHE row
--     bytes (XdFormats ROW_EYES = XDNAT1ROW, ROW_MOUTH = XDNAT2ROW -> index row.eyes / row.mouth) M.partJoints uses
--     the row's joints instead. Drawn as a Skeleton chanHook over the body clip (FieldActor.draw).
--   * the blink's timer stays XdCut7's (35.94 state a.blink94); a model with material animation keeps XdCut7's own
--     timer (its MatAnim.posed path steps it) and the joint blink follows that timer's blinks.
--   * a rider follows the joint's position in world axes (the joint's turn is not added: RideRoom7's rule); a move
--     the script makes while riding shifts the rider's offset (the game's local place). 35.52 keeps the world place.
-- No game data here.

local M = { ON = os.getenv("XDNAT2") ~= "0" }
M.EYE_CLIP, M.MOUTH_CLIP = 2, 3 -- CODE: anim 1 / anim 2 = the port's 1-based clips 2 / 3
M.MOUTH_SECS = 1.5               -- CODE: +0x1AC = r2-0x44B4
M.FACE_MAX_FRAMES = 16           -- RECONSTRUCTED: the face clips on the disc are 9 frames
M.FACE_MAX_JOINTS = 8            -- RECONSTRUCTED: the row has 4 eye / 7 mouth parts
M.EPS = 1e-4
M.SET_LO, M.SET_HI = 0x1000, 0x2000
M.stats = { mouthOn = 0, mouthOff = 0, mouthAuto = 0, noMouth = 0, blinks = 0, ride = 0, rideMiss = 0, off = 0,
  scale = 0, deferred = 0, miss = 0, drawn = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function FA() return require("src.colosseum.field.FieldActor") end

-- ---- pure ---------------------------------------------------------------------------------------------
-- a decoded clip (CanmFormat.decodeClip) -> { list = {joints}, set = {[j] = true} } of the joints whose keys change,
-- or nil (no clip, not a short clip, nothing changes, too many joints)
function M.faceJoints(clip)
  if type(clip) ~= "table" or type(clip.tracks) ~= "table" then return nil end
  local fr = num(clip.frames)
  if fr <= 0 or fr > M.FACE_MAX_FRAMES then return nil end
  local list, set = {}, {}
  for j, tracks in pairs(clip.tracks) do
    local moving = false
    for _, t in pairs(tracks) do
      local lo, hi = math.huge, -math.huge
      for _, k in ipairs(t.keys or {}) do
        local v = k[2]
        if type(v) == "number" then if v < lo then lo = v end; if v > hi then hi = v end end
      end
      if hi - lo > M.EPS then moving = true; break end
    end
    if moving then list[#list + 1] = j; set[j] = true end
  end
  if #list == 0 or #list > M.FACE_MAX_JOINTS then return nil end
  table.sort(list)
  return { list = list, set = set }
end

-- with the row's part bytes (XdFormats ROW_EYES / ROW_MOUTH, NEXT CACHE): the clip's tracks on those joints (game
-- joint p, 0-based -> port joint p + 1; p + 2 when only that numbering moves anything - the model flag 0x20000 case)
local function moves(clip, j)
  for _, t in pairs(clip.tracks[j] or {}) do
    local lo, hi = math.huge, -math.huge
    for _, k in ipairs(t.keys or {}) do local v = k[2]; if type(v) == "number" then lo = math.min(lo, v); hi = math.max(hi, v) end end
    if hi - lo > M.EPS then return true end
  end
  return false
end
function M.partJoints(clip, parts)
  if type(clip) ~= "table" or type(clip.tracks) ~= "table" or type(parts) ~= "table" or num(clip.frames) <= 0 then return nil end
  local best
  for _, shift in ipairs({ 1, 2 }) do
    local list, set, any = {}, {}, false
    for _, p in ipairs(parts) do
      local j = type(p) == "number" and p >= 0 and p + shift or nil
      if j and clip.tracks[j] and not set[j] then list[#list + 1] = j; set[j] = true; if moves(clip, j) then any = true end end
    end
    if #list > 0 and (any or not best) then best = { list = list, set = set, any = any } end
    if best and best.any then break end
  end
  if not best then return nil end
  table.sort(best.list)
  return { list = best.list, set = best.set }
end

-- a room object id -> the room set number (1-based) or nil (file << 16 | 0x1000 | k -> k + 1)
function M.setOf(id)
  local low = math.floor(num(id)) % 0x10000
  if low < M.SET_LO or low >= M.SET_HI then return nil end
  return low - M.SET_LO + 1
end

-- 35.96 on a mouth state: the new state (nil = no mouth joints; an open mouth is left as it is - no restart)
function M.mouthOn(st, has)
  if not has then return st end
  if st then return st end
  return { f = 0, left = M.MOUTH_SECS }
end

-- advance a mouth state dt seconds at `fps` clip frames a second over a clip of `frames`; nil when it closed
function M.mouthStep(st, dt, fps, frames)
  if not st then return nil end
  st.left = st.left - dt
  if st.left < 0 then return nil end
  local len = math.max(1, num(frames))
  st.f = (st.f + dt * fps) % len
  return st
end

-- advance a one-shot blink; nil when its clip ended
function M.eyeStep(st, dt, fps, frames)
  if not st then return nil end
  st.f = st.f + dt * fps
  if st.f >= math.max(0, num(frames)) then return nil end
  return st
end

-- the rider's new place: the joint's place + the offset; a move made since the last write shifts the offset
function M.rideStep(r, ax, ay, az, jx, jy, jz)
  if r.wx then
    r.off[1] = r.off[1] + (ax - r.wx); r.off[2] = r.off[2] + (ay - r.wy); r.off[3] = r.off[3] + (az - r.wz)
  end
  local x, y, z = jx + r.off[1], jy + r.off[2], jz + r.off[3]
  r.wx, r.wy, r.wz = x, y, z
  return x, y, z
end

-- a row-major model matrix scaled per model axis (35.108)
function M.scaled(m, s)
  if not (m and s) then return m end
  local o = {}
  for i = 1, 16 do o[i] = m[i] end
  for r = 0, 2 do
    o[r * 4 + 1] = o[r * 4 + 1] * s[1]; o[r * 4 + 2] = o[r * 4 + 2] * s[2]; o[r * 4 + 3] = o[r * 4 + 3] * s[3]
  end
  return o
end

-- ---- the actor side -------------------------------------------------------------------------------------
-- the model's face joints for clip ci (cached on the shared model)
function M.faceOf(a, ci)
  local m = a and a.m
  if not (m and m.anims) then return nil end
  local row = type(a.crow) == "table" and a.crow or nil
  local parts = row and (ci == M.EYE_CLIP and row.eyes or ci == M.MOUTH_CLIP and row.mouth) or nil
  if type(parts) ~= "table" then parts = nil end
  local key = parts and (ci .. ":" .. table.concat(parts, ",")) or ci
  m._face8 = m._face8 or {}
  local f = m._face8[key]
  if f == nil then
    local ok, c = pcall(FA().clip, m, ci)
    if parts then f = ok and c and M.partJoints(c, parts) or false
    else f = ok and c and M.faceJoints(c) or false end
    if f then f.clip = c end
    m._face8[key] = f
  end
  return f or nil
end

local function fpsOf(a)
  local A = FA()
  return (A.FPS or 60) * (A.CLIP_RATE or 1) * (a.rate or 1)
end

function M.startBlink(a)
  if not M.ON or not M.faceOf(a, M.EYE_CLIP) then return false end
  a.face8 = a.face8 or {}
  a.face8.eye = { f = 0 }
  M.stats.blinks = M.stats.blinks + 1
  return true
end

-- per tick (XS.update): blink timer, open eyes / mouth, riders
function M.stepActor(s, a, dt)
  local fc = a.face8
  local fps = fpsOf(a)
  -- the blink timer: XdCut7's 35.94 state; models without material animation are stepped here
  local b = a.blink94
  if b and b.on then
    b.owner8 = a
    local mat = a.m and a.m.rec and a.m.rec.mat
    if not mat and M.faceOf(a, M.EYE_CLIP) then
      local X7 = package.loaded["src.xd.XdCut7"]
      local fire = X7 and X7.blinkStep and X7._xdnat2step and X7._xdnat2step(b, dt)
      if fire then M.startBlink(a); fc = a.face8 end
    end
  end
  if fc then
    local e = fc.eye and M.faceOf(a, M.EYE_CLIP)
    fc.eye = e and M.eyeStep(fc.eye, dt, fps, e.clip.frames) or nil
    local mo = fc.mouth and M.faceOf(a, M.MOUTH_CLIP)
    local was = fc.mouth
    fc.mouth = mo and M.mouthStep(fc.mouth, dt, fps, mo.clip.frames) or nil
    if was and not fc.mouth then M.stats.mouthAuto = M.stats.mouthAuto + 1 end
    if not fc.eye and not fc.mouth then a.face8 = nil end
  end
  local r = a.ride74
  if r then
    local LD = require("src.colosseum.models.LiftDoors")
    local jx, jy, jz = LD.jointPos(r.act, r.pj or r.joint) -- xdcut8: r.pj = the joint's RObj target (XdCnst8)
    if jx then a.x, a.y, a.z = M.rideStep(r, a.x, a.y, a.z, jx, jy, jz) end
  end
end

function M.step(s, dt)
  if not M.ON or not s or not s.f then return end
  local f = s.f
  if f.player then M.stepActor(s, f.player, dt) end
  for _, a in ipairs(f.npcs or {}) do M.stepActor(s, a, dt) end
end

-- the room set actor of object id (file << 16 | 0x1000 | k)
function M.setActor(f, id)
  local k = M.setOf(id)
  if not k then return nil end
  local P = f and f.props
  for _, a in ipairs(P and P.list or {}) do if a.prop and a.prop.set == k then return a end end
  for _, a in ipairs(P and P.ambient or {}) do if a.ambSet == k then return a end end
  return nil
end

-- ---- natives -------------------------------------------------------------------------------------------
local function actorOrDefer(s, n, fn, vm, th)
  if not (s and n and s.actorOf) then return nil end
  local a, kind = s:actorOf(n.recv)
  -- the room's PREPROCESS runs before the rows are placed (XdCut6 DEFER): queue and replay in afterLoad
  if not a and kind == "row" and s._setup6 then
    local vals = {}
    for k = 1, 3 do vals[k] = n.top and n.top(k) end
    s._defer6 = s._defer6 or {}
    s._defer6[#s._defer6 + 1] = { o = fn, vm = vm, th = th, n = { recv = n.recv, top = function(k) return vals[k] end } }
    M.stats.deferred = M.stats.deferred + 1
    return nil
  end
  if not a then M.stats.miss = M.stats.miss + 1 end
  return a
end

function M.natives(s, nat)
  if not M.ON then return end
  nat[35] = nat[35] or {}
  local ch = nat[35]
  local f96, f97, f74, f52, f108
  f96 = function(vm, th, n)
    local a = actorOrDefer(s, n, f96, vm, th)
    if a then
      local has = M.faceOf(a, M.MOUTH_CLIP) ~= nil
      if not has then M.stats.noMouth = M.stats.noMouth + 1 end
      a.face8 = a.face8 or {}
      a.face8.mouth = M.mouthOn(a.face8.mouth, has)
      if not (a.face8.mouth or a.face8.eye) then a.face8 = nil end
      M.stats.mouthOn = M.stats.mouthOn + 1
    end
    return 0
  end
  f97 = function(vm, th, n)
    local a = actorOrDefer(s, n, f97, vm, th)
    if a then
      if a.face8 then a.face8.mouth = nil; if not a.face8.eye then a.face8 = nil end end
      M.stats.mouthOff = M.stats.mouthOff + 1
    end
    return 0
  end
  f74 = function(vm, th, n)
    local a = actorOrDefer(s, n, f74, vm, th)
    if a then
      a.ride74 = nil -- CODE: 0x8029942C(char, 1) first
      local act = M.setActor(s.f, argN(n, 1))
      local joint = math.max(0, math.floor(argN(n, 2)))
      local LD = require("src.colosseum.models.LiftDoors")
      local jx, jy, jz
      local pj = act and require("src.xd.XdCnst8").target(act, joint) or joint -- xdcut8: a constrained locator rides its target (crane claw)
      if act then jx, jy, jz = LD.jointPos(act, pj) end
      if s.log and pj ~= joint then s:log(("xdcut8: 35.74 set %s joint %d rides joint %d (RObj)"):format(tostring(M.setOf(argN(n, 1))), joint, pj)) end -- xdcut8
      if jx then
        a.ride74 = { act = act, joint = joint, pj = pj, off = { (a.x or 0) - jx, (a.y or 0) - jy, (a.z or 0) - jz } } -- CODE: keeps its world place; xdcut8: + pj
        a.move, a.path = nil, nil
        M.stats.ride = M.stats.ride + 1
      else
        M.stats.rideMiss = M.stats.rideMiss + 1
        if s.log then s:log(("xdnat2: 35.74 set %s joint %d not a room actor (static set): rider stays"):format(tostring(M.setOf(argN(n, 1))), joint)) end
      end
    end
    return 0
  end
  f52 = function(vm, th, n)
    local a = actorOrDefer(s, n, f52, vm, th)
    if a and a.ride74 then a.ride74 = nil; M.stats.off = M.stats.off + 1 end
    return 0
  end
  f108 = function(vm, th, n)
    local a = actorOrDefer(s, n, f108, vm, th)
    local v = n and n.top and n.top(1)
    local p = v and type(v.v) == "table" and v.v or nil
    if a and p then
      local x, y, z = num(p[1] or p.x), num(p[2] or p.y), num(p[3] or p.z)
      if math.abs(x - 1) < 1e-6 and math.abs(y - 1) < 1e-6 and math.abs(z - 1) < 1e-6 then a.scale108 = nil
      else a.scale108 = { x, y, z } end
      M.stats.scale = M.stats.scale + 1
    end
    return 0
  end
  ch[96], ch[97], ch[74], ch[52], ch[108] = f96, f97, f74, f52, f108
end

-- ---- the hooks -------------------------------------------------------------------------------------------
-- FieldActor.draw: the open face joints' channels from their clip over the body clip; FieldActor.world: 35.108
function M.wrapActor(A)
  if type(A) ~= "table" or A._xdnat2 then return end
  A._xdnat2 = true
  local oW = A.world
  if type(oW) == "function" then
    A.world = function(self, ...)
      local m = oW(self, ...)
      if M.ON and self.scale108 then return M.scaled(m, self.scale108) end
      return m
    end
  end
  local oD = A.draw
  if type(oD) ~= "function" then return end
  local H = require("src.colosseum.HsdAnim")
  A.draw = function(self, vp, view, opts)
    local fc = M.ON and self.face8
    local mesh = fc and self.m and self.m.mesh
    local sk = mesh and mesh.skin and mesh.skin.skeleton
    if not sk then return oD(self, vp, view, opts) end
    local layers = {}
    if fc.eye then local e = M.faceOf(self, M.EYE_CLIP); if e then layers[#layers + 1] = { e, fc.eye.f } end end
    if fc.mouth then local mo = M.faceOf(self, M.MOUTH_CLIP); if mo then layers[#layers + 1] = { mo, fc.mouth.f } end end
    if #layers == 0 then return oD(self, vp, view, opts) end
    local oH = sk.chanHook
    sk.chanHook = function(sk2, chan, clip, frame)
      if oH then pcall(oH, sk2, chan, clip, frame) end
      for _, L in ipairs(layers) do
        local face, fr = L[1], L[2]
        for _, j in ipairs(face.list) do
          local c, tr = chan[j], face.clip.tracks[j]
          if c and tr then
            for chn, t in pairs(tr) do
              local v = H.evaluate(t.keys, fr + (t.start or 0))
              if v and v == v then c[chn] = v end
            end
          end
        end
      end
    end
    M.stats.drawn = M.stats.drawn + 1
    local ok, r = pcall(oD, self, vp, view, opts)
    sk.chanHook = oH
    if not ok then error(r, 0) end
    return r
  end
end

-- XdCut7.blinkStep: a blink of a model with material animation (stepped in MatAnim.posed) also opens the joint blink
function M.wrapBlink(X7)
  if type(X7) ~= "table" or X7._xdnat2 or type(X7.blinkStep) ~= "function" then return end
  X7._xdnat2 = true
  local o = X7.blinkStep
  X7._xdnat2step = o -- the unwrapped step, for models stepped here
  X7.blinkStep = function(b, dt, rnd)
    local r = o(b, dt, rnd)
    if r and M.ON and type(b) == "table" and b.owner8 then pcall(M.startBlink, b.owner8) end
    return r
  end
end

function M.install(XS)
  if XS._xdnat2 then return end
  XS._xdnat2 = true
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
      if M.ON and s.vm then local ok, e = pcall(M.step, s, dt); if not ok then M.lastError = e end end
      return r
    end
  end
  pcall(function() M.wrapActor(require("src.colosseum.field.FieldActor")) end)
  pcall(function() M.wrapBlink(require("src.xd.XdCut7")) end)
end

function M.hudLine()
  local t = M.stats
  return ("xdnat2: mouth on %d off %d auto %d nomouth %d | blinks %d drawn %d | ride %d miss %d off %d | scale %d | deferred %d miss %d"):format(
    t.mouthOn, t.mouthOff, t.mouthAuto, t.noMouth, t.blinks, t.drawn, t.ride, t.rideMiss, t.off, t.scale, t.deferred, t.miss)
end

return M
