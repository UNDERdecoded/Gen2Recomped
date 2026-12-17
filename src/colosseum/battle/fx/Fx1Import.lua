-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FX ROUND 1'S IMPORT PIECE (needs a cacheVersion bump): EVERY battle
-- sequence (all wzx_* archives - every move's attack / damage / extra
-- sequences, the balls, statuses, weather), walked record by record as
-- start.dol does (battle/fx/WzxWalk). Round 33/35 imported the particle
-- banks of 13 moves only (Wzx33Import.MOVES), so every other move had no
-- effect at all - the main cause of "many move FX aren't showing".
-- No love.* here. Written into the player's cache (nothing in the repo):
--   data/generated/colosseum_fx1.lua = { version, seqs = { [archiveId] = {
--     name, kind, flags, motion, recs = { { id, type, joint, role, anchor,
--     align, timing, keys, times, flags, share, gen, genFlags, bank (file),
--     cmd (kind 0: target, keys), sound, small } } } }, groups, counts }
--   data/generated/colosseum_fx1/b<n>.gpt1  each distinct GPT1 bank whole
--     (its particle part runs on Ps35; its textures decode at run time,
--     battle/fx/SeqPlayer1), groups[file] = { { w, h, fmt, images } }.

local W = require("src.colosseum.battle.fx.WzxWalk")

local M = {}
M.PATH = "data/generated/colosseum_fx1.lua"
M.DIR = "data/generated/colosseum_fx1/"
M.VERSION = 1
M.WZX_FILE = 0x20

local function doc(imp)
  imp.fx1 = imp.fx1 or { version = M.VERSION, seqs = {}, names = {}, counts = { seqs = 0, recs = 0, banks = 0, images = 0, commands = 0, sounds = 0, errors = 0 } }
  return imp.fx1
end

-- the record as the runtime keeps it (plain values only)
local function keep(r)
  local t = {}
  local n = math.max(r.keys or 1, (r.timing or 0) + 1, (r.align or 0) + 1)
  for k = 0, math.min(15, n - 1) do t[k] = r.times[k] end
  local o = { id = r.id, type = r.type, joint = r.joint, role = r.role, anchor = r.anchor, align = r.align, timing = r.timing,
    keys = r.keys, times = t, flags = r.flags, share = r.share, gen = r.gen, genFlags = r.genFlags, sound = r.sound,
    soundMode = r.soundMode, small = r.small, attach = r.attach }
  if r.cmd then
    o.cmd = { kind = r.cmd.kind, target = r.cmd.target, keys = r.cmd.keys }
  end
  return o
end

