-- Dramatic Shape Voxel Mod: a full 3D diorama overworld, shipped as a
-- rendering pipeline mod.
--
-- The engine's render_pipelines registry (src/mods/Schemas.lua) lets a mod
-- own part of the frame.  This mod registers two:
--
--   voxel      a drawWorld pipeline.  Instead of the flat tile blit, the
--              overworld's terrain is extruded into real geometry, walked
--              by a depth-buffered 3D camera, with characters as leaning
--              sprite slabs and a shadow map throwing real cast shadows
--              across whatever they land on.  Occlusion is the depth
--              buffer, not a y-sort: walk behind a building and the
--              building is simply in front.
--
--   tiltshift  a worldPresent pipeline -- the stage that post-processes
--              the finished world BEFORE the UI composites over it.  A
--              tilt-shift blur that sells the miniature-model look, on the
--              diorama only, leaving text boxes and menus crisp.
--
-- Everything a display mode needs beyond the two draw functions -- the
-- OFF/15/35/50 ladder, the options rows, the hotkeys, persistence in
-- save.options.pipelines, the free-roam gate, the mutual exclusion with
-- the engine's TILT mode -- is engine plumbing driven by the records
-- below.  This file declares; lib/ draws.
--
-- Voxel mode is presentational: it changes what the world LOOKS like and
-- nothing about what it IS.  TWO rungs are the deliberate exception. 1ST
-- (the camera in the player's own eyes) and 3RD (the same rig, boomed back
-- behind their shoulder) replace the grid WALK with a free,
-- camera-relative one while either is selected (lib/FreeMove.lua), because
-- a camera you can steer with a mouse demands feet that go where it looks.
-- Even there the game is untouched: the walk asks the engine's own
-- collision the same questions a grid step asks, keeps the player's
-- logical cell synced, and fires the engine's own landing pipeline per
-- cell crossed -- warps, encounters, ledges, gates and scripts all run
-- exactly as themselves. Step off the rung and the grid walk is back.

local mod = ...

-- ------- the mod namespace
--
-- lib/ modules require each other through V rather than package.path: a
-- mod directory is not on it, and may live inside a mounted .love archive
-- that plain require cannot reach.  Each module is loaded once, with V
-- passed in as its vararg (`local V = ...`).

local V = { mod = mod, path = mod.path }
-- Repeated round hulls (trees, above all) share immutable GPU meshes where the
-- driver can draw their offsets per instance. Other drivers keep the expanded
-- vertex path. Every generation places them as stamps of a shared template.
do
  local get=love and love.graphics and love.graphics.getSupported
  local ok,caps=false,nil
  if get then ok,caps=pcall(get) end
  V.sharedHulls=ok and caps and caps.instancing==true and love.graphics.drawInstanced~=nil
end
-- ...and the loader's record carries a handle back, so a TEST DRIVER can
-- reach the modules this mod actually loaded.
--
-- `modules` below is a local closed over by `V.require`, and a plain
-- `require("mods.DRAMATIC_SHAPE.lib.X")` cannot reach it -- a mod directory
-- is not on package.path, and the file's `local V = ...` would be handed a
-- module NAME rather than this namespace and raise on the first `V.require`.
-- That is not academic: `tests/drivers/g3_shots.lua` guarded its DAYTIME pin
-- in a pcall, the require raised inside it, and from the day the driver was
-- written until g3-mass-229 SHOT_DAY silently did nothing -- every QA
-- screenshot in NOTES.md was lit by the container's wall clock, and two
-- frames of identical geometry three hours apart differed by half the
-- brightness.  One field, read-only by convention, and a driver can pin the
-- light.
mod.V = V
-- ...and one global, because the record above is not always the one the
-- loader keeps in `loader.loaded` (it hands the entry chunk its own table),
-- so a driver walking the loader finds no namespace at all.  This is a test
-- seam and nothing in lib/ reads it.
_G.__DRAMATIC_SHAPE_V = V

local function chunkFor(rel)
  local source = mod:read(rel)
  if not source then
    error(("DRAMATIC_SHAPE: %s is missing -- reinstall the mod"):format(rel), 0)
  end
  local chunk, err = load(source, "@" .. mod.path .. "/" .. rel)
  if not chunk then
    error(("DRAMATIC_SHAPE: %s did not compile: %s"):format(rel, tostring(err)), 0)
  end
  return chunk
end

-- ---------------------------------------------------------------------------
-- COMPANION MODULES: present is a bonus, absent is not an error.
--
-- Other mods extend this one by SPLICING requires into its files -- a ceiling
-- for first person, flora, a painted backdrop, a sky layer, a jump. That is a
-- fine way to extend a mod right up until the companion goes away, and then it
-- is a disaster: `V.require` raised, `main.lua` never finished, and the whole
-- of DRAMATIC_SHAPE failed to load with
--
--     FAILED: DRAMATIC SHAPE: lib/Ceiling.lua is missing -- reinstall the mod
--
-- ...over a feature nobody asked for and that had uninstalled ITSELF. The
-- companion had spliced requires into main.lua, VoxelScene, ChunkMesher,
-- Structures and FirstPerson, then removed its own payloads and restored only
-- the files it had backups for -- leaving the splices behind, pointing at
-- files it had just deleted.
--
-- So a companion's module is OPTIONAL by name. Missing, or broken, and the
-- name resolves to an inert table whose every field is a no-op function: the
-- spliced `Ceiling.draw(state)` call sites keep working and draw nothing, and
-- this mod loads. Anything NOT on this list still raises, because a missing
-- lib/ of our own is a real packaging fault and must be loud.
--
-- This is compatibility in one direction only, deliberately. Nothing here
-- requires the companion, references it, or degrades without it.
local COMPANION = {
  Ceiling = true, Flora = true, Backdrop = true, SkyLayer = true, Jump = true,
}

local function inertModule()
  -- every field is a function that does nothing and answers nothing, so both
  -- `M.draw(x)` and `M.thing` are safe on a module that is not there
  return setmetatable({}, { __index = function() return function() end end })
end

local companionSaid = {}
local function companionMissing(name, why)
  if companionSaid[name] then return end
  companionSaid[name] = true
  pcall(function()
    require("src.core.Logger").info(
      "DRAMATIC_SHAPE: companion module %s is %s -- carrying on without it",
      name, why)
  end)
end

local modules = {}
function V.require(name)
  local hit = modules[name]
  if hit ~= nil then return hit end
  local rel = "lib/" .. name .. ".lua"
  if COMPANION[name] then
    local source = mod:read(rel)
    if not source then
      companionMissing(name, "absent")
      modules[name] = inertModule()
      return modules[name]
    end
    local chunk, err = load(source, "@" .. mod.path .. "/" .. rel)
    if not chunk then
      companionMissing(name, "not compilable: " .. tostring(err))
      modules[name] = inertModule()
      return modules[name]
    end
    local ok, value = pcall(chunk, V)
    if not (ok and value ~= nil) then
      companionMissing(name, "failed to load: " .. tostring(value))
      modules[name] = inertModule()
      return modules[name]
    end
    modules[name] = value
    return value
  end
  local value = chunkFor(rel)(V)
  modules[name] = value
  return value
end

-- The explicit form, for anything of ours that is genuinely optional: nil when
-- it is not there, never an error, never a stub.
function V.optional(name)
  local hit = modules[name]
  if hit ~= nil then return hit end
  local rel = "lib/" .. name .. ".lua"
  local source = mod:read(rel)
  if not source then return nil end
  local chunk = load(source, "@" .. mod.path .. "/" .. rel)
  if not chunk then return nil end
  local ok, value = pcall(chunk, V)
  if not (ok and value ~= nil) then return nil end
  modules[name] = value
  return value
end

