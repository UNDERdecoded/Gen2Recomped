-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 18: THE PROLOGUE's IN-ENGINE SCENES (names prefixed "pro": DEOXYS' plus/space/SpaceScene owns p.sceneCam / p.alert; the user's cutscene request: the hideout intro, GONZAP's
-- briefing, sneaking past the guards, the SNAG MACHINE theft, P2's convoy and relay hut). The game's field scenes move a
-- camera of their own, walk and turn the cast, play their clips, raise the "!" over a head, cue sounds, fade and shake;
-- these calls give a + script the same (PrologueScript adds them to the script api while the prologue module is loaded):
--   p.proCam{ x, y, z, yaw, pitch, dist, secs }  the scene camera glides (eased) to look at (x, y, z) from yaw / pitch
--                                                  (degrees) / dist; without x / z it keeps the current target
--   p.proCamEnd(secs)                            glides back to the field's own camera, then hands it back
--   p.proShake(amp, secs)                             the screen shakes (the camera's target jitters)
--   p.proAlert(id)                                    the game's own "!" over an NPC (or "player") (field/Spot60, sound 0x47)
--   p.proWalk(x, z, secs)                       Wes walks there (the field's own walking: collision, clips, turning)
--   p.proFace(deg) / p.proClip(model, clip, archive)  Wes turns / plays a clip of a disc model of Wes (by
--                                                  reference: the model and its clips are the player's own import)
--   p.proSfx(id)                                      a disc sound row (ColosseumAudio)
-- The scene camera never ends inside a wall: its eye is pulled in front of the room's own render triangles by the
-- field camera's own rule (field/CamWalls over CameraOcclusion). Each scene's script holds the scene lock (p.lock / p.unlock) and
-- every wait here has a time cap, so a scene can never stall the game.

local M = {}
M.stats = { pans = 0, ends = 0, shakes = 0, alerts = 0, walks = 0, walkCapped = 0, clips = 0, sounds = 0, drawn = 0 }
M.cam = nil      -- { f, from, to (table | "live"), t, secs }
M.shakeS = nil   -- { f, amp, t, secs }
M.walk = nil     -- { f, x, z, move }

local function ease(t) t = math.max(0, math.min(1, t)); return t * t * (3 - 2 * t) end
local function lerpA(a, b, t) local d = (b - a + math.pi) % (2 * math.pi) - math.pi; return a + d * t end

-- the field camera's live state (what the player's camera shows now)
local function live(f)
  local c = f.camTarget or { 0, 0, 0 }
  return { c[1], c[2], c[3], f.camYaw or 0, f.camPitch or 0.6, f.camDistEff or f.camDist or 100 }
end

function M.current(f)
  local c = M.cam
  if not (c and c.f == f) then return nil end
  local to = c.to == "live" and live(f) or c.to
  local k = ease(c.secs > 0 and c.t / c.secs or 1)
  local a = c.from
  return { a[1] + (to[1] - a[1]) * k, a[2] + (to[2] - a[2]) * k, a[3] + (to[3] - a[3]) * k,
    lerpA(a[4], to[4], k), a[5] + (to[5] - a[5]) * k, a[6] + (to[6] - a[6]) * k }
end

function M.install()
  local Field = require("src.colosseum.field.Field")
  if Field._p18scene then return end
  Field._p18scene = true
  local oCam = Field.camera
  Field.camera = function(self, vw, vh)
    local s = M.shakeS
    local jx, jy = 0, 0
    if s and s.f == self then
      local k = 1 - math.min(1, s.t / math.max(0.01, s.secs))
      jx, jy = (math.random() * 2 - 1) * s.amp * k, (math.random() * 2 - 1) * s.amp * k
    end
    local cur = M.current(self)
    if cur then
      local MM = require("src.colosseum.render.ModelMesh")
      local tx, ty, tz = cur[1] + jx, cur[2] + jy, cur[3]
      local cp = math.cos(cur[5])
      local dist = cur[6]
      local ex, ey, ez = tx + math.sin(cur[4]) * cp * dist, ty + math.sin(cur[5]) * dist, tz + math.cos(cur[4]) * cp * dist
      if self.occ then
        -- (the field camera's own rule, field/CamWalls under OPTIONS > CAMERA WALLS: back faces - a roof seen from
        -- above, a wall's outside - do not stop it; forcing every face pulled the eye under the hideout's roof slab)
        local okH, hit = pcall(require("src.colosseum.field.CamWalls").firstHit, self.occ, tx, ty, tz, ex, ey, ez)
        if okH and hit then
          dist = math.max(8, hit * dist - 3)
          ex, ey, ez = tx + math.sin(cur[4]) * cp * dist, ty + math.sin(cur[5]) * dist, tz + math.cos(cur[4]) * cp * dist
          M.stats.pulled = (M.stats.pulled or 0) + 1
        end
      end
      M.stats.drawn = M.stats.drawn + 1
      local view = MM.lookAt(ex, ey, ez, tx, ty, tz)
      local vp = MM.mul4(MM.perspective(math.rad(45), vw / vh, 2, self.far or 4000), view)
      M.lastEye = { ex, ey, ez }
      return vp, view
    end
    if jx ~= 0 or jy ~= 0 then
      local c = self.camTarget
      c[1], c[2] = c[1] + jx, c[2] + jy
      local vp, view = oCam(self, vw, vh)
      c[1], c[2] = c[1] - jx, c[2] - jy
      return vp, view
    end
    return oCam(self, vw, vh)
  end
end

-- the prologue's tick (Prologue.tick): the tweens, the shake, Wes's scripted walk
function M.tick(f, dt)
  dt = dt or 0
  local c = M.cam
  if c then
    if c.f ~= f then M.cam = nil
    else
      c.t = math.min(c.secs, c.t + dt)
      if c.to == "live" and c.t >= c.secs then M.cam = nil end
    end
  end
  local s = M.shakeS
  if s then s.t = s.t + dt; if s.t >= s.secs or s.f ~= f then M.shakeS = nil end end
  local w = M.walk
  if w then
    local p = f and f.player
    if w.f ~= f or not p then M.walk = nil
    else
      local dx, dz = w.x - p.x, w.z - p.z
      local d = math.sqrt(dx * dx + dz * dz)
      w.t = w.t + dt
      if d < 3 or w.t > w.cap then
        if d >= 3 then M.stats.walkCapped = M.stats.walkCapped + 1; local y = f.coll and f.coll:floorAt(w.x, w.z, p.y + 20, 60); p.x, p.z = w.x, w.z; if y then p.y = y end end
        if f.autoMove == w.move then f.autoMove = w.prev end
        M.walk = nil
        w.done = true
      else
        -- the field's own walk: a stick tilt toward the spot, camera-relative (Field:readMove / its move loop)
        local wx, wz = dx / d, dz / d
        local yaw = f.camYaw or 0
        w.move[1] = wx * math.cos(yaw) - wz * math.sin(yaw)
        w.move[2] = -wx * math.sin(yaw) - wz * math.cos(yaw)
        w.move[3], w.move[4] = 1, true
        if f.autoMove ~= w.move then w.prev = f.autoMove; f.autoMove = w.move end
      end
    end
  end
end

-- ---- fix-plus 1: the shot's subject height and the eye's guard --------------------------------------------------
M.AIM_Y = 13          -- u over the floor a scene shot aims at (a standing person's face; people are ~17 tall)
M.GUARD_OFFS = { 35, -35, 70, -70, 110, -110, 150, -150, 180 }
M.stats.guarded, M.stats.rebeared, M.stats.pulledIn = 0, 0, 0
local function floorAt(f, x, z, y)
  local c = f and f.coll
  if not (c and c.floorAt) then return nil end
  local ok, fy = pcall(c.floorAt, c, x, z, (y or 0) + 40, 120)
  return ok and fy or nil
end
-- the target's height: the floor under (x, z) (else the authored y) + AIM_Y
function M.aimY(f, x, z, y)
  local fy = floorAt(f, x, z, y or 0)
  return (fy or y or 0) + M.AIM_Y
end
-- to = { x, y, z, yaw, pitch, dist } (radians) -> the same shot with its eye over the room's floor: the eye and the
-- line's middle need a floor under them (an eye out past a disc room's walls sees them cut through the frame); else the
-- nearest bearing that has one, else the eye comes in (at most to 40 % of its distance)
function M.guard(f, to)
  if not (f and f.coll) then return to end
  local tx, ty, tz, yaw, pitch, dist = to[1], to[2], to[3], to[4], to[5], to[6]
  local cp = math.cos(pitch)
  local function over(yw, d)
    for _, k in ipairs({ 1, 0.6 }) do
      local ex, ez = tx + math.sin(yw) * cp * d * k, tz + math.cos(yw) * cp * d * k
      if not floorAt(f, ex, ez, ty) then return false end
    end
    return true
  end
  if over(yaw, dist) then return to end
  M.stats.guarded = M.stats.guarded + 1
  for _, off in ipairs(M.GUARD_OFFS) do
    local y2 = yaw + math.rad(off)
    if over(y2, dist) then M.stats.rebeared = M.stats.rebeared + 1; return { tx, ty, tz, y2, pitch, dist } end
  end
  local d = dist
  for _ = 1, 8 do
    d = d * 0.88
    if over(yaw, d) then break end
  end
  M.stats.pulledIn = M.stats.pulledIn + 1
  return { tx, ty, tz, yaw, pitch, math.max(dist * 0.4, d) }
end

-- ---- the script calls (PrologueScript adds them to p) ------------------------------------------------------------
function M.script(p)
  M.install()
  M.stats.apis = (M.stats.apis or 0) + 1
  local function session() return require("src.colosseum.plus.prologue.Prologue").session end
  local function F() local s = session(); return s and s.field and s.field:field() or nil end
  local host = { npc = function(id) local s = session(); return s and s.field and s.field.npcIndex and s.field.npcIndex[id] end }
  local function waitUntil(cond, cap)
    local t0 = love and love.timer and love.timer.getTime() or os.clock()
    for _ = 1, 100000 do
      if cond() then return true end
      local now = love and love.timer and love.timer.getTime() or os.clock()
      if now - t0 > cap then return false end
      p.wait(0)
    end
    return false
  end
  function p.proCam(t)
    local f = F()
    if not f then M.stats.noField = (M.stats.noField or 0) + 1; return end
    t = t or {}
    -- a road segment's people stand in road units (ROAD): `road = true` turns x / z into the world's; `dyaw` = a turn
    -- from the field camera's own bearing (the road's frame turns with its bends)
    if t.road and t.x and t.z then
      local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
      local rs = RP and RP.state
      if rs and rs.f == f and rs.frame then local wx, wz = rs.frame:toWorld(t.x, t.z); t = setmetatable({ x = wx, z = wz }, { __index = t }) end
    end
    if t.dyaw then t = setmetatable({ yaw = math.deg(f.camYaw or 0) + t.dyaw }, { __index = t }) end
    local from = M.current(f) or live(f)
    local y0 = from
    local to = { t.x or y0[1], t.y or (t.x and (f.coll and f.coll:floorAt(t.x, t.z, (f.player and f.player.y or 0) + 30, 80) or y0[2]) + 12) or y0[2], t.z or y0[3],
      t.yaw and math.rad(t.yaw) or y0[4], t.pitch and math.rad(t.pitch) or y0[5], t.dist or y0[6] }
    if t.y and t.x then to[2] = t.y end
    -- fix-plus 1 (user: "cutscene cameras frame enemies' FEET instead of their faces"; "clip scenery"): an authored
    -- target is a spot on the floor (the scripts give the floor's y, -4 .. 0) - aim at a standing person's face height
    -- over the floor there; and the eye must stand over the room's own floor (not out past its walls, where the walls
    -- cut through the frame): another bearing, else nearer (M.guard)
    if t.x and t.z and not t.rawY then to[2] = M.aimY(f, t.x, t.z, t.y or to[2]) end
    if not t.road and not t.noGuard then to = M.guard(f, to) end
    do local SCm, RPm = package.loaded["src.colosseum.plus.scene.SceneCam"], package.loaded["src.colosseum.plus.road.RoadPatch"]; if SCm and not SCm.OFF and p.sceneCam and RPm and RPm.state and RPm.state.f == f then M.stats.pans = M.stats.pans + 1; SCm.proShot(p, to, tonumber(t.secs) or 1.2); return end end -- scenes1: on a road the scene camera is SpaceScene's (ticked in every room; the bike holds) - the same target / yaw / pitch / dist (plus/scene/SceneCam)
    M.cam = { f = f, from = from, to = to, t = 0, secs = tonumber(t.secs) or 1.2 }
    M.stats.pans = M.stats.pans + 1
  end
  function p.proCamEnd(secs)
    if p._proScene then p._proScene = nil; p.sceneEnd(tonumber(secs) or 0.8); p.wait((tonumber(secs) or 0.8) + 0.05); p.sceneBars(false); return end -- scenes1: a road scene (above) hands the view back
    local f = F()
    if not (f and M.cam and M.cam.f == f) then M.cam = nil; return end
    M.cam = { f = f, from = M.current(f), to = "live", t = 0, secs = tonumber(secs) or 0.8 }
    M.stats.ends = M.stats.ends + 1
    waitUntil(function() return M.cam == nil end, (tonumber(secs) or 0.8) + 1)
    M.cam = nil
  end
  function p.proShake(amp, secs)
    if p._proScene and p.sceneShake then p.sceneShake(tonumber(amp) or 2, tonumber(secs) or 0.6); return end -- scenes1: a road scene's shake
    local f = F()
    if not f then return end
    M.shakeS = { f = f, amp = tonumber(amp) or 2, t = 0, secs = tonumber(secs) or 0.6 }
    M.stats.shakes = M.stats.shakes + 1
  end
  function p.proAlert(id)
    local f = F()
    local cut = f and f.scripts and f.scripts.cut
    if not cut then return false end
    local a = id == "player" and f.player or (host.npc and host.npc(id))
    if not a then return false end
    local okS, r = pcall(require("src.colosseum.field.Spot60").add, cut, a)
    if okS and r then M.stats.alerts = M.stats.alerts + 1 end
    return okS and r
  end
  function p.proWalk(x, z, cap)
    local f = F()
    if not (f and f.player) then return end
    M.walk = { f = f, x = x, z = z, move = { 0, 0, 0, true }, t = 0, cap = tonumber(cap) or 6 }
    M.stats.walks = M.stats.walks + 1
    local w = M.walk
    waitUntil(function() return w.done or M.walk ~= w end, (tonumber(cap) or 6) + 2)
    if M.walk == w then M.walk = nil; if f.autoMove == w.move then f.autoMove = w.prev end end
  end
  function p.proFace(deg)
    local f = F()
    if f and f.player then f.player.facing = tonumber(deg) or f.player.facing end
  end
  -- a clip of a disc model of Wes (ken_c1: the opening's own Wes) on the player for `secs`; the field model comes back
  function p.proClip(model, clip, archive, secs)
    local f = F()
    local a = f and f.player
    if not a then return false end
    local rec = f.modelRec and f:modelRec(model, archive)
    if not rec then return false end
    local A = require("src.colosseum.field.FieldActor")
    local okM, m = pcall(A.model, f, rec)
    if not (okM and m and m.anims and clip and clip >= 1 and clip <= #m.anims.clips) then return false end
    local keep = { m = a.m, role = a.role, clipIx = a.clipIx, clip = a.clip, frame = a.frame }
    a.m, a.role, a.clipIx, a.clip, a.frame, a.oneShot = m, "script", clip, A.clip(m, clip), 0, false
    M.stats.clips = M.stats.clips + 1
    p.wait(tonumber(secs) or 1.2)
    a.m, a.role, a.clipIx, a.clip, a.frame, a.oneShot = keep.m, nil, nil, nil, 0, nil
    pcall(a.setRole, a, "idle")
    return true
  end
  function p.proSfx(id)
    if type(id) ~= "number" then return end
    pcall(function() require("src.colosseum.ColosseumAudio").play(id) end)
    M.stats.sounds = M.stats.sounds + 1
  end
end

-- a room change or the scene's end: nothing of a scene is left behind
function M.reset()
  M.cam, M.shakeS = nil, nil
  if M.walk and M.walk.f and M.walk.f.autoMove == M.walk.move then M.walk.f.autoMove = M.walk.prev end
  M.walk = nil
end

return M
