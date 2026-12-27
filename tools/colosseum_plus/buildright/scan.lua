-- polishwrap1: POLISH A's PART SCANA (2026-12-21) moved into the repo as the build-right "scan" audit, with its two false
-- results fixed (POLISH-WRAP r1): WALL is judged on the STATIC walls only (a find's / boulder's / gate's own dynamic collider
-- no longer counts as a wall under it - STRENGTH r4 found 7.5 u / 13.7 u "walls" = the find box / boulder + 2.5), and REACH
-- walks a second grid with the PLAY GATES open (type-puzzle gates, STRENGTH boulders / pits, mounds, HM rocks, gym mechs,
-- the quest puzzles' shutters): a target reached only through a gate is GATED (INFO, by design), not a hit.
-- Original header: PART SCANA = the per-ACTOR placement scan of my rooms on their REAL collision in the
-- running app. For every person / trainer / item find / prop / obstacle / door of the room (roads: cluster by cluster,
-- Wes teleported next to each cluster so its chunks and people are live):
--   FLOOR  a floor under it within 10 u of its own height (not floating / sunk / off the map / over the void)
--   WALL   its centre is not inside the base collision's walls (rock, cliffs, building shells)
--   PROP   a person / find / door is not inside another prop's collider
--   WATER  a person / find / prop is not standing in a water / deep / lava collider (surf_ etc.)
--   REACH  a free cell within talk / pick-up range that joins the big walkable area (rooms: BFS from every entry;
--          roads: the cluster window's largest component)
-- -> out/scanA_<TAG>.tsv (room, kind, id, check, detail) + app.log "pA" lines. Every loop has a cap. FIXTURES: teleports.
local H = ...
local f, plus, pf, L, wait = H.f, H.plus, H.pf, H.L, H.wait
local warpTo, busyNow, drive, settle, unbox = H.warpTo, H.busyNow, H.drive, H.settle, H.unbox
local OUT = H.OUT
local HG = require("src.colosseum.plus.hm.HmGround")
local FC = require("src.colosseum.field.FieldCollision")
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt

local DEFAULT_A = "plus:sable_ranch_rest plus:sable_ranch_mart plus:sable_ranch_house plus:wash_depot_barracks plus:wash_depot_hq plus:wash_depot_store plus:rustgate_rest plus:rustgate_mart plus:rustgate_house plus:riverbend_rest plus:riverbend_mart plus:riverbend_house plus:research_rest plus:research_mart plus:research_house plus:scrapyard_barracks plus:scrapyard_hq plus:scrapyard_store plus:phenac_canal_house plus:phenac_canal_shop plus:pyrite_market_shop plus:pyrite_market_house plus:agate_daycare_house plus:agate_daycare_cottage plus:cinder_pc plus:cinder_mart plus:cinder_kiln plus:cinder_glass plus:cinder_lodge plus:driftwood_pc plus:driftwood_mart plus:driftwood_elder plus:hollowmere_house plus:hollowmere_stores M1_out M2_out M3_out M4_out S1_out D1_out D2_out D4_out plus:road_r1 plus:road_r2 plus:road_r3 plus:road_r4 plus:road_r5 plus:road_r6 plus:road_r9 plus:r1_hollow plus:r2_grotto plus:r3_hollow plus:r4_wellcave plus:r5_bankcave plus:r6_shaft plus:r9_slot plus:oasis_r2 plus:oasis_r2_deep plus:phenac_canal plus:pyrite_market plus:agate_daycare plus:desert_dugout plus:desert_ruin plus:relic_circle plus:cinderstep plus:driftwood_town plus:hollowmere plus:mere_shrine"
local rows = {}
local function F(room, kind, id, check, detail, sev)
  rows[#rows + 1] = table.concat({ room, kind, tostring(id), check, sev or "HIT", detail }, "\t")
  L(("scan FIND %s | %s %s | %s %s | %s"):format(room, kind, tostring(id), check, sev or "HIT", detail))
end
-- the colliders PLAY opens or moves (gates, boulders, pits, mounds, HM rocks, gym / quest mechanisms): REACH may pass them
local RULES = assert(loadfile(_G.BR_REPO .. "/tools/colosseum_plus/buildright/rules.lua"))()
local playGate = RULES.playGate

local function enter(room, entry)
  pcall(function() local RE = require("src.colosseum.plus.road.RoadEvents"); RE.update = function() end; RE.start = function() end end) -- FIXTURE: no road events (roadblock battles) during scans / shots
  pf.startWild = function() return nil end
  if pf.updateSight then pf.updateSight = function() end end
  pcall(warpTo, room, entry or 1); unbox()
  for i = 1, 60 do if busyNow() then break end; wait(1) end
  if busyNow() then pcall(drive, "scanA", { choice = function(o) return #o end }, 2000); settle(150) end
  return f.rec and f.rec.name == room
end

-- one check pass over the targets near (cx, cz) (whole room when win == nil)
local roadState
local function scanTargets(room, targets, win, entries)
  local prox = f.coll
  do local RP, st = roadState(); if st and st.rec == f.rec and st.coll and st.coll.floorAt then prox = st.coll end end -- a road: the terrain's own collision
  local base = prox.hmBase or prox
  do local RP, st = roadState(); if tostring(room):match("^plus:road") and not (st and st.rec == f.rec) then L(("pA WARN %s: the road state is not live at this probe (room now %s, state %s)"):format(room, tostring(f.rec and f.rec.name), tostring(st ~= nil))) end end -- offroad3: diagnosis (a road probe without its terrain collision finds no floor)
  local dynT = prox.dyn or {}
  local blk = {}
  for id, s in pairs(dynT) do blk[#blk + 1] = { id = tostring(id), s = s } end
  for i, a in ipairs(f.npcs or {}) do
    if (a.radius or 0) > 0 and a.x and not a.hidden then blk[#blk + 1] = { id = tostring(a.plusId or ("npc" .. i)), s = { x = a.x, z = a.z, r = a.radius }, y = a.y, actor = a } end
  end
  for _, b in ipairs(blk) do b.gate = playGate(b.id) or (b.actor and b.actor.hmObstacle ~= nil) end
  local function fl(x, z, y, up) local ok, h, t = pcall(base.floorAt, base, x, z, y, up); if ok then return h, t end end
  -- the STATIC walls: every dynamic collider (on the proxy AND on an HmGround base) off while the walls are sampled
  local stash = {}
  -- (polishwrap1: a road's terrain collision and the field's proxy both)
  local function dynOff() for _, T in ipairs({ prox.dyn or {}, base.dyn or {}, (f.coll and f.coll ~= prox and f.coll.dyn) or {}, (f.coll and f.coll.hmBase and f.coll.hmBase ~= base and f.coll.hmBase.dyn) or {} }) do for id, s in pairs(T) do stash[#stash + 1] = { T, id, s }; T[id] = nil end end end
  local function dynOn() for _, e in ipairs(stash) do e[1][e[2]] = e[3] end; stash = {} end
  -- the reach grid (window)
  local X0, Z0, X1, Z1 = win[1], win[2], win[3], win[4]
  local C = ((X1 - X0) * (Z1 - Z0) > 700000) and 6 or 4
  local nx, nz = floor((X1 - X0) / C) + 1, floor((Z1 - Z0) / C) + 1
  local Y, free, freeO = {}, {}, {}
  local RAD = (f.player and f.player.radius) or 4.5
  dynOff()
  for j = 0, nz - 1 do for i = 0, nx - 1 do
    local x, z = X0 + i * C, Z0 + j * C
    local y, t = fl(x, z, 2000, 4000)
    if y and FC.walkable(t) then
      local k = j * nx + i
      Y[k] = y
      local ok, ox, oz = pcall(base.pushWalls, base, x, y, z, RAD, 17)
      local fr = ok and ((ox - x) ^ 2 + (oz - z) ^ 2) <= 0.25
      local fo = fr
      if fr then for _, b in ipairs(blk) do
        if not b.y or abs(b.y - y) < 17 then local qx, qz = HG.pushShape(b.s, x, z, RAD); if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.25 then fr = false; if not b.gate then fo = false; break end end end
      end end
      free[k], freeO[k] = fr, fo
    end
  end end
  dynOn()
  -- components (strict = every collider; open = the play gates open)
  local function components(free)
  local comp, size, cid = {}, {}, 0
  for k0 in pairs(free) do if free[k0] and not comp[k0] then
    cid = cid + 1; local q, h = { k0 }, 1; comp[k0] = cid; local n = 1
    while h <= #q do
      local k = q[h]; h = h + 1
      local i, j = k % nx, floor(k / nx)
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local ii, jj = i + d[1], j + d[2]
        if ii >= 0 and ii < nx and jj >= 0 and jj < nz then local kk = jj * nx + ii
          if free[kk] and not comp[kk] and abs(Y[kk] - Y[k]) <= 9 then comp[kk] = cid; n = n + 1; q[#q + 1] = kk end end
      end
    end
    size[cid] = n
  end end
  local good = {}
  local big, bigN = nil, 0
  for c2, n in pairs(size) do if n > bigN then big, bigN = c2, n end end
  if big then good[big] = true end
  for _, e in ipairs(entries or {}) do
    local i, j = floor((e[1] - X0) / C + 0.5), floor((e[3] - Z0) / C + 0.5)
    for di = -3, 3 do for dj = -3, 3 do local k = (j + dj) * nx + i + di; if comp[k] and size[comp[k]] > 30 then good[comp[k]] = true end end end
  end
  return comp, good
  end
  local compS, goodS = components(free)
  local compO, goodO = components(freeO)
  -- roadhm1: the HM ways the open grid cannot see as floor - a STRENGTH stepslot (its wedged boulder becomes the ramp up), a
  -- ROCK CLIMB face (low side to top) and a SURF pool (every shore it touches) - join their sides' components (GATED, by design)
  do
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local hs = HO and HO.state
    local function cellAt(x, z) local ci, cj = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5); for r = 0, 3 do for di = -r, r do for dj = -r, r do local k = (cj + dj) * nx + ci + di; if ci + di >= 0 and ci + di < nx and cj + dj >= 0 and cj + dj < nz and compO[k] then return k end end end end end
    local function join(list) local any = false; for _, k in ipairs(list) do if k and goodO[compO[k]] then any = true end end; if any then for _, k in ipairs(list) do if k then goodO[compO[k]] = true end end end end
    for _ = 1, 3 do
      for _, o in ipairs(hs and hs.f == f and hs.list or {}) do
        local d = o.def or {}
        local r = math.rad(d.f or 0)
        local sx, sz = math.sin(r), math.cos(r)
        if o.kind == "stepslot" and not o.fixed then join({ cellAt(o.x - sx * 20, o.z - sz * 20), cellAt(o.x + sx * 28, o.z + sz * 28) })
        elseif o.kind == "climb" then join({ cellAt(o.x + sx * 13, o.z + sz * 13), cellAt(o.x - sx * (d.d or 20), o.z - sz * (d.d or 20)) })
        elseif o.kind == "water" and o.alive ~= false then
          local list, R0 = {}, (d.r or 24) + 10
          for a = 0, 330, 30 do list[#list + 1] = cellAt(o.x + math.sin(math.rad(a)) * R0, o.z + math.cos(math.rad(a)) * R0) end
          -- league3: an OUTLINE pool (poly + holes, hm/HmSurf): its shores are along the outline (each vertex 10 u outward)
          -- and round each island (each hole vertex 10 u inward) - the ring above misses a lake's islets and far shores
          local function ring(P, out)
            local cx, cz, n = 0, 0, 0
            for _, v in ipairs(P) do local vx, vz = v.x or v[1], v.z or v[2]; if vx and vz then cx, cz, n = cx + vx, cz + vz, n + 1 end end
            if n == 0 then return end
            cx, cz = cx / n, cz / n
            for _, v in ipairs(P) do
              local vx, vz = v.x or v[1], v.z or v[2]
              if vx and vz then
                local dx, dz = vx - cx, vz - cz
                local l = math.sqrt(dx * dx + dz * dz); if l < 1e-6 then l = 1 end
                local s = out and 10 or -10
                list[#list + 1] = cellAt(vx + dx / l * s, vz + dz / l * s)
              end
            end
          end
          if type(d.poly) == "table" then ring(d.poly, true) end
          for _, hole in ipairs(type(d.holes) == "table" and d.holes or {}) do ring(hole, false) end
          join(list)
        end
      end
    end
  end
  do -- jump1: WES's JUMP (plus/jump): a jump room's levels / a road's jump blocks are reached by jumping (tests/colosseum_jump1_test.lua walks every jump) - their tops join the way in's component (GATED, by design)
    local def = f.rec and f.rec.plusRoom
    local tops = {}
    for _, l in ipairs(def and def.jump and def.jump.levels or {}) do tops[#tops + 1] = { (l[1] + l[3]) / 2, (l[2] + l[4]) / 2 } end
    local JB = package.loaded["src.colosseum.plus.jump.JumpBlocks"]
    if JB and JB.cur and JB.cur.blocks and def and def.jump then for _, b in ipairs(JB.cur.blocks) do tops[#tops + 1] = { b.x, b.z } end end
    if #tops > 0 then
      local function cellAt(x, z) local ci, cj = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5); for r = 0, 3 do for di = -r, r do for dj = -r, r do local k = (cj + dj) * nx + ci + di; if ci + di >= 0 and ci + di < nx and cj + dj >= 0 and cj + dj < nz and compO[k] then return k end end end end end
      local anyGood
      for k, c in pairs(compO) do if goodO[c] then anyGood = c; break end end
      for _, t in ipairs(tops) do local k = cellAt(t[1], t[2]); if k and anyGood then goodO[compO[k]] = true end end
    end
  end
  -- roadhm2: the SURF-REACH rule (rules.surfReach; KYOGRE r11's whirl_shoals): an entry ON a water collider is a SURF arrival;
  -- the water joined to it and the land that water touches are reached by SURF (GATED / INFO, by design)
  local surfR, surfComp = nil, {}
  local function surfAt(x, z, rad)
    if not surfR then return false end
    local ci, cj = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5)
    local n = math.ceil(rad / C) + 1
    for di = -n, n do for dj = -n, n do
      local ii, jj = ci + di, cj + dj
      local k = jj * nx + ii
      if ii >= 0 and jj >= 0 and ii < nx and jj < nz and ((ii * C + X0 - x) ^ 2 + (jj * C + Z0 - z) ^ 2) <= rad * rad and (surfR[k] or (compO[k] and surfComp[compO[k]])) then return true end
    end end
    return false
  end
  do
    local wetB = {}
    for _, b in ipairs(blk) do if b.id:match("^surf_") then wetB[#wetB + 1] = b end end
    if #wetB > 0 then
      local wetC = {}
      local function wet(k)
        local v = wetC[k]
        if v ~= nil then return v end
        local x, z = X0 + (k % nx) * C, Z0 + floor(k / nx) * C
        v = false
        for _, b in ipairs(wetB) do local qx, qz = HG.pushShape(b.s, x, z, 0.5); if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.01 then v = true; break end end
        wetC[k] = v
        return v
      end
      local seeds = {}
      for _, e in ipairs(entries or {}) do
        if type(e[1]) == "number" and type(e[3]) == "number" then
          local ci, cj = floor((e[1] - X0) / C + 0.5), floor((e[3] - Z0) / C + 0.5)
          for di = -2, 2 do for dj = -2, 2 do local ii, jj = ci + di, cj + dj; if ii >= 0 and jj >= 0 and ii < nx and jj < nz then local k = jj * nx + ii; if wet(k) then seeds[#seeds + 1] = k end end end end
        end
      end
      if #seeds > 0 then
        surfR = RULES.surfReach(nx, nz, wet, seeds)
        local nW = 0
        for k in pairs(surfR) do
          nW = nW + 1
          local i, j = k % nx, floor(k / nx)
          for di = -2, 2 do for dj = -2, 2 do local kk = (j + dj) * nx + i + di; if i + di >= 0 and i + di < nx and j + dj >= 0 and j + dj < nz and compO[kk] then surfComp[compO[kk]] = true end end end
        end
        L(("pA %s SURF arrival: %d wet cells joined to it"):format(room, nW))
      end
    end
  end
  local comp, good = compS, goodS
  local function reachable(x, z, y, rad, selfA, open)
    local comp, good = comp, good
    if open then comp, good = compO, goodO end
    local ci, cj = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5)
    local n = math.ceil(rad / C) + 1
    for di = -n, n do for dj = -n, n do
      local ii, jj = ci + di, cj + dj
      local k = jj * nx + ii
      if ii >= 0 and jj >= 0 and ii < nx and jj < nz and comp[k] and good[comp[k]] and ((ii * C + X0 - x) ^ 2 + (jj * C + Z0 - z) ^ 2) <= rad * rad and (not y or abs(Y[k] - y) <= 16) then return true end
    end end
    return false
  end
  -- the nearest walkable cell of the big walk with free cells all round (room for a person / crate): " -> free x,z y"
  local function nearestGood(x, z)
    local ci, cj = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5)
    for ring = 1, math.ceil((tonumber(os.getenv("NEARR") or "") or 160) / C) do
      local best, bd
      for di = -ring, ring do for dj = -ring, ring do
        if math.max(abs(di), abs(dj)) == ring then
          local ii, jj = ci + di, cj + dj
          local k = jj * nx + ii
          if ii > 0 and jj > 0 and ii < nx - 1 and jj < nz - 1 and comp[k] and good[comp[k]] then
            local ok2 = true
            for a2 = -2, 2 do for b2 = -2, 2 do local k2 = (jj + b2) * nx + ii + a2; if not (free[k2] and Y[k2] and abs(Y[k2] - Y[k]) < 3) then ok2 = false end end end
            local dd = di * di + dj * dj
            if ok2 and (not bd or dd < bd) then best, bd = k, dd end
          end
        end
      end end
      if best then return (" -> free %.0f,%.0f y%.0f (%.0f u)"):format(X0 + (best % nx) * C, Z0 + floor(best / nx) * C, Y[best], sqrt(bd) * C) end
    end
    return " -> no free cell within 160 u"
  end
  local nChecked = 0
  for _, t in ipairs(targets) do
    if t.x >= X0 and t.x <= X1 and t.z >= Z0 and t.z <= Z1 and not t.done then
      t.done = true; nChecked = nChecked + 1
      local y = t.y
      if y == nil and (t.kind == "find" or t.kind == "hidden") then y = fl(t.x, t.z, 3000, 6000) end -- polishwrap1: a find without y lies on the top floor (as the field seats it)
      -- FLOOR
      local fy, ft = fl(t.x, t.z, (y or 0) + 10, 20)
      local topY = fl(t.x, t.z, 3000, 6000)
      if t.kind ~= "door" or true then
        if not fy then F(room, t.kind, t.id, "FLOOR", ("no floor within 10 u of y %.0f (top floor %s) at %.0f,%.0f"):format(y or 0, topY and ("%.0f"):format(topY) or "NONE", t.x, t.z), RULES.inRockByDesign(t.kind) and "INFO" or nil)
        elseif not FC.walkable(ft) and t.kind ~= "prop" then F(room, t.kind, t.id, "FLOOR", ("floor under it is steep (ny %.2f) at %.0f,%.0f"):format(ft.ny or 0, t.x, t.z), RULES.inRockByDesign(t.kind) and "INFO" or nil)
        elseif topY and topY > fy + 14 and t.kind ~= "prop" then F(room, t.kind, t.id, "FLOOR", ("a floor %.0f u above it (under a ledge / inside rock?) at %.0f,%.0f"):format(topY - fy, t.x, t.z), RULES.inRockByDesign(t.kind) and "INFO" or nil) end
      end
      -- WALL (centre in the base walls)
      local wy = fy or y or 0
      dynOff()
      local okW, ox, oz = pcall(base.pushWalls, base, t.x, wy, t.z, t.kind == "prop" and 1 or 2.5, 17)
      dynOn()
      local push = okW and sqrt((ox - t.x) ^ 2 + (oz - t.z) ^ 2) or 0
      if push > 0.55 and t.kind ~= "prop" and os.getenv("BOXDBG") == "1" then
        for bi, bb in ipairs(base.boxes or {}) do
          local qx, qz = HG.pushShape(bb, t.x, t.z, 2.5)
          if (qx - t.x) ^ 2 + (qz - t.z) ^ 2 > 0.3 then
            local parts = {}
            for k, v in pairs(bb) do if type(v) ~= "table" and type(v) ~= "function" then parts[#parts + 1] = tostring(k) .. "=" .. (type(v) == "number" and ("%.0f"):format(v) or tostring(v)) end end
            table.sort(parts)
            L(("pA BOX %s %s box#%d %s"):format(room, tostring(t.id), bi, table.concat(parts, " ")))
          end
        end
      end
      -- (polishwrap1: a decorative prop set into a wall / rock / its building's own box is INFO; one you talk to / look at is a hit)
      if push > 0.55 and (t.kind == "find" or t.kind == "hidden") and push < 12 then -- (polishwrap1: a find's own small box / circle - every point just past it is free)
        local own = true
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local qx, qz = t.x + d[1] * (push + 1.5), t.z + d[2] * (push + 1.5)
          dynOff(); local okQ, px2, pz2 = pcall(base.pushWalls, base, qx, wy, qz, 2.5, 17); dynOn()
          if not okQ or (px2 - qx) ^ 2 + (pz2 - qz) ^ 2 > 0.25 then own = false end
        end
        if own then push = 0 end
      end
      if push > (t.kind == "prop" and 10 or 0.55) then F(room, t.kind, t.id, "WALL", ("centre inside a wall (pushed %.1f u) at %.0f,%.0f"):format(sqrt((ox - t.x) ^ 2 + (oz - t.z) ^ 2), t.x, t.z) .. nearestGood(t.x, t.z), ((t.kind == "prop" and not t.reach) or RULES.inRockByDesign(t.kind)) and "INFO" or nil) end
      -- PROP / WATER (other colliders over its centre)
      if t.kind ~= "prop" then
        for _, b in ipairs(blk) do
          local mine = (b.actor and b.actor == t.actor) or (t.id and (b.id == tostring(t.id) or b.id:find(tostring(t.id), 1, true)))
            or (t.kind:match("^obst") and b.gate and b.actor and b.actor.hmObstacle and b.actor.hmObstacle.id == t.id)
            -- (polishwrap1: a find in its own container - the crate / box prop standing on the find's spot)
            or ((t.kind == "find" or t.kind == "hidden") and b.actor and ((b.actor.x - t.x) ^ 2 + (b.actor.z - t.z) ^ 2) < 9)
          if not mine and (not b.y or abs(b.y - wy) < 17) then
            local qx, qz = HG.pushShape(b.s, t.x, t.z, 1)
            if (qx - t.x) ^ 2 + (qz - t.z) ^ 2 > 0.25 then
              local w = b.id:match("^surf_") or b.id:match("water") or b.id:match("deep") or b.id:match("lava")
              local bySurf = w and not RULES.inWaterByDesign(t.kind, t.id) and RULES.surfMeets(t.kind) and surfAt(t.x, t.z, 8) -- roadhm2: on the water joined to a SURF arrival
              F(room, t.kind, t.id, w and "WATER" or "PROP", "centre inside collider " .. b.id .. (bySurf and " (on the water joined to the SURF arrival: met by SURF)" or ""), (b.gate and "GATED") or ((w and (RULES.inWaterByDesign(t.kind, t.id) or bySurf)) and "INFO") or nil) -- polishwrap1: a door / find behind its own lock or gate = by design
            end
          end
        end
      else
        for _, b in ipairs(blk) do
          if b.id:match("^surf_") and not t.water then
            local qx, qz = HG.pushShape(b.s, t.x, t.z, 1)
            if (qx - t.x) ^ 2 + (qz - t.z) ^ 2 > 0.25 then F(room, t.kind, t.id, "WATER", "prop stands in water collider " .. b.id) end
          end
        end
      end
      -- REACH (people, finds, doors, signs)
      if t.reach and RULES.inWaterByDesign(t.kind, t.id) then F(room, t.kind, t.id, "REACH", "a way out over / under the water (SURF / DIVE)", "GATED") -- polishwrap1
      elseif t.reach then
        local rad = t.reach
        if not reachable(t.x, t.z, fy or y, rad, t.actor) then
          if reachable(t.x, t.z, fy or y, rad, t.actor, true) then F(room, t.kind, t.id, "REACH", ("reached once a play gate opens (puzzle gate / boulder / mound) at %.0f,%.0f"):format(t.x, t.z), "GATED")
          elseif surfAt(t.x, t.z, rad + 6) then F(room, t.kind, t.id, "REACH", ("reached by SURF from the room's SURF arrival at %.0f,%.0f"):format(t.x, t.z), "GATED") -- roadhm2
          elseif not reachable(t.x, t.z, nil, rad + 6, t.actor) then F(room, t.kind, t.id, "REACH", ("no free cell within %.0f u joined to the walk (at %.0f,%.0f)"):format(rad, t.x, t.z) .. nearestGood(t.x, t.z))
          else F(room, t.kind, t.id, "REACH", ("reachable only at another height (at %.0f,%.0f)"):format(t.x, t.z) .. nearestGood(t.x, t.z)) end
        end
      end
    end
  end
  return nChecked
end

-- road rooms: data positions are ROAD units (z along the segment); the field is in world units (road/RoadFrame)
function roadState() local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; return RP, RP and RP.state end
local function toW(x, z)
  local RP, st = roadState()
  local fr = st and st.rec == f.rec and (st.frame or (st.seg and st.seg.frame))
  if fr and x and z then return fr:toWorld(x, z) end
  return x, z
end
-- (the room set of a road is already in world units: RoadPatch converts it)
local function targetsOf(room)
  local set = pf:roomSet(f) or {}
  local T = {}
  local byId = {}
  for _, a in ipairs(f.npcs or {}) do if a.plusId then byId[a.plusId] = a end end
  for _, e in ipairs(set.npcs or {}) do if e.x and pf:cond(e.when, f) ~= false then
    local a = byId[e.id]
    local wx, wz = e.x, e.z
    T[#T + 1] = { kind = e.trainer and "trainer" or "npc", id = e.id, x = a and a.x or wx, y = a and a.y or e.y, z = a and a.z or wz, actor = a, reach = (type(e.across) == "number") and max(24, e.across + 8) or 24 }
  end end
  for _, e in ipairs(set.finds or {}) do if e.x and pf:cond(e.when, f) ~= false then local wx, wz = e.x, e.z; T[#T + 1] = { kind = e.hidden and "hidden" or "find", id = e.id, x = wx, y = e.y, z = wz, reach = 18 } end end
  for _, e in ipairs(set.props or {}) do if e.x and pf:cond(e.when, f) ~= false then
    local a = byId[e.id]
    local nm = tostring(e.piece or "") .. tostring(e.id)
    local wx, wz = e.x, e.z
    T[#T + 1] = { kind = "prop", id = e.id, x = a and a.x or wx, y = a and a.y or e.y, z = a and a.z or wz, actor = a, water = nm:match("lily") or nm:match("reed") or nm:match("water") or nm:match("boat") or nm:match("buoy") or nm:match("pier") or nm:match("jetty") or nm:match("dock") or nm:match("fount") or nm:match("raft") or nm:match("canoe") or nm:match("bridge") or nm:match("rock") or nm:match("bollard") or nm:match("pile") or nm:match("coral") or nm:match("kelp") or nm:match("skiff") or nm:match("weed"), -- (polishwrap1: sea rocks, bollards on a quay's rim; cpol2: a sunk skiff, seaweed)
      reach = (e.talk or e.look) and 20 or nil }
  end end
  for _, e in ipairs(set.obstacles or {}) do if e.x and pf:cond(e.when, f) ~= false then local wx, wz = e.x, e.z; T[#T + 1] = { kind = "obst:" .. tostring(e.kind), id = e.id, x = wx, y = e.y, z = wz, reach = (e.kind == "sign" or e.kind == "crack" or e.kind == "boulder" or e.kind == "lever") and 22 or nil } end end
  for _, d in ipairs(set.doors or {}) do if d.x and d.to and pf:cond(d.when, f) ~= false then local wx, wz = d.x, d.z; T[#T + 1] = { kind = "door", id = d.id, x = wx, y = d.y, z = wz, reach = (d.r or 12) + 8 } end end
  return T
end

do
  H.clock("13:00")
  local Road = nil
  for room in (((os.getenv("BR_ROOMS") or "") ~= "") and os.getenv("BR_ROOMS") or DEFAULT_A):gmatch("%S+") do
    local ok = enter(room, 1)
    if not ok then ok = enter(room, 2) end
    if not ok then F(room, "-", "-", "WARP", "not in room (" .. tostring(f.rec and f.rec.name) .. ")")
    else
      local def = f.rec.plusRoom
      local ents = f.rec.field and f.rec.field.entries or (def and def.entries) or {}
      local T = targetsOf(room)
      local road = def and def.segment ~= nil
      L(("pA ROOM %s targets %d road %s"):format(room, #T, tostring(road)))
      if not road then
        local g = def and def.ground
        local X0, Z0, X1, Z1
        if g and g.x0 then local so = HG.south(g); X0, Z0, X1, Z1 = g.x0 - 8, g.z0 - 8, g.x1 + 8, g.z1 + (so and so.porch or 0) + 8
        else local bm, bx = f.rec.bmin or { -400, 0, -400 }, f.rec.bmax or { 400, 0, 400 }; X0, Z0, X1, Z1 = bm[1], bm[3], bx[1], bx[3] end
        for _, t in ipairs(T) do X0, Z0, X1, Z1 = min(X0, t.x - 30), min(Z0, t.z - 30), max(X1, t.x + 30), max(Z1, t.z + 30) end
        local n = scanTargets(room, T, { X0, Z0, X1, Z1 }, ents)
        L(("pA %s checked %d"):format(room, n))
      else
        for i = 1, 300 do local RP, st = roadState(); if st and st.rec == f.rec and (st.frame or (st.seg and st.seg.frame)) then break end; wait(2) end
        do local RP, st = roadState(); if RP and st and RP.setMode then pcall(RP.setMode, st, "foot") end; L("pA road state " .. tostring(st and st.rec == f.rec)) end
        T = targetsOf(room)
        do local a, b = toW(0, 1000); L(("pA frame check: road 0,1000 -> world %.0f,%.0f"):format(a, b)) end
        -- clusters: teleport beside each unchecked target, let the chunks / people load, check a 700 u window
        local cap = 0
        for _, t0 in ipairs(T) do
          if not t0.done and cap < 80 then
            cap = cap + 1
            local p = f.player
            p.x, p.z = t0.x + 30, t0.z + 30
            local yy = f.coll and select(1, pcall(f.coll.floorAt, f.coll, p.x, p.z, 4000, 8000)) and f.coll:floorAt(p.x, p.z, 4000, 8000)
            if yy then p.y = yy end
            wait(40)
            for k = 1, 4 do if not busyNow() then break end; pcall(drive, "scanA", { choice = function(o) return #o end }, 300); wait(4) end
            do local RP, st = roadState(); local c = (st and st.coll) or f.coll; local okY, yy2 = pcall(c.floorAt, c, p.x, p.z, 4000, 8000); if okY and yy2 then p.y = yy2 end end
            wait(20)
            -- refresh live actor positions for the people of this window
            local byId = {}
            for _, a in ipairs(f.npcs or {}) do if a.plusId then byId[a.plusId] = a end end
            for _, t in ipairs(T) do local a = byId[t.id]; if a and not t.done then t.actor = a; t.x, t.y, t.z = a.x, a.y, a.z end end
            local W = 350
            for _, t in ipairs(T) do if not t.done and (t.y == nil or t.kind == "door") then local okY, yy3 = pcall(f.coll.floorAt, f.coll, t.x, t.z, 4000, 8000); if okY and yy3 and (t.y == nil or abs((t.y or 0) - yy3) > 60) then t.y = yy3 end end end
            -- offroad3: a teleport past a road's END GATE hands Wes to the next town (the road state is released) and every later
            -- probe then ran in that town ("no floor" everywhere: road_r4's well-cave door, OFFROAD r2). Re-enter the road; this
            -- cluster's targets (beyond the gate) are recorded as INFO instead of probed in the wrong room.
            local lostRoad = false
            do local RPx, stx = roadState(); if not (stx and stx.rec == f.rec) then
              lostRoad = true
              L(("pA %s road state lost after the teleport to %.0f,%.0f (room now %s): re-entering"):format(room, t0.x, t0.z, tostring(f.rec and f.rec.name)))
              for _, t in ipairs(T) do if not t.done and (t.x - t0.x) ^ 2 + (t.z - t0.z) ^ 2 < W * W then t.done = true; F(room, t.kind, t.id, "SKIP", ("the probe teleport to %.0f,%.0f left the road (end gate hand-off)"):format(t.x, t.z), "INFO") end end
              enter(room, 1)
              for i = 1, 300 do local RP2, st2 = roadState(); if st2 and st2.rec == f.rec and (st2.frame or (st2.seg and st2.seg.frame)) then break end; wait(2) end
              do local RP2, st2 = roadState(); if RP2 and st2 and RP2.setMode then pcall(RP2.setMode, st2, "foot") end end
            end end
            local n = lostRoad and 0 or scanTargets(room, T, { t0.x - W, t0.z - W, t0.x + W, t0.z + W }, ents)
            L(("pA %s cluster at %.0f,%.0f checked %d"):format(room, t0.x, t0.z, n))
          end
        end
      end
    end
  end
  local fh = io.open(OUT .. "scan.tsv", "w")
  fh:write("room\tkind\tid\tcheck\tsev\tdetail\n")
  for _, r in ipairs(rows) do fh:write(r, "\n") end
  fh:close()
  L("pA DONE " .. #rows .. " rows")
  return true
end

