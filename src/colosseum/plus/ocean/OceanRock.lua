-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 1: the SCULPTED ROCK of the organic rooms (plus/ocean/OceanShape's face runs). Every run is
-- drawn with LIGHT r3's shell builder (plus/light/LightCave.shellVerts, a pure function: the face's bulges, foot curl
-- and overhang), so the trenches, the cave and the crater's terraces share the Relic Hollow's sculpted look; the pictures
-- are disc atlas rectangles by reference (hm/HmDress records named in the room's `ocean.shape.face` / `ledge`).
--   * a TALL run (rock on the north / east / west of the walk): face.h high, leaning in (`over`), strata tint, drips;
--   * a LOW run (rock between the north camera and Wes): face.low (a lip of rock, its crown the rock's top);
--   * a LEDGE run (between floor tiers): from the lower floor to the tier, no overhang, its own amp / picture;
--   * `ocean.boulders = { { x, z, r, h } }`: rocks at the walls' feet (legends/LegendLook.rockMesh).
--   * kyogre2: `face.strata = { period, amp, seam?, warm?, cool?, wave?, base? }` - LAYERED STRATA on the tall faces (the
--     crater city's walls): horizontal bands of warmer / cooler rock every `period` u, a thin dark seam between them,
--     the bands waving gently along the wall (a pure colour pass over the face's vertices: M.strata).
-- Appended to the room's dressed parts through LegendLook.extend (wrapped once from install(); no shared file edited).

local Shape = require("src.colosseum.plus.ocean.OceanShape")

local M = {}
M.stats = { builds = 0, runs = 0, verts = 0, ms = 0 }
M.VISTA_CLIP = true -- cpsalv6: a SalvVista room's rock caps never run out past its box on a flank side (false = SALVAGE-5's look)

local function copy(t) local o = {}; for k, v in pairs(t or {}) do o[k] = v end; return o end

-- the floor tier next to (x, z): the highest walk tier within one cell (rock has none) - the foot of an outer face
local function footOf(grid)
  return function(x, z)
    if not grid then return 0 end
    local best
    local c = grid.c
    for dx = -1, 1 do
      for dz = -1, 1 do
        local h = Shape.tierAt(grid, x + dx * c, z + dz * c)
        if h and (best == nil or h > best) then best = h end
      end
    end
    return best or 0
  end
end
M.footOf = footOf

-- kyogre2: the strata factor (r, g, b multipliers) at a point of a tall face - pure (the tests read the bands)
function M.strataAt(st, x, y, z)
  local P = st.period or 26
  local wave = (st.wave or 6) * math.sin(x * 0.021 + z * 0.017) + (st.wave or 6) * 0.5 * math.sin(x * 0.053 - z * 0.041)
  local q = (y - (st.base or 0) + wave) / P
  local band = math.floor(q)
  local frac = q - band
  local warm, cool = st.warm or { 1.10, 1.02, 0.90 }, st.cool or { 0.88, 0.92, 0.98 }
  local pick = (band % 2 == 0) and warm or cool
  local a = st.amp or 1
  local seamW = st.seamW or 0.09
  local seam = (frac < seamW) and (1 - (st.seam or 0.42) * (1 - frac / seamW)) or 1
  local function k(i) return (1 + (pick[i] - 1) * a) * seam end
  return k(1), k(2), k(3)
end
-- apply to a flat face vertex list (12 floats per vertex: x, y, z, u, v, r, g, b, a, nx, ny, nz)
function M.strata(fv, st)
  if not (st and fv) then return fv end
  for i = 1, #fv, 12 do
    local kr, kg, kb = M.strataAt(st, fv[i], fv[i + 1], fv[i + 2])
    fv[i + 5] = math.min(255, math.floor(fv[i + 5] * kr)); fv[i + 6] = math.min(255, math.floor(fv[i + 6] * kg)); fv[i + 7] = math.min(255, math.floor(fv[i + 7] * kb))
  end
  return fv
end

-- the shell record for one run (pure: the tests check heights / overhangs by kind)
function M.runShell(run, face, ledge, i)
  face = face or {}
  local sh = copy(face)
  sh.pts = run.pts
  sh.seed = (face.seed or 7) + i * 13
  if run.kind == "low" then
    sh.h = face.low or 14
    sh.over = 0
    sh.amp = (face.amp or 12) * 0.6
    sh.crown = face.lowCrown or 120
    sh.drips = 0
    sh.topDark = 0.35
  elseif run.kind == "ledge" then
    local lg = ledge or {}
    sh.h = math.max(4, (run.h or 30) - (run.base or 0)) + 2
    sh.over = 0
    sh.amp = lg.amp or 5
    sh.scale = lg.scale or 18
    sh.foot = 1
    sh.crown = 3
    sh.drips = 0
    sh.topDark = 0.15
    sh.tint = lg.tint or face.tint
    sh.tile = lg.tile or face.tile
  else
    sh.h = face.h or 160
    sh.over = face.over or 30
    sh.crown = face.crown or 70
  end
  return sh
end

-- a LOW run (rock between the camera and the walk) is not a wall seen from behind: a row of solid rocks along the run
-- (legends/LegendLook.rockMesh, seen from every side) and a ROCK CAP on the ground beyond it (the rock's top, so the
-- room's flat floor never shows where the rock is). Pure on the run (the tests count the rocks).
function M.lipRocks(run, face, seed)
  local out = {}
  local step = face.lipStep or 13
  local acc, n = 0, 0
  for k = 1, #run.pts - 1 do
    local a, b = run.pts[k], run.pts[k + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = math.sqrt(dx * dx + dz * dz)
    if l > 0 then
      local nx, nz = dz / l, -dx / l
      local t = (step - acc)
      while t <= l do
        n = n + 1
        local LC = require("src.colosseum.plus.light.LightCave")
        local hsh = LC.hash(n, 3, seed)
        local r = (face.lipR or 11) * (0.75 + 0.5 * LC.hash(n, 1, seed))
        local h = (face.low or 14) * (0.8 + 0.7 * LC.hash(n, 2, seed))
        out[#out + 1] = { a[1] + dx / l * t + nx * (r * 0.5 + 2), a[2] + dz / l * t + nz * (r * 0.5 + 2), r, h, seed = n * 7 + seed, j = hsh }
        t = t + step
      end
      acc = (acc + l) % step
    end
  end
  return out
end
-- cpsalv6 (SALVAGE-6 item 2, THE SKYFALL CLIMB's vista edges): a room open to a view past its box (plus/salv/SalvVista) - the
-- caps' 260 u strips ran out past the box over the falling flank as flat brown slabs (r1 v6_cl_cam_*corner: shards / a sheet
-- over the drop). -> the reach along the sample's outward direction (sm[3], sm[4]) clamped to the box edge (0 outside it);
-- capVerts drops a sample's cap whenever this clamps it (the strip would run out to the open side).
function M.boxReach(sm, reach, box) -- cpsalv6
  local x, z, nx, nz = sm[1], sm[2], sm[3] or 0, sm[4] or 0
  if x < box[1] or x > box[3] or z < box[2] or z > box[4] then return 0 end
  local t = reach
  if nx > 1e-6 then t = math.min(t, (box[3] - x) / nx) elseif nx < -1e-6 then t = math.min(t, (box[1] - x) / nx) end
  if nz > 1e-6 then t = math.min(t, (box[4] - z) / nz) elseif nz < -1e-6 then t = math.min(t, (box[2] - z) / nz) end
  return math.max(0, t)
end
-- the cap: a strip of ground from the run outward (depth u), at y, its texture the rock's
function M.capVerts(run, rect, depth, y, tile, dark, grid, box) -- cpsalv6: box = { x0, z0, x1, z1 } the cap stays inside (nil = as before)
  local v = {}
  local LC = require("src.colosseum.plus.light.LightCave")
  local S = LC.sample(run.pts, 8)
  if #S < 2 then return v end
  pcall(function() require("src.colosseum.plus.polish.FoldB").limit(S, depth, grid, Shape.walkable) end) -- polishB r2: no fold, no rock over another bay's floor (polish/FoldB)
  if box then for _, sm in ipairs(S) do local r0 = sm.reach or depth; sm.reach = (M.boxReach(sm, r0, box) < r0 - 0.5) and 0 or r0 end end -- cpsalv6: a cap that would reach the open side is left out (r4 climb6: clamped strips still stood as planks over the drop past the summit; with none the cliff edge meets the view)
  local rows = { 0, 0.12, 0.35, 0.7, 1.0 }
  local function put(p, u, vv, c, nrm)
    v[#v + 1] = p[1]; v[#v + 1] = p[2]; v[#v + 1] = p[3]; v[#v + 1] = u; v[#v + 1] = vv
    v[#v + 1] = c; v[#v + 1] = c; v[#v + 1] = math.min(255, c + 8); v[#v + 1] = 255
    v[#v + 1] = nrm[1]; v[#v + 1] = nrm[2]; v[#v + 1] = nrm[3]
  end
  local up = { 0, 1, 0 }
  -- zfight1: each sample's fan sits a step apart in height (0 .. 1 u at the far edge in 61 steps, 0 at the rim): where a bend folds the
  -- 260 u strips over each other the folds no longer lie in one plane (they flickered: Hollowmere's, the lighthouse's caps)
  -- grasslip1: a run that climbs from ledge to ledge: every sample's strip at ITS OWN ledge's height (the whole run lay at its first
  -- point's: broad slabs hung in the air over the lower ledges)
  if type(y) == "function" then for _, sm in ipairs(S) do sm.y = y(sm[1], sm[2]) end; y = 0 end
  local function pt(sm, t, k) return { sm[1] + sm[3] * (sm.reach or depth) * t, (sm.y or y) + (LC.vnoise(sm[1] / 30, sm[2] / 30, 5) - 0.5) * 3 * t + (require("src.colosseum.plus.zfight.ZGeom").OFF and 0 or (((k or 0) * 37) % 61) * 0.016 * t), sm[2] + sm[4] * (sm.reach or depth) * t } end -- (polishB r2: sm.reach)
  local function uv(p) return LC.uvOf(rect, p[1] / (tile or 60), p[3] / (tile or 60)) end
  -- zfight1: a bend folds the strips over each other - a quad whose triangles turn the other way round (seen from above)
  -- than the run's own lies UNDER another piece of the cap (they flickered: the lq05 grotto's caps); it is left out
  local function wind(p, q, w) return (q[1] - p[1]) * (w[3] - p[3]) - (q[3] - p[3]) * (w[1] - p[1]) end
  local dom = 0
  if not require("src.colosseum.plus.zfight.ZGeom").OFF then
    for i = 1, #S - 1 do for r = 1, #rows - 1 do
      local a, b, c = pt(S[i], rows[r], i), pt(S[i + 1], rows[r], i + 1), pt(S[i + 1], rows[r + 1], i + 1)
      local w = wind(a, b, c); dom = dom + (w > 0 and 1 or (w < 0 and -1 or 0))
    end end
  end
  for i = 1, #S - 1 do
    for r = 1, #rows - 1 do
      local a, b = pt(S[i], rows[r], i), pt(S[i + 1], rows[r], i + 1)
      local c, d = pt(S[i + 1], rows[r + 1], i + 1), pt(S[i], rows[r + 1], i)
      local open = dom ~= 0 and (wind(a, b, c) * dom <= 0 or wind(a, c, d) * dom <= 0) -- zfight1: a folded quad
      if box and (S[i].reach == 0 or S[i + 1].reach == 0) then open = true end -- cpsalv6: no wedge from a dropped sample
      if grid then
        for _, q in ipairs({ a, b, c, d }) do if Shape.walkable(grid, q[1] + S[i][3] * 3, q[3] + S[i][4] * 3) then open = true end end
      end
      if not open then
      local ca, cc = math.floor((dark or 120) * (1 - 0.35 * rows[r])), math.floor((dark or 120) * (1 - 0.35 * rows[r + 1]))
      local ua, va = uv(a); local ub, vb = uv(b); local uc, vc = uv(c); local ud, vd = uv(d)
      put(a, ua, va, ca, up); put(b, ub, vb, ca, up); put(c, uc, vc, cc, up)
      put(a, ua, va, ca, up); put(c, uc, vc, cc, up); put(d, ud, vd, cc, up)
      end
    end
  end
  return v
end

-- kyogre16: ROCK TIERS - `ledge.byTier = { { min = u, tex, crown?, amp?, scale?, tint?, strata?, wet? }, ... }` (the first
-- whose `min` the tier's height reaches): a tier that tall is a CLIFF, not a sand step - its ledge drawn in rock (its own
-- picture, bulges and strata), WEATHERED (`wet = { h, k, top, topK }`: dark wet rock up to h u over the water, paler
-- rock in the top `top` u) and its smooth top in `crown` (turf / bare rock) instead of the floor's sand
function M.tierLook(ledge, h)
  for _, bt in ipairs((ledge and ledge.byTier) or {}) do if (h or 0) >= (bt.min or 0) then return bt end end
end
function M.weather(fv, base, top, w)
  if not (fv and w) then return fv end
  local wh, wk = w.h or 6, w.k or 0.5
  local th, tk = w.top or 6, w.topK or 1.18
  for i = 1, #fv, 12 do
    local y = fv[i + 1]
    local k = 1
    if y < base + wh then local t = math.max(0, (y - base) / wh); k = wk + (1 - wk) * t * t
    elseif y > top - th then k = 1 + (tk - 1) * math.min(1, (y - (top - th)) / th) end
    fv[i + 5] = math.min(255, math.floor(fv[i + 5] * k)); fv[i + 6] = math.min(255, math.floor(fv[i + 6] * k * (y < base + wh and 1.02 or 1)))
    fv[i + 7] = math.min(255, math.floor(fv[i + 7] * k * (y < base + wh and 1.05 or 1)))
  end
  return fv
end

-- water2: every low step's stretches at the water drawn as a slope (ocean/ShoreLip1); -> the faces that are left for the rock.
-- oc._lipIn = how far out of the land's edge the waterline lies (the lake's shader starts its shallows there)
function M.shoreSlopes(pr, def, res, faces, parts)
  local SL = require("src.colosseum.plus.ocean.ShoreLip1")
  local oc = pr.ocean
  local fl = def.dress and def.dress.floor
  local FS = res(fl)
  if not FS or not faces then return faces end
  -- (a paved shore - Hollowmere - keeps its stone lip and the water its outline right up to it: only the lip itself is lower and wet, M.extend)
  if not (oc.shape and oc.shape.smoothTops) then oc._lipIn = oc.lake and oc._grid and 0.01 or nil; oc._stoneLip = oc._lipIn ~= nil; return faces end
  local wet = SL.wetFn(pr)
  local _, hi, mid = SL.levels(oc)
  local smooth = oc.shape and oc.shape.smoothTops
  local out, v, sum, len = {}, {}, 0, 0
  for _, run in ipairs(faces) do
    local h, base = run.h or 0, run.base or 0
    if run.kind == "ledge" and h - base <= SL.RISE and h > mid and not (M.tierLook(oc.shape and oc.shape.ledge, h)) then
      -- (the drawn edge lies up to two cells off the lake's outline; and a low step just behind the shore is sand too, not a dark band)
      for _, s in ipairs(SL.split(run.pts, wet, h - base <= 4.5 and smooth and { 9, 18, 30, 46 } or { 9, 18 })) do
        if s.wet and #s.pts >= 3 then
          local pad = smooth and 0 or 4 -- (a stepped floor's corners stand up to half a cell past its smoothed line)
          local q = SL.verts(s.pts, { h = h, base = base, hi = hi, rect = FS.rect, tile = fl.tile or 48, pad = pad, inner = smooth and 3 or 7, stone = not smooth, y = smooth and h - 0.12 or h + 0.05 })
          for k = 1, #q do v[#v + 1] = q[k] end
          sum, len = sum + SL.waterAt(h, base, mid, pad, not smooth) * #s.pts, len + #s.pts
        elseif #s.pts >= 2 then local r = copy(run); r.pts = s.pts; out[#out + 1] = r end
      end
    else out[#out + 1] = run end
  end
  if #v > 0 then parts[#parts + 1] = { verts = v, tex = FS.tex, surface = "ocean_shore" }; oc._lipIn = sum / len end
  return out
end

function M.extend(f, def, parts)
  local pr = f and f.rec and f.rec.plusRoom
  local oc = pr and pr.ocean
  if type(oc) ~= "table" or type(parts) ~= "table" then return parts end
  if not oc._faces and oc.shape then pcall(Shape.build, pr) end
  local faces = oc._faces
  if not faces and not oc.boulders then return parts end
  local sv = M.VISTA_CLIP and type(pr.salvVista) == "table" and pr.salvVista -- cpsalv6: caps kept inside a vista room's box
  local capBox -- cpsalv6: only the sides the view falls away on (sv.sides; a side without a flank - the climb's mountain to
  if sv then   -- the north - keeps its caps out to 260 u, so nothing opens there)
    local on = {}; for _, s in ipairs(sv.sides or { "w", "e", "s", "n" }) do on[s] = true end
    local BIG = 1e9
    capBox = { on.w and (sv.x0 or -300) or -BIG, on.n and (sv.z0 or -300) or -BIG, on.e and (sv.x1 or 300) or BIG, on.s and (sv.z1 or 300) or BIG }
  end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local LC = require("src.colosseum.plus.light.LightCave")
  local LL = require("src.colosseum.plus.legends.LegendLook")
  local D = require("src.colosseum.plus.hm.HmDress")
  local sh = oc.shape or {}
  local face, ledge = sh.face or {}, sh.ledge or {}
  local function res(r) local s = r and D.resolve(f, r); return s end
  local wallS = res(face.tex) or res(def.dress and def.dress.wall)
  local crownS = res(face.crownTex) or wallS
  local ledgeS = res(ledge.tex) or wallS
  local foot = footOf(oc._grid)
  local nv = 0
  local SL = require("src.colosseum.plus.ocean.ShoreLip1") -- water2: low steps at the water are sand slopes
  oc._lipIn, oc._stoneLip = nil, nil
  if not SL.OFF and oc.lake then local okS, list = pcall(M.shoreSlopes, pr, def, res, faces, parts); if okS then faces = list else M.lastError = "shore: " .. tostring(list) end end
  -- grasslip1: a tall step's rock and its turf's rolled lip from the top's own outline (ground/TurfLip); its old runs are left out
  local TL = require("src.colosseum.plus.ground.TurfLip")
  local tallOf = TL.recOf(oc)
  local capY = function(x, z) return foot(x, z) + 0.6 end
  oc._lips = oc._tops and TL.room(oc, tallOf) or {}
  for i, run in ipairs(faces or {}) do
    local S = run.kind == "ledge" and ledgeS or wallS
    if TL.ON and oc._tops and run.kind == "ledge" and (run.h or 0) - (run.base or 0) > TL.DROP and tallOf(run.h or 0, 1) then goto nextFace end
    if S and #run.pts >= 2 and run.kind == "low" and face.noLip then
      -- kyogre2: a built room (the dome): no boulders / rock cap on the camera's side - the floor simply ends at its rim
    elseif S and #run.pts >= 2 and run.kind == "low" then
      local okL, err = pcall(function()
        LL.bindGround(f)
        local v = {}
        for _, rk in ipairs(M.lipRocks(run, face, (face.seed or 7) + i * 13)) do
          for _, q in ipairs(LL.rockMesh({ rk[1], rk[2], rk[3], rk[4], y = foot(rk[1], rk[2]) - 1 }, S.rect, rk.seed)) do v[#v + 1] = q end
        end
        if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "ocean_lip" }; nv = nv + #v / 12 end
        local cap = M.capVerts(run, (crownS or S).rect, face.capDepth or 260, TL.ON and capY or foot(run.pts[1][1], run.pts[1][2]) + 0.6, face.capTile or 60, face.capDark, oc._grid, capBox) -- cpsalv6: capBox
        if #cap > 0 then parts[#parts + 1] = { verts = cap, tex = (crownS or S).tex, surface = "ocean_cap" } end
      end)
      if not okL then M.lastError = tostring(err) end
    elseif S and #run.pts >= 2 then
      local bt = run.kind == "ledge" and M.tierLook(ledge, run.h) or nil -- kyogre16: a cliff tier in rock
      local lg = ledge
      if bt then
        lg = {}; for k2, v2 in pairs(ledge) do lg[k2] = v2 end; for k2, v2 in pairs(bt) do lg[k2] = v2 end
        S = res(bt.tex) or S
      end
      local rec = M.runShell(run, face, lg, i)
      local base = run.kind == "ledge" and (run.base or 0) or nil
      -- kyogre16: a rock tier's face stops just under its turf (a ledge rises 2 u over its tier: with a cliff's bulges that
      -- lip wandered across the crown as dark streaks, by eye r16) and its crown lip reaches over the bulges
      if bt then rec.h = math.max(4, (run.h or 30) - (run.base or 0)) - 0.35; rec.crown = bt.lip or 6
      elseif base and oc._stoneLip and (run.h or 0) - base <= SL.RISE and not SL.OFF then rec.h = math.max(1, (run.h or 30) - base) + 0.7; rec.crown = 2 -- water2: (it stood 2 u proud: a brown rim going up onto the land)
      elseif base and sh.smoothTops and not SL.OFF then rec.h = math.max(0.5, (run.h or 30) - (run.base or 0)) - 0.1; rec.flush = TL.ON and (run.h or 0) - base > 4.5 and S.tex ~= (res(def.dress and def.dress.floor) or {}).tex; --[[ (a sand step keeps its soft slope) ]] if (run.h or 0) - base <= 4.5 then rec.topDark, rec.amp = 0, 1.5 end end -- water2: a step ends under its smooth top (2 u over it: a black line round every pool and terrace)
      local gyf = base and function() return base end or foot
      local okV, fv, cv = pcall(LC.shellVerts, rec, S.rect, crownS and crownS.rect, gyf, nil)
      if okV then
        if face.strata and run.kind ~= "ledge" then M.strata(fv, face.strata) elseif lg.strata and run.kind == "ledge" then M.strata(fv, lg.strata) end -- kyogre2
        if oc._stoneLip and run.kind == "ledge" and not bt and base and base < 1 and (run.h or 0) <= SL.RISE and not SL.OFF then M.weather(fv, base, run.h or 0, { h = 3.4, k = 0.5, top = 0.6, topK = 1.06 }) end -- water2: dark and wet at the water
        if bt and bt.wet then M.weather(fv, base or 0, run.h or 0, bt.wet); M.stats.rockTiers = (M.stats.rockTiers or 0) + 1 end -- kyogre16
        if #fv > 0 then parts[#parts + 1] = { verts = fv, tex = S.tex, surface = "ocean_rock" }; nv = nv + #fv / 12 end
        if #cv > 0 and run.kind ~= "ledge" then parts[#parts + 1] = { verts = cv, tex = (crownS or S).tex, surface = "ocean_rock_top" } end
        if run.kind ~= "ledge" then
          local cap = M.capVerts(run, (crownS or S).rect, face.capDepth or 260, TL.ON and capY or foot(run.pts[1][1], run.pts[1][2]) + 0.6, face.capTile or 60, face.capDark or 70, oc._grid, capBox) -- cpsalv6: capBox
          if #cap > 0 then parts[#parts + 1] = { verts = cap, tex = (crownS or S).tex, surface = "ocean_cap" } end
        end
      else
        M.lastError = tostring(fv)
      end
    end
    ::nextFace::
  end
  do -- grasslip1
    local byTex = {}
    for _, L in ipairs(oc._lips) do
      local S = res(L.rec.tex) or ledgeS
      if S then
        local fv = TL.rock({}, L.run, L.tp.h, L.rec, S.rect)
        if L.rec.strata then M.strata(fv, L.rec.strata) end
        if L.rec.bt and L.rec.bt.wet then local lo = math.huge; for _, q in ipairs(L.run) do lo = math.min(lo, q.base) end; M.weather(fv, lo, L.tp.h, L.rec.bt.wet); M.stats.rockTiers = (M.stats.rockTiers or 0) + 1 end
        local p = byTex[S.tex]
        if not p then p = { verts = {}, tex = S.tex, surface = "ocean_rock", tall = true }; byTex[S.tex] = p; parts[#parts + 1] = p end
        local pv = p.verts; for k = 1, #fv do pv[#pv + 1] = fv[k] end
        nv = nv + #fv / 12
      end
    end
  end
  if not sh.openEdge then pcall(function() local RS = crownS or wallS; local fv = RS and require("src.colosseum.plus.polish.RockFillB").verts(oc._grid, RS.rect, face.capTile or 60, face.capDark or 70); if fv and #fv > 0 then parts[#parts + 1] = { verts = fv, tex = RS.tex, surface = "ocean_fill" } end end) end -- polishB r2: rock fill under the caps (the floor showed between their strips as shards; polish/RockFillB)
  -- kyogre9: the tiers' smooth tops (OceanShape smoothTops): each outline filled with the floor's own picture
  if oc._tops and #oc._tops > 0 then
    local fl = def.dress and def.dress.floor
    local FS = res(fl)
    if FS then
      local okT, err = pcall(function()
        local v = {}
        local tile = (fl and fl.tile) or 48
        local extra = {} -- kyogre16: the cliff tiers' crowns, each picture its own part { S, tile, verts }
        for ti, tp in ipairs(oc._tops) do
          local P = tp.pts
          local y = tp.h + 0.05 + ti * 0.002
          local TS, ttile, tv = FS, tile, v
          local bt = M.tierLook(ledge, tp.h)
          if bt and bt.crown then
            local CS = res(bt.crown)
            if CS then
              local key = CS.tex
              extra[key] = extra[key] or { S = CS, v = {} }
              TS, ttile, tv = CS, bt.crown.tile or tile, extra[key].v
            end
          end
          local function put(q)
            local u, vv = LC.uvOf(TS.rect, q[1] / ttile, q[2] / ttile)
            local n = LC.vnoise(q[1] / 50, q[2] / 50, 3)
            local c = math.floor(222 + n * 18)
            tv[#tv + 1] = q[1]; tv[#tv + 1] = y; tv[#tv + 1] = q[2]; tv[#tv + 1] = u; tv[#tv + 1] = vv
            tv[#tv + 1] = c; tv[#tv + 1] = c; tv[#tv + 1] = c; tv[#tv + 1] = 255
            tv[#tv + 1] = 0; tv[#tv + 1] = 1; tv[#tv + 1] = 0
          end
          -- each triangle cut to the picture's tiles (the atlas picture can't wrap: one tile per piece)
          local function clip(poly, axis, val, keepGreater)
            local out = {}
            local n = #poly
            for i = 1, n do
              local a, b = poly[i], poly[i % n + 1]
              local ina = keepGreater and a[axis] >= val or (not keepGreater and a[axis] <= val)
              local inb = keepGreater and b[axis] >= val or (not keepGreater and b[axis] <= val)
              if ina then out[#out + 1] = a end
              if ina ~= inb then
                local t = (val - a[axis]) / (b[axis] - a[axis])
                out[#out + 1] = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t }
              end
            end
            return out
          end
          for _, L in ipairs(oc._lips) do if L.ti == ti then TL.lip(L.run, y, tp.h, L.rec, function(a, b, c, d) -- grasslip1: the turf rolls over the edge
            for _, q in ipairs({ a, b, c, a, c, d }) do
              local u, vv = LC.uvOf(TS.rect, q[1] / ttile, q[3] / ttile)
              local k = (222 + LC.vnoise(q[1] / 50, q[3] / 50, 3) * 18) / 255
              for _, x in ipairs({ q[1], q[2], q[3], u, vv, math.floor(q[4] * k), math.floor(q[5] * k), math.floor(q[6] * k), 255, q[7], q[8], q[9] }) do tv[#tv + 1] = x end
            end
          end) end end
          for _, tri in ipairs(Shape.triangulate(P)) do
            local T = { P[tri[1]], P[tri[2]], P[tri[3]] }
            local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
            for _, q in ipairs(T) do x0, z0, x1, z1 = math.min(x0, q[1]), math.min(z0, q[2]), math.max(x1, q[1]), math.max(z1, q[2]) end
            for ci = math.floor(x0 / tile), math.floor(x1 / tile) do
              for cj = math.floor(z0 / tile), math.floor(z1 / tile) do
                local c = clip(clip(clip(clip(T, 1, ci * tile, true), 1, (ci + 1) * tile, false), 2, cj * tile, true), 2, (cj + 1) * tile, false)
                for k = 2, #c - 1 do put(c[1]); put(c[k]); put(c[k + 1]) end
              end
            end
          end
        end
        if #v > 0 then parts[#parts + 1] = { verts = v, tex = FS.tex, surface = "ocean_tops" } end
        -- kyogre16: under each crown, the tier's INTERIOR raster cells in the same picture (the smooth top's ear clipping
        -- leaves thin slivers on a concave outline - the cove's horseshoe - and the level boxes' rock showed through as
        -- dark streaks across the turf, by eye r16)
        local g = oc._grid
        if g and g.H then
          for _, bt in ipairs((ledge and ledge.byTier) or {}) do
            local CS = bt.crown and res(bt.crown)
            if CS then
              local ct = bt.crown.tile or tile
              local e = extra[CS.tex] or { S = CS, v = {} }; extra[CS.tex] = e
              local cv = e.v
              for i = 2, g.nx - 1 do
                for j = 2, g.nz - 1 do
                  local h = g.H[i] and g.H[i][j]
                  if h and h >= (bt.min or 0) and M.tierLook(ledge, h) == bt then
                    local inner = true
                    for di = -1, 1 do for dj = -1, 1 do local hh = g.H[i + di] and g.H[i + di][j + dj]; if hh ~= h then inner = false end end end
                    if inner then
                      local x0, z0 = g.x0 + (i - 1) * g.c, g.z0 + (j - 1) * g.c
                      local y = h + 0.02
                      local function put(x, z)
                        local u, vv = LC.uvOf(CS.rect, x / ct, z / ct)
                        if x - math.floor(x / ct) * ct < 1e-6 and x > x0 then u = select(1, LC.uvOf(CS.rect, (x - 1e-3) / ct, z / ct)) end
                        if z - math.floor(z / ct) * ct < 1e-6 and z > z0 then local _, v2 = LC.uvOf(CS.rect, x / ct, (z - 1e-3) / ct); vv = v2 end
                        local c = math.floor(214 + LC.vnoise(x / 50, z / 50, 3) * 18)
                        cv[#cv + 1] = x; cv[#cv + 1] = y; cv[#cv + 1] = z; cv[#cv + 1] = u; cv[#cv + 1] = vv
                        cv[#cv + 1] = c; cv[#cv + 1] = c; cv[#cv + 1] = c; cv[#cv + 1] = 255
                        cv[#cv + 1] = 0; cv[#cv + 1] = 1; cv[#cv + 1] = 0
                      end
                      local x1, z1 = x0 + g.c, z0 + g.c
                      put(x0, z0); put(x1, z0); put(x1, z1); put(x0, z0); put(x1, z1); put(x0, z1)
                    end
                  end
                end
              end
            end
          end
        end
        for _, e in pairs(extra) do if #e.v > 0 then parts[#parts + 1] = { verts = e.v, tex = e.S.tex, surface = "ocean_tops_rock" }; M.stats.rockTops = (M.stats.rockTops or 0) + #e.v / 12 end end -- kyogre16
        M.stats.tops = #v / 12
      end)
      if not okT then M.lastError = tostring(err) end
    end
  end
  if oc.boulders and wallS then
    local v = {}
    LL.bindGround(f)
    for n, b in ipairs(oc.boulders) do
      for _, q in ipairs(LL.rockMesh({ b[1], b[2], b[3] or 10, b[4] or 8, y = (b.y or foot(b[1], b[2])) - 1 }, wallS.rect, n * 11 + 5)) do v[#v + 1] = q end
    end
    if #v > 0 then parts[#parts + 1] = { verts = v, tex = wallS.tex, surface = "ocean_boulders" } end
  end
  do local okS, OS = pcall(require, "src.colosseum.plus.ocean.OceanSource"); if okS and oc.falls then local okP, p2 = pcall(OS.rockParts, oc, crownS or wallS, parts); if okP and p2 then parts = p2 elseif not okP then M.lastError = tostring(p2) end end end -- falls2: the source basins' rock
  M.stats.builds = M.stats.builds + 1
  M.stats.runs = #(faces or {})
  M.stats.verts = nv
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return parts
end

function M.install()
  local ok, LL = pcall(require, "src.colosseum.plus.legends.LegendLook")
  if not ok or LL._kyogre1 then return false end
  LL._kyogre1 = true
  local o = LL.extend
  LL.extend = function(f, def, parts)
    local out = o(f, def, parts)
    local okC, p2 = pcall(M.extend, f, def, out or parts)
    do local okS, OS = pcall(require, "src.colosseum.plus.ocean.OceanSource"); if okS then local okL, p3 = pcall(OS.lavaParts, f, def, (okC and p2) or out or parts); if okL and p3 then if okC then p2 = p3 else out = p3 end end end end -- falls2: the lava basins' rock
    if okC and p2 then return p2 end
    if not okC then M.lastError = tostring(p2) end
    return out
  end
  return true
end

return M
