-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md).

-- ANDROID'S STORAGE GRANT FOR A CHOSEN GAME-DATA FOLDER (docs/data-location.md).
--
-- A folder outside the app's own directories (Browse... in CHOOSE STORAGE)
-- is written with POSIX io.open, which Android 11+ allows only with "All
-- files access" (MANAGE_EXTERNAL_STORAGE; WRITE_EXTERNAL_STORAGE before 11).
-- GameActivity asks once, when the folder is picked. Nothing asked again when
-- the grant was missing LATER -- reinstalled app, grant revoked, a prompt that
-- another runtime permission dialog cancelled -- and the launcher just fell
-- back to the app folder in silence. This asks through the bridges the APK
-- already has (love.system.hasStorageAccess / requestStorageAccess /
-- pathIsAppOwned), and on the way back (love.focus) re-applies the folder.
--
-- Every function is a no-op off Android and on an APK without the bridges.

local A = {}

-- andimp1: required HERE, at boot, while the game archive is still readable --
-- the check below runs exactly when it may not be any more.
local SourceHealth = require("src.core.SourceHealth")

local function bridge(name)
  local sys = love and love.system
  return sys and type(sys[name]) == "function" and sys[name] or nil
end

local function isAndroid()
  return love and love.system and love.system.getOS and love.system.getOS() == "Android"
end

-- true when `path` needs the shared-storage grant and does not have it
function A.needsGrant(path)
  if not isAndroid() or type(path) ~= "string" or path == "" then return false end
  local has, owned = bridge("hasStorageAccess"), bridge("pathIsAppOwned")
  if not (has and owned and bridge("requestStorageAccess")) then return false end
  local okO, isOwned = pcall(owned, path)
  if okO and isOwned then return false end
  local okH, granted = pcall(has)
  return not (okH and granted)
end

-- Ask for the grant for `path` (the system screen / prompt opens over the
-- launcher) and remember the folder so focus() can re-apply it. True when
-- the prompt was raised.
function A.ask(importer, path)
  if not A.needsGrant(path) then return false end
  local ok = pcall(bridge("requestStorageAccess"))
  if not ok then return false end
  importer._storageAskFor = path
  importer.settingsNotice = "Android needs \"All files access\" to use " .. tostring(path)
    .. ". Allow it on the screen that opened, then come back."
  importer._settingsRowCache = nil
  return true
end

-- Once per launch: a folder chosen earlier that is unusable now only for want
-- of the grant asks for it again instead of falling back without a word.
function A.checkStored(importer)
  if importer._storageChecked then return end
  importer._storageChecked = true
  if not isAndroid() then return end
  local SaveData = require("src.core.SaveData")
  local raw = SaveData.dataDirSetting()
  if not raw or SaveData.isPortable() then return end
  if SaveData.dataDirProblem() == nil then return end
  A.ask(importer, raw)
end

-- Back from the system screen: with the grant now in hand, apply the folder.
function A.focus(importer, f)
  local path = importer._storageAskFor
  if not (f and path) then return end
  if A.needsGrant(path) then return end   -- still not granted: keep waiting
  importer._storageAskFor = nil
  importer:setDataDir(path)
end

-- andimp1: A.sourceLost(importer) -> true when the game's own files can no
-- longer be read (Android purged <cache>/game.love, or a mounted update payload
-- was deleted).  Recovers with ONE process restart -- a fresh process re-copies
-- the archive -- and never loops: a second loss within RESTART_GAP seconds
-- shows the explanation instead.  Saves and the imported cache live in the
-- save directory, which is untouched.
A.RESTART_MARK = "source_lost_restart.txt"
A.RESTART_GAP = 120
function A.sourceLost(importer)
  local isBroken, why = SourceHealth.broken()
  if not isBroken then return false end
  print("source health: game files unreadable on focus -- " .. tostring(why))
  local now = os.time()
  local last = tonumber(love.filesystem.read(A.RESTART_MARK) or "")
  local HostShell = package.loaded["src.core.HostShell"]
  if not (last and now - last < A.RESTART_GAP) and HostShell and HostShell.restart then
    pcall(love.filesystem.write, A.RESTART_MARK, tostring(now))
    importer.status = "Restarting"
    importer.detail = SourceHealth.MESSAGE
    pcall(HostShell.restart)
    return true
  end
  if importer.setError then pcall(importer.setError, importer, SourceHealth.MESSAGE) end
  return true
end

-- wired into the launcher (RomImporter's tail): the boot check from update,
-- the re-apply from focus, and an ask after a folder change that failed
function A.install(RI)
  local origUpdate = RI.update
  RI.update = function(self, ...)
    if not self._storageChecked then pcall(A.checkStored, self) end
    return origUpdate(self, ...)
  end
  local origFocus = RI.focus
  RI.focus = function(self, f, ...)
    -- andimp1: back from the picker (or any app switch) with the game archive
    -- gone from under us -- see src/core/SourceHealth.lua.  Everything past
    -- this point would die on its first lazy require (the reported crash), so
    -- stop here and recover instead.
    if f and isAndroid() and A.sourceLost(self) then return end
    local r = origFocus and origFocus(self, f, ...)
    pcall(A.focus, self, f)
    return r
  end
  local origSet = RI.setDataDir
  RI.setDataDir = function(self, path, ...)
    local r = origSet(self, path, ...)
    if path ~= nil and path ~= "" then
      local okR, report = pcall(function() return require("src.import.CacheFs").rootReport() end)
      if not r or not (okR and report and report.kind == "custom") then pcall(A.ask, self, path) end
    end
    return r
  end
end

return A
