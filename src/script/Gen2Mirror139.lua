-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 139: `startmirrorbattle` (Script_startmirrorbattle, 25:612D).
--
-- The command had no lowering, so a mirror battle never started.  The
-- cartridge copies the player's party block over the enemy's (wPartyCount ->
-- wOTPartyCount, the whole $1AC bytes), HealOTParty, sets bit 1 of
-- wInBattleTowerBattle for the battle (restoring the byte after) and runs
-- Script_startbattle with the trainer `loadtrainer` set up.  Bit 1 is not in
-- DoBadgeTypeBoosts' mask (prism138.tower.mask), so the player's badge type
-- boosts stay on -- the battle carries `prismMirror139` and NOT battleTower.
-- The order is the ROM's code; nothing in this file holds cartridge data.
local M = {}

local function deepcopy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local o = {}
  seen[v] = o
  for k, x in pairs(v) do o[deepcopy(k, seen)] = deepcopy(x, seen) end
  return setmetatable(o, getmetatable(v))
end

-- HealOTParty: full HP, no status, full PP
local function healed(mon, data)
  local m = deepcopy(mon)
  m.hp = m.stats and m.stats.hp or m.hp
  m.status, m.sleepTurns, m.toxicCounter = nil, nil, nil
  for _, mv in ipairs(m.moves or {}) do
    local def = data.moves and data.moves[mv.id]
    if def and def.pp then
      local ups = tonumber(mv.ppUps) or 0
      mv.pp = (mv.maxPP or (def.pp + math.floor(def.pp / 5) * ups))
    end
  end
  return m
end
M.healed = healed

M.KEY = "__PRISM_MIRROR139"

-- the trainer def the battle reads: the loaded trainer's, its party the copy
function M.def(game, group, id)
  local trainers = game.data.trainers
  local base = trainers and trainers[group]
  if not base then return nil end
  local def = {}
  for k, v in pairs(base) do def[k] = v end
  local party = {}
  for _, mon in ipairs(game.save.party or {}) do
    if not mon.isEgg then party[#party + 1] = { prebuilt = healed(mon, game.data) } end
  end
  if #party == 0 then return nil end
  def.parties = { party }
  local name = base.partyNames and base.partyNames[tonumber(id) or 1]
  def.partyNames = name and { name } or nil
  return def
end

function M.install(Commands)
  function Commands.g2_mirror139(ctx)
    local trainer = ctx.g2Trainer
    local game = ctx.game
    if not (trainer and game) then return Commands.g2_start_battle(ctx) end
    local def = M.def(game, trainer.group, trainer.id)
    if not def then return Commands.g2_start_battle(ctx) end
    local trainers = game.data.trainers
    trainers[M.KEY] = def
    ctx.g2Trainer = { group = M.KEY, id = 1 }
    local BS = require("src.battle.BattleState")
    local raw = BS.newTrainer
    BS.newTrainer = function(g, a, b, ...)
      BS.newTrainer = raw
      local battle = raw(g, a, b, ...)
      battle.prismMirror139 = true
      M.lastBattle = battle
      return battle
    end
    local ok, r = pcall(Commands.g2_start_battle, ctx)
    BS.newTrainer = raw
    M.last = { group = trainer.group, id = trainer.id, size = #def.parties[1] }
    if not ok then error(r) end
    return r
  end
end

do
  local okC, Commands = pcall(require, "src.script.Commands")
  if okC and type(Commands) == "table" then M.install(Commands) end
end

return M
