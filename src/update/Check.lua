-- Async release-check and payload-download for the self-update flow.
--
-- The heavy lifting (curl calls, sha256 verification, the Boot gate) happens
-- on a background love.thread worker (src/update/check_worker.lua); this module
-- is only the thin main-thread state machine the UI polls.  Two channels carry
-- the conversation:
--   "update_check_cmd"   main -> worker: { cmd = "check" | "download" | "quit" }
--   "update_check_state" worker -> main: { status, latest, progress, error }
--
-- Nothing here ever blocks or throws into the game loop: when love.thread is
-- absent (the headless test stub) or the worker cannot run (no curl, Android),
-- state() simply reports "error" and the UI hides itself.  See the shared
-- contract in the task brief for the status vocabulary and the file layout.
--
-- The release-JSON extraction and the sums parsing are exported as pure
-- functions (no love.* calls) so plain-Lua tests can cover them, and so the
-- worker can reuse the exact same code path via love.filesystem.load.

-- src/update/Payload.lua owns the folder, the asset name and the pattern that
-- recognises one.  Zero requires and no love.* calls, so it resolves on the
-- main thread, inside the worker thread, and under plain Lua in a test.
local Payload = require("src.update.Payload")

local Check = {}

-- MUST match `git remote get-url origin`.  This read UNDERdecodedHD/... for
-- a while, which is not a repository that exists: GitHub answered 404, curl
-- exited non-zero with an empty body, and the check reported "release check
-- failed" on every platform.  An updater that points at the wrong repo fails
-- exactly like an updater with no network, so verify this against the remote
-- rather than against how the account name is written down anywhere else.
Check.REPO = "UNDERdecoded/Gen2Recomped"

local CMD = "update_check_cmd"
local STATE = "update_check_state"

-- ---------------------------------------------------------------------------
-- pure helpers (no love.*) -- also used inside the worker
-- ---------------------------------------------------------------------------

-- Find the release asset named exactly `name`, returning its download URL and
-- byte size (or nil when the release has no such asset).
function Check.pickAsset(assets, name)
  if type(assets) ~= "table" then return nil end
  for _, a in ipairs(assets) do
    if type(a) == "table" and a.name == name then
      return { url = a.browser_download_url, size = tonumber(a.size) }
    end
  end
  return nil
end

local function stripV(tag)
  return (tostring(tag):gsub("^[vV]", ""))
end

-- Decode a GitHub "releases/latest" response into just the fields the updater
-- needs.  Returns { version, payloadName, payload, sums } where payload/sums are
-- { url, size } tables (or nil when that asset is missing), or nil, err when the
-- document is not a release with a strict X.Y.Z tag.  Json is injected so the
-- worker can pass a filesystem-loaded codec; on the main thread / in tests it
-- falls back to require.
--
-- nativePlat (upd1/upd2): this host's platform key (src/update/Native.lua,
-- "windows-x64" | "linux-x64" | "macos"). When the release has that
-- platform's payload (Payload.variantName -- the game files plus the native
-- files a full build ships beside the executable), IT is the payload this
-- host downloads (payloadName / payload); `shared` keeps the plain one and
-- `variant` the platform one. No platform payload: the shared one, as before.
function Check.parseRelease(jsonText, Json, nativePlat)
  Json = Json or require("src.link.Json")
  local doc = Json.decode(jsonText)
  if type(doc) ~= "table" or not doc.tag_name then
    return nil, "no tag_name in release json"
  end
  local version = stripV(doc.tag_name)
  if not version:match("^%d+%.%d+%.%d+$") then
    return nil, "release tag is not X.Y.Z: " .. tostring(doc.tag_name)
  end
  local payloadName = Payload.name(version)
  local shared = Check.pickAsset(doc.assets, payloadName)
  local variantName = nativePlat and Payload.variantName(version, nativePlat) or nil
  local variant = variantName and Check.pickAsset(doc.assets, variantName) or nil
  return {
    version = version,
    payloadName = variant and variantName or payloadName, -- upd2: the platform payload when there is one
    payload = variant or shared,
    shared = shared, sharedName = payloadName,            -- upd2
    variant = variant, variantName = variant and variantName or nil, -- upd2
    apk = Check.pickAsset(doc.assets, Payload.apkName(version)),
    sums = Check.pickAsset(doc.assets, Payload.SUMS),
    nativePlat = nativePlat, -- upd1
  }
