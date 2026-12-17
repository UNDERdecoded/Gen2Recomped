-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- HEAD TURNS (round 51): the field characters' LOOK-AT, from start.dol (USA).
--   * The look natives aim the character's HEAD joint (the character table's +0x09, Round51Import) - the body
--     does not turn: 65 = 0x80188F78 (s, id): look at the player (0x80188FA0 (s, id, 0, 100): +0x96 = 1, target
--     +0xC0 / +0xC4); 181 = 0x80188FA0 (s, id, s2, id2): look at another character; 66 = 0x80188CA0 (s, id, x,
--     y, z): look at a point (+0xA8, +0x96 = 2); 67 = 0x80188AF4 (s, id): look off (the joint's aim cleared
--     0x800EE288, +0x96 = 0). The port had read 65 / 67 as "stand" and 66 / 181 as body turns (round 8) - a seated
--     customer stood up when a talk ended its look (user bug, the Outskirt Stand diner, S1_shop_1F fn 6).
--   * A REL row whose flag byte 0 has bit 5 looks at the player from its placement (0x80113248 -> 0x80188F78).
--   * The partner's follow (native 126 = 0x8012F008): on -> the partner looks at the player, off -> look off.
--   * Talks: field/Talk51 (native 54's flag 0x10 = look at the player while talking).
-- The aim: the head joint turns toward the target within the row's limits (+0x1C..+0x28: yaw min / max, pitch
-- min / max, degrees).
-- RECONSTRUCTED: the turn's speed (M.RATE: the game's aim 0x800EE2C8 mode 3 eases, not read), the eye height of
-- a character target (M.EYE x the actor's height), the aim as a yaw / pitch about the head's pivot in the model's
-- frame added on top of the clip's own head pose.
-- No game data here.

local M = {}
M.ENABLED = true
M.RATE = math.rad(300)   -- RECONSTRUCTED: radians a second
M.EYE = 0.9              -- RECONSTRUCTED: a character target's eye height (x its height)
M.DEF_LIM = { -75, 75, -30, 50 } -- the table's usual row, for a model the cache has no row for
M.stats = { sets = 0, offs = 0, drawn = 0, noHead = 0, applied = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function clamp(v, a, b) if a > b then a, b = b, a end return math.max(a, math.min(b, v)) end

-- the head (joint 1-based, limits) of an actor, or nil
function M.headOf(a)
  local f = M.field
  local crow = a and a.crow
  local file = type(crow) == "table" and crow.file
  if not (f and file) then return nil end
  local d = require("src.colosseum.Round51Import").load(f.cache)
  local h = d and d.heads and d.heads[file]
  if not h or (h.j or -1) < 0 then return nil end
  return h
end

-- look modes: 1 = a character (who), 2 = a point; 0 = off (the head eases back)
function M.set(a, mode, target)
  if not a then return end
  local L = a.look51
  if not L then L = { yaw = 0, pitch = 0 }; a.look51 = L end
  L.mode = mode
  L.who = mode == 1 and target or nil
  L.pt = mode == 2 and target or nil
  M.stats.sets = M.stats.sets + 1
end
function M.off(a)
  if a and a.look51 then a.look51.mode = 0; a.look51.who, a.look51.pt = nil, nil; M.stats.offs = M.stats.offs + 1 end
end
-- the target (save / restore for the talk: 0x80189990 +0x1C <- +0x18, 0x80189490 back)
function M.get(a)
  local L = a and a.look51
  if not L or (L.mode or 0) == 0 then return nil end
  return { mode = L.mode, who = L.who, pt = L.pt }
end
function M.put(a, s)
  if s then M.set(a, s.mode, s.mode == 1 and s.who or s.pt) else M.off(a) end
end

-- the target in the actor's model frame (x right, y up, z forward)
local function targetLocal(a, L)
  local tx, ty, tz
  if L.mode == 1 and L.who then
    local w = L.who
    tx, ty, tz = num(w.x), num(w.y) + (w.height or 17) * M.EYE, num(w.z)
  elseif L.mode == 2 and L.pt then
    tx, ty, tz = num(L.pt.x), num(L.pt.y), num(L.pt.z)
  else
    return nil
  end
  local dx, dy, dz = tx - a.x, ty - a.y, tz - a.z
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  -- the actor's world: x' = c x + s z, z' = -s x + c z; inverse:
  return c * dx - s * dz, dy, s * dx + c * dz
end

local function mul34(o, a, b)
  local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 = a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]
  local b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12 = b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12]
  o[1] = a1 * b1 + a2 * b5 + a3 * b9;  o[2] = a1 * b2 + a2 * b6 + a3 * b10;  o[3] = a1 * b3 + a2 * b7 + a3 * b11;  o[4] = a1 * b4 + a2 * b8 + a3 * b12 + a4
  o[5] = a5 * b1 + a6 * b5 + a7 * b9;  o[6] = a5 * b2 + a6 * b6 + a7 * b10;  o[7] = a5 * b3 + a6 * b7 + a7 * b11;  o[8] = a5 * b4 + a6 * b8 + a7 * b12 + a8
  o[9] = a9 * b1 + a10 * b5 + a11 * b9; o[10] = a9 * b2 + a10 * b6 + a11 * b10; o[11] = a9 * b3 + a10 * b7 + a11 * b11; o[12] = a9 * b4 + a10 * b8 + a11 * b12 + a12
