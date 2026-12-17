-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 36'S IMPORT PIECE (cacheVersion 36): the joint REFERENCE OBJECTS
-- (RObjs, Robj35Import's reader) of EVERY character model - the rooms'
-- characters (type 0x04), the .pkx models (0x1E: trainers and POKeMON) and
-- the scene DATs (0x02) - not only the world map's riders. On the USA disc
-- 909 of 1,805 model DATs carry JObj references: 2,191 with constraint 1
-- (position) and 16 with constraint 3 (on a few POKeMON: **not read**).
-- Kept per model as archive/name -> { joints, list } (field/Robj36 applies
-- them through field/Rider35's constraint pass). No love.* here.

local M = {}
M.PATH = "data/generated/colosseum_robj36.lua"
M.VERSION = 1
M.TYPES = { [0x02] = true, [0x04] = true, [0x1E] = true }

function M.key(archive, name) return tostring(archive) .. "/" .. tostring(name) end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or archive:match("^wzx_") then return end
  local HalDat = require("src.colosseum.HalDat")
  local R = require("src.colosseum.Robj35Import")
  for _, e in ipairs(fs.entries) do
    if M.TYPES[e.fileType] then
      local ok, data = pcall(fs.read, fs, e)
      if ok and type(data) == "string" then
        local dat = HalDat.parse(data)
        if not (dat and dat:root("scene_data")) and #data > 0x40 then dat = HalDat.parse(data:sub(0x41)) end
        if dat and dat:root("scene_data") then
          local okC, list, n = pcall(R.constraints, dat)
          if okC and list and #list > 0 then
            imp.robj36 = imp.robj36 or { models = {}, count = 0, links = 0 }
            imp.robj36.models[M.key(archive, e.name)] = { joints = n, list = list }
            imp.robj36.count = imp.robj36.count + 1
            imp.robj36.links = imp.robj36.links + #list
          end
        end
      end
    end
  end
end

function M.write(imp)
  local d = imp.robj36 or { models = {}, count = 0, links = 0 }
  local doc = { version = M.VERSION, models = d.models, count = d.count, links = d.links }
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.robj36Models, imp.stats.robj36Links = d.count, d.links
  imp.robj36 = nil
end

return M
