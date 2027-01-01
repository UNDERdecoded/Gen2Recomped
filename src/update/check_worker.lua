-- Background worker for the self-update flow (driven by src/update/Check.lua).
--
-- Runs on a love.thread so no curl call, sha256 pass or archive probe ever
-- touches the render thread.  Talks over two channels:
--   "update_check_cmd"   in:  { cmd = "check" | "download" | "quit" }
--   "update_check_state" out: { status, latest, progress, error }
--
-- Transport is whichever one HostShell.transport() resolves: curl shelled out
-- through HostShell.popen (macOS, Windows 10+, desktop Linux), the Android JNI
-- download bridge serviced by the main thread, or LOVE's lua-https on iOS or the
-- UWP love.dll's download call on Xbox, both of which run right here on this
-- thread.  Everything is wrapped so a
-- missing curl, an HTTP error, or a hung download degrades to an
-- "error"/"needs_full" state rather than blocking or crashing the game.  A
-- host with neither (the Switch, an Xbox UWP container) is the notify-only
-- leg: it reports what the newest release is and cannot fetch it, and says so
-- in the log rather than falling silent.
--
-- Fresh love threads do not carry the "src.*" package searcher, so sibling
-- modules are pulled in with love.filesystem.load exactly like
-- src/core/chip_worker.lua does.  Semver and Boot are authored in parallel; we
-- load them defensively and degrade (a local semver fallback, a permissive
-- gate) if they are not present yet.

require("love.thread")
require("love.filesystem")
require("love.data")
require("love.timer")
require("love.system")

local function loadModule(path)
  local ok, chunk = pcall(love.filesystem.load, path)
  if not ok or type(chunk) ~= "function" then return nil end
  local ok2, mod = pcall(chunk)
  if not ok2 then return nil end
  return mod
end

local Json    = loadModule("src/link/Json.lua")
local Version = loadModule("src/core/Version.lua")
local Semver  = loadModule("src/update/Semver.lua")
local Payload = loadModule("src/update/Payload.lua")
local HostShell = loadModule("src/core/HostShell.lua")
-- Boot's and Check's top-level requires cannot resolve in this thread (no
-- src.* searcher), which would leave them nil -- and a nil Boot leaves the
-- minShell gate permanently permissive.  Seed the loaded table first.
if Semver then package.loaded["src.update.Semver"] = Semver end
if Payload then package.loaded["src.update.Payload"] = Payload end
-- upd1: the native extras (the Discord SDK library a payload cannot bring)
local Native  = loadModule("src/update/Native.lua")
if Native then package.loaded["src.update.Native"] = Native end
local Check   = loadModule("src/update/Check.lua")
local Boot    = loadModule("src/update/Boot.lua")

local cmdCh   = love.thread.getChannel("update_check_cmd")
local stateCh = love.thread.getChannel("update_check_state")

-- EVERY TERMINAL STATE SAYS SO IN THE LOG.
--
-- The launcher banner renders four of the eight states (available,
-- downloading, ready, needs_full) and draws nothing for the other four, so
-- "uptodate", "error" and "idle" are invisible by design -- which means a
-- platform that gave up looked exactly like a platform with no updater.  This
-- is the same treatment the audio stack gets ("chip audio: music path = ...").
local announced = {}
local extrasState -- upd1: { state, version, why } of the native extras, carried on every post
local function post(t)
  if type(t) == "table" and t.extras == nil then t.extras = extrasState end -- upd1
  local status = type(t) == "table" and t.status or "?"
  if status ~= "checking" and status ~= "downloading" and not announced[status] then
    announced[status] = true
    print(("update: %s%s%s"):format(status,
      (type(t) == "table" and t.latest) and (" latest=" .. tostring(t.latest)) or "",
      (type(t) == "table" and t.error) and (" -- " .. tostring(t.error)) or ""))
  end
  stateCh:push(t)
end

local osName    = (love.system and love.system.getOS and love.system.getOS()) or ""
local isWindows = osName == "Windows"
local saveDir   = love.filesystem.getSaveDirectory()

-- DERIVED FROM Check.REPO, which is the one place the repository is named.
-- This line used to spell the slug out a second time, so moving the repo in
-- Check.lua moved the releases page the player is sent to and left the API the
-- check actually calls pointing at the old one -- a check that reports "release
-- check failed" on every platform while the button beside it opens the right
-- page.  The fallback is only for a thread where Check would not load at all.
local REPO = (Check and Check.REPO) or nil
local API_URL = REPO
  and ("https://api.github.com/repos/" .. REPO .. "/releases/latest")
  or nil
