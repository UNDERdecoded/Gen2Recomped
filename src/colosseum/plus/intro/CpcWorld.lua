-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ POST-CREDITS MONTAGE: THE WORLDS AND THE CAPTORS' KIT (cpwreck3; docs/colosseum/CPLUS_INTRO.md "Post-credits").
-- Each capture beat's place gets real terrain (a polar height field: flat stage in the middle, the land rising to a skyline so
-- no flat edge shows) and set dressing fitting its name (ice spires + snow drifts, storm ridge spikes, lava rivers, kelp, a
-- lighthouse, ruins, trees ...), plus the hunters' kit: a detailed hunter drone, the hunter carrier (the ship over the beats),
-- net / pod / freeze crystal / net launcher / pulse ring meshes. All procedural (original geometry, nothing from the disc).
-- Phone budget: low = fewer rings / segments / props (every place stays under ~12k vertices low, ~30k high).
-- Original code. -- cpwreck3

local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Cam = require("src.colosseum.plus.intro.CpiCam")
local W = {}
local sin, cos, pi, min, max, abs, sqrt, floor = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.floor

local seedN = 1
local function rnd(a, b) seedN = (seedN * 1103515245 + 12345) % 2147483648; return a + (b - a) * (seedN / 2147483648) end
local function seed(n) seedN = n % 2147483647 + 1 end
W.rnd, W.seed = rnd, seed
local function noise(x, z) -- (headless tests have no love.math.noise: a smooth sine field stands in)
  local lm = love and love.math and love.math.noise
  if lm then return lm(x, z) * 2 - 1 end
  return sin(x * 1.7 + cos(z * 1.3)) * cos(z * 1.9 - sin(x * 0.7))
end
local function fbm(x, z, oct) local s, a, f = 0, 0.5, 1; for _ = 1, oct do s = s + a * noise(x * f + 17.3, z * f - 9.1); a = a * 0.5; f = f * 2.03 end; return s end
local function mix(a, b, t) t = max(0, min(1, t)); return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local function smooth(e0, e1, x) local t = max(0, min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) end
local function shade(c, k) return { c[1] * k, c[2] * k, c[3] * k } end
W.mix, W.smooth = mix, smooth

-- ==== primitives the generic Geo lacks ============================================================================
-- a frustum between two points p0 -> p1 (radii r0 -> r1): trunks, spikes, kelp, barrels, crystals
function W.prism(g, p0, p1, r0, r1, seg, col, e, col1)
  local ax = Cam.sub(p1, p0)
  local L = sqrt(ax[1] ^ 2 + ax[2] ^ 2 + ax[3] ^ 2)
  if L < 1e-4 then return end
  local a = Cam.scale(ax, 1 / L)
  local t = abs(a[2]) < 0.95 and { 0, 1, 0 } or { 1, 0, 0 }
  local u = Cam.norm(Cam.cross(a, t))
  local v = Cam.cross(a, u)
  local function ring(c, r, ang) local cs, sn = cos(ang), sin(ang); return { c[1] + (u[1] * cs + v[1] * sn) * r, c[2] + (u[2] * cs + v[2] * sn) * r, c[3] + (u[3] * cs + v[3] * sn) * r } end
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    local q00, q10, q01, q11 = ring(p0, r0, a0), ring(p0, r0, a1), ring(p1, r1, a0), ring(p1, r1, a1)
    g:tri(q00, q01, q11, col, e); g:tri(q00, q11, q10, col1 or col, e)
    if r1 > 0.01 then g:tri(p1, q11, q01, col1 or col, e) end
    if r0 > 0.01 then g:tri(p0, q00, q10, col, e) end
  end
end
-- an irregular boulder: a lat-long ball with a noisy radius, flat shaded (reads as cut stone)
function W.rock(g, cx, cy, cz, r, sy, col, sd, seg)
  seg = seg or 7
  local rings = max(3, floor(seg * 0.6))
  local P = {}
  for j = 0, rings do
    P[j] = {}
    local la = -pi / 2 + pi * j / rings
    for i = 0, seg - 1 do
      local lo = i / seg * 2 * pi
      local k = r * (0.78 + 0.32 * (noise(cos(lo) * 1.7 + sd, sin(la) * 1.7 + sd * 0.3) * 0.5 + 0.5))
      P[j][i] = { cx + cos(la) * cos(lo) * k, cy + sin(la) * k * (sy or 1), cz + cos(la) * sin(lo) * k }
    end
  end
  for j = 0, rings - 1 do
    for i = 0, seg - 1 do
      local i1 = (i + 1) % seg
      local c2 = shade(col, 0.86 + 0.22 * ((i * 7 + j * 3) % 5) / 4)
      g:tri(P[j][i], P[j + 1][i], P[j + 1][i1], c2, 0)
      g:tri(P[j][i], P[j + 1][i1], P[j][i1], c2, 0)
    end
  end
end
-- a blade tuft (grass / reeds): n thin leaning blades
function W.tuft(g, x, y, z, h, n, col, lean)
  for k = 1, n do
    local a = k / n * 2 * pi + rnd(0, 1)
    local w = h * 0.06
    local tip = { x + cos(a) * h * (lean or 0.25), y + h * rnd(0.8, 1.1), z + sin(a) * h * (lean or 0.25) }
    g:tri({ x - sin(a) * w, y, z + cos(a) * w }, { x + sin(a) * w, y, z - cos(a) * w }, tip, shade(col, rnd(0.8, 1.15)), 0)
  end
end
-- a tree: a leaning trunk + clumped canopy balls
function W.tree(g, x, y, z, h, trunkCol, leafCol, low)
  local top = { x + rnd(-3, 3), y + h, z + rnd(-3, 3) }
  W.prism(g, { x, y - 1, z }, top, h * 0.06, h * 0.03, low and 5 or 7, trunkCol, 0)
  for k = 1, (low and 2 or 4) do
    g:sphere(top[1] + rnd(-h, h) * 0.18, top[2] + rnd(-0.1, 0.15) * h, top[3] + rnd(-h, h) * 0.18, h * rnd(0.22, 0.32), low and 6 or 9, low and 4 or 5, shade(leafCol, rnd(0.8, 1.15)), 0)
  end
end

