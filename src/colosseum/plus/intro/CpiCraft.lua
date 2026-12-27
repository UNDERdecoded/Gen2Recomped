-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS (cpintro12): THE HUNTER CRAFT. The user (2026-12-26): "The ships chasing are still very primitive
-- polish the models add more details". One shared set of ORIGINAL pursuit vehicles for the opening's beast chases
-- (CpiChase) and the post-credits montage's chases (CpcChase may switch to it): Blender-script models
-- (tools/colosseum_plus/assets/make_library_models_cpintro12.py -> data/models/lib_craft_*_cpi12.glb, library_cpintro12.lua)
-- in a Cipher-style black / red livery with the hunters' red-eye mark, emissive engines / lamps / nav lights, spinning
-- rotors and propellers, and per-kind effects (exhaust + heat shimmer, downwash, boat wake + spray, sub bubbles).
-- API (model space: +z forward, +y up, the CpiChase convention; sizes = the old code-built vehicles):
--   CpiCraft.KINDS                      "bike", "gunship", "boat", "sub", "drone", "swarm" (= the drone's LOD)
--   CpiCraft.USE                        false -> CpiChase draws its old code-built vehicles (the switch back)
--   CpiCraft.get(S, kind)               -> the craft's meshes { body = {mesh...}, glow, rotor }, built once per play into
--                                          S.sets.craft (the .glb files parse once per process, CpiGlb); nil if missing
--   CpiCraft.draw(R, S, kind, pose, o)  draw it: pose = { pos, fwd, up, k = scale }; o = { t = clock (rotor spin),
--                                          glow = 0..1 lights, tint = {r,g,b} (scorched), spin = rotor rate scale,
--                                          lod = true (drone: the swarm mesh), blink = true (nav lights blink) };
--                                          returns false when the meshes are missing (callers fall back)
--   CpiCraft.fx(S, kind, pose, dt, o)   its particles for this frame (exhaust / shimmer / downwash / wake / spray /
--                                          bubbles); o = { speed = u/s, water = y of the water (boat / sub), dead = true
--                                          (smoke only), rate = scale }; the low preset emits about half
--   CpiCraft.point(pose, p)             a model-space point -> world (muzzles, searchlights)
--   CpiCraft.MUZZLE[kind]               model-space muzzle / lamp points ({ x, y, z }) for shots and searchlight cones
--   CpiCraft.beam(S, kind, pose, target, o)   cpintro13: a searchlight cone (soft additive puffs + a lens flare) from
--                                          MUZZLE[kind].lamp to a world point, once a frame; o = { a, spread, n, col }
--                                          cpintro14 (add-only): o.r0 = radius at the lens, o.core = alpha of a hot
--                                          narrow core down the first 60%, o.pool = radius of the lit pool at the target
-- cpintro15 (add-only; USER 2026-12-26: "A close-up of each vehicle in its chase and an enemy driving it"): THE CREW. The
-- bike's rider, the gunship's pilot + gunner and the boat's pilot + gunner are posable parts (lib_crew_*_cpi15: seated
-- legs, torso with the left arm on the controls, helmet + red visor glow, the right arm) drawn inside the craft at M.CREW
-- with a small rig (torso pitch / roll / yaw, head look / up, the right arm aimed: steer, trigger, point, fist) and an idle
-- steering motion from o.t; the gunship canopy and the boat windscreen are translucent glass parts drawn after them.
--   draw o.crew = false                 no crew (default on: M.CREW_ON)
--   draw o.crew = { lean, pitch, look, up, point, trigger, fist, jolt, [i] = { same, for crew i } }   pose overrides (rad /
--                                          0..1 blends; lean = roll into the turn, look = head yaw, up = head pitch,
--                                          jolt = a shout's head snap)
--   draw o.glass = alpha                the glass alpha (M.GLASS_A); a player with R.craftGlass = {} gets the glass queued
--                                          there and draws it after the actors (CpIntro), else it draws at once
--   CpiCraft.crewPoint(pose, kind, i, part)   world point of crew i's "head" / "hips" (close-up framing, face lights)
-- Original code. -- cpintro12

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Glb = require("src.colosseum.plus.intro.CpiGlb")
local M = {}
local sin, cos, pi, min, max = math.sin, math.cos, math.pi, math.min, math.max

M.USE = true
M.KINDS = { "bike", "gunship", "boat", "sub", "drone", "swarm" }
M.stats = { built = 0, missing = 0, drawn = 0 }
-- the files per kind (body parts + glow) and the spinning parts (file, model-space hubs, axis, rev/s)
M.PARTS = {
  -- cpintro13: detail pass 2 made the bodies bigger -> more parts (bike c/d, gunship d/e/f, boat c, sub b/c, drone c)
  bike = { body = { "lib_craft_bike_cpi12", "lib_craft_bike_b_cpi12", "lib_craft_bike_c_cpi12" }, glow = "lib_craft_bike_glow_cpi12" }, -- cpintro15: 3 parts (the rider is a crew part)
  gunship = { body = { "lib_craft_gunship_cpi12", "lib_craft_gunship_b_cpi12", "lib_craft_gunship_c_cpi12", "lib_craft_gunship_d_cpi12", "lib_craft_gunship_e_cpi12", "lib_craft_gunship_f_cpi12" }, glow = "lib_craft_gunship_glow_cpi12",
    rotor = { id = "lib_craft_rotor_cpi12", at = { { -8.6, 0.3, 0 }, { 8.6, 0.3, 0 } }, axis = "y", hz = 7, k = 1.0 } },
  boat = { body = { "lib_craft_boat_cpi12", "lib_craft_boat_b_cpi12", "lib_craft_boat_c_cpi12" }, glow = "lib_craft_boat_glow_cpi12" }, -- cpintro13
  sub = { body = { "lib_craft_sub_cpi12", "lib_craft_sub_b_cpi12", "lib_craft_sub_c_cpi12" }, glow = "lib_craft_sub_glow_cpi12", -- cpintro13
    rotor = { id = "lib_craft_prop_cpi12", at = { { 0, 0, -9.4 } }, axis = "z", hz = 3, k = 1.0 } },
  drone = { body = { "lib_craft_drone_cpi12", "lib_craft_drone_b_cpi12", "lib_craft_drone_c_cpi12" }, glow = "lib_craft_drone_glow_cpi12", -- cpintro13
    rotor = { id = "lib_craft_rotor_cpi12", at = { { 4.53, 0.1, 4.53 }, { -4.53, 0.1, 4.53 }, { -4.53, 0.1, -4.53 }, { 4.53, 0.1, -4.53 } }, axis = "y", hz = 11, k = 0.68 } },
  swarm = { body = { "lib_craft_drone_lod_cpi12" } },
}
-- cpcraft2 (CPLUS-CRAFT-2; USER: "The ships chasing are still very primitive polish the models add more details"): extra
-- glb parts per kind at the body's origin (tools/colosseum_plus/assets/make_library_models_cpcraft2.py, library_cpcraft2):
--   x   = permanent detail (trims, insets, petals, cables, sensor pods, gun / gear detail; skipped when far: M.XLOD)
--   brk = breakable bits (antennae, masts, domes; hidden once downed), xg = their emissive tips / lenses
--   dmg = the damage overlay (soot, torn plates, exposed ribs, flaps, hanging cables, stumps) when hit or downed
--   emb = its burning edges / embers (emissive, flickering) - downed, or hit with o.dmg
-- State from draw's o: o.dmg (0..1) / o.downed, else the callers' scorch tint: max < 0.45 = downed, < 0.8 = hit.
-- swarm.lod2 = a richer far-swarm drone (its glow apart), used instead of lib_craft_drone_lod_cpi12 when it loads.
-- XPARTS[kind][slot] = { file ids } (a big part comes in several files) - from library_cpcraft2.parts (only written files)
M.XPARTS = {}
do
  local okL, lib = pcall(require, "src.colosseum.plus.data.models.library_cpcraft2")
  for k, P in pairs(okL and type(lib) == "table" and lib.parts or {}) do M.XPARTS[k] = P end
  if okL and type(lib) == "table" and lib.swarm then M.XPARTS.swarm = lib.swarm end -- { lod2 = id, lod2glow = id }
end
M.XORDER = { "x", "xg", "brk", "dmg", "emb" }
M.XGLOW = { xg = true, emb = true }
M.XON = true
M.XLOD = 0.05 -- the craft's on-screen length fraction under which the x / brk / xg detail is skipped
M.XSIZE = { bike = 9.5, gunship = 28, boat = 16, sub = 19, drone = 13 } -- model-unit length (x pose.k) for that fraction
M.xstats = { built = 0, drawn = 0, lod = 0, dmg = 0, downed = 0 }
-- thrusters: { x, y, z, dir } in model space; kinds of effect per craft
M.THRUST = {
  bike = { { -1.45, 0.9, -4.2 }, { 1.45, 0.9, -4.2 } },
  gunship = { { -1.2, 0.3, -9.7 }, { 1.2, 0.3, -9.7 } },
  boat = { { -1.2, 0.0, -7.8 }, { 1.2, 0.0, -7.8 } },
  sub = { { 0, 0, -9.6 } },
  drone = { { 0, -1.0, -3.6 } },
}
M.DOWN = { gunship = { { -8.6, -0.6, 0 }, { 8.6, -0.6, 0 } }, drone = { { 4.5, -0.6, 4.5 }, { -4.5, -0.6, 4.5 }, { -4.5, -0.6, -4.5 }, { 4.5, -0.6, -4.5 } } }
M.MUZZLE = {
  bike = { { -0.72, 0.78, 5.2 }, { 0.72, 0.78, 5.2 } },
  gunship = { { -4.2, -1.05, 4.4 }, { 4.2, -1.05, 4.4 }, lamp = { 0, -0.75, 11.5 } },
  boat = { { 0, 2.6, 8.1 }, lamp = { 0, 5.0, -2.1 } },
  sub = { { -0.9, -0.9, 9.0 }, { 0.9, -0.9, 9.0 }, lamp = { 0, 0.6, 8.7 } },
  drone = { { 0, -1.65, 2.4 }, lamp = { 0, 0.1, 4.7 } },
}

-- cpintro15: the crew (hips in craft model space, scale, the torso's base pitch, the right arm's rest aim in torso space)
M.CREW_ON = true
M.GLASS_A = 0.32
M.CREW = {
  bike = { { at = { 0, 2.15, -0.4 }, k = 0.95, pitch = 0.45, steer = { 0.05, -0.05, 1 } } },
  gunship = { { at = { 0, 0.7, 7.75 }, k = 0.7, pitch = 0.12, steer = { 0.45, 0.25, 0.86 } },
    { at = { 0, 0.8, 6.05 }, k = 0.7, pitch = 0.18, steer = { 0.0, 0.0, 1 }, gunner = true } },
  boat = { { at = { 0, 1.9, -0.75 }, k = 0.82, pitch = 0.15, steer = { 0.4, -0.45, 0.83 } },
    { at = { 0, 1.95, 4.2 }, k = 0.9, pitch = 0.4, steer = { 0.0, -0.15, 1 }, gunner = true } },
  sub = { { at = { 0, 1.75, 5.25 }, k = 0.7, pitch = 0.12, steer = { 0.45, 0.25, 0.86 } } }, -- cpchase2: the sub's pilot under its new bow canopy
}
M.CREW_PARTS = { legs = "lib_crew_seat_cpi15", torso = "lib_crew_torso_cpi15", head = "lib_crew_head_cpi15", headGlow = "lib_crew_head_glow_cpi15", arm = "lib_crew_arm_cpi15" }
M.GLASS = { gunship = "lib_craft_gunship_glass_cpi15", boat = "lib_craft_boat_glass_cpi15", sub = "lib_craft_gunship_glass_cpi15" } -- cpchase2: + sub
-- cpchase2: the sub's cockpit window = the gunship canopy moved onto the sub's bow (model-space offset), cyan-lit from inside
M.GLASS_OFF = { sub = { 0, 1.0, -2.5 } }
M.GLASS_TINT = { sub = { 0.85, 1.55, 1.9 } }
M.GLASS_ALPHA = { sub = 0.5 }
-- cpcraft1 (USER 2026-12-26: "Add more detail to all the vehicles textures, refelectiosn, real time lighting lamps from their
-- vehicles, bumpmaps etc more detail"): the bodies draw through CpiCraftGfx (box-mapped original textures + normal maps,
-- per-material roughness / metal / clear coat, sky reflections, the frame's craft lights); the glass through its canopy
-- mode (queued, flushed after the shot's own glass with the volumetric lamp cones). M.lights(S, kind, pose, o) adds this
-- craft's real lamps to the frame list (CpiCraftGfx.begin / commit around them in the shot's update):
--   o = { t, groundY = y under the craft (its lamp pools), aim = world point the searchlight tracks, dmg = 0..1 flicker,
--         dead = true (all dark), crew = false (no visor glow) }
-- M.LAMPS[kind] (model space): at, dir (spot) / nil (point glow), col, range (model units: x pose.k), cut (cos half-angle),
-- cone (a volumetric cone), pool (its lit spot on the ground, colour scale), aim (tracks o.aim), pri.
M.LAMPS = {
  bike = { { at = { 0, 1.15, 5.35 }, dir = { 0, -0.2, 1 }, col = { 1.7, 1.55, 1.3 }, range = 70, cut = 0.9, cone = true, coneA = 0.05, pool = 0.75 },
    { at = { -1.45, 0.9, -4.5 }, col = { 0.3, 0.9, 1.25 }, range = 9 }, { at = { 1.45, 0.9, -4.5 }, col = { 0.3, 0.9, 1.25 }, range = 9 } },
  gunship = { { at = { 0, -0.75, 11.6 }, dir = { 0, -0.5, 1 }, col = { 2.1, 2.0, 1.8 }, range = 150, cut = 0.94, cone = true, coneA = 0.06, pool = 1.0, aim = true, pri = 2 },
    { at = { -1.2, 0.3, -10.1 }, col = { 0.3, 0.9, 1.3 }, range = 18 }, { at = { 1.2, 0.3, -10.1 }, col = { 0.3, 0.9, 1.3 }, range = 18 } },
  boat = { { at = { 0, 5.0, -1.5 }, dir = { 0, -0.3, 1 }, col = { 1.8, 1.7, 1.5 }, range = 100, cut = 0.92, cone = true, coneA = 0.05, pool = 0.9, aim = true },
    { at = { 0, 1.0, -8.0 }, col = { 1.3, 0.3, 0.15 }, range = 10 } },
  sub = { { at = { 0, 0.6, 9.1 }, dir = { 0, -0.12, 1 }, col = { 1.2, 1.7, 2.0 }, range = 100, cut = 0.9, cone = true, coneA = 0.07, pool = 0.8 },
    { at = { 0, 2.2, 3.2 }, col = { 0.25, 0.8, 1.0 }, range = 9 } },
  drone = { { at = { 0, 0.1, 4.9 }, dir = { 0, -0.6, 1 }, col = { 1.8, 0.75, 0.6 }, range = 70, cut = 0.93, cone = true, coneA = 0.06, pool = 0.6, aim = true },
    { at = { 0, -1.0, -3.8 }, col = { 0.3, 0.9, 1.2 }, range = 8 } },
}
M.VISOR = { col = { 1.5, 0.12, 0.08 }, range = 3.2, pri = 0.5 }
local CG -- cpcraft1: CpiCraftGfx (lazy; nil when it can't load)
local function cgfx()
  if CG == nil then local ok, m = pcall(require, "src.colosseum.plus.intro.CpiCraftGfx"); CG = ok and type(m) == "table" and m or false end
  return CG or nil
end
M.cgfx = cgfx
M.NECK, M.SHOULDER_R = { 0, 1.05, 0.02 }, { -0.5, 0.88, 0.02 }
M.ARM_DIR = { point = { -0.3, 0.5, 1 }, trigger = { 0.0, -0.05, 1 }, fist = { -0.25, 1.0, 0.35 } }

local function rnd(a, b) return a + (b - a) * love.math.random() end

local function meshOf(ids, emit)
  local g = Gfx.geo()
  local n = 0
  for _, id in ipairs(ids) do if Glb.add(g, id, 0, 0, 0, 0, 1, emit and { emit = emit } or nil) then n = n + 1 end end
  if n == 0 then return nil end
  return g:mesh()
end

function M.get(S, kind)
  S.sets = S.sets or {}
  S.sets.craft = S.sets.craft or {}
  local C = S.sets.craft
  if C[kind] ~= nil then return C[kind] or nil end
  local P = M.PARTS[kind]
  local out = false
  if P then
    local ok, res = pcall(function()
      local XS = M.XON and M.XPARTS.swarm
      local ids, glowId = P.body, P.glow
      if kind == "swarm" and XS and Glb.load(XS.lod2) then ids, glowId = { XS.lod2 }, XS.lod2glow end -- cpcraft2: the richer swarm LOD
      local body = meshOf(ids)
      if not body then return false end
      local r = { body = body, glow = glowId and meshOf({ glowId }, 1) or nil, ids = ids } -- (cpcraft2: + ids)
      if M.XON and M.XPARTS[kind] and kind ~= "swarm" then r.xPending = M.xJobs(kind); r.x = {} end -- cpcraft2
      if P.rotor then r.rotor = meshOf({ P.rotor.id }) end
      if M.GLASS[kind] then r.glass = meshOf({ M.GLASS[kind] }) end -- cpintro15
      local G = cgfx() -- cpcraft1: the textured / normal-mapped body (cpcraft2: the far swarm LOD textured too)
      if G and G.ON then
        if M._defer then r.cgDeferred = true -- (prebuild: the textured body a frame later - the open card's frame budget)
        else local okB, cgB = pcall(G.build, ids, kind); if okB then r.cg = cgB end end
      end
      if r.xPending and not M._defer then while r.xPending[1] do M.xStep(r, kind) end end -- cpcraft2 (prebuild: a part a frame)
      if M.CREW[kind] then M.crewMeshes(S) end -- cpintro15 (shared by every craft)
      return r
    end)
    out = ok and res or false
  end
  C[kind] = out
  if out then M.stats.built = M.stats.built + 1 else M.stats.missing = M.stats.missing + 1 end
  return out or nil
end

-- builds the next missing craft of `kinds` (default: all); true when all are built (one a frame ahead of the chases)
function M.prebuild(S, kinds)
  local G = cgfx() -- cpcraft1: first the textures + shaders (one a frame), then each craft, then its textured body
  if G and G.ON and G.warmStep then local okW, dW = pcall(G.warmStep); if okW and not dW then return false end end
  for _, k in ipairs(kinds or M.KINDS) do
    if not (S.sets and S.sets.craft and S.sets.craft[k] ~= nil) then
      -- cpcraft2: first parse its glb files, one a frame (the gunship's body was a 54 ms frame on the open card)
      M._pre = M._pre or {}
      local P = M.PARTS[k] or {}
      local pre = {}
      for _, id in ipairs(P.body or {}) do pre[#pre + 1] = id end
      if P.glow then pre[#pre + 1] = P.glow end
      if P.rotor then pre[#pre + 1] = P.rotor.id end
      if M.GLASS[k] then pre[#pre + 1] = M.GLASS[k] end
      for _, id in ipairs(pre) do if not M._pre[id] then M._pre[id] = true; pcall(Glb.load, id); return false end end
      M._defer = true; local okG = pcall(M.get, S, k); M._defer = nil; return false
    end
  end
  for _, k in ipairs(kinds or M.KINDS) do
    if M.buildDeferred(S.sets.craft[k], k) then return false end
  end
  return true
end
-- cpcraft1: a deferred textured body, one glb part a call (all at once with whole = true); true when it did work
-- cpcraft2: one extra part (M.XORDER) a call: its LIT mesh (emissive for the glow parts) + its textured body
-- the build jobs of a kind: one { slot, file id } per glb file (a part in several files = several jobs: the open card's
-- frame budget - one file's parse + mesh + textured rebake a frame)
function M.xJobs(kind)
  local jobs = {}
  for _, slot in ipairs(M.XORDER) do
    local ids = M.XPARTS[kind] and M.XPARTS[kind][slot]
    if type(ids) == "string" then ids = { ids } end
    for _, id in ipairs(type(ids) == "table" and ids or {}) do jobs[#jobs + 1] = { slot, id } end
  end
  return jobs
end
function M.xStep(c, kind)
  local job = c.xPending and table.remove(c.xPending, 1)
  if not job then return false end
  local slot, id = job[1], job[2]
  local okL, lit = pcall(meshOf, { id }, M.XGLOW[slot] and 1 or nil)
  if okL and lit then
    local e = { lit = lit }
    local G = not M.XGLOW[slot] and cgfx()
    if G and G.ON then local okB, cgB = pcall(G.build, { id }, kind); if okB then e.cg = cgB end end
    c.x[slot] = c.x[slot] or {}
    c.x[slot][#c.x[slot] + 1] = e
    M.xstats.built = M.xstats.built + 1
  end
  return true
end
function M.buildDeferred(c, kind, whole)
  if c and not c.cgDeferred and c.xPending and c.xPending[1] then -- cpcraft2: then the extra parts, one a call
    repeat M.xStep(c, kind) until not whole or not c.xPending[1]
    return true
  end
  if not (c and c.cgDeferred) then return false end
  local G = cgfx()
  if not (G and G.ON and G.buildStep) then c.cgDeferred = nil; return true end
  c.cgSt = c.cgSt or { ids = c.ids or M.PARTS[kind].body, kind = kind } -- (cpcraft2: the ids that loaded)
  for _ = 1, whole and 99 or 1 do
    local okB, cgB, done = pcall(G.buildStep, c.cgSt)
    if not okB or done then c.cg = okB and cgB or nil; c.cgDeferred, c.cgSt = nil, nil; break end
  end
  return true
end

function M.matrix(pose)
  return Cam.model(pose.pos, pose.fwd or { 0, 0, 1 }, pose.up or { 0, 1, 0 }, pose.k or 1)
end
function M.point(pose, p)
  local m = M.matrix(pose)
  return { m[1] * p[1] + m[2] * p[2] + m[3] * p[3] + m[4], m[5] * p[1] + m[6] * p[2] + m[7] * p[3] + m[8], m[9] * p[1] + m[10] * p[2] + m[11] * p[3] + m[12] }
end
-- cpintro13 (add-only): a searchlight cone from the craft's MUZZLE[kind].lamp toward a world point, as soft additive
-- puffs that widen and fade down the beam plus a hot flare at the lens (bloom-friendly); call once a frame.
-- o = { a = peak alpha (0.16), spread = cone half-angle tangent (0.12), n = puffs (8; low preset half), col = {r,g,b} }
function M.beam(S, kind, pose, target, o)
  o = o or {}
  local L = M.MUZZLE[kind] and M.MUZZLE[kind].lamp
  if not (S and S.pool and L and target) then return 0 end
  local p0 = M.point(pose, L)
  local d = { target[1] - p0[1], target[2] - p0[2], target[3] - p0[3] }
  local len = Cam.len(d)
  if len < 1 then return 0 end
  local n = math.max(3, math.floor((o.n or 8) * (S.low and 0.5 or 1)))
  local col, a0, spread = o.col or { 1.0, 0.93, 0.78 }, o.a or 0.16, o.spread or 0.12
  local r0 = o.r0 or 0.8 -- cpintro14
  for i = 1, n do
    local u = (i - 0.5) / n
    local r = r0 + len * u * spread
    Gfx.emit(S.pool, { pos = { p0[1] + d[1] * u, p0[2] + d[2] * u, p0[3] + d[3] * u }, vel = { 0, 0, 0 }, life = 0.07, size = r, col = { col[1], col[2], col[3], a0 * (1 - u) ^ 1.4 }, add = true })
  end
  local extra = 0
  if o.core then -- cpintro14: the hot core (reads as a shaft on a small phone screen, not just haze)
    local nc = math.max(3, math.floor(n * 0.6))
    for i = 1, nc do
      local u = (i - 0.5) / nc * 0.6
      Gfx.emit(S.pool, { pos = { p0[1] + d[1] * u, p0[2] + d[2] * u, p0[3] + d[3] * u }, vel = { 0, 0, 0 }, life = 0.07, size = 0.45 * (r0 + len * u * spread), col = { 1, 0.98, 0.92, o.core * (1 - u / 0.6) }, add = true })
    end
    extra = extra + nc
  end
  if o.pool then -- cpintro14: the lit pool where the cone lands
    Gfx.emit(S.pool, { pos = { target[1], target[2] - 1.2, target[3] }, vel = { 0, 0, 0 }, life = 0.07, size = o.pool, col = { col[1], col[2], col[3], a0 * 0.9 }, add = true })
    extra = extra + 1
  end
  Gfx.emit(S.pool, { pos = p0, vel = { 0, 0, 0 }, life = 0.07, size = 2.2, col = { 1, 0.97, 0.9, 0.55 }, add = true })
  return n + 1 + extra
end

-- ---- cpintro15: the crew ----------------------------------------------------------------------------------------------------
function M.crewMeshes(S)
  S.sets = S.sets or {}
  S.sets.craft = S.sets.craft or {}
  local C = S.sets.craft
  if C._crew ~= nil then return C._crew or nil end
  local ok, res = pcall(function()
    local P = M.CREW_PARTS
    local r = { legs = meshOf({ P.legs }), torso = meshOf({ P.torso }), head = meshOf({ P.head }), headGlow = meshOf({ P.headGlow }, 1), arm = meshOf({ P.arm }) }
    if not (r.torso and r.head) then return false end
    return r
  end)
  C._crew = ok and res or false
  return C._crew or nil
end
local function mT(x, y, z, k) k = k or 1; return { k, 0, 0, x, 0, k, 0, y, 0, 0, k, z, 0, 0, 0, 1 } end
local function mRX(a) local c, s = cos(a), sin(a); return { 1, 0, 0, 0, 0, c, -s, 0, 0, s, c, 0, 0, 0, 0, 1 } end -- (+a: the up axis tips forward)
local function mRY(a) local c, s = cos(a), sin(a); return { c, 0, s, 0, 0, 1, 0, 0, -s, 0, c, 0, 0, 0, 0, 1 } end -- (+a: the front turns to +x, the crew's left)
local function mRZ(a) local c, s = cos(a), sin(a); return { c, -s, 0, 0, s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 } end -- (+a: the up axis tips to -x, its right)
local mul = Cam.mul4
local function nrm3(v) local l = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); if l < 1e-6 then return { 0, 0, 1 } end; return { v[1] / l, v[2] / l, v[3] / l } end
local function blend3(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
-- crew i's part matrices for this frame: legs (= base), torso, head, arm
function M.crewRig(mm, kind, i, t, o)
  local c = M.CREW[kind] and M.CREW[kind][i]
  if not c then return nil end
  o = o or {}
  local q = o[i] or {}
  local function g(key) return q[key] or o[key] or 0 end
  local ph = i * 1.7
  local base = mul(mm, mT(c.at[1], c.at[2], c.at[3], c.k))
  local roll = g("lean") + 0.05 * sin(t * 2.3 + ph) -- (steering: small corrections all the time)
  local pitch = c.pitch + g("pitch") + 0.025 * sin(t * 3.1 + ph)
  local torso = mul(base, mul(mRZ(roll), mul(mRY(g("yaw")), mRX(pitch))))
  local jolt = g("jolt")
  local look = g("look") + 0.12 * sin(t * 0.8 + ph)
  local up = g("up") + 0.35 * jolt * sin(t * 30) * 0.3 + 0.25 * jolt
  local head = mul(torso, mul(mT(M.NECK[1], M.NECK[2], M.NECK[3]), mul(mRY(look), mRX(-up))))
  local d = nrm3(c.steer)
  d = { d[1] + 0.04 * sin(t * 2.3 + ph), d[2] + 0.03 * sin(t * 4.1 + ph), d[3] }
  local tr, pt, fs = g("trigger"), g("point"), g("fist")
  if tr > 0 then d = blend3(d, M.ARM_DIR.trigger, math.min(1, tr)); d[2] = d[2] + 0.08 * tr * math.max(0, sin(t * 26)) ^ 6 end
  if pt > 0 then d = blend3(d, M.ARM_DIR.point, math.min(1, pt)) end
  if fs > 0 then d = blend3(d, M.ARM_DIR.fist, math.min(1, fs)); d[1] = d[1] + 0.12 * fs * sin(t * 18) end
  d = nrm3(d)
  local yaw = math.atan2(d[1], d[3])
  local pit = -math.asin(math.max(-1, math.min(1, d[2])))
  local arm = mul(torso, mul(mT(M.SHOULDER_R[1], M.SHOULDER_R[2], M.SHOULDER_R[3]), mul(mRY(yaw), mRX(pit))))
  return { legs = base, torso = torso, head = head, arm = arm }
end
function M.crewPoint(pose, kind, i, part, o)
  local c = M.CREW[kind] and M.CREW[kind][i]
  if not c then return pose.pos end
  local rig = M.crewRig(M.matrix(pose), kind, i, 0, o)
  local m = part == "hips" and rig.legs or rig.head
  local y = part == "hips" and 0 or 0.42
  return { m[2] * y + m[4], m[6] * y + m[8], m[10] * y + m[12] }
end
local function drawCrew(R, S, kind, mm, o)
  local cm = M.crewMeshes(S)
  local list = M.CREW[kind]
  if not (cm and list) then return 0 end
  local t = o.t or 0
  local co = type(o.crew) == "table" and o.crew or nil
  for i = 1, #list do
    local rig = M.crewRig(mm, kind, i, t, co)
    if cm.legs then R:lit(cm.legs, rig.legs, 1, 0, o.tint) end
    R:lit(cm.torso, rig.torso, 1, 0, o.tint)
    R:lit(cm.head, rig.head, 1, 0, o.tint)
    if cm.headGlow then R:lit(cm.headGlow, rig.head, 1, (o.glow or 1) * (1 + 0.6 * ((co and ((co[i] and co[i].jolt) or co.jolt)) or 0))) end
    if cm.arm then R:lit(cm.arm, rig.arm, 1, 0, o.tint) end
  end
  M.stats.crew = (M.stats.crew or 0) + #list
  return #list
end

-- ---- cpchase2: THE CIPHER PEONS AT THE CONTROLS ---------------------------------------------------------------------------
-- USER 2026-12-26: "Make sure the rider is the cipher enemies from the game with proper rigging and animation". The crew
-- seats are filled by the disc's own Cipher peon field characters (index.characters rows 30 agent_m_b1 / 31 agent_f_b1,
-- loaded by the cinematic player as "npc30" / "npc31" at run time from the player's cache; nothing from the disc here,
-- only joint NUMBERS of their skeletons), drawn as skinned actors on their own idle clip (breathing / sway), seated by
-- the hips on the seat and posed through their own bones with CpiRig ops: thighs forward + shins down (seated), the
-- torso's lean into the turn and its forward pitch, both arms (upper arm + forearm) reaching the grips / controls, the
-- head's look / up, and the o.crew beats (point, trigger squeeze, fist, the shout's head snap). Pilot = the male peon,
-- gunner = the female one (o.variant swaps them per craft). Draw calls append the actor specs to S.actors (the player
-- draws actors after S.set). LOD: only craft whose crew stands > M.PEON_MINFRAC of the view's height get peons, nearest
-- first, at most M.PEON_MAX (low preset M.PEON_MAX_LOW); the rest, downed (tinted) craft and players without the disc
-- characters (tests) keep the cpi15 figures.
M.PEON_ON = true
M.PEON_MINFRAC = 0.045
M.PEON_MAX, M.PEON_MAX_LOW = 6, 3
M.PEON_H = 3.9 -- the peon's standing height in crew units (k = 1): the cpi15 seated figure's hips -> head top at 0.54 of it
-- per character: joints (number of joints n, thigh / shin / upper arm / forearm root -> tip), the hips' model height,
-- the model's bind box height / bottom (measured in the kit harness; the motion stays on the disc)
M.PEON = {
  npc30 = { n = 27, hip = 8.3, mh = 18.22, base = 0, thighL = { 15, 17 }, shinL = { 17, 18 }, thighR = { 20, 22 }, shinR = { 22, 23 },
    upL = { 8, 9 }, foL = { 9, 10 }, upR = { 12, 13 }, foR = { 13, 14 } },
  npc31 = { n = 29, hip = 8.9, mh = 17.92, base = -0.05, thighL = { 17, 19 }, shinL = { 19, 20 }, thighR = { 22, 24 }, shinR = { 24, 25 },
    upL = { 11, 12 }, foL = { 12, 13 }, upR = { 14, 15 }, foR = { 15, 16 } },
}
-- arm directions (peon model space: +z forward, +y up, its right hand at -x): { upper arm, forearm }
M.PEON_ARM = {
  steer = { { -0.3, -0.62, 0.72 }, { -0.06, -0.18, 1 } },  -- the right hand on the grip / stick
  steerL = { { 0.3, -0.62, 0.72 }, { 0.06, -0.18, 1 } },   -- the left hand on the other grip / the throttle
  trigger = { { -0.16, -0.38, 0.9 }, { 0.0, -0.04, 1 } },
  point = { { -0.14, 0.4, 1 }, { -0.1, 0.45, 1 } },
  fist = { { -0.62, 0.25, 0.3 }, { -0.1, 1, 0.15 } },
}
M.pstats = { peons = 0, frames = 0, fallback = 0, lod = 0 }
local Rig
local function blendN(a, b, k) return nrm3(blend3(a, b, math.max(0, math.min(1, k)))) end
-- (pure) the op list for crew seat c with overrides q (crew i's merged o.crew), clock t, phase ph
function M.peonOps(P, c, q, t, ph)
  local function g(key) return q[key] or 0 end
  local jolt = g("jolt")
  local pitch = (c.pitch or 0.2) * 0.7 + g("pitch") + 0.025 * sin(t * 3.1 + ph) - 0.12 * jolt
  local roll = g("lean") + 0.05 * sin(t * 2.3 + ph)
  local ops = {
    { "bend", "spine", pitch, { 1, 0, 0 } },
    { "bend", "spine", roll, { 0, 0, 1 } },
    { "aim", "cpThighL", { 0.14, -0.22, 1 }, 1 }, { "aim", "cpShinL", { 0.04, -1, 0.28 }, 1 },
    { "aim", "cpThighR", { -0.14, -0.22, 1 }, 1 }, { "aim", "cpShinR", { -0.04, -1, 0.28 }, 1 },
  }
  local A = M.PEON_ARM
  local u, f = A.steer[1], A.steer[2]
  u = { u[1] + 0.04 * sin(t * 2.3 + ph), u[2] + 0.03 * sin(t * 4.1 + ph), u[3] }
  local tr, pt, fs = g("trigger"), g("point"), g("fist")
  if tr > 0 then u = blendN(u, A.trigger[1], tr); f = blendN(f, A.trigger[2], tr); f[2] = f[2] + 0.1 * tr * math.max(0, sin(t * 26)) ^ 6 end
  if pt > 0 then u = blendN(u, A.point[1], pt); f = blendN(f, A.point[2], pt) end
  if fs > 0 then u = blendN(u, A.fist[1], fs); f = blendN(f, A.fist[2], fs); f[1] = f[1] + 0.12 * fs * sin(t * 18) end
  ops[#ops + 1] = { "aim", "cpUpR", u, 1 }; ops[#ops + 1] = { "aim", "cpFoR", f, 1 }
  ops[#ops + 1] = { "aim", "cpUpL", A.steerL[1], 1 }; ops[#ops + 1] = { "aim", "cpFoL", A.steerL[2], 1 }
  local look = g("look") + 0.12 * sin(t * 0.8 + ph)
  local up = g("up") + 0.1 * jolt * sin(t * 30) + 0.25 * jolt
  ops[#ops + 1] = { "bend", "head", look, { 0, 1, 0 } }
  ops[#ops + 1] = { "bend", "head", -up, { 1, 0, 0 } }
  return ops
end
-- the peon's rig: CpiRig's own classification (spine / head) + this module's named limbs (joint numbers), once per model
local function peonRig(a, P)
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not sk or sk.n ~= P.n then return nil end
  if a.cpPeonRig ~= nil then return a.cpPeonRig or nil end
  Rig = Rig or require("src.colosseum.plus.intro.CpiRig")
  local r = Rig.rigOf(a)
  if not (r and r.spine and r.head and r.neck) then a.cpPeonRig = false; return nil end
  for _, nm in ipairs({ "thighL", "shinL", "thighR", "shinR", "upL", "foL", "upR", "foR" }) do
    local j = P[nm]
    r["cp" .. nm:sub(1, 1):upper() .. nm:sub(2)] = { root = j[1], tip = j[2], path = { j[1], j[2] } }
  end
  a.cpPeonRig = r
  return r
end
-- cpchase2: WARM-UP (CPLUS-WORLD-4's montage timing found 79-103 ms at the first chase's start, 43 ms at its close-up:
-- the peons' first rig classification + first skinned draw / texture upload). One small step per call on the open card:
-- step 1..n = classify one peon's rig, then draw it once, seated with ops, into a tiny offscreen canvas (pl = the player:
-- its actors + drawActor). Returns true when done (or when it can't: no player / characters / graphics).
M.WARM_ORDER = { "npc30", "npc31" }
function M.warmPeonsStep(pl)
  if not (M.PEON_ON and pl and type(pl.actors) == "table" and pl.drawActor) then return true end
  pl.cpPeonWarm = pl.cpPeonWarm or 1
  local i = pl.cpPeonWarm
  local who = M.WARM_ORDER[math.ceil(i / 2)]
  if not who then return true end
  pl.cpPeonWarm = i + 1
  local a, P = pl.actors[who], M.PEON[who]
  if not (a and P) then return false end
  if i % 2 == 1 then peonRig(a, P); return false end
  local g = love and love.graphics
  if not (g and g.newCanvas and peonRig(a, P)) then return false end
  pcall(function()
    pl.cpWarmCv = pl.cpWarmCv or g.newCanvas(16, 16)
    pl.cpWarmDp = pl.cpWarmDp or g.newCanvas(16, 16, { format = "depth24", readable = false })
    local Cm = Cam
    local view = Cm.lookAt({ 0, 4, 20 }, { 0, 4, 0 }, 0)
    local vp = Cm.mul4(Cm.perspective(40, 1, 1, 1000), view)
    local c = M.CREW.bike[1]
    local spec = { who = who, pos = { 0, 0, 0 }, fwd = { 0, 0, 1 }, up = { 0, 1, 0 }, h = 8, light = { 1, 1, 1 }, rate = 1, blend = 0,
      fx = M.peonOps(P, c, { point = 0.5, trigger = 0.5 }, 0, 0), peon = true }
    g.push("all")
    g.setCanvas({ pl.cpWarmCv, depthstencil = pl.cpWarmDp })
    g.clear(0, 0, 0, 0, false, 1)
    pl:drawActor(spec, vp, view)
    g.pop()
  end)
  M.pstats.warm = (M.pstats.warm or 0) + 1
  return false
end

-- seat the crew of a craft as peons: appends actor specs to S.actors; returns true when every seat got one
function M.peons(R, S, kind, mm, pose, o)
  local list = M.CREW[kind]
  if not (M.PEON_ON and list and R and type(R.actors) == "table" and S and S.actors and S.cam and S.cam.eye) then return false end
  if o.tint and math.max(o.tint[1] or 1, o.tint[2] or 1, o.tint[3] or 1) < 0.45 then return false end -- (a downed, burnt-out craft: the dark static figures; a scorch flash keeps the peons)
  -- LOD: the crew's on-screen height
  local k = pose.k or 1
  local hW = M.PEON_H * list[1].k * k
  local e = S.cam.eye
  local d = math.sqrt((pose.pos[1] - e[1]) ^ 2 + (pose.pos[2] - e[2]) ^ 2 + (pose.pos[3] - e[3]) ^ 2)
  local frac = hW / math.max(1e-3, 2 * d * math.tan(math.rad((S.cam.fov or 45) / 2)))
  if frac < M.PEON_MINFRAC then M.pstats.lod = M.pstats.lod + 1; return false end
  -- the per-frame budget (a new S.actors table = a new frame)
  if S._peonList ~= S.actors then S._peonList = S.actors; S._peonN = 0; S._peonKeys = {} end
  local key = string.format("%s%.1f,%.1f,%.1f", kind, pose.pos[1], pose.pos[2], pose.pos[3])
  if S._peonKeys[key] then return true end -- (S.set drawn twice in one frame)
  if S._peonN + #list > (S.low and M.PEON_MAX_LOW or M.PEON_MAX) then return false end
  local specs = {}
  local co = type(o.crew) == "table" and o.crew or {}
  local t = o.t or 0
  for i, c in ipairs(list) do
    local who = ((i + (o.variant or 1)) % 2 == 0) and "npc30" or "npc31"
    local P, a = M.PEON[who], R.actors[who]
    if not (P and a and peonRig(a, P)) then M.pstats.fallback = M.pstats.fallback + 1; return false end
    local q = {}
    for kk, v in pairs(co) do if type(kk) == "string" then q[kk] = v end end
    if type(co[i]) == "table" then for kk, v in pairs(co[i]) do q[kk] = v end end
    local h = M.PEON_H * c.k * k
    local up = { mm[2] / k, mm[6] / k, mm[10] / k }
    local fwd = { mm[3] / k, mm[7] / k, mm[11] / k }
    local hips = M.point(pose, c.at)
    local off = (P.hip - P.base) * h / P.mh
    local ph = i * 1.7 + (o.variant or 1) * 0.9
    specs[i] = { who = who, pos = { hips[1] - up[1] * off, hips[2] - up[2] * off, hips[3] - up[3] * off }, fwd = fwd, up = up, h = h,
      light = { 1, 1, 1 }, rate = 1, phase = (ph * 0.37) % 1, blend = 0, fx = M.peonOps(P, c, q, t, ph), peon = true }
  end
  for _, sp in ipairs(specs) do S.actors[#S.actors + 1] = sp end
  S._peonKeys[key] = true
  S._peonN = S._peonN + #specs
  M.pstats.peons = M.pstats.peons + #specs
  return true
end

-- cpcraft2: the damage state from draw's o: 0 clean, 1 hit, 2 downed (o.dmg / o.downed, else the scorch tint)
function M.dstate(o)
  if o.downed then return 2 end
  local tn = o.tint
  local tm = tn and math.max(tn[1] or 1, tn[2] or 1, tn[3] or 1) or 1
  if tm < 0.45 then return 2 end
  if (o.dmg and o.dmg > 0) or tm < 0.8 then return 1 end
  return 0
end
-- cpcraft2: the extra parts (M.XPARTS) - the detail near only, breakables until downed, the damage overlay when hit
function M.drawX(R, S, c, kind, mm, pose, o)
  local X = c.x
  local near = true
  local e = S and S.cam and S.cam.eye
  if e and M.XSIZE[kind] then
    local k = pose.k or 1
    local d = math.sqrt((pose.pos[1] - e[1]) ^ 2 + (pose.pos[2] - e[2]) ^ 2 + (pose.pos[3] - e[3]) ^ 2)
    near = M.XSIZE[kind] * k / math.max(1e-3, 2 * d * math.tan(math.rad((S.cam.fov or 45) / 2))) >= M.XLOD
  end
  local st = M.dstate(o)
  local G = cgfx()
  local function part(list) for _, p in ipairs(list or {}) do if not (p.cg and G and G.draw(R, S, p.cg, mm, o)) and p.lit then R:lit(p.lit, mm, 1, 0, o.tint) end end end
  local function glowP(list, g) for _, p in ipairs(list or {}) do R:lit(p.lit, mm, 1, g) end end
  if near then
    part(X.x)
    if st < 2 then
      part(X.brk)
      if X.xg then local g = (o.glow or 1) * ((sin((o.t or 0) * 6 + kind:len()) > 0.3) and 1 or 0.35); if g > 0.01 then glowP(X.xg, g) end end
    end
  else M.xstats.lod = M.xstats.lod + 1 end
  if st >= 1 then
    part(X.dmg)
    M.xstats.dmg = M.xstats.dmg + 1
    if X.emb and (st == 2 or (o.dmg or 0) > 0.3) then
      local t = o.t or 0
      local f = 0.55 + 0.3 * sin(t * 13.0) * sin(t * 7.3 + 1.7) + 0.15 * sin(t * 31.0)
      glowP(X.emb, math.max(0.2, f) * (st == 2 and 1 or 0.6))
      if st == 2 then M.xstats.downed = M.xstats.downed + 1 end
    end
  end
  M.xstats.drawn = M.xstats.drawn + 1
end

local function dirOf(m, d) -- a model-space direction -> world (unnormalised by the scale)
  return { m[1] * d[1] + m[2] * d[2] + m[3] * d[3], m[5] * d[1] + m[6] * d[2] + m[7] * d[3], m[9] * d[1] + m[10] * d[2] + m[11] * d[3] }
end

function M.draw(R, S, kind, pose, o)
  o = o or {}
  if o.lod and kind == "drone" then kind = "swarm" end
  local c = M.get(S, kind)
  if not c then return false end
  local mm = M.matrix(pose)
  if c.cgDeferred then M.buildDeferred(c, kind, true) end -- cpcraft1: (drawn before the prebuild got to it)
  if c.xPending and c.xPending[1] then M.buildDeferred(c, kind, true) end -- cpcraft2
  local G = c.cg and cgfx() -- cpcraft1: textured + normal-mapped + reflective body (else the old LIT draw)
  if not (G and G.draw(R, S, c.cg, mm, o)) then R:lit(c.body, mm, 1, 0, o.tint) end
  if c.glow then
    local g = o.glow or 1
    if o.blink then g = g * (0.55 + 0.45 * (sin((o.t or 0) * 9) > 0.2 and 1 or 0.25)) end
    if g > 0.01 then R:lit(c.glow, mm, 1, g) end
  end
  if c.x then M.drawX(R, S, c, kind, mm, pose, o) end -- cpcraft2: detail / breakables / damage parts
  local P = M.PARTS[kind]
  if c.rotor and P.rotor then
    local Rt = P.rotor
    local a = (o.t or 0) * Rt.hz * 2 * pi * (o.spin or 1)
    local ca, sa = cos(a), sin(a)
    for i, h in ipairs(Rt.at) do
      local s2, c2 = (i % 2 == 0) and -sa or sa, ca -- (neighbours counter-rotate)
      local k = Rt.k or 1
      local L
      if Rt.axis == "z" then L = { c2 * k, -s2 * k, 0, h[1], s2 * k, c2 * k, 0, h[2], 0, 0, k, h[3], 0, 0, 0, 1 }
      else L = { c2 * k, 0, s2 * k, h[1], 0, k, 0, h[2], -s2 * k, 0, c2 * k, h[3], 0, 0, 0, 1 } end
      R:lit(c.rotor, Cam.mul4(mm, L), 1, 0, o.tint)
    end
  end
  if M.CREW_ON and o.crew ~= false and M.CREW[kind] then
    local okP, peon = pcall(M.peons, R, S, kind, mm, pose, o) -- cpchase2: the Cipher peons (skinned, the disc's characters)
    if not (okP and peon) then drawCrew(R, S, kind, mm, o) end -- cpintro15 (cpchase2: the fallback / far LOD)
    if not okP then M.pstats.err = tostring(peon) end
  end
  if c.glass then -- cpintro15: the canopy / windscreen (queued for after the actors when the player asks for it)
    local ga = o.glass or M.GLASS_ALPHA[kind] or M.GLASS_A
    local gm, gt = mm, o.tint or M.GLASS_TINT[kind] -- cpchase2: the sub's bow canopy (offset, cyan-lit)
    local go = M.GLASS_OFF[kind]
    if go then gm = Cam.mul4(mm, mT(go[1], go[2], go[3], 1)) end
    local G2 = cgfx()
    if type(R.craftGlass) == "table" and G2 and G2.ON then M.queueGlass(R, S, { c.glass, gm, ga, gt }) -- cpcraft1: the reflective canopy, after the shot's glass
    elseif type(R.craftGlass) == "table" then R.craftGlass[#R.craftGlass + 1] = { c.glass, gm, ga, gt }
    else R:lit(c.glass, gm, ga, 0, gt) end
  elseif type(R.craftGlass) == "table" and G and G.ON and G.CONES then M.wrapCones(R, S) end -- cpcraft1: the lamp cones
  M.stats.drawn = M.stats.drawn + 1
  return true
end

-- ---- cpcraft1: the glass queue + the lamp cones (drawn from the shot's S.glass, wrapped once per frame) ------------------
function M.flushGlass(R, S)
  local G = cgfx()
  if G then pcall(G.drawCones, R, S) end
  local q = S._cgq
  S._cgq, S._cgqKey = nil, nil
  if not q then return 0 end
  for _, e in ipairs(q) do
    if not (G and G.drawGlass(R, S, e[1], e[2], e[3], e[4])) then Gfx.drawLit(R.litSh, e[1], e[2], e[3], 0, e[4]) end
  end
  return #q
end
function M.queueGlass(R, S, e)
  M.wrapCones(R, S)
  S._cgq[#S._cgq + 1] = e
end
-- the frame's glass queue (a new R.craftGlass table = a new frame) + S.glass wrapped so the cones / glass draw after the
-- shot's own glass (also with no glass queued: bikes / drones still get their lamp cones)
function M.wrapCones(R, S)
  if type(R.craftGlass) ~= "table" then return end
  if S._cgqKey ~= R.craftGlass then S._cgqKey = R.craftGlass; S._cgq = {} end
  if S.glass ~= S._cgWrap or not S._cgWrap then
    local orig = S.glass
    local w
    w = function(R2)
      if orig then local ok, err = pcall(orig, R2); if not ok then M.stats.glassErr = tostring(err) end end
      M.flushGlass(R2, S)
    end
    S._cgWrap, S.glass = w, w
  end
end

-- cpcraft1: this craft's real lamps into the frame's light list (see M.LAMPS); returns the number added
local function nrmV(v) local l = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); if l < 1e-6 then return { 0, 0, 1 } end; return { v[1] / l, v[2] / l, v[3] / l } end
function M.flicker(t, dmg)
  if not dmg or dmg <= 0 then return 1 end
  local n = sin(t * 31.0) * sin(t * 17.3 + 1.1) + 0.35 * sin(t * 71.0)
  return (n > 0.55 - 0.9 * dmg) and 0.12 or (1 - 0.25 * dmg * (0.5 + 0.5 * sin(t * 53.0)))
end
-- cpcraft2: a lamp's reflection on the water (Water.lua / CpcGfx4 untouched): a rippling streak of soft additive glints on
-- the surface where the mirrored lamp would be seen from the camera, stretched toward the camera (o.waterY in M.lights)
M.GLINT_N, M.GLINT_A = 6, 0.42
function M.waterGlint(S, p, col, k, wy, t)
  local h = p[2] - wy
  if h <= 0.2 then return 0 end
  local e = S.cam.eye
  local eh = math.max(0.5, e[2] - wy)
  local fx, fz = e[1] - p[1], e[3] - p[3]
  local dl = math.sqrt(fx * fx + fz * fz)
  if dl < 1 then return 0 end
  fx, fz = fx / dl, fz / dl
  local f = h / (h + eh) -- where the eye -> mirrored-lamp ray meets the surface
  local cx, cz = p[1] + fx * dl * f, p[3] + fz * dl * f
  local len = math.min(h * 1.4 + 4 * k, 60 * k)
  local n = S.low and math.ceil(M.GLINT_N / 2) or M.GLINT_N
  local lum = math.max(col[1], col[2], col[3])
  if lum < 0.05 then return 0 end
  local cr, cg, cb = col[1] / lum, col[2] / lum, col[3] / lum
  for i = 1, n do
    local u = (i - 0.5) / n - 0.5
    local w = 0.55 + 0.45 * sin(t * 9.0 + i * 2.1) * sin(t * 5.3 + i * 0.7)
    local a = M.GLINT_A * math.min(1.6, lum) * (1 - math.abs(u) * 1.6) * w
    if a > 0.01 then
      Gfx.emit(S.pool, { pos = { cx + fx * len * u + sin(t * 3 + i) * 0.4 * k, wy + 0.15, cz + fz * len * u }, vel = { 0, 0, 0 }, life = 0.07,
        size = (0.9 + 0.5 * (1 - math.abs(u) * 2)) * k, col = { cr, cg, cb, a }, add = true })
    end
  end
  return n
end
function M.lights(S, kind, pose, o)
  o = o or {}
  local G = cgfx()
  if not (G and G.ON and G.LIGHTS and S and pose and pose.pos) or o.dead then return 0 end
  if kind == "swarm" then kind = "drone" end
  local list = M.LAMPS[kind]
  if not list then return 0 end
  local mm = M.matrix(pose)
  local k = pose.k or 1
  local fl = M.flicker(o.t or 0, o.dmg)
  local n = 0
  for _, L in ipairs(list) do
    local p = M.point(pose, L.at)
    local col = { L.col[1] * fl, L.col[2] * fl, L.col[3] * fl }
    local l = { pos = p, col = col, range = L.range * k, pri = L.pri }
    if L.dir then
      local d = nrmV(dirOf(mm, L.dir))
      if L.aim and o.aim then -- the searchlight tracks the quarry while it is in front
        local a = nrmV({ o.aim[1] - p[1], o.aim[2] - p[2], o.aim[3] - p[3] })
        local f = nrmV(dirOf(mm, { 0, 0, 1 }))
        if a[1] * f[1] + a[2] * f[2] + a[3] * f[3] > 0.2 then d = a end
      end
      l.dir, l.cut, l.cone, l.coneA = d, L.cut, L.cone, L.coneA
      local R0 = l.range
      local t, tg
      if o.groundY and d[2] < -0.03 then tg = (p[2] - o.groundY) / -d[2]; t = tg end
      if o.aim and L.aim then local dx, dy, dz = o.aim[1] - p[1], o.aim[2] - p[2], o.aim[3] - p[3]; local ta = math.sqrt(dx * dx + dy * dy + dz * dz); if not t or ta < t then t = ta end end
      if not t or t > R0 then t = R0 * 0.5 end
      l.coneLen = math.min(t, R0 * 0.9)
      if tg and tg < R0 * 0.95 then -- its lit spot on the ground (the volumetric pass draws it)
        l.hit = { p[1] + d[1] * tg, o.groundY, p[3] + d[3] * tg }
        l.hitW = math.max(0, 1 - tg / R0) ^ 0.5
      end
      if L.pool then
        local w = math.max(0, 1 - t / R0)
        local hy = p[2] + d[2] * t
        if o.groundY then hy = math.max(hy, o.groundY) end
        l.pool = { p[1] + d[1] * t, hy + 5 * k, p[3] + d[3] * t }
        local pk = L.pool * (0.45 + 0.55 * w)
        l.poolCol = { col[1] * pk, col[2] * pk, col[3] * pk }
      end
    end
    G.add(S, l); n = n + 1
    if o.waterY and S.pool and S.cam and S.cam.eye and _ <= 2 then M.waterGlint(S, p, col, k, o.waterY, o.t or 0) end -- cpcraft2
  end
  if o.crew ~= false and M.CREW_ON and M.CREW[kind] then -- the peons' red visor glow (lights the cockpit / saddle)
    for i, c in ipairs(M.CREW[kind]) do
      local hp = M.crewPoint(pose, kind, i, "head")
      local V = M.VISOR
      G.add(S, { pos = hp, col = { V.col[1] * fl, V.col[2] * fl, V.col[3] * fl }, range = V.range * k * c.k * 1.6, pri = V.pri }); n = n + 1
    end
  end
  return n
end

-- ---- effects ----------------------------------------------------------------------------------------------------------------
function M.fx(S, kind, pose, dt, o)
  o = o or {}
  if not (S and S.pool) or dt <= 0 then return end
  local low = S.low
  local rate = (o.rate or 1) * (low and 0.5 or 1)
  local mm = M.matrix(pose)
  local back = dirOf(mm, { 0, 0, -1 })
  local sp = o.speed or 0
  local fwd = dirOf(mm, { 0, 0, 1 })
  local fl = Cam.len(fwd); if fl > 1e-6 then fwd = { fwd[1] / fl, fwd[2] / fl, fwd[3] / fl } end
  local function chance(n) return love.math.random() < dt * n * rate end
  if kind == "swarm" then kind = "drone" end
  if o.dead then -- a burning wreck: smoke only
    for _, t in ipairs(M.THRUST[kind] or {}) do
      if chance(14) then local p = M.point(pose, t); Gfx.emit(S.pool, { pos = p, vel = { rnd(-2, 2), rnd(5, 10), rnd(-2, 2) }, life = 1.8, size = rnd(2, 4), grow = 2, col = { 0.09, 0.08, 0.08, 0.45 } }) end
    end
    return
  end
  for _, t in ipairs(M.THRUST[kind] or {}) do
    local p = M.point(pose, t)
    if kind == "sub" then -- the bubble trail off the prop
      if chance(30) then Gfx.emit(S.pool, { pos = { p[1] + rnd(-0.6, 0.6), p[2] + rnd(-0.6, 0.6), p[3] + rnd(-0.6, 0.6) }, vel = { back[1] * rnd(3, 6) + rnd(-1, 1), rnd(3, 7), back[3] * rnd(3, 6) + rnd(-1, 1) }, life = rnd(1.0, 1.8), size = rnd(0.2, 0.5), grav = -4, col = { 0.8, 0.92, 1.0, 0.55 } }) end
    elseif kind == "boat" then -- the jets' rooster tail + the wake
      local w = o.water or 0
      if chance(40) then Gfx.emit(S.pool, { pos = { p[1] + rnd(-0.5, 0.5), w + 0.3, p[3] + rnd(-0.5, 0.5) }, vel = { back[1] * rnd(8, 14) + rnd(-2, 2), rnd(6, 12), back[3] * rnd(8, 14) + rnd(-2, 2) }, grav = 30, life = 0.9, size = rnd(0.8, 1.6), grow = 1.8, col = { 0.9, 0.96, 1.0, 0.45 } }) end
    else -- engine light streaks + heat shimmer (a faint clear puff that grows)
      if chance(24) then Gfx.emit(S.pool, { pos = p, vel = { back[1] * rnd(14, 22) + rnd(-1, 1), back[2] * 18 + rnd(-1, 1), back[3] * rnd(14, 22) + rnd(-1, 1) }, life = 0.18, size = rnd(0.35, 0.6), stretch = 3, col = { 0.5, 0.95, 1.0, 0.9 }, add = true }) end
      if chance(10) then Gfx.emit(S.pool, { pos = p, vel = { back[1] * 8 + rnd(-1, 1), rnd(0, 2), back[3] * 8 + rnd(-1, 1) }, life = 0.7, size = rnd(0.8, 1.4), grow = 2.4, col = { 0.85, 0.88, 0.9, 0.09 } }) end
    end
  end
  if kind == "boat" then -- bow spray when it runs fast
    if sp > 8 and chance(18) then
      local b = M.point(pose, { (love.math.random() < 0.5) and -2.2 or 2.2, 0, 6.5 })
      local sd = dirOf(mm, { b[1] > pose.pos[1] and 1 or -1, 0, 0 })
      Gfx.emit(S.pool, { pos = { b[1], (o.water or 0) + 0.4, b[3] }, vel = { sd[1] * rnd(5, 9) + fwd[1] * 3, rnd(4, 8), sd[3] * rnd(5, 9) + fwd[3] * 3 }, grav = 30, life = 0.7, size = rnd(0.6, 1.2), grow = 1.6, col = { 0.92, 0.97, 1.0, 0.5 } })
    end
  end
  for _, d in ipairs(M.DOWN[kind] or {}) do -- rotor downwash: a faint push of air (dust near the ground is the shot's job)
    if chance(kind == "drone" and 2 or 6) then
      local p = M.point(pose, d)
      Gfx.emit(S.pool, { pos = p, vel = { rnd(-3, 3), -rnd(10, 16), rnd(-3, 3) }, life = 0.5, size = rnd(1.0, 2.0), grow = 2.2, col = { 0.8, 0.85, 0.9, 0.06 } })
    end
  end
end

return M
