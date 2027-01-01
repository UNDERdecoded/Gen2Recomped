-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ (ROAD round 1): THE DISC'S OWN WATER on + geometry - a SHARED helper for every + water
-- (the open road's rivers, fords, rapids and oasis pools, hm/HmModels' SURF / DIVE pools, any room).
--
-- How the disc's water animates (read from the player's cache at run time; FROM CODE / DATA, not guessed):
--   * Phenac's pools and canals (M1_out material 3; 5, 6, 8, 9, 10 the same texture) and Agate's stream
--     (M3_out material 12; 4-8, 17-19) are ONE material each with TWO texture layers of the same 128 x 128
--     ripple texture: the base map (TEX0) and an extra TObj (the .cmdl GXL2 trailer: colour op MODULATE,
--     its own UV set TEX1, start offset -0.5 / +0.5). The material is translucent, alpha 128 (Phenac) /
--     178 (Agate), and its PE blend is ADDITIVE (Phenac: ONE + ONE; Agate: SRCALPHA + ONE): the two layers
--     multiplied make a moving interference pattern that is ADDED over the pool floor / stream bed drawn
--     under it. There is no environment (reflection) map and the render mode has no specular bit: the
--     "shine" of the disc's water IS that additive interference.
--   * The motion is the room's MATERIAL ANIMATION (.cman, MatAnimJoint of the room's model set): per
--     layer a TObj track pair TRAU / TRAV (texture translate), looping (AObj bit 29) over 299 frames;
--     Phenac: base 0 -> +2 / 0 -> +2, layer 2 -0.5 -> -2.5 / +0.5 -> +2.5 (the two layers cross);
--     Agate's stream: base 0 -> -3 / 0 -> -4 (faster, downstream), layer 2 the other way. Both floors
--     (3 Phenac, 36 Agate) are among the 15 floors whose material layer runs at 0.35 frames a tick
--     (models/RoomAnim, 0x801135C8) - 21 frames a second: one loop = 14.2 s.
-- This module builds + water meshes WITH that material (texture, colour, alpha, PE blend, the extra layer
-- and its ops, copied in memory from the disc room's .cmdl - BY REFERENCE, nothing stored) and attaches
-- the disc's own TObj tracks to them (models/MatAnim + render/gfx/GfxLayers play them exactly as they play
-- the disc room), at the source floor's rate. A rapids section plays the same tracks faster (`rate`,
-- RECONSTRUCTED: the disc has no rapids). Without the cache (tests) the builders return nil, why.

local M = {}
M.stats = { sources = 0, meshes = 0, animated = 0, failed = 0, hmWrapped = false }
M.OFF = false

-- named water looks: a disc room + material (by reference), the + geometry's tile size (u per texture tile)
M.SPECS = {
  pool = { room = "M1_out", mat = 3, tile = 24 },              -- Phenac's pools / canal (still water)
  river = { room = "M3_out", mat = 12, tile = 64 },            -- Agate's stream (flowing)
  rapids = { room = "M3_out", mat = 12, tile = 40, rate = 2.6, colour = { 255, 255, 255, 255 } }, -- the stream, faster
}

M._src = {}

local function roomRec(f, name)
  for _, r in ipairs(f and f.rooms or {}) do if r.name == name and r.archive == name and not r.plusRoom then return r end end
  for _, r in ipairs(f and f.rooms or {}) do if r.name == name and not r.plusRoom then return r end end
  return nil
end

-- the raw PE word Cmdl.build writes (0x100000 | colormap << 16 | dst << 8 | src << 4 | type, alphamap + 1 << 24)
function M.peWord(pe, alphamap)
  if not pe then return 0 end
  return 0x100000 + (pe.colormap or 0) * 0x10000 + (pe.dst or 0) * 0x100 + (pe.src or 0) * 0x10 + (pe.type or 0)
    + ((alphamap or -1) + 1) * 0x1000000
end

