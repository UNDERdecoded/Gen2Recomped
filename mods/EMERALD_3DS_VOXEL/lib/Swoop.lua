-- e3ds20: the swoop between the voxel overworld and the 2D field, Emerald
-- 3DS's voxel_swoop.c (its state, verbatim) with the camera's share
-- (voxel_camera.c VoxelCamera_Swoop), the projection's blend into the 2D
-- field's orthographic one and the world's height squash (ctr_voxel.c
-- CameraMatrices), the cards lying back to face it (voxel_entities.c), the
-- light easing to neutral (CtrVoxel_SwoopNeutral) and the crossfade with its
-- softening (video/voxel.inc Field2DOver / SwoopBlur).
--
-- Voxel to 2D (E3DS 3D switched OFF): the camera tilts up and dollies out to
-- the 2D field's framing while the 2D field fades in over it (TILT_OUT, 70
-- frames, the fade from frame 40), then the flash (FLASH_OUT).  2D to voxel
-- (switched on): the flash (FLASH_IN, a frame), the 2D field fading off the
-- flat top-down world (RISE, 30 frames) and the camera settling to the
-- player's pose (TILT_IN, from frame 10, 50 frames).  Upstream's flash has
-- strength 0 ("judged too much") and its whiteout 0: kept so, so neither
-- draws.  No option upstream; E3DS_SWOOP20=0 turns it off (A/B).
--
-- On this engine the 2D field and the voxel world are never drawn in one
-- frame, so (main.lua's render.compose wrap):
--   * leaving: the pipeline is already off, the engine draws the live 2D
--     field; the voxel world is drawn here over it (Render.drawWorld with a
--     context of our own) and handed to the engine as the world override;
--   * arriving: the pipeline draws the voxel world; the 2D field is the last
--     flat frame, copied the tick the mode came on, laid over it.
local V = ...

local Swoop = {}
local max, min, rad, sin, cos, tan = math.max, math.min, math.rad, math.sin, math.cos, math.tan

-- ── voxel_swoop.c's tunables, frames at 60 Hz ─────────────────────────────
local TILT_FRAMES, TILT_OUT_FRAMES, HEIGHT_FRAMES = 50, 70, 30
local OUT_FADE_LAG, IN_TILT_LAG = 40, 10
local SQUASH = false
local FLASH_HOLD, FLASH_FADE = 1, 0
local BLUR, FLASH = 1.8, 0.0
local FLASH_RGB = { 255 / 255, 250 / 255, 235 / 255 }
local WHITEOUT = 0.0
local CARD_HEIGHT = -1.0
local SHADOW_TILT = 0.3
-- voxel_camera.h
Swoop.PITCH = 45.0                       -- VOXEL_SWOOP_PITCH
Swoop.HEIGHT = 0.55                      -- VOXEL_SWOOP_HEIGHT
Swoop.TILT_FRAMES, Swoop.TILT_OUT_FRAMES, Swoop.HEIGHT_FRAMES = TILT_FRAMES, TILT_OUT_FRAMES, HEIGHT_FRAMES
Swoop.OUT_FADE_LAG, Swoop.IN_TILT_LAG, Swoop.BLUR, Swoop.FLASH = OUT_FADE_LAG, IN_TILT_LAG, BLUR, FLASH

local IDLE, TILT_OUT, FLATTEN, FLASH_OUT, FLASH_IN, RISE, TILT_IN =
  "idle", "tilt_out", "flatten", "flash_out", "flash_in", "rise", "tilt_in"
Swoop.PHASES = { IDLE = IDLE, TILT_OUT = TILT_OUT, FLASH_OUT = FLASH_OUT, FLASH_IN = FLASH_IN, RISE = RISE }

local function easeOut(x)
  if x <= 0 then return 0 end
  if x >= 1 then return 1 end
  local k = 1 - x
  return 1 - k * k * k
end

local function easeInOut(x)
  if x <= 0 then return 0 end
  if x >= 1 then return 1 end
  if x < 0.5 then return 4 * x * x * x end
  local k = 1 - x
  return 1 - 4 * k * k * k
end

local function ramp(frame, frames) return frames == 0 and 1 or frame / frames end

-- a swoop state: { phase, frame }
function Swoop.new() return { phase = IDLE, frame = 0 } end
local function go(s, phase) s.phase, s.frame = phase, 0 end

function Swoop.begin(s, toVoxel, canSwoop)
  go(s, toVoxel and FLASH_IN or (canSwoop and TILT_OUT or FLASH_OUT))
end
function Swoop.cancel(s) go(s, IDLE) end
function Swoop.loseVoxel(s)
  if s.phase == TILT_OUT or s.phase == FLATTEN then go(s, FLASH_OUT) end
end
function Swoop.showsVoxel(s) return s.phase == TILT_OUT or s.phase == FLATTEN end
function Swoop.isActive(s) return s.phase ~= IDLE end

-- VoxelSwoop_Frame: what this frame draws, all 0..1
function Swoop.frameOf(s)
  local f = s.frame
  local out = { camera = 0, height = 1, fade2d = 0, blur = 0, flash = 0, bloom = 0, whiteout = 0,
                cards = true, shadows = true, colour = FLASH_RGB }
  local p = s.phase
  if p == TILT_OUT or p == FLATTEN then
    out.camera = easeInOut(ramp(f + 1, TILT_OUT_FRAMES))
    out.fade2d = f >= OUT_FADE_LAG and easeInOut(ramp(f + 1 - OUT_FADE_LAG, HEIGHT_FRAMES)) or 0
    out.height = 1 - out.camera * (1 - Swoop.HEIGHT)
    if SQUASH then out.height = out.height * (1 - out.fade2d) end
    out.shadows = out.camera < SHADOW_TILT
    out.cards = out.height >= CARD_HEIGHT
  elseif p == FLASH_OUT then
    out.flash = 1
    if f >= FLASH_HOLD then
      local fade = 1 - easeOut(ramp(f - FLASH_HOLD, FLASH_FADE))
      out.flash, out.bloom = fade, fade
    end
  elseif p == FLASH_IN then
    out.camera, out.fade2d = 1, 1
    out.height = SQUASH and 0 or Swoop.HEIGHT
    out.flash = 1
    out.shadows, out.cards = false, false
  elseif p == RISE or p == TILT_IN then
    local fade = 1 - easeOut(ramp(f, FLASH_FADE))
    local tilt = f >= IN_TILT_LAG and easeInOut(ramp(f + 1 - IN_TILT_LAG, TILT_FRAMES)) or 0
    out.camera = 1 - tilt
    out.fade2d = 1 - easeInOut(ramp(f + 1, HEIGHT_FRAMES))
    out.height = 1 - out.camera * (1 - Swoop.HEIGHT)
    if SQUASH then out.height = out.height * (1 - out.fade2d) end
    out.shadows = out.camera < SHADOW_TILT
    out.cards = out.height >= CARD_HEIGHT
    out.flash, out.bloom = fade, fade
    out.whiteout = WHITEOUT * out.fade2d
  end
  out.blur = BLUR * 4 * out.fade2d * (1 - out.fade2d)
  out.flash = out.flash * FLASH
  out.bloom = out.bloom * FLASH
  return out
end

-- VoxelSwoop_Step
function Swoop.step(s)
  local outLen = max(OUT_FADE_LAG + HEIGHT_FRAMES, TILT_OUT_FRAMES)
  local inLen = max(IN_TILT_LAG + TILT_FRAMES, HEIGHT_FRAMES)
  s.frame = s.frame + 1
  local p = s.phase
  if p == IDLE then s.frame = 0
  elseif p == TILT_OUT or p == FLATTEN then
    if s.frame >= outLen then go(s, FLASH_OUT) end
  elseif p == FLASH_OUT then
    if s.frame >= FLASH_HOLD + FLASH_FADE then go(s, IDLE) end
  elseif p == FLASH_IN then
    if s.frame >= FLASH_HOLD then go(s, RISE) end
  elseif p == RISE or p == TILT_IN then
    if s.frame >= inLen then go(s, IDLE) end
  end
end

-- CtrVoxel_SwoopNeutral (VOXEL_SWOOP_NEUTRAL_START 0, POWER 1): the camera's share
function Swoop.neutralOf(fr) return fr and min(1, max(0, fr.camera)) or 0 end

-- ── the port's one swoop and this frame's share ───────────────────────────
Swoop.state = Swoop.new()
Swoop.now = Swoop.frameOf(Swoop.state)
local acc = 0

function Swoop.enabled() return os.getenv("E3DS_SWOOP20") ~= "0" end
function Swoop.active() return Swoop.state.phase ~= IDLE end
function Swoop.phase() return Swoop.state.phase end
-- the frame's share (Render.drawWorld, the compose wrap)
function Swoop.frameNow() return Swoop.now end

function Swoop.start(toVoxel, canSwoop)
  Swoop.begin(Swoop.state, toVoxel, canSwoop)
  Swoop.now = Swoop.frameOf(Swoop.state)
  acc = 0
end

function Swoop.stop()
  Swoop.cancel(Swoop.state)
  Swoop.now = Swoop.frameOf(Swoop.state)
  Swoop.snapshot = nil
end

-- the swoop's clock: once a 60 Hz frame of real time (upstream steps it once
-- a top-screen frame); at most 4 steps a tick, so a hitch does not skip it
function Swoop.tick(dt)
  if Swoop.state.phase == IDLE then acc = 0 return end
  acc = acc + (dt or 1 / 60) * 60
  local n = 0
  while acc >= 1 and n < 4 and Swoop.state.phase ~= IDLE do
    Swoop.step(Swoop.state)
    acc, n = acc - 1, n + 1
  end
  if acc > 1 then acc = 1 end
  Swoop.now = Swoop.frameOf(Swoop.state)
  if Swoop.state.phase == IDLE then Swoop.snapshot = nil end
