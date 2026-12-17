-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE POKeMON MODELS' TABLES AT IMPORT (round 17, cacheVersion 16). No love.* here.
--
-- Read from the disc (FORMATS.md ".pkx", "The summary's POKeMON picture"):
--   * each pkx_<name> archive's .pkx header (type 0x1E entry): +0x00 u32 the
--     DAT's size, +0x04 u32 a trailing block's size, +0x08 u32 the motion
--     count, +0x0C i32 the SIZE CLASS (the summary's zoom: -2..3); after the
--     0x40-byte header the DAT, then the trailing block (each 32-byte
--     aligned), then the MOTION TABLE: 0xD0-byte rows, +0x00 u32 a count,
--     +0x04 u32 the part count, +0x10.. timing words (half frames), +0x8C
--     (u32 kind, u32 the DAT's animation index) per part. Motion 0 is the
--     idle (its length = 2 x the animation's frames on the models checked).
--   * the species -> model table in start.dol (0x80370BD0, read by the model
--     maker 0x801DE190): 12-byte rows by species, +0x00 u32 the archive id
--     (the fsys header's), +0x04 u32 the file (id << 16 | 0x1E << 8), +0x08
--     u32 the species' name id; an empty row falls back to row 282's model.
--     Unown (species 201) reads its own table (0x80374E40: 8-byte rows, id + file, by letter).
--   * the summary's zoom by species: the switch at 0x8025FA20 (cmpwi /
--     branches / lfs from the small-data area), run here over every species.
--   * the summary viewer's camera and light constants (0x8010A5BC /
--     0x8010AB00): the r2 small-data floats and the colour block at
--     0x80271F38.
-- Written: colosseum_pkx.lua = { species = {[sp] = archive}, unown = {archive...},
-- fallback = archive, models = {[archive] = {id, size, idle}}, zoom = {[sp] = k},
-- zoomDefault, view = {...} }.

local I = {}

I.PATH = "data/generated/colosseum_pkx.lua"
I.FILE_TYPE = 0x1E
I.SPECIES_TABLE, I.SPECIES_ROW, I.SPECIES_MAX = 0x80370BD0, 12, 0x1A0
I.FALLBACK_ROW = 282
I.UNOWN, I.UNOWN_TABLE, I.UNOWN_ROW, I.UNOWN_MAX = 201, 0x80374E40, 8, 40
I.MOTION_ROW, I.MOTION_IDLE_ANIM = 0xD0, 0x90
I.ZOOM_FN = 0x8025FA20
I.COLOURS = 0x80271F38
-- the r2 offsets the viewer code loads (0x8010AB00 / 0x8010A5BC)
I.R2 = {
  fovy = -0x6804, halfTan = -0x6800, fill = -0x681c, rotX = -0x6828, rotY = -0x6824,
  lightDx = -0x67fc, lightDy = -0x67f8, eyeX = -0x6814, farLight = -0x682c,
  -- the size class's divisor: classes -2, -1, 0, 1, 2, 3
  cls = { [-2] = -0x681c, [-1] = -0x6818, [0] = -0x6814, [1] = -0x6810, [2] = -0x680c, [3] = -0x6808 },
}

local function u32(s, o)
  local a, b, c, d = string.byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function i32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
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
I.f32 = f32
local function align32(n) return math.floor((n + 0x1F) / 0x20) * 0x20 end

-- ---- the .pkx header + motion table (pure) ---------------------------------------------
function I.parseHead(s)
  if type(s) ~= "string" or #s < 0x40 then return nil end
  local dat, trail, count, cls = u32(s, 0), u32(s, 4), u32(s, 8), i32(s, 0x0C)
  if not (dat and dat > 0 and dat < #s and count and count <= 64) then return nil end
  local out = { size = (cls and cls >= -2 and cls <= 3) and cls or 0, motions = count }
  local o = 0x40 + align32(dat)
  if trail and trail > 0 then o = o + align32(trail) end
  if count > 0 and o + I.MOTION_ROW <= #s then
    local parts = u32(s, o + 4)
    local anim = i32(s, o + I.MOTION_IDLE_ANIM)
    if parts and parts >= 1 and anim and anim >= 0 and anim < 64 then out.idle = anim end
  end
  -- round 18 (cacheVersion 17): every motion's parts (the DAT animations, kind 0) and its
  -- timing words (+0x10.., half frames: the battle's hit / end marks) -> out.mot[k]
  out.mot = I.motions(s, o, count)
  return out
end

function I.motions(s, o, count)
  local mot = {}
  for k = 0, count - 1 do
    local b = o + k * I.MOTION_ROW
    if b + I.MOTION_ROW > #s then break end
    local parts = u32(s, b + 4) or 0
    local a, t = {}, {}
    for p = 0, math.min(parts, 8) - 1 do
      local kind, anim = u32(s, b + 0x8C + 8 * p), i32(s, b + 0x90 + 8 * p)
      if kind == 0 and anim and anim >= 0 and anim < 64 then a[#a + 1] = anim end
    end
    for j = 0, 15 do
      local v = u32(s, b + 0x10 + 4 * j)
      if v and v > 0 and v < 0x10000 then t[#t + 1] = v end
    end
    if #a > 0 then mot[k] = { a = a, t = t } end
  end
  return mot
end

-- per archive (FieldImport.collect): a pkx_ archive's model header
function I.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^pkx_") then return end
  local name = archive:sub(5)
  local e = fs:find(name, I.FILE_TYPE)
  if not e then
    for _, x in ipairs(fs.entries) do if x.fileType == I.FILE_TYPE then e = x; break end end
  end
  if not e then return end
  local ok, s = pcall(fs.read, fs, e)
  local h = ok and I.parseHead(s)
  imp.pkxModels = imp.pkxModels or {}
  imp.pkxById = imp.pkxById or {}
  local rec = h or {}
  rec.id = fs.archiveId
  imp.pkxModels[archive] = rec
  if fs.archiveId then imp.pkxById[fs.archiveId] = archive end
end

-- ---- start.dol ----------------------------------------------------------------------------
local function findR2(dol, secs)
  for _, sec in ipairs(secs) do
    if sec.text then
      for o = sec.off, sec.off + sec.size - 8, 4 do
        local w = u32(dol, o)
        -- lis r2, hi ; ori r2, r2, lo
        if w and math.floor(w / 0x10000) == 0x3C40 then
          local w2 = u32(dol, o + 4)
          if w2 and math.floor(w2 / 0x10000) == 0x6042 then
            return (w % 0x10000) * 0x10000 + (w2 % 0x10000)
          end
        end
      end
    end
  end
  return nil
end
I.findR2 = findR2

-- run the zoom switch (cmpwi r0 / beq / bge / blt / bgt / ble / bne / b / lfs fN,d(r2))
-- for one species; nil when an instruction is not one of those
function I.runSwitch(dol, secs, fnAddr, r2, sp)
  local UL = require("src.colosseum.UiLayout")
  local function word(a) local o = UL.offsetOf(secs, a); return o and u32(dol, o) end
  local pc, cr, val = fnAddr, 0, nil
  for _ = 1, 400 do
    local w = word(pc)
    if not w then return nil end
    local op = math.floor(w / 0x4000000)
    local rest = w % 0x4000000
    local imm = w % 0x10000
    if imm >= 0x8000 then imm = imm - 0x10000 end
    if op == 21 then -- rlwinm (clrlwi): r0 = species
    elseif op == 48 then -- lfs
      local ra = math.floor(rest / 0x10000) % 32
      if ra ~= 2 then return nil end
      local o = UL.offsetOf(secs, r2 + imm)
      val = o and f32(dol, o)
    elseif op == 11 then -- cmpwi crf, ra, imm
      cr = (sp > imm) and 1 or ((sp < imm) and -1 or 0)
    elseif op == 10 then -- cmplwi: past the switch
      return val
    elseif op == 16 then -- bc
      local bo = math.floor(rest / 0x200000) % 32
      local bi = math.floor(rest / 0x10000) % 32 % 4
      local bd = w % 0x10000 - w % 4
      if bd >= 0x8000 then bd = bd - 0x10000 end
      local bitSet = (bi == 0 and cr < 0) or (bi == 1 and cr > 0) or (bi == 2 and cr == 0)
      local take
      if bo == 12 then take = bitSet elseif bo == 4 then take = not bitSet elseif bo == 20 then take = true else return nil end
      if take then pc = pc + bd else pc = pc + 4 end
      goto continue
    elseif op == 18 then -- b
      local li = w % 0x4000000 - w % 4
      if li >= 0x2000000 then li = li - 0x4000000 end
      pc = pc + li
      goto continue
    else
      return nil
    end
    pc = pc + 4
    ::continue::
  end
  return nil
end

function I.build(dol, byId, models)
  local doc = { version = 1, species = {}, unown = {}, models = models or {}, zoom = {}, counts = {} }
  if type(dol) ~= "string" then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  byId = byId or {}
  local function row(addr, k, stride)
    local o = UL.offsetOf(secs, addr + k * (stride or I.SPECIES_ROW))
    if not o then return nil end
    local id, ref = u32(dol, o), u32(dol, o + 4)
    if not (id and ref) then return nil end
    if id == 0 and ref == 0 then return false end
    if math.floor(ref / 0x100) % 0x100 ~= I.FILE_TYPE then return nil end
    return byId[id] or false, id
  end
  local n = 0
  for k = 1, I.SPECIES_MAX do
    local a = row(I.SPECIES_TABLE, k)
    if a == nil then break end
    if a then doc.species[k] = a; n = n + 1 end
  end
  doc.counts.species = n
  doc.fallback = row(I.SPECIES_TABLE, I.FALLBACK_ROW) or nil
  for k = 0, I.UNOWN_MAX - 1 do
    local a = row(I.UNOWN_TABLE, k, I.UNOWN_ROW)
    if not a then break end
    doc.unown[#doc.unown + 1] = a
  end
  local r2 = findR2(dol, secs)
  doc.r2 = r2
  if r2 then
    local function rf(d) local o = UL.offsetOf(secs, r2 + d); return o and f32(dol, o) end
    local default = rf(-0x5010)
    doc.zoomDefault = default
    local z = 0
    for sp = 1, I.SPECIES_MAX do
      local v = I.runSwitch(dol, secs, I.ZOOM_FN, r2, sp)
      if v and default and math.abs(v - default) > 1e-6 then doc.zoom[sp] = math.floor(v * 1000 + 0.5) / 1000; z = z + 1 end
    end
    doc.counts.zoom = z
    local v = { cls = {} }
    for k, d in pairs(I.R2) do if type(d) == "number" then v[k] = rf(d) end end
    for c, d in pairs(I.R2.cls) do v.cls[c] = rf(d) end
    local co = UL.offsetOf(secs, I.COLOURS)
    if co then
      v.light = { f32(dol, co), f32(dol, co + 4), f32(dol, co + 8) }
      v.eye = { f32(dol, co + 0x0C), f32(dol, co + 0x10), f32(dol, co + 0x14) }
      v.ambient = { f32(dol, co + 0x3C), f32(dol, co + 0x40), f32(dol, co + 0x44) }
    end
    doc.view = v
  end
  return doc
end

function I.write(imp, dol)
  local doc = I.build(dol, imp.pkxById, imp.pkxModels)
  imp:_write(I.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.pkxSpecies = doc.counts.species or 0
    imp.stats.pkxZoom = doc.counts.zoom or 0
  end
  imp.pkxModels, imp.pkxById = nil, nil
  return doc
end

return I
