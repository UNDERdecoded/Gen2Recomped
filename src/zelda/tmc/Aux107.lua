-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 107: the aux cutscene room (SUBTASK_AUXCUTSCENE) as a shared helper, and LoadAuxiliaryRoom without the room's
-- own lists / room code.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/subtask/subtaskAuxCutscene.c, src/gameUtils.c, src/room.c):
--   * AuxCutscene_Init: sCutsceneData[n] = { area, room, _2 (CutsceneMain state), _3 (cutscene type | exit << 4),
--     x, y }; LoadAuxiliaryRoom(area, room) = sub_08052FF4 (the room header, tileset, map) + CloneMapData +
--     InitializeCamera -- no entity list, no tile entities, no sub_unk3 / sub_StateChange; the scroll is the room's
--     origin + (x, y).  The game under it is frozen (the subtask runs instead of the field).
--   * AuxCutscene_Main updates the aux room's entities, scroll, BG animations and managers every frame.
--   * AuxCutscene_Exit: _3 >> 4 = 0 -> Subtask_FadeOut (back to the game) else MenuFadeIn(2, _3 >> 4).
--   * sub_0804B0B0(area, room) = LoadRoomEntityList(GetRoomProperty(area, room, 1)): the aux room's property 1.
-- PORT: the aux room is a second Field on a copy of the save whose room load skips Field:spawnRoomEntities (save
-- marker aux107: LoadAuxiliaryRoom loads no list and runs no room code); the player is hidden and only A / B reach
-- its message box; the real field is frozen under it (R27A frame hook of the caller) and drawn as the aux field
-- while it is up; the asset atlases are not dropped while it is up (the frozen room keeps its pictures), the BG
-- palettes go back to the frozen room's on close.
local M = {}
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
M.copy = copy

-- Field:spawnRoomEntities is skipped for an aux room (LoadAuxiliaryRoom)
do
  local Field = require("src.zelda.tmc.Field")
  if not Field._aux107 then
    Field._aux107 = true
    local spawn0 = Field.spawnRoomEntities
    Field.spawnRoomEntities = function(self, ...)
      if self.save and self.save.aux107 then self._specialWarps = nil return end
      return spawn0(self, ...)
    end
    -- the aux room is the picture while it is up
    local draw0 = Field.draw
    Field.draw = function(self, font, mode)
      local c = self.aux107
      if c and c.aux and not c.closed then return draw0(c.aux, font, mode) end
      return draw0(self, font, mode)
    end
    local overlay0 = Field.drawOverlay
    Field.drawOverlay = function(self, font)
      local c = self.aux107
      if c and c.aux and not c.closed then return overlay0(c.aux, font) end
      return overlay0(self, font)
    end
  end
end

-- the aux room: a Field at (area, room) with the scroll at (x, y), nothing loaded; nil when it cannot be built
function M.newAuxField(f, area, room, x, y)
  local Field = require("src.zelda.tmc.Field")
  local s = copy(f.save)
  s.status = { area = area, room = room, x = x + W / 2, y = y + H / 2, facing = 0, layer = 1 }
  s.darknutTimer = 0
  s.aux107 = true
  local A = f.assets
  local drop0 = rawget(A, "dropAtlases")
  A.dropAtlases = function() end -- the frozen room keeps its atlas
  local ok, aux = pcall(Field.new, f.game, s)
  if not ok then f.game:log("aux107: " .. tostring(aux)) aux = nil end
  if not aux then A.dropAtlases = drop0 return nil end
  aux.isAux107 = true
  aux.entities = {}
  aux.playerScript, aux.playerMacro = nil, nil
  aux.player.hidden = true
  aux.player.control = false
  aux.drawHud = function() end -- no InitUI in the aux cutscene
  aux.zeldaFollower = nil
  aux.cameraTarget = { x = x + W / 2, y = y + H / 2 }
  aux:snapCamera()
  aux._drop107 = drop0 or false
  return aux
end

-- only the message box reads the pad in the aux cutscene
function M.auxInput(aux, input)
  return {
    down = function(k) return aux.textbox ~= nil and (k == "a" or k == "b") and input.down(k) or false end,
    pressed = function(k) return aux.textbox ~= nil and (k == "a" or k == "b") and input.pressed(k) or false end,
  }
end

-- open an aux cutscene over f: opts = { area, room, x, y, init(aux), done(aux) -> bool, close(f, aux) }
function M.open(f, opts)
  if f.aux107 or f.isAux107 then return false end
  local aux = M.newAuxField(f, opts.area, opts.room, opts.x or 0, opts.y or 0)
  if not aux then return false end
  f.aux107 = { aux = aux, opts = opts, t = 0 }
  if opts.init then opts.init(aux) end
  return true
end

function M.close(f)
  local c = f.aux107
  if not c then return end
  c.closed = true
  f.aux107 = nil
  local A = f.assets
  A.dropAtlases = nil -- back to Assets.dropAtlases (the class method)
  if c.aux and c.aux._drop107 then A.dropAtlases = c.aux._drop107 end
  A.curBg = f.room and f.room.atlas and f.room.atlas.palettes or A.curBg
  if c.opts.close then c.opts.close(f, c.aux) end
end

-- the R27A frame hook: true while an aux cutscene is up (the field under it is frozen)
function M.frame(f, input)
  local c = f.aux107
  if not c then return false end
  c.t = c.t + 1
  local aux = c.aux
  aux:update(M.auxInput(aux, input))
  aux.player.hidden = true
  if c.opts.done and c.opts.done(aux) then M.close(f) end
  return true
end

return M
