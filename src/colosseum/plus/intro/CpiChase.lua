-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpchase1a): THE BEASTS' CHASES. The user (2026-12-26): "Can we add a chase scene for all
-- of them in anime live action style?" - all of them, full chases. Each beast's capture is now CHASE -> fight -> hurt ->
-- faint -> capture: a chase shot (this file) plays right before its fight shot (CpiShots4) and hard-cuts into it (the
-- fight's fade-in and name card are dropped when its chase played: CpiShots4.CHASED). Live-action anime direction (CpiAnime:
-- speed lines, whip pans, crash zooms, low tracking shots, hit-stop, slow-mo ramps, smears) and a different place, kind
-- of pursuit and counter-attack per beast:
--   1.4a0 RAIKOU on the STORM PLAIN  - two hover-bikes run it down through the rain; net darts miss by a hair; it leaps a
--                                      rock ridge, blasts the second bike off the plain with a bolt; drones drop ahead
--   1.4b0 ENTEI down the CALDERA     - a harpoon gunship hunts it down the slope with mortars and grapple lines; it burns
--                                      a line through, sets the gunship's engine on fire, leaps a lava channel
--   1.4c0 SUICUNE across the LAKE    - it runs ON the water; two jet boats chase it, a net shot splashes short, a boat cuts
--                                      across and it leaps clean over it, a geyser flips the other; buoys splash down ahead
-- The beasts run on a procedural GALLOP over their idle clip (CpiRig "aim" on each leg + a fold of the lower leg, spine
-- flex, head counter-bob, tail stream; CpiRig.quad gait parts), grounded per frame (CpiGround: no floating), a stride
-- phase integrated from the path speed so the feet keep pace, banking into turns. Paths stay inside each place's
-- prop-free zones (CpiBeastLand.clear: the storm's camera ring, the caldera's crane corridor, the open lake) and end on the
-- fight's mark facing the fight's way. Vehicles are built here in code (original shapes); drones are CpiSet2's.
-- Original code. -- cpchase1a

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Set = require("src.colosseum.plus.intro.CpiSet")
local Set2 = require("src.colosseum.plus.intro.CpiSet2")
local Land = require("src.colosseum.plus.intro.CpiBeastLand")
local Water = require("src.colosseum.plus.intro.CpiWater")
local Anime = require("src.colosseum.plus.intro.CpiAnime")
local Sh4 = require("src.colosseum.plus.intro.CpiShots4")
local Gait = require("src.colosseum.plus.intro.CpcGait") -- cpgait1: distance-driven stride, walk / trot / gallop
local Clips = require("src.colosseum.plus.intro.CpcClips") -- cpgait2: the beasts' authored walk / trot / gallop clips
local Craft = require("src.colosseum.plus.intro.CpiCraft") -- cpintro12: the hunter craft models (CpiCraft.USE = false -> the code-built ones below)
local M = {}
local sin, cos, pi, min, max, abs, sqrt, floor = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.floor
local ramp = Cam.ramp
local C = Set.C

