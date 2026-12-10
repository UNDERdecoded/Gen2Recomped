-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 124: THE MAGNET TRAIN RIDER'S STEP, BY THE CARTRIDGE'S FRAMESET.
--
-- Round 123 swapped stand / step every 8 frames.  The ROM's sprite anim
-- (field.gen2RomTables.sprite124, src/import/Gen2Parity124.lua) is four
-- frames -- stand, step, stand, step mirrored -- each shown for its duration
-- + 1 frames (GetSpriteAnimFrame decrements to zero before it advances), then
-- restarts.  The two oam sets are the player icon's stand and step tiles
-- (MagnetTrain_LoadGFX_PlayMusic loads the sheet's first frame and the one
-- 12 tiles on), which on the port's overworld sheet are frames 0 and 3.  The
-- anim starts on the frame InitPlayerSpriteAnim runs (jumptable index 0).
-- Nothing here holds cartridge data.
local M = {}

-- the port's sheet frame for the n-th distinct oam set
M.SHEET = { 0, 3 }

function M.set(game, T)
  local data = game and game.data
  local f = data and data.field
  local t = f and f.gen2RomTables
  local S = t and t.sprite124
  if type(S) ~= "table" then return nil end
  local girl = game.save and game.save.player and game.save.player.gender == "girl"
  local set = (girl and S.female) or S.male
  if type(set) ~= "table" or type(set.frames) ~= "table" or #set.frames == 0 then return nil end
  return set
end

-- (sheet frame, xflip) for anim tick `t` (0 = the frame the anim started)
function M.frameAt(set, t)
  local order, sheet = {}, {}
  for _, fr in ipairs(set.frames) do
    if sheet[fr.oam] == nil then
      order[#order + 1] = fr.oam
      sheet[fr.oam] = M.SHEET[#order] or 0
    end
  end
  local total = 0
  for _, fr in ipairs(set.frames) do total = total + (tonumber(fr.duration) or 0) + 1 end
  if total <= 0 then return 0, false end
  if set.restart then
    t = t % total
  elseif t >= total then
    local last = set.frames[#set.frames]
    return sheet[last.oam], last.xflip and true or false
  end
  for _, fr in ipairs(set.frames) do
    local n = (tonumber(fr.duration) or 0) + 1
    if t < n then return sheet[fr.oam], fr.xflip and true or false end
    t = t - n
  end
  return 0, false
end

-- the ride screen's frame: nil when there is no imported frameset
function M.frame(screen)
  local set = M.set(screen.game, screen.T)
  if not set then return nil end
  local s = screen.s
  return M.frameAt(set, math.max(0, (s.frames or 1) - 1))
end

return M
