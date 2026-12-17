-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA GADGET (round 10, cacheVersion 9): the 3D device that unfolds
-- when the P*DA menu opens.
--
-- No love.* here. What the disc and the main executable say (read in round
-- 10, FORMATS.md "The P*DA gadget"):
--
-- * The gadget is pda_menu's type-0x02 DAT `pda_00`: one model set of 35
--   joints with ONE clip of 29 frames (the device unfolds: a cover turns
--   half a circle, side parts slide out), its own camera (the scene's
--   camera set: eye 0, 0, 71 looking at the origin) and its own lights
--   (an ambient + one infinite light). Rooms (type 0x02) are imported
--   static, so the importer keeps this one a second time, SKINNED, with its
--   clip (the character path: .cmdl v2 + .canm).
-- * Script native 27 (no arguments; only pda_menu's script calls it) is
--   the P*DA menu. Its code loads the scene by reference (file id << 16 |
--   part << 8 | n: part 0x10 = the model set, 0x16 = the lights, 0x18 = the
--   camera), sets the clip's frame to 0 and its rate to 1.0 (one frame a
--   field frame: 60 a second), plays sound effect 0x448, plays the scene's
--   camera through native 42's code and WAITS until the clip has ended
--   (and native 46's camera wait). Then the menu pages show; leaving fades
--   to black (native 28's code, kind 3) - there is NO closing clip.
-- * The P*DA's pages draw over pda_bg / pda2_bg (type 0x04, a 299-frame
--   looping clip; their cameras cam_PDA_bg / cam_PDA2_bg are in the
--   camera cache already: EventCamera); the other menus (battle, top menu,
--   exchange) use menu_bg00 / menu_bg01 with cam_menu_bg00 / 01.
--
-- Written to data/generated/colosseum_gadget.lua:
--   { model = { file, anim, clips, joints, skin, tex, mats, verts, bmin,
--     bmax, lights }, camera = (EventCamera.decode), backgrounds = {
--     [name] = { archive, camera file id } } }

local G = {}

G.PATH = "data/generated/colosseum_gadget.lua"
G.ARCHIVE = "pda_menu"
G.MODEL = "pda_00"
G.MODEL_TYPE = 0x02
-- the menus' 3D backgrounds and their cameras (by entry name in the archive)
G.BACKGROUNDS = {
  { name = "pda_bg", camera = "cam_PDA_bg", archive = "pda_menu" },
  { name = "pda2_bg", camera = "cam_PDA2_bg", archive = "pda_menu" },
  { name = "menu_bg00", camera = "cam_menu_bg00", archive = "topmenu" },
  { name = "menu_bg01", camera = "cam_menu_bg01", archive = "toolbattle_menu" },
}

-- What native 27's code does (start.dol), as constants: the clip's rate
-- (frames per field frame), the field's frame rate, the sound it plays and
-- the fade it leaves with (native 28 kind 3 = to black).
G.CODE = { native = 27, rate = 1.0, fps = 60, sound = 0x448, leaveFade = 3, leaveFadeSeconds = 0.8 }

local function q(v) return math.floor(v * 1000 + 0.5) / 1000 end

-- Build the skinned gadget from its DAT. env = { texture(tex) -> name,
-- write(path, bytes), digest(bytes) -> hex, modelDir, animDir,
-- compress(bytes), anims(dat, skel, joints) -> clips }. Returns the model
-- record or nil, why.
function G.build(dat, env)
  local Scene = require("src.colosseum.HsdScene")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local Canm = require("src.colosseum.CanmFormat")
  local ok, res = pcall(Scene.decode, dat, { texDecode = false, skin = true })
  if not (ok and res) then return nil, "decode: " .. tostring(res) end
  if #res.meshes == 0 then return nil, "no meshes" end
  local bytes, info = Cmdl.build(res, function(tex) return env.texture(tex.image) end)
  if not (info and info.joints and info.joints > 0) then return nil, "no skeleton" end
  local id = env.digest(bytes):sub(1, 20)
  local rec = { file = env.modelDir .. id .. ".cmdl", joints = info.joints, skin = info.palette, verts = info.verts,
    tris = info.triangles, mats = info.materials, tex = info.textures, bmin = info.bmin, bmax = info.bmax }
  env.write(rec.file, env.compress(bytes))
  local clips = env.anims(dat, res.skel, info.joints)
  if #clips > 0 then
    rec.anim = env.animDir .. id .. ".canm"
    env.write(rec.anim, Canm.compress(Canm.build(clips, info.joints)))
    rec.clips = {}
    for i, c in ipairs(clips) do rec.clips[i] = math.floor(c.frames + 0.5) end
  end
  local lok, lights = pcall(Scene.lights, dat)
  if lok and lights then
    local inf = {}
    for i = 1, math.min(3, #(lights.infinite or {})) do
      local l = lights.infinite[i]
      inf[i] = { q(l[1]), q(l[2]), q(l[3]), q(l[4]), q(l[5]), q(l[6]) }
    end
    local a = lights.ambient or { 0.5, 0.5, 0.5 }
    rec.lights = { amb = { q(a[1]), q(a[2]), q(a[3]) }, inf = inf }
  end
  return rec
end

-- The camera's eye can ride a PATH (round 10, read on pda_00): the eye's
-- WObjAnim AObjDesc +0x0C points at a JObjDesc with the spline flag
-- (0x4000) whose +0x10 is the spline (u16 type, u16 point count, f32
-- tension, +0x08 the points: f32 x3 each, +0x0C the total length); the
-- eye's track type 4 is the position along it (0..1). Returns the points
-- (plus the joint's translation) or nil.
function G.eyePath(dat)
  local sd = dat:root("scene_data")
  local set = sd and dat:ptr(sd + 4)
  local list = set and dat:ptr(set + 4)
  local ca = list and dat:ptr(list)
  local ew = ca and dat:ptr(ca + 4)
  local ao = ew and dat:ptr(ew)
  local j = ao and dat:ptr(ao + 0x0C)
  if not j or math.floor(dat:u32(j + 4) / 0x4000) % 2 == 0 then return nil end
  local sp = dat:ptr(j + 0x10)
  if not sp then return nil end
  local n, at = dat:u16(sp + 2), dat:ptr(sp + 8)
  if not at or n < 2 or n > 64 then return nil end
  local tx, ty, tz = dat:f32(j + 0x2C), dat:f32(j + 0x30), dat:f32(j + 0x34)
  local pts = {}
  for i = 0, n - 1 do
    pts[#pts + 1] = { q(dat:f32(at + i * 12) + tx), q(dat:f32(at + i * 12 + 4) + ty), q(dat:f32(at + i * 12 + 8) + tz) }
  end
  return { type = dat:u16(sp), points = pts }
end

-- import: called for every archive (FieldImport.collect)
function G.collect(imp, fs, archive)
  local HalDat = require("src.colosseum.HalDat")
  local EC = require("src.colosseum.EventCamera")
  imp.gadget = imp.gadget or { backgrounds = {} }
  local doc = imp.gadget
  for _, b in ipairs(G.BACKGROUNDS) do
    if b.archive == archive then
      local ce = fs:find(b.camera, EC.TYPE)
      doc.backgrounds[b.name] = { archive = archive, camera = ce and ce.id or nil }
    end
  end
  if archive ~= G.ARCHIVE or doc.model then return end
  local e = fs:find(G.MODEL, G.MODEL_TYPE)
  if not e then return end
  local okr, data = pcall(fs.read, fs, e)
  local dat = okr and data and HalDat.parse(data)
  if not dat then return end
  local Import = require("src.colosseum.ColosseumImport")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local env = { texture = function(img) return imp:_texture(img) end, write = function(p, b) imp:_write(p, b) end,
    digest = Import.digest, modelDir = Import.MODEL_DIR, animDir = Import.ANIM_DIR, compress = Cmdl.compress,
    anims = function(d, skel, n) return imp:_anims(d, skel, n) end }
  local rec, why = G.build(dat, env)
  if not rec then
    if imp.log then imp.log[#imp.log + 1] = archive .. ":" .. G.MODEL .. " gadget: " .. tostring(why) end
    return
  end
  rec.name, rec.archive = G.MODEL, archive
  doc.model = rec
  doc.camera = EC.decode(dat)
  if doc.camera then doc.camera.eyePath = G.eyePath(dat) end
  imp.stats.gadget = rec.clips and rec.clips[1] or 0
end

function G.finish(imp)
  local doc = imp.gadget
  imp.gadget = nil
  if not (doc and doc.model) then return false end
  doc.code = G.CODE
  imp:_write(G.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return true
end

return G
