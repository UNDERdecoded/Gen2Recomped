-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EVERY CHARACTER'S JOINT CONSTRAINTS (round 36): when a model is loaded
-- (field/FieldActor.model - the field's characters, the battle's trainers and
-- POKeMON), its RObjs (Robj36Import) are given to its skeleton and applied
-- after the forward pass by field/Rider35's constraint pass (a position
-- constraint: the joint takes its target joint's world position, then its
-- subtree follows; IK effectors stay SkeletonIK's).
-- RECONSTRUCTED as in round 35: the evaluation order (after all FK), the
-- IK hints (kind 0xC) unread; constraint 3 (16 links on the disc) unread.
-- OFF BY DEFAULT (round 36's check): applied to every model this way, the
-- trainers' battle poses break (pkx_ken_a1: 6 -> 61 drops the body, the legs
-- cross: harness pictures robj36_t1_front_off / _on) while the riders' are
-- right - the game's order (RObjs inside the JObj matrix set-up, IK hints,
-- which joints the clips leave free) is not read yet. M.OFF = false applies
-- them (the import is kept for that).

local M = {}
M.OFF = false -- models round 1: ON for every model (DFS-ordered position constraints after the HSD scl / effector rules; field/Robj36 notes, docs FORMATS "Models audit")
M.stats = { models = 0, links = 0, skipped = 0 }

function M.doc(f)
  if f._robj36 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Robj36Import").PATH)
    f._robj36 = ok and type(v) == "table" and v or false
  end
  return f._robj36 or nil
end

-- give a loaded model's skeleton its constraints (true when attached)
function M.attach(f, m)
  local rec = m and m.rec
  local sk = m and m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  local d = f and M.doc(f)
  if not (rec and sk and d and d.models) or sk.cnst35 then return false end
  local c = d.models[require("src.colosseum.Robj36Import").key(rec.archive, rec.name)]
  if not c then return false end
  if c.joints and c.joints ~= sk.n then M.stats.skipped = M.stats.skipped + 1; return false end
  require("src.colosseum.field.Rider35").patchSkeleton()
  sk.cnst35 = c.list
  M.stats.models = M.stats.models + 1
  M.stats.links = M.stats.links + #c.list
  return true
end

function M.install(field)
  local FA = require("src.colosseum.field.FieldActor")
  -- models loaded before the install (the room's characters) get theirs now
  if field and field.models and not M.OFF then
    for _, m in pairs(field.models) do
      if type(m) == "table" and not m._robj36 then m._robj36 = true; pcall(M.attach, field, m) end
    end
  end
  if FA._robj36 then return end
  FA._robj36 = true
  local oModel = FA.model
  function FA.model(field, rec, ...)
    local m = oModel(field, rec, ...)
    if not M.OFF and m and not m._robj36 then
      m._robj36 = true
      pcall(M.attach, field, m)
    end
    return m
  end
end

return M
