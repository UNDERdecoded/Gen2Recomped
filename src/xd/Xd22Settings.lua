-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 22 (XD-MENUS): THE COLOSSEUM OPTIONS AND GRAPHICS SETTINGS, KEPT PER XD PROFILE.
--
-- XD runs on the Colosseum runtime host (XdRuntime -> ColosseumRuntime.boot), so the Colosseum
-- settings modules already reach XD's field, battles and menus: GfxSettings (the graphics page, applied by
-- render/gfx/Gfx through Field / BattleApp's -- gfx hooks) and ColoOptionsSettings (sound, text, camera,
-- rumble ...). Round 22 gives XD its OWN copy of both documents:
--   * while XD runs, ColoOptionsSettings.PATH = xd_save/xd_options.lua and GfxSettings.PATH =
--     xd_save/xd_gfx.lua (paths with a folder: COLOSSEUM+'s PlusSave map leaves them alone); both are
--     reloaded and applied at once (Gfx.changed via GS.notify, OS.apply); quitting XD restores the
--     Colosseum paths and reloads them, so a Colosseum run after XD in the same process sees its own;
--   * the first XD run seeds each document from the Colosseum one (the player's choices so far), once;
--   * what XD lacked for the rows to work as in Colosseum: MUSIC VOLUME and SOUND MONO for XD's streamed
--     music (XdMusic plays its own QueueableSource: XdMusic `-- xd20 (r22)` lines call M.musicGain /
--     M.mixChunk), AUTOSAVE (XD saved on every room change / dirty state: OFF keeps the file to SAVE only,
--     M.installAutosave wraps XdState.save; START > SAVE and the PC's SAVE go through M.explicitSave).
-- No love.* at load.

local M = {}
M.OPTIONS_PATH = "xd_save/xd_options.lua"
M.GFX_PATH = "xd_save/xd_gfx.lua"
M.stats = { activations = 0, seeded = 0, skippedSaves = 0, explicitSaves = 0, monoChunks = 0 }
local saved -- { os = path, gs = path } while XD's documents are active

local function OS() return require("src.colosseum.ColoOptionsSettings") end
local function GS() return require("src.colosseum.GfxSettings") end
local function fsOf(fs) return fs or (love and love.filesystem) end

-- (pure over fs) copy the Colosseum document to XD's path when XD has none yet
function M.seed(fs, from, to)
  fs = fsOf(fs)
  if not (fs and fs.getInfo and fs.read and fs.write) then return false end
  if fs.getInfo(to) then return false end
  if not fs.getInfo(from) then return false end
  local ok, text = pcall(fs.read, from)
  if not (ok and type(text) == "string") then return false end
  pcall(fs.createDirectory, to:match("^(.*)/"))
  local okW = pcall(fs.write, to, text)
  if okW then M.stats.seeded = M.stats.seeded + 1 end
  return okW
end

-- XD's documents on (idempotent)
function M.activate(fs)
  if saved then return false end
  local O, G = OS(), GS()
  saved = { os = O.PATH, gs = G.PATH }
  pcall(M.seed, fs, saved.os, M.OPTIONS_PATH)
  pcall(M.seed, fs, saved.gs, M.GFX_PATH)
  O.PATH, G.PATH = M.OPTIONS_PATH, M.GFX_PATH
  M.reload()
  M.stats.activations = M.stats.activations + 1
  pcall(M.installAutosave)
  pcall(function() require("src.colosseum.tex.TexWhole1").setGame("xd", fs) end) -- texwhole1: XD's own enhanced-texture settings (xd_save/xd_tex.lua) + store, never Colosseum's
  -- the GLES guard (render/gfx/GfxGuardFc1): Colosseum installs it from its field / battle FixCore1, which XD
  -- never loads - on OpenGL ES XD's NEXT-GEN drew the black wedge + banding the guard exists for (kit xd22m r22gles)
  pcall(function() require("src.colosseum.render.gfx.GfxGuardFc1").install() end)
  M.stats.guard = package.loaded["src.colosseum.render.gfx.GfxGuardFc1"] ~= nil
  return true
end

-- back to Colosseum's documents (XD quit)
function M.deactivate()
  if not saved then return false end
  local O, G = OS(), GS()
  O.PATH, G.PATH = saved.os, saved.gs
  saved = nil
  M.reload()
  pcall(function() require("src.colosseum.tex.TexWhole1").setGame("colosseum") end) -- texwhole1: Colosseum's enhanced textures back
  return true
end
function M.active() return saved ~= nil end

function M.reload()
  local O, G = OS(), GS()
  pcall(O.load, true)
  pcall(G.load, true)
  pcall(G.notify, nil) -- Gfx.changed(nil): the effective settings recomputed, v-sync, filters, scales
  pcall(O.apply, nil)
end

-- ---- what XD's own players need ------------------------------------------------------------------------
function M.opt(id)
  local ok, v = pcall(function() local O = OS(); return O.get(O.load(), id) end)
  if ok then return v end
  return nil
end
-- MUSIC VOLUME for XD's music stream (Colosseum's MASTER x the row: the same 0..1 scale)
function M.musicGain()
  local v = M.opt("musicVol")
  return type(v) == "number" and v or 1
end
-- SOUND MONO: a queued stereo chunk folded to (L + R) / 2 (ColoAudioMix.monoChunk, the Colosseum fold)
function M.mixChunk(sd)
  if M.opt("soundMode") ~= "mono" then return sd end
  local ok, r = pcall(function() return require("src.colosseum.ColoAudioMix").monoChunk(sd) end)
  if ok and r then M.stats.monoChunks = M.stats.monoChunks + 1; return r end
  return sd
end

-- ---- AUTOSAVE -------------------------------------------------------------------------------------------
-- XD writes its state when a room is left, when the scripts change it (XdFieldScripts:save, at most once a
-- second), after mails / snags / the chamber. AUTOSAVE OFF (the Colosseum row's meaning): only SAVE writes
-- (START > SAVE, the PC's SAVE); quitting keeps the last save. A new game's first write is a SAVE too.
local explicit = 0
function M.autosaveOn()
  local v = M.opt("autosave")
  return v ~= false
end
function M.installAutosave()
  local St = require("src.xd.XdState")
  if St._xd22auto then return end
  St._xd22auto = true
  local o = St.save
  St.save = function(st, fs, ...)
    if explicit == 0 and not M.autosaveOn() then
      M.stats.skippedSaves = M.stats.skippedSaves + 1
      return true
    end
    return o(st, fs, ...)
  end
end
function M.explicitSave(st, fs)
  local St = require("src.xd.XdState")
  explicit = explicit + 1
  M.stats.explicitSaves = M.stats.explicitSaves + 1
  local ok, r = pcall(St.save, st, fs)
  explicit = explicit - 1
  return ok and r
end

-- ---- XD rows: which Colosseum rows mean something in XD (the report's table) ----------------------------
-- id -> nil (works as in Colosseum) or the reason it is not shown in XD's OPTIONS
M.NOT_IN_XD = {
  ambVol = "XD plays no room ambience loops (Colosseum's native 105 bus has no XD caller)",
  questMarkers = "HEART OF ORRE side quests only", -- cprename1
  objectIcons = "HEART OF ORRE field objects only (levers, valves, HM obstacles)", -- cprename1
  questBeacon = "HEART OF ORRE tracked quests only (XD has no quest tracking)", -- qmark1
  snagList = "the Colosseum P*DA's SNAG LIST (XD's P*DA has the Shadow Monitor instead)",
  -- shinyOdds: shown in XD since xdrun1 (src/xd/XdRun: Shadow / POKe SPOT / starter rolls through runmodes/Shiny1) -- xdrun1
  dayCycle = "HEART OF ORRE day / night only (plus/daynight/DayClock)", -- daynight2 -- cprename1
  xpRate = "HEART OF ORRE EXP only (plus/XpRate1)", -- cpxp1
  -- achievements / achievementList: shown since src/achievements/lists/xd.lua -- ach4
}
function M.shown(id) return M.NOT_IN_XD[id] == nil end

return M