-- the disc material record of a spec (cached per cache object): base texture, colour, PE, the extra
-- layers (GXL2 trailer) and the material's animation targets (.cman). nil, why without a cache.
function M.source(f, spec)
  if type(spec) == "string" then spec = M.SPECS[spec] end
  if type(spec) ~= "table" then return nil, "no water spec" end
  local key = spec.room .. "#" .. spec.mat .. "@" .. tostring(f and f.cache)
  local c = M._src[key]
  if c ~= nil then return c or nil, c == false and "unavailable" or nil end
  M._src[key] = false
  local rec = roomRec(f, spec.room)
  if not (rec and rec.file and f.cache) then return nil, "room " .. tostring(spec.room) .. " not in the cache" end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local stored = f.cache:read(rec.file)
  local bytes = stored and Cmdl.decompress(stored)
  local m = bytes and Cmdl.parse(bytes)
  local mat = m and m.materials[spec.mat]
  if not (mat and mat.texture) then return nil, "material " .. spec.mat .. " of " .. spec.room end
  local src = { spec = spec, room = spec.room, mat = spec.mat, tex = m.textures[mat.texture + 1], diffuse = mat.diffuse,
    renderMode = mat.renderMode, pe = M.peWord(mat.pe, mat.alphamap), wrapS = mat.wrapS, wrapT = mat.wrapT, layers = nil }
  -- the extra TObj layers (render/gfx/GfxLayersImport's trailer) -> Cmdl.build's layer records
  local okL, tr = pcall(require("src.colosseum.render.gfx.GfxLayersImport").parse, bytes)
  local list = okL and tr and tr.entries[spec.mat]
  if list then
    local layers = { spec = list.spec, shininess = list.shininess, renderMode = list.renderMode }
    for k, Lr in ipairs(list) do
      layers[k] = { tex = { name = Lr.slot and m.textures[Lr.slot + 1] or src.tex, wrapS = Lr.wrapS, wrapT = Lr.wrapT,
          repeatS = Lr.uvScale[1], scaleS = 1, repeatT = Lr.uvScale[2], scaleT = 1, transS = Lr.trans[1], transT = Lr.trans[2] },
        flags = Lr.flags, src = Lr.src, id = Lr.id, blend = Lr.blend, tev = Lr.tev }
    end
    src.layers = layers
  end
  -- the material's animation targets (the room's .cman), one per (kind, layer)
  local MA = require("src.colosseum.models.MatAnim")
  local Fmt = require("src.colosseum.models.MatAnimFormat")
  local path = MA.pathFor(rec.file)
  local cs = path and f.cache:read(path)
  local doc = cs and Fmt.parse(Fmt.decompress(cs))
  if doc then
    local targets, frames, seen = {}, 0, {}
    for _, cl in ipairs(doc.clips) do
      for _, t in ipairs(cl.targets) do
        for _, mm in ipairs(t.mats) do
          local k = t.kind * 16 + (t.layer or 0)
          if mm == spec.mat and not seen[k] then
            seen[k] = true
            targets[#targets + 1] = t
            frames = math.max(frames, cl.frames or 0)
          end
        end
      end
    end
    src.doc, src.targets, src.frames = doc, targets, frames
  end
  -- the source floor's material clock (models/RoomAnim: 0.35 a tick in 15 floors, else 0.5)
  local RA = require("src.colosseum.models.RoomAnim")
  local okR, slow = pcall(RA.slowMat, RA.doc(f), rec.archive, rec.field and rec.field.rid)
  src.rate = RA.matRate(okR and slow or false)
  src.slow = okR and slow or false
  M._src[key] = src
  M.stats.sources = M.stats.sources + 1
  return src
end

-- a Cmdl.build mesh record for water triangles: verts = 12 numbers per vertex (x y z u v r g b a nx ny nz)
function M.meshRecord(src, verts)
  local rec = { verts = verts, diffuse = src.diffuse, renderMode = src.renderMode, cull = 0, translucent = true,
    texture = { name = src.tex, wrapS = 1, wrapT = 1 }, pe = src.pe }
  if src.layers and #src.layers > 0 then
    -- every extra layer reads the same UV pair as the base map here (slot k = layer k)
    local uvx = {}
    for i = 1, #verts, 12 do
      local u, v = verts[i + 3], verts[i + 4]
      uvx[#uvx + 1] = { u, v, u, v, u, v, u, v }
    end
    rec.uvx, rec.layers = uvx, src.layers
  end
  return rec
end

-- the disc's own tracks on material `matIndex` (1-based) of a CmdlMesh built with meshRecord
function M.animate(cm, src, matIndex, rateMul)
  if not (cm and src and src.doc and src.targets and #src.targets > 0) then return false end
  local MA = require("src.colosseum.models.MatAnim")
  local mats = type(matIndex) == "table" and matIndex or { matIndex or 1 }
  local targets = {}
  for _, t in ipairs(src.targets) do
    targets[#targets + 1] = { kind = t.kind, layer = t.layer, ending = t.ending, flags = t.flags, mats = mats, rest = t.rest,
      images = t.images, tracks = t.tracks }
  end
  local mini = { images = src.doc.images, bytes = src.doc.bytes, bySet = { [1] = { [1] = 1 } },
    clips = { { set = 1, k = 1, frames = src.frames, targets = targets } } }
  cm.matAnim = nil
  local ok = MA.attachDoc(cm, mini, nil)
  cm._maRate = src.rate * (rateMul or 1)
  if ok then M.stats.animated = M.stats.animated + 1 end
  return ok
end

-- build a CmdlMesh from parts { { verts, water = <spec name | spec> } | { verts, texture?, translucent? } };
-- water parts wear the disc's water and play its tracks. nil, why without the disc's water.
function M.build(f, parts)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local meshes, water = {}, {}
  for _, p in ipairs(parts) do
    if #p.verts > 0 then
      if p.water then
        local src, why = M.source(f, p.water)
        if not src then M.stats.failed = M.stats.failed + 1; return nil, why end
        meshes[#meshes + 1] = M.meshRecord(src, p.verts)
        water[#water + 1] = { index = #meshes, src = src, rate = (type(p.water) == "table" and p.water.rate) or (M.SPECS[p.water] or {}).rate or 1 }
      else
        meshes[#meshes + 1] = { verts = p.verts, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = p.translucent or nil, texture = p.texture }
      end
    end
  end
  if #meshes == 0 then return nil, "no geometry" end
  local bytes = Cmdl.build({ meshes = meshes }, function(t) return t and t.name or nil end)
  local CM = require("src.colosseum.render.CmdlMesh")
  local cm, err = CM.fromBytes(bytes, f.texCache)
  if not cm then return nil, err end
  for _, q in ipairs(cm.parts) do q.zBias = q.zBias or 3 * require("src.colosseum.plus.zfight.ZBias").UNIT end -- zfight1: a water surface laid over a floor at its own height wins the tie (plus/zfight/ZBias)
  -- Cmdl.build makes one material per record, in order: material k = record k. A mesh plays ONE material
  -- clock: the water parts of one build share it (one look per build; a second look needs its own build)
  local mats = {}
  for _, w in ipairs(water) do mats[#mats + 1] = w.index end
  if #water > 0 then M.animate(cm, water[1].src, mats, water[1].rate) end
  M.stats.meshes = M.stats.meshes + 1
  return cm
end

-- a flat water disc (radius r, at y, centred on 0, 0) as 12-number vertices; tile = u per texture tile
function M.discVerts(r, y, tile, colour, n)
  n, y, tile = n or 32, y or 0.8, tile or 24
  local c = colour or { 255, 255, 255, 255 }
  local v = {}
  local function put(x, z)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = x / tile, z / tile
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4] or 255
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  -- polish13: a SHAPED pool ({ r, signature }, polish/PolishWater) - round 12 passed the table on and the math threw,
  -- so the pcall fell back to round 8's still, darker skin (the shaped pools read darker / more patterned)
  if type(r) == "table" and M.SHAPED13 ~= false then
    local okW, PW = pcall(require, "src.colosseum.plus.polish.PolishWater")
    local def = okW and PW.REG and PW.REG[r[2]]
    if def then PW.fan(def, function(o, a, b) put(o[1], o[2]); put(b[1], b[2]); put(a[1], a[2]) end, n * 2); return v end
    r = r[1] or 24
  end
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    put(0, 0); put(math.sin(a0) * r, math.cos(a0) * r); put(math.sin(a1) * r, math.cos(a1) * r)
  end
  return v
end

-- ---- hm/HmModels' SURF / DIVE pools (COLOSSEUM+ r9's water): the disc's animated water ------------------
-- HmModels.skinnedWater (round 8) tiled Phenac's ripple texture over the pool as a STILL, plainly blended
-- layer. Wrapped (no edit of HmModels): the same colour disc + rim, and on top the disc's own water
-- material (two layers, additive) with its own tracks - the oasis water now moves as Phenac's does.
M.HM_COLOUR = { water = { 255, 255, 255, 255 }, deep = { 120, 160, 255, 255 } }
function M.hmWater(field, B, r, kind)
  local spec = M.SPECS.pool
  local PW = kind == "water" and require("src.colosseum.plus.water.PoolWater1")
  if PW and love and love.graphics and PW.shader() then -- water2: the colour disc and the bank only; the water over them is PoolWater1's (hm/HmGround.draw3d)
    local v0 = B.v
    local def = field and field.rec and field.rec.plusRoom
    if type(r) == "table" or (def and def.ground and def.ground.polish) then -- (a shaped shore: the round colour plate stuck out over the sand)
      v0 = {}; for i = 1, 36 do v0[i] = (i - 1) % 12 < 3 and 0 or B.v[i] end
    end
    local cm0 = M.build(field, { { verts = v0 } })
    if cm0 then cm0._pw = { r = r }; return cm0 end
  end
  local cm, why = M.build(field, {
    { verts = B.v },
    { verts = M.discVerts(r, 0.8, spec.tile, M.HM_COLOUR[kind] or M.HM_COLOUR.water), water = "pool" },
  })
  return cm, why
end

function M.installHm()
  local ok, HM = pcall(require, "src.colosseum.plus.hm.HmModels")
  if not ok or type(HM) ~= "table" or HM._discWater or type(HM.skinnedWater) ~= "function" then return false end
  HM._discWater = true
  local orig = HM.skinnedWater
  HM.skinnedWater = function(field, B, r, kind)
    if M.OFF then return orig(field, B, r, kind) end -- (comparison shots: round 8's still skin)
    local okW, cm = pcall(M.hmWater, field, B, r, kind)
    if okW and cm then M.stats.hmPools = (M.stats.hmPools or 0) + 1; return cm end
    M.stats.hmFallback = (M.stats.hmFallback or 0) + 1
    return orig(field, B, r, kind)
  end
  M.stats.hmWrapped = true
  return true
end

return M
