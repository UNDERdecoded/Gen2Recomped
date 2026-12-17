-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 9: COLOSSEUM+ MOVES IN BATTLE (COLOSSEUM_PLUS.md 16.6 / G5: ROCK CLIMB and DEFOG).
--
-- The disc's Gen 3 move table has no ROCK CLIMB or DEFOG. In a + run (only: PlusBoot ticks this) their rows
-- are put INTO THE IN-MEMORY battle data of the field (BattleApp.data(f).battle.moves[0x200 + n]) as copies of
-- the disc move each borrows (`anim`: its row - so its battle sequence, sound and motion are the disc's, by
-- reference) with the + values on top (type, power, accuracy, PP, effect, chance); the name goes into the
-- in-memory common text under a + key. Nothing is written to the cache or the save; a vanilla run never loads
-- this. A POKeMON's move list holds the number (HmCore.moveId("plus:rock_climb") = 0x200).
-- DEFOG's extra (it clears the target side's screens / Spikes / Safeguard / Mist) needs the battle rules'
-- field state, which the port's rules do not model yet: its row lowers evasion (effect 24) for now.
-- Link battles: a + move is sent as its stand-in (ROCK CLIMB -> STRENGTH 70, DEFOG -> WHIRLWIND 18) unless the
-- peer says `plusMoves` (16.6; the online layer reads M.STANDIN).

local M = {}
M.BASE = 0x200
M.NUM = { rock_climb = 0x200, defog = 0x201 }     -- the built moves (data/moves/plus_moves.lua is the source)
M.STANDIN = { [0x200] = 70, [0x201] = 18 }
M.stats = { installs = 0, rows = 0 }

-- "plus:<id>" | "<id>" -> its number (nil when unknown)
function M.idOf(move)
  if type(move) == "number" then return move end
  if type(move) ~= "string" then return nil end
  local id = move:match("^plus:([%w_]+)$") or move
  return M.NUM[id]
end

function M.isPlus(num) return type(num) == "number" and num >= M.BASE and num < M.BASE + 0x100 end

-- a row for the battle rules: the borrowed disc row (copied) with the + values on top (pure: tests)
function M.row(def, base, nameKey)
  local r = {}
  for k, v in pairs(base or {}) do r[k] = v end
  r.type, r.power, r.acc, r.pp = def.type, def.power, def.acc, def.pp
  r.effect, r.chance = def.effect, def.chance or 0
  r.name = nameKey
  r.plus = def.id
  r.borrowed = def.anim
  if def.contact ~= nil then r.contact = def.contact end
  return r
end

-- put the + move rows into the field's battle data (once per data table)
function M.install(f, content)
  local list = content and content.moves or {}
  if #list == 0 then return false end
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local d = okB and BA.data(f)
  if not (d and d.battle and d.battle.moves) then return false end
  if d.battle.moves._plusMoves then return true end
  for _, def in ipairs(list) do
    if def.num then
      M.NUM[def.id] = def.num
      local key = "plus:move:" .. def.id
      d.battle.moves[def.num] = M.row(def, d.battle.moves[def.anim], key)
      if d.common then d.common[key] = def.name end
      M.stats.rows = M.stats.rows + 1
    end
  end
  d.battle.moves._plusMoves = true
  M.stats.installs = M.stats.installs + 1
  pcall(function() require("src.core.Logger").info("colosseum+ moves: %d + move rows in the battle data", #list) end)
  return true
end

return M
