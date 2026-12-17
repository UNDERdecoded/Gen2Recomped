-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 154: PRISM'S OTHER ITEM ROW.
--
-- While the status bit GetMonSubmenuItems tests is set (field.gen2RomTables.
-- prismAltItem154: EngineFlags' row for it, the flag Prism's scripts set
-- when they swap in another character), the party menu's ITEM row runs
-- SwapTossPartyMonItem instead of the PACK's GIVE / TAKE:
--   Swap  pick another party mon; the two trade held items
--         (SFX_SWITCH_POKEMON twice -- WaitPlaySFX $20, the port's "Swap")
--   Toss  nothing held -> the first line; else the question, YES -> the
--         item is gone and the last line
-- in the box and words of its MenuHeader.  The row keeps the ITEM label
-- (MonMenuOptionStrings' eighth string is the same word as the third).
-- Nothing in this file holds cartridge data.
local M = {}

local function alt(game)
  local f = game and game.data and game.data.field
  local R = f and f.gen2RomTables
  local A = R and R.prismAltItem154
  return type(A) == "table" and A or nil
end

local function at(T, k)
  if type(T) ~= "table" then return nil end
  local v = T[k]
  if v == nil then v = T[tostring(k)] end
  return v
end

function M.active(game)
  local A = alt(game)
  if not (A and tonumber(A.flag)) then return false end
  local key = require("src.script.Gen2Flags").engineFlag(tonumber(A.flag))
  local flags = game.save and game.save.flags or {}
  return flags[key] == true
end

local function say(game, s, done)
  if s then game.stack:push(require("src.render.TextBox").new(game, s, done)) elseif done then done() end
end

function M.open(game, mon, partyMenu)
  local A = alt(game)
  local Menu = require("src.ui.Menu")
  local labels = at(A, "labels") or {}
  local texts = at(A, "texts") or {}
  local B = at(A, "box") or { 12, 12, 19, 17 }
  local function itemName(id)
    local d = game.data.items and game.data.items[id]
    return d and d.name or tostring(id)
  end
  local function close() if partyMenu then partyMenu.submenu = nil end end
  local function swap()
    require("src.ui.Screens").push(game, "PartyMenu", {
      pickOnly = true,
      onCancel = close,
      onSwitch = function(other)
        if other ~= mon then
          mon.item, other.item = other.item, mon.item
          pcall(require("src.core.Sound").play, game.data, "Swap")
          pcall(require("src.core.Sound").play, game.data, "Swap")
        end
        close()
      end,
    })
  end
  local function toss()
    if not mon.item then say(game, at(texts, 1), close) return end
    local name = itemName(mon.item)
    local q = at(texts, 2)
    q = q and q:gsub("{RAM:[%w_]+}", name)
    game.stack:push(require("src.render.TextBox").new(game, q or name, nil, { choice = function(yes)
      if not yes then close() return end
      mon.item = nil
      local d = at(texts, 3)
      say(game, d and d:gsub("{RAM:[%w_]+}", name) or nil, close)
    end }))
  end
  local l, t, r, b = at(B, 1), at(B, 2), at(B, 3), at(B, 4)
  game.stack:push(Menu.new(game, {
    { label = at(labels, 1) or "SWAP", onSelect = swap },
    { label = at(labels, 2) or "TOSS", onSelect = toss },
  }, { tx = l, ty = t, tw = r - l + 1, th = b - t + 1, noGrow152 = true, onCancel = close }))
end

-- after Gen2MoveScreen153.rows: the ITEM row runs SwapTossPartyMonItem
function M.rows(game, items, mon, partyMenu)
  if not (M.active(game) and mon) then return end
  if require("src.pokemon.Party").isEgg(mon) then return end
  for _, it in ipairs(items) do
    if it.action == "item" then
      it.action = nil
      it.onSelect = function() M.open(game, mon, partyMenu) end
    end
  end
end

return M
