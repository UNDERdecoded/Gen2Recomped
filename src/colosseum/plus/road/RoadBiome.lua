-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 3: BIOMES that follow the world map, LAVA, and the SEABED map's terrain
-- (user requests 2026-12-16: "roads between some towns must have NON-DESERT BIOMES that REFLECT THE WORLD
-- MAP ... FORESTS, grassland, RIVERS ... mountain / foothill biomes toward Mt. Battle ... an actual VOLCANO ...
-- LAVA flows / pools"; "the SEA should have MANY different DIVE locations, with UNDERWATER sea areas all on the
-- SAME MAP").
--
-- PURE and worker-safe (the terrain worker thread requires it through Terrain.segment): no love.graphics here.
-- A segment def may carry (road units, z along the road from end a, x across):
--   regions = { { id, kind = "forest" | "grass" | "foothill" | "volcanic" | "desert" | "dunes" | "mesa" | "salt",
--                 z0, z1, blend (u, default 1400), biomes = { <zone name> = { table, night, rate } } (wild per
--                 region, road/RoadZones), decor = { density } } }
--     Each region's weight eases in / out over `blend` u along the road, its edge bent by a slow world noise (no
--     straight seam). Weights change the land's relief (hills / ridges, kept off the road, rivers, pools, flats,
--     plazas and stops), its surface kind (forest floor / grass / volcanic ash where it was sand or hardpan) and
--     its palette (blended per vertex by weight - Terrain.mesh asks seg.biomeTint).
--   lava = { pools = { { id, x, z, r } }, flows = { { id, w, pts = { { x, z }, ... } } } }: glowing LAVA (kind
--     11) in a basin / a shallow channel; it BLOCKS walking and riding (seg.biomePush); drawn by
--     road/RoadBiomeFx (an animated, unlit glowing surface) - the bed under it is dark rock.
--   volcano = { x, z, r, h, crater }: drawn only (road/RoadBiomeFx: a distant cone, crater glow, smoke).
--   seabed = { level, floor, shapes, tunnels, islands, rings }: the UNDERWATER MAP (road/RoadSeabed) - its heights,
--     kinds and solid rock replace the land entirely.
-- Terrain.segment calls M.apply(s, def) once (one "-- road3" line); TerrainCollision.pushWalls calls
-- seg.biomePush (one "-- road3" line); Terrain.mesh asks seg.biomeTint for each vertex's palette (one line).

local M = {}

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
local function hash(ix, iz, seed)
  local h = (ix * 73856093 + iz * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271 + iz % 977) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
local function vnoise(x, z, cell, seed)
  local fx, fz = x / cell, z / cell
  local ix, iz = floor(fx), floor(fz)
  local tx, tz = fx - ix, fz - iz
  tx, tz = tx * tx * (3 - 2 * tx), tz * tz * (3 - 2 * tz)
  local a, b = hash(ix, iz, seed), hash(ix + 1, iz, seed)
  local c, d = hash(ix, iz + 1, seed), hash(ix + 1, iz + 1, seed)
  return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
end
M.vnoise, M.hash, M.sstep = vnoise, hash, sstep

-- ---- new terrain kinds (Terrain.KIND 9-11) ------------------------------------------------------------------
M.KIND = { forest = 9, ash = 10, lava = 11 }
M.KIND_NAMES = { [9] = "forest", [10] = "ash", [11] = "lava" }
-- zone fallbacks for segments without their own table (road/RoadZones.FALLBACK)
M.FALLBACK = { forest = "green", ash = "rock", lava = "rock" }
function M.extend(T)
  if T.KIND.forest then return T end
  T.KIND.forest, T.KIND.ash, T.KIND.lava = 9, 10, 11
  T.COLOURS[9] = { 82, 104, 60 }   -- forest floor: moss, needles, shade
  T.COLOURS[10] = { 88, 82, 80 }   -- volcanic ash / cinders
  T.COLOURS[11] = { 46, 30, 26 }   -- the dark crust under the glowing lava (road/RoadBiomeFx draws the glow)
  T.TEXK[9], T.TEXK[10], T.TEXK[11] = 1, 2, 4 -- detail maps: the disc's sand grain, hardpan, rock
  T.KINDS = 11
  return T
end

