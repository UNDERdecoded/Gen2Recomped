-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 23 (XD-MAP) IMPORT PIECE (cacheVersion 23): THE WORLD MAP'S OWN TABLES.
-- No love.* here, no game data in this file: every number below is a start.dol / common_rel
-- ADDRESS or a row layout; the tables are read from the player's own disc at import
-- (docs/xd/FORMATS.md "Round 23 (XD-MAP)").
--
--   * THE DESTINATION ROWS (common_rel slot 0x804E87DC, count at - 4; 0x24 bytes; round 8 kept
--     +0x04 / +0x1C / +0x20 only): +0x00 u16 the slot (= its camera row), +0x02 u16 the voice /
--     narration id 40.60's mode plays (0x80012E44), +0x04 the unlock value id, +0x08 the slot's
--     DEBUG label element in window 0x54 (0x800101C4: drawn only with a debug flag), +0x0C the
--     MARKER object (file 0x1853 = w_map << 16 | 0x10NN: w_map's model set NN + 1), +0x10 the
--     PICTURE part (window 0x54's element 0x395, 0x80012CB8), +0x14 the TRAVEL TERRAIN (file id
--     << 16 | type << 8: move_demo = the desert, move_demo_B = the forest, 0x80010A68), +0x18 a
--     message id (not read by the map code), +0x1C the room, +0x20 the description (mode 1).
--   * THE CAMERA ROWS (worldmap_menu_rel: its prolog stores the table at 0x804E87E4, count at
--     0x804E87E0; 0x1C bytes: target offset x y z, then a b c d = the eye's distance back (z),
--     up (y), the turn about y (degrees) and the field of view; 0x80013670). Rows 0..17 = the
--     slots (the pick's zoom), 0x12 / 0x13 = the overview (0x13 once slot 5 is open).
--   * THE TRAVEL ROWS (start.dol: r13 - 0x7FA0 desert / r13 - 0x7F9C forest -> four 16-byte rows
--     each: the null path model, its animation, the joint the vehicle rides (+0x0A), the camera).
--   * THE VEHICLES (start.dol 0x80010EC8's lis / addi -> seven 0x14 rows: model, animation, the
--     particle joints x 3; 0x80011148 picks the row).
--   * THE NULL PATHS (worldmap.fsys's type-0x04 null_* DATs: a joint tree with one clip each and no
--     mesh): baked as the opening's rig is (Xd16Import.bake), keyed by file id.
-- Written: data/generated/xd_r23.lua = { dests = { [slot] = row }, cams = { [k] = { x, y, z, a, b,
--   c, d } }, moves = { desert = { [0..3] = row }, forest = ... }, vehicles = { [0..6] = row },
--   rigs = { [file id] = baked }, rigNames = { [file id] = name }, names = { [file id] = { archive, name } }
--   (worldmap / worldmap_char models), propMats = { [prop set] = .cman path }, ms68 = milestone row 68's story value }
--   * THE PROPS' MATERIAL CLIPS: w_map's markers carry their colour / fade in material clips (alpha 0.035 at rest)
--     that the room import does not keep for props: MatAnimImport.collect per prop set -> xd_map23/set<k>.cman

local M = {}
M.PATH = "data/generated/xd_r23.lua"
M.R13 = 0x804EFE20
M.SLOT_DESTS = 0x804E87DC
M.SLOT_CAMS = 0x804E87E4
M.ROW = 0x24
M.CAM_ROW = 0x1C
M.MOVE_SDA = { desert = -0x7FA0, forest = -0x7F9C }
M.MOVE_ROWS = 4
M.VEHICLE_CODE = 0x80010EC8 -- lis r3, hi ; addi r0, r3, lo (0x80010EC8 / 0x80010ECC)
M.VEHICLES = 7
M.MS_OFFSET = 0x888 -- 0x8001118C: lwz r0, 0x888(milestones) = row 68's +0x08 (its story value)
M.ARCHIVE = "worldmap"
M.CHAR_ARCHIVE = "worldmap_char" -- the vehicles (scooter_N100)
M.MAP = "w_map"
M.MAT_DIR = "data/generated/xd_map23/"
M.stats = { rigs = 0, dests = 0, cams = 0 }

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s16(v) return v and (v >= 0x8000 and v - 0x10000 or v) end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
local function q(v) return math.floor(v * 1000 + 0.5) / 1000 end
M.f32 = f32

-- (pure) one destination row at offset o
function M.destRow(s, o)
  return { slot = u16(s, o), voice = u16(s, o + 2), value = u32(s, o + 4), el = u32(s, o + 8), obj = u32(s, o + 0xC),
    pic = u32(s, o + 0x10), terrain = u32(s, o + 0x14), x18 = u32(s, o + 0x18), room = u32(s, o + 0x1C) % 0x10000,
    desc = u32(s, o + 0x20) }
end
function M.destRows(s, off, n)
  local out = {}
  for k = 0, (n or 0) - 1 do
    local o = off + k * M.ROW
    if o + M.ROW > #s then break end
    out[k] = M.destRow(s, o)
  end
  return out
end
-- (pure) camera rows (7 floats)
function M.camRows(s, off, n)
  local out = {}
  for k = 0, (n or 0) - 1 do
    local o = off + k * M.CAM_ROW
    if o + M.CAM_ROW > #s then break end
    local r = {}
    for j = 0, 6 do r[j + 1] = q(f32(s, o + j * 4)) end
    out[k] = r
  end
  return out
end

local function relTable(rel, slot)
  local Rel = require("src.colosseum.RelModule")
  local m = type(rel) == "string" and Rel.parse(rel)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), slot)
  if not off or not n or n <= 0 or n > 4096 then return nil end
  return off, n
end
M.relTable = relTable

-- start.dol helpers
local function dolAt(dol, addr)
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and addr >= a and addr < a + size then return off + addr - a end
  end
  return nil
end
M.dolAt = dolAt
local function word(dol, addr) local o = dolAt(dol, addr); return o and u32(dol, o) end
-- (pure) the address a lis rX, hi / addi rY, rX, lo pair builds
function M.lisAddi(w1, w2)
  if not (w1 and w2) or math.floor(w1 / 0x4000000) ~= 15 or math.floor(w2 / 0x4000000) ~= 14 then return nil end
  local hi, lo = w1 % 0x10000, w2 % 0x10000
  if lo >= 0x8000 then lo = lo - 0x10000 end
  return (hi * 0x10000 + lo) % 0x100000000
end
-- (pure) 16-byte travel rows / 0x14 vehicle rows at a start.dol address
function M.moveRows(dol, addr, n)
  local out = {}
  local o = addr and dolAt(dol, addr)
  if not o then return out end
  for k = 0, n - 1 do
    local b = o + k * 16
    out[k] = { null = u32(dol, b), anim = u32(dol, b + 4), joint = u16(dol, b + 0xA), cam = u32(dol, b + 0xC) }
  end
  return out
end
function M.vehicleRows(dol, addr, n)
  local out = {}
  local o = addr and dolAt(dol, addr)
  if not o then return out end
  for k = 0, n - 1 do
    local b = o + k * 0x14
    out[k] = { model = u32(dol, b), anim = u32(dol, b + 4), j = { u32(dol, b + 8), u32(dol, b + 0xC), u32(dol, b + 0x10) } }
  end
  return out
end
function M.fromDol(dol)
  local out = { moves = {}, vehicles = {} }
  if type(dol) ~= "string" then return out end
  for k, rel in pairs(M.MOVE_SDA) do out.moves[k] = M.moveRows(dol, word(dol, M.R13 + rel), M.MOVE_ROWS) end
  out.vehicles = M.vehicleRows(dol, M.lisAddi(word(dol, M.VEHICLE_CODE), word(dol, M.VEHICLE_CODE + 4)), M.VEHICLES)
  return out
end

-- the props' material clips -> data/generated/xd_map23/set<k>.cman (k = RoomProps' set index)
function M.propMats(imp, dat)
  local P = require("src.colosseum.RoomProps")
  local Scene = require("src.colosseum.HsdScene")
  local MAI = require("src.colosseum.models.MatAnimImport")
  local Fmt = require("src.colosseum.models.MatAnimFormat")
  local n = 0
  for si, set in pairs(P.propSets(dat)) do
    local ok, res = pcall(Scene.fromJObj, dat, set.root, { texDecode = false, skin = true })
    local okC, doc = false, nil
    if ok and res then okC, doc = pcall(MAI.collect, dat, res, function(t) return imp:_texture(t) end, si - 1) end
    if okC and doc and #doc.clips > 0 then
      local path = ("%sset%d.cman"):format(M.MAT_DIR, si)
      imp:_write(path, Fmt.compress(Fmt.build(doc)))
      imp.xd23.propMats[si] = path
      n = n + 1
    end
  end
  M.stats.propMats = n
  return n