end

-- Parse a shasum -a 256 file ("<hex>  <filename>", bare filenames).  With a
-- `target` argument returns just that file's hash (or nil); otherwise returns
-- the whole name -> hash map.  Tolerates the "*" binary marker and "./" prefix.
-- ONE PARSER, in src/update/Payload.lua.  The body used to live here, and the
-- sideload verifier in src/update/Boot.lua runs before this module is loaded,
-- so a copy would have been the ninth instance of the recurring bug.  This
-- stays the public name: the worker and tools/auto_update_check.lua both drive
-- Check.parseSums, and both still exercise the one implementation.
function Check.parseSums(text, target)
  return Payload.parseSums(text, target)
end

-- ---------------------------------------------------------------------------
-- main-thread state machine
-- ---------------------------------------------------------------------------

function Check.releaseUrl()
  return "https://github.com/" .. Check.REPO .. "/releases/latest"
end

-- ---------------------------------------------------------------------------
-- CAN THIS BUILD REPLACE ITS OWN PAYLOAD?  Derived, not listed.
-- ---------------------------------------------------------------------------
--
-- WHAT WAS HERE, AND WHY IT WAS WRONG.  An OS table --
--
--     local NOTIFY_ONLY_OS = { Horizon = true, NX = true, Switch = true }
--     function Check.canSelfUpdate()
--       if _G.POKEPORT_NOTIFY_ONLY_UPDATES then return false end
--       return not NOTIFY_ONLY_OS[(love and love._os) or ""]
--     end
--
-- with a comment arguing that the Switch payload is fused into the NRO and an
-- Xbox UWP package is a signed, read-only app container, so "neither can pick
-- up a downloaded archive".  Three things were measured about that table:
--
--   1. POKEPORT_NOTIFY_ONLY_UPDATES, which the comment said "the console
--      packagers set from their own bootstrap", occurs exactly ONCE in the
--      whole repository -- the read above.  ports/uwp, scripts/xbox-uwp,
--      scripts/build_msix.ps1 and ports/uwp/app/main.cpp set nothing.  So the
--      branch that was supposed to stop Xbox never ran, and on Xbox this
--      function returned TRUE: love._os is "Windows" in a UWP container.
--   2. The read-only-container argument answers a question Boot.run does not
--      ask.  Boot.run never writes inside the package and never replaces the
--      executable: it mounts a .love out of the SAVE DIRECTORY over "/" and
--      chainloads it (src/update/Boot.lua).  The save directory is writable on
--      both consoles -- saves, options and the entire ROM cache already live
--      there.  A payload PUT there by hand runs on the Switch and on Xbox
--      today, which is the opposite of what the comment claimed.
--   3. "Those builds CHECK and REPORT" was not happening either.  With no
--      transport the worker posts status "error", and the launcher banner
--      renders only available / downloading / ready / needs_full -- so NX and
--      UWP showed the player nothing at all, not even a notice.
--
-- THE RULE NOW.  Two orthogonal capabilities, each measured by the thing that
-- owns it, and self-update is their conjunction:
--
--   Platform.canHostPayload()  write a byte into the save directory and read
--                              it back; mount/unmount must exist.
--   HostShell.transport()      curl we actually ran --version on, the Android
--                              JNI download bridge, LOVE's lua-https on iOS,
--                              or nil + a reason.
--
-- The notify-only FALLBACK is kept for the case that is now named precisely:
-- a shell that can host a payload and cannot fetch one (NX, UWP).  There the
-- player is told, and a payload dropped into the save directory by hand still
-- boots.  POKEPORT_NOTIFY_ONLY_UPDATES survives as an override and is now also
-- readable from the environment, so a packager can actually set it.
local capability

local function announce(cap)
  print(("update: capability host=%s fused=%s host-payload=%s transport=%s"
    .. " -> %s%s"):format(
    cap.host, tostring(cap.fused), tostring(cap.canHostPayload),
    cap.transport or "none", cap.mode,
    cap.reason and (" (" .. cap.reason .. ")") or ""))
end

