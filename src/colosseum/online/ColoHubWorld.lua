-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM ON THE LAUNCHER'S LINK HUB (online round 1).
--
-- The hub (src/online/hub, run by the launcher in a love.thread) hosts an
-- always-on world for one game (hub config world.game). For a cartridge it
-- loads that game's data (GameData: the cache's pokemon.lua) to check mons;
-- Colosseum's cache has no such file (round 2: Colosseum mons are checked
-- by ColoLink.inspectColo, shape and ranges only on the hub), so
-- the hub world for Colosseum runs on ColoCompat's stand-in data (the same
-- hello and map set every Colosseum player sends). Hooks, one line each:
--
--   WorldEmbed.new            data() when cfg.game is "colosseum"
--   LauncherHub.installedGames addInstalled(out, root): Colosseum is listed
--                             when its cache is imported (so HUB SETTINGS
--                             can give the world to it)
--   LauncherHubScreen.readyGames  launcherOffers(): the game pickers of
--                             HOST WITH FRIENDS / JOIN FRIEND list Colosseum
--
-- Pure apart from io.open on the cache's index files.

local H = {}

H.GAME = "colosseum"

-- the data a hub world for Colosseum runs on (registers the family first:
-- the hub thread is its own Lua state)
function H.data(game)
  local Compat = require("src.colosseum.online.ColoCompat")
  Compat.register()
  if game == Compat.XD then -- hubw1: the hub's XD world (its own family / map set)
    pcall(function() require("src.colosseum.online.ColoLink").installHostCheck() end)
    pcall(function() require("src.colosseum.online.ColoLinkWhy9").installHostLog() end)
    return Compat.xdStubData()
  end
  -- round 2: the hub checks Colosseum trade / battle messages too
  pcall(function() require("src.colosseum.online.ColoLink").installHostCheck() end)
  -- round 9: every session end is logged with its reason (ColoLinkWhy9)
  pcall(function() require("src.colosseum.online.ColoLinkWhy9").installHostLog() end)
  return Compat.stubData()
end

local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close() return true end
  return false
end

-- the Colosseum cache folder under a launcher cache root, when imported
function H.cacheDir(root)
  if type(root) ~= "string" or root == "" then return nil end
  local GameVersion = require("src.core.GameVersion")
  local prefix = GameVersion.cachePrefix and GameVersion.cachePrefix(H.GAME) or "colosseum/"
  local dir = root .. "/" .. (prefix or "colosseum/") .. "data/generated"
  if exists(dir .. "/colosseum_done.lua") then return dir end
  return nil
end

-- LauncherHub.installedGames: add Colosseum (no GTS pool: no mons on the wire yet)
function H.addInstalled(out, root)
  if type(out) ~= "table" then return end
  pcall(H.addInstalledXd, out, root) -- hubw1
  for _, g in ipairs(out) do if g.id == H.GAME then return end end
  local dir = H.cacheDir(root)
  if not dir then return end
  local GameVersion = require("src.core.GameVersion")
  local info = GameVersion.VERSIONS and GameVersion.VERSIONS[H.GAME] or {}
  out[#out + 1] = { id = H.GAME, name = info.launcherName or info.label or "Pokemon Colosseum", dir = dir }
end

-- hubw1: XD's cache (<root>/xd/data/generated, colosseum_done.lua + xd_battle4.lua) -> HUB SETTINGS can give it the world
function H.addInstalledXd(out, root)
  for _, g in ipairs(out) do if g.id == "xd" then return end end
  if type(root) ~= "string" or root == "" then return end
  local GameVersion = require("src.core.GameVersion")
  local prefix = GameVersion.cachePrefix and GameVersion.cachePrefix("xd") or "xd/"
  local dir = root .. "/" .. (prefix or "xd/") .. "data/generated"
  if not (exists(dir .. "/colosseum_done.lua") and exists(dir .. "/xd_battle4.lua")) then return end
  local info = GameVersion.VERSIONS and GameVersion.VERSIONS.xd or {}
  out[#out + 1] = { id = "xd", name = info.launcherName or info.label or "Pokemon XD", dir = dir }
end

-- LauncherHubScreen.readyGames: Colosseum is offered in the game pickers
-- (its worlds; a trade / battle code tells the player it is not there yet).
-- hubw1: XD too (its runtime is Colosseum's: ColoOnline, worlds, LINK).
function H.launcherOffers(game) return true end

return H
