-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FX ROUND 2'S IMPORT PIECE (needs a cacheVersion bump; older caches keep
-- round 1's placement): what start.dol's type-2 placement (0x801D91EC) and
-- the effect scale (0x801D9950) need, read from the player's disc. No love.*.
--
--   * per record: the header's +0x64 word (run-time +0x24: the JOINT of the
--     anchor record's scene a riding record follows, 0x801D97F0) and a type-2
--     body's words (0x801DCBC8): +0x00 clip (-> +0x88), +0x04 loop (+0x84),
--     +0x08 / +0x0C the material clip / loop (+0x90 / +0x8C), +0x10 the
--     "own joint" mode (+0x94), +0x14 that joint (+0x98), +0x18 flags (+0x9C);
--     a type-6 record's value.
--   * a type-2 scene's joints that something rides (a rider's +0x64, its own
--     +0x14 joint) as tracks: per clip frame the joint's matrix relative to the
--     scene's root, and the root's own matrix (HSD's model space).
--   * the effect scale (0x801D9950, run over its own instructions): by the
--     battler's size class (character +0x10, the .pkx's +0x0C) and the move /
--     sequence kind special cases (handler +0x2C / +0x2E).
-- Written into the player's cache: data/generated/colosseum_fx2.lua =
--   { version, size = { [class] = s }, moveScale = { [move] = { [kind] = f } },
--     seqs = { [archiveId] = { [recIndex] = { w64, body = {...}, small,
--       tracks = { [joint0] = { frames, m } }, root = { frames, m } } } } }

local W = require("src.colosseum.battle.fx.WzxWalk")

local M = {}
M.PATH = "data/generated/colosseum_fx2.lua"
M.VERSION = 1
M.WZX_FILE = 0x20
M.SCALE_FN = 0x801D9950       -- the effect scale (size class, move special cases)
M.SET_VEC, M.SCALE_VEC = 0x800E01F4, 0x800E013C -- its two callees: vec = (f1, f1, f1) / vec *= f1
M.MAX_FRAMES = 400

local function doc(imp)
  imp.fx2 = imp.fx2 or { version = M.VERSION, seqs = {}, counts = { seqs = 0, recs = 0, tracks = 0, errors = 0 } }
  return imp.fx2
end

