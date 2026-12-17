-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE COLOSSEUM CACHE, as one object (the ZeldaCache pattern).
--
-- Every read pins CacheFs.prefix to the game's own subtree ("colosseum/")
-- for the duration of the call, so it works wherever CacheFs works: the
-- save directory, a portable folder, a custom data folder, and the packed
-- cache (rom-cache.zip under the prefix, the PS5) -- CacheFs.read falls back
-- to the pack itself. A Colosseum boot never mounts a Pokemon overlay.
--
-- open(version) for the launcher's cache; openAt(root) for tools/tests
-- (a plain folder read with io.*).

local Cache = {}
Cache.__index = Cache

local function CacheFs() return require("src.import.CacheFs") end

function Cache.open(version)
  local GV = require("src.core.GameVersion")
  local info = GV.info(version or "colosseum")
  assert(info, "unknown version " .. tostring(version))
  return setmetatable({ version = info.id, prefix = info.cachePrefix or "colosseum/" }, Cache)
end

-- A cache folder read directly (harnesses: <root>/<prefix>...).
function Cache.openAt(root, prefix)
  return setmetatable({ root = root, prefix = prefix or "colosseum/" }, Cache)
end

Cache.__tostring = function(self) return self.prefix end

function Cache:with(fn, ...)
  local C = CacheFs()
  local saved = C.prefix
  C.prefix = self.prefix
  local ok, a, b = pcall(fn, C, ...)
  C.prefix = saved
  if not ok then error(a, 0) end
  return a, b
end

function Cache:read(rel)
  if self.root then
    local f = io.open(self.root .. "/" .. self.prefix .. rel, "rb")
    if not f then return nil end
    local d = f:read("*a"); f:close()
    return d
  end
  return self:with(function(C) return C.read(rel) end)
end

function Cache:exists(rel)
  if self.root then
    local f = io.open(self.root .. "/" .. self.prefix .. rel, "rb")
    if f then f:close() return true end
    return false
  end
  return self:with(function(C) return C.exists(rel) end) and true or false
end

function Cache:write(rel, data)
  if self.root then
    local path = self.root .. "/" .. self.prefix .. rel
    local f, err = io.open(path, "wb")
    if not f then return false, err end
    f:write(data); f:close()
    return true
  end
  return self:with(function(C) return C.write(rel, data) end)
end

-- A Lua table file in an empty environment (cache files never reach globals).
function Cache:loadLua(rel)
  local src = self:read(rel)
  if type(src) ~= "string" then return nil, "missing " .. tostring(rel) end
  local chunk, err = loadstring(src, "=" .. self.prefix .. rel)
  if not chunk then return nil, err end
  setfenv(chunk, {})
  local ok, value = pcall(chunk)
  if not ok then return nil, value end
  return value
end

return Cache
