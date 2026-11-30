-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL: PSYCHIC INVER'S INVERSE BATTLE (round 111).
--
--   special PickPsychicInverParty   ShuffleRange over the class's pool, then
--                                   pool[idx[PICK]] .. pool[idx[1]] copied in
--                                   as the WRAM group loadtrainer then reads
--                                   (the class record and its pool are the
--                                   ROM's: RomExtractorGen2:gen2Trainers via
--                                   Gen2PolishedBattle.ramClasses)
--   startbattle                     with wBattleType = BATTLETYPE_INVERSE the
--                                   battle runs on InverseTypeMatchups and
--                                   keeps wInverseBattleScore, which the
--                                   script's `readmem` reads back for the
--                                   reward (src/battle/Gen2PolishedBattle)
local Commands = require("src.script.Commands")

local M = {}

local function ramClass(data)
  for id, def in pairs(data and data.trainers or {}) do
    if type(def) == "table" and type(def.ramParty) == "table" then return id, def end
  end
  return nil
end
M.ramClass = ramClass

-- Fisher-Yates exactly as ShuffleRange walks it: fill 0..n-1, then for
-- c = n-1 down to 1 swap [c] with [RandomRange(c + 1)]
function M.shuffle(n, random)
  random = random or function(m) return love.math.random(0, m - 1) end
  local t = {}
  for i = 0, n - 1 do t[i] = i end
  for c = n - 1, 1, -1 do
    local r = random(c + 1)
    t[c], t[r] = t[r], t[c]
  end
  return t
end

function M.install(H)
  require("src.script.Gen2Commands")
  local PB = require("src.battle.Gen2PolishedBattle")

  function Commands.g2_pc_inver_party(ctx)
    local data = ctx.game and ctx.game.data
    local _, def = ramClass(data)
    if not def then return end
    local pool, pick = def.ramParty.pool or {}, tonumber(def.ramParty.pick) or 0
    if #pool < pick or pick < 1 then return end
    local idx = M.shuffle(#pool)
    local party = {}
    for c = pick, 1, -1 do party[#party + 1] = pool[idx[c] + 1] end
    def.parties = def.parties or {}
    def.parties[1] = party
  end
  H.SPECIALS.PickPsychicInverParty = "g2_pc_inver_party"

  local base = Commands.g2_start_battle
  if not base or M.wrapped then return end
  M.wrapped = true
  function Commands.g2_start_battle(ctx)
    local data = ctx.game and ctx.game.data
    local inv = ctx.g2Trainer and PB.inverseFor(data, ctx.g2BattleType)
    if not inv then return base(ctx) end
    local BattleState = require("src.battle.BattleState")
    local real = BattleState.newTrainer
    BattleState.newTrainer = function(...)
      BattleState.newTrainer = real
      local battle = real(...)
      PB.arm(battle, inv, ctx.save)
      return battle
    end
    -- base yields until the battle is over (Commands.start_battle)
    local r = base(ctx)
    BattleState.newTrainer = real
    PB.disarm(data)
    return r
  end
end

return M