end

-- in the skeleton's palette step (after the clip, the IK): turn the head joint, rebuild its subtree
function M.apply(sk, P)
  local j = P.j
  local world = sk.world
  local w = world and world[j]
  if not w then return end
  local L, a = P.L, P.a
  -- the wanted yaw / pitch (degrees) from the head's pivot, in the limits
  local wy, wp = 0, 0
  if P.tx then
    local dx, dy, dz = P.tx - w[4], P.ty - w[8], P.tz - w[12]
    local hz = math.sqrt(dx * dx + dz * dz)
    if hz > 1e-3 then
      wy = math.deg(math.atan2(dx, dz))
      wp = math.deg(math.atan2(dy, hz))
      local lim = P.lim or M.DEF_LIM
      -- behind the shoulder: the head stays at the limit on that side (the aim's own limit)
      wy = clamp(wy, num(lim[1]), num(lim[2]))
      wp = clamp(wp, num(lim[3]), num(lim[4]))
    end
  end
  -- ease toward it (once per drawn frame)
  local now = love and love.timer and love.timer.getTime() or os.clock()
  local dt = L.t and math.min(0.1, math.max(0, now - L.t)) or 0
  L.t = now
  local step = math.deg(M.RATE) * dt
  local function ease(cur, want)
    local d = want - cur
    if math.abs(d) <= step then return want end
    return cur + (d > 0 and step or -step)
  end
  L.yaw, L.pitch = ease(L.yaw or 0, wy), ease(L.pitch or 0, wp)
  if math.abs(L.yaw) < 1e-3 and math.abs(L.pitch) < 1e-3 then return end
  -- R = Ry(yaw) * Rx(-pitch) about the head's pivot (model frame)
  local cy, sy = math.cos(math.rad(L.yaw)), math.sin(math.rad(L.yaw))
  local cp, sp = math.cos(math.rad(-L.pitch)), math.sin(math.rad(-L.pitch))
  -- Ry * Rx: rows
  local r11, r12, r13 = cy, sy * sp, sy * cp
  local r21, r22, r23 = 0, cp, -sp
  local r31, r32, r33 = -sy, cy * sp, cy * cp
  local m1, m2, m3, m5, m6, m7, m9, m10, m11 = w[1], w[2], w[3], w[5], w[6], w[7], w[9], w[10], w[11]
  w[1], w[2], w[3] = r11 * m1 + r12 * m5 + r13 * m9, r11 * m2 + r12 * m6 + r13 * m10, r11 * m3 + r12 * m7 + r13 * m11
  w[5], w[6], w[7] = r21 * m1 + r22 * m5 + r23 * m9, r21 * m2 + r22 * m6 + r23 * m10, r21 * m3 + r22 * m7 + r23 * m11
  w[9], w[10], w[11] = r31 * m1 + r32 * m5 + r33 * m9, r31 * m2 + r32 * m6 + r33 * m10, r31 * m3 + r32 * m7 + r33 * m11
  -- the head's subtree (joints are depth-first: children follow until a joint whose parent is before j)
  local joints, localM = sk.joints, sk.localM
  for k = j + 1, sk.n do
    local q = joints[k].parent or 0
    if q < j then break end
    if world[q] and localM[k] then mul34(world[k], world[q], localM[k]) end
  end
  M.stats.applied = M.stats.applied + 1
end

-- the hooks: FieldActor.draw hands the head + target to the skeleton for that pose; Skeleton._palette turns it
function M.install(field)
  if not M.ENABLED then return end
  M.field = field or M.field
  local Actor = require("src.colosseum.field.FieldActor")
  local S = require("src.colosseum.Skeleton")
  if not S._look51 then
    S._look51 = true
    local oPal = S._palette
    S._palette = function(self)
      local P = self.look51
      if P then local ok, e = pcall(M.apply, self, P); if not ok then M.lastError = e end end
      return oPal(self)
    end
  end
  if not Actor._look51 then
    Actor._look51 = true
    local oDraw = Actor.draw
    Actor.draw = function(self, vp, view, opts)
      local L = self.look51
      local mesh = self.m and self.m.mesh
      local sk = mesh and mesh.skin and mesh.skin.skeleton
      if not (L and sk and M.ENABLED) then return oDraw(self, vp, view, opts) end
      if (L.mode or 0) == 0 and math.abs(L.yaw or 0) < 1e-3 and math.abs(L.pitch or 0) < 1e-3 then return oDraw(self, vp, view, opts) end
      local h = M.headOf(self)
      if not h then M.stats.noHead = M.stats.noHead + 1; return oDraw(self, vp, view, opts) end
      local tx, ty, tz = targetLocal(self, L)
      sk.look51 = { j = h.j + 1, lim = h.lim, L = L, a = self, tx = tx, ty = ty, tz = tz }
      M.stats.drawn = M.stats.drawn + 1
      local ok, r = pcall(oDraw, self, vp, view, opts)
      sk.look51 = nil
      if not ok then error(r, 0) end
      return r
    end
  end
end

function M.hudLine()
  local s = M.stats
  return ("r51 look: sets %d offs %d drawn %d applied %d no head %d"):format(s.sets, s.offs, s.drawn, s.applied, s.noHead)
end

return M
