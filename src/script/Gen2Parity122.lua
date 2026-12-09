-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 SCRIPTS, ROUND 122.
--
--   the haircut brothers / Daisy's grooming   OlderHaircutBrother,
--     YoungerHaircutBrother, DaisysGrooming (Polished: Special_DaisyMassage)
--     had been one stub answering 0 -- "backed out" -- so no haircut ever
--     happened and no happiness was ever gained.  Now: SelectMonFromParty,
--     0 on B, 1 for an egg, else the nickname in buffers 1 and 3, one roll
--     (Random, or Prism's RandomPercentage) walked down the special's rows,
--     the row's answer in wScriptVar and its ChangeHappiness reason applied
--     (src/pokemon/Gen2Happiness122.lua on the import's rows).
--   EVENT_TOGEPI_HATCHED                       HatchEggs' own `cp species /
--     ld de, event` (field.gen2RomTables.togepi122); Polished and Prism
--     have no such test, so nothing is set there.
-- Nothing here holds cartridge data.
local Commands = require("src.script.Commands")

local M = {}

local function tables(game, name)
  return require("src.import.Gen2RomTables").get(game, name)
end

-- the Togepi-hatched rule: { species = key, flag = event flag name } or nil
function M.togepi(game)
  local t = tables(game, "togepi122")
  if not (t and t.species and t.event) then return nil end
  return {
    species = string.format("SPECIES_%03d", t.species),
    flag = require("src.script.Gen2Flags").eventFlag(t.event),
  }
end

function M.hatched(game, mon)
  local T = M.togepi(game)
  if T and mon and mon.species == T.species and game and game.save then
    game.save.flags = game.save.flags or {}
    game.save.flags[T.flag] = true
  end
end

local function pick(ctx)
  local game, runner = ctx.game, ctx.runner
  if not (game and runner) then return nil end
  local picked
  require("src.ui.Screens").push(game, "PartyMenu", {
    pickOnly = true,
    onCancel = function() runner:resume() end,
    onSwitch = function(mon) picked = mon runner:resume() end,
  })
  runner:yield()
  return picked
end

local function haircut(key)
  return function(ctx)
    local H = require("src.pokemon.Gen2Happiness122")
    local R = H.rules(ctx.game)
    if not (R and R.haircuts and R.haircuts[key]) then
      -- no imported rows (an old cache): the stub's "backed out"
      ctx.g2Var, ctx.lastCheck = 0, false
      return
    end
    local mon = pick(ctx)
    if mon and not require("src.pokemon.Party").isEgg(mon) then
      -- GetCurNickname / CopyPokemonName_Buffer1_Buffer3
      local def = ctx.game.data.pokemon and ctx.game.data.pokemon[mon.species]
      local name = mon.nickname or (def and def.name) or tostring(mon.species)
      local G = require("src.script.Gen2Commands")
      G.setStringBuffer(ctx.game, 1, name)
      G.setStringBuffer(ctx.game, 3, name)
    end
    local answer = H.haircut(key, mon, function(n) return love.math.random(0, n - 1) end, ctx.game) or 0
    ctx.g2Var = answer % 256
    ctx.lastCheck = ctx.g2Var ~= 0
  end
end

local installed = false
function M.install()
  if installed then return end
  local ok = pcall(require, "src.script.Gen2Commands")
  if not ok or type(Commands.g2_haircut_older) ~= "function" then return end
  installed = true
  Commands.g2_haircut_older = haircut("older")
  Commands.g2_haircut_younger = haircut("younger")
  Commands.g2_daisys_grooming = haircut("daisy")
end

return M
