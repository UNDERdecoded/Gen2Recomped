-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CAPTURE BEATS IN THREE STAGES (cpwreck3; user 2026-12-26: "during capture animations have the enemies attack them
-- in different ways have the pokemon faint and then play the capture animations"):
--   1 FIGHT   - the legendary fights back with its own disc attack clips (the .pkx motion table: special / physical) and its
--               own element (beams, bolts, quakes, orbs, flame / leaf / water bursts: drones go down, the ground reacts); the
--               hunters attack a different way each beat (drone volleys, Shadow Pokemon's moves, net launchers, sonic / EMP
--               pulses from the carrier, an ambush from cover, the carrier's cannon). Hits play its HURT clip.
--   2 FAINT   - hurt, then its disc FAINT clip played once and held (lying down only at the end of the beat; flyers fall).
--   3 CAPTURE - a different device per beat: stasis lattice, net, beam tethers, containment pod, freeze field, or a STRUGGLE
--               (it breaks the first lattice, a gold one takes it). Then it is winched up into the carrier (or the shaft).
-- Clips come ONLY from the motion table by ROLE (M.register(who, info): idle 0 / attack 2 / special 4 / damage 8 / faint 10,
-- the battle's own rows, BattleApp.MOTION) - never raw clip numbers (wreck2 played clip 7 as "hurt": on RAIKOU that is a
-- lying-down clip, the "sideways Raikou"). A species without a table row stays in its idle (never a wrong pose).
-- Reusable: CpcBeat.build(params, env) -> shot; env = CpcShots (PLACES / SPECIES / place / SOUND). See CpcShots.BEASTS.
-- Original code. -- cpwreck3

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local World = require("src.colosseum.plus.intro.CpcWorld")
local Fx5 = require("src.colosseum.plus.intro.CpcFx5") -- cptrail5: weapon / explosion events for a recorder's sound mix (onFx nil in the game)
local okWalkIn, WalkIn = pcall(require, "src.colosseum.plus.intro.CpcWalkIn") -- cpgait3: the hunters' Shadow Pokemon walk / bound in onto their marks
if not okWalkIn or type(WalkIn) ~= "table" then WalkIn = nil end
local M = {}
local sin, cos, pi, min, max, abs, floor, sqrt = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.floor, math.sqrt
local ramp, smoother = Cam.ramp, Cam.smoother

-- cpworld2 (user 2026-12-26: "The ships chasing are still very primitive polish the models add more details"): the capture
-- beats' drones (and CpcShots' escorts) draw the shared detailed hunter drone (CpiCraft "drone", require only, add-only API)
-- with spinning rotors, blinking nav lamps, a bank into the turn, exhaust / downwash and a searchlight cone on the target.
-- M.CRAFT = false -> the old code-built CpcWorld drone. CRAFT_K: CpiCraft's drone spans +-6.8, CpcWorld's +-8.8.
M.CRAFT = true
M.CRAFT_K = 1.3
M.craftStats = { craft = 0, old = 0 }
local okCraft, Craft = pcall(require, "src.colosseum.plus.intro.CpiCraft")
if not okCraft or type(Craft) ~= "table" then Craft = nil end
function M.craftOn() return Craft ~= nil and M.CRAFT and Craft.USE ~= false end
-- d = { pos, fwd (world, +z of the craft), bank = {x,y,z} lean direction (0..~0.3 long), k = the OLD drone's scale, alive,
--   t = clock, seed }; K = CpcWorld.kit (fallback). Returns true when CpiCraft drew it.
function M.drawDrone(R, S, K, d)
  local alive = d.alive ~= false
  if M.craftOn() then
    local up = { 0, 1, 0 }
    if d.bank then up = { d.bank[1], 1, d.bank[3] }; local l = sqrt(up[1] ^ 2 + 1 + up[3] ^ 2); up = { up[1] / l, 1 / l, up[3] / l } end
    local pose = { pos = d.pos, fwd = d.fwd, up = up, k = (d.k or 1) * M.CRAFT_K }
    local ok, r = pcall(Craft.draw, R, S, "drone", pose, { t = (d.t or 0) + (d.seed or 0), glow = alive and 1 or 0, tint = (not alive) and { 0.32, 0.28, 0.28 } or nil, blink = alive, spin = alive and 1 or 0, lod = d.lod })
    if ok and r ~= false then M.craftStats.craft = M.craftStats.craft + 1; d.pose = pose; return true end
    if not ok then M.err = tostring(r) end
  end
  if K and K.drone then -- the old CpcWorld drone (front = -z)
    local f = d.fwd
    local m = Cam.model(d.pos, { -f[1], -f[2], -f[3] }, { 0, 1, 0 }, d.k or 1)
    R:lit(K.drone.body, m, 1, nil, (not alive) and { 0.35, 0.3, 0.3 } or nil)
    if alive then R:lit(K.drone.glow, m, 1, 0.75 + 0.25 * sin((d.t or 0) * 13 + (d.seed or 0))) end
    M.craftStats.old = M.craftStats.old + 1
  end
  return false
end
-- the drone's particles for this frame (exhaust + downwash) and an optional searchlight cone to `beamTo`
function M.droneFx(S, d, dt, beamTo, beamA)
  if not M.craftOn() or (d.alive == false) or not S or not S.pool then return end
  local pose = { pos = d.pos, fwd = d.fwd, k = (d.k or 1) * M.CRAFT_K }
  pcall(Craft.fx, S, "drone", pose, dt or 0, { speed = d.speed or 20, rate = d.rate or 0.6 })
  if beamTo and Craft.beam then pcall(Craft.beam, S, "drone", pose, beamTo, { a = beamA or 0.1, spread = 0.1, n = 6 }) end
end

-- cpwreck6: soft CONTACT SHADOWS (CPLUS-INTRO-11's look, sized to the montage's bodies): three nested black discs at each
-- grounded actor's posed contact point (CpIntro's contactW, last frame; depth-tested, no depth write), stretched along its
-- facing, fading as the body rises off the ground (a flyer in the air casts none; a fainted one does).
M.CONTACT = { a = 0.2, side = 0.3, len = 0.42, fadeH = 0.35 }
local contactDisc
function M.contactShadows(R, actors, groundY)
  if contactDisc == nil then local g = Gfx.geo(); g:cyl(0, 0, 1, 1, 0, 0.001, 28, { 0, 0, 0 }, 1, true); contactDisc = g:mesh() or false end
  if not contactDisc or not actors then return 0 end
  local g = love.graphics
  local dm, dw = g.getDepthMode()
  g.setDepthMode("lequal", false)
  local n = 0
  for _, sp in ipairs(actors) do
    local a = R.actors and R.actors[sp.who]
    local c = sp.ground and not sp.reflection and (sp.contactW or (a and a.contactW))
    if c then
      local H = sp.h or 20
      local gy = groundY or 0
      local h = max(0, c[2] - gy)
      local fade = max(0, 1 - h / (H * M.CONTACT.fadeH))
      if fade > 0 then
        local f = sp.fwd or { 0, 0, 1 }
        local base = Cam.model({ c[1], gy + 0.15, c[3] }, { f[1], 0, f[3] }, { 0, 1, 0 }, 1)
        local spr = 1 + h / H
        for i, s in ipairs({ 1, 0.72, 0.46 }) do
          local sx, sz = H * M.CONTACT.side * s * spr, H * M.CONTACT.len * s * spr
          R:lit(contactDisc, Cam.mul4(base, { sx, 0, 0, 0, 0, 1, 0, 0, 0, 0, sz, 0, 0, 0, 0, 1 }), M.CONTACT.a * fade * (i == 1 and 0.8 or 1), 1)
        end
        n = n + 1
      end
    end
  end
  if dm then g.setDepthMode(dm, dw) else g.setDepthMode("lequal", true) end
  M.stats = M.stats or {}; M.stats.contact = n
  return n
end

-- ==== clips by role (the .pkx motion table) =======================================================================
M.MOTION = { idle = 0, attack = 2, special = 4, damage = 8, faint = 10 }
M.CLIPS = {}
function M.motionClips(info, nClips)
  local out = {}
  for role, mi in pairs(M.MOTION) do
    local mr = info and info.mot and info.mot[mi]
    local ix = mr and mr.a and mr.a[1] and mr.a[1] + 1
    if ix and (not nClips or ix <= nClips) then out[role] = ix end
  end
  return out
