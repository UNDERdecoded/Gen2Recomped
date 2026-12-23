-- polishwrap1: POLISH round 11's PART REF11 moved into the repo as the build-right "density" audit (doc 22).
-- POLISH round 11: PART REF11 = the MEASURED DENSITY of a room as the camera frames it, the same way for the disc's own areas
-- (the reference) and the + rooms (before / after). FIXTURE warps (Wes is placed on the spots; no walking claims).
-- Per spot and camera (def = the room's default framing in the desktop window, zoom = 0.85 / 330 in a 600x1300 portrait
-- window, set after the launcher), over the ground cells (6 u) that land inside the frame (f.viewProj of that frame):
--   walk   share of the framed cells that are free walkable floor (no wall / structure / prop / water / void there)
--   near   distance from Wes to the nearest non-walk cell (wall, structure, prop, edge)
--   lmk    landmarks: 8-connected non-walk blobs inside the frame >= 900 u2 (a building, an outcrop, a machine)
--   lvl    floor levels: 8 u height bins holding >= 3% of the framed walk cells; rng = their height range
-- + a screenshot per spot/camera (flat-tile share by lua11/density.py). Output: out/ref11_<TAG>.tsv, log "p11 REF".
-- SPOTS = "room|x,z|name;room|spawn|name;room|mid|name" (spawn = where the warp lands; mid = the reachable cell nearest the
-- centroid of the reach from the spawn).
local H = ...
local f, plus, pf, L, wait, ser = H.f, H.plus, H.pf, H.L, H.wait, H.ser
local warpTo, busyNow, drive, settle, unbox = H.warpTo, H.busyNow, H.drive, H.settle, H.unbox
local OUT = H.OUT
local R = { SPD = H.SPD }
local TAG = "density"
local HG = require("src.colosseum.plus.hm.HmGround")
local FC = require("src.colosseum.field.FieldCollision")
local RULES = assert(loadfile(_G.BR_REPO .. "/tools/colosseum_plus/buildright/rules.lua"))()
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt

