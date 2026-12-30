-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MATERIAL KINDS FOR THE COLOSSEUM NEXT-GEN MODE (graphics round 6).
--
-- The disc has no PBR data: no roughness, no metalness, no "this is water".
-- Round 4/5 guessed the gloss per texel (bright, unsaturated = glossy) and
-- called sphere / environment-mapped materials metal. Round 6 gives every
-- drawn part a KIND, from what the part and its texture say:
--
--   * the draw: people and POKeMON (draws with their own light set) vs the
--     room, the battle stage and props; POKeMON are the models the cache's
--     index lists under `pokemon` (CmdlMesh.load is wrapped to tag the file);
--   * the part's GX flags: sphere / environment map (metal), translucent with
--     a material alpha below 1 and a blue / cyan tint on a repeating texture
--     (water), translucent and grey (glass);
--   * the texture's own statistics (a 16 x 16 GPU reduction read back once
--     per image: mean colour, saturation, hue, the spread of brightness);
--   * the room: grey panels in the Cipher labs / garages are metal panels;
--   * the run-time height map's vote (GfxHeight): a texture with no regular
--     lines (not a tiled surface) and a sandy / earthy colour is ground.
--
-- Each kind has a few numbers (KIND below): roughness, metalness, highlight
-- strength, sheen, how much of the surface map's normal it takes, whether
-- parallax / baked relief apply, and its reflectivity. They are sent per draw
-- as ngMatP / ngMatQ / ngMatR (GfxPbr6 reads them in the variant).
--
-- APPROXIMATE: a classifier from flags and colour statistics, not material
-- data. Atlases that mix kinds take the kind of the whole texture; the per-
-- texel gloss guess still modulates within a kind.

local MC = {}

MC.KIND_IDS = { stone = 0, metal = 1, water = 2, glass = 3, wood = 4, ground = 5, person = 6, pokemon = 7, panel = 8,
  foliage = 9 } -- gfxperf2: foliage (no shader branch of its own: matte, no reflections, no parallax)
MC.KIND_NAMES = {}
for k, v in pairs(MC.KIND_IDS) do MC.KIND_NAMES[v] = k end

-- rough (< 0: keep the per-texel guess), metal, spec (highlight scale),
-- sheen, nrm (share of the surface map's normal), pom (parallax allowed),
-- relief (baked relief allowed), refl (< 0: keep round 5's rule)
MC.KIND = {
  stone   = { rough = -1,   metal = 0,   spec = 1.0,  sheen = 0,    nrm = 1.0,  pom = 1, relief = 1,   refl = -1 },
  metal   = { rough = 0.25, metal = 1,   spec = 1.0,  sheen = 0,    nrm = 0.6,  pom = 0, relief = 0.5, refl = 0.8 },
  panel   = { rough = 0.4,  metal = 0.6, spec = 1.0,  sheen = 0,    nrm = 1.0,  pom = 1, relief = 1,   refl = 0.3 },
  water   = { rough = 0.05, metal = 0,   spec = 1.6,  sheen = 0,    nrm = 0,    pom = 0, relief = 0,   refl = 1.0 },
  glass   = { rough = 0.08, metal = 0,   spec = 1.3,  sheen = 0,    nrm = 0,    pom = 0, relief = 0,   refl = 0.6 },
  wood    = { rough = 0.62, metal = 0,   spec = 0.6,  sheen = 0,    nrm = 1.0,  pom = 1, relief = 1,   refl = 0.1 },
  ground  = { rough = 0.92, metal = 0,   spec = 0.35, sheen = 0,    nrm = 0.8,  pom = 1, relief = 1,   refl = 0 },
  person  = { rough = 0.6,  metal = 0,   spec = 0.7,  sheen = 1.0,  nrm = 0.45, pom = 0, relief = 0,   refl = 0 },
  pokemon = { rough = 0.72, metal = 0,   spec = 0.45, sheen = 0.25, nrm = 0.3,  pom = 0, relief = 0,   refl = 0 },
  foliage = { rough = 0.85, metal = 0,   spec = 0.3,  sheen = 0,    nrm = 0.3,  pom = 0, relief = 0,   refl = 0 }, -- gfxperf2
}

MC.LAB_ROOMS = { "labo", "garage" }
MC.FOLIAGE_A = 0.75 -- gfxperf2: a translucent part whose texture's mean alpha is below this is a cut-out card, not glass
-- gfxperf3: MODELS whose untextured see-through parts are foliage, not glass (by model, never by colour: M1_out's
-- disc room has the same grey 0.70 / alpha 0.50 parts as real panes). The grove's 62 "glass" glints (KIND probe,
-- GP2_KINDS + owner) were all the Mt. Battle bush pieces' untextured translucent parts (plus/assets/Pieces cut models
-- "piece:mt_battle.bush_a..e", 10/5/9/4/11 of the 39 owners logged). Pieces.cutModel calls MC.tagPiece.
MC.FOLIAGE_PIECES = { ["mt_battle.bush_a"] = true, ["mt_battle.bush_b"] = true, ["mt_battle.bush_c"] = true,
  ["mt_battle.bush_d"] = true, ["mt_battle.bush_e"] = true }
