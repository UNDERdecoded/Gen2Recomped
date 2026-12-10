-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 129: MORE OF THE CARTRIDGE'S OWN LINES IN THE PORT'S SCREENS.
--
-- Same pattern as src/ui/Gen2RomLines128.lua: the port's screen keeps its
-- flow, the words come from the imported text and the slots are filled from
-- the screen's own state.  A line the cache does not have keeps the port's
-- English.
--
--   the item PC (players_pc.asm): How many do you want to withdraw /
--     deposit?, Withdrew / Deposited <n> <item>(S)., and the two no-room
--     lines -- _PlayersPC* on Gold / Silver / Crystal / Polished, _KrissPC*
--     on Prism
--   the battle: MagnitudeText (BattleCommand_GetMagnitude) and
--     PerishCountText (HandlePerishSong: printed every turn, 0 included,
--     before the faint)
--   the mart's sell offer: _MartSellPriceText is two pages ("I can pay
--     you / ¥n." para "Is that OK?") -- the list footer kept only the last
--     two lines; it now pages in the text box with the YES/NO on the last
--     page, like MartTextbox + YesNoBox
--
-- The text keys are the cartridges' own labels.  Nothing here holds
-- cartridge data.
local M = {}

local L128 = require("src.ui.Gen2RomLines128")

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

-- the first of `keys` that is a real line: one with a slot, a line break or
-- a page break (a label the extractor could not decode is a one-line
-- titleised placeholder like "Daycare Depositpokemontext.")
function M.text(game, keys)
  if not isGen2() then return nil end
  local T = game and game.data and game.data.text or {}
  for _, k in ipairs(keys) do
    local t = T[k]
    if type(t) == "string" and t ~= "" and (t:find("[{\n\f\v]")) then return t end
  end
  return nil
end

function M.line(game, keys, vals)
  return L128.fill(game, M.text(game, keys), vals)
end

local function qtyVals(t, qty)
  t.wItemQuantityChange = qty
  t.wItemQuantityChangeBuffer = qty
  t.count = qty
  return t
end

-- ------------------------------------------------------------- item PC
local PC = {
  withdrawAsk = { "_PlayersPCHowManyWithdrawText", "_KrissPCHowManyWithdrawText",
    "PlayerWithdrawItemMenu.PlayersPCHowManyWithdrawText" },
  depositAsk = { "_PlayersPCHowManyDepositText", "_KrissPCHowManyDepositText",
    "PlayerDepositItemMenu.PlayersPCHowManyDepositText" },
  withdrew = { "_PlayersPCWithdrewItemsText", "_KrissPCWithdrewItemsText",
    "PlayerWithdrawItemMenu.PlayersPCWithdrewItemsText" },
  deposited = { "_PlayersPCDepositItemsText", "_KrissPCDepositItemsText",
    "PlayerDepositItemMenu.PlayersPCDepositItemsText" },
  noRoomWithdraw = { "_PlayersPCNoRoomWithdrawText", "_KrissPCNoRoomWithdrawText",
    "PlayerWithdrawItemMenu.PlayersPCNoRoomWithdrawText" },
  noRoomDeposit = { "_PlayersPCNoRoomDepositText", "_KrissPCNoRoomDepositText",
    "PlayerDepositItemMenu.PlayersPCNoRoomDepositText" },
}
M.PC_KEYS = PC

-- role: one of the PC keys above; nil when this cartridge has no such line
function M.pc(game, role, itemName, qty)
  local keys = PC[role]
  if not keys then return nil end
  return M.line(game, keys, qtyVals({ wStringBuffer2 = itemName }, qty or 1))
end

-- --------------------------------------------------------------- battle
local function battleName(b)
  if not b then return "" end
  return b.isPlayer and tostring(b.name) or ("Enemy " .. tostring(b.name))
end

-- the number slot of a battle line ({RAM:wd265} / {RAM:wTempPP} /
-- {NUM:wTempPP}: whichever the cartridge printed it from)
local function fillCount(game, text, b, n)
  if type(text) ~= "string" then return nil end
  if text:find("{USER}", 1, true) then
    text = text:gsub("{USER}", function() return battleName(b) end)
  elseif b then
    -- the loader drops <USER> (Data.lua keeps only the runtime tokens), and
    -- in PerishCountText it is the line's first token: put the name back
    text = battleName(b) .. text
  end
  local slot = text:match("{%u+:([%w_]+)}")
  if not slot then return nil end
  return L128.fill(game, text, { [slot] = n })
end

function M.magnitude(battle, magnitude)
  local game = { data = battle and battle.data }
  return fillCount(game, M.text(game, { "MagnitudeText" }), nil, magnitude)
end

function M.perishCount(battle, b, count)
  local game = { data = battle and battle.data }
  return fillCount(game, M.text(game, { "PerishCountText" }), b, count)
end

-- BattleCommand_PerishSong: `ld a, 4` into both counts; HandlePerishSong
-- decrements before it prints, so the lines run 3, 2, 1, 0 and the faint
-- follows the 0 (Gen 2 only; nil keeps the caller's count)
function M.perishStart(battle)
  if not isGen2() then return nil end
  return 4
end

-- the move's own line (StartPerishText)
function M.startPerish(battle)
  local game = { data = battle and battle.data }
  local T = isGen2() and game.data and game.data.text or {}
  -- (Polished names it StartPerishSongText)
  for _, k in ipairs({ "StartPerishText", "StartPerishSongText" }) do
    local t = T[k]
    if type(t) == "string" and t:find("\n", 1, true) then return t end
  end
  return nil
end

-- ----------------------------------------------------------- mart sell
-- the sell offer with its YES/NO: a one-page line stays the list's footer
-- with a ChoiceBox over it (as before); a line with a page break pages in a
-- text box and asks on its last page.  Returns true when it took over.
function M.askPaged(game, list, text, onChoose)
  if type(text) ~= "string" or not text:find("\f", 1, true) then return false end
  local TextBox = require("src.render.TextBox")
  if list then list.footer = nil end
  game.stack:push(TextBox.new(game, text, nil, { choice = onChoose }))
  return true
end

function M.martSell(game, cost, itemName, qty)
  return L128.martSell(game, cost, itemName, qty)
end

return M
