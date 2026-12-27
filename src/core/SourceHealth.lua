-- andimp1: IS THE GAME'S OWN CODE STILL READABLE?
--
-- Reported from Android (importing Pokemon Red): "module 'src.import.
-- LauncherArt' not found" in the launcher's draw, then "module 'src.import.
-- RomImportTask' not found" on returning from the ROM picker -- for two files
-- that ARE in the APK's game.love.  The tell is the require error itself: it
-- lists preload, "in LOVE paths" (LOVE's C loader) and the stock Lua paths, but
-- NOT LOVE's Lua loader line ("no '...' in LOVE game directories").  LOVE's Lua
-- loader only stays silent when PhysFS says the file EXISTS and reading it then
-- fails (wrap_Filesystem.cpp loader -> w_load -> luax_ioError returns nil, and
-- Lua 5.1's require drops a nil from a searcher without a message).
--
-- That is what an archive deleted from disk while mounted looks like: PhysFS
-- keeps the zip's directory in memory and its first file handle open, so stat
-- still answers, but every NEW file open re-opens the archive BY PATH
-- (nativeIo_duplicate) and fails.  love-android's embed build mounts the game
-- from getCacheDir()/game.love (GameActivity.copyGameInsideArchive), and Android
-- may purge an app's cache directory whenever storage runs low or a "cleaner"
-- app runs -- typically while the player is away in the Files picker.  Every
-- module already required keeps working; every module required for the FIRST
-- time after that point (the box art module when the new game's tile is first
-- drawn, the import worker when the picked ROM comes back) is "not found".
-- A downloaded update payload deleted while mounted fails the same way.
--
-- This module is required at boot (while the archive is still readable) so it
-- is always there to ask; it never requires anything lazily itself.

local SourceHealth = {}

-- Files that exist in every build's archive.  SourceHealth.lua is listed first
-- on purpose: it came from the archive the RUNNING code was loaded from, so a
-- payload deleted from under a new build is caught even when an older bundled
-- game.love would still answer for conf.lua.
SourceHealth.PROBES = { "src/core/SourceHealth.lua", "conf.lua", "main.lua" }

SourceHealth.MESSAGE =
  "Android removed this app's game files while it was in the background "
  .. "(usually low storage, or a cleaner / booster app clearing app caches). "
  .. "Close the app completely and open it again -- your saves and imported "
  .. "games are safe. If it keeps happening, free some storage and keep "
  .. "cleaner apps away from RetroRecomped."

local function fs()
  return love and love.filesystem or nil
end

-- probe(paths) -> true | false, why
-- false only when a file the read path LISTS cannot be read: the one state a
-- healthy install can never be in.  A file that is simply absent is not a
-- failure here (a probe list may name files an older build lacks).
function SourceHealth.probe(paths)
  local f = fs()
  if not (f and f.getInfo and f.read) then return true end
  for _, p in ipairs(paths or SourceHealth.PROBES) do
    local okI, info = pcall(f.getInfo, p)
    if okI and info and info.type ~= "directory" then
      local okR, data = pcall(f.read, p)
      if not okR or type(data) ~= "string" then
        return false, ("'%s' is listed but cannot be read (%s)"):format(
          p, tostring(okR and "read returned nothing" or data))
      end
    end
  end
  return true
end

-- The archive LOVE was started from, when it is a plain file we can look at
-- (Android embed: <cache>/game.love).  nil when unknown or not a file path.
function SourceHealth.sourceFile()
  local f = fs()
  local okS, src = pcall(function() return f and f.getSource and f.getSource() end)
  if not okS or type(src) ~= "string" or not src:lower():match("%.love$") then return nil end
  return src
end

-- true when the source archive is a file path that no longer opens.
function SourceHealth.sourceGone()
  local src = SourceHealth.sourceFile()
  if not src or not (io and io.open) then return false end
  local okO, h = pcall(io.open, src, "rb")
  if okO and h then h:close(); return false end
  return true
end

function SourceHealth.isMissingModuleError(msg)
  return type(msg) == "string" and msg:find("module '[^']+' not found") ~= nil
end

-- A "not found" whose list has no LOVE Lua loader line: LOVE found the file
-- and could not read it (see the top of this file).
function SourceHealth.looksUnreadable(msg)
  return SourceHealth.isMissingModuleError(msg)
    and not msg:find("in LOVE game directories", 1, true)
    and msg:find("in LOVE paths", 1, true) ~= nil
end

-- broken() -> true, why | false
function SourceHealth.broken()
  local ok, why = SourceHealth.probe()
  if not ok then return true, why end
  if SourceHealth.sourceGone() then
    return true, "the game archive " .. tostring(SourceHealth.sourceFile()) .. " is gone"
  end
  return false
end

-- explain(msg) -> text | nil
-- The paragraph to put in front of a crash whose cause is the vanished
-- archive, so the player is told what happened and what to do.
function SourceHealth.explain(msg)
  if not SourceHealth.isMissingModuleError(msg) then return nil end
  local isBroken, why = SourceHealth.broken()
  if not isBroken and not SourceHealth.looksUnreadable(msg) then return nil end
  return SourceHealth.MESSAGE .. "\n(" .. tostring(why or "the module file is listed but unreadable") .. ")"
end

-- require(name) -> module | nil, err
-- For lazily-loaded modules on a draw or input path: a missing module must not
-- take the launcher down with it.
function SourceHealth.require(name)
  local ok, mod = pcall(require, name)
  if ok then return mod end
  print(("source health: require %s failed: %s"):format(tostring(name), tostring(mod):gsub("\n%s*", " | ")))
  return nil, mod
end

return SourceHealth
