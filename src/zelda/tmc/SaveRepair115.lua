-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 115: global START for files that left Link's house without the smith's scene.
--
-- The bug: builds before round 37 had no HOUSE_DOOR_INT ($5D, Objects37.lua), so a new file could walk out of Link's
-- house's entrance ($22:10) without going east into the smith's room ($22:11), where script_ZeldaTalkToSmith sets
-- global START ($13).  Such a file has OUTDOOR ($49, set by sub_StateChange_HyruleField_SouthHyruleField) without
-- START; on every later visit sub_StateChange_HouseInteriors2_LinksHouseEntrance loads gUnk_080F2E2C (the shut
-- HOUSE_DOOR_INT, !START) and the smith's room loads the intro's Smith / Zelda scene again: Link cannot leave his house.
-- CARTRIDGE RULE: the entrance's only way out is that door, and it is gone only after START (script_ZeldaTalkToSmith
-- sets START; the door goes in the aux cutscene that follows, then on every load by the room code), so OUTDOOR
-- implies START on the cartridge (title.c's debug file has both).
-- The repair: OUTDOOR set and START clear -> START set.  Nothing else changes (the smith's Rusty Sword is
-- SetInventoryValue'd by the castle's script_Npc4EIntroCastle anyway).  Runs from Game:startGame on every start /
-- continue; a healthy save is not touched (no marker written); idempotent.  Logged through Game:log and print, and
-- listed in save.repair115 (only on a repaired save).  No game data here.
local M = {}

M.VERSION = 1
M.START, M.OUTDOOR = 0x13, 0x49

function M.plan(save)
  local g = save and save.flags and save.flags.global
  if type(g) ~= "table" then return {} end
  if g[M.OUTDOOR] and not g[M.START] then return { "global START ($13) set: OUTDOOR ($49) without it (no way out of Link's house)" } end
  return {}
end

function M.run(game, save)
  local plan = M.plan(save)
  if #plan == 0 then return false end
  save.flags.global[M.START] = true
  save.repair115 = { version = M.VERSION, log = plan }
  for _, line in ipairs(plan) do
    if game and game.log then pcall(game.log, game, "SaveRepair115: " .. line) end
    print("SaveRepair115: " .. line)
  end
  return true
end

return M
