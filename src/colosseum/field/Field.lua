-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE COLOSSEUM FIELD (round 4): walk a room as Wes.
--
-- What Play opens (FieldApp; the round-2/3 viewer is one button away). A
-- room from the cache with its collision (FieldCollision), the player
-- character (the character table's row 1: CharTable), the room's NPCs where
-- its REL places them (RoomRel, cached in the index as rec.field) playing
-- their idle clips, and a follow camera. Everything comes from the cache;
-- the disc is not read.
--
-- CAMERA: the room camera DATs (fsys type 0x18) are event / cutscene
-- cameras (intro, news, carpet rides: 40 names on the disc), not the field
-- camera -- the game's field camera is code. This one is a follow camera at
-- a fixed bearing (the player turns it: Q/E, right stick, a two-finger or
-- right-half drag), smoothed, pitched ~30 degrees down.
--
--   round 5: walking into a door / exit plane goes through it, A (Enter /
--   Space / Z, pad A, touch A) talks to the NPC in front (FieldEvents)
--   keyboard  WASD / arrows move (camera-relative; run), hold Shift to walk,
--             Q E turn the camera, + - / wheel zoom, PgUp PgDn previous /
--             next room, N next entry point, C collision overlay, H HUD,
--             R render scale, V the viewer, O camera wall check, K the
--             disc's cull modes off, Esc / Backspace the launcher
--   gamepad   left stick move (a light push walks), right stick camera,
--             LB / RB room, X HUD, Y collision, BACK viewer, START / B launcher
--   touch     a virtual stick where the left half of the view is touched,
--             drag the right half to turn / pinch to zoom, buttons on top

local CmdlMesh = require("src.colosseum.render.CmdlMesh")
local TexCache = require("src.colosseum.render.TexCache")
local MM = require("src.colosseum.render.ModelMesh")
local FC = require("src.colosseum.field.FieldCollision")
local Actor = require("src.colosseum.field.FieldActor")
local CameraOcclusion = require("src.colosseum.field.CameraOcclusion")

local F = {}
F.__index = F

F.SCALES = { 1, 0.75, 0.5 }
-- the room Play opens (Phenac City's plaza: open, NPCs, slopes up to the
-- buildings), then fallbacks; entry = the REL entry point
F.START_ROOMS = { { "M1_out", 5 }, { "D1_out", 1 } }
F.FIRST_CAMERA = { yaw = 0, pitch = 0.85, dist = 80, height = 9 }
F.TURN_DEG = 720 -- degrees per second
F.WALK_STICK = 0.6
-- the dev top bar (BACK / MENU / HUD / COLL / ROOM / VIEWER / GFX): hidden by default (user request),
-- F3 or the pad's BACK/SELECT toggles it, a small tab at the top centre on phones; one switch for every field
F.barShown = false -- bar
F.BAR_KEY = "f3" -- bar
function F.toggleBar() F.barShown = not F.barShown end -- bar

local function isPhone()
  local os_ = love.system.getOS()
  return os_ == "Android" or os_ == "iOS"
end

-- opts = { cache, index, host, room = name, quality, entry }
function F.new(opts)
  opts = opts or {}
  local self = setmetatable({}, F)
  self.host = opts.host
  self.cache = opts.cache or require("src.colosseum.ColosseumCache").open(opts.version or "colosseum")
  pcall(function() require("src.colosseum.ColosseumAudio").attach(self.cache) end) -- round 14
  self.index = opts.index
  if not self.index then
    local Import = require("src.colosseum.ColosseumImport")
    local index, err = self.cache:loadLua(Import.INDEX)
    if type(index) ~= "table" then error("the Colosseum cache has no index: " .. tostring(err), 0) end
    self.index = index
  end
  if not self.index.characters then
    error("the Colosseum cache has no field data (cacheVersion 3) -- re-import the disc", 0)
  end
  self.quality = opts.quality or (isPhone() and "half" or "full")
  self.scaleIx = isPhone() and 2 or 1
  self.showHud = F.showHudDefault == true -- bar: the debug text overlay is off by default (H toggles; F.showHudDefault = true for harnesses)
  self.touches = {}
  self.fonts = {}
  self.frameMs, self.frameMax, self.fpsT = 0, 0, 0
  self.updMs, self.drawMs = 0, 0
  self.stats3d = { drawcalls = 0 }
  -- walkable rooms: those with a collision file
  self.rooms = {}
  for _, rec in ipairs(self.index.rooms or {}) do
    if rec.ccd then self.rooms[#self.rooms + 1] = rec end
  end
  if #self.rooms == 0 then error("no room in the cache has collision", 0) end
  -- name -> model records (characters are looked up by name)
  self.byName = {}
  for _, list in ipairs({ self.index.models or {}, self.index.trainers or {} }) do
    for _, rec in ipairs(list) do
      local l = self.byName[rec.name]
      if not l then l = {}; self.byName[rec.name] = l end
      l[#l + 1] = rec
    end
  end
  pcall(function() require("src.colosseum.field.Field21").beforeStart(self, opts) end) -- round 21: the new game's floor + bag
  local start, entry = 1, opts.entry
  local wanted = opts.room and { { opts.room, opts.entry } } or F.START_ROOMS
  for _, w in ipairs(wanted) do
    local found
    for i, rec in ipairs(self.rooms) do if rec.name == w[1] or rec.archive == w[1] then found = i; break end end
    if found then start, entry = found, w[2]; break end
  end
  -- round 6: the room script (FieldScripts: ScriptVM, the story flags)
  self.flags = opts.flags or self.flags
  self.props = require("src.colosseum.field.FieldProps").new(self) -- round 8: doors, props
  self.bag = require("src.colosseum.field.FieldBag").new(self) -- round 8: the field menu, bag, party
  self.scripts = (self.index and self.index.game == "xd" and require("src.xd.XdFieldScripts") or require("src.colosseum.field.FieldScripts")).new(self) -- xd3: XD's room scripts run live (src/xd/XdFieldScripts)
  self:loadRoom(start, entry)
  -- round 5: doors / exits and talk (FieldEvents)
  self.events = require("src.colosseum.field.FieldEvents").new(self)
  return self
end

function F:font(size)
  size = math.max(8, math.floor(size + 0.5))
  local f = self.fonts[size]
  if not f then f = love.graphics.newFont(size); self.fonts[size] = f end
  return f
end

-- the model record for a character name: the room's own archive first,
-- then the always-loaded field archives, then any
F.ARCHIVE_ORDER = { "field_common", "people_archive" }
function F:modelRec(name, archive)
  local l = name and self.byName[name]
  if not l then return nil end
  for _, rec in ipairs(l) do if rec.archive == archive and rec.anim then return rec end end
  for _, a in ipairs(F.ARCHIVE_ORDER) do
    for _, rec in ipairs(l) do if rec.archive == a and rec.anim then return rec end end
  end
  for _, rec in ipairs(l) do if rec.anim then return rec end end
  return l[1]
end

function F:character(id)
  return self.index.characters and self.index.characters[id] or nil
end

-- ---- rooms -----------------------------------------------------------------------
function F:unloadRoom()
  for _, m in pairs(self.models or {}) do if m.mesh then m.mesh:release() end end
  self.models = {}
  if self.room then self.room:release() end
  self.room, self.occ = nil, nil
  if self.overlay then self.overlay:release(); self.overlay = nil end
  if self.texCache then self.texCache:release() end
  self.texCache = nil
  self.npcs, self.player, self.coll = {}, nil, nil
  self.partner = nil -- round 7: rebuilt with the room's models
  if self.rec and self.rec.field then self.prevRid = self.rec.field.rid end -- round 7: native 94
  collectgarbage("collect")
end

function F:loadRoom(i, entryIx)
  self:unloadRoom()
  i = (i - 1) % #self.rooms + 1
  self.roomIx = i
  local rec = self.rooms[i]
  self.rec = rec
  local t0 = love.timer.getTime()
  self.texCache = TexCache.new(self.cache, self.index, { quality = self.quality })
  local room, err = CmdlMesh.load(self.cache, rec.file, self.texCache)
  self.room, self.loadError = room, not room and err or nil
  local Cmdl = require("src.colosseum.CmdlFormat")
  -- the camera keeps out of the room's walls (its render triangles)
  local roomBytes = Cmdl.decompress(self.cache:read(rec.file) or "")
  self.occ = roomBytes and CameraOcclusion.new(roomBytes) or nil
  roomBytes = nil
  local bytes, cerr = Cmdl.decompress(self.cache:read(rec.ccd))
  self.ccdBytes = bytes
  if bytes then self.coll, cerr = FC.new(bytes) end
  if self.coll and rec.plusRoom then self.coll.walls58 = false end -- story58: + rooms keep two-sided walls (field/Walls58)
  if self.coll and not rec.plusRoom and not rec.xd then self.coll.anySlope72 = true end -- story72: no slope limit on a disc floor (field/Floor72)
  if not self.coll then self.loadError = "collision: " .. tostring(cerr); error(self.loadError, 0) end
  self.triggerList = self.coll:triggerList()
  if self.props then self.props:load(rec) end -- round 8: the room's props / doors (before the setup: native 96)
  -- the player (character table row 1)
  local prow = self:character(require("src.colosseum.CharTable").PLAYER)
  local prec = self:modelRec(prow and prow.name, "field_common")
  if not prec then error("the player's model is not in the cache", 0) end
  local pm = Actor.model(self, prec)
  self.player = Actor.new(pm, prow, 0, 0, 0, 0)
  self.player.isPlayer = true
  if self.scripts then self.scripts:loadRoom(rec) end -- round 6: setup functions pick the rows
  self:placeNpcs()
  self:spawn(entryIx or 1)
  -- round 8: a room loaded any way (a warp, the debug room keys, a script)
  -- arms its triggers only once the player has stepped off them
  if self.events then self.events.armed = false end
  self.playerHidden = nil -- round 8: a scene that hid the player (native 50) does not carry into the next room
  if self.scripts then self.scripts:afterLoad() end
  self.loadMs = (love.timer.getTime() - t0) * 1000
  -- camera
  -- a fixed bearing: the camera south of the player (+z) looking north,
  -- as the rooms are laid out to be seen (the hotel's door, the plazas)
  self.camYaw = F.FIRST_CAMERA.yaw
  self.camPitch, self.camDist = F.FIRST_CAMERA.pitch, F.FIRST_CAMERA.dist
  self.camTarget = { self.player.x, self.player.y + F.FIRST_CAMERA.height, self.player.z }
  self.camDistEff = self.camDist
  local bm, bx = rec.bmin, rec.bmax
  self.far = 2000
  if bm and bx then self.far = math.max(2000, math.max(bx[1] - bm[1], bx[2] - bm[2], bx[3] - bm[3]) * 1.5) end
end

-- NPC rows of the room's REL: one per spot (a spot can carry rows for
-- several story states: the first row there is shown); rows at the origin
-- with no script are placeholders scripts move (not shown).
function F:placeNpcs()
  self._liveNpcs = self.npcs -- round 7
  self.npcs = {}
  self.npcSkipped = 0
  local field = self.rec.field
  if not field then return end
  local taken = {}
  -- round 5: at a shared spot the row with a talk message wins (the other
  -- rows are later story states with no script: FORMATS.md "Room REL")
  local talker = {}
  for _, n in ipairs(field.npcs or {}) do
    local key = ("%.1f,%.1f,%.1f"):format(n[1], n[2], n[3])
    if n.msg and not talker[key] then talker[key] = n end
  end
  -- round 6: with the room script loaded, its setup decides (FieldScripts)
  local scripted = self.scripts and self.scripts.vm and self.scripts.vis
  -- round 7: rows the scripts placed stand there; a row already standing
  -- keeps its actor (a scene's move goes on when another row shows)
  local placed = self.scripts and self.scripts.cut and self.scripts.cut.rowPlace or {}
  local live = {}
  for _, a in ipairs(self._liveNpcs or {}) do if a.row then live[a.row] = a end end
  for i, n in ipairs(field.npcs or {}) do
    local pl = placed[i]
    local key = pl and pl.x and ("p%d"):format(i) or ("%.1f,%.1f,%.1f"):format(n[1], n[2], n[3])
    local row = self:character(n.id)
    local rec = row and self:modelRec(row.name, self.rec.archive)
    local origin = not (pl and pl.x) and n[1] == 0 and n[2] == 0 and n[3] == 0 and (n.s or 0) == 0
    local pick
    if scripted then pick = self.scripts:visible(i) else pick = not talker[key] or talker[key] == n end
    if n.xdHide and not scripted then pick = false end -- xd2 (xd3: unless the live scripts decide): an XD row hidden at the load (XdImport.fieldRecord: row flag / the setup's native 35.16)
    if rec and not taken[key] and not origin and pick and live[i] and live[i].m.rec == rec then
      taken[key] = true
      self.npcs[#self.npcs + 1] = live[i]
    elseif rec and not taken[key] and not origin and pick then
      taken[key] = true
      local m = Actor.model(self, rec)
      if m.mesh then
        local a = Actor.new(m, row, pl and pl.x or n[1], pl and pl.y or n[2], pl and pl.z or n[3], pl and pl.f or n.f or 0)
        -- stand on the floor the data puts them on (snap within a step)
        local y = self.coll:floorAt(a.x, a.z, a.y + FC.STEP, FC.STEP * 2)
        if y and math.abs(y - a.y) < FC.STEP * 2 then a.y = y end
        a.frame = (#self.npcs * 7) % 30 -- not all in step
        a.source = n
        a.row = i
        self.npcs[#self.npcs + 1] = a
      else
        self.npcSkipped = self.npcSkipped + 1
      end
    else
      self.npcSkipped = self.npcSkipped + 1
    end
  end
  self._liveNpcs = nil
end

-- entry point k of the REL (else the floor nearest the room's middle)
function F:spawn(k)
  local p = self.player
  local entries = self.rec.field and self.rec.field.entries or {}
  self.entryIx = nil
  if #entries > 0 then
    k = (k - 1) % #entries + 1
    local e = entries[k]
    local y = self.coll:floorAt(e[1], e[3], e[2] + 10, 20)
    if y then
      p.x, p.y, p.z, p.facing = e[1], y, e[3], e.f or 0
      self.entryIx = k
      return
    end
  end
  local lo, hi = self.coll.floorMin, self.coll.floorMax
  local c = self.coll:nearestFloor((lo[1] + hi[1]) / 2, (lo[3] + hi[3]) / 2)
  if c then p.x, p.y, p.z = c[1], c[2], c[3] end
  p.facing = 0
end

-- ---- input -----------------------------------------------------------------------
-- returns ix, iy (camera space: iy forward), magnitude, walk held
function F:readMove()
  local ix, iy = 0, 0
  local k = love.keyboard.isDown
  if k("left") or k("a") then ix = ix - 1 end
  if k("right") or k("d") then ix = ix + 1 end
  if k("up") or k("w") then iy = iy + 1 end
  if k("down") or k("s") then iy = iy - 1 end
  local walk = k("lshift") or k("rshift")
  local mag = math.sqrt(ix * ix + iy * iy)
  if mag > 1 then ix, iy, mag = ix / mag, iy / mag, 1 end
  -- gamepads: the stick's tilt sets walk / run
  local ok, sticks = pcall(love.joystick.getJoysticks)
  if ok then
    for _, j in ipairs(sticks) do
      if j:isGamepad() then
        local lx, ly = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
        local m = math.sqrt(lx * lx + ly * ly)
        if m > 0.2 and m > mag then
          ix, iy, mag = lx / math.max(1, m), -ly / math.max(1, m), math.min(1, m)
          walk = walk or m < F.WALK_STICK
        end
      end
    end
  end
  do local px, py, pm = require("src.colosseum.PadInput41").move() -- r41: a gamepad's D-pad, a raw pad's hat / stick
    if pm > 0.2 and pm > mag then ix, iy, mag = px, py, pm end end
  -- the virtual stick
  local st = self.stick
  if st and st.mag > 0.15 and st.mag >= mag then
    ix, iy, mag = st.dx, -st.dy, st.mag
    walk = walk or st.mag < F.WALK_STICK
  end
  if self.autoMove then ix, iy, mag, walk = self.autoMove[1], self.autoMove[2], self.autoMove[3] or 1, self.autoMove[4] end
  return ix, iy, mag, walk
end

local function angDiff(a, b)
  local d = (b - a) % 360
  if d > 180 then d = d - 360 end
  return d
end

-- one move of the player by (mx, mz): floors, slope, step, walls, NPCs
function F:tryMove(mx, mz)
  local p, coll = self.player, self.coll
  local nx, nz = p.x + mx, p.z + mz
  nx, nz = coll:pushWalls(nx, p.y, nz, p.radius, p.height)
  local Slope = package.loaded["src.colosseum.plus.road.BikeSlope1"]; if Slope then nx, nz = Slope.walk(coll, p.x, p.y, p.z, nx, nz) end -- roadkit1: on the open roads no walking up more than 60 degrees
  -- NPC cylinders
  for _, n in ipairs(self.npcs) do
    local dx, dz = nx - n.x, nz - n.z
    local rr = p.radius + n.radius
    local d2 = dx * dx + dz * dz
    if d2 < rr * rr and math.abs(n.y - p.y) < p.height and (n.radius or 0) > 0 then -- legends18: a radius-0 actor (a walk-through prop: fern, grass, shrub, canopy; a captive / legendShow) no longer pushes Wes by his own radius - the ranch's (29,135) stick was a dry shrub
      local d = math.sqrt(d2)
      if d < 1e-4 then dx, dz, d = 1, 0, 1 end
      nx, nz = n.x + dx / d * rr, n.z + dz / d * rr
    end
  end
  local y, t = coll:floorAt(nx, nz, p.y, FC.STEP)
  if not y or not (FC.walkable(t) or (Slope and y <= p.y and Slope.landOf(coll))) then return false end -- roadkit1: down a cliff of the open road is free (nobody is ever stuck on a face)
  p.x, p.z, p.y = nx, nz, y
  p.floorAttr = t.attr
  return true
end

function F:update(dt)
  local t0 = love.timer.getTime()
  self.fpsT = self.fpsT + dt
  self.frameMs = self.frameMs * 0.9 + dt * 1000 * 0.1
  if dt * 1000 > self.frameMax then self.frameMax = dt * 1000 end
  if self.fpsT > 1 then self.fpsT, self.frameMaxShown, self.frameMax = 0, self.frameMax, 0 end
  dt = math.min(dt, 1 / 20)
  pcall(require("src.colosseum.ColosseumAudio").update) -- round 14: looping effects
  local p = self.player
  if not p then return end
  pcall(require("src.colosseum.field.HoOh73").tick, self, dt) -- story73: the disc's HO-OH gift after a CONTINUE (0x800886D0)
  -- camera turn / zoom (keyboard, right stick)
  local k = love.keyboard.isDown
  local camY0, camP0 = self.camYaw, self.camPitch -- coordfix camground: before the player's input
  if k("q") then self.camYaw = self.camYaw - dt * 1.8 end
  if k("e") then self.camYaw = self.camYaw + dt * 1.8 end
  if k("=") or k("kp+") then self.camDist = self.camDist * (1 - dt * 1.2) end
  if k("-") or k("kp-") then self.camDist = self.camDist * (1 + dt * 1.2) end
  if k("t") then self.camPitch = self.camPitch - dt * 1.2 end -- r41: the camera's pitch from the keyboard (T / G), as the right stick / a drag
  if k("g") then self.camPitch = self.camPitch + dt * 1.2 end
  local ok, sticks = pcall(love.joystick.getJoysticks)
  if ok then
    for _, j in ipairs(sticks) do
      if j:isGamepad() then
        local rx, ry = j:getGamepadAxis("rightx"), j:getGamepadAxis("righty")
        if math.abs(rx) > 0.2 then self.camYaw = self.camYaw + rx * dt * 2 end
        if math.abs(ry) > 0.2 then self.camPitch = self.camPitch + ry * dt * 1.2 end
      end
    end
  end
  do local cy, cp, cz = require("src.colosseum.PadInput41").camera() -- r41: triggers zoom, a raw pad's 2nd stick turns
    self.camYaw, self.camPitch = self.camYaw + cy * dt * 2, self.camPitch + cp * dt * 1.2
    if cz ~= 0 then self.camDist = self.camDist * (1 + cz * dt * 1.2) end end
  do local FP = package.loaded["src.colosseum.plus.outpost.OutpostFirst16"]; if FP and FP.on then self.camYaw = 2 * camY0 - self.camYaw end end -- fplook1: the stick / Q E swing the camera round Wes (right = the view turns left); through his eyes right looks right
  if self.camAdjust then pcall(self.camAdjust, self, camY0, camP0) end -- coordfix camground: CAMERA SPEED / INVERT on the input alone
  self.camPitch = math.max(0.12, math.min(1.35, self.camPitch))
  self.camDist = math.max(25, math.min(600, self.camDist))
  -- movement, camera-relative
  local ix, iy, mag, walk = self:readMove()
  if self.events and self.events:blocksMove() then mag = 0 end
  if mag > 0 and self.scripts and self.scripts.cut and self.scripts.cut.padOpen and not self.scripts.cut:padOpen() then mag = 0 end -- story60: the pad moves Wes only from the room loop's native 31
  if mag > 0.15 then
    local fx, fz = -math.sin(self.camYaw), -math.cos(self.camYaw)
    local rx, rz = math.cos(self.camYaw), -math.sin(self.camYaw)
    local dx, dz = fx * iy + rx * ix, fz * iy + rz * ix
    local l = math.sqrt(dx * dx + dz * dz)
    dx, dz = dx / l, dz / l
    local role = walk and "walk" or "run"
    local xv, xr = nil, nil; if F.speed_xdwalk1 then xv, xr = F.speed_xdwalk1(self, p, mag, walk); role = xr or role end -- xdwalk1: XD's player speed from the game's code + the stick curve (src/xd/XdWalk1)
    if not xv then local okc, cv, cr = pcall(require("src.colosseum.field.ColoWalk1").playerSpeed, self, p, mag, walk); if okc and cv then xv, role = cv, cr or role end end -- colowalk1: Colosseum's player speed from 0x8012E388 / 0x80188214 (src/colosseum/field/ColoWalk1)
    p:setRole(role)
    local speed = xv or Actor.clipSpeed(p.m, p.clipIx) or Actor.DEFAULT_SPEED[role]
    do local RS = package.loaded["src.colosseum.plus.shoes.RunShoes"]; if RS then local okR, v = pcall(RS.apply, self, p, speed, walk or role == "walk"); if okR and v then speed = v end end end -- shoes1: HEART OF ORRE's RUNNING SHOES (hold B)
    self.speed = speed
    -- turn toward the stick, move along the facing once roughly aligned
    local want = math.deg(math.atan2(dx, dz))
    local d = angDiff(p.facing, want)
    local turn = F.TURN_DEG * dt
    p.facing = (math.abs(d) <= turn) and want or (p.facing + (d > 0 and turn or -turn))
    local dist = speed * dt * (math.abs(d) > 100 and 0.3 or 1)
    local steps = math.max(1, math.ceil(dist / (p.radius * 0.4)))
    local mx, mz = dx * dist / steps, dz * dist / steps
    self.blocked = 0
    for _ = 1, steps do
      if not self:tryMove(mx, mz) then
        -- slide along the blocked axis
        if not self:tryMove(mx, 0) and not self:tryMove(0, mz) then self.blocked = self.blocked + 1 end
      end
    end
  else do local RS = package.loaded["src.colosseum.plus.shoes.RunShoes"]; if RS then RS.rest(p) end end end -- shoes1
  if mag <= 0.15 and not (self.scripts and self.scripts.cut and self.scripts.cut:drivesPlayer(true)) then -- round 7: scenes animate Wes
    p:setRole("idle")
    self.speed = 0
  end
  p:update(dt)
  for _, n in ipairs(self.npcs) do n:update(dt) end
  -- triggers touched (round 5: doors / exits)
  self.touching = self.coll:triggers(p.x, p.y, p.z, p.radius + 1, p.height)
  if self.events then self.events:afterMove(dt) end
  if self.events and self.events.black67 and not self.events.phase then require("src.colosseum.field.Black67").stale(self.events) end -- cpflow1: a hold left by a skipped fade-in (the + road's hand-off) no longer freezes the floor's scripts
  if self.scripts and not (self.events and self.events.black67) then self.scripts:update(dt) end -- story67: the floor's main starts with the fade in (0x80100B24 state 4)
  if self.props then self.props:update(dt) end -- round 8
  p = self.player -- a door may have loaded another room
  do local okW, FW = pcall(require, "src.colosseum.follow.Follow"); if okW then pcall(FW.tick, self, dt) end end -- follow1: the lead POKeMON follows Wes (follow/Follow)
  do local okC, C99 = pcall(require, "src.colosseum.field.Cam99"); if okC then pcall(C99.step, self, dt) end end -- r99: a disc room's camera rows / natives 127 / 147-150 (field/Cam99)
  -- camera follow (smoothed)
  local tx, ty, tz = p.x, p.y + (self.camHeight or F.FIRST_CAMERA.height), p.z -- xd34s: a room's own look height (Xd34Cam)
  if self.camFollow7 then local X10 = package.loaded["src.xd.XdCut10"]; if X10 then tx, ty, tz = X10.target(self, tx, ty, tz) end end -- xdcut7: XD's follow camera (33.18 / 33.33 / 33.62; src/xd/XdCut10; Colosseum never sets it)
  do local CE3 = package.loaded["src.colosseum.plus.polish.CamEdge3"]; if CE3 then tx, tz = CE3.hold(self, tx, tz) end end -- cpmap3: a + room's ends hold the camera (plus/polish/CamEdge3; disc rooms and XD: untouched)
  local c = self.camTarget
  local s = 1 - math.exp(-dt * 8)
  c[1], c[2], c[3] = c[1] + (tx - c[1]) * s, c[2] + (ty - c[2]) * s, c[3] + (tz - c[3]) * s
  pcall(require("src.colosseum.field.CamGround").guard, self, dt) -- coordfix camground: never under the ground (field/CamGround)
  -- pulled in front of a wall that would hide the player (fast in, slow out)
  local want = self.camDist
  if self.occ and not self.noOcclusion then
    local cp = math.cos(self.camPitch)
    local ex = c[1] + math.sin(self.camYaw) * cp * want
    local ey = c[2] + math.sin(self.camPitch) * want
    local ez = c[3] + math.cos(self.camYaw) * cp * want
    local t = require("src.colosseum.field.CamWalls").firstHit(self.occ, c[1], c[2], c[3], ex, ey, ez) -- front: OPTIONS > CAMERA WALLS (OFF = the game, no pull-in; field/CamWalls)
    self.occluded = t ~= nil
    if t then want = math.max(10, t * want - 3) end
  end
  do local okG, w2 = pcall(function() return require("src.colosseum.plus.polish.PolishCamGuard").field(self, c, want) end); if okG and type(w2) == "number" then want = w2 end end -- polish12: a + room's eye kept out of its walls / rock (polish/PolishCamGuard)
  local cur = self.camDistEff or want
  local rate = want < cur and 20 or 3
  self.camDistEff = cur + (want - cur) * (1 - math.exp(-dt * rate))
  self.updMs = self.updMs * 0.9 + (love.timer.getTime() - t0) * 1000 * 0.1
end

-- ---- layout / buttons --------------------------------------------------------------
function F:layout()
  local w, h = love.graphics.getDimensions()
  local u = math.max(0.75, math.min(w, h) / 720)
  local barH = math.floor(44 * u) -- bar
  local L = { w = w, h = h, u = u, top = F.barShown and barH or 0, barH = barH, barShown = F.barShown } -- bar
  L.view = { x = 0, y = L.top, w = w, h = h - L.top }
  local bw = math.floor(78 * u)
  local by = F.barShown and 0 or -barH - 8 -- bar: hidden buttons sit above the window (no taps reach them)
  L.buttons = { { id = "back", label = "< BACK", x = 0, y = by, w = bw, h = barH } } -- bar
  if not F.barShown and isPhone() and require("src.colosseum.ColoInput9").touchUi() then L.barTab = { x = math.floor(w / 2 - 32 * u), y = 0, w = math.floor(64 * u), h = math.floor(18 * u) } end -- bar
  local x = w
  for _, b in ipairs({ { id = "menu", label = "MENU" }, { id = "hud", label = "HUD" }, { id = "collision", label = "COLL" },
                       { id = "nextroom", label = "ROOM >" }, { id = "prevroom", label = "< ROOM" },
                       { id = "viewer", label = "VIEWER" } }) do
    x = x - bw
    L.buttons[#L.buttons + 1] = { id = b.id, label = b.label, x = x, y = by, w = bw - 4, h = barH } -- bar
  end
  L.stickR = math.floor(70 * u)
  return L
end

local function inside(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end

function F:action(id)
  if id == "back" then return self:back()
  elseif id == "menu" then if self.bag then self.bag:open() end -- round 8
  elseif id == "hud" then self.showHud = not self.showHud
  elseif id == "collision" then self:toggleOverlay()
  elseif id == "nextroom" then self:loadRoom(self.roomIx + 1)
  elseif id == "prevroom" then self:loadRoom(self.roomIx - 1)
  elseif id == "viewer" then if self.host and self.host.openViewer then self.host:openViewer(self.rec) end
  elseif id == "scale" then self.scaleIx = self.scaleIx % #F.SCALES + 1; self.canvas = nil
  elseif id == "entry" then self:spawn((self.entryIx or 0) + 1)
  end
end

function F:back()
  if self.host and self.host.quit then return self.host:quit() end
end

function F:toggleOverlay()
  if self.overlay then self.overlay:release(); self.overlay = nil; return end
  local ok, ov = pcall(require("src.colosseum.render.CollisionOverlay").new, self.ccdBytes,
    { slots = { [1] = true, [2] = true, [3] = true } })
  self.overlay = ok and ov or nil
end

function F:keypressed(key)
  if key == F.BAR_KEY then return F.toggleBar() end -- bar
  if self.scripts and self.scripts.shop and self.scripts.shop:keypressed(key) then return end -- round 7
  if self.bag and self.bag:keypressed(key) then return end -- round 8: M / Tab, the menu's keys
  if self.events and self.events:keypressed(key) then return end
  if self.scripts and self.scripts:keypressed(key) then return end
  if key == "escape" and not love.keyboard.isDown("lshift", "rshift") and self.bag then return self:action("menu") -- bar: Esc opens the START menu (Shift+Esc / the F3 bar's BACK leave to the launcher)
  elseif key == "escape" then return self:back() -- bar: Shift+Esc only (Backspace no longer leaves the game)
  elseif key == "pageup" then self:action("prevroom")
  elseif key == "pagedown" then self:action("nextroom")
  elseif key == "n" then self:action("entry")
  elseif key == "c" then self:action("collision")
  elseif key == "h" then self:action("hud")
  elseif key == "r" then self:action("scale")
  elseif key == "v" then self:action("viewer")
  elseif key == "o" then self.noOcclusion = not self.noOcclusion
  elseif key == "k" then self.noCull = not self.noCull -- compare: the disc's cull modes off
  end
end

function F:gamepadpressed(_, b)
  if self.scripts and self.scripts.shop and self.scripts.shop:gamepadpressed(b) then return end -- round 7
  if self.bag and self.bag:gamepadpressed(b) then return end -- round 8: START opens the menu
  if self.events and self.events:gamepadpressed(b) then return end
  -- coordinator 2026-12-17 (user): the debug shortcuts (room skip, HUD, collision) only while the dev bar is open
  if b == "leftshoulder" and F.barShown then self:action("prevroom")
  elseif b == "rightshoulder" and F.barShown then self:action("nextroom")
  elseif b == "x" and F.barShown then self:action("hud")
  elseif b == "y" and F.barShown then self:action("collision")
  elseif b == "back" then F.toggleBar() -- bar: was the viewer (VIEWER button / V key still open it)
  elseif b == "start" and self.bag then self:action("menu") -- bar: START opens the menu, B never quits the game from the field
  elseif b == "start" then self:back()
  end
end

function F:wheelmoved(_, y)
  self.camDist = self.camDist * (y > 0 and 0.88 or 1.14)
end

-- touch: the left half of the view is a virtual stick (its centre where the
-- finger lands), the right half turns the camera; two fingers pinch
function F:touchpressed(id, x, y)
  local L = self:layout()
  if self.scripts and self.scripts.shop and self.scripts.shop:touchpressed(L, x, y) then return end -- round 7
  if self.bag and self.bag:touchpressed(L, x, y) then return end -- round 8
  if self.events and self.events:touchpressed(L, x, y) then return end
  if inside(L.barTab, x, y) then F.toggleBar(); return end -- bar
  for _, b in ipairs(L.buttons) do
    if inside(b, x, y) then self.touches[id] = { button = b.id }; return end
  end
  if not inside(L.view, x, y) then return end
  if x < L.w / 2 and not self.stick then
    self.stick = { id = id, cx = x, cy = y, dx = 0, dy = 0, mag = 0, r = L.stickR }
    self.touches[id] = { stick = true }
  else
    self.touches[id] = { cam = true, x = x, y = y }
  end
end

function F:touchmoved(id, x, y)
  local t = self.touches[id]
  if not t then return end
  if t.stick and self.stick then
    local st = self.stick
    local dx, dy = (x - st.cx) / st.r, (y - st.cy) / st.r
    local m = math.sqrt(dx * dx + dy * dy)
    if m > 1 then dx, dy, m = dx / m, dy / m, 1 end
    st.dx, st.dy, st.mag = dx, dy, m
  elseif t.cam then
    local other
    for oid, o in pairs(self.touches) do if oid ~= id and o.cam then other = o end end
    local dx, dy = x - t.x, y - t.y
    if other then
      local d1 = math.sqrt((t.x - other.x) ^ 2 + (t.y - other.y) ^ 2)
      local d2 = math.sqrt((x - other.x) ^ 2 + (y - other.y) ^ 2)
      if d1 > 1 and d2 > 1 then self.camDist = self.camDist * d1 / d2 end
    else
      self.camYaw = self.camYaw - dx * 0.008
      self.camPitch = self.camPitch + dy * 0.006
    end
    t.x, t.y = x, y
  end
end

function F:touchreleased(id, x, y)
  local t = self.touches[id]
  self.touches[id] = nil
  if not t then return end
  if t.stick then self.stick = nil; return end
  if t.button then
    local L = self:layout()
    for _, b in ipairs(L.buttons) do if b.id == t.button and inside(b, x, y) then return self:action(b.id) end end
  end
end

-- ---- drawing -----------------------------------------------------------------------
function F:camera(vw, vh)
  -- round 7: a scene's script camera
  local cut = self.scripts and self.scripts.cut
  if cut and cut.cam then
    local vp, view = cut:camera(vw, vh, self.far)
    if vp then return vp, view end
  end
  local c = self.camTarget
  local cp = math.cos(self.camPitch)
  local dist = self.camDistEff or self.camDist
  local ex = c[1] + math.sin(self.camYaw) * cp * dist
  local ey = c[2] + math.sin(self.camPitch) * dist
  local ez = c[3] + math.cos(self.camYaw) * cp * dist
  local view = MM.lookAt(ex, ey, ez, c[1], c[2], c[3])
  local vp = MM.mul4(MM.perspective(math.rad(self.camFov or 45), vw / vh, 2, self.far or 4000), view) -- xd34s: a room's own fov (Xd34Cam)
  return vp, view
end

function F:draw3d(L)
  local scale = F.SCALES[self.scaleIx]
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local g = love.graphics
  local dg0 = require("src.colosseum.render.DrawGuard").depth() -- kyogre2: the stack depth before this draw (the DIVE crash: render/DrawGuard)
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  require("src.colosseum.render.gfx.Gfx").bind(self, "field") -- gfx: graphics settings target (MSAA / HDR / depth texture)
  do local r, gg, b = require("src.colosseum.models.ClearColour").get({ 0.36, 0.42, 0.5 }); g.clear(r, gg, b, 1, true, 1) end -- models r5: the game clears to black (models/ClearColour)
  local before = g.getStats()
  local vp, view = self:camera(vw, vh)
  self.viewProj, self.viewMat = vp, view
  if self._plusCut then require("src.colosseum.plus.polish.CutAway1").frame(self, vp, view, vw, vh) end -- cptc1: Heart of Orre sessions only (set by PlusField:inject): see-through round Wes when a roof / building hides him
  local opts = { flipY = -1, texMatrix = true, lights39 = self.lights39 } -- xd39o3: a scene file's lights (src/xd/Xd39Lights) for every character
  if self.room then
    self.room:draw(vp, { flipY = -1, texMatrix = true, view = view, noCull = self.noCull, pass = require("src.colosseum.render.XluPass77").first(self), lights = self.lights39 }) -- xd39o3: + the scene file's lights (nil = as before) -- story77: opaque parts now, translucent after the actors (render/XluPass77)
  end
  if self.props then self.props:draw(vp, view, opts) end -- round 8: doors / props
  local tp = 0
  local XL16 = package.loaded["src.xd.Xd39Xlu16"]; local ao16 = XL16 and XL16.opa(self, opts) or nil -- xd39o16: XD's opening floors: the actors' OPA parts now, their XLU parts after the room's XLU (src/xd/Xd39Xlu16; nil = as before, Colosseum never loads it)
  for _, n in ipairs(self.npcs) do n:draw(vp, view, ao16 or opts); tp = tp + (n.poseMs or 0) end
  do local DH = package.loaded["src.colosseum.plus.polish.DoorHall"]; if DH then pcall(DH.draw3d, self, vp, view, opts) end end -- cpdoor1: + sessions: the halls behind the + doors, their leaves in them (plus/polish/DoorHall)
  if self.player and not self.playerHidden then self.player:draw(vp, view, ao16 or opts); tp = tp + (self.player.poseMs or 0) end
  -- round 7: the partner (FieldCutscene)
  local pa = self.partner
  if pa and self.scripts and self.scripts.cut and self.scripts.cut:partnerShown() then pa:draw(vp, view, opts) end
  do local GL = package.loaded["src.colosseum.plus.glide.GlideLook1"]; if GL then pcall(GL.draw3d, self, vp, view, opts) end end -- glide1: the glider in his hands (plus/glide)
  do local EC = package.loaded["src.colosseum.plus.egg.EggCarry"]; if EC then local ok, e = pcall(EC.draw3d, self, vp, view, opts); if not ok then EC.stats.err = tostring(e) end end end -- eg1: the egg in his arms (plus/egg)
  do local FW = package.loaded["src.colosseum.follow.Follow"]; if FW then pcall(FW.draw3d, self, vp, view, opts) end end -- follow1: the walking POKeMON (follow/Follow)
  do local HF = package.loaded["src.colosseum.plus.finds.FindSparkle"]; if HF then pcall(HF.draw3d, self, vp, view, opts) end end -- hidfx1: + hidden finds' ground sparkle (plus/finds/FindSparkle; + sessions only)
  if self.scripts and self.scripts.cut and self.scripts.cut.spot60 then pcall(require("src.colosseum.field.Spot60").draw3d, self, vp, view, opts) end -- story60: native 131's surprise model
  pcall(require("src.colosseum.render.XluPass77").last, self, vp, view) -- story77: the room's translucent parts after everything opaque (render/XluPass77)
  if ao16 then pcall(XL16.last, self, vp, view, opts) end -- xd39o16: the actors' XLU parts (SHADOW LUGIA's eye flare over the sky)
  if self.xd39sea then pcall(require("src.xd.Xd39Lights").drawSea, self, vp, view, opts) end -- xd39o5: XD's opening near sea (45.19 object 0); xd39o6: after the room's XLU sea (it lies over it and writes no depth: drawn before, the room's sea painted it out except over the bodies)
  self.poseMs = tp
  if self.overlay then self.overlay:draw(vp, { flipY = -1 }) end
  local after = g.getStats()
  self.stats3d = { drawcalls = after.drawcalls - before.drawcalls }
  do local QM = package.loaded["src.colosseum.plus.ux.QuestMarkers"]; if QM then pcall(QM.draw3d, self, vp, view) end end -- plusux1: side-quest markers over + people (plus/ux/QuestMarkers)
  require("src.colosseum.render.gfx.Gfx").finish(self, vp, view) -- gfx: shadows / post-processing
  g.setCanvas()
  g.pop()
  require("src.colosseum.render.DrawGuard").unwind(dg0) -- kyogre2: a pass that errored between its push and pop left the canvas bound ("Cannot render a Canvas to itself")
  g.setColor(1, 1, 1)
  self.canvas:setFilter("linear", "linear")
  g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
end

function F:drawTop(L)
  local g = love.graphics
  if L.barShown == false then -- bar: hidden; phones get a small tab to open it
    local t = L.barTab
    if t then
      g.setColor(0.05, 0.05, 0.07, 0.55); g.rectangle("fill", t.x, t.y, t.w, t.h, 0, 0, 6, 6)
      g.setColor(1, 1, 1, 0.7); g.polygon("fill", t.x + t.w / 2 - 6 * L.u, t.y + 5 * L.u, t.x + t.w / 2 + 6 * L.u, t.y + 5 * L.u, t.x + t.w / 2, t.y + t.h - 4 * L.u)
      g.setColor(1, 1, 1, 1)
    end
    return
  end
  g.setColor(0.05, 0.05, 0.07, 1)
  g.rectangle("fill", 0, 0, L.w, L.top)
  local f = self:font(14 * L.u)
  g.setFont(f)
  for _, b in ipairs(L.buttons) do
    g.setColor(0.2, 0.22, 0.27, 1)
    g.rectangle("fill", b.x + 2, b.y + 4, b.w - 4, b.h - 8, 6, 6)
    g.setColor(1, 1, 1, 1)
    g.printf(b.label, b.x, b.y + (b.h - f:getHeight()) / 2, b.w, "center")
  end
  local title = "COLOSSEUM FIELD  " .. tostring(self.rec and self.rec.name or "")
  local x0 = L.buttons[1].w + 10
  local x1 = L.buttons[#L.buttons].x - 10
  if x1 - x0 > f:getWidth(title) then
    g.setColor(1, 0.8, 0.35, 1)
    g.print(title, x0, (L.top - f:getHeight()) / 2)
  end
end

function F:drawHud(L)
  local g = love.graphics
  local st = g.getStats()
  local p = self.player
  local lines = {}
  local rec = self.rec
  lines[#lines + 1] = ("%s  room %d/%d  entry %s  NPCs %d (rows %d)  load %.0f ms"):format(rec.name, self.roomIx,
    #self.rooms, tostring(self.entryIx or "-"), #self.npcs, #((rec.field or {}).npcs or {}), self.loadMs or 0)
  if p then
    lines[#lines + 1] = ("Wes (%s)  pos %.1f %.1f %.1f  facing %.0f  %s clip %s  speed %.0f%s  floor %s"):format(
      p.m.rec.name, p.x, p.y, p.z, p.facing % 360, p.role or "-", tostring(p.clipIx), self.speed or 0,
      (self.blocked or 0) > 0 and " (blocked)" or "", p.floorAttr and ("%08x"):format(p.floorAttr) or "-")
  end
  local tr = {}
  for _, t in ipairs(self.touching or {}) do tr[#tr + 1] = ("%d/c%x"):format(t.id, t.class) end
  local ids = 0
  for _ in pairs(self.triggerList or {}) do ids = ids + 1 end
  lines[#lines + 1] = ("triggers in room %d  touching %s  camera %.0f%s"):format(ids, #tr > 0 and table.concat(tr, " ") or "-",
    self.camDistEff or self.camDist, self.occluded and " (pulled in)" or "")
  lines[#lines + 1] = ("frame %.2f ms (max %.1f)  %d fps  update %.2f ms  draw %.2f ms  pose %.3f ms  3D draws %d  total %d"):format(
    self.frameMs, self.frameMaxShown or 0, love.timer.getFPS(), self.updMs, self.drawMs, self.poseMs or 0,
    self.stats3d.drawcalls or 0, st.drawcalls)
  lines[#lines + 1] = ("tex %.1f MB  lua %.1f MB  res %d%%  %s"):format(st.texturememory / 1048576,
    collectgarbage("count") / 1024, F.SCALES[self.scaleIx] * 100, self.texCache and (self.texCache.dxt and "DXT1" or "RGBA") or "")
  if self.events then lines[#lines + 1] = self.events:hudLine() end
  if self.scripts then lines[#lines + 1] = self.scripts:hudLine() end
  if self.scripts and self.scripts.cut then lines[#lines + 1] = self.scripts.cut:hudLine() end -- round 7
  if self.scripts and self.scripts.shop then lines[#lines + 1] = self.scripts.shop:hudLine() end
  if self.props then lines[#lines + 1] = self.props:hudLine() .. "  " .. require("src.colosseum.field.FieldScene8").hudLine(self.scripts) end -- round 8
  if self.loadError then lines[#lines + 1] = "LOAD ERROR: " .. tostring(self.loadError) end
  local f = self:font(12 * L.u)
  g.setFont(f)
  local lh = f:getHeight() + 2
  local h = #lines * lh + 8
  g.setColor(0, 0, 0, 0.55)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, h)
  g.setColor(1, 1, 1, 1)
  for i, s in ipairs(lines) do g.print(s, L.view.x + 6, L.view.y + 4 + (i - 1) * lh) end
end

function F:drawStick(L)
  local g = love.graphics
  local st = self.stick
  local cx, cy, r
  if st then cx, cy, r = st.cx, st.cy, st.r
  elseif love.touch and #love.touch.getTouches() == 0 and not isPhone() then return
  elseif (function() local I = package.loaded["src.colosseum.front.Input13"]; return I and I.overlayShown() end)() then return -- front r13: the GameCube overlay draws its own stick (the floating one still works)
  elseif (function() local HB = package.loaded["src.colosseum.plus.ux.HudBlock"]; return HB and HB.overlayHold and HB.overlayHold() end)() then return -- hud3: a full-screen menu is up (the overlay hid; this fallback stick stays hidden too)
  elseif not require("src.colosseum.ColoInput9").touchUi() then return -- road9: a pad / the keyboard in use: no touch stick until the next touch
  else r = L.stickR; cx, cy = L.view.x + r * 1.6, L.view.y + L.view.h - r * 1.6 end
  g.setColor(1, 1, 1, st and 0.22 or 0.12)
  g.circle("fill", cx, cy, r)
  g.setColor(1, 1, 1, st and 0.6 or 0.3)
  g.circle("line", cx, cy, r)
  local kx, ky = cx, cy
  if st then kx, ky = cx + st.dx * r, cy + st.dy * r end
  g.setColor(1, 0.85, 0.4, st and 0.85 or 0.4)
  g.circle("fill", kx, ky, r * 0.42)
end

function F:draw()
  local t0 = love.timer.getTime()
  local L = self:layout()
  love.graphics.clear(0, 0, 0, 1)
  self:draw3d(L)
  self:drawTop(L)
  if self.showHud then self:drawHud(L) end
  self:drawStick(L)
  if self.scripts and self.scripts.cut then self.scripts.cut:drawOverlay(L) end -- round 7: fades, emotes
  pcall(require("src.colosseum.field.HoOh73").draw, self, L) -- story74: the HO-OH gift scene (0x80265F94)
  if self.events then self.events:draw(L) end
  if self.scripts and self.scripts.shop then self.scripts.shop:draw(L) end -- round 7: mart / PC / heal
  if self.bag then self.bag:draw(L) end -- round 8: the field menu
  love.graphics.setColor(1, 1, 1, 1)
  self.drawMs = self.drawMs * 0.9 + (love.timer.getTime() - t0) * 1000 * 0.1
end

function F:quit()
  pcall(function() require("src.colosseum.ColosseumMusic").shutdown() end) -- round 15
  self:unloadRoom()
end

return F