-- { host, fused, canHostPayload, transport, mode, reason }
-- mode is "self-update" | "notify-only" | "unavailable" | "suppressed".
function Check.capability()
  if capability then return capability end
  local Platform = require("src.core.Platform")
  local HostShell = require("src.core.HostShell")
  -- Only a POSITIVE love.system answer is trusted; a headless run says
  -- "Unknown" and that is what gets logged.
  local host = (love and love.system and love.system.getOS
    and love.system.getOS()) or (love and love._os) or "Unknown"
  local fused = (love and love.filesystem and love.filesystem.isFused
    and love.filesystem.isFused()) and true or false
  local canHost = Platform.canHostPayload()
  local transport, why = HostShell.transport()
  local cap = {
    host = host,
    fused = fused,
    canHostPayload = canHost,
    transport = transport,
  }
  local suppressed = _G.POKEPORT_NOTIFY_ONLY_UPDATES
    or os.getenv("POKEPORT_NOTIFY_ONLY_UPDATES") == "1"
  if os.getenv("RECOMPLAUNCHER") == "1" then
    -- Started by RecompLauncher, which installs every release itself: no
    -- check, no download, and Boot.run mounts no payload (src/update/Boot.lua).
    cap.mode, cap.reason = "managed", "RecompLauncher keeps this copy up to date"
  elseif suppressed then
    cap.mode, cap.reason = "suppressed", "POKEPORT_NOTIFY_ONLY_UPDATES is set"
  elseif host == "PS5" then
    -- A homebrew title is installed by the player (ShadowMountPlus mounts the
    -- game.love they copied over FTP), so it never replaces itself: the banner
    -- only says a release exists.
    cap.mode, cap.reason = "notify-only", "PS5 titles are updated by hand"
  elseif not canHost then
    cap.mode, cap.reason = "unavailable",
      "the save directory did not take a test write, so no payload could be mounted"
  elseif not transport then
    cap.mode, cap.reason = "notify-only", why
  elseif not fused then
    -- A source checkout IS the game; Boot.run no-ops there, so downloading a
    -- payload would be downloading something that can never run.
    cap.mode, cap.reason = "notify-only", "not a fused build"
  else
    cap.mode = "self-update"
  end
  -- WHAT THE PLAYER SHOULD ACTUALLY DO, as an enum rather than a sentence, so
  -- the launcher owns the wording and this file owns the decision.  The banner
  -- used to say "A new version needs a fresh download" with an "Open releases"
  -- button for every refusal, which is wrong on both consoles: a Switch player
  -- updates from ports/switch/ota-launcher, an Xbox player installs a newer
  -- package, and neither has a browser for the button to open.
  --
  --   "download"  self-update works here
  --   "ota"       NX -- the native OTA launcher NRO is the update path
  --   "package"   a packaged container (UWP/MSIX) -- install a newer package
  --   "homebrew"  PS5 homebrew -- copy the new release over FTP
  --   "releases"  no transport, but a desktop that can open a page
  --   "recomplauncher"  RecompLauncher updates it -- a note, no button
  if cap.mode == "self-update" then
    cap.advice = "download"
  elseif cap.mode == "managed" then
    cap.advice = "recomplauncher"
  elseif host == "NX" then
    cap.advice = "ota"
  elseif host == "PS5" then
    cap.advice = "homebrew"
  elseif Platform.isPackagedContainer() then
    cap.advice = "package"
  else
    cap.advice = "releases"
  end
  capability = cap
  -- A silent three-way branch where the wrong leg does nothing is the whole
  -- shape of this bug, so every build says which leg it took, once.
  pcall(announce, cap)
  return cap
end

function Check.canSelfUpdate()
  return Check.capability().mode == "self-update"
end

-- One of "download" | "ota" | "package" | "releases" -- see Check.capability.
-- The launcher turns this into a sentence and decides whether to draw a button;
-- tools/auto_update_check.lua asserts the launcher handles every value this can
-- return, so a fifth one cannot be added here and ignored there.
Check.ADVICE = { download = true, ota = true, package = true, homebrew = true, releases = true,
                 recomplauncher = true }

function Check.advice()
  return Check.capability().advice or "releases"
end

-- True where we can tell the player about a release but not fetch it: the
-- banner is still worth drawing, and a hand-placed payload still boots.
function Check.notifyOnly()
  local mode = Check.capability().mode
  return mode == "notify-only" or mode == "suppressed"
end

-- Tests drive the rule with stub love tables between cases.
function Check._resetCapabilityForTests()
  capability = nil
end

