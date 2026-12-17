-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 35'S IMPORT PIECE (cacheVersion 35): the joints' REFERENCE OBJECTS
-- (HSD RObjs: JObjDesc +0x3C, a chain of { +0x00 next, +0x04 flags, +0x08
-- the referenced JObjDesc }) of the world map journey's riders
-- (world_map's bike_hizuki / bike_pokemon). Flags: top nibble the kind
-- (0x9 = an active JObj reference, 0xC = an IK hint), low bits the
-- constraint (1 = position). On the riders: Wes's root bone follows a
-- joint of the bike's seat (bike_pokemon: joint 119 -> 168), the legs'
-- IK effectors their foot targets; the clips key the bone's own
-- translation to 0, so without the constraint Wes sits four units off the
-- seat (round 34's journey).
-- Joints are numbered as the model import numbers them (HsdScene: every
-- model set, depth-first, child before next).

local M = {}
M.PATH = "data/generated/colosseum_robj35.lua"
M.VERSION = 1
M.MODELS = { bike_hizuki = true, bike_pokemon = true }
M.ARCHIVE, M.TYPE = "world_map", 0x04
M.KIND_JOBJ, M.CNST_POS = 0x9, 1

-- { { joint, target, flags } } of a scene_data DAT (pure on a HalDat)
function M.constraints(dat)
  local Scene = require("src.colosseum.HsdScene")
  local roots = Scene.modelRoots(dat)
  local ix, index, list = 0, {}, {}
  local function walk(j, depth)
    local g = 0
    while j and g < 4096 and depth < 200 do
      g = g + 1
      if index[j] then return end
      ix = ix + 1; index[j] = ix; list[ix] = j
      local flags = dat:u32(j + 4)
      local c = dat:ptr(j + 8)
      if c and math.floor(flags / 0x1000) % 2 == 0 then walk(c, depth + 1) end
      j = dat:ptr(j + 0x0C)
    end
  end
  for _, r in ipairs(roots) do walk(r, 0) end
  local out = {}
  for i, j in ipairs(list) do
    local ro, g = dat:ptr(j + 0x3C), 0
    while ro and g < 16 do
      g = g + 1
      local fl = dat:u32(ro + 4)
      local kind = math.floor(fl / 0x10000000)
      local u = dat:ptr(ro + 8)
      if kind == M.KIND_JOBJ and u and index[u] then out[#out + 1] = { joint = i, target = index[u], flags = fl } end
      ro = dat:ptr(ro)
    end
  end
  return out, ix
end

function M.collect(imp, fs, archive)
  if archive ~= M.ARCHIVE then return end
  local HalDat = require("src.colosseum.HalDat")
  imp.robj35 = imp.robj35 or {}
  for name in pairs(M.MODELS) do
    local e = fs:find(name, M.TYPE)
    local ok, data = false, nil
    if e then ok, data = pcall(fs.read, fs, e) end
    if ok and type(data) == "string" then
      local dat = HalDat.parse(data)
      if not (dat and dat:root("scene_data")) and #data > 0x40 then dat = HalDat.parse(data:sub(0x41)) end
      if dat and dat:root("scene_data") then
        local okC, list, n = pcall(M.constraints, dat)
        if okC then imp.robj35[name] = { joints = n, list = list } end
      end
    end
  end
end

function M.write(imp)
  local doc = { version = M.VERSION, models = imp.robj35 or {} }
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.robj35 = nil
end

return M
