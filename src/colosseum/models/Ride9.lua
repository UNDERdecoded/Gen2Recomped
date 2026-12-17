-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A CHARACTER RIDES ANOTHER MODEL'S JOINT (models round 9, user bug "the Outskirt Stand thugs are left standing
-- when their truck drives off"). No disc data here.
--
-- FROM CODE (start.dol; script native table 0x802E1D00, native n at entry n - 2; FORMATS "Native 70 / 168"):
--   * native 70 (0x801845E4) (scopeA, idA, scopeB, idB, joint): finds character A's record (its +0xC8/+0xCC/+0xD0 =
--     the scope / id / joint it rides; a previous ride is dropped first with 0x800E465C), replays A's clip, takes
--     B's model joint `joint` (0x800EE150: the joint tree walked depth-first from the root = 0; +1 when the
--     model's flag 0x20000 is set) and attaches A's model to it (0x800E4AC0 with mode 7 = position, rotation and
--     scale follow; the last argument 1 resets A's own position / rotation to 0 and scale to 1). From then on A's
--     place (native 59) and facing (native 60) are LOCAL to that joint.
--   * native 168 (0x80184470) (scope, id): the ride ends (+0xC8..+0xD0 = -1, 0x800E465C).
--   * S1_out function 8 (the Stand scene): functions 6 / 7 walk the two thugs (rows 0 / 1) to the truck (row 2),
--     play their climb clips, native 70 (row, row 2, joint 1), place them at (-12, 0, 16) / (15, 0, 14) facing
--     90 / 270 on the truck and loop their seated clips; the truck's clip 2 then drives it off WITH them.
--   Other users: M2_out fn 32, M4_out fns 26 / 30 / 38, M4_bottom_1F fns 7 / 8 (Wes / Rui on a row's joint),
--   S1_out fn 16, and Wes on a set object's joint 12 in the garage / subway lifts (set ids: not a character row ->
--   logged, left to the lift code).
-- The PORT: native 70 / 168 handled here (FieldCutscene's table, wrapped like models/LockIdle8); while riding, a
-- character's world matrix = the carrier's world x the carrier joint's posed world x T(local) x Ry(local facing),
-- and its x / y / z follow (shadows, culling). Natives 59 / 60 on a rider set the local place / facing.

local M = {}
M.OFF = false
M.stats = { attach = 0, detach = 0, missed = 0, place = 0 }
M.log = {}

local function num(v) return type(v) == "number" and v or 0 end
local function note(s) if #M.log < 40 then M.log[#M.log + 1] = s end end

-- 4x4 row-major (16) x 3x4 (12, implicit last row 0 0 0 1) -> 4x4
local function mul4_34(a, b)
  local o = {}
  for r = 0, 3 do
    local a1, a2, a3, a4 = a[r * 4 + 1], a[r * 4 + 2], a[r * 4 + 3], a[r * 4 + 4]
    o[r * 4 + 1] = a1 * b[1] + a2 * b[5] + a3 * b[9]
    o[r * 4 + 2] = a1 * b[2] + a2 * b[6] + a3 * b[10]
    o[r * 4 + 3] = a1 * b[3] + a2 * b[7] + a3 * b[11]
    o[r * 4 + 4] = a1 * b[4] + a2 * b[8] + a3 * b[12] + a4
  end
  return o
end

-- the carrier's joint k (0-based, depth-first = the skeleton's order) posed now, 3x4; nil = the carrier's root
function M.jointWorld(B, k)
  local skin = B and B.m and B.m.mesh and B.m.mesh.skin
  local sk = skin and skin.skeleton
  if not sk then return nil end
  local j = math.floor(k or 0) + 1
  if j < 1 or j > sk.n then j = 1 end
  sk:pose(B.clip or nil, B.frame or 0)
  local w = sk.world[j]
  return { w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[9], w[10], w[11], w[12] }
end

-- the rider's world matrix (row-major 4x4)
function M.world(a)
  local r = a.ride9
  local B = r.B
  local base = B.ride9 and M.world(B) or M.origWorld(B)
  local J = M.jointWorld(B, r.joint)
  local w = J and mul4_34(base, J) or base
  local f = math.rad(r.f or 0)
  local c, s = math.cos(f), math.sin(f)
  local L = { c, 0, s, r.x or 0, 0, 1, 0, r.y or 0, -s, 0, c, r.z or 0 }
  local o = mul4_34(w, L)
  a.x, a.y, a.z = o[4], o[8], o[12]
  return o
end

function M.attach(cut, a, B, joint)
  if not (a and B) or a == B then return false end
  a.ride9 = { B = B, joint = joint, x = 0, y = 0, z = 0, f = 0 }
  a.move, a.path, a.turnTo = nil, nil, nil
  M.stats.attach = M.stats.attach + 1
  return true
end

function M.detach(a)
  if not (a and a.ride9) then return end
  -- the world place it had stays (the game's 0x800E465C keeps the model where it was)
  pcall(M.world, a)
  a.ride9 = nil
  M.stats.detach = M.stats.detach + 1
end

function M.install()
  if M._installed then return end
  local okA, Actor = pcall(require, "src.colosseum.field.FieldActor")
  local okC, C = pcall(require, "src.colosseum.field.FieldCutscene")
  if not (okA and okC and type(Actor) == "table" and type(C) == "table") then return end
  M._installed = true
  M.origWorld = Actor.world
  Actor.world = function(self)
    if self.ride9 and not M.OFF then
      local ok, w = pcall(M.world, self)
      if ok then return w end
      M.stats.lastError = w
    end
    return M.origWorld(self)
  end
  local oNat = C.natives
  C.natives = function(self, t, ...)
    local r = oNat(self, t, ...)
    local cut = self
    t[70] = function(_, _, a)
      if M.OFF then return 0 end
      local A, kindA, rowA = cut:who(a[2], a[3])
      local B, kindB, rowB = cut:who(a[4], a[5])
      local okd = A and B and M.attach(cut, A, B, num(a[6]))
      if not okd then M.stats.missed = M.stats.missed + 1 end
      note(("70 %s %s on %s %s joint %d -> %s"):format(tostring(kindA), tostring(rowA or a[3]), tostring(kindB), tostring(rowB or a[5]), num(a[6]), okd and "ride" or "no carrier"))
      return okd and 1 or 0
    end
    t[168] = function(_, _, a)
      local A = cut:who(a[2], a[3])
      M.detach(A)
      return 0
    end
    pcall(function() require("src.colosseum.ScriptNatives").HANDLED[70] = true; require("src.colosseum.ScriptNatives").HANDLED[168] = true end)
    local n59, n60 = C.N and C.N.PLACE or 59, C.N and C.N.ROTATE or 60
    local oPlace, oRot = t[n59], t[n60]
    if type(oPlace) == "function" then
      t[n59] = function(vm, th, a, recv)
        local who = cut:who(a[2], a[3])
        if who and who.ride9 and not M.OFF then
          who.ride9.x, who.ride9.y, who.ride9.z = num(a[4]), num(a[5]), num(a[6])
          M.stats.place = M.stats.place + 1
          return 0
        end
        return oPlace(vm, th, a, recv)
      end
    end
    if type(oRot) == "function" then
      t[n60] = function(vm, th, a, recv)
        local who = cut:who(a[2], a[3])
        if who and who.ride9 and not M.OFF then who.ride9.f = num(a[5]); return 0 end
        return oRot(vm, th, a, recv)
      end
    end
    return r
  end
end

function M.hudLine()
  local s = M.stats
  return ("ride9 attach %d detach %d missed %d place %d%s"):format(s.attach, s.detach, s.missed, s.place, M.OFF and " OFF" or "")
end

return M
