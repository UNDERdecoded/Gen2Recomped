-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 23 (XD-MAP): THE WORLD MAP AS THE DISC DRAWS AND DRIVES IT.
-- READ from start.dol's world map object (0x800100E4 creates it, 0x48 bytes at r13 - 0x5728; the
-- floor 0x3A8 runs it; docs/xd/FORMATS.md "Round 23 (XD-MAP)"):
--   * THE MAP is worldmap.fsys's w_map scene (file 0x1853): the island (model set 0, its material
--     clip playing), 18 MARKERS (sets 0x10NN, one per destination row: row +0x0C) and the CURSOR
--     (set 0x13). Everything plays at 0.5 frames a tick (0x8009E548).
--   * A MARKER's clip is its state (0x800128FC at the start, 0x800133CC every frame): 0 hidden, 1 a
--     visited place appearing -> 2 its idle loop, 6 an open but unvisited place appearing -> 7, the
--     cursor's place 4 (visited) / 8 (unvisited) looping, 5 / 9 the chosen place (visited /
--     unvisited); mode 1 (40.60) starts its place on 3 / 7. A slot's state (0x8001300C): unlock
--     value id 0 -> 2, else the game value (0 locked, 1 opened by a scene, 2 travelled to: set by
--     0x80012FD8 after a trip).
--   * THE CURSOR (set 0x13) glides to a marker's place (0x80013278: t += 2 x seconds, done at 0.7;
--     place = lerp(place, target, t) every frame), clip 1 looping, clip 2 once when a place is chosen;
--     in mode 1 it bobs (y = 5 + 5 sin(2 pi t)).
--   * THE CAMERA (0x800123A8): eye = target + Ry(c) (0, b, a), looking at the target, field of view
--     d; the camera rows (worldmap_menu_rel) give target offsets and a b c d; the start (0x80011E60)
--     puts the camera on the slot the player came from (row = the slot: target = its marker + the
--     row's offset ...) and glides it to the OVERVIEW (row 0x13 once slot 5 is open, else 0x12):
--     t += speed, speed += 0.0001 x seconds (at least 0.01 a frame), each value = lerp(value,
--     target, t) every frame (0x800126A0). A pick (0x800124D8) glides it to the chosen marker + its
--     row (the zoom in). The cursor's moves do not move the camera (a debug flag only).
--   * THE MOVES (0x800105D8): the pad's direction (1 up, 2 down, 4 left, 8 right and the four
--     pairs) -> one of eight directions; each marker's neighbour in each direction is computed from
--     the markers' places on the 640 x 480 screen (0x80011A5C / 0x80011730): for cones of half
--     width 22.5 deg, then 5 deg wider each pass up to 75 deg, the nearest open marker (under 700
--     px) whose bearing falls in the cone of a direction not yet given. No move while the cursor
--     glides or a visited marker is still appearing.
--   * THE WINDOW is 0x54 (sound set 10: open 0x14, close 0x15, cursor 0x1E, decide 0x11, cancel
--     0x12): the bottom panel's frame from uv_str_wmap_00 (parts 0xB6 / 0xB7 / 0x1D9 .. 0x1DB),
--     the place's PICTURE at element 0x395 (row +0x10 once visited, part 0x33F while unvisited),
--     the DESCRIPTION at 0x3A4 (mode 0: the stage list's id for the slot, 0x80012E78; mode 1: row
--     +0x20) at y - 4, the button hints A CONFIRM / B EXIT (parts 0xAA / 0xAB + plates 0x87 /
--     0x86, texts 54519 / 54520) in mode 0 only. The 18 place-name labels (0x147 ..) are DEBUG
--     (drawn only with r13 - 0x5723 set): not drawn.
--   * A: the chosen marker's clip 5 / 9, the cursor's clip 2, the camera's zoom; the same place (or
--     B) waits for the camera then goes back to that place's room; another place runs THE TRIP
--     (0x80010A68): terrain = row +0x14 (the desert move_demo or the forest move_demo_B), the
--     travel row = a random one of two + 2 unless the bearing on the screen is in [90, 270) deg,
--     the null path's joint carries the vehicle (0x80011148's row; clip 8 looping), the row's
--     camera, a fade from black over 1.5 s, the engine 0x5B2 (0x5DC for vehicles 4+), until the
--     null's clip is 60 frames from its end; then the destination's row is marked travelled (2)
--     and the floor changes to its room.
-- RECONSTRUCTED (marked where used): the screen's 3D frame is the full view (the disc's is 640 x
-- 480; the moves still use the disc's 640 x 480 projection), the text line height (32), the
-- vehicle's two player-record bytes (+0x939 / +0x959: 0 here), the trip's dust particles (not
-- drawn), 40.60's floor round trip (here the script waits on the map over the field).

local M = {}
M.WIN = 0x54
M.EL = { pic = 0x395, desc = 0x3A4, exitText = 0x3A5, confirmText = 0x3A6 }
M.HINTS = { [0x38F] = true, [0x390] = true, [0x391] = true, [0x392] = true, [0x393] = true, [0x394] = true, [0x3A5] = true, [0x3A6] = true }
M.DEBUG_LABEL = function(i) return (i >= 0x147 and i <= 0x154) or i == 0x5E1 or (i >= 0x38C and i <= 0x38E) end
M.PIC_UNVISITED = 0x33F
M.OBJ = { base = 0x00, cursor = 0x13 } -- w_map's sets: 0x1853 10NN = props set NN + 1
M.OVERVIEW = { wide = 0x13, near = 0x12, wideSlot = 5 }
M.CAM = { minSpeed = 0.01, accel = 0.0001 } -- per frame / per second (sda r13 - 0x7F90)
M.CURSOR = { rate = 2.0, done = 0.7, bob = 5 }
M.NAV = { hw = 0.39269909262657166, step = 0.0872664600610733, hwMax = 1.3089969158172607, maxDist = 700 }
M.DIR = { [8] = 0, [10] = 1, [2] = 2, [6] = 3, [4] = 4, [5] = 5, [1] = 6, [9] = 7 }
M.SND = { open = 0x14, close = 0x15, cursor = 0x1E, decide = 0x11, cancel = 0x12, engine = 0x5B2, engine4 = 0x5DC }
M.TRIP = { fade = 1.5, tail = 60, vehicleClip = 8, nullClip = 0, out = 40 }
M.RATE = 0.5 -- anim frames a tick (0x8009E548: sda2 - 0x7468)
M.TICK = 1 / 60
M.LINE = 32 -- RECONSTRUCTED: the description's line height (the battle box's 32)
M.TEXT_DY = -4 -- 0x80012D80: the text at the element - 4
M.FADE = 0.4 -- RECONSTRUCTED: the floor change's fade (in / out)
M.stats = { opened = 0, moves = 0, picks = 0, trips = 0, frames = 0 }