local dataFiles = {}
-- THE ADVENTURE RED PACK.  A mod cannot read another mod's folder (mod:read stays
-- inside its own), so the installable `AdventureRed_DramaticShapes_Pack` hands its
-- profile files to this mod through `mod.exports.lib.registerProfile(files)`: a
-- table of `data/adventure_red/...lua` sources it read from its OWN folder.  Where a
-- pack has registered, V.profileRead answers from it; otherwise from this mod's own
-- data/adventure_red/ (the developer's local profile).  Lua sources only: nothing
-- else is accepted, so no pixels can arrive this way.
local profileFiles = nil
function V.profileRead(rel)
  if profileFiles then
    local hit = profileFiles[rel]
    if hit then return hit end
  end
  -- the tables the import makes from the player's own ROM
  -- (src/import/AdventureRed3D.lua)
  local name = rel:match("^data/adventure_red/(gen3_%w+)%.lua$")
    or rel:match("^data/adventure_red/(gen3_behaviour_classes)%.lua$")
  if name then
    local okM, tables = pcall(require, "src.import.AdventureRed3D")
    local okR, source = pcall(function() return okM and tables.read(name) end)
    if okR and source then return source end
  end
  return mod:read(rel)
end
function V.registerProfile(files, info)
  if type(files) ~= "table" then return false, "no files" end
  local accepted, n = {}, 0
  for rel, src in pairs(files) do
    if type(rel) == "string" and type(src) == "string"
       and rel:match("^data/adventure_red/[%w_/%.]+%.lua$") and not rel:find("..", 1, true) then
      accepted[rel] = src
      n = n + 1
    end
  end
  if n == 0 then return false, "no data/adventure_red/*.lua files" end
  profileFiles = accepted
  V.profileInfo = type(info) == "table" and info or {}
  -- anything already built from the local profile is stale
  for k in pairs(dataFiles) do dataFiles[k] = nil end
  do
    local okC, CM = pcall(V.require, "ChunkMesher")
    if okC and CM and CM.setCacheRulesTag then CM.setCacheRulesTag(V.arProfileTag()) end
  end
  local okS, SP = pcall(V.require, "AdventureRedSetPieces")
  if okS and type(SP) == "table" and SP.reset then SP.reset() end
  return true, n
end
-- Tables keyed by EMERALD's own identities -- map numbers, tileset ROM
-- addresses, metatile ids, map names.  Another Gen 3 cartridge shares the
-- key shapes and none of the meanings (FireRed's MAP_G05_N04 is Viridian's
-- Pokemon Center, Emerald's is Fallarbor's), so such a game reads its own
-- copy from data/<version>/ and, where it has none, reads NOTHING rather than
-- Emerald's answers.  gen3_shapes is keyed by metatile BEHAVIOUR, which the
-- importer normalises to Emerald's numbering, and is shared.
local EMERALD_KEYED = {
  gen3_maps = { version = 1, maps = {} },
  gen3_metatiles = { version = 1, roles = {} },
  gen3_terraces = { version = 1, maps = {} },
  gen3_palings = { version = 1 },
  -- Adventure Red's own behaviour -> class table (data/adventure_red/,
  -- generated from the patched ROM's raw bytes); no other game has one
  gen3_behaviour_classes = { version = 1, behaviour = {} },
  -- Adventure Red's set-piece patterns (lib/AdventureRedSetPieces); its
  -- models live beside it in data/adventure_red/models/
  setpieces = { version = 1, primaries = {} },
}
function V.data(name)
  local hit = dataFiles[name]
  if hit ~= nil then return hit end
  local okV, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okV and GameVersion.get and GameVersion.get() or nil
  -- Adventure Red is intentionally isolated from Emerald/FireRed mapping
  -- tables. Until its generated renderer profile exists, expose an explicit
  -- empty capability record rather than borrowing another cartridge's ids.
  if version == "adventure_red" and EMERALD_KEYED[name] then
    local rel = ("data/%s/%s.lua"):format(version, name)
    local value
    local packSrc = V.profileRead(rel)
    if packSrc then
      local chunk, err = load(packSrc, "@" .. rel)
      if not chunk then error(("DRAMATIC_SHAPE: %s did not compile: %s"):format(rel, tostring(err)), 0) end
      value = chunk(V)
    else
      local empty = EMERALD_KEYED[name]
      value = { version = empty.version,
        source = "Adventure Red content manifest; renderer mapping pending" }
      for key, item in pairs(empty) do
        if key ~= "version" then value[key] = item end
      end
    end
    dataFiles[name] = value
    return value
  end
  if EMERALD_KEYED[name] and version and version ~= "emerald"
     and okV and GameVersion.generation(version) == 3 then
    local rel = ("data/%s/%s.lua"):format(version, name)
    local value = mod:read(rel) and chunkFor(rel)(V) or EMERALD_KEYED[name]
    dataFiles[name] = value
    return value
  end
  local value = chunkFor("data/" .. name .. ".lua")(V)
  if name == "voxel_heights" and version == "polishedcrystal" then
    value = V.require("PolishedProfile").apply(value,
      chunkFor("data/polishedcrystal/voxel_indices.lua")(V),
      chunkFor("data/polishedcrystal/furniture.lua")(V))
  end
  dataFiles[name] = value
  return value
end

-- Stable identity access for future Adventure Red geometry adapters. The
-- content snapshot is supplied by the loader and is never an engine write
-- path; unresolved records remain explicit instead of falling back to a
-- different cartridge.
V.contentManifest = mod.contentManifest
function V.content(namespace, id)
  if type(mod.resolveContent) == "function" then
    return mod:resolveContent(namespace, id)
  end
  return nil, "content manifest resolver is unavailable"
end

-- ------- a previous load's engine wraps come off first
--
-- The launcher's live backdrop runs Game:load behind the menu, and Play runs
-- it again in the same process, so every game is this mod's SECOND load at
-- least. The engine's tables keep the last load's wraps; they are put back
-- here, before anything below installs this load's (lib/Rewrap.lua).
V.require("Rewrap").unwindAll()

-- Parse this large immutable classification table during mod startup. Its
-- first lazy read used to land in the first visible map's build slice.
if require("src.core.GameVersion").isGen3() then V.data("gen3_metatiles") end

-- ------- pipelines

local Perf = V.require("Perf")
-- The PERFORMANCE tier's ceilings. Required here as well as where it is
-- clamped so that a tree with a broken Tier.lua fails at LOAD, loudly, and
-- not on the first frame the player lowers the row.
local Tier = V.require("Tier")
local Voxel = V.require("VoxelState")
local Voxel3D = V.require("Voxel3D")
local VoxelScene = V.require("VoxelScene")
local NativeGen4 = V.require('NativeGen4')
local TiltShift = V.require("TiltShift")
local ChunkMesher = V.require("ChunkMesher")
-- ADVENTURE RED: the voxel mesh on disk depends on the profile (set-piece patterns and
-- models, tile tables), which neither the map body nor SHAPE_REV can see.  A changed
-- model left the cached mesh standing -- old models, boulders half drawn twice.  So
-- the cache key carries a hash of the profile's own text: editing a model, a pattern
-- or a table, or installing the pack, misses the cache by itself.
function V.arProfileTag()
  local h = 5381
  local function add(str)
    for i = 1, #str do h = (h * 33 + str:byte(i)) % 4294967291 end
  end
  local names = { "gen3_maps", "gen3_behaviour_classes", "gen3_metatiles", "gen3_palings",
                  "gen3_terraces", "setpieces", "models/tree.setpiece", "models/bush.setpiece",
                  "models/house.setpiece", "models/center.setpiece", "models/lab.setpiece",
                  "models/boulder.setpiece", "models/ledge_w.setpiece", "models/ledge_m.setpiece",
                  "models/ledge_e.setpiece", "models/mailbox.setpiece", "models/stairs.setpiece",
                  "models/plaque.setpiece", "edits" }
  for _, n in ipairs(names) do
    local src = V.profileRead(("data/adventure_red/%s.lua"):format(n))
    -- (without line endings: Git writes the same file as CRLF in one checkout and LF in another, and the ready-made files were refused)
    if src then add(n); add((src:gsub("\r", ""))) end
  end
  return ("ar-%x"):format(h)
end
if require('src.core.GameVersion').get() == 'adventure_red' then
  ChunkMesher.setCacheRulesTag(V.arProfileTag())
end
-- LEDGE TERRACES moves the ground, so every built mesh goes: the disk cache
-- already keys on it (VoxelDiskCache.shapeSignature), this drops the copies
-- in memory and the queue, and the world rebuilds around the player.
V.require("Structures").ledgeSetting.onChange = function()
  ChunkMesher.invalidate()
end
if require('src.core.GameVersion').get() == 'polishedcrystal' then
  ChunkMesher.setCacheRulesTag('emerald-clean-civic-roofs-v16')
end
-- Forward declaration: the prebake pass is set up far below (it needs the
-- options schema first) but the update hook that drives it is written above
-- that, and a closure cannot capture a local that does not exist yet.
local pumpPrebake
local VoxelGrid = V.require("VoxelGrid")
local WorldCurve = V.require("WorldCurve")
local OverworldBattle = V.require("OverworldBattle")
local BattleExit = V.require("BattleExit")
local DayNight = V.require("DayNight")
local DayTint = V.require("DayTint")
local Water = V.require("Water")
local AntiAlias = V.require("AntiAlias")
local FirstPerson = V.require("FirstPerson")
local FreeMove = V.require("FreeMove")
local CamControl = V.require("CamControl")
local VR = V.require("VR")
-- HORDE MODE: the konami code's minigame. Horde owns the state machine and
-- every hook; the other four are the gun, the crowd, the readout and the
-- chip-synthesized sounds it fires. See lib/Horde.lua for the whole design.
local Horde = V.require("Horde")
local HordeGun = V.require("HordeGun")
local HordeHud = V.require("HordeHud")
local HordeSfx = V.require("HordeSfx")

-- Forward declaration: the voxel pipeline's update hook (registered below)
-- calls this, and it is defined further down with the settings it drives.
-- Declared rather than left global -- a mod writing to _G would leak into
-- every other mod's namespace.
local applyFull

-- The last VOID FILL the terrain was meshed under; see the update hook.
-- The scene canvas's size, in FRAMEBUFFER PIXELS.
--
-- `ctx.width/height` are the window measured in LOVE UNITS
-- (love.graphics.getDimensions), but the engine composites a pipeline's
-- returned canvas with `draw(canvas, 0, 0, 0, 1/dpiX, 1/dpiY)` -- a scale
-- that only covers the window when the canvas is at PIXEL resolution.
-- Sizing it in units costs the DPI scale TWICE: the canvas is that much
-- smaller, then it is drawn that much smaller again, so the diorama lands
-- in the top-left corner at 1/dpi of the screen.  Desktop never sees it --
-- units and pixels are the same thing there -- but on Android the DPI scale
-- is the display density (2.625 on a 420dpi panel), and the world came out
-- a third of the size in each direction.
--
-- So ask for the pixel dimensions rather than trusting the ctx.  That is
-- the number a fixed engine would hand over, so this keeps working either
-- way instead of double-correcting.  It also squares the FX pass: ctx.scale
-- is ALREADY in pixels per world pixel (Zoom.scale over Renderer:fitScale,
-- which measures the drawable), so the closures ctx.drawFx runs were being
-- scaled for a canvas 2.6x bigger than the one they drew into.
-- voxfix3: ...and FITTED to the GPU's texture limit / the session's side cap
-- (Voxel3D.fitSize). The third return is the factor applied (1 untouched); the
-- FX overlay's display-pixel scale is multiplied by it, and the engine
-- stretches the smaller canvas to the window like any other.
local function sceneSize(ctx)
  local pw, ph = ctx.width, ctx.height
  if love.graphics and love.graphics.getPixelDimensions then
    local w, h = love.graphics.getPixelDimensions()
    if w and h and w > 0 and h > 0 then pw, ph = w, h end
  end
  return Voxel3D.fitSize(pw, ph)
end

local voidFill = { last = nil }
function voidFill.check()
  local TileRenderer = require("src.render.TileRenderer")
  local now = TileRenderer.voidFill
  if voidFill.last ~= nil and now ~= voidFill.last then
    ChunkMesher.invalidate()   -- no map id: every ring on every map is stale
  end
  voidFill.last = now
end

mod.content.render_pipelines:register("voxel", {
  label = "VOXEL",
  levels = Voxel.ANGLE_LABELS,
  -- 3 is the engine's TILT key, which this mode supersedes -- see the
  -- hotkey block near the bottom of this file for how it is claimed
  hotkey = "3",
  -- above tiltshift, so the two sort together in the options list with the
  -- mode first and its post-process under it
  priority = 20,

  -- Headless runs and drivers without a depth canvas or shader support
  -- answer false here, and the engine keeps the vanilla 2D path -- which
  -- is why no caller ever has to guard for a missing 3D pass.
  available = function()
    return Voxel3D.available()
  end,

  -- the engine hands over the live level; we ease the camera toward it.
  -- pump() advances queued mesh builds inside a few-millisecond budget,
  -- so entering voxel mode (and streaming neighbours while walking)
  -- costs frames nothing visible -- the old synchronous build froze the
  -- first frame for seconds. prefetch() runs here as well as in the
  -- draw, because update ticks even while a warp's Transition covers
  -- the screen: the destination's meshes start building the moment the
  -- map swaps behind the fade, and the fade-covered frames get a wider
  -- pump slice -- so stepping out of a door lands on terrain that is
  -- already there instead of a flat flash.
  update = function(dt, level)
    local game=require('src.core.Game')
    if NativeGen4.update(game and game.overworld,level) then
      NativeGen4.tick(dt)
      Voxel.update(dt,level)
      FirstPerson.update(dt)
      return
    end
    -- FULL is a preset, so it is applied ON THE PRESS rather than held every
    -- frame: it SETS the other rows and then leaves them alone. Holding them
    -- would make the zoom keys and the wheel dead while the mode was on, and
    -- would fight anyone who changed one deliberately.
    applyFull(level)
    Voxel.update(dt, level)
    -- the first-person head, on the same tick: its blend in and out of the
    -- orbit, the mouse capture lifecycle, and the frame's stick-rate look.
    -- Unconditional like Voxel.update, because the blend has to keep easing
    -- OUT after the rung is left
    FirstPerson.update(dt)
    -- the day/night clock, on the same always-running tick: Pipelines.update
    -- runs whatever the level, so time passes with the mode off, through
    -- battles and menus, and a CYCLE evening falls mid-fight exactly as it
    -- would mid-walk
    DayNight.update(dt)
    -- The overworld battle rides this hook rather than owning a pipeline of
    -- its own, because it owns no pass of the FRAME: it draws under a battle
    -- screen the engine composites, which is not a stage the registry has.
    -- What it needs is a tick that keeps running once the overworld stops
    -- being the top state, and this is one -- Game:update calls
    -- Pipelines.update unconditionally, so it survives the transition wipe
    -- and the whole battle. Ahead of the active() gate below, because a 3D
    -- battle does not require the free-roam mode to be switched on.
    OverworldBattle.update(dt)
    -- The horde, on the same always-running tick and for the same reason:
    -- it owns no pass of the frame, it is a MODE over the overworld, and
    -- it has to keep thinking while a warp's wipe covers the screen (the
    -- crowd follows the player through the door) and under the GAME OVER
    -- card, which is a pushed state that stops everything below it.
    Horde.update(dt)
    -- VOID FILL picks the block the border ring is made of, and in this
    -- mode that ring is BAKED INTO THE MESH rather than drawn each frame.
    -- So the option has to reach the cache or nothing happens on screen
    -- until the meshes are dropped for some other reason -- which reads
    -- exactly like the option doing nothing at all. Polled rather than
    -- hooked because the engine changes it from three places (the options
    -- row, applyOptions on load, TileRenderer.setVoidFill) and none of
    -- them announces it. Ahead of the active() gate, so switching it
    -- while voxel mode is OFF still invalidates what is cached.
    voidFill.check()
    -- The whole VR frame -- session lifecycle, xrWaitFrame's pacing, both
    -- eye renders, the layer submit -- rides this hook, because it is the
    -- one tick that runs through menus, dialogs and battles, which is
    -- what a headset needs the world (or at least the UI panel) to do.
    -- Ahead of the active() gate: with the mode off, the headset still
    -- shows the flat screen on the floating panel.
    VR.update(dt)
    if not Voxel.active() then return end
    local Game = require("src.core.Game")
    local ow = Game and Game.overworld
    local engineSheets = V.require("EngineSheets")
    if ow and ow.map and ow.camera then
      pcall(VoxelScene.prefetch, ow, true)
    end
    -- THE BUILD SLICE, MEASURED SEPARATELY FROM THE FRAME.
    --
    -- This is the whole of the mod's build cost as the player experiences
    -- it: a map's shape analysis plus its geometry, drained a slice at a
    -- time. It is worth its own span because it is felt as a HITCH and not
    -- as fps -- `max` on this label is the number that matters, and it is
    -- large: shape analysis and geometry consume the same cooperative
    -- budget. Coarse row passes check every row; shared tileset analysis
    -- finishes atomically before geometry can be preempted by another map.
    local tPump = Perf.now()
    -- Follow the engine's actual render cap. A 30 Hz handheld frame must
    -- not be mistaken for an overloaded 60 Hz frame on every update.
    local frameCap=require("src.core.FrameCap").current
    if frameCap and frameCap>0 then ChunkMesher.setFrameTarget(1/frameCap) end
    -- A battle/menu above the overworld still renders and accepts input.
    -- Only a fully opaque warp fade can safely borrow the covered slice.
    local top = Game and Game.stack and Game.stack:top()
    local Transition = require("src.render.Transition")
    local covered = V.require("BuildBudget").covered(top, Transition)
    -- Keep automatic neighbour work out of battles and interactive overlays.
    -- The current map can still finish if its battle terrain is not ready.
    ChunkMesher.pump(covered, top and top ~= ow and not covered)
    Perf.add("ChunkMesher.pump", tPump)
    if require("src.core.GameVersion").isGen3() and top == ow then
      local tSheets=Perf.now()
      engineSheets.pump(ow, Game.data, .001)
      Perf.add("EngineSheets.pump",tSheets)
    end
    pumpPrebake()
  end,

  drawWorld = function(ctx)
    if NativeGen4.drawWorld(ctx.state) then return nil end
    local tFrame = Perf.now()
    -- the palette closure, stashed for the VR frame: it renders from the
    -- update hook, where no ctx exists to carry one
    VR.paletteFor = ctx.paletteFor
    -- With a headset running, the window's world pass becomes the MIRROR
    -- -- the left eye, fitted to the window -- rather than a third full
    -- render of the scene. Everything else about the frame (the UI the
    -- engine composites over this) is unchanged, which is exactly what
    -- the headset's floating panel photographs.
    if VR.active() then
      local sw, sh = sceneSize(ctx)
      local m = VR.mirror(sw, sh)
      if m then return m end
    end
    -- Terrain and characters are geometry; the field FX stay ordinary 2D
    -- draws composited on top, anchored through the same camera the 3D
    -- pass used (ctx.drawFx below).  The scene renders at the window's
    -- PIXEL resolution (see sceneSize) so the 3D pass is crisp rather than
    -- a magnified low-res image, while the FX closures keep drawing in
    -- world-pixel units.
    local sw, sh, fit = sceneSize(ctx)   -- voxfix3: fit = GPU-limit factor (1 normally)
    -- With AA on, the whole pass runs into a canvas BIGGER than the window
    -- and is folded back down at the end (see AntiAlias).  Nothing between
    -- these two lines knows: every pass in the frame measures itself in the
    -- canvas it was handed, so the sky's dither, the water's march and the
    -- camera itself all come out the same picture at a higher sample rate.
    local rw, rh = AntiAlias.expand(sw, sh)
    local drawStarted=love.timer.getTime()
    local canvas = VoxelScene.render(ctx.state, rw, rh,
                                     ctx.vw, ctx.vh, ctx.paletteFor)
    ChunkMesher.observeDraw(love.timer.getTime()-drawStarted)
    if not canvas then return nil end   -- fall back to the 2D path
    if Voxel3D.beginOverlay() then
      -- the FX closures are ordinary 2D draws sized in DISPLAY pixels, and
      -- they are drawing into the supersampled canvas alongside everything
      -- else -- so the scale goes up with it, or the "!" bubble lands the
      -- right place at half the size.  project() already answers in canvas
      -- pixels, so only the scale needs saying.
      -- ...at the floor the camera is centred on, not at the world
      -- datum.  The FX these closures draw belong to the player and to
      -- what is under their feet -- the "!" bubble, a grass rustle, a
      -- puff of sand -- so on a terrace they anchor to the terrace.
      -- Projecting them at zero left them sunk into the deck the player
      -- was standing on, by exactly the height of the climb.
      ctx.drawFx(function(wx, wy)
                   return Voxel3D.project(wx, Voxel3D.groundY or 0, wy)
                 end,
                 ctx.scale * AntiAlias.factor() * (fit or 1))   -- voxfix3
      -- the horde's readout rides the same overlay, over the FX: health,
      -- ammunition, the crosshair and the banners, sized in the same
      -- supersampled canvas pixels everything else here is drawn in. A
      -- headset never reaches this line (drawWorld returns the mirror
      -- above) -- lib/VR draws the same HUD onto each eye instead.
      HordeHud.drawFlat(rw, rh, ctx.scale * AntiAlias.factor() * (fit or 1))   -- voxfix3
      Voxel3D.endOverlay()
    end
    -- and back to the window's own size, which is what the engine composites
    -- one canvas pixel to one display pixel.  A pass-through when AA is off.
    local out = AntiAlias.resolve(canvas, sw, sh, "world")
    -- THE FRAME SEAM.  Perf.frame stamps one whole-frame time per RENDERED
    -- frame and this is the only place in the mod that is reached exactly
    -- once per rendered world frame -- Pipelines calls drawWorld from
    -- love.draw, and a scripted run that steps the game ten times per
    -- render still passes here once. Every one of these three calls is a
    -- boolean test away from doing nothing while DS_PERF is unset, which
    -- is every player's session.
    Perf.add("voxel.drawWorld", tFrame)
    Perf.frame()
    Perf.drawStats()
    return out
  end,

  invalidate = function()
    Voxel3D.invalidate()
    OverworldBattle.invalidate()
    AntiAlias.invalidate()
    ChunkMesher.invalidate()   -- no map id = every cached mesh
    VR.invalidate()            -- the mirror, and FBO ids of dead canvases
  end,
})

