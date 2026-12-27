-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODE (foundation round 1): the slot set and the launch request.
--
-- COLOSSEUM+ is built into the launcher and the core (docs/colosseum/
-- COLOSSEUM_PLUS.md, "Shipping"): it is not a mod. The Colosseum card's
-- COLOSSEUM+ button (src/ui/colosseum/plus/PlusLauncher.lua) picks a slot and
-- NEW GAME / CONTINUE, files the request here (M.request) and presses Play;
-- ColosseumRuntime.boot's one "-- plus" line (PlusBoot.preBoot) takes the
-- request before the field opens. With no request nothing of COLOSSEUM+ runs:
-- vanilla Colosseum is untouched.
--
-- SAVE LAYOUT (in the LÖVE save directory, next to the vanilla files):
--   colosseum_plus/slot<N>/colosseum_*.lua   the port's own save files for this
--                                            run (PlusSave redirects them here)
--   colosseum_plus/slot<N>/plus_state.lua    COLOSSEUM+'s own state: + flags,
--                                            + vars, quests, room, play time
--   colosseum_plus/dev/overlays/<room>.lua   the room editor's saved overlays
--                                            (development only)
-- The vanilla files (colosseum_*.lua at the save root) are never read or
-- written while a COLOSSEUM+ run is active.

local M = {}

M.ROOT = "colosseum_plus"
M.SLOTS = 3
M.STATE_FILE = "plus_state.lua"
M.DEV_DIR = "colosseum_plus/dev"
M.DEV_MARK = "colosseum_plus/dev/editor.txt" -- the room editor's gate (a file a developer creates)

-- the launch request the launcher files and PlusBoot takes (once)
M.pending = nil

function M.slotDir(slot)
  slot = math.floor(tonumber(slot) or 1)
  if slot < 1 or slot > M.SLOTS then error("COLOSSEUM+ slot out of range: " .. tostring(slot), 2) end
  return ("%s/slot%d"):format(M.ROOT, slot)
end

function M.statePath(slot) return M.slotDir(slot) .. "/" .. M.STATE_FILE end

