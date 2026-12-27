-- e3ds21: Emerald 3DS's 3D battle effects over the voxel world (3ds_port
-- video/bworld.inc, voxel/voxel_battle.c VoxelBattle_Shadows, ctr_voxel.c
-- BattleCamera, video/present.inc), on top of lib/Battle.lua's stage + glide:
--
--   * the 3D BLUR tilt-shift and the bloom on the battle's world, as in the
--     field (RenderBattleWorld: VoxelDiorama, VoxelBloomCompose; lib/Diorama.lua)
--   * contact shadows: the GBA's scenery has a base under each side, the world
--     has not, so a soft dark-blue shadow (64x16 texture, rgb 8,20,40, alpha
--     .5 d sqrt d) lies under each battler and the foe's trainer, 24x5 GBA
--     pixels for the foe's side and 30x6 for the player's; none for the
--     player's own trainer (BattleWorldShadows)
--   * the entrance as a shot while the camera flies in: a zoom blur (two
--     magnified copies of the world, before the bloom) and speed lines as fast
--     as it travels -- OPTIONS > SPEED EFFECTS, on by default -- and, either
--     way, a dark indigo vignette as high as it climbs, cinema bars (22 + 10
--     soft rows of 240, over everything: the battlers and the text box too),
--     a white flash and a burst of glow where it lands (BattleIntro*)
--   * the scenery's sway: what the GBA does to BG3's scroll (a move shaking
--     the battle terrain) moves the battle camera (CtrVoxel_SetBattleFrame),
--     not while the intro slides or a move's own background is up.
-- A/B: E3DS_BFX21=0 drops all of it (back to e3ds20's battle), E3DS_SPEEDFX21=0|1
-- pins SPEED EFFECTS.
local V = ...
local Diorama = V.require("Diorama")
local Render = V.require("Render")

local BattleFx = {}
local floor, min, max, exp, sin = math.floor, math.min, math.max, math.exp, math.sin

BattleFx.KEY, BattleFx.DEFAULT = "battlespeedfx", "on"   -- battle_speed_fx (3ds_extras.c), default 1

-- ctr_voxel.c / bworld.inc constants
local GLIDE_FRAMES, TRAVEL, BARS_IN = 100, 0.78, 18
local GAME_H, ZOOM = 240, 1.4
local BAR, BAR_EDGE, STREAKS = 22, 10, 12
local SHADOW_W, SHADOW_H, SHADOW_ALPHA = 64, 16, 0.50
local FLOOR_GBA = 112                                    -- the text box's top line (BATTLE_INTRO_FLOOR)

local function clamp(t, a, b) return t < a and a or (t > b and b or t) end
local function smooth(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end

function BattleFx.enabled() return os.getenv("E3DS_BFX21") ~= "0" end

function BattleFx.speedFx()
  local env = os.getenv("E3DS_SPEEDFX21")
  if env then return env ~= "0" end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(BattleFx.KEY)
  return (value or BattleFx.DEFAULT) ~= "off"
end

-- The intro's shares this frame (BattleCamera): `frames` since the battle's
-- world came up, `u` the glide's progress 0..1 (Battle.lua's own clock).
function BattleFx.introOf(frames, u)
  u = clamp(u or 1, 0, 1)
  local p = clamp(u / TRAVEL, 0, 1)
  local q = clamp((u - TRAVEL) / (1 - TRAVEL), 0, 1)
  local i = {}
  i.flight = (p > 0 and p < 1) and sin(p * math.pi) or 0
  i.speed = (p > 0 and p < 1) and 16 * p * p * (1 - p) * (1 - p) or 0
  i.impact = (q > 0 and q < 1) and exp(-5 * q) * (1 - q) or 0
  i.bars = smooth(frames / BARS_IN) * (1 - smooth((q - 0.35) / 0.65))
  i.time = frames
  return i
end
BattleFx.GLIDE_FRAMES = GLIDE_FRAMES

-- BG3's scroll from rest, GBA pixels, either way round its 256-pixel turn
-- (BattleScenerySway)
function BattleFx.wrap256(v) return ((floor(v + 0.5) + 128) % 256) - 128 end

-- The BG3 scroll a move gives the battle terrain this frame (HOFS, VOFS): the
-- engine's heave tasks (Gen3MoveAnim:fieldOffset) move the field right by dx,
-- which is BG3's scroll going -dx.  Nothing while the intro slides or a move's
-- own background replaces BG3 (present.inc 565).
function BattleFx.scenerySway(battle)
  if not battle or (battle.introSlide or 0) > 0 then return 0, 0 end
  local anim = battle.gen3AnimPlaying and battle.gen3Anim
  if not anim then return 0, 0 end
  if anim.backgroundLayer then
    local ok, layer = pcall(anim.backgroundLayer, anim)
    if ok and layer and not layer.default then return 0, 0 end
  end
  if not anim.fieldOffset then return 0, 0 end
  local ok, dx, dy = pcall(anim.fieldOffset, anim)
  if not ok then return 0, 0 end
  return BattleFx.wrap256(-(dx or 0)), BattleFx.wrap256(-(dy or 0))
end

-- The camera moved by the sway: a GBA pixel at the target is this many tiles
-- across, and along the ground foreshortened by the pitch.
function BattleFx.sway(battle, x, z, pitch, distance, fov)
  if not BattleFx.enabled() then return x, z end
  local hx, hy = BattleFx.scenerySway(battle)
  if hx == 0 and hy == 0 then return x, z end
  local k = ZOOM * 2 * distance * math.tan(math.rad(fov) / 2) / GAME_H
  return x + hx * k, z + hy * k / math.sin(math.rad(pitch))
end

-- ── contact shadows: where the battle drew its battlers this frame ─────────
local shadowTex

local function shadowTexture()
  if shadowTex then return shadowTex end
  local d = love.image.newImageData(SHADOW_W, SHADOW_H)
  for y = 0, SHADOW_H - 1 do
    for x = 0, SHADOW_W - 1 do
      local u = (x + 0.5) / (SHADOW_W / 2) - 1
      local v = (y + 0.5) / (SHADOW_H / 2) - 1
      local dd = 1 - (u * u + v * v)
      local a = dd > 0 and SHADOW_ALPHA * dd * math.sqrt(dd) or 0
      d:setPixel(x, y, 8 / 255, 20 / 255, 40 / 255, floor(a * 255 + 0.5) / 255)
    end
  end
  shadowTex = love.graphics.newImage(d)
  shadowTex:setFilter("linear", "linear")
  shadowTex:setWrap("clamp", "clamp")
  return shadowTex
end

-- The opaque pixels' bounds of a drawn pic (an Image has no pixels to read on
-- LOVE): read back once through a small canvas and kept per image.
local boundsCache = setmetatable({}, { __mode = "k" })
function BattleFx.boundsOf(img)
  if not (img and img.getWidth) then return nil end
  local hit = boundsCache[img]
  if hit ~= nil then return hit or nil end
  local ok, b = pcall(function()
    local w, h = img:getWidth(), img:getHeight()
    local c = love.graphics.newCanvas(w, h, { dpiscale = 1 })
    love.graphics.push("all")
    love.graphics.origin()
    love.graphics.setShader()
    love.graphics.setScissor()
    love.graphics.setCanvas(c)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setBlendMode("replace")
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, 0, 0)
    love.graphics.pop()
    local d = c:newImageData()
    c:release()
    local minx, miny, maxx, maxy = w, h, -1, -1
    for y = 0, h - 1 do
      for x = 0, w - 1 do
        local _, _, _, a = d:getPixel(x, y)
        if a > 0 then
          if x < minx then minx = x end
          if x > maxx then maxx = x end
          if y < miny then miny = y end
          if y > maxy then maxy = y end
        end
      end
    end
    d:release()
    if maxx < 0 then return false end
    return { minx = minx, miny = miny, maxx = maxx, maxy = maxy }
  end)
  boundsCache[img] = (ok and b) or false
  return (ok and b) or nil
