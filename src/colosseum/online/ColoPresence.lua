-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- OTHER PLAYERS IN THE ROOM, AS THE DISC'S OWN PEOPLE (online round 1).
--
-- Each world member standing in the room Wes is in becomes a GHOST: a field
-- actor (field/FieldActor) of the character-table row their look names
-- (ColoLook; Wes by default), with that row's idle / walk / run clips, on
-- the room's collision floor, gliding to where their last position said.
--
-- Ghosts are NOT in field.npcs (the story's scripts, talk and collision
-- never see them) and are passable. They are drawn in the field's own 3D
-- pass: FieldProps:draw runs inside Field:draw3d's canvas with the camera's
-- matrices, so the props object's draw is wrapped (per field instance) to
-- draw the ghosts right after the props -- the same depth buffer, the same
-- lights path, no edit to the field's files. The models live in
-- field.models (released with the room), so a room change rebuilds them.
--
-- Name tags and chat bubbles are 2D, drawn by ColoOnline over the field
-- from Presence.tags (projected with the field's own view-projection).

local Pos = require("src.colosseum.online.ColoPos")
local Look = require("src.colosseum.online.ColoLook")

local Pr = {}

Pr.TELEPORT = 120       -- further than this from the target: jump there
Pr.STOP = 0.6           -- closer than this: arrived
Pr.LOST = 6             -- seconds without an update while "moving": stand
Pr.BUBBLE_SECONDS = 5
Pr.NAME_LIFT = 0.5      -- units above the model's top for the name tag (the camera looks down
                        -- steeply: a point well above the head projects off to the side)

-- per field: { ghosts = { [pid] = ghost }, room = name, models = field.models }
local function state(f)
  local st = f._coloGhosts
  if not st then
    st = { ghosts = {} }
    f._coloGhosts = st
  end
  return st
end
Pr.state = state

local function Actor() return require("src.colosseum.field.FieldActor") end

-- the model record for a character row (nil: none / no model)
local function recFor(f, rowId)
  local row = f.character and f:character(rowId)
  if not row or not row.name then return nil, nil end
  local rec = f.modelRec and f:modelRec(row.name, "field_common")
  if not (rec and rec.anim) then return nil, row end
  return rec, row
end

-- round 2: the look's per-part colours dress the model (ColoLookParts: a
-- proxy mesh with painted textures); a model that cannot be dressed takes
-- the round-1 whole-model tint in the TOP colour
function Pr.dressed(f, m, parts, tint)
  local LP = require("src.colosseum.online.ColoLookParts")
  if parts then
    local okD, proxy, why = pcall(LP.dress, f, m, parts)
    if okD and proxy then return LP.wear(m, proxy), Look.colour(tint), nil end
    return m, Look.colour(tint) or LP.fallbackTint(parts), okD and why or tostring(proxy)
  end
  return m, Look.colour(tint), nil
end

