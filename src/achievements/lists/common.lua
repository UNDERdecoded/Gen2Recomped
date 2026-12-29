-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: what the lists of every generation share (ach2).
--
--   local b = Common.new()
--   b.story(id, key, title, desc, points, icon, when)        type progression
--   b.side(id, key, title, desc, points, icon, when, more)   more = { secret = true, bonus = true ... }
--   b.win(...)                                               type win
--   b.on(id, key, title, desc, points, icon, on, more)       an event trigger
--   b.raising(from)   ten entries every monster game can have, ids from..from+9
--   return b.list("Pokemon Gold")

local M = {}

local function link(b) return b ~= nil and b.kind == "link" end
local function maxHp(m) return tonumber(m.stats and m.stats.hp) or tonumber(m.maxHp) or 0 end

function M.won(p) return p.result == "win" and not p.skipped and not link(p.battle) end

-- won with one member standing, on a tenth of its HP or less
function M.byAThread(p, save)
  if not M.won(p) or not save then return false end
  local up
  for _, m in ipairs(save.party or {}) do
    if (tonumber(m.hp) or 0) > 0 and not m.isEgg then
      if up then return false end
      up = m
    end
  end
  return up ~= nil and maxHp(up) >= 20 and up.hp * 10 <= maxHp(up)
end

-- caught without having taken a scratch
function M.untouched(p)
  local m = p.mon
  return m ~= nil and maxHp(m) > 0 and m.hp == maxHp(m)
end

-- "SPECIES_%03d", 1, 4, 7 -> three names
function M.names(fmt, ...)
  local out = {}
  for i = 1, select("#", ...) do out[i] = fmt:format((select(i, ...))) end
  return out
end

function M.new()
  local out, b = {}, {}
  local function add(id, key, title, desc, points, icon, more)
    local e = { id = id, key = key, title = title, desc = desc, points = points, icon = icon }
    for k, v in pairs(more or {}) do e[k] = v end
    out[#out + 1] = e
    return e
  end
  function b.side(id, key, title, desc, points, icon, when, more) add(id, key, title, desc, points, icon, more).when = when end
  function b.story(id, key, title, desc, points, icon, when) add(id, key, title, desc, points, icon, { type = "progression", when = when }) end
  function b.win(id, key, title, desc, points, icon, when) add(id, key, title, desc, points, icon, { type = "win", when = when }) end
  function b.on(id, key, title, desc, points, icon, on, more) add(id, key, title, desc, points, icon, more).on = on end
  function b.raising(n, skip)
    skip = skip or {}
    local function some(k, fn) if not skip[k] then fn() end end
    some("evolve", function() b.on(n, "evolve", "Growing Up", "Watch one of your Pokemon evolve.", 5, "sparkles:pink", { event = "pokemon.evolved" }) end)
    some("full_party", function() b.side(n + 1, "full_party", "Room for Six", "Travel with a full party.", 5, "dice:blue", { party = 6 }) end)
    some("level_50", function() b.side(n + 2, "level_50", "Halfway There", "Raise a Pokemon to level 50.", 10, "steps:blue", { level = 50 }) end)
    some("level_100", function() b.side(n + 3, "level_100", "As Far as It Goes", "Raise a Pokemon to level 100.", 25, "steps:gold", { level = 100 }) end)
    some("untouched", function() b.on(n + 4, "untouched", "Clean Throw", "Catch a wild Pokemon that is still at full health.", 5, "target:red", { event = "pokemon.caught", where = M.untouched }) end)
    some("thread", function() b.on(n + 5, "thread", "By a Thread", "Win with one Pokemon standing on a tenth of its HP or less.", 10, "timer:red", { event = "battle.ended", where = M.byAThread }) end)
    some("wins_100", function() b.on(n + 6, "wins_100", "Seasoned", "Win 100 battles.", 10, "swords:gray", { event = "battle.ended", count = 100, where = M.won }) end)
    some("hatch", function() b.on(n + 7, "hatch", "Worth the Walk", "Hatch a Pokemon Egg.", 5, "heart:green", { event = "pokemon.egg_hatched" }) end)
    some("rich", function() b.side(n + 8, "rich", "Deep Pockets", "Carry 100,000 in cash.", 10, "gem:green", { money = 100000 }) end)
    some("clears_3", function() b.side(n + 9, "clears_3", "Old Champion", "Enter the Hall of Fame three times.", 25, "castle:purple", { clears = 3 }) end)
  end
  function b.list(name) return { name = name, achievements = out } end
  return b
end

return M
