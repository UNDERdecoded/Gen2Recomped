-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the conditions a list can use (ach1).
--
-- A condition is plain data read against the LIVE SAVE through the port
-- family's adapter, so the same line answers three questions: "was it just
-- done?" (polled), "had a loaded save already done it?" (the scan) and "how
-- far along is it?" (the bar in the list).
--
--   { flag = "NAME" }                a story flag is set
--   { flags = { "A", "B" } }         every one of them
--   { anyFlag = { "A", "B" } }       one of them
--   { badge = "ID" } { badges = 8 }  a badge / that many
--   { owned = 50 } { seen = 100 }    dex counts
--   { has = { "A", "B" } }           every species registered as owned
--   { hasAny = { "A", "B" } }        one of them
--   { item = "ID" }                  carried or in the item PC
--   { items = { "A", "B" } }         every one of them
--   { level = 50 }                   a party member at that level
--   { party = 6 }                    party size
--   { money = 100000 }
--   { clears = 1 }                   Hall of Fame entries / finished stories
--   { value = "name", at = 10 }      adapter.value(save, "name") >= 10
--   { all = { ... } } { any = { ... } }
--   { test = function(save, adapter) return true end }

local Rules = {}

-- (current, wanted) of one condition; done = current >= wanted
local eval

local function countList(list, fn)
  local n = 0
  for _, v in ipairs(list) do if fn(v) then n = n + 1 end end
  return n, #list
end

local function anyList(list, fn)
  for _, v in ipairs(list) do if fn(v) then return 1, 1 end end
  return 0, 1
end

local function yes(v) return v and 1 or 0, 1 end

local KINDS = {
  { "flag", function(c, s, a) return yes(a.flag(s, c.flag)) end },
  { "flags", function(c, s, a) -- ach3: no closure, these are polled for a whole playthrough
    local n = 0
    for _, f in ipairs(c.flags) do if a.flag(s, f) then n = n + 1 end end
    return n, #c.flags
  end },
  { "anyFlag", function(c, s, a) return anyList(c.anyFlag, function(f) return a.flag(s, f) end) end },
  { "badge", function(c, s, a) return yes(a.badge(s, c.badge)) end },
  { "badges", function(c, s, a) return a.badges(s), c.badges end },
  { "owned", function(c, s, a) return a.owned(s), c.owned end },
  { "seen", function(c, s, a) return a.seen(s), c.seen end },
  { "has", function(c, s, a) return countList(c.has, function(id) return a.has(s, id) end) end },
  { "hasAny", function(c, s, a) return anyList(c.hasAny, function(id) return a.has(s, id) end) end },
  { "item", function(c, s, a) return yes(a.item(s, c.item)) end },
  { "items", function(c, s, a) return countList(c.items, function(id) return a.item(s, id) end) end },
  { "level", function(c, s, a) return a.level(s), c.level end },
  { "party", function(c, s, a) return a.party(s), c.party end },
  { "money", function(c, s, a) return a.money(s), c.money end },
  { "clears", function(c, s, a) return a.clears(s), c.clears end },
  { "value", function(c, s, a) return tonumber(a.value(s, c.value)) or 0, c.at or 1 end },
  { "all", function(c, s, a)
    if #c.all == 1 then return eval(c.all[1], s, a) end
    return countList(c.all, function(k) return Rules.done(k, s, a) end)
  end },
  { "any", function(c, s, a) return anyList(c.any, function(k) return Rules.done(k, s, a) end) end },
  { "test", function(c, s, a) return yes(c.test(s, a)) end },
}

eval = function(c, save, adapter)
  for _, k in ipairs(KINDS) do
    if c[k[1]] ~= nil then return k[2](c, save, adapter) end
  end
  error("achievement condition with no known key")
end

function Rules.kindOf(c)
  for _, k in ipairs(KINDS) do if c[k[1]] ~= nil then return k[1] end end
end

function Rules.done(c, save, adapter)
  local cur, want = eval(c, save, adapter)
  return (tonumber(cur) or 0) >= want
end

function Rules.progress(c, save, adapter)
  local cur, want = eval(c, save, adapter)
  return math.min(tonumber(cur) or 0, want), want
end

return Rules