-- NATIVE CALLS THIS CODE NEEDS FROM THE ANDROID APP. A payload update brings
-- new Lua onto whatever app is installed, so the app can be older than the
-- code. Any of these missing means the installed app is out of date, and the
-- updater offers the release's APK even when the game files are current.
-- Add a name here whenever the Lua starts depending on a new JNI bridge.
Check.ANDROID_NATIVE = { "installApk", "canInstallApks", "requestInstallPermission", "translateOffline" }

local function isAndroid()
  return love and love.system and love.system.getOS and love.system.getOS() == "Android"
end

function Check.appOutdated()
  if not isAndroid() then return false end
  for _, name in ipairs(Check.ANDROID_NATIVE) do
    if type(love.system[name]) ~= "function" then return true end
  end
  return false
end

local worker           -- the love.thread, once started
local cmdCh, stateCh   -- the two channels
local workerReady      -- nil = untried, true = running, false = unavailable
local requested        -- a check has been asked for this session
local cache = { status = "idle" } -- newest snapshot from the worker

local function ensureWorker()
  if workerReady ~= nil then return workerReady end
  if not (love and love.thread and love.thread.newThread) then
    workerReady = false
    return false
  end
  local ok, th = pcall(love.thread.newThread, "src/update/check_worker.lua")
  if not ok or not th then
    workerReady = false
    return false
  end
  cmdCh = love.thread.getChannel(CMD)
  stateCh = love.thread.getChannel(STATE)
  if not pcall(function() th:start() end) then
    workerReady = false
    return false
  end
  worker = th
  workerReady = true
  return true
end

-- ---------------------------------------------------------------------------
-- Main-thread transport service (Android)
-- ---------------------------------------------------------------------------
--
-- love.system.httpDownload is a JNI bridge into GameActivity, not part of
-- LOVE.  The worker used to call it directly and the app died the instant the
-- launcher came up, with no Lua error -- a native abort, which is beneath
-- anything pcall or love.threaderror can catch.  See the long note at the top
-- of check_worker.lua's transport section for the three separate things that
-- call got wrong.
--
-- The bridge now only ever runs HERE, on the main thread, through the exact
-- HostShell path the mod index has used on Android since #597.  The worker
-- pushes a request and blocks on the reply channel; we answer from drain(),
-- which the launcher already calls every frame through Check.state().
--
-- Desktop never sees any of this: the worker resolves curl first and never
-- pushes a request, so this finds an empty channel and returns.
local BRIDGE_REQ = "update_bridge_req"
local BRIDGE_RES = "update_bridge_res"

-- A PAYLOAD IS NOT A JSON DOCUMENT.  The release check is a few kilobytes and
-- the bridge returns before the next frame would have drawn; the payload for
-- v0.8.3 is 20,368,165 bytes (measured off the release asset), and the bridge
-- blocks the thread it is called on for the whole transfer.  That thread is
-- the one LOVE drives the frame loop on -- on Android it is SDL's game thread,
-- not Android's UI thread, so this stalls the picture rather than tripping an
-- ANR, but the picture it stalls is whatever was last drawn.
--
-- So a request marked `big` is answered one drain LATE.  The first drain that
-- sees it posts the downloading state and returns, the launcher draws the
-- banner from it, and the NEXT drain runs the transfer -- the player is
-- looking at "Downloading update" while it happens rather than at the
-- untouched launcher.  The worker is blocked on the reply channel either way.
local deferredBig

-- upd2: THE PAYLOAD IN THE BACKGROUND. From this app on, a destination that starts with "bg:" is fetched on a Java thread
-- (GameActivity.startDownload) and the call returns at once: the launcher keeps drawing and shows how far it is. An app
-- without it answers false (it cannot open such a path), and the transfer runs the old way, with the picture standing still.
local bgJob
local function startBackground(req)
  local sys = love.system
  if not (sys and sys.getOS and sys.getOS() == "Android" and type(sys.httpDownload) == "function") then return false end
  local saveDir = love.filesystem.getSaveDirectory()
  if type(saveDir) ~= "string" or saveDir == "" or type(req.dest) ~= "string" or req.dest == "" then return false end
  love.filesystem.remove(req.dest)
  love.filesystem.remove(req.dest .. ".failed")
  local ok, started = pcall(sys.httpDownload, req.url, "bg:" .. saveDir .. "/" .. req.dest, "Gen2Recomped-updater", req.accept)
  if not (ok and started == true) then return false end
  bgJob = req
  print(("update: fetching %s in the background (%s bytes)"):format(req.dest, tostring(req.size or "?")))
  return true
