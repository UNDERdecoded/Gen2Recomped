-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE OPENING CINEMATIC (round 15) and the scene natives it needs. No game data here.
--
-- NEW GAME enters floor 0xB6 (start.dol 0x8002FA6C), the archive opening_event: Shadow Lugia and the
-- S.S. Libra at sea. Its script (read in the kit, xd15 tools/nat.sh): hero_main hides the player, plays
-- sound 1419, calls opening_demo_movie (play_init, then play_scene01 .. 17, with 0.155 / 0.156 round
-- scenes 11 .. 15) and changes the floor to room 141 (the HQ lab 2F). Each play_sceneNN: shows / hides
-- the floor's characters (35.16), starts their clips (35.17), loads the scene's camera with 38.17 (the
-- cam_light_NN's ref, ?, 0) -> 33.27 (handle, ?, frame, ?) -> 33.31 (1), starts the scene rig's clip
-- (character 133, 35.17) and waits for it (35.19), fades (41.16 / 41.17), releases its files (0.154).
--
-- FROM CODE: the camera animation and its rate (33.27 = 0x801971C8: 0x800EBE28(cam, 0.5) - field/
-- FieldEventCam's rate), the files it plays (the cam_light DATs: Xd15Import), the floor change, the
-- order of everything (the script runs as is).
-- RECONSTRUCTED: 35.19 = wait for the character's clip (and the scene camera) to end; 35.51 (parent,
-- joint, 0) on the child = the child rides the parent's joint (position only; the joint's rotation is not
-- applied); 48.20 (mask) = the pad buttons held (0x100 A, 0x1000 START: button_check's skip), a button
-- counting once it was seen up on the floor.
-- STUBS (logged once per floor, return 0): 35.58, 35.88, 35.105, 35.111, 38.58, 38.59, 44.16 / 44.17
-- (the cam_light DATs' four lights), 45.16 / 45.18 / 45.19, 0.154 .. 0.157 (0.157 the lens flare,
-- op_lensflare), 33.17 / 33.28 / 33.48, 38.30.

local M = { ON = true }
M.STUBS = { [0] = { 154, 155, 156, 157 }, [33] = { 17, 28, 48 }, [35] = { 58, 88, 105, 111 }, [38] = { 30, 58, 59 },
  [44] = { 16, 17 }, [45] = { 16, 17, 18, 19 } }
M.stats = { cams = 0, attached = 0, waits = 0, skipped = 0 }

-- (pure) the start floor for a NEW GAME: the opening's room record when the cache has one with a field
function M.startRoom(index)
  if not M.ON then return nil end
  for _, rec in ipairs(index and index.rooms or {}) do
    if rec.archive == "opening_event" and rec.name == "opening_event" and rec.ccd and rec.field then return rec.archive, 1 end
  end
  return nil
end

-- (pure) the buttons of 48.20's mask that are held: held = { a = bool, start = bool }
function M.buttons(mask, held)
  local bit = require("bit")
  local v = 0
  if held and held.a then v = v + 0x100 end
  if held and held.start then v = v + 0x1000 end
  return bit.band(mask or 0, v)
end

local function held()
  local k = love and love.keyboard and love.keyboard.isDown
  local h = { a = false, start = false }
  if k then h.a = k("return") or k("space") or k("z"); h.start = k("tab") end
  for _, js in ipairs(love and love.joystick and love.joystick.getJoysticks() or {}) do
    if js:isGamepad() then h.a = h.a or js:isGamepadDown("a"); h.start = h.start or js:isGamepadDown("start") end
  end
  return h
end

-- the riders of 35.51 follow their parent's joint (once per frame)
function M.ride(s)
  local list = s.xd15ride
  if not list then return end
  local Cam = require("src.colosseum.battle.Cam36Battle")
  for child, r in pairs(list) do
    local p = r.parent
    local w = p and Cam.jointWorld(p, r.joint)
    if w then child.x, child.y, child.z = w[1], w[2], w[3] end
  end
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  local function A(n, k) return VM.num(n.top(k)) end
  local function who(n) return s:actorOf(n.recv) end
  s.xd15logged = s.xd15logged or {}
  for c, fns in pairs(M.STUBS) do
    for _, fn in ipairs(fns) do
      if not cls(c)[fn] then
        cls(c)[fn] = function()
          local key = c * 1000 + fn
          if not s.xd15logged[key] then s.xd15logged[key] = true; s:log(("%d.%d stub (xd15: logged once)"):format(c, fn)) end
          return 0
        end
      end
    end
  end
  -- 38.17 (file ref, ?, 0): the file's handle = the ref itself (the ref is the first argument: pushed last)
  cls(38)[17] = function(_, _, n) return A(n, 1) or 0 end
  -- 33.27 (handle, ?, start frame, ?): the scene camera set up; 33.31 (1) plays it
  -- xd39o4: FROM CODE, 33.27 (0x801971C8) itself puts the field camera in mode 4 (byte +0 of [r13 - 0x7970]) with
  -- the animation (+0x18C / +0x190): the scene camera RUNS from 33.27. The port started it at 33.31 - in scenes 11 and
  -- 15 the script waits on LUGIA's clip (35.20) between the two, so their close-ups played under no camera (sky only).
  M.START_AT_27 = true
  cls(33)[27] = function(_, _, n)
    s.xd15cam = { ref = A(n, 1), frame = A(n, 3) or 0 }
    if M.START_AT_27 then
      local EvCam = require("src.colosseum.field.FieldEventCam")
      local c = s.xd15cam
      if s.cut and EvCam.start(s.cut, c.ref) then
        if c.frame and c.frame > 0 and s.cut.evcam then s.cut.evcam.t = c.frame end
        c.started = s.cut.evcam
        s.cut.xd39o5hold = true -- xd39o5: mode 4 holds the camera's last frame until the next scene: what it framed stays drawn (Gfx.lodSkip)
        M.stats.cams = M.stats.cams + 1
      end
    end
    return 0
  end
  -- xdopen26, FROM CODE: 33.31 = 0x801BEC7C -> 0x80196F54 (arg != 0): it LOOPS until the scene camera's animation has ended
  -- (0x800EBC18 on the mode-4 camera +0x18C / +0x190), yielding each frame (0x801034E8, the yield of 35.20's wait) - a BLOCK.
  -- The port returned at once, so play_sceneNN+1's preamble ran at the START of scene NN: e.g. the sailors' clip 78 (35.17 in
  -- play_scene13, 52 frames = scene 13) ran during scene 12 and was over before their scene (Dolphin frames/o2 N1280-1320:
  -- grabbed, then thrown over the rail). WAIT26: 33.31 (1) waits while the camera 33.27 started is still running. XD26WAIT=0 = before.
  M.WAIT26 = not (os.getenv and os.getenv("XD26WAIT") == "0")
  cls(33)[31] = function(_, th, n)
    local on = A(n, 1) ~= 0
    local EvCam = require("src.colosseum.field.FieldEventCam")
    if not on then s.cut.evcam = nil; s.cut.xd39o5hold = nil; return 0 end -- xd39o5: the hold ends with the scene camera
    local c = s.xd15cam
    if c and c.started and M.WAIT26 and th and s.cut.evcam == c.started then -- xdopen26: block until the scene camera ends
      M.stats.wait26 = (M.stats.wait26 or 0) + 1
      return s:wait(th, "cam31", nil, function(w) w.result = 1; return s.cut.evcam ~= c.started end)
    end
    if c and c.started then return 1 end -- xd39o4: started by 33.27 (running, or played out: not again)
    if c and EvCam.start(s.cut, c.ref) then
      if c.frame and c.frame > 0 and s.cut.evcam then s.cut.evcam.t = c.frame end
      M.stats.cams = M.stats.cams + 1
      return 1
    end
    s:log(("33.31: camera %s not in the cache"):format(c and ("0x%08X"):format(c.ref) or "-"))
    return 0
  end
  -- 35.19: wait for the character's clip and the scene camera
  cls(35)[19] = function(_, th, n)
    local a = who(n)
    M.stats.waits = M.stats.waits + 1
    return s:wait(th, "clip", nil, function()
      local clipDone = not (a and a.oneShot) or a.oneShotDone
      return clipDone and s.cut.evcam == nil
    end)
  end
  -- 35.51 (parent, joint, 0) on the child (the receiver): the child rides the parent's joint
  cls(35)[51] = function(_, _, n)
    local child = who(n) -- the receiver (pushed last) rides
    local p = s:actorOf(n.top(1)) -- the first argument: the parent
    local joint = A(n, 2)
    if p and child and child ~= p then
      s.xd15ride = s.xd15ride or {}
      s.xd15ride[child] = { parent = p, joint = joint }
      M.stats.attached = M.stats.attached + 1
    end
    return 0
  end
  -- 48.20 (mask): the buttons held (button_check: A / START skip the opening)
  cls(48)[20] = function(_, _, n)
    -- a button counts once it was seen UP on this floor (the A / Enter that confirmed the name entry,
    -- still held when the opening starts, does not skip it)
    local h = held()
    s.xd15up = s.xd15up or {}
    for k, down in pairs(h) do if not down then s.xd15up[k] = true elseif not s.xd15up[k] then h[k] = false end end
    local v = M.buttons(A(n, 1), h)
    if v ~= 0 then M.stats.skipped = M.stats.skipped + 1 end
    return v
  end
end

function M.install(XS)
  if XS._xd15op then return end
  XS._xd15op = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    local r = oUpd(s, dt, ...)
    pcall(M.ride, s)
    return r
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    s.xd15ride, s.xd15cam, s.xd15up = nil, nil, nil
    return oLoad(s, rec, ...)
  end
end

return M
