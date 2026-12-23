-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH A (2026-12-21; user: "make sure ... all water placed is animated"): a library piece CUT from a disc
-- room (assets/Pieces.cutModel - Phenac's fountain, the house with the roof cascade, Agate's stream pieces ...) keeps the
-- MATERIAL ANIMATION its source materials play in their home room.
--
-- The disc animates its water (and its other scrolling / swapping surfaces) through the room's .cman (MatAnimJoint of the
-- room's model set; models/MatAnim plays it, plus/water/DiscWater explains Phenac's / Agate's water). A cut piece is a new
-- mesh with its own material numbering (Pieces.cut's matMap: new 1-based -> source 1-based), so before this module the
-- room's tracks never reached it: the fountain's pool and the cascade stood still wherever a + room placed them.
-- attach() reads the source room's .cman (BY REFERENCE, the player's cache), keeps every target of the clip the room
-- plays ambiently (clip 1 of each set) whose materials the cut kept, renumbers them to the cut's materials, and attaches
-- that mini document to the mesh (MatAnim.attachDoc, as DiscWater.animate does); the clock is the source floor's rate
-- (models/RoomAnim). CmdlMesh.draw then plays it (MatAnim.ambient). No cache / no .cman / no kept target -> nothing.

local M = {}
M.OFF = false
M.stats = { tried = 0, animated = 0, targets = 0, none = 0, errors = 0 }
M._docs = {} -- [cache][file] = parsed doc | false

local function docFor(cache, file)
  local per = M._docs[cache]
  if not per then per = {}; M._docs[cache] = per end
  local d = per[file]
  if d ~= nil then return d or nil end
  local MA = require("src.colosseum.models.MatAnim")
  local Fmt = require("src.colosseum.models.MatAnimFormat")
  local path = MA.pathFor(file)
  local cs = path and cache:read(path)
  d = (type(cs) == "string") and Fmt.parse(Fmt.decompress(cs)) or false
  per[file] = d
  return d or nil
end

-- pure: the targets of a doc's ambient clips (clip 1 of each set) renumbered through inv (source mat -> new mat);
-- -> list, frames
function M.remap(doc, inv)
  local out, frames = {}, 0
  if not (doc and doc.clips) then return out, frames end
  local clipIx = {}
  for _, ks in pairs(doc.bySet or {}) do if ks[1] then clipIx[#clipIx + 1] = ks[1] end end
  table.sort(clipIx)
  local seen = {}
  for _, ci in ipairs(clipIx) do
    local cl = doc.clips[ci]
    for _, t in ipairs(cl and cl.targets or {}) do
      local mats = {}
      for _, mm in ipairs(t.mats or {}) do local n = inv[mm]; if n then mats[#mats + 1] = n end end
      local key = tostring(t.kind) .. ":" .. tostring(t.layer or 0) .. ":" .. table.concat(mats, ",")
      if #mats > 0 and not seen[key] then
        seen[key] = true
        out[#out + 1] = { kind = t.kind, layer = t.layer, ending = t.ending, flags = t.flags, mats = mats, rest = t.rest, images = t.images, tracks = t.tracks }
        frames = math.max(frames, cl.frames or 0)
      end
    end
  end
  return out, frames
end

-- field: the running field; rec: the source room's record (Pieces.roomGeo's g.rec); mesh: the cut's CmdlMesh;
-- matMap: { [new] = source } -> true when tracks were attached
function M.attach(field, rec, mesh, matMap)
  if M.OFF or not (field and field.cache and rec and rec.file and mesh and matMap) or mesh.matAnim then return false end
  M.stats.tried = M.stats.tried + 1
  local ok, res = pcall(function()
    local doc = docFor(field.cache, rec.file)
    if not doc then return false end
    local inv = {}
    for newIx, src in pairs(matMap) do inv[src] = newIx end
    local targets, frames = M.remap(doc, inv)
    if #targets == 0 or frames <= 0 then return false end
    local MA = require("src.colosseum.models.MatAnim")
    local mini = { images = doc.images, bytes = doc.bytes, bySet = { [1] = { [1] = 1 } }, clips = { { set = 1, k = 1, frames = frames, targets = targets } } }
    if not MA.attachDoc(mesh, mini, field.texCache) then return false end
    local RA = require("src.colosseum.models.RoomAnim")
    local okR, slow = pcall(RA.slowMat, RA.doc(field), rec.archive, rec.field and rec.field.rid)
    mesh._maRate = RA.matRate(okR and slow or false)
    M.stats.targets = M.stats.targets + #targets
    return true
  end)
  if not ok then M.stats.errors = M.stats.errors + 1; M.stats.lastError = tostring(res); return false end
  if res then M.stats.animated = M.stats.animated + 1 else M.stats.none = M.stats.none + 1 end
  return res
end

return M
