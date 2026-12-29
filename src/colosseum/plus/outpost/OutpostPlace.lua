-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS (BUILD round 1, COLOSSEUM_PLUS.md 43.4): PLACEMENT MODE. A GHOST of the piece stands on the grid in front of
-- Wes (he walks to move it), tinted GREEN where it may stand and RED where it may not (the reason under it: outside the
-- plot, overlapping, on water / steep land / a keep spot, a roof with no wall under it ...), its footprint drawn on the
-- ground and the plot's border round the base. Walls / fences snap to cell edges, floors / roofs to 32 u cells, objects to
-- 8 u. PICK UP mode highlights the piece in front and A takes it back to the bag.
-- KEYBOARD: ENTER / SPACE / Z place, R turn, Y undo the last piece, ESC / BACKSPACE done.  PAD: A place, RB / LB turn, Y undo,
-- B done.  TOUCH: the PLACE / TURN / UNDO / DONE buttons.
-- build7: Wes stands still while placing; the walk input moves the ghost and the camera looks at it (M.FOCUS, M.steer).

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.p = nil
M.AHEAD = 30
M.stats = { placed = 0, refused = 0, undone = 0, picked = 0 }
local floor, max, min, abs, sqrt, sin, cos, rad, deg, atan2 = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan2

local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

function M.active() return M.p ~= nil end
-- build7 (user): "when placing objects make my player not move and focus the camera on the object I'm placing". While
-- placing, Wes stands still (the field's autoMove lock, as DayCarePlus.lock) and the walk input (keys / stick / the touch
-- stick) moves the GHOST instead, camera-relative, within M.REACH of Wes; the camera's target follows the ghost (Outpost.tick
-- runs after the field's own camera step). Every exit goes through M.stop, which frees Wes; the field's camera then
-- glides back to him by itself.
M.FOCUS = true      -- false = round 1's ghost in front of the walking Wes
M.GHOST_SPEED = 70  -- u/s at full tilt
M.REACH = 120       -- the ghost stays within this of Wes
M.LOCK = { 0, 0, 0, false }
function M.lock(f)
  if not (M.FOCUS and f) then return end
  if f.autoMove ~= M.LOCK then M.lockSaved = f.autoMove; f.autoMove = M.LOCK end
  M.lockF = f
end
function M.unlock()
  local f = M.lockF
  if f and f.autoMove == M.LOCK then f.autoMove = M.lockSaved end
  M.lockF, M.lockSaved = nil, nil
end
function M.stop() M.p = nil; M.unlock() end -- build7: also frees Wes

M.WHY = { plot = "OUTSIDE THE PLOT", overlap = "SOMETHING IS THERE", land = "THE LAND WON'T TAKE IT", roof = "A ROOF NEEDS A WALL UNDER IT",
  full = "THE OUTPOST IS FULL", unique = "ONLY ONE", noclaim = "NO CLAIM HERE", road = "TOO CLOSE TO THE ROAD", far = "TOO FAR FROM THE ROAD",
  gate = "TOO CLOSE TO THE TOWN GATE", decor = "THE LAND WON'T TAKE IT", keep = "TOO CLOSE TO A DOOR, PERSON OR TRAIL", steep = "TOO STEEP",
  node = "TOO CLOSE TO THE GATHERING GROUND", lot = "BUILD ON THE MARKED LOT (A LEVELLED FLAT BESIDE THIS ROAD)", wes = "STEP BACK", noroad = "THIS ROAD TAKES NO OUTPOST (GATHER ONLY)", kit = "NO KIT LEFT", max = "TOO MANY OUTPOSTS" }

