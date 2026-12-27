-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE FIELD'S A PRESS AS start.dol DOES IT (XD-PLAYTHRU-1, -- xdplay1). No love.* here.
--
-- The XD field ran the Colosseum guess (FieldEvents TALK_REACH 14 / TALK_ANGLE 75 and a sphere of radius + 8 for
-- the press-A planes; PLAN "not from code"). FROM CODE (start.dol USA):
--   * the room loop's poll 43.17 -> 0x80150D80 -> 0x80150D10: pad 1 pressed & held & 0x100 (A) -> 0x8014FCC8.
--   * 0x8014FCC8: first THE TALK TEST 0x802A3444 (player, 0.3, 40); a character found -> its talk; none ->
--     THE PRESS TEST 0x8014FF50 -> the hit rows go to the poll's kind-3 list (0x8014F3A4 (3, ...), run next poll).
--   * THE TALK TEST 0x802A3444: every shown character but the player (not busy: 0x80297604 flag 1) whose
--       PSVECDistance(player, it) (0x800B37D0, 3-D)  <=  Rp + T + Rn
--     (Rp / Rn = the character table's +0x10 radius via 0x80296ED4, 4 when a model has no row (r2-0x4480);
--     T = the character's +0x178 = the table's +0x24 (0x8029E940; 3 with no row, r2-0x45FC) - all 141 USA rows
--     carry 3.0, so T is a constant here and no cache field is needed), and whose bearing from the player
--     (0x802A013C: atan2(dx, dz) - the player's facing, wrapped) is within 40 degrees (r2-0x61BC x 0.0174533).
--     Of those the one with the smallest dist^2 x |angle| x 0.5 (0x802A372C..0x802A3750) answers; ties: the
--     smaller |angle|. (Not ported: the floor-band test that only runs in mode 0x804DFC78+0x150 == 1, the wall
--     test 0x8011A5C4 for rows 0x80122570 marks, the partner test 0x8029E1B4.)
--   * THE PRESS TEST 0x8014FF50: a segment from the player's (x, y + 5, z) (r2-0x61B8) 10 units along the facing
--     (r2-0x61B4: x + 10 sin, z + 10 cos) against the press planes (0x8011D8B8). No sphere: a plane beside or
--     behind the player is not pressed.
-- XDPLAY1=0 = the Colosseum test as before.

local M = {}

M.ON = os.getenv("XDPLAY1") ~= "0"
M.TALK_EXTRA = 3     -- char table +0x24 / char +0x178 (0x8029E940; r2-0x45FC when no row)
M.TALK_ANGLE = 40    -- degrees (r2-0x61BC; x r2-0x4484 = pi / 180 at 0x802A3494)
M.DEFAULT_R = 4      -- r2-0x4480: a model without a collision row
M.PRESS_Y = 5        -- r2-0x61B8: the segment's height over the feet
M.PRESS_LEN = 10     -- r2-0x61B4: its length along the facing
M.stats = { talk = 0, press = 0, none = 0, presses = 0 }

local function angDiff(a, b) return ((b - a + 180) % 360) - 180 end

-- (pure) the character the player talks to, or nil. p / npcs: { x, y, z, radius, facing (degrees) }
function M.pickNpc(p, npcs)
  if not p then return nil end
  local best, bs, ba
  local rp = p.radius or M.DEFAULT_R
  for _, n in ipairs(npcs or {}) do
    -- 0x802A3574: a character with bit 1 of its +0x10 word (35.40 / 35.41: Xd20Story's a.word20) does not answer
    if n ~= p and not n.hidden and n.visible ~= false and n.x and n.z and math.floor((n.word20 or 0)) % 2 == 0 then
      local dx, dy, dz = n.x - p.x, (n.y or 0) - (p.y or 0), n.z - p.z
      local d = math.sqrt(dx * dx + dy * dy + dz * dz)
      if d <= rp + M.TALK_EXTRA + (n.radius or M.DEFAULT_R) then
        local a = math.abs(angDiff(p.facing or 0, math.deg(math.atan2(dx, dz))))
        if a <= M.TALK_ANGLE then
          local s = d * d * math.rad(a) * 0.5
          if not bs or s < bs or (s == bs and a < ba) then best, bs, ba = n, s, a end
        end
      end
    end
  end
  return best
end

-- (pure) segment a -> b against triangle t (9 numbers, part offset o); two-sided
local function segTri(ax, ay, az, bx, by, bz, t, ox, oy, oz)
  local x1, y1, z1 = t[1] + ox, t[2] + oy, t[3] + oz
  local x2, y2, z2 = t[4] + ox, t[5] + oy, t[6] + oz
  local x3, y3, z3 = t[7] + ox, t[8] + oy, t[9] + oz
  local ux, uy, uz = x2 - x1, y2 - y1, z2 - z1
  local vx, vy, vz = x3 - x1, y3 - y1, z3 - z1
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local dx, dy, dz = bx - ax, by - ay, bz - az
  local dn = nx * dx + ny * dy + nz * dz
  if math.abs(dn) < 1e-9 then return false end
  local s = (nx * (x1 - ax) + ny * (y1 - ay) + nz * (z1 - az)) / dn
  if s < 0 or s > 1 then return false end
  local px, py, pz = ax + dx * s, ay + dy * s, az + dz * s
  local function side(qx, qy, qz, rx, ry, rz)
    local wx, wy, wz = px - qx, py - qy, pz - qz
    local ex, ey, ez = rx - qx, ry - qy, rz - qz
    return (ey * wz - ez * wy) * nx + (ez * wx - ex * wz) * ny + (ex * wy - ey * wx) * nz
  end
  local s1 = side(x1, y1, z1, x2, y2, z2)
  local s2 = side(x2, y2, z2, x3, y3, z3)
  local s3 = side(x3, y3, z3, x1, y1, z1)
  return (s1 >= -1e-6 and s2 >= -1e-6 and s3 >= -1e-6) or (s1 <= 1e-6 and s2 <= 1e-6 and s3 <= 1e-6)
end
M.segTri = segTri

-- (pure) the press segment of a body: ax, ay, az, bx, by, bz
function M.segment(p)
  local r = math.rad(p.facing or 0)
  local ax, ay, az = p.x, (p.y or 0) + M.PRESS_Y, p.z
  return ax, ay, az, ax + M.PRESS_LEN * math.sin(r), ay, az + M.PRESS_LEN * math.cos(r)
end

-- (pure) the ids whose triangles in slot `slot` the press segment hits; idOf(attr) picks the id
function M.hitIds(coll, slot, p, idOf)
  local out, seen = {}, {}
  if not (coll and coll.slots and p) then return out end
  local ax, ay, az, bx, by, bz = M.segment(p)
  for _, P in ipairs(coll.slots[slot] or {}) do
    for _, t in ipairs(P.tris or {}) do
      local id = t.attr and idOf(t.attr)
      if id and not seen[id] and segTri(ax, ay, az, bx, by, bz, t, P.dx or 0, P.dy or 0, P.dz or 0) then
        seen[id] = true
        out[#out + 1] = { id = id, attr = t.attr }
      end
    end
  end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end

function M.isXd(ev)
  local s = ev and ev.f and ev.f.scripts
  return M.XS ~= nil and s ~= nil and getmetatable(s) == M.XS
end

function M.install(XS)
  M.XS = XS
  local E = require("src.colosseum.field.FieldEvents")
  if E._xdplay1 then return end
  E._xdplay1 = true
  local oFacing = E.facingNpc
  E.facingNpc = function(self, ...)
    if M.ON and M.isXd(self) then return M.pickNpc(self.f.player, self.f.npcs) end
    return oFacing(self, ...)
  end
  local oPress = E.pressA
  E.pressA = function(self, ...)
    if not (M.ON and M.isXd(self)) or self.phase or self.box then return oPress(self, ...) end
    M.cur = self
    M.stats.presses = M.stats.presses + 1
    local th0 = self.f.scripts and self.f.scripts.talk
    local ok, r = pcall(oPress, self, ...)
    M.cur = nil
    if not ok then error(r, 0) end
    local th = self.f.scripts and self.f.scripts.talk
    M.last = { fired = r and true or false, fn = th ~= th0 and th and th.fn or nil }
    local log = self.f.scripts and self.f.scripts.log
    if log then pcall(log, self.f.scripts, ("xdplay1 press: %s fn %s"):format(r and "fired" or "nothing", tostring(M.last.fn))) end
    if r then M.stats.press = M.stats.press + 1 else M.stats.none = M.stats.none + 1 end
    return r
  end
  -- inside an XD press the press-A planes (slot 4, id in the high half) and the slot-3 rows are the segment's hits
  local FP = require("src.colosseum.field.FieldPress")
  local oNear = FP.near
  FP.near = function(coll, ...)
    local ev = M.cur
    if ev and coll == ev.f.coll then
      local ids = {}
      for _, h in ipairs(M.hitIds(coll, FP.SLOT, ev.f.player, function(a) return math.floor(a / 65536) % 65536 end)) do ids[#ids + 1] = h.id end
      return ids
    end
    return oNear(coll, ...)
  end
  local okC, FC = pcall(require, "src.colosseum.field.FieldCollision")
  if okC and FC and FC.triggers then
    local oTrig = FC.triggers
    FC.triggers = function(coll, ...)
      local ev = M.cur
      if ev and coll == ev.f.coll then
        local out = {}
        for _, h in ipairs(M.hitIds(coll, FC.TRIGGER_SLOT or 3, ev.f.player, function(a) return a % 65536 end)) do
          out[#out + 1] = { id = h.id, class = math.floor(h.attr / 65536) % 256, attr = h.attr }
        end
        return out
      end
      return oTrig(coll, ...)
    end
  end
end

return M
