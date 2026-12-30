-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STUCK-SCENE SAVE REPAIR (cpcoopscene1; user 2026-12-28: "Implement a fix so that if they're stuck in the windmill on
-- their save it fixes it too"). One-time, idempotent, on load: Field21.beforeStart runs M.run before the save is read
-- (a vanilla save and a COLOSSEUM+ slot alike: the same file names). A co-op join loads no save (each player's story
-- is their own: online/ColoCoopScene1), so the load is the one place a stuck save can come back; joining a world
-- with a repaired save needs nothing more.
--
-- PYRITE'S WINDMILL, THE GEAR SCENE (M2_windmill_1F: the GEAR, item 532, used on press plane 0). Its whole outcome,
-- read from the port's own before / after saves of the scene (no disc bytes here): the GEAR leaves the bag, flags
-- 2743 and 2744 are set (the power-restored shot in M2_out), the scene warps to M2_out and back, and 1032 is set back
-- in the windmill; it ends with Wes in front of the machine (END_AT). 1031 = the GEAR was found (D4_out).
-- A save can hold a HALF of it: the port saves on a room entry when the room is at rest (field/SaveRules43), and
-- the scene's own warps are room entries; a player who then quit (or whose game was held: two players at the gear
-- spot got the online ask window on A, ColoCoopScene1) can carry:
--   W1  GEAR gone, 1031 set, 1032 clear          -> the scene was seen (the GEAR went in): FINISH it - 2743 / 2744 /
--                                                    1032 set, Wes placed at END_AT. Nothing is given (the scene gives
--                                                    nothing; its heal is not repeated).
--   W2  GEAR still in the bag, 2743 / 2744 set,  -> the GEAR never went in: ROLL BACK - 2743 / 2744 cleared so the
--       1032 clear                                   scene plays again, complete, when the GEAR is used.
--   W3  1032 set, 2743 or 2744 clear             -> the end was reached: the missing flags set (nothing else).
--   SPOT a save whose spot is M2_out's scene-only point (x, z within 1 of 0, 0: where the warp parks Wes while the
--       camera shows the windmill, inside the scenery) -> Wes at END_AT once the scene is done, else at the windmill's
--       door side (BACK_AT) so the GEAR can be used.
-- Every repair: the original file is copied first through the crash-safe writer (SafeWrite55, "<save>.cpcs1bak"),
-- then the repaired file is written the same way; one log line per repair (rule + flags, no names); the marker file
-- (MARK, version VERSION) keeps it from ever running twice. A save with none of these states is left untouched.
-- No game data here.

local M = {}

M.ON = true
M.VERSION = 1
M.MARK = "colosseum_cpcoopscene1_repair.lua"
M.SAVE = "colosseum_field_state.lua"
M.SPOT = "colosseum_field22.lua"
M.GEAR, M.FOUND, M.F1, M.F2, M.DONE = 532, 1031, 2743, 2744, 1032
M.WINDMILL, M.OUT = "M2_windmill_1F", "M2_out"
M.END_AT = { room = "M2_windmill_1F", x = 9.850, y = 0.000, z = -84.460, f = 3.1 }
M.BACK_AT = { room = "M2_windmill_1F", x = 8.254, y = 0.000, z = -71.775, f = 180.0 }
M.stats = { runs = 0, repaired = 0, skipped = 0, failed = 0 }
M.log = {}

