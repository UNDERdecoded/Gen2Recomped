-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EVENT ROOMS FOR THE CACHE (round 34, cacheVersion 33; the world map's journey: 34).
--
-- No love.* here. An EVENT ROOM (the train rides: M4_subway_B3_ev_1 / _2,
-- D1_garage_B2_2_ev_1 / _2) is an archive with a room script (0x0E) and one
-- scene DAT (0x02) but no room REL (no entries, characters, collision).
-- Its floor row (Floor21) names Sound / Modify / Pre / Main / Post as in any
-- room. The scene DAT's parts are registered by the floor's map loader
-- (start.dol 0x80114AE0, "floorReadMapPostFunc") under script references
-- file id << 16 | kind << 8 | n:
--   kind 0x10 n  the n-th model set (0-based) of scene_data +0x00
--   kind 0x16 n  the n-th light set of scene_data +0x08 (errors "couldn't load light %d")
--   kind 0x18 0  the camera of scene_data +0x04
--   kind 0x1A 0  the fog of scene_data +0x0C
-- The importer writes, per event room:
--   * the script (as every room's: data/generated/colosseum_scripts/<archive>.scd)
--   * each model set as its own skinned model with its clips (.cmdl v2 +
--     .canm: the RoomProps path without the joint cap)
--   * the camera (EventCamera.decode on the scene DAT)
--   * each light set's animation length in frames (the lights themselves
--     are not drawn: the port draws no room lights)
-- -> data/generated/colosseum_ev34.lua { rooms = { [archive] = { fileId,
--    script, sets = { { file, anim, clips, joints, skin, bmin, bmax } },
--    cam, lights = { [n] = frames } } } }.

local M = {}

M.PATH = "data/generated/colosseum_ev34.lua"
M.VERSION = 1
M.SCRIPT_TYPE, M.MODEL_TYPE, M.REL_TYPE = 0x0E, 0x02, 0x1C
M.KIND = { SET = 0x10, LIGHT = 0x16, CAMERA = 0x18, FOG = 0x1A }

-- a script reference -> file id, kind, n
function M.ref(v)
  v = math.floor(tonumber(v) or 0)
  return math.floor(v / 65536) % 65536, math.floor(v / 256) % 256, v % 256
end

-- is this archive an event room? (a script and a scene DAT, no REL)
function M.isEvent(fs, archive)
  if fs:find(archive, M.REL_TYPE) then return false end
  return fs:find(archive, M.SCRIPT_TYPE) ~= nil and fs:find(archive, M.MODEL_TYPE) ~= nil
end

-- the light sets' animation lengths (scene_data +8: { LObjDesc*, LightAnim** };
-- LightAnim +4 the AObjDesc (+4 end frame), +8 / +0xC the position /
-- interest WObjAnims (each starting with an AObjDesc*))
function M.lightFrames(dat)
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd + 8)
  local out = {}
  for i = 0, 63 do
    local set = list and dat:ptr(list + i * 4)
    if not set then break end
    local frames = 0
    local anims = dat:ptr(set + 4)
    local la = anims and dat:ptr(anims)
    if la then
      local function aobj(o)
        local f = o and dat:f32(o + 4)
        if f and f == f and f > frames and f < 100000 then frames = f end
      end
      aobj(dat:ptr(la + 4))
      for _, off in ipairs({ 8, 12 }) do
        local w = dat:ptr(la + off)
        aobj(w and dat:ptr(w))
      end
    end
    out[i] = math.floor(frames + 0.5)
  end
  return out
end

