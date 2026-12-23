-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHERE ENHANCED TEXTURES LIVE (texture round 1). Nothing generated here is
-- ever written into the repo or a package: only into the player's own cache
-- or a folder the player picks.
--
-- Settings: `colosseum_tex.lua` in the save folder (plain data, read back in
-- an empty environment), like GfxSettings' colosseum_gfx.lua.
--
-- Two backends, one layout (<root> = the cache's colosseum/ prefix, or the
-- chosen folder):
--   enhanced/index.lua                 { version, scale, method, entries = { [hash] = {...} } }
--   enhanced/t/<hash>.a.png            albedo, RGBA8 PNG (sRGB)
--   enhanced/t/<hash>.n.png            normal (RGB) + height (A), linear
--   enhanced/t/<hash>.m.png            AO (R), roughness (G), metal (B), linear
--   enhanced/t/<hash>.k.png            texture round 3: material id (R), confidence (G), texture class (B) - TexMatId
--   enhanced/detail.png                the procedural tileable detail normal
-- * "cache": through the game's own ColosseumCache (CacheFs: the save folder,
--   a portable folder or the launcher's custom data folder - whatever the
--   cache already uses). love.filesystem can only write inside the save folder;
--   CacheFs' custom root is reached with io.* the same way.
-- * "folder": an absolute folder the player types (desktop: io.* + CacheFs'
--   windowless mkdir; Android: only folders the app may write; iOS: not
--   offered). Reads go through io.* too, so LOVE's sandbox does not matter.

local Store = {}

Store.VERSION = 3 -- texture round 3: material-id maps (.k.png) + short mortar kept; older stores are rebuilt (REMOVE still frees them)
Store.FILE = "colosseum_tex.lua"
Store.DIR = "enhanced/"

Store.DEFAULTS = {
  enabled = true,       -- ENHANCED TEXTURES (graphics switch; every preset since texture round 7)
  scale = 2,            -- 2 / 4
  quality = "builtin",  -- builtin / external / auto (texture round 3: the tool for stone / brick, the network elsewhere)
  model = "realesr-animevideov3", -- external model
  delight = true,
  pbr = true,
  budget = "auto",      -- texture round 2: auto (phones = light) / full / light (96 px tiles, 2x only, short steps)
  detail = true,
  edge = true,          -- texture round 4: texture-type-aware upscale (TexEdge: edge scaler per region + safety check)
  crisp = true,         -- texture round 5: crisp edges + source-limited sharpen (TexEdge5; with edge on)
  grain = true,         -- texture round 5: organic textures - denoise before the network, the source's grain back after
  toolPath = "",
  location = "cache",   -- cache / folder
  folder = "",
}

Store.MODELS = { "realesr-animevideov3", "realesrgan-x4plus", "realesrgan-x4plus-anime" }
-- texture round 4: a model that invents strokes on the game's crisp mechanical / UI textures
-- (panels, signs, small text) stays selectable, but the screen warns and AUTO never uses it
Store.MODEL_WARN = { ["realesrgan-x4plus-anime"] = "INVENTS STROKES ON PANELS, SIGNS AND SMALL TEXT (ROUND-4 CHECK). NOT RECOMMENDED." }

-- ---- serialisation (pure) ------------------------------------------------------------------
local function ser(v, ind)
  ind = ind or ""
  local t = type(v)
  if t == "string" then return ("%q"):format(v) end
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    return (math.floor(v) == v and math.abs(v) < 2 ^ 53) and ("%d"):format(v) or ("%.6g"):format(v)
  end
  if t == "boolean" then return tostring(v) end
  if t ~= "table" then return "nil" end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local parts = {}
  local inner = ind .. " "
  for _, k in ipairs(keys) do
    local ks = type(k) == "string" and k:match("^[%a_][%w_]*$") and k or ("[" .. ser(k) .. "]")
    parts[#parts + 1] = inner .. ks .. "=" .. ser(v[k], inner) .. ","
  end
  return "{\n" .. table.concat(parts, "\n") .. "\n" .. ind .. "}"
end
Store.serialize = function(v) return "return " .. ser(v) .. "\n" end

function Store.deserialize(src)
  if type(src) ~= "string" then return nil, "no data" end
  local chunk, err = loadstring(src, "=tex")
  if not chunk and tostring(err):find("constants", 1, true) then return require("src.colosseum.tex.TexIndexIo").parse(src) end -- texwhole1: an index past LuaJIT's 65536-constant limit (XD's whole store)
  if not chunk then return nil, err end
  setfenv(chunk, {})
  local ok, v = pcall(chunk)
  if not ok or type(v) ~= "table" then return nil, ok and "not a table" or v end
  return v
end

-- ---- settings ----------------------------------------------------------------------------------
local doc = nil

