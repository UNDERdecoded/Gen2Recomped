-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MY LOOK PER-PART COLOURS FOR COLOSSEUM (online round 2).
--
-- The 2D games recolour a sprite's palette ramps (src/online/world/
-- AvatarParts). A Colosseum person is a skinned 3D model: one mesh, a draw
-- range per MATERIAL, each material one texture (or a flat diffuse colour).
-- Which texel is which part is found from the model itself, at run time,
-- from the cache the import wrote (nothing is stored):
--
--   1. GEOMETRY: the model posed at rest (its own skeleton, CmdlFormat's
--      joints + palette) gives every vertex a height; normalised over the
--      model (0 = the soles, 1 = the top of the head).
--   2. UV RASTER: each material's triangles are drawn into its texture's
--      UV space (a grid of at most GRID x GRID cells), so every texel the
--      model uses gets the mean height of the surface it lands on.
--   3. THE TEXELS (read back from the GPU image: the cache keeps DXT1 /
--      RGBA, the image is drawn into a canvas once) are classified:
--        SKIN   skin-like colour close to the face's own skin colour (the
--               skin-like texels in the head band: arms and legs only
--               count when they match the face, so tan cloth stays cloth)
--        HAIR   the head band (HEAD..1) that is not skin, outside a face
--               texture; long hair below it when it matches the head's
--               hair colour
--        TOP    WAIST..HEAD     BOTTOM  SHOES..WAIST     SHOES  0..SHOES
--        ACCESSORIES  reflective (sphere / environment-mapped) materials
--               and small materials below the head
--      Face textures (mostly skin) keep their eyes / mouth / brows; small
--      materials in the head band (eyes) are never touched.
--   4. PAINT: each chosen part's texels get the part's hue at the chosen
--      saturation and lightness, each texel keeping its own shading (its
--      value relative to the part's mean, its saturation relative to the
--      part's most saturated texel). New images per look; the shared mesh
--      is untouched: the ghost draws a PROXY of it whose material list
--      points at the painted images (CmdlMesh:draw reads self.parts).
--
-- A model this cannot read (no skeleton, no texture read-back, fewer than
-- two parts found) falls back to the round-1 whole-model multiply tint, in
-- the TOP colour (LP.fallbackTint).
--
-- Part values are AvatarParts' { h = 0..359, s = 0..100, b = -60..60 }.
-- s / h / o / a ride the shared av.c (Avatar.clean keeps those four);
-- BOTTOM (b) and SHOES (f) ride av.s after the row: "c12:b216_70_0:f230_12_n55"
-- (Avatar.clean keeps av.s as a key string).

local LP = {}

LP.PARTS = {
  { id = "s", label = "SKIN", presets = "s" },
  { id = "h", label = "HAIR", presets = "h" },
  { id = "o", label = "TOP", presets = "o" },
  { id = "b", label = "BOTTOM", presets = "o" },
  { id = "f", label = "SHOES", presets = "o" },
  { id = "a", label = "ACCESSORIES", presets = "o" },
}
LP.IDS = { s = 1, h = 2, o = 3, b = 4, f = 5, a = 6 }
LP.BY_CODE = { "s", "h", "o", "b", "f", "a" }
LP.EXTRA = { b = true, f = true } -- the two that ride av.s

-- legends20: THE COLLECTOR'S COAT (COLOSSEUM+ LQ17's reward, key item 0x7E6A, owned = + flag lq17.key) - an UNLOCKABLE
-- preset for TOP and BOTTOM: the Collector's deep violet coat over near-black. Shown in the LOOK screen's preset list
-- (ColoScreens S.look through LP.presetsFor) once any COLOSSEUM+ slot owns the coat; colours on the wire as any preset.
LP.COAT = {
  o = { id = "collector_coat", label = "COLLECTOR'S COAT", h = 276, s = 38, b = -34 },
  b = { id = "collector_coat", label = "COLLECTOR'S COAT", h = 268, s = 18, b = -52 },
}
LP.COAT_FLAG = "lq17.key"
LP.coatTest = nil -- tests: true / false forces the unlock
local coatAt, coatWas = -10, false
-- the unlock: the running + session's store, else any + slot's saved state (read only; checked at most once a second)
function LP.coatOwned()
  if LP.coatTest ~= nil then return LP.coatTest end
  local okB, B = pcall(require, "src.colosseum.plus.PlusBoot")
  local st = okB and type(B) == "table" and B.active and B.active.store
  if type(st) == "table" and type(st.doc) == "table" and type(st.doc.flags) == "table" and st.doc.flags[LP.COAT_FLAG] == true then return true end
  local now = (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock()
  if now - coatAt < 1 then return coatWas end
  coatAt, coatWas = now, false
  pcall(function()
    local PM = require("src.colosseum.plus.PlusMode")
    for slot = 1, PM.SLOTS do
      local src = love.filesystem.read(PM.statePath(slot))
      if src and src:find(LP.COAT_FLAG, 1, true) then
        local fn = load(src, "plus_state", "t", {})
        local ok, doc = pcall(fn)
        if ok and type(doc) == "table" and type(doc.flags) == "table" and doc.flags[LP.COAT_FLAG] == true then coatWas = true; return end
      end
    end
  end)
  return coatWas
end
-- a part's preset list with the coat's preset added when it is owned (a copy; AvatarParts.PRESETS is not touched)
function LP.presetsFor(def, base)
  base = base or {}
  local coat = def and LP.COAT[def.id]
  if not coat or not LP.coatOwned() then return base end
  local out = {}
  for i, pr in ipairs(base) do out[i] = pr end
  out[#out + 1] = coat
  return out
end

-- bands (of the rest-pose height)
LP.HEAD = 0.85
LP.HAIR_LOW = 0.55
LP.WAIST = 0.46
LP.SHOES = 0.075
LP.SMALL = 0.035      -- a material under this share of the triangles is small
LP.GRID = 128
LP.FACE_SHARE = 0.45  -- a texture this much skin is a face / body skin texture
LP.CACHE = 24         -- painted looks kept per room
LP.HEAD_HAIR = true   -- look-fix 1: skin-coloured texels on the head band outside the face texture = HAIR
-- round 8: a dressing may run in slices (ColoDress8 sets LP.slice while its
-- job runs: it yields the job's coroutine once the frame's budget is spent);
-- nil = run straight through, as before
LP.slice = nil
LP.STRIPE = 16        -- rows painted per slice

-- ------------------------------------------------------------ colour maths

local function rgbToHsv(r, g, b)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local d = mx - mn
  local h = 0
  if d > 1e-6 then
    if mx == r then h = ((g - b) / d) % 6
    elseif mx == g then h = (b - r) / d + 2
    else h = (r - g) / d + 4 end
    h = h * 60
  end
  return h, (mx > 1e-6 and d / mx or 0), mx
end
LP.rgbToHsv = rgbToHsv

local function hsvToRgb(h, s, v)
  h = (h % 360) / 60
  local c = v * s
  local x = c * (1 - math.abs(h % 2 - 1))
  local r, g, b
  if h < 1 then r, g, b = c, x, 0
  elseif h < 2 then r, g, b = x, c, 0
  elseif h < 3 then r, g, b = 0, c, x
  elseif h < 4 then r, g, b = 0, x, c
  elseif h < 5 then r, g, b = x, 0, c
  else r, g, b = c, 0, x end
  local m = v - c
  return r + m, g + m, b + m
end
LP.hsvToRgb = hsvToRgb

local function clamp01(v) if v < 0 then return 0 elseif v > 1 then return 1 end return v end

local function hueDist(a, b)
  local d = math.abs(a - b) % 360
  return d > 180 and 360 - d or d
end

-- a skin-like colour (any human skin tone the disc's people have: warm
-- hue, some saturation, not dark)
function LP.skinLike(r, g, b)
  local h, s, v = rgbToHsv(r, g, b)
  if v < 0.38 or s < 0.08 or s > 0.72 then return false end
  return h <= 48 or h >= 340
end

-- (r, g, b) close to a reference { h, s, v }
function LP.near(r, g, b, ref, tol)
  if not ref then return false end
  tol = tol or 1
  local h, s, v = rgbToHsv(r, g, b)
  if math.abs(s - ref.s) > 0.18 * tol or math.abs(v - ref.v) > 0.28 * tol then return false end
  if ref.s < 0.1 and s < 0.1 then return true end
  return hueDist(h, ref.h) <= 16 * tol
end

-- the mean colour of a list of { r, g, b } (hue averaged as a vector)
function LP.meanColour(list)
  if #list == 0 then return nil end
  local hx, hy, ss, vv = 0, 0, 0, 0
  for _, c in ipairs(list) do
    local h, s, v = rgbToHsv(c[1], c[2], c[3])
    hx, hy = hx + math.cos(math.rad(h)) * s, hy + math.sin(math.rad(h)) * s
    ss, vv = ss + s, vv + v
  end
  local n = #list
  return { h = math.deg(math.atan2(hy, hx)) % 360, s = ss / n, v = vv / n, n = n }
end

-- one texel of a part: stats = { meanV, maxS } of the part's own texels;
-- p = { h, s, b }. Hue = the part's; saturation = the chosen share scaled by
-- the texel's place among the part's; value = the texel's value relative to
-- the part's mean, carried to the chosen lightness (b: -60 dark .. 60 light)
function LP.paint(r, g, b, p, stats)
  local _, s, v = rgbToHsv(r, g, b)
  local maxS = stats and stats.maxS or 0.5
  local share = maxS > 0.03 and math.min(1, s / maxS) or 0.5
  local ns = clamp01((p.s / 100) * (0.55 + 0.45 * share))
  local meanV = math.max(0.04, stats and stats.meanV or 0.5)
  local target = clamp01(0.58 + (p.b / 60) * 0.42)
  local nv = clamp01(v / meanV * target)
  return hsvToRgb(p.h, ns, nv)
end

-- ------------------------------------------------------------ the wire

local function num(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end

function LP.cleanPart(p)
  if type(p) ~= "table" or not (num(p.h) and num(p.s) and num(p.b)) then return nil end
  return { h = math.floor(p.h) % 360, s = math.max(0, math.min(100, math.floor(p.s))),
           b = math.max(-60, math.min(60, math.floor(p.b))) }
end

-- { s, h, o, b, f, a } -> cleaned copy, nil when empty
function LP.clean(c)
  if type(c) ~= "table" then return nil end
  local out, any = {}, false
  for id in pairs(LP.IDS) do
    local p = LP.cleanPart(c[id])
    if p then out[id] = p; any = true end
  end
  return any and out or nil
end

function LP.signature(c)
  if type(c) ~= "table" then return "" end
  local bits = {}
  for _, def in ipairs(LP.PARTS) do
    local p = c[def.id]
    bits[#bits + 1] = p and (p.h .. "," .. p.s .. "," .. p.b) or "-"
  end
  return table.concat(bits, ";")
end

local function encNum(n) return n < 0 and ("n" .. tostring(-n)) or tostring(n) end
local function decNum(s)
  if type(s) ~= "string" then return nil end
  if s:sub(1, 1) == "n" then local v = tonumber(s:sub(2)); return v and -v end
  return tonumber(s)
end

-- the av.s string for a row + the two extra parts (keyOk-safe: [%w_:-])
function LP.encodeKey(row, parts)
  local s = "c" .. tostring(math.floor(tonumber(row) or 1))
  for _, id in ipairs({ "b", "f" }) do
    local p = parts and LP.cleanPart(parts[id])
    if p then s = s .. (":%s%d_%d_%s"):format(id, p.h, p.s, encNum(p.b)) end
  end
  return s
end

-- av.s -> row, { b = part, f = part } (nil row when it is not ours)
function LP.decodeKey(s)
  if type(s) ~= "string" or #s > 64 then return nil, nil end
  local row = tonumber(s:match("^c(%d+)"))
  if not row then return nil, nil end
  local extra
  for id, h, sat, b in s:gmatch(":(%a)(%d+)_(%d+)_(n?%d+)") do
    if LP.EXTRA[id] then
      local p = LP.cleanPart({ h = tonumber(h), s = tonumber(sat), b = decNum(b) })
      if p then extra = extra or {}; extra[id] = p end
    end
  end
  return math.floor(row), extra
end

-- ------------------------------------------------------------ geometry (pure)

-- bytes: an uncompressed .cmdl -> { m = parsed, hn = { [v] = 0..1 }, uv = { [v] = { u, v } },
-- idx = { [k] = vertex (0-based) } } or nil, why
function LP.geometry(bytes)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local m, err = Cmdl.parse(bytes)
  if not m then return nil, err end
  if not m.skin then return nil, "no skeleton" end
  local Skeleton = require("src.colosseum.Skeleton")
  local okS, sk = pcall(Skeleton.new, m.skin.joints, m.skin.palette)
  if not okS then return nil, "skeleton: " .. tostring(sk) end
  local pal = sk:pose(nil, 0)
  local ffi = require("ffi")
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local skin = base + m.skin.offset
  local n = m.vertexCount
  local ys, us, vs = {}, {}, {}
  local ymin, ymax = math.huge, -math.huge
  for v = 0, n - 1 do
    local fo = v * 7
    local x, y, z = vf[fo], vf[fo + 1], vf[fo + 2]
    local py, wsum = 0, 0
    local so = v * 8
    for k = 0, 3 do
      local w = skin[so + 4 + k]
      if w > 0 then
        w = w / 255
        local b = skin[so + k] * 12 + 1
        if pal[b + 7] then
          py = py + w * (pal[b + 4] * x + pal[b + 5] * y + pal[b + 6] * z + pal[b + 7])
          wsum = wsum + w
        end
      end
    end
    if wsum < 0.01 then py = y end
    ys[v] = py
    us[v], vs[v] = vf[fo + 3], vf[fo + 4]
    if py < ymin then ymin = py end
    if py > ymax then ymax = py end
  end
  local span = math.max(1e-3, ymax - ymin)
  local hn = {}
  for v = 0, n - 1 do hn[v] = (ys[v] - ymin) / span end
  local idx = {}
  local ip = m.indexSize == 2 and ffi.cast("const uint16_t*", base + m.indexOffset)
              or ffi.cast("const uint32_t*", base + m.indexOffset)
  for k = 0, m.indexCount - 1 do idx[k] = ip[k] end
  return { m = m, hn = hn, u = us, v = vs, idx = idx, n = n, height = span }
end

-- the triangles of material `mat` (0-based first / count) into a gw x gh
-- grid: sum[i], cnt[i] (i = y * gw + x, 0-based). Texture-space wrap.
function LP.raster(geo, mat, gw, gh, sum, cnt)
  local idx, hn, us, vs = geo.idx, geo.hn, geo.u, geo.v
  local floor = math.floor
  local slice = LP.slice
  for t = mat.first, mat.first + mat.count - 3, 3 do
    if slice and (t - mat.first) % 96 == 0 then slice() end
    local a, b, c = idx[t], idx[t + 1], idx[t + 2]
    if a and b and c and hn[a] and hn[b] and hn[c] then
      local ou = floor(math.min(us[a], us[b], us[c]))
      local ov = floor(math.min(vs[a], vs[b], vs[c]))
      local x1, y1 = (us[a] - ou) * gw, (vs[a] - ov) * gh
      local x2, y2 = (us[b] - ou) * gw, (vs[b] - ov) * gh
      local x3, y3 = (us[c] - ou) * gw, (vs[c] - ov) * gh
      local h1, h2, h3 = hn[a], hn[b], hn[c]
      local minx, maxx = floor(math.min(x1, x2, x3)), floor(math.max(x1, x2, x3))
      local miny, maxy = floor(math.min(y1, y2, y3)), floor(math.max(y1, y2, y3))
      if maxx - minx > gw * 2 then maxx = minx + gw * 2 end
      if maxy - miny > gh * 2 then maxy = miny + gh * 2 end
      local den = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
      local hit = false
      if math.abs(den) > 1e-9 then
        for py = miny, maxy do
          local cy = py + 0.5
          for px = minx, maxx do
            local cx = px + 0.5
            local l1 = ((y2 - y3) * (cx - x3) + (x3 - x2) * (cy - y3)) / den
            local l2 = ((y3 - y1) * (cx - x3) + (x1 - x3) * (cy - y3)) / den
            local l3 = 1 - l1 - l2
            if l1 >= -0.02 and l2 >= -0.02 and l3 >= -0.02 then
              local i = (py % gh) * gw + (px % gw)
              sum[i] = (sum[i] or 0) + l1 * h1 + l2 * h2 + l3 * h3
              cnt[i] = (cnt[i] or 0) + 1
              hit = true
            end
          end
        end
      end
      if not hit then
        -- smaller than a cell: its centre
        local px, py = floor((x1 + x2 + x3) / 3), floor((y1 + y2 + y3) / 3)
        local i = (py % gh) * gw + (px % gw)
        sum[i] = (sum[i] or 0) + (h1 + h2 + h3) / 3
        cnt[i] = (cnt[i] or 0) + 1
      end
    end
  end
end

-- ------------------------------------------------------------ classification (pure)

-- cells: list of { tex = key, hn = 0..1, r, g, b, kind = "acc" | "eye" | nil }
-- (one per covered grid cell, or per untextured material). Sets cell.part
-- (a part id or nil = keep) and returns the per-part stats
-- { [id] = { meanV, maxS, n } } and a summary { skinRef, hairRef, faces }.
function LP.classify(cells)
  local headSkin, anySkin = {}, {}
  for _, c in ipairs(cells) do
    if LP.skinLike(c.r, c.g, c.b) and c.kind ~= "eye" then
      anySkin[#anySkin + 1] = { c.r, c.g, c.b }
      if c.hn >= LP.HEAD then headSkin[#headSkin + 1] = { c.r, c.g, c.b } end
    end
  end
  local skinRef = #headSkin >= 3 and LP.meanColour(headSkin) or nil
  local function isSkin(c)
    return skinRef ~= nil and c.kind ~= "eye" and LP.skinLike(c.r, c.g, c.b) and LP.near(c.r, c.g, c.b, skinRef, 1.3)
  end
  -- face textures: mostly skin, mostly on the head (a body atlas with bare
  -- arms is not one: its cloth must still take the colours)
  local texN, texSkin, texHead = {}, {}, {}
  for _, c in ipairs(cells) do
    if c.tex then
      texN[c.tex] = (texN[c.tex] or 0) + 1
      if isSkin(c) then texSkin[c.tex] = (texSkin[c.tex] or 0) + 1 end
      if c.hn >= LP.HEAD - 0.1 then texHead[c.tex] = (texHead[c.tex] or 0) + 1 end
    end
  end
  local faces = {}
  for k, n in pairs(texN) do
    if n > 0 and (texSkin[k] or 0) / n >= LP.FACE_SHARE and (texHead[k] or 0) / n >= 0.6 then faces[k] = true end
  end
  -- look-fix 1: LIGHT HAIR IS NOT SKIN.  Wes's silver-beige hair (and any
  -- blond / grey / light-brown head) passes the skin test, so SKIN painted his
  -- hair and HAIR found only his goggles.  When the model has its own face
  -- texture (the face's skin is there), a skin-coloured texel on the head
  -- band of ANOTHER texture is hair.
  local anyFace = LP.HEAD_HAIR and next(faces) ~= nil
  local function headHair(c)
    return anyFace and c.hn >= LP.HEAD and c.tex ~= nil and not faces[c.tex] and c.kind == nil
  end
  -- the hair colour: the head band's non-skin cells outside face textures
  local hairList = {}
  for _, c in ipairs(cells) do
    if c.hn >= LP.HEAD and c.kind == nil and (not isSkin(c) or headHair(c)) and not (c.tex and faces[c.tex]) then
      hairList[#hairList + 1] = { c.r, c.g, c.b }
    end
  end
  local hairRef = #hairList >= 3 and LP.meanColour(hairList) or nil
  for _, c in ipairs(cells) do
    local part
    if c.kind == "eye" then part = nil
    elseif isSkin(c) and not headHair(c) then part = "s"
    elseif c.kind == "acc" then part = "a"
    elseif c.hn >= LP.HEAD then
      if not (c.tex and faces[c.tex]) then part = "h" end -- (a face texture's eyes / brows: kept)
    elseif c.tex and faces[c.tex] then part = nil -- a skin texture's other texels (a mouth, nails, outlines)
    elseif c.hn >= LP.HAIR_LOW and hairRef and LP.near(c.r, c.g, c.b, hairRef, 0.6) then part = "h"
    elseif c.hn < LP.SHOES then part = "f"
    elseif c.hn < LP.WAIST then part = "b"
    else part = "o" end
    c.part = part
  end
  local stats = {}
  for _, c in ipairs(cells) do
    if c.part then
      local st = stats[c.part] or { sumV = 0, n = 0, maxS = 0, sList = {} }
      stats[c.part] = st
      local _, s, v = rgbToHsv(c.r, c.g, c.b)
      st.sumV, st.n = st.sumV + v, st.n + 1
      st.sList[#st.sList + 1] = s
    end
  end
  for _, st in pairs(stats) do
    st.meanV = st.sumV / math.max(1, st.n)
    table.sort(st.sList)
    st.maxS = st.sList[math.max(1, math.floor(#st.sList * 0.9))] or 0
    st.sList = nil
  end
  return stats, { skinRef = skinRef, hairRef = hairRef, faces = faces }
end

-- ------------------------------------------------------------ plans (love)

local function readback(img)
  local g = love.graphics
  local w, h = img:getDimensions()
  local cv = g.newCanvas(w, h, { dpiscale = 1 })
  g.push("all")
  g.setCanvas(cv)
  g.origin()
  g.clear(0, 0, 0, 0)
  g.setShader()
  g.setBlendMode("replace", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.draw(img, 0, 0)
  g.setCanvas()
  g.pop()
  local data = cv:newImageData()
  cv:release()
  return data
end
LP.readback = readback

-- the part map of one model (cached per field + model file):
-- { ok, why, tex = { [hash] = { data, w, h, gw, gh, cls = { [i] = part } } },
--   mats = { [k] = part for untextured materials }, stats, parts = n found }
function LP.plan(f, rec)
  local st = LP.state(f)
  local hit = st.plans[rec.file]
  if hit then return hit end
  local plan = { ok = false, tex = {}, mats = {}, stats = {}, found = {} }
  st.plans[rec.file] = plan
  local ok, err = pcall(function()
    local Cmdl = require("src.colosseum.CmdlFormat")
    local stored = f.cache:read(rec.file)
    if not stored then plan.why = "model missing" return end
    local bytes, derr = Cmdl.decompress(stored)
    if not bytes then plan.why = tostring(derr) return end
    local geo, gerr = LP.geometry(bytes)
    if not geo then plan.why = tostring(gerr) return end
    local m = geo.m
    local tris = math.max(1, m.indexCount / 3)
    local cells, perTex = {}, {}
    for k, mat in ipairs(m.materials) do
      local share = mat.count / 3 / tris
      -- the material's mean height
      local hs, hc = 0, 0
      for t = mat.first, mat.first + mat.count - 1 do
        local v = geo.idx[t]
        if v and geo.hn[v] then hs, hc = hs + geo.hn[v], hc + 1 end
      end
      local mh = hc > 0 and hs / hc or 0.5
      local kind
      if mat.sphere or mat.env then kind = "acc"
      elseif share < LP.SMALL then kind = mh >= LP.HEAD and "eye" or "acc" end
      local hash = mat.texture and m.textures[mat.texture + 1]
      local img = hash and f.texCache and f.texCache:get(hash)
      if img then
        local pt = perTex[hash]
        if not pt then
          local w, h = img:getDimensions()
          local gw, gh = math.min(w, LP.GRID), math.min(h, LP.GRID)
          pt = { hash = hash, img = img, w = w, h = h, gw = gw, gh = gh, sum = {}, cnt = {}, kinds = {}, mats = 0 }
          perTex[hash] = pt
        end
        pt.mats = pt.mats + 1
        -- the material's kind applies to every cell it covers
        local before = {}
        for i in pairs(pt.cnt) do before[i] = true end
        LP.raster(geo, mat, pt.gw, pt.gh, pt.sum, pt.cnt)
        for i in pairs(pt.cnt) do
          if not before[i] then pt.kinds[i] = kind
          elseif pt.kinds[i] ~= kind then pt.kinds[i] = nil end
        end
      else
        local d = mat.diffuse
        cells[#cells + 1] = { mat = k, hn = mh, r = d[1] / 255, g = d[2] / 255, b = d[3] / 255, kind = kind }
      end
      if LP.slice then LP.slice() end
    end
    for hash, pt in pairs(perTex) do
      if LP.slice then LP.slice() end
      local okR, data = pcall(readback, pt.img)
      if okR and data then
        pt.data = data
        local sx, sy = pt.w / pt.gw, pt.h / pt.gh
        for i, n in pairs(pt.cnt) do
          local gx, gy = i % pt.gw, math.floor(i / pt.gw)
          local r, g, b, a = data:getPixel(math.min(pt.w - 1, math.floor((gx + 0.5) * sx)), math.min(pt.h - 1, math.floor((gy + 0.5) * sy)))
          if a > 0.05 then
            cells[#cells + 1] = { tex = hash, i = i, hn = pt.sum[i] / n, r = r, g = g, b = b, kind = pt.kinds[i] }
          end
        end
      else
        plan.why = "texture read-back: " .. tostring(data)
      end
    end
    if LP.slice then LP.slice() end
    local stats = LP.classify(cells)
    plan.stats = stats
    if LP.slice then LP.slice() end
    for _, c in ipairs(cells) do
      if c.part then
        plan.found[c.part] = true
        if c.tex then
          local pt = perTex[c.tex]
          pt.cls = pt.cls or {}
          pt.cls[c.i] = c.part
        else plan.mats[c.mat] = c.part end
      end
    end
    -- look-fix 1: a model with no HAIR of its own (1 of the 96 MY LOOK
    -- people: a hood / a cap painted into the face texture) -- HAIR then
    -- takes the head band's other texels: not skin, not an eye material,
    -- not dark (brows, outlines) and not white (eye whites).  Those were
    -- "keep" before, so no other part changes.
    if not plan.found.h then
      for _, c in ipairs(cells) do
        if not c.part and c.kind ~= "eye" and c.hn >= LP.HEAD and not LP.skinLike(c.r, c.g, c.b) then
          local _, s, v = rgbToHsv(c.r, c.g, c.b)
          if v >= 0.25 and not (s < 0.12 and v > 0.8) then
            c.part = "h"
            plan.found.h = true
            plan.hairBand = (plan.hairBand or 0) + 1
            if c.tex then
              local pt = perTex[c.tex]
              pt.cls = pt.cls or {}
              pt.cls[c.i] = "h"
            else plan.mats[c.mat] = "h" end
          end
        end
      end
      if plan.found.h then
        -- the stats LP.paint reads for those texels
        local sumV, n, maxS = 0, 0, 0
        for _, c in ipairs(cells) do
          if c.part == "h" then
            local _, s, v = rgbToHsv(c.r, c.g, c.b)
            sumV, n = sumV + v, n + 1
            if s > maxS then maxS = s end
          end
        end
        stats.h = { meanV = sumV / math.max(1, n), maxS = maxS, n = n }
      end
    end
    for hash, pt in pairs(perTex) do
      if pt.cls and pt.data then
        -- one cell of dilation (bilinear filtering reads past the UV edges)
        local add = {}
        for i, part in pairs(pt.cls) do
          local gx, gy = i % pt.gw, math.floor(i / pt.gw)
          for dy = -1, 1 do for dx = -1, 1 do
            local nx, ny = gx + dx, gy + dy
            if nx >= 0 and ny >= 0 and nx < pt.gw and ny < pt.gh then
              local j = ny * pt.gw + nx
              if not pt.cnt[j] and not pt.cls[j] and not add[j] then add[j] = part end
            end
          end end
        end
        for j, part in pairs(add) do pt.cls[j] = part end
        plan.tex[hash] = { data = pt.data, w = pt.w, h = pt.h, gw = pt.gw, gh = pt.gh, cls = pt.cls }
      elseif pt.data then
        pt.data:release()
      end
    end
    local n = 0
    for _ in pairs(plan.found) do n = n + 1 end
    plan.parts = n
    plan.ok = n >= 2
    if not plan.ok then plan.why = plan.why or ("only %d part(s) found"):format(n) end
  end)
  if not ok then plan.ok, plan.why = false, tostring(err) end
  plan.done = true -- round 8: a plan made in slices is cached before it is finished (ColoDress8)
  return plan
end

-- per field: plans by model file, painted looks (LRU), the models table
-- they belong to (a room load releases the meshes and textures)
LP.states = setmetatable({}, { __mode = "k" })
function LP.state(f)
  local st = LP.states[f]
  if not st or st.models ~= f.models or st.texCache ~= f.texCache then
    if st then LP.release(st) end
    st = { models = f.models, texCache = f.texCache, plans = {}, looks = {}, order = {} }
    LP.states[f] = st
  end
  return st
end

function LP.release(st)
  for _, lk in pairs(st.looks or {}) do
    for _, img in pairs(lk.images or {}) do pcall(img.release, img) end
  end
  for _, plan in pairs(st.plans or {}) do
    for _, t in pairs(plan.tex or {}) do if t.data then pcall(t.data.release, t.data) end end
  end
  st.looks, st.plans, st.order = {}, {}, {}
end

-- the images of a painted look: { [hash] = Image }
local function paintImages(plan, parts)
  local out = {}
  for hash, t in pairs(plan.tex) do
    local used = false
    for _, part in pairs(t.cls) do if parts[part] then used = true break end end
    if used then
      local data = t.data:clone()
      local sx, sy = t.gw / t.w, t.gh / t.h
      local gw, cls, stats = t.gw, t.cls, plan.stats
      local function px(x, y, r, g, b, a)
        local part = cls[math.floor(y * sy) * gw + math.floor(x * sx)]
        local p = part and parts[part]
        if p and a > 0 then
          local nr, ng, nb = LP.paint(r, g, b, p, stats[part])
          return nr, ng, nb, a
        end
        return r, g, b, a
      end
      -- round 8: in stripes of rows (a slice between stripes when dressing runs in slices)
      local dw, h = data:getDimensions()
      for y0 = 0, h - 1, LP.STRIPE do
        data:mapPixel(px, 0, y0, dw, math.min(LP.STRIPE, h - y0))
        if LP.slice then LP.slice() end
      end
      local img = love.graphics.newImage(data, { mipmaps = true })
      img:setFilter("linear", "linear")
      pcall(img.setMipmapFilter, img, "linear")
      data:release()
      out[hash] = img
    end
  end
  return out
end

-- The model `m` (FieldActor.model) dressed in `parts`: a proxy of its mesh
-- whose materials use painted images / diffuse colours. Returns proxy, nil
-- or nil, why (the caller falls back to the whole-model tint).
function LP.dress(f, m, parts)
  parts = LP.clean(parts)
  if not (parts and m and m.mesh and m.rec) then return nil, "no parts" end
  local plan = LP.plan(f, m.rec)
  if not plan.ok then return nil, plan.why end
  local st = LP.state(f)
  local key = m.rec.file .. "|" .. LP.signature(parts)
  local lk = st.looks[key]
  if not lk then
    local okP, images = pcall(paintImages, plan, parts)
    if not okP then return nil, "paint: " .. tostring(images) end
    -- look-fix 1: a sliced job (ColoDress8) and a straight call (MY LOOK's
    -- preview) may paint the same look; the first one in is kept
    lk = st.looks[key]
    if not lk then
      lk = { images = images }
      st.looks[key] = lk
      st.order[#st.order + 1] = key
    end
    while #st.order > LP.CACHE do
      local old = table.remove(st.order, 1)
      -- look-fix 1: NOT released here.  An evicted look may still be worn
      -- (Wes, a ghost, the preview: their proxies hold these images), and a
      -- released image made that draw fail and fall back to the ORIGINAL
      -- model; the images are freed once nothing wears them (GC)
      st.looks[old] = nil
    end
  else
    -- look-fix 1: least RECENTLY USED (it was least recently painted)
    for i = #st.order, 1, -1 do
      if st.order[i] == key then table.remove(st.order, i) break end
    end
    st.order[#st.order + 1] = key
  end
  local mesh = m.mesh
  local info = mesh.info
  -- the material each part draws (CmdlMesh keeps them in material order before its sort: first)
  local byFirst = {}
  if info then for k, mat in ipairs(info.materials) do byFirst[mat.first + 1] = { k = k, mat = mat } end end
  local newParts = {}
  for i, p in ipairs(mesh.parts) do
    local q = {}
    for k2, v in pairs(p) do q[k2] = v end
    local src = byFirst[p.first]
    if src then
      local hash = src.mat.texture and info.textures[src.mat.texture + 1]
      if hash and lk.images[hash] then q.image = lk.images[hash] end
      local part = plan.mats[src.k]
      local pp = part and parts[part]
      if pp and not hash then
        local d = p.diffuse
        local r, g, b = LP.paint(d[1], d[2], d[3], pp, plan.stats[part])
        q.diffuse = { r, g, b, d[4] }
      end
    end
    newParts[i] = q
  end
  local proxy = setmetatable({ parts = newParts, dressed = key }, { __index = mesh })
  return proxy
end

-- the whole-model tint for a look a model cannot be dressed in (round 1's)
function LP.fallbackTint(parts)
  local p = parts and (parts.o or parts.b or parts.h or parts.a)
  if not p then return nil end
  local r, g, b = hsvToRgb(p.h, clamp01(p.s / 100) * 0.8, 1)
  return { 0.35 + 0.65 * r, 0.35 + 0.65 * g, 0.35 + 0.65 * b }
end

-- a FieldActor model table wearing the dressed mesh (clips / anims shared)
function LP.wear(m, proxy)
  if not proxy then return m end
  return setmetatable({ mesh = proxy }, { __index = m })
end

return LP
