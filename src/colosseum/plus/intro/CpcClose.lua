-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM: HEART OF ORRE - POST-CREDITS MONTAGE: THE CREW CLOSE-UPS (cpchase2). USER 2026-12-26: "A close-up of each
-- vehicle in its chase and an enemy driving it : the camera rarely lets them fill the frame". The opening got this in
-- cpintro15 (CpiChase.CU); this is the same beat for the sixteen montage chases (CpcChase). One close-up per chase: a
-- window of the chase clock (M.DUR, played at M.RATE so it lasts ~0.9 s on screen; the paths are not retimed) where the
-- camera locks onto one hunter craft (in its model space: an eye0 -> eye1 dolly, an aim, a fov push-in, handheld shake,
-- engine buzz, a little roll) so the craft fills the frame, its crew acting (lean into the turn, a shout, a point at the
-- legendary, a fist, the hand closing on the trigger; "doomed" = they look up and flinch just before its counter downs
-- them), the controls' glow on their visors; then the hard cut back. Each close-up sits right before that craft's own
-- shot / tether in the chase (the trigger closes -> cut -> the net / harpoon / grapple flies), after the location card.
-- The sub gets a lit cockpit window with its pilot (CpiCraft.CREW.sub + the gunship's canopy glass on the sub's bow,
-- cyan-lit). JIRACHI's hunters are all drones (remote craft, no crew): its close-up is a drone filling the frame,
-- searchlight on, lock-on chirp.
--   CpcClose.CU[id] = { t0, i = craft index, act }   CpcClose.at(id, lt) -> cu, u (0..1) or nil
--   CpcClose.crew(kind, act, u) -> CpiCraft draw o.crew overrides   CpcClose.camera(S, kind, pose, u, T) -> cam, face light
-- Original code. -- cpchase2

local M = {}
local sin, pi, max = math.sin, math.pi, math.max
M.OFF = false
M.DUR = 0.6 -- chase-clock seconds per close-up
M.RATE = 0.65 -- its slow motion (0.6 / 0.65 = 0.92 s on screen; +0.32 s real per chase)
M.stats = { cu = 0 }
local okCraft, Craft = pcall(require, "src.colosseum.plus.intro.CpiCraft")
if not okCraft or type(Craft) ~= "table" then Craft = nil end
local okA, Anime = pcall(require, "src.colosseum.plus.intro.CpiAnime")
if not okA or type(Anime) ~= "table" then Anime = nil end

-- per chase: t0 (chase clock), i = the craft (CpcChase.CH[id].hunt index), act
-- shoot = point, then the trigger (its shot follows at t0 + DUR + 0.05); tether = fist, then the grapple trigger;
-- doomed = aim and fire, then look up and flinch (its counter downs them); call = the rider points it out and shouts
M.CU = {
  groudon = { t0 = 2.65, i = 3, act = "tether" },  -- gunship: the grapple at 3.3
  kyogre = { t0 = 4.95, i = 1, act = "shoot" },    -- sub: the net at 5.6
  latias = { t0 = 5.35, i = 2, act = "shoot" },    -- bike: the net at 6.0
  latios = { t0 = 4.0, i = 1, act = "doomed" },    -- boat: downed by its counter at 4.8
  lugia = { t0 = 5.55, i = 2, act = "tether" },    -- gunship: the grapple at 6.2
  articuno = { t0 = 4.95, i = 3, act = "shoot" },  -- gunship: the missile at 5.6
  zapdos = { t0 = 3.55, i = 2, act = "tether" },   -- gunship: the grapple at 4.2
  moltres = { t0 = 3.95, i = 2, act = "shoot" },   -- gunship: the missile at 4.6
  regirock = { t0 = 4.35, i = 1, act = "tether" }, -- bike: the grapple at 5.0
  regice = { t0 = 4.55, i = 2, act = "shoot" },    -- bike: the net at 5.2
  registeel = { t0 = 3.95, i = 2, act = "tether" },-- bike: the grapple at 4.6
  rayquaza = { t0 = 4.15, i = 3, act = "tether" }, -- gunship: the grapple at 4.8
  jirachi = { t0 = 4.95, i = 2, act = "shoot" },   -- drone (no crew): the net at 5.6
  deoxys = { t0 = 4.35, i = 3, act = "tether" },   -- gunship: the grapple at 5.0
  celebi = { t0 = 5.15, i = 3, act = "call" },     -- bike: the rider calls the drone's net (5.8)
  hooh = { t0 = 4.15, i = 1, act = "tether" },     -- gunship: the grapple at 4.8
}
-- the camera per craft kind, in the craft's model space (+z forward; CpiCraft scale): eye0 -> eye1, aim (-> aim1), fov
M.VIEW = {
  bike = { eye0 = { 3.6, 4.2, 6.6 }, eye1 = { 2.4, 3.7, 4.3 }, aim = { 0, 2.9, 0.2 }, fov0 = 46, fov1 = 38, face = { 0.1, 0.25, 0.35 }, amp = 0.17 },
  gunship = { eye0 = { -6.5, 3.6, 13.0 }, eye1 = { -3.6, 2.7, 9.4 }, aim = { 0, 1.6, 6.6 }, aim1 = { 0, 1.85, 7.0 }, fov0 = 40, fov1 = 30, face = { 0.3, 0.5, 0.6 }, amp = 0.15, glass = 0.12 }, -- (low ahead of the nose, through the canopy's clear front: the peons' faces read)
  boat = { eye0 = { 6.8, 4.6, 14.0 }, eye1 = { 3.8, 3.7, 9.6 }, aim = { 0, 2.8, 1.8 }, fov0 = 44, fov1 = 34, face = { 0.1, 0.25, 0.35 }, amp = 0.17 },
  sub = { eye0 = { 6.0, 4.4, 14.5 }, eye1 = { 3.2, 3.3, 10.2 }, aim = { 0, 2.3, 4.4 }, aim1 = { 0, 2.5, 5.0 }, fov0 = 44, fov1 = 32, face = { 0.2, 0.45, 0.55 }, amp = 0.15 },
  drone = { eye0 = { 7.0, 3.6, 14.0 }, eye1 = { 4.0, 1.8, 9.5 }, aim = { 0, -0.3, 1.5 }, fov0 = 44, fov1 = 34, amp = 0.15 },
}

