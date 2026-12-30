-- townfit3 (CPLUS-TOWNFIT-3, 2026-12-28): the build-right "walkway" audit - do our overlay pieces narrow a DISC town's paths?
-- For every room of BR_ROOMS (default = every disc room with an overlay) it takes the room's own collision, finds the disc's
-- walkable cells and the disc's routes (every arrival spot <-> every other arrival, exit / door and disc person), and measures
-- at every step of a route the free width ACROSS the way: once as on the disc, once with our colliders.
-- Every + `when` is forced true, so the overlays of ALL quest states stand there at once: a lane that is free here is free in
-- every state (WALK_LIVE=1 = only what the save shows).
--   walkway.tsv        one row per finding: room, check, grade, x, z, disc width, width now, what stands there
--     LANE   a path up to PATH_W u wide lost width (HIGH: under MIN_LANE is left, or under half; MED: any other loss over TOL)
--     PLAZA  an open place kept less than PLAZA_LANE u beside our piece on a route (MED)
--     DOOR   something solid within DOOR_R u of a disc arrival spot / exit (HIGH)
--     PERSON something solid within PERSON_R u of a disc person (MED: hard to talk to)
--     CUT    a disc place that can no longer be reached (HIGH)
--   walkway_rooms.tsv  one row per room: route steps, narrowest disc width, narrowest now, steps narrowed, HIGH, MED
-- FIXTURES: warps, forced conditions. Nothing is moved.
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT
local FC = require("src.colosseum.field.FieldCollision")
local HG = require("src.colosseum.plus.hm.HmGround")
local WI = require("src.colosseum.plus.polish.WallIn1")
local DEFAULT = "M2_out M3_out M1_out S1_out M4_out D1_out D2_out D4_out S2_out_2 M1_shop_1F M1_stadium_1F M3_shop_1F M3_shrine_1F S1_shop_1F"
local C = 4            -- grid step (u)
local PATH_W, PLAZA_LANE, MIN_LANE, TOL = 72, 40, 20, 4
local DOOR_R, PERSON_R = 14, 9
local STEP_Y = 10
local MAXN = 160       -- grid half-size in cells round the arrival spots
if os.getenv("WALK_LIVE") ~= "1" then pf.cond = function() return true end; pf.condWhy = function() return nil end; pf.idle = function() return false end end -- (idle: our walk-in triggers / doors must not fire)
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end

local out = io.open(OUT .. "walkway.tsv", "wb")
out:write("room\tcheck\tgrade\tx\tz\tdisc_w\tnow_w\tpieces\n")
local sumf = io.open(OUT .. "walkway_rooms.tsv", "wb")
sumf:write("room\troute_steps\tdisc_min\tnow_min\tdisc_mean\tnow_mean\tnarrowed\tHIGH\tMED\n")

local AX = { { 1, 0, 1 }, { 0, 1, 1 }, { 1, 1, 1.4142 }, { 1, -1, 1.4142 } }
local N8 = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, 1.4142 }, { -1, -1, 1.4142 }, { 1, -1, 1.4142 }, { -1, 1, 1.4142 } }