end

-- one look at the running transfer: true while it still runs
local function pollBackground(resCh)
  local req = bgJob
  if not req then return false end
  local fs = love.filesystem
  local ok
  if fs.getInfo(req.dest .. ".failed") then ok = false
  elseif fs.getInfo(req.dest) then ok = true end
  if ok == nil then
    local part = fs.getInfo(req.dest .. ".part")
    local size = tonumber(req.size) or 0
    if part and size > 0 and cache.status == "downloading" then
      cache.progress = math.min(0.999, (part.size or 0) / size)
    end
    return true
  end
  fs.remove(req.dest .. ".failed")
  bgJob = nil
  print("update: background payload fetch " .. (ok and "succeeded" or "FAILED"))
  resCh:push({ seq = req.seq, ok = ok })
  return false
end

local function serviceBridgeRequests()
  local reqCh = love.thread.getChannel(BRIDGE_REQ)
  local resCh = love.thread.getChannel(BRIDGE_RES)
  if pollBackground(resCh) then return end -- upd2
  local req = deferredBig or reqCh:pop()
  deferredBig = nil
  while req do
    if type(req) == "table" and req.big and not req.deferred then
      req.deferred = true
      local app = cache.app
      cache = { status = "downloading", latest = req.version, progress = 0, app = app }
      if startBackground(req) then return end -- upd2
      cache.still = true -- upd2: the banner says that the picture stands still
      deferredBig = req
      print(("update: fetching %s through the host bridge (%s bytes); the "
        .. "launcher will not redraw until it finishes"):format(
        tostring(req.dest), tostring(req.size or "?")))
      return
    end
    local ok = false
    if type(req) == "table" and type(req.url) == "string"
        and type(req.dest) == "string" and req.dest ~= "" then
      ok = pcall(function()
        local HostShell = require("src.core.HostShell")
        local saveDir = love.filesystem.getSaveDirectory()
        if not saveDir or saveDir == "" then error("no save directory", 0) end
        -- Absolute path and a real User-Agent: the two things the worker's own
        -- call was missing.  HostShell decides curl vs bridge internally.
        local got, why = HostShell.httpDownload(req.url,
          saveDir .. "/" .. req.dest, "Gen2Recomped-updater", req.accept)
        -- The transport used to answer true on the curl path whatever curl
        -- did, so a failed fetch went on to be discovered as a missing file
        -- somewhere later.  It reports now, and the reason travels as far as
        -- this thread can carry it (the result channel is a bare ok/fail).
        if not got then
          error("download failed: " .. tostring(why or "no reason given"), 0)
        end
      end)
    end
    if type(req) == "table" and req.big then
      print("update: bridge payload fetch " .. (ok and "succeeded" or "FAILED"))
    end
    resCh:push({ seq = (type(req) == "table") and req.seq or nil, ok = ok })
    req = reqCh:pop()
  end
end

-- Pull every pending snapshot off the state channel (keeping the newest) and
-- surface a worker crash as a soft error the UI can hide on.
local function drain()
  -- Service first: a worker blocked waiting on us has not posted its result
  -- yet, so answering before we read state makes it visible this frame rather
  -- than the next one.
  if worker then pcall(serviceBridgeRequests) end
  if stateCh then
    local msg = stateCh:pop()
    while msg do
      cache = msg
      msg = stateCh:pop()
    end
  end
  -- THE PS5 CAN CHECK BUT NOT INSTALL.  Its title fetches through libcurl
  -- (love.system.httpDownload), so the worker finds a newer release and says
  -- "available" like anywhere else -- and the banner would draw an Update
  -- button whose only possible answer is Check.download's refusal.  Go
  -- straight to the state that refusal leaves, whose row tells the player to
  -- copy the release over (advice "homebrew").  Keyed on that advice so no
  -- other host's banner changes.
  if cache.status == "available" and not cache.app and Check.advice() == "homebrew" then
    cache = { status = "needs_full", latest = cache.latest }
  end
  if worker then
    local err = worker:getError()
    if err then
      cache = { status = "error", error = tostring(err) }
    end
  end
  pcall(Check.noticeExtras, cache.extras) -- upd1
