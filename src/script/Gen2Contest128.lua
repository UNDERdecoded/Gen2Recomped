-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 128: THE CONTEST PLACINGS' TRAINER NAMES.
--
-- Gen2NumFill127.placeLines names an AI contestant by its trainer class:
-- the first data.trainers row with that class index.  Gold and Crystal's
-- trainer table also carries the extractor's scaffold rows for every class
-- index ("TRAINER_036", no party names), and pairs() picked one of those as
-- often as the real BUG CATCHER -- "Placing second was TRAINER_036".  Now
-- that the first-place line reaches its name slot on those cartridges, the
-- placings run through here: the same lines, with the scaffold rows left out
-- of the lookup.  Nothing here holds cartridge data.
local M = {}

local cache = setmetatable({}, { __mode = "k" })

local function realTrainers(data)
  local t = cache[data]
  if t then return t end
  t = {}
  for k, v in pairs(data.trainers or {}) do
    if not (type(v) == "table" and type(v.name) == "string" and v.name:match("^TRAINER_%d+$")) then t[k] = v end
  end
  cache[data] = t
  return t
end

function M.install()
  local F = require("src.script.Gen2NumFill127")
  if F._place128 or type(F.placeLines) ~= "function" then return end
  local orig = F.placeLines
  F._place128 = orig
  F.placeLines = function(game, row, place)
    local data = game and game.data
    if type(data) ~= "table" then return orig(game, row, place) end
    local view = setmetatable({ trainers = realTrainers(data) }, { __index = data })
    return orig(setmetatable({ data = view }, { __index = game }), row, place)
  end
end

M._realTrainers = realTrainers
return M
