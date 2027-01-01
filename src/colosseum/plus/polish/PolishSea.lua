-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 3: the HARBOURS' SEA as real water (COLOSSEUM_PLUS.md 17.19).
--
-- Driftwood Isle's and Saltwind Cove's sea was the disc's POOL water (plus/water/DiscWater) laid as a flat disc over
-- the relief's bed: a flat cyan plane that ended at the room's edge. A room's `ground.polish.sea` record draws it with
-- ROAD's open-sea surface instead (plus/water/SeaSurface: the disc's own ripple by reference, depth colour, swells,
-- sky reflection, shore foam, fog) over a depth map read from the room's own relief (polish/PolishRelief):
--
--   sea = {
--     water = { "<water obstacle id>", ... },   -- the circles that are sea (their obstacles stay: SURF, encounters)
--     skirt = { { x0, z0, x1, z1 } }?,          -- open water beyond the room's edges (world rectangles)
--     level = y?,                               -- the surface (default 0.2)
--     bed = u?,                                 -- the depth past the shelves (default 40)
--     far = u?,                                 -- polish4: the field's far plane while this room is up (the road's
--                                               -- 16,000: the sea runs on to the horizon instead of ending in a
--                                               -- hard rectangle at the town's 3,000 u far plane / the skirt's end)
--     light = { sky, low, amb, sun = { dx, dy, dz, r, g, b }, fog = { start, stop, r, g, b }? }?,
--                                               -- polish4: a room's own light for the surface (a cave's tide pools:
--                                               -- no daylight sky in them); default the road's clock light
--     depthK = k?,                              -- polish4: the depth the surface SHOWS = k x the relief's (a shallow
--                                               -- tide pool reads clear at its rim and dark and murky in its middle)
--   }
--
-- The water obstacles' own flat discs are hidden while this surface draws (shown again if it cannot). Collision,
-- SURF and the encounters are the obstacles' - this module only draws. Pure helpers (`cells`, `grid`) for the tests.

local M = {}
M.stats = { builds = 0, draws = 0, cells = 0, failed = 0, why = nil }
M.OFF = false
M.CELL = 16      -- u: the surface grid inside the room
M.SKIRT = 4000   -- u: the default skirt reach
M.FAR = 16000    -- polish4: the road's far plane (road/RoadPatch), used when a sea record asks for `far = true`
-- polish4: the skirt's quad breaks - fine near the room (the ripple and the swells), ever coarser out to the horizon
M.BREAKS = { 0, 256, 512, 1024, 1536, 2048, 3072, 4096, 6144, 8192, 12288, 16384, 20480, 26000 }
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

