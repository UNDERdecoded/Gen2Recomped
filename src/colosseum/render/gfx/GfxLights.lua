-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- EACH ROOM'S OWN LIGHTS AT RUN TIME (graphics round 2).
--
-- The import (GfxLightsImport, cacheVersion 38) keeps every room scene DAT's
-- light sets and fog. Here they are found for what is on screen (the field's
-- room, the battle stage, an event room, the world map journey) and turned
-- into what the renderer needs:
--
--   classic(rec)  the shape CmdlMesh's own `lit` path reads ({ amb, inf x3 }):
--                 materials the game lights (MObj render mode DIFFUSE) are lit
--                 by the room's ambient + three brightest infinite lights;
--   key(rec)      the brightest infinite light (the shadow-casting sun / lamp);
--   locals(rec, view, focus, n)  point + spot lights near the focus, in view
--                 space, for the shader variant (per pixel; the GameCube
--                 lights per vertex: per pixel is the smoother version of the
--                 same sum);
--   fog(rec)      the GX fog (perspective linear: start, end, colour).
--
-- Plain Lua except load() (the cache). No game data in this file.

local LI = require("src.colosseum.GfxLightsImport")

local M = {}
M.MAX_LOCAL = 8
local docs = setmetatable({}, { __mode = "k" })

-- the lights file of a cache (false: missing / old cache)
function M.load(cache)
  if not cache then return false end
  local d = docs[cache]
  if d == nil then
    local ok, v = pcall(cache.loadLua, cache, LI.PATH)
    d = (ok and type(v) == "table" and type(v.files) == "table") and v or false
    docs[cache] = d
  end
  return d
end

function M._setDoc(cache, doc) docs[cache] = doc end -- tests

-- the record for what a screen shows: kind "field" | "battle" | "event" | "world"
function M.forOwner(owner, kind)
  if type(owner) ~= "table" then return nil end
  local f = owner.f or owner
  local doc = M.load(f.cache or owner.cache)
  if not doc then return nil end
  if kind == "battle" then
    local r = owner.stageRec
    return LI.find(doc, r and r.archive or owner.stageName, r and r.name or owner.stageName)
  elseif kind == "event" then
    local ev = owner._ev34
    return ev and LI.find(doc, ev.archive, ev.archive) or nil
  elseif kind == "world" then
    return LI.find(doc, "world_map", "move_demo")
  end
  local r = owner.rec
  return r and LI.find(doc, r.archive, r.name) or nil
end

-- an event camera's fog: archive/name of the camera file
function M.cameraFog(owner, camName)
  local f = owner and (owner.f or owner)
  local doc = f and M.load(f.cache)
  if not (doc and camName) then return nil end
  for k, v in pairs(doc.files) do
    if v.camera and v.fog and k:match("/(.+)$") == camName then return v.fog end
  end
  return nil
end

local function lum(l) return 0.299 * (l[4] or 0) + 0.587 * (l[5] or 0) + 0.114 * (l[6] or 0) end

