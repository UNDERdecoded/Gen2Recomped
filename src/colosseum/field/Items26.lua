-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ITEM NUMBERS THROUGH THE GAME'S OWN LOOKUP (round 26). Items24 (rounds 24 /
-- 25) RECONSTRUCTED the scripts' key-item numbers as row + 151; the import now
-- reads start.dol's number -> row array (Items26Import), so every number the
-- array sends to another row is looked up there: 500..547 -> rows 349..396 FROM
-- CODE. Items24's alias stays as the fallback for a cache without the array
-- (an older cacheVersion). Each row also carries its hold effect (h).

local M = {}
M.stats = { mapped = 0, unused = 0, hold = 0, loaded = false }

function M.load(cache)
  if M.doc ~= nil then return M.doc or nil end
  local ok, d = pcall(cache.loadLua, cache, require("src.colosseum.Items26Import").PATH)
  M.doc = ok and type(d) == "table" and d.map and d or false
  M.stats.loaded = M.doc and true or false
  return M.doc or nil
end

-- the row the game reads for an item number (nil when the array is missing)
function M.row(cache, id)
  local d = M.load(cache)
  if not d or type(id) ~= "number" then return nil end
  if d.ids and id >= d.ids then return 0 end
  local r = d.map[id]
  if r == nil then return id end
  return r
end

function M.apply(data, doc)
  if not (data and data.items and doc) or data._items26 then return data end
  data._items26 = true
  for id, r in pairs(doc.map) do
    if r > 0 and data.items[r] then data.items[id] = data.items[r]; M.stats.mapped = M.stats.mapped + 1
    elseif r == 0 then M.stats.unused = M.stats.unused + 1 end
  end
  for r, h in pairs(doc.hold or {}) do
    local it = data.items[r]
    if it and it.h == nil then it.h = h; M.stats.hold = M.stats.hold + 1 end
  end
  return data
end

-- the hold effect of an item number (0 = none)
function M.holdEffect(cache, id)
  local d = M.load(cache)
  local r = d and M.row(cache, id)
  return r and d.hold and d.hold[r] or 0
end

function M.install(cache)
  local S = require("src.colosseum.field.FieldShop")
  M.cache = cache or M.cache
  if S._items26 then return end
  S._items26 = true
  local oItems = S.items
  S.items = function(self)
    local d = oItems(self)
    local doc = M.load(self.f and self.f.cache or M.cache)
    if d and doc then M.apply(d, doc) end
    return d
  end
end

return M