-- ---- biome kinds: relief, surface, palette ------------------------------------------------------------------
-- relief: amplitude (u) of the extra hills; ridge: share of ridged noise; cell: their size (u); bias: lift (u)
-- to: the kind sand / hardpan turn into (dithered over the blend); pal: target palette per kind (Terrain.COLOURS
-- domain) the vertex colours blend toward by weight. All original design values (the world map's painted
-- regions: green forest around Agate, brown foothills and blue streams below Mt. Battle's dark peak).
M.BIOMES = {
  forest = { relief = 70, cell = 700, ridge = 0.2, bias = 10, to = 9, toHard = 9, toRock = 9, -- (the trees cover the outcrops)
    pal = { [1] = { 92, 116, 66 }, [2] = { 104, 110, 72 }, [4] = { 112, 104, 86 }, [7] = { 128, 124, 92 }, [8] = { 74, 116, 60 }, [9] = { 70, 98, 54 } } },
  grass = { relief = 34, cell = 900, ridge = 0, bias = 0, to = 8, toHard = 8,
    pal = { [1] = { 134, 154, 88 }, [2] = { 142, 144, 94 }, [4] = { 140, 120, 96 }, [8] = { 108, 148, 74 } } },
  foothill = { relief = 240, cell = 1250, ridge = 0.55, bias = 25, to = 8, toHard = nil, toShare = 0.45,
    pal = { [1] = { 172, 152, 108 }, [2] = { 152, 134, 98 }, [4] = { 136, 110, 88 }, [8] = { 116, 134, 80 } } },
  volcanic = { relief = 110, cell = 820, ridge = 0.65, bias = 0, rough = 26, to = 10, toHard = 10,
    pal = { [1] = { 78, 72, 70 }, [2] = { 92, 84, 80 }, [4] = { 58, 52, 54 }, [8] = { 96, 98, 74 }, [10] = { 80, 74, 72 }, [7] = { 96, 90, 86 } } },
  -- desert variants: the land keeps its sand; relief / decor differ (road/RoadBiomeDecor)
  desert = { relief = 0 },
  dunes = { relief = 26, cell = 380, ridge = 0, bias = 0, pal = { [1] = { 222, 190, 140 } } },
  mesa = { relief = 60, cell = 1600, ridge = 0.8, bias = 20, pal = { [4] = { 186, 102, 72 } } },
  salt = { relief = -10, cell = 900, ridge = 0, bias = 0, pal = { [1] = { 214, 206, 186 }, [2] = { 226, 220, 204 } } },
}
-- cproadgnd1 (CPLUS-ROADGROUND-1, user 2026-12-28: "looks like the roads desert isnt loading the ground" - the off-road land a
-- flat pale plane, no sand texture, no shading): the SALT palette sat at the top of the range. Terrain.mesh divides a palette
-- by the detail maps' mean (TerrainTex.MEAN 0.86) so map x colour averages the palette: 226 / 0.86 = 263 -> every channel
-- clamped at 255, the vertex colour pure white - and the clock's sun (amb + sun > 1) then clipped every texel of the map to
-- the same white: no ripples, no crust, no light / shade, only the shadows left (R11's salt marsh, R14's glass flats and any
-- road whose region blends to salt). The same hue x 0.875: no channel clamps any more and the dimmest one keeps the headroom
-- the desert sand's ripples read in; still the palest ground of the desert (brighter than its sand and hardpan).
-- CANDIDATE ONLY, OFF: the round could not reproduce the user's frame (every road, both NEXT-GEN settings, HIGH rows, long
-- rides: the land always textured and lit), and on R11 / R14 at 72 % this palette made no visible change - so the salt clamp
-- is not shown to be the user's cause. SALT_READ = true wears the headroom palette (tests/colosseum_cproadgnd1).
M.SALT_READ = false
M.SALT_PAL_OLD = M.BIOMES.salt.pal
M.SALT_PAL = { [1] = { 188, 181, 163 }, [2] = { 198, 193, 178 } }
if M.SALT_READ then M.BIOMES.salt.pal = M.SALT_PAL end
M.BLEND = 1400

-- a prepared regions list: { { def, kind, B, z0, z1, blend } }
function M.prepRegions(def)
  local out = {}
  for i, r in ipairs(type(def.regions) == "table" and def.regions or {}) do
    local B = M.BIOMES[r.kind or "desert"] or M.BIOMES.desert
    out[#out + 1] = { def = r, id = r.id or ("region" .. i), kind = r.kind or "desert", B = B, z0 = tonumber(r.z0) or 0,
      z1 = tonumber(r.z1) or 0, blend = tonumber(r.blend) or M.BLEND, x0 = r.x0, x1 = r.x1 }
  end
  return out
