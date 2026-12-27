-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MATERIALS WHOSE ANIMATIONS DIFFER STAY APART (GC-MATANIM-1, "-- matanim1"; Colosseum cache v80,
-- XD cache V36). No love.* here.
--
-- HsdScene's meshFor merges every MObj with the same material key into one drawn part. In the
-- game each DObj keeps its own MObj instance + AObj (MatAnimJoint tree, see models/MatAnimImport),
-- so where the merged MObjs' material animations disagree (Colosseum D4_out_2's panels,
-- M4_subway_B3's lights, ~90 battle fx models: 168 cases in cache 79, xd/bfx12 ROUND 33) only one
-- value could show. Here every MObj gets an ANIMATION SIGNATURE over all the DAT's clips (the
-- AObj / TexAnim tracks byte for byte, flags, end frame, the TexAnim image keys); meshFor keeps a
-- merged material for the MObjs of its first signature and opens a NEW material for an MObj
-- whose signature differs (static = signature 0). Identical / static MObjs still merge, so draw
-- counts stay sane.
--
-- INDEX RULE: the split-off materials are placed AFTER every material the old rule made (end of
-- HsdScene.fromJObj, and after every model set in HsdScene.decode), so every material number
-- the old import gave keeps its number (Colosseum+ asset tables sample room materials by number).
--
-- Switch: MATANIM1=0 at import time = the old merging (for before/after counts).
-- Hooks: HsdScene meshFor / fromJObj / decode ("-- matanim1").

local M = {}

M.ENABLED = os.getenv("MATANIM1") ~= "0"
M.stats = { dats = 0, animated = 0, sigs = 0, splits = 0, staticSplits = 0 }

local floor = math.floor
local function bit(v, b) return floor(v / b) % 2 == 1 end

local cache = setmetatable({}, { __mode = "k" })

local function tracksText(dat, aobj, out)
  out[#out + 1] = "A" .. dat:u32(aobj) .. "/" .. tostring(dat:f32(aobj + 4))
  local f, g = dat:ptr(aobj + 8), 0
  while f and g < 64 do
    g = g + 1
    local data, len = dat:ptr(f + 0x10), dat:u32(f + 4)
    if data and len > 0 and 0x20 + data + len <= #dat.raw then
      out[#out + 1] = "t" .. dat:u8(f + 0x0C) .. "," .. dat:u8(f + 0x0D) .. "," .. dat:u8(f + 0x0E) .. "," .. tostring(dat:f32(f + 8)) .. "#" .. dat:bytes(data, len)
    end
    f = dat:ptr(f)
  end
end

-- mobj (DAT offset) -> signature number (>= 1) for every MObj some clip animates; nil = static.
function M.signatures(dat)
  if not M.ENABLED or type(dat) ~= "table" or type(dat.root) ~= "function" or type(dat.ptr) ~= "function" then return nil end -- a stand-in DAT without a root table (tests, synthetic decodes): nothing to split
  local hit = cache[dat]
  if hit ~= nil then return hit or nil end
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd)
  local pieces = {}
  local order = {}
  for si = 0, 255 do
    local set = list and dat:ptr(list + si * 4)
    if not set then break end
    local jroot, mjl = dat:ptr(set), dat:ptr(set + 8)
    for k = 0, 255 do
      local mroot = mjl and dat:ptr(mjl + k * 4)
      if not mroot then break end
      local guard = 0
      local function walk(j, m)
        while m and j and guard < 8192 do
          guard = guard + 1
          local jf = dat:u32(j + 4)
          local d = (not bit(jf, 0x4000) and not bit(jf, 0x20)) and dat:ptr(j + 0x10) or nil
          local ma, mg = dat:ptr(m + 8), 0
          while ma and mg < 64 do
            mg = mg + 1
            local mobj = d and dat:ptr(d + 8)
            if mobj then
              local out = {}
              local ao = dat:ptr(ma + 4)
              if ao then tracksText(dat, ao, out) end
              local ta, tg = dat:ptr(ma + 8), 0
              while ta and tg < 16 do
                tg = tg + 1
                local ao2 = dat:ptr(ta + 8)
                if ao2 then
                  out[#out + 1] = "X" .. dat:u32(ta + 4)
                  tracksText(dat, ao2, out)
                  local tbl, n = dat:ptr(ta + 0x0C), dat:u16(ta + 0x14)
                  for q = 0, math.min(n, 256) - 1 do
                    local img = tbl and dat:ptr(tbl + q * 4)
                    out[#out + 1] = "i" .. tostring(img and dat:ptr(img) or 0)
                  end
                end
                ta = dat:ptr(ta)
              end
              -- a piece with tracks only (an AObj header alone animates nothing)
              local any = false
              for _, s in ipairs(out) do if s:sub(1, 1) == "t" then any = true; break end end
              if any then
                if not pieces[mobj] then pieces[mobj] = {}; order[#order + 1] = mobj end
                local p = pieces[mobj]
                p[#p + 1] = "s" .. si .. "k" .. k .. ":" .. table.concat(out, ";")
              end
            end
            ma = dat:ptr(ma)
            d = d and dat:ptr(d + 4)
          end
          local mc = dat:ptr(m)
          if mc then walk(not bit(jf, 0x1000) and dat:ptr(j + 8) or nil, mc) end
          m = dat:ptr(m + 4)
          j = dat:ptr(j + 0x0C)
        end
      end
      walk(jroot, mroot)
    end
  end
  if #order == 0 then cache[dat] = false; return nil end
  local ids, n, sig = {}, 0, {}
  for _, mobj in ipairs(order) do
    local s = table.concat(pieces[mobj], "|")
    local id = ids[s]
    if not id then n = n + 1; id = n; ids[s] = id end
    sig[mobj] = id
  end
  M.stats.dats = M.stats.dats + 1
  M.stats.animated = M.stats.animated + #order
  M.stats.sigs = M.stats.sigs + n
  cache[dat] = sig
  return sig
end

-- meshFor's rule: the key for this MObj given the merged material base (nil = none yet).
-- Returns key, late (true = a split-off material, placed after the old ones).
function M.key(sig, base, mobj, key)
  if not sig or not mobj or not base then return key, false end
  local a = sig[mobj] or 0
  if (base.asig1 or 0) == a then return key, false end
  return key .. "|a" .. a, true
end

-- stable reorder: the old materials first, split-off ones after
function M.order(meshes)
  local early, late = {}, {}
  for _, m in ipairs(meshes) do
    if m.late1 then late[#late + 1] = m else early[#early + 1] = m end
  end
  if #late == 0 then return meshes, late end
  for _, m in ipairs(late) do early[#early + 1] = m end
  return early, late
end

return M