end

-- upd1: the worker installed this version's native extras (src/update/Native.lua):
-- the Social SDK can be looked for again right away -- it was never loaded
-- from that folder, so no restart is needed for the running version.
local extrasSeen = {}
function Check.noticeExtras(ex)
  if type(ex) ~= "table" or ex.state ~= "installed" or extrasSeen[tostring(ex.version)] then return false end
  extrasSeen[tostring(ex.version)] = true
  local okV, Version = pcall(require, "src.core.Version")
  if not (okV and Version.engine == ex.version) then return false end
  local okS, Sdk = pcall(require, "src.online.discord.SocialSdk")
  if okS and Sdk.rescan then pcall(Sdk.rescan) end
  local okD, Discord = pcall(require, "src.online.discord.Discord")
  if okD and Discord.sdkChanged then pcall(Discord.sdkChanged) end
  print("update: native extras for " .. tostring(ex.version) .. " are in; Discord looks for its library again")
  return true
end

-- Begin (or, on a prior error, retry) an async check.  Safe to call every frame:
-- once a check is in flight or has reached a terminal state it is a no-op.
function Check.start()
  -- ASK THE CAPABILITY FIRST, so every fused launcher run puts one line in the
  -- log saying what this build can do about updates.  It used to be asked only
  -- by Check.download, which on a host that never draws an Update button is
  -- never called -- so the Switch and Xbox produced no diagnostic at all.
  local cap = Check.capability()
  if cap.mode == "managed" then
    -- RecompLauncher's copy: nothing is fetched, and the banner's notify row
    -- says who keeps it up to date instead of offering an update.
    drain()
    cache = { status = "notify", error = cap.reason }
    return
  end
  if not cap.transport then
    -- No HTTPS client reachable from Lua (the Switch, an Xbox UWP container, a
    -- desktop with no curl).  Spinning up the worker only to have it time out
    -- against a network it cannot reach wastes a thread and ten seconds, and
    -- its "error" state draws nothing, so say it here instead and stop.
    --
    -- On the Switch this is not the end of the story: ports/switch/ota-launcher
    -- is a native NRO that does check GitHub and does replace both NROs, and it
    -- is the hbmenu entry.  A payload copied into the save directory by hand
    -- also still boots -- see src/update/Boot.lua and docs/auto-update.md.
    drain()
    -- "notify", not "error".  The launcher banner draws nothing for "error", so
    -- this leg produced no UI at all on NX and UWP -- which is why those two
    -- platforms appeared to have no updater rather than a disabled one.  The
    -- banner has a notify row now, and Check.advice() says what it should read.
    cache = { status = "notify", error = cap.reason or "no network transport" }
    return
  end
  drain()
  if cache.status == "checking" or cache.status == "downloading" then return end
  if requested and cache.status ~= "error" and cache.status ~= "idle" then return end
  if not ensureWorker() then
    cache = { status = "error", error = "background threads unavailable" }
    return
  end
  requested = true
  cache = { status = "checking" }
  cmdCh:push({ cmd = "check", android = isAndroid() and true or false,
               appOutdated = Check.appOutdated(),
               -- upd1: running a downloaded payload (Boot.run), so the files
               -- beside the executable are an older release's
               payload = _G.POKEPORT_PAYLOAD_MOUNTED and true or false })
end

