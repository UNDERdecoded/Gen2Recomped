-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TOBJ TEV / KONST COLOURS AT RUN TIME - THE ACCESSOR THE RENDERER READS (models round 4).
-- No love.* here. Data: <id>.ctev (models/TevImport); animated by models/MatAnim (TObj tracks 12-23,
-- the TObj anim callback start.dol 0x801BE85C: byte = (int)(255 * clamp(v, 0, 1))).
--
-- INTERFACE (agreed with GRAPHICS for its TEV/KONST pixel term; FORMATS "the .ctev file"):
--   TC.get(part)        -> the part's live TEV record or nil. Fields:
--       layer       0 the base map, 1 the environment map (the TObj the stage belongs to)
--       color, alpha  true when the colour / alpha stage is active (active & 0x40000000 / 0x80000000)
--       cop, aop    GX TEV op (0 ADD, 1 SUB)        cbias, abias, cscale, ascale, cclamp, aclamp: GX enums
--       cin, ain    { a, b, c, d } the HSD argument codes (0x80 KONST rgb, 0x81-0x84 KONST r/g/b/a
--                   splat, 0x85 TEV0 rgb, 0x86 TEV0 a, 0x87 TEV1 rgb, 0x88 TEV1 a; < 0x80 GX_CC_*:
--                   8 TEXC, 9 TEXA, 12 ONE, 13 HALF, 15 ZERO)
--       konst, tev0, tev1   { r, g, b, a } 0..1, current (animated) values
--       serial      bumps whenever a value changes (re-upload a uniform only then)
--   TC.term(part)       -> the colour stage reduced for a shader: out = d + lerp(A, B, C), where
--       A, B, D = { r, g, b } constants and cTexel = 1 (C = the texel colour), 2 (C = texel alpha) or
--       0 (C = the constant C); nil when the part has no active colour stage or an argument
--       this reduction does not cover (none on the disc). EVERY active desc on the disc is
--       A = TEV0, B = KONST, C = TEXC (one: C = ONE), D = ZERO, op ADD, scale 1, bias 0, clamp:
--       the texel colour becomes lerp(tev0, konst, texel) BEFORE the TObj's colour map
--       (modulate / blend / replace ... as now).
--   TC.layerOf(part, layer) -> the record of that layer (a part can hold one per layer)
-- The renderer reads these per draw; nothing here touches shaders.

local TI = require("src.colosseum.models.TevImport")

local TC = {}
TC.OFF = false
TC.stats = { models = 0, parts = 0, errors = 0 }

local floor = math.floor

function TC.pathFor(file)
  if type(file) ~= "string" then return nil end
  local p, n = file:gsub("/m/([^/]+)%.cmdl$", "/a/%1.ctev")
  return n == 1 and p or nil
end

