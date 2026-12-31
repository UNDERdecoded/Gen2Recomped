-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the Gen 1-5 engine (src/core/Game.lua) as a source (ach1).
--
-- installGame(game)  one line in Game:load. Listens on the event bus only for
--                    what the running game's list asks for.
-- adapter            how the shared conditions read a Game Boy / GBA / DS save
-- optionRows(game)   ACHIEVEMENTS (the switch) + ACHIEVEMENT LIST, used by
--                    every generation's OPTIONS
--
-- A new game of these generations needs a list file only; the adapter already
-- knows flags, badges, the dex, items, levels, money and the Hall of Fame.
-- Anything special: { value = "name" } reads save[name], or { test = fn }.

local A = require("src.achievements.Achievements")
local Lists = require("src.achievements.Lists")
local Strings = require("src.core.Strings")

local M = { OWNER = "achievements" }

local function count(t)
  local n = 0
  for _, v in pairs(type(t) == "table" and t or {}) do if v then n = n + 1 end end
  return n
end

local running -- the game object -- ach2: moved up, the badge set comes from its data

-- numbers a list can ask for by name that are not simply save[name] -- ach2
M.VALUES = {
  unown = function(s) return count(s.pokedex and s.pokedex.unownDex) end,
  -- Black / White: the two endings (Gen4Commands.g4_bw_game_clear; flag 0x960 is the script's own post-game gate) -- ach2b
  unovaEnding = function(s) return (s.gen5GameClear or s.flags and s.flags.FLAG_G4_0960) and 1 or 0 end, -- ach2b
  unovaLeague = function(s) return s.gen5ChampionClear and 1 or 0 end, -- ach2b
  unovaCynthia = function(s) return s.gen4TrainerFlags and s.gen4TrainerFlags[567] and 1 or 0 end, -- ach2b
  unovaMusicals = function(s) return s.gen5Musical and s.gen5Musical.played or 0 end, -- ach2b
  unovaSubway = function(s) -- ach2b: the longest streak on any line
    local top = 0
    for _, v in pairs(s.gen5Subway and s.gen5Subway.best or {}) do top = math.max(top, tonumber(v) or 0) end
    return top
  end,
}

local function id(save)
  local p = type(save) == "table" and save.player
  if type(p) ~= "table" then return nil end
  return tostring(save.version) .. "|" .. tostring(p.id) .. "|" .. tostring(p.name)
end

M.adapter = {
  saveKey = id,
  saveName = function(s) -- achsave1: what the launcher calls this playthrough
    local slot = require("src.core.SaveData").activeSlot(s.version)
    return slot and (slot:gsub("^slot(%d+)$", "Slot %1")) or nil
  end,
  flag = function(s, name) return s.flags ~= nil and s.flags[name] == true end,
  badge = function(s, b) return require("src.inventory.Badges").has(s, { id = b }) end,
  badges = function(s) return require("src.inventory.Badges").count(running and running.data, s, s.version) or 0 end, -- ach2: Gen 3-5 sets are in the data
  owned = function(s) return count(s.pokedex and s.pokedex.owned) end,
  seen = function(s) return count(s.pokedex and s.pokedex.seen) end,
  has = function(s, sp) return s.pokedex ~= nil and s.pokedex.owned ~= nil and s.pokedex.owned[sp] and true or false end,
  item = function(s, it)
    return ((s.inventory and tonumber(s.inventory[it])) or 0) > 0 or ((s.pcItems and tonumber(s.pcItems[it])) or 0) > 0
  end,
  level = function(s)
    local top = 0
    for _, m in ipairs(s.party or {}) do if not m.isEgg then top = math.max(top, tonumber(m.level) or 0) end end
    return top
  end,
  party = function(s) return #(s.party or {}) end,
  money = function(s) return tonumber(s.money) or 0 end,
  clears = function(s) return type(s.hallOfFame) == "table" and #s.hallOfFame or tonumber(s.hallOfFame) or 0 end, -- ach2: Gen 3 keeps a count
  value = function(s, name) -- ach2
    local fn = M.VALUES[name]
    if fn then return fn(s) end
    return s[name]
  end,
  volume = function(s)
    local v = s and s.options and tonumber(s.options.sfxVol)
    return v and v / 7 or 1
  end,
}

local function pretty(mapId)
  local t = tostring(mapId):gsub("_", " "):lower()
  return (t:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

local function begin(game)
  return A.begin(game.save.version or require("src.core.GameVersion").get(),
    { save = function() return game.save end, adapter = M.adapter })
end

local function subscribe(game)
  local events = require("src.mods.Runtime").events
  if not (events and events.on) then return end
  if events.removeOwner then events:removeOwner(M.OWNER) end
  local S = A.session()
  if not S then return end
  local function on(name, fn) events:on(name, function(p) pcall(fn, p) end, 0, M.OWNER) end
  on("save.loaded", function() A.saveLoaded() end)
  on("save.created", function() A.saveLoaded(true) end)
  on("map.entered", function(p)
    if not S.active then A.saveLoaded() end -- a scripted start that skipped the title screen
    local n = M.adapter.badges(game.save)
    A.presence(pretty(p and p.mapId or "") .. (n > 0 and (n == 1 and " - 1 badge" or (" - %d badges"):format(n)) or ""))
  end)
  for name in pairs(S.on) do on(name, function(p) A.event(name, p) end) end
end

function M.installGame(game)
  running = game
  if begin(game) then subscribe(game) end
end

-- the switch, from an OPTIONS screen
function M.setEnabled(game, on)
  A.setEnabled(on, game.save.options)
  if not on then A.leave()
  elseif not A.session() and begin(game) then subscribe(game); A.saveLoaded() end
end

-- achsave1: the playthroughs in this game's save slots: { [record key] = the player's name } (read from the saves when asked)
function M.slotNames(version)
  local out, SD = {}, require("src.core.SaveData")
  local ok, rows = pcall(SD.listSlots, version)
  for _, r in ipairs(ok and type(rows) == "table" and rows or {}) do
    local okS, s = pcall(SD.readSlot, version, r.id)
    if okS and type(s) == "table" and type(s.player) == "table" then
      s.version = s.version or version
      out[A.hash(id(s))] = tostring(s.player.name or "")
    end
  end
  return out
end

-- a save table changed outside the game (editor, imported .sav): casual from now on
function M.markSave(game, save, reason)
  return A.markSave(game, id(save), reason)
end

-- opened from a menu: a silent state sits on the game's stack meanwhile, so the
-- menu below takes no input and nothing else changes
function M.openList(game)
  local blocker = { screenId = "AchievementList" }
  function blocker:update() end
  function blocker:draw() end
  if not require("src.achievements.Overlay").openList(function()
    if game.stack:top() == blocker then game.stack:pop() end
  end) then return false end
  game.stack:push(blocker)
  return true
end

function M.optionRows(game)
  local v = game and game.save and game.save.version
  if not (v and Lists.FILES[v]) then return {} end
  return {
    { id = "achievements", label = Strings("ACHIEVEMENTS"),
      value = function() return A.enabled() and Strings("ON") or Strings("OFF") end,
      step = function(g) M.setEnabled(g, not A.enabled()); return true end },
    { id = "achievementList", label = Strings("ACHIEVEMENT LIST"),
      value = function()
        local S = A.session()
        if not (S and A.enabled()) then return "-" end
        return A.count()
      end,
      step = function() return false end,
      activate = function(g) pcall(M.openList, g) end },
  }
end

return M
