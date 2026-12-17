-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE IK CHAINS' DATA (models round 3). No love.* here.
--
-- What the game's two-bone solve (start.dol JOINT1 0x8019E460 / JOINT2 0x8019DD00,
-- run by models/HsdIK) reads from a model, per chain, from the JObjDescs' RObj lists
-- (JObjDesc +0x3C: { next, u32 flags, ptr }):
--   joint 1: a joint with (flags & 0x600000) == 0x200000; its IK hint RObj (type
--     0x40000000, active) -> { f32 bone length, f32 rotate x };
--   joint 2: the first child with kind 0x400000 (none: a one-bone chain); its hint's
--     length and flags bit 2 (the bend side: set -> the knee goes to -y);
--   effector: the first child of joint 2 (or of joint 1) with kind 0x600000; it must
--     carry an active JObj reference of constraint 1 (HSD_RObjGetByType(robj,
--     0x10000000, 1)) or the game does not solve the chain at all;
--   targets: the effector's active constraint-1 JObj references (their world positions
--     are averaged, HSD_RObjGetGlobalPosition 0x801AFCAC);
--   pole: joint 1's active constraint-3 JObj references (the "up" target), turned
--     about the joint-to-target axis by the hint's rotate x.
-- Disc survey (scratch models3/lua/ikscan3.lua, all 1,805 DATs): 904 models with 1,880
-- chains (10 one-bone), 1,862 with a target, 16 with a pole (3 .pkx), joint 1 always at
-- its parent's origin (1,877 of 1,880 at 0), no limit / expression / byte-code RObjs,
-- no constraint 2 or 4 anywhere.
--
-- <id>.cik next to the .canm, little-endian: "CIK1" u32 chain count, per chain:
--   u16 joint 1, u16 joint 2 (0 none), u16 effector, u8 flags (1 = bend to -y),
--   u8 target count, u8 pole count, u8 0, f32 hint length 1, f32 hint length 2,
--   f32 rotate x, then target joints (u16 each), pole joints (u16 each).
-- Joints are numbered as the model import numbers them (HsdScene skel.index, 1-based).
-- A model with IK joints but no solvable chain still gets a .cik with 0 chains: the
-- run time then knows the game solves nothing there.

local M = {}
M.MAGIC = "CIK1"
M.stats = { models = 0, chains = 0 }

local floor = math.floor
local KIND_J1, KIND_J2, KIND_EFF = 1, 2, 3
local TYPE_JOBJ, TYPE_HINT = 1, 4

local function kind(flags) return floor((flags or 0) / 0x200000) % 4 end
M.kind = kind