function Store.sanitize(t)
  local d = {}
  for k, v in pairs(Store.DEFAULTS) do d[k] = v end
  if type(t) ~= "table" then return d end
  if type(t.enabled) == "boolean" then d.enabled = t.enabled end
  if t.scale == 2 or t.scale == 4 then d.scale = t.scale end
  if t.quality == "builtin" or t.quality == "external" or t.quality == "auto" then d.quality = t.quality end
  for _, m in ipairs(Store.MODELS) do if t.model == m then d.model = m end end
  for _, k in ipairs({ "delight", "pbr", "detail", "edge", "crisp", "grain" }) do if type(t[k]) == "boolean" then d[k] = t[k] end end
  if t.budget == "auto" or t.budget == "full" or t.budget == "light" then d.budget = t.budget end
  if type(t.toolPath) == "string" and #t.toolPath < 1024 then d.toolPath = t.toolPath end
  if t.location == "cache" or t.location == "folder" then d.location = t.location end
  if type(t.folder) == "string" and #t.folder < 1024 then d.folder = t.folder end
  -- texture round 6: "<TexCaps.VERSION>|why" when this device failed the enhancer's self-test
  if type(t.unsupported) == "string" and #t.unsupported < 200 then d.unsupported = t.unsupported end
  return d
end

function Store.settings()
  if doc then return doc end
  local src = love and love.filesystem and love.filesystem.read(Store.FILE)
  doc = Store.sanitize(src and Store.deserialize(src) or nil)
  return doc
end

function Store.setSettings(t) doc = Store.sanitize(t) end

function Store.save()
  local d = Store.settings()
  if love and love.filesystem then pcall(love.filesystem.write, Store.FILE, Store.serialize(d)) end
end

function Store.set(key, value)
  local d = Store.settings()
  d[key] = value
  doc = Store.sanitize(d)
  Store.save()
  return doc[key]
end

-- ---- backends ----------------------------------------------------------------------------------
local B = {}
B.__index = B

local function sep() return package.config:sub(1, 1) end

-- cache: a ColosseumCache (or anything with read / write / with)
function Store.cacheBackend(cache)
  return setmetatable({ kind = "cache", cache = cache, key = "cache:" .. tostring(cache and (cache.root or "") .. (cache.prefix or "")) }, B)
end

function Store.folderBackend(root)
  root = tostring(root or ""):gsub("[/\\]+$", "")
  return setmetatable({ kind = "folder", root = root, key = "folder:" .. root }, B)
end