function Pr.makeGhost(f, pid, member)
  local rowId, tint, parts = Look.resolve(member.look)
  local rec, row = recFor(f, rowId)
  if not rec then rowId = Look.PLAYER_ROW; rec, row = recFor(f, rowId) end
  if not rec then return nil end
  local okM, m0 = pcall(Actor().model, f, rec)
  if not okM or not m0 or not m0.mesh then return nil end
  local m, colour, undressed = Pr.dressed(f, m0, parts, tint)
  local room, x, z, facing, mv, upper = Pos.decode(member.pos, Pos.bigField(f)) -- cpride1: a road's scaled places, mv "bike"
  if not room then return nil end
  local p = f.player
  -- round 3: the floor the sender is on (lowest / upper: ColoPos's UPPER bit)
  local y = f._ev34 and p and p.y or Pos.pickFloor(Pos.floors(f.coll, x, z), upper, nil)
    or (f.coll and f.coll:floorAt(x, z, (p and p.y or 0) + 40, 0)) or (p and p.y or 0)
  local a = Actor().new(m, row, x, y, z, facing)
  local g = { pid = pid, actor = a, name = member.name or "?", lookSig = Look.signature(member.look),
              tint = colour, dressed = m ~= m0, undressed = undressed, tx = x, tz = z, tf = facing, mv = mv, row = rowId, upper = upper,
              lastS = member.pos and member.pos.s, heardAt = love and love.timer and love.timer.getTime() or 0 }
  a.isGhost = true
  -- onlinebusy1: the smoothed path (ColoGhostMotion)
  g.motion = require("src.colosseum.online.ColoGhostMotion").new(x, z, facing, state(f).clock or 0)
  return g
end

-- onlinebusy1 (user: "other players' walking looks choppy"): interpolated,
-- buffered ghost motion (ColoGhostMotion); false = round 1's glide
Pr.SMOOTH = true

-- cptrail5 (user: "the online players aren't playing wes' proper walking
-- animation"): a ghost plays the clips of its table row's walk / run slots
-- (the ones the local Wes plays, FieldActor.roleClip), and the clip advances
-- with the ground it covers: rate = smoothed speed / the speed that clip is
-- authored for at rate 1 (Path44.speeds of the row = the game's own walk
-- (s 1) and run (s 2) speeds, Wes 17.4 / 43.3 u/s), clamped GAIT_MIN..MAX so
-- a slow arrival or a catch-up never freezes or blurs the legs. Idle = 1.
-- false = the old fixed rate (the clip ran at Wes's rate whatever the speed).
Pr.GAIT5 = true
Pr.GAIT_MIN, Pr.GAIT_MAX = 0.55, 1.6
function Pr.gaitRate(a, role, speed)
  if role ~= "walk" and role ~= "run" then return 1 end
  local okP, P = pcall(require, "src.colosseum.field.Path44")
  local w, r
  if okP and P and P.speeds then local okS, w0, r0 = pcall(P.speeds, a); if okS then w, r = w0, r0 end end
  local fps = (okP and P and P.FPS) or 60
  local nominal = w and ((role == "run" and r or w) * fps)
    or require("src.colosseum.field.FieldActor").DEFAULT_SPEED[role]
  if not (nominal and nominal > 0 and speed) then return 1 end
  return math.max(Pr.GAIT_MIN, math.min(Pr.GAIT_MAX, speed / nominal))
end

local function angDiff(a, b)
  local d = (b - a) % 360
  if d > 180 then d = d - 360 end
  return d
end

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end

-- the floor under (x, z) nearest the ghost's height (a step up, any drop);
-- round 3: with the sender's UPPER bit, its floor (ColoPos.pickFloor)
local function floorFor(f, x, z, y, upper)
  local coll = f.coll
  if f._ev34 then return f.player and f.player.y or y end -- an event room: no collision of its own
  if not coll then return y end
  if upper ~= nil then
    local py = Pos.pickFloor(Pos.floors(coll, x, z), upper, y)
    if py then return py end
  end
  local okF, fy = pcall(coll.floorAt, coll, x, z, y + 12, 0)
  if okF and fy and fy > y - 60 then return fy end
  local okT, ty = pcall(coll.floorAt, coll, x, z, 100000, 0)
  if okT and ty then return ty end
  return y
end

-- one frame: who is here, where they go, their clips
function Pr.update(f, members, dt)
  if not (f and f.player and f.rec) then return end
  local st = state(f)
  -- a room load released the meshes (Field:unloadRoom): start over
  local room = Pos.roomOf(f)
  if st.room ~= room or st.models ~= f.models then
    st.ghosts = {}
    st.room, st.models = room, f.models
  end
  -- onlinebusy1: the motion clock (the field's own steps, so a sped-up or
  -- slowed run keeps the buffer in step with the frames it draws)
  st.clock = (st.clock or 0) + (dt or 0)
  -- round 3: an event room (Event34) draws its own scene: ghosts join its pass
  if f._ev34 then Pr.attachEvent(f, f._ev34) end
  local seen = {}
  for pid, m in pairs(members or {}) do
    seen[pid] = true
    local g = st.ghosts[pid]
    if g and g.lookSig ~= Look.signature(m.look) then g = nil end
    if not g then
      g = Pr.makeGhost(f, pid, m)
      st.ghosts[pid] = g
    end
    if g then
      g.name = m.name and (m.name .. (m.v and "+" or "")) or g.name -- priv1: + = the Link Hub verified this name
      g.busy = m.busy
      local room, x, z, facing, mv, upper, glv = Pos.decode(m.pos, Pos.bigField(f)) -- cpride1 -- glide1: + glv
      if room and m.pos.s ~= g.lastS then
        g.tx, g.tz, g.tf, g.mv, g.lastS, g.heardAt, g.upper = x, z, facing, mv, m.pos.s, now(), upper
        if g.motion then require("src.colosseum.online.ColoGhostMotion").push(g.motion, st.clock, x, z, facing, mv) end
      end
      if glv then g.glV = glv end -- glide1
      if m.emote then
        g.emote = m.emote
      end
    end
  end
  for pid in pairs(st.ghosts) do if not seen[pid] then st.ghosts[pid] = nil end end
  -- glide
  local GM = Pr.SMOOTH and require("src.colosseum.online.ColoGhostMotion") or nil
  for _, g in pairs(st.ghosts) do
    local a = g.actor
    if GM and g.motion then
      local x, z, facing, role, speed = GM.step(g.motion, st.clock, dt)
      a.x, a.z, a.facing = x, z, facing
      a.y = floorFor(f, a.x, a.z, a.y, g.upper)
      a:setRole(role)
      if Pr.GAIT5 then a.rate = Pr.gaitRate(a, role, speed) end -- cptrail5: Wes's own walk / run clip, paced to the ground speed
      if g.mv == "bike" then pcall(require("src.colosseum.online.ColoRide1").update, f, g, dt, speed) end -- cpride1: a rider's bike
      if g.mv == "glide" or g.glOn then pcall(require("src.colosseum.plus.glide.GlideLook1").ghost, f, g, dt) end -- glide1: a gliding player
      a:update(dt)
      goto continue
    end
    local dx, dz = g.tx - a.x, g.tz - a.z
    local d = math.sqrt(dx * dx + dz * dz)
    local role = "idle"
    if d > Pr.TELEPORT then
      a.x, a.z = g.tx, g.tz
      a.y = floorFor(f, a.x, a.z, a.y, g.upper)
      a.facing = g.tf
    elseif d > Pr.STOP then
      role = g.mv == "run" and "run" or "walk"
      local speed = Actor().DEFAULT_SPEED[role] or 40
      -- catch up when behind (updates come at <= 10 Hz)
      speed = math.max(speed, d * 6)
      local step = math.min(d, speed * dt)
      a.x, a.z = a.x + dx / d * step, a.z + dz / d * step
      a.y = floorFor(f, a.x, a.z, a.y, g.upper)
      local want = math.deg(math.atan2(dx, dz))
      local turn = 720 * dt
      local diff = angDiff(a.facing, want)
      a.facing = math.abs(diff) <= turn and want or (a.facing + (diff > 0 and turn or -turn))
    else
      local diff = angDiff(a.facing, g.tf)
      local turn = 540 * dt
      a.facing = math.abs(diff) <= turn and g.tf or (a.facing + (diff > 0 and turn or -turn))
    end
    a:setRole(role)
    a:update(dt)
    ::continue::
  end
end

-- the field's 3D pass (inside its canvas): every ghost
-- round 4: on a ride (Event34: Wes on the train's joint) the others ride
-- with him - the ride's own matrix, each a seat aside (RECONSTRUCTED: the
-- ride has one seat; positions in the walkable room mean nothing there)
Pr.RIDE_GAP = 7
function Pr.rideOffset(k)
  local side = (k % 2 == 1) and 1 or -1
  return side * Pr.RIDE_GAP * math.ceil(k / 2)
end

function Pr.draw3d(f, vp, view, opts)
  local st = f and f._coloGhosts
  if not st or st.models ~= f.models then return end
  local g = love.graphics
  local ev = f._ev34
  local okR, ride = false, nil
  if ev and ev.rideMatrix then okR, ride = pcall(ev.rideMatrix, ev) end
  ride = okR and ride or nil
  local pids = {}
  for pid in pairs(st.ghosts) do pids[#pids + 1] = pid end
  table.sort(pids, function(a, b) return tostring(a) < tostring(b) end)
  for k, pid in ipairs(pids) do
    local gh = st.ghosts[pid]
    local c = gh.tint
    if c then g.setColor(c[1], c[2], c[3], 1) else g.setColor(1, 1, 1, 1) end
    local a = gh.actor
    if ride then
      local MM = require("src.colosseum.render.ModelMesh")
      local W = MM.mul4(ride, { 1, 0, 0, Pr.rideOffset(k), 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 })
      a.world = function() return W end
      gh.onRide = true
      local h = (a.height or 17) + Pr.NAME_LIFT
      gh.rideTop = { W[4] + W[2] * h, W[8] + W[6] * h, W[12] + W[10] * h }
      st.rideVp = vp
      pcall(a.draw, a, vp, view, opts)
      a.world = nil
    else
      gh.onRide = nil
      -- cpride1: a rider (mv "bike") on a road: its bike + its look in the riding pose (ColoRide1)
      local okB, drawn = false, false
      if gh.mv == "bike" then okB, drawn = pcall(require("src.colosseum.online.ColoRide1").drawGhost, f, gh, vp, view, opts) end
      if not (okB and drawn) then
        if c then g.setColor(c[1], c[2], c[3], 1) else g.setColor(1, 1, 1, 1) end
        pcall(a.draw, a, vp, view, opts)
        if gh.glOn then g.setColor(1, 1, 1, 1); pcall(require("src.colosseum.plus.glide.GlideLook1").ghostWing, f, gh, vp, view, opts) end -- glide1
      end
    end
  end
  g.setColor(1, 1, 1, 1)
  -- round 7: the disc's "!" balloon for the "!" emote (ColoEmote7)
  pcall(function() require("src.colosseum.online.ColoEmote7").draw3d(f, vp, view, opts) end)
end

-- wrap the field's props draw (once per field instance) so ghosts share
-- the 3D pass
function Pr.attach(f)
  if not f or f._coloGhostDraw then return end
  local props = f.props
  if not (props and props.draw) then return end
  local orig = props.draw
  props.draw = function(pp, vp, view, opts, ...)
    local r = orig(pp, vp, view, opts, ...)
    local RPd = package.loaded["src.colosseum.plus.road.RoadPatch"]
    if RPd and RPd.state and RPd.state.f == f and rawget(f, "draw3d") == RPd.draw3d then return r end -- cpride1: a road's pass draws the ghosts itself
    local ok, err = pcall(Pr.draw3d, f, vp, view, opts)
    if not ok and not f._coloGhostWarned then
      f._coloGhostWarned = true
      pcall(function() require("src.core.Logger").warn("colosseum online: ghost draw: %s", tostring(err)) end)
    end
    return r
  end
  f._coloGhostDraw = orig
end

-- round 3: an event room's draw (its scene over the walkable room) draws the
-- ghosts too; heights there are the local player's (no collision of its own)
function Pr.attachEvent(f, ev)
  if not ev or ev._coloGhostDraw or type(ev.draw) ~= "function" then return end
  local orig = ev.draw
  ev._coloGhostDraw = orig
  ev.draw = function(e, vp, view, opts, ...)
    local r = orig(e, vp, view, opts, ...)
    pcall(Pr.draw3d, f, vp, view, opts)
    return r
  end
end

function Pr.ghosts(f)
  local st = f and f._coloGhosts
  return st and st.ghosts or {}
end

function Pr.count(f)
  local n = 0
  for _ in pairs(Pr.ghosts(f)) do n = n + 1 end
  return n
end

-- the ghost Wes faces within talk reach (nearest), or nil
function Pr.facing(f, reach, angle)
  local p = f and f.player
  if not p then return nil end
  local best, bd
  for _, g in pairs(Pr.ghosts(f)) do
    local a = g.actor
    local dx, dz = a.x - p.x, a.z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= (reach or 20) and math.abs(a.y - p.y) < 14 then
      local bearing = math.deg(math.atan2(dx, dz))
      if math.abs(angDiff(p.facing, bearing)) <= (angle or 60) and (not bd or d < bd) then best, bd = g, d end
    end
  end
  return best, bd
end

-- a world point -> screen, through the field's last view-projection
-- (Field:draw3d keeps it in f.viewProj; L.view is where the canvas lands)
function Pr.project(f, L, x, y, z)
  local m = f and f.viewProj
  if not (m and L and L.view) then return nil end
  local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
  local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
  local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
  if cw <= 0.01 then return nil end
  local nx, ny = cx / cw, cy / cw
  if nx < -1.2 or nx > 1.2 or ny < -1.2 or ny > 1.2 then return nil end
  local v = L.view
  return v.x + (nx * 0.5 + 0.5) * v.w, v.y + (0.5 - ny * 0.5) * v.h, cw
end

-- the tags to draw: { x, y, name, bubble, busy } (screen space)
function Pr.tags(f, L, client)
  local out = {}
  -- chat / emote stamps are the client's clock (WorldClient:now)
  local t = client and client.now and client:now() or now()
  for pid, g in pairs(Pr.ghosts(f)) do
    local a = g.actor
    local top = a.y + (a.height or 17) + Pr.NAME_LIFT
    if g.mv == "bike" then top = top + require("src.colosseum.online.ColoRide1").TAG_LIFT end -- cpride1: over the rider on the bike
    local sx, sy, depth
    if g.onRide and g.rideTop and f._ev34 then
      -- round 4: riding (the event scene's own camera)
      local st = f._coloGhosts
      sx, sy, depth = Pr.project({ viewProj = st and st.rideVp }, L, g.rideTop[1], g.rideTop[2], g.rideTop[3])
    else
      sx, sy, depth = Pr.project(f, L, a.x, top, a.z)
    end
    do local DO14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]; local pl = f.player; if sx and DO14 and DO14.inside and pl and math.abs((a.y or 0) - (pl.y or 0)) > 400 then sx = nil end end -- obase3: inside a BUILD-14 room (high in the pocket) the players out on the land show no name tag at the screen's edge
    if sx then
      local bubble
      local log = client and client.log
      if log then
        for i = #log.lines, 1, -1 do
          local e = log.lines[i]
          if e.kind == "chat" and e.pid == pid then
            if e.t and t - e.t < Pr.BUBBLE_SECONDS then bubble = e.text end
            break
          end
        end
      end
      local emote = g.emote and t - (g.emote.at or 0) < 3 and g.emote.e or nil
      out[#out + 1] = { x = sx, y = sy, depth = depth, name = g.name, bubble = bubble, emote = emote,
                        busy = g.busy, pid = pid }
    end
  end
  table.sort(out, function(a, b) return a.depth > b.depth end)
  return out
end

return Pr
