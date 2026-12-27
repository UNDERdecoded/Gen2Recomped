-- Zallax's Emerald 3DS Voxels (ported by Ceedrack): the voxel overworld of Emerald 3DS
-- (https://github.com/ZallaxDev/emerald-3ds, by Zallax, MIT) on this engine.
--
-- Emerald 3DS models Hoenn from the cartridge's own drawing: every building
-- is a mesh that reproduces its art pixel for pixel in the GBA's projection,
-- the mountains are relief lattices read off the drawing, the signposts are
-- pixel voxels and the trees are its own original art.  Its generators turn
-- the player's ROM into four files (buildings, relief, regions, signposts);
-- bake/bake.py runs them unchanged and drops the files in generated/ -- a folder name
-- scripts/pack_love.sh prunes from every build, so the ROM-derived files
-- never leave the player's own machine.  A release has no Python and no
-- generated/: there the same generators, ported to Lua (lib/bake), run in a
-- background thread the first time E3DS 3D is switched on, from the ROM the
-- player gives the mod once (lib/BakeJob.lua), into the save folder's
-- e3ds_voxel/.  This mod
-- reads those files and draws them the way the 3DS does -- see lib/Render.lua
-- for the frame and lib/Builder.lua for the geometry.
--
-- It registers one drawWorld pipeline, "e3ds_voxel": OFF and the five 3D
-- ANGLE rungs of the original (34-46 degrees, 40 its default), on hotkey 0.
-- Presentational only: nothing about where anybody stands changes.

local mod = ...

local V = { mod = mod, path = mod.path }
local modules = {}

function V.log(fmt, ...)
  local ok, Logger = pcall(require, "src.core.Logger")
  local msg = ("e3ds_voxel: " .. fmt):format(...)
  if ok and Logger and Logger.warn then Logger.warn("%s", msg) else print(msg) end
end

function V.require(name)
  local hit = modules[name]
  if hit ~= nil then return hit end
  local rel = "lib/" .. name .. ".lua"
  local source = mod:read(rel)
  if not source then error(("EMERALD_3DS_VOXEL: %s is missing -- reinstall the mod"):format(rel), 0) end
  local chunk, err = load(source, "@" .. mod.path .. "/" .. rel)
  if not chunk then error(("EMERALD_3DS_VOXEL: %s did not compile: %s"):format(rel, tostring(err)), 0) end
  local value = chunk(V)
  modules[name] = value
  return value
end
mod.V = V
_G.__EMERALD_3DS_VOXEL_V = V

local Data = V.require("Data")
local Render = V.require("Render")
local Battle = V.require("Battle")
local BakeJob = V.require("BakeJob")
local BakeUI = V.require("BakeUI")
local Fly = V.require("Fly")                                         -- e3ds13
local Shadow = V.require("Shadow")                                   -- e3ds16
local Swoop = V.require("Swoop")                                     -- e3ds20
local Diorama = V.require("Diorama")                                 -- e3ds20
local Weather3D = V.require("Weather3D")                             -- e3ds20

local function isEmerald()
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  return ok and GameVersion.get and GameVersion.get() == "emerald"
end

-- e3ds2: a problem the player should see rather than a silent flat (or
-- black) world: { text, at }, shown by BakeUI's corner box while E3DS 3D is
-- on, refreshed while it keeps happening, and written to log.txt once a kind.
function V.problem(text)
  local now = love.timer and love.timer.getTime() or os.clock()
  local p = V.lastProblem
  if p and p.text == text then p.at = now return end
  V.lastProblem = { text = tostring(text), at = now }
  V.log("PROBLEM: %s", tostring(text))
end

local warned = false
local function ready()
  if not isEmerald() then return false end
  -- e3ds2: a damaged or truncated bake must not raise out of the pipeline's
  -- update (the engine retires a pipeline that does): say so and stay flat
  local okL, ok, why = pcall(Data.load)
  if not okL then
    Data.ready, Data.why = false, "could not read the built voxels: " .. tostring(ok)
    ok, why = false, Data.why
    V.problem(Data.why .. " -- rebuild them from Mods > 3DS VOXELS")
  end
  if not ok and not warned then
    warned = true
    V.log("voxel data not baked yet (%s) -- it is built in-game from your Emerald ROM", tostring(why))
  end
  return ok
end

-- ------------------------------------------------------- the in-game bake --
-- (lib/BakeJob.lua).  A finished bake swaps the new files in: everything
-- parsed or built from the old ones is dropped, and since the row is on the
-- voxels simply appear on the next frame.
BakeJob.onDone = function()
  Data.reset()
  Render.drop()
  Render.invalidate()
  V.require("Trees").reset()
  warned = false
  -- e3ds5: EVER GRANDE was switched while this bake ran
  if BakeJob.rebakeAfter then
    BakeJob.rebakeAfter = nil
    if BakeJob.wanted() then BakeJob.start() return end
  end
  BakeJob.reason = nil
end

-- Bake if the data calls for it.  `force` re-bakes a folder that is fine
-- (the options row); otherwise only missing or stale data starts one.
local function bakeIfNeeded(force)
  if BakeJob.running() then return end
  if not force and not BakeJob.wanted() then return end
  BakeJob.start(nil, force)                                          -- e3ds12: forced = a whole bake
end

-- the level the row had last tick: switching it on is what starts a bake
local lastLevel = nil

local frameDt = 1 / 60

-- e3ds20: the swoop between the 2D field and the voxel world (lib/Swoop.lua):
-- the rung the mode was on as it went off (the leaving camera's pitch)
local swoopLevel = 3

-- e3ds20: the picture's post-pass (lib/Diorama.lua): the 3D BLUR tilt-shift
-- and the bloom, both going with the swoop's neutral light, and the swoop's
-- softening of the voxel picture through its crossfade
local function postOf(canvas)
  if not canvas then return canvas end
  local fr = Swoop.frameNow()
  local keep = 1 - Swoop.neutralOf(fr)
  local dio = Diorama.strength() * keep
  local bloom = 0
  if Diorama.bloomOn() then
    bloom = Diorama.bloomOf(Render.outdoorNow, Render.underNow, Render.weatherNow, Render.light, Render.caveFogNow) * keep
  end
  local ok, out = pcall(Diorama.apply, canvas, dio, bloom, fr.blur or 0, "field")
  if ok then return out end
  V.log("post-pass failed: %s", tostring(out))
  return canvas
end

-- The voxel world drawn for the swoop leaving it (the pipeline is already
-- off, so the engine drew the 2D field): a context of our own, no field
-- effects (they are the flat picture's now), the rung it was on.
local function swoopVoxel(pw, ph)
  if not ready() then return nil end
  local okG, Game = pcall(require, "src.core.Game")
  local ow = okG and Game and Game.overworld
  if not (ow and ow.map and ow.player and Game.renderer) then return nil end
  local Zoom = require("src.render.Zoom")
  local vw, vh = Game.renderer:worldViewSize()
  local c = { state = ow, cam = ow.camera, vw = vw, vh = vh, bgY = ow.camera and ow.camera.y or 0,
              width = pw, height = ph, pixelWidth = pw, pixelHeight = ph,
              scale = Zoom.scale(Game.renderer:fitScale()), level = swoopLevel }
  local depth = love.graphics.getStackDepth and love.graphics.getStackDepth() or nil
  local ok, result = pcall(Render.drawWorld, c, frameDt, swoopLevel)
  Weather3D.owned = nil                                              -- the flat picture keeps its weather
  if depth then
    while love.graphics.getStackDepth() > depth do love.graphics.pop() end
  end
  if not ok then
    V.log("swoop world failed: %s", tostring(result))
    return nil
  end
  return postOf(result)
end

-- The swoop's frame, over the engine's composite (render.compose): the voxel
-- picture (the pipeline's arriving, ours leaving), the 2D field laid over
-- it at fade2d and softened likewise, and the flash (strength 0 upstream).
local function composeSwoop(renderer, cctx)
  local fr = Swoop.frameNow()
  local phase = Swoop.phase()
  local P = Swoop.PHASES
  local leaving = phase == P.TILT_OUT or phase == "flatten" or phase == P.FLASH_OUT
  local over, pic2d = cctx.worldOverride, nil
  if leaving then
    if not cctx.worldActive then Swoop.stop() return end            -- not a field frame
    if phase == P.FLASH_OUT and (fr.flash or 0) <= 0.005 then return end
    pic2d = cctx.worldCanvas
    if Swoop.showsVoxel(Swoop.state) then
      over = swoopVoxel(cctx.pw, cctx.ph)
      if not over then Swoop.loseVoxel(Swoop.state) end             -- the voxel world is gone: the flash alone
    end
  else
    if not over then Swoop.stop() return end                        -- not drawn after all
    pic2d = Swoop.snapshot
  end
  local g = Swoop.flatGeometry()
  local target = Swoop.compCanvas
  if not (target and target:getWidth() == cctx.pw and target:getHeight() == cctx.ph) then
    if target then pcall(target.release, target) end
    target = love.graphics.newCanvas(cctx.pw, cctx.ph, { dpiscale = 1 })
    Swoop.compCanvas = target
  end
  love.graphics.push("all")
  love.graphics.origin()
  love.graphics.setCanvas(target)
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setShader()
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1, 1)
  if over then
    local ow, oh = over:getDimensions()
    love.graphics.draw(over, 0, 0, 0, cctx.pw / ow, cctx.ph / oh)
  end
  local fade = fr.fade2d or 0
  if pic2d and (fade > 0.002 or not over) then
    Diorama.drawSoft(pic2d, g.ox, g.oy, g.sp, g.sp, over and fade or 1, (fr.blur or 0) * fade)
  end
  if (fr.flash or 0) > 0.005 then
    local c = fr.colour
    love.graphics.setColor(c[1], c[2], c[3], math.min(1, fr.flash))
    love.graphics.rectangle("fill", 0, 0, cctx.pw, cctx.ph)
  end
  love.graphics.pop()
  renderer:setWorldOverride(target)
  Swoop.drawn = (Swoop.drawn or 0) + 1
end

mod.content.render_pipelines:register("e3ds_voxel", {
  label = "E3DS 3D",
  levels = { "OFF", "34", "37", "40", "43", "46" },
  hotkey = "0",
  -- above DRAMATIC_SHAPE's voxel mode (20), so with both switched on this is
  -- the one that draws
  priority = 30,
  available = function()
    return isEmerald() and Render.available() and true or false
  end,
  update = function(dt, level)
    frameDt = dt or frameDt
    -- the 3D battles (lib/Battle.lua): installed on the first tick, when the
    -- engine's battle modules and DRAMATIC_SHAPE's are all loaded
    if isEmerald() then
      if not Battle.installed then
        local ok, err = pcall(Battle.install)
        Battle.installed = true
        if not ok then V.log("battle seams not installed: %s", tostring(err)) end
      end
      BakeJob.poll()
      local on = level and level > 0
      if on and not (lastLevel and lastLevel > 0) then bakeIfNeeded(false) end
      -- e3ds20: the swoop's clock, then a switch of the mode starts one
      -- (present.inc: the option off with the voxel world up, or on with the
      -- 2D field up); the first tick (a restored level) has no 2D frame before it
      Swoop.tick(dt)
      local was = lastLevel and lastLevel > 0
      if lastLevel ~= nil and Swoop.enabled() and on ~= was then
        if on then
          if ready() and Render.available() and pcall(Swoop.takeSnapshot) and Swoop.snapshot then
            Swoop.start(true, true)
            Render.cam.map = nil                                     -- snapped to the player (VoxelCamera_Snap), not eased from where it was left
          end
        else
          swoopLevel = lastLevel
          Swoop.start(false, ready() and Render.cam.map ~= nil)
        end
      end
      lastLevel = level
      if on then ready() end
      Battle.quietDramaticShape()
      Battle.update()
    elseif BakeJob.running() then
      BakeJob.poll()
    end
    BakeUI.updateRow()
  end,
  drawWorld = function(ctx)
    if not ready() then return nil end
    -- an error mid-frame must not leave the frame's graphics state pushed
    -- (the engine retires a pipeline that does): unwind, log once a kind,
    -- and let this frame fall back to the flat view
    local depth = love.graphics.getStackDepth and love.graphics.getStackDepth() or nil
    local ok, result = pcall(Render.drawWorld, ctx, frameDt, ctx.level or 3)
    if ok then return postOf(result) end                             -- e3ds20: 3D BLUR, bloom, the swoop's softening
    if depth then
      while love.graphics.getStackDepth() > depth do love.graphics.pop() end
    end
    love.graphics.setShader()
    love.graphics.setCanvas()
    Render.errors = Render.errors or {}
    if not Render.errors[tostring(result)] then
      Render.errors[tostring(result)] = true
      V.log("frame failed: %s", tostring(result))
    end
    V.problem("E3DS 3D could not draw on this device (" .. tostring(result) .. "); showing the flat view")   -- e3ds2
    return nil
  end,
  invalidate = function()
    Render.invalidate()
    Diorama.release()                                                -- e3ds20
  end,
})

-- e3ds20: the swoop's frame over the engine's composite (lib/Swoop.lua): the
-- world override this frame becomes the crossfade, under the UI as upstream's
mod.hooks:wrap("render.compose", function(next, renderer, cctx, ...)
  if Swoop.active() and isEmerald() and type(cctx) == "table" then
    local depth = love.graphics.getStackDepth and love.graphics.getStackDepth() or nil
    local okS, errS = pcall(composeSwoop, renderer, cctx)
    if depth then
      while love.graphics.getStackDepth() > depth do love.graphics.pop() end
    end
    if not okS then V.log("swoop failed: %s", tostring(errS)); Swoop.stop() end
  end
  return next(renderer, cctx, ...)
end)

-- Where the battle's picture lies in the window, for the battle camera's
-- framing: the metrics of the frame just finished.
mod.hooks:wrap("render.hud", function(next, game, viewport, ...)
  Battle.viewport = viewport
  if isEmerald() then pcall(V.require("BattleFx").drawBars) end    -- e3ds21: the 3D battle's cinema bars
  -- e3ds13: the Fly cinematic's wind and cloud cover over the game's picture
  -- (under every other mod's HUD, as upstream's is under the 2D UI)
  if Fly.active() and isEmerald() then
    local okF, errF = pcall(Fly.drawOverlay, viewport)
    if not okF then V.log("fly overlay failed: %s", tostring(errF)); Fly.cancel() end
  end
  local result = next(game, viewport, ...)
  -- the bake's progress box, over the finished frame
  if (BakeJob.state ~= "idle" or V.lastProblem) and isEmerald() then   -- e3ds2: or a problem note
    local okP, Pipelines = pcall(require, "src.render.Pipelines")
    local level = okP and Pipelines.level and Pipelines.level("e3ds_voxel") or 0
    pcall(BakeUI.draw, viewport, level)
  end
  return result
end)

-- e3ds13: the Fly cinematic's clock, once a game frame on the logic step
-- (before the overworld's update, as upstream steps it with the game's frames)
mod.hooks:wrap("input.step", function(next, game, ...)
  if isEmerald() then
    local okF, errF = pcall(Fly.tick, game)
    if not okF then V.log("fly tick failed: %s", tostring(errF)); Fly.cancel() end
  end
  return next(game, ...)
end)

-- ------------------------------------------------- options and ROM import --
-- One row in the mod's own options: build (or rebuild) the voxels now.  Its
-- value is the job's state.  The EMERALD ROM row beside it is the engine's
-- (manifest.json `required_imports`); when a ROM lands there the bake starts.
local MOD_ID = (mod.manifest and mod.manifest.id) or "EMERALD_3DS_VOXEL"

if mod.options and mod.options.define then
  mod.options:define({
    { key = "bake", type = "action", label = "3DS VOXELS", action = "BUILD",
      description = "Build Emerald 3DS's voxel models from your Emerald ROM now "
        .. "(a few minutes, in the background). Needs the EMERALD ROM row below "
        .. "and a network connection the first time." },
    -- e3ds5: which Ever Grande the voxels are built from (lib/bake/added.lua)
    { key = BakeJob.EVERGRANDE_KEY, type = "choice", label = "EVER GRANDE",
      choices = { { "RETAIL", "retail" }, { "EMERALD 3DS", "e3ds" } }, default = "retail",
      description = "RETAIL builds Ever Grande as the game you play has it. EMERALD 3DS "
        .. "uses Zallax's enlarged Ever Grande tileset and palettes (Celebi's shrine) for "
        .. "the voxel look. Switching rebuilds the voxels (a few minutes, in the background)." },
    -- e3ds10: Emerald 3DS's day and night (lib/Night.lua), off as upstream's
    { key = "daynight", type = "choice", label = "DAY/NIGHT",
      choices = { { "OFF", "off" }, { "CLOCK", "clock" } }, default = "off",
      description = "CLOCK lights the 3D outdoors by the time of day, as Emerald 3DS's DAY/NIGHT "
        .. "option does: warm mornings and sunsets, blue nights, and after dusk lit windows, "
        .. "lamps and the light they throw on the ground. The time is the wall clock's "
        .. "(else this device's). OFF keeps it always day." },
    -- e3ds11: Emerald 3DS's face lean (settings.txt voxel_face_lean, lib/Builder.lua)
    { key = "facelean", type = "choice", label = "FACE LEAN",
      choices = { { "OFF", "0" }, { "50%", "50" }, { "75%", "75" }, { "100%", "100" } }, default = "75",
      description = "How far the cliffs' south faces slope back, as Emerald 3DS's voxel_face_lean "
        .. "setting (75% there by default): the mountains lean away so their faces and stairs read "
        .. "as slopes. OFF draws the faces straight up, as the GBA picture stands." },
    -- e3ds16: Emerald 3DS's SHADOW QUALITY (settings.txt voxel_shadows, lib/Shadow.lua)
    { key = Shadow.KEY, type = "choice", label = "SHADOW QUALITY",
      choices = { { "LOW", "low" }, { "HIGH", "high" } }, default = Shadow.default(),
      description = "LOW: simple shadows, baked into the scenery. HIGH: shadows with the exact shape "
        .. "of what casts them (buildings, cliffs, the trees' crowns), sharper but slower, as Emerald "
        .. "3DS's SHADOW QUALITY option. A computer starts on HIGH, a phone on LOW." },
    -- e3ds20: Emerald 3DS's 3D BLUR (settings.txt voxel_blur, lib/Diorama.lua)
    { key = Diorama.KEY, type = "choice", label = "3D BLUR",
      choices = { { "OFF", "0" }, { "10%", "10" }, { "20%", "20" }, { "30%", "30" }, { "40%", "40" }, { "50%", "50" },
                  { "60%", "60" }, { "70%", "70" }, { "80%", "80" }, { "90%", "90" }, { "100%", "100" } },
      default = Diorama.DEFAULT,
      description = "The miniature's tilt-shift, as Emerald 3DS's 3D BLUR option: the distance at the top "
        .. "of the screen and the nearest ground at the bottom softly blurred, the band round you sharp. "
        .. "Its strength, full by default; OFF keeps the whole picture sharp." },
    -- e3ds25: Emerald 3DS's SPRITE FILTER (settings.txt voxel_sprite_filter, lib/SpriteFilter.lua)
    { key = "spritefilter", type = "choice", label = "SPRITE FILTER",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "off",
      description = "Smooths the characters and POKeMON of the 3D world so their pixels stay even "
        .. "with the camera tilted, as Emerald 3DS's SPRITE FILTER option. A little softer up close." },
    -- e3ds25: Emerald 3DS's 3D BATTLE (settings.txt voxel_battle, lib/Battle.lua)
    { key = "battle3d", type = "choice", label = "3D BATTLE",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "on",
      description = "Battles take place over the 3D world around you instead of the original "
        .. "backgrounds, as Emerald 3DS's 3D BATTLE option (only while E3DS 3D is on)." },
    -- e3ds21: Emerald 3DS's SPEED EFFECTS (settings battle_speed_fx, lib/BattleFx.lua)
    { key = "battlespeedfx", type = "choice", label = "SPEED EFFECTS",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "on",
      description = "The zoom blur and speed lines when a 3D battle starts, as Emerald 3DS's SPEED "
        .. "EFFECTS option. The rest of the entrance (the camera's flight, the cinema bars, the "
        .. "flash) stays either way." },
    -- e3ds25: Emerald 3DS's IDLE TAUNTS + SLOW FAINT (settings battle_taunt / battle_slow_faint, lib/BattleTaunt.lua)
    { key = "battletaunt", type = "choice", label = "IDLE TAUNTS",
      choices = { { "OFF", "off" }, { "FOE", "foe" }, { "YOURS", "yours" }, { "BOTH", "both" } }, default = "foe",
      description = "Idle animations about every 3 seconds at the action menu, sometimes a taunt with "
        .. "a cry, as Emerald 3DS's IDLE TAUNTS option. With BOTH, the side that is ahead taunts "
        .. "first more often and the other answers." },
    { key = "slowfaint", type = "choice", label = "SLOW FAINT",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "on",
      description = "A fainting POKeMON's picture slows down during its last cry before it falls, as "
        .. "in later games (Emerald 3DS's SLOW FAINT option). No extra movement." },
    -- e3ds16: Emerald 3DS's night veil + fireflies (settings.txt voxel_night_veil / voxel_fireflies)
    { key = "nightfx", type = "choice", label = "NIGHT VEIL",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "on",
      description = "With DAY/NIGHT on CLOCK: at night the dark gathers round the screen's edges "
        .. "and the distance, leaving the ground round you moonlit, and fireflies glow on clear "
        .. "nights, as in Emerald 3DS. OFF lights the night evenly." },
    -- e3ds19: Emerald 3DS's water glitter (settings.txt voxel_glitter, lib/WaterFx.lua)
    { key = "glitter", type = "choice", label = "WATER GLITTER",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "on",
      description = "The sun's sparkling path on seas, lakes and rivers, running towards the sun "
        .. "(with DAY/NIGHT on CLOCK it follows the sun through the day, and a faint cool one lies "
        .. "under the moon), as in Emerald 3DS. None in rain, fog, sand, ash or snow." },
    -- e3ds19: Emerald 3DS's cave veil (settings.txt voxel_cave_veil, lib/Cave.lua)
    { key = "caveveil", type = "choice", label = "CAVE VEIL",
      choices = { { "OFF", "off" }, { "ON", "on" } }, default = "on",
      description = "In caves the picture dims gently towards the screen's edges and a faint warm "
        .. "light breathes round you, as in Emerald 3DS. Caves that need FLASH keep their own dark "
        .. "circle instead. OFF leaves the veil out (the cave's cool light stays)." },
    -- e3ds13: Emerald 3DS's ENHANCED FLYING (settings.txt fly_enhanced, lib/Fly.lua)
    { key = Fly.KEY, type = "choice", label = "ENHANCED FLYING",
      choices = { { "OFF", "off" }, { "CLOUDS", "clouds" }, { "FULL", "full" } }, default = Fly.DEFAULT,   -- e3ds15: FULL
      description = "CLOUDS plays Emerald 3DS's Fly in 3D: the bird hangs on while the camera climbs "
        .. "high over the world towards where you are going, through the clouds, and comes down "
        .. "over the place you land. FULL adds the open sky above the clouds: you ride your "
        .. "POKeMON past the region's wild flyers (needs a HEARTGOLD or SOULSILVER import for "
        .. "their sprites; without one it plays as CLOUDS). OFF keeps the GBA's Fly." },   -- e3ds15
  })
  local seen, seenAt = nil, -1
  mod.options:status("bake", function()
    local s = BakeJob.state
    if s == "running" then return ("%d%%"):format(math.floor((BakeJob.progress or 0) * 100)) end
    if s == "failed" then return "FAILED" end
    if s == "need_rom" then return "NEEDS ROM" end
    -- the folder's state, asked at most once a second (the row redraws
    -- every frame the menu is open)
    local t = love.timer.getTime()
    if t - seenAt > 1 then seen, seenAt = BakeJob.dataState(), t end
    if seen == "dev" or seen == "fresh" or seen == "unstamped" or seen == "trees" then return "REBUILD" end   -- e3ds12
    return "BUILD"
  end)
end

if mod.events and mod.events.on then
  mod.events:on("mod.option_action", function(payload)
    if not (type(payload) == "table" and payload.mod == MOD_ID and payload.key == "bake") then return end
    if BakeJob.running() then return end
    -- no ROM yet: this press is the "choose your ROM" step
    if not BakeJob.findRom() then
      local ok, message = BakeJob.pickRom()
      if ok == true then
        bakeIfNeeded(true)
      elseif ok == false then
        BakeJob.needRom(message)
      end
      -- nil: a phone's picker is open; BakeJob.poll consumes the pick and
      -- the imports.ready below starts the bake
      return
    end
    bakeIfNeeded(true)
  end)
  -- the ROM arrived through the engine's import row (or the row was pressed
  -- with it already there): build if the data calls for it
  mod.events:on("imports.ready", function(payload)
    if not (type(payload) == "table" and payload.mod == MOD_ID) then return end
    bakeIfNeeded(BakeJob.state == "need_rom" or BakeJob.state == "failed")
  end)
  -- e3ds5: EVER GRANDE switched.  The stamp names the choice, so the folder
  -- is now stale (or fresh again, switched back): rebuild right away when
  -- there is something built to replace and a ROM to build from -- the old
  -- voxels keep drawing meanwhile and the corner box says why it is
  -- building.  A bake already running finishes first, then this one starts.
  mod.events:on("mod.options_changed", function(payload)
    if not (type(payload) == "table" and payload.mod == MOD_ID and payload.key == BakeJob.EVERGRANDE_KEY) then return end
    BakeJob.reason = BakeJob.everGrandeReason()
    if BakeJob.running() then BakeJob.rebakeAfter = true return end
    local s = BakeJob.dataState()
    if s == "stale" and BakeJob.findRom() then bakeIfNeeded(false) end
  end)
end