-- ---- matrices (row-major 3 x 4 as Skeleton's world) ------------------------------------------------
local function inv34(a)
  local m11, m12, m13, m21, m22, m23, m31, m32, m33 = a[1], a[2], a[3], a[5], a[6], a[7], a[9], a[10], a[11]
  local det = m11 * (m22 * m33 - m23 * m32) - m12 * (m21 * m33 - m23 * m31) + m13 * (m21 * m32 - m22 * m31)
  if math.abs(det) < 1e-12 then return nil end
  local i = 1 / det
  local b11, b12, b13 = (m22 * m33 - m23 * m32) * i, (m13 * m32 - m12 * m33) * i, (m12 * m23 - m13 * m22) * i
  local b21, b22, b23 = (m23 * m31 - m21 * m33) * i, (m11 * m33 - m13 * m31) * i, (m13 * m21 - m11 * m23) * i
  local b31, b32, b33 = (m21 * m32 - m22 * m31) * i, (m12 * m31 - m11 * m32) * i, (m11 * m22 - m12 * m21) * i
  local tx, ty, tz = a[4], a[8], a[12]
  return { b11, b12, b13, -(b11 * tx + b12 * ty + b13 * tz), b21, b22, b23, -(b21 * tx + b22 * ty + b23 * tz),
    b31, b32, b33, -(b31 * tx + b32 * ty + b33 * tz) }
end
local function mul34(a, b)
  local o = {}
  for r = 0, 2 do
    local a1, a2, a3, a4 = a[r * 4 + 1], a[r * 4 + 2], a[r * 4 + 3], a[r * 4 + 4]
    o[r * 4 + 1] = a1 * b[1] + a2 * b[5] + a3 * b[9]
    o[r * 4 + 2] = a1 * b[2] + a2 * b[6] + a3 * b[10]
    o[r * 4 + 3] = a1 * b[3] + a2 * b[7] + a3 * b[11]
    o[r * 4 + 4] = a1 * b[4] + a2 * b[8] + a3 * b[12] + a4
  end
  return o
end
M.inv34, M.mul34 = inv34, mul34

-- a scene's tracks: joints (0-based) -> per clip frame the joint's matrix relative to the root; the root's own
-- (the model-space matrices of the importer's skeleton: HSD's root = joint 0)
function M.tracks(imp, datBytes, joints)
  local HalDat = require("src.colosseum.HalDat")
  local Scene = require("src.colosseum.HsdScene")
  local dat = HalDat.parse(datBytes)
  if not (dat and dat:root("scene_data")) then return nil end
  local ok, res = pcall(Scene.decode, dat, { texDecode = false, skin = true })
  local skel = ok and res and res.skel
  if not (skel and skel.joints and #skel.joints > 0) then return nil end
  local clips = imp:_anims(dat, skel, #skel.joints)
  local clip
  if #clips > 0 then
    local Canm = require("src.colosseum.CanmFormat")
    local parsed = Canm.parse(Canm.build(clips, #skel.joints))
    clip = parsed and Canm.decodeClip(parsed, 1)
  end
  local sk = require("src.colosseum.Skeleton").new(skel.joints, {})
  local frames = math.max(0, math.min(M.MAX_FRAMES, math.ceil(clip and clip.frames or 0)))
  local q = function(v) return math.floor(v * 1000 + 0.5) / 1000 end
  local out, root = {}, { frames = frames, m = {} }
  -- (joint 0 is the root itself: relative to the root it is the identity, no track)
  for _, j in pairs(joints) do if j > 0 and j < #skel.joints then out[j] = { frames = frames, m = {} } end end
  for f = 0, frames do
    sk:pose(clip, f)
    local w0 = sk.world[1]
    local r0 = {}
    for k = 1, 12 do r0[k] = w0[k] or 0; root.m[#root.m + 1] = q(r0[k]) end
    local ri = inv34(r0)
    for j, t in pairs(out) do
      local wj = {}
      for k = 1, 12 do wj[k] = sk.world[j + 1][k] or 0 end
      local rel = ri and mul34(ri, wj) or wj
      for k = 1, 12 do t.m[#t.m + 1] = q(rel[k]) end
    end
  end
  return out, root, #skel.joints
end

-- one wzx file -> { [recIndex] = extra } (pure apart from imp:_anims)
function M.sequence(imp, s, d)
  local seq, why = W.walk(s)
  if not seq then return nil, why end
  local out = {}
  local byId = {}
  for i, r in ipairs(seq.recs) do byId[r.id] = i end
  -- which joints of which scene something rides
  local want = {}
  for i, r in ipairs(seq.recs) do
    if (r.flags or 0) % 2 == 1 and (r.anchor or 0) > 0 and byId[r.anchor] then
      local ai = byId[r.anchor]
      want[ai] = want[ai] or {}
      want[ai][#want[ai] + 1] = r.w64 or 0
    end
  end
  for i, r in ipairs(seq.recs) do
    local o = { w64 = r.w64 }
    if r.type == 2 and r.body then
      local b = r.body
      o.body = { clip = W.s32(s, b), loop = W.s32(s, b + 4), mclip = W.s32(s, b + 8), mloop = W.s32(s, b + 0x0C),
        jmode = W.s32(s, b + 0x10), jidx = W.s32(s, b + 0x14), f9c = W.s32(s, b + 0x18) }
      local js = {}
      for _, j in ipairs(want[i] or {}) do js[#js + 1] = j end
      if (o.body.jmode or 0) ~= 0 then js[#js + 1] = o.body.jidx or 0 end
      local size = W.u32(s, b + 0x1C) or 0
      local at = math.floor((b + 0x43) / 32) * 32
      if size > 0x20 and at + size <= #s then
        local okT, tr, root, nj = pcall(M.tracks, imp, s:sub(at + 1, at + size), js)
        -- the root's every frame only where the placement reads it (scale-only scenes, ridden / own-joint
        -- scenes); else its first frame (the model's own root, cancelled under the placement)
        local fullRoot = #js > 0 or math.floor((r.flags or 0) / 4) % 2 == 1
        if okT and root and not fullRoot and root.frames > 0 then
          local m0 = {}
          for k = 1, 12 do m0[k] = root.m[k] end
          root = { frames = 0, m = m0 }
        end
        if okT and tr then
          o.tracks, o.root, o.joints = tr, root, nj
          for _ in pairs(tr) do d.counts.tracks = d.counts.tracks + 1 end
        elseif not okT then d.counts.errors = d.counts.errors + 1 end
      end
    elseif r.type == 6 then
      o.small = r.small
    end
    out[i] = o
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
        local okq, seq = pcall(M.sequence, imp, s, d)
        if okq and seq then
          d.seqs[fs.archiveId] = seq
          d.counts.seqs = d.counts.seqs + 1
        else
          d.counts.errors = d.counts.errors + 1
        end
      end
      break
    end
  end
end

-- ---- the effect scale (0x801D9950) run over its own instructions -----------------------------------
-- returns the scale for (class, move, kind) or nil when an instruction is not one this runner knows
function M.runScale(dol, secs, r2, cls, move, kind)
  local UL = require("src.colosseum.UiLayout")
  local F = require("src.colosseum.front.Front1Import")
  local function word(a) local o = UL.offsetOf(secs, a); return o and W.u32(dol, o) end
  local pc, cr, r0, f1, S = M.SCALE_FN, 0, 0, nil, nil
  local regs = { [5] = cls }
  for _ = 1, 600 do
    local w = word(pc)
    if not w then return nil end
    local op = math.floor(w / 0x4000000)
    local rest = w % 0x4000000
    local ra = math.floor(rest / 0x10000) % 32
    local rd = math.floor(rest / 0x200000) % 32
    local imm = w % 0x10000
    local simm = imm >= 0x8000 and imm - 0x10000 or imm
    local nextPc = pc + 4
    if w == 0x4E800020 then return S -- blr
    elseif op == 48 then -- lfs fD, d(rA)
      if ra ~= 2 then return nil end
      local o = UL.offsetOf(secs, r2 + simm)
      if rd == 1 then f1 = o and F.f32(dol, o) end
    elseif op == 40 then -- lhz rD, d(rA): the handler's move (+0x2C) / kind (+0x2E)
      if rd == 0 then r0 = (simm == 0x2C and move) or (simm == 0x2E and kind) or 0 end
    elseif op == 11 or op == 10 then -- cmpwi / cmplwi
      local v = (ra == 5 and regs[5]) or (ra == 0 and r0) or 0
      local c = op == 11 and simm or imm
      cr = (v > c) and 1 or ((v < c) and -1 or 0)
    elseif op == 16 then -- bc
      local bo = math.floor(rest / 0x200000) % 32
      local bi = math.floor(rest / 0x10000) % 32 % 4
      local bd = w % 0x10000 - w % 4
      if bd >= 0x8000 then bd = bd - 0x10000 end
      local bitSet = (bi == 0 and cr < 0) or (bi == 1 and cr > 0) or (bi == 2 and cr == 0)
      local take
      if bo == 12 then take = bitSet elseif bo == 4 then take = not bitSet elseif bo == 20 then take = true else return nil end
      if take then nextPc = pc + bd end
    elseif op == 18 then -- b / bl
      local li = w % 0x4000000 - w % 4
      if li >= 0x2000000 then li = li - 0x4000000 end
      local t = pc + li
      if w % 2 == 1 then -- bl: the two vector helpers
        if t == M.SET_VEC then S = f1
        elseif t == M.SCALE_VEC then S = (S or 1) * (f1 or 1)
        else return nil end
      else nextPc = t end
    elseif op == 37 or op == 36 or op == 32 or op == 31 or op == 14 or op == 63 then -- stwu / stw / lwz / mr,mflr,mtlr / addi / fmr
    else
      return nil
    end
    pc = nextPc
  end
  return nil
end

function M.scaleTables(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r2 = require("src.colosseum.PkxImport").findR2(dol, secs)
  if not r2 then return nil end
  local size = {}
  for c = -2, 3 do size[c] = M.runScale(dol, secs, r2, c, 0, 0) end
  if not size[0] then return nil end
  -- the moves the switch names: every cmpwi r0, imm in the function
  local moves = {}
  for a = M.SCALE_FN, M.SCALE_FN + 0x400, 4 do
    local o = UL.offsetOf(secs, a)
    local w = o and W.u32(dol, o)
    if not w or w == 0x4E800020 then break end
    if math.floor(w / 0x4000000) == 11 and math.floor(w / 0x10000) % 32 == 0 then moves[#moves + 1] = w % 0x10000 end
  end
  local moveScale = {}
  for _, mv in ipairs(moves) do
    for kind = 0, 3 do
      local v = M.runScale(dol, secs, r2, 0, mv, kind)
      if v and math.abs(v - size[0]) > 1e-6 then
        moveScale[mv] = moveScale[mv] or {}
        moveScale[mv][kind] = math.floor(v / size[0] * 10000 + 0.5) / 10000
      end
    end
  end
  return size, moveScale
end

function M.write(imp)
  local d = doc(imp)
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if okD and type(dol) == "string" then
    local okS, size, ms = pcall(M.scaleTables, dol)
    if okS and size then d.size, d.moveScale = size, ms end
  end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then imp.stats.fx2Seqs, imp.stats.fx2Tracks = d.counts.seqs, d.counts.tracks end
  imp.fx2 = nil
  return d
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