-- the visible infinite lights, brightest first
function M.infinite(rec)
  local list = {}
  for _, l in ipairs(rec and rec.inf or {}) do
    if not l.hidden and lum(l) > 0.004 then list[#list + 1] = l end
  end
  table.sort(list, function(a, b) return lum(a) > lum(b) end)
  return list
end

-- CmdlMesh's opts.lights for the room's own surfaces
function M.classic(rec)
  if not rec then return nil end
  local inf = {}
  for i, l in ipairs(M.infinite(rec)) do
    if i > 3 then break end
    inf[i] = { l[1], l[2], l[3], l[4], l[5], l[6], spec = l.spec }
  end
  local a = rec.amb or { 0, 0, 0 }
  return { amb = { a[1], a[2], a[3] }, inf = inf, room = true }
end

-- the key light: { dir (toward the light), colour } or nil
function M.key(rec)
  local l = M.infinite(rec)[1]
  if not l then return nil end
  return { l[1], l[2], l[3] }, { l[4], l[5], l[6] }
end

-- the point / spot lights that reach the focus (world x, y, z) the most, at
-- most n, with their positions / directions in view space (view: row-major)
function M.locals(rec, view, focus, n)
  n = n or M.MAX_LOCAL
  local cand = {}
  local fx, fy, fz = focus and focus[1] or 0, focus and focus[2] or 0, focus and focus[3] or 0
  local function add(l, spot)
    if l.hidden then return end
    local br = math.max(l[4] or 0, l[5] or 0, l[6] or 0)
    if br < 0.01 then return end
    local dx, dy, dz = l[1] - fx, l[2] - fy, l[3] - fz
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    local k = l.k or { 1, 0, 0 }
    local att = 1 / math.max(1e-6, k[1] + k[2] * d + k[3] * d * d)
    cand[#cand + 1] = { l = l, spot = spot, w = br * math.min(1, att) }
  end
  for _, l in ipairs(rec and rec.pts or {}) do add(l, false) end
  for _, l in ipairs(rec and rec.spots or {}) do add(l, true) end
  table.sort(cand, function(a, b) return a.w > b.w end)
  local out = {}
  for i = 1, math.min(n, #cand) do
    local c = cand[i]
    local l = c.l
    local px, py, pz = l[1], l[2], l[3]
    local vx, vy, vz = px, py, pz
    if view then
      vx = view[1] * px + view[2] * py + view[3] * pz + view[4]
      vy = view[5] * px + view[6] * py + view[7] * pz + view[8]
      vz = view[9] * px + view[10] * py + view[11] * pz + view[12]
    end
    local e = { pos = { vx, vy, vz, c.spot and 2 or 1 }, col = { l[4], l[5], l[6] }, k = l.k or { 1, 0, 0 }, spec = l.spec and 1 or 0, l = l,
      a = c.spot and (l.a or { 1, 0, 0 }) or { 1, 0, 0 }, dir = { 0, -1, 0, 0 } }
    if c.spot and l.dir then
      local d = l.dir
      local x, y, z = d[1], d[2], d[3]
      if view then
        x, y, z = view[1] * d[1] + view[2] * d[2] + view[3] * d[3], view[5] * d[1] + view[6] * d[2] + view[7] * d[3],
          view[9] * d[1] + view[10] * d[2] + view[11] * d[3]
      end
      e.dir = { x, y, z, 0 }
    end
    out[i] = e
  end
  return out
end

function M.hasLocals(rec)
  for _, l in ipairs(rec and rec.pts or {}) do if not l.hidden then return true end end
  for _, l in ipairs(rec and rec.spots or {}) do if not l.hidden then return true end end
  return false
end

-- the GX fog of a record: { start, end, r, g, b } (linear) or nil
function M.fog(rec)
  local f = rec and rec.fog
  if not f or not f.start or not f.stop or f.stop <= f.start then return nil end
  return { f.start, f.stop, f[1] or 0.5, f[2] or 0.5, f[3] or 0.5, type = f.type }
end

-- the GX attenuation of a local light at distance d and spot angle cosine ca
function M.attenuation(e, d, ca)
  local a, k = e.a or { 1, 0, 0 }, e.k or { 1, 0, 0 }
  local ang = math.max(0, a[1] + a[2] * (ca or 1) + a[3] * (ca or 1) * (ca or 1))
  return ang / math.max(1e-6, k[1] + k[2] * d + k[3] * d * d)
end

-- ---- graphics round 3: the light sets' clips (natives 191 / 190 / 193) ----------------------
-- A field room's script asks for a light set's clip with native 191 (ref,
-- clip, frame, loop; field/Round38 keeps the request as scripts.light191[ref]);
-- an event room's (field/Event34) keeps its lights' time in _ev34.lights[n].
-- The clip runs at the native's rate: 0.5 frame per 60 Hz tick on the USA
-- disc (0x800DCAF0(r2 - 0x5598), round 37). Without a request the lights stay
-- at their LObjDesc colour (what the record holds).
M.RATE = 0.5
M.LIGHT_KIND = 0x16

local keyCache = setmetatable({}, { __mode = "k" })
local function keysOf(flat)
  local k = keyCache[flat]
  if not k then
    k = {}
    for i = 1, #flat - 3, 4 do k[#k + 1] = { flat[i], flat[i + 1], flat[i + 2], flat[i + 3] } end
    keyCache[flat] = k
  end
  return k
end
function M.track(flat, frame)
  if type(flat) ~= "table" or #flat < 4 then return nil end
  return require("src.colosseum.HsdAnim").evaluate(keysOf(flat), frame)
end

-- the frame of a clip at a time: loop wraps, else holds the last frame
function M.clipFrame(frames, loop, t)
  frames = frames or 0
  if frames <= 0 then return 0 end
  if loop then return t % frames end
  return math.min(t, frames)
end

-- the requests for what a screen shows: { { set, clip, t } ... } (t in clip frames)
M.state = setmetatable({}, { __mode = "k" })
function M.requests(owner, kind, now)
  local out = {}
  if type(owner) ~= "table" then return out end
  now = now or 0
  if kind == "event" then
    local ev = owner._ev34
    for n, l in pairs(ev and ev.lights or {}) do
      if type(l) == "table" and (l.playing or (l.t or 0) > 0) then
        local fid = ev.room and ev.room.fileId
        local ref = fid and (fid * 65536 + M.LIGHT_KIND * 256 + n)
        out[#out + 1] = { set = n, clip = l.clip or (ref and M.lastClip[ref]) or 0, t = l.t or 0, loop = l.loop }
      end
    end
    return out
  end
  local f = owner.f or owner
  local reqs = f.scripts and f.scripts.light191
  if type(reqs) ~= "table" then return out end
  local st = M.state[f] or {}
  M.state[f] = st
  for ref, r in pairs(reqs) do
    if type(ref) == "number" and type(r) == "table" then
      local k = math.floor(ref / 256) % 256
      if k == M.LIGHT_KIND or k == 0 then
        local s = st[ref]
        if not s or s.req ~= r then s = { req = r, t0 = now }; st[ref] = s end
        out[#out + 1] = { set = ref % 256, clip = r.clip or 0, t = (r.frame or 0) + (now - s.t0) * 60 * M.RATE, loop = r.loop }
      end
    end
  end
  return out
end

-- the clip number each light-set ref last asked for (Event34 keeps only the time):
-- native 191's handler is wrapped as the VMs are made (install)
M.lastClip = {}
function M.install()
  if M._installed then return end
  M._installed = true
  local ok, VM = pcall(require, "src.colosseum.ScriptVM")
  if not (ok and VM and VM.new) then return end
  local oNew = VM.new
  VM.new = function(bytes, opts, ...)
    local t = type(opts) == "table" and opts.natives
    local h = type(t) == "table" and t[191]
    if type(h) == "function" then
      t[191] = function(vm, th, a, ...)
        if type(a) == "table" and type(a[2]) == "number" and type(a[3]) == "number" then M.lastClip[a[2]] = a[3] end
        return h(vm, th, a, ...)
      end
    end
    return oNew(bytes, opts, ...)
  end
end

-- a copy of rec with the asked clips applied (colour, position); rec itself when nothing plays
function M.animate(rec, reqs)
  if not (rec and rec.clips and reqs and #reqs > 0) then return rec, 0 end
  local bySet = {}
  for _, q in ipairs(reqs) do
    local cs = rec.clips[q.set]
    local clip = cs and cs[q.clip]
    if clip then
      local fr, lp = clip.frames, clip.loop
      for _, e in pairs(clip) do
        if type(e) == "table" and e.frames then
          if not clip.frames then fr = math.max(fr or 0, e.frames, e.pos and e.pos.frames or 0) end
          if lp == nil then lp = e.loop or (e.pos and e.pos.loop) end
        end
      end
      bySet[q.set] = { clip = clip, frame = M.clipFrame(fr, q.loop ~= false and (q.loop or lp), q.t) }
    end
  end
  if next(bySet) == nil then return rec, 0 end
  local n = 0
  local function apply(l, isAmb)
    local b = l.set and bySet[l.set]
    local e = b and l.slot and b.clip[l.slot]
    if not e then return l end
    local c = {}
    for k, v in pairs(l) do c[k] = v end
    local o = isAmb and 0 or 3
    local r, g, bb = M.track(e.r, b.frame), M.track(e.g, b.frame), M.track(e.b, b.frame)
    if r then c[o + 1] = math.max(0, r) end
    if g then c[o + 2] = math.max(0, g) end
    if bb then c[o + 3] = math.max(0, bb) end
    if e.pos and not isAmb then
      local x, y, z = M.track(e.pos.x, b.frame), M.track(e.pos.y, b.frame), M.track(e.pos.z, b.frame)
      if x then c[1] = x end
      if y then c[2] = y end
      if z then c[3] = z end
    end
    n = n + 1
    return c
  end
  local out = {}
  for k, v in pairs(rec) do out[k] = v end
  out.inf, out.pts, out.spots = {}, {}, {}
  for i, l in ipairs(rec.inf or {}) do out.inf[i] = apply(l) end
  for i, l in ipairs(rec.pts or {}) do out.pts[i] = apply(l) end
  for i, l in ipairs(rec.spots or {}) do out.spots[i] = apply(l) end
  if rec.ambs then
    local a = { 0, 0, 0 }
    for _, l in ipairs(rec.ambs) do
      local c = apply(l, true)
      a[1], a[2], a[3] = a[1] + c[1], a[2] + c[2], a[3] + c[3]
    end
    out.amb = { math.min(1, a[1]), math.min(1, a[2]), math.min(1, a[3]) }
  end
  out.animated = n
  return out, n
end

return M
