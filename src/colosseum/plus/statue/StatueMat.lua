-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-STATUES-1 ("-- cpstat1"): the STATUE MATERIAL. A disc POKeMON model drawn as a statue: its own
-- textures are never shown; every part takes the family's colour x a small procedural grain (stone grain, marble veins,
-- bronze patina, brushed metal, sandstone strata, frost, wood grain, panel seams), lit by a key / fill light set in the
-- model's space, with a sphere-map sheen added on top (metal / gold / ice / glass reflections; a soft rim at grazing
-- angles for every family). Ice and crystal are slightly see-through (depth still written, so no inner faces show).
-- Works with render/CmdlMesh's own shader: only the parts' material fields are swapped for the draw and put back after
-- (the mesh is shared with any other actor of the same model). Textures are made once per family (love.image; 64 px).
local M = {}
M.stats = { draws = 0, made = 0 }

-- col = diffuse (0..1, a = alpha), env = sheen strength, tint = the sheen's colour, amb / key = light levels, grain = texture kind
M.FAM = {
  stone    = { col = { 0.66, 0.64, 0.6, 1 }, env = 0.10, tint = { 1, 1, 1 }, amb = 0.46, key = 0.62, grain = "speckle" },
  marble   = { col = { 0.94, 0.92, 0.88, 1 }, env = 0.24, tint = { 1, 0.98, 0.94 }, amb = 0.52, key = 0.56, grain = "veins" },
  bronze   = { col = { 0.66, 0.43, 0.24, 1 }, env = 0.42, tint = { 1, 0.78, 0.5 }, amb = 0.42, key = 0.66, grain = "patina" },
  steel    = { col = { 0.6, 0.64, 0.7, 1 }, env = 0.55, tint = { 0.86, 0.92, 1 }, amb = 0.4, key = 0.62, grain = "brushed" },
  gold     = { col = { 0.96, 0.74, 0.28, 1 }, env = 0.62, tint = { 1, 0.86, 0.5 }, amb = 0.42, key = 0.66, grain = "fine" },
  sand     = { col = { 0.86, 0.72, 0.52, 1 }, env = 0.06, tint = { 1, 0.95, 0.85 }, amb = 0.5, key = 0.6, grain = "strata" },
  ice      = { col = { 0.74, 0.9, 1.0, 0.82 }, env = 0.55, tint = { 0.85, 0.95, 1 }, amb = 0.58, key = 0.5, grain = "frost" },
  crystal  = { col = { 0.74, 0.6, 0.96, 0.85 }, env = 0.5, tint = { 0.95, 0.88, 1 }, amb = 0.55, key = 0.5, grain = "fine" },
  obsidian = { col = { 0.2, 0.18, 0.24, 1 }, env = 0.5, tint = { 0.8, 0.82, 1 }, amb = 0.4, key = 0.5, grain = "speckle" },
  wood     = { col = { 0.58, 0.42, 0.28, 1 }, env = 0.05, tint = { 1, 0.9, 0.75 }, amb = 0.46, key = 0.62, grain = "wood" },
  alloy    = { col = { 0.38, 0.42, 0.48, 1 }, env = 0.45, tint = { 0.55, 0.95, 1 }, amb = 0.42, key = 0.6, grain = "panel" },
}
M.ORDER = { "stone", "marble", "bronze", "steel", "gold", "sand", "ice", "crystal", "obsidian", "wood", "alloy" }

function M.spec(fam) return M.FAM[fam] or M.FAM.stone end
-- cpstat2: a PURIFIED statue (Orre Outpost decor) - the family's material with a violet sheen / rim (the Shadow it was, calm now)
M.SHADOW_TINT = { 0.78, 0.5, 1.0 }
M.SHADOW_RIM = 0.35 -- extra sheen strength (the rim term grows with it)
local shadowSpec = {}
function M.specOf(fam, shadow)
  if not shadow then return M.spec(fam) end
  local k = tostring(fam)
  if not shadowSpec[k] then
    local b = M.spec(fam)
    local o = {}
    for kk, v in pairs(b) do o[kk] = v end
    local t = M.SHADOW_TINT
    o.tint = { (b.tint[1] + t[1] * 2) / 3, (b.tint[2] + t[2] * 2) / 3, (b.tint[3] + t[3] * 2) / 3 }
    o.env = math.min(1, b.env + M.SHADOW_RIM)
    shadowSpec[k] = o
  end
  return shadowSpec[k]
end