local function circlesOf(room, ids)
  local out = {}
  local want = {}
  for _, id in ipairs(ids or {}) do want[id] = true end
  for _, o in ipairs(room and room.obstacles or {}) do
    if o.kind == "water" and want[o.id] then out[#out + 1] = { x = o.x or 0, z = o.z or 0, r = o.r or 24, id = o.id } end
  end
  return out
end
M.circlesOf = circlesOf

-- the surface's cells inside the room (pure): { { x0, z0, x1, z1 } } where a circle reaches
function M.cells(def, circles, cell)
  cell = cell or M.CELL
  local out = {}
  for _, c in ipairs(circles) do
    local x0, x1 = max(def.x0, c.x - c.r - cell), min(def.x1, c.x + c.r + cell)
    local z0, z1 = max(def.z0, c.z - c.r - cell), min(def.z1, c.z + c.r + cell)
    local i0, j0 = floor(x0 / cell), floor(z0 / cell)
    local i1, j1 = floor((x1 - 1e-6) / cell), floor((z1 - 1e-6) / cell)
    for j = j0, j1 do
      for i = i0, i1 do
        local ax, az, bx, bz = max(def.x0, i * cell), max(def.z0, j * cell), min(def.x1, (i + 1) * cell), min(def.z1, (j + 1) * cell)
        local cx, cz = (ax + bx) / 2, (az + bz) / 2
        if bx > ax and bz > az and (cx - c.x) ^ 2 + (cz - c.z) ^ 2 <= (c.r + cell * 0.75) ^ 2 then
          local key = i .. ":" .. j
          if not out[key] then out[key] = true; out[#out + 1] = { ax, az, bx, bz } end
        end
      end
    end
  end
  return out
end

-- the depth grid (pure): water depth under `level` from heightFn(x, z) inside the room, `bed` outside it
function M.grid(def, level, bed, heightFn, dt, pad, outFn)
  dt, pad = dt or 16, pad or 256
  local x0, z0 = def.x0 - pad, def.z0 - pad
  local w, h = floor((def.x1 - def.x0 + 2 * pad) / dt) + 1, floor((def.z1 - def.z0 + 2 * pad) / dt) + 1
  local data = {}
  for j = 0, h - 1 do
    local z = z0 + j * dt
    for i = 0, w - 1 do
      local x = x0 + i * dt
      local d = outFn and outFn(x, z) or bed
      if x >= def.x0 and x <= def.x1 and z >= def.z0 and z <= def.z1 and heightFn then d = max(0, level - heightFn(x, z)) end
      data[j * w + i + 1] = d
    end
  end
  return { x0 = x0, z0 = z0, dt = dt, w = w, h = h, data = data, bed = bed }
end

-- polish4 (pure): the breaks of a skirt rectangle's span [a0, a1] for a room spanning [c0, c1] on that axis
function M.breaks(a0, a1, c0, c1)
  local set, out = {}, {}
  local function add(v) if v >= a0 - 1e-6 and v <= a1 + 1e-6 then v = max(a0, min(a1, v)); local k = floor(v * 8 + 0.5); if not set[k] then set[k] = true; out[#out + 1] = v end end end
  add(a0); add(a1)
  for _, d in ipairs(M.BREAKS) do add(c0 - d); add(c1 + d) end
  table.sort(out)
  return out
end

-- polish4 (pure): a sea record's own light (`light`) in road/RoadPatch's light-set shape, or nil
function M.roomLight(L)
  if type(L) ~= "table" or not (L.sky and L.low and L.amb and L.sun) then return nil end
  local fog = L.fog and { L.fog[1], L.fog[2], L.fog[3], L.fog[4], L.fog[5] } or nil
  return { sky = L.sky, low = L.low, fog = fog, lights = { amb = L.amb, inf = { L.sun } } }
end

-- build on room entry (hm/HmGround.enter, one "-- polish3" line) -> the draw object or nil, why
function M.build(f, def, room)
  if M.OFF then return nil, "off" end
  local P = def and def.polish and def.polish.sea
  if type(P) ~= "table" then return nil, "no sea" end
  if not (love and love.graphics) then return nil, "no graphics" end
  local SS = require("src.colosseum.plus.water.SeaSurface")
  if not (SS.depthImage and SS.drawWith) then M.stats.why = "SeaSurface hooks missing"; return nil, M.stats.why end
  local level, bed = P.level or 0.2, P.bed or 40
  local circles = circlesOf(room, P.water)
  local R = def._relief
  local PR = require("src.colosseum.plus.polish.PolishRelief")
  -- the relief's bed only inside the sea circles: elsewhere (past the room's edge, inland) the water is deep and opaque,
  -- so no shallow, see-through band shows the void past the room's edge
  local function inSea(x, z) for _, c in ipairs(circles) do if (x - c.x) ^ 2 + (z - c.z) ^ 2 <= (c.r + 8) ^ 2 then return true end end return false end
  -- offshore the water deepens away from the shore (the relief's bed is a shallow shelf): bed depth ~200 u out, so the room's
  -- sea meets the skirt's deep water with no colour step at the room's edge
  local function offshore(x, z)
    local best = 0
    for _, c in ipairs(circles) do local din = c.r - math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2); if din > best then best = din end end
    return max(0, best - 70) * 0.3
  end
  local dk = P.depthK or 1
  local hf = function(x, z)
    if R and inSea(x, z) then local h = min(PR.floorH(R, x, z), level - offshore(x, z)); return level - (level - h) * (h < level and dk or 1) end
    return level - bed
  end
  -- past the room's edge: a shelf round the land that deepens outward (no straight colour step along the edge)
  -- polish4: ... but only where the room's edge is LAND - where the room's own sea runs to its edge (Driftwood's north,
  -- Saltwind's bay) the water past the edge carries on at the edge's depth (the shelf there read as a pale shallow
  -- band all round the room: the "hard rectangle" at the top of the view)
  local function edgeDepth(x, z)
    local cx, cz = max(def.x0, min(def.x1, x)), max(def.z0, min(def.z1, z))
    if not R then return 0 end
    local h = inSea(cx, cz) and hf(cx, cz) or PR.floorH(R, cx, cz)
    return max(0, level - h)
  end
  local function outFn(x, z)
    local dx = max(0, def.x0 - x, x - def.x1)
    local dz = max(0, def.z0 - z, z - def.z1)
    return min(64, max(edgeDepth(x, z), min(bed, (P.shelf or 8) + sqrt(dx * dx + dz * dz) * 0.22)))
  end
  local grid = M.grid(def, level, bed, hf, P.dt or 16, P.pad or 256, outFn) -- polish4: `dt` / `pad` (a wider depth map)
  -- the vertices: the room's sea cells + the skirt rectangles
  local v = {}
  local y = level
  local function quad(ax, az, bx, bz)
    v[#v + 1] = { ax, y, az }; v[#v + 1] = { ax, y, bz }; v[#v + 1] = { bx, y, az }
    v[#v + 1] = { bx, y, az }; v[#v + 1] = { ax, y, bz }; v[#v + 1] = { bx, y, bz }
  end
  local cells = M.cells(def, circles)
  for _, c in ipairs(cells) do quad(c[1], c[2], c[3], c[4]) end
  for _, s in ipairs(P.skirt or {}) do
    -- big rectangles: split into quads, fine near the room and coarser toward the horizon (polish4: was 512 u
    -- everywhere, which a horizon-wide skirt cannot afford)
    local x0, z0, x1, z1 = s[1], s[2], s[3], s[4]
    local xs, zs = M.breaks(x0, x1, def.x0, def.x1), M.breaks(z0, z1, def.z0, def.z1)
    for j = 1, #zs - 1 do for i = 1, #xs - 1 do quad(xs[i], zs[j], xs[i + 1], zs[j + 1]) end end
  end
  if #v == 0 then return nil, "no water cells" end
  local okM, mesh = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 } }, v, "triangles", "static")
  if not okM then M.stats.failed = M.stats.failed + 1; M.stats.why = tostring(mesh); return nil, M.stats.why end
  local obj = { mesh = mesh, grid = grid, f = f, t = 0, aff = { 1, 0, 0, 0, 1, 0 }, low = require("src.colosseum.plus.road.RoadVista").low(), --[[ ocean1: was false on phones too ]] roomDef = def }
  local okD, img = pcall(SS.depthImage, grid)
  if not okD then pcall(mesh.release, mesh); M.stats.failed = M.stats.failed + 1; M.stats.why = tostring(img); return nil, M.stats.why end
  obj.depth = img
  -- the disc's ripple (Phenac's pool material, by reference): a one-quad DiscWater build whose material animation runs
  if SS.ripple then pcall(SS.ripple, obj, f) else -- road8: the ripple remembers its TexCache (rebuilt after a room load: the Saltwind crash)
  local DW = require("src.colosseum.plus.water.DiscWater")
  local okR, cm = pcall(DW.build, f, { { verts = DW.discVerts(8, 0, DW.SPECS.pool.tile, nil, 4), water = "pool" } })
  if okR and cm then obj.rip = cm; obj.ripTile = DW.SPECS.pool.tile end
  end -- road8
  obj.ids = {}
  for _, c in ipairs(circles) do obj.ids[c.id] = true end
  obj.light = M.roomLight(P.light) -- polish4: a cave's pools in the cave's own light
  -- polish4: the sea runs to the horizon - the field's far plane as the road's (HmGround.enter set 3,000 just before)
  if P.far and f then f.far = max(f.far or 0, P.far == true and M.FAR or P.far) end
  M.stats.builds = M.stats.builds + 1
  M.stats.cells = #cells
  M.stats.why = nil
  return obj
end

-- the light: the road's clock light (sky, fog, sun) - the town rooms share the road's day
local function lightNow()
  local okR, RP = pcall(require, "src.colosseum.plus.road.RoadPatch")
  if not (okR and RP and RP.lightAt) then return nil end
  local okC, m = pcall(function() return RP.clockMinutes and RP.clockMinutes() or 720 end)
  local okL, l = pcall(RP.lightAt, okC and m or 720)
  return okL and l or nil
end

-- the water obstacles' flat discs: hidden while this surface draws
local function hideDiscs(obj, hide)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if not (st and st.f == obj.f) then return end
  for _, o in ipairs(st.list or {}) do
    if o.kind == "water" and o.def and obj.ids[o.def.id] and o.actor then o.actor.hidden = hide or nil end
  end
end

-- draw (hm/HmGround.draw3d, one "-- polish3" line, before the shore foam)
function M.draw(obj, vp)
  if M.OFF or not obj or not obj.mesh then if obj then hideDiscs(obj, false) end; return 0 end
  local SS = require("src.colosseum.plus.water.SeaSurface")
  local light = obj.light or lightNow() -- polish4: a room's own light (a cave) before the road's clock light
  local ok, n = pcall(SS.drawWith, obj, vp, light)
  if ok and (n or 0) > 0 then hideDiscs(obj, true); M.stats.draws = M.stats.draws + 1; return n end
  hideDiscs(obj, false)
  M.stats.why = ok and "draw skipped" or tostring(n)
  return 0
end

function M.release(obj)
  if not obj then return end
  pcall(hideDiscs, obj, false)
  pcall(require("src.colosseum.plus.water.SeaSurface").release, obj)
end

return M
