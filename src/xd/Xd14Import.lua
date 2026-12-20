-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 14 IMPORT: the battle runner's floor and the battle fields' flag byte.
-- Everything is read from the user's disc at import time; no game data here.
--
--   * THE BATTLE RUNNER'S FLOOR: start.dol's battle runner (0x80064900, called by the front end's
--     battle flows) loads its floor with `li r3, <floor>` at 0x8006495C before 0x8010EEAC (the
--     floor load). The floor table (common_rel slot 0x804E8A34, 0x40-byte rows: +0x02 the floor id,
--     +0x2C the archive id) names its archive (GSfsys.toc). -> doc.battleFloor = { id, archive }.
--   * THE FIELD ROWS' FIRST BYTE (0 / 2 / 5 / 6 / 7 / 8 ...) -> doc.fieldFlags = { [field] = byte }, kept for
--     the next rounds (its meaning is not read: it is NOT a "sim" flag - most outdoor fields have 8).
-- How the floor is used: Xd14Battle (the sim battle kinds take the battle runner's floor's stage).

local X = {}
X.PATH = "data/generated/xd_r14.lua"
X.RUNNER_LI = 0x8006495C
X.SLOTS = { fields = 0x804E897C, floors = 0x804E8A34 }
X.ROWS = { fields = 0x18, floors = 0x40 }
X.FLOOR_ARCHIVE = 0x2C

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function slot(rel, at)
  local Rel = require("src.colosseum.RelModule")
  local m = type(rel) == "string" and Rel.parse(rel)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), at)
  if not off or not n or n <= 0 or n > 8192 then return nil end
  return off, n
end

-- (pure) the floor id the battle runner loads, from its `li r3, imm` word
function X.runnerFloor(dol)
  local I = require("src.xd.Xd13Import")
  local o = type(dol) == "string" and I.dolAt(dol, X.RUNNER_LI)
  local w = o and u32(dol, o)
  if not w then return nil end
  if math.floor(w / 0x4000000) ~= 14 or math.floor(w / 0x200000) % 32 ~= 3 then return nil end
  return I.li(w)
end

-- (pure) the archive id of floor `id` in the floor table at off (n rows)
function X.floorArchive(s, off, n, id)
  for k = 0, n - 1 do
    local o = off + k * X.ROWS.floors
    if o + X.ROWS.floors > #s then break end
    if u16(s, o + 2) == id then return u32(s, o + X.FLOOR_ARCHIVE) end
  end
  return nil
end

-- (pure) the field rows' first byte
function X.fieldFlags(s, off, n)
  local out = {}
  for k = 0, n - 1 do
    local o = off + k * X.ROWS.fields
    if o + X.ROWS.fields > #s then break end
    out[k] = byte(s, o + 1)
  end
  return out
end

function X.finish(imp, dol, commonRel)
  local doc = { fieldFlags = {} }
  local oF, nF = slot(commonRel, X.SLOTS.fields)
  if oF then doc.fieldFlags = X.fieldFlags(commonRel, oF, nF) end
  local floor = X.runnerFloor(dol)
  local oL, nL = slot(commonRel, X.SLOTS.floors)
  if floor and oL then
    local arch = X.floorArchive(commonRel, oL, nL, floor)
    local names = {}
    local disc = imp.disc
    local tf = disc and disc.find and disc:find("GSfsys.toc")
    if tf then names = require("src.xd.Xd8Import").tocNames(disc:readFile(tf)) end
    doc.battleFloor = { id = floor, archive = arch and names[arch] or nil }
  end
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
