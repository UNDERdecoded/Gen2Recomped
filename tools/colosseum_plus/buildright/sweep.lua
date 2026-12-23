-- polishwrap1: POLISH round 8's sweep AUDIT (PART AUDIT, rounds 8-15 + POLISH A-E) moved into the repo as the build-right "sweep"
-- audit; SHOT8 / WALK8 / TALK9 stay in the kits.
-- COLOSSEUM+ POLISH round 8: the SWEEP AUDIT (PART AUDIT) of every built + room and every + overlay on a disc town, on the
-- room's REAL collision in the running app (base collision + every dynamic collider + people), for round 7's three bug
-- classes and their relatives:
--   a REACH   every door / exit / disc warp / NPC / sign front reachable by BFS from the room's entry (all colliders)
--   b FLAT    every water / deep / lava disc and every flat piece (mats, PolishHall inlays / grates / medallions) vs the
--             ground under it: z-fight / relief poking through, floating, sunk too far, rim present
--   c SOUTH   perimeter walls / aprons on the camera side (south) taller than the camera allows: the band of the
--             screen they fill from the default camera and from a zoomed-out phone-portrait camera, Wes hidden
--   d LANE    props / signs / people standing in walk lanes (cut-off areas, lanes narrower than Wes x 2 + margin) or in
--             front of a door from the default camera
--   e VOID    void at the room bounds: the share of the frame that shows the clear colour (two renders with two
--             different clear colours; the pixels that change are background), default + zoomed-out camera
-- Output: out/audit8_<TAG>.tsv (room, owner, class, sev, where, detail), maps shots/<TAG>_amap_<room>.png for rooms
-- with findings, void masks shots/<TAG>_void_<room>_<spot>_<cam>.png when a frame shows void.
-- Every loop has a cap. FIXTURES: Wes is teleported for the camera spots (no walking claims are made here).
local H = ...
local R = { SPD = H.SPD }
local X = { unbox = H.unbox, clock = H.clock }
local f, plus, pf, L, wait, ser = H.f, H.plus, H.pf, H.L, H.wait, H.ser
local warpTo, busyNow, drive, settle = H.warpTo, H.busyNow, H.drive, H.settle
local unbox = X.unbox
local KIT = H.OUT -- (shots and tables go to BR_OUT)
local TAG = "sweep"
local HG = require("src.colosseum.plus.hm.HmGround")
local FC = require("src.colosseum.field.FieldCollision")
local RULES = assert(loadfile(_G.BR_REPO .. "/tools/colosseum_plus/buildright/rules.lua"))()
local CC = require("src.colosseum.models.ClearColour")
local ffi = require("ffi")
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt

-- ---- owners (who may edit the finding) ----------------------------------------------------------------------------------
local function owner(room, id)
  room = room:gsub("^plus:", "")
  if room:match("^e17_") then return "UMBRAL" end
  if room:match("^i4_") or room == "relic_circle" then return "LIGHT" end -- polish12: round-9 owners
  if room:match("^i%d_") or room:match("^lq01") or room:match("^lq02") then return "LEGENDS" end
  if os.getenv("ROADMINE") == "1" and (room:match("^road_") or room:match("^r%d_") or room:match("^sea_s1") or room:match("^busstop_") or room:match("^research_") or room:match("^riverbend_") or room:match("^rustgate_") or room:match("^sable_ranch_") or room:match("^scrapyard_") or room:match("^wash_depot_")) then return "POLISH(road)" end -- polish12: the road rooms are POLISH's this round
  if room:match("^road_") or room:match("^r%d_") or room:match("^sea_s1") or room:match("^busstop_") or room:match("^research_") or room:match("^riverbend_")
    or room:match("^rustgate_") or room:match("^sable_ranch_") or room:match("^scrapyard_") or room:match("^wash_depot_") then return "ROAD" end
  if room == "model_lab" or room == "road_test" or room == "test_annex" then return "DEV" end
  if id and (tostring(id):match("^i1") or tostring(id):match("i1_") or tostring(id):match("^i2") or tostring(id):match("i2_") or tostring(id):match("^i3") or tostring(id):match("lq01")) then return "LEGENDS" end
  if id and tostring(id):match("^light") then return "LIGHT" end
  return "POLISH"
end

-- ---- capture (async callback -> ImageData) -------------------------------------------------------------------------------
local function capture()
  local got
  if love.window.isMinimized and love.window.isMinimized() then love.window.restore() end
  love.graphics.captureScreenshot(function(img) got = img end)
  for i = 1, 20 do wait(1); if got then break end end
  return got
end
local function camSet(x, y, z, pitch, dist)
  local p = f.player
  p.x, p.z = x, z; if y then p.y = y end
  f.camYaw, f.camPitch, f.camDist = 0, pitch, dist
  local c = f.camTarget; if c then c[1], c[2], c[3] = p.x, p.y + 9, p.z end
  f.camDistEff = dist
  f.noOcclusion = true
end

-- camera math (Field:camera): eye from the target, 45 deg vertical fov
local FOV = math.rad(45)
local function project(eye, tgt, aspect, px, py, pz)
  -- view basis
  local fx, fy, fz = tgt[1] - eye[1], tgt[2] - eye[2], tgt[3] - eye[3]
  local fl = sqrt(fx * fx + fy * fy + fz * fz); fx, fy, fz = fx / fl, fy / fl, fz / fl
  local rx, ry, rz = fz * 0 - fy * 0, 0, 0 -- right = f x up(0,1,0) = (-fz, 0, fx) (sign irrelevant for y)
  rx, rz = -fz, fx
  local rl = sqrt(rx * rx + rz * rz); rx, rz = rx / rl, rz / rl
  local ux, uy, uz = ry * fz - rz * fy, rz * fx - rx * fz, rx * fy - ry * fx -- up = r x f
  local dx, dy, dz = px - eye[1], py - eye[2], pz - eye[3]
  local cz = dx * fx + dy * fy + dz * fz
  if cz < 0.5 then return nil end
  local cy = dx * ux + dy * uy + dz * uz
  local t = math.tan(FOV / 2)
  local sy = cy / (cz * t)          -- -1 bottom .. 1 top
  return (1 - sy) / 2                -- 0 top .. 1 bottom of the screen
end
local function eyeOf(x, y, z, pitch, dist)
  local ty = y + 9
  return { x, ty + math.sin(pitch) * dist, z + math.cos(pitch) * dist }, { x, ty, z }
end

