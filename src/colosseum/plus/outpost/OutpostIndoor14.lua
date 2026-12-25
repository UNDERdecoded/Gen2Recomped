-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 14 (COLOSSEUM_PLUS.md 43.49, tag "-- build14"): THE CAMERA INDOORS in a house you BUILT (placed
-- walls / floors / a roof, an OPEN DOOR in it), on your own base and on a visited one. User 2026-12-23: "when walking inside a
-- base make sure the camera moves to a reasonable spot to keep the interior visible".
--   * INDOORS = a roof / ceiling / upper floor piece over Wes (its footprint round him, 12..140 u over his feet).
--   * then: every piece from that ceiling up within REACH of him draws nothing (the roof cut away; round 3's playCut only cuts
--     editor storeys, never a placed roof), the walls BETWEEN the camera and him (on the camera's side, close to its line)
--     draw nothing, and the camera eases higher and closer (BUILD-11's tunnel camera ease) so it looks down into the room
--     over the cut walls; all of it comes back as he steps out.
--   * own-base pieces near him leave the chunk batches while he is indoors (rec.in14: OutpostChunks.static's build14 line)
--     so each can be skipped on its own; visited bases' solid pieces are their own actors already.
-- Called from OutpostDoor14.tick (every frame; the scan every SCAN frames).
-- build16 (COLOSSEUM_PLUS.md 43.52, user 2026-12-23: "inside buildings that don't have warps the objects disappear unless I'm in
-- a certain part of the room"): the cut was not bounded by the house - every roof / ceiling within REACH (170 u: the NEIGHBOUR
-- houses' roofs too) went, the "between" corridor took walls AND solid furniture (shelves, any solid piece >= 16 u tall) on the
-- camera's side, and a cut was never undone for a piece that left the scan (stale). Now (M.CUT16): only the ceiling and what is
-- above it OF THIS HOUSE (the ceilings joined to the one over Wes: M.box) is cut; walls and furniture always draw; the camera
-- does not cut walls but stays INSIDE the house (M.fitEye: the eye within M.box, clear of the inner walls, climbing over the
-- cut ceiling to keep its distance) - eased by outpost/OutpostFirst16, which also does FIRST PERSON (zoomed all the way in;
-- then nothing is cut, the ceiling shows). Entering needs the ceiling over him; staying allows a margin (no flicker at a door).

local M = {}
M.CUT16 = true         -- build16: the house-bounded cut + the camera kept inside (false = BUILD-14's rules)
M.MARGIN = 5           -- build16: the eye kept this far inside the house's ceiling box (the walls sit on its edges)
M.RISE = 70            -- build16: the eye may climb this far over the ceiling (it is cut away) to keep its distance
M.STAY = 7             -- build16: once indoors, the ceiling may end this far beyond him before he is "out" (door sills)
M.box, M.walls, M.datum = nil, {}, nil -- build16: the house round him (road-local {x0, z0, x1, z1}), its walls ({x0, z0, x1, z1, y0, y1}, y over the datum)
M.ON = true
M.SCAN = 6
M.REACH = 170          -- round Wes: the pieces that may be cut
M.CAM = { pitch = 0.98, dist = 150, ease = 5 }
M.stats = { indoors = 0, cut = 0, walls = 0, scans = 0, enters = 0 }

local D = require("src.colosseum.plus.outpost.OutpostData")
local abs, sqrt, sin, cos, min, max = math.abs, math.sqrt, math.sin, math.cos, math.min, math.max
local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function Wk() return require("src.colosseum.plus.outpost.OutpostWalk") end

M.hide = setmetatable({}, { __mode = "k" })  -- actor -> true while cut
M.wrapped = setmetatable({}, { __mode = "k" })
M.inside = false
M.frame = 0

local function wrap(a)
  if not a or M.wrapped[a] then return end
  M.wrapped[a] = true
  local d0 = a.draw
  rawset(a, "draw", function(self, ...)
    if M.hide[self] then M.stats.cut = M.stats.cut + 1; return 0 end
    return d0(self, ...)
  end)
end

-- a ceiling-like row: a roof, a ceiling or a floor (a storey's floor over him is his ceiling)
local function ceilingRow(bd)
  return bd and (bd.layer == "roof" or bd.layer == "floor" or bd.ceiling or (bd.id or ""):find("ceiling", 1, true) or (bd.id or ""):find("roof", 1, true))
end
local function wallRow(bd)
  return bd and not ceilingRow(bd) and (bd.layer == "wall" or (bd.solid and (bd.h or 0) >= 16))
end

-- pure: entries { { p, bd, y (above the datum), a (actor), wx, wz (world) } }, Wes (lx, lz road-local, wy above the datum)
-- -> the ceiling's height over him | nil
function M.ceilingOver(entries, lx, lz, wy, margin)
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local top
  local mg = margin or 1 -- build16: a wider margin while already indoors (M.STAY)
  for _, e in ipairs(entries) do
    if ceilingRow(e.bd) and e.y and e.y > wy + 12 and e.y < wy + 140 then
      local fp = S.footprint(e.bd, e.p.x, e.p.z, e.p.r, e.p)
      if lx >= fp[1] - mg and lx <= fp[3] + mg and lz >= fp[2] - mg and lz <= fp[4] + mg then
        if not top or e.y < top then top = e.y end
      end
    end
  end
  return top
end
-- pure: is a wall at (wx, wz) between the camera (on the side camDir = (cx, cz) from Wes) and Wes at (px, pz)?
function M.between(wx, wz, px, pz, cx, cz, halfLen)
  local dx, dz = wx - px, wz - pz
  local along = dx * cx + dz * cz
  local side = abs(dx * cz - dz * cx)
  return along > 3 and along < 150 and side < (halfLen or 16) + 14
end

-- build16 pure: the HOUSE round Wes = the ceiling-like entries at the ceiling's level (top - 3 .. top + 40) whose footprints
-- touch (2 u) the one over him, flooded -> its box {x0, z0, x1, z1} road-local | nil
function M.houseBox(entries, lx, lz, top, margin)
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local cells = {}
  for _, e in ipairs(entries) do
    if ceilingRow(e.bd) and e.y and e.y >= top - 3 and e.y <= top + 40 then
      cells[#cells + 1] = S.footprint(e.bd, e.p.x, e.p.z, e.p.r, e.p)
    end
  end
  local mg = margin or 1
  local got, queue = {}, {}
  for i, fp in ipairs(cells) do
    if lx >= fp[1] - mg and lx <= fp[3] + mg and lz >= fp[2] - mg and lz <= fp[4] + mg then got[i] = true; queue[#queue + 1] = i end
  end
  while #queue > 0 do
    local a = cells[table.remove(queue)]
    for j, b in ipairs(cells) do
      if not got[j] and b[1] <= a[3] + 2 and b[3] >= a[1] - 2 and b[2] <= a[4] + 2 and b[4] >= a[2] - 2 then got[j] = true; queue[#queue + 1] = j end
    end
  end
  local box
  for i in pairs(got) do
    local fp = cells[i]
    if not box then box = { fp[1], fp[2], fp[3], fp[4] }
    else box[1], box[2], box[3], box[4] = min(box[1], fp[1]), min(box[2], fp[2]), max(box[3], fp[3]), max(box[4], fp[4]) end
  end
  return box
end

-- build16 pure: an entry inside the box (its centre, grown by g)
local function inBox(b, x, z, g) return b and x >= b[1] - g and x <= b[3] + g and z >= b[2] - g and z <= b[4] + g end
M.inBox = inBox

-- build16 pure: the walls the camera must stay in front of (wall rows and doors / doorways of the house, below its ceiling)
function M.wallBoxes(entries, box, top)
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local out = {}
  for _, e in ipairs(entries) do
    local bd = e.bd
    local id = bd and bd.id or ""
    if bd and not ceilingRow(bd) and e.y and e.y < top - 3 and (bd.layer == "wall" or id:find("wall", 1, true) or id:find("door", 1, true))
      and inBox(box, e.p.x, e.p.z, 24) then
      local fp = S.footprint(bd, e.p.x, e.p.z, e.p.r, e.p)
      out[#out + 1] = { fp[1], fp[2], fp[3], fp[4], e.y, e.y + (bd.h or 26) }
    end
  end
  return out
end

-- build16 pure: does the segment (ax, ay, az) -> (bx, by, bz) cross the box {x0, z0, x1, z1, y0, y1}? (slabs)
function M.segHits(ax, ay, az, bx, by, bz, w)
  local t0, t1 = 0, 1
  local function slab(a, d, lo, hi)
    if abs(d) < 1e-9 then return a >= lo and a <= hi end
    local u, v = (lo - a) / d, (hi - a) / d
    if u > v then u, v = v, u end
    if u > t0 then t0 = u end
    if v < t1 then t1 = v end
    return t0 <= t1
  end
  return slab(ax, bx - ax, w[1], w[3]) and slab(az, bz - az, w[2], w[4]) and slab(ay, by - ay, w[5], w[6])
end

-- build16 pure: how far from (x, z) along (dx, dz) the box {x0, z0, x1, z1} goes on (0 when outside)
function M.rayExit(x, z, dx, dz, x0, z0, x1, z1)
  if x < x0 or x > x1 or z < z0 or z > z1 then return 0 end
  local t = math.huge
  if dx > 1e-6 then t = min(t, (x1 - x) / dx) elseif dx < -1e-6 then t = min(t, (x0 - x) / dx) end
  if dz > 1e-6 then t = min(t, (z1 - z) / dz) elseif dz < -1e-6 then t = min(t, (z0 - z) / dz) end
  return t
end

-- build16 pure: the eye's offset from the look point - h (horizontal, toward dir (dx, dz) road-local) and v (up) - for a wanted
-- dist / pitch, kept in the house: h no further than the box (less MARGIN) and short of any wall between, v climbing (up to
-- RISE over the ceiling) so the eye keeps its distance; the look point (lx, ly, lz) road-local, ly over the datum
function M.fit(lx, ly, lz, dx, dz, dist, pitch, box, walls, top)
  local h, v = dist * cos(pitch), dist * sin(pitch)
  local m = M.MARGIN
  local hmax = max(1.5, M.rayExit(lx, lz, dx, dz, box[1] + m, box[2] + m, box[3] - m, box[4] - m))
  local vcap = max(4, top + M.RISE - ly)
  local function vFor(hh) if hh >= h then return min(v, vcap) end return min(vcap, max(v, sqrt(max(0, dist * dist - hh * hh)))) end
  local H = min(h, hmax)
  while H > 1.5 do
    local V = vFor(H)
    local ex, ey, ez = lx + dx * H, ly + V, lz + dz * H
    local hit = false
    for _, w in ipairs(walls or {}) do if M.segHits(lx, ly, lz, ex, ey, ez, w) then hit = true; break end end
    if not hit then return H, V end
    H = H - max(1.5, H * 0.12)
  end
  return 1.5, vFor(1.5)
end

-- build16: the same for the field's look point (world) - nil when not indoors / not fitted
function M.fitEye(f, st, c, yaw, dist, pitch)
  if not (M.CUT16 and M.inside and M.box and M.datum and st and st.frame and c) then return nil end
  local lx, lz = st.frame:toLocal(c[1], c[3])
  local px, pz = st.frame:toLocal(c[1] + sin(yaw) * 10, c[3] + cos(yaw) * 10)
  local dx, dz = (px - lx) / 10, (pz - lz) / 10
  local l = sqrt(dx * dx + dz * dz); if l < 1e-6 then return nil end
  return M.fit(lx, c[2] - M.datum, lz, dx / l, dz / l, dist, pitch, M.box, M.walls, M.top)
end

-- the entries near Wes: own base (recs) + visited bases (OutpostDoor14.vrecs)
local function gather(st, px, pz)
  local out = {}
  local R2 = M.REACH * M.REACH
  local c = Wk().cur
  if c and c.st == st then
    for _, rec in pairs(OP().pieces or {}) do
      local a = rec.actor
      if a and rec.bd and not rec.pocket14 then
        local dx, dz = a.x - px, a.z - pz
        if dx * dx + dz * dz < R2 then out[#out + 1] = { p = rec.p, bd = rec.bd, a = a, y = (a.y or 0) - c.datum, rec = rec, wx = a.x, wz = a.z, datum = c.datum } end
      end
    end
  end
  local DO = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]
  for _, v in ipairs(DO and DO.vrecs or {}) do
    if v.st == st then
      for _, r in ipairs(v.recs or {}) do
        local a = r.a
        local bd = r.p and D.BUILD[r.b or r.p.b] -- obase2: a visited rec's piece has no build id (OutpostVisit keeps it beside as r.b) - visited houses never cut before
        if a and bd and a.x then
          local dx, dz = a.x - px, a.z - pz
          if dx * dx + dz * dz < R2 then out[#out + 1] = { p = r.p, bd = bd, a = a, y = (a.y or 0) - (v.g.y or 0), wx = a.x, wz = a.z, datum = v.g.y or 0 } end
        end
      end
    end
  end
  return out
end

local function release(keepIn)
  for a in pairs(M.hide) do M.hide[a] = nil end
  if M.inRecs and not keepIn then
    local CH = package.loaded["src.colosseum.plus.outpost.OutpostChunks"]
    for rec in pairs(M.inRecs) do rec.in14 = nil; if CH then pcall(CH.markAt, rec.p.x, rec.p.z) end end
    M.inRecs = nil
  end
end

local camSaved
local function camera(f, on, dt)
  if not (f.camPitch and f.camDist) then return end
  local k = min(1, dt * M.CAM.ease)
  if on then
    if not camSaved then camSaved = { pitch = f.camPitch, dist = f.camDist } end
    if f.camPitch < M.CAM.pitch then f.camPitch = f.camPitch + (M.CAM.pitch - f.camPitch) * k end
    if f.camDist > M.CAM.dist then f.camDist = f.camDist + (M.CAM.dist - f.camDist) * k end
  elseif camSaved then
    f.camPitch = f.camPitch + (camSaved.pitch - f.camPitch) * k
    f.camDist = f.camDist + (camSaved.dist - f.camDist) * k
    if abs(f.camPitch - camSaved.pitch) < 0.01 and abs(f.camDist - camSaved.dist) < 2 then camSaved = nil end
  end
end

function M.tick(f, dt, st)
  if not (M.ON and f and st and st.frame and f.player) then return end
  local DO = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]
  if (DO and (DO.inside or DO.fade)) or st.mode == "ride" then
    if M.inside then release(); M.inside = false end
    camSaved = nil
    return
  end
  M.frame = M.frame + 1
  local p = f.player
  if M.frame % (M.inside and 3 or M.SCAN) == 0 then
    local entries = gather(st, p.x, p.z)
    local lx, lz = st.frame:toLocal(p.x, p.z)
    local top
    local datum
    for _, e in ipairs(entries) do datum = datum or e.datum end
    if datum then top = M.ceilingOver(entries, lx, lz, (p.y or 0) - datum, (M.CUT16 and M.inside) and M.STAY or 1) end -- build16: a margin once in
    M.stats.scans = M.stats.scans + 1
    if top and M.CUT16 then -- build16: only THIS house's ceiling and above; never walls / furniture; nothing in first person
      if not M.inside then M.stats.enters = M.stats.enters + 1 end
      M.inside, M.top, M.datum = true, top, datum
      M.stats.indoors = M.stats.indoors + 1
      M.box = M.houseBox(entries, lx, lz, top, M.STAY)
      M.walls = M.box and M.wallBoxes(entries, M.box, top) or {}
      local FP = package.loaded["src.colosseum.plus.outpost.OutpostFirst16"]
      local first = FP and FP.shown and FP.shown()
      local CH = package.loaded["src.colosseum.plus.outpost.OutpostChunks"]
      M.inRecs = M.inRecs or {}
      for a in pairs(M.hide) do M.hide[a] = nil end -- (no stale cut: a piece that left the scan draws again)
      local n = 0
      for _, e in ipairs(entries) do
        if e.y >= top - 3 and inBox(M.box, e.p.x, e.p.z, 6) then
          if e.rec and not e.rec.in14 then e.rec.in14 = true; M.inRecs[e.rec] = true; if CH then pcall(CH.markAt, e.rec.p.x, e.rec.p.z) end end
          wrap(e.a)
          if not first then M.hide[e.a] = true; n = n + 1 end
        end
      end
      M.stats.walls, M.stats.hidden = 0, n
    elseif top then
      if not M.inside then M.stats.enters = M.stats.enters + 1 end
      M.inside, M.top = true, top
      M.stats.indoors = M.stats.indoors + 1
      local CH = package.loaded["src.colosseum.plus.outpost.OutpostChunks"]
      M.inRecs = M.inRecs or {}
      local cy = f.camYaw or 0
      local cx, cz = sin(cy), cos(cy)
      local walls = 0
      for _, e in ipairs(entries) do
        if e.rec and not e.rec.in14 then e.rec.in14 = true; M.inRecs[e.rec] = true; if CH then pcall(CH.markAt, e.rec.p.x, e.rec.p.z) end end
        wrap(e.a)
        local cut = false
        if e.y >= top - 3 then cut = true
        elseif wallRow(e.bd) and e.y < top - 3 and e.y > (p.y - e.datum) - 20 then
          local half = max(e.bd.w or 16, e.bd.d or 4) / 2 * ((e.p.sx or 1))
          if M.between(e.wx, e.wz, p.x, p.z, cx, cz, half) then cut = true; walls = walls + 1 end
        end
        M.hide[e.a] = cut or nil
      end
      M.stats.walls = walls
    elseif M.inside then
      release(); M.inside = false
      M.box, M.walls = nil, {} -- build16
    end
  end
  if not M.CUT16 then camera(f, M.inside, dt or 1 / 60) end -- build16: the camera is kept inside by OutpostFirst16 (M.fitEye) instead of eased up / out
end

function M.reset() release(); M.inside = false; camSaved = nil; M.box, M.walls = nil, {} end -- build16

return M