local function u32be(s, o) local a, b, c, d = s:byte(o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end

-- 32 desc bytes -> record
function TC.record(bytes, layer)
  local b = { bytes:byte(1, 0x1C) }
  local function col(o) return { b[o + 1] / 255, b[o + 2] / 255, b[o + 3] / 255, b[o + 4] / 255 } end
  local active = u32be(bytes, 0x1C)
  local r = { layer = layer or 0, active = active, color = floor(active / 0x40000000) % 2 == 1, alpha = floor(active / 0x80000000) == 1,
    cop = b[1], aop = b[2], cbias = b[3], abias = b[4], cscale = b[5], ascale = b[6], cclamp = b[7], aclamp = b[8],
    cin = { b[9], b[10], b[11], b[12] }, ain = { b[13], b[14], b[15], b[16] },
    konst = col(0x10), tev0 = col(0x14), tev1 = col(0x18), serial = 0 }
  r.rest = { konst = { unpack(r.konst) }, tev0 = { unpack(r.tev0) }, tev1 = { unpack(r.tev1) } }
  return r
end

-- entries: TevImport.parse result; partOf[material] -> CmdlMesh part
function TC.attachEntries(cm, entries)
  local byFirst = {}
  for _, p in ipairs(cm.parts or {}) do byFirst[p.first] = p end
  local n = 0
  for _, e in ipairs(entries or {}) do
    local mat = cm.info and cm.info.materials and cm.info.materials[e.mat]
    local p = mat and byFirst[(mat.first or 0) + 1]
    if p then
      local r = TC.record(e.bytes, e.layer)
      p.tevLayers = p.tevLayers or {}
      p.tevLayers[e.layer] = r
      if e.layer == 0 or not p.tev then p.tev = r end
      n = n + 1
    end
  end
  if n > 0 then TC.stats.models = TC.stats.models + 1; TC.stats.parts = TC.stats.parts + n end
  cm.tevParts = n
  return n > 0
end

-- CmdlMesh.load (models/MatAnim's wrapper): the .ctev next to the model's .canm
function TC.attach(cm, cache, file)
  if TC.OFF or type(cm) ~= "table" or cm.tevParts ~= nil then return false end
  cm.tevParts = 0
  local path = TC.pathFor(file)
  local bytes = path and cache and cache.read and cache:read(path)
  if type(bytes) ~= "string" then return false end
  local entries = TI.parse(bytes)
  return entries and TC.attachEntries(cm, entries) or false
end

function TC.get(part) return part and part.tev or nil end
function TC.layerOf(part, layer) return part and part.tevLayers and part.tevLayers[layer or 0] or nil end

-- ---- animation (models/MatAnim, TObj tracks 12-23) ---------------------------------------------
local REG = { [0] = "konst", "tev0", "tev1" }
-- type 12..23 -> register, component; value v (the track's float) stored as the game does
function TC.track(rec, ty, v)
  if not rec or ty < 12 or ty > 23 then return end
  local k = ty - 12
  local reg = rec[REG[floor(k / 4)]]
  if v ~= v or v < 0 then v = 0 elseif v > 1 then v = 1 end
  local q = floor(255 * v) / 255 -- (int)(255 * v) into a u8, as 0x801BE85C
  local c = k % 4 + 1
  if reg[c] ~= q then reg[c] = q; rec.serial = rec.serial + 1 end
  rec._animated = true
end

function TC.restore(rec)
  if not (rec and rec._animated) then return end
  rec._animated = nil
  for _, name in ipairs({ "konst", "tev0", "tev1" }) do
    local cur, rest = rec[name], rec.rest[name]
    for i = 1, 4 do if cur[i] ~= rest[i] then cur[i] = rest[i]; rec.serial = rec.serial + 1 end end
  end
end

-- ---- the shader reduction -----------------------------------------------------------------------
local ZERO, ONE, HALF = { 0, 0, 0 }, { 1, 1, 1 }, { 0.5, 0.5, 0.5 }
local function arg(rec, code)
  if code == 0x80 then return rec.konst end
  if code >= 0x81 and code <= 0x84 then local v = rec.konst[code - 0x80]; return { v, v, v } end
  if code == 0x85 then return rec.tev0 end
  if code == 0x86 then local v = rec.tev0[4]; return { v, v, v } end
  if code == 0x87 then return rec.tev1 end
  if code == 0x88 then local v = rec.tev1[4]; return { v, v, v } end
  if code == 15 then return ZERO end
  if code == 12 then return ONE end
  if code == 13 then return HALF end
  return nil
end

function TC.term(part)
  local rec = part and part.tev
  if not (rec and rec.color) or TC.OFF then return nil end
  if rec._termSerial == rec.serial then return rec._term or nil end -- cached until a value changes
  rec._termSerial = rec.serial
  rec._term = false
  local a, b, d = arg(rec, rec.cin[1]), arg(rec, rec.cin[2]), arg(rec, rec.cin[4])
  if not (a and b and d) then return nil end
  local cc, cTexel, C = rec.cin[3], 0, nil
  if cc == 8 then cTexel = 1 elseif cc == 9 then cTexel = 2 else C = arg(rec, cc); if not C then return nil end end
  rec._term = { A = a, B = b, C = C, D = d, cTexel = cTexel, sub = rec.cop == 1, scale = rec.cscale, bias = rec.cbias, clamp = rec.cclamp, serial = rec.serial, layer = rec.layer }
  return rec._term
end

return TC