-- one model set -> a cached skinned model record (or nil)
function M.buildSet(imp, dat, set, archive, si)
  local Scene = require("src.colosseum.HsdScene")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local Canm = require("src.colosseum.CanmFormat")
  local P = require("src.colosseum.RoomProps")
  local Import = require("src.colosseum.ColosseumImport")
  local ok, res = pcall(Scene.fromJObj, dat, set.root, { texDecode = false, skin = true })
  if not (ok and res and #res.meshes > 0) then return nil end
  local bytes, info = Cmdl.build(res, function(tex) return imp:_texture(tex.image) end)
  if not (info and info.joints and info.joints > 0) then return nil end
  local id = "ev34_" .. archive .. "_" .. si
  local rec = { set = si, file = Import.MODEL_DIR .. id .. ".cmdl", joints = info.joints, skin = info.palette,
    verts = info.verts, bmin = info.bmin, bmax = info.bmax, tex = info.textures, mats = info.materials }
  imp:_write(rec.file, Cmdl.compress(bytes))
  local clips = P.clips(dat, set, info.joints, res.skel) -- xd31c: res.skel (Instance12 copy joints' tracks)
  if #clips > 0 then
    rec.anim = Import.ANIM_DIR .. id .. ".canm"
    imp:_write(rec.anim, Canm.compress(Canm.build(clips, info.joints)))
    rec.clips = {}
    for i, c in ipairs(clips) do rec.clips[i] = math.floor(c.frames + 0.5) end
  end
  return rec
end

-- ---- the world map's journey (round 34, cacheVersion 34) -----------------------------------
-- start.dol 0x80025F84 (the journey between two places): shows move_demo's three model sets
-- (refs 0x0C6A1000..1002), the rider (0x0C6B bike_hizuki when flag 0x3E5 is set, else 0x0C6C
-- bike_pokemon; its clip 0 looping) on set 0's joint (0x801CB61C), the particle 0x0C831400
-- on the rider; then ONE row of the journey table (worldmap_menu_rel's prolog -> global
-- 0x80478DEC, its count at 0x80478DE8; 16-byte rows: u8 kind, u32 n, u32 camera ref, f32):
-- the row is 10 + a counter (0..9, +1 per journey) when the byte r13 - 0x64A0 is 0, else the
-- counter's own row; the camera (native 42's 0x80176E0C) and move_demo set 0's clip n
-- (native 115) play, then 174 frames and a fade.
M.TRAVEL = { ARCHIVE = "world_map", MODEL = "move_demo", REL = "worldmap_menu_rel", SLOT = 0x80478DEC, ROW = 0x10,
  RIDER_FLAG = 0x3E5, RIDER_ON = "bike_hizuki", RIDER_OFF = "bike_pokemon", WAIT = 174, SECOND_LIST = 10, COUNTER = 10 }

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function M.travelRows(rel)
  local Rel = require("src.colosseum.RelModule")
  local ok, m = pcall(Rel.parse, rel)
  if not (ok and m) then return nil end
  local tabs = Rel.prologTables(m)
  if not tabs then return nil end
  local off, n = Rel.table(m, tabs, M.TRAVEL.SLOT)
  if not off or not n or n <= 0 or n > 64 or off + n * M.TRAVEL.ROW > #rel then return nil end
  local rows = {}
  for i = 0, n - 1 do
    local o = off + i * M.TRAVEL.ROW
    rows[i + 1] = { kind = rel:byte(o + 1), n = u32(rel, o + 4), cam = u32(rel, o + 8) }
  end
  return rows
end

-- a one-joint model set's clips sampled per frame (the journey's path joint has no
-- mesh: the rider rides it): { [clip] = { frames, { x, y, z, rx, ry, rz } per frame } }
function M.pathSamples(dat, set)
  local A = require("src.colosseum.HsdAnim")
  local j = set.root
  local rest = { dat:f32(j + 0x14), dat:f32(j + 0x18), dat:f32(j + 0x1C), dat:f32(j + 0x2C), dat:f32(j + 0x30), dat:f32(j + 0x34) }
  local function q(v) return math.floor(v * 100 + 0.5) / 100 end
  local out = {}
  for ci, root in ipairs(set.anims) do
    local ok, clip = pcall(A.decodeAnimJoint, dat, root, 1)
    if ok and clip then
      local tr = clip.tracks[1] or {}
      local frames = math.floor(clip.frames + 0.5)
      local fr = {}
      for k = 0, frames do
        local function ch(c, d) local t = tr[c]; return t and A.sample(t, k) or d end
        fr[k + 1] = { q(ch(4, rest[4])), q(ch(5, rest[5])), q(ch(6, rest[6])), q(ch(1, rest[1]) * 1000) / 1000, q(ch(2, rest[2]) * 1000) / 1000, q(ch(3, rest[3]) * 1000) / 1000 }
      end
      out[ci] = { frames = frames, f = fr }
    end
  end
  return out
