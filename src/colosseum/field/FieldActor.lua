-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A CHARACTER IN THE FIELD (round 4): the player or an NPC.
--
-- A cached skinned model (.cmdl v2 + .canm) shared by every actor that uses
-- it (FieldActor.model caches one CmdlMesh per file); each actor keeps its
-- own position, facing, clip and frame and poses the shared mesh right
-- before it draws (GPU: the palette goes out with the draw; CPU fallback:
-- the vertex upload happens per actor).
--
-- CLIP ROLES come from the character table (CharTable): slot 1 idle,
-- slot 2 walk, slot 3 run, as 0-based clip numbers of the model. The
-- player's table row is row 1.
--
-- Facing: degrees as the REL stores them; forward = (sin f, cos f) in XZ
-- (0 = +z, 90 = +x).

local CmdlMesh = require("src.colosseum.render.CmdlMesh")
local Canm = require("src.colosseum.CanmFormat")
local MM = require("src.colosseum.render.ModelMesh")

local A = {}
A.__index = A

A.FPS = 60
-- fixcore1 (user bug: Wes / Rui / NPCs animate too fast): a character's clip steps 0.5 frame a 60 Hz tick
-- (start.dol: 0x80185B90 plays the walk / run / idle kind at 0x800EC9DC rate sda2 -0x5EFC = 0.5; the partner's
-- mover 0x8012C660 0.5; natives 96 / 97 0.5). The port stepped one frame a tick. Movement speeds are not clip-rate
-- based (Path44: stride / clip frames a tick; clipSpeed keeps measuring at A.FPS).
A.CLIP_RATE = 0.5
A.ROLES = { idle = 1, walk = 2, run = 3 }
A.DEFAULT_SPEED = { walk = 30, run = 70 }

