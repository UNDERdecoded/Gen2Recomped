-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EVENT ROOMS IN THE FIELD (round 34): the train rides.
--
-- An event room (Ev34Import: a script and one scene DAT, no REL, no
-- collision) is entered by native 95 like any floor. The port plays it over
-- the room Wes was in, without loading it as a walkable room:
--   * the floor row's functions run as the floor manager runs them (FORMATS
--     "The floor table"): Sound, Modify, Pre at once, then Main as a thread;
--     Post when its 95 leaves;
--   * the scene's model sets are drawn as skinned models at the origin, the
--     scene's own camera is the view (native 42 starts it, 46 waits for it);
--   * the next 95 goes to the next event room, or to a walkable floor
--     through the port's warp (Warp24) - and native 94 there answers the
--     event room's floor id, as the train's setup expects (M4_train_1F fn 2:
--     came from 139 / 141 = which station the train is at).
-- NATIVES (start.dol, arguments after the native number; refs: Ev34Import):
--   114 (ref, on)         0x801CB954: a model set's object shown / hidden (0x800E4014)
--   115 (ref, clip, frame, loop) 0x801CB834: play the set's clip from a frame
--   117 (ref, wait)       0x801CB708: wait for the clip's end (wait = 1), or "has it ended"
--   190 / 191 / 193       0x801C9E7C / 0x801C9DC4 / 0x801C9CDC: the same three
--                         for a light set (kind 0x16)
--   70 (s, id, 1, ref, joint) a character rides a set's joint (Wes in the
--                         train); 59 / 60 then set his offset / turn there
--   50 (s, id, on)        show / hide a character (100 Wes, 101 the partner)
--   42 (1, ref, 0, 0) / 46 (1) the scene's camera, its wait
-- RECONSTRUCTED: the room set (the set no 0x10 ref names) plays its clip in
-- a loop from the start (the floor loader's own map animation is not read);
-- lights are not drawn (the port draws no room lights): 190-193 keep their
-- timing only; 59's offset is in the joint's space, 60's turn is about y.

local VM = require("src.colosseum.ScriptVM")
local Actor = require("src.colosseum.field.FieldActor")
local MM = require("src.colosseum.render.ModelMesh")
local EC = require("src.colosseum.EventCamera")
local EvI = require("src.colosseum.Ev34Import")

local M = {}
M.HZ = 60
-- round 37: the rates the natives set (start.dol): 115 clips 0x800EC9DC(r2 - 0x5550), 191 light sets
-- 0x800DCAF0(r2 - 0x5598), 42 the camera 0x80176E0C -> 0x800D18FC(r2 - 0x5F70): 0.5 on the USA disc, per 60 Hz tick
M.CLIP_RATE, M.LIGHT_RATE, M.CAM_RATE = 0.5, 0.5, 0.5
M.N = { ROOM = 95, SHOW = 114, PLAY = 115, WAITCLIP = 117, LSHOW = 190, LPLAY = 191, LWAIT = 193,
  RIDE = 70, PLACE = 59, TURN = 60, CHAR = 50, CAM = 42, CAMWAIT = 46, SLEEP = 157 }
M.PLAYER, M.PARTNER = 100, 101
M.WAIT_CAP = 60 * 60 -- a wait never lasts more than a minute of frames (logged when it gives up)
M.stats = { started = 0, finished = 0, natives = {}, waitsCapped = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- ---- cache docs ------------------------------------------------------------------------
function M.doc(f)
  if f._ev34doc == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, EvI.PATH)
    f._ev34doc = ok and type(v) == "table" and v or false
  end
  return f._ev34doc or nil
end

function M.floors(f)
  if f._ev34floors == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Floor21").PATH)
    f._ev34floors = ok and type(v) == "table" and v.floors or false
  end
  return f._ev34floors or nil
end

-- the event room for a floor id: archive, room doc, floor row
function M.eventFor(f, rid)
  local floors, doc = M.floors(f), M.doc(f)
  local fl = floors and floors[rid]
  local room = fl and doc and doc.rooms and doc.rooms[fl.archive]
  if room then return fl.archive, room, fl end
  return nil
end

-- ---- the player of one event room --------------------------------------------------------
local P = {}
P.__index = P

function M.start(f, rid, archive, room, floor)
  local bytes = f.cache:read(room.script)
  if not bytes then return nil, "script missing" end
  local self = setmetatable({ f = f, rid = rid, archive = archive, room = room, floor = floor, acc = 0,
    sets = {}, lights = {}, waits = {}, t = 0, frames = 0, log = {} }, P)
  -- the model sets (index = set number, 1-based; refs use n = set - 1)
  for si, rec in pairs(room.sets or {}) do
    local m = Actor.model(f, rec)
    if m.mesh then
      local a = Actor.new(m, nil, 0, 0, 0, 0)
      a.clip, a.clipIx, a.frame, a.role = false, nil, 0, "event"
      self.sets[si] = { a = a, shown = true, playing = false, loop = false, rec = rec }
    end
  end
  self.vm = VM.new(bytes, { natives = self:natives(), name = archive, log = function(l) self:note(l) end })
  if not self.vm then return nil, "script did not parse" end
  M.stats.started = M.stats.started + 1
  f._ev34 = self
  -- the named sets: whatever no 0x10 ref names is the room, looping (RECONSTRUCTED)
  local named = {}
  for _, v in pairs(self:refsInScript()) do named[v] = true end
  for si, s in pairs(self.sets) do
    if not named[si] and s.a.m.anims then self:play(s, 1, 0, true) end
  end
  local sct = floor and floor.sct or {}
  local L = { [0] = 0, [1] = 1, [2] = 0 }
  for _, k in ipairs({ "sound", "modify", "pre" }) do
    if sct[k] then self.vm:call(sct[k], L, { tag = k }) end
  end
  if sct.main then self.main = self.vm:spawn(sct.main, L, { tag = "main" }) end
  self.post = sct.post
  if f.host and f.host.log then pcall(f.host.log, f.host, ("[ev34] %s (floor %d) started"):format(archive, rid)) end
  return self
end

-- the set numbers the script's 0x10 refs name (scan of its push constants)
function P:refsInScript()
  local out, s = {}, self.vm.s
  for i = 1, #s - 5 do
    if s:byte(i) == 0x08 and s:byte(i + 1) == 2 then
      local a, b, c, d = s:byte(i + 2, i + 5)
      local v = ((a * 256 + b) * 256 + c) * 256 + d
      local fid, kind, n = EvI.ref(v)
      if fid == self.room.fileId and kind == EvI.KIND.SET then out[#out + 1] = n + 1 end
    end
  end
  return out
end

function P:note(line)
  if #self.log < 64 then self.log[#self.log + 1] = line end
  local f = self.f
  if f.host and f.host.log then pcall(f.host.log, f.host, "[ev34] " .. line) end
end

function P:play(s, clipIx, frame, loop)
  local c = Actor.clip(s.a.m, clipIx)
  if not c then s.playing = false; return end
  s.a.clip, s.a.clipIx, s.a.frame = c, clipIx, frame or 0
  s.playing, s.loop = true, loop and true or false
end

-- the object a ref names: { kind = "set" | "light" | "camera", s / n }
function P:object(ref)
  local fid, kind, n = EvI.ref(ref)
  if fid ~= self.room.fileId then return nil end
  if kind == EvI.KIND.SET then return { kind = "set", s = self.sets[n + 1] } end
  if kind == EvI.KIND.LIGHT then
    local l = self.lights[n]
    if not l then l = { n = n, frames = (self.room.lights or {})[n] or 0, t = 0, playing = false, shown = false }; self.lights[n] = l end
    return { kind = "light", l = l }
  end
  if kind == EvI.KIND.CAMERA then return { kind = "camera" } end
  return { kind = "other" }
end

function P:wait(th, why, cond)
  if cond() then return 0 end
  self.waits[#self.waits + 1] = { th = th, why = why, cond = cond, n = 0 }
  return VM.block(th, why)
end

function P:natives()
  local t = {}
  local selfRef = self
  local f = self.f
  -- the field's table for everything the event rooms share with rooms (music, sounds, flags)
  local ok, base = pcall(function() return f.scripts:natives() end)
  if ok and type(base) == "table" then for k, v in pairs(base) do t[k] = v end end
  local N = M.N
  local function h(n, fn)
    t[n] = function(vm, th, a, recv)
      M.stats.natives[n] = (M.stats.natives[n] or 0) + 1
      return fn(vm, th, a, recv)
    end
  end
  h(N.SHOW, function(_, _, a)
    local o = selfRef:object(a[2])
    if o and o.s then o.s.shown = num(a[3]) ~= 0 end
    return 0
  end)
  h(N.PLAY, function(_, _, a)
    local o = selfRef:object(a[2])
    if o and o.s then selfRef:play(o.s, num(a[3]) + 1, num(a[4]), num(a[5]) ~= 0) end
    return 0
  end)
  h(N.WAITCLIP, function(_, th, a)
    local o = selfRef:object(a[2])
    local s = o and o.s
    local function ended() return not (s and s.playing) end
    if num(a[3]) == 0 then return ended() and 1 or 0 end
    return selfRef:wait(th, "clip", ended)
  end)
  h(N.LSHOW, function(_, _, a)
    local o = selfRef:object(a[2])
    if o and o.l then o.l.shown = num(a[3]) ~= 0 end
    return 0
  end)
  h(N.LPLAY, function(_, _, a)
    local o = selfRef:object(a[2])
    if o and o.l then o.l.t, o.l.playing, o.l.loop = num(a[4]), true, num(a[5]) ~= 0 end
    return 0
  end)
  h(N.LWAIT, function(_, th, a)
    local o = selfRef:object(a[2])
    local l = o and o.l
    local function ended() return not (l and l.playing) end
    if num(a[3]) == 0 then return ended() and 1 or 0 end
    return selfRef:wait(th, "light", ended)
  end)
  h(N.RIDE, function(_, _, a)
    -- (s, id, 1, ref, joint): the last two arguments
    local n = #a
    local o = selfRef:object(a[n - 1])
    if num(a[3]) == M.PLAYER and o and o.s then
      selfRef.ride = { s = o.s, joint = num(a[n]) + 1, pos = { 0, 0, 0 }, turn = 0 }
    end
    return 0
  end)
  h(N.PLACE, function(_, _, a)
    if num(a[3]) == M.PLAYER and selfRef.ride then selfRef.ride.pos = { num(a[4]), num(a[5]), num(a[6]) } end
    return 0
  end)
  h(N.TURN, function(_, _, a)
    if num(a[3]) == M.PLAYER and selfRef.ride then selfRef.ride.turn = num(a[5]) end
    return 0
  end)
  h(N.CHAR, function(_, _, a)
    if num(a[3]) == M.PLAYER then selfRef.wesShown = num(a[4]) ~= 0 end
    return 0
  end)
  h(N.CAM, function(_, _, a)
    if selfRef.room.cam then selfRef.cam = { t = 0 } else selfRef:note("no camera in the scene") end
    return 0
  end)
  h(N.CAMWAIT, function(_, th)
    return selfRef:wait(th, "camera", function() return not selfRef.cam or selfRef.cam.done end)
  end)
  h(N.ROOM, function(_, th, a)
    selfRef:leave(num(a[2]), num(a[3]))
    th.state = "done"
    return 0
  end)
  return t
end

-- 95 inside an event room: Post, then the next floor
function P:leave(rid, entry)
  if self.leaving then return end
  self.leaving = { rid = rid, entry = entry }
  if self.post then self.vm:call(self.post, { [0] = 0, [1] = 1, [2] = 0 }, { tag = "post" }) end
  M.stats.finished = M.stats.finished + 1
  local f = self.f
  local archive, room, floor = M.eventFor(f, rid)
  if archive then
    f._ev34 = nil
    local nxt, err = M.start(f, rid, archive, room, floor)
    if not nxt then self:note("next event room " .. archive .. ": " .. tostring(err)) end
    return
  end
  -- a walkable floor: the port's warp; this scene stays drawn until the room loads
  f._ev34prev = self.rid
  local W = require("src.colosseum.field.Warp24")
  if not W.change(f, rid, entry) then
    self:note(("floor %d is not a room the port can load"):format(rid))
    f._ev34 = nil
  end
end

function P:step()
  -- waits
  local keep = {}
  for _, w in ipairs(self.waits) do
    w.n = w.n + 1
    if w.cond() then self.vm:resume(w.th, 1)
    elseif w.n >= M.WAIT_CAP then
      M.stats.waitsCapped = M.stats.waitsCapped + 1
      self:note(("wait '%s' gave up after %d frames"):format(w.why, w.n))
      self.vm:resume(w.th, 1)
    else keep[#keep + 1] = w end
  end
  self.waits = keep
  if not self.leaving then self.vm:update() end
end

function P:update(dt)
  self.t = self.t + dt
  -- clips, lights, camera advance at 60 a second
  for _, s in pairs(self.sets) do
    local c = s.playing and s.a.clip
    if c then
      local last = math.max(0, c.frames - 1)
      s.a.frame = s.a.frame + dt * Actor.FPS * M.CLIP_RATE -- round 37: the native's rate
      if s.a.frame >= last then
        if s.loop then s.a.frame = s.a.frame % math.max(1, c.frames) else s.a.frame = last; s.playing = false end
      end
    end
  end
  for _, l in pairs(self.lights) do
    if l.playing then
      l.t = l.t + dt * M.HZ * M.LIGHT_RATE -- round 37
      if l.t >= l.frames then if l.loop then l.t = 0 else l.playing = false end end
    end
  end
  local cam = self.cam
  if cam and not cam.done then
    cam.t = cam.t + dt * M.HZ * M.CAM_RATE -- round 37
    if cam.t >= (self.room.cam.frames or 0) then cam.t = self.room.cam.frames or 0; cam.done = true end
  end
  local p = self.f.player
  if p then p:update(dt) end
  self.acc = math.min(self.acc + dt, 4 / M.HZ)
  while self.acc >= 1 / M.HZ do
    self.acc = self.acc - 1 / M.HZ
    self.frames = self.frames + 1
    self:step()
  end
end

-- the view: the scene's camera at its frame (frame 0 before 42)
function P:camera(vw, vh, far)
  local cam = self.room.cam
  if not cam then return nil end
  local fr = self.cam and self.cam.t or 0
  local ex, ey, ez, ax, ay, az, fov = EC.at(cam, fr)
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local near = (cam.near and cam.near > 0) and cam.near or 2
  local farV = math.max(far or 4000, cam.far or 0)
  return MM.mul4(MM.perspective(math.rad(fov), vw / vh, near, farV), view), view
end

-- Wes on his joint: jointWorld * T(pos) * Ry(turn)
function P:rideMatrix() return M.rideMatrixOf(self) end
function M.rideMatrixOf(self)
  local r = self.ride
  local sk = r and r.s.a.m.mesh and r.s.a.m.mesh.skin and r.s.a.m.mesh.skin.skeleton
  local w = sk and sk.world[r.joint]
  if not w then return nil end
  local th = math.rad(r.turn or 0)
  local c, s = math.cos(th), math.sin(th)
  local L = { c, 0, s, r.pos[1], 0, 1, 0, r.pos[2], -s, 0, c, r.pos[3], 0, 0, 0, 1 }
  local J = { w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[9], w[10], w[11], w[12], 0, 0, 0, 1 }
  return MM.mul4(J, L)
end

function P:draw(vp, view, opts)
  local n = 0
  local ordered = {}
  for si, s in pairs(self.sets) do ordered[#ordered + 1] = si end
  table.sort(ordered)
  for _, si in ipairs(ordered) do
    local s = self.sets[si]
    local a = s.a
    if s.shown then
      if a.clip then
        -- a stopped clip holds its last frame
        n = n + (a:draw(vp, view, opts) or 0)
      else
        n = n + (a:draw(vp, view, opts) or 0)
      end
    elseif self.ride and self.ride.s == s and a.m.mesh and a.m.mesh.skin then
      a.m.mesh:setPose(a.clip or nil, a.frame) -- the joint Wes rides still moves
    end
  end
  local p = self.f.player
  local W = self.wesShown ~= false and self:rideMatrix()
  if p and W and p.m.mesh then
    local mesh = p.m.mesh
    if mesh.skin then mesh:setPose(p.clip, p.frame) end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.view = MM.mul4(view, W)
    o.lights = p.m.rec.lights
    o.noSort = true
    mesh:draw(MM.mul4(vp, W), o)
  end
  return n
end

-- ---- the field's hooks -------------------------------------------------------------------
function M.wrapField(f)
  if f._ev34wrapped then return end
  f._ev34wrapped = true
  local oUpdate, oDraw3d, oUnload = f.update, f.draw3d, f.unloadRoom
  f.update = function(self, dt)
    local ev = self._ev34
    if ev and not ev.leaving then
      pcall(require("src.colosseum.ColosseumAudio").update)
      ev:update(math.min(dt, 1 / 20))
      return
    end
    if ev and ev.leaving then ev:update(math.min(dt, 1 / 20)) end
    return oUpdate(self, dt)
  end
  f.draw3d = function(self, L)
    local ev = self._ev34
    if not ev then return oDraw3d(self, L) end
    local scale = (self.SCALES or {})[self.scaleIx] or 1
    local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
    if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
      self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
    end
    local g = love.graphics
    g.push("all")
    g.setCanvas({ self.canvas, depth = true })
    require("src.colosseum.render.gfx.Gfx").bind(self, "event") -- gfx: graphics settings target (MSAA / HDR / depth texture)
    g.clear(0, 0, 0, 1, true, 1)
    local before = g.getStats()
    local vp, view = ev:camera(vw, vh, self.far)
    if vp then ev:draw(vp, view, { flipY = -1, texMatrix = true }) end
    local after = g.getStats()
    self.stats3d = { drawcalls = after.drawcalls - before.drawcalls }
    require("src.colosseum.render.gfx.Gfx").finish(self, vp, view) -- gfx: shadows / post-processing
    g.setCanvas()
    g.pop()
    g.setColor(1, 1, 1)
    self.canvas:setFilter("linear", "linear")
    g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
  end
  f.unloadRoom = function(self, ...)
    local r = oUnload(self, ...)
    if self._ev34prev then
      -- native 94 in the next room: the event floor came before it
      self.prevRid = self._ev34prev
      self._ev34prev = nil
      self._ev34 = nil
    end
    return r
  end
end

function M.install(scripts, t)
  local f = scripts.f
  if not f then return end
  M.wrapField(f)
  local o95 = t[M.N.ROOM]
  t[M.N.ROOM] = function(vm, th, a, recv)
    local rid = num(a[2])
    local archive, room, floor = M.eventFor(f, rid)
    if archive and not f._ev34 then
      local ev, err = M.start(f, rid, archive, room, floor)
      if ev then return 0 end
      scripts:log(("event room %s: %s"):format(archive, tostring(err)))
    end
    if o95 then return o95(vm, th, a, recv) end
    return 0
  end
end

function M.hudLine(f)
  local ev = f and f._ev34
  if not ev then return nil end
  return ("EVENT %s floor %d  frame %d  cam %s  waits %d"):format(ev.archive, ev.rid, ev.frames,
    ev.cam and ("%.0f/%d"):format(ev.cam.t, ev.room.cam and ev.room.cam.frames or 0) or "-", #ev.waits)
end

return M
