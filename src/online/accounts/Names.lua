-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: LINK HUB USERNAMES (docs/online-accounts.md). Pure; the game checks a
-- name with this before asking, the hub checks it again and is the authority.
--
--   Names.check(text, extraBlocked) -> display | nil, reason, words
--   Names.skeleton(text) -> the key two names collide on
--
-- A name: 3-16 characters, letters / digits / _ / -, starts with a letter,
-- no two separators in a row, doesn't end in one. Shown as typed ("Ash_K");
-- unique by its SKELETON: lower case, separators dropped, look-alikes folded
-- (0=o, 1=i=l, 5=s, 3=e, 4=a, 7=t, 8=b, 2=z, 6=9=g, rn=m, vv=w), so "ASH_K",
-- "ashk" and "A5HK" are one name.

local Names = {}

Names.MIN = 3
Names.MAX = 16

local FOLD = { ["0"] = "o", ["1"] = "l", ["i"] = "l", ["5"] = "s", ["3"] = "e", ["4"] = "a",
               ["7"] = "t", ["8"] = "b", ["2"] = "z", ["6"] = "g", ["9"] = "g" }

function Names.skeleton(text)
  local s = tostring(text or ""):lower():gsub("[_%-%s%.]", "")
  s = s:gsub(".", FOLD)
  s = s:gsub("rn", "m"):gsub("vv", "w")
  return s
end

-- names nobody may take (staff look-alikes, system words); compared by skeleton
local RESERVED = {
  "admin", "administrator", "moderator", "mod", "mods", "modteam", "staff", "support", "system", "server",
  "hub", "linkhub", "official", "gen2recomped", "recomped", "retrorecomped", "discord", "everyone", "here",
  "null", "nil", "undefined", "root", "owner", "dev", "developer", "gm", "gamemaster", "trainer", "player",
  "guest", "anonymous", "unknown", "nobody", "host", "relay", "world", "you", "me", "nintendo", "gamefreak",
  "creatures", "pokemon", "help", "info", "security", "bot",
}
-- reserved as a start ("admin2", "officialash")
local RESERVED_PREFIX = { "admin", "moderat", "official", "staff", "support", "linkhub", "recomped", "gen2recomped",
                          "retrorecomped", "system", "discord" }
-- not anywhere in a name (skeleton substring); a hub adds more in its config
local BLOCKED = {
  "fuck", "shit", "cunt", "nigg", "nlgg", "faggot", "fagg", "rape", "nazi", "hitler", "porn", "penis", "vagina",
  "whore", "slut", "bitch", "retard", "kys", "killyourself", "dick", "pussy", "wank", "twat", "kike", "spic",
  "chink", "tranny", "molest", "pedo",
}

local reservedSet, prefixList, blockedList = {}, {}, {}
for _, w in ipairs(RESERVED) do reservedSet[Names.skeleton(w)] = true end
for _, w in ipairs(RESERVED_PREFIX) do prefixList[#prefixList + 1] = Names.skeleton(w) end
for _, w in ipairs(BLOCKED) do blockedList[#blockedList + 1] = Names.skeleton(w) end

local WORDS = {
  short = "Names are " .. Names.MIN .. " to " .. Names.MAX .. " characters.",
  chars = "Use letters, digits, _ and - only.",
  start = "A name starts with a letter.",
  seps = "No two _ or - in a row, and not at the end.",
  reserved = "That name is reserved.",
  blocked = "That name isn't allowed.",
}
Names.WORDS = WORDS

-- display (trimmed) or nil, reason code, words
function Names.check(text, extraBlocked)
  if type(text) ~= "string" then return nil, "short", WORDS.short end
  local s = text:match("^%s*(.-)%s*$")
  if #s < Names.MIN or #s > Names.MAX then return nil, "short", WORDS.short end
  if s:find("[^%w_%-]") then return nil, "chars", WORDS.chars end
  if not s:sub(1, 1):match("%a") then return nil, "start", WORDS.start end
  if s:find("[_%-][_%-]") or s:sub(-1):match("[_%-]") then return nil, "seps", WORDS.seps end
  local sk = Names.skeleton(s)
  if #sk < Names.MIN then return nil, "short", WORDS.short end
  if reservedSet[sk] then return nil, "reserved", WORDS.reserved end
  for _, p in ipairs(prefixList) do
    if sk:sub(1, #p) == p then return nil, "reserved", WORDS.reserved end
  end
  for _, b in ipairs(blockedList) do
    if sk:find(b, 1, true) then return nil, "blocked", WORDS.blocked end
  end
  if type(extraBlocked) == "table" then
    for _, w in ipairs(extraBlocked) do
      local b = type(w) == "string" and Names.skeleton(w) or ""
      if #b >= 3 and sk:find(b, 1, true) then return nil, "blocked", WORDS.blocked end
    end
  end
  return s
end

return Names
