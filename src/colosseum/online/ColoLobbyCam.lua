-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COUNTER'S CAMERA (online round 5).
--
-- While the link counter's windows are up at Pyrite Colosseum's counter
-- (ColoLobbyScreens, `lobby` windows), the field's follow camera sat behind
-- Wes against the hall's wall and the occlusion pull-in put it inside his
-- coat (round 4's counter shots). The room has no event camera of its own
-- for the counter (FieldEventCam's cameras are the scenes'), so this one is
-- RECONSTRUCTED: a two-shot of Wes and the receptionist from the side, the
-- clearest of a ring of bearings around the pair (the room's own render
-- triangles, CameraOcclusion:firstHit, decide which are clear), preferring
-- the bearings square to the pair (both faces seen).
--
-- The field's camera is wrapped per field instance while the windows are
-- up and put back when they close; the follow camera's state is untouched.
-- Round 6: framed for the windows (Wes was partly behind the stage list):
-- the pair in the screen's left part, far enough back to fit there.
-- No game data in this file.

local Cam = {}

Cam.DIST = 62        -- field units from the pair's middle (the least)
Cam.MAX_DIST = 120
Cam.PITCH = 0.30     -- radians above the horizon
Cam.HEIGHT = 11      -- the look-at point above the floor
Cam.MIN_DIST = 26
Cam.STEPS = 24
Cam.FOV = math.rad(45)
-- round 6: the windows' room. The counter's lists sit on the right (ColoLobbyScreens:
-- x1 - w - 24, w up to 380 of 640) and its line box along the bottom, so the pair is
-- framed in the LEFT part of the screen: its middle at NDC x = FRAME_X, its spread at
-- most FRAME_W wide (NDC), BODY units of margin each side; the 4:3 screen assumed for
-- the distance (the field's own aspect for the aim).
Cam.FRAME_X = -0.62
Cam.FRAME_W = 0.62
Cam.BODY = 5
Cam.ASPECT = 640 / 480

local function MM() return require("src.colosseum.render.ModelMesh") end

-- the distance that fits a lateral spread `lat` into FRAME_W at aspect a
function Cam.fitDist(lat, a)
  local tanH = math.tan(Cam.FOV / 2) * (a or Cam.ASPECT)
  return (lat + 2 * Cam.BODY) / (Cam.FRAME_W * tanH)
end

-- the camera spot for player p and npc n in field f: { eye, at, yaw, dist, clear, lat }
-- round 6: every candidate (bearing x pitch) is checked by rays from the eye to
-- both people's chest and head and to the pair's middle (the room's own render
-- triangles); the clearest wins, then the nearest that still fits the frame.
Cam.PITCHES = { 0.30, 0.48 }
Cam.GRID_X = { -0.3, 0, 0.3 }   -- around the pair's place on screen (NDC, in units of the half-width)
Cam.GRID_Y = { -0.3, 0.15, 0.55 }
Cam.HEAD = 16
function Cam.solve(f, p, n)
  if not (p and n) then return nil end
  local mx, mz = (p.x + n.x) / 2, (p.z + n.z) / 2
  local my = math.max(p.y, n.y) + Cam.HEIGHT
  local ax, az = n.x - p.x, n.z - p.z
  local sep = math.sqrt(ax * ax + az * az)
  local axis = math.atan2(ax, az)
  local occ = f and f.occ
  local targets = {
    { mx, my, mz }, { p.x, p.y + Cam.HEIGHT - 2, p.z }, { n.x, n.y + Cam.HEIGHT - 2, n.z },
    { p.x, p.y + Cam.HEAD, p.z }, { n.x, n.y + Cam.HEAD, n.z } }
  local best
  for _, pitch in ipairs(Cam.PITCHES) do
    for i = 0, Cam.STEPS - 1 do
      local yaw = axis + i * 2 * math.pi / Cam.STEPS
      local s = math.abs(math.sin(yaw - axis))
      -- both faces seen without the pair spreading over the windows: about 55 degrees off the axis
      local sq = 1 - math.abs(s - 0.82)
      -- a little behind Wes's shoulder rather than behind her
      local side = math.cos(yaw - axis) < 0 and 0.25 or 0
      local lat = sep * s
      local need = math.max(Cam.DIST, math.min(Cam.MAX_DIST, Cam.fitDist(lat)))
      local cp = math.cos(pitch)
      local ex, ey, ez = mx + math.sin(yaw) * cp * need, my + math.sin(pitch) * need, mz + math.cos(yaw) * cp * need
      local t = occ and occ:firstHit(mx, my, mz, ex, ey, ez) or nil
      local free = t and math.max(0, t * need - 3) or need
      local dist = math.max(Cam.MIN_DIST * 0.6, free)
      -- the rays from where the eye will be
      local fx, fy, fz = mx + math.sin(yaw) * cp * dist, my + math.sin(pitch) * dist, mz + math.cos(yaw) * cp * dist
      local clear = 0
      for _, tg in ipairs(targets) do
        local h = occ and occ:firstHit(fx, fy, fz, tg[1], tg[2], tg[3]) or nil
        if not h or h > 0.97 then clear = clear + 1 end
      end
      -- the frame's open space: rays through a 3 x 3 grid around the pair (where it will
      -- be on screen) to 90 % of its distance; room geometry before that = clutter
      local open, grid = 0, 0
      if occ then
        local vx, vy, vz = mx - fx, my - fy, mz - fz
        local vl = math.sqrt(vx * vx + vy * vy + vz * vz)
        vx, vy, vz = vx / vl, vy / vl, vz / vl
        local hz = math.max(1e-6, math.sqrt(vx * vx + vz * vz))
        local rx, rz = -vz / hz, vx / hz
        local ux, uy, uz = -rz * vy, rz * vx - rx * vz, rx * vy -- right x forward
        local tanV = math.tan(Cam.FOV / 2)
        local tanH = tanV * Cam.ASPECT
        for _, gx in ipairs(Cam.GRID_X) do
          for _, gy in ipairs(Cam.GRID_Y) do
            local dx, dy, dz = vx + rx * gx * tanH + ux * gy * tanV, vy + uy * gy * tanV, vz + rz * gx * tanH + uz * gy * tanV
            local k = dist * 0.9
            local hit = occ:firstHit(fx, fy, fz, fx + dx * k, fy + dy * k, fz + dz * k)
            grid = grid + 1
            if not hit then open = open + 1 end
          end
        end
      end
      local openFrac = grid > 0 and open / grid or 1
      -- both people inside the frame's room (their feet and heads, after the aim)
      local inside = Cam.inside({ eye = { fx, fy, fz }, at = { mx, my, mz } }, { p, n })
      local score = (clear / #targets) * 4 + openFrac * 3 + inside * 3 + (free / need) + sq * 0.5 + side - (dist / Cam.MAX_DIST)
      if free < Cam.MIN_DIST then score = score - 3 end
      if not best or score > best.score then
        best = { yaw = yaw, pitch = pitch, dist = dist, score = score, clear = t == nil, rays = clear, open = openFrac, inside = inside, lat = lat, need = need }
      end
    end
  end
  local cp = math.cos(best.pitch)
  best.at = { mx, my, mz }
  best.eye = { mx + math.sin(best.yaw) * cp * best.dist, my + math.sin(best.pitch) * best.dist,
               mz + math.cos(best.yaw) * cp * best.dist }
  return best
end

-- the look-at point that puts the pair's middle at NDC (FRAME_X, FRAME_Y): the aim
-- turns right of the pair (the screen's right of the eye) and down by that much
Cam.FRAME_Y = 0.12
function Cam.aim(shot, aspect)
  local e, a = shot.eye, shot.at
  local fx, fy, fz = a[1] - e[1], a[2] - e[2], a[3] - e[3]
  local h = math.sqrt(fx * fx + fz * fz)
  if h < 1e-6 then return a end
  local d = math.sqrt(fx * fx + fy * fy + fz * fz)
  -- right on screen = forward x up (y up): (-fz, fx) / h
  local rx, rz = -fz / h, fx / h
  local tanV = math.tan(Cam.FOV / 2)
  local tanH = tanV * (aspect or Cam.ASPECT)
  local off = -Cam.FRAME_X * d * tanH
  local down = Cam.FRAME_Y * d * tanV / math.max(0.3, h / d)
  return { a[1] + rx * off, a[2] - down, a[3] + rz * off }
end
-- the share of the people's feet / heads that land inside the frame's room
-- (x in FRAME_LEFT..FRAME_RIGHT, y in FRAME_BOTTOM..FRAME_TOP, NDC) for a shot
Cam.FRAME_LEFT, Cam.FRAME_RIGHT, Cam.FRAME_BOTTOM, Cam.FRAME_TOP = -0.97, -0.24, -0.62, 0.9
function Cam.inside(shot, people)
  local aim = Cam.aim(shot, Cam.ASPECT)
  local e = shot.eye
  local vp = MM().mul4(MM().perspective(Cam.FOV, Cam.ASPECT, 2, 4000), MM().lookAt(e[1], e[2], e[3], aim[1], aim[2], aim[3]))
  local n, ok = 0, 0
  for _, q in ipairs(people) do
    for _, hgt in ipairs({ 0, Cam.HEAD }) do
      local x, y, z = q.x, q.y + hgt, q.z
      local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
      n = n + 1
      if cw > 0 then
        local nx = (vp[1] * x + vp[2] * y + vp[3] * z + vp[4]) / cw
        local ny = (vp[5] * x + vp[6] * y + vp[7] * z + vp[8]) / cw
        if nx >= Cam.FRAME_LEFT and nx <= Cam.FRAME_RIGHT and ny >= Cam.FRAME_BOTTOM and ny <= Cam.FRAME_TOP then ok = ok + 1 end
      end
    end
  end
  return n > 0 and ok / n or 0
end

Cam.SIGN = 1 -- (set to -1 if a build's lookAt mirrors the screen's x)

-- put the counter camera on (idempotent per npc)
function Cam.apply(f, npc)
  if not (f and f.player and npc) then return false end
  local st = f._coloLobbyCam
  if st and st.npc == npc then return true end
  if st then Cam.release(f) end
  local s = Cam.solve(f, f.player, npc)
  if not s then return false end
  local orig = rawget(f, "camera")
  st = { npc = npc, shot = s, orig = orig, base = f.camera }
  f._coloLobbyCam = st
  f.camera = function(self, vw, vh)
    local cut = self.scripts and self.scripts.cut
    if cut and cut.cam then -- a scene's own camera still wins
      return st.base(self, vw, vh)
    end
    local e = st.shot.eye
    local a = st.shot.at
    if Cam.SIGN ~= 0 then
      local aim = Cam.aim(st.shot, vw / vh)
      a = { st.shot.at[1] + (aim[1] - st.shot.at[1]) * Cam.SIGN, aim[2], st.shot.at[3] + (aim[3] - st.shot.at[3]) * Cam.SIGN }
    end
    local view = MM().lookAt(e[1], e[2], e[3], a[1], a[2], a[3])
    local vp = MM().mul4(MM().perspective(Cam.FOV, vw / vh, 2, self.far or 4000), view)
    return vp, view
  end
  Cam.stats.applied = Cam.stats.applied + 1
  return true
end

function Cam.release(f)
  local st = f and f._coloLobbyCam
  if not st then return false end
  f.camera = st.orig -- nil: the class's method again
  f._coloLobbyCam = nil
  return true
end

function Cam.active(f) return f ~= nil and f._coloLobbyCam ~= nil end

Cam.stats = { applied = 0 }

return Cam
