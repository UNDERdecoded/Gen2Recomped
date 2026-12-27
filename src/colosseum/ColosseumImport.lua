-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE COLOSSEUM IMPORT: the player's disc -> the cache, once.
--
-- Shaped like a Pokemon extractor so the launcher's import worker
-- (src/import/rom_import_worker.lua, a separate Lua state) runs it unchanged:
--
--   ColosseumImport.new(bytes, version, manifest, onProgress) -> extractor
--   extractor:run()
--
-- `bytes` is unused (a disc is 1.4 GB; nothing holds it in memory):
-- `manifest = { colosseum = true, discPath = <path> }` names the disc, which
-- is read in place (CISO or ISO; a save-directory path on Android).
--
-- IDENTITY (why not the Redump SHA-1 here): hashing the full 1.4 GB image
-- costs ~48 s on desktop and minutes on a phone, on top of the import. The
-- import instead checks, for free or nearly so:
--   1. the header (game id GC6E01) and the SHA-1 of the FST -- every file's
--      name, offset and size (GameVersion.colosseum.fstSha1);
--   2. a CONTENT DIGEST of every byte it reads: MD5 per .fsys archive (C
--      speed through love.data.hash, ~1 s for all 367 MB), the MD5 of those
--      digests in FST order compared with GameVersion.colosseum.fsysMd5.
-- Together they pin the exact retail files the cache is built from (the
-- only bytes the cache can contain), so a modified or damaged disc is
-- refused. The full Redump hash stays available as an optional "verify
-- disc" step (DiscIdentity.redumpSha1) -- it additionally covers the DOL,
-- sound banks, videos and padding, none of which this import reads.
--
-- WHAT IS WRITTEN (all under the game's prefix, CacheFs conventions; the
-- worker cleared data/generated + assets/generated first and turned on
-- CacheFs.bulkWrites, and packs both trees on the PS5):
--   assets/generated/m/<id>.cmdl   one per distinct model (CmdlFormat, lz4)
--   assets/generated/t/<hash>.dds  CMPR textures: DXT1 + full mip chain
--   assets/generated/t/<hash>.rgba other formats: RGBA8 (CRGB, lz4)
--   assets/generated/a/<id>.canm   joint animations of a skinned model
--     (CanmFormat; cacheVersion 2: characters + Pokemon carry a skeleton)
--   assets/generated/t/<hash>.lo   half-size RGBA8 variant of an .rgba
--     (>= 64 px); a .dds's low-detail variant is its own mip 1
--   data/generated/colosseum_index.lua  the lazy-load index: rooms, models,
--     Pokemon, textures, stats, identity, cacheVersion -- written LAST, so
--     its presence means the import finished (isReady checks it; the
--     launcher's rom-cache.complete marker comes after that).
--   data/generated/colosseum_done.lua   a small stamp after the index (what
--     isReady reads: cacheVersion, complete, counts).
--   round 4 (cacheVersion 3): each room record's `field` (the room REL's
--     entry points, character rows and 6-float markers: RoomRel) and the
--     index's `characters` (common_rel's field character table: model name,
--     animation slots, radius: CharTable) -- the field mode (field/Field)
--     reads both, never the disc.

local DiscImage = require("src.colosseum.DiscImage")
local GcDisc = require("src.colosseum.GcDisc")
local Fsys = require("src.colosseum.Fsys")
local HalDat = require("src.colosseum.HalDat")
local Scene = require("src.colosseum.HsdScene")
local Gx = require("src.colosseum.GxTexture")
local Tex = require("src.colosseum.TexCodec")
local Cmdl = require("src.colosseum.CmdlFormat")

local Import = {}
Import.__index = Import

Import.INDEX = "data/generated/colosseum_index.lua"
Import.DONE = "data/generated/colosseum_done.lua"
Import.MODEL_DIR = "assets/generated/m/"
Import.TEX_DIR = "assets/generated/t/"
Import.ANIM_DIR = "assets/generated/a/"
Import.COLL_DIR = "assets/generated/c/"
Import.CCD_TYPE = 0x06 -- room collision (CcdCollision), cached as stored (lz4)
-- model types that keep a skeleton, skin weights and animations (v2)
Import.SKIN_TYPES = { [0x04] = true, [0x1E] = true }
-- xd39o15: XD character models' BRANCH-shown HIDDEN joints + visibility (models/BranchVis32.charShow15 / charTracks15:
-- the opening's SHADOW LUGIA red eye flare). ON since XD cache 33 (xd33c; cache 32 was imported without it).
-- Colosseum unchanged (branchVis32 is XD-only).
Import.CHARVIS15 = not (os and os.getenv and os.getenv("XD_CHARVIS15") == "0") -- xd33c: ON for the XD cache 33 bump (XD_CHARVIS15=0 = old v32 output)
-- xd39o16: XD skinned models' no-IB joints with a 0 rest-scale axis decode in their rest world with those axes as 1 and
-- keep its inverse as the invBind (HsdScene opts.zeroScale16): Michael's AURA READER inner lens (pkx_rinto_1102 j62,
-- 15 verts collapsed to a point). ON since XD cache 33 (xd33c). Colosseum unchanged.
Import.LENS16 = not (os and os.getenv and os.getenv("XD_LENS16") == "0") -- xd33c: ON for the XD cache 33 bump (XD_LENS16=0 = old v32 output)
-- .pkx entries that are trainers, not Pokemon (battle models: "<class>_aN")
function Import.isTrainerPkx(name) return type(name) == "string" and name:match("_a%d+$") ~= nil end
-- file types that hold a scene_data model (FORMATS.md)
Import.MODEL_TYPES = { [0x02] = "rooms", [0x04] = "models", [0x1E] = "pokemon" }
Import.LO_MIN = 64 -- textures at least this wide/high also get a half-size variant