-- one shared model per cached file: { mesh, anims, clips = {[i] = decoded}, rec }
-- rest1 (user 2026-12-30: "azurill was playing the knockback animation make sure they arent doing that ... check other animations
-- for that as well"): a POKeMON's own table names its RESTING motion (.pkx motion 0). Every POKeMON on the field without a character
-- row used the rule for people below - the first clip of 30+ frames - which for some species is a hit, a cry or an attack.
-- -> the clip number of its rest | nil (not a POKeMON's battle model, no table)
function A.restOf(field, rec, n)
  local arch = rec and rec.archive
  if type(arch) ~= "string" or arch:sub(1, 4) ~= "pkx_" then return nil end
  local ok, v = pcall(function()
    local d = require("src.colosseum.follow.Follow").pkxData(field)
    local info = d and d.models and d.models[arch]
    local mr = info and info.mot and info.mot[0]
    return mr and mr.a and mr.a[1]
  end)
  if ok and type(v) == "number" and v >= 0 and v + 1 <= (n or 0) then return v + 1 end
  return nil
end

function A.model(field, rec)
  field.models = field.models or {}
  local m = field.models[rec.file]
  if m then return m end
  local mesh, err = CmdlMesh.load(field.cache, rec.file, field.texCache)
  m = { rec = rec, mesh = mesh, err = err, clips = {}, speeds = {} }
  if mesh and rec.anim and mesh.skin then
    local bytes, aerr = Canm.decompress(field.cache:read(rec.anim))
    local parsed
    if bytes then parsed, aerr = Canm.parse(bytes) end
    m.anims, m.animErr = parsed, aerr
    m.rest = parsed and A.restOf(field, rec, #parsed.clips) or nil -- rest1
  end
  field.models[rec.file] = m
  return m
end

function A.clip(m, i)
  if not (m.anims and i and i >= 1 and i <= #m.anims.clips) then return nil end
  local c = m.clips[i]
  if c == nil then
    local ok, d = pcall(Canm.decodeClip, m.anims, i)
    c = ok and d or false
    m.clips[i] = c
  end
  return c or nil
end

-- The clip number (1-based) for a role from the table row's slots
-- (0-based clip numbers, -1 = none); a model without a row (or a slot past
-- its clips) falls back to its first clip of 30+ frames for idle.
function A.roleClip(m, row, role)
  local n = m.anims and #m.anims.clips or 0
  if n == 0 then return nil end
  local slot = A.ROLES[role] or 1
  local v = row and row.slots and row.slots[slot]
  if v and v >= 0 and v + 1 <= n then return v + 1 end
  if role ~= "idle" then return A.roleClip(m, row, "idle") end
  if m.rest and m.rest <= n then return m.rest end -- rest1: a POKeMON rests as its own table says
  for i, c in ipairs(m.anims.clips) do if (c.frames or 0) >= 30 then return i end end
  return 1
end

-- Ground speed a walk/run clip implies (units per second), from the feet:
-- a planted foot moves back at the body's speed in an in-place cycle. The
-- feet are the IK targets (SkeletonIK chains) or, without IK, the two
-- lowest joints that move; their z speed is averaged over the samples
-- where they are within a small height of their lowest point. nil when no
-- foot moves (the default speed is used then).
function A.clipSpeed(m, ci)
  if m.speeds[ci] ~= nil then return m.speeds[ci] or nil end
  local clip = A.clip(m, ci)
  local sk = m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  if not (clip and sk) then m.speeds[ci] = false; return nil end
  local frames = math.max(2, clip.frames)
  local N = 60
  local feet = {}
  for _, ch in ipairs(sk.ik or {}) do feet[#feet + 1] = ch.target end
  local track = {}
  for k = 0, N do
    sk:pose(clip, frames * k / N)
    for j = 1, sk.n do
      local w = sk.world[j]
      local t = track[j] or {}
      track[j] = t
      t[k] = { w[8], w[12] }
    end
  end
  sk:pose(nil, 0)
  if #feet == 0 then
    -- the two lowest joints (mean height) whose z sweeps at all
    local cand = {}
    for j = 1, sk.n do
      local lo, hi, ys = math.huge, -math.huge, 0
      for k = 0, N do local z = track[j][k][2]; lo, hi = math.min(lo, z), math.max(hi, z); ys = ys + track[j][k][1] end
      if hi - lo > 0.5 then cand[#cand + 1] = { j = j, y = ys / (N + 1) } end
    end
    table.sort(cand, function(a, b) return a.y < b.y end)
    for i = 1, math.min(2, #cand) do feet[i] = cand[i].j end
  end
  local sum, n = 0, 0
  local dt = frames / N / A.FPS
  for _, j in ipairs(feet) do
    local t = track[j]
    local minY = math.huge
    for k = 0, N do minY = math.min(minY, t[k][1]) end
    for k = 0, N - 1 do
      if t[k][1] < minY + 0.3 and t[k + 1][1] < minY + 0.3 then
        sum = sum + math.abs(t[k + 1][2] - t[k][2]) / dt
        n = n + 1
      end
    end
  end
  local v = n > 0 and sum / n or 0
  if v < 5 or v > 400 then m.speeds[ci] = false; return nil end
  m.speeds[ci] = v
  return v
end

function A.new(m, row, x, y, z, facing)
  local self = setmetatable({ m = m, row = row, crow = row, x = x, y = y, z = z, facing = facing or 0,
    frame = 0, role = nil, rate = 1 }, A) -- crow: the table row (Field.placeNpcs reuses .row for the REL row)
  self.radius = (row and row.radius and row.radius > 0) and row.radius or 4
  self.height = 17
  local rec = m.rec
  if rec.bmax and rec.bmin then self.height = math.max(8, rec.bmax[2] - rec.bmin[2]) end
  self:setRole("idle")
  return self
end

function A:setRole(role)
  if role == self.role then return end
  self.role = role
  self.clipIx = A.roleClip(self.m, type(self.crow) == "table" and self.crow or nil, role)
  self.clip = A.clip(self.m, self.clipIx) or false -- fx r3: nil fell through to A.clip (the function) and the pose crashed (Skeleton:173) for a skinned model with no clip
  self.frame = 0
end

function A:update(dt)
  if self.clip then
    local len = math.max(1, self.clip.frames)
    self.frame = (self.frame + dt * A.FPS * (A.CLIP_RATE or 1) * (self.rate or 1)) % len -- fixcore1: the game's 0.5 a tick
  end
end

-- row-major model matrix: T(x, y, z) * Ry(facing)
function A:world()
  local m = self.rot39; if m then return { m[1], m[2], m[3], self.x, m[4], m[5], m[6], self.y, m[7], m[8], m[9], self.z, 0, 0, 0, 1 } end -- xd39o3: a rider's whole joint rotation (XD's opening rig)
  local r = math.rad(self.facing)
  local c, s = math.cos(r), math.sin(r)
  return { c, 0, s, self.x,  0, 1, 0, self.y,  -s, 0, c, self.z,  0, 0, 0, 1 }
end

-- cpsalv5 (SALVAGE-5 GC audit: FieldActor's draw made four tables an actor a pass - the world matrix, the options and two
-- mul4 products - about 0.4 MB a frame in SKYFALL CAMP): the same numbers into tables kept on the actor (mesh:draw reads
-- them at once and keeps none; A:world() still returns a new table for other callers)
local function worldInto(self, o) -- cpsalv5
  local wf = rawget(self, "world") -- cptrees2: an actor's OWN world function wins as it did through self:world() (outpost nodes shrink / shake, camp captives at field size, fitted ribbons)
  if wf then local W = wf(self); if type(W) == "table" and W[16] then for i = 1, 16 do o[i] = W[i] end; return o end end
  local m = self.rot39
  if m then
    o[1], o[2], o[3], o[4], o[5], o[6], o[7], o[8] = m[1], m[2], m[3], self.x, m[4], m[5], m[6], self.y
    o[9], o[10], o[11], o[12], o[13], o[14], o[15], o[16] = m[7], m[8], m[9], self.z, 0, 0, 0, 1
    return o
  end
  local r = math.rad(self.facing)
  local c, s = math.cos(r), math.sin(r)
  o[1], o[2], o[3], o[4], o[5], o[6], o[7], o[8] = c, 0, s, self.x, 0, 1, 0, self.y
  o[9], o[10], o[11], o[12], o[13], o[14], o[15], o[16] = -s, 0, c, self.z, 0, 0, 0, 1
  return o
end
local function mul4into(o, a, b) -- cpsalv5: ModelMesh.mul4 into o
  for r = 0, 3 do
    local a1, a2, a3, a4 = a[r * 4 + 1], a[r * 4 + 2], a[r * 4 + 3], a[r * 4 + 4]
    for c = 1, 4 do o[r * 4 + c] = a1 * b[c] + a2 * b[4 + c] + a3 * b[8 + c] + a4 * b[12 + c] end
  end
  return o
end
A._mul4into = mul4into -- cpsalv5 (tests)

-- vp, view: the camera's row-major matrices; opts as CmdlMesh:draw.
function A:draw(vp, view, opts)
  local mesh = self.m.mesh
  if not mesh then return 0 end
  local t0 = love.timer.getTime()
  if mesh.skin then mesh:setPose(self.clip, self.frame) end
  self.poseMs = (love.timer.getTime() - t0) * 1000
  local sc = rawget(self, "_c5") -- cpsalv5: { w, o, mv, mvp } scratch
  if not sc then sc = { {}, {}, {}, {} }; rawset(self, "_c5", sc) end
  local w = worldInto(self, sc[1]) -- cpsalv5 (was self:world())
  local o = sc[2] -- cpsalv5 (was {})
  for k in pairs(o) do o[k] = nil end -- cpsalv5
  for k, v in pairs(opts or {}) do o[k] = v end
  o.view = mul4into(sc[3], view, w) -- cpsalv5 (was MM.mul4(view, w))
  o.lights = (o.lights39 and (o.lights39.at and o.lights39:at(self.lit39 and self.lit39[1] or self.x, (self.lit39 and self.lit39[2] or self.y or 0) + 10, self.lit39 and self.lit39[3] or self.z) or o.lights39)) or self.m.rec.lights -- xd39o3: a scene file's lights win, seen from the character (XD's opening: src/xd/Xd39Lights); xd39o5: lit39 = where a re-rooted rider's body is (Xd16Opening.rootOn)
  if o.lights19 then local l19 = o.lights19(self, w); if l19 then o.lights = l19 end end -- xd39o19: XD battle - the stage's light set in this actor's model space (src/xd/Xd39BLight; nil in Colosseum)
  o.noSort = true
  return mesh:draw(mul4into(sc[4], vp, w), o) -- cpsalv5 (was MM.mul4(vp, w))
end

return A