-- pure (tests): the grain value (0..1 brightness, plus an optional colour) of a family's texture at pixel (x, y)
local function hash(x, y, s) local n = math.sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453; return n - math.floor(n) end
local function vnoise(x, y, s)
  local xi, yi = math.floor(x), math.floor(y)
  local xf, yf = x - xi, y - yi
  local a, b = hash(xi, yi, s), hash(xi + 1, yi, s)
  local c, d = hash(xi, yi + 1, s), hash(xi + 1, yi + 1, s)
  local u, v = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
  return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v
end
function M.grain(kind, x, y)
  if kind == "speckle" then local n = 0.86 + 0.12 * vnoise(x * 0.3, y * 0.3, 1); local h = hash(x, y, 2); if h < 0.05 then n = n - 0.14 elseif h > 0.95 then n = n + 0.1 end; return n
  elseif kind == "veins" then local v = math.abs(math.sin(x * 0.12 + y * 0.05 + 3 * vnoise(x * 0.07, y * 0.07, 3))); return 0.84 + 0.16 * math.min(1, v * 3)
  elseif kind == "patina" then local p = vnoise(x * 0.12, y * 0.12, 4); if p > 0.66 then return 0.92, { 0.6, 1.25, 1.05 } end; return 0.88 + 0.1 * vnoise(x * 0.5, y * 0.08, 5)
  elseif kind == "brushed" then return 0.88 + 0.1 * vnoise(x * 0.05, y * 1.3, 6)
  elseif kind == "fine" then return 0.9 + 0.1 * vnoise(x * 0.4, y * 0.4, 7)
  elseif kind == "strata" then return 0.84 + 0.1 * math.sin(y * 0.55 + 2 * vnoise(x * 0.05, y * 0.1, 8)) + 0.04 * hash(x, y, 9)
  elseif kind == "frost" then return 0.86 + 0.14 * vnoise(x * 0.2, y * 0.05, 10)
  elseif kind == "wood" then local n = 0.82 + 0.12 * math.sin(x * 0.9 + 4 * vnoise(x * 0.1, y * 0.02, 11)); if x % 16 == 0 then n = n * 0.75 end; return n
  elseif kind == "panel" then local n = 0.9 + 0.06 * vnoise(x * 0.05, y * 1.1, 12); if x % 32 == 0 or y % 32 == 0 then n = n * 0.68 end; return n end
  return 1
end

-- pure (tests): the sheen sphere map at (u, v) in 0..1 - a top highlight, a soft horizon band and a rim at the edge
function M.envAt(u, v, strength, tint)
  local dx, dy = u * 2 - 1, v * 2 - 1
  local r = math.sqrt(dx * dx + dy * dy)
  local top = math.max(0, 1 - ((dx + 0.25) ^ 2 + (dy + 0.45) ^ 2) * 5) -- the key light's highlight, up and to the left
  local band = math.max(0, 1 - math.abs(dy - 0.1) * 4) * 0.35
  local rim = math.max(0, (r - 0.72) / 0.28) ^ 2 * 0.8
  local k = math.min(1, (top + band) * strength + rim * (0.25 + strength * 0.5))
  return k * tint[1], k * tint[2], k * tint[3]
end

local tex, env = {}, {}
local function grainImage(fam)
  if tex[fam] ~= nil then return tex[fam] or nil end
  local ok, img = pcall(function()
    local sp = M.spec(fam)
    local d = love.image.newImageData(64, 64)
    d:mapPixel(function(x, y)
      local g, c = M.grain(sp.grain, x, y)
      c = c or { 1, 1, 1 }
      return math.min(1, g * c[1]), math.min(1, g * c[2]), math.min(1, g * c[3]), 1
    end)
    local im = love.graphics.newImage(d)
    im:setWrap("repeat", "repeat")
    return im
  end)
  tex[fam] = ok and img or false
  if ok then M.stats.made = M.stats.made + 1 end
  return tex[fam] or nil
end
local function envImage(fam, shadow)
  local key = shadow and (tostring(fam) .. "#sh") or fam -- cpstat2: the purified variant's own sheen map
  if env[key] ~= nil then return env[key] or nil end
  local ok, img = pcall(function()
    local sp = M.specOf(fam, shadow) -- cpstat2
    local d = love.image.newImageData(64, 64)
    d:mapPixel(function(x, y) local r, g, b = M.envAt((x + 0.5) / 64, (y + 0.5) / 64, sp.env, sp.tint); return r, g, b, 1 end)
    return love.graphics.newImage(d)
  end)
  env[key] = ok and img or false -- cpstat2 (key)
  return env[key] or nil
end