local function lerp(a, b, t) if t <= 0 then return a end; if t >= 1 then return b end; return a + (b - a) * t end
M.lerp = lerp

-- ---- pure rules ------------------------------------------------------------------------------
-- a slot's state (0x8001300C): 0 locked, 1 open (not visited), 2 travelled to
function M.slotState(row, val)
  if not row then return 0 end
  if (row.value or 0) == 0 then return 2 end
  local v = val and val(row.value) or 0
  if v == true then v = 1 end
  if type(v) ~= "number" then v = 0 end
  return v
end
-- the visible slots in row order (0x80012064's list): { slot, ... }
function M.visible(dests, val)
  local out = {}
  for k = 0, 63 do
    local r = dests[k]
    if not r then break end
    if M.slotState(r, val) ~= 0 then out[#out + 1] = k end
  end
  return out
end
-- the cursor's start (0x800130B4): the ordinal (1-based here) of the visible slot whose room is rid
function M.ordinalOf(vis, dests, rid)
  for i, k in ipairs(vis) do if dests[k] and dests[k].room == rid then return i end end
  return 1
end
-- a marker's first clip (0x800128FC + 0x80013234)
function M.initClip(state, isCur, mode)
  if isCur then
    if mode == 1 then return state == 2 and 3 or 7 end
    return 4
  end
  if state == 1 then return 6 elseif state == 2 then return 1 end
  return 0
end
-- a marker's next clip (0x800133CC): clip, playing (not finished), the cursor's on it -> clip, loop
function M.stepClip(clip, playing, onCursor)
  if clip == 1 and not playing then return 2, true end
  if clip == 6 and not playing then return 7, true end
  if clip == 2 and onCursor then return 4, true end
  if clip == 7 and onCursor then return 8, true end
  if clip == 4 and not onCursor then return 2, true end
  if clip == 8 and not onCursor then return 7, true end
  return nil
end
-- the description id (0x80012E78)
function M.descId(mode, row, list, slot)
  if mode == 1 then return row and row.desc end
  return list and list.ids and list.ids[slot] or (row and row.desc)
end
-- the picture part (0x80012CB8): nil when locked
function M.picPart(state, row)
  if state == 1 then return M.PIC_UNVISITED end
  if state == 2 then return row and row.pic and row.pic % 0x10000 end
  return nil
end
-- the overview camera row (0x80011E60)
function M.overviewRow(dests, val)
  return M.slotState(dests[M.OVERVIEW.wideSlot], val) ~= 0 and M.OVERVIEW.wide or M.OVERVIEW.near
end

-- the camera (0x800123A8): eye = target + Ry(c) (0, b, a); c in degrees (RECONSTRUCTED unit: every row has 0)
function M.eye(tx, ty, tz, a, b, c)
  local r = math.rad(c or 0)
  local cs, sn = math.cos(r), math.sin(r)
  local vx, vy, vz = sn * a, b, cs * a
  return tx + vx, ty + vy, tz + vz
end
-- a camera value set { x, y, z, a, b, c, d }
function M.camSet(row, base)
  base = base or { 0, 0, 0 }
  return { base[1] + (row[1] or 0), base[2] + (row[2] or 0), base[3] + (row[3] or 0), row[4] or 80, row[5] or 50, row[6] or 0, row[7] or 40 }
end
-- one frame of the camera's glide (0x800126A0): cam = { cur, tgt, t, speed }
function M.camStep(cam, dt)
  cam.speed = math.max(M.CAM.minSpeed, (cam.speed or 0) + M.CAM.accel * (dt or M.TICK))
  cam.t = math.min(1, (cam.t or 0) + cam.speed)
  for i = 1, 7 do cam.cur[i] = lerp(cam.cur[i], cam.tgt[i], cam.t) end
  return cam.t >= 1
end
function M.camGlide(cam, tgt) cam.tgt, cam.t, cam.speed = tgt, 0, 0 end

-- the view matrices and the 640 x 480 projection of the disc (0x80011A5C)
function M.view(cur)
  local MM = require("src.colosseum.render.ModelMesh")
  local ex, ey, ez = M.eye(cur[1], cur[2], cur[3], cur[4], cur[5], cur[6])
  return MM.lookAt(ex, ey, ez, cur[1], cur[2], cur[3])
end
function M.project(view, fov, x, y, z)
  local cx = view[1] * x + view[2] * y + view[3] * z + view[4]
  local cy = view[5] * x + view[6] * y + view[7] * z + view[8]
  local cz = view[9] * x + view[10] * y + view[11] * z + view[12]
  if cz > -1e-4 then cz = -1e-4 end
  local f = 240 / math.tan(math.rad(fov) * 0.5)
  return 320 + f * cx / -cz, 240 - f * cy / -cz
end
-- the bearing's cone test (0x80011D2C): direction k (0 right, 2 down, 4 left, 6 up), half width hw
function M.inCone(k, ang, hw)
  if k == 0 then return ang >= 2 * math.pi - hw or ang < hw end
  local c = math.pi * k * 0.25
  return ang >= c - hw and ang < c + hw
end
-- every open marker's eight neighbours (0x80011730): pts[k] = { x, y } for the open slots
function M.neighbours(pts, order)
  local nb = {}
  for _, i in ipairs(order) do nb[i] = { -1, -1, -1, -1, -1, -1, -1, -1 } end
  local hw = M.NAV.hw
  while hw <= M.NAV.hwMax + 1e-9 do
    for _, i in ipairs(order) do
      local best, bestD = {}, {}
      for _, j in ipairs(order) do
        if j ~= i then
          local dx, dy = pts[j][1] - pts[i][1], pts[j][2] - pts[i][2]
          local d = math.sqrt(dx * dx + dy * dy)
          local ang = math.atan2(dy, dx)
          if ang < 0 then ang = ang + 2 * math.pi end
          for k = 0, 7 do
            if M.inCone(k, ang, hw) and nb[i][k + 1] < 0 and d < M.NAV.maxDist then
              local di = math.floor(d)
              if not bestD[k] or bestD[k] > di then best[k], bestD[k] = j, di end
            end
          end
        end
      end
      for k = 0, 7 do if best[k] then nb[i][k + 1] = best[k] end end
    end
    hw = hw + M.NAV.step
  end
  return nb
end
-- the pad's direction code (1 up, 2 down, 4 left, 8 right) -> direction 0..7 or nil
function M.dirOf(code) return M.DIR[code] end
-- the trip's row (0x80010A68): r = 0 / 1 (the random draw), the bearing on the screen
function M.tripRow(r, ang)
  if ang < 0 then ang = ang + 2 * math.pi end
  local k = r % 2
  if not (ang >= math.pi / 2 and ang < 3 * math.pi / 2) then k = k + 2 end
  return k
end
-- the vehicle row (0x80011148): story >= ms (milestone 68), the record's +0x939 (partner) and +0x959
function M.vehicleOf(story, ms, partner, kind)
  local late = ms and story >= ms
  kind = kind or 0
  if kind == 0 then return late and 4 or (partner and 1 or 0) end
  if kind == 1 then return late and 6 or 0 end
  if kind == 2 then return late and 5 or (partner and 3 or 2) end
  return 0
end

-- ---- the screen -------------------------------------------------------------------------------
local Map = {}
Map.__index = Map
M.Map = Map

-- the game value of an unlock id; a save made before round 23 never stored 2 (travelled): an opened slot whose
-- area the save has entered (XdState.visited) counts as travelled (RECONSTRUCTED migration)
local function valFn(st, dests, f)
  local areaOf = {}
  for k = 0, 63 do
    local r = dests and dests[k]
    if not r then break end
    for _, rec in ipairs(f and f.rooms or {}) do
      if rec.field and rec.field.rid == r.room and rec.archive == rec.name then areaOf[r.value or -1] = rec.archive:match("^(%u%d)_"); break end
    end
  end
  return function(v)
    local x = st and st.vals and st.vals[v]
    if x == nil then x = (st and st.flags and st.flags[v]) and 1 or 0 end
    if x == 1 and areaOf[v] and st.visited and st.visited[areaOf[v]] then x = 2 end
    return x
  end
end

function M.load(cache) return require("src.xd.Xd23MapImport").load(cache) end
function M.available(f) local d = f and f.cache and M.load(f.cache); return d and d.dests and d.dests[0] and d.cams and d.cams[0] and true or false end

-- f: the field; opts { mode = 0 / 1, slot (mode 1), onDone(choice, map) }
function M.new(f, opts)
  opts = opts or {}
  local self = setmetatable({ f = f, cache = f.cache, opts = opts, mode = opts.mode or 0, t = 0, ticks = 0, acc = 0,
    phase = "in", fade = 1, log = {} }, Map)
  local doc = M.load(f.cache)
  self.doc = doc
  local St = require("src.xd.XdState")
  self.st = opts.st or St.get()
  self.dests = doc.dests
  self.val = valFn(self.st, self.dests, f)
  local W = require("src.xd.XdWorldMap")
  local okT, txt = pcall(f.cache.loadLua, f.cache, W.TEXT)
  self.text = okT and type(txt) == "table" and txt or {}
  local okU, ui = pcall(f.cache.loadLua, f.cache, W.UI)
  local rel = okU and type(ui) == "table" and ui.worldmap and ui.worldmap[W.REL] and f.cache:read(ui.worldmap[W.REL])
  self.lists = W.lists(rel)
  self.list = self:stageList()
  self.vis = M.visible(self.dests, self.val)
  local rid = opts.rid or (f.rec and f.rec.field and f.rec.field.rid)
  if self.mode == 1 and opts.slot then
    local here = opts.slot
    if M.slotState(self.dests[here], self.val) == 0 then here = 6 end -- 0x80013044: a locked slot -> row 6's room
    rid = self.dests[here] and self.dests[here].room
  end
  self.sel = M.ordinalOf(self.vis, self.dests, rid)
  self.from = self.sel
  self:_loadScene()
  self:_initMarkers()
  self:_initCamera()
  self:_initCursor()
  M.stats.opened = M.stats.opened + 1
  self:sound(M.SND.open)
  return self
end

function Map:stageList()
  local X8 = require("src.xd.Xd8Import")
  local d8 = X8.load(self.cache)
  local story = (self.st.vals and self.st.vals[964]) or 0
  local best
  for _, l in ipairs(self.lists) do
    local sv = d8 and X8.stageStory(d8, l.from)
    if sv and sv <= story then best = l end
  end
  return best or self.lists[1]
end

function Map:sound(id) if id then pcall(function() require("src.xd.Xd19Audio").play(self.cache, id) end) end end
function Map:slotOf(i) return self.vis[i] end
function Map:state(slot) return M.slotState(self.dests[slot], self.val) end

-- the scene: w_map's room record (base + props = markers + cursor)
function Map:_loadScene()
  local f = self.f
  for _, rec in ipairs(f.index and f.index.rooms or {}) do
    if rec.archive == "worldmap" and rec.name == "w_map" then self.mapRec = rec end
  end
  self.markers = {}
  if not self.mapRec then return end
  local okM, mesh = pcall(require("src.colosseum.render.CmdlMesh").load, f.cache, self.mapRec.file, f.texCache)
  if okM and mesh then self.mesh = mesh end
  local A = require("src.colosseum.field.FieldActor")
  self.sets = {}
  for _, p in ipairs(self.mapRec.props or {}) do
    local rec = { file = p.file, anim = p.anim, clips = p.clips, tex = p.tex, bmin = p.bmin, bmax = p.bmax, lights = self.mapRec.lights, archive = "worldmap", name = "w_map_set" .. tostring(p.set) }
    local ok, m = pcall(M.propModel, f, rec, self.doc.propMats and self.doc.propMats[p.set])
    if ok and m and m.mesh and p.set then
      local a = A.new(m, nil, 0, 0, 0, 0)
      a.clip, a.frame, a.loop, a.clipN = false, 0, false, 0
      local px, py, pz = p.center[1], p.bmin[2], p.center[3]
      local sk = m.mesh.skin and m.mesh.skin.skeleton
      if sk and sk.restWorld and sk.restWorld[1] then local w = sk.restWorld[1]; px, py, pz = w[4], w[8], w[12] end
      self.sets[p.set - 1] = { a = a, m = m, pos = { px, py, pz }, prop = p }
    end
  end
end
-- one prop's own model (not FieldActor's shared one: its material clips are attached to this mesh alone)
function M.propModel(f, rec, matPath)
  local Canm = require("src.colosseum.CanmFormat")
  local mesh, err = require("src.colosseum.render.CmdlMesh").load(f.cache, rec.file, f.texCache)
  local m = { rec = rec, mesh = mesh, err = err, clips = {}, speeds = {} }
  if mesh and rec.anim and mesh.skin then
    local bytes = Canm.decompress(f.cache:read(rec.anim))
    if bytes then m.anims = Canm.parse(bytes) end
  end
  if mesh and matPath then -- the material clips (Xd23MapImport.propMats)
    local Fmt = require("src.colosseum.models.MatAnimFormat")
    local stored = f.cache:read(matPath)
    local doc = stored and Fmt.parse(Fmt.decompress(stored))
    if doc then mesh.matAnim = nil; pcall(require("src.colosseum.models.MatAnim").attachDoc, mesh, doc, f.texCache) end
  end
  return m
end
function Map:setOf(obj) return self.sets and self.sets[(obj or 0) % 0x100] end
function Map:markerOf(slot) local r = self.dests[slot]; return r and self:setOf(r.obj % 0x10000 - 0x1000) end

-- play clip k (0-based, the disc's numbering) on a set's actor
function Map:play(set, k, loop)
  if not set then return end
  local A = require("src.colosseum.field.FieldActor")
  set.clipN, set.loop, set.a.frame = k, loop and true or false, 0
  set.hidden = (k == 0)
  set.a.clip = (k and k > 0) and (A.clip(set.m, k + 1) or false) or false
  set.playing = set.a.clip and true or false
end
function Map:advance(set, ticks)
  if not (set and set.a.clip) then return end
  local len = math.max(1, set.a.clip.frames or 1)
  local fr = set.a.frame + ticks * M.RATE
  if set.loop then fr = fr % len; set.playing = true
  elseif fr >= len - 1 then fr = len - 1; set.playing = false end
  set.a.frame = fr
end

function Map:_initMarkers()
  for _, k in ipairs(self.vis) do
    local s = self:markerOf(k)
    local isCur = self.vis[self.sel] == k
    local clip = M.initClip(self:state(k), isCur, self.mode)
    self:play(s, clip, clip == 3 or clip == 4) -- 0x80012A84: clips 3 / 4 loop, the others play once
  end
  for k = 0, 63 do
    local r = self.dests[k]
    if not r then break end
    if self:state(k) == 0 then local s = self:markerOf(k); if s then s.hidden = true end end
  end
end

function Map:camRow(k) local r = self.doc.cams and self.doc.cams[k]; return r or { 0, 10, 0, 80, 50, 0, 40 } end
function Map:_initCamera()
  local ov = M.camSet(self:camRow(M.overviewRow(self.dests, self.val)))
  self.cam = { cur = { ov[1], ov[2], ov[3], ov[4], ov[5], ov[6], ov[7] }, tgt = ov, t = 0, speed = 0 }
  if self.mode == 0 then
    local slot = self.vis[self.sel]
    local s = slot and self:markerOf(slot)
    if s then
      local row = self:camRow(self.dests[slot].slot or slot)
      self.cam.cur = { s.pos[1], s.pos[2], s.pos[3], row[4], row[5], row[6], row[7] } -- 0x80012870: the marker's place, the row's a b c d
      M.camGlide(self.cam, ov)
    end
  end
end

function Map:_initCursor()
  self.cursor = self:setOf(M.OBJ.cursor)
  local s = self.vis[self.sel] and self:markerOf(self.vis[self.sel])
  local p = s and s.pos or { 0, 0, 0 }
  self.cpos, self.ctgt, self.ct, self.cmoving, self.bob = { p[1], p[2], p[3] }, { p[1], p[2], p[3] }, 1, false, 0
  if self.cursor then self:play(self.cursor, 1, true) end
end

-- the 640 x 480 places of the open markers and their neighbours (0x80011A5C)
function Map:navTable()
  local view = M.view(self.cam.cur)
  local pts, order = {}, {}
  for _, k in ipairs(self.vis) do
    local s = self:markerOf(k)
    if s then pts[k] = { M.project(view, self.cam.cur[7], s.pos[1], s.pos[2], s.pos[3]) }; order[#order + 1] = k end
  end
  self.pts = pts
  self.nb = M.neighbours(pts, order)
  return self.nb
end

function Map:busy()
  if self.cmoving then return true end
  for _, k in ipairs(self.vis) do local s = self:markerOf(k); if s and s.clipN == 1 and s.playing then return true end end
  return false
end

-- a move by the pad's direction code
function Map:move(code)
  if self.phase ~= "pick" or self:busy() then return false end
  local dir = M.dirOf(code)
  if not dir then return false end
  local nb = self.nb or self:navTable()
  local cur = self.vis[self.sel]
  local to = nb[cur] and nb[cur][dir + 1]
  if not to or to < 0 then return false end
  for i, k in ipairs(self.vis) do
    if k == to then
      self.sel = i
      self:glideTo(k)
      self:sound(M.SND.cursor)
      M.stats.moves = M.stats.moves + 1
      return true
    end
  end
  return false
end
function Map:glideTo(slot)
  local s = self:markerOf(slot)
  if not s then return end
  self.ctgt = { s.pos[1], s.pos[2], s.pos[3] }
  self.ct, self.cmoving = 0, true
end

-- A (0x800124D8): the zoom, the marker's chosen clip, the cursor's clip 2
function Map:pick(cancel)
  if self.phase ~= "pick" then return end
  if cancel then self.sel = self.from end
  local slot = self.vis[self.sel]
  if not slot then return self:finish(nil) end
  local s = self:markerOf(slot)
  local row = self:camRow(self.dests[slot].slot or slot)
  if s then M.camGlide(self.cam, M.camSet(row, s.pos)) end
  self:play(s, self:state(slot) == 1 and 9 or 5, false)
  if self.cursor then self:play(self.cursor, 2, false) end
  self:sound(cancel and M.SND.cancel or M.SND.decide)
  self.chosen = slot
  self.phase = "chosen"
  M.stats.picks = M.stats.picks + 1
end

function Map:finish(slot)
  self.choiceSlot = slot
  self.phase = "out"
  self:sound(M.SND.close)
end

-- ---- frames -------------------------------------------------------------------------------------
function Map:tick()
  self.ticks = self.ticks + 1
  -- markers + cursor clips
  for _, k in ipairs(self.vis) do
    local s = self:markerOf(k)
    if s and not s.hidden then
      self:advance(s, 1)
      local c, loop = M.stepClip(s.clipN, s.playing, self.vis[self.sel] == k and self.phase == "pick")
      if c then self:play(s, c, loop) end
    end
  end
  if self.cursor then self:advance(self.cursor, 1) end
  -- the camera
  local done = M.camStep(self.cam, M.TICK)
  -- the cursor's glide (0x80013278)
  if self.cmoving then
    self.ct = self.ct + M.CURSOR.rate * M.TICK
    if self.ct >= M.CURSOR.done then self.ct, self.cmoving = 1, false end
    for i = 1, 3 do self.cpos[i] = lerp(self.cpos[i], self.ctgt[i], self.ct) end
  end
  if self.mode == 1 then self.bob = self.bob + M.TICK end
  -- the open marker table follows the camera (0x800104B8 every frame)
  if self.ticks % 4 == 1 or not self.nb then self:navTable() end
  if self.phase == "chosen" then
    if self.chosen ~= self.vis[self.from] and self.mode == 0 then
      -- 0x80011564: another place - the screen fades out (0x8014F734 (2, 40 frames)) while the zoom runs, then the trip
      self.outT = (self.outT or 0) + 1
      if self.outT >= M.TRIP.out then self:startTrip(self.vis[self.from], self.chosen) end
    elseif done then self:finish(self.chosen) end -- the same place: 0x800115F8 waits for the camera (0x800127F4)
  end
end

function Map:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.trip then return self:updateTrip(dt) end
  if self.phase == "in" then
    self.fade = math.max(0, self.fade - dt / M.FADE)
    if self.fade <= 0 then self.phase = "pick" end
  elseif self.phase == "out" then
    self.fade = math.min(1, self.fade + dt / M.FADE)
    if self.fade >= 1 and not self.finished then
      self.finished = true
      if self.opts.onDone then self.opts.onDone(self:choice(), self) end
    end
  end
  self.acc = self.acc + dt
  local n = 0
  while self.acc >= M.TICK and n < 6 do self.acc = self.acc - M.TICK; self:tick(); n = n + 1 end
  if self.phase == "pick" then self:pollHeld() end
  M.stats.frames = M.stats.frames + 1
  if self.win then pcall(require("src.xd.Xd21Win").update, self.win, dt) end
end

function Map:choice()
  local k = self.choiceSlot
  local r = k and self.dests[k]
  if not r then return nil end
  local byRid
  for i, rec in ipairs(self.f.rooms or {}) do
    local fl = rec.field
    if fl and fl.rid == r.room and rec.archive == rec.name then byRid = { ix = i, archive = rec.archive }; break end
  end
  if not byRid then return nil end
  local name = (self:descText(k):match("^([^\n]*)")) or ""
  return { slot = k, room = byRid.archive, ix = byRid.ix, name = name, value = r.value, area = byRid.archive:match("^(%u%d)_") or byRid.archive }
end

-- ---- input -------------------------------------------------------------------------------------
M.KEYS = { up = 1, w = 1, down = 2, s = 2, left = 4, a = 4, right = 8, d = 8 }
local function heldCode()
  local code = 0
  local kb = love and love.keyboard
  if kb and kb.isDown then
    if kb.isDown("up") or kb.isDown("w") then code = code + 1 end
    if kb.isDown("down") or kb.isDown("s") then code = code + 2 end
    if kb.isDown("left") or kb.isDown("a") then code = code + 4 end
    if kb.isDown("right") or kb.isDown("d") then code = code + 8 end
  end
  local js = love and love.joystick and love.joystick.getJoysticks and love.joystick.getJoysticks() or {}
  for _, j in ipairs(js) do
    if j.isGamepad and j:isGamepad() then
      local c = 0
      if j:isGamepadDown("dpup") then c = c + 1 end
      if j:isGamepadDown("dpdown") then c = c + 2 end
      if j:isGamepadDown("dpleft") then c = c + 4 end
      if j:isGamepadDown("dpright") then c = c + 8 end
      if c == 0 then -- the stick (0x80116A18: the stick's code when the pad's cross is idle)
        local x, y = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
        if y < -0.5 then c = c + 1 elseif y > 0.5 then c = c + 2 end
        if x < -0.5 then c = c + 4 elseif x > 0.5 then c = c + 8 end
      end
      if c ~= 0 then code = c end
    end
  end
  if code % 4 == 3 then code = code - 3 end -- up + down cancel
  if math.floor(code / 4) % 4 == 3 then code = code - 12 end
  return code
end
M.heldCode = heldCode
function Map:pollHeld()
  local ok, code = pcall(heldCode)
  if ok and code and code ~= 0 then self:move(code) end
end

function Map:keypressed(key)
  if self.trip then return end
  if self.phase ~= "pick" then return end
  if M.KEYS[key] then
    local ok, code = pcall(heldCode)
    if not ok or not code or code == 0 then code = M.KEYS[key] end
    return self:move(code)
  end
  if key == "return" or key == "space" or key == "z" or key == "kpenter" then return self:pick(false) end
  if key == "escape" or key == "backspace" or key == "x" then return self:pick(true) end
end
function Map:gamepadpressed(b)
  local m = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "return", b = "escape", start = "return" }
  if m[b] then return self:keypressed(m[b]) end
end
function Map:touchpressed(_, x, y)
  if self.phase ~= "pick" or self.trip then return end
  local fr = self.frame
  if not fr then return end
  local hx, hy = (x - fr.ox) / fr.s, (y - fr.oy) / fr.s
  -- the hints: A CONFIRM (y 59..83) / B EXIT (y 34..58) at x 471..620
  if hx >= 465 and hx <= 625 and hy >= 30 and hy <= 86 then
    if hy < 58 then return self:pick(true) end
    return self:pick(false)
  end
  local best, bd
  for i, k in ipairs(self.vis) do
    local p = self.screenPts and self.screenPts[k]
    if p then
      local d = (p[1] - x) ^ 2 + (p[2] - y) ^ 2
      if not bd or d < bd then best, bd = i, d end
    end
  end
  if best and bd < (48 * fr.s) ^ 2 then
    if best == self.sel and not self.cmoving then return self:pick(false) end
    if not self:busy() then self.sel = best; self:glideTo(self.vis[best]); self:sound(M.SND.cursor) end
  end
end
function Map:mousepressed(x, y, b) if b == 1 then return self:touchpressed(nil, x, y) end end

-- ---- drawing -------------------------------------------------------------------------------------
function Map:descText(slot)
  local id = M.descId(self.mode, self.dests[slot], self.list, slot)
  local s = id and self.text[id] or ""
  return M.plainText(s, self:textVars())
end
function Map:plain(id) return M.plainText(self.text[id] or "", self:textVars()) end
-- xd20 (r30 menus): the variable codes are substituted before the rest are stripped (54531 "...wrecked by \1+." = the
-- player's name; "+" = the player, as the message renderer's code table)
function Map:textVars()
  local St = require("src.xd.XdState")
  local ok, nm = pcall(function() return St.playerName(St.get(), self.f and self.f.cache) end)
  return { ["+"] = ok and nm or nil }
end
function M.plainText(s, vars)
  vars = vars or {}
  s = s:gsub("\1(.)", function(c) if c == "\0" then return "\1\0" end; local v = vars[c]; if v ~= nil then return tostring(v) end; return "\1" .. c end)
  return ((s:gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")))
end

function Map:ui() if self._ui == nil then self._ui = require("src.xd.Xd7Ui").get(self.f) or false end; return self._ui or nil end
function Map:tx(s, x, y, size, col, align, w)
  local ui = self:ui()
  if ui then
    local id = size >= 20 and 0 or 1
    local scale = size / (id == 0 and 22 or 18)
    local tw = ui.g:textWidth(id, s) * scale
    local xx = x
    if align == "center" and w then xx = x + (w - tw) / 2 elseif align == "right" and w then xx = x + w - tw end
    ui.g:text(id, s, xx, y, { scale = scale, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } })
    return
  end
  local g = love.graphics
  self.fonts = self.fonts or {}
  local sz = math.max(8, math.floor(size))
  self.fonts[sz] = self.fonts[sz] or g.newFont(sz)
  g.setFont(self.fonts[sz]); g.setColor(col or { 1, 1, 1, 1 })
  if align and w then g.printf(s, x, y, w, align) else g.print(s, x, y) end
end

function Map:draw3d(L)
  local g = love.graphics
  local vw, vh = math.max(16, math.floor(L.view.w)), math.max(16, math.floor(L.view.h))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    if self.canvas then self.canvas:release() end
    self.canvas = g.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local c = self.cam.cur
  local view = M.view(c)
  local proj = MM.perspective(math.rad(c[7]), vw / vh, 1, 4000)
  local vp = MM.mul4(proj, view)
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  -- the island's translucent layers (grass, forests, mountains: coplanar decals) in the DAT's own order, as the game
  -- draws them (a depth sort by centroid puts the desert layer over the grass)
  if self.mesh then pcall(self.mesh.draw, self.mesh, vp, { flipY = -1, texMatrix = true, view = view, lights = self.mapRec.lights, noSort = true }) end
  local drawList = {}
  for _, k in ipairs(self.vis) do local s = self:markerOf(k); if s and not s.hidden then drawList[#drawList + 1] = s end end
  for _, s in ipairs(drawList) do pcall(s.a.draw, s.a, vp, view, { flipY = -1, texMatrix = true }) end
  if self.cursor and self.cursor.a then
    local a = self.cursor.a
    a.x, a.y, a.z = self.cpos[1], self.cpos[2] + (self.mode == 1 and (M.CURSOR.bob + M.CURSOR.bob * math.sin(2 * math.pi * self.bob)) or 0), self.cpos[3]
    pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
  end
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, L.view.x, L.view.y)
  -- the markers' screen places (touch)
  self.screenPts = {}
  for _, k in ipairs(self.vis) do
    local s = self:markerOf(k)
    if s then
      local x, y, z = s.pos[1], s.pos[2], s.pos[3]
      local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
      local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
      local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
      if cw > 0 then self.screenPts[k] = { L.view.x + (cx / cw * 0.5 + 0.5) * vw, L.view.y + (0.5 - cy / cw * 0.5) * vh } end
    end
  end
end

function Map:drawWindow(L)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(self.cache)
  if not doc then return end
  if self.win == nil then self.win = W.open(doc, M.WIN) or false end
  if not self.win then return end
  local ox, oy, s = require("src.xd.Xd20Menu").view(L)
  self.frame = { ox = ox, oy = oy, s = s }
  local g = love.graphics
  local slot = self.vis[self.sel]
  local st = slot and self:state(slot) or 0
  W.draw(self.f, self.win, ox, oy, s, {
    show = function(el)
      if M.DEBUG_LABEL(el.i) then return false end
      if M.HINTS[el.i] and self.mode ~= 0 then return false end
      return true
    end,
    text = function(el, x, y, w, h, a)
      local t = self:plain(el.e.text)
      self:tx(t, ox + x * s, oy + (y + (h - 18) / 2) * s, 18 * s, { 1, 1, 1, a })
    end,
    other = function(el, x, y, w, h, a)
      if el.i == M.EL.pic and slot then
        local part = M.picPart(st, self.dests[slot])
        if part then W.drawPart(self.f, doc, part, x, y, w, h, { 255, 255, 255, 255 * a }, ox, oy, s) end
      elseif el.i == M.EL.desc and slot then
        local lines = {}
        for ln in (self:descText(slot) .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = ln end
        for i, ln in ipairs(lines) do
          self:tx(ln, ox + x * s, oy + (y + M.TEXT_DY + (i - 1) * M.LINE) * s, 22 * s, { 1, 1, 1, a })
        end
      end
    end })
  g.setColor(1, 1, 1, 1)
end

function Map:draw(L)
  local g = love.graphics
  g.clear(0, 0, 0, 1)
  if self.trip then return self:drawTrip(L) end
  self:draw3d(L)
  self:drawWindow(L)
  if self.phase == "chosen" and self.outT then g.setColor(0, 0, 0, math.min(1, self.outT / M.TRIP.out)); g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight()) end
  if self.fade > 0 then g.setColor(0, 0, 0, self.fade); g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight()) end
  g.setColor(1, 1, 1, 1)
end

function Map:hudLine()
  return ("XD world map (r23): mode %d, %d open, cursor %s, phase %s, cam t %.2f%s"):format(self.mode, #self.vis, tostring(self.vis[self.sel]),
    self.phase, self.cam and self.cam.t or 0, self.trip and (" trip %s f%.0f"):format(self.trip.name or "?", self.trip.frame or 0) or "")
end

-- ---- the trip (0x80010A68 / 0x80010920) ------------------------------------------------------------
function Map:modelRec(id)
  local nm = self.doc.names and self.doc.names[math.floor(id / 0x10000)]
  if not nm then return nil end
  for _, list in ipairs({ self.f.index and self.f.index.models or {}, self.f.index and self.f.index.rooms or {} }) do
    for _, rec in ipairs(list) do if rec.archive == nm.archive and rec.name == nm.name then return rec end end
  end
  return nil
end

function Map:startTrip(from, to)
  local A = require("src.colosseum.field.FieldActor")
  local rowTo = self.dests[to]
  local terrainId = rowTo and rowTo.terrain or 0
  local forest = math.floor(terrainId / 0x10000) ~= 0x1B4A
  local p1, p2 = self.pts and self.pts[from], self.pts and self.pts[to]
  local ang = (p1 and p2) and math.atan2(p2[2] - p1[2], p2[1] - p1[1]) or 0
  local r = (self.opts.rnd or love.math.random)(0, 1)
  local k = M.tripRow(r, ang)
  local mv = self.doc.moves and self.doc.moves[forest and "forest" or "desert"]
  local row = mv and mv[k]
  local story = (self.st.vals and self.st.vals[964]) or 0
  local vk = M.vehicleOf(story, self.doc.ms68, false, 0)
  local veh = self.doc.vehicles and self.doc.vehicles[vk]
  local trip = { k = k, forest = forest, vk = vk, frame = 0, fade = 1, to = to, acc = 0 }
  local tRec = self:modelRec(terrainId)
  if tRec then
    local ok, m = pcall(A.model, self.f, tRec)
    if ok and m and m.mesh then trip.terrain = A.new(m, nil, 0, 0, 0, 0); trip.terrain.clip = A.clip(m, 1) or false end
  end
  local vRec = veh and self:modelRec(veh.model)
  if vRec then
    local ok, m = pcall(A.model, self.f, vRec)
    if ok and m and m.mesh then trip.vehicle = A.new(m, nil, 0, 0, 0, 0); trip.vehicle.clip = A.clip(m, M.TRIP.vehicleClip + 1) or false end
  end
  trip.rig = row and self.doc.rigs and self.doc.rigs[math.floor(row.null / 0x10000)]
  trip.joint = row and row.joint or 1
  trip.name = row and self.doc.rigNames and self.doc.rigNames[math.floor(row.null / 0x10000)]
  local okC, cams = pcall(self.cache.loadLua, self.cache, require("src.colosseum.EventCamera").PATH)
  trip.cam = okC and type(cams) == "table" and row and cams[math.floor(row.cam / 0x10000)] or nil
  local c0 = trip.rig and trip.rig.clips and trip.rig.clips[M.TRIP.nullClip]
  trip.frames = c0 and c0.frames or 150
  trip.engine = vk >= 4 and M.SND.engine4 or M.SND.engine
  self:sound(trip.engine)
  self.trip = trip
  self.phase = "trip"
  M.stats.trips = M.stats.trips + 1
  if self.win then pcall(require("src.xd.Xd21Win").close, self.win) end
end

function Map:updateTrip(dt)
  local tr = self.trip
  tr.fade = math.max(0, tr.fade - dt / M.TRIP.fade)
  tr.acc = tr.acc + dt
  while tr.acc >= M.TICK do
    tr.acc = tr.acc - M.TICK
    tr.frame = tr.frame + M.RATE
    if tr.vehicle and tr.vehicle.clip then tr.vehicle.frame = (tr.vehicle.frame + M.RATE) % math.max(1, tr.vehicle.clip.frames) end
    if tr.terrain and tr.terrain.clip then tr.terrain.frame = (tr.terrain.frame + M.RATE) % math.max(1, tr.terrain.clip.frames) end
  end
  if not tr.ended and tr.frame >= tr.frames - M.TRIP.tail then
    tr.ended = true
    pcall(function() require("src.xd.Xd19Audio").stop(tr.engine) end)
    self.choiceSlot = tr.to
    self.phase = "out"
    self.fade = 1
    self.finished = true
    if self.opts.onDone then self.opts.onDone(self:choice(), self) end
  end
end

function Map:drawTrip(L)
  local g = love.graphics
  local tr = self.trip
  local vw, vh = math.max(16, math.floor(L.view.w)), math.max(16, math.floor(L.view.h))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then self.canvas = g.newCanvas(vw, vh, { dpiscale = 1 }) end
  local MM = require("src.colosseum.render.ModelMesh")
  local ex, ey, ez, ax, ay, az, fov = 0, 100, 300, 0, 0, 0, 40
  if tr.cam then ex, ey, ez, ax, ay, az, fov = require("src.colosseum.EventCamera").at(tr.cam, tr.frame) end
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(fov or 40), vw / vh, math.max(0.5, (tr.cam and tr.cam.near) or 1), math.min(60000, (tr.cam and tr.cam.far) or 40000))
  local vp = MM.mul4(proj, view)
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  if tr.terrain then pcall(tr.terrain.draw, tr.terrain, vp, view, { flipY = -1, texMatrix = true }) end
  if tr.vehicle and tr.rig then
    local X16 = require("src.xd.Xd16Import")
    local x, y, z, yaw = X16.at(tr.rig, M.TRIP.nullClip, tr.joint, tr.frame)
    if x then tr.vehicle.x, tr.vehicle.y, tr.vehicle.z, tr.vehicle.facing = x, y, z, yaw end
    pcall(tr.vehicle.draw, tr.vehicle, vp, view, { flipY = -1, texMatrix = true })
  end
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, L.view.x, L.view.y)
  if tr.fade > 0 then g.setColor(0, 0, 0, tr.fade); g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight()) end
  g.setColor(1, 1, 1, 1)