local function enter(room)
  if f.rec and f.rec.name == room then return true end
  pcall(warpTo, room, 1); unbox()
  for i = 1, 60 do if busyNow() then break end; wait(1) end
  if busyNow() then pcall(drive, "ref11", { choice = function(o) return #o end }, 2000); settle(150) end
  if not (f.rec and f.rec.name == room) then pcall(warpTo, room, 2); unbox(); if busyNow() then pcall(drive, "ref11", { choice = function(o) return #o end }, 2000); settle(150) end end
  return f.rec and f.rec.name == room
end

local C = 6
local HALF = 420
-- the ground grid around (cx, cz): Y[k] floor height or nil, S[k] = "w" walk | "b" blocked | "n" no floor
local function grid(cx, cy, cz)
  local p = f.player
  local RAD = p.radius or 4.5
  local prox = f.coll
  local base = prox.hmBase or prox
  local def = f.rec.plusRoom
  local g = def and def.ground
  local bx0, bz0, bx1, bz1
  if g and g.x0 then local so = HG.south(g); bx0, bz0, bx1, bz1 = g.x0, g.z0, g.x1, g.z1 + (so and so.porch or 0)
  else local bm, bx = f.rec.bmin or { -9999, 0, -9999 }, f.rec.bmax or { 9999, 0, 9999 }; bx0, bz0, bx1, bz1 = bm[1], bm[3], bx[1], bx[3] end
  local X0, Z0 = cx - HALF, cz - HALF
  local n = floor(2 * HALF / C) + 1
  local dynT = prox.dyn or {}
  local dyn = {}
  for k, s in pairs(dynT) do dyn[k] = s end
  for k in pairs(dyn) do dynT[k] = nil end
  local Y, S = {}, {}
  local ytop = cy + 50
  if g and g.x0 then ytop = 400 end
  for j = 0, n - 1 do for i = 0, n - 1 do
    local x, z = X0 + i * C, Z0 + j * C
    local k = j * n + i
    if x < bx0 or x > bx1 or z < bz0 or z > bz1 then S[k] = "n"
    else
      local okF, y, t = pcall(base.floorAt, base, x, z, ytop, 1)
      if okF and y and (not t or FC.walkable(t)) then
        Y[k] = y
        local ox, oz = base:pushWalls(x, y, z, RAD, 17)
        S[k] = (((ox - x) ^ 2 + (oz - z) ^ 2) > 0.25) and "b" or "w"
      else S[k] = "n" end
    end
  end end
  for k, s in pairs(dyn) do dynT[k] = s end
  -- props / people / dynamic colliders
  local blk = {}
  for id, s in pairs(dyn) do if not tostring(id):match("^surf_") then blk[#blk + 1] = { s = s } else blk[#blk + 1] = { s = s, water = true } end end
  for _, a in ipairs(f.npcs or {}) do if (a.radius or 0) > 0 and a.x and not a.hidden then blk[#blk + 1] = { s = { x = a.x, z = a.z, r = a.radius }, y = a.y } end end
  for k, y in pairs(Y) do
    if S[k] == "w" then
      local i, j = k % n, floor(k / n)
      local x, z = X0 + i * C, Z0 + j * C
      for _, b in ipairs(blk) do
        if not b.y or abs(b.y - y) < 17 then
          local qx, qz = HG.pushShape(b.s, x, z, RAD)
          if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.25 then S[k] = "b"; break end
        end
      end
    end
  end
  return { X0 = X0, Z0 = Z0, n = n, Y = Y, S = S }
end

local function reachMid(G, sx, sz)
  local n = G.n
  local function cell(x, z) local i, j = floor((x - G.X0) / C + 0.5), floor((z - G.Z0) / C + 0.5); return j * n + i end
  local s = cell(sx, sz)
  if G.S[s] ~= "w" then
    local best, bd = nil, 1e9
    for k, v in pairs(G.S) do if v == "w" then local i, j = k % n, floor(k / n); local d = (G.X0 + i * C - sx) ^ 2 + (G.Z0 + j * C - sz) ^ 2; if d < bd then best, bd = k, d end end end
    s = best
  end
  if not s then return sx, sz end
  local R_, q, h = { [s] = true }, { s }, 1
  local mx, mz, cnt = 0, 0, 0
  while h <= #q and h < 40000 do
    local k = q[h]; h = h + 1
    local i, j = k % n, floor(k / n)
    mx, mz, cnt = mx + G.X0 + i * C, mz + G.Z0 + j * C, cnt + 1
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local ii, jj = i + d[1], j + d[2]
      if ii >= 0 and jj >= 0 and ii < n and jj < n then
        local kk = jj * n + ii
        if not R_[kk] and G.S[kk] == "w" and abs(G.Y[kk] - G.Y[k]) <= 9 then R_[kk] = true; q[#q + 1] = kk end
      end
    end
  end
  mx, mz = mx / cnt, mz / cnt
  local best, bd = s, 1e18
  for k in pairs(R_) do local i, j = k % n, floor(k / n); local d = (G.X0 + i * C - mx) ^ 2 + (G.Z0 + j * C - mz) ^ 2; if d < bd then best, bd = k, d end end
  return G.X0 + (best % n) * C, G.Z0 + floor(best / n) * C, cnt
end

local function reachSet(G, px, pz)
  local n = G.n
  local s, bd = nil, 1e18
  for k, v in pairs(G.S) do if v == "w" then local i, j = k % n, floor(k / n); local d = (G.X0 + i * C - px) ^ 2 + (G.Z0 + j * C - pz) ^ 2; if d < bd then s, bd = k, d end end end
  local R_ = {}
  if not s then return R_ end
  R_[s] = true
  local q, h = { s }, 1
  while h <= #q do
    local k = q[h]; h = h + 1
    local i, j = k % n, floor(k / n)
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local ii, jj = i + d[1], j + d[2]
      if ii >= 0 and jj >= 0 and ii < n and jj < n then
        local kk = jj * n + ii
        if not R_[kk] and G.S[kk] == "w" and abs(G.Y[kk] - G.Y[k]) <= 9 then R_[kk] = true; q[#q + 1] = kk end
      end
    end
  end
  return R_
end
local function measure(G, px, pz)
  local M = f.viewProj
  local n = G.n
  -- polish12: walk = free floor Wes can REACH (a building's enclosed footprint / a fenced yard is not open floor)
  local RS = reachSet(G, px, pz)
  for k, v in pairs(G.S) do if v == "w" and not RS[k] then G.S[k] = "u" end end
  local vis, walk = {}, 0
  local nv = 0
  for j = 0, n - 1 do for i = 0, n - 1 do
    local k = j * n + i
    local x, z = G.X0 + i * C, G.Z0 + j * C
    local y = G.Y[k] or (f.player.y or 0)
    local cx = M[1] * x + M[2] * y + M[3] * z + M[4]; local cy = M[5] * x + M[6] * y + M[7] * z + M[8]; local cw = M[13] * x + M[14] * y + M[15] * z + M[16]
    if cw > 0.5 and abs(cx / cw) <= 1 and abs(cy / cw) <= 1 then vis[k] = true; nv = nv + 1; if G.S[k] == "w" then walk = walk + 1 end end
  end end
  -- cpol3: BR_DUMP=1 writes the framed grid (density_grid_<n>.txt: w walk, u walk not reached, b blocked, n no floor, '.' not
  -- framed, @ Wes) - to see why a blob is or is not a landmark
  if os.getenv("BR_DUMP") == "1" then
    R.dumpN = (R.dumpN or 0) + 1
    local fh = io.open(OUT .. "density_grid_" .. R.dumpN .. ".txt", "wb")
    if fh then
      local i0, i1, j0, j1 = n, -1, n, -1
      for k in pairs(vis) do local i, j = k % n, floor(k / n); i0, i1, j0, j1 = min(i0, i), max(i1, i), min(j0, j), max(j1, j) end
      local wi, wj = floor((px - G.X0) / C + 0.5), floor((pz - G.Z0) / C + 0.5)
      fh:write(("X0 %d Z0 %d C %d i %d..%d j %d..%d\n"):format(G.X0, G.Z0, C, i0, i1, j0, j1))
      for j = j0, j1 do
        local row = {}
        for i = i0, i1 do local k = j * n + i; row[#row + 1] = (i == wi and j == wj) and "@" or (vis[k] and (G.S[k] or "n") or ".") end
        fh:write(table.concat(row), "\n")
      end
      fh:close()
    end
  end
  -- nearest non-walk cell (any, framed or not)
  local near = 1e9
  for k, v in pairs(G.S) do if v ~= "w" then local i, j = k % n, floor(k / n); local d = (G.X0 + i * C - px) ^ 2 + (G.Z0 + j * C - pz) ^ 2; if d < near then near = d end end end
  near = sqrt(near)
  -- landmarks: framed non-walk blobs >= 900 u2 (25 cells)
  local seen, lmk, big = {}, 0, 0
  for k in pairs(vis) do
    if G.S[k] ~= "w" and not seen[k] then
      local q, h = { k }, 1; seen[k] = true
      while h <= #q do
        local c = q[h]; h = h + 1
        local i, j = c % n, floor(c / n)
        for di = -1, 1 do for dj = -1, 1 do
          local ii, jj = i + di, j + dj
          if ii >= 0 and jj >= 0 and ii < n and jj < n then local kk = jj * n + ii; if vis[kk] and not seen[kk] and G.S[kk] ~= "w" then seen[kk] = true; q[#q + 1] = kk end end
        end end
      end
      if #q >= 25 then lmk = lmk + 1 end
      if #q > big then big = #q end
    end
  end
  -- levels
  local bins, lo, hi = {}, 1e9, -1e9
  for k in pairs(vis) do if G.S[k] == "w" then local b = floor(G.Y[k] / 8 + 0.5); bins[b] = (bins[b] or 0) + 1 end end
  local lvl = 0
  for b, c in pairs(bins) do if c >= 0.03 * max(1, walk) then lvl = lvl + 1; lo = min(lo, b * 8); hi = max(hi, b * 8) end end
  -- polish12 (user: "more rooms like the pyrite caves"): the SHAPE of the whole reach - area, compactness P^2 / (4 pi A)
  -- (a square = 1.27, a circle = 1), corridor width (2 x the mean distance to the reach's edge), winding (the geodesic
  -- over the straight distance between the reach's two far ends), floor levels over the whole reach
  local area, per = 0, 0
  local dist, q2 = {}, {}
  for k in pairs(RS) do
    area = area + 1
    local i, j = k % n, floor(k / n)
    local edge = false
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local ii, jj = i + d[1], j + d[2]
      if not RS[jj * n + ii] then per = per + 1; edge = true end
    end
    if edge then dist[k] = 1; q2[#q2 + 1] = k end
  end
  local h2 = 1
  while h2 <= #q2 do
    local k = q2[h2]; h2 = h2 + 1
    local i, j = k % n, floor(k / n)
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local kk = (j + d[2]) * n + i + d[1]
      if RS[kk] and not dist[kk] then dist[kk] = dist[k] + 1; q2[#q2 + 1] = kk end
    end
  end
  local sd = 0; for _, v in pairs(dist) do sd = sd + v end
  local function bfsFar(src)
    local D, q, h = { [src] = 0 }, { src }, 1
    local far, fd = src, 0
    while h <= #q do
      local k = q[h]; h = h + 1
      if D[k] > fd then far, fd = k, D[k] end
      local i, j = k % n, floor(k / n)
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local kk = (j + d[2]) * n + i + d[1]
        if RS[kk] and not D[kk] then D[kk] = D[k] + 1; q[#q + 1] = kk end
      end
    end
    return far, fd
  end
  local wind = 0
  local any = next(RS)
  if any then
    local a1 = bfsFar(any); local b1, g = bfsFar(a1)
    local e = sqrt(((a1 % n) - (b1 % n)) ^ 2 + (floor(a1 / n) - floor(b1 / n)) ^ 2)
    wind = (e > 0) and g / e or 0
  end
  local binsA, lvlAll = {}, 0
  for k in pairs(RS) do local b = floor(G.Y[k] / 8 + 0.5); binsA[b] = (binsA[b] or 0) + 1 end
  for _, cnt in pairs(binsA) do if cnt >= 0.03 * max(1, area) then lvlAll = lvlAll + 1 end end
  local A = area * C * C
  return { walk = walk / max(1, nv), near = near, lmk = lmk, lvl = lvl, rng = (lvl > 0) and (hi - lo) or 0, vis = nv,
    area = A, compact = (A > 0) and ((per * C) ^ 2 / (4 * math.pi * A)) or 0, width = 2 * C * sd / max(1, area), wind = wind, lvlAll = lvlAll }
end

do
  H.clock(os.getenv("CLOCK") or "13:00"); settle(200)
  pf.startWild = function() return nil end
  if pf.updateSight then pf.updateSight = function() end end
  local specs = {}
  local spots = os.getenv("BR_SPOTS")
  if not spots or spots == "" then
    local t = {}
    for r in (os.getenv("BR_ROOMS") or ""):gmatch("%S+") do t[#t + 1] = r .. "|mid|" .. r:gsub("^plus:", "") end
    spots = table.concat(t, ";")
  end
  for spec in spots:gmatch("[^;]+") do
    local room, pos, name = spec:match("^%s*([^|]+)|([^|]+)|([^|]+)")
    if room then specs[#specs + 1] = { room = room, pos = pos, name = name } end
  end
  local rows = {}
  local out = io.open(OUT .. "density.tsv", "wb")
  out:write("name\troom\tphase\tx\tz\twalk\tnear\tlmk\tlvl\trng\tvis\tarea\tcompact\twidth\twind\tlvlAll\tclass\tlmkRule\n")
  -- phase 1: the desktop window, the room's default framing; phase 2 (PW set): portrait, zoomed out
  local phases = { { "def" } }
  if os.getenv("BR_ZOOM") == "1" then phases[#phases + 1] = { "zoom" } end
  for _, ph in ipairs(phases) do
    if ph[1] == "zoom" then
      pcall(love.window.setMode, 600, 1300, { resizable = true })
      pcall(function() if love.resize then love.resize(love.graphics.getWidth(), love.graphics.getHeight()) end end)
      wait(30)
    end
    for _, sp in ipairs(specs) do
      if enter(sp.room) then
        local p = f.player
        if sp.pos ~= "spawn" and sp.pos ~= "mid" then
          local t = {}; for v in sp.pos:gmatch("-?[%d%.]+") do t[#t + 1] = tonumber(v) end
          p.x, p.z = t[1], t[2]
          local fy = t[3] or (f.coll and f.coll:floorAt(t[1], t[2], (p.y or 0) + 300, 1)); if fy then p.y = fy end
        end
        sp.spawn = sp.spawn or { p.x, p.y, p.z }
        if sp.pos == "spawn" then p.x, p.y, p.z = sp.spawn[1], sp.spawn[2], sp.spawn[3] end
        local G = grid(p.x, p.y, p.z)
        if sp.pos == "mid" then
          local mx, mz = reachMid(G, sp.spawn[1], sp.spawn[3])
          p.x, p.z = mx, mz
          local fy = f.coll and f.coll:floorAt(mx, mz, (sp.spawn[2] or 0) + 50, 1); if fy then p.y = fy end
          G = grid(p.x, p.y, p.z)
        end
        p.facing = 180
        wait(6)
        for k = 1, 6 do if not busyNow() then break end; pcall(drive, "ref11", { choice = function(o) return #o end }, 300); wait(4) end
        f.touching = {}
        local cam = { 0.85, 80 }
        if ph[1] == "zoom" then cam = { 0.85, 330 }
        else local rc = f.rec and f.rec.plusRoom and f.rec.plusRoom.roadCam; if type(rc) == "table" then cam = { rc.pitch or 0.85, rc.dist or 80 } end end
        -- polishwrap1: the room's own framing camera (roadCam / look.cam; a look.cam room is framed that way in BOTH phases)
        do local pp, dd, forced = RULES.roomCam(f.rec and f.rec.plusRoom, p.x, p.z); if pp and (ph[1] == "def" or forced) then cam = { pp, dd } end end
        f.camYaw, f.camPitch, f.camDist = 0, cam[1], cam[2]
        f.noOcclusion = true
        setSpeed(1); wait(40)
        H.shot(TAG .. "_" .. sp.name .. "_" .. ph[1] .. ".png"); wait(4)
        setSpeed(R.SPD)
        local m = measure(G, p.x, p.z)
        -- polishwrap1: the room's class for the standard (doc 22): the ground kind, else town / road / interior
        local d2 = f.rec.plusRoom or {}
        local gk = d2.ground and d2.ground.kind
        local cls = d2.densityClass or ((gk == "cave" or d2.underwater) and "cave") or (gk == "hall" and "interior") or (gk == "canyon" and "outdoor wild")
          or (d2.segment and "outdoor wild") or (d2.town and "outdoor town") or (d2.ground and "interior") or "outdoor town"
        local row = { sp.name, sp.room, ph[1], ("%.0f"):format(p.x), ("%.0f"):format(p.z), ("%.3f"):format(m.walk), ("%.0f"):format(m.near), m.lmk, m.lvl, ("%.0f"):format(m.rng), m.vis, ("%.0f"):format(m.area), ("%.2f"):format(m.compact), ("%.0f"):format(m.width), ("%.2f"):format(m.wind), m.lvlAll, cls, m.lmkRule or "frame" }
        out:write(table.concat(row, "\t"), "\n"); out:flush()
        L("p11 REF " .. table.concat(row, " "))
      else
        L("p11 REF " .. sp.name .. " " .. sp.room .. " warp failed (" .. tostring(f.rec and f.rec.name) .. ")")
      end
    end
  end
  out:close()
  L("p11 REF done")
  return true
end
return false
