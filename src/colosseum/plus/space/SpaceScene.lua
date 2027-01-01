-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEOXYS round 2: CUTSCENE tools for + scripts (user 2026-12-18: "ensure we're adding cutscenes to the new
-- Colosseum+ content as well for pieces that fit well for it"). In the style of the game's own field scenes: the script
-- camera (field/FieldCutscene's `cam`: an eye + a heading the field draws from), smooth camera moves and pans, the
-- disc's "!" alert mark (field/Spot60 over Wes or an NPC, its sound), letterbox bars, an area TITLE card, a camera
-- shake. Installed by one "-- deoxys2" line in PlusScript's api; stepped from plus/space/SpaceLook.tick (every room).
--
--   p.sceneCam({ eye = { x, y, z }, at = { x, y, z }, secs = 0?, fov? })  -- move the scene camera there over `secs`
--                                       (from where the camera is now; 0 = a cut); returns at once - p.wait to hold
--   p.scenePath({ { eye, at, secs }, ... })  -- a chain of moves (returns at once; its length in seconds)
--   p.sceneEnd(secs?)                   -- back to the field camera (eased over secs, default 0.6)
--   p.sceneBars(on)                     -- letterbox bars in / out
--   p.sceneTitle(key, secs?)            -- an area title card (the quest's text key; fades in, holds, fades out)
--   p.sceneShake(amount, secs)          -- camera shake while a scene camera is on
--   p.alert(id | "player")              -- the game's "!" mark (field/Spot60) over that actor + its sound
-- Safety (a scene never soft-locks and never leaves the camera stuck): the scene camera lets go by itself when the
-- script that set it is no longer running (its runner is idle), when the room changes, or after M.MAX_HOLD seconds.
-- Skip: these scenes play once each (none can be replayed), so no skip is offered (the game's own rule).

local M = {}
M.stats = { cams = 0, ends = 0, alerts = 0, titles = 0, autoEnds = 0 }
M.MAX_HOLD = 90
local sqrt, sin, cos, asin, atan2, min, max, pi = math.sqrt, math.sin, math.cos, math.asin, math.atan2, math.min, math.max, math.pi

-- pure: an eye + a target -> FieldCutscene's rot (pitch, yaw) (its forward = (-sin yaw cos p, sin p, -cos yaw cos p))
function M.rotOf(eye, at)
  local dx, dy, dz = at[1] - eye[1], at[2] - eye[2], at[3] - eye[3]
  local L = sqrt(dx * dx + dy * dy + dz * dz)
  if L < 1e-6 then return 0, 0 end
  dx, dy, dz = dx / L, dy / L, dz / L
  return asin(max(-1, min(1, dy))), atan2(-dx, -dz)
end
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
M.smooth = smooth
local function lerp3(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
-- pure: where a chain of moves is at time t: { eye, at } (holds the last)
function M.pathAt(from, path, t)
  local cur = from
  for _, s in ipairs(path) do
    local d = s.secs or 0
    if t <= d and d > 0 then
      local k = smooth(t / d)
      return { eye = lerp3(cur.eye, s.eye, k), at = lerp3(cur.at, s.at, k) }
    end
    t = t - d
    cur = { eye = s.eye, at = s.at }
  end
  return cur
end
function M.pathLength(path) local n = 0; for _, s in ipairs(path or {}) do n = n + (s.secs or 0) end; return n end

-- the field camera's eye / target now
local function fieldCam(f)
  local c = f.camTarget or { f.player and f.player.x or 0, 20, f.player and f.player.z or 0 }
  local cp = cos(f.camPitch or 0.8)
  local dist = f.camDistEff or f.camDist or 80
  return { eye = { c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.8) * dist, c[3] + cos(f.camYaw or 0) * cp * dist }, at = { c[1], c[2], c[3] } }
end
M.fieldCam = fieldCam

local function cutOf(f) return f and f.scripts and f.scripts.cut end

-- the "!" over somebody (the disc's own mark and sound, field/Spot60): scripts (p.alert) and a trainer who sees Wes (PlusField, sight2)
function M.alertOn(f, who)
  if not (f and who) then return false end
  local ok, shown = pcall(function() return require("src.colosseum.field.Spot60").add(cutOf(f), who) end)
  if not (ok and shown) then pcall(function() require("src.colosseum.ColosseumAudio").play(0x47, f.cache) end) end
  M.marks = true
  M.stats.alerts = M.stats.alerts + 1
  return true
end

-- ---- the script side (p.*) -------------------------------------------------------------------------------------
function M.script(p, runner, th)
  local function F() return M.f end
  local function start(path, fov)
    local f = F()
    if not (f and cutOf(f)) then return 0 end
    local from = M.cur or fieldCam(f)
    M.path = { from = from, steps = path, t = 0, fov = fov }
    M.runner, M.th = runner, th
    M.held = 0
    M.stats.cams = M.stats.cams + 1
    return M.pathLength(path)
  end
  function p.sceneCam(t)
    t = t or {}
    if not (t.eye and t.at) then return 0 end
    return start({ { eye = t.eye, at = t.at, secs = t.secs or 0 } }, t.fov)
  end
  function p.scenePath(list, fov) return start(list or {}, fov) end
  function p.sceneEnd(secs)
    local f = F()
    if not f or not M.cur then M.clear(f); return end
    M.ending = { from = M.cur, t = 0, d = secs or 0.6 }
    M.path = nil
    M.stats.ends = M.stats.ends + 1
  end
  function p.sceneBars(on) M.bars = on and true or false; M.th = M.th or th end
  function p.sceneTitle(key, secs)
    local s = key
    local tns, tk = tostring(key):match("^([%w_]+)%.([%w_]+)$"); if tns then local ok2, t2 = pcall(function() return require("src.colosseum.plus.PlusContent").text(runner.content, tns, tk, "en") end); if ok2 and t2 then M.title = { text = tostring(type(t2) == "table" and t2[1] or t2), t = 0, d = secs or 3.2 }; M.stats.titles = M.stats.titles + 1; return end end -- kyogre3: an "ns.key" title (another quest's text than lq14's)
    local ok, txt = pcall(function() return require("src.colosseum.plus.PlusContent").text(runner.content, "lq14", key, "en") end)
    if ok and txt then s = type(txt) == "table" and txt[1] or txt end
    M.title = { text = tostring(s), t = 0, d = secs or 3.2 }
    M.stats.titles = M.stats.titles + 1
  end
  function p.sceneShake(amount, secs) M.shake = { a = amount or 1, t = 0, d = secs or 0.8 } end
  -- the moon's rille leap (plus/space/SpaceMoon): a slow low-gravity arc to (x, z); waits it out
  function p.moonLeap(x, z, secs, h)
    local ok = require("src.colosseum.plus.space.SpaceMoon").leap(x, z, secs or 2.4, h)
    if ok then p.wait((secs or 2.4) + 0.1) end
    return ok
  end
  function p.alert(id)
    local f = F()
    if not f then return false end
    local who
    if id == "player" or id == nil then who = f.player
    else for _, a in ipairs(f.npcs or {}) do if a.plusId == id then who = a; break end end end
    if not who then return false end
    return M.alertOn(f, who)
  end
end

-- ---- per frame -------------------------------------------------------------------------------------------------
function M.clear(f)
  local cut = cutOf(f or M.f)
  if cut and M.owned and cut.cam == M.owned then cut.cam = nil end
  M.owned, M.cur, M.path, M.ending, M.shake = nil, nil, nil, nil, nil
end

local function apply(f, eye, at, fov)
  local cut = cutOf(f)
  if not cut then return end
  local sh = M.shake
  if sh then
    local k = (1 - sh.t / sh.d) * sh.a
    eye = { eye[1] + (math.random() - 0.5) * k * 2, eye[2] + (math.random() - 0.5) * k * 2, eye[3] }
  end
  local pitch, yaw = M.rotOf(eye, at)
  local c = M.owned or {}
  c.pos, c.rot, c.fov = { eye[1], eye[2], eye[3] }, { pitch, yaw, 0 }, fov or c.fov
  if cut.cam ~= c then cut.cam = c end
  M.owned = c
end

function M.tick(f, dt)
  if M.f ~= f or (M.rec and f and M.rec ~= f.rec) then
    if M.f and M.owned then M.clear(M.f) end
    M.f, M.rec = f, f and f.rec
    M.bars, M.title = false, nil
  end
  if not f then return end
  if M.title then M.title.t = M.title.t + dt; if M.title.t > M.title.d then M.title = nil end end
  if M.shake then M.shake.t = M.shake.t + dt; if M.shake.t > M.shake.d then M.shake = nil end end
  if M.marks then local cut = cutOf(f); pcall(require("src.colosseum.field.Spot60").update, cut, dt); if not (cut and cut.spot60) then M.marks = nil end end
  if M.path then
    local P = M.path
    P.t = P.t + dt
    local at = M.pathAt(P.from, P.steps, P.t)
    M.cur = at
    apply(f, at.eye, at.at, P.fov)
  elseif M.ending then
    local E = M.ending
    E.t = E.t + dt
    local to = fieldCam(f)
    local k = smooth(E.t / E.d)
    local eye, at = lerp3(E.from.eye, to.eye, k), lerp3(E.from.at, to.at, k)
    if E.t >= E.d then M.clear(f) else M.cur = { eye = eye, at = at }; apply(f, eye, at) end
  elseif M.cur then
    apply(f, M.cur.eye, M.cur.at)
  end
  -- safety: the script that set the camera is gone (finished / failed / a whiteout) -> let go
  if M.owned then
    M.held = (M.held or 0) + dt
    local idle = (M.th and M.th.done) or (not M.th and M.runner and M.runner.busy and not M.runner:busy())
    if idle or M.held > M.MAX_HOLD then M.stats.autoEnds = M.stats.autoEnds + 1; M.clear(f); M.bars = false end
  elseif M.bars and M.th and M.th.done then M.bars = false end
end

-- bars + the title card (SpaceLook.drawScreen)
function M.drawScreen(s, f, vw, vh)
  local g = love.graphics
  M.barK = M.barK or 0
  local want = M.bars and 1 or 0
  M.barK = M.barK + (want - M.barK) * 0.12
  if M.barK > 0.01 then
    local h = vh * 0.1 * M.barK
    g.setColor(0, 0, 0, 1)
    g.rectangle("fill", 0, 0, vw, h)
    g.rectangle("fill", 0, vh - h, vw, h)
  end
  local T = M.title
  do local CT = package.loaded["src.colosseum.plus.ux.CineText"]; if CT and CT.ownsSceneTitle() then T = nil end end -- cinetext1: the title is drawn in screen space, smooth (plus/ux/CineText via SceneCam.drawOverlay)
  if T then
    local a = min(1, T.t / 0.6, (T.d - T.t) / 0.6)
    if a > 0 then
      local font = g.getFont()
      local sc = max(2, vh / 220)
      local w = font:getWidth(T.text) * sc
      local y = vh * 0.2
      g.setColor(0, 0, 0, 0.55 * a)
      g.rectangle("fill", vw / 2 - w / 2 - 40, y - 12, w + 80, font:getHeight() * sc + 24, 6, 6)
      g.setColor(0.95, 0.85, 0.45, a)
      g.rectangle("fill", vw / 2 - w / 2 - 20, y + font:getHeight() * sc + 4, w + 40, 2)
      g.setColor(1, 1, 1, a)
      g.print(T.text, vw / 2 - w / 2, y, 0, sc)
    end
  end
end

return M
