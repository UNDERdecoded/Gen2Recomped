-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: which game has which list (ach1).
--
-- A list file returns function(game) -> { name = "...", achievements = { ... } }.
-- Each entry:
--   id      a number, stable for ever within the game (RecompLauncher's key)
--   key     a short name, stable for ever (our store's key and the event name)
--   title, desc, icon ("trophy:gold"), points 5 | 10 | 25 | 50
--   type    "progression" | "win" | "missable" | nil
--   bonus   true = not needed for Mastered (trades, events, long grinds)
--   secret  true = shown as ??? until earned
--   when    a state condition (src/achievements/Rules.lua), or
--   on      { event = "...", where = function(payload, save, adapter) end, count = n }
-- To add a game: write its file, add one line to FILES, run
-- tools/achievements/export.lua.

local Lists = {}

-- the release's id on RecompLauncher; a game there is "<this>--<game>"
Lists.RECOMP_ID = "gen2recomped"

Lists.FILES = {
  cplus = "src.achievements.lists.cplus", -- ach3: Heart of Orre
  colosseum = "src.achievements.lists.colosseum", -- ach3
  xd = "src.achievements.lists.xd", -- ach4
  alttp = "src.achievements.lists.alttp", -- ach4
  minishcap = "src.achievements.lists.minishcap", -- ach4
  red = "src.achievements.lists.gen1",
  blue = "src.achievements.lists.gen1",
  yellow = "src.achievements.lists.gen1",
  gold = "src.achievements.lists.gen2", -- ach2
  silver = "src.achievements.lists.gen2", -- ach2
  crystal = "src.achievements.lists.gen2", -- ach2
  firered = "src.achievements.lists.frlg", -- ach2
  emerald = "src.achievements.lists.emerald", -- ach2
  platinum = "src.achievements.lists.platinum", -- ach2
  heartgold = "src.achievements.lists.hgss", -- ach2
  soulsilver = "src.achievements.lists.hgss", -- ach2
  black = "src.achievements.lists.bw", -- ach2b
  white = "src.achievements.lists.bw", -- ach2b
  renegadeplatinum = "src.achievements.lists.renegade", -- ach2b
  polishedcrystal = "src.achievements.lists.polished", -- ach2b
  prism = "src.achievements.lists.prism", -- ach2b
  adventure_red = "src.achievements.lists.adventurered", -- ach5
}

-- the order of the launcher's page
Lists.ORDER = { "red", "blue", "yellow", "gold", "silver", "crystal", "firered", "emerald",
  "platinum", "heartgold", "soulsilver", -- ach2
  "black", "white", "renegadeplatinum", "polishedcrystal", "prism", "adventure_red" } -- ach2b -- ach5
for _, g in ipairs({ "colosseum", "cplus", "xd", "alttp", "minishcap" }) do Lists.ORDER[#Lists.ORDER + 1] = g end -- ach3 -- ach4: xd

Lists.POINTS = { [5] = true, [10] = true, [25] = true, [50] = true }
Lists.TYPES = { progression = true, win = true, missable = true }

-- coordfix hooid: a game whose public name is not our short one. PERMANENT once
-- uploaded (the user's choice, 2026-12-29); the progress files keep the short name.
Lists.PUBLIC = { cplus = "heartoforre", adventure_red = "adventurered" } -- ach5: ids there are a-z0-9 only
function Lists.fullId(game) return Lists.RECOMP_ID .. "--" .. (Lists.PUBLIC[game] or game) end

local cache = {}
function Lists.get(game)
  local file = Lists.FILES[game]
  if not file then return nil end
  if cache[game] then return cache[game] end
  local list = require(file)(game)
  list.game = game
  list.byKey = {}
  for _, e in ipairs(list.achievements) do list.byKey[e.key] = e end
  cache[game] = list
  return list
end

-- every mistake a list can have, as text ({} = good)
function Lists.check(game)
  local list, bad = Lists.get(game), {}
  local function no(e, why) bad[#bad + 1] = ("%s #%s %s: %s"):format(game, tostring(e.id), tostring(e.key), why) end
  local ids, keys, titles, wins = {}, {}, {}, 0
  local Icons, Rules = require("src.achievements.Icons"), require("src.achievements.Rules")
  for _, e in ipairs(list.achievements) do
    if type(e.id) ~= "number" or ids[e.id] then no(e, "id missing or used twice") end
    if type(e.key) ~= "string" or not e.key:match("^[a-z][a-z0-9_]*$") or keys[e.key] then no(e, "key bad or used twice") end
    if type(e.title) ~= "string" or titles[e.title] or #e.title > 40 then no(e, "title bad or used twice") end
    if type(e.desc) ~= "string" or #e.desc > 120 then no(e, "description missing or too long") end
    if not Lists.POINTS[e.points] then no(e, "points must be 5, 10, 25 or 50") end
    if e.type and not Lists.TYPES[e.type] then no(e, "unknown type") end
    if not Icons.valid(e.icon) then no(e, "unknown icon") end
    if (e.when ~= nil) == (e.on ~= nil) then no(e, "needs either when or on") end
    if e.when and not Rules.kindOf(e.when) then no(e, "unknown condition") end
    if e.type == "win" then wins = wins + 1 end
    ids[e.id or 0], keys[e.key or ""], titles[e.title or ""] = true, true, true
  end
  if wins == 0 then bad[#bad + 1] = game .. ": no achievement of type win" end
  return bad
end

-- the file RecompLauncher takes
function Lists.export(game)
  local rows = {}
  for _, e in ipairs(Lists.get(game).achievements) do
    rows[#rows + 1] = { id = e.id, title = e.title, description = e.desc, points = e.points,
      type = e.type, event = e.key, bonus = e.bonus or nil, icon = e.icon }
  end
  return { format = 1, game = Lists.fullId(game), source = "events", achievements = rows }
end

return Lists
