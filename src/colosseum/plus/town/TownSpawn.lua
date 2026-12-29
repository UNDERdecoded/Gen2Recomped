-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-TOWN round 1 ("-- town1"; user 2026-12-23: "still seeing Colosseum+ characters for quests in walls in
-- Phenac City and other towns like the outpost ... someone standing in a box, and when I enter the town I'm standing in the
-- box as well"). A SPAWN GUARD for the + people the overlays add to the disc towns (and Wes's own arrival there):
--   * every + PERSON of an overlay (PlusField.inject, `npcs` list) is checked once its room's colliders are live (the disc
--     room's walls, the + buildings' / library pieces' box colliders, the other people): a person whose spot is inside a
--     wall / building / prop, off the walkable floor or inside another person is moved to the NEAREST FREE SPOT (rings of
--     M.STEP u out to M.MAXR u, the same floor level), and the move is logged (M.log, M.stats);
--   * WES on arriving in a disc town (a door / road / rail arrival or a + door's `at` spot): if he stands inside a + collider
--     (a building shell, a station booth, a crate) or a wall, he is set on the nearest free spot the same way.
-- People that stand in a thing BY DESIGN are left alone: a host across a counter (`across`), a seated person (`seat`), a
-- person marked `fixedSpot = true`. The overlay data stay as written (the audit table names the ones moved, so the data can
-- be fixed at the source too). Ticked from PlusField.update (one "-- town1" line). Pure: `freeAt`, `nearestFree`.

local M = {}
M.OFF = false
M.R = 3.5        -- a person's probe radius (u)
M.WES_R = 4      -- Wes's
M.STEP = 4       -- ring step
M.MAXR = 60      -- farthest move
M.DY = 8         -- the free spot's floor within this of the spot's own height
M.WAIT = 2       -- frames after a (re)injection before the check (the pieces' colliders land on PlusField's next ticks)
M.stats = { checks = 0, moved = 0, stuck = 0, wes = 0 }
M.log = {}

local sqrt, abs, cos, sin, pi = math.sqrt, math.abs, math.cos, math.sin, math.pi

local function pushShape(s, x, z, r)
  local HG = require("src.colosseum.plus.hm.HmGround")
  return HG.pushShape(s, x, z, r)
end

-- is (x, z) at floor height ~y free for a body of radius r? coll = the field's collision (a + proxy: hmBase + dyn);
-- others = actors to keep clear of (radius > 0), skip = the body's own actor. -> ok, floorY, why
function M.freeAt(coll, x, y, z, r, others, skip)
  if not coll then return true, y end
  local base = coll.hmBase or coll
  local okF, fy, t = pcall(base.floorAt, base, x, z, (y or 0) + M.DY, M.DY * 2)
  if not okF or not fy then return false, nil, "no floor" end
  local FC = require("src.colosseum.field.FieldCollision")
  if t and t.ny and not FC.walkable(t) then return false, fy, "steep" end
  if y and abs(fy - y) > M.DY then return false, fy, "level" end
  local okW, px, pz = pcall(base.pushWalls, base, x, fy, z, r, 17)
  if okW and ((px - x) ^ 2 + (pz - z) ^ 2) > 0.09 then return false, fy, "wall" end
  for id, s in pairs(coll.dyn or {}) do
    if s ~= skip then
      local qx, qz = pushShape(s, x, z, r)
      if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.09 then return false, fy, "collider " .. tostring(id) end
    end
  end
  for _, a in ipairs(others or {}) do
    if a ~= skip and not a.hidden and (a.radius or 0) > 0 and a.x and (not a.y or abs(a.y - fy) < 17) then
      local rr = a.radius + r
      if (a.x - x) ^ 2 + (a.z - z) ^ 2 < rr * rr then return false, fy, "actor " .. tostring(a.plusId or a.name or "?") end
    end
  end
  return true, fy
end

-- the nearest free spot to (x, z): rings of M.STEP out to M.MAXR (the first ring that has one: its closest angle to `pref`,
-- the direction Wes / the camera prefer - south, toward the camera, by default) -> x, y, z or nil
function M.nearestFree(coll, x, y, z, r, others, skip, pref, also) -- townfit4: also(x, y, z) = one more test of a candidate
  pref = pref or 0
  for d = M.STEP, M.MAXR, M.STEP do
    local n = math.max(8, math.floor(2 * pi * d / M.STEP))
    local best, bx, by, bz
    for k = 0, n - 1 do
      local a = k / n * 2 * pi
      local qx, qz = x + sin(a) * d, z + cos(a) * d
      local ok, fy = M.freeAt(coll, qx, y, qz, r, others, skip)
      if ok and also and not also(qx, fy, qz) then ok = false end -- townfit4
      if ok then
        local da = abs(((a - pref + pi) % (2 * pi)) - pi)
        if not best or da < best then best, bx, by, bz = da, qx, fy, qz end
      end
    end
    if best then return bx, by, bz end
  end
  return nil
end

local function byDesign(e)
  return type(e) == "table" and (e.across or e.seat or e.seated or e.fixedSpot or e.sit) and true or false
end

-- every + person of the room: free, or moved to the nearest free spot
function M.fixPeople(f)
  local coll = f.coll
  local moved = 0
  for _, a in ipairs(f.npcs or {}) do
    if a.plus and a.plusKind == "npcs" and not a.hidden and not byDesign(a.plus) and not a.town1Checked then
      a.town1Checked = true
      M.stats.checks = M.stats.checks + 1
      local ok, fy, why = M.freeAt(coll, a.x, a.y, a.z, M.R, f.npcs, a)
      if not ok then
        local nx, ny, nz = M.nearestFree(coll, a.x, a.y, a.z, M.R, f.npcs, a)
        local line
        if nx then
          line = ("%s %s: %s at %.0f,%.0f -> %.0f,%.0f (%.1f u)"):format(f.rec and f.rec.name or "?", tostring(a.plusId), tostring(why), a.x, a.z, nx, nz, sqrt((nx - a.x) ^ 2 + (nz - a.z) ^ 2))
          a.x, a.y, a.z = nx, ny or a.y, nz
          moved = moved + 1
          M.stats.moved = M.stats.moved + 1
        else
          line = ("%s %s: %s at %.0f,%.0f - no free spot within %d u"):format(f.rec and f.rec.name or "?", tostring(a.plusId), tostring(why), a.x, a.z, M.MAXR)
          M.stats.stuck = M.stats.stuck + 1
        end
        M.log[#M.log + 1] = line
        if #M.log > 200 then table.remove(M.log, 1) end
        pcall(print, "town1 spawn guard: " .. line)
      end
    end
  end
  return moved
end

-- townfit4: a place with a way on: this side of the disc's one-sided walls, and WAY_CELLS cells can be walked from it (never the
-- closed gap between a building's back and the wall it is set into)
M.WAY_CELLS = 400
function M.wayOn(coll, x, y, z, r)
  local base = coll.hmBase or coll
  local okB, bd = pcall(function() return require("src.colosseum.plus.polish.WallIn1").behind(base, x, y, z) end)
  if okB and type(bd) == "number" and bd > 0.5 then return false end
  local q, h, seen = { { 0, 0, y } }, 1, { ["0,0"] = true }
  while q[h] do
    if #q >= M.WAY_CELLS then return true end
    local c = q[h]; h = h + 1
    for k = 0, 3 do
      local i, j = c[1] + (k == 0 and 1 or k == 1 and -1 or 0), c[2] + (k == 2 and 1 or k == 3 and -1 or 0)
      local key = i .. "," .. j
      if not seen[key] then
        seen[key] = true
        local ok, fy = M.freeAt(coll, x + i * 4, c[3], z + j * 4, r, nil, nil)
        if ok then q[#q + 1] = { i, j, fy } end
      end
    end
  end
  return false
end

-- Wes on arrival: out of any + collider / wall he was set in
function M.fixWes(f, r) -- townfit4: r = a smaller body for the later looks (M.late)
  local p = f.player
  if not (p and f.coll) then return false end
  local ok, fy, why = M.freeAt(f.coll, p.x, p.y, p.z, r or M.WES_R, r == nil and f.npcs or nil, p) -- townfit4
  if ok then return false end
  if r and not tostring(why):find("collider piece_", 1, true) then return false end -- townfit4: (late: our own pieces only)
  local way = function(x, y, z) return M.wayOn(f.coll, x, y, z, M.R) end -- townfit4
  local nx, ny, nz
  do -- inside one of our buildings: out by its own door, the one place that is surely on the town's side of every wall
    local id = tostring(why):match("piece_bld_([%w_]+)")
    local okB, B = pcall(require, "src.colosseum.plus.assets.Buildings")
    while id and okB and not B.exits[id] do id = id:match("^(.*)_[%w]+$") end -- (its turned box's circles, its parts: ..._c7, ..._p1)
    local e = id and B.exits[id]
    if e and (e[1] - p.x) ^ 2 + (e[2] - p.z) ^ 2 < 70 ^ 2 then
      local free, y = M.freeAt(f.coll, e[1], p.y, e[2], M.R, nil, p)
      if free then nx, ny, nz = e[1], y, e[2]; p.facing = e[3] end
    end
  end
  if not nx then nx, ny, nz = M.nearestFree(f.coll, p.x, p.y, p.z, M.WES_R, f.npcs, p, math.rad(p.facing or 0), way) end
  if not nx then nx, ny, nz = M.nearestFree(f.coll, p.x, p.y, p.z, M.WES_R, f.npcs, p, math.rad(p.facing or 0)) end
  if not nx then return false end
  local line = ("%s WES: %s at %.0f,%.0f -> %.0f,%.0f"):format(f.rec and f.rec.name or "?", tostring(why), p.x, p.z, nx, nz)
  M.log[#M.log + 1] = line
  pcall(print, "town1 spawn guard: " .. line)
  p.x, p.z = nx, nz
  if ny then p.y = ny end
  f.camTarget = { p.x, p.y + 9, p.z }
  if f.partner then f.partner.x, f.partner.y, f.partner.z = p.x, p.y, p.z + 8 end
  M.stats.wes = M.stats.wes + 1
  return true
end

-- townfit4: the pieces' models load over the first seconds of a room and their boxes only then: a save made where a building
-- stands today passed the one look above and Wes stood shut in it for good. So he is looked at again for LATE seconds of frames
-- (deep inside a piece of ours only: walking up to one never counts; not while he walks through a building's own door)
M.LATE, M.LATE_R = 420, 2.5
function M.late(f)
  local DH = package.loaded["src.colosseum.plus.polish.DoorHall"]
  if DH and (DH.go or DH.out) then return false end
  return M.fixWes(f, M.LATE_R)
end

-- cprail1: a save made where a thing of ours used to stand OUTSIDE a town (nothing is there any more, and the only way back in
-- crosses the way out): Wes stands at its new place instead. { x0, z0, x1, z1, to = { x, z, facing } } by room
M.OLD = { M1_out = { { -200, 318, -70, 400, to = { -36, 312, 180 } } }, -- Phenac's rail office, west of the gate outside the wall
  -- townfit5: gym 8, the pump house and their people stood past the lab's ways out (planes z 210 / x 150), gym 6 and the old trail's
  -- mouth past Mt. Battle's (z 75), Dr. Fenwick's reviver in a walled-off pocket of Realgam's yard
  D1_out = { { -400, 212, 400, 500, to = { -45, 192, 180 } }, { 152, -400, 400, 212, to = { 130, 188, 270 } } },
  D2_out = { { -400, 77, 400, 500, to = { 0, 58, 180 } } },
  D4_out = { { 74, 160, 140, 210, to = { 48, 100, 90 } } } }
function M.fixOld(f)
  local p = f.player
  for _, o in ipairs(p and M.OLD[f.rec and f.rec.name] or {}) do
    if p.x > o[1] and p.z > o[2] and p.x < o[3] and p.z < o[4] and abs(p.y or 0) < 20 then
      local ok, y = M.freeAt(f.coll, o.to[1], p.y, o.to[2], M.R, nil, p)
      if ok then
        p.x, p.z, p.facing = o.to[1], o.to[2], o.to[3]
        if y then p.y = y end
        f.camTarget = { p.x, p.y + 9, p.z }
        if f.partner then f.partner.x, f.partner.y, f.partner.z = p.x, p.y, p.z + 8 end
        M.stats.old = (M.stats.old or 0) + 1
        return true
      end
    end
  end
  return false
end

-- PlusField.update (P = the + field): disc towns only (an overlay room; the + rooms pass the build-right scan)
function M.tick(P, f)
  if M.OFF or not (f and f.rec and f.player) or f.rec.plusRoom then return end
  if f.events and f.events.phase then return end -- (a fade / warp running: the room is not settled)
  local tok = f.npcs
  if M.tok ~= tok or M.rec ~= f.rec then
    if M.rec ~= f.rec then M.wesDone = false; M.lateN = M.LATE end -- townfit4
    M.tok, M.rec, M.wait = tok, f.rec, M.WAIT
    return
  end
  if M.wait and M.wait > 0 then M.wait = M.wait - 1; return end
  if M.wait == 0 then
    M.wait = nil
    if not M.wesDone then M.wesDone = true; pcall(M.fixOld, f); pcall(M.fixWes, f) end -- cprail1: + fixOld
  end
  if (M.lateN or 0) > 0 then M.lateN = M.lateN - 1; if M.lateN % 15 == 0 then pcall(M.late, f) end end -- townfit4
  M.fixPeople(f)
end

return M