-- ==== cpworld2 (user 2026-12-26: "In celebisbarea the trees are just sphere blobs on top of stick we need these models polished
-- in these areas" / "Check other models in the areas for being too primitive as well add detail and polish"): THE NATURE KIT.
-- ORIGINAL Blender-script models (tools/colosseum_plus/assets/make_library_models_cpworld2.py -> data/models/lib_*_cpw2.glb,
-- library_cpworld2.lua): old forest trees (2 variants + far LOD), conifers / snow conifers (2 + LOD), dead charred trees, fern,
-- bush, moss, boulders (neutral grey, tinted to the place's rock colour; a mossy one; a fine hero one).
--   trees are INSTANCES (world.inst; W.drawInst sways them gently in the wind: a shear about the base), the near ring gets the
--   detailed variants (W.HERO_MAX per place), the rest the LOD; rocks / undergrowth are baked into the place mesh (W.libBake,
--   non-uniform y). The legendaries' perches (rocks within 30 of the stage centre) keep their old shapes (feet / landing heights).
-- W.LIB = false -> every old primitive comes back (also when a .glb is missing, e.g. the headless tests).
W.LIB = true
W.HERO_MAX = { grove = 2, default = 5 }
W.libStats = { baked = 0, inst = 0, miss = 0 }
local Glb
local INST, CUR, HEROS = nil, nil, 0
local partsCache, meshCache = {}, {}
local function libParts(id)
  local p = partsCache[id]
  if p ~= nil then return p end
  p = false
  local fs = love and love.filesystem
  if fs and fs.getInfo then
    Glb = Glb or require("src.colosseum.plus.intro.CpiGlb")
    local list = {}
    for _, suf in ipairs({ "", "_b", "_c", "_d", "_e", "_f", "_g", "_h" }) do -- cpcmod1: up to 8 parts (the _cpw9 hero props)
      local nm = (suf == "") and id or id:gsub("(_cpw%d)$", suf .. "%1") -- cpworld3: _cpw2 and _cpw3 parts
      if fs.getInfo(Glb.DIR .. nm .. ".glb") then list[#list + 1] = nm elseif suf == "" then break end
    end
    if #list > 0 then p = list end
  end
  partsCache[id] = p
  return p
end
W.libParts = libParts
local function hash2(x, z, n) return floor(abs(x * 12.9898 + z * 78.233) * 43.7) % n end -- (no rnd: the seeded layout stays put)
-- bake a library model into a geo: yaw radians, k = xz scale, ky = y scale, tint multiplies the baked colours
function W.libBake(g, id, x, y, z, yaw, k, ky, tint, em) -- cpworld3: em = the baked vertices' emissive (lit parts)
  if W._co then W.tick() end -- cpworld4: a spread build may pause here
  local P = W.LIB and libParts(id)
  if not P then W.libStats.miss = W.libStats.miss + 1; return false end
  local c, s = cos(yaw or 0), sin(yaw or 0)
  ky = ky or k
  if em == nil and W.LAND4 then em = require("src.colosseum.plus.intro.CpcLand4").glossOf(id) end -- cpworld4: kit material (ice / metal gloss)
  local v = g.v
  for _, nm in ipairs(P) do
    local m = Glb.load(nm)
    for _, t in ipairs(m and m.tris or {}) do
      for i = 1, 3 do
        local p = t[i]
        local px, pz = p[1] * k, p[3] * k
        local nx, ny, nz = p[4] / k, p[5] / ky, p[6] / k
        local nl = sqrt(nx * nx + ny * ny + nz * nz); if nl > 1e-9 then nx, ny, nz = nx / nl, ny / nl, nz / nl end
        local r, gg, b = p[7], p[8], p[9]
        if tint then r, gg, b = min(1, r * tint[1]), min(1, gg * tint[2]), min(1, b * tint[3]) end
        v[#v + 1] = { x + px * c + pz * s, y + p[2] * ky, z - px * s + pz * c, nx * c + nz * s, ny, -nx * s + nz * c, r, gg, b, em or 0 } -- cpworld3: em
      end
    end
  end
  W.libStats.baked = W.libStats.baked + 1
  return true
end
-- queue a swaying instance for the place being built (false when the kit can't draw it -> the caller's old primitive)
-- cpworld5 (USER: "...celebies area the trees leaves canopy is still boxy and not highly detailed leaves more high poly detailed
-- meshes..."): W.FOL5 -> broadleaf / conifer trees, the grove's ancient hero, willow and ferns are CpcFoliage leaf-card meshes
-- (ids "fol5_*", built at run time); off, headless or a failure -> the cpworld2 kit trees.
W.FOL5 = true
function W.folOk() local okF, F = pcall(require, "src.colosseum.plus.intro.CpcFoliage"); return okF and (F.available() or W.FOL_COUNT == true) end -- cpworld6: + FOL_COUNT
-- cpworld6: W.FOL_COUNT = true (tests / budget checks only) - build with the REAL foliage path headless: the fol5 instances are placed
-- as on a GPU and counted with CpcFoliage.count (count-only records, nothing drawable; never cached, so a later GPU build is unaffected).
W.FOL_COUNT = false
local function isFol(id) return id:sub(1, 5) == "fol5_" and W.FOL5 and W.folOk() end
function W._instList() return INST end -- cpworld5: (CpcLand4 marks its ledge ferns .keep: the pool clearing leaves them)
function W.libInst(id, x, y, z, yaw, k, sway)
  if not (W.LIB and INST and (isFol(id) or libParts(id))) then return false end -- cpworld5: + the foliage ids
  INST[#INST + 1] = { id = id, x = x, y = y, z = z, c = cos(yaw), s = sin(yaw), k = k, sway = sway or 0, ph = (x * 0.031 + z * 0.017) % 6.283 }
  W.libStats.inst = W.libStats.inst + 1
  return true
end
function W.libMesh(id)
  if isFol(id) and W.FOL_COUNT == true and not require("src.colosseum.plus.intro.CpcFoliage").available() then -- cpworld6: count-only (never cached here)
    local c = require("src.colosseum.plus.intro.CpcFoliage").count(id)
    return c and { n = c.n, tris = c.tris, foliage = true, countOnly = true } or nil
  end
  local m = meshCache[id]
  if m ~= nil then return m or nil end
  m = false
  if isFol(id) then m = require("src.colosseum.plus.intro.CpcFoliage").mesh(id) or false; meshCache[id] = m; return m or nil end -- cpworld5
  local P = libParts(id)
  if P then
    local g = Gfx.geo()
    for _, nm in ipairs(P) do Glb.add(g, nm, 0, 0, 0, 0, 1) end
    if g:count() > 0 then m = { mesh = g:mesh(), n = g:count() } end
  end
  meshCache[id] = m
  return m or nil
end
-- draw a place's instances (CpcBeat / CpcChase S.set, after world.ground); t = the shot clock (wind)
function W.drawInst(R, world, t)
  if not (world and world.inst) then return 0 end
  local n = 0
  t = t or 0
  for _, q in ipairs(world.inst) do
    local m = W.libMesh(q.id)
    if m then
      local k, tx, tz = q.k, 0, 0
      if q.sway > 0 then tx = q.sway * (sin(t * 0.8 + q.ph) + 0.4 * sin(t * 2.1 + q.ph * 1.7)); tz = q.sway * 0.6 * cos(t * 0.67 + q.ph) end
      local mat = { q.c * k, tx * k, -q.s * k, q.x, 0, k, 0, q.y, q.s * k, tz * k, q.c * k, q.z, 0, 0, 0, 1 }
      if m.foliage then require("src.colosseum.plus.intro.CpcFoliage").draw(R, m, mat, t) else R:lit(m.mesh, mat) end -- cpworld5: leaf cards
      n = n + 1
    end
  end
  return n
end
local function heroOk(r, low, rMax)
  local mx = W.HERO_MAX[CUR or ""] or W.HERO_MAX.default
  if low or r > (rMax or 200) or HEROS >= mx then return false end
  HEROS = HEROS + 1
  return true
end
W.MID_R6 = { grove = 120, rime = 190, default = 260 } -- cpworld7: grove 150 -> 120 (one mid oak -> impostor: pays for the tiered falls + cliff detail inside the 85k real budget) -- cpworld6: mid-tier leaf-card trees only inside this radius (beyond: impostor cards)
W.LOW_MID6 = 2 -- cpworld6: at most this many mid trees in a low (phone) build; the rest impostors
-- the tree kinds: "oak" (forest), "pine", "snowpine", "dead"; h = the old primitive's height
function W.libTree(kind, x, y, z, h, low, rMax)
  if not (W.LIB and INST) then return false end
  local r = sqrt(x * x + z * z)
  local v = hash2(x, z, 2) == 0 and "_a" or "_b"
  local id
  if kind == "dead" then id = "lib_tree_dead" .. v .. "_cpw2"
  elseif W.FOL5 and W.folOk() then -- cpworld5: the leaf-card trees (CpcFoliage): hero near the stage, mid, far impostor cards
    local hero = heroOk(r, false, rMax)
    local tier = (hero and not low) and "hero" or ((hero or (r < 260 and not low)) and "mid" or "far")
    if W.LOD6 ~= false then -- cpworld6: the real-path budget (high <= 85k, low <= 26k verts): a tighter mid ring per place, few mid trees on low
      local midR = W.MID_R6[CUR or ""] or W.MID_R6.default
      if not low and not hero and tier == "mid" and r >= midR then tier = "far" end
      if low and tier == "mid" then
        local nMid = 0
        for _, q in ipairs(INST) do if q.id:find("_mid_", 1, true) and not q.id:find("fern", 1, true) then nMid = nMid + 1 end end
        if nMid >= W.LOW_MID6 then tier = "far" end
      end
    end
    id = "fol5_" .. (kind == "oak" and "oak" or kind) .. "_" .. tier .. "_" .. ({ "a", "b", "c" })[hash2(x, z, 3) + 1]
  else
    local lodOk = libParts("lib_tree_" .. kind .. "_lod_cpw2")
    local hero = heroOk(r, low, rMax) or not lodOk
    id = "lib_tree_" .. kind .. (hero and v or "_lod") .. "_cpw2"
  end
  local sway = (kind == "oak" and 0.012) or (kind == "dead" and 0) or (kind == "snowpine" and 0.004) or 0.007
  return W.libInst(id, x, y - 1, z, (x * 0.37 + z * 0.11) % 6.283, h / 100 * 1.05, sway)
end
local treeOld = W.tree
function W.tree(g, x, y, z, h, trunkCol, leafCol, low) -- cpworld2: the forest tree from the kit (old ball-on-a-stick fallback)
  if W.libTree("oak", x, y, z, h * 1.1, low, 160) then return end
  return treeOld(g, x, y, z, h, trunkCol, leafCol, low)
end
local rockOld = W.rock
function W.rock(g, cx, cy, cz, r, sy, col, sd, seg) -- cpworld2: a sculpted boulder from the kit (perches keep the old shape)
  if W.LIB and INST and r >= 1.5 and (abs(cx) > 30 or abs(cz) > 30) then
    local mossy = CUR == "grove" or CUR == "steppe" or CUR == "mirrorlake"
    local hv = hash2(cx, cz, 3)
    if CUR == "rockvault" and W.CUT11 and require("src.colosseum.plus.intro.CpcPlaces11").put(g, nil, hv == 1 and "lib_rubble_b" or "lib_rubble_a", cx, cy - 0.3, cz, (sd or 0) * 1.3 + cx * 0.01, r * 1.05, r * (sy or 1) * 1.15, { col[1] * 1.75, col[2] * 1.75, col[3] * 1.75 }, r < 11.5) then return end -- cpcmod3: split blocks (the small ones by their light model)
    local id = (mossy and hv ~= 1) and "lib_rock_moss_cpw2" or ((r >= 18 and (seg or 7) >= 9) and "lib_rock_hero_cpw2" or ({ "lib_rock_a_cpw2", "lib_rock_b_cpw2", "lib_rock_c_cpw2" })[hv + 1])
    local tint = (id ~= "lib_rock_moss_cpw2") and { col[1] * 1.5, col[2] * 1.5, col[3] * 1.5 } or nil
    local syk = sy or 1
    if W.libBake(g, id, cx, cy - r * 0.12 * syk, cz, (sd or 0) * 1.3 + cx * 0.01, r * 1.05, r * syk * 1.2, tint) then return end
  end
  return rockOld(g, cx, cy, cz, r, sy, col, sd, seg)
end

-- ==== cpworld3 (user 2026-12-26: "Check other models in the areas for being too primitive as well add detail and polish"):
-- THE SET-PIECE KIT. ORIGINAL Blender-script models (tools/colosseum_plus/assets/make_library_models_cpworld3.py ->
-- data/models/lib_*_cpw3.glb, library_cpworld3.lua) replace the last code-built primitive props of the cpworld2 audit: the
-- keeper's cottage + lighthouse, boats / lifeboat / containers / tanker / the reef freighter, the crawler + sunken sub, the snow
-- camp (dome tents, sled, crates), generator / desk / gantry / floodlight rigs, the shrine + ruined walls, standing stones +
-- carved face, coral heads, ice / thunder / obsidian spikes, snow drifts, the ash plume + vent smoke, and the perch rocks (same
-- footprint + top height: landings unchanged). Baked into the place mesh like the rocks; "_glow" parts go into the glow mesh
-- (emissive), "_lod" models on the low preset. Every placement keeps the old code's rnd() calls in order (the seeded layout of
-- everything else stays put). W.LIB3 = false (or a missing .glb, e.g. headless tests) -> the old primitive. -- cpworld3
W.LIB3 = true
W.stats3 = { set = 0, old = 0, ids = {} }
W.LIB4 = true -- cpworld4: the second set-piece kit (library_cpworld4: lamp / fence posts, buoys, ridge tents, scopes, dish, masts); false -> the old primitives
-- cpcmod1 (user 2026-12-29: "lets make sure the models in the cutscene are revamped as well"): THE CUTSCENE KIT, PASS 9
-- (library_cpcmod1.lua, tools/colosseum_plus/assets/make_library_models_cpcmod1.py, lib_*_cpw9.glb): the net launcher, the
-- carrier, the pier telescope, the REGI vaults' portal + plinth, Ho-Oh's gate / banners / lanterns / stage. Same origins, sizes
-- and lamp spots as the pieces they stand in for. W.CUT9 = false (env CPCMOD1OFF=1) or a missing file -> the older ones.
W.CUT9 = os.getenv("CPCMOD1OFF") ~= "1"
W.NEW9 = { lib_telescope_cpw4 = "lib_telescope_cpw9" }
function W.set9(g, e, id, x, y, z, yaw, k, ky, tint, low, em) return W.CUT9 and W.set3(g, e, id, x, y, z, yaw, k, ky, tint, low, em) or false end
-- cpcmod2: THE CUTSCENE KIT, PASS 10 (library_cpcmod2.lua, tools/colosseum_plus/assets/make_library_models_cpcmod2.py,
-- lib_*_cpw8.glb): the birds' perches, LUGIA's stacks, RAYQUAZA's spire + buttes, DEOXYS' meteorite + crystals, the observatory,
-- LATIOS' freighter + containers, the vents + smoke, SUICUNE's stone; plus tapered foam / glints, lava
-- cracks and scorch marks that lie on the ground. Same spots, sizes and seeded layout. W.CUT10 = false (env CPCMOD2OFF=1) or a
-- missing file -> the older ones.
W.CUT10 = os.getenv("CPCMOD2OFF") ~= "1"
W.NEW10 = { lib_perch_cpw3 = "lib_perch_cpw8", lib_perch_snow_cpw3 = "lib_perch_snow_cpw8", lib_wreck_stern_cpw3 = "lib_freighter_stern_cpw8", lib_wreck_bow_cpw3 = "lib_freighter_bow_cpw8",
  lib_container_a_cpw3 = "lib_seacan_a_cpw8", lib_container_b_cpw3 = "lib_seacan_b_cpw8", lib_smoke_cpw3 = "lib_ventplume_cpw8" }
function W.set10(g, e, id, x, y, z, yaw, k, ky, tint, low, em) return W.CUT10 and W.set3(g, e, id, x, y, z, yaw, k, ky, tint, low, em) or false end
-- cpcmod3: THE CUTSCENE KIT, PASS 11 (library_cpcmod3.lua, make_library_models_cpcmod3.py, lib_*_cpw7.glb, intro/CpcPlaces11.lua):
-- GROUDON's lava, basalt and mountain, KYOGRE's sea bed, LATIOS' containers, RAIKOU's stones, the observatory's annex, the REGI
-- vaults' walls, pillars and rockfall. Same spots, sizes and seeded layout. W.CUT11 = false (env CPCMOD3OFF=1) or a missing file -> the older ones.
W.CUT11 = os.getenv("CPCMOD3OFF") ~= "1"
W.NEW11 = { lib_container_a_cpw3 = "lib_seacan_c_cpw7", lib_container_b_cpw3 = "lib_seacan_d_cpw7", lib_standing_a_cpw3 = "lib_henge_a_cpw7", lib_standing_b_cpw3 = "lib_henge_b_cpw7" }
local function P11() return require("src.colosseum.plus.intro.CpcPlaces11") end
function W.new10(id) local n1 = W.CUT11 and W.NEW11[id]; if n1 and (CUR == "steppe" or not n1:find("henge")) --[[ (the hewn stones are RAIKOU's: the grove is at its vertex limit) ]] and libParts(n1) then return n1 end --[[ cpcmod3 ]] local n = W.CUT10 and W.NEW10[id]; if n and libParts(n) then return n end end
local function raw10(g, p, n, c, em) g.v[#g.v + 1] = { p[1], p[2], p[3], n[1], n[2], n[3], c[1], c[2], c[3], em or 0 } end
local UP10 = { 0, 1, 0 }
-- a tapered stroke lying on the ground: pts = { x, y, z, half width, colour }; drawn as a strip with pointed ends
function W.stroke10(g, pts, em)
  local L, R = {}, {}
  for i, p in ipairs(pts) do
    local a, b = pts[max(1, i - 1)], pts[min(#pts, i + 1)]
    local dx, dz = b[1] - a[1], b[3] - a[3]; local l = max(1e-4, sqrt(dx * dx + dz * dz)); dx, dz = dx / l * p[4], dz / l * p[4]
    L[i], R[i] = { p[1] - dz, p[2], p[3] + dx }, { p[1] + dz, p[2], p[3] - dx }
  end
  for i = 1, #pts - 1 do
    local c0, c1 = pts[i][5], pts[i + 1][5]
    if pts[i][4] > 1e-3 then raw10(g, L[i], UP10, c0, em); raw10(g, R[i], UP10, c0, em); raw10(g, R[i + 1], UP10, c1, em) end
    if pts[i + 1][4] > 1e-3 then raw10(g, L[i], UP10, c0, em); raw10(g, R[i + 1], UP10, c1, em); raw10(g, L[i + 1], UP10, c1, em) end
  end
end
-- a jagged lava crack from (x0, z0) to (x1, z1): a charred lip (g) round a hot core (e) with one side branch; no rnd calls
function W.lava10(g, e, at, x0, z0, x1, z1, w)
  if not W.CUT10 then return false end
  local dx, dz = x1 - x0, z1 - z0; local L = max(1, sqrt(dx * dx + dz * dz)); local nx, nz = -dz / L, dx / L
  local n = max(6, min(16, floor(L / 5.5))); local h = hash2(x0, z0, 97); w = w * 0.75
  local function line(ax, az, bx, bz, m, k)
    local lip, core = {}, {}
    for i = 0, m do local t = i / m
      local j = (i == 0 or i == m) and 0 or (((h * 7 + i * i * 13 + i * 5) % 11 - 5) / 5 * 0.5 + sin(i * 0.9 + h)) * min(3.4, L * 0.045)
      local x, z = ax + (bx - ax) * t + nx * j, az + (bz - az) * t + nz * j
      local f = (0.35 + 0.65 * sin(pi * min(1, t * 1.15 + 0.08))) * (0.75 + ((h + i * 5) % 7) / 14) * k
      if i == m then f = 0 end
      local y = at(x, z)
      lip[#lip + 1] = { x, y + 0.22, z, w * 2.3 * f, { 0.07, 0.035, 0.03 } }
      core[#core + 1] = { x, y + 0.34, z, w * f, (i % 2 == 0) and { 1.0, 0.5, 0.12 } or { 0.92, 0.3, 0.05 } }
    end
    W.stroke10(g, lip); W.stroke10(e, core, 0.85)
    return core
  end
  local c = line(x0, z0, x1, z1, n, 1)
  local b = c[2 + h % max(1, n - 3)]; local s = (h % 2 == 0) and 1 or -1
  line(b[1], b[3], b[1] + dx / L * L * 0.22 + nx * s * L * 0.2, b[3] + dz / L * L * 0.22 + nz * s * L * 0.2, 4, 0.6)
  return true
end
local function mesh9(id, em) -- a kit model as one mesh (em = the baked vertices' emissive); nil when it can't be drawn
  local P = W.CUT9 and W.LIB and libParts(id)
  if not P then return nil end
  local g = Gfx.geo()
  for _, nm in ipairs(P) do Glb.add(g, nm, 0, 0, 0, 0, 1, { emit = em }) end
  return g:count() > 0 and g:mesh() or nil
end
local function has3(id) if id:find("_cpw4$") then return W.LIB and W.LIB3 and W.LIB4 and libParts(id) end; --[[ cpworld4: the cpw4 props sit on the cpw3 layer (LIB3 = false = all old primitives) ]] return W.LIB and W.LIB3 and libParts(id) end
local function used3(id) W.stats3.set = W.stats3.set + 1; W.stats3.ids[id] = (W.stats3.ids[id] or 0) + 1 end
W.has3 = has3
function W.libPick(id, low) -- the low preset's model when there is one
  if low then local l = id:gsub("(_cpw%d)$", "_lod%1"); if libParts(l) then return l end end -- cpworld4: _cpw3 and _cpw4 kits
  return id
end
local function glowOf(pid, id)
  local gid = pid:gsub("(_cpw%d)$", "_glow%1") -- cpworld4
  if libParts(gid) then return gid end
  gid = id:gsub("(_cpw%d)$", "_glow%1") -- cpworld4
  return libParts(gid) and gid or nil
end
-- bake through an arbitrary frame: local x -> fwd, y -> up (orthogonalised), z -> fwd x up; k = x/z scale, ky = y scale
function W.libBakeFrame(g, id, o, fwd, up, k, ky, tint, em)
  if W._co then W.tick() end -- cpworld4: a spread build may pause here
  local P = W.LIB and libParts(id)
  if not P then W.libStats.miss = W.libStats.miss + 1; return false end
  local f = Cam.norm(fwd)
  local r = Cam.norm(Cam.cross(f, up))
  local u = Cam.cross(r, f)
  ky = ky or k
  if em == nil and W.LAND4 then em = require("src.colosseum.plus.intro.CpcLand4").glossOf(id) end -- cpworld4: kit material
  local v = g.v
  for _, nm in ipairs(P) do
    local m = Glb.load(nm)
    for _, t in ipairs(m and m.tris or {}) do
      for i = 1, 3 do
        local p = t[i]
        local a, b, c = p[1] * k, p[2] * ky, p[3] * k
        local nx, ny, nz = p[4] / k, p[5] / ky, p[6] / k
        local wx, wy, wz = f[1] * nx + u[1] * ny + r[1] * nz, f[2] * nx + u[2] * ny + r[2] * nz, f[3] * nx + u[3] * ny + r[3] * nz
        local nl = sqrt(wx * wx + wy * wy + wz * wz); if nl > 1e-9 then wx, wy, wz = wx / nl, wy / nl, wz / nl end
        local cr, cg, cb = p[7], p[8], p[9]
        if tint then cr, cg, cb = min(1, cr * tint[1]), min(1, cg * tint[2]), min(1, cb * tint[3]) end
        v[#v + 1] = { o[1] + f[1] * a + u[1] * b + r[1] * c, o[2] + f[2] * a + u[2] * b + r[2] * c, o[3] + f[3] * a + u[3] * b + r[3] * c, wx, wy, wz, cr, cg, cb, em or 0 }
      end
    end
  end
  W.libStats.baked = W.libStats.baked + 1
  return true
end
-- a set piece at (x, y, z) turned by yaw (+ its lit faces into e); false -> the caller draws its old primitive
function W.set3(g, e, id, x, y, z, yaw, k, ky, tint, low, em)
  if not has3(id) then W.stats3.old = W.stats3.old + 1; return false end
  local pid = W.libPick(id, low)
  if W.CUT9 and W.NEW9[id] and libParts(W.NEW9[id]) then pid = W.libPick(W.NEW9[id], low) end -- cpcmod1: the re-made model at the same spot
  local n10 = W.new10(id); if n10 then pid = W.libPick(n10, low) end -- cpcmod2
  if not W.libBake(g, pid, x, y, z, yaw, k, ky, tint) then return false end
  if pid:find("_cpw8$") then local t10 = pid:gsub("(_cpw8)$", "_trim%1"); if libParts(t10) then W.libBake(g, t10, x, y, z, yaw, k, ky, tint) end end -- cpcmod2: its metalwork
  local gid = e and glowOf(pid, id)
  if gid then W.libBake(e, gid, x, y, z, yaw, k, ky, nil, em or 0.95) end
  used3(id)
  return true
end
function W.frame3(g, e, id, o, fwd, up, k, ky, tint, low, em) -- the same through a frame (tilted wrecks, leaning spikes)
  if not has3(id) then W.stats3.old = W.stats3.old + 1; return false end
  local pid = W.libPick(id, low)
  local n10 = W.new10(id); if n10 then pid = W.libPick(n10, low) end -- cpcmod2
  if not W.libBakeFrame(g, pid, o, fwd, up, k, ky, tint) then return false end
  if pid:find("_cpw8$") then local t10 = pid:gsub("(_cpw8)$", "_trim%1"); if libParts(t10) then W.libBakeFrame(g, t10, o, fwd, up, k, ky, tint) end end -- cpcmod2
  local gid = e and glowOf(pid, id)
  if gid then W.libBakeFrame(e, gid, o, fwd, up, k, ky, nil, em or 0.95) end
  used3(id)
  return true
end
-- a spike / crystal from p0 to p1 (the old W.prism's ends): kind "icespire" | "thunderspike" | "obsidian"; k = base radius
function W.spike3(g, kind, p0, p1, k, tint)
  local id = "lib_" .. kind .. (hash2(p0[1], p0[3], 2) == 0 and "_a" or "_b") .. "_cpw3"
  if not has3(id) then W.stats3.old = W.stats3.old + 1; return false end
  local ax = Cam.sub(p1, p0)
  local L = sqrt(ax[1] ^ 2 + ax[2] ^ 2 + ax[3] ^ 2)
  if L < 1e-3 then return true end
  local up = Cam.scale(ax, 1 / L)
  local f1 = Cam.norm(Cam.cross(abs(up[3]) < 0.9 and { 0, 0, 1 } or { 1, 0, 0 }, up))
  local f2 = Cam.cross(up, f1)
  local a = (p0[1] * 0.37 + p0[3] * 0.11) % 6.283
  local fwd = { f1[1] * cos(a) + f2[1] * sin(a), f1[2] * cos(a) + f2[2] * sin(a), f1[3] * cos(a) + f2[3] * sin(a) }
  if not W.libBakeFrame(g, id, p0, fwd, up, k, L, tint) then return false end
  used3(id)
  return true
end
-- cpworld4: a lamp post whose lantern sits where the old ball did (post height h; the kit post's lantern centre is y 30)
function W.lamp4(g, e, x, y, z, h, low) if low then return false end; local k = (h + 1) / 30; return W.set3(g, e, "lib_lamppost_cpw4", x, y, z, (x * 0.37 + z * 0.11) % 6.283, k, k, nil, low, 1) end
-- cpworld4: a kit model laid along p0 -> p1 (its local +y on the segment; L / unit = ky), e.g. the toppled lattice mast
function W.lay4(g, e, id, p0, p1, unit, k, low)
  if not has3(id) then W.stats3.old = W.stats3.old + 1; return false end
  local ax = Cam.sub(p1, p0)
  local L = sqrt(ax[1] ^ 2 + ax[2] ^ 2 + ax[3] ^ 2)
  if L < 1e-3 then return true end
  local up = Cam.scale(ax, 1 / L)
  local f = Cam.norm(Cam.cross(up, { 0, 1, 0 }))
  return W.frame3(g, e, id, p0, f, up, k or 1, L / unit, nil, low, 1)
end
local function yawOf(x, z) return (x * 0.37 + z * 0.11) % 6.283 end

-- ==== the terrain: a polar height field ===========================================================================
-- T = { amp, freq, stage (flat radius), rise (skyline height), riseAt (where it starts), low / high / steep / cap colours,
--   capY, kind ("dunes" "crater" "sea" "cave" "mesa" ...), base (y offset) }
local function heightAt(T, x, z)
  local r = sqrt(x * x + z * z)
  local flat = smooth(T.stage * 0.6, T.stage * 1.6, r)
  local h = fbm(x * T.freq, z * T.freq, 4) * T.amp * flat
  if T.kind == "dunes" then h = (abs(sin(x * 0.018 + z * 0.006 + fbm(x * 0.004, z * 0.004, 2) * 3)) * 0.8 + fbm(x * 0.01, z * 0.01, 2) * 0.4) * T.amp * flat end
  if T.kind == "crater" then local cr = T.crater or 260; h = h - (r < cr and (1 - (r / cr) ^ 2) * 40 or 0) + 34 * math.exp(-((r - cr) / 50) ^ 2) end
  h = h + smooth(T.riseAt or 380, T.riseAt2 or 1300, r) * (T.rise or 200) * (0.7 + 0.5 * (fbm(x * 0.0022, z * 0.0022, 3) * 0.5 + 0.5))
  if W.LAND4 then h = require("src.colosseum.plus.intro.CpcLand4").detail(T, x, z, r, h, flat) end -- cpworld4: gullies, strata, grit
  return h + (T.base or 0)
end
W.heightAt = heightAt
-- cpcmod2: DEOXYS' crystals (lit, facet-shaded) from p0 to p1; and a scorch mark burnt into the ground, fading outward
W.TELE10 = { [1] = true, [4] = true }
function W.shard10(e, p0, p1, r0, low)
  if not W.CUT10 then return false end
  local id = W.libPick(hash2(p0[1], p0[3], 2) == 0 and "lib_starshard_a_cpw8" or "lib_starshard_b_cpw8", low)
  if not libParts(id) then return false end
  local ax = Cam.sub(p1, p0); local L = sqrt(ax[1] ^ 2 + ax[2] ^ 2 + ax[3] ^ 2)
  local up = Cam.scale(ax, 1 / max(1e-3, L)); local f = Cam.norm(Cam.cross({ 0, 0, 1 }, up))
  return W.libBakeFrame(e, id, p0, f, up, r0 * 7.5, L, nil, 0.85)
end
function W.scorch10(g, T, x0, z0, x1, z1, w, low)
  local n, P = low and 4 or 8, {}
  local h = hash2(x0, z0, 31)
  for i = 0, n do local t = i / n; local x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
    local gc = mix(T.low, T.high, 0.25)
    P[i + 1] = { x, heightAt(T, x, z) + 0.45, z, w * (1 - t) ^ 0.7 * (i == 0 and 0.3 or (0.75 + ((h + i * 7) % 5) * 0.1)), mix({ 0.075, 0.06, 0.07 }, gc, t * 0.9) } end
  W.stroke10(g, P)
end
-- cpworld4 (USER: "Some landscapes still loook low poly and ice and other things that should have reflections don't"): the
-- landscape pass (CpcLand4: LOD rings, smooth + detail normals, material blends, gullies / strata, ridged far ranges, gloss
-- codes) and the reflective shader (CpcGfx4, drawn by CpcBeat / CpcChase). false -> the cpworld3 look.
W.LAND4 = true
local terrainOld
local function terrain(g, T, low)
  if W.LAND4 then local okL, done = pcall(require("src.colosseum.plus.intro.CpcLand4").terrain, g, T, low, heightAt); if okL and done then return end end -- cpworld4
  return terrainOld(g, T, low)
end
terrainOld = function(g, T, low) -- cpworld4: the cpworld3 polar terrain (LAND4 off)
  local nr, ns = low and 14 or 24, low and 30 or 52
  local R = T.radius or 1900
  local rad = {}
  for i = 0, nr do local t = i / nr; rad[i] = (t ^ 1.9) * R end
  local P = {}
  for i = 0, nr do
    P[i] = {}
    for j = 0, ns - 1 do
      local a = j / ns * 2 * pi + (i % 2) * pi / ns
      local x, z = cos(a) * rad[i], sin(a) * rad[i]
      P[i][j] = { x, heightAt(T, x, z), z }
    end
  end
  local hiRef = max(10, (T.rise or 200) * 0.6)
  local function col(a, b, c)
    local y = (a[2] + b[2] + c[2]) / 3
    local n = Cam.norm(Cam.cross(Cam.sub(b, a), Cam.sub(c, a)))
    local ny = abs(n[2])
    local cc = mix(T.low, T.high, (y - (T.base or 0)) / hiRef + noise(a[1] * 0.02, a[3] * 0.02) * 0.15)
    if T.steep and ny < 0.8 then cc = mix(cc, T.steep, (0.8 - ny) * 3) end
    if T.cap and y > (T.capY or 1e9) and ny > 0.45 then cc = mix(cc, T.cap, (y - T.capY) / 40 + 0.4) end
    return shade(cc, 0.92 + 0.12 * noise(a[1] * 0.05, a[3] * 0.05))
  end
  for i = 0, nr - 1 do
    for j = 0, ns - 1 do
      local j1 = (j + 1) % ns
      local a, b, c, d = P[i][j], P[i + 1][j], P[i + 1][j1], P[i][j1]
      if i == 0 then g:tri({ 0, heightAt(T, 0, 0), 0 }, b, c, col(a, b, c), 0)
      else g:tri(a, b, c, col(a, b, c), 0); g:tri(a, c, d, col(a, c, d), 0) end
    end
  end
end
W.terrainInto = terrain

-- the per-place terrain recipes (colours fit the montage's own ground / rock palette)
W.TERRAIN = {
  caldera = { amp = 10, freq = 0.006, stage = 90, rise = 260, riseAt = 300, low = { 0.16, 0.1, 0.09 }, high = { 0.3, 0.18, 0.13 }, steep = { 0.12, 0.08, 0.07 } },
  deep = { amp = 14, freq = 0.008, stage = 80, rise = 240, riseAt = 280, low = { 0.08, 0.16, 0.18 }, high = { 0.12, 0.2, 0.22 }, steep = { 0.06, 0.1, 0.13 } },
  isles = { amp = 6, freq = 0.005, stage = 120, rise = 0, low = { 0.05, 0.08, 0.1 }, high = { 0.1, 0.12, 0.12 }, base = -30 },
  shoals = { amp = 6, freq = 0.005, stage = 120, rise = 0, low = { 0.04, 0.06, 0.08 }, high = { 0.08, 0.1, 0.11 }, base = -30 },
  vaults = { amp = 4, freq = 0.01, stage = 140, rise = 380, riseAt = 260, riseAt2 = 520, low = { 0.2, 0.17, 0.15 }, high = { 0.28, 0.25, 0.22 }, steep = { 0.14, 0.12, 0.11 } }, -- cpworld1: lighter stone (the end frames went black)
  spire = { amp = 30, freq = 0.004, stage = 60, rise = 120, riseAt = 400, low = { 0.36, 0.28, 0.22 }, high = { 0.46, 0.36, 0.28 }, steep = { 0.3, 0.22, 0.18 } },
  observatory = { amp = 8, freq = 0.006, stage = 140, rise = 140, riseAt = 420, low = { 0.18, 0.15, 0.16 }, high = { 0.26, 0.22, 0.22 }, steep = { 0.14, 0.12, 0.13 } },
  starfall = { amp = 8, freq = 0.006, stage = 50, rise = 120, riseAt = 500, kind = "crater", crater = 240, low = { 0.2, 0.17, 0.16 }, high = { 0.3, 0.26, 0.26 }, steep = { 0.15, 0.12, 0.13 } },
  grove = { amp = 10, freq = 0.008, stage = 70, rise = 160, riseAt = 360, low = { 0.08, 0.14, 0.06 }, high = { 0.12, 0.2, 0.08 }, steep = { 0.14, 0.1, 0.07 } },
  summit = { amp = 12, freq = 0.006, stage = 90, rise = -160, riseAt = 260, riseAt2 = 900, low = { 0.36, 0.3, 0.26 }, high = { 0.44, 0.38, 0.32 }, steep = { 0.3, 0.25, 0.22 } },
  rime = { amp = 14, freq = 0.007, stage = 70, rise = 420, riseAt = 300, low = { 0.46, 0.52, 0.6 }, high = { 0.56, 0.61, 0.7 }, steep = { 0.26, 0.32, 0.42 }, cap = { 0.68, 0.72, 0.8 }, capY = 120 }, -- (r1: blew out under the bloom) cpwreck4: darker again (wreck3 sheets: still white-out)
  thunder = { amp = 18, freq = 0.009, stage = 60, rise = 380, riseAt = 280, low = { 0.2, 0.2, 0.24 }, high = { 0.28, 0.28, 0.32 }, steep = { 0.14, 0.14, 0.17 } },
  emberrim = { amp = 16, freq = 0.008, stage = 60, rise = 340, riseAt = 280, low = { 0.12, 0.07, 0.06 }, high = { 0.24, 0.13, 0.1 }, steep = { 0.08, 0.05, 0.05 } },
  steppe = { amp = 12, freq = 0.004, stage = 90, rise = 120, riseAt = 600, low = { 0.3, 0.33, 0.16 }, high = { 0.36, 0.38, 0.2 }, steep = { 0.3, 0.27, 0.22 } },
  ashen = { amp = 10, freq = 0.006, stage = 80, rise = 150, riseAt = 450, low = { 0.16, 0.14, 0.13 }, high = { 0.24, 0.2, 0.18 }, steep = { 0.12, 0.1, 0.09 } },
  mirrorlake = { amp = 8, freq = 0.006, stage = 160, rise = 220, riseAt = 420, low = { 0.12, 0.16, 0.14 }, high = { 0.2, 0.26, 0.2 }, steep = { 0.2, 0.22, 0.26 }, base = -8 },
}
W.WATER = { -- places with a water surface at y = 0 (drawn translucent over the bed, reflections between)
  isles = { col = { 0.06, 0.14, 0.24 }, a = 0.82, hi = { 0.5, 0.6, 0.8 } }, shoals = { col = { 0.08, 0.12, 0.15 }, a = 0.85, hi = { 0.6, 0.66, 0.72 } },
  mirrorlake = { col = { 0.08, 0.16, 0.26 }, a = 0.72, hi = { 0.6, 0.8, 1.0 } },
}

-- ==== the dressing per place ======================================================================================
local D = {}
W._D = D -- cpwreck6: the dressing table (tests build a place with its dressing left out)
local function ground(T, x, z) return heightAt(T, x, z) end
local KEEP = nil -- the beat camera's keep-out points { x, z, r } (props there would fill the lens)
-- cpworld4: SPREAD BUILDS. W.build run inside a coroutine (CpcShots.prebuildStep) yields at W.tick() once its frame's slice
-- (W._co.deadline) is spent; the module's build state (seed, keep-outs, instance list, pending waterfall) is kept across the
-- yield so a build can never see another's. Outside that coroutine W.tick() is a no-op.
W._co = nil
function W.tick()
  local c = W._co
  if not (c and coroutine.running() == c.th and love.timer.getTime() > c.deadline) then return end
  local s1, s2, s3, s4, s5, s6 = seedN, KEEP, INST, CUR, HEROS, W._fallPend
  coroutine.yield()
  seedN, KEEP, INST, CUR, HEROS, W._fallPend = s1, s2, s3, s4, s5, s6
end
local function kept(x, z) for _, k in ipairs(KEEP or {}) do if (x - k[1]) ^ 2 + (z - k[2]) ^ 2 < k[3] * k[3] then return true end end; return false end
local function ringAt(n, r0, r1, f) for i = 1, n do local a = i / n * 2 * pi + rnd(-0.25, 0.25); local r = rnd(r0, r1); local x, z = cos(a) * r, sin(a) * r; if not kept(x, z) then f(x, z, i) end end end
local function keptK(x, z, k) for _, q in ipairs(KEEP or {}) do if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < (q[3] * k) ^ 2 then return true end end; return false end -- cpworld1: a wider keep-out for tall pieces

function D.caldera(g, e, T, low) -- basalt columns, lava rivers + pools, boulders
  ringAt(low and 10 or 22, 110, 320, function(x, z) local h = rnd(16, 60); local r0, r1 = rnd(5, 9), rnd(4, 7) -- cpworld1: tall columns keep clear of the eyes (GROUDON's first frame had a dark pillar at the edge)
    if not keptK(x, z, 2.2) and not P11().put(g, nil, hash2(x, z, 2) == 0 and "lib_basalt_a" or "lib_basalt_b", x, ground(T, x, z) - 2, z, yawOf(x, z), r0 * 1.7, h + 2, { 0.62, 0.55, 0.55 }, low or x * x + z * z > 145 * 145) --[[ cpcmod3: jointed columns ]] then W.prism(g, { x, ground(T, x, z) - 2, z }, { x, ground(T, x, z) + h, z }, r0, r1, 6, { 0.1, 0.07, 0.07 }, 0) end end)
  for k = 1, (low and 2 or 3) do -- lava rivers: emissive ribbons on the ground, winding out from the stage
    local a = k / 3 * 2 * pi + 0.4
    local px, pz = cos(a) * 50, sin(a) * 50
    local line11 = { { px, pz, 3.4 } } -- cpcmod3: the same line, drawn as a crusted river below
    for s = 1, (low and 8 or 14) do
      local na = a + sin(s * 0.7 + k) * 0.35
      local nx, nz = px + cos(na) * 26, pz + sin(na) * 26
      local w = 3.4 + s * 0.25
      local ox, oz = -sin(na) * w, cos(na) * w
      if not W.CUT11 then -- cpcmod3
      e:quad({ px - ox, ground(T, px, pz) + 0.4, pz - oz }, { px + ox, ground(T, px, pz) + 0.4, pz + oz }, { nx + ox, ground(T, nx, nz) + 0.4, nz + oz }, { nx - ox, ground(T, nx, nz) + 0.4, nz - oz }, { 1.0, 0.42, 0.08 }, 1)
      end
      px, pz = nx, nz
      line11[s + 1] = { px, pz, w } -- cpcmod3
    end
    P11().river(g, e, function(x, z) return ground(T, x, z) end, line11, low) -- cpcmod3
  end
  ringAt(low and 3 or 5, 70, 140, function(x, z) local r0, r1 = rnd(6, 12), rnd(6, 12); if P11().pool(g, e, function(ax, az) return ground(T, ax, az) end, x, z, r0, r1, low) then return end --[[ cpcmod3 ]] e:cyl(x, z, r0, r1, 0, 0.6, 12, { 1.0, 0.5, 0.1 }, 1, true, ground(T, x, z)) end)
  ringAt(low and 6 or 14, 60, 260, function(x, z) W.rock(g, x, ground(T, x, z), z, rnd(4, 12), 0.7, { 0.2, 0.13, 0.11 }, rnd(0, 50), low and 6 or 8) end)
end
function D.deep(g, e, T, low) -- the drowned cove: rock arches, kelp, coral, glowing anemones, a ceiling of rock
  ringAt(low and 12 or 26, 60, 240, function(x, z) local y = ground(T, x, z); local h = rnd(30, 70); local bx, bz = x, z
    local kelp11 = P11().put(g, nil, hash2(x, z, 2) == 0 and "lib_kelp_a" or "lib_kelp_b", x, y - 0.5, z, yawOf(x, z), h * 0.9, h, { 1.3, 1.6, 1.4 }, low or x * x + z * z > 150 * 150) -- cpcmod3: leafed kelp (the draws below keep the layout)
    for s = 1, (low and 3 or 5) do local nx, nz = bx + rnd(-3, 3), bz + rnd(-3, 3); if not kelp11 then W.prism(g, { bx, y + (s - 1) * h / 5, bz }, { nx, y + s * h / 5, nz }, 1.2, 0.9, 4, { 0.12, 0.3, 0.14 }, 0) end; bx, bz = nx, nz end end)
  ringAt(low and 8 or 18, 50, 200, function(x, z) local r = rnd(3, 8); local col = ({ { 0.6, 0.25, 0.3 }, { 0.7, 0.45, 0.2 }, { 0.35, 0.25, 0.55 } })[floor(rnd(1, 3.99))] -- cpworld3: coral heads from the kit
    if not W.set3(g, nil, ({ "lib_coral_brain_cpw3", "lib_coral_table_cpw3", "lib_coral_branch_cpw3" })[hash2(x, z, 3) + 1], x, ground(T, x, z) - 0.3, z, yawOf(x, z), r, r * 0.95, { col[1] * 1.3, col[2] * 1.3, col[3] * 1.3 }) then
      g:sphere(x, ground(T, x, z), z, r, 7, 4, col, 0, 0, pi / 2, 0.7) end end)
  ringAt(low and 6 or 12, 40, 160, function(x, z) e:sphere(x, ground(T, x, z) + 1, z, rnd(1, 2), 6, 3, { 0.3, 0.9, 1.0 }, 0.8) end)
  for k = 1, (low and 2 or 3) do local a = k * 2.1; local cx, cz = cos(a) * 150, sin(a) * 150
    if not P11().put(g, nil, "lib_seaarch", cx, ground(T, cx, cz) - 6, cz, 0, 1, 1, { 0.95, 1.0, 1.0 }, low) then --[[ cpcmod3: the bedded arch ]] g:torus(cx, ground(T, cx, cz) - 6, cz, 40, 9, low and 10 or 16, 6, { 0.1, 0.16, 0.2 }, 0, function(p, n) return { p[1], cx * 0 + (p[3] - cz) + ground(T, cx, cz) - 6, cz + (p[2] - ground(T, cx, cz) + 6) }, { n[1], n[3], n[2] } end) end end
  g:sphere(0, 40, 0, 520, low and 14 or 22, 4, { 0.05, 0.09, 0.12 }, 0, pi * 0.12, pi / 2, 0.45) -- the cave roof
end
function D.isles(g, e, T, low) -- islets, the lighthouse isle, the wreck on the reef
  ringAt(low and 5 or 9, 140, 420, function(x, z) W.rock(g, x, -4, z, rnd(14, 36), 0.55, { 0.18, 0.17, 0.16 }, rnd(0, 50), low and 7 or 10) end)
  W.rock(g, -160, -6, -120, 46, 0.5, { 0.2, 0.19, 0.17 }, 3, low and 8 or 12)
  if not W.set3(g, e, "lib_lighthouse_cpw3", -160, 14, -120, 0.6, 1, 1, nil, low, 1) then -- cpworld3: the kit's lighthouse (old banded cylinders below)
    for k = 0, 5 do local y0 = 14 + k * 14; g:cyl(-160, -120, 10 - k * 0.5, 9.5 - k * 0.5, y0, y0 + 14, low and 10 or 16, (k % 2 == 0) and { 0.88, 0.88, 0.84 } or { 0.7, 0.16, 0.14 }, 0, false) end
    g:cyl(-160, -120, 12, 12, 98, 100, 14, { 0.2, 0.2, 0.22 }, 0, true); e:cyl(-160, -120, 6, 6, 100, 108, 12, { 1.0, 0.92, 0.7 }, 1, true); g:cyl(-160, -120, 7, 0.5, 108, 115, 10, { 0.25, 0.1, 0.1 }, 0, false)
  end
  if not W.frame3(g, e, "lib_wreck_bow_cpw3", { 176, -7, 52 }, { 0.9, 0.3, 0.12 }, { -0.08, 1, 0.22 }, 0.5, 0.5, nil, low) then -- cpworld3: the wreck on the reef = the kit's broken bow
    local f = function(p) local c, s = cos(0.5), sin(0.5); local x, y, z = p[1] - 170, p[2], p[3] - 60; return { 170 + x * c - y * s * 0.3, y * c + x * s * 0.25, 60 + z } end
    g:box(140, -8, 40, 210, 10, 64, { 0.24, 0.17, 0.12 }, 0, f); g:box(170, 10, 50, 174, 46, 54, { 0.2, 0.14, 0.1 }, 0, f)
  end
end
function D.shoals(g, e, T, low) -- sea stacks round the whirl
  ringAt(low and 6 or 11, 180, 480, function(x, z) local h = rnd(40, 110); local p1, r0, r1 = { x + rnd(-6, 6), h, z + rnd(-6, 6) }, rnd(14, 26), rnd(6, 12) -- cpcmod2: (same rnd calls)
    if not W.set10(g, nil, ({ "lib_seastack_a_cpw8", "lib_seastack_b_cpw8", "lib_seastack_c_cpw8" })[hash2(x, z, 3) + 1], x, -30, z, yawOf(x, z), r0 * 1.1, h + 30, { 0.4, 0.42, 0.47 }, low) then W.prism(g, { x, -30, z }, p1, r0, r1, low and 6 or 8, { 0.14, 0.15, 0.17 }, 0) end end) -- cpcmod2: sculpted stacks
  -- cpwreck6: the whirl's foam rings, spray at the stacks' feet, gull-roost caps, a snapped channel marker, drifting wreckage
  for k = 1, (low and 2 or 4) do -- cpwreck6: foam - broken, uneven streaks spiralling in (r2: full rings read as drawn circles)
    local R0, n = 70 + k * 55, low and 18 or 34
    for s = 0, n - 1 do
      if rnd(0, 1) < 0.62 then
        local a0, a1 = s / n * 2 * pi + k * 0.7, (s + rnd(0.5, 0.95)) / n * 2 * pi + k * 0.7
        local r0, r1 = R0 - s * 0.9 + rnd(-6, 6), R0 - (s + 1) * 0.9 + rnd(-6, 6)
        local w0, w1 = rnd(1.5, 4.5), rnd(1.5, 4.5)
        local y = 0.45 + k * 0.05
        if W.CUT10 then -- cpcmod2: a curved streak that thins out at both ends, broken by its own holes
          local P, m, am = {}, low and 3 or 5, a1 - a0
          for i = 0, m do local t = i / m; local a, r = a0 + am * t, r0 + (r1 - r0) * t; P[i + 1] = { cos(a) * r, y, sin(a) * r, (w0 + (w1 - w0) * t) * sin(pi * t) * (0.55 + 0.25 * sin(i * 2.4 + s)), { 0.5, 0.56, 0.6 } } end
          W.stroke10(e, P, 0.16)
        else e:quad({ cos(a0) * (r0 - w0), y, sin(a0) * (r0 - w0) }, { cos(a1) * (r1 - w1), y, sin(a1) * (r1 - w1) }, { cos(a1) * (r1 + w1), y, sin(a1) * (r1 + w1) }, { cos(a0) * (r0 + w0), y, sin(a0) * (r0 + w0) }, { 0.5, 0.56, 0.6 }, 0.16) end -- cpcmod2
      end
    end
  end
  ringAt(low and 6 or 11, 180, 480, function(x, z) for s = 1, (low and 2 or 4) do e:sphere(x + rnd(-14, 14), rnd(0, 4), z + rnd(-14, 14), rnd(3, 7), 6, 3, { 0.7, 0.76, 0.8 }, 0.25, 0, pi / 2, 0.5) end end) -- cpwreck6: spray
  ringAt(low and 3 or 6, 200, 460, function(x, z) local h = rnd(26, 50); W.rock(g, x, h - 8, z, rnd(10, 16), 0.8, { 0.15, 0.16, 0.18 }, rnd(0, 40), low and 6 or 8); g:sphere(x, h + 2, z, rnd(6, 9), 7, 3, { 0.66, 0.66, 0.62 }, 0, 0, pi / 2, 0.35) end) -- cpwreck6: roost caps
  if not kept(150, -170) then -- cpwreck6: the snapped channel marker (a cage beacon on a leaning pole, its lamp still blinking)
    W.prism(g, { 150, -30, -170 }, { 162, 34, -164 }, 2.4, 1.8, 6, { 0.32, 0.12, 0.1 }, 0)
    g:box(156, 34, -168, 168, 46, -158, { 0.5, 0.14, 0.1 }, 0); e:sphere(162, 50, -163, 2.4, 6, 4, { 1.0, 0.3, 0.2 }, 1)
    g:cyl(150, -170, 10, 8, -2, 3, 12, { 0.18, 0.18, 0.2 }, 0, true)
  end
  ringAt(low and 5 or 12, 90, 300, function(x, z) local a = rnd(0, pi); local L = rnd(8, 18); local c, s = cos(a), sin(a) -- cpwreck6: drifting planks / crates
    if rnd(0, 1) < 0.6 then g:box(-L, -0.6, -1.6, L, 0.8, 1.6, { 0.3, 0.22, 0.15 }, 0, function(p) return { x + p[1] * c - p[3] * s, p[2], z + p[1] * s + p[3] * c } end)
    elseif not W.set3(g, nil, "lib_crate_a_cpw3", x, -2.4, z, yawOf(x, z), 4, 2.7) then g:box(x - 4, -2, z - 4, x + 4, 3, z + 4, { 0.36, 0.28, 0.18 }, 0) end end) -- cpworld3: kit crate
end
function D.vaults(g, e, T, low) -- the three vault doors (dotted glyphs), pillars, stalactites, the cavern roof
  for k = -1, 1 do
    local x = k * 70
    g:box(x - 22, 0, -64, x + 22, 52, -56, { 0.22, 0.2, 0.18 }, 0)
    g:box(x - 16, 0, -57, x + 16, 42, -55, { 0.15, 0.13, 0.12 }, 0)
    for r = 0, 2 do for c = 0, 3 do if (r + c + k) % 3 ~= 0 then e:sphere(x - 9 + c * 6, 12 + r * 9, -54.6, 1.3, 6, 3, { 1.0, 0.78, 0.35 }, 1) end end end
    g:box(x - 18, 0, -20, x + 18, 8, 20, { 0.2, 0.18, 0.16 }, 0)
  end
  ringAt(low and 8 or 16, 200, 300, function(x, z) W.prism(g, { x, 0, z }, { x, 260, z }, rnd(10, 18), rnd(8, 14), 7, { 0.16, 0.14, 0.12 }, 0) end)
  ringAt(low and 10 or 26, 60, 280, function(x, z) W.prism(g, { x, 250, z }, { x, 250 - rnd(20, 70), z }, rnd(3, 7), 0, 5, { 0.18, 0.16, 0.14 }, 0) end)
  g:sphere(0, 0, 0, 600, low and 14 or 22, 4, { 0.07, 0.06, 0.05 }, 0, pi * 0.2, pi / 2, 0.45)
end
function D.spire(g, e, T, low) -- the sky pillar's tiers, broken rings, floating rocks, a cloud sea
  local seg = low and 10 or 16
  local crown10 = W.set10(g, e, "lib_skycrown_cpw8", 0, 224, -140, 0, 1, 1, nil, low, 0.9) -- cpcmod2: the carved crown + the two tiers that stand over the cloud sea (the rest is under it) + the serpent
  if crown10 then
    W.set3(g, nil, "lib_skytier_cpw8", 0, 140, -140, 0, 22.8 / 30, 0.76, nil, low); W.set3(g, nil, "lib_skytier_cpw8", 0, 50, -140, 0.2, 24 / 30, 1, nil, true)
    W.set3(g, nil, "lib_skyserpent_cpw8", 0, 0, -140, 0, 1, 1, nil, low)
  end
  if not crown10 then for k = 0, 6 do local y0 = -400 + k * 90; g:cyl(0, -140, 30 - k * 1.2, 28 - k * 1.2, y0, y0 + 84, seg, { 0.4, 0.31, 0.26 }, 0, false); g:cyl(0, -140, 33 - k * 1.2, 33 - k * 1.2, y0 + 84, y0 + 90, seg, { 0.3, 0.24, 0.22 }, 0, false) end end -- cpcmod2
  if not crown10 then g:cyl(0, -140, 44, 44, 218, 224, seg, { 0.42, 0.33, 0.28 }, 0, true) end -- cpcmod2
  for k = 1, 8 do local a = k / 8 * 2 * pi; local hp = rnd(6, 18); if not crown10 then W.prism(g, { cos(a) * 40, 224, -140 + sin(a) * 40 }, { cos(a) * 40, 224 + hp, -140 + sin(a) * 40 }, 3, 2.6, 6, { 0.36, 0.28, 0.24 }, 0) end end -- cpcmod2: (the rnd call kept)
  if not crown10 then e:torus(0, 225, -140, 30, 0.6, low and 24 or 40, 4, { 0.6, 1.0, 0.7 }, 0.9) end -- cpcmod2
  ringAt(low and 5 or 10, 120, 320, function(x, z) W.rock(g, x, rnd(140, 300), z - 140, rnd(8, 20), 0.7, { 0.38, 0.3, 0.25 }, rnd(0, 60), low and 6 or 8) end)
  g:cyl(0, 0, 1800, 1800, 60, 61, low and 16 or 28, { 0.86, 0.66, 0.6 }, 0, true) -- the cloud sea (the sky's own clouds sit below it)
end
function D.observatory(g, e, T, low) -- the dome on its drum, telescopes, a rail wall
  local seg = low and 16 or 28
  -- cpwreck6: the dome moved from behind every camera (z -160: never in frame, and the framing pull-back put the last shot's
  -- eye inside its skin - a flat violet wall) to beyond the rail (z +250), its observing slot facing the stage
  local DZ = 250
  local dome10 = W.set10(g, e, "lib_obsdome_cpw8", 0, 0, DZ, 0, 1, 1, nil, low, 0.95) -- cpcmod2: the ribbed dome, its shutter open on the great telescope
  if not dome10 then -- cpcmod2
  g:cyl(0, DZ, 96, 96, -10, 24, seg, { 0.5, 0.5, 0.54 }, 0, false)
  g:sphere(0, 24, DZ, 92, seg, low and 6 or 10, { 0.62, 0.62, 0.68 }, 0, 0, pi / 2)
  g:box(-10, 60, DZ - 94, 10, 120, DZ - 80, { 0.12, 0.12, 0.16 }, 0)
  e:torus(0, 24, DZ, 96, 1.2, seg, 6, { 1.0, 0.95, 0.6 }, 1)
  end -- cpcmod2
  for k = 1, (low and 2 or 4) do local x = -60 + k * 30
    if not ((not low or (W.CUT9 and libParts("lib_telescope_lod_cpw9"))) and W.set3(g, nil, "lib_telescope_cpw4", x, 0, 30, 1.107, 1, 1, nil, low or (dome10 and W.TELE10[k]))) then -- cpcmod2: the two that never come near the lens use their lighter model (pays for the dome) -- cpworld4: the kit's pier telescope (same aim)
      W.prism(g, { x, 0, 30 }, { x, 10, 30 }, 1, 1, 6, { 0.3, 0.3, 0.34 }, 0); W.prism(g, { x, 10, 30 }, { x + 4, 18, 22 }, 2.2, 1.6, 8, { 0.8, 0.8, 0.84 }, 0) end end
  local rail10 = dome10 and W.has3("lib_obsrail_cpw8") -- cpcmod2: turned posts + moulded rail, 28 units a piece
  if rail10 then for k = 0, 8 do W.set3(g, nil, "lib_obsrail_cpw8", -126 + k * 28, 0, 81, 0, 1, 1, nil, low) end else -- cpcmod2
  for k = -8, 8 do g:box(k * 14 - 1, 0, 80, k * 14 + 1, 9, 82, { 0.4, 0.4, 0.44 }, 0) end
  g:box(-120, 8, 80, 120, 9.5, 82, { 0.5, 0.5, 0.54 }, 0)
  end -- cpcmod2
  -- cpwreck6: a radio dish on its yoke, steps up to the drum's door, lamp posts on the rail, a keeper's hut, a weather mast
  if not kept(170, 170) then -- cpwreck6: dish (bowl underside + rim + feed arm + the receiver's lamp), aimed at the sky
    local dx, dz = 170, 170
    if W.set3(g, e, "lib_dish_cpw4", dx, 0, dz, 2.356, 1.1, 1.1, nil, low, 1) then dx = nil end -- cpworld4: the kit's radio dish, tilted toward the stage
    if dx then
    W.prism(g, { dx, 0, dz }, { dx, 26, dz }, 5, 3.5, 8, { 0.46, 0.46, 0.5 }, 0)
    g:box(dx - 8, 24, dz - 3, dx + 8, 30, dz + 3, { 0.34, 0.34, 0.38 }, 0)
    g:sphere(dx, 52, dz, 30, low and 12 or 20, low and 3 or 5, { 0.72, 0.72, 0.76 }, 0, -pi / 2, -pi * 0.12, 0.55)
    g:torus(dx, 52 - 30 * 0.55 * sin(pi * 0.12), dz, 30 * cos(pi * 0.12), 1.1, low and 16 or 28, 4, { 0.56, 0.56, 0.6 }, 0)
    for k = 0, 2 do local a = k / 3 * 2 * pi; W.prism(g, { dx + cos(a) * 24, 44, dz + sin(a) * 24 }, { dx, 72, dz }, 0.6, 0.6, 4, { 0.4, 0.4, 0.44 }, 0) end
    e:sphere(dx, 73, dz, 2, 6, 4, { 1.0, 0.3, 0.25 }, 1)
    end -- cpworld4 (old dish)
  end
  do local ns = low and 3 or 6; local st = 22 / (ns + 1); for k = 0, ns do g:box(-14, 0, DZ - 96 - (k + 1) * 4, 14, st * (ns + 1 - k), DZ - 96 - k * 4, { 0.42, 0.42, 0.46 }, 0) end end -- cpwreck6: steps up to the drum
  for k = -2, 2 do local x = k * 52; if not W.lamp4(g, e, x, 9.5, 84, 24.5, low) then W.prism(g, { x, 9.5, 84 }, { x, 34, 84 }, 0.9, 0.7, 6, { 0.26, 0.26, 0.3 }, 0); e:sphere(x, 35, 84, 2.4, 6, 4, { 1.0, 0.9, 0.62 }, 1) end end -- cpwreck6: rail lamps (cpworld4: kit lamp posts)
  do -- cpwreck6 r2: the reverse side (CpcAnime's hero-angle cuts look back across the stage toward -z, which was empty sky):
    -- the observatory's annex - a lit block with a small dome, a lattice antenna, a lamp-lined fence
    local ax, az = -30, -170
    local annex11 = P11().put(g, e, "lib_obsannex", ax, 0, az, 0, 1, 1, nil, low, 0.85) -- cpcmod3: the moulded annex, its ribbed dome and windows
    if not annex11 then -- cpcmod3
    g:box(ax - 40, 0, az - 26, ax + 40, 30, az + 26, { 0.44, 0.44, 0.48 }, 0)
    g:sphere(ax + 14, 30, az, 20, low and 10 or 16, low and 3 or 5, { 0.6, 0.6, 0.66 }, 0, 0, pi / 2)
    end -- cpcmod3
    if not annex11 then for k = -2, 2 do e:box(ax + k * 14 - 4, 12, az + 26, ax + k * 14 + 4, 20, az + 26.6, { 1.0, 0.82, 0.5 }, 0.85) end end
    for k = 0, 3 do local a = k / 4 * 2 * pi + 0.4; W.prism(g, { ax - 24 + cos(a) * 5, 30, az + sin(a) * 5 }, { ax - 24, 96, az }, 0.5, 0.3, 4, { 0.36, 0.36, 0.4 }, 0) end
    e:sphere(ax - 24, 98, az, 1.8, 6, 4, { 1.0, 0.25, 0.2 }, 1)
    if rail10 then for k = 0, 7 do W.set3(g, nil, "lib_obsrail_cpw8", -112 + k * 28, 0, -99, 0, 1, 0.9, nil, true) end else -- cpcmod2
    for k = -6, 6 do g:box(k * 18 - 1, 0, -100, k * 18 + 1, 8, -98, { 0.36, 0.36, 0.4 }, 0) end
    g:box(-110, 7, -100, 110, 8.5, -98, { 0.46, 0.46, 0.5 }, 0)
    end -- cpcmod2
    for k = -1, 1, 2 do local x = k * 70; if not W.lamp4(g, e, x, 0, -104, 30, low) then W.prism(g, { x, 0, -104 }, { x, 30, -104 }, 0.9, 0.7, 6, { 0.26, 0.26, 0.3 }, 0); e:sphere(x, 31, -104, 2.4, 6, 4, { 1.0, 0.9, 0.62 }, 1) end end -- cpworld4: kit lamp posts
  end
  if not kept(-170, 10) then -- cpwreck6: the keeper's hut (walls, pitched roof, a lit window) and a weather mast with its vane
    if not W.set3(g, e, "lib_cottage_cpw3", -173, 3.2, 10, 0, 1.6, 1.6, { 0.92, 0.9, 0.94 }, low) then -- cpworld3: the kit's cottage
      g:box(-196, 0, -6, -150, 26, 26, { 0.46, 0.42, 0.4 }, 0)
      W.prism(g, { -200, 26, 10 }, { -146, 26, 10 }, 20, 20, 3, { 0.3, 0.16, 0.14 }, 0)
      e:box(-176, 10, 26, -164, 18, 26.6, { 1.0, 0.82, 0.5 }, 0.9)
    end
    if not W.set3(g, nil, "lib_weathermast_cpw4", -130, 0, 0, 0.3, 1, 1, nil, low) then -- cpworld4: the kit's weather mast
    W.prism(g, { -130, 0, 0 }, { -130, 64, 0 }, 1.2, 0.6, 6, { 0.5, 0.5, 0.54 }, 0)
    g:box(-138, 60, -0.6, -122, 63, 0.6, { 0.6, 0.6, 0.64 }, 0); g:box(-131, 56, -6, -129, 58, 6, { 0.6, 0.6, 0.64 }, 0) end
  end
end
function D.starfall(g, e, T, low) -- the meteorite in the crater, violet crystals, the bent radio mast
  if not W.set10(g, e, "lib_meteor_cpw8", 0, -34, 0, 1.3, 26, 26 * 0.7, { 0.62, 0.6, 0.66 }, low, 0.9) and not W.set3(g, nil, "lib_perch_cpw3", 0, -34, 0, 1.3, 26, 26 * 0.7, { 0.14 * 1.7, 0.1 * 1.7, 0.16 * 1.7 }) then W.rock( --[[ cpcmod2: the meteorite ]]g, 0, -34, 0, 26, 0.7, { 0.14, 0.1, 0.16 }, 9, low and 8 or 12) end -- cpworld3: the meteorite as a sculpted kit perch (same footprint / top)
  ringAt(low and 10 or 24, 20, 200, function(x, z) local y = ground(T, x, z); local p1 = { x + rnd(-6, 6), y + rnd(8, 26), z + rnd(-6, 6) }; local r0 = rnd(1.5, 3.5) -- cpcmod2: (same rnd calls)
    if not W.shard10(e, { x, y - 2, z }, p1, r0, low) then W.prism(e, { x, y - 2, z }, p1, r0, 0, 5, { 0.85, 0.3, 1.0 }, 0.85) end end)
  do local my = ground(T, -150, -120) -- cpworld4: the kit's bent radio mast (red / white lattice, aviation lamps)
    if not W.set3(g, e, "lib_radiomast_cpw4", -150, my, -120, -0.38, 1, (162 - my) / 166, nil, true, 1) then -- (the lod model on both presets: it stands far back)
      W.prism(g, { -150, my, -120 }, { -140, 160, -116 }, 5, 2, 4, { 0.5, 0.5, 0.55 }, 0)
      e:sphere(-140, 162, -116, 3, 6, 4, { 1, 0.2, 0.2 }, 1) end end
  -- cpwreck6: the impact's scorch streaks, ejecta boulders on the rim, smouldering fragments, and an abandoned survey camp
  for k = 1, (low and 8 or 16) do local a = k / (low and 8 or 16) * 2 * pi + rnd(-0.15, 0.15); local r0, r1 = rnd(30, 50), rnd(140, 230) -- cpwreck6: scorch
    local x0, z0, x1, z1 = cos(a) * r0, sin(a) * r0, cos(a) * r1, sin(a) * r1
    if not kept(x1, z1) then local w0 = rnd(5, 9) -- cpcmod2: (same rnd call)
      if W.CUT10 then W.scorch10(g, T, x0, z0, x1, z1, w0, low) else W.prism(g, { x0, ground(T, x0, z0) + 0.3, z0 }, { x1, ground(T, x1, z1) + 0.3, z1 }, w0, 0.5, 3, { 0.05, 0.04, 0.05 }, 0) end end end -- cpcmod2: burnt into the ground (the prisms stood up as black spikes)
  ringAt(low and 8 or 18, 200, 290, function(x, z) W.rock(g, x, ground(T, x, z), z, rnd(6, 16), 0.7, { 0.2, 0.17, 0.18 }, rnd(0, 50), low and 6 or 8) end) -- cpwreck6: ejecta
  ringAt(low and 6 or 14, 40, 180, function(x, z) local y = ground(T, x, z); W.rock(g, x, y, z, rnd(2, 4), 0.7, { 0.12, 0.08, 0.12 }, rnd(0, 20), 5); e:sphere(x, y + 1, z, rnd(1, 2), 6, 3, { 1.0, 0.45, 0.2 }, 0.8) end) -- cpwreck6: smouldering fragments
  do -- cpwreck6: the survey camp on the crater's west lip (two ridge tents, crates, a lamp post, a tripod scope), left in a hurry
    local cx, cz = -230, 60
    if not kept(cx, cz) then
      local y = ground(T, cx, cz)
      for k = 0, 1 do local tx = cx + k * 34; if not W.set3(g, nil, k == 0 and "lib_ridgetent_a_cpw4" or "lib_ridgetent_b_cpw4", tx, y, cz, k * 0.25, 1, 1, nil, low) then W.prism(g, { tx - 12, y, cz }, { tx + 12, y, cz }, 11, 11, 3, ({ { 0.62, 0.52, 0.3 }, { 0.36, 0.42, 0.3 } })[k + 1], 0) end end -- camp tents (cpworld4: kit ridge tents)
      for k = 1, (low and 3 or 6) do local bx, bz = cx + rnd(-24, 40), cz + rnd(14, 30); local hh = rnd(4, 8) -- camp crates (cpworld3: kit crates / cases)
        if not W.set3(g, nil, (k % 2 == 0) and "lib_crate_b_cpw3" or "lib_crate_a_cpw3", bx, y, bz, k * 0.5, 3.5, hh / 2) then g:box(bx - 4, y, bz - 3, bx + 4, y + hh, bz + 3, { 0.42, 0.34, 0.22 }, 0) end end
      if not W.lamp4(g, e, cx + 52, y, cz + 6, 30, low) then W.prism(g, { cx + 52, y, cz + 6 }, { cx + 52, y + 30, cz + 6 }, 1, 0.8, 6, { 0.3, 0.3, 0.32 }, 0); e:sphere(cx + 52, y + 31, cz + 6, 2.2, 6, 4, { 1.0, 0.85, 0.5 }, 1) end -- camp lamp (cpworld4: kit post)
      if not W.set3(g, nil, "lib_scope_cpw4", cx - 30, y, cz + 20, 0.6435, 1, 1, nil, low) then -- cpworld4: the kit's tripod scope (same aim)
        for k = 0, 2 do local a = k / 3 * 2 * pi; W.prism(g, { cx - 30 + cos(a) * 6, y, cz + 20 + sin(a) * 6 }, { cx - 30, y + 14, cz + 20 }, 0.6, 0.6, 4, { 0.25, 0.25, 0.27 }, 0) end
        W.prism(g, { cx - 30, y + 14, cz + 20 }, { cx - 22, y + 20, cz + 14 }, 2.2, 1.6, 8, { 0.7, 0.7, 0.74 }, 0) end -- camp scope
    end
  end
end
function D.grove(g, e, T, low) -- the old forest, the relic shrine, glowing roots, ferns
  local kitOn = W.LIB and INST and libParts("lib_tree_oak_lod_cpw2") -- cpworld2: the kit's trees are fuller: fewer of them (budget)
  ringAt(kitOn and (low and 5 or 16) or (low and 14 or 34), 70, 340, function(x, z) W.tree(g, x, ground(T, x, z), z, rnd(60, 120), { 0.2, 0.13, 0.08 }, { 0.12, 0.3, 0.1 }, low) end)
  if kitOn and W.FOL5 and W.folOk() then -- cpworld5: leaf-card undergrowth (ferns come from X.grove), shrubs as instances; moss stays baked
    if not low then ringAt(5, 80, 230, function(x, z) W.libInst("fol5_bush_mid_" .. ((floor(z) % 2 == 0) and "a" or "b"), x, ground(T, x, z) - 0.5, z, z * 0.1, rnd(0.3, 0.42), 0.01) end) end
    ringAt(low and 1 or 3, 30, 150, function(x, z) W.libBake(g, "lib_moss_cpw2", x, ground(T, x, z) - 0.6, z, x * 0.2, rnd(1.4, 2.4), rnd(0.8, 1.2)) end)
  elseif kitOn then -- cpworld2: undergrowth - ferns, shrubs and moss mounds between the trunks (baked)
    ringAt(low and 1 or 6, 40, 200, function(x, z) W.libBake(g, "lib_fern_cpw2", x, ground(T, x, z) - 0.3, z, x * 0.1, rnd(1.2, 1.8), rnd(1.1, 1.6)) end)
    if not low then ringAt(3, 90, 230, function(x, z) W.libBake(g, "lib_bush_cpw2", x, ground(T, x, z) - 0.5, z, z * 0.1, rnd(1.6, 2.4), rnd(1.3, 1.9)) end) end
    ringAt(low and 1 or 3, 30, 150, function(x, z) W.libBake(g, "lib_moss_cpw2", x, ground(T, x, z) - 0.6, z, x * 0.2, rnd(1.4, 2.4), rnd(0.8, 1.2)) end)
  end
  if not W.set3(g, e, "lib_shrine_cpw3", 0, 0, -60, 0, 1, 1, nil, low, 0.8) then -- cpworld3: the kit's relic shrine
    g:box(-18, 0, -70, 18, 4, -50, { 0.4, 0.36, 0.3 }, 0); g:box(-12, 4, -66, 12, 22, -54, { 0.5, 0.44, 0.36 }, 0)
    W.prism(g, { -16, 22, -72 }, { 0, 34, -60 }, 2, 0.5, 4, { 0.5, 0.2, 0.15 }, 0); W.prism(g, { 16, 22, -72 }, { 0, 34, -60 }, 2, 0.5, 4, { 0.5, 0.2, 0.15 }, 0)
  end
  for k = 1, (low and 6 or 12) do local a = k / 12 * 2 * pi; local r0 = 12; W.prism(e, { cos(a) * r0, 0.3, sin(a) * r0 }, { cos(a) * (r0 + 40), 0.3, sin(a) * (r0 + 40) }, 0.7, 0.2, 4, { 0.6, 1.0, 0.5 }, 0.8) end
  ringAt(low and 12 or 30, 20, 160, function(x, z) W.tuft(g, x, ground(T, x, z), z, rnd(4, 8), 5, { 0.18, 0.4, 0.14 }, 0.5) end)
end
function D.summit(g, e, T, low) -- Mt. Battle's summit stage: a ring of stones, banner poles, the old torii
  local seg = low and 20 or 36
  if not W.set9(g, nil, "lib_summitstage_cpw9", 0, 0, 0, 0, 1, 1, nil, low) then g:cyl(0, 0, 70, 74, -2, 2, seg, { 0.5, 0.44, 0.38 }, 0, true) end -- cpcmod1: the paved stage (same radius + top)
  for k = 1, (low and 8 or 14) do local a = k / (low and 8 or 14) * 2 * pi; W.rock(g, cos(a) * 82, 0, sin(a) * 82, rnd(5, 8), 1.4, { 0.42, 0.37, 0.32 }, k, 6) end
  if not W.set9(g, nil, "lib_summitgate_cpw9", 0, 0, 0, 0, 1, 1, nil, low) then -- cpcmod1: the lacquered gate (posts + bars where the old ones stood)
  for k = -1, 1, 2 do W.prism(g, { k * 30, 0, -96 }, { k * 30, 56, -96 }, 3, 2.6, 8, { 0.7, 0.18, 0.12 }, 0) end
  g:box(-42, 52, -99, 42, 57, -93, { 0.7, 0.18, 0.12 }, 0); g:box(-36, 44, -98, 36, 47, -94, { 0.7, 0.18, 0.12 }, 0)
  end
  ringAt(low and 6 or 12, 120, 260, function(x, z) W.rock(g, x, ground(T, x, z), z, rnd(8, 20), 0.6, { 0.4, 0.34, 0.3 }, rnd(0, 40), 7) end)
  -- cpwreck6: banner poles round the stage (long cloth banners, red / gold), stone lanterns with lit fire boxes, the stair down,
  -- and prayer streamers strung across the torii
  for k = 1, (low and 4 or 8) do local a = k / (low and 4 or 8) * 2 * pi + 0.2; local x, z = cos(a) * 104, sin(a) * 104 -- cpwreck6: banner
    if not kept(x, z) then
      local y = ground(T, x, z)
      if W.set9(g, nil, (k % 2 == 0) and "lib_summitbanner_a_cpw9" or "lib_summitbanner_b_cpw9", x, y, z, -(a + pi / 2), 1, 1, nil, low) then rnd(-2, 2) else -- cpcmod1: kit banner (the seeded call kept)
      W.prism(g, { x, y, z }, { x, y + 48, z }, 1.1, 0.9, 6, { 0.36, 0.24, 0.16 }, 0)
      local tx, tz = -sin(a) * 7, cos(a) * 7 -- (the cloth hangs along the ring, a slight sway baked in)
      local col = (k % 2 == 0) and { 0.72, 0.16, 0.1 } or { 0.82, 0.62, 0.22 }
      local sw = rnd(-2, 2)
      g:quad({ x, y + 46, z }, { x + tx, y + 46, z + tz }, { x + tx + sw, y + 16, z + tz }, { x + sw * 0.6, y + 16, z }, col, 0)
      g:quad({ x + sw * 0.6, y + 16, z }, { x + tx + sw, y + 16, z + tz }, { x + tx, y + 46, z + tz }, { x, y + 46, z }, shade(col, 0.8), 0)
      end -- cpcmod1
    end
  end
  for k = 1, (low and 2 or 4) do local x = (k % 2 == 0 and 1 or -1) * (40 + floor((k - 1) / 2) * 24); local z = -112 -- cpwreck6: stone lanterns by the torii
    local y = ground(T, x, z)
    if not W.set9(g, e, "lib_stonelantern_cpw9", x, y, z, 0.26, 1, 1, nil, low, 0.9) then -- cpcmod1: kit stone lantern
    g:box(x - 4, y, z - 4, x + 4, y + 3, z + 4, { 0.5, 0.46, 0.42 }, 0); W.prism(g, { x, y + 3, z }, { x, y + 12, z }, 1.6, 1.4, 6, { 0.5, 0.46, 0.42 }, 0)
    g:box(x - 4, y + 12, z - 4, x + 4, y + 18, z + 4, { 0.46, 0.42, 0.38 }, 0); e:box(x - 2.5, y + 13, z - 4.2, x + 2.5, y + 17, z + 4.2, { 1.0, 0.7, 0.35 }, 0.9)
    W.prism(g, { x, y + 18, z }, { x, y + 23, z }, 6.5, 0.4, 4, { 0.36, 0.33, 0.3 }, 0)
    end -- cpcmod1
  end
  for k = 0, (low and 4 or 8) do local z = 78 + k * 7; local y = -2 - k * 3.4; g:box(-20, y - 3.4, z, 20, y, z + 7, { 0.46, 0.4, 0.34 }, 0) end -- cpwreck6: the stair down the south face
  for k = 0, (low and 5 or 10) do local t = k / (low and 5 or 10); local x = -30 + 60 * t; local y = 50 - sin(t * pi) * 6 -- cpwreck6: streamers on the torii rope
    g:quad({ x - 1.6, y, -95.5 }, { x + 1.6, y, -95.5 }, { x + 1.2, y - 9, -95.5 }, { x - 1.2, y - 9, -95.5 }, { 0.92, 0.9, 0.84 }, 0) end
end
function D.rime(g, e, T, low) -- ice spires, snow drifts, a frozen tarn, the bird's crag
  ringAt(low and 9 or 20, 70, 300, function(x, z) local y = ground(T, x, z); local p1 = { x + rnd(-8, 8), y + rnd(20, 70), z + rnd(-8, 8) }; local r0 = rnd(4, 10) -- cpworld3: kit ice crystal clusters
    if not W.spike3(g, "icespire", { x, y - 2, z }, p1, r0 * 1.25) then W.prism(g, { x, y - 2, z }, p1, r0, 0, 6, { 0.42, 0.6, 0.76 }, 0.04, { 0.62, 0.76, 0.88 }) end end) -- cpwreck4: ice reads blue, no glow (white-out)
  local nKitLow7 = 0 -- cpworld7: the low (phone) preset bakes the kit drift for the 2 nearest-placed drifts too (the 8-segment mounds read blocky); the rest stay mounds (26k low budget)
  ringAt(low and 8 or 18, 40, 260, function(x, z) local r = rnd(10, 26) -- cpworld3: wind-sculpted kit drifts (low preset: the cheap mound, phone budget)
    local kit7 = not low or (W.LOWDRIFT7 ~= false and nKitLow7 < 2 and x * x + z * z < 150 * 150); if low and kit7 then nKitLow7 = nKitLow7 + 1 end -- cpworld7
    if not (kit7 and W.set3(g, nil, hash2(x, z, 2) == 0 and "lib_drift_a_cpw3" or "lib_drift_b_cpw3", x, ground(T, x, z) - 0.4, z, yawOf(x, z), r, r)) then g:sphere(x, ground(T, x, z) - 1, z, r, low and 8 or 12, 3, { 0.74, 0.79, 0.87 }, 0, 0, pi / 2, 0.28) end end) -- cpwreck4: drifts below the bloom threshold
  g:cyl(60, 70, 50, 52, 0.2, 0.5, low and 16 or 24, { 0.55, 0.72, 0.86 }, W.LAND4 and -0.44 or 0.1, true, ground(T, 60, 70)) -- cpworld5: the tarn is polished ice (gloss code: CpcGfx4 mirror + ice look)
  if W.LAND4 then -- cpworld5: a frozen pool round the bird's crag (the planar mirror shows Articuno + the crag in it); ragged rim, faint frost rings
    local n = low and 18 or 40
    local y0 = ground(T, 0, 0) + 0.35
    local rim = {}
    for k = 0, n - 1 do local a = k / n * 2 * pi; rim[k] = 34 + 6 * sin(a * 3 + 0.7) + 3 * sin(a * 7 + 2.1) end
    for k = 0, n - 1 do
      local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi
      local r0, r1 = rim[k], rim[(k + 1) % n]
      g:tri({ 0, y0, 0 }, { cos(a1) * r1, y0, sin(a1) * r1 }, { cos(a0) * r0, y0, sin(a0) * r0 }, { 0.4, 0.56, 0.72 }, -0.44, { 0, 1, 0 })
      g:tri({ cos(a0) * r0, y0, sin(a0) * r0 }, { cos(a1) * r1, y0, sin(a1) * r1 }, { cos(a1) * (r1 + 4), y0 - 0.25, sin(a1) * (r1 + 4) }, { 0.66, 0.74, 0.84 }, -0.16, { 0, 1, 0 })
      g:tri({ cos(a0) * r0, y0, sin(a0) * r0 }, { cos(a1) * (r1 + 4), y0 - 0.25, sin(a1) * (r1 + 4) }, { cos(a0) * (r0 + 4), y0 - 0.25, sin(a0) * (r0 + 4) }, { 0.66, 0.74, 0.84 }, -0.16, { 0, 1, 0 })
    end
  end
  if not W.set3(g, nil, "lib_perch_snow_cpw3", 0, -2, 0, 0.9, 20, 16.7, nil, low) then -- cpworld3: the kit's perch (same footprint, rock top 16.8, cap top 20.6)
    W.rock(g, 0, -2, 0, 20, 1.0, { 0.4, 0.46, 0.56 }, 4, low and 7 or 10); g:sphere(0, 15, 0, 16, 10, 3, { 0.78, 0.82, 0.9 }, 0, 0, pi / 2, 0.35) -- cpwreck4: cap dimmed
  end
end
function D.thunder(g, e, T, low) -- the storm ridge: jagged spikes, scorched rock, a broken lightning mast with its rod glowing
  ringAt(low and 10 or 22, 60, 300, function(x, z) local y = ground(T, x, z); local p1 = { x + rnd(-10, 10), y + rnd(18, 60), z + rnd(-10, 10) }; local r0, r1 = rnd(5, 11), rnd(0, 1.5) -- cpworld3: kit storm-rock spikes
    if not W.spike3(g, "thunderspike", { x, y - 3, z }, p1, r0) then W.prism(g, { x, y - 3, z }, p1, r0, r1, 5, { 0.22, 0.22, 0.26 }, 0, { 0.16, 0.16, 0.2 }) end end)
  ringAt(low and 5 or 10, 40, 160, function(x, z) e:cyl(x, z, rnd(4, 8), rnd(4, 8), 0.1, 0.4, 10, { 1.0, 0.9, 0.4 }, 0.35, true, ground(T, x, z)) end)
  if not W.set3(g, nil, "lib_perch_cpw3", 0, -4, 0, 2.1, 22, 22 * 0.9, { 0.26 * 1.6, 0.26 * 1.6, 0.3 * 1.6 }, low) then W.rock(g, 0, -4, 0, 22, 0.9, { 0.26, 0.26, 0.3 }, 7, low and 7 or 10) end -- cpworld3: kit perch
  do local my = ground(T, -90, -60) -- cpworld4: the kit's lattice lightning mast (platform at y 60 where the cables hang)
    if not W.set3(g, e, "lib_mast_cpw4", -87, my, -59, 0.2, 1, (92 - my) / 92, nil, low, 1) then
      W.prism(g, { -90, my, -60 }, { -84, 90, -58 }, 3, 1.5, 4, { 0.3, 0.3, 0.32 }, 0); e:sphere(-84, 92, -58, 2.2, 6, 4, { 1.0, 0.95, 0.5 }, 1) end end
  -- cpwreck6: the mast's snapped cables sagging to the rock, a second mast toppled with its insulators, fulgurite glass,
  -- rain pools catching the storm light, a boulder field
  for k = 1, (low and 3 or 5) do local a = k / 5 * 2 * pi + 0.6; local ex, ez = -84 + cos(a) * rnd(30, 46), -58 + sin(a) * rnd(30, 46) -- cpwreck6: cable (r2: shorter + thinner - long black strokes crossed the frame)
    if not kept(ex, ez) then
      local p0, n = { -84, 60, -58 }, low and 4 or 7
      for s = 1, n do local t = s / n; local x, z = -84 + (ex + 84) * t, -58 + (ez + 58) * t; local y = 60 + (ground(T, ex, ez) - 60) * t - sin(t * pi) * 10
        local p1 = { x, max(y, ground(T, x, z) + 0.5), z }; W.prism(g, p0, p1, 0.28, 0.28, 4, { 0.12, 0.12, 0.13 }, 0); p0 = p1 end
    end
  end
  if not kept(110, 40) then -- cpwreck6: the toppled mast, lying across the ridge, its insulator discs and a sparking stub
    local y = ground(T, 110, 40)
    if not W.lay4(g, e, "lib_mast_cpw4", { 64, y + 3.5, 12 }, { 170, ground(T, 170, 70) + 4.5, 70 }, 92, 0.9, low) then -- cpworld4: the kit mast lying across the ridge
    W.prism(g, { 60, y + 2, 10 }, { 170, ground(T, 170, 70) + 4, 70 }, 3, 1.6, 4, { 0.3, 0.3, 0.32 }, 0)
    for k = 1, (low and 3 or 6) do local t = k / 7; local x, z = 60 + 110 * t, 10 + 60 * t; g:cyl(x, z, 4, 4, y + 1, y + 3.4, 10, { 0.55, 0.5, 0.42 }, 0, true) end end
    if not W.set3(g, e, "lib_maststub_cpw4", 59, ground(T, 60, 10), 9, 0.5, 1, 1, nil, low, 1) then -- cpworld4: its torn base section
    W.prism(g, { 60, ground(T, 60, 10), 10 }, { 58, ground(T, 60, 10) + 14, 8 }, 3.2, 2.4, 4, { 0.3, 0.3, 0.32 }, 0); e:sphere(58, ground(T, 60, 10) + 15, 8, 1.6, 6, 3, { 0.7, 0.85, 1.0 }, 1) end
  end
  ringAt(low and 6 or 14, 30, 200, function(x, z) local a = rnd(0, 2 * pi) -- cpwreck6: fulgurite glass branching from strike points
    for b = 1, 3 do local na = a + (b - 2) * 0.5; local L = rnd(6, 14); W.prism(e, { x, ground(T, x, z) + 0.2, z }, { x + cos(na) * L, ground(T, x + cos(na) * L, z + sin(na) * L) + 0.2, z + sin(na) * L }, 0.7, 0.2, 3, { 0.7, 0.85, 1.0 }, 0.6) end end)
  ringAt(low and 4 or 8, 50, 220, function(x, z) g:cyl(x, z, rnd(8, 16), rnd(8, 16), 0.15, 0.35, low and 10 or 14, { 0.16, 0.2, 0.28 }, 0.12, true, ground(T, x, z)) end) -- cpwreck6: rain pools
  ringAt(low and 8 or 16, 120, 300, function(x, z) W.rock(g, x, ground(T, x, z), z, rnd(6, 14), 0.75, { 0.24, 0.24, 0.28 }, rnd(0, 50), low and 6 or 8) end) -- cpwreck6: boulders
end
function D.emberrim(g, e, T, low) -- the fire rim: obsidian spikes, lava seams, the crag
  ringAt(low and 9 or 20, 60, 280, function(x, z) local y = ground(T, x, z); local p1 = { x + rnd(-6, 6), y + rnd(14, 44), z + rnd(-6, 6) }; local r0 = rnd(4, 9) -- cpworld3: kit obsidian blade clusters
    if not W.spike3(g, "obsidian", { x, y - 2, z }, p1, r0 * 1.6) then W.prism(g, { x, y - 2, z }, p1, r0, 0, 5, { 0.06, 0.04, 0.05 }, 0) end end)
  for k = 1, (low and 5 or 9) do local a = k / 9 * 2 * pi + 0.3; local r0 = rnd(30, 60); local x0, z0 = cos(a) * r0, sin(a) * r0; local x1, z1 = cos(a + 0.2) * (r0 + 90), sin(a + 0.2) * (r0 + 90)
    if not keptK((x0 + x1) / 2, (z0 + z1) / 2, 0.8) and not W.lava10(g, e, function(x, z) return ground(T, x, z) end, x0, z0, x1, z1, 1.5) then W.prism(e, --[[ cpcmod2: jagged cracks ]] { x0, ground(T, x0, z0) - 0.3, z0 }, { x1, ground(T, x1, z1) - 0.3, z1 }, 1.5, 0.7, 4, { 0.95, 0.36, 0.06 }, 0.85) end end -- cpworld1: thinner, sunk, off the lens (MOLTRES's frames had flat yellow slabs)
  if not W.set3(g, nil, "lib_perch_cpw3", 0, -3, 0, 4.2, 22, 22 * 0.9, { 0.18 * 1.6, 0.1 * 1.6, 0.08 * 1.6 }, low) then W.rock(g, 0, -3, 0, 22, 0.9, { 0.18, 0.1, 0.08 }, 5, low and 7 or 10) end -- cpworld3: kit perch
  -- cpwreck6: smoking vents (cones with a glowing throat, smoke puffs climbing), basalt shelves, embers on the ground
  ringAt(low and 4 or 8, 90, 260, function(x, z) local y = ground(T, x, z); local r = rnd(10, 18); local h = rnd(10, 20) -- cpwreck6: vent
    local v10 = W.set10(g, nil, "lib_lavavent_cpw8", x, y - 2, z, yawOf(x, z), r * 1.15, h + 2, { 0.5, 0.42, 0.42 }, low) -- cpcmod2: a crusted cone with an open throat
    if v10 then e:cyl(x, z, r * 0.27, r * 0.25, h * 0.86 - 0.5, h * 0.86, low and 6 or 10, { 1.0, 0.5, 0.12 }, 1, true, y) else -- cpcmod2
    g:cyl(x, z, r, r * 0.35, -2, h, low and 8 or 12, { 0.1, 0.06, 0.05 }, 0, false, y)
    e:cyl(x, z, r * 0.36, r * 0.3, h - 0.5, h + 0.2, low and 8 or 12, { 1.0, 0.5, 0.12 }, 1, true, y) end -- cpcmod2
    local smoked = W.set3(g, nil, "lib_smoke_cpw3", x, y + h, z, yawOf(x, z), r * 1.5, low and 30 or 44, { 0.36, 0.3, 0.3 }, low) -- cpworld3: a soft kit smoke column
    for s = 1, (low and 2 or 4) do local ox, oz = rnd(-3, 3), rnd(-3, 3); if not smoked then g:sphere(x + ox + s * 2, y + h + s * 9, z + oz, r * (0.3 + s * 0.12), 7, 4, { 0.16, 0.13, 0.13 }, 0, -pi / 2, pi / 2, 0.75) end end end)
  ringAt(low and 5 or 10, 70, 220, function(x, z) local y = ground(T, x, z); local w = rnd(10, 22); W.prism(g, { x, y - 3, z }, { x, y + rnd(3, 8), z }, w, w * 0.92, 6, { 0.09, 0.06, 0.06 }, 0, { 0.14, 0.08, 0.07 }) end) -- cpwreck6: basalt shelves
  ringAt(low and 10 or 24, 30, 200, function(x, z) e:sphere(x, ground(T, x, z) + 0.6, z, rnd(0.8, 1.8), 5, 3, { 1.0, 0.4, 0.08 }, 0.9) end) -- cpwreck6: embers
end
function D.steppe(g, e, T, low) -- rolling grass, standing stones, a lone wind-bent tree
  ringAt(low and 40 or 110, 20, 340, function(x, z) W.tuft(g, x, ground(T, x, z), z, rnd(4, 9), low and 3 or 5, { 0.42, 0.44, 0.2 }, 0.35) end)
  for k = 1, (low and 5 or 9) do local a = k / 9 * 2 * pi; local x, z = cos(a) * 130, sin(a) * 130; local h, r0, r1 = rnd(18, 30), rnd(4, 6), rnd(3, 5) -- cpworld3: kit standing stones
    if not W.set3(g, nil, (k % 4 == 3) and "lib_standing_b_cpw3" or "lib_standing_a_cpw3", x, ground(T, x, z) - 2, z, -a + pi / 2, r0 / 3, (h + 2) / 20) then W.prism(g, { x, ground(T, x, z) - 2, z }, { x, ground(T, x, z) + h, z }, r0, r1, 4, { 0.38, 0.36, 0.34 }, 0) end end
  W.tree(g, -110, ground(T, -110, -40), -40, 70, { 0.22, 0.16, 0.1 }, { 0.26, 0.32, 0.14 }, low)
end
function D.ashen(g, e, T, low) -- burnt trunks, a ruined wall line, glowing cracks
  ringAt(low and 7 or 16, 70, 280, function(x, z, i) local y = ground(T, x, z) -- cpworld2: every other one a charred tree from the kit
    if i % 2 == 1 and W.libTree("dead", x, y, z, rnd(40, 70), low) then return end
    W.prism(g, { x, y - 1, z }, { x + rnd(-6, 6), y + rnd(28, 66), z + rnd(-6, 6) }, rnd(2.5, 4.5), rnd(0.5, 1.5), 6, { 0.08, 0.06, 0.05 }, 0) end)
  for k = 0, (low and 5 or 9) do local x = -80 + k * 18; local h = 10 + ((k * 37) % 23) -- cpworld3: kit ruined masonry (tall ones with the arched window)
    if not W.set3(g, nil, h > 20 and "lib_ruinwall_b_cpw3" or "lib_ruinwall_a_cpw3", x, ground(T, x, -90) - 1, -88, 0, 1, (h + 1) / (h > 20 and 26 or 14)) then g:box(x, ground(T, x, -90) - 1, -92, x + 16, ground(T, x, -90) + h, -84, { 0.3, 0.26, 0.22 }, 0) end end
  ringAt(low and 6 or 12, 30, 170, function(x, z) local a = rnd(0, pi); if W.lava10(g, e, function(ax, az) return ground(T, ax, az) end, x, z, x + cos(a) * 26, z + sin(a) * 26, 0.8) then return end; W.prism(e, --[[ cpcmod2: cracks ]] { x, ground(T, x, z) + 0.2, z }, { x + cos(a) * 20, ground(T, x + cos(a) * 20, z + sin(a) * 20) + 0.2, z + sin(a) * 20 }, 0.8, 0.3, 4, { 1.0, 0.4, 0.12 }, 0.9) end)
end
function D.mirrorlake(g, e, T, low) -- the stone in the spring, reeds, ring stones, the far pines
  if not W.set10(g, e, "lib_springstone_cpw8", 0, 0, 0, 0.4, 1, 1, { 0.6, 0.62, 0.64 }, low, 0.6) then g:cyl(0, 0, 26, 30, -2, 1.2, low and 12 or 24, { 0.22, 0.26, 0.3 }, 0, true) end -- cpcmod2: the carved spring stone (same top)
  ringAt(low and 16 or 40, 150, 230, function(x, z) W.tuft(g, x, -2, z, rnd(8, 16), 4, { 0.26, 0.36, 0.2 }, 0.15) end)
  ringAt(low and 6 or 10, 60, 110, function(x, z) W.rock(g, x, -3, z, rnd(4, 8), 0.8, { 0.3, 0.34, 0.4 }, rnd(0, 30), 6) end)
  ringAt(low and 10 or 24, 260, 420, function(x, z, i) local hh = rnd(40, 70) -- cpworld2: the far shore's conifers from the kit (LOD; every other slot)
    if W.LIB and INST and libParts("lib_tree_pine_lod_cpw2") then if i % 2 == 0 then W.libTree("pine", x, ground(T, x, z), z, hh * 1.3, low, 0) end; return end
    W.prism(g, { x, ground(T, x, z) - 2, z }, { x, ground(T, x, z) + hh, z }, rnd(8, 12), 0, 6, { 0.08, 0.16, 0.12 }, 0) end)
end

-- the split places (each legendary its own beat): the reef, and the three vault chambers
W.TERRAIN.reef = W.TERRAIN.isles
W.TERRAIN.rockvault, W.TERRAIN.icevault, W.TERRAIN.steelvault = W.TERRAIN.vaults, W.TERRAIN.vaults, W.TERRAIN.vaults
W.WATER.reef = W.WATER.isles
function D.reef(g, e, T, low) -- the freighter's broken hull on the reef, coral heads, a buoy
  ringAt(low and 5 or 10, 120, 380, function(x, z) W.rock(g, x, -6, z, rnd(10, 26), 0.45, { 0.2, 0.18, 0.16 }, rnd(0, 50), low and 7 or 9) end)
  local c35, s35 = cos(0.35), sin(0.35) -- cpworld3: the freighter broken in two from the kit (stern half pitched up on the reef, bow sinking)
  if not W.frame3(g, e, "lib_wreck_stern_cpw3", { -110, 0, -130 }, { c35, s35 * 0.3, 0 }, { -s35 * 0.4, c35, 0.06 }, 1, 1, nil, low, 0.7) then
    local f = function(p) local c, s = cos(0.35), sin(0.35); local x, y = p[1] + 110, p[2]; return { -110 + x * c - y * s * 0.4, y * c + x * s * 0.3, p[3] } end
    g:box(-200, -10, -150, -20, 16, -110, { 0.28, 0.16, 0.12 }, 0, f); g:box(-190, 16, -146, -60, 22, -114, { 0.34, 0.3, 0.26 }, 0, f)
    g:box(-150, 22, -140, -120, 44, -120, { 0.4, 0.36, 0.3 }, 0, f); W.prism(g, { -90, 16, -130 }, { -96, 70, -128 }, 2, 1.6, 6, { 0.3, 0.26, 0.22 }, 0)
  end
  if not W.frame3(g, W.new10("lib_wreck_bow_cpw3") and e or nil, --[[ cpcmod2: + its mast lamp ]] "lib_wreck_bow_cpw3", { 108, -6, -186 }, { 1, 0.1, 0.12 }, { 0, 1, -0.24 }, 0.62, 0.62, nil, low) then g:box(60, -10, -200, 150, 6, -170, { 0.26, 0.15, 0.11 }, 0) end
  W.prism(g, { 90, -4, 80 }, { 90, 8, 80 }, 3, 2, 8, { 0.8, 0.2, 0.15 }, 0); e:sphere(90, 9, 80, 1.4, 6, 3, { 1, 0.3, 0.2 }, 1)
end
local function vaultRoom(g, e, T, low, glow, door)
  if not W.set9(g, nil, "lib_vaultplinth_cpw9", 0, 0, 0, 0, 1, 1, { 0.42 + door[1] * 0.35, 0.42 + door[2] * 0.35, 0.42 + door[3] * 0.35 }, low) then -- cpcmod1: the carved plinth (same radius + top)
  g:cyl(0, 0, 26, 28, 0, 8, low and 12 or 20, { 0.22, 0.2, 0.18 }, 0, true) -- the plinth
  end
  e:torus(0, 8.2, 0, 24, 0.5, low and 20 or 36, 4, glow, 0.9)
  if not W.set9(g, nil, "lib_vaultdoor_cpw9", 0, 0, 0, 0, 1, 1, { door[1] * 1.7, door[2] * 1.7, door[3] * 1.7 }, low) then -- cpcmod1: the bonded-stone portal (the lit dots below sit in its sockets)
  g:box(-26, 0, -84, 26, 70, -74, door, 0); g:box(-20, 0, -75, 20, 56, -73, { 0.14, 0.13, 0.12 }, 0)
  end
  for r = 0, 3 do for c = 0, 4 do if (r * 3 + c) % 4 ~= 1 then e:sphere(-12 + c * 6, 14 + r * 10, -72.6, 1.4, 6, 3, glow, 1) end end end
  ringAt(low and 8 or 14, 170, 260, function(x, z) local r0, r1 = rnd(10, 16), rnd(8, 12); if P11().put(g, nil, hash2(x, z, 2) == 0 and "lib_cavecol_a" or "lib_cavecol_b", x, -1, z, yawOf(x, z), r0 * 1.2, 262, { 0.34 + door[1] * 0.1, 0.34 + door[2] * 0.1, 0.34 + door[3] * 0.1 }, low or CUR ~= "rockvault" or hash2(x, z, 2) == 0) then return end --[[ cpcmod3: flowstone pillars ]] W.prism(g, { x, 0, z }, { x, 260, z }, r0, r1, 7, { 0.16, 0.14, 0.12 }, 0) end)
  ringAt(low and 10 or 24, 50, 240, function(x, z) W.prism(g, { x, 250, z }, { x, 250 - rnd(20, 70), z }, rnd(3, 7), 0, 5, { 0.18, 0.16, 0.14 }, 0) end)
  for k = 1, (low and 4 or 8) do local a = k / 8 * 2 * pi; e:cyl(cos(a) * 120, sin(a) * 120, 2, 2, 0, 3, 8, glow, 0.8, true); W.prism(g, { cos(a) * 120, 0, sin(a) * 120 }, { cos(a) * 120, 18, sin(a) * 120 }, 3, 2.4, 6, { 0.2, 0.18, 0.16 }, 0) end
  g:sphere(0, 0, 0, 560, low and 14 or 22, 4, { 0.15, 0.13, 0.11 }, 0, pi * 0.2, pi / 2, 0.45) -- cpworld1: lighter roof (the capture's end frames look up into it)
  e:torus(0, 228, 0, 44, 1.4, low and 16 or 28, 4, glow, 0.9) -- cpworld1: the hunters' hoist ring in the roof (where the lift goes), its cables and lamps
  for k = 0, 3 do local a = k / 4 * 2 * pi + 0.4; W.prism(g, { cos(a) * 44, 228, sin(a) * 44 }, { cos(a) * 30, 300, sin(a) * 30 }, 0.8, 0.8, 4, { 0.2, 0.2, 0.22 }, 0); e:sphere(cos(a) * 44, 224, sin(a) * 44, 2.6, 6, 4, { 1.0, 0.95, 0.85 }, 1) end
end
function D.rockvault(g, e, T, low) -- boulders, a rockfall, amber glyphs
  vaultRoom(g, e, T, low, { 1.0, 0.7, 0.35 }, { 0.3, 0.24, 0.18 })
  ringAt(low and 8 or 18, 60, 200, function(x, z) W.rock(g, x, 0, z, rnd(5, 14), 0.7, { 0.3, 0.24, 0.2 }, rnd(0, 40), low and 6 or 8) end)
end
function D.icevault(g, e, T, low) -- ice crust, crystal columns, frost on the floor
  vaultRoom(g, e, T, low, { 0.5, 0.85, 1.0 }, { 0.5, 0.62, 0.72 })
  if W.LAND4 then -- cpworld5: the plinth's top is a polished ice slab (Regice's feet mirror in it: CpcGfx4 planar plane = the beat's groundY 8)
    local n = low and 16 or 32
    for k = 0, n - 1 do local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi; g:tri({ 0, 8.12, 0 }, { cos(a1) * 25.5, 8.12, sin(a1) * 25.5 }, { cos(a0) * 25.5, 8.12, sin(a0) * 25.5 }, { 0.42, 0.6, 0.78 }, -0.46, { 0, 1, 0 }) end
  end
  ringAt(low and 10 or 22, 50, 220, function(x, z) local p1 = { x + rnd(-6, 6), rnd(16, 50), z + rnd(-6, 6) }; local r0 = rnd(3, 7) -- cpworld3: kit crystal clusters (a faint glow kept)
    if not W.spike3(g, "icespire", { x, -1, z }, p1, r0 * 1.25, { 1.1, 1.1, 1.12 }) then W.prism(g, { x, -1, z }, p1, r0, 0, 6, { 0.6, 0.8, 0.95 }, 0.2, { 0.85, 0.95, 1.0 }) end end)
  ringAt(low and 6 or 12, 40, 160, function(x, z) local r = rnd(10, 22) -- cpworld3: frost drifts from the kit
    if not P11().put(g, nil, "lib_frostdrift", x, -0.1, z, yawOf(x, z), r, r * 0.8, { 0.95, 0.98, 1.0 }, low) --[[ cpcmod3: ribbed frost (a third of the old one's vertices) ]] and not W.set3(g, nil, "lib_drift_b_cpw3", x, -1, z, yawOf(x, z), r, r * 0.55, { 1.05, 1.08, 1.1 }) then g:sphere(x, -1, z, r, low and 8 or 12, 3, { 0.75, 0.85, 0.95 }, 0, 0, pi / 2, 0.15) end end)
end
function D.steelvault(g, e, T, low) -- the deep lab: steel panels, pipes, consoles, warning lamps
  vaultRoom(g, e, T, low, { 1.0, 0.55, 0.25 }, { 0.42, 0.42, 0.46 })
  for k = -3, 3 do if not P11().put(g, nil, "lib_steelpanel", k * 30, 0, -100, 0, 1, 1, { 0.62, 0.62, 0.64 }, low or abs(k) < 2) --[[ (the middle ones are behind the door) ]] --[[ cpcmod3: framed, ribbed bays ]] then g:box(k * 30 - 13, 0, -100, k * 30 + 13, 90, -96, { 0.32, 0.33, 0.36 }, 0) end end
  for k = 1, (low and 3 or 6) do local y = 20 + k * 10; W.prism(g, { -130, y, -90 }, { 130, y, -90 }, 1.6, 1.6, 6, { 0.5, 0.36, 0.26 }, 0) end
  ringAt(low and 4 or 8, 70, 140, function(x, z) if not W.set3(g, e, "lib_desk_cpw3", x, 0, z, math.atan2(x, z) + pi, 0.43, 0.62, nil, low, 0.75) then g:box(x - 6, 0, z - 4, x + 6, 10, z + 4, { 0.26, 0.27, 0.3 }, 0); e:box(x - 5, 10, z - 3, x + 5, 10.4, z + 3, { 0.4, 1.0, 0.6 }, 0.7) end end) -- cpworld3: kit consoles facing the plinth
  for k = -1, 1, 2 do e:sphere(k * 34, 74, -78, 2.2, 8, 4, { 1, 0.3, 0.15 }, 1) end
end

-- ==== cpworld1 (user 2026-12-26: "Polish and add more detail to all of the post game legendary cutscene areas") ==========
-- a second dressing layer per place, run after the place's own dressing (its layout unchanged): a horizon landmark, mid-ground
-- habitat pieces and the hunters' story props (camps, tracks, wrecked gear), every placement outside the cameras' and the chase
-- paths' keep-out points. Readable, not cluttered: few, larger pieces; low = about half.
local X = {}
W._X = X -- cpworld1: the second layer (tests)
local function pine(g, x, y, z, h, col, snow, low) -- a conifer: trunk + stacked cones (+ snow on the tiers)
  if W.libTree(snow and "snowpine" or "pine", x, y, z, h * 1.05, low, 300) then return end -- cpworld2: the kit's conifer
  W.prism(g, { x, y - 1, z }, { x, y + h * 0.22, z }, h * 0.05, h * 0.035, 5, { 0.2, 0.14, 0.1 }, 0)
  for k = 0, (low and 1 or 2) do
    local y0, r = h * (0.16 + k * 0.26), h * (0.3 - k * 0.075)
    g:cyl(x, z, r, 0.4, y0, y0 + h * 0.4, low and 6 or 8, shade(col, 0.9 + k * 0.08), 0, false, y)
    if snow then g:cyl(x, z, r * 0.5, 0.3, y0 + h * 0.22, y0 + h * 0.41, low and 6 or 8, snow, 0, false, y) end
  end
end
local function lampPost(g, e, x, y, z, h, col)
  if W.lamp4(g, e, x, y, z, h) then return end -- cpworld4: the kit's lamp post
  W.prism(g, { x, y, z }, { x, y + h, z }, 0.9, 0.7, 6, { 0.26, 0.26, 0.3 }, 0)
  e:sphere(x, y + h + 1, z, 2.2, 6, 4, col or { 1.0, 0.85, 0.55 }, 1)
end
local function buoy(g, e, x, z, col, low) -- a hunters' tracking buoy: float, cage, a blinking lamp
  if not low and not col and x * x + z * z < 150 * 150 and W.set3(g, e, col and "lib_buoy_b_cpw4" or "lib_buoy_a_cpw4", x, 0.3, z, (x * 0.37 + z * 0.11) % 6.283, 1, 1, nil, nil, 1) then return end -- cpworld4: the kit's buoy (the near ones: budget)
  g:cyl(x, z, 3.2, 2.4, -2, 2.4, 8, col or { 0.85, 0.3, 0.12 }, 0, true)
  for k = 0, 2 do local a = k / 3 * 2 * pi; W.prism(g, { x + cos(a) * 2, 2.4, z + sin(a) * 2 }, { x, 9, z }, 0.3, 0.3, 4, { 0.3, 0.3, 0.32 }, 0) end
  e:sphere(x, 9.6, z, 1.3, 6, 3, { 1.0, 0.25, 0.2 }, 1)
end
local function crawler(g, e, x, y, z, yaw, low) -- the hunters' tracked crawler, abandoned: hull, tracks, crane arm, a work lamp
  if W.set3(g, e, "lib_crawler_cpw3", x, y, z, -yaw, 1, 1, nil, low, 0.9) then return end -- cpworld3: the kit's crawler (same footprint / boom reach)
  local c, s = cos(yaw), sin(yaw)
  local function R(p) return { x + p[1] * c - p[3] * s, y + p[2], z + p[1] * s + p[3] * c } end
  for k = -1, 1, 2 do g:box(-16, 0, k * 9 - 3, 16, 6, k * 9 + 3, { 0.12, 0.12, 0.13 }, 0, R) end
  g:box(-14, 5, -7, 14, 14, 7, { 0.62, 0.6, 0.56 }, 0, R)
  g:box(-14, 9, -7.2, 14, 10.6, 7.2, { 0.42, 0.2, 0.55 }, 0, R) -- the backers' violet band
  g:box(4, 14, -6, 13, 21, 6, { 0.5, 0.5, 0.48 }, 0, R)
  e:box(13, 16, -5, 13.4, 19, 5, { 0.4, 0.8, 1.0 }, 0.5, R)
  local p0, p1 = R({ -8, 14, 0 }), R({ -26, 40, 4 })
  W.prism(g, p0, p1, 1.6, 1.2, 5, { 0.7, 0.55, 0.2 }, 0)
  W.prism(g, p1, R({ -32, 22, 6 }), 0.3, 0.3, 4, { 0.15, 0.15, 0.15 }, 0)
  if not low then e:sphere(p1[1], p1[2] + 1.5, p1[3], 1.8, 6, 4, { 1.0, 0.85, 0.5 }, 1) end
end
local function tent(g, x, y, z, yaw, col) -- a ridge tent
  local c, s = cos(yaw), sin(yaw)
  W.prism(g, { x - c * 11, y, z - s * 11 }, { x + c * 11, y, z + s * 11 }, 10, 10, 3, col, 0)
end

function X.caldera(g, e, T, low) -- cpworld1: the volcano on the skyline, scorched trees, obsidian, the hunters' abandoned crawler
  do -- the smoking cone beyond the rim (the cameras look across the stage toward +x / -z)
    local vx, vz, R, H = 560, -640, 300, 430
    local y = ground(T, vx, vz) - 30
    local seg = low and 12 or 18
    if not P11().put(g, e, "lib_firecone", vx, y, vz, 0, 1, 1, { 0.55, 0.5, 0.5 }, low, 0.85) then -- cpcmod3: the gullied mountain, its crater and runnels
    g:cyl(vx, vz, R, R * 0.2, 0, H, seg, { 0.14, 0.08, 0.07 }, 0, false, y)
    g:cyl(vx, vz, R * 0.2, R * 0.15, H, H + 8, seg, { 0.09, 0.05, 0.05 }, 0, false, y)
    e:cyl(vx, vz, R * 0.16, R * 0.14, H + 3, H + 5, seg, { 1.0, 0.45, 0.1 }, 1, true, y)
    for k = 1, (low and 2 or 4) do local a = k * 1.9 + 0.5 -- lava down the flank
      W.prism(e, { vx + cos(a) * R * 0.17, y + H, vz + sin(a) * R * 0.17 }, { vx + cos(a + 0.12) * R * 0.8, y + H * 0.2, vz + sin(a + 0.12) * R * 0.8 }, 4, 10, 3, { 1.0, 0.38, 0.08 }, 0.85) end
    end -- cpcmod3
    if not W.set3(g, nil, "lib_plume_cpw3", vx - 10, y + H + 10, vz + 6, 0, 340, 340, { 0.3, 0.19, 0.17 }, low) then -- cpworld3: a soft layered kit plume
      for s = 1, (low and 3 or 6) do g:sphere(vx - s * 22, y + H + 20 + s * 46, vz + s * 12, 30 + s * 16, low and 6 or 9, 4, shade({ 0.2, 0.12, 0.11 }, 1 - s * 0.07), 0, -pi / 2, pi / 2, 0.6) end -- the ash plume
    end
  end
  ringAt(low and 3 or 7, 150, 300, function(x, z) local y = ground(T, x, z); local h = rnd(24, 40) -- dead, scorched trees
    if not keptK(x, z, 1.6) and not W.libTree("dead", x, y, z, h * 1.1, low) then -- cpworld2: the kit's charred tree first
      local top = { x + rnd(-4, 4), y + h, z + rnd(-4, 4) }
      W.prism(g, { x, y - 1, z }, top, 1.8, 0.6, 5, { 0.07, 0.05, 0.05 }, 0)
      for b = 1, 3 do local a = rnd(0, 2 * pi); local by = y + h * rnd(0.45, 0.85); W.prism(g, { x + (top[1] - x) * (by - y) / h, by, z + (top[3] - z) * (by - y) / h }, { x + cos(a) * h * 0.3, by + h * 0.2, z + sin(a) * h * 0.3 }, 0.6, 0.15, 4, { 0.07, 0.05, 0.05 }, 0) end
    end end)
  ringAt(low and 5 or 12, 60, 220, function(x, z) local y = ground(T, x, z) -- obsidian shards (a faint sheen)
    for k = 1, 3 do local p0 = { x + rnd(-4, 4), y - 1, z + rnd(-4, 4) }; local p1 = { x + rnd(-6, 6), y + rnd(4, 11), z + rnd(-6, 6) }; local r0 = rnd(1.2, 2.4) -- cpworld3: kit obsidian blades
      if not W.spike3(g, "obsidian", p0, p1, r0 * 1.5) then W.prism(g, p0, p1, r0, 0, 4, { 0.05, 0.04, 0.06 }, 0.06, { 0.2, 0.16, 0.22 }) end end end)
  if not keptK(150, -130, 1.3) then -- the hunters' crawler, stalled at a lava river (its lamp still on), crates and a survey stake line
    local y = ground(T, 150, -130)
    crawler(g, e, 150, y, -130, 0.7, low)
    for k = 1, (low and 2 or 4) do if not W.set3(g, nil, (k % 2 == 0) and "lib_crate_b_cpw3" or "lib_crate_a_cpw3", 173 + k * 7, y, -105 + k * 3, k * 0.7, 3, 3) then g:box(170 + k * 7, y, -108 + k * 3, 176 + k * 7, y + 6, -102 + k * 3, { 0.4, 0.32, 0.2 }, 0) end end -- cpworld3: kit crates
    for k = 0, (low and 3 or 6) do local sx, sz = 110 - k * 16, -100 + k * 12; W.prism(g, { sx, ground(T, sx, sz), sz }, { sx, ground(T, sx, sz) + 7, sz }, 0.5, 0.4, 4, { 0.8, 0.55, 0.15 }, 0); g:box(sx - 0.2, ground(T, sx, sz) + 5.5, sz - 1.6, sx + 0.2, ground(T, sx, sz) + 7, sz, { 1.0, 0.3, 0.1 }, 0) end
  end
end

function X.deep(g, e, T, low) -- cpworld1: drowned columns, crystal clusters, sea fans, a hunters' sub lost on the bed
  ringAt(low and 4 or 8, 170, 250, function(x, z, i) local y = ground(T, x, z) -- the drowned colonnade (broken tops, fallen drums)
    if not keptK(x, z, 1.5) then
      local h = rnd(30, 70)
      local col11 = P11().put(g, nil, i % 2 == 0 and "lib_drowncol_a" or "lib_drowncol_b", x, y - 1, z, yawOf(x, z), 0.75 + h * 0.005, h / 50, { 0.42, 0.5, 0.52 }, low or x * x + z * z > 200 * 200) -- cpcmod3: fluted, broken or with its capital
      if not col11 then -- cpcmod3
      W.prism(g, { x, y - 2, z }, { x, y + h, z }, 7, 6.2, low and 8 or 12, { 0.2, 0.26, 0.28 }, 0)
      g:cyl(x, z, 9, 9, h, h + 4, low and 8 or 12, { 0.22, 0.28, 0.3 }, 0, true, y)
      end -- cpcmod3
      if i % 2 == 0 then local a = rnd(0, 2 * pi); if not (col11 and P11().put(g, nil, "lib_drowncol_c", x + cos(a) * 11, y - 1, z + sin(a) * 11, -a, 0.9, 0.9, { 0.42, 0.5, 0.52 }, low or x * x + z * z > 200 * 200)) then W.prism(g, { x + cos(a) * 12, y + 5, z + sin(a) * 12 }, { x + cos(a) * 30, y + 5, z + sin(a) * 30 }, 6.5, 6.5, low and 8 or 10, { 0.18, 0.24, 0.26 }, 0) end end
      for k = 1, (low and 2 or 4) do W.prism(g, { x + rnd(-6, 6), y + h * rnd(0.3, 0.9), z + rnd(-6, 6) }, { x + rnd(-9, 9), y + h * rnd(0.3, 0.9) - rnd(6, 14), z + rnd(-9, 9) }, 0.6, 0.3, 4, { 0.14, 0.34, 0.16 }, 0) end -- weed trailing off
    end end)
  ringAt(low and 4 or 8, 110, 210, function(x, z) local y = ground(T, x, z) -- glowing crystal clusters (light the bed)
    local cr11 = P11().put(e, nil, "lib_seacrystal", x, y - 0.6, z, yawOf(x, z), 18, 14 + hash2(x, z, 5), { 1.7, 1.9, 1.7 }, low, 1) -- cpcmod3: one cut cluster (the draws below keep the layout)
    for k = 1, (low and 3 or 5) do local p0, p1, r = { x + rnd(-3, 3), y - 1, z + rnd(-3, 3) }, { x + rnd(-7, 7), y + rnd(6, 16), z + rnd(-7, 7) }, rnd(1.2, 2.4); if not cr11 then W.prism(e, p0, p1, r, 0, 5, { 0.35, 0.85, 1.0 }, 0.75) end end end)
  ringAt(low and 5 or 12, 60, 190, function(x, z) local y = ground(T, x, z); local a = rnd(0, pi); local hgt, w = rnd(6, 12), rnd(5, 9) -- sea fans
    local col = ({ { 0.7, 0.3, 0.4 }, { 0.8, 0.55, 0.25 }, { 0.5, 0.35, 0.7 } })[floor(rnd(1, 3.99))]
    if P11().put(g, nil, "lib_seafan", x, y - 0.3, z, -a, w * 1.25, hgt * 1.1, { col[1] * 1.3, col[2] * 1.3, col[3] * 1.3 }, low) then return end -- cpcmod3: ribbed and scalloped
    g:quad({ x - cos(a) * w * 0.2, y, z - sin(a) * w * 0.2 }, { x + cos(a) * w * 0.2, y, z + sin(a) * w * 0.2 }, { x + cos(a) * w, y + hgt, z + sin(a) * w }, { x - cos(a) * w, y + hgt, z - sin(a) * w }, col, 0)
    g:quad({ x - cos(a) * w, y + hgt, z - sin(a) * w }, { x + cos(a) * w, y + hgt, z + sin(a) * w }, { x + cos(a) * w * 0.2, y, z + sin(a) * w * 0.2 }, { x - cos(a) * w * 0.2, y, z - sin(a) * w * 0.2 }, shade(col, 0.8), 0) end)
  if not keptK(120, -150, 1.4) then -- the hunters' submersible, nose-down on the bed: hull, fin, a dead searchlight, torn net
    local y = ground(T, 120, -150)
    if not W.frame3(g, e, "lib_sub_cpw3", { 120, y + 9, -151 }, { -80, -10, -38 }, { 0.08, 1, 0.1 }, 1, 1, nil, low, 0.45) then -- cpworld3: the kit's submersible, nose-down on the bed
      W.prism(g, { 80, y + 4, -170 }, { 160, y + 14, -132 }, 10, 7, low and 8 or 12, { 0.3, 0.32, 0.34 }, 0)
      g:box(108, y + 14, -158, 128, y + 26, -146, { 0.28, 0.3, 0.32 }, 0)
      g:box(110, y + 19, -158.4, 126, y + 21, -157.6, { 0.42, 0.2, 0.55 }, 0)
      W.prism(g, { 160, y + 14, -132 }, { 168, y + 22, -128 }, 2, 0.2, 4, { 0.24, 0.26, 0.28 }, 0)
      for k = 0, (low and 2 or 4) do e:sphere(92 + k * 14, y + 9 + k * 1.2, -160 + k * 6.6, 1.3, 6, 3, { 1.0, 0.7, 0.35 }, 0.45) end -- portholes, faint
    end
    for k = 0, (low and 3 or 6) do local t = k / 6; W.prism(g, { 60 + t * 40, y + 1, -110 - t * 10 }, { 70 + t * 50, y + 16 + sin(t * 6) * 4, -140 }, 0.25, 0.25, 3, { 0.5, 0.48, 0.4 }, 0) end -- torn net strands
  end
end

function X.isles(g, e, T, low) -- cpworld1: far islands, the keeper's cottage, a pier with a moored boat, the hunters' buoy line
  ringAt(low and 4 or 7, 720, 980, function(x, z) W.rock(g, x, -14, z, rnd(70, 130), 0.32, { 0.12, 0.13, 0.15 }, rnd(0, 60), low and 7 or 10)
    if not low then for k = 1, (W.LIB and 1 or 3) do pine(g, x + rnd(-30, 30), 16, z + rnd(-30, 30), rnd(22, 34), { 0.06, 0.1, 0.09 }, nil, true) end end end)
  do -- the keeper's cottage at the lighthouse's foot (lit windows) and the pier out to a moored boat
    if not W.set3(g, e, "lib_cottage_cpw3", -182, 10, -87, 0, 1, 1, nil, low) then -- cpworld3: the kit's keeper's cottage (lit windows where the old ones were)
      g:box(-196, 10, -96, -168, 26, -78, { 0.7, 0.68, 0.62 }, 0)
      W.prism(g, { -200, 26, -87 }, { -164, 26, -87 }, 12, 12, 3, { 0.36, 0.16, 0.14 }, 0)
      for k = 0, 1 do e:box(-190 + k * 12, 15, -77.6, -184 + k * 12, 21, -77, { 1.0, 0.8, 0.45 }, 0.95) end
    end
    for k = 0, (low and 4 or 8) do local t = k / 8; local px, pz = -150 + t * 80, -96 + t * 44
      g:box(px - 4, 2, pz - 3, px + 4, 3, pz + 3, { 0.36, 0.27, 0.18 }, 0, nil)
      if k % 2 == 0 then W.prism(g, { px, -8, pz - 3 }, { px, 4, pz - 3 }, 0.8, 0.8, 5, { 0.24, 0.18, 0.12 }, 0); W.prism(g, { px, -8, pz + 3 }, { px, 4, pz + 3 }, 0.8, 0.8, 5, { 0.24, 0.18, 0.12 }, 0) end
    end
    lampPost(g, e, -72, 3, -50, 14)
    if not keptK(-62, -36, 1.2) and not W.set3(g, e, "lib_boat_cpw3", -63, 0.5, -36, 0.339, 1, 1, nil, low, 0.85) then -- the moored boat (cpworld3: the kit's launch first)
      W.prism(g, { -80, 0.5, -30 }, { -46, 0.5, -42 }, 6, 2, low and 6 or 8, { 0.8, 0.8, 0.76 }, 0)
      g:box(-70, 2, -38, -60, 8, -31, { 0.3, 0.42, 0.55 }, 0); e:box(-69, 5, -30.6, -61, 7, -30.3, { 1.0, 0.8, 0.45 }, 0.8)
    end
  end
  for k = 0, (low and 3 or 5) do local bx, bz = 60 + k * 34, -120 + k * 10; if not keptK(bx, bz, 1) then buoy(g, e, bx, bz, nil, low) end end -- the hunters' buoy line (cpworld4: low passed)
end

function X.reef(g, e, T, low) -- cpworld1: spilled containers, coral heads, a lifeboat, the far light, the hunters' buoys
  local colsC = { { 0.55, 0.2, 0.14 }, { 0.2, 0.32, 0.5 }, { 0.65, 0.5, 0.18 }, { 0.3, 0.42, 0.3 } }
  for k = 1, (low and 3 or 6) do local cx, cz = -40 + k * 22 + rnd(-6, 6), -110 + rnd(-14, 14); local a = rnd(-0.6, 0.6); local tl = rnd(-0.25, 0.25)
    if not keptK(cx, cz, 1.1) then
      local c, s = cos(a), sin(a)
      local cc = colsC[(k - 1) % 4 + 1] -- cpworld3: the kit's corrugated container, tilted like the old box (every third one a door open)
      if not W.frame3(g, nil, (k % 3 == 0) and "lib_container_b_cpw3" or "lib_container_a_cpw3", { cx, -6, cz }, { c, sin(tl), s }, { 0, 1, 0 }, 1, 1, { cc[1] * 1.6, cc[2] * 1.6, cc[3] * 1.6 }, low) then
        g:box(-12, -6, -5, 12, 5, 5, cc, 0, function(p) local y = p[2] * cos(tl) + p[1] * sin(tl); return { cx + p[1] * c - p[3] * s, y, cz + p[1] * s + p[3] * c } end)
      end
    end end
  ringAt(low and 5 or 12, 70, 220, function(x, z) local col = ({ { 0.8, 0.35, 0.4 }, { 0.85, 0.6, 0.3 }, { 0.45, 0.3, 0.7 }, { 0.3, 0.65, 0.6 } })[floor(rnd(1, 4.99))] -- coral heads breaking the surface
    local r = rnd(4, 9) -- cpworld3: kit coral (brain / table / staghorn), tinted
    if not W.set3(g, nil, ({ "lib_coral_brain_cpw3", "lib_coral_table_cpw3", "lib_coral_branch_cpw3" })[hash2(x, z, 3) + 1], x, -2.4, z, yawOf(x, z), r, r * 0.85, { col[1] * 1.25, col[2] * 1.25, col[3] * 1.25 }) then
      g:sphere(x, -2, z, r, low and 6 or 8, 3, col, 0, 0, pi / 2, 0.55) end end)
  if not keptK(50, -80, 1.2) and not W.set3(g, nil, "lib_lifeboat_cpw3", 49, 0.4, -80, -0.433, 1, 1) then W.prism(g, { 36, 0.4, -86 }, { 62, 0.4, -74 }, 4.5, 1.6, low and 6 or 8, { 0.95, 0.45, 0.12 }, 0); g:box(44, 1, -84, 52, 3, -77, { 0.9, 0.88, 0.84 }, 0) end -- the lifeboat (cpworld3: kit first)
  do local lx, lz = -720, -680 -- the far light on its headland (the isles' lighthouse, across the water)
    W.rock(g, lx, -20, lz, 120, 0.4, { 0.12, 0.12, 0.14 }, 7, low and 7 or 10)
    if not W.set3(g, e, "lib_lighthouse_cpw3", lx, 19, lz, 0.3, 0.85, 0.85, nil, true, 1) then -- cpworld3: the kit's lighthouse (far: the low model)
      g:cyl(lx, lz, 9, 7, 20, 90, low and 8 or 12, { 0.8, 0.8, 0.76 }, 0, false); e:cyl(lx, lz, 6, 6, 90, 98, 8, { 1.0, 0.92, 0.7 }, 1, true)
    end
  end
  for k = 0, (low and 2 or 4) do local bx, bz = 120 - k * 30, 60 + k * 26; if not keptK(bx, bz, 1) then buoy(g, e, bx, bz, { 0.9, 0.75, 0.2 }, low) end end -- (cpworld4: low passed)
end

function X.rime(g, e, T, low) -- cpworld1: snow pines, the icefall, an ice arch, the hunters' snow camp with sled tracks, the tarn's cracks
  ringAt(low and 6 or 14, 190, 360, function(x, z) if not keptK(x, z, 1.4) then pine(g, x, ground(T, x, z), z, rnd(34, 60), { 0.1, 0.2, 0.18 }, { 0.72, 0.77, 0.85 }, low) end end)
  do local fx, fz = 280, -280 -- the icefall: a cliff face with frozen columns
    local y = ground(T, fx, fz)
    W.rock(g, fx, y + 30, fz, 70, 1.6, { 0.3, 0.36, 0.46 }, 11, low and 7 or 10)
    for k = -4, 4 do local ox = k * 12 + rnd(-4, 4); local top = y + 120 - abs(k) * 9 + rnd(-8, 8) -- (b1: straight columns read as a glass panel) hanging icicles of uneven length
      W.prism(g, { fx - 44 + ox * 0.4, top, fz + 44 + ox }, { fx - 50 + ox * 0.4 + rnd(-3, 3), top - rnd(40, 110), fz + 50 + ox }, rnd(4, 7), 0.4, 6, { 0.42, 0.58, 0.74 }, 0.03, { 0.62, 0.76, 0.88 }) end
    g:cyl(fx - 52, fz + 52, 46, 48, 0, 1.2, low and 10 or 16, { 0.5, 0.66, 0.8 }, 0.03, true, y) -- the frozen pool at its foot
  end
  if not keptK(-130, -200, 1.2) then -- the ice arch
    local ax, az, R = -130, -200, 42
    local y = ground(T, ax, az)
    local prev
    for k = 0, (low and 6 or 10) do local t = k / (low and 6 or 10) * pi; local p = { ax + cos(t) * R, y + sin(t) * R * 1.3, az + sin(t) * 4 }
      if prev then W.prism(g, prev, p, 7 - sin(t) * 2.5, 7 - sin(t) * 2.5, 6, { 0.5, 0.66, 0.82 }, 0.04, { 0.7, 0.82, 0.92 }) end; prev = p end
  end
  if not keptK(130, -60, 1.3) then -- the hunters' snow camp: dome tents, a sled, crates, a lamp, sled tracks running to the stage
    local cx, cz = 130, -60
    local y = ground(T, cx, cz)
    if not W.set3(g, nil, "lib_dometent_a_cpw3", cx, y - 0.4, cz, -1.15, 12, 12) then g:sphere(cx, y, cz, 12, low and 8 or 12, 4, { 0.85, 0.42, 0.14 }, 0, 0, pi / 2) end -- cpworld3: kit dome tents, sled, crates
    if not W.set3(g, nil, "lib_dometent_b_cpw3", cx + 26, y - 0.4, cz - 10, -0.95, 10, 10) then g:sphere(cx + 26, y, cz - 10, 10, low and 8 or 12, 4, { 0.8, 0.8, 0.78 }, 0, 0, pi / 2) end
    if not W.set3(g, nil, "lib_sled_cpw3", cx - 14, y, cz + 11, 0, 1, 1) then
      g:box(cx - 22, y + 1.5, cz + 8, cx - 6, y + 5, cz + 14, { 0.32, 0.3, 0.34 }, 0)
      for k = -1, 1, 2 do g:box(cx - 24, y, cz + 11 + k * 3, cx - 4, y + 1, cz + 11 + k * 3 + 0.6, { 0.6, 0.6, 0.64 }, 0) end
    end
    for k = 1, (low and 2 or 3) do if not W.set3(g, nil, (k == 2) and "lib_crate_b_cpw3" or "lib_crate_a_cpw3", cx + 12.5 + k * 6, y, cz + 14.5, k * 0.4, 2.5, 2.5) then g:box(cx + 10 + k * 6, y, cz + 12, cx + 15 + k * 6, y + 5, cz + 17, { 0.4, 0.32, 0.22 }, 0) end end
    lampPost(g, e, cx + 6, y, cz + 18, 18)
    for k = -1, 1, 2 do local p0 -- the tracks: two dark grooves to the stage
      for s = 0, (low and 4 or 8) do local t = s / (low and 4 or 8); local x, z = cx - 26 - t * 70, cz + 11 + k * 3 + t * 40; local p = { x, ground(T, x, z) + 0.25, z }
        if p0 then W.prism(g, p0, p, 0.7, 0.7, 3, { 0.36, 0.42, 0.52 }, 0) end; p0 = p end
    end
  end
  for k = 1, (low and 4 or 8) do local a = rnd(0, 2 * pi); local L = rnd(14, 34); local y = ground(T, 60, 70) + 0.55 -- the tarn's cracks
    W.prism(e, { 60 + cos(a) * 6, y, 70 + sin(a) * 6 }, { 60 + cos(a) * L, y, 70 + sin(a) * L }, 0.35, 0.1, 3, { 0.6, 0.85, 1.0 }, 0.3) end
  if W.RIME_GROVES8 and W.FOL5 and W.folOk() then -- cpworld8: snow-pine GROVES (the articuno frames showed a few lone pines on bare
    -- snow): clusters of 3-6 leaf-card snow pines on the slopes round the stage (kept clear of the beat cameras), all past the mid
    -- ring (r >= 196: the 194-vertex impostor tier - real high 77.4k -> ~82k, low +2 trees -> ~25.7k of 26k); built last so
    -- nothing before them moves; leaf-card trees only (the kit-glb fallback path is at its 60k cap and keeps the old count)
    for c = 1, (low and 1 or 7) do
      local a, r = c / (low and 1 or 7) * 2 * pi + rnd(-0.3, 0.3), rnd(205, 340)
      local cx, cz = cos(a) * r, sin(a) * r
      for k = 1, (low and 2 or (3 + floor(rnd(0, 3.99)))) do
        local x, z = cx + rnd(-30, 30), cz + rnd(-30, 30)
        if x * x + z * z >= 196 * 196 and not keptK(x, z, 1.4) then W.libTree("snowpine", x, ground(T, x, z), z, rnd(28, 62) * 1.05, low, 0) end
      end
    end
  end
end
W.RIME_GROVES8 = true -- cpworld8

-- the vaults: the hunters' floodlight rigs (they light the chamber - the beats read on phones), cable runs to a generator,
-- glyph bands on the pillars, and each vault's own story
local function floodRig(g, e, x, z, aimX, aimZ, low, y0) -- a tripod mast with a lamp head turned to the plinth
  if W.set3(g, e, "lib_floodrig_cpw3", x, y0 or 0, z, -math.atan2(aimZ - z, aimX - x), 1, 1, nil, low, 1) then return end -- cpworld3: the kit's rig
  local h = 34
  for k = 0, 2 do local a = k / 3 * 2 * pi; W.prism(g, { x + cos(a) * 6, 0, z + sin(a) * 6 }, { x, h, z }, 0.7, 0.5, 4, { 0.3, 0.3, 0.33 }, 0) end
  local a = math.atan2(aimZ - z, aimX - x)
  local hx, hz = x + cos(a) * 3, z + sin(a) * 3
  g:box(hx - 4, h - 2, hz - 4, hx + 4, h + 5, hz + 4, { 0.22, 0.22, 0.25 }, 0)
  e:sphere(hx + cos(a) * 4, h + 1.5, hz + sin(a) * 4, 3.4, low and 6 or 8, 4, { 1.0, 0.96, 0.85 }, 1)
end
local function vaultKit(g, e, T, low, glow)
  local rigs = { { -78, 52 }, { 84, 40 }, { -60, -46 } }
  local gx, gz = 96, -40 -- the generator (a humming box with a status strip)
  if not keptK(gx, gz, 1) and not W.set3(g, e, "lib_generator_cpw3", gx, 0, gz, 0, 1, 1, nil, low, 0.9) then g:box(gx - 9, 0, gz - 6, gx + 9, 12, gz + 6, { 0.5, 0.48, 0.2 }, 0); e:box(gx - 7, 8, gz + 6, gx + 7, 10, gz + 6.4, { 0.4, 1.0, 0.5 }, 0.9) end -- cpworld3: kit generator
  for i, r in ipairs(rigs) do
    if i <= (low and 2 or 3) and not keptK(r[1], r[2], 0.9) then
      floodRig(g, e, r[1], r[2], 0, 0, low)
      local p0 = { r[1], 0.3, r[2] } -- its cable along the floor to the generator
      for s = 1, (low and 3 or 6) do local t = s / (low and 3 or 6); local p = { r[1] + (gx - r[1]) * t + sin(t * 7 + i) * 6, 0.3, r[2] + (gz - r[2]) * t + cos(t * 5 + i) * 6 }; W.prism(g, p0, p, 0.35, 0.35, 3, { 0.08, 0.08, 0.09 }, 0); p0 = p end
    end
  end
  ringAt(low and 3 or 6, 170, 260, function(x, z) for b = 0, 1 do e:torus(x, 40 + b * 70, z, 13, 0.5, low and 10 or 14, 3, glow, 0.7) end end) -- glyph bands on (new) pillars
end

function X.rockvault(g, e, T, low) -- cpworld1: + the rockfall ramp, a carved stone face in the wall, the hunters' rigs
  vaultKit(g, e, T, low, { 1.0, 0.7, 0.35 })
  if not keptK(-120, -70, 1.1) then for k = 1, (low and 6 or 12) do W.rock(g, -120 + rnd(-30, 30), rnd(0, 20) * (1 - k / 14), -80 + rnd(-24, 24), rnd(6, 16), 0.8, { 0.3, 0.24, 0.19 }, k * 3, 6) end end -- the rockfall
  do -- the carved face above the door: brow, eyes (dots), a mouth slot
    local carved = W.set3(g, nil, "lib_carvedface_cpw3", 0, 0, 0, 0, 1, 1) -- cpworld3: the kit's carved tablet (the eye glows stay)
    if not carved then g:box(-34, 74, -86, 34, 82, -78, { 0.34, 0.28, 0.22 }, 0) end
    for k = -1, 1 do e:sphere(k * 12, 92, -79, 2.2, 6, 3, { 1.0, 0.7, 0.35 }, 0.9) end
    if not carved then g:box(-18, 100, -86, 18, 104, -79, { 0.34, 0.28, 0.22 }, 0) end
  end
end
function X.icevault(g, e, T, low) -- cpworld1: + ice sheets on the walls, a hunter crate frozen in, icicles off the glyph door
  vaultKit(g, e, T, low, { 0.5, 0.85, 1.0 })
  for k = -2, 2 do if k ~= 0 then local h = rnd(40, 70); if not P11().put(g, nil, k % 2 == 0 and "lib_icefall_c" or "lib_icefall_d", k * 40, -0.5, -96 + abs(k) * 6, 0, 1, h, { 0.8, 0.88, 0.95 }, low) --[[ cpcmod3: frozen falls ]] then g:box(k * 40 - 16, 0, -96 + abs(k) * 6, k * 40 + 16, h, -92 + abs(k) * 6, { 0.5, 0.64, 0.78 }, 0.04) end end end
  if not keptK(-70, -20, 1) and not P11().put(g, nil, "lib_icecrate", -70, 0, -20, 0, 1, 1, nil, low) --[[ cpcmod3 ]] then g:box(-80, 0, -30, -60, 16, -10, { 0.62, 0.78, 0.92 }, 0.05); g:box(-76, 1, -26, -64, 10, -14, { 0.4, 0.3, 0.2 }, 0) end -- crate in its ice block
  for k = 0, (low and 5 or 10) do local x = -24 + k * (48 / (low and 5 or 10)); W.prism(g, { x, 70, -73 }, { x + rnd(-1, 1), 70 - rnd(6, 18), -72 }, rnd(1, 2), 0, 5, { 0.7, 0.85, 0.96 }, 0.05) end
end
function X.steelvault(g, e, T, low) -- cpworld1: + an overhead gantry with hanging chains, hazard stripes, a lit control desk
  vaultKit(g, e, T, low, { 1.0, 0.55, 0.25 })
  if not W.set3(g, e, "lib_gantry_cpw3", 0, 0, 0, 0, 1, 1, nil, low, 0.9) then -- cpworld3: the kit's overhead crane (rails, truss bridge, trolley)
    for k = -1, 1, 2 do g:box(k * 60 - 2, 110, -120, k * 60 + 2, 114, 120, { 0.36, 0.34, 0.3 }, 0) end -- gantry rails
    g:box(-62, 104, 18, 62, 110, 26, { 0.7, 0.55, 0.15 }, 0) -- the bridge
  end
  for k = 0, (low and 2 or 4) do local x = -40 + k * 20; local p0 = { x, 104, 22 }; local L = rnd(30, 60); if not keptK(x, 22, 0.5) then W.prism(g, p0, { x, 104 - L, 22 }, 0.4, 0.4, 4, { 0.2, 0.2, 0.22 }, 0); g:box(x - 2, 100 - L, 20, x + 2, 104 - L, 24, { 0.3, 0.3, 0.32 }, 0) end end
  for k = 0, (low and 6 or 12) do local a0, a1 = k / 12 * 2 * pi, (k + 0.5) / 12 * 2 * pi -- hazard stripes round the plinth
    g:quad({ cos(a0) * 31, 0.2, sin(a0) * 31 }, { cos(a1) * 31, 0.2, sin(a1) * 31 }, { cos(a1) * 36, 0.2, sin(a1) * 36 }, { cos(a0) * 36, 0.2, sin(a0) * 36 }, { 0.8, 0.62, 0.1 }, 0) end
  if not keptK(-96, 20, 1) and not W.set3(g, e, "lib_desk_cpw3", -96, 0, 19, 1.76, 1, 1, nil, low, 0.8) then g:box(-110, 0, 10, -82, 12, 28, { 0.3, 0.31, 0.34 }, 0); e:box(-108, 12, 12, -84, 12.4, 26, { 0.35, 0.9, 1.0 }, 0.8) end -- cpworld3: kit control desk
end

function X.spire(g, e, T, low) -- cpworld1: mesas through the cloud sea, a serpent relief round the pillar, broken arches, grapple cables
  ringAt(low and 4 or 8, 620, 950, function(x, z) local h = rnd(140, 260); local w = rnd(50, 90) -- mesa tops above the clouds
    if W.set10(g, nil, hash2(x, z, 2) == 0 and "lib_mesa_a_cpw8" or "lib_mesa_b_cpw8", x, 0, z, yawOf(x, z), w, h + 6, { 0.72, 0.76, 0.84 }, low) then return end -- cpcmod2: banded buttes with talus and scrub
    g:cyl(x, z, w, w * 0.8, 0, h, low and 7 or 10, { 0.4, 0.3, 0.25 }, 0, true, 0)
    g:cyl(x, z, w * 0.82, w * 0.75, h, h + 6, low and 7 or 10, { 0.3, 0.38, 0.2 }, 0, true, 0) end)
  local crown10 = W.CUT10 and W.has3("lib_skycrown_cpw8") -- cpcmod2: (D.spire drew the serpent, the arches and the shackles with the crown)
  if not crown10 then local prev -- the serpent relief climbing the pillar (green stone)
    for k = 0, (low and 18 or 36) do local t = k / (low and 18 or 36); local a = t * 5 * pi; local y = -120 + t * 330; local r = 31 - t * 6
      local p = { cos(a) * r, y, -140 + sin(a) * r }
      if prev then W.prism(g, prev, p, 3.2, 3.2, 5, { 0.26, 0.42, 0.3 }, 0) end; prev = p end
  end
  for k = 0, crown10 and -1 or 1 do local a = 0.6 + k * 2.6 -- broken arches on the crown's edge -- cpcmod2
    local x, z = cos(a) * 38, -140 + sin(a) * 38
    local c, s = -sin(a) * 8, cos(a) * 8
    W.prism(g, { x - c, 224, z - s }, { x - c, 224 + 24, z - s }, 2.2, 2, 6, { 0.4, 0.31, 0.26 }, 0)
    W.prism(g, { x + c, 224, z + s }, { x + c, 224 + (k == 0 and 24 or 12), z + s }, 2.2, 2, 6, { 0.4, 0.31, 0.26 }, 0)
    if k == 0 then g:box(x - 9, 248, z - 9, x + 9, 251, z + 9, { 0.38, 0.29, 0.24 }, 0) end
  end
  for k = 1, (low and 2 or 4) do local a = k / 4 * 2 * pi + 0.3 -- the hunters' grapple lines hooked on the crown, falling away below
    local p0 = { cos(a) * 44, 224, -140 + sin(a) * 44 }
    if crown10 then p0 = { cos(a) * 47.4, 221.6, -140 + sin(a) * 47.4 } else -- cpcmod2: through the shackle's eye
    g:box(p0[1] - 2, 222, p0[3] - 2, p0[1] + 2, 226, p0[3] + 2, { 0.2, 0.2, 0.22 }, 0) end -- cpcmod2
    W.prism(g, p0, { cos(a) * 120, 80, -140 + sin(a) * 120 }, 0.3, 0.3, 3, { 0.15, 0.15, 0.16 }, 0)
  end
end

function X.grove(g, e, T, low) -- cpworld1: glowing mushrooms, a forest stream, a mossy log, standing stones, the hunters' felling
  ringAt(low and 4 or 9, 40, 150, function(x, z) local y = ground(T, x, z) -- mushroom rings (soft glow)
    for k = 1, 4 do local mx, mz = x + rnd(-5, 5), z + rnd(-5, 5); local h = rnd(1.5, 3.5); W.prism(g, { mx, y, mz }, { mx, y + h, mz }, 0.35, 0.3, 4, { 0.8, 0.78, 0.7 }, 0); e:sphere(mx, y + h, mz, h * 0.6, 6, 3, { 0.4, 0.9, 0.8 }, 0.55, 0, pi / 2, 0.5) end end)
  do local p0 -- the stream: a thin bright ribbon winding past the shrine
    for s = 0, (low and 8 or 16) do local t = s / (low and 8 or 16); local x, z = -220 + t * 440, 120 + sin(t * 5) * 40; local p = { x, ground(T, x, z) + 0.3, z }
      if p0 and not keptK(x, z, 0.6) then e:quad({ p0[1], p0[2], p0[3] - 5 }, { p[1], p[2], p[3] - 5 }, { p[1], p[2], p[3] + 5 }, { p0[1], p0[2], p0[3] + 5 }, { 0.3, 0.5, 0.6 }, 0.35) end; p0 = p end
  end
  if W.LAND4 then -- cpworld4 (USER: "Add a waterfall to the celebi cutscene"): the falls at the stream's head (CpcLand4.waterfall)
    local L4 = require("src.colosseum.plus.intro.CpcLand4")
    if not keptK(L4.FALL.foot[1], L4.FALL.foot[2], 1.0) then
      local okF, fg, pg = pcall(L4.waterfall, g, e, T, heightAt, low, W, Gfx)
      if okF then W._fallPend = { fall = fg, pool = pg } else W.err = "waterfall: " .. tostring(fg) end
      if okF then local okX, ex = pcall(L4.fallExtras, T, heightAt, low, Gfx); if okX and ex then W._fallPend.ex = ex end end -- cpworld5: god rays + mist rainbow
      if okF and INST then -- no tree standing in the pool / the fall / in front of it
        local F = L4.FALL
        for qi = #INST, 1, -1 do local q = INST[qi]
          if not q.keep and ((q.x - F.pool[1]) ^ 2 + (q.z - F.pool[2]) ^ 2 < 62 * 62 or (q.x - F.x) ^ 2 + (q.z - F.z) ^ 2 < 50 * 50) then table.remove(INST, qi) end end
      end
    end
  end
  if W.FOL5 and INST and W.folOk() then -- cpworld5: the grove's ancient hero tree, a willow over the pool, ferns (CpcFoliage leaf cards)
    local tier = low and "mid" or "hero"
    if not keptK(58, -104, 1.0) then W.libInst("fol5_ancient_" .. tier .. "_a", 58, ground(T, 58, -104) - 1.5, -104, 2.2, 1.05, 0.006) end
    local L4 = require("src.colosseum.plus.intro.CpcLand4")
    local wx, wz = L4.WP(36, -50)
    if not keptK(wx, wz, 1.0) then W.libInst("fol5_willow_" .. tier .. "_a", wx, ground(T, wx, wz) - 1, wz, 0.7, 0.85, 0.01) end
    ringAt(low and 2 or 9, 45, 170, function(x, z) W.libInst("fol5_fern_" .. (low and "mid" or "hero") .. "_" .. ((floor(x) % 2 == 0) and "a" or "b"), x, ground(T, x, z) - 0.3, z, x * 0.13, rnd(0.9, 1.4), 0) end)
  end
  local folG = W.FOL5 and INST and W.folOk() -- cpworld5: the log + stumps as bark-textured foliage meshes (the old prism / cylinders otherwise)
  if folG and not keptK(90, -60, 1) then local y = ground(T, 90, -60); W.libInst("fol5_log_" .. (low and "mid" or "hero") .. "_a", 90, y - 0.5, -59, 0.351, 1.08, 0)
  elseif not keptK(90, -60, 1) then local y = ground(T, 90, -60); W.prism(g, { 60, y + 3, -70 }, { 120, y + 4, -48 }, 4, 3.4, low and 6 or 8, { 0.22, 0.16, 0.1 }, 0); for k = 1, 3 do W.tuft(g, 60 + k * 15, y + 6, -66 + k * 6, 3, 4, { 0.2, 0.45, 0.16 }, 0.6) end end -- the mossy log
  for k = 1, (low and 3 or 5) do local a = k / 5 * 2 * pi + 0.9; local x, z = cos(a) * 110, sin(a) * 110 -- standing stones
    if not keptK(x, z, 1) then local y = ground(T, x, z); local h = rnd(14, 22) -- cpworld3: kit monoliths (the rune glow kept, standing proud of the thin faces)
      if not (not low and W.set3(g, nil, (k == 4) and "lib_standing_b_cpw3" or "lib_standing_a_cpw3", x, y - 1, z, 0, 1.13, (h + 1) / 20)) then W.prism(g, { x, y - 1, z }, { x, y + h, z }, 3.4, 2.4, 5, { 0.36, 0.36, 0.34 }, 0) end
      e:box(x - 1, y + 8, z - 3.2, x + 1, y + 10, z + 3.2, { 0.6, 1.0, 0.5 }, 0.6) end end
  do local cx, cz = -150, -90 -- the hunters' felling: stumps, a felled trunk, a crate and a lamp
    if not keptK(cx, cz, 1.2) then local y = ground(T, cx, cz)
      for k = 1, (low and 2 or 4) do local sx, sz = cx + rnd(-20, 20), cz + rnd(-20, 20)
        if not (folG and W.libInst("fol5_stump_" .. (low and "mid" or "hero") .. "_" .. ((k % 2 == 0) and "a" or "b"), sx, ground(T, sx, sz) - 0.6, sz, k * 1.3, 1.0, 0)) then g:cyl(sx, sz, 4, 3.6, 0, 3, 8, { 0.5, 0.4, 0.26 }, 0, true, ground(T, sx, sz)) end end -- cpworld5
      if not (folG and W.libInst("fol5_log_mid_b", cx + 25, ground(T, cx + 25, cz + 24) - 0.6, cz + 24, 0.278, 1.21, 0)) then -- cpworld5: the felled trunk (bark mesh)
        W.prism(g, { cx - 10, y + 3, cz + 14 }, { cx + 60, y + 3, cz + 34 }, 3.6, 2.4, low and 6 or 8, { 0.22, 0.15, 0.09 }, 0) end
      if not (not low and W.set3(g, nil, "lib_crate_a_cpw3", cx + 22, y, cz - 4, 0.3, 4, 3)) then g:box(cx + 18, y, cz - 8, cx + 26, y + 6, cz, { 0.42, 0.34, 0.22 }, 0) end; lampPost(g, e, cx + 30, y, cz - 4, 14) -- cpworld3: kit crate
    end
  end
end

function X.starfall(g, e, T, low) -- cpworld1: the hunters' containment ring round the meteorite (fence posts + warning lamps), two floodlight rigs
  for k = 0, (low and 8 or 16) do local a = k / (low and 8 or 16) * 2 * pi; local x, z = cos(a) * 70, sin(a) * 70
    if not keptK(x, z, 0.6) then local y = ground(T, x, z)
      if not (not low and k % 2 == 0 and W.set3(g, e, "lib_fencelamp_cpw4", x, y, z, a, 1, 1, nil, low, 1)) then -- (high: the lamp posts; budget) -- cpworld4: kit containment posts
        W.prism(g, { x, y - 1, z }, { x, y + 10, z }, 0.7, 0.6, 5, { 0.6, 0.58, 0.5 }, 0); if k % 2 == 0 then e:sphere(x, y + 11, z, 1.2, 6, 3, { 1.0, 0.75, 0.2 }, 1) end end end end
  for i, r in ipairs({ { -110, 60 }, { 120, -30 } }) do if not keptK(r[1], r[2], 0.9) and not W.set3(g, e, "lib_floodrig_cpw3", r[1], ground(T, r[1], r[2]), r[2], -math.atan2(-r[2], -r[1]), 0.9, 0.9, nil, low, 1) then local y = ground(T, r[1], r[2]) -- cpworld3: kit rigs
    for k = 0, 2 do local a = k / 3 * 2 * pi; W.prism(g, { r[1] + cos(a) * 6, y, r[2] + sin(a) * 6 }, { r[1], y + 30, r[2] }, 0.7, 0.5, 4, { 0.3, 0.3, 0.33 }, 0) end
    e:sphere(r[1] - r[1] * 0.04, y + 31, r[2] - r[2] * 0.04, 3.2, 8, 4, { 1.0, 0.95, 0.85 }, 1) end end
end

-- horizon landmarks for the places the earlier pass dressed (cpwreck6): a far skyline that names the place at a glance
local function farPeaks(g, e, T, n, r0, r1, h0, h1, col, cap, glow, low)
  for i = 1, n do
    local a = i / n * 2 * pi + rnd(-0.2, 0.2); local r = rnd(r0, r1); local x, z = cos(a) * r, sin(a) * r
    local h, w = rnd(h0, h1), rnd(90, 160)
    local y = ground(T, x, z) - 20
    local pc = shade(col, rnd(0.85, 1.1))
    if W.LAND4 and require("src.colosseum.plus.intro.CpcLand4").massif(g, e, x, z, y, h, w, pc, cap, glow, low, i * 3.7) then -- cpworld4: a ridged range, not a cone
    else
    g:cyl(x, z, w, 3, 0, h, low and 6 or 9, pc, 0, false, y)
    if cap then g:cyl(x, z, w * 0.3, 1.5, h * 0.7, h + 1, low and 6 or 9, cap, 0, false, y) end
    if glow then e:cyl(x, z, w * 0.06, w * 0.05, h - 2, h, 6, glow, 0.9, true, y) end
    end -- cpworld4 (old cone)
  end
end
function X.thunder(g, e, T, low) farPeaks(g, e, T, low and 5 or 9, 700, 1000, 300, 480, { 0.16, 0.16, 0.2 }, nil, nil, low) end -- cpworld1: the storm crown's far peaks
function X.emberrim(g, e, T, low) farPeaks(g, e, T, low and 4 or 7, 700, 1000, 260, 420, { 0.1, 0.06, 0.05 }, nil, { 1.0, 0.45, 0.1 }, low) end -- cpworld1: far vents glowing on the peaks
function X.summit(g, e, T, low) farPeaks(g, e, T, low and 4 or 8, 800, 1100, 120, 260, { 0.34, 0.32, 0.36 }, { 0.8, 0.8, 0.84 }, nil, low) end -- cpworld1: snow peaks over the cloud sea
function X.observatory(g, e, T, low) farPeaks(g, e, T, low and 4 or 7, 800, 1100, 90, 170, { 0.12, 0.11, 0.14 }, nil, nil, low) end -- cpworld1: mesa skyline under the stars
function X.shoals(g, e, T, low) -- cpworld1: a far sea arch and a wrecked tanker on the horizon
  W.rock(g, 760, -30, -520, 140, 0.9, { 0.12, 0.13, 0.15 }, 21, low and 7 or 10)
  if not W.frame3(g, e, "lib_tanker_cpw3", { -640, -2, -560 }, { -cos(0.4), -0.03, -sin(0.4) }, { 0.05, 1, -0.1 }, 1, 1, nil, low, 0.8) then -- cpworld3: the kit's wrecked tanker (stern + bridge where the old block was, listing)
    local f = function(p) local c, s = cos(0.4), sin(0.4); return { -640 + p[1] * c - p[3] * s, p[2], -560 + p[1] * s + p[3] * c } end
    g:box(-120, -20, -26, 120, 26, 26, { 0.2, 0.16, 0.14 }, 0, f); g:box(60, 26, -18, 110, 60, 18, { 0.26, 0.24, 0.22 }, 0, f)
    e:box(70, 50, 18.5, 100, 54, 19, { 1.0, 0.3, 0.2 }, 0.8, f)
  end
end

for id, fx in pairs(X) do -- cpworld1: run each place's own dressing, then its second layer
  local base = D[id]
  D[id] = function(g, e, T, low) if base then base(g, e, T, low) end; fx(g, e, T, low) end
end

-- a place's world: terrain + dressing (opaque, emissive) + water (glass)
function W.build(id, low, keep)
  local T = W.TERRAIN[id]
  if not T then return nil end
  local g, e = Gfx.geo(), Gfx.geo()
  seed(#id * 7919 + 101)
  T.place = id -- cpworld4: CpcLand4's per-place extras
  terrain(g, T, low)
  W.tick() -- cpworld4: (spread builds pause between the phases too)
  KEEP = keep
  INST, CUR, HEROS = {}, id, 0 -- cpworld2: the nature kit's instances for this place
  if D[id] then D[id](g, e, T, low) end
  W.tick()
  KEEP = nil
  if W.LAND4 then pcall(require("src.colosseum.plus.intro.CpcLand4").glossPass, g) end -- cpworld4: the code-built ice -> glossy
  W.tick()
  local gm = g:mesh(); W.tick() -- cpworld4: (the uploads split across frames)
  local out = { ground = gm, glow = e:mesh(), verts = g:count() + e:count() }
  if W._fallPend then -- cpworld4: the grove waterfall's sheet + pool (drawn in the glass pass by CpcBeat / CpcChase)
    local fp = W._fallPend; W._fallPend = nil
    out.fall, out.pool = fp.fall and fp.fall:mesh(), fp.pool and fp.pool:mesh()
    out.verts = out.verts + (fp.fall and fp.fall:count() or 0) + (fp.pool and fp.pool:count() or 0)
    if fp.ex and out.fall then -- cpworld5: the fall's extras (drawn by CpcGfx4 right after the fall sheet, beats and chases alike)
      local ex = fp.ex
      out.fallEx = { rays = ex.rays:count() > 0 and ex.rays:mesh() or nil, bow = ex.bow:count() > 0 and ex.bow:mesh() or nil, foot = ex.foot, bowC = ex.bowC }
      out.verts = out.verts + ex.rays:count() + ex.bow:count()
      if ex.casc and #ex.casc > 0 then out.fallEx.casc = {}; for _, c in ipairs(ex.casc) do out.fallEx.casc[#out.fallEx.casc + 1] = { mesh = c.geo:mesh(), fo = c.fo, fr = c.fr, top = c.top }; out.verts = out.verts + c.geo:count() end end -- cpworld7: the brook cascades' stream sheets
      pcall(function() require("src.colosseum.plus.intro.CpcGfx4").extras[out.fall] = out.fallEx end)
    end
  end
  do -- cpworld5: the planar reflection's plane (CpcGfx4.PLACES: water y 0, the grove pool, or the stage's height)
    local okG, G4 = pcall(require, "src.colosseum.plus.intro.CpcGfx4")
    local P = okG and G4.PLACES and G4.PLACES[id]
    if P then
      local L4 = require("src.colosseum.plus.intro.CpcLand4")
      local py = (P.plane == "water" and 0) or (P.plane == "pool" and (heightAt(T, L4.FALL.pool[1], L4.FALL.pool[2]) + 0.4)) or heightAt(T, 0, 0)
      if P.plane ~= "pool" or out.pool then pcall(G4.register, out, id, py) end
    end
  end
  out.inst, out.instVerts = INST, 0 -- cpworld2
  for _, q in ipairs(INST) do local m = W.libMesh(q.id); out.instVerts = out.instVerts + (m and m.n or 0) end
  out.verts = out.verts + out.instVerts
  INST, CUR = nil, nil
  local Wt = W.WATER[id]
  if Wt then
    local w = Gfx.geo()
    local nr, ns = low and 8 or 14, low and 24 or 40
    for i = 0, nr - 1 do
      local r0, r1 = (i / nr) ^ 1.8 * 1800, ((i + 1) / nr) ^ 1.8 * 1800
      for j = 0, ns - 1 do
        local a0, a1 = j / ns * 2 * pi, (j + 1) / ns * 2 * pi
        local c = shade(Wt.col, 0.9 + 0.2 * noise(i * 0.7, j * 0.7))
        w:quad({ cos(a0) * r0, 0, sin(a0) * r0 }, { cos(a0) * r1, 0, sin(a0) * r1 }, { cos(a1) * r1, 0, sin(a1) * r1 }, { cos(a1) * r0, 0, sin(a1) * r0 }, c, 0.05)
      end
    end
    local hl = Gfx.geo() -- the moving glints: thin bright arcs (drawn scrolled per frame)
    for k = 1, (low and 14 or 30) do
      local a, r = rnd(0, 2 * pi), rnd(30, 500)
      local x, z = cos(a) * r, sin(a) * r
      local L, wdt = rnd(8, 26), rnd(0.4, 1.2)
      if W.CUT10 then hl:quad({ x - L, 0.3, z }, { x, 0.3, z - wdt }, { x + L, 0.3, z }, { x, 0.3, z + wdt }, Wt.hi, 0.6) else -- cpcmod2: slim lens shapes (the square bars read as planks)
      hl:quad({ x - L, 0.3, z - wdt }, { x + L, 0.3, z - wdt }, { x + L, 0.3, z + wdt }, { x - L, 0.3, z + wdt }, Wt.hi, 0.6) end -- cpcmod2
    end
    out.water, out.glint, out.waterA = w:mesh(), hl:mesh(), Wt.a
    out.verts = out.verts + w:count() + hl:count()
  end
  return out
end

-- ==== the hunters' kit ===========================================================================================
local C = { white = { 0.86, 0.87, 0.9 }, gun = { 0.2, 0.21, 0.25 }, dark = { 0.1, 0.1, 0.13 }, gold = { 0.8, 0.62, 0.28 }, violet = { 0.42, 0.2, 0.6 },
  cyan = { 0.4, 0.95, 1.0 }, red = { 1.0, 0.2, 0.15 }, green = { 0.3, 1.0, 0.4 }, glass = { 0.5, 0.8, 1.0 } }
W.C = C

-- the hunter drone (front = -z): armoured shell, violet stripe, four ducted rotors, twin barrels, the sensor eye, the emitter
local function drone(low)
  local b, gl = Gfx.geo(), Gfx.geo()
  local seg = low and 12 or 20
  b:sphere(0, 0, 0, 4.4, seg, low and 4 or 6, C.white, 0, 0, pi / 2, 0.5)
  b:sphere(0, 0, 0, 4.4, seg, low and 4 or 6, C.gun, 0, -pi / 2, 0, 0.75)
  b:cyl(0, 0, 4.6, 4.6, -0.5, 0.5, seg, C.violet, 0.15)
  b:cyl(0, 0, 1.6, 1.2, 2.0, 3.0, 8, C.gun, 0, true)
  W.prism(b, { 0, 2.6, 0.6 }, { 0.4, 6.0, 1.6 }, 0.12, 0.06, 4, C.dark, 0)
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local x, z = cos(a) * 8.8, sin(a) * 8.8
    W.prism(b, { cos(a) * 3.6, 0, sin(a) * 3.6 }, { x, 0.4, z }, 0.6, 0.45, 5, C.gun, 0)
    b:torus(x, 0.6, z, 2.6, 0.45, low and 10 or 14, 4, C.white, 0)
    b:cyl(x, z, 0.5, 0.5, -0.6, 1.0, 6, C.dark, 0, true)
    gl:cyl(x, z, 2.2, 2.2, 0.5, 0.65, low and 10 or 14, C.cyan, 0.55, true)
  end
  for s = -1, 1, 2 do W.prism(b, { s * 1.6, -1.6, -2.6 }, { s * 1.6, -1.6, -8.0 }, 0.5, 0.42, 6, C.dark, 0); gl:sphere(s * 1.6, -1.6, -8.1, 0.45, 6, 3, C.red, 0.9) end
  gl:sphere(0, 0.4, -4.1, 1.0, 10, 6, C.red, 1)
  gl:cyl(0, 0, 1.4, 0.5, -3.4, -2.6, 10, C.cyan, 1, true, 0)
  gl:sphere(0, -3.2, 0, 1.1, 8, 4, C.cyan, 1)
  -- cpwreck4 (user: "polish the models even further"): rotor blades in every duct, a bevelled sensor hood, panel seams, armour
  -- plates, vents, a whip antenna with a nav lamp, side running lights; low keeps the blades + hood only
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local x, z = cos(a) * 8.8, sin(a) * 8.8
    for k = 0, (low and 1 or 2) do local ba = k * pi / (low and 2 or 3) + i * 0.4; local bx, bz = cos(ba) * 2.1, sin(ba) * 2.1
      W.prism(b, { x - bx, 0.7, z - bz }, { x + bx, 0.7, z + bz }, 0.3, 0.3, 4, shade(C.gun, 1.3), 0) end
    if not low then b:torus(x, -0.1, z, 2.6, 0.22, 14, 3, C.dark, 0); b:cyl(x, z, 2.9, 2.9, -0.2, 0.25, 14, shade(C.white, 0.8), 0, false) end
  end
  b:sphere(0, 0.4, -3.6, 1.6, low and 8 or 12, low and 3 or 5, C.dark, 0, -0.2, pi / 2, 0.8)
  if not low then
    for _, y in ipairs({ 1.6, -1.4 }) do b:torus(0, y, 0, sqrt(4.45 ^ 2 - y * y), 0.07, seg, 3, C.dark, 0) end
    for s = -1, 1, 2 do
      b:box(s * 3.0 - 0.9, 0.9, -1.8, s * 3.0 + 0.9, 2.6, 1.8, shade(C.white, 0.92), 0)
      b:box(s * 3.3 - 0.5, 1.0, -1.4, s * 3.3 + 0.5, 1.15, 1.4, C.dark, 0)
      for v = -1, 1 do b:box(s * 4.0 - 0.1, -0.9, v * 0.9 - 0.3, s * 4.0 + 0.1, -0.3, v * 0.9 + 0.3, C.dark, 0) end
      gl:sphere(s * 4.7, 0, 0.6, 0.32, 6, 3, (s < 0) and C.red or C.green, 1)
    end
    W.prism(b, { 0, 0.4, 3.9 }, { 0, -0.4, 6.4 }, 0.9, 0.5, 6, C.gun, 0)
    gl:cyl(0, 6.4, 0.55, 0.55, -0.45, -0.35, 8, C.violet, 0.8, true, 0)
    gl:sphere(0.4, 6.1, 1.6, 0.22, 6, 3, C.red, 1)
  end
  return { body = b:mesh(), glow = gl:mesh() }
end
-- the hunter carrier (front = -z): a saucer hull with an upper deck, bridge, rim, four engine pods, fins, the belly bay, the cannon
local function ship(low)
  local h, t, gl = Gfx.geo(), Gfx.geo(), Gfx.geo()
  local seg = low and 18 or 32
  h:sphere(0, 0, 0, 44, seg, low and 5 or 8, C.gun, 0, -pi / 2, 0, 0.3)
  h:sphere(0, 0, 0, 44, seg, low and 4 or 6, C.white, 0, 0, pi / 2, 0.22)
  h:sphere(0, 8, 6, 22, seg, low and 4 or 6, C.white, 0, 0, pi / 2, 0.45)
  gl:sphere(0, 15, -6, 8, 14, 5, C.glass, 0.6, 0, pi / 2, 0.6)
  t:torus(0, 0, 0, 44, 2.6, seg, 6, C.gold, 0)
  t:torus(0, -4, 0, 36, 1.2, seg, 4, C.violet, 0.2)
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local x, z = cos(a) * 36, sin(a) * 36
    t:cyl(x, z, 7, 6, -9, 5, low and 10 or 16, C.dark, 0, true)
    t:torus(x, -9, z, 6.6, 0.7, low and 10 or 16, 4, C.gold, 0)
    gl:cyl(x, z, 5.4, 5.4, -9.6, -9.2, low and 10 or 16, C.cyan, 1, true)
    t:box(x - 1, 2, z - 1, x + 1, 9, z + 1, C.gun, 0)
  end
  for s = -1, 1, 2 do t:box(s * 8 - 1, 10, 22, s * 8 + 1, 22, 38, C.gun, 0) end
  gl:torus(0, -12, 0, 10, 1.1, low and 16 or 24, 4, C.cyan, 1)
  h:cyl(0, 0, 9, 9, -14, -8, low and 12 or 18, C.dark, 0, false)
  W.prism(t, { 0, -4, -38 }, { 0, -5, -64 }, 3.2, 2.4, 8, C.dark, 0)
  W.prism(t, { 0, -4, -40 }, { 0, -4.2, -46 }, 4.6, 4.6, 8, C.gold, 0)
  gl:sphere(0, -5, -64.5, 2.2, 10, 5, C.cyan, 1)
  for i = 0, (low and 7 or 15) do local a = i / (low and 8 or 16) * 2 * pi; gl:sphere(cos(a) * 46.6, 0, sin(a) * 46.6, 0.9, 6, 3, (i % 2 == 0) and C.red or C.green, 1) end
  -- cpwreck4 (user: "polish the models even further"): a lit bridge window band, engine nozzle rings + inner cones, the bay's
  -- lamp ring and doors; high adds hull panel seams, deck turrets, a sensor mast with a beacon, radiator fins, hull wear patches
  for i = 0, (low and 5 or 11) do local a = -pi / 2 + (i - (low and 2.5 or 5.5)) * (low and 0.26 or 0.13)
    gl:box(cos(a) * 21.6 - 1.1, 12.2, 6 + sin(a) * 21.6 - 0.5, cos(a) * 21.6 + 1.1, 14.2, 6 + sin(a) * 21.6 + 0.5, C.glass, 0.85) end
  for i = 0, 3 do
    local a = i * pi / 2 + pi / 4
    local x, z = cos(a) * 36, sin(a) * 36
    t:cyl(x, z, 5.2, 3.6, -10.6, -9.2, low and 10 or 16, C.gun, 0, false)
    gl:cyl(x, z, 3.4, 0.6, -10.4, -7.0, low and 8 or 12, { 0.7, 1.0, 1.0 }, 1, false)
  end
  for i = 0, (low and 5 or 11) do local a = i / (low and 6 or 12) * 2 * pi; gl:sphere(cos(a) * 9.6, -14.2, sin(a) * 9.6, 0.5, 6, 3, C.cyan, 1) end
  for s = -1, 1, 2 do h:box(s * 0.4, -14.4, -8.6, s * 8.6, -14.0, 8.6, shade(C.gun, 0.8), 0) end
  if not low then
    for _, r in ipairs({ 14, 26, 34 }) do h:torus(0, 44 * 0.22 * sqrt(max(0, 1 - (r / 44) ^ 2)) + 0.05, 0, r, 0.18, seg, 3, C.dark, 0) end
    for _, r in ipairs({ 20, 32, 40 }) do h:torus(0, -44 * 0.3 * sqrt(max(0, 1 - (r / 44) ^ 2)) - 0.05, 0, r, 0.2, seg, 3, C.dark, 0) end
    for s = -1, 1, 2 do
      local tx, tz = s * 26, 8
      t:cyl(tx, tz, 3.2, 2.8, 6, 8.2, 12, C.gun, 0, true)
      W.prism(t, { tx, 7.6, tz - 1 }, { tx, 8.4, tz - 9 }, 0.7, 0.55, 6, C.dark, 0)
      gl:sphere(tx, 7.4, tz - 2.8, 0.5, 6, 3, C.red, 1)
    end
    W.prism(t, { 0, 18, 14 }, { 0, 34, 18 }, 0.6, 0.3, 6, C.gun, 0)
    t:box(-4, 28, 16, 4, 28.5, 17, C.white, 0)
    gl:sphere(0, 34.4, 18.1, 0.9, 8, 4, C.red, 1)
    for k = -3, 3 do t:box(k * 2.2 - 0.25, 9, 28, k * 2.2 + 0.25, 13, 36, shade(C.gun, 1.2), 0) end
    for k = 1, 9 do local a = k * 0.7 + 0.3; local r = 18 + (k * 7) % 20
      h:sphere(cos(a) * r, 44 * 0.22 * sqrt(max(0, 1 - (r / 44) ^ 2)) - 0.3, sin(a) * r, 2.6 + (k % 3), 8, 2, shade(C.white, 0.72), 0, pi * 0.32, pi / 2, 0.2) end
  end
  return { hull = h:mesh(), trim = t:mesh(), glow = gl:mesh() }
end
-- a capture net: a unit hemisphere of glowing cords (lat + long), knots
local function net(low)
  local g = Gfx.geo()
  local nl, nm = low and 8 or 12, low and 5 or 7
  local w = 0.018
  for i = 0, nl - 1 do
    local lo = i / nl * 2 * pi
    for j = 0, nm - 1 do
      local la0, la1 = j / nm * pi / 2, (j + 1) / nm * pi / 2
      local p0 = { cos(la0) * cos(lo), sin(la0), cos(la0) * sin(lo) }
      local p1 = { cos(la1) * cos(lo), sin(la1), cos(la1) * sin(lo) }
      local s = { -sin(lo) * w, 0, cos(lo) * w }
      g:quad(Cam.sub(p0, s), Cam.add(p0, s), Cam.add(p1, s), Cam.sub(p1, s), C.cyan, 1)
    end
  end
  for j = 1, nm - 1 do local la = j / nm * pi / 2; g:torus(0, sin(la), 0, cos(la), w, low and 16 or 24, 3, C.cyan, 1) end
  g:torus(0, 0, 0, 1, w * 2.5, low and 16 or 24, 4, C.gold, 1)
  -- cpwreck4: knots at the cord crossings (high), weighted clamps round the rim, the crown emitter
  for i = 0, nl - 1 do
    local lo = i / nl * 2 * pi
    g:sphere(cos(lo), 0.01, sin(lo), 0.045, 6, 3, C.gold, 1)
    if not low then for j = 1, nm - 1 do local la = j / nm * pi / 2; g:sphere(cos(la) * cos(lo), sin(la), cos(la) * sin(lo), 0.026, 4, 2, { 0.75, 1.0, 1.0 }, 1) end end
  end
  g:cyl(0, 0, 0.09, 0.05, 0.97, 1.06, 8, C.gold, 1, true)
  return g:mesh()
end
-- the containment pod: a glass shell (two halves), metal bands, the clamp ring + lamps (unit radius)
local function pod(low)
  local sh, mt, gl = Gfx.geo(), Gfx.geo(), Gfx.geo()
  local seg = low and 14 or 24
  sh:sphere(0, 0, 0, 1, seg, low and 4 or 7, C.glass, 0.2, 0, pi / 2, 1.25)
  local lo = Gfx.geo()
  lo:sphere(0, 0, 0, 1, seg, low and 4 or 7, C.glass, 0.2, -pi / 2, 0, 1.25)
  mt:torus(0, 0, 0, 1.02, 0.06, seg, 5, C.white, 0)
  mt:torus(0, 0.6, 0, 0.86, 0.04, seg, 4, C.gun, 0)
  mt:cyl(0, 0, 0.36, 0.3, 1.2, 1.5, 10, C.gun, 0, true)
  for i = 0, 3 do local a = i * pi / 2; gl:sphere(cos(a) * 1.03, 0, sin(a) * 1.03, 0.07, 6, 3, C.cyan, 1) end
  local mb = Gfx.geo()
  mb:torus(0, 0, 0, 1.02, 0.07, seg, 5, C.gold, 0)
  mb:cyl(0, 0, 0.3, 0.36, -1.5, -1.2, 10, C.gun, 0, true)
  -- cpwreck4: vertical ribs over the glass, latch blocks on the seam, a second band on the lower half, the hub lamps;
  -- high adds bolt heads round the band and a hazard-striped foot ring
  local nr, nj = low and 4 or 8, low and 3 or 5
  for i = 0, nr - 1 do
    local a = (i + 0.5) / nr * 2 * pi
    local ca, sa = cos(a), sin(a)
    for j = 0, nj - 1 do
      local la0, la1 = j / nj * pi / 2, (j + 1) / nj * pi / 2
      W.prism(mt, { ca * cos(la0) * 1.015, sin(la0) * 1.25, sa * cos(la0) * 1.015 }, { ca * cos(la1) * 1.015, sin(la1) * 1.25, sa * cos(la1) * 1.015 }, 0.025, 0.025, 4, C.white, 0)
      W.prism(mb, { ca * cos(la0) * 1.015, -sin(la0) * 1.25, sa * cos(la0) * 1.015 }, { ca * cos(la1) * 1.015, -sin(la1) * 1.25, sa * cos(la1) * 1.015 }, 0.025, 0.025, 4, C.white, 0)
    end
    mt:box(ca * 1.04 - 0.06, 0.0, sa * 1.04 - 0.06, ca * 1.04 + 0.06, 0.14, sa * 1.04 + 0.06, C.gun, 0)
    mb:box(ca * 1.04 - 0.06, -0.14, sa * 1.04 - 0.06, ca * 1.04 + 0.06, 0.0, sa * 1.04 + 0.06, C.gun, 0)
  end
  mb:torus(0, -0.6, 0, 0.86, 0.04, seg, 4, C.gun, 0)
  gl:sphere(0, 1.52, 0, 0.12, 8, 4, C.cyan, 1); gl:sphere(0, -1.52, 0, 0.12, 8, 4, C.cyan, 1)
  if not low then
    for i = 0, 15 do local a = i / 16 * 2 * pi; mt:sphere(cos(a) * 1.07, 0.02, sin(a) * 1.07, 0.02, 4, 2, C.gold, 0) end
    for i = 0, 11 do local a0, a1 = i / 12 * 2 * pi, (i + 0.5) / 12 * 2 * pi
      mb:quad({ cos(a0) * 0.37, -1.5, sin(a0) * 0.37 }, { cos(a1) * 0.37, -1.5, sin(a1) * 0.37 }, { cos(a1) * 0.37, -1.36, sin(a1) * 0.37 }, { cos(a0) * 0.37, -1.36, sin(a0) * 0.37 }, { 0.95, 0.75, 0.15 }, 0) end
  end
  return { top = sh:mesh(), bottom = lo:mesh(), topMetal = mt:mesh(), botMetal = mb:mesh(), lamps = gl:mesh() }
end
-- a freeze crystal (unit: 1 tall), a net launcher turret, a pulse ring
local function crystal(low)
  local g = Gfx.geo()
  W.prism(g, { 0, -0.1, 0 }, { 0, 0.8, 0 }, 0.18, 0.15, 6, { 0.6, 0.85, 1.0 }, 0.3)
  W.prism(g, { 0, 0.8, 0 }, { 0, 1.0, 0 }, 0.15, 0, 6, { 0.85, 0.95, 1.0 }, 0.4)
  -- cpwreck4: a cluster, not a lone stick - two leaning side shards (ice-blue, a paler facet colour) + frost at the foot
  W.prism(g, { 0.06, -0.05, 0.02 }, { 0.3, 0.5, 0.08 }, 0.1, 0, 5, { 0.5, 0.78, 0.98 }, 0.25, { 0.8, 0.94, 1.0 })
  W.prism(g, { -0.05, -0.05, -0.04 }, { -0.22, 0.38, -0.2 }, 0.09, 0, 5, { 0.55, 0.82, 1.0 }, 0.25, { 0.82, 0.95, 1.0 })
  if not low then
    W.prism(g, { 0.02, -0.05, -0.08 }, { 0.12, 0.28, -0.32 }, 0.06, 0, 5, { 0.6, 0.86, 1.0 }, 0.3)
    g:sphere(0, -0.05, 0, 0.26, 8, 2, { 0.82, 0.9, 0.98 }, 0.1, 0, pi / 2, 0.3)
  end
  return g:mesh()
end
local function launcher(low)
  local g, gl = Gfx.geo(), Gfx.geo()
  g:cyl(0, 0, 4, 3.4, 0, 2, 10, C.gun, 0, true)
  g:box(-2.4, 2, -2, 2.4, 5, 2, C.white, 0)
  W.prism(g, { 0, 4, 0 }, { 0, 7.5, -6 }, 1.4, 1.2, 8, C.dark, 0)
  gl:cyl(0, 0, 4.1, 4.1, 0.8, 1.1, 10, C.violet, 0.6, false)
  gl:sphere(0, 7.6, -6.2, 0.9, 8, 4, C.cyan, 1)
  -- cpwreck4: a base plate with four splayed legs + feet, barrel shroud rings + a muzzle brake, the net drum on the side,
  -- a sensor head with its lens; high adds bolt heads and cable runs
  g:cyl(0, 0, 5.2, 5.2, -0.3, 0.2, 12, shade(C.gun, 0.8), 0, true)
  for i = 0, 3 do local a = i * pi / 2 + pi / 4
    W.prism(g, { cos(a) * 3.6, 0.2, sin(a) * 3.6 }, { cos(a) * 7.4, -0.3, sin(a) * 7.4 }, 0.5, 0.35, 5, C.gun, 0)
    g:box(cos(a) * 7.4 - 0.9, -0.4, sin(a) * 7.4 - 0.9, cos(a) * 7.4 + 0.9, 0, sin(a) * 7.4 + 0.9, C.dark, 0) end
  for k = 1, 3 do local q = k / 4; local p = { 0, 4 + 3.5 * q, -6 * q }; W.prism(g, Cam.add(p, { 0, 0.15, -0.25 }), Cam.add(p, { 0, -0.15, 0.25 }), 1.65, 1.65, 8, C.white, 0) end
  W.prism(g, { 0, 7.3, -5.6 }, { 0, 7.7, -6.4 }, 1.8, 1.8, 8, C.gun, 0)
  g:cyl(3.2, 0.6, 1.6, 1.6, 2.6, 5.4, 10, C.violet, 0.1, true)
  g:box(-1.2, 5, -0.5, 1.2, 6.6, 1.5, C.gun, 0); gl:sphere(0, 5.8, -0.6, 0.45, 6, 3, C.red, 1)
  if not low then
    for i = 0, 7 do local a = i / 8 * 2 * pi; g:sphere(cos(a) * 4.7, 0.25, sin(a) * 4.7, 0.22, 4, 2, C.gold, 0) end
    W.prism(g, { -2.4, 2.4, 1.8 }, { -1.4, 6.2, -3.0 }, 0.18, 0.18, 4, C.dark, 0)
    W.prism(g, { 2.4, 2.4, 1.8 }, { 1.4, 6.2, -3.0 }, 0.18, 0.18, 4, C.dark, 0)
  end
  return { body = g:mesh(), glow = gl:mesh() }
end
local function ring(low)
  local g = Gfx.geo()
  g:torus(0, 0, 0, 1, 0.04, low and 24 or 40, 4, { 0.6, 0.8, 1.0 }, 1)
  -- cpwreck4: an inner echo ring + tick marks (reads as an emitted field, not a hoop)
  g:torus(0, 0, 0, 0.86, 0.018, low and 20 or 32, 3, { 0.75, 0.9, 1.0 }, 1)
  for i = 0, (low and 11 or 23) do local a = i / (low and 12 or 24) * 2 * pi
    W.prism(g, { cos(a) * 0.9, 0, sin(a) * 0.9 }, { cos(a) * 1.08, 0, sin(a) * 1.08 }, 0.012, 0.012, 3, { 0.8, 0.95, 1.0 }, 1) end
  return g:mesh()
end
function W.kit(sets, low)
  if not sets.cpcKit3 then
    local ok, k = pcall(function() return { drone = drone(low), ship = ship(low), net = net(low), pod = pod(low), crystal = crystal(low), launcher = launcher(low), ring = ring(low) } end)
    if ok and W.CUT9 then -- cpcmod1: the kit's launcher and carrier (LOD models on the low preset); any missing part -> the code-built one above
      local l = low and "_lod" or ""
      local okK, eK = pcall(function()
        local b, gl = mesh9("lib_netlauncher" .. l .. "_cpw9"), mesh9("lib_netlauncher" .. l .. "_glow_cpw9", 1)
        if b and gl then k.launcher = { body = b, glow = gl } end
        local h, t, g2 = mesh9("lib_carrier" .. l .. "_cpw9"), mesh9("lib_carrier" .. l .. "_trim_cpw9"), mesh9("lib_carrier" .. l .. "_glow_cpw9", 1)
        if h and t and g2 then k.ship = { hull = h, trim = t, glow = g2 } end
      end)
      if not okK then W.err = tostring(eK) end
    end
    sets.cpcKit3 = sets.cpcKit3 or (ok and k or {}) -- cpcmod1: (a shot may have built it while a spread build was paused)
    if not ok then W.err = tostring(k) end
  end
  return sets.cpcKit3
end
function W.stepLoads(on) require("src.colosseum.plus.intro.CpiGlb").onStep = on and function() if W._co then W.tick() end end or nil end -- cpcmod1: model files give the frame back too while a spread build runs
W.parts = { drone = drone, ship = ship, net = net, pod = pod, crystal = crystal, launcher = launcher, ring = ring }
-- cpwreck4: THE AERIE II (the hunters' carrier) look, exported for CPLUS-AERIE2-1 (the ship as a playable place): build it with
-- W.parts.ship(low) -> { hull, trim, glow } (unit = 1, front = -z, radius 44, deck top ~ y 30, bay ring at y -12 / r 10); the
-- montage draws it at scale 1.2 (b.shipScale), turned 0.3 rad, with the glow pulsing 0.85-1.0. Palette = W.C.
W.SHIP = { radius = 44, deckY = 30, bayY = -12, bayR = 10, scale = 1.2, yaw = 0.3, front = { 0, 0, -1 }, palette = C, build = ship }

return W
