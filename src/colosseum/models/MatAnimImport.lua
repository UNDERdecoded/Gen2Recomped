-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MATERIAL ANIMATION AT IMPORT (models round 2, cacheVersion 43). No love.* here.
--
-- Read from the disc (FORMATS "Material animation"): scene_data model set +0x08 is
-- a NULL-terminated list of MatAnimJoint trees, one per clip, paired with the
-- set's AnimJoints (every set on the disc has as many of each, or AnimJoints 0).
--   MatAnimJointDesc { child, next, MatAnimDesc* }   - walks like the JObj tree
--   MatAnimDesc { next, AObjDesc*, TexAnimDesc*, RenderAnimDesc* } - like the
--     joint's DObj list (MatAnim n animates DObj n's MObj)
--   TexAnimDesc { next, u32 GX texmap id (= the TObj's +0x08 id), AObjDesc*,
--     ImageDesc** table, TlutDesc** table, u16 images, u16 tluts }
-- Checked over all 1,805 model DATs (scratch models2/lua/matscan2.lua): the trees
-- match the JObj trees and the DObj lists everywhere, every TexAnim id names a
-- TObj of its MObj, no RenderAnim, no TLUT tables; 804 DATs (506 .pkx, 161
-- characters, 137 rooms), 5,974 clips, 11,367 TexAnims (1,363 with images).
-- The .pkx header's eye clips (start.dol 0x801DD5E8 copies them into the battle
-- model: header +0x18 -> close, +0x20 -> BLINK, +0x1C -> open, unless the header
-- kind +0x10 is 1-4) are kept in the record as rec.eyes for models/MatAnim.
--
-- Hooks: HsdScene's meshFor records each material's MObjs (m.mobjs, "-- models");
-- ColosseumImport:_model calls M.model after the .cmdl is built ("-- models").

local Fmt = require("src.colosseum.models.MatAnimFormat")

local M = {}
M.stats = { models = 0, clips = 0, targets = 0, dropped = 0, shared = 0, images = 0 }

local floor = math.floor
local function bit(v, b) return floor(v / b) % 2 == 1 end

