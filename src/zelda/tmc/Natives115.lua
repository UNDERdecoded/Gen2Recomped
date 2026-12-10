-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 115: the intro's "Zelda leaves Link's house" aux cutscene and the element's walk (script_PlayerGetElement).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * script_ZeldaTalkToSmith (the smith's room $22:11, the new file's first scene) ends: MoveTo ($28, $60), ($00, $60),
--     Call sub_080536A8, Wait $1E, SetGlobalFlag START ($13) ...  sub_080536A8 = sub_080A71C4(5, 5, FADE_INSTANT, $10):
--     MenuFadeIn(5, 5) fades out at $20 and freezes the game (GAMEMAIN_SUBTASK); SUBTASK_AUXCUTSCENE with
--     sCutsceneData[5] = { AREA_HOUSE_INTERIORS_2, room $10 (the entrance), CutsceneMain_Update, type 4, (0, 0) }:
--     gUnk_080FD138[4] = sub_080536F0 -> overlay 0 sub_0805370C: sub_08051FF0 (the room's property 1 list),
--     LoadRoomEntityList(gUnk_080FCC54: ZELDA at ($A0, $5D) running script_ZeldaLeaveLinksHouse, HOUSE_DOOR_INT type 4
--     at ($78, $88)), SetFade(FADE_INSTANT, $10).  Her script: MoveTo ($78, $60), ($78, $7C), Wait $1E,
--     Call sub_0805368C (FindEntityByID(OBJECT, HOUSE_DOOR_INT, 6) deleted, SFX_F0), Wait 8, MoveTo ($78, $98),
--     SetFadeTime $10, SetFade5, WaitForFadeFinish, Call sub_08053634 (gUI.nextToLoad = 3: Subtask_FadeOut, back to the
--     smith's room, faded in by gUI.fadeType FADE_INSTANT at $10).  The port faded the screen in at once instead.
--   * fourElements.c FourElements_Init: StartPlayerScript(script_PlayerGetElement) -- SetPlayerIdle, Wait $78,
--     BGM_ELEMENT_THEME, sub_080A0464 (LookAt the element + (0, $18)), MoveTowardsTarget, SetSyncFlag 4,
--     WaitForSyncFlagAndClear 2, Wait $3C, speed $80, WalkNorth $30 (into the element).  FourElements_Action1 only comes
--     down (z + 1 a frame, SFX_178 every $40) once sync 4 is set, and at z -8 sets sync 2 (Action2: the bob, the touch).
--     The port's element came down at once and Link walked to it himself.
-- Listed in R27A.MODULES.  No game data here: addresses only.
local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = {}

M.A_LEAVE, M.A_DOOR_GONE, M.A_FADE_OUT_EXIT = 0x080536A8, 0x0805368C, 0x08053634
M.AUX = { area = 0x22, room = 0x10, x = 0, y = 0 }  -- sCutsceneData[5]
M.LIST = 0x080FCC54                                  -- gUnk_080FCC54
M.HOUSE_DOOR_INT, M.SFX_F0 = 0x5D, 0xF0
M.OUT_SPEED, M.IN_SPEED = 0x20, 0x10                  -- MenuFadeIn's SetFade, gUI.fadeInTime / SetFade(FADE_INSTANT, $10)

M.SCRIPT_GET_ELEMENT = 0x0800A0B4 -- script_PlayerGetElement (its MoveTowardsTarget loop is script_0800A0D2)
M.A_ELEMENT_LOOK = 0x080A0464
M.CALL_HEADER = 0x0C0B

local N = require("src.zelda.tmc.Native").N

-- sub_080536A8: fade out, then the aux cutscene (R27A frame hook below)
N[M.A_LEAVE] = function(f)
  if f.isAux107 or f.aux107 then return end
  f.leave115 = { phase = "out" }
  f:fade("out", false, M.OUT_SPEED)
end

-- sub_0805368C: the aux room's HOUSE_DOOR_INT goes, with its sound
do
  local old = N[M.A_DOOR_GONE]
  N[M.A_DOOR_GONE] = function(f, ...)
    for _, x in ipairs(f.entities or {}) do
      if x.kind == 6 and x.id == M.HOUSE_DOOR_INT and not x.deleted then
        x.deleted = true
        f:sound(M.SFX_F0)
        return
      end
    end
    if old then return old(f, ...) end
  end
end

-- sub_08053634: in the aux room, the exit (Subtask_FadeOut)
do
  local old = N[M.A_FADE_OUT_EXIT]
  N[M.A_FADE_OUT_EXIT] = function(f, ...)
    if f.isAux107 and f.leaveAux115 then f.leaveAux115.done = true return end
    if old then return old(f, ...) end
  end
end

local function auxInit(aux)
  local r = aux.room
  aux.leaveAux115 = {}
  aux:loadEntityList(nil, r.entities and r.entities[1]) -- sub_08051FF0: the room's property 1
  aux:loadEntityList(M.LIST)
  aux.fadeLevel, aux.fadeWhite = 1, false
  aux:fade("in", false, M.IN_SPEED)
end

-- R27A frame hook: the field is frozen from the fade out to the end of the aux cutscene
function M.frame(f, input)
  M.elementFrame(f, input)
  local s = f.leave115
  if not s or f.isAux107 then return false end
  if s.phase == "out" then
    if f:fadeActive() then return true end
    local Aux = require("src.zelda.tmc.Aux107")
    local ok = Aux.open(f, { area = M.AUX.area, room = M.AUX.room, x = M.AUX.x, y = M.AUX.y, init = auxInit,
      done = function(aux) return aux.leaveAux115 and aux.leaveAux115.done end,
      close = function(ff)
        ff.leave115 = nil
        ff.leaveDone115 = (ff.leaveDone115 or 0) + 1
        ff.fadeLevel, ff.fadeWhite = 1, false
        ff:fade("in", false, M.IN_SPEED)
        if ff.game and ff.game.log then ff.game:log("r115 Zelda leaves Link's house: done") end
      end })
    if not ok then
      f.leave115 = nil
      f:fade("in", false, M.IN_SPEED)
      return false
    end
    s.phase = "aux"
    return true
  end
  return false
end

-- ---------------------------------------------------------------------------
-- the element: is script_PlayerGetElement where we expect it?  (its Call sub_080A0464 at +$18)
function M.elementScript(f)
  local mem = f.mem
  local a = M.SCRIPT_GET_ELEMENT
  if not (mem and mem:valid(a) and mem:valid(a + 0x1E)) then return nil end
  if mem:u16(a + 0x18) ~= M.CALL_HEADER then return nil end
  if band(mem:u32(a + 0x1A), 0x7FFFFFFE) ~= M.A_ELEMENT_LOOK then return nil end
  return a
end

-- FourElements_Init (Dungeon:spawnObject): StartPlayerScript(script_PlayerGetElement)
function M.elementInit(D, e)
  local f = D.field
  local a = M.elementScript(f)
  if not a then return end
  local S = require("src.zelda.tmc.Script")
  S.active.syncFlags = band(S.active.syncFlags or 0, bit.bnot(6))
  e.elem115 = { go = false, down = false }
  f:startPlayerScript(a)
  f.elemWalk115 = { D = D, e = e }
end

-- the port's field updates the room's objects only while no player script runs (the cartridge updates them every
-- frame): while script_PlayerGetElement runs, the element's own frame is run here (R27A frame hook)
function M.elementFrame(f, input)
  local w = f.elemWalk115
  if not w then return end
  local e = w.e
  if e.deleted or not f.playerScript then
    if e.deleted or e.got then f.elemWalk115 = nil end
    return
  end
  local D = w.D
  require("src.zelda.tmc.ObjErrors49").call(f, "object", e, D.updateObject49, D, e, input)
end

-- FourElements_Action1: true = stay up this frame (the script has not set sync 4 yet)
function M.elementHold(D, e)
  local s = e.elem115
  if not s or e.got then return false end
  local S = require("src.zelda.tmc.Script")
  if not s.go then
    if band(S.active.syncFlags or 0, 4) == 0 then return true end
    s.go = true
  end
  if not s.down and e.z <= 8 then
    s.down = true
    S.active.syncFlags = bor(S.active.syncFlags or 0, 2)
  end
  return false
end

return M
