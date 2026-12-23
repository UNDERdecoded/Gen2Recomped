-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMARY'S POKeMON PICTURE (round 17), for FieldPartyActions.
--
-- The game (start.dol, FORMATS.md "The summary's POKeMON picture"): the
-- summary (0x8009769C) opens a model viewer (0x8010A5BC) that renders into
-- its own 200 x 180 texture with a camera and three lights, then hands it
-- the party member (0x80109C88: species, personality, shiny); the viewer's
-- loader task (0x8010A88C) makes the species' .pkx model (0x801DE190: the
-- species -> model table), rotates its root (-5, 15, 0 degrees) and frames
-- it (0x8010AB00): fov 35, the camera at (1, c.y, d) looking at (0, c.y,
-- c.z) where c is the model's bounding-box centre and
--   d = 0.8 * max(size.x, size.y) / class(size) / tan(17.5 deg) * zoom(species)
-- (class: the .pkx header's size class -> 0.8 .. 1.2; zoom: a per-species
-- switch); one white light at the eye + (-20, 40, 0) aimed at the centre,
-- an ambient of 80. All of these numbers are read from the player's DOL at
-- import (PkxImport -> colosseum_pkx.lua); nothing is copied here.
--
-- The port: the model is the field's own skinned mesh (FieldActor.model:
-- one CmdlMesh + clips per cached file), posed with the .pkx's idle motion
-- (motion 0's animation) and drawn into a small canvas the size of the
-- picture box on screen (Android: one skinned draw a frame, no full-screen
-- pass). RECONSTRUCTED: the bounding box is the cache's bind-pose box (the
-- game measures its model at run time), lights are directional (HSD point
-- lights without attenuation), the shadow-aura effect (motion ids 0x25 /
-- 0x87 for a shadow POKeMON) is not drawn.

local PA = require("src.colosseum.field.FieldPartyActions")
local MM = require("src.colosseum.render.ModelMesh")

local S = {}
S.BOX_W, S.BOX_H = 195, 177 -- window 0x53's picture box (the element is found by its size)
S.RT_W, S.RT_H = 200, 180   -- the game's render size (its aspect)
S.MAX_SCALE = 2             -- canvas pixels per 640 x 480 unit, at most
S.stats = { renders = 0, renderMs = 0, loads = 0 }

function S.data(f)
  if f._pkx17 ~= nil then return f._pkx17 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.PkxImport").PATH)
  f._pkx17 = ok and type(d) == "table" and d or false
  return f._pkx17 or nil
end

-- Unown's letter from the personality (Gen 3 rule; the game's own call is 0x80122334)
function S.unownLetter(pid)
  pid = pid or 0
  local function b(sh) return math.floor(pid / 2 ^ sh) % 4 end
  return (b(24) * 64 + b(16) * 16 + b(8) * 4 + b(0)) % 28
end