end
function M.register(who, info, nClips) M.CLIPS[who] = M.motionClips(info, nClips); return M.CLIPS[who] end
function M.clip(who, role) local c = M.CLIPS[who]; return c and c[role] or nil end
-- the last faint phase shown per species (measured on kit sheets faint_*.jpg; 1 = the whole clip). Raikou / Entei roll onto
-- their sides after ~0.7 (CPLUS-INTRO-6, CpiShots4); the rest measured by cpwreck3.
M.FAINT_CAP = { raikou = 0.62, entei = 0.62, registeel = 0.8, regice = 0.82, deoxys = 0.86, hooh = 0.6 } -- (f1: registeel / regice tip onto their backs, deoxys lies flat on its back at the end; r2: HO-OH's faint swings the body far off its origin - out of the capture device)
-- the first faint phase shown: the hovering species' faints first rise far above the origin (out of frame), then drop (f1)
M.FAINT_FROM = { kyogre = 0.66, latias = 0.66, latios = 0.66, zapdos = 0.66, rayquaza = 0.66, celebi = 0.75, jirachi = 0.66, lugia = 0.55 }
-- a species whose faint clip carries the body far off its origin slumps with its hurt clip instead (r4: HO-OH left the net)
M.FAINT_ROLE = { hooh = "damage" }
-- cptrail5 (USER: "some of the faint animations don't fully play through"): the faints of REGISTEEL / REGICE / DEOXYS now
-- play to their last frame (lying on the back is the faint's real end; the capture device closes round it after), the
-- phase EASES OUT into the last frame (no freeze mid-fall), and every faint finishes before the capture flash (FAINT_END)
-- and holds its final pose. RAIKOU / ENTEI keep the user's "looks sideways" cap. M.FAINT5 = false: the old timing / caps.
M.FAINT5 = true
M.FAINT_CAP5 = { raikou = 0.62, entei = 0.62, hooh = 0.6 }
M.FAINT_SECS = 1.3 -- the faint's own length on screen (s) where the beat leaves room
M.FAINT_END = 0.9  -- (u) the struggle captures' faint is over by here (their flash / the cut follows)
local function faintPhase(who, q)
  local cap = M.FAINT5 and M.FAINT_CAP5 or M.FAINT_CAP
  local a, b = M.FAINT_FROM[who] or 0, cap[who] or 1
  if M.FAINT5 then q = math.max(0, math.min(1, q)); q = 1 - (1 - q) * (1 - q) end -- cptrail5: ease out into the last frame
  return a + (b - a) * q
end
M.faintPhase = faintPhase
-- cpcmod3: a long body whose faint clip lays it down beside its mark: the tether's rings go round where it LIES (its posed box from
-- the last frame, CpCredits.measure), and on the way up it is drawn in under the carrier's bay. Off: M.WIDE11 = false (env CPCMOD3OFF=1).
-- cpcanim5: the capture devices ride up WITH what they hold (JIRACHI hung beside its pod, REGICE under its net); POD_FLOAT = how far
-- a small one rises to its pod's middle (u). Off: env CPCANIM5=0
M.RIDE5 = os.getenv("CPCANIM5") ~= "0"
M.POD_FLOAT = { jirachi = 4.5 }
M.POD_CLEAR = { jirachi = 0.5 } -- cpcanim5: x the glass (a small one could not be seen in it)
M.WIDE = { rayquaza = true, kyogre = true, hooh = true } -- cpcanim5: + KYOGRE, HO-OH (their nets closed beside them)
M.WIDE11 = os.getenv("CPCMOD3OFF") ~= "1"
function M.wide11(S, who, spec, u, tF, lift)
  local mem = S.mem
  local b = mem.bnd and mem.bnd[who]
  if not b or not spec or u < tF then return nil end
  local w = mem.wide11
  if not w then w = { ox = 0, oz = 0, at = { 0, 0, 0 } }; mem.wide11 = w end
  local p = w.px and w or { px = spec.pos[1], py = spec.pos[2], pz = spec.pos[3] } -- (the box belongs to the last frame's place)
  local pad = (spec.h or 17) * 0.18
  local ox, oz = (b[1] + b[4]) / 2 - p.px, (b[3] + b[6]) / 2 - p.pz
  local hh = (b[5] - b[2]) / 2 - pad
  local r = max(b[4] - b[1], b[6] - b[3]) / 2 - pad
  if lift <= 0 or not w.r then w.ox, w.oz, w.hh, w.r = ox, oz, hh, r end -- (held once it leaves the ground: the pose no longer changes)
  spec.pos = { spec.pos[1] - w.ox * lift, spec.pos[2], spec.pos[3] - w.oz * lift }
  w.px, w.py, w.pz = spec.pos[1], spec.pos[2], spec.pos[3]
  return { at = { w.px + w.ox, w.py + w.hh, w.pz + w.oz }, r = max(10, w.r * 0.94), hh = max(11, w.hh * 0.75) }
end
-- set a spec's clip by role (nil role / unknown role = idle)
local function pose(spec, role, once)
  local ix = role and M.clip(spec.who, role)
  if ix then spec.clip, spec.once = ix, once or nil end
end
M.pose = pose

local function rnd(a, b) return a + (b - a) * love.math.random() end
local function rotY(a, pos, k)
  k = k or 1
  local c, s = cos(a) * k, sin(a) * k
  return { c, 0, -s, pos[1], 0, k, 0, pos[2], s, 0, c, pos[3], 0, 0, 0, 1 }
end
local function scl(pos, sx, sy, sz) return { sx, 0, 0, pos[1], 0, sy, 0, pos[2], 0, 0, sz or sx, pos[3], 0, 0, 0, 1 } end
local function fwdOf(a) return { sin(a), 0, cos(a) } end
local function lerp3(a, b, t) return Cam.lerp3(a, b, t) end
local function dist(a, b) return sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2) end
local function win(u, a, b) return u >= a and u < b, (u - a) / max(1e-4, b - a) end
local function fadeIO(lt, d) return 1 - min(ramp(lt, 0, 0.3), 1 - ramp(lt, d - 0.35, d)) end

-- a key-framed camera: keys = { { u, eye(offset from the beat's rest centre), fov?, roll? } ... }, smooth between keys
local function camAt(keys, u)
  if u <= keys[1][1] then return keys[1] end
  for i = 1, #keys - 1 do
    local a, b = keys[i], keys[i + 1]
    if u < b[1] then
      local t = smoother((u - a[1]) / max(1e-4, b[1] - a[1]))
      return { u, lerp3(a[2], b[2], t), Cam.lerp(a[3] or 42, b[3] or 42, t), Cam.lerp(a[4] or 0, b[4] or 0, t) }
    end
  end
  return keys[#keys]
end

-- cpwreck4: auto-framing (coordinator-seen in wreck3: LATIAS / LATIOS flew partly out of frame, KYOGRE's fins and LUGIA's head
-- cropped at the top). S.mem.bnd[who] = the subject's posed world box from the last drawn frame (CpCredits.measure). The aim
-- leans toward the box centre and the eye backs off along the view line until every corner sits inside the 2.35 letterbox with
-- a margin; the pull rises fast and eases back slowly (no pumping). Frozen once the capture lifts (u past the flash).
M.ASPECT, M.MARGIN = 2.35, 0.86
function M.frame(S, b, live, dt)
  local mem, cam = S.mem, S.cam
  local bnd = mem and mem.bnd
  if not (cam and bnd) then return end
  local x0, y0, z0, x1, y1, z1 = 1e9, 1e9, 1e9, -1e9, -1e9, -1e9
  local n = 0
  for _, s in ipairs(b.subjects) do
    local q = bnd[s.name]
    if q then n = n + 1
      x0, y0, z0, x1, y1, z1 = min(x0, q[1]), min(y0, q[2]), min(z0, q[3]), max(x1, q[4]), max(y1, q[5]), max(z1, q[6]) end
  end
  local fr = mem.frm or { pull = 0, aim = { 0, 0, 0 } }
  mem.frm = fr
  if n > 0 and live then
    local ctr = { (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2 }
    local aimT = Cam.scale(Cam.sub(ctr, cam.at), b.frameAim or 0.4)
    local at = Cam.add(cam.at, aimT)
    local f = Cam.norm(Cam.sub(at, cam.eye))
    local r = Cam.norm(Cam.cross(f, { 0, 1, 0 }))
    local up = Cam.cross(r, f)
    local tv = math.tan(math.rad(cam.fov or 42) / 2) * M.MARGIN
    local th = tv * M.ASPECT
    local need = 0
    for i = 0, 7 do
      local p = Cam.sub({ (i % 2 == 0) and x0 or x1, (i % 4 < 2) and y0 or y1, (i < 4) and z0 or z1 }, cam.eye)
      local z = Cam.dot(p, f)
      local d = max(abs(Cam.dot(p, up)) / tv, abs(Cam.dot(p, r)) / th) - z
      if d > need then need = d end
    end
    need = min(need, b.pullMax or 260) -- cpchase1b: b.pullMax (JIRACHI: its tall model box pulled the eye far back - the dark empty frame at u .46-.54)
    local k = need > fr.pull and min(1, dt * 7) or min(1, dt * 1.2)
    fr.pull = fr.pull + (need - fr.pull) * k
    for i = 1, 3 do fr.aim[i] = fr.aim[i] + (aimT[i] - fr.aim[i]) * min(1, dt * 4) end
  end
  if fr.pull > 0.01 or abs(fr.aim[2]) > 0.01 then
    cam.at = Cam.add(cam.at, fr.aim)
    local f = Cam.norm(Cam.sub(cam.at, cam.eye))
    cam.eye = Cam.sub(cam.eye, Cam.scale(f, fr.pull))
  end
end

-- cpwreck4 (user 2026-12-26: "Add more details to the cutscenes"): per beat extras on top of the fight -
--  * the CAPTORS COMMANDING: two hunter agents (the disc's Cipher agent characters, CpiShots2.CHARS rows 30 / 31 = "npc30" /
--    "npc31", loaded by the opening's player) on the ground at the camera's flanks, facing the legendary, a handheld beacon
--    blinking and a targeting beam on it while the hunters attack (dry-land places only: none on water / under the sea);
--  * the FAINT LANDING: a flyer that falls throws a dust / snow / spray ring where it lands;
--  * ATMOSPHERE: ground fog layers (big soft drifting puffs) and light shafts down the sun line (env.ATMOS[place]); low halves
--    the fog and drops the shafts.
M.AGENTS = { "npc30", "npc31" }
function M.extras(S, b, env, a)
  local PL, mem, ribbons, u, dt, lt = a.PL, S.mem, a.ribbons, a.u, a.dt, a.lt
  local c0, c, H, ground = a.c0, a.c, a.H, a.ground
  local TT = World.TERRAIN[b.place]
  local function gy(x, z) return TT and World.heightAt(TT, x, z) or ground end
  local wet = World.WATER[b.place] or PL.fx == "bubbles"
  if b.agents ~= false and not wet and u < a.tFl + 0.1 then
    local k1 = a.camKeys[1][2]
    local az = math.atan2(k1[1], k1[3])
    local r = min(sqrt(k1[1] ^ 2 + k1[3] ^ 2) * 0.62, a.spread + H * 0.9 + 44)
    for i, who in ipairs(M.AGENTS) do
      local aa = az + (i == 1 and -0.85 or 0.95)
      local x, z = c0[1] + sin(aa) * r, c0[3] + cos(aa) * r
      local p = { x, gy(x, z), z }
      local f = Cam.norm({ c[1] - x, 0, c[3] - z })
      S.actors[#S.actors + 1] = { who = who, pos = p, fwd = f, h = 17, light = { 0.95, 0.95, 1.0 }, rate = 1 }
      local hand = Cam.add(p, { f[1] * 3 + f[3] * (i == 1 and 2.5 or -2.5), 10.5, f[3] * 3 - f[1] * (i == 1 and 2.5 or -2.5) })
      local blink = (sin(lt * 9 + i * 2) > 0.2) and 1 or 0.25
      Gfx.emit(S.pool, { pos = hand, vel = { 0, 0, 0 }, life = 0.06, size = 0.9 * blink, col = { 1.0, 0.25, 0.2, 1 }, add = true })
      for _, w in ipairs(a.CA) do
        if u >= w[1] - 0.04 and u < w[2] then
          local tgt = Cam.add(c, { sin(lt * 3 + i) * H * 0.15, 0, cos(lt * 2.4 + i) * H * 0.15 })
          ribbons[#ribbons + 1] = { pts = { hand, lerp3(hand, tgt, 0.5), tgt }, w = 0.35, col = { 1.0, 0.25, 0.2 }, a = 0.5 + 0.3 * sin(lt * 20) }
        end
      end
    end
  end
  local flyer = false
  for _, s in ipairs(b.subjects) do if s.fly then flyer = true end end
  if flyer and not mem.landed and u > a.tK + 0.01 then
    mem.landed = true
    local REACTK = b.react or "dust"
    M._react(S, REACTK, { c[1], ground, c[3] }, S.low and 60 or 110, 1)
  end
  local AT = env.ATMOS and env.ATMOS[b.place]
  if AT then
    local rate = S.low and 0.5 or 1
    if AT.mist then
      for _ = 1, floor(7 * dt * rate + love.math.random()) do
        local q, rr = rnd(0, 2 * pi), rnd(50, 230)
        local x, z = c0[1] + cos(q) * rr, c0[3] + sin(q) * rr
        Gfx.emit(S.pool, { pos = { x, gy(x, z) + rnd(1, AT.mistH or 10), z }, vel = { rnd(-4, 4) + (AT.drift or 3), rnd(-0.3, 0.6), rnd(-4, 4) }, life = rnd(4, 7), size = rnd(16, 30), grow = 1.6,
          col = { AT.mist[1], AT.mist[2], AT.mist[3], AT.mistA or 0.07 } })
      end
    end
    if AT.shafts and not S.low then
      local sd = Cam.norm((PL.env and PL.env.sunDir) or { 0.3, -0.8, 0.4 })
      for k = 1, (AT.nShafts or 4) do
        local q = k * 2.4 + 0.7
        local g0 = { c0[1] + cos(q) * (40 + k * 26), 0, c0[3] + sin(q) * (40 + k * 26) }
        g0[2] = gy(g0[1], g0[3])
        local top = Cam.sub(g0, Cam.scale(sd, AT.len or 420))
        ribbons[#ribbons + 1] = { pts = { top, lerp3(top, g0, 0.55), g0 }, w = (AT.w or 22) + k * 4, col = AT.shafts, a = (AT.shaftA or 0.05) * (0.7 + 0.3 * sin(lt * 0.7 + k)) }
      end
    end
  end
end

-- ==== elements: the legendary's own attacks =======================================================================
M.ELEM = {
  fire = { kind = "burst", col = { 1.0, 0.5, 0.12 }, col2 = { 1.0, 0.85, 0.3 } }, sacred = { kind = "burst", col = { 1.0, 0.55, 0.2 }, col2 = { 1.0, 0.95, 0.6 } },
  water = { kind = "burst", col = { 0.4, 0.75, 1.0 }, col2 = { 0.85, 0.95, 1.0 } }, leaf = { kind = "burst", col = { 0.4, 1.0, 0.35 }, col2 = { 0.9, 1.0, 0.5 } },
  aero = { kind = "beam", col = { 0.75, 0.9, 1.0 }, w = 4 }, dragon = { kind = "beam", col = { 0.35, 1.0, 0.45 }, w = 4.5 }, ice = { kind = "beam", col = { 0.6, 0.9, 1.0 }, w = 3 },
  hyper = { kind = "beam", col = { 1.0, 0.85, 0.5 }, w = 3.5 }, psychic = { kind = "orbs", col = { 1.0, 0.5, 0.85 } }, star = { kind = "orbs", col = { 1.0, 0.95, 0.55 } },
  psyboost = { kind = "orbs", col = { 1.0, 0.3, 0.9 } }, thunder = { kind = "bolt", col = { 1.0, 0.95, 0.45 } }, quake = { kind = "quake", col = { 1.0, 0.5, 0.15 } },
  rock = { kind = "quake", col = { 0.9, 0.75, 0.5 } },
}
-- p: 0..1 through the attack window; src -> dst; returns the impact strength (0..1, peaks when it lands)
local function elementFx(S, el, p, src, dst, dt, lt, ribbons)
  local E = M.ELEM[el] or M.ELEM.hyper
  local rate = S.low and 0.5 or 1
  local land = ramp(p, 0.45, 0.6) * (1 - ramp(p, 0.85, 1))
  if E.kind == "beam" then
    local on = ramp(p, 0.3, 0.42) * (1 - ramp(p, 0.8, 0.95))
    if on > 0 then
      local wob = { sin(lt * 31) * 1.2, cos(lt * 27) * 1.2, 0 }
      ribbons[#ribbons + 1] = { pts = { src, Cam.add(lerp3(src, dst, 0.5), wob), dst }, w = E.w * (0.8 + 0.4 * sin(lt * 40)), col = E.col, a = on }
      ribbons[#ribbons + 1] = { pts = { src, lerp3(src, dst, 0.5), dst }, w = E.w * 0.35, col = { 1, 1, 1 }, a = on }
    end
    if p < 0.35 then Gfx.emit(S.pool, { pos = Cam.add(src, { rnd(-3, 3), rnd(-3, 3), rnd(-3, 3) }), vel = { rnd(-2, 2), rnd(-2, 2), rnd(-2, 2) }, drag = 3, life = 0.4, size = rnd(0.4, 0.9), col = { E.col[1], E.col[2], E.col[3], 1 }, add = true }) end
  elseif E.kind == "bolt" then
    if p > 0.3 and p < 0.85 and love.math.random() < 0.6 then
      local pts, n = {}, 7
      for i = 0, n do local q = lerp3(src, dst, i / n); if i > 0 and i < n then q = Cam.add(q, { rnd(-5, 5), rnd(-5, 5), rnd(-5, 5) }) end; pts[#pts + 1] = q end
      ribbons[#ribbons + 1] = { pts = pts, w = rnd(1.2, 2.4), col = E.col, a = 1 }
    end
  elseif E.kind == "burst" then
    if p > 0.15 and p < 0.75 then
      for _ = 1, floor(70 * dt * rate + love.math.random()) do
        local q = Cam.add(src, { rnd(-2, 2), rnd(-2, 2), rnd(-2, 2) })
        local v = Cam.scale(Cam.norm(Cam.add(Cam.sub(dst, src), { rnd(-12, 12), rnd(-8, 8), rnd(-12, 12) })), rnd(80, 130))
        Gfx.emit(S.pool, { pos = q, vel = v, drag = 0.6, life = rnd(0.5, 0.8), size = rnd(1.0, 2.4), grow = 1.6, col = { (love.math.random() < 0.5) and E.col[1] or E.col2[1], E.col[2], E.col[3], 0.85 }, add = true })
      end
    end
  elseif E.kind == "orbs" then
    for k = 0, 2 do
      local q = ramp(p, 0.2 + k * 0.08, 0.6 + k * 0.08)
      if q > 0 and q < 1 then
        local pos = Cam.add(lerp3(src, dst, q), { sin(q * 9 + k) * 6 * (1 - q), sin(q * pi) * 10, cos(q * 9 + k) * 6 * (1 - q) })
        Gfx.emit(S.pool, { pos = pos, vel = { 0, 0, 0 }, life = 0.25, size = 2.6, col = { E.col[1], E.col[2], E.col[3], 1 }, add = true })
        Gfx.emit(S.pool, { pos = pos, vel = { rnd(-3, 3), rnd(-3, 3), rnd(-3, 3) }, life = 0.5, size = 0.8, col = { 1, 1, 1, 0.8 }, add = true })
      end
    end
  elseif E.kind == "quake" then
    land = ramp(p, 0.35, 0.5) * (1 - ramp(p, 0.8, 1))
  end
  return land, E
end
-- the impact (sparks + smoke) and the place's reaction (snow bursts, splashes, dust, rocks)
local function impact(S, at, col, n, dt, kind)
  for _ = 1, floor(n * dt * (S.low and 0.5 or 1) + love.math.random()) do
    local a, b = rnd(0, 2 * pi), rnd(-0.3, 1)
    local v = { cos(a) * cos(b) * rnd(20, 50), sin(b) * rnd(20, 50), sin(a) * cos(b) * rnd(20, 50) }
    Gfx.emit(S.pool, { pos = Cam.add(at, { rnd(-2, 2), rnd(-2, 2), rnd(-2, 2) }), vel = v, drag = 2.2, grav = (kind == "rock") and 40 or nil, life = rnd(0.4, 0.9), size = rnd(0.4, 1.2), col = { col[1], col[2], col[3], 1 }, add = kind ~= "rock" })
  end
end
local REACT = { snow = { 0.95, 0.97, 1.0 }, water = { 0.7, 0.85, 1.0 }, dust = { 0.6, 0.5, 0.4 }, ash = { 0.3, 0.28, 0.26 }, leaf = { 0.4, 0.8, 0.3 }, lava = { 1.0, 0.5, 0.1 } }
local function react(S, kind, at, n, dt)
  local col = REACT[kind] or REACT.dust
  for _ = 1, floor(n * dt * (S.low and 0.5 or 1) + love.math.random()) do
    local a = rnd(0, 2 * pi)
    Gfx.emit(S.pool, { pos = { at[1] + cos(a) * rnd(2, 14), at[2] + 0.5, at[3] + sin(a) * rnd(2, 14) }, vel = { cos(a) * rnd(10, 30), rnd(12, 40), sin(a) * rnd(10, 30) }, grav = 30, drag = 0.8,
      life = rnd(0.8, 1.6), size = rnd(1.2, 3.2), grow = 2, col = { col[1], col[2], col[3], (kind == "lava") and 0.9 or 0.45 }, add = kind == "lava" })
    if kind ~= "water" and love.math.random() < (S.low and 0.25 or 0.5) then -- cpwreck4: solid debris chunks arc out and fall (secondary motion)
      local b = rnd(0, 2 * pi)
      local dc = (kind == "lava") and { 0.12, 0.06, 0.05 } or { col[1] * 0.45, col[2] * 0.45, col[3] * 0.45 }
      Gfx.emit(S.pool, { pos = { at[1] + cos(b) * rnd(1, 6), at[2] + 1, at[3] + sin(b) * rnd(1, 6) }, vel = { cos(b) * rnd(14, 40), rnd(24, 60), sin(b) * rnd(14, 40) }, grav = 90, drag = 0.3,
        life = rnd(0.9, 1.5), size = rnd(0.5, 1.3), col = { dc[1], dc[2], dc[3], 1 } })
    end
  end
end
M._react = react -- cpwreck4 (M.extras sits above this local)

-- ==== the builder ===============================================================================================
-- b = { id, place, dur, subjects = { { name, at, face, h?, fly?, ground?, elem, elem2? } }, attack = { style1, style2 },
--   capture = "lattice"|"net"|"tether"|"pod"|"freeze"|"struggle", shadows = { { name, at, face, h } }?, cam = { keys },
--   react = "snow"|"water"|"dust"|"ash"|"leaf"|"lava", drones = n, ship = { x, y, z } (offset) | false, t = { fight, capture, flash } }
function M.build(b, env)
  local PL = env.PLACES[b.place] or {}
  local T = b.t or {}
  local tF, tK, tFl = T.fight or 0.46, T.capture or 0.6, T.flash or 0.86
  local d = b.dur
  local struggle = b.capture == "struggle"
  local LA = b.la or { { 0.06, 0.2, "special" }, { 0.29, 0.37, "attack" } }
  local CA = b.ca or { { 0.17, 0.29 }, { 0.35, 0.455 } }
  local nDr = b.drones or 4
  local SND = env.SOUND or {}
  local cast = {}
  for _, s in ipairs(b.subjects) do cast[#cast + 1] = s end
  for _, s in ipairs(b.shadows or {}) do cast[#cast + 1] = s end
  local function heightOf(s) return s.h or (env.SPECIES[s.name] and env.SPECIES[s.name][2]) or 12 end
  -- the rest centre (cameras key off it)
  local c0, H0 = { 0, 0, 0 }, 0
  for _, s in ipairs(b.subjects) do local h = s.devH or heightOf(s); c0 = Cam.add(c0, { s.at[1], s.at[2] + h * 0.5, s.at[3] }); H0 = max(H0, h) end
  c0 = Cam.scale(c0, 1 / #b.subjects)
  local spread = 0
  for _, s in ipairs(b.subjects) do spread = max(spread, abs(s.at[1] - c0[1]), abs(s.at[3] - c0[3])) end
  local camKeys = b.cam or { { 0, { -70, 20, 90 }, 44 }, { tF, { -40, 26, 66 }, 40 }, { tK, { 30, 18, 70 }, 40 }, { 1, { 50, 34, 90 }, 38 } }
  local shipOff = b.ship
  if shipOff == nil then shipOff = PL.cave and false or { -60, H0 * 2 + 110, -170 } end -- (r1: closer, it filled the birds' frames)
  local droneK = b.droneK or min(1.4, max(0.6, H0 / 28)) -- (r1/r2: one size for all swamped the birds)
  -- the camera's path keeps tall props out of the way (the place is built once, for its one beat)
  local keep = {}
  for _, k in ipairs(camKeys) do
    local e = Cam.add(c0, k[2])
    keep[#keep + 1] = { e[1], e[3], 46 }
    for _, q in ipairs({ 0.35, 0.65 }) do keep[#keep + 1] = { e[1] + (c0[1] - e[1]) * q, e[3] + (c0[3] - e[3]) * q, 26 } end
  end

  local shot = { id = b.id, name = b.name or b.place, dur = d, cast = b.subjects, shadows = b.shadows, attack = b.attack, capture = b.capture, params = b }
  shot.keep = keep -- cpchase1b: CpcChase adds its path's keep-out points before the place is built
  shot.run = function(S, lt, dt)
    local u = lt / d
    local place = env.place(S.sets, b.place, S.low, keep)
    local K = World.kit(S.sets, S.low)
    local mem = S.mem
    local ribbons, draws, glass = {}, {}, {}
    local shake, flash = 0, 0
    local ground = b.groundY or 0
    -- the carrier: slides in over the first fifth, hovers, takes the cargo
    local shipPos
    if shipOff then
      local inT = smoother(ramp(u, 0, 0.22))
      shipPos = Cam.add(c0, Cam.add(shipOff, { -260 * (1 - inT), 40 * (1 - inT) + sin(lt * 0.9) * 2, -200 * (1 - inT) }))
    end
    local lift = ramp(u, tFl + 0.02, 1.0, Cam.easeIn)
    local liftTo = shipPos and Cam.add(shipPos, { 0, -14, 0 }) or Cam.add(c0, { 0, 260, 0 })
    -- the subjects: rest -> (flyers fall while fainting) -> lifted
    local subj = {}
    local c, H = { 0, 0, 0 }, 0
    local cgY = 0 -- cpcanim5
    for i, s in ipairs(b.subjects) do
      local h = heightOf(s)
      local p = { s.at[1], s.at[2], s.at[3] }
      if s.bob and u < tF then p[2] = p[2] + sin(lt * 2.4 + i) * s.bob end
      if s.fly then p[2] = Cam.lerp(p[2], s.ground or ground, ramp(u, tF + 0.04, tK + 0.02, Cam.easeIn)) end
      if struggle and u > 0.68 and u < 0.78 and s.fly then p[2] = p[2] + sin(ramp(u, 0.68, 0.78) * pi) * h * 0.4 end
      local base = Cam.lerp3(p, Cam.add(liftTo, { 0, -h * 0.6, 0 }), lift)
      subj[i] = { s = s, h = h, pos = base }
      local hk = (u > tF) and 0.4 or 0.5
      local dh = s.devH or h -- (r3: JIRACHI's model box is far taller than the body: devices size to devH)
      c = Cam.add(c, { base[1], base[2] + dh * hk, base[3] }); H = max(H, dh)
      cgY = cgY + p[2] + dh * hk -- cpcanim5: the same middle before the climb
    end
    c = Cam.scale(c, 1 / #subj)
    -- drones: a ring round the group (ambush: they burst out of cover); drone 1 is downed by the legendary's first attack
    local amb = b.attack and b.attack[1] == "ambush"
    local dIn = amb and ramp(u, CA[1][1] - 0.03, CA[1][1] + 0.04, Cam.easeOut) or ramp(u, 0.02, 0.24, Cam.easeOut)
    local downT = LA[1][1] + (LA[1][2] - LA[1][1]) * 0.6
    local drones = {}
    for k = 1, nDr do
      local a = k / nDr * 2 * pi + lt * 0.5 + (b.droneSpin or 0)
      local r = Cam.lerp(amb and (H + spread + 40) or 240, H * 0.9 + spread + 28 + (k % 2) * 8, dIn)
      local y = c[2] + H * 0.35 + 10 + sin(lt * 2 + k) * 2 + (amb and (1 - dIn) * -(H + 30) or (1 - dIn) * 110)
      local pos = { c[1] + cos(a) * r, y, c[3] + sin(a) * r }
      if u >= tK and b.capture ~= "lattice" then -- the capture: the drones hold a tighter ring above
        local q = ramp(u, tK, tK + 0.08)
        pos = lerp3(pos, { c[1] + cos(a) * (H * 0.8 + spread + 18), c[2] + H * 0.9 + 8, c[3] + sin(a) * (H * 0.8 + spread + 18) }, q)
        if not M.RIDE5 then pos = Cam.add(pos, Cam.scale(Cam.sub(liftTo, c), lift)) end -- cpcanim5: (c is on its way up already)
      end
      local dn = { pos = pos, a = a, alive = true }
      if k == 1 and u >= downT then -- shot down: it spins, falls, smokes, lies burning
        local q = ramp(u, downT, downT + 0.1, Cam.easeIn)
        local fy = Cam.lerp(y, ground + 2, q)
        dn.pos = { pos[1] + (u - downT) * 30, fy, pos[3] }
        if mem.downAt == nil then mem.downAt = { pos[1], y, pos[3] }; if Fx5.on() then Fx5.emit("explode", "drone", mem.downAt, 0.8) end end -- cptrail5
        dn.pos = { mem.downAt[1] + q * 18, fy, mem.downAt[3] + q * 10 }
        dn.a = a + (u - downT) * 40 * (1 - q)
        dn.alive = false
        if love.math.random() < dt * 30 then Gfx.emit(S.pool, { pos = Cam.add(dn.pos, { 0, 2, 0 }), vel = { rnd(-2, 2), rnd(6, 12), rnd(-2, 2) }, life = 2, size = rnd(2, 4), grow = 3, col = { 0.1, 0.1, 0.1, 0.35 } }) end
        if q >= 1 and love.math.random() < dt * 14 then Gfx.emit(S.pool, { pos = Cam.add(dn.pos, { rnd(-2, 2), 1, rnd(-2, 2) }), vel = { 0, rnd(4, 10), 0 }, life = 0.6, size = rnd(0.6, 1.4), col = { 1, 0.5, 0.1, 1 }, add = true }) end
      end
      drones[k] = dn
    end
    local live = {}
    for _, dn in ipairs(drones) do if dn.alive then live[#live + 1] = dn end end
    local tgt = { c[1], c[2], c[3] }
    local foes = mem.foes or {}; mem.foes = foes -- cpcanim2: whom the legendary watches (CpcAct): the hunters' POKeMON, the live drones, the carrier
    do
      local nF = 0
      for _, sh in ipairs(b.shadows or {}) do nF = nF + 1; foes[nF] = { sh.at[1], sh.at[2] + heightOf(sh) * 0.6, sh.at[3] } end
      for k = 1, min(2, #live) do nF = nF + 1; foes[nF] = live[k].pos end
      if shipPos then nF = nF + 1; foes[nF] = shipPos end
      for i = nF + 1, #foes do foes[i] = nil end
      S.foes = foes
    end
    -- ===== STAGE 1: FIGHT =====
    local hitNow = false
    if u < tF then
      -- the legendary's attacks
      for wi, w in ipairs(LA) do
        local on, p = win(u, w[1], w[2])
        if on then
          for _, sj in ipairs(subj) do
            local s = sj.s
            local el = (wi == 1) and s.elem or (s.elem2 or s.elem)
            local src = { sj.pos[1], sj.pos[2] + sj.h * 0.6, sj.pos[3] }
            local dst
            if wi == 1 then dst = drones[1].pos
            elseif b.shadows and b.shadows[1] then local sh = b.shadows[1]; dst = { sh.at[1], sh.at[2] + heightOf(sh) * 0.5, sh.at[3] }
            elseif shipPos then dst = Cam.add(shipPos, { 0, -8, 0 })
            else dst = (drones[2] or drones[1]).pos end
            local land, E = elementFx(S, el, p, src, dst, dt, lt, ribbons)
            if E.kind == "quake" then -- the ground answers: a shock ring + debris
              mem.quake = mem.quake or {}
              if land > 0 then react(S, b.react or "dust", { sj.pos[1], ground, sj.pos[3] }, 120, dt); shake = max(shake, 2.2 * land) end
              if p > 0.35 then glass[#glass + 1] = { K.ring, scl({ sj.pos[1], ground + 0.6, sj.pos[3] }, 10 + p * 120, 6, 10 + p * 120), 0.7 * (1 - p), 1.2, E.col } end
            elseif land > 0 then
              impact(S, dst, E.col, 90, dt)
              if wi == 2 then react(S, b.react or "dust", { dst[1], ground, dst[3] }, 50, dt) end
              shake = max(shake, 0.8 * land)
            end
            if p > 0.55 and p < 0.62 and not mem["la" .. wi] then mem["la" .. wi] = true; if S.sound and SND.zap then S.sound(SND.zap) end end
          end
        end
      end
      -- the hunters' attacks
      for wi, w in ipairs(CA) do
        local on, p = win(u, w[1], w[2])
        local style = b.attack and b.attack[wi] or "volley"
        if on then
          local hit = ramp(p, 0.72, 0.8) * (1 - ramp(p, 0.95, 1))
          if Fx5.on() then -- cptrail5 / cptrail7 (on: recorder or game player): the attack's sound moments (window start: fire / charge; the cannon's release at 0.62)
            if not mem["f5" .. wi] then mem["f5" .. wi] = true; Fx5.emit("fire", style == "cannon" and "charge" or style, shipPos or tgt, #live) end
            if style == "cannon" and p >= 0.62 and not mem["f5c" .. wi] then mem["f5c" .. wi] = true; Fx5.emit("fire", "cannon", shipPos, 2) end
          end
          if style == "volley" or style == "ambush" then
            for k, dn in ipairs(live) do
              local ph = (p * 6 + k * 0.37) % 1
              if p < 0.85 then
                local from = Cam.add(dn.pos, { 0, -1.6, 0 })
                local q = ph
                local a1, a2 = lerp3(from, tgt, q), lerp3(from, tgt, min(1, q + 0.12))
                ribbons[#ribbons + 1] = { pts = { a1, lerp3(a1, a2, 0.5), a2 }, w = 0.9, col = { 1.0, 0.3, 0.25 }, a = 1 }
                if q > 0.88 then impact(S, tgt, { 1, 0.5, 0.3 }, 20, dt) end
              end
            end
            if style == "ambush" and wi == 1 and p < 0.25 then for _, dn in ipairs(live) do react(S, b.react or "dust", { dn.pos[1], ground, dn.pos[3] }, 60, dt) end end
          elseif style == "shadow" then
            for si, sh in ipairs(b.shadows or {}) do
              local sp = { sh.at[1], sh.at[2] + heightOf(sh) * 0.55, sh.at[3] }
              local q = ramp(p, 0.3 + si * 0.08, 0.75)
              if q > 0 and q < 1 then
                local pos = lerp3(sp, tgt, q)
                for _ = 1, (S.low and 1 or 2) do Gfx.emit(S.pool, { pos = Cam.add(pos, { rnd(-1.5, 1.5), rnd(-1.5, 1.5), rnd(-1.5, 1.5) }), vel = { rnd(-3, 3), rnd(-3, 3), rnd(-3, 3) }, life = 0.45, size = rnd(1.4, 2.6), col = { 0.55, 0.15, 0.75, 0.9 }, add = true }) end
                Gfx.emit(S.pool, { pos = pos, vel = { 0, 0, 0 }, life = 0.2, size = 3.4, col = { 0.08, 0.0, 0.12, 0.8 } })
              end
            end
            if p > 0.7 then impact(S, tgt, { 0.6, 0.2, 0.8 }, 60, dt) end
          elseif style == "nets" then
            for li, L in ipairs(b.launchers or { { -60, 40 }, { 70, 30 } }) do
              local lp = { c0[1] + L[1], ground, c0[3] + L[2] }
              local q = ramp(p, 0.15 + li * 0.08, 0.7, Cam.easeOut)
              if q > 0 and q < 1 then
                local pos = lerp3(Cam.add(lp, { 0, 8, 0 }), tgt, q)
                pos[2] = pos[2] + sin(q * pi) * 30
                local k = 2 + q * (H * 0.4)
                glass[#glass + 1] = { K.net, Cam.mul4(scl(pos, k, k * 0.6, k), rotY(lt * 3 + li, { 0, 0, 0 })), 0.9, 1.0 }
              end
            end
            if p >= 0.7 then -- the nets wrap it: a crackling hemisphere over the head
              local k = H * 0.75 + spread + 4
              glass[#glass + 1] = { K.net, Cam.mul4(scl({ c[1], c[2] - H * 0.4, c[3] }, k, k * 1.1, k), rotY(lt * 0.5, { 0, 0, 0 })), 0.8, 1.0 + 0.6 * sin(lt * 30) }
              if love.math.random() < dt * 30 then impact(S, Cam.add(tgt, { rnd(-H, H) * 0.4, rnd(0, H) * 0.4, rnd(-H, H) * 0.4 }), { 0.5, 1.0, 1.0 }, 30, dt) end
            end
          elseif style == "pulse" and shipPos then
            for k = 0, 2 do
              local q = (p * 2.2 - k * 0.3)
              if q > 0 and q < 1 then
                local pos = lerp3(Cam.add(shipPos, { 0, -12, 0 }), tgt, q)
                local r = 6 + q * (H + 20)
                glass[#glass + 1] = { K.ring, scl(pos, r, r, r), 0.9 * (1 - q * 0.6), 1.4, { 0.6, 0.85, 1.0 } }
              end
            end
            shake = max(shake, 0.6 * p)
            if p > 0.7 then impact(S, tgt, { 0.6, 0.85, 1.0 }, 50, dt); flash = max(flash, 0.12) end
          elseif style == "cannon" and shipPos then
            local nose = Cam.add(shipPos, { 0, -5, -64 * (b.shipScale or 1.55) / 1.2 }) -- cpworld1: the nose moves out with the bigger carrier
            local charge = ramp(p, 0, 0.6)
            if p < 0.62 then
              for _ = 1, (S.low and 1 or 3) do local a = rnd(0, 2 * pi); Gfx.emit(S.pool, { pos = Cam.add(nose, { cos(a) * 14, rnd(-8, 8), sin(a) * 14 }), vel = { -cos(a) * 26, 0, -sin(a) * 26 }, life = 0.5, size = 0.8, col = { 0.5, 0.95, 1.0, 1 }, add = true }) end
              Gfx.emit(S.pool, { pos = nose, vel = { 0, 0, 0 }, life = 0.08, size = 2 + charge * 8, col = { 0.6, 1.0, 1.0, 1 }, add = true })
            elseif p < 0.92 then
              ribbons[#ribbons + 1] = { pts = { nose, lerp3(nose, tgt, 0.5), tgt }, w = 7 + 3 * sin(lt * 50), col = { 0.5, 0.95, 1.0 }, a = 1 }
              ribbons[#ribbons + 1] = { pts = { nose, lerp3(nose, tgt, 0.5), tgt }, w = 2.4, col = { 1, 1, 1 }, a = 1 }
              impact(S, tgt, { 0.6, 1.0, 1.0 }, 160, dt); react(S, b.react or "dust", { tgt[1], ground, tgt[3] }, 80, dt)
              shake = max(shake, 2.4); flash = max(flash, 0.25 * (1 - ramp(p, 0.62, 0.8)))
            end
          end
          if hit > 0 then hitNow = true; shake = max(shake, 1.2 * hit) end
          if p > 0.74 and not mem["ca" .. wi] then mem["ca" .. wi] = true; if Fx5.on() then Fx5.emit("impact", style, tgt, style == "cannon" and 2 or 1) end; if S.sound and SND.zap then S.sound(SND.zap) end end -- cptrail5: impact event
        end
      end
    end
    -- ===== the actors =====
    S.actors = {}
    local caught = (u >= tK) and ramp(u, tK, tFl, smoother) or 0
    for i, sj in ipairs(subj) do
      local s = sj.s
      local spec = { who = s.name, pos = sj.pos, fwd = fwdOf(s.face or 0), h = sj.h, light = { 1.1, 1.1, 1.1 }, rate = 1, measure = true } -- cpwreck4: measure (CpCredits posed box -> framing)
      spec.ground = M.GROUND ~= false -- cpwreck6 (M.GROUND = false: the old bind-box placement, for before/after sheets) (the user: "Raikou looks like he's floating"; CPLUS-INTRO-11's CpiGround): pos = this pose's lowest skinned vertex, not the bind box
      if s.turn then spec.fwd = fwdOf((s.face or 0) + s.turn * smoother(ramp(u, 0.04, 0.3))) end
      local role, once
      if u < tF then
        for lw, w in ipairs(LA) do if u >= w[1] and u < w[2] then role, once = w[3], true
          if not mem["r7" .. i .. "_" .. lw] then mem["r7" .. i .. "_" .. lw] = true; if Fx5.on() then Fx5.emit(w[3] == "special" and "special" or "roar", s.name, sj.pos, (sj.h or 12) / 12) end end end end -- cptrail7: the legendary's attack (roar) / special move (psychic burst)
        for _, w in ipairs(CA) do local h0 = w[1] + (w[2] - w[1]) * 0.74; if u >= h0 and u < h0 + 0.06 then role, once = "damage", true end end
      elseif struggle then
        if u < 0.7 then role = "damage"; spec.hold = 0.45
        elseif u < 0.77 then role, once = "special", true
        elseif not M.FAINT5 and u < 0.8 then role, once = "damage", true
        elseif M.FAINT5 then role = "faint"; spec.hold = faintPhase(s.name, ramp(u, 0.77, math.min(0.77 + M.FAINT_SECS / d, M.FAINT_END))) -- cptrail5: over (and held) before the flash / the cut
        else role = "faint"; spec.hold = faintPhase(s.name, ramp(u, 0.8, 0.8 + 1.3 / d)) end
      else
        -- the faint is driven by phase (hold), never past the species' cap: some faints roll onto the side late (FAINT_CAP)
        local fe = tF + 0.05 + (M.FAINT5 and M.FAINT_SECS or 1.3) / d
        if M.FAINT5 then fe = math.min(fe, tFl - 0.04) end -- cptrail5: the faint is over before the capture flash
        if u < tF + 0.05 then role, once = "damage", true else role = M.FAINT_ROLE[s.name] or "faint"; spec.hold = faintPhase(s.name, ramp(u, tF + 0.05, fe)) end
      end
      pose(spec, role, once)
      if role == "faint" and (spec.hold or 0) >= 0.55 and not mem["ft7" .. i] then mem["ft7" .. i] = true; if Fx5.on() then Fx5.emit("faint", s.name, sj.pos, (sj.h or 12) / 12) end end -- cptrail7: the body hits the ground
      if b.capture == "freeze" and u > tK then local f = ramp(u, tK, tFl); spec.light = { 1.1 - 0.5 * f, 1.1 - 0.2 * f, 1.1 + 0.4 * f }; spec.rate = 1 - f end
      if u > tFl then spec.rate = 0.05 end
      S.actors[#S.actors + 1] = spec
      local planar = place.world and place.world.refl and require("src.colosseum.plus.intro.CpcGfx4").planarOn(S.low) -- cpworld5: the planar mirror draws it
      if PL.mirror and spec.pos[2] > -1 and not planar then -- the water's reflection: the same pose upside down under the surface, dimmed
        S.actors[#S.actors + 1] = { who = s.name, pos = { spec.pos[1], -spec.pos[2], spec.pos[3] }, fwd = spec.fwd, up = { 0, -1, 0 }, h = sj.h, light = { 0.35, 0.45, 0.6 }, clip = spec.clip, once = spec.once, hold = spec.hold, rate = spec.rate,
          ground = true, reflection = true } -- cpwreck6: grounded like the body above it (no contact shadow for the reflection)
      end
    end
    for si, sh in ipairs(b.shadows or {}) do -- the hunters' Shadow Pokemon (dark violet light, a black-violet aura)
      local spec = { who = sh.name, pos = { sh.at[1], sh.at[2], sh.at[3] }, fwd = fwdOf(sh.face or 0), h = heightOf(sh), light = { 0.55, 0.35, 0.8 }, rate = 1, ground = true, foes = { tgt } } -- cpwreck6: ground; cpcanim2: its eyes on the legendary
      if u < tF then
        for wi, w in ipairs(CA) do if (b.attack and b.attack[wi]) == "shadow" and u >= w[1] and u < w[2] then pose(spec, (si % 2 == 1) and "special" or "attack", true) end end
        local w2 = LA[2]
        if si == 1 and u >= w2[1] + (w2[2] - w2[1]) * 0.55 and u < w2[2] + 0.05 then pose(spec, "damage", true) end
      end
      if WalkIn and WalkIn.active(sh.name) then -- cpgait3: it ARRIVES (comes in along its facing, brakes onto its mark, settles into the idle)
        local TTw = World.TERRAIN[b.place]
        local okW, eW = pcall(WalkIn.apply, spec, sh.name, spec.h, lt, d, mem, "walkIn" .. si, TTw and function(x, z) return World.heightAt(TTw, x, z) end or nil)
        if not okW then M.err = tostring(eW) end
      end
      S.actors[#S.actors + 1] = spec
      if love.math.random() < dt * (S.low and 10 or 22) then Gfx.emit(S.pool, { pos = { spec.pos[1] + rnd(-4, 4), spec.pos[2] + rnd(0, spec.h), spec.pos[3] + rnd(-4, 4) }, vel = { 0, rnd(4, 9), 0 }, life = 0.9, size = rnd(1, 2), grow = 1.5, col = { 0.4, 0.1, 0.55, 0.7 }, add = true }) end -- cpgait3: the aura follows the walk-in (was sh.at)
    end
    if hitNow then impact(S, tgt, { 1, 0.8, 0.5 }, 40, dt) end
    -- cpwreck5: the live-action-anime layer (CpcAnime: hit-stop / slow motion, body motion over the clips, agents keyed by hand)
    local An = package.loaded["src.colosseum.plus.intro.CpcAnime"] or select(2, pcall(require, "src.colosseum.plus.intro.CpcAnime"))
    local anSt = type(An) == "table" and An.style(b.id) or nil
    local anCtx = anSt and { u = u, lt = lt, dt = dt, d = d, tF = tF, tK = tK, tFl = tFl, LA = LA, CA = CA, c = c, H = H, ground = ground, ribbons = ribbons, Gfx = Gfx } or nil
    if anSt then pcall(An.time, S, anCtx, anSt); local okA, eA = pcall(An.actors, S, anCtx, anSt); if not okA then M.err = tostring(eA) end end -- cpwreck5
    -- ===== STAGE 3: CAPTURE =====
    local cap = b.capture or "lattice"
    local liftV = Cam.scale(Cam.sub(liftTo, c), lift)
    local liftCam = liftV -- cpcanim5: the camera keeps its own rise
    if M.RIDE5 then -- cpcanim5: c goes up with the body; the climb was added a second time, so every device left its catch behind
      liftV = { 0, 0, 0 }
      if cap == "freeze" then liftV[2] = c[2] - cgY / #subj end -- (its ice stands on the ground's height, not on c)
      local up5 = cap == "pod" and M.POD_FLOAT[subj[1].s.name]
      local sp5 = S.actors[1]
      if up5 and sp5 then local q5 = smoother(ramp(u, tFl - 0.05, tFl + 0.05)); sp5.pos = { sp5.pos[1], sp5.pos[2] + up5 * q5, sp5.pos[3] } end -- (it floats up to the middle of its pod)
    end
    local cc = Cam.add({ c[1], c[2] - H * 0.15, c[3] }, { 0, 0, 0 })
    local R0 = H * 0.75 + spread + 6
    local liftC, stack = M.RIDE5 and { 0, 0, 0 } or liftV, R0 * 0.55 -- cpcanim5
    local wd = (cap == "tether" or (cap == "net" and M.RIDE5)) --[[ cpcanim5: + net ]] and M.WIDE11 ~= false and M.WIDE[subj[1].s.name] and M.wide11(S, subj[1].s.name, S.actors[1], u, tF, lift) -- cpcmod3: RAYQUAZA fell beside its rings
    if wd then cc, R0, liftC, stack = wd.at, wd.r, { 0, 0, 0 }, wd.hh end
    if u >= tK then
      local p = ramp(u, tK, tFl)
      if not mem.cap7 then mem.cap7 = true; if Fx5.on() then Fx5.emit("capture", cap, cc, H / 12) end end -- cptrail7: the capture device closes in
      if cap == "lattice" or cap == "struggle" then
        local first = (cap == "struggle") and u < 0.72
        local rad = Cam.lerp(H * 3 + 60, R0, smoother(cap == "struggle" and ramp(u, tK, 0.68) or p))
        if cap == "struggle" and u >= 0.72 then rad = Cam.lerp(H * 2.2 + 30, R0 * 1.02, smoother(ramp(u, 0.76, 0.83))) end
        local show = (cap == "struggle" and u >= 0.72 and u < 0.76) and 0 or 1
        if show > 0 and env.lattice then
          glass[#glass + 1] = { env.lattice(S.sets, S.low), Cam.mul4(scl(cc, rad, rad, rad), rotY(lt * (1.6 - p), { 0, 0, 0 })), 0.4 + 0.5 * p, 1.2 + 0.6 * sin(lt * 9),
            (cap == "struggle" and u >= 0.72) and { 1.0, 0.8, 0.35 } or nil }
        end
        if cap == "struggle" and u >= 0.7 and u < 0.74 then -- it breaks: the first lattice bursts into shards
          if not mem.burst then mem.burst = true; if S.sound and SND.clank then S.sound(SND.clank) end; if Fx5.on() then Fx5.emit("burst", cap, cc, H / 12) end end -- cptrail7: + the shards
          flash = max(flash, 0.5 * (1 - ramp(u, 0.7, 0.74))); shake = max(shake, 2.6)
          for _ = 1, floor(260 * dt + 1) do local a, e = rnd(0, 2 * pi), rnd(-1, 1); local dv = { cos(a) * sqrt(1 - e * e), e, sin(a) * sqrt(1 - e * e) }
            Gfx.emit(S.pool, { pos = Cam.add(cc, Cam.scale(dv, R0)), vel = Cam.scale(dv, rnd(40, 90)), drag = 1.5, grav = 30, life = rnd(0.6, 1.2), size = rnd(0.5, 1.1), col = { 0.5, 1.0, 1.0, 1 }, add = true }) end
        end
        if first and u > 0.62 and love.math.random() < dt * 20 then impact(S, Cam.add(cc, { rnd(-R0, R0), rnd(-R0, R0), rnd(-R0, R0) }), { 0.6, 1, 1 }, 30, dt) end
      elseif cap == "net" then
        local drop = smoother(ramp(u, tK, tFl - 0.06))
        local Rn = wd and min(R0, H * 1.25 + 10) or R0 -- cpcanim5: round the body where it lies
        local k = Cam.lerp(Rn * 2.6, Rn * 1.05, drop)
        local nx, nz, ny = c[1], c[3], c[2] - H * 0.55
        if wd then nx, nz, ny = cc[1], cc[3], cc[2] - stack * 1.25 end -- cpcanim5
        local pos = Cam.add({ nx, Cam.lerp(c[2] + H * 2.2, ny, drop), nz }, liftV) -- cpcanim5
        glass[#glass + 1] = { K.net, Cam.mul4(scl(pos, k, k * 1.25, k), rotY(lt * 0.4, { 0, 0, 0 })), 0.9, 1.1 + 0.5 * sin(lt * 14) }
        for _, dn in ipairs(live) do ribbons[#ribbons + 1] = { pts = { Cam.add(dn.pos, { 0, -3, 0 }), lerp3(dn.pos, Cam.add(pos, { 0, k, 0 }), 0.5), Cam.add(pos, { 0, k * 1.2, 0 }) }, w = 0.5, col = { 0.5, 1, 1 }, a = 0.9 } end
      elseif cap == "tether" then
        local on = ramp(u, tK, tK + 0.06)
        local anchors = {}
        for _, dn in ipairs(live) do anchors[#anchors + 1] = Cam.add(dn.pos, { 0, -3, 0 }) end
        if shipPos then anchors[#anchors + 1] = Cam.add(shipPos, { 0, -12, 0 }) end
        for ai, ap in ipairs(anchors) do
          local tp = Cam.add(cc, Cam.add({ sin(ai * 2.1) * R0 * 0.4, 0, cos(ai * 2.1) * R0 * 0.4 }, liftC)) -- cpcmod3 (was liftV)
          ribbons[#ribbons + 1] = { pts = { ap, Cam.add(lerp3(ap, tp, 0.5), { sin(lt * 20 + ai) * 1.5, 0, 0 }), tp }, w = 1.4 + 0.5 * sin(lt * 25 + ai), col = { 0.45, 1.0, 1.0 }, a = on }
        end
        local rr = R0 * 1.1
        for k = 0, 2 do glass[#glass + 1] = { K.ring, Cam.mul4(scl(Cam.add(cc, Cam.add({ 0, (k - 1) * stack, 0 }, liftC)), --[[ cpcmod3: stack, liftC ]] rr * (1 - abs(k - 1) * 0.25), rr, rr * (1 - abs(k - 1) * 0.25)), rotY(lt * (k + 1), { 0, 0, 0 })), 0.9 * ramp(u, tK + 0.04 * k, tK + 0.1 + 0.04 * k), 1.4 } end
      elseif cap == "pod" then
        local R = R0 * 1.12
        local close = smoother(ramp(u, tK, tFl - 0.04))
        local base = Cam.add(cc, liftV)
        local top = Cam.add(base, { 0, Cam.lerp(H * 2.6 + 40, 0, close), 0 })
        local bot = Cam.add(base, { 0, Cam.lerp(-R * 1.4, 0, close), 0 })
        local a = (0.55 + 0.25 * close) * (M.RIDE5 and M.POD_CLEAR[subj[1].s.name] or 1) -- cpcanim5
        glass[#glass + 1] = { K.pod.top, scl(top, R, R, R), a, 0.4 }
        glass[#glass + 1] = { K.pod.bottom, scl(bot, R, R, R), a, 0.4 }
        draws[#draws + 1] = { K.pod.topMetal, scl(top, R, R, R) }
        draws[#draws + 1] = { K.pod.botMetal, scl(bot, R, R, R) }
        draws[#draws + 1] = { K.pod.lamps, scl(base, R, R, R), 1, 0.6 + 0.4 * sin(lt * 12) }
        if shipPos and close < 1 then ribbons[#ribbons + 1] = { pts = { Cam.add(shipPos, { 0, -12, 0 }), lerp3(shipPos, top, 0.5), top }, w = R * 0.5, col = { 0.55, 0.9, 1.0 }, a = 0.18 } end
      elseif cap == "freeze" then
        local grow = smoother(ramp(u, tK, tFl - 0.04))
        local gr = { c[1], ground + 0.5, c[3] }
        glass[#glass + 1] = { K.ring, scl(Cam.add(gr, liftV), Cam.lerp(4, R0 * 1.6, ramp(u, tK, tK + 0.08)), 6, Cam.lerp(4, R0 * 1.6, ramp(u, tK, tK + 0.08))), 0.9, 1.5, { 0.6, 0.9, 1.0 } }
        local n = S.low and 9 or 16
        for k = 1, n do
          local a = k / n * 2 * pi + k * 0.7
          local rr = R0 * (0.75 + 0.35 * ((k * 37) % 7) / 7)
          local hh = (H * 0.7 + 8) * grow * (0.6 + 0.6 * ((k * 13) % 5) / 5)
          local m = Cam.mul4(scl(Cam.add({ c[1] + cos(a) * rr, ground - 1, c[3] + sin(a) * rr }, liftV), hh * 0.5, hh, hh * 0.5), rotY(a, { 0, 0, 0 }))
          glass[#glass + 1] = { K.crystal, m, 0.85, 0.5 }
        end
        if love.math.random() < dt * 50 then Gfx.emit(S.pool, { pos = Cam.add(cc, { rnd(-R0, R0), rnd(-R0, R0) * 0.8, rnd(-R0, R0) }), vel = { 0, rnd(-2, 2), 0 }, life = 1.2, size = rnd(0.3, 0.8), col = { 0.85, 0.95, 1.0, 1 }, add = true }) end
        ribbons[#ribbons + 1] = { pts = { Cam.add(gr, liftV), Cam.add(cc, liftC), Cam.add(cc, Cam.add(liftC, { 0, H * 2 + 40, 0 })) } --[[ cpcanim5: liftC ]], w = R0 * 1.4, col = { 0.6, 0.9, 1.0 }, a = 0.16 * grow }
      end
      if u > tFl - 0.02 and not mem.flashed then mem.flashed = true; if S.sound and SND.clank then S.sound(SND.clank) end; if Fx5.on() then Fx5.emit("lock", cap, cc, 1) end end -- cptrail7: + the lock sting
      if u > tFl and not mem.lift7 then mem.lift7 = true; if Fx5.on() then Fx5.emit("lift", cap, cc, 1) end end -- cptrail7: the winch column
      flash = max(flash, max(0, 1 - abs(u - tFl) * d * 4) * 0.8)
      shake = max(shake, max(0, 1 - abs(u - tFl) * d * 3) * 1.2)
      if u > tFl then -- the winch column up into the carrier / the shaft
        ribbons[#ribbons + 1] = { pts = { Cam.add(cc, liftC), lerp3(Cam.add(cc, liftC), liftTo, 0.5), liftTo }, --[[ cpcmod3: liftC ]] w = R0 * 0.8 + 4, col = { 0.55, 0.9, 1.0 }, a = 0.22 * ramp(u, tFl, tFl + 0.04) }
      end
    end
    -- ===== camera, sky, light, grade, card =====
    local ck = camAt(camKeys, u)
    local at = Cam.lerp3(c, Cam.add(c0, { 0, (b.atY or 0), 0 }), b.atHold or 0.35)
    at = Cam.add(at, Cam.scale(liftCam, 0.6)) -- cpcanim5 (was liftV)
    if b.aim then at = Cam.add(at, b.aim) end -- (r3: a hovering idle draws the body well above its origin)
    S.cam = { eye = Cam.add(c0, ck[2]), at = at, fov = ck[3], roll = ck[4] }
    if anSt then local okC, eC = pcall(An.camera, S, anCtx, anSt); if not okC then M.err = tostring(eC) end end -- cpwreck5: cuts / whip / crash zoom, before the framing guard
    M.frame(S, b, u < tFl + 0.01, dt) -- cpwreck4: keep the legendary whole in the letterbox (pull back / re-aim on big clip motion)
    for _, dn in ipairs(drones) do -- (r2: a drone sweeping past the lens filled the frame) keep them off the camera
      local dv = Cam.sub(dn.pos, S.cam.eye)
      local dd = sqrt(dv[1] ^ 2 + dv[2] ^ 2 + dv[3] ^ 2)
      local minD = 64 * droneK
      if dd < minD and dn.alive then dn.pos = Cam.add(S.cam.eye, Cam.scale(dv, minD / max(dd, 1e-3))) end
    end
    for k, dn in ipairs(drones) do -- cpworld2: the detailed drone's heading (nose on the target), bank into the orbit, fx + searchlights
      local to = { c[1] - dn.pos[1], 0, c[3] - dn.pos[3] }
      local tl = sqrt(to[1] ^ 2 + to[3] ^ 2)
      if tl > 1e-3 then to = { to[1] / tl, 0, to[3] / tl } else to = { 0, 0, 1 } end
      if dn.alive then
        dn.fwd = to
        local tg = { -sin(dn.a), 0, cos(dn.a) }
        dn.bank = { tg[1] * 0.14 + to[1] * 0.07, 0, tg[3] * 0.14 + to[3] * 0.07 }
      else
        dn.fwd = { cos(dn.a), 0, sin(dn.a) }; dn.bank = { cos(dn.a * 0.7) * 0.25, 0, sin(dn.a * 0.7) * 0.25 }
      end
      dn.k, dn.t, dn.seed = droneK, lt, k * 1.7
      local beamOn = u < tF and k <= 2 and (u > (CA[1][1] or 0.17) - 0.04)
      if beamOn and dn.alive and not mem["bm7" .. k] then mem["bm7" .. k] = true; if Fx5.on() then Fx5.emit("beam", "drone", dn.pos, 1) end end -- cptrail7: the scan beams switch on
      M.droneFx(S, dn, dt, beamOn and tgt or nil, 0.08 * ramp(u, (CA[1][1] or 0.17) - 0.04, (CA[1][1] or 0.17)))
    end
    S.sky = {}
    for k, v in pairs(PL.sky or {}) do S.sky[k] = v end
    S.sky.sunDir = PL.env and PL.env.sunDir
    local envT = {}
    for k, v in pairs(PL.env or {}) do envT[k] = v end
    envT.points = { { { c[1], c[2] + H, c[3] }, Cam.scale({ 0.3, 0.9, 1.0 }, 2.0 * caught) }, { { c0[1], ground + 2, c0[3] }, Cam.scale(PL.glow or { 1, 1, 1 }, 1.4) } }
    S.env = envT
    envT.reflY = ground -- cpworld5: the planar mirror's plane on ice / rock stages = the floor the subject stands on (CpcGfx4.reflect)
    if PL.storm and love.math.random() < dt * 0.8 then
      mem.bolt = 0.16
      local a, r = rnd(0, 2 * pi), rnd(140, 420)
      local bx, bz = c0[1] + cos(a) * r, c0[3] + sin(a) * r
      local TT = World.TERRAIN[b.place]
      mem.boltAt = { bx, TT and World.heightAt(TT, bx, bz) or ground, bz }
      if Fx5.on() then Fx5.emit("thunder", "storm", mem.boltAt, 1) end -- cptrail7
    end
    if mem.bolt then
      mem.bolt = mem.bolt - dt; flash = max(flash, mem.bolt > 0 and 0.3 or 0)
      if mem.boltAt and mem.bolt > 0 then -- the storm's own strike on the far ridge
        local pts, top = {}, Cam.add(mem.boltAt, { rnd(-40, 40), 420, rnd(-40, 40) })
        for i = 0, 8 do local q = lerp3(top, mem.boltAt, i / 8); if i > 0 and i < 8 then q = Cam.add(q, { rnd(-14, 14), 0, rnd(-14, 14) }) end; pts[#pts + 1] = q end
        ribbons[#ribbons + 1] = { pts = pts, w = 2.6, col = { 0.85, 0.9, 1.0 }, a = 1 }
      end
      if mem.bolt <= 0 then mem.bolt = nil end
    end
    S.shake = shake
    local g = PL.grade or {}
    S.grade = { bloom = g.bloom or 0.75, thresh = g.thresh or 0.72, lift = g.lift, gain = g.gain, sat = g.sat, vig = 0.5, grain = 0.03, flash = flash, fade = b.chased and ramp(lt, d - 0.35, d) or fadeIO(lt, d) } -- cpchase1b: chased = hard cut in from its chase (no fade-in)
    -- the card reads during the fight (with its backing plate), gone before any capture device closes
    S.card = { lines = { PL.card or "" }, sub = PL.sub, a = (b.chased and 0 or 1) * ramp(u, 0.03, 0.1) * (1 - ramp(u, 0.36, 0.43)), low = true, small = true, plate = true } -- cpchase1b: the card read on the chase
    if env.placeFx then env.placeFx(S, PL, dt, c, H) end
    local okX, eX = pcall(M.extras, S, b, env, { PL = PL, ribbons = ribbons, u = u, dt = dt, lt = lt, c0 = c0, c = c, H = H, ground = ground, tK = tK, tFl = tFl, CA = CA, camKeys = camKeys, spread = spread }) -- cpwreck4
    if not okX then M.err = tostring(eX) end
    if anSt then pcall(An.accents, S, anCtx, anSt) end -- cpwreck5: speed lines / flash / inverted frame (CpCredits draws S.anime) + handheld shake
    S.ribbons = ribbons
    S.set = function(R)
      if place.ground then R:lit(place.ground, nil); if place.glow then R:lit(place.glow, nil, 1, 0.8 + 0.2 * sin(lt * 3)) end end
      if place.world then
        require("src.colosseum.plus.intro.CpcGfx4").draw(R, S, place.world.ground) -- cpworld4: the reflective montage shader
        if place.world.glow then R:lit(place.world.glow, nil, 1, 0.85 + 0.15 * sin(lt * 2.2)) end
        if World.drawInst then pcall(World.drawInst, R, place.world, lt) end -- cpworld2: the nature kit's swaying trees
      end
      pcall(M.contactShadows, R, S.actors, ground) -- cpwreck6: soft contact shadows under the grounded bodies
      for _, dn in ipairs(drones) do -- cpworld2: CpiCraft's detailed drone (M.drawDrone falls back to the CpcWorld one)
        if M.craftOn() and dn.fwd then M.drawDrone(R, S, K, dn)
        elseif K.drone then
          local m = rotY(-dn.a + pi / 2, dn.pos, droneK)
          R:lit(K.drone.body, m, 1, nil, (not dn.alive) and { 0.35, 0.3, 0.3 } or nil)
          if dn.alive then R:lit(K.drone.glow, m, 1, 0.75 + 0.25 * sin(lt * 13 + dn.a)) end
        end
      end
      if shipPos and K.ship then
        local m = rotY(0.3 + sin(lt * 0.4) * 0.05, shipPos, b.shipScale or 1.55) -- cpworld1: 1.2 read as a speck in the wide shots
        R:lit(K.ship.hull, m); R:lit(K.ship.trim, m); R:lit(K.ship.glow, m, 1, 0.85 + 0.15 * sin(lt * 5))
      end
      for li, L in ipairs((b.attack and (b.attack[1] == "nets" or b.attack[2] == "nets")) and (b.launchers or { { -60, 40 }, { 70, 30 } }) or {}) do
        local lp = { c0[1] + L[1], ground, c0[3] + L[2] }
        local m = rotY(math.atan2(lp[1] - c0[1], lp[3] - c0[3]), lp, 1.6)
        if K.launcher then R:lit(K.launcher.body, m); R:lit(K.launcher.glow, m, 1, 0.9) end
      end
      for _, dw in ipairs(draws) do R:lit(dw[1], dw[2], 1, dw[4]) end
    end
    S.glass = function(R)
      if place.world and (place.world.pool or place.world.fall) then local G4 = require("src.colosseum.plus.intro.CpcGfx4") -- cpworld4: the grove waterfall
        G4.draw(R, S, place.world.pool, nil, 0.82, nil, { water = true }); G4.draw(R, S, place.world.fall, nil, 0.9, nil, { fall = true }) end
      if place.world and place.world.water then
        require("src.colosseum.plus.intro.CpcGfx4").draw(R, S, place.world.water, nil, place.world.waterA or 0.8, nil, { water = true }) -- cpworld4: rippled, reflective water
        R:lit(place.world.glint, { 1, 0, 0, sin(lt * 0.3) * 30, 0, 1, 0, 0, 0, 0, 1, cos(lt * 0.23) * 20, 0, 0, 0, 1 }, 0.5 + 0.3 * sin(lt * 1.7), 1)
      end
      for _, gw in ipairs(glass) do if gw[1] then R:lit(gw[1], gw[2], gw[3], gw[4], gw[5]) end end
    end
  end
  return shot
end

return M