end

-- the weight of one region at a road point (wx, wz: the world point for the edge noise)
function M.weight(R, lx, lz, wx, wz, seed)
  local bend = (vnoise(wx or lx, wz or lz, 1700, (seed or 7) + 401) - 0.5) * R.blend * 0.9
  local z = lz + bend
  local w = sstep(R.z0 - R.blend, R.z0, z) * sstep(R.z1 + R.blend, R.z1, z)
  if R.x0 then w = w * sstep(R.x0 - R.blend * 0.5, R.x0, lx) end
  if R.x1 then w = w * sstep(R.x1 + R.blend * 0.5, R.x1, lx) end
  return w
end

-- every region's weight at a point -> list { { R, w } } (w > 0), and the strongest region
function M.weights(regions, lx, lz, wx, wz, seed)
  local out, best, bw = {}, nil, 0
  for _, R in ipairs(regions) do
    local w = M.weight(R, lx, lz, wx, wz, seed)
    if w > 0 then
      out[#out + 1] = { R, w }
      if w > bw then best, bw = R, w end
    end
  end
  return out, best, bw
end

-- ---- lava ---------------------------------------------------------------------------------------------------
M.LAVA_PAD = 6        -- u of blocking beyond the glowing edge
M.LAVA_RIM = 46       -- the raised ash rim around a pool
function M.prepLava(def)
  local L = def and def.lava
  if type(L) ~= "table" then return nil end
  local out = { pools = {}, flows = {} }
  for _, p in ipairs(L.pools or {}) do out.pools[#out.pools + 1] = { id = p.id or "lava", x = p.x, z = p.z, r = p.r or 120, def = p } end
  for _, fl in ipairs(L.flows or {}) do
    local pts = {}
    for _, q in ipairs(fl.pts or {}) do pts[#pts + 1] = { q[1], q[2] } end
    if #pts >= 2 then out.flows[#out.flows + 1] = { id = fl.id or "flow", hw = (fl.w or 60) / 2, pts = pts, def = fl } end
  end
  return out
end

-- the nearest point of a polyline: d, along-unit, side unit
local function segNearest(pts, x, z)
  local bd, bux, buz, bt, bi
  for i = 1, #pts - 1 do
    local a, c = pts[i], pts[i + 1]
    local ex, ez = c[1] - a[1], c[2] - a[2]
    local len2 = ex * ex + ez * ez
    local t = len2 > 0 and ((x - a[1]) * ex + (z - a[2]) * ez) / len2 or 0
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local px, pz = a[1] + ex * t, a[2] + ez * t
    local dx, dz = x - px, z - pz
    local d = sqrt(dx * dx + dz * dz)
    if not bd or d < bd then
      bd, bt, bi = d, t, i
      if d > 1e-6 then bux, buz = dx / d, dz / d else local el = sqrt(len2); bux, buz = el > 0 and -ez / el or 1, el > 0 and ex / el or 0 end
    end
  end
  return bd, bux, buz, bi, bt
end
M.segNearest = segNearest

-- the lava at a road point: "lava" (glowing), "rim" (its ash edge) or nil; the pool / flow; d; side unit
function M.lavaAt(LV, x, z)
  if not LV then return nil end
  for _, p in ipairs(LV.pools) do
    local d = sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
    if d <= p.r + M.LAVA_RIM then
      local ux, uz = d > 1e-6 and (x - p.x) / d or 1, d > 1e-6 and (z - p.z) / d or 0
      return d <= p.r and "lava" or "rim", p, d, ux, uz
    end
  end
  for _, fl in ipairs(LV.flows) do
    local d, ux, uz = segNearest(fl.pts, x, z)
    if d and d <= fl.hw + 30 then return d <= fl.hw and "lava" or "rim", fl, d, ux, uz end
  end
  return nil
end

-- push a body (road point, radius r) out of lava; returns x, z, pushed
function M.lavaPush(LV, x, z, r)
  if not LV then return x, z, false end
  for _, p in ipairs(LV.pools) do
    local d = sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
    local lim = p.r + M.LAVA_PAD + (r or 4)
    if d < lim then
      if d < 1e-6 then return p.x + lim, p.z, true end
      return p.x + (x - p.x) / d * lim, p.z + (z - p.z) / d * lim, true
    end
  end
  for _, fl in ipairs(LV.flows) do
    local d, ux, uz = segNearest(fl.pts, x, z)
    local lim = fl.hw + M.LAVA_PAD + (r or 4)
    if d and d < lim then return x + ux * (lim - d), z + uz * (lim - d), true end
  end
  return x, z, false
end

-- ---- the wrapper ---------------------------------------------------------------------------------------------
-- s = Terrain's segment object (already built), def = the segment def; T = Terrain
function M.apply(s, def, T)
  M.extend(T)
  local fr = s.frame
  local seed = s.seed or 7
  -- the SEABED map replaces the land altogether (road/RoadSeabed)
  if type(def.seabed) == "table" then
    return require("src.colosseum.plus.road.RoadSeabed").apply(s, def, T)
  end
  -- the sea route's CLIFF RINGS block walking and surfing (road/RoadSea.ringPush)
  if s.sea and s.sea.rings and #s.sea.rings > 0 then
    local RS = require("src.colosseum.plus.road.RoadSea")
    function s.biomePush(x, z, r)
      local lx, lz = fr:toLocal(x, z)
      local nx, nz, pushed = RS.ringPush(s.sea, lx, lz, r)
      if pushed then x, z = fr:toWorld(nx, nz); M.pushes = (M.pushes or 0) + 1 end
      return x, z, pushed
    end
  end
  local REG = M.prepRegions(def)
  local LV = M.prepLava(def)
  s.regions, s.lava = REG, LV
  if #REG == 0 and not LV then return s end
  local W = s.water
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local baseH, baseK = s.heightL, s.kindL
  -- how much extra relief a road point may take (0 on / beside the road, rivers, pools, flats, plazas, stops)
  local stops = def.stops or {}
  local function mask(x, z)
    local m = sstep(s.roadHalf + 320, s.roadHalf + 1300, abs(x - s.roadX(z))) -- (a wide, gentle margin: the road never runs in a trench)
    if m <= 0 then return 0 end
    if s.plaza then m = m * (1 - s.plaza(x, z)) end
    if s.flatAt and #(s.flats or {}) > 0 then m = m * (1 - s.flatAt(x, z)) end
    if W then
      for _, rv in ipairs(W.rivers) do
        local d = RR.nearest(rv, x, z)
        if d then m = m * sstep(rv.hw + rv.bank, rv.reach + 160, d) end
      end
      for _, pl in ipairs(W.pools) do
        local d = sqrt((x - pl.x) ^ 2 + (z - pl.z) ^ 2)
        m = m * sstep(pl.r + pl.flat, pl.r + pl.flat + 300, d)
      end
    end
    for _, st in ipairs(stops) do
      local d = sqrt((x - st.x) ^ 2 + (z - st.z) ^ 2)
      local r = st.r or 200
      if d < r + 400 then m = m * sstep(r * 0.8, r + 400, d) end
    end
    return m
  end
  s.biomeMask = mask
  local function relief(x, z, wx, wz)
    local ws = M.weights(REG, x, z, wx, wz, seed)
    if #ws == 0 then return 0 end
    local m = mask(x, z)
    if s.boreMask then m = m * s.boreMask(x, z) end -- roads16: no biome relief on an outcrop bore's carved floor (road/RoadBoreHill16)
    if m <= 0 then return 0 end
    local h = 0
    for _, e in ipairs(ws) do
      local R, w = e[1], e[2]
      local B = R.B
      local A = B.relief or 0
      if A ~= 0 then
        local cell = B.cell or 900
        local n = vnoise(wx, wz, cell, seed + 410) - 0.5
        local rg = 1 - abs(vnoise(wx, wz, cell * 0.6, seed + 411) * 2 - 1) -- ridged (sharp crests)
        local v = n * (1 - (B.ridge or 0)) + (rg - 0.5) * (B.ridge or 0)
        if B.rough then v = v + (vnoise(wx, wz, 120, seed + 412) - 0.5) * (B.rough / A) end
        h = h + (v * A + (B.bias or 0)) * w
      end
    end
    return h * m
  end
  function s.heightL(x, z)
    local h = baseH(x, z)
    local wx, wz = fr:toWorld(x, z)
    if #REG > 0 then h = h + relief(x, z, wx, wz) end
    if LV then
      local cls, o, d = M.lavaAt(LV, x, z)
      if cls then
        if o.pts then -- a flow: a shallow channel in the land; the glow rides 2 u under its banks
          if cls == "lava" then h = h - 5 * (1 - (d / o.hw) ^ 2) - 1 else h = h + 3 * (1 - sstep(o.hw, o.hw + 30, d)) end
        else
          if not o.level then o.level = baseH(o.x, o.z) + relief(o.x, o.z, fr:toWorld(o.x, o.z)) - 3 end
          if cls == "lava" then h = o.level - 6 * (1 - (d / o.r) ^ 2) - 1
          else local t = sstep(o.r, o.r + M.LAVA_RIM, d); h = (o.level + 5) * (1 - t) + h * t end
        end
      end
    end
    return h
  end
  function s.kindL(x, z, noRoad)
    local k = baseK(x, z, noRoad)
    if s.groundKind and k ~= T.KIND.road then local gk = s.groundKind(x, z); if gk then return gk end end -- offroad2: a flat / stop's own ground wins over the regions (road/RoadOffroad1.groundFor)
    if LV and k ~= T.KIND.road then
      local cls = M.lavaAt(LV, x, z)
      if cls == "lava" then return T.KIND.lava end
      if cls == "rim" then return T.KIND.ash end
    end
    if #REG == 0 or k == T.KIND.road or k == T.KIND.water or k == T.KIND.shallow then return k end
    if k ~= T.KIND.sand and k ~= T.KIND.hardpan and k ~= T.KIND.green and k ~= T.KIND.rock then return k end
    if W then for _, pl in ipairs(W.pools) do if (x - pl.x) ^ 2 + (z - pl.z) ^ 2 < (pl.r + pl.flat + 60) ^ 2 then return k end end end -- (an oasis keeps its own ring)
    local wx, wz = fr:toWorld(x, z)
    local _, R, w = M.weights(REG, x, z, wx, wz, seed)
    if not R then return k end
    local B = R.B
    local to = (k == T.KIND.hardpan) and (B.toHard or B.to) or B.to
    if k == T.KIND.rock then to = B.toRock end
    if k == T.KIND.green and B.to ~= 10 then return k end -- an oasis / river green stays (forest keeps its banks green)
    if not to then return k end
    -- dithered over the blend; toShare: only a share of the land turns (foothill scrub patches)
    local n = vnoise(wx, wz, 160, seed + 420)
    local share = B.toShare or 1
    if w * share > n * 0.9 + 0.05 then return to end
    return k
  end
  -- the palette blend (Terrain.mesh: per vertex, world point)
  local memo = { x = nil, z = nil, ws = nil }
  function s.biomeTint(k, wx, wz, p)
    if s.groundKind then local glx, glz = fr:toLocal(wx, wz); if s.groundKind(glx, glz) then return p end end -- offroad2: no region palette on a flat / stop's own ground
    local ws
    if memo.x == wx and memo.z == wz then ws = memo.ws
    else
      local lx, lz = fr:toLocal(wx, wz)
      ws = M.weights(REG, lx, lz, wx, wz, seed)
      memo.x, memo.z, memo.ws = wx, wz, ws
    end
    if #ws == 0 then return p end
    local r, g, b = p[1], p[2], p[3]
    for _, e in ipairs(ws) do
      local q = e[1].B.pal and e[1].B.pal[k]
      if q then
        local w = e[2]
        r, g, b = r + (q[1] - r) * w, g + (q[2] - g) * w, b + (q[3] - b) * w
      end
    end
    return { r, g, b }
  end
  -- the region at a road point (wild tables: road/RoadZones)
  function s.regionAt(x, z)
    local wx, wz = fr:toWorld(x, z)
    local _, R, w = M.weights(REG, x, z, wx, wz, seed)
    if R and w >= 0.5 then return R.def, w end
    return nil
  end
  -- blocking: lava (world point in, world point out)
  if LV then
    function s.biomePush(x, z, r)
      local lx, lz = fr:toLocal(x, z)
      local nx, nz, pushed = M.lavaPush(LV, lx, lz, r)
      if pushed then x, z = fr:toWorld(nx, nz); M.pushes = (M.pushes or 0) + 1 end
      return x, z, pushed
    end
  end
  return s
end

return M
