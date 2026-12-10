-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 138: POKEMON MODE'S GUARDS.
--
-- Every Pokemon-mode routine in Prism's script engine looks at one engine
-- flag first (wStatusFlags bit, ENGINE_POKEMON_MODE in the port's names):
--   Script_startpokeonly   works only while the flag is CLEAR; set, it skips
--                          its three bytes and answers 0
--   Script_endpokeonly     works only while it is SET, else answers 0
--   Script_backupsecondpokemon   `ret nz`: nothing while the flag is set
--   Script_restoresecondpokemon  `ret z`:  nothing while it is clear
-- start / end, when they work: blackoutmod (the two map bytes), the third
-- byte into _EngineFlagAction on its own engine flag (`ld de, n`: 0 clears,
-- 1 sets), the backup / restore, and 1 in the script variable.  The maps do
-- `setflag` on the mode flag themselves, around the backup and the restore --
-- which is why the guards matter: a restore with the flag already cleared,
-- or a backup with it already set, does nothing on the cartridge.
-- Every flag number and guard sense is field.gen2RomTables.prism138
-- (src/import/Gen2Parity138.lua); nothing in this file holds cartridge data.
local Commands = require("src.script.Commands")

local M = {}

function M.tables(data)
  local f = data and data.field
  local P = f and f.gen2RomTables and f.gen2RomTables.prism138
  local T = P and P.pokeonly
  return type(T) == "table" and T.modeIndex and T or nil
end

function M.modeName(T)
  return require("src.script.Gen2Flags").scriptFlag(T.modeIndex)
end

-- is the Pokemon-mode flag set (the GUARD menu reads it too)
function M.active(data, save)
  local T = M.tables(data)
  if not (T and save and save.flags) then return nil end
  return save.flags[M.modeName(T)] == true
end

local function works(guard, mode)
  if not guard then return true end
  if guard.works == "set" then return mode end
  if guard.works == "clear" then return not mode end
  return true
end

local function setVar(ctx, v) require("src.script.Gen2Commands").setScriptVar(ctx, v) end

-- `startpokeonly` / `endpokeonly` <map> <map> <action>
function Commands.g2_pokeonly138(ctx, which, mapId, action)
  local data, save = ctx.game and ctx.game.data, ctx.save
  local T = M.tables(data)
  if not T then
    -- a cache from before round 138: round 137's lowering
    Commands.g2_blackout_point(ctx, mapId)
    setVar(ctx, 1)
    local F = require("src.script.Flags")
    if which == "start" then F.set(save, "PRISM_POKEONLY_MODE137") else F.clear(save, "PRISM_POKEONLY_MODE137") end
    return
  end
  local mode = save.flags[M.modeName(T)] == true
  local guard = (which == "start") and T.start or T.finish
  if not works(guard, mode) then
    M.last = { which = which, skipped = true }
    return setVar(ctx, 0)
  end
  Commands.g2_blackout_point(ctx, mapId)
  if T.flag then
    local name = require("src.script.Gen2Flags").scriptFlag(T.flag)
    local a = tonumber(action) or 0
    if a == 1 then Commands.set_flag(ctx, name) elseif a == 0 then Commands.clear_flag(ctx, name) end
  end
  if which == "start" then Commands.g2_backup138(ctx) else Commands.g2_restore138(ctx) end
  M.last = { which = which, skipped = false }
  setVar(ctx, 1)
end

function Commands.g2_backup138(ctx)
  require("src.script.Gen2Commands")
  local T = M.tables(ctx.game and ctx.game.data)
  local mode = T and ctx.save.flags[M.modeName(T)] == true
  if T and not works(T.backup, mode) then M.lastBackup = "skipped" return end
  M.lastBackup = "done"
  return Commands.g2_backup_second_mon(ctx)
end

function Commands.g2_restore138(ctx)
  require("src.script.Gen2Commands")
  local T = M.tables(ctx.game and ctx.game.data)
  local mode = T and ctx.save.flags[M.modeName(T)] == true
  if T and not works(T.restore, mode) then M.lastRestore = "skipped" return end
  M.lastRestore = "done"
  return Commands.g2_restore_second_mon(ctx)
end

return M
