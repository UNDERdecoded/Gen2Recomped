-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 5: the terrain's ORIGINAL surface textures
-- (COLOSSEUM_PLUS.md 15.9.2, CLEAN REMASTER). Nothing here comes from the
-- disc: four tileable detail maps are generated from code (seeded, periodic
-- value noise / Voronoi cracks), painted low-frequency and DE-LIT (no baked
-- light or AO), near-neutral in colour, so the light set does the shading and
-- the per-vertex material colour (Terrain's blended palette) gives the hue:
--   1 sand     soft wind ripples + fine grain
--   2 hardpan  cracked crust (Voronoi edges, two scales) + mottling
--   3 road     packed gravel: speckles + faint wheel streaks along v (the road runs along +z)
--   4 rock     strata-like bands + speckle + a few cracks
-- 256 x 256 RGBA each, mean brightness ~TerrainTex.MEAN (Terrain divides the
-- palette by it). Built once per process (about 0.1-0.3 s with JIT on);
-- the images are handed to CmdlMesh through a tiny texCache (`TT.cache()`),
-- never through the disc's TexCache.

local TT = {}
TT.SIZE = 256
TT.MEAN = 0.86
TT.NAMES = { [1] = "plusroadtex_sand", [2] = "plusroadtex_hardpan", [3] = "plusroadtex_road", [4] = "plusroadtex_rock" }
TT.UV_UNITS = 128 -- one tile covers 128 u (2 texels per unit, 15.9.2 near-road density)
-- round 6: per kind (sand, hardpan, road, rock); the hardpan's plates tile over a wider span so its
-- repeat is not read as a grid; UVs are in ROAD units (the road's grain runs along it on a turned segment)
TT.UV_UNITS_K = { [1] = 128, [2] = 352, [3] = 128, [4] = 192 }
TT.UV_UNITS_K[2] = 480 -- road7: the crust's plates larger again (its cracks are patchy now: no grid read)
-- polish5: kind 5 SNOW (the Northreach, COLOSSEUM_PLUS.md 15.23): a segment maps its sand / hardpan kinds to it
-- (terrain.texk, road/Terrain) - wind-smoothed snow with soft sastrugi, fine grain and a sparkle, no cracks
TT.NAMES[5] = "plusroadtex_snow"
TT.UV_UNITS_K[5] = 224
TT.NAMES[6], TT.UV_UNITS_K[6] = "plusroadtex_grass", 160 -- offroad1: kind 6 GRASS (green / forest ground wore the sand's ripples; road/RoadOffroad1.grassTexel)
TT.NAMES[7] = "plusroadtex_cover" -- offroad3: the ground-cover atlas (tufts, stalks, scrub, pebbles; alpha = shape; road/RoadOffroad1.coverTexel)
TT.stats = { builds = 0, ms = 0 }

local floor, sin, sqrt, abs, pi = math.floor, math.sin, math.sqrt, math.abs, math.pi

-- integer hash -> [0, 1) (exact in doubles, JIT on or off)
local function hash(ix, iy, seed)
  local h = (ix * 73856093 + iy * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271 + iy % 977) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
TT.hash = hash

local function smooth(t) return t * t * (3 - 2 * t) end

-- periodic value noise: `cells` lattice cells across the tile (wraps -> tileable)
function TT.pnoise(u, v, cells, seed)
  local fx, fy = u * cells, v * cells
  local ix, iy = floor(fx), floor(fy)
  local tx, ty = smooth(fx - ix), smooth(fy - iy)
  local x0, y0, x1, y1 = ix % cells, iy % cells, (ix + 1) % cells, (iy + 1) % cells
  local a, b = hash(x0, y0, seed), hash(x1, y0, seed)
  local c, d = hash(x0, y1, seed), hash(x1, y1, seed)
  local top = a + (b - a) * tx
  return top + ((c + (d - c) * tx) - top) * ty
end

-- periodic Voronoi: distance to the nearest cell edge (F2 - F1), in cell units
function TT.cracks(u, v, cells, seed)
  local fx, fy = u * cells, v * cells
  local ix, iy = floor(fx), floor(fy)
  local d1, d2 = 9, 9
  for oy = -1, 1 do
    for ox = -1, 1 do
      local cx, cy = ix + ox, iy + oy
      local wx, wy = cx % cells, cy % cells
      local px = cx + 0.15 + 0.7 * hash(wx, wy, seed)
      local py = cy + 0.15 + 0.7 * hash(wx, wy, seed + 17)
      local d = sqrt((fx - px) ^ 2 + (fy - py) ^ 2)
      if d < d1 then d2 = d1; d1 = d elseif d < d2 then d2 = d end
    end
  end
  return d2 - d1
end

local function clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end

-- smoothstep from e0 to e1 (either order), clamped
local function sstep01(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end

-- the brightness (and a small warm / cool tint) of texel (u, v) in [0,1) of kind k
function TT.texel(k, u, v)
  local P = TT.pnoise
  if k == 1 then -- sand: wind ripples bending with a low noise, grain
    local warp = P(u, v, 4, 31) * 2.2 + P(u, v, 8, 32) * 0.6
    local rip = sin(2 * pi * (v * 9 + u * 2 + warp))
    local l = 0.88 + 0.045 * rip + 0.05 * (P(u, v, 64, 33) - 0.5) + 0.03 * (hash(floor(u * 256) % 256, floor(v * 256) % 256, 34) - 0.5)
      + 0.04 * (P(u, v, 6, 35) - 0.5)
    return l, 1.0, 0.99, 0.97
  elseif k == 2 then -- hardpan (round 6: less regular): two plate networks of different size, each
    -- shown only where its own noise mask is high (plates big here, small there, cracks that stop),
    -- a crack width that varies along the crack, a three-scale domain warp, hairlines in patches
    local wu = u + 0.05 * (P(u, v, 3, 45) - 0.5) + 0.02 * (P(u, v, 9, 46) - 0.5) + 0.006 * (P(u, v, 29, 145) - 0.5)
    local wv = v + 0.05 * (P(u, v, 3, 47) - 0.5) + 0.02 * (P(u, v, 9, 48) - 0.5) + 0.006 * (P(u, v, 29, 146) - 0.5)
    local mA = P(u, v, 3, 141)
    local mB = 1 - mA
    local eA = TT.cracks(wu, wv, 5, 41) + 0.09 * sstep01(0.55, 0.2, mA)
    local eB = TT.cracks(wu * 1.0, wv, 9, 42) + 0.09 * sstep01(0.6, 0.25, mB)
    local e = math.min(eA, eB)
    local width = 0.022 + 0.03 * P(u, v, 11, 49)
    local l = 0.89 + 0.07 * (P(u, v, 4, 43) - 0.5) + 0.035 * (P(u, v, 40, 44) - 0.5) + 0.02 * (P(u, v, 2, 143) - 0.5)
    -- road7 (user leftover: "the desert ground's hexagonal crack texture dominates every outpost / road shot"): the plate
    -- edges show only in PATCHES (a low noise mask), shallower, so the crust reads as mottled ground with cracked spots
    local patch = sstep01(0.25, 0.75, 0.5 + 0.4 * sin(2 * pi * u + 1.3) * sin(2 * pi * v + 0.4) + 0.8 * (P(u, v, 2, 148) - 0.18)) * (0.7 + 0.3 * P(u, v, 6, 149))
    if e < width then l = l - (0.12 + 0.1 * P(u, v, 13, 144)) * (1 - e / width) ^ 1.5 * patch end
    local e3 = TT.cracks(wu, wv, 21, 142)
    if e3 < 0.025 and P(u, v, 5, 147) > 0.58 then l = l - 0.04 * (1 - e3 / 0.025) * patch end
    l = l + 0.03 * (P(u, v, 7, 150) - 0.5) -- (more mottling where the cracks went)
    return l, 1.0, 0.98, 0.96
  elseif k == 3 then -- road: packed dirt and fine gravel, speckles, soft patches
    local s = hash(floor(u * 256) % 256, floor(v * 256) % 256, 51)
    local l = 0.84 + 0.07 * (P(u, v, 24, 52) - 0.5) + 0.05 * (P(u, v, 3, 54) - 0.5) + (s > 0.95 and 0.08 or (s < 0.05 and -0.1 or 0))
    return l, 0.99, 0.99, 1.0
  elseif k == 5 then -- polish5: SNOW - broad soft undulation, wind sastrugi (bent, patchy), fine grain, a sparkle; cool white
    local warp = P(u, v, 3, 71) * 2.0 + P(u, v, 7, 72) * 0.5
    local sas = sin(2 * pi * (v * 7 + u * 1.6 + warp))
    local patch = sstep01(0.35, 0.8, P(u, v, 3, 73))
    local l = 0.9 + 0.05 * (P(u, v, 2, 74) - 0.5) + 0.017 * sas * patch + 0.02 * (P(u, v, 20, 75) - 0.5) + 0.012 * (P(u, v, 48, 76) - 0.5)
    local s1 = hash(floor(u * 256) % 256, floor(v * 256) % 256, 77)
    if s1 > 0.992 then l = l + 0.07 elseif s1 < 0.004 then l = l - 0.03 end
    return l, 0.98, 0.99, 1.0
  elseif k == 6 then return require("src.colosseum.plus.road.RoadOffroad1").grassTexel(TT, u, v) -- offroad1: grass blades, clumps, tufts
  elseif k == 7 then return require("src.colosseum.plus.road.RoadOffroad1").coverTexel(TT, u, v) -- offroad3: the ground-cover atlas
  else -- rock: strata bands, speckle, cracks
    local band = sin(2 * pi * (v * 5 + P(u, v, 3, 61) * 1.4))
    local l = 0.85 + 0.06 * band + 0.06 * (P(u, v, 16, 62) - 0.5) + 0.04 * (hash(floor(u * 256) % 256, floor(v * 256) % 256, 63) - 0.5)
    local e = TT.cracks(u, v, 5, 64)
    if e < 0.04 then l = l - 0.22 * (1 - e / 0.04) end
    return l, 1.0, 0.97, 0.95
  end
end

-- ImageData for kind k (memoised per process)
TT._data = {}
function TT.imageData(k)
  local d = TT._data[k]
  if d then return d end
  d = TT.prewarmTake(k) -- road9: built on a thread at the + session's start
  if d then TT._data[k] = d; return d end
  if k == 7 then local F1 = require("src.colosseum.plus.road.Foliage1"); if F1.ON then d = F1.atlasData(); TT._data[k] = d; return d end end -- foliage1: the redrawn ground-cover atlas (512 px, 16 plants; road/Foliage1)
  local t0 = love.timer.getTime()
  local N = TT.SIZE
  d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local l, r, g, b, a = TT.texel(k, x / N, y / N)
    return clamp01(l * r), clamp01(l * g), clamp01(l * b), a or 1 -- offroad3: + alpha (the cover atlas; the land maps return none = 1)
  end)
  TT._data[k] = d
  TT.stats.builds = TT.stats.builds + 1
  TT.stats.ms = TT.stats.ms + (love.timer.getTime() - t0) * 1000
  return d
end

-- mean brightness of a generated map (tests / the palette check)
function TT.mean(k, n)
  n = n or 32
  local s = 0
  for y = 0, n - 1 do for x = 0, n - 1 do s = s + (TT.texel(k, (x + 0.5) / n, (y + 0.5) / n)) end end
  return s / (n * n)
end

-- the images (created once per process; mipmapped, repeat-wrapped)
TT._img = {}
function TT.image(k)
  local i = TT._img[k]
  if i then return i end
  if k == 7 and require("src.colosseum.plus.road.Foliage1").ON then i = require("src.colosseum.plus.road.Foliage1").image(TT.imageData(k)); TT._img[k] = i; return i end -- foliage1: coverage-kept mip levels, clamped
  if TT._data[k] == nil then i = require("src.colosseum.plus.polish.FloorTex2").image(TT, k); if i then TT._img[k] = i; return i end end -- cpfloor2: the wide GPU-painted pictures (polish/FloorTex2)
  i = love.graphics.newImage(TT.imageData(k), { mipmaps = true })
  if k ~= 7 then pcall(function() require("src.colosseum.render.gfx.GfxDroid60").solid[i] = true end) end -- droid604: the land maps return no alpha = 1 (7 = the cover's shapes)
  i:setFilter("linear", "linear")
  pcall(i.setMipmapFilter, i, "linear")
  i:setWrap("repeat", "repeat")
  TT._img[k] = i
  return i
end

-- a texCache for CmdlMesh.fromBytes: only the terrain's own names resolve
local cacheObj
TT._imgFail = {} -- cproadgnd2: kind -> first error text
function TT.cache()
  if cacheObj then return cacheObj end
  local byName = {}
  for k, n in pairs(TT.NAMES) do byName[n] = k end
  cacheObj = { get = function(_, name)
    if type(name) == "string" and name:sub(1, 13) == "plusroadwall_" then local okW, w = pcall(require("src.colosseum.plus.road.RoadDress1").wallImage, name); if okW then return w end; pcall(function() require("src.core.Logger").warn("road dress wall: %s", tostring(w)) end); return TT.image(4) end -- roaddress1
    if type(name) == "string" and name:sub(1, 14) == "plusroaddress_" then return require("src.colosseum.plus.road.RoadDress1").image(name) end -- roaddress1: a filled place's painted floor
    local k = byName[name]
    if not k then return nil end
    local ok, img = pcall(TT.image, k)
    if not ok and not TT._imgFail[k] then -- cproadgnd2: was silent (the ground drew untextured); log + one plain retry
      TT._imgFail[k] = tostring(img)
      pcall(function() require("src.core.Logger").warn("road ground: detail map %s (kind %d) failed: %s - retrying without mipmaps", tostring(name), k, tostring(img)) end)
      local ok2, img2 = pcall(function()
        local i = love.graphics.newImage(TT.imageData(k))
        i:setFilter("linear", "linear"); i:setWrap("repeat", "repeat")
        return i
      end)
      if ok2 and img2 then TT._img[k] = img2; return img2 end
      pcall(function() require("src.core.Logger").warn("road ground: detail map %s retry failed: %s", tostring(name), tostring(img2)) end)
    end
    return ok and img or nil
  end }
  return cacheObj
end

-- ---- road9 (the DRIVE freeze: these four maps cost 0.4 s with JIT on - several s with JIT off - on the first road
-- frame). TT.prewarm() builds them on a love.thread as soon as a + session runs (RoadPatch.tick); TT.imageData takes
-- the thread's ImageData (waiting for the one it needs if the thread is still at it - never building it twice).
TT.PREWARM_CODE = [[
local out, ppath = ...
package.path = ppath or package.path
require("love.image")
require("love.filesystem")
pcall(require, "love.timer")
local ok, err = pcall(function()
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local wide = require("src.colosseum.plus.polish.FloorTex2").ON -- cpfloor2: 1-6 are painted on the GPU when first drawn (polish/FloorTex2)
  for k = 1, 7 do out:push({ k = k, data = (k == 7 or not wide) and TT.imageData(k) or nil }) end -- polish5: + kind 5 snow; offroad1: + kind 6 grass; offroad3: + 7 cover
  local okB, BF = pcall(require, "src.colosseum.plus.road.RoadBiomeFx")
  if okB and BF.decalData then out:push({ k = "decal", data = BF.decalData() }) end
  if okB and BF.noiseData then out:push({ k = "noise", data = BF.noiseData() }) end
  out:push({ k = "done" })
end)
if not ok then out:push({ k = -1, err = tostring(err) }) end
]]
TT.prewarmStats = { started = 0, taken = 0, waited = 0, failed = 0 }
function TT.prewarm()
  if TT._pw or TT._data[1] then return false end
  if not (love and love.thread and love.thread.newThread and love.image) then return false end
  local ok, th = pcall(love.thread.newThread, TT.PREWARM_CODE)
  if not ok or not th then TT.prewarmStats.failed = TT.prewarmStats.failed + 1; return false end
  local ch = love.thread.newChannel()
  local okS = pcall(th.start, th, ch, package.path)
  if not okS then TT.prewarmStats.failed = TT.prewarmStats.failed + 1; return false end
  TT._pw = { th = th, ch = ch, got = {} }
  TT.prewarmStats.started = TT.prewarmStats.started + 1
  return true
end
local function pwDrain(pw, wait)
  while true do
    local m
    if wait then m = pw.ch:demand(wait) else m = pw.ch:pop() end
    if not m then return end
    if m.k == -1 then pw.dead = m.err; return end
    if m.k == "done" then pw.finished = true; if wait then return end end
    pw.got[m.k] = m.data
    if wait then return end
  end
end
-- the thread's ImageData for k (nil: no thread / it failed -> build here)
function TT.prewarmTake(k)
  local pw = TT._pw
  if not pw or pw.dead then return nil end
  pwDrain(pw)
  local t0 = love.timer.getTime()
  while not pw.got[k] and not pw.dead and not pw.finished do
    if pw.th:getError() then pw.dead = pw.th:getError(); break end
    if not pw.th:isRunning() and pw.ch:getCount() == 0 then pw.dead = "stopped"; break end
    pwDrain(pw, 0.5)
    if love.timer.getTime() - t0 > 20 then pw.dead = "timeout"; break end
  end
  if pw.dead and not pw.logged then -- cproadgnd2: the detail-map thread failed (the maps are made here instead)
    pw.logged = true
    pcall(function() require("src.core.Logger").warn("road ground: detail-map thread failed (%s) - making the maps on the main thread", tostring(pw.dead)) end)
  end
  local d = pw.got[k]
  if d then
    pw.got[k] = nil
    TT.prewarmStats.taken = TT.prewarmStats.taken + 1
    TT.prewarmStats.waitMs = (TT.prewarmStats.waitMs or 0) + (love.timer.getTime() - t0) * 1000
  else TT.prewarmStats.failed = TT.prewarmStats.failed + 1 end
  return d
end

return TT
