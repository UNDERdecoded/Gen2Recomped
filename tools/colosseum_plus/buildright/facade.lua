-- townfit4 (CPLUS-TOWNFIT-4, 2026-12-29): the build-right "facade" audit - is the whole FRONT of every + building free?
-- (user: "make sure if a building is in a wall its rotated so its entrance is fully accessible")
-- RULE: a building may stand in a wall or a bank with its back and sides only. Its front - door, frame, steps, sign - and a
-- strip before it as wide as the front and DEEP u deep stay free of walls, banks, holes, props and people, in every quest
-- state; the door can be walked to from the room's arrival and is on the picture of the game's own camera.
-- Every + `when` is forced true, so the pieces of ALL quest states stand there at once.
--   facade.tsv   one row per building door: room, building, x, y, z, faces, front w, strip % free, door part % free,
--                left / right = how many u of the front's two ends are cut, door % seen, reach, grade, what is in the way
--     HIGH  the door part (door + frame + 3 u, DOORDEEP deep) is not free, a wall or bank cuts END_U or more off an end of the
--           front, or there is no way to the door
--     MED   the strip is less than STRIP_OK % free, or the walking camera sees under SEEN_OK % of the door
-- Env: BR_ROOMS (default = every room with buildings); FACADE_SHOTS=1 keeps the walking-camera and the straight-on frames;
--      FACADE_SEEN=0 skips the camera part; FACADE_IDS="gym4 i2_gate" = these buildings only.
-- FIXTURES: warps, forced conditions, Wes set down before the doors. Nothing is moved.
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT
local FC = require("src.colosseum.field.FieldCollision")
local HG = require("src.colosseum.plus.hm.HmGround")
local WI = require("src.colosseum.plus.polish.WallIn1")
local DH = require("src.colosseum.plus.polish.DoorHall")
local B = require("src.colosseum.plus.assets.Buildings")
local DEEP, DOORDEEP, END_U, STRIP_OK, SEEN_OK = 16, 16, 3, 85, 45
local BANK, HOLE = 3.5, 6      -- the ground this far over the sill is a bank, this far under it a drop
local SHOTS, SEEN = os.getenv("FACADE_SHOTS") == "1", os.getenv("FACADE_SEEN") ~= "0"
local only
if (os.getenv("FACADE_IDS") or "") ~= "" then only = {}; for id in os.getenv("FACADE_IDS"):gmatch("%S+") do only[id] = true end end

-- every `when` true - but only once a room has settled: forced during the arrival it starts every story scene of that room,
-- whose scenes and maps then stand before the camera (that, too, read as "0% seen")
local liveCond, liveWhy, liveIdle = pf.cond, pf.condWhy, pf.idle
local function force(on)
  if on then pf.cond = function() return true end; pf.condWhy = function() return nil end; pf.idle = function() return false end
  else pf.cond, pf.condWhy, pf.idle = liveCond, liveWhy, liveIdle end
