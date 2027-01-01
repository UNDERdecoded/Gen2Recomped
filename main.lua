-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Native LÖVE2D port of Pokemon Red. A packaged build creates its private
-- game-data cache from a user-provided ROM on first boot.
--
-- The save editor (tools/save-editor/) ships inside every build and is
-- reachable two ways:
--   * standalone: POKEPORT_EDITOR=1 or `love . --editor`, its own window
--   * from the launcher: Edit on a save row, which suspends the launcher,
--     opens the editor on that slot's file, and restores the launcher when
--     the editor's Close button is pressed (openEditor / closeEditor below)

local editorMode = os.getenv("POKEPORT_EDITOR") == "1" or POKEPORT_EDITOR_MODE == true

-- Provenance trace (tools/adventure_red/provenance_audit.lua): only a run that
-- sets POKEPORT_ASSET_LOG loads the hook, so a normal boot is untouched.
if os.getenv("POKEPORT_ASSET_LOG") then require("src.dev.AssetLog").install() end

-- The pinned engine preview is a separate test channel. Stable self-update
-- payloads must not replace its runtime compatibility changes underneath it.
if love.filesystem.getInfo("love12_preview.lua", "file") then
  _G.POKEPORT_LOVE12_PREVIEW = true
  _G.POKEPORT_NOTIFY_ONLY_UPDATES = true
end

local Game, EditorApp, Importer, TouchEditor

local autopilot -- optional scripted-input dev tool (tests/autopilot.lua)
local driverCo  -- optional frame-driver (POKEPORT_DRIVER=file.lua): a
                -- coroutine that receives `Game` and yields once per
                -- frame; used headless (xvfb) for scripted screenshots

-- --speed N / POKEPORT_SPEED=N: run the logic clock N times faster without
-- touching audio (src/core/GameSpeed.lua).  Overrides the saved option so a
-- bot or screenshot run is not at the mercy of the player's last choice.
local speedOverride = tonumber(os.getenv("POKEPORT_SPEED"))

-- --play=<game> / --rom=<path>: start a game from the player's own copy, for
-- launchers and shortcuts (RecompLauncher's Easy Setup passes both, see
-- recomplauncher.json).  The launcher still comes up underneath: a game that
-- is already imported is played straight away, as if Play were pressed, and
-- one that is not is imported from --rom first, exactly like a dropped file.
-- Nil -- and nothing below changes -- when neither argument is given.
local launchRequest

-- POKEPORT_TOUCH=1 forces the mobile on-screen controls on and lets the
-- mouse stand in for a finger, so the overlay can be exercised on desktop
-- (see src/core/TouchControls.lua).
local mouseTouch = os.getenv("POKEPORT_TOUCH") == "1"

-- How many times to run a scripted act+step loop per rendered frame.  Only
-- scripted runs use this; interactive play fast-forwards through
-- Game.speedOverride / the GAME SPEED option instead.
local function scriptedIterations()
  if not (autopilot or driverCo) then return 1 end
  return math.max(1, math.floor(require("src.core.GameSpeed").clamp(speedOverride)))
end

-- ------------------------------------------------------------ save editor
-- The launcher instance parked while the editor is up, plus the version whose
-- cache the editor mounted (so closing can put the read path back).
local editorHost, editorVersion, editorWindow
local closeEditor  -- forward declaration: openEditor hands it to the editor

-- The editor's modules use flat names (require("Kit"), require("Party")), so
-- their directories have to be on the require path.  It must be
-- love.filesystem's path, not package.path: in a packaged build these files
-- live inside the .love archive, which the stock Lua searcher cannot open.
local function addEditorRequirePath()
  local fs = love.filesystem
  if not (fs.setRequirePath and fs.getRequirePath) then
    -- very old LOVE: a source checkout still resolves through package.path
    package.path = fs.getSource() .. "/tools/save-editor/?.lua;"
                .. fs.getSource() .. "/tools/save-editor/panels/?.lua;"
                .. package.path
    return
  end
  local current = fs.getRequirePath()
  if current:find("tools/save%-editor") then return end
  fs.setRequirePath("tools/save-editor/?.lua;tools/save-editor/panels/?.lua;"
    .. current)
end

-- Desktop only: the launcher window (1024x768) is tighter than the editor's
-- design size, so grow it while editing and put it back on Close.  Never
-- shrinks, never touches a fullscreen or mobile window.
local function resizeForEditor()
  if not (love.window and love.window.getMode and love.window.setMode) then return end
  local osName = love.system.getOS()
  if osName ~= "OS X" and osName ~= "Windows" and osName ~= "Linux" then return end
  local w, h, flags = love.window.getMode()
  if flags.fullscreen then return end
  local dw, dh = love.window.getDesktopDimensions()
  local wantW = math.max(w, math.min(1360, math.floor((dw or w) * 0.92)))
  local wantH = math.max(h, math.min(860, math.floor((dh or h) * 0.88)))
  if wantW <= w and wantH <= h then return end
  editorWindow = { w = w, h = h }
  love.window.setMode(wantW, wantH, flags)
end

local function restoreWindow()
  if not editorWindow then return end
  local _, _, flags = love.window.getMode()
  love.window.setMode(editorWindow.w, editorWindow.h, flags)
  editorWindow = nil
end

-- Open the editor on a launcher save row.  The version's cache has to be
-- mounted before the editor's Data:load runs, or a Blue save would be edited
-- against Red's species/item tables.
local function openEditor(version, slotId)
  local SaveData = require("src.core.SaveData")
  local path = SaveData.slotDiskPath(version, slotId)
  if not path then
    if Importer then
      Importer.saveNotice = Importer.saveNotice or {}
      Importer.saveNotice[version] =
        { ok = false, text = "Could not resolve that save slot on disk." }
    end
    return
  end
  local GameVersion = require("src.core.GameVersion")
  GameVersion.set(version)
  -- Not optional, and the return value is not decoration.  A failed overlay
  -- surfaces several frames later inside the editor's Data:load as "missing
  -- generated data module 'data/generated/constants.lua'" -- an uncaught error
  -- raised out of a mouse handler, which on the Switch and on Android means
  -- the app is simply gone.  bootGame already checks this; the editor path was
  -- the one that did not, so pressing Edit was a crash rather than a message.
  local mounted, mountErr =
    require("src.import.CacheFs").mountVersion(version)
  if not mounted then
    if Importer then
      Importer.saveNotice = Importer.saveNotice or {}
      Importer.saveNotice[version] = { ok = false, text =
        ("Cannot edit %s saves: its imported data is not loadable (%s). " ..
         "Import the ROM again."):format(
          GameVersion.info(version).displayName,
          tostring(mountErr or "unknown reason")) }
    end
    return
  end
  editorVersion = version
  editorHost = Importer
  Importer = nil
  editorMode = true
  resizeForEditor()
  addEditorRequirePath()
  EditorApp = require("App")
  EditorApp.load(path, { version = version, slotId = slotId, embedded = true,
                         onClose = function() closeEditor() end })
end

