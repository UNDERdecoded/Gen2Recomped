-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- GLIDER-1 (tag "-- glide1"): how it looks and sounds (the rules: plus/glide/Glide1).
--   * THE WING: three parts of one model (tools/colosseum_plus/assets/make_library_models_gl1.py; origin = the middle of the hand
--     bar), set where his two HANDS are after his pose is solved, so the bar is always in them. The wings turn about the keel:
--     folded down at his sides, out when it opens, a slow breathing and a quick flutter while it flies.
--   * WES: JumpPose's "glide" (both hands on the bar, the legs trailing) and "glideflare" (feet forward), his whole body tipped
--     forward, rolled into a turn and swung by a matrix of ours round his hips. A worn look (WES WEARS) gets the same.
--   * THE RING beside him: the stamina. SOUND: wind and cloth, made here.
--   * OTHER PLAYERS (ColoPos): "mv" = surf on a road = gliding, "f" = which glider; an older version reads it as a walk.
local M = {}
M.stats = { draws = 0, models = 0, ghosts = 0, err = nil }
M.LIFT, M.FWD = 0.25, 0.35       -- u: the bar over / before the hands' joints
local sin, cos, rad, max, min, exp, pi, abs, sqrt = math.sin, math.cos, math.rad, math.max, math.min, math.exp, math.pi, math.abs, math.sqrt
local function Pose() return require("src.colosseum.plus.jump.JumpPose") end
local function matrix(...) return require("src.colosseum.follow.Follow").matrix(...) end
local function mul(a, b) return require("src.colosseum.render.ModelMesh").mul4(a, b) end
local function ease(u) u = max(0, min(1, u)); return u * u * (3 - 2 * u) end
local function now() return love and love.timer and love.timer.getTime() or os.clock() end

-- ---- the models -------------------------------------------------------------------------------------------------------------------
local PARTS = { "frame", "l", "r" }
M.cache = nil
local function part(f, content, v, k)
  if not M.cache or M.cache.models ~= f.models or not f.models then f.models = f.models or {}; M.cache = { models = f.models } end -- (a room load lets the meshes go)
  local id = v .. "_" .. k
  local a = M.cache[id]
  if a == nil then
    local ok, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, "glider1." .. id, 1, content)
    m = ok and m and m.mesh and m or nil
    if m then a = require("src.colosseum.field.FieldActor").new(m, nil, 0, 0, 0, 0); a.radius = 0; M.stats.models = M.stats.models + 1
    else M.stats.err = "no model " .. id .. " " .. tostring(not ok and m or ""); a = false end
    M.cache[id] = a
  end
  return a or nil
end
-- one part a call, before it is needed (no hitch in the air); a worn look's pose set too
function M.ready(session, f, v)
  local content = session.watcher and session.watcher.content
  M.content = content
  M.readyT = (M.readyT or 0) + 1
  if M.readyT % 8 == 0 and f.models then
    for _, k in ipairs(PARTS) do if not (M.cache and M.cache.models == f.models and M.cache[v.v .. "_" .. k] ~= nil) then part(f, content, v.v, k); break end end
  end
  local a = f._selfLook7 and f._selfLook7.active and f._selfLook7.actor
  local file = a and a.m and a.m.rec and a.m.rec.file
  if file and Pose().byFile[file] == nil then pcall(Pose().prepare, a, a.clip) end
end

-- ---- his body ---------------------------------------------------------------------------------------------------------------------
local function bodies(f)
  local out = { f.player }
  local a = f._selfLook7 and f._selfLook7.active and f._selfLook7.actor
  if a then out[2] = a end
  return out
end
function M.begin(g)
  g.pitch, g.roll = 0, 0
  for _, a in ipairs(bodies(g.f)) do pcall(Pose().smooth, a, true) end
