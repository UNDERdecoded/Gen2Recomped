-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpdoor1 (CPLUS-DOORS-1, 2026-12-28): THE OUTPOST HOUSE KITS' FRONT DOORS OPEN. The cottage, workshop, greenhouse and bike
-- garage lead inside (outpost/OutpostDoor14), but their front door was painted on the house: Wes faded out in front of a shut
-- door. Here the doorway gets polish/DoorHall's lit hall with a real leaf in it (the plank door on its hinge; the garage's
-- goes up): it opens as Wes comes near (0x44, the disc's door sound by reference), he is let in once it stands open, and it
-- shuts when he has gone. Own and visited bases alike. The leaf is drawn only: collision and triggers are untouched.
-- M.ON = false (or CPLUS_DOORHALL=0): the painted door, as before.

local DH = require("src.colosseum.plus.polish.DoorHall")
local M = {}
M.ON = true
M.OPEN_R, M.CLOSE_R = 27, 34
M.SPEED = 2.4          -- 1 / s
M.stats = { opens = 0, closes = 0, doors = 0 }
M.byPiece = setmetatable({}, { __mode = "k" })
M.live = {}

-- pure: the opening of a house kit's door: W = the piece's world matrix (row-major), door = bd.door
function M.frameOf(W, door)
  local nx, nz = W[3], W[11]
  local l = math.sqrt(nx * nx + nz * nz)
  if l < 1e-6 then return nil end
  nx, nz = nx / l, nz / l
  local v = door.z + 0.6
  local x = W[1] * door.x + W[3] * v + W[4]
  local z = W[9] * door.x + W[11] * v + W[12]
  return { x = x, y = W[8] + (door.y or 0), z = z, nx = nx, nz = nz, ax = nz, az = -nx, w = door.w, h = door.h }
end

local function entry(f, st, d)
  local e = M.byPiece[d.p]
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local wx, wz = st.frame:toWorld(d.p.x, d.p.z)
  local seat = d.p.dy or (d.own and d.p.n and require("src.colosseum.plus.outpost.OutpostWalk").seat[d.p.n]) or 0
  local W = S.matrix(d.p, wx, (d.datum or 0) + seat, wz, math.deg(st.frame.dir or 0))
  local o = M.frameOf(W, d.bd.door)
  if not o then return nil end
  if not e then
    e = { a = { state = "closed" }, k = 0, want = 0, look = { plain = DH.PLAIN.home } }
    e.hall = o
    M.byPiece[d.p] = e
    pcall(DH.makeLeaves, require("src.colosseum.plus.outpost.Outpost").session(), f, e, d.bd.door.roller and "roller" or "plank")
    M.stats.doors = M.stats.doors + 1
  end
  e.hall, e.px, e.pz, e.st = o, o.x, o.z, st
  return e
end

-- outpost/OutpostDoor14.tick, with its list of the doors that lead inside
function M.tick(f, dt, st, doors)
  M.live = {}
  if not (M.ON and DH.ON and f and f.player and st) then return end
  DH.extra, M.rec = M.list, f.rec
  local D14 = require("src.colosseum.plus.outpost.OutpostData14")
  local p = f.player
  for _, d in ipairs(doors or {}) do
    if D14.HOUSES[d.p.b] and d.bd and d.bd.door then
      local ok, e = pcall(entry, f, st, d)
      if ok and e then
        M.live[#M.live + 1] = e
        local dist = math.sqrt((p.x - e.px) ^ 2 + (p.z - e.pz) ^ 2)
        local near = math.abs((p.y or 0) - e.hall.y) < 18
        local want = e.want
        if near and dist < M.OPEN_R then want = 1 elseif dist > M.CLOSE_R or not near then want = 0 end
        if want ~= e.want then
          e.want = want
          if want == 1 then M.stats.opens = M.stats.opens + 1 else M.stats.closes = M.stats.closes + 1 end
          if dist < 200 then pcall(function() require("src.colosseum.ColosseumAudio").play(0x44, f.cache) end) end
        end
        e.t = math.max(0, math.min(1, (e.t or 0) + (e.want == 1 and dt or -dt) * M.SPEED))
        e.k = e.t * e.t * (3 - 2 * e.t)
      elseif not ok then M.stats.err = tostring(e) end
    end
  end
end
function M.list(f) if f and f.rec ~= M.rec then M.live = {} end return M.live end

-- is the door still opening (Wes waits on the step)?
function M.waits(d)
  if not (M.ON and DH.ON) then return false end
  local e = M.byPiece[d.p]
  return e ~= nil and e.leaves ~= nil and e.want == 1 and e.k < 0.9
end

return M