-- pure (tests): the light set in model space for an actor turned by `facing` degrees: key from up-front-left, a cool fill
-- from behind-right (the statue reads as carved even in a flat room light)
function M.lights(fam, facing)
  local sp = M.spec(fam)
  local r = math.rad(-(facing or 0))
  local c, s = math.cos(r), math.sin(r)
  local function rot(x, y, z) local n = math.sqrt(x * x + y * y + z * z); x, y, z = x / n, y / n, z / n; return { c * x + s * z, y, -s * x + c * z } end
  local k = rot(-0.45, 0.8, 0.55)
  local fl = rot(0.6, 0.25, -0.75)
  local a = sp.amb
  return { amb = { a, a, a * 1.02 }, inf = { { k[1], k[2], k[3], sp.key, sp.key * 0.98, sp.key * 0.94 }, { fl[1], fl[2], fl[3], 0.22, 0.24, 0.28 } } }
end

-- cpstat2 (+ the gx* fields): HOVER-1's leftover "Porygon2's red face part keeps its colour". The GAME RULES material path
-- (render/gfx/GfxMaterial.with) re-encodes each part's diffuse with the part's GX colour source (gxCode): a VERTEX-source
-- material (code cs = 2) takes the VERTEX colour and ignores the diffuse altogether - Porygon2's face part carries its red in
-- its vertex colours, so the family colour never reached it. For the statue draw every encoded part's source is set to the
-- MATERIAL colour + material alpha (code 1 + 3 x 1 = 4) and put back after (with GfxMaterial's cached encode fields).
M.GX_CONST = 4
local KEYS = { "image", "diffuse", "env", "envOp", "sphere", "translucent", "blend", "diffuseLit", "mask", "uvScale", "uvOffset", "tev", "layers", "noTexAlpha", "alphaCut", "zRec", "xluZ", "noZUpdate",
  "gxCode", "gxDiffuse", "_gxPlain", "_gxR", "_gxG", "_gxB", "_gxA" } -- cpstat2: + gx*
M.stats.gxForced = 0

-- draw one statue actor (FieldActor fields: m, clip, frame, facing, world()) in the family's material
function M.draw(a, vp, view, opts, fam, shadow)
  local mesh = a.m and a.m.mesh
  if not mesh then return 0 end
  local MM = require("src.colosseum.render.ModelMesh") -- (mul4, as field/FieldActor)
  if mesh.skin then mesh:setPose(a.clip, a.frame) end
  local sp = M.specOf(fam, shadow) -- cpstat2: + the purified variant
  local w = a:world()
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.view = MM.mul4(view, w)
  o.lights = M.lights(fam, a.facing)
  o.noSort, o.lambert, o.texMatrix, o.lights19, o.lights39 = true, 0, true, nil, nil
  local img, ei = grainImage(fam), envImage(fam, shadow) -- cpstat2: + shadow
  local saved = {}
  do local GM = package.loaded["src.colosseum.render.gfx.GfxMaterial"]; if GM and GM.with and mesh._gxList == nil then pcall(GM.with, mesh, function() end) end end -- cpstat2: the encoded-part list built from the model's OWN fields first (it is cached)
  local col = sp.col
  local alpha = col[4] or 1
  for i, p in ipairs(mesh.parts or {}) do
    local sv = {}
    for _, k in ipairs(KEYS) do sv[k] = p[k] end
    saved[i] = sv
    p.image = img
    p.diffuse = { col[1], col[2], col[3], alpha }
    p.env, p.envOp, p.sphere = ei, ei and 7 or 0, 0
    p.translucent = alpha < 1
    p.blend, p.diffuseLit, p.mask = nil, true, false
    p.uvScale, p.uvOffset = { 3, 3 }, { 0, 0 }
    p.tev, p.layers, p.noTexAlpha = nil, nil, nil
    p.alphaCut, p.zRec, p.xluZ, p.noZUpdate = 0.02, nil, true, nil
    if M.GX_FIX ~= false and p.gxCode and p.gxCode ~= 0 then -- cpstat2 (M.GX_FIX = false: the old draw, for before / after frames): the material colour, never the vertex colour (GfxMaterial re-encodes it from this)
      if p.gxCode ~= M.GX_CONST then M.stats.gxForced = M.stats.gxForced + 1 end
      p.gxCode, p.gxDiffuse, p._gxPlain = M.GX_CONST, nil, nil
    end
  end
  local ok, r = pcall(mesh.draw, mesh, MM.mul4(vp, w), o)
  for i, p in ipairs(mesh.parts or {}) do
    local sv = saved[i]
    if sv then for _, k in ipairs(KEYS) do p[k] = sv[k] end end
  end
  M.stats.draws = M.stats.draws + 1
  if not ok then error(r, 0) end
  return r
end

return M