local function say(fmt, ...)
  local ok, s = pcall(string.format, fmt, ...)
  s = ok and s or fmt
  M.log[#M.log + 1] = s
  pcall(function() require("src.core.Logger").info("scene repair: %s", s) end)
end

local function readDoc(fs, name)
  if not (fs.getInfo and fs.getInfo(name)) then return nil end
  local ok, src = pcall(fs.read, name)
  if not ok or type(src) ~= "string" then return nil end
  local chunk = loadstring(src)
  if not chunk then return nil end
  setfenv(chunk, {})
  local ok2, doc = pcall(chunk)
  if ok2 and type(doc) == "table" then return doc, src end
  return nil
end

local function on(flags, id) local v = flags[id]; return v ~= nil and v ~= 0 and v ~= false end

-- PURE: the windmill rules over a save doc + its spot doc -> list of { rule, ... } (and the docs changed in place)
function M.windmill(doc, spot)
  local out = {}
  if type(doc) ~= "table" then return out end
  doc.flags = type(doc.flags) == "table" and doc.flags or {}
  local fl = doc.flags
  local bag = type(doc.bag) == "table" and doc.bag or {}
  local hasGear = (tonumber(bag[M.GEAR]) or 0) > 0
  if on(fl, M.FOUND) and not hasGear and not on(fl, M.DONE) then
    fl[M.F1], fl[M.F2], fl[M.DONE] = 1, 1, 1
    out[#out + 1] = { rule = "W1", what = "GEAR used, scene finished: 2743 2744 1032 set" }
    if doc.room == M.OUT or doc.room == M.WINDMILL or doc.room == nil then doc.room = M.WINDMILL end
    if type(spot) == "table" and type(spot.at) == "table" and (spot.at.room == M.OUT or spot.at.room == M.WINDMILL) then spot.at = M.END_AT end
  elseif hasGear and not on(fl, M.DONE) and (on(fl, M.F1) or on(fl, M.F2)) then
    fl[M.F1], fl[M.F2] = nil, nil
    out[#out + 1] = { rule = "W2", what = "GEAR still held: 2743 2744 cleared, the scene plays again" }
  elseif on(fl, M.DONE) and not (on(fl, M.F1) and on(fl, M.F2)) then
    fl[M.F1], fl[M.F2] = 1, 1
    out[#out + 1] = { rule = "W3", what = "scene end reached: 2743 2744 set" }
  end
  local at = type(spot) == "table" and spot.at
  if type(at) == "table" and at.room == M.OUT and math.abs(tonumber(at.x) or 99) < 1 and math.abs(tonumber(at.z) or 99) < 1 then
    spot.at = on(fl, M.DONE) and M.END_AT or M.BACK_AT
    doc.room = M.WINDMILL
    out[#out + 1] = { rule = "SPOT", what = "scene-only spot in M2_out: Wes back in the windmill" }
  end
  return out
end

-- the crash-safe write of one save file (SafeWrite55 into the save folder; PlusSave.map names a + slot's file)
function M.write(name, data)
  local fs = love.filesystem
  local mapped = name
  local P = package.loaded["src.colosseum.plus.PlusSave"]
  if type(P) == "table" and P.map then local okM, n = pcall(P.map, name); if okM and type(n) == "string" then mapped = n end end
  local okSW, SW = pcall(require, "src.colosseum.field.SafeWrite55")
  local dir = fs.getSaveDirectory and fs.getSaveDirectory()
  if okSW and type(SW) == "table" and SW.put and dir then
    local okP, r = pcall(SW.put, dir, mapped, data)
    if okP and r then return true end
  end
  local okW, r = pcall(fs.write, name, data)
  return okW and r ~= false
end

function M.serialize(t) return require("src.colosseum.field.FieldShop").serialize(t) end

-- on load (before the save is read); fs = love.filesystem (tests pass a stand-in)
function M.run(fs)
  fs = fs or (love and love.filesystem)
  if not (M.ON and fs) then return false end
  M.stats.runs = M.stats.runs + 1
  local mark = readDoc(fs, M.MARK)
  if type(mark) == "table" and (tonumber(mark.version) or 0) >= M.VERSION then M.stats.skipped = M.stats.skipped + 1; return false end
  local doc, src = readDoc(fs, M.SAVE)
  if not doc then return false end
  local spot, spotSrc = readDoc(fs, M.SPOT)
  local done = M.windmill(doc, spot)
  local write = M.writer or M.write
  if #done > 0 then
    if not write(M.SAVE .. ".cpcs1bak", src) then M.stats.failed = M.stats.failed + 1; say("backup failed: nothing changed"); return false end
    if spotSrc then write(M.SPOT .. ".cpcs1bak", spotSrc) end
    if not write(M.SAVE, M.serialize(doc)) then M.stats.failed = M.stats.failed + 1; say("write failed: the original save kept"); return false end
    if spotSrc and type(spot) == "table" then
      local at = spot.at
      local s = ("return { floor = %s, from = %s, entry = %s"):format(tostring(spot.floor), tostring(spot.from), tostring(spot.entry))
      if type(at) == "table" then s = s .. (", at = { room = %q, x = %.3f, y = %.3f, z = %.3f, f = %.1f%s }"):format(at.room, at.x, at.y, at.z, at.f,
        (tonumber(at.prev) and (", prev = %d"):format(at.prev) or "") .. (tonumber(at.entry) and (", entry = %d"):format(at.entry) or "")) end -- cpcoopscene2: EntryKeep's keys kept
      write(M.SPOT, s .. " }\n")
    end
    for _, d in ipairs(done) do say("windmill %s: %s", d.rule, d.what) end
    M.stats.repaired = M.stats.repaired + 1
  end
  -- marked once the scene is cleanly past (repaired or not); a save before it (W2's rolled-back one too) is checked again
  -- on the next load - the rules are idempotent, so a check that finds nothing changes nothing
  if on(doc.flags, M.DONE) then write(M.MARK, ("return { version = %d, repaired = %d }\n"):format(M.VERSION, #done)) end
  return #done > 0, done
end

return M