end

-- One battler drawn at top-left (x, y) at `scale` (BattleState:drawBattlerPic):
-- its feet, in the battle surface's pixels.  A floating foe (its species'
-- elevation) gets the shadow on the ground under it, where the cartridge's
-- own shadow sprite lies.
function BattleFx.recordPic(battle, battler, x, y, scale)
  if not (battle and battle.e3dsWorld and battler and x and y) then return end
  local okG, Gen3Battle = pcall(require, "src.battle.Gen3Battle")
  if not okG then return end
  local img = battle.battlerPic and battle:battlerPic(battler)
  if not (img and img.getWidth) then
    local okP, pic = pcall(battle.picImage, battle, battler.sprite)
    img = okP and pic or nil
  end
  if not (img and img.getWidth) then return end
  scale = scale or 1
  local b = BattleFx.boundsOf(img) or (type(battler.sprite) == "string" and Gen3Battle.opaqueBounds(battler.sprite)) or nil
  local fx, fy
  if b then fx, fy = (b.minx + b.maxx + 1) / 2, b.maxy + 1 else fx, fy = img:getWidth() / 2, img:getHeight() end
  local sx = 0
  if battle.gen3AnimShake then
    local okS, dx = pcall(battle.gen3AnimShake, battle, battler)
    if okS and type(dx) == "number" then sx = dx end
  end
  local lift = 0
  local species = battler.species or (battler.mon and battler.mon.species)
  local elev = battle.data and battle.data.constants and battle.data.constants.gen3Elevation
  if species and elev and not battler.isPlayer then lift = elev[species] or 0 end
  local list = battle.__e3ds21Shadows
  if not list then list = {}; battle.__e3ds21Shadows = list end
  list[#list + 1] = { x = x + fx * scale + sx, y = y + fy * scale + lift - 1, enemy = not battler.isPlayer }
end

-- The foe's trainer, standing where its Pokemon will (drawPicsLayer places
-- him on the opponent's platform; the player's own trainer has no shadow).
function BattleFx.recordTrainer(battle, slide, sx, sy)
  if not (battle and battle.e3dsWorld and battle.showEnemyTrainer and battle.trainerPic) then return end
  local okG, Gen3Battle = pcall(require, "src.battle.Gen3Battle")
  if not (okG and battle.gen3Layout and battle:gen3Layout()) then return end
  local okP, spots = pcall(Gen3Battle.platforms, battle)
  local spot = okP and spots and spots.opponent
  if not spot then return end
  local off = 0
  if battle.picOffset then
    local okO, o = pcall(battle.picOffset, battle, "foe")
    if okO and type(o) == "number" then off = o end
  end
  local list = battle.__e3ds21Shadows
  if not list then list = {}; battle.__e3ds21Shadows = list end
  -- e3ds23: in a double battle each trainer stands where its Pokemon will
  -- (Gen3Battle.picPlacement's doubles shift: the left one at position 1,
  -- the second trainer, when two walked up, at OPPONENT_RIGHT); a shadow each
  local who = { 1 }                                                    -- e3ds23
  local double = battle.isDouble and battle:isDouble()
  if double and battle.trainerPicB then who[2] = 3 end
  for _, pos in ipairs(who) do
    local at = double and BattleFx.doublesSpot(battle, spot, pos) or spot
    list[#list + 1] = { x = at.x - (slide or 0) + (sx or 0) + off, y = at.y + (sy or 0) - 1, enemy = true }
  end
end

-- e3ds23: the singles platform spot moved to battler position `pos` in a
-- double battle (gen3BattlerCoords doubles - singles, as picPlacement does)
function BattleFx.doublesSpot(battle, spot, pos)
  local coords = battle.data and battle.data.constants and battle.data.constants.gen3BattlerCoords
  local mine = coords and coords.doubles and coords.doubles[pos + 1]
  local was = coords and coords.singles and coords.singles[(pos % 2) + 1]
  if not (mine and was) then return spot end
  return { x = spot.x + (mine.x - was.x), y = spot.y + (mine.y - was.y) }
end

-- once per battle frame, before the battle draws: a fresh list (the last one
-- kept while a move's composited OAM pass draws the pics some other way)
function BattleFx.beginFrame(battle)
  if not battle then return end
  battle.__e3ds21Prev = battle.__e3ds21Shadows
  battle.__e3ds21Shadows = nil
end

function BattleFx.shadowsOf(battle)
  local list = battle and battle.__e3ds21Shadows
  if (not list or #list == 0) and battle and battle.gen3AnimPlaying then list = battle.__e3ds21Prev end
  return list or {}
end

-- Seam: record what drawBattlerPic / drawPicsLayer draw (installed once by Battle.install).
function BattleFx.install(BattleState)
  if rawget(BattleState, "__e3ds21Fx") then return end
  local innerPic = BattleState.drawBattlerPic
  if type(innerPic) == "function" then
    BattleState.drawBattlerPic = function(self, battler, x, y, scale, ...)
      if self.e3dsWorld then
        local hidden = self.gen3AnimMonBgHidden and self:gen3AnimMonBgHidden(battler)
        if not hidden then pcall(BattleFx.recordPic, self, battler, x, y, scale) end
      end
      return innerPic(self, battler, x, y, scale, ...)
    end
  end
  local innerPics = BattleState.drawPicsLayer
  if type(innerPics) == "function" then
    BattleState.drawPicsLayer = function(self, slide, sx, sy, onlySide, ...)
      if self.e3dsWorld and onlySide ~= "player" then pcall(BattleFx.recordTrainer, self, slide, sx, sy) end
      return innerPics(self, slide, sx, sy, onlySide, ...)
    end
  end
  BattleState.__e3ds21Fx = true
end

-- ── the finished world picture ─────────────────────────────────────────────
local targets = {}
local function canvas(slot, w, h)
  local c = targets[slot]
  if c and c.w == w and c.h == h then return c.canvas end
  if c then pcall(c.canvas.release, c.canvas) end
  local ok, made = pcall(love.graphics.newCanvas, w, h, { dpiscale = 1 })
  if not ok then targets[slot] = nil return nil end
  made:setFilter("linear", "linear")
  targets[slot] = { w = w, h = h, canvas = made }
  return made
end

function BattleFx.release()
  for _, c in pairs(targets) do pcall(c.canvas.release, c.canvas) end
  targets = {}
end

-- what render.hud draws over the finished frame (the cinema bars)
BattleFx.pendingBars = nil
BattleFx.last = { ms = 0, shadows = 0, dio = 0, bloom = 0, speed = 0, bars = 0, impact = 0 }

-- `geo`: { left, top, kx, ky } -- the battle picture in the window as
-- fractions (Battle.lua pictureRect), `offset` the field's place in a wider
-- surface.  Returns the canvas to hand the renderer.
function BattleFx.finish(battle, src, intro, geo)
  if not (src and BattleFx.enabled()) then return src end
  local t0 = love.timer.getTime()
  intro = intro or BattleFx.introOf(1e9, 1)
  local w, h = src:getDimensions()
  local left, top, kx, ky = geo[1], geo[2], geo[3], geo[4]
  local okG, Gen3Battle = pcall(require, "src.battle.Gen3Battle")
  local offset = okG and Gen3Battle.fieldOffset(battle) or 0
  local function gx(x) return (left + (x - offset) * kx) * w end
  local function gy(y) return (top + y * ky) * h end
  local u = ky * h / ZOOM                                            -- our pixels a 3DS screen pixel
  local cx, cy = gx(120 + offset), gy(112 + (GAME_H / 2 - 192) / ZOOM)   -- where the camera looks

  -- the 3D BLUR + bloom (with the landing's burst), as in the field
  local dio = Diorama.strength()
  local bloom = 0
  if Diorama.bloomOn() then
    bloom = Diorama.bloomOf(Render.outdoorNow, Render.underNow, Render.weatherNow, Render.light, Render.caveFogNow)
    if intro.impact > 0.01 then bloom = min(bloom + 0.7 * intro.impact, 1) end
  end
  local okD, base = pcall(Diorama.apply, src, dio, bloom, 0, "battle")
  if not okD then V.log("battle post-pass failed: %s", tostring(base)); base = src end
  local zoom = intro.speed >= 0.04 and BattleFx.speedFx()
  local dst = base
  love.graphics.push("all")
  love.graphics.origin()
  love.graphics.setShader()
  if zoom then
    local c = canvas("zoom", w, h)
    if c then
      dst = c
      love.graphics.setCanvas(c)
      love.graphics.setBlendMode("replace")
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(base, 0, 0)
      love.graphics.setBlendMode("alpha")
      local oldMin, oldMag = src:getFilter()
      src:setFilter("linear", "linear")
      local s = intro.speed
      for _, tap in ipairs({ { 1 + 0.035 * s, 0.50 * s }, { 1 + 0.080 * s, 0.32 * s } }) do
        love.graphics.setColor(1, 1, 1, tap[2])
        love.graphics.draw(src, cx - cx * tap[1], cy - cy * tap[1], 0, tap[1], tap[1])
      end
      src:setFilter(oldMin, oldMag)
    end
  end
  love.graphics.setCanvas(dst)
  love.graphics.setBlendMode("alpha")

  -- contact shadows
  local list = BattleFx.shadowsOf(battle)
  if #list > 0 then
    local tex = shadowTexture()
    love.graphics.setColor(1, 1, 1, 1)
    for _, sh in ipairs(list) do
      local rx = (sh.enemy and 24 or 30) * kx * w
      local ry = (sh.enemy and 5 or 6) * ky * h
      love.graphics.draw(tex, gx(sh.x) - rx, gy(sh.y) - ry, 0, rx * 2 / SHADOW_W, ry * 2 / SHADOW_H)
    end
  end

  -- speed lines and the vignette (BattleIntroAtmosphere)
  local bottom = 192                                                 -- 3DS rows: the text box's top
  if intro.speed > 0.04 and BattleFx.speedFx() then
    for i = 0, STREAKS - 1 do
      local hh = ((i + 1) * 2654435761) % 4294967296
      local y = 6 + floor(hh / 256) % floor(bottom - 12)
      local length = (70 + floor(hh / 65536) % 110) * u
      local pace = (26 + floor(hh / 1048576) % 18) * u
      local x = w - math.fmod(intro.time * pace + (hh % 400) * u, w + length)
      local alpha = intro.speed * (0.35 + 0.35 * (floor(hh / 16) % 4) / 3)
      if math.abs(y - bottom * 0.55) < 24 then y = y < bottom * 0.55 and y - 24 or y + 24 end
      local sy = cy + (y - GAME_H / 2) * u
      local thick = (floor(hh / 16) % 2 == 1) and 2 or 1
      BattleFx.gradientRect(x, sy, length, thick * u, { 225 / 255, 236 / 255, 1, alpha }, { 225 / 255, 236 / 255, 1, 0 }, "h")
    end
  end
  local shade = max(0.60 * intro.flight, 0.30 * intro.bars)
  if shade > 0.01 then
    local a = min(shade, 1) * 230 / 255
    local dark, none = { 8 / 255, 6 / 255, 34 / 255, a }, { 8 / 255, 6 / 255, 34 / 255, 0 }
    local band, side = 64 * u, 96 * u
    local low = min(h, gy(FLOOR_GBA))
    BattleFx.gradientRect(0, 0, w, band, dark, none, "v")
    BattleFx.gradientRect(0, low - band, w, band, none, dark, "v")
    BattleFx.gradientRect(0, 0, side, low, dark, none, "h")
    BattleFx.gradientRect(w - side, 0, side, low, none, dark, "h")
  end
  -- the landing's flash (BattleIntroFlash)
  if intro.impact > 0.01 then
    love.graphics.setColor(1, 250 / 255, 235 / 255, min(intro.impact, 1) * 170 / 255)
    love.graphics.rectangle("fill", 0, 0, w, h)
  end
  love.graphics.pop()

  BattleFx.pendingBars = intro.bars > 0.01 and intro.bars or nil
  local L = BattleFx.last
  L.ms, L.shadows, L.dio, L.bloom = (love.timer.getTime() - t0) * 1000, #list, Diorama.last.dio, Diorama.last.bloom
  L.speed, L.bars, L.impact = intro.speed, intro.bars, intro.impact
  return dst
end

-- A rectangle shaded from colour a to colour b, across ("h") or down ("v").
local gradMesh
function BattleFx.gradientRect(x, y, w, h, a, b, dir)
  if w <= 0 or h <= 0 then return end
  if not gradMesh then
    gradMesh = love.graphics.newMesh({ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }, "fan", "stream")
  end
  local tl, tr, br, bl
  if dir == "h" then tl, tr, br, bl = a, b, b, a else tl, tr, br, bl = a, a, b, b end
  gradMesh:setVertices({
    { x, y, 0, 0, tl[1], tl[2], tl[3], tl[4] },
    { x + w, y, 1, 0, tr[1], tr[2], tr[3], tr[4] },
    { x + w, y + h, 1, 1, br[1], br[2], br[3], br[4] },
    { x, y + h, 0, 1, bl[1], bl[2], bl[3], bl[4] },
  })
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(gradMesh)
end

-- The cinema bars over the finished frame (BattleIntroBars): called from the
-- render.hud seam, so they lie over the battlers and the text box as well.
function BattleFx.drawBars()
  local bars = BattleFx.pendingBars
  BattleFx.pendingBars = nil
  if not bars then return end
  local ww, wh = love.graphics.getDimensions()
  local unit = wh / GAME_H
  local bar, edge = BAR * bars * unit, BAR_EDGE * bars * unit
  local black, none = { 0, 0, 0, 1 }, { 0, 0, 0, 0 }
  love.graphics.push("all")
  love.graphics.setShader()
  love.graphics.setCanvas()
  love.graphics.origin()
  love.graphics.setScissor()
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", 0, 0, ww, bar)
  BattleFx.gradientRect(0, bar, ww, edge, black, none, "v")
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", 0, wh - bar, ww, bar)
  BattleFx.gradientRect(0, wh - bar - edge, ww, edge, none, black, "v")
  love.graphics.pop()
end

return BattleFx
