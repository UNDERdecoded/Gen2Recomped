-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISCORD SOCIAL SDK, LOADED AT RUN TIME (PC only: Windows, macOS, Linux).
--
-- Release builds ship Discord's library beside the game (scripts/build.sh
-- ship_discord_sdk); an install updated in-app gets it from its platform's
-- update payload, extracted to <save>/native/<version>/ (src/update/Native.lua,
-- tried first). A player can also put it in ONE folder by hand (docs/discord-setup.md);
-- the game binds its C API directly (SdkFfi.lua). The optional C shim
-- (tools/discord-shim) is used instead when it sits beside it:
--
--   <save folder>/discord_social_sdk/      (or discord_social_sdk/ next to
--                                           the game, or $POKEPORT_DISCORD_SDK_DIR)
--     Windows  discord_partner_sdk.dll         + recomped_discord_shim.dll
--     macOS    libdiscord_partner_sdk.dylib    + librecomped_discord_shim.dylib
--     Linux    libdiscord_partner_sdk.so       + librecomped_discord_shim.so
--
-- recomped_discord_shim is our small C layer (tools/discord-shim/), built
-- against the SDK's cdiscord.h: a flat API with no callbacks (events are
-- queued in C and popped here), so LuaJIT never gets called back from C++.
--
-- With either file missing -- or on a phone, a console, a build without
-- FFI -- every function here says "not installed" and the Discord screens
-- hide the friends / invite parts. This module downloads nothing (only the
-- updater does, from this game's own release).
--
--   SocialSdk.installed() -> bool, dir | false, why
--   SocialSdk.open(appId) -> client | nil, why
--     client:token(accessToken)   client:tick() -> { event, ... }
--     client:status()             client:friends() -> { friend, ... }
--     client:setActivity(a)       client:clearActivity()
--     client:invite(userId, text) client:accept(inviteId)
--     client:registerLaunch(cmd)  client:close()
--
-- Tests swap the native library for a fake with SocialSdk._setLib(lib) (the
-- same rds_* functions; buffers are still ffi char arrays).

local Json = require("src.link.Json")

local Sdk = {}

Sdk.ABI = 1
Sdk.FOLDER = "discord_social_sdk"

Sdk.CDEF = [[
int  rds_abi(void);
int  rds_init(const char *app_id);
void rds_shutdown(void);
void rds_update_token(const char *access_token);
void rds_connect(void);
void rds_disconnect(void);
void rds_run_callbacks(void);
int  rds_status(char *buf, int cap);
int  rds_poll_event(char *buf, int cap);
int  rds_friends_json(char *buf, int cap);
int  rds_set_activity(const char *details, const char *state,
                      const char *party_id, int party_size, int party_max,
                      const char *join_secret,
                      const char *large_image, const char *large_text,
                      long long start_unix);
void rds_clear_activity(void);
int  rds_send_invite(const char *user_id, const char *content);
int  rds_accept_invite(int invite_id);
int  rds_register_launch_command(const char *command);
]]

local cache = { checked = false }
Sdk._cache = cache

-- which OS family, for file names (nil: no SDK there)
function Sdk.platform()
  local name
  if love and love.system and love.system.getOS then
    local ok, n = pcall(love.system.getOS)
    if ok then name = n end
  end
  if not name then
    local okF, ffi = pcall(require, "ffi")
    if okF then name = ({ Windows = "Windows", OSX = "OS X", Linux = "Linux" })[ffi.os] end
  end
  if name == "Windows" or name == "OS X" or name == "Linux" then return name end
  return nil
end

function Sdk.fileNames(os)
  os = os or Sdk.platform()
  if os == "Windows" then return "discord_partner_sdk.dll", "recomped_discord_shim.dll" end
  if os == "OS X" then return "libdiscord_partner_sdk.dylib", "librecomped_discord_shim.dylib" end
  if os == "Linux" then return "libdiscord_partner_sdk.so", "librecomped_discord_shim.so" end
  return nil
end

-- folders tried, in order
function Sdk.searchDirs()
  local dirs = {}
  local function add(d)
    if type(d) == "string" and d ~= "" then dirs[#dirs + 1] = (d:gsub("\\", "/"):gsub("/+$", "")) end
  end
  add(os.getenv("POKEPORT_DISCORD_SDK_DIR"))
  local fs = love and love.filesystem
  -- upd1/upd2: the native files of THIS version, extracted from its platform
  -- payload by the in-app updater (src/update/Native.lua): <save>/native/<engine>/... --
  -- only once its installed.json says the install finished
  if fs and fs.getSaveDirectory then
    pcall(function()
      local okV, Version = pcall(require, "src.core.Version")
      local Native = require("src.update.Native")
      local d = Native.sdkDir(fs.getSaveDirectory(), okV and Version.engine or nil, function(p)
        local f = io.open(p, "rb")
        if f then f:close() return true end
        return false
      end)
      add(d)
    end)
  end
  if fs then
    if fs.getSaveDirectory then
      local ok, d = pcall(fs.getSaveDirectory)
      if ok and d then add(d .. "/" .. Sdk.FOLDER) end
    end
    -- a packaged build: beside the fused game (Windows: the .exe's folder;
    -- AppImage: $APPDIR/discord_social_sdk; macOS: the .app's Frameworks)
    if fs.isFused and fs.getSource then
      local okF, fused = pcall(fs.isFused)
      local okS, src = pcall(fs.getSource)
      if okF and fused and okS and type(src) == "string" then
        local d = src:gsub("\\", "/"):match("^(.*)/[^/]*$")
        if d then
          add(d)
          add(d .. "/" .. Sdk.FOLDER)
          add(d .. "/../Frameworks")
        end
      end
    end
    local appdir = os.getenv("APPDIR")
    if appdir and appdir ~= "" then add(appdir .. "/" .. Sdk.FOLDER) end
    if fs.getSourceBaseDirectory then
      local ok, d = pcall(fs.getSourceBaseDirectory)
      if ok and d then
        add(d .. "/" .. Sdk.FOLDER)
        add(d)
      end
    end
  end
  return dirs
end

local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close() return true end
  return false
end

-- are both files there? (cached: a file check, never a load)
function Sdk.installed(force)
  if cache.checked and not force then return cache.dir ~= nil, cache.dir or cache.why end
  cache.checked, cache.dir, cache.why = true, nil, nil
  if Sdk._fakeLib then cache.dir = "(test)" return true, cache.dir end
  local os = Sdk.platform()
  if not os then cache.why = "Discord friends and invites need the PC version" return false, cache.why end
  local okF = pcall(require, "ffi")
  if not okF then cache.why = "this build can't load native libraries" return false, cache.why end
  local sdkName, shimName = Sdk.fileNames(os)
  for _, d in ipairs(Sdk.searchDirs()) do
    if exists(d .. "/" .. sdkName) then
      cache.dir = d
      cache.shim = exists(d .. "/" .. shimName)
      return true, d
    end
  end
  cache.why = ("the Discord Social SDK is not installed (%s in %s)"):format(sdkName, Sdk.FOLDER)
  return false, cache.why
end

-- load the two libraries; lib | nil, why
function Sdk.load()
  if Sdk._fakeLib then return Sdk._fakeLib end
  if cache.lib then return cache.lib end
  if cache.loadFailed then return nil, cache.loadFailed end
  local ok, dir = Sdk.installed()
  if not ok then return nil, dir end
  local ffi = require("ffi")
  local sdkName, shimName = Sdk.fileNames()
  if not cache.shim then
    -- no shim built: the SDK's C API straight through the FFI (SdkFfi.lua)
    local lib, why = require("src.online.discord.SdkFfi").open(dir .. "/" .. sdkName)
    if not lib then cache.loadFailed = why return nil, why end
    cache.lib = lib
    return lib
  end
  local okC, errC = pcall(ffi.cdef, Sdk.CDEF)
  if not okC and not tostring(errC):find("redefin") then
    cache.loadFailed = "FFI declarations: " .. tostring(errC)
    return nil, cache.loadFailed
  end
  -- the SDK first, by full path: the shim's import of it then resolves to
  -- the copy already in memory (Windows looks next to the .exe otherwise)
  local okS, sdkLib = pcall(ffi.load, dir .. "/" .. sdkName)
  if not okS then cache.loadFailed = "can't load " .. sdkName .. ": " .. tostring(sdkLib) return nil, cache.loadFailed end
  local okH, shim = pcall(ffi.load, dir .. "/" .. shimName)
  if not okH then cache.loadFailed = "can't load " .. shimName .. ": " .. tostring(shim) return nil, cache.loadFailed end
  local okA, abi = pcall(function() return shim.rds_abi() end)
  if not okA or tonumber(abi) ~= Sdk.ABI then
    cache.loadFailed = ("%s is ABI %s, the game needs %d: rebuild it from tools/discord-shim"):format(shimName, tostring(abi), Sdk.ABI)
    return nil, cache.loadFailed
  end
  cache.lib, cache.sdkLib = shim, sdkLib
  return shim
end

---------------------------------------------------------------- the client

local Client = {}
Client.__index = Client

local function buf(ffi, n) return ffi.new("char[?]", n) end

-- read a string out of a (buf, cap) -> len | -needed function
local function readGrow(ffi, fn, first)
  local cap = first or 2048
  for _ = 1, 6 do
    local b = buf(ffi, cap)
    local n = tonumber(fn(b, cap))
    if n >= 0 then return n > 0 and ffi.string(b, n) or "" end
    cap = math.max(cap * 2, -n + 16)
    if cap > 4 * 1024 * 1024 then return nil end
  end
  return nil
end

function Sdk.open(appId)
  local lib, why = Sdk.load()
  if not lib then return nil, why end
  local ffi = require("ffi")
  local ok, res = pcall(function() return lib.rds_init(tostring(appId)) end)
  if not ok or tonumber(res) ~= 1 then return nil, "the Social SDK did not start (" .. tostring(ok and res or res) .. ")" end
  return setmetatable({ lib = lib, ffi = ffi, appId = tostring(appId), evbuf = buf(ffi, 4096) }, Client)
end

function Client:token(access)
  if type(access) ~= "string" or access == "" then return false end
  pcall(self.lib.rds_update_token, access)
  return true
end

function Client:connect() pcall(self.lib.rds_connect) end
function Client:disconnect() pcall(self.lib.rds_disconnect) end

function Client:status()
  local ok, s = pcall(readGrow, self.ffi, function(b, c) return self.lib.rds_status(b, c) end, 32)
  return ok and s or "unknown"
end

-- run the SDK's callbacks, then drain the queued events
function Client:tick()
  local events = {}
  if self.closed then return events end
  pcall(self.lib.rds_run_callbacks)
  for _ = 1, 64 do
    local ok, text = pcall(readGrow, self.ffi, function(b, c) return self.lib.rds_poll_event(b, c) end, 4096)
    if not ok or not text or text == "" then break end
    local okJ, ev = pcall(Json.decode, text)
    if okJ and type(ev) == "table" and type(ev.ev) == "string" then events[#events + 1] = ev end
  end
  return events
end

local STATUS_RANK = { online = 1, streaming = 1, idle = 2, dnd = 3, invisible = 4, offline = 4, unknown = 5 }

-- friends, sorted: playing this game first, then online, then the rest
function Client:friends()
  local ok, text = pcall(readGrow, self.ffi, function(b, c) return self.lib.rds_friends_json(b, c) end, 16384)
  if not ok or not text then return {} end
  local okJ, list = pcall(Json.decode, text)
  if not okJ or type(list) ~= "table" then return {} end
  local out = {}
  for _, f in ipairs(list) do
    if type(f) == "table" and type(f.id) == "string" then
      local name = (type(f.name) == "string" and f.name ~= "") and f.name or tostring(f.username or "?")
      local status = STATUS_RANK[f.status] and f.status or "unknown"
      out[#out + 1] = { id = f.id, name = name, username = f.username, status = status,
                        inGame = f.app == self.appId, details = f.details, state = f.state,
                        app = f.app, party = type(f.party) == "table" and f.party or nil }
    end
  end
  table.sort(out, function(a, b)
    if a.inGame ~= b.inGame then return a.inGame end
    local ra, rb = STATUS_RANK[a.status] or 5, STATUS_RANK[b.status] or 5
    if ra ~= rb then return ra < rb end
    return a.name:lower() < b.name:lower()
  end)
  return out
end

-- a = { details, state, partyId, partySize, partyMax, joinSecret, largeImage, largeText, start }
function Client:setActivity(a)
  a = a or {}
  local function s(v, max) v = type(v) == "string" and v or "" return #v > max and v:sub(1, max) or v end
  local ok, res = pcall(self.lib.rds_set_activity, s(a.details, 128), s(a.state, 128), s(a.partyId, 128),
                        tonumber(a.partySize) or 0, tonumber(a.partyMax) or 0, s(a.joinSecret, 128),
                        s(a.largeImage, 128), s(a.largeText, 128), tonumber(a.start) or 0)
  return ok and tonumber(res) == 1
end

function Client:clearActivity() pcall(self.lib.rds_clear_activity) end

function Client:invite(userId, content)
  local D = require("src.online.discord.DiscordApi")
  if not D.validId(userId) then return false end
  local ok, res = pcall(self.lib.rds_send_invite, userId, tostring(content or ""):sub(1, 200))
  return ok and tonumber(res) == 1
end

function Client:accept(inviteId)
  local ok, res = pcall(self.lib.rds_accept_invite, tonumber(inviteId) or 0)
  return ok and tonumber(res) == 1
end

-- (the direct C API binding only; a shim library without them says no)
function Client:askToJoin(userId)
  local D = require("src.online.discord.DiscordApi")
  if not D.validId(userId) or not self.lib.rds_send_join_request then return false end
  local ok, res = pcall(self.lib.rds_send_join_request, userId)
  return ok and tonumber(res) == 1
end

function Client:letIn(inviteId)
  if not self.lib.rds_join_request_reply then return false end
  local ok, res = pcall(self.lib.rds_join_request_reply, tonumber(inviteId) or 0)
  return ok and tonumber(res) == 1
end

function Client:dropInvite(inviteId)
  if self.lib.rds_drop_invite then pcall(self.lib.rds_drop_invite, tonumber(inviteId) or 0) end
end

function Client:registerLaunch(cmd)
  if type(cmd) ~= "string" or cmd == "" then return false end
  local ok, res = pcall(self.lib.rds_register_launch_command, cmd)
  return ok and tonumber(res) == 1
end

function Client:close()
  if self.closed then return end
  self.closed = true
  pcall(self.lib.rds_shutdown)
end

-- upd1: look again (the updater just installed this version's native
-- extras). A library already loaded stays loaded; only a miss is retried.
function Sdk.rescan()
  if cache.lib then return true, cache.dir end
  cache.checked, cache.dir, cache.why, cache.loadFailed, cache.shim = false, nil, nil, nil, nil
  return Sdk.installed(true)
end

-- tests
function Sdk._setLib(lib)
  Sdk._fakeLib = lib
  cache.checked, cache.dir, cache.why, cache.lib, cache.loadFailed = false, nil, nil, nil, nil
end

function Sdk._reset()
  Sdk._fakeLib = nil
  for k in pairs(cache) do cache[k] = nil end
  cache.checked = false
end

return Sdk