end

-- ── the camera (VoxelCamera_Swoop) ────────────────────────────────────────
-- `cam` is Render's camera after its follow step (tx, tz, ground, pitch,
-- distance, panX/Z, ex/ey/ez), `t` the swoop's camera share, `frame` the 2D
-- field's framing { cx, cz (its middle, tiles), halfH (half its height of
-- ground, tiles) }.  The eye goes to the pitch of 45 degrees at the distance
-- where the perspective ground framing is the 2D field's, aimed at its middle.
function Swoop.camera(cam, t, fovDeg, frame)
  cam.lay = 0
  if not t or t <= 0 or not frame then return end
  if t > 1 then t = 1 end
  cam.lay = t
  local pitch0 = cam.pitch
  local length0 = cam.distance / cos(pitch0)
  local length1 = frame.halfH * sin(rad(Swoop.PITCH)) / tan(rad(fovDeg) * 0.5)
  local pitch = pitch0 + (rad(Swoop.PITCH) - pitch0) * t
  local length = length0 + (length1 - length0) * t
  cam.pitch = pitch
  cam.distance = length * cos(pitch)
  -- the target's shift towards the 2D field's middle (VOXEL_SWOOP_SHIFT_X/Z:
  -- upstream's measured offsets of its picture; here the flat view's own)
  local tx = cam.tx + (cam.panX or 0)
  local tz = cam.tz + (cam.panZ or 0)
  local sx, sz = (frame.cx - tx) * t, (frame.cz - tz) * t
  cam.panX, cam.panZ = (cam.panX or 0) + sx, (cam.panZ or 0) + sz
  cam.ex = cam.tx + cam.panX
  cam.ey = cam.ground + tan(pitch) * cam.distance
  cam.ez = cam.tz + cam.panZ + cam.distance