mod.content.render_pipelines:register("tiltshift", {
  label = "T-SHIFT",
  levels = TiltShift.LABELS,
  -- 6 is free: no engine branch claims it, so this one alone reaches the
  -- registry by the documented route
  hotkey = "6",
  priority = 10,

  update = function(dt, level)
    TiltShift.update(dt, level)
  end,

  -- worldPresent, not present: the blur belongs on the diorama, not on the
  -- dialog box in front of it.  A pass-through when the level is 0 or the
  -- shader is unavailable, so the frame is untouched in every other case.
  worldPresent = function(canvas)
    return TiltShift.apply(canvas)
  end,

  invalidate = function()
    TiltShift.invalidate()
  end,
})

-- ------- this mod's own settings
--
-- Neither of these is a pipeline: they own no pass of the frame, they
-- PARAMETERISE the voxel one, so they have nothing to put in drawWorld or
-- present and the registry would rightly reject them.  Plain mod settings
-- instead -- see ModSetting for where they persist and how the two rows
-- each ends up on stay in step.

-- ------- the FULL preset
--
-- Everything the mode wants switched to at once. Applied when the VOXEL row
-- ARRIVES at FULL and not again, so the player can still move the camera or
-- the zoom afterwards -- it is a starting point, not a lock.
--
-- Leaving FULL deliberately does NOT undo any of it. A preset that reverted
-- would throw away whatever the player had changed since, and "put it back
-- how it was" is not a thing this can know.
local fullWas = nil

