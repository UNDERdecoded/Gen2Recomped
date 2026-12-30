-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE LAUNCHER'S SIDE OF A COLOSSEUM DISC: picking, recognising, importing.
--
-- A cartridge goes through RomImporter's byte path: read it whole, SHA-1 it,
-- route by hash. A 1.4 GB disc cannot (it would be held in memory twice and
-- hashed for ~48 s), so RomImporter hands any disc image here first, through
-- a handful of one-line hooks:
--
--   * startPath / filedropped -> tryStartPath: sniff the first 32 KB; a
--     GameCube disc is identified by its header and FST hash (instant, no
--     full read) and enters RomImporter:startData with a `verified` record,
--     so the rest of the import -- the worker thread, the progress bar, the
--     ImportRecovery breadcrumbs, the PS5 pack, the completion marker -- is
--     the launcher's own, unchanged. The bytes argument is "".
--   * choose("colosseum") -> chooseDisc: a picker filtered to .iso/.gcm/
--     .ciso on desktop; on Android/consoles the save directory's imports/
--     folder (and its root) is scanned for a disc image instead.
--   * markerFor / readyReport -> markerLine / moduleReady.
--
-- The import itself (worker thread) is src/colosseum/ColosseumImport.lua.

local L = {}

L.VERSION = "colosseum"
L.EXTENSIONS = { "iso", "gcm", "ciso" }