-- the backend the settings point at (cache = the game's cache object)
function Store.backend(cache, settings)
  settings = settings or Store.settings()
  if settings.location == "folder" and settings.folder ~= "" then return Store.folderBackend(settings.folder) end
  return Store.cacheBackend(cache)
end

function B:path(rel)
  if self.kind == "folder" then return self.root .. "/" .. rel end
  if self.cache and self.cache.root then return self.cache.root .. "/" .. (self.cache.prefix or "") .. rel end
  return nil
end

-- the real folder on disk (for display / the external tool's scratch), or nil
function B:realDir(rel)
  local p = self:path(rel or "")
  if p then return p end
  local ok, CacheFs = pcall(require, "src.import.CacheFs")
  local root = ok and CacheFs.root and CacheFs.root()
  local prefix = self.cache and self.cache.prefix or "colosseum/"
  if root then return root .. "/" .. prefix .. (rel or "") end
  if love and love.filesystem then return love.filesystem.getSaveDirectory() .. "/" .. prefix .. (rel or "") end
  return nil
end

local function mkdirs(path)
  local ok, CacheFs = pcall(require, "src.import.CacheFs")
  if not ok then return end
  local acc = ""
  if path:sub(1, 1) == "/" then
    for part in path:gmatch("[^/]+") do acc = acc .. "/" .. part; pcall(CacheFs.mkdirReal, acc) end
    return
  end
  if not path:match("^%a:") then return end -- only absolute paths
  for part in path:gmatch("[^/\\]+") do
    acc = acc == "" and part or (acc .. "/" .. part)
    if acc:match("^%a:$") == nil then pcall(CacheFs.mkdirReal, (acc:gsub("/", sep()))) end
  end
end
Store.mkdirs = mkdirs

function B:read(rel)
  if self.kind == "folder" then
    local f = io.open(self:path(rel), "rb")
    if not f then return nil end
    local d = f:read("*a"); f:close()
    return d
  end
  return self.cache:read(rel)
end

function B:write(rel, data)
  if self.kind == "folder" or (self.cache and self.cache.root) then
    local p = self:path(rel)
    local f = io.open(p, "wb")
    if not f then
      mkdirs(p:match("^(.*)[/\\][^/\\]+$") or p)
      f = io.open(p, "wb")
    end
    if not f then return false, "cannot write " .. p end
    f:write(data); f:close()
    return true
  end
  return self.cache:write(rel, data)
end

function B:remove(rel)
  if self.kind == "folder" or (self.cache and self.cache.root) then
    os.remove(self:path(rel))
    return
  end
  pcall(function() self.cache:with(function(C) C.remove(rel) end) end)
end

-- ---- the index ---------------------------------------------------------------------------------
local indexes = {}

function Store.emptyIndex(scale, method)
  return { version = Store.VERSION, scale = scale or 2, method = method or "builtin", entries = {}, bytes = 0, count = 0 }
end

function B:index()
  local hit = indexes[self.key]
  if hit then return hit end
  local idx = Store.deserialize(self:read(Store.DIR .. "index.lua") or "")
  if type(idx) ~= "table" or idx.version ~= Store.VERSION or type(idx.entries) ~= "table" then idx = nil end
  indexes[self.key] = idx or false
  return idx or false
end

function B:saveIndex(idx)
  local n, bytes = 0, 0
  for _, e in pairs(idx.entries) do n = n + 1; bytes = bytes + (e.bytes or 0) end
  idx.count, idx.bytes = n, bytes
  indexes[self.key] = idx
  return self:write(Store.DIR .. "index.lua", require("src.colosseum.tex.TexIndexIo").serialize(idx)) -- texwhole1: entries in small closures (the same data; XD's 8,000 entries passed the one-function constant limit)
end

function Store.forget() indexes = {} end

function Store.files(hash)
  return { a = Store.DIR .. "t/" .. hash .. ".a.png", n = Store.DIR .. "t/" .. hash .. ".n.png", m = Store.DIR .. "t/" .. hash .. ".m.png",
    k = Store.DIR .. "t/" .. hash .. ".k.png" }
end

-- the index as written, whatever its version (REMOVE must free old stores too)
function B:rawIndex()
  local idx = Store.deserialize(self:read(Store.DIR .. "index.lua") or "")
  if type(idx) ~= "table" or type(idx.entries) ~= "table" then return nil end
  return idx
end

-- remove every enhanced file: the ones any version of the index lists, then
-- (texture round 2) whatever else is in enhanced/t/ and the external tool's
-- scratch folders (files a crash or a cancelled run left out of the index),
-- then the folders themselves. Returns the number of textures, files removed.
function B:removeAll()
  local idx = self:rawIndex()
  local n, files = 0, 0
  if idx then
    for hash in pairs(idx.entries) do
      for _, rel in pairs(Store.files(hash)) do self:remove(rel); files = files + 1 end
      n = n + 1
    end
  end
  self:remove(Store.DIR .. "detail.png")
  self:remove(Store.DIR .. "index.lua")
  -- texture round 3: the external runner works in per-size subfolders (ext_tmp/in/<w>x<h>)
  for _, sub in ipairs({ "ext_tmp/in", "ext_tmp/out" }) do
    local okD, Disk = pcall(require, "src.colosseum.tex.TexEnhanceDisk")
    local real = self:realDir(Store.DIR .. sub)
    for _, e in ipairs(okD and real and Disk.list(real) or {}) do
      if e.dir and e.name:match("^%d+x%d+$") then
        files = files + self:sweep(Store.DIR .. sub .. "/" .. e.name)
        self:rmdir(Store.DIR .. sub .. "/" .. e.name)
      end
    end
  end
  for _, sub in ipairs({ "t", "ext_tmp/in", "ext_tmp/out", "ext_tmp" }) do files = files + self:sweep(Store.DIR .. sub) end
  for _, sub in ipairs({ "t", "ext_tmp/in", "ext_tmp/out", "ext_tmp", "" }) do self:rmdir(Store.DIR .. sub) end
  indexes[self.key] = false
  return n, files
end

-- delete the files in one folder of the store (not recursive); returns the count
function B:sweep(rel)
  local real = self:realDir(rel)
  local names
  local okD, Disk = pcall(require, "src.colosseum.tex.TexEnhanceDisk")
  if okD and real then names = Disk.list(real) end
  if not names and self.kind == "cache" and love and love.filesystem then
    -- the cache in LOVE's save folder: love.filesystem can list it
    local prefix = self.cache and self.cache.prefix or "colosseum/"
    local ok, items = pcall(love.filesystem.getDirectoryItems, prefix .. rel)
    if ok and items then
      names = {}
      for _, it in ipairs(items) do
        local info = love.filesystem.getInfo(prefix .. rel .. "/" .. it)
        names[#names + 1] = { name = it, dir = info and info.type == "directory" }
      end
    end
  end
  local n = 0
  for _, e in ipairs(names or {}) do
    if not e.dir and (e.name:match("%.png$") or e.name:match("%.tmp$") or e.name:match("%.lua$")) then
      self:remove(rel .. "/" .. e.name)
      n = n + 1
    end
  end
  return n
end

function B:rmdir(rel)
  local real = self:realDir(rel)
  local ok, CacheFs = pcall(require, "src.import.CacheFs")
  if ok and real and CacheFs.rmdirReal and (self.kind == "folder" or (self.cache and self.cache.root) or CacheFs.root()) then
    pcall(CacheFs.rmdirReal, (real:gsub("/+$", "")))
  elseif love and love.filesystem and self.kind == "cache" then
    pcall(love.filesystem.remove, (self.cache and self.cache.prefix or "colosseum/") .. rel)
  end
end

-- ---- sizes (pure) --------------------------------------------------------------------------------
function Store.mb(bytes) return ("%.1f MB"):format((bytes or 0) / 1048576) end

return Store