-- Open the MAP EDITOR on a game.  Same shell, same mount discipline, same way
-- back -- the only differences are that there is no save slot to resolve (the
-- map editor edits the game's maps, not a playthrough) and that App.load is
-- told which mode to open in.
--
-- The mount is not optional here either, and for a sharper reason than in the
-- save path: without the version's cache the editor's Data:load finds no
-- generated map data at all, so the map list would come up EMPTY rather than
-- failing -- an editor that looks like it works and has nothing in it.
local function openMapEditor(version)
  local GameVersion = require("src.core.GameVersion")
  GameVersion.set(version)
  local mounted, mountErr =
    require("src.import.CacheFs").mountVersion(version)
  if not mounted then
    if Importer then
      Importer.saveNotice = Importer.saveNotice or {}
      Importer.saveNotice[version] = { ok = false, text =
        ("Cannot edit %s maps: its imported data is not loadable (%s). " ..
         "Import the ROM again."):format(
          GameVersion.info(version).displayName,
          tostring(mountErr or "unknown reason")) }
    end
    return
  end
  editorVersion = version
  editorHost = Importer
  Importer = nil
  editorMode = true
  resizeForEditor()
  addEditorRequirePath()
  EditorApp = require("App")
  EditorApp.load(nil, { version = version, mode = "map", embedded = true,
                        onClose = function() closeEditor() end })
end

-- Back to the launcher.  Everything the editor mounted or cached has to come
-- back out: the version overlay (CacheFs) and the generated modules require
-- cached behind it (Data), or pressing Play on the OTHER game would boot it
-- with this one's data.
function closeEditor()
  local version = editorVersion
  editorMode = false
  if EditorApp and EditorApp.unload then EditorApp.unload() end
  EditorApp = nil
  if version then
    require("src.import.CacheFs").unmountVersion(version)
    require("src.core.Data"):unloadGenerated()
  end
  editorVersion = nil
  restoreWindow()
  Importer = editorHost
  editorHost = nil
  if Importer and version and Importer.savesChanged then
    Importer:savesChanged(version)
  end
end

-- ------------------------------------------------------------ touch controls editor
-- Suspends the launcher while the player drags on-screen buttons / toggles
-- the overlay off (#327).  No ROM cache needed -- options.lua only.
local touchEditorHost
local closeTouchControlsEditor  -- forward declaration

local function openTouchControlsEditor(version)
  touchEditorHost = touchEditorHost or Importer
  Importer = nil
  do -- front r13: Pokemon Colosseum / COLOSSEUM+ have their own GameCube layout (ui/colosseum/front/TouchEditor13); the editors switch to each other
    local okV, GV = pcall(require, "src.core.GameVersion")
    local info = okV and version and GV.info(version) or nil
    if version == "colosseum" or (info and info.engine == "colosseum") then
      TouchEditor = require("src.ui.colosseum.front.TouchEditor13")
      TouchEditor.load({ onClose = function() closeTouchControlsEditor() end,
        onSwitch = function() TouchEditor = nil; openTouchControlsEditor(nil) end })
      return
    end
  end
  TouchEditor = require("src.ui.TouchControlsEditor")
  TouchEditor.load({ onClose = function() closeTouchControlsEditor() end,
    onColosseum = function() TouchEditor = nil; openTouchControlsEditor("colosseum") end }) -- front r13
end

function closeTouchControlsEditor()
  if TouchEditor and TouchEditor.unload then TouchEditor.unload() end
  TouchEditor = nil
  Importer = touchEditorHost
  touchEditorHost = nil
end

-- Boot breadcrumbs (src/core/BootTrace.lua).  On Android and the Switch a
-- failed launch is a window that exists for a second and then does not, with
-- nothing to read afterwards: crash.txt below only ever catches a LUA error,
-- and a native abort -- an OOM kill, a JNI check, a driver fault -- reaches no
-- Lua handler and leaves it empty, which is indistinguishable from a clean
-- run.  So record progress instead of failure: the last line in boot_trace.txt
-- is the stage the process did not survive.
local BootTrace = require("src.core.BootTrace")
local FrameProfile = require("src.core.FrameProfile")
local Frames = require("src.core.Frames")
-- wall clock of the last log flush (see love.run below)
local lastLogFlush = 0
-- Counts love.graphics.push/pop for the life of the process and unwinds
-- anything a frame forgot, at the top of the next update and draw.  Installed
-- here, before anything can draw, because the failure it guards against is not
-- local: ONE unmatched push anywhere -- engine, mod, a menu preview that bailed
-- early -- leaves the shared stack a notch deeper every frame until some
-- unrelated push overflows it and ends the process with a traceback pointing at
-- innocent code.  See src/render/GraphicsStack.lua.
local GraphicsStack = require("src.render.GraphicsStack")
-- Declared HERE rather than further down beside its first mark: bootGame below
-- calls BootTrace.booted(), and a `local` declared after a function's body is
-- not in scope inside it -- the name resolved to the nil GLOBAL instead and
-- killed the boot the moment an import finished (onComplete -> bootGame).

-- The version this process last booted, so the next boot can take its cache
-- overlay back off the read path and evict what was required through it.
local bootedVersion = nil

local function bootGame(version)
  -- The launcher hands us the chosen game (Red / Blue / Yellow); scripted and
  -- headless runs fall back to POKEPORT_VERSION, then Red.  Set the active
  -- version and overlay its extracted cache BEFORE anything requires generated
  -- data, so data/generated + assets/generated resolve to that version's files.
  local GameVersion = require("src.core.GameVersion")
  GameVersion.set(version or os.getenv("POKEPORT_VERSION") or "red")
  BootTrace.mark(("bootGame: begin %s"):format(GameVersion.get()))
  if love.window and love.window.setTitle then
    pcall(love.window.setTitle, "Starting " ..
      GameVersion.info().displayName .. "...")
  end

  -- ZELDA (engine "zelda") does not run on Game.lua: src/zelda/ZeldaRuntime
  -- stands in for `Game` and main.lua forwards the same callbacks to it. The
  -- last Pokemon game's cache overlay and generated modules come off first,
  -- so a Pokemon boot after this one starts as clean as after a restart.
  if GameVersion.isZelda(GameVersion.get()) then
    local zv = GameVersion.get()
    if bootedVersion then
      pcall(function() require("src.import.CacheFs").unmountVersion(bootedVersion) end)
      bootedVersion = nil
    end
    pcall(function() require("src.core.Data"):unloadGenerated() end)
    pcall(function() require("src.render.Assets").invalidate() end)
    Game = require("src.zelda.ZeldaRuntime").boot(zv)
    BootTrace.booted()
    return
  end
  -- POKEMON COLOSSEUM (engine "colosseum", a GameCube disc): its own runtime
  -- reads the imported cache through ColosseumCache; same teardown as Zelda.
  if GameVersion.isXd and GameVersion.isXd(GameVersion.get()) then -- xd1: Pokemon XD boots the Colosseum runtime with the XD module (src/xd/XdRuntime)
    local xv = GameVersion.get() -- xd1
    if bootedVersion then pcall(function() require("src.import.CacheFs").unmountVersion(bootedVersion) end); bootedVersion = nil end -- xd1
    pcall(function() require("src.core.Data"):unloadGenerated() end); pcall(function() require("src.render.Assets").invalidate() end) -- xd1
    Game = require("src.xd.XdRuntime").boot(xv); BootTrace.booted(); return -- xd1
  end -- xd1
  if GameVersion.isColosseum and GameVersion.isColosseum(GameVersion.get()) then
    local cv = GameVersion.get()
    if bootedVersion then
      pcall(function() require("src.import.CacheFs").unmountVersion(bootedVersion) end)
      bootedVersion = nil
    end
    pcall(function() require("src.core.Data"):unloadGenerated() end)
    pcall(function() require("src.render.Assets").invalidate() end)
    Game = require("src.colosseum.ColosseumRuntime").boot(cv)
    BootTrace.booted()
    return
  end

  -- ONE PROCESS CAN BOOT TWO GAMES, AND `require` REMEMBERS THE FIRST.
  --
  -- Every version loads its data under the SAME module names -- Data:load
  -- requires "data.generated.maps" whatever you are playing -- and which
  -- files those names resolve to is decided by the cache overlay mountVersion
  -- puts on the read path. So the second boot in a process has two ways to
  -- get the first game's world, and it was taking both:
  --
  --   * the previous version's overlay was never unmounted, and Red's own
  --     mountVersion returns immediately (`cachePrefix == ""`, Red owns the
  --     root) without displacing it; and
  --   * even with the overlay gone, package.loaded still holds the tables the
  --     first game required under those names, so Data:load never reaches the
  --     disk at all.
  --
  -- The result is a game running on another game's data: Red booted after
  -- Crystal drew Crystal's maps with Crystal's tilesets, and Oak's Lab had
  -- Crystal's four objects instead of the three starter POKe BALLs -- so the
  -- room was wrong AND the starter could not be picked up, because the ball
  -- the player was walking up to was not in the map they were standing in.
  --
  -- closeEditor has done exactly these two calls since the map editor could
  -- open the other game's cache, and its comment says why: "pressing Play on
  -- the OTHER game would boot it with this one's data". The Play path itself
  -- was never given the same treatment.
  --
  -- ON DESKTOP THIS HID BEHIND THE PROCESS DYING. Quitting the app and
  -- relaunching gets a clean Lua state, so "restart and it is fine" looked
  -- like the whole story. Android does not oblige: backing out of the app
  -- leaves the process resident, so reopening it resumes the same VM with the
  -- same package.loaded -- which is why re-importing the ROM and starting a
  -- new save changed nothing there. Both rewrite files that are never read
  -- again.
  --
  -- Unconditional and idempotent: unmountVersion is a no-op for a version
  -- that owns the root or was never mounted, and unloadGenerated on a first
  -- boot evicts nothing because nothing has been required yet.
  if bootedVersion and bootedVersion ~= GameVersion.get() then
    pcall(function()
      require("src.import.CacheFs").unmountVersion(bootedVersion)
    end)
  end
  pcall(function() require("src.core.Data"):unloadGenerated() end)
  bootedVersion = GameVersion.get()
  -- A failed overlay is fatal a few lines later, inside Data:load, as
  -- "missing generated data module 'data/generated/constants.lua'" -- an
  -- error that names the symptom and hides the cause.  Report the cause
  -- here, where mountVersion can still say which mechanism failed and what
  -- the player can do about it.
  local mounted, mountErr =
    require("src.import.CacheFs").mountVersion(GameVersion.get())
  if not mounted then
    error(("could not load %s's imported data (%s).\n\n" ..
           "The import wrote it to:\n  %s%s\n\n" ..
           "If that folder is missing or empty, import the ROM again."):format(
      GameVersion.info().displayName,
      tostring(mountErr or "unknown reason"),
      love.filesystem.getSaveDirectory and
        (love.filesystem.getSaveDirectory() .. "/") or "",
      GameVersion.cachePrefix(GameVersion.get())), 0)
  end
  -- ...AND THE PICTURES, WHICH THE OVERLAY DOES NOT MOVE.
  --
  -- Reported from play: "if i launch emerald, and then go to exit game and it
  -- goes back to the launcher and then i load firered, its loading all the
  -- data for emerald still ... it shows the emerald player, and when i talk to
  -- people it shows code instead of their text", and then: "might occur for
  -- other games too".  It does -- every pair of them.
  --
  -- The two lines above are the DATA half of a version switch and they are
  -- right: the overlay moves and the generated modules are evicted, so
  -- `data.generated.maps` is re-read off the new cache.  Art never goes
  -- through `require`.  It is loaded by PATH through Assets.image, and every
  -- version spells those paths identically -- "assets/generated/sprites/..."
  -- is the player on all of them -- so what the overlay redirects on disk the
  -- cache in front of it hands straight back from the game before.  The
  -- player kept Emerald's body, and the dialogue kept Emerald's glyph sheet,
  -- which is what "code instead of their text" is: FireRed's text codes
  -- indexed into Hoenn's font pages.
  --
  -- Assets.invalidate is exactly this flush and it already fans out to every
  -- downstream cache that was built from those images -- the map atlases and
  -- the loaded Maps holding them, the sprite sheets, the font pages, the HUD
  -- tiles, the battle art, the menu screens and the sound bank.  It had one
  -- caller, the mod loader, and a version switch is the same event: the files
  -- under those paths have changed.
  --
  -- After the mount, never before: it drops the cache, and a lookup between
  -- the two would refill it through the overlay that is on its way out.
  -- Unconditional, because a first boot has nothing cached and every
  -- invalidator is a table-drop.
  pcall(function()
    local dropped = require("src.render.Assets").invalidate()
    require("src.core.Logger").info(
      "version switch: dropped %s cached image(s) so the new cache's own art "
        .. "is loaded rather than the last game's",
      tostring(dropped))
  end)
  if love.window and love.window.setTitle then
    local Version = require("src.core.Version")
    love.window.setTitle(Version.title(
      GameVersion.info().displayName .. " (RetroRecomped)"))
  end
  BootTrace.mark("bootGame: Game.load begin")
  Game = require("src.core.Game")
  Game:load()
  BootTrace.mark("bootGame: Game.load complete")
  BootTrace.booted()
  if os.getenv("POKEPORT_AUTOPILOT") then
    autopilot = require("tests.autopilot")
  end
  local driverPath = os.getenv("POKEPORT_DRIVER")
  -- scripted runs only: POKEPORT_MUTE=1 silences them (master volume 0)
  if driverPath and os.getenv("POKEPORT_MUTE") == "1" and love.audio then
    pcall(love.audio.setVolume, 0)
  end
  if driverPath then
    local fn = assert(loadfile(driverPath))()
    driverCo = coroutine.create(fn)
  end
  -- After the two above are known: a scripted run drives the multiplier
  -- from love.update's loop, so the in-engine one must stay at 1 or the
  -- two would compound (10x10 = 100 steps per observation).
  Game.speedOverride = (autopilot or driverCo) and 1 or speedOverride
end

-- THE LAUNCHER, BUILT IN ONE PLACE.
--
-- love.load raises it at boot and the in-game menus raise it again on the way
-- out, and the two must agree about what a launcher is -- the Edit buttons on
-- a save row exist only because these opts are passed, and a second
-- construction that forgot them would quietly drop the editor.
local function openLauncher(forceImport)
  local RomImporter = require("src.import.RomImporter")
  Importer = RomImporter.new(function(version)
    Importer = nil
    bootGame(version)
  end, {
    launcher = true,
    forceImport = forceImport,
    onEditSave = openEditor,
    onEditMaps = openMapEditor,
    onEditTouchControls = openTouchControlsEditor,
  })
end

-- --play / --rom, once per frame until it is done (see launchRequest).  Waits
-- out whatever the launcher is busy with, plays the game when it is imported,
-- otherwise imports --rom through the same path a dropped file takes and plays
-- the result.  Anything else -- no copy, a refused dump, another game's ROM --
-- just leaves the player on the launcher with its own message.
local function serviceLaunchRequest()
  local req = launchRequest
  if not (req and Importer and Importer.launcher) then return end
  if Importer.workState == "working" then return end
  local version = req.version
  -- ach5: the names recomplauncher.json uses that are not a GameVersion of ours.
  -- Heart of Orre plays from Colosseum's import: its own slot list opens.
  local plus = version == "heartoforre"
  if plus then version = "colosseum" elseif version == "adventurered" then version = "adventure_red" end
  if version and Importer.ready[version] then
    launchRequest = nil
    if plus then require("src.ui.colosseum.plus.PlusPage").openFromArgs(Importer) return end -- ach5
    if version == "adventure_red" and Importer._sbOpenGame then Importer:_sbOpenGame(version) end -- ach5: its book opens on its own page only
    Importer:play(version)
    return
  end
  if req.rom and not req.started then
    req.started = true
    Importer:startPath(req.rom)
    return
  end
  if req.started and not version and Importer.workState == "complete"
      and Importer.completeVersion and Importer.ready[Importer.completeVersion] then
    launchRequest = nil
    Importer:play(Importer.completeVersion)
    return
  end
  launchRequest = nil
end

-- ...AND THE WAY BACK TO IT FROM A RUNNING GAME.
--
-- Until now the only exit a game offered was love.event.quit: EXIT GAME on
-- the main menu and QUIT GAME in the Gen 3 start menu both killed the
-- process, which on a launcher build is the wrong door -- the player wanted
-- the game list, not the desktop.
--
-- Nothing needs tearing down here beyond letting go of `Game`: bootGame is
-- already written to run twice in one process and does the whole job on the
-- way back IN (unmount the old cache overlay, evict the generated modules,
-- mount and reload), which is the same work whether the next pick is this
-- game or another one.  Doing it here as well would only mean doing it
-- twice, and would leave the launcher itself running with no data mounted.
--
-- The music is this side's business, though: it is playing right now, and
-- the launcher has its own.
local function returnToLauncher()
  require("src.core.GcPace").release()   -- Adventure Red paces the collector itself; everything else expects the normal one
  if Importer then return end
  pcall(function() require("src.core.Music").stop() end)
  -- The launcher's bottom-screen shelf starts fresh, and its canvas is not
  -- held across a whole play session.
  pcall(function() require("src.ui.LauncherSecondScreen").forget() end)
  autopilot, driverCo = nil, nil
  Game = nil
  pcall(function() require("src.achievements.Achievements").leave() end) -- ach1: write + close the session
  pcall(function() require("src.online.discord.Discord").leftGame() end) -- upd1: Discord stops saying "in <game>"
  -- The game's mods come off the engine before the launcher (and the plain-
  -- game backdrop it boots) runs on it, and before the next Play loads them
  -- again in this same process (src/mods/Loader.lua Loader.teardown).
  pcall(function() require("src.mods.Loader").teardown() end)
  openLauncher(false)
  -- ...AND WHERE IT ASKED TO LAND (HostShell.requestLauncher): HGSS's CONNECT
  -- TO POKeWALKER opens the Monster Walker, at that game's save picker unless
  -- one of its Pokemon is already out walking
  local req = require("src.core.HostShell").takeLauncherRequest()
  if req and req.section and Importer and Importer._sbGo then
    pcall(function()
      Importer:_sbGo(req.section)
      local wk = Importer.walker
      if req.section == "walker" and wk and req.version and not (wk.st and wk.st.walking) then
        wk.pickVersion, wk.panel = req.version, "pickSlot"
      end
    end)
  end
end

-- The game reaches this through HostShell, the way it already reaches the
-- process restart mods need (Game:restartWithMods).  Registered here because
-- main.lua owns `Importer` and nothing below it can.
require("src.core.HostShell").setLauncherHook(returnToLauncher)

-- Chunk level, not inside love.load: this is the earliest point Lua code of
-- ours runs with a writable save directory (conf.lua has already applied
-- t.identity by now).  So NO boot_trace.txt at all is itself a result -- it
-- means the failure was in conf.lua or below it in the engine, before any of
-- this file ran.
BootTrace.mark("main.lua chunk")

-- ------------------------------------------------------- boot failure report
-- What the player sees after a launch that died, INSTEAD of booting.
--
-- The trace and crash.txt only help if someone can read them, and on Android
-- nobody can: t.externalstorage puts the save directory under
-- Android/data/<package>/files/, and Android 11 closed that path to every
-- third-party file manager.  The app writes there fine and the player gets
-- "permission denied".  adb is the only other way out, and asking a player for
-- adb is asking them to give up.
--
-- So the report comes back through the screen.  Launch N dies; launch N+1
-- notices the trace has no "clean exit", shows it, and -- critically -- does
-- NOT run the boot path that just failed, so the report cannot be taken down
-- by the same crash.  A tap dismisses it and boots normally, so a one-off is
-- not a lock-out.
local bootReport = nil        -- { text = string, args = table }
local realLoad                -- forward declaration: the actual boot

local function drawBootReport()
  local w, h = love.graphics.getDimensions()
  love.graphics.clear(0.08, 0.09, 0.13)
  love.graphics.setColor(1, 0.55, 0.35)
  local pad = math.max(12, math.floor(w * 0.03))
  if not bootReport.font then
    -- Small, because a traceback on a phone is long and legibility here means
    -- "fits", not "looks nice".
    bootReport.font = love.graphics.newFont(math.max(9, math.floor(h / 62)))
  end
  love.graphics.setFont(bootReport.font)
  -- coordfix report: THE TAP ANSWERS AT ONCE. It used to run the whole boot
  -- from inside the input event, so the orange text stayed up until the
  -- launcher was built -- many seconds on a slow phone, for ever when the boot
  -- hung -- and looked as if the tap had done nothing (reported by players).
  -- Now the tap only sets `starting`; this frame is shown, then love.update boots.
  if bootReport.starting then
    bootReport.big = bootReport.big or love.graphics.newFont(math.max(18, math.floor(math.min(w, h) / 18)))
    love.graphics.setColor(0.9, 0.93, 1)
    love.graphics.setFont(bootReport.big)
    love.graphics.printf("Starting...", pad, math.floor(h * 0.42), w - pad * 2, "center")
    love.graphics.setColor(0.6, 0.7, 0.9)
    love.graphics.setFont(bootReport.font)
    love.graphics.printf("This can take a while on some devices.", pad,
      math.floor(h * 0.42) + bootReport.big:getHeight() * 1.6, w - pad * 2, "center")
    bootReport.shown = (bootReport.shown or 0) + 1
    return
  end
  love.graphics.printf(bootReport.text, pad, pad, w - pad * 2, "left")
  -- the way on, over the end of a long traceback, never under it
  bootReport.mid = bootReport.mid or love.graphics.newFont(math.max(13, math.floor(math.min(w, h) / 32)))
  local barH = math.floor(bootReport.mid:getHeight() * 2.4)
  love.graphics.setColor(0.13, 0.2, 0.34)
  love.graphics.rectangle("fill", 0, h - barH, w, barH)
  love.graphics.setColor(0.9, 0.93, 1)
  love.graphics.setFont(bootReport.mid)
  love.graphics.printf("TAP ANYWHERE OR PRESS A BUTTON TO CONTINUE", pad,
    h - barH + math.floor((barH - bootReport.mid:getHeight()) / 2), w - pad * 2, "center")
end

local function dismissBootReport()
  if bootReport.starting then return end
  bootReport.starting = true
  BootTrace.mark("boot report dismissed")
end

-- once a frame while the report is up: boots two frames after the tap (both
-- screen buffers show "Starting..." by then), and hears a finger or a button
-- that is simply DOWN, should a press event ever not arrive here
local function updateBootReport()
  if bootReport.starting then
    if (bootReport.shown or 0) < 2 then return end
    local args = bootReport.args
    bootReport = nil
    realLoad(args)
    if love.timer then love.timer.step() end -- the boot's length is no frame
    return
  end
  local down = false
  pcall(function()
    down = (love.touch and #love.touch.getTouches() > 0) or (love.mouse and love.mouse.isDown(1, 2)) or false
  end)
  -- held since before the report came up does not count: it must be let go first
  if not down then bootReport.free = true
  elseif bootReport.free then dismissBootReport() end
end

function love.load(args)
  pcall(function() require("src.core.LowMem").tune() end) -- lowmem1: a 4 GB phone / tablet collects sooner
  pcall(function() require("src.ui.online.DiscordToast").install() end) -- discord4: Discord ticking + the invite popup over every screen
  pcall(function() require("src.achievements.Overlay").install() end) -- ach1: the achievement engine's tick, popup and in-game list
  BootTrace.mark("love.load enter")
  GraphicsStack.install()
  pcall(function() require('src.core.SwitchAudioCheck').run() end)

  -- Teach SDL about the pads its built-in database misses (Switch Pro over
  -- Bluetooth, Joy-Cons, GameSir) before any joystick is opened, so they
  -- arrive as real gamepads with leftx/lefty instead of as raw numbered axes
  -- nothing was listening to.  See GamepadMap.loadMappings.
  pcall(function() require("src.core.GamepadMap").loadMappings() end)

  -- Before anything else, and before anything that could fail: did the last
  -- launch finish?  POKEPORT_NO_BOOT_REPORT=1 skips this for CI and scripted
  -- runs, which have no one to show it to and must not stop on it.
  --
  -- POKEPORT_PAYLOAD_MOUNTED skips it too, and that one is not an opt-out: it
  -- means we ARE the chainloaded payload and this love.load is the second one
  -- of a single launch (src/update/Boot.lua's chainload runs the payload's
  -- main.lua and then calls its love.load).  The bundled half already asked
  -- this question a few milliseconds ago, with the real previous trace in
  -- front of it.  Asking again diagnosed the launch in progress as a failed
  -- one -- an updated Android build opened with "PREVIOUS LAUNCH DID NOT
  -- FINISH" every single time, showing its own bundled prefix ending at
  -- "save identity".  BootTrace inherits the verdict across the handoff too,
  -- so this is belt and braces rather than the fix.
  if os.getenv("POKEPORT_NO_BOOT_REPORT") ~= "1"
     and not _G.POKEPORT_PAYLOAD_MOUNTED then
    local report = BootTrace.previousFailureReport()
    if report then
      BootTrace.mark("showing previous failure report")
      bootReport = { text = report, args = args }
      return
    end
  end
  return realLoad(args)
end

function realLoad(args)
  -- Before anything can shell out (update check, mod index, ROM picker),
  -- claim one hidden console on Windows so those children inherit it instead
  -- of each flashing their own cmd.exe window (#606).  No-op elsewhere.
  require("src.core.HostShell").hideHostConsole()
  BootTrace.mark("host console")

  -- Gen2Recomped used to share the LÖVE identity "pokemon-love2d" with the
  -- Gen 1 port, so both games wrote one save folder.  We own "Gen2Recomp"
  -- now; copy an existing player's saves across the first time.  Must run
  -- before Boot.run or anything else reads the save directory.
  pcall(function() require("src.core.SaveIdentity").migrateLegacy() end)
  BootTrace.mark("save identity")

  -- Self-updater boot shell: a fused build may mount and chainload a newer
  -- downloaded payload here.  True means it took over, so we must stop.  A
  -- dev / source checkout no-ops (see src/update/Boot.lua).
  local Boot = require("src.update.Boot")
  if Boot.run(args) then
    BootTrace.mark("payload chainloaded")
    return
  end
  BootTrace.mark("boot shell")

  local savePath, request
  for i, a in ipairs(args or {}) do
    if a == "--editor" then
      editorMode = true
    elseif a == "--developer" then
      _G.POKEPORT_DEV_MODE = true
    elseif a == "--save" and args[i + 1] and args[i + 1] ~= "" then
      savePath = args[i + 1]
    elseif a == "--speed" and tonumber(args[i + 1]) then
      speedOverride = tonumber(args[i + 1])
    -- one argument each (`--rom=<path>`, never `--rom <path>`), so a path
    -- with spaces stays whole
    elseif a:sub(1, 7) == "--play=" and a:sub(8) ~= "" then
      request = request or {}
      request.version = a:sub(8)
    elseif a:sub(1, 6) == "--rom=" and a:sub(7) ~= "" then
      request = request or {}
      request.rom = a:sub(7)
    end
  end
  love.graphics.setDefaultFilter("nearest", "nearest")

  -- Standalone editor.  A bare `--editor` run has no launcher behind it, so
  -- Close quits; --save points it at a specific file, otherwise it opens the
  -- default save path for POKEPORT_VERSION (Red unless overridden), whose
  -- cache has to be mounted before the editor's Data:load.
  if editorMode then
    local version = os.getenv("POKEPORT_VERSION") or "red"
    require("src.core.GameVersion").set(version)
    require("src.import.CacheFs").mountVersion(version)
    addEditorRequirePath()
    EditorApp = require("App")
    EditorApp.load(savePath, { version = version })
    return
  end

  local RomImporter = require("src.import.RomImporter")
  BootTrace.mark("RomImporter required")
  local forceImport = os.getenv("POKEPORT_FORCE_IMPORT") == "1"
  local importPath = os.getenv("POKEPORT_IMPORT_ROM")
  -- Scripted / headless runs pick their game from POKEPORT_VERSION (default
  -- Red); the launcher's per-column choice does not apply to them.
  local scriptedVersion = os.getenv("POKEPORT_VERSION") or "red"
  local ready = RomImporter.isReady(scriptedVersion)
  -- Scripted / headless runs have to reach the game with no human pressing
  -- Play: an autopilot, a frame driver, an import-only build step, or an
  -- explicit ROM path all bypass the interactive launcher and keep today's
  -- import-then-boot (or boot-straight-in) behavior.
  local scripted = os.getenv("POKEPORT_AUTOPILOT") or os.getenv("POKEPORT_DRIVER")
    or os.getenv("POKEPORT_IMPORT_ONLY") == "1" or importPath ~= nil

  if scripted then
    if forceImport or not ready then
      -- The importer detects the dropped/loaded ROM's version by SHA-1 and
      -- passes it to onComplete; boot that version.
      Importer = RomImporter.new(function(version)
        if os.getenv("POKEPORT_IMPORT_ONLY") == "1" then
          love.event.quit()
          return
        end
        Importer = nil
        bootGame(version or scriptedVersion)
      end)
      if importPath then Importer:startPath(importPath) end
      return
    end
    bootGame(scriptedVersion)
    return
  end

  -- Interactive: the launcher always runs.  Red, Blue, and Yellow are each
  -- live: a column shows Play when that game's ROM is already imported, or
  -- Choose ROM / drag-drop when it is not.  Any dropped .gb is routed by its
  -- SHA-1 (GameVersion.forSha1); pressing Play boots that game.  Edit on a
  -- save row opens the bundled editor on that slot (openEditor).
  BootTrace.mark("launcher: constructing")
  openLauncher(forceImport)
  -- only the interactive launcher takes --play / --rom (see serviceLaunchRequest)
  launchRequest = request
  BootTrace.mark("launcher: ready")
  BootTrace.booted()
end

-- THE MONSTER WALKER'S PASSIVE WATTS (src/pokewalker/WalkerEconomy.lua): 5 W
-- an hour while the app is open, in the launcher or in a game alike, so the
-- time is fed here, ahead of the hand-off to either. pcall'd: never this
-- frame's problem.
local walkerEconomy
local function walkerTick(fn, ...)
  if walkerEconomy == false then return end
  if not walkerEconomy then
    local ok, E = pcall(require, "src.pokewalker.WalkerEconomy")
    walkerEconomy = ok and E or false
    if not ok then return end
  end
  pcall(walkerEconomy[fn], ...)
end

function love.update(dt)
  -- Unwind anything the previous frame left on the graphics stack before this
  -- one starts building on top of it.
  do
    local close = FrameProfile.section("  update: graphics stack drain")
    GraphicsStack.drain()
    close()
  end
  -- The report deliberately runs nothing else: the boot path it is reporting on
  -- is the code that just died.
  if bootReport then return updateBootReport() end -- coordfix report
  walkerTick("tick", dt)
  if editorMode then return EditorApp.update(dt) end
  if TouchEditor then return TouchEditor.update(dt) end
  if launchRequest then serviceLaunchRequest() end
  if Importer then return Importer:update(dt) end

  -- Scripted runs (autopilot / POKEPORT_DRIVER) observe and act exactly
  -- once per Game:update, so they must keep a 1:1 relationship with the
  -- logic step.  Fast-forwarding them by scaling the step inside
  -- Game:update would run N steps per observation: a held direction walks
  -- through all N, the player slides past the waypoint, and the script
  -- re-plans from an overshot cell.  So iterate the whole act+step loop
  -- instead -- same script, just more of it per rendered frame.
  local iterations = scriptedIterations()

  if autopilot then
    for _ = 1, iterations do
      autopilot.update()
      Game:update(1 / 60) -- deterministic stepping for the autopilot
    end
    return
  end
  if driverCo then
    for _ = 1, iterations do
      local ok, err = coroutine.resume(driverCo, Game)
      if not ok then
        print("driver error: " .. tostring(err))
        love.event.quit(1)
        return
      end
      if coroutine.status(driverCo) == "dead" then
        love.event.quit()
        return
      end
      Game:update(1 / 60)
    end
    return
  end
  -- Game is nil until a ROM has been imported and Play pressed, and it is nil
  -- again for any window in which neither the launcher nor the game owns the
  -- frame: while the boot report is up, after Boot.run chainloads a payload,
  -- and between the launcher clearing Importer and bootGame assigning Game.
  -- Android delivers focus/visible events during all of those, so an
  -- unguarded dereference here is not a theoretical race -- it is
  -- "attempt to index upvalue 'Game' (a nil value)" a second after launch.
  if not Game then return end
  Game:update(dt)
end

-- THE LAUNCHER'S OWN BOTTOM SCREEN.
--
-- Reported from play: "its still not detecting the second screen on the ayn
-- thor ... maybe the launcher itself has to intialize with it". It does, and
-- this is the line that was missing: `SecondScreen.flush` was called only from
-- `Game:draw`, and every branch of `love.draw` below returns before reaching
-- it while the launcher, an editor or the boot report owns the window. So no
-- frame was ever sent to the panel until a cartridge was running -- which
-- looks exactly like a second display that was never detected.
--
-- Inert unless a real second display is attached: see LauncherSecondScreen.
local function drawSecondPanel()
  -- A running game draws its own bottom screen and flushes it at the end of
  -- Game:draw, which is where the readback belongs. This is only for the
  -- frames that never get there.
  if Game then return end
  local ok, LSS = pcall(require, "src.ui.LauncherSecondScreen")
  if ok and LSS and LSS.tick then pcall(LSS.tick, Importer) end
end

function love.draw()
  GraphicsStack.drain()
  if bootReport then return drawBootReport() end
  if editorMode then EditorApp.draw() return drawSecondPanel() end
  if TouchEditor then TouchEditor.draw() return drawSecondPanel() end
  if Importer and os.getenv("POKEPORT_LAUNCHER_CAPTURE") then
    -- DEV CAPTURE (tools/launcher_capture.ps1): render the launcher offscreen
    -- on a chosen tab at the window's size, save timed frames (scrolling and
    -- pressing Play on the way), then quit before the game boots.  Off unless
    -- the env var is set; works with the display asleep.
    if not launcherCapture then
      local sw, sh = (os.getenv("POKEPORT_LAUNCHER_SIZE") or ""):match("^(%d+)x(%d+)$")
      if sw then love.window.setMode(tonumber(sw), tonumber(sh), { resizable = true }) end
    end
    launcherCapture = launcherCapture or { t0 = love.timer.getTime(), done = {} }
    local C = launcherCapture
    local w, h = love.graphics.getDimensions()
    local t = love.timer.getTime() - C.t0
    if not C.canvas or C.canvas:getWidth() ~= w or C.canvas:getHeight() ~= h then
      C.canvas = love.graphics.newCanvas(w, h)
    end
    local tab = os.getenv("POKEPORT_LAUNCHER_TAB")
    if tab and tab ~= "" and Importer.tab ~= tab and not C.tabSet then
      C.tabSet = true
      Importer:_selectTab(tab)
    end
    -- the launcher's rounded cards clip through the stencil buffer
    love.graphics.setCanvas({ C.canvas, stencil = true })
    love.graphics.clear(0, 0, 0, 1)
    Importer:draw()
    love.graphics.setCanvas()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(C.canvas)
    local dir = os.getenv("POKEPORT_LAUNCHER_CAPTURE")
    local function save(name)
      local fh = io.open(dir .. "/" .. name .. ".png", "wb")
      if fh then fh:write(C.canvas:newImageData():encode("png"):getString()); fh:close() end
    end
    local function at(sec, key, fn)
      if t >= sec and not C.done[key] then C.done[key] = true fn() end
    end
    at(3, "idle", function() save("launcher_idle") end)
    at(3.2, "scroll", function()
      if Importer.wheelmoved then
        love.mouse.setPosition(math.floor(w * 0.3), math.floor(h * 0.7))
        Importer:wheelmoved(0, -6)
      end
    end)
    at(3.8, "scrolled", function() save("launcher_scrolled") end)
    at(4.0, "unscroll", function() if Importer.wheelmoved then Importer:wheelmoved(0, 12) end end)
    at(4.4, "press", function() Importer:play(Importer.tab) end)
    at(4.65, "opening", function() save("launcher_opening") end)
    at(4.95, "open", function()
      save("launcher_open")
      love.event.quit(0)
    end)
    return drawSecondPanel()
  end
  -- TV / CAST = TOP: the frame is drawn into a canvas, a copy goes to the
  -- cast display, and the phone gets its own picture (src/render/CastTop.lua).
  -- Inert -- one cached boolean -- unless TOP is live.
  local okCast, CastTop = pcall(require, "src.render.CastTop")
  if Importer then
    local cast = okCast and CastTop.begin(nil)
    Importer:draw()
    if cast then CastTop.finish(nil, cast) end
    return drawSecondPanel()
  end

  if not Game then return drawSecondPanel() end
  local cast = okCast and CastTop.begin(Game)
  -- a driver's capture frame is drawn offscreen (a minimized window reads
  -- back black): src/render/FrameCapture129.lua
  local capTok = Game.capturePath and not cast and require("src.render.FrameCapture129").begin() or nil
  Game:draw()
  if capTok then
    local path = Game.capturePath
    Game.capturePath = nil
    require("src.render.FrameCapture129").finish(capTok, path)
  end
  if cast then CastTop.finish(Game, cast) end
  -- frame capture requested by a driver
  if Game.capturePath then
    local path = Game.capturePath
    Game.capturePath = nil
    love.graphics.captureScreenshot(function(imagedata)
      local fd = imagedata:encode("png")
      local f = io.open(path, "wb")
      if f then
        f:write(fd:getString())
        f:close()
      end
    end)
  end
end

function love.keypressed(key, scancode, isrepeat)
  if bootReport then return dismissBootReport() end
  if editorMode then return EditorApp.keypressed(key) end
  if TouchEditor then return TouchEditor.keypressed(key) end
  if Importer then return Importer:keypressed(key) end
  if not Game then return end
  Game:keypressed(key)
end

function love.keyreleased(key)
  if editorMode or TouchEditor then return end
  if Importer then return end
  if not Game then return end
  Game:keyreleased(key)
end

-- The editor gets the pad events too.
--
-- These handlers all began with `if editorMode ... then return end`, which was
-- written when the editor was a desktop-only tool reached by `love . --editor`
-- and a mouse was a given.  It is now reachable from the launcher on every
-- platform, including two with no pointer at all: on the Switch the editor
-- opened, drew, and then ignored every button, stick and D-pad input the
-- console can produce -- the only way out was to kill the app.  The launcher
-- already solves this with a virtual cursor (RomImporter:_activatePadCursor);
-- the editor now has the same one, and these forwards are what feed it.
function love.gamepadpressed(joystick, button)
  -- and the dismissal that matters on the Switch.
  if bootReport then return dismissBootReport() end
  if TouchEditor then return end
  if editorMode then
    if EditorApp.gamepadpressed then return EditorApp.gamepadpressed(button) end
    return
  end
  if Importer then return Importer:gamepadpressed(joystick, button) end
  if not Game then return end
  Game:gamepadpressed(joystick, button)
end

function love.gamepadreleased(joystick, button)
  if TouchEditor then return end
  if editorMode then
    if EditorApp.gamepadreleased then return EditorApp.gamepadreleased(button) end
    return
  end
  if Importer then return Importer:gamepadreleased(joystick, button) end
  if not Game then return end
  Game:gamepadreleased(joystick, button)
end

function love.gamepadaxis(joystick, axis, value)
  if TouchEditor then return end
  if editorMode then
    if EditorApp.gamepadaxis then return EditorApp.gamepadaxis(axis, value) end
    return
  end
  if Importer then return Importer:gamepadaxis(joystick, axis, value) end
  if not Game then return end
  Game:gamepadaxis(joystick, axis, value)
end

function love.joystickpressed(joystick, button)
  if bootReport then return dismissBootReport() end
  if TouchEditor then return end
  if editorMode then
    if EditorApp.joystickpressed then
      return EditorApp.joystickpressed(joystick, button)
    end
    return
  end
  if Importer then return Importer:joystickpressed(joystick, button) end
  if not Game then return end
  Game:joystickpressed(joystick, button)
end

function love.joystickreleased(joystick, button)
  if editorMode or TouchEditor then return end
  if Importer then return Importer:joystickreleased(joystick, button) end
  if not Game then return end
  Game:joystickreleased(joystick, button)
end

function love.joystickaxis(joystick, axis, value)
  if TouchEditor then return end
  if editorMode then
    if EditorApp.joystickaxis then
      return EditorApp.joystickaxis(joystick, axis, value)
    end
    return
  end
  if Importer then return Importer:joystickaxis(joystick, axis, value) end
  if not Game then return end
  Game:joystickaxis(joystick, axis, value)
end

function love.joystickhat(joystick, hat, direction)
  if TouchEditor then return end
  if editorMode then
    if EditorApp.joystickhat then
      return EditorApp.joystickhat(joystick, hat, direction)
    end
    return
  end
  if Importer then return Importer:joystickhat(joystick, hat, direction) end
  if not Game then return end
  Game:joystickhat(joystick, hat, direction)
end

function love.joystickadded(joystick)
  if editorMode or TouchEditor or Importer then return end
  if not Game then return end
  if Game.joystickadded then Game:joystickadded(joystick) end
end

function love.joystickremoved(joystick)
  if editorMode or TouchEditor then return end
  if Importer then return end
  if not Game then return end
  Game:joystickremoved(joystick)
end

-- f is true on focus gained, false on focus lost (e.g. alt-tab). A held
-- direction's key-up can be delivered to the OS instead of the game while
-- unfocused, so reset input on either transition rather than trust it.
function love.focus(f)
  if bootReport then return end
  -- a phone stops the frames in the background: the walker credits the gap
  walkerTick("focus", f)
  if editorMode or TouchEditor then return end
  if Importer then
    if Importer.focus then Importer:focus(f) end
    return
  end
  if not Game then return end
  Game:focus(f)
end

-- v is true when the window becomes visible again, false on minimize.
function love.visible(v)
  if bootReport then return end
  if editorMode or TouchEditor then return end
  if Importer then return end
  if not Game then return end
  Game:visible(v)
end

function love.touchpressed(id, x, y, dx, dy, pressure)
  -- The dismissal that matters on a phone: there is no keyboard behind this.
  if bootReport then return dismissBootReport() end
  -- Android supplies both the pointer coordinates and pinch contacts here;
  -- iOS keeps its synthesized mouse selection path alongside pinch gestures.
  if editorMode then
    if EditorApp.touchpressed then EditorApp.touchpressed(id, x, y) end
    return
  end
  if TouchEditor then
    -- iOS synthesizes mousepressed for the primary touch (same as the
    -- launcher); Android drives the editor through love.touch directly.
    if love.system.getOS() == "iOS" then return end
    return TouchEditor.touchpressed(id, x, y)
  end
  if Importer then return Importer:touchpressed(id,x,y,dx,dy,pressure) end
  if not Game then return end
  Game:touchpressed(id, x, y)
end

function love.touchmoved(id, x, y, dx, dy, pressure)
  if editorMode then
    if EditorApp.touchmoved then EditorApp.touchmoved(id, x, y) end
    return
  end
  if TouchEditor then
    if love.system.getOS() == "iOS" then return end
    return TouchEditor.touchmoved(id, x, y)
  end
  if Importer then return Importer:touchmoved(id,x,y,dx,dy,pressure) end
  if not Game then return end
  Game:touchmoved(id, x, y)
end

function love.touchreleased(id, x, y, dx, dy, pressure)
  if editorMode then
    if EditorApp.touchreleased then EditorApp.touchreleased(id, x, y) end
    return
  end
  if TouchEditor then
    if love.system.getOS() == "iOS" then return end
    return TouchEditor.touchreleased(id, x, y)
  end
  if Importer then return Importer:touchreleased(id,x,y,dx,dy,pressure) end
  if not Game then return end
  Game:touchreleased(id, x, y)
end

function love.wheelmoved(x, y)
  if editorMode then
    if EditorApp.wheelmoved then return EditorApp.wheelmoved(x, y) end
    return
  end
  if TouchEditor then return end
  if Importer then return end
  if not Game then return end
  Game:wheelmoved(x, y)
end

function love.mousepressed(x, y, button, istouch)
  if bootReport then return dismissBootReport() end
  if TouchEditor then
    -- Android primary touch already arrived via love.touchpressed; a second
    -- mouse path would double-fire Done / begin a second drag.
    if love.system.getOS() == "Android" then return end
    return TouchEditor.mousepressed(x, y, button)
  end
  if Importer then
    -- Native touch callbacks own the complete gesture on Android and iOS.
    -- Keep real USB/Bluetooth mouse input working on either platform.
    if istouch then return end
    return Importer:mousepressed(x, y, button)
  end
  if editorMode and EditorApp.mousepressed then
    -- Android editors use their touch pointer directly, including its position.
    if istouch and love.system.getOS() == "Android" then return end
    return EditorApp.mousepressed(x, y, button)
  end
  if Game and (mouseTouch or Game:hasPointerScreen()) and button == 1 and not istouch then
    Game:touchpressed("mouse", x, y)
  end
  -- round 102: a host that binds mouse buttons (the Zelda runtime's CONTROLS)
  if Game and Game.mouseButton and not istouch then pcall(Game.mouseButton, Game, button, true) end
end

function love.mousereleased(x, y, button, istouch)
  if TouchEditor then
    if love.system.getOS() == "Android" then return end
    return TouchEditor.mousereleased(x, y, button)
  end
  if Importer then return end
  if editorMode and EditorApp.mousereleased then
    return EditorApp.mousereleased(x, y, button)
  end
  if Game and Game.mouseButton and not istouch then pcall(Game.mouseButton, Game, button, false) end   -- round 102
  if mouseTouch then
    if Game and button == 1 then pcall(function() Game:touchreleased("mouse", x, y) end) end
    return
  end
  -- the press and the drag of an interactive lower screen (Pokétch, PC box,
  -- touch menus) reach Game:touchpressed / touchmoved above; the release has to
  -- as well, or a desktop click never lets go of what it pressed
  if Game and button == 1 and not istouch and Game.hasPointerScreen and Game:hasPointerScreen() then
    pcall(function() Game:touchreleased("mouse", x, y) end)
  end
  if Game and Game.mousereleased and not istouch then
    Game:mousereleased(x, y, button, istouch)
  end
  if Game and Game.recenterLookPointer and not istouch then
    Game:recenterLookPointer()
  end
end

function love.mousemoved(x, y, dx, dy, istouch)
  -- FREE-CAMERA LOOK FIRST, and only when one is up: `Game:cameraLook`
  -- answers false on every other map and camera, so the touch path below
  -- keeps every case it had. Warp back to centre after a real look so the
  -- pointer never sits on the window edge (where dx/dy become zero).
  if Game and Game.lookWarping then
    Game.lookWarping = false
    return
  end
  if Game and not istouch and not (editorMode or Importer or TouchEditor)
     and not Game:hasPointerScreen()
     and Game.cameraLook and Game:cameraLook(dx, dy) then
    if ((dx or 0) ~= 0 or (dy or 0) ~= 0) and Game.recenterLookPointer then
      Game:recenterLookPointer()
    end
    return
  end
  if TouchEditor then
    if love.system.getOS() == "Android" then return end
    return TouchEditor.mousemoved(x, y)
  end
  if editorMode then
    if not istouch and EditorApp.mousemoved then EditorApp.mousemoved(x, y, dx, dy) end
    return
  end
  if Importer then return end
  if Game and not istouch and (mouseTouch or Game:hasPointerScreen()) and love.mouse.isDown(1) then
    Game:touchmoved("mouse", x, y)
  end
end

function love.textinput(text)
  if TouchEditor then return end
  if Importer then return Importer:textinput(text) end
  if editorMode and EditorApp.textinput then
    return EditorApp.textinput(text)
  end
  if Game then Game:textinput(text) end
end

-- Write every Lua error to a file before showing it.
--
-- On desktop the blue error screen IS the bug report -- you read it and you
-- know.  On Android and the Switch you cannot: the app closes, and the
-- traceback only ever existed in logcat or on a screen that was up for a
-- second.  Appending it to the save directory puts it somewhere a player can
-- actually reach: on Android that folder is the app's external-files
-- directory, browsable in any file manager under
-- Android/data/<package>/files/crash.txt, no USB and no adb.
--
-- Deliberately additive: the default handler still runs afterwards, so
-- desktop behaviour is unchanged.
--
-- AND the app must never disappear without saying why.  "It shows for a second
-- and closes, with no error" is not evidence of a native crash -- it is what an
-- ORDINARY Lua error looks like here, because of how LOVE's own boot code is
-- written.  From the engine vendored in this repo:
--
--   boot.lua        func = handler(...)   ...   while func do ... end   return 1
--   callbacks.lua   function love.errhand(msg)
--                     if not love.window or not love.graphics or not love.event
--                       then return end                      -- returns NIL
--                     if not love.graphics.isCreated() ... then
--                       local success, status = pcall(love.window.setMode, 800, 600)
--                       if not success or not status then return end   -- NIL
--
-- The error handler is expected to RETURN THE ERROR SCREEN'S main loop.  Every
-- one of those bare `return`s hands back nil, and boot.lua's `while func do`
-- then falls straight through to `return 1`: the process ends, having drawn
-- nothing.  Worse, boot.lua's deferErrhand sets `inerror = true` before calling
-- the handler, so if drawing the error screen ITSELF errors -- one nil index in
-- setMode, isCursorSupported, setNewFont -- the second error is routed to
-- error_printer, which prints to stdout (logcat, invisible on a phone) and also
-- returns nil.  Same silent exit.
--
-- So: write the traceback to a file the player can reach, and then guarantee a
-- visible screen even when the stock handler bails.  A crash that leaves NO
-- crash.txt AND no screen is then genuinely below Lua.
local defaultErrorHandler = love.errorhandler or love.errhand

-- Last-resort error screen: no fonts we did not just create, no modules beyond
-- graphics/event, no reliance on anything the failed frame left behind.  Draws
-- the traceback and waits, so the message can be read (and photographed) on a
-- device with no console and no file manager to hand.
local function minimalErrorScreen(text)
  if not (love.graphics and love.event) then return nil end
  local ok = pcall(function()
    love.graphics.reset()
    love.graphics.setNewFont(14)
    love.graphics.setBackgroundColor(0.35, 0.06, 0.06)
  end)
  if not ok then return nil end
  return function()
    if love.event then
      love.event.pump()
      for name, a in love.event.poll() do
        if name == "quit" then return 1 end
        if name == "keypressed" and (a == "escape" or a == "q") then return 1 end
      end
    end
    if love.graphics and love.graphics.isActive() then
      love.graphics.origin()
      love.graphics.clear(0.35, 0.06, 0.06)
      love.graphics.setColor(1, 1, 1)
      local w = love.graphics.getWidth()
      love.graphics.printf(text, 20, 20, math.max(120, w - 40), "left")
      love.graphics.present()
    end
    if love.timer then love.timer.sleep(0.02) end
  end
end

function love.errorhandler(msg)
  -- andimp1: a "module ... not found" for a file that IS in the build means the
  -- game archive vanished while mounted (src/core/SourceHealth.lua -- Android
  -- purging <cache>/game.love).  Say so in front of the trace, on screen and in
  -- crash.txt.  Only the copy loaded at boot is used: nothing is required here.
  local SH = package.loaded["src.core.SourceHealth"]
  if type(SH) == "table" and SH.explain then
    local okE, why = pcall(SH.explain, tostring(msg))
    if okE and why then msg = why .. "\n\n" .. tostring(msg) end
  end
  local trace = "RetroRecomped error\n\n" .. tostring(msg)
  pcall(function()
    local parts = {
      "---- " .. tostring(os.date and os.date("%Y-%m-%d %H:%M:%S") or "?") .. " ----",
      "os: " .. tostring(love.system and love.system.getOS and love.system.getOS() or "?"),
      "fused: " .. tostring(love.filesystem.isFused and love.filesystem.isFused()),
    }
    local okv, Version = pcall(require, "src.core.Version")
    if okv and Version then parts[#parts + 1] = "engine: " .. tostring(Version.engine) end
    parts[#parts + 1] = ""
    parts[#parts + 1] = debug.traceback(tostring(msg), 2)
    parts[#parts + 1] = ""
    trace = table.concat(parts, "\n")
    love.filesystem.append("crash.txt", trace .. "\n")
  end)
  -- Also into the boot trace, so the breadcrumb file ends with the reason and
  -- not merely with the last stage that succeeded.
  pcall(function() BootTrace.mark("ERROR " .. tostring(msg)) end)
  -- Colosseum (story56): queued save writes are complete copies - they land before the process can end
  if package.loaded["src.colosseum.field.QuitFlush56"] then pcall(package.loaded["src.colosseum.field.QuitFlush56"].crashFlush) end -- story56

  -- ...and DRAIN THE LOG, which this handler has been documented as doing
  -- since the logger was written and has never actually done.  Logger buffers
  -- to 64 lines before it touches the disk, so a launch that ends in an error
  -- before reaching that many -- which is most of them, and every short one --
  -- left log.txt empty and the reason for the crash only in memory.  Nothing
  -- else in the tree called this.
  pcall(function() require("src.core.Logger").flush() end)

  -- The stock handler first, so desktop keeps the screen everyone knows.  It is
  -- pcall'd because it is exactly the thing that can fail here, and a raise
  -- inside it would otherwise be the second error that ends the process.
  if defaultErrorHandler then
    local ok, stepper = pcall(defaultErrorHandler, msg)
    if ok and stepper then return stepper end
  end
  return minimalErrorScreen(trace)
end

-- A thread that dies must not take the game with it.
--
-- LÖVE's DEFAULT love.threaderror re-raises on the main thread, so an error
-- inside any worker is a hard crash of the whole app a frame or two later.
-- RomImporter starts the update check behind a pcall with the comment "a
-- broken or absent updater can never take the launcher down with it" -- but
-- pcall only guards Check.start(), not what the thread does afterwards, so
-- that intent was not actually being met.  The same applies to the audio
-- chip worker.
--
-- Nothing here is load-bearing enough to be worth a crash: the updater just
-- stops offering updates, and the launcher keeps running.  Log it and carry
-- on.
function love.threaderror(thread, errorstring)
  local Logger = package.loaded["src.core.Logger"]
  local msg = "thread error: " .. tostring(errorstring)
  if Logger and Logger.warn then Logger.warn("%s", msg) else print(msg) end
  pcall(function()
    love.filesystem.append("crash.txt",
      "---- thread error ----\n" .. tostring(errorstring) .. "\n\n")
  end)
end

-- lowmem1: Android / iOS say memory runs out (the player's phone would close the app next)
function love.lowmemory() pcall(function() require("src.core.LowMem").low() end) end

function love.quit()
  if editorMode and EditorApp.quit then
    return EditorApp.quit() -- return true to abort quit
  end
  walkerTick("quit")
  pcall(function() local Ach = package.loaded["src.achievements.Achievements"]; if Ach then Ach.leave() end end) -- ach1: the last unlock reaches the disk
  -- Colosseum (story56): the running game's own quit (its saves), then every queued save write waited for and the
  -- writer threads joined - LOVE does not wait for a running thread at exit, so queued saves were cut (a lost slot)
  if package.loaded["src.colosseum.field.QuitFlush56"] then pcall(package.loaded["src.colosseum.field.QuitFlush56"].processQuit) end -- story56
  -- let go of the "save open in a running game" markers (SaveData.closeOpen),
  -- so the launcher's Pokewalker in a later run is not told to wait
  pcall(function()
    local SD = package.loaded["src.core.SaveData"]
    if SD and SD.closeOpen then SD.closeOpen() end
  end)
  -- Marks the trace as an orderly shutdown.  A trace that ends mid-boot with
  -- no "clean exit" and no crash.txt beside it is the signature of a native
  -- abort rather than a Lua error -- which is exactly the distinction that is
  -- otherwise invisible on a phone.
  BootTrace.finish()
  pcall(function()
    require("src.core.DiscordPresence").shutdown()
  end)
  -- give the router back any port a link session asked it to open (UPnP /
  -- NAT-PMP / PCP, src/online/net/PortMap.lua); bounded, and only when a
  -- session ever loaded the module
  if package.loaded["src.online.net.PortMap"] then
    pcall(package.loaded["src.online.net.PortMap"].releaseAll, 1.5)
  end
  -- LOVE waits for every live love.thread before the process exits, and both
  -- background workers idle in a loop that only a "quit" command breaks, so
  -- without this the process outlived the window and the next launch re-entered
  -- the dead one instead of starting fresh (#339)
  if package.loaded["src.core.ChipAudio"] then
    pcall(package.loaded["src.core.ChipAudio"].shutdown)
  end
  -- the launcher's Link Hub thread (src/online/LauncherHub.lua): stop it and
  -- give the router its ports back
  if package.loaded["src.online.LauncherHub"] then
    pcall(package.loaded["src.online.LauncherHub"].shutdown, 2.5)
  end
  if package.loaded["src.update.Check"] then
    pcall(package.loaded["src.update.Check"].shutdown)
  end
  if package.loaded["src.translation.Service"] then
    pcall(package.loaded["src.translation.Service"].shutdown)
  end
end

function love.filedropped(file)
  if editorMode and EditorApp and EditorApp.filedropped then
    return EditorApp.filedropped(file)
  end
  if Importer then Importer:filedropped(file) end
end

local function pacingEnabled()
  if os.getenv("POKEPORT_AUTOPILOT") then return false end
  if os.getenv("POKEPORT_DRIVER") then return false end
  if os.getenv("POKEPORT_IMPORT_ONLY") == "1" then return false end
  return true
end

function love.run()
  BootTrace.mark("love.run enter")
  if love.load then love.load(love.arg.parseGameArguments(arg), arg) end
  BootTrace.mark("love.load returned")

  -- don't let love.load's cost land in the first frame's dt
  if love.timer then love.timer.step() end

  local FrameCap = require("src.core.FrameCap")
  local FramePacer = require("src.core.FramePacer")
  local precisePacing = love.system and love.system.getOS
    and love.system.getOS() == "Windows" or false
  local paced = pacingEnabled()
  -- The deadline the next present() should not beat.  Carried forward one
  -- budget per frame so pacing stays even instead of drifting with the
  -- per-frame sleep-granularity jitter.
  local nextFrame = love.timer and love.timer.getTime() or 0
  local dt = 0
  -- launcherpower1: THE LAUNCHER'S IDLE MODE (src/core/LauncherIdle.lua). While
  -- the launcher owns the window it decides per pass whether to update and/or
  -- draw, and how long to sleep; a game, an editor or the boot report runs the
  -- loop exactly as before.
  local okIdle, LauncherIdle = pcall(require, "src.core.LauncherIdle")
  if not okIdle then LauncherIdle = nil end
  local function launcherIdle()
    if not (LauncherIdle and paced and love.timer) then return nil end
    local owns = Importer ~= nil and not editorMode and not TouchEditor and not bootReport
    LauncherIdle.own(owns)
    if owns and LauncherIdle.enabled() then return LauncherIdle end
    return nil
  end

  return function()
    local LI = launcherIdle() -- launcherpower1
    -- process events
    if love.event then
      love.event.pump()
      for name, a, b, c, d, e, f in love.event.poll() do
        if LI then LI.event(name, a, b, c) end -- launcherpower1
        if name == "quit" then
          if not love.quit or not love.quit() then
            -- Android keeps the process and its task alive after LOVE's own
            -- teardown, so the relaunched task re-enters an activity whose
            -- native main already returned; end the process outright once the
            -- love.quit hook has run (#339)
            if love.system and love.system.getOS() == "Android" then
              os.exit(a or 0)
            end
            return a or 0
          end
        end
        love.handlers[name](a, b, c, d, e, f)
      end
    end

    -- launcherpower1: an idle launcher pass may skip the update and/or the
    -- frame; the clock is stepped only on an update, so the next dt covers
    -- the gap
    local doUpdate, doDraw = true, true
    if LI then doUpdate, doDraw = LI.frame(love.timer.getTime()) end

    -- update dt
    if love.timer and doUpdate then dt = love.timer.step() end

    -- call update and draw
    --
    -- THE THREE TOP-LEVEL SECTIONS OF A FRAME, and the reason they are here
    -- rather than deeper: a report that named only the engine's own draw left
    -- half the frame unaccounted for (214 ms/frame, of which draw was 93 and
    -- the logic step 11), and half a frame is not a hint.  `present` is the
    -- one that matters most on a heavy scene: the driver blocks there waiting
    -- for work queued earlier, so a big number here means the GPU is the
    -- limit and a big `update`/`draw` means the CPU is.
    -- upd6: a frame that holds the window for 250 ms or more says so in
    -- boot_trace.txt and log.txt (which half, how long, which frame): "Not
    -- Responding" at launch used to leave no trace of where it was spent
    local slowT0 = love.timer and love.timer.getTime() or 0
    if love.update and doUpdate then -- launcherpower1
      local closeU = FrameProfile.section("update: whole frame")
      love.update(dt)
      closeU()
    end
    if love.timer then
      local u = (love.timer.getTime() - slowT0) * 1000
      if u >= 250 then BootTrace.mark(("slow update %d ms (after frame %d)"):format(math.floor(u), Frames.n or -1)) end
      slowT0 = love.timer.getTime()
    end

    if doDraw and love.graphics and love.graphics.isActive() then -- launcherpower1
      love.graphics.origin()
      love.graphics.clear(love.graphics.getBackgroundColor())
      if love.draw then love.draw() end
      if love.timer then
        local d = (love.timer.getTime() - slowT0) * 1000
        if d >= 250 then BootTrace.mark(("slow draw %d ms"):format(math.floor(d))) end
      end
      pcall(require("src.core.GfxStack").beforePresent) -- canvasleak1: a canvas left set would stop the game here
      local closeP = FrameProfile.section("present (GPU wait / vsync)")
      love.graphics.present()
      closeP()
    end
    -- Counted after present, so a frame in the trace means a frame that was
    -- actually put on screen.  Thins out fast (see BootTrace.frame): the
    -- interesting range for a launch that dies "about a second in" is frames
    -- 1..60, and past that the trace only needs to prove it kept running.
    if doDraw then -- launcherpower1: an idle pass put no frame on screen
    BootTrace.frame()
    -- ...and the counter a mod keys per-frame work off, bumped here because
    -- here is where a frame demonstrably happened (see src/core/Frames.lua).
    Frames.tick()
    end

    -- A LOG THAT IS TRUE WHEN SOMEBODY READS IT.
    --
    -- Logger buffers 64 lines before it touches the disk, which is right for
    -- the frame and wrong for the way a log is actually collected: a player
    -- copies log.txt while the game is still running, and the last thing that
    -- happened -- the diagnostic they were asked to reproduce -- is still in
    -- the buffer.  Three rounds of this session were spent reading a log that
    -- stopped mid-sentence.
    --
    -- Once a second, against the wall clock rather than a frame count, so a
    -- game at 4 fps flushes as often as one at 120.  Empty buffer, no write.
    if love.timer then
      local nowSec = love.timer.getTime()
      if nowSec - lastLogFlush >= 1 then
        lastLogFlush = nowSec
        require("src.core.Logger").flush()
      end
    end

    -- launcherpower1: an idle launcher sleeps until its next pass is due (in
    -- POLL slices, so input is picked up promptly) instead of pacing frames
    local idleSleep = LI and LI.sleepFor(love.timer.getTime()) or 0
    if idleSleep > 0 then
      love.timer.sleep(idleSleep)
      nextFrame = love.timer.getTime()
    elseif LI and not doDraw then
      -- a pass that drew nothing: no frame budget to pace
      nextFrame = love.timer.getTime()
    elseif love.timer then
      if paced then
        -- Sleep out the remainder of the frame budget, measured from the
        -- carried deadline. Yield most of it once, then finish precisely;
        -- repeated 1ms OS sleeps caused long walking frames on Windows.
        -- vsync is untouched: when it already paces slower
        -- than the cap the remainder is <= 0 and this rounds to a no-op.
        local budget = 1 / FrameCap.current
        nextFrame = nextFrame + budget
        local now = love.timer.getTime()
        -- A stall (alt-tab, a GC pause, a blocked import) can leave the
        -- deadline more than a full budget in the past; re-anchor to now so
        -- we pace the next frame rather than burst uncapped to catch up.
        if now - nextFrame > budget then
          nextFrame = now
        end
        FramePacer.waitUntil(nextFrame, love.timer, precisePacing)
      else
        love.timer.sleep(0.001)
      end
    end
  end
end