end
-- the body's matrix: tipped by pitch, rolled, round the hips (his feet at x, y, z when he hangs straight)
function M.bodyWorld(x, y, z, facing, pitch, roll, hip) return matrix(x, y + hip, z, facing, 0, pitch, roll, 1, 1, 1, -hip) end
function M.pose(g, p, dt, w)
  w = w or 1
  local fk = g.flareK or 0
  local s = g.phase == "slide" and 0 or ease(g.spread)
  g.sway = (g.sway or 0) + dt
  local t = g.sway
  local want = s * (g.v.pitch * (1 - fk) - 0.30 * fk) * w + (g.phase == "drop" and 0.05 or 0)
  g.pitch = g.pitch + (want + 0.035 * s * w * sin(t * 1.7) - g.pitch) * (1 - exp(-dt * 7))
  g.roll = g.roll + ((g.bank * 0.42 + 0.05 * sin(t * 1.15)) * s * w - g.roll) * (1 - exp(-dt * 8)) -- (he hangs under it: a little behind the wing's own bank)
  local kc = s > 0.02 and s or 0
  g.w = g.phase == "run" and w or 1
  for _, a in ipairs(bodies(g.f)) do
    pcall(Pose().set, a, "fall", "glide", kc, g.w, fk > 0.02 and "glideflare" or nil, fk * s, 0)
    local hip = (Pose().heightOf(a) or 17) * 0.47
    a.world = function(self) return M.bodyWorld(self.x, self.y, self.z, self.facing or 0, g.pitch, -g.roll, hip) end
  end
  if g.phase ~= "slide" then M.wind(s * (g.phase == "run" and w or 1), g.speed) end
end
function M.finish(g)
  for _, a in ipairs({ g.f.player, g.f._selfLook7 and g.f._selfLook7.actor }) do if a then a.world = nil; if a ~= g.f.player then pcall(Pose().smooth, a, false); pcall(Pose().clear, a) end end end
end

-- the middle of his hands in the world -> x, y, z | nil
function M.hands(a)
  local P = Pose().byFile[a.m and a.m.rec and a.m.rec.file or ""]
  local sk = Pose().skeletonOf(a)
  if not (P and P.parts and sk and sk.world) then return nil end
  local W = a:world()
  local l, r = sk.world[P.parts.hand.l], sk.world[P.parts.hand.r]
  local x, y, z = (l[4] + r[4]) / 2, (l[8] + r[8]) / 2, (l[12] + r[12]) / 2
  return W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
end
-- the three parts: at (x, y, z) = the bar's middle, spread 0..1
function M.drawWing(f, content, v, x, y, z, facing, pitch, roll, spread, t, vp, view, opts)
  local s = min(1, 0.12 + spread * 1.25)
  local W = matrix(x, y, z, facing, 0, pitch, roll, s, 1, 1, M.LIFT, 0, M.FWD)
  local flut = 0.030 * sin(t * 2.3) + 0.012 * sin(t * 17) + 0.008 * sin(t * 29 + 1)
  local a = -(1 - ease(spread)) * 1.35 + flut * spread
  local any = false
  for i, k in ipairs(PARTS) do
    local act = part(f, content, v.v, k)
    if act then
      local w = W
      if i > 1 then
        local q = (i == 2 and a or -a) + 0.006 * sin(t * 21 + i * 2) * spread
        local c, sn, h = cos(q), sin(q), v.hinge -- (turned about the keel at height h)
        w = mul(W, { c, -sn, 0, sn * h, sn, c, 0, h - c * h, 0, 0, 1, 0, 0, 0, 0, 1 })
      end
      act.x, act.y, act.z = x, y, z
      act.world = function() return w end
      local ok, e = pcall(act.draw, act, vp, view, opts)
      if ok then any = true else M.stats.err = tostring(e) end
    end
  end
  if any then M.stats.draws = M.stats.draws + 1 end
  return any
end
-- the 3D pass, after Wes (RoadPatch / HmGround / Field draw3d's "-- glide1" lines)
function M.draw3d(f, vp, view, opts)
  local G = require("src.colosseum.plus.glide.Glide1")
  local g = G.gliding()
  if not g or g.f ~= f or f.playerHidden or (g.spread or 0) <= 0.01 or not g.pitch then return end
  local a = f._selfLook7 and f._selfLook7.active and f._selfLook7.actor or f.player
  local x, y, z = M.hands(a)
  if not x then local h = rad(g.yaw); x, y, z = a.x + sin(h) * 4, a.y + 17, a.z + cos(h) * 4 end
  g.wing = { x, y, z }
  love.graphics.setColor(1, 1, 1, 1)
  M.drawWing(f, M.content, g.v, x, y, z, g.yaw, 0.05 + 0.10 * (1 - (g.flareK or 0)) - 0.42 * (g.flareK or 0) + 0.02 * sin(g.sway * 1.7), -g.bank * 0.55, g.spread, g.sway, vp, view, opts)
end

-- ---- another player's glide (ColoPresence) -------------------------------------------------------------------------------------------
M.GHOST_H = 26
function M.ghost(f, gh, dt) -- after its step: held over the ground, the pose
  local a = gh.actor
  local on = gh.mv == "glide"
  gh.gl = (gh.gl or 0) + ((on and 1 or 0) - (gh.gl or 0)) * (1 - exp(-(dt or 0) * 4))
  if not on and gh.gl < 0.03 then if gh.glOn then gh.glOn, gh.gl = nil, 0; a.world = nil; pcall(Pose().clear, a) end; return end
  gh.glT = (gh.glT or 0) + (dt or 0)
  gh.glOn = true
  local ok, r = pcall(Pose().prepare, a, a.clip)
  if a.setRole then a:setRole("idle") end
  if ok and r then pcall(Pose().set, a, "fall", "glide", ease(gh.gl), min(1, gh.gl * 1.5)) end
  local hip, k = (Pose().heightOf(a) or 17) * 0.47, ease(gh.gl)
  a.world = function(self) return M.bodyWorld(self.x, self.y + M.GHOST_H * k, self.z, self.facing or 0, 0.4 * k, 0.04 * sin(gh.glT * 1.2), hip) end
end
function M.ghostWing(f, gh, vp, view, opts)
  if not gh.glOn or not M.wantContent() then return end
  local x, y, z = M.hands(gh.actor)
  if not x then return end
  local D = require("src.colosseum.plus.glide.GlideData1")
  M.stats.ghosts = M.stats.ghosts + 1
  M.drawWing(f, M.wantContent(), D.V[gh.glV or 1] or D.V[1], x, y, z, gh.actor.facing or 0, 0.12, 0.05 * sin(gh.glT * 1.2), min(1, gh.gl * 1.2), gh.glT, vp, view, opts)
end
function M.wantContent()
  if M.content then return M.content end
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  M.content = s and s.watcher and s.watcher.content
  return M.content
end

-- ---- sound: made here (no file) ------------------------------------------------------------------------------------------------------
local function make(len, fn)
  local rate = 22050
  local n = math.floor(rate * len)
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  for i = 0, n - 1 do sd:setSample(i, max(-1, min(1, fn(i / rate, i / n)))) end
  return love.audio.newSource(sd, "static")
end
local function vol() local A = package.loaded["src.colosseum.ColosseumAudio"]; return A and tonumber(A.VOLUME) or 0.8 end
local function noise() local seed = 777; return function() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 1073741824 - 1 end end
function M.sounds()
  if M.src ~= nil then return M.src end
  M.src = false
  if not (love and love.sound and love.audio) then return false end
  pcall(function()
    local r, lp, lp2, hp = noise(), 0, 0, 0
    local wind = make(3, function(t, u) -- a soft gusting wind, cloth beating in it; the ends meet
      local x = r(); lp = lp + (x - lp) * 0.09; lp2 = lp2 + (lp - lp2) * 0.25; hp = hp + (x - hp) * 0.45
      local gust = 0.7 + 0.3 * sin(u * 2 * pi) * sin(u * 6 * pi + 1)
      local beat = max(0, sin(u * 2 * pi * 27)) ^ 6 * (0.6 + 0.4 * sin(u * 2 * pi * 5))
      return (lp2 * 2.4 * gust + (hp - lp) * 0.16 * beat) * min(1, u * 60, (1 - u) * 60)
    end)
    wind:setLooping(true)
    local r2, q = noise(), 0
    local open = make(0.34, function(t) q = q + (r2() - q) * 0.30; return q * (exp(-(t - 0.05) ^ 2 * 900) * 1.4 + exp(-t * 14) * 0.5) + 0.5 * sin(2 * pi * (95 - 90 * t) * t) * exp(-t * 20) end)
    local r3, q3 = noise(), 0
    local fold = make(0.26, function(t) q3 = q3 + (r3() - q3) * 0.22; return q3 * (exp(-t * 16) + 0.5 * exp(-(t - 0.12) ^ 2 * 1200)) end)
    M.src = { wind = wind, open = open, fold = fold }
  end)
  return M.src
end
function M.sound(what)
  local s = M.sounds()
  if not s then return end
  pcall(function()
    if what == "stop" then s.wind:stop(); M.windOn = nil
    elseif s[what] then s[what]:stop(); s[what]:setVolume(0.6 * vol()); s[what]:play() end
  end)
end
function M.wind(k, speed)
  M.windAt = now()
  local s = M.sounds()
  if not s then return end
  pcall(function()
    if k <= 0.01 then if M.windOn then s.wind:stop(); M.windOn = nil end; return end
    s.wind:setVolume(0.42 * k * vol() * min(1, 0.45 + (speed or 0) / 200)); s.wind:setPitch(0.85 + (speed or 0) / 500)
    if not M.windOn then s.wind:play(); M.windOn = true end
  end)
end

-- ---- the ring, the words, the touch button --------------------------------------------------------------------------------------------
function M.button(session, f, L)
  local I13 = package.loaded["src.colosseum.front.Input13"]
  if I13 and I13.overlayShown and I13.overlayShown() and not M.SHOW_BUTTON then return nil end
  local ok, CI = pcall(require, "src.colosseum.ColoInput9")
  if not (ok and CI.touchUi and CI.touchUi()) and not M.SHOW_BUTTON then return nil end
  local okA, a = pcall(f.events.aButton, f.events, L)
  local r = math.floor(40 * L.u)
  local ax, ay = L.view.x + L.view.w - math.floor(46 * L.u) * 2.6, L.view.y + L.view.h - math.floor(46 * L.u) * 2.6
  if okA and a and a.x > -9000 then ax, ay = a.x, a.y end
  return { x = ax - r * 2.6, y = ay + r * 0.1, r = r }
end
function M.draw(session)
  local G = require("src.colosseum.plus.glide.Glide1")
  local f = session and session.field and session.field:field()
  if not (f and f.layout and f.player) or G.OFF then return end
  if M.windOn and now() - (M.windAt or 0) > 0.25 then M.sound("stop") end -- (the game stands still: a menu, a pause)
  local w = package.loaded["src.colosseum.plus.jump.WesJump"]
  local g = G.gliding()
  if not (w and (g or G.msg or (G.cur and G.frac < 1) or G.wants(session))) then return end
  local gr, L = love.graphics, f:layout()
  local u = L.u
  gr.push("all")
  local p = f.player
  if (g and g.phase ~= "run") or (G.cur and G.frac < 1 and not f.battle) then
    local sx, sy = w.project(f, L, p.x, p.y + 16, p.z)
    if sx then
      local x, y, r = min(L.view.x + L.view.w - 40 * u, sx + 62 * u), sy, 19 * u
      local k, a = G.frac, g and 1 or min(1, (1 - G.frac) * 3) * 0.85
      local low = k < 0.28
      local pulse = low and g and (0.65 + 0.35 * sin(now() * 14)) or 1
      gr.setColor(0.05, 0.06, 0.08, 0.55 * a); gr.circle("fill", x, y, r + 5 * u)
      gr.setLineWidth(max(3, 6 * u)); gr.setColor(1, 1, 1, 0.16 * a); gr.circle("line", x, y, r)
      if low then gr.setColor(0.98, 0.32, 0.22, a * pulse) elseif k < 0.55 then gr.setColor(0.98, 0.76, 0.26, a) else gr.setColor(0.42, 0.88, 0.72, a) end
      if k > 0.004 then gr.arc("line", "open", x, y, r, -pi / 2, -pi / 2 + 2 * pi * k, 40) end
      gr.setColor(1, 1, 1, 0.92 * a) -- a small wing in it
      gr.polygon("fill", x - 9 * u, y + 2 * u, x, y - 5 * u, x, y + 0.5 * u); gr.polygon("fill", x + 9 * u, y + 2 * u, x, y - 5 * u, x, y + 0.5 * u)
      M.ring = { x, y, r }
    end
  end
  local fnt = f.font and f:font(math.floor(15 * u)) or gr.getFont()
  gr.setFont(fnt)
  if G.msg then
    local t = G.msg.text
    local tw = fnt:getWidth(t) + 26 * u
    local x, y = L.view.x + (L.view.w - tw) / 2, L.view.y + L.view.h * 0.70
    gr.setColor(0.05, 0.05, 0.07, 0.66 * min(1, G.msg.t * 3)); gr.rectangle("fill", x, y, tw, fnt:getHeight() + 12 * u, 7, 7)
    gr.setColor(1, 0.92, 0.70, min(1, G.msg.t * 3)); gr.print(t, x + 13 * u, y + 6 * u)
  end
  if G.wants(session) then
    local open = g and (g.phase == "open" or g.phase == "air")
    local word = open and "DROP" or "GLIDE"
    local b = M.button(session, f, L)
    if b then
      local cx, cy = b.x + b.r, b.y + b.r
      gr.setColor(0.08, 0.08, 0.1, 0.45); gr.circle("fill", cx + 2, cy + 3, b.r)
      gr.setColor(0.36, 0.76, 0.78, 0.9); gr.circle("fill", cx, cy, b.r)
      gr.setColor(1, 1, 1, 0.9); gr.setLineWidth(max(2, b.r * 0.08)); gr.circle("line", cx, cy, b.r)
      gr.setFont(f.font and f:font(math.max(10, math.floor(b.r * 0.40))) or fnt)
      gr.setColor(0.03, 0.10, 0.12, 1); gr.printf(word, b.x, cy - gr.getFont():getHeight() / 2, b.r * 2, "center")
      M.buttonShown = (M.buttonShown or 0) + 1
    else
      local t = "A / J   " .. word
      local tw = fnt:getWidth(t) + 20 * u
      local x, y = L.view.x + 14 * u, L.view.y + L.view.h - 44 * u
      gr.setColor(0.05, 0.05, 0.07, 0.55); gr.rectangle("fill", x, y, tw, fnt:getHeight() + 10 * u, 6, 6)
      gr.setColor(0.62, 0.95, 0.90, 0.95); gr.print(t, x + 10 * u, y + 5 * u)
    end
  end
  gr.pop()
end
return M
