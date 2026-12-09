-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S BATTLE TOWER / FACTORY SAVE-AND-QUIT, ROUND 144.
--
-- On the cartridge the challenge's state is not part of the saved game: it is
-- the SRAM block sBattleTowerChallengeState .. sBT_OTMonParties that every
-- BT_* routine reads and writes the moment it runs.  The lobby scripts lean
-- on that:
--   receptionist   setscene 0, Special_TryQuickSave (the one real save),
--                  BeginChallenge, then state 2 (in progress) -- AFTER the
--                  save, so only SRAM holds it
--   battle room    "save and quit": SaveOptions (options only), state 1,
--                  SoftReset.  The game itself is NOT saved again.
--   lobby scene 0  BattleTower1FContinueChallenge / BattleFactory1F...:
--                  GetChallengeState (BT_GetTowerStatus, zero unless
--                  BT_CheckSaveOwnership: a save exists and wPlayerID is the
--                  saved one) -> 1 resumes the run, 2 ("left without
--                  saving": a reset mid-run) prints the warning and commits
--                  the run, 3 / 4 commit a loss / a win.
-- The port kept those bytes inside the save (save.polishedTower142.ram) and
-- its `special SoftReset` wrote the whole save, so a save-and-quit continued
-- in the battle room with state 1 and a reset mid-run came back at state 0
-- (nothing forfeited).  Here the SRAM block also lives in a side file next to
-- the slot, written whenever a routine stores it, and a CONTINUE lays it over
-- the loaded save when the owner matches -- the cartridge's two stores.
-- Polished's SoftReset no longer writes the save.  Nothing here holds
-- cartridge data: the addresses are the import's (polishedTower142.ram).
local M = {}

local function log(msg) pcall(function() require("src.core.Logger").info("resume144: " .. msg) end) end

local function towerTables(game)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedTower142
  return type(T) == "table" and T.ram and T.ram.sBattleTowerChallengeState and T.ram.sBT_OTMonParty1 and T or nil
end
M.tables = towerTables

-- the SRAM block a run keeps (the first of Gen2PolishedTower142's ranges)
function M.range(T)
  return T.ram.sBattleTowerChallengeState, T.ram.sBT_OTMonParty1 + 17
end

local function version()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() or "polishedcrystal"
end

function M.path(ver)
  ver = ver or version()
  local SaveData = require("src.core.SaveData")
  local slot = SaveData.activeSlot and SaveData.activeSlot(ver)
  return "saves/" .. ver .. "/" .. tostring(slot or "save") .. ".sram144.lua"
end

local function fs()
  local SaveData = require("src.core.SaveData")
  return SaveData.persistenceFs and SaveData.persistenceFs() or (love and love.filesystem)
end

function M.read(ver)
  local f = fs()
  local p = M.path(ver)
  if not (f and f.getInfo and f.getInfo(p)) then return nil end
  local body = f.read(p)
  if type(body) ~= "string" then return nil end
  local ok, t = pcall(require("src.core.SaveData").decode, body)
  return ok and type(t) == "table" and t or nil
end

M._last = nil
-- write the block (only when it changed); `s` is save.polishedTower142
function M.flush(T, game, s)
  if not (T and game and game.save and s and s.ram) then return false end
  local a0, a1 = M.range(T)
  local ram, key = {}, {}
  for a = a0, a1 do
    local v = tonumber(s.ram[a] or s.ram[tostring(a)]) or 0
    ram[#ram + 1] = v
    key[#key + 1] = v
  end
  local owner = game.save.player and game.save.player.id
  local sig = tostring(owner) .. ":" .. table.concat(key, ",")
  if M._last == sig then return true end
  local f = fs()
  if not (f and f.write) then return false end
  local p = M.path()
  local dir = p:match("^(.*)/[^/]+$")
  if dir and f.createDirectory then pcall(f.createDirectory, dir) end
  local ok = pcall(f.write, p, require("src.core.SaveData").encode({ owner = owner, base = a0, ram = ram }))
  if ok then M._last = sig end
  return ok
end

-- CONTINUE: the side file's block over the loaded save, when the save is the
-- one that wrote it (BT_CheckSaveOwnership / CompareLoadedAndSavedPlayerID)
function M.onContinue(game, loaded)
  local T = towerTables(game)
  if not (T and type(loaded) == "table") then return false end
  local side = M.read()
  if not (side and type(side.ram) == "table") then return false end
  local id = loaded.player and loaded.player.id
  if side.owner == nil or id == nil or tonumber(side.owner) ~= tonumber(id) then
    log("side block belongs to another save (" .. tostring(side.owner) .. " vs " .. tostring(id) .. "): state reads 0")
    return false
  end
  local a0 = M.range(T)
  if tonumber(side.base) ~= a0 then return false end
  local s = loaded.polishedTower142
  if type(s) ~= "table" then s = { ram = {} } loaded.polishedTower142 = s end
  s.ram = type(s.ram) == "table" and s.ram or {}
  for i, v in ipairs(side.ram) do
    s.ram[a0 + i - 1] = tonumber(v) or 0
    s.ram[tostring(a0 + i - 1)] = nil
  end
  -- WRAM does not survive a power cycle: the phase-to-phase party areas and
  -- the opponent the last LoadOpponent picked are rebuilt by the routines
  s.party142, s.opponent, s.line = nil, nil, nil
  M._last = nil
  log(("continue: challenge state %d, trainer byte %d"):format(tonumber(side.ram[1]) or 0, tonumber(side.ram[2]) or 0))
  return true
end

-- `special SoftReset` on Polished: back to the title with nothing saved but
-- the SRAM block; Gen2Commands.g2_soft_reset asks this first.  true = done.
function M.softReset(ctx)
  local T = towerTables(ctx and ctx.game)
  if not (T and M._tower) then return false end
  M.flush(T, ctx.game, M._tower.state(ctx.game.save))
  log("SoftReset: SRAM block kept, game not saved")
  ctx.game:returnToTitle()
  return true
end

function M.install(Tower)
  M._tower = Tower
  Tower.afterStore = function(T, game, s) M.flush(T, game, s) end
end

return M
