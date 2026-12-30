-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (round 39 r3, -- xd39o3): A SCENE FILE'S LIGHTS. No game data here.
--
-- FROM CODE: native 38.58 (file ref) (0x801C1710 -> 0x8002DA60) opens the file's `scene_data`, and registers each
-- light set of its +0x08 list (0x80105BC0, keyed by the ref | set) as the scene's lights; 38.59 (0x8002D9D4 ->
-- 0x8002EE00) takes the same file's sets. The opening calls them on each cam_light_NN DAT (FORMATS "Round 15": the
-- camera's file asked for as 0x04). Those DATs carry four lights each: the sunset key of scene 1, the night of the
-- others - the sea and the sky are lit by them too (the room's materials marked lit), so they also make the night sky.
-- The lights ride with the camera in the cache (Xd15Import, cache 29: cam.lights = GfxLightsImport.read's record).
-- DRAWN: while a floor holds them, the room and every character draw with them (GfxLights.classic: the ambient + the
-- three brightest infinite lights) instead of their own model lights. Cleared when the floor changes.
-- RECONSTRUCTED: 38.58 and 38.59 both set the lights (the difference of 0x8002EE00 not read); 44.16 / 44.17 (the
-- lights asked for by kind 0x16 + k) are logged, not modelled; the point / spot lights of the sets are not drawn.

local M = { ON = true }
M.stats = { applied = 0, missing = 0 }

-- The cam_light sets are an ambient + POINT lights whose distance attenuation is all but none (k = 1, 0, ~1e-10:
-- the sun 9,000 units out, the night's key and fill over the ship). CmdlMesh's classic path lights with an ambient
-- + three infinite lights, so each point becomes an infinite light from the lit spot toward it, its colour divided by
-- k0 + k1 d + k2 d^2 (GX's distance attenuation) - per character at its own place, for the room at the camera's eye.
local function lum(r, g, b) return 0.299 * r + 0.587 * g + 0.114 * b end

-- (pure) the lights of a GfxLightsImport record seen from (x, y, z): CmdlMesh's opts.lights
function M.at(rec, x, y, z)
  if type(rec) ~= "table" then return nil end
  local list = {}
  for _, l in ipairs(rec.inf or {}) do
    if not l.hidden then list[#list + 1] = { l[1], l[2], l[3], l[4], l[5], l[6] } end
  end
  for _, p in ipairs(rec.pts or {}) do
    if not p.hidden then
      local dx, dy, dz = p[1] - (x or 0), p[2] - (y or 0), p[3] - (z or 0)
      local d = math.sqrt(dx * dx + dy * dy + dz * dz)
      if d > 1e-3 then
        local k = p.k or { 1, 0, 0 }
        local att = 1 / math.max(1e-6, (k[1] or 1) + (k[2] or 0) * d + (k[3] or 0) * d * d)
        att = math.min(1, att)
        list[#list + 1] = { dx / d, dy / d, dz / d, p[4] * att, p[5] * att, p[6] * att }
      end
    end
  end
  table.sort(list, function(a, b) return lum(a[4], a[5], a[6]) > lum(b[4], b[5], b[6]) end)
  local inf = {}
  for i = 1, math.min(3, #list) do if lum(list[i][4], list[i][5], list[i][6]) > 0.004 then inf[#inf + 1] = list[i] end end
  local a = rec.amb or { 0, 0, 0 }
  return { amb = { a[1], a[2], a[3] }, inf = inf, xd39 = true }
end

-- (pure) a camera record's lights as CmdlMesh's opts.lights seen from (x, y, z) (nil when it has none); the
-- table carries `rec` and `at` so each character is lit from its own place (FieldActor)
function M.lightsOf(cam, x, y, z)
  if type(cam) ~= "table" or type(cam.lights) ~= "table" then return nil end
  local l = M.at(cam.lights, x, y, z)
  l.rec = cam.lights
  l.at = function(self, ax, ay, az) local o = M.at(self.cur or self.rec, ax, ay, az); return o end -- xd39o5: the sets' clips at the scene's frame
  return l
end

-- xd39o5: THE SETS' CLIPS. Each cam_light DAT's sets 1 - 3 carry clip 0 (GfxLightsImport.readClips: colour + place
-- keys over the camera's frames): the key / fill lights travel with the ship (scene 10: +223 units in z over 61 frames)
-- and change colour (scene 10's set 3: black -> red from frame 40 (the pilot's eye); scene 11's set 2: black -> white at
-- frames 68 - 75 (the dome's flash)). Held still, the lights stayed behind the subjects (scene 10's pilot dark) or full
-- white all scene (scene 11's ship). Played here at the scene camera's frame (FieldEventCam's t; its last frame while
-- held) through GfxLights.animate. The script asks for them: 44.16 (ref | 0x16 + set, ...) then 44.17 (ref | set, 0, 0,
-- 1, ..) for sets 1 - 3 just before 38.17 / 33.27 (log). RECONSTRUCTED: 44.17's args read as (clip 0, frame 0, ?) and its
-- clock taken as the camera's (the sets' clip ends equal the cameras' frame counts); held at the end, not looped.
M.ANIM = true
function M.animated(rec, t)
  if not (M.ANIM and type(rec) == "table" and type(rec.clips) == "table") then return rec end
  local reqs = {}
  for set in pairs(rec.clips) do reqs[#reqs + 1] = { set = set, clip = 0, t = t or 0, loop = false } end
  local ok, out = pcall(require("src.colosseum.render.gfx.GfxLights").animate, rec, reqs)
  return ok and out or rec
end

-- per frame: the room's copy from the camera's eye (the sea and the sky)
function M.step(s)
  local l = s.f and s.f.lights39
  if not (l and l.rec) then return end
  local ec = s.cut and s.cut.evcam
  if ec and ec.t then l.t39 = ec.t elseif l.t39 == nil then l.t39 = 0 end -- xd39o5: the scene's frame (held at the end)
  l.cur = M.animated(l.rec, l.t39)
  local c = s.cut and s.cut.cam
  local p = c and c.pos
  if p then
    local o = M.at(l.cur or l.rec, p[1], p[2], p[3])
    l.amb, l.inf = o.amb, o.inf
  end
end

-- the camera of a file ref in the cache (nil = none)
function M.camOf(f, ref)
  local EC = require("src.colosseum.EventCamera")
  local id = EC.ref(ref)
  local okC, cams = pcall(require("src.colosseum.field.FieldEventCam").cameras, f)
  return okC and cams and id and cams[id] or nil
end

function M.apply(s, ref)
  if not M.ON then return 0 end
  local cam = M.camOf(s.f, ref)
  local l = M.lightsOf(cam)
  if l then
    s.f.lights39 = l
    M.stats.applied = M.stats.applied + 1
  else
    M.stats.missing = M.stats.missing + 1
    if not s.xd39lightsSaid then s.xd39lightsSaid = true; s:log(("38.58: file 0x%08X has no lights in this cache (cache 29+)"):format(tonumber(ref) or 0)) end
  end
  return 0
end

-- THE SKY. FROM CODE: 45.19 (object, clip, frame, loop) (0x801BA48C -> 0x801C960C) sets an object's clip (0x800F399C),
-- its frame (0x800F3524 / 0x800F222C) and its loop mode (0x800F3770 (loop != 0)). The opening calls it on one object
-- before each scene: clip 0 looping in scene 1, clip 0 once in scene 2, clip 1 in scene 3, clip 2 from scene 4 on -
-- the opening room DAT's animated set (the sea and the sky: FieldProps' prop, which PropAnim loops on its first clip:
-- the sunset sky stayed up until scene 15). Applied to the opening floor's props (RECONSTRUCTED: the object handle
-- 0x1F200400 is taken to be that set; 45.16 / 45.18 not read).
M.SKY_FLOORS = { opening_event = true }
-- xd39o4: the opening room (f.room, one set, the sea + the sky dome) has THREE material clips of 350 frames (its
-- .cman: set 1, k 1 / 2 / 3: the sky / sea TObjs' UV moves and colours - the sunset, the dusk, the night). The room
-- loader loops k 1 (MatAnim.ambient); 45.19 picks the clip, its start frame and loop mode. Held on the mesh as
-- cm._maHold (MatAnim.ambient then leaves it alone) and stepped here at the room rate (0.5 frames a tick).
M.ROOM_RATE = 30
M.ROOM_YAW_SIGN = -1
function M.hold45(cm, clip, frame, loop, now)
  local ma = cm and cm.matAnim
  if not (ma and ma.doc and ma.doc.bySet) then return false end
  local ci = ma.doc.bySet[1] and ma.doc.bySet[1][(clip or 0) + 1]
  if not ci then return false end
  ma.static61 = true -- as MatAnim.ambient: a room's opaque parts keep their alpha
  cm._maHold = { clip = ci, k = (clip or 0) + 1, frame0 = frame or 0, loop = loop and true or false, t0 = now or 0, list = { ci, frame or 0 } }
  return true
end
-- (pure) the held clip's frame at `now` (seconds)
function M.frame45(cm, now)
  local h = cm and cm._maHold
  if not h then return nil end
  local c = cm.matAnim and cm.matAnim.doc.clips[h.clip]
  local e = c and c.frames or 0
  local fr = h.frame0 + math.max(0, (now or 0) - h.t0) * M.ROOM_RATE
  if e > 0 then if h.loop then fr = fr % e else fr = math.min(fr, e) end end
  h.list[2] = fr
  return fr
end
-- the room's JOINT clip k (its .canm: 3 clips of 350 frames - the clip changes the sky: the three material clips are
-- the same sea scroll). A skinned room is posed with it (CmdlMesh:setPose; MatAnim.posed then follows with material
-- clip k at the same frame). Decoded once per room and clip.
function M.jointClip(f, k)
  local rec = f and f.rec
  if not (rec and rec.anim and f.room and f.room.skin) then return nil end
  f.xd45clips = f.xd45clips or {}
  local c = f.xd45clips[k]
  if c == nil then
    local Canm = require("src.colosseum.CanmFormat")
    local ok, d = pcall(function()
      local bytes = Canm.decompress(f.cache:read(rec.anim))
      local parsed = bytes and Canm.parse(bytes)
      return parsed and k >= 1 and k <= #parsed.clips and Canm.decodeClip(parsed, k) or false
    end)
    c = ok and d or false
    -- the clips turn the sky dome (joint 5) 1.22 rad round y in clips 2 / 3: the sunset side goes out of the scenes'
    -- views. Played as decoded, the dome turned the other way and the sun stayed in view in scenes 6, 10 - 15. The
    -- port's room mesh is mirrored against the game's (port x = game z, z = -game x): a yaw is negated
    -- (RECONSTRUCTED, checked by eye against Dolphin's scenes 3 - 15: night skies with the turn negated).
    if c and M.ROOM_YAW_SIGN == -1 then
      for _, chs in pairs(c.tracks or {}) do
        local t = chs[2]
        for _, key in ipairs(t and t.keys or {}) do key[2] = -(key[2] or 0); if key[3] then key[3] = -key[3] end end
      end
    end
    f.xd45clips[k] = c
  end
  return c or nil
end
function M.stepRoom(s)
  local cm = s.f and s.f.room
  if not (cm and cm._maHold) then return end
  local h = cm._maHold
  local fr = M.frame45(cm, require("src.colosseum.models.MatAnim").clock())
  local jc = cm.skin and M.jointClip(s.f, h.k)
  if jc then
    cm:setPose(jc, fr)
    M.stats.roomPosed = (M.stats.roomPosed or 0) + 1
  else
    require("src.colosseum.models.MatAnim").apply(cm, h.list)
  end
end
function M.clip45(s, clip, frame, loop)
  local f = s.f
  if not (f and f.rec and M.SKY_FLOORS[f.rec.archive or ""]) then return false end
  local PA = require("src.colosseum.models.PropAnim")
  local n = 0
  if f.room and M.hold45(f.room, clip, frame, loop, require("src.colosseum.models.MatAnim").clock()) then n = n + 1; M.stepRoom(s) end -- xd39o4
  M.stats.args45 = ("%s,%s,%s"):format(tostring(clip), tostring(frame), tostring(loop)) -- xd39o4
  M.stats.calls45 = M.stats.calls45 or {}
  if #M.stats.calls45 < 64 then table.insert(M.stats.calls45, M.stats.args45 .. " " .. tostring(M.stats.obj45)) end -- (the kit's log)
  for _, a in ipairs(f.props and f.props.actors or f.props and f.props.list or {}) do
    if a.m and require("src.colosseum.field.FieldActor").clip(a.m, (clip or 0) + 1) then
      PA.hold(a, clip or 0, false)
      a.frame = frame or 0
      if loop then a.loop, a.state = true, "loop" end
      n = n + 1
    end
  end
  M.stats.sky = (M.stats.sky or 0) + n
  return n > 0
end

-- xd39o5: OBJECT 0 = THE NEAR SEA. The opening archive's second "opening_event" model (type 4, 5 joints, skinned, the
-- room's sea textures; bounds y 10.8 - 16.2 over 400 x 800 units) has SIX clips of 122 / 51 / 133 / 250 / 64 / 119 frames
-- - exactly scenes 7 / 9 / 11 / 15 / 16 / 17's lengths. 45.19 (0, clip, frame, loop) before those scenes asks for them
-- (log: scene 7 clip 0, scene 11 clip 2): the waves round the ship and the swell the sailors swim in (scene 16: their
-- shoulders in the water). The port drew no such model (sea plane only: the sailors chest-high). It is drawn at the
-- origin (as the room) and plays the asked clip at the room rate, held at its end unless looped. RECONSTRUCTED: the
-- handle 0 = this model (45.16's object, file 0x2053_10), shown from its first clip on (45.18's flags not read).
M.SEA = true
function M.seaRec(f)
  for _, rec in ipairs(f and f.byName and f.byName.opening_event or {}) do
    if rec.type == 4 and rec.anim and rec.archive == "opening_event" then return rec end
  end
  return nil
end
function M.sea(s, clip, frame, loop)
  local f = s.f
  if not (M.SEA and f and f.rec and M.SKY_FLOORS[f.rec.archive or ""]) then return false end
  local FA = require("src.colosseum.field.FieldActor")
  local a = f.xd39sea
  if a == nil then
    local rec = M.seaRec(f)
    local okM, m = pcall(FA.model, f, rec)
    a = rec and okM and m and m.mesh and FA.new(m, nil, 0, 0, 0, 0) or false
    f.xd39sea = a
  end
  if not a then return false end
  local c = FA.clip(a.m, (clip or 0) + 1)
  if not c then return false end
  a.clip, a.clipIx, a.frame, a.seaLoop = c, (clip or 0) + 1, frame or 0, loop and true or false
  M.stats.sea = (M.stats.sea or 0) + 1
  return true
end
function M.stepSea(s, dt)
  local a = s.f and s.f.xd39sea
  if not (a and a.clip) then return end
  local e = math.max(1, a.clip.frames or 1)
  a.frame = (a.frame or 0) + (dt or 0) * M.ROOM_RATE
  if a.seaLoop then a.frame = a.frame % e else a.frame = math.min(a.frame, e) end
end
function M.drawSea(f, vp, view, opts)
  local a = f.xd39sea
  if a and a.clip then a:draw(vp, view, opts) end
end

-- xdopen27, FROM THE DISC (kit xd/open1 tools27/pe27: opening_event.fsys 0x2053 + room 0x1F20 MObjs) + RUN (o27e SEA27MAP):
-- scene 16's swell (JObj 4: render mode 0x600060F2 = XLU, no z update, VERTEX diffuse, alpha BOTH; no PEDesc -> GX BLEND
-- src-alpha; 4 TObjs all COLORMAP MODULATE / ALPHAMAP NONE, no TEV desc) has vertex alpha 1.0 round the sailors (posed
-- swell y 2.3 - 5.8 = their shoulders) -> in the game it is OPAQUE there (Dolphin: nothing below the shoulders). The port
-- multiplied the wave TEXEL alpha in (models/TexAlpha marks ALPHAMAP NONE only on opaque parts), so the swell drew
-- see-through and the bodies showed. sysdolphin's ALPHAMAP NONE: the texel alpha never reaches the TEV alpha, XLU or not.
-- TEXA27: the opening floor's translucent parts whose base map is ALPHAMAP NONE (the near sea + the room's XLU sea / sky
-- parts) draw with texel alpha 1 (GfxLayers' gxlNoTexA via p.noTexA27); blend / alpha test unchanged. XD opening only
-- (Colosseum never sets the flag). XD27TEXA=0 = before.
M.TEXA27 = not (os and os.getenv and os.getenv("XD27TEXA") == "0")
M.stats.texa27 = 0
function M.texA27(cm)
  if not (M.TEXA27 and type(cm) == "table" and cm.info and cm.info.materials and cm.parts) or cm._texa27 then return 0 end
  cm._texa27 = true
  local none = {}
  for _, mat in ipairs(cm.info.materials) do if mat.alphamap == 0 then none[(mat.first or 0) + 1] = true end end
  local n = 0
  for _, p in ipairs(cm.parts) do
    if none[p.first] and p.translucent and not p.noTexAlpha then p.noTexA27 = true; n = n + 1 end
  end
  M.stats.texa27 = M.stats.texa27 + n
  return n
end
function M.stepTexA27(s)
  local f = s and s.f
  if not (M.TEXA27 and f and f.rec and M.SKY_FLOORS[f.rec.archive or ""]) then return end
  if f.room and not f.room._texa27 then M.texA27(f.room) end
  local a = f.xd39sea
  if a and a.m and a.m.mesh and not a.m.mesh._texa27 then M.texA27(a.m.mesh) end
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  nat[38] = nat[38] or {}
  nat[38][58] = function(_, _, n) return M.apply(s, VM.num(n.top(1))) end
  nat[38][59] = function(_, _, n) return M.apply(s, VM.num(n.top(1))) end
  nat[45] = nat[45] or {}
  local o19 = nat[45][19]
  nat[45][19] = function(vm, th, n)
    do local o = n.top(1); local r = n.recv; M.stats.obj45 = ("%s/%s recv %s/%s"):format(tostring(type(o) == "table" and o.t or o), tostring(type(o) == "table" and o.v or ""), tostring(type(r) == "table" and r.t or r), tostring(type(r) == "table" and r.v or "")) end -- xd39o4 (log)
    -- xd39o4: the room's handle is the opening's object (0x1F200400); two calls (scenes 7, 11) pass 0 - not the room
    if M.ON and (VM.num(n.top(1)) or 0) ~= 0 and M.clip45(s, VM.num(n.top(2)), VM.num(n.top(3)), (VM.num(n.top(4)) or 0) ~= 0) then return 0 end
    if M.ON and (VM.num(n.top(1)) or 0) == 0 and M.sea(s, VM.num(n.top(2)), VM.num(n.top(3)), (VM.num(n.top(4)) or 0) ~= 0) then return 0 end -- xd39o5: object 0, the near sea
    return o19 and o19(vm, th, n) or 0
  end
end

-- xd39o20, FROM THE HARDWARE RULE (GX lights a vertex with its normal and the light both in view space: an HSD LObj's
-- world direction goes through the camera, the normal through the model's own matrix): M.at gives WORLD directions, but
-- CmdlMesh dots them with the MODEL-space normal - a turned character carried its lighting round with it (the key light
-- swung with the body). TURN20: the set (FieldActor's own lights39 choice, same spot) turned into the actor's model space
-- by its world matrix transposed (as Xd39BLight.forActor), through FieldActor's lights19 hook. XD20TURN=0 = before.
M.TURN20 = not (os and os.getenv and os.getenv("XD20TURN") == "0")
M.stats.turn20 = 0
function M.toModel(l, w)
  if type(l) ~= "table" or type(w) ~= "table" then return l end
  local inf = {}
  for i, d in ipairs(l.inf or {}) do
    local x, y, z = w[1] * d[1] + w[5] * d[2] + w[9] * d[3], w[2] * d[1] + w[6] * d[2] + w[10] * d[3], w[3] * d[1] + w[7] * d[2] + w[11] * d[3]
    local n = math.sqrt(x * x + y * y + z * z)
    if n > 1e-6 then x, y, z = x / n, y / n, z / n end
    inf[i] = { x, y, z, d[4], d[5], d[6] }
  end
  local o = {}
  for k, v in pairs(l) do o[k] = v end
  o.inf = inf
  return o
end
local function turn20(a, w, l39)
  local L = l39.at and l39:at(a.lit39 and a.lit39[1] or a.x, (a.lit39 and a.lit39[2] or a.y or 0) + 10, a.lit39 and a.lit39[3] or a.z) or l39 -- the spot FieldActor.draw uses
  M.stats.turn20 = M.stats.turn20 + 1
  return M.toModel(L, w)
end

function M.install(XS)
  if XS._xd39lights then return end
  XS._xd39lights = true
  pcall(function() -- xd39o20: TURN20 through FieldActor's lights19 hook (only when a scene file's lights are set and no battle set is)
    local A = require("src.colosseum.field.FieldActor")
    if A._xd39turn20 then return end
    A._xd39turn20 = true
    local oDraw = A.draw
    function A.draw(self, vp, view, opts)
      if M.TURN20 and opts and opts.lights39 and not opts.lights19 then
        local o = {}
        for k, v in pairs(opts) do o[k] = v end
        local l39 = opts.lights39
        o.lights19 = function(a, w) local ok, r = pcall(turn20, a, w, l39); return ok and r or nil end
        return oDraw(self, vp, view, o)
      end
      return oDraw(self, vp, view, opts)
    end
  end)
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    local r = oUpd(s, dt, ...)
    pcall(M.step, s)
    pcall(M.stepRoom, s) -- xd39o4: the room's held material clip (45.19)
    pcall(M.stepSea, s, dt) -- xd39o5: the near sea's clip
    pcall(M.stepTexA27, s) -- xdopen27: ALPHAMAP NONE on the opening floor's XLU parts (once per mesh)
    return r
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    if s.f then s.f.lights39 = nil; s.f.xd45clips = nil; s.f.xd39sea = nil end -- xd39o4: + the room's decoded joint clips; xd39o5: + the near sea
    return oLoad(s, rec, ...)
  end
end

return M
