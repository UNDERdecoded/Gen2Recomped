-- Options: text speed, battle animation on/off, battle style SHIFT/SET
-- (engine/menus/main_menu.asm DisplayOptionMenu), the battle ruleset
-- (cycles the merged rulesets registry; gen1_faithful keeps the original
-- quirks), plus the port's audio rows and display rows: music/SFX
-- volume (0-7), PIKACHU VOL (0-7, Yellow only: trims the PCM voice clips
-- under SFX VOL), music low-pass filter (OFF/1X/2X/3X), COLORS / TILT /
-- GBC FX / ZOOM / VOID FILL / VIDEO MODE, and the MODS row that opens
-- the mod manager.
-- Rows are descriptors fed through the ui.options.rows hook, so mods can
-- add their own; CANCEL is appended after the hook and stays fixed on the
-- bottom line like pokered's.

local PaletteFX = require("src.render.PaletteFX")
local Pipelines = require("src.render.Pipelines")
local Tilt = require("src.render.Tilt")
local GBCFX = require("src.render.GBCFX")
local Zoom = require("src.render.Zoom")
local TileRenderer = require("src.render.TileRenderer")
local GameSpeed = require("src.core.GameSpeed")
local GameVersion = require("src.core.GameVersion")
local VideoMode = require("src.core.VideoMode")
local FaithfulRes = require("src.core.FaithfulRes")
local FrameCap = require("src.core.FrameCap")
local Performance = require("src.core.Performance")
local Logger = require("src.core.Logger")
local Runtime = require("src.mods.Runtime")
local OptionRows = require("src.ui.OptionRows")
local Renderer = require("src.render.Renderer")
local Strings = require("src.core.Strings")

local OptionsMenu = {}
OptionsMenu.__index = OptionsMenu
OptionsMenu.isOpaque = true

