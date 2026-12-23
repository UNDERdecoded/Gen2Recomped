-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE NATIVE FILES OF AN UPDATE: what a full build ships BESIDE the game that
-- the game files alone could never bring (upd1 / upd2, 2026-12-22).
--
-- The in-app updater replaces game.love and nothing else: Boot.run mounts a
-- downloaded Gen2Recomped-X.Y.Z.love from the save directory over the fused
-- source (src/update/Boot.lua). Everything a full build puts next to the
-- executable -- the Discord Social SDK's runtime library and its licence
-- notices (scripts/build.sh ship_discord_sdk) -- stayed at whatever the
-- player first installed. A player who updated in-app from a build without
-- Discord had the new Discord code and no library to drive it.
--
-- upd2: THE LIBRARY ONLY EVER TRAVELS INSIDE THE APP'S OWN UPDATE PACKAGE.
-- Discord's Social SDK terms allow distributing the SDK "as integrated into
-- your Application" and nothing else, so no SDK file is ever a release asset
-- of its own. Each desktop platform gets its own PAYLOAD instead
-- (Payload.variantName: Gen2Recomped-<v>-payload-<platform>.love, made by
-- scripts/pack_payload_variants.py from the shared game.love): the same game
-- files plus
--
--   native/native-manifest.json      { format, app, platform, sdk, files = { { path, sha256, size } } }
--   native/discord_social_sdk/<library>
--   native/discord_social_sdk/discord_social_sdk_notices.txt
--
-- The updater fetches its platform's payload (the shared one stays the
-- payload for every host without an SDK build), verified against the
-- release's sha256sums.txt like every payload. A library cannot be loaded out
-- of a mounted archive, so the files are EXTRACTED, each checked against the
-- payload's own manifest, into
--
--   <save>/native/<X.Y.Z>/discord_social_sdk/...   + installed.json (written last)
--
-- by N.extract -- in the worker right after a download (or, for an install
-- that is running this version from a payload with no native files, after
-- fetching this version's platform payload), and at boot by Boot.run from the
-- mounted payload as the safety net.
--
-- The SAVE directory, versioned, and never next to the executable:
--   * it is always writable (Program Files, a signed .app bundle, a read-only
--     AppImage, a UWP package are not);
--   * a library already loaded by the running process is never overwritten
--     (Windows refuses to replace a loaded DLL): each version gets its own
--     folder, and the old ones are pruned when nothing runs them;
--   * src/online/discord/SocialSdk.lua looks there FIRST, but only for the
--     version that is running and only when installed.json says the install
--     finished -- a fresh full install of a newer build uses its own files.
--
-- Pure: no love.* calls; file access, Json and sha256 are injected. Tests
-- drive all of it.

local N = {}

N.DIR = "native"                      -- <save>/native/<v>/  (the installs)
N.BUNDLE = "native"                   -- the folder inside a platform payload
N.MANIFEST = "native-manifest.json"
N.STAMP = "installed.json"
N.FORMAT = 1
N.MOUNT = "__pokeport_native"         -- where the worker mounts a downloaded payload to read it

-- What each platform's payload carries. The library is the only file the game
-- loads; the notices travel with it (Discord's open-source notices).
N.PLATFORMS = {
  ["windows-x64"] = { lib = "discord_partner_sdk.dll" },
  ["linux-x64"] = { lib = "libdiscord_partner_sdk.so" },
  ["macos"] = { lib = "libdiscord_partner_sdk.dylib" },
}
N.SDK_FOLDER = "discord_social_sdk"
N.NOTICES = "discord_social_sdk_notices.txt"

-- Which platform payload this host takes: key | nil, why. osName is
-- love.system.getOS(); arch is jit.arch ("x64", "arm64", ...).
function N.platformKey(osName, arch)
  if osName == "Windows" then
    if arch == nil or arch == "x64" then return "windows-x64" end
    return nil, "the Discord Social SDK has no Windows " .. tostring(arch) .. " build"
  elseif osName == "Linux" then
    if arch == nil or arch == "x64" then return "linux-x64" end
    return nil, "the Discord Social SDK has no Linux " .. tostring(arch) .. " build"
  elseif osName == "OS X" then
    return "macos" -- one universal library
  elseif osName == "Android" then
    return nil, "Android updates install the whole app (the APK) instead"
  elseif osName == "iOS" then
    return nil, "iOS has no Discord Social SDK build in this app"
  end
  return nil, ("no platform payload for %s"):format(tostring(osName))
end

function N.dirRel(version) return N.DIR .. "/" .. tostring(version) end
function N.stampRel(version) return N.dirRel(version) .. "/" .. N.STAMP end
function N.bundleManifest() return N.BUNDLE .. "/" .. N.MANIFEST end

-- a manifest path that may be written into the save folder: relative,
-- forward slashes, no "..", no drive, only plain characters, under the SDK
-- folder (the only thing the native files are for)
function N.safePath(p)
  if type(p) ~= "string" or p == "" or #p > 160 then return false end
  if p:find("\\", 1, true) or p:sub(1, 1) == "/" or p:find(":", 1, true) then return false end
  if p:find("[^%w%._%-/]") then return false end
  for part in p:gmatch("[^/]+") do
    if part == ".." or part == "." then return false end
  end
  if p:find("//", 1, true) then return false end
  return p:sub(1, #N.SDK_FOLDER + 1) == N.SDK_FOLDER .. "/"
end

-- native-manifest.json -> manifest | nil, why
function N.parseManifest(text, Json, expectVersion, expectPlat)
  if type(text) ~= "string" or text == "" then return nil, "no native manifest in the payload" end
  local ok, doc = pcall(Json.decode, text)
  if not ok or type(doc) ~= "table" then return nil, "the native manifest is not JSON" end
  if tonumber(doc.format) ~= N.FORMAT then return nil, "unknown native manifest format " .. tostring(doc.format) end
  if expectVersion and tostring(doc.app) ~= tostring(expectVersion) then
    return nil, ("the native files are for %s, not %s"):format(tostring(doc.app), tostring(expectVersion))
  end
  if expectPlat and doc.platform ~= expectPlat then
    return nil, ("the native files are for %s, not %s"):format(tostring(doc.platform), tostring(expectPlat))
  end
  if type(doc.files) ~= "table" or #doc.files == 0 then return nil, "the native manifest lists no files" end
  local files, seen = {}, {}
  for _, f in ipairs(doc.files) do
    if type(f) ~= "table" or not N.safePath(f.path) then
      return nil, "the native manifest lists an unsafe path: " .. tostring(type(f) == "table" and f.path or f)
    end
    if type(f.sha256) ~= "string" or not f.sha256:match("^%x+$") or #f.sha256 ~= 64 then
      return nil, "no sha256 for " .. f.path
    end
    if seen[f.path] then return nil, "listed twice: " .. f.path end
    seen[f.path] = true
    files[#files + 1] = { path = f.path, sha256 = f.sha256:lower(), size = tonumber(f.size) }
  end
  local lib = expectPlat and N.PLATFORMS[expectPlat] and (N.SDK_FOLDER .. "/" .. N.PLATFORMS[expectPlat].lib)
  if lib and not seen[lib] then return nil, "the native files do not hold " .. lib end
  return { format = N.FORMAT, app = tostring(doc.app), platform = doc.platform, sdk = doc.sdk, files = files }
end

-- installed.json, what a finished install writes LAST. `id` = the library's
-- sha256 from the manifest (a changed library in a re-published payload
-- installs again).
local function libSha(manifest)
  local lib = N.PLATFORMS[manifest.platform]
  for _, f in ipairs(manifest.files) do
    if lib and f.path == N.SDK_FOLDER .. "/" .. lib.lib then return f.sha256 end
  end
  return manifest.files[1] and manifest.files[1].sha256 or nil
end

function N.stampText(Json, manifest)
  return Json.encode({ format = N.FORMAT, app = manifest.app, platform = manifest.platform,
                       sdk = manifest.sdk, lib = libSha(manifest), files = #manifest.files })
end

-- Is an install needed? stampText = installed.json's text or nil; libHash
-- (optional) = the library's sha256 the payload's manifest lists.
function N.needsInstall(stampText, Json, version, plat, libHash)
  if type(stampText) ~= "string" or stampText == "" then return true, "not installed" end
  local ok, doc = pcall(Json.decode, stampText)
  if not ok or type(doc) ~= "table" then return true, "installed.json unreadable" end
  if tostring(doc.app) ~= tostring(version) then return true, "installed for " .. tostring(doc.app) end
  if doc.platform ~= plat then return true, "installed for " .. tostring(doc.platform) end
  if libHash and type(doc.lib) == "string" and doc.lib:lower() ~= libHash:lower() then
    return true, "the payload's library changed"
  end
  return false, "installed"
end

-- what to copy: { { from = "<prefix>native/<path>", to = "native/<v>/<path>", sha256, size } }
function N.plan(manifest, version, prefix)
  local out = {}
  for _, f in ipairs(manifest.files) do
    out[#out + 1] = { from = (prefix or "") .. N.BUNDLE .. "/" .. f.path,
                      to = N.dirRel(version) .. "/" .. f.path, sha256 = f.sha256, size = f.size }
  end
  return out
end

-- one file read out of the payload against its plan step: true | false, why.
-- sha256hex(bytes) -> hex is injected (love.data in the game, Crypto in tests).
function N.verifyFile(bytes, step, sha256hex)
  if type(bytes) ~= "string" then return false, "missing from the payload: " .. tostring(step.from) end
  if step.size and #bytes ~= step.size then return false, "wrong size: " .. tostring(step.from) end
  if tostring(sha256hex(bytes)):lower() ~= step.sha256 then return false, "checksum mismatch: " .. tostring(step.from) end
  return true
end

-- N.extract(io, prefix, version, plat, Json, sha256hex) -> true, "installed" | "already" | false, why
--
-- Out of a payload readable at <prefix> (the worker's mount point "__pokeport_native/",
-- or "" for the payload Boot mounted over "/") into <save>/native/<version>/.
-- io = { read(path) -> string|nil, write(path, data) -> ok, mkdir(path), remove(path) }.
-- installed.json is removed first and written last: an interrupted copy is
-- never trusted.
function N.extract(io, prefix, version, plat, Json, sha256hex)
  prefix = prefix or ""
  local text = io.read(prefix .. N.bundleManifest())
  if not text then return false, "this payload carries no native files" end
  local man, why = N.parseManifest(text, Json, version, plat)
  if not man then return false, why end
  local need = N.needsInstall(io.read(N.stampRel(version)), Json, version, plat, libSha(man))
  if not need then return true, "already" end
  io.remove(N.stampRel(version))
  for _, step in ipairs(N.plan(man, version, prefix)) do
    local bytes = io.read(step.from)
    local ok, err = N.verifyFile(bytes, step, sha256hex)
    if not ok then return false, err end
    local dir = step.to:match("^(.*)/[^/]+$")
    if dir then io.mkdir(dir) end
    if io.read(step.to) ~= bytes and not io.write(step.to, bytes) then
      return false, "could not write " .. step.to .. " (in use?)"
    end
  end
  if not io.write(N.stampRel(version), N.stampText(Json, man)) then
    return false, "could not write " .. N.STAMP
  end
  return true, "installed"
end

-- every entry of native/ that may go: other versions' folders.
-- keep = { ["0.8.76"] = true, ... } (the running and the downloaded one)
function N.prunable(entries, keep)
  local out = {}
  for _, e in ipairs(entries or {}) do
    local v = e:match("^(%d+%.%d+%.%d+)$")
    if v and not (keep and keep[v]) then out[#out + 1] = e end
  end
  return out
end

-- The folder SocialSdk should try first: "<save>/native/<engine>/discord_social_sdk"
-- when that install finished, else nil. exists(path) -> bool (io.open in the game).
function N.sdkDir(saveDir, engine, exists)
  if type(saveDir) ~= "string" or saveDir == "" or type(engine) ~= "string" then return nil end
  if not engine:match("^%d+%.%d+%.%d+$") then return nil end
  local base = saveDir:gsub("\\", "/"):gsub("/+$", "") .. "/" .. N.dirRel(engine)
  if exists and not exists(base .. "/" .. N.STAMP) then return nil end
  return base .. "/" .. N.SDK_FOLDER
end

-- love.filesystem as N.extract's io (the game side; tests pass their own)
function N.loveIO(fs)
  return {
    read = function(p) local ok, d = pcall(fs.read, p) return ok and d or nil end,
    write = function(p, d) local ok, r = pcall(fs.write, p, d) return ok and r and true or false end,
    mkdir = function(p) pcall(fs.createDirectory, p) end,
    remove = function(p) pcall(fs.remove, p) end,
  }
end

return N