end

-- the 2D field's orthographic projection (CameraMatrices): `halfW` x `halfH`
-- tiles of ground, the height foreshortened by the 45 degree pitch; the
-- perspective `proj` blended into it element by element by `k`
function Swoop.blendProjection(proj, k, halfW, halfH, near, far)
  if not k or k <= 0 then return proj end
  if k > 1 then k = 1 end
  local hh = halfH * sin(rad(Swoop.PITCH))
  local ortho = { 1 / halfW, 0, 0, 0,
                  0, 1 / hh, 0, 0,
                  0, 0, -2 / (far - near), -(far + near) / (far - near),
                  0, 0, 0, 1 }
  local out = {}
  for i = 1, 16 do out[i] = proj[i] * (1 - k) + ortho[i] * k end
  return out
end

-- the world's height squashed towards the camera's ground (CameraMatrices'
-- pop-up book, shear 0), folded into the view: view x (T(g) S(h) T(-g))
function Swoop.squash(view, h, ground, mul)
  if not h or h >= 1 then return view end
  h = max(h, 0.002)
  local s = { 1, 0, 0, 0,
              0, h, 0, ground * (1 - h),
              0, 0, 1, 0,
              0, 0, 0, 1 }
  return mul(view, s)
end

-- the cards lying back with the camera (voxel_entities.c VoxelEntities_Emit):
-- (narrow, top y per height, top z per height) for the camera's `pitch`
function Swoop.cardLay(pitch, lay)
  local narrow = math.sqrt(cos(pitch))
  if not lay or lay <= 0 then return narrow, 1, 0 end
  local angle = lay * rad(90 - Swoop.PITCH)
  local squat = 1 + lay * (1 / (cos(rad(Swoop.PITCH)) * (Swoop.HEIGHT + 1)) - 1)
  narrow = 1 + (narrow - 1) * (1 - lay)
  return narrow, squat * cos(angle), -squat * sin(angle)
