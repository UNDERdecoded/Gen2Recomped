-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 SCRIPTS, ROUND 121: the Magnet Train arrives the cartridge's way.
--
-- Both stations' officer scripts end the same:
--
--     special MagnetTrain      ; the ride's picture -- nothing else
--     warpcheck                ; WarpCheck: the warp under the player's feet
--                              ; is copied as the next map (CopyWarpData)
--     newloadmap MAPSETUP_TRAIN; the map is entered NOW, through
--                              ; MapSetupScript_Train (which runs
--                              ; UpdateRoamMons), and the script carries on
--                              ; there (applymovement off the train, the
--                              ; "arrived" line)
--
-- The port's `special MagnetTrain` warped the player itself, to station
-- coordinates written into the code, as a script `warp` -- MAPSETUP_WARP,
-- which moves no roamer.  Here the special only marks the ride; warpcheck,
-- on a marked ride, keeps the warp the player stands on instead of taking
-- it; newloadmap takes it, with the setup its operand names
-- (field.gen2RomTables.loadMap121, MapSetupScripts by hMapEntryMethod), so
-- src/world/Gen2Roam120.lua sees a "train" arrival.  A warpcheck with no
-- ride marked (the Ruins of Alph floors, the Battle Tower) is unchanged, and
-- a newloadmap with no kept warp still only redraws the map.
local Commands = require("src.script.Commands")

local M = {}

local function tables(game, name)
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables
  return t and t[name] or nil
end

function M.setupOf(game, method)
  local L = tables(game, "loadMap121")
  return L and L.methods and L.methods[tonumber(method)] or nil
end

-- THE LENT MONS (round 121): Kirk's -- Mania's -- Shuckie and Prism's Nobu's
-- Aggron were written into Gen2Commands by hand (species, level, held item,
-- OT name / ID, nickname).  field.gen2RomTables.giftMons121 reads them off
-- GiveShuckle / SpecialGiveNobusAggron; this hands them over as the port's
-- keys (nil when the cartridge has no such routine or the cache predates it).
function M.gift(game, key)
  local G = tables(game, "giftMons121")
  local r = G and G[key]
  if not (r and r.species) then return nil end
  local out = {
    species = string.format("SPECIES_%03d", r.species), level = r.level,
    item = r.item and r.item > 0 and string.format("ITEM_%03d", r.item) or nil,
    otId = r.otId, ot = r.ot, nickname = r.nickname, marker = r.marker,
    happy = r.happy,
  }
  -- scriptFlag: the cartridge's own EngineFlags row, as `checkflag` reads it
  if r.engineFlag then out.flag = require("src.script.Gen2Flags").scriptFlag(r.engineFlag) end
  return out
end

-- `newloadmap <method>` (Gen2ScriptVM lowers it here with its operand)
function Commands.g2_newloadmap121(ctx, method)
  local ow = ctx.overworld
  local def = ow and ow.g2PendingWarp121
  if def and ow.startWarpTo then
    ow.g2PendingWarp121, ow.g2Train121 = nil, nil
    local game = ctx.game
    local Warp = require("src.world.Warp")
    local destMap, x, y = Warp.destination(game.data, def, ow.lastOutdoor, ow.backupWarp, game.save)
    if destMap then
      local via = M.setupOf(game, method) or "warp"
      -- EnterMapWarp's backup, as a walked warp leaves it
      ow.backupWarp = { id = ow.map.id, x = ow.player.cellX, y = ow.player.cellY }
      game.save.backupWarp = ow.backupWarp
      local runner = ctx.runner
      ow:startWarpTo(destMap, x, y, ow.player.facing, function() runner:resume() end, { via = via })
      runner:yield()
      return
    end
  end
  local refresh = Commands.g2_refreshmap
  if refresh then return refresh(ctx) end
end

local installed = false
function M.install()
  if installed then return end
  local ok = pcall(require, "src.script.Gen2Commands")
  if not ok or type(Commands.g2_warpcheck) ~= "function" then return end
  installed = true
  -- special MagnetTrain: the ride only
  Commands.g2_magnet_train = function(ctx)
    local ow = ctx.overworld
    if ow then ow.g2Train121 = true end
  end
  -- warpcheck on a ride keeps the warp for newloadmap
  local rawWarpcheck = Commands.g2_warpcheck
  Commands.g2_warpcheck = function(ctx, ...)
    local ow = ctx.overworld
    if ow and ow.g2Train121 and ow.map and ow.player and ow.map.warpAtCell then
      local warp = ow.map:warpAtCell(ow.player.cellX, ow.player.cellY)
      if warp and warp.def then
        ow.g2PendingWarp121 = warp.def
        return
      end
      require("src.core.Logger").warn("magnet train: no warp under the player at %s %d,%d",
        tostring(ow.map.id), ow.player.cellX or -1, ow.player.cellY or -1)
    end
    return rawWarpcheck(ctx, ...)
  end
  -- the arrival is MAPSETUP_TRAIN for the roamers (src/world/Gen2Roam120.lua)
  local R2 = require("src.world.Gen2Roam120")
  local rawSetup = R2.setupFor
  R2.setupFor = function(R, ow, opts)
    local via = opts and opts.via
    if via == "train" and R and R.setups and R.setups.train then return "train" end
    return rawSetup(R, ow, opts)
  end
end

return M