applyFull = function(level)
  local isFull = Voxel.isFull(level)
  local was = fullWas
  fullWas = isFull
  if not isFull or was == true or was == nil then return end

  local Game = require("src.core.Game")
  local Pipelines = require("src.render.Pipelines")
  local Zoom = require("src.render.Zoom")
  local opts = Game.save and Game.save.options
  if not opts then return end

  -- the miniature blur at its strongest: FULL is the diorama look, and the
  -- tilt-shift is most of what makes it read as a model
  Pipelines.setLevel("tiltshift", Pipelines.maxLevel("tiltshift"))
  Pipelines.syncOptions(opts)
  -- the horizon flat. The curve bends the world away from a walking player,
  -- which fights a fixed diorama framing
  WorldCurve.setting:setIndex(1, Game)
  -- and the water reflecting everything it can: FULL is the diorama at its
  -- most photographed, and a lake with the sky and the shoreline in it is
  -- most of what makes the model read as being outdoors
  Water.setting:setIndex(1, Game)
  -- and the cast standing in it, for the reason the line above is here at
  -- all. FULL takes both rows OFF the OPTIONS menu (they parameterise the
  -- look, which is what the preset owns), and a row that is off the menu and
  -- NOT set by the preset that removed it is a value the player can no
  -- longer reach -- which is the trap TILT and GBC FX are pinned to avoid.
  -- Index 1 is ON, which is what this mode has drawn since the reflection
  -- pass existed.
  Water.castSetting:setIndex(1, Game)
  -- and the view fitted to the window
  opts.zoom = 0
  Zoom.applyOptions(opts)
  -- battles on the map too: FULL means the whole mode, and a fight is where
  -- half of it is spent. Set and then LET GO of -- unlike the rows above, both
  -- battle rows stay on the menu under FULL (see the rows hook), so this is
  -- where the preset puts them and not where they are held.
  OverworldBattle.setting:setIndex(1, Game)
  -- with both mons out there on it: BACK SPRITES keeps the player's own on the
  -- menu, which is the one part of the old screen FULL is least about. Set the
  -- same way, and changed back on the same row a keypress later.
  OverworldBattle.backSetting:setIndex(1, Game)
  -- and the battle screen the staged fight is composed for. WIDE re-lays that
  -- screen out on a 304x144 surface, which moves every anchor the arena camera
  -- is solved against (OverworldBattle.forceOG); FULL has just switched staged
  -- fights on, so the layout follows them.
  OverworldBattle.forceOG(Game)
  -- and the sky on the clock on the wall: FULL sets DAYTIME to SYNC. Set and
  -- then LET GO of, like the battle rows above -- the row stays on the menu
  -- under FULL, because holding it there left a player who booted after dark
  -- with no way to ask for daylight.
  DayNight.forceSync(Game)
  if Game.writeOptions then pcall(Game.writeOptions, Game) end
end

-- Whether a fight can be staged on the map, as far as the OPTIONS menu is
-- concerned: the 3D-BTL row, and nothing else.
--
-- It used to answer yes under FULL as well, on the grounds that FULL owned
-- that row and switched it on. FULL no longer owns it -- the row stays on the
-- menu under FULL and can be switched off there (see the rows hook) -- so that
-- clause would now claim staged battles for a preset the player had just
-- turned them off inside, pinning BATTLE LAYOUT to OG for a fight that is
-- never staged. The row is the only thing that decides, which is what every
-- other reader of this setting already believed: OverworldBattle.begin and
-- wantsFront both gate on enabled() alone.
--
-- Deliberately NOT gated on Voxel3D.available(): the engine offers a
-- pipeline's row whether or not the hardware can run it (Pipelines.rows), so
-- this mode's rows say ON on a machine without a depth buffer too, and a menu
-- that claims 3D battles are on must not also offer the layout they cannot be
-- drawn in.
local function stagedBattles()
  return OverworldBattle.enabled()
end

local SETTINGS = {
  { VoxelGrid.setting, "One-pixel wireframe along every voxel edge." },
  -- Geometry, not look: the FULL preset does not own it, so `full = true`
  -- keeps it on the menu there too.  A change drops every built mesh (see
  -- rebuildForLedges below) because the ground itself moves.
  { V.require("Structures").ledgeSetting,
    "Gen 3 hop-down ledges raise the ground behind them into terraces. OFF "
    .. "keeps the map's own ground level and gives each ledge a low lip.",
    when = function()
      local ok, GV = pcall(require, "src.core.GameVersion")
      return ok and GV.generation and GV.generation(GV.get()) == 3
    end,
    full = true },
  { WorldCurve.setting,
    "Bend the world down over the horizon, Animal Crossing style." },
  { Water.setting,
    "Reflections on water. FULL adds screen-space reflections of the "
    .. "shoreline, the trees and the buildings behind it; SKY is the sky, "
    .. "the sun and the moon alone, which is most of the look for a "
    .. "fraction of the cost." },
  -- Directly under WATER, because it is the second half of the same
  -- question and the grouped block keeps them together on the menu.
  --
  -- `when` gates it on there being a MIRROR for the cast to be in at all.
  -- Below FULL the water shader's `rays` is 0 and it never samples the
  -- reflection copy, so an ON here would decide precisely nothing -- and a
  -- row that no longer decides anything is worse than no row, which is the
  -- same call BACK SPRITES makes against a staged fight two entries down.
  -- It is Water.level() rather than the stored value on purpose: the
  -- PERFORMANCE tier's ceiling is what actually decides whether the march
  -- runs, so a player on BALANCED -- where the ceiling holds WATER at SKY
  -- whatever the row says -- correctly does not see this row either.
  --
  -- NOT marked `full`: this parameterises the LOOK of the diorama, exactly
  -- like WATER, V-GRID and V-CURVE, so the FULL preset owns it and takes it
  -- off the OPTIONS menu on the same reasoning it takes those three. The
  -- mod manager's own page carries it either way.
  { Water.castSetting,
    "Show people in the water: NPCs, Pokemon and your own character "
    .. "reflected in the surface they are standing beside, along with the "
    .. "shoreline behind them. This is the only part of the reflection "
    .. "that costs DRAW CALLS rather than fill rate -- every character on "
    .. "screen is drawn a second time, into the picture the water reflects "
    .. "-- so it is the one to turn off on a busy map if the water is "
    .. "costing you frames and you want to keep the shoreline. Needs WATER "
    .. "on FULL; there is no reflection to be in below that.",
    when = function() return Water.level() >= 2 end },
  -- ...and the third half of the same question, under both of them.
  --
  -- `when` gates it the same way WATER SPRITES is gated and for the same
  -- reason: below FULL the shader never reads the mirror, so the row would
  -- decide nothing.
  --
  -- NOT set by the FULL preset, and that is the one place this row parts
  -- company with WATER and WATER SPRITES. FULL pins the rows that describe
  -- the diorama's LOOK, and this is a look the mode has never had at a price
  -- nothing else in the mode charges -- the whole scene drawn a second time.
  -- A preset that quietly switched it on would be the frame halving itself
  -- on a machine whose owner asked for "the diorama", which is the opposite
  -- of what a preset is for. So it stays where the player left it, and
  -- because FULL does not pin it, FULL must not take it off the menu either:
  -- it is marked `full` for exactly that reason -- a row the preset does not
  -- set and does remove is a value the player can no longer reach, which is
  -- the trap TILT and GBC FX are pinned to avoid.
  { Water.planarSetting,
    "Reflect people and scenery that the surface reflection cannot reach: "
    .. "the world is drawn a second time, upside down under the water, so "
    .. "characters standing BESIDE a lake appear in it and so does anything "
    .. "just off the top of the screen. This is the most expensive row in "
    .. "the mode -- it is the whole scene again, not an effect over it -- "
    .. "so it is OFF unless you ask for it. Needs WATER on FULL.",
    full = true,
    when = function() return Water.level() >= 2 end },
  -- `full` marks a row FULL does not take away. FULL owns the diorama's own
  -- knobs; what a battle is drawn over, and how it is framed, are not that.
  -- Off the OPTIONS menu while VR is on: the headset REQUIRES staged
  -- battles (OverworldBattle.enabled answers true regardless of this row)
  -- and forbids back sprites (backPinned answers false), so both rows
  -- decide nothing there and a dead switch on the menu reads as broken.
  { OverworldBattle.setting,
    "Fight on the map: the battle draws over the nearest clear ground, "
    .. "shot over the shoulder with a slow parallax drift.",
    when = function() return not VR.enabled() end, full = true },
  -- Only offered while a fight can actually be staged on the map: with 3D-BTL
  -- off the engine draws the classic screen, which is this row's ON already,
  -- and a row that no longer decides anything is worse than no row.
  { OverworldBattle.backSetting,
    "Keep your own Pokemon on the battle menu, seen from behind in its "
    .. "original slot, instead of standing it on the map facing the foe. "
    .. "The foe is still out there on its own tile.",
    when = function() return stagedBattles() and not VR.enabled() end,
    full = true },
  -- Marked `full` on the battle rows' reasoning, and then some. FULL SETS this
  -- to SYNC on arrival (applyFull) because the diorama's sky should follow the
  -- clock on the wall; it used to HOLD it there and take the row away, which
  -- meant a player who started the game after dark had the whole world
  -- multiplied by DayNight.TINTS.night with no row anywhere to say otherwise.
  -- A preset that hides the one row deciding whether you can see is a lock,
  -- not a preset.
  { DayNight.setting,
    "What time it is outdoors: pin the sky to DAY, NIGHT, DUSK or DAWN, "
    .. "let CYCLE run it -- ten minutes of sun, ten of moon, with the "
    .. "shadows, the sky and the light following -- or SYNC it to the "
    .. "clock on the wall, so Kanto's evening falls when yours does.",
    full = true },
  -- Marked `full` for the opposite reason the battle rows are: this is not a
  -- knob on the look at all, it is what the look COSTS. FULL is a preset for
  -- the diorama, not a licence to spend four times the fill rate on the
  -- machine it happens to be running on, so it neither sets this nor takes
  -- the row away -- the player decides what their hardware can carry, from
  -- inside FULL like anywhere else.
  { AntiAlias.setting,
    "Smooth the stair-stepped edges of the 3D world -- roof ridges, ledge "
    .. "lips, a tree against the sky -- by rendering the diorama larger than "
    .. "the window and folding it back down. Every edge in the picture "
    .. "softens with them, the tileset's own texels included, so the diorama "
    .. "reads smoother rather than sharper. 2X costs half again as many "
    .. "pixels in each direction and 4X twice, which makes this the most "
    .. "expensive row in the mod.",
    full = true },
  -- `full` for the same reason as AA: not a knob on the look, a question
  -- about the hardware on the desk.
  { VR.setting,
    "PCVR through OpenXR (SteamVR, Oculus, WMR). The diorama becomes a "
    .. "tabletop model your head moves around; the 1ST rung stands you "
    .. "inside the world at life size, looking where the headset looks. "
    .. "Menus and dialogs float on a panel. Needs a Windows OpenXR runtime "
    .. "and the mod running from a real folder; without them the row stays "
    .. "and the game stays flat, with the reason on the console.",
    -- on Windows the row stays even when a runtime is missing (the console
    -- says why); off Windows -- mobile above all -- there is no VR to have
    -- and the row does not exist
    when = function() return VR.supported() end, full = true },
  -- Under the VR row and only while it is ON: a comfort setting for a
  -- device that is not plugged in decides nothing, and this one is read
  -- exclusively by the headset's right stick.
  { VR.smoothTurn,
    "Turn smoothly with the right stick instead of snapping 45 degrees a "
    .. "flick. OFF by default, and deliberately: a software turn moves the "
    .. "world past a head that did not move, which is the most reliable way "
    .. "to make somebody ill in a headset. Turn it on if you have your sea "
    .. "legs and want the continuity.",
    when = function() return VR.enabled() end, full = true },
}