function MC.tagPiece(ref, mesh) -- -> parts tagged (part.ngKind = "foliage": MC.kindOf honours it first)
  if not (ref and MC.FOLIAGE_PIECES[ref] and mesh and mesh.parts) then return 0 end
  local n = 0
  for _, p in ipairs(mesh.parts) do
    if p.translucent and p.image == nil and p.ngKind == nil then p.ngKind = "foliage"; n = n + 1 end
  end
  return n
end

-- ---- pure helpers (tests) ------------------------------------------------------------------------
-- mean colour -> hue (degrees), saturation (max - min) / max, luminance
function MC.hsl(r, g, b)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local lum = 0.299 * r + 0.587 * g + 0.114 * b
  local sat = mx > 1e-4 and (mx - mn) / mx or 0
  local h = 0
  local d = mx - mn
  if d > 1e-6 then
    if mx == r then h = 60 * (((g - b) / d) % 6)
    elseif mx == g then h = 60 * ((b - r) / d + 2)
    else h = 60 * ((r - g) / d + 4) end
  end
  return h, sat, lum
end

local function inRange(x, a, b) return x and x >= a and x <= b end

-- info: { env, pokemon, sphere, hasEnv, translucent, blend, mask, alpha, tint = {r,g,b},
--         repeatWrap, hasImage, stats = { r, g, b, hue, sat, lum, std }, room, tiled (true/false/nil) }
-- -> kind name
function MC.classify(info)
  if not info.env then return info.pokemon and "pokemon" or "person" end
  if info.sphere or info.hasEnv then return "metal" end
  local s = info.stats
  if info.translucent and info.blend ~= "add" and not info.mask and (info.alpha or 1) < 0.92 then
    local t = info.tint or { 1, 1, 1 }
    local blue = (t[3] - t[1] >= 0.15) or (s and (s.b - s.r) >= 0.06) or false
    if blue and (info.repeatWrap or not info.hasImage) then return "water" end
    -- glass: a light, grey pane (dark see-through parts are shading decals)
    local tl = 0.299 * t[1] + 0.587 * t[2] + 0.114 * t[3]
    if not info.hasImage and tl >= 0.5 then return "glass" end
    -- gfxperf2: a CUT-OUT card (mean texel alpha under FOLIAGE_A: leaves, grass, decals) is not a pane: its mean colour
    -- is washed out by the clear texels' grey, so it read as glass and glinted (the grove's pale cyan leaves)
    if s and s.sat < 0.2 and s.lum * tl >= 0.5 and (s.a or 1) < MC.FOLIAGE_A then return "foliage" end
    if s and s.sat < 0.2 and s.lum * tl >= 0.5 then return "glass" end
  end
  if s then
    local room = tostring(info.room or ""):lower()
    local lab = false
    for _, k in ipairs(MC.LAB_ROOMS) do if room:find(k, 1, true) then lab = true end end
    if lab and s.sat < 0.2 and s.lum > 0.2 and s.lum < 0.9 then return "panel" end
    if inRange(s.hue, 12, 42) and inRange(s.sat, 0.35, 0.85) and inRange(s.lum, 0.1, 0.5) and info.tiled ~= true then return "wood" end
    if info.tiled == false and inRange(s.hue, 20, 65) and inRange(s.sat, 0.15, 0.7) and inRange(s.lum, 0.35, 0.92) then return "ground" end
  end
  return "stone"
end

