-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro9): LIVE-ACTION-ANIME DIRECTION. The user (2026-12-26): "Add custom animations to
-- make the cutscenes more detailed and actiony like a live action anime". Shot-side helpers + the player-side state:
--   M.hit(S, key, lt, t, o)  once when the shot's clock passes t: o.stop = hit-stop (real seconds; the shot's clock and
--                            every clip freeze), o.flash (white), o.invert (real seconds of a colour-inverted impact frame),
--                            o.kick (handheld shake impulse, world units), o.lines (seconds of speed lines toward o.at),
--                            o.zoom (radial smear), o.dust = { pos, n, col } (a kick-up burst), o.glint = world point
--   M.slow(S, lt, segs)      speed ramps: segs = { { t0, t1, scale } ... } (slow-mo before a strike, > 1 to catch up)
--   M.whip(lt, t, dur)       a whip pan's 0..1 (a hard ease) + the smear for it (S.anime.mblur)
--   M.crash(lt, t, dur, f0, f1) a crash zoom's fov
--   M.handheld(T, amp)       a slow operator sway for the eye
--   M.lines(S, at, a)        speed lines toward a world point this frame (a = alpha)
--   M.glint(S, pos, size, a) a camera-facing four-point star
-- The player calls M.step (real dt: consumes the shot's requests, decays timers), M.scale (0 during a hit-stop), M.grade
-- (flash / invert / smear into the final pass) and M.overlay (speed lines, glints) after the final image.
-- Accents are kept short and sparse ("used tastefully"): the lighting and motion stay the realistic base.
-- Original code. -- cpintro9

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local M = {}
local sin, cos, pi, max, min, floor, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.floor, math.sqrt
M.stats = { hits = 0, stops = 0, inverts = 0 }
M.MAX_STOP = 0.12 -- s (a hit-stop never longer)
M.MAX_INVERT = 0.07 -- s (2-4 frames)

local function req(S) S.anime = S.anime or {}; return S.anime end
M.OFF = os and os.getenv and os.getenv("CPI_NOACT") == "1" -- (harness: the before frames, the whole layer off)

function M.hit(S, key, lt, t, o)
  if M.OFF or lt < t then return false end
  S.mem = S.mem or {}
  local mk = "anime_hit_" .. key
  if S.mem[mk] then return false end
  S.mem[mk] = true
  local A = req(S)
  A.hits = A.hits or {}
  A.hits[#A.hits + 1] = o or {}
  M.stats.hits = M.stats.hits + 1
  local d = o and o.dust
  if d and S.pool then M.dust(S, d.pos, d.n or 24, d.col, d.spread) end
  return true
end

function M.dust(S, pos, n, col, spread)
  col = col or { 0.85, 0.78, 0.66, 0.75 }
  spread = spread or 6
  for _ = 1, n do
    local a = love.math.random() * 2 * pi
    local s = spread * (0.5 + love.math.random())
    Gfx.emit(S.pool, { pos = { pos[1] + cos(a) * 1.5, pos[2] + 0.5, pos[3] + sin(a) * 1.5 },
      vel = { cos(a) * s, 1.5 + love.math.random() * spread * 0.6, sin(a) * s }, life = 0.7 + love.math.random() * 0.6,
      size = 1.2 + love.math.random() * 2.2, grow = 2.5, drag = 2.2, grav = 3, col = { col[1], col[2], col[3], col[4] or 0.75 }, add = false })
  end
end

function M.slow(S, lt, segs)
  local s = 1
  if M.OFF then S.timeScale = 1; return 1 end
  for _, g in ipairs(segs) do if lt >= g[1] and lt < g[2] then s = g[3] end end
  S.timeScale = s
  return s
end

function M.whip(lt, t, dur)
  local x = (lt - t) / dur
  if x <= 0 then return 0, 0 end
  if x >= 1 then return 1, 0 end
  local k = x < 0.5 and 4 * x * x * x or 1 - (-2 * x + 2) ^ 3 / 2 -- ease in-out cubic: most of the turn in the middle
  local v = x < 0.5 and 12 * x * x or 3 * (-2 * x + 2) ^ 2 -- its speed (0..3)
  return k, v / 3
end

function M.crash(lt, t, dur, f0, f1)
  local x = (lt - t) / dur
  if x <= 0 then return f0 end
  if x >= 1 then return f1 end
  return f0 + (f1 - f0) * (1 - (1 - x) ^ 4)
end

function M.handheld(T, amp)
  local s = Cam.shake(T, amp, 0.9)
  local q = Cam.shake(T + 11.3, amp * 0.35, 3.1)
  return { s[1] + q[1], s[2] + q[2], s[3] + q[3] }
end

function M.lines(S, at, a, n) if M.OFF then return end; local A = req(S); A.lines = { at = at, a = a or 0.5, n = n } end
function M.glint(S, pos, size, a) if M.OFF then return end; local A = req(S); A.glints = A.glints or {}; A.glints[#A.glints + 1] = { pos, size or 1, a or 1 } end
function M.smear(S, dx, dy) if M.OFF then return end; local A = req(S); A.mblur = { dx, dy } end -- screen-space smear (fractions of the picture)

-- an up vector turned by ang (radians) about fwd (barrel rolls, banking)
function M.rollUp(fwd, ang, up0)
  local f = Cam.norm(fwd)
  local u = up0 or { 0, 1, 0 }
  local c, s = cos(ang), sin(ang)
  local fx = Cam.cross(f, u)
  local d = Cam.dot(f, u)
  return Cam.norm({ u[1] * c + fx[1] * s + f[1] * d * (1 - c), u[2] * c + fx[2] * s + f[2] * d * (1 - c), u[3] * c + fx[3] * s + f[3] * d * (1 - c) })
end
-- roll an actor spec about its BODY centre (hc units up its up vector), not its feet: Mew hovers well above its origin,
-- so a roll about the origin swung it across the frame
function M.rollAbout(spec, ang, hc)
  if ang == 0 then return spec end
  local u0 = Cam.norm(spec.up or { 0, 1, 0 })
  local u1 = M.rollUp(spec.fwd, ang, u0)
  local p = spec.pos
  spec.pos = { p[1] + (u0[1] - u1[1]) * hc, p[2] + (u0[2] - u1[2]) * hc, p[3] + (u0[3] - u1[3]) * hc }
  spec.up = u1
  return spec
end
-- a barrel roll's angle: one full turn over dur from t (eased), 0 outside
function M.roll(lt, t, dur, dir)
  local x = (lt - t) / dur
  if M.OFF or x <= 0 or x >= 1 then return 0 end
  return (dir or 1) * 2 * pi * (x * x * (3 - 2 * x))
end
-- a smooth 0 -> 1 -> 0 bump over [t, t + dur]
function M.bump(lt, t, dur) local x = (lt - t) / dur; if M.OFF or x <= 0 or x >= 1 then return 0 end; return sin(x * pi) end

-- a direction in an actor's model space (its +z = fwd, +y = up): for CpiRig "aim" ops at a world target
function M.toModel(dir, fwd, up)
  local z = Cam.norm(fwd)
  local x = Cam.norm(Cam.cross(up or { 0, 1, 0 }, z))
  local y = Cam.cross(z, x)
  return { Cam.dot(dir, x), Cam.dot(dir, y), Cam.dot(dir, z) }
end
-- the captors' hand-keyed poses (their disc models carry only the field clips): CpiRig ops for a humanoid, k = 0..1 the
-- pose's weight, t = time (s) for the cycles. cower = hunched, arms over the head; duck = deeper, head tucked;
-- point = the right arm out at aim (model space, default straight ahead); fire = both hands up at aim (a levelled
-- weapon), recoil on each shot by t; run = legs and arms pumping, the body leaning in; flail = arms thrown up (thrown back)
function M.crewFx(kind, k, t, aim)
  if M.OFF or k <= 0.001 then return nil end
  local fx = {}
  if kind == "cower" or kind == "duck" then
    local d = kind == "duck" and 1.35 or 1
    fx[#fx + 1] = { "bend", "spine", 0.42 * d * k, { 1, 0, 0 } }
    fx[#fx + 1] = { "bend", "head", 0.3 * d * k, { 1, 0, 0 } }
    fx[#fx + 1] = { "aim", "armL", { 0.35, 0.85, 0.45 }, 0.85 * k }
    fx[#fx + 1] = { "aim", "armR", { -0.35, 0.85, 0.45 }, 0.85 * k }
    fx[#fx + 1] = { "bend", "spine", 0.03 * sin(t * 23) * k, { 0, 0, 1 } } -- trembling
  elseif kind == "point" then
    fx[#fx + 1] = { "aim", "armR", aim or { -0.1, 0.25, 1 }, k }
    fx[#fx + 1] = { "bend", "spine", -0.06 * k, { 1, 0, 0 } }
  elseif kind == "fire" then
    local a = aim or { 0, 0.1, 1 }
    local kick = 0.12 * max(0, sin(t * 26)) ^ 6
    fx[#fx + 1] = { "aim", "armR", { a[1] - 0.06, a[2] + kick, a[3] }, k }
    fx[#fx + 1] = { "aim", "armL", { a[1] + 0.12, a[2] + kick, a[3] }, 0.85 * k }
    fx[#fx + 1] = { "bend", "spine", -kick * k, { 1, 0, 0 } }
  elseif kind == "run" then
    local ph = t * 11
    fx[#fx + 1] = { "bend", "spine", 0.22 * k, { 1, 0, 0 } }
    fx[#fx + 1] = { "aim", "legL", { 0, -1, 0.75 * sin(ph) }, k }
    fx[#fx + 1] = { "aim", "legR", { 0, -1, -0.75 * sin(ph) }, k }
    fx[#fx + 1] = { "aim", "armL", { 0.2, -0.75, -0.8 * sin(ph) }, 0.8 * k }
    fx[#fx + 1] = { "aim", "armR", { -0.2, -0.75, 0.8 * sin(ph) }, 0.8 * k }
  elseif kind == "flail" then
    fx[#fx + 1] = { "aim", "armL", { 0.6, 0.7, -0.4 + 0.3 * sin(t * 17) }, k }
    fx[#fx + 1] = { "aim", "armR", { -0.6, 0.7, -0.4 + 0.3 * sin(t * 19 + 1) }, k }
    fx[#fx + 1] = { "bend", "head", -0.3 * k, { 1, 0, 0 } }
  end
  return fx
end

-- ---- the player's side ----------------------------------------------------------------------------------------------------
function M.reset(P) P.an = { stop = 0, inv = 0, flash = 0, kick = 0, lines = 0, zoom = 0 } end
function M.step(P, S, dt)
  local an = P.an or {}; P.an = an
  local A = S.anime
  if A and A.hits then
    for _, o in ipairs(A.hits) do
      if o.stop then an.stop = max(an.stop or 0, min(M.MAX_STOP, o.stop)); M.stats.stops = M.stats.stops + 1 end
      if o.invert then an.inv = max(an.inv or 0, min(M.MAX_INVERT, o.invert)); M.stats.inverts = M.stats.inverts + 1 end
      if o.flash then an.flash = max(an.flash or 0, o.flash) end
      if o.kick then an.kick = max(an.kick or 0, o.kick) end
      if o.lines then an.lines = max(an.lines or 0, o.lines); an.linesAt = o.at end
      if o.zoom then an.zoom = max(an.zoom or 0, o.zoom); an.zoomAt = o.at end
      if o.glint then an.glint = { o.glint, 0.35 } end
    end
    A.hits = nil
  end
  -- (the hit-stop decays first so the frozen frame lasts exactly its time)
  if (an.stop or 0) > 0 then an.stop = an.stop - dt end
  an.inv = max(0, (an.inv or 0) - dt)
  an.flash = max(0, (an.flash or 0) - dt * 4.0)
  an.kick = (an.kick or 0) * math.exp(-dt * 7); if an.kick < 0.02 then an.kick = 0 end
  an.lines = max(0, (an.lines or 0) - dt)
  an.zoom = max(0, (an.zoom or 0) - dt * 0.35)
  if an.glint then an.glint[2] = an.glint[2] - dt; if an.glint[2] <= 0 then an.glint = nil end end
end
function M.scale(P) local an = P.an; return (an and (an.stop or 0) > 0) and 0 or 1 end
function M.kick(P) return P.an and P.an.kick or 0 end
-- into the final grade (a copy the player owns)
function M.grade(P, S, grade, vp)
  local an = P.an or {}
  if (an.flash or 0) > 0 then grade.flash = max(grade.flash or 0, min(0.85, an.flash)) end
  if (an.inv or 0) > 0 then grade.invert = 1 end
  local A = S.anime
  if A and A.mblur then grade.mblur = A.mblur end
  if (an.zoom or 0) > 0.002 then
    grade.zblur = an.zoom
    local cx, cy = 0.5, 0.5
    if an.zoomAt and vp then local sx, sy = Cam.project(vp, an.zoomAt); if sx then cx, cy = sx, sy end end
    grade.zc = { cx, 1 - cy }
  end
  return grade
end

-- speed lines (thin wedges from the picture's edge toward a point, re-dealt every 1/24 s) and glints, screen space
function M.overlay(P, S, vp, T, x, y, w, h)
  local g = love.graphics
  local an = P.an or {}
  local A = S.anime or {}
  local la, at = 0, nil
  if A.lines then la, at = A.lines.a, A.lines.at end
  if (an.lines or 0) > 0 then la = max(la, min(0.7, an.lines * 2.2)); at = at or an.linesAt end
  if la > 0.01 then
    local cx, cy = x + w / 2, y + h / 2
    if at and vp then local sx, sy = Cam.project(vp, at); if sx then cx, cy = x + sx * w, y + sy * h end end
    local R = sqrt(w * w + h * h)
    local seed = floor(T * 24)
    local n = (A.lines and A.lines.n) or 46
    g.setScissor(x, y, w, h)
    for i = 1, n do
      local r1 = ((seed * 7919 + i * 104729) % 1000) / 1000
      local r2 = ((seed * 6271 + i * 15485863) % 1000) / 1000
      local ang = (i + r1 * 0.8) / n * 2 * pi
      local inner = R * (0.22 + 0.16 * r2)
      local wd = (0.004 + 0.007 * r1) * R
      local ca, sa = cos(ang), sin(ang)
      local px, py = -sa, ca
      g.setColor(1, 1, 1, la * (0.35 + 0.65 * r2))
      g.polygon("fill", cx + ca * inner, cy + sa * inner,
        cx + ca * R + px * wd, cy + sa * R + py * wd, cx + ca * R - px * wd, cy + sa * R - py * wd)
    end
    g.setScissor()
  end
  local gl = A.glints or {}
  if an.glint then gl[#gl + 1] = { an.glint[1], 1.6, min(1, an.glint[2] * 4) } end
  if #gl > 0 and vp then
    g.setBlendMode("add")
    for _, q in ipairs(gl) do
      local sx, sy = Cam.project(vp, q[1])
      if sx then
        local px, py, s, a = x + sx * w, y + sy * h, h * 0.035 * q[2], q[3]
        local rot = T * 1.7
        for k = 0, 1 do
          local an2 = rot + k * pi / 2
          local ca, sa = cos(an2), sin(an2)
          g.setColor(1, 0.95, 0.85, 0.85 * a)
          g.polygon("fill", px - ca * s, py - sa * s, px - sa * s * 0.06, py + ca * s * 0.06, px + ca * s, py + sa * s, px + sa * s * 0.06, py - ca * s * 0.06)
        end
        g.setColor(1, 1, 1, 0.6 * a); g.circle("fill", px, py, s * 0.12)
      end
    end
    g.setBlendMode("alpha")
  end
  g.setColor(1, 1, 1, 1)
end

return M