function M.start(f, buildId, mode)
  M.p = { f = f, build = buildId, mode = mode or "build", r = 0, undo = {}, t = 0 }
  if buildId then
    local bd = D.BUILD[buildId]
    if bd and bd.game then pcall(require("src.colosseum.plus.outpost.OutpostB13").measure, f, bd) end -- build13: a game prop's real bounds before its ghost
    local ok, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, bd.piece, bd.scale or 1, OP().session().watcher.content)
    if ok and m and m.mesh then M.p.model = m end
  end
  do -- build7: the ghost starts in front of Wes, who then stands still while it moves
    local pl = f.player
    if pl then
      local fr = math.rad(pl.facing or 0)
      M.p.gx, M.p.gz = pl.x + math.sin(fr) * M.AHEAD, pl.z + math.cos(fr) * M.AHEAD
      M.p.cam = f.camTarget and { f.camTarget[1], f.camTarget[2], f.camTarget[3] }
    end
    M.lock(f)
  end
  sound(f, 0x44)
end

-- build7: the walk input moves the ghost (camera-relative, like Field:update moves Wes); Wes turns to face it
function M.steer(f, dt)
  local P, pl = M.p, f.player
  if not (P and pl and P.gx) then return end
  local am = f.autoMove
  if am == M.LOCK then f.autoMove = nil end
  local okR, ix, iy, mag = pcall(f.readMove, f)
  f.autoMove = am
  if okR and mag and mag > 0.15 then
    local yaw = f.camYaw or 0
    local fx, fz = -sin(yaw), -cos(yaw)
    local rx, rz = cos(yaw), -sin(yaw)
    local dx, dz = fx * iy + rx * ix, fz * iy + rz * ix
    local l = sqrt(dx * dx + dz * dz)
    if l > 1e-6 then
      local v = M.GHOST_SPEED * min(1, mag) * dt / l
      P.gx, P.gz = P.gx + dx * v, P.gz + dz * v
    end
  end
  local ox, oz = P.gx - pl.x, P.gz - pl.z
  local d = sqrt(ox * ox + oz * oz)
  if d > M.REACH then P.gx, P.gz = pl.x + ox / d * M.REACH, pl.z + oz / d * M.REACH; ox, oz, d = P.gx - pl.x, P.gz - pl.z, M.REACH end
  if d > 4 then pl.facing = deg(atan2(ox, oz)) end
end

-- build7: the camera looks at the ghost (smoothed); Outpost.tick calls this after the field's camera step
function M.focus(f, dt)
  local P = M.p
  if not (M.FOCUS and P and P.wx and f.camTarget) then return end
  local ty = (P.wy or (f.player and f.player.y) or 0) + 12
  P.cam = P.cam or { f.camTarget[1], f.camTarget[2], f.camTarget[3] }
  local s = 1 - math.exp(-(dt or 0.016) * 6)
  local c = P.cam
  c[1], c[2], c[3] = c[1] + (P.wx - c[1]) * s, c[2] + (ty - c[2]) * s, c[3] + (P.wz - c[3]) * s
  local t = f.camTarget
  t[1], t[2], t[3] = c[1], c[2], c[3]
end