-- the uniforms of a kind: P (rough, metal, spec, sheen), Q (id, nrm, pom, relief), R (refl)
-- ngdefault2: one answer per kind and settings table (was two new tables per part drawn; callers only read them)
local uniCache = setmetatable({}, { __mode = "k" })
local NOEFF = {}
function MC.uniforms(kind, eff)
  local byEff = uniCache[eff or NOEFF]
  if not byEff then byEff = {}; uniCache[eff or NOEFF] = byEff end
  local hit = byEff[kind or "?"]
  if hit and hit.k == (MC.KIND[kind] or MC.KIND.stone) then return hit[1], hit[2], hit[3] end
  local P, Q, R = MC.uniformsFresh(kind, eff)
  byEff[kind or "?"] = { P, Q, R, k = MC.KIND[kind] or MC.KIND.stone }
  return P, Q, R
end
function MC.uniformsFresh(kind, eff) -- ngdefault2: (the old MC.uniforms)
  local k = MC.KIND[kind] or MC.KIND.stone
  local id = MC.KIND_IDS[kind] or 0
  local nrm = k.nrm
  if (kind == "person" or kind == "pokemon") and eff and eff.ngCharDetail == "off" then nrm = 0 end
  local sheen = k.sheen
  if eff and eff.ngCharDetail ~= "sheen" then sheen = 0 end
  return { k.rough, k.metal, k.spec, sheen }, { id, nrm, k.pom, k.relief }, k.refl
end

-- ---- run time ------------------------------------------------------------------------------------
MC.stats = setmetatable({}, { __mode = "k" })     -- img -> stats | "pending"
MC.queue = {}
MC.partKind = setmetatable({}, { __mode = "k" })  -- part -> { kind, final }
MC.counts = {}
local pokeSets = setmetatable({}, { __mode = "k" })

-- the POKeMON model files listed by a cache index
function MC.pokemonFiles(index)
  if type(index) ~= "table" then return {} end
  local s = pokeSets[index]
  if s then return s end
  s = {}
  for _, r in ipairs(index.pokemon or {}) do if type(r) == "table" and r.file then s[r.file] = true end end
  pokeSets[index] = s
  return s
end

local function ownerIndex(owner)
  if type(owner) ~= "table" then return nil end
  return owner.index or (type(owner.f) == "table" and owner.f.index) or nil
end

function MC.isPokemon(st, model)
  local file = model and model._gfxFile
  if not file then return false end
  return MC.pokemonFiles(ownerIndex(st and st.owner))[file] == true
end