end

function Map:release()
  if self.mesh and self.mesh.release then pcall(self.mesh.release, self.mesh) end
  if self.canvas then pcall(self.canvas.release, self.canvas) end
  pcall(function() if self.trip and self.trip.engine then require("src.xd.Xd19Audio").stop(self.trip.engine) end end)
end

-- ---- 40.60 (slot): the map in mode 1 (0x8005EE90; RECONSTRUCTED: the script waits on the screen over
-- the field instead of the disc's floor round trip) -----------------------------------------------
function M.natives(s, nat)
  nat[40] = nat[40] or {}
  if nat[40][60] then return end
  nat[40][60] = function(_, th, n)
    local v = n.top(1)
    local slot = v and type(v.v) == "number" and v.v or 0
    if not (s.f and M.available(s.f)) then return 0 end
    return s:wait(th, "menu", function(w)
      local ok = M.openOver(s.f, { mode = 1, slot = slot % 0x10000, onDone = function() w.closed = true end })
      if not ok then w.closed = true end
    end, function(w) return w.closed end)
  end
end
function M.installNatives(field)
  local okX, XS = pcall(require, "src.xd.XdFieldScripts")
  if okX and type(XS) == "table" and not XS._xd23map then
    XS._xd23map = true
    local oNat = XS.natives
    XS.natives = function(self) local nat = oNat(self); pcall(M.natives, self, nat); return nat end
  end
  local s = field and field.scripts
  local vm = s and s.vm
  if vm and type(vm.natives) == "table" and not rawget(vm.natives, "_xd23map") then
    rawset(vm.natives, "_xd23map", true)
    pcall(M.natives, s, vm.natives)
  end
end

-- the map over field f (f.battle's hook, as round 4's screen)
function M.openOver(f, opts)
  local ok, m = pcall(M.new, f, opts)
  if not ok or not m then return false, tostring(m) end
  local onDone = opts.onDone
  m.opts.onDone = function(choice, me)
    f.battle = nil
    pcall(me.release, me)
    if onDone then onDone(choice, me) end
  end
  require("src.colosseum.field.FieldBattle18").hookField(f)
  f.battle = m
  return true, m
end

pcall(function() local F = require("src.xd.Xd46Font"); F.wrap(Map, "draw"); F.wrap(Map, "drawTrip") end) -- xd46m: the game's font (Xd46Font)
return M
