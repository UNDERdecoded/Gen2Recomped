-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 32'S IMPORT PIECE (cacheVersion 31): .wzx sequences (WzxFormat).
-- Called from FieldImport.collect / finish. For the sequences the port plays
-- (the evolution scene's six and a few battle moves), each type-2 record's
-- scene DAT goes through the importer's own model path (skinned: its joints
-- and clips, like a character), and the sequence's records (id, key times,
-- attach) go to one small index file. All of it from the player's disc at
-- import time; nothing in the repo.

local M = {}

M.PATH = "data/generated/colosseum_wzx32.lua"
M.VERSION = 1
-- the archives (fsys names without .fsys) whose sequences are imported
M.WANT = {
  "^wzx_evolution_", "^wzx_psyche_", "^wzx_psycho_attack", "^wzx_psycho_damage", "^wzx_nenriki_",
  "^wzx_hinoko_", "^wzx_denkishock_attack", "^wzx_denkishock_damage", "^wzx_kamitsuku_", "^wzx_takeoff_",
}
M.SKIN_TYPE = 0x04 -- the importer's skinned model kind

function M.wanted(archive)
  for _, p in ipairs(M.WANT) do if archive:match(p) then return true end end
  return false
end

function M.collect(imp, fs, archive)
  if not M.wanted(archive) then return end
  local W = require("src.colosseum.WzxFormat")
  imp.wzx32 = imp.wzx32 or {}
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x20 then
      local ok, data = pcall(fs.read, fs, e)
      local doc = ok and data and W.parse(data)
      if doc then
        local seq = { name = e.name, archive = archive, archiveId = fs.archiveId, count = doc.count, records = {} }
        for k, h in ipairs(doc.models) do
          local dat = data:sub(h.dat.off + 1, h.dat.off + h.dat.size)
          local fake = { read = function() return dat end }
          local okm, rec = pcall(imp._model, imp, fake, { name = e.name .. "#" .. h.id, fileType = M.SKIN_TYPE }, archive)
          local t0, t1 = W.window(h)
          local r = { id = h.id, keys = h.keys, times = {}, t0 = t0, t1 = t1, attach = h.attach, aC = h.aC,
            w10 = h.w10, w14 = h.w14, w18 = h.w18 }
          for i = 1, math.max(1, math.min(16, h.keys or 1)) do r.times[i] = h.times[i] end
          if okm and rec then
            r.model = { file = rec.file, anim = rec.anim, clips = rec.clips, bmin = rec.bmin, bmax = rec.bmax,
              skin = rec.skin, joints = rec.joints, lights = rec.lights, name = rec.name, archive = archive }
            imp.stats.wzxModels32 = (imp.stats.wzxModels32 or 0) + 1
          else
            imp.stats.wzxEmpty32 = (imp.stats.wzxEmpty32 or 0) + 1
          end
          seq.records[#seq.records + 1] = r
        end
        imp.wzx32[archive] = seq
        imp.stats.wzxSeqs32 = (imp.stats.wzxSeqs32 or 0) + 1
      end
    end
  end
end

function M.write(imp)
  local doc = { version = M.VERSION, seqs = imp.wzx32 or {} }
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.wzx32 = nil
end

return M
