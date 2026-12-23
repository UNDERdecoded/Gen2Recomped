-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 4 (COLOSSEUM_PLUS.md 43.30): THE MODULAR DOOR OPENS. The PLANK DOOR piece is its frame
-- (lib_door_frame_ob4); its LEAF (lib_door_leaf_ob4, origin at the hinge) is a second actor whose world matrix is the piece's
-- own (turn, size, mirror) * the hinge * a swing about Y. As Wes (or a walking POKeMON) comes within `reach` of a door the
-- leaf swings open AWAY from him (the side is picked as it starts to open and kept until it shuts), eased, with the disc's
-- door sound (0x44, by reference) at the start of each opening and closing; it shuts when nobody is near. The editor shows it
-- shut. The open angle (M.angle) is pure and tested.

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.stats = { leaves = 0, opens = 0, closes = 0 }
local floor, max, min, abs, sqrt, sin, cos, rad = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad

local function mul4(a, b)
  local c = {}
  for i = 0, 3 do for j = 0, 3 do
    c[i * 4 + j + 1] = a[i * 4 + 1] * b[j + 1] + a[i * 4 + 2] * b[j + 5] + a[i * 4 + 3] * b[j + 9] + a[i * 4 + 4] * b[j + 13]
  end end
  return c
end
M.mul4 = mul4

-- the leaf's matrix: piece world W (row-major 16) * T(hinge) * Ry(deg)
function M.leafMatrix(W, hinge, deg)
  local a = rad(deg or 0)
  local c, s = cos(a), sin(a)
  local H = { c, 0, s, hinge[1], 0, 1, 0, hinge[2], -s, 0, c, hinge[3], 0, 0, 0, 1 }
  return mul4(W, H)
end

-- the swing: k (0 shut .. 1 open) and the side (+1 = the walker in front: the leaf swings to the back) -> degrees
function M.angle(k, side) local e = k * k * (3 - 2 * k); return (side or 1) * D.DOOR.open * e end

-- the side a walker at world (x, z) stands on, for a piece world W: +1 in front (its local +Z), -1 behind
function M.sideOf(W, x, z)
  local fx, fz = W[3], W[11]
  local l = sqrt(fx * fx + fz * fz)
  if l < 1e-6 then return 1 end
  return ((x - W[4]) * fx + (z - W[12]) * fz) / l >= 0 and 1 or -1
end

-- attach a leaf to a spawned door piece (Outpost.spawnPiece's -- build4 line)
function M.attach(st, f, rec)
  local bd = rec and rec.bd
  if not (bd and bd.leaf and rec.actor) then return end
  local O = require("src.colosseum.plus.outpost.Outpost")
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local s = O.session()
  local content = s and s.watcher and s.watcher.content
  local a = RD.place(st, f, content, bd.leaf, rec.p.x, rec.p.z, 0, bd.scale or 1, false)
  if not a then return end
  a.noMerge, a.outpost, a.lodKeep, a.drawFar = true, true, true, 1100
  pcall(O.tagKinds, f, a.m)
  rec.leaf = a
  rec.door = { k = 0, side = 1, want = 0 }
  local frame = rec.actor
  local d0 = a.draw
  rawset(a, "draw", function(self, ...) if rec.cut or frame.hidden then return 0 end return d0(self, ...) end)
  M.pose(rec)
  M.stats.leaves = M.stats.leaves + 1
end

function M.pose(rec)
  local a, fr = rec.leaf, rec.actor
  if not (a and fr) then return end
  local okW, W = pcall(fr.world, fr)
  if not (okW and type(W) == "table") then return end
  local L = M.leafMatrix(W, rec.bd.hinge or D.DOOR.hinge, M.angle(rec.door.k, rec.door.side))
  a.world = function() return L end
  a.x, a.y, a.z = fr.x, fr.y, fr.z
end

-- per frame: the walkers near each door, the swing
function M.tick(f, dt, pieces, editing)
  local walkers = {}
  local p = f and f.player
  if p and p.x then walkers[#walkers + 1] = p end
  local FW = package.loaded["src.colosseum.follow.Follow"]
  if FW and FW.list then local ok, l = pcall(FW.list, f); if ok and type(l) == "table" then for _, w in ipairs(l) do if w.x then walkers[#walkers + 1] = w end end end end
  local R = D.DOOR.reach
  for _, rec in pairs(pieces or {}) do
    if rec.leaf and rec.door then
      local fr = rec.actor
      local okW, W = pcall(fr.world, fr)
      local d = rec.door
      local near, side
      if okW and type(W) == "table" and not editing then
        for _, w in ipairs(walkers) do
          local dx, dz = w.x - W[4], w.z - W[12]
          if dx * dx + dz * dz < R * R and abs((w.y or W[8]) - W[8]) < 18 then near = true; side = M.sideOf(W, w.x, w.z); break end
        end
      end
      local want = near and 1 or 0
      if want ~= d.want then
        if want == 1 and d.k < 0.05 then d.side = side or 1 end
        d.want = want
        if want == 1 then M.stats.opens = M.stats.opens + 1 else M.stats.closes = M.stats.closes + 1 end
        pcall(function() require("src.colosseum.ColosseumAudio").play(0x44, f.cache) end)
      end
      local k0 = d.k
      if want == 1 then d.k = min(1, d.k + dt * D.DOOR.speed * 0.5) else d.k = max(0, d.k - dt * D.DOOR.speed * 0.4) end
      if d.k ~= k0 or not rec.leaf.world or rec._doorW ~= W then rec._doorW = W; M.pose(rec) end
    end
  end
end

return M