-- material numbers per MObj, as Cmdl.build numbers them (meshes with vertices, in order)
function M.materialsByMObj(res)
  local out, n, shared = {}, 0, 0
  for _, m in ipairs(res.meshes or {}) do
    if m.verts and #m.verts >= 12 then
      n = n + 1
      local count = 0
      for mobj in pairs(m.mobjs or {}) do
        out[mobj] = out[mobj] or {}
        out[mobj][#out[mobj] + 1] = n
        count = count + 1
      end
      if count > 1 then shared = shared + 1 end
    end
  end
  return out, shared
end

-- which layer a TObj is in the material HsdScene built (its meshFor rule)
local function layerOf(dat, mobj, tobj)
  local t, base, env, first, g = dat:ptr(mobj + 8), nil, nil, nil, 0
  first = t
  while t and g < 8 do
    g = g + 1
    local coord = dat:u32(t + 0x40) % 16
    if require("src.colosseum.models.BumpTObj10").skip(dat, t, mobj) then coord = -1 end -- r10: HsdScene meshFor's bump rule (models/BumpTObj10)
    if coord == 0 and not base then base = t
    elseif (coord == 1 or coord == 2) and not env then env = t end
    t = dat:ptr(t + 4)
  end
  if not base and not env and not (first and require("src.colosseum.models.BumpTObj10").skip(dat, first, mobj)) then base = first end -- r10: never a lone skipped bump map
  if not base and env then base, env = env, nil end
  if tobj == base then return Fmt.LAYER_BASE end
  if tobj == env then return Fmt.LAYER_ENV end
  do local okG, kG = pcall(require("src.colosseum.render.gfx.GfxLayersImport").layerIndex, dat, mobj, tobj, base, env); if okG and kG then return Fmt.LAYER_NONE + kG end end -- gfx: extra TObj layer k -> 2 + k (render/gfx/GfxLayers.anim)
  return Fmt.LAYER_NONE
end

local function tracksOf(dat, aobj, out)
  local f, g = dat:ptr(aobj + 8), 0
  while f and g < 64 do
    g = g + 1
    local data, len = dat:ptr(f + 0x10), dat:u32(f + 4)
    if data and len > 0 and 0x20 + data + len <= #dat.raw then
      out[#out + 1] = { type = dat:u8(f + 0x0C), vfmt = dat:u8(f + 0x0D), sfmt = dat:u8(f + 0x0E), start = dat:f32(f + 8), bytes = dat:bytes(data, len) }
    end
    f = dat:ptr(f)
  end
  return out
end

-- dat: HalDat; res: HsdScene.decode result (after Cmdl.build); textureName(tex) -> cache hash
-- (Import:_texture). onlySet: a 0-based model set to read alone (numbered set 1: a room's
-- moving parts cut out as their own model, models/BigSetImport). Returns the doc
-- (MatAnimFormat.build's) or nil when nothing is animated.
function M.collect(dat, res, textureName, onlySet)
  local Gx = require("src.colosseum.GxTexture")
  local matsOf, shared = M.materialsByMObj(res)
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd)
  local doc = { images = {}, clips = {} }
  local imageIx = {}
  local function image(tobj, img)
    local data = dat:ptr(img)
    if not data then return 0 end
    local w, h, fmt = dat:u16(img + 4), dat:u16(img + 6), dat:u32(img + 8)
    local size = Gx.size(w, h, fmt)
    if not size or w == 0 or h == 0 then return 0 end
    local tlut
    local tp = dat:ptr(tobj + 0x50)
    if tp and dat:ptr(tp) then
      tlut = { data = dat.raw, offset = 0x20 + dat:ptr(tp), format = dat:u32(tp + 4), count = dat:u16(tp + 0xC) }
      tlut.size = math.max(1, tlut.count or 0) * 2
    end
    local key = data .. ":" .. (tp or 0)
    if imageIx[key] then return imageIx[key] end
    local okN, name = pcall(textureName, { key = key, w = w, h = h, format = fmt, raw = dat.raw, rawOffset = 0x20 + data, rawSize = size, tlut = tlut })
    if not (okN and name) then imageIx[key] = 0; return 0 end
    doc.images[#doc.images + 1] = name
    imageIx[key] = #doc.images
    return #doc.images
  end
  for si = 0, 255 do
    local set = list and dat:ptr(list + si * 4)
    if not set then break end
    local jroot, mjl = dat:ptr(set), dat:ptr(set + 8)
    if onlySet and si ~= onlySet then mjl = nil end
    for k = 0, 255 do
      local mroot = mjl and dat:ptr(mjl + k * 4)
      if not mroot then break end
      local clip = { set = onlySet and 1 or si + 1, k = k + 1, frames = 0, targets = {} }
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
            local mats = mobj and matsOf[mobj]
            if mats then
              local ao = dat:ptr(ma + 4)
              if ao then
                local tr = tracksOf(dat, ao, {})
                if #tr > 0 then
                  local mat = dat:ptr(mobj + 0x0C)
                  local rest = mat and { dat:u8(mat + 4) / 255, dat:u8(mat + 5) / 255, dat:u8(mat + 6) / 255, dat:f32(mat + 0x0C) } or { 1, 1, 1, 1 }
                  clip.targets[#clip.targets + 1] = { kind = Fmt.KIND_MOBJ, layer = 0, mats = mats, ending = dat:f32(ao + 4), flags = dat:u32(ao), rest = rest, tracks = tr }
                end
              end
              local ta, tg = dat:ptr(ma + 8), 0
              while ta and tg < 16 do
                tg = tg + 1
                local id = dat:u32(ta + 4)
                local t, tt = dat:ptr(mobj + 8), 0
                while t and tt < 8 and dat:u32(t + 8) ~= id do tt = tt + 1; t = dat:ptr(t + 4) end
                local ao2 = dat:ptr(ta + 8)
                if t and ao2 then
                  local tr = tracksOf(dat, ao2, {})
                  if #tr > 0 then
                    local imgs = {}
                    local tbl, n = dat:ptr(ta + 0x0C), dat:u16(ta + 0x14)
                    for q = 0, math.min(n, 256) - 1 do
                      local img = tbl and dat:ptr(tbl + q * 4)
                      imgs[#imgs + 1] = img and image(t, img) or 0
                    end
                    M.stats.images = M.stats.images + #imgs
                    clip.targets[#clip.targets + 1] = { kind = Fmt.KIND_TOBJ, layer = layerOf(dat, mobj, t), mats = mats, ending = dat:f32(ao2 + 4),
                      flags = dat:u32(ao2), images = imgs, tracks = tr,
                      rest = { math.max(1, dat:u8(t + 0x3C)), math.max(1, dat:u8(t + 0x3D)), dat:f32(t + 0x1C), dat:f32(t + 0x20), dat:f32(t + 0x28), dat:f32(t + 0x2C) } }
                  end
                end
                ta = dat:ptr(ta)
              end
            elseif dat:ptr(ma + 4) or dat:ptr(ma + 8) then
              M.stats.dropped = M.stats.dropped + 1 -- a material not drawn (hidden joint, another set's props)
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
      for _, t in ipairs(clip.targets) do if (t.ending or 0) > clip.frames then clip.frames = t.ending end end
      if #clip.targets > 0 then
        doc.clips[#doc.clips + 1] = clip
        M.stats.targets = M.stats.targets + #clip.targets
      end
    end
  end
  if #doc.clips == 0 then return nil end
  M.stats.models = M.stats.models + 1
  M.stats.clips = M.stats.clips + #doc.clips
  M.stats.shared = M.stats.shared + shared
  return doc
end

-- The .pkx header's eye clips (0x801DD5E8): 1-based clip numbers of the model's first set, or nil.
function M.pkxEyes(raw)
  if type(raw) ~= "string" or #raw < 0x40 then return nil end
  local function be32(o) local a, b, c, d = raw:byte(o + 1, o + 4); local v = ((a * 256 + b) * 256 + c) * 256 + d; return v >= 0x80000000 and v - 0x100000000 or v end
  local kind = be32(0x10)
  if kind >= 1 and kind <= 4 then return nil end
  local close, open, blink = be32(0x18), be32(0x1C), be32(0x20)
  local function c(v) return (v >= 0 and v < 64) and v + 1 or nil end
  if not (c(blink) or c(close) or c(open)) then return nil end
  return { blink = c(blink), close = c(close), open = c(open) }
end

-- A character model's (type 4) clip 1 is its blink when its material clip is a short loop
-- swapping a texture image (every one on the disc: 10 frames, images 0 -> 2 -> 0). The field
-- characters' blink driver is NOT read: models/MatAnim drives them with the battle models' rule.
function M.peopleEyes(doc)
  local c = doc and doc.clips[1]
  if not (c and c.set == 1 and c.k == 1 and c.frames > 0 and c.frames <= 16) then return nil end
  -- a person's blink: picture swaps only (a TV's news clips also colour their MObjs), opening
  -- and closing on the same picture
  local A = require("src.colosseum.HsdAnim")
  local found = false
  for _, t in ipairs(c.targets) do
    if t.kind ~= Fmt.KIND_TOBJ then return nil end
    if #(t.images or {}) > 1 and bit(t.flags or 0, 0x20000000) then
      for _, tr in ipairs(t.tracks) do
        if tr.type == Fmt.T.TIMG then
          local ok, keys = pcall(A.decodeKeys, tr.bytes, 0, #tr.bytes, tr.vfmt, tr.sfmt)
          if ok and #keys > 1 and keys[1][2] == keys[#keys][2] then found = true end
        end
      end
    end
  end
  return found and { blink = 1, people = true } or nil
end

-- ColosseumImport:_model's hook: write <id>.cman next to the .canm and note it in the record.
function M.model(imp, dat, res, id, rec, raw, fileType)
  local doc = M.collect(dat, res, function(tex) return imp:_texture(tex) end)
  if not doc then return false end
  local Import = require("src.colosseum.ColosseumImport")
  if fileType == 0x1E then doc.eyes = M.pkxEyes(raw)
  elseif fileType == 0x04 then doc.eyes = M.peopleEyes(doc) end
  rec.eyes = doc.eyes
  local bytes = Fmt.compress(Fmt.build(doc))
  rec.mat = Import.ANIM_DIR .. id .. ".cman"
  imp:_write(rec.mat, bytes)
  imp.stats.matModels = (imp.stats.matModels or 0) + 1
  imp.stats.matClips = (imp.stats.matClips or 0) + #doc.clips
  imp.stats.matBytes = (imp.stats.matBytes or 0) + #bytes
  return true
end

return M
