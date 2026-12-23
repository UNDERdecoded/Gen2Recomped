-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- Discord's public endpoints and the app's public settings, shared by the
-- game (src/online/discord/*) and the Link Hub (src/online/hub/Discord*).
--
-- The APPLICATION ID is public (it is in every invite and presence). The
-- CLIENT SECRET and the BOT TOKEN are never here, nor anywhere in the game:
-- they are environment variables on the hub's server only
-- (POKEPORT_DISCORD_CLIENT_SECRET, POKEPORT_DISCORD_BOT_TOKEN; see
-- docs/discord-setup.md).

local D = {}

D.APP_ID = "1541283827459170324"

D.AUTHORIZE_URL = "https://discord.com/oauth2/authorize"
D.TOKEN_URL = "https://discord.com/api/v10/oauth2/token"
D.REVOKE_URL = "https://discord.com/api/v10/oauth2/token/revoke"
D.ME_URL = "https://discord.com/api/v10/users/@me"
D.COMMANDS_URL = "https://discord.com/api/v10/applications/%s/commands"
D.CDN = "https://cdn.discordapp.com"

-- identify: who you are (id, name, avatar). The Social SDK's presence scopes
-- (friends list, rich presence, game invites) ride along when the SDK is
-- installed (Client::GetDefaultPresenceScopes = "openid sdk.social_layer_presence").
D.SCOPES_BASIC = { "identify" }
D.SCOPES_SOCIAL = { "identify", "openid", "sdk.social_layer_presence" }

-- the only scopes a game may ask the hub for
D.ALLOWED_SCOPES = { identify = true, openid = true, ["sdk.social_layer_presence"] = true }

function D.escape(s)
  return (tostring(s):gsub("[^%w%-%._~]", function(c) return ("%%%02X"):format(c:byte()) end))
end

function D.unescape(s)
  return (tostring(s):gsub("%+", " "):gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

-- application/x-www-form-urlencoded, keys sorted (stable for tests)
function D.form(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  local out = {}
  for _, k in ipairs(keys) do out[#out + 1] = D.escape(k) .. "=" .. D.escape(t[k]) end
  return table.concat(out, "&")
end

function D.parseQuery(q)
  local out = {}
  for pair in tostring(q or ""):gmatch("[^&]+") do
    local k, v = pair:match("^([^=]*)=?(.*)$")
    if k and k ~= "" then out[D.unescape(k)] = D.unescape(v) end
  end
  return out
end

-- scopes the hub will request: only the allowed ones, identify always first
function D.cleanScopes(list)
  local out, seen = { "identify" }, { identify = true }
  if type(list) == "string" then
    local t = {}
    for w in list:gmatch("[^%s]+") do t[#t + 1] = w end
    list = t
  end
  for _, s in ipairs(type(list) == "table" and list or {}) do
    if D.ALLOWED_SCOPES[s] and not seen[s] then
      seen[s] = true
      out[#out + 1] = s
    end
  end
  return out
end

function D.authorizeUrl(o)
  return D.AUTHORIZE_URL .. "?" .. D.form({
    response_type = "code",
    client_id = o.appId or D.APP_ID,
    scope = table.concat(D.cleanScopes(o.scopes), " "),
    redirect_uri = o.redirectUri,
    state = o.state,
    code_challenge = o.challenge,
    code_challenge_method = "S256",
    prompt = o.prompt or "consent",
  })
end

-- a Discord id is a 64-bit snowflake: always a decimal STRING here (it does
-- not fit a Lua number)
function D.validId(id)
  return type(id) == "string" and #id >= 15 and #id <= 20 and not id:find("%D")
end

-- (id >> 22) % 6: the default avatar of an account without one (decimal
-- string long division, no 64-bit numbers needed)
function D.defaultAvatarIndex(id)
  if not D.validId(id) then return 0 end
  local q, rem = {}, 0
  for i = 1, #id do
    local cur = rem * 10 + tonumber(id:sub(i, i))
    local d = math.floor(cur / 4194304)
    rem = cur % 4194304
    if #q > 0 or d > 0 then q[#q + 1] = d end
  end
  local m = 0
  for _, d in ipairs(q) do m = (m * 10 + d) % 6 end
  return m
end

function D.validAvatarHash(h)
  return type(h) == "string" and #h >= 32 and #h <= 40 and h:match("^a?_?%x+$") ~= nil
end

-- the PNG the hub fetches for a player's avatar (64 px)
function D.avatarUrl(id, hash, size)
  size = size or 64
  if D.validId(id) and D.validAvatarHash(hash) then
    return ("%s/avatars/%s/%s.png?size=%d"):format(D.CDN, id, hash, size)
  end
  return ("%s/embed/avatars/%d.png"):format(D.CDN, D.defaultAvatarIndex(id))
end

-- what the game shows: the display name, else the username
function D.displayName(user)
  if type(user) ~= "table" then return "?" end
  local n = user.global_name or user.globalName
  if type(n) == "string" and n ~= "" then return n end
  return tostring(user.username or "?")
end

return D