-- the part being drawn: CmdlMesh.draw calls setTexture once per part, in order
function MC.partFor(st, img)
  local list = st and st.drawParts
  if not list and st and st.drawModel then
    list = st.drawSortPending and st.drawModel.sorted or st.drawModel.parts
    if list and st.drawPass and MC.PASS_FIX ~= false then list = require("src.colosseum.render.XluPass77").filter(list, st.drawPass) end -- pbr3 (r3b): a one-pass draw (the room's XLU parts after the actors) binds that pass's parts only; the whole list put every translucent part out of step (it took the kind of the first part with its image)
    st.drawParts = list
  end
  if not list then return nil end
  st.drawPartIx = (st.drawPartIx or 0) + 1
  local p = list[st.drawPartIx]
  if p and p.image == img then return p end
  -- out of step (another draw in between): look it up by the image
  for _, q in ipairs(list) do if q.image == img then return q end end
  return nil
end

function MC.statsOf(img)
  local s = MC.stats[img]
  if type(s) == "table" then return s end
  if s == nil and img then
    MC.stats[img] = "pending"
    MC.queue[#MC.queue + 1] = img
  end
  return nil
end

-- the kind of a part (cached once everything it depends on is known)
function MC.kindOf(st, part, img)
  if st and st.forceKind then return st.forceKind end -- round 7: menu 3D pictures (GfxPreview7)
  if part and part.ngKind and MC.KIND[part.ngKind] then return part.ngKind end -- build2: a part that names its own kind (COLOSSEUM+ outpost pieces: their textures' names, plus/outpost/Outpost.tagKinds)
  local c = part and MC.partKind[part]
  local envDraw = st and st.drawEnv and true or false
  if c and c.final and c.env == envDraw then return c.kind end
  local stats = img and MC.statsOf(img) or nil
  local H = package.loaded["src.colosseum.render.gfx.GfxHeight"]
  local rec = img and H and H.maps[img]
  local tiled
  if type(rec) == "table" and rec.vote then tiled = rec.vote.tiled end
  -- (GfxMaterial swaps an encoded diffuse in while the model draws: the plain one is _gxPlain)
  local diff = part and ((part.gxDiffuse and part.diffuse == part.gxDiffuse and part._gxPlain) or part.diffuse)
  local info = {
    env = envDraw, pokemon = (not envDraw) and MC.isPokemon(st, st and st.drawModel) or false,
    sphere = part and part.sphere == 1, hasEnv = part and part.env ~= nil, translucent = part and part.translucent,
    blend = part and part.blend, mask = part and part.mask, alpha = diff and diff[4] or 1,
    tint = diff, repeatWrap = part and (part.wrapS == "repeat" or part.wrapT == "repeat"),
    hasImage = img ~= nil, stats = stats, room = st and st.roomName, tiled = tiled,
  }
  local kind = MC.classify(info)
  do local okX, XK = pcall(require, "src.colosseum.render.gfx.GfxXdKinds"); if okX then kind = XK.apply(st, part, info, kind) end end -- pbr3 (r3b): XD's glass walls / metal grating (render/gfx/GfxXdKinds)
  local final = (img == nil or stats ~= nil) and (not envDraw or img == nil or type(rec) == "table" or rec == false)
  if part then MC.partKind[part] = { kind = kind, final = final, env = envDraw } end
  MC.counts[kind] = (MC.counts[kind] or 0) + 1
  return kind
end

-- texture statistics: a 16 x 16 linear reduction read back (call at a frame's start)
local small
function MC.measure(img)
  local G = love.graphics
  small = small or G.newCanvas(16, 16, { dpiscale = 1 })
  G.push("all")
  G.setCanvas(small)
  G.clear(0, 0, 0, 0)
  G.setShader()
  G.setBlendMode("replace", "premultiplied")
  G.setColor(1, 1, 1, 1)
  G.origin()
  local fm, fx = img:getFilter()
  pcall(img.setFilter, img, "linear", "linear")
  local w, h = img:getDimensions()
  G.draw(img, 0, 0, 0, 16 / w, 16 / h)
  pcall(img.setFilter, img, fm, fx)
  G.pop()
  local d = small:newImageData()
  local sr, sg, sb, sa, sl, sl2 = 0, 0, 0, 0, 0, 0
  for y = 0, 15 do
    for x = 0, 15 do
      local r, g, b, a = d:getPixel(x, y)
      local l = 0.299 * r + 0.587 * g + 0.114 * b
      sr, sg, sb, sa, sl, sl2 = sr + r, sg + g, sb + b, sa + a, sl + l, sl2 + l * l
    end
  end
  d:release()
  local n = 256
  local r, g, b = sr / n, sg / n, sb / n
  local hue, sat, lum = MC.hsl(r, g, b)
  local ml = sl / n
  return { r = r, g = g, b = b, a = sa / n, hue = hue, sat = sat, lum = lum, std = math.sqrt(math.max(sl2 / n - ml * ml, 0)) }
end

function MC.update(budgetMs)
  if #MC.queue == 0 then return 0 end
  local t0 = love.timer.getTime()
  local n = 0
  while #MC.queue > 0 do
    local img = table.remove(MC.queue, 1)
    if MC.stats[img] == "pending" then
      local ok, s = pcall(MC.measure, img)
      MC.stats[img] = ok and s or false
      if not ok then MC.lastError = tostring(s) end
      n = n + 1
    end
    if (love.timer.getTime() - t0) * 1000 >= (budgetMs or 2) then break end
  end
  return n
end

function MC.forget()
  MC.partKind = setmetatable({}, { __mode = "k" })
end

-- ---- install: tag model files (CmdlMesh.load) ---------------------------------------------------
function MC.install()
  if MC.installed then return true end
  MC.installed = true
  local okC, CM = pcall(require, "src.colosseum.render.CmdlMesh")
  if okC and CM and CM.load then
    local oLoad = CM.load
    CM.load = function(cache, file, ...)
      local obj, e = oLoad(cache, file, ...)
      if type(obj) == "table" then obj._gfxFile = file end
      return obj, e
    end
  end
  return true
end

return MC
