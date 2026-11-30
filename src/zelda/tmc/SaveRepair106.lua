-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 106: the Dark Hyrule Castle bell-timer save repair.
--
-- The bug (fixed in round 105 by Timer105.lua): builds before round 105 never stopped gSave.darknut_timer at the statue
-- platform ($89:00).  The timer (10800 frames from script_CutsceneOrchestratorDarkNutsRoom) kept counting in area $88
-- and, when it reached 0 after the platform, ran ResetTimerFlags: FLAG_BANK_10 $77 .. $7F and global ENDING cleared
-- (and global ZELDA_CHASE when LV6_ZELDA_DISCURSE was set).  Such a save never gets Vaati's Wrath: the garden's
-- VAATI3_START_MANAGER needs LV6_GUFUU2_DEAD.  A save made on an old build past the platform with the timer still
-- running is wiped by Timer105 later (it counts in every castle area and the platform is behind the player).
--
-- CARTRIDGE RULES (zeldaret/tmc), FLAG_BANK_10:
--   $75 LV6_GUFUU1_FIGURE   set by sub_StateChange_DarkHyruleCastle_3FTripleDarknut when $77 is set and $78 is not
--   $76 LV6_GUFUU2_FIGURE   set by the same room code when $77 and $7B are set
--   $77 LV6_GUFUU1_GISHIKI  script_CutsceneOrchestratorVaatiWithZelda, on the statue platform $89:00.  That room's
--                           unk3 (sub_080534AC) runs first: LV6_KANE_START cleared, darknut_timer = 0.
--   $78 LV6_GUFUU1_DEMO     script_Vaati1Intro (Vaati Reborn)
--   $7B LV6_GUFUU2_DEAD     script_CutsceneOrchestratorV2Intro (Vaati Transfigured beaten)
--   $79 LV6_ZELDA_DISCURSE  script_Npc4ECastleCollapsing (the collapse; the warp to the 1F entrance follows)
--   $7A LV6_00_ESCAPE       script_CutsceneOrchestratorCastleEscape (1F entrance, pause menu off until it is set);
--                           sub_unk3_DarkHyruleCastle_1FEntrance sets global ZELDA_CHASE when $79 && !$7A
--   $7C LV6_KANE_START / $7D LV6_KANE_1ST / $7E LV6_KANE_2ND: the bell, the Keatons hallway, the Darknuts room
--   $7F LV6_SOTO_ENDING     the garden's StateChange with ENDING (the outro)
--   global ZELDA_CHASE $1C cleared by Vaati3StartManager (Vaati's Wrath starts); ENDING $51 at Vaati's Wrath's death,
--   GAMECLEAR $55 after the credits.
-- $75 / $76 / GAMECLEAR are not in ResetTimerFlags' list, so they survive the wipe and are the evidence:
--   platform reached  = $75 or $76 or $77 or GAMECLEAR    -> timer 0, $7C clear, $77 / $7D / $7E set
--   V2 beaten         = $76 or $7B or $79 or GAMECLEAR    -> $78, $7B set
--   collapse          = $79, or V2 beaten and the saved room is not $88:06 / area $8C (the collapse is one scene
--                       from Vaati Transfigured's death to the 1F entrance), or GAMECLEAR -> $79 set
--   escape            = $7A, or the collapse and the saved room is not $88:00 (no pause until $7A), or GAMECLEAR
--                       -> $7A set.  In $88:00 without it the room's own code replays the escape scene (it sets
--                       ZELDA_CHASE and $7A, as on arrival).
--   ZELDA_CHASE       = set again when the repair restored $79 and $7A is set, unless Vaati's Wrath had started
--                       (ENDING / GAMECLEAR, or the saved room in area $8A / $8B).
--   ENDING, $7F       = GAMECLEAR (the credits come after both).
-- Nothing is done for a save with no evidence (a cartridge time-up before the platform is the cartridge's own
-- behaviour) or for a healthy save: the plan is empty and the save table is not touched (no marker written).
-- Runs from Game:startGame on every start / continue; a repaired save is healthy, so it is idempotent.  Changes are
-- logged through Game:log and print, and listed in save.repair106 (only on a repaired save).  No game data here: the
-- flag bank offset is read from the import (Field.BANK_OFFSET).
local M = {}

M.VERSION = 1
M.F = { FIG1 = 0x75, FIG2 = 0x76, GISHIKI = 0x77, DEMO = 0x78, DISCURSE = 0x79, ESCAPE = 0x7A, V2DEAD = 0x7B,
        KANE_START = 0x7C, KANE_1ST = 0x7D, KANE_2ND = 0x7E, SOTO_ENDING = 0x7F }
M.G = { ZELDA_CHASE = 0x1C, ENDING = 0x51, GAMECLEAR = 0x55 }
M.LOCAL_BANK_10 = 10
local F, G = M.F, M.G

-- FLAG_BANK_10 from the imported gLocalFlagBanks (nil without an import: then nothing is done)
function M.bankBase()
  local ok, base = pcall(function()
    local B = require("src.zelda.tmc.Field").BANK_OFFSET
    return B and B[M.LOCAL_BANK_10 + 1]
  end)
  return (ok and type(base) == "number") and base or nil
end

-- the changes (pure): returns plan = { setLoc = {idx...}, clearLoc = {...}, setGlobal = {...}, timer = bool }, log
function M.plan(save, base)
  local plan = { setLoc = {}, clearLoc = {}, setGlobal = {}, timer = false }
  local log = {}
  if type(save) ~= "table" or type(base) ~= "number" or type(save.flags) ~= "table" then return plan, log end
  local l = save.flags.loc or {}
  local g = save.flags.global or {}
  local function loc(i) return l[base + i] == true end
  local function glob(i) return g[i] == true end
  local st = type(save.status) == "table" and save.status or {}
  local area, room = st.area, st.room

  local clear = glob(G.GAMECLEAR)
  local platform = loc(F.FIG1) or loc(F.FIG2) or loc(F.GISHIKI) or clear
  if not platform then return plan, log end
  local v2 = loc(F.FIG2) or loc(F.V2DEAD) or loc(F.DISCURSE) or clear
  local collapse = loc(F.DISCURSE) or clear or (v2 and area ~= nil and not (area == 0x88 and room == 0x06) and area ~= 0x8C)
  local escape = loc(F.ESCAPE) or clear or (collapse and area ~= nil and not (area == 0x88 and room == 0x00))

  local function want(i, name)
    if not loc(i) then
      plan.setLoc[#plan.setLoc + 1] = i
      log[#log + 1] = string.format("bank 10 flag $%02X (%s) restored", i, name)
    end
  end
  -- the statue platform: sub_080534AC
  if (tonumber(save.darknutTimer) or 0) ~= 0 then
    plan.timer = true
    log[#log + 1] = string.format("bell timer stopped (was %d): the statue platform was reached", save.darknutTimer)
  end
  want(F.KANE_1ST, "LV6_KANE_1ST")
  want(F.KANE_2ND, "LV6_KANE_2ND")
  want(F.GISHIKI, "LV6_GUFUU1_GISHIKI")
  if v2 then
    want(F.DEMO, "LV6_GUFUU1_DEMO")
    want(F.V2DEAD, "LV6_GUFUU2_DEAD")
  end
  local restored79 = false
  if collapse and not loc(F.DISCURSE) then restored79 = true; want(F.DISCURSE, "LV6_ZELDA_DISCURSE") end
  if escape then want(F.ESCAPE, "LV6_00_ESCAPE") end
  if clear then
    want(F.SOTO_ENDING, "LV6_SOTO_ENDING")
    if not glob(G.ENDING) then
      plan.setGlobal[#plan.setGlobal + 1] = G.ENDING
      log[#log + 1] = "global flag $51 (ENDING) restored: GAMECLEAR is set"
    end
  end
  local v3started = clear or glob(G.ENDING) or area == 0x8A or area == 0x8B
  if restored79 and escape and not v3started and not glob(G.ZELDA_CHASE) then
    plan.setGlobal[#plan.setGlobal + 1] = G.ZELDA_CHASE
    log[#log + 1] = "global flag $1C (ZELDA_CHASE) restored: Zelda follows after the escape"
  end
  -- sub_080534AC's other half, only on a save the bug reached (a running timer or wiped flags): a bell scene
  -- replayed after the platform sets $7C again with no timer on the cartridge too, and is left alone
  if loc(F.KANE_START) and (plan.timer or #plan.setLoc > 0) then
    plan.clearLoc[#plan.clearLoc + 1] = F.KANE_START
    log[#log + 1] = "bank 10 flag $7C (LV6_KANE_START) cleared: the statue platform was reached"
  end
  return plan, log
end

function M.empty(plan)
  return not plan.timer and #plan.setLoc == 0 and #plan.clearLoc == 0 and #plan.setGlobal == 0
end

function M.apply(save, plan, base)
  save.flags.loc = save.flags.loc or {}
  save.flags.global = save.flags.global or {}
  local l, g = save.flags.loc, save.flags.global
  for _, i in ipairs(plan.setLoc) do l[base + i] = true end
  for _, i in ipairs(plan.clearLoc) do l[base + i] = nil end
  for _, i in ipairs(plan.setGlobal) do g[i] = true end
  if plan.timer then save.darknutTimer = 0 end
end

-- the repair: returns the list of changes (empty for a healthy save, which is left untouched)
function M.run(game, save)
  local base = M.bankBase()
  if not base or type(save) ~= "table" then return {} end
  local plan, log = M.plan(save, base)
  if M.empty(plan) then return {} end
  M.apply(save, plan, base)
  save.repair106 = { v = M.VERSION, changes = log, at = os.time and os.time() or 0 }
  for _, s in ipairs(log) do
    local line = "save repair 106 (DHC bell timer): " .. s
    if game and game.log then pcall(game.log, game, line) end
    print("[tmc] " .. line)
  end
  if game then game.repair106 = log end
  return log
end

return M
