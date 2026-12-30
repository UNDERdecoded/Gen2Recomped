-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 3 (COLOSSEUM_PLUS.md 43.21 - 43.27): THE EDITOR - a building mode entered from the OUTPOST
-- menu's BUILD tab inside your plot. Its own camera (orbit / pan / zoom about a pivot, a TOP-DOWN view), Wes held still.
--   KEYBOARD + MOUSE: a PALETTE panel (left: categories, pieces with their cost, builders), a PROPERTIES panel (right:
--   numeric X / Y / Z, RX / RY / RZ, SX / SY / SZ fields - click, type, ENTER; align, copy / paste / duplicate / mirror /
--   group / delete; the level's ceiling and floor; the roof / arc builders' parameters), a TOP BAR (mode, gizmo, grid,
--   angle, magnet, attach, level, top view, undo / redo, exit), GIZMOS on the selection (MOVE arrows, ROTATE rings on three
--   axes, SCALE handles) and the hotkeys listed in M.HOTKEYS (doc 43.25).
--   PAD: a crosshair in the middle of the view; left stick moves it (the pivot), right stick orbits, triggers zoom; A place /
--   select, B back, X place <-> select, LB / RB turn, d-pad pieces / levels, Y the RADIAL (12 slices: stick + A), BACK undo.
--   TOUCH: tap = place / select, one finger on the selection drags it, elsewhere orbits; two fingers: pinch = zoom (or the
--   selection's size), twist = turn the camera (or the selection), drag = pan; on-screen buttons + the same RADIAL.
-- Every edit goes through outpost/OutpostEdit (one command each: undo / redo); the pieces are respawned through Outpost.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local E = require("src.colosseum.plus.outpost.OutpostEdit")

local M = {}
M.on = false
M.stats = { opens = 0, placed = 0, picks = 0, drags = 0, commits = 0, refused = 0, radial = 0, touchGestures = 0, frameMs = 0, keys = 0 }
local floor, max, min, abs, sqrt, sin, cos, rad, deg, atan2 = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan2

local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function isDown(...) local ok, r = pcall(love.keyboard.isDown, ...); return ok and r end
local function shift() return isDown("lshift", "rshift") end
local function ctrl() return isDown("lctrl", "rctrl", "lgui", "rgui") end

M.WHY = { plot = "OUTSIDE THE PLOT", height = "TOO HIGH / TOO DEEP", dig = "DIG HERE FIRST (DIG mode, a basement level)", full = "THE OUTPOST IS FULL",
  unique = "ONLY ONE", none = "NOTHING SELECTED", two = "SELECT TWO OR MORE", clip = "NOTHING COPIED", empty = "NOTHING TO UNDO", busy = "EMPTY THE CELL FIRST",
  level = "DIG ON A BASEMENT LEVEL", same = "ALREADY SO" }
function M.why(w)
  w = tostring(w or "")
  if w:sub(1, 4) == "mat:" then local id = w:sub(5); return "NEED MORE " .. (id:sub(1, 2) == "b:" and ((D.BUILD[id:sub(3)] or {}).name or id) .. " KITS" or OP().matName(id)) end
  if w:sub(1, 8) == "station:" then return require("src.colosseum.plus.outpost.OutpostStation1").label(w:sub(9)) .. " - craft one by hand and place it in this outpost" end -- cpopux1
  return M.WHY[w] or w:upper()
end

M.HOTKEYS = {
  "LEFT CLICK place / select (SHIFT add, CTRL toggle; drag a box to select; drag a selected piece to move it; ALT: on the level plane through the pieces)",
  "RIGHT DRAG orbit   MIDDLE / SHIFT+RIGHT DRAG pan   WHEEL zoom   Q/E orbit   WASD pan   T top view   HOME recentre",
  "TAB place <-> select   1 2 3 move / rotate / scale gizmo   , . piece   [ ] grid   ; ' angle   G grid   H angle snap   K magnet   J attach",
  "R / SHIFT+R turn   F tilt   C roll   ARROWS nudge   PGUP/PGDN level   DEL delete   CTRL+Z/Y undo/redo   CTRL+C/V/D copy/paste/duplicate",
  "M mirror X (SHIFT: Z, CTRL: as a copy)   CTRL+G group (SHIFT: ungroup)   CTRL+A select level   B build (builders)   X dig mode   ESC back / exit",
  "V the piece under the mouse into the hand (its kind, size, turn, colour)   N favourite the palette's piece (RADIAL, FAVS)", -- opad2
}

-- ---- entering / leaving --------------------------------------------------------------------------------------------------
function M.active() return M.on end

function M.open(f)
  local O = OP()
  local st = O.st
  local o = O.state()
  local base = st and o and S.base(o, O.roomName(st))
  if not base then return false, "noclaim" end
  local p = f.player
  local lx, lz = st.frame:toLocal(p.x, p.z)
  local PP = tonumber(base.plot) or D.RULES.plot
  if abs(lx - base.x) > PP + 60 or abs(lz - base.z) > PP + 60 then return false, "far" end -- build8: a BIG CLAIM's own plot (base.plot)
  M.on = true
  M.f, M.st, M.base, M.o = f, st, base, o
  M.datum = O.datum(st, base)
  M.ed = E.new(o, base, O.roomName(st))
  M.ed.onChange = function(ns) M.refresh(ns) end
  M.ed.gate = true -- cpopux1: new pieces need their station (a WORKBENCH) in this outpost (outpost/OutpostStation1)
  M.seatAll()
  M.mode, M.gizmo = "place", "move"
  M.cat, M.item = 1, 1
  M.gt = { rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1 }
  M.cam = { x = base.x, y = 8, z = base.z, yaw = (f.camYaw or 0) - (st.frame.dir or 0), pitch = 0.75, dist = 260, top = false }
  M.lock = { 0, 0, 0, false }
  f.autoMove = M.lock
  M.origCam = rawget(f, "camera")
  f.camera = M.camera
  f._ownCam = true -- build4: the road's chase camera steps aside (RoadPatch.draw3d) - the editor's own orbit / pan / top view show
  M.mouse = { x = 0, y = 0, b = {}, px = nil }
  M.touches, M.field, M.radial, M.drag, M.pv = {}, nil, nil, nil, nil
  M.palFocus = nil -- cpopux1
  do local okD, dev = pcall(function() return require("src.colosseum.plus.ux.ObjectPrompts").device() end); M.pad = (okD and dev == "pad") or false; M.touchMode = (okD and dev == "touch") or false end -- cpopux1: the hints match the device in use from the first frame
  M.cursor = { x = base.x, y = 0, z = base.z }
  M.msgText, M.msgT = "EDITOR: build anything inside the plot. ESC leaves.", 4
  M.stats.opens = M.stats.opens + 1
  M.t0 = love.timer.getTime()
  M.applyCut()
  sound(f, 0x3CA)
  return true
end

function M.close()
  local f = M.f
  if f then
    if f.autoMove == M.lock then f.autoMove = nil end
    if rawget(f, "camera") == M.camera then f.camera = M.origCam end
    f._ownCam = nil -- build4
  end
  M.on = false
  M.radial, M.drag, M.field, M.pv = nil, nil, nil, nil
  M.palFocus = nil -- cpopux1
  M.bpPlace, M.propDrag, M.plan = nil, nil, nil -- build4
  M.cutLevel = nil
  pcall(M.applyCut)
  local s = OP().store()
  if s then s.dirty = true end
  if f then sound(f, 0x44) end
end

-- the land-seated round-1/2 pieces: their height above the datum (so moving one starts where it stands)
function M.seatAll()
  E.seat = {}
  for n, rec in pairs(OP().pieces) do if rec.p and not rec.p.dy and rec.y then E.seat[n] = rec.y + 0.5 - M.datum end end
end

-- respawn the pieces a command touched
function M.refresh(ns)
  local O = OP()
  local CH = require("src.colosseum.plus.outpost.OutpostChunks")
  for _, n in ipairs(ns or {}) do
    local p = E.pieceAt(M.base, n)
    local rec = O.pieces[n]
    -- build4: a piece that only MOVED / turned / sized (same build, tint, mirror; an editor piece) keeps its actor - its
    -- world matrix is set again (a 500-piece move re-spawned 500 actors: 238 ms; now a few ms)
    if p and rec and rec.actor and rec.p and rec.p.b == p.b and p.dy and rec.p.dy and rec.p.mat == p.mat and rec.p.col == p.col
      and (rec.p.mx or false) == (p.mx or false) and #(rec.circles or {}) == 0 then
      CH.markAt(rec.p.x, rec.p.z)
      local a = rec.actor
      local wx, wz = M.st.frame:toWorld(p.x, p.z)
      a.x, a.z = wx, wz
      a.y = O.datum(M.st, M.base) + p.dy
      rec.x, rec.y, rec.z, rec.p = a.x, a.y, a.z, p
      local W0 = S.matrix(p, a.x, a.y, a.z, deg(M.st.frame.dir or 0))
      a.world = function() return W0 end
      a._perf4 = nil -- (its culling sphere follows the new size)
      rawset(a, "draw", rec.drawBase or a.draw)
      pcall(require("src.colosseum.plus.outpost.OutpostPerf").wrap, rec)
      if rec.entry then rec.entry.x, rec.entry.y, rec.entry.z = a.x, a.y, a.z end
      if rec.leaf then pcall(require("src.colosseum.plus.outpost.OutpostDoor").pose, rec) end
      CH.markAt(p.x, p.z)
      M.stats.moved = (M.stats.moved or 0) + 1
    else
      O.removePiece(M.st, n)
      if p then O.spawnPiece(M.st, M.f, M.base, p) end
    end
  end
  pcall(function() require("src.colosseum.plus.outpost.OutpostWalk").dirty() end)
  M.seatAll()
  M.applyCut(true)
  local s = O.store()
  if s then s.dirty = true end
  M.stats.commits = M.stats.commits + 1
end

function M.say(t, secs) M.msgText, M.msgT = t, secs or 2.5 end
function M.result(f, ok, w, okText)
  if ok then sound(f, 0x44); if okText then M.say(okText) end
  else M.stats.refused = M.stats.refused + 1; sound(f, 0x47); M.say(M.why(w)) end
  return ok
end

-- ---- the camera -----------------------------------------------------------------------------------------------------------
function M.worldOf(x, y, z) local wx, wz = M.st.frame:toWorld(x, z); return wx, M.datum + y, wz end
function M.camera(self, vw, vh)
  local MM = require("src.colosseum.render.ModelMesh")
  local c = M.cam
  local pitch = c.top and 1.5 or c.pitch
  local yaw = c.yaw + (M.st.frame.dir or 0)
  local tx, ty, tz = M.worldOf(c.x, c.y, c.z)
  local cp = cos(pitch)
  local ex, ey, ez = tx + sin(yaw) * cp * c.dist, ty + sin(pitch) * c.dist, tz + cos(yaw) * cp * c.dist
  local view = MM.lookAt(ex, ey, ez, tx, ty, tz)
  local vp = MM.mul4(MM.perspective(rad(45), vw / vh, 2, (self.far or 4000)), view)
  M.eye = { ex, ey, ez }
  return vp, view
end
-- the camera's ground axes in road-local units (forward = away from the camera)
function M.camAxes()
  local a = M.cam.yaw
  return -sin(a), -cos(a), cos(a), -sin(a)
end
function M.pan(dx, dz)
  local fx, fz, rx, rz = M.camAxes()
  local c, P = M.cam, (tonumber(M.base.plot) or D.RULES.plot) + 80 -- build8: a BIG CLAIM's own plot (base.plot)
  c.x = max(M.base.x - P, min(M.base.x + P, c.x + rx * dx + fx * dz))
  c.z = max(M.base.z - P, min(M.base.z + P, c.z + rz * dx + fz * dz))
end

-- ---- screen <-> road-local rays ---------------------------------------------------------------------------------------------
local function inv4(m)
  local a = {}
  for i = 1, 16 do a[i] = m[i] end
  local inv = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
  for c = 0, 3 do
    local piv, best = c, abs(a[c * 4 + c + 1])
    for r = c + 1, 3 do if abs(a[r * 4 + c + 1]) > best then piv, best = r, abs(a[r * 4 + c + 1]) end end
    if best < 1e-12 then return nil end
    if piv ~= c then for k = 1, 4 do a[c * 4 + k], a[piv * 4 + k] = a[piv * 4 + k], a[c * 4 + k]; inv[c * 4 + k], inv[piv * 4 + k] = inv[piv * 4 + k], inv[c * 4 + k] end end
    local d = a[c * 4 + c + 1]
    for k = 1, 4 do a[c * 4 + k] = a[c * 4 + k] / d; inv[c * 4 + k] = inv[c * 4 + k] / d end
    for r = 0, 3 do
      if r ~= c then
        local fct = a[r * 4 + c + 1]
        if fct ~= 0 then for k = 1, 4 do a[r * 4 + k] = a[r * 4 + k] - fct * a[c * 4 + k]; inv[r * 4 + k] = inv[r * 4 + k] - fct * inv[c * 4 + k] end end
      end
    end
  end
  return inv
end
M.inv4 = inv4
-- the ray under a screen point -> ox, oy, oz, dx, dy, dz (road-local, y above the datum) | nil
function M.ray(sx, sy)
  local vp = OP().vp
  local f = M.f
  if not (vp and f) then return nil end
  if M._invOf ~= vp then M._inv, M._invOf = inv4(vp), vp end
  local iv = M._inv
  if not iv then return nil end
  local L = f:layout()
  local nx = (sx - L.view.x) / L.view.w * 2 - 1
  local ny = 1 - (sy - L.view.y) / L.view.h * 2
  local function un(nz)
    local x = iv[1] * nx + iv[2] * ny + iv[3] * nz + iv[4]
    local y = iv[5] * nx + iv[6] * ny + iv[7] * nz + iv[8]
    local z = iv[9] * nx + iv[10] * ny + iv[11] * nz + iv[12]
    local w = iv[13] * nx + iv[14] * ny + iv[15] * nz + iv[16]
    return x / w, y / w, z / w
  end
  local ax, ay, az = un(-1)
  local bx, by, bz = un(1)
  local fr = M.st.frame
  local lax, laz = fr:toLocal(ax, az)
  local lbx, lbz = fr:toLocal(bx, bz)
  local dx, dy, dz = lbx - lax, by - ay, lbz - laz
  local l = sqrt(dx * dx + dy * dy + dz * dz)
  if l < 1e-9 then return nil end
  return lax, ay - M.datum, laz, dx / l, dy / l, dz / l
end
-- road-local point -> screen
function M.proj(x, y, z) local wx, wy, wz = M.worldOf(x, y, z); return OP().project(M.f, wx, wy, wz) end

-- ---- the palette ---------------------------------------------------------------------------------------------------------
function M.items(cat)
  local name = D.CATS[cat or M.cat]
  local out = {}
  if name == "KITS" then
    for _, bd in ipairs(D.BUILDS) do
      local n = M.o.kits[bd.id] or 0
      if not bd.editor and bd.id ~= "claim" and n > 0 then out[#out + 1] = { b = bd.id, name = bd.name, kit = n } end
    end
  elseif name == "BUILDERS" then
    for _, s in ipairs(D.BUILDERS.roof.styles) do out[#out + 1] = { builder = "roof", style = s, name = s:upper() .. " ROOF (over the selection)" } end
    out[#out + 1] = { builder = "arc", name = "ARC WALL (curved)" }
  else
    for _, bd in ipairs(D.BUILDS) do if bd.editor and bd.cat == name and not (bd.tier14 and M.o and not require("src.colosseum.plus.outpost.OutpostData14").open(M.o, bd.id)) then out[#out + 1] = { b = bd.id, name = bd.info14 and (bd.name .. " - " .. bd.info14) or bd.name } end end -- build14: WARP DOOR tiers open by builder level (OutpostData14.open), their max room on the card
    for _, pr in ipairs(D.PRESETS) do if pr.cat == name then out[#out + 1] = { b = pr.b, name = pr.name, preset = pr } end end
  end
  return out
end
function M.current()
  local l = M.items()
  M.item = max(1, min(#l, M.item))
  return l[M.item]
end
function M.pickItem(i)
  M.item = i
  M.bpPlace = nil -- build4: a palette piece replaces a blueprint in hand
  local it = M.current()
  if it and it.preset then M.gt.sx, M.gt.sy, M.gt.sz = it.preset.sx or 1, it.preset.sy or 1, it.preset.sz or 1
  elseif it and it.b then M.gt.sx, M.gt.sy, M.gt.sz = 1, 1, 1 end
  M.mode = "place"
end

-- the palette as a card grid (outpost/OutpostCards; compact: chips over two columns of cards)
function M.palette()
  if M.palGrid then return M.palGrid end
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  local chips = {}
  for i, n in ipairs(D.CATS) do chips[i] = { id = i, label = n } end
  M.palGrid = Cards.new({ id = "palette", compact = true, chips = chips, items = function(chip)
    local out = {}
    for i, it in ipairs(M.items(chip)) do
      local card = { title = it.name, badge = it.kit and ("x" .. it.kit) or nil, info = {} }
      do local P2 = package.loaded["src.colosseum.plus.outpost.OutpostPad2"]; if P2 then card.star = P2.starOf(M, it) end end -- opad2: a favourite's star
      if it.b then
        local bd = D.BUILD[it.b]
        card.ref, card.scale = bd.cardRef or bd.piece, bd.scale or 1 -- (build4: the door's card shows frame and leaf)
        local p = { b = it.b, x = 0, z = 0 }
        if it.preset then E.setT(p, { sx = it.preset.sx or 1, sy = it.preset.sy or 1, sz = it.preset.sz or 1, y = 0 }) end
        local keys = {}
        local cost = E.cost(p)
        for k in pairs(cost) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do card.info[#card.info + 1] = { kind = "cost", id = k:sub(1, 2) == "b:" and "token" or k, n = cost[k], have = S.count(M.o, k) } end
        do local St1 = require("src.colosseum.plus.outpost.OutpostStation1"); local need = St1.need(M.base, bd) -- cpopux1: the station gate on the card
          if need then card.dim = true; card.info[#card.info + 1] = { kind = "text", text = St1.label(need), col = { 1, 0.45, 0.35, 1 } }; card.detail = { St1.label(need) .. ": craft one by hand (CRAFT tab) and place it in this outpost." } end end
      else
        card.icon = it.builder == "arc" and "ARC" or "ROOF"
        card.ref = it.builder == "arc" and "outbuild3.wall_stone" or "outbuild3.roof_panel"
        card.scale = 0.6
      end
      card.action = { label = "PLACE", ok = true, fn = function() M.cat = chip; M.pickItem(i) end }
      out[#out + 1] = card
    end
    return out
  end })
  return M.palGrid
end

-- ---- cutaway: the levels above the active one hidden in the editor (and kept out of the chunk bakes) -------------------------
function M.applyCut(force)
  local O = OP()
  local want = M.on and M.ed and (E.levelY(M.base, M.ed.level) + E.levelDef(M.base, M.ed.level) + 0.5) or nil
  if want == M.cutLevel and not force then return end
  M.cutLevel = want
  local CH = require("src.colosseum.plus.outpost.OutpostChunks")
  for _, rec in pairs(O.pieces) do
    local cut = want ~= nil and rec.p.dy ~= nil and rec.p.dy >= want
    if (rec.cut or false) ~= cut then
      rec.cut = cut or nil
      if rec.actor then rec.actor.hidden = cut and "cut" or nil end
      CH.markAt(rec.p.x, rec.p.z)
    end
  end
end

-- ---- the ghost (PLACE mode) ----------------------------------------------------------------------------------------------
function M.cursorHit(sx, sy)
  local ox, oy, oz, dx, dy, dz = M.ray(sx, sy)
  if not ox then return nil end
  local ed = M.ed
  local ly = E.levelY(M.base, ed.level)
  local px, pz, tp = E.rayPlane(ox, oy, oz, dx, dy, dz, ly)
  local hit = E.pick(M.base, ox, oy, oz, dx, dy, dz, M.skipCut())
  local plane = px and { x = px, y = ly, z = pz, nx = 0, ny = 1, nz = 0, plane = true } or nil
  local it = M.current()
  local bd = it and it.b and D.BUILD[it.b]
  -- a wall face takes only the pieces made to hang on one (windows, doors, shelves, flower boxes, awnings); walls, floors,
  -- stairs ... go to the level plane through it
  if hit and math.abs(hit.ny or 0) < 0.25 and not (bd and bd.attach and M.ed.attach) then hit = nil end
  if isDown("lalt", "ralt") or M.planeOnly then hit = nil end -- ALT held: on the level plane, through the pieces
  if hit and (not tp or hit.t < tp) then return hit end
  return plane
end
function M.skipCut()
  local now = love.timer.getTime()
  if M._skipT == now and M._skip then return M._skip end
  local skip = {}
  for n, rec in pairs(OP().pieces) do if rec.cut then skip[n] = true end end
  M._skip, M._skipT = skip, now
  return skip
end

function M.ghostFor(hit, it)
  local ed = M.ed
  local bd = D.BUILD[it.b]
  local t = { rx = M.gt.rx, ry = M.gt.ry, rz = M.gt.rz, sx = M.gt.sx, sy = M.gt.sy, sz = M.gt.sz }
  local L = ed.level
  local lh, _ = E.levelDef(M.base, L)
  local _, ltNext = E.levelDef(M.base, L + 1)
  if bd.editor and bd.layer == "wall" and not (it.preset and it.preset.sy) and bd.h >= 20 then t.sy = lh / bd.h end -- (walls fill the storey)
  if hit.plane or (hit.ny or 0) > 0.92 then
    local x, z = E.snapXZ(ed, hit.x, hit.z)
    t.x, t.z, t.y = x, z, hit.y
    if hit.plane and bd.id == "m_ceiling" then t.y = hit.y - bd.h * t.sy end -- (an upper floor / the floor over a basement: its top on the level)
  elseif ed.attach then
    local a = E.attach(hit, bd, t)
    for k, v in pairs(a) do t[k] = v end
  else
    local x, z = E.snapXZ(ed, hit.x, hit.z)
    t.x, t.z, t.y = x, z, hit.y
  end
  local g = { n = -1, b = it.b, x = t.x, z = t.z }
  E.setT(g, t)
  local skip = {}
  E.magnet(ed, g, skip)
  local ok, why = E.check(ed, g)
  if not ok and why == "dig" and bd.layer == "floor" and E.T(g).y < -1.5 then ok, why = true, nil end -- (a basement floor digs its own cells)
  return g, ok, why
end

function M.updateGhost(sx, sy)
  M.ghost, M.plan = nil, nil
  if M.bpPlace and M.mode == "place" then return require("src.colosseum.plus.outpost.OutpostEditorPanel").updateGhost(M, sx, sy) end -- build4: a blueprint follows the cursor
  local it = M.current()
  if M.mode ~= "place" or not it then return end
  local hit = M.cursorHit(sx, sy)
  if hit then M.cursor = { x = hit.x, y = hit.y, z = hit.z } end
  if it.builder == "roof" then
    if #M.ed.sel > 0 then
      local spec = {}
      for k, v in pairs(M.ed.roof) do spec[k] = v end
      spec.style = it.style
      M.plan = { list = E.roofOver(M.ed, M.ed.sel, spec), name = it.style:upper() .. " ROOF", ok = true }
    end
    return
  elseif it.builder == "arc" then
    if hit then
      local x, z = E.snapXZ(M.ed, hit.x, hit.z)
      local spec = {}
      for k, v in pairs(M.ed.arc) do spec[k] = v end
      spec.start = M.gt.ry
      spec.sy = E.levelDef(M.base, M.ed.level) / 26
      M.plan = { list = E.arcPlan(x, z, E.levelY(M.base, M.ed.level), spec), name = "ARC WALL", ok = true }
    end
    return
  end
  if not hit then return end
  local g, ok, why = M.ghostFor(hit, it)
  M.ghost = { p = g, ok = ok, why = why }
end

function M.placeGhost(f)
  local it = M.current()
  if M.plan and M.plan.bp then -- build4: stamp the blueprint (one command, one group); stays in hand for the next
    if M.plan.ok == false then M.result(f, false, M.plan.why); return false end
    local ok, w = E.build(M.ed, M.plan.list, M.plan.name)
    if M.result(f, ok, w, M.plan.name .. ": " .. #M.plan.list .. " PIECES") then
      M.stats.placed = M.stats.placed + #M.plan.list
      local Pn = require("src.colosseum.plus.outpost.OutpostEditorPanel"); Pn.stats.bpPlaced = Pn.stats.bpPlaced + 1
      local Lb = require("src.colosseum.plus.outpost.OutpostLibrary"); Lb.stats.placed = Lb.stats.placed + 1
      pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").event(M.o, "place", "any", #M.plan.list) end)
      if M.bpPlace then M.bpPlace.key = nil end
      pcall(function() require("src.colosseum.plus.outpost.OutpostMade1").push("built", M.plan.name, E.last and E.last.need or {}, { n = #M.plan.list, sound = false }) end) -- cpopux1: the BUILT! toast
    end
    return ok
  end
  if M.plan then
    local ok, w = E.build(M.ed, M.plan.list, M.plan.name)
    if M.result(f, ok, w, M.plan.name .. ": " .. #M.plan.list .. " PIECES") then M.stats.placed = M.stats.placed + #M.plan.list
      pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").event(M.o, "place", "any", #M.plan.list) end) -- obxp1: the wall / roof / floor builders count for OUTPOST BUILDER and XP as single pieces and blueprints do
      pcall(function() require("src.colosseum.plus.outpost.OutpostMade1").push("built", M.plan.name, E.last and E.last.need or {}, { n = #M.plan.list, sound = false }) end) end -- cpopux1: the BUILT! toast
    if ok and it and it.builder == "roof" then M.mode = "select" end
    return ok
  end
  local G = M.ghost
  if not G then return false end
  if not G.ok then M.result(f, false, G.why); return false end
  local t = E.T(G.p)
  local ok, w = E.place(M.ed, G.p.b, t, (G.p.mat or G.p.col or G.p.mx) and G.p or nil) -- opad2: SAME PIECE keeps the colour / mirror
  if M.result(f, ok, w) then
    M.stats.placed = M.stats.placed + 1
    pcall(function() local P = require("src.colosseum.plus.outpost.OutpostProgress"); P.event(M.o, "place", G.p.b, 1); P.event(M.o, "place", "any", 1) end)
    local rec = OP().pieces[w.n]
    if rec and rec.x then OP().burst(rec.x, rec.y + 2, rec.z, { 0.8, 0.7, 0.55 }, 8, 30) end
    pcall(function() local bd = D.BUILD[G.p.b]; require("src.colosseum.plus.outpost.OutpostMade1").push("built", bd and bd.name or G.p.b, E.last and E.last.need or {}, { ref = bd and (bd.cardRef or bd.piece), scale = bd and bd.scale or 1, sound = false }) end) -- cpopux1: the BUILT! toast (the piece, what it took)
  end
  return ok
end

-- ---- selection / picking ------------------------------------------------------------------------------------------------
function M.pickAt(sx, sy)
  local ox, oy, oz, dx, dy, dz = M.ray(sx, sy)
  if not ox then return nil end
  local h = E.pick(M.base, ox, oy, oz, dx, dy, dz, M.skipCut())
  return h and h.n, h
end
function M.selectAt(f, sx, sy)
  local n = M.pickAt(sx, sy)
  M.stats.picks = M.stats.picks + 1
  if not n then if not (shift() or ctrl()) then M.ed.sel = {} end; return nil end
  E.select(M.ed, n, ctrl() and "toggle" or (shift() and "add" or "set"))
  sound(f, 0x44)
  return n
end
function M.selectBox(x0, y0, x1, y1)
  if not (shift() or ctrl()) then M.ed.sel = {} end
  local ax, ay, bx, by = min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)
  for _, p in ipairs(M.base.pieces) do
    local rec = OP().pieces[p.n]
    if p.b ~= "claim" and not (rec and rec.cut) then
      local c = E.obb(p)
      local sx, sy = M.proj(c.x, c.y, c.z)
      if sx and sx >= ax and sx <= bx and sy >= ay and sy <= by and not E.isSel(M.ed, p.n) then M.ed.sel[#M.ed.sel + 1] = p.n end
    end
  end
end

-- ---- the gizmo ------------------------------------------------------------------------------------------------------------
M.AX = { x = { 1, 0, 0, { 1, 0.3, 0.3 } }, y = { 0, 1, 0, { 0.35, 1, 0.4 } }, z = { 0, 0, 1, { 0.35, 0.6, 1 } } }
-- the selection's centre and box, cached until the selection or the pieces change (500-piece selections: once a frame at most)
function M.selBox()
  local ed = M.ed
  local key = #ed.sel .. ":" .. (ed.sel[1] or 0) .. ":" .. (ed.sel[#ed.sel] or 0) .. ":" .. E.stats.commands .. ":" .. E.stats.undos .. ":" .. E.stats.redos
  if M._selKey ~= key then
    local x, y, z, b = E.centre(M.base, ed.sel)
    M._sel, M._selKey = { x, y, z, b }, key
  end
  return M._sel[1], M._sel[2], M._sel[3], M._sel[4]
end
function M.pivot()
  if #M.ed.sel == 0 then return nil end
  local x, y, z = M.selBox()
  return x, y, z
end
function M.gizmoLen() return M.cam.dist * 0.16 end
-- the gizmo's handles as screen polylines: { axis, kind, pts = { x1, y1, x2, y2, ... } }
function M.handles()
  local px, py, pz = M.pivot()
  if not px then return {} end
  local len = M.gizmoLen()
  local out = {}
  for _, a in ipairs({ "x", "y", "z" }) do
    local ax = M.AX[a]
    if M.gizmo == "rotate" then
      local pts = {}
      for i = 0, 48 do
        local t = i / 48 * math.pi * 2
        local u, v = cos(t) * len, sin(t) * len
        local x, y, z
        if a == "x" then x, y, z = px, py + u, pz + v elseif a == "y" then x, y, z = px + u, py, pz + v else x, y, z = px + u, py + v, pz end
        local sx, sy = M.proj(x, y, z)
        if sx then pts[#pts + 1] = sx; pts[#pts + 1] = sy end
      end
      out[#out + 1] = { axis = a, kind = "ring", pts = pts, col = ax[4] }
    else
      local s0x, s0y = M.proj(px, py, pz)
      local s1x, s1y = M.proj(px + ax[1] * len, py + ax[2] * len, pz + ax[3] * len)
      if s0x and s1x then out[#out + 1] = { axis = a, kind = M.gizmo == "scale" and "box" or "arrow", pts = { s0x, s0y, s1x, s1y }, col = ax[4] } end
    end
  end
  if M.gizmo == "scale" then local sx, sy = M.proj(px, py, pz); if sx then out[#out + 1] = { axis = "all", kind = "centre", pts = { sx - 7, sy, sx + 7, sy }, col = { 1, 1, 1 } } end end
  return out
end
local function segDist(px, py, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local l2 = dx * dx + dy * dy
  local t = l2 > 0 and max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / l2)) or 0
  return sqrt((px - ax - dx * t) ^ 2 + (py - ay - dy * t) ^ 2)
end
function M.handleAt(sx, sy)
  local best, bd
  for _, h in ipairs(M.handles()) do
    for i = 1, #h.pts - 3, 2 do
      local d = segDist(sx, sy, h.pts[i], h.pts[i + 1], h.pts[i + 2], h.pts[i + 3])
      if h.kind == "centre" then d = sqrt((sx - h.pts[1] - 7) ^ 2 + (sy - h.pts[2]) ^ 2) - 4 end
      if d < 10 and (not bd or d < bd) then best, bd = h, d end
    end
  end
  return best
end

-- the drag's pending transform -> fn(t) for OutpostEdit.transform, a label
function M.dragFn(dr, sx, sy)
  local h = dr.h
  local ed = M.ed
  local len = M.gizmoLen()
  if dr.kind == "plane" then
    local ox, oy, oz, dx, dy, dz = M.ray(sx, sy)
    if not ox then return nil end
    local x, z = E.rayPlane(ox, oy, oz, dx, dy, dz, dr.py)
    if not x then return nil end
    local mx, mz = x - dr.hx, z - dr.hz
    if ed.gridOn then mx, mz = floor(mx / ed.grid + 0.5) * ed.grid, floor(mz / ed.grid + 0.5) * ed.grid end
    return { move = { mx, 0, mz } }, ("MOVE %.1f, %.1f"):format(mx, mz)
  end
  local a = h.axis
  if M.gizmo == "rotate" then
    local cx, cy = M.proj(dr.px, dr.py, dr.pz)
    if not cx then return nil end
    local a0 = atan2(dr.y0 - cy, dr.x0 - cx)
    local a1 = atan2(sy - cy, sx - cx)
    local d = deg(a1 - a0)
    while d > 180 do d = d - 360 end
    while d < -180 do d = d + 360 end
    -- the ring's sense as seen: flip when its axis points at the camera
    local ax = M.AX[a]
    local e = M.eye
    if e then
      local ex, ey, ez = e[1], e[2], e[3]
      local wx, wy, wz = M.worldOf(dr.px, dr.py, dr.pz)
      local lx, lz = M.st.frame:toLocal(ex, ez)
      local vx, vy, vz = lx - dr.px, ey - wy, lz - dr.pz
      if vx * ax[1] + vy * ax[2] + vz * ax[3] > 0 then d = -d end
    end
    d = -d
    if ed.angleOn then d = floor(d / ed.angle + 0.5) * ed.angle end
    return { rot = { a, d } }, ("ROTATE %s %.1f"):format(a:upper(), d)
  end
  local s0x, s0y = M.proj(dr.px, dr.py, dr.pz)
  if not s0x then return nil end
  if a == "all" then
    local k = max(0.1, sqrt((sx - s0x) ^ 2 + (sy - s0y) ^ 2) / max(4, sqrt((dr.x0 - s0x) ^ 2 + (dr.y0 - s0y) ^ 2)))
    k = floor(k * 20 + 0.5) / 20
    return { scale = { nil, k } }, ("SCALE x%.2f"):format(k)
  end
  local ax = M.AX[a]
  local s1x, s1y = M.proj(dr.px + ax[1] * len, dr.py + ax[2] * len, dr.pz + ax[3] * len)
  if not s1x then return nil end
  local vx, vy = s1x - s0x, s1y - s0y
  local l2 = max(1, vx * vx + vy * vy)
  local off = ((sx - dr.x0) * vx + (sy - dr.y0) * vy) / l2 * len
  if M.gizmo == "scale" then
    local k = max(0.1, 1 + off / max(4, len))
    k = floor(k * 20 + 0.5) / 20
    return { scale = { a, k } }, ("SCALE %s x%.2f"):format(a:upper(), k)
  end
  if ed.gridOn then off = floor(off / ed.grid + 0.5) * ed.grid end
  return { move = { ax[1] * off, ax[2] * off, ax[3] * off } }, ("MOVE %s %.1f"):format(a:upper(), off)
end
-- commit a drag's result
function M.commitDrag(f, r)
  if not r then return end
  local ed, ns = M.ed, M.ed.sel
  local ok, w
  if r.move then
    if abs(r.move[1]) + abs(r.move[2]) + abs(r.move[3]) < 1e-3 then return end
    ok, w = E.moveBy(ed, ns, r.move[1], r.move[2], r.move[3])
  elseif r.rot then
    if abs(r.rot[2]) < 1e-3 then return end
    ok, w = E.rotateBy(ed, ns, r.rot[1], r.rot[2])
  elseif r.scale then
    if abs(r.scale[2] - 1) < 1e-3 then return end
    ok, w = E.scaleBy(ed, ns, r.scale[1], r.scale[2])
  end
  M.result(f, ok, w)
  M.stats.drags = M.stats.drags + 1
end
-- the selection's pieces as they would be after a pending drag (the preview ghosts)
function M.previewOf(r)
  if not r then return nil end
  local out = {}
  local ed = M.ed
  local px, py, pz = E.centre(M.base, ed.sel)
  local A = r.rot and E.axisRot(r.rot[1], r.rot[2])
  local cx, cy, cz, b = E.centre(M.base, ed.sel)
  for _, n in ipairs(ed.sel) do
    local p = E.pieceAt(M.base, n)
    if p then
      local t = E.T(p)
      if r.move then t.x, t.y, t.z = t.x + r.move[1], t.y + r.move[2], t.z + r.move[3]
      elseif A then
        local R = E.mul3(A, E.rot(t.rx, t.ry, t.rz))
        t.rx, t.ry, t.rz = E.euler(R)
        if #ed.sel > 1 then local x, y, z = E.apply3(A, t.x - px, t.y - py, t.z - pz); t.x, t.y, t.z = px + x, py + y, pz + z end
      elseif r.scale then
        local a, k = r.scale[1], r.scale[2]
        if a == "x" or not a then t.sx = t.sx * k end
        if a == "y" or not a then t.sy = t.sy * k end
        if a == "z" or not a then t.sz = t.sz * k end
        if #ed.sel > 1 then
          if a == "x" or not a then t.x = cx + (t.x - cx) * k end
          if a == "z" or not a then t.z = cz + (t.z - cz) * k end
        end
      end
      local q = { n = n, b = p.b, x = t.x, z = t.z }
      E.setT(q, t)
      out[#out + 1] = q
    end
  end
  return out
end

-- ---- commands from buttons / keys / the radial ----------------------------------------------------------------------------
function M.cmd(f, id, arg)
  local ed = M.ed
  local ok, w
  M.stats.keys = M.stats.keys + 1
  if type(id) == "string" and id:sub(1, 3) == "bp_" then return require("src.colosseum.plus.outpost.OutpostEditorPanel").cmd(M, f, id, arg) end -- build4: blueprints, the panel's sections
  if id == "undo" then ok, w = E.undo(ed); return M.result(f, ok, w, ok and ("UNDO " .. w.name))
  elseif id == "redo" then ok, w = E.redo(ed); return M.result(f, ok, w, ok and ("REDO " .. w.name))
  elseif id == "delete" then ok, w = E.delete(ed); return M.result(f, ok, w, "DELETED")
  elseif id == "copy" then local c = E.copySel(ed); return M.result(f, c ~= nil, "none", c and ("COPIED " .. #c.pieces))
  elseif id == "paste" then
    local c = M.cursor
    ok, w = E.paste(ed, nil, c.x, E.levelY(M.base, ed.level), c.z, 0)
    if ok then M.mode = "select" end
    return M.result(f, ok, w, ok and ("PASTED " .. #w))
  elseif id == "dup" then ok, w = E.duplicate(ed); return M.result(f, ok, w, "DUPLICATED")
  elseif id == "mirror" then ok, w = E.mirror(ed, nil, arg or "x", M.mirrorCopy); M.mirrorCopy = nil; return M.result(f, ok, w, "MIRRORED " .. (arg or "x"):upper())
  elseif id == "group" then ok, w = E.group(ed); return M.result(f, ok, w, "GROUPED")
  elseif id == "ungroup" then ok, w = E.ungroup(ed); return M.result(f, ok, w, "UNGROUPED")
  elseif id == "turn" or id == "tilt" or id == "roll" then
    local axis = id == "turn" and "y" or (id == "tilt" and "x" or "z")
    local d = (arg or 1) * (ed.angleOn and ed.angle or 15)
    if M.mode == "place" or #ed.sel == 0 then
      local k = "r" .. axis
      M.gt[k] = ((M.gt[k] or 0) + d) % 360
      M.say(("%s %.1f"):format(k:upper(), M.gt[k]))
      return true
    end
    ok, w = E.rotateBy(ed, ed.sel, axis, d); return M.result(f, ok, w)
  elseif id == "nudge" then
    if #ed.sel == 0 then return false end
    local fx, fz, rx, rz = M.camAxes()
    local g = ed.gridOn and ed.grid or 1
    local ax, az = arg[1], arg[2]
    -- along the camera's nearest ground axis
    local dx, dz = rx * ax + fx * az, rz * ax + fz * az
    if abs(dx) > abs(dz) then dx, dz = (dx > 0 and g or -g), 0 else dx, dz = 0, (dz > 0 and g or -g) end
    ok, w = E.moveBy(ed, ed.sel, dx, arg[3] and arg[3] * g or 0, dz); return M.result(f, ok, w)
  elseif id == "level" then
    ed.level = max(D.LEVEL.min, min(D.LEVEL.max, ed.level + arg))
    M.cam.y = E.levelY(M.base, ed.level) + 8
    M.applyCut()
    M.say(("LEVEL %d (floor at %d u, ceiling %d u)"):format(ed.level, E.levelY(M.base, ed.level), E.levelDef(M.base, ed.level)))
    return true
  elseif id == "mode" then
    M.mode = arg or (M.mode == "place" and "select" or "place")
    if M.mode ~= "place" then M.bpPlace = nil end -- build4
    if M.mode == "dig" and ed.level >= 0 then M.cmd(f, "level", -1 - ed.level) end
    M.say("MODE: " .. M.mode:upper()); return true
  elseif id == "gizmo" then M.gizmo = arg; M.mode = "select"; M.say("GIZMO: " .. arg:upper()); return true
  elseif id == "grid" then ed.gridOn = not ed.gridOn; M.say("GRID " .. (ed.gridOn and ("ON " .. ed.grid) or "OFF (FREE)")); return true
  elseif id == "gridStep" then ed.grid = E.stepIn(E.GRIDS, ed.grid, arg); ed.gridOn = true; M.say("GRID " .. ed.grid); return true
  elseif id == "angle" then ed.angleOn = not ed.angleOn; M.say("ANGLE SNAP " .. (ed.angleOn and ed.angle or "OFF")); return true
  elseif id == "angleStep" then ed.angle = E.stepIn(E.ANGLES, ed.angle, arg); ed.angleOn = true; M.say("ANGLE " .. ed.angle); return true
  elseif id == "magnet" then ed.magnet = not ed.magnet; M.say("MAGNET " .. (ed.magnet and "ON" or "OFF")); return true
  elseif id == "attach" then ed.attach = not ed.attach; M.say("SURFACE ATTACH " .. (ed.attach and "ON" or "OFF")); return true
  elseif id == "top" then M.cam.top = not M.cam.top; M.say(M.cam.top and "TOP VIEW" or "ORBIT VIEW"); return true
  elseif id == "home" then M.cam.x, M.cam.z = M.base.x, M.base.z; M.cam.dist = 260; return true
  elseif id == "selectAll" then E.selectAll(ed, ed.level); M.mode = "select"; M.say(#ed.sel .. " SELECTED (LEVEL " .. ed.level .. ")"); return true
  elseif id == "align" then ok, w = E.align(ed, ed.sel, arg[1], arg[2]); return M.result(f, ok, w, "ALIGNED " .. arg[1]:upper() .. " " .. arg[2]:upper())
  elseif id == "levelH" or id == "levelT" then
    local h, t = E.levelDef(M.base, ed.level)
    local _, tn = E.levelDef(M.base, ed.level + 1)
    if id == "levelH" then ok, w = E.setLevel(ed, ed.level, h + arg, nil) else ok, w = E.setLevel(ed, ed.level, nil, tn + arg) end
    return M.result(f, ok, w, ok and w.name)
  elseif id == "roof" then
    local R = ed.roof
    if arg == "style" then local s = D.BUILDERS.roof.styles; local ix = 1; for i, v in ipairs(s) do if v == R.style then ix = i end end; R.style = s[ix % #s + 1]
    elseif arg == "axis" then R.axis = (R.axis == "auto" and "x") or (R.axis == "x" and "z") or "auto"
    else local k, d = arg[1], arg[2]; local lim = D.BUILDERS.roof; R[k] = max(k == "over" and 0 or (lim[k .. "Min"] or 1), min(lim[k .. "Max"] or 99, R[k] + d)) end
    return true
  elseif id == "arc" then
    local A, lim = ed.arc, D.BUILDERS.arc
    local k, d = arg[1], arg[2]
    A[k] = max(lim[k .. "Min"] or 1, min(lim[k .. "Max"] or 99, A[k] + d))
    return true
  elseif id == "levelBuilding" then -- obuild3: one level for a building whose pieces stand unevenly (outpost/OutpostLevel3), one undo step
    local c, O = M.cursor or {}, OP()
    local function land(x, z) local wx, wz = M.st.frame:toWorld(x, z); local y = M.st.coll:sample(wx, wz); return y and y - M.datum end
    local function top(p) local r = O.pieces[p.n]; local m = r and r.actor and r.actor.m; local b = m and ((m.piece and m.piece.info and m.piece.info.bmax) or (m.rec and m.rec.bmax)); return b and tonumber(b[2]) or nil end
    ok, w = require("src.colosseum.plus.outpost.OutpostLevel3").run(ed, { lift = O.liftAt, land = land, top = top, x = c.x, z = c.z })
    return M.result(f, ok, w, ok and ("LEVELLED: %d PIECE%s MOVED (UNDO PUTS THEM BACK)"):format(w, w == 1 and "" or "S"))
  elseif id == "build" then return M.placeGhost(f)
  elseif id == "exit" then M.close(); return true
  end
  return false
end

-- ---- numeric fields -------------------------------------------------------------------------------------------------------
M.FIELDS = { "x", "y", "z", "rx", "ry", "rz", "sx", "sy", "sz" }
-- the value shown in a field (x / z relative to the plot's centre)
function M.fieldValue(k)
  local ed = M.ed
  if #ed.sel == 0 or M.mode == "place" then
    if k == "x" then return M.cursor.x - M.base.x elseif k == "z" then return M.cursor.z - M.base.z elseif k == "y" then return M.cursor.y end
    return M.gt[k] or 0
  end
  if k == "x" or k == "y" or k == "z" then
    local cx, cy, cz, b = M.selBox()
    if k == "x" then return cx - M.base.x elseif k == "z" then return cz - M.base.z end
    return b[2]
  end
  local p = E.pieceAt(M.base, ed.sel[1])
  return p and E.T(p)[k] or 0
end
function M.commitField(f)
  local F = M.field
  M.field = nil
  if not F then return end
  local v = tonumber(F.text)
  if not v then M.say("NOT A NUMBER"); sound(f, 0x47); return end
  local ed = M.ed
  if #ed.sel == 0 or M.mode == "place" then
    if F.k == "x" then M.cursor.x = M.base.x + v elseif F.k == "z" then M.cursor.z = M.base.z + v elseif F.k == "y" then M.cursor.y = v
    else M.gt[F.k] = (F.k:sub(1, 1) == "s") and max(0.1, min(20, v)) or v end
    sound(f, 0x44)
    return
  end
  if F.k == "x" then v = v + M.base.x elseif F.k == "z" then v = v + M.base.z end
  local ok, w = E.setField(ed, ed.sel, F.k, v)
  M.result(f, ok, w, ok and ("SET " .. F.k:upper()))
end

-- ---- the RADIAL (pad / touch) ---------------------------------------------------------------------------------------------
M.SLICES = { { "PLACE", "mode", "place" }, { "SELECT", "mode", "select" }, { "GRAB", "grab" }, { "TURN", "turn", 1 }, { "COPY", "copy" }, { "PASTE", "paste" },
  { "MIRROR", "mirror", "x" }, { "DELETE", "delete" }, { "UNDO", "undo" }, { "REDO", "redo" }, { "LEVEL BUILDING", "levelBuilding" }, { "SEL BUILDING", "opad_building" }, -- obuild3: (these two were a second copy of TOOLS' LEVEL + / -, which the D-pad and the top bar have too)
  { "SAVE BP", "bp_save" }, { "BLUEPRINT", "bp_cycle" } } -- build4: save the selection as a blueprint; cycle the library and place
-- cpopux1 (user: "rework the build menu to be functional with a controller"): a second radial PAGE (LB / RB while the radial
-- is up) with what had no pad button: DIG mode, the levels, grid / angle snap / magnet / attach, top view, recentre, the
-- move / rotate / scale gizmos, the builders, the properties panel, EXIT
M.SLICES2 = { { "DIG", "mode", "dig" }, { "LEVEL +", "level", 1 }, { "LEVEL -", "level", -1 }, { "GRID", "grid" }, { "GRID +", "gridStep", 1 },
  { "GRID -", "gridStep", -1 }, { "ANGLE SNAP", "angle" }, { "MAGNET", "magnet" }, { "ATTACH", "attach" }, { "TOP VIEW", "top" },
  { "RECENTRE", "home" }, { "BIGGER", "size", 1 }, { "SMALLER", "size", -1 }, { "EXIT", "exit" } }
M.PAGES = { { "EDIT", "SLICES" }, { "TOOLS", "SLICES2" } }
function M.slices() return M[(M.PAGES[(M.radial and M.radial.page) or 1] or M.PAGES[1])[2]] end
function M.radialPage(d) if not M.radial then return end; M.radial.page = ((M.radial.page or 1) - 1 + d) % #M.PAGES + 1; M.radial.sel = 1 end
-- the pad palette: START focuses the palette (stick / D-pad pick a card, LB / RB the category, A takes it, B / START back)
function M.palSync()
  local pg = M.palGrid
  if not pg then return end
  if pg.chip ~= M.cat then M.cat, M.item = pg.chip, 1; pg.sel = 1 else M.item = pg.sel or 1 end
  M.pickItem(M.item)
end
function M.openRadial(via) M.radial = { sel = 1, via = via, t = 0, page = 1 }; M.stats.radial = M.stats.radial + 1 end -- cpopux1: + page
function M.radialPick(f, i)
  local s = M.slices()[i or (M.radial and M.radial.sel) or 1] -- cpopux1: the radial's current page
  M.radial = nil
  if not s then return end
  if s[2] == "size" then -- cpopux1: BIGGER / SMALLER (the pad's scale): the ghost's size, or the selection's
    local k = s[3] > 0 and 1.25 or 0.8
    if M.mode == "place" or #M.ed.sel == 0 then for _, a in ipairs({ "sx", "sy", "sz" }) do M.gt[a] = max(0.25, min(8, (M.gt[a] or 1) * k)) end; M.say(("SIZE x%.2f"):format(M.gt.sx)); return end
    local p = E.pieceAt(M.base, M.ed.sel[1])
    local t = p and E.T(p)
    if t then local ok, w = E.setField(M.ed, M.ed.sel, "sx", max(0.25, min(8, t.sx * k))); if ok then E.setField(M.ed, M.ed.sel, "sz", max(0.25, min(8, t.sz * k))) end; M.result(f, ok, w, ok and "RESIZED") end
    return
  end
  if s[2] == "grab" then
    if #M.ed.sel == 0 then M.say("SELECT SOMETHING TO GRAB"); return end
    local px, py, pz = M.pivot()
    M.grab = { px = px, py = py, pz = pz, cx = M.cam.x, cz = M.cam.z }
    M.say("GRAB: move the crosshair, A drops it")
    return
  end
  M.cmd(f, s[2], s[3])
end
function M.radialRects(L, sc)
  local cx, cy = L.view.x + L.view.w / 2, L.view.y + L.view.h / 2
  local R = min(L.view.w, L.view.h) * 0.3
  local out = {}
  local SL = M.slices() -- cpopux1: the current page
  if #SL > 14 then R = R * 1.08 end -- opad2: 15 slices (MORE has HELP): the two at the bottom keep apart
  for i = 1, #SL do
    local a = (i - 1) / #SL * math.pi * 2 - math.pi / 2
    local w, h = 92 * sc, 34 * sc
    out[i] = { cx + cos(a) * R - w / 2, cy + sin(a) * R - h / 2, w, h }
  end
  return out, cx, cy, R
end

-- ---- per-frame ------------------------------------------------------------------------------------------------------------
local function padAxes()
  local ok, js = pcall(love.joystick.getJoysticks)
  if not ok then return 0, 0, 0, 0, 0, 0 end
  for _, j in ipairs(js or {}) do
    if j:isGamepad() then
      local function ax(n) local v = j:getGamepadAxis(n) or 0; return abs(v) > 0.2 and v or 0 end
      return ax("leftx"), ax("lefty"), ax("rightx"), ax("righty"), ax("triggerleft"), ax("triggerright")
    end
  end
  return 0, 0, 0, 0, 0, 0
end

function M.tick(f, dt)
  if not M.on then return end
  local t0 = love.timer.getTime()
  if not (OP().st == M.st and M.f == f) then M.close(); return end
  if f.autoMove ~= M.lock then f.autoMove = M.lock end
  if rawget(f, "camera") ~= M.camera then M.origCam = rawget(f, "camera"); f.camera = M.camera end
  f._ownCam = true -- build4
  if M.msgT then M.msgT = M.msgT - dt; if M.msgT <= 0 then M.msgT, M.msgText = nil, nil end end
  local c = M.cam
  local still = (M.radial or M.palFocus or M.panFocus or (M.field and M.field.pad)) and true or false -- opad1: + the pad's PANEL focus / a field set by pad -- cpopux1 (user: "the radial menu when open still moves the camera"): the radial / the pad palette own the sticks, keys and drags; the camera holds
  do local P2 = package.loaded["src.colosseum.plus.outpost.OutpostPad2"]; if P2 and P2.help then still = true end end -- opad2: + the HELP sheet
  -- keyboard camera
  if not M.field and not still then
    if isDown("q") then c.yaw = c.yaw - dt * 1.8 end
    if isDown("e") then c.yaw = c.yaw + dt * 1.8 end
    local px, pz = 0, 0
    if isDown("w") then pz = pz + 1 end
    if isDown("s") then pz = pz - 1 end
    if isDown("a") then px = px - 1 end
    if isDown("d") then px = px + 1 end
    if not ctrl() and (px ~= 0 or pz ~= 0) then M.pan(px * dt * c.dist * 0.9, pz * dt * c.dist * 0.9) end
    if isDown("=", "kp+") then c.dist = c.dist * (1 - dt * 1.2) end
    if isDown("-", "kp-") then c.dist = c.dist * (1 + dt * 1.2) end
  end
  -- pad
  local lx, ly, rx, ry, tl, tr = padAxes()
  if not still then -- cpopux1
    if lx ~= 0 or ly ~= 0 then M.pad = true; M.pan(lx * dt * c.dist * 0.8, -ly * dt * c.dist * 0.8) end
    if rx ~= 0 or ry ~= 0 then M.pad = true; c.yaw = c.yaw + rx * dt * 2; c.pitch = c.pitch + ry * dt * 1.2 end
    do local P2 = package.loaded["src.colosseum.plus.outpost.OutpostPad2"]; if P2 and P2.ON then tl, tr = P2.zoom(M, tl, tr, dt) end end -- opad2: a trigger held for LB / RB / A / X / Y does not zoom
    if tl ~= 0 or tr ~= 0 then c.dist = c.dist * (1 + (tl - tr) * dt * 1.2) end
  else M.stats.stillFrames = (M.stats.stillFrames or 0) + 1 end
  if M.radial and (lx ~= 0 or ly ~= 0 or rx ~= 0 or ry ~= 0) then -- cpopux1: either stick points at a slice (was the left stick of a pad-opened radial only)
    local sx0, sy0 = lx, ly
    if abs(rx) + abs(ry) > abs(lx) + abs(ly) then sx0, sy0 = rx, ry end
    local n = #M.slices()
    local a = atan2(sy0, sx0) + math.pi / 2
    M.pad = true; M.radial.via = "pad"
    M.radial.sel = floor((a % (math.pi * 2)) / (math.pi * 2) * n + 0.5) % n + 1
  end
  if M.palFocus and not M.radial and (lx ~= 0 or ly ~= 0) then -- cpopux1: the left stick drives the palette's cards (repeat-limited)
    local now = love.timer.getTime()
    if now - (M.palStickT or 0) > 0.2 then M.palStickT = now; local pg = M.palette(); pg.chip, pg.sel = M.cat, M.item
      pcall(require("src.colosseum.plus.outpost.OutpostCards").stick, pg, f, abs(lx) > 0.5 and lx or 0, abs(ly) > 0.5 and ly or 0); M.palSync() end
  end
  c.pitch = max(0.15, min(1.45, c.pitch))
  c.dist = max(40, min(900, c.dist))
  -- the mouse: hover, right / middle drags (orbit / pan)
  local okM, mx, my = pcall(love.mouse.getPosition)
  if okM and mx then
    local m = M.mouse
    if m.px and (mx ~= m.px or my ~= m.py) then M.pad = false end
    local dx, dy = m.px and (mx - m.px) or 0, m.py and (my - m.py) or 0
    local okD2, r2 = pcall(love.mouse.isDown, 2)
    local okD3, r3 = pcall(love.mouse.isDown, 3)
    if still then -- cpopux1: no orbit / pan drags under the radial
    elseif okD3 and r3 or (okD2 and r2 and shift()) then M.pan(-dx * c.dist * 0.0025, dy * c.dist * 0.0025)
    elseif okD2 and r2 then c.yaw = c.yaw - dx * 0.008; c.pitch = c.pitch + dy * 0.006; if abs(dx) + abs(dy) > 0 then m.rdrag = (m.rdrag or 0) + abs(dx) + abs(dy) end end
    m.px, m.py, m.x, m.y = mx, my, mx, my
  end
  -- the cursor: the mouse, or the view's middle (pad / touch crosshair)
  local L = f:layout()
  local cx, cy = M.mouse.x or 0, M.mouse.y or 0
  if M.pad or M.touchMode then cx, cy = L.view.x + L.view.w / 2, L.view.y + L.view.h / 2 end
  M.cx, M.cy = cx, cy
  if M.grab then
    local ox, oy, oz, ddx, ddy, ddz = M.ray(cx, cy)
    local x, z -- opad1: was `local x, z = ox and E.rayPlane(...)` - `and` keeps ONE value, z was nil and the grab errored every frame (pad GRAB / pick up never moved anything)
    if ox then x, z = E.rayPlane(ox, oy, oz, ddx, ddy, ddz, M.grab.py) end
    if x then
      local mvx, mvz = x - M.grab.px, z - M.grab.pz
      if M.ed.gridOn then mvx, mvz = floor(mvx / M.ed.grid + 0.5) * M.ed.grid, floor(mvz / M.ed.grid + 0.5) * M.ed.grid end
      M.pv = { r = { move = { mvx, 0, mvz } } }
    end
  elseif M.drag and (M.drag.kind == "p2hold" or M.drag.kind == "pending") then M.pv = nil -- opad2: a finger's box / row (outpost/OutpostPad2); a press that is not a drag yet (it went to dragFn without a handle: the rest of this tick was lost to an error while a button / finger was down)
  elseif M.drag and M.drag.kind ~= "box" and M.drag.kind ~= "orbit" and M.drag.kind ~= "touch2" then
    local r, label = M.dragFn(M.drag, M.drag.sx or cx, M.drag.sy or cy)
    M.pv = r and { r = r, label = label } or nil
  elseif not (M.drag and M.drag.kind == "touch2") then M.pv = nil end
  M.frameN = (M.frameN or 0) + 1
  local movedP = (cx ~= M._hx or cy ~= M._hy) or M.frameN % 6 == 0
  M._hx, M._hy = cx, cy
  if movedP then
    M.hover = (M.mode == "select" and not M.drag and not M.overUi(cx, cy)) and M.pickAt(cx, cy) or nil
    M.hoverHandle = (M.mode == "select" and not M.drag) and M.handleAt(cx, cy) or nil
    if not M.overUi(cx, cy) or M.pad then M.updateGhost(cx, cy) else M.ghost, M.plan = nil, nil end
  end
  -- the chunk bakes catch up quickly in the editor (several a frame)
  -- build4: by TIME (the device budget x 2), not six cells a frame: one 500-piece edit no longer stalls a frame (102 ms)
  pcall(function() local CH = require("src.colosseum.plus.outpost.OutpostChunks"); CH.update(OP().pieces, CH.budget().bakeMs * 2) end)
  M.stats.frameMs = (love.timer.getTime() - t0) * 1000
end

function M.overUi(x, y)
  for _, h in ipairs(M.hits or {}) do if x >= h[1] and y >= h[2] and x <= h[1] + h[3] and y <= h[2] + h[4] then return h end end
  for _, r in ipairs(M.panels or {}) do if x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] then return { panel = true } end end
  return nil
end

-- ---- input ----------------------------------------------------------------------------------------------------------------
local NUMKEY = { ["0"] = "0", ["1"] = "1", ["2"] = "2", ["3"] = "3", ["4"] = "4", ["5"] = "5", ["6"] = "6", ["7"] = "7", ["8"] = "8", ["9"] = "9",
  ["kp0"] = "0", ["kp1"] = "1", ["kp2"] = "2", ["kp3"] = "3", ["kp4"] = "4", ["kp5"] = "5", ["kp6"] = "6", ["kp7"] = "7", ["kp8"] = "8", ["kp9"] = "9",
  ["."] = ".", ["kp."] = ".", ["-"] = "-", ["kp-"] = "-" }
function M.key(f, k)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.key(f, k) end end -- build5: the on-screen keyboard
  M.pad, M.touchMode = false, false
  M.palFocus = nil -- cpopux1: a key hands the palette back to the mouse
  if M.field and M.field.kind == "text" then -- build4: a blueprint's NAME (letters, digits, space)
    local F = M.field
    if #k == 1 and k:match("[%w]") and #F.text < 24 then F.text = F.text .. k:upper()
    elseif k == "space" and #F.text < 24 then F.text = F.text .. " "
    elseif k == "backspace" then F.text = F.text:sub(1, -2)
    elseif k == "return" or k == "kpenter" then M.bpName = (F.text ~= "") and F.text or nil; M.field = nil; M.say("NAME: " .. (M.bpName or "(AUTO)"))
    elseif k == "escape" then M.field = nil end
    return true
  end
  if M.field then
    local F = M.field
    if NUMKEY[k] then F.text = F.text .. NUMKEY[k]
    elseif k == "backspace" then F.text = F.text:sub(1, -2)
    elseif k == "return" or k == "kpenter" then M.commitField(f)
    elseif k == "tab" then
      M.commitField(f)
      local ix = 1; for i, v in ipairs(M.FIELDS) do if v == F.k then ix = i end end
      local nk = M.FIELDS[ix % #M.FIELDS + 1]
      M.field = { k = nk, text = "" }
    elseif k == "escape" then M.field = nil end
    return true
  end
  local ed = M.ed
  if ctrl() then
    -- build4: blueprints
    if k == "s" then M.cmd(f, shift() and "bp_saveBuilding" or "bp_save"); return true
    elseif k == "d" and shift() then M.cmd(f, "bp_dupBuilding"); return true
    elseif k == "i" then M.cmd(f, "bp_import"); return true
    elseif k == "e" then M.cmd(f, "bp_export"); return true
    elseif k == "l" then M.cmd(f, "bp_cycle"); return true end
    if k == "z" then if shift() then M.cmd(f, "redo") else M.cmd(f, "undo") end
    elseif k == "y" then M.cmd(f, "redo")
    elseif k == "c" then M.cmd(f, "copy")
    elseif k == "v" then M.cmd(f, "paste")
    elseif k == "d" then M.cmd(f, "dup")
    elseif k == "g" then M.cmd(f, shift() and "ungroup" or "group")
    elseif k == "a" then M.cmd(f, "selectAll")
    elseif k == "m" then M.mirrorCopy = true; M.cmd(f, "mirror", shift() and "z" or "x") end
    return true
  end
  if M.bpPlace then -- build4: placing a blueprint
    if k == "r" then M.cmd(f, "bp_turn", shift() and -1 or 1); return true
    elseif k == "m" then M.cmd(f, "bp_mirror"); return true
    elseif k == "escape" then M.cmd(f, "bp_cancel"); return true
    elseif k == "tab" then M.cmd(f, "bp_cancel") end
  end
  if k == "escape" then
    if M.drag then M.drag = nil; M.pv = nil
    elseif M.grab then M.grab = nil; M.pv = nil
    elseif M.radial then M.radial = nil
    elseif #ed.sel > 0 then ed.sel = {}
    else M.close() end
  elseif k == "tab" then M.cmd(f, "mode")
  elseif k == "1" then M.cmd(f, "gizmo", "move") elseif k == "2" then M.cmd(f, "gizmo", "rotate") elseif k == "3" then M.cmd(f, "gizmo", "scale")
  elseif k == "x" then M.cmd(f, "mode", M.mode == "dig" and "place" or "dig")
  elseif k == "," then M.pickItem(max(1, M.item - 1)) elseif k == "." then M.pickItem(M.item + 1)
  elseif k == "[" then M.cmd(f, "gridStep", -1) elseif k == "]" then M.cmd(f, "gridStep", 1)
  elseif k == ";" then M.cmd(f, "angleStep", -1) elseif k == "'" then M.cmd(f, "angleStep", 1)
  elseif k == "g" then M.cmd(f, "grid") elseif k == "h" then M.cmd(f, "angle") elseif k == "k" then M.cmd(f, "magnet") elseif k == "j" then M.cmd(f, "attach")
  elseif k == "r" then M.cmd(f, "turn", shift() and -1 or 1) elseif k == "f" then M.cmd(f, "tilt", shift() and -1 or 1) elseif k == "c" then M.cmd(f, "roll", shift() and -1 or 1)
  elseif k == "t" then M.cmd(f, "top") elseif k == "home" then M.cmd(f, "home")
  elseif k == "pageup" then M.cmd(f, "level", 1) elseif k == "pagedown" then M.cmd(f, "level", -1)
  elseif k == "delete" or k == "backspace" then M.cmd(f, "delete")
  elseif k == "m" then M.cmd(f, "mirror", shift() and "z" or "x")
  elseif k == "b" then M.cmd(f, "build")
  elseif k == "left" then M.cmd(f, "nudge", { -1, 0 }) elseif k == "right" then M.cmd(f, "nudge", { 1, 0 })
  elseif k == "up" then M.cmd(f, "nudge", shift() and { 0, 0, 1 } or { 0, 1 }) elseif k == "down" then M.cmd(f, "nudge", shift() and { 0, 0, -1 } or { 0, -1 })
  elseif k == "return" or k == "space" or k == "kpenter" then
    if M.mode == "place" then M.placeGhost(f) elseif M.mode == "select" then M.selectAt(f, M.cx or 0, M.cy or 0) end
  end
  return true
end

function M.padPress(f, b)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.pad(f, b) end end -- build5
  M.pad, M.touchMode = true, false
  local ed = M.ed
  if M.radial then
    if b == "a" then M.radialPick(f) elseif b == "b" or b == "y" then M.radial = nil
    elseif b == "leftshoulder" or b == "dpleft" then M.radialPage(-1) elseif b == "rightshoulder" or b == "dpright" then M.radialPage(1) -- cpopux1: the radial's pages
    elseif b == "dpup" or b == "dpdown" then local n = #M.slices(); M.radial.sel = ((M.radial.sel or 1) - 1 + (b == "dpup" and -1 or 1)) % n + 1 end -- cpopux1: the D-pad steps round the ring
    return true
  end
  if M.palFocus then -- cpopux1: the PALETTE on a pad (START): D-pad / stick pick, LB / RB category, A take, B / START back
    local pg = M.palette(); pg.chip, pg.sel = M.cat, M.item
    local Cards = require("src.colosseum.plus.outpost.OutpostCards")
    if b == "b" or b == "start" or b == "y" then M.palFocus = nil; sound(f, 0x44); if b == "y" then M.openRadial("pad") end; return true end
    if b == "a" then M.palSync(); M.palFocus = nil; M.mode = "place"; sound(f, 0x44); local it = M.current(); M.say("IN HAND: " .. tostring(it and it.name or "-")); return true end
    if b == "dpleft" or b == "dpright" or b == "dpup" or b == "dpdown" or b == "leftshoulder" or b == "rightshoulder" then pcall(Cards.pad, pg, f, b); M.palSync(); return true end
    return true
  end
  if b == "y" then M.openRadial("pad"); return true end
  if b == "start" then M.palFocus = true; M.stats.palFocus = (M.stats.palFocus or 0) + 1; sound(f, 0x44); return true end -- cpopux1: START = the palette (was: next category)
  if (b == "dpleft" or b == "dpright") and M.mode == "select" and #ed.sel > 0 and not M.grab then M.cmd(f, "nudge", { b == "dpleft" and -1 or 1, 0 }); return true end -- cpopux1: a selection nudges left / right (camera-relative)
  if b == "x" and not M.bpPlace then M.cmd(f, "mode", (M.mode == "place" and "select") or (M.mode == "select" and "dig") or "place"); return true end -- cpopux1: X cycles PLACE -> SELECT -> DIG
  if M.bpPlace then -- build4: placing a blueprint by pad
    if b == "leftshoulder" then M.cmd(f, "bp_turn", -1); return true
    elseif b == "rightshoulder" then M.cmd(f, "bp_turn", 1); return true
    elseif b == "x" then M.cmd(f, "bp_mirror"); return true
    elseif b == "b" then M.cmd(f, "bp_cancel"); return true end
  end
  if b == "a" then
    if M.grab then M.commitDrag(f, M.pv and M.pv.r); M.grab, M.pv = nil, nil; return true end
    if M.mode == "place" then M.placeGhost(f)
    elseif M.mode == "dig" then M.digAt(f, M.cx, M.cy)
    else M.selectAt(f, M.cx, M.cy) end
  elseif b == "b" then
    if M.grab then M.grab, M.pv = nil, nil elseif #ed.sel > 0 then ed.sel = {} else M.close() end
  elseif b == "x" then M.cmd(f, "mode")
  elseif b == "leftshoulder" then M.cmd(f, "turn", -1) elseif b == "rightshoulder" then M.cmd(f, "turn", 1)
  elseif b == "dpleft" then M.pickItem(max(1, M.item - 1)) elseif b == "dpright" then M.pickItem(M.item + 1)
  elseif b == "dpup" then if M.mode == "select" and #ed.sel > 0 then M.cmd(f, "nudge", { 0, 0, 1 }) else M.cmd(f, "level", 1) end
  elseif b == "dpdown" then if M.mode == "select" and #ed.sel > 0 then M.cmd(f, "nudge", { 0, 0, -1 }) else M.cmd(f, "level", -1) end
  elseif b == "back" then M.cmd(f, "undo")
  elseif b == "start" then M.cat = M.cat % #D.CATS + 1; M.item = 1
  elseif b == "rightstick" then M.cmd(f, "top")
  elseif b == "leftstick" then M.cmd(f, "redo") end
  return true
end

function M.digAt(f, sx, sy)
  local ed = M.ed
  if ed.level >= 0 then M.cmd(f, "level", -1 - ed.level) end
  local ox, oy, oz, dx, dy, dz = M.ray(sx, sy)
  if not ox then return end
  local x, z = E.rayPlane(ox, oy, oz, dx, dy, dz, 0)
  if not x then return end
  local i, j = E.cellOf(M.base, x, z)
  local cur = E.dugTo(M.base, i, j)
  local ok, w
  if cur and cur <= ed.level then ok, w = E.dig(ed, i, j, nil) else ok, w = E.dig(ed, i, j, ed.level) end
  M.result(f, ok, w, ok and (w.name .. (" %d,%d"):format(i, j)))
end

-- a press: touch id (a finger) or "mouse" (the left button)
function M.press(f, id, x, y)
  do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then return K.touch(f, x, y) end end -- build5
  local isMouse = id == "mouse"
  if not isMouse then M.touchMode = true; M.pad = false else M.touchMode = false; M.pad = false end
  M.mouse.x, M.mouse.y = isMouse and x or M.mouse.x, isMouse and y or M.mouse.y
  -- the UI first
  for i = #(M.hits or {}), 1, -1 do
    local h = M.hits[i]
    if x >= h[1] and y >= h[2] and x <= h[1] + h[3] and y <= h[2] + h[4] then
      if M.radial and not h.radial then M.radial = nil end
      pcall(h.fn, f)
      return true
    end
  end
  if M.radial then M.radial = nil; return true end
  if M.palGrid and M.panels and M.panels[1] then
    local r = M.panels[1]
    if x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] then
      local Cards = require("src.colosseum.plus.outpost.OutpostCards")
      local pg = M.palGrid
      local oldChip = pg.chip
      Cards.press(pg, f, x, y, id)
      if pg.chip ~= oldChip then M.cat, M.item = pg.chip, 1; M.mode = "place" end
      M.palDrag = pg.drag ~= nil
      return true
    end
  end
  if require("src.colosseum.plus.outpost.OutpostEditorPanel").over(M, x, y) then M.propDrag = { id = id, y = y }; return true end -- build4: a drag scrolls the panel
  for _, r in ipairs(M.panels or {}) do if x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] then return true end end
  if M.field then M.commitField(f) end
  -- two fingers: a gesture
  if not isMouse then
    M.touches[id] = { x = x, y = y, x0 = x, y0 = y }
    local n = 0
    for _ in pairs(M.touches) do n = n + 1 end
    if n == 2 then
      local a, b2 = M.twoTouches()
      M.drag = { kind = "touch2", d0 = sqrt((a.x - b2.x) ^ 2 + (a.y - b2.y) ^ 2), a0 = atan2(b2.y - a.y, b2.x - a.x), mx = (a.x + b2.x) / 2, my = (a.y + b2.y) / 2, sel = #M.ed.sel > 0 }
      return true
    end
  end
  -- a gizmo handle (mouse)
  if M.mode == "select" and #M.ed.sel > 0 then
    local h = M.handleAt(x, y)
    if h then
      local px, py, pz = M.pivot()
      M.drag = { kind = "gizmo", h = h, x0 = x, y0 = y, px = px, py = py, pz = pz, id = id }
      return true
    end
  end
  M.drag = { kind = "pending", x0 = x, y0 = y, id = id, t = 0 }
  return true
end

function M.twoTouches()
  local list = {}
  for _, t in pairs(M.touches) do list[#list + 1] = t end
  return list[1], list[2]
end

function M.moved(f, id, x, y)
  if M.propDrag and M.propDrag.id == id then require("src.colosseum.plus.outpost.OutpostEditorPanel").scroll(M, M.propDrag.y - y); M.propDrag.y = y; return true end -- build4
  if M.palDrag and M.palGrid then require("src.colosseum.plus.outpost.OutpostCards").moved(M.palGrid, f, x, y, id); return true end
  if id ~= "mouse" and M.touches[id] then M.touches[id].x, M.touches[id].y = x, y end
  if id == "mouse" then M.mouse.x, M.mouse.y = x, y end
  local dr = M.drag
  if not dr then return id ~= "mouse" and true or false end
  if M.radial then return true end -- cpopux1: no orbit / pan / pinch under the radial
  if dr.kind == "touch2" then
    local a, b2 = M.twoTouches()
    if not (a and b2) then return true end
    local d = sqrt((a.x - b2.x) ^ 2 + (a.y - b2.y) ^ 2)
    local ang = atan2(b2.y - a.y, b2.x - a.x)
    local k = d / max(1, dr.d0)
    local da = deg(ang - dr.a0)
    while da > 180 do da = da - 360 end
    while da < -180 do da = da + 360 end
    local mx, my = (a.x + b2.x) / 2, (a.y + b2.y) / 2
    if dr.sel then
      -- the selection: pinch = size, twist = turn (snapped), committed on release
      local kk = floor(k * 20 + 0.5) / 20
      local dd = M.ed.angleOn and floor(-da / M.ed.angle + 0.5) * M.ed.angle or -da
      dr.result = (abs(dd) >= (M.ed.angleOn and M.ed.angle or 3)) and { rot = { "y", dd } } or ((abs(kk - 1) > 0.04) and { scale = { nil, kk } } or nil)
      M.pv = dr.result and { r = dr.result, label = dr.result.rot and ("TURN %.0f"):format(dd) or ("SIZE x%.2f"):format(kk) } or nil
    else
      M.cam.dist = max(40, min(900, M.cam.dist / max(0.2, d / max(1, dr.dl or dr.d0))))
      M.cam.yaw = M.cam.yaw + (ang - (dr.al or dr.a0))
      M.pan(-(mx - (dr.ml or dr.mx)) * M.cam.dist * 0.003, (my - (dr.myl or dr.my)) * M.cam.dist * 0.003)
      dr.dl, dr.al, dr.ml, dr.myl = d, ang, mx, my
    end
    return true
  end
  if dr.id ~= id then return true end
  dr.sx, dr.sy = x, y
  if dr.kind == "pending" then
    if sqrt((x - dr.x0) ^ 2 + (y - dr.y0) ^ 2) > 6 then
      -- what the drag becomes: the selection under the press moves; else a box (mouse) or an orbit (finger)
      local n, hit = M.pickAt(dr.x0, dr.y0)
      if M.mode == "select" and n and E.isSel(M.ed, n) then
        local px, py, pz = M.pivot()
        local _, _, _, b = E.centre(M.base, M.ed.sel)
        local ox, oy, oz, ddx, ddy, ddz = M.ray(dr.x0, dr.y0)
        local hx, hz = E.rayPlane(ox, oy, oz, ddx, ddy, ddz, b[2])
        dr.kind, dr.px, dr.py, dr.pz, dr.hx, dr.hz = "plane", px, b[2], pz, hx or px, hz or pz
        M.stats.touchGestures = M.stats.touchGestures + (id ~= "mouse" and 1 or 0)
      elseif id == "mouse" and M.mode == "select" then dr.kind = "box"
      else dr.kind = "orbit"; dr.lx, dr.ly = dr.x0, dr.y0 end
    end
  end
  if dr.kind == "orbit" then
    M.cam.yaw = M.cam.yaw - (x - dr.lx) * 0.008
    M.cam.pitch = max(0.15, min(1.45, M.cam.pitch + (y - dr.ly) * 0.006))
    dr.lx, dr.ly = x, y
  end
  return true
end

function M.released(f, id, x, y)
  if id ~= "mouse" then M.touches[id] = nil end
  if M.propDrag and M.propDrag.id == id then M.propDrag = nil; return true end -- build4
  if M.palDrag then
    M.palDrag = false
    local pg = M.palGrid
    local before = pg.sel
    local d = pg.drag
    require("src.colosseum.plus.outpost.OutpostCards").released(pg, f, x, y, id)
    if d and not d.moved and d.card then M.pickItem(d.card) end
    return true
  end
  local dr = M.drag
  if not dr then return id ~= "mouse" and true or false end
  if dr.kind == "touch2" then
    local n = 0
    for _ in pairs(M.touches) do n = n + 1 end
    if n < 2 then
      if dr.result then M.commitDrag(f, dr.result); M.stats.touchGestures = M.stats.touchGestures + 1 end
      M.drag, M.pv = nil, nil
    end
    return true
  end
  if dr.id ~= id then return true end
  M.drag = nil
  if dr.kind == "pending" then
    -- a click / tap
    if M.mode == "place" then
      if id ~= "mouse" then M.updateGhost(x, y) end
      M.placeGhost(f)
    elseif M.mode == "dig" then M.digAt(f, x, y)
    else M.selectAt(f, x, y) end
  elseif dr.kind == "box" then M.selectBox(dr.x0, dr.y0, x, y)
  elseif dr.kind == "gizmo" or dr.kind == "plane" then
    local r = M.dragFn(dr, x, y)
    M.commitDrag(f, r)
  end
  M.pv = nil
  return true
end

function M.wheel(f, y)
  do local Pn = require("src.colosseum.plus.outpost.OutpostEditorPanel"); if M.mouse.x and Pn.over(M, M.mouse.x, M.mouse.y) then Pn.scroll(M, (y > 0 and -1 or 1) * 48); return true end end -- build4: the properties panel scrolls
  local r = M.panels and M.panels[1]
  if r and M.palGrid and M.mouse.x and M.mouse.x >= r[1] and M.mouse.x <= r[1] + r[3] and M.mouse.y >= r[2] and M.mouse.y <= r[2] + r[4] then M.palGrid.scroll = math.max(0, M.palGrid.scroll + (y > 0 and -1 or 1)); return true end
  if M.radial then local n = #M.slices(); M.radial.sel = ((M.radial.sel or 1) - 1 + (y > 0 and -1 or 1)) % n + 1; return true end -- cpopux1: the wheel turns the radial's pick, not the camera
  M.cam.dist = max(40, min(900, M.cam.dist * (y > 0 and 0.88 or 1.14)))
  return true
end

-- the right button: a click (no drag) drops the ghost's piece choice back to SELECT / clears the selection
function M.mouseButton(f, button, down)
  if button == 2 then
    if down then M.mouse.rdrag = 0
    elseif (M.mouse.rdrag or 0) < 6 then
      if M.grab then M.grab, M.pv = nil, nil elseif M.mode == "place" then M.mode = "select" else M.ed.sel = {} end
    end
    return true
  end
  return button == 3
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------
M.actors = {}
function M.actorFor(f, bid)
  local a = M.actors[bid]
  if a ~= nil then return a or nil end
  local bd = D.BUILD[bid]
  do local okW, w = pcall(function() return require("src.colosseum.plus.assets.PieceStore3").want(f, bd.piece, bd.scale or 1) end); if okW and w == "pending" then return nil end end -- obuild3: the ghost shows when the worker has cut it
  local ok, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, bd.piece, bd.scale or 1, OP().session().watcher.content)
  if ok and m and m.mesh then
    a = require("src.colosseum.field.FieldActor").new(m, nil, 0, 0, 0, 0)
    a.radius = 0
    pcall(OP().tagKinds, f, m)
  end
  M.actors[bid] = a or false
  return a
end
-- build4: an actor for any library ref (the door's leaf in the ghost)
function M.actorForRef(f, ref)
  local key = "ref:" .. ref
  local a = M.actors[key]
  if a ~= nil then return a or nil end
  local ok, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, ref, 1, OP().session().watcher.content)
  if ok and m and m.mesh then
    a = require("src.colosseum.field.FieldActor").new(m, nil, 0, 0, 0, 0)
    a.radius = 0
    pcall(OP().tagKinds, f, m)
  end
  M.actors[key] = a or false
  return a
end
-- draw a piece-shaped ghost
function M.drawPiece(f, p, vp, view, opts, col)
  local a = M.actorFor(f, p.b)
  if not a then return end
  local wx, wy, wz = M.worldOf(p.x, E.T(p).y, p.z)
  local W0 = S.matrix(p, wx, wy, wz, deg(M.st.frame.dir or 0))
  a.world = function() return W0 end
  a.x, a.y, a.z, a.facing = wx, wy, wz, 0 -- (its spot too: anything culling by the actor's position sees the ghost where it is)
  love.graphics.setColor(col[1], col[2], col[3], 1)
  local o2 = opts
  if p.mx then o2 = {}; for k, v in pairs(opts or {}) do o2[k] = v end; o2.noCull = true end -- build4: a mirrored ghost
  local okD, eD = pcall(a.draw, a, vp, view, o2)
  if not okD then M.drawErr = tostring(eD) else M.drawn = (M.drawn or 0) + 1 end
  local bd4 = D.BUILD[p.b]
  if bd4 and bd4.leaf then -- build4: the door's leaf, shut, in the ghost
    local la = M.actorForRef(f, bd4.leaf)
    if la then
      local Lm = require("src.colosseum.plus.outpost.OutpostDoor").leafMatrix(W0, bd4.hinge, 0)
      la.world = function() return Lm end
      la.x, la.y, la.z, la.facing = wx, wy, wz, 0
      pcall(la.draw, la, vp, view, o2)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function M.draw3d(f, vp, view, opts)
  if not M.on then return end
  local pulse = 0.8 + 0.2 * sin(love.timer.getTime() * 6)
  if M.ghost then
    local col = M.ghost.ok and { 0.55 * pulse, 1, 0.55 * pulse } or { 1, 0.35 * pulse, 0.3 * pulse }
    M.drawPiece(f, M.ghost.p, vp, view, opts, col)
  end
  if M.plan then
    -- build4: a blueprint's ghost is green / red as a whole (the first 400 pieces drawn; its box always)
    local col = (M.plan.bp and M.plan.ok == false) and { 1, 0.4 * pulse, 0.35 * pulse } or (M.plan.bp and { 0.55 * pulse, 1, 0.6 * pulse } or { 0.6 * pulse, 0.9, 1 })
    for i, it in ipairs(M.plan.list or {}) do
      if i > 400 then break end
      local q = it.q -- opad2: a row's pieces are kept (nothing built per frame)
      if not q then q = { n = -1, b = it.b, x = it.t.x, z = it.t.z }; E.setT(q, it.t); q.mx = it.mx end
      M.drawPiece(f, q, vp, view, opts, col)
    end
  end
  if M.pv and M.pv.r then for _, q in ipairs(M.previewOf(M.pv.r) or {}) do M.drawPiece(f, q, vp, view, opts, { 0.6, 0.85 * pulse, 1 }) end end
end

-- a road-local polyline / box in 2D
local function line3(G, pts)
  local out = {}
  for _, q in ipairs(pts) do
    local sx, sy = M.proj(q[1], q[2], q[3])
    if sx then out[#out + 1] = sx; out[#out + 1] = sy elseif #out >= 4 then G.line(out); out = {} else out = {} end
  end
  if #out >= 4 then G.line(out) end
end
local EDGES = { { 1, 2 }, { 1, 3 }, { 2, 4 }, { 3, 4 }, { 5, 6 }, { 5, 7 }, { 6, 8 }, { 7, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
function M.wire(G, p)
  local c = E.corners(p)
  local order = { c[1], c[2], c[4], c[3] } -- (corners: y 0 then h; x -, +; z -, +)
  for _, e in ipairs(EDGES) do line3(G, { c[e[1]], c[e[2]] }) end
end

local COL = { bg = { 0.07, 0.06, 0.05, 0.88 }, edge = { 0.85, 0.62, 0.3, 1 }, title = { 1, 0.82, 0.45 }, text = { 0.95, 0.92, 0.85 }, dim = { 0.55, 0.52, 0.48 },
  on = { 0.85, 0.55, 0.22, 0.45 }, ok = { 0.55, 1, 0.65 }, bad = { 1, 0.5, 0.4 } }
local function rgb(G, c, a) G.setColor(c[1], c[2], c[3], (c[4] or 1) * (a or 1)) end

function M.draw(f, L, sc)
  if not M.on then return end
  local G = love.graphics
  local O = OP()
  local ed = M.ed
  G.push("all")
  M.hits, M.panels = {}, {}
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local function btn(x, y, w, h, label, fn, on, extra)
    Sk.button(f, x, y, w, h, label, sc * 0.72, on) -- (the game's frames and font)
    local r = { x, y, w, h, fn = fn, label = label }
    if extra then for k, v in pairs(extra) do r[k] = v end end
    M.hits[#M.hits + 1] = r
    return r
  end
  local fs, fm = O.uiFont(12 * sc), O.uiFont(14 * sc)
  -- 3D overlays: plot border, level grid, dug cells, selection / hover wireframes, the gizmo
  G.setLineWidth(1.5)
  local P = tonumber(M.base.plot) or D.RULES.plot -- build8: a BIG CLAIM's own plot (base.plot)
  local ly = E.levelY(M.base, ed.level)
  rgb(G, { 1, 0.85, 0.4, 0.6 })
  line3(G, { { M.base.x - P, ly, M.base.z - P }, { M.base.x + P, ly, M.base.z - P }, { M.base.x + P, ly, M.base.z + P }, { M.base.x - P, ly, M.base.z + P }, { M.base.x - P, ly, M.base.z - P } })
  if ed.gridOn and M.cam.dist < 520 then
    rgb(G, { 1, 1, 1, 0.12 })
    local g = max(ed.grid, 8)
    for v = -P, P, g * (ed.grid < 8 and 2 or 1) do
      line3(G, { { M.base.x + v, ly, M.base.z - P }, { M.base.x + v, ly, M.base.z + P } })
      line3(G, { { M.base.x - P, ly, M.base.z + v }, { M.base.x + P, ly, M.base.z + v } })
    end
  end
  if M.mode == "dig" or ed.level < 0 then
    local lo, n = E.cellRange(M.base) -- build8: a BIG CLAIM's cells (OutpostEdit.cellRange)
    for i = lo, n - 1 do for j = lo, n - 1 do
      local x0, z0 = M.base.x - D.RULES.plot + i * E.CELL, M.base.z - D.RULES.plot + j * E.CELL
      local Ld = E.dugTo(M.base, i, j)
      if Ld then rgb(G, { 0.75, 0.5, 0.3, 0.9 }) else rgb(G, { 0.6, 0.6, 0.6, M.mode == "dig" and 0.35 or 0 }) end
      if Ld or M.mode == "dig" then line3(G, { { x0 + 2, 0, z0 + 2 }, { x0 + 30, 0, z0 + 2 }, { x0 + 30, 0, z0 + 30 }, { x0 + 2, 0, z0 + 30 }, { x0 + 2, 0, z0 + 2 } }) end
      if Ld then local sx, sy = M.proj(x0 + 16, 0, z0 + 16); if sx then G.setFont(fs); G.print(tostring(Ld), sx - 4, sy - 6) end end
    end end
  end
  if M.hover and not E.isSel(ed, M.hover) then local p = E.pieceAt(M.base, M.hover); if p then rgb(G, { 1, 1, 1, 0.55 }); M.wire(G, p) end end
  G.setLineWidth(2)
  rgb(G, { 1, 0.9, 0.3, 0.95 })
  for i, n in ipairs(ed.sel) do
    if i > 48 then
      local _, _, _, b = M.selBox()
      rgb(G, { 1, 0.9, 0.3, 0.9 })
      local c8 = {}
      for _, yy in ipairs({ b[2], b[5] }) do for _, xx in ipairs({ b[1], b[4] }) do for _, zz in ipairs({ b[3], b[6] }) do c8[#c8 + 1] = { xx, yy, zz } end end end
      for _, e in ipairs(EDGES) do line3(G, { c8[e[1]], c8[e[2]] }) end
      break
    end
    local p = E.pieceAt(M.base, n); if p then if i == 1 then rgb(G, { 1, 0.6, 0.2, 1 }) else rgb(G, { 1, 0.9, 0.3, 0.9 }) end; M.wire(G, p) end
  end
  if M.ghost then if M.ghost.ok then rgb(G, COL.ok) else rgb(G, COL.bad) end; M.wire(G, M.ghost.p) end
  -- the gizmo
  if M.mode == "select" and #ed.sel > 0 and not M.grab then
    for _, h in ipairs(M.handles()) do
      local hot = (M.hoverHandle == h) or (M.drag and M.drag.h and M.drag.h.axis == h.axis)
      G.setLineWidth(hot and 5 or 3)
      G.setColor(h.col[1], h.col[2], h.col[3], 1)
      if h.kind == "centre" then G.rectangle("fill", h.pts[1], h.pts[2] - 7, 14, 14)
      elseif #h.pts >= 4 then
        G.line(h.pts)
        if h.kind == "arrow" then G.circle("fill", h.pts[3], h.pts[4], hot and 8 or 6)
        elseif h.kind == "box" then G.rectangle("fill", h.pts[3] - 6, h.pts[4] - 6, 12, 12) end
        local n = #h.pts
        G.setFont(fs); G.print(h.axis:upper(), h.pts[n - 1] + 8, h.pts[n] - 8)
      end
    end
  end
  -- the box select
  if M.drag and M.drag.kind == "box" and M.drag.sx then
    rgb(G, { 1, 0.9, 0.4, 0.2 }); G.rectangle("fill", min(M.drag.x0, M.drag.sx), min(M.drag.y0, M.drag.sy), abs(M.drag.sx - M.drag.x0), abs(M.drag.sy - M.drag.y0))
    rgb(G, { 1, 0.9, 0.4, 0.9 }); G.rectangle("line", min(M.drag.x0, M.drag.sx), min(M.drag.y0, M.drag.sy), abs(M.drag.sx - M.drag.x0), abs(M.drag.sy - M.drag.y0))
  end
  -- the crosshair (pad / touch)
  if M.pad or M.touchMode then
    G.setLineWidth(2); rgb(G, { 1, 1, 1, 0.85 })
    G.line(M.cx - 12, M.cy, M.cx - 4, M.cy); G.line(M.cx + 4, M.cy, M.cx + 12, M.cy); G.line(M.cx, M.cy - 12, M.cx, M.cy - 4); G.line(M.cx, M.cy + 4, M.cx, M.cy + 12)
  end
  G.setLineWidth(1)
  -- TOP BAR
  G.setFont(fs)
  local bh = floor(24 * sc)
  local x, y = L.view.x + 6, L.view.y + 6
  local narrow = L.view.w < 900 * sc
  local bw = floor((narrow and 62 or 78) * sc)
  local function tb(label, fn, on) btn(x, y, bw, bh, label, fn, on); x = x + bw + 3; if x + bw > L.view.x + L.view.w - 6 then x = L.view.x + 6; y = y + bh + 3 end end
  tb("PLACE", function(ff) M.cmd(ff, "mode", "place") end, M.mode == "place")
  tb("SELECT", function(ff) M.cmd(ff, "mode", "select") end, M.mode == "select")
  tb("DIG", function(ff) M.cmd(ff, "mode", "dig") end, M.mode == "dig")
  tb("MOVE", function(ff) M.cmd(ff, "gizmo", "move") end, M.mode == "select" and M.gizmo == "move")
  tb("ROTATE", function(ff) M.cmd(ff, "gizmo", "rotate") end, M.mode == "select" and M.gizmo == "rotate")
  tb("SCALE", function(ff) M.cmd(ff, "gizmo", "scale") end, M.mode == "select" and M.gizmo == "scale")
  tb("GRID " .. (ed.gridOn and ed.grid or "OFF"), function(ff) if shift() then M.cmd(ff, "gridStep", -1) elseif ed.gridOn and ed.grid < 32 then M.cmd(ff, "gridStep", 1) else M.cmd(ff, "grid") end end, ed.gridOn)
  tb("ANG " .. (ed.angleOn and ed.angle or "OFF"), function(ff) if ed.angleOn and ed.angle < 90 then M.cmd(ff, "angleStep", 1) else M.cmd(ff, "angle") end end, ed.angleOn)
  tb("MAGNET", function(ff) M.cmd(ff, "magnet") end, ed.magnet)
  tb("ATTACH", function(ff) M.cmd(ff, "attach") end, ed.attach)
  tb("LV " .. ed.level .. " -", function(ff) M.cmd(ff, "level", -1) end)
  tb("LV " .. ed.level .. " +", function(ff) M.cmd(ff, "level", 1) end)
  tb("TOP", function(ff) M.cmd(ff, "top") end, M.cam.top)
  tb("UNDO", function(ff) M.cmd(ff, "undo") end)
  tb("REDO", function(ff) M.cmd(ff, "redo") end)
  tb("RADIAL", function() M.openRadial("touch") end)
  tb("EXIT", function(ff) M.cmd(ff, "exit") end)
  do local P2 = package.loaded["src.colosseum.plus.outpost.OutpostPad2"] -- opad2: + the HELP sheet; SAME = the piece under the touch crosshair into the hand
    if P2 and P2.ON then if M.touchMode then tb("SAME", function(ff) M.cmd(ff, "opad2_take") end) end; tb("HELP", function(ff) M.cmd(ff, "opad2_help") end, P2.help) end end
  local topH = y + bh + 6 - L.view.y
  -- LEFT: the palette
  local pw = floor(min(230 * sc, L.view.w * 0.26))
  local px, py = L.view.x + 6, L.view.y + topH
  local ph = L.view.h - topH - 70 * sc
  M.panels[#M.panels + 1] = { px, py, pw, ph }
  Sk.window(f, px, py, pw, ph, love.timer.getTime() - (M.t0 or 0))
  -- build3 (user): the palette is a CARD GRID (rotating models, category chips) like the OUTPOST menu's
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  local pg = M.palette()
  pg.chip, pg.sel = M.cat, M.item
  local okP, eP = pcall(Cards.draw, pg, f, { px + 6, py + 6, pw - 12, ph - 12 }, sc * 0.9)
  if not okP then O.lastError = "palette " .. tostring(eP) end
  M.palHits = pg.hits  -- the ghost's cost
  if M.palFocus then G.setLineWidth(3); G.setColor(1, 0.86, 0.35, 0.6 + 0.4 * math.abs(math.sin(love.timer.getTime() * 4))); G.rectangle("line", px + 1, py + 1, pw - 2, ph - 2, 6, 6); G.setLineWidth(1); G.setColor(1, 1, 1, 1) end -- cpopux1: the palette has the pad (START)
  local it = M.current()
  local costLine = ""
  if it and it.b and M.ghost then
    local need = E.cost(M.ghost.p)
    local parts = {}
    for id, n in pairs(need) do parts[#parts + 1] = ("%d %s (%d)"):format(n, id:sub(1, 2) == "b:" and "KIT" or O.matName(id), S.count(M.o, id)) end
    costLine = "COST " .. table.concat(parts, ", ")
  end
  -- RIGHT: properties
  local rw = floor(min(280 * sc, L.view.w * 0.3)) -- build4: wider for three big buttons a row
  local rx = L.view.x + L.view.w - rw - 6
  if M.bpPlace then -- build4: a blueprint's cost at the bottom, its refusal in the status
    local line = require("src.colosseum.plus.outpost.OutpostEditorPanel").costLine(M, M.bpPlace.bp)
    costLine = "COST " .. line
    if M.plan and M.plan.ok == false and not M.msgText then M.msgText, M.msgT = M.why(M.plan.why), 0.1 end
  end
  local ry = L.view.y + topH
  local rh = L.view.h - topH - 70 * sc
  M.panels[#M.panels + 1] = { rx, ry, rw, rh }
  Sk.window(f, rx, ry, rw, rh, love.timer.getTime() - (M.t0 or 0))
  G.setFont(fm); rgb(G, COL.title)
  local head = M.bpPlace and ("BLUEPRINT: " .. M.bpPlace.name) or (#ed.sel > 0 and M.mode ~= "place") and ((#ed.sel == 1 and ((D.BUILD[(E.pieceAt(M.base, ed.sel[1]) or {}).b or ""] or {}).name or "?")) or (#ed.sel .. " PIECES")) or ("NEW: " .. (it and it.name or "-"))
  Sk.text(f, head, rx + 10, ry + 8, { scale = sc * 0.9, color = Sk.COL.gold, w = rw - 20, fit = true })
  G.setFont(fs)
  -- build4 (r3 review: "a dense wall of tiny buttons"): COLLAPSIBLE SECTIONS with big buttons, a scroll, the BLUEPRINT library
  do local okPn, ePn = pcall(require("src.colosseum.plus.outpost.OutpostEditorPanel").draw, M, f, sc, rx, ry, rw, rh, Sk); if not okPn then love.graphics.setScissor(); O.lastError = "panel " .. tostring(ePn) end end
  -- BOTTOM: status, cost, counts, the hotkeys
  local by = L.view.y + L.view.h - 66 * sc
  Sk.window(f, L.view.x + 6, by, L.view.w - 12, 62 * sc)
  M.panels[#M.panels + 1] = { L.view.x + 6, by, L.view.w - 12, 62 * sc }
  G.setFont(fm)
  local status = M.msgText or (M.pv and M.pv.label) or (M.ghost and not M.ghost.ok and M.why(M.ghost.why)) or ("%s  %d pieces  sel %d  level %d"):format(M.mode:upper(), #M.base.pieces, #ed.sel, ed.level)
  Sk.text(f, status, L.view.x + 16, by + 8, { scale = sc * 0.85, color = (M.ghost and not M.ghost.ok and not M.msgText) and Sk.COL.red or Sk.COL.gold, w = L.view.w * 0.55, fit = true })
  Sk.text(f, costLine, L.view.x + L.view.w * 0.55, by + 8, { scale = sc * 0.8, align = "right", w = L.view.w * 0.45 - 24, color = Sk.COL.text })
  G.setFont(fs); rgb(G, COL.dim)
  local hint
  local P1 = package.loaded["src.colosseum.plus.outpost.OutpostPad1"] -- opad1: a pad in use -> OutpostPad1 draws the glyph prompts here instead
  if P1 and P1.ON and M.pad then hint = "" -- opad1
  elseif M.palFocus then hint = "PALETTE: D-PAD / L-STICK pick  LB RB category  A take it  B / START back" -- cpopux1
  elseif M.radial and M.pad then hint = "RADIAL: STICK aim  A pick  LB RB page (EDIT / TOOLS)  B close   (the camera holds)" -- cpopux1
  elseif M.pad then hint = "PAD: L-stick move  R-stick orbit  LT RT zoom  A " .. (M.mode == "dig" and "dig" or (M.mode == "select" and "select" or "place")) .. "  X place/select/dig  LB RB turn  D-pad " .. ((M.mode == "select" and #ed.sel > 0) and "nudge / raise" or "piece / level") .. "  START palette  Y radial  BACK undo  B back" -- cpopux1
  elseif M.touchMode then hint = "TOUCH: tap place/select  drag the selection  1 finger orbit  2 fingers pan / pinch zoom / twist  RADIAL for more"
  else hint = M.HOTKEYS[1 + floor(love.timer.getTime() / 4) % #M.HOTKEYS] end
  do local P2 = package.loaded["src.colosseum.plus.outpost.OutpostPad2"] -- opad2: the hints switch; the touch line's new gestures
    if P2 and P2.ON then if P2.hintsOff(M) then hint = "" elseif M.touchMode then hint = P2.touchHint(M) end end end
  Sk.text(f, hint, L.view.x + 16, by + 32 * sc, { scale = sc * 0.66, color = Sk.COL.dim, w = L.view.w - 32, fit = true })
  -- the RADIAL
  if M.radial then
    local rects, cx, cy = M.radialRects(L, sc)
    G.setColor(0, 0, 0, 0.35); G.circle("fill", cx, cy, min(L.view.w, L.view.h) * 0.4); G.setColor(1, 1, 1, 1) -- opad2: (the first slice's button was drawn in this dark tint: no frame)
    local SL = M.slices() -- cpopux1: the current page
    for i, r in ipairs(rects) do
      btn(r[1], r[2], r[3], r[4], SL[i][1], function(ff) M.radialPick(ff, i) end, M.radial.sel == i, { radial = true })
    end
    do -- cpopux1: the page tabs in the middle (tap one; LB / RB on a pad), and what picks
      local pgW, pgH = 84 * sc, 26 * sc
      for i, pg in ipairs(M.PAGES) do
        local bx = cx - (#M.PAGES * (pgW + 4 * sc)) / 2 + (i - 1) * (pgW + 4 * sc)
        btn(bx, cy - pgH - 16 * sc, pgW, pgH, pg[1], function() if M.radial then M.radial.page, M.radial.sel = i, 1 end end, (M.radial.page or 1) == i, { radial = true })
      end
      local tip = M.pad and "STICK aim  A pick  LB RB page  B close" or (M.touchMode and "TAP a slice" or "CLICK a slice  WHEEL aim")
      Sk.text(f, tip, cx - 130 * sc, cy + 4 * sc, { scale = sc * 0.7, align = "center", w = 260 * sc, color = Sk.COL.gold })
    end
  end
  G.pop()
end

-- build12 (phone 844 x 390: the touch pad's stick / L R / A B X Y sat over the palette and the properties panel and ate their
-- taps): while the editor is open the touch overlay hides (front/Input13.holds, as the OUTPOST menu); the editor has its own
-- touch controls (toolbar incl. EXIT, 1-finger orbit, 2-finger pan / pinch / twist, RADIAL)
pcall(function() require("src.colosseum.front.Input13").holds.outpostEditor = function() return M.on == true end end)
do local okP1, P1 = pcall(require, "src.colosseum.plus.outpost.OutpostPad1"); if okP1 and type(P1) == "table" and P1.install then P1.install(M) end end -- opad1: the pad layout 2 (OutpostPad1.ON) wraps padPress / tick / draw / cmd
do local okP2, P2 = pcall(require, "src.colosseum.plus.outpost.OutpostPad2"); if okP2 and type(P2) == "table" and P2.install then P2.install(M) end end -- opad2: hold A = box select / a row, SAME PIECE, trigger chords, favourites, hints (OutpostPad2.ON)
return M
