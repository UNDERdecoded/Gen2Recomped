-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 108: the Deepwood Shrine boss room's first entry (sub_StateChange_DeepwoodShrineBoss_Main, $49:00): the
-- aux cutscene of the Big Green ChuChu in the Minish Woods (MenuFadeIn(5, 0)), never ported (the port went straight to
-- the fight).
--
-- CARTRIDGE BEHAVIOUR (src/roomInit.c, src/subtask/subtaskAuxCutscene.c, src/cutscene.c, src/object/chuchuBossCutscene.c):
--   * $49:00: local $48 clear -> set it, MenuFadeIn(5, 0) (SUBTASK_AUXCUTSCENE, sCutsceneData[0] = AREA_MINISH_WOODS
--     room 0, scroll origin + (336, 528), CutsceneMain_Init, exit 0), palette 0 white; then not LV1_CLEAR ($02) ->
--     SONG_STOP_BGM (LV1_CLEAR: the room's property 10, RoomCode.lua).
--   * CutsceneMain_Init (gUnk_080FCBB4[overlayType]): 0 sub_080535AC: transitionTimer 120, BG0 off,
--     LoadRoomEntityList(gUnk_080FCB94) (CHUCHU_BOSS_CUTSCENE $4B), SetFade(FADE_BLACK_WHITE | FADE_INSTANT, 8): in
--     from white; 1 sub_080535F4: the fade done -> 2; 2 nullsub (the object counts); 3 sub_08053618: 120 frames ->
--     AuxCutscene_Exit -> Subtask_FadeOut (back to the room).
--   * CHUCHU_BOSS_CUTSCENE: Init: 60 frames, animation 0 (not drawn); Action1: drawn, 120; Action2: GetNextFrame to
--     ANIM_DONE -> animation 2; Action3: 120 frames of it -> north at speed $100, zVelocity 2.0, flipY 0, animation 3,
--     SFX_12B; Action4: a keyframe with bit $10 moves it (LinearMoveUpdate + GravityUpdate($2000), the animation held
--     while it is in the air), else GetNextFrame; y - origin < $231 -> y = origin + $230 and at ANIM_DONE animation 2,
--     120 frames; else at ANIM_DONE another hop (zVelocity 2.0, animation 3, SFX_12B); Action5: 120 frames ->
--     animation 5; Action6: ANIM_DONE -> animation 1, 60 frames; Action7: 60 frames -> overlayType++, gone.
-- PORT: Aux107 runs the aux room (the field under it frozen); the fade-in / fade-out are plain fades.
local M = {}
M.AREA, M.ROOM, M.FLAG = 0x49, 0x00, 0x48
M.AUX = { area = 0x00, room = 0x00, x = 336, y = 528 }
M.LIST = 0x080FCB94 -- gUnk_080FCB94
M.OBJ = 0x4B        -- CHUCHU_BOSS_CUTSCENE
M.SFX_12B = 0x12B
M.LV1_CLEAR = 0x02

local function setAnim(f, e, n)
  e.objAnim, e.animIndex = n, n
  if e.anim and e.sprite then e.anim:set(f.assets:sprite(e.sprite), n, true) end
end
local function nextFrame(e) if e.anim then e.anim:update(1) end end
local function done(e) return e.anim and e.anim.done end

-- ChuchuBossCutscene's actions (one frame)
function M.update(f, e)
  local a = e.action or 0
  if a == 0 then
    e.action, e.timer = 1, 60
    setAnim(f, e, 0)
    e.hidden = true
  elseif a == 1 then
    e.timer = e.timer - 1
    if e.timer == 0 then e.timer, e.action, e.hidden = 120, 2, false end
  elseif a == 2 then
    nextFrame(e)
    if done(e) then e.action = 3; setAnim(f, e, 2) end
  elseif a == 3 then
    nextFrame(e)
    e.timer = e.timer - 1
    if e.timer == 0 then
      e.action, e.timer = 4, 0
      e.cz, e.czv = 0, 2.0
      setAnim(f, e, 3)
      f:sound(M.SFX_12B)
    end
  elseif a == 4 then
    local fl = e.anim and e.anim.flags or 0
    if fl % 0x20 >= 0x10 then
      e.y = e.y - 1 -- LinearMoveUpdate, DirectionNorth, speed $100
      local nz = (e.cz or 0) - (e.czv or 0)
      if nz >= 0 then e.cz, e.czv = 0, 0 nextFrame(e) -- GravityUpdate returned 0
      else e.cz, e.czv = nz, (e.czv or 0) - 0x2000 / 0x10000 end
    else
      nextFrame(e)
    end
    e.z = -(e.cz or 0)
    if e.y < 0x231 then
      e.y = 0x230
      if done(e) then e.action, e.timer = 5, 120; setAnim(f, e, 2) end
    elseif done(e) then
      e.cz, e.czv = 0, 2.0
      setAnim(f, e, 3)
      f:sound(M.SFX_12B)
    end
  elseif a == 5 then
    nextFrame(e)
    e.timer = e.timer - 1
    if e.timer == 0 then e.action = 6; setAnim(f, e, 5) end
  elseif a == 6 then
    nextFrame(e)
    if done(e) then e.action, e.timer = 7, 60; setAnim(f, e, 1) end
  elseif a == 7 then
    nextFrame(e)
    e.timer = e.timer - 1
    if e.timer == 0 then
      local s = f.chuchuAux108
      if s then s.overlay = s.overlay + 1 end
      e.deleted = true
    end
  end
end

-- R27A: Dungeon:spawnObject for CHUCHU_BOSS_CUTSCENE (only in its aux room)
function M.spawnObject(D, e)
  if e.id ~= M.OBJ then return nil end
  local f = D.field
  local O = f:objects()
  local d = O and O:def(M.OBJ, e.form or 0)
  if d then O:dress(e, d, 0) end
  e.forceAnim = nil
  e.literalAnim = true
  e.action = 0
  e.chuchu108 = true
  e.extUpdate = function(DD, x) M.update(DD.field, x) end
  D:track(e)
  return e
end

function M.due(f)
  local r = f.room
  return r and r.area == M.AREA and r.room == M.ROOM and not f.isAux107 and not (f.save and f.save.aux107)
    and not f:flag("local", M.FLAG)
end

-- the room code ($49:00, before RoomCode's LV1_CLEAR list)
function M.roomInit(f)
  if not M.due(f) then return end
  f:setFlag("local", M.FLAG, true)
  f.fadeLevel, f.fadeTarget, f.fadeWhite = 1, 1, true -- palette 0 white, the screen held
  f.chuchuDue108 = true
  if not f:flag("global", M.LV1_CLEAR) then f.queuedBgm = 0 end -- SONG_STOP_BGM
end

local function auxInit(aux)
  aux.chuchuAux108 = { overlay = 1, timer = 120 }
  aux:loadEntityList(M.LIST)
  aux.fadeLevel, aux.fadeWhite = 1, true
  aux:fade("in", true, 8) -- SetFade(FADE_BLACK_WHITE | FADE_INSTANT, 8)
end

-- CutsceneMain_Init's overlays 1 / 3 (2 is the object's)
local function auxDone(aux)
  local s = aux.chuchuAux108
  if not s then return true end
  if s.overlay == 1 and (aux.fadeLevel or 0) <= 0 then s.overlay = 2 end
  if s.overlay >= 3 then
    s.timer = s.timer - 1
    if s.timer <= 0 then return true end
  end
  return false
end

-- R27A frame hook
function M.frame(f, input)
  if f.chuchuDue108 and not f.aux107 then
    f.chuchuDue108 = nil
    local Aux = require("src.zelda.tmc.Aux107")
    local ok = Aux.open(f, { area = M.AUX.area, room = M.AUX.room, x = M.AUX.x, y = M.AUX.y, init = auxInit, done = auxDone,
      close = function(ff)
        ff.chuchuSeen108 = (ff.chuchuSeen108 or 0) + 1
        ff.fadeLevel, ff.fadeWhite = 1, false
        ff:fade("in", false, 16) -- Subtask_FadeOut back to the room
        if ff.game and ff.game.log then ff.game:log("r108 chuchu cutscene done") end
      end })
    if not ok then f.fadeLevel, f.fadeTarget, f.fadeWhite = 0, 0, false end
    return ok or nil
  end
  return nil
end

return M
