-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE LAUNCHER'S SIDE OF AN XD DISC: picking, recognising, importing.
--
-- The same seams Colosseum's disc uses (ColosseumLauncher), for version
-- "xd": RomImporter's one-line "-- xd1" hooks call markerLine / moduleReady /
-- manifest / choose; ColosseumLauncher.tryStartPath hands any disc whose
-- header says GXX here first (one "-- xd1" line), so a dropped file, the
-- desktop picker, the imports/ inbox and the Android / iOS picker
-- (picked_rom.gb) all route an XD disc to the XD import.
--
-- RECOGNITION without a stored hash: the header's game code (GXXE = USA) and
-- the file system's shape (XdImport.checkDisc). The `verified` record's hash
-- is the FST SHA-1 computed from the player's disc ("xd-fst:<sha1>"), never a
-- value kept in the repo; RomImporter routes it by `xdDisc`.

local CL = require("src.colosseum.ColosseumLauncher")

local L = {}

L.VERSION = "xd"
L.EXTENSIONS = CL.EXTENSIONS
L.isDiscName = CL.isDiscName

-- the disc's game id from its first bytes (any container CL.isDisc reads)
function L.gameIdOf(path)
  local ok, isDisc, gameId = pcall(CL.isDisc, path)
  if ok and isDisc and type(gameId) == "string" then return gameId end
  return nil
end

-- Is this file an XD disc (any region)? tryStartPath hands it here.
function L.claims(path)
  local id = L.gameIdOf(path)
  return id ~= nil and id:sub(1, 3) == "GXX"
end

-- Identify quickly (header + FST). Returns a `verified` record or nil, why.
function L.identify(path)
  local Base = require("src.colosseum.ColosseumImport")
  local img, err, kind = Base.openDisc(path)
  if not img then
    if kind then
      return nil, ("%s disc images are not supported yet: convert it to ISO or CISO "
        .. "(Dolphin: right-click the game, Convert File)"):format(kind:upper())
    end
    return nil, "could not open the disc image: " .. tostring(err)
  end
  local GcDisc = require("src.colosseum.GcDisc")
  local disc, derr = GcDisc.open(img)
  if not disc then img:close(); return nil, "not a GameCube disc: " .. tostring(derr) end
  local okDisc, why = require("src.xd.XdImport").checkDisc(disc)
  local q = okDisc and require("src.colosseum.DiscIdentity").quick(disc) or nil
  local size = img.size
  img:close()
  if not okDisc then
    why = tostring(why)
    return nil, why:sub(1, 1):upper() .. why:sub(2) .. "."
  end
  return { version = L.VERSION, hash = "xd-fst:" .. q.fstSha1, size = size, quick = true, xdDisc = true,
    fstSha1 = q.fstSha1, gameId = q.gameId }
end

function L.tryStartPath(importer, path, displayName)
  if type(path) ~= "string" or path == "" then return false end
  local verified, why = L.identify(path)
  if not verified then
    importer:setError(why, L.VERSION)
    return true
  end
  importer.chooseVersion = L.VERSION
  local name = displayName or path:match("[^/\\]+$") or path
  importer:startData("", name, path, verified)
  return true
end

-- the manifest the import worker hands XdImport.new
function L.manifest(path)
  local phone = love and love.system and (love.system.getOS() == "Android" or love.system.getOS() == "iOS")
  return { xd = true, discPath = path,
    options = { mips = not phone, cacheVersion = require("src.xd").cacheVersion } }
end

