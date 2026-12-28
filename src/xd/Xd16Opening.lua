-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE OPENING'S RIG (round 16). No game data here.
--
-- Character 133 of the opening floor is `null_set`, a meshless joint tree (Xd16Import bakes its 17 clips).
-- FROM THE SCRIPT: play_init puts eleven characters on its joints (35.51 (133, joint, 0) on each: the ship,
-- its wake, Shadow Lugia, the helicopters, the sailors), play_sceneNN plays its clip NN - 1 (35.17 (k, 0, 0)
-- on 133) and waits for it (35.19 on 133). FROM THE DISC: clip k's length equals cam_light_(k+1)'s camera
-- length on all 17 scenes (225, 110, 155, 37, 22, 46, 122, 40, 51, 61, 133, 40, 52, 105, 250, 64, 119), so
-- the rig runs at the scene camera's rate (0.5 frame a tick, 33.27 = 0x801971C8).
-- RECONSTRUCTED: a rider takes its joint's world position and yaw (pitch / roll of the joint not applied).

local M = { ON = true, RATE = 0.5, FPS = 60, PITCH = true } -- xd39o3: PITCH = riders take the joint's whole rotation (cache 29's rig)
M.stats = { riders = 0, clips = 0 }

function M.rigs(f)
  if not f then return nil end
  if f.xd16rigs == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.xd.Xd16Import").PATH)
    f.xd16rigs = ok and type(v) == "table" and v.rigs or false
  end
  return f.xd16rigs or nil
end

-- the floor's rig (the one baked rig of its archive; nil = none)
function M.rigOf(s)
  local rigs = M.rigs(s.f)
  local want = require("src.xd.Xd16Import").RIGS[s.f and s.f.rec and s.f.rec.archive or ""]
  if not (rigs and want) then return nil end
  for name in pairs(want) do if rigs[name] then return rigs[name] end end
  return nil
end

