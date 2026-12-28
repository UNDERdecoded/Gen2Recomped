-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-7 (-- xdcut7): THE FOLLOW CAMERA - 33.17 / 33.18 / 33.21 / 33.33 / 33.62 / 33.63 - and the
-- last two camera natives 33.26 / 33.39. Installed from XdCut1.install (after XdNat16). Env XDCUT7CAM=0 = before
-- (33.18 = XdCut6's record, which also made a script camera; 33.17 the opening's stub; the rest missing -> the VM's 0).
-- FROM CODE (start.dol USA; the camera record C = [r13 - 0x7970], updated by 0x80198100 once a frame):
--   * C +0 = the camera MODE. 0x801985CC (table 0x8040B2CC): modes 0 / 1 / 5 / 7 FOLLOW an object: +0x1C = the object's
--     place (handle pair C +0x34 / +0x38 -> 0x80105AEC -> 0x800F7BD4); if its joint C +0x3C >= 0: +0x28 = the joint's
--     world place (0x800FC918 / 0x801002C8) - +0x1C + C +0x1B8. Mode 0's view (0x80198754, table 0x8040B2A8): the FOCUS
--     = +0x1C + +0x28, the eye = the focus + yaw(+0x14) x (0, +0x40, +0x44) - the port's field camera around f.camTarget.
--     Modes 2 / 3 / 6 / 8 skip the follow (a placed camera = the port's script camera); 4 = an animation (33.27).
--   * 33.17 (mode) = case 0x801BE520: mode 3 also 0x80123E50 (33.48's), then 0x801980C4 = C +0 = mode (dirty bit cleared).
--     33.47 = mode 0 + the field camera on; 33.48 = mode 3. Scenes end "33.18 (player), 33.46, 33.17 (0), 33.44, 33.47";
--     common24 elevator_out "33.17 (CAMERA_TYPE_FOLLOW), 33.18 (player)" with NO 33.46 after.
--   * 33.18 (char) = 0x8019804C: C +0x34 / +0x38 = the character, +0x3C = -1 (no joint). Nothing else.
--   * 33.21 (x, y, z) = 0x80196DDC: C +0x28 / +0x2C / +0x30 = the focus offset over the followed place.
--   * 33.26 (vec rot) = case 0x801BEAD4 -> 0x80196D70: the ROTATION now (C +0x10, 0x800EC76C turns the CObj) - 33.25's
--     vector form. D5_factory_top ev_factory_stop_2: 33.52's rotation +- 0.007 every 0.06 s x 12 (the factory shake).
--   * 33.33 (mode, char, t) = case 0x801BECE4: 0x801980C4 (mode), then 0x80197DF0 (char, t): the pair = the character,
--     +0x3C = -1; t ~ 0 (|t| < 1e-7) -> +0x1C = its place now, else the plain (linear) vector tween +0x7C (0x8019A7AC)
--     from +0x1C to its place over t (C +1 = 1). M3_houseB_1F talk_118_pokemon: (0, char 134, 1) then (0, player, 1),
--     each followed by 33.40.
--   * 33.39 (mode, vec rot, t) = case 0x801BF54C: 0x801980C4 (mode) then the rotation tween 0x80197A54 (mode, x, y, z,
--     t) - 33.38's vector form (as 33.37 is 33.36's). M2_building_4F event_006 (3, 33.52's rotation, 1.2).
--   * 33.62 (id, joint) = case 0x801C0498: 0x8019801C (0x80120BD0() = the room handle, id, joint): the pair = the room
--     object id (file << 16 | 0x1000 | k = room set k + 1), +0x3C = joint, +0x1B8 = 0. 33.63 (vec) = 0x80197FFC: +0x1B8 =
--     vec. S3_labo_B1up / D6_fort_5F crane_move: 35.74 rides the crane's joint, 33.62 (crane, joint), 33.63 (offset),
--     ... then 33.21 (0, 14, 0) + 33.18 (player).
-- PORT: f.camFollow7 = { a = actor | act + joint, off = 33.21's offset, off2 = 33.63's, gl = 33.33's glide }; Field's
--   camera-follow line asks M.target (nil-safe: Colosseum never sets it). The followed focus replaces the player's;
--   33.18 / 33.33 on the player with no 33.21 offset = the port's own field camera again. Cleared on every room load.
--   33.18 replaces XdCut6's (which handed XS:actorOf the bare number - it raised on every call - and would have made a
--   script camera, freezing the view after the elevator / crane scenes that end with no 33.46); a script camera that
--   exists still records follow18.
-- RECONSTRUCTED: the glide runs from the field camera's current target to the LIVE focus (the game's tween end is the
--   place at the start; the follow then takes over); the mode byte is recorded (s.camMode7), not used to switch cameras
--   (the port's 33.46 / 33.47 / 33.48 / unlock do that).
-- xdcut9: FROM CODE now - the glide ends at the focus taken at its start (M.END9), and the mode byte switches cameras
--   in XdCut11 (0x80198270: the view is computed only for modes 0 / 1 / 5 with the field-camera byte r13 - 0x4D14 on,
--   and mode 7; 33.17 (3) / 33.48 clear the byte, 33.47 sets it).

local M = { ON = os.getenv("XDCUT7CAM") ~= "0" }
M.EPS = 1e-7
M.END9 = os.getenv("XDCUT9") ~= "0" -- xdcut9: the glide ends at the focus taken when it starts (XDCUT9=0 = the live focus, before)
M.FOLLOW_MODES = { [0] = true, [1] = true, [5] = true, [7] = true }
M.stats = { m17 = 0, f18 = 0, o21 = 0, r26 = 0, g33 = 0, r39 = 0, j62 = 0, o63 = 0, jmiss = 0, glided = 0 }

local function V() return require("src.xd.XdScriptVM") end
local function T() return require("src.xd.XdScriptCode").T end
local function top(n, k) return n and n.top and n.top(k) or nil end
local function num(n, k)
  local v = top(n, k)
  return v and type(v.v) == "number" and v.v or 0
end
local function vec(n, k)
  local v = top(n, k)
  if v and type(v.v) == "table" then return { v.v[1] or 0, v.v[2] or 0, v.v[3] or 0 } end
  return nil
end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut7: " .. line) end end

-- ---- pure -------------------------------------------------------------------------------------------------
-- the focus of a follow record, given the followed place (ax, ay, az), the joint's world place (or nil) and the
-- port's default look height h: joint -> joint + off2; else place + (off or (0, h, 0))
function M.focus(F, ax, ay, az, jx, jy, jz, h)
  if jx then
    local o = F.off2 or { 0, 0, 0 }
    return jx + o[1], jy + o[2], jz + o[3]
  end
  local o = F.off or { 0, h or 0, 0 }
  return ax + o[1], ay + o[2], az + o[3]
end

-- a glide { from, e, d } at the live focus: linear (0x8019A7AC's tween has no ease); done once e >= d
function M.glide(gl, x, y, z)
  if not gl or gl.d <= 0 or gl.e >= gl.d then return x, y, z, true end
  local u = gl.e / gl.d
  local f = gl.from
  return f[1] + (x - f[1]) * u, f[2] + (y - f[2]) * u, f[3] + (z - f[3]) * u, false
end

-- the follow record after 33.18 / 33.33 on actor a (isPlayer: the port's own camera when no offset is set)
function M.followActor(F, a, isPlayer)
  F = F or {}
  F.act, F.joint, F.off2 = nil, nil, nil
  if isPlayer then F.a = nil else F.a = a end
  if isPlayer and not F.off and not F.gl then return nil end
  return F
end

-- ---- runtime ----------------------------------------------------------------------------------------------
-- Field's camera-follow line: (tx, ty, tz) = the player's look point; returns the followed focus instead
function M.target(f, tx, ty, tz)
  local F = f and f.camFollow7
  if not F then return tx, ty, tz end
  local p = f.player or { x = tx, y = ty, z = tz }
  local h = ty - (p.y or 0)
  local x, y, z
  if F.act and F.joint then
    local LD = require("src.colosseum.models.LiftDoors")
    local ok, jx, jy, jz = pcall(LD.jointPos, F.act, require("src.xd.XdCnst8").target(F.act, F.joint)) -- xdcut8: RObj target
    if ok and jx then x, y, z = M.focus(F, 0, 0, 0, jx, jy, jz, h) end
  end
  if not x then
    local a = F.a or p
    x, y, z = M.focus(F, a.x or tx, a.y or ty, a.z or tz, nil, nil, nil, h)
  end
  if F.gl then
    local done
    if M.END9 then -- xdcut9: CODE 0x80197DF0 / 0x80198130: the tween's end is the place at the start, and 0x801985CC's follow is skipped while it runs (C +1 = 1)
      F.gl.to = F.gl.to or { x, y, z }
      x, y, z = F.gl.to[1], F.gl.to[2], F.gl.to[3]
    end
    x, y, z, done = M.glide(F.gl, x, y, z)
    if done then F.gl = nil end
  end
  return x, y, z
end

function M.step(s, dt)
  local F = s and s.f and s.f.camFollow7
  if F and F.gl then F.gl.e = F.gl.e + (dt or 0) end
end

local function startGlide(f, t)
  local F = f.camFollow7 or {}
  if math.abs(t) < M.EPS then F.gl = nil; return F end
  local c = f.camTarget or { 0, 0, 0 }
  F.gl = { from = { c[1], c[2], c[3] }, e = 0, d = t }
  M.stats.glided = M.stats.glided + 1
  return F
end

-- ---- natives ----------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  nat[33] = nat[33] or {}
  local cam = nat[33]
  local function isPlayer(a) return a ~= nil and s.f and a == s.f.player end
  local function actor(n, k)
    local v = top(n, k)
    if not (v and s.actorOf) then return nil end
    return (s:actorOf(v)) -- XS:actorOf takes the VM value (type 0x23), not its number
  end

  cam[17] = function(_, _, n)
    M.stats.m17 = M.stats.m17 + 1
    s.camMode7 = math.floor(num(n, 1))
    return 0
  end
  cam[18] = function(_, _, n)
    M.stats.f18 = M.stats.f18 + 1
    local a = actor(n, 1)
    local X6 = package.loaded["src.xd.XdCut6"]
    if X6 and X6.stats then X6.stats.follow = (X6.stats.follow or 0) + 1 end
    local c = s.cut and s.cut.cam
    if c then c.follow18 = a or (top(n, 1) and top(n, 1).v) or nil end -- XdCut6's record (no new script camera)
    if a and s.f then
      local F = s.f.camFollow7
      if F then F.gl = nil end
      s.f.camFollow7 = M.followActor(F, a, isPlayer(a))
    end
    return 0
  end
  cam[21] = function(_, _, n)
    M.stats.o21 = M.stats.o21 + 1
    if s.f then
      s.f.camFollow7 = s.f.camFollow7 or {}
      s.f.camFollow7.off = { num(n, 1), num(n, 2), num(n, 3) }
    end
    return 0
  end
  cam[26] = function(a1, b1, n)
    M.stats.r26 = M.stats.r26 + 1
    local v, o25 = vec(n, 1), cam[25]
    if not (v and o25) then return 0 end
    local F = T().FLOAT
    local slots = { V().V(F, v[1]), V().V(F, v[2]), V().V(F, v[3]) }
    return o25(a1, b1, { top = function(k) return slots[k] end, recv = n.recv })
  end
  cam[33] = function(_, _, n)
    M.stats.g33 = M.stats.g33 + 1
    s.camMode7 = math.floor(num(n, 1))
    local a = actor(n, 2)
    if a and s.f then
      local F = startGlide(s.f, num(n, 3))
      F.act, F.joint, F.off2 = nil, nil, nil
      F.a = (not isPlayer(a)) and a or nil
      if not F.a and not F.off and not F.gl then F = nil end
      s.f.camFollow7 = F
    end
    return 0
  end
  cam[39] = function(a1, b1, n)
    M.stats.r39 = M.stats.r39 + 1
    s.camMode7 = math.floor(num(n, 1))
    local v, o38 = vec(n, 2), cam[38]
    if not (v and o38) then return 0 end
    local F = T().FLOAT
    local slots = { top(n, 1), V().V(F, v[1]), V().V(F, v[2]), V().V(F, v[3]), top(n, 3) }
    return o38(a1, b1, { top = function(k) return slots[k] end, recv = n.recv })
  end
  cam[62] = function(_, _, n)
    M.stats.j62 = M.stats.j62 + 1
    local X8 = require("src.xd.XdCut8")
    local act = s.f and X8.setActor(s.f, num(n, 1))
    if not act then
      M.stats.jmiss = M.stats.jmiss + 1
      log(s, ("33.62 object %s is not a room actor: the camera keeps its follow"):format(tostring(X8.setOf(num(n, 1)))))
      return 0
    end
    local F = s.f.camFollow7 or {}
    F.a, F.gl = nil, nil
    F.act, F.joint, F.off2 = act, math.max(0, math.floor(num(n, 2))), { 0, 0, 0 }
    s.f.camFollow7 = F
    return 0
  end
  cam[63] = function(_, _, n)
    M.stats.o63 = M.stats.o63 + 1
    local v = vec(n, 1)
    if v and s.f then
      s.f.camFollow7 = s.f.camFollow7 or {}
      s.f.camFollow7.off2 = v
    end
    return 0
  end
  -- 33.40 waits for the camera: the glide too
  local o40 = cam[40]
  if o40 then
    cam[40] = function(vm, th, n)
      local F = s.f and s.f.camFollow7
      if F and F.gl then
        return s:wait(th, "camera", nil, function() local G = s.f and s.f.camFollow7; return not (G and G.gl) end)
      end
      return o40(vm, th, n)
    end
  end
end

function M.install(XS)
  if XS._xdcut7cam then return end
  XS._xdcut7cam = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oC = XS.cameraStep
  XS.cameraStep = function(s, dt)
    if M.ON then pcall(M.step, s, dt) end
    if oC then return oC(s, dt) end
  end
  local oL = XS.loadRoom
  if oL then
    XS.loadRoom = function(s, rec)
      if s.f then s.f.camFollow7 = nil end
      s.camMode7 = nil
      return oL(s, rec)
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut7 cam: 33.17 %d 33.18 %d 33.21 %d 33.26 %d 33.33 %d (glides %d) 33.39 %d 33.62 %d (miss %d) 33.63 %d"):format(
    t.m17, t.f18, t.o21, t.r26, t.g33, t.glided, t.r39, t.j62, t.jmiss, t.o63)
end

return M
