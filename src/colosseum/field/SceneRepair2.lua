-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SAVE SIDE OF field/SceneChain2 (cpcoopscene2; user 2026-12-28: "Implement a fix so that if they're stuck in the
-- windmill on their save it fixes it too"; both players had OLD saves).
-- SceneChain2 repairs a room's story state in memory on the room's load (a continue included: the same path), and the
-- room-entry save that follows keeps it. Before that first save is overwritten, this keeps the player's original:
--   * BACKUP once: the save file and its spot file are copied through the crash-safe writer (SceneRepair1.write,
--     SafeWrite55) to "<name>.cpcs2bak" - only when no such backup exists yet (the first, untouched copy is the one kept).
--   * MARKER: "colosseum_cpcoopscene2_repair.lua" = { version, fixes = how many repairs so far, last = the last log line }.
-- The rules themselves are idempotent (a chain in order changes nothing), so the marker only records; it never skips.
-- The general rules (SceneChain2 / SceneRepair1 / SceneWatch2), in one place:
--   FINISH or ROLL BACK, never repeat: a missed talk-only gate is finished (its flag set) only when a later part of the
--     same scene is already under way; a missed ENTRY scene is played (native 94 answers its room once), never given
--     twice (its own gate closes); a gift / battle / mart / room change is never finished without playing it.
--   SCENE-ONLY SPOT: a save or a stall at Warp24's origin point is an arrival of a mid-scene warp, never a resting spot.
--   BACKUP + MARKER before the first write; one log line per repair; no names in logs.
-- No game data here.

local M = {}
M.ON = true
M.VERSION = 1
M.MARK = "colosseum_cpcoopscene2_repair.lua"
M.FILES = { "colosseum_field_state.lua", "colosseum_field22.lua" }
M.stats = { backups = 0, marks = 0 }

local function lastLine()
  local C = package.loaded["src.colosseum.field.SceneChain2"]
  local W = package.loaded["src.colosseum.field.SceneWatch2"]
  local l = (C and C.log and C.log[#C.log]) or (W and W.log and W.log[#W.log]) or ""
  return l
end

-- called after a repair (SceneChain2.onRoomLoad / SceneWatch2): backup once, then the marker
function M.backup(fs, write)
  if not M.ON then return false end
  fs = fs or (love and love.filesystem)
  if not fs then return false end
  write = write or M.writer or require("src.colosseum.field.SceneRepair1").write
  for _, name in ipairs(M.FILES) do
    local bak = name .. ".cpcs2bak"
    if fs.getInfo and fs.getInfo(name) and not fs.getInfo(bak) then
      local okR, src = pcall(fs.read, name)
      if okR and type(src) == "string" and write(bak, src) then M.stats.backups = M.stats.backups + 1 end
    end
  end
  M.fixes = (M.fixes or 0) + 1
  local okW = write(M.MARK, ("return { version = %d, fixes = %d, last = %q }\n"):format(M.VERSION, M.fixes, lastLine()))
  if okW then M.stats.marks = M.stats.marks + 1 end
  return okW
end

return M