M.DUR = 10.0 -- s per chase (the user chose FULL chases, 8-12 s)
M.IDS = { raikou = "1.4a0", entei = "1.4b0", suicune = "1.4c0" }
M.FIGHT = { raikou = "1.4a", entei = "1.4b", suicune = "1.4c" }
M.ORDER = { "1.4a0", "1.4a", "1.4b0", "1.4b", "1.4c0", "1.4c" } -- (CpiShots.ORDER's beast act)
-- the gallop per beast: hz = strides / s at full speed, vfull = the speed (u/s) of a full stride, reach = leg swing
-- (forward / back tangent of the leg's aim), fold = the lower leg's tuck (rad), bob = the suspension (x height),
-- spine = the back's flex (rad), tail = its lift (rad)
M.GAIT = {
  raikou = { hz = 2.3, vfull = 30, reach = 0.8, fold = 0.9, bob = 0.07, spine = 0.08, tail = 0.25 },
  entei = { hz = 2.0, vfull = 28, reach = 0.75, fold = 0.85, bob = 0.06, spine = 0.07, tail = 0.2 },
  suicune = { hz = 2.4, vfull = 30, reach = 0.85, fold = 0.95, bob = 0.08, spine = 0.08, tail = 0.3 },
}
M.LEGS = { { "hindA", 0.0 }, { "hindB", 0.07 }, { "foreA", 0.5 }, { "foreB", 0.43 } } -- (rotary gallop: hind pair, then fore pair)

-- the paths: { t, x, z } keys (Catmull-Rom; the last segment eases to a stop), endF = the fight's facing
M.PATH = {
  raikou = { { 0, 74, -52 }, { 1.2, 90, -8 }, { 2.45, 82, 38 }, { 3.7, 52, 74 }, { 5.0, 8, 90 }, { 6.1, -31, 78 },
    { 6.8, -22, 58 }, { 7.6, -15, 37 }, { 8.4, -8, 19 }, { 9.0, -3, 7 }, { 9.6, 0, 0 }, endF = Cam.norm({ 0.4, 0, -1 }) },
  entei = { { 0, -76, -104 }, { 1.5, -55, -66 }, { 3.0, -24, -40 }, { 4.2, -6, -30 }, { 4.8, -2, -29 }, { 5.6, 10, -27 },
    { 6.6, 30, -10 }, { 7.6, 30, 18 }, { 8.3, 12, 33 }, { 9.0, -9, 22 }, { 9.45, -3, 7 }, { 9.9, 0, 0 }, endF = Cam.norm({ 0.5, 0, -1 }) },
  suicune = { { 0, -122, 40 }, { 1.5, -84, -22 }, { 3.0, -24, -70 }, { 4.4, 44, -80 }, { 5.2, 70, -66 }, { 6.0, 92, -34 },
    { 7.0, 96, 26 }, { 8.1, 48, 58 }, { 8.8, 20, 32 }, { 9.35, 6, 10 }, { 9.9, 0, 0 }, endF = Cam.norm({ -0.6, 0, -1 }) },
}
-- the beats (local seconds)
M.BEAT = {
  raikou = { jump = { 5.15, 5.85 }, jumpH = 12, bolt = 6.85, boom = 7.05, brake = 9.0 },
  entei = { harpoon = 3.6, burn = 4.25, flame = { 4.8, 5.6 }, jump = { 6.05, 6.75 }, jumpH = 11, brake = 9.0 },
  suicune = { net = 2.6, jump = { 4.25, 5.0 }, jumpH = 14, geyser = 5.9, brake = 9.0 },
}
-- cpintro15: THE CREW CLOSE-UPS. USER 2026-12-26: "A close-up of each vehicle in its chase and an enemy driving it : the
-- camera rarely lets them fill the frame". One anime beat per chase (shot-clock window t0..t1, played at CU_RATE so it
-- lasts ~1.0-1.2 s on screen; the paths are not retimed): the hunter craft fills the frame, the camera locked to it (its
-- model space: eye0 -> eye1 dolly, aim, fov push-in) with handheld shake, speed lines and a smear, the crew acting (lean
-- into the turn, a shout and a point at the beast, a hand closing on the trigger), the cockpit's glow on their visors;
-- then the hard cut back to the beast. who = which craft: bike 1 (Raikou), the gunship (Entei), boat 1 (Suicune).
M.CU_RATE = 0.6
M.CU = {
  raikou = { t0 = 3.0, t1 = 3.7, kind = "bike", eye0 = { 3.6, 4.2, 6.6 }, eye1 = { 2.4, 3.7, 4.3 }, aim = { 0, 2.9, 0.2 }, fov0 = 46, fov1 = 38, face = { 0.2, 0.5, 0.7 } },
  entei = { t0 = 2.85, t1 = 3.45, kind = "gunship", eye0 = { -7.5, 5.2, 18.5 }, eye1 = { -2.7, 2.7, 11.2 }, aim = { 0, 1.4, 5.5 }, aim1 = { 0, 1.75, 7.4 }, fov0 = 46, fov1 = 28, face = { 0.45, 0.8, 1.0 } },
  suicune = { t0 = 2.0, t1 = 2.6, kind = "boat", eye0 = { 6.8, 4.6, 14.0 }, eye1 = { 3.8, 3.7, 9.6 }, aim = { 0, 2.8, 1.8 }, fov0 = 44, fov1 = 34, face = { 0.2, 0.5, 0.7 } },
}
-- the close-up's camera + effects for this frame (pose = the craft's pose this frame); returns the crew pose overrides
function M.closeUp(S, who, lt, pose)
  local C = M.CU[who]
  local u = Cam.clamp and Cam.clamp((lt - C.t0) / (C.t1 - C.t0), 0, 1) or max(0, min(1, (lt - C.t0) / (C.t1 - C.t0)))
  local e = u * u * (3 - 2 * u)
  local eye = Craft.point(pose, Cam.lerp3(C.eye0, C.eye1, e))
  local aim = Craft.point(pose, C.aim1 and Cam.lerp3(C.aim, C.aim1, e) or C.aim)
  local h = Anime.handheld(S.T or lt, 0.22)
  local buzz = 0.06 * sin((S.T or lt) * 47) -- (engine vibration)
  S.cam = { eye = { eye[1] + h[1], eye[2] + h[2] + buzz, eye[3] + h[3] }, at = aim, fov = C.fov0 + (C.fov1 - C.fov0) * (1 - (1 - u) ^ 3), roll = 3 * sin(u * pi) }
  local head = Craft.crewPoint(pose, C.kind, 1, "head")
  Anime.lines(S, head, 0.45)
  Anime.smear(S, 0.006, 0) -- (a light smear: the crew must stay readable)
  local c1 = Craft.CREW[C.kind][1]
  local lamp = Craft.point(pose, { c1.at[1], c1.at[2] + 1.3 * c1.k, c1.at[3] + 0.5 * c1.k + 0.9 }) -- (the controls' glow, just ahead of the visor)
  return { face = { lamp, C.face }, u = u }
end

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function cr(p0, p1, p2, p3, t)
  local t2, t3 = t * t, t * t * t
  return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

-- ---- paths ------------------------------------------------------------------------------------------------------------------
local function at(P, t)
  local n = #P
  if t <= P[1][1] then local a, b = P[1], P[2]; local u = (t - a[1]) / (b[1] - a[1]); return a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u end
  if t >= P[n][1] then return P[n][2], P[n][3] end
  local i = 1
  while i < n - 1 and t > P[i + 1][1] do i = i + 1 end
  local a, b = P[i], P[i + 1]
  local u = (t - a[1]) / (b[1] - a[1])
  if i == n - 1 then u = 1 - (1 - u) * (1 - u) end -- the last stretch decelerates onto the mark
  local p, q = P[max(1, i - 1)], P[min(n, i + 2)]
  return cr(p[2], a[2], b[2], q[2], u), cr(p[3], a[3], b[3], q[3], u)
end
M.at = at
-- x, z, facing (fx, fz), speed (u/s) at t; before the first key it runs on straight in (vehicles behind the beast)
function M.track(P, t)
  local x, z = at(P, t)
  local x0, z0 = at(P, t - 0.04)
  local x1, z1 = at(P, t + 0.04)
  local vx, vz = (x1 - x0) / 0.08, (z1 - z0) / 0.08
  local sp = sqrt(vx * vx + vz * vz)
  local e = P.endF
  local fx, fz = e[1], e[3]
  if sp > 1e-3 then
    local k = min(1, sp / 6) -- (slowing onto the mark: the facing settles on the fight's)
    fx, fz = vx / sp * k + e[1] * (1 - k), vz / sp * k + e[3] * (1 - k)
    local l = sqrt(fx * fx + fz * fz); fx, fz = fx / l, fz / l
  end
  return x, z, fx, fz, sp
end
local track = M.track

-- the runner's state: ground position, facing, speed, the gait weight k and the stride phase (integrated from the speed,
-- memoised in S.mem so a playing shot does a few steps a frame), the turn rate (rad/s, + = turning left)
function M.state(S, who, lt, land)
  local P, G = M.PATH[who], M.GAIT[who]
  local x, z, fx, fz, sp = track(P, lt)
  local m = S.mem
  local H = Sh4.H[who] or 12 -- cpgait1: the stride by distance (no skating) + walk / trot / gallop by speed (CpcGait)
  local GOn = not Gait.OFF
  if not m.chT or lt < m.chT then m.chT, m.chPh = 0, 0; m.chG = GOn and Gait.fresh(who, H, select(5, track(P, 0))) or nil end
  local t = m.chT
  while t < lt do
    local h = min(1 / 60, lt - t)
    local _, _, _, _, s2 = track(P, t)
    if GOn and m.chG then Gait.advance(m.chG, h, s2, who, H, G.reach); m.chPh = m.chG.ph
    else m.chPh = m.chPh + h * G.hz * (0.35 + 0.65 * min(1, s2 / G.vfull)) end
    t = t + h
  end
  m.chT = lt
  local _, _, ax, az = track(P, lt - 0.12)
  local _, _, bx, bz = track(P, lt + 0.12)
  local turn = (az * bx - ax * bz) / 0.24
  if GOn and sp > 1 then -- cpgait1: the body turns ahead of the path (the facing leads ~0.2 s)
    local lx, lz = at(P, lt + 0.2)
    local dx, dz = lx - x, lz - z
    local dl = sqrt(dx * dx + dz * dz)
    if dl > 1 then fx, fz = fx * 0.6 + dx / dl * 0.4, fz * 0.6 + dz / dl * 0.4; local l = sqrt(fx * fx + fz * fz); fx, fz = fx / l, fz / l end
  end
  local g = m.chG
  return { pos = { x, land and land(x, z) or 0, z }, fwd = { fx, 0, fz }, sp = sp, k = (GOn and g) and g.w or min(1, sp / G.vfull), ph = m.chPh, turn = turn, g = g and g.u or nil, go = g and g.go or nil, G = GOn and g or nil } -- cpgait1: k = the eased gait weight, g = 0 walk .. 2 gallop (cpgait4: go = the start clip's phase)
end

-- ---- the gallop (CpiRig ops over the idle clip) ------------------------------------------------------------------------------
-- o.jump = 0..1 through a leap (nil outside), o.brake = 0..1 (skidding onto the mark), o.look = { ang } head turn (yaw)
function M.gait(who, ph, k, o)
  o = o or {}
  local G = M.GAIT[who] or M.GAIT.raikou
  local fx = {}
  if Anime.OFF then return fx end
  local j = o.jump and sin(min(1, max(0, o.jump)) * pi) or 0
  local br = o.brake or 0
  local w = max(k, j, br)
  -- cpgait4: the authored STOP (skid) clip under the brake (phase o.brakeQ, else the brake itself) and the START clip
  -- (o.go 0..1: gather + push-off) where the species has them (CpcClips.quadT)
  local sq = (br > 0 and not Gait.OFF) and Clips.quadT(who, "stop", o.brakeQ or br) or nil
  local sw = sq and min(1, 4 * br) or 0
  local gq = (o.go and not sq and not Gait.OFF) and Clips.quadT(who, "start", o.go) or nil
  local gw = gq and (Gait.smooth(0, 0.08, o.go) * (1 - Gait.smooth(0.6, 1, o.go))) or 0
  w = max(w, gw)
  if w < 0.02 then return fx end
  local row = (o.g and not Gait.OFF) and Gait.quadRow(o.g) or nil -- cpgait1: walk / trot / gallop footfalls, linear stance (no skating)
  local cq, _, cReach = nil, nil, nil
  if o.g then cq, _, cReach = Clips.quad(who, ph, o.g, max(-1, min(1, (o.turn or 0) / 1.2)) * k) end -- cpgait2: the authored walk / trot / gallop clips
  for _, L in ipairs(M.LEGS) do
    local part, off = L[1], L[2]
    local a = 2 * pi * (ph + off)
    local zr, fold = sin(a) * G.reach, G.fold * max(0, cos(a))
    if row then local zq, lq = Gait.quadLeg(part, ph, row); zr, fold = Gait.quadTan(zq, G.reach * row.reach), G.fold * row.fold * lq end
    if cq and cq[part .. ".z"] then zr, fold = Gait.quadTan(cq[part .. ".z"], G.reach * cReach), G.fold * max(0, cq[part .. ".fold"] or 0) end -- cpgait2
    local fore = part:sub(1, 4) == "fore"
    local dz, dy = zr, -1
    if j > 0 then -- the leap: fore legs reaching out ahead, hind legs stretched back
      local jz, jy, jf = fore and 1.1 or -1.2, fore and -0.55 or -0.5, fore and 0.7 or 0.15
      dz, dy, fold = dz + (jz - dz) * j, dy + (jy - dy) * j, fold + (jf - fold) * j
    end
    if sq and sq[part .. ".z"] then -- cpgait4: the authored skid (fore braced ahead, hind tucked under the sinking hips, then square)
      local zS = Gait.quadTan(sq[part .. ".z"], G.reach * (cReach or 1))
      dz, fold = dz + (zS - dz) * sw, fold + (G.fold * max(0, sq[part .. ".fold"] or 0) - fold) * sw
    elseif br > 0 then -- the skid: fore legs braced out ahead, hind legs under the body
      local bz = fore and 0.75 or 0.3
      dz, dy, fold = dz + (bz - dz) * br, dy, fold * (1 - br)
    end
    if gq and gq[part .. ".z"] and gw > 0 then -- cpgait4: the start (gather, push-off)
      local zS = Gait.quadTan(gq[part .. ".z"], G.reach * (cReach or 1))
      dz, fold = dz + (zS - dz) * gw, fold + (G.fold * max(0, gq[part .. ".fold"] or 0) - fold) * gw
    end
    fx[#fx + 1] = { "aim", part, { 0, dy, dz }, w }
    if fold > 0.01 then fx[#fx + 1] = { "bend", part .. "low", fold * w, { 1, 0, 0 } } end
  end
  local zh = sin(2 * pi * M.LEGS[1][2] + 2 * pi * ph)
  local spine = G.spine * zh * k * (1 - j) * (row and row.spine or 1) - 0.12 * j + 0.1 * br -- cpgait1: (a walk / trot barely flexes the back)
  if cq then spine = (cq["spine.x"] or 0) * k * (1 - j) - 0.12 * j + 0.1 * br end -- cpgait2: gathered flex / extended stretch
  if sq then spine = spine - 0.1 * br + (sq["spine.x"] or 0) * sw end -- cpgait4: the skid's rounded back (the clip replaces the flat 0.1)
  if gq then spine = spine + (gq["spine.x"] or 0) * gw end -- cpgait4
  fx[#fx + 1] = { "bend", "spine", spine, { 1, 0, 0 } }
  if cq then
    fx[#fx + 1] = { "bend", "spine", (cq["spine.y"] or 0) * (1 - j), { 0, 1, 0 } } -- cpgait2: the front body into the turn
    fx[#fx + 1] = { "bend", "head", (cq["head.x"] or 0) * k * (1 - j) - 0.6 * (spine - (cq["spine.x"] or 0) * k * (1 - j)) + (o.headDip or 0), { 1, 0, 0 } } -- (the baked head.x holds the gaze against the stride; the leap / skid as before)
    if (cq["head.y"] or 0) ~= 0 then fx[#fx + 1] = { "bend", "head", cq["head.y"], { 0, 1, 0 } } end
  else
    fx[#fx + 1] = { "bend", "head", -0.6 * spine + (o.headDip or 0), { 1, 0, 0 } }
  end
  if o.look and o.look ~= 0 then fx[#fx + 1] = { "bend", "head", o.look, { 0, 1, 0 } } end
  fx[#fx + 1] = { "bend", "tail", (cq and (cq["tail.x"] or 0) or G.tail) * w + (sq and (sq["tail.x"] or 0) * sw or 0) + (gq and (gq["tail.x"] or 0) * gw or 0), { 1, 0, 0 } } -- cpgait2: the tail lift from the clip (cpgait4: + the skid / start lift)
  if cq and (cq["tail.y"] or 0) ~= 0 then fx[#fx + 1] = { "bend", "tail", cq["tail.y"] * w, { 0, 1, 0 } } end -- cpgait2: the sway (+ out of the turn)
  fx[#fx + 1] = { "whip", "tail", 0.18 * w, ph * 2 * pi, { 1, 0, 0 } }
  if who == "suicune" then -- the ribbons and cape stream (CpiRig.quad; no-ops where absent)
    fx[#fx + 1] = { "whip", "ribbonL", 0.16 * w, ph * 2 * pi * 1.5, { 1, 0, 0 } }
    fx[#fx + 1] = { "whip", "ribbonR", 0.16 * w, ph * 2 * pi * 1.5 + 1.3, { 1, 0, 0 } }
    fx[#fx + 1] = { "whip", "cape", 0.06 * w, ph * 2 * pi * 2, { 0, 1, 0 } }
  end
  return fx
end

-- the beast's actor spec for a run state (grounded on its lowest posed vertex; bob / leap height added over the ground)
function M.runner(who, st, o)
  o = o or {}
  local G = M.GAIT[who]
  local H = Sh4.H[who] or 12
  local s = { who = who, pos = { st.pos[1], st.pos[2], st.pos[3] }, fwd = st.fwd, light = o.light, h = H, ground = true, shadow = 0 }
  local j = o.jump
  if o.g == nil then o.g = st.g end -- cpgait1
  if o.turn == nil then o.turn = st.turn end -- cpgait2: the clips' turn overlay
  if o.go == nil then o.go = st.go end -- cpgait4: the start clip's phase (CpcGait.transit)
  s.fx = M.gait(who, st.ph, o.k or st.k, o)
  local bob = H * G.bob * (o.k or st.k) * max(0, sin(4 * pi * st.ph + 0.6)) * (1 - (o.brake or 0))
  if o.g and not Gait.OFF then -- cpgait1: the suspension only while every foot is up (the gallop's flight), none at a walk
    local row, fl = Gait.quadRow(o.g), 1
    for _, part in ipairs(Gait.LEGS) do local _, lq = Gait.quadLeg(part, st.ph, row); fl = min(fl, lq) end
    bob = H * G.bob * 1.6 * (o.k or st.k) * row.bob * fl * (1 - (o.brake or 0))
  end
  local cq = o.g and Clips.quad(who, st.ph, o.g) or nil -- cpgait2: the clip's suspension rise + body rock (nose down over the fore stance)
  if cq then bob = H * 1.6 * max(0, cq["body.dy"] or 0) * (o.k or st.k) * (1 - (o.brake or 0)) end
  local jy = j and (o.jumpH or 10) * 4 * j * (1 - j) or 0
  s.pos[2] = s.pos[2] + bob + jy
  local bank = max(-0.28, min(0.28, -st.turn * 0.22 * st.k))
  local pitch = j and (0.35 * (0.5 - j)) or (-0.12 * (o.brake or 0))
  if cq and not j then pitch = pitch - (cq["body.pitch"] or 0) * (o.k or st.k) * (1 - (o.brake or 0)) end -- cpgait2 (+ here = nose down)
  local sq = ((o.brake or 0) > 0 and not Gait.OFF and not j) and Clips.quadT(who, "stop", o.brakeQ or o.brake) or nil -- cpgait4: the skid clip's hips sinking / rear-down rock
  if sq then local sw = min(1, 4 * o.brake); pitch = pitch + 0.12 * o.brake - (sq["body.pitch"] or 0) * sw end -- (no body drop: the tucked legs already lower the hips over planted feet; a drop sank the paws - cpchase1a ground check)
  local gq = (o.go and not sq and not Gait.OFF and not j) and Clips.quadT(who, "start", o.go) or nil -- cpgait4: the start's crouch / push
  if gq then local gw = Gait.smooth(0, 0.08, o.go) * (1 - Gait.smooth(0.6, 1, o.go)); pitch = pitch - (gq["body.pitch"] or 0) * gw; s.pos[2] = s.pos[2] + H * max(0, gq["body.dy"] or 0) * gw end -- (only the push-off's rise: a crouch drop would sink the paws)
  local f = st.fwd
  local up = { f[1] * pitch, 1, f[3] * pitch }
  s.up = Anime.rollUp(f, bank, Cam.norm(up))
  if st.G and not Anime.OFF then -- cpcanim2: the placed feet (CpcAct) run this track; the leap, the skid and a rear keep their own poses
    local ja = j and Gait.smooth(0, 0.14, j) * (1 - Gait.smooth(0.86, 1, j)) or 0
    local kK = (o.k and st.k > 0.05) and min(1, o.k / st.k) or 1
    s.step = { x = st.pos[1], y = st.pos[2], z = st.pos[3], face = math.atan2(f[1], f[3]), v = st.sp, jy = jy, w = (1 - ja) * (1 - Gait.smooth(0, 0.35, o.brake or 0)) * kK, G = st.G }
  end
  if o.clip then s.clip, s.rate, s.once = o.clip, o.rate or 1, true end
  return s
end

-- ---- vehicles (original shapes; model space +z forward, +y up) -------------------------------------------------------------
local function wedge(g, x0, x1, y0, y1, z0, z1, xs, ys, col) -- a box tapering to a narrower end at z1
  local A, B, Cc, D = { x0, y0, z0 }, { x1, y0, z0 }, { x1, y1, z0 }, { x0, y1, z0 }
  local cx = (x0 + x1) / 2
  local hx, hy = (x1 - x0) / 2 * xs, (y1 - y0) / 2 * ys
  local cy = (y0 + y1) / 2
  local a, b, c, d = { cx - hx, cy - hy, z1 }, { cx + hx, cy - hy, z1 }, { cx + hx, cy + hy, z1 }, { cx - hx, cy + hy, z1 }
  g:quad(A, B, b, a, col); g:quad(D, d, c, Cc, col); g:quad(A, a, d, D, col); g:quad(B, Cc, c, b, col); g:quad(a, b, c, d, col); g:quad(A, D, Cc, B, col)
end
M.wedge = wedge
function M.bike(low)
  local g, gl = Gfx.geo(), Gfx.geo()
  local seg = low and 8 or 12
  g:box(-1.0, 0.7, -3.0, 1.0, 1.7, 2.2, C.gunmetal, 0) -- the hull
  wedge(g, -1.0, 1.0, 0.7, 1.7, 2.2, 4.6, 0.45, 0.4, C.white) -- the nose
  g:box(-0.75, 1.7, 0.2, 0.75, 2.05, 2.4, C.white, 0) -- the fairing
  g:box(-0.7, 2.05, 1.4, 0.7, 2.5, 1.6, C.dark, 0) -- the screen
  g:box(-1.02, 1.15, -2.9, 1.02, 1.3, 2.1, C.red, 0) -- the hunters' red stripe
  for sx = -1, 1, 2 do
    g:box(sx * 1.0, 0.3, -3.6, sx * 1.95, 1.35, -0.4, C.dark, 0) -- the engine pods
    gl:box(sx * 1.08, 0.42, -3.72, sx * 1.86, 1.22, -3.6, C.cyan, 1) -- their exhausts
    g:box(sx * 0.72, 1.0, 2.6, sx * 0.92, 1.22, 5.2, C.steel, 0) -- the dart guns
    g:box(sx * 0.6, 2.2, -0.6, sx * 0.85, 2.4, 0.9, C.dark, 0) -- the rider's arms to the bars
  end
  gl:box(-0.85, 0.52, -2.6, 0.85, 0.6, 2.0, C.cyan, 0.8) -- the hover strip
  g:box(-0.55, 1.7, -1.7, 0.55, 2.9, -0.5, C.dark, 0) -- the rider, crouched
  g:box(-0.5, 2.6, -1.0, 0.5, 3.05, 0.1, C.gunmetal, 0)
  g:sphere(0, 3.3, -0.1, 0.55, seg, 4, C.white, 0) -- the helmet
  gl:box(-0.4, 3.2, 0.34, 0.4, 3.45, 0.42, C.red, 1) -- its visor
  gl:sphere(0, 1.25, 4.62, 0.28, 6, 3, { 1, 0.95, 0.85 }, 1) -- the headlamp
  return { body = g:mesh(), glow = gl:mesh() }
end
function M.boat(low)
  local g, gl = Gfx.geo(), Gfx.geo()
  local seg = low and 8 or 12
  g:box(-2.4, -0.5, -6.0, 2.4, 1.3, 4.0, C.white, 0) -- the hull
  wedge(g, -2.4, 2.4, -0.5, 1.3, 4.0, 9.0, 0.08, 0.5, C.white) -- the bow
  g:box(-2.45, 0.2, -6.0, 2.45, 0.55, 4.2, C.red, 0) -- the stripe
  g:box(-2.42, -0.55, -6.0, 2.42, 0.15, 4.0, C.gunmetal, 0) -- the bottom
  g:box(-1.6, 1.3, -2.4, 1.6, 3.0, 1.2, C.gunmetal, 0) -- the cabin
  gl:box(-1.5, 2.1, 1.2, 1.5, 2.8, 1.28, { 0.3, 0.6, 0.8 }, 0.35) -- the windscreen
  g:box(-1.8, 0.1, -7.0, -0.6, 1.4, -5.8, C.dark, 0); g:box(0.6, 0.1, -7.0, 1.8, 1.4, -5.8, C.dark, 0) -- the outboards
  gl:box(-1.7, 0.3, -7.06, -0.7, 1.1, -7.0, C.cyan, 1); gl:box(0.7, 0.3, -7.06, 1.7, 1.1, -7.0, C.cyan, 1)
  g:box(-0.5, 1.3, 4.6, 0.5, 2.3, 5.6, C.dark, 0); g:box(-0.18, 1.85, 5.6, 0.18, 2.1, 8.2, C.steel, 0) -- the net cannon
  g:sphere(0, 3.4, -0.6, 0.55, seg, 4, C.white, 0); gl:box(-0.4, 3.3, -0.16, 0.4, 3.55, -0.08, C.red, 1) -- the pilot
  gl:sphere(0, 3.15, 0.4, 0.3, 6, 3, { 1, 0.95, 0.85 }, 1) -- the searchlight
  return { body = g:mesh(), glow = gl:mesh() }
end
function M.gunship(low)
  local g, gl = Gfx.geo(), Gfx.geo()
  local seg = low and 10 or 16
  g:box(-2.6, -1.6, -8.0, 2.6, 1.8, 7.0, C.gunmetal, 0) -- the hull
  wedge(g, -2.6, 2.6, -1.6, 1.8, 7.0, 12.0, 0.35, 0.45, C.white) -- the nose
  gl:box(-1.6, 0.6, 9.6, 1.6, 1.3, 10.4, { 0.3, 0.6, 0.8 }, 0.4) -- the canopy glass
  g:box(-2.65, -0.2, -8.0, 2.65, 0.5, 7.0, C.red, 0) -- the stripe
  wedge(g, -1.8, 1.8, -1.2, 1.4, -8.0, -15.0, 0.4, 0.5, C.gunmetal) -- the tail boom
  g:box(-0.25, 1.4, -15.0, 0.25, 5.0, -12.5, C.white, 0) -- the fin
  for sx = -1, 1, 2 do -- the rotor nacelles on stub wings
    g:box(sx * 2.6, -0.2, -1.5, sx * 7.0, 0.4, 1.5, C.gunmetal, 0)
    g:torus(sx * 8.6, 0.4, 0, 3.2, 0.45, seg, 4, C.pearl, 0)
    gl:cyl(sx * 8.6, 0, 2.8, 2.8, 0.3, 0.5, seg, C.cyan, 0.6, true)
    g:box(sx * 2.0, -2.6, 2.0, sx * 2.6, -1.6, 6.5, C.steel, 0) -- the harpoon rails
  end
  g:box(-1.2, -2.8, -3.0, 1.2, -1.6, 0.5, C.dark, 0) -- the mortar pod
  gl:sphere(0, -1.9, 9.0, 0.6, 8, 4, { 1, 0.95, 0.8 }, 1) -- the searchlight
  gl:sphere(0, 5.2, -13.8, 0.3, 6, 3, C.red, 1) -- the beacon
  return { body = g:mesh(), glow = gl:mesh() }
end

-- the places' chase pieces: the storm's rock ridge (leapt), the caldera's lava channel (leapt) + a smoke-bank, the lake
-- needs none (the boats are the obstacle)
local function across(who, t, w, n) -- n points across the path at time t, w wide
  local x, z, fx, fz = track(M.PATH[who], t)
  local pts = {}
  for i = 0, n - 1 do local u = (i / max(1, n - 1) - 0.5) * w; pts[#pts + 1] = { x - fz * u, z + fx * u } end
  return pts, x, z, fx, fz
end
function M.extras(kind, L, low)
  local g, gl = Gfx.geo(), Gfx.geo()
  if kind == "storm" then
    local B = M.BEAT.raikou
    local pts = across("raikou", (B.jump[1] + B.jump[2]) / 2, 34, low and 4 or 6)
    for i, p in ipairs(pts) do
      local s = 3.6 + 2.2 * abs(sin(i * 2.3)) + (abs(i - (#pts + 1) / 2) < 1 and 1.4 or 0)
      Land.rock(g, p[1], L.h(p[1], p[2]) - s * 0.25, p[2], s, 300 + i, { 0.34, 0.33, 0.31 }, { 0.2, 0.27, 0.12 }, low)
    end
  elseif kind == "caldera" then
    local B = M.BEAT.entei
    local pts = across("entei", (B.jump[1] + B.jump[2]) / 2, 70, low and 8 or 14)
    for i = 1, #pts - 1 do -- a glowing channel 6 u wide with crusted rims
      local a, b = pts[i], pts[i + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local l = sqrt(dx * dx + dz * dz)
      local nx, nz = -dz / l * 3, dx / l * 3
      local wob = sin(i * 1.7) * 0.8
      local ya, yb = L.h(a[1], a[2]) + 0.12, L.h(b[1], b[2]) + 0.12
      gl:quad({ a[1] - nx + wob, ya, a[2] - nz }, { b[1] - nx, yb, b[2] - nz }, { b[1] + nx, yb, b[2] + nz }, { a[1] + nx + wob, ya, a[2] + nz }, { 1.0, 0.42, 0.08 }, 1)
      for sd = -1, 1, 2 do
        local ox, oz = nx * sd * 1.25, nz * sd * 1.25
        g:box(min(a[1], b[1]) + ox - 0.8, ya - 0.4, min(a[2], b[2]) + oz - 0.8, max(a[1], b[1]) + ox + 0.8, ya + 1.1, max(a[2], b[2]) + oz + 0.8, { 0.07, 0.05, 0.05 }, 0)
      end
    end
  end
  return { body = g:mesh(), glow = gl:mesh() }
end

-- ---- shared helpers ---------------------------------------------------------------------------------------------------------
local function sets(S, kind)
  S.sets.beasts = S.sets.beasts or {}
  local B = S.sets.beasts
  local have = B[kind] and B[kind].done or 0
  for i = have + 1, #Sh4.PARTS do Sh4.landPart(B, kind, Sh4.PARTS[i], S.low) end
  if kind == "lake" and not B.buoy then B.buoy = Sh4.buoy(S.low) end
  if not S.sets.act1 then S.sets.act1 = { drone = Set2.drone(S.low), lattice = Set2.lattice(S.low), beam = Set2.beam(S.low), petal = Set2.petal() } end
  S.sets.chase = S.sets.chase or {}
  local X = S.sets.chase
  if not X.bike then X.bike = M.bike(S.low) end
  if kind == "caldera" and not X.gunship then X.gunship = M.gunship(S.low) end
  if kind == "lake" and not X.boat then X.boat = M.boat(S.low) end
  if not X[kind] then X[kind] = M.extras(kind, B[kind], S.low) end
  X.bike.kind = "bike"; if X.gunship then X.gunship.kind = "gunship" end; if X.boat then X.boat.kind = "boat" end -- cpintro12
  M._S = S -- cpintro12: (drawVeh draws through CpiCraft with this shot's state)
  return B, S.sets.act1, X
end
M.sets = sets
local function drawLand(R, L)
  R:lit(L.ground); R:lit(L.props)
  if L.far then R:lit(L.far) end
  if L.farGlow then R:lit(L.farGlow, nil, 1, 0.9) end
  if L.glow then R:lit(L.glow, nil, 1, 0.85) end
end
local function drawVeh(R, V, pos, fwd, up, k, glowA, tint, crew, glass)
  if not V or not V.body then return end
  if Craft.USE and V.kind and M._S and Craft.draw(R, M._S, V.kind, { pos = pos, fwd = fwd, up = up, k = k }, { t = M._S.T or 0, glow = glowA, tint = tint, blink = true, spin = tint and 0.15 or 1, crew = crew, glass = glass }) then return end -- cpintro12 (cpintro15: + the crew's pose) (cpchase2: + glass alpha; the crew = the Cipher peons)
  local mm = Cam.model(pos, fwd, up or { 0, 1, 0 }, k or 1)
  R:lit(V.body, mm, 1, 0, tint)
  if V.glow then R:lit(V.glow, mm, 1, glowA or 1) end
end
local function burst(S, p, n, col, sp, life, size, grav, add)
  for _ = 1, n do
    Gfx.emit(S.pool, { pos = { p[1], p[2], p[3] }, vel = { rnd(-sp, sp), rnd(0, sp * 1.2), rnd(-sp, sp) }, life = rnd(life * 0.6, life), size = rnd(size * 0.5, size),
      grow = 1.6, grav = grav or 30, drag = 1.2, col = col, add = add })
  end
end
local function bolt(a, b, n, jit)
  local pts = { a }
  for i = 1, n - 1 do
    local u = i / n
    pts[#pts + 1] = { a[1] + (b[1] - a[1]) * u + rnd(-jit, jit), a[2] + (b[2] - a[2]) * u + rnd(-jit, jit) * 0.5, a[3] + (b[3] - a[3]) * u + rnd(-jit, jit) }
  end
  pts[#pts + 1] = b
  return pts
end
local function above(e, y) if e[2] < y then e[2] = y end; return e end
local function side(f) return { f[3], 0, -f[1] } end -- the runner's +x (its left)
local function off(p, f, a, u, s) local sd = side(f); return { p[1] + f[1] * a + sd[1] * s, p[2] + u, p[3] + f[3] * a + sd[3] * s } end
-- a vehicle following the beast's path lag seconds behind, s to the side, hovering h over the ground
local function chaser(who, lt, lag, s, h, land)
  local x, z, fx, fz, sp = track(M.PATH[who], lt - lag)
  local f = { fx, 0, fz }
  local sd = side(f)
  local p = { x + sd[1] * s, 0, z + sd[3] * s }
  p[2] = (land and land(p[1], p[3]) or 0) + h
  return p, f, sp
end
M.chaser = chaser
-- the stride's footfalls: dust (or spray) twice per stride at the hind and fore feet
local function strides(S, st, who, col, n)
  local m = S.mem
  local q = floor(st.ph * 2)
  if m.chStep and q > m.chStep and st.k > 0.25 then
    local f = st.fwd
    local H = Sh4.H[who] or 12
    local back = (q % 2 == 0) and -0.35 * H or 0.35 * H
    Anime.dust(S, { st.pos[1] + f[1] * back, st.pos[2], st.pos[3] + f[3] * back }, S.low and max(2, floor(n / 2)) or n, col, 5 + 6 * st.k)
    m.chStep = q
    return true, { st.pos[1] + f[1] * back, st.pos[3] + f[3] * back }
  end
  m.chStep = m.chStep or q
  if q > m.chStep then m.chStep = q end
  return false
end
local function jumpU(B, lt) if lt >= B.jump[1] and lt <= B.jump[2] then return (lt - B.jump[1]) / (B.jump[2] - B.jump[1]) end end
local function brakeK(B, lt)
  if M.BRAKE5 == false then return ramp(lt, B.brake, B.brake + 0.5) end
  local q = ramp(lt, B.brake, B.brake + 0.7); return q * q * (3 - 2 * q) -- cptrail5: an eased skid onto the mark (was a linear 0.5 s snap)
end
local function camSet(S, eye, at, fov, roll) S.cam = { eye = eye, at = at, fov = fov or 45, roll = roll or 0 } end
local function shake(S, amp) local h = Anime.handheld(S.T or 0, amp); return h end

function M.install(Sh, shots, H)
  local SOUND = H.SOUND
  local snd = function(S, k, g) if S.sound and SOUND[k] then S.sound(SOUND[k], g) end end
  local once = function(S, key, lt, t, fn) if lt >= t and not S.mem[key] then S.mem[key] = lt; fn() end end
  local SUN_LOW = Cam.norm({ -0.4, -0.25, 0.88 })

  -- ===== 1.4a0 RAIKOU: THE STORM PLAIN CHASE ==================================================================================
  shots[M.IDS.raikou] = { name = "STORM CHASE", dur = M.DUR, beasts = true, chase = "raikou", run = function(S, lt, dt)
    local Bs, A, X = sets(S, "storm")
    local L, m, BT = Bs.storm, S.mem, M.BEAT.raikou
    local st = M.state(S, "raikou", lt, L.h)
    local p, f = st.pos, st.fwd
    -- lightning (a reveal strike at 0.35, then every ~1.5 s) as in the fight shot
    if lt >= 0.35 and lt - (m.strike or -9) > 1.5 then
      m.strike = lt; m.bpos = { p[1] + rnd(-160, 160), 0, p[3] + rnd(60, 220) }
      m.bpts = bolt({ m.bpos[1] + rnd(-30, 30), 260, m.bpos[3] }, { m.bpos[1], L.h(m.bpos[1], m.bpos[3]), m.bpos[3] }, 12, 14); snd(S, "lattice", 0.3)
    end
    local flash = m.strike and max(0, 1 - (lt - m.strike) / 0.25) or 0
    S.sky = { zenith = { 0.07, 0.08, 0.11 }, horizon = Cam.lerp3({ 0.26, 0.28, 0.32 }, { 0.7, 0.72, 0.8 }, flash * 0.6), sunCol = { 0.15, 0.16, 0.2 }, cloudY = 1e6, cirrus = 0, sunDir = SUN_LOW }
    flash = flash * 0.6
    S.env = H.envOut(Cam.norm({ 0.3, -0.9, 0.3 }), Cam.lerp3({ 0.45, 0.47, 0.55 }, { 1.2, 1.2, 1.4 }, flash), { 0.2, 0.22, 0.26 }, 0.0017, { 0.3, 0.33, 0.4 }, { 0.12, 0.13, 0.12 })
    S.env.points = { { m.bpos and { m.bpos[1], 80, m.bpos[3] } or { 0, -999, 0 }, { 1.6 * flash, 1.6 * flash, 2.0 * flash } } }
    -- the beast: the leap over the ridge, the bolt back at bike 2 (head turned), the skid onto the mark
    local ju = jumpU(BT, lt)
    local br = brakeK(BT, lt)
    local look = Anime.bump(lt, BT.bolt - 0.35, 0.8) * 0.7
    local beast = M.runner("raikou", st, { light = Cam.lerp3({ 0.75, 0.78, 0.9 }, { 1.3, 1.3, 1.5 }, flash), jump = ju, jumpH = BT.jumpH, brake = br, look = look })
    strides(S, st, "raikou", { 0.34, 0.35, 0.3, 0.7 }, 7)
    p = beast.pos -- (from here on: the body as drawn, leap height included)
    -- the hunters: two hover-bikes behind it (they crest at ~2 s), bike 2 blown off the plain by the bolt
    local b1, f1 = chaser("raikou", lt, 1.05, 7, 2.0 + 0.3 * sin(lt * 7), L.h)
    local b2, f2 = chaser("raikou", lt, 1.35, -8, 2.0 + 0.3 * sin(lt * 6 + 1), L.h)
    local bju = function(lag) local u = jumpU(BT, lt - lag); return u and BT.jumpH * 0.8 * 4 * u * (1 - u) or 0 end
    b1[2] = b1[2] + bju(1.05)
    if lt > 8.6 then local u = ramp(lt, 8.6, 9.8); b1 = Cam.lerp3(b1, { b1[1] - f1[1] * 14 * u, b1[2], b1[3] - f1[3] * 14 * u }, 1) end
    local wreck
    if lt < BT.boom then b2[2] = b2[2] + bju(1.35)
    else
      m.b2x = m.b2x or { b2[1], b2[2], b2[3], f2[1], f2[3] }
      local u = lt - BT.boom
      local q = m.b2x
      wreck = { q[1] + q[4] * 18 * min(u, 1.2), q[2] + 14 * u - 22 * u * u, q[3] + q[5] * 18 * min(u, 1.2) }
      local gy = L.h(wreck[1], wreck[3]) + 0.8
      if wreck[2] < gy then wreck[2] = gy; if not m.b2land then m.b2land = lt; burst(S, wreck, S.low and 10 or 24, { 0.12, 0.1, 0.1, 0.6 }, 10, 1.6, 5, -4); snd(S, "clank", 0.7) end end
      b2 = wreck
    end
    -- the net darts: three shots from the bikes, the last a near miss right under its nose
    local ribbons = {}
    for i, t0 in ipairs({ 3.7, 4.1, 4.5 }) do
      local src = (i % 2 == 1) and b1 or b2
      local miss = i == 3 and { p[1] + f[1] * 6, p[2] + 0.5, p[3] + f[3] * 6 } or { p[1] + rnd(-1, 1) - f[1] * 4 + side(f)[1] * (i == 1 and 5 or -6), p[2] + 0.5, p[3] - f[3] * 4 + side(f)[3] * (i == 1 and 5 or -6) }
      if lt >= t0 and lt < t0 + 0.22 then
        m["dt" .. i] = m["dt" .. i] or { miss[1], miss[2], miss[3] }
        local u = (lt - t0) / 0.22
        local tg = m["dt" .. i]
        local hd = { src[1], src[2] + 1.2, src[3] }
        ribbons[#ribbons + 1] = { pts = { Cam.lerp3(hd, tg, max(0, u - 0.3)), Cam.lerp3(hd, tg, u) }, w = 0.6, col = { 1.0, 0.55, 0.3 }, a = 0.95 }
        once(S, "dts" .. i, lt, t0, function() snd(S, "shot", 0.45) end)
      end
      once(S, "dth" .. i, lt, t0 + 0.22, function()
        local tg = m["dt" .. i] or miss
        burst(S, tg, S.low and 8 or 18, { 0.32, 0.3, 0.24, 0.7 }, 9, 0.9, 2.2, 12)
        burst(S, tg, S.low and 4 or 10, { 1.0, 0.8, 0.4, 1 }, 14, 0.25, 0.5, 30, true)
        if i == 3 then Anime.hit(S, "rk_near", lt, lt, { kick = 1.2, flash = 0.12, lines = 0.25, at = { p[1], p[2] + 6, p[3] } }) end
      end)
    end
    -- the bolt back at bike 2 (hit-stop + an impact frame), the bike's fireball
    if lt > BT.bolt - 0.15 and lt < BT.boom + 0.05 then
      local hd = { p[1] + f[1] * 3, p[2] + 11, p[3] + f[3] * 3 }
      ribbons[#ribbons + 1] = { pts = bolt(hd, { b2[1], b2[2] + 1.5, b2[3] }, 9, 2.2), w = 1.6, col = { 1.0, 0.95, 0.5 }, a = 1 }
      ribbons[#ribbons + 1] = { pts = bolt(hd, { b2[1], b2[2] + 1.5, b2[3] }, 9, 3.0), w = 0.6, col = { 0.8, 0.9, 1.0 }, a = 0.8 }
      once(S, "rkz", lt, BT.bolt - 0.15, function() snd(S, "zap") end)
    end
    Anime.hit(S, "rk_bolt", lt, BT.boom, { stop = 0.1, invert = 0.05, flash = 0.3, kick = 2.0, lines = 0.3, zoom = 0.06, at = { b2[1], b2[2], b2[3] } })
    once(S, "rkb", lt, BT.boom, function()
      snd(S, "blast", 0.85)
      burst(S, b2, S.low and 24 or 60, { 1.0, 0.6, 0.2, 0.85 }, 26, 0.9, 2.6, -4, true)
      burst(S, b2, S.low and 8 or 20, { 0.12, 0.1, 0.1, 0.55 }, 10, 2.0, 5.5, -3)
    end)
    if wreck and love.math.random() < dt * (S.low and 10 or 24) then
      Gfx.emit(S.pool, { pos = { wreck[1], wreck[2] + 1, wreck[3] }, vel = { rnd(-2, 2), rnd(6, 12), rnd(-2, 2) }, life = 1.6, size = rnd(2, 4), grow = 2, col = { 0.1, 0.09, 0.09, 0.45 } })
      Gfx.emit(S.pool, { pos = { wreck[1], wreck[2] + 0.5, wreck[3] }, vel = { rnd(-3, 3), rnd(5, 10), rnd(-3, 3) }, life = 0.5, size = rnd(1, 2), col = { 1, 0.5, 0.15, 0.7 }, add = true })
    end
    if Craft.USE then -- cpintro12: the bikes' exhaust + heat shimmer
      Craft.fx(S, "bike", { pos = b1, fwd = f1, k = 1.3 }, dt, { speed = 30 })
      if not wreck then Craft.fx(S, "bike", { pos = b2, fwd = f2, k = 1.3 }, dt, { speed = 30 }) end
    end
    -- the drones drop in ahead of it (the fight's circling volley)
    local drones = {}
    for i = 1, 3 do
      local da = lt * 0.9 + i * 2 * pi / 3
      local home = { cos(da) * 40, 24 + sin(lt * 2 + i) * 3, sin(da) * 40 }
      local u = ramp(lt, 7.6 + i * 0.25, 9.2 + i * 0.2)
      drones[i] = Cam.lerp3({ home[1] * 2.2, 120, home[3] * 2.2 }, home, u)
    end
    if lt > 7.8 then once(S, "rkl", lt, 7.9, function() snd(S, "lockon", 0.6) end) end
    -- cpintro15: the rider's acting (lean into the turn, a shout + a point at the beast, the hand closing on the dart trigger)
    local cu = M.CU.raikou
    local inCU = lt >= cu.t0 and lt < cu.t1
    local b1Up = Anime.rollUp(f1, sin(lt * 2.1) * 0.12 - (inCU and 0.1 or 0))
    local crew1 = { lean = -0.18, trigger = (lt >= 3.7 and lt < 4.7) and 1 or 0 }
    if inCU then
      crew1 = { lean = -0.32, look = 0.25 * (1 - ramp(lt, cu.t0, cu.t1)), point = Anime.bump(lt, cu.t0 - 0.05, 0.45), jolt = Anime.bump(lt, cu.t0, 0.32),
        up = 0.12 * Anime.bump(lt, cu.t0, 0.4), trigger = ramp(lt, cu.t0 + 0.4, cu.t1 - 0.05) }
    end
    -- the cameras: six set-ups, anime-cut
    local up = { 0, 1, 0 }
    local sd = side(f)
    if lt < 2.2 then -- 1 the reveal: a long lens from the plain, the strike lights it, panning with the sprint
      local e = { 160, 0, -50 }; e[2] = L.h(e[1], e[3]) + 7
      camSet(S, e, { p[1], p[2] + 7, p[3] }, Cam.lerp(30, 34, lt / 2.2))
      Anime.smear(S, -0.012, 0)
    elseif inCU then -- cpintro15: the close-up on bike 1: it fills the frame, the rider shouts, points, grips the trigger
      local cuo = M.closeUp(S, "raikou", lt, { pos = b1, fwd = f1, up = b1Up, k = 1.3 })
      S.env.points[#S.env.points + 1] = cuo.face
      once(S, "rkcu", lt, cu.t0, function() snd(S, "whoosh", 0.4) end)
    elseif lt < 3.7 then -- 2 low tracking beside it: grass and rain whipping past, the bikes crest behind
      local e = off(p, f, -4, 4.5, 27)
      local h = shake(S, 0.35)
      camSet(S, { e[1] + h[1], above(e, L.h(e[1], e[3]) + 1.6)[2] + h[2], e[3] + h[3] }, off(p, f, 8, 6.5, 0), 50, sin(lt * 3) * 2)
      Anime.lines(S, { p[1], p[2] + 6, p[3] }, 0.35)
      once(S, "rkw1", lt, 2.25, function() snd(S, "whoosh", 0.5) end)
    elseif lt < 5.0 then -- 3 over the shoulder of bike 1: the darts, the near miss
      local e = off(b1, f1, -15, 6.5, 3)
      local h = shake(S, 0.5)
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, { p[1], p[2] + 5, p[3] }, Anime.crash(lt, 4.72, 0.18, 44, 36), -4)
      once(S, "rkw2", lt, 3.72, function() snd(S, "rush", 0.45) end)
    elseif lt < 6.5 then -- 4 the leap: low beyond the ridge, it sails over the lens (slow-mo at the top, crash zoom)
      local rx, rz, rfx, rfz = track(M.PATH.raikou, (BT.jump[1] + BT.jump[2]) / 2)
      local e = { rx + rfx * 26 + rfz * 14, 0, rz + rfz * 26 - rfx * 14 }; e[2] = L.h(e[1], e[3]) + 2.5
      camSet(S, e, { p[1], p[2] + 5, p[3] }, Anime.crash(lt, 5.25, 0.22, 58, 44), 6)
      if ju then Anime.lines(S, { p[1], p[2] + 6, p[3] }, 0.3) end
      once(S, "rkj", lt, BT.jump[1], function() snd(S, "whoosh", 0.7) end)
    elseif lt < 8.2 then -- 5 whip to the counter: three-quarter front, it turns its head and blasts bike 2
      local k = Anime.whip(lt, 6.5, 0.22)
      local e = off(p, f, 24, 5, -12)
      camSet(S, e, Cam.lerp3({ p[1], p[2] + 7, p[3] }, { (p[1] + b2[1]) / 2, p[2] + 6, (p[3] + b2[3]) / 2 }, 0.35 * ramp(lt, 6.6, 7.0)), 48, 0)
      if k < 1 then Anime.smear(S, 0.05 * (1 - k), 0) end
      once(S, "rkw3", lt, 6.5, function() snd(S, "whoosh", 0.55) end)
    else -- 6 low ahead of the mark: the drones drop in, it skids to a stop, rain hammering
      local e = { 9, 0, -32 }; e[2] = L.h(e[1], e[3]) + 4
      local h = shake(S, 0.25 + 0.6 * Anime.bump(lt, 9.1, 0.6))
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, { p[1] * 0.8, p[2] + 7, p[3] * 0.8 }, 44, 0)
      once(S, "rks", lt, BT.brake + 0.1, function() snd(S, "rumble", 0.4) end)
      if lt > BT.brake + 0.1 and lt < BT.brake + 0.7 and love.math.random() < dt * 40 then Anime.dust(S, { p[1] - f[1] * 3, p[2], p[3] - f[3] * 3 }, S.low and 3 or 6, { 0.34, 0.35, 0.3, 0.7 }, 10) end
    end
    if S.cam then local e = S.cam.eye; above(e, L.h(e[1], e[3]) + 1.2) end
    Anime.slow(S, lt, { { cu.t0, cu.t1, M.CU_RATE }, { 5.3, 5.7, 0.4 }, { 5.7, 6.3, 1.4 }, { BT.bolt - 0.1, BT.boom, 0.55 } }) -- cpintro15: + the close-up
    S.actors = { beast }
    S.ribbons = ribbons
    if m.bpts and flash > 0.03 then ribbons[#ribbons + 1] = { pts = m.bpts, w = 3.5, col = { 0.85, 0.9, 1.0 }, a = flash / 0.6 } end
    local CGi = Craft.USE and Craft.cgfx and Craft.cgfx() -- cpcraft1: the hunters' real lamps light the storm plain, the beast and each other
    if CGi then
      CGi.begin(S)
      pcall(Craft.lights, S, "bike", { pos = b1, fwd = f1, up = b1Up, k = 1.3 }, { t = lt, crew = crew1, groundY = L.h(b1[1], b1[3]) })
      if not wreck then pcall(Craft.lights, S, "bike", { pos = b2, fwd = f2, k = 1.3 }, { t = lt, dmg = (lt > BT.bolt - 0.15) and 0.8 or nil, groundY = L.h(b2[1], b2[3]) }) end
      if lt >= BT.boom and lt < BT.boom + 0.8 then local kq = 1 - (lt - BT.boom) / 0.8; CGi.flash(S, b2, { 3.0 * kq, 1.5 * kq, 0.45 * kq }, 90 * kq + 15, 4) end
      if lt > 7.6 then for _, d in ipairs(drones) do pcall(Craft.lights, S, "drone", { pos = d, fwd = Cam.norm({ -d[1], 0, -d[3] }), up = up, k = 1 }, { t = lt, aim = p, groundY = L.h(d[1], d[3]) }) end end
      pcall(CGi.commit, S)
    end
    S.set = function(R)
      drawLand(R, L)
      if X.storm and X.storm.body then R:lit(X.storm.body) end
      Sh4.contactShadow(R, "raikou", beast.fwd, L.h)
      drawVeh(R, X.bike, b1, f1, b1Up, 1.3, 0.8 + 0.2 * sin(lt * 20), nil, crew1) -- cpintro15: + the rider's pose
      if wreck then drawVeh(R, X.bike, b2, f2, Anime.rollUp(f2, (lt - BT.boom) * 9), 1.3, 0.05, { 0.3, 0.26, 0.24 })
      else drawVeh(R, X.bike, b2, f2, Anime.rollUp(f2, sin(lt * 1.7 + 1) * 0.12), 1.3, 0.8 + 0.2 * sin(lt * 23)) end
      for _, d in ipairs(drones) do if lt > 7.6 then
        if not (Craft.USE and Craft.draw(R, S, "drone", { pos = d, fwd = Cam.norm({ -d[1], 0, -d[3] }), up = up, k = 1 }, { t = S.T or lt, blink = true })) then -- cpintro12
          local mm = Cam.model(d, Cam.norm({ -d[1], 0, -d[3] }), up, 1); R:lit(A.drone.body, mm); R:lit(A.drone.glow, mm, 1, 0.8)
        end
      end end
    end
    -- rain round the camera, torn grass, static on the beast
    local ce = S.cam and S.cam.eye or p
    for _ = 1, (S.low and 4 or 10) do
      Gfx.emit(S.pool, { pos = { ce[1] + rnd(-70, 70), ce[2] + rnd(25, 55), ce[3] + rnd(-70, 70) }, vel = { 18, -170, 8 }, life = 0.45, size = rnd(0.12, 0.22), stretch = 14, col = { 0.7, 0.75, 0.85, 0.35 } })
    end
    if love.math.random() < dt * (S.low and 6 or 16) then
      Gfx.emit(S.pool, { pos = { p[1] + rnd(-40, 40), p[2] + rnd(1, 8), p[3] + rnd(-40, 40) }, vel = { rnd(28, 45), rnd(-2, 4), rnd(-4, 4) }, life = 1.6, size = rnd(0.3, 0.55), stretch = 1.6, col = { 0.34, 0.38, 0.18, 0.9 } })
    end
    if love.math.random() < dt * (S.low and 12 or 28) then
      Gfx.emit(S.pool, { pos = { p[1] + rnd(-6, 6), p[2] + rnd(4, 13), p[3] + rnd(-6, 6) }, vel = { rnd(-8, 8) - f[1] * 20, rnd(-2, 8), rnd(-8, 8) - f[3] * 20 }, life = 0.2, size = 0.6, stretch = 4, col = { 1, 0.95, 0.5, 1 }, add = true })
    end
    S.shake = flash * 0.2 + (m.rkb and (1 - ramp(lt, m.rkb, m.rkb + 0.5)) * 0.7 or 0)
    S.grade = { bloom = 0.9, thresh = 0.7, lift = { 0.02, 0.02, 0.04 }, gain = { 0.95, 0.98, 1.06 }, sat = 0.9, vig = 0.58, flash = flash * 0.12,
      fade = 1 - ramp(lt, 0, 0.35) }
    S.card = { lines = { "RAIKOU" }, a = ramp(lt, 0.6, 1.1) * (1 - ramp(lt, 2.3, 2.8)), small = true, low = true }
  end }

  -- ===== 1.4b0 ENTEI: DOWN THE CALDERA ========================================================================================
  shots[M.IDS.entei] = { name = "CALDERA CHASE", dur = M.DUR, beasts = true, chase = "entei", run = function(S, lt, dt)
    local Bs, A, X = sets(S, "caldera")
    local L, m, BT = Bs.caldera, S.mem, M.BEAT.entei
    local st = M.state(S, "entei", lt, L.h)
    local p, f = st.pos, st.fwd
    S.sky = { zenith = { 0.06, 0.04, 0.06 }, horizon = { 0.55, 0.2, 0.1 }, sunCol = { 0.6, 0.25, 0.1 }, cloudY = 1e6, cirrus = 0.3, sunDir = SUN_LOW }
    S.env = H.envOut(Cam.norm({ -0.5, -0.5, 0.7 }), { 0.9, 0.45, 0.25 }, { 0.3, 0.1, 0.06 }, 0.0015, { 0.3, 0.16, 0.14 }, { 0.35, 0.12, 0.05 })
    -- the gunship: behind and above, its searchlight on Entei; hit by the flame it trails fire and veers off
    local gs, gf = chaser("entei", lt, 1.6, 10, 26 + 3 * sin(lt * 1.3), L.h)
    do -- (it holds off 34 u while Entei slows to fire: never hanging right over it)
      local dx, dz = gs[1] - p[1], gs[3] - p[3]
      local d = sqrt(dx * dx + dz * dz)
      if d < 34 then
        if d < 1e-3 then dx, dz, d = -f[1], -f[3], 1 end
        gs[1], gs[3] = p[1] + dx / d * 34, p[3] + dz / d * 34
        gs[2] = max(gs[2], L.h(gs[1], gs[3]) + 24)
      end
    end
    local hitG = lt >= BT.flame[1] + 0.35
    if hitG then
      m.gsx = m.gsx or { gs[1], gs[2], gs[3], gf[1], gf[3] }
      local u = lt - (BT.flame[1] + 0.35)
      local q = m.gsx
      gs = { q[1] + q[4] * 20 * u + q[5] * 22 * u, q[2] + 6 * u - 1.5 * u * u, q[3] + q[5] * 20 * u - q[4] * 22 * u }
      gf = Cam.norm({ q[4] + q[5] * 0.8 * min(1, u), 0, q[5] - q[4] * 0.8 * min(1, u) })
    end
    local gUp = Anime.rollUp(gf, hitG and -0.5 * min(1, (lt - BT.flame[1] - 0.35) * 2) or sin(lt * 0.9) * 0.08)
    local fl = 0
    -- the mortars: shells bursting left and right of it on the run (fire + rock + a lava splash)
    for i, t0 in ipairs({ 2.15, 2.6, 3.05 }) do
      once(S, "mo" .. i, lt, t0, function()
        local sd = side(f)
        local s = (i % 2 == 1) and 9 or -10
        local q = { p[1] + f[1] * 10 + sd[1] * s, 0, p[3] + f[3] * 10 + sd[3] * s }
        q[2] = L.h(q[1], q[3]) + 1
        m["mop" .. i] = q
        snd(S, "boomFar", 0.65)
        burst(S, q, S.low and 16 or 40, { 1.0, 0.5, 0.15, 0.8 }, 20, 0.7, 2.6, -4, true)
        burst(S, q, S.low and 6 or 16, { 0.1, 0.08, 0.07, 0.55 }, 9, 1.8, 5, -3)
        for _ = 1, S.low and 6 or 14 do Gfx.emit(S.pool, { pos = { q[1], q[2], q[3] }, vel = { rnd(-25, 25), rnd(25, 50), rnd(-25, 25) }, life = rnd(0.8, 1.2), size = 0.6, stretch = 2.5, grav = 70, col = { 0.2, 0.18, 0.18, 1 } }) end
        Anime.hit(S, "eimo" .. i, lt, lt, { kick = 1.4, flash = 0.1 })
      end)
      local q = m["mop" .. i]
      if q and lt < t0 + 0.5 then fl = max(fl, 1 - (lt - t0) / 0.5) end
    end
    -- the harpoons: two from the gunship; one grazes past its head (slow-mo), one strikes the ground ahead and its line
    -- snaps taut across the path - Entei burns through it
    local ribbons = {}
    local h1t, h2t = BT.harpoon, BT.harpoon + 0.2
    local hd = { p[1] + f[1] * 6, p[2] + 9, p[3] + f[3] * 6 }
    if lt >= h1t and lt < h1t + 0.35 then
      m.h1 = m.h1 or { p[1] + f[1] * 9 - side(f)[1] * 1.5, p[2] + 10, p[3] + f[3] * 9 - side(f)[3] * 1.5 }
      local u = (lt - h1t) / 0.35
      local far = { m.h1[1] + (m.h1[1] - gs[1]) * 0.8, m.h1[2] - 6, m.h1[3] + (m.h1[3] - gs[3]) * 0.8 }
      ribbons[#ribbons + 1] = { pts = { Cam.lerp3(gs, far, max(0, u - 0.15)), Cam.lerp3(gs, far, u) }, w = 0.8, col = { 0.8, 0.85, 0.9 }, a = 1 }
      once(S, "eh1", lt, h1t, function() snd(S, "shot", 0.6) end)
    end
    if lt >= h2t then
      m.h2 = m.h2 or { p[1] + f[1] * 18, 0, p[3] + f[3] * 18 }
      m.h2[2] = L.h(m.h2[1], m.h2[3])
      local u = min(1, (lt - h2t) / 0.25)
      local tip = Cam.lerp3(gs, m.h2, u)
      if lt < BT.burn then ribbons[#ribbons + 1] = { pts = { { gs[1], gs[2] - 2, gs[3] }, tip }, w = 0.45, col = { 0.55, 0.58, 0.62 }, a = 1 } end
      once(S, "eh2", lt, h2t + 0.25, function() snd(S, "clank", 0.8); burst(S, m.h2, S.low and 8 or 20, { 0.2, 0.17, 0.16, 0.6 }, 10, 1.0, 3, 8) end)
    end
    once(S, "eburn", lt, BT.burn, function()
      snd(S, "boom2", 0.6)
      local q = Cam.lerp3({ gs[1], gs[2] - 2, gs[3] }, m.h2 or p, 0.85)
      burst(S, q, S.low and 14 or 34, { 1.0, 0.45, 0.1, 0.7 }, 16, 0.6, 2.4, -6, true)
    end)
    -- the counter: it plants, rears and pours a flame stream into the gunship's engine (hit-stop on the hit)
    local fla = lt >= BT.flame[1] and lt < BT.flame[2]
    local CL = Sh4.CLIPS.entei
    if fla and love.math.random() < 0.9 then
      local from = { p[1] + f[1] * 5, p[2] + 10, p[3] + f[3] * 5 }
      local dir = Cam.norm(Cam.sub(gs, from))
      for _ = 1, S.low and 3 or 7 do
        Gfx.emit(S.pool, { pos = Cam.lerp3(from, gs, rnd(0, 0.25)), vel = Cam.add(Cam.scale(dir, rnd(90, 120)), { rnd(-6, 6), rnd(-4, 8), rnd(-6, 6) }), life = rnd(0.3, 0.45), size = rnd(1.8, 3.4), grow = 2.2, drag = 0.6, col = { 1.0, 0.5, 0.12, 0.75 }, add = true })
      end
      fl = max(fl, 0.7)
      once(S, "efl", lt, BT.flame[1], function() snd(S, "boom2", 0.5) end)
    end
    Anime.hit(S, "ei_gs", lt, BT.flame[1] + 0.35, { stop = 0.09, invert = 0.05, flash = 0.25, kick = 1.8, lines = 0.3, zoom = 0.06, at = gs })
    once(S, "egs", lt, BT.flame[1] + 0.35, function() snd(S, "blast", 0.8); burst(S, gs, S.low and 20 or 50, { 1.0, 0.55, 0.15, 0.85 }, 22, 0.8, 3, -4, true) end)
    if hitG and love.math.random() < dt * (S.low and 12 or 30) then
      Gfx.emit(S.pool, { pos = { gs[1] + rnd(-2, 2), gs[2], gs[3] + rnd(-2, 2) }, vel = { rnd(-2, 2), rnd(2, 6), rnd(-2, 2) }, life = 2.2, size = rnd(3, 6), grow = 2.2, col = { 0.09, 0.07, 0.07, 0.5 } })
      Gfx.emit(S.pool, { pos = { gs[1], gs[2], gs[3] }, vel = { rnd(-4, 4), rnd(2, 8), rnd(-4, 4) }, life = 0.5, size = rnd(1.5, 3), col = { 1, 0.5, 0.15, 0.75 }, add = true })
    end
    -- a hover-bike flanking it on the last stretch (it peels off when the drones come in)
    local b1, f1 = chaser("entei", lt, 0.9, -9, 2.2 + 0.3 * sin(lt * 7), L.h)
    local bikeOn = lt > 6.9
    if Craft.USE then -- cpintro12: the gunship's exhausts + downwash (its smoke trail once hit is below), the bike's exhaust
      if not hitG then Craft.fx(S, "gunship", { pos = gs, fwd = gf, up = gUp, k = 1.0 }, dt, { speed = 25 }) end
      if bikeOn then Craft.fx(S, "bike", { pos = b1, fwd = f1, k = 1.3 }, dt, { speed = 28 }) end
    end
    -- the beast
    local ju = jumpU(BT, lt)
    local br = brakeK(BT, lt)
    local rear = fla and Anime.bump(lt, BT.flame[1] - 0.15, BT.flame[2] - BT.flame[1] + 0.3) or 0
    local beast = M.runner("entei", st, { light = { 1.1, 0.8, 0.7 }, jump = ju, jumpH = BT.jumpH, brake = br, k = st.k * (1 - rear), headDip = -0.35 * rear,
      clip = fla and CL.attack or nil, rate = 1.1 })
    if rear > 0 then beast.fx[#beast.fx + 1] = { "bend", "spine", -0.28 * rear, { 1, 0, 0 } } end
    p = beast.pos
    strides(S, st, "entei", { 0.24, 0.2, 0.18, 0.75 }, 7)
    if ju and ju > 0.3 and ju < 0.7 and love.math.random() < dt * 60 then -- lava spitting up under the leap
      Gfx.emit(S.pool, { pos = { p[1] + rnd(-3, 3), p[2] + 0.3, p[3] + rnd(-3, 3) }, vel = { rnd(-3, 3), rnd(18, 32), rnd(-3, 3) }, grav = 50, life = 0.7, size = rnd(0.6, 1.2), col = { 1, 0.5, 0.12, 1 }, add = true })
    end
    S.env.points = { { { p[1], p[2] + 6, p[3] }, { 1.3 * fl + 0.25, 0.48 * fl + 0.08, 0.12 * fl } }, { { gs[1], gs[2] - 3, gs[3] }, hitG and { 1.2, 0.45, 0.1 } or { 0.5, 0.48, 0.4 } } }
    -- cpintro15: the gunship's crew acting: the pilot banks and shouts / points down at it, the gunner's hand closes on the
    -- harpoon trigger (fires at BT.harpoon); under the searchlight both watch it; the flame hit snaps their heads back
    local cu = M.CU.entei
    local inCU = lt >= cu.t0 and lt < cu.t1
    local hitJ = Anime.bump(lt, BT.flame[1] + 0.35, 0.5)
    local gCrew = { { lean = 0.12, jolt = hitJ, up = -0.15 }, { trigger = (lt >= BT.harpoon - 0.3 and lt < BT.harpoon + 0.5) and 1 or 0, look = 0.2, jolt = hitJ, up = -0.25 } }
    if inCU then
      gCrew = { { lean = 0.28, point = Anime.bump(lt, cu.t0 - 0.05, 0.42), jolt = Anime.bump(lt, cu.t0, 0.3), look = -0.25, up = -0.1 },
        { trigger = ramp(lt, cu.t0 + 0.25, cu.t1 - 0.05), look = 0.15 + 0.15 * ramp(lt, cu.t0, cu.t1), up = -0.2 } }
    end
    -- the cameras
    local up = { 0, 1, 0 }
    if lt < 2.0 then -- 1 off the ridge, high: it bursts out of the smoke running down the slope (crane down with it)
      local e = off(p, f, 34, 24 - 14 * ramp(lt, 0, 2, Cam.smooth), 22)
      camSet(S, e, { p[1], p[2] + 6, p[3] }, 42)
    elseif inCU then -- cpintro15: the close-up on the gunship: its nose + canopy fill the frame, the pilot shouts and points, the gunner grips the harpoon trigger
      local cuo = M.closeUp(S, "entei", lt, { pos = gs, fwd = gf, up = gUp, k = 1.0 })
      S.env.points[#S.env.points + 1] = cuo.face
      once(S, "eicu", lt, cu.t0, function() snd(S, "rush", 0.35) end)
    elseif lt < 3.45 then -- 2 retreating ahead of it, low: it charges the lens, mortars bursting either side
      local e = off(p, f, 34 - 6 * ramp(lt, 2.0, 3.45), 5, 6)
      local h = shake(S, 0.45)
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, { p[1], p[2] + 7, p[3] }, 48, -3)
      Anime.lines(S, { p[1], p[2] + 7, p[3] }, 0.3)
      once(S, "ew1", lt, 2.0, function() snd(S, "whoosh", 0.5) end)
    elseif lt < 4.75 then -- 3 beside its head: the harpoon grazes past (slow-mo), the line snaps taut, it burns through
      local e = off(p, f, 4, 9, 32)
      camSet(S, e, off(p, f, 10, 8, 0), Anime.crash(lt, BT.harpoon + 0.1, 0.2, 52, 40), 4)
      if lt < BT.harpoon + 0.5 then Anime.lines(S, { p[1] + f[1] * 6, p[2] + 9, p[3] + f[3] * 6 }, 0.4) end
    elseif lt < 6.0 then -- 4 under the gunship's searchlight looking down past it: Entei rears and the flame comes up at us
      -- cpintro15: was right behind + under the hull (gs + 8 u away from Entei, 2 u down): the belly filled the top of the
      -- frame as a dark box. Now a low three-quarter off its flank, below the duct line: the whole silhouette (belly lamps,
      -- duct underglow, the crew in the canopy) against the sky with Entei rearing below it, both in frame, lit from below
      local gd = Cam.norm({ p[1] - gs[1], 0, p[3] - gs[3] })
      local gside = side(gd)
      local e = { gs[1] + gd[1] * 15 + gside[1] * 38, gs[2] - 8, gs[3] + gd[3] * 15 + gside[3] * 38 }
      local h = shake(S, 0.3 + 1.2 * Anime.bump(lt, BT.flame[1] + 0.35, 0.5))
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, Cam.lerp3({ gs[1], gs[2] - 1, gs[3] }, { p[1], p[2] + 6, p[3] }, 0.4), Anime.crash(lt, 4.8, 0.18, 64, 56), 0)
      S.env.points[#S.env.points + 1] = { { gs[1], gs[2] - 14, gs[3] }, { 0.9, 0.42, 0.16 } } -- (lava glow from below: the hull's rim)
      once(S, "ew2", lt, 4.75, function() snd(S, "whoosh", 0.55) end)
    elseif lt < 7.5 then -- 5 the leap over the lava channel: low and side-on at the lava, slow-mo at the top
      local rx, rz, rfx, rfz = track(M.PATH.entei, (BT.jump[1] + BT.jump[2]) / 2)
      local e = { rx - rfz * 38 - rfx * 6, 0, rz + rfx * 38 - rfz * 6 }; e[2] = L.h(e[1], e[3]) + 3
      local k = Anime.whip(lt, 6.0, 0.2)
      camSet(S, e, { p[1], p[2] + 6, p[3] }, 44, 0)
      if k < 1 then Anime.smear(S, -0.05 * (1 - k), 0) end
      once(S, "ej", lt, BT.jump[1], function() snd(S, "rush", 0.6) end)
    else -- 6 the last stretch: tracking low from its flank, a bike peeling off, it skids onto the ridge mark
      local e = br < 0.5 and off(p, f, 2, 5, -30) or { -34, 0, -40 }
      if br >= 0.5 then e[2] = L.h(e[1], e[3]) + 8 end
      local h = shake(S, 0.3)
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, { p[1], p[2] + 7, p[3] }, br < 0.5 and 50 or 42, 0)
      if lt > BT.brake and lt < BT.brake + 0.7 and love.math.random() < dt * 40 then Anime.dust(S, { p[1] - f[1] * 3, p[2], p[3] - f[3] * 3 }, S.low and 3 or 6, { 0.24, 0.2, 0.18, 0.75 }, 10) end
      once(S, "ew3", lt, 7.5, function() snd(S, "whoosh", 0.45) end)
    end
    if S.cam then local e = S.cam.eye; above(e, L.h(e[1], e[3]) + 1.2) end
    Anime.slow(S, lt, { { cu.t0, cu.t1, M.CU_RATE }, { BT.harpoon - 0.05, BT.harpoon + 0.35, 0.4 }, { BT.harpoon + 0.35, BT.harpoon + 0.9, 1.5 }, { 6.3, 6.5, 0.5 }, { 6.5, 7.0, 1.3 } }) -- cpintro15: + the close-up
    S.actors = { beast }
    S.ribbons = ribbons
    local CGi = Craft.USE and Craft.cgfx and Craft.cgfx() -- cpcraft1: the gunship's searchlight really lights Entei / the slope; it flickers once the flame hits
    if CGi then
      CGi.begin(S)
      pcall(Craft.lights, S, "gunship", { pos = gs, fwd = gf, up = gUp, k = 1.0 }, { t = lt, crew = gCrew, aim = { p[1], p[2] + 2, p[3] }, dmg = hitG and 0.9 or nil, groundY = L.h(gs[1], gs[3]) })
      if hitG and lt < BT.flame[1] + 1.2 then local kq = 1 - (lt - BT.flame[1] - 0.35) / 0.85; CGi.flash(S, gs, { 3.0 * kq, 1.4 * kq, 0.4 * kq }, 80, 4) end
      if bikeOn then local pk = ramp(lt, 8.6, 9.6); local bq = { b1[1] + side(f1)[1] * -20 * pk, b1[2], b1[3] + side(f1)[3] * -20 * pk }; pcall(Craft.lights, S, "bike", { pos = bq, fwd = f1, k = 1.3 }, { t = lt, groundY = L.h(bq[1], bq[3]) }) end
      pcall(CGi.commit, S)
    end
    S.set = function(R)
      drawLand(R, L)
      if X.caldera then if X.caldera.body then R:lit(X.caldera.body) end; if X.caldera.glow then R:lit(X.caldera.glow, nil, 1, 0.95) end end
      Sh4.contactShadow(R, "entei", beast.fwd, L.h)
      drawVeh(R, X.gunship, gs, gf, gUp, 1.0, hitG and 0.2 or 0.9, hitG and { 0.6, 0.5, 0.45 } or nil, gCrew, inCU and 0.12 or nil) -- cpintro15: + the crew's pose (cpchase2: a thin canopy in the close-up: the peons read)
      if bikeOn then local pk = ramp(lt, 8.6, 9.6); drawVeh(R, X.bike, { b1[1] + side(f1)[1] * -20 * pk, b1[2], b1[3] + side(f1)[3] * -20 * pk }, f1, Anime.rollUp(f1, -0.3 * pk), 1.3, 0.9) end
      if m.h2 and lt >= h2t + 0.25 then local mm = Cam.model({ m.h2[1], m.h2[2] + 1.5, m.h2[3] }, Cam.norm(Cam.sub(m.h2, gs)), up, 0.5); R:lit(A.drone.body, mm, 1, 0, { 0.5, 0.5, 0.55 }) end
    end
    -- the gunship's searchlight cone (a soft ribbon down to Entei) before the flame, embers and ash
    if not hitG then ribbons[#ribbons + 1] = { pts = { { gs[1], gs[2] - 2, gs[3] }, { p[1], p[2] + 2, p[3] } }, w = 7, col = { 0.9, 0.85, 0.7 }, a = 0.08 } end
    if not hitG and Craft.USE and Craft.beam then Craft.beam(S, "gunship", { pos = gs, fwd = gf, up = gUp, k = 1.0 }, { p[1], p[2] + 2, p[3] }, { a = 0.2, spread = 0.16, n = 12, r0 = 1.4, core = 0.3, pool = 10 }) end -- cpintro13: the cone + lens flare (cpintro14: wider, a hot core + the lit pool on Entei; it read as faint haze)
    if love.math.random() < dt * (S.low and 12 or 28) then
      Gfx.emit(S.pool, { pos = { p[1] + rnd(-80, 80), p[2] + rnd(0, 4), p[3] + rnd(-80, 80) }, vel = { rnd(-3, 3), rnd(8, 20), rnd(-3, 3) }, life = 2.5, size = rnd(0.4, 0.9), col = { 1.0, 0.5, 0.15, 0.9 }, add = true })
    end
    if lt < 2.4 and love.math.random() < dt * (S.low and 6 or 14) then -- the smoke bank it bursts out of
      Gfx.emit(S.pool, { pos = { -82 + rnd(-20, 20), L.h(-82, -110) + rnd(2, 14), -112 + rnd(-20, 20) }, vel = { rnd(2, 6), rnd(2, 5), rnd(2, 6) }, life = 3, size = rnd(14, 24), grow = 1.5, col = { 0.12, 0.08, 0.07, 0.35 } })
    end
    S.shake = fl * 0.4
    S.grade = { bloom = 0.95, thresh = 0.68, lift = { 0.04, 0.01, 0.0 }, gain = { 1.08, 0.92, 0.85 }, sat = 1.05, vig = 0.58, fade = 1 - ramp(lt, 0, 0.35) }
    S.card = { lines = { "ENTEI" }, a = ramp(lt, 0.6, 1.1) * (1 - ramp(lt, 2.0, 2.4)), small = true, low = true }
  end }

  -- ===== 1.4c0 SUICUNE: ACROSS THE LAKE =======================================================================================
  shots[M.IDS.suicune] = { name = "LAKE CHASE", dur = M.DUR, beasts = true, chase = "suicune", run = function(S, lt, dt)
    local Bs, A, X = sets(S, "lake")
    local L, m, BT = Bs.lake, S.mem, M.BEAT.suicune
    local st = M.state(S, "suicune", lt, nil) -- (on the water: y = 0)
    local p, f = st.pos, st.fwd
    local SUN_L = Cam.norm({ 0.85, -0.1, -0.5 })
    S.sky = { zenith = { 0.07, 0.1, 0.22 }, horizon = { 0.78, 0.56, 0.48 }, sunCol = { 1.0, 0.72, 0.48 }, cloudY = 1e6, cirrus = 0.45, sunDir = SUN_L }
    S.env = H.envOut(SUN_L, { 0.95, 0.75, 0.6 }, { 0.44, 0.43, 0.34 }, 0.0016, { 0.3, 0.35, 0.32 }, { 0.13, 0.14, 0.11 })
    S.env.clipY = 0
    S.env.points = { { { p[1], 7, p[3] }, { 0.3, 0.62, 0.85 } } }
    -- the boats: boat 1 astern (fires the net, flipped by the geyser), boat 2 cuts across its bow at the leap
    local b1, f1 = chaser("suicune", lt, 1.0, 8, 0.2, nil)
    local jx, jz, jfx, jfz = track(M.PATH.suicune, (BT.jump[1] + BT.jump[2]) / 2)
    local u2 = (lt - BT.jump[1]) / (BT.jump[2] - BT.jump[1])
    local b2f = Cam.norm({ -jfz, 0, jfx })
    local b2 = { jx + b2f[1] * (u2 - 0.5) * 44, 0.2, jz + b2f[3] * (u2 - 0.5) * 44 }
    if lt > BT.jump[2] + 0.2 then -- it circles round to cut it off at the end (behind the mark)
      local u = ramp(lt, BT.jump[2] + 0.2, 9.8)
      local aa = -0.6 + u * 2.2
      b2 = Cam.lerp3(b2, { cos(aa) * 70, 0.2, sin(aa) * 70 }, ramp(lt, BT.jump[2] + 0.2, BT.jump[2] + 1.5))
      b2f = Cam.norm({ -sin(aa), 0, cos(aa) })
    end
    local flip = lt >= BT.geyser
    local b1Up = Anime.rollUp(f1, sin(lt * 2.3) * 0.1)
    if flip then
      m.b1x = m.b1x or { b1[1], b1[3], f1[1], f1[3] }
      local u = lt - BT.geyser
      local q = m.b1x
      b1 = { q[1] + q[3] * 8 * min(u, 1), 22 * u - 30 * u * u + 0.2, q[2] + q[4] * 8 * min(u, 1) }
      if b1[2] < -1.5 then b1[2] = -1.5 end
      f1 = { q[3], 0, q[4] }
      b1Up = Anime.rollUp(f1, min(pi * 1.1, u * 5.5))
      if b1[2] <= -1.4 and not m.b1splash then m.b1splash = lt; burst(S, b1, S.low and 14 or 34, { 0.85, 0.95, 1.0, 0.6 }, 16, 1.0, 2.4, 40); snd(S, "bubble", 0.7) end
    end
    -- the beast: the leap over boat 2, the geyser (head turned back), the slide onto the mark
    local ju = jumpU(BT, lt)
    local br = brakeK(BT, lt)
    local look = -Anime.bump(lt, BT.geyser - 0.4, 0.9) * 0.6
    local beast = M.runner("suicune", st, { light = { 1.08, 1.12, 1.22 }, jump = ju, jumpH = BT.jumpH, brake = br, look = look })
    p = beast.pos
    -- ripples (the water's 4 rings): stride splashes, the net, the leap landing, the geyser
    m.rings = m.rings or {}
    local function ring(x, z, amp) table.insert(m.rings, 1, { x, z, lt, amp }); m.rings[6] = nil end
    local stepped, foot = strides(S, st, "suicune", { 0.78, 0.86, 0.94, 0.28 }, 4)
    if stepped and not ju then ring(foot[1], foot[2], 0.5) end
    if ju == nil and lt > BT.jump[2] and not m.land then m.land = true; ring(p[1], p[3], 1.4); burst(S, p, S.low and 14 or 30, { 0.85, 0.95, 1.0, 0.6 }, 14, 0.9, 2, 40); snd(S, "bubble", 0.5) end
    local ribbons = {}
    -- spray kicked up behind it while it runs (the anime "water-running" plume)
    if st.k > 0.3 and not ju and love.math.random() < dt * (S.low and 14 or 30) then
      Gfx.emit(S.pool, { pos = { p[1] - f[1] * 6 + rnd(-1.5, 1.5), 0.3, p[3] - f[3] * 6 + rnd(-1.5, 1.5) }, vel = { -f[1] * rnd(6, 14) + rnd(-3, 3), rnd(7, 13), -f[3] * rnd(6, 14) + rnd(-3, 3) }, grav = 40, life = 0.6, size = rnd(0.35, 0.8), grow = 1.4, col = { 0.8, 0.88, 0.95, 0.26 } })
    end
    if Craft.USE then -- cpintro12: the jets' rooster tails + bow spray
      if not flip then Craft.fx(S, "boat", { pos = b1, fwd = f1, k = 1 }, dt, { speed = 30, water = 0 }) end
      Craft.fx(S, "boat", { pos = b2, fwd = b2f, k = 1 }, dt, { speed = 40, water = 0 })
    end
    -- the boats' wakes
    for _, bb in ipairs({ { b1, f1, not flip }, { b2, b2f, true } }) do
      if bb[3] and love.math.random() < dt * (S.low and 20 or 50) then
        local q, ff = bb[1], bb[2]
        Gfx.emit(S.pool, { pos = { q[1] - ff[1] * 7 + rnd(-1, 1), 0.3, q[3] - ff[3] * 7 + rnd(-1, 1) }, vel = { -ff[1] * 8 + rnd(-4, 4), rnd(4, 9), -ff[3] * 8 + rnd(-4, 4) }, grav = 25, life = 1.0, size = rnd(1.2, 2.4), grow = 2, col = { 0.9, 0.96, 1.0, 0.4 } })
      end
    end
    -- the net shot from boat 1: it opens in flight and slaps the water just short of it
    local netK = 0
    if lt >= BT.net and lt < BT.net + 0.5 then
      m.netT = m.netT or { p[1] - f[1] * 4, 0.5, p[3] - f[3] * 4 }
      netK = (lt - BT.net) / 0.5
      once(S, "sn", lt, BT.net, function() snd(S, "shot", 0.55) end)
    end
    once(S, "snh", lt, BT.net + 0.5, function() local q = m.netT or p; ring(q[1], q[3], 1.2); burst(S, q, S.low and 12 or 28, { 0.85, 0.95, 1.0, 0.6 }, 12, 0.8, 2, 40); Anime.hit(S, "su_net", lt, lt, { kick = 1.0, lines = 0.2, at = { p[1], 6, p[3] } }) end)
    -- the geyser under boat 1 (hit-stop when it lifts)
    if lt >= BT.geyser - 0.2 and lt < BT.geyser + 0.9 and love.math.random() < dt * (S.low and 50 or 110) then
      local q = m.b1x and { m.b1x[1], 0, m.b1x[2] } or b1
      Gfx.emit(S.pool, { pos = { q[1] + rnd(-2.5, 2.5), 0.5, q[3] + rnd(-2.5, 2.5) }, vel = { rnd(-6, 6), rnd(55, 85), rnd(-6, 6) }, grav = 70, life = 1.2, size = rnd(1.2, 2.6), grow = 1.4, col = { 0.85, 0.95, 1.0, 0.5 } })
    end
    once(S, "sgy", lt, BT.geyser - 0.2, function() snd(S, "bubble", 0.8); local q = b1; ring(q[1], q[3], 1.6) end)
    Anime.hit(S, "su_gy", lt, BT.geyser, { stop = 0.09, invert = 0.04, flash = 0.18, kick = 1.6, lines = 0.3, zoom = 0.05, at = b1 })
    -- the sonic buoys dropped ahead by a drone (the fight's four), each landing in a splash pillar
    local drone = { p[1] + f[1] * 30, 34, p[3] + f[3] * 30 }
    local buoys = {}
    for i = 1, 4 do
      local ba = i / 4 * 2 * pi + 0.4
      local home = { cos(ba) * 52, 0.6, sin(ba) * 52 }
      local t0 = 6.6 + i * 0.32
      if lt >= t0 then
        local u = min(1, (lt - t0) / 0.45)
        buoys[i] = { home[1], 40 * (1 - u) * (1 - u) + 0.6, home[3] }
        once(S, "bu" .. i, lt, t0 + 0.45, function() ring(home[1], home[3], 1.0); burst(S, home, S.low and 10 or 24, { 0.85, 0.95, 1.0, 0.6 }, 10, 0.9, 2, 40); snd(S, "bubble", 0.35) end)
      end
    end
    -- cpintro15: boat 1's crew acting: the pilot leans on the wheel and points it out, the bow gunner's hand closes on the
    -- net cannon's trigger (fires at BT.net); thrown about when the geyser flips them
    local cu = M.CU.suicune
    local inCU = lt >= cu.t0 and lt < cu.t1
    local flipJ = flip and 1 or 0
    local bCrew = { { lean = -0.12, jolt = flipJ, fist = flipJ }, { trigger = (lt >= BT.net - 0.2 and lt < BT.net + 0.5) and 1 or 0, jolt = flipJ, point = flipJ * 0.5 } }
    if inCU then
      bCrew = { { lean = -0.28, point = Anime.bump(lt, cu.t0 - 0.05, 0.42), jolt = Anime.bump(lt, cu.t0, 0.3), look = 0.2 },
        { trigger = ramp(lt, cu.t0 + 0.15, cu.t1 - 0.05), look = -0.1, pitch = 0.08 } }
    end
    -- the cameras
    if lt < 2.0 then -- 1 skimming the water ahead of it: it runs at the lens across the mirror, dawn behind
      local e = off(p, f, 30 - 6 * ramp(lt, 0, 2), 2.2, -6)
      camSet(S, e, { p[1], 6, p[3] }, 40, 0)
      Anime.lines(S, { p[1], 6, p[3] }, 0.2)
    elseif inCU then -- cpintro15: the close-up on boat 1: hull, helm and bow gun fill the frame, the pilot points, the gunner takes aim
      local cuo = M.closeUp(S, "suicune", lt, { pos = b1, fwd = f1, up = b1Up, k = 1 })
      S.env.points[#S.env.points + 1] = cuo.face
      once(S, "sucu", lt, cu.t0, function() snd(S, "rush", 0.4) end)
    elseif lt < 3.6 then -- 2 from boat 1's bow: the net cannon fires, the net slaps down just short
      local e = off(b1, f1, 6, 4.5, 1.5)
      local h = shake(S, 0.4)
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, { p[1], 5, p[3] }, Anime.crash(lt, BT.net + 0.45, 0.18, 44, 36), -3)
      once(S, "sw1", lt, 2.0, function() snd(S, "rush", 0.5) end)
    elseif lt < 5.3 then -- 3 low on the water in boat 2's path: the boat races at the lens and it leaps clean over the boat (slow-mo at the top)
      -- cpintro12: was on boat 2's deck looking up, so the boat it jumps was never in frame; now side-on to the leap, low
      -- down the boat's line (58 u: it is still ~20 u off when the shot cuts), framing the jump's mark at 8 u so the boat
      -- (water to 3 u) passes under the arc (to ~26 u)
      -- cpintro13: closer rear three-quarter (the boat read small / head-on at 58 u): ~20 u behind on the boat's line and
      -- 12 u out on the side the beast leaps toward, trucking after the boat at half its speed, aimed between the boat and
      -- the beast; the boat roars past the lens just before take-off, then at the top of the arc it (16 u long, rooster
      -- tails toward the lens) fills ~25-30% of the frame width with the beast above it; both stay in frame all jump
      local jl = math.sqrt(jfx * jfx + jfz * jfz); if jl < 1e-6 then jl = 1 end
      local jnx, jnz = jfx / jl, jfz / jl
      local pk = 1.1 - 0.15 * ramp(lt, 3.6, 5.3)
      local bu = max(-24, min(40, (u2 - 0.5) * 44)) -- (the aim never swings back to the boat while it is still behind the lens)
      local cb = -9 * pk + 0.65 * bu -- (the camera trucks after the boat at 2/3 its speed so it stays big under the arc)
      local e = { jx + b2f[1] * cb - jnx * 18 * pk, 3.0 + 1.0 * ramp(lt, BT.jump[1], BT.jump[2]), jz + b2f[3] * cb - jnz * 18 * pk } -- cpintro13
      camSet(S, e, Cam.lerp3({ jx + b2f[1] * bu, 2.0, jz + b2f[3] * bu }, { p[1], p[2] + 4, p[3] }, 0.5), Anime.crash(lt, BT.jump[1] + 0.1, 0.25, 76, 72), -3) -- cpintro13
      if ju then Anime.lines(S, { p[1], p[2] + 6, p[3] }, 0.35) end
      once(S, "sj", lt, BT.jump[1], function() snd(S, "whoosh", 0.7) end)
    elseif lt < 6.6 then -- 4 whip back to boat 1: the geyser throws it end over end
      local k = Anime.whip(lt, 5.3, 0.22)
      local e = off(p, f, 14, 5, 16)
      camSet(S, e, Cam.lerp3({ p[1], 6, p[3] }, { b1[1], max(4, b1[2]), b1[3] }, 0.55), 46, 0)
      if k < 1 then Anime.smear(S, 0.05 * (1 - k), 0) end
      once(S, "sw2", lt, 5.3, function() snd(S, "whoosh", 0.5) end)
    elseif lt < 8.3 then -- 5 from the drone: the buoys rain down, it weaves between the splashes
      local sd = side(f)
      local e = { p[1] - f[1] * 30 + sd[1] * 14, 20, p[3] - f[3] * 30 + sd[3] * 14 }
      camSet(S, e, { p[1] + f[1] * 18, 3, p[3] + f[3] * 18 }, 50, 0)
      once(S, "sl", lt, 6.6, function() snd(S, "lockon", 0.55) end)
    else -- 6 low on the water: it slides onto the mark in an arc of spray, boat 2 swinging round behind
      local e = { cos(-0.85) * 40, 3.2, sin(-0.85) * 40 }
      local h = shake(S, 0.2)
      camSet(S, { e[1] + h[1], e[2] + h[2], e[3] + h[3] }, { p[1] * 0.8, 6, p[3] * 0.8 }, 42, 0)
      if lt > BT.brake and lt < BT.brake + 0.6 and love.math.random() < dt * 50 then
        Gfx.emit(S.pool, { pos = { p[1] + f[1] * 4, 0.3, p[3] + f[3] * 4 }, vel = { f[1] * rnd(10, 18) + rnd(-6, 6), rnd(6, 14), f[3] * rnd(10, 18) + rnd(-6, 6) }, grav = 40, life = 0.8, size = rnd(0.8, 1.6), grow = 1.6, col = { 0.88, 0.95, 1.0, 0.5 } })
      end
      once(S, "ss", lt, BT.brake, function() snd(S, "bubble", 0.45); ring(p[1], p[3], 1.0) end)
    end
    if S.cam then above(S.cam.eye, 1.2) end
    Anime.slow(S, lt, { { cu.t0, cu.t1, M.CU_RATE }, { 4.45, 4.85, 0.4 }, { 4.85, 5.4, 1.45 } }) -- cpintro15: + the close-up
    local rings = {}
    for i = 1, 4 do local q = m.rings[i]; if q then rings[i] = { q[1], q[2], lt - q[3], q[4] } end end
    S.actors = { Water.reflectSpec(beast, 0.5), beast }
    local CGi = Craft.USE and Craft.cgfx and Craft.cgfx() -- cpcraft1: the boats' searchlights on the lake + the drone's red scan
    if CGi then
      CGi.begin(S)
      pcall(Craft.lights, S, "boat", { pos = b1, fwd = f1, up = b1Up, k = 1 }, { t = lt, crew = bCrew, dead = flip or nil, aim = { p[1], 3, p[3] }, groundY = 0 })
      pcall(Craft.lights, S, "boat", { pos = b2, fwd = b2f, k = 1 }, { t = lt, aim = { p[1], 3, p[3] }, groundY = 0 })
      if lt > 6.2 then pcall(Craft.lights, S, "drone", { pos = drone, fwd = Cam.norm({ f[1], 0, f[3] }), k = 1 }, { t = lt, aim = { p[1], 2, p[3] }, groundY = 0 }) end
      pcall(CGi.commit, S)
    end
    local wat = { mesh = L.water, env = S.env, sky = S.sky, time = S.T or lt, deep = { 0.02, 0.07, 0.1 }, rings = rings,
      glowPos = { p[1], 8, p[3] }, glowCol = { 0.4, 0.8, 1.0 }, alphaK = 0.78, low = S.low, ice = 0 }
    local up = { 0, 1, 0 }
    S.set = function(R)
      Water.base(wat)
      Water.mirror(R, S.env, function(lit)
        lit(L.ground); lit(L.far); if not S.low then lit(L.props) end
        local cb = Craft.USE and Craft.get(S, "boat") -- cpintro12: the craft's hull in the reflection
        local bb = cb and cb.body or (X.boat and X.boat.body)
        if bb then lit(bb, Cam.model(b2, b2f, up, 1)); if not flip then lit(bb, Cam.model(b1, f1, b1Up, 1)) end end
      end)
      drawLand(R, L)
      drawVeh(R, X.boat, b1, f1, b1Up, 1, flip and 0.1 or 0.9, nil, bCrew) -- cpintro15: + the crew's pose
      drawVeh(R, X.boat, b2, b2f, Anime.rollUp(b2f, sin(lt * 2) * 0.08), 1, 0.9)
      for i = 1, 4 do local q = buoys[i]; if q then local mm = Cam.model(q, { 0, 0, 1 }, up, 1); R:lit(Bs.buoy.body, mm); R:lit(Bs.buoy.glow, mm, 1, 0.6 + 0.4 * sin(lt * 12 + i)) end end
      if lt > 6.2 and not (Craft.USE and Craft.draw(R, S, "drone", { pos = drone, fwd = Cam.norm({ f[1], 0, f[3] }), up = up, k = 1 }, { t = S.T or lt, blink = true })) then -- cpintro12
        local mm = Cam.model(drone, Cam.norm({ -f[1], 0, -f[3] }), up, 1); R:lit(A.drone.body, mm); R:lit(A.drone.glow, mm, 1, 0.8)
      end
    end
    S.glass = function(R)
      Water.surface(wat)
      if not ju then Sh4.contactShadow(R, "suicune", beast.fwd, nil, 0) end
      if netK > 0 then -- the net opening in flight (CpiSet2's lattice, flattened)
        local q = Cam.lerp3({ b1[1], 4, b1[3] }, m.netT, netK)
        q[2] = 4 + 6 * sin(netK * pi)
        local s = 2 + 5 * netK
        R:lit(A.lattice, Cam.mul4(Cam.model(q, f1, up, 1), { s, 0, 0, 0, 0, 0.8, 0, 0, 0, 0, s, 0, 0, 0, 0, 1 }), 0.5, 0.15, { 0.55, 0.55, 0.5 })
      end
    end
    -- its aura streamers and diamond dust trail
    for sIx = 0, 1 do
      local pts = {}
      for j = 0, (S.low and 6 or 10) do
        local u = j / (S.low and 6 or 10)
        local a2 = lt * 3 + sIx * pi - u * 2
        pts[#pts + 1] = { p[1] - f[1] * u * 18 + cos(a2) * 4, p[2] + 6 + sin(a2) * 2, p[3] - f[3] * u * 18 + sin(a2) * 4 }
      end
      ribbons[#ribbons + 1] = { pts = pts, w = 0.9, col = { 0.7, 0.95, 1.0 }, a = 0.35 }
    end
    if love.math.random() < dt * (S.low and 10 or 26) then
      Gfx.emit(S.pool, { pos = { p[1] + rnd(-6, 6), p[2] + rnd(3, 12), p[3] + rnd(-6, 6) }, vel = { -f[1] * 10, rnd(-1, 2), -f[3] * 10 }, life = 1.0, size = rnd(0.2, 0.45), col = { 0.85, 0.97, 1.0, 1 }, add = true })
    end
    S.ribbons = ribbons
    S.shake = 0
    S.grade = { bloom = 0.75, thresh = 0.74, lift = { 0.02, 0.03, 0.05 }, gain = { 1.0, 0.98, 1.03 }, sat = 1.06, vig = 0.58, fade = 1 - ramp(lt, 0, 0.35) }
    S.card = { lines = { "SUICUNE" }, a = ramp(lt, 0.6, 1.1) * (1 - ramp(lt, 1.6, 2.0)), small = true, low = true } -- cpintro15: gone before the crew close-up (was 2.3-2.8)
  end }

  for who, id in pairs(M.FIGHT) do Sh4.CHASED[id] = M.IDS[who] end -- (the fights hard-cut in from their chases)
end

return M
