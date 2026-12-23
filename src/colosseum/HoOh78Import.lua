-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY ROUND 78'S IMPORT PIECE: THE HO-OH GIFT SCENE'S CAMERA.
--
-- From start.dol: the gift scene 0x80265F94 calls 0x801DDD28(model, sda2 -0x4FA8 = 161, kind 4). Kind 4 is the
-- battle-events sequence table 0x803727C8 (12-byte rows: u32 archive id, u32 file, u32 -); row 161 names the
-- archive whose fsys id is in its first word - on the USA disc `wzx_present_00` (one 800-byte .wzx file). That
-- sequence has NO records (count 1): only its head DAT, a scene_data with a camera set (CObj eye / interest /
-- near / far / fov / aspect) and a light set. So "animation 161" is the scene's CAMERA and LIGHTS, not a motion:
-- the model keeps its own idle clip.
--
-- The archive is found by its fsys id = the row's word (read from the DOL at import); a disc whose table cannot be
-- read falls back to the archive name `wzx_present_00`.
-- Written: colosseum_hooh78.lua = { version, archive, cam = { eye, at, near, far, fov, roll }, lights = Scene.lights }
-- No love.* here; nothing from the disc in the repo.

local M = {}

M.PATH = "data/generated/colosseum_hooh78.lua"
M.VERSION = 1
M.SEQ_TABLE, M.SEQ_ROW, M.SEQ = 0x803727C8, 12, 161
M.FALLBACK = "wzx_present_00"

local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- the archive id of sequence 161 from start.dol (nil when the DOL cannot be read)
function M.archiveId(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil end
  local a = M.SEQ_TABLE + M.SEQ * M.SEQ_ROW
  for i = 0, 17 do
    local off, addr, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and a >= addr and a + 4 <= addr + size then return u32(dol, off + a - addr) end
  end
  return nil
end

-- one .wzx file's head DAT -> { cam, lights } or nil
function M.decode(data)
  local W = require("src.colosseum.WzxFormat")
  local seq = W.parse(data)
  local hd = seq and seq.headDat
  if not hd then return nil, "no head DAT" end
  local HalDat = require("src.colosseum.HalDat")
  local dat = HalDat.parse(data:sub(hd.off + 1, hd.off + hd.size))
  if not dat then return nil, "head DAT unreadable" end
  local cam, why = require("src.colosseum.EventCamera").decode(dat)
  if not cam then return nil, why end
  local okL, lights = pcall(require("src.colosseum.HsdScene").lights, dat)
  return { cam = { eye = cam.eye, at = cam.at, near = cam.near, far = cam.far, fov = cam.fov, roll = cam.roll },
    lights = okL and lights or nil, records = (seq.count or 1) - 1 }
end

function M.collect(imp, fs, archive)
  if imp.hooh78 then return end
  if imp.hooh78Id == nil then
    local ok, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
    imp.hooh78Id = ok and M.archiveId(dol) or false
  end
  local hit = (imp.hooh78Id and fs.archiveId == imp.hooh78Id) or (not imp.hooh78Id and archive == M.FALLBACK)
  if not hit then return end
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x20 then
      local ok, data = pcall(fs.read, fs, e)
      local okD, doc = pcall(M.decode, ok and data or nil)
      if okD and doc then doc.version, doc.archive = M.VERSION, archive; imp.hooh78 = doc; return end
    end
  end
end

function M.write(imp)
  if not imp.hooh78 then return nil end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(imp.hooh78) .. "\n")
  imp.stats.hooh78 = 1
  return imp.hooh78
end

return M
