-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 106: the Dark Hyrule Castle bell timer's time-up (Zelda's statue, then GAME OVER).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * DarknutTimerHandler (gameUtils.c): at 0 ResetTimerFlags (Timer105 / VaatiScripts) and MenuFadeIn(5, 6):
--     SetFade(FADE_IN_OUT | FADE_INSTANT, $20) and SUBTASK_AUXCUTSCENE with sCutsceneData[6] = the statue platform
--     (AREA_DARK_HYRULE_CASTLE_OUTSIDE room 0), scroll origin + (0, 40), CutsceneMain_Update type 5.
--   * AuxCutscene_Init (subtaskAuxCutscene.c): LoadAuxiliaryRoom -- the room's map, not its entity lists or its room
--     code; the game under it is frozen.
--   * sub_08053C20 (cutscene.c): LoadStaticBackground(4), LoadRoomEntityList(gUnk_080FCEBC) -- NPC ZELDA with
--     script_ZeldaStoneInDHC (the stone) and NPC VAATI with script_ZeldaStoneDHC (60 frames, SFX_105, 60, SFX_9B,
--     30, TEXT_VAATI2 $25, 60, Call sub_08053C84) -- SetFade(FADE_INSTANT, $10), BGM_FIGHT_THEME2.
--   * sub_08053C84 -> sub_08053C60: SetFade(FADE_IN_OUT | FADE_INSTANT, 2), SFX_SUMMON, SONG_STOP_BGM,
--     SetTask(TASK_GAMEOVER) (GameOver_Init waits for the fade; health 24; CONTINUE from gSave.saved_status).
-- PORT: the aux room is a second Field on a copy of the save (the room at $89:00 with the player hidden and no
-- control), its room lists dropped after the load and the ROM list gUnk_080FCEBC loaded; the real field is frozen
-- under it (R27A frame hook) and drawn as the aux field while it is up; then Field:onPlayerDied's GAME OVER.
-- Round 107: the aux field no longer runs the room's lists / StateChange (Aux107's aux107 save marker).
local M = {}

M.AREA, M.ROOM = 0x89, 0x00             -- sCutsceneData[6]
M.SCROLL_X, M.SCROLL_Y = 0, 40
M.LIST = 0x080FCEBC                     -- gUnk_080FCEBC (cutscene.c), read from the imported entity region
M.BGM_FIGHT_THEME2, M.SFX_SUMMON = 0x33, 0xF4
M.FADE_OUT_SPEED, M.FADE_IN_SPEED, M.END_FADE_SPEED = 0x20, 0x10, 2
local W, H = 240, 160

local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[copy(k, seen)] = copy(v, seen) end
  return o
end

-- MenuFadeIn(5, 6)
function M.start(f)
  if f.tu106 or f.isAux106 or not f.fade then return end
  f.tu106 = { phase = "fade", t = 0 }
  f:fade("out", false, M.FADE_OUT_SPEED)
end

-- AuxCutscene_Init + sub_08053C20
local function openAux(f)
  local Field = require("src.zelda.tmc.Field")
  local s = copy(f.save)
  s.status = { area = M.AREA, room = M.ROOM, x = M.SCROLL_X + W / 2, y = M.SCROLL_Y + H / 2, facing = 0, layer = 1 }
  s.darknutTimer = 0
  s.aux107 = true; require("src.zelda.tmc.Aux107") -- round 107: LoadAuxiliaryRoom loads no list and runs no room code (Aux107.lua)
  local ok, aux = pcall(Field.new, f.game, s)
  if not ok or not aux then return nil end
  aux.isAux106 = true
  aux.entities = {}
  aux.playerScript, aux.playerMacro = nil, nil
  aux.player.hidden = true
  aux.drawHud = function() end -- the aux cutscene has no HUD (no InitUI)
  aux.zeldaFollower = nil
  aux.cameraTarget = { x = M.SCROLL_X + W / 2, y = M.SCROLL_Y + H / 2 }
  aux:loadEntityList(M.LIST)
  aux.fadeLevel, aux.fadeTarget, aux.fadeWhite = 1, 0, false
  aux.fadeStep = M.FADE_IN_SPEED / 256
  aux:bgm(M.BGM_FIGHT_THEME2)
  return aux
end

-- only the message box reads the pad in the aux cutscene
local function auxInput(aux, input)
  return {
    down = function(k) return aux.textbox ~= nil and (k == "a" or k == "b") and input.down(k) or false end,
    pressed = function(k) return aux.textbox ~= nil and (k == "a" or k == "b") and input.pressed(k) or false end,
  }
end

function M.frame(f, input)
  local c = f.tu106
  if not c then return false end
  c.t = c.t + 1
  if c.phase == "fade" then -- (Field:update ran updateFade before the R27A frame hook)
    if f.fadeLevel >= 1 then
      c.aux = openAux(f)
      if not c.aux then f.tu106 = nil; f:fade("in", false, 16); return true end
      c.phase = "aux"
    end
    return true
  end
  local aux = c.aux
  if c.phase == "aux" then
    aux:update(auxInput(aux, input))
    aux.player.hidden = true
    aux:snapCamera()
    if aux.tu106done then
      -- sub_08053C60
      c.phase = "out"
      aux:fade("out", false, M.END_FADE_SPEED)
      aux:sound(M.SFX_SUMMON)
      aux:bgm(nil)
    end
    return true
  end
  if c.phase == "out" then
    aux:update(auxInput(aux, input))
    aux.player.hidden = true
    if aux.fadeLevel >= 1 then
      f.tu106 = nil
      f.fadeLevel, f.fadeTarget = 0, 0
      f:onPlayerDied() -- TASK_GAMEOVER (GameOver_Init: health 24 on CONTINUE / quit)
    end
    return true
  end
  return true
end

-- the aux room is the picture while it is up
do
  local Field = require("src.zelda.tmc.Field")
  if not Field._tu106 then
    Field._tu106 = true
    local draw0 = Field.draw
    Field.draw = function(self, font, mode)
      local c = self.tu106
      if c and c.aux then return draw0(c.aux, font, mode) end
      return draw0(self, font, mode)
    end
    local overlay0 = Field.drawOverlay
    Field.drawOverlay = function(self, font)
      local c = self.tu106
      if c and c.aux then return overlay0(c.aux, font) end
      return overlay0(self, font)
    end
  end
  local N = require("src.zelda.tmc.Native").N
  N[0x08053C84] = function(f) f.tu106done = true end -- sub_08053C84: gMenu.overlayType = 2
  require("src.zelda.tmc.Timer105") -- (Timer105 replaces VS.darknutTick: wrap its version)
  local VS = require("src.zelda.tmc.VaatiScripts")
  if not VS._tu106 then
    VS._tu106 = true
    local tick0 = VS.darknutTick
    VS.darknutTick = function(f)
      local before = f.save and f.save.darknutTimer or 0
      tick0(f)
      if before > 0 and f.save.darknutTimer == 0 then M.start(f) end
    end
  end
end

return M
