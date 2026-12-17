-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- KEY ITEMS BY THE SCRIPTS' NUMBERS (round 24).
-- The scripts name key items 500.. (natives 17 / 119 / 120 / 219: the
-- Pyrite police's cell key 500, the windmill's 532 ...); the item table
-- (ColosseumItems, start.dol) holds them as rows 350..: its key-item pocket
-- (5) is rows 350-396 and the largest key-item number any room script uses
-- is 546 = 396 + 150. The port looked the scripts' numbers up as rows and
-- found nothing (a key item given by a script showed as "ITEM 532", sat in
-- no bag pocket and could not be used). Here a key-item row r is also
-- reachable as r + 150.
-- RECONSTRUCTED: the offset (150) is read from the table's shape and the
-- scripts' numbers, not from the game's own lookup code (not found yet).

local M = {}
-- Round 25: the offset is 151 and the pocket starts at row 349 (round 24 read
-- 150 / 350): the Pyrite police's cell key 500 showed as the next row's key
-- and the e-file numbers 538..547 that 0x80116054 tests fell one row off the
-- e-file rows; with 151 the windmill's 532 is its machine part and 538..547
-- are the e-files (still RECONSTRUCTED: no lookup code).
M.OFFSET, M.FIRST_ROW, M.KEY_POCKET = 151, 349, 5
M.stats = { aliased = 0 }

function M.alias(data)
  if not (data and data.items) or data._items24 then return data end
  data._items24 = true
  local add = {}
  for r, it in pairs(data.items) do
    if type(r) == "number" and r >= M.FIRST_ROW and it.b == M.KEY_POCKET and data.items[r + M.OFFSET] == nil then add[r + M.OFFSET] = it end
  end
  for id, it in pairs(add) do data.items[id] = it; M.stats.aliased = M.stats.aliased + 1 end
  return data
end

function M.install()
  local S = require("src.colosseum.field.FieldShop")
  if S._items24 then return end
  S._items24 = true
  local oItems = S.items
  S.items = function(self)
    local d = oItems(self)
    if d then M.alias(d) end
    return d
  end
end

return M