-- is the script value v the rig? (a floor row with no actor, on a floor that has a rig)
local function isRig(s, v)
  if not M.ON then return false end
  -- xd39o2: once play_init has hung a rider on it (35.51's parent), the rig is THAT value only. A hidden rider has no
  -- actor either, and its own 35.17 (LUGIA's / a helicopter's clip 1, 8, 78) was taken for the rig: the rig restarted
  -- on that clip and the scenes ran out of order (0, 1, 2, .. 5, 8, 6, 7, 1, 8, 1, 9, 1, 10, 78, ..)
  if s.xd16rigV ~= nil and not (v and v.v == s.xd16rigV) then return false end
  local a, kind = s:actorOf(v)
  return a == nil and kind == "row" and M.rigOf(s) ~= nil
end

-- per frame: the rig's clock, the riders on its joints
function M.step(s, dt)
  local st = s.xd16rig
  if not st then return end
  local rig = M.rigOf(s)
  local c = rig and rig.clips[st.clip]
  if not c then return end
  st.t = math.min(c.frames, st.t + dt * M.FPS * M.RATE)
  local X = require("src.xd.Xd16Import")
  for _, r in pairs(s.xd16ride or {}) do
    local child = s:actorOf(r.v)
    local x, y, z, yaw = X.at(rig, st.clip, r.j, st.t)
    if child and x then child.x, child.y, child.z, child.facing = x, y, z, yaw end
    if child and M.PITCH then child.rot39 = X.rotAt(rig, st.clip, r.j, st.t) end -- xd39o3: the joint's whole rotation (pitch / roll too: LUGIA over the deck)
    if child and x and M.ROOT0 then M.rootOn(child) end -- xd39o4
  end
end

-- xd39o4: a rider's ROOT joint sits on the rig joint. chopper_0100 (scene 10's pilot close-up) is modelled 4,766 units
-- out (its bind pose and its clip 2 hold joint 0 at (0, -72, -4766)), so drawn at the joint's place it stood far
-- behind the scene's camera (only sky). Every other rider's joint 0 is at its origin (no change for them).
-- RECONSTRUCTED: the game's attach code (35.51) is not read; the rule is the one that puts the pilot where the
-- scene's camera looks (cam_light_10, 5 units off the joint).
M.ROOT0 = true
-- xdopen26: ROOT0 took joint 0's ANIMATED world place, so it also cancelled every rider clip's own root motion: the sailors'
-- scene-13 clip 78 (52 frames = the scene; the two thrown over the rail into the beam, Dolphin frames/o2 N1300-1320) and
-- scene-16 clip 80 (64 frames, the swim) were pinned to their rig joints standing on the deck / at the joint's height.
-- FROM THE DATA: chopper_0100's 4,766-unit offset is in its REST pose (the pose it was modelled in); the sailors' rest root is
-- at the origin. ROOT26 = subtract only the rest root offset (Skeleton.restWorld[1]); the clip's root motion stays.
-- RECONSTRUCTED (35.51's attach code still not read). XD26ROOT=0 = before.
M.ROOT26 = not (os.getenv and os.getenv("XD26ROOT") == "0")
function M.rootOn(child)
  local sk = child.m and child.m.mesh and child.m.mesh.skin and child.m.mesh.skin.skeleton
  local w = sk and sk.world and sk.world[1]
  if M.ROOT26 and sk and sk.restWorld and sk.restWorld[1] then w = sk.restWorld[1]; M.stats.root26 = (M.stats.root26 or 0) + 1 end -- xdopen26: the model's REST root offset only (M.ROOT26)
  if not w then return end
  local tx, ty, tz = w[4] or 0, w[8] or 0, w[12] or 0
  if tx * tx + ty * ty + tz * tz < 1 then child.lit39 = nil; return end
  child.lit39 = { child.x, child.y, child.z } -- xd39o5: the body stands at the rig joint: lit from there (Xd39Lights via FieldActor), not from the moved origin 4,766 units off (scene 10's pilot was lit by nothing but the blue fill)
  local m = child.rot39
  if m then
    child.x = child.x - (m[1] * tx + m[2] * ty + m[3] * tz)
    child.y = child.y - (m[4] * tx + m[5] * ty + m[6] * tz)
    child.z = child.z - (m[7] * tx + m[8] * ty + m[9] * tz)
  else
    local r = math.rad(child.facing or 0)
    local c, s = math.cos(r), math.sin(r)
    child.x, child.y, child.z = child.x - (c * tx + s * tz), child.y - ty, child.z - (-s * tx + c * tz)
  end
  M.stats.root0 = (M.stats.root0 or 0) + 1
end

function M.done(s)
  local st = s.xd16rig
  local rig = M.rigOf(s)
  local c = st and rig and rig.clips[st.clip]
  return not c or st.t >= c.frames
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local function A(n, k) return VM.num(n.top(k)) end
  local c35 = nat[35] or {}
  nat[35] = c35
  local o17, o19, o51 = c35[17], c35[19], c35[51]
  c35[17] = function(vm, th, n)
    if isRig(s, n.recv) then
      s.xd16rig = { clip = math.floor(A(n, 1) or 0), t = 0 }
      M.stats.clips = M.stats.clips + 1
      M.step(s, 0)
      return 0
    end
    return o17 and o17(vm, th, n) or 0
  end
  c35[19] = function(vm, th, n)
    if isRig(s, n.recv) then
      return s:wait(th, "clip", nil, function() return M.done(s) and s.cut.evcam == nil end)
    end
    return o19 and o19(vm, th, n) or 0
  end
  c35[51] = function(vm, th, n)
    local parent = n.top(1)
    local child = s:actorOf(n.recv)
    if not s.xd16said then -- logged once a floor: what the first 35.51 met
      s.xd16said = true
      local pa, pk = s:actorOf(parent)
      s:log(("35.51 (xd16): child %s parent %s/%s rig %s"):format(tostring(child ~= nil), tostring(pa ~= nil), tostring(pk), tostring(M.rigOf(s) ~= nil)))
    end
    if n.recv and parent and isRig(s, parent) then
      if s.xd16rigV == nil then s.xd16rigV = parent.v end -- xd39o2: the rig's own script value (see isRig)
      -- kept by the script value: a rider hidden now (35.16 (0)) has no actor until it is shown
      s.xd16ride = s.xd16ride or {}
      s.xd16ride[n.recv.v] = { v = { t = n.recv.t, v = n.recv.v }, j = math.floor(A(n, 2) or 0) }
      -- xd39o3: a rider whose REL row stands at the origin got no actor when shown (Field.placeNpcs skips unplaced
      -- origin rows): its joint's place now counts as its placement (scene 10's pilot, scene 11's LUGIA)
      local _, kind, row = s:actorOf(n.recv)
      local rg = M.rigOf(s)
      if kind == "row" and row and rg and s.cut and s.cut.placeRow then
        local x, y, z = require("src.xd.Xd16Import").at(rg, 0, math.floor(A(n, 2) or 0), 0)
        if x then pcall(s.cut.placeRow, s.cut, row, x, y, z) end
      end
      M.stats.riders = M.stats.riders + 1
      return 0
    end
    return o51 and o51(vm, th, n) or 0
  end
end

function M.install(XS)
  if XS._xd16op then return end
  XS._xd16op = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    local r = oUpd(s, dt, ...)
    pcall(M.step, s, math.min(dt or 0, 0.1))
    return r
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    s.xd16rig, s.xd16ride, s.xd16said, s.xd16rigV = nil, nil, nil, nil
    return oLoad(s, rec, ...)
  end
end

return M
