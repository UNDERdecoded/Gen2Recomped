-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 148: <ENEMY> IS THE CLASS AND THE NAME.
--
-- PlaceEnemysName prints wOTClassName, a space and the trainer's own name --
-- "FISHER STEPHEN" -- except for the rival classes its `cp` list names
-- (wRivalName alone).  The port printed the bare name ("STEPHEN sent out")
-- and Gen 1's wording for the lines around it ("STEPHEN wants to fight!",
-- "CEDRIC defeated STEPHEN!", "STEPHEN with-drew").  The rules and the lines
-- come from the ROM (field.gen2RomTables.enemy148, src/import/
-- Gen2Parity148.lua): the rival class list, Polished's <CONT> between class
-- and name for its EnemyLinebreakTable texts, Polished's plural classes
-- ("Twins want to battle!"), and each line with {ENEMY} kept.  A cartridge
-- whose cache lacks the table keeps the port's lines.
-- Nothing here holds cartridge data.
local M = {}

local function gen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

function M.tables(battle)
  local data = battle and battle.data
  local f = type(data) == "table" and data.field
  local T = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.enemy148 or nil
  return type(T) == "table" and type(T.texts) == "table" and T or nil
end

local function has(list, v)
  for _, w in ipairs(list or {}) do if w == v then return true end end
  return false
end

-- the class row the battle was built from (wTrainerClass)
local function classRow(battle)
  local data = battle.data
  local row = battle.oppClass and data and data.trainers and data.trainers[battle.oppClass]
  return type(row) == "table" and row or nil
end

-- a trainer battle on a Gen 2 cartridge whose table is imported
local function active(battle)
  if type(battle) ~= "table" or battle.kind ~= "trainer" then return nil end
  if battle.link or battle.linkBattle or battle.online then return nil end
  if not gen2() then return nil end
  local T = M.tables(battle)
  if not T then return nil end
  local row = classRow(battle)
  if not row then return nil end
  return T, row
end

local function ulen(s)
  local n = 0
  for _ in tostring(s):gmatch("[^\128-\191]") do n = n + 1 end
  return n
end

function M.plural(battle)
  local T, row = active(battle)
  return T and row and has(T.plural, tonumber(row.index)) or false
end

-- <ENEMY> as PlaceEnemysName spells it; `label` is the ROM text being
-- printed (Polished breaks the line for its EnemyLinebreakTable texts)
function M.label(battle, label)
  local T, row = active(battle)
  if not T then return nil end
  local name = tostring(battle.trainer and battle.trainer.name or "")
  if has(T.rivals, tonumber(row.index)) then
    local rival = battle.game and battle.game.save and battle.game.save.player and battle.game.save.player.rival
    return tostring(rival or name)
  end
  local class = tostring(row.name or ""):gsub("{[^}]*}", "")
  if class == "" then return name end
  local sep = T.sep or " "
  local lb = T.linebreak
  if label and T.wrapSep and type(lb) == "table" and has(lb.labels, label)
     and ulen(class) + 1 + ulen(name) + 1 >= (tonumber(lb.count) or 999) then
    sep = T.wrapSep
  end
  return class .. sep .. name
end

-- the ROM line `key` with {ENEMY} and the buffers (in order) filled
local function fill(battle, T, key, fills)
  local text = T.texts[key]
  if type(text) ~= "string" then return nil end
  local label = M.label(battle, T.texts[key .. "Label"])
  if not label then return nil end
  local i = 0
  local bad = false
  local out = text:gsub("%b{}", function(tok)
    if tok == "{ENEMY}" then return label end
    if tok == "{PLAYER}" then
      return tostring(battle.game and battle.game.save and battle.game.save.player and battle.game.save.player.name or "")
    end
    i = i + 1
    if fills[i] == nil then bad = true return tok end
    return tostring(fills[i])
  end)
  if bad then return nil end
  -- a ROM paragraph inside a battle line reads as a scroll
  return (out:gsub("\012", "\v"))
end

local function isXItem(battle, itemName)
  for _, it in pairs(battle.data and battle.data.items or {}) do
    if type(it) == "table" and it.name == itemName then
      local k = tostring(it.key or it.id or ""):upper()
      return k:find("^X_") ~= nil or k:find("GUARD_SPEC") ~= nil or k:find("DIRE_HIT") ~= nil
    end
  end
  return false
end

-- the cartridge's line for a port line, or the line unchanged
function M.translate(battle, text)
  if type(text) ~= "string" or text == "" then return text end
  local T = active(battle)
  if not T then return text end
  local bare = tostring(battle.trainer and battle.trainer.name or "")
  local label = M.label(battle) or bare
  local plural = M.plural(battle)
  local function pick(key) return (plural and T.texts[key .. "Plural"]) and key .. "Plural" or key end
  local who = text:match("^(.-) wants\nto fight!$")
  if who and (who == bare or who == label) then
    return fill(battle, T, pick("wants"), {}) or text
  end
  local a, mon = text:match("^(.-) sent\nout (.-)!$")
  if a and a == label then return fill(battle, T, "sentOut", { mon }) or text end
  a, mon = text:match("^(.-) with%-\ndrew (.-)!$")
  if a and a == label then return fill(battle, T, "withdrew", { mon }) or text end
  local p, b = text:match("^(.-) defeated\n(.-)!$")
  if p and b == label then return fill(battle, T, pick("defeated"), {}) or text end
  local u, item = text:match("^(.-)\nused (.-)!$")
  if u and (u == bare or u == label) then
    local enemy = battle.enemy and battle.enemy.name
    if T.texts.used and isXItem(battle, item) then return fill(battle, T, "used", { item }) or text end
    if enemy then return fill(battle, T, "usedOn", { item, tostring(enemy) }) or text end
  end
  return text
end

-- Polished: the shift offer of a plural class ("Twins are about to use")
function M.aboutText(battle)
  local T = active(battle)
  if T and M.plural(battle) and type(T.texts.aboutPlural) == "string" then return T.texts.aboutPlural end
  return nil
end

return M