function L.isDiscName(name)
  local n = tostring(name or ""):lower()
  for _, e in ipairs(L.EXTENSIONS) do
    if n:sub(-#e - 1) == "." .. e then return true end
  end
  return false
end

local function GV() return require("src.core.GameVersion") end

-- First `n` bytes of a file: a real path (io) or a save-directory path.
function L.head(path, n)
  n = n or 0x8000
  local f = io.open(path, "rb")
  if f then
    local d = f:read(n); f:close()
    return d, "io"
  end
  if love and love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(path, "file") then
    local lf = love.filesystem.newFile(path)
    if lf and lf:open("r") then
      local d = lf:read(n); lf:close()
      return d, "love"
    end
  end
  return nil
end

-- Is this file a GameCube disc image (any game)? Returns true, gameId, kind.
function L.isDisc(path)
  local head = L.head(path, 0x8000 + 8)
  if type(head) ~= "string" then return false end
  local DiscImage = require("src.colosseum.DiscImage")
  local kind = DiscImage.sniff(head)
  if kind == "iso" then return true, head:sub(1, 6), kind end
  if kind == "ciso" and #head >= 0x8006 then return true, head:sub(0x8001, 0x8006), kind end
  if kind == "gcz" or kind == "rvz" or kind == "wia" then return true, nil, kind end
  return false
end

-- Identify a disc quickly (header + FST SHA-1). Returns a `verified`
-- record for RomImporter:startData, or nil and a message for the player.
function L.identify(path)
  local Import = require("src.colosseum.ColosseumImport")
  local img, err, kind = Import.openDisc(path)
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
  local q = require("src.colosseum.DiscIdentity").quick(disc)
  local size = img.size
  img:close()
  local info = GV().info(L.VERSION)
  if q.gameCode ~= info.gameCode then
    if q.gameCode:sub(1, 3) == "GC6" then
      return nil, ("This is Pokemon Colosseum %s (%s); only the USA disc (GC6E01) is supported so far.")
        :format(q.gameCode == "GC6P" and "(Europe)" or q.gameCode == "GC6J" and "(Japan)" or "", q.gameId)
    end
    return nil, ("This GameCube disc (%s, %s) is not a supported game. Pokemon Colosseum (USA) is.")
      :format(tostring(q.gameId), tostring(q.name))
  end
  if q.fstSha1 ~= info.fstSha1 then
    return nil, ("This Pokemon Colosseum disc's file table (SHA-1 %s) does not match the retail USA disc; "
      .. "modified or damaged discs are not supported."):format(q.fstSha1)
  end
  -- the import checks the content of every archive it reads (fsysMd5);
  -- the record carries the registry's Redump hash so the launcher's routing
  -- and completion marker key on the same identity as every other game
  return { version = L.VERSION, hash = info.sha1, size = size, quick = true, fstSha1 = q.fstSha1,
    gameId = q.gameId }
end

-- RomImporter:startPath / filedropped hook: true when the file was a disc
-- (handled here: started, or an error shown), false to let the cartridge
-- path take it.
function L.tryStartPath(importer, path, displayName)
  if type(path) ~= "string" or path == "" then return false end
  local isDisc = L.isDiscName(path)
  local sniffed, _, kind = L.isDisc(path)
  if not (isDisc or sniffed) then return false end
  if sniffed and require("src.xd.XdLauncher").claims(path) then return require("src.xd.XdLauncher").tryStartPath(importer, path, displayName) end -- xd1: a Pokemon XD disc (GXX..) imports as XD
  if not sniffed and isDisc then
    importer:setError("The selected file is not a GameCube disc image.", L.VERSION)
    return true
  end
  if kind == "gcz" or kind == "rvz" or kind == "wia" then
    importer:setError(("%s disc images are not supported yet: convert it to ISO or CISO "
      .. "(Dolphin: right-click the game, Convert File)."):format(kind:upper()), L.VERSION)
    return true
  end
  local verified, why = L.identify(path)
  if not verified then
    importer:setError(why, L.VERSION)
    return true
  end
  local name = displayName or path:match("[^/\\]+$") or path
  importer:startData("", name, path, verified)
  return true
end

-- The manifest the import worker hands ColosseumImport.new.
function L.manifest(path)
  local phone = love and love.system and (love.system.getOS() == "Android" or love.system.getOS() == "iOS")
  return { colosseum = true, discPath = path,
    -- phones: no DXT1 mip chain at import (most of their GPUs decode DXT1 to
    -- RGBA at load anyway, and build mips on the GPU); 5x faster import
    options = { mips = not phone,
      -- read here on the main thread: the worker's require of the package can fail on some Androids
      cacheVersion = require("src.colosseum").cacheVersion } }
end

-- ---- picking ----------------------------------------------------------------------------
-- The same discipline as RomImporter's pickers (#254): let SDL see the
-- button-up before the dialog blocks the loop, then go through HostShell's
-- one popen seam.
local function releasePointerGrab()
  if not (love.mouse and love.mouse.isDown and love.event and love.event.pump and love.timer) then return end
  local deadline = love.timer.getTime() + 1
  while love.mouse.isDown(1, 2, 3) do
    love.event.pump()
    if love.timer.getTime() > deadline then break end
    love.timer.sleep(0.005)
  end
end

local function commandOutput(command)
  releasePointerGrab()
  local pipe = require("src.core.HostShell").popen(command)
  if not pipe then return nil end
  local out = pipe:read("*a")
  pipe:close()
  out = out and out:gsub("[\r\n]+$", "") or nil
  if out == "" then return nil end
  return out
end

-- A native file dialog for a disc image (desktop). Returns a path or nil.
function L.chooseDisc()
  local prompt = "Choose your Pokemon Colosseum disc image"
  local platform = love.system.getOS()
  if platform == "OS X" then
    return commandOutput(([[osascript -e 'POSIX path of (choose file with prompt "%s" of type {"iso", "gcm", "ciso"})' 2>/dev/null]]):format(prompt))
  elseif platform == "Windows" then
    local script = table.concat({
      "Add-Type -AssemblyName System.Windows.Forms;",
      "$d=New-Object System.Windows.Forms.OpenFileDialog;",
      "$d.Title='" .. prompt .. "';",
      "$d.Filter='GameCube disc (*.iso;*.gcm;*.ciso)|*.iso;*.gcm;*.ciso|All files (*.*)|*.*';",
      "if($d.ShowDialog() -eq 'OK'){[Console]::OutputEncoding=[Text.Encoding]::UTF8; [Console]::Write($d.FileName)}",
    })
    return commandOutput('powershell -NoProfile -STA -Command "' .. script .. '"')
  elseif platform == "Linux" then
    local path = commandOutput(([[zenity --file-selection --title="%s" --file-filter="GameCube disc | *.iso *.gcm *.ciso" 2>/dev/null]]):format(prompt))
    if path then return path end
    return commandOutput([[kdialog --getopenfilename "$HOME" "*.iso *.gcm *.ciso|GameCube disc" 2>/dev/null]])
  end
  return nil
end

-- Disc images waiting in the save directory: imports/ first, then the root.
function L.pendingDiscs()
  local out = {}
  if not (love and love.filesystem and love.filesystem.getDirectoryItems) then return out end
  for _, dir in ipairs({ "imports", "" }) do
    for _, name in ipairs(love.filesystem.getDirectoryItems(dir) or {}) do
      if name:sub(1, 1) ~= "." and L.isDiscName(name) then
        local rel = dir == "" and name or (dir .. "/" .. name)
        if love.filesystem.getInfo(rel, "file") then out[#out + 1] = rel end
      end
    end
  end
  return out
end

-- A save-directory path as a real one when io can open it (the worker reads
-- with io first; love.filesystem works too, just through PhysFS).
local function realPath(rel)
  local ok, dir = pcall(love.filesystem.getRealDirectory, rel)
  if ok and type(dir) == "string" and dir ~= "" then
    local p = dir .. "/" .. rel
    local f = io.open(p, "rb")
    if f then f:close(); return p end
  end
  return rel
end

-- ANDROID PICKER (user report 2026-12-17: "Import disc doesn't open the file
-- picker like my other games do"). The native bridge (love.system.pickFile,
-- System.cpp) copies ANY pick to the fixed basename picked_rom.gb, so a disc
-- image arrives under that name; it is recognised by its content (L.isDisc),
-- never read whole like a cartridge.
L.PICKED = "picked_rom.gb"

-- RomImporter:focus hook: a picked disc waiting under picked_rom.gb -> start
-- it here and answer true; anything else -> false (the cartridge path runs).
function L.consumePickedDisc(importer)
  if not (love and love.filesystem and love.filesystem.getInfo(L.PICKED, "file")) then return false end
  if importer.failedRoms and importer.failedRoms[L.PICKED] then return false end
  if importer.workState == "working" then return false end -- discback: an import is running
  local p = realPath(L.PICKED)
  if not L.isDisc(p) then return false end
  -- discback: coming back to the launcher imported the same disc again (the app's own copy of the pick is still there after an
  -- import). Only what the picker has just brought, or what is not imported yet, starts by itself
  local xd = require("src.xd.XdLauncher")
  local version = xd.claims(p) and xd.VERSION or L.VERSION
  if not importer.pickPending and importer.ready and importer.ready[version] then return false end
  importer.pickPending = nil
  importer.chooseVersion = L.VERSION
  return L.tryStartPath(importer, p, L.PICKED)
end

local function openAndroidPicker(importer)
  local fn = love.system and love.system.pickFile
  if type(fn) ~= "function" then return false end
  -- the same release the cartridge pickers do (RomImporter releaseForPicker)
  pcall(function()
    local B = package.loaded["src.import.LauncherBackdrop"]
    if B and B.holdForPicker then B.holdForPicker() end
  end)
  collectgarbage("collect")
  local ok, opened = pcall(fn)
  if not (ok and opened) then return false end
  importer.pickPending = true
  importer.pickTimer = 0
  return true
end

-- RomImporter:choose hook for the Colosseum tab. Returns true (handled).
function L.choose(importer)
  local os_ = love.system.getOS()
  local desktop = os_ == "Windows" or os_ == "OS X" or os_ == "Linux"
  if desktop and not importer.forceInbox then
    local path = L.chooseDisc()
    if path then
      if not L.tryStartPath(importer, path) then
        importer:setError("The selected file is not a GameCube disc image.", L.VERSION)
      end
      return true
    end
  end
  for _, rel in ipairs(L.pendingDiscs()) do
    if not (importer.failedRoms and importer.failedRoms[rel]) then
      local p = realPath(rel)
      -- shown with its folder, so the launcher never treats it as a
      -- consumed root-level pick to delete (RomImporter's Android cleanup)
      if L.tryStartPath(importer, p, rel) then return true end
    end
  end
  if desktop then return true end -- the dialog was cancelled
  -- Android: a disc picked earlier and still waiting, else open the picker
  if L.consumePickedDisc(importer) then return true end
  -- tex r7: iOS builds carry the same picker bridge (mobile/ios GRPickerBridge: any file -> picked_rom.gb)
  if (os_ == "Android" or os_ == "iOS") and not importer.forceInbox and openAndroidPicker(importer) then return true end
  local saveDir = love.filesystem.getSaveDirectory()
  pcall(function() importer:ensureImportsDir() end)
  importer.notice = {
    version = L.VERSION,
    status = "Copy your Colosseum disc (.iso / .gcm / .ciso) into:",
    detail = tostring(saveDir) .. "/imports/",
  }
  return true
end

-- ---- readiness (RomImporter markerFor / readyReport) ------------------------------------------
function L.markerLine(version)
  local info = GV().info(version or L.VERSION) or {}
  return ("colosseum-cache:%s:v%d:%s"):format(tostring(version or L.VERSION),
    require("src.colosseum").cacheVersion, tostring(info.sha1))
end

function L.moduleReady(version)
  local cache = require("src.colosseum.ColosseumCache").open(version or L.VERSION)
  local ok, ready, why = pcall(require("src.colosseum").isReady, cache)
  if not ok then return false, "isReady failed: " .. tostring(ready) end
  if not ready then return false, why or "the Colosseum cache is incomplete" end
  return true
end

return L
