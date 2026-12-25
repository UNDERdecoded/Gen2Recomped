-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, round xdwalk1 (user: "make sure the player walks at the proper speed, as well as other NPCs"):
-- THE FIELD'S WALK / RUN SPEEDS (XD character rows only: row.xdRow; Colosseum rows are untouched).
--
-- CODE-DERIVED (start.dol USA; character objects *(r13-0x4264), 0x1B0 bytes, player id 100):
--   * 0x8029B9A8..0x8029BAA8: +0x20 walk = the row's walk stride / the walk clip's frame count (slot +0x168 = clip 5),
--     +0x24 run = the row's run stride / the run clip's frame count (+0x16C = clip 8); a missing clip -> 0.35 / 1.53.
--   * every field step is speed x 30 (r2-0x45DC) x nVI (0x8000E8CC: the VIs the last game frame took, 0x802AE808)
--     / 60 (the u8 at 0x804E6C01): the speeds are PER 30 Hz FRAME -> units a second = speed x 30.
--     (The Colosseum port's Path44 multiplies by 60 and FieldActor.clipSpeed measures the feet at 60 clip frames a
--     second while the clip plays at 0.5 a tick: both made XD's walkers twice as fast as the game, the feet sliding.)
--   * route walks (35.56 gait 2 walk / 3 run, 0x8029A0C8) use +0x20 / +0x24; wanderers (gait 4) walk at +0x20.
-- MEASURED (Dolphin, kit scratch_claude/xd/walk1, M6_out Gateon, RAM +0xA8 over 1 s / 2 s of held stick):
--   Michael full stick 46.3 u/s (code 1.529 x 30 = 45.9); a wanderer's +0x28 = 0.355 (walk).
--   Stick tilt t (raw - 128): 12 -> 0.7, 22 -> 4.6, 37 -> 10.3, 47 -> 21.8, 57 -> 34.7 u/s, 66+ -> run.
-- FITTED (not read from code): those points fit Colosseum's speed curve (0x80188214, field/Path44.velocity) with
--   s = 0.0365 x (t - 10.8), 0..2; a LOVE stick magnitude m is read as t = 127 m.
-- XDWALK1=0 (env) or M.ON = false: the old speeds.

local M = {}
M.ON = not (os.getenv and os.getenv("XDWALK1") == "0")
M.FPS = 30            -- CODE: the field's speeds are per 30 Hz frame
M.STICK_K = 0.0365    -- FITTED (Dolphin stick sweep)
M.STICK_DZ = 10.8     -- FITTED, raw stick units
M.FRAME_ADD = 1       -- MEASURED (RAM clip lengths vs the port's decoded frame counts)
M.WALK_NONE, M.RUN_NONE = 0.35, 1.53 -- CODE (r2-0x4580 / r2-0x457C): a character without that clip
M.stats = { clip = 0, path = 0, player = 0 }

local function Actor() return require("src.colosseum.field.FieldActor") end
local function P44() return require("src.colosseum.field.Path44") end

-- the XD character row of an actor / model (nil for Colosseum)
local function xdRowOf(a)
  local row = a and type(a.crow) == "table" and a.crow or nil
  if row and row.xdRow then return row end
end
M.xdRowOf = xdRowOf

-- walk / run units per 30 Hz frame of an actor, from its XD row's strides and its model's clips (nil when unknown).
-- The model is tagged (m.xdwalk1) so FieldActor.clipSpeed, which sees only the model, answers the same for it.
function M.speedsOf(a)
  local row = xdRowOf(a)
  local m = a and a.m
  local st = row and row.stride
  if not (m and st and type(st[1]) == "number" and type(st[2]) == "number" and st[1] > 0 and st[2] > 0 and m.anims) then return nil end
  local A = Actor()
  local wi, ri = A.roleClip(m, row, "walk"), A.roleClip(m, row, "run")
  local wc, rc = wi and A.clip(m, wi), ri and A.clip(m, ri)
  local wok, rok = wc and (wc.frames or 0) > 0, rc and (rc.frames or 0) > 0
  if not (wok or rok) then return nil end
  -- MEASURED: the game's clip length is the port's decoded frame count + 1 (Michael: RAM +0x34 = 31 / +0x3C = 17,
  -- the port's walk / run clips 30 / 16 frames; 11 / 31 = 0.355 and 26 / 17 = 1.529 = RAM +0x20 / +0x24)
  -- CODE: a missing clip gives the constants 0.35 / 1.53 (0x8029BA6C / 0x8029BA88; M6_out's NPCs have an empty
  -- run clip: RAM +0x24 = 1.530)
  local w = wok and st[1] / (wc.frames + M.FRAME_ADD) or M.WALK_NONE
  local r = rok and st[2] / (rc.frames + M.FRAME_ADD) or M.RUN_NONE
  m.xdwalk1 = { w = w, r = r, wi = wi, ri = ri }
  return w, r, wi, ri
end

-- the stick magnitude (0..1) -> Colosseum's script speed s (0..2), FITTED
function M.stickS(mag)
  local s = M.STICK_K * ((mag or 0) * 127 - M.STICK_DZ)
  return math.max(0, math.min(2, s))
end

-- Field speed hook (Field:update, XD player only): units a second + clip role for the move input; nil = the old way
function M.playerSpeed(f, p, mag, walk)
  if not M.ON then return nil end
  local w, r = M.speedsOf(p)
  if not w then return nil end
  local s
  local kb = love and love.keyboard and love.keyboard.isDown
  if f and f.autoMove and f.autoMove[4] then s = 1 -- a scripted walk-in (Xd13Door) / a harness walk: the walk speed
  elseif not (f and f.autoMove) and kb and kb("lshift", "rshift") then s = 1
  elseif (mag or 0) >= 0.999 then s = 2 -- the keyboard / a full tilt
  else s = M.stickS(mag) end
  local P = P44()
  local v = P.velocity(s, w, r)
  local role = P.role(P.normalised(v, w, r))
  if role == "idle" and v > 0 then role = "walk" end -- the port's walk clip under a slow stick (the game shows idle below 0.4)
  M.stats.player = M.stats.player + 1
  return v * M.FPS, role
end

-- XD'S WANDERERS / LOOKERS. CODE (start.dol): the room's character placement 0x8011FDF0 reads the movement type
-- 0x801225D0 = (the row's byte 1 >> 5) & 7 (Colosseum: byte 0 & 7, field/Idle44): type 2 -> 0x80299264 WANDER
-- (gait 4, home = the placed point, radius 15.0 r2-0x6548, wait 5.0 r2-0x4608 + 3.0 r2-0x45FC spread, walking at
-- +0x20 the walk speed), type 3 -> 0x8029918C LOOK ROUND (5.0 / 3.0). Same constants as Colosseum's, so Idle44 runs
-- them; the port read XD rows' type from Colosseum's byte, so XD's wanderers stood still (M6_out: rows 0, 1, 9 of
-- 0x..50.. flags wander in Dolphin, none moved in the port).
function M.xdKind(fl)
  if type(fl) ~= "number" then return 0 end
  return math.floor(fl / 2097152) % 8 -- bits 21-23 = byte 1 >> 5 (fl is the row's first u32, byte 0 high)
end

function M.installIdle()
  local I = require("src.colosseum.field.Idle44")
  if I._xdwalk1 then return end
  I._xdwalk1 = true
  pcall(I.install, nil, nil) -- the FieldCutscene update hook (an XD-only session never ran Round44)
  local oStep = I.step
  I.step = function(cut, a, dt)
    if M.ON and a and a.m and not a.m.xdwalk1 and xdRowOf(a) then pcall(M.speedsOf, a) end -- tag the model: FieldCutscene's clip-speed fallback (no speed44) then answers XD's speeds
    if M.ON and a and a.idle44 == nil and xdRowOf(a) then
      local k = M.xdKind(a.source and a.source.fl)
      if k ~= I.WANDER and k ~= I.LOOK then a.idle44 = false; return end
      a.idle44 = { kind = k, t = 0, hx = a.x, hz = a.z, walking = false }
      I.stats.actors = I.stats.actors + 1
      M.stats.idle = (M.stats.idle or 0) + 1
    end
    -- an XD route (35.56) takes the character out of its idle mode for good (the gait byte is replaced)
    if M.ON and a and a.idle44 and a.route13 == nil and a.path and not a.idle44.walking and xdRowOf(a) then a.idle44 = false; return end
    return oStep(cut, a, dt)
  end
end

function M.install()
  if M._installed then return end
  M._installed = true
  local A = Actor()
  local oClip = A.clipSpeed
  A.clipSpeed = function(m, ci)
    local t = M.ON and m and m.xdwalk1
    if t and ci == t.wi then M.stats.clip = M.stats.clip + 1; return t.w * M.FPS end
    if t and ci == t.ri then M.stats.clip = M.stats.clip + 1; return t.r * M.FPS end
    return oClip(m, ci)
  end
  local P = P44()
  pcall(P.install) -- FieldCutscene.speed44 (Round44 installs it on Colosseum floors; an XD-only session had none, so XD's
                   -- walkers fell back to the clips' foot speed at 60 frames a second: measured 19-21 u/s vs the game's 10.65)
  local oSpeed = P.speed
  P.speed = function(a, s)
    local res = oSpeed(a, s)
    if M.ON and (P.ENABLED ~= false) and xdRowOf(a) then
      local okS, w, r = pcall(M.speedsOf, a)
      if okS and w then -- also for a row Path44 refuses (an NPC with an empty run clip: the code's 1.53)
        local v = P.velocity(s or 1, w, r)
        res = res or {}
        res.v, res.role = v * M.FPS, P.role(P.normalised(v, w, r))
        M.stats.path = M.stats.path + 1
      elseif res then res.v = res.v * M.FPS / (P.FPS or 60); M.stats.path = M.stats.path + 1 end
    end
    return res
  end
  pcall(M.installIdle)
  local F = require("src.colosseum.field.Field")
  F.speed_xdwalk1 = function(f, p, mag, walk)
    if not xdRowOf(p) then return nil end
    return M.playerSpeed(f, p, mag, walk)
  end
end

return M