end

function M.collectTravel(imp, fs)
  local HalDat = require("src.colosseum.HalDat")
  local P = require("src.colosseum.RoomProps")
  local me, re = fs:find(M.TRAVEL.MODEL, M.MODEL_TYPE), fs:find(M.TRAVEL.REL, M.REL_TYPE)
  if not (me and re) then return end
  local okM, data = pcall(fs.read, fs, me)
  local okR, rel = pcall(fs.read, fs, re)
  if not (okM and data and okR and rel) then return end
  local dat = HalDat.parse(data)
  if not (dat and dat:root("scene_data")) and #data > 0x40 then dat = HalDat.parse(data:sub(0x41)) end
  if not (dat and dat:root("scene_data")) then return end
  local t = { fileId = me.id, sets = {}, rows = M.travelRows(rel) or {} }
  for _, set in ipairs(P.sets(dat)) do
    if set.root then
      local okB, rec = pcall(M.buildSet, imp, dat, set, M.TRAVEL.ARCHIVE, set.index)
      if okB and rec then t.sets[set.index] = rec
      elseif set.joints == 1 and #set.anims > 0 then
        local okP, path = pcall(M.pathSamples, dat, set)
        if okP then t.path = { set = set.index, clips = path } end
      end
    end
  end
  imp.ev34travel = t
  imp.stats.travelRows34 = #t.rows
end

function M.collect(imp, fs, archive)
  if archive == M.TRAVEL.ARCHIVE then pcall(M.collectTravel, imp, fs) end
  if not M.isEvent(fs, archive) then return end
  local HalDat = require("src.colosseum.HalDat")
  local P = require("src.colosseum.RoomProps")
  local se, me = fs:find(archive, M.SCRIPT_TYPE), fs:find(archive, M.MODEL_TYPE)
  local okS, scd = pcall(fs.read, fs, se)
  local okM, data = pcall(fs.read, fs, me)
  if not (okS and scd and okM and data) then return end
  if not require("src.colosseum.ScriptCode").parse(scd) then return end
  local dat = HalDat.parse(data)
  if not (dat and dat:root("scene_data")) and #data > 0x40 then dat = HalDat.parse(data:sub(0x41)) end
  if not (dat and dat:root("scene_data")) then return end
  local FI = require("src.colosseum.FieldImport")
  local room = { fileId = me.id, script = FI.SCRIPT_DIR .. archive .. ".scd", sets = {}, lights = M.lightFrames(dat) }
  imp:_write(room.script, scd)
  for _, set in ipairs(P.sets(dat)) do
    if set.root then
      local okB, rec = pcall(M.buildSet, imp, dat, set, archive, set.index)
      if okB and rec then room.sets[set.index] = rec end
    end
  end
  local okC, cam = pcall(require("src.colosseum.EventCamera").decode, dat)
  if okC and cam then room.cam = cam end
  imp.ev34 = imp.ev34 or {}
  imp.ev34[archive] = room
  imp.stats.eventRooms34 = (imp.stats.eventRooms34 or 0) + 1
end

function M.write(imp)
  local doc = { version = M.VERSION, rooms = imp.ev34 or {}, travel = imp.ev34travel }
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.ev34, imp.ev34travel = nil, nil
end

return M