end
local runner = H.plus.runner
local liveStart = runner.start
runner.start = function() return false end
if f.events then f.events.openMap = function() end end -- (Wes set down on a town's way out opens the world map: it stayed over every later picture)
-- nothing over the picture: a menu / the map closed, a scene played out -> true when the field itself is on screen
local function clear()
  for _ = 1, 8 do
    local HB = package.loaded["src.colosseum.plus.ux.HudBlock"]
    local SC = package.loaded["src.colosseum.plus.polish.SceneClearA"]
    local okU, up = pcall(function() return HB and HB.up(f) end)
    local okS, sc = pcall(function() return SC and SC.sceneOn(f) end)
    up, sc = okU and up, okS and sc
    if not up and not sc and not H.busyNow() then return true end
    if up then H.key("escape", 30) else pcall(H.drive, "facade", { choice = function(o) return #o end }, 900); wait(20) end
  end
  return false
end
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end
pcall(function() require("src.colosseum.plus.scene.SceneTour").OFF = true end)
pcall(function() require("src.colosseum.plus.weather.Weather2").OFF = true end)

pcall(H.clock, os.getenv("CLOCK") or "13:00") -- (by day: a night picture is too dark to tell the door from the wall)

local out = assert(io.open(OUT .. "facade.tsv", "w"))
out:write("room\tbuilding\tx\ty\tz\tfaces\tfront_w\tstrip\tdoorway\tleft\tright\tseen\treach\tgrade\tin_the_way\n")

local function rooms()
  local s = os.getenv("BR_ROOMS") or ""
  local t = {}
  if s ~= "" then for r in s:gmatch("%S+") do t[#t + 1] = r end; return t end
  local c = pf:content() or {}
  local function has(o) for _, d in ipairs(o.doors or {}) do if d._bld and type(d.look) == "table" then return true end end end
  for k, o in pairs(c.overlays or {}) do if has(o) then t[#t + 1] = k end end
  for k, o in pairs(c.rooms or {}) do if has(o) then t[#t + 1] = k end end
  table.sort(t)
  return t
end

-- (a minimised window draws nothing: no frame, an old f.viewProj - the "0% late in long runs" of sightline too. Bring it back)
local restored = 0
local function grab()
  local img
  for _ = 1, 4 do
    if love.window.isMinimized() or not love.graphics.isActive() then
      love.window.restore(); restored = restored + 1; wait(20)
    end
    wait(1)
    love.graphics.captureScreenshot(function(i) img = i end)
    for _ = 1, 15 do wait(1); if img then return img end end
  end
  L("facade: no picture (window active " .. tostring(love.graphics.isActive()) .. ")")
end
local function save(img, name) if img then local fh = io.open(OUT .. name, "wb"); if fh then fh:write(img:encode("png"):getString()); fh:close() end end end
-- the door's four corners on the picture; a point-in-quad test
local function quad(o)
  local vp, q = f.viewProj, {}
  for i, c in ipairs({ { -1, 0 }, { 1, 0 }, { 1, 1 }, { -1, 1 } }) do
    local x, z = DH.toWorld(o, c[1] * o.w / 2, 0.5)
    local y = o.y + c[2] * o.h
    local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
    if w <= 0.01 then return nil end
    q[i] = { ((vp[1] * x + vp[2] * y + vp[3] * z + vp[4]) / w * 0.5 + 0.5) * love.graphics.getWidth(),
      (0.5 - (vp[5] * x + vp[6] * y + vp[7] * z + vp[8]) / w * 0.5) * love.graphics.getHeight() }
  end
  return q
end
local function inQuad(q, x, y)
  local pos, neg
  for i = 1, 4 do
    local a, b = q[i], q[i % 4 + 1]
    local s = (b[1] - a[1]) * (y - a[2]) - (b[2] - a[2]) * (x - a[1])
    if s > 0 then pos = true elseif s < 0 then neg = true end
  end
  return not (pos and neg)
end
-- share of the door that is on the picture: the pixels of its quad that change when the doors are not drawn
local function seen(o)
  local a = grab() -- (first: it brings a minimised window back, so f.viewProj is this view's)
  if a then a = grab() end
  local q = quad(o)
  if not q then return a and 0 or -1, a end
  DH.skip = true; wait(3); local b = grab(); DH.skip = false; wait(3)
  if not (a and b) then return -1, a end
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for _, p in ipairs(q) do x0, y0, x1, y1 = math.min(x0, p[1]), math.min(y0, p[2]), math.max(x1, p[1]), math.max(y1, p[2]) end
  local n, c = 0, 0
  for y = math.floor(y0), math.ceil(y1) do for x = math.floor(x0), math.ceil(x1) do
    if inQuad(q, x, y) then
      n = n + 1
      if x >= 0 and y >= 0 and x < a:getWidth() and y < a:getHeight() then
        local r1, g1, b1 = a:getPixel(x, y)
        local r2, g2, b2 = b:getPixel(x, y)
        if math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2) > 0.06 then c = c + 1 end
      end
    end
  end end
  return n > 40 and math.floor(100 * c / n + 0.5) or 0, a
end

local nAll, nHigh, nMed = 0, 0, 0
for _, room in ipairs(rooms()) do
  force(false); clear()
  pcall(H.warpTo, room, 1); H.unbox() -- (always: a save beside a disc door would walk in)
  if H.busyNow() then pcall(H.drive, "facade", { choice = function(o) return #o end }, 2000); H.settle(150) end
  clear()
  if not (f.rec and f.rec.name == room) then pcall(H.warpTo, room, 1); clear() end
  force(true)
  if not (f.rec and f.rec.name == room) then out:write(room .. "\t-\t-\t-\t-\t-\t-\t-\t-\t-\t-\t-\t-\tHIGH\twarp failed\n"); L("facade " .. room .. " warp failed")
  else
    pf.dirty = true; wait(60)
    local base = f.coll.hmBase or f.coll
    f.coll.triggers = function() return {} end -- FIXTURE: Wes set down by a disc door must not go in (this room's copy only)
    local set = pf:roomSet(f) or {}
    local shells = {}
    for _, p in ipairs(set.props or {}) do if p._bld and p.id == B.PREFIX .. tostring(p._bld) then shells[p._bld] = p end end
    -- (a room of our own keeps its walls and our colliders in one: the walls alone = with the colliders put aside)
    local function wallPush(x, y, z, r, h)
      local keep = base.dyn
      base.dyn = {}
      local px, pz = base:pushWalls(x, y, z, r, h)
      base.dyn = keep
      return px, pz
    end
    -- the way to a door: the walkable cells from the spot before it, outward until the arrival or OPEN cells are met
    local C, OPEN = 3, 4500
    local sx, sz = f.player.x, f.player.z
    local function key(i, j) return (i + 2000) * 8192 + j + 2000 end
    -- (the room itself and the buildings: an HM barrier or a crowd of another quest state is no missing way - that is "walkway"'s job)
    local blds = {}
    for id, s in pairs(f.coll.dyn or {}) do if tostring(id):find(B.PREFIX, 1, true) then blds[#blds + 1] = s end end
    local function flood(dx, dy, dz)
      local q, h, Y = { { 0, 0 } }, 1, { [key(0, 0)] = dy }
      while q[h] do
        if #q > OPEN then return "yes", #q end
        local c = q[h]; h = h + 1
        local y = Y[key(c[1], c[2])]
        for _, n in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local i, j = c[1] + n[1], c[2] + n[2]
          local k = key(i, j)
          if Y[k] == nil then
            local x, z = dx + i * C, dz + j * C
            local ok, fy, t = pcall(f.coll.floorAt, f.coll, x, z, y + 10, 1)
            if ok and type(fy) == "number" and math.abs(fy - y) <= 10 and (not t or type(t) ~= "table" or not t.ny or FC.walkable(t)) then
              local px, pz = wallPush(x, fy, z, 3, 17)
              for _, s in ipairs(blds) do px, pz = HG.pushShape(s, px, pz, 3) end
              if (px - x) ^ 2 + (pz - z) ^ 2 < 0.1 then
                if (x - sx) ^ 2 + (z - sz) ^ 2 < 36 then return "yes", #q end
                Y[k] = fy; q[#q + 1] = { i, j }
              end
            end
          end
        end
        if h % 1200 == 0 then wait(1) end
      end
      return "no", #q
    end
    for _, d in ipairs(set.doors or {}) do
      local o = d._bld and DH.frameOf(d)
      if o and not (only and not only[d._bld]) then
        local sh = shells[d._bld] or {}
        local W = sh.kit and sh.kit.w
        if not W and sh.piece then W = B.dims({ kit = sh.piece:match("%.(.+)$") }, B.style(sh.piece:match("^bk_([%w_]-)%."))) end
        W = W or (o.w + 2) -- (a door in a room's own wall: no front of its own beside it)
        local at = sh.kit and type(sh.kit.door) == "table" and sh.kit.door.at or 0
        local u0, u1 = -W / 2 - at, W / 2 - at
        -- ours of all states: solid shapes and people that are not this building's own
        local own = B.PREFIX .. tostring(d._bld)
        local ours = {}
        for id, s in pairs(f.coll.dyn or {}) do
          local nm = tostring(id):gsub("^piece_", ""):gsub("_c%d+$", ""):gsub("_b%d+$", "")
          if nm ~= own and not nm:find("^" .. own .. "_p%d+$") and not nm:find("^" .. own .. "_door") then ours[#ours + 1] = { nm, s } end
        end
        for _, a in ipairs(f.npcs or {}) do if a.x and (a.radius or 0) > 0 and a ~= f.player and math.abs((a.y or 0) - o.y) < 20 then
          local nm = tostring(a.plusId or a.name or "disc person")
          -- (a person of the disc's walks about and is never moved: "npcrows" keeps our things off their spots)
          if nm ~= own and not nm:find("^" .. own .. "_") and not a.hmObstacle and (a.plusId or a.plus) then ours[#ours + 1] = { nm, { x = a.x, z = a.z, r = a.radius } } end
        end end
        local why = {}
        -- the sill: the ground right before the door (a room with sculpted ground lies some u over the plan's 0); the live shell's own
        -- height tells whether the building was lifted with it or stands sunk in it
        local sill, sunk = o.y, 0
        do
          local x, z = DH.toWorld(o, 0, 5)
          local ok, y = pcall(f.coll.floorAt, f.coll, x, z, o.y + 12, 0)
          if ok and type(y) == "number" and y > sill then sill = y end
          for _, a in ipairs(f.npcs or {}) do if a.plusId == own then sunk = sill - math.max(o.y, a.y or 0) end end
          if sunk > BANK then why[("stands %.0f u deep in the ground"):format(sunk)] = 1 end
        end
        local function test(u, v)
          local x, z = DH.toWorld(o, u, v)
          local px, pz = wallPush(x, o.y, z, 1, 22)
          if (px - x) ^ 2 + (pz - z) ^ 2 > 0.05 then return "wall" end
          local okB, bd = pcall(WI.behind, base, x, o.y, z)
          if okB and type(bd) == "number" and bd > 0.5 and bd < 14 then return "wall" end
          local ok, fy = pcall(f.coll.floorAt, f.coll, x, z, o.y + 16, 0)
          if not ok or type(fy) ~= "number" then return "no ground" end
          if fy - sill > BANK then return "bank" end
          if sill - fy > HOLE then return "drop" end
          for _, w in ipairs(ours) do local qx, qz = HG.pushShape(w[2], x, z, 0.5); if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.04 then return w[1] end end
        end
        local n, free, dn, dfree, cut = 0, 0, 0, 0, { l = 0, r = 0 }
        for v = 1.5, DEEP, 1.5 do
          for k = 0, math.floor(W / 2) do
            local u = u0 + 0.5 + k * (W - 1) / math.floor(W / 2)
            local bad = test(u, v)
            local inDoor = math.abs(u) <= o.w / 2 + 3 and v <= DOORDEEP
            n = n + 1; if inDoor then dn = dn + 1 end
            if bad then
              why[bad] = (why[bad] or 0) + 1
              if (bad == "wall" or bad == "bank") and v <= 8 then
                if u < 0 then cut.l = math.max(cut.l, u - u0) else cut.r = math.max(cut.r, u1 - u) end
              end
            else free = free + 1; if inDoor then dfree = dfree + 1 end end
          end
        end
        -- the doorway itself (a real hole in the shell): the wall the building is set into must not cross it
        local hollow = false
        if o.depth then
          for v = -1.5, -(o.depth - 1), -1.5 do for u = -o.w / 2 + 1, o.w / 2 - 1, 2 do
            local x, z = DH.toWorld(o, u, v)
            local px, pz = wallPush(x, o.y, z, 0.8, 20)
            if (px - x) ^ 2 + (pz - z) ^ 2 > 0.04 then hollow = true end
          end end
          if hollow then why["wall inside the doorway"] = 1 end
        end
        -- the way to it, from the spot where Wes comes out (18 u before the front)
        local reach
        do
          local x, z = DH.toWorld(o, 0, 16)
          local ok, y = pcall(f.coll.floorAt, f.coll, x, z, o.y + 14, 0)
          local got
          reach, got = flood(x, ok and type(y) == "number" and y or o.y, z)
          if reach == "no" then L(("facade %s %s: no way out, %d cells round the door"):format(room, tostring(d._bld), got)) end
        end
        local pc = "-"
        local nm = room:gsub("%W", "_") .. "_" .. tostring(d._bld)
        if SEEN then
          local p = f.player
          local keep = { p.x, p.y, p.z, p.facing }
          p.x, p.z = DH.toWorld(o, 0, 24)
          local ok, fy = pcall(f.coll.floorAt, f.coll, p.x, p.z, o.y + 14, 0)
          p.y = ok and type(fy) == "number" and fy or o.y
          p.facing = (math.deg(math.atan2(-o.nx, -o.nz))) % 360
          if f.camTarget then f.camTarget[1], f.camTarget[2], f.camTarget[3] = p.x, p.y + (f.camHeight or 9), p.z end
          f._cutSnap = true
          setSpeed(H.SPD); wait(90); H.unbox(); local fine = clear(); setSpeed(1); wait(6)
          local s, img = seen(o)
          pc = (fine and s >= 0) and s or "blind"
          if f.rec.plusRoom and type(f.rec.plusRoom.segment) == "table" then pc = "road" end -- (Wes sits on the bike there and the camera turns with him: look at the _front frame)
          if SHOTS then
            save(img, "fc_" .. nm .. "_walk.png")
            local ky, kp, kd, ke, kt = f.camYaw, f.camPitch, f.camDist, f.camDistEff, f.camTarget
            local upd = rawget(f, "update")
            f.update = function() end
            f.noOcclusion = true
            for _ = 1, 8 do
              f.camYaw, f.camPitch, f.camDist, f.camDistEff = math.atan2(o.nx, o.nz), 0.5, 120, 120
              f.camTarget = { o.x, o.y + 12, o.z }
              wait(1)
            end
            save(grab(), "fc_" .. nm .. "_front.png")
            f.update = upd; f.noOcclusion = nil
            f.camYaw, f.camPitch, f.camDist, f.camDistEff, f.camTarget = ky, kp, kd, ke, kt
          end
          p.x, p.y, p.z, p.facing = keep[1], keep[2], keep[3], keep[4]
          setSpeed(H.SPD)
        end
        local strip, dpc = math.floor(100 * free / n + 0.5), math.floor(100 * dfree / math.max(1, dn) + 0.5)
        local grade = "OK"
        if strip < STRIP_OK or pc == "blind" or (type(pc) == "number" and pc >= 0 and pc < SEEN_OK) then grade = "MED" end
        if dpc < 97 or hollow or sunk > BANK or cut.l >= END_U or cut.r >= END_U or reach == "no" then grade = "HIGH" end
        -- cpmap5: a door behind the room's own story lock (the deep's hatches: shut, or reached by its lifts, until the story opens them)
        -- is LOCKED, to read, not a fault of its front
        if grade == "HIGH" and not hollow and sunk <= BANK then
          for _, l in ipairs(type((f.rec.plusRoom or {}).ocean) == "table" and f.rec.plusRoom.ocean.locks or {}) do
            if o.x > l.x0 - 16 and o.x < l.x1 + 16 and o.z > l.z0 - 16 and o.z < l.z1 + 16 then grade = "LOCKED" end
          end
        end
        local w = {}
        for k, c in pairs(why) do w[#w + 1] = { k, c } end
        table.sort(w, function(a, b) return a[2] > b[2] end)
        for i, x in ipairs(w) do w[i] = ("%s %d%%"):format(x[1], math.floor(100 * x[2] / n + 0.5)) end
        nAll = nAll + 1; if grade == "HIGH" then nHigh = nHigh + 1 elseif grade == "MED" then nMed = nMed + 1 end
        out:write(table.concat({ room, tostring(d._bld), ("%.0f"):format(o.x), ("%.0f"):format(o.y), ("%.0f"):format(o.z), ("%.0f"):format(math.deg(math.atan2(o.nx, o.nz)) % 360),
          ("%.0f"):format(W), strip, dpc, ("%.0f"):format(cut.l), ("%.0f"):format(cut.r), tostring(pc), reach, grade, table.concat(w, ", ", 1, math.min(#w, 5)) }, "\t"), "\n")
        out:flush()
      end
    end
    L("facade " .. room .. " done")
  end
end
out:close()
force(false); runner.start = liveStart
L(("facade: %d fronts, HIGH %d, MED %d (window brought back %d times)"):format(nAll, nHigh, nMed, restored))
return true
