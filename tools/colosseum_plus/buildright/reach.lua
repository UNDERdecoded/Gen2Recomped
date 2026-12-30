-- cprail1 (CPLUS-RAILFIX-1, 2026-12-29): the build-right "reach" audit - can everything we put into a DISC room be reached on foot
-- from the room's own arrival spots WITHOUT touching a way out? (user: Phenac's rail office stood outside the city's exit plane:
-- walking there opened the travel / drive menu.)
-- For every room of BR_ROOMS (default = every disc room with an overlay) the walkable cells are flooded out from all of the
-- disc's arrival spots, once on the disc's own collision and once with our colliders; a cell that touches a walk-into plane
-- (a warp, the world map, a lift, or a room function - the towns' exits are room functions) is never entered.
--   reach.tsv        room, id, kind, grade, x, z, nearest reached cell, why
--     OUT    only reachable by crossing a walk-into plane (HIGH; the plane's id and row are named)
--     CUT    not reachable at all on the disc's own ground (HIGH)
--     SHUT   reachable on the disc's ground, shut off by our own colliders with every state at once (MED)
--   reach_rooms.tsv  one row per room: things checked, HIGH, MED, the walk-into planes met
-- Checked: every + person, trigger, door and find of the room's set, the spots + doors elsewhere set Wes on (`to.at`), the rail
-- line's arrival spots and the quests' markers there. REACH_LIVE=1 = only what the save shows. FIXTURES: warps, forced conditions.
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT
local FC = require("src.colosseum.field.FieldCollision")
local HG = require("src.colosseum.plus.hm.HmGround")
local C, STEP_Y, MAXN = 4, 10, 220
local TALK, NEAR = 18, 9
if os.getenv("REACH_LIVE") ~= "1" then pf.cond = function() return true end; pf.condWhy = function() return nil end end
pf.idle = function() return false end
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end
local content = pf:content()
local out = io.open(OUT .. "reach.tsv", "wb")
out:write("room\tid\tkind\tgrade\tx\tz\tnearest\twhy\n")
local sumf = io.open(OUT .. "reach_rooms.tsv", "wb")
sumf:write("room\tchecked\tHIGH\tMED\tplanes\n")

local function auditRoom(room)
  if not (f.rec and f.rec.name == room) then pcall(H.warpTo, room, 1); H.unbox() end
  if H.busyNow() then pcall(H.drive, "reach", { choice = function(o) return #o end }, 2000); H.settle(150) end
  if not (f.rec and f.rec.name == room) then L("reach " .. room .. " warp failed"); out:write(room .. "\tWARP\t-\tHIGH\t-\t-\t-\tnot in room\n"); return end
  pf.dirty = true
  wait(60)
  local base = f.coll.hmBase or f.coll
  local PR, PH = f.player.radius or 4, f.player.height or 17
  -- a wall that stands exactly on a trigger plane is a gate / door the disc's scripts switch (Pyrite's story gate at the way
  -- out): open here - the plane itself still counts when it is a way out
  local function box(P)
    local b = { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 }
    for _, t in ipairs(P.tris) do for v = 0, 2 do for q = 1, 3 do local s = t[v * 3 + q] + ((q == 1 and P.dx or q == 2 and P.dy or P.dz) or 0)
      b[q], b[q + 3] = math.min(b[q], s), math.max(b[q + 3], s) end end end
    return b
  end
  local slots = base.slots or {} -- cpmap4: our own rooms' ground (hm/HmGround) has no disc collision slots: every + room stopped here
  local allWalls, kept, gates = slots[2], {}, {}
  for _, P in ipairs(slots[3] or {}) do gates[#gates + 1] = box(P) end
  for _, P in ipairs(allWalls or {}) do
    local b, same = box(P), false
    for _, g in ipairs(gates) do local d = 0; for q = 1, 6 do d = math.max(d, math.abs(b[q] - g[q])) end; if d < 1.5 then same = true end end
    if not same then kept[#kept + 1] = P end
  end
  slots[2] = kept
  H.restoreWalls = function() slots[2] = allWalls end
  -- the walk-into planes
  local rowOf = {}
  for _, k in ipairs(f.rec.field and f.rec.field.links or {}) do
    if k.m == 1 or k.k == "lift" then rowOf[k.t] = ("%s%s"):format(tostring(k.k), k.to and (">" .. tostring(k.to)) or k.fn and ("#" .. tostring(k.fn)) or "") end
  end
  -- the step (x0, z0) -> (x1, z1) as the game tests it (field/Cross69): a walk-into plane runs when the move crosses it from its front
  local W68 = require("src.colosseum.field.Walk68")
  local function plane(x0, y0, z0, x1, y1, z1)
    for id in pairs(rowOf) do if W68.crossed(base, id, x0, y0, z0, x1, y1, z1) then return id end end
  end
  local ox, oz = f.player.x, f.player.z
  local function key(i, j) return (i + 1000) * 4096 + (j + 1000) end
  local function pos(i, j) return ox + i * C, oz + j * C end
  local function cellOf(x, z) return math.floor((x - ox) / C + 0.5), math.floor((z - oz) / C + 0.5) end
  -- our blocked cells
  local B = {}
  local solid = {}
  for id, s in pairs(f.coll.dyn or {}) do solid[#solid + 1] = { tostring(id), s } end
  for _, o in ipairs(solid) do
    local s = o[2]
    local x0, z0, x1, z1
    if s.r then x0, z0, x1, z1 = s.x - s.r, s.z - s.r, s.x + s.r, s.z + s.r else x0, z0, x1, z1 = s[1], s[2], s[3], s[4] end
    if x0 and x1 then
      local i0, j0 = cellOf(x0 - PR, z0 - PR)
      local i1, j1 = cellOf(x1 + PR, z1 + PR)
      for i = i0, i1 do for j = j0, j1 do
        local x, z = pos(i, j)
        local qx, qz = HG.pushShape(s, x, z, PR)
        if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.16 then B[key(i, j)] = o[1] end
      end end
    end
  end
  local function stand(i, j, y)
    local x, z = pos(i, j)
    local ok, fy, t = pcall(base.floorAt, base, x, z, y + STEP_Y, STEP_Y * 2)
    if not ok or not fy or math.abs(fy - y) > STEP_Y or (t and not FC.walkable(t)) then return nil end
    local px, pz = base:pushWalls(x, fy, z, PR, PH)
    if (px - x) ^ 2 + (pz - z) ^ 2 > 0.16 then return nil end
    return fy
  end
  -- the walls stop a move from their front side only (field/Walls58): a step through one from its front never happens; the
  -- ground behind them counts when there is a way round (or a way in from the back)
  local G, walls = 32, {}
  for _, P in ipairs(slots[2] or {}) do for _, t in ipairs(P.tris) do if math.abs(t.ny) < 0.9 then
    local dx, dz = P.dx or 0, P.dz or 0
    for gi = math.floor((math.min(t[1], t[4], t[7]) + dx) / G), math.floor((math.max(t[1], t[4], t[7]) + dx) / G) do
      for gj = math.floor((math.min(t[3], t[6], t[9]) + dz) / G), math.floor((math.max(t[3], t[6], t[9]) + dz) / G) do
        local k = gi .. "," .. gj
        local l = walls[k]; if not l then l = {}; walls[k] = l end
        l[#l + 1] = { t, dx, P.dy or 0, dz }
      end
    end
  end end end
  local function wallHit(x0, y0, z0, x1, y1, z1)
    local a, b = math.floor(x0 / G) .. "," .. math.floor(z0 / G), math.floor(x1 / G) .. "," .. math.floor(z1 / G)
    for n = 1, a == b and 1 or 2 do
      for _, w in ipairs(walls[n == 1 and a or b] or {}) do
        for _, h in ipairs({ 5.5, 8.5, 12 }) do
          local hit, dn = W68.seg(x0, y0 + h, z0, x1, y1 + h, z1, w[1], w[2], w[3], w[4])
          if hit and dn < 0 then return true end
        end
      end
    end
    return false
  end
  local memo = {}
  local function standM(i, j, y)
    local k = key(i, j) .. ":" .. math.floor(y / 5)
    local v = memo[k]
    if v == nil then v = stand(i, j, y) or false; memo[k] = v end
    return v or nil
  end
  local met = {}
  -- mode: planes = stop at the walk-into planes, ours = stop at our colliders. The arrival spots themselves always count
  local function flood(planes, ours)
    local Y, q, h, stop = {}, {}, 1, {}
    for _, e in ipairs(f.rec.field and f.rec.field.entries or {}) do
      local ci, cj = cellOf(e[1], e[3])
      local bd, bi, bj, by
      for di = -5, 5 do for dj = -5, 5 do
        local d = di * di + dj * dj
        if not bd or d < bd then
          local fy = standM(ci + di, cj + dj, e[2])
          if fy and not (ours and B[key(ci + di, cj + dj)]) then bd, bi, bj, by = d, ci + di, cj + dj, fy end
        end
      end end
      if bi and not Y[key(bi, bj)] then Y[key(bi, bj)] = by; q[#q + 1] = { bi, bj } end
    end
    while q[h] do
      local c = q[h]; h = h + 1
      local y = Y[key(c[1], c[2])]
      for n = 0, 3 do
        local i, j = c[1] + (n == 0 and 1 or n == 1 and -1 or 0), c[2] + (n == 2 and 1 or n == 3 and -1 or 0)
        local k = key(i, j)
        if not Y[k] and math.abs(i) < MAXN and math.abs(j) < MAXN and not (ours and B[k]) then
          local fy = standM(i, j, y)
          if fy then
            local pl
            local px, pz = pos(c[1], c[2])
            local x, z = pos(i, j)
            if planes then pl = plane(px, y, pz, x, fy, z) end
            if wallHit(px, y, pz, x, fy, z) then
            elseif pl then stop[pl] = true; met[pl] = true else Y[k] = fy; q[#q + 1] = { i, j } end
          end
        end
      end
      if h % 1200 == 0 then wait(1) end
    end
    return Y, stop, #q
  end
  local free, stops, nFree = flood(true, false)
  H.reached = function(x, z) local i, j = cellOf(x, z); return free[key(i, j)] end -- (for a kit's plan of the room)
  local withUs = flood(true, true)
  local all = flood(false, false)
  local function reached(Y, x, y, z, hw, hd)
    local best
    local i0, j0 = cellOf(x - hw, z - hd)
    local i1, j1 = cellOf(x + hw, z + hd)
    for i = i0, i1 do for j = j0, j1 do
      local fy = Y[key(i, j)]
      if fy and (not y or math.abs(fy - y) < 14) then
        local px, pz = pos(i, j)
        local dx, dz = math.max(0, math.abs(px - x) - hw), math.max(0, math.abs(pz - z) - hd)
        if dx <= C / 2 and dz <= C / 2 then local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2); if not best or d < best then best = d end end
      end
    end end
    return best
  end
  local nC, nH, nM = 0, 0, 0
  -- townfit5: on a floor the room's own collision has not got (walked in the app: Wes stands at -15,25,-207 on the Under's docked saucer)
  local MOVING = { ["M4_out|dh1_station"] = true }
  local function test(id, kind, x, y, z, hw, hd)
    if not (x and z) or MOVING[room .. "|" .. tostring(id)] then return end
    nC = nC + 1
    local a = reached(free, x, y, z, hw, hd)
    local grade, why
    if not a then
      if reached(all, x, y, z, hw, hd) then
        local t = {}
        for p in pairs(stops) do t[#t + 1] = p .. "=" .. rowOf[p] end
        table.sort(t)
        grade, why = "HIGH", "OUT past a walk-into plane (" .. table.concat(t, " ") .. ")"
      else grade, why = "HIGH", "CUT no walkable ground of the arrivals reaches it" end
      -- cpmap4: our own rooms are locked on purpose (HM walls, surf, gates, tides, lifts): this walk knows none of them, so a
      -- place behind one is LOCKED (to read, not a fault); a room without any such thing keeps its HIGH
      if not base.slots and H.locks ~= "" then grade, why = "INFO", "LOCKED behind the room's own ways: " .. H.locks end
    elseif not reached(withUs, x, y, z, hw, hd) then
      local seen, t = {}, {}
      local i0, j0 = cellOf(x - hw, z - hd)
      local i1, j1 = cellOf(x + hw, z + hd)
      for i = i0, i1 do for j = j0, j1 do local b = B[key(i, j)]; if b and not seen[b] then seen[b] = true; t[#t + 1] = b end end end
      grade, why = "MED", "SHUT by " .. table.concat(t, ","):sub(1, 160)
    end
    if grade then
      if grade == "HIGH" then nH = nH + 1 elseif grade == "MED" then nM = nM + 1 end
      out:write(("%s\t%s\t%s\t%s\t%.0f\t%.0f\t%s\t%s\n"):format(room, tostring(id), kind, grade, x, z, a and ("%.0f"):format(a) or "-", why)); out:flush()
    end
  end
  local set = pf:roomSet(f) or {}
  do -- cpmap4: what the room itself shuts or carries Wes over
    local seen, t = {}, {}
    local function add(k) if k and not seen[k] then seen[k] = true; t[#t + 1] = k end end
    for _, o in ipairs(set.obstacles or {}) do if o.kind and o.kind ~= "sign" then add(tostring(o.kind)) end end
    local pr = f.rec.plusRoom or {}
    for _, k in ipairs({ "ocean", "lava", "water", "lifts", "climbs", "jumps", "jump", "deep", --[[ cpmap5: the jump rooms, the deep labs' shutters ]] "ladders" }) do if pr[k] or (pr.ground or {})[k] then add(k) end end
    table.sort(t); H.locks = table.concat(t, ",")
  end
  for _, e in ipairs(set.npcs or {}) do local a5 = e.across and math.max(30, tonumber(e.across) or 0) or TALK; test(e.id, "npc", e.x, e.y, e.z, a5, a5) end -- cpmap5: a deep counter's own reach
  for _, e in ipairs(set.triggers or {}) do test(e.id, "trigger", e.x, e.y, e.z, (e.w or 2 * (e.r or 6)) / 2 + 4, (e.d or 2 * (e.r or 6)) / 2 + 4) end
  for _, e in ipairs(set.doors or {}) do test(e.id, "door", e.x, e.y, e.z, (e.r or 8) + 3, (e.r or 8) + 3) end
  for _, e in ipairs(set.obstacles or {}) do if e.look or e.script then test(e.id, "object", e.x, e.y, e.z, TALK, TALK) end end
  for _, e in ipairs(set.finds or {}) do test(e.id, "find", e.x, e.y, e.z, TALK, TALK) end
  for _, group in ipairs({ content.rooms or {}, content.overlays or {} }) do
    for from, r in pairs(group) do
      for _, d in ipairs(type(r) == "table" and r.doors or {}) do
        if d.to and d.to.room == room and d.to.at then test(tostring(from) .. ":" .. tostring(d.id), "arrive", d.to.at[1], nil, d.to.at[2], NEAR, NEAR) end
      end
    end
  end
  for _, s in ipairs(require("src.colosseum.plus.railbike.RailLine").STATIONS) do
    if s.room == room then test("rail:" .. s.id, "arrive", s.at[1], nil, s.at[2], 3, 3) end
  end
  for qid, q in pairs(content.quests or {}) do
    if type(q) == "table" then
      if type(q.where) == "table" and q.where.room == room then test("quest:" .. qid, "marker", q.where.x, nil, q.where.z, 24, 24) end
      for _, s in ipairs(type(q.steps) == "table" and q.steps or {}) do
        if type(s.where) == "table" and s.where.room == room then test("quest:" .. qid .. "." .. tostring(s.id), "marker", s.where.x, nil, s.where.z, 24, 24) end
      end
    end
  end
  local t = {}
  for p in pairs(met) do local e = base:triggerList()[p]; t[#t + 1] = ("%d=%s@%.0f,%.0f"):format(p, rowOf[p], e and e.center[1] or 0, e and e.center[3] or 0) end
  table.sort(t)
  sumf:write(("%s\t%d\t%d\t%d\t%s\n"):format(room, nC, nH, nM, table.concat(t, " "))); sumf:flush()
  L(("reach: %s checked %d HIGH %d MED %d (%d cells)"):format(room, nC, nH, nM, nFree))
end

local rooms = os.getenv("BR_ROOMS") or ""
if not rooms:find("%S") then
  local t = {}
  for r in pairs(content.overlays or {}) do t[#t + 1] = r end
  table.sort(t); rooms = table.concat(t, " ")
end
for room in rooms:gmatch("%S+") do
  local ok, e = pcall(auditRoom, room)
  if H.restoreWalls then H.restoreWalls(); H.restoreWalls = nil end
  if not ok then L("reach ERROR " .. room .. " " .. tostring(e)); out:write(room .. "\tERROR\t-\tHIGH\t-\t-\t-\t" .. tostring(e):gsub("%s+", " ") .. "\n") end
end
out:close(); sumf:close()