-- obuild2 (user 2026-12-28: "placing like walls, floors etc should snap at the same height"): SNAP2. Every placement-mode piece sat
-- on the land under its own middle, so on bumpy land a row of walls / a floor of foundations stepped up and down (kit: floors 4.1 u,
-- walls 3.3 u apart over six cells). A piece placed ON a floor piece (its middle over the floor's footprint) now takes that floor's
-- level (+ the usual lift on top); a floor / wall / roof placed NEXT to the base's floors / walls / roofs (footprints within
-- SNAP2_NEAR u) takes the nearest one's level (a floor's when tied). Where nothing is near, or the land is more than SNAP2_MAX off
-- that level, it follows the land as before (free placement). The level is kept on the piece as p.seatY (above the base's datum).
M.SNAP2 = true
M.SNAP2_NEAR = 6
M.SNAP2_MAX = 10
M.SNAP2_LAYERS = { floor = true, wall = true, roof = true }
M.SNAP2_BURY = true -- a floor that would be buried at its middle (the land above its top) follows the land instead
-- a placed piece's level above the datum: an editor piece's dy, a snapped one's seatY, else its actor's y less its lift
function M.levelOf(st, base, q)
  if q.dy then return (q.dy < 2000) and q.dy or nil end -- (an interior's pocket storey is no neighbour)
  if q.seatY then return q.seatY end
  local rec = OP().pieces[q.n]
  local qd = D.BUILD[q.b]
  if not (rec and rec.y and qd and st) then return nil end
  return rec.y - OP().datum(st, base) - (OP().liftAt and OP().liftAt(base, q, qd) or 0) - (q.y or 0)
end
-- the level `bd` at (lx, lz) turned r snaps to, or nil (free: the land). landY = the land at its middle above the datum.
function M.snapLevel(st, base, bd, lx, lz, r, landY)
  if not (M.SNAP2 and base and bd) then return nil end
  local fp = S.footprint(bd, lx, lz, r)
  local onLv, nearLv, nearGap, nearFloor
  for _, q in ipairs(base.pieces or {}) do
    local qd = D.BUILD[q.b]
    if qd and q.b ~= "claim" and M.SNAP2_LAYERS[qd.layer] then
      local qf = S.footprint(qd, q.x, q.z, q.r, q)
      local inside = qd.layer == "floor" and lx >= qf[1] and lx <= qf[3] and lz >= qf[2] and lz <= qf[4]
      if inside or M.SNAP2_LAYERS[bd.layer] then
        local lv = M.levelOf(st, base, q)
        if lv and inside then
          if not onLv or lv > onLv then onLv = lv end -- (stacked on the highest floor under its middle)
        elseif lv then
          local gx, gz = max(0, qf[1] - fp[3], fp[1] - qf[3]), max(0, qf[2] - fp[4], fp[2] - qf[4])
          local gap = sqrt(gx * gx + gz * gz)
          if gap <= M.SNAP2_NEAR and (not nearGap or gap < nearGap - 0.01 or (abs(gap - nearGap) <= 0.01 and qd.layer == "floor" and not nearFloor)) then
            nearGap, nearLv, nearFloor = gap, lv, qd.layer == "floor"
          end
        end
      end
    end
  end
  local lv = onLv or nearLv
  if not lv then return nil end
  if landY and abs(landY - lv) > M.SNAP2_MAX then M.stats.snapFree = (M.stats.snapFree or 0) + 1; return nil end
  -- (a floor whose top would lie under the land at its middle stays on the land: it would be buried out of sight - after2's sheet)
  if landY and M.SNAP2_BURY and bd.layer == "floor" and not onLv and landY - lv > (bd.walkH or bd.h or 2) then M.stats.snapFree = (M.stats.snapFree or 0) + 1; return nil end
  return lv
end

local function o_base()
  local o = OP().state()
  return o, OP().st and S.base(o, OP().roomName(OP().st))
end

-- where the ghost is (road units) and whether it may stand there
function M.update(f)
  local P = M.p
  local st = OP().st
  if not (P and st) then return end
  local pl = f.player
  local fr = math.rad(pl.facing or 0)
  local wx, wz = pl.x + sin(fr) * M.AHEAD, pl.z + cos(fr) * M.AHEAD
  if M.FOCUS and P.gx then wx, wz = P.gx, P.gz end -- build7: the ghost moves on its own (Wes stands still)
  local lx, lz = st.frame:toLocal(wx, wz)
  local px, pz = st.frame:toLocal(pl.x, pl.z)
  local o, base = o_base()
  P.ok, P.why = false, nil
  if P.mode == "pick" then
    P.pick = nil
    local best, bd
    for n, rec in pairs(OP().pieces) do
      if rec.x and require("src.colosseum.plus.outpost.OutpostDoor14").pickable(rec) then -- build14: inside a room only its pieces; outside never a room's
        local fp = S.footprint(rec.bd, rec.p.x, rec.p.z, rec.p.r)
        local cx, cz = max(fp[1], min(fp[3], lx)), max(fp[2], min(fp[4], lz))
        local d = sqrt((cx - lx) ^ 2 + (cz - lz) ^ 2)
        if d < 14 and (not bd or d < bd) then best, bd = rec, d end
      end
    end
    P.pick = best
    P.ok = best ~= nil
    P.why = best and nil or "AIM AT A PIECE"
    if M.FOCUS then P.wx, P.wz = wx, wz; P.wy = st.coll:sample(wx, wz) or pl.y end -- build7: the pick cursor (focus + marker)
    return
  end
  local bd = D.BUILD[P.build]
  if not bd then return end
  if P.build == "claim" and not base then
    lx, lz = floor(lx / 8 + 0.5) * 8, floor(lz / 8 + 0.5) * 8
    P.lx, P.lz = lx, lz
    local ok, why = OP().claimOk(st, lx, lz)
    P.ok, P.why = ok, why
    P.plot = { lx - D.RULES.plot, lz - D.RULES.plot, lx + D.RULES.plot, lz + D.RULES.plot }
  else
    lx, lz = S.snap(base, bd, lx, lz, P.r)
    P.lx, P.lz = lx, lz
    local ok, why = S.canPlace(o, base, bd, lx, lz, P.r, function(a, b, c, d2) return OP().landBlocked(st, a, b, c, d2) end)
    if ok and bd.solid then
      local fp = S.footprint(bd, lx, lz, P.r)
      if px > fp[1] - 5 and px < fp[3] + 5 and pz > fp[2] - 5 and pz < fp[4] + 5 then ok, why = false, "wes" end
    end
    if ok and (o.kits[bd.id] or 0) < 1 then ok, why = false, "kit" end
    P.ok, P.why = ok, why
    local PP = base and (tonumber(base.plot) or D.RULES.plot) -- build7: a bigger claim's base.plot (build8)
    P.plot = base and { base.x - PP, base.z - PP, base.x + PP, base.z + PP }
  end
  local gx, gz = st.frame:toWorld(P.lx, P.lz)
  P.wx, P.wz = gx, gz
  P.wy = (st.coll:sample(gx, gz) or pl.y) + (bd.layer == "roof" and (bd.y or 26) or 0)
  P.seatY = nil -- obuild2: SNAP2 - on / next to the base's pieces: their level (the ghost shows it; M.confirm keeps it on the piece)
  if M.SNAP2 and base and P.build ~= "claim" then
    local datum = OP().datum(st, base)
    local lv = M.snapLevel(st, base, bd, P.lx, P.lz, P.r, (st.coll:sample(gx, gz) or pl.y) - datum)
    if lv then P.seatY = lv; P.wy = datum + lv + (OP().liftAt and OP().liftAt(base, { x = P.lx, z = P.lz, r = P.r }, bd) or 0) end
  end
  pcall(require("src.colosseum.plus.outpost.OutpostDoor14").placeHook, P, st, bd) -- build14: inside a room the ghost stands on its floor, inside its walls
end

function M.tick(f, dt)
  if not M.p then return end
  M.p.t = M.p.t + dt
  if M.FOCUS then -- build7: Wes held, the stick moves the ghost, the camera on it
    if M.p.f ~= f then M.stop(); return end -- (another room)
    M.lock(f)
    M.steer(f, dt)
  end
  M.update(f)
  if M.FOCUS then M.focus(f, dt) end
end

function M.confirm(f)
  local P = M.p
  local st = OP().st
  local s = OP().session()
  M.update(f)
  if not P.ok then
    M.stats.refused = M.stats.refused + 1
    sound(f, 0x47)
    s:toast(M.WHY[P.why or ""] or tostring(P.why), 2)
    return
  end
  local o, base = o_base()
  if P.mode == "pick" then
    local rec = P.pick
    if rec.p.b == "claim" and #base.pieces > 1 then s:toast("Pick up everything else before the CLAIM MARKER.", 3); return end
    local p = S.pickUp(o, base, rec.p.n)
    if p then
      OP().removePiece(st, p.n)
      if #base.pieces == 0 then o.bases[OP().roomName(st)] = nil; M.stop(f) end -- build7: M.stop frees Wes / the camera
      M.stats.picked = M.stats.picked + 1
      sound(f, 0x44)
      OP().float(rec.x, rec.y + 16, rec.z, "+1 " .. rec.bd.name .. " KIT", { 1, 0.9, 0.5 })
      s.store.dirty = true
    end
    return
  end
  local bd = D.BUILD[P.build]
  if P.build == "claim" and not base then
    base = S.claim(o, OP().roomName(st), P.lx, P.lz)
    if not base then return end
  end
  local p = S.place(o, base, bd, P.lx, P.lz, P.r, require("src.colosseum.plus.outpost.OutpostDoor14").placeOpts()) -- build14: placed inside a room = on its floor (dy)
  if not p then return end
  if P.seatY and not p.dy then p.seatY = P.seatY; M.stats.snapped = (M.stats.snapped or 0) + 1 end -- obuild2: SNAP2's level (Outpost.spawnPiece seats it)
  local rec = OP().spawnPiece(st, f, base, p)
  pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").event(o, "place", bd.id, 1); require("src.colosseum.plus.outpost.OutpostProgress").event(o, "place", "any", 1) end) -- build2: missions
  P.undo[#P.undo + 1] = p.n
  M.stats.placed = M.stats.placed + 1
  OP().stats.placed = OP().stats.placed + 1
  s.store.dirty = true
  sound(f, 0x44)
  if rec and rec.x then OP().burst(rec.x, rec.y + 2, rec.z, { 0.8, 0.7, 0.55 }, 10, 35) end
  if P.build ~= "claim" then pcall(function() require("src.colosseum.plus.outpost.OutpostMade1").push("built", bd.name, { ["b:" .. bd.id] = 1 }, { ref = bd.piece, scale = bd.scale or 1, sound = false }) end) end -- cpopux1: the BUILT! toast (a kit used)
  if bd.statue then M.stop(f); pcall(function() require("src.colosseum.plus.statue.StatueDecor").placed(f, p, rec) end); return end -- cpstat2: a statue pedestal - its POKeMON is chosen next (plus/statue/StatueDecor)
  if P.build == "claim" then
    s:toast("OUTPOST CLAIMED! Build inside the marked plot. Open the OUTPOST menu to craft and place.", 5)
    M.stop(f) -- build7
    return
  end
  if (o.kits[bd.id] or 0) < 1 then M.stop(f) end -- build7
end

function M.undo(f)
  local P = M.p
  local n = table.remove(P.undo)
  if not n then sound(f, 0x47); return end
  local o, base = o_base()
  local p = base and S.pickUp(o, base, n)
  if p then OP().removePiece(OP().st, n); M.stats.undone = M.stats.undone + 1; sound(f, 0x44); OP().store().dirty = true end
end

function M.turn(f) if M.p then M.p.r = (M.p.r + 1) % 4; sound(f, 0x44) end end

function M.key(f, key)
  if key == "return" or key == "space" or key == "kpenter" or key == "z" then M.confirm(f); return true end
  if key == "r" then M.turn(f); return true end
  if key == "y" then M.undo(f); return true end
  if key == "escape" or key == "backspace" or key == "u" then M.stop(f); return true end -- build7
  return false -- (walking keys go to the field: Wes moves the ghost)
end

function M.pad(f, b)
  if b == "a" then M.confirm(f); return true end
  do local okP1, P1 = pcall(require, "src.colosseum.plus.outpost.OutpostPad1"); P1 = okP1 and P1 or nil -- opad1: pad layout 2 - D-pad LEFT / RIGHT turn back / on (as the editor), LB turns back
    if P1 and P1.ON and M.p and (b == "dpleft" or b == "dpright" or b == "leftshoulder") then
      if b == "dpright" then M.turn(f) else M.p.r = (M.p.r + 3) % 4; sound(f, 0x44) end
      return true
    end
  end
  if b == "rightshoulder" or b == "leftshoulder" then M.turn(f); return true end
  if b == "y" then M.undo(f); return true end
  if b == "b" or b == "x" then M.stop(f); return true end -- build7
  return false
end

local function inside(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
function M.touch(f, x, y)
  for _, b in ipairs(M.buttons or {}) do
    if inside(b, x, y) then
      if b.id == "place" then M.confirm(f) elseif b.id == "turn" then M.turn(f) elseif b.id == "undo" then M.undo(f) else M.stop(f) end -- build7
      return true
    end
  end
  return false -- (the stick / camera halves stay the field's)
end

-- the ghost in the 3D pass
function M.draw3d(f, vp, view, opts)
  local P = M.p
  if not (P and P.wx) then return end
  local G = love.graphics
  if P.mode == "pick" then
    local rec = P.pick
    if rec and rec.actor then
      local a = 0.5 + 0.3 * sin(P.t * 8)
      require("src.colosseum.follow.Follow").billboard(vp, rec.x, rec.y + rec.bd.h + 6, rec.z, 8, 1, 0.8, 0.3, a, true)
    end
    if M.FOCUS and not rec then pcall(require("src.colosseum.follow.Follow").billboard, vp, P.wx, P.wy + 3, P.wz, 5, 1, 0.9, 0.5, 0.6 + 0.3 * sin(P.t * 8), true) end -- build7: the pick cursor
    return
  end
  if not P.model then return end
  local Actor = require("src.colosseum.field.FieldActor")
  local st = OP().st
  local a = P.actor
  if not a or a.m ~= P.model then a = Actor.new(P.model, nil, 0, 0, 0, 0); a.radius = 0; P.actor = a end
  a.x, a.y, a.z = P.wx, P.wy - 0.4, P.wz
  a.facing = st.frame:facingToWorld(P.r * 90)
  local pulse = 0.75 + 0.25 * sin(P.t * 6)
  if P.ok then G.setColor(0.55 * pulse, 1, 0.55 * pulse, 1) else G.setColor(1, 0.35 * pulse, 0.3 * pulse, 1) end
  pcall(a.draw, a, vp, view, opts)
  G.setColor(1, 1, 1, 1)
end

-- the footprint, plot border, the reason and the buttons (2D, over the field)
function M.draw(f, L, sc)
  local P = M.p
  if not P then return end
  local g = love.graphics
  local O = OP()
  local st = O.st
  g.push("all")
  local function line3(x0, z0, x1, z1, steps)
    local pts = {}
    for i = 0, steps do
      local t = i / steps
      local lx, lz = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
      local wx, wz = st.frame:toWorld(lx, lz)
      local sx, sy = O.project(f, wx, (st.coll:sample(wx, wz) or 0) + 0.6, wz)
      if sx then pts[#pts + 1] = sx; pts[#pts + 1] = sy elseif #pts >= 4 then g.line(pts); pts = {} else pts = {} end
    end
    if #pts >= 4 then g.line(pts) end
  end
  local function box(b, steps) line3(b[1], b[2], b[3], b[2], steps); line3(b[3], b[2], b[3], b[4], steps); line3(b[3], b[4], b[1], b[4], steps); line3(b[1], b[4], b[1], b[2], steps) end
  if P.plot then g.setLineWidth(2 * sc); g.setColor(1, 0.85, 0.4, 0.55); box(P.plot, 12) end
  if P.mode ~= "pick" and P.lx then
    local bd = D.BUILD[P.build]
    local fp = S.footprint(bd, P.lx, P.lz, P.r)
    g.setLineWidth(3 * sc)
    if P.ok then g.setColor(0.4, 1, 0.45, 0.95) else g.setColor(1, 0.35, 0.3, 0.95) end
    box(fp, 3)
  end
  -- the banner: what / why / controls
  local ft = O.uiFont(15 * sc)
  g.setFont(ft)
  local bd = P.build and D.BUILD[P.build]
  local o = O.state()
  local title = P.mode == "pick" and "PICK UP: " .. (P.pick and P.pick.bd.name or "-") or ("PLACE: %s  (KIT x%d)"):format(bd and bd.name or "?", o and o.kits[P.build or ""] or 0)
  local why = P.ok and (P.mode == "pick" and "A takes it back to your bag" or "OK - it fits here") or (M.WHY[P.why or ""] or tostring(P.why or ""))
  local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end)
  dev = okD and dev or "key"
  local ctl = dev == "pad" and "A place   RB turn   Y undo   B done" or (dev == "touch" and "the buttons, the stick walks" or "ENTER place   R turn   Y undo   ESC done")
  if M.FOCUS then ctl = dev == "pad" and "STICK move   A place   RB turn   Y undo   B done" or (dev == "touch" and "the stick moves it" or "WASD move   ENTER place   R turn   Y undo   ESC done") end -- build7
  if P.mode == "pick" then ctl = dev == "pad" and "A pick up   B done" or (dev == "touch" and "" or "ENTER pick up   ESC done") end
  local w = min(L.view.w - 24, 560 * sc)
  local x, y = L.view.x + (L.view.w - w) / 2, L.view.y + 12 * sc
  g.setColor(0.07, 0.06, 0.05, 0.85); g.rectangle("fill", x, y, w, 62 * sc, 6, 6)
  g.setColor(1, 0.82, 0.45); g.printf(title, x + 10, y + 6 * sc, w - 20, "center")
  if P.ok then g.setColor(0.55, 1, 0.65) else g.setColor(1, 0.5, 0.4) end
  g.printf(why, x + 10, y + 24 * sc, w - 20, "center")
  g.setColor(0.6, 0.57, 0.52); g.printf(ctl, x + 10, y + 42 * sc, w - 20, "center")
  -- touch buttons (always drawn: they also read as a legend)
  M.buttons = {}
  local bw, bh = 86 * sc, 40 * sc
  local labels = P.mode == "pick" and { { "place", "PICK" }, { "done", "DONE" } } or { { "place", "PLACE" }, { "turn", "TURN" }, { "undo", "UNDO" }, { "done", "DONE" } }
  local bx = L.view.x + L.view.w - (#labels * (bw + 8 * sc)) - 8 * sc
  local by = L.view.y + L.view.h - bh - 120 * sc
  do -- build7: with the touch pad up its A / X / stick sit where the row was - the row goes under the banner (top centre)
    local okC, CI = pcall(require, "src.colosseum.ColoInput9")
    if okC and CI.touchUi and CI.touchUi() then bx = L.view.x + (L.view.w - #labels * (bw + 8 * sc) + 8 * sc) / 2; by = y + 62 * sc + 8 * sc end
  end
  for i, lb in ipairs(labels) do
    local r = { bx + (i - 1) * (bw + 8 * sc), by, bw, bh, id = lb[1] }
    M.buttons[#M.buttons + 1] = r
    g.setColor(0.07, 0.06, 0.05, 0.8); g.rectangle("fill", r[1], r[2], r[3], r[4], 6, 6)
    g.setColor(0.85, 0.62, 0.3); g.rectangle("line", r[1], r[2], r[3], r[4], 6, 6)
    g.setColor(1, 0.9, 0.7); g.printf(lb[2], r[1], r[2] + bh / 2 - 9 * sc, r[3], "center")
  end
  g.pop()
end

return M