-- round 2: NEW GAME start options. "normal" = the game's own opening; "phenac"
-- (development only, the editor's gate) = a test start in Phenac City
M.STARTS = { "normal", "phenac" }
M.DEV_STARTS = { phenac = true }

-- what the launcher hands over: { slot = n, newGame = bool, start = "normal" | "phenac" }
function M.request(slot, newGame, start, cinema) -- cpintro5: cinema = a CpiReplay entry id (CONTINUE boot that plays it first)
  if start ~= nil and start ~= "normal" and start ~= "phenac" and start ~= "prologue" then error("unknown COLOSSEUM+ start " .. tostring(start), 2) end
  if not newGame then start = nil end
  M.pending = { slot = math.floor(tonumber(slot) or 1), newGame = newGame and true or false, start = start }
  if cinema ~= nil and not newGame then M.pending.cinema = tostring(cinema) end -- cpintro5
  M.slotDir(M.pending.slot) -- range check
  return M.pending
end

function M.take()
  local p = M.pending
  M.pending = nil
  return p
end

-- ---- slot summaries (the launcher's list) --------------------------------------------
local function fs() return love and love.filesystem end

-- a sandboxed read of a Lua table file (no globals)
function M.readTable(path, read)
  read = read or (fs() and fs().read)
  if not read then return nil end
  local ok, src = pcall(read, path)
  if not ok or type(src) ~= "string" then return nil end
  local chunk = loadstring(src, "=" .. path)
  if not chunk then return nil end
  setfenv(chunk, {})
  local ok2, t = pcall(chunk)
  return ok2 and type(t) == "table" and t or nil
end

-- { slot, used, time (s), room, title } for each slot
function M.slots()
  local out = {}
  -- story56: queued save writes land first, and a slot cut by a crash is repaired (.tmp55 / .bak55) BEFORE it is read
  -- (the boot recovery alone came too late: the list had already shown the slot as empty and offered no CONTINUE)
  pcall(function() local QF = package.loaded["src.colosseum.field.QuitFlush56"]; if QF then QF.flushAll(60) end end) -- story56
  for i = 1, M.SLOTS do pcall(M.repairSlot, i) end -- story56
  for i = 1, M.SLOTS do
    local st = M.readTable(M.statePath(i))
    out[i] = { slot = i, used = st ~= nil, time = st and tonumber(st.time) or 0,
      room = st and st.room or nil, savedAt = st and st.savedAt or nil, quests = st and st.questsDone or 0,
      flags = st and type(st.flags) == "table" and st.flags or nil } -- cpintro5: the CINEMATICS row's unlock flags
    -- story56: a slot is USED while any save file is in it - its + state unreadable or not - so a NEW GAME over it
    -- always asks; CONTINUE stays while the field save itself loads (the + state then starts again from that save)
    if not st then -- story56
      local files = M.slotFiles(i) -- story56
      if #files > 0 then -- story56
        out[i].used = true; out[i].damaged = true -- story56
        out[i].fieldOk = M.readTable(M.slotDir(i) .. "/colosseum_field_state.lua") ~= nil -- story56
        out[i].canContinue = out[i].fieldOk -- story56
      end -- story56
    else out[i].canContinue = true end -- story56
  end
  return out
end

-- story56: the save files in a slot folder (anything but folders)
function M.slotFiles(slot)
  local F = fs()
  local t = {}
  if not (F and F.getDirectoryItems) then return t end
  local dir = M.slotDir(slot)
  for _, name in ipairs(F.getDirectoryItems(dir) or {}) do
    local info = F.getInfo and F.getInfo(dir .. "/" .. name)
    if not info or info.type == "file" then t[#t + 1] = name end
  end
  return t
end

-- story56: field/SafeWrite55's recovery over one slot folder (only a folder in the save directory itself)
function M.repairSlot(slot)
  local F = fs()
  if not (F and F.getSaveDirectory and F.getDirectoryItems) then return nil end
  local dir = M.slotDir(slot)
  if F.getRealDirectory then
    local okR, r = pcall(F.getRealDirectory, dir)
    if not okR or r ~= F.getSaveDirectory() then return nil end
  end
  local SW = require("src.colosseum.field.SafeWrite55")
  return SW.recoverDir(F.getSaveDirectory() .. "/" .. dir, F.getDirectoryItems(dir) or {}, nil, true)
end

function M.formatTime(s)
  s = math.floor(tonumber(s) or 0)
  return ("%d:%02d"):format(math.floor(s / 3600), math.floor(s / 60) % 60)
end

-- NEW GAME on a used slot: its files go (the launcher asked YES first). Only
-- files inside colosseum_plus/slot<N>/ are touched.
function M.clearSlot(slot)
  local F = fs()
  if not F then return 0 end
  local dir = M.slotDir(slot)
  local n = 0
  -- story56: the files go to colosseum_plus/backup/slot<N>/ first (the last slot started over can still be put back)
  pcall(M.backupSlot, slot) -- story56
  for _, name in ipairs(F.getDirectoryItems(dir) or {}) do
    local p = dir .. "/" .. name
    local info = F.getInfo(p)
    if info and info.type == "file" and F.remove(p) then n = n + 1 end
  end
  return n
end

-- story56: a copy of a slot's files before NEW GAME clears it (the previous backup of that slot is replaced)
M.BACKUP_DIR = "colosseum_plus/backup"
function M.backupSlot(slot)
  local F = fs()
  if not (F and F.getDirectoryItems and F.read and F.write and F.createDirectory) then return 0 end
  local dir = M.slotDir(slot)
  local files = M.slotFiles(slot)
  if #files == 0 then return 0 end
  local bdir = ("%s/slot%d"):format(M.BACKUP_DIR, math.floor(tonumber(slot) or 1))
  F.createDirectory(bdir)
  for _, name in ipairs(F.getDirectoryItems(bdir) or {}) do F.remove(bdir .. "/" .. name) end
  local n = 0
  for _, name in ipairs(files) do
    local data = F.read(dir .. "/" .. name)
    if type(data) == "string" and F.write(bdir .. "/" .. name, data) then n = n + 1 end
  end
  return n
end

-- the room editor is on when a developer created DEV_MARK (or COLOPLUS_EDITOR=1)
function M.editorEnabled()
  if os.getenv and os.getenv("COLOPLUS_EDITOR") == "1" then return true end
  local F = fs()
  return F ~= nil and F.getInfo ~= nil and F.getInfo(M.DEV_MARK) ~= nil
end

return M
