-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ENHANCED TEXTURES (texture round 1): the game's own textures, from the
-- player's own disc (the import cache), turned into larger ones plus PBR
-- maps on the player's machine. Nothing is shipped: every file this writes
-- goes to the player's cache (or a folder they pick, TexEnhanceStore).
--
-- Per texture (TexEnhance.prep -> upscale -> TexEnhance.finish):
--  1. decode the cached texture (TexCodec: the DXT1 from CMPR, or RGBA8);
--     everything below runs in rgba16f canvases (no banding between passes);
--  2. pre-process: BLEED see-through texels' colour, DEBLOCK CMPR's 4x4
--     blocks, DEBAND by the format's quantisation step, DE-LIGHT (divide by
--     the wide edge-aware blur of the luminance, part way; lit surfaces more,
--     baked rooms / people less, effects / reflection maps not at all);
--  3. upscale: the built-in CNN (TexEnhanceNet) or the player's external
--     ESRGAN tool (TexEnhanceExternal); the alpha separately (bicubic,
--     cut-outs re-sharpened);
--  4. PBR maps from the upscaled albedo: height (multi-scale, edge-aware),
--     normal, AO, roughness from the material kind (metal / see-through /
--     matte, read from every cached model's materials) + metal;
--  5. PNGs + index into the store.
--
-- At run time (install): TexCache._load is wrapped (no file edit) so a cached
-- texture with an enhanced version loads the enhanced albedo (mipmaps; the
-- graphics settings' filtering / anisotropy still apply through Gfx's own
-- wrapper); its maps are a side table (TexEnhance.mapsFor(img)). The next-gen
-- shader variant (GfxShaders.variant) is wrapped and patched by text to read
-- them; parts bind them through a Mesh:setTexture wrapper. If a patch site is
-- missing the variant is left exactly as the graphics code made it.

local Store = require("src.colosseum.tex.TexEnhanceStore")
local function Caps() return require("src.colosseum.tex.TexCaps") end -- texture round 6

local TE = {}

TE.VERSION = 2 -- texture round 2: groove-aware maps (TexEnhanceBake), kind from room use
TE.MAX_SIDE = 2048    -- no enhanced texture side above this (4x on a 1024 texture = 2x)
TE.MIN_SIDE = 8       -- smaller textures are kept as they are
TE.RATE = 3.5e11      -- built-in net: multiply-adds per second (RTX 3060 measured ~4e11)
TE.PER_PX = 2.15e-7    -- seconds per output pixel for the passes, readbacks and PNG encoding (whole disc, RTX 3060; round-3 bake: 2x 568 s)
-- the external tool, seconds per 4x output pixel (realesrgan-ncnn-vulkan v0.2.5.0, RTX 3060)
TE.EXT_PER_PX = { ["realesrgan-x4plus"] = 1.3e-6, ["realesrgan-x4plus-anime"] = 4.3e-7, ["realesr-animevideov3"] = 1.6e-7 }
TE.BYTES_PER_PX = { a = 1.02, n = 0.75, m = 0.33, k = 0.17 } -- PNG bytes per ESTIMATED pixel (round-3 maps + material ids, whole disc at 2x: 1,442 MB; the ~8 % of textures kept as they are is folded in)
-- texture round 3: AUTO sends the textures the pre-pass calls stone (brick, paving,
-- rock) to the external tool, the rest to the built-in network. Share of the
-- source pixels that went that way on the whole USA disc (for the estimate).
TE.AUTO_EXT_SHARE = 0.62 -- the big room atlases are stone: 62 % of the source pixels (round-3 2x bake's classes)
TE.AUTO_MODEL = "realesrgan-x4plus"
TE.AUTO_CLASSES = { stone = true }

-- format -> quantisation step for DEBAND (0 = none)
TE.QSTEP = { I4 = 1 / 15, IA4 = 1 / 15, C4 = 1 / 20, C8 = 1 / 48, RGB565 = 1 / 31, RGB5A3 = 1 / 31, CMPR = 1 / 40,
  I8 = 0, IA8 = 0, RGBA8 = 0 }

-- ---- material kinds from the cached models (pure given parsed models) -------------------------
local WRAPS = { [0] = "clamp", [1] = "repeat", [2] = "mirroredrepeat" }

local function kindOf(kinds, h)
  local k = kinds[h]
  if not k then
    k = { uses = 0, baseUses = 0, fxUses = 0, base = false, env = false, sphere = false, fx = false, lit = false, char = false, metal = false,
      wrapS = "clamp", wrapT = "clamp" }
    kinds[h] = k
  end
  return k
end

local function wrapMerge(a, b)
  if a == "repeat" or b == "repeat" then return "repeat" end
  if a == "mirroredrepeat" or b == "mirroredrepeat" then return "mirroredrepeat" end
  return "clamp"
end

-- m: CmdlFormat.parse result
function TE.addModel(kinds, m)
  local skinned = m.skin ~= nil
  for _, mat in ipairs(m.materials or {}) do
    if mat.texture and m.textures[mat.texture + 1] then
      local k = kindOf(kinds, m.textures[mat.texture + 1])
      k.uses = k.uses + 1
      k.baseUses = k.baseUses + 1
      k.base = true
      k.wrapS = wrapMerge(k.wrapS, WRAPS[mat.wrapS] or "repeat")
      k.wrapT = wrapMerge(k.wrapT, WRAPS[mat.wrapT] or "repeat")
      if mat.sphere then k.sphere = true; k.metal = true end
      if mat.env then k.metal = true end
      local pe = mat.pe
      local blend = pe and pe.type == 1 and true or false
      -- an atlas a room also uses for one see-through part stays a surface:
      -- effect only when most of its uses are see-through / blended
      if mat.translucent or blend or (pe and pe.colormap == 2) then k.fxUses = k.fxUses + 1 end
      k.fx = k.fxUses * 2 > k.baseUses
      if math.floor((mat.renderMode or 0) / 4) % 2 == 1 then k.lit = true end
      if skinned then k.char = true end
    end
    if mat.env and m.textures[mat.env + 1] then
      local k = kindOf(kinds, m.textures[mat.env + 1])
      k.env = true
      k.uses = k.uses + 1
    end
  end
end

-- texture round 4: textures only the MATERIAL ANIMATION shows (the models agent's .cman: eye
-- blinks, face swaps; cache 43) take the kind of the texture they replace on that material, so a
-- blink frame is baked like the face it swaps with. doc: MatAnimFormat.parse result. The links are
-- applied after the use lists (TE.applyLinks).
function TE.addMatAnim(kinds, m, doc)
  local n = 0
  if type(doc) ~= "table" or type(doc.clips) ~= "table" or type(doc.images) ~= "table" then return 0 end
  kinds._links = kinds._links or {}
  for _, c in ipairs(doc.clips) do
    for _, t in ipairs(type(c.targets) == "table" and c.targets or {}) do
      if type(t.images) == "table" and #t.images > 0 then
        for _, mi in ipairs(type(t.mats) == "table" and t.mats or {}) do
          local mat = m.materials and m.materials[mi]
          local h0 = mat and mat.texture and m.textures[mat.texture + 1]
          if h0 then
            for _, ix in ipairs(t.images) do
              local h = doc.images[ix]
              if type(h) == "string" and h ~= h0 then kinds._links[#kinds._links + 1] = { h, h0 }; n = n + 1 end
            end
          end
        end
      end
    end
  end
  return n
end

-- copy the replaced texture's kind into each swap image that has no use of its own
function TE.applyLinks(kinds)
  local n = 0
  for _, l in ipairs(kinds._links or {}) do
    local h, h0 = l[1], l[2]
    local src = kinds[h0]
    if src and (not kinds[h] or (kinds[h].baseUses or 0) == 0) then
      local k = kindOf(kinds, h)
      for _, f in ipairs({ "base", "env", "sphere", "fx", "lit", "char", "metal", "wrapS", "wrapT", "room", "prop", "person", "mon" }) do
        if k[f] == nil or k[f] == false or k[f] == "clamp" or k[f] == 0 then k[f] = src[f] end
      end
      k.uses = math.max(k.uses or 0, 1)
      k.swapOf = h0
      n = n + 1
    end
  end
  kinds._links = nil
  return n
end

-- texture round 2: the KIND FROM USE. The import index lists which textures
-- each room (and its props), each person model and each Pokemon uses. A
-- texture a room or a prop uses is a surface even when a skinned prop (an
-- animated door, a flag) also uses it: round 1 tagged M1_out's brick atlas
-- "char" because one of the plaza's props is skinned.
local USE_LISTS = { rooms = "room", pokemon = "mon", models = "person", characters = "person" }
function TE.useClasses(kinds, index)
  local n = 0
  local function mark(list, cls)
    for _, h in ipairs(type(list) == "table" and list or {}) do
      if type(h) == "string" then
        local k = kindOf(kinds, h)
        k[cls] = (k[cls] or 0) + 1
        n = n + 1
      end
    end
  end
  for key, cls in pairs(USE_LISTS) do
    for _, rec in ipairs(type(index[key]) == "table" and index[key] or {}) do
      if type(rec) == "table" then
        local c = cls
        if key == "models" then c = (rec.type == 2 and "room") or (rec.type == 30 and "mon") or "person" end
        mark(rec.tex, c)
        for _, pr in ipairs(type(rec.props) == "table" and rec.props or {}) do
          if type(pr) == "table" then mark(pr.tex, "prop") end
        end
      end
    end
  end
  return n
end

-- the use of a texture: "room" | "prop" | "person" | "mon" | "none" (room use first)
function TE.useOf(k)
  if not k then return "none" end
  if (k.room or 0) > 0 then return "room" end
  if (k.prop or 0) > 0 then return "prop" end
  if (k.person or 0) > 0 then return "person" end
  if (k.mon or 0) > 0 then return "mon" end
  return "none"
end

-- every .cmdl the index names (a recursive walk of the index's strings)
function TE.modelFiles(index)
  local seen, out = {}, {}
  local guard = 0
  local function walk(t, depth)
    if depth > 8 then return end
    for _, v in pairs(t) do
      guard = guard + 1
      if guard > 2e6 then return end
      if type(v) == "string" then
        if v:match("^assets/generated/m/[%w_]+%.cmdl$") and not seen[v] then seen[v] = true; out[#out + 1] = v end
      elseif type(v) == "table" then
        walk(v, depth + 1)
      end
    end
  end
  walk(index, 0)
  table.sort(out)
  return out
end

-- ---- the plan for one texture (pure) ---------------------------------------------------------
-- rec: index.textures[hash] (w, h, f, k); k: kinds[hash] or nil; alpha: "opaque" | "cutout" | "smooth"
function TE.plan(rec, k, alpha, settings)
  settings = settings or Store.DEFAULTS
  local p = { w = rec.w, h = rec.h, fmt = rec.f, alpha = alpha or "opaque" }
  local side = math.max(rec.w or 0, rec.h or 0)
  if side < TE.MIN_SIDE then p.skip = "small"; return p end
  local scale = settings.scale == 4 and 4 or 2
  while scale > 1 and side * scale > TE.MAX_SIDE do scale = scale / 2 end
  if scale < 2 then p.skip = "large"; return p end
  p.scale = scale
  p.wrapS = k and k.wrapS or "clamp"
  p.wrapT = k and k.wrapT or "clamp"
  -- the material kind (round 2: a room's or prop's texture is never "char")
  local use = TE.useOf(k)
  p.use = use
  local surface = use == "room" or use == "prop"
  if k and k.env and not k.base then p.kind = "env"
  elseif k and k.fx then p.kind = "fx"
  elseif k and k.metal then p.kind = "metal"
  elseif k and (use == "person" or use == "mon" or (use == "none" and k.char)) then p.kind = "char"
  elseif k and k.lit then p.kind = "lit"
  elseif k then p.kind = "baked"
  else p.kind = "other" end
  -- a tiling see-through room surface may be water (decided by its colour in the bake)
  p.waterCandidate = p.kind == "fx" and surface and (p.wrapS ~= "clamp" or p.wrapT ~= "clamp") and p.alpha ~= "cutout"
  local DL = { lit = 0.6, baked = 0.35, char = 0.3, metal = 0.2, other = 0.3 }
  p.delight = settings.delight ~= false and (DL[p.kind] or 0) or 0
  if p.alpha == "smooth" then p.delight = 0 end
  p.deblock = rec.f == "CMPR"
  p.deband = TE.QSTEP[rec.f] or 0
  p.pbr = settings.pbr ~= false and p.kind ~= "env" and (p.kind ~= "fx" or p.waterCandidate)
  local R = { metal = 0.3, char = 0.6, lit = 0.65, baked = 0.75, other = 0.7 }
  p.rough = R[p.kind] or 0.7
  p.metal = p.kind == "metal" and 0.6 or 0
  p.mapScale = scale == 4 and 2 or scale -- the maps at 4x stay at 2x (disk, VRAM)
  p.edge = settings.edge == true -- texture round 4: TexEdge (per-region edge scaler + safety check)
  -- texture round 5: crisp edges + source-limited sharpen + one readback (TexEdge5), and the organic
  -- denoise-before-upscale + grain transfer (only with TEXTURE-AWARE on)
  p.crisp = p.edge and settings.crisp ~= false
  -- (not on characters: faces / bodies are drawn, not noisy, and the residual near a 1-texel eyebrow
  -- came back as a staircase)
  p.grain = p.crisp and settings.grain ~= false and p.kind ~= "char"
  return p
end

-- alpha statistics of RGBA8 bytes (string or pointer + n): "opaque" | "cutout" | "smooth", flat
function TE.alphaKind(get, n)
  local seeThrough, mid = 0, 0
  local r0, g0, b0 = get(0), get(1), get(2)
  local flat = true
  local step = math.max(1, math.floor(n / 65536))
  for i = 0, n - 1, step do
    local a = get(i * 4 + 3)
    if a < 250 then seeThrough = seeThrough + 1 end
    if a > 12 and a < 243 then mid = mid + 1 end
    if flat and (get(i * 4) ~= r0 or get(i * 4 + 1) ~= g0 or get(i * 4 + 2) ~= b0) then flat = false end
  end
  local samples = math.ceil(n / step)
  local kind = "opaque"
  if seeThrough > 0 then kind = (mid / samples > 0.15 and mid > seeThrough * 0.35) and "smooth" or "cutout" end
  return kind, flat
end

-- texture round 3: the pixels the per-pixel work scales with. The whole-disc
-- runs took 568 s at 2x and 540 s at 4x: the 4x albedo costs no more than the
-- 2x one (2x is the 4x result halved), so the albedo counts at its 2x size.
function TE.workPx(e) return (e.mapPx or 0) + (e.srcPx or 0) * 4 end

-- the estimate before starting (pure): textures, source / output pixels, bytes, seconds
function TE.estimate(textures, settings, opts)
  opts = opts or {}
  local macs = opts.macs or 619200
  local rate = opts.rate or TE.RATE
  local e = { count = 0, skipped = 0, srcPx = 0, outPx = 0, mapPx = 0, bytes = 0, seconds = 0 }
  for _, rec in pairs(textures or {}) do
    local p = TE.plan(rec, opts.kinds and opts.kinds[rec.hash], nil, settings)
    if p.skip then e.skipped = e.skipped + 1
    else
      local px = rec.w * rec.h
      e.count = e.count + 1
      e.srcPx = e.srcPx + px
      e.outPx = e.outPx + px * p.scale * p.scale
      if p.pbr then e.mapPx = e.mapPx + px * p.mapScale * p.mapScale end
    end
  end
  e.bytes = e.outPx * TE.BYTES_PER_PX.a + e.mapPx * (TE.BYTES_PER_PX.n + TE.BYTES_PER_PX.m + (TE.BYTES_PER_PX.k or 0))
  e.scale = (settings or {}).scale
  local q = (settings or {}).quality
  if q == "auto" and opts.hasTool ~= false and not ((settings or {}).edge == true and not TE.AUTO_EDGE_TOOL) then
    local share = opts.extShare or TE.AUTO_EXT_SHARE
    local per = opts.extPerPx or TE.EXT_PER_PX[TE.AUTO_MODEL] or 1.3e-6
    e.seconds = e.srcPx * share * 16 * per + e.srcPx * (1 - share) * macs / rate + TE.workPx(e) * TE.PER_PX
  elseif q == "external" then
    -- the tool always runs at 4x
    local per = opts.extPerPx or TE.EXT_PER_PX[(settings or {}).model or ""] or 5e-7
    e.seconds = e.srcPx * 16 * per + TE.workPx(e) * TE.PER_PX
  else
    -- the net always runs at 4x internally (2x = 4x halved)
    e.seconds = e.srcPx * macs / rate + TE.workPx(e) * TE.PER_PX
  end
  -- texture round 4: TEXTURE-AWARE's passes (ids + region at the original size, the edge scaler,
  -- back-projection, four safety comparisons, the mechanical pre-pass): whole disc 2x 943 s against
  -- 579 s estimated without it (the bytes came out the same: 1,436 MB)
  if (settings or {}).edge == true then e.seconds = e.seconds * TE.EDGE_TIME end
  return e
end
TE.EDGE_TIME = 1.63

-- ---- GPU passes ----------------------------------------------------------------------------------
local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local S = require("src.colosseum.tex.TexEnhanceShaders")
    local src = Caps().glsl3(S[name]) -- texture round 6: GLES = highp (TexCaps)
    local ok, made = pcall(love.graphics.newShader, src)
    if not ok then TE.lastError = name .. ": " .. tostring(made); print("TexEnhance shader " .. TE.lastError) end
    s = ok and made or false
    shaders[name] = s
  end
  return s or nil
end
TE.shader = shader

local function newCanvas(w, h, fmt, mips)
  -- texture round 6: dpiscale = 1 - a phone's highdpi window gave every canvas its DPI scale (TexCaps)
  local c = love.graphics.newCanvas(w, h, { format = fmt or "rgba16f", mipmaps = mips and "manual" or "none", dpiscale = 1 })
  c:setFilter("nearest", "nearest")
  return c
end

-- draw `src` into `dst` through shader `name` with uniforms (src stretched to dst)
local function pass(dst, name, src, sends, filter)
  local g = love.graphics
  local sh = name and shader(name)
  if name and not sh then error("shader " .. name .. " failed: " .. tostring(TE.lastError)) end
  g.push("all")
  g.reset()
  g.setCanvas(dst)
  g.setBlendMode("replace", "premultiplied")
  if sh then
    for k, v in pairs(sends or {}) do sh:send(k, v) end
    g.setShader(sh)
  end
  if filter then src:setFilter(filter, filter) end
  local sw, sh2 = src:getDimensions()
  local dw, dh = dst:getDimensions()
  g.draw(src, 0, 0, 0, dw / sw, dh / sh2)
  g.pop()
end
TE.pass = pass

-- decode the cached texture to RGBA8 ImageData (as TexCache does)
function TE.decode(cache, hash, rec)
  local Tex = require("src.colosseum.TexCodec")
  local dir = "assets/generated/t/"
  if rec.k == "dxt" then
    local s = cache:read(dir .. hash .. ".dds")
    if not s then return nil, "missing dds" end
    local info = Tex.ddsInfo(s)
    if not info then return nil, "bad dds" end
    local n = Tex.dxt1Size(info.w, info.h)
    local rgba = Tex.decodeDxt1(s:sub(129, 128 + n), info.w, info.h)
    return love.image.newImageData(info.w, info.h, "rgba8", rgba)
  end
  local s = cache:read(dir .. hash .. ".rgba")
  if not s then return nil, "missing rgba" end
  local data, w, h = Tex.unpackRgba(s, false)
  if not data then return nil, w end
  return love.image.newImageData(w, h, "rgba8", data)
end

function TE.analyze(id)
  local w, h = id:getDimensions()
  local ok, ffi = pcall(require, "ffi")
  local get
  if ok then
    local p = ffi.cast("const uint8_t*", id:getPointer())
    get = function(i) return p[i] end
  else
    local s = id:getString()
    get = function(i) return s:byte(i + 1) end
  end
  return TE.alphaKind(get, w * h)
end

-- the pre-processed source (rgba16f canvas, original size; rgb = the colour
-- the upscaler sees, the see-through texels filled from their neighbours)
function TE.prep(id, p)
  local w, h = id:getDimensions()
  local src = love.graphics.newImage(id)
  src:setFilter("nearest", "nearest")
  src:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
  local a, b = newCanvas(w, h), newCanvas(w, h)
  for _, c in ipairs({ a, b }) do c:setWrap(p.wrapS or "clamp", p.wrapT or "clamp") end
  pass(a, nil, src)
  local cur, nxt = a, b
  if p.alpha ~= "opaque" then
    for _ = 1, 6 do
      pass(nxt, "BLEED", cur, { size = { w, h } })
      cur, nxt = nxt, cur
    end
  end
  if p.deblock and w >= 8 and h >= 8 then
    pass(nxt, "DEBLOCK", cur, { size = { w, h }, dir = { 1, 0 }, strength = 1, thresh = 0.09 })
    cur, nxt = nxt, cur
    pass(nxt, "DEBLOCK", cur, { size = { w, h }, dir = { 0, 1 }, strength = 1, thresh = 0.09 })
    cur, nxt = nxt, cur
  end
  if (p.deband or 0) > 0 then
    pass(nxt, "DEBAND", cur, { size = { w, h }, q = p.deband })
    cur, nxt = nxt, cur
  end
  if (p.delight or 0) > 0 and math.min(w, h) >= 16 then
    local l1, l2 = newCanvas(w, h), newCanvas(w, h)
    for _, c in ipairs({ l1, l2 }) do c:setWrap(p.wrapS or "clamp", p.wrapT or "clamp") end
    pass(l1, "LOGLUM", cur)
    local stride = math.max(1, math.floor(math.min(w, h) / 40))
    pass(l2, "DELIGHT_BLUR", l1, { size = { w, h }, dir = { 1, 0 }, stride = stride, sigmaR = 0.6 })
    pass(l1, "DELIGHT_BLUR", l2, { size = { w, h }, dir = { 0, 1 }, stride = stride, sigmaR = 0.6 })
    -- the wider reference: the mid blur blurred again at 4x the stride (edge-aware too)
    local l3 = newCanvas(w, h)
    l3:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
    pass(l2, "DELIGHT_BLUR", l1, { size = { w, h }, dir = { 1, 0 }, stride = stride * 4, sigmaR = 0.6 })
    pass(l3, "DELIGHT_BLUR", l2, { size = { w, h }, dir = { 0, 1 }, stride = stride * 4, sigmaR = 0.6 })
    pass(nxt, "DELIGHT_APPLY", cur, { shade = l1, wide = l3, strength = p.delight })
    cur, nxt = nxt, cur
    l1:release(); l2:release(); l3:release()
  end
  nxt:release()
  cur:setWrap(p.wrapS or "clamp", p.wrapT or "clamp")
  return cur, src
end

-- texture round 4: the pre-process with DE-LIGHT cut to a quarter on mechanical textures (the
-- pre-pass class panel / metal / paint / matte): on flat-shaded panels the de-light's gain map
-- shows as grey blotches (the lab's panels in game), and their painted shading is design, not
-- baked light. Only with TEXTURE-AWARE on; returns pre, src like TE.prep.
TE.MECH_DELIGHT = 0.25
TE.MECH_CLASSES = { panel = true, metal = true, paint = true, matte = true }
function TE.prepAware(id, p)
  local pre, src = TE.prep(id, p)
  if p.edge and p.crisp then return TE.prepAware5(id, p, pre, src) end -- texture round 5
  if not p.edge or (p.delight or 0) <= 0 then return pre, src end
  local okC, cls = pcall(TE.preClass, pre, p)
  local okE, Edge = pcall(require, "src.colosseum.tex.TexEdge")
  if okC and not TE.MECH_CLASSES[cls] and okE then
    -- a room / prop texture that is mostly flat / two-colour is mechanical whatever its class
    local okS, hs, fs = pcall(Edge.regionShares, pre, p)
    if okS and Edge.mechanicalByShares(p, hs, fs) then cls = "shares" end
  end
  if okC and (TE.MECH_CLASSES[cls] or cls == "shares") then
    pre:release(); src:release()
    p.delight = p.delight * TE.MECH_DELIGHT
    p.delightCut = cls
    pre, src = TE.prep(id, p)
  end
  return pre, src
end

-- texture round 5: ONE bake run gives the class and the material ids (round 4 ran the bake twice:
-- the class here, the ids again in TexEdge), and the region shares are kept for TexEdge5 (p._ids,
-- p._shares; TexEdge5.release frees what is not used). When DE-LIGHT is cut and the source made
-- again, the ids are made again on the new source; the shares are kept (a quarter de-light barely
-- moves them - approximate).
function TE.prepAware5(id, p, pre, src)
  local okE, Edge = pcall(require, "src.colosseum.tex.TexEdge")
  if not okE then return pre, src end
  local okI, matid, cls = pcall(Edge.ids, pre, p)
  if not okI then matid, cls = nil, nil end
  local okS, hs, fs = pcall(Edge.regionShares, pre, p)
  if not okS then hs, fs = nil, nil end
  local cut = (p.delight or 0) > 0 and (TE.MECH_CLASSES[cls or ""] or (hs and Edge.mechanicalByShares(p, hs, fs)))
  if cut then
    if matid then matid:release() end
    pre:release(); src:release()
    p.delight = p.delight * TE.MECH_DELIGHT
    p.delightCut = TE.MECH_CLASSES[cls or ""] and cls or "shares"
    pre, src = TE.prep(id, p)
  else
    p._ids = { pre = pre, matid = matid, class = cls }
  end
  if hs then p._shares = { pre = pre, hard = hs, flat = fs } end
  return pre, src
end

-- rgb: the upscaled canvas (W x H, rgb in 0..1); src: the original image (alpha);
-- returns albedo ImageData (rgba8) + maps (ImageData) per p.pbr
function TE.finish(rgb, src, p, timing)
  local Net = require("src.colosseum.tex.TexEnhanceNet")
  local t0 = love.timer.getTime()
  -- texture round 4: texture-type-aware upscale + safety check against the pre-processed source (TexEdge)
  local edged
  if p._pre and p.edge ~= false then
    local okE, Edge = pcall(require, "src.colosseum.tex.TexEdge")
    if okE then
      local r, rep = Edge.refine(rgb, p._pre, p)
      p.edgeReport = rep
      if r then edged = r; rgb = r end
    else p.edgeReport = { error = tostring(Edge) } end
  end
  if p._e5 or p._ids then
    -- texture round 5: a mechanical source class steers the maps' class (TexEnhanceBake.classify)
    local cl = p._e5 and p._e5.class
    if cl and TE.MECH_CLASSES[cl] and (p.use == "room" or p.use == "prop" or p.use == "none") then p.classHint = cl end
    pcall(function() require("src.colosseum.tex.TexEdge5").release(p) end)
  end
  local W, H = rgb:getDimensions()
  local alphaC
  if p.alpha ~= "opaque" then
    alphaC = newCanvas(W, H)
    src:setFilter("nearest", "nearest")
    pass(alphaC, "ALPHA_UP", src, { srcSize = { p.w, p.h }, cutout = p.alpha == "cutout" and 1 or 0,
      edge = 0.5 / (p.scale or 2) })
  end
  local alb = newCanvas(W, H)
  local send = { hasAlpha = alphaC and 1 or 0 }
  if alphaC then send.alphaTex = alphaC end
  pass(alb, "COMBINE", rgb, send)
  -- texture round 3: a light budget yields before a large readback (the GPU catches up in the frame)
  if p.onPass and W * H > 512 * 512 then p.onPass() end
  local out = { albedo = Net.toImageData8(alb) }
  if p.onAlbedo then pcall(p.onAlbedo, out.albedo) end
  if alphaC then alphaC:release() end
  if edged then edged:release(); edged = nil end
  if p.pbr then
    -- round 2: groove-aware height, polarity vote, slope normal, cavity AO,
    -- per-material roughness / metal (TexEnhanceBake)
    local Bake = require("src.colosseum.tex.TexEnhanceBake")
    local m = Bake.maps(alb, p)
    out.info = m.info
    out.matid = m.matid -- texture round 3: per-texel material ids (TexMatId)
    if m.info.class == "none" then
      m.normal:release(); m.orm:release()
    else
      out.normal, out.orm = m.normal, m.orm
    end
  end
  alb:release()
  if timing then timing.finish = (timing.finish or 0) + love.timer.getTime() - t0 end
  return out
end

-- built-in: one texture end to end; returns out, timing
-- netOpts (texture round 2): tile (px), onTile (called between tiles; may yield)
function TE.enhanceOne(id, p, netOpts)
  local Net = require("src.colosseum.tex.TexEnhanceNet")
  local timing = {}
  local t0 = love.timer.getTime()
  local pre, src = TE.prepAware(id, p) -- texture round 4 (= TE.prep with TEXTURE-AWARE off)
  -- texture round 5: on noisy organic texels the network sees a denoised source (TexEdge5.denoise;
  -- the grain comes back after the safety check)
  local netIn
  if p.crisp and p.grain then
    local okD, d = pcall(function() return require("src.colosseum.tex.TexEdge5").denoise(pre, p) end)
    if okD then netIn = d else p.grainError = tostring(d) end
  end
  timing.prep = love.timer.getTime() - t0
  t0 = love.timer.getTime()
  local up, why = Net.upscale(netIn or pre, p.w, p.h, p.scale, netOpts)
  if not up then
    pcall(function() require("src.colosseum.tex.TexEdge5").release(p) end)
    pre:release(); src:release(); return nil, why
  end
  timing.net = love.timer.getTime() - t0
  p._pre = pre -- texture round 4: TexEdge compares with (and scales) the pre-processed source
  local out = TE.finish(up, src, p, timing)
  p._pre = nil
  pre:release(); up:release(); src:release()
  return out, timing
end

-- write the PNGs; returns the index entry
-- PNG encoding off the main thread: a small pool of LOVE threads (encode only;
-- the main thread writes, so both store backends keep working)
-- texture round 5: with a real path the thread also WRITES the file (the main thread spent ~9 ms
-- per file in io.write: a quarter of a whole run); a failed write sends the bytes back instead
local ENC_THREAD = [[
local inCh, outCh = ...
require("love.image")
require("love.data")
while true do
  local m = inCh:demand()
  if m == "quit" then return end
  local ok, s = pcall(function() return m.id:encode("png"):getString() end)
  local wrote = 0
  if ok and m.path and m.path ~= "" then
    local f = io.open(m.path, "wb")
    if f then
      local okW = f:write(s)
      f:close()
      if okW then wrote = #s end
    end
  end
  outCh:push({ key = m.key, rel = m.rel, data = (ok and wrote == 0) and s or "", wrote = wrote, err = (not ok) and tostring(s) or "" })
end
]]
local Enc = {}
Enc.__index = Enc
function TE.newEncoder(n)
  local self = setmetatable({ inCh = love.thread.newChannel(), outCh = love.thread.newChannel(), threads = {}, pending = 0, waiting = {}, nextKey = 0 }, Enc)
  for i = 1, n or 3 do
    local th = love.thread.newThread(ENC_THREAD)
    th:start(self.inCh, self.outCh)
    self.threads[i] = th
  end
  return self
end
-- id: ImageData (released here once encoded); done(bytes | nil, err) called from poll
function Enc:submit(rel, id, done, path)
  self.nextKey = self.nextKey + 1
  local key = self.nextKey
  self.waiting[key] = { id = id, done = done, rel = rel }
  self.pending = self.pending + 1
  self.inCh:push({ key = key, rel = rel, id = id, path = path })
end
-- write finished files through `backend`; returns the number still pending
function Enc:poll(backend)
  local guard = 0
  while true do
    guard = guard + 1
    if guard > 10000 then break end
    local m = self.outCh:pop()
    if not m then break end
    local w = self.waiting[m.key]
    self.waiting[m.key] = nil
    self.pending = self.pending - 1
    if w then
      pcall(w.id.release, w.id)
      if (m.wrote or 0) > 0 then w.done(m.wrote) -- texture round 5: written by the thread
      elseif m.err ~= "" or m.data == "" then w.done(nil, m.err)
      else
        local ok, err = backend:write(m.rel, m.data)
        if ok then w.done(#m.data) else w.done(nil, err) end
      end
    end
  end
  for _, th in ipairs(self.threads) do
    local e = th:getError()
    if e then self.error = e end
  end
  return self.pending
end
function Enc:stop()
  for _ = 1, #self.threads do self.inCh:push("quit") end
end

-- write the PNGs; returns the index entry. With `enc` the encoding runs in the
-- pool and onDone(entry | nil, err) is called from enc:poll once every file is written.
function TE.storeOne(backend, hash, out, p, timing, enc, onDone)
  local t0 = love.timer.getTime()
  local files = Store.files(hash)
  local e = { w = p.w, h = p.h, ow = out.albedo:getWidth(), oh = out.albedo:getHeight(), kind = p.kind,
    alpha = p.alpha, scale = p.scale, bytes = 0 }
  if out.normal then e.maps = true; e.mw, e.mh = out.normal:getDimensions() end
  if out.info then
    e.pol, e.class, e.use = out.info.pol, out.info.class, p.use
    local st = out.info.stats or {}
    local function r4(v) return math.floor((v or 0) * 10000 + 0.5) / 10000 end
    e.st = { w = r4(st.w), b = r4(st.b), sat = r4(st.sat), range = r4(st.range), blue = r4(st.blue), grey = r4(st.grey) }
    e.mix = out.info.mix
  end
  if out.matid then e.mat = true; e.kw, e.kh = out.matid:getDimensions() end
  e.up = out.up or p.up -- texture round 3 (AUTO): "ext" | "net"
  if p.edgeReport then e.e4 = TE.edgeEntry(p.edgeReport) end -- texture round 4: the safety check's numbers
  if p.delightCut then e.dlCut = p.delightCut end -- texture round 4: DE-LIGHT cut on a mechanical texture
  local function ms(encode)
    if timing then
      timing.encode = encode
      e.ms = math.floor(((timing.prep or 0) + (timing.net or 0) + (timing.ext or 0) + (timing.finish or 0) + encode) * 1000 + 0.5)
    end
  end
  local parts = { { files.a, out.albedo } }
  if out.normal then parts[2] = { files.n, out.normal }; parts[3] = { files.m, out.orm } end
  if out.matid then parts[#parts + 1] = { files.k, out.matid } end
  if enc then
    local left, failed = #parts, nil
    ms(0)
    -- texture round 5: a store on a real folder lets the encoder thread write the file
    local direct = backend.path and (backend.kind == "folder" or (backend.cache and backend.cache.root)) and TE.THREAD_WRITES
    if direct and not TE._dirsMade then
      TE._dirsMade = {}
    end
    for _, pt in ipairs(parts) do
      local path = direct and backend:path(pt[1]) or nil
      if path then
        local dir = path:match("^(.*)[/\\][^/\\]+$")
        if dir and not TE._dirsMade[dir] then
          -- the first file of a folder is written here (it makes the folders); the rest by the thread
          TE._dirsMade[dir] = true
          path = nil
        end
      end
      enc:submit(pt[1], pt[2], function(bytes, err)
        if bytes then e.bytes = e.bytes + bytes else failed = err or "encode failed" end
        left = left - 1
        if left == 0 then onDone(not failed and e or nil, failed) end
      end, path)
    end
    return e
  end
  for _, pt in ipairs(parts) do
    local s = pt[2]:encode("png"):getString()
    local ok, err = backend:write(pt[1], s)
    if not ok then error("write " .. pt[1] .. ": " .. tostring(err)) end
    e.bytes = e.bytes + #s
  end
  ms(love.timer.getTime() - t0)
  return e
end

TE.THREAD_WRITES = true

-- texture round 4: the index entry's summary of TexEdge's report (pure)
function TE.edgeEntry(rep)
  if type(rep) ~= "table" then return nil end
  if rep.error then return { err = tostring(rep.error):sub(1, 120) } end
  local function r2(v) return math.floor((v or 0) * 100 + 0.5) / 100 end
  local function r3(v) return math.floor((v or 0) * 1000 + 0.5) / 1000 end
  local function m(x) return x and { p = r2(x.psnr), s = r3(x.ssim), d = r3(x.disp) } or nil end
  return { fb = rep.fallback, mech = rep.mech or nil, hs = r3(rep.hardShare), fs = r3(rep.flatShare), w = r3(rep.edgeShare), pr = r3(rep.prior), mk = r3(rep.masked), inv = r3(rep.invented),
    nmk = r3(rep.netMasked), ninv = r3(rep.netInvented), cls = rep.class,
    bic = m(rep.bicubic), net = m(rep.net), nbp = m(rep.netbp), edge = m(rep.edge), fin = m(rep.final),
    v = rep.v, gr = rep.grain and r3(rep.grain) or nil, bl = rep.v and m(rep.blend) or nil } -- texture round 5: version, grain share, the sharpened blend
end

function TE.ensureDetail(backend)
  if backend:read(Store.DIR .. "detail.png") then return true end
  local c = love.graphics.newCanvas(256, 256, { format = "rgba8", dpiscale = 1 })
  local dummy = newCanvas(1, 1)
  pass(c, "DETAIL", dummy, { period = 256 })
  local s = c:newImageData():encode("png"):getString()
  c:release(); dummy:release()
  return backend:write(Store.DIR .. "detail.png", s)
end

-- ---- the work budget (texture round 2) -------------------------------------------------------------
-- FULL: 192 px tiles, the chosen scale, 40 ms steps. LIGHT (phones by default,
-- or chosen): 96 px tiles (a quarter of the activation memory), 2x only, a
-- yield between tiles and short steps so the game / launcher keeps its frame
-- rate; the job can be paused. Approximate per-class times: TE.phoneEstimate.
TE.BUDGETS = {
  full = { tile = 192, maxScale = 4, step = 0.04, encoders = 3, moreEncoders = true, yieldTiles = false },
  light = { tile = 96, maxScale = 2, step = 0.012, encoders = 1, yieldTiles = true, yieldLayers = true, macsPerFrame = 1.5e9 },
}
function TE.budgetName(settings, osName)
  local b = (settings or {}).budget or "auto"
  if b == "full" or b == "light" then return b end
  osName = osName or (love and love.system and love.system.getOS()) or ""
  return (osName == "Android" or osName == "iOS" or osName == "NX") and "light" or "full" -- texture round 7: the Switch too
end
function TE.budget(settings, osName) return TE.BUDGETS[TE.budgetName(settings, osName)] end
-- texture round 5: PNG encoding was a bottleneck of whole runs (the job waited on the 3 encoder
-- threads ~10 % of the time): FULL uses up to 6, leaving two cores to the game and the driver
function TE.encoderCount(budget, cores)
  local base = (budget and budget.encoders) or 3
  if not (budget and budget.moreEncoders) then return base end
  cores = cores or (love and love.system and love.system.getProcessorCount and love.system.getProcessorCount()) or 4
  return math.max(base, math.min(6, cores - 2))
end

-- texture round 3: the settings a run will really use (the budget caps the
-- scale: LIGHT = 2x). The screen's estimate, the low-space check and the job
-- all read this, so a size shown is always the size of the run START makes.
function TE.effectiveSettings(settings, osName)
  settings = settings or Store.settings()
  local b = TE.budget(settings, osName)
  local s2 = {}
  for k, v in pairs(settings) do s2[k] = v end
  if (s2.scale or 2) > b.maxScale then s2.scale = b.maxScale end
  return s2
end

-- the store method a run writes (pure)
function TE.methodOf(settings)
  local q = settings and settings.quality
  -- texture round 4: "+e4" = the texture-type-aware upscale + safety check (TexEdge); a store without it is rebuilt
  local e4 = (settings and settings.edge == true) and "+e4" or ""
  -- texture round 5: "+e5" = crisp edges / sharpen (and "g" = the organic grain path)
  if e4 ~= "" and settings.crisp ~= false then e4 = "+e5" .. (settings.grain ~= false and "g" or "") end
  if q == "external" then return "external:" .. tostring(settings.model) .. e4 end
  if q == "auto" then return "auto:" .. TE.AUTO_MODEL .. e4 end
  return "builtin" .. e4
end

-- texture round 3: start building the network early (a thread for the CPU
-- part; the GPU uploads one step a frame from TE.tick), so the first preview
-- texture does not stall a frame
-- The first preview texture of round 2 stalled ~0.9 - 1.6 s: the weights (now
-- ~0.05 s in a thread) and about 20 shader compiles (pre-process, bake,
-- material ids) on first use. Both are queued here and done one piece a frame.
TE.WARM_SHADERS = { "BLEED", "DEBLOCK", "DEBAND", "LOGLUM", "DELIGHT_BLUR", "DELIGHT_APPLY", "ALPHA_UP", "COMBINE" }
TE.BAKE_SHADERS = { "BLUM", "DE", "CO", "GROOVE", "LINE3", "STATS1", "STATS2", "HEIGHT", "BLUR", "NORMAL", "ORM" }
function TE.prewarm()
  if TE.warmQueue then return true end
  local okN, Net = pcall(require, "src.colosseum.tex.TexEnhanceNet")
  if okN and Net.prewarm then pcall(Net.prewarm) end
  local q = {}
  for _, n in ipairs(TE.WARM_SHADERS) do q[#q + 1] = function() shader(n) end end
  for _, n in ipairs(TE.BAKE_SHADERS) do q[#q + 1] = function() require("src.colosseum.tex.TexEnhanceBake").shader(n) end end
  q[#q + 1] = function() require("src.colosseum.tex.TexMatId").shader() end
  for _, n in ipairs({ "EDGE_UP", "REGION", "PRIOR", "BLEND", "DOWN", "CMP", "MASK", "SAFEMIX", "RESID", "BACKPROJ" }) do -- texture round 4
    q[#q + 1] = function() require("src.colosseum.tex.TexEdge").shader(n) end
  end
  for _, n in ipairs({ "EDGE_UP5", "REGION5", "BLEND5", "SHARPEN", "DENOISE", "GRAIN", "RESID5", "STAT" }) do -- texture round 5
    q[#q + 1] = function() require("src.colosseum.tex.TexEdge5").shader(n) end
  end
  TE.warmQueue = q
  TE.warming = true
  TE.warmStats = { t0 = love.timer.getTime(), maxMs = 0 }
  return true
end

-- one piece of the prewarm; returns true when all is ready (or nothing to do)
function TE.warmStep()
  if not TE.warming then return true end
  local t0 = love.timer.getTime()
  local okN, Net = pcall(require, "src.colosseum.tex.TexEnhanceNet")
  if okN and Net.warming and Net.warming() then
    pcall(Net.initStep)
  elseif TE.warmQueue and #TE.warmQueue > 0 then
    local f = table.remove(TE.warmQueue, 1)
    pcall(f)
  else
    TE.warming = false
    if TE.warmStats then TE.warmStats.ready = love.timer.getTime() - TE.warmStats.t0 end
  end
  if TE.warmStats then TE.warmStats.maxMs = math.max(TE.warmStats.maxMs, (love.timer.getTime() - t0) * 1000) end
  return not TE.warming
end

-- GPU classes for the estimate on phones (approximate: the network's rate
-- scaled by FP32 throughput, at the efficiency measured on the RTX 3060 /
-- the desktop GLES 3 context; no phone was measured)
TE.GPU_CLASSES = {
  { id = "desktop", label = "DESKTOP (RTX 3060 CLASS)", tflops = 12.7, cpu = 1 },
  { id = "phone_high", label = "PHONE, HIGH END (ADRENO 740 / MALI-G715 CLASS)", tflops = 2.0, cpu = 1.7 },
  { id = "phone_mid", label = "PHONE, MID RANGE (ADRENO 642 / MALI-G68 CLASS)", tflops = 0.7, cpu = 3 },
  { id = "phone_low", label = "PHONE, LOW END (ADRENO 610 / MALI-G52 CLASS)", tflops = 0.2, cpu = 6 },
}
-- texture round 3 refinements (still no phone measured; the device runs LIGHT):
--   * the network at LIGHT's 96 px tiles runs at 0.75 of its 192 px rate
--     (measured here: 3.4e11 vs 4.6e11 multiply-adds a second);
--   * LIGHT's yields cost 1.6x on the whole (round 2: 24.9 s LIGHT vs 15.7 s FULL
--     for the 116 spot textures on the same GPU);
--   * the CPU side (readbacks, PNG encoding) scales by a per-class factor
--     (single-core speed against this desktop: 1.7 / 3 / 6) instead of round 2's flat 4.
TE.LIGHT_TILE_EFF = 0.75
TE.LIGHT_OVERHEAD = 1.6
function TE.classEstimate(textures, settings, opts)
  opts = opts or {}
  local out = {}
  for _, c in ipairs(TE.GPU_CLASSES) do
    local phone = c.id ~= "desktop"
    local s2 = settings
    if phone then s2 = TE.effectiveSettings(settings, "Android") end
    local rate = TE.RATE * c.tflops / 12.7 * (phone and TE.LIGHT_TILE_EFF or 1)
    local e = TE.estimate(textures, s2, { kinds = opts.kinds, rate = rate, hasTool = not phone and opts.hasTool })
    if phone then
      local cpu = TE.workPx(e) * TE.PER_PX
      e.seconds = (e.seconds + cpu * (c.cpu - 1)) * TE.LIGHT_OVERHEAD
    end
    out[#out + 1] = { id = c.id, label = c.label, seconds = e.seconds, count = e.count, bytes = e.bytes }
  end
  return out
end

-- the textures one room uses (the room, its props, the people and Pokemon
-- loaded with it): the hashes TexCache has loaded (texture round 2 preview)
function TE.modelFilesFor(index, only)
  local out, seen = {}, {}
  local function scan(rec)
    if type(rec) ~= "table" or type(rec.file) ~= "string" or seen[rec.file] then return end
    for _, h in ipairs(type(rec.tex) == "table" and rec.tex or {}) do
      if only[h] then seen[rec.file] = true; out[#out + 1] = rec.file; return end
    end
  end
  for _, key in ipairs({ "rooms", "models", "pokemon" }) do
    for _, rec in ipairs(type(index[key]) == "table" and index[key] or {}) do
      scan(rec)
      for _, pr in ipairs(type(rec) == "table" and type(rec.props) == "table" and rec.props or {}) do scan(pr) end
    end
  end
  table.sort(out)
  return out
end

-- ---- the batch job --------------------------------------------------------------------------------
-- opts: cache (ColosseumCache), index (the import index), backend, settings, external (TexEnhanceExternal runner or nil),
--       only (list of hashes, for tests / harnesses), log (fn)
local Job = {}
Job.__index = Job

function TE.newJob(opts)
  local self = setmetatable({ opts = opts, state = "scan", done = 0, total = 0, skipped = 0, failed = 0,
    bytes = 0, startedAt = love.timer.getTime(), times = {}, log = opts.log or function() end, cancelled = false }, Job)
  self.co = coroutine.create(function() return self:run() end)
  return self
end

function Job:cancel() self.cancelled = true; self.paused = false end
function Job:pause(on) self.paused = on and true or false end

-- run for about `budget` seconds; returns the state
function Job:step(budget)
  if self.state == "done" or self.state == "cancelled" or self.state == "error" then return self.state end
  if self.paused then return self.state end
  self.deadline = love.timer.getTime() + (budget or 0.05)
  local guard = 0
  while coroutine.status(self.co) ~= "dead" and love.timer.getTime() < self.deadline do
    guard = guard + 1
    if guard > 100000 then self.log("tex job: step guard hit"); break end
    local ok, err = coroutine.resume(self.co)
    -- texture round 3: a yield that asked for a frame boundary ends this step
    -- (round 2's tile / pass yields were resumed at once while the CPU step
    -- time lasted, so a frame still carried several tiles of GPU work)
    if self.frameYield then self.frameYield = false; if ok then break end end
    if not ok then
      self.state, self.error = "error", tostring(err)
      self.log("tex job error: " .. tostring(err) .. "\n" .. debug.traceback(self.co))
      break
    end
  end
  if coroutine.status(self.co) == "dead" and self.state ~= "error" then
    self.state = self.cancelled and "cancelled" or "done"
  end
  return self.state
end

function Job:yield()
  if love.timer.getTime() >= (self.deadline or 0) then coroutine.yield() end
end

function Job:run()
  local o = self.opts
  local settings = o.settings or Store.settings()
  local backend = o.backend
  local budget = o.budget or TE.budget(settings)
  self.budget = budget
  settings = TE.effectiveSettings(settings)
  local method = TE.methodOf(settings)
  -- a preview keeps the store's own scale / method (it never replaces a store)
  if o.keepIndex then
    local cur = backend:index()
    if cur then
      local s2 = {}
      for k, v in pairs(settings) do s2[k] = v end
      s2.scale = cur.scale
      settings = s2
      method = cur.method
      if method ~= "builtin" then
        -- a preview runs the built-in network: it adds to an external / auto store only at its scale
        s2.quality = "builtin"
      end
    end
  end
  self.settings = settings
  -- 1. the material kinds (a preview reads only the models that use its textures)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local kinds = {}
  local files = o.only and o.modelsForOnly ~= false and TE.modelFilesFor(o.index, o.only) or TE.modelFiles(o.index)
  self.state, self.total = "scan", #files
  for i, f in ipairs(files) do
    if self.cancelled then return end
    local stored = o.cache:read(f)
    local bytes = stored and Cmdl.decompress(stored)
    local m = bytes and Cmdl.parse(bytes)
    if m then
      TE.addModel(kinds, m)
      -- texture round 4: the material animation's swap images (eye blinks, face swaps)
      local okA, MA = pcall(require, "src.colosseum.models.MatAnim")
      local okF, Fmt = pcall(require, "src.colosseum.models.MatAnimFormat")
      local ap = okA and okF and MA.pathFor and MA.pathFor(f)
      local st = ap and o.cache:read(ap)
      if type(st) == "string" then
        local okP, doc = pcall(function() local b = Fmt.decompress(st); return b and Fmt.parse(b) end)
        if okP and doc then pcall(TE.addMatAnim, kinds, m, doc) end
      end
    end
    self.done = i
    self:yield()
  end
  TE.useClasses(kinds, o.index)
  self.swapLinks = TE.applyLinks(kinds) -- texture round 4
  self.kinds = kinds
  -- 2. the list
  local idx = backend:index()
  if not idx or idx.scale ~= settings.scale or idx.method ~= method or o.fresh then
    -- a different scale / method, or an older store version (round 1): replaced
    if idx or backend:rawIndex() then backend:removeAll() end
    idx = Store.emptyIndex(settings.scale, method)
  end
  local list = {}
  for hash, rec in pairs(o.index.textures or {}) do
    -- texture round 6: an entry of the wrong size (the old phone bug) is made again
    if (not o.only or o.only[hash]) and not Caps().entryOk(idx.entries[hash]) then list[#list + 1] = hash end
  end
  table.sort(list)
  if (settings.quality == "external" or settings.quality == "auto") and o.external then
    -- texture round 3: the tool runs once per input size; same sizes together = fewer runs
    local T = o.index.textures
    table.sort(list, function(a, b)
      local ra, rb = T[a] or {}, T[b] or {}
      if (ra.w or 0) ~= (rb.w or 0) then return (ra.w or 0) < (rb.w or 0) end
      if (ra.h or 0) ~= (rb.h or 0) then return (ra.h or 0) < (rb.h or 0) end
      return a < b
    end)
  end
  if o.limit then while #list > o.limit do table.remove(list) end end
  self.state, self.total, self.done = "enhance", #list, 0
  if settings.detail ~= false then pcall(TE.ensureDetail, backend) end
  local sinceSave = 0
  local enc = TE.newEncoder(o.encoders or TE.encoderCount(budget))
  local netOpts = { tile = o.tile or budget.tile }
  -- texture round 3: the network is built by the prewarm (thread + one GPU
  -- step a frame) instead of stalling the first texture's frame
  if settings.quality ~= "external" then
    local okN, Net = pcall(require, "src.colosseum.tex.TexEnhanceNet")
    if okN and Net.initStep then
      self.preparing = true
      local t0 = love.timer.getTime()
      local guard = 0
      if not TE.warming then TE.prewarm() end
      while true do
        if TE.warmStep() then break end -- ready (a failed piece is built inline on first use)
        guard = guard + 1
        if guard > 100000 or love.timer.getTime() - t0 > 120 then self.log("tex job: gave up waiting for the network prewarm"); break end
        self.frameYield = true -- one prewarm piece a frame
        coroutine.yield()
      end
      self.preparing = false
      self.prepareSeconds = love.timer.getTime() - t0
    end
  end
  -- texture round 6: one invented texture through this very path first; a device whose result is
  -- wrong (black, wrong size, broken maps) gets ENHANCED TEXTURES switched off, originals kept
  if settings.quality ~= "external" and not o.skipSelfTest then
    local C = Caps()
    local okT, why, m = C.selfTest(settings, { tile = o.tile or budget.tile })
    self.selfTest = { ok = okT, why = why, seconds = m and m.seconds }
    if not okT then
      why = C.markUnsupported(why)
      self.unsupported = why
      self.state, self.error = "error", "NOT AVAILABLE ON THIS DEVICE: " .. why .. ". THE ORIGINAL TEXTURES STAY."
      self.log("tex job: self-test failed: " .. why)
      enc:stop()
      return
    end
    C.clearUnsupported()
  end
  if budget.yieldLayers then
    -- a light budget also yields between the network's layers. The CPU time
    -- says nothing about the GPU (issuing a layer takes microseconds), so the
    -- work per frame is counted in multiply-adds and the allowance ADAPTS to
    -- the frame time: halved after a frame over 50 ms, raised by a quarter
    -- under 25 ms (from 1.5e9: about 4 ms on an RTX 3060, the same frame
    -- share on any GPU once it has settled)
    self.macBudget = budget.macsPerFrame or 1.5e9
    local spent = 0
    netOpts.onLayer = function(_, _, macs)
      if self.cancelled then return "cancel" end
      spent = spent + (macs or 0)
      if spent >= self.macBudget or love.timer.getTime() >= (self.deadline or 0) then
        spent = 0
        self.frameYield = true
        local dt = love.timer.getDelta()
        if dt > 0.05 then self.macBudget = math.max(1e8, self.macBudget * 0.5)
        elseif dt < 0.025 then self.macBudget = math.min(4e10, self.macBudget * 1.25) end
        coroutine.yield()
        local g = 0
        while self.paused do
          g = g + 1
          if g > 1e7 then self.log("tex job: pause guard hit, resuming"); break end
          coroutine.yield()
        end
      end
    end
  end
  if budget.yieldTiles then
    netOpts.onTile = function()
      if self.cancelled then return "cancel" end
      self.frameYield = true
      coroutine.yield()
      local g = 0
      while self.paused do
        g = g + 1
        if g > 1e7 then self.log("tex job: pause guard hit, resuming"); break end
        coroutine.yield()
      end
    end
  end
  self.encoder = enc
  local function save() enc:poll(backend); backend:saveIndex(idx); sinceSave = 0 end
  -- 3. per texture
  local ext = (settings.quality == "external" or settings.quality == "auto") and o.external or nil
  local auto = settings.quality == "auto"
  self.routed = { ext = 0, net = 0 }
  local batch = {}
  local function flushExternal()
    if #batch == 0 then return end
    local runSettings = settings
    if auto then
      runSettings = {}
      for k, v in pairs(settings) do runSettings[k] = v end
      runSettings.model = TE.AUTO_MODEL
    end
    local results = ext:run(batch, runSettings, function() self:yield(); return self.cancelled end)
    for _, b in ipairs(batch) do
      local r = results[b.hash]
      if r and r.canvas then
        local timing = { prep = b.prepTime, ext = r.seconds }
        b.plan._pre = b.pre -- texture round 4: TexEdge
        local okF, out = pcall(TE.finish, r.canvas, b.src, b.plan, timing)
        b.plan._pre = nil
        if okF and out then
          local hash = b.hash
          local okS, e = pcall(TE.storeOne, backend, hash, out, b.plan, timing, enc, function(entry, err)
            if entry then idx.entries[hash] = entry; self.bytes = self.bytes + entry.bytes
            else self.failed = self.failed + 1; self.log("store " .. hash .. ": " .. tostring(err)) end
          end)
          if b.plan.up then self.routed.ext = self.routed.ext + 1 end
          if okS then self.times[#self.times + 1] = { hash, e.ms, b.plan.w, b.plan.h }
          else self.failed = self.failed + 1; self.log("store " .. hash .. ": " .. tostring(e)) end
          enc:poll(backend)
        else self.failed = self.failed + 1; self.log("finish " .. b.hash .. ": " .. tostring(out)) end
        r.canvas:release()
      else
        self.failed = self.failed + 1
        self.log("external " .. b.hash .. ": " .. tostring(r and r.error or "no result"))
      end
      b.pre:release(); b.src:release()
      self.done = self.done + 1
    end
    batch = {}
    save()
  end
  for _, hash in ipairs(list) do
    if self.cancelled then break end
    local rec = o.index.textures[hash]
    local okD, id = pcall(TE.decode, o.cache, hash, rec)
    if okD and id then
      local alpha, flat = TE.analyze(id)
      local p = TE.plan({ w = id:getWidth(), h = id:getHeight(), f = rec.f }, kinds[hash], alpha, settings)
      p.hash = hash -- texture round 4: names TexEdge's debug output (harnesses)
      if flat then p.skip = "flat" end
      if p.skip then
        self.skipped = self.skipped + 1
        self.done = self.done + 1
      elseif ext and auto and not TE.autoWantsTool(p) then
        -- AUTO: not a stone candidate - the built-in network
        self:enhanceBuiltin(hash, id, p, netOpts, budget, enc, backend, idx)
        sinceSave = sinceSave + 1
        if sinceSave >= 64 then save() end
      elseif ext then
        local t0 = love.timer.getTime()
        local okP, pre, src = pcall(TE.prepAware, id, p) -- texture round 4
        if okP and auto then
          -- AUTO: the pre-pass class at the original size decides
          local okC, cls = pcall(TE.preClass, pre, p)
          if not (okC and TE.AUTO_CLASSES[cls]) then
            pre:release(); src:release()
            self:enhanceBuiltin(hash, id, p, netOpts, budget, enc, backend, idx)
            sinceSave = sinceSave + 1
            if sinceSave >= 64 then save() end
            okP = "done"
          else
            p.up = "ext"
          end
        end
        if okP == "done" then
          -- routed to the network above
        elseif okP then
          batch[#batch + 1] = { hash = hash, plan = p, pre = pre, src = src, prepTime = love.timer.getTime() - t0 }
          if #batch >= (o.chunk or 48) then flushExternal() end
        else self.failed = self.failed + 1; self.done = self.done + 1; self.log("prep " .. hash .. ": " .. tostring(pre)) end
      else
        self:enhanceBuiltin(hash, id, p, netOpts, budget, enc, backend, idx)
        sinceSave = sinceSave + 1
        if sinceSave >= 64 then save() end
      end
      id:release()
    else
      self.failed = self.failed + 1
      self.done = self.done + 1
      self.log("decode " .. hash .. ": " .. tostring(id))
    end
    self:yield()
  end
  return self:finishRun(ext, flushExternal, batch, enc, backend, save, idx)
end

-- AUTO (texture round 3): could this texture go to the tool? (room / prop surfaces, not people / effects)
-- texture round 4: with TEXTURE-AWARE on, AUTO runs the built-in network everywhere: after the
-- back-projection + safety check the tool's stone came out the same as the network's (round-4 kit:
-- final PSNR 46.2 vs 47.1 dB, 48.9 vs 48.5, 55.0 vs 55.1 on the three stone textures; same look) at
-- 2 - 4 times the time, and x4plus-anime was refused most (raw mask up to 98 %).
TE.AUTO_EDGE_TOOL = false
function TE.autoWantsTool(p)
  if p.edge and not TE.AUTO_EDGE_TOOL then return false end
  return (p.use == "room" or p.use == "prop") and (p.kind == "baked" or p.kind == "lit" or p.kind == "other") and p.alpha ~= "smooth"
end

-- the bake's class of the pre-processed source at its own size (statistics only)
function TE.preClass(pre, p)
  local Bake = require("src.colosseum.tex.TexEnhanceBake")
  local q = {}
  for k, v in pairs(p) do q[k] = v end
  q.mapScale, q.statsOnly, q.onPass = 1, true, nil
  local r = Bake.maps(pre, q)
  return r.info.class, r.info
end

-- one texture through the built-in network, stored (both the plain built-in run and AUTO use it)
function Job:enhanceBuiltin(hash, id, p, netOpts, budget, enc, backend, idx)
  local o = self.opts
  do
    do
        if budget.yieldTiles then p.onPass = netOpts.onTile end
        if o.onAlbedo then p.onAlbedo = function(id) o.onAlbedo(hash, id) end end
        p.up = (self.settings.quality == "auto") and "net" or nil
        local okE, out, timing = pcall(TE.enhanceOne, id, p, netOpts)
        if okE and out then
          local okS, e = pcall(TE.storeOne, backend, hash, out, p, timing, enc, function(entry, err)
            if entry then
              idx.entries[hash] = entry
              self.bytes = self.bytes + entry.bytes
              if o.onEntry then pcall(o.onEntry, hash, entry, idx) end
            else self.failed = self.failed + 1; self.log("store " .. hash .. ": " .. tostring(err)) end
          end)
          if okS then
            self.times[#self.times + 1] = { hash, e.ms, p.w, p.h }
          else self.failed = self.failed + 1; self.log("store " .. hash .. ": " .. tostring(e)) end
          -- back-pressure: at most a few textures waiting for their PNGs
          local g2 = 0
          -- (texture round 5: 3 per encoder thread - with 6 threads a cap of 9 stalled the GPU on
          -- every large atlas; worst case ~18 x 16 MB of pixels waiting at 4x)
          while enc:poll(backend) > math.max(9, 3 * #(enc.threads or {})) do
            g2 = g2 + 1
            if g2 > 100000 then self.log("tex job: encoder back-pressure guard hit"); break end
            love.timer.sleep(0.002)
            coroutine.yield()
          end
        elseif self.cancelled then
          self.log("enhance " .. hash .. ": cancelled")
        else
          self.failed = self.failed + 1
          self.log("enhance " .. hash .. ": " .. tostring(out or timing))
        end
        self.done = self.done + 1
        if p.up then self.routed.net = self.routed.net + 1 end
    end
  end
end

function Job:finishRun(ext, flushExternal, batch, enc, backend, save, idx)
  local o = self.opts
  if ext and not self.cancelled then flushExternal() end
  for _, b in ipairs(batch) do b.pre:release(); b.src:release() end
  -- every PNG still being encoded is written before the index (cap: 10 minutes)
  local tEnd = love.timer.getTime()
  while enc:poll(backend) > 0 do
    if love.timer.getTime() - tEnd > 600 then self.log("tex job: gave up waiting for the encoder"); break end
    love.timer.sleep(0.002)
    coroutine.yield()
  end
  if enc.error then self.log("tex encoder error: " .. tostring(enc.error)) end
  enc:stop()
  save()
  self.index = idx
  self.seconds = love.timer.getTime() - self.startedAt
  -- a whole run: the next room loads the new set; a preview keeps its swaps
  if not o.keepIndex then TE.forgetLoaded() end
end

-- ---- run time: loading ---------------------------------------------------------------------------
TE.maps = setmetatable({}, { __mode = "k" })
local backends = {}

function TE.forgetLoaded()
  Store.forget()
  backends = {}
  -- the preview's swapped images go too (ENHANCED TEXTURES off, REMOVE, a new store)
  if TE.swap then for k in pairs(TE.swap) do TE.swap[k] = nil end end
end

function TE.backendFor(cache)
  local key = tostring(cache)
  local b = backends[cache]
  if b == nil then
    b = Store.backend(cache)
    backends[cache] = b
  end
  return b, key
end

-- ENHANCED TEXTURES is on, and the graphics settings are not on LOW / HALF
function TE.wanted(tc)
  local s = Store.settings()
  if not s.enabled then return false end
  if s.unsupported and Caps().unsupportedNow(s.unsupported) then return false end -- texture round 6
  -- texture round 7: LOW / TEXTURE SIZE HALF no longer refuse them (a phone starts on LOW, so the
  -- phones never showed a built store); HALF shows them at half the store's size (TexFit7)
  return true
end

function TE.loadEnhanced(tc, hash)
  if not TE.wanted(tc) or not tc.cache then return nil end
  local b = TE.backendFor(tc.cache)
  local idx = b:index()
  local e = idx and idx.entries[hash]
  if not e or not Caps().entryOk(e) then return nil end -- texture round 6: never a wrong-size (black) store entry
  local img, bytes = require("src.colosseum.tex.TexAhead63").take(tc, hash, "a") -- droid603: decoded ahead by a thread (nil = here, as before)
  if not img then
  local s = b:read(Store.files(hash).a)
  if not s then return nil end
  local ok, id = pcall(love.image.newImageData, love.filesystem.newFileData(s, hash .. ".png"))
  if not ok then return nil end
  if e.ow and (id:getWidth() ~= e.ow or id:getHeight() ~= e.oh) then id:release(); return nil end
  img, bytes = require("src.colosseum.tex.TexFit7").texture(id, tc.quality) -- texture round 7: HALF = half the store's size
  id:release()
  end -- droid603
  if e.alpha == "opaque" then require("src.colosseum.render.gfx.GfxDroid60").solid[img] = true end -- droid602: its albedo was stored with alpha 1 (TE's compose: no alpha source)
  if e.maps or e.mat then TE.maps[img] = { backend = b, hash = hash, entry = e, quality = tc.quality, from63 = { cache = tc.cache, quality = tc.quality } } end -- droid602: + quality; droid603: + from63 (whose maps TexAhead63 holds)
  TE.loaded = (TE.loaded or 0) + 1
  TE.loadedBytes = (TE.loadedBytes or 0) + bytes
  return img, bytes
end

local detailImg
function TE.detail(b)
  if detailImg == nil then
    local s = b and b:read(Store.DIR .. "detail.png")
    local ok, img = pcall(function() return love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(s, "d.png")), { mipmaps = true, linear = true }) end)
    detailImg = ok and img or false
    if detailImg then detailImg:setWrap("repeat", "repeat") end
  end
  return detailImg or nil
end

-- the maps of an enhanced albedo (loaded on first use), or nil
function TE.mapsFor(img)
  local m = img and TE.maps[img]
  if not m then return nil end
  if m.nrm == nil then
    local f = Store.files(m.hash)
    local A63 = require("src.colosseum.tex.TexAhead63") -- droid603
    if m.from63 then A63.note(TE.liveTc[1], m.hash, true) end
    local function load(rel, part)
      local ready = m.from63 and A63.take(m.from63, m.hash, part) -- droid603: decoded ahead by a thread
      local s = ready or m.backend:read(rel)
      if not s then return false end
      local half = m.quality == "half" and require("src.colosseum.render.gfx.GfxDroid60").MAPHALF -- droid602: TEXTURE SIZE HALF (phones): the maps too are half the store's size, as the albedo beside them (2048 x 2048 maps stood beside 512 x 512 colours: 3/4 of a phone's enhanced memory)
      local ok, im = pcall(function()
        if ready then return ready end -- droid603
        local id = love.image.newImageData(love.filesystem.newFileData(s, "m.png"))
        if half then local r = require("src.colosseum.tex.TexFit7").texture(id, "half"); id:release(); return r end -- droid602
        return love.graphics.newImage(id, { mipmaps = true, linear = true })
      end)
      if not ok then return false end
      local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
      if okG and Gfx.filterImage then pcall(Gfx.filterImage, im) else im:setFilter("linear", "linear") end
      return im
    end
    if m.entry and not m.entry.maps then m.nrm, m.orm = false, false else m.nrm, m.orm = load(f.n, "n"), load(f.m, "m") end -- droid603: + the part
    m.detail = TE.detail(m.backend)
  end
  if not (m.nrm and m.orm) then return nil end
  return m
end

-- ---- run time: the shader variant patch -------------------------------------------------------------
-- returns the patched source, or the source unchanged + why
function TE.patchVariant(src)
  if type(src) ~= "string" then return src, "no source" end
  local S = require("src.colosseum.tex.TexEnhanceShaders")
  local function esc(s) return (s:gsub("%%", "%%%%")) end
  local p, n = src, 0
  local total = 0
  p, n = p:gsub("vec4 ngShade%(vec4 c, vec3 vn, float l, float isLit%)", esc(S.VARIANT_DECL) .. "vec4 ngShade(vec4 c, vec3 vn, float l, float isLit)", 1)
  total = total + n; if n ~= 1 then return src, "no ngShade" end
  p, n = p:gsub("(vec2 buv = sphereBase > 0%.5 %? suv : uv %* uvScale %+ uvOffset;)", "%1 texUV = buv;", 1)
  if n ~= 1 then return src, "no buv" end
  p, n = p:gsub("if %(ngBump > 0%.0%) {", "if (ngBump > 0.0 && texMapOn < 0.5) {", 1)
  if n ~= 1 then return src, "no bump" end
  p, n = p:gsub("(\n%s*float sh = ngShadowOn > 0%.5 %? ngShadow%(N%) : 1%.0;)", "\n" .. esc(S.VARIANT_NORMAL) .. "%1", 1)
  if n ~= 1 then return src, "no shadow line" end
  p, n = p:gsub("(gloss = max%(gloss, 0%.85 %* metal%);)", "%1\n" .. esc(S.VARIANT_GLOSS), 1)
  if n ~= 1 then return src, "no gloss line" end
  return p
end

local shaderHas = setmetatable({}, { __mode = "k" })
local shaderFix = setmetatable({}, { __mode = "k" })
local function shaderHasSurfFix(sh)
  local v = shaderFix[sh]
  if v == nil then
    local ok, r = pcall(sh.hasUniform, sh, "ngSurfFix")
    v = ok and r or false
    shaderFix[sh] = v
  end
  return v
end
-- droid602: what each shader was last sent by bindMaps (the only sender of these names); nil with the switch off, and
-- then forgotten. Weak values: an image is not kept alive by it.
local held62, WV62 = setmetatable({}, { __mode = "k" }), { __mode = "v" }
local function uniHeld62(sh)
  local D62 = package.loaded["src.colosseum.render.gfx.GfxDroid60"]
  if not (D62 and D62.TEUNI) then held62[sh] = nil; return nil end
  local h = held62[sh]
  if not h then h = setmetatable({}, WV62); held62[sh] = h end
  return h
end
function TE.bindMaps(sh, img)
  local has = shaderHas[sh]
  if has == nil then
    local ok, v = pcall(sh.hasUniform, sh, "texMapOn")
    has = ok and v or false
    shaderHas[sh] = has
  end
  if not has then return end
  local m = TE.active ~= false and img and TE.mapsFor(img)
  if m then
    -- round 2: the maps repeat as the albedo does (round 1 left them on clamp)
    local okW, ws, wt = pcall(img.getWrap, img)
    if okW and ws then
      pcall(m.nrm.setWrap, m.nrm, ws, wt)
      pcall(m.orm.setWrap, m.orm, ws, wt)
    end
    -- round 2: the cotangent frame takes the determinant's sign, unless the
    -- graphics code's own fix (GfxSurface ngSurfFix) is on this frame
    local fix = 1
    if shaderHasSurfFix(sh) then
      local G = package.loaded["src.colosseum.render.gfx.Gfx"]
      local st = G and G.frame
      if st and st.surf and st.surf.on then fix = 0 end
    end
    local u62 = uniHeld62(sh)
    if u62 then -- droid602: only what this shader does not hold yet (the lines after `else` = as before)
      if u62.fix ~= fix then u62.fix = fix; pcall(sh.send, sh, "texFrameFix", fix) end
      if u62.nrm ~= m.nrm then u62.nrm = m.nrm; pcall(sh.send, sh, "texNrm", m.nrm) end
      if u62.orm ~= m.orm then u62.orm = m.orm; pcall(sh.send, sh, "texOrm", m.orm) end
      if m.detail and u62.det ~= m.detail then u62.det = m.detail; pcall(sh.send, sh, "texDetail", m.detail) end
      local dOn = (m.detail and Store.settings().detail) and 1 or 0
      if u62.dOn ~= dOn then u62.dOn = dOn; pcall(sh.send, sh, "texDetailOn", dOn) end
      if not u62.k then u62.k = true; pcall(sh.send, sh, "texNrmStrength", 1.0); pcall(sh.send, sh, "texAoStrength", 0.6) end
      if u62.on ~= 1 then u62.on = 1; pcall(sh.send, sh, "texMapOn", 1) end
      return
    end
    pcall(sh.send, sh, "texFrameFix", fix)
    pcall(sh.send, sh, "texNrm", m.nrm)
    pcall(sh.send, sh, "texOrm", m.orm)
    if m.detail then pcall(sh.send, sh, "texDetail", m.detail) end
    pcall(sh.send, sh, "texDetailOn", (m.detail and Store.settings().detail) and 1 or 0)
    pcall(sh.send, sh, "texNrmStrength", 1.0)
    pcall(sh.send, sh, "texAoStrength", 0.6)
    pcall(sh.send, sh, "texMapOn", 1)
  else
    local u62 = uniHeld62(sh) -- droid602
    if u62 then if u62.on ~= 0 then u62.on = 0; pcall(sh.send, sh, "texMapOn", 0) end; return end
    pcall(sh.send, sh, "texMapOn", 0)
  end
end

-- ---- the in-game preview (texture round 2): ENHANCE THIS ROOM -------------------------------------
-- OPTIONS > GRAPHICS > PREVIEW: enhance only the textures the current room has
-- loaded (the room, its props, the people and Pokemon in it), in the
-- background with the LIGHT budget, into the same store (its scale / method
-- kept). Each finished texture replaces its original on screen at once (a
-- swap in the Mesh:setTexture wrapper), so a player sees the result in
-- seconds without running the whole disc.
TE.liveTc = setmetatable({}, { __mode = "v" })
TE.swap = setmetatable({}, { __mode = "k" })
TE.preview = nil

function TE.roomHashes(tc)
  local out, n = {}, 0
  for h, img in pairs(tc and tc.images or {}) do
    if img then out[h] = true; n = n + 1 end
  end
  return out, n
end

-- the enhanced image for a stored entry (for the swap), or nil
function TE.imageFor(backend, hash, entry, quality)
  if not Caps().entryOk(entry) then return nil end -- texture round 6
  local s = backend:read(Store.files(hash).a)
  if not s then return nil end
  local ok, id = pcall(love.image.newImageData, love.filesystem.newFileData(s, hash .. ".png"))
  if not ok then return nil end
  if entry.ow and (id:getWidth() ~= entry.ow or id:getHeight() ~= entry.oh) then id:release(); return nil end
  local img = require("src.colosseum.tex.TexFit7").texture(id, quality) -- texture round 7
  id:release()
  img:setFilter("linear", "linear")
  pcall(img.setMipmapFilter, img, "linear")
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if okG and Gfx.filterImage then pcall(Gfx.filterImage, img) end
  if entry.maps or entry.mat then TE.maps[img] = { backend = backend, hash = hash, entry = entry } end
  return img
end

function TE.startPreview(opts)
  opts = opts or {}
  if TE.preview and TE.preview.state ~= "done" and TE.preview.state ~= "cancelled" and TE.preview.state ~= "error" then
    return false, "running"
  end
  local tc = opts.tc or TE.liveTc[1]
  if not tc or not tc.index or not tc.cache then return false, "no room loaded" end
  local only, n = TE.roomHashes(tc)
  if n == 0 then return false, "no textures" end
  if not Store.settings().enabled then Store.set("enabled", true) end
  local backend = TE.backendFor(tc.cache)
  local pv = { total = n, done = 0, swapped = 0, state = "scan", startedAt = love.timer.getTime(), tc = tc }
  pv.ready = {} -- texture round 3: hash -> image made from the albedo data before encoding (no PNG decode on the main thread)
  pv.job = TE.newJob({ cache = tc.cache, index = tc.index, backend = backend, settings = Store.settings(), only = only,
    onAlbedo = function(hash, id)
      local orig = tc.images and tc.images[hash]
      if orig and not TE.swap[orig] then
        local ok, img = pcall(require("src.colosseum.tex.TexFit7").texture, id, tc.quality) -- texture round 7: HALF on phones
        if ok and img then
          img:setFilter("linear", "linear")
          pcall(img.setMipmapFilter, img, "linear")
          local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
          if okG and Gfx.filterImage then pcall(Gfx.filterImage, img) end
          pv.ready[hash] = img
        end
      end
    end,
    keepIndex = true, budget = opts.budget or TE.BUDGETS.light, encoders = 1, log = opts.log or function(m) print("tex preview: " .. m) end,
    onEntry = function(hash, entry)
      pv.done = pv.done + 1
      local orig = tc.images and tc.images[hash]
      if orig and not TE.swap[orig] and TE.wanted(tc) then
        local img = pv.ready[hash]
        pv.ready[hash] = nil
        if img and (entry.maps or entry.mat) then TE.maps[img] = { backend = backend, hash = hash, entry = entry } end
        img = img or TE.imageFor(backend, hash, entry, tc.quality)
        if img then TE.swap[orig] = img; pv.swapped = pv.swapped + 1 end
      end
    end })
  TE.preview = pv
  return true
end

-- one frame of the preview job (host.update; harnesses call it themselves)
function TE.tick()
  do local A63 = package.loaded["src.colosseum.tex.TexAhead63"]; if A63 then pcall(A63.idle) end end -- droid603
  -- texture round 3: a prewarm started by OPTIONS / the screen uploads one piece a frame
  if TE.warming and not (TE.preview and TE.preview.job) then pcall(TE.warmStep) end
  local pv = TE.preview
  if not pv or not pv.job then return end
  local st = pv.job:step(pv.job.budget and pv.job.budget.step or 0.012)
  pv.state = st
  if st == "done" or st == "cancelled" or st == "error" then
    pv.seconds = love.timer.getTime() - pv.startedAt
    pv.skipped, pv.failed, pv.error = pv.job.skipped, pv.job.failed, pv.job.error
    pv.unsupported = pv.job.unsupported -- texture round 6
    pv.job = nil
  end
end

function TE.previewText()
  local pv = TE.preview
  if not pv then return nil end
  if pv.job then
    local j = pv.job
    if j.paused then return ("PAUSED %d / %d"):format(j.done, j.total) end
    if j.preparing then return "PREPARING THE NETWORK..." end
    return (j.state == "scan" and "READING MATERIALS %d / %d" or "ENHANCING %d / %d"):format(j.done, j.total)
  end
  if pv.unsupported then return "NOT AVAILABLE ON THIS DEVICE: " .. pv.unsupported end -- texture round 6
  return ("%s: %d SHOWN (%d KEPT) IN %.0f S"):format(tostring(pv.state):upper(), pv.swapped, pv.skipped or 0, pv.seconds or 0)
end

-- ---- install (one "-- tex" line in ColosseumRuntime.boot; harnesses call it too) ---------------------
function TE.install(host)
  if TE.installed then return true end
  TE.installed = true
  -- the preview job runs a short step each frame; its progress shows in a corner
  if type(host) == "table" and type(host.update) == "function" and not host._texTick then
    host._texTick = true
    local oUpdate, oDraw = host.update, host.draw
    host.update = function(h, ...)
      pcall(TE.tick)
      return oUpdate(h, ...)
    end
    if type(oDraw) == "function" then
      host.draw = function(h, ...)
        local r = oDraw(h, ...)
        if TE.preview and (TE.preview.job or love.timer.getTime() - (TE.preview.startedAt + (TE.preview.seconds or 0)) < 6) then
          pcall(TE.drawPreview)
        end
        return r
      end
    end
  end
  -- textures
  local TC = require("src.colosseum.render.TexCache")
  local oLoad = TC._load
  TC._load = function(self, hash)
    TE.liveTc[1] = self
    pcall(require("src.colosseum.tex.TexAhead63").note, self, hash) -- droid603: what this room uses (its next visit decodes it ahead)
    local ok, img, bytes = pcall(TE.loadEnhanced, self, hash)
    if ok and img then return img, bytes end
    if not ok then TE.lastError = tostring(img) end
    return oLoad(self, hash)
  end
  -- the maps go with their albedo
  local oRel = TC.release
  TC.release = function(self)
    for _, img in pairs(self.images or {}) do
      local m = img and TE.maps[img]
      if m then
        local TMat = package.loaded["src.colosseum.tex.TexMaterial"] -- texture round 3: the material-id map goes too
        if TMat then pcall(TMat.release, img) end
        if m.nrm then pcall(m.nrm.release, m.nrm) end
        if m.orm then pcall(m.orm.release, m.orm) end
        TE.maps[img] = nil
      end
    end
    return oRel(self)
  end
  -- the next-gen variant reads the maps (wrapped, no file edit)
  local okS, Sh = pcall(require, "src.colosseum.render.gfx.GfxShaders")
  if okS and type(Sh) == "table" and type(Sh.variant) == "function" then
    local oVar = Sh.variant
    Sh.variant = function(...)
      local src, why = oVar(...)
      if not src then return src, why end
      local p, pwhy = TE.patchVariant(src)
      TE.patchStatus = pwhy or "patched"
      return p
    end
  end
  -- parts bind their maps when the texture is set (Mesh:setTexture, wrapped once)
  local okM, mesh = pcall(love.graphics.newMesh, 3)
  if okM and mesh then
    local mt = getmetatable(mesh)
    local idx = mt and (type(mt.__index) == "table" and mt.__index or mt)
    if idx and type(idx.setTexture) == "function" then
      local oSet = idx.setTexture
      idx.setTexture = function(m, img, ...)
        -- the in-game preview: an original image whose enhanced version was just made
        local sw = img and TE.swap[img]
        if sw then
          local okW, ws, wt = pcall(img.getWrap, img)
          if okW and ws then pcall(sw.setWrap, sw, ws, wt) end
          img = sw
        end
        local r = oSet(m, img, ...)
        local sh = love.graphics.getShader()
        if sh then TE.bindMaps(sh, img) end
        return r
      end
      TE.meshHook = true
    end
    mesh:release()
  end
  return true
end

function TE.drawPreview()
  local t = TE.previewText()
  if not t then return end
  local g = love.graphics
  g.push("all")
  g.origin(); g.setShader(); g.setCanvas()
  local f = g.getFont()
  local w = f:getWidth(t) + 16
  local W, Hh = g.getDimensions()
  local y = Hh - f:getHeight() - 18 -- bottom right: clear of the field's top buttons
  g.setColor(0, 0, 0, 0.6); g.rectangle("fill", W - w - 10, y, w, f:getHeight() + 8, 4, 4)
  g.setColor(1, 0.85, 0.4, 1); g.print(t, W - w - 2, y + 4)
  g.pop()
end

-- ---- OPTIONS > GRAPHICS rows (the "-- tex" line in GfxOptions:rebuild) ------------------------------
function TE.optionRows(rows, O)
  pcall(TE.prewarm) -- texture round 3: the network is ready before PREVIEW is pressed
  rows[#rows + 1] = { section = "ENHANCED TEXTURES" }
  rows[#rows + 1] = { action = "tex", texId = "enabled", label = "ENHANCED TEXTURES",
    note = "Textures enhanced on this machine (launcher > settings > ENHANCE TEXTURES). Every preset; TEXTURE SIZE HALF shows them at half the enhanced size. Next room." }
  rows[#rows + 1] = { action = "tex", texId = "preview", label = "PREVIEW: ENHANCE THIS ROOM",
    note = "Enhance only this room's textures now, in the background (a few seconds to a minute). They replace the originals on screen as they finish. Again = pause / go on." }
  if O and not O._texWrapped then
    O._texWrapped = true
    local oVal, oAct = O.rowValue, O.runAction
    O.rowValue = function(r, doc)
      if r and r.texId then return TE.rowValue(r) end
      return oVal(r, doc)
    end
    O.runAction = function(self, r)
      if r and r.texId == "preview" then
        local pv = TE.preview
        if pv and pv.job then pv.job:pause(not pv.job.paused)
        else TE.startPreview() end
        return
      end
      if r and r.texId then
        Store.set("enabled", not Store.settings().enabled)
        TE.forgetLoaded()
        return
      end
      return oAct(self, r)
    end
  end
  pcall(function() require("src.colosseum.tex.TexWhole1").optionRows(rows, O) end) -- texwhole1: ENHANCE WHOLE GAME (the screen over the game)
end

function TE.rowValue(r)
  if r and r.texId == "preview" then return "<  " .. (TE.previewText() or "START") .. "  >" end
  local s = Store.settings()
  local v = s.enabled and "ON" or "OFF"
  if s.unsupported and Caps().unsupportedNow(s.unsupported) then return "<  OFF (NOT AVAILABLE ON THIS DEVICE)  >" end -- texture round 6
  local idx
  for _, b in pairs(backends) do
    local okI, i = pcall(b.index, b)
    if okI and i then idx = i; break end
  end
  if idx then v = v .. ("  (%d AT %dx)"):format(idx.count or 0, idx.scale or 2) end
  return "<  " .. v .. "  >"
end

return TE
