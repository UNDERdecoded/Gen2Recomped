-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 147: THE SHIFT OFFER'S OWN WORDS.
--
-- OfferSwitch prints BattleText_EnemyIsAboutToUseWillPlayerChangeMon (Prism:
-- ...ChangePkmn, Polished: ...SwitchPkmn -- "Will you switch your Pokemon?")
-- before its YES/NO.  The battle printed pokered's "<trainer> is about to use
-- <mon>!" / "Will <PLAYER> change POKeMON?" on every Gen 2 cartridge.  The
-- line is the imported text: its first page (the trainer, then the mon, in
-- the order the cartridge's placeholders come) is said, the second asked.
-- Nothing here holds cartridge data.
local M = {}

local function find(data)
  local t = data and data.text
  if type(t) ~= "table" then return nil end
  local keys = {}
  for k, v in pairs(t) do
    if type(k) == "string" and type(v) == "string" and k:find("^BattleText_EnemyIsAboutToUseWillPlayer") then keys[#keys + 1] = k end
  end
  table.sort(keys)
  return keys[1] and t[keys[1]] or nil
end

-- the two pages, or nil (not Gen 2, or the line was not imported)
function M.lines(battle, nick)
  local game = battle and battle.game
  if not require("src.ui.Gen2YesNo147").tables(game) then return nil end
  -- round 148: Polished's plural classes ask "are about to use"
  local ok148, plural148 = pcall(require("src.battle.Gen2Enemy148").aboutText, battle)
  local text = (ok148 and plural148) or find(battle.data)
  if not text then return nil end
  local p1, p2 = text:match("^(.-)\f(.*)$")
  if not (p1 and p2) then return nil end
  -- the last fill is the mon (wEnemyMonNickname / Prism's string buffer /
  -- Polished's), any before it the trainer.  The page opens with the
  -- trainer's name -- <ENEMY> ($3F, PlaceEnemysName) on Crystal, {ENEMY} on
  -- Polished -- which Data's text clean-up drops at load (a control char,
  -- not a fill), so when only the mon's fill is left the name goes back on
  -- its own line in front.
  local label = tostring(battle:trainerLabel_() or "")
  local n = 0
  for tok in p1:gmatch("%b{}") do if tok ~= "{PLAYER}" and tok ~= "{RIVAL}" then n = n + 1 end end
  if n == 0 then return nil end
  local i = 0
  p1 = p1:gsub("%b{}", function(tok)
    if tok == "{PLAYER}" or tok == "{RIVAL}" then return tok end
    i = i + 1
    return i == n and tostring(nick) or label
  end)
  if n == 1 and label ~= "" and p1:sub(1, #label) ~= label then p1 = label .. "\n" .. p1 end
  local name = tostring(game.save and game.save.player and game.save.player.name or "")
  p1 = p1:gsub("{PLAYER}", function() return name end)
  p2 = p2:gsub("{PLAYER}", function() return name end)
  if p1:find("{", 1, true) or p2:find("{", 1, true) then return nil end
  return p1, p2
end

return M