-- ---- helpers -------------------------------------------------------------------
local function hexOf(bin)
  if love and love.data and love.data.encode then
    return love.data.encode("string", "hex", bin)
  end
  return (bin:gsub(".", function(c) return ("%02x"):format(c:byte()) end))
end

-- MD5 (C, love.data) or a SHA-1 prefix where love.data is missing (tests).
local function digest(s)
  if love and love.data and love.data.hash then return hexOf(love.data.hash("md5", s)) end
  return require("src.colosseum.Sha1Stream").hash(s):sub(1, 32)
end
Import.digest = digest
-- round 42: the content check's value when digest() falls back to SHA-1 (no love.data): MD5 -> SHA-1 prefix form
Import.FSYS_SHA1_PREFIX = { ["49af478e60aa40559837f82241778eca"] = "ce9240b66cd91d800430236839b69159" }

-- A Lua literal for plain data (strings, numbers, booleans, tables).
local function serialize(v, indent, out)
  indent = indent or ""
  out = out or {}
  local t = type(v)
  if t == "string" then out[#out + 1] = ("%q"):format(v)
  elseif t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then out[#out + 1] = "0"
    elseif v == math.floor(v) and math.abs(v) < 2 ^ 53 then out[#out + 1] = ("%d"):format(v)
    else out[#out + 1] = ("%.6g"):format(v) end
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" then
    local n = #v
    local inner = indent .. " "
    out[#out + 1] = "{"
    for i = 1, n do serialize(v[i], inner, out); out[#out + 1] = "," end
    local keys = {}
    for k in pairs(v) do
      if not (type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)) then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
      out[#out + 1] = "\n" .. inner
      if type(k) == "string" and k:match("^[%a_][%w_]*$") then out[#out + 1] = k
      else out[#out + 1] = "["; serialize(k, inner, out); out[#out + 1] = "]" end
      out[#out + 1] = "="
      serialize(v[k], inner, out)
      out[#out + 1] = ","
    end
    out[#out + 1] = "}"
  else out[#out + 1] = "nil" end
  return out
end
function Import.serialize(v) return table.concat(serialize(v)) end

-- Open the disc: a real path (io) first, then a save-directory path.
function Import.openDisc(path)
  if type(path) ~= "string" or path == "" then return nil, "no disc path" end
  local img, err, kind = DiscImage.openPath(path)
  if img then return img end
  if kind then return nil, err, kind end
  if love and love.filesystem and love.filesystem.newFile and love.filesystem.getInfo
      and love.filesystem.getInfo(path, "file") then
    local f = love.filesystem.newFile(path)
    if f and f:open("r") then return DiscImage.openHandle(f, path) end
  end
  return nil, err
end

-- Robust bounds (2..98 percentile of a vertex sample): rooms carry a skybox
-- far beyond the walkable area; the viewer frames this core instead.
local function coreBounds(res)
  local xs, ys, zs = {}, {}, {}
  local total = 0
  for _, m in ipairs(res.meshes) do total = total + #m.verts / 12 end
  local step = math.max(1, math.floor(total / 4000)) * 12
  for _, m in ipairs(res.meshes) do
    local v = m.verts
    for i = 1, #v, step do
      if v[i] == v[i] then xs[#xs + 1], ys[#ys + 1], zs[#zs + 1] = v[i], v[i + 1], v[i + 2] end
    end
  end
  if #xs < 8 then return nil end
  table.sort(xs); table.sort(ys); table.sort(zs)
  local function q(t, f) return t[math.max(1, math.min(#t, math.floor(#t * f + 0.5)))] end
  return { q(xs, .02), q(ys, .02), q(zs, .02) }, { q(xs, .98), q(ys, .98), q(zs, .98) }
end

-- ---- the extractor ---------------------------------------------------------------
function Import.new(bytes, version, manifest, onProgress)
  local self = setmetatable({}, Import)
  self.version = version or "colosseum"
  self.discPath = type(manifest) == "table" and (manifest.discPath or manifest.romPath) or nil
  self.onProgress = onProgress
  self.opts = type(manifest) == "table" and manifest.options or {}
  return self
end

-- write through CacheFs (the worker set its prefix) or an injected writer
function Import:_write(rel, data)
  if self.writer then return self.writer(rel, data) end
  local CacheFs = require("src.import.CacheFs")
  local ok, err = CacheFs.write(rel, data)
  if not ok then error("could not write " .. rel .. ": " .. tostring(err), 0) end
  self.bytesWritten = (self.bytesWritten or 0) + #data
  self.filesWritten = (self.filesWritten or 0) + 1
  return true
end

function Import:_progress(i, n, stage)
  if self.onProgress then self.onProgress(i, math.max(1, n), stage, i, n) end
end

-- one texture into the cache (once per distinct image+palette)
function Import:_texture(tex)
  local raw, off, size = tex.raw, tex.rawOffset, tex.rawSize
  local w, h, fmt = tex.w, tex.h, tex.format
  local tl = tex.tlut
  local key = raw:sub(off + 1, off + size)
  if tl then key = key .. raw:sub(tl.offset + 1, tl.offset + tl.size) .. string.char(tl.format % 256) end
  key = key .. ("|%d|%d|%d"):format(w, h, fmt)
  local hash = digest(key)
  local rec = self.textures[hash]
  if rec then rec.uses = rec.uses + 1; return hash end
  local t0 = os.clock()
  rec = { w = w, h = h, f = Gx.FORMAT_NAMES[fmt] or tostring(fmt), uses = 1 }
  local rgba
  if fmt == 14 and w % 4 == 0 and h % 4 == 0 and not self.opts.noDxt then
    local level0 = Tex.cmprToDxt1(raw, off, w, h)
    local levels = { level0 }
    -- the mip chain (decode + re-encode: most of the import's CPU time) is
    -- skipped where it is not worth it (phones: options.mips == false; their
    -- GPUs mostly lack DXT1, so TexCache decodes level 0 and the GPU mips)
    if self.opts.mips ~= false then
      rgba = Tex.decodeDxt1(level0, w, h)
      levels = Tex.mipChain(level0, rgba, w, h)
    end
    local dds = Tex.dds(levels, w, h)
    self:_write(Import.TEX_DIR .. hash .. ".dds", dds)
    rec.k = "dxt"; rec.mips = #levels
    self.stats.texBytesDxt = self.stats.texBytesDxt + #dds
  else
    local terr
    rgba, terr = Gx.decode(raw, off, w, h, fmt, tl)
    if not rgba then self.stats.texFailures = self.stats.texFailures + 1; return nil end
    local packed = Tex.packRgba(rgba, w, h, true)
    self:_write(Import.TEX_DIR .. hash .. ".rgba", packed)
    rec.k = "rgba"
    self.stats.texBytesRgba = self.stats.texBytesRgba + #packed
  end
  -- the low-detail variant: a DDS already has it (mip 1, sliced at load
  -- time, TexCache); RGBA textures get a half-size file
  if rec.k == "rgba" and math.max(w, h) >= Import.LO_MIN then
    local half, w2, h2 = Tex.halve(rgba, w, h)
    local packed = Tex.packRgba(half, w2, h2, true)
    self:_write(Import.TEX_DIR .. hash .. ".lo", packed)
    rec.lo = true
    self.stats.texBytesLo = self.stats.texBytesLo + #packed
  end
  self.textures[hash] = rec
  self.stats.textures = self.stats.textures + 1
  self.stats.texSeconds = self.stats.texSeconds + (os.clock() - t0)
  return hash
end

-- one model entry -> index record (or nil when it has nothing to draw)
function Import:_model(fs, e, archive)
  local data = fs:read(e)
  if not data then return nil end
  local ddig = digest(data)
  local known = self.byDigest[ddig]
  local dat = HalDat.parse(data)
  if not (dat and dat:root("scene_data")) and #data > 0x40 then dat = HalDat.parse(data:sub(0x41)) end
  if not (dat and dat:root("scene_data")) then self.stats.noScene = self.stats.noScene + 1; return nil end
  local rec = { name = e.name, archive = archive, type = e.fileType }
  if known then
    -- the same DAT bytes under another name: share the file
    for k, v in pairs(known) do if rec[k] == nil then rec[k] = v end end
    rec.file = known.file
    self.stats.sharedModels = self.stats.sharedModels + 1
    return rec
  end
  local t0 = os.clock()
  -- characters and Pokemon keep their skeleton + skin (cacheVersion 2);
  -- rooms stay static (their few animated props: PLAN.md)
  local skin = Import.SKIN_TYPES[e.fileType] and self.opts.skin ~= false
  -- round 8 (cacheVersion 7): a room's animated props (its doors) become
  -- small skinned models of their own; the static room leaves them out
  local props, skipRoots
  local ambient, jointTag -- models: the big sets' moving parts (models/BigSetImport)
  if e.fileType == 0x02 and self.opts.props ~= false then
    local Canm = require("src.colosseum.CanmFormat")
    local env = { texture = function(img) return self:_texture(img) end, write = function(p, b) self:_write(p, b) end,
      digest = digest, modelDir = Import.MODEL_DIR, animDir = Import.ANIM_DIR, compress = Cmdl.compress,
      compressAnim = Canm.compress }
    env.branchVis = self.branchVis32 -- xd32c: XD's importer only (XdImport.new): BRANCH visibility tracks (models/BranchVis32); nil for Colosseum
    local pok, pr, sk = pcall(require("src.colosseum.RoomProps").build, dat, env)
    if pok then
      if #pr > 0 then props, skipRoots = pr, sk end
      self.stats.roomProps = (self.stats.roomProps or 0) + #pr
    else self.log[#self.log + 1] = archive .. ":" .. e.name .. " props: " .. tostring(pr) end
    do local bok, bp, bt = pcall(require("src.colosseum.models.BigSetImport").build, dat, env, skipRoots); if bok and #bp > 0 then ambient, jointTag = bp, bt elseif not bok then self.log[#self.log + 1] = archive .. ":" .. e.name .. " big sets: " .. tostring(bp) end end -- models
  end
  local envOwners = skin and select(2, pcall(require("src.colosseum.models.Skin43").animatedOwners, dat)) or nil -- models: owners whose envelope model matrix a clip animates
  if type(envOwners) ~= "table" then envOwners = nil end
  local sets114; if e.fileType == 0x02 then local okH, tH, sH = pcall(require("src.colosseum.models.SetHide114").importTags, dat, fs, e); if okH and tH then local tB = jointTag; jointTag = function(j) local v = tB and tB(j); if v ~= nil then return v end; return tH(j) end; sets114 = sH end end -- fixcore2: sets a script hides with native 114 that have no animation get materials of their own (models/SetHide114)
  local charShow15 = skin and self.branchVis32 and Import.CHARVIS15 and select(2, pcall(require("src.colosseum.models.BranchVis32").charShow15, dat)) or nil -- xd39o15: XD character models' BRANCH-shown HIDDEN joints
  if type(charShow15) ~= "table" then charShow15 = nil end
  local ok, res = pcall(Scene.decode, dat, { texDecode = false, skin = skin, skipRoots = skipRoots, jointTag = jointTag, envAnimOwners = envOwners, showHidden = charShow15, zeroScale16 = (skin and self.branchVis32 and Import.LENS16) or nil }) -- models: jointTag, envAnimOwners; xd39o15: showHidden; xd39o16: zeroScale16 (XD only)
  if not ok then
    self.stats.decodeErrors = self.stats.decodeErrors + 1
    self.log[#self.log + 1] = archive .. ":" .. e.name .. " " .. tostring(res)
    return nil
  end
  self.stats.decodeSeconds = self.stats.decodeSeconds + (os.clock() - t0)
  if #res.meshes == 0 then self.stats.emptyModels = self.stats.emptyModels + 1; return nil end
  local t1, tx = os.clock(), self.stats.texSeconds
  local bytes, info = Cmdl.build(res, function(tex) return self:_texture(tex.image) end)
  if res.skel and res.skel.ownerAnim and info.palOwner and info.palette > require("src.colosseum.models.Skin43").MAX_PALETTE then -- models: owner slots would push the palette past the GPU buckets: drop them
    res.skel.ownerAnim = nil
    bytes, info = Cmdl.build(res, function(tex) return self:_texture(tex.image) end)
    self.stats.envOwnerDropped = (self.stats.envOwnerDropped or 0) + 1
  end
  local t2 = os.clock()
  t2 = t2 - (self.stats.texSeconds - tx)
  local stored = Cmdl.compress(bytes)
  local id = ddig:sub(1, 20)
  local file = Import.MODEL_DIR .. id .. ".cmdl"
  self:_write(file, stored)
  self.stats.packSeconds = self.stats.packSeconds + (t2 - t1)
  self.stats.modelBytes = self.stats.modelBytes + #stored
  self.stats.modelRawBytes = self.stats.modelRawBytes + #bytes
  self.stats.vertices = self.stats.vertices + info.verts
  self.stats.triangles = self.stats.triangles + info.triangles
  local cmn, cmx = coreBounds(res)
  rec.file = file
  rec.verts, rec.tris, rec.mats = info.verts, info.triangles, info.materials
  rec.tex = info.textures
  rec.bmin, rec.bmax = info.bmin, info.bmax
  rec.cmin, rec.cmax = cmn, cmx
  rec.bytes = #stored
  rec.joints = res.stats.joints
  rec.props = props -- round 8: RoomProps
  if info.palOwner then pcall(require("src.colosseum.models.Skin43").write, self, dat, res, info, id, rec) end -- models: the per-frame envelope model matrix (.cenv)
  if skin and res.skel then pcall(require("src.colosseum.models.IkImport").write, self, dat, res, id, rec) end -- models: the IK chains for the game's solve (.cik, models/HsdIK)
  pcall(require("src.colosseum.models.TevImport").write, self, dat, res, id, rec) -- models r4: TObj TEV / KONST colours (.ctev, models/TevColor)
  if ambient then pcall(require("src.colosseum.models.BigSetImport").hideLists, res, ambient); rec.ambient = ambient; self.stats.ambientSets = (self.stats.ambientSets or 0) + #ambient end -- models
  if sets114 then local okL, l = pcall(require("src.colosseum.models.SetHide114").hideLists, res, sets114); if okL then rec.sets114 = l end end -- fixcore2: their room material numbers (models/SetHide114)
  if e.fileType == 0x02 then local okC, c100 = pcall(require("src.colosseum.field.Cam99").importRoom, dat); if okC and c100 then rec.cam100 = c100 end end -- r100: the room DAT's own camera = the floor's first field camera (field/Cam99; next import)
  do local okM, eM = pcall(require("src.colosseum.models.MatAnimImport").model, self, dat, res, id, rec, data, e.fileType); if not okM then self.log[#self.log + 1] = archive .. ":" .. e.name .. " mat: " .. tostring(eM) end end -- models: material animation (.cman, cacheVersion 43)
  -- the model's own light set (ambient + up to 3 infinite lights), for
  -- materials with the DIFFUSE render-mode bit (characters, Pokemon)
  -- (rooms light with point lights too: not drawn yet, PLAN.md)
  local lok, lights = pcall(Scene.lights, dat)
  if skin and lok and lights and #lights.infinite > 0 then
    local q = function(v) return math.floor(v * 1000 + 0.5) / 1000 end
    local inf = {}
    for i = 1, math.min(3, #lights.infinite) do
      local l = lights.infinite[i]
      inf[i] = { q(l[1]), q(l[2]), q(l[3]), q(l[4]), q(l[5]), q(l[6]) }
    end
    rec.lights = { amb = { q(lights.ambient[1]), q(lights.ambient[2]), q(lights.ambient[3]) }, inf = inf }
  end
  if info.joints > 0 then
    rec.skin = info.palette
    self.stats.skinnedModels = (self.stats.skinnedModels or 0) + 1
    if info.palette > (self.stats.maxPalette or 0) then self.stats.maxPalette = info.palette end
    local ta = os.clock()
    local clips = self:_anims(dat, res.skel, info.joints)
    if #clips > 0 then
      local Canm = require("src.colosseum.CanmFormat")
      local abytes = Canm.compress(Canm.build(clips, info.joints))
      rec.anim = Import.ANIM_DIR .. id .. ".canm"
      self:_write(rec.anim, abytes)
      rec.clips = {}
      for i, c in ipairs(clips) do rec.clips[i] = math.floor(c.frames + 0.5) end
      self.stats.animClips = (self.stats.animClips or 0) + #clips
      self.stats.animBytes = (self.stats.animBytes or 0) + #abytes
    end
    self.stats.animSeconds = (self.stats.animSeconds or 0) + (os.clock() - ta)
  end
  self.byDigest[ddig] = { file = file, verts = rec.verts, tris = rec.tris, mats = rec.mats, tex = rec.tex,
    bmin = rec.bmin, bmax = rec.bmax, cmin = cmn, cmax = cmx, bytes = rec.bytes, joints = rec.joints,
    skin = rec.skin, anim = rec.anim, clips = rec.clips, lights = rec.lights, props = rec.props }
  self.byDigest[ddig].mat, self.byDigest[ddig].eyes, self.byDigest[ddig].ambient, self.byDigest[ddig].env = rec.mat, rec.eyes, rec.ambient, rec.env -- models: MatAnimImport, BigSetImport
  self.byDigest[ddig].sets114 = rec.sets114 -- fixcore2 (models/SetHide114)
  self.byDigest[ddig].cam100 = rec.cam100 -- r100 (field/Cam99)
  return rec
end

-- ---- round 4: field data (room RELs + the character table) ---------------------
Import.REL_TYPE = 0x1C
local function q3(v) return math.floor(v * 1000 + 0.5) / 1000 end

-- a room archive's own REL (named like the archive) -> the field record
function Import:_roomRel(fs, e, archive)
  local data = fs:read(e)
  if not data then return end
  local ok, res = pcall(require("src.colosseum.RoomRel").decode, data)
  if not (ok and res) then
    self.stats.relErrors = (self.stats.relErrors or 0) + 1
    self.log[#self.log + 1] = archive .. ":" .. e.name .. " rel: " .. tostring(res)
    return
  end
  pcall(require("src.colosseum.RoomRel22").fill, data, res) -- round 22: entry points only the prolog stores
  local f = { entries = {}, npcs = {}, marks = {} }
  for _, en in ipairs(res.entries) do f.entries[#f.entries + 1] = { q3(en.x), q3(en.y), q3(en.z), f = en.facing } end
  for _, n in ipairs(res.npcs) do
    f.npcs[#f.npcs + 1] = { q3(n.x), q3(n.y), q3(n.z), f = n.facing, id = n.model, ch = n.char, fl = n.flags,
      s = n.script, b = (n.behav or 0) ~= 0 and n.behav or nil } -- b: round 11 (cacheVersion 10)
  end
  for _, b in ipairs(res.boxes) do f.marks[#f.marks + 1] = { q3(b[1]), q3(b[2]), q3(b[3]), q3(b[4]), q3(b[5]), q3(b[6]) } end
  self.roomRels[archive] = f
  self.stats.roomRels = (self.stats.roomRels or 0) + 1
  self.stats.fieldNpcs = (self.stats.fieldNpcs or 0) + #f.npcs
end

-- the character table: ids -> model name + clip slots (CharTable)
function Import:_characters()
  if not self.commonRel then return nil end
  local T = require("src.colosseum.CharTable")
  local ok, rows = pcall(T.decode, self.commonRel, self.charFiles)
  if not (ok and rows) then
    self.log[#self.log + 1] = "character table: " .. tostring(rows)
    return nil
  end
  local out = {}
  for id, r in pairs(rows) do
    local slots = {}
    for i = 1, T.SLOTS do slots[i] = r.slots[i] or -1 end
    out[id] = { name = self.charFiles[r.file] or false, file = r.file, slots = slots, fl = r.flags,
      radius = q3(r.radius), height = q3(r.height),
      stride = { q3(r.talk), q3(r.height) } } -- round 44: +0x10 / +0x14 = the walk / run clip's ground distance per cycle (start.dol 0x8018E5F8 / 0x8018E678)
  end
  self.stats.characters = 0
  for _ in pairs(out) do self.stats.characters = self.stats.characters + 1 end
  return out
end

-- A room's .ccd: checked with CcdCollision, stored as read (lz4).
function Import:_collision(fs, e, archive)
  local data = fs:read(e)
  if not data then return end
  local Ccd = require("src.colosseum.CcdCollision")
  local ok, res = pcall(Ccd.decode, data)
  if not (ok and res) then
    self.stats.collisionErrors = (self.stats.collisionErrors or 0) + 1
    self.log[#self.log + 1] = archive .. ":" .. e.name .. " collision: " .. tostring(res)
    return
  end
  local file = Import.COLL_DIR .. digest(data):sub(1, 20) .. ".ccd"
  self:_write(file, Cmdl.compress(data))
  local c = { file = file, tris = res.triangles }
  self.collisions[archive .. "/" .. e.name] = c
  self.collisions[archive] = self.collisions[archive] or c
  self.stats.collisions = (self.stats.collisions or 0) + 1
  self.stats.collisionTriangles = (self.stats.collisionTriangles or 0) + res.triangles
end

-- Every AnimJoint of every model set, joints renumbered to the .cmdl's
-- skeleton (HsdScene numbers all sets' joints in one sequence).
function Import:_anims(dat, skel, jointCount)
  local A = require("src.colosseum.HsdAnim")
  local clips = {}
  if not skel then return clips end
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd)
  for si = 0, 255 do
    local set = list and dat:ptr(list + si * 4)
    if not set then break end
    local jobj = dat:ptr(set)
    local base = jobj and skel.index[jobj] and (skel.index[jobj] - 1)
    local aj = dat:ptr(set + 4)
    local set15 = { root = jobj, anims = {} } -- xd39o15: this set's AnimJoints / clips by k (BranchVis32.charTracks15)
    local byK15 = {}
    for k = 0, 255 do
      local root = base and aj and dat:ptr(aj + k * 4)
      if not root then break end
      set15.anims[k + 1] = root
      local ok, c = pcall(A.rawAnimJoint, dat, root)
      byK15[k + 1] = ok and c or nil
      if ok then
        local kept = {}
        for _, t in ipairs(c.tracks) do
          t.joint = t.joint + base
          if t.joint <= jointCount then kept[#kept + 1] = t end
        end
        c.tracks, c.set = kept, si + 1
        clips[#clips + 1] = c
      else
        self.stats.animErrors = (self.stats.animErrors or 0) + 1
      end
    end
    if self.branchVis32 and Import.CHARVIS15 and base and #set15.anims > 0 then -- xd39o15: XD character models' BRANCH visibility
      local okV, nV = pcall(require("src.colosseum.models.BranchVis32").charTracks15, dat, set15, byK15, base, jointCount)
      if okV then self.stats.charVis15 = (self.stats.charVis15 or 0) + (nV or 0) else self.log[#self.log + 1] = "charVis15: " .. tostring(nV) end
    end
  end
  pcall(require("src.colosseum.models.Instance12").dupTracks, clips, skel) -- xd31c: the instance copies' joints follow their originals' tracks
  return clips
end

function Import:run()
  local GV = require("src.core.GameVersion")
  local info = GV.info(self.version) or {}
  local started = love and love.timer and love.timer.getTime() or os.clock()
  local clock = function() return love and love.timer and love.timer.getTime() or os.clock() end
  self:_progress(0, 1, "Opening disc")
  local img, err = Import.openDisc(self.discPath)
  if not img then error("could not open the disc: " .. tostring(err), 0) end
  local disc, derr = GcDisc.open(img)
  if not disc then img:close(); error("not a GameCube disc: " .. tostring(derr), 0) end
  self.disc = disc
  local ident = require("src.colosseum.DiscIdentity").quick(disc)
  if info.gameCode and ident.gameCode ~= info.gameCode then
    img:close()
    error(("this disc is %s, not %s (%s)"):format(tostring(ident.gameId), tostring(info.displayName), tostring(info.gameCode)), 0)
  end
  if info.fstSha1 and ident.fstSha1 ~= info.fstSha1 and not self.opts.anyDisc then
    img:close()
    error(("this %s disc's file table does not match the supported retail disc (FST SHA-1 %s); "
      .. "only the USA retail disc is supported"):format(tostring(info.displayName), ident.fstSha1), 0)
  end
  self.textures, self.byDigest, self.log, self.collisions = {}, {}, {}, {}
  self.roomRels, self.charFiles = {}, {}
  self.stats = { archives = 0, entries = 0, textures = 0, texFailures = 0, texBytesDxt = 0, texBytesRgba = 0,
    texBytesLo = 0, modelBytes = 0, modelRawBytes = 0, vertices = 0, triangles = 0, decodeErrors = 0,
    noScene = 0, emptyModels = 0, sharedModels = 0, decodeSeconds = 0, texSeconds = 0, packSeconds = 0,
    readSeconds = 0, storedBytes = 0 }
  local index = { rooms = {}, models = {}, pokemon = {}, trainers = {} }
  local archives = {}
  for _, f in ipairs(disc.files) do
    if f.path:lower():match("%.fsys$") then archives[#archives + 1] = f end
  end
  -- disc order: sequential reads (a CISO or a phone's flash both prefer it)
  local byOffset = {}
  for i, f in ipairs(archives) do byOffset[i] = f end
  table.sort(byOffset, function(a, b) return a.offset < b.offset end)
  local digests = {}
  local n = #byOffset
  local cap = self.opts.maxArchives or n
  require("src.colosseum.import.Speed").begin(self, byOffset) -- speed: write thread, per-archive read memo, weighted progress + ETA
  for i, f in ipairs(byOffset) do
    if i > cap then self.log[#self.log + 1] = ("stopped after %d archives (cap)"):format(cap); break end
    self:_progress(i - 1, n, "Converting models")
    if self.checkpoint and i % 50 == 1 then self.checkpoint(f.path) end
    local tr = clock()
    local raw, rerr = disc:readFile(f)
    if not raw then error("could not read " .. f.path .. ": " .. tostring(rerr), 0) end
    digests[f.index] = digest(raw)
    self.stats.readSeconds = self.stats.readSeconds + (clock() - tr)
    self.stats.storedBytes = self.stats.storedBytes + #raw
    local fs, ferr = Fsys.parse(raw, f.path)
    if not fs then error(f.path .. ": " .. tostring(ferr), 0) end
    require("src.colosseum.import.Speed").archive(self, fs) -- speed: each entry's LZSS decoded once per archive
    self.stats.archives = self.stats.archives + 1
    local archive = f.path:gsub("%.fsys$", "")
    for _, e in ipairs(fs.entries) do
      if e.fileType == Import.CCD_TYPE and not self.opts.only then self:_collision(fs, e, archive) end
      -- round 4: field data (file ids of character models, the character
      -- table in common_rel, each room's own REL)
      if e.fileType == 0x04 and e.id then self.charFiles[e.id] = self.charFiles[e.id] or e.name end
      if e.fileType == Import.REL_TYPE and not self.opts.only then
        if e.name == "common_rel" then self.commonRel = fs:read(e)
        elseif e.name == archive then self:_roomRel(fs, e, archive) end
      end
      local list = Import.MODEL_TYPES[e.fileType]
      if list and not (self.opts.only and self.opts.only ~= list) then
        self.stats.entries = self.stats.entries + 1
        local rec = self:_model(fs, e, archive)
        -- trainers' battle models are .pkx too: their own list (round 3)
        local into = (list == "pokemon" and Import.isTrainerPkx(e.name)) and "trainers" or list
        if rec then index[into][#index[into] + 1] = rec end
      end
    end
    -- round 5 (cacheVersion 4): room text, NPC talk, matching data (FieldImport)
    if not self.opts.only then require("src.colosseum.FieldImport").collect(self, fs, archive) end
    fs, raw = nil, nil
    if require("src.colosseum.import.Speed").fullCollect(self, i) then collectgarbage("collect") end -- speed: when the heap is big, not every 8 archives
  end
  -- the content digest: per-archive MD5s in FST order
  local parts = {}
  for _, f in ipairs(archives) do parts[#parts + 1] = digests[f.index] or "-" end
  local contentMd5 = digest(table.concat(parts, "\n"))
  local complete = #byOffset <= cap
  -- round 42: without love.data (plain-Lua harnesses) digest() is a SHA-1 prefix, not an MD5: compare with the
  -- same disc check made that way (both hash the disc's own archive bytes; was a false refusal of the retail disc)
  local wantMd5 = info.fsysMd5
  if wantMd5 and not (love and love.data and love.data.hash) then wantMd5 = Import.FSYS_SHA1_PREFIX[wantMd5] or wantMd5 end
  if complete and wantMd5 and contentMd5 ~= wantMd5 and not self.opts.anyDisc then
    img:close()
    error(("this %s disc's game files differ from the supported retail disc (content MD5 %s): "
      .. "a modified or damaged disc cannot be imported"):format(tostring(info.displayName), contentMd5), 0)
  end
  -- each room gets its archive's collision (same .fsys, same name first)
  for _, rec in ipairs(index.rooms) do
    local c = self.collisions[rec.archive .. "/" .. rec.name] or self.collisions[rec.archive]
    if c then rec.ccd, rec.ccdTris = c.file, c.tris end
    -- round 4: the room's placements (its archive's REL)
    rec.field = self.roomRels[rec.archive]
  end
  -- known type-4 ids for the table search: a set of the ids seen
  local known = {}
  for id in pairs(self.charFiles) do known[id] = true end
  local names = self.charFiles
  self.charFiles = known
  local characters = self:_characters()
  if characters then
    for _, ch in pairs(characters) do ch.name = names[ch.file] or false end
  end
  require("src.colosseum.import.Speed").finishing(self) -- speed: the finishing steps' progress (movies)
  -- round 5: where each room's triggers lead (common_rel's interaction table)
  if not self.opts.only then require("src.colosseum.FieldImport").finish(self, index.rooms) end
  pcall(function() local Story = require("src.save_convert.GcStory"); local d = Story.fromRel(self.commonRel, Story.ROW_SIZE.colo); if d then d.relOffset = nil; self:_write(Story.DOCS.colo, "return " .. Import.serialize(d) .. "\n") end end) -- gcsave3: V80 CANDIDATE (no cache bump): the flag table's rows (common_rel, 8 bytes) for GameCube save story conversion (GcStory, GcSaveUI)
  self.commonRel = nil
  self:_progress(n, n, "Writing index")
  for _, list in pairs(index) do
    table.sort(list, function(a, b) return (a.archive .. "/" .. a.name) < (b.archive .. "/" .. b.name) end)
  end
  self.stats.seconds = clock() - started
  self.stats.texBytes = self.stats.texBytesDxt + self.stats.texBytesRgba + self.stats.texBytesLo
  self.stats.totalBytes = self.stats.texBytes + self.stats.modelBytes
  local doc = {
    format = "colosseum-index",
    -- coordinator 2026-12-18: some Android builds/versions fail the "?/init.lua" require in the import
    -- worker thread ("module 'src.colosseum' not found" on Android 17); take the version from the manifest
    -- (ColosseumLauncher.manifest, main thread), else load the package's init file by its own name
    cacheVersion = (type(self.opts) == "table" and self.opts.cacheVersion) or (function()
      local ok, m = pcall(require, "src.colosseum")
      if ok and type(m) == "table" then return m.cacheVersion end
      return require("src.colosseum.init").cacheVersion
    end)(),
    identity = { gameId = ident.gameId, fstSha1 = ident.fstSha1, contentMd5 = contentMd5,
      discNumber = ident.discNumber, version = ident.version, complete = complete },
    rooms = index.rooms, models = index.models, pokemon = index.pokemon, trainers = index.trainers,
    characters = characters,
    textures = self.textures,
    stats = self.stats,
    log = self.log,
  }
  self.indexDoc = doc
  require("src.colosseum.import.Speed").drain(self) -- speed: every queued file written before the index + stamp
  self:_write(Import.INDEX, "return " .. Import.serialize(doc) .. "\n")
  -- the small stamp isReady reads (the index is ~1.5 MB of Lua)
  self:_write(Import.DONE, "return " .. Import.serialize({ cacheVersion = doc.cacheVersion,
    complete = complete, rooms = #index.rooms, models = #index.models, pokemon = #index.pokemon,
    trainers = #index.trainers,
    textures = self.stats.textures, contentMd5 = contentMd5, seconds = self.stats.seconds,
    bytes = self.stats.totalBytes }) .. "\n")
  img:close()
  self.disc = nil
end

function Import:close()
  pcall(function() require("src.colosseum.import.Speed").stop(self) end) -- speed: end the write thread
  if self.disc and self.disc.img then pcall(self.disc.img.close, self.disc.img) end
  self.disc = nil
end

return Import
