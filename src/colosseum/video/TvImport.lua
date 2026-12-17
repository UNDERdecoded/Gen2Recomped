-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ROOMS' TV SCREENS AT IMPORT (tv round 1; needs a cacheVersion bump - the
-- STORY agent owns the number; an older cache has no TV data and the screens
-- keep their placeholder picture). No love.* here.
--
-- What the game does (start.dol, read from code; addresses are where the code
-- lives, not data):
--   * a room's REL carries a TV TABLE among its placement tables: 0x18-byte rows
--       +0x00 u16 picture width, +0x02 u16 height (256 x 256 on the USA disc)
--       +0x04 u32 KEY (the number native 171 selects)
--       +0x08 u32 the SCREEN: a file reference (file id << 16 | 0x10 << 8 | n) =
--             model set n of that scene file (the room's own DAT)
--       +0x0C u32 the BROADCAST model (file id << 16 | 0x10 << 8): a character
--             DAT (type 0x04: a news set with its presenter)
--       +0x10 u32 its clip (0-based)
--       +0x14 u32 the broadcast's CAMERA (file id << 16 | 0x18 << 8)
--     The room loader (0x801129CC -> 0x80117E58) reads it from the room record
--     (+0x48: count, table) and starts the row whose key is 0; native 171
--     (0x80117AE4) stops the running one and starts the row with key k
--     (returns 1; 0 when no row has that key, which leaves the screen blank).
--   * starting a row (0x80117BC0..): a w x h picture buffer (0x800EF5FC), the
--     broadcast model loaded (0x80113D34), its clip chosen (0x800ECCA8) and
--     played (0x800EC990), the camera found (0x800F9318), and EVERY texture of
--     the screen set's TObjs pointed at the buffer (0x800E563C -> 0x800DF028).
--     Stopping (0x80117C84, 0x80118070 on room exit) puts the textures back
--     (0x800E5550) and frees both.
--   * every frame (0x80113A0C -> 0x80117D14): the viewport and scissor set to
--     (0, 0, w-1, h-1), the broadcast's camera made current, the model drawn
--     (0x800E3760 flags 0x3010) and the frame copied into the buffer
--     (0x800D3410 / 0x800D3190), then the field's camera / viewport restored.
--     So the TV is a live 3D picture (render to texture), not a THP movie.
--
-- Output (data/generated/colosseum_tv1.lua):
--   { version, rooms = { [archive] = { w, h, screenFile, set (0-based),
--     screen = { texture hash... } (the textures the screen set's TObjs use),
--     rows = { { k, model = name, modelId, clip (0-based), cam = file id,
--     aspect, near, far } } } } }

local M = {}

M.VERSION = 1
M.PATH = "data/generated/colosseum_tv1.lua"
M.ROW = 0x18
M.REF_MODEL, M.REF_CAMERA = 0x10, 0x18
M.ROOM_TYPE, M.CHAR_TYPE, M.CAM_TYPE, M.REL_TYPE = 0x02, 0x04, 0x18, 0x1C

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
M.u32 = u32

-- pure: a file reference -> file id, type byte, sub index
function M.ref(v)
  v = math.floor(v or 0)
  return math.floor(v / 65536) % 65536, math.floor(v / 256) % 256, v % 256
end

local function isPow2(n) local p = 16; while p <= 1024 do if p == n then return true end; p = p * 2 end; return false end

-- pure: decode `count` rows at `off` of `s`; nil unless every row has the TV row's shape
function M.rows(s, off, count)
  if type(s) ~= "string" or not count or count < 1 or count > 64 then return nil end
  local out = {}
  for i = 0, count - 1 do
    local o = off + i * M.ROW
    local wh, k, screen, model, clip, cam = u32(s, o), u32(s, o + 4), u32(s, o + 8), u32(s, o + 12), u32(s, o + 16), u32(s, o + 20)
    if not cam then return nil end
    local w, h = math.floor(wh / 65536), wh % 65536
    local sid, st = M.ref(screen)
    local mid, mt, msub = M.ref(model)
    local cid, ct, csub = M.ref(cam)
    if not (isPow2(w) and isPow2(h)) then return nil end
    if st ~= M.REF_MODEL or mt ~= M.REF_MODEL or ct ~= M.REF_CAMERA or msub ~= 0 or csub ~= 0 then return nil end
    if sid == 0 or mid == 0 or cid == 0 or k > 0xFFFF or clip > 255 then return nil end
    local _, _, set = M.ref(screen)
    out[#out + 1] = { w = w, h = h, k = k, screenFile = sid, set = set, modelId = mid, clip = clip, cam = cid }
  end
  return out
end

-- pure: a TV table among a REL's placement tables (RoomRel.tables), or nil
function M.fromRel(raw)
  local R = require("src.colosseum.RoomRel")
  local ok, m = pcall(R.parseModule, raw)
  if not (ok and m) then return nil end
  local okT, tables = pcall(R.tables, raw, m)
  if not okT then return nil end
  for _, t in ipairs(tables or {}) do
    if t.span and t.count and t.count * M.ROW <= t.span and t.span < t.count * M.ROW + 8 then
      local rows = M.rows(raw, t.offset, t.count)
      if rows then return rows end
    end
  end
  return nil
end

-- the texture hashes ColosseumImport:_texture gives the TObjs of model set `set` (0-based)
function M.screenTextures(dat, set)
  local Scene = require("src.colosseum.HsdScene")
  local Import = require("src.colosseum.ColosseumImport")
  local roots = Scene.modelRoots(dat)
  local j = roots[set + 1]
  if not j then return {} end
  local r = Scene.fromJObj(dat, j, { texDecode = false })
  local seen, out = {}, {}
  for _, m in ipairs(r.meshes or {}) do
    for _, layer in ipairs({ m.texture, m.env }) do
      local t = type(layer) == "table" and layer.image
      if type(t) == "table" and t.raw then
        local key = t.raw:sub(t.rawOffset + 1, t.rawOffset + t.rawSize)
        if t.tlut then key = key .. t.raw:sub(t.tlut.offset + 1, t.tlut.offset + t.tlut.size) .. string.char(t.tlut.format % 256) end
        key = key .. ("|%d|%d|%d"):format(t.w, t.h, t.format)
        local h = Import.digest(key)
        if not seen[h] then seen[h] = true; out[#out + 1] = h end
      end
    end
  end
  return out
end

-- a camera DAT's CObjDesc aspect / near / far
function M.cameraShape(dat)
  local sd = dat:root("scene_data")
  local cs = sd and dat:ptr(sd + 4)
  local cobj = cs and dat:ptr(cs)
  if not cobj then return nil end
  return { aspect = dat:f32(cobj + 0x34), near = dat:f32(cobj + 0x28), far = dat:f32(cobj + 0x2C) }
end

local function doc(imp)
  imp.tv1 = imp.tv1 or { version = M.VERSION, rooms = {}, counts = { rooms = 0, rows = 0 } }
  return imp.tv1
end

-- FieldImport.collect's "-- tv" line: once per archive
function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not fs or not fs.entries then return end
  local rel
  for _, e in ipairs(fs.entries) do if e.fileType == M.REL_TYPE then rel = e; break end end
  if not rel then return end
  local okR, raw = pcall(fs.read, fs, rel)
  local rows = okR and raw and M.fromRel(raw)
  if not rows then return end
  local byId = {}
  for _, e in ipairs(fs.entries) do if e.id then byId[e.id] = byId[e.id] or {}; byId[e.id][e.fileType] = e end end
  local HalDat = require("src.colosseum.HalDat")
  local function dat(e) local ok, s = pcall(fs.read, fs, e); return ok and s and HalDat.parse(s) or nil end
  local d = doc(imp)
  local first = rows[1]
  local room = { w = first.w, h = first.h, screenFile = first.screenFile, set = first.set, screen = {}, rows = {} }
  local sf = byId[first.screenFile]
  local se = sf and sf[M.ROOM_TYPE]
  if sf and not se then for _, e in pairs(sf) do se = e; break end end
  local sdat = se and dat(se)
  if sdat then local ok, list = pcall(M.screenTextures, sdat, first.set); if ok then room.screen = list end end
  local camShape = {}
  for _, r in ipairs(rows) do
    local me = byId[r.modelId] and byId[r.modelId][M.CHAR_TYPE]
    local row = { k = r.k, model = me and me.name or nil, modelId = r.modelId, clip = r.clip, cam = r.cam }
    if camShape[r.cam] == nil then
      local ce = byId[r.cam] and byId[r.cam][M.CAM_TYPE]
      local cd = ce and dat(ce)
      camShape[r.cam] = cd and M.cameraShape(cd) or false
    end
    local cs = camShape[r.cam]
    if cs then row.aspect, row.near, row.far = cs.aspect, cs.near, cs.far end
    room.rows[#room.rows + 1] = row
    d.counts.rows = d.counts.rows + 1
  end
  d.rooms[archive] = room
  d.counts.rooms = d.counts.rooms + 1
end

-- FieldImport's write section ("-- tv")
function M.write(imp)
  local d = imp.tv1
  if not d then d = doc(imp) end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize({ version = d.version, rooms = d.rooms }) .. "\n")
  if imp.stats then imp.stats.tv1 = d.counts end
  imp.tv1 = nil
  return d
end

-- run time: the document, or nil on an older cache
function M.load(cache)
  if not cache then return nil end
  if cache._tv1 == nil then
    local ok, v = pcall(cache.loadLua, cache, M.PATH)
    cache._tv1 = ok and type(v) == "table" and type(v.rooms) == "table" and v or false
  end
  return cache._tv1 or nil
end

return M