local schema = {}
for _, entry in ipairs(SETTINGS) do
  -- the VR rows are absent from the mod manager's page too where the
  -- platform cannot do VR at all -- the OPTIONS menu's `when` gates are
  -- situational (a row hidden for now), this one is existential
  local vrOnly = entry[1] == VR.setting or entry[1] == VR.smoothTurn
  if not vrOnly or VR.supported() then
    schema[#schema + 1] = entry[1]:schema(entry[2])
  end
end
-- ------- the persistent voxel cache, and the pass that fills it
--
-- These two rows are written out longhand rather than through ModSetting: the
-- first is a plain engine toggle the cache module reads for itself, and the
-- second is an `action` -- a row that stores nothing and exists to be pressed.
schema[#schema + 1] = {
  key = "voxelDiskCache",
  type = "toggle",
  label = "VOXEL DISK CACHE",
  default = true,
  description = "Keep terrain meshes on disk between sessions, so a map you "
    .. "have already visited appears the moment you walk into it instead of "
    .. "being rebuilt from scratch. The cache key covers the map, its "
    .. "tileset, the editor's per-tile voxel pins and the ceiling mod's live "
    .. "settings, so anything that changes what the world SHOULD look like "
    .. "rebuilds it rather than serving the old shape. OFF meshes everything "
    .. "fresh every session.",
}
schema[#schema + 1] = {
  key = "prebakeVoxels",
  type = "action",
  label = "PREBAKE VOXELS",
  action = "START",
  description = "Build every map's terrain into the cache now, a few "
    .. "milliseconds a frame, so no area has to be meshed while you are "
    .. "walking into it. It runs in the background while you play and counts "
    .. "up on this row; press again to cancel. Needs VOXEL DISK CACHE ON. "
    .. "Editing a map, re-pinning a tile's voxel shape or changing the "
    .. "ceiling mod's settings invalidates what was baked, so run it again "
    .. "after a session in the map editor.",
}

schema[#schema + 1] = {
  key = "voxelGpuMeshing", type = "toggle", label = "GPU MESH GENERATION",
  default = true,
  description = "Use LÖVE 12 compute shaders to expand terrain quads on the GPU. "
    .. "Unsupported runtimes or drivers automatically use the CPU. Turn this "
    .. "off to use the CPU for new meshes; existing meshes and disk caches remain valid.",
}

mod.options:define(schema)
V.gpuMeshing = mod.options:get("voxelGpuMeshing") ~= false
-- voxfix1: every log.txt names the chip LOVE runs on (an Optimus laptop may
-- pick its Intel iGPU or its NVIDIA card) and what the voxel path can use
pcall(function() V.require("GpuReport").describe() end)
-- Compile/validate the first compute dispatch while the mod is loading,
-- rather than charging the driver's pipeline warm-up to a walking frame.
if love.graphics.newComputeShader then
  local ok,why=V.require("GpuMesher").probe()
  mod.log:info("voxel mesh generation: %s",ok and "GPU compute" or ("CPU ("..tostring(why)..")"))
end

-- ------- prebake
--
-- The whole feature is a queue of map ids drained a slice at a time. It never
-- competes with the live mesher (it only advances on a frame with nothing
-- queued to draw) and it builds nothing on the GPU, so running it over two
-- hundred maps costs disk and CPU rather than VRAM.
local Prebake = nil
do
  local okPre, preMod = pcall(V.require, "VoxelPrebake")
  Prebake = (okPre and type(preMod) == "table" and preMod) or nil
  if not okPre then
    print("[warn] DRAMATIC_SHAPE voxel prebake unavailable: " .. tostring(preMod))
  end
end

-- A one-off message from the last press, shown until a real figure replaces it.
local prebakeMessage = nil

-- Every map the game knows about, in a stable order so two runs bake the same
-- world in the same sequence.
local function allMapIds()
  local okGame, Game = pcall(require, "src.core.Game")
  local maps = okGame and Game and Game.data and Game.data.maps
  if type(maps) ~= "table" then return {} end
  local ids = {}
  for id, def in pairs(maps) do
    if type(def) == "table" then ids[#ids + 1] = id end
  end
  table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
  return ids
end

-- A THROWAWAY Map per id, never the engine's resident one: MapLoader attaches
-- a TileRenderer and keeps what it builds, which is right for the handful of
-- maps around the player and ruinous across all of them. Geometry reads the
-- def, the tileset and the tile pins and nothing else -- no pass in
-- runGeometry touches map.renderer -- so a bare Map is the same input the
-- real build sees, and the collector takes it back once its mesh is on disk.
-- A map that IS already resident is reused as is: that is the very object the
-- live build would mesh.
local function bakeMapFor(id)
  local okGame, Game = pcall(require, "src.core.Game")
  local okMap, Map = pcall(require, "src.world.Map")
  if not (okGame and okMap and Game and Game.data) then
    return nil, "engine map data unavailable"
  end
  local okLoader, MapLoader = pcall(require, "src.world.MapLoader")
  if not okLoader then MapLoader = nil end
  if MapLoader and type(MapLoader.cached) == "function" then
    local okHit, hit = pcall(MapLoader.cached, id)
    if okHit and type(hit) == "table" then return hit end
  end
  local def = Game.data.maps and Game.data.maps[id]
  if not def then return nil, "no map def" end
  -- The engine's own tileset fallback chain, so a map whose tileset is only
  -- reachable through it bakes under the tileset the game will actually load.
  local ts
  if MapLoader and type(MapLoader.tilesetFor) == "function" then
    ts = MapLoader.tilesetFor(Game.data, def)
  else
    ts = Game.data.tilesets and Game.data.tilesets[def.tileset]
  end
  if not ts then return nil, "no tileset for " .. tostring(def.tileset) end
  local built, mapOrErr = pcall(Map.new, def, ts)
  if not built or type(mapOrErr) ~= "table" then
    return nil, "Map.new failed: " .. tostring(mapOrErr)
  end
  return mapOrErr
end

-- THE DOOR STAYS SHUT UNTIL THE ROOM IS BUILT.  A map without its mesh is drawn by the flat 2D path, so every arrival used
-- to open on a flat picture that snapped into relief a moment (on a big route, several seconds) later.  The warp's black
-- now lasts until the terrain is there, and while it does the mesher has the whole frame.  HOLD_CAP is wall clock: a map
-- that cannot be built must still be let in.
local HOLD_CAP = 12
do
  local Transition = require("src.render.Transition")
  local since, sinceMap
  Transition.builds = ChunkMesher.pending   -- how many maps are still being built (for test drivers)
  Transition.hold = function(game)
    local ow = game and game.overworld
    if not (ow and ow.map and Voxel.active()) then return false end
    if ow.map.def and ow.map.def.generation == 4 then return false end
    if not ChunkMesher.awaiting(ow.map) then since = nil return false end
    local now = love.timer.getTime()
    if not since or sinceMap ~= ow.map.id then since, sinceMap = now, ow.map.id end
    if now - since < HOLD_CAP then return true end
    since = nil
    return false
  end
end

local function prebakeStatusText()
  if not Prebake then return prebakeMessage end
  local okP, p = pcall(Prebake.progress)
  if not (okP and type(p) == "table") then return prebakeMessage end
  if p.running then
    prebakeMessage = nil
    return string.format("%d/%d", p.done or 0, p.total or 0)
  end
  if prebakeMessage then return prebakeMessage end
  if (p.total or 0) > 0 then
    if (p.failed or 0) > 0 then
      return string.format("DONE %d/%d (%d FAILED)", p.done or 0, p.total or 0,
                           p.failed or 0)
    end
    return string.format("DONE %d/%d", p.done or 0, p.total or 0)
  end
  return nil
end

mod.events:on("mod.option_action", function(ev)
  if not (type(ev) == "table" and ev.mod == mod.id
          and ev.key == "prebakeVoxels") then return end
  if not Prebake then
    prebakeMessage = "UNAVAILABLE"
    return
  end
  if Prebake.running() then
    Prebake.cancel()
    prebakeMessage = "CANCELLED"
    return
  end
  local status = type(ChunkMesher.cacheStatus) == "function"
    and ChunkMesher.cacheStatus() or nil
  if not (status and status.enabled) then
    prebakeMessage = "CACHE OFF"
    return
  end
  local ids = allMapIds()
  if #ids == 0 then
    prebakeMessage = "NO MAPS"
    return
  end
  local started, why = Prebake.begin(ids, bakeMapFor)
  prebakeMessage = started and nil or tostring(why or "UNAVAILABLE"):upper()
end)

-- The manager calls this as it redraws the row, so the count moves while the
-- settings screen is open and the world behind it is not ticking.
pcall(function()
  mod.options:status("prebakeVoxels", function()
    return prebakeStatusText() or "START"
  end)
end)

-- Advance the pass, after the live mesher has had its slice and only when it
-- has nothing left queued.
function pumpPrebake()
  if not (Prebake and Prebake.running()) then return end
  if type(ChunkMesher.pending) == "function" and ChunkMesher.pending() > 0 then
    return
  end
  local spent = (type(ChunkMesher.lastSlice) == "function")
    and ChunkMesher.lastSlice() or 0
  local dt = (love and love.timer and love.timer.getDelta
              and love.timer.getDelta()) or (1 / 60)
  local headroom = (1 / 60) - math.max(0, dt - spent)
  if headroom <= 0 then headroom = 0.0015 end
  pcall(Prebake.pump, math.min(0.006, headroom * 0.5))
end

-- ------- this mod's hotkeys
--
--   3  VOXEL    cycle the camera ladder      (was 6; skips FULL)
--   5  V-GRID   toggle the wireframe         (new)
--   6  T-SHIFT  cycle the blur ladder        (was 9)
--   7  V-CURVE  cycle the horizon bend       (new)
--   8  3D-BTL   toggle overworld battles     (new)
--   9  WATER    cycle the water reflections  (new; 9 was T-SHIFT's old key)
--
-- Only 6 arrives by the documented route. Game:keypressed answers the
-- engine's own display keys FIRST and returns -- 2 COLORS, 3 TILT, 4 ZOOM,
-- 5 GBC FX -- and only then offers the key to Pipelines.hotkey, expressly
-- so "a pipeline can never shadow one" (Schemas, render_pipelines.hotkey).
-- 3 and 5 are two of those, and 7 and 8 belong to plain mod settings that
-- own no pass and so have no registry to claim a key from at all.
--
-- So this wraps Game:keypressed. It is the invasive option and it is the
-- only one: polling the keyboard in update() would fire alongside the
-- engine's handler rather than instead of it, so 3 would cycle this mode
-- AND the engine's TILT on the same press.
--
-- Consequences worth being explicit about: while this mod is enabled, TILT
-- (3) and GBC FX (5) are unreachable by key -- and unreachable on the OPTIONS
-- menu too, where both rows are taken away and both values held at zero (see
-- pinEngineFx). Nothing is being hidden that still does something: TILT is the
-- flat fake of what this mode does for real, the registry already forces it
-- off whenever a world pipeline takes the pass, and GBC FX is a full-screen
-- present pass over the top of the diorama. Uninstalling puts both back.
--
-- Everything the engine does around a pipeline hotkey has to happen here
-- too, so the work is DELEGATED rather than reimplemented: Pipelines.hotkey
-- applies its own gate and ladder, and the three lines after it are the
-- engine's own (syncOptions, the tilt exclusion, writeOptions).

local HOTKEYS = {
  ["3"] = "pipeline",           -- voxel, by its declared hotkey
  ["6"] = "pipeline",           -- tiltshift, likewise
  ["5"] = VoxelGrid.setting,
  ["7"] = WorldCurve.setting,
  ["8"] = OverworldBattle.setting,
  ["9"] = Water.setting,
}

-- One step of the VOXEL angle ladder: everything a "3" press does, named
-- so the pad's B+SELECT combo (below) can make exactly the same step. The
-- gate is the registry's own; the tilt/GBC FX clearing is the engine work
-- the key has always delegated (see the wrap below for why).
local function cycleVoxel(game)
  local Pipelines = require("src.render.Pipelines")
  -- HORDE MODE holds the rung at 1ST for as long as it runs. Refused HERE
  -- rather than at each caller because this one function IS every way a
  -- player can step the ladder: the "3" key, the pad's B+SELECT, and the VR
  -- left-stick click all come through it.
  if Horde.viewLocked() then return false end
  local top = game.stack and game.stack:top()
  if not Pipelines.canToggle("voxel", top, game.overworld) then return false end
  Pipelines.setLevel("voxel", Voxel.nextHotkeyLevel(Pipelines.level("voxel")))
  Pipelines.syncOptions(game.save.options)
  -- 3 is the key that used to turn TILT on and sits next to the one that
  -- used to turn GBC FX on, and this mod has taken both away. A player who
  -- left either running before enabling the mod would otherwise have no
  -- way back to off, and both fight the diorama -- so the VOXEL step
  -- clears them on EVERY press, not just the press that switches on.
  game.save.options.tilt = 0
  game.save.options.gbcfx = 0
  require("src.render.GBCFX").setLevel(0)
  require("src.render.Tilt").setLevel(game.save.options.tilt or 0)
  game:writeOptions()
  return true
end

-- The VR stick click makes this same step (VR.stepView): the function is
-- a local of this file, so the handoff is explicit rather than a
-- reimplementation drifting out of date in lib/VR.lua.
VR.cycleVoxel = cycleVoxel

-- (Rewrap: unguarded, this stacked one more layer per load -- each older
-- one still cycling its own dead copy of the rungs; see lib/Rewrap.lua)
V.require("Rewrap").install({ { require("src.core.Game"),
  "dramaticShapeKeysHook", { "keypressed" } } }, function()
  local Game = require("src.core.Game")
  local Pipelines = require("src.render.Pipelines")
  local inner = Game.keypressed

  function Game:keypressed(key)
    -- HORDE MODE owns the keyboard's spare keys while it runs: R reloads,
    -- and the mode keys are swallowed rather than left to change the rung
    -- or the post-processing out from under a locked camera.
    if Horde.active then
      if key == "r" then
        HordeGun.reload()
        return
      end
      if HOTKEYS[key] then return end
    end
    local claim = HOTKEYS[key]
    local top = self.stack and self.stack:top()
    -- Q and E work whichever camera is in front of the player -- the
    -- battle's lens, the third-person boom, or the engine's own survey
    -- zoom on an orbit rung. CamControl answers which, and answers "none"
    -- for 1ST and for every screen with no camera of ours behind it, in
    -- which case the key falls through untouched. Ahead of the hotkey
    -- table because unlike those it is NOT free-roam only: a staged battle
    -- is exactly where the zoom is most wanted.
    if (key == "q" or key == "e")
       and not (top and top.onKeyPressed) then
      if CamControl.zoomBy(key == "q" and 1 or -1) then return end
    end
    -- A screen with its own key handler gets the key first, exactly as the
    -- engine's first branch does: typing a nickname must not toggle a
    -- render mode. Only free-roam presses are ours to take.
    if claim and not (top and top.onKeyPressed) then
      if claim == "pipeline" then
        -- 3 walks the ANGLE rungs and steps over FULL (Voxel.HOTKEY_ORDER),
        -- so the registry's plain "advance one and wrap" is not what it
        -- wants; 6 still is. The gate is the registry's own either way.
        -- The whole of 3's step lives in cycleVoxel, because the pad's
        -- B+SELECT makes the same step (see the handleInput wrap).
        if key == "3" then
          if cycleVoxel(self) then return end
        elseif Pipelines.hotkey(key, top, self.overworld) then
          Pipelines.syncOptions(self.save.options)
          require("src.render.Tilt").setLevel(self.save.options.tilt or 0)
          self:writeOptions()
          return
        end
      elseif Pipelines.canToggle("voxel", top, self.overworld) then
        -- All four answer to the voxel pass's own free-roam gate --
        -- borrowed from the registry rather than restated, so a press
        -- mid-warp or mid-cutscene is refused for the wireframe exactly when
        -- it would be for the mode itself. Three of them parameterise that
        -- pass; the fourth (3D-BTL) decides what a battle is drawn over, and
        -- wants the same gate for a different reason: the answer is read
        -- when the fight starts, so flipping it from inside one would be a
        -- switch that appeared to do nothing.
        claim:cycle(self)
        -- 8 is one of the two ways staged battles get switched on, and they
        -- pin BATTLE LAYOUT to OG (see the rows hook). The other keys
        -- parameterise the pass and leave the layout alone; the guard answers
        -- for all of them, so nothing here has to know which key it was.
        if stagedBattles() then OverworldBattle.forceOG(self) end
        return
      end
    end
    return inner(self, key)
  end
end)

-- ------- the mode's rows, kept together
--
-- The engine splices a pipeline's row in beside TILT, because a display mode
-- belongs with the other display modes; a mod's own ui.options.rows
-- additions land at the END of the list. That left this mod's four rows in
-- two places with unrelated engine rows between them, which reads as two
-- unrelated features rather than one mode with settings.
--
-- So the plain settings are inserted directly after the last of this mod's
-- PIPELINE rows instead of appended. Nothing else moves: the block lands
-- where the engine already decided display modes go.
local function insertGrouped(out, extra)
  local anchor = nil
  for i, row in ipairs(out) do
    local id = type(row) == "table" and row.id
    if id == "pipeline:voxel" or id == "pipeline:tiltshift" then anchor = i end
  end
  if not anchor then
    for _, row in ipairs(extra) do out[#out + 1] = row end
    return out
  end
  for i, row in ipairs(extra) do table.insert(out, anchor + i, row) end
  return out
end

-- FULL owns the settings that describe the LOOK, so while it is selected those
-- are taken off the menu rather than left to be changed under it -- including
-- T-SHIFT, which is a pipeline row the engine put there. A row that no longer
-- decides anything is worse than no row.
--
-- The battle rows are the exception and they stay; see the rows hook.
local function dropRow(out, id)
  for i = #out, 1, -1 do
    if type(out[i]) == "table" and out[i].id == id then table.remove(out, i) end
  end
  return out
end

-- ------- TILT and GBC FX are gone while this mod is installed
--
-- Both fight the diorama, and both were already half-taken: the mode's own key
-- (3) forces them off on every press, and the registry switches TILT off
-- whenever a world pipeline takes the pass. What was left was two rows the
-- player could set and watch get reverted -- TILT is the flat fake of what
-- this mode does for real, and GBC FX is a full-screen present pass over the
-- top of the whole thing.
--
-- So they come OFF the menu, and are HELD at zero rather than merely dropped.
-- Hiding a live setting is a trap: a save written before the mod was installed
-- can carry TILT 3, and a row that is not there is a row that cannot turn it
-- back off. Pinned wherever the value could have arrived from -- the menu
-- opening, a save being loaded or begun -- so there is no route by which one
-- of them is on and unreachable.
--
-- Everything they did is still reachable: uninstall the mod and both rows are
-- back, at whatever they were last set to.
-- BATTLE BG rides the same reasoning, and comes off for a reason of its own.
-- The row picks what fills the screen AROUND the battle's 160x144 field --
-- WHITE paper, BLACK bars, or the frozen overworld dimmed behind it -- and
-- all three were answers to the same question: what to do with the voids,
-- given the battle is a small picture in the middle of a big window.
--
-- This mod answers that question differently and permanently. A staged fight
-- fills the whole window with the map the fight is standing on, and the
-- flat battle screen it composites over it is drawn on the mode's own
-- surface; there are no voids left for the row to fill. WORLD is the worst
-- of the three under it -- it makes the battle non-opaque so the engine
-- draws the overworld underneath, which is a SECOND copy of the world drawn
-- under the one the arena pass already put there, dimmed and at a different
-- camera. BLACK bars over a diorama read as a letterboxed screenshot.
--
-- So the value is pinned at WHITE, which is the one the mode was composed
-- against, and the row comes off the menu on the same reasoning as TILT and
-- GBC FX: a row that no longer decides anything is worse than no row.
-- Uninstall the mod and it is back, at whatever it was last set to.
local function pinEngineFx(game)
  game = game or require("src.core.Game")
  local opts = game and game.save and game.save.options
  local Tilt = require("src.render.Tilt")
  local GBCFX = require("src.render.GBCFX")
  local changed = false
  if opts then
    changed = (opts.tilt or 0) ~= 0 or (opts.gbcfx or 0) ~= 0
                or (opts.battleBg or "white") ~= "white"
    opts.tilt, opts.gbcfx = 0, 0
    opts.battleBg = "white"
  end
  pcall(Tilt.setLevel, 0)
  pcall(GBCFX.setLevel, 0)
  if changed and game.writeOptions then pcall(game.writeOptions, game) end
end

-- call next() first and decorate what comes back, so every other mod's
-- rows survive this one
mod.hooks:wrap("ui.options.rows", function(next, game, rows)
  local out = next(game, rows)
  if type(out) ~= "table" then return out end
  local Pipelines = require("src.render.Pipelines")
  -- ahead of every branch below, including FULL's early return: these two are
  -- off the menu whatever else this mod is or is not doing
  pinEngineFx(game)
  dropRow(out, "tilt")
  dropRow(out, "gbcfx")
  -- and BATTLE BG with them: this mode fills the window with the map, so
  -- the row's whole question -- what to put in the voids around the battle
  -- -- no longer has voids to be about (see pinEngineFx)
  dropRow(out, "battleBg")
  -- BATTLE LAYOUT is the ENGINE's row, and this is the one place the mod takes
  -- one away. While a fight can be staged on the map, OG is the only layout it
  -- can be composed in (OverworldBattle.forceOG), so the value is pinned there
  -- and the row comes off the list on the same reasoning as the rows FULL owns:
  -- a row that no longer decides anything is worse than no row. Nothing is
  -- lost by switching 3D-BTL off -- the row is back, WIDE and all, on the same
  -- keypress.
  if stagedBattles() then
    OverworldBattle.forceOG(game)
    -- (another game's BATTLE UI is not staged on the map: its row stays)
    if not OverworldBattle.otherBattleUi(game) then dropRow(out, "battleLayout") end
  end
  local full = Voxel.isFull(Pipelines.level("voxel"))
  if full then
    -- FULL owns the rows that PARAMETERISE the diorama -- the wireframe, the
    -- horizon bend, the blur. DAYTIME is no longer among them: FULL sets it
    -- to SYNC on arrival and then lets go, like the battle rows.
    dropRow(out, "pipeline:tiltshift")
  end
  local extra = {}
  for _, entry in ipairs(SETTINGS) do
    -- Two things decide whether a row is offered.
    --
    -- FULL: a preset that owns the look, so the rows that describe the look go
    -- with it. The BATTLE rows are not that -- 3D-BTL decides what a fight is
    -- drawn OVER and BACK SPRITES how it is framed, and neither is a knob on
    -- the diorama FULL is a preset for. FULL still SETS them on arrival (see
    -- applyFull); it does not hold them, so leaving them on the menu is the
    -- difference between a preset and a lock.
    --
    -- And a row whose own switch is off the table this frame (BACK SPRITES,
    -- which needs a staged fight to be about) is left off with it. The mod
    -- manager's page carries every one of them either way.
    local offered = (entry.full or not full)
                    and (not entry.when or entry.when())
    if offered then extra[#extra + 1] = entry[1]:row() end
  end
  return insertGrouped(out, extra)
end)

-- The mod manager writes and persists on its own, so the only thing left
-- to do is move our cached index and pick the new value up.
mod.events:on("mod.options_changed", function(payload)
  if not (payload and payload.mod == mod.id) then return end
  if payload.key == "voxelGpuMeshing" then V.gpuMeshing = payload.value ~= false end
  for _, entry in ipairs(SETTINGS) do
    if payload.key == entry[1].key then entry[1]:sync(payload.value) end
  end
  -- 3D-BTL switched on from the manager's page pins BATTLE LAYOUT exactly as
  -- the OPTIONS row does. The manager persists its own value; this is the one
  -- that has to follow it.
  if stagedBattles() then OverworldBattle.forceOG() end
end)

-- ------- keeping the geometry in step with the world
--
-- Terrain meshes are derived from a map's block layer, so anything that
-- rewrites a block (a cut tree, a smashed rock, a script's replaceBlock)
-- has to drop that map's cached mesh or the 3D world keeps showing the
-- tree that is no longer there.  The 2D tile renderer invalidates its own
-- caches off the same edit.

-- refresh, not invalidate: the stale mesh keeps drawing while the
-- replacement builds in the background, so a one-block edit (Cut, a
-- door stamp, the tree regrowing on re-entry) repopulates in place
-- instead of blinking the whole scene down to the flat 2D path
mod.events:on("world.block_replaced", function(payload)
  local mapId = payload and (payload.mapId or (payload.map and payload.map.id))
  if mapId then ChunkMesher.refresh(mapId) end
end)

-- The event above is the ANNOUNCED edit -- OverworldState:replaceBlock
-- emits it, which is the path Victory Road's barriers and a script's
-- replaceBlock take. Several edits do not go through it:
--
--   Cut          swaps the tree block and rebuilds the 2D renderer
--   the regrowth restores those blocks when the map is re-entered
--   card-key doors are stamped closed on floor load
--
-- all of them writing the block layer directly. Meshes derived from that
-- layer went stale with no announcement -- the cut tree stayed standing,
-- and after a round trip through a door the stump stayed cut because this
-- map's mesh survives in the cache (that is what prevLive is for).
--
-- The engine could announce each of those, and an earlier cut of this
-- work changed it to. That is the wrong place: it edits the game for one
-- mod's benefit, and every future path that writes a block has to
-- remember to do the same. They all funnel through ONE choke point --
-- Map:setBlock -- so wrap that from here instead. Map is a plain
-- metatable shared by every map instance, so this covers all of them,
-- including paths written after this mod.
--
-- Read back rather than trust the argument: setBlock silently ignores an
-- out-of-bounds write, and a stamp that rewrites a block with the value
-- it already held (the door code guards for this, the regrowth does not)
-- is not a change and must not throw the mesh away.
--
-- ...AND EVERY DERIVED CACHE OF THE BLOCK LAYER GOES WITH IT.
--
-- REPORTED from play: "in mauville gym when standing on the tiles that
-- switch the electric fences, they switch spots in 2d but with voxels on
-- they dont move at all".  MauvilleCity_Gym's switch rewrites up to 90
-- blocks through this very choke point, the refresh below fired for every
-- one of them, and the beams still did not move -- because dropping the
-- MESH is not enough when two other caches still answer with the old map:
--
--   VoxelDiskCache memoises `bodySignature`, which is a hash of every tile,
--     per map table.  It is the disk cache's key, so the rebuild looked the
--     PRE-SWITCH geometry up and loaded it straight back.
--   Gen3 memoises the whole per-map context -- the scenery carve, the
--     building census, the class and role caches -- all of it read off the
--     block layer.
--
-- Both are asked to forget this ONE map, in the same breath as the mesh, so
-- nothing else on screen is rebuilt.  Neither call is on a frame path.
--
-- ...AND THE WRITE IS PASSED THROUGH WHOLE.  `Map:setBlock(x, y, block,
-- impassable)` takes FOUR arguments and this wrapper forwarded three, so a
-- caller that writes a block AND its collision in one call -- which is what
-- MauvilleCity_Gym's beam sweep does, and what the cartridge's own
-- `setmetatile` row means -- had its passability silently dropped on the
-- floor.  This mod is presentational and must not touch collision: the
-- wrapper now forwards every argument and returns every result.
do
  local Map = require("src.world.Map")
  -- (Rewrap: replaced by a later load in the same process, see lib/Rewrap.lua)
  V.require("Rewrap").install({ { Map, "dramaticShapeBlockHook", { "setBlock" } } }, function()
    local setBlock = Map.setBlock
    Map.setBlock = function(self, bx, by, ...)
      local before = self:blockAt(bx, by)
      local r1, r2, r3 = setBlock(self, bx, by, ...)
      if self.id and self:blockAt(bx, by) ~= before then
        local okG, Gen3 = pcall(V.require, "Gen3")
        if okG and Gen3 and type(Gen3.forgetMap) == "function" then
          pcall(Gen3.forgetMap, self)
        end
        local okD, Disk = pcall(V.require, "VoxelDiskCache")
        if okD and Disk and type(Disk.forget) == "function" then
          pcall(Disk.forget, self)
        end
        ChunkMesher.refresh(self.id)
      end
      return r1, r2, r3
    end
    Map.dramaticShapeBlockHook = true
  end)
end

-- A reloaded map is rebuilt from scratch (warps that re-enter the same map,
-- hot reload), so its mesh is stale for the same reason -- with one
-- exception, and it is the common one.
--
-- A palette switch reloads the map ONLY to rebuild its atlas
-- (PaletteFX.setMode -> reloadMap(id, "colors")). The geometry that comes
-- back is identical: this mesher reads block layout and tile ids and never
-- reads colour, and the palette lives entirely in the texture TerrainAtlas
-- hands back per frame -- which is keyed BY palette, so the new colours are
-- already built by the time the next frame draws.
--
-- Dropping the mesh anyway cost a visible flash of the flat 2D world on
-- every palette toggle. Mesh builds are asynchronous, so the frames between
-- the drop and the first finished mesh have no terrain to draw, and
-- drawWorld returning nil IS the 2D fallback. Keeping the geometry lets the
-- new colours land on the diorama already on screen, in one frame, which is
-- what a palette toggle should look like from inside voxel mode.
mod.events:on("map.reloaded", function(payload)
  if payload and payload.reason == "colors" then return end
  local mapId = payload and (payload.mapId or (payload.map and payload.map.id))
  if mapId then ChunkMesher.invalidate(mapId) end
end)

-- ------- rows come and go, so the menu has to notice
--
-- OptionsMenu builds its row list ONCE, when it is opened, and then reads
-- that list every frame. So stepping the VOXEL row onto or off FULL changed
-- which rows the hook would return but not which rows were on screen -- the
-- settings FULL owns stayed visible until the menu was closed and reopened,
-- and a player who stepped off FULL could not see the rows come back.
--
-- Rebuilt in place, and only on a step that changes the LIST: crossing FULL,
-- or toggling 3D-BTL, which is the other row that owns one (BATTLE LAYOUT).
-- Every other rung returns the same list, and rebuilding on all of them would
-- rerun every mod's ui.options.rows hook once per keypress. The cursor is
-- clamped rather than reset, so it stays on the row it was just used on
-- instead of jumping to the top when the list below it shortens.
do
  local OptionsMenu = require("src.ui.OptionsMenu")
  -- (Rewrap: replaced by a later load in the same process, see lib/Rewrap.lua)
  V.require("Rewrap").install({ { OptionsMenu, "dramaticShapeFullHook", { "update" } } }, function()
    local Pipelines = require("src.render.Pipelines")
    local inner = OptionsMenu.update

    local function idAt(menu, index)
      local row = menu.rows and menu.rows[index or 1]
      return type(row) == "table" and row.id or nil
    end

    function OptionsMenu:update(dt)
      local before = Pipelines.level("voxel")
      local hadBattles = OverworldBattle.enabled()
      -- the VR row hides the two battle rows while it is on, so stepping
      -- it changes the LIST exactly the way 3D-BTL does
      local hadVR = VR.enabled()
      local wasOn = idAt(self, self.index)
      inner(self, dt)
      local after = Pipelines.level("voxel")
      local crossedFull = after ~= before
                          and (Voxel.isFull(before) or Voxel.isFull(after))
      if crossedFull or OverworldBattle.enabled() ~= hadBattles
         or VR.enabled() ~= hadVR then
        local rebuilt = OptionsMenu.new(self.game)
        self.rows = rebuilt.rows
        -- Follow the row the cursor was ON rather than the slot it was in:
        -- 3D-BTL takes BATTLE LAYOUT off the list ABOVE itself, which would
        -- otherwise slide the cursor onto the row under the one just used.
        for i = 1, #self.rows do
          if wasOn and idAt(self, i) == wasOn then self.index = i; break end
        end
        local cancel = #self.rows + 1
        if (self.index or 1) > cancel then self.index = cancel end
      end
    end

    OptionsMenu.dramaticShapeFullHook = true
  end)
end

-- ------- battles on the map
--
-- The wraps this needs -- OverworldState:pushBattle, BattleState:draw and
-- BattleState:drawHUDs -- all live in lib/OverworldBattle.lua, which is
-- where the reasoning for each one is written down. Installed once, here,
-- so this file keeps naming every engine seam the mod touches.
OverworldBattle.install()
NativeGen4.installBattles(function() return OverworldBattle.enabled() end,V.require('BattleCam'))

-- ------- the free-roam rungs' inputs and their walk
--
-- 1ST and 3RD need two things no other rung does, and each is a named seam.
-- Both rungs are one rig -- the boom behind the shoulder is a number inside
-- it (lib/ThirdPerson.lua) -- so both are installed by the same two calls:
--
-- FirstPerson.install claims the LOOK inputs the engine ignores: the right
-- stick's axes (Game:gamepadaxis passes them to Input, which returns early
-- on anything but the left pair), relative mouse motion (love.mousemoved --
-- there is no Game handler to wrap; the engine's own callback only feeds
-- the mouse-as-touch debug path, which stays untouched), the mouse buttons
-- while the cursor is captured (A and B -- there is no cursor to click UI
-- with), and any touch that lands off the overlay's controls (a drag on
-- open screen is the look; the d-pad and buttons still go to
-- TouchControls, whose own d-pad finger is also read back analog as the
-- move vector). Every wrap forwards whatever it does not claim, and claims
-- only while one of the two rungs is actually driving.
--
-- FreeMove.install wraps OverworldState:handleInput -- the one choke point
-- where the grid walk reads the pad, and the same seam the engine's own
-- Cycling Road pull lives behind. While either drives, the walk is continuous
-- and camera-relative; the player's logical cell stays synced and every
-- per-cell consequence still runs through the engine's own machinery
-- (onStepComplete, checkEdgeExit, checkLedgeHop, checkBoulderPush). The
-- file argues the whole arrangement.
FirstPerson.install()
FreeMove.install()

-- ------- the zooms, and the battle camera the player can steer
--
-- CamControl claims the wheel, Q/E, the mouse and the touch screen for
-- whichever camera is actually in front of the player -- the staged
-- battle's, the third-person boom, or the engine's own survey zoom -- and
-- forwards everything else. Installed AFTER the two above deliberately: a
-- wrap installed later is the OUTER one, so a fight gets first refusal on
-- the mouse and the fingers, which is right, because while one is staged
-- the free-roam look is not driving.
CamControl.install()

-- ------- B + SELECT walks the angle ladder
--
-- The same step the "3" key makes, on the pad's own buttons: a phone (and
-- a controller) has no number row. The seam is OverworldState:handleInput,
-- the same choke point the free walk replaced: every gate above it --
-- menus, dialogs, scripted moves, transitions -- already decided the
-- overworld owns the buttons, so a press here is free-roam by
-- construction, exactly like the key. When the step is refused (mid-warp,
-- no 3D pass) the press falls through to the engine's own handling, which
-- is a no-op, as ever.
--
-- IT USED TO BE SELECT ON ITS OWN, and that was a borrowed seat rather
-- than a free one. SELECT is the REGISTERED KEY ITEM's button: GSC's
-- CheckRegisteredItem has always had it, so this carved Gen 2 out and left
-- the ladder to the key there -- and Hoenn, whose bag registers the whole
-- KEY ITEMS pocket, had the same claim the moment the engine stopped
-- gating it to Gen 2. Two cartridges out of three wanting the button back
-- is not an exception any more; it is the rule, and a carve-out per
-- generation would grow one row at a time and take the ladder away on the
-- very saves that have a bike to register.
--
-- So the ladder moves to a COMBO nothing else claims: B held, SELECT
-- tapped. B is a modifier here and not a press -- held it is "run" in
-- Hoenn and a wheelie on the Acro Bike, and neither of those wants SELECT
-- -- so the pair collides with nothing, and a bare SELECT goes to the item
-- the player registered for it.
--
-- A bare SELECT still steps when NOBODY owns it, which is every Gen 1 save
-- and any save with nothing registered: the button is idle there, and an
-- idle button may as well work.
--
-- Installed AFTER FreeMove.install, deliberately: its wrap must sit
-- OUTSIDE the free walk's, or first person -- where FreeMove.tick takes
-- the frame and never calls further in -- would eat the button, and the
-- one rung SELECT could not step off of would be 1ST itself.
do
  local OverworldState = require("src.world.OverworldController")
  -- Asked of the engine's own bag rather than of the item, because which
  -- items may sit on SELECT is a question the two cartridges answer
  -- differently and the bag is where both answers already live.
  local function registeredItemOwnsSelect(Game)
    local save = Game and Game.save
    local id = save and save.registeredItem
    if not id or not (save.inventory and save.inventory[id]) then
      return false
    end
    local ok, yes = pcall(function()
      return require("src.ui.BagMenu").canRegister(Game, id)
    end)
    return (ok and yes) and true or false
  end
  -- (Rewrap: replaced by a later load in the same process, see lib/Rewrap.lua)
  V.require("Rewrap").install({ { OverworldState, "dramaticShapeSelectHook", { "handleInput" } } }, function()
    local inner = OverworldState.handleInput
    function OverworldState:handleInput(...)
      local Game = require("src.core.Game")
      local input = Game.input
      -- ON A DS CARTRIDGE "select" IS ALSO Y (Input alsoHeld: Y uses the
      -- registered key item), and the shifts are SELECT too. A bare press of
      -- either stepped OFF -> VOXEL 15 out of the first/third-person camera
      -- with no R press ("randomly"). So on a DS game only B + a real SELECT
      -- (Tab/Shift/the pad's Select) steps the ladder; Y stays the item's.
      local GV = require("src.core.GameVersion")
      local nds = GV.isNds and GV.isNds() or false
      if input and input.wasPressed and input:wasPressed("select")
         and not (nds and input:wasPressed("y")) then
        local held = input.isDown and input:isDown("b")
        if held or (not nds and not registeredItemOwnsSelect(Game)) then
          if cycleVoxel(Game) then return end
        end
      end
      return inner(self, ...)
    end
    OverworldState.dramaticShapeSelectHook = true
  end)
end

-- ------- the konami code, and everything it turns on
--
-- Installed last of the input seams so its handleInput reasoning sits
-- outside FreeMove's and SELECT's. The detector itself does not live on
-- handleInput at all -- it reads the fixed step's own press queue, which
-- is where keyboard, pad, touch and the VR controllers have all already
-- become the same eight buttons. See lib/Horde.lua.
Horde.install()

-- ------- edge-anchored menus stay in the GB frame while a headset is live
--
-- The engine's zoom-aware anchoring (Renderer:setUIAnchor) docks the START
-- menu to the WINDOW's top-right edge. Both VR screens -- the floating
-- panel and the Pokedex -- crop the window to the GB frame, so a menu at
-- the window's edge is cropped away with the border it docked to. The
-- engine's own answer to "a state composes its screen, keep every element
-- inside it" is uiAnchorHold, computed per frame from this predicate; a
-- live headset is exactly that situation for the WHOLE window, so the
-- predicate answers yes for as long as one is. Held menus blit where they
-- were drawn in the 160x144 canvas -- the START menu's 9,0 x 11 slot is
-- already flush with the frame's right edge, which is the right edge of
-- what the headset sees. Off-headset frames fall through untouched.
do
  local Game = require("src.core.Game")
  -- (Rewrap: replaced by a later load in the same process, see lib/Rewrap.lua)
  V.require("Rewrap").install({ { Game, "dramaticShapeAnchorHold", { "uiAnchorsHeldInStack" } } }, function()
    local inner = Game.uiAnchorsHeldInStack
    function Game.uiAnchorsHeldInStack(stack)
      if VR.active() then return true end
      return inner(stack)
    end
    Game.dramaticShapeAnchorHold = true
  end)
end

-- The overworld's own pushBattle is the choke point for a wild encounter or
-- a trainer, and it is wrapped. A battle that arrives some other way -- a
-- link battle, a script pushing a BattleState directly -- reaches this
-- instead, which stages the arena from wherever the player is standing.
-- Nothing visible is lost by being late: the cull only has to beat the
-- battle screen, and the wipe those battles skip is where it would have
-- shown.
mod.events:on("battle.started", function(payload)
  OverworldBattle.ensure(payload and payload.battle)
end)

-- Both mons face the camera, so the player's side wants its FRONT pic where
-- the battle screen would have used the back one. The engine's own
-- pokemon.sprite hook is the seam for exactly this: it is asked for every
-- battle pic with the side it is resolving, so swapping one side's answer
-- needs no battle code at all -- and every path that builds a battler goes
-- through it, including a Transform mid-fight.
--
-- next() first, so a sprite-replacing mod loaded before this one still gets
-- the last word on WHICH art is used; this only changes which SIDE is asked
-- for.
mod.hooks:wrap("pokemon.sprite", function(next, path, ctx)
  local out = next(path, ctx)
  if not (ctx and ctx.kind == "battle" and ctx.side == "back") then
    return out
  end
  if not OverworldBattle.wantsFront() then return out end
  local def = ctx.data and ctx.data.pokemon and ctx.data.pokemon[ctx.species]
  return (def and def.spriteFront) or out
end)

-- Every ending path emits this, including a battle skipped before it drew,
-- so this is where the map's cast comes back.
mod.events:on("battle.ended", function()
  OverworldBattle.finish()
end)

-- ------- and the way back out
--
-- The engine wipes INTO a battle with one of the original's eight transitions
-- and cuts straight OUT of it. That cut is between two very different cameras
-- in this mode, so while voxel mode is on the battle fades out, closes behind
-- the black, and the map fades up. The two seams it needs -- BattleState:finish
-- and Renderer:endFrame -- and the reasoning for each live in lib/BattleExit.lua.
--
-- Declared as a transitions record rather than a constant in that file, so the
-- fade is retunable in data exactly like the eight wipes it answers, and a total
-- conversion can make it as long or as short as its own pacing wants.
mod.content.transitions:register(BattleExit.ID, {
  frames = BattleExit.FRAMES,
})

BattleExit.install()

-- ------- and the hour on the flat world
--
-- The clock reaches the diorama through the voxel shader's own tint uniform,
-- which the 2D tile path never runs -- so with the mode off, the same evening
-- that fell on the diorama left the flat world at permanent noon. One clock,
-- two worlds, one of them ignoring it. DayTint paints the same multiply over
-- the composited flat world, between the world blit and the UI blit; the
-- reasoning for that exact instant is in the file.
DayTint.install()

-- ------- what time it is
--
-- The cycle's clock rides the SAVE SLOT (save.modData, via mod.save): what
-- time it is in Kanto is a fact about that journey, like where the player is
-- standing. Written on the engine's save.writing event -- the moment before
-- the bytes hit disk -- and read back whenever a save is opened or begun. A
-- save with no clock in it starts at day; that is DayNight.restore's
-- fallback, and also the DAYTIME row's own default.
mod.events:on("save.writing", function()
  DayNight.store()
end)

mod.events:on("save.loaded", function()
  DayNight.restore()
  -- a save written before this mod was installed can carry TILT or GBC FX
  -- switched on, and their rows are not there to switch them back off (see
  -- pinEngineFx). Answered here rather than only when the menu opens, so a
  -- player who never opens it is not left playing under one.
  pinEngineFx()
end)

mod.events:on("save.created", function()
  DayNight.restore()
  pinEngineFx()
end)

-- The engine's own time-of-day seam. OverworldState:timeOfDay() is an
-- eternal "DAY" until a mod answers here; answering it hands the period to
-- the map.palette hook (ctx.tod) and music.select, so a palette or music
-- pack keyed to night works with this mod's clock for free. next() first: a
-- mod loaded before this one that already moved the time keeps its answer.
mod.hooks:wrap("world.tod", function(next, tod, ctx)
  local out = next(tod, ctx)
  if out ~= tod then return out end
  return DayNight.tod()
end)

mod.exports.version = "1.5.5"
-- exposed so a companion mod can pin its own tiles' shapes or read the
-- camera without reaching into this mod's file layout
mod.exports.lib = V