-- ---- picking ----------------------------------------------------------------------------
function L.chooseDisc()
  local prompt = "Choose your Pokemon XD disc image"
  local platform = love.system.getOS()
  local function out(command)
    local pipe = require("src.core.HostShell").popen(command)
    if not pipe then return nil end
    local s = pipe:read("*a"); pipe:close()
    s = s and s:gsub("[\r\n]+$", "") or nil
    if s == "" then return nil end
    return s
  end
  if platform == "OS X" then
    return out(([[osascript -e 'POSIX path of (choose file with prompt "%s" of type {"iso", "gcm", "ciso"})' 2>/dev/null]]):format(prompt))
  elseif platform == "Windows" then
    local script = table.concat({
      "Add-Type -AssemblyName System.Windows.Forms;",
      "$d=New-Object System.Windows.Forms.OpenFileDialog;",
      "$d.Title='" .. prompt .. "';",
      "$d.Filter='GameCube disc (*.iso;*.gcm;*.ciso)|*.iso;*.gcm;*.ciso|All files (*.*)|*.*';",
      "if($d.ShowDialog() -eq 'OK'){[Console]::OutputEncoding=[Text.Encoding]::UTF8; [Console]::Write($d.FileName)}",
    })
    return out('powershell -NoProfile -STA -Command "' .. script .. '"')
  elseif platform == "Linux" then
    local p = out(([[zenity --file-selection --title="%s" --file-filter="GameCube disc | *.iso *.gcm *.ciso" 2>/dev/null]]):format(prompt))
    if p then return p end
    return out([[kdialog --getopenfilename "$HOME" "*.iso *.gcm *.ciso|GameCube disc" 2>/dev/null]])
  end
  return nil
end

local function realPath(rel)
  local ok, dir = pcall(love.filesystem.getRealDirectory, rel)
  if ok and type(dir) == "string" and dir ~= "" then
    local p = dir .. "/" .. rel
    local f = io.open(p, "rb")
    if f then f:close(); return p end
  end
  return rel
end

-- RomImporter:choose hook for the XD page. Returns true (handled).
-- The Android / iOS picker is the Colosseum one (any pick lands as
-- picked_rom.gb; ColosseumLauncher.consumePickedDisc -> tryStartPath, whose
-- "-- xd1" line routes an XD disc here).
L.dialog = function() return L.chooseDisc() end -- tests replace this
function L.choose(importer)
  local os_ = love.system.getOS()
  local desktop = os_ == "Windows" or os_ == "OS X" or os_ == "Linux"
  if desktop and not importer.forceInbox then
    local path = L.dialog()
    if path then
      if L.claims(path) then L.tryStartPath(importer, path)
      elseif not CL.tryStartPath(importer, path) then
        importer:setError("The selected file is not a GameCube disc image.", L.VERSION)
      end
      return true
    end
  end
  for _, rel in ipairs(CL.pendingDiscs()) do
    if not (importer.failedRoms and importer.failedRoms[rel]) then
      local p = realPath(rel)
      if L.claims(p) and L.tryStartPath(importer, p, rel) then return true end
    end
  end
  if desktop then return true end
  if CL.consumePickedDisc(importer) then return true end
  -- phones: the Colosseum picker flow (any file -> picked_rom.gb, checked on focus)
  local fn = love.system and love.system.pickFile
  if (os_ == "Android" or os_ == "iOS") and not importer.forceInbox and type(fn) == "function" then
    pcall(function()
      local B = package.loaded["src.import.LauncherBackdrop"]
      if B and B.holdForPicker then B.holdForPicker() end
    end)
    collectgarbage("collect")
    local ok, opened = pcall(fn)
    if ok and opened then importer.pickPending = true; importer.pickTimer = 0; return true end
  end
  pcall(function() importer:ensureImportsDir() end)
  importer.notice = {
    version = L.VERSION,
    status = "Copy your Pokemon XD disc (.iso / .gcm / .ciso) into:",
    detail = tostring(love.filesystem.getSaveDirectory()) .. "/imports/",
  }
  return true
end

-- ---- readiness (RomImporter markerFor / readyReport) ------------------------------------------
function L.markerLine(version)
  return ("xd-cache:%s:v%d"):format(tostring(version or L.VERSION), require("src.xd").cacheVersion)
end

function L.moduleReady(version)
  local cache = require("src.colosseum.ColosseumCache").open(version or L.VERSION)
  local ok, ready, why = pcall(require("src.xd").isReady, cache)
  if not ok then return false, "isReady failed: " .. tostring(ready) end
  if not ready then return false, why or "the XD cache is incomplete" end
  return true
end

return L
