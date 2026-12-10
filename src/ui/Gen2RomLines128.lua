-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 128: THE CARTRIDGE'S OWN NUMBER LINES IN THE PORT'S SCREENS.
--
-- The battle's level-up line, the mart's price lines and the bag's toss
-- lines are drawn by the port's own screens, which wrote their own English
-- ("%s grew\nto level %d!").  Every Gen 2 cartridge has these lines in its
-- text, with the numbers as text_decimal / text_bcd slots
-- ({RAM:wCurPartyLevel} on Gold / Crystal / Prism, {NUM:...} on Polished)
-- and Polished's <PLURAL>.  For a Gen 2 game the imported line is used,
-- filled from the screen's own state; a line that is missing, still a
-- placeholder, or has a slot nothing here fills keeps the port's string.
--
-- The text keys are the cartridges' own labels (the line the routine prints:
-- GrewToLevelText's _GrewToLevelText, StandardMart's _MartFinalPriceText,
-- TossItem's _AskQuantityThrowAwayText / _ThrewAwayText, and the same lines
-- under Polished's / Prism's names).  Nothing here holds cartridge data.
local M = {}

local KEEP = { wPlayerName = true, wRivalName = true }

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

local function pluralRules(game)
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables
  return t and t.plural127 or nil
end

-- `text` with its {RAM:x} / {NUM:x} slots from vals[x] and its {PLURAL}s
-- against vals[<the rules' count symbol>] (or vals.count); nil when a slot
-- stays unfilled
function M.fill(game, text, vals)
  if type(text) ~= "string" then return nil end
  vals = vals or {}
  local missing = false
  text = text:gsub("{(%u+):([%w_]+)}", function(kind, name)
    if kind ~= "RAM" and kind ~= "NUM" then return nil end
    local v = vals[name]
    if v ~= nil then return tostring(v) end
    if KEEP[name] then return nil end
    missing = true
    return nil
  end)
  if missing then return nil end
  if text:find("{PLURAL}", 1, true) then
    local P = pluralRules(game)
    local count = P and vals[P.source]
    if count == nil then count = vals.count end
    if not (P and count ~= nil) then return nil end
    local F = require("src.script.Gen2NumFill127")
    for _ = 1, 16 do
      local i = text:find("{PLURAL}", 1, true)
      if not i then break end
      text = F.plural(P.rules, text:sub(1, i - 1), count) .. text:sub(i + #"{PLURAL}")
    end
  end
  return text
end

-- the first of `keys` this cartridge has as a real line (one with a slot:
-- a key the extractor could not decode is a titleised placeholder)
function M.text(game, keys)
  if not isGen2() then return nil end
  local T = game and game.data and game.data.text or {}
  for _, k in ipairs(keys) do
    local t = T[k]
    if type(t) == "string" and t:find("{", 1, true) then return t end
  end
  -- r129: lines the importer found through the code rather than a label
  -- (Prism's mart: src/import/Gen2PrismMart129.lua)
  local f = game and game.data and game.data.field
  local m129 = f and f.gen2RomTables and f.gen2RomTables.mart129
  for _, k in ipairs(m129 and keys or {}) do
    local t = m129[k]
    if type(t) == "string" and t:find("{", 1, true) then
      return (t:gsub("{BYTE:%x%x?}", ""))
    end
  end
  return nil
end

function M.line(game, keys, vals)
  return M.fill(game, M.text(game, keys), vals)
end

local function qtyVals(t, qty)
  t.wItemQuantityChange = qty
  t.wItemQuantityChangeBuffer = qty
  t.count = qty
  return t
end

-- BattleCommand / experience: GrewToLevelText
function M.grewToLevel(game, name, level)
  return M.line(game, { "_GrewToLevelText", "BattleText_StringBuffer1GrewToLevel", "Text_GrewToLevel" },
    { wStringBuffer1 = name, wCurPartyLevel = level })
end

-- StandardMart: the total for `qty` of an item
function M.martFinal(game, itemName, qty, cost)
  return M.line(game, { "_MartFinalPriceText" },
    qtyVals({ wStringBuffer2 = itemName, hMoneyTemp = cost }, qty))
end

-- SellMenu: the offer
function M.martSell(game, cost, itemName, qty)
  return M.line(game, { "_MartSellPriceText" },
    qtyVals({ hMoneyTemp = cost, wStringBuffer2 = itemName }, qty or 1))
end

-- TossItem: the confirmation, and the line after
function M.tossAsk(game, itemName, qty)
  return M.line(game, { "_AskQuantityThrowAwayText", "Text_ConfirmThrowAway", "_ItemsThrowAwayText" },
    qtyVals({ wStringBuffer2 = itemName }, qty))
end

function M.threwAway(game, itemName, qty)
  return M.line(game, { "_ThrewAwayText", "Text_ThrewAway", "ThrewAwayText" },
    qtyVals({ wStringBuffer2 = itemName }, qty))
end

-- a YES/NO over `text` (the menu rides the box, as the cartridge's does), or
-- the bare menu when there is no line
function M.choice(game, text, onChoose)
  if type(text) == "string" then
    local TextBox = require("src.render.TextBox")
    game.stack:push(TextBox.new(game, text, nil, { choice = onChoose }))
  else
    local ChoiceBox = require("src.ui.ChoiceBox")
    game.stack:push(ChoiceBox.new(game, onChoose))
  end
end

return M
