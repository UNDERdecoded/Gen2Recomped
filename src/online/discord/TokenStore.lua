-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHERE THE DISCORD SIGN-IN LIVES: the player's own save folder,
-- discord/session.json (and the avatar picture beside it). Nothing else in
-- the game reads it, it is never sent anywhere but to the hub that issued
-- it, and it is never logged (TokenStore.redact for any text that might).
--
--   TokenStore.load() -> rec | nil      TokenStore.save(rec) -> ok
--   TokenStore.clear()                  (sign out / unlink: file + picture)
--   TokenStore.normalize(rec) -> rec | nil   (pure; tests)
--
-- rec = { v = 1, via = "direct" | "hub", refresh = "<Discord refresh token, direct sign-in>",
--         hub = "host:port" | nil, session = "<hub session token>" | nil,
--         user = { id, username, globalName, avatar },
--         access = { token, expiresAt } | nil,   -- Discord access token, only
--                                                -- with the Social SDK scopes
--         scopes = { ... }, linkedAt = os.time() }
--
-- TokenStore.fs may be replaced (tests): { read(path), write(path, text),
-- remove(path) }. Default: love.filesystem, else memory only.

local Json = require("src.link.Json")

local T = {}

T.DIR = "discord"
T.PATH = "discord/session.json"
T.AVATAR = "discord/avatar.png"
T.VERSION = 1

local memory = {}

local function loveFs()
  local fs = love and love.filesystem
  if not (fs and fs.write) then return nil end
  return {
    read = function(path)
      local ok, info = pcall(fs.getInfo, path)
      if not (ok and info) then return nil end
      local okR, text = pcall(fs.read, path)
      return okR and text or nil
    end,
    write = function(path, text)
      pcall(fs.createDirectory, T.DIR)
      local ok, res = pcall(fs.write, path, text)
      return ok and res and true or false
    end,
    remove = function(path) pcall(fs.remove, path) return true end,
  }
end

T.fs = nil

local function fsys()
  if T.fs then return T.fs end
  return loveFs() or {
    read = function(path) return memory[path] end,
    write = function(path, text) memory[path] = text return true end,
    remove = function(path) memory[path] = nil return true end,
  }
end

local function str(v, max)
  if type(v) ~= "string" or v == "" then return nil end
  if max and #v > max then return nil end
  return v
end

-- shape-check what was read (a hand-edited or old file must not crash)
function T.normalize(rec)
  if type(rec) ~= "table" then return nil end
  local session = str(rec.session, 256)
  local u = type(rec.user) == "table" and rec.user or nil
  local hasAccess = type(rec.access) == "table" and str(rec.access.token, 512) ~= nil
  -- signed in directly (an access token) or through a hub (a session), or both
  if not ((session or hasAccess) and u and str(u.id, 24)) then return nil end
  local out = {
    v = T.VERSION,
    via = (rec.via == "direct" or rec.via == "hub") and rec.via or (session and "hub" or "direct"),
    hub = str(rec.hub, 120),
    session = session,
    refresh = str(rec.refresh, 512),
    user = { id = u.id, username = str(u.username, 64), globalName = str(u.globalName or u.global_name, 64),
             avatar = str(u.avatar, 64) },
    scopes = {},
    linkedAt = tonumber(rec.linkedAt) or nil,
  }
  if type(rec.access) == "table" and str(rec.access.token, 512) then
    out.access = { token = rec.access.token, expiresAt = tonumber(rec.access.expiresAt) or 0 }
  end
  if type(rec.scopes) == "table" then
    for _, s in ipairs(rec.scopes) do if type(s) == "string" and #s < 64 then out.scopes[#out.scopes + 1] = s end end
  end
  return out
end

-- launcherpower1: the session file is asked for several times every frame
-- (Discord.tick -> Auth.signedIn / hasSocialScopes ...), and on a phone every
-- one of those is a file-system round trip: on the real file system it is
-- read again at most once a second (saves and clears drop the copy at once)
local cached = { at = nil, text = nil }
local function cachedRead()
  if T.fs or not (love and love.timer and love.timer.getTime) then return fsys().read(T.PATH) end
  local now = love.timer.getTime()
  if cached.at and now - cached.at < 1 and now >= cached.at then return cached.text end
  cached.text = fsys().read(T.PATH)
  cached.at = now
  return cached.text
end
function T.forget() cached.at, cached.text = nil, nil end

function T.load()
  local text = cachedRead() -- launcherpower1
  if type(text) ~= "string" or text == "" then return nil end
  local ok, t = pcall(Json.decode, text)
  if not ok then return nil end
  return T.normalize(t)
end

function T.save(rec)
  local n = T.normalize(rec)
  if not n then return false end
  local ok, text = pcall(Json.encode, n)
  if not ok then return false end
  T.forget() -- launcherpower1
  return fsys().write(T.PATH, text)
end

function T.clear()
  T.forget() -- launcherpower1
  local fs = fsys()
  fs.remove(T.PATH)
  fs.remove(T.AVATAR)
  return true
end

function T.saveAvatar(bytes)
  if type(bytes) ~= "string" or #bytes < 8 or bytes:sub(1, 8) ~= "\137PNG\r\n\26\n" then return false end
  return fsys().write(T.AVATAR, bytes)
end

function T.loadAvatar() return fsys().read(T.AVATAR) end

-- hide anything token-shaped before it reaches a log line
function T.redact(text)
  text = tostring(text or "")
  text = text:gsub('("[%w_]*[Tt]oken"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("session"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("verifier"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub('("code"%s*:%s*")[^"]*"', '%1<hidden>"')
  text = text:gsub("([Bb]earer%s+)%S+", "%1<hidden>")
  text = text:gsub("([Bb]ot%s+)[%w%._%-]+", "%1<hidden>")
  return text
end

return T
