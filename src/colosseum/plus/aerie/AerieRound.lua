-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CPLUS-AERIE2-3 (cpaerie2c; USER 2026-12-26: "Polish the ship in aerie it should be the same ... we have on the
-- cutscenes indoors looks too cluttered it should look like the inside of our cutscenes ship the rooms should be round"):
-- THE AERIE II's ROUND ROOMS, built from the opening cinematic's own set pieces (no disc geometry, nothing from any game).
-- A + room that carries `round = { ... }` (rooms/aerie2_hold.lua, aerie2_deck.lua) is drawn as one of the intro's round
-- halls (intro/CpiSet.lab): a dark polished floor with cyan light inlays, a ring of tall satin panels with vertical neon
-- strips and the skirting, wall racks with LED rows, the overhead light rings on their spokes, the stepped dais with its gold
-- ring and hazard band, the intro's consoles (intro/CpiSet6.console) in an arc round the edge, the intro's containment
-- capsules (intro/CpiSet11.tubes: empty, frosted) and - on the deck - the manifest's holo table in the middle. Same palette
-- (CpiSet.C) and the same lit shader (intro/CpiGfx). The room's rectangular ground still gives the floor / bounds and its
-- `blocks` keep Wes inside the ring (the room file builds them); the ground mesh itself is not drawn (hm/HmGround
-- `roundHide`). The camera side of the ring (+z, south) drops to a low parapet so the field camera sees in.
-- round = { kind = "hold" | "deck", cx, cz, R, H, low, gaps = { { deg, half } }, dais = { x, z, r }, caps = { { x, z } },
--   capR, capY0, capY1, consoles = { deg, ... }, consR, holo = { x, z, r }, pts = { { x, y, z, r, g, b } } }
-- Angles: x = cos(a), z = sin(a) (90 = south / the camera side, -90 = north). -- cpaerie2c

local M = {}
local sin, cos, pi, rad, max, min, sqrt = math.sin, math.cos, math.pi, math.rad, math.max, math.min, math.sqrt
M.stats = { builds = 0, draws = 0, verts = 0, err = nil }
M.state = nil

local function lowGfx()
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end

-- a rotation about y by a, then a move to (cx, cz): fn(p, n) for Geo:box / torus
local function place(a, cx, cz)
  local c, s = cos(a), sin(a)
  return function(p, n)
    local q = { p[1] * c - p[3] * s + cx, p[2], p[1] * s + p[3] * c + cz }
    if n then return q, { n[1] * c - n[3] * s, n[2], n[1] * s + n[3] * c } end
    return q
  end
end
M.place = place

-- the wall's height at angle a: full on the far side, easing down to the low parapet on the camera side (+z)
function M.heightAt(rd, a)
  local s = sin(a)
  local t = max(0, min(1, (s - 0.12) / 0.45))
  t = t * t * (3 - 2 * t)
  return rd.H + ((rd.low or 14) - rd.H) * t
end
-- is angle a (radians) inside one of the doorway gaps?
function M.inGap(rd, a)
  for _, g in ipairs(rd.gaps or {}) do
    local d = (math.deg(a) - g[1]) % 360
    if d > 180 then d = d - 360 end
    if math.abs(d) <= g[2] then return true end
  end
  if rd.damage and require("src.colosseum.plus.aerie.AerieWreck").inBreach(rd, a) then return true end -- cpwround1: a wreck's torn breach (no wall there)
  return false
end
-- cpwround1: a wrecked room's buckled panel / dead neon strip (plus/aerie/AerieWreck draws its own); always false for a clean room
function M.gone(rd, i) return rd.damage ~= nil and require("src.colosseum.plus.aerie.AerieWreck").gone(rd, i) end
function M.dead(rd, i) return rd.damage ~= nil and require("src.colosseum.plus.aerie.AerieWreck").dead(rd, i) end

-- an arc of pipe (radius r) on a circle of radius rr at height y, angles a0..a1
local function arcPipe(S11, geo, cx, cz, rr, y, a0, a1, r, n, col, e)
  local steps = max(4, math.floor((a1 - a0) / (2 * pi) * 72))
  local px, pz = cx + cos(a0) * rr, cz + sin(a0) * rr
  for i = 1, steps do
    local a = a0 + (a1 - a0) * i / steps
    local qx, qz = cx + cos(a) * rr, cz + sin(a) * rr
    S11.pipe(geo, { px, y, pz }, { qx, y, qz }, r, n, col, e)
    px, pz = qx, qz
  end
end

-- copy a geo's vertices into another, moved by (dx, dz)
local function append(dst, src, dx, dz)
  for _, v in ipairs(src.v) do dst.v[#dst.v + 1] = { v[1] + dx, v[2], v[3] + dz, v[4], v[5], v[6], v[7], v[8], v[9], v[10] } end
end

function M.build(rd, low)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local Set = require("src.colosseum.plus.intro.CpiSet")
  local S6 = require("src.colosseum.plus.intro.CpiSet6")
  local S11 = require("src.colosseum.plus.intro.CpiSet11")
  local C = Set.C
  local cx, cz, R, H = rd.cx or 0, rd.cz or 0, rd.R or 200, rd.H or 110
  local seg = low and 64 or 128
  local shell, floor, glow, dais, cons, screens, holo = Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo()
  local SATIN = { 0.26, 0.28, 0.34 }   -- (rd1: the intro's 0.5 satin read as a flat pale-blue disc from the field camera)
  -- ---- the floor: the polished dark disc, the hull's dark beyond the parapet, the light inlays
  floor:cyl(cx, cz, R + 2, R + 2, -1, 0, seg, C.floor, 0, true)
  floor:cyl(cx, cz, R * 1.9, R * 1.9, -2.4, -1.4, seg, { 0.015, 0.017, 0.024 }, 0, true)
  for _, k in ipairs({ 0.42, 0.7, 0.93 }) do glow:torus(cx, 0.15, cz, R * k, 0.7, seg, 4, C.cyan, 1) end
  local nRad = 16
  for i = 0, nRad - 1 do
    local a = (i + 0.5) / nRad * 2 * pi
    if not M.inGap(rd, a) then glow:box(R * 0.44, 0.05, -0.5, R - 8, 0.25, 0.5, C.cyan, 0.55, place(a, cx, cz)) end
  end
  -- ---- the wall: the dark shell, a ring of tall satin panels with neon strips + skirting, the low parapet toward the camera
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * pi, (i + 1) / seg * 2 * pi
    if not M.inGap(rd, (a0 + a1) / 2) then
      local h0, h1 = M.heightAt(rd, a0), M.heightAt(rd, a1)
      local p00, p10 = { cx + cos(a0) * (R + 1), 0, cz + sin(a0) * (R + 1) }, { cx + cos(a1) * (R + 1), 0, cz + sin(a1) * (R + 1) }
      local p01, p11 = { p00[1], h0, p00[3] }, { p10[1], h1, p10[3] }
      shell:quad(p00, p01, p11, p10, C.dark, 0)
      -- the top of the wall (a 10 u thick rim, so the parapet reads as solid from above)
      local q01, q11 = { cx + cos(a0) * (R + 11), h0, cz + sin(a0) * (R + 11) }, { cx + cos(a1) * (R + 11), h1, cz + sin(a1) * (R + 11) }
      shell:quad(p01, q01, q11, p11, C.gunmetal, 0)
      local o00, o10 = { q01[1], 0, q01[3] }, { q11[1], 0, q11[3] }
      shell:quad(q01, o00, o10, q11, { 0.12, 0.13, 0.16 }, 0)
    end
  end
  local nP = 36
  local half = R * math.tan(pi / nP) * 0.82
  for i = 0, nP - 1 do
    local ac = (i + 0.5) / nP * 2 * pi
    local as = i / nP * 2 * pi
    local h = M.heightAt(rd, ac)
    local f = place(ac, cx, cz)
    if not M.inGap(rd, ac) and not M.gone(rd, i) then -- cpwround1: (a wreck's buckled panel is drawn leaning by AerieWreck)
      if h > 30 then
        shell:box(R - 5, 4, -half, R - 1, h - 6, half, C.wall, 0, f)                       -- the tall panel
        shell:box(R - 9, 0, -half * 0.9, R - 1, 4, half * 0.9, C.gunmetal, 0, f)          -- the skirting
        if i % 3 == 1 and h > 70 then                                                      -- a wall rack with LED rows
          shell:box(R - 9, 8, -half * 0.6, R - 5, 46, half * 0.6, { 0.1, 0.11, 0.14 }, 0, f)
          for k = 0, (low and 4 or 9) do
            local y = 11 + k * 3.4
            shell:box(R - 9.3, y, -half * 0.56, R - 9, y + 2.4, half * 0.56, { 0.18, 0.2, 0.24 }, 0, f)
            for j = 0, 5 do
              local z = -half * 0.5 + j * half * 0.19
              glow:box(R - 9.45, y + 0.9, z, R - 9.3, y + 1.4, z + 0.8, (j + k) % 5 == 0 and { 1.0, 0.6, 0.15 } or C.green, 0.9, f)
            end
          end
        end
      else
        shell:box(R - 4, 0, -half, R + 1, h, half, C.wall, 0, f)                           -- the parapet's satin face
        glow:box(R - 4.4, h - 2.2, -half, R - 3.9, h - 1.2, half, C.cyan, 0.85, f)           -- its neon top line
      end
    end
    if not M.inGap(rd, as) and not M.dead(rd, i) then -- cpwround1: (dead / flickering strips: AerieWreck)
      local hs = M.heightAt(rd, as)
      if hs > 30 then glow:box(R - 6, 6, -0.7, R - 5, hs - 10, 0.7, C.cyan, 0.85, place(as, cx, cz)) end -- the vertical strip
    end
  end
  -- ---- the cornice and the overhead light rings (the full-height arc only: the camera side stays open)
  local fullA0, fullA1 = nil, nil
  for i = 90, 450 do -- (unwrapped from the camera side round: the full arc is one run)
    local a = rad(i)
    if M.heightAt(rd, a) >= H - 0.5 then fullA0 = fullA0 or a; fullA1 = a end
  end
  if fullA0 then
    for i = 0, seg - 1 do
      local a0, a1 = pi / 2 + i / seg * 2 * pi, pi / 2 + (i + 1) / seg * 2 * pi
      if a0 >= fullA0 and a1 <= fullA1 + 1e-6 and not M.inGap(rd, (a0 + a1) / 2) then
        local am = (a0 + a1) / 2
        local w = R * (a1 - a0) / 2 + 0.6
        shell:box(R - 16, H - 4, -w, R + 1, H, w, C.gunmetal, 0, place(am, cx, cz))
        glow:box(R - 16.5, H - 5.2, -w, R - 15.5, H - 4.2, w, C.cyan, 0.8, place(am, cx, cz))
      end
    end
    local WHITE = { 0.85, 0.95, 1.0 }
    -- (rd1: a ring at 0.62 R / 1.4 thick crossed the whole field view as a bright band - now one thin ring near the wall
    -- and a violet line under the cornice, both above the far half only)
    arcPipe(S11, glow, cx, cz, R * 0.86, H - 8, fullA0, fullA1, 0.7, low and 4 or 6, WHITE, 0.8)
    arcPipe(S11, glow, cx, cz, R - 17, H - 6, fullA0, fullA1, 0.5, low and 4 or 6, C.violet, 1)
    for k = 0, 8 do                                                                          -- the ring's hangers to the cornice
      local a = fullA0 + (fullA1 - fullA0) * k / 8
      S11.pipe(dais, { cx + cos(a) * R * 0.86, H - 8, cz + sin(a) * R * 0.86 }, { cx + cos(a) * (R - 14), H - 3, cz + sin(a) * (R - 14) }, 0.6, 6, C.gunmetal, 0)
    end
  end
  -- ---- the doorway frames (each gap: two lit posts, a lintel, a lit threshold)
  for _, g in ipairs(rd.gaps or {}) do
    local h = min(M.heightAt(rd, rad(g[1])), 54)
    for _, s in ipairs({ -1, 1 }) do
      local a = rad(g[1] + s * g[2])
      local f = place(a, cx, cz)
      shell:box(R - 10, 0, -4, R + 4, max(h, 20), 4, C.gunmetal, 0, f)
      glow:box(R - 10.4, 2, -1, R - 10, max(h, 20) - 3, 1, C.cyan, 0.9, f)
    end
    if h > 30 then
      local am = rad(g[1])
      local w = R * rad(g[2]) + 4
      shell:box(R - 10, h - 6, -w, R + 4, h, w, C.gunmetal, 0, place(am, cx, cz))
      glow:box(R - 10.4, h - 4, -w + 4, R - 10, h - 3, w - 4, C.gold, 0.9, place(am, cx, cz))
    end
    glow:box(R - 12, 0.05, -R * rad(g[2]), R - 9, 0.3, R * rad(g[2]), C.gold, 0.8, place(rad(g[1]), cx, cz))
  end
  -- ---- the stepped dais (the intro's: gunmetal step, satin top, the gold ring, the hazard band)
  local d = rd.dais
  if d then
    local x, z, r = d[1], d[2], d[3]
    dais:cyl(x, z, r, r, 0, 1.4, seg, C.gunmetal, 0, true)
    dais:cyl(x, z, r - 8, r - 8, 1.4, 2.6, seg, SATIN, 0, true)
    glow:torus(x, 1.5, z, r - 0.4, 0.45, seg, 4, C.gold, 0.9)
    glow:torus(x, 2.7, z, (r - 8) * 0.62, 0.35, seg, 4, C.cyan, 0.8)                -- a light inlay ring on the top
    for i = 0, 7 do glow:box((r - 8) * 0.66, 2.62, -0.35, r - 10, 2.75, 0.35, C.cyan, 0.5, place(i / 8 * 2 * pi + pi / 8, x, z)) end
    local nS = low and 24 or 48
    for i = 0, nS - 1 do
      local a = i / nS * 2 * pi
      dais:box(r - 1.2, 0.2, -2.2 * r / 58, r - 0.2, 1.3, 2.2 * r / 58, i % 2 == 0 and { 0.95, 0.75, 0.15 } or { 0.08, 0.08, 0.09 }, 0, place(a, x, z))
    end
  end
  -- ---- the capsules (the intro's, emptied): a plinth under each, then CpiSet11's fittings / glass / frost / lights
  local caps
  if rd.caps and #rd.caps > 0 then
    local TR, Y0, Y1 = rd.capR or 14, rd.capY0 or 8, rd.capY1 or 56
    for _, t in ipairs(rd.caps) do
      dais:cyl(t[1], t[2], TR + 5, TR + 5, 0, 5, 36, C.gunmetal, 0, true)
      glow:torus(t[1], 0.3, t[2], TR + 5.6, 0.5, 36, 4, C.cyan, 1)
    end
    local okC, cC = pcall(S11.tubes, { dais = dais }, { tubes = rd.caps, r = TR, y0 = Y0, y1 = Y1, H = H }, C, low)
    if okC then caps = cC else M.stats.err = "caps: " .. tostring(cC) end
  end
  -- ---- the consoles (the intro's detailed console, moved from its r 64 out to the ring)
  local rc = rd.consR or (R - 46)
  for _, deg in ipairs(rd.consoles or {}) do
    local a = rad(deg)
    local tc, ts, tg = Gfx.geo(), Gfx.geo(), Gfx.geo()
    local okS = pcall(S6.console, { cons = tc, screens = ts, glow = tg }, a, C, low)
    if okS then
      local dx, dz = cx + cos(a) * (rc - 64), cz + sin(a) * (rc - 64)
      append(cons, tc, dx, dz); append(screens, ts, dx, dz); append(glow, tg, dx, dz)
    end
  end
  -- ---- the holo table (the deck): a round table, its projector ring and the manifest's globe (drawn turning, additive)
  local h = rd.holo
  if h then
    local x, z, r = h[1], h[2], h[3]
    dais:cyl(x, z, r * 0.7, r * 0.55, 0, 11, 40, C.gunmetal, 0, true)
    dais:cyl(x, z, r, r, 11, 13, 48, C.pearl, 0, true)
    dais:cyl(x, z, r * 0.82, r * 0.82, 13, 13.4, 48, C.dark, 0, true)
    glow:torus(x, 13.2, z, r - 0.6, 0.5, 48, 4, C.cyan, 1)
    glow:torus(x, 13.5, z, r * 0.5, 0.4, 40, 4, C.cyan, 1)
    local Y = 34
    holo:sphere(0, 0, 0, r * 0.62, 24, 8, { 0.25, 0.7, 1.0 }, 1, -pi / 2, pi / 2, 0.9)
    for k = -2, 2 do holo:torus(0, k * r * 0.18, 0, r * 0.62 * sqrt(max(0.05, 1 - (k * 0.29) ^ 2)), 0.25, 40, 3, C.cyan, 1) end
    for i = 0, 15 do -- the sixteen manifest marks round the globe's equator (one per legendary)
      local a = i / 16 * 2 * pi
      holo:sphere(cos(a) * r * 0.66, sin(i * 1.7) * r * 0.25, sin(a) * r * 0.66, 1.3, 8, 4, i % 4 == 0 and { 1.0, 0.65, 0.25 } or { 0.75, 0.45, 1.0 }, 1)
    end
    holo:cyl(0, 0, r * 0.45, r * 0.1, -(Y - 13.6), -r * 0.5, 32, { 0.3, 0.75, 1.0 }, 1) -- the projection cone
    M.HOLO_C = { x, Y, z }
  end
  local wk -- cpwround1: a wrecked room's crash on top of the clean set (plus/aerie/AerieWreck), into the same geos + its own parts
  if rd.damage then
    local okW, W = pcall(require, "src.colosseum.plus.aerie.AerieWreck")
    if okW then local okB, r = pcall(W.build, rd, low, { shell = shell, floor = floor, glow = glow, dais = dais }, C); if okB then wk = r else M.stats.err = "wreck: " .. tostring(r) end end
  end
  local out = { shell = shell:mesh(), floor = floor:mesh(), glow = glow:mesh(), dais = dais:mesh(), cons = cons:mesh(), screens = screens:mesh(), holo = holo:mesh(),
    holoAt = h and { h[1], 34, h[2] } or nil }
  for k, v in pairs(caps or {}) do out[k] = v end
  for k, v in pairs(wk or {}) do out[k] = v end -- cpwround1
  M.stats.verts = shell:count() + floor:count() + glow:count() + dais:count() + cons:count() + screens:count() + holo:count()
  return out
end

local function release(st)
  for _, v in pairs(st.parts or {}) do if type(v) == "userdata" and v.release then pcall(v.release, v) end end
  st.parts = nil
end

-- every frame from hm/HmGround.tick: build the set when a round room is entered, drop it when it is left
function M.tick(session, f, dt)
  local st = M.state
  local rec = f and f.rec
  local rd = rec and rec.plusRoom and rec.plusRoom.round
  if st and (st.rec ~= rec or type(rd) ~= "table") then release(st); M.state = nil; st = nil end
  if not st and type(rd) == "table" then
    local ok, parts = pcall(M.build, rd, lowGfx())
    if not ok then M.stats.err = tostring(parts); M.state = { rec = rec, rd = rd, parts = {}, t = 0 }; return end
    M.state = { rec = rec, rd = rd, parts = parts, t = 0 }
    M.stats.builds = M.stats.builds + 1
    pcall(function() require("src.core.Logger").info("colosseum+ aerie round %s: %d verts", tostring(rec.name), M.stats.verts) end)
    st = M.state
  end
  if st then st.t = st.t + (dt or 0) end
  if st and st.rd and st.rd.damage and st.parts and st.parts.wk_fx then pcall(require("src.colosseum.plus.aerie.AerieWreck").tick, st, dt, lowGfx()) end -- cpwround1: sparks, sand, motes
end

-- the env: the room's points (at most 4: { x, y, z, r, g, b }), a dim cool fill, a thin fog
function M.env(st, f, vp)
  local rd = st.rd
  local c = f.camTarget or { 0, 0, 0 }
  local cp, dist = cos(f.camPitch or 0.6), f.camDistEff or f.camDist or 200
  local eye = { c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.6) * dist, c[3] + cos(f.camYaw or 0) * cp * dist }
  local pts = {}
  for i, p in ipairs(rd.pts or {}) do if i <= 4 then pts[i] = { { p[1], p[2], p[3] }, { p[4], p[5], p[6] } } end end
  if rd.damage then pts = require("src.colosseum.plus.aerie.AerieWreck").envPts(rd, st.t or 0) end -- cpwround1: the red pulse / neon drop-outs
  return { cut = require("src.colosseum.render.CmdlMesh").cut, --[[ cptc1: polish/CutAway1 ]] vp = vp, eye = eye, flipY = -1, sunDir = { -0.2, -1, -0.3 }, sunCol = { 0.22, 0.24, 0.3 }, ambTop = rd.ambTop or { 0.3, 0.25, 0.42 },   -- (rd2 vs the intro frames: a violet fill, as the lab's)
    ambBot = { 0.06, 0.06, 0.09 }, fogCol = { 0.02, 0.02, 0.04 }, fogDen = rd.fog or 0.0004, points = pts }
end

-- the holo's model matrix: turning about its own centre (row-major)
local function turn(at, a)
  local c, s = cos(a), sin(a)
  return { c, 0, s, at[1], 0, 1, 0, at[2], -s, 0, c, at[3], 0, 0, 0, 1 }
end

-- from hm/HmGround.draw3d, after the actors (depth-tested; the glass + holo after the opaque parts)
function M.draw3d(gst, f, vp, view, vw, vh)
  local st = M.state
  if M.OFF or not st or not st.parts or st.rec ~= (f and f.rec) then return end
  local L = st.parts
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local g = love.graphics
  local t = st.t
  g.push("all")
  g.setDepthMode("lequal", true)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  local sh = Gfx.beginLit(M.env(st, f, vp))
  if sh then
    local WK = st.rd.damage and require("src.colosseum.plus.aerie.AerieWreck") or nil -- cpwround1: a wrecked room (grime tint, flicker, burst capsules)
    local wt = WK and WK.TINT or nil
    Gfx.drawLit(sh, L.floor, nil, 1, 1, wt); Gfx.drawLit(sh, L.shell, nil, 1, 1, wt); Gfx.drawLit(sh, L.dais, nil, 1, 1, wt); Gfx.drawLit(sh, L.cons, nil, 1, 1, wt)
    if not WK then Gfx.drawLit(sh, L.tstruts) end
    Gfx.drawLit(sh, L.glow, nil, 1, WK and WK.flick(t) * 0.7 or (0.85 + 0.15 * sin(t * 1.7)), WK and WK.GLOW or nil)
    Gfx.drawLit(sh, L.screens, nil, 1, 0.42 + 0.06 * sin(t * 9 + 1))
    if WK then WK.drawOpaque(sh, L, t)
    elseif L.tlights then Gfx.drawLit(sh, L.tlights, nil, 1, 0.8 + 0.1 * sin(t * 1.3), { 0.35, 1.0, 0.55 }) end
    g.setDepthMode("lequal", false)
    if WK then WK.drawGlass(sh, L, t)
    elseif L.tglass then
      Gfx.drawLit(sh, L.tglass, nil, 0.1, 0.08, { 0.9, 1.0, 1.0 })
      Gfx.drawLit(sh, L.tfrost, nil, 0.34, 0.3, { 0.9, 1.0, 1.0 })
      g.setBlendMode("add")
      Gfx.drawLit(sh, L.thigh, nil, 0.09, 1, { 0.75, 0.9, 1.0 })
      g.setBlendMode("alpha")
    end
    if L.holo and L.holoAt then
      g.setBlendMode("add")
      Gfx.drawLit(sh, L.holo, turn(L.holoAt, t * 0.35), 0.32 + 0.06 * sin(t * 2.1), 1, { 0.8, 0.95, 1.0 })
      g.setBlendMode("alpha")
    end
    M.stats.draws = M.stats.draws + 1
  end
  g.setShader()
  if st.rd.damage then pcall(require("src.colosseum.plus.aerie.AerieWreck").drawFx, st, f, vp) end -- cpwround1: sparks, sand, dust in the shaft
  g.pop()
end

return M
