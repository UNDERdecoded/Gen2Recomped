-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 17: ONE .wzx SEQUENCE -> THE COLOSSEUM PLAYERS' RECORDS (import side; no love.*).
-- XdWzxWalk reads XD's file; this writes what battle/fx/Fx1Import writes for a Colosseum file, so
-- battle/fx/SeqPlayer1 (+ MoveFx1, FaintFx1, SnagFx1, Cam37Battle ...) play XD's sequences:
--   * times: XD keeps key times as f32 SECONDS (the header +0x20..); the players count 60 Hz ticks.
--   * the sequence's motion: XD's head +0x02 (u16); Fx1's `kind` (the word SeqPlayer1 reads the
--     battler's motion row timings with) gets it.
--   * type 2 model scenes: the DAT (32-aligned after a 0x28-byte body) through the importer's model path
--     (as Fx1Import); a DAT with joints + clips and no mesh becomes a PATH (Fx1Import.pathTrack).
--   * type 3 particle banks: XD's banks are GSparticle VERSION 3.2 (magic 0x01F056DA, version 0x00030002:
--     the loader 0x8012D5B4 parses them with 0x80130C38; Colosseum's are 'GPT1' version 0x43 for Ps35) -
--     written whole (colosseum_fx1/x<n>.xbk) with their TEXTURE table (Xd17Bank.textures) as Fx1's
--     `groups`; the generators' programs are NOT decoded (battle side: Xd17Bank's stand-in).
--   * type 4 kind 0 colour lists: Colosseum's layout (D + 0: target, + 4: count, + 8: mode, + 0x0C: flags,
--     16-byte keys) with each key's length as f32 seconds (-1/60 = held); other kinds kept by number.
--   * type 5 sounds: XD's sound ids (the players' sound path is Colosseum's: not wired for XD).
--   * the sequence's CAMERA DAT (head +0x1C set): EventCamera's decode, in Cam36's head shape.

local W = require("src.xd.XdWzxWalk")

local M = {}
M.BANK_DIR = "data/generated/colosseum_fx1/"
M.stats = { seqs = 0, recs = 0, banks = 0, models = 0, paths = 0, cams = 0, errors = 0, partial = 0 }

local floor = math.floor
local function ticks(sec) return floor((sec or 0) * 60 + 0.5) end
M.ticks = ticks

