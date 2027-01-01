-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- RESET TO DEFAULTS in every game's options (optreset1, user 2026-12-31:
-- "create a reset default settings button in options of the games all of
-- them"). Asked twice everywhere. It puts back SETTINGS only:
--   * never touched: saves, the randomizer / Nuzlocke choices of a save,
--     mods and their own settings, button bindings (CONTROLS has its own
--     reset), the online name / hub / port (ONLINE has its own), the touch
--     layout, achievements, the data folder, the launcher's look
--   * the cartridge games (OptionsMenu, Gen3Options, Gen4Options): `row`
--   * Colosseum / Heart of Orre / XD: `disc` (ColoOptionsSettings + GfxSettings)
--   * the Zelda games: `zelda`

local R = {}

R.LABEL = "RESET TO DEFAULT"
R.ASK_SECONDS = 5

-- the keys of SaveData.defaultOptions() that an options screen shows
R.KEYS = { "textSpeed", "animations", "battleStyle", "battleLayout", "battleFit", "battleBg", "uiLayout", "ruleset",
  "musicVol", "sfxVol", "pikaVol", "musicFilter", "speed", "colors", "tilt", "gbcfx", "zoom", "voidFill",
  "videoMode", "faithfulRes", "fpsCap", "performance" }
-- ...and the ones whose default is "not set"
R.CLEAR = { "shinyOdds", "rulesetChosen", "stereo", "battleAnim", "partyIcons", "menuArt", "battleArt",
  "gen3ButtonMode", "gen4ButtonMode", "gen3Frame", "camZoom3d", "secondScreenMode", "secondScreenStowed",
  "secondScreenScale", "gen4CameraTilt", "gen4RenderScale", "gen4StartMenuStyle",
  "arAutoRun", "arInstantText", "arMoveHints", "arAutosave" }

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

-- asked twice: true on the second press within ASK_SECONDS
function R.confirm(st)
  local t = now()
  if st.at and t - st.at <= R.ASK_SECONDS then st.at, st.done = nil, t; return true end
  st.at, st.done = t, nil
  return false
end
function R.state(st)
  local t = now()
  if st.at and t - st.at <= R.ASK_SECONDS then return "ask" end
  if st.done and t - st.done <= R.ASK_SECONDS then return "done" end
  return nil
end

-- the option table of one cartridge game back to its defaults (pure)
function R.options(o, version)
  local d = require("src.core.SaveData").defaultOptions()
  for _, k in ipairs(R.KEYS) do o[k] = d[k] end
  for _, k in ipairs(R.CLEAR) do o[k] = nil end
  if type(o.touchControls) == "table" then o.touchControls.enabled = true end -- the layout stays
  for _, k in ipairs({ "menuStyle", "battleUi" }) do -- this game's choice only; always a table (an options write folds keys in)
    if type(o[k]) == "table" then
      local map = {}
      for v, x in pairs(o[k]) do if v ~= version then map[v] = x end end
      o[k] = map
    end
  end
  return o
end

function R.cartridge(game)
  local o = game and game.save and game.save.options
  if not o then return false end
  R.options(o, require("src.core.GameVersion").get())
  pcall(function() require("src.ui.MenuStyle").invalidate() end)
  pcall(function() require("src.battle.BattleStyle")._ctx = {} end)
  pcall(function() require("src.ui.PartyMenu").forgetIconCache() end)
  pcall(function() local C = require("src.render.Gen4Camera"); C.setTilt(1) end)
  pcall(function() require("src.render.Gen4Ground").setRenderScale(1) end)
  if game.applyOptions then pcall(game.applyOptions, game, o) end
  if game.writeOptions then game:writeOptions() end
  return true
end

-- the shared options row (OptionsMenu.buildRows: every generation's screen)
function R.row(Strings)
  Strings = Strings or function(s) return s end
  local st = {}
  return { id = "resetDefaults", label = Strings(R.LABEL),
    value = function()
      local s = R.state(st)
      return s == "ask" and Strings("SURE? PRESS A") or s == "done" and Strings("DONE") or ""
    end,
    step = function() return false end,
    activate = function(g) if R.confirm(st) then R.cartridge(g) end end }
end

-- Colosseum / Heart of Orre / XD: both documents (each game's own files) and everything that listens to them
function R.disc()
  local OS, GS = require("src.colosseum.ColoOptionsSettings"), require("src.colosseum.GfxSettings")
  local doc = OS.load()
  for k, v in pairs(OS.DEFAULTS) do doc[k] = v end
  OS.save()
  GS.resetAll()
  GS.save()
  pcall(GS.notify, nil)
  pcall(OS.apply, nil)
  return true
end

-- a Zelda game: scale, volumes and the game's own small options
function R.zelda(host, save)
  local o = host.options
  host.zopts.scale = "integer"
  local mine = type(host.zopts.game) == "table" and host.zopts.game[host.version]
  if type(mine) == "table" then for _, k in ipairs({ "widescreen", "cartTransitions", "zoom", "controls" }) do mine[k] = nil end end
  local G = host.game
  if G then -- A Link to the Past keeps what it read (Seamless, Zoom, Controls)
    G.cartTrans, G.zoomLv, G.ctlMode = nil, nil, nil
    if host.version == "alttp" then pcall(function() require("src.zelda.alttp.Controls").applyGlyphs(G) end) end
  end
  o.zelda = host.zopts
  o.musicVol, o.sfxVol = 7, 7
  if save then save(o) end
  return true
end

return R