-- ---- the audit of one room ---------------------------------------------------------------------------------------------
local findings = {}
local function F(room, class, sev, where, detail, id)
  local row = { room, owner(room, id), class, sev, where, detail }
  findings[#findings + 1] = row
  L("p8 FIND " .. table.concat(row, " | "))
end

local CAMS = { { "def", 0.85, 80 }, { "zoom", 0.85, 330 } }
local ASPECTS = { phone = 600 / 1300, desk = 1024 / 768 }

local function auditRoom(room, entry, opts)
  opts = opts or {}
  pf.startWild = function() return nil end
  if pf.updateSight then pf.updateSight = function() end end
  local okW = pcall(warpTo, room, entry or 1)
  unbox()
  for i = 1, 60 do if busyNow() then break end; wait(1) end
  if busyNow() then pcall(drive, "audit", { choice = function(o) return #o end }, 2000); settle(150) end
  for _, e2 in ipairs({ 2, 3 }) do
    if f.rec and f.rec.name == room then break end
    L("p8 retry " .. room .. " entry " .. e2 .. " (entry " .. tostring(entry or 1) .. " left the room: " .. tostring(f.rec and f.rec.name) .. ")")
    pcall(warpTo, room, e2); unbox()
    for i = 1, 60 do if busyNow() then break end; wait(1) end
    if busyNow() then pcall(drive, "audit", { choice = function(o) return #o end }, 2000); settle(150) end
  end
  if not (f.rec and f.rec.name == room) then F(room, "-", "INFO", "-", "warp failed / not in room (" .. tostring(f.rec and f.rec.name) .. ")"); return end
  local p = f.player
  local RAD = p.radius or 4.5
  local def = f.rec.plusRoom
  local g = def and def.ground
  local cams = CAMS -- polish12: a room with its own framing camera (the road caves' roadCam) is judged from it
  if def and type(def.roadCam) == "table" then cams = { { "def", def.roadCam.pitch or 0.85, def.roadCam.dist or 80 }, CAMS[2] } end
  do local pp, dd, forced = RULES.roomCam(def); if pp and forced then cams = { { "def", pp, dd }, { "zoom", pp, dd } } end end -- polishwrap1: a look.cam room is framed by it (the player cannot zoom out there)
  local set = pf:roomSet(f) or {}
  local prox = f.coll
  local base = prox.hmBase or prox
  local spawn = { p.x, p.y, p.z }
  -- the region and the cell
  local X0, Z0, X1, Z1
  if g and g.x0 then
    local so = HG.south(g)
    X0, Z0, X1, Z1 = g.x0 - 8, g.z0 - 8, g.x1 + 8, g.z1 + (so and so.porch or 0) + 8
  else
    local bm, bx = f.rec.bmin or { -400, 0, -400 }, f.rec.bmax or { 400, 0, 400 }
    X0, Z0, X1, Z1 = bm[1], bm[3], bx[1], bx[3]
  end
  local LIM = (g and g.x0) and 700 or 450
  X0, X1 = max(X0, p.x - LIM), min(X1, p.x + LIM)
  Z0, Z1 = max(Z0, p.z - LIM), min(Z1, p.z + LIM)
  local area = (X1 - X0) * (Z1 - Z0)
  local C = area <= 300000 and 4 or (area <= 900000 and 6 or 8)
  local nx, nz = floor((X1 - X0) / C) + 1, floor((Z1 - Z0) / C) + 1
  local YTOP = ((f.rec.bmax and f.rec.bmax[2]) or 300) + 20
  if g and g.x0 then YTOP = 400 end
  -- the dynamic colliders, taken off while the base is sampled (an HmGround room keeps them in its own table)
  local dynT = prox.dyn or {}
  local dyn = {}
  for k, s in pairs(dynT) do dyn[k] = s end
  local cleared = {}
  for k in pairs(dyn) do cleared[k] = dynT[k]; dynT[k] = nil end
  local Y, B = {}, {}
  local t0 = love.timer.getTime()
  for j = 0, nz - 1 do for i = 0, nx - 1 do
    local x, z = X0 + i * C, Z0 + j * C
    local okF, y, t = pcall(base.floorAt, base, x, z, YTOP, 1)
    if okF and y and (not t or FC.walkable(t)) then
      local k = j * nx + i
      Y[k] = y
      local ox, oz = base:pushWalls(x, y, z, RAD, 17)
      B[k] = ((ox - x) ^ 2 + (oz - z) ^ 2) > 0.25
    end
  end end
  for k, s in pairs(cleared) do dynT[k] = s end
  -- blockers: dyn shapes + actor cylinders (people and props): id -> { kind, shape }
  local blk = {}
  local function kindOfDyn(id)
    if id:match("^piece_") then return "prop" end
    if id:match("^surf_") then return "water" end
    if id:match("^hm_") or id:match("^g14_") or id:match("^tp14_") or id:match("^g11_") or id:match("^umb_") then return "mech" end
    -- polish_E: the quest puzzles' own gates are puzzle obstacles too (REGISTEEL's DeepField shutters / laser curtains "deep_",
    -- GROUDON's LavaField "lava_", KYOGRE's OceanField "ocean_"): a front behind them is gated by design (LOW), not cut off by props
    if id:match("^deep_") or id:match("^lava_") or id:match("^ocean_") then return "mech" end
    return "other"
  end
  for id, s in pairs(dyn) do blk[#blk + 1] = { id = id, kind = kindOfDyn(id), s = s } end
  for i, a in ipairs(f.npcs or {}) do
    if (a.radius or 0) > 0 and a.x and not a.hidden then
      local kind = (a.plusKind == "props") and "prop" or ((a.plusKind == "npcs" or not a.plus) and "person" or "prop")
      if a.hmObstacle then kind = "mech" end
      blk[#blk + 1] = { id = tostring(a.plusId or a.hmObstacle and a.hmObstacle.id or ("npc" .. i)), kind = kind, s = { x = a.x, z = a.z, r = a.radius }, y = a.y, actor = a }
    end
  end
  if os.getenv("DUMPBLK") == "1" then -- polish12: the blockers (prop boxes / cylinders, heights) of the room
    for _, b in ipairs(blk) do
      local s = b.s
      local hgt = b.actor and b.actor.height
      if not hgt then local pid = b.id:gsub("^piece_", ""):gsub("_c%d+$", ""); for _, aa in ipairs(f.npcs or {}) do if aa.plusId == pid then hgt = aa.height end end end
      L(("p10 BLK %s %s %s h %s"):format(room, b.id, s.r and ("cyl %.0f,%.0f r%.0f"):format(s.x, s.z, s.r) or ("box %.0f,%.0f..%.0f,%.0f"):format(s[1] or 0, s[2] or 0, s[3] or 0, s[4] or 0), tostring(hgt and math.floor(hgt))))
    end
  end
  -- per cell: which blockers hold it
  local D = {}
  for k, y in pairs(Y) do
    if not B[k] then
      local i, j = k % nx, floor(k / nx)
      local x, z = X0 + i * C, Z0 + j * C
      for bi, b in ipairs(blk) do
        if not b.y or abs(b.y - y) < 17 then
          local qx, qz = HG.pushShape(b.s, x, z, RAD)
          if (qx - x) ^ 2 + (qz - z) ^ 2 > 0.25 then local l = D[k]; if not l then l = {}; D[k] = l end; l[#l + 1] = bi end
        end
      end
    end
  end
  -- a + door / exit trigger is a warp: the BFS does not walk through it (Wes would leave the room)
  local W = {}
  for _, d in ipairs(set.doors or {}) do if d.x and d.to and pf:cond(d.when, f) ~= false then
    local rr = (d.r or 12)
    for di = -math.ceil(rr / C), math.ceil(rr / C) do for dj = -math.ceil(rr / C), math.ceil(rr / C) do
      local ii, jj = floor((d.x - X0) / C + 0.5) + di, floor((d.z - Z0) / C + 0.5) + dj
      if ii >= 0 and jj >= 0 and ii < nx and jj < nz and ((ii * C + X0 - d.x) ^ 2 + (jj * C + Z0 - d.z) ^ 2) <= rr * rr then W[jj * nx + ii] = true end
    end end
  end end
  local function freeCell(k, skip)
    if not Y[k] or B[k] or W[k] then return false end
    local l = D[k]
    if not l then return true end
    for _, bi in ipairs(l) do if not (skip and skip(blk[bi])) then return false end end
    return true
  end
  local function cellOf(x, z) local i, j = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5); if i < 0 or j < 0 or i >= nx or j >= nz then return nil end; return j * nx + i end
  local function reach(skip, sx, sy, sz)
    local Rr = {}
    sx, sy, sz = sx or spawn[1], sy or spawn[2], sz or spawn[3]
    local si, sj = floor((sx - X0) / C + 0.5), floor((sz - Z0) / C + 0.5)
    local best, bk = 1e9, nil
    for di = -4, 4 do for dj = -4, 4 do local k = (sj + dj) * nx + si + di; if si + di >= 0 and si + di < nx and freeCell(k, skip) then local dd = abs(Y[k] - sy) * 2 + di * di + dj * dj; if dd < best then best, bk = dd, k end end end end
    if not bk then return Rr, 0 end
    local q, h, n = { bk }, 1, 1
    Rr[bk] = true
    local STEPH = max(9, C * 1.4)
    while h <= #q do
      local k = q[h]; h = h + 1
      local i, j = k % nx, floor(k / nx)
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local ii, jj = i + d[1], j + d[2]
        if ii >= 0 and ii < nx and jj >= 0 and jj < nz then
          local kk = jj * nx + ii
          if not Rr[kk] and freeCell(kk, skip) and abs(Y[kk] - Y[k]) <= STEPH then Rr[kk] = true; n = n + 1; q[#q + 1] = kk end
        end
      end
    end
    return Rr, n
  end
  local skipMechPeople = function(b) return b.kind == "mech" or b.kind == "person" or b.kind == "water" end
  local skipAllDyn = function(b) return true end
  -- from EVERY entry of the room (a yard reached only from below is reached from its own entry)
  local ents = {}
  for _, e in ipairs(f.rec.field and f.rec.field.entries or {}) do if e[1] and e[3] and e[1] >= X0 and e[1] <= X1 and e[3] >= Z0 and e[3] <= Z1 then ents[#ents + 1] = e end end
  if #ents > 12 then local k = {}; for i = 1, 12 do k[i] = ents[i] end; ents = k end
  local function reachAll(skip)
    local U, n = reach(skip)
    for _, e in ipairs(ents) do local Rr = reach(skip, e[1], e[2] or 0, e[3]); for k in pairs(Rr) do if not U[k] then U[k] = true; n = n + 1 end end end
    return U, n
  end
  local Rall, nAll = reachAll(nil)
  local Rprop, nProp = reachAll(skipMechPeople)
  local Rbase = reachAll(skipAllDyn)
  L(("p8 ROOM %s cell %d grid %dx%d region %d %d %d %d spawn %.0f %.0f %.0f reach all %d props-only %d | %d blockers | %.1f s"):format(room, C, nx, nz, X0, Z0, X1, Z1, spawn[1], spawn[2], spawn[3], nAll, nProp, #blk, love.timer.getTime() - t0))
  if nAll < 10 then F(room, "a REACH", "INFO", ("spawn %.0f,%.0f"):format(spawn[1], spawn[3]), "spawn cell not on a free floor (reach " .. nAll .. ")") end
  local marks = {}
  local function mark(x, z, col, txt) marks[#marks + 1] = { x, z, col, txt } end
  -- ---- a: fronts -----------------------------------------------------------------------------------------------------
  local function front(x, z, y, rad, Rset, dy)
    local ci, cj = floor((x - X0) / C + 0.5), floor((z - Z0) / C + 0.5)
    local n = math.ceil(rad / C) + 1
    for di = -n, n do for dj = -n, n do
      local ii, jj = ci + di, cj + dj
      if ii >= 0 and jj >= 0 and ii < nx and jj < nz then
        local k = jj * nx + ii
        if Rset[k] and ((ii * C + X0 - x) ^ 2 + (jj * C + Z0 - z) ^ 2) <= rad * rad and (not y or abs(Y[k] - y) <= (dy or 14)) then return k end
      end
    end end
    return nil
  end
  local targets = {}
  for _, d in ipairs(set.doors or {}) do
    if d.x and pf:cond(d.when, f) ~= false then targets[#targets + 1] = { kind = "door", id = d.id, x = d.x, y = d.y, z = d.z, r = (d.r or 12) + RAD + 2 } end
  end
  for _, t in ipairs(set.triggers or {}) do
    if t.x and pf:cond(t.when, f) ~= false and t.to then targets[#targets + 1] = { kind = "exit", id = t.id, x = t.x, y = t.y, z = t.z, r = max(t.w or 8, t.d or 8) + RAD + 2 } end
  end
  for _, a in ipairs(f.npcs or {}) do
    if a.plusKind == "npcs" and not a.hidden then targets[#targets + 1] = { kind = "npc", id = a.plusId, x = a.x, y = a.y, z = a.z, r = (a.plus and type(a.plus.across) == "number") and max(22, a.plus.across + RAD + 4) or 22, self = a } end -- polish12: a host's talk reaches across its counter / desk (`across`, assets/Furnish; proved by PART TALK9)
  end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hlist = HO and HO.state and HO.state.f == f and HO.state.list or (HO and HO.state and HO.state.list) or {}
  for _, o in ipairs(hlist) do
    if o.kind == "sign" then targets[#targets + 1] = { kind = "sign", id = o.id, x = o.x, y = o.y, z = o.z, r = 16 } end
  end
  for _, e in ipairs(set.props or {}) do if (e.talk or e.look) and e.x then targets[#targets + 1] = { kind = "sign", id = e.id, x = e.x, y = e.y, z = e.z, r = 18 } end end
  if not def then -- a disc town: its own warps (the + overlay must not block them)
    local tl = base.triggerList and base:triggerList() or {}
    for _, lk in ipairs(f.rec.field and f.rec.field.links or {}) do
      local e = tl[lk.t]
      if e and (lk.k == "warp" or lk.k == "map" or lk.k == "door") then targets[#targets + 1] = { kind = "discwarp", id = "t" .. tostring(lk.t) .. ":" .. tostring(lk.k), x = e.center[1], y = e.center[2], z = e.center[3], r = 22, disc = true } end
    end
  end
  do local keep, out = {}, 0
    for _, t in ipairs(targets) do if t.x >= X0 and t.x <= X1 and t.z >= Z0 and t.z <= Z1 then keep[#keep + 1] = t else out = out + 1 end end
    if out > 0 then L(("p8 %s: %d targets outside the audited window (segment room: audited around the entry only)"):format(room, out)) end
    targets = keep end
  for _, t in ipairs(targets) do
    local skipSelf = function(b) return t.self and b.actor == t.self end
    local Rs = Rall
    if t.self then Rs = reachAll(function(b) return b.actor == t.self end) end
    local kA = front(t.x, t.z, t.y, t.r, Rs, t.disc and 30 or nil)
    if not kA then
      local kP = front(t.x, t.z, t.y, t.r, Rprop, t.disc and 30 or nil)
      local kB = front(t.x, t.z, t.y, t.r, Rbase, t.disc and 30 or nil)
      local kAny = front(t.x, t.z, nil, t.r, Rbase)
      local where = ("%s %s at %.0f,%.0f,%.0f"):format(t.kind, tostring(t.id), t.x, t.y or 0, t.z)
      if kP then F(room, "a REACH", "LOW", where, "front reachable only past puzzle obstacles / people / water (gated by design?)", t.id)
      elseif kB and not t.disc then F(room, "a REACH", "HIGH", where, "front cut off by + props (reachable without them)", t.id); mark(t.x, t.z, { 1, 0.2, 0.2 }, "A!")
      elseif kB and t.disc then F(room, "a REACH", "HIGH", where, "DISC warp front cut off by a + overlay piece", t.id); mark(t.x, t.z, { 1, 0.2, 0.2 }, "A!")
      elseif kAny and not t.disc and f.rec and f.rec.plusRoom and f.rec.plusRoom.jump and f.rec.plusRoom.jump.levels then F(room, "a REACH", "LOW", where, "front on a jump level: reached by WES's JUMP (plus/jump; tests/colosseum_jump1_test.lua walks every jump)", t.id) -- jump2
      elseif kAny then F(room, "a REACH", t.disc and "INFO" or "MED", where, "front only at another height (levels / climb / lift?)", t.id); mark(t.x, t.z, { 1, 0.6, 0.2 }, "a?")
      elseif not t.disc and (t.y or 0) > spawn[2] + 9 and f.rec and f.rec.plusRoom and f.rec.plusRoom.jump and f.rec.plusRoom.jump.levels then F(room, "a REACH", "LOW", where, "front on a jump level: reached by WES's JUMP (plus/jump; tests/colosseum_jump1_test.lua walks every jump)", t.id) -- jump1
      elseif not t.disc and (t.y or 0) > spawn[2] + 9 and g and ((g.levels and #g.levels > 0) or (g.ramps and #g.ramps > 0)) then F(room, "a REACH", "MED", where, "front on a raised level: reached by a lift / ROCK CLIMB / puzzle the BFS does not model (check by the play logs)", t.id); mark(t.x, t.z, { 1, 0.6, 0.2 }, "a?")
      else F(room, "a REACH", t.disc and "INFO" or "HIGH", where, "no reachable front from the entry (walled-off pocket?)", t.id); mark(t.x, t.z, { 1, 0.2, 0.2 }, "A")
      end
    end
  end
  -- ---- b: water / flat pieces ------------------------------------------------------------------------------------------
  local function floorAt(x, z, y) local okF, h = pcall(base.floorAt, base, x, z, y or YTOP, y and 2 or 1); return okF and h or nil end
  local ringRecs = {}
  local hall = g and g.polish and g.polish.hall
  for _, m in ipairs(hall and hall.floor and hall.floor.medallions or {}) do if m.ring then ringRecs[#ringRecs + 1] = m end end
  local function hasRim(x, z, r, wid)
    if g and g.polish and g.polish.relief then
      local rl = g.polish.relief
      for _, sh in ipairs(rl.shores or rl.shore or {}) do if wid == nil or sh.water == wid or (type(sh.water) == "table" and math.abs((sh.water.x or sh.water[1] or 0) - x) < 4) then return "relief shore" end end
      for _, pl in ipairs(rl.pools or {}) do local px, pz = pl[1] or pl.x, pl[2] or pl.z; if px and abs(px - x) < r and abs(pz - z) < r then return "relief pool" end end
    end
    for _, m in ipairs(ringRecs) do local mx, mz, mr = m[1] or m.x, m[2] or m.z, m[3] or m.r or 20; if abs(mx - x) < 4 and abs(mz - z) < 4 and abs(mr - r) < 6 then return "medallion ring" end end
    for _, e in ipairs(set.props or {}) do
      local nm = tostring(e.piece or "") .. " " .. tostring(e.id)
      if e.x and abs(e.x - x) < r + 10 and abs(e.z - z) < r + 10 and (nm:match("fount") or nm:match("basin") or nm:match("rim") or nm:match("curb") or nm:match("pond") or nm:match("pool")) then return "prop " .. tostring(e.id) end
    end
    return nil
  end
  local seaIds = {}
  local st = HG.state
  if st and st.polishSea and st.polishSea.ids then for k in pairs(st.polishSea.ids) do seaIds[k] = true end end
  for _, o in ipairs(hlist) do
    local nested = false
    for _, o2 in ipairs(hlist) do if o2 ~= o and (o2.kind == "water") and o2.def and o2.def.r and o2.def.r > (o.def and o.def.r or 0) and ((o.x - o2.x) ^ 2 + (o.z - o2.z) ^ 2) < (o2.def.r - (o.def and o.def.r or 0) * 0.5) ^ 2 then nested = true end end
    if nested then L("p8 ok water(nested in a bigger water: a deep patch on its surface) " .. room .. " " .. tostring(o.id)) end
    if not nested and (o.kind == "water" or o.kind == "deep" or o.kind == "lava") and o.def and o.def.r and o.def.r < 400 and not seaIds[o.id] then
      local r = o.def.r
      local wy = (o.actor and o.actor.y or o.y or 0)
      local disc = wy + 0.4
      local drawn = o.def.model ~= false and o.actor ~= nil and not o.actor.hidden -- polish12: road SURF circles are hidden on the road (RoadPatch: the river mesh draws the water)
      local inside, poke, zf, outs = 0, 0, 0, {}
      local rimNow = hasRim(o.x, o.z, r, o.id)
      local radii = (rimNow == "relief shore") and { 0, 0.3, 0.55, 0.75 } or { 0, 0.3, 0.55, 0.8, 0.95 } -- (a relief shore's waterline wanders inside the circle by design)
      for _, rr in ipairs(radii) do for a = 0, 11 do
        local ra = r; pcall(function() local PW = require("src.colosseum.plus.polish.PolishWater"); if PW.shaped(o.def) then ra = PW.radiusAt(o.def, a / 12 * 2 * math.pi) end end) -- polish12: a shaped pool's own shore
        local x, z = o.x + math.cos(a / 12 * 2 * math.pi) * ra * rr, o.z + math.sin(a / 12 * 2 * math.pi) * ra * rr
        local h = floorAt(x, z, wy + 30)
        if h then inside = inside + 1; if h > disc + 0.05 then poke = poke + 1 elseif h > disc - 0.25 then zf = zf + 1 end end
        if rr == 0 then break end
      end end
      for a = 0, 15 do
        local ra = r; pcall(function() local PW = require("src.colosseum.plus.polish.PolishWater"); if PW.shaped(o.def) then ra = PW.radiusAt(o.def, a / 16 * 2 * math.pi) end end)
        local x, z = o.x + math.cos(a / 16 * 2 * math.pi) * (ra + 5), o.z + math.sin(a / 16 * 2 * math.pi) * (ra + 5)
        local h = floorAt(x, z, wy + 30)
        if h then outs[#outs + 1] = h end
      end
      table.sort(outs)
      local med = outs[floor(#outs / 2) + 1] or 0
      local lo = outs[1] or 0
      local rim = hasRim(o.x, o.z, r, o.id)
      local where = ("%s %s at %.0f,%.0f r %d y %.1f"):format(o.kind, tostring(o.id), o.x, o.z, r, wy)
      local tail = (" | in %d samples: poke %d zfight %d | bank median %.1f low %.1f | rim %s | drawn %s"):format(inside, poke, zf, med, lo, tostring(rim), tostring(drawn))
      if drawn then
        if poke + zf > inside * 0.12 then F(room, "b FLAT", "HIGH", where, "ground pokes through / z-fights with the water disc" .. tail, o.id); mark(o.x, o.z, { 0.2, 0.6, 1 }, "B!")
        elseif lo < disc - 3 and not rim then F(room, "b FLAT", "HIGH", where, "water disc floats above the bank (no rim)" .. tail, o.id); mark(o.x, o.z, { 0.2, 0.6, 1 }, "B!")
        elseif lo < disc - 1.2 and not rim then F(room, "b FLAT", "MED", where, "water edge stands above the bank" .. tail, o.id)
        elseif med > disc + 8 and not rim then F(room, "b FLAT", "MED", where, "water sunk far below the bank" .. tail, o.id)
        elseif not rim and abs(med - disc) < 0.6 and g and g.kind ~= "cave" then F(room, "b FLAT", "LOW", where, "flat disc at ground height, only the model's own ring (no curb / bank)" .. tail, o.id)
        else L("p8 ok water " .. room .. " " .. where .. tail) end
      else L("p8 ok water(undrawn) " .. room .. " " .. where .. tail) end
    end
  end
  -- PolishHall flats (laid at the hall's level height, not the relief's)
  local function underWater(x, z)
    for _, o in ipairs(hlist) do if (o.kind == "water" or o.kind == "deep") and o.def and o.def.r and ((x - o.x) ^ 2 + (z - o.z) ^ 2) < (o.def.r + 2) ^ 2 then return true end end
    return false
  end
  local function flatCheck(kind, id, x0, z0, x1, z1, y, ybot)
    if underWater((x0 + x1) / 2, (z0 + z1) / 2) then return end
    ybot = ybot or y
    local n, poke, flo = 0, 0, 0
    for i = 0, 4 do for j = 0, 4 do
      local x, z = x0 + (x1 - x0) * (i + 0.5) / 5, z0 + (z1 - z0) * (j + 0.5) / 5
      local fy = floorAt(x, z, y + 20)
      if fy then n = n + 1; if fy > y + 0.04 then poke = poke + 1 elseif fy < ybot - 1.5 then flo = flo + 1 end end
    end end
    local where = ("%s %s %.0f,%.0f..%.0f,%.0f y %.2f"):format(kind, tostring(id), x0, z0, x1, z1, y)
    if poke > n * 0.12 then F(room, "b FLAT", poke > n * 0.4 and "HIGH" or "MED", where, ("relief pokes through the flat piece (%d/%d samples)"):format(poke, n)); mark((x0 + x1) / 2, (z0 + z1) / 2, { 0.2, 0.6, 1 }, "b")
    elseif flo > n * 0.3 then F(room, "b FLAT", "MED", where, ("flat piece floats over lower ground (%d/%d samples)"):format(flo, n)) end
  end
  if hall and hall.floor and def then
    local PH = require("src.colosseum.plus.polish.PolishHall")
    for i, k in ipairs(hall.floor.inlays or {}) do local a, b, c, d = min(k[1], k[3]), min(k[2], k[4]), max(k[1], k[3]), max(k[2], k[4]); flatCheck("inlay", i, a, b, c, d, (k.y or PH.groundAt(g, (a + c) / 2, (b + d) / 2)) + 0.14) end
    for i, k in ipairs(hall.floor.grates or {}) do local a, b, c, d = min(k[1], k[3]), min(k[2], k[4]), max(k[1], k[3]), max(k[2], k[4]); flatCheck("grate", i, a, b, c, d, (k.y or PH.groundAt(g, (a + c) / 2, (b + d) / 2)) + 0.12) end
    for i, k in ipairs(hall.floor.medallions or {}) do
      if k.disc ~= false then local x, z, r = k[1] or k.x, k[2] or k.z, k[3] or k.r or 20; local s = r * 0.7; flatCheck("medallion", i, x - s, z - s, x + s, z + s, (k.y or PH.groundAt(g, x, z)) + 0.16) end
    end
  end
  -- flat props (mats, rugs, puddles, plates): the model under 2.5 u tall
  for _, a in ipairs(f.npcs or {}) do
    local rec = a.m and a.m.rec
    if a.plusKind == "props" and rec and rec.bmin and rec.bmax and (rec.bmax[2] - rec.bmin[2]) < 2.5 then
      local hx, hz = max(2, (rec.bmax[1] - rec.bmin[1]) / 2), max(2, (rec.bmax[3] - rec.bmin[3]) / 2)
      local r = min(hx, hz) * 0.8
      flatCheck("flatprop", a.plusId, a.x - r, a.z - r, a.x + r, a.z + r, a.y + rec.bmax[2], a.y + rec.bmin[2])
    end
  end
  -- ---- c: the camera-side walls ----------------------------------------------------------------------------------------
  -- occluder boxes { x0, z0, x1, z1, top, name }
  local occ = {}
  if g and g.x0 then
    local so = HG.south(g)
    local h = g.wallH or HG.WALL_H[g.kind or "hall"] or 34
    local P = g.perim or HG.PERIM
    if so then for _, pc in ipairs((HG.southPieces(g, so))) do occ[#occ + 1] = { pc[1], g.z1, pc[2], g.z1 + P, so.h, "south wall (cut)", south = true } end
    else occ[#occ + 1] = { g.x0 - P, g.z1, g.x1 + P, g.z1 + P, g.southH or h, "south perimeter", south = true } end
    local okDW, dw = pcall(function() return require("src.colosseum.plus.polish.PolishEdge").drawWalls(g) end)
    -- polish12: a room with SCULPTED rock (polish/PolishSculpt) is judged by what is drawn: the boxes it does not draw
    -- replaced by the sculpted surface as grid-deep strips (each as tall as the drawn rock over it)
    do local okS, Sc = pcall(require, "src.colosseum.plus.polish.PolishSculpt")
      if okS and Sc.active and Sc.active(g) and os.getenv("NOSCULPT12") ~= "1" then
        local list = require("src.colosseum.plus.polish.PolishEdge").drawWalls(g, true)
        local cp = {}; for _, w in ipairs(list) do cp[#cp + 1] = w end
        for _, w in ipairs(Sc.occluders(g)) do cp[#cp + 1] = w end
        okDW, dw = true, cp
      end
    end
    for i, w in ipairs(okDW and dw or g.walls or {}) do occ[#occ + 1] = { w[1], w[2], w[3], w[4], w[5] or h, "wall#" .. i } end
    for i, l in ipairs(g.levels or {}) do occ[#occ + 1] = { min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4]), l[5] or 30, "level#" .. i, level = true } end
    local ap = hall and hall.apron
    if ap and (ap.h or 0) > 0 then occ[#occ + 1] = { g.x0, g.z1, g.x1, g.z1 + (ap.depth or 40), ap.h, "apron" } end
    -- polish12: the ROCK SKINS on the faces running toward the camera (the side perimeter + inner walls' x faces): their
    -- bulge into the walk (PolishTerrain.skin; polish12 caps it at faces.sideOut, NOFIX9=1 = the old full bulge)
    if type(g.polish) == "table" and g.polish.faces ~= false then
      local o = g.polish.faces or {}
      local maxD = (o.inset or 3) * 1.85 + 1.3 + 3.5
      local prot = (os.getenv("NOFIX9") == "1") and maxD or math.min(maxD, o.sideOut or 2.5)
      local top = h + (o.peaks or 14) * 0.6
      occ[#occ + 1] = { g.x0 - P, g.z0, g.x0 + prot, g.z1, top, "skin west", side = true }
      occ[#occ + 1] = { g.x1 - prot, g.z0, g.x1 + P, g.z1, top, "skin east", side = true }
      for i, w in ipairs(okDW and dw or g.walls or {}) do
        local wt = (w[5] or h) + (o.peaks or 14) * 0.6
        if w[1] > g.x0 + 0.01 then occ[#occ + 1] = { w[1] - prot, w[2], w[1], w[4], wt, "skin wall#" .. i .. "w", side = true } end
        if w[3] < g.x1 - 0.01 then occ[#occ + 1] = { w[3], w[2], w[3] + prot, w[4], wt, "skin wall#" .. i .. "e", side = true } end
      end
    end
  end
  for _, b in ipairs(blk) do
    if b.kind == "prop" and b.actor and (b.actor.height or 0) > 14 then
      local a = b.actor
      occ[#occ + 1] = { a.x - b.s.r, a.z - b.s.r, a.x + b.s.r, a.z + b.s.r, a.y + a.height, "prop " .. b.id, prop = b.id }
    elseif b.kind == "prop" and not b.s.r then
      local a = nil
      local pid = b.id:gsub("^piece_", ""):gsub("_c%d+$", "")
      for _, aa in ipairs(f.npcs or {}) do if aa.plusId == pid then a = aa end end
      if a and (a.height or 0) > 14 then occ[#occ + 1] = { b.s[1], b.s[2], b.s[3], b.s[4], a.y + a.height, "prop " .. pid, prop = pid } end
    end
  end
  local function rayHit(ex, ey, ez, tx, ty, tz, o)
    -- slab test against the box (y 0..top)
    local tmin, tmax = 0, 1
    local d = { tx - ex, ty - ey, tz - ez }
    local lo = { o[1], -1e9, o[2] }; local hi = { o[3], o[5], o[4] }
    local e = { ex, ey, ez }
    for ax = 1, 3 do
      if abs(d[ax]) < 1e-9 then if e[ax] < lo[ax] or e[ax] > hi[ax] then return false end
      else
        local t1, t2 = (lo[ax] - e[ax]) / d[ax], (hi[ax] - e[ax]) / d[ax]
        if t1 > t2 then t1, t2 = t2, t1 end
        tmin, tmax = max(tmin, t1), min(tmax, t2)
        if tmin > tmax then return false end
      end
    end
    return tmin < 0.97
  end
  -- southernmost reachable cell per column, and a sample of every reachable cell: is Wes hidden from the camera?
  local southRow = {}
  for k in pairs(Rall) do local i, j = k % nx, floor(k / nx); if not southRow[i] or j > southRow[i] then southRow[i] = j end end
  local hidden, sampled = {}, 0
  local worstBand = {}
  for k in pairs(Rall) do
    local i, j = k % nx, floor(k / nx)
    if (i % 2 == 0 and j % 2 == 0) or southRow[i] == j then
      local x, z, y = X0 + i * C, Z0 + j * C, Y[k]
      sampled = sampled + 1
      for _, cam in ipairs(cams) do
        local eye, tgt = eyeOf(x, y, z, cam[2], cam[3])
        for _, o0 in ipairs(occ) do
          local o = o0
          if o0.side then o = (o0[4] > z + 1) and { o0[1], max(o0[2], z + 1), o0[3], o0[4], o0[5], o0[6] } or nil end -- polish12: the stretch south of Wes
          if o and (o0.side or not (x >= o[1] - 1 and x <= o[3] + 1 and z >= o[2] - 1 and z <= o[4] + 1)) and o[2] > z - 2 then
            -- (Wes's head, y + 13: hidden = the head is behind it)
            if rayHit(eye[1], eye[2], eye[3], x, y + 13, z, o) then hidden[o[6] .. "|" .. cam[1]] = (hidden[o[6] .. "|" .. cam[1]] or 0) + 1; local key = o[6] .. "|" .. cam[1]; if not worstBand[key .. "pt"] then worstBand[key .. "pt"] = { x, z } end end
          end
        end
        -- the band of the screen a camera-side occluder fills (phone portrait aspect: the top edge's row)
        if southRow[i] == j then
          for _, o in ipairs(occ) do
            -- kyogre15: a LEVEL that Wes's own stair climbs onto is the walk ahead, not a camera-side wall: skipped when Wes
            -- stands on a ramp (g.ramps, 1 u margin) whose top is that level's height (the shrine's way in: Wes on the stair's
            -- edge, the entrance level it leads to "in front" of him)
            local onStair = false
            if o.level and g and g.ramps then
              for _, rp in ipairs(g.ramps) do
                if x >= min(rp[1], rp[3]) - 1 and x <= max(rp[1], rp[3]) + 1 and z >= min(rp[2], rp[4]) - 1 and z <= max(rp[2], rp[4]) + 1
                  and abs(max(rp[5] or 0, rp[6] or 0) - o[5]) < 0.5 then onStair = true end
              end
            end
            if not onStair and not o.prop and not o.side and (o.south or (o[2] > z and o[2] - z < 60 and x >= o[1] and x <= o[3])) and o[5] > 3 and x >= o[1] - 1 and x <= o[3] + 1 and o[2] >= z - 1 then
              local ytop = project(eye, tgt, ASPECTS.phone, x, o[5], o[2])
              local yfoot = project(eye, tgt, ASPECTS.phone, x, y, o[4]) or 1
              if ytop then
                local band = max(0, min(1, yfoot) - max(0, ytop))
                local key = o[6] .. "|" .. cam[1]
                if not worstBand[key] or band > worstBand[key][1] then worstBand[key] = { band, x, z, o[5] - y } end
              end
            end
          end
        end
      end
    end
  end
  for key, v in pairs(worstBand) do
    if type(v[1]) == "number" and not key:match("pt$") then
      local name, cam = key:match("^(.-)|(%w+)$")
      local thr = cam == "def" and 0.30 or 0.22
      local sev = (v[1] >= thr and v[4] >= 20) and "HIGH" or ((v[1] >= thr * 0.6 and v[4] >= 12) and "MED" or nil)
      if sev then F(room, "c SOUTH", sev, ("%s seen from %.0f,%.0f (%s cam)"):format(name, v[2], v[3], cam), ("fills %.0f%% of the screen height (stands %.0f u over Wes)"):format(v[1] * 100, v[4])); mark(v[2], v[3] + 10, { 1, 0.9, 0.2 }, "C") end
    end
  end
  for key, n in pairs(hidden) do
    local name, cam = key:match("^(.-)|(%w+)$")
    local share = n / max(1, sampled)
    local pt = worstBand[key .. "pt"]
    local isProp = name:match("^prop ")
    if cam == "def" and n >= 3 then
      local sev = (share > 0.03 or n >= 12) and (isProp and "MED" or "HIGH") or "LOW"
      F(room, isProp and "d LANE" or "c SOUTH", sev, ("%s hides Wes (default cam) e.g. at %.0f,%.0f"):format(name, pt and pt[1] or 0, pt and pt[2] or 0), ("%d of %d sampled walk cells (%.1f%%)"):format(n, sampled, share * 100), name:gsub("^prop ", ""))
    end
  end
  -- ---- d: props in lanes (cut-offs, pinches), props in front of doors ---------------------------------------------------
  local byId = {}
  for bi, b in ipairs(blk) do if b.kind == "prop" or b.kind == "person" then local id = b.id:gsub("^piece_", ""):gsub("_c%d+$", ""); byId[id] = byId[id] or {}; local t = byId[id]; t[#t + 1] = bi; t.kind = b.kind end end
  for id, list in pairs(byId) do
    local set_ = {}; for _, bi in ipairs(list) do set_[bi] = true end
    local cells = 0
    for k, l in pairs(D) do for _, bi in ipairs(l) do if set_[bi] then cells = cells + 1; break end end end
    if cells > 0 then
      local Rw, nW = reach(function(b) for _, bi in ipairs(list) do if blk[bi] == b then return true end end; return false end)
      local gained = 0
      for k in pairs(Rw) do if not Rall[k] then local l = D[k]; local own = false; if l then for _, bi in ipairs(l) do if set_[bi] then own = true end end end; if not own then gained = gained + 1 end end end
      if gained * C * C >= 300 then
        local b = blk[list[1]]; local sx, sz = b.s.x or (b.s[1] + b.s[3]) / 2, b.s.z or (b.s[2] + b.s[4]) / 2
        local tin = {}
        for _, t in ipairs(targets) do if not front(t.x, t.z, t.y, t.r, Rall, t.disc and 30 or nil) and front(t.x, t.z, t.y, t.r, Rw, t.disc and 30 or nil) then tin[#tin + 1] = t.kind .. " " .. tostring(t.id) end end
        local sev = #tin > 0 and "HIGH" or "LOW"
        F(room, "d LANE", sev, ("%s %s at %.0f,%.0f"):format(list.kind, id, sx, sz), ("cuts off %d u2 of floor (reachable without it)%s"):format(gained * C * C, #tin > 0 and (" holding " .. table.concat(tin, ", ")) or " (an enclosed pocket / yard, no door or person in it)"), id); mark(sx, sz, { 1, 0.4, 1 }, sev == "HIGH" and "D!" or "d")
      end
      -- pinch: the prop's free neighbours in a lane one cell wide (blocked on both sides) and reachable on both ends
      local pinch = 0
      for k, l in pairs(D) do
        local own = false; for _, bi in ipairs(l) do if set_[bi] then own = true end end
        if own then
          local i, j = k % nx, floor(k / nx)
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local k1 = (j + d[2]) * nx + i + d[1]
            local k2 = (j + 2 * d[2]) * nx + i + 2 * d[1]
            if Rall[k1] and not Rall[k2] and not (Y[k2] and freeCell(k2)) then
              -- lane across d is 1 cell: check the lane's ends (perpendicular) are reachable
              local px, pz = d[2], d[1]
              local ka, kb = (j + d[2] + pz) * nx + i + d[1] + px, (j + d[2] - pz) * nx + i + d[1] - px
              if Rall[ka] and Rall[kb] then pinch = pinch + 1 end
            end
          end
        end
      end
      if pinch >= 2 and C < 6 then
        local b = blk[list[1]]; local sx, sz = b.s.x or (b.s[1] + b.s[3]) / 2, b.s.z or (b.s[2] + b.s[4]) / 2
        F(room, "d LANE", pinch >= 6 and "MED" or "LOW", ("%s %s at %.0f,%.0f"):format(list.kind, id, sx, sz), ("leaves a lane about %d u wide, %d cells long (Wes is %.0f u wide; wants %.0f)"):format(C + 2 * floor(RAD), pinch, 2 * RAD, 2 * RAD + 6), id); mark(sx, sz, { 1, 0.6, 1 }, "d")
      end
    end
  end
  -- props in front of a door / exit (between the default camera and the door's front, near it)
  for _, t in ipairs(targets) do
    if t.kind == "door" or t.kind == "discwarp" or t.kind == "exit" then
      local kA = front(t.x, t.z, t.y, t.r + 10, Rall)
      if kA then
        local i, j = kA % nx, floor(kA / nx)
        local x, z, y = X0 + i * C, Z0 + j * C, Y[kA]
        local eye = eyeOf(x, y, z, 0.85, 80)
        for _, o in ipairs(occ) do
          if o.prop and o.prop ~= t.id and rayHit(eye[1], eye[2], eye[3], t.x, (t.y or y) + 10, t.z, o) and not (t.x >= o[1] - 2 and t.x <= o[3] + 2 and t.z >= o[2] - 2 and t.z <= o[4] + 2) and o[2] > t.z - 4 then
            F(room, "d LANE", (o[2] - t.z < 40) and "HIGH" or "MED", ("prop %s in front of %s %s"):format(o.prop, t.kind, tostring(t.id)), ("hides the door from the default camera (prop top %.0f, %.0f u south of it)"):format(o[5], o[2] - t.z), o.prop); mark(t.x, t.z + 8, { 1, 0.5, 0.1 }, "D")
          end
        end
      end
    end
  end
  -- ---- e: void at the bounds (render twice with two clear colours) ----------------------------------------------------
  local spots = { { "spawn", spawn[1], spawn[3], spawn[2] } }
  do
    local ext = { N = { 1e9 }, S = { -1e9 }, W = { 1e9 }, E = { -1e9 } }
    for k in pairs(Rall) do
      local i, j = k % nx, floor(k / nx)
      local x, z = X0 + i * C, Z0 + j * C
      if z < ext.N[1] then ext.N = { z, x, z, Y[k] } end
      if z > ext.S[1] then ext.S = { z, x, z, Y[k] } end
      if x < ext.W[1] then ext.W = { x, x, z, Y[k] } end
      if x > ext.E[1] then ext.E = { x, x, z, Y[k] } end
    end
    for _, s in ipairs({ "N", "S", "W", "E" }) do if ext[s][2] then spots[#spots + 1] = { s, ext[s][2], ext[s][3], ext[s][4] } end end
  end
  if os.getenv("NOVOID") ~= "1" and def then
    local oldGet = CC.get
    local RS = require("src.colosseum.plus.road.RoadSky")
    local rsOff = RS.OFF
    setSpeed(1)
    for _, sp in ipairs(spots) do
      for _, cam in ipairs(cams) do
        camSet(sp[2], sp[4], sp[3], cam[2], cam[3])
        CC.get = function() return 1, 0, 1 end
        RS.OFF = true
        wait(3)
        local A = capture()
        CC.get = function() return 0, 1, 0 end
        wait(3)
        local Bimg = capture()
        CC.get = oldGet
        RS.OFF = rsOff
        if A and Bimg then
          local w, h = A:getWidth(), A:getHeight()
          local pa = ffi.cast("uint8_t*", A:getFFIPointer())
          local pb = ffi.cast("uint8_t*", Bimg:getFFIPointer())
          local n, v, nl, vl = 0, 0, 0, 0
          local step = 3
          for yy = 0, h - 1, step do
            for xx = 0, w - 1, step do
              local o = (yy * w + xx) * 4
              local dr, dg = pa[o] - pb[o], pa[o + 1] - pb[o + 1]
              local isV = dr > 120 and dg < -120
              n = n + 1; if isV then v = v + 1 end
              if yy > h * 0.5 then nl = nl + 1; if isV then vl = vl + 1 end end
            end
          end
          if os.getenv("VOIDDBG") == "1" then for nm, im in pairs({ a = A, b = Bimg }) do local fh = io.open(KIT .. TAG .. "_vdbg_" .. room:gsub(":", "_") .. "_" .. sp[1] .. "_" .. cam[1] .. "_" .. nm .. ".png", "wb"); fh:write(im:encode("png"):getString()); fh:close() end end
          local fa, fl = v / max(1, n), vl / max(1, nl)
          L(("p8 VOID %s %s %s at %.0f,%.0f: all %.1f%% lower half %.1f%%"):format(room, sp[1], cam[1], sp[2], sp[3], fa * 100, fl * 100))
          local thr = cam[1] == "def" and 0.10 or 0.18
          if fl > thr * 0.4 or fa > 0.35 then
            local sev = (fl > thr) and "HIGH" or "MED"
            if g and (g.kind == "cave" or g.kind == "hall") and fl <= thr * 1.5 then sev = (sev == "HIGH") and "MED" or "LOW" end
            F(room, "e VOID", sev, ("%s spot %.0f,%.0f (%s cam)"):format(sp[1], sp[2], sp[3], cam[1]), ("void: %.0f%% of the frame, %.0f%% of its lower half"):format(fa * 100, fl * 100))
            local fd = A:encode("png")
            local fh = io.open(KIT .. TAG .. "_void_" .. room:gsub(":", "_") .. "_" .. sp[1] .. "_" .. cam[1] .. ".png", "wb"); fh:write(fd:getString()); fh:close()
          end
        end
      end
    end
    f.noOcclusion = nil
    setSpeed(R.SPD)
  end
  -- ---- the map (rooms with findings) -------------------------------------------------------------------------------------
  if #marks > 0 or os.getenv("ALLMAPS") == "1" then
    local S = min(2, 900 / max(X1 - X0, Z1 - Z0))
    local W, Hh = floor((X1 - X0) * S) + 40, floor((Z1 - Z0) * S) + 60
    local gr = love.graphics
    local cv = gr.newCanvas(W, Hh)
    gr.push("all"); gr.setCanvas(cv); gr.clear(0.05, 0.05, 0.08, 1); gr.origin(); gr.setShader()
    local function P(x, z) return (x - X0) * S + 20, (z - Z0) * S + 20 end
    local ymin, ymax = 1e9, -1e9
    for _, y in pairs(Y) do if y < ymin then ymin = y end; if y > ymax then ymax = y end end
    for k, y in pairs(Y) do
      local i, j = k % nx, floor(k / nx)
      local t = (y - ymin) / max(1, ymax - ymin)
      if B[k] then gr.setColor(0.25, 0.22, 0.2, 1)
      elseif D[k] and not Rall[k] then gr.setColor(0.8, 0.2, 0.2, 1)
      elseif Rall[k] then gr.setColor(0.25 + 0.6 * t, 0.45 + 0.45 * t, 0.25 + 0.3 * t, 1)
      elseif Rbase[k] then gr.setColor(1, 0.5, 0.9, 1)
      else gr.setColor(0.12 + 0.3 * t, 0.12 + 0.3 * t, 0.18 + 0.3 * t, 1) end
      local px, py = P(X0 + i * C - C / 2, Z0 + j * C - C / 2)
      gr.rectangle("fill", px, py, C * S + 0.5, C * S + 0.5)
    end
    gr.setColor(1, 1, 1, 0.25)
    for x = math.ceil(X0 / 40) * 40, X1, 40 do local a, b = P(x, Z0); local _, c = P(x, Z1); gr.line(a, b, a, c) end
    for z = math.ceil(Z0 / 40) * 40, Z1, 40 do local a, b = P(X0, z); local c = P(X1, z); gr.line(a, b, c, b) end
    for _, t in ipairs(targets) do local px, py = P(t.x, t.z); gr.setColor(0.3, 1, 0.4, 1); gr.circle("line", px, py, 4) end
    for _, m in ipairs(marks) do local px, py = P(m[1], m[2]); gr.setColor(m[3]); gr.circle("fill", px, py, 6); gr.setColor(0, 0, 0, 1); gr.print(m[4], px - 4, py - 7) end
    local sx, sy = P(spawn[1], spawn[3]); gr.setColor(0, 0.6, 1, 1); gr.circle("fill", sx, sy, 5)
    gr.setColor(1, 1, 1, 1); gr.print(room .. "  green reach, pink = cut off by + pieces, red = + collider, grey wall; marks A reach B flat C south D lane", 20, Hh - 30)
    gr.setCanvas(); gr.pop()
    local fd = cv:newImageData():encode("png")
    local fh = io.open(KIT .. TAG .. "_amap_" .. room:gsub(":", "_") .. ".png", "wb"); fh:write(fd:getString()); fh:close()
  end
end

-- ---- the run --------------------------------------------------------------------------------------------------------------
do
  X.clock("13:00"); settle(200)
  if os.getenv("BR_ZOOM") == "1" then
    local ok, e = pcall(love.window.setMode, 600, 1300, { resizable = true })
    pcall(function() if love.resize then love.resize(love.graphics.getWidth(), love.graphics.getHeight()) end end)
    L("p8 PORTRAIT " .. tostring(ok) .. " now " .. love.graphics.getWidth() .. "x" .. love.graphics.getHeight()); wait(30)
  end
  local c = pf:content()
  local list = {}
  if (os.getenv("BR_ROOMS") or "") ~= "" then for w in os.getenv("BR_ROOMS"):gmatch("%S+") do list[#list + 1] = w end
  else
    local ks = {}
    for k, r in pairs(c.rooms) do if not (type(r.segment) == "table" and os.getenv("SEG") ~= "1") then ks[#ks + 1] = k end end
    table.sort(ks)
    for _, k in ipairs(ks) do list[#list + 1] = k end
    for k in pairs(c.overlays) do list[#list + 1] = k end
  end
  if os.getenv("LISTONLY") == "1" then -- polish12: the room list for the chunks
    local fh = io.open(KIT .. "rooms.txt", "wb"); fh:write(table.concat(list, " ")); fh:close()
    L("p8 LISTONLY " .. #list); return true
  end
  local skipTo = os.getenv("FROM")
  local go_ = not skipTo
  for _, room in ipairs(list) do
    if not go_ and room == skipTo then go_ = true end
    if go_ then
      local ok, err = pcall(auditRoom, room, 1)
      if not ok then F(room, "-", "INFO", "-", "audit error: " .. tostring(err)) end
      -- the table so far (a crash keeps what is done)
      local fh = io.open(KIT .. "sweep.tsv", "wb")
      fh:write("room\towner\tclass\tsev\twhere\tdetail\n")
      for _, r in ipairs(findings) do fh:write(table.concat(r, "\t"), "\n") end
      fh:close()
    end
  end
  L("p8 AUDIT done: " .. #findings .. " findings")
  return true
end
return false