end

-- import: the REL's cameras and the null paths (worldmap.fsys)
function M.collect(imp, fs, archive)
  if archive ~= M.ARCHIVE and archive ~= M.CHAR_ARCHIVE then return end
  imp.xd23 = imp.xd23 or { rigs = {}, rigNames = {}, cams = {}, names = {} }
  for _, e in ipairs(fs.entries) do -- the models' names by file id (the travel rows name them by id)
    if e.fileType == 0x04 and e.id and type(e.name) == "string" then imp.xd23.names[e.id] = { archive = archive, name = e.name } end
  end
  if archive ~= M.ARCHIVE then return end
  local HalDat = require("src.colosseum.HalDat")
  imp.xd23.propMats = imp.xd23.propMats or {}
  local X16 = require("src.xd.Xd16Import")
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x1C and e.name == "worldmap_menu_rel" then
      local ok, s = pcall(fs.read, fs, e)
      local off, n = nil, nil
      if ok and s then off, n = relTable(s, M.SLOT_CAMS) end
      if off then imp.xd23.cams = M.camRows(s, off, n); M.stats.cams = n end
    elseif e.fileType == 0x02 and e.name == M.MAP then
      -- the markers' / cursor's MATERIAL clips (their colour and fade ride them: diffuse alpha 0.035 at rest; the
      -- room import keeps no .cman for props): MatAnimImport.collect on each prop set alone
      local ok, s = pcall(fs.read, fs, e)
      local dat = ok and HalDat.parse(s)
      if dat then
        local okP, n = pcall(M.propMats, imp, dat)
        if not okP then imp.log[#imp.log + 1] = "xd23 map: prop materials: " .. tostring(n) end
      end
    elseif e.fileType == 0x04 and type(e.name) == "string" and e.name:match("^null_") and e.id then
      local ok, s = pcall(fs.read, fs, e)
      local dat = ok and HalDat.parse(s)
      if dat then
        local okB, rig, why = pcall(X16.bake, dat, function(d, sk, k) return imp:_anims(d, sk, k) end)
        if okB and rig then imp.xd23.rigs[e.id] = rig; imp.xd23.rigNames[e.id] = e.name; M.stats.rigs = M.stats.rigs + 1
        else imp.log[#imp.log + 1] = "xd23 map: null " .. tostring(e.name) .. ": " .. tostring(okB and why or rig) end
      end
    end
  end
end

function M.finish(imp, commonRel, dol)
  local d = imp.xd23 or { rigs = {}, rigNames = {}, cams = {} }
  local doc = { dests = {}, cams = d.cams or {}, rigs = d.rigs or {}, rigNames = d.rigNames or {}, names = d.names or {}, propMats = d.propMats or {}, moves = {}, vehicles = {} }
  local off, n = relTable(commonRel, M.SLOT_DESTS)
  if off then doc.dests = M.destRows(commonRel, off, n); M.stats.dests = n end
  local fd = M.fromDol(dol)
  doc.moves, doc.vehicles = fd.moves, fd.vehicles
  -- the vehicle rule's milestone (0x80011188: value 964 >= the milestone table's +0x888)
  local oM, nM = relTable(commonRel, 0x804E893C)
  if oM and M.MS_OFFSET < nM * 0x20 then doc.ms68 = u32(commonRel, oM + M.MS_OFFSET) end -- row 68's +0x08
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.xd23Map = { rigs = M.stats.rigs, dests = M.stats.dests, cams = M.stats.cams }
  imp.xd23 = nil
  return doc
end

function M.load(cache)
  if type(cache) ~= "table" then return nil end
  if cache._xd23 ~= nil then return cache._xd23 or nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  cache._xd23 = ok and type(v) == "table" and v or false
  return cache._xd23 or nil
end

return M