-- upd1: a local release document for offline update rehearsals (a file:// URL
-- curl can read, e.g. a folder made to look like a release). Never set in a
-- shipped build; the default above is what players use.
local apiOverride = os.getenv("POKEPORT_UPDATE_RELEASE_URL")
if apiOverride and apiOverride ~= "" then API_URL = apiOverride end

-- upd1: which native extras this host takes (src/update/Native.lua)
local nativePlat, nativeWhy
if Native then
  local arch = (rawget(_G, "jit") and jit.arch) or nil
  nativePlat, nativeWhy = Native.platformKey(osName, arch)
end

-- the release picked by the last "check"; kept between commands so "download"
-- knows the payload url/size/name without re-fetching
local pending = nil

-- ---------------------------------------------------------------------------
-- transport
-- ---------------------------------------------------------------------------
--
-- There are two, and the difference between them is why this file used to kill
-- the app on Android:
--
--   curl        desktop only -- macOS, Windows 10+, desktop Linux.  Shelled
--               out from this thread, which is exactly what this thread is
--               for.  Harmless anywhere it exists.
--   the bridge  love.system.httpDownload.  NOT part of LOVE: it is a JNI call
--               into GameActivity.httpDownload that our vendored liblove
--               exports (#597), and it is Android's only transport.
--
-- This worker used to call the bridge itself, as
-- `love.system.httpDownload(url, "update_fetch_1786.tmp")`.  Three things
-- were wrong with that, and all three are Android-only:
--
--   1. a SAVE-DIRECTORY-RELATIVE path where the bridge documents an ABSOLUTE
--      host path (see HostShell.httpDownload);
--   2. userAgent and accept left nil, where every other caller in the tree
--      passes a defaulted User-Agent -- a JNI wrapper that hands a null
--      straight to NewStringUTF aborts the process rather than raising;
--   3. from a love.thread, which no other bridge call in the tree does.
--
-- The app closed the instant the launcher came up, with no Lua error and no
-- error screen.  That is the signature of a native abort: it is below Lua, so
-- neither the pcall around Check.start nor love.threaderror can see it.
--
-- So this worker no longer touches JNI at all.  It asks the MAIN thread to run
-- the bridge and waits for the answer; Check.lua services those requests in
-- drain() through HostShell.httpDownload -- the same absolute-path,
-- defaulted-agent call the mod index has been making on Android since #597.
-- Desktop never sends one: curl resolves first, and this thread behaves
-- exactly as it always did.

local function shq(s)
  s = tostring(s)
  if isWindows then
    return '"' .. s:gsub('"', '') .. '"'
  end
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local BRIDGE_REQ = "update_bridge_req"
local BRIDGE_RES = "update_bridge_res"
local bridgeReqCh = love.thread.getChannel(BRIDGE_REQ)
local bridgeResCh = love.thread.getChannel(BRIDGE_RES)

-- WHICH TRANSPORT.  Asked of HostShell, not answered again here.
--
-- This file used to carry its own byte-for-byte copy of haveCurl and its own
-- Android bridge test, so "can this build fetch?" had three answers in the
-- tree -- here, in HostShell.canFetch, and in Platform.canFetchRemote -- and
-- the self-updater was gated on a different one from the mod index.  The curl
-- probe is also a process spawn, and HostShell.popen now refuses outright on a
-- host that cannot spawn (the Switch and a UWP container, where io.popen does
-- not return nil but RAISES), so the console ports no longer pay for a
-- throw-and-catch to learn what the OS name already said.
--
-- "curl" | "bridge" | "https" | "uwp" | false, resolved once.  curl wins where both exist so
-- desktop behaviour is bit-for-bit what it was.
local transportAnnounced
local function resolveTransport()
  if not (HostShell and HostShell.transport) then return false end
  local kind, why = HostShell.transport()
  if not transportAnnounced then
    transportAnnounced = true
    print(("update: transport = %s%s"):format(kind or "none",
      (not kind) and (" (" .. tostring(why) .. ")") or ""))
  end
  return kind or false
end

local function canFetch()
  return resolveTransport() ~= false
end

-- Hand one fetch to the main thread and block until it answers.  destRel is
-- save-directory relative; the servicer makes it absolute.
--
-- The wait is bounded because the main thread only services these while the
-- launcher is polling Check.state() -- once the player boots a game nobody is
-- listening, and an unbounded demand() here would hold the process open at
-- quit (#339).  A timeout degrades to "no update offered", which is the
-- failure mode this whole file is designed around.
local bridgeSeq = 0
local function bridgeFetch(url, destRel, accept, timeout, big)
  bridgeSeq = bridgeSeq + 1
  local seq = bridgeSeq
  -- A bridge that is safe off the main thread (the PS5's libcurl) is called
  -- right here, so the launcher keeps drawing while GitHub answers.
  if HostShell.bridgeAnyThread and HostShell.bridgeAnyThread() then
    local okDir, saveDir = pcall(love.filesystem.getSaveDirectory)
    if not okDir or type(saveDir) ~= "string" or saveDir == "" then return false end
    local okCall, got = pcall(HostShell.httpDownload, url, saveDir .. "/" .. destRel,
      "Gen2Recomped-updater", accept)
    return okCall and got and true or false
  end
  bridgeResCh:clear() -- strictly synchronous: never more than one in flight
  bridgeReqCh:push({
    seq = seq, url = url, dest = destRel, accept = accept,
    -- `big` makes the main thread post the downloading state and let one frame
    -- draw before it blocks on the transfer (see serviceBridgeRequests); the
    -- version and size ride along only so that log line can name them.
    big = big and true or nil,
    version = big and big.version or nil,
    size = big and big.size or nil,
  })
  if big then timeout = 3600 end -- upd2: a big file on a slow line (it runs in the background now; Check's quit answers it)
  local res = bridgeResCh:demand(timeout or 45)
  return type(res) == "table" and res.seq == seq and res.ok == true
end

-- Give me this small text resource, or nil.  Every call site treats it that
-- way; the name is kept so the diff stays readable.
local function curlCapture(url)
  local how = resolveTransport()
  if how == "bridge" then
    local dest = ("update_fetch_%d.tmp"):format(bridgeSeq + 1)
    love.filesystem.remove(dest)
    local ok = bridgeFetch(url, dest, "application/vnd.github+json")
    local body = ok and love.filesystem.read(dest) or nil
    love.filesystem.remove(dest)
    if type(body) ~= "string" or body == "" then return nil end
    return body
  end
  if how == "https" or how == "uwp" then
    local body = HostShell.httpGet(url, "Gen2Recomped-updater",
      "application/vnd.github+json")
    return body
  end
  if how ~= "curl" then return nil end
  local cmd = "curl -fsSL --connect-timeout 10 --max-time 40 "
    .. "-H " .. shq("User-Agent: Gen2Recomped-updater") .. " "
    .. "-H " .. shq("Accept: application/vnd.github+json") .. " "
    .. shq(url)
  local pipe = HostShell.popen(cmd)
  if not pipe then return nil end
  local readOk, out = pcall(function() return pipe:read("*a") end)
  pcall(function() pipe:close() end)
  if not readOk or not out or out == "" then return nil end
  return out
end

-- ---------------------------------------------------------------------------
-- version compare (Semver per contract item 5, with a local fallback)
-- ---------------------------------------------------------------------------

local function parseTriple(s)
  s = (tostring(s):gsub("^[vV]", ""))
  local a, b, c = s:match("^(%d+)%.(%d+)%.(%d+)")
  if not a then return nil end
  return { tonumber(a), tonumber(b), tonumber(c) }
end

-- -1 | 0 | 1 for a<b | a==b | a>b
local function compareVersions(a, b)
  if Semver and Semver.compare then
    local ok, r = pcall(Semver.compare, a, b)
    if ok and r ~= nil then return r end
  end
  local pa, pb = parseTriple(a), parseTriple(b)
  if not pa or not pb then return 0 end
  for i = 1, 3 do
    if pa[i] ~= pb[i] then return pa[i] < pb[i] and -1 or 1 end
  end
  return 0
end

-- ---------------------------------------------------------------------------
-- verification and the shell gate
-- ---------------------------------------------------------------------------

local function sha256hex(data)
  local digest = love.data.hash("sha256", data)
  if type(digest) == "userdata" and digest.getString then
    digest = digest:getString()
  end
  return love.data.encode("string", "hex", digest)
end

-- Confirm the save-dir file `rel` hashes to the sum listed for `payloadName`.
local function verifyPayload(rel, payloadName, sumsText)
  local want = Check.parseSums(sumsText, payloadName)
  if not want then return false, "no checksum for " .. payloadName end
  local data = love.filesystem.read(rel)
  if not data then return false, "cannot read downloaded payload" end
  if sha256hex(data):lower() ~= want:lower() then
    return false, "checksum mismatch"
  end
  return true
end

-- true = ok to run, false = payload needs a newer shell (needs_full).  When Boot
-- cannot probe (module missing during parallel dev, or a probe failure) we allow
-- it: Boot.run's crash-guard handles a payload that turns out unrunnable.
local function gatePasses(rel)
  if not (Boot and Boot.probePayload) then return true end
  local info = Boot.probePayload(rel)
  if not info then return true end
  local shell = (Version and Version.shell) or 1
  if info.minShell and info.minShell > shell then return false end
  return true
end

-- ---------------------------------------------------------------------------
-- check
-- ---------------------------------------------------------------------------

local ensureNative, extractNative -- upd1/upd2: defined with the download code below

-- What the main thread knows about this host and this check: whether it is
-- Android, and whether the installed app is missing native calls this code
-- uses (Check.appOutdated -- asked on the main thread, where they live).
local host = {}

-- APKs left from an update that has since been installed.
local function removeStaleApks()
  for _, entry in ipairs(love.filesystem.getDirectoryItems(Payload.DIR) or {}) do
    if entry:match("%-android%.apk$") or entry:match("%-android%.apk%.part$") then
      love.filesystem.remove(Payload.DIR .. "/" .. entry)
    end
  end
end

local function doCheck()
  post({ status = "checking" })

  if not canFetch() then
    post({ status = "error", error = "no network transport (curl or httpDownload)" })
    return
  end

  if not API_URL then
    post({ status = "error",
      error = "the updater does not know which repository to ask" })
    return
  end

  local body = curlCapture(API_URL)
  if not body then
    post({ status = "error", error = "release check failed" })
    return
  end

  local rel, perr = Check.parseRelease(body, Json, nativePlat)
  if not rel then
    post({ status = "error", error = perr or "bad release json" })
    return
  end
  pending = rel

  -- Unstamped dev build: the working tree always looks "newer", so never
  -- pester the developer with an update (contract item, Check design).
  local currentEngine = (Version and Version.engine) or "0.0.0-dev"
  if currentEngine == "0.0.0-dev" then
    post({ status = "uptodate", latest = rel.version })
    return
  end

  -- ANDROID UPDATES THE APP, NOT JUST THE GAME FILES. A payload cannot bring
  -- new native code, so on Android the release's APK is the update: Android's
  -- installer puts it over the installed app (same signing key), saves kept.
  -- Offered for a newer release, and also for the current one when the
  -- installed app is older than this code (an earlier payload update brought
  -- new Lua onto an old app -- the translation bridge was the first case).
  if host.android and rel.apk and rel.apk.url then
    local newer = compareVersions(rel.version, currentEngine) > 0
    if newer or host.appOutdated then
      rel.app = true
      post({ status = "available", latest = rel.version, app = true, apkUrl = rel.apk.url,
             native = (not newer) or nil })
      return
    end
    removeStaleApks()
  end

  if compareVersions(rel.version, currentEngine) <= 0 then
    post({ status = "uptodate", latest = rel.version })
    -- upd1/upd2: running the latest THROUGH A PAYLOAD with no native files
    -- installed for it -- an old install whose old updater fetched the shared
    -- payload. Fetch this version's PLATFORM payload once and take its native
    -- files (the library never travels outside the app's own update package).
    -- A full install of this release already has them beside the executable.
    if nativePlat and rel.variant and host.payload and compareVersions(rel.version, currentEngine) == 0 then
      local sums = rel.sums and curlCapture(rel.sums.url) or nil
      pcall(ensureNative, rel, sums, rel.version, { status = "uptodate", latest = rel.version })
      post({ status = "uptodate", latest = rel.version })
    end
    return
  end

  -- A newer release, but without the .love payload or its sums we cannot do an
  -- in-place update: send the user to the full installers.
  if not (rel.payload and rel.payload.url and rel.sums and rel.sums.url) then
    post({ status = "needs_full", latest = rel.version })
    return
  end

  -- Already downloaded on a previous run?  Verify and gate it rather than
  -- pulling the bytes again.
  local finalRel = Payload.rel(rel.version)
  if love.filesystem.getInfo(finalRel) then
    local sums = curlCapture(rel.sums.url)
    -- upd2: the platform payload, or the shared one an older updater fetched
    local okSums = sums and (verifyPayload(finalRel, rel.payloadName, sums)
      or (rel.sharedName and rel.sharedName ~= rel.payloadName and verifyPayload(finalRel, rel.sharedName, sums)))
    if okSums then
      if gatePasses(finalRel) == false then
        love.filesystem.remove(finalRel)
        post({ status = "needs_full", latest = rel.version })
        return
      end
      post({ status = "ready", latest = rel.version })
      if nativePlat then -- upd2: its native files out now, so the restart has them
        pcall(extractNative, finalRel, rel.version)
        post({ status = "ready", latest = rel.version })
      end
      return
    end
    -- stale / corrupt: drop it and offer a fresh download
    love.filesystem.remove(finalRel)
  end

  -- WHAT USED TO BE HERE, AND WHY ANDROID NEVER UPDATED.  A refusal:
  --
  --     if resolveTransport() == "bridge" then
  --       post({ status = "needs_full", latest = rel.version })
  --       return
  --     end
  --
  -- argued on the grounds that launchDownload is curl-only and that "pushing a
  -- ~6 MB transfer through the blocking main-thread bridge would freeze the
  -- launcher for its whole duration".  Android is the only bridge platform, so
  -- that branch WAS the Android update path: every Android release reported
  -- needs_full, the banner drew "Open releases", and the tap opened the GitHub
  -- releases page -- which is exactly the report ("makes them go to github to
  -- get the update").  It was never a failure; it was a policy refusal, which
  -- is why nothing in any log said anything was wrong.
  --
  -- Both premises were out of date.  launchDownload has a bridge branch now
  -- (doDownload below), and the freeze is real but bounded and is now
  -- announced: the main thread posts the downloading state and lets a frame
  -- draw before it blocks, so the player watches a "Downloading update" banner
  -- instead of a dead launcher.  The measured payload is 20,368,165 bytes
  -- (v0.8.3's Gen2Recomped-0.8.3.love), not 6 MB.
  post({ status = "available", latest = rel.version })
end

-- ---------------------------------------------------------------------------
-- download
-- ---------------------------------------------------------------------------

-- Launch curl in the background writing `partAbs`, touching `doneAbs` when it
-- exits.  Returns without waiting so the caller can poll the growing file for
-- progress.  We deliberately do not capture curl's exit code: an incomplete or
-- failed transfer simply fails the checksum below, which is the real gate.
local function launchDownload(url, partAbs, doneAbs)
  if isWindows then
    -- a tiny batch file sidesteps cmd.exe's nested-quote madness
    local batRel = Payload.scriptRel()
    love.filesystem.write(batRel,
      "@echo off\r\n"
      .. "curl -fsSL --connect-timeout 15 --max-time 900 -o \""
      .. partAbs .. "\" \"" .. url .. "\"\r\n"
      .. "type nul > \"" .. doneAbs .. "\"\r\n")
    os.execute('start "" /b ' .. shq(saveDir .. "/" .. batRel))
  else
    -- ( ... ) & backgrounds the whole group so os.execute returns at once
    os.execute("( " .. HostShell.envPrefix() .. "curl -fsSL --connect-timeout 15 --max-time 900 -o "
      .. shq(partAbs) .. " " .. shq(url)
      .. " ; touch " .. shq(doneAbs) .. " ) >/dev/null 2>&1 &")
  end
end

-- ---------------------------------------------------------------------------
-- upd1/upd2: THE NATIVE FILES OF AN UPDATE (src/update/Native.lua)
-- ---------------------------------------------------------------------------
--
-- A payload update replaces game.love and nothing beside the executable, so
-- the Discord Social SDK library a full build ships never reached a player
-- who updated in-app. upd2: the library only ever travels INSIDE the app's
-- own update package -- each desktop platform has its own payload
-- (Payload.variantName, scripts/pack_payload_variants.py) carrying it under
-- native/. After a download (or for the version running now, when an older
-- updater fetched the shared payload) the files are extracted, each checked
-- against the payload's own manifest, into <save>/native/<v>/.

local function setExtras(state, version, why)
  extrasState = { state = state, version = version, why = why }
  print(("update: native files %s %s%s"):format(tostring(version), state,
    why and (" -- " .. tostring(why)) or ""))
end

-- One whole file to a save-directory path through whichever transport this
-- host has. true | false, why. size (bytes, 0 = unknown) bounds the wait.
local function fetchFile(url, partRel, size, version)
  local how = resolveTransport()
  love.filesystem.remove(partRel)
  if how == "bridge" then
    local ok = bridgeFetch(url, partRel, nil, 900, { version = version, size = size })
    return ok, ok and nil or "the host download bridge refused the transfer"
  elseif how == "https" or how == "uwp" then
    local ok, why = HostShell.httpDownload(url, saveDir .. "/" .. partRel, "Gen2Recomped-updater")
    return ok and true or false, why
  elseif how ~= "curl" then
    return false, "no transport"
  end
  local doneRel = partRel .. ".done"
  love.filesystem.remove(doneRel)
  launchDownload(url, saveDir .. "/" .. partRel, saveDir .. "/" .. doneRel)
  local waited, lastSize, lastChange = 0, -1, 0
  while true do
    if love.filesystem.getInfo(doneRel) then break end
    local info = love.filesystem.getInfo(partRel)
    local cur = (info and info.size) or 0
    if cur ~= lastSize then lastSize, lastChange = cur, waited end
    if waited - lastChange > 60 or waited > 960 then break end
    love.timer.sleep(0.25)
    waited = waited + 0.25
  end
  love.filesystem.remove(doneRel)
  local info = love.filesystem.getInfo(partRel)
  if not (info and info.size > 0) then return false, "the download did not complete" end
  if size and size > 0 and info.size ~= size then
    return false, ("got %d of %d bytes"):format(info.size, size)
  end
  return true
end

-- other versions' folders; never the running one or `keepVersion`
local function pruneNative(keepVersion)
  local keep = { [tostring(keepVersion)] = true }
  if Version and Version.engine then keep[Version.engine] = true end
  for _, e in ipairs(Native.prunable(love.filesystem.getDirectoryItems(Native.DIR) or {}, keep)) do
    local rel = Native.DIR .. "/" .. e
    local function rm(path)
      for _, sub in ipairs(love.filesystem.getDirectoryItems(path) or {}) do
        local p = path .. "/" .. sub
        local i = love.filesystem.getInfo(p)
        if i and i.type == "directory" then rm(p) end
        love.filesystem.remove(p) -- a loaded library refuses: it goes next time
      end
    end
    rm(rel)
    love.filesystem.remove(rel)
  end
end

-- extractNative(payloadRel, version) -> true | false, why
-- The native files out of a VERIFIED payload in the save directory.
extractNative = function(payloadRel, version)
  if not (Native and Json and nativePlat) then return false, nativeWhy or "updater modules missing" end
  if not love.filesystem.mount(payloadRel, Native.MOUNT) then
    setExtras("failed", version, "could not open " .. tostring(payloadRel))
    return false, extrasState.why
  end
  local okX, ok, why = pcall(Native.extract, Native.loveIO(love.filesystem), Native.MOUNT .. "/", version,
                             nativePlat, Json, sha256hex)
  love.filesystem.unmount(payloadRel)
  if not okX then ok, why = false, tostring(ok) end
  if not ok then
    -- a shared payload carries none: not a failure, just nothing to install
    setExtras(why == "this payload carries no native files" and "none" or "failed", version, why)
    return false, why
  end
  pcall(pruneNative, version)
  setExtras("installed", version)
  return true
end

-- ensureNative(rel, sumsText, version, during) -> true | false, why
-- The version running now came from a payload with no native files (an older
-- updater fetched the shared one): fetch this version's PLATFORM payload,
-- verify it against sha256sums.txt, take its native files, drop it (the
-- running payload stays mounted untouched).
ensureNative = function(rel, sumsText, version, during)
  if not (Native and Json) then return false, "updater modules missing" end
  if not nativePlat then return false, nativeWhy end
  if not Native.needsInstall(love.filesystem.read(Native.stampRel(version)), Json, version, nativePlat) then
    setExtras("installed", version)
    return true
  end
  if not (rel and rel.variant and rel.variant.url) then
    setExtras("none", version, "the release has no " .. Payload.variantName(version, nativePlat))
    return false, extrasState.why
  end
  if not (sumsText and Check.parseSums(sumsText, rel.variantName)) then
    setExtras("failed", version, rel.variantName .. " is not listed in the release's checksums")
    return false, extrasState.why
  end
  setExtras("downloading", version)
  if during then post(during) end -- the banner keeps the state it had
  love.filesystem.createDirectory(Payload.DIR)
  local partRel = Payload.DIR .. "/" .. rel.variantName .. ".part"
  local ok, ferr = fetchFile(rel.variant.url, partRel, rel.variant.size or 0, version)
  if ok then
    local vok, verr = verifyPayload(partRel, rel.variantName, sumsText)
    if not vok then ok, ferr = false, verr end
  end
  if not ok then
    love.filesystem.remove(partRel)
    love.filesystem.remove(partRel .. ".done") -- the curl helper's marker can outlive the poll
    setExtras("failed", version, ferr or "download failed")
    return false, extrasState.why
  end
  local xok, xwhy = extractNative(partRel, version)
  love.filesystem.remove(partRel)
  love.filesystem.remove(partRel .. ".done")
  return xok, xwhy
end

-- The release's APK into updates/, verified, then handed to the main thread,
-- which opens Android's installer (Check.install). Android only: its one
-- transport is the main-thread bridge.
local function doAppDownload()
  local rel = pending
  local finalRel = Payload.apkRel(rel.version)
  local partRel = finalRel .. ".part"
  local size = rel.apk.size or 0
  local function finished()
    post({ status = "install", latest = rel.version, app = true, apkUrl = rel.apk.url,
           path = saveDir .. "/" .. finalRel })
  end
  local have = love.filesystem.getInfo(finalRel)
  if have and (size == 0 or have.size == size) then return finished() end
  love.filesystem.createDirectory(Payload.DIR)
  love.filesystem.remove(partRel)
  post({ status = "downloading", latest = rel.version, progress = 0, app = true })
  if resolveTransport() ~= "bridge" then
    post({ status = "error", error = "no Android download bridge" })
    return
  end
  local okFetch = bridgeFetch(rel.apk.url, partRel, "application/vnd.android.package-archive", 900,
    { version = rel.version, size = size })
  local got = love.filesystem.getInfo(partRel)
  if not (okFetch and got and got.size > 0 and (size == 0 or got.size == size)) then
    love.filesystem.remove(partRel)
    post({ status = "error", error = "the app download did not complete" })
    return
  end
  -- No sha256 here, unlike the payload: the APK is ~125 MB, and hashing it
  -- in Lua means holding all of it in memory on a phone. Android verifies it
  -- instead -- an update must carry this app's signing certificate or the
  -- installer refuses it -- and the byte count above catches a cut transfer.
  if not os.rename(saveDir .. "/" .. partRel, saveDir .. "/" .. finalRel) then
    local data = love.filesystem.read(partRel)
    if not (data and love.filesystem.write(finalRel, data)) then
      post({ status = "error", error = "could not store the app update" })
      return
    end
    love.filesystem.remove(partRel)
  end
  finished()
end

local function doDownload()
  if pending and pending.app then return doAppDownload() end
  if not (pending and pending.payload and pending.payload.url) then
    post({ status = "error", error = "nothing to download" })
    return
  end
  local how = resolveTransport()
  if how == false then
    -- No transport at all (NX, UWP, a desktop with no curl).  This is the
    -- notify-only leg and it says so rather than leaving a progress bar at 0%.
    local _, why = HostShell and HostShell.transport and HostShell.transport()
    print("update: download impossible -- " .. tostring(why or "no transport"))
    post({ status = "needs_full", latest = pending.version })
    return
  end
  local rel = pending
  post({ status = "downloading", latest = rel.version, progress = 0 })

  love.filesystem.createDirectory(Payload.DIR)
  -- ONE fact for all four spellings of this path.  The part/done/final names
  -- and the folder came from Payload so the file the transport writes and the
  -- file Boot.run later mounts cannot drift apart; they were seven separate
  -- string literals across three files before src/update/Payload.lua existed.
  local partRel  = Payload.partRel(rel.version)
  local doneRel  = Payload.doneRel(rel.version)
  local finalRel = Payload.rel(rel.version)
  love.filesystem.remove(partRel)
  love.filesystem.remove(doneRel)

  local partAbs = saveDir .. "/" .. partRel
  local doneAbs = saveDir .. "/" .. doneRel
  local size    = rel.payload.size or 0

  if how == "bridge" then
    -- THE ANDROID PATH.  One whole-file transfer through the JNI bridge, run
    -- on the MAIN thread because a JNI call from a love.thread is a native
    -- abort (the thread is not attached to the JVM, which is below anything
    -- pcall or love.threaderror can see -- see the transport note above).  The
    -- main thread answers from Check.drain(); `big` makes it draw the
    -- downloading banner first and tells its log what it is fetching.
    --
    -- There is no progress: the bridge deals in whole files and takes no Range
    -- header, so there is nothing to poll.  The banner shows an empty bar and
    -- the state goes straight from downloading to ready or error.  A 20 MB
    -- payload on a slow connection is a long stall; the timeout is 15 minutes,
    -- matching curl's --max-time 900 below so neither transport gives up
    -- sooner than the other.
    local okFetch = bridgeFetch(rel.payload.url, partRel, nil, 900,
      { version = rel.version, size = size })
    if not okFetch then
      love.filesystem.remove(partRel)
      post({ status = "error", error = "the host download bridge refused the transfer" })
      return
    end
  elseif how == "https" or how == "uwp" then
    -- THE iOS AND XBOX PATH.  One whole-file transfer on this thread, so the
    -- launcher keeps drawing.  Like the Android bridge these deal in whole
    -- files, so there is no progress to report; the checksum below is the gate.
    local okFetch, whyNot = HostShell.httpDownload(rel.payload.url, partAbs,
      "Gen2Recomped-updater")
    if not okFetch then
      love.filesystem.remove(partRel)
      print("update: payload fetch failed -- " .. tostring(whyNot))
      post({ status = "error", error = "the download did not complete" })
      return
    end
  else
    launchDownload(rel.payload.url, partAbs, doneAbs)

    -- poll the .part size for progress until curl drops the done-marker; a
    -- stalled or run-away transfer breaks out and lets verification fail cleanly
    local waited, lastSize, lastChange = 0, -1, 0
    while true do
      if love.filesystem.getInfo(doneRel) then break end
      local pinfo = love.filesystem.getInfo(partRel)
      local cur = (pinfo and pinfo.size) or 0
      if size > 0 then
        local p = cur / size
        if p > 0.999 then p = 0.999 end -- 1.0 is reserved for "ready"
        post({ status = "downloading", latest = rel.version, progress = p })
      else
        post({ status = "downloading", latest = rel.version })
      end
      if cur ~= lastSize then lastSize, lastChange = cur, waited end
      if waited - lastChange > 60 then break end -- 60s with no growth: give up
      if waited > 960 then break end             -- absolute ceiling
      love.timer.sleep(0.25)
      waited = waited + 0.25
    end
    love.filesystem.remove(doneRel)
  end

  local sums = curlCapture(rel.sums and rel.sums.url or "")
  if not sums then
    love.filesystem.remove(partRel)
    post({ status = "error", error = "checksum fetch failed" })
    return
  end

  local ok, verr = verifyPayload(partRel, rel.payloadName, sums)
  if not ok then
    love.filesystem.remove(partRel)
    post({ status = "error", error = verr or "verification failed" })
    return
  end

  if gatePasses(partRel) == false then
    love.filesystem.remove(partRel)
    post({ status = "needs_full", latest = rel.version })
    return
  end

  -- finalize: rename the verified .part to its real name (fall back to a
  -- love.filesystem copy if os.rename is unavailable on this platform)
  if not os.rename(partAbs, saveDir .. "/" .. finalRel) then
    local data = love.filesystem.read(partRel)
    if not data then
      post({ status = "error", error = "finalize failed" })
      return
    end
    love.filesystem.write(finalRel, data)
    love.filesystem.remove(partRel)
  end

  -- upd2: this platform's payload carries the native files (the Discord SDK
  -- library) under native/: out into the save folder now, so the restart
  -- runs the new code WITH them. A failure never blocks the payload: Boot
  -- extracts them from the mounted payload at the next start as well.
  if nativePlat and rel.variant then
    pcall(extractNative, finalRel, rel.version)
  end

  post({ status = "ready", latest = rel.version })
end

-- ---------------------------------------------------------------------------
-- command loop
-- ---------------------------------------------------------------------------

while true do
  local cmd = cmdCh:demand() -- blocks until the main thread pushes work
  if type(cmd) == "table" then
    if cmd.cmd == "quit" then
      break
    elseif cmd.cmd == "check" then
      host = { android = cmd.android and true or false, appOutdated = cmd.appOutdated and true or false,
               payload = cmd.payload and true or false } -- upd1
      local ok, err = pcall(doCheck)
      if not ok then post({ status = "error", error = tostring(err) }) end
    elseif cmd.cmd == "download" then
      local ok, err = pcall(doDownload)
      if not ok then post({ status = "error", error = tostring(err) }) end
    end
  end
end