-- Opaque full-screen menu: own MEWMON so opening OPTION from the title
-- (or over the overworld) does not inherit TitleState's LOGO1 band -- that
-- zone covers UI rows 8-9, which is the third options box label line
-- (pink "MODS" strip when Blue's ROM LOGO1 white is {255,239,255}).
function OptionsMenu:sgbPalettes(game)
  return PaletteFX.wholeNamed(game.data, "MEWMON")
end

-- TextSpeedOptionData frame delays with the original labels
local SPEEDS = { { 1, "FAST" }, { 3, "MEDIUM" }, { 5, "SLOW" } }
-- no-loader fallback for the ruleset row, same pair BattleState keeps
local Rulesets = {
  gen1_faithful = require("src.battle.rulesets.gen1_faithful"),
  modern_clean = require("src.battle.rulesets.modern_clean"),
}
local FILTERS = { "OFF", "1X", "2X", "3X" }

local function speedIndex(game)
  -- default matches InitOptions' TEXT_DELAY_MEDIUM in wOptions
  local cur = game.save.options.textSpeed or 3
  for i, s in ipairs(SPEEDS) do
    if s[1] == cur then return i end
  end
  return 2 -- MEDIUM
end

-- the ruleset row cycles the sorted non-hidden ids of the merged
-- registry (07-battle-extensibility.md 4.6), so mod-registered
-- rulesets are selectable; hidden marks a total conversion's exclusions
local function rulesetIds(game)
  local rulesets = game.data and game.data.rulesets or Rulesets
  local ids = {}
  for id, record in pairs(rulesets) do
    if not record.hidden then ids[#ids + 1] = id end
  end
  table.sort(ids)
  return ids
end

local function rulesetIndex(game, ids)
  -- The same fallback the battle uses, from the same place.  When these two
  -- disagreed the row showed GEN 1 FAITHFUL on a cartridge that was about to
  -- fight under it -- which was true, and was the bug rather than the display.
  local cur = require("src.battle.RulesetDefaults").chosen(game)
              or require("src.battle.RulesetDefaults").defaultFor(game)
  for i, id in ipairs(ids) do
    if id == cur then return i end
  end
  return 1
end

local function rulesetName(game)
  local rulesets = game.data and game.data.rulesets or Rulesets
  local ids = rulesetIds(game)
  local id = ids[rulesetIndex(game, ids)] or game.save.options.ruleset
  local record = id and rulesets[id]
  return Strings(record and record.name or id or "----")
end

-- 0-7 volume level display (0 = OFF)
local function volLabel(v)
  v = v or 7
  return v == 0 and "OFF" or tostring(v)
end

-- volume rows clamp at the ends, like pokered's text-speed cursor
-- (.pressedLeftInTextSpeed stays at FAST rather than wrapping)
local function stepVolume(v, dir)
  return math.max(0, math.min(7, (v or 7) + dir))
end

local function colorIndex(opts)
  local cur = opts.colors or "gbc"
  for i, m in ipairs(PaletteFX.MODES) do
    if m == cur then return i end
  end
  return 1
end

local function wrapIndex(i, n)
  i = i % n
  if i < 0 then i = i + n end
  return i
end

local function sameRows(_, rows) return rows end

-- the vanilla rows as descriptors; each step body is the old per-index
-- ladder's, so the save.options mutations are unchanged
--
-- EXPORTED as well as local: Emerald's OPTION screen is a different screen
-- with the cartridge's own six rows on it, and the engine's extras -- volume,
-- video mode, controls, the mod manager -- have to be reachable from there
-- too, or a Gen 3 game loses every setting the other versions have for no
-- better reason than that a GBA had no menu for them.  Gen3Options appends
-- whatever it does not already cover, so there is one list of these and not
-- two that drift.
-- SHINY ODDS: the one option in this menu neither cartridge has.
--
-- Both roll their own 1/8192 with no dial at all, so this cannot be "the"
-- odds -- there is no stored rate to edit.  DEFAULT means exactly that: the
-- port adds nothing and a shiny is as rare as the ROM makes it.  Every other
-- setting is an EXTRA roll the port takes afterwards, at one in N, and
-- ALWAYS (1/1) is the "all the way up to 100%" end of the dial.
--
-- One row, shared: it lives in buildRows, which Gen3Options appends to, so
-- Johto and Hoenn get the same dial without a second copy of it.
local SHINY_ODDS = require("src.pokemon.Pokemon").SHINY_ODDS

local function shinyOddsIndex(g)
  local n = tonumber(g.save.options.shinyOdds)
  if not n then return 0 end -- 0 is DEFAULT, ahead of the list
  for i, v in ipairs(SHINY_ODDS) do if v == n then return i end end
  return 0
end

local function shinyOddsLabel(g)
  local i = shinyOddsIndex(g)
  if i == 0 then return Strings("DEFAULT") end
  local n = SHINY_ODDS[i]
  if n <= 1 then return Strings("ALWAYS") end
  return Strings("1/%d", n)
end

local function buildRows(game)
  local rows = {
    -- MY LOOK, first: your character's sheet and colours (skin / hair /
    -- outfit / accent), worn offline in your own game and shown to other
    -- players online -- one look for both (src/ui/online/AvatarScreen.lua,
    -- options.looks[<game>]).  `top`: the Gen 3 / Gen 4-5 OPTION screens put
    -- it above the cartridge's own rows too.
    { id = "myLook", label = Strings("MY LOOK"), top = true,
      value = function(g)
        local ok, saved = pcall(function()
          return require("src.online.world.Avatar").saved(g)
        end)
        return (ok and saved) and Strings("CUSTOM") or Strings("ORIGINAL")
      end,
      activate = function(g)
        local ok, err = pcall(function()
          require("src.ui.online.AvatarScreen").open(g)
        end)
        if not ok then Logger.warn("my look: %s", tostring(err)) end
      end },
    { id = "stereo", label = Strings("SOUND"),
      value = function(g) return Strings(g.save.options.stereo == false and "MONO" or "STEREO") end,
      step = function(g)
        g.save.options.stereo = g.save.options.stereo == false
        return true
      end },
    { id = "textSpeed", label = Strings("TEXT SPEED"),
      value = function(g) return Strings(SPEEDS[speedIndex(g)][2]) end,
      step = function(g)
        local i = speedIndex(g) % #SPEEDS + 1
        g.save.options.textSpeed = SPEEDS[i][1]
        return true
      end },
    { id = "animations", label = Strings("BATTLE ANIMATION"),
      value = function(g)
        return g.save.options.animations == false and Strings("OFF") or Strings("ON")
      end,
      step = function(g)
        local o = g.save.options
        o.animations = o.animations == false and true or false
        return true
      end },
    { id = "battleStyle", label = Strings("BATTLE STYLE"),
      value = function(g)
        return g.save.options.battleStyle == "set" and Strings("SET") or Strings("SHIFT")
      end,
      step = function(g)
        local o = g.save.options
        o.battleStyle = o.battleStyle == "set" and "shift" or "set"
        return true
      end },
    -- OG is the classic 160x144 battle screen; WIDE is the 304x144
    -- widescreen composition (src/battle/WideBattle.lua)
    { id = "battleLayout", label = Strings("BATTLE LAYOUT"),
      value = function(g)
        return g.save.options.battleLayout == "wide" and Strings("WIDE") or Strings("OG")
      end,
      step = function(g)
        local o = g.save.options
        o.battleLayout = o.battleLayout == "wide" and "og" or "wide"
        return true
      end },
    -- FIXED keeps the classic integer-scaled letterbox -- a GB pixel is a
    -- whole number of screen pixels and the battle is the same size at any
    -- zoom.  FILL scales the battle surface to the window so it fills
    -- vertically; that needs a fractional scale, so pixels stop being evenly
    -- sized.  Battle only: the overworld is untouched either way.
    { id = "battleFit", label = Strings("BATTLE SIZE"),
      value = function(g)
        return g.save.options.battleFit == "fill" and Strings("FILL")
               or Strings("FIXED")
      end,
      step = function(g)
        local o = g.save.options
        o.battleFit = o.battleFit == "fill" and "fixed" or "fill"
        return true
      end },
    -- What sits behind and around the battle.  WHITE is the classic paper
    -- field; BLACK swaps it for black bars; WORLD leaves the frozen overworld
    -- visible underneath, dimmed (the battle stops being opaque, so the map
    -- shows through everywhere the battle does not paint).
    { id = "battleBg", label = Strings("BATTLE BG"),
      value = function(g)
        local m = g.save.options.battleBg
        if m == "black" then return Strings("BLACK") end
        if m == "world" then return Strings("WORLD") end
        return Strings("WHITE")
      end,
      step = function(g, dir)
        local o = g.save.options
        local order = { "white", "black", "world" }
        local cur = 1
        for i, m in ipairs(order) do if o.battleBg == m then cur = i break end end
        o.battleBg = order[(cur - 1 + (dir or 1)) % #order + 1]
        return true
      end },
    -- CENTERED is a fixed letterbox: elements stay inside the 160x144 canvas
    -- and the UI does not follow the survey zoom, so nothing moves or resizes
    -- under the player.  The composition the port shipped with.  DYNAMIC docks
    -- the dialogue box to the window's bottom edge and the START menu to its
    -- top right, and steps the UI down with the zoom -- easier to read zoomed
    -- out, but it moves furniture the original never moved, so it is opt-in.
    -- BATTLE SIZE is independent of this and works under either.
    { id = "uiLayout", label = Strings("UI LAYOUT"),
      value = function(g)
        return g.save.options.uiLayout == "dynamic" and Strings("DYNAMIC")
               or Strings("CENTERED")
      end,
      step = function(g)
        local o = g.save.options
        o.uiLayout = o.uiLayout == "dynamic" and "centered" or "dynamic"
        return true
      end },
    -- Gen2 only.  The port's party rows have always drawn the Pokedex front
    -- pic shrunk into the 16x16 cell; CLASSIC gives back the ROM's own
    -- MonMenuIcons art (the two-frame menu icon the extractor writes to
    -- assets/generated/icons/<species>.png), which is what the cartridge
    -- shows.  Gen1 has no dex-pic party mode, so the row is filtered out
    -- there rather than offering a switch with only one side.
    { id = "partyIcons", label = Strings("PARTY ICONS"),
      value = function(g)
        return g.save.options.partyIcons == "classic"
               and Strings("CLASSIC") or Strings("POKEDEX")
      end,
      step = function(g)
        local o = g.save.options
        o.partyIcons = o.partyIcons == "classic" and "dex" or "classic"
        require("src.ui.PartyMenu").forgetIconCache()
        return true
      end },
    -- PKMN ART / BATTLE PKMN: swap the four-shade cartridge pic for a live
    -- Stadium 2 model, in the menus and in battle respectively.  Two rows
    -- rather than one because they cost very differently -- a menu shows one
    -- model on an otherwise still screen, a battle shows two while everything
    -- else is moving -- and wanting Stadium portraits does not mean wanting
    -- the battle redrawn.  Both default to GAME BOY.
    { id = "menuArt", label = Strings("PKMN ART"),
      value = function(g)
        return require("src.render.StadiumArt").menuMode(g) == "stadium"
               and Strings("STADIUM") or Strings("GAME BOY")
      end,
      step = function(g)
        local o = g.save.options
        o.menuArt = (o.menuArt == "stadium") and "gb" or "stadium"
        return true
      end },
    { id = "battleArt", label = Strings("BATTLE PKMN"),
      value = function(g)
        return require("src.render.StadiumArt").battleMode(g) == "stadium"
               and Strings("STADIUM") or Strings("GAME BOY")
      end,
      step = function(g)
        local o = g.save.options
        o.battleArt = (o.battleArt == "stadium") and "gb" or "stadium"
        return true
      end },
    { id = "ruleset", label = Strings("RULESET"),
      value = function(g) return rulesetName(g) end,
      step = function(g, dir)
        local ids = rulesetIds(g)
        if #ids == 0 then return false end
        local i = rulesetIndex(g, ids)
        g.save.options.ruleset = ids[wrapIndex(i - 1 + dir, #ids) + 1]
        g.save.options.rulesetChosen = true
        return true
      end },
    -- the port's own extra shiny roll; see SHINY_ODDS above
    { id = "shinyOdds", label = Strings("SHINY ODDS"),
      value = function(g) return shinyOddsLabel(g) end,
      step = function(g, dir)
        local o = g.save.options
        -- DEFAULT is index 0 and the list is 1..#SHINY_ODDS, so the wrap is
        -- over #SHINY_ODDS + 1 values and lands back on DEFAULT past the end
        local i = (shinyOddsIndex(g) + (dir or 1)) % (#SHINY_ODDS + 1)
        o.shinyOdds = i == 0 and nil or SHINY_ODDS[i]
        return true
      end },
    { id = "musicVol", label = Strings("MUSIC VOL"),
      value = function(g) return volLabel(g.save.options.musicVol) end,
      step = function(g, dir)
        local o = g.save.options
        o.musicVol = stepVolume(o.musicVol, dir)
        require("src.core.Music").setVolumeLevel(o.musicVol)
        return true
      end },
    { id = "sfxVol", label = Strings("SFX VOL"),
      value = function(g) return volLabel(g.save.options.sfxVol) end,
      step = function(g, dir)
        local o = g.save.options
        o.sfxVol = stepVolume(o.sfxVol, dir)
        require("src.core.Sound").setVolumeLevel(o.sfxVol)
        return true
      end },
    -- Yellow only (filtered out below on Red/Blue): trims Pikachu's voice
    -- clips under the SFX level, since Yellow plays them constantly (every
    -- follower interaction, the title screen, the dex) and they are mixed
    -- much hotter than the chip cries.
    { id = "pikaVol", label = Strings("PIKACHU VOL"),
      value = function(g) return volLabel(g.save.options.pikaVol) end,
      step = function(g, dir)
        local o = g.save.options
        o.pikaVol = stepVolume(o.pikaVol, dir)
        require("src.core.Sound").setPikaVolumeLevel(o.pikaVol)
        return true
      end },
    { id = "musicFilter", label = Strings("MUSIC FILTER"),
      value = function(g)
        return FILTERS[(g.save.options.musicFilter or 0) + 1]
      end,
      step = function(g, dir)
        local o = g.save.options
        o.musicFilter = ((o.musicFilter or 0) + dir) % #FILTERS
        require("src.core.Music").setFilterLevel(o.musicFilter)
        return true
      end },
    -- Heads the port's display group: one tier that scales the heavy extras
    -- (TILT / GBC FX / survey ZOOM) and the FPS ceiling for weaker devices.
    -- AUTO picks a default from the hardware; every tier is overridable.
    -- Re-applies live so the extras clamp (or, on a higher tier, restore to
    -- the player's stored TILT / GBC FX / ZOOM) the moment the row changes.
    { id = "performance", label = Strings("PERFORMANCE"),
      value = function(g)
        return Strings(Performance.label(g.save.options.performance))
      end,
      step = function(g, dir)
        local o = g.save.options
        o.performance = Performance.cycle(o.performance, dir)
        -- (a headless or mod-built game table may not carry applyOptions)
        if g.applyOptions then g:applyOptions(o) end
        return true
      end },
    { id = "colors", label = Strings("COLORS"),
      value = function(g)
        return PaletteFX.modeLabel(g.save.options.colors or "gbc")
      end,
      step = function(g, dir)
        local o = g.save.options
        local i = colorIndex(o)
        i = wrapIndex(i - 1 + dir, #PaletteFX.MODES) + 1
        o.colors = PaletteFX.MODES[i]
        PaletteFX.setMode(o.colors)
        return true
      end },
    { id = "tilt", label = Strings("TILT"),
      value = function(g) return Tilt.levelLabel(g.save.options.tilt or 0) end,
      step = function(g, dir)
        local o = g.save.options
        o.tilt = wrapIndex((o.tilt or 0) + dir, 4)
        Tilt.setLevel(o.tilt)
        -- tilt and a mod's world pipeline are two answers to the same
        -- question; turning this on switches that off (Pipelines does the
        -- same in the other direction)
        if o.tilt > 0 then
          for _, entry in ipairs(Pipelines.list()) do
            if entry.def.drawWorld then Pipelines.setLevel(entry.id, 0) end
          end
          Pipelines.syncOptions(o)
        end
        return true
      end },
    { id = "gbcfx", label = Strings("GBC FX"),
      value = function(g)
        return GBCFX.levelLabel(g.save.options.gbcfx or 0)
      end,
      step = function(g, dir)
        local o = g.save.options
        o.gbcfx = wrapIndex((o.gbcfx or 0) + dir, 5)
        GBCFX.setLevel(o.gbcfx)
        return true
      end },
    { id = "zoom", label = Strings("ZOOM"),
      value = function(g)
        return Zoom.offsetLabel(g.save.options.zoom or 0)
      end,
      step = function(g, dir)
        local o = g.save.options
        local S = Renderer:fitScale()
        local lo, hi = Zoom.offsetRange(S)
        local off = (o.zoom or 0) + dir
        if off > hi then off = lo
        elseif off < lo then off = hi end
        o.zoom = off
        Zoom.offset = off
        return true
      end },
    { id = "voidFill", label = Strings("VOID FILL"),
      value = function(g)
        return TileRenderer.voidFillLabel(g.save.options.voidFill)
      end,
      step = function(g, dir)
        local o = g.save.options
        local modes = TileRenderer.VOID_FILLS
        local cur = o.voidFill or "trees"
        local i = 1
        for idx, m in ipairs(modes) do
          if m == cur then i = idx; break end
        end
        o.voidFill = modes[wrapIndex(i - 1 + dir, #modes) + 1]
        TileRenderer.setVoidFill(o.voidFill)
        return true
      end },
    { id = "videoMode", label = Strings("VIDEO MODE"),
      value = function(g)
        return VideoMode.modeLabel(g.save.options.videoMode)
      end,
      step = function(g, dir)
        local o = g.save.options
        o.videoMode = VideoMode.cycle(o.videoMode, dir)
        -- hgfollow1: BORDERLESS releases FAITHFUL RES (an exact window size
        -- and the full desktop cannot both hold), so no later re-apply of the
        -- options re-locks it and shrinks the window into the corner
        -- small1: ...and so does picking WINDOWED here. An old save can hold
        -- FAITHFUL RES with BORDERLESS (from before the rows were exclusive);
        -- switching that to WINDOWED used to drop fullscreen and then let the
        -- next options re-apply re-lock a 160N x 144N window. Choosing a video
        -- mode is choosing a normal window, so the lock goes either way.
        local hadLock = FaithfulRes.normalize(o.faithfulRes) ~= 0
          or FaithfulRes.wasLocked   -- small1
        if FaithfulRes.normalize(o.faithfulRes) ~= 0 then   -- small1 (was: borderless only)
          o.faithfulRes = 0   -- hgfollow1
          FaithfulRes.apply(0)   -- hgfollow1
        end
        VideoMode.apply(o.videoMode)
        -- small1: leaving fullscreen goes back to the window's last windowed
        -- size, which after a lock is the small locked one -- grow it back to
        -- the normal starting size (conf.lua), never shrinking a bigger one.
        if o.videoMode == "windowed" and hadLock then   -- small1
          VideoMode.restoreSize()   -- small1
          FaithfulRes.wasLocked = nil   -- small1
        end
        return true
      end },
    -- Lock the window to an exact 160x144 multiple, so the surface IS the
    -- Game Boy screen with no letterbox at all.  Sits next to VIDEO MODE
    -- because it overrides it: holding an exact size means dropping
    -- fullscreen.
    { id = "faithfulRes", label = Strings("FAITHFUL RES"),
      value = function(g)
        return FaithfulRes.label(g.save.options.faithfulRes)
      end,
      step = function(g, dir)
        local o = g.save.options
        o.faithfulRes = FaithfulRes.cycle(o.faithfulRes, dir)
        -- hgfollow1: ...and a lock means a window: VIDEO MODE says so, rather
        -- than reading BORDERLESS while the lock holds
        if FaithfulRes.normalize(o.faithfulRes) ~= 0 and o.videoMode == "borderless" then
          o.videoMode = "windowed"   -- hgfollow1
        end
        FaithfulRes.apply(o.faithfulRes)
        return true
      end },
    -- hard render cap (issue #88): bounds the present rate so a
    -- driver-forced vsync-off run cannot spin at thousands of FPS.  Logic
    -- is fixed-step off dt, so this touches presentation only.
    { id = "fpsCap", label = Strings("MAX FPS"),
      value = function(g)
        return FrameCap.label(g.save.options.fpsCap)
      end,
      step = function(g, dir)
        local o = g.save.options
        o.fpsCap = FrameCap.cycle(o.fpsCap, dir)
        FrameCap.apply(o.fpsCap)
        return true
      end },
    -- fast-forward the logic clock only; music and sfx keep their tempo
    -- (src/core/GameSpeed.lua), so this is safe to leave on
    { id = "speed", label = Strings("GAME SPEED"),
      value = function(g)
        return GameSpeed.levelLabel(g.save.options.speed)
      end,
      step = function(g, dir)
        local o = g.save.options
        o.speed = GameSpeed.cycle(o.speed, dir)
        return true
      end },
    -- the manager's discoverable home (18-mod-manager-ux); inert until
    -- opened, so the row costs a vanilla install nothing
    { id = "mods", label = Strings("MODS"),
      value = function(g)
        local status = g.modStatus or {}
        return Strings("%d INSTALLED", #(status.available or {}))
      end,
      activate = function(g)
        require("src.ui.Screens").push(g, "ManagerState")
      end },
    -- rebinding UI (gap C2, 12-ui-extensibility 4.4); captured inputs
    -- live in options.bindings, so the row costs a vanilla install nothing
    { id = "controls", label = Strings("CONTROLS"),
      activate = function(g)
        require("src.ui.Screens").push(g, "BindingsMenu")
      end },
    -- ONLINE SETTINGS (docs/online-design.md WS10): port, router, relay,
    -- hub, address, world size, name.  One row here reaches every
    -- generation, because Gen3Options and Gen4Options (Gen 4 and 5) append
    -- these same rows.  The value is what this device can do.
    { id = "online", label = Strings("ONLINE"),
      value = function()
        local ok, info = pcall(function() return require("src.core.Platform").online() end)
        if not ok or not info then return "" end
        if info.available then return Strings("SETTINGS") end
        return info.relayOnly and Strings("RELAY ONLY") or Strings("OFF")
      end,
      activate = function(g)
        require("src.ui.online.OnlineSettings").open(g)
      end },
    -- permanent on-screen pad toggle (#327); layout editing stays in the
    -- launcher.  Hidden where the overlay never appears (desktop without
    -- POKEPORT_TOUCH), so the row costs a non-mobile install nothing.
    { id = "touchControls", label = Strings("TOUCH PAD"),
      value = function(g)
        local tc = g.save.options.touchControls
        local on = not (type(tc) == "table" and tc.enabled == false)
        return on and Strings("ON") or Strings("OFF")
      end,
      step = function(g)
        local o = g.save.options
        local tc = type(o.touchControls) == "table" and o.touchControls or {}
        local on = not (tc.enabled == false)
        tc.enabled = not on
        -- keep any saved positions when toggling
        o.touchControls = tc
        require("src.core.TouchControls"):applyOptions(o)
        return true
      end },
  }
  -- issue #136: hide GBC FX on Android/iOS -- the present shader soft-bricks
  if not GBCFX.isSupported() then
    local filtered = {}
    for _, row in ipairs(rows) do
      if row.id ~= "gbcfx" then filtered[#filtered + 1] = row end
    end
    rows = filtered
  end
  -- TOUCH PAD only where the overlay can appear (mobile, or desktop with
  -- POKEPORT_TOUCH=1).  POKEPORT_TOUCH=0 forces it off everywhere.
  do
    local env = os.getenv("POKEPORT_TOUCH")
    local osName = love.system and love.system.getOS and love.system.getOS()
    local show = env == "1"
      or (env ~= "0" and (osName == "Android" or osName == "iOS"))
    if not show then
      local filtered = {}
      for _, row in ipairs(rows) do
        if row.id ~= "touchControls" then filtered[#filtered + 1] = row end
      end
      rows = filtered
    end
  end
  -- VIDEO MODE and FAITHFUL RES resize the window; the PS5's is the fixed
  -- full-screen TV output, so neither row means anything there.
  if require("src.core.Platform").isPS5() then
    local filtered = {}
    for _, row in ipairs(rows) do
      if row.id ~= "videoMode" and row.id ~= "faithfulRes" then
        filtered[#filtered + 1] = row
      end
    end
    rows = filtered
  end
  -- PARTY ICONS is a Gen2 switch: Gen1's party rows draw menu icon classes
  -- and have no dex-pic mode to toggle to.
  if not GameVersion.isGen2() then
    local filtered = {}
    for _, row in ipairs(rows) do
      if row.id ~= "partyIcons" then filtered[#filtered + 1] = row end
    end
    rows = filtered
  end
  -- PIKACHU VOL only means something where the voice clips exist: Yellow
  -- (data.audio.pikaCries is the clip count the importer wrote).  Red/Blue
  -- keep the row list they always had.
  local audio = game and game.data and game.data.audio
  if not (GameVersion.isYellow() and audio and audio.pikaCries) then
    local filtered = {}
    for _, row in ipairs(rows) do
      if row.id ~= "pikaVol" then filtered[#filtered + 1] = row end
    end
    rows = filtered
  end
  -- PKMN ART / BATTLE PKMN only where something can actually serve a render:
  -- the Stadium mod loaded, with a cartridge imported and its packs built.
  -- An option that visibly does nothing is worse than an absent one -- the
  -- player flips it, sees no change, and reasonably concludes the feature is
  -- broken, which is a support thread rather than a setting.
  if not require("src.render.StadiumArt").available(game) then
    local filtered = {}
    for _, row in ipairs(rows) do
      if row.id ~= "menuArt" and row.id ~= "battleArt" then
        filtered[#filtered + 1] = row
      end
    end
    rows = filtered
  end
  -- A mod's render pipelines are display modes like TILT, so their rows sit
  -- with it rather than at the end of the list where a mod's own
  -- ui.options.rows additions land.  Nothing registered means nothing
  -- spliced, so a vanilla install sees the list it always had.
  -- THE SECOND SCREEN, and only where there is one.
  --
  -- From the original brief: a button to switch between the screens, or an
  -- inset panel in the top-right with a hotkey and an adjustable size, and a
  -- choice of where the start menu lives.  Three rows, and they exist only on
  -- a dual-screen cartridge -- `SecondScreen.available` is the single gate, so
  -- no Gen 1-3 list gains a row and no Gen 1-3 draw path gains a branch.
  local SecondScreen = require("src.ui.SecondScreen")
  local Gen4Camera = require("src.render.Gen4Camera")
  if SecondScreen.available(game) then
    local MODE_LABEL = {
      swap = Strings("SWAP"), inset = Strings("CORNER"), off = Strings("OFF"),
      -- DEVICE, not "SECOND DISPLAY": the row is already called 2ND SCREEN, and
      -- what this mode says is WHERE it goes -- the device's own panel rather
      -- than a corner of the window.
      display = Strings("DEVICE"),
      vertical = Strings('TOP/BOTTOM'), horizontal = Strings('SIDE BY SIDE'),
    }
    rows[#rows + 1] = { id = "secondScreenMode", label = Strings("2ND SCREEN"),
      value = function(g)
        return MODE_LABEL[SecondScreen.mode(g)] or Strings("SWAP")
      end,
      step = function(g)
        local modes = SecondScreen.MODES
        local current = SecondScreen.mode(g)
        local at = 1
        for i, name in ipairs(modes) do if name == current then at = i end end
        -- WALK PAST A MODE THIS MACHINE CANNOT DO.  `display` needs a second
        -- panel the host can actually reach, and parking the row on DEVICE with
        -- nothing attached would read as a setting that does nothing -- the
        -- player picks it, the bottom screen carries on exactly as before, and
        -- there is no way to tell that from a bug.  One lap at most, so a build
        -- where every mode were refused still returns rather than spinning.
        for _ = 1, #modes do
          at = at % #modes + 1
          local name = modes[at]
          if name ~= "display" or SecondScreen.deviceReady() then
            g.save.options.secondScreenMode = name
            return true
          end
        end
        return false
      end }
    -- ...AND WHETHER IT IS SHOWING RIGHT NOW, which is a different question
    -- from which SHAPE it takes and needed a control of its own.
    --
    -- Reported from play: "its still showing the large second screen options
    -- when i have it turned off rather than the ones we planned". The only way
    -- to put the bottom screen away was the L hotkey -- which works, but is a
    -- REBINDABLE key with no label anywhere, so "turned off" could just as
    -- easily have meant this menu, and this menu had nothing to say about it.
    -- A setting the player is expected to change needs a row they can read.
    --
    -- It is the same flag L toggles, so the two never disagree.
    rows[#rows + 1] = { id = "secondScreenStowed",
      label = Strings("BATTLE MENU"),
      value = function(g)
        if SecondScreen.mode(g) == "off" then return Strings("--") end
        return SecondScreen.stowed(g) and Strings("STRIP") or Strings("2ND")
      end,
      step = function(g)
        if SecondScreen.mode(g) == "off" then return false end
        SecondScreen.toggleStow(g)
        return true
      end }
    -- The size row only means anything in the corner mode, where there is a
    -- panel to resize; on SWAP the bottom screen is the window.  It is shown
    -- either way and says so, rather than appearing and disappearing under the
    -- cursor as the mode above it changes.
    rows[#rows + 1] = { id = "secondScreenScale", label = Strings("2ND SIZE"),
      value = function(g)
        if SecondScreen.mode(g) ~= "inset" then return Strings("--") end
        local scale = SecondScreen.scale(g)
        return Strings("%d%%", math.floor(scale * 100 + 0.5))
      end,
      step = function(g)
        local _, at = SecondScreen.scale(g)
        g.save.options.secondScreenScale = at % #SecondScreen.SCALES + 1
        return true
      end }
    -- HOW FAR THE FIELD CAMERA LEANS.
    --
    -- "CARTRIDGE" is the map header's own `cameraType` -- one of Platinum's
    -- seventeen, transcribed in `src/render/Gen4Camera.lua`, which is between
    -- 40.6 and 78.4 degrees depending on where the player is standing.  The
    -- fixed angles are for a player who wants the flat overhead view back (90)
    -- or more lean than Sinnoh ever uses.
    --
    -- Changing this re-bakes every chunk on screen, because the pitch is baked
    -- into them; that is one frame's hitch and then nothing.
    rows[#rows + 1] = { id = "gen4CameraTilt", label = Strings("CAM TILT"),
      value = function(g)
        local chosen = Gen4Camera.sync(g)
        if chosen == "cartridge" then return Strings("CARTRIDGE") end
        if chosen == "first" then return Strings("FIRST PERSON") end
        if chosen == "third" then return Strings("THIRD PERSON") end
        return Strings("%d°", chosen)
      end,
      step = function(g)
        local _, at = Gen4Camera.sync(g)
        local next_ = at % #Gen4Camera.TILTS + 1
        g.save.options.gen4CameraTilt = next_
        Gen4Camera.setTilt(next_)
        return true
      end }
    -- HOW MANY REAL PIXELS THE FIRST/THIRD-PERSON VIEW GETS.
    --
    -- Reported from play: *"the first and third person are also really low
    -- resolution and highly pixelated now add in a resolution option"*.
    --
    -- The free camera renders at the DS's own resolution because
    -- `Renderer:fitScale` divides the window by 256x192 -- right for a 16x16
    -- tile, wrong for perspective geometry, which has no pixel grid to keep.
    -- `Gen4Ground` supersamples the 3D target by this factor and blits it back
    -- down, so the view shows exactly the same amount of Sinnoh either way.
    --
    -- ONLY THE FREE CAMERA. The flat and tilted views are composed with the
    -- pixel-art world canvas and are meant to be crisp at an integer scale, so
    -- this row deliberately does not reach them.
    --
    -- "DS" rather than "1X" for the default, because that is what it is: the
    -- hardware's own 256x192, and the picture every previous build drew.
    rows[#rows + 1] = { id = "gen4RenderScale", label = Strings("3D RES"),
      value = function(g)
        local scale = require("src.render.Gen4Ground").syncRenderScale(g)
        if scale == 1 then return Strings("DS") end
        return Strings("%dX", scale)
      end,
      -- LEFT GOES BACK, and the first version of this row ignored `dir`.
      --
      -- `Gen4Options:cycle` passes the direction through as
      -- `row.engine.step(self.game, delta)` -- -1 for left, +1 for right and A
      -- -- and a step that always advances makes both keys do the same thing.
      -- With four rungs that is worse than it sounds: from 4X the next press of
      -- EITHER key wraps to DS, so a player raising the setting to look at it
      -- lands back on the default and sees nothing change.
      --
      -- Reported exactly that way: *"for the resolution it doesnt seem to
      -- change the camera resolution at all"* -- while the log for that session
      -- showed one frame drawn at a 4096x3072 target, so the pass was working
      -- and the row had wrapped past it.
      step = function(g, dir)
        local Gen4Ground = require("src.render.Gen4Ground")
        local _, at = Gen4Ground.syncRenderScale(g)
        local rungs = #Gen4Ground.RENDER_SCALES
        local by = (tonumber(dir) or 1) < 0 and -1 or 1
        local next_ = (at - 1 + by) % rungs + 1
        g.save.options.gen4RenderScale = next_
        Gen4Ground.setRenderScale(next_)
        return true
      end }
    rows[#rows + 1] = { id = "startMenuStyle", label = Strings("START MENU"),
      value = function(g)
        return (g.save.options.gen4StartMenuStyle == "bottom")
          and Strings("2ND SCREEN") or Strings("MAIN")
      end,
      step = function(g)
        local o = g.save.options
        o.gen4StartMenuStyle =
          (o.gen4StartMenuStyle == "bottom") and "main" or "bottom"
        return true
      end }
  end

  -- MENU STYLE: a DS game's start menu, bag, summary, dex, card and PC drawn
  -- with ANOTHER imported DS game's menus (Platinum with Black's, ...), per
  -- game (options.menuStyle[<version>]); OWN by default.  No row on Gen 1-3
  -- or with no other DS game imported (src/ui/MenuStyle.lua).
  do
    local okMS, MenuStyle = pcall(require, "src.ui.MenuStyle")
    local okRow, row = false, nil
    if okMS then okRow, row = pcall(MenuStyle.optionRow, game, Strings) end
    if okRow and row then rows[#rows + 1] = row end
  end

  -- BATTLE UI: this game's battles drawn with ANOTHER imported game's
  -- battle screen (Emerald with Platinum's, Crystal with Emerald's, ...), per
  -- game (options.battleUi[<version>]); OWN by default. Every generation;
  -- no row with no other Pokemon game imported (src/battle/BattleStyle.lua).
  do
    local okBS, BattleStyle = pcall(require, "src.battle.BattleStyle")
    local okRow, row = false, nil
    if okBS then okRow, row = pcall(BattleStyle.optionRow, game, Strings) end
    if okRow and row then rows[#rows + 1] = row end
  end

  -- PRISM (round 121): the cartridge's own Time Format row, read off its
  -- OPTIONS menu (src/ui/Gen2PrismClock121.lua; no row on any other game)
  do
    local okC, row = pcall(function()
      return require("src.ui.Gen2PrismClock121").optionRow(game, Strings)
    end)
    if okC and row then rows[#rows + 1] = row end
  end

  -- TV / CAST: what a second display -- the Thor's lower panel, or a TV the
  -- phone is casting to -- is for: MIRROR, BOTTOM or TOP (src/ui/CastDisplay
  -- .lua).  Every generation, because a cast carries the whole app; only
  -- where an Android host that reads the choice is running, so a desktop or
  -- an older APK gains no row that does nothing.  Stored beside the host in
  -- second_display/, not in options.lua, so it never follows a save onto
  -- another device -- hence `false` (nothing for writeOptions to flush).
  do
    local okCast, CastDisplay = pcall(require, "src.ui.CastDisplay")
    if okCast and CastDisplay.supported() then
      rows[#rows + 1] = { id = "castDisplay",
        label = Strings(CastDisplay.ROW_LABEL),
        value = function() return Strings(CastDisplay.label()) end,
        step = function(_, dir)
          CastDisplay.step(dir)
          return false
        end }
    end
  end

  -- THE RANDOMIZER, a game setting of the engine's own (no mod involved):
  -- RANDOM WILD / RANDOM STARTERS, per save (save.runModes, seeded once --
  -- src/runmodes/Randomizer.lua).  Every family's options screen appends
  -- these rows.  RANDOM STARTERS only matters before the starter is given.
  if game and game.save and game.stack then
    local function randomRow(id, key, label)
      return { id = id, label = Strings(label),
        value = function(g)
          return require("src.runmodes.RunModes").on(g.save, key) and Strings("ON") or Strings("OFF")
        end,
        step = function(g)
          local RunModes = require("src.runmodes.RunModes")
          RunModes.setRandom(g.save, key, not RunModes.on(g.save, key))
          return true
        end }
    end
    rows[#rows + 1] = randomRow("randomWild", "randomWild", "RANDOM WILD")
    rows[#rows + 1] = randomRow("randomStarters", "randomStarters", "RANDOM STARTERS")
    -- the full randomizer (movesets, moves, types, marts, ... and FULL):
    -- its own screen, src/ui/RandomizerSetup.lua
    rows[#rows + 1] = { id = "randomizer", label = Strings("RANDOMIZER"),
      value = function(g)
        local RandomOptions = require("src.runmodes.RandomOptions")
        local rm = require("src.runmodes.RunModes").get(g.save)
        if RandomOptions.isFull(rm) then return Strings("FULL") end
        local n = RandomOptions.count(rm)
        return n > 0 and (n .. " " .. Strings("ON")) or Strings("OFF")
      end,
      step = function() return false end,
      activate = function(g) require("src.ui.RandomizerSetup").openView(g) end }
    -- a Nuzlocke / Soul Link save: its record (the NUZLOCKE mod's rules)
    if require("src.runmodes.RunModes").nuzlocke(game.save) then
      rows[#rows + 1] = { id = "runModes", label = Strings("NUZLOCKE"),
        value = function(g)
          return require("src.runmodes.RunModes").soulLink(g) and Strings("SOUL LINK") or Strings("ON")
        end,
        step = function() return false end,
        activate = function(g) require("src.ui.RunSetup").openView(g) end }
    end
  end

  local pipelineRows = Pipelines.rows(game)
  if pipelineRows[1] then
    local merged = {}
    for _, row in ipairs(rows) do
      merged[#merged + 1] = row
      if row.id == "tilt" then
        for _, extra in ipairs(pipelineRows) do merged[#merged + 1] = extra end
      end
    end
    -- no TILT row to anchor to (a future build could drop it): append
    -- rather than silently lose the modes
    if #merged == #rows then
      for _, extra in ipairs(pipelineRows) do merged[#merged + 1] = extra end
    end
    rows = merged
  end
  -- Adventure Red's conveniences, right after TEXT SPEED's neighbours (src/world/ArQol.lua)
  for i, row in ipairs(require("src.world.ArQol").optionRows()) do table.insert(rows, 1 + i, row) end
  rows[#rows + 1] = require("src.core.OptionReset").row(Strings) -- optreset1: RESET TO DEFAULT, last, on every generation's screen
  pcall(function() for i, row in ipairs(require("src.achievements.Gen15").optionRows(game)) do table.insert(rows, 1 + i, row) end end) -- ach1: ACHIEVEMENTS switch + list, under MY LOOK
  return rows
end

function OptionsMenu.new(game, opts)
  opts = opts or {}
  local rows = buildRows(game)
  local hooked = Runtime.call("ui.options.rows", sameRows, game, rows)
  if type(hooked) == "table" then
    rows = hooked
  else
    Logger.error("ui.options.rows returned %s; keeping the vanilla rows",
                 type(hooked))
  end
  return setmetatable({ game = game, rows = rows, index = 1, scroll = 0,
                        onCancel = opts.onCancel }, OptionsMenu)
end

function OptionsMenu:update(dt)
  local input = self.game.input
  local rows = self.rows
  -- CANCEL sits below the hook-built rows so a mod cannot orphan the exit
  local cancelRow = #rows + 1
  local changed = false
  if input:wasPressed("up") then
    self.index = self.index > 1 and self.index - 1 or cancelRow
  elseif input:wasPressed("down") then
    self.index = self.index < cancelRow and self.index + 1 or 1
  elseif input:wasPressed("left") or input:wasPressed("right")
      or input:wasPressed("a") then
    local dir = input:wasPressed("left") and -1 or 1
    local row = rows[self.index]
    if row and row.activate then
      if input:wasPressed("a") then row.activate(self.game) end
    elseif row and row.step then
      changed = row.step(self.game, dir) and true or false
    elseif input:wasPressed("a") then -- CANCEL
      -- DisplayOptionMenu .exitMenu (engine/menus/main_menu.asm) is the
      -- only spot in this menu that plays SFX_PRESS_AB: A on a setting row
      -- and the Left/Right toggles stay silent (#570).  game.data is nil
      -- under the stub games the UI harnesses drive.
      if self.game.data then
        require("src.core.Sound").play(self.game.data, "Press_AB")
      end
      self.game.stack:pop()
      if self.onCancel then self.onCancel() end
    end
  elseif input:wasPressed("b") or input:wasPressed("start") then
    -- .exitMenu again: B and START leave the same way, sound and all
    if self.game.data then
      require("src.core.Sound").play(self.game.data, "Press_AB")
    end
    self.game.stack:pop()
    if self.onCancel then self.onCancel() end
  end
  if changed and self.game.writeOptions then
    self.game:writeOptions()
  end
  self.scroll = OptionRows.clampScroll(self.index, self.scroll or 0,
                                       #rows, cancelRow)
end

function OptionsMenu:draw()
  OptionRows.draw(self.game, self.rows, self.index, self.scroll or 0,
                  "CANCEL", #self.rows + 1)
end

-- see the note above buildRows: the Gen 3 OPTION screen appends these
OptionsMenu.buildRows = buildRows

return OptionsMenu