-- Current snapshot: { status, latest, progress, error, advice }.
--
-- STATUS is one of the nine below, and the four marked (draw) are the ones the
-- launcher banner renders.  "notify" is new: before it, a host that cannot
-- check at all ended on "error", which the banner hides, so the Switch and
-- Xbox showed the player nothing whatsoever.
Check.STATUS = {
  idle = false, checking = false, uptodate = false, error = false,
  available = true,   -- (draw) a payload we can fetch
  downloading = true, -- (draw)
  ready = true,       -- (draw) verified, applies on the next launch
  needs_full = true,  -- (draw) a newer release this build cannot apply in place
  notify = true,      -- (draw) this host cannot check; say what the path is
  install = true,     -- (draw) Android: the app update is downloaded; Install
  browser = true,     -- (draw) Android, older app: the browser fetched the APK
}
function Check.state()
  drain()
  return {
    status = cache.status or "idle",
    latest = cache.latest,
    progress = cache.progress,
    still = cache.still, -- upd2
    error = cache.error,
    -- Travels with every snapshot so the banner never has to ask the capability
    -- itself -- one question, one answer, and the launcher cannot drift from
    -- the gate the way it did when it rendered one sentence for every refusal.
    advice = Check.advice(),
    -- the Android app update (see check_worker's doAppDownload)
    app = cache.app,
    native = cache.native,
    needsPermission = cache.needsPermission,
    installStarted = cache.installStarted,
    extras = cache.extras, -- upd1: { state, version, why } of the native extras
  }
end

-- Open Android's installer on the downloaded APK (main thread: a JNI call).
-- The first time, Android needs "install unknown apps" allowed for this app;
-- that screen opens instead, and the player taps Install again after.
function Check.install()
  drain()
  if cache.status ~= "install" or type(cache.path) ~= "string" then return end
  local sys = love.system
  if type(sys.canInstallApks) == "function" and not sys.canInstallApks() then
    if type(sys.requestInstallPermission) == "function" then pcall(sys.requestInstallPermission) end
    cache.needsPermission = true
    return
  end
  local ok, started = pcall(sys.installApk, cache.path)
  cache.needsPermission = nil
  cache.installStarted = ok and started and true or nil
  if not cache.installStarted then
    print("update: Android did not open the installer for " .. tostring(cache.path))
  end
end

-- Tests set the snapshot the main thread would have drained from the worker.
function Check._setStateForTests(t) cache = t end

-- Open the APK's download link again (older apps: see Check.download).
function Check.openApk()
  drain()
  if cache.apkUrl then pcall(love.system.openURL, cache.apkUrl) end
end

-- Start downloading the payload announced by an "available" check.  A no-op in
-- any other state (the worker still holds the release info from the check).
function Check.download()
  drain()
  -- AN ANDROID APP UPDATE ON AN APP TOO OLD TO INSTALL ONE ITSELF: the app
  -- predates love.system.installApk, so the browser downloads the APK and
  -- Android's own download notification installs it -- still over the
  -- installed app, no uninstall. Every app from this one on installs in-app.
  if cache.status == "available" and cache.app and type(love.system.installApk) ~= "function" then
    if cache.apkUrl then pcall(love.system.openURL, cache.apkUrl) end
    cache = { status = "browser", latest = cache.latest, app = true, apkUrl = cache.apkUrl }
    return
  end
  if cache.status == "available" and cache.app then
    if not cmdCh then return end
    cache = { status = "downloading", latest = cache.latest, progress = 0, app = true }
    cmdCh:push({ cmd = "download" })
    return
  end
  -- Notify-only platforms never start a transfer; the check result stands as
  -- the whole feature there (see Check.capability).  It used to return
  -- silently, which is indistinguishable from a button that is not wired up --
  -- and it used to sit BEHIND the `cmdCh` guard, so on a host with no worker
  -- the refusal never even ran.  The state it leaves must be one the launcher
  -- banner draws, or the player is told nothing; "needs_full" is that state
  -- (tools/auto_update_check.lua checks it against the banner's vocabulary).
  if not Check.canSelfUpdate() then
    local cap = Check.capability()
    print(("update: download refused -- %s (%s)"):format(
      cap.mode, cap.reason or "no reason recorded"))
    cache = { status = "needs_full", latest = cache.latest }
    return
  end
  if not cmdCh then return end
  if cache.status ~= "available" then return end
  cache = { status = "downloading", latest = cache.latest, progress = 0 }
  cmdCh:push({ cmd = "download" })
end

-- End the worker thread.  Its command loop sits in Channel:demand(), which
-- never returns on its own, and LOVE waits for every live love.thread before
-- the process exits (#339).
function Check.shutdown()
  if cmdCh then cmdCh:push({ cmd = "quit" }) end
  -- A worker parked on the bridge reply channel is not watching cmdCh, so
  -- worker:wait() below would hold the process open for that whole demand()
  -- timeout -- the exact shape of #339.  Answer it first (as a failure, so the
  -- fetch gives up) and it comes straight back round to the quit command.
  if worker then
    pcall(function()
      love.thread.getChannel(BRIDGE_RES):push({ ok = false, shutdown = true })
    end)
  end
  if worker then pcall(function() worker:wait() end) end
  worker, cmdCh, stateCh = nil, nil, nil
  workerReady = false
end

return Check