-- the species' model archive (pkx_<name>) as the game's table names it
function S.archiveFor(d, sp, pid)
  if not (d and sp) then return nil end
  if sp == 201 and d.unown and #d.unown > 0 then
    return d.unown[S.unownLetter(pid) % #d.unown + 1]
  end
  return (d.species and d.species[sp]) or d.fallback
end

function S.record(f, archive)
  if not archive then return nil end
  f._pkxRec17 = f._pkxRec17 or {}
  local r = f._pkxRec17[archive]
  if r ~= nil then return r or nil end
  r = false
  for _, rec in ipairs(f.index and f.index.pokemon or {}) do
    if rec.archive == archive then r = rec; break end
  end
  f._pkxRec17[archive] = r
  return r or nil
end

-- the camera + light for a model record (pure; returns nil without the view block)
function S.frame(d, rec, sp, aspect)
  local v = d and d.view
  if not (v and rec and rec.bmin and rec.bmax) then return nil end
  local mn, mx = rec.bmin, rec.bmax
  local cx, cy, cz = (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2, (mn[3] + mx[3]) / 2
  local size = math.max(mx[1] - mn[1], mx[2] - mn[2])
  local model = d.models and d.models[rec.archive]
  local cls = v.cls and v.cls[(model and model.size) or 0] or 1
  local zoom = (d.zoom and d.zoom[sp]) or d.zoomDefault or 1
  local dist = (v.fill or 0.8) * (size / cls) / math.tan(v.halfTan or math.rad(17.5)) * zoom
  local eye = { v.eyeX or 1, cy, dist }
  local target = { 0, cy, cz }
  local lp = { eye[1] - (v.lightDx or 20), eye[2] + (v.lightDy or 40), eye[3] }
  return {
    eye = eye, target = target, light = lp, centre = { cx, cy, cz }, dist = dist,
    fovy = math.rad(v.fovy or 35), aspect = aspect or (S.RT_W / S.RT_H),
    rotX = v.rotX or 0, rotY = v.rotY or 0,
    ambient = (v.ambient and v.ambient[1] or 80) / 255,
    white = (v.light and v.light[1] or 255) / 255,
  }
end

-- row-major Ry(b) * Rx(a) (HSD's X-then-Y order for a root rotation (a, b, 0))
function S.rotation(a, b)
  local ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
  return { cb, sb * sa, sb * ca, 0,
           0, ca, -sa, 0,
           -sb, cb * sa, cb * ca, 0,
           0, 0, 0, 1 }
end

-- a world direction into the model's space (the transpose of the rotation)
local function toModel(R, x, y, z)
  local l = math.sqrt(x * x + y * y + z * z)
  if l < 1e-6 then return { 0, 0, 1 } end
  x, y, z = x / l, y / l, z / l
  return { R[1] * x + R[5] * y + R[9] * z, R[2] * x + R[6] * y + R[10] * z, R[3] * x + R[7] * y + R[11] * z }
end

-- the member's view state (model, clip, frame), rebuilt when the member changes
function S.view(bag, m)
  local f = bag.f
  local d = S.data(f)
  if not d then return nil end
  local key = tostring(m.species) .. ":" .. tostring(m.pid)
  local st = bag._sumPic17
  if st and st.key == key then return st end
  local archive = S.archiveFor(d, m.species, m.pid)
  local rec = S.record(f, archive)
  st = { key = key, archive = archive, rec = rec, frame = 0, t = love.timer.getTime() }
  bag._sumPic17 = st
  if not rec then return st end
  local A = require("src.colosseum.field.FieldActor")
  local okm, model = pcall(A.model, f, rec)
  if not (okm and model and model.mesh) then st.err = okm and model and model.err or "no mesh"; return st end
  st.model = model
  local info = d.models and d.models[archive]
  local idle = info and info.idle
  st.clipIx = (idle and model.anims and idle + 1 <= #model.anims.clips) and idle + 1
    or A.roleClip(model, nil, "idle")
  st.clip = A.clip(model, st.clipIx)
  st.cam = S.frame(d, rec, m.species, S.RT_W / S.RT_H)
  pcall(function() require("src.colosseum.plus.legends.LegendSummary").reframe(S, d, st, m) end) -- legends r4: a model posed far from its bind box (ZAPDOS) is framed on its posed box
  S.stats.loads = S.stats.loads + 1
  return st
end

function S.render(st, w, h)
  local g = love.graphics
  if not st.canvas or st.canvas:getWidth() ~= w or st.canvas:getHeight() ~= h then
    if st.canvas then st.canvas:release() end
    st.canvas = g.newCanvas(w, h, { dpiscale = 1, msaa = 0 })
    st.canvas:setFilter("linear", "linear")
  end
  local now = love.timer.getTime()
  local dt = math.min(0.1, math.max(0, now - (st.t or now)))
  st.t = now
  if st.clip then st.frame = (st.frame + dt * 30) % math.max(1, st.clip.frames) end -- fixcore1: the loader 0x8010A88C plays the .pkx clip at 0.5 a tick (0x800EC9DC, sda2 -0x6830)
  local t0 = now
  local c = st.cam
  local mesh = st.model.mesh
  if mesh.skin then mesh:setPose(st.clip, st.frame) end
  local R = S.rotation(c.rotX, c.rotY)
  local view = MM.lookAt(c.eye[1], c.eye[2], c.eye[3], c.target[1], c.target[2], c.target[3])
  local near, far = math.max(0.05, c.dist * 0.02), c.dist * 20 + 100
  local proj = MM.perspective(c.fovy, c.aspect, near, far)
  local vw = MM.mul4(view, R)
  local L = c.light
  local ld = toModel(R, L[1] - c.centre[1], L[2] - c.centre[2], L[3] - c.centre[3])
  local amb = c.ambient
  local lights = { amb = { amb, amb, amb }, inf = { { ld[1], ld[2], ld[3], c.white, c.white, c.white } } }
  g.push("all")
  g.origin()
  g.setScissor()
  g.setCanvas({ st.canvas, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  mesh:draw(MM.mul4(proj, vw), { flipY = -1, texMatrix = true, view = vw, lights = lights })
  g.setCanvas()
  g.pop()
  S.stats.renders = S.stats.renders + 1
  S.stats.renderMs = (love.timer.getTime() - t0) * 1000
  return st.canvas
end

-- draw the member's model into window 0x53's picture box (called inside GameUi:begin)
function S.picture(bag, W, ui, u, m)
  if S.DISABLE or not (m and m.species) then return end
  local box
  for _, el in ipairs(W:elements(PA.SUMMARY)) do
    local e = el.e
    if e.w == S.BOX_W and e.h == S.BOX_H then box = e; break end
  end
  if not box then return end
  local ok, st = pcall(S.view, bag, m)
  if not (ok and st and st.model and st.cam) then
    bag.stats.summaryPictureMiss = (bag.stats.summaryPictureMiss or 0) + 1
    return
  end
  local s = math.min(S.MAX_SCALE, ui.s or 1)
  local w, h = math.max(32, math.floor(box.w * s + 0.5)), math.max(32, math.floor(box.h * s + 0.5))
  local okr, cv = pcall(S.render, st, w, h)
  if not okr then bag.stats.summaryPictureErr = tostring(cv); return end
  local g = love.graphics
  if m.shadow then pcall(require("src.colosseum.field.Field20").aura, cv, box, w, h, m) end -- round 20: the Shadow aura
  g.setColor(1, 1, 1, 1)
  g.draw(cv, box.x, box.y, 0, box.w / w, box.h / h)
  bag.stats.summaryPictures = (bag.stats.summaryPictures or 0) + 1
end

PA.picture = S.picture

return S
