-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 107: Vaati appears outside the castle (North Hyrule Field, $03:06), the stone walls and the Moblins, and
-- Ezlo's origin story (the aux cutscene in AREA_EZLO_CUTSCENE).  Gate101 left this scene out (its natives were
-- missing and the scene froze Link).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * sub_unk3_HyruleField_OutsideCastle (roomInit.c): LV2_CLEAR, ITEM_RED_SWORD and not SOUGEN_06_SAIKAI ->
--     property 0 = gUnk_080F7C80 (CUTSCENE_ORCHESTRATOR with script_CutsceneOrchestratorVaatiAppears, NPC VAATI type
--     1 with script_VaatiAppearsAgain), property 7 = sub_0804F4E4 (no Business Scrub), property 2 = NULL (no enemies).
--     The scripts are read from the player's ROM; only these natives are code:
--   * sub_0804F680(parent, x, y): CreateFx(FX_DEATH) at the room origin + (x, y); sub_0804F6A8 / 6C8 / 6E8 / 724 /
--     760: the puffs of each step of the walls (2, 2, 4, 4, 4 of them).
--   * sub_0804F808 / 830 / 854 / 89C / 8E0: SetTileType(TILE_TYPE_467 .. 470) at the walls' tiles (LAYER_BOTTOM);
--     sub_0804F928 / 944 / 960 / 994 / 9C8: RestorePrevTileEntity at the same tiles (the walls go).
--   * sub_0804F79C: two FX_BIG_EXPLOSION at origin + (Q_8_8(1.72), Q_8_8(1.285)) / (Q_8_8(2.22), Q_8_8(1.285))
--     (the Moblins' arrival; LoadRoomEntityList gUnk_080F7FC0 = FIGHT_MANAGER + EZLO_HINT_MANAGER follows).
--   * sub_08053B3C (cutscene.c): sub_080A71C4(5, 4, FADE_IN_OUT | FADE_INSTANT, $100) -- SUBTASK_AUXCUTSCENE with
--     sCutsceneData[4] = { AREA_EZLO_CUTSCENE, 0, 1, 3, 0, 0 } -- and SetFade(FADE_IN_OUT | FADE_INSTANT, $100).
--     CutsceneMain_Update type 3 = sub_08053AB0: sub_08053ACC (sub_0804B0B0: the aux room's property 1 list,
--     gUnk_080FCD84: CUTSCENE_ORCHESTRATOR script_CutsceneOrchestratorMinishVaati, NPC MINISH_EZLO, the Minish Cap
--     CUTSCENE_MISC_OBJECT, NPC VAATI type 1 script_Vaati; SetFade(FADE_IN_OUT | FADE_INSTANT, $100)), sub_08053B00,
--     sub_08053B10 (room flag 1 -> DispReset, SetFade(FADE_INSTANT, $100), the subtask exits: _3 >> 4 = 0 ->
--     Subtask_FadeOut, the game resumes).  The field orchestrator then puts Ezlo's cap beside Link
--     (gUnk_080F7CB0) and opens the iris.
-- PORT: the aux room through Aux107 (LoadAuxiliaryRoom: no lists / room code; then property 1 and gUnk_080FCD84 from
-- the imported entity region); the field under it is frozen and the aux room is drawn while it is up.
-- RestorePrevTileEntity: the metatile under SetTileType is kept per cell by these natives.
-- SIMPLIFIED: FX_BIG_EXPLOSION's spriteRendering.b3 = 0 (its OAM priority) is not modelled.
local M = {}

M.AREA, M.ROOM = 0x03, 0x06
M.LIST_SCENE = 0x080F7C80                  -- gUnk_080F7C80 (property 0 while the scene is due)
M.AUX_AREA, M.AUX_ROOM = 0x38, 0x00        -- sCutsceneData[4]: AREA_EZLO_CUTSCENE room 0, scroll (0, 0)
M.AUX_LIST = 0x080FCD84                    -- gUnk_080FCD84 (cutscene.c)
M.FX_SPECIAL, M.FX_DEATH, M.FX_BIG_EXPLOSION = 0x0F, 0x02, 0x35
M.TILE_TYPES = { 467, 468, 469, 470 }
M.FLAGS = { LV2_CLEAR = 0x03, SOUGEN_06_SAIKAI = 0x8C }
M.ITEM_RED_SWORD = 0x03

-- the walls: { puffs }, { tiles { x, y, type } } per step (roomInit.c)
M.PUFFS = {
  { { 0x1d8, 0x108 }, { 0x218, 0x188 } },
  { { 0x1e8, 0x108 }, { 0x208, 0x188 } },
  { { 0x1f8, 0x108 }, { 0x258, 0x138 }, { 0x1f8, 0x188 }, { 0x198, 0x158 } },
  { { 0x208, 0x108 }, { 0x258, 0x148 }, { 0x1e8, 0x188 }, { 0x198, 0x148 } },
  { { 0x218, 0x108 }, { 0x258, 0x158 }, { 0x1d8, 0x188 }, { 0x198, 0x138 } },
}
M.WALLS = {
  { { 29, 16, 467 }, { 33, 24, 467 } },
  { { 30, 16, 468 }, { 32, 24, 468 } },
  { { 31, 16, 469 }, { 37, 19, 468 }, { 31, 24, 469 }, { 25, 21, 468 } },
  { { 32, 16, 470 }, { 37, 20, 469 }, { 30, 24, 470 }, { 25, 20, 469 } },
  { { 33, 16, 467 }, { 37, 21, 470 }, { 29, 24, 467 }, { 25, 19, 470 } },
}
M.PUFF_FN = { 0x0804F6A8, 0x0804F6C8, 0x0804F6E8, 0x0804F724, 0x0804F760 }
M.WALL_FN = { 0x0804F808, 0x0804F830, 0x0804F854, 0x0804F89C, 0x0804F8E0 }
M.UNWALL_FN = { 0x0804F928, 0x0804F944, 0x0804F960, 0x0804F994, 0x0804F9C8 }
M.EXPLOSIONS = { { 0x1B8, 0x148 }, { 0x238, 0x148 } } -- Q_8_8(1.72) = $1B8, Q_8_8(2.22) = $238, Q_8_8(1.285) = $148

-- the scene is due (sub_unk3_HyruleField_OutsideCastle's second test)
function M.due(f)
  return f:flag("global", M.FLAGS.LV2_CLEAR) and (f:inventory(M.ITEM_RED_SWORD) or 0) ~= 0
    and not f:flag("local", M.FLAGS.SOUGEN_06_SAIKAI)
end

local function dropList(f, list)
  if not list then return end
  for _, d in ipairs(list) do
    for _, e in ipairs(f.entities or {}) do
      if not e.deleted and (e.data == d or (e.id == d.id and e.x == d.x and e.y == d.y and (e.kind or -1) == (d.kind or -1))) then
        e.deleted = true
      end
    end
  end
end

-- the room's property 0 replaced by gUnk_080F7C80, property 2 dropped (called from Gate101's $03:06 code)
function M.loadScene(f)
  local r = f.room
  dropList(f, r.entities and r.entities[0])
  dropList(f, r.entities and r.entities[2])
  f:loadEntityList(M.LIST_SCENE)
end

-- SetTileType keeping the metatile for RestorePrevTileEntity
local function setWall(f, x, y, t)
  local r = f.room
  if not (r and r.maps and r.maps.bottom) then return end
  r.prev107 = r.prev107 or {}
  local i = y * r.tw + x
  if r.prev107[i] == nil then r.prev107[i] = r.maps.bottom[i] or false end
  f:objects():setTileType(1, x, y, t)
end
local function restoreWall(f, x, y)
  local r = f.room
  local i = y * r.tw + x
  local old = r.prev107 and r.prev107[i]
  if old then r:setTile(1, x, y, old) end
  if r.prev107 then r.prev107[i] = nil end
end
M.setWall, M.restoreWall = setWall, restoreWall

do
  local N = require("src.zelda.tmc.Native").N
  for i = 1, 5 do
    N[M.PUFF_FN[i]] = function(f)
      for _, p in ipairs(M.PUFFS[i]) do f:addFx(p[1], p[2], M.FX_SPECIAL, M.FX_DEATH) end
    end
    N[M.WALL_FN[i]] = function(f)
      for _, w in ipairs(M.WALLS[i]) do setWall(f, w[1], w[2], w[3]) end
    end
    N[M.UNWALL_FN[i]] = function(f)
      for _, w in ipairs(M.WALLS[i]) do restoreWall(f, w[1], w[2]) end
    end
  end
  N[0x0804F79C] = function(f)
    for _, p in ipairs(M.EXPLOSIONS) do f:addFx(p[1], p[2], M.FX_SPECIAL, M.FX_BIG_EXPLOSION) end
  end
  -- sub_08053B3C: Ezlo's origin story (aux cutscene 4)
  N[0x08053B3C] = function(f)
    if f.isAux107 then return end
    f.fadeLevel, f.fadeTarget = 1, 1 -- SetFade(FADE_IN_OUT | FADE_INSTANT, $100)
    f.originStory107 = { t = 0 }
  end
end

-- sub_08053ACC: the aux room's property 1 + gUnk_080FCD84
local function auxInit(aux)
  local r = aux.room
  aux:loadEntityList(nil, r.entities and r.entities[1])
  aux:loadEntityList(M.AUX_LIST)
  aux.fadeLevel, aux.fadeTarget = 1, 1
  aux.cameraTarget = nil
end

-- R27A frame hook
function M.frame(f, input)
  local o = f.originStory107
  if o and not f.aux107 then
    local Aux = require("src.zelda.tmc.Aux107")
    f.originStory107 = nil
    local ok = Aux.open(f, { area = M.AUX_AREA, room = M.AUX_ROOM, x = 0, y = 0, init = auxInit,
      done = function(aux) return aux:flag("room", 1) end, -- sub_08053B10
      close = function(ff)
        ff.originStoryDone107 = (ff.originStoryDone107 or 0) + 1
        if ff.game and ff.game.log then ff.game:log("r107 origin story done") end
      end })
    if not ok then return false end
    return true
  end
  return false
end

return M