local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function ramp(x, a, b) return clamp01((x - a) / (b - a)) end
local function bump(x, a, b) if x <= a or x >= b then return 0 end; return sin((x - a) / (b - a) * pi) end

-- the close-up live at lt? -> its entry, u (0..1)
function M.at(id, lt)
  if M.OFF then return nil end
  local C = M.CU[id]
  if not (C and lt) then return nil end
  if lt < C.t0 or lt >= C.t0 + M.DUR then return nil end
  return C, (lt - C.t0) / M.DUR
end
-- after the close-up, until its shot / tether is away: the gunner keeps the trigger closed (continuity across the cut)
function M.after(id, lt)
  local C = M.CU[id]
  if M.OFF or not (C and lt) then return false end
  return lt >= C.t0 + M.DUR and lt < C.t0 + M.DUR + 0.35 and C.act ~= "call" and C.act ~= "doomed"
end

-- the crew's pose overrides (CpiCraft draw o.crew) for act at u
function M.crew(kind, act, u)
  local lean = -0.22 - 0.1 * sin(u * pi)
  local shout = bump(u, -0.05, 0.42)
  if kind == "bike" or kind == "sub" then
    local c = { lean = lean, look = 0.25 * (1 - u), jolt = shout, up = 0.12 * shout }
    if act == "tether" then c.fist = bump(u, 0.0, 0.5); c.trigger = ramp(u, 0.45, 0.92)
    elseif act == "call" then c.point = ramp(u, 0.0, 0.25) * (1 - ramp(u, 0.8, 1.0)); c.jolt = max(shout, bump(u, 0.5, 0.95)); c.fist = ramp(u, 0.8, 1.0)
    elseif act == "doomed" then c.point = bump(u, 0.0, 0.5); c.up = 0.35 * ramp(u, 0.55, 0.85); c.jolt = max(shout, bump(u, 0.7, 1.0))
    else c.point = bump(u, -0.05, 0.55); c.trigger = ramp(u, 0.45, 0.95) end
    if kind == "sub" then c.lean = lean * 0.5 end
    return c
  end
  -- two crew: [1] the pilot (banks, shouts, points it out), [2] the gunner (looks along the gun, the trigger closes)
  local p = { look = 0.3 * (1 - u), jolt = shout, up = 0.1 * shout, point = bump(u, -0.05, 0.6) }
  local g = { look = -0.15, trigger = ramp(u, 0.35, 0.9) }
  if act == "tether" then g.fist = bump(u, 0.0, 0.4); g.trigger = ramp(u, 0.4, 0.92); p.point = bump(u, -0.05, 0.5); p.fist = ramp(u, 0.55, 0.9) * 0.6
  elseif act == "doomed" then
    g.trigger = ramp(u, 0.1, 0.4) * (1 - ramp(u, 0.6, 0.75))
    local lk = ramp(u, 0.55, 0.85)
    p.up, g.up = 0.38 * lk, 0.42 * lk
    p.jolt = max(shout, bump(u, 0.7, 1.0)); g.jolt = bump(u, 0.72, 1.0)
    p.point = bump(u, -0.05, 0.45)
  end
  return { lean = lean, [1] = p, [2] = g }
end

-- the close-up camera on the craft (pose = its CpiCraft pose this frame) -> S.cam, the visor light { pos, col }, the aim point
function M.camera(S, kind, pose, u, T)
  if not Craft then return nil end
  local V = M.VIEW[kind] or M.VIEW.gunship
  local e = u * u * (3 - 2 * u)
  local function lerp3(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
  local eye = Craft.point(pose, lerp3(V.eye0, V.eye1, e))
  local aim = Craft.point(pose, V.aim1 and lerp3(V.aim, V.aim1, e) or V.aim)
  local k = pose.k or 1
  local h = Anime and Anime.handheld(T or u, V.amp * k) or { 0, 0, 0 }
  local buzz = 0.045 * k * sin((T or u) * 47) -- (engine vibration)
  local cam = { eye = { eye[1] + h[1], eye[2] + h[2] + buzz, eye[3] + h[3] }, at = aim, fov = V.fov0 + (V.fov1 - V.fov0) * (1 - (1 - u) ^ 3), roll = 3 * sin(u * pi) }
  local face
  local c1 = V.face and Craft.CREW and Craft.CREW[kind] and Craft.CREW[kind][1]
  if c1 then face = { Craft.point(pose, { c1.at[1], c1.at[2] + 1.3 * c1.k, c1.at[3] + 0.5 * c1.k + 0.9 }), V.face } end
  M.stats.cu = M.stats.cu + 1
  return cam, face, aim
end

return M
