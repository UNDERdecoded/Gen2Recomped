-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SHAREABLE INVITES: one invite (a code the game already understands --
-- InviteCode direct / hub / world codes, six-symbol short codes) in three
-- wrappers:
--
--   deep link    recomped://join/<kind>/<CODE>[?game=<id>]
--                (opens the app where the OS knows the scheme)
--   web link     https://<hub>/i/<kind>/<CODE>[?game=<id>]
--                (the Link Hub serves a page that shows the code, a COPY
--                button and an "open the app" link; works on any phone,
--                Xbox browser or PC, with or without the app)
--   join secret  join:<k>:<CODE>[@<game>]   (Discord's activity join
--                secret, <= 128 characters; k = m battle, w world,
--                t tournament, h hub -- DiscordPresence's "m"/"t" kept)
--
--   InviteLink.deepLink(inv) / InviteLink.webLink(base, inv) / InviteLink.secret(inv)
--   InviteLink.parse(text) -> { kind, code, game } | nil, why
--
-- kinds: "battle", "world", "tournament", "hub". Pure Lua.

local L = {}

L.SCHEME = "recomped"
L.KINDS = { battle = "m", world = "w", tournament = "t", hub = "h" }
L.FROM_TAG = { m = "battle", w = "world", t = "tournament", h = "hub" }
L.MAX_CODE = 64
L.MAX_SECRET = 128

local function cleanCode(code)
  if type(code) ~= "string" then return nil end
  code = code:gsub("%s+", ""):upper()
  if code == "" or #code > L.MAX_CODE or code:find("[^%w%-]") then return nil end
  return code
end
L.cleanCode = cleanCode

local function cleanGame(g)
  if type(g) ~= "string" or g == "" or #g > 24 or g:find("[^%w_]") then return nil end
  return g:lower()
end

local function cleanKind(k)
  if type(k) ~= "string" then return nil end
  k = k:lower()
  if L.KINDS[k] then return k end
  if L.FROM_TAG[k] then return L.FROM_TAG[k] end
  return nil
end

-- inv = { kind, code, game }
local function checked(inv)
  if type(inv) ~= "table" then return nil, "no invite" end
  local kind, code = cleanKind(inv.kind), cleanCode(inv.code)
  if not kind then return nil, "unknown invite kind" end
  if not code then return nil, "bad code" end
  -- upd6: a relay room (the host's Link Hub listening code, six symbols)
  local relay = type(inv.relay) == "string" and inv.relay:upper():match("^[%w]+$") and #inv.relay <= 8 and inv.relay:upper() or nil
  return { kind = kind, code = code, game = cleanGame(inv.game), relay = relay }
end
L.check = checked

function L.deepLink(inv)
  local c, why = checked(inv)
  if not c then return nil, why end
  return ("%s://join/%s/%s%s"):format(L.SCHEME, c.kind, c.code, c.game and ("?game=" .. c.game) or "")
end

-- base: the hub's public https URL ("https://hub.example.org")
function L.webLink(base, inv)
  local c, why = checked(inv)
  if not c then return nil, why end
  if type(base) ~= "string" or not base:match("^https?://[%w%.%-:]+") then return nil, "no hub web address" end
  base = base:gsub("/+$", "")
  return ("%s/i/%s/%s%s"):format(base, c.kind, c.code, c.game and ("?game=" .. c.game) or "")
end

function L.secret(inv)
  local c, why = checked(inv)
  if not c then return nil, why end
  local s = ("join:%s:%s%s%s"):format(L.KINDS[c.kind], c.code, c.game and ("@" .. c.game) or "",
                                       c.relay and ("~" .. c.relay) or "") -- upd6
  if #s > L.MAX_SECRET then return nil, "too long for a Discord secret" end
  return s
end

-- the share text a phone / Xbox player pastes into any chat
function L.shareText(base, inv)
  local web = base and L.webLink(base, inv)
  local deep = L.deepLink(inv)
  local c = checked(inv)
  if not c then return nil end
  local what = c.kind == "battle" and "battle me" or c.kind == "world" and "join my world"
               or c.kind == "tournament" and "join my tournament" or "join my Link Hub"
  local lines = { ("Come %s in RetroRecomped! Code: %s"):format(what, c.code) }
  if web then lines[#lines + 1] = web end
  if deep then lines[#lines + 1] = deep end
  return table.concat(lines, "\n")
end

local function query(q)
  local out = {}
  for k, v in tostring(q or ""):gmatch("([%w_]+)=([^&]*)") do out[k:lower()] = v end
  return out
end

-- anything a player may paste or a launcher may be handed
function L.parse(text)
  if type(text) ~= "string" then return nil, "nothing to read" end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  if #text > 600 then return nil, "too long" end
  -- recomped://join/<kind>/<code>?game=
  local kind, code, q = text:match("^[Rr][Ee][Cc][Oo][Mm][Pp][Ee][Dd]://[Jj][Oo][Ii][Nn]/([%a]+)/([%w%-]+)%??(.*)$")
  if kind then
    return checked({ kind = kind, code = code, game = query(q).game })
  end
  -- https://host/i/<kind>/<code>?game=   (any host: a friend's hub too)
  kind, code, q = text:match("^[Hh][Tt][Tt][Pp][Ss]?://[^/%s]+/i/([%a]+)/([%w%-]+)/?%??([^%s#]*)")
  if kind then
    return checked({ kind = kind, code = code, game = query(q).game })
  end
  -- join:<k>:<code>[@game]  (and DiscordPresence's older "<k>:<code>")
  local tag, rest = text:match("^join:(%a):(.+)$")
  if not tag then tag, rest = text:match("^(%a):([%w%-]+.*)$") end
  if tag then
    -- upd6: an optional "~ROOM" (the host's relay listening code) at the end
    local relay
    local body, r = rest:match("^(.-)~([%w]+)$")
    if body then rest, relay = body, r end
    local c, g = rest:match("^([%w%-]+)@([%w_]+)$")
    return checked({ kind = tag, code = c or rest, game = g, relay = relay })
  end
  -- a link or secret somewhere inside a longer message
  local inner = text:match("[Rr][Ee][Cc][Oo][Mm][Pp][Ee][Dd]://%S+") or text:match("https?://%S+/i/%S+")
  if inner and inner ~= text then return L.parse(inner) end
  return nil, "not an invite link"
end

return L