end

-- ── the flat view's place in the window (Renderer:endFrame's flat blit) ───
-- { pw, ph (framebuffer pixels), vw, vh (the world canvas, world pixels),
--   sp (framebuffer pixels a world pixel), ox, oy (its corner) }
function Swoop.flatGeometry()
  local Game = require("src.core.Game")
  local Zoom = require("src.render.Zoom")
  local r = Game.renderer
  local pw, ph = love.graphics.getDimensions()
  if love.graphics.getPixelDimensions then pw, ph = love.graphics.getPixelDimensions() end
  local vw, vh = r:worldViewSize()
  local sp = Zoom.scale(r:fitScale())
  if r.worldPresentationScale then sp = r:worldPresentationScale(sp, pw, ph, vw, vh) end
  return { pw = pw, ph = ph, vw = vw, vh = vh, sp = sp,
           ox = math.floor((pw - vw * sp) / 2), oy = math.floor((ph - vh * sp) / 2) }
end

-- The 2D field's framing on the ground: its middle (cx, cz in tiles, z on the
-- leaned relief) and half its height of ground (halfH, tiles); upstream's
-- 7.5 tiles (240 / 16 / 2) and measured shift, here the window's flat view.
function Swoop.flatFrame(state, list, reliefAt)
  local g = Swoop.flatGeometry()
  local c = state.camera or { x = 0, y = 0 }
  local wx = (c.x or 0) + (g.pw * 0.5 - g.ox) / g.sp
  local wy = (c.y or 0) + (g.ph * 0.5 - g.oy) / g.sp
  local cx, cz = wx / 16, wy / 16
  if reliefAt and list then
    local okR, _, shift = pcall(reliefAt, list, cx, cz)
    if okR and shift then cz = cz + shift end
  end
  return { cx = cx, cz = cz, halfH = g.ph / g.sp / 32, geometry = g }
end

-- The 2D field's picture this frame for the crossfade: the live world
-- canvas leaving, the copy taken as the mode came on arriving.
-- Copy of the last flat frame (Renderer.worldCanvas, still holding it in the
-- update before the frame draws), with the geometry it was shown at.
function Swoop.takeSnapshot()
  local Game = require("src.core.Game")
  local src = Game.renderer and Game.renderer.worldCanvas
  if not src then Swoop.snapshot = nil return false end
  local w, h = src:getDimensions()
  local snap = Swoop.snapCanvas
  if not (snap and snap:getWidth() == w and snap:getHeight() == h) then
    if snap then pcall(snap.release, snap) end
    snap = love.graphics.newCanvas(w, h, { dpiscale = src.getDPIScale and src:getDPIScale() or 1 })
    snap:setFilter("nearest", "nearest")
    Swoop.snapCanvas = snap
  end
  love.graphics.push("all")
  love.graphics.origin()
  love.graphics.setCanvas(snap)
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setShader()
  love.graphics.setBlendMode("replace")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(src, 0, 0)
  love.graphics.pop()
  Swoop.snapshot = snap
  return true
end

return Swoop