-- a colour list (kind 0) at the record body b: { kind, target, keys = { { a, b, frames } } }
function M.colours(s, b)
  local D = b + 0x0C
  local target, n, mode = W.s32(s, D), W.s32(s, D + 4), W.s32(s, D + 8)
  local skip = (mode == 1 or mode == 2)
  local flags = skip and 0 or (W.s32(s, D + 0x0C) or 0)
  local c = { kind = 0, target = (target or 0) % 256, keys = {} }
  local useCol, useAlpha = floor(flags / 4) % 2 == 0, flags % 2 == 1
  if c.target == 0 then useCol, useAlpha = true, true end
  if not n or n < 0 or n > 256 then return c end
  local e = D + (skip and -4 or 0) + 0x10
  local rgba = require("src.colosseum.battle.fx.WzxWalk").rgba
  for _ = 1, n do
    local w0, w1 = W.u32(s, e), W.u32(s, e + 4)
    if not w1 then break end
    local sec = W.f32(s, e + 8)
    local a, bc = rgba(w0), rgba(w1)
    if not useCol then a[1], a[2], a[3], bc[1], bc[2], bc[3] = 0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F end
    if not useAlpha then a[4], bc[4] = 255, 255 end
    c.keys[#c.keys + 1] = { a = a, b = bc, frames = sec < 0 and -1 or ticks(sec) }
    e = e + 0x10
  end
  return c
end

-- the record as Fx1's runtime keeps it
local function keep(r)
  local t = {}
  local n = math.max(r.keys or 1, (r.timing or 0) + 1, (r.align or 0) + 1)
  for k = 0, math.min(15, n - 1) do t[k] = ticks(r.times[k]) end
  return { id = r.id, type = r.type, joint = r.joint, role = r.role, anchor = r.anchor, align = r.align, timing = r.timing,
    keys = r.keys, times = t, flags = r.flags, share = r.share, gen = r.gen, sound = r.sound, soundMode = r.soundMode,
    small = r.small, attach = r.attach }
end

-- one file -> fx1 sequence, cam36 head, fx8 ends (imp: the importer, for _write / _model; d: shared doc)
function M.build(imp, s, archive, d)
  local seq, why = W.walk(s)
  if not seq then M.stats.errors = M.stats.errors + 1; return nil, why end
  if why then M.stats.partial = M.stats.partial + 1 end
  local out = { name = archive, kind = seq.motion, motion = seq.motion, flags = seq.flags, mode = seq.mode, joint = seq.joint, recs = {}, xd = true }
  local ends = {}
  for i, r in ipairs(seq.recs) do
    local o = keep(r)
    if r.type == 3 and r.bank then
      local b = s:sub(r.bank + 1, r.bank + r.bankSize)
      local key = require("src.colosseum.battle.fx.Fx1Import").bankKey(b)
      d.bankFiles = d.bankFiles or {}
      local file = d.bankFiles[key]
      if not file then
        M.stats.banks = M.stats.banks + 1
        d.counts.banks = (d.counts.banks or 0) + 1
        file = ("%sx%d.xbk"):format(M.BANK_DIR, M.stats.banks)
        imp:_write(file, b)
        d.bankFiles[key] = file
        local groups = require("src.xd.Xd17Bank").textures(b) or {}
        d.groups = d.groups or {}
        d.groups[file] = groups
        for _, g in ipairs(groups) do d.counts.images = (d.counts.images or 0) + #g.images end
      end
      o.bank, o.xbank = file, true
    elseif r.type == 2 and r.datAt and imp._model then
      local dat = s:sub(r.datAt + 1, r.datAt + r.datSize)
      local fake = { read = function() return dat end }
      local before = {}
      for h in pairs(imp.textures or {}) do before[h] = true end
      local okm, rec = pcall(imp._model, imp, fake, { name = archive .. "#" .. r.id, fileType = 0x04 }, archive)
      if okm and rec and rec.file then
        o.model = { file = rec.file, anim = rec.anim, clips = rec.clips, bmin = rec.bmin, bmax = rec.bmax, skin = rec.skin,
          joints = rec.joints, lights = rec.lights, name = rec.name, archive = archive }
        d.textures = d.textures or {}
        for h, t in pairs(imp.textures or {}) do if not before[h] then d.textures[h] = t end end
        M.stats.models = M.stats.models + 1
      else
        local okp, path = pcall(require("src.colosseum.battle.fx.Fx1Import").pathTrack, imp, dat)
        if okp and path then o.path = path; M.stats.paths = M.stats.paths + 1 end
      end
    elseif r.type == 4 and r.cmd then
      if r.cmd.kind == 0 then o.cmd = M.colours(s, r.body) else o.cmd = { kind = 100 + r.cmd.kind } end -- xd kinds 1..9 are XD's own (not Colosseum's 1..12)
      o.cmdTime = ticks(r.cmd.time)
    elseif r.type == 1 then
      local mode = W.s32(s, r.body)
      if mode == 0 or mode == 2 then ends[#ends + 1] = { rec = i, mode = mode, ticks = ticks(W.f32(s, r.body + 4)) }
      elseif mode == 1 then ends[#ends + 1] = { rec = i, mode = mode, ticks = W.s32(s, r.body + 4) } end
    end
    out.recs[#out.recs + 1] = o
    M.stats.recs = M.stats.recs + 1
  end
  local head = { name = archive, kind = seq.motion, flags = seq.flags, mode = seq.mode, j17 = seq.joint }
  if seq.camAt then
    local okD, dat = pcall(require("src.colosseum.HalDat").parse, s:sub(seq.camAt + 1, seq.camAt + seq.camSize))
    local okC, cam = false, nil
    if okD and dat then okC, cam = pcall(require("src.colosseum.EventCamera").decode, dat) end
    if okC and cam then head.cam = cam; M.stats.cams = M.stats.cams + 1 end
  end
  M.stats.seqs = M.stats.seqs + 1
  return out, head, ends
end

return M