-- the active RObjs of a JObjDesc: { { type, cnst, ptr, flags } }
local function robjs(dat, j)
  local out, r, g = {}, dat:ptr(j + 0x3C), 0
  while r and g < 64 do
    g = g + 1
    local f = dat:u32(r + 4)
    if f >= 0x80000000 then
      out[#out + 1] = { type = floor(f / 0x10000000) % 8, cnst = f % 0x10000000, ptr = dat:ptr(r + 8), flags = f }
    end
    r = dat:ptr(r)
  end
  return out
end

local function hint(dat, j)
  for _, r in ipairs(robjs(dat, j)) do
    if r.type == TYPE_HINT and r.ptr then
      local len, rx = dat:f32(r.ptr), dat:f32(r.ptr + 4)
      if len ~= len then len = 0 end
      if rx ~= rx then rx = 0 end
      return len, rx, r.flags
    end
  end
end

local function refs(dat, j, cnst, index)
  local out = {}
  for _, r in ipairs(robjs(dat, j)) do
    if r.type == TYPE_JOBJ and r.cnst == cnst and r.ptr and index[r.ptr] then out[#out + 1] = index[r.ptr] end
  end
  return out
end

local function children(dat, j)
  local out = {}
  if floor(dat:u32(j + 4) / 0x1000) % 2 == 1 then return out end -- INSTANCE: no own children
  local c, g = dat:ptr(j + 8), 0
  while c and g < 1024 do g = g + 1; out[#out + 1] = c; c = dat:ptr(c + 0x0C) end
  return out
end

local function firstOfKind(dat, j, k)
  for _, c in ipairs(children(dat, j)) do if kind(dat:u32(c + 4)) == k then return c end end
end

-- dat: HalDat; index: { [JObjDesc] = joint number } (HsdScene skel.index).
-- Returns the chains (sorted by joint 1) and whether the model has any IK joint 1.
function M.chains(dat, index)
  local out, any = {}, false
  for j, ix in pairs(index) do
    if kind(dat:u32(j + 4)) == KIND_J1 then
      any = true
      local L1, rx = hint(dat, j)
      local j2 = firstOfKind(dat, j, KIND_J2)
      local eff = firstOfKind(dat, j2 or j, KIND_EFF)
      local L2, _, f2 = 0, nil, 0
      if j2 then L2, _, f2 = hint(dat, j2) end
      local targets = eff and refs(dat, eff, 1, index) or {}
      if L1 and eff and index[eff] and #targets > 0 and (not j2 or (L2 and index[j2])) then
        out[#out + 1] = { j1 = ix, j2 = j2 and index[j2] or 0, eff = index[eff],
          flip = (floor((f2 or 0) / 4) % 2 == 1) and 1 or 0, L1 = L1, L2 = L2 or 0, rotx = rx or 0,
          targets = targets, poles = refs(dat, j, 3, index) }
      end
    end
  end
  table.sort(out, function(a, b) return a.j1 < b.j1 end)
  return out, any
end

local function u16le(v) v = floor(v) % 65536; return string.char(v % 256, floor(v / 256)) end
local function u16at(s, o) local a, b = s:byte(o + 1, o + 2); return a + 256 * b end

function M.build(chains)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local out = { M.MAGIC, Cmdl.u32le(#chains) }
  for _, c in ipairs(chains) do
    local nT, nP = math.min(#c.targets, 255), math.min(#c.poles, 255)
    out[#out + 1] = u16le(c.j1) .. u16le(c.j2) .. u16le(c.eff) .. string.char(c.flip, nT, nP, 0)
      .. Cmdl.f32le(c.L1) .. Cmdl.f32le(c.L2) .. Cmdl.f32le(c.rotx)
    for i = 1, nT do out[#out + 1] = u16le(c.targets[i]) end
    for i = 1, nP do out[#out + 1] = u16le(c.poles[i]) end
  end
  return table.concat(out)
end

function M.parse(bytes)
  if type(bytes) ~= "string" or #bytes < 8 or bytes:sub(1, 4) ~= M.MAGIC then return nil end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local n = Cmdl.u32at(bytes, 4)
  if n > 4096 then return nil end
  local o, out = 8, {}
  for i = 1, n do
    if o + 22 > #bytes then return nil end
    local nT, nP = bytes:byte(o + 8), bytes:byte(o + 9)
    local c = { j1 = u16at(bytes, o), j2 = u16at(bytes, o + 2), eff = u16at(bytes, o + 4), flip = bytes:byte(o + 7),
      L1 = Cmdl.f32at(bytes, o + 10), L2 = Cmdl.f32at(bytes, o + 14), rotx = Cmdl.f32at(bytes, o + 18),
      targets = {}, poles = {} }
    o = o + 22
    if o + 2 * (nT + nP) > #bytes then return nil end
    for k = 1, nT do c.targets[k] = u16at(bytes, o); o = o + 2 end
    for k = 1, nP do c.poles[k] = u16at(bytes, o); o = o + 2 end
    out[i] = c
  end
  return out
end

-- ColosseumImport:_model's hook: <id>.cik when the model has IK joints
function M.write(imp, dat, res, id, rec)
  local skel = res and res.skel
  if not (skel and skel.index) then return false end
  local chains, any = M.chains(dat, skel.index)
  if not any then return false end
  local Import = require("src.colosseum.ColosseumImport")
  rec.ik = Import.ANIM_DIR .. id .. ".cik"
  imp:_write(rec.ik, M.build(chains))
  imp.stats.ikModels = (imp.stats.ikModels or 0) + 1
  imp.stats.ikChains = (imp.stats.ikChains or 0) + #chains
  return true
end

return M