-- a content key for a bank (deduplicated: 906 bank records hold 346 distinct banks on the USA disc)
local function bankKey(b)
  local h1, h2 = 5381, 0
  local byte = string.byte
  for i = 1, #b do
    local c = byte(b, i)
    h1 = (h1 * 33 + c) % 4294967296
    h2 = (h2 * 65599 + c + i) % 4294967296
  end
  return ("%08x%08x%d"):format(h1, h2, #b)
end
M.bankKey = bankKey

-- a type-2 scene with joints and clips but nothing to draw (the balls' flight / landing / shaking PATHS:
-- 0x801D97F0 lets another record's model ride it): the world matrix of the joint its clip moves most, sampled
-- each clip frame (row-major 3 x 4, 3 decimals), so the run time can carry the ball along it
M.PATH_MAX_FRAMES = 400
function M.pathTrack(imp, datBytes)
  local HalDat = require("src.colosseum.HalDat")
  local Scene = require("src.colosseum.HsdScene")
  local dat = HalDat.parse(datBytes)
  if not (dat and dat:root("scene_data")) then return nil end
  local ok, res = pcall(Scene.decode, dat, { texDecode = false, skin = true })
  local skel = ok and res and res.skel
  if not (skel and skel.joints and #skel.joints > 0) then return nil end
  local clips = imp:_anims(dat, skel, #skel.joints)
  if #clips == 0 then return nil end
  local Canm = require("src.colosseum.CanmFormat")
  local parsed = Canm.parse(Canm.build(clips, #skel.joints))
  local clip = parsed and Canm.decodeClip(parsed, 1)
  if not clip then return nil end
  local sk = require("src.colosseum.Skeleton").new(skel.joints, {})
  local frames = math.max(1, math.min(M.PATH_MAX_FRAMES, math.ceil(clip.frames or 1)))
  -- the joint the clip moves most (the roots stay put: the flight / bounce / rock is on a child joint)
  local n = #skel.joints
  local first, moved = {}, {}
  local mats = {}
  for f = 0, frames do
    sk:pose(clip, f)
    mats[f] = {}
    for j = 1, n do
      local w = sk.world[j]
      local c = {}
      for k = 1, 12 do c[k] = w[k] or 0 end
      mats[f][j] = c
      if f == 0 then first[j] = c; moved[j] = 0
      else local a = first[j]; for k = 1, 12 do moved[j] = moved[j] + math.abs(c[k] - a[k]) end end
    end
  end
  local pick = n
  for j = 1, n do if moved[j] > moved[pick] + 1e-6 then pick = j end end
  local m = {}
  local q = function(v) return math.floor(v * 1000 + 0.5) / 1000 end
  for f = 0, frames do local c = mats[f][pick]; for k = 1, 12 do m[#m + 1] = q(c[k]) end end
  return { frames = frames, m = m, joint = pick }
end

-- one wzx file -> the sequence record (pure apart from imp:_write)
function M.sequence(imp, s, archive, d)
  local seq, why = W.walk(s)
  if not seq then return nil, why end
  if why then d.counts.errors = d.counts.errors + 1 end
  local out = { name = archive, kind = seq.kind, flags = seq.flags, motion = seq.motion, mode = seq.mode, recs = {} }
  local Wzx33Import = require("src.colosseum.Wzx33Import")
  d.bankFiles = d.bankFiles or {}
  for _, r in ipairs(seq.recs) do
    local o = keep(r)
    if r.type == 3 and r.bank and r.bankSize and r.bankSize > 0x20 then
      -- the whole GPT1 bank as on the disc (particle part + textures); textures decode at run time
      local b = s:sub(r.bank + 1, r.bank + r.bankSize)
      local key = bankKey(b)
      local file = d.bankFiles[key]
      if not file then
        d.counts.banks = d.counts.banks + 1
        file = ("%sb%d.gpt1"):format(M.DIR, d.counts.banks)
        imp:_write(file, b)
        d.bankFiles[key] = file
        d.counts.bytes = (d.counts.bytes or 0) + #b
        local groups = {}
        for _, grp in ipairs(Wzx33Import.textureGroups(b, 0) or {}) do
          groups[#groups + 1] = { w = grp.w, h = grp.h, fmt = grp.fmt, images = grp.images }
          d.counts.images = d.counts.images + #grp.images
        end
        d.groups = d.groups or {}
        d.groups[file] = groups
      end
      o.bank = file
    elseif r.type == 2 and r.body and imp._model then
      -- a type-2 MODEL SCENE (0x801DCBC8: the DAT at (body + 0x43) & ~31, +0x1C bytes): through the
      -- importer's own model path (skinned, its joints and clips - as Wzx32Import does for evolution)
      local size = W.u32(s, r.body + 0x1C) or 0
      local at = math.floor((r.body + 0x43) / 32) * 32
      if size > 0x20 and at + size <= #s then
        local dat = s:sub(at + 1, at + size)
        local fake = { read = function() return dat end }
        local before = {}
        for h in pairs(imp.textures or {}) do before[h] = true end
        local okm, rec = pcall(imp._model, imp, fake, { name = archive .. "#" .. r.id, fileType = 0x04 }, archive)
        if okm and rec and rec.file then
          o.model = { file = rec.file, anim = rec.anim, clips = rec.clips, bmin = rec.bmin, bmax = rec.bmax, skin = rec.skin,
            joints = rec.joints, lights = rec.lights, name = rec.name, archive = archive }
          -- the textures it added (kept here too, so a cache made without the importer's index still finds them)
          d.textures = d.textures or {}
          for h, t in pairs(imp.textures or {}) do if not before[h] then d.textures[h] = t end end
          d.counts.models = (d.counts.models or 0) + 1
        else
          local okp, path = pcall(M.pathTrack, imp, dat)
          if okp and path then o.path = path; d.counts.paths = (d.counts.paths or 0) + 1
          else d.counts.modelFails = (d.counts.modelFails or 0) + 1 end
        end
      end
      o.attach = W.s32(s, r.body)
    elseif r.type == 4 then d.counts.commands = d.counts.commands + 1
    elseif r.type == 5 then d.counts.sounds = d.counts.sounds + 1 end
    out.recs[#out.recs + 1] = o
    d.counts.recs = d.counts.recs + 1
  end
  return out
end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^wzx_") then return end
  local d = doc(imp)
  for _, e in ipairs(fs.entries) do
    if e.fileType == M.WZX_FILE then
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then
        local okq, seq = pcall(M.sequence, imp, s, archive, d)
        if okq and seq then
          d.seqs[fs.archiveId] = seq
          d.names[archive] = fs.archiveId
          d.counts.seqs = d.counts.seqs + 1
        else
          d.counts.errors = d.counts.errors + 1
        end
      end
      break
    end
  end
end

-- the move rows' sequence key (common_rel move table, +0x30: 0x8011BEB4 field 0x1F -> 0x80208750 ->
-- 0x801DDD28): the move -> sequence table's row is key - 2000. Gen 3 moves have 2000 + their number;
-- SHADOW RUSH (move 356) has 2355 (row 355, wzx_darkrush_*), move 357 has 2356 (an empty row).
function M.moveKeys(rel)
  if type(rel) ~= "string" then return nil end
  local u32 = W.u32
  for o = 0, #rel - 0x38 * 360, 4 do
    if u32(rel, o + 0x38 + 0x30) == 2001 and u32(rel, o + 0x70 + 0x30) == 2002 and u32(rel, o + 0x38 * 85 + 0x30) == 2085 then
      local keys = {}
      for m = 1, 400 do
        local k = u32(rel, o + 0x38 * m + 0x30)
        if not k or k > 3000 then break end
        if k ~= 2000 + m then keys[m] = k end -- only the moves that differ from 2000 + their number
      end
      return keys
    end
  end
  return nil
end

function M.write(imp)
  local d = doc(imp)
  d.bankFiles = nil
  local okK, keys = pcall(M.moveKeys, imp.commonRel)
  if okK and keys then d.moveKeys = keys end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then
    imp.stats.fx1Seqs, imp.stats.fx1Banks, imp.stats.fx1Images = d.counts.seqs, d.counts.banks, d.counts.images
  end
  imp.fx1 = nil
end

return M