local function auditRoom(room)
  if not (f.rec and f.rec.name == room) then pcall(H.warpTo, room, 1); H.unbox() end
  if H.busyNow() then pcall(H.drive, "walkway", { choice = function(o) return #o end }, 2000); H.settle(150) end
  if not (f.rec and f.rec.name == room) then L("walkway " .. room .. " warp failed"); out:write(room .. "\tWARP\tHIGH\t-\t-\t-\t-\tnot in room\n"); return end
  pf.dirty = true
  wait(60)
  local base = f.coll.hmBase or f.coll
  local PR = f.player.radius or 4
  local PH = f.player.height or 17
  -- what of ours is solid: named shapes
  local ours, discPeople = {}, {}
  for id, s in pairs(f.coll.dyn or {}) do
    local nm = tostring(id):gsub("^piece_", ""):gsub("_c%d+$", ""):gsub("_b%d+$", "")
    ours[#ours + 1] = { nm, s }
  end
  for _, a in ipairs(f.npcs or {}) do
    if a.x and (a.radius or 0) > 0 then
      if a.plus or a.plusId or a.plusKind then ours[#ours + 1] = { tostring(a.plusId or a.name), { x = a.x, z = a.z, r = a.radius } }
      elseif not a.hidden then discPeople[#discPeople + 1] = a end
    end
  end
  -- keys: a grid cell (i, j); y + walkability from the disc's own collision, flooded out from the arrival spots
  local ox, oz = f.player.x, f.player.z
  local Y, seenQ = {}, {}
  local function key(i, j) return (i + 1000) * 4096 + (j + 1000) end
  local function pos(i, j) return ox + i * C, oz + j * C end
  local function cellOf(x, z) return math.floor((x - ox) / C + 0.5), math.floor((z - oz) / C + 0.5) end
  local function stand(i, j, y)
    local x, z = pos(i, j)
    local ok, fy, t = pcall(base.floorAt, base, x, z, y + STEP_Y, STEP_Y * 2)
    if not ok or not fy or math.abs(fy - y) > STEP_Y or (t and not FC.walkable(t)) then return nil end
    local px, pz = base:pushWalls(x, fy, z, PR, PH)
    if (px - x) ^ 2 + (pz - z) ^ 2 > 0.16 then return nil end
    -- a disc wall stops from its front only (polish/WallIn1): a point inside / behind it is no walkway
    local okB, bd = pcall(WI.behind, base, x, fy, z)
    if okB and type(bd) == "number" and bd > 0.5 then return nil end
    return fy
  end
  local nodes = {}
  local function addNode(kind, x, y, z)
    local ci, cj = cellOf(x, z)
    local best, bi, bj, by
    for di = -6, 6 do for dj = -6, 6 do
      local d = di * di + dj * dj
      if not best or d < best then
        local fy = stand(ci + di, cj + dj, y)
        if fy then best, bi, bj, by = d, ci + di, cj + dj, fy end
      end
    end end
    if bi then nodes[#nodes + 1] = { kind = kind, i = bi, j = bj, y = by, x = x, z = z } end
  end
  for n, e in ipairs(f.rec.field and f.rec.field.entries or {}) do addNode("arrival" .. n, e[1], e[2], e[3]) end
  local nArr = #nodes
  local tl = base.triggerList and base:triggerList() or {}
  for _, lk in ipairs(f.rec.field and f.rec.field.links or {}) do
    local e = tl[lk.t]
    if e and e.center then addNode("exit" .. tostring(lk.t), e.center[1], e.center[2], e.center[3]) end
  end
  for n, a in ipairs(discPeople) do addNode("person" .. n, a.x, a.y or 0, a.z) end
  local queue, qh = {}, 1
  for n = 1, nArr do local nd = nodes[n]; local k = key(nd.i, nd.j); if not Y[k] then Y[k] = nd.y; queue[#queue + 1] = { nd.i, nd.j } end end
  while queue[qh] do
    local c = queue[qh]; qh = qh + 1
    local y = Y[key(c[1], c[2])]
    for n = 1, 4 do
      local i, j = c[1] + N8[n][1], c[2] + N8[n][2]
      local k = key(i, j)
      if not Y[k] and not seenQ[k .. ":" .. math.floor(y / 6)] and math.abs(i) < MAXN and math.abs(j) < MAXN then
        local fy = stand(i, j, y)
        if fy then Y[k] = fy; queue[#queue + 1] = { i, j } else seenQ[k .. ":" .. math.floor(y / 6)] = true end
      end
    end
    if qh % 1500 == 0 then wait(1) end
  end
  -- our blocked cells (within a body's height of the floor there)
  local B = {}
  local pad = PR + 0.1
  for _, o in ipairs(ours) do
    local s = o[2]
    local x0, z0, x1, z1
    if s.r then x0, z0, x1, z1 = s.x - s.r, s.z - s.r, s.x + s.r, s.z + s.r else x0, z0, x1, z1 = s[1], s[2], s[3], s[4] end
    if x0 and x1 then
      local i0, j0 = cellOf(x0 - pad, z0 - pad)
      local i1, j1 = cellOf(x1 + pad, z1 + pad)
      for i = i0, i1 do for j = j0, j1 do
        local k = key(i, j)
        if Y[k] then
          local x, z = pos(i, j)
          local qx, qz = HG.pushShape(s, x, z, PR)
          if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.16 then B[k] = B[k] or {}; B[k][o[1]] = true end
        end
      end end
    end
  end
  -- clearance (cells to the nearest disc wall) so the routes run down the middle of the disc's paths
  local cells = {}
  for _, c in ipairs(queue) do cells[#cells + 1] = c end
  local clear = {}
  do
    local q, h = {}, 1
    for _, c in ipairs(cells) do
      for n = 1, 4 do if not Y[key(c[1] + N8[n][1], c[2] + N8[n][2])] then local k = key(c[1], c[2]); if not clear[k] then clear[k] = 1; q[#q + 1] = c end end end
    end
    while q[h] do
      local c = q[h]; h = h + 1
      for n = 1, 4 do local i, j = c[1] + N8[n][1], c[2] + N8[n][2]; local k = key(i, j)
        if Y[k] and not clear[k] then clear[k] = clear[key(c[1], c[2])] + 1; q[#q + 1] = { i, j } end end
    end
  end
  local function dijkstra(si, sj, free)
    local dist, prev = { [key(si, sj)] = 0 }, {}
    local heap = { { 0, si, sj } }
    local function up(n) while n > 1 do local p = math.floor(n / 2); if heap[p][1] <= heap[n][1] then break end; heap[p], heap[n] = heap[n], heap[p]; n = p end end
    local function pop()
      local top = heap[1]; local last = table.remove(heap)
      if #heap > 0 then heap[1] = last; local n = 1
        while true do local l, r, m = n * 2, n * 2 + 1, n
          if heap[l] and heap[l][1] < heap[m][1] then m = l end
          if heap[r] and heap[r][1] < heap[m][1] then m = r end
          if m == n then break end; heap[m], heap[n] = heap[n], heap[m]; n = m end end
      return top
    end
    local done, cnt = {}, 0
    while #heap > 0 do
      local t = pop(); local k = key(t[2], t[3])
      if not done[k] then
        done[k] = true; cnt = cnt + 1
        if cnt % 3000 == 0 then wait(1) end
        for n = 1, 8 do
          local i, j = t[2] + N8[n][1], t[3] + N8[n][2]; local k2 = key(i, j)
          if Y[k2] and not done[k2] and math.abs(Y[k2] - Y[k]) <= STEP_Y and not (free and B[k2]) then
            local c = clear[k2] or 1
            local d = t[1] + N8[n][3] * (1 + 6 / c)
            if not dist[k2] or d < dist[k2] then dist[k2] = d; prev[k2] = k; heap[#heap + 1] = { d, i, j }; up(#heap) end
          end
        end
      end
    end
    return dist, prev
  end
  local function unkey(k) return math.floor(k / 4096) - 1000, k % 4096 - 1000 end
  -- the routes' cells
  local route = {}
  for n = 1, nArr do
    local _, prev = dijkstra(nodes[n].i, nodes[n].j, false)
    for m = 1, #nodes do
      if m ~= n then local k = key(nodes[m].i, nodes[m].j); local g = 0; while k and g < 4000 do route[k] = true; k = prev[k]; g = g + 1 end end
    end
  end
  -- width across the way at a route cell: the narrowest of 4 directions on the disc; then the widest free run of that slice
  local function slice(i, j)
    local bestW, bestA
    for a, ax in ipairs(AX) do
      local n0, n1 = 0, 0
      while n0 < 60 and Y[key(i - (n0 + 1) * ax[1], j - (n0 + 1) * ax[2])] do n0 = n0 + 1 end
      while n1 < 60 and Y[key(i + (n1 + 1) * ax[1], j + (n1 + 1) * ax[2])] do n1 = n1 + 1 end
      local w = (n0 + n1 + 1) * C * ax[3] + 2 * PR - C
      if not bestW or w < bestW then bestW, bestA = w, { ax, n0, n1 } end
    end
    local ax, n0, n1 = bestA[1], bestA[2], bestA[3]
    local run, best, who = 0, 0, {}
    for s = -n0, n1 do
      local b = B[key(i + s * ax[1], j + s * ax[2])]
      if b then run = 0; for id in pairs(b) do who[id] = true end else run = run + 1; best = math.max(best, run) end
    end
    local now = best > 0 and (next(who) and math.min(bestW, best * C * ax[3] + 2 * PR - C) or bestW) or 0
    return bestW, now, who
  end
  local finds = {} -- the worst step per check + piece set
  local function find(check, grade, x, z, dw, nw, who)
    local ids = {}
    for id in pairs(who) do ids[#ids + 1] = id end
    table.sort(ids)
    local s = table.concat(ids, ",")
    local k = check .. "|" .. s
    local o = finds[k]
    if not o or (grade == "HIGH" and o.grade ~= "HIGH") or (grade == o.grade and nw < o.nw) then finds[k] = { check = check, grade = grade, x = x, z = z, dw = dw, nw = nw, s = s } end
  end
  local nR, dmin, nmin, dsum, nsum, nNar = 0, 1e9, 1e9, 0, 0, 0
  for k in pairs(route) do
    local i, j = unkey(k)
    local dw, nw, who = slice(i, j)
    local x, z = pos(i, j)
    nR = nR + 1; dmin = math.min(dmin, dw); nmin = math.min(nmin, nw); dsum = dsum + dw; nsum = nsum + nw
    if dw - nw > TOL then
      nNar = nNar + 1
      if dw <= PATH_W then find("LANE", (nw < math.min(MIN_LANE, dw) or nw < dw * 0.5) and "HIGH" or "MED", x, z, dw, nw, who)
      elseif nw < PLAZA_LANE then find("PLAZA", "MED", x, z, dw, nw, who) end
    end
    if nR % 400 == 0 then wait(1) end
  end
  for n, nd in ipairs(nodes) do
    local person = nd.kind:sub(1, 6) == "person"
    local R = person and PERSON_R or DOOR_R
    for _, o in ipairs(ours) do
      local s = o[2]
      local qx, qz = HG.pushShape(s, nd.x, nd.z, R)
      if (qx - nd.x) ^ 2 + (qz - nd.z) ^ 2 > 0.16 then
        find(person and "PERSON" or "DOOR", person and "MED" or "HIGH", nd.x, nd.z, 0, R - math.sqrt((qx - nd.x) ^ 2 + (qz - nd.z) ^ 2), { [nd.kind .. ":" .. o[1]] = true })
      end
    end
  end
  if nArr > 0 then
    local d0 = dijkstra(nodes[1].i, nodes[1].j, false)
    local d1 = dijkstra(nodes[1].i, nodes[1].j, true)
    for _, nd in ipairs(nodes) do
      local k = key(nd.i, nd.j)
      if d0[k] and not d1[k] then
        local near = false
        for di = -3, 3 do for dj = -3, 3 do if d1[key(nd.i + di, nd.j + dj)] then near = true end end end
        if not near then find("CUT", "HIGH", nd.x, nd.z, 0, 0, { [nd.kind] = true }) end
      end
    end
  end
  -- WALK_SUGGEST=1: for every person / prop of ours in a finding the nearest spot that costs no lane anything (walkway_sites.tsv);
  -- WALK_SITES="building id,w,d;..." = the same for a whole building (any turn, its back may stand in a disc wall)
  if os.getenv("WALK_SUGGEST") == "1" or (os.getenv("WALK_SITES") or "") ~= "" then
    local sf = io.open(OUT .. "walkway_sites.tsv", "ab")
    local sl, at = {}, {}
    for k in pairs(route) do
      local i, j = unkey(k)
      local bw, ba, m0, m1
      for _, ax in ipairs(AX) do
        local n0, n1 = 0, 0
        while n0 < 60 and Y[key(i - (n0 + 1) * ax[1], j - (n0 + 1) * ax[2])] do n0 = n0 + 1 end
        while n1 < 60 and Y[key(i + (n1 + 1) * ax[1], j + (n1 + 1) * ax[2])] do n1 = n1 + 1 end
        local w = (n0 + n1 + 1) * C * ax[3] + 2 * PR - C
        if not bw or w < bw then bw, ba, m0, m1 = w, ax, n0, n1 end
      end
      local s = { dw = bw, l = C * ba[3] }
      for t = -m0, m1 do local kk = key(i + t * ba[1], j + t * ba[2]); s[#s + 1] = kk; at[kk] = at[kk] or {}; at[kk][#at[kk] + 1] = s end
      sl[#sl + 1] = s
    end
    -- the worst loss a set of blocked cells makes (own = the piece's ids, left out of what stands there now)
    local function cost(S, own)
      local seen, worst, low = {}, 0, 1e9
      for k in pairs(S) do for _, s in ipairs(at[k] or {}) do if not seen[s] then
        seen[s] = true
        local run, best = 0, 0
        for _, kk in ipairs(s) do
          local bad = S[kk]
          if not bad and B[kk] then for id in pairs(B[kk]) do if not own[id] then bad = true; break end end end
          if bad then run = 0 else run = run + 1; if run > best then best = run end end
        end
        local now = best > 0 and math.min(s.dw, best * s.l + 2 * PR - C) or 0
        local loss = s.dw - now
        if s.dw > PATH_W then loss = math.max(0, PLAZA_LANE - now) end
        if loss > worst then worst = loss end
        if loss > TOL and now < low then low = now end
      end end end
      return worst, low
    end
    local function keepOff(x, z, r)
      for _, nd in ipairs(nodes) do
        local R = r + (nd.kind:sub(1, 6) == "person" and PERSON_R + 4 or DOOR_R + 6)
        if (nd.x - x) ^ 2 + (nd.z - z) ^ 2 < R * R then return true end
      end
      return false
    end
    local function cellsOf(shapes, dx, dz)
      local S = {}
      for _, s in ipairs(shapes) do
        local t = s.r and { x = s.x + dx, z = s.z + dz, r = s.r } or { s[1] + dx, s[2] + dz, s[3] + dx, s[4] + dz }
        local x0, z0, x1, z1
        if t.r then x0, z0, x1, z1 = t.x - t.r, t.z - t.r, t.x + t.r, t.z + t.r else x0, z0, x1, z1 = t[1], t[2], t[3], t[4] end
        local i0, j0 = cellOf(x0 - pad, z0 - pad); local i1, j1 = cellOf(x1 + pad, z1 + pad)
        for i = i0, i1 do for j = j0, j1 do local k = key(i, j)
          if Y[k] then local x, z = pos(i, j); local qx, qz = HG.pushShape(t, x, z, PR); if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.16 then S[k] = true end end
        end end
      end
      return S
    end
    if os.getenv("WALK_SUGGEST") == "1" then
      local todo, order = {}, {}
      for _, v in pairs(finds) do for id in v.s:gmatch("[^,]+") do id = id:gsub("^%a+%d+:", ""); if not id:match("^bld_") and not todo[id] then todo[id] = true; order[#order + 1] = id end end end
      table.sort(order)
      for _, id in ipairs(order) do
        local shapes, cx, cz, n = {}, 0, 0, 0
        for _, o in ipairs(ours) do if o[1] == id then local s = o[2]; shapes[#shapes + 1] = s
          cx = cx + (s.r and s.x or (s[1] + s[3]) / 2); cz = cz + (s.r and s.z or (s[2] + s[4]) / 2); n = n + 1 end end
        if n > 0 then
          cx, cz = cx / n, cz / n
          local rad = 0
          for _, s in ipairs(shapes) do rad = math.max(rad, s.r and (math.sqrt((s.x - cx) ^ 2 + (s.z - cz) ^ 2) + s.r) or math.sqrt((s[3] - s[1]) ^ 2 + (s[4] - s[2]) ^ 2) / 2) end
          local ci, cj = cellOf(cx, cz)
          local own = { [id] = true }
          local w0 = cost(cellsOf(shapes, 0, 0), own)
          local near, bestC
          local cand = {}
          for i = ci - 24, ci + 24 do for j = cj - 24, cj + 24 do local k = key(i, j)
            if Y[k] then local x, z = pos(i, j); cand[#cand + 1] = { (x - cx) ^ 2 + (z - cz) ^ 2, x, z, k } end end end
          table.sort(cand, function(a, b) return a[1] < b[1] end)
          for m, c in ipairs(cand) do
            -- (on the piece's own level: TownSpawn sends a person on another terrace back)
            local free = math.abs(Y[c[4]] - Y[cand[1][4]]) <= 6 and not keepOff(c[2], c[3], rad)
            if free and B[c[4]] then for q in pairs(B[c[4]]) do if q ~= id then free = false end end end
            if free then
              local w = cost(cellsOf(shapes, c[2] - cx, c[3] - cz), own)
              if w <= TOL then near = { c[2], c[3], math.sqrt(c[1]), w }; break end
              if not bestC or w < bestC[4] - 4 then bestC = { c[2], c[3], math.sqrt(c[1]), w } end
            end
            if m % 200 == 0 then wait(1) end
          end
          local g = near or bestC
          sf:write(("%s\t%s\tat %.0f,%.0f loss %.0f\t%s\n"):format(room, id, cx, cz, w0, g and ("%s %.0f,%.0f (%.0f u) loss %.0f"):format(near and "CLEAR" or "BEST", g[1], g[2], g[3], g[4]) or "none"))
          if near then -- the next one is placed with this one already moved
            for k, b in pairs(B) do b[id] = nil; if not next(b) then B[k] = nil end end
            for k in pairs(cellsOf(shapes, near[1] - cx, near[2] - cz)) do B[k] = B[k] or {}; B[k][id] = true end
          end
        end
      end
    end
    for spec in (os.getenv("WALK_SITES") or ""):gmatch("[^;]+") do
      local bid, bw, bd = spec:match("^([%w_]+),([%d%.]+),([%d%.]+)")
      local nx, nz = spec:match("@([%-%d%.]+),([%-%d%.]+)$") -- "id,w,d@x,z" = nearest to that spot first
      nx, nz = tonumber(nx), tonumber(nz)
      if bid then
        bw, bd = tonumber(bw), tonumber(bd)
        local own = {}
        for _, o in ipairs(ours) do if o[1]:find("bld_" .. bid, 1, true) == 1 then own[o[1]] = true end end
        if next(own) then
          local found = {}
          local cnt = 0
          for _, c in ipairs(cells) do if c[1] % 2 == 0 and c[2] % 2 == 0 then
            -- the cell = the door's front step; the building stands behind it
            local x, z = pos(c[1], c[2])
            if not keepOff(x, z, 0) then
              for deg = -90, 90, 15 do
                local a = math.rad(deg); local sx, sz = math.sin(a), math.cos(a)
                local bx, bz = x - sx * (bd / 2 + 10), z - sz * (bd / 2 + 10)
                local sh, on, all = {}, 0, 0
                for u = -bw / 2 + 3, bw / 2 - 3, 6 do for v = -bd / 2 + 3, bd / 2 - 3, 6 do
                  local px, pz = bx + math.cos(a) * u + sx * v, bz - math.sin(a) * u + sz * v
                  sh[#sh + 1] = { x = px, z = pz, r = 4.3 }; all = all + 1
                  if Y[key(cellOf(px, pz))] then on = on + 1 end
                end end
                local bad = false
                for _, s in ipairs(sh) do if keepOff(s.x, s.z, 4) then bad = true; break end end
                if not bad then
                  local S = cellsOf(sh, 0, 0)
                  for k in pairs(S) do if B[k] then for q in pairs(B[k]) do if not own[q] then bad = true; break end end end; if bad then break end end
                  if not bad then
                    local w = cost(S, own)
                    if w <= TOL then
                      -- how much of the strip behind it can be walked (there the building would stand between Wes and the camera)
                      local bh, bn = 0, 0
                      for u = -bw / 2, bw / 2, 6 do for _, v in ipairs({ -bd / 2 - 8, -bd / 2 - 16, -bd / 2 - 26 }) do
                        bn = bn + 1; if Y[key(cellOf(bx + math.cos(a) * u + sx * v, bz - math.sin(a) * u + sz * v))] then bh = bh + 1 end
                      end end
                      found[#found + 1] = { bx, bz, deg, on / all, Y[key(c[1], c[2])], bh / bn }
                    end
                  end
                end
                cnt = cnt + 1; if cnt % 60 == 0 then wait(1) end
              end
            end
          end end
          for _, g in ipairs(found) do g.rank = math.floor(g[6] * 10) * 100 + math.abs(g[3]) + (1 - g[4]) * 20; if nx then g.rank = math.floor(g[6] * 5) * 60 + math.abs(g[3]) * 0.5 + math.sqrt((g[1] - nx) ^ 2 + (g[2] - nz) ^ 2) end end -- nothing walks behind it, faces the camera, stands on the floor
          table.sort(found, function(a, b) return a.rank < b.rank end)
          local kept = {}
          for _, g in ipairs(found) do
            local close = false
            for _, o in ipairs(kept) do if (o[1] - g[1]) ^ 2 + (o[2] - g[2]) ^ 2 < 24 ^ 2 then close = true; break end end
            if not close and #kept < 14 then kept[#kept + 1] = g; sf:write(("%s\t%s\tsite\t%.0f,%.0f y %.0f f %d on floor %.0f%% walk behind %.0f%%\n"):format(room, bid, g[1], g[2], g[5], g[3], g[4] * 100, g[6] * 100)) end
          end
          if #kept == 0 then sf:write(("%s\t%s\tsite\tnone\n"):format(room, bid)) end
        end
      end
    end
    sf:close()
  end
  local list, hi, me = {}, 0, 0
  for _, v in pairs(finds) do list[#list + 1] = v; if v.grade == "HIGH" then hi = hi + 1 else me = me + 1 end end
  table.sort(list, function(a, b) if a.grade ~= b.grade then return a.grade == "HIGH" end; if a.check ~= b.check then return a.check < b.check end; return a.s < b.s end)
  for _, v in ipairs(list) do out:write(("%s\t%s\t%s\t%.0f\t%.0f\t%.0f\t%.0f\t%s\n"):format(room, v.check, v.grade, v.x, v.z, v.dw, v.nw, v.s)) end
  if nR == 0 then dmin, nmin, nR = 0, 0, 1; L("walkway " .. room .. " no routes (arrivals " .. nArr .. ")") end
  sumf:write(("%s\t%d\t%.0f\t%.0f\t%.1f\t%.1f\t%d\t%d\t%d\n"):format(room, nR, dmin, nmin, dsum / nR, nsum / nR, nNar, hi, me))
  out:flush(); sumf:flush()
  L(("walkway ROOM %s cells %d route %d nodes %d ours %d disc_min %.0f now_min %.0f narrowed %d HIGH %d MED %d"):format(room, #cells, nR, #nodes, #ours, dmin, nmin, nNar, hi, me))
end
for room in (((os.getenv("BR_ROOMS") or "") ~= "") and os.getenv("BR_ROOMS") or DEFAULT):gmatch("%S+") do
  local ok, e = pcall(auditRoom, room)
  if not ok then L("walkway ERROR " .. room .. " " .. tostring(e)); out:write(room .. "\tERROR\tHIGH\t-\t-\t-\t-\t" .. tostring(e):gsub("%s+", " "):sub(1, 160) .. "\n") end
end
out:close(); sumf:close()
L("walkway DONE")
